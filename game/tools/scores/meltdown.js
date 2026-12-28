// MELTDOWN: "I Am CALM". Reactor 4 has feelings and has been told to breathe. F minor: a grand piano that cannot sit still, and a siren of a semitone, C and D flat, that gets into everything.
// Twice it stops, smiles, and plays you something nice in F major with a flute, to show how well this is going. You can hear the counter ticking under the smile. In
// between it is in love, with the entire orchestra
'use strict';
const { compose } = require('../score.js');
const RAGE = 'Fm Db/F Fm C7/E Fm Db Bdim7 C7 Fm Db/F Fm C7/E Db Gm7b5 C7 Fm', LOVE = 'Db Eb Cm7 Fm Bbm C7 Fm F7 Bbm Eb Ab Db Gm7b5 C7 Fm C7', NICE = 'F Dm7 Gm7 C7 F Dm7 Bdim7 C7';
const SIREN = "c'.c'.d'c' a2f2|d'3c' a2f2|c'.c'.d'c' f2a2|=e6 fg|a.a.ba f2c'2|d'.d'.e'd' a2f2|=b3a f2=d2|c'4 b2g2|c'.c'.d'c' a2f2|d'3c' a2d'2|c'.c'.d'c' c'2f2|=e3f g2b2|a3b a2f2|b3a g2d'2|c'3b g2=e2|f2f.f. f2z2";
const HEART = "a6 ba|g6 ag|b4 g2e2|c'6 bc'|d'6 c'd'|=e'4 c'2b2|a6 ga|=a4 c'2e'2|d'3c' b2f2|e'3d' b2g2|c'3b a2e2|a3g f2a2|b4 d'4|c'3b g2=e2|f4 a2c'2|c'.c'.d'c' b2g2";
const LUNGS = "zDFA d4|zEGB e4|C4 E4|zCFA c4|zB,DF B4|zC=EG B4|zCFA c4|F4 =A4|D4 F4|G4 E4|E4 C4|D4 F4|G4 B4|=E4 G4|zCFA c4|G4 =E4", SMILE = "=a4 c'2f2|=a3g f2=d2|b4 =d'2b2|g2=e2 c4|=a4 c'2f2|=a3g f2=d2|f2a2 =b2=d'2|c'.c'.d'c' c'4";
/** The left hand and the right hand are not speaking to each other */
const hands = (s, v = 0.7, o = {}) => { s.arp({ p: 'grand', up: 2 }, '0121324301213243', { lo: 60, v, ...o }); s.low({ p: 'grand', up: 2 }, 'r.o.r.o.r.o.r.5.', { lo: 36, v: v * 1.2, ...o }); };
const run = (s, big) => s.drums(big ? { k: 'x.x...x.x.x...x.', s: '....X..o....X.oo', h: 'x.x.x.x.x.x.x.x.' } : { k: 'x...x...x...x...', s: '....x.......x..o', h: '..x...x...x...x.' }), roll = (s, i) => s.drums({ s: 'x..x..x.xxxxXXXX' }, { from: i, to: i + 1 });
/** The counter. It counts a little faster every time you look */
const count = (s, n, o = {}) => s.drums({ t: ['x.....x...x.....', 'x..x.xx..x.xx..x', 'xxxxxxxxxxxxxxxx'][n] }, o), WAIL = "c8|d8|c8|c8|c8|d8|=B8|c8|c8|d8|c8|c8|d8|d8|c8|c8";

compose('meltdown', { bpm: 170, key: 'Fm', floor: { bass: ['bass', 'low'], fig: 'r.r.r.rr.r.r.r5.', lo: 29, pad: 'strings', plo: 53, pv: 0.4 } }, [
  { n: 'breathe in', ch: 'F Dm7 Gm7 C7 Fm Db/F C7 C7', dyn: [0.7, 1], floor: { from: 4, pad: 4 }, play(s) {
    s.mel(['celesta', { p: 'flute', up: -3 }], SMILE.split('|').slice(0, 4).join('|'), { v: 0.9 }); s.arp('ep', '0.1.2.1.3.1.2.1.', { lo: 53, v: 0.55, to: 4 }); s.drums({ in: 'x...............................' }, { to: 2 }); s.drums({ out: 'x...............................' }, { from: 2, to: 4 }); count(s, 0, { to: 4 }); count(s, 1, { from: 4 }); hands(s, 0.7, { from: 4 }); s.mel(['sync'], "c'.c'.d'c' c'4|d'4 c'4|c'.c'.d'c' c'2b2|c'.c'.c'.z =e'.=e'.=e'.z", { at: 4, v: 0.9 }); s.drums({ k: 'x...x...x...x...' }, { from: 4, to: 7 }); roll(s, 7); s.rise(8, 6, 0.25); } },
  { n: 'I am not angry', ch: RAGE, dyn: [0.88, 0.96], play(s, a) {
    hands(s); run(s); count(s, 1); s.mel(['sync', { p: 'grand', up: 6 }], SIREN, { v: 1 }); s.mel('violin', SIREN.split('|').slice(8).join('|'), { at: 8, v: 0.9 }); s.hit('crash', 0, 0.2); roll(s, 7);
    a.stab('gtr', 'X..X..X.X..X..X.', { lo: 41, n: 1, v: 0.85 }); a.low('reese', 'r-------r-------', { lo: 41, v: 0.75 }); a.mel('shred', "f8|a8|c'8|b4 g4|a8|a4 d'4|f8|g4 =e4|f8|a8|c'8|b4 g4|f8|g8|=e4 g4|a4 f4", { oct: 0, v: 0.85, legato: true }); a.drums({ p: '....x.......x...' }); } },
  // see? This is me, being fine
  { n: 'I am fine', ch: NICE, dyn: 0.74, floor: { v: 0.55, pad: 0 }, play(s, a) {
    s.mel(['flute', { p: 'celesta', up: -2 }], SMILE, { v: 1 }); s.strum('nylon', 'x..x..x...x.x...', { lo: 50, v: 0.7 }); s.mel('oboe', "F4 =A4|=A4 F4|G4 B4|G4 =E4|F4 =A4|F4 =A4|=B4 F4|G4 B4", { v: 0.6, legato: true }); s.drums({ x: 'x.x.x.x.x.x.x.x.', r: '..x..x....x..x..' }); count(s, 0, { to: 4 }); count(s, 1, { from: 4, to: 6 }); count(s, 2, { from: 6 }); s.drums({ out: 'x...............................' }, { to: 4 }); roll(s, 7); s.rise(8, 4, 0.2);
    a.low('growl', 'r---------------', { lo: 41, v: 0.9 }); a.low('acid', 'r.r.r.r.r.r.r.r.', { lo: 41, v: 0.55, from: 4 }); a.drums({ T: 'x.........x.....' }); } },
  { n: 'I love you', ch: LOVE, dyn: [0.94, 1], play(s, a) {
    hands(s, 0.6); run(s, true); s.mel(['strings', 'violin', { p: 'grand', up: 5 }], HEART, { v: 1, legato: true }); s.mel(['cello', { p: 'trombone', up: -3 }], LUNGS, { v: 0.85 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    a.stab('gtr', 'X..X..X.X..X..X.', { lo: 41, n: 1, v: 0.85 }); a.low('reese', 'r-------r-------', { lo: 41, v: 0.75 }); a.mel('shred', HEART, { oct: -1, v: 0.9, harm: true, legato: true }); a.drums({ p: '....x.......x...', T: 'X.....x...X.....' }); } },
  { n: 'counting to ten', ch: 'Fm Gb/F Fm Gb/F Db Bdim7 C7 C7', dyn: [0.78, 1], rises: true, play(s, a) {
    const TEN = "c'2c'd' c'4|d'2d'e' d'4|c'2c'd' c'2a2|b2d'2 _g4|a2ab a2d'2|=b2=bc' =b2=d'2|c'2c'd' c'2=e'2|c'.c'.c'.z =e'.=e'.=e'.z"; s.mel(['trumpet', 'sync', { p: 'grand', up: 4 }], TEN, { v: 1 }); hands(s, 0.6, { to: 4 }); s.drums({ k: 'x...x...x...x...', h: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); count(s, 1, { to: 4 }); count(s, 2, { from: 4 }); s.build({ lo: 29 });
    a.stab('gtr', 'X.x.x...X.x.x...', { lo: 41, n: 1, v: 0.9 }); a.mel('theremin', "c8|d8|c8|d8|d8|=d8|c8|c8", { v: 0.85, legato: true }); a.mel('shred', TEN, { oct: -1, v: 0.95, harm: true }); a.drums({ T: 'X...X...X...X...' }); } },
  { n: 'I AM CALM', ch: RAGE, play(s, a) {
    hands(s, 0.75); run(s, true); count(s, 2); s.mel(['trumpet', 'violin', 'sync'], SIREN, { v: 1 }); s.mel(['brass', 'trombone'], "F4 A4|F4 D4|A4 F4|G4 =E4|F4 A4|F4 A4|F4 =D4|=E4 G4|F4 A4|F4 D4|A4 F4|G4 =E4|A4 F4|G4 B4|G4 =E4|F2F.F. F2z2", { v: 0.8 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); roll(s, 7); roll(s, 15);
    a.stab('gtr', 'X.xxX.x.X.xxX.x.', { lo: 41, n: 1, v: 0.9 }); a.low('acid', 'r.ro..r.ro.r.5.o', { lo: 41, v: 0.8 }); a.mel('shred', SIREN, { oct: -1, v: 0.95, harm: true }); a.mel('theremin', WAIL, { v: 0.8, legato: true }); a.drums({ T: 'X.....x...X...x.', p: '....x.......x...' }); } },
  // nothing is going to hurt anybody ever again
  { n: 'critical', ch: LOVE, play(s, a) {
    hands(s, 0.65); run(s, true); s.drums({ o: '..x...x...x...x.' }); s.mel(['strings', 'trumpet', 'violin'], HEART, { v: 1, legato: true, harm: true, hv: 0.55 }); s.mel(['trombone', 'cello'], LUNGS, { v: 0.95 }); s.pad('choir', { lo: 58, v: 0.75 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); roll(s, 7); roll(s, 15);
    a.stab('gtr', 'X.xxX.x.X.xxX.x.', { lo: 41, n: 1, v: 0.9 }); a.low('acid', 'r.ro..r.ro.r.5.o', { lo: 41, v: 0.75 }); a.mel('shred', HEART, { oct: -1, v: 0.95, harm: true, legato: true }); a.drums({ T: 'X.....x...X...x.', p: '....x.......x...', d: 'x.x.x.x.x.x.x.x.' }); } },
], { room: { time: 1.5 } });
