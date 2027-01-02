// The pieces of those who fight for themselves and not for a wish that got out of hand. Faster and more tuneful than what the big ones play: a piano that runs, a tune that wants to be heard,
// and a second one over it once they are serious. What they have in common is here, and who they are is in scores/. Every piece is in the key of the boss they belonged to, because its calls are.
'use strict';
const { compose } = require('./score.js');
const half = (l, z) => l.split('|').slice(z ? 8 : 0, z ? 16 : 8).join('|');
/** What their drums do. Every one has a softer and a fuller way */
const BEATS = {
  drive: [{ k: 'x...x...x...x...', s: '....x.......x...', h: 'x.x.x.x.x.x.x.x.' }, { k: 'x..xx...x..xx...', s: '....X..o....X..o', h: 'x.xxx.xxx.xxx.xx', o: '..x...x...x...x.' }],
  break: [{ k: 'x.........x.....', s: '....x.......x...', h: 'x.x.x.x.x.x.x.x.' }, { k: 'x..x......x..x..', s: '....X..o.o..X..o', h: 'xxx.xxx.xxx.xxx.', d: 'x...x...x...x...' }],
  gallop: [{ k: 'x..xx..xx..xx..x', s: '....x.......x...', x: 'x.xxx.xxx.xxx.xx' }, { k: 'x.xxx.xxx.xxx.xx', s: '....X.......X..o', h: 'x.x.x.x.x.x.x.x.', b: '....x.......x...' }],
  house: [{ k: 'x...x...x...x...', p: '....x.......x...', h: '..x...x...x...x.' }, { k: 'x...x...x...x...', p: '....X.......X..x', o: '..x...x...x...x.', h: 'x.xxx.xxx.xxx.xx', s: '....x.......x...' }],
  march: [{ k: 'x...x...x...x...', s: 'x..xx.x.x..xx.xx', b: '....x.......x...' }, { k: 'x...x.x.x...x.x.', s: 'X..xX.x.X..xXoxx', h: '..x...x...x...x.', T: 'x.......x.....x.' }],
  limp: [{ k: 'x..x..x.x..x..x.', r: '....x.......x...', x: 'x.x.x.x.x.x.x.x.' }, { k: 'x..x..x.x..x..x.', s: '....X.......X.o.', h: 'x.xxx.xxx.xxx.xx', w: 'x..x..x...x.x...' }] };
const louder = (q, d) => typeof q === 'string' ? { p: q, up: d } : { ...q, up: (q.up || 0) + d }, beat = (s, n, big, o) => s.drums(BEATS[n][big ? 1 : 0], o), roll = (s, i) => s.drums({ s: 'x.xxx.xxxxxxXXXX', 1: '........x.......', 3: '............x...' }, { from: i, to: i + 1 });
/** Sixteenths that fall down the scale and climb back up, each chord in turn. The guitar plays them once they are serious */
const RUNS = ['7 4 2 0 4 2 0 -1 0 2 4 7 9 7 4 2', '0 2 4 7 4 2 4 7 9 7 4 7 4 2 0 -1', '7 8 9 7 4 5 7 4 2 4 5 2 0 2 4 5', '4 2 0 2 4 7 4 7 9 11 9 7 4 2 0 2'];
/** o: bpm, key, floor. w: intro and rest { n, ch, play(s, a) }, a and b { n, ch, t } the two tunes, climb { n, ch, t } on the way back, drum one of BEATS, bed(s, k) what goes on below the tune (k from 0 to 2),
    lead and also who plays the first tune and who joins in, sing who the second, big who the last time, mad(a, k) the amplifiers, cry who is angry, under: a second tune for the first one, which only they know */
function duel(id, o, w, desk) {
  const cry = w.cry || ['shred'], mad = w.mad || ((a, k) => { a.stab('gtr', k ? 'X.xxX.xxX.xxX.xx' : 'X..x..x.X..x..x.', { lo: 36, n: 1, v: 0.85 }); a.low('growl', 'r.......r.......', { lo: 36, v: 0.6 }); a.drums({ T: k ? 'X..x..x.X..x..x.' : 'X.......X.....x.' }); }), crash = (s, l, g = 0.22) => { for (const i of l) s.hit('crash', i, g); };
  const again = (s, a, t, who, k) => { beat(s, w.drum, true); w.bed(s, k); s.run({ p: 'grand', up: 2 }, RUNS, { lo: 59, v: 0.5 }); s.mel(who, t, { v: 1, harm: true, hv: 0.5 }); roll(s, 7); roll(s, 15); mad(a, 1); a.drums({ d: 'x.x.x.x.x.x.x.x.' }); };
  const l = [
    { dyn: [0.65, 1], floor: { from: 4, pad: 2 }, ...w.intro },
    { ...w.a, dyn: [0.88, 0.95], play(s, a) { beat(s, w.drum); w.bed(s, 0); s.mel(w.lead, half(w.a.t), { v: 1 }); s.mel([...w.lead, ...w.also], half(w.a.t, 1), { at: 8, v: 1 }); crash(s, [0, 8], 0.18); roll(s, 7); roll(s, 15); mad(a, 0);
      if (w.under) a.mel(cry, w.under, { v: 0.9, legato: true }); else { a.mel(cry, half(w.a.t), { oct: -1, v: 0.9 }); a.mel(cry, half(w.a.t, 1), { at: 8, oct: -1, v: 0.95, harm: true }); } } },
    { ...w.b, dyn: [0.94, 1], play(s, a) { beat(s, w.drum, true); w.bed(s, 1); s.mel(w.sing.map(q => louder(q, 2)), w.b.t, { v: 1, legato: true }); s.pad({ p: 'cello', up: -2 }, { lo: 52, n: 1, v: 0.8 }); crash(s, [0, 8]); roll(s, 7); roll(s, 15); mad(a, 1); a.mel(cry, w.b.t, { oct: -1, v: 0.9, legato: true }); } },
    { dyn: [0.66, 0.84], floor: { from: 4, pad: 0 }, ...w.rest },
    { ...w.climb, dyn: [0.82, 1], rises: true, play(s, a) { w.bed(s, 0); s.mel(w.big, w.climb.t, { v: 1 }); beat(s, w.drum, false, { to: 4 }); s.build({ lo: o.floor.lo, bass: [].concat(o.floor.bass)[0], ...w.climb.build }); mad(a, 1); a.mel(cry, w.climb.t, { oct: -1, v: 0.95, harm: true }); } },
    { ...w.a, n: w.a.then, play(s, a) { again(s, a, w.a.t, w.big, 2); crash(s, [0, 4, 8, 12]); if (w.under) a.mel(cry, w.under, { v: 1, legato: true, harm: true }); else { a.mel(cry, half(w.a.t), { oct: -1, v: 1, harm: true }); a.run(cry, RUNS, { lo: 55, v: 0.7, from: 8 }); } } },
    { ...w.b, n: w.b.then, play(s, a) { again(s, a, w.b.t, [...w.sing, ...(w.top || [])], 2); s.pad('choir', { lo: 60, v: 0.7 }); crash(s, [0, 4, 8, 12], 0.24); a.mel(cry, w.b.t, { oct: -1, v: 1, harm: true, legato: true }); a.run({ p: cry[0], up: -6 }, RUNS, { lo: 60, v: 0.6 }); } } ];
  compose(id, o, l, { room: { time: 1.4 }, ...desk }); }

/** Tunes that somebody else knows as well */
const TUNE = {
  margot: "g3f e2c2|d3e f2d2|e3d c2A2|=B2d2 g4|e3f g2c'2|a3g f2a2|f3g a2_d'2|=b2d'2 g4",
  mira: "dd/c/Bd f4|ee/d/ce g4|ecAc e4|dA/F/Ad A4|BB/A/GB d4|cc/B/Gc e4|fefc A4|^cecA E2^C2|dd/c/Bd f4|ee/d/ce g4|ecAc e4|dd/e/fd a4|BdgB d4|^cegc e4|dd/^c/df a2f2|d2d.d. d2z2",
  noor: "z4 g2b2|z4 a2c'2|z4 a2f2|z4 g2d2|z4 e2g2|z4 f2a2|z4 d'2b2|z4 a2^f2|z4 g2b2|z4 c'4|z4 a2d'2|z4 b4|z4 g2e'2|z4 ^f2a2|g8|z8",
  quiet: "e'4 d'2c'2|a6 c'2|d'4 c'2b2|g6 b2|c'4 b2a2|^f4 a2d'2|b6 a2|=b4 d'4|e'4 d'2e'2|f'4 c'2a2|d'4 f'2d'2|b6 g2|a4 c'2e'2|d'2^f'2 a'2f'2|g'8|z8",
  valentina: "aa/g/fa c'2a2|bb/a/gb d'2b2|e'e'/d'/be' g'2e'2|c'b/a/ec' a4|aa/g/fa c'2f'2|e'd'/c'/bd' g4|c'2e'2 a'2e'2|c'b/c'/ba e4" };
module.exports = { duel, half, beat, roll, RUNS, TUNE };
