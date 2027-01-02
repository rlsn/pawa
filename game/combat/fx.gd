class_name Fx
extends Node3D
## All transient visuals. Four ring-buffered MultiMeshes, so any amount of chaos is ~5 draw calls.

static var I: Fx
const NP := 3000
const NS := 72
const NB := 160
const NW := 1600                  # weather, so a blizzard cannot push sparks and warnings out early
var mats: Array[ShaderMaterial] = []
var pm: MultiMesh; var sm: MultiMesh; var bm: MultiMesh
var wm: MultiMesh; var wi := 0
var pi := 0; var si := 0; var bi := 0
var now := 0.0
var lights: Array = []
var numbers: Array = []           # floating combat text, drawn by the HUD
var sums := {}                    # monster and kind of hit -> the number that is still adding up
var shake := 0.0
var detail := 1.0
# There is room for NP particles. When far more than that are asked for they only push each other out before anybody has seen them,
# so bursts get thinner instead, and each of their sparks lives its whole life.
const ROOM := 5000.0             # particles a second that fit, at about half a second each
const BURST := 500.0             # and at once: a chain of a hundred blasts in one picture is as bright with less
var room := 1.0                  # what part of a burst is drawn
var booms := 0                   # blasts since the last picture
var asked := 0.0; var rate := 0.0      # how many bursts wanted since the last picture, and a second
static var dim := 1.0            # how much is left of what is drawn right now: less while the shots of a friend are at work, see Combat.seen
static func many(n: float) -> int:
	if dim <= 0.0: return 0
	var k := n * I.detail; I.asked += k; var fit := I.room if I.asked < BURST else minf(I.room, BURST / I.asked)
	return int(k) if fit >= 1.0 else int(k * fit + randf())

func _init() -> void: I = self

func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	pm = _mk(q, "fxp", NP, 5); wm = _mk(q, "fxp", NW, 5)
	var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 24; s.rings = 12
	sm = _mk(s, "fxs", NS, 4)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
		st.set_uv(Vector2(v[0], v[1])); st.add_vertex(Vector3(v[0], v[1], 0))
	bm = _mk(st.commit(), "fxb", NB, 6)
	for i in 5:
		var l := OmniLight3D.new(); l.visible = false; l.omni_attenuation = 1.4; l.light_specular = 0.0
		add_child(l); lights.append([l, 0.0, 1.0, 1.0])

func _mk(mesh: Mesh, sh: String, n: int, prio: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = mesh; mm.instance_count = n
	var dead := Transform3D(Vector3.ZERO, Vector3(-99, 0.01, 0), Vector3.ZERO, Vector3.ZERO)
	for i in n: mm.set_instance_transform(i, dead)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/%s.gdshader" % sh); mt.render_priority = prio
	mats.append(mt)
	var node := MultiMeshInstance3D.new(); node.multimesh = mm; node.material_override = mt
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000)
	add_child(node)
	return mm

func _process(dt: float) -> void:
	now += dt
	rate = lerpf(rate, asked / maxf(dt, 0.001), 1.0 - exp(-dt * 8.0)); asked = 0.0; booms = 0; room = minf(ROOM / maxf(rate, 1.0), 1.0)
	for m in mats: m.set_shader_parameter("now", now)
	for l in lights:
		if l[1] > 0.0:
			l[1] -= dt
			l[0].light_energy = l[3] * maxf(l[1] / l[2], 0.0)
			if l[1] <= 0.0: l[0].visible = false
	shake = move_toward(shake, 0.0, dt * (1.2 + shake * 3.0))
	var i := numbers.size() - 1
	while i >= 0:
		var n: Dictionary = numbers[i]; if n.has("sum") and n.t < 0.12: n.s = Kit.num(maxf(roundf(n.sum), 1.0))      # before it gets older: from then on nothing is added
		n.t += dt
		if n.t > n.life: numbers.remove_at(i)
		i -= 1
	if sums.size() > 150: for k in sums.keys(): if sums[k].t >= 0.12: sums.erase(k)

static func p(pos: Vector3, vel: Vector3, col: Color, life: float, s0: float, s1: float, grav := 0.0, drag := 0.0, add := 1.0, stretch := 0.0, shape := 0.0, spin := 0.0) -> void:
	var f := I
	if f == null or dim <= 0.0: return
	if dim < 1.0: col.a *= dim
	f.pi = (f.pi + 1) % NP
	f._put(f.pm, f.pi, Transform3D(vel, Vector3(f.now, life, grav), Vector3(s0, s1, drag), pos), col, Color(add, spin, stretch, shape))

func _put(mm: MultiMesh, i: int, t: Transform3D, col: Color, how: Color) -> void:
	mm.set_instance_transform(i, t); mm.set_instance_color(i, col); mm.set_instance_custom_data(i, how)

static func air(pos: Vector3, vel: Vector3, col: Color, life: float, s0: float, s1: float, add := 1.0, stretch := 0.0, shape := 0.0, spin := 0.0) -> void:
	var f := I
	f.wi = (f.wi + 1) % NW
	f._put(f.wm, f.wi, Transform3D(vel, Vector3(f.now, life, 0.0), Vector3(s0, s1, 0.0), pos), col, Color(add, spin, stretch, shape))

static func rv() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()

static func sparks(pos: Vector3, col: Color, n: int, sp: float, life := 0.45, size := 0.14, bias := Vector3.ZERO) -> void:
	for i in many(n): p(pos, (rv() + bias).normalized() * sp * randf_range(0.35, 1.0), col, life * randf_range(0.6, 1.2), size, 0.02, 14.0, 2.0, 1.0, 1.4)

static func debris(pos: Vector3, col: Color, n: int, sp: float) -> void:
	if I == null: return
	for i in many(n):
		p(pos + rv() * 0.6, (rv() + Vector3.UP * 0.8) * sp * randf_range(0.4, 1.0), col.lightened(randf() * 0.25).darkened(randf() * 0.2), randf_range(0.6, 1.3), randf_range(0.1, 0.32), 0.04, 20.0, 0.6, 0.0, 0.0, 1.0, randf_range(-9, 9))

static func smoke(pos: Vector3, col: Color, n: int, size: float, rise := 1.5) -> void:
	for i in many(n): p(pos + rv() * size * 0.5, rv() * size * 1.1 + Vector3.UP * rise, Color(col.r, col.g, col.b, 0.34), randf_range(0.4, 0.95), size * 0.22, size * randf_range(0.4, 0.75), -1.0, 2.2, 0.0, 0.0, 2.0)

static func shell(pos: Vector3, r: float, col: Color, life := 0.45, ring := false) -> void:
	var f := I; if dim <= 0.0: return
	if dim < 1.0: col.a *= dim
	f.si = (f.si + 1) % NS
	f.sm.set_instance_transform(f.si, Transform3D(Vector3(f.now, life, r), Vector3(1.0 if ring else 0.0, 0, 0), Vector3.ZERO, pos))
	f.sm.set_instance_color(f.si, col)

static func beam(a: Vector3, b: Vector3, col: Color, w := 0.25, life := 0.18) -> void:
	var f := I; if dim <= 0.0: return
	if dim < 1.0: col.a *= dim
	f.bi = (f.bi + 1) % NB
	f.bm.set_instance_transform(f.bi, Transform3D(b - a, Vector3(f.now, life, w), Vector3.ZERO, a))
	f.bm.set_instance_color(f.bi, col)

static func bolt(a: Vector3, b: Vector3, col: Color, w := 0.22) -> void:
	var n := clampi(int(a.distance_to(b) / 2.0), 3, 12)
	var last := a
	for i in range(1, n + 1):
		var q := a.lerp(b, i / float(n))
		if i < n: q += rv() * a.distance_to(b) * 0.05
		beam(last, q, col, w, 0.22)
		if i < n and randf() < 0.3: beam(q, q + (rv() + (b - a).normalized()) * 1.4, col, w * 0.5, 0.14)
		last = q

static var gain := 1.0      # flashes reach further in the dark places
static func light(pos: Vector3, col: Color, e: float, rng: float, life := 0.25) -> void:
	if dim <= 0.0: return
	e *= gain * dim; rng *= sqrt(gain)
	var best := 0
	for i in I.lights.size():
		if I.lights[i][1] < I.lights[best][1]: best = i
	var l: Array = I.lights[best]
	l[0].position = pos; l[0].light_color = col; l[0].omni_range = rng; l[0].visible = true; l[0].light_energy = e
	l[1] = life; l[2] = life; l[3] = e

static func boom(pos: Vector3, r: float, el: int, col: Color) -> void:
	I.booms += 1; var c := col
	if el & Mods.FIRE: c = Color("ff8a2f")
	elif el & Mods.ICE: c = Color("8fe8ff")
	elif el & Mods.TOX: c = Color("9dff4a")
	elif el & Mods.ZAP: c = Color("b7a0ff")
	shell(pos, r, c, 0.32 + r * 0.03)
	if I.booms > 24: sparks(pos, c, 6, 9.0 + r * 3.0, 0.55, 0.12 + r * 0.02); return      # there are 72 shells and 5 lights in all, the rest would only wipe out what has just begun
	shell(pos + Vector3.UP * 0.2, r * 1.35, c, 0.4 + r * 0.03, true)
	sparks(pos, c.lightened(0.3), int(8 + r * 3), 9.0 + r * 3.0, 0.55, 0.12 + r * 0.02)
	smoke(pos, Color(0.42, 0.39, 0.45) if not el & Mods.ICE else Color(0.8, 0.93, 1.0), int(4 + r * 1.6), r * 0.62)
	for i in many(3 + r): p(pos + rv() * r * 0.25, rv() * r * 1.5, c, randf_range(0.18, 0.4), r * 0.55, r * 0.15, 0.0, 3.0)
	light(pos + Vector3.UP, c, 3.0 + r * 0.4, r * 3.5, 0.35)
	var cam := I.get_viewport().get_camera_3d()
	if cam: I.add_shake(r * 0.09 / (1.0 + cam.global_position.distance_to(pos) * 0.06))

func add_shake(v: float) -> void: v *= dim; shake = minf(maxf(shake, v) + v * 0.25, 1.3)

static func word(pos: Vector3, txt: String, col: Color, big := false, life := 0.0) -> void:
	number(pos, 0.0, col, big, txt); if life > 0.0: I.numbers[-1].life = life      # says what happened, so it stays when damage numbers are off
static func damage(id: int, pos: Vector3, amt: float, col: Color, crit: bool, heft := 0.0) -> void:
	## Hits on the same target within a moment add up to one number. Criticals keep their own, unless there are more than anybody can read.
	var busy := I.numbers.size() > 40; if I.numbers.is_empty(): I.sums.clear()
	if not crit or busy:
		var n: Dictionary = I.sums.get(id * 2 + int(crit), {})
		if not n.is_empty() and n.t < 0.12: n.sum += amt; n.c = col; n.heft = maxf(n.heft, heft); n.s = Kit.num(maxf(roundf(n.sum), 1.0)) if not busy else n.s; return
	number(pos, amt, col, crit); I.numbers[-1].heft = heft; if not crit or busy: var n: Dictionary = I.numbers[-1]; n["sum"] = amt; I.sums[id * 2 + int(crit)] = n
static func number(pos: Vector3, amt: float, col: Color, big := false, txt := "") -> void:
	if I.numbers.size() > 70: I.numbers.pop_front().t = 9.0
	I.numbers.append({"p": pos + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.5), randf_range(-0.4, 0.4)), "s": txt if txt != "" else Kit.num(maxf(roundf(amt), 1.0)), "c": col, "big": big, "word": txt != "" and amt <= 0.0, "t": 0.0, "life": 0.95 if big else 0.7, "heft": 0.0, "dx": randf_range(-26, 26)})
