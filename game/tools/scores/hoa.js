// THE HOMEOWNERS: "Notice of Violation". A march in very good taste for harpsichord, oboe and doorbell, C minor. The whole piece is a doorbell: ding, dong, and then somebody
// waits, and then there are three short knocks. Nobody opens, so it rings again, one step higher. The second theme is what they have come to say. In the variations the bell is
// a music box, then a fist, and in the end the entire street
'use strict';
const { compose } = require('../score.js');
const T1 = "g2e2 z4|g2e2 zc.d.e.|a2f2 z4|a2f2 zd.e.f.|b2g2 ze.f.g.|c'2a2 zf.g.a.|g4 f2d2|c2z2 z4", C1 = 'Cm Cm Fm Bb7 Eb Ab G7 Cm';
const T2 = "e'6 d'e'|f'2d'2 b4|e'6 d'c'|g6 z2|a6 ga|c'2a2 f4|d'6 c'=b|g4 z4", C2 = 'Ab Bb Cm Cm Fm Fm G7 G7', T2B = "e'6 d'e'|f'2d'2 b4|g'6 f'e'|c'6 z2|a'6 g'a'|c''2a'2 f'4|g'4 f'2d'2|c'6 z2", C2B = 'Ab Bb Eb Cm Fm Fm G7 Cm';
/** The three knocks, in every silence the tune leaves */
const KNOCK = "z4 zg.g.g.|z8|z4 zc'.c'.c'.|z8|z8|z8|z8|z4 zg.g.g.", OVER = "g'6 f'e'|c'6 z2|c'6 d'e'|f'6 z2|g'6 f'e'|c'6 z2|=b6 c'd'|c'6 z2";
const rap = (s, o) => s.drums({ knock: '..........x.x.x.................' }, o), bell = (s, bars, a = 79, b = 75) => { for (const i of bars) { s.note('tubular', i, a, 1.5, 0.8); s.note('tubular', i + 0.25, b, 2, 0.7); } };
const walk = (s, v = 0.5) => { s.stab({ p: 'harpsi', up: 1 }, '....x.......x...', { lo: 60, n: 3, v, len: 0.25 }); }, march = (s, big) => { s.drums(big ? { k: 'x...x.x.x...x.x.', s: '....X..o....X.oo', h: 'x.x.x.x.x.x.x.x.' } : { k: 'x...x...x...x...', s: '....o.......o.oo', x: 'x.x.x.x.x.x.x.x.' }); }, roll = (s, i) => s.drums({ s: 'x..x..x.x.x.xxxx' }, { from: i, to: i + 1 });

compose('hoa', { bpm: 156, key: 'Cm', floor: { bass: ['bass', 'pizz'], fig: 'r.r...r.r.r.5.u.', lo: 31, pad: 'strings', plo: 55, pv: 0.55 } }, [
  { n: 'at the door', ch: 'Cm Cm Ab Ab Fm Fm G7 G7', dyn: [0.7, 1], floor: { from: 2, pad: 4 }, play(s) { bell(s, [0, 1, 2, 3]); bell(s, [4, 5], 80, 77); rap(s, { to: 6 }); s.drums({ k: 'x...x...x...x...', x: 'x.x.x.x.x.x.x.x.' }, { from: 4 }); s.pad('tremolo', { lo: 55, v: 0.7, from: 4 }); s.mel('harpsi', "z8|z8|z8|z8|z8|z8|=b2g2 b2g2|d'.d'.d'.z g'.g'.g'.z", { v: 1 }); s.drums({ knock: 'x.x.x...x.x.x...' }, { from: 7 }); s.rise(8, 6, 0.2); } },
  { n: 'first theme: the bell', ch: C1 + ' ' + C1, dyn: [0.86, 0.94], play(s, a) {
    walk(s); march(s); rap(s); s.mel([{ p: 'harpsi', up: 5 }, 'oboe'], T1, { v: 1 }); s.mel([{ p: 'harpsi', up: 5 }, 'violin', 'oboe'], T1, { at: 8, v: 1 }); s.mel('stacc', KNOCK, { at: 8, v: 0.95 }); roll(s, 15);
    a.stab('gtr', 'X~~~....X.......', { lo: 36, n: 1, len: 'on', v: 0.85 }); a.mel('shred', KNOCK, { v: 0.9, harm: true }); a.mel('shred', KNOCK, { at: 8, v: 0.95, harm: true }); a.drums({ door: 'X...............................' }); } },
  // it has come to our attention
  { n: 'second theme: the letter', ch: C2 + ' ' + C2B, dyn: [0.95, 1], play(s, a) {
    march(s, true); s.arp({ p: 'harpsi', up: 1 }, '0.1.2.1.0.1.2.1.', { lo: 60, v: 0.55 }); s.mel(['strings', 'violin'], T2, { v: 1, legato: true }); s.mel(['strings', 'violin', 'trumpet'], T2B, { at: 8, v: 1, legato: true }); bell(s, [3, 7]); s.drums({ knock: '..........x.x.x.' }, { from: 3, to: 4 }); s.drums({ knock: '..........x.x.x.' }, { from: 7, to: 8 }); s.mel('trombone', "C4 E4|D4 F4|E4 G4|E6 z2|F4 C4|A,4 C4|G,4 =B,4|D4 z4", { v: 0.8 }); s.mel('trombone', "C4 E4|D4 F4|E4 B,4|C6 z2|F4 C4|A,4 C4|G,4 =B,4|C4 z4", { at: 8, v: 0.8 }); s.hit('crash', 0, 0.22); s.hit('crash', 8, 0.2);
    a.stab('gtr', 'X.x...x.X.x...x.', { lo: 36, n: 1, v: 0.85 }); a.mel('shred', T2, { oct: -1, v: 0.85 }); a.mel('shred', T2B, { at: 8, oct: -1, v: 0.85, harm: true }); a.drums({ door: '........X.X.X...................' }); } },
  // good morning! We noticed that your bins are out
  { n: 'variation 1: music box', ch: C1, dyn: 0.74, floor: 0.85, play(s, a) {
    s.mel([{ p: 'celesta', up: 3 }, 'box'], "g.e.z2 z4|g.e.z2 zc.d.e.|a.f.z2 z4|a.f.z2 zd.e.f.|b.g.z2 ze.f.g.|c'.a.z2 zf.g.a.|g2z2 f.d.z2|c2z2 z4", { oct: 1, v: 1 }); s.mel('oboe', "z8|z4 z2g2|a6 z2|z4 z2f2|g6 z2|a6 z2|g4 =B4|c6 z2", { v: 0.8, legato: true }); s.drums({ k: 'x...x...x...x...', x: '..x...x...x...x.' }); rap(s);
    a.low('cello', 'r---------------', { lo: 36, v: 0.9 }); a.drums({ door: 'X...............................' }); a.stab('gtr', 'X~~~~~~~~~~~~~~~', { lo: 36, n: 1, len: 'on', v: 0.6 }); } },
  // nobody opens
  { n: 'development: louder', ch: 'Cm Fm Eb Ab Fm G7 G7 G7', dyn: [0.82, 1], rises: true, play(s, a) {
    s.mel(['trumpet', { p: 'harpsi', up: 4 }], "g2e2 z4|a2f2 z4|b2g2 z4|c'2a2 z4|c'2a2 c'2a2|d'2=b2 d'2b2|f'2d'2 f'2d'2|g'.g'.g'.z g'.g'.g'.z", { v: 1 }); s.mel(['trombone', 'cello'], "z4 G2E2|z4 A2F2|z4 B2G2|z4 c2A2|z8|z8|z8|z8", { v: 0.95 }); s.drums({ k: 'x...x...x...x...', knock: 'x.x.x...x.x.x...', h: 'x.x.x.x.x.x.x.x.' }, { to: 4 }); s.build({ lo: 31 }); bell(s, [0], 79, 75);
    a.stab('gtr', 'X.x.x...X.x.x...', { lo: 36, n: 1, v: 0.9 }); a.drums({ door: 'X...X...X.......' }); a.mel('shred', "z8|z8|z8|z8|z8|z8|d'2=b2 d'2b2|g'.g'.g'.z g'.g'.g'.z", { oct: -1, v: 0.95, harm: true, free: true }); } },
  // torches. The bell is a fist now, and it is underneath
  { n: 'variation 2: the whole street', ch: C1 + ' ' + C1, play(s, a) {
    march(s, true); rap(s); s.mel([{ p: 'trombone', up: 4 }, 'brass'], T1, { oct: -1, v: 1 }); s.mel([{ p: 'trombone', up: 2 }, 'brass', { p: 'trumpet', oct: 1 }], T1, { at: 8, oct: -1, v: 1 }); s.mel(['violin', 'strings'], OVER, { v: 0.8, legato: true }); s.mel(['violin', 'strings', 'choir'], OVER, { at: 8, v: 0.85, legato: true }); s.stab('stacc', '..........x.x.x.................', { lo: 67, n: 3, v: 0.95 }); bell(s, [0, 8]); s.hit('crash', 0, 0.24); s.hit('crash', 8, 0.22); roll(s, 7); roll(s, 15);
    a.mel('shred', T1, { v: 0.85, harm: true }); a.mel('shred', T1, { at: 8, v: 0.9, harm: true }); a.stab('gtr', 'X.xxX.x.X.X.X.x.', { lo: 36, n: 1, v: 0.85 }); a.drums({ door: 'X.........X.X.X.................' }); } },
  { n: 'second theme, signed by everybody', ch: C2 + ' ' + C2B, play(s, a) {
    march(s, true); s.arp({ p: 'harpsi', up: 2 }, '0213021302130213', { lo: 60, v: 0.55 }); s.mel(['trumpet', 'strings', { p: 'violin', oct: 1 }], T2, { v: 1, legato: true }); s.mel(['trumpet', 'strings', { p: 'violin' }], T2B, { at: 8, v: 1, legato: true, harm: true, hv: 0.6 }); s.mel(['trombone', 'cello'], "C4 E4|D4 F4|E4 G4|z4 G2E2|F4 C4|A,4 C4|G,4 =B,4|z4 G2=B2|C4 E4|D4 F4|E4 B,4|z4 G2E2|F4 C4|A,4 C4|G,4 =B,4|C.C.C.z C4", { v: 0.95 }); s.pad('choir', { lo: 60, v: 0.75 }); bell(s, [3, 7, 11]); s.drums({ knock: '..........x.x.x.' }, { from: 3, to: 4 }); s.drums({ knock: '..........x.x.x.' }, { from: 11, to: 12 }); s.hit('crash', 0, 0.26); s.hit('crash', 8, 0.24); roll(s, 7); s.drums({ knock: 'X.X.X...X.......' }, { from: 15 });
    a.stab('gtr', 'X.x...x.X.x.X.x.', { lo: 36, n: 1, v: 0.9 }); a.mel('shred', T2, { oct: -1, v: 0.9, harm: true }); a.mel('shred', T2B, { at: 8, oct: -1, v: 0.9, harm: true }); a.drums({ door: '........X.X.X...................' }); } },
], { room: { time: 1.5 } });
