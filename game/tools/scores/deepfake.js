// DEEPFAKE: "You Said That. I Have the Video". E minor and a drum loop that hurries. It has the song of the water you came through, every note of it, and sings it to you nearly right:
// that is the first theme. The second is its own voice, and the hook in it is a leap of an octave and a semitone that slides off, like a face that does not quite stay on. In the
// end it does both at once, and you cannot tell any more which of you is singing
'use strict';
const { compose } = require('../score.js');
const SONG = 'B6 d2|f6 d2|e6 G2|B6 e2|c6 e2|a4 g4|f6 d2|^d4 B4', SC = 'Em Bm C G Am Am D7 B7', FACE = "e6 g2|b6 f2|g6 c2|d6 g2|a6 c'2|e'4 c'4|a6 f2|^d'4 b4";
const C = "e.e'.^d'2 z2b2|c'3b g2e2|a.a'.g'2 z2e'2|f'2^d'2 b4|e.e'.^d'2 z2b2|c'3b g2c'2|a2c'2 e'2f'2|^d'4 b2a2", CC = 'Em C Am B7 Em C Am B7', C2 = "e.e'.^d'2 z2b2|c'3b g2e2|a.a'.g'2 z2e'2|f'2^d'2 b4|g.g'.f'2 z2d'2|e'3d' c'2g2|a2b2 ^d'2f'2|e'6 z2", C2C = 'Em C Am B7 G C B7 Em';
const water = (s, v = 0.55) => s.arp('ep', '0213021302130213', { lo: 52, v }), hurry = (s, big) => { s.drums(big ? { k: 'x.x...x...x..x..', s: '....X..o.o..X..o', d: 'x.x.x.x.x.x.x.x.' } : { k: 'x.....x...x.....', s: '....X.......X..o', h: 'x.x.x.x.x.x.x.x.' }); s.low('synbass', big ? 'r.rr..rr..rr..5u' : 'r..r..r...r.r.5.', { lo: 28, v: 1 }); }, slip = (s, i) => s.drums({ s: 'X..X..X.X.XXXXXX', glitch: '...x.x.x.....x.x' }, { from: i, to: i + 1 });
const THROAT = 'E2B,4 G2|C6 E2|A,6 C2|B,4 ^D4|E2B,4 G2|C6 E2|A,6 C2|B,4 ^D4', T2 = 'E2B,4 G2|C6 E2|A,6 C2|B,4 ^D4|G,2D4 B,2|C6 E2|B,4 ^D4|E6 z2';

compose('deepfake', { bpm: 168, key: 'Em' }, [
  { n: 'is this on', ch: SC, dyn: [0.75, 1], play(s) { water(s, 0.7); s.mel(['box', { p: 'ooh' }], SONG, { v: 0.9 }); s.low('sub', 'r---------------', { lo: 28, v: 0.8 }); s.drums({ glitch: '..............x...............x.' }); s.drums({ h: 'x.x.x.x.x.x.x.x.' }, { from: 2 }); s.drums({ k: 'x.....x...x.....' }, { from: 4 }); slip(s, 7); s.rise(8, 6, 0.2); } },
  // you, last Thursday, by the water
  { n: 'first theme: your song', ch: SC + ' ' + SC, dyn: 0.9, play(s, a) {
    water(s, 0.5); hurry(s); s.mel(['theremin'], SONG, { v: 1, legato: true, oct: 0 }); s.mel(['theremin', 'violin', { p: 'ooh' }], SONG, { at: 8, v: 1, legato: true }); s.mel('box', "z4 b.g.e.g.|z4 b.f.d.f.|z4 g.e.c.e.|z4 g.d.B.d.|z4 e'.c'.a.c'.|z4 e'.c'.a.e.|z4 c'.a.f.a.|z4 b.f.^d.f.", { at: 8, v: 0.75 }); s.stab('super', '...x..x.....x...', { lo: 55, n: 3, v: 0.5, len: 0.16 });
    a.mel(['growl', 'reese'], 'E8|B,8|C8|G,8|A,8|A,8|D8|B,8', { v: 0.9 }); a.mel(['growl', 'reese'], 'E8|B,8|C8|G,8|A,8|A,8|D8|B,8', { at: 8, v: 0.9 }); a.mel({ p: 'ooh', o: { back: true } }, 'g8|f8|g8|g8|e8|e8|f8|f8', { v: 0.85 }); a.mel('shred', SONG, { at: 8, v: 0.7, free: true }); a.drums({ glitch: '..............x.', T: 'X.....x...X.....' }); } },
  // here is mine
  { n: 'second theme: its own voice', ch: CC + ' ' + C2C, play(s, a) {
    water(s, 0.45); hurry(s, true); s.mel(['sync', 'strings', { p: 'trumpet' }], C, { v: 1 }); s.mel(['sync', 'strings', { p: 'trumpet' }], C2, { at: 8, v: 1, harm: true, hv: 0.5 }); s.mel(['piano', { p: 'piano', oct: -1 }], [THROAT, T2].join('|'), { v: 0.9 }); s.pad('super', { lo: 55, v: 0.65 }); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); slip(s, 7);
    a.mel(['growl', 'reese'], THROAT, { v: 1 }); a.mel(['growl', 'reese'], T2, { at: 8, v: 1 }); a.mel('shred', "z4 b/a/g/f/ e2|z4 g/f/e/d/ c2|z4 e'/d'/c'/b/ a2|z4 b/a/f/^d/ B2|z4 b/a/g/f/ e2|z4 g/f/e/d/ c2|z4 e'/d'/c'/b/ a2|z4 b/a/f/^d/ B2", { v: 0.9 }); a.stab('gtr', 'X..X..X.X..X..X.', { lo: 40, n: 1, v: 0.85 }); a.drums({ p: '....x.......x...', glitch: '..............x.' }); } },
  // it was not a good likeness. We can fix that
  { n: 'variation 1: song and mirror', ch: SC, dyn: 0.93, play(s, a) {
    water(s, 0.45); hurry(s, true); s.mel(['theremin', 'violin', 'trumpet'], SONG, { v: 1, legato: true }); s.mel(['box', 'flute'], FACE, { v: 0.8 }); s.stab('super', '...x..x.....x...', { lo: 55, n: 3, v: 0.55, len: 0.16 });
    a.mel(['growl', 'reese'], 'E6 G,2|B,6 D2|C6 E2|G,6 B,2|A,6 C2|A,6 E2|D6 A,2|B,4 ^D4', { v: 0.95 }); a.run('shred', ['7 6 5 4 5 4 3 2 3 2 1 0 1 2 3 4'], { lo: 64, v: 0.75 }); a.drums({ glitch: '..............x.', p: '....x.......x...' }); } },
  // the video. The song and its mirror, face to face
  { n: 'variation 2: the video', ch: SC, dyn: 0.7, play(s, a) {
    water(s, 0.6); s.mel(['ooh', { p: 'ep' }], SONG, { v: 0.95, legato: true }); s.mel(['box'], FACE, { v: 0.9 }); s.low('sub', 'r-------r-------', { lo: 28, v: 0.8 }); s.drums({ k: 'x.....x...x.....', h: 'x.x.x.x.x.x.x.x.' }); s.pad('strings', { lo: 55, v: 0.55 });
    a.mel({ p: 'ooh', o: { back: true } }, 'g8|f8|g8|g8|e8|e8|f8|f8', { v: 0.95 }); a.low('growl', 'r---------------', { lo: 40, v: 0.75 }); a.drums({ T: 'x.........x.....' }); } },
  { n: 'development: loading a face', ch: 'C C Am Am B7 B7 B7 B7', dyn: [0.82, 1], play(s, a) {
    water(s, 0.6); s.drums({ k: 'x...x...x...x...', h: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); s.low('synbass', 'r.r.r.r.r.r.r.r.', { lo: 28, v: 0.95, to: 4 }); s.mel(['sync', 'strings', 'theremin'], "e.e'.^d'2 z2=d'2|c'6 z2|a.a'.^g'2 z2=g'2|e'6 z2|b.b'.a'2 z2f'2|^d'.d''.b'2 z2a'2|b.b'.a'2 b.b'.a'2|b.b'.b.b'. b.b'.b.b'.", { v: 0.95, free: true }); s.build({ bass: 'synbass', lo: 28 });
    a.mel(['growl', 'reese'], 'C8|C8|A,8|A,8|B,8|B,8|B,4 B,4|B,2B,2 B,2B,2', { v: 1 }); a.run('shred', ['0 1 2 3 4 3 2 1 2 3 4 5 6 5 4 3'], { lo: 64, v: 0.8 }); a.drums({ glitch: '......x.......x.', T: 'X...X...X...X...' }); } },
  // so which of us is it
  { n: 'second theme, both at once', ch: CC + ' ' + C2C, play(s, a) {
    water(s, 0.45); hurry(s, true); s.mel(['sync', 'strings', 'trumpet'], C, { v: 1, harm: true, hv: 0.5 }); s.mel(['sync', 'strings', 'trumpet'], C2, { at: 8, v: 1, harm: true, hv: 0.5 }); s.mel(['theremin', { p: 'violin' }, 'choir'], "B6 e2|g6 e2|e6 c2|^d4 f4|B6 e2|g6 e2|e6 a2|f4 ^d4|B6 e2|g6 e2|e6 c2|^d4 f4|d6 g2|g6 e2|f4 a4|g6 z2", { v: 0.85, legato: true }); s.mel(['piano', { p: 'piano', oct: -1 }], [THROAT, T2].join('|'), { v: 0.9 }); s.pad(['super', 'choir'], { lo: 55, v: 0.65 }); s.drums({ o: '..x...x...x...x.' }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); slip(s, 7); slip(s, 15);
    a.mel(['growl', 'reese'], THROAT, { v: 1 }); a.mel(['growl', 'reese'], T2, { at: 8, v: 1 }); a.run('shred', ['0 2 4 7 4 2 0 2 4 7 9 7 4 2 4 7', '7 6 5 4 5 6 7 9 11 9 7 4 7 4 2 0'], { lo: 64, v: 0.75 }); a.stab('gtr', 'X..X..X.X..X..X.', { lo: 40, n: 1, v: 0.85 }); a.drums({ p: '....x.......x...', glitch: '..............x.' }); } },
], { room: { time: 1.7 } });
