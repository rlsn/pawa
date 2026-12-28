// THE ALGORITHM: "You May Also Like: Losing". A minor, and it starts with one note, because it does not know you yet. It adds one more in every bar and watches what you do. By the time the beat comes in
// it has the four chords that everybody likes and a hook that will not leave. The second theme is the feed: it falls and falls, a fifth at a time, and there is no
// bottom. In between it recommends you something that belongs to somebody else. If you have been to a certain front door you will know whose it was
'use strict';
const { compose } = require('../score.js');
const LIKED = 'Am F C G Am F Dm E7 Am F C G Dm F E7 Am', FEED = 'Dm7 G7 Cmaj7 Fmaj7 Bm7b5 E7 Am A7 Dm7 G7 Cmaj7 Fmaj7 Bm7b5 E7 Am E7';
const HOOK = "a2c'2 bae2|a2c'2 baf2|g2c'2 bge2|g2b2 d'bg2|a2c'2 e'd'c'2|a2c'2 baf2|d'3c' a2f2|^g4 b4|a2c'2 bae2|c'2c'd' c'af2|e'2e'd' c'ge2|d'2d'c' bgd2|f2a2 d'c'a2|c'3a f2a2|b2^g2 e'd'b2|a2a.a. a2z2";
const SCROLL = "f4 a2c'2|b6 ab|e4 g2b2|a6 ga|d4 f2a2|^g6 e2|c'4 e'4|^c'4 g4|a4 c'2d'2|d'6 c'b|g4 b2c'2|c'6 ba|f4 a2b2|b4 ^g2e2|a6 z2|z2b2 ^g2e2", THUMB = "D4 F4|zB,DF G4|C4 E4|zA,CF A4|B,4 D4|zB,E^G B4|A4 E4|G4 E4|F4 D4|zDFG B4|G4 E4|zCFA c4|D4 F4|^G4 E4|zCEA c4|B4 ^G4";
/** It has the first bars of another house, two notes lower. It says it wrote them */
const STOLEN = "E3^D E2A2|_B3A _B2d2|c3B A2E2|^G6 AB", COPY = "e3^d e2a2|_b3a _b2d'2|c'3b a2e2|^g6 ab";
/** Threes over fours: it comes round again before you are done with it */
const loop = (s, v = 0.6, o = {}) => s.arp('blip', '0.2.41.3.', { lo: 57, v, acc: 9, ...o }), house = (s, big, o = {}) => s.drums(big ? { k: 'x...x...x...x...', p: '....x.......x...', o: '..x...x...x...x.', h: 'x.xxx.xxx.xxx.xx', s: '....x.......x..o' } : { k: 'x...x...x...x...', p: '....x.......x...', h: '..x...x...x...x.' }, o), roll = (s, i) => s.drums({ s: 'x.x.x.x.xxxxXXXX' }, { from: i, to: i + 1 });
const stab = (s, v = 0.55) => s.stab('super', '..x..x....x..x..', { lo: 57, n: 3, v, len: 0.18 }), engage = (a, v = 0.8) => { a.low('acid', 'r.ro.r5.r.ro.7.r', { lo: 45, v }); a.stab('gtr', 'X..X..X.X..X..X.', { lo: 40, n: 1, v: v + 0.05 }); };

compose('algorithm', { bpm: 162, key: 'Am', floor: { bass: ['synbass', { p: 'bass', up: -3 }], fig: '..r...r...r...r.', lo: 33, pad: 'strings', plo: 55, pv: 0.45 } }, [
  // one note. Did you like it? Two notes
  { n: 'getting to know you', ch: 'Am F C G Am F E7 E7', dyn: [0.68, 1], floor: { from: 4, pad: 4 }, play(s) {
    s.mel(['blip', { p: 'glass', up: -2 }], "a2z2 z4|a2c'2 z4|g2c'2 b2z2|g2b2 d'b z2|a2c'2 bae2|a2c'2 baf2|^g2b2 e'd'b2|b.b.b.b. ^g.b.e'.z", { v: 1 }); s.drums({ t: 'x...x...x...x...' }); s.drums({ k: 'x...x...x...x...' }, { from: 2, to: 7 }); s.drums({ h: '..x...x...x...x.' }, { from: 4 }); loop(s, 0.45, { from: 4 }); roll(s, 7); s.rise(8, 8, 0.25); } },
  { n: 'everybody likes this', ch: LIKED, dyn: [0.88, 0.96], play(s, a) {
    house(s); loop(s, 0.45); stab(s, 0.5); s.mel(['sync', { p: 'blip', up: 2 }], HOOK, { v: 1 }); s.mel(['violin', { p: 'ooh', up: 2 }], HOOK.split('|').slice(8).join('|'), { at: 8, v: 0.8 }); s.hit('crash', 0, 0.2); roll(s, 7);
    engage(a); a.mel('robot', "A6 z2|A6 z2|G6 z2|G6 z2|A6 z2|A6 z2|F6 z2|^G4 B4|c6 z2|c6 z2|c6 z2|B6 z2|A6 z2|A6 z2|^G4 B4|A2A.A. A2z2", { v: 0.95 }); a.drums({ T: 'X.....x.........' }); } },
  // it goes on down there. It always goes on
  { n: 'the feed', ch: FEED, dyn: [0.94, 1], play(s, a) {
    house(s, true); s.arp('blip', '4321043210', { lo: 57, v: 0.55, acc: 5 }); s.mel(['strings', 'lead', 'violin'], SCROLL, { v: 1, legato: true }); s.mel(['cello', { p: 'moog', up: -3 }], THUMB, { v: 0.85 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    engage(a); a.mel('shred', SCROLL, { oct: -1, v: 0.9, harm: true, legato: true }); a.drums({ T: 'X.....x...X.....' }); } },
  // because you visited: a front door
  { n: 'because you visited', ch: 'Am Bb/A Am E7 Am Bb/A Am E7', dyn: [0.72, 0.86], floor: { from: 4, pad: 0 }, play(s, a) {
    s.arp({ p: 'harpsi', up: 1 }, '2102102102103132', { lo: 57, v: 0.5, acc: 3 }); s.mel(['cello', { p: 'violin', up: -3 }], STOLEN, { v: 1 }); s.mel(['violin', { p: 'blip', up: 2 }], COPY, { at: 4, v: 0.95 }); s.mel('tubular', "e4 c4|z8|e4 c4|z8|e4 c4|f4 d4|e4 c4|z8", { v: 0.7 }); s.drums({ k: 'x..x..x..x..x.x.' }, { to: 4 }); s.drums({ knock: '........x.x.x...' }, { from: 3, to: 4 }); house(s, false, { from: 4 }); s.drums({ glitch: '............x...' }, { from: 4 });
    a.low('growl', 'r---------------', { lo: 33, v: 0.9 }); a.drums({ glitch: 'x.....x.........', door: 'X...............' }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 40, n: 1, len: 'on', v: 0.65 }); } },
  { n: 'are you still there', ch: 'F F G G E7/G# E7/G# E7 E7', dyn: [0.82, 1], rises: true, play(s, a) {
    const STAY = "a2c'2 a4|a2c'2 a2c'2|b2d'2 b4|b2d'2 b2d'2|b2e'2 b2e'2|bbe'b be'b^g|e'2b2 ^g2b2|b.b.b.b. ^g.b.e'.z"; loop(s, 0.5); s.mel(['sync', 'trumpet', 'blip'], STAY, { v: 1 }); house(s, false, { to: 4 }); s.build({ lo: 33, bass: 'synbass' });
    engage(a, 0.9); a.mel('shred', STAY, { oct: -1, v: 0.95, harm: true }); a.drums({ T: 'X...X...X...X...' }); } },
  // of course you are
  { n: 'everybody likes this too', ch: LIKED, play(s, a) {
    house(s, true); loop(s, 0.55); stab(s, 0.6); s.mel(['sync', 'trumpet', 'violin'], HOOK, { v: 1, harm: true, hv: 0.45 }); s.mel(['cello', 'trombone'], "A,4 E4|F4 C4|E4 G4|D4 G4|E4 A4|F4 A4|F4 D4|E4 ^G4|A,4 E4|F4 C4|E4 G4|D4 G4|F4 A4|F4 C4|E4 ^G4|A2A.A. A2z2", { v: 0.85 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); roll(s, 7); roll(s, 15);
    engage(a, 0.9); a.mel('robot', HOOK, { oct: -1, v: 0.95 }); a.mel('shred', "c'8|c'8|c'8|b8|a8|a8|b4 ^g4|a4 z4", { at: 8, v: 0.95, harm: true, legato: true }); a.drums({ T: 'X.....x...X.....', d: 'x.x.x.x.x.x.x.x.' }); } },
  { n: 'no bottom', ch: FEED, play(s, a) {
    house(s, true); s.arp('blip', '4321043210', { lo: 57, v: 0.55, acc: 5 }); stab(s, 0.45); s.mel(['strings', 'lead', 'trumpet'], SCROLL, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['cello', 'trombone', { p: 'moog', up: -3 }], THUMB, { v: 0.95 }); s.pad('choir', { lo: 57, v: 0.7 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); roll(s, 7); roll(s, 15);
    engage(a, 0.9); a.mel('shred', SCROLL, { oct: -1, v: 0.95, harm: true, legato: true }); a.drums({ T: 'X.....x...X.....', d: 'x.x.x.x.x.x.x.x.' }); } },
], { room: { time: 1.4 } });
