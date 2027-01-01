// node tools/test_mouse.js: moves of the mouse that no hand made are left out (web-extra/mouse.js), and every one that a hand did make counts.
'use strict';
const assert = require('assert'), { steady } = require('../web-extra/mouse.js');
const run = (moves, span = 0) => { const s = steady(); let x = 0, y = 0; s.lock(); for (const m of [[0, 0], ...moves]) for (const o of s.move(m[0], m[1], m[2] ?? span)) { x += o.x; y += o.y; } return { x, y, lost: s.lost }; };
const all = l => l.reduce((a, m) => [a[0] + m[0], a[1] + m[1]], [0, 0]);
const slow = Array.from({ length: 30 }, (_, i) => [3 + i % 3, i % 2]), [sx, sy] = all(slow);

// what no hand did: one leap, one and back, two apart, at rest and while moving, in every direction
for (const [jx, jy] of [[700, 0], [-700, 0], [0, 400], [-500, -400], [160, 0]]) {
  const mid = l => run([...slow.slice(0, 15), ...l, ...slow.slice(15)]);
  assert.deepStrictEqual(mid([[jx, jy]]), { x: sx, y: sy, lost: 1 }, `a leap of ${jx}, ${jy}`);
  assert.deepStrictEqual(mid([[jx, jy], [-jx, -jy]]), { x: sx, y: sy, lost: 2 }, 'and back');
  assert.deepStrictEqual(mid([[jx, jy], [1, 1], [jx, jy]]), { x: sx + 1, y: sy + 1, lost: 2 }, 'twice');
  assert.deepStrictEqual(run([[jx, jy], [0, 0]]), { x: 0, y: 0, lost: 1 }, 'at rest');
}
// what a hand does, slow to wild, at the pace of several screens and mice: a flick there, and one right back. Nothing may be missing
for (const hz of [60, 144, 240, 1000]) for (const px of [200, 800, 2000, 5000]) for (const ms of [80, 150, 300]) for (const a of [0, 0.7, 2, 4]) {
  const n = Math.max(2, Math.round(ms * hz / 1000)), at = k => px * (k ** 3 * (10 - 15 * k + 6 * k * k)), one = Array.from({ length: n }, (_, i) => { const d = at((i + 1) / n) - at(i / n); return [d * Math.cos(a), d * Math.sin(a)]; });
  const l = [...one, ...one.map(m => [-m[0] * 0.5, -m[1] * 0.5])], [x, y] = all(l), r = run(l);
  assert(r.lost === 0 && Math.hypot(r.x - x, r.y - y) < 0.01, `a flick of ${px} px in ${ms} ms at ${hz} Hz: ${r.lost} lost`);
}
// the page stood still for a while: all of the way is in one move
assert.deepStrictEqual(run([...slow, [900, 0, 200], ...slow]), { x: 2 * sx + 900, y: 2 * sy, lost: 0 });
// a leap, and much later a quick move the same way
const w = steady(); w.move(0, 0); w.move(600, 0, 0, 1000); assert.deepStrictEqual(w.move(140, 0, 0, 3000).map(m => m.x), [140]);
// the first one after the page got the mouse
const s = steady(); s.lock(); assert.deepStrictEqual(s.move(300, 0), []); assert.strictEqual(s.move(5, 0).length, 1); s.lock(); assert.strictEqual(s.move(5, 0).length, 1);
console.log('ok: leaps are left out, flicks count');
