// Shared by make_audio.js (sounds) and make_music.js: writing files, oscillators, filters.
const fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, '..', 'audio'); fs.mkdirSync(OUT, { recursive: true });
const SR = 22050, TAU = Math.PI * 2;
let seed = 7; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; }, nz = () => rnd() * 2 - 1;
function wav(name, buf, loop, gain) {      // loop: true, or a sample rate for something slow and dull that can do with less
  const sr = loop > 1 ? loop : SR;
  let pk = 0; for (const v of buf) pk = Math.max(pk, Math.abs(v)); const g = gain || (pk > 0 ? 0.89 / pk : 1);
  const d = Buffer.alloc(buf.length * 2); buf.forEach((v, i) => d.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(v * g * 32767))), i * 2));
  const h = Buffer.alloc(44); h.write('RIFF', 0); h.writeUInt32LE(36 + d.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22); h.writeUInt32LE(sr, 24); h.writeUInt32LE(sr * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(d.length, 40);
  fs.writeFileSync(path.join(OUT, name + '.wav'), Buffer.concat([h, d]));
}
const mk = (s, f) => { const n = Math.floor(s * SR), b = new Float64Array(n); let ph = 0; for (let i = 0; i < n; i++) { const t = i / SR; b[i] = f(t, t / s, i); } return b; };
const osc = () => { let p = 0; return (f, w = 'sin') => { p += f / SR; const x = p % 1; return w === 'sin' ? Math.sin(p * TAU) : w === 'sq' ? (x < 0.5 ? 1 : -1) : w === 'saw' ? 2 * x - 1 : Math.abs(4 * x - 2) - 1; }; };
const lp = () => { let y = 0; return (x, fc) => (y += (1 - Math.exp(-TAU * fc / SR)) * (x - y)); };
const env = (t, a, d) => (t < a ? t / a : Math.exp(-(t - a) / d));
module.exports = { fs, path, OUT, SR, TAU, rnd, nz, wav, mk, osc, lp, env };
