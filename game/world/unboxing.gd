class_name Unboxing
extends Node3D
## What you see between paying for a box and having what is in it. First it shakes, and the light that comes out of it climbs from one rarity to the next
## until it is that of the best thing inside, so for a moment it could always be more. Then it bursts open. Nothing in here decides what you get: that is
## rolled before it begins and already on the ground as far as the save knows, see Drops.boxed. Pressing the key again skips the wait.

const STEP := [0.42, 0.36, 0.42, 0.6, 0.85, 0.85]      # seconds the light stays at each rarity before it climbs on, or before it bursts
const PITCH := [1.0, 1.26, 1.5, 1.89, 2.24, 2.24]      # of the sound of each step
const OPEN := 1.95             # how far the lid turns
const CRANK := 0.62            # seconds the handle of the gacha turns
const FLY := 0.5               # and the capsule takes to roll out
const HOVER := [0.55, 0.65, 0.85, 1.25, 1.9, 1.9]      # how long what was in it floats in front of you, by rarity
const BETWEEN := 0.16          # seconds between two things that jump out of a box
const AFTER := 0.9             # seconds the empty box still glows
const WOOD := Color("3a3f50")

var all: Array = []            # {k, id, ids, best, t, step, left, ph, punch, ...}

# ------------------------------------------------------------------ what they are made of
static func box(m: Mk, c: Color, k: int, s: float) -> Mk:
	## The lower half of a lootbox: hollow, with a light inside that shows through the gap under the lid.
	var w := 1.3 * s; var d := 0.85 * s; var h := 0.62 * s; var e := 0.08 * s
	m.box(Vector3(0, e * 0.5, 0), Vector3(w, e, d), c.darkened(0.3)); m.box(Vector3(0, h * 0.35, 0), Vector3(w - e * 2.0, 0.03, d - e * 2.0), Color(1, 1, 1, 0))
	for q in [-1, 1]:
		m.box(Vector3(q * (w - e) * 0.5, h * 0.5, 0), Vector3(e, h, d), c); m.box(Vector3(0, h * 0.5, q * (d - e) * 0.5), Vector3(w - e * 2.0, h, e), c)
		for x in [-1, 1]: m.box(Vector3(q * (w * 0.5 - 0.05), h * 0.5, x * (d * 0.5 - 0.05)), Vector3(0.16, h + 0.02, 0.16), WOOD)
		m.box(Vector3(q * w * 0.27, h * 0.5, -d * 0.5 - 0.01), Vector3(0.1, h, 0.05), WOOD if k == 0 else c.lightened(0.25))
	for q in [[Vector3(0, h, -d * 0.5 + 0.02), Vector3(w - 0.1, 0.045, 0.07)], [Vector3(-w * 0.5 + 0.02, h, 0), Vector3(0.07, 0.045, d - 0.1)], [Vector3(w * 0.5 - 0.02, h, 0), Vector3(0.07, 0.045, d - 0.1)]]: m.box(q[0], q[1], Color(1, 1, 1, 0))      # the light in the gap
	return m

static func lid(c: Color, k: int, s: float) -> MeshInstance3D:
	## It hangs on its rear edge, so that turning it opens the box.
	var m := Mk.new(); var w := 1.38 * s; var d := 0.93 * s; var z := -0.43 * s
	m.box(Vector3(0, 0.09 * s, z), Vector3(w, 0.18 * s, d), c.lightened(0.2)); m.box(Vector3(0, 0.25 * s, z), Vector3(w * 0.97, 0.14 * s, d * 0.95), c.lightened(0.1), 0.78)
	for q in [-1, 1]: m.box(Vector3(q * w * 0.27, 0.17 * s, z), Vector3(0.1, 0.34 * s, d + 0.03), WOOD if k == 0 else c.lightened(0.35), 0.86)
	m.box(Vector3(0, 0.02, z - d * 0.5 - 0.02), Vector3(0.26, 0.28, 0.06), WOOD); m.box(Vector3(0, 0.02, z - d * 0.5 - 0.05), Vector3(0.15, 0.17, 0.05), Color(1, 1, 1, 0))
	if k == 0:
		m.box(Vector3(0, 0.44 * s, z), Vector3(0.5, 0.07, 0.12), WOOD); for q in [-1, 1]: m.box(Vector3(q * 0.22, 0.37 * s, z), Vector3(0.07, 0.14, 0.12), WOOD)
	else: m.cyl(Vector3(0, 0.35 * s, z), 0.2, 0.17, 0.06, WOOD, 12); m.box(Vector3(0, 0.39 * s, z), Vector3(0.28, 0.04, 0.06), Color("c5cff0"))
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.position = Vector3(0, 0.64 * s, 0.43 * s); return n

const PINK := Color("ff3d81")
const BALLS := [Color("4ade80"), Color("38bdf8"), Color("c084fc"), Color("fbbf24"), Color("e8ecf4")]
static func machine(m: Mk) -> Mk:
	m.box(Vector3(0, 0.1, 0), Vector3(1.56, 0.2, 1.36), PINK.darkened(0.35)); m.box(Vector3(0, 0.72, 0), Vector3(1.4, 1.24, 1.2), PINK); m.box(Vector3(0, 1.36, 0), Vector3(1.52, 0.12, 1.32), Color("ffd23f")); m.box(Vector3(0, 2.84, 0), Vector3(0.9, 0.2, 0.84), PINK, 0.7); m.cyl(Vector3(0, 2.72, 0), 0.5, 0.46, 0.1, Color("ffd23f"), 14); m.ball(Vector3(0, 3.02, 0), Vector3.ONE * 0.13, Color("ffd23f"), 8, 5)
	m.box(Vector3(0, 0.42, -0.6), Vector3(0.66, 0.5, 0.08), Color("ffd23f")); m.box(Vector3(0, 0.42, -0.63), Vector3(0.5, 0.36, 0.06), Color("22162e")); m.box(Vector3(0, 0.2, -0.72), Vector3(0.56, 0.06, 0.26), Color("ffd23f"))
	m.at(Vector3(0, 1.0, -0.61), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.3, 0.3, 0.05, Color("ffd23f"), 16); m.cyl(Vector3(0, -0.02, 0), 0.24, 0.24, 0.06, Color("7a1648"), 16); m.at(); m.box(Vector3(0.5, 1.0, -0.62), Vector3(0.06, 0.2, 0.05), Color("22162e"))
	return m

static func works(n: Node3D) -> Dictionary:
	## Its moving parts: the handle, and the capsules behind the glass.
	var h := MeshInstance3D.new(); var m := Mk.new(); m.box(Vector3.ZERO, Vector3(0.44, 0.11, 0.09), Color("f4f6ff")); m.at(Vector3.ZERO, Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.11, 0.11, 0.12, Color("c9ced8"), 10); h.mesh = m.mesh(); h.position = Vector3(0, 1.0, -0.69)
	var b := MeshInstance3D.new(); m = Mk.new(); var g := 0
	for ring in [[0.0, 0.46, 7, 0.19], [0.26, 0.5, 8, 0.19], [0.5, 0.36, 5, 0.18], [0.2, 0.14, 2, 0.19], [0.76, 0.12, 2, 0.17]]:
		for i in ring[2]: var a: float = i * TAU / ring[2] + ring[0] * 3.0; var p := Vector3(cos(a) * ring[1], ring[0] - 0.38, sin(a) * ring[1]); m.at(p, Vector3(a * 1.7, a, 0.6)); m.cyl(Vector3.ZERO, ring[3] * 0.99, ring[3] * 0.99, 0.03, Color("ffffff"), 7); m.ball(Vector3.ZERO, Vector3.ONE * ring[3], BALLS[g % 5], 7, 5); g += 1
	b.mesh = m.mesh(); b.position = Vector3(0, 2.0, 0)
	var d := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.76; q.height = 1.5; q.radial_segments = 20; q.rings = 10; d.mesh = q; d.position = Vector3(0, 2.06, 0)
	var gm := StandardMaterial3D.new(); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.albedo_color = Color(0.85, 0.96, 1.0, 0.22); gm.roughness = 0.1; gm.rim_enabled = true; gm.rim = 0.8; d.material_override = gm; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [h, b]: x.material_override = n.material_override; x.visibility_range_end = 120.0
	d.visibility_range_end = 260.0; for x in [h, b, d]: n.add_child(x)
	return {"handle": h, "balls": b}

static func half(up: bool) -> ArrayMesh:
	## One half of a capsule. The upper one glows in whatever colour it has got to, the lower one is white.
	var m := Mk.new(); var c := Color(1, 1, 1, 0) if up else Color("f4f6ff"); if not up: m.at(Vector3.ZERO, Vector3(PI, 0, 0))
	for j in 4:
		for i in 12:
			var q := []; for e in [[0, 0], [1, 0], [1, 1], [0, 1]]: var t: float = (j + e[1]) * PI / 8.0; var a: float = (i + e[0]) * TAU / 12.0; q.append(Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a)) * 0.3)
			if j > 0: m.tri(q[0], q[2], q[1], c)
			m.tri(q[0], q[3], q[2], c)
	m.cyl(Vector3(0, 0.02, 0), 0.32, 0.32, 0.045, Color("3a3f50") if up else Color("c9ced8"), 12); return m.mesh()

# ------------------------------------------------------------------ how it goes
func busy(id: int) -> bool: return all.any(func(s): return s.id == id and s.ph != "after")
func hurry(id: int) -> void: for s in all: if s.id == id and s.ph != "after": s.skip = true

func clear() -> void:
	for s in all: _wipe(s)
	all.clear()

func _wipe(s: Dictionary) -> void:
	for k in ["beam", "ball"]: if s.has(k): s[k].queue_free()
	for i in s.ids: var o := Game.drops.find(i); if not o.is_empty() and (o.has("held") or o.has("late")): Game.drops.let_go(o, s.at + Vector3.UP, Vector3(0, 5, 0))
	s.ids = []; var n: Dictionary = Game.poi.nodes.get(s.id, {}); if n.is_empty(): return
	n.node.position = n.d.p; n.node.scale = Vector3.ONE; s.ph = "after"
	if s.k == "chest": Game.poi._show_open(s.id, Game.poi.is_open(s.id))
	else: n.handle.rotation = Vector3.ZERO; n.balls.rotation = Vector3.ZERO; n.balls.position = Vector3(0, 2.0, 0)

func _begin(k: String, id: int, ids: Array) -> Dictionary:
	var d: Dictionary = Game.poi.nodes[id].d; var best := 0
	ids.sort_custom(func(a, b): return _rank(a) < _rank(b)); for i in ids: best = maxi(best, _rank(i))
	var s := {"k": k, "id": id, "ids": ids, "best": best, "at": d.p, "t": 0.0, "ph": "crank" if k == "capsule" else "climb", "step": -1, "left": 0.0, "punch": 0.0, "skip": false, "col": Mods.RARITY_COLOR[0], "rattle": 0.0}
	s.beam = MeshInstance3D.new(); s.beam.mesh = Drops.beam(0); s.beam.scale = Vector3(1, 0.02, 1); s.beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s.beam); s.beam.position = s.at + Vector3.UP * 0.1
	all.append(s); return s

static func _ink(c: Color) -> Color: return Color(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2)) * 0.82 if c.s > 0.2 else c      # what glows is washed out otherwise, and violet looks white
static func _rank(id: int) -> int: var o := Game.drops.find(id); return Drops.rank(o.it) if not o.is_empty() else 0

func chest(id: int, ids: Array) -> void:
	## With nothing in it for you it only springs open.
	var s := _begin("chest", id, ids); var m: ShaderMaterial = Game.poi.nodes[id].node.material_override; m.set_shader_parameter("tint", Color.WHITE); if ids.is_empty(): s.skip = true

func capsule(id: int, item: int) -> void:
	_begin("capsule", id, [item]); Sfx.at("gacha", Game.poi.nodes[id].d.p, 1.0, 1.4); Fx.sparks(Game.poi.nodes[id].d.p + Vector3.UP * 1.6, Color("ff8ac0"), 14, 7.0)

func _physics_process(dt: float) -> void:
	for i in range(all.size() - 1, -1, -1):
		var s: Dictionary = all[i]; if not Game.poi.nodes.has(s.id): _wipe(s); all.remove_at(i); continue
		s.t += dt; s.punch = s.punch * exp(-dt * 9.0); var n: Dictionary = Game.poi.nodes[s.id]
		match s.ph:
			"crank": _crank(s, n)
			"fly": _roll_out(s, dt)
			"climb": _climb(s, n, dt)
			"after": if _after(s, n, dt): _wipe(s); all.remove_at(i)

func _crank(s: Dictionary, n: Dictionary) -> void:
	var u: float = clampf(s.t / CRANK, 0.0, 1.0); if s.skip: u = 1.0
	n.handle.rotation.z = -TAU * smoothstep(0.0, 1.0, u); n.balls.rotation = Vector3(sin(s.t * 23.0) * 0.16, s.t * 5.0, cos(s.t * 19.0) * 0.16); n.balls.position.y = 2.0 + absf(sin(s.t * 21.0)) * 0.07; n.node.scale = Vector3.ONE + Vector3(1, -1, 1) * sin(s.t * 26.0) * 0.025; n.node.position = n.d.p + Vector3(sin(s.t * 41.0) * 0.02, 0, 0)
	if u < 1.0: return
	n.handle.rotation.z = 0.0; n.node.scale = Vector3.ONE; n.node.position = n.d.p; n.balls.rotation.x = 0.0; n.balls.rotation.z = 0.0; n.balls.position.y = 2.0
	# it rolls out towards you, wherever the machine looks
	var to: Vector3 = Game.player.global_position - n.d.p; to.y = 0.0; to = to.normalized() if to.length() > 0.3 else -n.node.global_basis.z; var end: Vector3 = n.d.p + to * 1.75; end.y = World.I.height(end.x, end.z, n.d.p.y + 0.5)
	s.ball = Node3D.new(); s.mat = []
	for up in [true, false]: var h := MeshInstance3D.new(); h.mesh = half(up); var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/actor.gdshader"); mt.set_shader_parameter("glow_col", _ink(s.col)); h.material_override = mt; s.mat.append(mt); s.ball.add_child(h)
	add_child(s.ball); s.from = n.d.p + to * 0.7 + Vector3.UP * 0.75; s.at = end; s.ph = "fly"; s.t = 0.0; s.ball.position = s.from; s.axis = Vector3.UP.cross(to); s.beam.position = end; Sfx.at("capsule", s.from, 1.0)

func _roll_out(s: Dictionary, _dt: float) -> void:
	var u: float = clampf(s.t / FLY, 0.0, 1.0); if s.skip: u = 1.0
	var hop := absf(sin(pow(u, 0.8) * PI * 2.0)) * (1.0 - u) * 0.9; var p: Vector3 = s.from.lerp(s.at, u); p.y = lerpf(s.from.y, s.at.y + 0.3, minf(u * 2.4, 1.0)) + hop * 0.5
	s.ball.position = p; s.ball.basis = Basis(s.axis, (1.0 - u) * -7.0)
	if u >= 0.5 and not s.has("tick"): s.tick = true; Sfx.at("capsule", p, -2.0, 0.85)
	if u >= 1.0: s.ph = "climb"; s.t = 0.0; Sfx.at("capsule", p, -5.0, 0.75)

func _climb(s: Dictionary, n: Dictionary, dt: float) -> void:
	s.left -= dt; s.rattle -= dt
	if s.skip: s.step = s.best; s.left = 0.0; s.col = Mods.RARITY_COLOR[s.best]
	if s.left <= 0.0:
		if s.step >= s.best: _burst(s, n); return
		s.step += 1; s.left = STEP[s.step]; s.punch = 1.0; s.col = Mods.RARITY_COLOR[s.step]; var at: Vector3 = s.at + Vector3.UP * 0.5
		if s.step > 0:
			Sfx.at("climb", at, -3.0 + s.step * 1.3, PITCH[s.step]); Fx.shell(s.at + Vector3.UP * 0.15, 1.3 + 0.75 * s.step, s.col, 0.4, true); Fx.sparks(at, s.col, 8 + 6 * s.step, 5.0 + 2.0 * s.step, 0.45, 0.12, Vector3.UP); Fx.light(at, s.col, 1.5 + s.step, 6.0 + 2.0 * s.step, 0.45); Fx.I.add_shake(0.03 * s.step * _close(s))
		if s.has("mat"): s.mat[0].set_shader_parameter("glow_col", _ink(s.col))
		else: n.node.material_override.set_shader_parameter("glow_col", _ink(s.col))
		s.beam.mesh = Drops.beam(s.step)
	var w: float = 0.35 + 0.22 * s.step; var q := maxf(s.punch, 0.35 * w)
	if s.rattle <= 0.0: s.rattle = 0.34; Sfx.at("rattle" if s.k == "chest" else "capsule", s.at, -9.0 + 1.5 * s.step, 0.95 + 0.09 * s.step)
	s.beam.scale.y = 0.14 + 0.07 * s.step + 0.12 * s.punch; s.beam.position = s.at + Vector3.UP * (0.1 if s.k == "chest" else 0.02)
	if randf() < dt * (8.0 + 14.0 * s.step): var a := randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * randf_range(1.2, 2.2); Fx.p(s.at + o + Vector3.UP * randf_range(0.1, 1.6), -o * 1.9, s.col, 0.45, 0.10 + 0.01 * s.step, 0.02)      # the air is drawn into it
	if s.k == "chest":
		n.node.position = n.d.p + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * 0.022 * w + Vector3.UP * 0.16 * s.punch; n.node.scale = Vector3(1.0 + 0.10 * q, 1.0 - 0.08 * q + 0.16 * s.punch, 1.0 + 0.10 * q)
		n.lid.rotation = Vector3(0.05 + 0.10 * w * absf(sin(s.t * 27.0)) + 0.22 * s.punch, 0.0, sin(s.t * 33.0) * 0.03 * w)
	else:
		s.ball.position = s.at + Vector3.UP * (0.3 + 0.35 * s.punch) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.02 * w; s.ball.basis = Basis(Vector3.FORWARD.rotated(Vector3.UP, s.t), sin(s.t * 21.0) * 0.3 * w).scaled(Vector3.ONE * (1.0 + 0.3 * s.punch + 0.07 * s.step))

func _close(s: Dictionary) -> float: return clampf(1.3 - World.I.cam_pos.distance_to(s.at) / 25.0, 0.0, 1.0)

func _burst(s: Dictionary, n: Dictionary) -> void:
	var b: int = s.best; var c: Color = s.col; var at: Vector3 = s.at + Vector3.UP * 0.6; s.ph = "after"; s.t = 0.0; s.out = 0; Game.drops.spring(s.at); var mine: bool = not s.ids.is_empty()
	Sfx.at("lid" if s.k == "chest" else "capsule", at, 2.0 if s.k == "chest" else 3.0, 1.0 if s.k == "chest" else 1.25); if s.k == "chest": Sfx.at("chest", at, -4.0)
	Fx.shell(at, 2.0 + 0.7 * b, c, 0.4); Fx.shell(s.at + Vector3.UP * 0.15, 3.0 + 1.3 * b, c, 0.6, true); Fx.sparks(at, c, 16 + 12 * b, 9.0 + 2.5 * b, 0.6 + 0.08 * b, 0.14, Vector3.UP); Fx.light(at, c, 3.0 + 1.5 * b, 9.0 + 3.0 * b, 0.5 + 0.1 * b)
	if mine: for i in Fx.many(14 + 8 * b): Fx.p(at + Fx.rv() * 0.3, Vector3(randf_range(-3, 3), randf_range(5, 10), randf_range(-3, 3)), [Color("ffd23f"), Color("ffe9a0"), c][i % 3], randf_range(0.7, 1.2), 0.07, 0.05, 15.0, 0.4, 0.0, 0.0, 1.0, randf_range(-12, 12))      # confetti
	if mine and Game.player: var k := _close(s); Fx.I.add_shake((0.1 + 0.08 * b) * k); Game.player.fov_now -= (1.0 + 1.1 * b) * k * Game.settings.shake
	s.beam.mesh = Drops.beam(b)
	if s.k != "capsule": n.node.position = n.d.p; return
	var o := Game.drops.find(s.ids[0]) if mine else {}
	if not o.is_empty(): o.erase("late"); o.held = true; o.t = 0.0; o.hit = 0.0; o.p = s.at; o.node.visible = true; o.node.position = s.at
	if b >= 2: Sfx.at(["loot_rare", "loot_epic", "loot_gold", "loot_gold"][b - 2], at, 2.0)
	if b >= 3: Fx.beam(at + Vector3.UP * 45.0, at, c, 0.5 * (b - 2), 0.4 + 0.1 * b)
	if b == 4: Game.toast(Loc.t("*** JACKPOT ***"), Color("fbbf24")); Sfx.play("victory", -4.0)
	elif b == 3: Game.toast(Loc.t("SUPER RARE!"), Color("c084fc"))

func _after(s: Dictionary, n: Dictionary, dt: float) -> bool:
	## What was in it comes out, the best one last. True when it is over.
	if s.k == "chest":
		n.lid.rotation = Vector3(OPEN * (1.0 - exp(-s.t * 11.0) * cos(s.t * 15.0)), 0, 0); var sq := exp(-s.t * 8.0) * cos(s.t * 22.0) * 0.16; n.node.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq); s.beam.scale.y = maxf((0.25 + 0.15 * s.best) * clampf(1.0 - (s.t - s.ids.size() * BETWEEN) / AFTER, 0.0, 1.0), 0.02)
		while s.out < s.ids.size() and s.t >= 0.05 + s.out * BETWEEN + (0.25 if s.out == s.ids.size() - 1 and s.best >= 3 and s.out > 0 else 0.0):
			var o := Game.drops.find(s.ids[s.out]); var a: float = (s.out - (s.ids.size() - 1) * 0.5) * 0.75; s.out += 1
			if not o.is_empty() and o.has("late"): Game.drops.let_go(o, s.at + Vector3.UP * 0.8, (-n.node.global_basis.z.normalized()).rotated(Vector3.UP, a) * 3.4 + Vector3.UP * 9.0)
		return s.t > s.ids.size() * BETWEEN + AFTER
	for k in 2: var h: Node3D = s.ball.get_child(k); var e := 1.0 if k == 0 else -1.0; h.position = Vector3(e * s.t * 2.6, s.t * (5.0 if k == 0 else 1.5) - 9.0 * s.t * s.t, 0); h.rotation = Vector3(s.t * 9.0 * e, 0, s.t * 7.0); h.scale = Vector3.ONE * clampf(1.6 - s.t * 2.2, 0.001, 1.0)
	s.beam.visible = false; var o := Game.drops.find(s.ids[0]) if not s.ids.is_empty() else {}
	if o.is_empty() or not o.has("held"): return s.t > 0.8
	o.p = s.at + Vector3.UP * 0.75 * (1.0 - pow(1.0 - minf(s.t * 3.0, 1.0), 3.0)); o.node.position = o.p
	if s.t < HOVER[s.best]: return false
	o.erase("held"); o.v = Vector3(0, -1, 0); return false
