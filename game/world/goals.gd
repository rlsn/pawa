class_name Goals
extends Node3D
## What some waves and some arcades want instead of everybody dead: a circle that has to be held, a runner that has to be caught in time, a machine
## that has to outlast them. The host counts, everybody else counts along and is corrected twice a second. One lives in Waves.s or in Pois.arcs under
## "goal", so whoever becomes the host goes on with it: {k: which, p: where, r: how wide, have, need, eid: the runner, lost}.
##   hold    have: seconds somebody stood in it. The monsters that carry something are as many as ever, and those who come after them carry nothing.
##   hunt    have: seconds gone. The others do not count.
##   guard   have: what is left of the machine. All of them have to go, as always.

static var I: Goals
static var next := ""          # tests: what the next one is
static var always := _asked()  # --goal=hunt: every wave and every arcade is one of these. Scripted games have none ("-") unless they ask
static func _asked() -> String:
	var l := OS.get_cmdline_user_args(); for a in l: if a.begins_with("--goal="): return a.trim_prefix("--goal=")
	return "-" if Array(l).any(func(a): return a.begins_with("--play=") and a != "--play=try" or a.begins_with("--sh")) else ""
static func due(by_itself: bool) -> bool: return next != "" or always in KINDS or by_itself and always == ""
const KINDS := ["hold", "hunt", "guard"]
const HOLD := 25.0             # seconds
const HOLD_R := 7.0            # in the waves
const HOLD_ARC := 14.0         # around an arcade, where there is a machine in the middle
const HUNT := 75.0             # seconds. A runner is an elite, which takes a build of its level 11 to 25 s of hitting
const TOUGH := 22             # attacks that the machine takes, for every monster that comes. When there are more than ten it also has to stand longer
const BANG := 12.0             # as many attacks is one who blows up worth, for it is gone after that
const LATE := 5.0              # and so much more for the share of elites among them, who take two to four times as long to beat. The bot's scene guardtune plays it
const SULK := 5.0              # so long after you hit it, a monster goes for you and not for the machine
const COL := {"hold": Color("ffd23f"), "hunt": Color("ff9a3c"), "guard": Color("5cf2ff")}
const TEXT := {
	"hold": ["Hold the circle", "Stand in it until it is full. They keep coming until then, but only the first ones carry anything.", "dnd"],
	"hunt": ["Catch the runner", "It does not fight, it only runs. Bring it down before the time is up. The others do not count.", "p_shoes"],
	"guard": ["Protect the machine", "They want to break it. Whoever you shoot comes for you instead.", "p_guard"]}

class Relic extends Node3D:      # the machine, as monsters see it
	var pid := -8; var pname := ""; var velocity := Vector3.ZERO; var key; var down := false
	func center() -> Vector3: return global_position + Vector3.UP * 1.2
	func can_be_hit() -> bool: return false
	func hurt(_a, _b, _c, _d, _e := false, _f := "", _g := []) -> void: pass

var shown := {}                # key -> {g: what it was made for, node, had, t}
var sync_t := 0.0

func _init() -> void: I = self
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Net.on("goal", func(f, a): if f == Net.host_id and not Net.is_host: for q in a: var g := of(q[0]); if not g.is_empty(): g.have = float(q[1]); g.eid = int(q[2]))

static func pick(rng: RandomNumberGenerator, last := "") -> String:
	if next != "": var k := next; next = ""; return k
	if always != "": return always
	var l := KINDS.filter(func(k): return k != last); return l[rng.randi() % l.size()]
static func make(k: String, p: Vector3, monsters: int, level: float, r := HOLD_R) -> Dictionary:
	var need := {"hold": HOLD, "hunt": HUNT, "guard": roundf(TOUGH * monsters * maxf(monsters / 10.0, 1.0) * (1.0 + LATE * Floors.elites(level)))}[k] as float
	return {"k": k, "p": p, "r": r, "have": need if k == "guard" else 0.0, "need": need, "eid": 0, "lost": false}

static func of(key) -> Dictionary:
	## The one of the wave ("wave") or of an arcade (its id), as long as it is on.
	var g: Dictionary = {}
	if key is String: g = Waves.I.s.get("goal", {}) if Waves.I.fighting() else {}
	elif Game.poi and Game.poi.arcs.has(key): g = Game.poi.arcs[key].get("goal", {})
	return {} if g.get("lost", false) else g
func live() -> Dictionary:
	var d := {}
	if not Game.playing: return d
	for k in ["wave"] + (Game.poi.arcs.keys() if Game.poi else []): var g := of(k); if not g.is_empty(): d[k] = g
	return d
static func sound(g) -> bool: return g is Dictionary and g.get("k") in KINDS and g.get("p") is Vector3 and g.has_all(["have", "need", "eid"])

static func wide(g: Dictionary) -> float: return g.get("r", HOLD_R)
static func within(g: Dictionary, p: Vector3) -> bool: return Vector2(p.x - g.p.x, p.z - g.p.z).length() < wide(g) and (absf(p.y - g.p.y) < 6.0 or Geo.where(g.p) == 0 and Geo.where(p) == 0 and absf(p.y - World.I.height(p.x, p.z, p.y)) < 6.0)      # on a slope the far side lies a good deal higher or lower
static func runner(g: Dictionary) -> Enemy: return Enemies.I.by_id.get(int(g.eid)) if g.k == "hunt" and int(g.eid) > 0 else null

static func fit(g: Dictionary, rng: RandomNumberGenerator, t: String, q: Vector3, b: int) -> String:
	## Whoever is rooted to the spot and could not reach the machine from there lets somebody with legs go instead.
	if g.get("k", "") != "guard" or EnemyDB.E[t].ai != "turret": return t
	var a := q + Vector3.UP * 1.4; var c: Vector3 = g.p + Vector3.UP * 1.2
	return t if a.distance_to(c) < EnemyDB.E[t].rng[1] - 1.0 and Combat.I._ray(a, c + (a - c).limit_length(1.5), 1).is_empty() else EnemyDB.runner(rng, b)

func count(g: Dictionary, dt: float) -> void:
	match g.k:
		"hold": if Game.players().any(func(p): return not p.down and within(g, p.global_position)): g.have = minf(g.have + dt, g.need)
		"hunt": if int(g.eid) > 0: g.have = minf(g.have + dt, g.need)
func run(g: Dictionary, dt: float) -> String:
	## The host, every frame. "won", "lost", or nothing yet. A machine is never "won" here: they all have to go first.
	count(g, dt)
	match g.k:
		"hold": return "won" if g.have >= g.need else ""
		"hunt":
			if int(g.eid) <= 0: return ""
			var e := runner(g); if e == null or e.dead: return "won"
			e.runs = g.p; return "lost" if g.have >= g.need else ""
		"guard": return "lost" if g.have <= 0.0 else ""
	return ""

func harm(r: Relic, e: Enemy) -> void:
	## A monster has attacked the machine.
	var g := of(r.key); if g.is_empty() or g.k != "guard" or World.I.gt - e.gnawed < 1.0: return
	e.gnawed = World.I.gt; g.have = maxf(g.have - (BANG if e.def.ai == "bomb" else 1.0), 0.0); sync_t = minf(sync_t, 0.15)

func relics() -> Array: return shown.values().filter(func(q): return q.node is Relic and is_instance_valid(q.node)).map(func(q): return q.node)

static func line(g: Dictionary, n: int) -> Array:
	## What the bar at the top says, and how full it is.
	match g.k:
		"hold": return [Loc.f("Hold the circle: {0} s", [ceili(g.need - g.have)]), g.have / g.need]
		"hunt": return [Loc.f("Runner: {0} s left", [ceili(g.need - g.have)]), 1.0 - g.have / g.need] if int(g.eid) > 0 else [Loc.t("Catch the runner"), 1.0]
	return [Loc.f("Machine {0}%, {1} to go", [ceili(100.0 * g.have / g.need), n]), g.have / g.need]

static func tell(g: Dictionary) -> void: var u: Array = TEXT[g.k]; Game.toast(Loc.t(u[0]), COL[g.k], u[2], Loc.t(u[1]))

# ------------------------------------------------------------------ what there is to see
func _physics_process(dt: float) -> void:
	var l := live()
	for k in shown.keys(): if not l.has(k) or shown[k].k != l[k].k or shown[k].p != l[k].p: _away(k)
	for k in l:
		var g: Dictionary = l[k]
		if not Net.is_host: count(g, dt)
		if not shown.has(k): shown[k] = {"k": g.k, "p": g.p, "node": null, "had": float(g.have), "t": 0.0}
		_show(k, g, shown[k], dt)
	if Net.is_host and Net.online and not l.is_empty():
		sync_t -= dt; if sync_t <= 0.0: sync_t = 0.5; Net.send_all("goal", l.keys().map(func(k): return [k, l[k].have, l[k].eid]))

func _away(k) -> void:
	if is_instance_valid(shown[k].node): shown[k].node.queue_free()
	shown.erase(k)
func _show(key, g: Dictionary, q: Dictionary, dt: float) -> void:
	q.t = maxf(q.t - dt, 0.0)
	match g.k:
		"hold":
			if not is_instance_valid(q.node): q.node = Combat.I._tele_node(g.p, wide(g), COL.hold); Fx.beam(g.p, g.p + Vector3.UP * 16.0, COL.hold, 0.6, 0.6)
			var full: float = g.have / g.need; q.node.material_override.set_shader_parameter("prog", full)
			if int(full * 5.0) > int(q.had / g.need * 5.0): Fx.shell(g.p + Vector3.UP * 0.2, wide(g), COL.hold, 0.5, true); Sfx.at("ring", g.p, -9.0, 1.0 + full * 0.4)
		"guard":
			if not is_instance_valid(q.node):
				var r := Relic.new(); r.key = key; add_child(r); r.global_position = g.p; q.node = r; if key is String: _machine(r); var o := g.p - Game.player.global_position as Vector3; r.rotation.y = atan2(o.x, o.z)      # its good side to you
			if g.have < q.had and q.t <= 0.0:
				q.t = 0.22; Fx.sparks(q.node.center() + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.8), randf_range(-0.5, 0.5)), COL.guard, 8, 7.0); Sfx.at("clang", g.p, -9.0, randf_range(0.8, 1.0))
				if int(q.had / g.need * 4.0) > int(g.have / g.need * 4.0): Fx.word(g.p + Vector3.UP * 3.0, "%d%%" % ceili(100.0 * g.have / g.need), Kit.HOT, true); Sfx.at("break", g.p, -4.0)
				q.had = g.have
		"hunt":
			var e := runner(g); if e: e.shown = 4.0; if randf() < dt * 14.0: Fx.p(e.global_position + Vector3.UP * 0.3, Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)), COL.hunt, 0.7, 0.16, 0.02)
	if g.k != "guard" or g.have > q.had: q.had = g.have

func burst(p: Vector3) -> void: Fx.shell(p + Vector3.UP, 5.0, Kit.HOT, 0.5); Fx.debris(p + Vector3.UP, Color("8f97a8"), 24, 11.0); Fx.sparks(p + Vector3.UP, COL.guard, 30, 12.0); Sfx.at("boom_big", p, -3.0)

func _machine(par: Node3D) -> void:
	## A coffee machine as tall as you. No wonder they are after it.
	var m := Mk.new(); var red := Color("e23b57"); var ink := Color("2a2a35"); var steel := Color("c9d1e0")
	m.box(Vector3(0, 0.12, 0), Vector3(1.9, 0.24, 1.5), ink); m.box(Vector3(0, 1.35, 0.35), Vector3(1.6, 2.3, 0.7), red); m.box(Vector3(0, 2.3, -0.1), Vector3(1.6, 0.55, 1.2), red.lightened(0.1)); m.box(Vector3(0, 0.38, -0.25), Vector3(1.5, 0.28, 1.0), steel)
	m.box(Vector3(0, 2.32, -0.72), Vector3(1.1, 0.3, 0.06), Color("fff3c0")); m.cyl(Vector3(0, 1.92, -0.3), 0.12, 0.2, 0.26, steel, 10); m.cyl(Vector3(0, 0.78, -0.3), 0.26, 0.34, 0.5, Color.WHITE, 12); m.cyl(Vector3(0, 1.04, -0.3), 0.29, 0.29, 0.03, Color("5a3420"), 12); m.torus(Vector3(0.4, 0.8, -0.3), 0.14, 0.045, Color.WHITE)
	m.cyl(Vector3(0, 2.95, 0.1), 0.5, 0.62, 0.75, Color("dff6ff"), 12); m.cyl(Vector3(0, 3.36, 0.1), 0.66, 0.5, 0.1, ink, 12); for k in 9: m.ball(Vector3(cos(k * 2.4) * 0.3, 2.75 + (k % 3) * 0.16, 0.1 + sin(k * 2.4) * 0.3), Vector3.ONE * 0.13, Color("5a3420"), 6, 4)
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/actor.gdshader"); mt.set_shader_parameter("glow_col", Color("ffe07a")); n.material_override = mt; par.add_child(n)
	var b := StaticBody3D.new(); b.collision_layer = 8; b.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.8, 2.8, 1.5); c.shape = x; b.position.y = 1.4; b.add_child(c); par.add_child(b)      # on the layer of the props: you cannot walk through it, monsters see past it
