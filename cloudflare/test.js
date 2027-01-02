// node test.js [host]   checks a running deployment (default: wrangler dev)
const assert = require('assert'); const HOST = process.argv[2] || 'localhost:8787', S = /^(localhost|127\.)/.test(HOST) ? '' : 's';
setTimeout(() => { console.error("timed out"); process.exit(1); }, 60000);
const wait = ms => new Promise(r => setTimeout(r, ms));
const until = async f => { for (let i = 0; i < 500 && !f(); i++) await wait(50); };
(async () => {
  const url = `ws${S}://${HOST}/ws`;
  const mk = (room, name, opts = {}) => new Promise(res => { const w = new WebSocket(url + '?room=' + room); w.binaryType = 'arraybuffer'; w.log = []; w.bin = []; w.onclose = e => { if (!w.id && w.log[0]?.t !== 'error') { console.error("closed early", e.code); process.exit(1); } }; w.onerror = () => { console.error("no connection to " + url); process.exit(1); }; w.onmessage = e => { if (typeof e.data === 'string') { const m = JSON.parse(e.data); w.log.push(m); if (m.t === 'welcome') { w.id = m.id; w.room = m.room; res(w); } if (m.t === 'error') res(w); } else w.bin.push(new Uint8Array(e.data)); }; w.onopen = () => w.send(JSON.stringify({ t: 'join', room, name, color: 3, ...opts })); });
  const a = await mk('', 'Ann<script>'), b = await mk(a.room, 'Bo'), c = await mk(a.room.toLowerCase(), 'Cy');
  assert.equal(a.room.length, 4); assert.deepEqual([a.id, b.id, c.id], [1, 2, 3]);
  await until(() => a.log.filter(m => m.t === 'in').length === 2); assert.equal(b.log[0].peers[0].name, 'Annscript', 'names are sanitised'); assert.equal(a.log.filter(m => m.t === 'in').length, 2);
  b.send(new Uint8Array([0, 9, 9])); b.send(new Uint8Array([1, 7])); const big = new Uint8Array(200000).fill(5); big[0] = 3; a.send(big);
  await until(() => a.bin.length === 2 && c.bin.length === 2);
  assert.deepEqual([...a.bin[0]], [2, 9, 9], 'broadcast carries sender'); assert.deepEqual([...a.bin[1]], [2, 7], 'direct'); assert.equal(c.bin.length, 2); assert.equal(c.bin.find(x => x.length > 9).length, 200000); assert.equal(b.bin.length, 0, 'no leaks to others');
  if (!S) {      // the lift. Not on a live server, which may still be the version before
    b.send(JSON.stringify({ t: 'info', bosses: [], asc: 10 })); await wait(300); const d = await mk(a.room, 'Di'); assert.equal(d.log[0].asc, 0, 'only the host takes the lift'); d.close(); a.send(JSON.stringify({ t: 'info', bosses: [], asc: 10, wave: 26, world: 'fedcba9876543210' })); await wait(300);
    const e = await mk(a.room, 'Ed'); assert.equal(e.log[0].asc, 10, 'whoever comes later is told'); assert.equal(e.log[0].world, 'fedcba9876543210', 'also which world it is now'); e.close(); await until(() => a.log.filter(m => m.t === 'out').length === 2);
    assert.equal(a.log[0].test, false);
    const opts = { name: 'Lab', test: true, asc: 10, world: 'x0000002a00112233', pass: 'pw' };
    const host = await mk('', 'Host', { testRooms: true, new: opts }), room = host.room;
    assert.deepEqual([host.log[0].test, host.log[0].asc, host.log[0].locked], [true, 0, true]);
    const legacy = await mk(room, 'Old', { pass: opts.pass }); assert.match(legacy.log[0].msg, /another version/); legacy.close();
    const friend = await mk(room, 'Guest', { testRooms: true, pass: opts.pass });
    assert.deepEqual([friend.log[0].test, friend.log[0].world], [true, opts.world]);
    host.close(); await until(() => friend.log.some(m => m.t === 'host' && m.id === friend.id));
    friend.send(JSON.stringify({ t: 'info', test: false, asc: 10 })); await wait(300);
    const later = await mk(room, 'Back', { testRooms: true, pass: opts.pass, back: true, new: opts });
    assert.deepEqual([later.log[0].host, later.log[0].test, later.log[0].asc], [friend.id, true, 0]);
    friend.close(); later.close();
  }
  const bad = await mk('ZZZZ', 'x'); assert.match(bad.log[0].msg, /does not exist/);
  const iv = setInterval(() => b.send(new Uint8Array([0, 1])), 100); await wait(5000); await until(() => b.log.some(m => m.t === 'host')); clearInterval(iv);
  assert.equal(b.log.filter(m => m.t === 'host').pop()?.id, 2, 'stalled host is replaced');
  b.close(); await until(() => a.log.filter(m => m.t === 'host').pop()?.id !== 2); assert.ok(a.log.some(m => m.t === 'out' && m.id === 2)); assert.notEqual(a.log.filter(m => m.t === 'host').pop().id, 2, 'leaving host is replaced');
  console.log(`room tests passed on ${HOST}`); process.exit(0);
})();
