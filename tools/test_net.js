// Two players in one room, both without a window: node tools/test_net.js [godot]
// Starts a server and two games, tells each what to do and compares what they see.
const { spawn } = require('child_process'), http = require('http'), path = require('path'), fs = require('fs'), os = require('os');
const { server } = require('../server/server.js'), { errors, tally } = require('./play.js');
const root = path.join(__dirname, '..'), godot = process.argv[2] || process.env.GODOT || 'godot', only = process.argv[3];
const sleep = ms => new Promise(r => setTimeout(r, ms));
let fails = 0; const check = (name, ok, more = '') => { console.log((ok ? '  ok   ' : '  FAIL ') + name + (ok ? '' : '  ' + JSON.stringify(more))); if (!ok) fails++; };
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const SLOW = Number(process.env.SLOW || 1);      // a computer that takes a minute to make a world: SLOW=3
const until = async (f, ms = 12000) => { ms *= SLOW; const t = Date.now(); let v; while (Date.now() - t < ms) { v = await f(); if (v) return v; await sleep(250); } return v; };

const socks = new Set(); server.on('connection', s => { socks.add(s); s.on('close', () => socks.delete(s)); });
class Player {
  constructor(name) {
    this.name = name; this.log = ''; this.said = [];
    this.ctl = http.createServer((q, r) => { let b = ''; q.on('data', d => b += d).on('end', () => { const done = this.done; this.done = null; if (done) done(JSON.parse(b)[0]); this.waiting = r; this.ready?.(); }); });
    this.up = new Promise(r => this.ready = r);
  }
  async start(ws) {
    await new Promise(r => this.ctl.listen(0, '127.0.0.1', r)); const home = fs.mkdtempSync(path.join(os.tmpdir(), 'pawa-net-'));
    this.p = spawn(godot, ['--headless', '--audio-driver', 'Dummy', '--max-fps', '60', '--path', path.join(root, 'game'), '--', '--play=test_net', '--scene=net', '--lang=en', '--ws=' + ws, '--ctl=http://127.0.0.1:' + this.ctl.address().port + '/'],
      { windowsHide: true, env: { ...process.env, APPDATA: home, LOCALAPPDATA: home, HOME: home, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home } });
    for (const s of [this.p.stdout, this.p.stderr]) s.on('data', d => this.log += d);
    this.home = home; await Promise.race([this.up, sleep(60000 * SLOW).then(() => { throw Error(this.name + ' did not start\n' + this.log); })]);
  }
  do(...m) {
    return new Promise((res, rej) => { const t = setTimeout(() => rej(Error(this.name + ' never finished ' + m[0] + '\n' + this.log.slice(-3000))), 45000 * SLOW); this.done = v => { clearTimeout(t); res(v); }; const w = this.waiting; this.waiting = null; w.end(JSON.stringify(m)); });
  }
  async stop() { this.waiting?.end('["end"]'); await Promise.race([new Promise(r => this.p.once('close', r)), sleep(8000)]); if (process.platform === 'win32' && this.p.exitCode === null) spawn('taskkill', ['/T', '/F', '/PID', String(this.p.pid)], { windowsHide: true }); else this.p.kill(); this.ctl.close(); try { fs.rmSync(this.home, { recursive: true, force: true }); } catch {} }
}

const A = new Player('A'), B = new Player('B'); let code;
const see = async () => { const [a, b] = await Promise.all([A.do('see'), B.do('see')]); A.said.push(...a.said); B.said.push(...b.said); return { a, b }; };
const agree = async (what, f, ms) => { let s; await until(async () => { s = await see(); return f(s.a, s.b); }, ms); check(what, f(s.a, s.b), s); return s; };
const cut = who => { for (const s of socks) if (s.remotePort === who.port) s.destroy(); };
const newest = async (who, f) => { const before = new Set([...socks].map(s => s.remotePort)); const v = await f(); who.port = [...socks].map(s => s.remotePort).find(p => !before.has(p)); return v; };
const ids = (a, b) => same(a.ids, b.ids);

const scenes = {
  async joining() {
    await A.do('down', 'hermit');
    await A.do('boss', 'oldgrowth'); await A.do('spawn', 3); await A.do('weather', 0.8, 'storm'); await A.do('hurt_boss', 0.4); await A.do('step_boss');
    await newest(B, () => B.do('join', code));
    const s = await agree('N1 N4 someone who joins in phase two sees the same fight', (a, b) => ids(a, b) && a.boss.phase === 2 && b.boss.phase === 2 && same(a.boss.arena, b.boss.arena) && Math.abs(a.boss.hp - b.boss.hp) < 0.02);
    check('N3 the same hour and the same weather', Math.abs(s.a.tod - s.b.tod) < 0.02 && s.b.rain === 'storm', [s.a.tod, s.b.tod, s.b.rain]);
    check('someone who comes late has the HP for the boss that is down already', s.b.gifts === 1 && s.b.hp === 125, [s.b.gifts, s.b.hp]);
    check('N7 the newcomer is told whose world this is', B.said.some(t => t.includes('Hosty hosts this world')), B.said);
    check('and gets what the boss they never saw would have brought: modules, a potential, coins and its perk', same(s.b.made, ['hermit']) && s.b.owed === 1 && s.b.pots >= 1 && s.b.bag >= 10 && B.said.some(t => t.includes('perks to choose ×1')), [s.b.made, s.b.owed, s.b.pots, s.b.bag]);
  },
  async losses() {
    const gone = await B.do('forget_one'); await agree('N2 a monster whose arrival was lost shows up again', (a, b) => ids(a, b) && b.ids.includes(gone), 9000);
    await B.do('ghost'); await agree('N2 a monster whose death was lost goes away', ids, 9000);
  },
  async chests() {
    const id = await A.do('poi', 'chest', 0); await B.do('poi', 'chest', 0); await sleep(400);
    await Promise.all([A.do('use', id, 1), B.do('use', id, 3)]);
    const s = await agree('N3 two people pay for one chest, each once', (a, b) => a.gold < 1000 && Math.abs(a.gold - b.gold) < 8 && a.owing + b.owing === 0);
    check('N3 it is open for each of them, and for nobody else', s.a.boxes.includes(String(id)) && s.b.boxes.includes(String(id)) && !(String(id) in s.a.open) && !(String(id) in s.b.open), [s.a.boxes, s.b.boxes, s.a.open, s.b.open]);
    check('a full private pile each', s.a.mine.length && s.b.mine.length && !s.a.mine.some(k => s.b.mine.includes(k)) && !s.a.ground.length && !s.b.ground.length, [s.a.mine, s.b.mine]);
    const item = s.a.mine[0];
    check('even with its id a guest cannot claim a private item', !(await B.do('claim', item)));
    const next = await B.do('see');
    check('resync never exposes private loot or overwrites your shelves', !next.mine.includes(item) && !next.ground.includes(item) && next.shop === s.b.shop, [item, s.a.shop, s.b.shop, next]);
    check('a restock changes only your shop', (await B.do('restock')) !== next.shop && (await A.do('see')).shop === s.a.shop);
  },
  async ground() {
    await A.do('go', 120, 330); await B.do('go', 160, 330); const it = await A.do('throw', true);
    const s = await agree('N3 a thrown item lies there for both', (a, b) => a.ground.includes(it) && same(a.ground, b.ground)); const had = s.b.inv;
    await B.do('grab', it); await agree('N3 and only one of them picks it up, crediting the giver once', (a, b) => !a.ground.includes(it) && !b.ground.includes(it) && b.inv === had + 1 && a.given === 1 && b.given === 0);
    await B.do('go', 180, 330);
    const before = await see();
    check('the monster has health for two', await A.do('hunt') === 2);
    await agree('a kill outside 40 m spends only the hunter’s first guarantee', (a, b) => a.dry === 0 && b.dry === before.b.dry && b.dry > 600 && a.mine.length > before.a.mine.length && !a.mine.some(id => b.mine.includes(id)));
    await B.do('go', 120, 330); await A.do('hunt');
    await agree('the guest still gets a private first drop when nearby', (a, b) => b.dry === 0 && b.mine.length > before.b.mine.length && !a.mine.some(id => b.mine.includes(id)));
  },
  async blast() {
    const still = await Promise.all([A.do('blast', 0, false), B.do('blast', 1.5, false)]); check('nobody flies without a blast', still.every(v => v[0] < 0.2), still);
    const [a, b] = await Promise.all([A.do('blast', 0, true), B.do('blast', 1.5, false)]);
    check('a blast throws a friend as it throws you, and hurts neither', a[0] > 1 && b[0] > 1 && Math.abs(a[0] - b[0]) < Math.max(a[0], b[0]) * 0.6 && a[1] === 0 && b[1] === 0, [a, b]); console.log('  flew', a, b);
  },
  async updraft() {
    const [a, b] = await Promise.all([A.do('blast', 0, true, 'lift', 1.4), B.do('blast', 1.5, false)]);
    check('Updraft takes a friend up as well', a[0] > 4 && b[0] > 4, [a, b]); console.log('  flew', a, b);
  },
  async revive() {
    check('B goes down', await B.do('fall', 0)); const [a, b] = await Promise.all([A.do('help', 1.4), B.do('lie')]);
    check('the helper sees it: dancing, progress, back up with a hop', a[0] > 0.9 && a[1] > 0.8 && a[2], a); check('one bar is enough, however long the key is held', a[3] === 1, a[3]); check('and so does the one who is down', b[0] > 0.9 && b[1] > 0.8 && b[2] && b[3], b); check('who holds still for it', b[4] < 0.5, b[4]); console.log('  helper', a, 'helped', b);
  },
  async commands() {
    // Both can command the AI teammate of the host, and each reads and sees what the other wants.
    if (!(await B.do('see')).online) await newest(B, () => B.do('join', code));
    const said = [[], []], both = async (what, f, ms = 5000) => { let s; await until(async () => { s = await Promise.all([A.do('heard'), B.do('heard')]); s.forEach((v, i) => { said[i].push(...v.said); v.said = said[i]; }); return f(...s); }, ms); check(what, f(...s), s); return s; };
    await A.do('wipe'); await agree('  nothing around', ids, 9000);      // nobody can be called in the middle of a boss fight
    const { a: { me: a, ids: had } } = await see(), { b: { me: b } } = await see(); await A.do('spawn', 1); const e = (await agree('a monster for both', (x, y) => x.ids.length === had.length + 1 && ids(x, y))).a.ids.find(i => !had.includes(i));
    check('the host calls an AI teammate', await A.do('call')); await both('and both have it', (x, y) => x.mate.length === 1 && y.mate.length === 1);
    check('B says attack', await B.do('comm', 'attack', e)); await both('the AI teammate does what the guest says, and both know who said it', (x, y) => same(x.mate, [['attack', b, e]]) && same(y.mate, [['attack', b, e]]) && same(x.now, ['attack', b, 'sent']) && same(y.now, x.now));
    await both('the same monster is marked for both, and A reads it', (x, y) => x.marks[b]?.[1] === e && y.marks[b]?.[1] === e && x.said.some(t => t.startsWith('Joiny: attack ')) && !y.said.some(t => t.includes('attack')));
    await Promise.all([A.do('reply', 'ack_attack'), B.do('reply', 'ack_attack')]); await both('both see that it was heard, and only who asked has the plate', (x, y) => x.marks[b]?.[3] === 'ack' && y.marks[b]?.[3] === 'ack' && !x.plate && y.plate);
    check('A says hold', await A.do('comm', 'hold')); await both('the last word counts, whoever it comes from', (x, y) => same(x.mate, [['hold', a, 0]]) && same(y.mate, x.mate) && y.marks[a]?.[0] === 'hold' && x.marks[a]?.[2] === y.marks[a]?.[2] && y.said.some(t => t.startsWith('Hosty: hold')));
    await B.do('deaf', true); await sleep(1500); check('a game that does not know commands', await A.do('comm', 'follow')); await sleep(400); await both('  goes on as before', (x, y) => x.now[0] === 'follow' && y.now[0] === 'hold' && same(y.mate, [['follow', a, 0]])); await B.do('deaf', false);
    await A.do('dismiss_all'); await A.do('wipe'); await agree('and it is gone for both', (x, y) => x.ids.length === y.ids.length && ids(x, y), 9000);
  },
  async mate() {
    // The host has an AI teammate. Everybody sees the same one, and it outlives its host.
    await A.do('wipe'); await B.do('wipe'); const o = await A.do('stand'); await B.do('go', o[0] + 4, o[1]);
    const mates = async (what, f, ms = 6000) => { let v; await until(async () => { v = await Promise.all([A.do('mates'), B.do('mates')]); return f(...v); }, ms); check(what, f(...v), v); return v; };
    const near = (p, q, d) => Math.hypot(p[0] - q[0], p[1] - q[1]) < d, one = (a, b) => a.length === 1 && b.length === 1 && a[0].pid === b[0].pid && a[0].name === b[0].name && a[0].remote !== b[0].remote;
    const no = await B.do('mate', true); check('a guest cannot call one', no === 'Only the host can call an AI teammate', no); await A.do('mate', true);
    await mates('both have the same one, and the host runs it', (a, b) => one(a, b) && !a[0].remote && b[0].remote && b[0].seen && b[0].here === 0 && same(a[0].guns, b[0].guns));
    await A.do('mate_here'); await A.do('mate_bot', o[0] - 6, o[1] - 6); await mates('the guest sees it walk', (a, b) => near(a[0].at, [o[0] - 6, o[1] - 6], 2) && near(a[0].at, b[0].at, 1.5));
    await A.do('spawn', 1); await sleep(600); const t0 = await B.do('mate_target'), t1 = await A.do('mate_target'); check('a monster is made for two humans and a part of a third', t0[1] === 2 && t0[2] > 0, t0);
    await A.do('mate_bot', o[0] - 6, o[1] - 6, false, true); await until(async () => (await B.do('mate_target'))[0] < 1, 8000); const [ta, tb] = await Promise.all([A.do('mate_target'), B.do('mate_target')]);
    check('it hurts the monster for both, and nobody is paid for that', ta[0] < 1 && tb[0] < 1 && ta[3] === t1[3] && tb[3] === t0[3], [t1, ta, t0, tb]); await mates('the guest hears its shots', (a, b) => b[0].casts > 0);
    await A.do('mate_bot', o[0], o[1]); await B.do('mate_order', 'hold'); await mates('the guest can give it an order', (a, b) => a[0].k === 'hold' && b[0].k === 'hold' && a[0].by === 2 && b[0].by === 2 && a[0].leader === 2);
    const strong = (a, b) => a[0].force > 0 && a[0].force === b[0].force && Math.abs(a[0].shown - b[0].shown) < 0.2 && Math.abs(a[0].shown / a[0].force - 1) < 0.05;
    await A.do('wear', ['dmg2', 'crit', 'x3', 'nail', 'nail', 'nail']);      // somebody who came late never does more than four fifths of the host, see Game._late_cap
    await sleep(2000);
    const does = await B.do('wear', ['dmg', 'nail', 'nail']); await mates('it is as strong as the guest it goes with asks for, and both cards say so', (a, b) => strong(a, b) && Math.abs(a[0].force / does / a[0].work - 0.55) < 0.01, 12000);
    const was = (await A.do('mates'))[0].force; await B.do('wear', ['spark']); await sleep(4000); await mates('a guest who takes their build apart changes nothing for now', (a, b) => strong(a, b) && a[0].force === was); await B.do('wear', ['dmg', 'nail', 'nail']);
    await A.do('wipe'); await A.do('mate_fall'); await mates('both see it go down', (a, b) => a[0].down && b[0].down && b[0].hp === 0); await B.do('mate_help', 2.6); await mates('the guest gets it up', (a, b) => !a[0].down && !b[0].down && a[0].hp > 0 && Math.abs(a[0].hp - b[0].hp) < 3);
    const full = await A.do('mate_thirst'); check('badly hurt it drinks', full > 0.7, full); const few = (p, q) => p.cans < 1.9 && q.cans < 1.9 && Math.abs(p.cans - q.cans) < 0.1; await mates('and both know what it has left', (a, b) => few(a[0], b[0]) && Math.abs(a[0].hp - b[0].hp) < 3);
    await B.do('drop_dead'); const s = await B.do('see'); await A.do('mate_bot', s.at[0], s.at[1], true); check('it gets the guest up', await until(() => B.do('up'), 9000)); await A.do('mate_free'); await B.do('undie');
    const p = A.do('sleep', 3.8); await until(async () => (await B.do('see')).host, 6000); await p; await mates('the host falls asleep: the other one runs it now, and nobody has two', (a, b) => one(a, b) && a[0].remote && !b[0].remote && b[0].here === 1 && a[0].here === 0, 10000);
    await mates('  it is no weaker and no stronger for that', (a, b) => strong(b, a) && Math.abs(b[0].force / was - 1) < 0.02, 4000);
    await mates('  nor has it got more to drink', (a, b) => few(a[0], b[0]));
    await B.do('mate_bot', o[0] + 9, o[1]); await mates('and it still walks for both', (a, b) => near(b[0].at, [o[0] + 9, o[1]], 2) && near(a[0].at, b[0].at, 1.5));
    cut(A); const alone = await until(async () => { const v = await A.do('mates'); return v.length === 1 && !v[0].remote && v; }, 8000); check('whose line is cut goes on with one of their own', !!alone, alone);
    await A.do('back'); await mates('and back in the room there is only the one', (a, b) => one(a, b) && a[0].remote, 12000); A.port = [...socks].map(s => s.remotePort).find(q => q !== B.port && q);
    await B.do('leave'); await until(async () => (await A.do('see')).host, 6000); let a = await A.do('mates'); check('the host leaves: it stays with us', a.length === 1 && !a[0].remote && a[0].here === 1 && a[0].leader === (await A.do('see')).me, a);
    await A.do('wipe'); const tough = await A.do('mate_fresh');
    await newest(B, async () => { await B.do('rejoin'); return B.do('back'); }); await mates('who comes in later sees it as well', (a, b) => one(a, b) && b[0].remote && b[0].seen, 9000);
    let met; await until(async () => { met = await B.do('mate_target').catch(() => null); return met && same(met.slice(5), tough.slice(5)); }, 6000); check('and every monster has the health it had before they came', met && tough[2] > 0 && met[2] === tough[2] && same(met.slice(5), tough.slice(5)), [tough, met]);
    await A.do('mate', false); await mates('and when it is sent away it is gone for both', (a, b) => !a.length && !b.length);
  },
  async cut_guest() {
    const n = (await A.do('see')).ids.length, kit = await B.do('see'); cut(B);
    const g = await until(async () => { const b = await B.do('see'); return !b.online && b; }, 6000);
    check('N1 a cut line leaves the guest playing on alone', g && g.host && g.pid === 1 && g.me === 1 && g.retry, g);
    const s = await agree('N1 and it finds its own way back', (a, b) => b.online && b.room === code && !b.host && a.pups === 1 && b.pups === 1 && ids(a, b) && b.pid === b.me && a.ids.length >= n, 15000);
    check('without being paid for the missed boss again', s.b.owed === kit.owed && same(s.b.made, kit.made) && s.b.bag === kit.bag && s.b.gold === kit.gold, [kit.owed, s.b.owed, kit.bag, s.b.bag, kit.gold, s.b.gold]);
    B.port = [...socks].map(s => s.remotePort).find(p => p !== A.port && p);
  },
  async sleeper() {
    // The first fight is over: everybody walked away from it.
    await A.do('boss', 'oldgrowth'); await A.do('hurt_boss', 0.4); await A.do('step_boss'); await agree('N2 both are back in a fight', (a, b) => a.boss.phase === 2 && b.boss.phase === 2); await B.do('near_boss');
    await A.do('scout', -900, 100); await B.do('scout', 900, 100); check('N2 each has been somewhere the other knows nothing of', !(await A.do('map', 900, 100)) && !(await B.do('map', -900, 100)));
    const p = A.do('sleep', 3.8); await until(async () => (await B.do('see')).host, 6000); await p;
    await agree('N2 a host that fell asleep is replaced and falls in line', (a, b) => a.online && b.online && !a.host && b.host && ids(a, b), 10000);
    await agree('N2 the fight kept its phase', (a, b) => a.boss.phase === 2 && b.boss.phase === 2 && a.boss.id === b.boss.id, 3000);
    check('N2 and with a new host everybody hears what the others have seen', await until(async () => await A.do('map', 900, 100) && await B.do('map', -900, 100), 5000));
  },
  async handover() {
    // B is the host now. An arcade wave starts, then B leaves: A has to finish it.
    await B.do('wipe'); await agree('N2 nothing left for either', (a, b) => a.ids.length === 0 && b.ids.length === 0, 9000);
    const id = await B.do('poi', 'arcade', 0); await A.do('poi', 'arcade', 0); await B.do('use', id, 1);
    await agree('N4 both know about the wave', (a, b) => b.arcs.length === 1 && a.arcs.length === 1 && a.arcs[0][2] > 2, 9000); const it = await A.do('throw'); await sleep(2500);
    await B.do('leave'); await until(async () => (await A.do('see')).host, 6000);
    let a = await A.do('see'); check('N4 the wave goes on under the new host', a.arcs.length === 1 && a.ids.length > 2, a);
    await A.do('grab', it); a = await until(async () => { const v = await A.do('see'); return !v.ground.includes(it) && v; }, 5000); check('N3 what lay on the ground can still be taken', !!a, a);
    await until(async () => { await A.do('wipe'); return (await A.do('see')).arcs.length === 0; }, 12000); a = await A.do('see'); check('N4 and can be won', a.arcs.length === 0, a.arcs);
    await A.do('win', id);      // while B is away
  },
  async by_hand() {
    await B.do('rejoin'); await B.do('back'); await agree('N1 back in through the pause menu', (a, b) => b.online && b.room === code && !b.host && ids(a, b), 8000); check('N1 and is told so', B.said.some(t => t.includes('Back in room ' + code)), B.said);
    const s = await agree('N4 and knows how often an arcade was beaten meanwhile', (a, b) => a.wins.length === 1 && same(a.wins, b.wins)), [id, n] = s.a.wins[0] || [];
    await A.do('poi', 'arcade', 0); await A.do('win', id); await agree('N4 and counts along', (a, b) => a.wins.length === 1 && a.wins[0][1] === n + 1 && same(a.wins, b.wins));
  },
  async spoils() {
    // One of them waits at the way in, far from the fight, while the other beats the boss of the cave.
    await Promise.all([A.do('cave', 0), B.do('cave', 0)]); await A.do('cave_boss'); await sleep(1500);
    await B.do('tag'); const [had, off] = await B.do('cave', 1); check('B is far from the fight', off > 95, off); check('A beats the boss', await A.do('beat'));
    const [a, b] = await Promise.all([A.do('loot'), B.do('loot')]);
    check('both fighters have loot where the boss fell, with no shared ids', a[0].length && b[0].length && a[0].every(x => b[0].every(y => x[0] !== y[0])), [a, b]); check('and B still gets coins for the fight', b[1] > had, [had, b[1]]);
  },
  async maps() {
    // A opens a room on a random map, and B, who has the classic one, comes in while things are happening there.
    // First B loses the line in the middle of building, and must end up at the title, with nothing pulling it back later.
    const [first] = await A.do('open_map'); await newest(B, () => B.do('try_map', first)); cut(B); const e = await B.do('after'); check('a line lost while building leads back to the title for good', same(e, [false, false, false, true, true, false]), e);
    const [room, map, hid] = await A.do('open_map'); check('a room on a random map', map > 0, map); check('the map is drawn before we call the server, behind the loading screen until we are in', hid); await A.do('go', 10, 440); await A.do('spawn', 4);
    const got = B.do('join_map', room); await sleep(1500); await A.do('spawn', 2); check('B builds the same map', await got === map);
    const [a, b] = await Promise.all([A.do('land'), B.do('land')]); check('to the last stone', same(a, b), [a, b]);
    await agree('and sees what happened while it was being built', (a, b) => a.ids.length > 5 && ids(a, b) && a.pups === 1 && b.pups === 1 && b.room === room);
    await agree('personal shelves in a new world start with different stock', (a, b) => a.shop !== b.shop);
  },
  async choices() {
    // Goes on from maps: both came in through the title, so they are in the same world with nothing done yet. That is when their tickets used to be the same.
    await A.do('wipe'); await A.do('boss', 'hermit'); await agree('both are at the boss', (a, b) => a.boss.id && a.boss.id === b.boss.id); await B.do('near_boss'); check('it falls', await A.do('beat'));
    const grew = await see(); check('it makes both of them tougher', grew.a.gifts === 1 && grew.b.gifts === 1 && grew.a.hp === 125 && grew.b.hp === 125, [grew.a.hp, grew.b.hp]);
    const [a, b] = await Promise.all([A.do('offered'), B.do('offered')]); console.log('  offered', a[0].join(' '), '|', b[0].join(' '));
    check('each has one choice of three', a[0].length === 3 && b[0].length === 3 && a[1] === 1 && b[1] === 1, [a, b]); check('with the same behind them', same(a[3], b[3]) && same(a[2], b[2]), [a, b]);
    check('and yet each is offered other perks', !same([...a[0]].sort(), [...b[0]].sort()), [a[0], b[0]]);
    const [other3, paid, next] = await A.do('reroll'), kept = await B.do('offered'); check('A pays 50 coins for three others', paid === 50 && next === 100 && other3.length === 3 && !other3.some(k => a[0].includes(k)), [a[0], other3, paid, next]); check('B keeps theirs', same(kept, b), [b, kept]);
    const plain = l => l.findIndex(k => k !== 'mystery' && k !== 'second');      // those two give more than themselves: other perks, another choice
    const i = plain(other3), j = plain(b[0]), got = await A.do('choose', i), still = await B.do('offered'); check('A takes one', same(got, [0, [other3[i]]]), got); check('which changes nothing for B', same(still, b), [b, still]);
    const other = await B.do('choose', j); check('who takes another', same(other, [0, [b[0][j]]]), other);
    await A.do('rich'); await B.do('rich'); await A.do('boss', 'oldgrowth'); await agree('at the next one with the same build', (a, b) => a.boss.id && a.boss.id === b.boss.id); await B.do('near_boss'); await A.do('beat');
    const [c, d] = await Promise.all([A.do('offered'), B.do('offered')]), more = l => l.filter(k => k.includes(':') || k === 'idea').sort(); console.log('  offered', c[0].join(' '), '|', d[0].join(' '));
    check('mergers and potentials are offered to both', more(c[0]).length > 0 && more(d[0]).length > 0 && same(c[3], d[3]), [c, d]); check('and are their own as well', !same(more(c[0]), more(d[0])), [c[0], d[0]]);
    await Promise.all([A.do('choose', plain(c[0])), B.do('choose', plain(d[0]))]);
  },
  async quitters() {
    // Still in that room. Whoever is down and quits comes back down, in the same place, until a friend helps.
    const room = (await A.do('see')).room; check('B goes down', await B.do('fall', 0)); const was = await B.do('how'); check('and quits', await B.do('quit')); await sleep(500);
    await B.do('join_map', room); let b = await B.do('how'); check('who quits while down comes back down', b[0] && b[1] === 0, b); check('in the same place', Math.hypot(b[2] - was[2], b[3] - was[3]) < 3, [was, b]); check('and the friend sees it', same((await A.do('how'))[4], [true]));
    await Promise.all([A.do('help', 1.4), B.do('lie')]); b = await B.do('how'); check('a friend still gets them up', !b[0] && b[1] > 0, b);
    await B.do('quit'); await B.do('join_map', room); b = await B.do('how'); check('who quits standing comes back standing', !b[0] && b[1] > 0, b);
    await B.do('drop_dead'); await B.do('quit'); const alone = await B.do('alone'); check('going on alone while down ends the run', same(alone, [true, true, false]), alone);
    await B.do('join_map', room); b = await B.do('how'); check('and a new one begins on your feet', !b[0] && b[1] > 0, b);
  },
  async wave_quitters() {
    // The same in the endless waves, where the next wave gets you up as well.
    const room = await A.do('open_waves'); await B.do('join_map', room); check('B goes down in a wave', await B.do('drop_dead')); await B.do('quit'); await B.do('join_map', room);
    let b = await B.do('how'); check('and is still down after quitting', b[0] && b[1] === 0, b);
    await B.do('quit'); await A.do('next_wave'); await sleep(500); await B.do('join_map', room); b = await B.do('how'); check('but not once the others are a wave further', !b[0] && b[1] > 0 && b[5] === 2, b);
    check('B goes down again', await B.do('drop_dead')); await B.do('quit'); const alone = await B.do('alone'); check('going on alone while down ends the run', same(alone, [true, true, false]) || same(alone, [false, true, false]), alone);
    const [next] = await A.do('open_map'); await B.do('join_map', next);      // where the next ones go on
  },
  async next_run() {
    // Still in that room on a random map. Both go down, and the next run there has another map, the same one for both.
    const { a } = await see(), was = (await A.do('land'))[0]; check('both are down: the run is over', (await Promise.all([A.do('lose'), B.do('lose')])).every(v => v));
    const [x, y] = await Promise.all([A.do('again'), B.do('again')]); console.log('  map', was, 'then', x[0]);
    check('the next run is on another map', x[0] > 0 && x[0] !== was, [was, x]); check('the same for both, in the same room', x[0] === y[0] && x[1] === y[1] && x[2] === y[2] && x[1] === x[2] && x[3] === a.room && y[3] === a.room && x[4] === 1 && y[4] === 1, [x, y]);
    const [m, n] = await Promise.all([A.do('land'), B.do('land')]); check('to the last stone', same(m, n), [m, n]);
    await agree('with the same host and the same monsters', (a, b) => a.host && !b.host && a.ids.length > 0 && ids(a, b) && a.pups === 1 && b.pups === 1, 10000);
    const z = await B.do('astray'); check('who missed that finds the way to the others and their map', z[0] !== x[0] && z[1] === x[0] && z[2] === x[2] && z[3] === x[1], [x, z]); await agree('and sees what they see', ids, 10000);
  },
  async dummies() {
    const { a } = await see(); const n = await A.do('town', 3); check('dummies wait in the next town', n[0] === 3, n); await B.do('town', 3); await agree('and both see them', ids, 8000);
    const far = await Promise.all([A.do('town', 0), B.do('town', 0)]); check('until everybody has left', far[0][1] === 0, far); await agree('for both', ids, 8000); check('those of the first town are always there', far[0][0] === 3, far);
  },
  async toys() {
    const both = async (what, f, ms = 12000) => { let s; await until(async () => { s = await Promise.all([A.do('toys'), B.do('toys')]); return f(...s); }, ms); check(what, f(...s), s); return s; };
    const together = (a, b) => !a.awake && !b.awake && a.seq === b.seq && a.own === b.own && a.ball.every((v, i) => Math.abs(v - b.ball[i]) < 0.05), a0 = (await see()).a.me;
    await A.do('toy', 'go', 0); await B.do('toy', 'go', 1); await A.do('toy', 'kick', 0); await both('a kicked ball ends up in the same place for both', (a, b) => together(a, b) && a.off > 1);
    await Promise.all([A.do('toy', 'kick', 0), B.do('toy', 'kick', 1)]); await both('also when both kick at once', together);
    await B.do('toy', 'bell'); await both('both see the bell swing', (a, b) => a.swing > 0.05 && b.swing > 0.05, 3000);
    await A.do('toy', 'sit', 0); await both('B sees A sit', (a, b) => same(b.sit, [a0]) && b.pose[0] === 1, 4000); await B.do('toy', 'sit', 0); await both('nobody sits on a lap', (a, b) => a.sit.length === 1 && same(a.sit, b.sit), 4000);
    await A.do('toy', 'sit', 0); await B.do('toy', 'sit', 1); await both('there is room for two', (a, b) => a.sit.length === 2 && same(a.sit, b.sit) && same(a.side, b.side) && a.pose[0] === 1 && b.pose[0] === 1, 4000);
    await A.do('toy', 'up'); await B.do('toy', 'up'); await both('and both get up', (a, b) => !a.sit.length && !b.sit.length && a.pose[0] === 0, 4000);
  },
  async late() {
    // Still in that room. A beats a boss B never saw, and B comes in again from the title: next to A, with what it missed, and only once.
    const room = (await A.do('see')).room; await A.do('down', 'hermit'); const at = await A.do('stand'); await B.do('quit'); await B.do('join_map', room);
    const s = await agree('who comes in from the title gets what the missed boss would have brought', (a, b) => same(b.made, ['hermit']) && b.owed === 1 && b.pots >= 1, 10000);
    check('and begins next to the host', Math.hypot(s.b.at[0] - at[0], s.b.at[1] - at[1]) < 4 && Math.hypot(at[2] - at[0], at[3] - at[1]) < 1, [at, s.b.at]);
    await B.do('quit'); await B.do('join_map', room); const t = await agree('coming back in does not pay again', (a, b) => b.online && same(b.made, s.b.made), 10000);
    check('not a module, a coin or a perk more', t.b.owed === s.b.owed && t.b.bag === s.b.bag && t.b.gold === s.b.gold, [s.b.owed, t.b.owed, s.b.bag, t.b.bag, s.b.gold, t.b.gold]);
  },
  async cut_between() {
    // Comes last. B loses the line while the map of the next run is being built: back to the title for good, and A plays on in the room.
    const was = (await A.do('land'))[0]; await Promise.all([A.do('lose'), B.do('lose')]); const on = A.do('again'), up = await B.do('go_back'); [...socks].pop().destroy();      // the last one to come in
    const e = await B.do('after'), x = await on; check('a line lost between two runs leads back to the title for good', up && same(e, [false, false, false, true, true, false]), [up, e]); check('and the other one plays on, on a new map', x[0] !== was && x[1] === x[2] && x[4] === 0 && x[5], x);
  },
};

server.listen(0, async () => {
  const t0 = Date.now(); let err;
  try {
    const url = `ws://127.0.0.1:${server.address().port}/ws`; await A.start(url); await B.start(url);
    code = await newest(A, () => A.do('host'));
    for (const [n, f] of Object.entries(scenes)) if (!only || only.split(',').includes(n)) { console.log(n); await f(); }
  } catch (e) { err = e; console.log(String(e.stack || e)); }
  await Promise.all([A.stop(), B.stop()].map(p => p.catch(() => {})));
  for (const p of [A, B]) { const bad = tally(errors(p.log)); check(p.name + ' ran and left without an error', bad.length === 0 && p.p.exitCode === 0, [p.p.exitCode, ...bad.slice(0, 12)]); if (bad.length) console.log(p.log.split(/\r?\n/).flatMap((l, i, all) => /SCRIPT ERROR|USER ERROR/.test(l) ? all.slice(i, i + 8) : []).slice(0, 40).join('\n')); }      // where it happened
  console.log(`net tests ${fails || err ? 'FAILED' : 'passed'} in ${((Date.now() - t0) / 1000).toFixed(0)} s`); process.exit(fails || err ? 1 : 0);
});
