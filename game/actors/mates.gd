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
const NAMES := ["Biscuit", "Pixel", "Mochi", "Waffles", "Turnip", "Pickles", "Noodle", "Button"]
const ORDERS := ["follow", "hold", "attack", "goto", "rescue", "retreat", "free", "boss"]

var list: Array[Mate] = []
var rng := RandomNumberGenerator.new()
var hits := {}                 # the host: pid -> what its shots did in this step, see Combat.bill

func _init() -> void: I = self
func _ready() -> void:
	rng.randomize(); Comm.listen()
	Net.on("mates", func(_f, a): if not Net.is_host and Game.playing and not a.is_empty() and a[0] is Array: hear(a[0]))
	Net.on("matepos", func(_f, a): var m := by_id(a[0]); if m and m.remote: m.unpack(a[1]))
	Net.on("matecast", func(_f, a): var m := by_id(a[0]); if m and m.remote: m.heard_cast(a.slice(1)))
	Net.on("matedown", func(_f, a): var m := by_id(a[0]); if m: m.down = true; Fx.boom(m.center(), 3.0, 0, Game.HERO_COLORS[m.color]); Sfx.at("down", m.center(), -4.0))
	Net.on("mateup", func(f, a): var m := by_id(a[0]); if Net.is_host and m: m.get_up(1.0 if Game.has_perk(f, "aid") else 0.3); tell())
	Net.on("matesay", func(_f, a): var m := by_id(a[0]); if m: MateTalk.show(m, a[1], a[2]))
	Net.on("mateask", _on_ask)
	Net.host_changed.connect(_host_changed); Net.peer_in.connect(func(id): if Net.is_host and not list.is_empty(): Net.send_to(id, "mates", [state()]))

static func name_of(id: int) -> String: var m := I.by_id(id) if I else null; return m.pname if m else "Someone"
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
	if list.size() >= MOST: return "Your AI teammate is already here"
	return ""

func call_in(role := "auto") -> void:
	if can_call() != "": return
	var id := PID; while by_id(id) != null: id -= 1
	var d := {"pid": id, "name": NAMES[rng.randi() % NAMES.size()], "color": (Game.color + 1 + rng.randi() % (Game.HERO_COLORS.size() - 1)) % Game.HERO_COLORS.size(), "look": Look.random(), "role": role, "luck": rng.randi(), "level": level()}
	d.kit = MateKit.make(d.level, role, d.luck); var m := _make(d); m.global_position = MateLegs.beside(Game.player, rng); m.leader = Game.player; m.yaw = Game.player.yaw; m.face = m.yaw
	Fx.shell(m.center(), 2.4, Color("4dffd2"), 0.5); Sfx.at("blink", m.center(), -4.0); tell(); m.say("hello")

func dismiss(m: Mate) -> void:
	if m == null: return
	if not Net.is_host: Net.to_host("mateask", ["dismiss", m.pid]); return
	m.say("bye"); _drop(m); tell()

func order(m: Mate, k: String, at := Vector3.INF, eid := 0, by := 0) -> void:
	## by: who says so, 0 for us. The last word counts, whoever it comes from.
	if m == null or not k in ORDERS: return
	if not Net.is_host: Net.to_host("mateask", ["order", m.pid, k, at, eid]); return
	if by == 0: by = Net.my_id
	m.orders = {"k": k, "at": at, "eid": eid, "by": by}; var who := Game.peer_node(by); if who: m.leader = who
	tell()

func _on_ask(f: int, a: Array) -> void:
	if not Net.is_host or a.size() < 2 or not a[1] is int: return
	match a[0]:
		"dismiss": dismiss(by_id(a[1]))
		"order": if a.size() == 5 and a[2] is String and a[3] is Vector3 and a[4] is int: order(by_id(a[1]), a[2], a[3], a[4], f)

static func level() -> int: return maxi(int(Floors.level()) if Floors.endless() else Floors.base() + Game.tier(), 0)      # what a build here has to keep up with

# ------------------------------------------------------------------ who there is
func _make(d: Dictionary) -> Mate:
	var m := Mate.new(); m.pid = d.pid; m.pname = d.name; m.color = d.color; m.look = d.look; m.role = d.role; m.luck = d.luck; m.level = d.level; m.remote = not Net.is_host; m.visible = Net.is_host
	add_child(m); m.wear(d.kit); list.append(m); _sort_out(); return m
func _drop(m: Mate) -> void: list.erase(m); Fx.shell(m.center(), 2.4, Color("4dffd2"), 0.4); m.queue_free(); _sort_out()
func clear() -> void:
	for m in list: m.queue_free()
	list.clear(); hits.clear(); _sort_out()
func _sort_out() -> void:
	here = list.filter(func(m): return not m.remote); changed.emit()

func state() -> Array:
	## All there is to know about them, for whoever comes in, and for whoever may have to go on with them.
	return list.map(func(m): return {"pid": m.pid, "name": m.pname, "color": m.color, "look": m.look, "role": m.role, "luck": m.luck, "level": m.level, "kit": m.kit, "hp": m.hp, "down": m.down, "orders": m.orders, "leader": m.leader.pid if is_instance_valid(m.leader) else 0, "at": m.global_position})
func tell() -> void: changed.emit(); if Net.is_host and Net.online: Net.send_all("mates", [state()])
func hear(l: Array) -> void:
	for m in list.duplicate(): if not l.any(func(d): return d.pid == m.pid): _drop(m)
	for d in l:
		var m := by_id(d.pid); if m == null: m = _make(d); m.position = d.at; m.tp = d.at; m.got = true; m.visible = true
		m.role = d.role; m.orders = d.orders; m.leader = Game.peer_node(d.leader); m.hp = d.hp; m.down = d.down
	changed.emit()

func _host_changed() -> void:
	if not Game.playing: return
	for m in list:
		m.remote = not Net.is_host; m.collision_layer = 0 if m.remote else 2; m.collision_mask = 0 if m.remote else 1 | 8 | ZenAlpaca.LAYER
		if not m.remote: m.global_position = m.tp if m.got else m.global_position
	_sort_out(); tell()

func _physics_process(_dt: float) -> void:
	for m in here: if not is_instance_valid(m.leader): m.leader = nearest(m)
static func nearest(m: Mate) -> Node3D:
	## The human closest to it, one on their feet before anybody else.
	var best: Node3D = Game.player; var bd := INF
	for p in Game.players(): var d: float = p.global_position.distance_to(m.global_position) + (1000.0 if p.down else 0.0); if d < bd: bd = d; best = p
	return best