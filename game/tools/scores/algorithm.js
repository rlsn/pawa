// THE ALGORITHM: "You May Also Like: Losing". A minor, over a beat that somebody has measured. The first theme has sixteen bars and a hook in every fourth, because that is when you
// would have stopped listening; it leans forward, and a little further forward, and at the end it has you. The second falls from chord to chord like somebody scrolling. In the middle
// it recommends things: a doorbell, a steel pan, somebody's electric guitar. If you have met the others you will know whose they were
'use strict';
const { compose } = require('../score.js');
const T1 = "e2z d zcA2|c3d c2A2|G2c2 e3g|d6 cd|e2z d zcA2|a3g f2c2|f2e2 d2A2|B2^G2 e4|a2z g zfc2|b2z a zgd2|g3b e2g2|a6 ga|f3a d'2a2|c'3a f2a2|^g2b2 e2g2|a6 z2", C1 = 'Am F C G Am F Dm E7 F G Em Am Dm F E7 Am';
const T2 = "a6 gf|g4 d4|e6 dc|e4 a4|c'6 ba|b3a g2d2|c'3b a2e2|g4 a2b2|d'4 a3f|b4 g3d|c'4 g3e|a4 f3c|d2f2 a3b|^g2e2 b3^g|a3b c'2e2|a6 z2", C2 = 'F G C Am F G Am Am/G Dm G C F Bm7b5 E7 Am Am';
/** Everybody who liked this */
const LIKE = "z8|z8|z8|z4 zb.d'.z|z8|z8|z8|z4 z^g.b.z|z8|z8|z8|z4 zc'.e'.z|z8|z8|z8|z2c.e. a.c'.e'z", SCROLL = "z4 z2c'a|z4 z2bg|z4 z2gc|z4 z2c'e|z4 z2fc|z8|z8|z8|z8|z8|z8|z8|z8|z8|z8|z2ec Aceg".replace('Aceg', 'A2z2'), BASE = "A4 F4|G4 B4|G4 E4|E4 C4|F4 A4|D4 G4|E4 C4|D4 G4|F4 D4|G4 B4|E4 G4|F4 A4|D4 F4|E4 ^G4|E4 C4|A,6 z2";
const beat = (s, big) => { s.drums({ k: 'x...x...x...x...', o: '..x...x...x...x.', p: '....x.......x...', ...(big ? { s: '....X.......X..o', x: 'xoxoxoxoxoxoxoxo' } : {}) }); }, count = (s, v = 0.5) => s.arp('blip', '0..2..1.0..2..1.', { lo: 57, v }), stabs = (s, v = 0.6) => s.stab('super', '..x..x....x..x..', { lo: 57, n: 3, v, len: 0.16 }), roll = (s, i) => s.drums({ s: 'x..x..x.x.x.xxxx', glitch: '..............x.' }, { from: i, to: i + 1 });
const ACID = '0...0.3...0.2...';

compose('algorithm', { bpm: 158, key: 'Am', floor: { bass: ['synbass', 'bass'], fig: '..r...r...r...r.', lo: 33, pad: 'strings', plo: 55, pv: 0.6 } }, [
  { n: 'loading', ch: 'Am F C G Am F E7 E7', dyn: [0.74, 1], floor: { from: 4, pad: 2 }, play(s) { count(s, 0.75); s.drums({ k: 'x...x...x...x...' }, { from: 2 }); s.drums({ o: '..x...x...x...x.' }, { from: 4 }); s.mel(['blip', { p: 'ep' }], "z8|z8|z8|z8|e2z d zcA2|c3d c2A2|^G2B2 e2d2|^g2e2 b4", { v: 0.95 }); roll(s, 7); s.rise(8, 6, 0.18); } },
  { n: 'first theme: the hook', ch: C1, dyn: [0.88, 0.94], play(s, a) {
    beat(s); count(s, 0.45); s.mel([{ p: 'lead', up: 0 }, { p: 'ep', up: 2 }], T1, { v: 1 }); s.mel('strings', T1.split('|').slice(8).join('|'), { at: 8, v: 0.7 }); s.mel(['blip', 'super'], LIKE, { v: 0.9, harm: true }); roll(s, 15);
    a.arp('acid', ACID, { lo: 45, v: 1, len: 1.6 }); a.mel('robot', "a4 z4|a4 z4|g4 z4|d4 z4|a4 z4|a4 z4|d4 z4|e4 z4|a4 z4|b4 z4|g4 z4|a4 z4|d4 z4|a4 z4|e4 ^g4|a4 z4", { oct: -1, v: 0.9 }); a.drums({ palm: '....x..x....x.x.' }); } },
  // people like you also liked
  { n: 'second theme: scrolling', ch: C2, dyn: [0.95, 1], play(s, a) {
    beat(s, true); stabs(s, 0.55); s.mel(['strings', 'lead', { p: 'violin', up: -2 }], T2, { v: 1, legato: true }); s.mel(['cello', 'trombone'], BASE, { v: 0.8 }); s.mel('blip', SCROLL, { v: 0.85 }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.18); roll(s, 7);
    a.arp('acid', '0.0.3.0.2.0.3.2.', { lo: 45, v: 1, len: 1.2 }); a.mel('shred', T2, { oct: -1, v: 0.85 }); a.drums({ palm: '....x..x....x.x.' }); } },
  // a doorbell, a steel pan, a saxophone, something cold; a guitar, a brass band, a piano, and somebody who sounds like you
  { n: 'development: recommended for you', ch: 'Am Am F F Dm Dm E7 E7', dyn: 0.88, play(s, a) {
    beat(s); count(s, 0.35); s.mel([{ p: 'harpsi', up: 5 }, 'tubular'], "e'2c'2 zc'.c'.c'.|z8|z8|z8|z8|z8|z8|z8", { v: 1 }); s.mel([{ p: 'pan', up: 5 }], "z8|e'3d'3c'2|z8|z8|z8|z8|z8|z8", { v: 1 }); s.mel(['sax'], "z8|z8|zfac'5|z8|z8|z8|z8|z8", { v: 1 }); s.mel([{ p: 'celesta', up: 5 }], "z8|z8|z8|c'4 c'.c'.a2|z8|z8|z8|z8", { v: 1 }); s.mel([{ p: 'twang', up: 5 }], "z8|z8|z8|z8|z2ac' d'_e'd'c'|z8|z8|z8", { v: 1 }); s.mel(['accord', 'trumpet'], "z8|z8|z8|z8|z8|f.f.z a.a.z d'2|z8|z8", { v: 1 }); s.mel([{ p: 'grand', up: 4 }], "z8|z8|z8|z8|z8|z8|e'2f'2 e'4|z8", { v: 1 }); s.mel(['theremin', 'sync'], "z8|z8|z8|z8|z8|z8|z8|e.e'.^d'2 z2b2", { v: 1 }); roll(s, 7);
    a.arp('acid', ACID, { lo: 45, v: 1, len: 1.6 }); a.mel('robot', 'a4 z4|a4 z4|f4 z4|f4 z4|d4 z4|d4 z4|e4 z4|e4 z4', { v: 0.9 }); a.drums({ p: '......x......x..' }); } },
  // because you are awake at three in the morning
  { n: 'variation 1: for you, piano', ch: 'Am F C G Am F Dm E7', dyn: 0.75, floor: 0.85, play(s, a) {
    s.mel([{ p: 'grand', up: 4 }], "e2ed c2A2|cAcd c2A2|G2ce g2e2|d2Bd g4|e2ed c2A2|a2ag f2c2|f2ed A2d2|B2^G2 e4", { v: 1 }); s.drums({ k: 'x...x...x...x...', x: '..x...x...x...x.' }); s.pad(['ooh'], { lo: 53, v: 0.55 }); s.arp('ep', '0...2...3...2...', { lo: 48, v: 0.75, len: 3 });
    a.arp('acid', '0...........2...', { lo: 45, v: 0.9, len: 3 }); a.low('reese', 'r---------------', { lo: 33, v: 0.75 }); a.mel('sopr', "e8|f8|e8|d8|e8|f8|f8|e8", { v: 0.75, legato: true }); } },
  { n: 'development: engagement', ch: 'F G Am C Dm Dm E7 E7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel(['lead', 'strings'], "a2z g zfa2|b2z a zgb2|c'2z b zac'2|e'2z d' zc'g2|f3a d'2a2|d'3c' a2f2|^g2b2 e2g2|b2^g2 b2d'2", { v: 1 }); s.mel(['trombone', 'cello'], "F4 A4|G4 B4|A4 c4|G4 E4|D4 F4|F4 D4|E4 ^G4|E4 B,4", { v: 0.9 }); s.drums({ k: 'x...x...x...x...', o: '..x...x...x...x.', p: '....x.......x...' }, { to: 4 }); count(s, 0.5); s.build({ bass: 'synbass', lo: 28 });
    a.arp('acid', '0123234534564567', { lo: 45, v: 1 }); a.mel('robot', 'f2f2 f2f2|g2g2 g2g2|a2a2 a2a2|g2g2 g2g2|d2d2 d2d2|d2d2 d2d2|e2e2 e2e2|eeee eeee', { oct: -1, v: 0.85 }); } },
  // the numbers are excellent. Everybody whose things these were is here
  { n: 'variation 2: guitar and orchestra', ch: C1, play(s, a) {
    beat(s, true); s.mel([{ p: 'twang', up: 2 }, { p: 'solo', up: 1 }, 'trumpet'], T1, { v: 1, harm: true, hv: 0.5 }); s.mel(['strings', 'violin'], "e8|f8|e8|g8|e8|f8|a8|^g8|a8|b8|g8|e8|f8|a8|e4 ^g4|e6 z2", { v: 0.7, legato: true, free: true }); s.mel([{ p: 'pan', up: 1 }, 'accord', 'harpsi'], LIKE, { v: 0.95, harm: true }); stabs(s, 0.5); s.mel(['trombone', 'cello'], "A,4 E4|A,4 C4|C4 G4|B,4 D4|A,4 E4|F4 C4|D4 F4|E4 ^G,4|F4 A4|G4 D4|E4 B,4|A,4 C4|D4 F4|F4 A,4|E4 ^G,4|A,6 z2", { v: 0.85 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    a.arp('acid', '0.0.3.0.2.0.3.2.', { lo: 45, v: 1, len: 1.2 }); a.mel([{ p: 'crew' }, { p: 'crew', oct: -1 }], 'A8|A8|G8|G8|A8|A8|A8|^G8|A8|B8|G8|A8|A8|A8|^G8|A8', { v: 0.95 }); a.stab('gtr', 'X..X..X.X..X..X.', { lo: 40, n: 1, v: 0.8 }); a.drums({ palm: '....x..x....x.x.' }); } },
  { n: 'second theme, everybody watching', ch: C2, play(s, a) {
    beat(s, true); stabs(s, 0.55); s.mel(['trumpet', 'strings', 'lead', { p: 'violin' }], T2, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['cello', 'trombone'], BASE, { v: 0.9 }); s.arp({ p: 'harpsi', up: 1 }, '0213021302130213', { lo: 57, v: 0.5 }); s.pad(['choir'], { lo: 55, v: 0.7 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7); roll(s, 15);
    a.arp('acid', '0.0.3.0.2.0.3.2.', { lo: 45, v: 1, len: 1.2 }); a.mel('shred', T2, { oct: -1, v: 0.9, harm: true }); a.stab('gtr', 'X..X..X.X..X..X.', { lo: 40, n: 1, v: 0.8 }); a.drums({ palm: '....x..x....x.x.' }); } },
], { room: { time: 1.5 } });
