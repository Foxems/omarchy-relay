const assert = require("assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const load = name => {
  const box = {};
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "..", name), "utf8").replace(".pragma library", ""), box);
  return box;
};
const T = load("Traffic.js"), Q = load("Quota.js"), F = load("Forecast.js");
const words = lang => Object.keys(JSON.parse(fs.readFileSync(path.join(__dirname, "../i18n", lang + ".json"))));
const eq = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b);

eq(words("cs").sort(), words("en").sort());

// The kernel's table, without loopback, headers or nonsense.
const table = (rx, tx) => `Inter-|   Receive    |  Transmit
 face |bytes    packets errs drop fifo frame compressed multicast|bytes
    lo: 5 0 0 0 0 0 0 0 5 0 0 0 0 0 0 0
enp4s0: ${rx} 1 0 0 0 0 0 0 ${tx} 1 0 0 0 0 0 0
<img src=x>: 1 1 0 0 0 0 0 0 1 1
`;
eq(T.parse(table(100, 50)), { enp4s0: { rx: 100, tx: 50 } });
eq(T.parse(""), {});

let h = T.push({}, 1000, T.parse(table(100, 50)), 60000);
eq(h.enp4s0.points, []);
h = T.push(h, 3000, T.parse(table(2100, 1050)), 60000);
eq(h.enp4s0.points, [{ time: 3000, down: 1000, up: 500 }]);
eq([T.peak(h.enp4s0.points, "down"), T.mean(h.enp4s0.points, "up"), T.mean([], "up")], [1000, 500, 0]);
// Two readings in the same moment, a restarted interface, and a night's sleep.
eq(T.push(h, 3000, T.parse(table(2100, 1050)), 60000).enp4s0.points.length, 1);
eq(T.push(h, 4000, T.parse(table(5, 5)), 60000).enp4s0.points, []);
eq(T.push(h, 9000000, T.parse(table(9999, 9999)), 60000).enp4s0.points, []);
eq(T.push(h, 4000, {}, 60000), {});
for (let i = 1; i <= 500; i++) h = T.push(h, 3000 + i * 1000, T.parse(table(2100 + i, 1050)), 60000);
assert.equal(h.enp4s0.points.length, 61);

const now = Date.parse("2026-12-24T12:00:00Z"), later = "2026-12-25T00:00:00Z";
const rows = Q.rows([
  { providerName: "A", limits: [{ title: "Session", percent: .2, resetsAt: later }, { title: "Weekly", percent: .5, resetsAt: later }] },
  { providerName: "B", limits: [{ title: "5h", percent: .95, resetsAt: later }] },
  { providerName: "Reset", limits: [{ title: "5h", percent: 1, resetsAt: "2026-12-24T11:00:00Z" }] },
  { providerName: "Idle", account: { active: false }, limits: [{ title: "5h", percent: .99, resetsAt: later }] },
  { providerName: "Unknown", limits: [{ title: "5h", percent: null }, { title: "7d", percent: "x" }] },
  { providerName: "None" }
], now);
eq(rows, [{ name: "B", title: "5h", used: .95 }, { name: "A", title: "Weekly", used: .5 }]);
eq(Q.rows(null, now), []);

// Hours already over are dropped by the place's own clock.
const hours = [10, 10, 80, 90].map((chance, i) => ({ time: `2026-12-24T${17 + i}:00`, chance, code: 61 }));
const report = { hours, offset: 3600 };
eq(F.upcoming(report, Date.parse("2026-12-24T16:30:00Z")).length, 4);
eq(F.upcoming(report, Date.parse("2026-12-24T17:30:00Z")).map(x => x.time.slice(11)), ["18:00", "19:00", "20:00"]);
eq(F.upcoming({ hours, offset: null }, 0).length, 4);
eq(F.upcoming(null, 0), []);
eq(F.soon(hours, 6), { state: "rain", time: "2026-12-24T19:00", chance: 90 });
eq(F.soon(hours, 1), null);
eq(F.soon(hours.slice(2), 6), null);
eq(F.soon([], 6), null);
const W = load("Words.js");
assert.equal(W.brief('"Dancing on the Edge" - Official Trailer', 20), "Dancing on the Edge…");
assert.equal(W.brief("Velvet Signal", 20), "Velvet Signal");
assert.equal(W.brief("Donaudampfschifffahrtsgesellschaft", 20), "Donaudampfschifffahr…");
assert.equal(W.brief(null, 20), "");
eq(["Weekly (7-day)", "Weekly (Opus)", "Session", "(5h)"].map(W.plain), ["Weekly", "Weekly (Opus)", "Session", "(5h)"]);
console.log("relay ok");
