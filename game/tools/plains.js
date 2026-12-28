// The first region: "The Way Home". Piano, acoustic guitar and a saxophone, G major, about two minutes, and nothing in it keeps time but the guitar. The piano remembers something in
// four sentences; the saxophone has the long lines, over chords that lean on C minor for a bar because it was a good summer; and then the saxophone has the piano's tune.
// mus_plains always plays. fight_plains is the drummer, a bass and a guitar that is strummed, for when somebody starts shooting. Usage: node game/tools/plains.js
'use strict';
const { Song } = require('./band.js'), { view } = require('./score.js');
const A = "z2GA B3d|A6 FG|G3A B2d2|f4 d4|e3d B2G2|B3A G4|A2c2 e3d|d6 z2|z2GA B3d|^d3f b4|g3f e2B2|d4 =f2d2|e3g e2d2|_e3g e2c2|B2d2 A2c2|G6 z2", CA = 'G D/F# Em7 Bm7 Cmaj7 G/B Am7 D7 G B7/D# Em7 G7 Cmaj7 Cm6 G/D:2 D7:2 G';
const B = "g6 ed|f6 ga|b6 af|g6 z2|e6 ge|d4 c2A2|B6 d2|=f6 ed|e6 g2|a6 gf|^d3f b4|g6 ab|c'6 ba|g6 _e2|d8|c4 A4", CB = 'Cmaj7 D Bm7 Em7 Am7 D7 Gmaj7 G7 Cmaj7 D B7 Em7 Am7 Cm6 D7sus4 D7';
/** The saxophone does not hurry through the piano's tune: it holds what it likes */
const A2 = "z2GA B3d|A6 FG|G3A B2d2|f6 ed|e3d B2G2|B6 AG|A2c2 e3d|d6 z2|z2GA B3d|^d3f b4|g3f e2B2|d4 =f3d|g6 ed|_e3g e2c2|B2d2 A2c2|G6 z2";
const REPLY = "z8|z2f/e/d/A/ F4|z8|z8|z8|z4 z2dB|z8|z2f2 a2f2|z8|z8|z8|z8|z4 c'2b2|z4 c'2g2|z8|z2d2 g2b2", UNDER = "z4 G2B2|z4 A2F2|z4 F2A2|z2B2 e4|z4 E2G2|z4 F2A2|z2d2 g4|z4 d2B2|z4 G2B2|z4 A2d2|z4 F2A2|z2B2 e4|z4 E2A2|z4 _E2G2|z2G2 A2d2|z2F2 A2d2";
const how = { bpm: 92, key: 'G', bar: 4, intro: 4, bars: 48, seam: 2, dyn: [[0, 16, 0.7, 0.85], [16, 80, 0.88, 0.9], [80, 144, 0.92, 1], [144, 208, 1, 0.9]] };

const S = new Song('plains', how), F = new Song('plains+', how, S), at = i => 16 + i * 16 * 4; S.chords(0, 'G D/F# Em7 D7'); [CA, CB, CA].forEach((c, i) => S.chords(at(i), c)); for (const q of [S, F]) q.carry = true;
{ const s = i => view(S, i < 0 ? 0 : at(i), i < 0 ? 16 : 64, 4, 'G'), pick = (v, o = {}) => (q => q.arp('nylon', '0.2.3.2.1.3.2.3.', { lo: 43, v, len: 3, ...o }));
  let q = s(-1); pick(0.85)(q); q.mel({ p: 'grand', up: 2 }, 'z8|z8|z4 B2d2|A6 z2', { v: 0.75 });
  q = s(0); pick(0.95)(q); q.mel({ p: 'grand', up: 3 }, A, { v: 0.85 }); q.low({ p: 'grand', up: 0 }, 'r-------5-------', { lo: 36, v: 0.8 }); q.pad('strings', { lo: 55, v: 0.6 }); q.mel('sax', 'z8|z8|z8|z8|z8|z8|z8|z4 d4|d6 z2|z8|z8|z8|z8|z8|z8|z4 G2B2', { v: 0.55, legato: true, free: true });
  q = s(1); pick(0.95)(q); q.mel({ p: 'sax', up: 0 }, B, { v: 0.85, legato: true }); q.mel({ p: 'grand', up: 1 }, UNDER, { v: 0.62 }); q.low('grand', 'r-------5-------', { lo: 36, v: 0.8 }); q.low('pizz', 'r.......5.......', { lo: 38, v: 0.7 }); q.pad('strings', { lo: 55, v: 0.75 });
  q = s(2); pick(0.95)(q); q.mel({ p: 'sax', up: 0 }, A2, { v: 0.85, legato: true }); q.mel({ p: 'grand', up: 2 }, REPLY, { v: 0.7, free: true }); q.stab('grand', 'x.......x.......', { lo: 55, n: 3, v: 0.45, len: 1.6 }); q.low('grand', 'r-------5-------', { lo: 36, v: 0.8 }); q.low('pizz', 'r.......5.......', { lo: 38, v: 0.7 }); q.pad('strings', { lo: 55, v: 0.75 }); q.mel('cello', 'z8|z8|z8|z8|G6 z2|D6 z2|E6 z2|F6 z2|G6 z2|A6 z2|G6 z2|=F6 z2|G6 z2|G6 z2|G4 F4|G6 z2', { oct: -1, v: 0.6, legato: true });
  S.save('mus_plains', { lufs: -17.5, room: { time: 2 } }); }
{ const s = view(F, 0, 208, 4, 'G'); // out on the road: brushes first, then sticks
  s.drums({ k: 'x.....x...x.....', s: '....x..-.-..x..-', h: 'x.x.x.x.x.x.x.x.' }); s.drums({ b: '..x...x...x...x.' }, { from: 4 }); s.drums({ k: '..............x.', o: '..............x.' }, { from: 20 }); for (let i = 3; i < 52; i += 8) s.drums({ 1: '........x.x.....', 3: '............x.x.' }, { from: i, to: i + 1 }); for (const i of [4, 20, 36]) s.hit('crash', i, 0.13);
  s.low('bass', 'r.....r.5...r.u.', { lo: 31, v: 0.95 }); s.strum('nylon', 'X..xX.xxX..xX.xx', { lo: 50, v: 0.85 }); s.stab('stacc', '..x...x...x...x.', { lo: 55, n: 3, v: 0.6, from: 20 });
  F.save('fight_plains', { lufs: -14.5, mono: true, room: { time: 1.2 } }); }
