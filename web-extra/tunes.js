// Decodes long pieces of music next to the game instead of in the middle of it, see _at_hand() in game/core/sfx.gd and pawaTunes in game/web/shell.html.
// Gets [id, a QOA file (qoaformat.org), which is what the engine keeps imported sounds as], answers [id, samples a second, a Float32Array for each channel].
'use strict';
const TAB = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15].map(s => [0.75, 2.5, 4.5, 7].flatMap(k => { const x = Math.floor(Math.round((s + 1) ** 2.75) * k + 0.5); return [x, -x]; }));

function decode(buf) {
  const d = new DataView(buf.buffer ?? buf, buf.byteOffset ?? 0, buf.byteLength), total = d.getUint32(4); if (d.getUint32(0) !== 0x716f6166 || !total) throw new Error('not a QOA file');
  const n = d.getUint8(8), rate = d.getUint32(8) & 0xffffff, out = Array.from({ length: n }, () => new Float32Array(total)), h = new Int32Array(4), w = new Int32Array(4), lms = Array.from({ length: n }, () => new Int32Array(8));
  for (let p = 8, at = 0; at < total;) {
    const len = d.getUint16(p + 4); if (!len || d.getUint8(p) !== n) throw new Error('a broken QOA file'); p += 8;
    for (const l of lms) { for (let i = 0; i < 8; i++) l[i] = d.getInt16(p + i * 2); p += 16; }
    for (let from = 0; from < len; from += 20) for (let c = 0; c < n; c++) {
      const hi = d.getUint32(p), lo = d.getUint32(p + 4), tab = TAB[hi >>> 28], l = lms[c], o = out[c], end = Math.min(from + 20, len); p += 8; h.set(l.subarray(0, 4)); w.set(l.subarray(4));
      for (let i = from, k = 0; i < end; i++, k++) {
        const r = tab[(k < 9 ? hi >>> 25 - 3 * k : k > 9 ? lo >>> 57 - 3 * k : hi << 2 | lo >>> 30) & 7];
        const s = Math.max(-32768, Math.min(32767, (h[0] * w[0] + h[1] * w[1] + h[2] * w[2] + h[3] * w[3] >> 13) + r)), e = r >> 4;
        for (let j = 0; j < 4; j++) w[j] += h[j] < 0 ? -e : e;
        h[0] = h[1]; h[1] = h[2]; h[2] = h[3]; h[3] = s; o[at + i] = s / 32768;
      }
      l.set(h); l.set(w, 4);
    }
    at += len;
  }
  return [rate, out];
}

if (typeof module !== 'undefined') module.exports = { decode };
else onmessage = e => { const [id, data] = e.data; try { const [rate, out] = decode(data); postMessage([id, rate, out], out.map(o => o.buffer)); } catch (x) { postMessage([id, 0, String(x)]); } };
