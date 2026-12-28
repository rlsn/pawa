// The first region: "The Way Home", D major. One melody of thirty-two bars for a saxophone in no hurry, an acoustic guitar that goes on picking, and a piano that remembers the end of
// every line. All three play from the first bar to the last and there is no beginning and no end: it goes round like a road one knows.
// mus_plains always plays. fight_plains is the drummer, a bass and a guitar that is strummed, for when somebody starts shooting. Usage: node game/tools/plains.js
'use strict';
const { Song } = require('./band.js'), { view } = require('./score.js');
const CH = 'D A/C# Bm7 F#m7 Gmaj7 D/F# Em7 A7 D F#7/A# Bm7 Am7:2 D7:2 Gmaj7 Gm6 D/A A7 Bm7 F#m7 Gmaj7 D/F# Em7 A7 Dmaj7 D7 Gmaj7 A7 F#m7 Bm7 Em7 Gm6 D/A:2 A7:2 D';
const SAX = "f6 ed|e6 z2|d4 f2a2|c'3b a4|b6 af|a4 f4|g3f e2d2|e6 z2|f6 ga|^a4 c'4|d'6 c'b|=c'4 a2f2|b6 ab|_b6 g2|f4 a4|g3f e4|d8|z2e2 f2a2|b4 d'4|a6 z2|g4 b4|c'3b a2g2|f8|a4 =c'4|b3c' d'4|e'4 c'4|c'3b a4|d'3c' b2a2|g4 b2d'2|_b6 g2|f4 e4|d6 z2";
const PIANO = "z8|z4 eac'2|z8|z4 z2fa|z8|z8|z8|z4 zegc'|z8|z8|z4 z2fb|z8|z4 z2dg|z8|z8|z4 z2eg|z2f2 b2d'2|c'4 z4|z8|z4 zfad'|z8|z8|z2a2 c'2f'2|e'2d'2 z4|z8|z8|z4 z2ac'|z8|z8|z8|z8|z2fa d'2a2";
const BARS = 32, how = { bpm: 90, key: 'D', bar: 4, intro: 0, bars: BARS, seam: 2, dyn: [[0, BARS * 4, 0.92, 0.92]] }, S = new Song('plains', how), F = new Song('plains+', how, S); S.chords(0, CH); S.carry = F.carry = true;

{ const q = view(S, 0, BARS * 4, 4, 'D'); q.mel({ p: 'sax', up: 0 }, SAX, { v: 0.85, legato: true }); q.mel({ p: 'grand', up: 3 }, PIANO, { v: 0.72, free: true });
  q.arp('nylon', '0.2.3.2.1.3.2.3.', { lo: 45, v: 0.95, len: 3 }); q.arp({ p: 'grand', up: 1 }, '0.....2.3...2...', { lo: 50, v: 0.62, len: 5 }); q.low('grand', 'r-------5-------', { lo: 38, v: 0.75 }); q.low('pizz', 'r.......5.......', { lo: 38, v: 0.7 }); q.pad('strings', { lo: 54, v: 0.75 });
  S.save('mus_plains', { lufs: -17.5, room: { time: 2 } }); }
{ const s = view(F, 0, BARS * 4, 4, 'D'); s.drums({ k: 'x.....x...x.....', s: '....x..-.-..x..-', h: 'x.x.x.x.x.x.x.x.', b: '..x...x...x...x.' }); for (let i = 7; i < BARS; i += 8) s.drums({ 1: '........x.x.....', 3: '............x.x.' }, { from: i, to: i + 1 });
  s.low('bass', 'r.....r.5...r.u.', { lo: 33, v: 0.95 }); s.strum('nylon', 'X..xX.xxX..xX.xx', { lo: 50, v: 0.85 }); s.stab('stacc', '..x...x...x...x.', { lo: 54, n: 3, v: 0.55 });
  F.save('fight_plains', { lufs: -14.5, mono: true, room: { time: 1.2 } }); }
