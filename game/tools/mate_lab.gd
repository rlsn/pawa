extends Node
## Is the game more fun with a mate, or only easier, slower or more annoying? Plays real fights with somebody who plays like a person and
## measures them. node tools/mate_lab.js runs it, several fights in one go, and sums it up.
##   --play=mate_lab --plan=<file>    a JSON list of fights: {"do": "pack", "lv": 4, "skill": "normal", "seed": 3, ...}. Every fight prints a line "LAB {...}"
##   do     pack    five monsters of the region of that level
##          elite   one elite of tier "r", and two of the others
##          boss    "boss", in its own arena
##          camp    a camp of tier "r" in the region of that level, as the game itself fills it
##          wave    the endless wave "w". "goal": hold, hunt or guard
##          orders  no fight: every order once, and whether the teammate answers and does it
##   trace  1: also a line for everything that hits them, and what it was
##   less   body, lead or ctrl: a teammate without its extra health, without drawing monsters to itself, or without what holds them
##   over   {"sway": 0.0}: other numbers than those of the skill
##          net     what a room hears of a fight, with and without: tools/mate_lab.js net runs it, for somebody has to be there to listen
##   mate   auto, damage, guard or support: with an AI teammate. "part": what it does, as a share of Floors.build
##          (MateKit.fixed). If it is not said it follows the build of the player, as in the game. "weigh", "weighboss": Mates.weight and Mates.boss_weight, those of the game if they are not said.
##          "order": what it is told once the fight begins, "": nothing, and "free" lets it decide
##   skill  new, normal, good, afk, who does nothing at all, or robot, who plays like the bot's scene ramp: perfect aim, in circles, never out of the way
## Everything runs at 60 steps a second and without a clock (--fixed-fps 60), so the same fight with the same seed goes the same way again.

## What makes a person. react: seconds until something new has sunk in. see: how often a mark on the ground is noticed at all, dodge: the same for a
## shot in the air, or a volley of them. eyes: how many of those they can keep track of at once. sway: degrees the aim is off, usually. turn: degrees a second. lead: how much of the lead a moving target needs they give it.
## dash: how often they think of it in time. sip: at which share of their health they drink. keep: metres from a boss. force: what their build does, as a share of the line of good builds, Floors.build.
const SKILL := {
	"new": {"react": 0.46, "see": 0.62, "dodge": 0.3, "eyes": 3, "sway": 4.2, "turn": 220.0, "lead": 0.25, "dash": 0.25, "sip": 0.25, "slip": 0.9, "force": 0.4, "keep": 12.0, "tier": "casual"},
	"normal": {"react": 0.32, "see": 0.84, "dodge": 0.62, "eyes": 6, "sway": 2.4, "turn": 380.0, "lead": 0.6, "dash": 0.55, "sip": 0.38, "slip": 0.45, "force": 0.7, "keep": 17.0, "tier": "good"},
	"good": {"react": 0.22, "see": 0.95, "dodge": 0.88, "eyes": 14, "sway": 1.2, "turn": 620.0, "lead": 0.88, "dash": 0.85, "sip": 0.45, "slip": 0.18, "force": 1.2, "keep": 22.0, "tier": "expert"},
	"afk": {"react": 9.0, "see": 0.0, "dodge": 0.0, "eyes": 0, "sway": 0.0, "turn": 0.0, "lead": 0.0, "dash": 0.0, "sip": 0.0, "slip": 0.0, "force": 0.7, "tier": "good"},
	"robot": {"react": 0.0, "see": 0.0, "dodge": 0.0, "eyes": 0, "sway": 0.0, "turn": 1e6, "lead": 0.0, "dash": 0.0, "sip": 0.0, "slip": 0.0, "force": 0.7, "tier": "good"},
}
const PERKS := ["vits", "crit", "thick", "dash", "cardio", "legday", "bogo", "commis"]      # one from every boss before it, the ones tools/try.gd gives people
const PURSE := 300             # coins in your pocket, all the time. Whatever comes on top is counted and taken away
const UP_AFTER := 1.5          # seconds until somebody who has lost begins again on the spot
const LOST_AT := 5             # as many defeats are enough, the fight is given up. A boss lasts longer: twice as many

var P: Player
var rng := RandomNumberGenerator.new()      # of the person, so that their luck does not depend on the monsters
var job := {}
var k := {}                    # of SKILL
var bank := {}                 # "casual 4" -> builds
var on := false                # a fight is being measured
var m := {}                    # what has been measured
var forecast := 0.0

func arg(q: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % q): return a.get_slice("=", 1)
	return d
func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_physics_priority = -100      # before everybody else: what the last step did is counted before Enemies forgets it
	for l in FileAccess.get_file_as_string("res://tools/mate_lab_builds.txt").split("\n", false): var q: Dictionary = JSON.parse_string(l); bank.get_or_add("%s %d" % [q.skill, int(q.lv)], []).append(q)
	seed(1); Game.me_file = "user://lab_me.json"; Game.world = ""; Game.worlds.open("user://lab/"); for id in Game.worlds.all.keys(): Game.worlds.erase(id)
	Game.reset_profile(); get_parent().ui.menu.lobby.fresh_map = false; Game.look = Look.fix([]); get_parent().ui.set_lang("en")
	get_parent().start("solo", ""); await wait(0.4); P = Game.player; P.bot = {"x": 1}; Enemies.I.paused = true; Game.ui.want_lock = false
	# nothing may go by the clock on the wall, or the same seed would not be the same fight: sounds that are left out, the pause when a blow lands, the silly rule of today
	Sfx.set_process(false); Sfx.lib.clear(); Engine.time_scale = 1.0001; Daily.now = ""
	var plan: Array = JSON.parse_string(FileAccess.get_file_as_string(arg("plan")))
	for q in plan: await play(q)
	get_tree().paused = true; for p in Sfx.get_children(): if p.has_method("stop"): p.stop()
	await wait(0.4); print("LAB DONE %d" % plan.size()); get_tree().quit()

# ------------------------------------------------------------------ one fight
func play(q: Dictionary) -> void:
	job = q; k = SKILL[q.get("skill", "normal")].merged(q.get("over", {}), true); var sd := int(q.get("seed", 1)); var h := hash([q.do, q.get("lv", 0), q.get("boss", ""), q.get("r", 0), q.get("w", 0), q.get("goal", ""), sd])      # the same fight for everybody who tries it
	while Engine.get_physics_frames() % 240 != 0: await get_tree().physics_frame      # some things are only looked at every few steps, counted from when the engine began
	_reset(); dice = h; step_n = 0; seed(h); Enemies.I.rng.seed = h; Waves.I.rng.seed = h + 1; Weather.I.rng.seed = h + 3; rng.seed = h + 2; Enemies.I.next_id = 1
	var lv := float(q.get("lv", 0)); if q.do == "wave": lv = Floors.level(int(q.w))
	_arm(lv, sd); var real := Time.get_ticks_msec()
	match q.do:
		"pack": await _pack(int(lv), -1, 5)
		"elite": await _pack(int(lv), int(q.r), 3)
		"boss": await _boss(q.boss)
		"camp": await _camp(int(lv), int(q.r), sd)
		"wave": await _wave(int(q.w), q.get("goal", ""))
		"orders": await _orders(int(lv)); return
		"net": await _net(int(lv)); return
	on = false; P.bot = {"x": 1}; if m.is_empty(): return
	m["real"] = snappedf((Time.get_ticks_msec() - real) / 1000.0, 0.1); print("LAB ", JSON.stringify(q.merged(_sum())))

func _reset() -> void:
	on = false; m = {}; Floors.clear(); Waves.I.forget(); Goals.next = ""; Game.asc = 0; Game.bosses_down = {}; Game.my_bosses = {}; Game.boss = null; Game.owed = 0; Game.perks = []; Game.own = {}; Game.won = false
	Game.inv = {}; Game.pots = []; Game.sigs = {}; Game.dry = 0.0; Game.run = Board.begin(0); Game.run.merge({"lives": true, "ok": false, "cheat": true}, true); Game.lying = {}; P.god = false
	Enemies.I.clear(); Enemies.I.reset(); Combat.I.clear(); Game.drops.clear(); if Barrage.I: Barrage.I.wipe()
	Story.recall({}); Story.begin(); hushed = 0.0      # nobody has told them anything yet, or a boss would talk longer in one fight than in another
	Game.ui.close_all(); Weather.I.set_all("clear"); Enemies.I.paused = true; Game.drinks = {"cola": 2, "brew": 1, "rage": 0, "soup": 0}; for b in Game.buff: Game.buff[b] = 0.0
	if P.down: P._get_up(1.0)
	mate = null; Mates.I.clear(); Mates.I.rest = 0.0; Mates.I.alone = 0.0; hero = Person.new()
	# every clock starts at the same hour
	Fx.I.now = 1000.0; World.I.gt = 1000.0; World.I.tod = 0.4; Enemies.I.frame = 0; Enemies.I.snap_t = 0.1; Enemies.I.dir_t = 1.6; Enemies.I._dealt_t = 0.0; P._dodge_at = -9.0; P._sip_at = -9.0; Game._touch_at = -9.0; P.step_acc = 0.0; P.flow = 0.0; P.run = false; P.fire_t = 99.0; P.hurt_t = 99.0; P.kick = 0.0; P.jbuf = 0.0; P.stick = 0.0; if Barrage.I: Barrage.I.now = 0.0; Barrage.I.gone = 0.0; Barrage.I.head = 0

func _arm(lv: float, sd: int) -> void:
	## A build that a player of this skill has put together out of what a real run gave them by then (tools/balance.gd), made exactly as strong as people of that
	## skill usually are at that level: luck with the loot would drown everything else. And the health of whoever belongs there.
	var l: Array = bank["%s %d" % [k.tier, int(k.get("bank", clampi(roundi(lv * 0.5) * 2, 0, 10)))]]; var q: Dictionary = l[posmod(sd - 1, l.size())]
	var felled := lv if job.do != "wave" else float((int(job.w) - 1) / Floors.BLOCK); Game.hearts = snappedf((Floors.BODY + Floors.FOUND) * 4.0 * felled, 0.1)      # what the damage of things counts on, see Floors.vigor
	for i in 2: Game.powers[i] = Power.new(q.ps[i][0].duplicate(true), q.ps[i][1])
	if job.do != "wave": for a in Geo.ARENAS: if Geo.LEVEL[a.b] < int(lv): Game.bosses_down[a.boss] = true      # everybody before this level is beaten: monsters go by it a little, and a mate a lot
	Game.perks = PERKS.slice(0, clampi(roundi(felled), 0, PERKS.size())); Game.drinks.cola = 2 + int(felled / 3.0); Game.drinks.soup = int(felled / 5.0)
	Game._regrow(); Game.recompute(); var raw := 0.0; for p in Game.powers: p.rng.seed = sd * 7 + 3; p.reset(); raw += p.sustained().dmg
	forecast = Floors.ramp(lv) * Floors.NEW * float(k.force) * float(job.get("force", 1.0)); might = forecast / maxf(raw * float(q.real) / 0.85, 1.0) - 1.0
	near = Game.powers.all(func(p): return p.slots.all(func(s): return s == "" or not Mods.is_shot(Mods.get_mod(s)) or Melee.swings(Mods.get_mod(s)) or Mods.get_mod(s).tk != 0))
	speed = 60.0; for s in Game.powers[0].slots: if s != "" and Mods.is_shot(Mods.get_mod(s)): speed = maxf(Mods.get_mod(s).get("s", 60.0), 10.0) if Mods.get_mod(s).get("s", 60.0) > 0.0 else 400.0; break
	Game.touch(); _mighty(); P.god = false; P.max_hp = Game.max_hp(); _whole()
var might := 0.0; var near := false; var speed := 60.0
func _mighty() -> void: if not Game._pas.has("lab"): Game._pas["lab"] = 1.0; Game._pas["dmg"] = Game._pas.get("dmg", 0.0) + might      # recompute() begins anew every time
func _whole() -> void:
	P.hp = P.max_hp; P.burn = 0.0; P.tox = 0.0; P.chill = 0.0; P.velocity = Vector3.ZERO; P.dashes = 2.0; P.iframe = 0.5; P.grace = 0.0; P.shaken = 0.0; hp_was = P.hp
	for p in Game.powers: p.mana = p.pot.mana

func _go(at: Vector3, to: Vector3) -> void:
	at.y = World.I.height(at.x, at.z, at.y) + 0.4; P.global_position = at; P.velocity = Vector3.ZERO; var d := to - at; P.yaw = atan2(-d.x, -d.z); P.pitch = -0.08; World.I.cam_pos = at; for i in 9: World.I.stream_props(at)

var weights := []             # those of the game, for fights that do not ask for others
const PLAIN := {"webs": "nail", "cease": "nail", "downsized": "nail", "restrain": "potato", "stasis": "", "cryo": "potato", "well": "potato", "bubble": "potato", "frost": "nail", "critice": "crit", "m_ice": ""}      # what holds monsters, and what comes closest to it without
func _without(what: String) -> void:
	## Takes one thing away from it that keeps people alive, to see how much that is worth. What it does to monsters stays as much as it was.
	var k: Dictionary = mate.kit.duplicate(true); var sum := func() -> float: return MateKit.arm(k).reduce(func(n, p): return n + p.sustained().dmg, 0.0)
	match what:
		"body": k.max_hp = roundf(k.max_hp / MateKit.BODY[MateKit._base(k.role)])
		"lead": k.perks = k.perks.filter(func(q): return q != "lead")
		"ctrl":
			var was: float = sum.call()
			for q in k.powers: q.slots = q.slots.map(func(s): return PLAIN.get(s, s)); q.use = MateKit.use(Power.new(q.pot, q.slots))
			var now: float = sum.call(); for q in k.powers: if MateKit.hits(q): q.dm *= was / maxf(now, 0.01)
	mate.wear(k)
func _company(lv: float) -> void:
	## Calls the teammate, before anybody it would make stronger is there.
	if not job.has("mate"): return
	if weights.is_empty(): weights = [Mates.weight, Mates.boss_weight]
	Mates.weight = float(job.get("weigh", weights[0])); Mates.boss_weight = float(job.get("weighboss", weights[1])); var M := Mates.I; M.rng.seed = dice + 5; M.rest = 0.0; M.coming = {}
	Mate.cola = int(k.get("cola", 1)) != 0      # over: {"cola": 0} for one that has nothing to drink
	if M.can_call() != "": print("LAB NOBODY COMES: ", M.can_call()); return
	M.call_in(job.mate); M.hurry(); mate = M.list[0]; if job.has("less"): _without(job.less)
	mate.mind.rng.seed = dice + 7; mate.legs = Legs.new(); mate.pace = Pace.new(); for p in mate.powers: p.rng.seed = dice + 6
	MateKit.fixed = float(job.get("part", 0.0)); _mighty()      # how strong it is goes by what they carry. Working that out takes a few steps, more of them on a busy computer, so here it is done before the fight
	for i in 40: mate.pace.step(mate.kit, P, Mates.level(), 1.0)
	mate.recompute(); mate.hp = mate.max_hp; mate_at = mate.global_position; mate_down = false; mate_why = ""; mate_kills = 0
	if job.get("order", "") != "": M.order(mate, job.order)

func _begin(mid: Vector3, room: float) -> void:
	hero.mid = mid; hero.room = room; _whole()
	m = {"t": 0.0, "win": false, "falls": 0, "wipes": 0, "first": -1.0, "took": 0.0, "hits": 0, "dealt": {}, "gold": 0, "mods": 0, "pots": 0, "drank": 0, "dist": 0.0, "fire": 0.0, "seen": {}, "by": {}, "low": 1.0, "back": 0.0, "stuck": 0.0, "err": 0.0, "errn": 0, "blind": 0.0, "walks": 0, "kills": int(Game.stats.kills), "n": 0, "phys": 0.0, "lost": 0.0, "lying": 0.0, "talk": 0.0, "still": 0.0, "dry": 0.0, "dry_at": 0.0, "was_hp": INF}
	health = {}; if mate: m.merge({"mfalls": 0, "mtook": 0.0, "saved": 0, "saves": 0, "helpt": 0.0, "mfar": 0.0, "mstuck": 0.0, "mcarried": 0, "mred": 0.0, "mblock": 0.0, "mflips": 0, "mturns": 0, "mfire": 0.0, "mcost": float(Mate.prof), "mup": 0.0, "nohelp": 0.0, "whys": {}}); mate_hp = mate.hp
	Game.gold = PURSE; spilt = Game.drops.loose(); down_t = 0.0; was_down = false; dealt_was = {}; Enemies.I.dealt.clear(); on = true

func _until(over: Callable, most: float) -> void:
	## Until it is won, lost too often, or takes for ever.
	while m.t < most and m.wipes < LOST_AT * (2 if job.do == "boss" else 1):
		await get_tree().physics_frame
		if over.call(): m.win = true; break
	on = false; P.bot = {"x": 1}; var t: float = m.t; for i in 60: await get_tree().physics_frame; _loot()      # the prize
	m.t = t

func _pack(lv: int, r: int, n: int) -> void:
	var b := Geo.LEVEL.find(lv); var at := Waves.I.site(b, 40.0); Weather.I.change(b, "clear", 3600.0); var a := rng.randf() * TAU; var from := at + Vector3(cos(a), 0, sin(a)) * 24.0
	for i in 24: if _wet(from): a += 0.5; from = at + Vector3(cos(a), 0, sin(a)) * (24.0 - i * 0.5)
	_go(from, at); await wait(0.3); _company(lv); var el := lv * 0.97 + 0.2
	for i in n:
		var q := at + Vector3(Enemies.I.rng.randf_range(-7, 7), 0, Enemies.I.rng.randf_range(-7, 7)); q.y = World.I.height(q.x, q.z, q.y); if World.I.blocked(q.x, q.z, q.y): q = at
		var t := EnemyDB.pick(Enemies.I.rng, b, i == 0 and r > 0); if EnemyDB.E[t].ai == "fly": q.y += 6.0
		Enemies.I.spawn(t, q, el, EnemyDB.elite(Enemies.I.rng, r) if i == 0 and r > 0 else -1)
	_begin(at, 160.0); await _until(func(): return Enemies.I.units.is_empty(), 240.0 if r < 0 else 360.0)

func _wet(q: Vector3) -> bool: return World.I.blocked(q.x, q.z, q.y) or World.I.sea(q.x, q.z, q.y, 0.2) or World.I.lava(q.x, q.z)

func _boss(id: String) -> void:
	var ar := Geo.arena(id); var c := World.I.stand(ar); if Geo.where(c) > 0: Realms.I.ensure(Geo.where(c))
	if id == Geo.DAIS.boss: for b in Terrace.KEYS: Game.bosses_down[b] = true
	if id == Geo.DAIS.boss: Terrace.I.raise(true); c = World.I.stand(ar)
	Weather.I.change(ar.b, "clear", 3600.0); _go(c + Vector3(0, 0, 24.0), c); await wait(0.4); _company(Geo.boss_level(id)); Game.stats.kills = 0
	var x := Enemies.I.spawn("boss:" + id, c + Vector3(0, 0, -6.0), Geo.boss_level(id)); await wait(2.4 if id != Geo.DAIS.boss else Lady.ENTRY); _begin(c, ar.r - 4.0)
	var over := func() -> bool:
		if not is_instance_valid(x) or x.dead: return true
		m.left = snappedf(x.hpf, 0.001); return false
	await _until(over, float(job.get("most", 600.0)))
	if m.win and not Game.bosses_down.has(id): m.win = false; m["fled"] = true
	if m.win: m.left = 0.0

func _camp(lv: int, r: int, sd: int) -> void:
	var E := Enemies.I; var b := Geo.LEVEL.find(lv); if r == 4: Game.bosses_down[Geo.arena_in(b).boss] = true
	var l := range(E.camps.size()).filter(func(i): return E.camps[i].b == b and E.tier_of(E.camps[i]) == r and Geo.where(E.camps[i].p + Vector3.UP) == 0); if l.is_empty(): print("LAB NONE ", JSON.stringify(job)); return
	var ci: int = l[posmod(sd - 1, l.size())]; var c: Dictionary = E.camps[ci]; Weather.I.change(b, "clear", 3600.0); var a := rng.randf() * TAU; var from: Vector3 = c.p
	for i in 24:
		from = c.p + Vector3(cos(a), 0, sin(a)) * (34.0 - i * 0.5); if not _wet(from): break
		a += 0.6
	_go(from, c.p); await wait(0.3); _company(lv); E.paused = false; E.dir_t = 0.0; for i in 200: await get_tree().physics_frame; if c.live: break
	_begin(c.p, 160.0); m["n"] = int(c.left); await _until(func(): return not c.live, 300.0); E.paused = true

func _wave(w: int, goal: String) -> void:
	Game.asc = Asc.TOP; Game.top = w; Floors.put([w, [], ""]); Game.owed = 0; Game.recompute(); var W := Waves.I; W.paid = w - 1; Goals.next = goal; _company(Floors.level()); W._fight(w); Goals.next = ""; Game.ui.close_all()
	Weather.I.change(W.s.b, "clear", 3600.0); await get_tree().physics_frame; _begin(W.s.c, W.s.r - 3.0); m["n"] = int(W.s.all)
	await _until(func(): return W.s.ph != "fight", 420.0)
	if W.s.has("goal") and (W.s.goal.get("lost", false) or W.s.goal.k == "hunt" and W.s.goal.have >= W.s.goal.need): m["missed"] = true
	if W.s.has("goal"): m["goal_left"] = snappedf(W.s.goal.have / W.s.goal.need, 0.01)

func _dry(d: float) -> Vector3:
	## Somewhere to stand, so far from them.
	for i in 40:
		var q := P.global_position + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * d; q.y = World.I.height(q.x, q.z, q.y); if not _wet(q) and absf(q.y - P.global_position.y) < 4.0: return q
	return P.global_position
func _net(lv: int) -> void:
	## Bytes a second that the host sends to the room. Nobody dies, so both halves are the same fight. The guest is only a line that listens (tools/mate_lab.js).
	var main := get_parent(); main.to_title(); await wait(0.3); main.ui.menu.lobby.level = 0; main.start("host", ""); while not Game.playing or Net.room == "": await wait(0.1)
	P = Game.player; print("LAB ROOM ", Net.room); while Net.peers.is_empty(): await wait(0.1)
	await wait(1.0); Enemies.I.paused = true; Game.ui.want_lock = false; _arm(lv, int(job.get("seed", 1))); var b := Geo.LEVEL.find(lv); var at := Waves.I.site(b, 40.0); _go(at + Vector3(0, 0, 14), at); await wait(0.3); var out := {}
	for with in [false, true]:
		Enemies.I.clear(); Combat.I.clear(); if with: _company(lv); mate.god = true
		for i in 5: var q := at + Vector3(i * 3.0 - 6.0, 0, 0); q.y = World.I.height(q.x, q.z, q.y) + 1.0; var e := Enemies.I.spawn(EnemyDB.pick(Enemies.I.rng, b), q, lv * 0.97 + 0.2); e.maxhp *= 1000.0; e.hp = e.maxhp
		_begin(at, 60.0); P.god = true; var was := Net.bytes_out; while m.t < 60.0: await get_tree().physics_frame
		on = false; out["with" if with else "without"] = roundi((Net.bytes_out - was) / m.t); if with: out["casts"] = snappedf(mate.casts / m.t, 0.1); out["peers"] = Net.peers.size()
	print("LAB ", JSON.stringify(job.merged(out)))

var said_all := []
func _where(what: String, to: Vector3) -> void: print("MATE %s: %.0f m to go, %.1f m/s, health %d%%, down %s, order %s, %s, said %s" % [what, mate.global_position.distance_to(to), mate.velocity.length(), int(100.0 * mate.hp / mate.max_hp), mate.down, mate.orders.k, mate.plan.get("why", ""), said_all.map(func(s): return s[1])])
func _orders(lv: int) -> void:
	## Nobody can get hurt, and nobody but the teammate does anything. An answer counts when it comes within a second.
	var b := Geo.LEVEL.find(lv); var at := Waves.I.site(b, 40.0); _go(at, at + Vector3.FORWARD); await wait(0.3); _company(lv); if mate == null: return
	mate.god = true; P.god = true; var M := Mates.I; var said := []; var old: Callable = Net._h["matesay"]; Net._h["matesay"] = func(f, a): said.append([Fx.I.now, a[1]]); old.call(f, a)
	var ok := {}; var ack := {}; var far := func(q: Vector3) -> float: return Vector2(mate.global_position.x - q.x, mate.global_position.z - q.z).length()
	var tell := func(k: String, q := Vector3.INF, eid := 0) -> void: said.clear(); var t0 := Fx.I.now; M.order(mate, k, q, eid); await wait(1.0); ack[k] = said.any(func(s): return s[1] == "ack_" + k)
	var there: Vector3 = _dry(22.0); await tell.call("goto", there); await wait(5.0); ok["goto"] = far.call(there) < 5.0
	await tell.call("hold"); var post := mate.global_position; var home := P.global_position; P.teleport(_dry(26.0)); await wait(6.0); ok["hold"] = far.call(post) < 9.0
	await tell.call("follow"); await wait(6.0); ok["follow"] = far.call(P.global_position) < 9.0
	P.teleport(home); await wait(2.0); var l := []; for i in 5: var q: Vector3 = _dry(14.0 + i * 2.0); l.append(Enemies.I.spawn(EnemyDB.pick(Enemies.I.rng, b), q, lv * 0.97 + 0.2)); l[-1].maxhp *= 1000.0; l[-1].hp = l[-1].maxhp
	await wait(1.0); l.sort_custom(func(x, y): return x.global_position.distance_to(mate.global_position) < y.global_position.distance_to(mate.global_position)); var foe: Enemy = l[3]; await tell.call("attack", foe.global_position, foe.eid); var on_it := 0; for i in 240: await get_tree().physics_frame; on_it += int(is_instance_valid(foe) and mate.aim.distance_to(foe.center()) < foe.rad + 2.5)
	ok["attack"] = on_it > 140
	await tell.call("retreat"); await wait(4.0); var shot := 0; for i in 60: await get_tree().physics_frame; shot += int(mate.fire_t < 0.1)
	ok["retreat"] = far.call(P.global_position) < 9.0
	await tell.call("free"); await wait(3.0); ok["free"] = mate.plan.get("fire", [false, false]).has(true) or mate.fire_t < 2.0
	M.order(mate, "goto", there); await wait(4.0); P.god = false; P.iframe = 0.0; P.grace = 0.0; P.shaken = 0.0; P.hp = 1.0; P.hurt(1e6, 0, Vector3.ZERO, null); await tell.call("rescue"); var t := 1.0; while P.down and t < 13.0:
		await get_tree().physics_frame; t += 1.0 / 60.0; if job.has("trace") and int(t * 60.0) % 60 == 0: _where("rescue", P.global_position)
	ok["rescue"] = not P.down; if P.down: P._get_up(1.0)      # after 14 seconds they would be up without anybody
	P.god = true; Enemies.I.clear(); Combat.I.clear(); await wait(0.5); var sign: Vector3 = Comm.boss_spot()[0] if Comm.boss_spot().size() > 0 and Comm.boss_spot()[0] is Vector3 else World.I.stand(Geo.arena_in(b)); var from: float = far.call(sign); said_all = said; await tell.call("boss", sign)
	for i in 12: await wait(1.0); if job.has("trace"): _where("boss", sign)
	ok["boss"] = far.call(sign) < maxf(from - 30.0, 14.0) or said.any(func(s): return s[1] == "cant_boss")      # too far away is an answer as well
	Net._h["matesay"] = old; P.god = false; print("LAB ", JSON.stringify(job.merged({"ok": ok, "ack": ack, "rescue_t": snappedf(t, 0.1), "shot_in_retreat": shot})))

# ------------------------------------------------------------------ measuring
var turn_was := Vector3.ZERO; var turn_t := 9.0; var mate: Mate = null; var mate_at := Vector3.ZERO; var mate_down := false; var mate_why := ""
var dice := 0; var step_n := 0
var hp_was := 0.0; var was_down := false; var down_t := 0.0; var dealt_was := {}; var hurt_was := 99.0
const SKIP := 1.5               # seconds after which they have read enough, and press the key for it
var hushed := 0.0
func talking() -> bool: var b = Game.boss; return job.do == "boss" and is_instance_valid(b) and (b is Persona or b is Lady) and b.safe()
func _still(dt: float, talks: bool) -> void:
	## The longest time in which a boss lost nothing while somebody stood there to fight it: whether a fight comes to a stop.
	var b = Game.boss; if job.do != "boss" or not is_instance_valid(b): return
	if talks or P.down or b.hp < m.was_hp - 0.01: m.still = 0.0
	else: m.still += dt; if m.still > m.dry: m.dry = m.still; m.dry_at = m.t
	m.was_hp = b.hp
func _physics_process(dt: float) -> void:
	# sparks and footsteps throw the same dice as the monsters, and how many of them there are depends on what was before. So every step begins with fresh ones
	step_n += 1; seed(hash([dice, step_n])); if P == null or not on: return
	Game.ui.soft = false; Game.ui.want_lock = false      # without a window the mouse is in the corner, and would turn the view all the time
	for e in Enemies.I.units: if not e.has_meta("lab"): e.set_meta("lab", true); e.power.rng.seed = e.eid * 31 + int(job.get("seed", 1))      # every power has dice of its own, thrown by nobody
	_mighty(); var talks := talking(); hushed = hushed + dt if talks else 0.0; if talks: m.talk += dt
	else: m.t += dt      # somebody of the cast says something or becomes somebody else, and nothing can hurt them: that is no fight
	if hushed > SKIP and Game.boss is Persona: hushed = 0.0; Game.boss.hurry()
	_still(dt, talks); m.phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	for by in Enemies.I.dealt: var v: float = Enemies.I.dealt[by]; var w: float = dealt_was.get(by, 0.0); m.dealt[by] = m.dealt.get(by, 0.0) + (v - w if v >= w else v)
	for by in dealt_was: if not Enemies.I.dealt.has(by): dealt_was.erase(by)
	for by in Enemies.I.dealt: dealt_was[by] = Enemies.I.dealt[by]
	if mate:      # what the teammate really took from them. Nobody else counts it: who falls off a mountain or blows up is no work of anybody
		var gone := mate.kills - mate_kills; mate_kills = mate.kills
		for e in Enemies.I.units:
			var was: Array = health.get(e.eid, [e.maxhp, 0.0]); var did: float = e.credit.get(mate.pid, 0.0); m.lost += minf(did - was[1], maxf(was[0], 0.0)); health[e.eid] = [e.hp, did]
		for id in health.keys():
			if Enemies.I.by_id.has(id): continue
			if gone > 0: gone -= 1; m.lost += maxf(health[id][0], 0.0)
			health.erase(id)
	if mate: _watch(dt)
	if not P.down and P.hp < hp_was - 0.01:
		m.took += (hp_was - P.hp) / P.max_hp; var why := "%s %s" % P.cause; m.by[why] = m.by.get(why, 0.0) + (hp_was - P.hp) / P.max_hp
	elif not P.down and P.hp > hp_was: m.back += (P.hp - hp_was) / P.max_hp
	if P.hurt_t < hurt_was and P.hurt_t < 0.05:
		m.hits += 1; if job.has("trace"): print("HIT %.1f s, %d%% left, %s, fear %.1f, going %s%s, %.1f dashes | %s" % [m.t, int(100.0 * P.hp / P.max_hp), " ".join(P.cause), hero.fear, hero.go.snapped(Vector3.ONE * 0.1), " fast" if hero.fast else "", P.dashes, "; ".join(around)])
	if job.has("trace"): around = _around()
	hurt_was = P.hurt_t; m.low = minf(m.low, P.hp / P.max_hp); _loot()
	if P.down and not was_down: m.falls += 1; m.took += hp_was / P.max_hp; down_t = 0.0; m.again = m.get("again", 0) + int(m.t - m.get("up_at", -99.0) <= 10.0); if m.first < 0.0: m.first = m.t
	if was_down and not P.down: m.saved = m.get("saved", 0) + 1; m.up_at = m.t      # and not by the lab, which sees to was_down itself
	was_down = P.down; hp_was = P.hp
	if P.down:
		P.dead_t = 99.0      # lives are unlimited in here so that a defeat does not end it all, and then the game would carry them off to town after 14 seconds. In a real run they lie there until the mate comes
		down_t += dt; if not talks: m.lying += dt
		P.bot = {"x": 1}; if Game.all_down(): lost_t += dt
		if lost_t > UP_AFTER:
			lost_t = 0.0; m.wipes += 1; m.up_at = -99.0; P._get_up(1.0); _whole(); if mate: mate.get_up(1.0); mate.hp = mate.max_hp; mate_down = false; Mates.I.alone = 0.0
			Game._lost = 0.0; was_down = false
		return
	lost_t = 0.0; hero.step(self, dt); _mighty(); if job.has("trace") and int(m.t * 60.0) % 600 == 0: print("AT %.0f s, %d%% health, %.0f m from the middle, foe %s %.0f m away, %s, left: %s" % [m.t, int(100.0 * P.hp / P.max_hp), P.global_position.distance_to(hero.mid), hero.foe.type if is_instance_valid(hero.foe) and hero.foe is Enemy else "-", hero.foe.global_position.distance_to(P.global_position) if is_instance_valid(hero.foe) else 0.0, "in sight" if hero.sees else "hidden", Enemies.I.units.map(func(e): return "%s %d%% %s" % [e.type, int(e.hpf * 100), e.position.round()])])
var health := {}; var mate_kills := 0; var mate_hp := 0.0; var lost_t := 0.0; var spilt := 0      # coins on the ground that are still theirs

class Legs extends MateLegs:
	## They look for a way for so many microseconds a step, which is another way on a busy computer. Here they look until they have it.
	func _work(_slice: int) -> void: super(10000000)
class Pace extends MateKit.Pace:
	func step(kit: Dictionary, who: Node3D, level: int, dt: float, _usec := 0) -> void: super(kit, who, level, dt, 10000000)
func _watch(dt: float) -> void:
	## What the teammate does, and what about it would get on somebody's nerves.
	if not mate.legs is Legs: mate.legs = Legs.new()      # it gets new ones wherever it is put down
	var c := mate.center(); var gone := mate.global_position.distance_to(mate_at); var v := Vector2(mate.velocity.x, mate.velocity.z).length(); m.mup += dt
	if gone > 5.0: m.mcarried += 1; _note("carried %.0f m" % gone)
	elif not mate.down and mate.step.get("wish", Vector3.ZERO).length() > 0.5 and gone < 0.02: m.mstuck += dt
	mate_at = mate.global_position; m.mfar += mate_at.distance_to(P.global_position) * dt
	if mate.down and not mate_down: m.mfalls += 1; _note("down")
	if mate_down and not mate.down: m.saves += 1
	mate_down = mate.down; if mate.hp < mate_hp: m.mtook += (mate_hp - mate.hp) / mate.max_hp
	mate_hp = mate.hp; if mate.down: return
	var w: Vector3 = mate.step.get("wish", Vector3.ZERO); w.y = 0.0      # back and forth within a third of a second: somebody who cannot make up their mind
	if w.length() > 0.3: w = w.normalized(); m.mturns += int(turn_t < 0.33 and w.dot(turn_was) < -0.5 and turn_was != Vector3.ZERO); turn_t = 0.0 if w.dot(turn_was) < 0.5 else turn_t + dt; turn_was = w
	var why: String = str(mate.plan.get("why", "")); if why != mate_why: m.mflips += 1; mate_why = why
	m.whys[why] = m.whys.get(why, 0.0) + dt; if mate.plan.get("fire", [false, false]).has(true): m.mfire += dt
	for z in Combat.I.teles: if z.has("c") and z.c.team == 1 and z.get("dmg", 0.0) > 0.0 and z.t > 0.4: var o: Vector3 = c - z.pos; o.y = 0.0; if ((o - z.dir * clampf(o.dot(z.dir), 0.0, z.len)).length() < z.w if z.has("len") else o.length() < z.r): m.mred += dt; break
	for z in Combat.I.zones: if z.c.team == 1 and Vector2(c.x - z.pos.x, c.z - z.pos.z).length() < z.r and absf(c.y - z.pos.y) < 3.0: m.mred += dt; break
	if P.down: m.helpt += dt; if mate.help_t <= 0.0 and mate_at.distance_to(P.global_position) > 4.0 and v < 1.0: m.nohelp += dt      # stands about while somebody is down
	elif is_instance_valid(hero.foe) and P.holding[0]:      # between somebody and what they shoot at
		var eye := P.cam.global_position; var to: Vector3 = hero.foe.center() - eye; var s := clampf((c - eye).dot(to) / maxf(to.length_squared(), 0.01), 0.0, 1.0); if s > 0.0 and s < 0.95 and (eye + to * s).distance_to(c) < 0.9: m.mblock += dt
func _note(what: String) -> void: if job.has("trace"): print("MATE %.1f s, %s, %.0f m from you, %s: %s" % [m.t, what, mate.global_position.distance_to(P.global_position), mate.plan.get("why", ""), mate.cause])

var around := []
func _around() -> Array:
	## What is about to hit them, in words, and whether they know about it.
	var c := P.center(); var out := []; var knows := func(t: float) -> String: return "known" if t <= Fx.I.now else "NOT SEEN"
	for z in Combat.I.teles:
		if not z.has("c") or z.c.team == 0 or z.dur - z.t > 0.05: continue
		var o: Vector3 = c - z.pos; o.y = 0.0; var deep: float = z.w - (o - z.dir * clampf(o.dot(z.dir), 0.0, z.len)).length() if z.has("len") else z.r - o.length()
		if deep > -1.5: out.append("mark, %.1f m deep in it, shown for %.1f s, %s" % [deep, z.t, knows.call(z.get("lab", INF))])
	for q in Combat.I.projs: if q.c.team == 1 and q.pos.distance_to(c) < 3.0: out.append("%s %.1f m away, %.0f m/s, %s" % [q.d.id, q.pos.distance_to(c), q.vel.length(), knows.call(q.get_meta("lab", INF))])
	if Barrage.I and not Barrage.I.live.is_empty(): var g := Barrage.I.touch(c, Barrage.I.now); if not g.is_empty(): out.append("volley %.2f m away, %.1f s old, %.0f m/s, %s" % [g[0], Barrage.I.now - g[1].t0, g[1].s, knows.call(g[1].get_meta("lab", INF))])
	for g in Combat.I.rings: if g.c.team == 1: var d: float = Vector2(c.x - g.pos.x, c.z - g.pos.z).length() - g.r; if absf(d) < 2.0: out.append("ring %.1f m away, %.0f m/s, feet at %.1f, %s" % [d, g.sp, P.global_position.y - g.pos.y, knows.call(g.get("lab", INF))])
	for e in Enemies.I.units: var d: float = e.global_position.distance_to(P.global_position) - e.rad; if d < 2.5: out.append("%s %.1f m away" % [e.type, d])
	return out

func _loot() -> void:
	var lie: int = Game.drops.loose(); m.gold += Game.gold - PURSE + lie - spilt; spilt = lie; Game.gold = PURSE
	for o in Game.drops.items:
		if m.seen.has(o.id): continue
		m.seen[o.id] = true; if o.it is Dictionary: m.pots += 1
		elif o.it.begins_with("m:"): m.mods += 1

func _sum() -> Dictionary:
	var mine: float = m.dealt.get(Net.my_id, 0.0); var all: float = mine + m.lost; var by := {}; for w in m.by: by[w.strip_edges()] = snappedf(m.by[w], 0.01)
	var more := {}; var T := maxf(m.t, 0.1); if mate: more = {"role": mate.role, "mhp": roundi(mate.max_hp), "mperks": mate.perks, "mslots": mate.powers.map(func(p): return " ".join(p.slots.filter(func(s): return s != ""))), "force_line": snappedf(float(mate.kit.get("force", 0.0)) / MateKit.line(Mates.level()), 0.001), "theme": mate.kit.get("theme", ""), "mfalls": m.mfalls, "mtook": snappedf(m.mtook, 0.01), "saved": m.saved, "again": m.get("again", 0), "saves": m.saves, "helpt": snappedf(m.helpt, 0.1), "nohelp": snappedf(m.nohelp, 0.1), "mfar": snappedf(m.mfar / T, 0.1), "mstuck": snappedf(m.mstuck, 0.1), "mcarried": m.mcarried, "mred": snappedf(m.mred, 0.1), "mblock": snappedf(m.mblock, 0.1), "mflips": m.mflips, "mturns": m.mturns, "mfire": snappedf(m.mfire / T, 0.01), "mms": snappedf((Mate.prof - m.mcost) / 1000.0 / (T * 60.0), 0.001), "whys": m.whys}
	return {"win": m.win, "t": snappedf(m.t, 0.1), "falls": m.falls, "wipes": m.wipes, "first": snappedf(m.first, 0.1), "took": snappedf(m.took, 0.001), "back": snappedf(m.back, 0.001), "hits": m.hits, "low": snappedf(m.low, 0.01),
		"dealt": roundf(all), "share": snappedf(mine / maxf(all, 1.0), 0.001), "lands": snappedf(mine / maxf(forecast * m.t, 1.0), 0.001), "gold": m.gold, "mods": m.mods, "pots": m.pots, "drank": m.drank, "n": m.n, "kills": int(Game.stats.kills) - (m.kills if job.do != "boss" else 0),
		"dist": snappedf(m.dist / maxf(m.t * 60.0, 1.0), 0.1), "fire": snappedf(m.fire / maxf(m.t, 0.1), 0.01), "stuck": snappedf(m.stuck, 0.1), "lying": snappedf(m.lying, 0.1), "talk": snappedf(m.talk, 0.1), "dry": snappedf(m.dry, 0.1), "dry_at": snappedf(m.dry_at, 0.1), "walks": m.walks, "err": snappedf(m.err / maxf(m.errn, 1.0), 0.01), "blind": snappedf(m.blind / maxf(m.t, 0.1), 0.01), "phys": snappedf(m.phys / maxf(m.t * 60.0, 1.0) * 1000.0, 0.01), "real": m.real, "by": by}.merged({"left": m.left} if m.has("left") else {}).merged({"missed": true} if m.has("missed") else {}).merged({"fled": true} if m.has("fled") else {}).merged({"goal_left": m.goal_left} if m.has("goal_left") else {}).merged(more)

# ------------------------------------------------------------------ the person
var hero := Person.new()
class Person:
	## Knows only what they have noticed, a moment after it was there, aims with a hand that shakes, and walks to where it looks emptiest to them.
	var mid := Vector3.ZERO; var room := 60.0      # where the fight is, and how far they may stray
	var foe: Node3D = null; var foe_t := 0.0; var trail: Array = []      # where it was lately
	var off := Vector2.ZERO; var go := Vector3.ZERO; var fast := false; var think := 0.0;      # go: which keys, so seen from where they look. -z is forward
	var side := 1.0; var side_t := 0.0
	var sip_t := 0.0; var stuck_t := 0.0; var free_t := 0.0; var free := Vector3.ZERO; var last := Vector3.ZERO; var sees := false; var fear := 0.0; var aid := false; var far_t := 0.0; var lost := 0.0; var falls := []      # lost: seconds without seeing whom they want to shoot. falls: [where, in how many seconds, how wide] something lobbed comes down

	func step(L, dt: float) -> void:
		var P: Player = L.P; var k: Dictionary = L.k
		if k.react > 5.0: P.bot = {"x": 1}; return
		if k.turn > 1e5: _robot(L); return
		_look(L, dt); think -= dt
		if think <= 0.0: think = 0.1; _notice(L); _walk(L)
		_drink(L, dt); var keys := {"x": 1}
		if go != Vector3.ZERO: keys[Game.KEYS["fwd"][0]] = go.z < -0.38; keys[Game.KEYS["back"][0]] = go.z > 0.38; keys[Game.KEYS["right"][0]] = go.x > 0.38; keys[Game.KEYS["left"][0]] = go.x < -0.38
		keys[Game.KEYS["dash"][0]] = fast; if P.swim: keys[KEY_SPACE] = true
		if foe != null and sees and not L.talking() and foe.center().distance_to(P.center()) < (7.0 + foe.rad if L.near else 48.0) and _miss(P) < 0.16 + foe.rad / maxf(foe.center().distance_to(P.center()), 1.0): keys["fire0"] = true; keys["fire1"] = true; L.m.fire += dt
		lost = 0.0 if foe == null or sees else lost + dt
		# they look for a way round. Finding one is not what is tested here: after ten seconds they have found it
		far_t = 0.0 if foe == null or sees and foe.global_position.distance_to(P.global_position) < 32.0 else far_t + dt
		if far_t > 10.0: far_t = 0.0; _round(L)
		if foe: L.m.blind += 0.0 if sees else dt; if keys.has("fire0"): L.m.err += rad_to_deg((-P.sight.z).angle_to(foe.center() - P.cam.global_position)); L.m.errn += 1
		if aid and L.mate != null and L.mate.down and L.mate.global_position.distance_to(P.global_position) < Rescue.REACH - 0.4: keys[Game.KEYS["use"][0]] = true; keys.erase(Game.KEYS["fwd"][0]); keys.erase(Game.KEYS["back"][0]); keys.erase(Game.KEYS["left"][0]); keys.erase(Game.KEYS["right"][0])      # they stay with a friend until they are up
		P.bot = keys; _hop(L); if foe: L.m.dist += foe.global_position.distance_to(P.global_position)
		# wedged in: everybody tries the other way after a moment
		var moved := P.global_position.distance_to(last); last = P.global_position; stuck_t = stuck_t + dt if go != Vector3.ZERO and moved < 1.5 * dt else maxf(stuck_t - dt * 2.0, 0.0); free_t -= dt
		if stuck_t > 0.0: L.m.stuck += dt
		if stuck_t > 0.7: stuck_t = 0.0; free_t = 0.8; free = go.rotated(Vector3.UP, L.rng.randf_range(1.2, 2.6) * (1.0 if L.rng.randf() < 0.5 else -1.0)); P.jbuf = 0.14

	func _round(L) -> void:
		var P: Player = L.P; var at := foe.global_position
		for i in 60:
			var q := at + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (10.0 + i * 0.2); q.y = World.I.height(q.x, q.z, at.y)
			if L._wet(q) or absf(q.y - at.y) > 9.0 or not Combat.I._ray(q + Vector3.UP * 1.6, foe.center(), 1 | 8).is_empty(): continue
			P.global_position = q + Vector3.UP * 0.3; P.velocity = Vector3.ZERO; lost = 0.0; L.m.walks += 1; if L.mate and not L.mate.down: L.mate.put(MateLegs.beside(P, Mates.I.rng)); L.mate_at = L.mate.global_position
			return
	func _robot(L) -> void:
		var P: Player = L.P; var e: Node3D = Game.boss if is_instance_valid(Game.boss) else Combat.I.nearest(P.global_position, 120.0, 0, {}); if e == null: P.bot = {"x": 1}; return
		var d: Vector3 = (e.center() - P.cam.global_position).normalized(); P.yaw = atan2(-d.x, -d.z); P.pitch = asin(clampf(d.y, -1.0, 1.0)); L.m.fire += 1.0 / 60.0; var a := fmod(L.m.t, 5.0) < 2.5; L.m.dist += e.global_position.distance_to(P.global_position)
		P.bot = {"fire0": true, "fire1": true, KEY_W: e.global_position.distance_to(P.global_position) > (2.0 if L.near else 11.0) + e.rad, KEY_A: a, KEY_D: not a}

	# ---- who to shoot
	func _pick(L) -> void:
		var P: Player = L.P; var best := 1e9; var b: Node3D = null; var g := Goals.of("wave"); var hunt: Node3D = Goals.runner(g) if not g.is_empty() and g.k == "hunt" else null
		for e in Enemies.I.list:
			if e.dead or e.is_dummy(): continue
			var d: float = e.global_position.distance_to(P.global_position); var way: float = P.look_dir().dot((e.center() - P.center()).normalized()); var v := d * (1.6 - 0.6 * way)
			if e == foe: v *= 0.65
			if e == hunt: v *= 0.15
			if e.boss: v = minf(v, 26.0) * 0.8      # what they came for
			if not _clear(P, e): v += 30.0
			if not g.is_empty() and g.k == "guard": v += e.global_position.distance_to(g.p) * 0.7
			if v < best: best = v; b = e
		if b != foe: foe = b; trail.clear()
	func _clear(P: Player, e: Node3D) -> bool: return Combat.I._ray(P.center() + Vector3.UP * 0.6, e.center(), 1 | 8).is_empty()

	func _look(L, dt: float) -> void:
		## The eyes are behind by as long as it takes to react, the mind makes up for some of it, and the hand shakes.
		var P: Player = L.P; var k: Dictionary = L.k; foe_t -= dt; if foe_t <= 0.0 or not is_instance_valid(foe) or foe.dead: foe_t = L.rng.randf_range(0.35, 0.7); if not is_instance_valid(foe): foe = null
		if foe_t > 0.3 and foe_t + dt >= 0.35 or foe == null: _pick(L); if foe: sees = _clear(P, foe)
		var want := Vector2(P.yaw, -0.05); var shake := deg_to_rad(k.sway); off = off * exp(-dt / 0.35) + Vector2(L.rng.randfn(), L.rng.randfn()) * shake * sqrt(1.0 - exp(-2.0 * dt / 0.35))
		if foe:
			trail.append([foe.center(), dt]); var lag: float = k.react * 0.6; var i := trail.size() - 1; var back := 0.0
			while i > 0 and back < lag: back += trail[i][1]; i -= 1
			var was: Vector3 = trail[i][0]; var j := maxi(i - 9, 0); var v: Vector3 = (was - trail[j][0]) / maxf((i - j) * dt, dt) if i > j else Vector3.ZERO; if v.length() > 40.0: v = Vector3.ZERO
			while trail.size() > 60: trail.pop_front()
			var from := P.cam.global_position; var fly: float = was.distance_to(P.center()) / L.speed; var to := was + v * (back + fly) * float(k.lead); var d := (to - from).normalized(); want = Vector2(atan2(-d.x, -d.z), asin(clampf(d.y, -1.0, 1.0))) + off
		elif mid.distance_to(P.global_position) > 4.0: want.x = atan2(P.global_position.x - mid.x, P.global_position.z - mid.z)
		var by := Vector2(angle_difference(P.yaw, want.x), want.y - P.pitch); aimed = by; var top := deg_to_rad(k.turn) * dt; by = (by * (1.0 - exp(-dt * 14.0))).limit_length(top); P.yaw += by.x; P.pitch = clampf(P.pitch + by.y, -1.45, 1.4)
	var aimed := Vector2.ZERO
	func _miss(_p: Player) -> float: return aimed.length()

	# ---- what they have noticed
	func _news(L, at: Vector3, chance: float) -> float:
		## When they will have noticed it. Never, sometimes. What happens behind them stays unnoticed for as long as it is there, except right at their feet.
		var P: Player = L.P; var o := at - P.center(); if o.length() > 7.0 and P.look_dir().dot(o.normalized()) < 0.35: return -1.0
		return Fx.I.now + L.k.react * L.rng.randf_range(0.75, 1.6) if L.rng.randf() < chance else INF
	func _notice(L) -> void:
		var C := Combat.I
		for z in C.teles: if z.has("c") and z.c.team == 1 and z.dmg > 0.0 and not z.has("lab"): var t := _news(L, z.pos if not z.has("dir") else Geometry3D.get_closest_point_to_segment(L.P.center(), z.pos, z.pos + z.dir * z.len), L.k.see); if t >= 0.0: z["lab"] = t
		for g in C.rings: if g.c.team == 1 and not g.has("lab"): var t := _news(L, L.P.center().move_toward(g.pos, 3.0), L.k.see); if t >= 0.0: g["lab"] = t
		for z in C.zones: if z.c.team == 1 and not z.has_meta("lab"): var t := _news(L, z.pos, L.k.see); if t >= 0.0: z.set_meta("lab", t)
		for p in C.projs: if p.c.team == 1 and not p.dead and not p.has_meta("lab") and p.pos.distance_squared_to(L.P.center()) < 900.0: var t := _news(L, p.pos, L.k.dodge); if t >= 0.0: p.set_meta("lab", t)
		if Barrage.I: for v in Barrage.I.live: if not v.has_meta("lab"): var t := _news(L, v.at, sqrt(L.k.dodge)); if t >= 0.0: v.set_meta("lab", t)

	func _threats(L) -> Array:
		## What is in the air and they keep an eye on: [where, how fast, how thick]. The nearest ones, as many as they can follow.
		var c: Vector3 = L.P.center(); var now := Fx.I.now; var out := []
		falls = []
		for p in Combat.I.projs:
			if p.c.team == 0 or p.dead or p.get_meta("lab", INF) > now: continue
			var o: Vector3 = p.pos - c; if o.length_squared() > 900.0: continue
			if p.g > 0.3 and p.xr > 1.0:      # lobbed: people look at where it will land
				var G: float = p.g * 14.4; var h: float = maxf(p.pos.y - L.P.global_position.y, 0.0); var s: float = (p.vel.y + sqrt(maxf(p.vel.y * p.vel.y + 2.0 * G * h, 0.0))) / G; falls.append([p.pos + Vector3(p.vel.x, 0, p.vel.z) * s, s, p.xr])
			elif o.dot(p.vel) < 0.0: out.append([p.pos, p.vel, 0.95 + 0.6 * p.xr, o.length_squared()])
		for e in Enemies.I.units:      # somebody who jumps or charges at them is a shot as well
			if e.dead or e.boss or not e.pounce and e.dash_go <= 0.0: continue
			var o: Vector3 = e.center() - c; var v: Vector3 = e.dash_dir * 24.0 if e.dash_go > 0.0 else e.vel; if o.length() < 18.0 and o.dot(v) < 0.0 and o.length() / maxf(v.length(), 1.0) > L.k.react * 0.5: out.append([e.center(), v, e.rad + 1.3, o.length_squared()])
		var B := Barrage.I; if B: for v in B.live:
			var age := B.now - v.t0; if age < 0.0 or v.get_meta("lab", INF) > now: continue
			var r := v.far(age); var o := c - v.at; o.y = 0.0; var reach := 15.0
			if v.row == Vector3.ZERO: var d := o.length(); if d < minf(r * v.k0, r * v.k1) - 4.0 or d > maxf(r * v.k0, r * v.k1) + reach: continue
			for i in v.dirs.size():
				if not v.ends.is_empty() and age > v.ends[i]: continue
				var a := v.spot(i, age); var q := a - c; if absf(q.x) > reach or absf(q.z) > reach or absf(q.y) > 9.0: continue
				var w := (v.spot(i, age + 0.3) - a) / 0.3; if q.dot(w) < 0.0 or q.length_squared() < 4.0: out.append([a, w, v.size + Barrage.BODY + 0.12, q.length_squared()])
		if out.size() > L.k.eyes: out.sort_custom(func(a, b): return a[3] < b[3]); out.resize(L.k.eyes)
		return out

	# ---- where to
	func _walk(L) -> void:
		var P: Player = L.P; var k: Dictionary = L.k; var C := Combat.I; var now := Fx.I.now; var c := P.center(); var g := Goals.of("wave"); side_t -= 0.1; if side_t <= 0.0: side_t = L.rng.randf_range(0.9, 2.8); side = -side if L.rng.randf() < 0.7 else side
		if free_t > 0.0: go = free; fast = false; return
		var marks := C.teles.filter(func(z): return z.get("lab", INF) <= now); var pools := C.zones.filter(func(z): return z.get_meta("lab", INF) <= now); var shots := _threats(L)
		var close := Enemies.I.units.filter(func(e): return not e.dead and not e.is_dummy() and e.global_position.distance_squared_to(c) < 144.0)
		# where they would like to be if nothing was in the air
		var want := P.global_position; var keep := 0.0
		if foe: var o := P.global_position - foe.global_position; o.y = 0.0; keep = (1.6 if L.near else ((float(k.keep) if foe is Boss else 11.0) if sees else 5.0)) + foe.rad; want = foe.global_position + (o.normalized() * keep if o.length() > 0.1 else Vector3.RIGHT * keep) + (o.normalized().cross(Vector3.UP) * side * 5.0 if sees else Vector3.ZERO)
		var pal: Mate = L.mate if L.mate != null and L.mate.down else null; aid = pal != null and P.hp > P.max_hp * 0.35 and pal.down_t > k.react * 3.0 + 1.0; if aid: want = pal.global_position
		if lost > 2.0 and not aid: var o := (P.global_position - foe.global_position) * Vector3(1, 0, 1); want = foe.global_position + o.normalized().rotated(Vector3.UP, (0.9 if fmod(lost, 20.0) < 10.0 else -0.9)) * clampf(o.length(), 8.0, 24.0)      # round the corner, and when that does not help, round the other one
		if not g.is_empty() and g.k == "hold": want = g.p + (want - g.p).limit_length(Goals.HOLD_R - 2.5)
		elif not g.is_empty() and g.k == "guard": want = g.p + (want - g.p).limit_length(16.0)
		if foe == null: want = mid
		var best := 1e9; var to := Vector3.ZERO; var run := false; var bad := 0.0; var idle := 0.0
		for i in 17:
			var a := P.yaw + (i - 1) * TAU / 8.0; var sp := (9.4 if P.fire_t < 0.35 else 12.0) if i > 8 else 8.0; var u := Vector3.ZERO if i == 0 else Vector3(sin(a), 0, cos(a)); if i > 8 and u.dot(P.aim_flat()) < 0.3: continue      # nobody sprints backwards
			var risk := 0.0
			if i > 0: for q: float in [1.6, 3.2]: var p := P.global_position + u * q; if World.I.blocked(p.x, p.z, p.y): risk += 1.6 / q
			if i > 0: var p := P.global_position + u * 3.0; if World.I.lava(p.x, p.z, p.y) or not P.swim and World.I.sea(p.x, p.z, p.y, 0.8): risk += 3.0
			var end := P.global_position + u * sp * 0.6; var out := Vector2(end.x - mid.x, end.z - mid.z).length() - room; if out > 0.0: risk += 0.5 + out * 0.3
			for z in marks:      # where will I be when it goes off, and how deep in it?
				var left: float = z.dur - z.t; if left > 2.2: continue
				var o: Vector3 = c + u * sp * minf(left, 1.2) - z.pos; o.y = 0.0; var deep: float = z.w + 0.9 - (o - z.dir * clampf(o.dot(z.dir), 0.0, z.len)).length() if z.has("len") else z.r + 0.7 - o.length()
				if deep > 0.0: risk += (2.0 + 0.45 * deep) * (1.5 if left < 0.7 else 1.0)
			for q in falls:
				if q[1] > 2.0: continue
				var o: Vector3 = c + u * sp * minf(q[1], 1.2) - q[0]; o.y = 0.0; var deep: float = q[2] + 0.7 - o.length(); if deep > 0.0: risk += (1.6 + 0.45 * deep) * (1.5 if q[1] < 0.7 else 1.0)
			for q in shots:      # how close does each of them come?
				var o: Vector3 = q[0] - c; var v: Vector3 = q[1] - u * sp; var s := clampf(-o.dot(v) / maxf(v.length_squared(), 0.01), 0.0, 0.9); o += v * s; o.y = maxf(absf(o.y) - Barrage.TALL, 0.0); var gap: float = o.length() - q[2]
				if gap < 0.35: risk += (2.6 if gap < 0.0 else 0.8) * (1.25 - s)
			for z in pools: for s: float in [0.15, 0.5]: var p := c + u * sp * s; if Vector2(p.x - z.pos.x, p.z - z.pos.z).length() < z.r + 0.3: risk += 0.9
			for e: Enemy in close: var d := Vector2(end.x - e.global_position.x, end.z - e.global_position.z).length() - e.rad; if not L.near and d < 6.0: risk += (6.0 - d) * 0.3
			if i == 0: idle = risk
			var v: float = risk + end.distance_to(want) * 0.09 + (0.12 if i > 8 else 0.0) + L.rng.randf() * float(k.slip) * 0.6
			if v < best: best = v; to = Vector3.ZERO if i == 0 else Vector3(sin((i - 1) * TAU / 8.0), 0, cos((i - 1) * TAU / 8.0)); run = i > 8; bad = risk
		fear = bad; go = to; fast = run
		# no way out on foot: a dash, which nothing can touch
		if bad > 2.2 and P.dashes >= 1.0 and P.dash_t <= 0.0 and L.rng.randf() < k.dash: dash = true
	var dash := false
	func _hop(L) -> void:
		var P: Player = L.P
		if dash: dash = false; P._dash()
		var c := P.global_position
		for g in Combat.I.rings: if g.c.team == 1 and g.get("lab", INF) <= Fx.I.now and not g.has("hop"): var x: float = Vector2(c.x - g.pos.x, c.z - g.pos.z).length() - g.r; if x > 0.0 and x < g.sp * 0.2: g["hop"] = true; P.jbuf = 0.14
		if P.jbuf <= 0.0 and P.is_on_floor() and L.rng.randf() < 0.0022: P.jbuf = 0.14      # everybody hops about a little

	func _drink(L, dt: float) -> void:
		var P: Player = L.P; if P.hp < P.max_hp * 0.6 and is_instance_valid(Game.boss) and Game.drinks.soup > 0 and Game.buff.soup <= 0.0: Game.drink("soup"); L.m.drank += 1
		if P.hp > P.max_hp * L.k.sip or Game.drinks.cola <= 0: sip_t = L.rng.randf_range(0.3, 1.2) + L.k.react; return
		sip_t -= dt; if sip_t <= 0.0: sip_t = 1.0; Game.drink("cola"); L.m.drank += 1
