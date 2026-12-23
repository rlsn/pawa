// node prepare.mjs <folder with a web build>   ->  ./site, ready for wrangler
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib';
const src = path.resolve(process.argv[2] || '../build/web'), out = path.resolve('site');
fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out);
for (const f of fs.readdirSync(src)) if (f !== 'index.wasm') fs.copyFileSync(path.join(src, f), path.join(out, f));
const w = fs.readFileSync(path.join(src, 'index.wasm')), q = +(process.env.BROTLI || 11);
fs.writeFileSync(path.join(out, 'index.wasm.gz'), zlib.gzipSync(w, { level: 9 }));
fs.writeFileSync(path.join(out, 'index.wasm.br'), zlib.brotliCompressSync(w, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: q, [zlib.constants.BROTLI_PARAM_LGWIN]: 24, [zlib.constants.BROTLI_PARAM_SIZE_HINT]: w.length } }));
fs.writeFileSync(path.join(out, '_headers'), '/*\n  Cache-Control: no-cache\n  X-Content-Type-Options: nosniff\n  Referrer-Policy: strict-origin-when-cross-origin\n');
for (const f of fs.readdirSync(out)) { const n = fs.statSync(path.join(out, f)).size; console.log((n / 1024).toFixed(0).padStart(7) + ' KB  ' + f); if (n > 25 * 1024 * 1024) throw new Error(f + ' is over the 25 MB limit'); }
