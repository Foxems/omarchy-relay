const assert = require("assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const load = name => {
  const box = {};
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "..", name), "utf8").replace(".pragma library", ""), box);
  return box;
};
const F = load("Forecast.js"), H = load("Hours.js");
const eq = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b);

// Coordinates are numbers or there is no request at all.
assert.equal(F.url("50&x=1", 14), "");
assert.equal(F.url(null, 14), "");
assert.equal(F.url(91, 14), "");
assert(F.url("50.1", "14.4").startsWith("https://api.open-meteo.com/v1/forecast?latitude=50.1&longitude=14.4&"));

const stamp = h => `2026-12-24T${String(h).padStart(2, "0")}:00`;
const answer = {
  current: { time: "2026-12-24T17:30", temperature_2m: 7.5, is_day: 0, weather_code: 1, wind_direction_10m: 254, relative_humidity_2m: 820 },
  hourly: { time: [stamp(17), "<img src=x>", stamp(18), stamp(19)], temperature_2m: [7, 7, null, 6],
    precipitation_probability: [10, 90, 20, 70], weather_code: [1, 61, 3, 61], is_day: [0, 0, 0, 0] },
  daily: { time: ["2026-12-24"], temperature_2m_max: [8.7], temperature_2m_min: [4.3], weather_code: [80], sunrise: ["soon"], sunset: ["2026-12-24T16:03"] }
};
const f = F.parse(JSON.stringify(answer));
eq([f.now.temp, f.now.night, f.now.humidity, f.now.gusts], [7.5, true, null, null]);
eq(f.hours.map(h => h.time), [stamp(17), stamp(19)]);
eq([f.days[0].sunrise, f.days[0].sunset, f.days[0].uv], ["", "2026-12-24T16:03", null]);
for (const bad of ["", "null", "[]", "{}", "<html>", '{"current":{},"hourly":{"time":[]},"daily":{"time":[]}}']) assert.equal(F.parse(bad), null);
const many = JSON.parse(JSON.stringify(answer));
many.hourly.time = Array(5000).fill(stamp(1));
many.hourly.temperature_2m = Array(5000).fill(1);
assert.equal(F.parse(JSON.stringify(many)).hours.length, 25);

assert.equal(F.kind(null), "unknown");
assert.equal(F.kind(0), "clear");
assert.equal(F.kind(82), "pouring");
assert.equal(F.kind(86), "snow");
for (let c = 0; c < 100; c++) assert(F.icon(c, false));
assert.notEqual(F.icon(0, true), F.icon(0, false));
assert.equal(F.icon(61, true), F.icon(61, false));

const hours = list => list.map((chance, i) => ({ time: stamp(i), chance, code: 61 }));
eq(F.outlook(hours([10, 60, 80, 20])), { state: "rain", time: stamp(1), chance: 80 });
eq(F.outlook(hours([70, 60, 20])), { state: "stops", time: stamp(2) });
eq(F.outlook(hours([0, 10])), { state: "dry" });
eq(F.outlook(hours([90, 90])), { state: "wetAll" });
eq(F.outlook(hours([null])), { state: "unknown" });
eq(F.outlook([]), { state: "unknown" });
eq(F.range([{ low: -4, high: 2 }, { low: 0, high: 7 }], "low", "high"), { min: -4, max: 7, span: 11 });
eq([0, 44, 254, 359, null].map(F.compass), [0, 1, 6, 0, -1]);

eq(F.places(JSON.stringify({ results: [{ name: "Brno", latitude: 49.2, longitude: 16.6, country_code: "CZ", admin1: "South Moravia", country: "Czechia" },
  { name: "--clear", latitude: 1, longitude: 1 }, { name: "Nowhere", latitude: "x", longitude: 1 }] })),
  [{ name: "Brno", latitude: 49.2, longitude: 16.6, country: "CZ", description: "South Moravia, Czechia" }]);
eq(F.places("<html>"), []);

// Prague 17:30 on 24 December.
const now = Date.UTC(2026, 11, 24, 16, 30);
assert.equal(H.minuteOfDay(now, 60), 17 * 60 + 30);
eq([H.at(now, 540).day, H.at(now, 540).hour], [25, 1]);
assert.equal(H.localHour(17, 60, 540), 1);
assert.equal(H.localHour(17, 60, 330), 21.5);
assert.equal(H.localHour(3, 60, -480), 18);
assert.equal(H.shiftTo(9, now, 60), -510);
assert.equal(H.shiftTo(20.5, now, 60), 180);
eq(H.phases(60, 60).map(p => p.hour), Array.from({ length: 24 }, (_, i) => i));
eq([6, 7, 9, 17, 22].map(H.phase), ["night", "awake", "work", "awake", "night"]);
eq(H.best(60, [60, 0]), { from: 10, to: 17, awake: 2, work: 2, total: 2 });
// Tokyo and Los Angeles agree at 01:00 in Prague, which is no use to Prague.
eq(H.best(60, [60, 540, -480]), { from: 7, to: 14, awake: 2, work: 1, total: 3 });
assert.equal(H.best(60, []), null);
eq(H.move([1, 2, 3], 2, 0), [3, 1, 2]);
eq(H.move([1, 2], 0, 2), [1, 2]);
const options = [{ label: "New York", value: "America/New_York" }, { label: "York", value: "Europe/London" }, { label: "Oslo", value: "Europe/Oslo" }];
eq(H.search(options, [], "york", 5).map(o => o.label), ["York", "New York"]);
eq(H.search(options, [{ label: "Yorkton", value: "America/Regina" }], "york", 5).length, 3);
eq(H.search(options, [], "new york", 5).length, 1);
eq(H.search(options, [], " ", 5), []);
console.log("time ok");
