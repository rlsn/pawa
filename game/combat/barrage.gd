class_name Barrage
extends MultiMeshInstance3D
## A bullet hell, next to Combat and not part of it. It was made for one boss (actors/lady.gd), and now every boss, every elite and the patterns of all
## the others use it (Boss._v, Tricks.spray). Combat steps every shot, so it can have a few hundred. Here a shot is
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
	var own: Node3D; var dm := 1.0; var who := ""; var el := 0; var hers := false      # who fired it, how hard they hit, what to call them if you die of it
	var slot := 0                  # where its pictures begin
	var ends := PackedFloat32Array()      # how long each of them flies: walls stop them, and so can you. Empty: all as long as the volley
	var free := PackedFloat32Array()      # and how long without Drawing the Line, which comes and goes
	func far(t: float) -> float: return r0 + s * t + 0.5 * a * t * t
	func spot(i: int, t: float) -> Vector3:
		var d := dirs[i] if w == 0.0 else dirs[i].rotated(Vector3.UP, w * (1.0 - exp(-0.9 * t)))
		return at + base[i] + d * (far(t) * k[i])

var live: Array[Volley] = []
var now := 0.0
var rate := 1.0; var rate_to := 1.0      # how fast time goes for them: 0 and they hang in the air, below that and they fly back to where they came from
var head := 0
var until := PackedFloat32Array()      # when each picture is free again
var gone := 0.0                # and when the last of them is. Nothing is drawn after that
var mat := ShaderMaterial.new()
var own: Node3D                # who fires them
var dm := 1.0
var grazed := 0; var graze_t := 0.0
var fired := 0                 # so far, for tests

func _init() -> void:
	I = self
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mat.shader = load("res://shaders/barrage.gdshader")
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.use_custom_data = true; multimesh.mesh = q; multimesh.instance_count = CAP
	material_override = mat; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000); top_level = true
	for i in CAP: multimesh.set_instance_transform(i, NONE)
	until.resize(CAP); visible = false

static func here() -> Barrage:
	if I == null: Combat.I.add_child(Barrage.new())
	return I
static func of(e: Enemy, d: Dictionary) -> void: here().add(d, e)

func _exit_tree() -> void: if I == self: I = null

const TINT := [Color("ff7a2e"), Color("ffc24a"), Color("fff0d2"), Color("ff3d3a"), Color("c04aff"), Color("4ad8ff"), Color("ff6ab0"), Color("7a2cff"), Color("8ae04a"), Color("4a8cff"), Color("bff4ff"), Color("c9d1e0"), Color("b87a45"), Color("3fe0c0"), Color("ff3df2"), Color("d8ff3a")]
## What they look like: a pearl, a petal, a page, a sunburst, a big soft sun. Those are hers. The others have a tire, a dart, a pixel, a cross, a heart, a
## scythe, a flame and a house as well, so that you can tell by its shots who is firing.
enum { PEARL, PETAL, PAGE, STAR, SUN, TIRE, DART, PIXEL, CROSS, HEART, MOON, FLAME, HOUSE }
const HIT := [0.52, 0.42, 0.55, 0.50, 0.66, 0.50, 0.38, 0.50, 0.46, 0.48, 0.44, 0.42, 0.50]      # how much of the picture hurts

func add(d: Dictionary, by: Enemy = null) -> void:
	## Unfolds a volley. "f" is its form:
	##   ring    n shots around "u" over an arc, in h storeys. star: that many points, amp: how long they are
	##   ball    n shots in every direction
	##   wall    n columns and h storeys side by side, all going to u, without the columns in gaps
	##   rain    n shots out of the sky over a circle of radius r, leaning to u
	##   list    from p[i] to q[i]
	## by: whose it is. Nobody: hers. Hers fly over an empty terrace, everybody else's end at walls and hills.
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
	v.hers = by == null; v.own = own if v.hers else by; v.dm = dm if v.hers else by.dm; v.who = Loc.t(Geo.BOSS_NAME.claude) if v.hers else by.title(); v.el = d.get("el", 0)
	if not v.hers and until[(head + v.dirs.size() - 1) % CAP] > now: return      # full. What cannot be seen must not hurt
	v.k0 = 1.0 - absf(d.get("amp", 0.0)); v.k1 = 1.0 + absf(d.get("amp", 0.0))
	if v.row != Vector3.ZERO and v.row.is_finite():
		v.b0 = 1e9; v.b1 = -1e9; for q in v.base: var x := q.dot(v.row); v.b0 = minf(v.b0, x); v.b1 = maxf(v.b1, x)
	if not v.hers: _walls(v)
	if not Gags.I.walls.is_empty(): _fence(v, false)
	live.append(v); fired += v.dirs.size(); v.slot = head; visible = true; gone = maxf(gone, v.t0 + v.life)
	var c: int = d.get("c", 0); var c2: int = d.get("c2", c); var look: int = d.get("look", 0); v.size *= [1.0, 1.15, 1.2, 1.1, 1.0, 1.15, 1.15, 0.95, 1.1, 1.2, 1.3, 1.25, 1.25][look]; var hit := v.size * float(HIT[look]); d["hit"] = hit
	var soft := Vector4(v.s, v.a, v.r0, 0.0); var nm := v.dirs.size()
	for i in nm:
		multimesh.set_instance_transform(head, Transform3D(Basis(v.dirs[i], Vector3(v.t0, v.life if v.ends.is_empty() else v.ends[i], v.w), Vector3(v.size, float(look), float(i % 7))), v.at + v.base[i]))
		multimesh.set_instance_custom_data(head, Color(soft.x, soft.y, soft.z, v.k[i])); multimesh.set_instance_color(head, TINT[c if i % 2 == 0 else c2]); until[head] = v.t0 + v.life; head = (head + 1) % CAP
	v.size = hit

func _walls(v: Volley) -> void:
	## Where does each of them hit something? Looked up once, when it is fired: along the straight ones in one go, along the others in a few steps.
	var k := 1 if v.w == 0.0 and v.a == 0.0 else 4; v.ends.resize(v.dirs.size()); v.ends.fill(v.life); var out := Gags.I.bodies()
	for i in v.dirs.size():
		var a := v.spot(i, 0.0)
		for s in k:
			var t := v.life * (s + 1) / k; var b := v.spot(i, t); var h := Combat.I._ray(a, b, 1, out)
			if not h.is_empty(): v.ends[i] = maxf(v.life * (s + a.distance_to(h.position) / maxf(a.distance_to(b), 0.01)) / k, 0.05); break
			a = b

## Drawing the Line stops all of them, hers as well. Where they meet it is worked out when one of both is new, and again when it is gone, a few hundred
## shots per frame, because a full sky at once would be felt.
const FENCED := 700
const STEPS := 12              # how many straight pieces stand for the way of one that turns or changes its speed
var todo: Array[Volley] = []
func fence() -> void: todo = live.duplicate()
func _fence(v: Volley, drawn := true) -> void:
	if v.free.is_empty():
		if Gags.I.walls.is_empty(): return
		if v.ends.is_empty(): v.ends.resize(v.dirs.size()); v.ends.fill(v.life)
		v.free = v.ends.duplicate()
	var age := maxf(now - v.t0, 0.0); var k := 1 if v.w == 0.0 and v.a == 0.0 else STEPS
	for i in v.dirs.size():
		if v.ends[i] <= age: continue      # over already
		var end := v.free[i]
		if not Gags.I.walls.is_empty():
			var a := v.spot(i, age); var t := age
			for s in k:
				var t2 := lerpf(age, v.free[i], float(s + 1) / k); var b := v.spot(i, t2); var hit := 2.0
				for w in Gags.I.walls: hit = minf(hit, Gags.I.meets(w, a, b))
				if hit <= 1.0: end = lerpf(t, t2, hit); break
				a = b; t = t2
		if is_equal_approx(end, v.ends[i]): continue
		v.ends[i] = end
		if drawn: var q := (v.slot + i) % CAP; var x := multimesh.get_instance_transform(q); x.basis.y.y = end; multimesh.set_instance_transform(q, x)

func _stop(v: Volley, i: int) -> void:
	## This one is over, a fifth of a second from now for the eye and at once for everybody else.
	if v.ends.is_empty(): v.ends.resize(v.dirs.size()); v.ends.fill(v.life)
	var t := maxf(now - v.t0, 0.0); v.ends[i] = minf(v.ends[i], t); if not v.free.is_empty(): v.free[i] = v.ends[i]
	var s := (v.slot + i) % CAP; var x := multimesh.get_instance_transform(s); x.basis.y.y = minf(x.basis.y.y, t + 0.2) if now >= v.t0 else 0.0; multimesh.set_instance_transform(s, x); until[s] = minf(until[s], now + 0.2)
func leave(e: Node3D) -> void:
	## Whoever falls takes everything they fired along.
	for v in live.duplicate(): if v.own == e and not v.hers: for i in v.dirs.size(): _stop(v, i)
	live = live.filter(func(v): return v.own != e or v.hers)
func bat(from: Vector3, dir: Vector3, r: float, cone: float) -> Array:
	## Whatever is in this arc is gone: [where it was, who fired it]. Hers cannot be batted away.
	var out := []
	for v in live:
		var t := now - v.t0; if v.hers or t < 0.0 or t > v.life: continue
		for i in v.dirs.size(): if v.ends[i] > t: var p := v.spot(i, t); if Melee._within(p, v.size, from, dir, r, cone): _stop(v, i); out.append([p, v.own])
	return out

func wipe() -> void:
	## Everything in the air bursts into petals and is gone.
	mat.set_shader_parameter("wiped", now); gone = now + 0.8; live.clear(); until.fill(0.0); for i in CAP: if multimesh.get_instance_transform(i).basis.y.x > now: multimesh.set_instance_transform(i, NONE)      # and what was still to come never does
func count() -> int: return live.reduce(func(n, v): return n + v.dirs.size(), 0)

func _process(dt: float) -> void:
	rate = move_toward(rate, rate_to, dt * 5.0); now += dt * rate; mat.set_shader_parameter("now", now); graze_t = maxf(graze_t - dt, 0.0)
	var n := FENCED; while n > 0 and not todo.is_empty(): var v: Volley = todo.pop_back(); n -= v.dirs.size(); if v in live: _fence(v)
	var i := 0
	while i < live.size():
		if now > live[i].t0 + live[i].life: live[i] = live[-1]; live.pop_back()
		else: i += 1
	if live.is_empty() and now > gone: visible = false
	if live.is_empty() or not Game.playing: return
	for m in Mates.here: if m.can_be_hit() and not _safe(m.center()): judge(m)
	var pl: Player = Game.player
	if pl == null or pl.down: return
	if not pl.can_be_hit() or _safe(pl.center()): return
	judge(pl)

func _safe(c: Vector3) -> bool: return Combat.I.zones.any(func(z): return z.kind == "shield" and z.c.team == 0 and z.pos.distance_to(c) < z.r)

const BODY := 0.18             # you are this thin here, or nobody would ever get through
const TALL := 0.62             # half as high as what can be hit of you
static func gap(o: Vector3) -> float: o.y = maxf(absf(o.y) - TALL, 0.0); return o.length()
func judge(pl: Node3D) -> void:
	var c: Vector3 = pl.center(); var hit := touch(c, now)
	if hit.is_empty(): return
	if hit[0] > 0.0:
		if graze_t <= 0.0 and pl is Player: graze_t = 0.09; grazed += 1; Fx.sparks(c.lerp(hit[2], 0.6), Color("ffd890"), 2, 5.0); Sfx.play("graze", -17.0, randf_range(0.95, 1.12))
		return
	var o: Vector3 = c - hit[2]; o.y = 0.0; var v: Volley = hit[1]; pl.hurt(v.dmg * v.dm, v.el, o.normalized() * 3.0, v.own if is_instance_valid(v.own) else null, false, "", ["hit", v.who])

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
			if not v.ends.is_empty() and age > v.ends[i]: continue
			var p := v.spot(i, age); if absf(p.x - c.x) > reach or absf(p.z - c.z) > reach: continue
			var g := gap(c - p) - v.size - BODY
			if g < best: best = g; out = [g, v, p]
	return out
