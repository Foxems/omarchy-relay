const assert = require("assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const L = {};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../Geometry.js"), "utf8").replace(".pragma library", ""), L);
const eq = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b);
const at = (rects, name) => { const r = L.find(rects, name); return [r.x, r.y]; };
const pair = [{ name: "A", x: 1536, y: 0, w: 2048, h: 1152 }, { name: "B", x: 0, y: 144, w: 1536, h: 864 }];

assert.equal(L.problem(pair), "");
assert.equal(L.problem(L.move(pair, "B", 1, 144)), "overlap");
assert.equal(L.problem(L.move(pair, "B", -1, 144)), "gap");
// Corners alone don't let the pointer across.
assert.equal(L.problem(L.move(pair, "B", 0, 1152)), "gap");
// Three in a chain, and one stranded.
const three = [...pair, { name: "C", x: 3584, y: 0, w: 800, h: 600 }];
assert.equal(L.problem(three), "");
assert.equal(L.problem(L.move(three, "C", 3700, 0)), "gap");

// Exact positions survive, and only the origin shifts.
eq(at(L.normalize(L.move(pair, "B", 0, -37)), "A"), [1536, 37]);
eq(at(L.normalize(L.move(pair, "B", 0, -37)), "B"), [0, 0]);
assert(L.same(pair, L.copy(pair).map(r => ({ ...r, x: r.x - 90, y: r.y + 5 }))));
assert(!L.same(pair, L.move(pair, "B", 0, 145)));

// Snapping reaches edges and centers, and leaves everything else alone.
eq(L.snap(pair, "B", 9, 150, 20), { x: 0, y: 144, lineX: 1536, lineY: 576 });
eq(L.snap(pair, "B", 9, 151, 0), { x: 9, y: 151, lineX: null, lineY: null });
eq(at(L.align(pair, "B", 0), "B"), [0, 0]);
eq(at(L.align(pair, "B", 1), "B"), [0, 144]);
eq(at(L.align(pair, "B", 2), "B"), [0, 288]);

eq(at(L.place(pair, "B", "right"), "B"), [3584, 144]);
eq(at(L.place(pair, "B", "above"), "B"), [1792, -864]);
eq(at(L.align(L.place(pair, "B", "above"), "B", 0), "B"), [1536, -864]);
// Drops never overlap and never float.
for (let x = -4000; x < 6000; x += 211)
  for (let y = -3000; y < 3000; y += 197)
    assert.equal(L.problem(L.attach(L.move(three, "B", x, y), "B")) === "overlap", false);
for (let x = -4000; x < 6000; x += 211)
  assert.equal(L.problem(L.attach(L.move(pair, "B", x, 700), "B")), "");
eq(at(L.attach(pair, "B"), "B"), [0, 144]);
assert(!L.sameSizes(pair, three));
eq(L.place([pair[0]], "A", "left"), [pair[0]]);
console.log("geometry ok");
