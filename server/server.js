// PAWA room server. No dependencies: serves the web build and relays co-op rooms.
//   node server/server.js [port]      (or PORT=8090)
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib'), crypto = require('crypto');
const PORT = +(process.argv[2] || process.env.PORT || 8090);
const BIND = process.env.BIND || undefined;                                         // default: every address
const ORIGINS = (process.env.PAWA_ORIGINS || '').split(',').filter(Boolean);          // sites whose pages may open rooms; empty allows all
const ROOT = path.resolve(process.env.PAWA_WEB || path.join(__dirname, '..', 'build', 'web'));
const MAX_PEERS = 8, MAX_ROOMS = 500, MAX_MSG = 512 * 1024, MAX_RATE = 1024 * 1024, HOST_STALL = 2500;

// ---------------------------------------------------------------- static files
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png', '.svg': 'image/svg+xml', '.ico': 'image/x-icon', '.json': 'application/json' };
const cache = new Map();
function load(file) {
  const st = fs.statSync(file), hit = cache.get(file);
  if (hit && hit.m === st.mtimeMs) return hit;
  const raw = fs.readFileSync(file), e = { m: st.mtimeMs, raw, etag: '"' + crypto.createHash('sha1').update(raw).digest('hex').slice(0, 20) + '"', gz: null, br: null };
  cache.set(file, e);
  if (!/\.(png|ico)$/.test(file)) zlib.gzip(raw, { level: 6 }, (er, z) => { if (!er && z.length < raw.length * 0.95) e.gz = z; });   // compressed in the background, reused forever
  if (!/\.(png|ico)$/.test(file)) zlib.brotliCompress(raw, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 9, [zlib.constants.BROTLI_PARAM_LGWIN]: 22, [zlib.constants.BROTLI_PARAM_SIZE_HINT]: raw.length } }, (er, z) => { if (!er && z.length < raw.length * 0.95) e.br = z; });
  return e;
}
try { for (const f of fs.readdirSync(ROOT)) load(path.join(ROOT, f)); } catch {}   // warm the cache so the first visitor gets compressed files too
const server = http.createServer((q, r) => {
  if (q.method !== 'GET' && q.method !== 'HEAD') { r.writeHead(405).end(); return; }
  let p; try { p = decodeURIComponent(q.url.split('?')[0]); } catch { r.writeHead(400).end(); return; }
  if (p === '/health') { r.writeHead(200, { 'content-type': 'application/json' }).end(JSON.stringify({ ok: true, rooms: rooms.size, players: [...rooms.values()].reduce((a, x) => a + x.peers.size, 0) })); return; }
  if (p === '/') p = '/index.html';
  const file = path.resolve(ROOT, '.' + path.posix.normalize('/' + p));
  if (!file.startsWith(ROOT + path.sep)) { r.writeHead(403).end(); return; }
  let e; try { if (!fs.statSync(file).isFile()) throw 0; e = load(file); } catch { r.writeHead(404, { 'content-type': 'text/plain' }).end(p === '/index.html' ? 'No web build yet. Run ./build.sh first.' : 'Not found'); return; }
  const h = { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream', etag: e.etag, 'cache-control': 'no-cache', 'x-content-type-options': 'nosniff', vary: 'accept-encoding' };
  if (q.headers['if-none-match'] === e.etag) { r.writeHead(304, h).end(); return; }
  let body = e.raw; const takes = q.headers['accept-encoding'] || '';
  if (e.br && /\bbr\b/.test(takes)) { body = e.br; h['content-encoding'] = 'br'; h['x-full-length'] = e.raw.length; }      // browsers offer it over https
  else if (e.gz && /\bgzip\b/.test(takes)) { body = e.gz; h['content-encoding'] = 'gzip'; h['x-full-length'] = e.raw.length; }
  h['content-length'] = body.length;
  r.writeHead(200, h); r.end(q.method === 'HEAD' ? undefined : body);
});

// ---------------------------------------------------------------- WebSocket framing (RFC 6455)
class Sock {
  constructor(s, head) { this.s = s; this.buf = head && head.length ? head : Buffer.alloc(0); this.frag = null; this.fop = 0; this.open = true; this.onmsg = null; this.onclose = null; this.alive = Date.now();
    s.setNoDelay(true); s.setTimeout(0); s.on('data', d => { this.buf = this.buf.length ? Buffer.concat([this.buf, d]) : d; try { this.parse(); } catch { this.kill(1002); } }); s.on('close', () => this.gone()); s.on('error', () => this.gone());
    if (this.buf.length) setImmediate(() => { try { this.parse(); } catch { this.kill(1002); } }); }
  gone() { if (this.open) { this.open = false; this.onclose && this.onclose(); } }
  kill(code) { if (!this.open) return; const b = Buffer.alloc(2); b.writeUInt16BE(code); this.frame(8, b); this.s.end(); this.gone(); }
  parse() {
    while (this.open && this.buf.length >= 2) {
      const b = this.buf, fin = b[0] & 128, op = b[0] & 15; let n = b[1] & 127, o = 2;
      if (!(b[1] & 128) || b[0] & 112) return this.kill(1002);                     // clients must mask, no extensions
      if (n === 126) { if (b.length < 4) return; n = b.readUInt16BE(2); o = 4; } else if (n === 127) { if (b.length < 10) return; const big = b.readBigUInt64BE(2); if (big > BigInt(MAX_MSG)) return this.kill(1009); n = Number(big); o = 10; }
      if (n > MAX_MSG) return this.kill(1009);
      if (b.length < o + 4 + n) return;
      const k = b.subarray(o, o + 4), d = Buffer.from(b.subarray(o + 4, o + 4 + n)); for (let i = 0; i < n; i++) d[i] ^= k[i & 3];
      this.buf = b.subarray(o + 4 + n); this.alive = Date.now();
      if (op === 8) return this.kill(1000);
      if (op === 9) { this.frame(10, d); continue; }
      if (op === 10) continue;
      if (op === 0) { if (!this.frag) return this.kill(1002); this.frag.push(d); } else { if (this.frag) return this.kill(1002); this.frag = [d]; this.fop = op; }
      if (this.frag.reduce((a, x) => a + x.length, 0) > MAX_MSG) return this.kill(1009);
      if (fin) { const m = this.frag.length === 1 ? this.frag[0] : Buffer.concat(this.frag); this.frag = null; this.onmsg && this.onmsg(m, this.fop === 1); }
    }
  }
  frame(op, d) {
    if (!this.open && op !== 8) return;
    const n = d.length; let h;
    if (n < 126) h = Buffer.from([128 | op, n]); else if (n < 65536) { h = Buffer.alloc(4); h[0] = 128 | op; h[1] = 126; h.writeUInt16BE(n, 2); } else { h = Buffer.alloc(10); h[0] = 128 | op; h[1] = 127; h.writeBigUInt64BE(BigInt(n), 2); }
    this.s.cork(); this.s.write(h); this.s.write(d); this.s.uncork();
    if (this.s.writableLength > 8 * 1024 * 1024) { this.open = false; this.s.destroy(); this.onclose && this.onclose(); }     // hopelessly behind
  }
  json(o) { this.frame(1, Buffer.from(JSON.stringify(o))); }
}

// ---------------------------------------------------------------- rooms
const rooms = new Map(), ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const newCode = () => { for (;;) { let c = ''; for (let i = 0; i < 4; i++) c += ABC[crypto.randomInt(ABC.length)]; if (!rooms.has(c)) return c; } };
const clean = (s, n) => String(s ?? '').replace(/[^\p{L}\p{N} _.\-!?]/gu, '').trim().slice(0, n);
function setHost(room, id) { room.host = id; room.since = Date.now(); for (const p of room.peers.values()) p.ws.json({ t: 'host', id }); }

function attach(ws) {
  let me = null, room = null, bytes = 0, win = Date.now();
  const hello = setTimeout(() => { if (!me) ws.kill(1008); }, 8000);
  ws.onmsg = (m, text) => {
    const now = Date.now(); if (now - win > 1000) { win = now; bytes = 0; } bytes += m.length; if (bytes > MAX_RATE) return ws.kill(1008);
    if (text) {
      let j; try { j = JSON.parse(m.toString()); } catch { return; }
      if (!j || typeof j !== 'object') return;
      if (j.t === 'ping') return ws.json({ t: 'pong', c: +j.c || 0 });
      if (j.t !== 'join' || me) return;
      let code = clean(j.room, 6).toUpperCase().replace(/[^A-Z0-9]/g, '');
      const back = j.back === true && code.length === 4, key = clean(j.key, 24);       // back: this player was in the room a moment ago
      if (back && !rooms.has(code) && rooms.size < MAX_ROOMS) rooms.set(code, { code, peers: new Map(), host: 0, since: now });      // everyone lost the line at once, or we restarted: they meet again under the same code
      if (code && !rooms.has(code)) return ws.json({ t: 'error', msg: 'Room does not exist. Check the code, or host a new one' });
      if (!code) { if (rooms.size >= MAX_ROOMS) return ws.json({ t: 'error', msg: 'The server is full' }); code = newCode(); rooms.set(code, { code, peers: new Map(), host: 0, since: now }); }
      room = rooms.get(code);
      if (key) for (const p of [...room.peers.values()]) if (p.key === key) p.ws.kill(1000);       // their old line is dead, we just had not noticed
      rooms.set(code, room);                                  // that may have emptied it
      if (room.peers.size >= MAX_PEERS) { room = null; return ws.json({ t: 'error', msg: 'That room is full' }); }
      let id = 1; while (room.peers.has(id)) id++;
      clearTimeout(hello);
      me = { id, ws, key, name: clean(j.name, 14) || 'Player', color: Math.abs(j.color | 0) % 8, last: now };
      if (!room.peers.size) room.host = id;
      ws.json({ t: 'welcome', id, host: room.host, room: code, peers: [...room.peers.values()].map(p => ({ id: p.id, name: p.name, color: p.color })) });
      for (const p of room.peers.values()) p.ws.json({ t: 'in', id, name: me.name, color: me.color });
      room.peers.set(id, me);
      return;
    }
    if (!me || m.length < 2) return;
    me.last = now;
    const to = m[0]; m[0] = me.id;                          // first byte: target in, sender out
    if (to === 0) { for (const p of room.peers.values()) if (p !== me) p.ws.frame(2, m); } else { const p = room.peers.get(to); if (p) p.ws.frame(2, m); }
  };
  ws.onclose = () => {
    clearTimeout(hello); if (!me) return;
    room.peers.delete(me.id);
    if (!room.peers.size) { rooms.delete(room.code); return; }
    for (const p of room.peers.values()) p.ws.json({ t: 'out', id: me.id });
    if (room.host === me.id) setHost(room, [...room.peers.values()].sort((a, b) => b.last - a.last)[0].id);
  };
}
setInterval(() => {     // a backgrounded browser tab stops simulating, so hand its world to someone awake
  const now = Date.now();
  for (const room of rooms.values()) {
    for (const p of room.peers.values()) if (now - p.ws.alive > 90000) p.ws.kill(1001);
    const h = room.peers.get(room.host); if (!h || room.peers.size < 2 || now - room.since < 4000) continue;
    if (now - h.last > HOST_STALL) { const b = [...room.peers.values()].filter(p => p !== h && now - p.last < 1000).sort((a, c) => c.last - a.last)[0]; if (b) setHost(room, b.id); }
  }
}, 500).unref();
setInterval(() => { for (const room of rooms.values()) for (const p of room.peers.values()) p.ws.frame(9, Buffer.alloc(0)); }, 25000).unref();

server.on('upgrade', (q, s, head) => {
  const key = q.headers['sec-websocket-key'];
  if (q.url.split('?')[0] !== '/ws' || !key || (q.headers.upgrade || '').toLowerCase() !== 'websocket') { s.end('HTTP/1.1 400 Bad Request\r\n\r\n'); return; }
  if (ORIGINS.length && q.headers.origin && !ORIGINS.includes(q.headers.origin)) { s.end('HTTP/1.1 403 Forbidden\r\n\r\n'); return; }
  const acc = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  const proto = (q.headers['sec-websocket-protocol'] || '').split(',')[0].trim();
  s.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${acc}\r\n${proto ? `Sec-WebSocket-Protocol: ${proto}\r\n` : ''}\r\n`);
  attach(new Sock(s, head));
});
if (require.main === module) server.listen(PORT, BIND, () => console.log(`PAWA on http://localhost:${PORT}   (serving ${ROOT})`));
module.exports = { server };
