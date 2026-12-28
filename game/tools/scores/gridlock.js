// THE GRIDLOCK: "Rush Hour, Forever". Surf guitar and amplifiers, E minor, flat out. The hook is a riff that everybody behind you is leaning on: E, G, A and the flat five, and the
// first theme starts with the same four notes and then waits, because there is nowhere to go. The second theme is what you sing with the windows down. When the light is red
// it is quieter, but nobody turns the engine off
'use strict';
const { compose } = require('../score.js');
/** The riff on every chord there is, and how it goes on when the chord stays for a second bar. It is the bass of the whole piece and it never stops */
const RIFF = { Em: ['E,.E,.G,.E,. A,.E,._B,.A,.', 'E,.E,.G,.E,. A,.G,.E,.D,.'], G: ['G,.G,.B,.G,. D.B,.G,.D,.'], Am: ['A,.A,.C.A,. D.A,._E.D.'], C: ['C.C.E.C. G.E.C.E,.', 'C.C.E.C. G.E.D.C.'], D: ['D.D.F.D. A.F.D.A,.', 'D.D.F.D. A.F.E.D.'], B7: ['B,.B,.^D.B,. F.D.B,.F,.', 'B,.B,.^D.B,. A.F.D.B,.'] };
/** The same riff further down: the second theme stays longer on every chord, and there the bass has to stay in the basement */
const LOW = { ...RIFF, D: ['D,.D,.F,.D,. A,.F,.D,.A,,.', 'D,.D,.F,.D,. A,.F,.E,.D,.'], C: ['C,.C,.E,.C,. G,.E,.C,.G,,.', 'C,.C,.E,.C,. G,.E,.D,.C,.'], B7: ['B,,.B,,.^D,.B,,. F,.D,.B,,.F,,.', 'B,,.B,,.^D,.B,,. A,.F,.D,.B,,.'] };
const riff = (s, v, { from, to, low }) => { let was = '', n = 0; for (let i = from; i < to; i++) { const c = s.S.on(s.at(i)).name, l = (low ? LOW : RIFF)[c]; n = c === was ? n + 1 : 0; was = c; s.mel(['bass', { p: 'chug' }], l[n % l.length], { at: i, v, free: true }); } };
const V = "z2eg a_bag|e6 z2|z2gb d'bag|a6 z2|z2eg a_bag|e4 g2a2|c'2bc' e'2c'2|b4 ^d'4", V2 = "e'2z b2z ag|e2z b2z ga|b2z d'2z bg|a2z c'2z ba|e'2z b2z ag|e2g2 a2b2|c'2bc' e'2g'2|f'2^d'2 b4", VC = 'Em Em G Am Em Em C B7';
const T2 = "b2e'4 d'2|b6 z2|a2d'4 c'2|a6 z2|g2c'4 b2|g6 z2|f2b4 a2|^d'6 z2", C2 = 'Em Em D D C C B7 B7', T2B = "b2e'4 d'2|b6 z2|a2d'4 c'2|a6 z2|g2c'4 e'2|g'6 z2|f'4 ^d'2b2|e'6 z2", C2B = 'Em Em D D C C B7 Em';
/** The one in the next lane answers with the riff */
const LANE = "z8|z4 e.g.a._b.|z8|z4 d.f.a.c'.|z8|z4 c.e.g.b.|z8|z4 b.a.f.^d.", LANEB = LANE.replace("b.a.f.^d.", "e.g.b.e'.");
const chords = (s, v = 0.75) => { s.low('sub', 'r-------r-------', { lo: 28, v: 0.7 }); s.stab('gtr', 'X~~x~~X~X~~x~~x~', { lo: 40, n: 1, len: 'on', v }); }, go = (s, big) => s.drums(big ? { k: 'x.xx..x.x.xx..x.', s: '....X.......X..o', d: 'x.x.x.x.x.x.x.x.' } : { k: 'x..x..x.x..x..x.', s: '....X.......X...', h: 'x.x.x.x.x.x.x.x.' }), horn = s => s.stab('ham', '..x..x....x..x..', { lo: 57, n: 3, v: 0.6, len: 0.18 });
const lead = [{ p: 'twang', up: 3 }], roll = (s, i) => s.drums({ s: 'X..X..X.X.XXXXXX' }, { from: i, to: i + 1 });

compose('gridlock', { bpm: 180, key: 'Em', floor: { play: riff } }, [
  { n: 'ignition', ch: VC, dyn: [0.8, 1], floor: 0.95, play(s) { s.drums({ t: 'x...x...x...x...' }); s.drums({ k: 'x...x...x...x...' }, { from: 2 }); s.drums({ h: 'x.x.x.x.x.x.x.x.' }, { from: 4 }); s.slide('gtr', 3, 'E,', 'B,', 4, { v: 0.5 }); roll(s, 7); s.rise(8, 6, 0.2); } },
  { n: 'first theme: surf guitar', ch: VC + ' ' + VC, dyn: 0.92, play(s, a) {
    go(s); horn(s); s.mel(lead, V, { v: 1 }); s.mel(lead, V2, { at: 8, v: 1 }); s.hit('crash', 0, 0.2);
    a.mel('shred', "z8|z2e/f/g/a/ b2z2|z8|z2c'/b/a/g/ e2z2|z8|z2b/a/g/f/ e2z2|e2e2 g2g2|f2f2 a2a2", { v: 0.95 }); a.run('shred', ['0 1 2 3 4 3 2 1 2 3 4 5 4 3 2 1'], { lo: 64, v: 0.75, from: 8 }); a.drums({ a: '....x.......x...', T: 'X..X..X.X..X..X.' }); } },
  // windows down
  { n: 'second theme: windows down', ch: C2 + ' ' + C2B, dyn: [0.95, 1], floor: { low: true }, play(s, a) {
    chords(s, 0.6); go(s, true); horn(s); s.mel([...lead, 'trumpet'], T2, { v: 1 }); s.mel([...lead, 'trumpet', 'solo'], T2B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel(['ham', { p: 'solo', up: -2 }], LANE, { v: 0.95 }); s.mel(['ham', { p: 'solo', up: -2 }], LANEB, { at: 8, v: 0.95 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7);
    a.mel('shred', LANE, { oct: 1, v: 0.95, harm: true }); a.mel('shred', LANEB, { at: 8, oct: 1, v: 0.95, harm: true }); a.stab('gtr', 'X.xxX.xxX.xxX.xx', { lo: 40, n: 1, v: 0.8 }); a.drums({ T: 'X..X..X.X..X..X.', a: '....x.......x...' }); } },
  // the light is red. Your journey is important to us
  { n: 'variation 1: red light, organ', ch: VC, dyn: 0.76, floor: 0.75, play(s, a) {
    s.drums({ t: 'x...x...x...x...', k: 'x...x...x...x...', r: '....x.......x...' }); s.mel([{ p: 'ham', up: 8 }, { p: 'flute', up: 3 }], V, { v: 1 }); s.stab('ep', '......x.......x.', { lo: 55, n: 4, v: 0.7, len: 0.3 });
    a.low('reese', 'r---------------', { lo: 28, v: 0.8 }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 40, n: 1, len: 'on', v: 0.8 }); a.drums({ a: '............x...' }); } },
  // green. GREEN
  { n: 'development: everybody changes lanes', ch: 'Em G Am B7 C C B7 B7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel([{ p: 'twang', up: 6 }, 'solo'], "e.g.a._b. z4|g.b.c'.d'. z4|a.c'.d'._e'. z4|b.^d'.f'.a'. z4|g'2e'2 g'2e'2|a'2g'2 e'2g'2|b'2f'2 ^d'2f'2|b'.b'.b'.b'. b'.b'.b'.b'.", { v: 1 }); s.mel(['ham', 'trumpet'], "z4 e'.d'.b.z|z4 g'.f'.d'.z|z4 a'.g'.e'.z|z4 b'.a'.f'.z|z8|z8|z8|z8", { v: 1, harm: true }); s.stab('chug', 'x.xxx.xxx.xxx.xx', { lo: 40, n: 1, v: 0.6, from: 4 }); horn(s); s.drums({ k: 'x...x...x...x...', h: 'x.x.x.x.x.x.x.x.', s: '....X.......X...' }, { to: 4 }); s.build({ lo: 28 });
    a.mel('shred', "z4 e'.d'.b.z|z4 g'.f'.d'.z|z4 a'.g'.e'.z|z4 b'.a'.f'.z|g'8|g'8|f'8|b'8", { v: 0.95, harm: true, trem: 0.25 }); a.drums({ a: 'x...x...x...x...', T: 'X.......X.......' }); } },
  { n: 'variation 2: amplifiers and brass', ch: VC + ' ' + VC, play(s, a) {
    go(s, true); horn(s); s.mel(['solo', { p: 'trumpet' }], V, { v: 1, harm: true, hv: 0.6 }); s.mel(['solo', 'trumpet', ...lead], V, { at: 8, v: 1, harm: true, hv: 0.7 }); s.mel(['brass', { p: 'trombone', oct: -1 }], "z8|z4 z2g.g.|z8|z4 z2c'.c'.|z8|z8|z8|z4 f.f.f2", { v: 1, harm: true }); s.mel(['brass', { p: 'trombone', oct: -1 }], "z8|z4 z2g.g.|z8|z4 z2c'.c'.|z8|z8|z8|z4 f.f.f2", { at: 8, v: 1, harm: true }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7); roll(s, 15);
    a.mel('shred', "z8|z2e/f/g/a/ b2z2|z8|z2c'/b/a/g/ e2z2|z8|z8|z8|z2b/a/f/^d/ B2z2", { oct: 1, v: 0.95, harm: true }); a.mel('shred', "z8|z2e/f/g/a/ b2z2|z8|z2c'/b/a/g/ e2z2|z8|z8|z8|z2b/a/f/^d/ B2z2", { at: 8, oct: 1, v: 0.95, harm: true }); a.stab('gtr', 'X.xxX.xxX.xxX.xx', { lo: 40, n: 1, v: 0.75 }); a.drums({ a: '....x.......x...', T: 'X..X..X.X..X..X.' }); } },
  { n: 'second theme, the open road', ch: C2 + ' ' + C2B, floor: { low: true }, play(s, a) {
    chords(s, 0.65); go(s, true); horn(s); s.mel([...lead, 'trumpet', 'solo'], T2, { v: 1, harm: true, hv: 0.6 }); s.mel([...lead, 'trumpet', 'solo', { p: 'violin', oct: 1 }], T2B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel(['trombone', 'brass'], LANE, { oct: 0, v: 1 }); s.mel(['trombone', 'brass'], LANEB, { at: 8, v: 1 }); s.pad('strings', { lo: 59, v: 0.6 }); s.drums({ p: '....x.......x...' }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); roll(s, 7); roll(s, 15);
    a.mel('shred', LANE, { oct: 1, v: 1, harm: true }); a.mel('shred', LANEB, { at: 8, oct: 1, v: 1, harm: true }); a.stab('gtr', 'X.xxX.xxX.xxX.xx', { lo: 40, n: 1, v: 0.85 }); a.drums({ a: '....x.......x...', T: 'X..X..X.X..X..X.' }); } },
], { room: { time: 1.3 } });
