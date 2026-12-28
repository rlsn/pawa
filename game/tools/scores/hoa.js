// THE HOMEOWNERS: "Notice of Violation". Somebody is at the door and is not going to leave. C minor, for a harpsichord that hammers in threes against the beat, low strings, and a
// doorbell. The bass will not move off its C while the chords grind on top of it, half a step up and half a step back; later it climbs, half a step at a time, and takes the whole
// street with it. When they are angry there are fists on the door, amplifiers, and a second tune over the first
'use strict';
const { compose } = require('../score.js');
const DOOR = 'Cm Db/C Cm Bdim7/C Ab Fm D7/F# G7 Cm Db/C Cm Bdim7/C Ab Db G7 Cm', STAIRS = 'Ab Bb Bdim7 Cm Db Eb Edim7 Fm Fm Cm/Eb D7b9 G7 Ab Fm Db G7';
/** It prowls: a note, the one just under it, the note again, and then it jumps */
const PROWL = "G3^F G2c2|_d3c _d2f2|e3d c2G2|=B6 cd|e3d e2a2|a3g f2c2|=a3g ^f2d2|g4 zG=Bd|g3^f g2c'2|_d'3c' a2f2|g3^f g2e2|d3e f2a2|c'3b a2e2|_d'3c' a2f2|=b3c' d'2=b2|c'4 z4";
/** Up the stairs, and up the next flight a fourth higher */
const CLIMB = "e6 c2|f6 d2|a4 f2a2|g6 ef|a6 f2|b6 g2|_d'4 b2_d'2|c'6 z2|c'3a f2a2|g3e c2e2|^f4 =a2c'2|=b4 d'4|e'6 d'c'|c'4 a2c'2|_d'4 a2f2|=b2d'2 g4";
const STEPS = "z2A,C E4|z2B,D F4|z2=B,D F4|z2CE G4|z2_DF A4|z2EG B4|z2=EG B4|z2FA c4|F4 A4|E4 G4|D4 ^F4|G4 F4|z2CE A4|z2CF A4|F4 A4|G4 F4";
/** Phase two sings this over the prowling, and it is not the same song */
const ANGER = "c'6 g2|_d'6 a2|c'4 e'4|=b6 z2|c'4 a2c'2|f4 a2c'2|c'4 =a4|=b4 d'4|E4 G4|F4 A4|E4 c4|F4 A4|E4 A4|F4 A4|G4 =B4|c2c.c. c2z2";
const GRIP = 'X..X..X..X..X.X.', half = (l, z) => l.split('|').slice(z ? 8 : 0, z ? 16 : 8).join('|');
/** The machine: twelve sixteenths in threes, four in twos, in every bar of the piece */
const hammer = (s, v = 0.5, o = {}) => { s.arp({ p: 'harpsi', up: 1 }, '2102102102103132', { lo: 60, v, acc: 3, ...o }); s.stab('stacc', 'X..x..x..x..x.x.', { lo: 48, n: 2, v: v * 1.25, len: 0.18, ...(o.from ? { from: o.from } : {}) }); };
const drive = (s, big) => s.drums(big ? { k: 'x..x..x..x..x.x.', s: '....X.......X..o', h: 'x.x.x.x.x.x.x.x.', 3: '............x.x.' } : { k: 'x..x..x..x..x.x.', s: '....x.......x...', x: 'x.x.x.x.x.x.x.x.' }), roll = (s, i) => s.drums({ s: 'x..x..x.x.x.xxxx' }, { from: i, to: i + 1 });
const amps = (a, v = 0.85) => { a.stab('gtr', GRIP, { lo: 36, n: 1, v }); a.low('growl', 'r..r..r..r..r.r.', { lo: 36, v: 0.7 }); }, fists = (a, big) => a.drums({ door: big ? 'X.....X.....X.X.' : 'X.....X.........', T: big ? 'x..x..x..x..x.x.' : '............x.x.' });

compose('hoa', { bpm: 168, key: 'Cm', floor: { bass: ['bass', 'pizz'], fig: 'r..r..r..r..r.u.', lo: 31, pad: 'strings', plo: 52, pv: 0.45 } }, [
  // one bell, and somebody breathing on the other side of the glass
  { n: 'the bell', ch: 'Cm Cm Db/C Db/C Cm Bdim7/C G7 G7', dyn: [0.65, 1], floor: { from: 4, pad: 2 }, play(s) {
    s.mel('tubular', "g4 e4|z8|a4 f4|z8|g4 e4|a4 f4|z8|z8", { v: 0.85 }); hammer(s, 0.5, { from: 2 }); s.drums({ k: 'x..x............' }, { to: 4 }); s.drums({ k: 'x..x..x..x..x.x.', x: 'x.x.x.x.x.x.x.x.' }, { from: 4, to: 7 }); s.mel('tremolo', "z8|z8|z8|z8|e8|f8|g8|=b8", { v: 0.75 }); s.drums({ knock: 'x.x.x...........' }, { from: 3, to: 4 }); roll(s, 7); s.rise(8, 8, 0.25); } },
  { n: 'at the door', ch: DOOR, dyn: [0.85, 0.95], play(s, a) {
    hammer(s); drive(s); s.mel(['violin', { p: 'cello', up: 3 }], PROWL, { v: 1 }); s.mel(['oboe', { p: 'trumpet', up: -5 }], half(PROWL, 1), { at: 8, v: 0.85 }); s.hit('crash', 0, 0.2); s.drums({ knock: '........x.x.x...' }, { from: 15 }); roll(s, 7);
    amps(a); fists(a); a.mel('shred', ANGER, { v: 0.9, legato: true }); } },
  { n: 'up the stairs', ch: STAIRS, dyn: [0.92, 1], play(s, a) {
    hammer(s, 0.45); drive(s, true); s.mel(['strings', 'violin', { p: 'trumpet', up: -2 }], CLIMB, { v: 1, legato: true }); s.mel(['trombone', 'cello'], STEPS, { v: 0.9 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); roll(s, 7); roll(s, 15);
    amps(a); fists(a, true); a.mel('shred', CLIMB, { oct: -1, v: 0.9, harm: true, legato: true }); } },
  // it has gone quiet. That is worse
  { n: 'it has gone quiet', ch: 'Cm Cm Db/C Db/C Cm Bdim7/C Bdim7/C G7', dyn: [0.62, 0.85], floor: { from: 4, pad: 0 }, play(s, a) {
    s.arp({ p: 'harpsi', up: 1 }, '2102102102103132', { lo: 60, v: 0.45, acc: 3 }); s.mel('tubular', "g4 e4|z8|a4 f4|z8|g4 e4|a4 f4|a4 f4|g4 d4", { v: 0.85 }); s.mel(['tremolo', 'ooh'], "c8|e8|f8|a8|g8|f8|a8|=b8", { v: 0.75 }); s.drums({ k: 'x..x............' }, { to: 4 }); s.drums({ k: 'x..x..x..x..x.x.', x: 'x.x.x.x.x.x.x.x.' }, { from: 4 }); s.drums({ knock: '........x.x.x...' }, { from: 1, to: 2 }); s.drums({ knock: '........x.x.x...' }, { from: 3, to: 4 });
    a.low('growl', 'r---------------', { lo: 36, v: 0.85 }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 36, n: 1, len: 'on', v: 0.7 }); a.drums({ door: 'X...............' }); } },
  { n: 'the hinges', ch: 'Ab Ab Bb Bb Bdim7 Bdim7 G7 G7', dyn: [0.85, 1], rises: true, play(s, a) {
    const PUSH = "a3g a2c'2|e'3c' a2e2|b3=a b2d'2|d'3b f2d2|=b3^a =b2d'2|a3f d2=B2|g3^f g2=b2|d'.d'.d'.z =b.b.b.z"; hammer(s, 0.45); s.mel(['trumpet', 'violin', { p: 'trombone', oct: -1 }], PUSH, { v: 1 }); s.drums({ k: 'x..x..x..x..x.x.', s: '....x.......x...', h: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); s.build({ lo: 31 });
    a.stab('gtr', GRIP, { lo: 36, n: 1, v: 0.9 }); fists(a, true); a.mel('shred', PUSH, { oct: -1, v: 0.9, harm: true }); } },
  // they are inside
  { n: 'they are inside', ch: DOOR, play(s, a) {
    hammer(s, 0.55); drive(s, true); s.mel([{ p: 'trombone', up: 3 }, 'brass'], PROWL, { oct: -1, v: 1 }); s.mel(['violin', { p: 'harpsi', up: 3 }], PROWL, { v: 0.9 }); s.pad('choir', { lo: 57, v: 0.7 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); roll(s, 7); s.drums({ knock: 'x.x.x...x.x.x...' }, { from: 15 });
    amps(a, 0.9); fists(a, true); a.mel('shred', ANGER, { v: 1, legato: true, harm: true }); a.drums({ d: 'x.x.x.x.x.x.x.x.' }); } },
  { n: 'all the way up', ch: STAIRS, play(s, a) {
    hammer(s, 0.5); drive(s, true); s.mel(['trumpet', 'strings', 'violin'], CLIMB, { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['trombone', 'cello', { p: 'brass', up: -3 }], STEPS, { v: 0.95 }); s.pad('choir', { lo: 60, v: 0.75 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); roll(s, 7); roll(s, 15);
    amps(a, 0.9); fists(a, true); a.mel('shred', CLIMB, { oct: -1, v: 0.95, harm: true, legato: true }); a.arp({ p: 'shred', up: -5 }, '0123210123432123', { lo: 60, v: 0.6 }); a.drums({ d: 'x.x.x.x.x.x.x.x.' }); } },
], { room: { time: 1.4 } });
