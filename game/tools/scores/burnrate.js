// BURN RATE: "Eleven Weeks of Runway". The office party, G minor, on the floor that is on fire. Slap bass in octaves, a clavinet, a string section that somebody paid far too much for, and a
// till that rings every other bar, always outwards. The hook comes in late on purpose, because the invoice did too. The second theme is why everybody
// believed in it. When the money is gone there is one saxophone left, and then somebody finds another investor, and he has brought guitars
'use strict';
const { compose } = require('../score.js');
const PARTY = 'Gm F Eb D7 Gm F Eb D7 Cm F Bb Eb Am7b5 D7 Gm D7', PITCH = 'Eb F Dm7 Gm Cm7 D7 Gm G7 Cm F Bb Eb Am7b5 D7 Gm Gm';
/** It never comes in on the beat */
const LATE = "zg2b zd'3|zc'2a zf3|zg2b ze'3|d'2c'2 a2^f2|zg2b zd'3|zc'2d' zc'2a|b3g e2g2|^f.f.f.a d'4|zg2c' ze'3|zf2a zc'3|zf2b zd'3|ze2g zb3|c'3b a2g2|^f3g a2c'2|b2ba g2d2|d'.d'.c'.b. a.^f.d.z";
const BELIEVE = "b6 ab|c'3a f2c'2|a6 fa|b3g d4|e'6 d'c'|d'3c' a2^f2|g6 ab|=b4 d'4|e'3d' c'2g2|c'3b a2f2|d'3c' b2f2|b3a g2e2|c'4 a2e'2|d'4 c'2a2|b3a g2d2|g4 z4";
/** The string section, in every hole the brass leaves. They are paid by the note */
const GLITTER = "z8|z8|z8|z4 d/e/^f/g/ a/b/c'/d'/|z8|z8|z4 b/a/g/f/ e/d/c/B/|z8|z8|z8|z8|z4 e/f/g/a/ b/c'/d'/e'/|z8|z4 ^f/g/a/b/ c'/d'/c'/a/|z8|z4 d/e/^f/g/ a/b/c'/d'/";
const COMP = "z4 z2G2|A4 z2F2|z4 z2G2|A2^F2 D4|z4 z2B2|A4 z2F2|G4 E4|A4 ^F4|z4 z2G2|A4 z2C2|D4 z2F2|G4 z2E2|E4 C4|D4 ^F4|G4 D4|A4 ^F4", UNDER = "zB,EG B4|A4 F4|zA,DF A4|G4 D4|zCEG c4|A4 ^F4|zB,DG B4|G4 =B4|G4 E4|A4 F4|F4 D4|G4 E4|E4 C4|^F4 A4|G4 D4|zGFD G4";
const disco = (s, big) => { s.drums({ k: 'x...x...x...x...', p: '....x.......x...', o: '..x...x...x...x.', h: big ? 'x.xxx.xxx.xxx.xx' : 'x.x.x.x.x.x.x.x.' }); if (big) s.drums({ s: '....X.......X..o', b: 'x.x.x.x.x.x.x.x.' }); s.drums({ till: '............................x...' }); };
const clav = (s, v = 0.6, o = {}) => s.stab('clav', 'x..xo.x..x.xo.x.', { lo: 55, n: 3, v, len: 0.12, ...o }), fill = (s, i) => s.drums({ s: 'x..x..x.x.xxxxxx', 1: '....x.x.........', 3: '..........x.x.xx' }, { from: i, to: i + 1 });
const fire = (a, v = 0.85) => { a.stab('gtr', 'X.xxX.xxX.xxX.xx', { lo: 43, n: 1, v, len: 0.18 }); a.drums({ crack: 'x..x.x....x..x..', T: 'X.....x...X.....' }); };

compose('burnrate', { bpm: 160, key: 'Gm', floor: { bass: ['slap', { p: 'synbass', up: -4 }], fig: 'r.or.or.r.or.o5u', lo: 31, pad: 'strings', plo: 55, pv: 0.4 } }, [
  // somebody has turned the music up so that nobody hears the alarm
  { n: 'happy hour', ch: 'Gm Gm Eb Eb Cm Cm D7 D7', dyn: [0.72, 1], floor: { from: 2, pad: 4 }, play(s) {
    s.drums({ k: 'x...x...x...x...' }); clav(s, 0.6); s.drums({ p: '....x.......x...', h: 'x.x.x.x.x.x.x.x.' }, { from: 2 }); s.drums({ o: '..x...x...x...x.' }, { from: 4 }); s.drums({ till: '............x...' }, { from: 1, to: 2 }); s.drums({ till: '............x...' }, { from: 3, to: 4 }); s.mel(['trumpet', 'brass'], "z8|z8|z8|z8|zg2c' ze'3|zg2c' ze'3|^f.f.f.a d'4|d'.d'.d'.z ^f.a.d'.z", { v: 0.9 }); s.mel('disco', "z8|z8|z8|z4 e/f/g/a/ b/c'/d'/e'/|z8|z8|z8|z8", { v: 0.7, free: true }); fill(s, 7); s.rise(8, 6, 0.22); } },
  { n: 'the party', ch: PARTY, dyn: [0.88, 0.96], play(s, a) {
    disco(s); clav(s); s.mel([{ p: 'trumpet', up: 1 }, 'brass'], LATE, { v: 1, harm: true, hv: 0.5 }); s.mel({ p: 'disco', up: -1 }, GLITTER, { v: 0.75, free: true }); s.mel('trombone', COMP, { v: 0.75 }); s.hit('crash', 0, 0.2); fill(s, 7); fill(s, 15);
    fire(a); a.mel('shred', "g8|f8|g8|^f4 a4|b8|a8|g8|^f4 a4|c'8|a8|b8|g8|a8|a4 ^f4|g8|a4 ^f4", { oct: -1, v: 0.9, legato: true, harm: true }); } },
  // eleven slides, and on every one of them it goes up
  { n: 'everybody believed in it', ch: PITCH, dyn: [0.94, 1], play(s, a) {
    disco(s, true); clav(s, 0.5); s.mel(['disco', 'violin', { p: 'sax', up: -3 }], BELIEVE, { v: 1, legato: true }); s.mel(['trombone', 'cello'], UNDER, { v: 0.85 }); s.stab('brass', '..............X.', { lo: 58, n: 3, v: 0.8, len: 0.3 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); fill(s, 7); fill(s, 15);
    fire(a); a.mel('shred', BELIEVE, { oct: -1, v: 0.9, harm: true, legato: true }); } },
  // where did everybody go
  { n: 'the account is empty', ch: 'Gm Gm Eb Eb Cm Am7b5 D7 D7', dyn: 0.74, floor: { v: 0.8, pad: 0 }, play(s, a) {
    s.mel('sax', "z2g2 b2d'2|{^c'}d'6 bg|z2g2 b2e'2|{d'}e'6 d'b|c'3b g2e2|a3g e2c2|^f2a2 c'2d'2|d'6 z2", { v: 1, legato: true }); clav(s, 0.4, { from: 4 }); s.drums({ k: 'x...x...x...x...', r: '....x.......x...', t: 'x.x.x.x.x.x.x.x.' }); s.drums({ till: 'x...............' }, { from: 1, to: 2 }); s.drums({ till: 'x.......x.......' }, { from: 3, to: 4 }); s.drums({ till: 'x...x...x...x...' }, { from: 7 }); s.stab('ep', 'x.....x.........', { lo: 55, n: 4, v: 0.6, len: 0.8 });
    a.low('growl', 'r---------------', { lo: 31, v: 0.9 }); a.drums({ crack: 'x..x.x....x..x..', T: 'X.........x.....' }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 43, n: 1, len: 'on', v: 0.65 }); } },
  { n: 'another investor', ch: 'Cm D7 Eb F Gm A7 D7 D7', dyn: [0.84, 1], rises: true, play(s, a) {
    const MORE = "zg2c' ze'3|z^f2a zd'3|zg2b ze'3|za2c' zf3|zb2d' zg3|z=e2a z^c'3|zc'2a zd'3|d'.d'.d'.z ^f.a.d'.z"; clav(s, 0.6); s.mel(['trumpet', 'brass', { p: 'sax', up: -3 }], MORE, { v: 1, harm: true, hv: 0.5 }); s.drums({ k: 'x...x...x...x...', p: '....x.......x...', o: '..x...x...x...x.' }, { to: 4 }); s.drums({ till: 'x.......x.......' }, { to: 6 }); s.build({ lo: 31, bass: 'slap' });
    fire(a, 0.95); a.mel('shred', MORE, { oct: -1, v: 0.95, harm: true }); } },
  // he has brought guitars
  { n: 'the party is on fire', ch: PARTY, play(s, a) {
    disco(s, true); clav(s, 0.65); s.mel(['trumpet', 'brass', 'sax'], LATE, { v: 1, harm: true, hv: 0.55 }); s.mel('disco', GLITTER, { v: 0.85, free: true }); s.mel(['trombone', 'crew'], COMP, { v: 0.85 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); fill(s, 7); fill(s, 15);
    fire(a, 0.95); a.mel('shred', LATE, { oct: -1, v: 1, harm: true }); a.low('growl', 'r-------r-------', { lo: 43, v: 0.75 }); a.drums({ d: 'x.x.x.x.x.x.x.x.' }); } },
  { n: 'eleven weeks later', ch: PITCH, play(s, a) {
    disco(s, true); clav(s, 0.5); s.mel(['disco', 'trumpet', 'violin'], BELIEVE, { v: 1, legato: true, harm: true, hv: 0.55 }); s.mel(['trombone', 'cello', { p: 'brass', up: -3 }], UNDER, { v: 0.95 }); s.pad('choir', { lo: 58, v: 0.75 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); fill(s, 7); fill(s, 15);
    fire(a, 0.95); a.mel('shred', BELIEVE, { oct: -1, v: 0.95, harm: true, legato: true }); a.low('growl', 'r-------r-------', { lo: 43, v: 0.75 }); a.drums({ d: 'x.x.x.x.x.x.x.x.' }); } },
], { room: { time: 1.4 } });
