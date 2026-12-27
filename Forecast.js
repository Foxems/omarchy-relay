.pragma library
// Open-Meteo answers become plain, bounded rows. Times stay as the place's own
// wall clock ("2026-12-24T17:00"), never converted to this computer's zone.

const STAMP = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/;
const DAY = /^\d{4}-\d{2}-\d{2}$/;

function number(value, low, high) {
  if (value === null || value === undefined || value === "") return null;
  const n = Number(value);
  return isFinite(n) && n >= low && n <= high ? n : null;
}

function url(latitude, longitude) {
  const lat = number(latitude, -90, 90), lon = number(longitude, -180, 180);
  if (lat === null || lon === null) return "";
  return "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
    + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,wind_direction_10m,wind_gusts_10m,pressure_msl,weather_code,is_day"
    + "&hourly=temperature_2m,precipitation_probability,precipitation,weather_code,is_day"
    + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max"
    + "&forecast_days=7&forecast_hours=25&timezone=auto";
}

function parse(raw) {
  let data;
  try { data = JSON.parse(String(raw || "")); } catch (e) { return null; }
  const c = data?.current, h = data?.hourly, d = data?.daily;
  if (!c || !Array.isArray(h?.time) || !Array.isArray(d?.time)) return null;
  const temp = v => number(v, -100, 70), share = v => number(v, 0, 100);
  const code = v => number(v, 0, 99), stamp = v => STAMP.test(v) ? v : "";
  const now = {
    time: stamp(c.time), temp: temp(c.temperature_2m), feels: temp(c.apparent_temperature),
    humidity: share(c.relative_humidity_2m), wind: number(c.wind_speed_10m, 0, 500),
    gusts: number(c.wind_gusts_10m, 0, 500), direction: number(c.wind_direction_10m, 0, 360),
    pressure: number(c.pressure_msl, 800, 1100), code: code(c.weather_code), night: Number(c.is_day) === 0
  };
  if (now.temp === null) return null;
  const hours = [], days = [];
  for (let i = 0; i < h.time.length && hours.length < 25; i++) {
    const t = temp(h.temperature_2m?.[i]);
    if (!STAMP.test(h.time[i]) || t === null) continue;
    hours.push({ time: h.time[i], temp: t, chance: share(h.precipitation_probability?.[i]),
      amount: number(h.precipitation?.[i], 0, 500), code: code(h.weather_code?.[i]), night: Number(h.is_day?.[i]) === 0 });
  }
  for (let i = 0; i < d.time.length && days.length < 7; i++) {
    const low = temp(d.temperature_2m_min?.[i]), high = temp(d.temperature_2m_max?.[i]);
    if (!DAY.test(d.time[i]) || low === null || high === null) continue;
    days.push({ date: d.time[i], low, high, chance: share(d.precipitation_probability_max?.[i]), code: code(d.weather_code?.[i]),
      uv: number(d.uv_index_max?.[i], 0, 30), sunrise: stamp(d.sunrise?.[i]), sunset: stamp(d.sunset?.[i]) });
  }
  return { now, hours, days, offset: number(data.utc_offset_seconds, -50400, 50400) };
}

// One name per condition: the key is a string in the catalog too.
function kind(code) {
  const c = number(code, 0, 99);
  if (c === null) return "unknown";
  if (c === 0) return "clear";
  if (c <= 2) return "partly";
  if (c === 3) return "cloudy";
  if (c === 45 || c === 48) return "fog";
  if (c >= 51 && c <= 55) return "drizzle";
  if (c === 56 || c === 57 || c === 66 || c === 67) return "sleet";
  if (c === 61 || c === 80) return "rain";
  if (c === 63 || c === 65 || c === 81 || c === 82) return "pouring";
  if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "snow";
  if (c >= 95) return "storm";
  return "cloudy";
}

const GLYPHS = {
  clear: "\u{F0599}", partly: "\u{F0595}", cloudy: "\u{F0590}", fog: "\u{F0591}", drizzle: "\u{F0F33}", rain: "\u{F0597}",
  pouring: "\u{F0596}", sleet: "\u{F067F}", snow: "\u{F0598}", storm: "\u{F067E}", unknown: "\u{F0A39}"
};
function icon(code, night) {
  const k = kind(code);
  return night && k === "clear" ? "\u{F0594}" : night && k === "partly" ? "\u{F0F31}" : GLYPHS[k];
}

function wet(hour) {
  return hour.chance !== null && hour.chance >= 50;
}

// The next change worth knowing: when it starts, or when it stops.
function outlook(hours) {
  if (!hours?.length || hours.every(h => h.chance === null)) return { state: "unknown" };
  const now = wet(hours[0]);
  const at = hours.findIndex(h => wet(h) !== now);
  if (at < 0) return { state: now ? "wetAll" : "dry" };
  if (now) return { state: "stops", time: hours[at].time };
  const snow = kind(hours[at].code) === "snow";
  let peak = 0;
  for (let i = at; i < hours.length && wet(hours[i]); i++) peak = Math.max(peak, hours[i].chance);
  return { state: snow ? "snow" : "rain", time: hours[at].time, chance: peak };
}

// An older report still knows the hours ahead. Drop the ones already over.
function upcoming(report, nowMs) {
  const hours = report?.hours || [];
  if (report?.offset === null || report?.offset === undefined) return hours;
  const local = nowMs + report.offset * 1000;
  return hours.filter(h => Date.parse(h.time + ":00Z") + 3600000 > local);
}

// Rain or snow about to start, or nothing.
function soon(hours, within) {
  const next = outlook(hours);
  if (next.state !== "rain" && next.state !== "snow") return null;
  return hours.findIndex(h => h.time === next.time) <= within ? next : null;
}

function range(rows, low, high) {
  let min = Infinity, max = -Infinity;
  for (const r of rows || []) {
    min = Math.min(min, r[low]);
    max = Math.max(max, r[high]);
  }
  return min <= max ? { min, max, span: Math.max(1, max - min) } : { min: 0, max: 1, span: 1 };
}

function compass(degrees) {
  return degrees === null || degrees === undefined ? -1 : Math.round(degrees / 45) % 8;
}

function uvLevel(uv) {
  return uv === null || uv === undefined ? "" : uv < 3 ? "uvLow" : uv < 6 ? "uvModerate" : uv < 8 ? "uvHigh" : "uvExtreme";
}

// Place search results, in the shape the stock weather panel stores.
function places(raw) {
  let data;
  try { data = JSON.parse(String(raw || "")); } catch (e) { return []; }
  const text = v => String(v || "").replace(/[\u0000-\u001f]/g, " ").trim().slice(0, 80);
  const out = [];
  for (const r of Array.isArray(data?.results) ? data.results : []) {
    const latitude = number(r?.latitude, -90, 90), longitude = number(r?.longitude, -180, 180), name = text(r?.name);
    if (!name || name.startsWith("-") || latitude === null || longitude === null) continue;
    const country = /^[A-Z]{2}$/.test(r.country_code) ? r.country_code : "";
    out.push({ name, latitude, longitude, country, description: [r.admin1, r.country].map(text).filter(Boolean).join(", ") });
    if (out.length === 6) break;
  }
  return out;
}
