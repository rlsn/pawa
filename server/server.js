// PAWA room server. No dependencies: serves the web build and relays co-op rooms.
//   node server/server.js [port]      (or PORT=8090)
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib'), crypto = require('crypto');
const PORT = +(process.argv[2] || process.env.PORT || 8090);
const BIND = process.env.BIND || undefined;                                         // default: every address
const ORIGINS = (process.env.PAWA_ORIGINS || '').split(',').filter(Boolean);          // sites whose pages may open rooms; empty allows all
const ROOT = path.resolve(process.env.PAWA_WEB || path.join(__dirname, '..', 'build', 'web'));
const MAX_PEERS = 6, MAX_ROOMS = 500, MAX_MSG = 512 * 1024, MAX_RATE = 1024 * 1024, HOST_STALL = 2500;
const MAX_SOCKETS = 4000, MAX_NEAR = 36, MAX_OWN = 6, MAX_HELLO = 8192;                // everyone; from one address: connections and rooms opened; bytes before joining

// ---------------------------------------------------------------- static files
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png', '.svg': 'image/svg+xml', '.ico': 'image/x-icon', '.json': 'application/json', '.jpg': 'image/jpeg', '.xml': 'application/xml', '.txt': 'text/plain; charset=utf-8' };
const cache = new Map();
function load(file) {
  const st = fs.statSync(file), hit = cache.get(file);
  if (hit && hit.m === st.mtimeMs) return hit;
  const raw = fs.readFileSync(file), e = { m: st.mtimeMs, raw, etag: '"' + crypto.createHash('sha1').update(raw).digest('hex').slice(0, 20) + '"', gz: null, br: null };
  cache.set(file, e);
  if (!/\.(png|ico|jpg)$/.test(file)) zlib.gzip(raw, { level: 6 }, (er, z) => { if (!er && z.length < raw.length * 0.95) e.gz = z; });   // compressed in the background, reused forever
  if (!/\.(png|ico|jpg)$/.test(file)) zlib.brotliCompress(raw, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 9, [zlib.constants.BROTLI_PARAM_LGWIN]: 22, [zlib.constants.BROTLI_PARAM_SIZE_HINT]: raw.length } }, (er, z) => { if (!er && z.length < raw.length * 0.95) e.br = z; });
  return e;
}
function version() {
  // The updater writes the installed release beside this file, sometimes without a restart, so it is read every time. A checkout uses the game's version.
  try { return /^v?(\d+(?:\.\d+)+)\s*$/.exec(fs.readFileSync(path.join(__dirname, 'version'), 'utf8'))[1]; } catch {}
  try { return /^config\/version="([\d.]+)"/m.exec(fs.readFileSync(path.join(__dirname, '..', 'game', 'project.godot'), 'utf8'))[1]; } catch {}
  return 'unknown';
}
// ---------------------------------------------------------------- play counts
// Daily totals and nothing else: no names, no addresses, no ids. The browser itself knows whether today was already counted
// and says so. Kept in one small file when there is a place for it (PAWA_STATS, or systemd's StateDirectory). Days are UTC.
const STATS = process.env.PAWA_STATS || (process.env.STATE_DIRECTORY ? path.join(process.env.STATE_DIRECTORY.split(':')[0], 'stats.json') : '');
const LOADS = [5, 10, 20, 30, 45, 60, 90], MODES = { play: ['solo', 'host', 'join', 'practice'], beat: ['solo', 'coop', 'practice'] }, BACK = ['new', '1d', '7d', '30d', 'older'];
let days = {}, dirty = false, beats = [], asks = new Map();
if (STATS) try { days = JSON.parse(fs.readFileSync(STATS, 'utf8')).days || {}; } catch (e) { if (e.code !== 'ENOENT') { console.error('stats: starting over, the old file is kept as .bad:', e.message); try { fs.renameSync(STATS, STATS + '.bad'); } catch {} } }
function saveStats() {
  if (!STATS || !dirty) return;
  try { fs.writeFileSync(STATS + '.new', JSON.stringify({ days })); fs.renameSync(STATS + '.new', STATS); dirty = false; } catch (e) { console.error('stats: cannot save:', e.message); }
}
setInterval(() => { asks.clear(); wrong.clear(); saveStats(); }, 60000).unref();
const add = (o, k, n = 1) => { o[k] = (Object.hasOwn(o, k) ? o[k] : 0) + n; }, num = (x, max) => Number.isFinite(x) ? Math.min(Math.max(Math.round(x), 0), max) : 0;
const whole = (x, max) => Number.isInteger(x) && x >= 0 && x <= max, boss = b => typeof b === 'string' && /^[a-z]{2,16}$/.test(b), room = (o, b) => !o || Object.hasOwn(o, b) || Object.keys(o).length < 24;
function count(m) {
  // a: the ascension of the run, l: a level counted from 0. Pages from before they were sent leave them out
  if (m.a !== undefined && !whole(m.a, 10) || m.l !== undefined && !whole(m.l, 60)) return false;
  const now = Date.now(), key = new Date(now).toISOString().slice(0, 10), d = Object.hasOwn(days, key) ? days[key] : {}, sub = k => d[k] ||= {}, rung = () => m.a === undefined ? {} : sub('asc')[m.a] ||= {};
  switch (m.e) {
    case 'open': case 'fail': add(d, m.e); break;                                       // page opened; browser cannot run it
    case 'title': { add(d, 'title'); const s = num(m.ms, 6e5) / 1000, i = LOADS.findIndex(x => s < x); d.load ||= Array(LOADS.length + 1).fill(0); d.load[i < 0 ? LOADS.length : i]++; break; }
    case 'play': if (!MODES.play.includes(m.m)) return false; add(sub('play'), m.m); add(rung(), 'play'); if (BACK.includes(m.back)) { add(d, 'players'); add(sub('back'), m.back); } break;      // back: only with the first game of the day
    case 'beat': if (!MODES.beat.includes(m.m)) return false; add(sub('min'), m.m); add(rung(), 'min'); beats = beats.filter(t => now - t < 55000); beats.push(now); d.peak = Math.max(d.peak || 0, beats.length); break;      // one a minute from everyone playing
    case 'down':      // l: of the region, none in the endless waves. b: the boss they were fighting
      if (m.l === undefined && m.a !== 10 || m.b !== undefined && !(boss(m.b) && room(d.fell, m.b))) return false;
      add(rung(), 'down'); if (m.l !== undefined) add(sub('down'), m.l); if (m.b !== undefined) add(sub('fell'), m.b); break;
    case 'boss': {      // by name, by level (on a random map a boss has another one) and by ascension
      if (!boss(m.b) || !room(d.boss, m.b)) return false; const all = sub('boss'), into = [Object.hasOwn(all, m.b) ? all[m.b] : all[m.b] = {}]; if (m.l !== undefined) into.push(sub('rank')[m.l] ||= {});
      for (const b of into) { add(b, 'n'); add(b, 'min', num(m.t, 6000)); add(b, 'mods', num(m.mods, 2000)); }
      if (m.a !== undefined) add(rung().boss ||= {}, m.b);
      if (m.dps > 0 && Number.isFinite(m.dps) && m.l !== undefined && m.a !== undefined) {      // what this player did to it per second, apart for every level and ascension, because its health differs. In steps of a quarter doubling, so that a few wild builds cannot bend the middle
        const all = sub('fight'), of = Object.hasOwn(all, m.b) ? all[m.b] : all[m.b] = {}, f = of[`${m.l}.${m.a}`] ||= {};
        add(f, 'n'); add(f, 's', num(m.s, 6000)); add(f, 'p', num(m.p, 6)); add(f.dps ||= {}, Math.min(Math.max(Math.round(4 * Math.log2(m.dps)), 0), 200));
      }
      break;
    }
    default: return false;
  }
  days[key] = d; return dirty = true;
}
// ---------------------------------------------------------------- the leaderboard
// How far people got in the endless waves of Ascension 10, where everybody has one life. One small file next to the counts (PAWA_BOARD, or
// systemd's StateDirectory): the best runs with the names and the final builds that their players sent, no addresses. A run gets a ticket when it
// begins, signed here, and hands it in when it is over. So nobody can send the same run twice or be faster than the waves are. The game runs on
// the players' own computers, so this keeps out fakes made in a minute, not somebody with patience.
//   node server.js forget <id>      takes an entry out, also while the server is running
const BOARD = process.env.PAWA_BOARD || (process.env.STATE_DIRECTORY ? path.join(process.env.STATE_DIRECTORY.split(':')[0], 'board.json') : '');
const SHOWN = 30, KEPT = 100, PER_WAVE = 8000, LATEST = 26, MAX_CARD = 12000;      // entries people see and entries we keep; ms that no wave can be shorter than; the wave where the lift from the map arrives; characters of one player's build
let board = { secret: crypto.randomBytes(24).toString('hex'), top: [] }, boardAt = 0;
const mtime = f => { try { return fs.statSync(f).mtimeMs; } catch { return 0; } };
function readBoard() {
  if (!BOARD) return; const m = mtime(BOARD); if (m === boardAt) return;
  if (m) try { const d = JSON.parse(fs.readFileSync(BOARD, 'utf8')); if (typeof d.secret !== 'string' || !Array.isArray(d.top)) throw Error('not a board'); board = d; boardAt = m; return; }
    catch (e) { console.error('board: starting over, the old file is kept as .bad:', e.message); try { fs.renameSync(BOARD, BOARD + '.bad'); } catch {} }
  saveBoard();
}
function saveBoard() {
  if (!BOARD) return;
  try { fs.writeFileSync(BOARD + '.new', JSON.stringify(board), { mode: 0o600 }); fs.renameSync(BOARD + '.new', BOARD); boardAt = mtime(BOARD); } catch (e) { console.error('board: cannot save:', e.message); }
}
const sign = s => crypto.createHmac('sha256', board.secret).update(s).digest('hex').slice(0, 32);
function ticket(wave, now = Date.now()) { const s = `${crypto.randomBytes(8).toString('hex')}.${now.toString(36)}.${wave}`; return `${s}.${sign(s)}`; }
function opened(t) {      // {id, at, wave} of a ticket that is ours
  const m = typeof t === 'string' && /^([0-9a-f]{16})\.([0-9a-z]{6,10})\.(\d{1,3})\.([0-9a-f]{32})$/.exec(t); if (!m) return null;
  return crypto.timingSafeEqual(Buffer.from(m[4]), Buffer.from(sign(`${m[1]}.${m[2]}.${m[3]}`))) ? { id: m[1], at: parseInt(m[2], 36), wave: +m[3] } : null;
}
function tidy(x, deep = 0) {      // what a stranger says a build is: plain words and numbers, nothing else and not much of it
  if (typeof x === 'number') return Number.isFinite(x) ? x : 0; if (typeof x === 'boolean') return x;
  if (typeof x === 'string') return x.replace(/[^\w :.'\-]/g, '').slice(0, 40);
  if (deep > 5 || !x || typeof x !== 'object') return 0;
  if (Array.isArray(x)) return x.slice(0, 200).map(v => tidy(v, deep + 1));
  return Object.fromEntries(Object.entries(x).slice(0, 80).filter(([k]) => /^[a-z][a-z0-9_]{0,23}$/.test(k)).map(([k, v]) => [k, tidy(v, deep + 1)]));
}
function card(p) {
  if (!p || typeof p !== 'object' || !Array.isArray(p.powers) || JSON.stringify(p).length > MAX_CARD) return null;
  return { name: clean(p.name, 14), color: num(p.color, 11), powers: tidy(p.powers.slice(0, 2)), perks: tidy(Array.isArray(p.perks) ? p.perks : []), own: tidy(p.own && !Array.isArray(p.own) ? p.own : {}) || {}, hearts: num(p.hearts, 9999), kills: num(p.kills, 1e9), best: Number.isFinite(p.best) ? Math.max(p.best, 0) : 0 };
}
const before = (a, b) => b.wave - a.wave || a.time - b.time || a.at - b.at;      // further is better, then faster, then first
function enter(m, now = Date.now()) {      // {rank} from 1, 0 when it is not among the ones we keep, or why not
  const run = opened(m.run); if (!run) return { error: 'ticket' };
  const wave = m.wave, players = Array.isArray(m.players) ? m.players.slice(0, MAX_PEERS).map(card) : [];
  if (!Number.isInteger(wave) || wave < run.wave || wave > 1e5 || !players.length || players.includes(null)) return { error: 'run' };
  if (now - run.at < (wave - run.wave) * PER_WAVE) return { error: 'time' };
  const e = { id: run.id, wave, from: Math.min(num(m.from, run.wave) || run.wave, run.wave), time: num(m.time, Math.ceil((now - run.at) / 1000)), at: now, v: ver(m.v), players }, was = board.top.find(q => q.id === e.id);
  if (!was || (wave - was.wave || players.length - was.players.length || was.time - e.time) > 0) {      // friends hand in the same run one after the other, and some may not have seen every build
    board.top = [...board.top.filter(q => q !== was), e].sort(before).slice(0, KEPT); saveBoard(); }
  return { id: e.id, rank: board.top.findIndex(q => q.id === e.id) + 1 };
}
function onBoard(q, r, p) {
  const o = q.headers.origin, h = { 'content-type': 'application/json', 'cache-control': 'no-store', vary: 'origin' }, end = (code, d) => r.writeHead(code, h).end(JSON.stringify(d)); if (o && (!ORIGINS.length || ORIGINS.includes(o))) h['access-control-allow-origin'] = o;
  readBoard();
  if (q.method !== 'POST') {
    if (p === '/board') return end(200, { top: board.top.slice(0, SHOWN).map(e => ({ id: e.id, wave: e.wave, time: e.time, at: e.at, names: e.players.map(x => x.name), colors: e.players.map(x => x.color) })) });
    const e = board.top.find(x => p === '/board/' + x.id); return e ? end(200, e) : end(404, { error: 'gone' });
  }
  if (ORIGINS.length && o && !ORIGINS.includes(o)) return end(403, { error: 'origin' });
  if (flooding(q)) { q.resume(); return end(429, { error: 'busy' }); }
  let s = '', n = 0; q.setEncoding('utf8'); q.on('data', c => { n += c.length; if (n <= 80000) s += c; });
  q.on('end', () => {
    let m = null; if (n <= 80000) try { m = JSON.parse(s); } catch {} if (!m || typeof m !== 'object') return end(400, { error: 'run' });
    if (p === '/board/run') return Number.isInteger(m.wave) && m.wave >= 1 && m.wave <= LATEST ? end(200, { run: ticket(m.wave) }) : end(400, { error: 'late' });
    if (p !== '/board') return end(404, { error: 'gone' });
    const d = enter(m); end(d.error ? 400 : 200, d);
  });
}
// Who is asking, as our own proxy saw it. Only to stop floods, forgotten every minute.
// 'local' is this machine itself. One home has a whole /64 of IPv6 addresses, so those count as one.
function address(q) {
  let a = q.socket.remoteAddress || ''; if (/^(::1$|(::ffff:)?127\.)/.test(a)) a = String(q.headers['x-forwarded-for'] || '').split(',').pop().trim() || 'local';
  a = a.replace(/^::ffff:(?=\d+\.)/i, ''); if (!a.includes(':')) return a;
  const [l, r] = a.split('::').map(s => s ? s.split(':') : []), all = r ? [...l, ...Array(Math.max(8 - l.length - r.length, 0)).fill('0'), ...r] : l;
  return all.slice(0, 4).map(x => (parseInt(x, 16) || 0).toString(16)).join(':') + '::/64';
}
function flooding(q) { const from = address(q), n = (asks.get(from) || 0) + 1; if (n > 60 || (n === 1 && asks.size >= 20000)) return true; asks.set(from, n); return false; }
function onCount(q, r) {
  if (ORIGINS.length && !ORIGINS.includes(q.headers.origin)) { r.writeHead(403).end(); return; }
  if (flooding(q)) { r.writeHead(429).end(); q.resume(); return; }
  let s = ''; q.setEncoding('utf8');
  q.on('data', c => { if (s.length <= 300) s += c; });
  q.on('end', () => { let m = null; if (s.length <= 300) try { m = JSON.parse(s); } catch {} r.writeHead(m && typeof m === 'object' && count(m) ? 204 : 400).end(); });
}
const server = http.createServer((q, r) => {
  if (q.method === 'POST' && q.url === '/count') return onCount(q, r);
  let p; try { p = decodeURIComponent(q.url.split('?')[0]); } catch { r.writeHead(400).end(); return; }
  if (/^\/board(\/|$)/.test(p) && ['GET', 'HEAD', 'POST'].includes(q.method)) return onBoard(q, r, p);
  if (q.method !== 'GET' && q.method !== 'HEAD') { r.writeHead(405).end(); return; }
  if (p === '/health') { r.writeHead(200, { 'content-type': 'application/json' }).end(JSON.stringify({ ok: true, version: version(), rooms: rooms.size, players: [...rooms.values()].reduce((a, x) => a + x.peers.size, 0) })); return; }
  if (p === '/rooms') {
    const o = q.headers.origin, h = { 'content-type': 'application/json', 'cache-control': 'no-store', vary: 'origin' }; if (o && (!ORIGINS.length || ORIGINS.includes(o))) h['access-control-allow-origin'] = o;
    r.writeHead(200, h).end(JSON.stringify({ rooms: listRooms() })); return;
  }
  if (p === '/') p = '/index.html';
  if (/^\/[\w-]+$/.test(p) && fs.existsSync(path.join(ROOT, p + '.html'))) p += '.html';      // /guide, as on the real site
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

server.once('listening', () => { try { for (const f of fs.readdirSync(ROOT)) load(path.join(ROOT, f)); } catch {} });      // warm the cache so the first visitor gets compressed files too

// ---------------------------------------------------------------- WebSocket framing (RFC 6455)
class Sock {
  constructor(s, head) { this.s = s; this.buf = head && head.length ? head : Buffer.alloc(0); this.max = MAX_HELLO; this.frag = null; this.fop = 0; this.fn = 0; this.open = true; this.onmsg = null; this.onclose = null; this.alive = Date.now();
    s.setNoDelay(true); s.setTimeout(0); s.on('data', d => { this.buf = this.buf.length ? Buffer.concat([this.buf, d]) : d; try { this.parse(); } catch { this.kill(1002); } }); s.on('close', () => this.gone()); s.on('error', () => this.gone());
    if (this.buf.length) setImmediate(() => { try { this.parse(); } catch { this.kill(1002); } }); }
  gone() { if (this.open) { this.open = false; this.onclose && this.onclose(); } }
  kill(code) { if (!this.open) return; const b = Buffer.alloc(2); b.writeUInt16BE(code); this.frame(8, b); this.s.end(); this.gone(); }
  parse() {
    while (this.open && this.buf.length >= 2) {
      const b = this.buf, fin = b[0] & 128, op = b[0] & 15; let n = b[1] & 127, o = 2;
      if (!(b[1] & 128) || b[0] & 112) return this.kill(1002);                     // clients must mask, no extensions
      if (n === 126) { if (b.length < 4) return; n = b.readUInt16BE(2); o = 4; } else if (n === 127) { if (b.length < 10) return; const big = b.readBigUInt64BE(2); if (big > BigInt(this.max)) return this.kill(1009); n = Number(big); o = 10; }
      if (n > this.max) return this.kill(1009);
      if (b.length < o + 4 + n) return;
      const k = b.subarray(o, o + 4), d = Buffer.from(b.subarray(o + 4, o + 4 + n)); for (let i = 0; i < n; i++) d[i] ^= k[i & 3];
      this.buf = b.subarray(o + 4 + n); this.alive = Date.now();
      if (op === 8) return this.kill(1000);
      if (op === 9) { this.frame(10, d); continue; }
      if (op === 10) continue;
      if (op === 0) { if (!this.frag) return this.kill(1002); this.frag.push(d); } else { if (this.frag) return this.kill(1002); this.frag = [d]; this.fop = op; this.fn = 0; }
      if ((this.fn += n) > this.max || this.frag.length > 1024) return this.kill(1009);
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

// ---------------------------------------------------------------- playtest records
// What a co-op run was like, in numbers: builds, hits, purchases, falls and the marks players set, by seat. No names, chat, addresses or ids.
// One file per run in STATE_DIRECTORY/lab/records on pawa.dev, or in PAWA_LAB_DIR when you host it yourself. PAWA_LAB_OFF=1 turns it off.
// Nothing here answers the network: the files are fetched over SSH by playtest-lab/serve.cjs, which shows them on the computer of an admin.
const lengths = {1:14,2:6,3:8,4:7,5:3,6:7,7:5,8:6,9:3,10:6,11:4,12:6,13:8}
const valid = n => Number.isSafeInteger(n) && n >= -1 && n <= 2 ** 48
const numbers = (a,n) => Array.isArray(a) && a.length === n && a.every(valid)
function event(row,age) {
  if (!Array.isArray(row) || !Number.isInteger(row[0]) || !valid(row[1]) || row[1]<0 || row[1]>age) return false
  if (lengths[row[0]]!==row.length && !(row[0]===4&&row.length===5) && !(row[0]===8&&row.length===5)) return false
  return row.every((value,i)=>{
    if(row[0]===2 && i>=4) return Array.isArray(value) && value.length<=96 && value.every(a=>numbers(a,2))
    if(row[0]===3 && i===4 || row[0]===13 && i===6) return Array.isArray(value) && value.length<=24 && value.every(valid)
    if(row[0]===4 && i===2) return Array.isArray(value) && value.length<=16 && value.every(a=>numbers(a,5))
    return valid(value)
  })
}
function validBatch(j){
  return j && valid(j.seq) && j.seq>0 && valid(j.rev) && j.rev>0 && valid(j.age) && j.age>=0 && j.age<86400000 &&
    valid(j.size) && j.size>=0 && j.size<4096 && valid(j.lost) && j.lost>=0 && Array.isArray(j.events) && j.events.length<=96 && j.events.every(e=>event(e,j.age))
}
function recorder(dir,root) {
  const folder=path.resolve(dir)
  const rel=path.relative(root,folder)
  if (rel!=='..' && !rel.startsWith('..'+path.sep) && !path.isAbsolute(rel)) throw Error('Keep PAWA_LAB_DIR outside the public game directory')
  fs.mkdirSync(folder,{recursive:true,mode:0o700})
  const streams=new Map()
  const release = s=>{if(s){s.stream.end();streams.delete(s.id)}}
  let stamp=0,blocked=false,checking=false,nextCheck=0,windowAt=0,opens=0
  // Leave space for the OS, scores and daily counts. Never prune recordings
  // or block the game loop to check capacity. Skip samples during pressure.
  function capacity(){
    const now=Date.now()
    if(!checking&&now>=nextCheck&&fs.statfs){
      checking=true
      fs.statfs(folder,(err,stats)=>{
        checking=false
        nextCheck=Date.now()+5000
        const pause=!!err||stats.bavail*stats.bsize<512*1024*1024
        if(pause!==blocked)console.warn(pause?'Playtest recording paused: check free space':'Playtest recording resumed')
        blocked=pause
      })
    }
    return !blocked
  }
  function open(room, now) {
    if(streams.size>=64)return
    if(now-windowAt>=60000){windowAt=now;opens=0}
    if(opens>=180)return
    opens++
    const id=stamp=Math.max(stamp+1,now)
    const stream=fs.createWriteStream(path.join(folder,id+'.ndjson'),{flags:'wx',mode:0o600})
    const s={id,stream,start:now,world:room.world,size:0,failed:false,seats:new Map()}
    stream.on('error',err=>{s.failed=true;console.warn('Cannot write playtest samples',err.code)})
    const version=String(room.v||'').match(/^\d+(\.\d+){0,3}$/)?.[0]||'dev'
    stream.write(JSON.stringify({id,start:now,version,asc:room.asc,format:3})+'\n')
    streams.set(id,s)
    room.labSession=s
    return s
  }
  function record(room,me,j,now){
    if(!validBatch(j)||j.seq<=(me.labSeq||0)||j.rev<(me.rev||0)||!capacity())return
    if(j.rev!==me.rev && j.age>now-room.born+5000)return
    if(me.labEnd && j.rev<=me.labEnd)return
    if (!me.labSince || now-me.labSince>=1000){me.labSince=now;me.labCount=0}
    if (++me.labCount>6)return
    let s=room.labSession
    // A reused socket seat or a resumed capture starts a new observation segment.
    // Never attribute the new occupant's feedback to the previous occupant.
    const prior=s?.seats.get(me.id)
    if(s&&(s.world!==room.world || prior&&(prior.conn!==me.labToken || prior.rev!==j.rev))){
      release(s);room.labSession=s=null
    }
    if(!s)s=open(room,now)
    if(!s||s.failed||s.size>32*1024*1024||s.stream.writableLength>512*1024)return
    const continued=me.sid && me.sid!==s.id && me.rev===j.rev
    if(!me.labSeq||j.rev!==me.rev||me.sid!==s.id){
      me.zero=now-j.age
      me.cut=continued?Math.max(0,s.start-me.zero):0
      me.base=continued?me.lastSnap:null
      me.seqBase=continued?me.labSeq:j.seq-1
      if(!continued){me.lastSnap=null;me.lastGear=null}
      me.rev=j.rev;me.sid=s.id
    }
    if(j.age>now-me.zero+5000)return
    me.labToken??=Symbol()
    s.seats.set(me.id,{conn:me.labToken,rev:j.rev})
    // A peer already in the room keeps its own clock across another seat's
    // reconnect. Rebase that peer's cumulative counters to this segment.
    const events=[]
    if(continued && me.lastGear && j.events.length<96)events.push([2,0,...me.lastGear.slice(2)])
    for(const raw of j.events){
      if(raw[0]===1)me.lastSnap=raw
      if(raw[0]===2)me.lastGear=raw
      if(raw[1]<me.cut)continue
      const e=raw.slice()
      e[1]-=me.cut
      if(e[0]===1&&me.base)for(let i=7;i<e.length;i++)e[i]=Math.max(0,e[i]-me.base[i])
      if(e[0]===4&&me.cut)e[2]=e[2].filter(a=>a[0]>=me.cut).map(a=>[a[0]-me.cut,...a.slice(1)])
      events.push(e)
    }
    const row=JSON.stringify({seat:me.id,host:me.id===room.host,join:me.zero+me.cut-s.start,received:now-s.start,age:j.age-me.cut,seq:j.seq-me.seqBase,lost:j.lost,size:j.size,end:j.end===true,events})+'\n'
    me.labSeq=j.seq
    if(j.end===true)me.labEnd=j.rev
    s.size+=Buffer.byteLength(row)
    s.stream.write(row)
  }
  function close(room){
    release(room.labSession)
    room.labSession=null
  }
  return {record,close,finish:()=>Promise.all([...streams.values()].map(s=>new Promise(resolve=>{
    if(s.stream.destroyed)return resolve()
    s.stream.once('close',resolve);release(s)
  })))}
}

const LAB = process.env.PAWA_LAB_OFF === '1' || process.argv[2] === 'forget' ? '' : process.env.PAWA_LAB_DIR || (process.env.STATE_DIRECTORY && process.env.NODE_ENV === 'production' && ORIGINS.includes('https://pawa.dev') ? path.join(process.env.STATE_DIRECTORY.split(':')[0], 'lab', 'records') : '');
let playtest = null; if (LAB) try { playtest = recorder(LAB, ROOT); } catch (e) { console.error('playtest: not recording:', e.message); }      // rooms matter more

// ---------------------------------------------------------------- rooms
const rooms = new Map(), ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const newCode = () => { for (;;) { let c = ''; for (let i = 0; i < 4; i++) c += ABC[crypto.randomInt(ABC.length)]; if (!rooms.has(c)) return c; } };
const str = x => typeof x === 'string' ? x : typeof x === 'number' ? String(x) : '';      // anything else a stranger sends is nothing
const cut = (s, n) => [...s].slice(0, n).join('');                                        // whole characters: half of one breaks the JSON readers of everybody
const clean = (s, n) => cut(str(s).replace(/[^\p{L}\p{N} _.\-!?'’]/gu, '').trim(), n);
// What anybody can see before joining. A room that did not ask to be listed (an older game) is not, and passwords never leave this process.
const wrong = new Map();      // address -> wrong passwords this minute
const listRooms = () => [...rooms.values()].filter(r => r.listed && r.peers.size).map(r => ({ code: r.code, name: r.name, host: r.peers.get(r.host)?.name || '', players: r.peers.size, max: MAX_PEERS, locked: !!r.pass, asc: r.asc, rnd: r.world[0] === 'x', plus: +(/p(\d{1,2})/.exec(r.world.slice(8))?.[1] || 0), bosses: r.bosses, wave: r.wave, v: r.v, min: Math.floor((Date.now() - r.born) / 60000) }));
const int = (x, lo, hi) => Number.isInteger(x) ? Math.min(Math.max(x, lo), hi) : lo;
const ver = s => typeof s === 'string' && /^[\w.\-]{1,16}$/.test(s) ? s : '';
const WORLD = /^[a-z0-9]{8,24}$/, worldId = s => typeof s === 'string' && WORLD.test(s) ? s : crypto.randomBytes(8).toString('hex');      // which world is played: the game saves by it. Told to those who join, not in the list
const near = new Map();      // address -> {n: connections, own: rooms opened}, while there are any
let sockets = 0;
function setHost(room, id) { room.host = id; room.since = Date.now(); for (const p of room.peers.values()) p.ws.json({ t: 'host', id }); }

const forget = (from, a) => { if (!a.n && !a.own && near.get(from) === a) near.delete(from); };

function attach(ws, from) {
  let me = null, room = null, bytes = 0, win = Date.now();
  const here = near.get(from) || { n: 0, own: 0 }; near.set(from, here); here.n++; sockets++;
  const hello = setTimeout(() => { if (!me) ws.kill(1008); }, 8000);
  ws.onmsg = (m, text) => {
    const now = Date.now(); if (now - win > 1000) { win = now; bytes = 0; } bytes += m.length; if (bytes > MAX_RATE) return ws.kill(1008);
    if (text) {
      let j; try { j = JSON.parse(m.toString()); } catch { return; }
      if (!j || typeof j !== 'object') return;
      if (j.t === 'lab1') {
        if (playtest && me && m.length <= 32768) playtest.record(room, me, j, now);
        return;
      }
      if (j.t === 'ping') return ws.json({ t: 'pong', c: Number.isFinite(j.c) ? j.c : 0 });
      if (j.t === 'info') {      // the host says how far they are, and nobody else can. After the end of a run, or with the lift, the room goes on in a new world
        if (me && room.host === me.id) { room.wave = int(j.wave, 0, 1e6); if (j.asc === 10) room.asc = 10; if (WORLD.test(str(j.world))) room.world = j.world; }
        if (me && room.host === me.id && Array.isArray(j.bosses)) room.bosses = [...new Set(j.bosses.filter(b => typeof b === 'string' && /^[a-z]{2,16}$/.test(b)))].slice(0, 24);
        return;
      }
      if (j.t !== 'join' || me) return;
      let code = clean(j.room, 6).toUpperCase().replace(/[^A-Z0-9]/g, '');
      const back = j.back === true && code.length === 4, key = clean(j.key, 24);       // back: this player was in the room a moment ago
      if (code && !back && !rooms.has(code)) return ws.json({ t: 'error', msg: 'Room does not exist. Check the code, or host a new one' });
      // everyone lost the line at once, or we restarted: they meet again under the same code, and the first one says what the room was
      const again = back && !rooms.has(code), fresh = !code || again;
      if (fresh) {
        if (rooms.size >= MAX_ROOMS) return ws.json({ t: 'error', msg: 'The server is full' });
        if (here.own >= MAX_OWN && from !== 'local') return ws.json({ t: 'error', msg: 'Too many rooms from your network. Close one first' });
        if (!again) code = newCode();
        const n = j.new && typeof j.new === 'object' ? j.new : null;
        room = { code, peers: new Map(), host: 0, since: now, born: now, listed: !!n, name: clean(n?.name, 24) || clean(j.name, 14) || 'Room', pass: cut(str(n?.pass), 32), asc: int(n?.asc, 0, 10), world: worldId(n?.world), bosses: [], wave: 0, v: ver(j.ver), owner: here, from };      // listed once somebody is in it, further down
      } else room = rooms.get(code);
      const no = msg => { room = null; ws.json({ t: 'error', msg }); };
      if (ver(j.ver) !== room.v) return no('That room runs another version of the game. Reload the page and try again');
      if (room.pass && !fresh && cut(str(j.pass), 32) !== room.pass) {
        if (!str(j.pass)) { room = null; return ws.json({ t: 'locked', room: code }); }
        const n = (wrong.get(from) || 0) + 1; wrong.set(from, n);
        return no(n > 8 ? 'Too many wrong passwords. Wait a minute' : 'Wrong password');
      }
      if (room.pass && !fresh && (wrong.get(from) || 0) > 8) return no('Too many wrong passwords. Wait a minute');
      if (key) for (const p of [...room.peers.values()]) if (p.key === key) p.ws.kill(1000);       // their old line is dead, we just had not noticed
      if (room.peers.size >= MAX_PEERS) return no('That room is full');
      if (rooms.get(code) !== room) { rooms.set(code, room); room.owner = here; room.from = from; here.own++; }      // new, or that has just emptied it
      let id = 1; while (room.peers.has(id)) id++;
      clearTimeout(hello);
      me = { id, ws, key, name: clean(j.name, 14) || 'Player', color: Number.isInteger(j.color) ? Math.abs(j.color) % 12 : 0, last: now }; ws.max = MAX_MSG;
      const others = [...room.peers.values()]; if (!others.length) { room.host = id; room.since = now; } room.peers.set(id, me);
      ws.json({ t: 'welcome', ...(playtest ? {lab:1} : {}), id, host: room.host, room: code, name: room.name, asc: room.asc, world: room.world, locked: !!room.pass, peers: others.map(p => ({ id: p.id, name: p.name, color: p.color })) });
      for (const p of others) p.ws.json({ t: 'in', id, name: me.name, color: me.color });
      return;
    }
    if (!me || m.length < 2) return;
    me.last = now;
    const to = m[0]; m[0] = me.id;                          // first byte: target in, sender out
    if (to === 0) { for (const p of room.peers.values()) if (p !== me) p.ws.frame(2, m); } else { const p = room.peers.get(to); if (p) p.ws.frame(2, m); }
  };
  ws.onclose = () => {
    clearTimeout(hello); sockets--; here.n--; forget(from, here); if (!me) return;
    room.peers.delete(me.id);
    if (!room.peers.size) { playtest?.close(room); rooms.delete(room.code); room.owner.own--; forget(room.from, room.owner); return; }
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
  s.on('error', () => {});      // a caller who hangs up early must not take the server along
  const key = q.headers['sec-websocket-key'];
  if (q.url.split('?')[0] !== '/ws' || !key || (q.headers.upgrade || '').toLowerCase() !== 'websocket') { s.end('HTTP/1.1 400 Bad Request\r\n\r\n'); return; }
  if (ORIGINS.length && q.headers.origin && !ORIGINS.includes(q.headers.origin)) { s.end('HTTP/1.1 403 Forbidden\r\n\r\n'); return; }
  const from = address(q); if (sockets >= MAX_SOCKETS || from !== 'local' && (near.get(from)?.n || 0) >= MAX_NEAR) { s.end('HTTP/1.1 429 Too Many Requests\r\n\r\n'); return; }
  const acc = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  const proto = (q.headers['sec-websocket-protocol'] || '').split(',')[0].trim();
  s.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${acc}\r\n${proto ? `Sec-WebSocket-Protocol: ${proto}\r\n` : ''}\r\n`);
  attach(new Sock(s, head), from);
});
if (require.main === module) for (const s of ['SIGTERM', 'SIGINT']) process.on(s, async () => { saveStats(); await playtest?.finish(); process.exit(0); });
if (require.main === module && process.argv[2] === 'forget') {      // written into the file as it is, so it keeps its owner. The running server sees that it has changed
  const f = BOARD || '/var/lib/pawa/board.json', d = JSON.parse(fs.readFileSync(f, 'utf8')), n = d.top.length; d.top = d.top.filter(e => e.id !== process.argv[3]); fs.writeFileSync(f, JSON.stringify(d)); console.log(n > d.top.length ? 'gone' : 'no such entry'); process.exit(0);
}
if (require.main === module) server.listen(PORT, BIND, () => console.log(`PAWA on http://localhost:${PORT}   (serving ${ROOT})`));
if (BOARD && !mtime(BOARD)) saveBoard(); else readBoard();      // the key has to outlive a restart from the first minute on
module.exports = { recorder, validBatch, server, days, saveStats, address, near, ticket, enter, board: () => board };
