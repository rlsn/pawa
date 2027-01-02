// node tools/test_tunes.js: the page's own music decoder (web-extra/tunes.js) must give back what was composed. Needs the imported music, see build.sh.
'use strict';
const fs = require('fs'), path = require('path'), assert = require('assert'), { decode } = require('../web-extra/tunes.js');
const AUDIO = path.join(__dirname, '../game/audio'), DONE = path.join(__dirname, '../game/.godot/imported');
for (const name of ['mus_plains', 'mus_title', 'mus_terrace', 'mus_lady', 'amb_wind']) {      // stereo, mono, and a slow one
  const f = fs.readdirSync(DONE).find(x => x.startsWith(name + '.wav-') && x.endsWith('.sample')), b = fs.readFileSync(path.join(DONE, f)), at = b.indexOf('qoaf'), w = fs.readFileSync(path.join(AUDIO, name + '.wav'));
  assert(at > 0, name + ' is not kept as QOA'); const [rate, out] = decode(b.subarray(at)), n = w.readUInt16LE(22), d = w.indexOf('data') + 8;
  assert.strictEqual(rate, w.readUInt32LE(24)); assert.strictEqual(out.length, n); let sum = 0, off = 0;
  for (let i = 0; i < out[0].length; i++) for (let c = 0; c < n; c++) { const x = w.readInt16LE(d + (i * n + c) * 2) / 32768; sum += x * x; off += (x - out[c][i]) ** 2; }
  const db = 10 * Math.log10(sum / off); console.log(`${name}: ${n} x ${(out[0].length / rate).toFixed(1)} s, ${db.toFixed(0)} dB above the difference`); assert(db > 25, name + ' does not sound like what went in');
}
assert.throws(() => decode(new Uint8Array(64)));
