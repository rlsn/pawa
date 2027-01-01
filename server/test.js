// Room server tests: node server/test.js
const fs = require('fs'), path = require('path'), http = require('http'), zlib = require('zlib');
const web = fs.mkdtempSync(path.join(require('os').tmpdir(), 'pawa-web-')), page = '<p>PAWA</p>'.repeat(4000);
fs.writeFileSync(path.join(web, 'index.html'), page); process.env.PAWA_WEB = web; process.on('exit', () => fs.rmSync(web, { recursive: true, force: true }));
const STATS = path.join(require('os').tmpdir(), `pawa-stats-${process.pid}.json`); process.env.PAWA_STATS = STATS;
const BOARD = path.join(require('os').tmpdir(), `pawa-board-${process.pid}.json`); process.env.PAWA_BOARD = BOARD;
fs.writeFileSync(STATS, '{"days":{"2026-01-02":{"open":7}}}');
const { server, days, saveStats, address, near, ticket, enter, board } = require('./server.js'); const net = require('net'); const assert = require('assert');
const wait = ms => new Promise(r => setTimeout(r, ms));
server.listen(0, 'localhost', async () => {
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
  r4.close(); r5.close(); r6.close(); await wait(80);
  const held = { name: 'Ours', pass: 'pw 9', asc: 6 }, g1 = await raw({ room: '', key: 'g1', new: held }), code9 = g1.log[0].room; g1.close(); await wait(80);
  const g2 = await raw({ room: code9, key: 'g1', back: true, pass: 'pw 9', new: held }); assert.deepEqual([g2.log[0].room, g2.log[0].name, g2.log[0].asc, g2.log[0].locked], [code9, 'Ours', 6, true], 'and is what it was: name, level and lock');
  const g3 = await raw({ room: code9, key: 'g3', back: true, pass: 'no' }); assert.equal(g3.log[0].msg, 'Wrong password', 'coming back is not a way around the lock'); g2.close(); await wait(80);
  // the room list, passwords and the size limit
  const get = async (h = {}) => { const r = await fetch(`http://localhost:${server.address().port}/rooms`, { headers: h }); return { r, l: (await r.json()).rooms }; };
  assert.deepEqual((await get()).l, [], 'rooms from older games are not listed');
  const go = o => new Promise(res => { const w = new WebSocket(url); w.binaryType = 'arraybuffer'; w.log = []; w.onmessage = e => { if (typeof e.data === 'string') { const m = JSON.parse(e.data); w.log.push(m); if (['welcome', 'error', 'locked'].includes(m.t)) { w.m = m; res(w); } } }; w.onopen = () => w.send(JSON.stringify({ t: 'join', ver: '1.0', ...o }).replace('"@"', '['.repeat(3000) + ']'.repeat(3000))); });
  const h1 = await go({ name: 'Ann', new: { name: 'Friday <b>night', pass: '', asc: 3, world: '0123456789abcdef' } }), h2 = await go({ name: 'Bo', new: { name: 'Secret', pass: 'pw 1', asc: 99, world: '<b>' } }); assert.equal(h1.m.world, '0123456789abcdef'); assert.match(h2.m.world, /^[a-z0-9]{16}$/, 'a bad world id is replaced'); assert.equal(h1.m.name, 'Friday bnight'); assert.equal(h1.m.asc, 3); assert.equal(h2.m.asc, 10); assert.equal(h2.m.locked, true);
  h1.send(JSON.stringify({ t: 'info', bosses: ['hoa', 'hermit', 'hoa', '<x>', 5] })); h2.send(JSON.stringify({ t: 'info', bosses: 'x' })); await wait(60);
  const { r: lr, l } = await get({ origin: 'https://x.test' }); assert.equal(lr.headers.get('access-control-allow-origin'), 'https://x.test'); assert.equal(l.length, 2);
  assert.deepEqual(l[0], { code: h1.m.room, name: 'Friday bnight', host: 'Ann', players: 1, max: 6, locked: false, asc: 3, test: false, rnd: false, plus: 0, bosses: ['hoa', 'hermit'], wave: 0, v: '1.0', min: 0 }); assert.ok(l[1].locked && !JSON.stringify(l).includes('pw 1'), 'passwords are never listed');
  // Test rooms are temporary open worlds. Everyone must know this, including a replacement host.
  {
    const opts = { name: 'Lab', test: true, asc: 10, world: 'x0000002a00112233', pass: 'test' };
    const host = await go({ new: opts, testRooms: true }), room = host.m.room;
    assert.deepEqual([host.m.test, host.m.asc, host.m.world], [true, 0, opts.world]);
    assert.match((await go({ room, pass: opts.pass })).m.msg, /another version/, 'old clients cannot save a test world');
    assert.equal((await go({ room, testRooms: true })).m.t, 'locked');
    const friend = await go({ room, name: 'Tester', testRooms: true, pass: opts.pass });
    assert.deepEqual([friend.m.test, friend.m.asc, friend.m.world], [true, 0, opts.world]);
    host.close(); await wait(80);
    friend.send(JSON.stringify({ t: 'info', test: false, asc: 10, wave: 5, bosses: ['hoa'] })); await wait(40);
    const listed = (await get()).l.find(r => r.code === room);
    assert.deepEqual([listed.host, listed.test, listed.asc, listed.rnd, listed.wave, listed.bosses], ['Tester', true, 0, true, 0, ['hoa']]);
    assert.equal((await go({ room, testRooms: true, back: true, pass: opts.pass, new: { test: false } })).m.t, 'error');
    friend.close(); await wait(80);
    const back = await go({ room, back: true, new: opts, testRooms: true, pass: opts.pass });
    assert.deepEqual([back.m.room, back.m.test, back.m.asc, back.m.world], [room, true, 0, opts.world]);
    back.close(); await wait(80);
  }
  assert.equal((await go({ room: h2.m.room })).m.t, 'locked'); assert.equal((await go({ room: h2.m.room, pass: 'nope' })).m.msg, 'Wrong password'); const in2 = await go({ room: h2.m.room, pass: 'pw 1' }); assert.equal(in2.m.t, 'welcome'); assert.equal(in2.m.world, h2.m.world, 'friends learn which world it is'); assert.equal(in2.m.asc, 10);
  in2.send(JSON.stringify({ t: 'info', bosses: ['hoa'], wave: 9 })); await wait(40); assert.deepEqual([(await get()).l[1].bosses, (await get()).l[1].wave], [[], 0], 'only the host says what is down');
  h1.send(JSON.stringify({ t: 'info', bosses: [], asc: 10, wave: 26 })); h2.send(JSON.stringify({ t: 'info', bosses: [], asc: 2, wave: 'x' })); await wait(40); const up = (await get()).l; assert.deepEqual([up[0].asc, up[0].wave, up[0].bosses], [10, 26, []], 'the lift takes a room to Ascension 10'); assert.deepEqual([up[1].asc, up[1].wave], [10, 0], 'and nothing takes it anywhere else');
  in2.send(JSON.stringify({ t: 'info', bosses: [], world: 'fedcba9876543210' })); h1.send(JSON.stringify({ t: 'info', bosses: [], world: 'fedcba9876543210' })); h2.send(JSON.stringify({ t: 'info', bosses: [], world: '<b>' })); await wait(40);
  const n1 = await go({ room: h1.m.room }), n2 = await go({ room: h2.m.room, pass: 'pw 1' }); assert.equal(n1.m.world, 'fedcba9876543210', 'after a run the room goes on in another world'); assert.equal(n2.m.world, h2.m.world, 'only the host says which, and it has to be one'); n1.close(); n2.close(); await wait(60);
  h1.send(JSON.stringify({ t: 'info', bosses: [], world: 'x0000002a00112233p12' })); await wait(40); { const q = (await get()).l[0]; assert.deepEqual([q.plus, q.rnd], [12, true], 'the lift leads to the next world, and its name says how many there were'); }
  assert.match((await go({ room: h1.m.room, ver: '2.0' })).m.msg, /another version/);
  for (let i = 0; i < 5; i++) assert.equal((await go({ room: h1.m.room, name: 'p' + i })).m.t, 'welcome'); assert.equal((await go({ room: h1.m.room })).m.msg, 'That room is full', 'six at most');
  for (let i = 0; i < 8; i++) await go({ room: h2.m.room, pass: 'x' + i }); assert.match((await go({ room: h2.m.room, pass: 'pw 1' })).m.msg, /Too many/, 'guessing is slowed down');
  // what strangers might send. None of it may stop the server, spoil the list or leave rooms behind
  const count = async () => (await (await fetch(`http://localhost:${server.address().port}/health`)).json()).rooms, had = await count();
  assert.equal((await go({ new: { name: 'x', pass: 'y' }, name: 'Wrong before' })).m.t, 'welcome', 'a wrong password elsewhere does not stop you from opening a room');
  const odd = await go({ name: { toString: 1 }, color: { valueOf: 1 }, ver: '@', new: { name: ['x'], pass: { a: 1 }, asc: '9' } }); assert.equal(odd.m.t, 'welcome'); assert.equal(odd.m.name, 'Room'); assert.equal(odd.m.locked, false); assert.equal(odd.m.asc, 0);
  const wide = await go({ name: '\u{1D4D0}'.repeat(20), new: { name: "Biscuit's room" } }); const seen = (await get()).l; assert.equal(seen.at(-1).host, '\u{1D4D0}'.repeat(14), 'names are cut between characters'); assert.equal(seen.at(-1).name, "Biscuit's room"); assert.ok(seen.every(q => typeof q.v === 'string'));
  assert.match((await go({ room: odd.m.room, ver: '2.0' })).m.msg, /another version/, 'also when the host has none');
  const huge = new WebSocket(url); const shut = new Promise(r => huge.onclose = r); huge.onopen = () => huge.send('x'.repeat(20000)); await shut;      // nothing long before joining
  for (let i = 0; i < 12; i++) await new Promise(r => { const q = net.connect(server.address().port, 'localhost', () => { q.write('GET /nope HTTP/1.1\r\nHost: x\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: a\r\n\r\n'); setTimeout(() => { q.resetAndDestroy(); r(); }, i); }); q.on('error', () => {}); });
  await wait(60); assert.equal(await count(), had + 3, 'refused visitors leave no rooms');
  // one address: six rooms, 36 connections
  const from = (ip, o) => new Promise(res => { const w = new WebSocket(url, { headers: { 'x-forwarded-for': ip } }); w.onmessage = e => { w.m = JSON.parse(e.data); res(w); }; w.onerror = () => res(null); w.onopen = () => o ? w.send(JSON.stringify({ t: 'join', ver: '1.0', ...o })) : res(w); });
  const own = []; for (let i = 0; i < 6; i++) { own.push(await from('9.9.9.9', { new: { name: 'r' + i } })); assert.equal(own[i].m.t, 'welcome'); }
  assert.match((await from('9.9.9.9', { new: { name: 'one more' } })).m.msg, /Too many rooms/); assert.equal((await from('9.9.9.8', { new: { name: 'neighbour' } })).m.t, 'welcome', 'others can');
  assert.equal((await from('9.9.9.9', { room: h2.m.room, pass: 'pw 1' })).m.t, 'welcome', 'joining is still fine');
  own[0].close(); await wait(60); assert.equal((await from('9.9.9.9', { new: { name: 'again' } })).m.t, 'welcome', 'closing one makes room');
  const many = []; for (let i = 0; i < 37; i++) many.push(await from('2001:db8:0:1::' + (i + 1).toString(16))); assert.ok(many[35] && !many[36], 'one home, however many addresses'); assert.ok(await from('2001:db8:0:2::1'));
  for (const w of many) w?.close(); await wait(100); assert.ok(!near.has('2001:db8:0:1::/64'), 'forgotten once gone');
  const ad = (remoteAddress, x) => address({ socket: { remoteAddress }, headers: x ? { 'x-forwarded-for': x } : {} }); assert.deepEqual([ad('::1'), ad('::ffff:127.0.0.1', '1.1.1.1, 5.6.7.8'), ad('::ffff:8.8.4.4', '1.1.1.1'), ad('127.0.0.1', '::ffff:7.7.7.7'), ad('2001:db8::5')], ['local', '5.6.7.8', '8.8.4.4', '7.7.7.7', '2001:db8:0:0::/64'], 'only our own proxy is believed');
  const esc = await fetch(`http://localhost:${server.address().port}/..%2f..%2fserver%2fserver.js`); assert.ok(esc.status >= 400, 'no path traversal');
  const getAs = enc => new Promise(res => http.get({ port: server.address().port, headers: { 'accept-encoding': enc } }, r => { const d = []; r.on('data', x => d.push(x)).on('end', () => res([r.headers, Buffer.concat(d)])); }));
  for (const [enc, name, open] of [['gzip, deflate, br', 'br', zlib.brotliDecompressSync], ['gzip', 'gzip', zlib.gunzipSync], ['identity', undefined, x => x]]) {
    const [h, body] = await getAs(enc); assert.equal(h['content-encoding'], name, 'best encoding the browser takes'); assert.equal(open(body).toString(), page);
    if (name) assert.equal(+h['x-full-length'], page.length, 'the loading bar knows the real size');
  }
  const health = await (await fetch(`http://localhost:${server.address().port}/health`)).json(); assert.ok(health.ok); assert.match(health.version, /^\d+\.\d+\.\d+$/, 'reports its version');
  const say = (m, h = {}) => fetch(`http://localhost:${server.address().port}/count`, { method: 'POST', body: typeof m === 'string' ? m : JSON.stringify(m), headers: h }).then(r => r.status);
  const good = [{ e: 'open' }, { e: 'fail' }, { e: 'title', ms: 32000 }, { e: 'title', ms: 9e9 }, { e: 'play', m: 'solo', back: 'new' }, { e: 'play', m: 'host' }, { e: 'beat', m: 'solo' }, { e: 'beat', m: 'coop' }, { e: 'down', l: 3 }, { e: 'boss', b: 'hermit', t: 12, mods: 9 }, { e: 'boss', b: 'hermit', t: 20, mods: 15 },
    { e: 'play', m: 'solo', a: 3 }, { e: 'beat', m: 'solo', a: 3 }, { e: 'down', l: 12, b: 'claude', a: 3 }, { e: 'down', a: 10 }, { e: 'boss', b: 'claude', l: 12, t: 90, mods: 40, a: 3 }, { e: 'boss', b: 'hermit', l: 6, t: 30, mods: 20, a: 0 },
    { e: 'boss', b: 'terms', l: 7, t: 50, mods: 30, a: 1, dps: 1024, s: 61, p: 2 }, { e: 'boss', b: 'terms', l: 7, t: 50, mods: 30, a: 1, dps: 1e300, s: 9e9, p: 99 }, { e: 'boss', b: 'terms', l: 7, t: 50, mods: 30, a: 1, dps: 'x', s: 5, p: 1 }, { e: 'boss', b: 'terms', l: 7, t: 50, mods: 30, a: 1, dps: -5 }];
  for (const m of good) assert.equal(await say(m), 204, JSON.stringify(m));
  for (const m of ['', '[]', 'null', '{', { e: 'x' }, { e: 'play', m: 'constructor' }, { e: 'beat' }, { e: 'down', l: '__proto__' }, { e: 'down', l: 1.5 }, { e: 'boss', b: '__proto__' }, { e: 'down' }, { e: 'down', a: 3 }, { e: 'down', l: 1, b: '__proto__' }, { e: 'down', l: 1, a: 11 }, { e: 'play', m: 'solo', a: '__proto__' }, { e: 'boss', b: 'hermit', l: 61 }, { e: 'open', pad: 'x'.repeat(400) }]) assert.equal(await say(m), 400, JSON.stringify(m));
  assert.equal(await say({ e: 'boss', b: 'constructor', t: 'x', mods: null }), 204); const today = days[new Date().toISOString().slice(0, 10)];
  assert.deepEqual(today, { open: 1, fail: 1, title: 2, load: [0, 0, 0, 0, 1, 0, 0, 1], play: { solo: 2, host: 1 }, players: 1, back: { new: 1 }, min: { solo: 2, coop: 1 }, peak: 3, down: { 3: 1, 12: 1 }, fell: { claude: 1 }, boss: { hermit: { n: 3, min: 62, mods: 44 }, claude: { n: 1, min: 90, mods: 40 }, constructor: { n: 1, min: 0, mods: 0 }, terms: { n: 4, min: 200, mods: 120 } }, fight: { terms: { '7.1': { n: 2, s: 6061, p: 8, dps: { 40: 1, 200: 1 } } } },
    rank: { 12: { n: 1, min: 90, mods: 40 }, 6: { n: 1, min: 30, mods: 20 }, 7: { n: 4, min: 200, mods: 120 } }, asc: { 1: { boss: { terms: 4 } }, 3: { play: 1, min: 1, down: 1, boss: { claude: 1 } }, 10: { down: 1 }, 0: { boss: { hermit: 1 } } } }, 'counts add up');
  let last = 0; for (let i = 0; i < 60; i++) last = await say({ e: 'open' }); assert.equal(last, 429, 'floods are cut off'); assert.equal(await say({ e: 'open' }, { 'x-forwarded-for': '1.2.3.4, 5.6.7.8' }), 204, 'others are not');
  saveStats(); const kept = JSON.parse(fs.readFileSync(STATS, 'utf8')); assert.equal(kept.days['2026-01-02'].open, 7, 'older days stay'); assert.deepEqual(kept.days, JSON.parse(JSON.stringify(days))); assert.ok(!/5\.6\.7|127\.0|::1/.test(JSON.stringify(kept)), 'no addresses in the file'); fs.rmSync(STATS);
  // the leaderboard
  const at = `http://localhost:${server.address().port}/board`, ip = { 'x-forwarded-for': '7.7.7.7' }, post = async (p, m, h = ip) => { const r = await fetch(at + p, { method: 'POST', body: typeof m === 'string' ? m : JSON.stringify(m), headers: h }); return [r.status, await r.json()]; };
  const me = (name, more = {}) => ({ name, color: 3, powers: [{ pot: { name: 'Latent Spark', rar: 0, cap: 5, delay: 0.08, shuffle: false, affix: {} }, slots: ['spark_t', 'fire', ''] }, { pot: {}, slots: [] }], perks: ['crit'], own: { spark: ['home', 'chain'] }, hearts: 2, kills: 99, best: 1234.5, ...more });
  assert.deepEqual(await (await fetch(at)).json(), { top: [] }); const [ok1, t1] = await post('/run', { wave: 1 }); assert.equal(ok1, 200); assert.match(t1.run, /^[0-9a-f]{16}\./);
  for (const w of [0, 27, 1.5, '1', null]) assert.equal((await post('/run', { wave: w }))[0], 400, 'a run begins at wave 1, or where the lift arrives');
  assert.deepEqual(await post('', { run: t1.run, wave: 9, time: 60, players: [me('Fast')] }), [400, { error: 'time' }], 'nobody is faster than the waves');
  assert.deepEqual((await post('', { run: t1.run, wave: 1, time: 5, v: '0.10.0', players: [me('Ann<b>')] }))[1].rank, 1); const now = Date.now(), old = (w, d = 3600e3 * 30) => ticket(w, now - d), T = old(1);
  assert.equal(enter({ run: T, wave: 40, time: 5000, players: [me('Bo'), me('Cy')] }).rank, 1); assert.equal(enter({ run: old(1), wave: 40, time: 4000, players: [me('Di')] }).rank, 1, 'the faster of two'); assert.equal(enter({ run: T, wave: 30, time: 100, players: [me('Bo')] }).rank, 2, 'the same run counts once, with its best'); assert.equal(board().top.length, 3);
  assert.equal(enter({ run: T, wave: 44, time: 6000, players: [me('Bo'), me('Cy')] }).rank, 1); assert.equal(board().top.length, 3);
  const forged = T.slice(0, -1) + (T.endsWith('0') ? '1' : '0'); for (const [m, why] of [[{ run: forged }, 'ticket'], [{ run: T.replace('.1.', '.26.') }, 'ticket'], [{ run: 5 }, 'ticket'], [{ wave: 1e9 }, 'run'], [{ wave: '40' }, 'run'], [{ players: [] }, 'run'], [{ players: [me('Ok'), null] }, 'run'], [{ players: [me('Big', { own: { a: Array(9000).fill('spark') } })] }, 'run'], [{ run: old(26), wave: 25 }, 'run']]) assert.equal(enter({ run: T, wave: 40, time: 1, players: [me('x')], ...m }).error, why, JSON.stringify(m).slice(0, 60));
  for (const m of ['', '[', 'null', '5', 'x'.repeat(90000)]) assert.equal((await post('', m))[0], 400);
  enter({ run: old(1), wave: 50, time: 9, players: [me('<script>', { perks: ['<img>', { a: { b: { c: { d: { e: { f: 1 } } } } } }], color: 1e9, hearts: 'x', best: null, powers: [{ pot: { name: 'x"<y', __proto__x: 1, 'A b': 2 }, slots: ['a~b', 7] }], evil: 1 })] });
  const bad1 = board().top[0].players[0]; assert.deepEqual([bad1.name, bad1.color, bad1.hearts, bad1.best, bad1.evil, bad1.powers[0].pot, bad1.perks[0]], ['script', 11, 0, 0, undefined, { name: 'xy' }, 'img'], 'a build is words and numbers');
  const top = (await (await fetch(at, { headers: { origin: 'https://x.test' } })).json()).top; assert.deepEqual([top.map(e => e.wave), top[1].names, top[1].players], [[50, 44, 40, 1], ['Bo', 'Cy'], undefined], 'the list has no builds in it'); const full = await (await fetch(at + '/' + top[1].id)).json(); assert.deepEqual([full.players[1].powers[0].slots, full.players[0].own], [['spark_t', 'fire', ''], { spark: ['home', 'chain'] }]); assert.equal((await fetch(at + '/nope')).status, 404); assert.ok(!JSON.stringify([top, full]).includes(board().secret));
  for (let i = 0; i < 120; i++) enter({ run: old(1), wave: 100 + i, time: 9, players: [me('n' + i)] }); assert.equal(board().top.length, 100); assert.equal((await (await fetch(at)).json()).top.length, 30); assert.equal(enter({ run: old(1), wave: 3, time: 9, players: [me('late')] }).rank, 0, 'not far enough');
  const file = JSON.parse(fs.readFileSync(BOARD, 'utf8')); assert.equal(file.top.length, 100); assert.ok(!/7\.7\.7|127\.0/.test(JSON.stringify(file)), 'no addresses here either');
  const first = file.top[0].id; await wait(20); assert.match(require('child_process').execFileSync(process.execPath, [path.join(__dirname, 'server.js'), 'forget', first], { env: process.env }).toString(), /gone/); assert.notEqual((await (await fetch(at)).json()).top[0].id, first, 'an entry can be taken out while the server runs');
  for (let i = 0; i < 60; i++) last = (await post('/run', { wave: 1 }))[0]; assert.equal(last, 429, 'floods are cut off'); fs.rmSync(BOARD);
  console.log('server tests passed'); process.exit(0);
});
