// TERMS OF SERVICE: "By Fighting You Agree". A fugue in G minor for organ, because nobody has ever read one to the end either. The subject is a clause: two stamps, a leap, and then the small print. Every
// four bars another voice comes in and reads the same clause a little further up or down while the ones before it object. There is a typewriter taking it all down and a gavel.
// The second theme is the oath, with a jury. Then somebody turns the page, and the next page is the same page, and in the end they have all signed it for you
'use strict';
const { compose } = require('../score.js');
const S = 'Gm D7/F# Gm D7b9', A = 'Dm A7/C# Dm A7b9', FUGUE = [S, A, S, 'Dm A7/C# Dm D7b9'].join(' '), OATH = 'Eb Bb Cm Gm Eb Bb Am7b5 D7 Gm F Eb D7 Cm Ab D7 Gm';
/** The clause, the same clause as read by the other side, and what everybody else says while it is being read */
const CLAUSE = "g.g.z2 d'3c'|b/a/g/^f/ a2 d2f2|g/a/b/c'/ d'2 b2g2|e'2c'2 a2^f2", REPLY = "d.d.z2 a3g|f/=e/d/^c/ e2 A2c2|d/=e/f/g/ a2 f2d2|_b2g2 =e2^c2", LAST = "d.d.z2 a3g|f/=e/d/^c/ e2 A2c2|d/=e/f/g/ a2 f2d2|e2c2 A2^F2";
const OBJECT = "z2BA G2B2|A4 ^F2A2|B2AG B2d2|c4 A4", OBJECT2 = "z2F=E D2F2|=E4 ^C2E2|F2=ED F2A2|G4 =E4", OBJECT3 = "z2F=E D2F2|=E4 ^C2E2|F2=ED F2A2|A4 C4", R4 = 'z8|z8|z8|z8';
const HAND = "g6 ab|b4 f4|g4 c'4|b6 ab|e'6 d'c'|d'4 b2f2|c'4 e'2c'2|a6 ^f2|g4 b2d'2|c'4 a2c'2|b4 g2b2|a4 ^f2a2|c'4 e'2c'2|_a4 c'2e'2|d'4 ^f2a2|g6 z2", KNEEL = "zEGB e4|D4 F4|E4 G4|zDGB d4|G4 E4|F4 D4|E4 C4|zA,D^F A4|G4 D4|F4 A4|G4 E4|^F4 A4|G4 E4|C4 E4|^F4 D4|zGFD G4";
const type = (s, o = {}) => s.drums({ y: 'x.xxx.x.xx.xx.x.x.x.xxx.x.xxx...' }, o), ding = (s, bars) => { for (const i of bars) s.hit('tri', i, 0.12); }, gavel = (s, bars) => { for (const i of bars) s.drums({ g: 'X...X...........' }, { from: i, to: i + 1 }); };
const court = (s, big) => s.drums(big ? { k: 'x..x..x.x..x..x.', s: '....X.......X..o', h: 'x.x.x.x.x.x.x.x.' } : { k: 'x...x...x...x...', s: '....x.......x...', h: '..x...x...x...x.' }), roll = (s, i) => s.drums({ s: 'x..x..x.x.x.xxxx' }, { from: i, to: i + 1 }), print = (s, v = 0.5) => s.arp({ p: 'harpsi', up: 1 }, '3210321042104321', { lo: 58, v });
const jury = (a, v = 0.95) => a.stab('mantra', 'X.X.......X.....', { lo: 50, n: 3, v, len: 0.35 }), law = (a, v = 0.85) => { a.stab('gtr', 'X.X..xX.x.X..xx.', { lo: 38, n: 1, v }); a.low('growl', 'r-------r-------', { lo: 38, v: 0.7 }); };

compose('terms', { bpm: 160, key: 'Gm', floor: { bass: ['bass', 'low'], fig: 'r.r...r.r.r...r.', lo: 31, pad: 'strings', plo: 50, pv: 0.35 } }, [
  { n: 'all rise', ch: 'Gm Gm Eb Eb Cm Am7b5 D7 D7', dyn: [0.75, 1], floor: { from: 4, pad: 4 }, play(s) {
    s.mel('pipe', "[Gdgb]4 z4|z8|[Gegb]4 z4|z8|c'/b/a/g/ e2 c2e2|e'/d'/c'/b/ a2 e2c2|d/^f/a/c'/ d'2 a2f2|d'6 z2", { v: 1, free: true }); s.mel('pipe', "G,4 z4|z8|E,4 z4|z8|C8|C8|D8|D6 z2", { v: 0.9 }); gavel(s, [1, 3]); type(s, { from: 1 }); ding(s, [4, 8 - 0.25]); s.drums({ k: 'x...x...x...x...' }, { from: 4 }); s.stab('mantra', 'X.X.............', { lo: 50, n: 3, v: 0.8, len: 0.35, from: 2 }); roll(s, 7); s.rise(8, 6, 0.2); } },
  // one voice, two voices, three voices, four
  { n: 'the clause', ch: FUGUE, dyn: [0.84, 1], play(s, a) {
    court(s); type(s); ding(s, [4, 8, 12]); s.mel(['pipe', { p: 'harpsi', up: 3 }], [CLAUSE, R4, R4, R4].join('|'), { oct: -1, v: 1 }); s.mel(['pipe', { p: 'oboe', up: 1 }], [R4, REPLY, R4, R4].join('|'), { v: 1 }); s.mel(['pipe', 'cello'], [R4, OBJECT2, OBJECT, OBJECT3].join('|'), { oct: 0, v: 0.8 }); s.mel(['pipe', 'violin', { p: 'trumpet', up: -2 }], [R4, R4, CLAUSE, R4].join('|'), { v: 1 }); s.mel(['trombone', { p: 'pipe', up: 1 }, 'cello'], [R4, R4, R4, LAST].join('|'), { oct: -1, v: 1 }); s.mel(['violin', 'pipe'], [R4, R4, R4, "a8|g4 =e4|f8|a4 ^f4"].join('|'), { v: 0.8 }); gavel(s, [15]); roll(s, 15);
    law(a); jury(a); a.mel('shred', "b8|a8|d'8|c'4 a4|a8|g4 =e4|f8|g4 =e4|b8|a8|d'8|c'4 a4|a8|g4 =e4|f8|a4 ^f4", { oct: -1, v: 0.9, legato: true }); a.drums({ T: 'X.X.......X.....' }); } },
  // repeat after me
  { n: 'the oath', ch: OATH, dyn: [0.94, 1], play(s, a) {
    court(s, true); type(s); print(s, 0.45); s.mel(['strings', 'trumpet', { p: 'crew', oct: -1 }], HAND, { v: 1, legato: true }); s.mel([{ p: 'pipe', up: -1 }, 'trombone'], KNEEL, { v: 0.85 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); gavel(s, [7]); roll(s, 7); roll(s, 15); ding(s, [4, 8, 12]);
    law(a); jury(a); a.mel('shred', HAND, { oct: -1, v: 0.9, harm: true, legato: true }); a.drums({ T: 'X.....x...X.....' }); } },
  // you will find that the next page is very similar
  { n: 'turning the page', ch: 'Gm Gm Ab/G Ab/G Gm Cm/G D7/F# D7', dyn: [0.7, 0.8], floor: { v: 0.6, pad: 0 }, play(s, a) {
    print(s, 0.5); type(s); s.mel('mantra', "G.G.GG G2G2|G.G.GG G4|_A.A.AA A2A2|_A.A.AA A4|G.G.GG G2G2|G.G.GG G4|^F.F.FF F2F2|^F.F.FF F4", { v: 0.9 }); s.mel('oboe', "z8|z4 d'3c'|_a8|z4 e'3c'|b8|z4 c'3b|a8|^f8", { v: 0.85, legato: true }); ding(s, [2, 4, 6]); gavel(s, [7]); s.drums({ k: 'x.......x.......' });
    a.low('growl', 'r---------------', { lo: 31, v: 0.9 }); a.drums({ T: 'X.X.......X.....' }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 38, n: 1, len: 'on', v: 0.65 }); } },
  // everybody starts reading before the one before has finished
  { n: 'all of you at once', ch: 'Gm Am7b5 Bb Cm Eb C#dim7 D7 D7', dyn: [0.82, 1], rises: true, play(s, a) {
    const ONE = "g.g.z2 d'3b|a.a.z2 e'3c'|b.b.z2 d'3b|c'.c'.z2 e'3c'|e.e.z2 b3g|^c'.c'.z2 b3g|d'.d'.z2 c'3a|d'.d'.d'.z ^f.f.f.z", TWO = "z2G.G. G4|z2A.A. A4|z2B.B. B4|z2c.c. c4|z2E.E. E4|z2G.G. G4|z2^F.F. F4|^F.F.F.z D.D.D.z"; s.mel(['pipe', 'trumpet', 'violin'], ONE, { v: 1 }); s.mel(['pipe', 'trombone'], TWO, { v: 0.95 }); type(s, { to: 7 }); s.drums({ g: 'X...X...........', k: 'x...x...x...x...', h: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); s.build({ lo: 31 });
    law(a, 0.95); jury(a); a.mel('shred', ONE, { oct: -1, v: 0.95, harm: true }); a.drums({ T: 'X.X.......X.....' }); } },
  { n: 'the clause, enforced', ch: FUGUE, play(s, a) {
    court(s, true); type(s); print(s, 0.4); s.mel(['trumpet', 'pipe', 'violin'], [CLAUSE, REPLY, CLAUSE, LAST].join('|'), { v: 1 }); s.mel(['pipe', 'cello', { p: 'brass', up: 0 }], [OBJECT, OBJECT2, OBJECT, OBJECT3].join('|'), { v: 0.9 }); s.mel(['trombone', 'low'], "G,4 B,4|A,4 D4|B,4 G,4|C4 A,4|D4 F4|=E4 ^C4|D4 A,4|G,4 ^C4|G,4 B,4|A,4 D4|B,4 G,4|C4 A,4|D4 F4|=E4 ^C4|D4 A,4|C4 ^F,4", { v: 0.8 }); s.pad('choir', { lo: 55, v: 0.6 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); gavel(s, [3, 7, 11, 15]); roll(s, 7); roll(s, 15);
    law(a, 0.95); jury(a, 1); a.mel('shred', "b8|a8|d'8|c'4 a4|a8|g4 =e4|f8|g4 =e4|b8|a8|d'8|c'4 a4|a8|g4 =e4|f8|a4 ^f4", { oct: -1, v: 1, legato: true, harm: true }); a.drums({ T: 'X.X..x....X.....', d: 'x.x.x.x.x.x.x.x.' }); } },
  { n: 'signed', ch: OATH, play(s, a) {
    court(s, true); type(s); print(s, 0.5); s.mel(['strings', 'trumpet', 'pipe', { p: 'crew', oct: -1 }], HAND, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello', { p: 'brass', up: -2 }], KNEEL, { v: 0.95 }); s.pad('choir', { lo: 58, v: 0.75 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); gavel(s, [7]); s.drums({ g: 'X...X...X.......' }, { from: 15 }); roll(s, 7);
    law(a, 0.95); jury(a, 1); a.mel('shred', HAND, { oct: -1, v: 0.95, harm: true, legato: true }); a.drums({ T: 'X.....x...X.....', d: 'x.x.x.x.x.x.x.x.' }); } },
], { room: { time: 2.2 } });
