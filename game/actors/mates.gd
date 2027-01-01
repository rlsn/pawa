class_name Mates
extends Node
## Keeps the AI teammates. The host makes them and runs them; everybody else hears who there is ("mates") and draws them.
## Whoever becomes the host goes on with the ones it was drawing, so nobody goes missing and nobody is there twice.
## Humans are Game.players(). Whoever stands on your side in a fight is Game.crew(), and that is them as well.

signal changed

static var I: Mates
static var here: Array[Mate] = []      # those that this machine runs: empty for guests, and for everybody without one
const PID := -101              # of the first one, then downwards. Numbers below zero are nobody in the room, see Net.send_to
const MOST := 1                # how many you can have. Everything else counts with a list
const FULL := 6                # people in a room, see server.js. Humans come first: one of these makes room for them
const ORDERS := ["follow", "hold", "attack", "goto", "rescue", "retreat", "free", "boss"]

const HOPE := 45.0             # seconds for which the run goes on while every human is down and one of these is not. They get there in time, or not at all
const REST := 30.0             # seconds before another one comes, when the last one left in the middle of a fight. It is no way to heal
static var weight := 0.5       # what one adds to the health of monsters, next to 1 for a human, see Enemy.crowd. The lab says how much
static var boss_weight := 0.15      # and to the health of a boss. A human doubles it, and one of these does far less to a boss than a human

const LEAD := 1.0              # how much closer one with Team Lead seems to monsters, see Enemy.LEAD. At 1 not at all: they go for whoever is nearest

static var all: Array[Mate] = []      # the same as list, for those who ask thousands of times
var list: Array[Mate] = []
var alone := 0.0               # how long all humans have been down
var rest := 0.0
var coming := {}               # the next one, as long as its build is being worked out, see _bring
var rng := RandomNumberGenerator.new()
var hits := {}                 # the host: pid -> what its shots did in this step, see Combat.bill

func _init() -> void: I = self; all = list
func _ready() -> void:
	rng.randomize(); Comm.listen()
	Net.on("mates", func(_f, a): if not Net.is_host and Game.playing and not a.is_empty() and a[0] is Array: hear(a[0]))
	Net.on("matepos", func(_f, a): var m := by_id(a[0]); if m and m.remote: m.unpack(a[1]))
	Net.on("matecast", func(_f, a): var m := by_id(a[0]); if m and m.remote: m.heard_cast(a.slice(1)))
	Net.on("matedown", func(_f, a): var m := by_id(a[0]); if m: m.down = true; Fx.boom(m.center(), 3.0, 0, Game.HERO_COLORS[m.color]); Sfx.at("down", m.center(), -4.0))
	Net.on("mateup", func(f, a): var m := by_id(a[0]); if Net.is_host and m: m.get_up(1.0 if Game.has_perk(f, "aid") else 0.3); tell())
	Net.on("mateforce", func(_f, a): var m := by_id(a[0]) if a.size() == 2 and a[0] is int else null; if m and m.remote and a[1] is float and is_finite(a[1]) and a[1] > 0.0: m.kit["force"] = a[1])
	Net.on("matesip", func(_f, a): var m := by_id(a[0]) if a.size() == 2 and a[0] is int else null; if m: m.sipped(a[1]))
	Net.on("matesay", func(_f, a): var m := by_id(a[0]); if m: MateTalk.show(m, a[1], a[2]))
	Net.on("mateask", _on_ask)
	Net.host_changed.connect(_host_changed); Net.peer_in.connect(_peer_in)

func _peer_in(id: int) -> void:
	if not Net.is_host or list.is_empty(): return
	if Net.peers.size() + 1 + list.size() > FULL: dismiss(list.back(), "bye_full"); rest = 0.0
	Net.send_to(id, "mates", [state()])

static func name_of(id: int) -> String: var m := I.by_id(id) if I else null; return m.pname if m else "Someone"
static func build_of(id: int) -> Array: var m := I.by_id(id) if I else null; return m.powers.map(func(p): return p.slots.filter(func(s): return s != "").map(Mods.base)) if m else []
static func has_perk(id: int, k: String) -> bool: var m := I.by_id(id) if I else null; return m != null and m.has(k)
static func post(id: int, op: String, a: Array) -> void:
	## A message to somebody who has no game of their own. Only what is done to them matters, see Net.send_to.
	var m := I.by_id(id) if I else null; if m == null: return
	match op:
		"bump": if not m.remote: m.bump(a)
		"revive":
			if Net.is_host: m.get_up(1.0 if Game.has("aid") else 0.3); I.tell()
			else: Net.to_host("mateup", [id])
func flush() -> void:
	for id in hits: Enemies.I._on_hit(id, [hits[id]])
	hits.clear()

func by_id(id: int) -> Mate:
	for m in list: if m.pid == id: return m
	return null

# ------------------------------------------------------------------ calling and ordering
func can_call() -> String:
	## "" or why not, for Loc.
	if not Game.playing or Game.player == null or Game.ended: return "Not right now"
	if Game.practice: return "Not in the practice room"
	if not Net.is_host: return "Only the host can call an AI teammate"
	if Game.player.down: return "Not right now"
	if list.size() >= MOST: return "Your AI teammate is already here"
	if is_instance_valid(Game.boss): return "Not in the middle of a boss fight"      # its health would change under your hands
	if Game.players().size() + list.size() >= FULL: return "The room is full"
	if not coming.is_empty(): return "Your AI teammate is on its way"
	if rest > 0.0: return "Your AI teammate is catching its breath"
	return ""
static func weigh(p: Vector3, r: float, boss := false) -> float:
	## How much stronger monsters at this place are because of them. Nothing without one.
	var n := 0.0; for m in here: if m.global_position.distance_to(p) < r: n += boss_weight if boss else weight
	return n
static func hope() -> bool:
	## Every human is down, but somebody is on the way to get them up.
	return I != null and I.alone < HOPE and I.list.any(func(m): return not m.down)
static func last_hope() -> String:
	## Its name, while everything hangs on it.
	if I == null or I.alone <= 0.0: return ""
	for m in I.list: if not m.down: return m.pname
	return ""

func call_in(role := "auto") -> void:
	## It takes a moment: working out a build is too much for one picture. Meanwhile there is a light where it will land.
	if can_call() != "": return
	coming = {"role": role if role != "auto" else MateKit.auto(), "luck": rng.randi(), "level": level(), "at": MateLegs.beside(Game.player, rng), "t": 0.0}; changed.emit(); Sfx.play("signal", -10.0, 1.3)
	Game.toast(Loc.t("Your AI teammate is on its way"), Game.HERO_COLORS[MateTalk.COLOR])

const HASTE := 1000            # microseconds of every step that go into the build of one who is on the way
func _bring(dt: float, usec := HASTE) -> void:
	if not Net.is_host or Game.player == null or Game.ended: coming = {}; changed.emit(); return
	var c := coming; var was: float = c.t; c.t += dt; if fmod(c.t, 0.3) < fmod(was, 0.3) or was == 0.0: Fx.shell(c.at + Vector3.UP * 0.15, 1.6, Game.HERO_COLORS[MateTalk.COLOR], 0.4, true); Fx.beam(c.at + Vector3.UP * 14.0, c.at, Game.HERO_COLORS[MateTalk.COLOR], 0.25, 0.3)
	if not MateKit.ahead(c.level, c.role, c.luck, usec) or c.t < 0.6 and usec == HASTE: return
	coming = {}; _land_one(c)
func hurry() -> void:
	## Tests: no waiting.
	while not coming.is_empty(): _bring(0.1, 1000000)

func _land_one(c: Dictionary) -> void:
	var id := PID; while by_id(id) != null: id -= 1
	var d := {"pid": id, "name": MateTalk.NAMES[list.size() % MateTalk.NAMES.size()], "color": MateTalk.COLOR, "look": MateTalk.LOOK, "role": c.role, "luck": c.luck, "level": c.level, "cans": Mate.fair_cans(Game.run.get("cans"))}      # what the last one had left, or sending it away would fill them up
	d.kit = MateKit.make(c.level, c.role, c.luck); d.role = d.kit.get("role", c.role); var m := _make(d); m.global_position = c.at if c.at.distance_to(Game.player.global_position) < 12.0 else MateLegs.beside(Game.player, rng); m.leader = Game.player; m.yaw = Game.player.yaw; m.face = m.yaw; Game.run["mate"] = true      # from here on it is no run for the Pawaboard
	Fx.shell(m.center(), 2.4, Color("4dffd2"), 0.5); Sfx.at("blink", m.center(), -4.0); if Net.online: Net.cast_all("lives", [Board.shared()])
	tell(); m.say("hello"); Game.save()

func dismiss(m: Mate, word := "bye") -> void:
	if m == null: return
	if not Net.is_host: Net.to_host("mateask", ["dismiss", m.pid]); return
	if m.down or m.hurt_t < 8.0 or m.fire_t < 3.0: rest = REST
	Game.run["cans"] = m.cans; if Net.online: Net.cast_all("lives", [Board.shared()])
	m.say(word); _drop(m); tell(); Game.save()
	for e in Enemies.I.units: if e.aid > 0.0 and not e.boss: Net.cast_all("escale", [e.eid, e.party])      # nobody has to fight for one who is gone

func order(m: Mate, k: String, at := Vector3.INF, eid := 0, by := 0) -> void:
	## by: who says so, 0 for us. The last word counts, whoever it comes from.
	if m == null or not k in ORDERS: return
	if not Net.is_host: Net.to_host("mateask", ["order", m.pid, k, at, eid]); return
	if by == 0: by = Net.my_id
	m.orders = {"k": k, "at": at, "eid": eid, "by": by, "who": Comm.name_of(by)}; var who := Game.peer_node(by); if who: m.leader = who
	tell()

func _on_ask(f: int, a: Array) -> void:
	if not Net.is_host or a.size() < 2 or not a[1] is int: return
	match a[0]:
		"dismiss": dismiss(by_id(a[1]))
		"order": if a.size() == 5 and a[2] is String and a[3] is Vector3 and a[4] is int: order(by_id(a[1]), a[2], a[3], a[4], f)

static func level() -> int: return maxi(int(Floors.level()) if Floors.endless() else Floors.base() + Game.tier(), 0)      # what a build here has to keep up with

# ------------------------------------------------------------------ who there is
func _make(d: Dictionary) -> Mate:
	var m := Mate.new(); m.pid = d.pid; m.called = d.name; m.pname = Loc.t(d.name); m.color = d.color; m.look = d.look; m.role = d.role; m.luck = d.luck; m.level = d.level; m.remote = not Net.is_host; m.visible = Net.is_host; m.cans = d.cans
	add_child(m); m.wear(d.kit); list.append(m); _sort_out(); return m
func _drop(m: Mate) -> void: list.erase(m); Fx.shell(m.center(), 2.4, Color("4dffd2"), 0.4); m.queue_free(); _sort_out()
func clear() -> void:
	for m in list: m.queue_free()
	list.clear(); hits.clear(); coming = {}; _sort_out()
func _sort_out() -> void:
	here = list.filter(func(m): return not m.remote); changed.emit()

func state() -> Array:
	## All there is to know about them, for whoever comes in, and for whoever may have to go on with them.
	return list.map(func(m): return {"pid": m.pid, "name": m.called, "color": m.color, "look": m.look, "role": m.role, "luck": m.luck, "level": m.level, "kit": m.kit, "hp": m.hp, "cans": m.cans, "down": m.down, "orders": m.orders, "leader": m.leader.pid if is_instance_valid(m.leader) else 0, "at": m.global_position})
func tell() -> void: changed.emit(); if Net.is_host and Net.online: Net.send_all("mates", [state()])
static func _fair(q) -> Dictionary:
	## One hand of a build from somewhere else, see MateKit.make.
	var out := Game.fair_power(q); if out.is_empty(): return {"pot": Mods.starter_potential(Mods.LATENT), "slots": ["spark"]}
	out["grow"] = Game._words(q.get("grow")); if q.get("dm") is float and is_finite(q.dm): out["dm"] = clampf(q.dm, 0.0, 1e200)
	var use := {}; if q.get("use") is Dictionary: for k in q.use.keys().slice(0, 16): if k is String and (q.use[k] is String and q.use[k].length() < 16 or (q.use[k] is float or q.use[k] is int) and is_finite(q.use[k])): use[k] = q.use[k]
	out["use"] = use; return out
static func sane(d) -> Dictionary:
	## What a save or a host says about one, with only what can be true, or nothing.
	if not d is Dictionary or not d.has_all(["pid", "name", "color", "look", "role", "luck", "level", "kit", "hp", "down", "orders", "leader", "at"]): return {}
	if not d.pid is int or d.pid > PID or not d.name is String or not d.role is String or not d.luck is int or not d.level is int or not d.at is Vector3 or not d.at.is_finite() or not d.hp is float or not is_finite(d.hp) or not d.kit is Dictionary or not d.down is bool or not d.leader is int: return {}
	d = d.duplicate(); d.name = d.name.left(24); d.color = posmod(int(d.color), Game.HERO_COLORS.size()); d.look = Look.fix(d.look); var k: Dictionary = d.kit.duplicate()
	k.powers = (k.get("powers", []) as Array).slice(0, 2).map(_fair) if k.get("powers") is Array else []
	k.perks = (k.get("perks", []) as Array).filter(func(q): return q is String and Game.PERKS.has(q)) if k.get("perks") is Array else []
	var st := {}; if k.get("stats") is Dictionary: for q in k.stats: if q is String and (k.stats[q] is float or k.stats[q] is int) and is_finite(k.stats[q]): st[q] = float(k.stats[q])
	for q in ["role", "plan", "theme"]: if k.has(q) and not (k[q] is String and k[q].length() < 80): k.erase(q)
	for q in ["force", "does", "real"]: if k.has(q) and not (k[q] is float and is_finite(k[q]) and k[q] > 0.0): k.erase(q)
	k.stats = st; k.max_hp = clampf(float(k.max_hp), 1.0, 1e12) if k.get("max_hp") is float or k.get("max_hp") is int else 100.0; d.kit = k
	if not d.orders is Dictionary or not d.orders.get("k") in ORDERS or not d.orders.get("at") is Vector3 or not d.orders.get("eid") is int or not d.orders.get("by") is int: d.orders = {"k": "follow", "at": Vector3.INF, "eid": 0, "by": 0}
	d.orders = d.orders.duplicate(); d.orders["who"] = d.orders.who.left(24) if d.orders.get("who") is String else ""
	d["cans"] = Mate.fair_cans(d.get("cans")); return d

func restore(l) -> void:
	## They were with us when we left this world, or took the lift with us.
	if not l is Array or not Net.is_host or Game.practice or Game.player == null: return
	for q in l.slice(0, MOST):
		var d := sane(q); if d.is_empty() or by_id(d.pid) != null: continue
		var m := _make(d); m.leader = Game.player; m.hp = clampf(d.hp, 1.0, m.max_hp); m.global_position = MateLegs.beside(Game.player, rng); m.yaw = Game.player.yaw; m.face = m.yaw; Game.run["mate"] = true
		if d.down: m.hp = 0.0; m.down = true
		else: m.iframe = 2.5
	tell()

func land(whole: bool) -> void:
	## Everybody goes to the place of the next wave, and in town all are as good as new, see Waves._arrive.
	for m in here:
		m.put(MateLegs.beside(Game.player, rng)); m.get_up(0.5); m.iframe = 2.5; if whole: m.hp = m.max_hp; m.burn = 0.0; m.tox = 0.0; for p in m.powers: p.mana = p.pot.mana
		if not m.orders.k in ["follow", "free"]: m.orders = {"k": "follow", "at": Vector3.INF, "eid": 0, "by": m.orders.by, "who": m.orders.get("who", "")}
	if not here.is_empty(): tell()

func _keep_up() -> void:
	## Its build grows as the world gets harder. What it has it keeps, see MateKit.grow.
	var lv := level()
	for m in here:
		if lv <= m.level or m.down or m.fire_t < 3.0 or not MateKit.ahead(lv, MateKit.same(m.kit), m.luck): continue
		var k := MateKit.grow(m.kit, lv, "auto", m.luck); if m.kit.has("force"): k["force"] = m.kit.force
		m.level = lv; m.wear(k, false); tell(); m.say("grown")

func hear(all) -> void:
	if not all is Array: return
	var l: Array = all.slice(0, 8).map(sane).filter(func(d): return not d.is_empty())
	for m in list.duplicate(): if not l.any(func(d): return d.pid == m.pid): _drop(m)
	for d in l:
		var m := by_id(d.pid); if m == null: m = _make(d); m.position = d.at; m.tp = d.at; m.got = true; m.visible = true
		m.role = d.role; m.orders = d.orders; m.leader = Game.peer_node(d.leader); m.hp = d.hp; m.cans = d.cans; m.down = d.down
		if m.level != d.level: m.level = d.level; m.wear(d.kit, false)
		elif d.kit.has("force"): m.kit["force"] = d.kit.force
	changed.emit()

func _host_changed() -> void:
	if not Game.playing: return
	for m in list:
		m.remote = not Net.is_host; m.collision_layer = 0 if m.remote else 2; m.collision_mask = 0 if m.remote else 1 | 8 | ZenAlpaca.LAYER
		if not m.remote: m.global_position = m.tp if m.got else m.global_position
	_sort_out(); tell()

func _physics_process(dt: float) -> void:
	rest = maxf(rest - dt, 0.0); if not coming.is_empty(): _bring(dt)
	if list.is_empty() and Game.playing and Game.run.has("cans"): Game.run.cans = Mate.more_cans(Mate.fair_cans(Game.run.cans), dt)
	if list.is_empty() or not Game.playing: alone = 0.0; return
	for m in list: m.restock(dt)
	alone = alone + dt if Game.players().all(func(p): return p.down) else 0.0
	_keep_up()
	for m in here: if not is_instance_valid(m.leader): m.leader = nearest(m)
	_force(dt)
var _force_t := 0.0; var _dry := false
func _force(dt: float) -> void:
	## Each is as strong as the human it goes with asks for, see MateKit.Pace. The others only need it to show it: a shot brings its own damage.
	if _dry != Floors.on("dry"): _dry = not _dry; for m in list: m.recompute()      # the rules of the waves have changed, and their mana goes by them
	for m in here: m.pace.step(m.kit, m.leader, level(), dt)
	_force_t -= dt; if _force_t > 0.0 or not Net.online: return
	_force_t = 0.5
	for m in here: if m.kit.has("force") and m.pace.told != m.kit.force: m.pace.told = m.kit.force; Net.send_all("mateforce", [m.pid, m.kit.force])
static func nearest(m: Mate) -> Node3D:
	## The human closest to it, one on their feet before anybody else.
	var best: Node3D = Game.player; var bd := INF
	for p in Game.players(): var d: float = p.global_position.distance_to(m.global_position) + (1000.0 if p.down else 0.0); if d < bd: bd = d; best = p
	return best