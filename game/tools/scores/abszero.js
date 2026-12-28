// ABSOLUTE ZERO: "Sixteen Degrees". F sharp minor, and next to it D minor and B flat minor, three rooms that have no door between them, and you are in all of them. The glass runs in fives and the
// clock in fours, so nothing ever lands together. One voice, very high up in the tower, no hurry. In the second theme one line sinks by semitones while everything above it
// stays where it is, frozen. When it opens the windows the storm comes in at twice the speed, and the voice does not even look round
'use strict';
const { compose } = require('../score.js');
const ROOMS = 'F#m F#m Dm Dm F#m F#m Bbm C#7 F#m A Dm F#m D Dm C#7 F#m', FALL = 'D Dm A/C# Cdim7 Bm Bm/A G#m7b5 C#7 D Dm A/C# Cdim7 Bm C#7 F#m F#m';
const VOICE = "c'6 f2|a8|a6 =f2|d'8|c'6 a2|f6 a2|_b4 c'2=f2|^e4 g2b2|c'6 f2|e'6 c'2|d'6 a2|c'6 a2|f4 a2d'2|=f4 a2d'2|c'4 b2g2|f6 z2";
const SINK = "f6 a2|=f6 a2|e6 a2|_e6 a2|d4 f2b2|d'6 c'b|b4 g2d'2|c'4 b2^e2|d'6 a2|d'6 =f2|c'6 a2|=c'6 a2|b4 d'2b2|c'4 ^e2g2|f4 a2c'2|f6 z2";
const FLOORS = "F2A2 c4|c2A2 F4|D2=F2 A4|A2=F2 D4|F2A2 c4|c2A2 F4|=F2_B2 c4|G2B2 ^e4|F2A2 c4|E2A2 c4|D2=F2 A4|F2A2 c4|D2F2 A4|D2=F2 A4|^E2G2 B4|A2F2 C4", UNDER = "A4 d4|A4 =F4|A4 c4|A4 F4|F4 B4|F4 D4|D4 B4|B4 G4|F4 A4|A4 =F4|E4 A4|A4 F4|D4 F4|G4 B4|A4 F4|F6 z2";
/** Five against four, all the way through */
const glass = (s, v = 0.6, o = {}) => { s.arp('glass', '03142', { lo: 66, v, acc: 5, ...o }); s.arp({ p: 'celesta', up: -3 }, '0..2..1..3..2..', { lo: 54, v: v * 0.9, ...o }); }, clock = (s, v = 0.6, o = {}) => s.stab('stacc', 'x.x.x.x.x.x.x.x.', { lo: 42, n: 2, v, len: 0.16, ...o });
const slow = (s, big) => s.drums(big ? { k: 'x.........x...x.', s: '........X.......', T: 'X...............', h: 'x.x.x.x.x.x.x.x.', i: '....x...........' } : { k: 'x.........x.....', s: '........x.......', t: 'x...x...x...x...' });
const storm = (a, big) => { a.drums(big ? { k: 'x.xxx.x.x.xxx.x.', s: '....X.......X..o', d: 'x.x.x.x.x.x.x.x.' } : { k: 'x.x...x.x.x...x.', s: '....x.......x...', h: 'x.xxx.xxx.xxx.xx' }); a.arp('super', '0212021202120212', { lo: 66, v: big ? 0.6 : 0.5 }); a.stab('gtr', 'X~~~~~X~~~X~~~~~', { lo: 42, n: 1, len: 'on', v: 0.85 }); }, crackle = (s, i) => s.drums({ crack: 'x.....x...x..x..' }, { from: i, to: i + 1 });

compose('abszero', { bpm: 158, key: 'F#m', floor: { bass: ['sub', 'low'], fig: 'r-----r---r---r.', lo: 30, pad: 'strings', plo: 54, pv: 0.6 } }, [
  { n: 'the lift is not working', ch: 'F#m F#m Dm Dm Bbm Bbm C#7 C#7', dyn: [0.62, 1], floor: { from: 4, pad: 2 }, play(s) {
    glass(s, 0.65); s.drums({ out: 'x...............................' }); s.drums({ t: 'x...x...x...x...' }, { from: 2 }); clock(s, 0.55, { from: 4 }); s.mel('sopr', "z8|z8|z8|z4 a4|_b8|c'8|b8|^e8", { v: 0.75 }); s.drums({ k: 'x.........x.....' }, { from: 4 }); s.low('gong', 'r---------------', { lo: 42, v: 0.7, to: 1 }); crackle(s, 7); s.rise(8, 8, 0.22); } },
  { n: 'sixteen degrees', ch: ROOMS, dyn: [0.86, 0.95], play(s, a) {
    glass(s); clock(s); slow(s); s.mel(['sopr', { p: 'celesta', up: -2 }], VOICE, { v: 1, legato: true }); s.mel('cello', FLOORS, { v: 0.8, legato: true }); crackle(s, 3); crackle(s, 11);
    storm(a); a.mel('shred', "z8|c'4 a4|z8|a4 =f4|z8|z8|z8|z8|z8|z8|z8|z8|a8|a8|g8|a4 f4", { v: 0.8, legato: true }); a.low('growl', 'r---------------', { lo: 42, v: 0.7 }); } },
  // everything above stays exactly where it is, and the floor goes
  { n: 'nothing moves but the floor', ch: FALL, dyn: [0.92, 1], play(s, a) {
    glass(s, 0.5); clock(s, 0.65); slow(s, true); s.mel(['strings', 'violin', { p: 'sopr', up: -2 }], SINK, { v: 1, legato: true }); s.mel(['cello', { p: 'trombone', up: -4 }], UNDER, { v: 0.85, legato: true }); s.hit('crash', 0, 0.2); s.hit('crash', 8, 0.2); crackle(s, 7);
    storm(a); a.mel('shred', SINK, { oct: -1, v: 0.9, harm: true, legato: true }); a.low('growl', 'r---------------', { lo: 42, v: 0.7 }); } },
  { n: 'your breath', ch: 'F#m Dm F#m Dm Bbm F#m C#7 C#7', dyn: 0.66, floor: { v: 0.5, pad: 0 }, play(s, a) {
    s.mel('box', "z2c'2 f4|z2a2 =f4|z2c'2 f4|z2d'2 a4|z2_b2 =f4|z2a2 c'4|z2b2 g4|^e8", { v: 0.95 }); s.arp('glass', '03142', { lo: 66, v: 0.4 }); s.drums({ in: 'x...............', out: '................' }, { to: 1 }); s.drums({ out: 'x...............................' }, { from: 1 }); s.drums({ t: 'x...x...x...x...' }); s.mel('ooh', "F8|=F8|F8|=F8|=F8|F8|G8|^E8", { v: 0.75, legato: true }); s.drums({ k: 'x..x............' });
    a.low('growl', 'r---------------', { lo: 30, v: 0.9 }); a.arp('tremolo', '0202020202020202', { lo: 66, v: 0.4 }); a.drums({ T: 'X...............' }); } },
  // that was the first window
  { n: 'opening the windows', ch: 'F#m G A Bb C C#7 C#7 C#7', dyn: [0.8, 1], rises: true, play(s, a) {
    const CRACK = "f3a c'4|=g3b d'4|a3c' e'4|_b3d' _b4|=c'3e' =c'4|^e3g b4|c'3b g2^e2|c'.c'.c'.z b.b.b.z"; glass(s, 0.6); clock(s, 0.7, { to: 4 }); s.mel(['strings', 'trumpet', 'celesta'], CRACK, { v: 1 }); s.drums({ crack: 'x..x....x.......', k: 'x...x...x...x...' }, { to: 4 }); s.build({ lo: 30 });
    storm(a, true); a.mel('shred', CRACK, { oct: -1, v: 0.95, harm: true }); } },
  { n: 'white', ch: ROOMS, play(s, a) {
    glass(s, 0.6); clock(s, 0.7); slow(s, true); s.mel(['sopr', 'violin', 'strings'], VOICE, { v: 1, legato: true }); s.mel(['cello', 'trombone', { p: 'brass', up: -2 }], FLOORS, { oct: 0, v: 0.9 }); s.pad('choir', { lo: 54, v: 0.65 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.24); crackle(s, 7); crackle(s, 15);
    storm(a, true); a.mel('shred', FLOORS, { v: 0.95, harm: true }); a.low('growl', 'r-------r-------', { lo: 42, v: 0.75 }); } },
  { n: 'absolute', ch: FALL, play(s, a) {
    glass(s, 0.55); clock(s, 0.7); slow(s, true); s.mel(['strings', 'trumpet', 'sopr'], SINK, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['cello', 'trombone', { p: 'brass', up: -2 }], UNDER, { v: 0.95, legato: true }); s.pad('choir', { lo: 57, v: 0.75 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); crackle(s, 7); s.drums({ s: 'x...x...x.x.xxxx' }, { from: 15 });
    storm(a, true); a.mel('shred', SINK, { oct: -1, v: 0.95, harm: true, legato: true }); a.low('growl', 'r-------r-------', { lo: 42, v: 0.75 }); a.drums({ T: 'X.....X...X.....' }); } },
], { room: { time: 2.6 } });
