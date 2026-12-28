// OLD GROWTH: "It Remembers the Paper Mill". E minor, for cellos, a harp, and a drum made of a tree. The first theme is one long story in four sentences: it stands up, it looks
// round, it climbs, and from the top it sees the road and comes down again. The second theme is the wind in the crown, long notes that go on turning. The step of the root under it
// never stops: it has been walking for nine hundred years and it has nearly arrived
'use strict';
const { compose } = require('../score.js');
const T1 = "E3F G2B2|c3B G4|B3A G2D2|F3G A4|G3F E2B2|A2c2 e3d|c2A2 F2A2|^D2F2 B4|e3d c2e2|f3e d2f2|a2f2 d3f|g4 e4|a3g e2c2|b2g2 e3B|c2e2 ^d2f2|e6 z2", C1 = 'Em C G D Em Am F#m7b5 B7 C D Bm7 Em Am Em/G F#m7b5:2 B7:2 Em';
const T2 = "g6 fe|d4 f4|e6 Bd|g4 b4|c'6 bg|a4 f4|b3a f2d2|e6 z2|c'3b a2e2|f2a2 d'4|b3a g2d2|e2g2 c'4|a4 c'3b|^d4 f2a2|g3f e2^d2|e6 z2", C2 = 'C D Em G C D Bm Em Am D G C F#m7b5 B7 Em:2 B7:2 Em';
/** The harp and later the violins, in the places where the story takes a breath */
const LEAF = "z8|z4 z2g'e'|z8|z4 z2a'f'|z8|z8|z8|z4 b.^d'.f'z|z8|z8|z8|z4 b.e'.g'z|z8|z8|z8|z2B.e. g.b.e'z", DEEP = "E,4 G,4|C4 E4|D4 B,4|A,4 F,4|G,4 E,4|A,4 C4|C4 A,4|B,4 ^D4|C4 E4|D4 F4|F4 D4|E4 G4|C4 E4|B,4 G,4|A,4 B,4|E,6 z2", WIND = "E4 G4|F4 A4|G4 E4|D4 G4|E4 G4|F4 D4|D4 F4|G4 E4|C4 E4|D4 F4|D4 B,4|E4 G4|E4 C4|^D4 F4|E4 F4|G6 z2";
const peck = s => s.drums({ w: '............................x.xx' }), trunk = (s, big) => s.drums(big ? { T: 'X..X....X.X...x.', k: 'x..x....x.x.....', s: '....X.......X...', x: 'x.x.x.x.x.x.x.x.' } : { T: 'X..X....X.X.....', x: '..o...o...o...o.', k: 'x.......x.......' }), harp = (s, v = 0.7) => s.arp('harp', '0.2.3.4.3.2.4.2.', { lo: 47, v }), roll = (s, i) => s.drums({ 3: 'x..x..x.x.x.xxxx' }, { from: i, to: i + 1 });
const grove = [{ p: 'crew' }, { p: 'crew', oct: -1 }], HUM = 'E8|E8|D8|D8|E8|E8|F8|^D8|E8|F8|F8|G8|E8|E8|F4 ^D4|E8', STAND = 'X~~X~~~~X~X~~~~~';

compose('oldgrowth', { bpm: 154, key: 'Em', floor: { bass: [{ p: 'low', up: 2 }, 'bass'], fig: 'r..r....r.r.....', lo: 28, pad: 'strings', plo: 52, pv: 0.6 } }, [
  { n: 'seed', ch: 'Em C G D Em Am B7 B7', dyn: [0.7, 1], floor: { pad: 2 }, play(s) { s.drums({ T: 'X..X....X.X.....' }); peck(s); harp(s, 0.75); s.mel('cello', 'z8|z8|z8|z8|E3F G2B2|c3B A2E2|F3G A2B2|^d4 f4', { v: 0.9, legato: true }); s.drums({ x: '..o...o...o...o.' }, { from: 4 }); roll(s, 7); s.rise(8, 6, 0.2); } },
  { n: 'first theme: cello', ch: C1, dyn: [0.88, 0.95], play(s, a) {
    trunk(s); peck(s); harp(s, 0.6); s.mel([{ p: 'cello', up: 4 }], T1, { v: 1, legato: true }); s.mel({ p: 'violin', up: -2 }, T1.split('|').slice(8).join('|'), { at: 8, v: 0.8, legato: true }); s.mel('harp', LEAF, { v: 0.9, free: true }); roll(s, 15);
    a.mel(grove, HUM, { v: 0.95 }); a.stab('gtr', STAND, { lo: 40, n: 1, len: 'on', v: 0.85 }); a.drums({ door: 'X...............' }); } },
  // up there it is always moving
  { n: 'second theme: the crown', ch: C2, dyn: [0.95, 1], play(s, a) {
    trunk(s, true); harp(s, 0.6); s.mel(['violin', 'strings'], T2, { v: 1, legato: true }); s.mel(['trombone', 'cello'], WIND, { v: 0.8, legato: true }); s.stab('stacc', '..x...x...x...x.', { lo: 57, n: 3, v: 0.6, from: 8 }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.18); roll(s, 7);
    a.mel(grove, T2, { oct: -1, v: 0.95 }); a.stab('gtr', STAND, { lo: 40, n: 1, len: 'on', v: 0.85 }); a.drums({ door: 'X.......X.......' }); } },
  // somebody used to sit here
  { n: 'variation 1: flute and leaves', ch: 'Em C G D Em Am F#m7b5 B7', dyn: 0.76, floor: 0.85, play(s, a) {
    s.mel(['flute', { p: 'cello', oct: -1, up: -3 }], "EGFE G2B2|cdcB G4|BcBA G2D2|FAGF A4|GBAF E2B2|A2c2 edcA|c2A2 F2A2|^D2F2 B4", { oct: 0, v: 1, legato: true }); harp(s, 0.8); s.drums({ T: 'x..x....x.x.....', x: 'o.o.o.o.o.o.o.o.' }); peck(s);
    a.mel('sopr', "g8|g8|g8|f8|g8|e8|f8|^d8", { v: 0.75, legato: true }); a.low('growl', 'r---------------', { lo: 40, v: 0.75 }); a.drums({ door: 'X...............................' }); } },
  // the saws
  { n: 'development: the saws', ch: 'C D Em G Am Am B7 B7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel(['trombone', 'brass', 'cello'], 'E3F G2c2|F3G A2d2|G3A B2e2|d3e f2g2|e3f e2c2|A2c2 e4|^d3e f2d2|B2^d2 f2a2', { v: 1 }); s.mel(['violin', 'strings'], "z4 c'2g2|z4 d'2a2|z4 b2g2|z4 b2d'2|c'4 a4|e'4 c'4|b4 a4|b8", { v: 0.8, legato: true }); s.drums({ T: 'X..X....X.X.....', a: '....x.......x...', x: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); s.build({ lo: 28 });
    a.stab('gtr', 'X.xxX.xxX.xxX.xx', { lo: 40, n: 1, v: 0.9 }); a.drums({ a: 'x...x...x...x...', crack: '......x.........' }); a.mel(grove, 'E8|F8|G8|G8|E8|E8|^D8|^D8', { v: 1 }); } },
  { n: 'variation 2: the ground moves', ch: C1, play(s, a) {
    trunk(s, true); s.mel([{ p: 'trombone', up: 4 }, 'brass', { p: 'cello', up: 2 }], T1, { v: 1 }); s.mel(['strings', 'violin'], "g8|g4 e4|d8|f4 a4|g8|e4 c'4|a4 c'4|b4 a4|g4 c'4|a4 d'4|f4 a4|b4 g4|c'8|b8|a4 b4|g6 z2", { v: 0.75, legato: true, free: true }); s.stab('stacc', 'x..x....x.x.....', { lo: 57, n: 3, v: 0.7 }); s.mel('harp', LEAF, { v: 0.95, free: true }); peck(s); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    a.mel(grove, DEEP, { oct: 1, v: 1 }); a.stab('gtr', 'X~~X~~~~X~X~x.x.', { lo: 40, n: 1, len: 'on', v: 0.95 }); a.drums({ door: 'X.......X.......', a: '....x.......x...' }); } },
  { n: 'second theme, all of it', ch: C2, play(s, a) {
    trunk(s, true); harp(s, 0.6); s.stab('stacc', '..xx..xx..xx..xx', { lo: 57, n: 3, v: 0.55 }); s.mel(['strings', 'violin', 'trumpet'], T2, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello'], WIND, { v: 0.95 }); s.pad(['choir'], { lo: 55, v: 0.7 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7); roll(s, 15);
    a.mel(grove, T2, { oct: -1, v: 1, harm: true }); a.stab('gtr', 'X~~X~~~~X~X~x.x.', { lo: 40, n: 1, len: 'on', v: 0.95 }); a.drums({ door: 'X.......X.......', a: '....x.......x...' }); } },
], { room: { time: 2.2 } });
