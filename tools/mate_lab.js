// Is the game more fun with a mate? Plays real fights without a window, with somebody who plays like a person, and sums them up. See game/tools/mate_lab.gd.
//   node tools/mate_lab.js run <set> [--out=shots/lab/<set>.jsonl] [--jobs=2] [--seeds=6] [--skills=new,normal,good] [--only=boss] [--with=key:value,...]
//       sets: base (everything), quick (a little of everything), hidden (the bosses that nobody has to beat), afk (somebody who does nothing, and lets the mate do it), bosses (three bosses, twice each, alone and with every role: always the same fights, about ten minutes), mate (six bosses and groups of monsters, alone and with every role, with and without its cola, about an hour), cast (all eleven bosses twice, alone and with every role, an hour and a half), or a file with a JSON list of fights. What the file already has is not played again.
//   node tools/mate_lab.js one '{"do":"boss","boss":"hoa","lv":0,"skill":"normal","seed":3}'      one fight by itself. With "trace":1 it tells what hits them (add --log=1)
//   node tools/mate_lab.js again <file> '<part of its key>' [--trace=1]      a fight out of a file once more, with all that was played before it in the same game: only that comes out the same to the last digit
//   node tools/mate_lab.js sum <file> [<file to compare with>] [--by=do,lv,skill]                 a table, or how much the first one differs from the same fights in the second one
//   node tools/mate_lab.js mates <file> [<older file>]                                             what a mate changes, next to the same fights alone in that file, and how that was in the older one
//   node tools/mate_lab.js safe <file> [--by=do,skill,mate]                                       whether a mate keeps people alive: health lost, falls, defeats, time on the ground
//   node tools/mate_lab.js net                                                                     how much more a room has to hear because of a mate
//   node tools/mate_lab.js nags <file>                                                              what the mate does that gets on somebody's nerves, how often, and in which fights to look for it
//   node tools/mate_lab.js builds <output of tools/balance.gd --show=1>                           makes game/tools/mate_lab_builds.txt, tries each of them for 35 seconds on a boss, and keeps those that work in practice
// --game=<folder> plays a copy of the game instead of this one. GODOT is the engine. Never more than two of them at once, at low priority: somebody may be using this computer.
const { spawn } = require('child_process'), path = require('path'), fs = require('fs'), os = require('os');
const root = path.join(__dirname, '..'), pin = path.join(root, '.godot-path'), godot = process.env.GODOT || (fs.existsSync(pin) ? fs.readFileSync(pin, 'utf8').trim() : 'godot');
const argv = process.argv.slice(2), opt = (k, d) => argv.find(a => a.startsWith(`--${k}=`))?.slice(k.length + 3) ?? d, words = argv.filter(a => !a.startsWith('--'));
const { errors } = require('./play.js');

const BOSSES = ['hoa', 'hermit', 'oldgrowth', 'headhunter', 'gridlock', 'innerpeace', 'meltdown', 'abszero', 'burnrate', 'bluescreen', 'algorithm'], SKILLS = ['new', 'normal', 'good'];
const range = n => Array.from({ length: n }, (_, i) => i);
/** What is played: a list of fights for one skill, each as often as it needs. n: seeds. */
function fights(set, n) {
  const l = [], add = (o, k = n) => range(k).forEach(i => l.push({ ...o, seed: i + 1 })), few = Math.max(Math.ceil(n / 2), 1);
  if (set === 'bosses') { for (const seed of [1, 2]) for (const [boss, lv] of [['hermit', 1], ['gridlock', 4], ['burnrate', 8]]) for (const m of [{}, { mate: 'damage' }, { mate: 'guard' }, { mate: 'support' }]) l.push({ do: 'boss', boss, lv, seed, most: 300, ...m }); return l; }
  if (set === 'cast') { BOSSES.forEach((boss, lv) => { for (const seed of [1, 2]) { l.push({ do: 'boss', boss, lv, seed, most: 300 }); for (const mate of ['support', 'guard', 'damage']) for (const cola of mate === 'damage' ? [1] : [1, 0]) l.push({ do: 'boss', boss, lv, seed, most: 300, mate, over: { cola } }); } }); return l; }
  if (set === 'mate') {
    const all = o => { l.push(o); for (const mate of ['support', 'guard', 'damage']) for (const cola of [1, 0]) l.push({ ...o, mate, over: { cola } }); };
    for (const seed of [1, 2]) for (const [boss, lv] of [['hermit', 1], ['headhunter', 3], ['gridlock', 4], ['innerpeace', 5], ['burnrate', 8], ['algorithm', 10]]) all({ do: 'boss', boss, lv, seed, most: 300 });
    for (const seed of [1, 2, 3, 4, 5]) for (const lv of [1, 3, 6, 8]) all({ do: 'pack', lv, seed });
    return l;
  }
  if (set === 'afk') { for (const o of [{ do: 'pack', lv: 1 }, { do: 'pack', lv: 4 }, { do: 'pack', lv: 8 }, { do: 'camp', r: 2, lv: 4 }, { do: 'wave', w: 7 }, { do: 'wave', w: 17 }]) for (const mate of ['damage', 'guard', 'support']) add({ ...o, mate }, few); for (const mate of ['damage', 'guard', 'support']) for (const [boss, lv] of [['hermit', 1], ['gridlock', 4]]) add({ do: 'boss', boss, lv, most: 420, mate }, 1); return l; }
  if (set === 'hidden') { for (const [boss, lv] of [['terms', 12], ['legacy', 12], ['deepfake', 12], ['claude', 14]]) add({ do: 'boss', boss, lv }); return l; }
  for (const lv of set === 'quick' ? [2, 8] : [0, 2, 4, 6, 8, 10]) add({ do: 'pack', lv });
  for (const [r, lv] of set === 'quick' ? [[2, 6]] : [[1, 2], [1, 6], [2, 5], [2, 8], [3, 7], [3, 10]]) add({ do: 'elite', r, lv });
  BOSSES.forEach((boss, lv) => { if (set !== 'quick' || [1, 5, 10].includes(lv)) add({ do: 'boss', boss, lv }, few); });
  for (const [r, lv] of set === 'quick' ? [[2, 4]] : [[1, 2], [2, 4], [3, 6], [4, 6]]) add({ do: 'camp', r, lv });
  for (const goal of ['hold', 'hunt', 'guard']) for (const w of set === 'quick' ? [17] : [7, 17, 27]) add({ do: 'wave', w, goal });
  for (const w of set === 'quick' ? [16] : [1, 6, 11, 16, 21, 26, 31, 41]) add({ do: 'wave', w });
  return l;
}
const key = q => ['do', 'lv', 'r', 'boss', 'w', 'goal', 'skill', 'seed', 'mate', 'part', 'weigh', 'weighboss', 'order', 'less', 'force'].filter(k => q[k] !== undefined).map(k => k + q[k]).join(' ') + (q.over ? ' ' + JSON.stringify(q.over) : '');
const read = f => fs.existsSync(f) ? fs.readFileSync(f, 'utf8').split('\n').filter(Boolean).map(JSON.parse) : [];

/** Plays these fights in one game. Calls back with each result, resolves with the log. */
function play(list, each, more = [], heard = () => {}) {
  return new Promise(res => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), 'pawa-lab-')), plan = path.join(home, 'plan.json'); fs.writeFileSync(plan, JSON.stringify(list)); let log = '', rest = '', t;
    const p = spawn(godot, ['--headless', '--audio-driver', 'Dummy', '--fixed-fps', '60', '--path', opt('game', path.join(root, 'game')), '--', '--play=mate_lab', '--plan=' + plan, ...more],
      { windowsHide: true, env: { ...process.env, APPDATA: home, LOCALAPPDATA: home, HOME: home, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home } });
    const stop = () => { log += '\nERROR: stopped'; if (process.platform === 'win32') spawn('taskkill', ['/T', '/F', '/PID', String(p.pid)], { windowsHide: true }); else p.kill('SIGKILL'); }, alive = () => { clearTimeout(t); t = setTimeout(stop, 600e3); };
    try { os.setPriority(p.pid, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch {}
    alive();
    for (const s of [p.stdout, p.stderr]) s.setEncoding('utf8').on('data', d => { alive(); log += d; if (/Failed to load script "res:\/\/tools\//.test(d)) setTimeout(stop, 1500); if (s !== p.stdout) return; rest += d; const l = rest.split('\n'); rest = l.pop(); for (const x of l) if (x.startsWith('LAB {')) each(JSON.parse(x.slice(4))); else if (x.startsWith('LAB ROOM ')) heard(x.slice(9).trim()); else if (/^LAB NONE/.test(x)) console.log(x.trim()); });
    p.on('error', e => { log += '\nERROR: ' + e.message; }).on('close', code => { clearTimeout(t); try { fs.rmSync(home, { recursive: true, force: true }); } catch {} res({ log, code }); });
  });
}

async function run(set) {
  const out = path.resolve(opt('out', path.join(root, 'shots', 'lab', path.basename(set, '.json') + '.jsonl'))), n = +opt('seeds', set === 'quick' ? 2 : 6), more = Object.fromEntries((opt('with', '') || '').split(',').filter(Boolean).map(x => { const [k, v] = x.split(':'); return [k, isNaN(v) ? v : +v]; }));
  fs.mkdirSync(path.dirname(out), { recursive: true });
  let list = fs.existsSync(set) ? JSON.parse(fs.readFileSync(set, 'utf8')) : opt('skills', ['bosses', 'mate', 'cast'].includes(set) ? 'normal' : set === 'afk' ? 'afk' : SKILLS.join()).split(',').flatMap(skill => fights(set, n).map(q => ({ ...q, skill, ...more })));
  const only = opt('only'); if (only) list = list.filter(q => only.split(',').some(o => key(q).includes(o)));
  const had = new Set(read(out).map(key)); list = list.filter(q => !had.has(key(q))); const all = list.length, t0 = Date.now(); let done = 0, games = read(out + '.games').length; const bad = {};
  console.log(`${all} fights, ${had.size} there already -> ${out}`);
  const jobs = Math.min(+opt('jobs', 2), 2), batch = Math.min(24, Math.ceil(all / jobs));      // what is in one batch changes the fights a little, so a set is always cut the same way
  const one = async () => {
    while (list.length) {
      const some = list.splice(0, batch), left = new Set(some.map(key));      // a new game now and then: nothing piles up, and a crash costs little
      const game = games++; fs.appendFileSync(out + '.games', JSON.stringify({ game, list: some }) + '\n');
      const { log, code } = await play(some, q => { q.game = game; fs.appendFileSync(out, JSON.stringify(q) + '\n'); left.delete(key(q)); if (++done % 20 === 0) console.log(`${done}/${all}  ${((Date.now() - t0) / 60e3).toFixed(1)} min`); });
      for (const e of errors(log)) bad[e.trim()] = (bad[e.trim()] || 0) + 1;
      if (code !== 0 || !/^LAB DONE/m.test(log)) { console.log(`a game ended early (${code}), ${left.size} fights missing\n` + log.slice(-1500)); }
    }
  };
  await Promise.all(range(jobs).map(one));
  for (const [e, c] of Object.entries(bad).sort((a, b) => b[1] - a[1]).slice(0, 12)) console.log(`  ${c} x ${e}`);
  console.log(`${done} played in ${((Date.now() - t0) / 60e3).toFixed(1)} min`);
}

/** How long it takes, or would have taken: a boss that was still there when they gave up goes on at the same rate. */
const took = q => q.left > 0.02 && q.left < 0.98 ? q.t / (1 - q.left) : q.t;
const mean = l => l.length ? l.reduce((a, b) => a + b, 0) / l.length : NaN, mid = l => { l = [...l].sort((a, b) => a - b); return l.length ? (l[(l.length - 1) >> 1] + l[l.length >> 1]) / 2 : NaN; };
/** What a list of fights says. Rates are of all of them together, so that a long one counts for more. */
function tell(l) {
  const sum = f => l.reduce((a, q) => a + (f(q) || 0), 0), min = sum(q => q.t) / 60;
  return { n: l.length, win: mean(l.map(q => +q.win)), clean: mean(l.map(q => +(q.win && q.wipes === 0 && !q.missed))), t: mid(l.map(took)), falls: sum(q => q.falls * took(q) / q.t) / l.length, fallsMin: sum(q => q.falls) / min, took: sum(q => q.took) / l.length, tookMin: sum(q => q.took) / min,
    share: sum(q => q.share * q.dealt) / Math.max(sum(q => q.dealt), 1), lands: mean(l.map(q => q.lands)), goldMin: sum(q => q.gold) / min, modsMin: sum(q => q.mods + q.pots) / min, gold: sum(q => q.gold) / l.length, phys: mean(l.map(q => q.phys)) };
}
const HEAD = { n: [0, '场'], win: [2, '打赢'], clean: [2, '一次没倒'], t: [0, '秒(中位)'], falls: [2, '倒下/场'], fallsMin: [2, '倒下/分'], took: [2, '掉血(条)/场'], tookMin: [2, '掉血/分'], share: [2, '玩家占比'], lands: [2, '命中率'], goldMin: [1, '金币/分'], modsMin: [2, '掉落/分'], phys: [1, 'ms/帧'] };
function group(l, by) { const m = new Map(); for (const q of l) { const k = by.map(b => q[b] ?? '').join(' ').replace(/\s+/g, ' ').trim(); if (!m.has(k)) m.set(k, []); m.get(k).push(q); } return m; }
function table(l, by) {
  const rows = [...group(l, by)].map(([k, v]) => [k, tell(v)]); console.log(['| ' + by.join(' '), ...Object.values(HEAD).map(h => h[1])].join(' | ') + ' |'); console.log('|' + '---|'.repeat(Object.keys(HEAD).length + 1));
  for (const [k, v] of rows) console.log(['| ' + k, ...Object.entries(HEAD).map(([h, [d]]) => v[h].toFixed(d))].join(' | ') + ' |');
}

const own = o => { const { cola, ...rest } = o || {}; return Object.keys(rest).length ? rest : undefined; };      // what is about the person and not about the mate
const alone = q => key({ ...q, mate: undefined, part: undefined, weigh: undefined, weighboss: undefined, order: undefined, less: undefined, over: own(q.over) });
/** The same fights with and without a mate. Everything is a difference within pairs, and the range is where it lies nineteen times out of twenty (a thousand draws of the pairs). */
function against(l, base, by) {
  const was = new Map(base.map(q => [key(q), q])), pairs = l.map(q => [q, was.get(alone(q))]).filter(p => p[1]); let sd = 1; const rnd = () => (sd = sd * 48271 % 2147483647) / 2147483647;
  const range95 = (ps, f) => { const all = Array.from({ length: 1000 }, () => f(ps.map(() => ps[Math.floor(rnd() * ps.length)]))).sort((x, y) => x - y); return [f(ps), all[25], all[974]]; };
  const time = ps => Math.exp(mean(ps.map(([q, p]) => Math.log(Math.max(took(q), 1) / Math.max(took(p), 1))))), fell = q => q.falls * took(q) / q.t, falls = ps => ps.reduce((n, p) => n + fell(p[0]), 0) / Math.max(ps.reduce((n, p) => n + fell(p[1]), 0), 0.5), sum = (ps, f, i = 0) => ps.reduce((n, p) => n + (f(p[i]) || 0), 0);
  const cols = { '场': ps => ps.length, '时间比': ps => span(range95(ps, time)), '倒下比': ps => span(range95(ps, falls)), '玩家占比': ps => (sum(ps, q => q.share * q.dealt) / sum(ps, q => q.dealt)).toFixed(2), '一次没倒': ps => mean(ps.map(p => +(p[1].win && !p[1].falls))).toFixed(2) + ' → ' + mean(ps.map(p => +(p[0].win && !p[0].falls))).toFixed(2), '团灭/场': ps => (sum(ps, q => q.wipes, 1) / ps.length).toFixed(2) + ' → ' + (sum(ps, q => q.wipes) / ps.length).toFixed(2),
    '被救/倒下': ps => `${sum(ps, q => q.saved)}/${sum(ps, q => q.falls)}`, '队友倒下/场': ps => (sum(ps, q => q.mfalls) / ps.length).toFixed(2), '金币比': ps => (sum(ps, q => q.gold) / Math.max(sum(ps, q => q.gold, 1), 1)).toFixed(2) };
  const span = r => `${r[0].toFixed(2)} (${r[1].toFixed(2)}–${r[2].toFixed(2)})`; console.log('| ' + by.join(' ') + ' | ' + Object.keys(cols).join(' | ') + ' |\n|' + '---|'.repeat(Object.keys(cols).length + 1));
  const g = new Map(); for (const p of pairs) { const k = by.map(b => p[0][b] ?? '').join(' ').replace(/\s+/g, ' ').trim(); if (!g.has(k)) g.set(k, []); g.get(k).push(p); }
  for (const [k, ps] of g) console.log('| ' + k + ' | ' + Object.values(cols).map(f => f(ps)).join(' | ') + ' |');
}
/** What a mate changes. Alone somebody who has lost is up again at once, with a mate they lie there and wait, so only the time on their feet is compared. And a fight that was
    given up counts for as much of it as was done: losing ten times on the way to half a boss is losing twenty times for a whole one. */
const onFeet = q => q.t - (q.lying ?? (q.helpt || 0) + 1.5 * q.wipes), done = q => q.do === 'boss' ? Math.max(1 - (q.left || 0), 0.02) : q.win ? 1 : Math.min(Math.max(q.kills / (q.n || (q.do === 'elite' ? 3 : 5)), 0.1), 0.95);
function mates(l) {
  const base = new Map(l.filter(q => !q.mate).map(q => [key(q), q])), g = new Map(), rows = [];
  for (const q of l) { const p = q.mate && base.get(alone(q)); if (!p) continue; const k = [q.do, q.skill + (q.force ? ' x' + q.force : ''), q.mate + (q.less ? ' -' + q.less : ''), q.part ?? '', (q.do === 'boss' ? q.weighboss : q.weigh) ?? q.weigh ?? ''].join(' | '); if (!g.has(k)) g.set(k, []); g.get(k).push([q, p]); }
  for (const [k, ps] of [...g].sort(([a], [b]) => a < b ? -1 : 1)) {
    const sum = (f, i = 0) => ps.reduce((n, p) => n + (f(p[i]) || 0), 0), per = (f, i) => sum(f, i) / sum(done, i), all = sum(q => q.dealt);
    rows.push([k, { n: ps.length, time: Math.exp(mean(ps.map(([q, p]) => Math.log(onFeet(q) / done(q) / (onFeet(p) / done(p)))))), share: sum(q => q.share * q.dealt) / all, falls: [per(q => q.falls, 1), per(q => q.falls, 0)], wipes: [per(q => q.wipes, 1), per(q => q.wipes, 0)], saved: [sum(q => q.saved), sum(q => q.falls)], mfalls: per(q => q.mfalls, 0), saves: sum(q => q.saves), red: sum(q => q.mred) / sum(q => q.t) * 60 }]);
  }
  return new Map(rows);
}
function mateTable(l, old) {
  const now = mates(l), was = old && mates(old), f = v => v.toFixed(2), arrow = v => v[0].toFixed(1) + ' → ' + v[1].toFixed(1), before = (k, t) => was?.has(k) ? ` (旧 ${t(was.get(k))})` : '';
  const cols = [['场', v => String(v.n)], ['用时比', v => f(v.time)], ['玩家占比', v => f(v.share)], ['倒下/打完一次 单人→有队友', v => arrow(v.falls)], ['团灭/打完一次', v => arrow(v.wipes)], ['被救/倒下', v => v.saved.join('/')], ['队友倒下/打完一次', v => v.mfalls.toFixed(1)], ['队友被扶起', v => String(v.saves)], ['站危险区 秒/分', v => v.red.toFixed(1)]];
  console.log('| 场景 | 玩家 | 队友 | 输出比例 | 权重 | ' + cols.map(c => c[0]).join(' | ') + ' |\n|' + '---|'.repeat(cols.length + 5)); for (const [k, v] of now) console.log('| ' + k + ' | ' + cols.map(([, t]) => t(v) + before(k, t)).join(' | ') + ' |');
}
/** Is somebody safer with a mate? Falls alone do not say: whoever is picked up can fall again. So next to them how much health goes in a minute on their feet, how often everybody is
    down, which ends a real run, and how long they lie there. By fights, with the range in which it lies nineteen times out of twenty. Alone nobody lies about here: they begin again. */
function safe(l, by) {
  const base = new Map(l.filter(q => !q.mate).map(q => [key(q), q])), g = new Map(); let sd = 11; const rnd = () => (sd = sd * 48271 % 2147483647) / 2147483647;
  for (const q of l) { const p = q.mate && base.get(alone(q)); if (!p) continue; const k = by.map(b => b === 'mate' ? q.mate + (q.less ? ' -' + q.less : '') : b === 'cola' ? (q.over?.cola === 0 ? 'no cola' : 'cola') : q[b] ?? '').join(' ').replace(/\s+/g, ' ').trim(); if (!g.has(k)) g.set(k, []); g.get(k).push([q, p]); }
  const ratio = (ps, f, w) => { const r = x => x.reduce((n, p) => n + f(p[0]), 0) / x.reduce((n, p) => n + w(p[0]), 0) / Math.max(x.reduce((n, p) => n + f(p[1]), 0) / x.reduce((n, p) => n + w(p[1]), 0), 1e-9), all = Array.from({ length: 2000 }, () => r(ps.map(() => ps[Math.floor(rnd() * ps.length)]))).sort((a, b) => a - b); return `${r(ps).toFixed(2)} (${all[50].toFixed(2)}–${all[1949].toFixed(2)})`; };
  const per = (ps, f, w, i) => (ps.reduce((n, p) => n + f(p[i]), 0) / ps.reduce((n, p) => n + w(p[i]), 0)).toFixed(2), feet = q => onFeet(q) / 60;
  console.log('有队友 ÷ 单人，小于 1 是更安全，括号里是 95% 区间\n| ' + by.join(' ') + ' | 场 | 掉血/站立分钟 | 倒下/站立分钟 | 团灭/打完一次 | 团灭 单人→有队友 | 躺地 秒/次 | 躺地占全场 | 被救/倒下 | 没团灭过就打赢 单人→有队友 |\n|' + '---|'.repeat(9));
  for (const [k, ps] of g) { const sum = f => ps.reduce((n, p) => n + (f(p[0]) || 0), 0), clean = i => ps.filter(p => p[i].win && !p[i].wipes && !p[i].missed).length;
    console.log(['| ' + k, ps.length, ratio(ps, q => q.took, feet), ratio(ps, q => q.falls, feet), ratio(ps, q => q.wipes, done), per(ps, q => q.wipes, done, 1) + ' → ' + per(ps, q => q.wipes, done, 0), (sum(q => q.lying) / Math.max(sum(q => q.falls), 1)).toFixed(1), (100 * sum(q => q.lying) / sum(q => q.t)).toFixed(0) + '%', sum(q => q.saved) + '/' + sum(q => q.falls), clean(1) + ' → ' + clean(0)].join(' | ') + ' |'); }
}
/** What a teammate does that gets on somebody's nerves: how often in an hour of fighting, or how much of the time, and where to see the worst case. */
const NAGS = { mcarried: ['被传送（跟丢）', '次'], mstuck: ['走不动', '秒'], mred: ['站在危险区', '秒'], nohelp: ['该救不救', '秒'], mblock: ['挡在准星前', '秒'], mturns: ['来回抖动', '次'], mfalls: ['倒下', '次'] };
function nags(l) {
  l = l.filter(q => q.mate); if (!l.length) return console.log('no fights with a mate in there'); const h = l.reduce((n, q) => n + q.t, 0) / 3600; console.log(`${l.length} 场，${h.toFixed(1)} 小时，队友平均每步 ${mean(l.map(q => q.mms)).toFixed(3)} ms\n\n| 行为 | 每小时 | 最严重的一场 |\n|---|---|---|`);
  for (const [k, [n, u]] of Object.entries(NAGS)) { const w = l.reduce((a, q) => (q[k] || 0) > (a[k] || 0) ? q : a, l[0]); console.log(`| ${n} | ${(l.reduce((a, q) => a + (q[k] || 0), 0) / h).toFixed(1)} ${u} | ${w[k]} ${u}：\`${key(w)}\` |`); }
}

const ON = { 0: 'hoa', 2: 'oldgrowth', 4: 'headhunter', 6: 'innerpeace', 8: 'burnrate', 10: 'algorithm' };      // a boss for the builds of each level, one that can be hit
/** The forecast of a build counts every shot as a hit. What comes out of it in a real fight, as a share of that, is kept as "real": the lab makes all of them equally strong by it. */
async function builds(file) {
  const out = path.join(root, 'game', 'tools', 'mate_lab_builds.txt'), l = fs.readFileSync(file, 'utf8').split(/\r?\n/).filter(x => x.startsWith('BUILD ')).map(x => JSON.parse(x.slice(6)));
  const trim = p => { const q = { ...p }; for (const k of ['delay', 'rech', 'mana', 'regen', 'speed', 'spread']) if (typeof q[k] === 'number') q[k] = +q[k].toFixed(3); return q; };
  let kept = l.map(q => ({ skill: q.skill, lv: q.lv, real: 0.85, ps: q.ps.map(([pot, slots]) => [trim(pot), slots]) })); const save = () => fs.writeFileSync(out, kept.map(q => JSON.stringify(q)).join('\n') + '\n'); save();
  const list = [...group(kept, ['skill', 'lv']).values()].flatMap(g => g.map((q, i) => ({ do: 'boss', boss: ON[q.lv], lv: BOSSES.indexOf(ON[q.lv]), seed: i + 1, skill: 'normal', most: 35, over: { tier: q.skill, bank: q.lv, sway: 1.5, eyes: 14, see: 1 } }))), got = [], had = opt('tried') ? read(opt('tried')) : [];
  if (!had.length) await Promise.all([0, 1].map(async k => { for (let i = k; i * 27 < list.length; i += 2) await play(list.slice(i * 27, i * 27 + 27), q => got.push(q)); }));
  for (const q of got.concat(had)) { const g = kept.filter(x => x.skill === q.over.tier && x.lv === q.over.bank)[q.seed - 1]; if (g) g.real = +q.lands.toFixed(2); }
  const n = kept.length; kept = kept.filter(q => q.real >= 0.45); save(); console.log(`${kept.length} of ${n} builds -> ${out}`);
}
async function net() {
  const { server } = require('../server/server.js'); await new Promise(r => server.listen(0, '127.0.0.1', r)); const url = `ws://127.0.0.1:${server.address().port}/ws`; let guest;
  const list = [[1, 'damage'], [4, 'support'], [8, 'damage']], { version } = { version: fs.readFileSync(path.join(root, 'game', 'project.godot'), 'utf8').match(/config\/version="([^"]*)"/)?.[1] };
  for (const [lv, mate] of list) {
    const { log } = await play([{ do: 'net', lv, mate, seed: 1, skill: 'normal' }], q => console.log(JSON.stringify(q)), ['--ws=' + url], room => { guest = new WebSocket(url); guest.onmessage = e => { if (typeof e.data === 'string') { const m = JSON.parse(e.data); if (['error', 'locked'].includes(m.t)) console.log('the guest is not let in:', e.data); } }; guest.onopen = () => guest.send(JSON.stringify({ t: 'join', room, name: 'Ear', color: 1, v: 1, ver: version, key: 'lab' })); });
    guest?.close(); errors(log).slice(0, 5).forEach(e => console.log(e)); if (!/LAB DONE/.test(log)) console.log(log.slice(-800));
  }
  server.close(); process.exit(0);
}

async function main() {
  const [what, a, b] = words, by = opt('by', 'do,lv,r,boss,w,goal,skill').split(',');
  if (what === 'run') return run(a || 'quick');
  if (what === 'one') { const { log } = await play([JSON.parse(a)], q => console.log(JSON.stringify(q, null, 1))); if (opt('log')) console.log(log); else errors(log).slice(0, 10).forEach(e => console.log(e)); return; }
  if (what === 'again') {
    const was = read(a).find(q => key(q).includes(b)); if (!was) return console.log('no such fight'); const l = read(a + '.games').find(g => g.game === was.game).list, i = l.findIndex(q => key(q) === key(was)); if (opt('trace')) l[i].trace = 1;
    const { log } = await play(l.slice(0, i + 1), q => { if (key(q) === key(was)) console.log(JSON.stringify(q)); }); console.log(JSON.stringify(was)); if (opt('trace')) console.log(log.split(/\r?\n/).filter(x => /^(HIT|AT|MATE) /.test(x)).join('\n')); return;
  }
  if (what === 'net') return net();
  if (what === 'builds') return builds(a);
  if (what === 'mates') return mateTable(read(a), b && read(b));
  if (what === 'safe') return safe(read(a), opt('by', 'do,skill,mate').split(','));
  if (what === 'nags') return nags(read(a));
  if (what === 'sum') { const l = read(a); if (b) return against(l, read(b), by); return table(l, by); }
  console.log(fs.readFileSync(__filename, 'utf8').split('\n').filter(x => x.startsWith('//')).join('\n'));
}
module.exports = { play, fights, key, read, tell, group, mean, mid };
if (require.main === module) main().catch(e => { console.error(e); process.exit(1); });
