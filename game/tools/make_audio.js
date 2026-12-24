// Synthesises every sound. The music is in make_music.js. Usage: node game/tools/make_audio.js
const { fs, path, OUT, SR, TAU, rnd, nz, wav, mk, osc, lp, env } = require('./synth.js');
const S = {
  shoot: () => { const o = osc(), o2 = osc(); return mk(0.2, t => env(t, 0.002, 0.045) * (o(1500 * Math.exp(-t * 16) + 260, 'tri') * 0.8 + o2(700 * Math.exp(-t * 20) + 130, 'sq') * 0.25 + nz() * 0.25 * Math.exp(-t * 90))); },
  heavy: () => { const o = osc(), f = lp(); return mk(0.36, t => env(t, 0.002, 0.09) * (o(420 * Math.exp(-t * 14) + 70, 'tri') + f(nz(), 1800) * 1.2 * Math.exp(-t * 25))); },
  fire: () => { const f = lp(), o = osc(); return mk(0.4, t => env(t, 0.01, 0.11) * (f(nz(), 2600 * Math.exp(-t * 7) + 200) * 2.2 + o(210 * Math.exp(-t * 8) + 60) * 0.6)); },
  ice: () => { const a = osc(), b = osc(), c = osc(); return mk(0.32, t => env(t, 0.001, 0.08) * (a(2637) + b(3520 + 200 * Math.sin(t * 90)) * 0.6 + c(5274) * 0.4 * Math.exp(-t * 20) + nz() * 0.3 * Math.exp(-t * 80))); },
  zap: () => { const o = osc(), f = lp(); return mk(0.26, t => env(t, 0.001, 0.07) * (o(180 + 900 * rnd(), 'saw') * 0.7 + (nz() * (Math.sin(t * 420) > 0 ? 1 : 0.2)) * 0.7)); },
  laser: () => { const o = osc(), o2 = osc(); return mk(0.14, t => env(t, 0.001, 0.04) * (o(2300 * Math.exp(-t * 9), 'saw') * 0.5 + o2(1160 * Math.exp(-t * 9), 'sq') * 0.4)); },
  magic: () => { const a = osc(), b = osc(), c = osc(); return mk(0.6, t => env(t, 0.03, 0.18) * (a(523 + t * 500) + b(784 + t * 700) * 0.7 + c(1046 + t * 1100) * 0.5)); },
  boom: () => { const o = osc(), f = lp(), g = lp(); return mk(0.8, t => env(t, 0.002, 0.18) * (o(120 * Math.exp(-t * 9) + 34) * 1.3 + f(nz(), 1500 * Math.exp(-t * 6) + 120) * 1.9) + Math.exp(-t * 60) * nz() * 0.6); },
  boom_big: () => { const o = osc(), f = lp(); return mk(1.7, t => env(t, 0.003, 0.42) * (o(85 * Math.exp(-t * 4) + 26) * 1.5 + f(nz(), 1100 * Math.exp(-t * 3) + 90) * 2.2)); },
  bounce: () => { const o = osc(); return mk(0.09, t => env(t, 0.001, 0.022) * o(620 * Math.exp(-t * 12) + 240)); },
  splash: () => { const f = lp(), g = lp(); return mk(0.5, t => env(t, 0.01, 0.13) * (f(nz(), 3200 * Math.exp(-t * 5) + 300) - g(nz(), 300)) * 2); },
  break: () => { const f = lp(); return mk(0.4, t => (nz() * (rnd() < 0.18 + 0.5 * Math.exp(-t * 20) ? 1 : 0.12)) * env(t, 0.001, 0.09) + f(nz(), 500) * env(t, 0.001, 0.07) * 2); },
  hit: () => { const o = osc(); return mk(0.07, t => env(t, 0.0005, 0.016) * (o(1900 * Math.exp(-t * 25) + 700, 'tri') + nz() * 0.4)); },
  crit: () => { const o = osc(), b = osc(); return mk(0.2, t => env(t, 0.0005, 0.05) * (o(2093, 'tri') + b(3136, 'tri') * 0.8 + nz() * 0.4 * Math.exp(-t * 90))); },
  kill: () => { const o = osc(), b = osc(); return mk(0.24, t => env(t, 0.001, 0.07) * (o(t < 0.06 ? 659 : 988, 'tri') + b(t < 0.06 ? 1318 : 1976) * 0.4)); },
  die: () => { const o = osc(), f = lp(); return mk(0.45, t => env(t, 0.002, 0.12) * (o(480 * Math.exp(-t * 7) + 50, 'saw') * 0.5 + f(nz(), 1200) * 1.5 * (rnd() < 0.7 ? 1 : 0.3))); },
  hurt: () => { const o = osc(), f = lp(); return mk(0.3, t => env(t, 0.002, 0.08) * (o(240 * Math.exp(-t * 7) + 70, 'sq') * 0.5 + f(nz(), 900) * 1.8)); },
  down: () => { const o = osc(), b = osc(); return mk(1.3, t => env(t, 0.01, 0.45) * (o(440 * Math.exp(-t * 1.6), 'tri') + b(330 * Math.exp(-t * 1.7), 'saw') * 0.35)); },
  jump: () => { const o = osc(), f = lp(); return mk(0.16, t => env(t, 0.004, 0.045) * (o(260 + t * 1700) * 0.7 + f(nz(), 1500) * 0.7)); },
  land: () => { const f = lp(), o = osc(); return mk(0.2, t => env(t, 0.001, 0.04) * (f(nz(), 700) * 2 + o(90) * 0.8)); },
  step: () => { const f = lp(); return mk(0.07, t => env(t, 0.001, 0.015) * f(nz(), 1300) * 2); },
  dash: () => { const f = lp(), g = lp(); return mk(0.3, (t, u) => Math.sin(u * Math.PI) * (f(nz(), 900 + 3500 * u) - g(nz(), 500)) * 2); },
  blink: () => { const o = osc(), b = osc(); return mk(0.3, t => env(t, 0.004, 0.08) * (o(300 + 3000 * t * 2) + b(1800 - 3000 * t) * 0.5)); },
  pad: () => { const o = osc(), f = lp(); return mk(0.6, t => env(t, 0.01, 0.17) * (o(180 + 1300 * t, 'tri') + f(nz(), 2500) * 0.9)); },
  coin: () => { const o = osc(), b = osc(); return mk(0.2, t => env(t, 0.001, 0.055) * (o(t < 0.045 ? 1568 : 2349, 'tri') + b(t < 0.045 ? 3136 : 4698) * 0.25)); },
  pickup: () => { const o = osc(), b = osc(); return mk(0.3, t => env(t % 0.075, 0.002, 0.06) * (o([523, 784, 1046, 1046][Math.min(3, Math.floor(t / 0.075))], 'tri') + b(1046) * 0.12)); },
  pickup_rare: () => { const o = osc(), b = osc(); const n = [523, 659, 784, 1046, 1318, 1568]; return mk(0.95, t => { const i = Math.min(5, Math.floor(t / 0.075)); const e = i < 5 ? env(t % 0.075, 0.002, 0.08) : env(t - 0.375, 0.002, 0.2); return e * (o(n[i], 'tri') + b(n[i] * 1.5) * 0.4); }); },
  buy: () => { const o = osc(), b = osc(); return mk(0.45, t => (t < 0.09 ? env(t, 0.001, 0.03) * nz() * 0.6 : 0) + (t > 0.08 ? env(t - 0.08, 0.001, 0.12) * (o(1318, 'tri') + b(1976) * 0.6) : 0)); },
  deny: () => { const o = osc(); return mk(0.26, t => env(t % 0.12, 0.002, 0.05) * o(t < 0.12 ? 196 : 155, 'sq')); },
  drink: () => { const o = osc(); return mk(0.6, t => env(t % 0.15, 0.01, 0.045) * o(260 + 240 * ((t % 0.15) / 0.15) + t * 200)); },
  chest: () => { const o = osc(), f = lp(), b = osc(); return mk(0.9, t => env(t, 0.002, 0.05) * f(nz(), 900) * 2 + (t > 0.12 ? env(t - 0.12, 0.01, 0.25) * (o([523, 659, 784, 1046][Math.min(3, Math.floor((t - 0.12) / 0.07))], 'tri') * 0.7 + b(2093) * 0.15) : 0)); },
  gacha: () => { const o = osc(), f = lp(); return mk(1.0, t => env(t % (0.05 + t * 0.09), 0.001, 0.02) * (o(500 + 500 * rnd(), 'tri') * 0.5 + nz() * 0.5)); },
  fizzle: () => { const f = lp(); return mk(0.13, t => env(t, 0.001, 0.03) * f(nz(), 1600)); },
  ecast: () => { const o = osc(), b = osc(); return mk(0.24, t => env(t, 0.004, 0.06) * (o(520 * Math.exp(-t * 7) + 90, 'saw') * 0.6 + b(260 * Math.exp(-t * 7) + 60, 'sq') * 0.35)); },
  wind: () => { const o = osc(); return mk(0.3, (t, u) => u * (1 - u) * 4 * o(420 + 800 * u, 'tri')); },
  ring: () => { const o = osc(), f = lp(); return mk(0.8, t => env(t, 0.01, 0.22) * (o(70 + 40 * Math.sin(t * 30), 'saw') * 0.8 + f(nz(), 700) * 1.6)); },
  roar: () => { const o = osc(), b = osc(), f = lp(), g = lp(); return mk(1.9, (t, u) => Math.sin(Math.min(1, u * 3) * Math.PI / 2) * Math.pow(1 - u, 0.8) * g((o(78 + 26 * Math.sin(t * 5) - 24 * u, 'saw') + b(117 + 30 * Math.sin(t * 7), 'sq') * 0.6) * (0.7 + 0.3 * Math.sin(t * 160)) + f(nz(), 800) * 1.4, 1500)); },
  horn: () => { const a = osc(), b = osc(), c = osc(); return mk(1.3, (t, u) => Math.min(1, t * 20) * Math.min(1, (1 - u) * 8) * (a(233, 'saw') + b(277, 'saw') + c(349, 'sq') * 0.5)); },
  victory: () => { const o = osc(), b = osc(), c = osc(); const n = [523, 523, 523, 698, 880, 1046]; const at = [0, 0.12, 0.24, 0.36, 0.6, 0.84]; return mk(2.4, t => { let i = 0; while (i < 5 && t >= at[i + 1]) i++; const e = env(t - at[i], 0.004, i === 5 ? 0.6 : 0.2); return e * (o(n[i], 'saw') * 0.4 + b(n[i] * 0.5, 'sq') * 0.3 + c(n[i] * 1.5, 'tri') * 0.4); }); },
  ui: () => { const o = osc(); return mk(0.06, t => env(t, 0.001, 0.014) * o(1100, 'tri')); },
  train: () => { const f = lp(), g = lp(), o = osc(), p = osc(); return mk(4.6, (t, u) => { const e = Math.min(1, t * 3) * Math.min(1, (1 - u) * 3.5), v = 1 - 0.55 * Math.max(0, (u - 0.6) / 0.4), c = (t * 2.7 * v) % 1, k = Math.exp(-c * 26) + 0.8 * Math.exp(-Math.max(0, c - 0.16) * 30) * (c > 0.16 ? 1 : 0); return e * (f(nz(), 420) * 1.5 + g(nz(), 1700) * k * 1.6 + o(88 + 150 * Math.min(1, t * 0.8) * v, 'tri') * 0.10 + p(47) * 0.25); }); },
  doors: () => { const f = lp(), g = lp(), o = osc(); return mk(0.6, t => { const n = nz(); return (n - f(n, 1800)) * 0.5 * Math.min(1, t * 30) * Math.exp(-t * 6) + g(nz(), 500) * 2.4 * env(Math.max(0, t - 0.34), 0.001, 0.05) * (t > 0.34 ? 1 : 0) + o(95) * (t > 0.34 ? env(t - 0.34, 0.001, 0.05) : 0); }); },
  chime: () => { const a = osc(), b = osc(), c = osc(), d = osc(); return mk(1.6, t => env(t, 0.004, 0.35) * (a(880) + b(1760) * 0.3) * (t < 0.42 ? 1 : 0.35) + (t > 0.42 ? env(t - 0.42, 0.004, 0.5) * (c(698.5) + d(1397) * 0.3) : 0)); },
  slot: () => { const o = osc(), f = lp(); return mk(0.1, t => env(t, 0.001, 0.02) * (o(660, 'tri') + f(nz(), 2200))); },
  thunder: () => { const f = lp(), g = lp(), o = osc(); return mk(2.6, t => env(t, 0.002, 0.05) * nz() * 1.1 + f(nz(), 900 * Math.exp(-t * 2.4) + 90) * 2.4 * env(t, 0.004, 0.55) * (0.65 + 0.35 * Math.sin(t * 23 + Math.sin(t * 7) * 3)) + g(nz(), 130) * 3.0 * env(Math.max(0, t - 0.25), 0.1, 0.7) + o(46) * 0.4 * env(t, 0.02, 0.5)); },
};
for (const k in S) wav(k, S[k]());

// ------------------------------------------------------------------ places: quiet loops at half the rate, seamless because everything wraps around
{ const R = SR / 2, room = s => new Float64Array(Math.round(s * R));
  const low = (b, fc, n = 1) => { const k = 1 - Math.exp(-TAU * fc / R); while (n--) { let y = 0; for (let q = 0; q < 2; q++) for (let i = 0; i < b.length; i++) { y += k * (b[i] - y); if (q) b[i] = y; } } return b; };
  const hiss = (s, fc, n) => { const b = room(s); for (let i = 0; i < b.length; i++) b[i] = nz(); low(b, fc, n); let e = 0; for (const v of b) e += v * v; e = Math.sqrt(e / b.length); return b.map(v => v / e); };
  const mix = (b, f) => { for (let i = 0; i < b.length; i++) b[i] = f(b[i], i / R, i / b.length, i); return b; };
  const put = (b, at, dur, f) => { const s = Math.round(at * R), n = Math.round(dur * R); for (let i = 0; i < n; i++) b[(s + i) % b.length] += f(i / R, i / n); };
  const chirp = (b, at, dur, f0, f1, v, trill = 0) => { let p = 0; put(b, at, dur, (t, u) => { p += (f0 + (f1 - f0) * u + trill * Math.sin(t * 190)) / R; return Math.sin(p * TAU) * Math.sin(u * Math.PI) * v; }); };
  { const a = hiss(11, 420, 2), c = hiss(11, 1500, 1); wav('amb_wind', mix(a, (v, t, u, i) => v * (0.55 + 0.3 * Math.sin(u * TAU) + 0.15 * Math.sin(u * TAU * 3 + 1)) + c[i] * 0.16 * Math.pow(0.5 + 0.5 * Math.sin(u * TAU * 2 + 2), 2)), R); }
  { const b = mix(hiss(12, 700, 1), v => v * 0.012); for (const [at, f, n] of [[0.6, 3100, 4], [2.9, 2300, 2], [4.4, 3600, 5], [6.8, 2600, 3], [8.1, 3250, 4], [10.2, 2150, 2]]) for (let k = 0; k < n; k++) chirp(b, at + k * (0.13 + rnd() * 0.05), 0.07 + rnd() * 0.06, f * (0.95 + rnd() * 0.2), f * (0.8 + rnd() * 0.5), 0.25 + rnd() * 0.5, n > 3 ? 260 : 0); wav('amb_birds', b, R); }
  { const b = mix(hiss(9, 500, 1), v => v * 0.02); for (let k = 0; k < 15; k++) for (let j = 0; j < 3; j++) chirp(b, k * 0.6 + j * 0.055, 0.045, 4150, 4100, 0.4); for (let k = 0; k < 6; k++) for (let j = 0; j < 7; j++) chirp(b, 0.35 + k * 1.5 + j * 0.032, 0.026, 3300, 3350, 0.2); wav('amb_night', b, R); }
  { const b = mix(hiss(10, 160, 2), (v, t, u) => v * (0.2 + 0.05 * Math.sin(u * TAU * 2)) + 0.05 * Math.sin(TAU * 100 * t) + 0.03 * Math.sin(TAU * 150 * t)), c = hiss(10, 650, 1); mix(b, (v, t, u, i) => v + c[i] * 0.16 * (Math.exp(-Math.pow((u - 0.28) * 9, 2)) + 0.7 * Math.exp(-Math.pow((u - 0.74) * 11, 2)))); wav('amb_city', b, R); }
  { const b = mix(hiss(8, 200, 2), (v, t, u) => v * (0.16 + 0.05 * Math.sin(u * TAU)) + 0.06 * Math.sin(TAU * 62 * t) * (1 + Math.sin(u * TAU * 4))); for (let k = 0; k < 26; k++) { const f = 160 + rnd() * 380; chirp(b, rnd() * 8, 0.06 + rnd() * 0.1, f, f * (1.6 + rnd()), 0.15 + rnd() * 0.35); } wav('amb_tox', b, R); }
  { const a = hiss(6, 3200, 1), c = hiss(6, 500, 1); mix(a, (v, t, u, i) => (v - c[i] * 0.4) * 0.16); for (let k = 0; k < 130; k++) { const f = 900 + rnd() * 1800; chirp(a, rnd() * 6, 0.012 + rnd() * 0.02, f * 1.5, f, 0.1 + rnd() * 0.3); } wav('amb_rain', a, R); }
}
// newer sounds go last: the noise comes from one long sequence, and anything put before the others would change them all
wav('swing', (() => { const f = lp(), g = lp(); return mk(0.24, (t, u) => Math.pow(Math.sin(u * Math.PI), 1.6) * (f(nz(), 700 + 5200 * u * u) - g(nz(), 420 + 700 * u)) * 2.2); })());
wav('thwack', (() => { const o = osc(), f = lp(), h = lp(); return mk(0.24, t => env(t, 0.001, 0.045) * (o(210 * Math.exp(-t * 22) + 62) * 1.3 + f(nz(), 1500 * Math.exp(-t * 22) + 260) * 2.2) + env(t, 0.0005, 0.007) * (nz() - h(nz(), 1500)) * 0.7); })());
wav('clang', (() => { const a = osc(), b = osc(), c = osc(), d = osc(); return mk(0.8, t => env(t, 0.0008, 0.19) * (a(1187) + b(1879) * 0.75 * Math.exp(-t * 3) + c(2963) * 0.5 * Math.exp(-t * 7) + d(4211) * 0.35 * Math.exp(-t * 12)) + env(t, 0.0005, 0.01) * nz()); })());
console.log(fs.readdirSync(OUT).filter(f => f.endsWith('.wav')).length, 'files', (fs.readdirSync(OUT).reduce((a, f) => a + fs.statSync(path.join(OUT, f)).size, 0) / 1e6).toFixed(1) + ' MB');
