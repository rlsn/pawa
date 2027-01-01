// PAWA on Cloudflare: static game files plus one Durable Object per co-op room.
// Same protocol as server/server.js in the game repo.
import { DurableObject } from 'cloudflare:workers';

const MAX_PEERS = 6, MAX_MSG = 512 * 1024, MAX_RATE = 1024 * 1024, HOST_STALL = 2500, ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const str = x => typeof x === 'string' ? x : typeof x === 'number' ? String(x) : '', cut = (s, n) => [...s].slice(0, n).join('');
const WORLD = /^[a-z0-9]{8,24}$/, clean = (s, n) => cut(str(s).replace(/[^\p{L}\p{N} _.\-!?'’]/gu, '').trim(), n);
const newCode = () => [...crypto.getRandomValues(new Uint32Array(4))].map(v => ABC[v % ABC.length]).join('');

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (url.pathname === '/ws') {
      if (req.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return new Response('Expected a WebSocket', { status: 426 });
      const origin = req.headers.get('Origin'); if (origin && new URL(origin).host !== url.host) return new Response('Wrong origin', { status: 403 });
      const want = (url.searchParams.get('room') || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
      for (let i = 0; i < 6; i++) {
        const code = want || newCode(), h = new Headers(req.headers); h.set('x-room', code); h.set('x-new', want ? '0' : '1');
        const r = await env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(new Request(req, { headers: h }));
        if (r.status !== 409) return r;                    // 409: that random code is already in use
      }
      return new Response('Busy', { status: 503 });
    }
    if (url.pathname === '/index.wasm') {                  // over the 25 MB asset limit, so it is stored compressed
      const br = /\bbr\b/.test(req.headers.get('Accept-Encoding') || '') || req.cf?.clientAcceptEncoding?.includes('br');
      const a = await env.ASSETS.fetch(new Request(new URL(br ? '/index.wasm.br' : '/index.wasm.gz', url), { headers: req.headers.has('If-None-Match') ? { 'If-None-Match': req.headers.get('If-None-Match') } : {} }));
      const h = new Headers({ 'Content-Type': 'application/wasm', 'Cache-Control': 'no-cache', Vary: 'Accept-Encoding' }); if (a.headers.has('ETag')) h.set('ETag', a.headers.get('ETag'));
      if (a.status !== 200) return new Response(null, { status: a.status, headers: h });
      h.set('Content-Encoding', br ? 'br' : 'gzip');
      return new Response(a.body, { headers: h, encodeBody: 'manual' });
    }
    return env.ASSETS.fetch(req);
  },
};

export class Room extends DurableObject {
  constructor(ctx, env) { super(ctx, env); this.last = new Map(); this.rate = new Map(); this.since = Date.now(); this.host = 0; this.woke = Date.now(); }

  peers() { return this.ctx.getWebSockets().map(ws => ({ ws, ...(ws.deserializeAttachment() || {}) })).filter(p => p.id && !p.gone); }
  hostId(ps) { if (!ps.some(p => p.id === this.host)) this.host = ps.find(p => p.host)?.id || ps[0]?.id || 0; return this.host; }
  json(ws, o) { try { ws.send(JSON.stringify(o)); } catch { } }

  async fetch(req) {
    const fresh = req.headers.get('x-new') === '1', used = this.ctx.getWebSockets().length > 0;
    if (fresh && used) return new Response(null, { status: 409 });
    const { 0: client, 1: server } = new WebSocketPair();
    this.ctx.acceptWebSocket(server); server.serializeAttachment({ code: req.headers.get('x-room'), fresh });
    return new Response(null, { status: 101, webSocket: client });
  }

  setHost(id) {
    this.host = id; this.since = Date.now();
    for (const p of this.peers()) { const { ws, ...a } = p; ws.serializeAttachment({ ...a, host: a.id === id }); this.json(ws, { t: 'host', id }); }
  }

  webSocketMessage(ws, m) {
    const now = Date.now(), text = typeof m === 'string', n = text ? m.length : m.byteLength;
    let r = this.rate.get(ws); if (!r || now - r[0] > 1000) this.rate.set(ws, r = [now, 0]);
    if (n > MAX_MSG || (r[1] += n) > MAX_RATE) return ws.close(1008, 'Too much');
    const me = ws.deserializeAttachment() || {};
    if (text) {
      let j; try { j = JSON.parse(m); } catch { return; }
      if (!j || typeof j !== 'object') return;
      if (j.t === 'ping') return this.json(ws, { t: 'pong', c: Number.isFinite(j.c) ? j.c : 0 });
      if (j.t === 'info') {      // the host took the lift, so the room goes on at Ascension 10, or began a new run in another world. Everybody carries what the room is like
        const l = this.peers(); if (me.id && this.hostId(l) === me.id) for (const p of l) { const a = p.ws.deserializeAttachment(); if (!a.info) continue; const asc = !a.info.test && j.asc === 10 ? 10 : a.info.asc, world = WORLD.test(str(j.world)) ? j.world : a.info.world; if (asc !== a.info.asc || world !== a.info.world) p.ws.serializeAttachment({ ...a, info: { ...a.info, asc, world } }); }
        return;
      }
      if (j.t !== 'join' || me.id) return;
      const back = j.back === true, key = clean(j.key, 24);       // back: this player was in the room a moment ago
      const all = this.peers(), no = msg => { this.json(ws, { t: 'error', msg }); };
      if (!all.length && !me.fresh && !back) return no('Room does not exist. Check the code, or host a new one');
      // Rooms here know nothing of each other, so there is no list of them. Name, password and level work the same.
      const test = j.new?.test === true, kept = all.find(p => p.info)?.info;
      const info = kept || { name: clean(j.new?.name, 24) || clean(j.name, 14) || 'Room', pass: cut(str(j.new?.pass), 32), test, asc: test ? 0 : Math.min(Math.max(Number.isInteger(j.new?.asc) ? j.new.asc : 0, 0), 10), world: WORLD.test(str(j.new?.world)) ? j.new.world : crypto.randomUUID().replace(/-/g, '').slice(0, 16) };
      if ((info.test && !test && j.testRooms !== true) || (back && !!info.test !== test)) return no('That room runs another version of the game. Reload the page and try again');
      if (kept?.pass && cut(str(j.pass), 32) !== kept.pass) return str(j.pass) ? no('Wrong password') : this.json(ws, { t: 'locked', room: me.code });
      if (key) for (const p of all) if (p.key === key) { this.bye(p.ws); try { p.ws.close(1000); } catch { } }       // their old line is dead, we just had not noticed
      const ps = this.peers();
      if (ps.length >= MAX_PEERS) return no('That room is full');
      let id = 1; while (ps.some(p => p.id === id)) id++;
      const a = { id, info, key, code: me.code, name: clean(j.name, 14) || 'Player', color: Number.isInteger(j.color) ? Math.abs(j.color) % 12 : 0, host: !ps.length }; ws.serializeAttachment(a); this.last.set(id, now);
      if (!ps.length) { this.host = id; this.since = now; }
      this.json(ws, { t: 'welcome', id, host: this.hostId(ps.length ? ps : [a]), room: me.code, name: info.name, asc: info.asc, test: !!info.test, world: info.world, locked: !!info.pass, peers: ps.map(p => ({ id: p.id, name: p.name, color: p.color })) });
      for (const p of ps) this.json(p.ws, { t: 'in', id, name: a.name, color: a.color });
      return;
    }
    if (!me.id || n < 2) return;
    this.last.set(me.id, now);
    const b = new Uint8Array(m), to = b[0], ps = this.peers(); b[0] = me.id;          // first byte: target in, sender out
    for (const p of ps) if (p.id !== me.id && (to === 0 || p.id === to)) try { p.ws.send(b); } catch { }
    // a backgrounded browser tab stops simulating, so hand its world to someone awake
    const h = this.hostId(ps); if (h !== me.id && ps.length > 1 && now - this.since > 4000 && now - this.woke > 4000 && now - (this.last.get(h) ?? this.woke) > HOST_STALL) this.setHost(me.id);
  }

  webSocketClose(ws, code) { this.bye(ws); try { ws.close(code >= 3000 || code === 1000 ? code : 1000); } catch { } }
  webSocketError(ws) { this.bye(ws); }
  bye(ws) {
    const me = ws.deserializeAttachment(); this.rate.delete(ws); if (!me?.id || me.gone) return;
    const was = this.host || (me.host ? me.id : 0); ws.serializeAttachment({ ...me, gone: true }); this.last.delete(me.id);
    const ps = this.peers(); for (const p of ps) this.json(p.ws, { t: 'out', id: me.id });
    if (ps.length && was === me.id) this.setHost(ps.sort((a, b) => (this.last.get(b.id) || 0) - (this.last.get(a.id) || 0))[0].id);
  }
}
