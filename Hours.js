.pragma library
// The planner lines every city up against the 24 hours of one home day.
// Offsets are minutes east of UTC; hours may be fractional.

const DAY = 1440;

function wrap(minutes) {
  return ((minutes % DAY) + DAY) % DAY;
}

function minuteOfDay(ms, offset) {
  return wrap(Math.floor(ms / 60000) + offset);
}

function at(ms, offset) {
  const d = new Date(ms + offset * 60000);
  return { year: d.getUTCFullYear(), month: d.getUTCMonth(), day: d.getUTCDate(), weekday: d.getUTCDay(), hour: d.getUTCHours(), minute: d.getUTCMinutes() };
}

// What the city's clock reads when home reaches the given hour.
function localHour(homeHour, homeOffset, offset) {
  return wrap(homeHour * 60 + offset - homeOffset) / 60;
}

function phase(hour) {
  return hour >= 9 && hour < 17 ? "work" : hour >= 7 && hour < 22 ? "awake" : "night";
}

function phases(homeOffset, offset) {
  return Array.from({ length: 24 }, (_, h) => {
    const hour = localHour(h, homeOffset, offset);
    return { hour: Math.floor(hour), phase: phase(hour) };
  });
}

// How far to shift the clocks so home reads `homeHour` today.
function shiftTo(homeHour, nowMs, homeOffset) {
  return Math.round(homeHour * 60) - minuteOfDay(nowMs, homeOffset);
}

// The home hours that suit the most cities, awake first and working second.
// Hours that home sleeps through never count. `from` and `to` bound the
// longest stretch, so a meeting has room.
function best(homeOffset, offsets) {
  if (!offsets.length) return null;
  const scores = Array.from({ length: 24 }, (_, h) => {
    const list = offsets.map(o => phase(localHour(h, homeOffset, o)));
    return { awake: list.filter(p => p !== "night").length, work: list.filter(p => p === "work").length };
  });
  const values = scores.map((s, h) => phase(h) === "night" ? -1 : s.awake * 100 + s.work), top = Math.max(...values);
  let from = 0, length = 0;
  for (let h = 0; h < 24; h++) {
    let n = 0;
    while (h + n < 24 && values[h + n] === top) n++;
    if (n > length) {
      from = h;
      length = n;
    }
  }
  return { from, to: from + length, awake: scores[from].awake, work: scores[from].work, total: offsets.length };
}

function key(city) {
  return city ? city.label + "|" + city.id : "";
}

function move(list, from, to) {
  if (from < 0 || from >= list.length || to < 0 || to >= list.length) return list;
  const next = list.slice();
  next.splice(to, 0, next.splice(from, 1)[0]);
  return next;
}

// City names first, then zone names. Geocoded places follow what is built in.
function search(options, places, query, limit) {
  const q = String(query || "").trim().toLowerCase();
  if (!q) return [];
  const rank = o => {
    const name = o.label.toLowerCase();
    return name.startsWith(q) ? 0 : name.includes(q) ? 1 : o.value.toLowerCase().includes(q.replace(/ /g, "_")) ? 2 : 3;
  };
  const found = (options || []).map(o => [rank(o), o]).filter(r => r[0] < 3).sort((a, b) => a[0] - b[0]).map(r => r[1]).slice(0, limit);
  for (const place of places || []) {
    if (found.length >= limit) break;
    if (!found.some(o => o.label === place.label && o.value === place.value)) found.push(place);
  }
  return found;
}
