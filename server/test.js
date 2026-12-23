// Room server tests: node server/test.js
const fs = require('fs'), path = require('path'), http = require('http'), zlib = require('zlib');
const web = fs.mkdtempSync(path.join(require('os').tmpdir(), 'pawa-web-')), page = '<p>PAWA</p>'.repeat(4000);
fs.writeFileSync(path.join(web, 'index.html'), page); process.env.PAWA_WEB = web; process.on('exit', () => fs.rmSync(web, { recursive: true, force: true }));
const STATS = path.join(require('os').tmpdir(), `pawa-stats-${process.pid}.json`); process.env.PAWA_STATS = STATS;
fs.writeFileSync(STATS, '{"days":{"2026-01-02":{"open":7}}}');
const { server, days, saveStats } = require('./server.js'); const assert = require('assert');
const wait = ms => new Promise(r => setTimeout(r, ms));
server.listen(0, async () => {
  const url = `ws://localhost:${server.address().port}/ws`;
  const mk = (room, name) => new Promise(res => { const w = new WebSocket(url); w.binaryType = 'arraybuffer'; w.log = []; w.bin = []; w.onmessage = e => { if (typeof e.data === 'string') { const m = JSON.parse(e.data); w.log.push(m); if (m.t === 'welcome') { w.id = m.id; w.room = m.room; res(w); } if (m.t === 'error') res(w); } else w.bin.push(new Uint8Array(e.data)); }; w.onopen = () => w.send(JSON.stringify({ t: 'join', room, name, color: 3 })); });
  const a = await mk('', 'Ann<script>'), b = await mk(a.room, 'Bo'), c = await mk(a.room.toLowerCase(), 'Cy');
  assert.equal(a.room.length, 4); assert.deepEqual([a.id, b.id, c.id], [1, 2, 3]);
  await wait(50); assert.equal(b.log[0].peers[0].name, 'Annscript', 'names are sanitised'); assert.equal(a.log.filter(m => m.t === 'in').length, 2);
  b.send(new Uint8Array([0, 9, 9])); b.send(new Uint8Array([1, 7])); const big = new Uint8Array(200000).fill(5); big[0] = 3; a.send(big);
  await wait(120);
  assert.deepEqual([...a.bin[0]], [2, 9, 9], 'broadcast carries sender'); assert.deepEqual([...a.bin[1]], [2, 7], 'direct'); assert.equal(c.bin.length, 2); assert.equal(c.bin.find(x => x.length > 9).length, 200000); assert.equal(b.bin.length, 0, 'no leaks to others');
  const bad = await mk('ZZZZ', 'x'); assert.match(bad.log[0].msg, /does not exist/);
  const iv = setInterval(() => b.send(new Uint8Array([0, 1])), 100); await wait(5000); clearInterval(iv);
  assert.equal(b.log.filter(m => m.t === 'host').pop()?.id, 2, 'stalled host is replaced');
  b.close(); await wait(80); assert.ok(a.log.some(m => m.t === 'out' && m.id === 2)); assert.notEqual(a.log.filter(m => m.t === 'host').pop().id, 2, 'leaving host is replaced');
  const raw = (hello, open = 'welcome') => new Promise(res => { const w = new WebSocket(url); w.log = []; w.onmessage = e => { const m = JSON.parse(e.data); w.log.push(m); if (m.t === 'welcome' || m.t === 'error') res(w); }; w.onopen = () => w.send(JSON.stringify({ t: 'join', name: 'R', color: 1, ...hello })); });
  const r1 = await raw({ room: '', key: 'k1' }), code = r1.log[0].room, r2 = await raw({ room: code, key: 'k2' }), r3 = await raw({ room: code, key: 'k1', back: true });
  await wait(50); assert.equal(r3.log[0].room, code); assert.equal(r3.log[0].id, 1, 'coming back replaces the dead line'); assert.equal(r3.log[0].host, 2); assert.ok(r2.log.some(m => m.t === 'out' && m.id === 1));
  r2.close(); r3.close(); await wait(80); const lone = await raw({ room: code, key: 'k2' }); assert.match(lone.log[0].msg, /does not exist/);
  const r4 = await raw({ room: code, key: 'k2', back: true }), r5 = await raw({ room: code, key: 'k1', back: true }); assert.deepEqual([r4.log[0].room, r4.log[0].host, r5.log[0].host, r5.log[0].id], [code, 1, 1, 2], 'a room everyone dropped out of opens again for them');
  const r6 = await raw({ room: code, key: 'k2', back: true }); assert.equal(r6.log[0].room, code);
  const esc = await fetch(`http://localhost:${server.address().port}/..%2f..%2fserver%2fserver.js`); assert.ok(esc.status >= 400, 'no path traversal');
  const get = enc => new Promise(res => http.get({ port: server.address().port, headers: { 'accept-encoding': enc } }, r => { const d = []; r.on('data', x => d.push(x)).on('end', () => res([r.headers, Buffer.concat(d)])); }));
  for (const [enc, name, open] of [['gzip, deflate, br', 'br', zlib.brotliDecompressSync], ['gzip', 'gzip', zlib.gunzipSync], ['identity', undefined, x => x]]) {
    const [h, body] = await get(enc); assert.equal(h['content-encoding'], name, 'best encoding the browser takes'); assert.equal(open(body).toString(), page);
    if (name) assert.equal(+h['x-full-length'], page.length, 'the loading bar knows the real size');
  }
  const health = await (await fetch(`http://localhost:${server.address().port}/health`)).json(); assert.ok(health.ok); assert.match(health.version, /^\d+\.\d+\.\d+$/, 'reports its version');
  const say = (m, h = {}) => fetch(`http://localhost:${server.address().port}/count`, { method: 'POST', body: typeof m === 'string' ? m : JSON.stringify(m), headers: h }).then(r => r.status);
  const good = [{ e: 'open' }, { e: 'fail' }, { e: 'title', ms: 32000 }, { e: 'title', ms: 9e9 }, { e: 'play', m: 'solo', back: 'new' }, { e: 'play', m: 'host' }, { e: 'beat', m: 'solo' }, { e: 'beat', m: 'coop' }, { e: 'down', l: 3 }, { e: 'boss', b: 'hermit', t: 12, mods: 9 }, { e: 'boss', b: 'hermit', t: 20, mods: 15 }];
  for (const m of good) assert.equal(await say(m), 204, JSON.stringify(m));
  for (const m of ['', '[]', 'null', '{', { e: 'x' }, { e: 'play', m: 'constructor' }, { e: 'beat' }, { e: 'down', l: '__proto__' }, { e: 'down', l: 1.5 }, { e: 'boss', b: '__proto__' }, { e: 'open', pad: 'x'.repeat(400) }]) assert.equal(await say(m), 400, JSON.stringify(m));
  assert.equal(await say({ e: 'boss', b: 'constructor', t: 'x', mods: null }), 204); const today = days[new Date().toISOString().slice(0, 10)];
  assert.deepEqual(today, { open: 1, fail: 1, title: 2, load: [0, 0, 0, 0, 1, 0, 0, 1], play: { solo: 1, host: 1 }, players: 1, back: { new: 1 }, min: { solo: 1, coop: 1 }, peak: 2, down: { 3: 1 }, boss: { hermit: { n: 2, min: 32, mods: 24 }, constructor: { n: 1, min: 0, mods: 0 } } }, 'counts add up');
  let last = 0; for (let i = 0; i < 60; i++) last = await say({ e: 'open' }); assert.equal(last, 429, 'floods are cut off'); assert.equal(await say({ e: 'open' }, { 'x-forwarded-for': '1.2.3.4, 5.6.7.8' }), 204, 'others are not');
  saveStats(); const kept = JSON.parse(fs.readFileSync(STATS, 'utf8')); assert.equal(kept.days['2026-01-02'].open, 7, 'older days stay'); assert.deepEqual(kept.days, JSON.parse(JSON.stringify(days))); assert.ok(!/5\.6\.7|127\.0|::1/.test(JSON.stringify(kept)), 'no addresses in the file'); fs.rmSync(STATS);
  console.log('server tests passed'); process.exit(0);
});
