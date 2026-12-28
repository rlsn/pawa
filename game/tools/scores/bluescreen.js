// BLUE SCREEN: "Do Not Turn Off Your Reality". C sharp minor in seven eight: there should be an eighth beat, but that part of the disk cannot be read. The hook is the sound of starting up, four quick notes
// that run upwards and then trip over the hole. The second theme is a fanfare from the year it was new. In safe mode there is one small voice, and it turns out that
// the start-up sound was a lullaby. After that it tries again, a semitone higher every time, and it does not know how to stop
'use strict';
const { compose } = require('../score.js');
const BOOT = 'C#m C#m A B C#m C#m A G#7 F#m A E G#7 C#m A G#7 C#m', LOGO = 'A B C#m E A B G#7 C#m F#m G#m A B A G#7 C#m C#m';
const START = "c/e/g/c'/ g2e3|c/e/g/c'/ e'2c'3|A/c/e/a/ e2c3|B/d/f/b/ f2d3|c/e/g/c'/ g2c'd'e'|e'2c'2 g3|a2c'2 a3|^b2g2 d3|c/f/a/c'/ a2f3|e/a/c'/e'/ c'2a3|e/g/b/e'/ b2g3|d/g/^b/d'/ ^b2g3|e'2c'2 g2e|c'2a2 e2a|g2^b2 d'3|c'/c'/c'/c'/ c'/c'/c'/c'/ c'3";
const FANFARE = "e4 a3|f4 b3|g4 c'3|b4 e'3|c'4 a3|d'4 b3|^b4 g3|c'4 z3|a4 c'3|g4 b3|a4 e'3|d'4 b3|c'2a2 e3|^b2g2 d3|c2e2 g3|c'4 z3", UNDER = "zA,C E4|zB,D F4|zCE G4|zEG B4|zCE A4|zDF B4|zDG ^B4|zCE G4|F4 A3|G4 D3|E4 A3|F4 D3|zCE A4|zDG ^B4|E4 C3|zGE C4";
/** Two and two and three. The hole is at the end */
const beat = (s, big, o = {}) => s.drums(big ? { k: 'x..x....x.x...', s: '....X......X.o', h: 'x.x.x.x.x.x.x.' } : { k: 'x.......x.....', s: '....X......X..', h: 'x.x.x.x.x.x.x.' }, o), skip = (s, i) => s.drums({ s: 'X.X.X.XXXXXXXX', glitch: 'x.x.x.....x.x.' }, { from: i, to: i + 1 });
const pixels = (s, v = 0.6, o = {}) => s.arp('chop', '01230123012321', { lo: 61, v, acc: 4, ...o }), broken = (a, v = 0.85) => { a.stab('gtr', 'X.xX..X.X.xX.x', { lo: 37, n: 1, v }); a.low('reese', 'r.....r.r..r..', { lo: 37, v: 0.9 }); a.drums({ glitch: '......x.....x.', p: '....x......x..' }); };

compose('bluescreen', { bpm: 176, bar: 3.5, metre: '7/8', key: 'C#m', floor: { bass: 'synbass', fig: 'r.r.o.r.r.or.5', lo: 25, pad: 'pad', plo: 53, pv: 0.7 } }, [
  { n: 'starting up', ch: 'C#m C#m A A F#m F#m G#7 G#7', dyn: [0.7, 1], floor: { from: 4, pad: 2 }, play(s) {
    s.mel('chip', "c/e/g/c'/ z2z3|z7|c/e/g/c'/ z2z3|A/c/e/a/ e2z3|c/f/a/c'/ a2z3|c/f/a/c'/ a2f3|d/g/^b/d'/ ^b2g3|d'/d'/d'/d'/ d'/d'/d'/d'/ d'z2", { v: 0.95 }); s.drums({ glitch: '..........x...' }, { to: 4 }); s.drums({ h: 'x.x.x.x.x.x.x.' }, { from: 2 }); s.drums({ k: 'x.......x.....' }, { from: 4 }); pixels(s, 0.5, { from: 4 }); skip(s, 7); s.rise(8, 6, 0.2); } },
  { n: 'a problem has been detected', ch: BOOT, dyn: [0.88, 0.96], play(s, a) {
    beat(s); pixels(s, 0.5); s.mel(['chip', { p: 'sync', up: -2 }], START, { v: 1 }); s.stab('super', 'x.....x.......', { lo: 56, n: 3, v: 0.5, len: 0.2 }); s.hit('crash', 0, 0.2); skip(s, 7); skip(s, 15);
    broken(a); a.mel('robot', "z4 G3|z4 G3|z4 E3|z4 F3|z4 G3|z4 G3|z4 E3|z4 D3|z4 F3|z4 E3|z4 G3|z4 G3|z4 G3|z4 E3|z4 ^B,3|C2C2 C3", { v: 1 }); } },
  { n: 'the year it was new', ch: LOGO, dyn: [0.94, 1], play(s, a) {
    beat(s, true); pixels(s, 0.45); s.mel(['sync', 'trumpet', 'super'], FANFARE, { v: 1 }); s.mel(['trombone', { p: 'moog', up: -3 }], UNDER, { v: 0.85 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); skip(s, 7); skip(s, 15);
    broken(a); a.mel('shred', FANFARE, { oct: -1, v: 0.95, harm: true }); } },
  // hello. Is it morning?
  { n: 'safe mode', ch: 'C#m A E B F#m A G#7 G#7', dyn: 0.72, floor: { v: 0.6, pad: 0 }, play(s, a) {
    s.mel('box', "c2e2 g3|a4 e3|g2b2 e'3|d'4 b3|c'2a2 f3|a4 c'3|^b2g2 d3|g4 z3", { v: 1 }); s.mel('ooh', "E7|E7|G7|F7|F7|E7|D7|D7", { v: 0.75, legato: true }); s.drums({ k: 'x.......x.....', t: 'x.x.x.x.x.x.x.' }); s.drums({ glitch: '............x...............' }, { from: 2 });
    a.low('wob', 'r-------------', { lo: 37, v: 0.75 }); a.drums({ glitch: 'x...x.......x.', T: 'X.......x.....' }); a.mel('robot', "z7|z4 E3|z7|z4 F3|z7|z4 E3|z7|G2G2 G3", { v: 0.85 }); } },
  // trying again. Trying again. Trying again
  { n: 'trying again', ch: 'C#m D D#dim E F F#m G#7 G#7', dyn: [0.82, 1], play(s, a) {
    const TRY = "c/e/g/c'/ g2c'3|=d/f/a/=d'/ a2d'3|d/f/a/d'/ a2d'3|e/g/b/e'/ b2e'3|=c/=f/a/=c'/ a2f3|c/f/a/c'/ a2c'3|d/g/^b/d'/ ^b2d'3|g/^b/g/^b/ d'/^b/d'/^b/ d'z2"; s.mel(['chip', 'sync', { p: 'trumpet', up: -2 }], TRY, { v: 1 }); beat(s, false, { to: 4 }); s.drums({ k: 'x.x.x.x.x.x.x.', s: 'o.o.o.o.o.o.o.' }, { from: 4, to: 6 }); s.drums({ k: 'x.x.x.x.x.x.x.', s: 'xxxxxxxxxxxxxx' }, { from: 6, to: 7 }); skip(s, 7); pixels(s, 0.55); s.rise(8, 7, 0.3);
    broken(a, 0.95); a.mel('shred', TRY, { oct: -1, v: 0.95, harm: true }); } },
  { n: 'fatal exception', ch: BOOT, play(s, a) {
    beat(s, true); pixels(s, 0.55); s.mel(['chip', 'sync', 'trumpet'], START, { v: 1, harm: true, hv: 0.45 }); s.mel(['trombone', 'brass'], "C7|G7|E7|F7|G7|G7|E7|D7|F7|E7|G7|G7|G4 E3|E4 C3|D4 G3|C2C2 C3", { v: 0.85 }); s.stab('super', 'x.....x..x....', { lo: 56, n: 3, v: 0.55, len: 0.2 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); skip(s, 7); skip(s, 15);
    broken(a, 0.95); a.mel('robot', "z4 G3|z4 G3|z4 E3|z4 F3|z4 G3|z4 G3|z4 E3|z4 D3|z4 F3|z4 E3|z4 G3|z4 G3|z4 G3|z4 E3|z4 ^B,3|C2C2 C3", { v: 1 }); a.arp('shred', '02420242024202', { lo: 61, v: 0.65, acc: 4 }); a.drums({ d: 'x.x.x.x.x.x.x.' }); } },
  { n: 'your reality is restarting', ch: LOGO, play(s, a) {
    beat(s, true); pixels(s, 0.5); s.mel(['sync', 'trumpet', 'strings'], FANFARE, { v: 1, harm: true, hv: 0.55 }); s.mel(['trombone', 'moog'], UNDER, { v: 0.95 }); s.mel({ p: 'chip', up: -4 }, "z7|z7|z7|c/e/g/c'/ g2e3|z7|z7|z7|c/e/g/c'/ g2e3|z7|z7|z7|z7|z7|z7|z7|c/e/g/c'/ g2e3", { v: 0.9 }); s.pad('choir', { lo: 56, v: 0.7 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); skip(s, 7); skip(s, 15);
    broken(a, 0.95); a.mel('shred', FANFARE, { oct: -1, v: 1, harm: true }); a.drums({ d: 'x.x.x.x.x.x.x.', T: 'X.......X.....' }); } },
], { room: { time: 1.2 } });
