// BURN RATE: "Eleven Weeks of Runway". It lives in a volcano and it is running, G minor, at a gallop, because what is behind it is on fire, and so is it. The first theme is proud: it
// has a plan, and a bigger plan, and a plan for when that fails. The second looks down. The floor under it gives way a semitone at a time, and it sings all the louder. Low brass,
// guitars, a choir, and a big drum that eats money
'use strict';
const { compose } = require('../score.js');
const T1 = "G2GA B3d|c3B A2F2|G2GA B3e|d4 ^F4|d2de f3d|f3e d2B2|e3d c2G2|A2d2 ^f4|g3f e2B2|a3g f2c2|f3a d'2a2|b6 ab|c'3b g2e2|b3a g2d2|^f2a2 c'3a|g6 z2", C1 = 'Gm F Eb D7 Gm Bb Cm D7 Eb F Dm Gm Cm Gm/D D7 Gm';
const T2 = "b4 g2b2|c'4 a2f2|d'3c' b2g2|f4 b4|e'4 b2g2|c'3b a2c'2|d'6 c'b|a4 ^f4|d'3b g4|d'3a ^f4|d'3b f4|c'3g =e4|b3g e2g2|c'3g e2c2|d2^f2 a3c'|b2a2 g4", C2 = 'Eb F Gm Bb Eb F D7 D7 Gm D7/F# Bb/F C/E Eb Cm D7 Gm';
const FLAME = "z8|z8|z8|z4 z2da|z8|z8|z8|z4 z2ac'|z8|z8|z8|z4 z2d'b|z8|z8|z8|z2dg bd'g'z", MAGMA = "D4 G,4|C4 A,4|B,4 G,4|^F,4 A,4|B,4 D4|D4 F4|E4 C4|D4 ^F4|E4 G4|F4 A4|D4 F4|D4 G4|E4 C4|D4 B,4|A,4 ^F,4|G,6 z2", FALL = "G4 E4|A4 F4|B4 G4|F4 D4|G4 E4|F4 A4|^F4 A4|D4 C4|G4 B4|^F4 A4|F4 B4|=E4 G4|E4 G4|E4 C4|D4 ^F4|G2D2 G,4";
const run = (s, big) => s.drums(big ? { k: 'x..xx.x.x..xx.x.', s: '....X.......X..o', T: 'X.....x.X.....x.', x: 'x.xxx.xxx.xxx.xx' } : { k: 'x..xx.x.x..xx.x.', T: 'X.......X...x.x.', x: 'x.xxx.xxx.xxx.xx' }), heat = (s, v = 0.6) => s.stab('stacc', 'x..xx..xx..xx.x.', { lo: 55, n: 3, v, len: 0.14 }), roll = (s, i) => s.drums({ s: 'x..x..x.x.x.xxxx', T: 'X..X..X.X.X.X.X.' }, { from: i, to: i + 1 });
const host = [{ p: 'crew' }, { p: 'crew', oct: -1 }], AXE = 'X~~xX.x.X~~xX.x.';

compose('burnrate', { bpm: 168, key: 'Gm', floor: { bass: ['bass', 'low'], fig: 'r..rr.r.r..rr.5.', lo: 31, pad: 'strings', plo: 55, pv: 0.6 } }, [
  { n: 'ignition', ch: 'Gm Gm Eb Eb Cm Cm D7 D7', dyn: [0.75, 1], floor: { pad: 2 }, play(s) { s.note('gong', 0, 'G,', 8, 0.7); s.drums({ T: 'X.......X...x.x.' }); s.drums({ k: 'x..xx.x.x..xx.x.', x: 'x.xxx.xxx.xxx.xx' }, { from: 2 }); s.mel(['trombone', 'brass'], 'z8|z8|G2GA B3G|E6 z2|C2CD E3G|c6 z2|D2D2 ^F3A|d2d2 ^f4', { v: 1 }); s.stab('stacc', 'x..xx..xx..xx.x.', { lo: 55, n: 3, v: 0.6, len: 0.14, from: 4 }); roll(s, 7); s.rise(8, 6, 0.2); } },
  { n: 'first theme: trombones', ch: C1, dyn: [0.9, 0.96], play(s, a) {
    run(s); heat(s, 0.5); s.mel([{ p: 'trombone', up: 3 }, 'brass', { p: 'sax', up: -2 }], T1, { v: 1 }); s.mel('trumpet', T1.split('|').slice(8).join('|'), { at: 8, v: 0.75 }); s.mel(['violin', 'piano'], FLAME, { v: 0.85, free: true }); s.drums({ s: '....x.......x..o' }, { from: 8 }); roll(s, 15);
    a.stab('gtr', AXE, { lo: 38, n: 1, len: 'on', v: 0.95 }); a.mel(host, 'G4 z4|A4 z4|G4 z4|^F4 z4|G4 z4|F4 z4|G4 z4|^F4 z4|G4 z4|A4 z4|A4 z4|G4 z4|G4 z4|G4 z4|^F4 A4|G4 z4', { v: 1 }); a.drums({ a: '....x.......x...' }); } },
  // do not look down
  { n: 'second theme: the floor gives way', ch: C2, dyn: [0.95, 1], play(s, a) {
    run(s, true); heat(s, 0.55); s.mel(['strings', 'violin', { p: 'trumpet', up: -1 }], T2, { v: 1, legato: true }); s.mel(['trombone', 'cello'], FALL, { v: 0.9 }); s.pad('choir', { lo: 55, v: 0.6 }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.2); roll(s, 7);
    a.stab('gtr', AXE, { lo: 38, n: 1, len: 'on', v: 1 }); a.mel('solo', T2, { oct: -1, v: 0.95, legato: true }); a.mel(host, 'G8|A8|G8|F8|G8|A8|A8|^F8|G8|^F8|F8|=E8|G8|G8|^F8|G8', { v: 0.9 }); a.drums({ a: '....x.......x...', till: 'x...............................................................' }); } },
  { n: 'variation 1: embers, piano', ch: 'Gm F Eb D7 Gm Bb Cm D7', dyn: 0.77, floor: 0.85, play(s, a) {
    s.mel([{ p: 'grand', up: 4 }], "GdGA B2d2|cfcB A2F2|GeGA B2e2|d2^FA d4|dgde f2d2|fbfe d2B2|eced c2G2|A2d2 ^f4", { v: 1 }); s.mel({ p: 'cello', up: 0 }, 'G8|F8|G8|^F8|G8|F8|G8|^F4 A4', { oct: 0, v: 0.75, legato: true }); s.drums({ k: 'x..xx.x.x..xx.x.', x: 'o.ooo.ooo.ooo.oo' }); s.pad('oh', { lo: 50, v: 0.55 });
    a.low('growl', 'r---------------', { lo: 38, v: 0.8 }); a.mel(host, 'G,8|A,8|G,8|^F,8|B,8|B,8|C8|D8', { v: 0.85 }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 38, n: 1, len: 'on', v: 0.75 }); } },
  // one more round of funding
  { n: 'development: one more round', ch: 'Eb F Gm Bb Cm Cm D7 D7', dyn: [0.84, 1], rises: true, play(s, a) {
    s.mel(['trombone', 'brass'], "E2EF G3B|F2FG A3c|G2GA B3d|B2Bc d3f|c2cd e3g|e3d c2e2|d2de ^f3a|^f2a2 c'4", { v: 1 }); s.mel(['strings', 'trumpet'], "z4 z2b2|z4 z2c'2|z4 z2d'2|z4 z2d'2|e'4 c'4|c'4 g4|a4 d'4|c'2d'2 ^f'2d'2", { v: 0.85 }); s.drums({ k: 'x..xx.x.x..xx.x.', T: 'X..X..X.X..X..X.', x: 'x.xxx.xxx.xxx.xx' }, { to: 4 }); heat(s, 0.55); s.build({ lo: 31 });
    a.stab('gtr', 'X.xxX.xxX.xxX.xx', { lo: 38, n: 1, v: 0.95 }); a.mel(host, 'G4 G4|A4 A4|B4 B4|B4 B4|G4 G4|G4 G4|A4 A4|A2A2 A2A2', { v: 1 }); a.drums({ a: 'x...x...x...x...', till: 'x...............' }); } },
  { n: 'variation 2: guitar and trumpet', ch: C1, play(s, a) {
    run(s, true); heat(s, 0.5); s.mel([{ p: 'solo', up: 3 }, 'trumpet'], T1, { v: 1, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello', 'brass'], MAGMA, { v: 0.95 }); s.mel(['strings', 'violin'], "g8|f8|g8|^f8|b8|b8|g8|a4 ^f4|b8|c'8|a8|g8|g8|g8|a4 ^f4|g6 z2", { v: 0.7, legato: true, free: true }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    a.stab('gtr', AXE, { lo: 38, n: 1, len: 'on', v: 1 }); a.mel(host, MAGMA, { oct: 0, v: 1 }); a.drums({ a: '....x.......x...', T: 'X..X..X.X..X..X.' }); } },
  { n: 'second theme, in flames', ch: C2, play(s, a) {
    run(s, true); heat(s, 0.6); s.mel(['trumpet', 'strings', 'violin'], T2, { v: 1, legato: true, harm: true, hv: 0.6 }); s.mel(['trombone', 'cello', 'brass'], FALL, { v: 1 }); s.pad(['choir'], { lo: 55, v: 0.8 }); s.arp('piano', '0213021302130213', { lo: 50, v: 0.5 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7); roll(s, 15);
    a.stab('gtr', 'X.xxX.x.X.xxX.x.', { lo: 38, n: 1, v: 1 }); a.mel('solo', T2, { oct: -1, v: 1, legato: true, harm: true }); a.mel(host, 'G8|A8|G8|F8|G8|A8|A8|^F8|G8|^F8|F8|=E8|G8|G8|^F8|G8', { v: 1 }); a.drums({ a: '....x.......x...', till: 'x...............................................................', T: 'X..X..X.X..X..X.' }); } },
], { room: { time: 1.8 } });
