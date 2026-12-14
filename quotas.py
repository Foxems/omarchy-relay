"""Fetch only configured providers. Do not follow redirects or print response bodies."""
import concurrent.futures
import datetime as dt
import json
import math
import os
import urllib.request

PROVIDERS = {
    "Factory": ("FACTORY_API_KEY", "https://api.factory.ai/api/billing/limits"),
    "Tavily": ("TAVILY_API_KEY", "https://api.tavily.com/usage"),
    "Firecrawl": ("FIRECRAWL_API_KEY", "https://api.firecrawl.dev/v2/team/credit-usage"),
}


class DirectOnly(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def number(value):
    if type(value) not in (int, float) or not math.isfinite(value) or not 0 <= value <= 10**16:
        raise ValueError()
    return value


def limit(title, used, total, reset=""):
    return dict(title=title, percent=number(used) / number(total), resetsAt=reset)


def parse(name, data):
    if name == "Tavily":
        account = data["account"]
        return [limit("Plan", account["plan_usage"], account["plan_limit"])]
    if name == "Firecrawl":
        team = data["data"]
        total = number(team["planCredits"])
        reset = team.get("billingPeriodEnd") or ""
        if reset:
            reset = dt.datetime.fromisoformat(reset[:40]).isoformat()
        return [limit("Plan", max(0, total - number(team["remainingCredits"])), total, reset)]
    result = []
    if data.get("usesTokenRateLimitsBilling") is False:
        return []
    for group in ("standard", "core", "premium"):
        windows = data["limits"].get(group) or {}
        for key, title in (("fiveHour", "5h"), ("weekly", "7d"), ("monthly", "1mo")):
            window = windows.get(key)
            if not window:
                continue
            reset = ""
            if window.get("secondsRemaining") is not None:
                seconds = number(window["secondsRemaining"])
                if seconds > 366*86400:
                    raise ValueError()
                reset = (dt.datetime.now(dt.timezone.utc) + dt.timedelta(seconds=seconds)).isoformat()
            result.append(limit(group.title() + " · " + title, window["usedPercent"], 100, reset))
    return result


def legacy(data):
    usage = data["usage"]
    end = number(usage["endDate"]) / 1000
    reset = dt.datetime.fromtimestamp(end, dt.timezone.utc).isoformat()
    result = []
    for group in ("standard", "premium"):
        entry = usage.get(group)
        if entry and number(entry["totalAllowance"]) > 0:
            result.append(limit(group.title(), entry["userTokens"], entry["totalAllowance"], reset))
    return result


def read_json(url, key):
    request = urllib.request.Request(url, headers={
        "Authorization": "Bearer " + os.environ[key], "Accept": "application/json"})
    with urllib.request.build_opener(DirectOnly()).open(request, timeout=6) as response:
        raw = response.read(262145)
    if len(raw) > 262144:
        raise ValueError()
    return json.loads(raw)


def fetch(name):
    key, url = PROVIDERS[name]
    try:
        data = read_json(url, key)
        if name == "Factory" and data.get("usesTokenRateLimitsBilling") is False:
            limits = legacy(read_json(
                "https://api.factory.ai/api/organization/subscription/usage?useCache=true", key))
        else:
            limits = parse(name, data)
        return dict(providerName=name, limits=limits, problem="" if limits else "unsupported")
    except Exception:
        return dict(providerName=name, limits=[], problem="unavailable")


if __name__ == "__main__":
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        print(json.dumps(list(pool.map(fetch, [n for n, (k, _) in PROVIDERS.items() if os.getenv(k)]))))
