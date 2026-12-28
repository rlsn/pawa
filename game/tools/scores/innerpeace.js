// INNER PEACE: "Breathe In, or Else". Bamboo flute, zither and drums from behind the garden wall, G minor. The hook is one breath: three quick steps in, hold it. Then nothing.
// Then out, by a semitone, slowly. Between two breaths you hear the drum that is counting them. The second theme is what you should be seeing with your eyes closed. The flute asks
// kindly, the zither asks again, and after that it is the shamisen, which does not ask
'use strict';
const { compose } = require('../score.js');
const T1 = "gab2 a4|z2d2 e2d2|gab2 d'4|z2b2 a4|gab2 a4|z2d2 e2g2|^fga2 d'4|g4 z4", C1 = 'Gm Eb Gm D7 Gm Cm D7 Gm', T1B = "gab2 a4|z2d2 e2d2|gab2 d'4|z2e'2 d'4|gab2 g'4|z2e'2 d'2b2|c'ba2 ^f4|g4 z4";
const T2 = "g'4 d'2e'2|d'6 z2|c'4 g2a2|b6 z2|g'4 d'2e'2|f'4 d'4|e'4 c'2b2|a6 z2", C2 = 'Eb Bb Cm Gm Eb Bb Cm D7', T2B = "g'4 d'2e'2|d'6 z2|c'4 g2a2|b6 z2|b'4 a'2g'2|f'4 d'4|e'2d'2 a2^f2|g6 z2", C2B = 'Eb Bb Cm Gm Eb Bb D7 Gm';
/** The drum that counts: it only beats where the flute holds its breath */
const COUNT = '....X.X.........X...............', garden = (s, v = 0.6) => s.arp({ p: 'koto', up: 1 }, '0.2.1.2.3.2.1.2.', { lo: 50, v }), wall = (s, big) => { s.drums(big ? { k: 'x..x..x.x..x..x.', T: 'X.......X...X.X.', s: '....X.......X...', x: 'x.xxx.xxx.xxx.xx' } : { T: 'X.......X.......', w: '......x.......xx', x: '..x...x...x...x.' }); }, fill = (s, i) => s.drums({ T: 'X..X..X.X.X.XXXX' }, { from: i, to: i + 1 });
const om = (a, l, o = {}) => a.mel(['mantra', { p: 'mantra', oct: -1 }], l, { v: 0.95, len: 0.7, free: true, ...o }), OM = 'GGG2 z4|z4 G2G2|GGG2 z4|z4 ^F2F2|GGG2 z4|z4 G2G2|^FFF2 z4|G2G2 G2z2', OM2 = 'G8|F8|E4 G4|G8|G8|F8|E8|^F8', OM2B = 'G8|F8|E4 G4|G8|G8|F8|^F8|G8';

compose('innerpeace', { bpm: 158, key: 'Gm', floor: { bass: ['bass', 'low'], fig: 'r..r..r.r..r..5.', lo: 31, pad: 'strings', plo: 53, pv: 0.55 } }, [
  { n: 'sit', ch: 'Gm Gm Eb Eb Cm Cm D7 D7', dyn: [0.7, 1], floor: { from: 4 }, play(s) { s.note('gong', 0, 'G,', 10, 0.8); garden(s, 0.65); s.drums({ in: 'x...............................................................', out: '................................x...............................' }); s.mel('shaku', "z8|z8|d6 z2|e2d6|z8|g2e6|a6 z2|z4 ^fga2", { v: 0.95, legato: true, free: true }); s.drums({ T: '................X.....X.X.......' }); s.drums({ x: '..x...x...x...x.' }, { from: 4 }); fill(s, 7); s.rise(8, 6, 0.2); } },
  { n: 'first theme: bamboo flute', ch: C1 + ' ' + C1.replace('Gm D7 Gm Cm', 'Gm Cm Gm Eb'), dyn: [0.86, 0.94], play(s, a) {
    garden(s, 0.5); wall(s); s.mel([{ p: 'shaku', up: 2 }], T1, { v: 1, legato: true }); s.mel([{ p: 'shaku', up: 1 }, { p: 'koto', up: 5 }], T1B, { at: 8, v: 1, legato: true }); s.drums({ T: '........X.X.....X...............' }, { from: 8 }); s.mel('pizz', "z8|z8|z8|z8|z8|z8|z8|z4 g.d'.g'.z", { v: 0.9, oct: 0 }); fill(s, 15);
    om(a, OM); om(a, OM, { at: 8 }); a.mel({ p: 'shami', up: 2 }, "z4 zd.d.d.|z8|z4 zd.d.d.|z8|z4 zd.d.d.|z8|z4 zd.d.d.|z4 g.g.g.z", { v: 0.95 }); a.mel({ p: 'shami', up: 2 }, "z4 zd.d.d.|z8|z4 zd.d.d.|z8|z4 zd.d.d.|z8|z4 zd.d.d.|z4 g.g.g.z", { at: 8, v: 0.95 }); a.drums({ palm: '....x.......x...' }); } },
  // picture a lake
  { n: 'second theme: the lake', ch: C2 + ' ' + C2B, dyn: [0.94, 1], play(s, a) {
    s.arp({ p: 'koto', up: 1 }, '0213021302130213', { lo: 50, v: 0.55 }); wall(s, true); s.mel(['violin', 'strings'], T2, { v: 1, legato: true }); s.mel(['violin', 'strings', 'shaku'], T2B, { at: 8, v: 1, legato: true }); s.mel({ p: 'koto', up: 4 }, "z8|z4 f'.d'.b.z|z8|z4 d'.b.g.z|z8|z8|z8|z4 d.^f.a.z", { v: 0.95 }); s.mel({ p: 'koto', up: 4 }, "z8|z4 f'.d'.b.z|z8|z4 d'.b.g.z|z8|z8|z8|z4 g.b.d'.z", { at: 8, v: 0.95 }); s.pad('chant', { lo: 55, v: 0.55, from: 8 }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.2);
    om(a, OM2 + '|' + OM2B, { len: 0.95 }); a.strum({ p: 'shami', up: 2 }, 'X.......X.x.X...', { lo: 55, n: 3, v: 0.9 }); a.drums({ T: 'X.x...X...X.....', palm: '....x.......x...' }); } },
  // again. In... The water never stopped
  { n: 'variation 1: zither, alone', ch: C1, dyn: 0.74, floor: 0.85, play(s, a) {
    s.mel([{ p: 'koto', up: 6 }], "gab2 a2a.a.|z2d2 e2d2|gab2 d'2d'.d'.|z2b2 a4|gab2 a2a.a.|z2d2 e2g2|^fga2 d'2^f'2|g'4 z4", { v: 1 }); s.mel('cello', 'G8|B8|G8|^F8|G8|G8|^F8|G6 z2', { oct: -1, v: 0.85, legato: true }); s.drums({ in: 'x...............................................................', out: '................................x...............................', x: '..x...x...x...x.', T: COUNT });
    om(a, OM, { v: 0.8 }); a.low('growl', 'r---------------', { lo: 38, v: 0.75 }); a.drums({ palm: '....x.......x...' }); } },
  // ...and out
  { n: 'development: hold it', ch: 'Gm Cm Eb Gm Cm D7 D7 D7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel([{ p: 'shami', up: 4 }, 'violin'], "gab2 b4|c'd'e'2 e'4|e'f'g'2 g'4|z2d'2 g'2d'2|gab2 c'd'e'2|^fga2 d'^f'a'2|^f'g'a'2 f'g'a'2|a'a'a'a' a'a'a'a'", { v: 1 }); s.drums({ T: 'X.....X.X.....X.', k: 'x...x...x...x...', x: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); s.build({ lo: 31, drum: 'T' }); s.drums({ s: '........xxxxXXXX' }, { from: 7 });
    om(a, 'GGG2 G4|GGG2 G4|GGG2 G4|z2G2 B2G2|GGG2 GGG2|^FFF2 FFF2|AAA2 AAA2|dddd dddd', { oct: 1, v: 1, len: 0.8 }); a.drums({ T: 'X.xxX.xxX.xxX.xx' }); } },
  // the shamisen does not ask
  { n: 'variation 2: shamisen', ch: C1 + ' ' + C1.replace('Gm D7 Gm Cm', 'Gm Cm Gm Eb'), play(s, a) {
    wall(s, true); s.mel([{ p: 'shami', up: 5 }, 'trumpet'], "gab2 a.a.a2|z2d2 e2d2|gab2 d'.d'.d'2|z2b2 a4|gab2 a.a.a2|z2d2 e2g2|^fga2 d'.d'.d'2|g4 z4", { v: 1 }); s.mel([{ p: 'shami', up: 5 }, 'trumpet', 'violin'], T1B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel(['trombone', 'brass'], 'z4 G.G.G2|z8|z4 G.G.G2|z8|z4 G.G.G2|z8|z4 ^F.F.F2|z4 G4', { oct: 0, v: 0.9 }); s.mel(['trombone', 'brass'], 'z4 G.G.G2|z8|z4 G.G.G2|z8|z4 B.B.B2|z8|z4 A.A.A2|z4 G4', { at: 8, v: 0.9 }); garden(s, 0.55); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); fill(s, 7); fill(s, 15);
    om(a, OM, { v: 1 }); om(a, OM, { at: 8, v: 1 }); a.drums({ T: 'X.xxX.x.X.xxX.x.', a: '....x.......x...' }); a.strum({ p: 'shami', up: 2 }, 'X.xxX...X.xxX...', { lo: 55, n: 1, v: 0.9 }); } },
  { n: 'second theme, eyes open', ch: C2 + ' ' + C2B, play(s, a) {
    s.arp({ p: 'koto', up: 1 }, '0213021302130213', { lo: 50, v: 0.6 }); wall(s, true); s.mel(['violin', 'strings', 'trumpet'], T2, { v: 1, legato: true }); s.mel(['violin', 'strings', 'trumpet', { p: 'shaku' }], T2B, { at: 8, v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello'], "z4 B2G2|gab2 z4|z4 B2G2|gab2 z4|z4 B2G2|z4 F2B2|z4 G2E2|^fga2 d4|z4 B2G2|gab2 z4|z4 B2G2|gab2 z4|z4 B2G2|z4 F2B2|z4 D2^F2|gab2 g4", { oct: 0, v: 0.8, free: true }); s.pad(['chant', 'choir'], { lo: 55, v: 0.65 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); fill(s, 7); fill(s, 15);
    om(a, OM2 + '|' + OM2B, { len: 0.95, v: 1 }); a.strum({ p: 'shami', up: 3 }, 'X..xX.x.X..xX.x.', { lo: 55, n: 3, v: 0.9 }); a.drums({ T: 'X.xxX.x.X.xxX.x.', a: '....x.......x...' }); } },
], { room: { time: 2 } });
