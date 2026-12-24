// Plays scenes of the real game without a window and judges the whole log: node tools/play.js [--play=bot] <scene>...
// A pair such as rhost+rjoin is played by two games in one room of a private server. --script runs game/tools/<name>.gd instead.
// A scene only passes when it reached its last line, nothing failed, the engine left with code 0 and reported no error on the way.
// Scenes that check nothing themselves are listed as "ran", those that can only be judged by eye or mouse as "skip".
const { spawn } = require('child_process'), path = require('path'), fs = require('fs'), os = require('os');
const root = path.join(__dirname, '..'), pin = path.join(root, '.godot-path');
const godot = process.env.GODOT || (fs.existsSync(pin) ? fs.readFileSync(pin, 'utf8').trim() : 'godot');

/** Every line of a log that means something went wrong. Leaks are warnings to the engine, but not to us. */
const errors = log => log.split(/\r?\n/).filter(l => /^\s*(USER |SCRIPT |SHADER )?ERROR:|Parse Error|^\s*(USER )?WARNING:.*leaked/.test(l));
const tally = l => Object.entries(l.reduce((o, k) => (o[k.trim()] = (o[k.trim()] || 0) + 1, o), {})).sort((a, b) => b[1] - a[1]).map(([k, n]) => `${n} x ${k}`);

/** Why this run does not count, or nothing. */
function verdict({ log, code, late, done }) {
  const why = [];
  if (late) why.push('did not finish in time'); else if (code !== 0) why.push('left with code ' + code);
  if (!done.test(log)) why.push('never reached its last line, or reached it with failures');
  why.push(...log.split(/\r?\n/).filter(l => /^\s*FAIL\b/.test(l)), ...tally(errors(log)));
  return why;
}

function run(args, done, secs) {
  return new Promise(res => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), 'pawa-play-')); let log = '', late = false;
    const p = spawn(godot, ['--headless', '--audio-driver', 'Dummy', '--max-fps', '60', '--path', path.join(root, 'game'), ...args],
      { windowsHide: true, env: { ...process.env, APPDATA: home, LOCALAPPDATA: home, HOME: home, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home } });
    try { os.setPriority(p.pid, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch {}
    const stop = () => { late = true; if (process.platform === 'win32') spawn('taskkill', ['/T', '/F', '/PID', String(p.pid)], { windowsHide: true }); else p.kill('SIGKILL'); };
    let t = setTimeout(stop, secs * 1000);
    for (const s of [p.stdout, p.stderr]) s.setEncoding('utf8').on('data', d => { log += d; if (/Failed to load script "res:\/\/tools\//.test(d)) { clearTimeout(t); t = setTimeout(stop, 2000); } });      // a test that does not compile never ends
    const end = code => { clearTimeout(t); try { fs.rmSync(home, { recursive: true, force: true }); } catch {} res({ log, code, late, done }); };
    p.on('error', e => { log += '\nERROR: ' + e.message; end(-1); }).on('close', end);
  });
}

async function main(argv) {
  const opt = k => argv.find(a => a.startsWith(`--${k}=`))?.slice(k.length + 3), names = argv.filter(a => !a.startsWith('--')), sum = { 'ok  ': 0, 'ran ': 0, skip: 0, FAIL: 0 }, bad = [];
  const play = opt('play') || 'test_play', secs = +(opt('time') || 240), keep = opt('logs');
  if (!names.length) { console.log('which scenes?'); return 2; }
  for (const n of names) {
    const t = Date.now(); let runs, ws = '';
    if (argv.includes('--script')) runs = [run(['-s', `tools/${n}.gd`], /\b0 failures|failures: +0\b/, secs)];
    else {
      const cast = n.split('+'), { server } = cast.length > 1 ? require('../server/server.js') : {};
      if (server) { fs.mkdirSync(path.join(root, 'shots'), { recursive: true }); fs.rmSync(path.join(root, 'shots', 'room.txt'), { force: true }); if (!server.listening) await new Promise(r => server.listen(0, '127.0.0.1', r)); ws = `--ws=ws://127.0.0.1:${server.address().port}/ws`; }
      runs = cast.map(s => run(['--', '--play=' + play, '--scene=' + s, ...(ws ? [ws] : [])], new RegExp(`^BOT DONE scene=${s} fails=0\\b`, 'm'), secs));
    }
    const out = await Promise.all(runs), why = out.flatMap(verdict), all = out.map(o => o.log).join('\n'), count = r => (all.match(r) || []).length;
    if (keep) { fs.mkdirSync(keep, { recursive: true }); fs.writeFileSync(path.join(keep, n + '.log'), all); }
    const good = count(/^ +ok\b/gm), skips = count(/^ +skip\b/gm), as = why.length ? 'FAIL' : good || argv.includes('--script') ? 'ok  ' : skips ? 'skip' : 'ran '; sum[as]++;
    console.log(`${as} ${n}  ${good} checks, ${skips} skipped, ${((Date.now() - t) / 1000).toFixed(0)} s`);
    for (const l of all.split(/\r?\n/)) if (/^\s+skip\b/.test(l)) console.log('    ' + l.trim());
    if (why.length) { bad.push(n); why.slice(0, 20).forEach(l => console.log('     ! ' + l.trim())); if (process.env.CI) console.log(all.slice(-6000)); }
  }
  console.log(`${sum['ok  ']} passed, ${sum['ran ']} ran without an error, ${sum.skip} skipped, ${bad.length} FAILED${bad.length ? ': ' + bad.join(' ') : ''}`);
  return bad.length ? 1 : 0;
}

module.exports = { errors, tally, verdict };
if (require.main === module) main(process.argv.slice(2)).then(c => process.exit(c), e => { console.error(e); process.exit(1); });
