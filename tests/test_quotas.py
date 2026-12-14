import json
from pathlib import Path
import unittest
from unittest.mock import patch

import quotas


class RelayTests(unittest.TestCase):
    def test_rate_windows(self):
        usage = {"limits": {"standard": {"fiveHour": {"usedPercent": 0, "secondsRemaining": 1}},
                            "core": {"weekly": {"usedPercent": 97}}}}
        values = quotas.parse("Factory", usage)
        self.assertEqual([x["percent"] for x in values], [0, .97])
        self.assertTrue(values[0]["resetsAt"])

    @patch("quotas.read_json")
    def test_legacy(self, read):
        read.side_effect = [{"usesTokenRateLimitsBilling": False},
                            {"usage": {"endDate": 1800000000000,
                                       "standard": {"userTokens": 20, "totalAllowance": 50},
                                       "premium": {"userTokens": 0, "totalAllowance": 0}}}]
        result = quotas.fetch("Factory")
        self.assertEqual(result["limits"][0]["percent"], .4)
        self.assertEqual(len(result["limits"]), 1)

    def test_extra_services(self):
        self.assertEqual(quotas.parse("Tavily", {"account": {
            "plan_limit": 50, "plan_usage": 20}})[0]["percent"], .4)
        self.assertEqual(quotas.parse("Firecrawl", {"data": {
            "planCredits": 100, "remainingCredits": 30}})[0]["percent"], .7)

    @patch("quotas.read_json")
    def test_malformed_and_markup(self, read):
        for value in (float("nan"), -1, "<img src='https://invalid.example'>", True):
            read.return_value = {"limits": {"core": {"monthly": {"usedPercent": value}}}}
            result = quotas.fetch("Factory")
            self.assertEqual(result["problem"], "unavailable")
            self.assertNotIn("<img", str(result))
        self.assertIsNone(quotas.DirectOnly().redirect_request(None))

    def test_text_sinks(self):
        self.assertIn("textFormat: Text.PlainText", Path("Ink.qml").read_text())
        for path in Path(".").glob("*.qml"):
            if path.name != "Ink.qml":
                self.assertNotRegex(path.read_text(), r"\bText\s*\{")
        self.assertEqual(json.loads(Path("i18n/en.json").read_text()).keys(),
                         json.loads(Path("i18n/cs.json").read_text()).keys())
