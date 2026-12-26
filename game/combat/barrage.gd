class_name Barrage
extends MultiMeshInstance3D
## A bullet hell for one boss (actors/lady.gd), next to Combat and not part of it. Combat steps every shot, so it can have a few hundred. Here a shot is
## never stepped at all: where it is follows from when it was fired, the shader works that out for the picture, and only volleys that can reach you right
## now are looked at. So thousands of them cost about as much as nothing.
##   The host sends each volley as a few numbers, everybody unfolds the same one from them, and every player judges what hits them.
##   All shots of a volley share how far they have come: r(t) = r0 + s t + a t² / 2, each times its own factor. Around "at" they turn by w in the end.

const CAP := 6144
const TOP := 26.0              # nothing gets faster than this
static var I: Barrage

const NONE := Transform3D(Vector3.ZERO, Vector3(-1e4, 0.01, 0), Vector3.ZERO, Vector3.ZERO)

class Volley:
	var t0 := 0.0; var life := 6.0; var at := Vector3.ZERO; var s := 10.0; var a := 0.0; var w := 0.0; var r0 := 0.0; var size := 0.6; var dmg := 12.0
	var flat := true               # all of them go sideways, so how far away you are on the ground says it all
	var row := Vector3.ZERO        # or all of them go this way
	var dirs := PackedVector3Array(); var base := PackedVector3Array(); var k := PackedFloat32Array()
	var k0 := 1.0; var k1 := 1.0; var b0 := 0.0; var b1 := 0.0      # the least and the most of the factors, and of how far ahead a shot starts
	func far(t: float) -> float: return r0 + s * t + 0.5 * a * t * t
	func spot(i: int, t: float) -> Vector3:
		var d := dirs[i] if w == 0.0 else dirs[i].rotated(Vector3.UP, w * (1.0 - exp(-0.9 * t)))
		return at + base[i] + d * (far(t) * k[i])

var live: Array[Volley] = []
var now := 0.0
var rate := 1.0; var rate_to := 1.0      # how fast time goes for them: 0 and they hang in the air, below that and they fly back to where they came from
var head := 0
var mat := ShaderMaterial.new()
var own: Node3D                # who fires them
var dm := 1.0
var grazed := 0; var graze_t := 0.0
var fired := 0                 # so far, for tests

func _init() -> void:
	I = self
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mat.shader = load("res://shaders/barrage.gdshader")
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.use_custom_data = true; multimesh.mesh = q; multimesh.instance_count = CAP
	material_override = mat; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 400, 800)); top_level = true
	for i in CAP: multimesh.set_instance_transform(i, NONE)

func _exit_tree() -> void: if I == self: I = null

const TINT := [Color("ff7a2e"), Color("ffc24a"), Color("fff0d2"), Color("ff3d3a"), Color("c04aff"), Color("4ad8ff"), Color("ff6ab0"), Color("7a2cff"), Color("8ae04a"), Color("4a8cff"), Color("bff4ff")]
## What they look like: a pearl, a petal, a page, a sunburst, a big soft sun.
enum { PEARL, PETAL, PAGE, STAR, SUN }
const HIT := [0.52, 0.42, 0.55, 0.50, 0.66]      # how much of the picture hurts

func add(d: Dictionary) -> void:
	## Unfolds a volley. "f" is its form:
	##   ring    n shots around "u" over an arc, in h storeys. star: that many points, amp: how long they are
	##   ball    n shots in every direction
	##   wall    n columns and h storeys side by side, all going to u, without the columns in gaps
	##   rain    n shots out of the sky over a circle of radius r, leaning to u
	##   list    from p[i] to q[i]
	var v := Volley.new(); v.t0 = now + d.get("wait", 0.0); v.at = d.at; v.s = d.get("s", 10.0); v.a = d.get("a", 0.0); v.w = d.get("w", 0.0); v.r0 = d.get("r0", 1.0); v.size = d.get("size", 0.6); v.life = d.get("life", 6.0); v.dmg = d.get("dmg", 12.0)
	var u: Vector3 = d.get("u", Vector3.FORWARD); var n: int = d.get("n", 24); var h: int = d.get("h", 1); var up: float = d.get("up", 1.5)
	match d.f:
		"ring":
			var arc: float = d.get("arc", TAU); var full := arc > TAU - 0.01; var star: float = d.get("star", 0.0); var amp: float = d.get("amp", 0.0); u = Vector3(u.x, 0, u.z).normalized()
			for j in h: for i in n:
				var g := arc * (float(i) / n if full else (float(i) / maxi(n - 1, 1) - 0.5)); v.dirs.append(u.rotated(Vector3.UP, g)); v.base.append(Vector3(0, j * up, 0)); v.k.append(1.0 + amp * cos(g * star) if star > 0.0 else 1.0)
		"ball":
			v.flat = false; var turn: float = d.get("turn", 0.0)
			for i in n: var y := 1.0 - 2.0 * (i + 0.5) / n; var g := i * 2.39996 + turn; var r := sqrt(1.0 - y * y); v.dirs.append(Vector3(cos(g) * r, y, sin(g) * r)); v.base.append(Vector3.ZERO); v.k.append(1.0)
		"wall":
			u = u.normalized(); v.row = u; var side := u.cross(Vector3.UP).normalized(); var gaps: Array = d.get("gaps", []); var step: float = d.get("step", 1.6); var bow: float = d.get("bow", 0.0)
			for i in n:
				if i in gaps: continue
				var o := i - (n - 1) * 0.5; for j in h: v.dirs.append(u); v.base.append(side * o * step + Vector3(0, j * up, 0) + u * bow * cos(o / n * PI)); v.k.append(1.0)
		"rain":
			u = u.normalized(); v.row = u; var rng := RandomNumberGenerator.new(); rng.seed = d.sd; var R: float = d.get("r", 50.0)
			for i in n: var g := rng.randf() * TAU; var r := sqrt(rng.randf()) * R; v.dirs.append(u); v.base.append(Vector3(cos(g) * r, 0, sin(g) * r) - u * rng.randf() * float(d.get("deep", 18.0))); v.k.append(1.0)
		"list":
			v.flat = false; v.row = Vector3.INF
			for i in d.p.size(): v.dirs.append((d.q[i] as Vector3).normalized()); v.base.append(d.p[i] - v.at); v.k.append(1.0)
	if v.dirs.is_empty(): return
	v.k0 = 1.0 - absf(d.get("amp", 0.0)); v.k1 = 1.0 + absf(d.get("amp", 0.0))
	if v.row != Vector3.ZERO and v.row.is_finite():
		v.b0 = 1e9; v.b1 = -1e9; for q in v.base: var x := q.dot(v.row); v.b0 = minf(v.b0, x); v.b1 = maxf(v.b1, x)
	live.append(v); fired += v.dirs.size()
	var c: int = d.get("c", 0); var c2: int = d.get("c2", c); var look: int = d.get("look", 0); v.size *= [1.0, 1.15, 1.2, 1.1, 1.0][look]; var hit := v.size * float(HIT[look]); d["hit"] = hit
	var soft := Vector4(v.s, v.a, v.r0, 0.0); var nm := v.dirs.size()
	for i in nm:
		multimesh.set_instance_transform(head, Transform3D(Basis(v.dirs[i], Vector3(v.t0, v.life, v.w), Vector3(v.size, float(look), float(i % 7))), v.at + v.base[i]))
		multimesh.set_instance_custom_data(head, Color(soft.x, soft.y, soft.z, v.k[i])); multimesh.set_instance_color(head, TINT[c if i % 2 == 0 else c2]); head = (head + 1) % CAP
	v.size = hit

func wipe() -> void:
	## Everything in the air bursts into petals and is gone.
	mat.set_shader_parameter("wiped", now); live.clear(); for i in CAP: if multimesh.get_instance_transform(i).basis.y.x > now: multimesh.set_instance_transform(i, NONE)      # and what was still to come never does
func count() -> int: return live.reduce(func(n, v): return n + v.dirs.size(), 0)

func _process(dt: float) -> void:
	rate = move_toward(rate, rate_to, dt * 5.0); now += dt * rate; mat.set_shader_parameter("now", now); graze_t = maxf(graze_t - dt, 0.0)
	var i := 0
	while i < live.size():
		if now > live[i].t0 + live[i].life: live[i] = live[-1]; live.pop_back()
		else: i += 1
	var pl: Player = Game.player
	if pl == null or pl.down or not Game.playing or live.is_empty(): return
	if not pl.can_be_hit() or _safe(pl.center()): return
	judge(pl)

func _safe(c: Vector3) -> bool: return Combat.I.zones.any(func(z): return z.kind == "shield" and z.c.team == 0 and z.pos.distance_to(c) < z.r)

const BODY := 0.18             # you are this thin here, or nobody would ever get through
const TALL := 0.62             # half as high as what can be hit of you
static func gap(o: Vector3) -> float: o.y = maxf(absf(o.y) - TALL, 0.0); return o.length()
func judge(pl: Player) -> void:
	var c := pl.center(); var hit := touch(c, now)
	if hit.is_empty(): return
	if hit[0] > 0.0:
		if graze_t <= 0.0: graze_t = 0.09; grazed += 1; Fx.sparks(c.lerp(hit[2], 0.6), Color("ffd890"), 2, 5.0); Sfx.play("graze", -17.0, randf_range(0.95, 1.12))
		return
	var o: Vector3 = c - hit[2]; o.y = 0.0; pl.hurt(hit[1].dmg * dm, 0, o.normalized() * 3.0, own if is_instance_valid(own) else null, false, "", ["hit", Loc.t(Geo.BOSS_NAME.claude)])

func touch(c: Vector3, t: float) -> Array:
	## The shot closest to this place at that time, as [how far from hurting, its volley, where it is], or nothing when none is near.
	var best := 0.55; var out := []
	for v in live:
		var age := t - v.t0; if age < 0.12 or age > v.life - 0.1: continue
		var reach := v.size + BODY + best; var r := v.far(age)
		if v.row == Vector3.ZERO:      # around one place
			var o := c - v.at; if v.flat: o.y = 0.0
			var d := o.length(); if d < minf(r * v.k0, r * v.k1) - reach or d > maxf(r * v.k0, r * v.k1) + reach: continue
		elif v.row.is_finite():
			var d := (c - v.at).dot(v.row) - r; if d < v.b0 - reach - 1.0 or d > v.b1 + reach + 1.0: continue
		for i in v.dirs.size():
			var p := v.spot(i, age); if absf(p.x - c.x) > reach or absf(p.z - c.z) > reach: continue
			var g := gap(c - p) - v.size - BODY
			if g < best: best = g; out = [g, v, p]
	return out
