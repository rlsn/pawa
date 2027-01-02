// Writes down every shader the web build uses, so the page can compile them while the game is still downloading (see warm() in game/web/shell.html).
//   node tools/shaders.js <folder with a web build>     build.sh does it after every export
// Runs the build in a Chrome or Edge without a window ($CHROME, or wherever they usually are) and listens to what the engine compiles: up to
// the title and in a game, at every graphics setting. Three browsers side by side play a part of that each, see _tour() in game/main.gd. The sources are the same on every computer.
// Nothing is drawn meanwhile: what gets compiled is decided before that, and it takes under a minute instead of seven on a CI machine.
// A build without the list works too. It only makes the first visit much slower, so on a CI machine a missing browser is an error.
const fs = require('fs'), os = require('os'), path = require('path'), http = require('http'), { spawn } = require('child_process');
const DIR = path.resolve(process.argv[2] || path.join(__dirname, '../build/web')), OUT = path.join(DIR, 'shaders.json'), CI = !!process.env.CI, LIMIT = 300;
const wait = ms => new Promise(r => setTimeout(r, ms));
/** What the engine makes with every material without ever drawing with it: this game has no sky that is mirrored in things. */
const DEFAULT = /^#define USE_RADIANCE_MAP$/m;

/** The page runs this before anything else. */
function listen() {
  const P = WebGL2RenderingContext.prototype, C = HTMLCanvasElement.prototype, get = C.getContext, src = new WeakMap(), kind = new WeakMap(), parts = new WeakMap(), rec = window.pawaRec = { attrs: null, progs: [] }, nr = new WeakMap(); window.pawaStage = 2; window.pawaFirst = 0;      // a new visitor sees the title at High;
  for (const k of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements', 'blitFramebuffer']) P[k] = () => {};      // nobody looks at the pictures, and without a graphics card they are nearly all of the time
  const on = (k, f) => { const was = P[k]; P[k] = function (...a) { const r = was.apply(this, a); f(r, ...a); return r; }; };
  C.getContext = function (t, a) { if (this.id === 'canvas' && t === 'webgl2') rec.attrs ??= { ...a }; return get.call(this, t, a); };
  on('createShader', (r, t) => kind.set(r, t)); on('shaderSource', (_, s, t) => src.set(s, t));
  on('attachShader', (_, p, s) => parts.set(p, [...parts.get(p) || [], s]));
  // The source-only list cannot describe transform feedback bindings. Godot links these itself.
  const feedback = new WeakSet();
  on('transformFeedbackVaryings', (_, p) => feedback.add(p));
  on('linkProgram', (_, p) => {
    if (feedback.has(p)) return;
    const l = parts.get(p) || [], of = t => src.get(l.find(s => kind.get(s) === t));
    nr.set(p, rec.progs.push([of(P.VERTEX_SHADER), of(P.FRAGMENT_SHADER), 1 << pawaStage | pawaFirst]) - 1);
  });
  on('useProgram', (_, p) => { const q = rec.progs[nr.get(p)]; if (q) { q[2] |= 1 << pawaStage | pawaFirst; q[3] = (q[3] || 0) + 1; } });      // once to set it up, after that to draw with it
}

/** Each program also says when it was used, one bit for each: the title at Low, Medium and High, then a game at Low, Medium and High.
 * 64 is for what has to be ready before a game: whatever turned up at the beginning of any of the three, in more than one of them, or in any region. Only the lake and the photo may come later.
 * 128 is for what nothing was ever drawn with, so the page need not compile it: what the engine makes with every material just in case, and what it only asked for before a game. Anything else that was not drawn may just have been out of sight. Nor what is not Godot's own, which is set up in another way.
 * Nearly all shaders are the same text with a few other lines on top, so each is kept as stretches of one long list of lines: [from, how many, from, how many...]. */
function pack({ attrs, progs }) {
  const lines = [], at = new Map(), texts = [], ids = new Map(), seen = new Map(), out = [];
  const id = t => {
    if (ids.has(t)) return ids.get(t);
    const l = t.split('\n'), runs = [], known = lines.length;
    for (let i = 0; i < l.length;) {
      let from = -1, n = 0; for (const k of at.get(l[i]) || []) { let m = 1; while (i + m < l.length && k + m < known && lines[k + m] === l[i + m]) m++; if (m > n) { n = m; from = k; } }
      if (from < 0) { from = lines.length; n = 1; lines.push(l[i]); }
      if (runs.length && runs.at(-2) + runs.at(-1) === from) runs[runs.length - 1] += n; else runs.push(from, n);
      i += n;
    }
    for (let k = known; k < lines.length; k++) { const p = at.get(lines[k]); if (!p) at.set(lines[k], [k]); else if (p.length < 40) p.push(k); }
    ids.set(t, texts.push(runs) - 1); return texts.length - 1;
  };
  for (const [v, f, when] of progs) { if (!v || !f) continue; const p = [id(v), id(f), when], k = id(v) + ',' + id(f), was = seen.get(k); if (was) was[2] |= when; else { seen.set(k, p); out.push(p); } }
  return { attrs, lines, texts, progs: out };
}
const unpack = d => d.texts.map(r => { const l = []; for (let i = 0; i < r.length; i += 2) l.push(...d.lines.slice(r[i], r[i] + r[i + 1])); return l.join('\n'); });

function browser() {
  const w = [process.env.PROGRAMFILES, process.env['PROGRAMFILES(X86)'], process.env.LOCALAPPDATA].filter(Boolean);
  const l = [process.env.CHROME, ...w.map(d => path.join(d, 'Google/Chrome/Application/chrome.exe')), ...w.map(d => path.join(d, 'Microsoft/Edge/Application/msedge.exe')), '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
    ...['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', 'microsoft-edge'].flatMap(n => (process.env.PATH || '').split(path.delimiter).map(d => path.join(d, n)))];
  return l.find(f => f && fs.existsSync(f));
}

async function record(exe, part) {
  const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
  const server = http.createServer((q, r) => { const f = path.join(DIR, path.basename(new URL(q.url, 'http://x').pathname) || 'index.html'); fs.readFile(f, (e, b) => e ? r.writeHead(404).end() : r.writeHead(200, { 'content-type': TYPES[path.extname(f)] || 'application/octet-stream' }).end(b)); });
  await new Promise(r => server.listen(0, '127.0.0.1', r));
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'pawa-shaders-')), port = path.join(home, 'DevToolsActivePort');
  const p = spawn(exe, ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + home, '--no-first-run', '--mute-audio', '--window-size=640,360', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', ...(CI ? ['--no-sandbox'] : []), 'about:blank'], { stdio: 'ignore', windowsHide: true });
  let ws, gone = null; p.on('error', e => gone = e.message).on('exit', c => gone ??= 'left with code ' + c);
  try {
    for (let i = 0; !fs.existsSync(port) || !fs.readFileSync(port, 'utf8').includes('\n'); i++) { if (gone || i > 300) throw new Error('the browser did not start: ' + gone); await wait(100); }
    const at = 'http://127.0.0.1:' + fs.readFileSync(port, 'utf8').split('\n')[0]; let page; while (!page) { page = (await (await fetch(at + '/json')).json()).find(x => x.type === 'page'); await wait(100); }
    ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r, no) => { ws.onopen = r; ws.onerror = no; });
    let n = 0; const back = {}, bad = [];
    const call = (method, params = {}) => new Promise((r, no) => { back[++n] = [r, no]; ws.send(JSON.stringify({ id: n, method, params })); });
    ws.onmessage = e => { const m = JSON.parse(e.data); if (back[m.id]) { m.error ? back[m.id][1](new Error(m.error.message)) : back[m.id][0](m.result); delete back[m.id]; } if (m.method === 'Runtime.exceptionThrown') bad.push(m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text); };
    ws.onclose = () => { for (const k in back) back[k][1](new Error('the browser closed')); };
    const ask = async s => (await call('Runtime.evaluate', { expression: s, returnByValue: true })).result?.value;
    await call('Page.enable'); await call('Runtime.enable'); await call('Emulation.setFocusEmulationEnabled', { enabled: true });
    await call('Page.addScriptToEvaluateOnNewDocument', { source: `try{localStorage.setItem('pawa_count','off')}catch{};window.PAWA_ARGS=['--','--shaders=${part}'];(${listen})()` });
    await call('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/` });
    for (const end = Date.now() + LIMIT * 1000; !await ask('!!window.pawaToured');) { const b = bad.find(x => !/pointer lock/i.test(x)); if (b) throw new Error(b); if (Date.now() > end) throw new Error(`the game did not get through its tour in ${LIMIT} s, it said "${await ask("document.getElementById('msg').textContent")}"`); await wait(250); }
    return JSON.parse(await ask('JSON.stringify(pawaRec)'));
  } finally {
    if (ws?.readyState === 1) ws.send(JSON.stringify({ id: 1e9, method: 'Browser.close' })); for (let i = 0; i < 30 && gone === null; i++) await wait(100);
    if (gone === null) p.kill(); server.close(); server.closeAllConnections(); try { fs.rmSync(home, { recursive: true, force: true, maxRetries: 5 }); } catch {}
  }
}

async function main() {
  fs.rmSync(OUT, { force: true });      // an old list would be used while we listen
  const exe = browser(), t = Date.now(); if (!exe) { console.error('shaders: no Chrome or Edge found, set CHROME to one. The first visit to this build will be slow.'); return CI ? 1 : 0; }
  const took = [], l = await Promise.all([0, 1, 2].map(n => record(exe, n).finally(() => took[n] = Math.round((Date.now() - t) / 1000)))), rec = { attrs: l[0].attrs, progs: l.flatMap(r => r.progs) }, met = new Map(), key = p => p[0] + '\0' + p[1];
  for (const r of l) for (const k of new Set(r.progs.filter(p => p[2] & 56).map(key))) met.set(k, (met.get(k) || 0) + 1);
  for (const p of rec.progs) if (met.get(key(p)) > 1) p[2] |= 64;
  const drawn = new Set(rec.progs.filter(p => p[3] > 1).map(key)), inGame = new Set(rec.progs.filter(p => p[2] & 56).map(key)); for (const p of rec.progs) if (p[1]?.startsWith('#version 300 es') && !drawn.has(key(p)) && (DEFAULT.test(p[1]) || !inGame.has(key(p)))) p[2] |= 128;
  const d = pack(rec), same = unpack(d);
  if (!d.attrs || d.progs.length < 50) throw new Error(`only ${d.progs.length} shaders heard, something is wrong`);
  const want = new Set(rec.progs.filter(p => p[0] && p[1]).map(p => p[0] + '\0' + p[1])); if (want.size !== d.progs.length || !d.progs.every(([v, f]) => want.has(same[v] + '\0' + same[f]))) throw new Error('the packed list is not what was heard');
  if (process.env.DUMP) fs.writeFileSync(process.env.DUMP, JSON.stringify(rec));
  fs.writeFileSync(OUT, JSON.stringify(d)); console.log(`shaders: ${d.progs.length} programs (${[0, 1, 2, 3, 4, 5].map(n => d.progs.filter(p => p[2] >> n & 1).length).join(' ')}, early at High ${d.progs.filter(p => p[2] & 64 && p[2] & 32).length}, never drawn ${d.progs.filter(p => p[2] & 128).length}) in ${Math.round(fs.statSync(OUT).size / 1024)} KB, ${took.join(' ')} s`); return 0;
}
module.exports = { pack, unpack };
if (require.main === module) main().then(c => process.exit(c), e => { console.error('shaders: ' + e.message); process.exit(1); });
