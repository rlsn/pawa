// HERMIT CRUISE: "All Inclusive, No Departure". An island dance in D minor for steel pans, marimba and guitar, far too fast for this weather. The hook limps the way the drums
// do, three, three, two, falls into the water and floats there, while the bar at the pool answers. The second theme is for everybody who still has a voice. The steel pans
// begin, then a flute under the palms, an accordion when the storm comes, and the trumpets of the ship's band, which has been playing since 1987
'use strict';
const { compose } = require('../score.js');
const T1 = "d'3c'3a2|g6 z2|b3a3f2|c6 z2|g3a3b2|a3f3d2|e2g2 e2^c2|d4 z4", C1 = 'Dm C Bb F Gm Dm A7 Dm', ANS = "z8|z4 zg.zg.|z8|z4 zf.za.|z8|z8|z8|z4 d.f.a.z";
const T2 = "zf'f'f' e'2d'2|e'3c'5|zc'c'c' b2a2|d'3a5|zf'f'f' e'2d'2|g'3e'5|f'2d'2 e'2c'2|d'6 z2", C2 = 'Bb C F Dm Bb C Bb:2 C:2 Dm', HEY = 'z8|z4 z2c.c.|z8|z4 z2A.A.|z8|z4 z2c.c.|z8|d.z d.z d2z2';
const beach = (s, big) => { s.drums({ k: 'x...x...x...x...', x: 'xoxoxoxoxoxoxoxo', w: 'x..x..x...x.x...', ...(big ? { s: '...x..X....x..X.', o: '..x...x...x...x.' } : { r: '...x..x....x..x.', 1: '..........x.x...', 2: '..............x.' }) }); s.stab('marimba', '..x...x...x...x.', { lo: 60, n: 3, v: 0.75, len: 0.3 }); }, guitar = (s, o = {}) => s.strum('nylon', '....X.xx....X.xx', { lo: 52, v: 0.7, ...o }), fill = (s, i) => s.drums({ 1: 'x.xx............', 2: '......x.xx......', 3: '............x.xx' }, { from: i, to: i + 1 });
const pans = [{ p: 'pan', up: 4 }], crew = [{ p: 'crew' }, { p: 'crew', oct: -1 }];
/** What the piano in the bar plays when there is no stopping it any more */
const montuno = (a, o = {}) => a.stab({ p: 'piano', up: 3 }, 'x..x..x.x..x..x.', { lo: 60, n: 3, v: 0.85, len: 0.35, ...o });

compose('hermit', { bpm: 158, key: 'Dm', floor: { bass: ['bass', 'pizz'], fig: 'r..r..5.r..r..5.', lo: 33, pad: 'strings', plo: 57, pv: 0.5 } }, [
  { n: 'low tide', ch: 'Dm C Bb C Dm C A7 A7', dyn: [0.72, 1], floor: { from: 2, pad: 4 }, play(s) { s.drums({ wave: 'x...............................................................' }); s.drums({ x: 'xoxoxoxoxoxoxoxo', w: 'x..x..x...x.x...' }); s.stab({ p: 'marimba', up: 2 }, 'x..x..x.........', { lo: 60, n: 3, v: 0.9, len: 0.3 }); s.drums({ k: 'x...x...x...x...', 1: '..........x.x...' }, { from: 2 }); guitar(s, { from: 4 }); s.mel(pans, "z8|z4 zg.zg.|z8|z4 zg.zc'.|z8|z4 zg.zg.|e3g3a2|^c'6 z2", { v: 1 }); fill(s, 7); s.rise(8, 5, 0.16); } },
  { n: 'first theme: steel pans', ch: C1 + ' ' + C1, dyn: [0.88, 0.94], play(s, a) {
    beach(s); guitar(s); s.mel(pans, T1, { v: 1 }); s.mel([...pans, { p: 'marimba', up: 3 }], T1, { at: 8, v: 1, harm: true, hv: 0.7 }); s.mel(['trumpet', 'trombone'], ANS, { at: 8, v: 0.8 }); fill(s, 7); fill(s, 15);
    montuno(a); a.mel(crew, ANS, { oct: -1, v: 0.95 }); a.mel(crew, ANS, { at: 8, oct: -1, v: 1, harm: true }); a.drums({ palm: '..x...x...x...x.', T: 'X.....X...X.....' }); } },
  // everybody in the pool
  { n: 'second theme: everybody', ch: C2 + ' ' + C2, dyn: [0.95, 1], play(s, a) {
    beach(s, true); guitar(s); s.mel([...pans, 'flute'], T2, { v: 1 }); s.mel(['trumpet', { p: 'pan', up: 3 }, 'sax'], T2, { at: 8, v: 1, harm: true, hv: 0.7 }); s.mel(['trombone', 'brass'], HEY, { oct: 0, v: 0.85 }); s.mel(['trombone', 'brass'], HEY, { at: 8, v: 0.9 }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.2); fill(s, 7);
    a.mel(crew, T2, { oct: -1, v: 1 }); a.mel(crew, T2, { at: 8, oct: -1, v: 1, harm: true }); montuno(a, { v: 0.75 }); a.drums({ palm: '....X.......X.X.', T: 'X.....X...X.....' }); } },
  // a hammock. There is one free, there always is
  { n: 'variation 1: flute under the palms', ch: C1, dyn: 0.75, floor: 0.85, play(s, a) {
    s.mel('flute', "d'3c'3a2|g4 zga=b|b3a3f2|c4 zcde|g3a3b2|a3f3d2|e2g2 b2^c'2|d'6 z2", { v: 1, legato: true, free: true }); s.arp('nylon', '0.2.1.3.2.1.3.2.', { lo: 50, v: 0.85 }); s.drums({ wave: 'x...............................................................', x: 'xoxoxoxoxoxoxoxo', 1: '..x...........x.', 2: '......x.x.......', k: 'x.......x.......' }); s.stab('marimba', '..x...x.........', { lo: 60, n: 3, v: 0.6, len: 0.3 });
    a.mel(crew, 'D8|C8|B,8|C8|G,8|A,8|^C8|D8', { v: 0.8 }); a.drums({ creak: 'x...............................', T: 'X.....X.........' }); a.pad('tremolo', { lo: 50, v: 0.6 }); } },
  // the sky over there has a different colour
  { n: 'development: storm warning', ch: 'Dm A7 Dm C Gm Gm A7 A7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel(['accord', { p: 'trombone' }], "d3e3f2|e6 z2|f3g3a2|g6 z2|b3b3a2|g3b3d'2|^c'3e'3c'2|e'3e'3e'2", { v: 1 }); s.mel(pans, "z8|z4 za.z^c'.|z8|z4 zc'.ze'.|z8|z8|z8|z8", { v: 0.95 }); s.drums({ k: 'x..x..x.x..x..x.', 2: 'x..x..x.x..x..x.', x: 'xoxoxoxoxoxoxoxo' }, { to: 4 }); s.build({ lo: 33 });
    a.mel(crew, "D3E3F2|E6 z2|F3G3A2|G6 z2|B3B3A2|G3B3d2|^c3e3c2|e3e3e2", { v: 1 }); a.drums({ T: 'X..X..X.X..X..X.', wave: 'x...............................' }); a.pad('tremolo', { lo: 57, v: 0.85 }); } },
  // the ship's band plays on
  { n: 'variation 2: trumpets', ch: C1 + ' ' + C1, play(s, a) {
    beach(s, true); s.mel(['trumpet', 'trombone'], T1, { v: 1, harm: true, hv: 0.8 }); s.mel(['trumpet', 'sax', { p: 'trombone', oct: -1 }], T1, { at: 8, v: 1, harm: true, hv: 0.8 }); s.mel([{ p: 'pan', up: 3 }], "z8|z4 g/c'/e'/c'/ g2|z8|z4 a/c'/f'/c'/ a2|z8|z8|z8|d'/a/f/a/ d'/a/f'/d'/ a'2z2", { v: 1 }); s.mel([{ p: 'pan', up: 3 }], "z8|z4 g/c'/e'/c'/ g2|z8|z4 a/c'/f'/c'/ a2|z8|z8|z8|d'/a/f/a/ d'/a/f'/d'/ a'2z2", { at: 8, v: 1 }); guitar(s); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.2); fill(s, 7); fill(s, 15);
    montuno(a); a.mel(crew, ANS, { oct: -1, v: 1, harm: true }); a.mel(crew, ANS, { at: 8, oct: -1, v: 1, harm: true }); a.drums({ palm: '..x...x...x...x.', T: 'X..X..X.X..X..X.' }); } },
  { n: 'second theme, all decks', ch: C2 + ' ' + C2, play(s, a) {
    beach(s, true); guitar(s); s.mel(['trumpet', 'accord', { p: 'pan', up: 3 }], T2, { v: 1, harm: true, hv: 0.7 }); s.mel(['trumpet', 'accord', 'violin', { p: 'pan', up: 3 }], T2, { at: 8, v: 1, harm: true, hv: 0.7 }); s.mel(['trombone', 'brass'], HEY, { v: 0.95 }); s.mel(['trombone', 'brass'], HEY, { at: 8, v: 0.95 }); s.mel([{ p: 'flute' }], "d'8|c'8|a8|f8|d'8|c'8|d'4 g'4|f'6 z2", { at: 8, oct: 1, v: 0.6, free: true }); s.pad('choir', { lo: 60, v: 0.65, from: 8 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); fill(s, 7); fill(s, 15);
    a.mel(crew, T2, { oct: -1, v: 1, harm: true }); a.mel(crew, T2, { at: 8, oct: -1, v: 1, harm: true }); montuno(a); a.drums({ palm: '....X.......X.X.', T: 'X..X..X.X..X..X.' }); } },
], { room: { time: 1.5 } });
