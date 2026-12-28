// How a boss piece is put together: a list of sections, one after the other, each with chords and a loudness of its own, and the
// two layers written side by side: s is what always plays, a joins in once the boss is angry. The pieces are in scores/, one file for each boss.
'use strict';
const { Song, read } = require('./band.js');
/** One layer, seen from one section: bars count from its beginning, and whoever is not told when to stop plays to its end. from and to are bars. */
const view = (S, at, len, B, key) => { const r = o => [at + (o.from || 0) * B, o.to === undefined ? at + len : at + o.to * B], each = (p, f) => { for (const q of Array.isArray(p) ? p : [p]) f(q); }, v = {
  S, at: (bar, beat = 0) => at + bar * B + beat, len: len / B,
  /** at: which bar to start in. Several players may be given at once, each with an octave of their own */
  mel(p, src, o = {}) { each(p, q => S.mel(q, at + (o.at || 0) * B, src, { ...o, oct: (o.oct || 0) + (q.oct || 0) })); return v; },
  drums(l, o = {}) { S.drums(...r(o), l, o); return v; }, hit(n, bar, g, o, rev, pan) { S.hit(n, at + bar * B, g, o, rev, pan); return v; }, rise(bar, beats, g) { S.rise(at + bar * B, beats, g); return v; }, note(p, bar, m, beats, vel) { each(p, q => { for (const n of typeof m === 'string' ? read(m, key)[0].m : [].concat(m)) S.note(q, at + bar * B, n, beats, vel); }); return v; },
  /** Every semitone from one note to another, in so many beats */
  slide(p, bar, from, to, beats, o = {}) { const [a, z] = [from, to].map(x => read(x, key)[0].m[0]), n = Math.abs(z - a) + 1; each(p, q => { for (let i = 0; i < n; i++) S.note(q, at + bar * B + i * beats / n, a + Math.sign(z - a) * i, beats / n, (o.v ?? 0.7) * (0.75 + 0.25 * i / n)); }); return v; } };
  /** The last four bars before the big tune: the drum doubles, and doubles again, and everybody leans on the same note. drum: another word for the snare */
  v.build = ({ bass = 'bass', lo = 33, drum = 's', from = len / B - 4, pad = 'tremolo', plo = 55, v: q = 0.85 } = {}) => { const e = len / B; v.low(bass, 'r.r.r.r.r.r.r.r.', { from, to: e, lo, v: q }); if (pad) v.pad(pad, { from, to: e, lo: plo, v: 0.8 }); v.low('timp', 'r.r.r.r.rrrrrrrr', { from: e - 1, to: e, lo: 36, v: 0.8 }); v.drums({ k: 'x...x...x...x...' }, { from, to: e - 1 }); v.drums({ [drum]: '....x.......x...' }, { from, to: e - 2 }); v.drums({ [drum]: 'o.o.o.o.o.o.o.o.' }, { from: e - 2, to: e - 1 }); v.drums({ k: 'x.x.x.x.x.x.x.x.', [drum]: 'ooooxxxxxxxxXXXX' }, { from: e - 1, to: e }); v.rise(e, 8, 0.3); return v; };
  for (const m of ['arp', 'strum', 'stab', 'low', 'run']) v[m] = (p, pat, o = {}) => { each(p, q => S[m](q, ...r(o), pat, o)); return v; }; v.pad = (p, o = {}) => { (S.late ||= []).push(() => each(p, q => S.pad(q, ...r(o), o))); return v; }; return v; };

/** With CHECK=1: where two notes that are held for a beat or longer lie a semitone apart, in bars. A suspension does that on purpose, a slip of the pen does not. */
function rough(S, what, R) { const l = S.log.filter(q => q[1] - q[0] > 0.7), o = R ? R.log.filter(q => q[1] - q[0] > 0.7) : l, seen = {}; let n = 0; for (const [a, b, m, , p] of l) for (const [c, d, k, , r] of o) { const D = Math.abs(m - k); if (D % 12 !== 1 && D % 12 !== 11) continue; const f = Math.max(a, c), z = Math.min(b, d); if (z - f < 0.9 || (!R && (c < a || (c === a && k <= m)))) continue; const maj7 = S.on(f).pcs.includes(((m % 12) + 12) % 12) && S.on(f).pcs.includes(((k % 12) + 12) % 12); if (maj7) continue; n++; const i = S.parts.filter(q => q <= f + 1e-6).length - 1, w = i < 0 ? 'intro' : S.names[i] + ' ' + ((f - S.parts[i]) / S.bars[i]).toFixed(2); (seen[w + ' over ' + S.on(f).name] ||= new Set()).add(p + ' ' + NOTE(m) + ' ' + r + ' ' + NOTE(k)); } console.log('    ' + n + ' semitones held, as ' + what + ': ' + Object.entries(seen).map(([w, s]) => w + ' [' + [...s].slice(0, 2).join(', ') + ']').join('; ')); }
const NOTE = m => ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'][((m % 12) + 12) % 12] + (Math.floor(m / 12) - 1);

/** secs: { n name, ch the chords (one for every bar, or Am:2 for two beats), dyn how loud as one number or [from, to], play(s, a) }, the first is the introduction.
    A piece keeps its key, its tempo and its four beats from the first bar to the last, and every section is eight bars or twice eight: it is there to be fought to. */
function compose(id, o, secs, desk = {}, temper = {}) {
  let t = 0; if (o.bpm <= 150) throw new Error(id + ' is too slow'); const l = secs.map((q, i) => { const len = q.ch.split(/[\s|]+/).filter(Boolean).reduce((x, w) => x + (+w.split(':')[1] || 4), 0), z = { ...q, bar: 4, len, at: t, key: o.key }; if (len % 32 && (i || len % 16)) throw new Error(id + ', ' + q.n + ': ' + len / 4 + ' bars'); t += len; return z; }), time = [[0, 1, o.swing || 0]], dyn = l.map(q => { const d = [].concat(q.dyn ?? 1); return [q.at, q.at + q.len, d[0], d[1] ?? d[0]]; });
  const I = l[0].len, how = { bpm: o.bpm, key: o.key, bar: 1, intro: I, bars: t - I, seam: o.seam || 8, time, dyn }, S = new Song(id, how), R = new Song(id + '+', how, S);
  for (const q of l) S.chords(q.at, q.ch, q.bar); for (const X of [S, R]) { X.parts = [...l.slice(1).map(q => q.at), t]; X.names = l.slice(1).map(q => q.n); X.bars = l.slice(1).map(q => q.bar); }
  // The floor: one bass figure and one held chord for the whole piece, so that a new section is the same piece going on. It is there from the first theme to the last bar, a
  // number makes it softer, from and to give it bars, and before a build-up (rises) it hands its bass over
  const floor = (s, q) => { const F = o.floor, z = typeof q.floor === 'object' ? q.floor : { v: q.floor }, k = z.v ?? 1; if (!F || (q === l[0] && !q.floor)) return; const at = { from: z.from || 0, to: s.len - (q.rises ? 4 : 0), low: z.low }; if (F.play) F.play(s, k, at); else s.low(F.bass, F.fig, { ...at, lo: F.lo, v: 0.95 * k }); if (F.pad) s.pad(F.pad, { from: z.pad ?? at.from, lo: F.plo, v: (F.pv ?? 0.6) * k }); };
  for (const q of l) { for (const X of [S, R]) { X.carry = true; X.key = q.key; X.B = q.bar; } try { const s = view(S, q.at, q.len, q.bar, q.key); floor(s, q); q.play(s, view(R, q.at, q.len, q.bar, q.key)); } catch (e) { e.message = id + ', ' + q.n + ': ' + e.message; throw e; } }
  // the held chords come last: they can only give way to the tunes once they know them
  for (const X of [S, R]) for (const f of X.late || []) f();
  S.save('mus_boss_' + id, { lufs: -13.5, ...desk }); R.save('fight_boss_' + id, { lufs: -16, mono: true, room: { time: 1.4 }, cut: 90, follow: S.out, ...temper });
  if (process.env.CHECK) { const [n, all, c] = S.clash(R); console.log('    ' + l.slice(1).map(q => q.n + ' ' + q.len / q.bar + 'x' + q.bar + ' ' + q.key).join(', ') + '\n    ' + n + ' of ' + all + ' angry notes rub against the tune ' + JSON.stringify(c)); rough(S, 'played'); rough(S, 'with the temper', R); } }
module.exports = { compose, view };
