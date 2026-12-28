// ABSOLUTE ZERO: "Sixteen Degrees". Celesta, cellos and a choir that you can see the breath of, F sharp minor. The first theme walks through an empty office tower at night: one
// floor, the next floor, all the way up, and the lights go out behind it. The second theme is what is at the top, wide and white and coming down slowly. Nothing in it is sharp. It
// is only very, very cold, and it is not going to stop
'use strict';
const { compose } = require('../score.js');
const T1 = "f2a2 c'3b|b3g e4|e2g2 b3a|a3g f4|d'4 c'ba2|b4 age2|g4 f^ec2|f6 z2|b3c' d'2b2|c'3b g2e2|a3b c'2d'2|e'4 c'4|d'3c' b2f2|b2d'2 ^e2g2|a3g f2c2|f6 z2", C1 = 'D E C#m F#m D E C#7 F#m Bm C#m D A Bm G#m7b5:2 C#7:2 F#m F#m';
const T2 = "c'6 af|b6 ge|a6 fd|g4 e2c2|d4 f2b2|c'4 e2a2|b3a g2f2|g4 ^e4|f3a d'4|g3b e'4|e'3d' c'2a2|c'6 ba|b2d'2 f2b2|g2c'2 ^e2g2|a3g f2^e2|f6 z2", C2 = 'F#m E D C#m Bm A G#m7b5 C#7 D E F#m A Bm C#7 F#m:2 C#7:2 F#m';
/** Glass, in the breaths; and the cellos, who are always on the floor below */
const DRIP = "z8|z4 z2b.g.|z8|z4 c'.a.f.z|z8|z8|z8|z4 a.c'.f'z|z8|z8|z8|z8|z8|z8|z8|z4 c'.a.f.z", BELOW = "F4 A4|E4 G4|G4 C4|C4 A,4|F4 A4|G4 E4|^E4 G4|A4 F4|D4 F4|E4 G4|F4 A4|A4 E4|F4 D4|D4 C4|C4 A,4|F6 z2", UNDER = "A4 F4|G4 E4|F4 D4|E4 C4|F4 D4|E4 C4|D4 B,4|C4 ^E4|D4 F4|E4 G4|F4 A4|E4 C4|D4 F4|^E4 C4|F4 C4|F6 z2";
const frost = (s, v = 0.5) => s.arp({ p: 'celesta', up: -4 }, '0.2.1.3.2.1.3.2.', { lo: 57, v }), breath = 'x.o.x.o.x.o.x.o.';
const cold = (s, big) => s.drums(big ? { k: 'x..x..x.x..x..x.', s: '....X.......X..o', x: 'xoxoxoxoxoxoxoxo' } : { k: 'x...x...x...x...', r: '....x.......x...', x: breath }), roll = (s, i) => s.drums({ s: 'x..x..x.x.x.xxxx' }, { from: i, to: i + 1 });

compose('abszero', { bpm: 162, key: 'F#m', floor: { bass: ['bass', 'low'], fig: 'r.r...r.r.r...r.', lo: 30, pad: 'strings', plo: 54, pv: 0.65 } }, [
  { n: 'draught', ch: 'D E C#m F#m D E C#7 C#7', dyn: [0.68, 1], floor: { from: 2, pad: 1 }, play(s) { frost(s, 0.75); s.drums({ crack: 'x...............................................................' }); s.pad('ooh', { lo: 54, v: 0.75 }); s.drums({ x: breath }, { from: 2 }); s.drums({ k: 'x...x...x...x...' }, { from: 4 }); s.mel('cello', 'z8|z8|z8|z8|F2A2 d3c|B3G E4|C2^E2 G3F|^E2G2 B4', { v: 0.9, legato: true }); roll(s, 7); s.rise(8, 6, 0.18); } },
  { n: 'first theme: celesta and violins', ch: C1, dyn: [0.86, 0.94], play(s, a) {
    cold(s); frost(s, 0.45); s.mel([{ p: 'celesta', up: 3 }, { p: 'violin', up: 0 }], T1, { v: 1, legato: true }); s.mel('cello', BELOW, { v: 0.8, legato: true }); s.mel('glass', DRIP, { v: 0.9, free: true }); roll(s, 15);
    a.pad('tremolo', { lo: 54, v: 1 }); a.low('timp', 'r.......r.r.....', { lo: 36, v: 0.9 }); a.mel('sopr', "a8|g8|g8|f8|a8|g8|^e8|f8|f8|g8|f8|e8|f8|f4 ^e4|f8|f6 z2", { oct: 0, v: 0.8, legato: true }); a.drums({ crack: 'x...............................' }); } },
  // the top floor
  { n: 'second theme: white', ch: C2, dyn: [0.94, 1], play(s, a) {
    cold(s, true); frost(s, 0.5); s.mel(['strings', { p: 'violin', up: 1 }, { p: 'flute', up: -3 }], T2, { v: 1, legato: true }); s.mel(['trombone', 'cello'], UNDER, { v: 0.85, legato: true }); s.pad('choir', { lo: 54, v: 0.6 }); s.hit('crash', 0, 0.18); s.hit('crash', 8, 0.16); roll(s, 7);
    a.mel('sopr', T2, { v: 0.95, legato: true, oct: 0 }); a.stab('stacc', 'x.xxx.xxx.xxx.xx', { lo: 49, n: 2, v: 0.8 }); a.low('timp', 'r...r.r.r...r.r.', { lo: 36, v: 0.9 }); } },
  // you can see your breath
  { n: 'variation 1: cello, by itself', ch: 'D E C#m F#m D E C#7 C#7', dyn: 0.75, floor: 0.85, play(s, a) {
    s.mel([{ p: 'cello', up: 4 }], "f2ag a2c'2|b2ba g2e2|e2gf g2b2|a3g f4|d'2c'b a2f2|b2ag e2B2|c2^ef g2b2|g4 ^e4", { oct: -1, v: 1, legato: true }); frost(s, 0.8); s.drums({ x: breath, k: 'x.......x.......' }); s.pad('ooh', { lo: 54, v: 0.6 });
    a.pad('tremolo', { lo: 61, v: 0.85 }); a.low('timp', 'r...........r.r.', { lo: 36, v: 0.8 }); a.mel('sopr', "a8|g8|g8|f8|a8|g8|^e8|^e8", { v: 0.75, legato: true }); } },
  // somebody has opened every window
  { n: 'development: the windows', ch: 'Bm C#m D E F#m D C#7 C#7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel(['strings', 'violin'], "f2b2 d'3c'|g2c'2 e'3d'|a2d'2 f'3e'|b2e'2 g'4|c'3b a2c'2|d'3c' a2d'2|^e'3d' c'2g2|c'2^e'2 g'2b2", { v: 0.95 }); s.mel(['trombone', 'cello'], "B,2D2 F4|C2E2 G4|D2F2 A4|E2G2 B4|A4 F4|F4 A4|G4 ^E4|C4 ^E4", { v: 0.95 }); s.drums({ k: 'x..x..x.x..x..x.', x: 'xoxoxoxoxoxoxoxo' }, { to: 4 }); frost(s, 0.6); s.build({ lo: 30, plo: 54 });
    a.low('timp', 'r...r...r.r.r.r.', { lo: 36, v: 0.95 }); a.mel('sopr', "f8|g8|a8|b8|a8|a8|g8|b8", { v: 0.95, legato: true }); a.stab('stacc', 'x.xxx.xxx.xxx.xx', { lo: 49, n: 2, v: 0.85 }); } },
  { n: 'variation 2: brass, going up', ch: C1, play(s, a) {
    cold(s, true); frost(s, 0.45); s.mel(['trumpet', 'brass', { p: 'trombone', oct: -1 }], T1, { v: 1 }); s.mel(['strings', 'violin'], "a8|g8|g8|c8|f4 a4|g8|^e8|f4 a4|b8|g8|f4 a4|c'8|b8|f4 ^e4|f8|f6 z2", { v: 0.7, legato: true, free: true }); s.mel('cello', BELOW, { v: 0.85 }); s.mel('glass', DRIP, { v: 0.95, free: true }); s.pad('choir', { lo: 54, v: 0.65 }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.18); roll(s, 7); roll(s, 15);
    a.low('timp', 'r...r.r.r...rrrr', { lo: 36, v: 0.95 }); a.mel('sopr', T1, { v: 0.85, legato: true, harm: true }); a.stab('stacc', 'x.xxx.xxx.xxx.xx', { lo: 49, n: 2, v: 0.8 }); } },
  { n: 'second theme, every floor', ch: C2, play(s, a) {
    cold(s, true); frost(s, 0.5); s.mel(['strings', 'violin', 'trumpet'], T2, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello', 'brass'], UNDER, { v: 0.95, legato: true }); s.mel([{ p: 'celesta', up: 2 }], "z4 c'afc|z4 bgeB|z4 afdA|z4 gecG|z4 bfdB|z4 aecA|z4 gfdB|z4 c'g^ec|z4 d'afd|z4 e'bge|z4 c'afc|z4 c'aec|z4 bfdB|z4 g^ecG|z4 afcA|fac'a f2z2", { v: 0.8, free: true }); s.pad('choir', { lo: 54, v: 0.8 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    a.mel('sopr', T2, { v: 1, legato: true }); a.stab('stacc', 'x.xxx.xxx.xxx.xx', { lo: 49, n: 2, v: 0.9 }); a.low('timp', 'r...r.r.r...rrrr', { lo: 36, v: 0.95 }); } },
], { room: { time: 2.4 } });
