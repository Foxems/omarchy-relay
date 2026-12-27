.pragma library
// /proc/net/dev becomes a short, timed history for every interface.

function parse(raw) {
  const out = {};
  for (const line of String(raw || "").split("\n")) {
    const colon = line.lastIndexOf(":");
    if (colon < 0) continue;
    const name = line.slice(0, colon).trim(), data = line.slice(colon + 1).trim().split(/\s+/).map(Number);
    if (name === "lo" || !/^[\w.@-]{1,32}$/.test(name) || data.length < 9 || !isFinite(data[0]) || !isFinite(data[8])) continue;
    out[name] = { rx: data[0], tx: data[8] };
  }
  return out;
}

// Counters that went back belong to a restarted interface, and a long gap to a
// sleeping computer. Neither says anything about speed.
function push(history, now, counters, span) {
  const next = {};
  for (const name of Object.keys(counters)) {
    const c = counters[name], last = history[name], elapsed = last ? now - last.time : 0;
    let points = [];
    if (last && elapsed <= 0) points = last.points;
    else if (last && elapsed < 10000 && c.rx >= last.rx && c.tx >= last.tx)
      points = last.points.filter(p => now - p.time <= span)
        .concat([{ time: now, down: (c.rx - last.rx) * 1000 / elapsed, up: (c.tx - last.tx) * 1000 / elapsed }]);
    next[name] = { rx: c.rx, tx: c.tx, time: now, points };
  }
  return next;
}

function peak(points, key) {
  return points.reduce((m, p) => Math.max(m, p[key]), 0);
}

function mean(points, key) {
  return points.length ? points.reduce((n, p) => n + p[key], 0) / points.length : 0;
}
