// THE HEADHUNTER: "An Exciting Opportunity". A tango, B minor, and a fast one: it takes you by the hand and does not let go. The hook is a beckoning finger, two quick notes and a
// long one, and from there the first theme talks for sixteen bars without repeating itself: an invitation, a compliment, a promise, and a door that closes behind you. The second
// theme means it. The heel and the castanet walk round your chair the whole time
'use strict';
const { compose } = require('../score.js');
const T1 = "^EF|d6 cB|c6 B^A|e3d c2^A2|B4 z2de|g4 f3e|d2f2 b4|b2g2 e3d|c2^A2 F2ga|b3a g2d2|c'3b a2e2|d'3c' a2f2|b6 ^ab|g2b2 e3g|f2d2 B3d|e2c2 ^A2c2|B6 z2", C1 = 'Bm F#7 F#7 Bm Em Bm C#m7b5 F#7 G A D Bm Em Bm F#7 Bm';
const T2 = "b6 ag|a2c'2 e'4|c'3b a2f2|b6 z2|d'6 c'b|c'3a e2a2|f3a d'2a2|^a4 c'4|d'3c' b2f2|b3a f2d2|g2b2 d'2b2|c'3b ^a2f2|e'4 d'2b2|c'2^a2 f2a2|b3c' d'2f2|b6 z2", C2 = 'G A F#m Bm G A D F#7 Bm Bm/A G F#7 Em F#7 Bm Bm';
/** The other voice in the room. It agrees with everything */
const CELLO = "F4 D4|^A,4 C4|C4 E4|D2B,2 D2F2|E4 B,4|D4 F4|G4 E4|^A,4 C4|D4 G4|E4 A4|F4 D4|F2D2 B,4|E4 G4|D4 B,4|C4 ^A,4|B,6 z2", LOW = "D4 G4|E4 A4|F4 C4|D2F2 B2F2|G4 D4|E4 C4|D4 F4|F4 ^A4|F4 D4|D4 F4|G4 D4|^A,4 C4|B,4 E4|F4 C4|D4 F4|F2D2 B,4", ECHO = "z8|z4 z2f.f.|z8|z4 b.f.d.z|z8|z4 z2f'.d'.|z8|z4 z2f.f.|z8|z8|z8|z4 d'.f.b.z|z8|z8|z8|z4 b.f.d.z";
const heel = (s, big) => { s.drums({ heel: 'X..x..X.X...X.X.', cast: '..x...xx..x...xx' }); s.drums(big ? { k: 'x..x..x.x...x...', s: '....X.......X.o.', h: 'x.x.x.x.x.x.x.x.' } : { k: 'x..x..x.x...x...', r: '....x.......x...' }); s.stab(['accord', 'piano'], 'x..x..x.x...x...', { lo: 52, n: 3, v: big ? 0.65 : 0.5, len: 0.2 }); s.low('pizz', 'r..r..5.r...5.u.', { lo: 38, v: 0.95 }); };
const up = { pick: true, legato: true }, fill = (s, i) => s.drums({ 1: '........x..x....', 3: '............x.xx' }, { from: i, to: i + 1 });

compose('headhunter', { bpm: 160, key: 'Bm', floor: { bass: 'bass', fig: 'r..r..5.r...5.u.', lo: 30, pad: 'strings', plo: 55, pv: 0.55 } }, [
  { n: 'after you', ch: 'Bm Bm G G Em Em F#7 F#7', dyn: [0.75, 1], floor: { from: 4 }, play(s) { s.note('tubular', 0, 'B,', 6, 1); s.note('tubular', 4, 'B,', 6, 0.9); s.drums({ heel: 'X..x..X.X...X.X.' }); s.drums({ cast: '..x...xx..x...xx', k: 'x..x..x.x...x...' }, { from: 4 }); s.mel('violin', '^EF|d8-|d4 z2^AB|g8-|g4 z2^de|b6 ag|g4 z2ed|c6 e2|^a4', { ...up, v: 0.95 }); s.low('pizz', 'r..r..5.r...5.u.', { lo: 38, from: 4 }); s.drums({ s: 'x..x..x.x.x.xxxx' }, { from: 7 }); s.rise(8, 6, 0.18); } },
  { n: 'first theme: violin', ch: C1, dyn: [0.88, 0.94], play(s, a) {
    heel(s); s.mel([{ p: 'violin', up: 2 }], T1, { ...up, v: 1 }); s.mel(['cello'], CELLO, { v: 0.75, legato: true }); s.mel({ p: 'accord', up: 0 }, ECHO, { v: 0.85 }); fill(s, 15);
    a.strum('nylon', 'X..xo.X.X..xo.xx', { lo: 47, v: 1 }); a.mel('trombone', CELLO, { oct: 0, v: 0.8 }); a.drums({ palm: '....x..x....x.x.' }); } },
  // a rate above the market
  { n: 'second theme: accordion', ch: C2, dyn: [0.95, 1], play(s, a) {
    heel(s, true); s.mel([{ p: 'accord', up: 3 }, 'violin', 'strings'], T2, { v: 1, legato: true }); s.mel(['trombone', 'cello'], LOW, { v: 0.85 }); s.mel({ p: 'piano', up: 2 }, "z8|z8|z8|z2f'/d'/b/f/ d2z2|z8|z8|z8|z4 z2f'e'|z8|z8|z8|z8|z8|z8|z8|z2f/b/d'/b/ f2z2", { v: 0.95, free: true }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.18); fill(s, 7);
    a.strum('nylon', 'X..X..X.X...X.xx', { lo: 47, v: 1 }); a.mel('sax', T2, { oct: -1, v: 0.9, legato: true }); a.drums({ palm: 'x..x..x.x...x.xx' }); } },
  // the saxophone means every word of it
  { n: 'variation 1: saxophone', ch: 'Bm F#7 F#7 Bm Em Bm C#m7b5 F#7', dyn: 0.77, floor: 0.85, play(s, a) {
    s.mel([{ p: 'sax', up: 2 }], "^EF|d4 dcBc|c6 B^A|e2ed c2^A2|B4 z2de|g2gf e2f2|d2f2 b3a|g2b2 e3d|c2^A2 F4", { ...up, v: 1 }); s.drums({ heel: 'X..x..X.X...X.X.', cast: '..x...xx..x...xx', k: 'x.......x.......' }); s.low('pizz', 'r..r..5.r...5.u.', { lo: 38, v: 0.95 }); s.arp('nylon', '0.2.1.2.0.2.3.2.', { lo: 47, v: 0.75 }); s.note('tubular', 0, 'B,', 5, 0.8);
    a.mel('cello', CELLO.split('|').slice(0, 8).join('|'), { v: 0.95 }); a.strum('nylon', 'X..xo.X.X..xo.xx', { lo: 47, v: 0.8 }); a.drums({ palm: '....x.......x.x.' }); } },
  // it beckons, and each time it is standing a little closer
  { n: 'development: the finger', ch: 'Bm Em D G Em C#m7b5 F#7 F#7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel(['violin', 'accord'], "^EF|d4 f3d|e4 g3e|f4 a3f|g4 b3g|b3a g2e2|g3f e2c2|^a3b c'2a2|c'2^a2 c'2e'2", { ...up, v: 1 }); s.mel(['trombone', 'cello'], "B,4 z2D2|E4 z2G2|F4 z2A2|G4 z2B2|G4 E4|E4 G4|F4 E4|C4 ^A,4", { v: 0.9 }); s.drums({ heel: 'X..x..X.X...X.X.', cast: '..x...xx..x...xx', k: 'x..x..x.x...x...' }, { to: 4 }); s.low('pizz', 'r..r..5.r...5.u.', { lo: 38, v: 0.95, to: 4 }); s.stab(['accord', 'piano'], 'x..x..x.x...x...', { lo: 52, n: 3, v: 0.5, len: 0.2, to: 4 }); s.build({ lo: 30 });
    a.strum('nylon', 'X..xo.X.X..xo.xx', { lo: 47, v: 0.95 }); a.mel('sax', "z8|z8|z8|z8|e4 b4|g4 e4|f4 ^a4|c'8", { oct: -1, v: 0.9 }); a.drums({ palm: 'x..x..x.x.x.x.x.' }); } },
  // sign here
  { n: 'variation 2: trumpet and accordion', ch: C1, play(s, a) {
    heel(s, true); s.mel(['trumpet', { p: 'accord', up: 2 }], T1, { pick: true, v: 1, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello'], CELLO, { v: 0.95 }); s.mel(['strings', 'violin'], "f8|e8|c8|d6 z2|b8|f8|g4 e4|e4 c4|g8|e8|f8|f4 d4|e4 g4|f8|e4 c4|d6 z2", { v: 0.65, legato: true, free: true }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); fill(s, 7); s.drums({ s: 'x..x..x.x.x.xxxx' }, { from: 15 });
    a.strum('nylon', 'X..xX.X.X..xX.xx', { lo: 47, v: 1 }); a.mel('violin', ECHO, { v: 0.95, harm: true }); a.mel('sax', CELLO, { v: 0.85 }); a.drums({ palm: 'x..x..x.x.x.x.x.' }); } },
  // congratulations
  { n: 'second theme, signed', ch: C2, play(s, a) {
    heel(s, true); s.mel(['violin', 'strings', 'trumpet', { p: 'accord', up: 1 }], T2, { v: 1, legato: true, harm: true, hv: 0.6 }); s.mel(['trombone', 'cello'], LOW, { v: 0.95 }); s.mel({ p: 'piano', up: 2 }, "z8|z8|z8|z2f'/d'/b/f/ d2z2|z8|z8|z8|z4 z2f'e'|z8|z8|z8|z8|z8|z8|z8|z2f/b/d'/b/ f2z2", { v: 0.95, free: true }); s.pad('choir', { lo: 57, v: 0.65 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); fill(s, 7); s.drums({ s: '........x.x.xxxx' }, { from: 15 });
    a.strum('nylon', 'X.xXx.X.X.x.X.xx', { lo: 47, v: 1 }); a.mel('sax', T2, { oct: -1, v: 0.95, legato: true }); a.low('cello', 'r-------5-------', { lo: 42, v: 0.85 }); a.drums({ palm: 'x.xxx.xxx.xxx.xx' }); } },
]);
