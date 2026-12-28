// OLD GROWTH: "It Remembers the Paper Mill". A ritual in twelve eight, E minor, for tree trunks, cellos and a great many men who should not be in this forest. The root stays on its E and
// stamps, three to every step, and the tune gets up on it like something that has been asleep for nine hundred years. Then the crown opens. In the clearing a flute remembers
// how it was before the mill, and after that the saws start, and it remembers those too
'use strict';
const { compose } = require('../score.js'), { read } = require('../band.js');
/** Written in twelve eighths to the bar and played three to the beat */
const tri = src => { const l = read(src, 'Em', 6, false, true), q = l.map(n => ({ ...n, t: n.t * 2 / 3, d: n.d * 2 / 3 })); q.len = l.len * 2 / 3; return q; }, T = { step: 1 / 3 };
const ROOT = 'Em F/E Em D/E Em C Am B7 Em F/E Em D/E C Am B7 Em', CROWN = 'C D Em G C Am F B7 C D Em G Am F B7 Em';
const WAKE = "E3 G2A B6|c3 B2A =F6|E3 G2A B3 e3|d2e d2B A6|B3 e2d B2A G3|c3 e2d c6|A3 c2B A2G E3|^D3 F3 B6|e3 g2f e6|=f3 e2c A6|e3 g2a b3 g3|a2b a2f d6|g3 e2c g3 e3|a3 e2c a3 c'3|b3 a2f ^d3 f3|e9 z3";
const SKY = "g9 e3|a9 f3|b6 g3 b3|d'9 b3|e'6 c'3 g3|c'9 a3|=f3 a3 c'3 a3|b6 ^d3 f3|g3 g2a g3 e3|a3 a2b a3 f3|b3 b2c' b3 g3|d'9 d'3|e'6 c'3 a3|=f3 a3 c'6|b3 a2f ^d3 f3|e9 z3";
/** Something further off that answers, in the half of the bar where the tune stands still */
const FAR = "z6 e3 b3|z6 c3 =f3|z6 g3 b3|z6 f3 a3|z6 e3 g3|z6 e3 g3|z6 c3 e3|z6 f3 ^d3|z6 g3 b3|z6 =f3 a3|z6 e3 b3|z6 f3 a3|z6 e3 g3|z6 e3 a3|z6 f3 b3|b3 g3 e6";
const BOUGH = "E2G c2G E2G c3|F2A d2A F2A d3|G2B e2B G2B e3|G2B d2B G2B d3|E2G c2G E2G c3|E2A c2A E2A c3|=F2A c2A F2A c3|^D2F B2F ^D2F B3|E2G c2G E2G c3|F2A d2A F2A d3|G2B e2B G2B e3|G2B d2B G2B d3|E2A c2A E2A c3|=F2A c2A F2A c3|^D2F B2F ^D2F B3|E3 B,3 E6";
const stamp = (s, big, o = {}) => s.drums(big ? { T: 'X.xx.xX.xx.x', k: 'x..x..x..x..', s: '...X.....X..', 3: '........x.xx' } : { T: 'X....xX.....', k: 'x.....x.....', x: 'x.xx.xx.xx.x', w: '...x.....x.x' }, { ...T, ...o }), fall = (s, i) => s.drums({ T: 'X.xX.xXxxXXX', s: 'x..x..x.xxxx' }, { ...T, from: i, to: i + 1 });
const saw = (s, v, o = {}) => s.stab('stacc', 'X.xx.xX.xx.x', { ...T, lo: 40, n: 2, v, len: 0.2, ...o }), leaves = (s, v, o = {}) => s.arp('harp', '024354230213', { ...T, lo: 57, v, acc: 3, ...o });
const amps = (a, v = 0.85) => { a.stab('gtr', 'X.xX.xX.xX.x', { ...T, lo: 40, n: 1, v, len: 0.26 }); a.low('growl', 'r-----r-----', { ...T, lo: 28, v: 0.8 }); };

compose('oldgrowth', { bpm: 152, key: 'Em', metre: '12/8', floor: { play: (s, k, at) => { s.low(['low', 'bass'], 'r.rr.rr.rr.5', { ...T, ...at, lo: 28, v: 0.9 * k }); }, pad: 'strings', plo: 52, pv: 0.4 } }, [
  // it was only a tree a moment ago
  { n: 'nine hundred years', ch: 'Em Em F/E F/E Em Em B7 B7', dyn: [0.65, 1], floor: { from: 4, pad: 2 }, play(s) {
    s.low('growl', 'r-----------', { ...T, lo: 28, v: 0.9, to: 4 }); s.drums({ T: 'X....x......' }, { ...T, to: 4 }); s.drums({ creak: 'x.......................' }, { ...T, to: 4 }); s.mel('crew', tri("E6 B6|z12|=F6 c6|z12|E3 G2A B6|e3 d2B G6|F3 A3 B3 A3|B9 z3"), { oct: -1, v: 0.95 }); stamp(s, false, { from: 4, to: 7 }); saw(s, 0.6, { from: 4 }); fall(s, 7); s.rise(8, 6, 0.22); } },
  { n: 'it gets up', ch: ROOT, dyn: [0.88, 0.96], play(s, a) {
    stamp(s); saw(s, 0.6); s.mel([{ p: 'cello', up: 4 }, { p: 'trombone', oct: -1 }, 'crew'], tri(WAKE), { v: 1 }); s.mel('strings', tri(WAKE.split('|').slice(8).join('|')), { at: 8, v: 0.9 }); leaves(s, 0.45, { from: 8 }); s.drums({ crack: 'x...........' }, { ...T, from: 7, to: 8 }); fall(s, 7); fall(s, 15);
    amps(a); a.mel('shred', tri(FAR), { v: 0.95 }); a.drums({ T: 'X..x..X..x.x', a: '...x.....x..' }, T); } },
  // and then you see how far up it goes
  { n: 'the crown opens', ch: CROWN, dyn: [0.94, 1], play(s, a) {
    stamp(s, true); leaves(s, 0.5); s.mel(['strings', 'violin', { p: 'sopr', up: -2 }], tri(SKY), { v: 1, legato: true }); s.mel(['cello', { p: 'trombone', up: -3 }], tri(BOUGH), { v: 0.8 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2); fall(s, 7); fall(s, 15);
    amps(a); a.mel('shred', tri(SKY), { oct: -1, v: 0.9, harm: true, legato: true }); a.stab('mantra', 'X.....X..X..', { ...T, lo: 52, n: 2, v: 0.9, len: 0.3 }); } },
  // a clearing. There used to be more of them, or fewer, it depends how you count
  { n: 'before the mill', ch: 'Em C Am Em F C B7 B7', dyn: 0.72, floor: 0.6, play(s, a) {
    leaves(s, 0.6); s.mel('flute', tri("b6 a2g e3|g9 e3|a6 g2e c3|e9 z3|=f3 a2c' c'6|e3 g2a g6|f3 a2b c'2b a3|b9 z3"), { v: 1, legato: true }); s.mel('cello', tri("E12|G12|E12|G12|A12|G12|F12|^D12"), { v: 0.7, legato: true }); s.drums({ T: 'x.....x.....', x: '..x..x..x..x' }, T); s.drums({ creak: 'x.......................' }, { ...T, from: 3 });
    a.low('growl', 'r-----------', { ...T, lo: 28, v: 0.95 }); a.stab('mantra', 'x..x..x..x.x', { ...T, lo: 52, n: 1, v: 0.75, len: 0.25 }); } },
  // here they come. Every bar they are one tree nearer
  { n: 'the saws', ch: 'Em F G Ab Am Bb B7 B7', dyn: [0.82, 1], play(s, a) {
    const UP = tri("e3 g2e b6|=f3 a2f c'6|g3 b2g d'6|_a3 =c'2_a _e'6|a3 c'2a e'6|_b3 d'2_b =f3 _b3|b3 ^d'2b a3 f3|b2b b2b b3 z3"); stamp(s, false, { to: 4 }); stamp(s, true, { from: 4, to: 7 }); fall(s, 7); saw(s, 0.75); s.mel(['trumpet', 'strings', { p: 'trombone', oct: -1 }], UP, { v: 1 }); s.low('reese', 'r-----------', { ...T, lo: 40, v: 0.8 }); s.drums({ crack: 'x...........' }, T); s.rise(8, 8, 0.3);
    amps(a, 0.95); a.mel('shred', UP, { oct: -1, v: 0.95, harm: true }); a.drums({ a: 'x..x..x..x..' }, T); } },
  { n: 'it walks', ch: ROOT, play(s, a) {
    stamp(s, true); saw(s, 0.7); leaves(s, 0.45); s.mel([{ p: 'trombone', up: 3 }, 'brass', 'crew'], tri(WAKE), { oct: -1, v: 1 }); s.mel(['strings', 'violin'], tri(WAKE), { v: 0.85 }); s.mel('tubular', tri(FAR), { v: 0.5 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); fall(s, 7); fall(s, 15);
    amps(a, 0.95); a.mel('shred', tri(FAR), { v: 1, harm: true }); a.stab('mantra', 'X..X..X..X.x', { ...T, lo: 52, n: 2, v: 0.9, len: 0.25 }); a.drums({ T: 'X.xX.xX.xX.x', a: '...x.....x..' }, T); } },
  { n: 'the whole forest', ch: CROWN, play(s, a) {
    stamp(s, true); leaves(s, 0.5); s.mel(['strings', 'trumpet', 'sopr'], tri(SKY), { v: 1, legato: true, harm: true, hv: 0.5 }); s.mel(['cello', 'trombone', { p: 'brass', up: -3 }], tri(BOUGH), { v: 0.9 }); s.pad('choir', { lo: 55, v: 0.75 }); for (const i of [0, 4, 8, 12]) s.hit('crash', i, 0.24); fall(s, 7); fall(s, 15);
    amps(a, 0.95); a.mel('shred', tri(SKY), { oct: -1, v: 0.95, harm: true, legato: true }); a.stab('mantra', 'X..X..X..X.x', { ...T, lo: 52, n: 2, v: 0.9, len: 0.25 }); a.drums({ T: 'X.xX.xX.xXxx', a: '...x.....x..' }, T); } },
], { room: { time: 2 } });
