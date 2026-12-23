// Room server tests: node server/test.js
const { server } = require('./server.js'); const assert = require('assert');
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
  const esc = await fetch(`http://localhost:${server.address().port}/..%2f..%2fserver%2fserver.js`); assert.ok(esc.status >= 400, 'no path traversal');
  const health = await (await fetch(`http://localhost:${server.address().port}/health`)).json(); assert.ok(health.ok); assert.match(health.version, /^\d+\.\d+\.\d+$/, 'reports its version');
  console.log('server tests passed'); process.exit(0);
});
