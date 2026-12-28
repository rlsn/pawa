// BLUE SCREEN: "Do Not Turn Off Your Reality". Four channels and a broken drum loop, C sharp minor. The hook is the sound of starting up: three notes that run upwards and then trip.
// The machine tries it again and again, always the same three notes, and only the floor under them moves. The second theme is a fanfare from a better day. In safe mode there
// is a single voice, and it turns out that the start-up sound was a lullaby. Then it starts again
'use strict';
const { compose } = require('../score.js');
const T1 = "gc'e'2 zd'c'2|gc'e'2 zf'e'2|gc'e'2 zd'c'2|d'2c'2 ^b4|gc'e'2 zd'c'2|gc'e'2 zg'f'2|a'2g'2 f'2e'2|d'6 z2", C1 = 'C#m A F#m G#7 C#m A F#m G#7', T1B = "gc'e'2 zd'c'2|gc'e'2 zf'e'2|gc'e'2 zd'c'2|d'2c'2 ^b4|gc'e'2 zd'c'2|gc'e'2 zg'f'2|f'2d'2 ^b2d'2|c'6 z2", C1B = 'C#m A F#m G#7 C#m A G#7 C#m';
const T2 = "c'3a c'2e'2|d'6 z2|e'3c' e'2g'2|g'6 z2|a'3e' c'2e'2|f'6 z2|g'3f' d'2^b2|d'6 z2", C2 = 'A B C#m C#m A B G#7 G#7', T2B = "c'3a c'2e'2|d'6 z2|e'3c' e'2g'2|g'6 z2|a'3e' c'2e'2|f'3d' b2d'2|g'3f' d'2^b2|c'6 z2", C2B = 'A B C#m C#m A B G#7 C#m';
const thin = p => ({ p, o: { duty: 0.125 } }), loop = (s, big) => { s.drums(big ? { k: 'x.x...x...x..x..', s: '....X..o.oo.X.oo', h: 'xxx.xxx.xxx.xxx.' } : { k: 'x.x.......x.....', s: '....X..o....X..o', h: 'x.x.x.x.x.x.x.x.' }); }, arp = (s, v = 0.5) => s.arp('chop', '0.2.1.3.0.2.1.3.', { lo: 61, v }), roll = (s, i) => s.drums({ s: 'X..X..X.X.XXXXXX', glitch: '..x..x.....x.x.x' }, { from: i, to: i + 1 });
/** Error, error */
const BEEP = "z8|z8|z8|z4 zg'.g'.z|z8|z8|z8|z4 zd'.d'.z", TALK = 'c4 z4|A4 z4|f4 z4|g2g2 g2z2|c4 z4|A4 z4|f4 z4|g2g2 g2z2', FALL = "z4 z2g'/e'/c'/g/|z2f'/d'/b/f/ z4|z4 z2g'/e'/c'/g/|z2g'/e'/c'/g/ z4|z4 z2a'/e'/c'/a/|z2f'/d'/b/f/ z4|z4 z2d'/^b/g/f/|z2d'/^b/g/f/ z4";

compose('bluescreen', { bpm: 172, key: 'C#m', floor: { bass: 'synbass', fig: 'r.r...rr..r.r.o.', lo: 25, pad: 'pad', plo: 53, pv: 0.75 } }, [
  { n: 'post', ch: 'C#m C#m A A F#m F#m G#7 G#7', dyn: [0.78, 1], floor: { from: 4 }, play(s) { arp(s, 0.65); s.mel(['chip'], "gc'e'2 z4|z8|gc'e'2 z4|z4 zg'.g'.z|gc'e'2 z4|gc'e'2 z4|g^bd'2 gbd'2|g^bd'g ^bd'gb", { v: 1 }); s.drums({ glitch: '........x.....x.' }, { to: 4 }); s.drums({ k: 'x...x...x...x...', h: '..x...x...x...x.' }, { from: 4 }); roll(s, 7); s.rise(8, 6, 0.2); } },
  { n: 'first theme: starting up', ch: C1 + ' ' + C1B, dyn: [0.9, 0.95], play(s, a) {
    loop(s); s.mel(['chip', { p: 'sync' }], T1, { v: 1 }); s.mel(['chip', 'sync'], T1B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel(thin('chip'), BEEP, { v: 0.85 }); s.mel(thin('chip'), BEEP.replace("zd'.d'.z", "zg'.c''.z"), { at: 8, v: 0.85 }); s.stab('super', '......x.......x.', { lo: 56, n: 3, v: 0.65, len: 0.16, from: 8 }); roll(s, 15);
    a.low('wob', 'r-------r---r---', { lo: 25, v: 1 }); a.mel('robot', TALK, { v: 0.85, free: true }); a.mel('robot', TALK, { at: 8, v: 0.85, free: true }); a.drums({ glitch: '......x.......x.', p: '....x.......x...' }); } },
  // welcome! What would you like to do today
  { n: 'second theme: fanfare', ch: C2 + ' ' + C2B, dyn: [0.95, 1], play(s, a) {
    loop(s, true); s.mel(['sync', 'lead'], T2, { v: 1 }); s.mel(['sync', 'lead', 'trumpet'], T2B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel(thin('chip'), FALL, { v: 0.7 }); s.mel(thin('chip'), FALL.replace("z2d'/^b/g/f/ z4", "z2g'/e'/c'/g/ z4"), { at: 8, v: 0.7 }); s.pad('super', { lo: 56, v: 0.65 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7);
    a.low('wob', 'r---r---r-r-r---', { lo: 25, v: 1 }); a.mel('robot', 'A4 A4|B4 z4|c4 c4|g4 z4|A4 A4|B4 z4|g2g2 g2g2|g4 z4', { v: 0.85 }); a.mel('robot', 'A4 A4|B4 z4|c4 c4|g4 z4|A4 A4|B4 z4|g2g2 g2g2|c4 z4', { at: 8, v: 0.85 }); a.drums({ p: '....x.......x...', glitch: '..............x.' }); } },
  // safe mode
  { n: 'variation 1: safe mode', ch: C1B, dyn: 0.7, floor: 0.85, play(s, a) {
    s.mel([{ p: 'chip', o: { duty: 0.5 } }, 'box'], T1B, { v: 1 }); s.drums({ t: 'x...x...x...x...', k: 'x.......x.......', h: '..x...x...x...x.' }); s.mel({ p: 'ep' }, "z8|z4 e2c2|z8|z4 f2d2|z8|z4 e2c2|z8|g2e2 c4", { v: 0.8 });
    a.low('wob', 'r---------------', { lo: 25, v: 0.9 }); a.mel('robot', TALK, { v: 0.75 }); a.drums({ glitch: '..............x...............xx' }); } },
  // that has helped. It has helped very much
  { n: 'development: loading', ch: 'C#m C#m B B A A G#7 G#7', dyn: [0.82, 1], rises: true, play(s, a) {
    s.mel(['sync', 'chip'], "gc'e'2 gc'e'2|gc'e'2 gc'g'2|fbd'2 fbd'2|fbd'2 fbf'2|ac'e'2 ac'e'2|ac'e'2 c'e'a'2|g^bd'g bd'gb|g^bd'g d'g'd'g'", { v: 1 }); arp(s, 0.5); s.drums({ k: 'x...x...x...x...', h: 'x.x.x.x.x.x.x.x.', glitch: '............x.x.' }, { to: 4 }); s.build({ bass: 'synbass', lo: 25, pad: 'super' });
    a.low('wob', 'r---r---r-r-r-r-', { lo: 25, v: 1 }); a.mel('robot', 'c4 c4|c4 c4|B4 B4|B4 B4|A2A2 A2A2|A2A2 A2A2|gggg gggg|gggg gggg', { v: 0.95 }); a.drums({ glitch: '......x.......x.' }); } },
  { n: 'variation 2: too many windows', ch: C1 + ' ' + C1B, play(s, a) {
    loop(s, true); s.mel(['lead', 'sync', 'violin'], T1, { v: 1, harm: true, hv: 0.6 }); s.mel(['lead', 'sync', 'violin'], T1B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel(thin('chip'), "z2gc' e'2z2|z2ac' e'2z2|z2ac' f'2z2|z2g^b d'2z2|z2gc' e'2z2|z2ac' e'2z2|z2ac' f'2z2|z2g^b d'2g'2", { v: 0.75, oct: 0, free: true }); s.mel([thin('chip'), 'glass'], "z2gc' e'2z2|z2ac' e'2z2|z2ac' f'2z2|z2g^b d'2z2|z2gc' e'2z2|z2ac' e'2z2|z2g^b d'2z2|z2gc' e'2g'2", { at: 8, v: 0.75, free: true }); s.pad('super', { lo: 56, v: 0.65 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7); roll(s, 15);
    a.low('wob', 'r---r---r-r-r---', { lo: 25, v: 1 }); a.mel('robot', TALK, { v: 0.9 }); a.mel('robot', TALK, { at: 8, v: 0.9, free: true }); a.stab('gtr', 'X.x...x.X.x...x.', { lo: 37, n: 1, v: 0.75 }); a.drums({ p: '....x.......x...', glitch: '..............x.' }); } },
  { n: 'second theme, in all colours', ch: C2 + ' ' + C2B, play(s, a) {
    loop(s, true); s.mel(['sync', 'lead', 'trumpet', 'chip'], T2, { v: 1, harm: true, hv: 0.6 }); s.mel(['sync', 'lead', 'trumpet', { p: 'chip', oct: 1 }], T2B, { at: 8, v: 1, harm: true, hv: 0.6 }); s.mel([thin('chip')], FALL, { v: 0.75, oct: 0 }); s.mel(['super', 'violin'], "e'8|f'4 d'4|c'8|e'8|e'8|d'4 f'4|d'8|g'4 d'4|e'8|f'4 d'4|c'8|e'8|e'8|d'8|d'8|e'6 z2", { v: 0.7, free: true, legato: true }); s.pad(['super', 'choir'], { lo: 56, v: 0.65 }); s.drums({ o: '..x...x...x...x.' }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); roll(s, 7); roll(s, 15);
    a.low('wob', 'r-r-r---r-r-r---', { lo: 25, v: 1 }); a.mel('robot', 'A4 A4|B4 z4|c4 c4|g4 z4|A4 A4|B4 z4|g2g2 g2g2|g4 z4', { v: 0.9 }); a.mel('robot', 'A4 A4|B4 z4|c4 c4|g4 z4|A4 A4|B4 z4|g2g2 g2g2|c4 z4', { at: 8, v: 0.9 }); a.stab('gtr', 'X.x...x.X.x...x.', { lo: 37, n: 1, v: 0.8 }); a.drums({ p: '....x.......x...', glitch: '..............x.' }); } },
], { room: { time: 1.2 } });
