// node prepare.mjs <folder with a web build>   ->  ./site, ready for wrangler
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib';
const src = path.resolve(process.argv[2] || '../build/web'), out = path.resolve('site');
fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out);
for (const f of fs.readdirSync(src)) if (f !== 'index.wasm') fs.copyFileSync(path.join(src, f), path.join(out, f));
// Co-op rooms run on their own server. Delete this line to use the Durable Object rooms in src/worker.js instead.
const ROOMS = 'wss://rooms.pawa.dev/ws';
const page = path.join(out, 'index.html'), html = fs.readFileSync(page, 'utf8'); if (!html.includes('<head>')) throw new Error('no <head> in index.html');
if (typeof ROOMS === 'string') fs.writeFileSync(page, html.replace('<head>', `<head><script>window.PAWA_WS=${JSON.stringify(ROOMS)}</script>`));
const w = fs.readFileSync(path.join(src, 'index.wasm')), q = +(process.env.BROTLI || 11);
fs.writeFileSync(path.join(out, 'index.wasm.gz'), zlib.gzipSync(w, { level: 9 }));
// The engine takes over a minute to compress and only changes with Godot. $WASM_BR names a file that keeps the result. It is only used when it unpacks to this engine.
const kept = process.env.WASM_BR && path.resolve(process.env.WASM_BR), same = f => { try { return zlib.brotliDecompressSync(fs.readFileSync(f)).equals(w); } catch { return false; } };
const br = kept && same(kept) ? fs.readFileSync(kept) : zlib.brotliCompressSync(w, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: q, [zlib.constants.BROTLI_PARAM_LGWIN]: 24, [zlib.constants.BROTLI_PARAM_SIZE_HINT]: w.length } });
fs.writeFileSync(path.join(out, 'index.wasm.br'), br); if (kept) { fs.mkdirSync(path.dirname(kept), { recursive: true }); fs.writeFileSync(kept, br); }
fs.writeFileSync(path.join(out, '_headers'), '/*\n  Cache-Control: no-cache\n  X-Content-Type-Options: nosniff\n  Referrer-Policy: strict-origin-when-cross-origin\n');
for (const f of fs.readdirSync(out)) { const n = fs.statSync(path.join(out, f)).size; console.log((n / 1024).toFixed(0).padStart(7) + ' KB  ' + f); if (n > 25 * 1024 * 1024) throw new Error(f + ' is over the 25 MB limit'); }
