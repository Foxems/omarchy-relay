.pragma library
// Rects are { name, x, y, w, h } in Hyprland's logical pixels, after scaling
// and rotation. Every function returns new rects in the same order.

function copy(rects) {
  const list = [];
  for (let i = 0; rects && i < rects.length; i++)
    list.push({ name: rects[i].name, x: rects[i].x, y: rects[i].y, w: rects[i].w, h: rects[i].h });
  return list;
}

function find(rects, name) {
  return copy(rects).find(r => r.name === name) || null;
}

function move(rects, name, x, y) {
  return copy(rects).map(r => r.name === name ? { name, x: Math.round(x), y: Math.round(y), w: r.w, h: r.h } : r);
}

function bounds(rects) {
  const list = copy(rects);
  if (!list.length) return { x: 0, y: 0, w: 1, h: 1 };
  const x = Math.min(...list.map(r => r.x)), y = Math.min(...list.map(r => r.y));
  return { x, y, w: Math.max(...list.map(r => r.x + r.w)) - x, h: Math.max(...list.map(r => r.y + r.h)) - y };
}

// Hyprland's own layouts start at 0x0, and XWayland needs them to.
function normalize(rects) {
  const b = bounds(rects);
  return copy(rects).map(r => ({ name: r.name, x: r.x - b.x, y: r.y - b.y, w: r.w, h: r.h }));
}

function sameSizes(a, b) {
  const left = copy(a), right = copy(b);
  return left.length === right.length && left.every(r => right.some(o => o.name === r.name && o.w === r.w && o.h === r.h));
}

function same(a, b) {
  const left = normalize(a), right = normalize(b);
  return left.length === right.length && left.every(r => right.some(o => o.name === r.name && o.x === r.x && o.y === r.y));
}

function shared(a, b) {
  return {
    x: Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x),
    y: Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y)
  };
}

function overlaps(a, b) {
  const s = shared(a, b);
  return s.x > 0 && s.y > 0;
}

function touches(a, b) {
  const s = shared(a, b);
  return (s.x === 0 && s.y > 0) || (s.y === 0 && s.x > 0);
}

// "overlap", "gap" when a screen can't be reached from the others, or "".
function problem(rects) {
  const list = copy(rects);
  if (list.some((a, i) => list.slice(i + 1).some(b => overlaps(a, b)))) return "overlap";
  const reached = list.slice(0, 1);
  for (let i = 0; i < reached.length; i++)
    for (const other of list)
      if (!reached.includes(other) && touches(reached[i], other)) reached.push(other);
  return reached.length === list.length ? "" : "gap";
}

// Line one axis up with another screen's start, center or end, or butt
// against either side of it. `line` is where to draw the guide.
function snapAxis(pos, size, others, start, length, threshold) {
  let best = { pos: Math.round(pos), line: null }, distance = threshold;
  for (const o of others) {
    const a = o[start], b = a + o[length];
    for (const [target, line] of [[a, a], [b - size, b], [a - size, a], [b, b], [a + (o[length] - size) / 2, a + o[length] / 2]]) {
      const off = Math.abs(pos - target);
      if (off < distance) {
        distance = off;
        best = { pos: Math.round(target), line };
      }
    }
  }
  return best;
}

function snap(rects, name, x, y, threshold) {
  const me = find(rects, name), others = copy(rects).filter(r => r.name !== name);
  const h = snapAxis(x, me.w, others, "x", "w", threshold), v = snapAxis(y, me.h, others, "y", "h", threshold);
  return { x: h.pos, y: v.pos, lineX: h.line, lineY: v.line };
}

// The nearest spot that touches another screen and overlaps none.
function attach(rects, name) {
  const me = find(rects, name), others = copy(rects).filter(r => r.name !== name);
  if (!me || !others.length) return copy(rects);
  if (!others.some(o => overlaps(me, o)) && others.some(o => touches(me, o))) return copy(rects);
  const clamp = (pos, size, start, length) => Math.max(start - size + 1, Math.min(start + length - 1, pos));
  let best = null, distance = Infinity;
  for (const o of others) {
    const x = clamp(me.x, me.w, o.x, o.w), y = clamp(me.y, me.h, o.y, o.h);
    for (const spot of [{ x: o.x - me.w, y }, { x: o.x + o.w, y }, { x, y: o.y - me.h }, { x, y: o.y + o.h }]) {
      const placed = { name, x: spot.x, y: spot.y, w: me.w, h: me.h };
      const off = Math.hypot(placed.x - me.x, placed.y - me.y);
      if (off < distance && !others.some(r => overlaps(placed, r))) {
        best = placed;
        distance = off;
      }
    }
  }
  return best ? move(rects, name, best.x, best.y) : copy(rects);
}

// Beside all the other screens, centered along that side.
function place(rects, name, side) {
  const me = find(rects, name), others = copy(rects).filter(r => r.name !== name);
  if (!me || !others.length) return copy(rects);
  const b = bounds(others), midX = b.x + (b.w - me.w) / 2, midY = b.y + (b.h - me.h) / 2;
  const [x, y] = side === "left" ? [b.x - me.w, midY] : side === "right" ? [b.x + b.w, midY]
    : side === "above" ? [midX, b.y - me.h] : [midX, b.y + b.h];
  return attach(move(rects, name, x, y), name);
}

// The screen this one sits against, and whether they stand side by side.
function neighbor(rects, name) {
  const me = find(rects, name), others = copy(rects).filter(r => r.name !== name);
  if (!me || !others.length) return null;
  const score = o => {
    const s = shared(me, o);
    return touches(me, o) ? Math.max(s.x, s.y) : -Math.hypot(me.x + me.w / 2 - o.x - o.w / 2, me.y + me.h / 2 - o.y - o.h / 2);
  };
  const rect = others.reduce((a, b) => score(b) > score(a) ? b : a), s = shared(me, rect);
  return { rect, beside: s.x < s.y };
}

// edge: 0 start, 1 center, 2 end of the shared side.
function align(rects, name, edge) {
  const me = find(rects, name), next = neighbor(rects, name);
  if (!next) return copy(rects);
  const o = next.rect;
  return next.beside ? move(rects, name, me.x, o.y + (o.h - me.h) * edge / 2)
    : move(rects, name, o.x + (o.w - me.w) * edge / 2, me.y);
}
