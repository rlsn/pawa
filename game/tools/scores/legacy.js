// LEGACY SYSTEM: "Nobody Dares to Turn It Off". It was installed in a year when everybody was dancing, and it still knows how: B flat minor, swing, much too fast. The first theme is a
// real one, the way they used to write them, sixteen bars that go once round the whole house and come home. The second is the shout everybody waited for. The bass walks, and it has
// been walking since then. In the quiet part it is alone with its teletype, and then somebody opens the door and the whole big band is still in there
'use strict';
const { compose } = require('../score.js');
const T1 = "zFBd c2B2|f3d B4|zGBe g2e2|f3e c4|zAdf a2f2|b3a g2d2|zceg b3g|=a2f2 c4|d'3c' b2f2|a3g f2d2|g3f d2B2|f2a2 d'4|zgbd' c'2b2|g2e2 =a2c'2|b3a f2d2|B4 z4", C1 = 'Bbm Bbm Ebm Ab7 Db Gb Cm7b5 F7 Bbm Bbm/Ab Gb Db Ebm7 Cm7b5:2 F7:2 Bbm Bbm';
const T2 = "z2b2 zbd'2|c'3=a f4|z2d'2 zd'f'2|d'3b a4|g3b d'2b2|c'3a e4|f3a c'2a2|b3g d4|z2e2 zgb2|=a3c' e'4|d'3c' b2f2|g4 b4|c'2b2 g2e2|f2=a2 c'3e'|d'3b f2a2|b6 z2", C2 = 'Gb F7 Bbm Bbm7 Ebm7 Ab7 Dbmaj7 Gb Cm7b5 F7 Bbm Gb Cm7b5 F7 Bbm Bbm';
/** Yes. Yes! */
const YES = "z8|z4 zd.f.z|z8|z4 zc.e.z|z8|z4 zg.b.z|z8|z4 z=a.c'.z|z8|z8|z8|z4 za.f.z|z8|z8|z8|z2f.z zb.b2", HORNS = "D4 G4|F2E2 C4|F4 D4|F4 A4|G4 E4|E4 C4|F4 A,4|G4 D4|E4 G4|F4 C4|F4 D4|D4 G4|G4 E4|E4 C4|D4 F4|D2F2 B,4", HOLD = "F4 D4|D4 F4|E4 G4|E4 C4|F4 D4|D4 G4|E4 G4|E4 C4|F4 D4|F4 D4|D4 B,4|F4 A4|G4 E4|E4 E4|D4 F4|D6 z2";
const rest = (s, big) => { s.drums({ y: 'x.x...x.x.x.x...' }); s.drums(big ? { d: 'x...x.x.x...x.x.', k: 'x...x...x...x...', s: '....X..o....X.x.' } : { d: 'x...x.x.x...x.x.', k: 'x.......x.......', r: '....x.......x...' }); }, comp = (s, v = 0.5) => s.stab('ham', '......x.......x.', { lo: 53, n: 3, v, len: 0.25 }), fill = (s, i) => s.drums({ s: 'X..xX..xX.X.XxXx' }, { from: i, to: i + 1 });
const boogie = a => { a.low({ p: 'piano', up: 3 }, 'r.r.3.3.5.5.7.5.', { lo: 34, v: 1 }); a.stab('piano', '..x...x...x...x.', { lo: 58, n: 3, v: 0.7, len: 0.18 }); }, big = { v: 1, harm: true, hv: 0.8 };

compose('legacy', { bpm: 162, key: 'Bbm', swing: 0.15, floor: { bass: ['bass', 'pizz'], fig: 'r...3...5...7...r...5...3...u...', lo: 34, pad: 'strings', plo: 53, pv: 0.5 } }, [
  { n: 'power on', ch: 'Bbm Bbm Gb Gb Ebm Ebm F7 F7', dyn: [0.75, 1], floor: { pad: 4 }, play(s) { s.drums({ y: 'x.x...x.x.x.x...' }); s.drums({ d: 'x...x.x.x...x.x.' }, { from: 2 }); s.drums({ k: 'x.......x.......', r: '....x.......x...' }, { from: 4 }); s.mel(['ham', { p: 'ep' }], "z8|z8|zFBd c2B2|g3d B4|zGBe g2e2|b3g e4|z=Ace g2e2|=a.c'.z e' z4", { v: 1 }); fill(s, 7); s.rise(8, 5, 0.16); } },
  { n: 'first theme: electric organ', ch: C1, dyn: [0.87, 0.94], play(s, a) {
    rest(s); s.mel([{ p: 'ham', up: 4 }, { p: 'ep', up: -1 }], T1, { v: 1 }); s.mel(['sax'], T1.split('|').slice(8).join('|'), { at: 8, v: 0.8 }); s.mel(['brass', { p: 'trombone', oct: -1 }], YES, { v: 0.9, harm: true }); s.stab('piano', '......x.......x.', { lo: 53, n: 3, v: 0.6, len: 0.2 }); fill(s, 15);
    boogie(a); a.mel(['trumpet', 'brass'], YES, { v: 1, harm: true }); a.mel('trombone', HOLD, { v: 0.85, legato: true }); a.drums({ p: '....x.......x...' }); } },
  // everybody remembers this one
  { n: 'second theme: big band', ch: C2, dyn: [0.95, 1], play(s, a) {
    rest(s, true); comp(s, 0.55); s.mel(['trumpet', 'sax', 'brass'], T2, big); s.mel('trombone', HORNS, { v: 0.95 }); s.hit('crash', 0, 0.18); s.hit('crash', 8, 0.18); fill(s, 7);
    boogie(a); a.mel(['disco'], "z8|z4 f'2e'2|z8|z4 d'2c'2|z8|z4 c'2b2|z8|z4 b2g2|z8|z8|z8|z4 d'2b2|z8|z8|z8|z4 f'2b2", { v: 0.9, legato: true, free: true }); a.stab(['brass', 'trombone'], 'X.....X.........', { lo: 50, n: 4, v: 0.8, len: 0.2 }); a.drums({ p: '....X.......X...', b: 'x.x.x.x.x.x.x.x.' }); } },
  // everybody has gone home. It has not noticed
  { n: 'variation 1: the machine, alone', ch: 'Bbm Bbm Ebm Ab7 Db Gb Cm7b5 F7', dyn: 0.77, floor: 0.9, play(s, a) {
    s.drums({ y: 'x.x...x.x.x.x...', d: 'x...x.x.x...x.x.', k: 'x.......x.......' }); s.low('slap', 'r...3...5...7...r...5...3...u...', { lo: 34, v: 0.8 }); s.mel([{ p: 'ep', up: 4 }, { p: 'blip', up: -2 }], "zFBd cdcB|fgfd B4|zGBe gage|fgfe c4|zAdf abaf|b2ag d2g2|zceg bagb|=a2f2 c'4", { v: 1 }); s.pad('ooh', { lo: 53, v: 0.6 });
    boogie(a); a.mel('trombone', HOLD.split('|').slice(0, 8).join('|'), { v: 0.9, legato: true }); a.drums({ p: '....x.......x...' }); } },
  { n: 'development: somebody opens the door', ch: 'Bbm Db Ebm Gb Cm7b5 Cm7b5 F7 F7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.drums({ y: 'x.x...x.x.x.x...' }); s.drums({ d: 'x...x.x.x...x.x.', k: 'x...x...x...x...', r: '....x.......x...' }, { to: 4 }); s.mel(['sax', { p: 'trombone', oct: -1 }], "zFBd f3d|zAdf a3f|zGBe g3b|zBdg b3d'|zceg b2g2|c'3b g2e2|z=ac'e' c'2a2|f2=a2 c'2e'2", { v: 1, harm: true, hv: 0.6 }); s.mel(['trumpet', 'brass'], "z8|z8|z8|z8|z4 e'4|e'4 c'4|z4 e'4|c'4 e'4", { v: 0.85 }); s.build({ lo: 29 });
    boogie(a); a.stab(['brass', 'trombone'], 'X...X...X...X...', { lo: 50, n: 4, v: 0.85, len: 0.25 }); a.drums({ 2: '......x.......x.', p: '....x.......x...' }); } },
  { n: 'variation 2: saxophones', ch: C1, play(s, a) {
    rest(s, true); s.mel([{ p: 'sax', up: 2 }, { p: 'trombone', oct: -1 }, 'brass'], T1, { ...big }); s.mel(['trumpet'], YES, { v: 0.95, harm: true }); s.mel(['strings', 'violin'], "f8|f4 d4|g8|a4 e4|f8|g8|g8|f8|b8|a8|b4 g4|a8|g8|g4 =a4|f8|f6 z2", { v: 0.65, legato: true, free: true }); comp(s, 0.55); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.2); fill(s, 7); fill(s, 15);
    boogie(a); a.mel('trombone', HOLD, { v: 0.95, legato: true }); a.mel(['trumpet', 'brass'], YES, { v: 1, harm: true }); a.stab(['brass', 'trombone'], '............X.X.', { lo: 50, n: 4, v: 0.7, len: 0.2 }); a.drums({ p: '....X.......X...', b: 'x.x.x.x.x.x.x.x.' }); } },
  // nobody has touched it since
  { n: 'second theme, the last dance', ch: C2, play(s, a) {
    rest(s, true); comp(s, 0.55); s.mel(['trumpet', 'sax', 'brass', 'strings'], T2, big); s.mel(['trombone', { p: 'ham', oct: 0 }], HORNS, { v: 1 }); s.pad(['choir'], { lo: 53, v: 0.65 }); s.drums({ s: '..o...o...o.....' }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.22); fill(s, 7); fill(s, 15);
    boogie(a); a.mel('disco', "z8|z4 f'2e'2|z8|z4 d'2c'2|z8|z4 c'2b2|z8|z4 b2g2|z8|z8|z8|z4 d'2b2|z8|z8|z8|z4 f'2b2", { v: 1, legato: true, harm: true, free: true }); a.stab(['brass', 'trombone'], 'X.....X...X.X...', { lo: 50, n: 4, v: 0.85, len: 0.2 }); a.drums({ p: '....X.......X...', 2: '......x.......x.', b: 'x.x.x.x.x.x.x.x.' }); } },
], { room: { time: 1.5 } });
