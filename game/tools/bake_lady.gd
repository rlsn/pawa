extends SceneTree
## Sculpts LADY CLAUDE:  godot --headless --path game -s tools/bake_lady.gd
## In metres, as a person of 1.72 m who looks along -z. Her right hand is at +x. actors/lady.gd puts the pieces together and moves them.
## Colour alpha says what something is made of, see shaders/lady.gdshaderinc. UV.x is how much a place sways, UV.y where in the wave it is.
const GLOW := 0.0; const GOLD := 0.3; const HAIR := 0.5; const SKIN := 0.7; const DECAL := 0.86; const CLOTH := 1.0
const IVORY := Color("fbf3e6"); const CREAM := Color("eadcc6"); const BLACK := Color("2a2226"); const ORANGE := Color("e0622a"); const TRIM := Color("e8b45c"); const FLESH := Color("ffeee2"); const LEATHER := Color("4a2a20")
const HAIR0 := Color("b8401a"); const HAIR1 := Color("f47433"); const HAIR2 := Color("ffab53")

class Sew:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	var xf := Transform3D()
	func grid(nu: int, nv: int, f: Callable, col: Callable, sway := Callable(), closed := false, inward := false) -> void:
		## A sheet: f(s, t) is a place, col(s, t) its colour. Normals point away from the middle, or towards it.
		var o := v.size(); var P := PackedVector3Array(); var w := nu + (0 if closed else 1); var mid := Vector3.ZERO
		for j in nv + 1: for i in w: var p: Vector3 = f.call(float(i) / nu, float(j) / nv); P.append(p); mid += p
		mid /= P.size(); var N := PackedVector3Array(); N.resize(P.size()); var F := PackedInt32Array(); var side := 0.0
		for j in nv: for i in nu:
			var a := j * w + i; var b := j * w + (i + 1) % w; var d := a + w; var e := b + w
			for t in [[a, b, d], [b, e, d]]:
				var m := (P[t[2]] - P[t[0]]).cross(P[t[1]] - P[t[0]]); for k in 3: N[t[k]] += m
				side += m.dot((P[t[0]] + P[t[1]] + P[t[2]]) / 3.0 - mid); F.append_array(t)
		var s := -1.0 if (side < 0.0) != inward else 1.0
		for k in P.size():
			var i := k % w; var j := k / w; v.append(xf * P[k]); n.append((xf.basis * (N[k] * s)).normalized() if N[k].length_squared() > 1e-20 else Vector3.UP); c.append(col.call(float(i) / nu, float(j) / nv)); u.append(sway.call(float(i) / nu, float(j) / nv) if sway.is_valid() else Vector2.ZERO)
		for k in range(0, F.size(), 3): ix.append(o + F[k]); ix.append(o + F[k + (1 if s > 0 else 2)]); ix.append(o + F[k + (2 if s > 0 else 1)])
	func egg(p: Vector3, r: Vector3, col: Color, nu := 20, nv := 12) -> void:
		grid(nu, nv, func(s, t): var a: float = s * TAU; var b: float = t * PI; return p + Vector3(sin(b) * cos(a) * r.x, cos(b) * r.y, sin(b) * sin(a) * r.z), func(_s, _t): return col, Callable(), true)
	func tube(path: Array, wide: Callable, thick: float, col: Callable, sway := Callable(), sides := 7, steps := 0, up := Vector3.ZERO) -> void:
		## A lock of hair, an arm, a cord: wide(t) is its half width along a smooth path, thick how flat it is. up: which way its flat side looks, away from the neck if left out.
		if steps == 0: steps = path.size() * 4
		grid(sides, steps, func(s, t):
			var p := Sew.along(path, t); var d := (Sew.along(path, minf(t + 0.02, 1.0)) - Sew.along(path, maxf(t - 0.02, 0.0))).normalized()
			var o := up if up != Vector3.ZERO else Vector3(p.x, 0.02, p.z); var x := d.cross(o); x = x.normalized() if x.length() > 0.001 else d.cross(Vector3.RIGHT).normalized(); var y := x.cross(d); var w: float = wide.call(t); var a: float = s * TAU
			return p + x * cos(a) * w + y * sin(a) * w * thick, col, sway, true)
	static func along(path: Array, t: float) -> Vector3:
		var k := clampf(t, 0.0, 1.0) * (path.size() - 1); var i := mini(int(k), path.size() - 2)
		return (path[i] as Vector3).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], k - i)
	func fan(rim: PackedVector3Array, mid: Vector3, nn: Vector3, col: Color, edge: Color, sway := Vector2.ZERO) -> void:
		## A flat shape that is bright in the middle and has another colour at the rim.
		var o := v.size(); v.append(xf * mid); n.append((xf.basis * nn).normalized()); c.append(col); u.append(sway)
		for p in rim: v.append(xf * p); n.append((xf.basis * nn).normalized()); c.append(edge); u.append(sway)
		for i in rim.size():
			var a := o + 1 + i; var b := o + 1 + (i + 1) % rim.size(); var m := (v[b] - v[o]).cross(v[a] - v[o]); var ok := m.dot(xf.basis * nn) > 0.0; ix.append_array([o, a, b] if ok else [o, b, a])
	func append_flat(part: Mk) -> void:
		for j in part.v.size(): ix.append(v.size() + j)
		v.append_array(part.v)
		n.append_array(part.n)
		c.append_array(part.c)
		u.resize(v.size())
	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

static func m(col: Color, what: float) -> Color: return Color(col.r, col.g, col.b, what)
static func one(col: Color, what := CLOTH) -> Callable: var q := m(col, what); return func(_s, _t): return q
static func frame(p: Vector3, z: Vector3, roll := 0.0) -> Transform3D:
	## Something flat that looks along z.
	var u := Vector3.UP if absf(z.normalized().y) < 0.95 else Vector3.BACK; var b := Basis.looking_at(-z, u); return Transform3D(b * Basis(Vector3.BACK, roll), p)

func emblem(w: Sew, at: Transform3D, r: float, col: Color, rays := 12) -> void:
	## The same, embroidered.
	var was := w.xf; w.xf = was * at
	for k in rays:
		var a := k * TAU / rays; var l := r * (1.0 if k % 2 == 0 else 0.68); var d := Vector3(cos(a), sin(a), 0); var s := Vector3(-sin(a), cos(a), 0); var q := m(col, DECAL)
		w.fan(PackedVector3Array([d * r * 0.2, d * l * 0.6 + s * r * 0.075, d * l, d * l * 0.6 - s * r * 0.075]), d * l * 0.58, Vector3.BACK, q, q)
	var rim := PackedVector3Array(range(10).map(func(k): return Vector3(cos(k * TAU / 10), sin(k * TAU / 10), 0) * r * 0.13))
	w.fan(rim, Vector3.ZERO, Vector3.BACK, m(TRIM, DECAL), m(col, DECAL)); w.xf = was

# ------------------------------------------------------------------ toy proportions, the same faceted primitives as the other actors
func flower(w: Mk, at: Transform3D, r: float, petals := 9) -> void:
	w.xf = at
	for i in petals:
		var a := i * TAU / petals
		var axis := Vector3(cos(a), sin(a), 0) * r
		var side := Vector3(-axis.y, axis.x, 0) * 0.245
		var ridge := axis * 0.60 + Vector3.BACK * r * 0.14
		var tip := axis + Vector3.BACK * r * 0.04
		w.quad(Vector3.ZERO, ridge, tip, axis * 0.58 - side, ORANGE)
		w.quad(Vector3.ZERO, axis * 0.58 + side, tip, ridge, HAIR2)
	w.ball(Vector3.BACK * r * 0.17, Vector3(0.32, 0.32, 0.18) * r, m(TRIM, GOLD), 8, 4)
	w.at()

func ribbon(w: Mk, at: Transform3D, r: float) -> void:
	for d in [-1.0, 1.0]:
		w.xf = at * Transform3D(Basis(Vector3.BACK, d * 0.31), Vector3.ZERO)
		w.box(Vector3(d * 0.55, 0, 0) * r, Vector3(0.92, 0.74, 0.30) * r, BLACK)
		w.box(Vector3(d * 0.14, -0.83, 0) * r, Vector3(0.46, 1.8, 0.12) * r, BLACK, 0.7)
	w.at()

func dress() -> ArrayMesh:
	var w := Mk.new()
	# Short boots, one pleated hem and broad alternating panels.
	for d in [-1.0, 1.0]:
		w.cyl(Vector3(d * 0.118, 0.16, 0), 0.063, 0.076, 0.24, IVORY)
		w.box(Vector3(d * 0.118, 0.071, -0.038), Vector3(0.148, 0.115, 0.210), IVORY, 0.83)
		w.box(Vector3(d * 0.118, 0.018, -0.038), Vector3(0.150, 0.034, 0.213), LEATHER)
		w.box(Vector3(d * 0.118, 0.107, -0.130), Vector3(0.070, 0.023, 0.017), ORANGE)
	var hem := func(i: int, y: float, r: float) -> Vector3:
		var a := i * TAU / 32.0
		return Vector3(sin(a) * r, y, -cos(a) * r * 0.89)
	for i in 32:
		var fold := 0.024 if i % 2 else 0.0
		var other := 0.024 - fold
		var col := IVORY if mini(i, 31 - i) < 3 or i in [7, 8, 23, 24] else BLACK
		if i in [28, 27, 12, 19]: col = ORANGE
		var a: Vector3 = hem.call(i, 0.217, 0.44 + fold)
		var b: Vector3 = hem.call(i + 1, 0.217, 0.44 + other)
		var c: Vector3 = hem.call(i, 0.196, 0.449 + fold)
		var e: Vector3 = hem.call(i + 1, 0.196, 0.449 + other)
		w.quad(a, b, hem.call(i + 1, 0.605, 0.19), hem.call(i, 0.605, 0.19), col)
		w.quad(c, e, b, a, m(TRIM, GOLD))
		w.quad(hem.call(i, 0.137, 0.45 + fold), hem.call(i + 1, 0.137, 0.45 + other), e, c, CREAM if i % 2 else IVORY)
		w.tri(Vector3(0, 0.14, 0), hem.call(i + 1, 0.137, 0.45 + other), hem.call(i, 0.137, 0.45 + fold), CREAM)
	w.cyl(Vector3(0, 0.612, 0), 0.215, 0.175, 0.10, BLACK, 12)
	w.cyl(Vector3(0, 0.755, 0), 0.168, 0.200, 0.22, IVORY, 12)
	w.cyl(Vector3(0, 0.872, 0), 0.112, 0.099, 0.14, IVORY)
	w.cyl(Vector3(0, 0.817, 0), 0.263, 0.118, 0.105, CREAM, 12)
	ribbon(w, frame(Vector3(0, 0.785, -0.263), Vector3.FORWARD), 0.077)
	flower(w, frame(Vector3(0, 0.792, -0.281), Vector3.FORWARD), 0.073)
	ribbon(w, frame(Vector3(-0.124, 0.606, -0.179), Vector3(-0.44, 0.42, -1)), 0.084)
	w.ball(Vector3(-0.136, 0.603, -0.209), Vector3.ONE * 0.032, m(TRIM, GOLD))
	for d in [-1.0, 1.0]:
		flower(w, frame(Vector3(d * 0.317, 0.332, -0.191), Vector3(d * 0.82, 0.64, -0.58)), 0.064, 8)
	return w.mesh()

func arm(d: float) -> ArrayMesh:
	var w := Mk.new()
	var dir := Vector3(d * 0.67, -0.67, -0.53).normalized()
	w.xf = Transform3D(Basis(Quaternion(Vector3.DOWN, dir)), Vector3.ZERO)
	w.ball(Vector3(0, -0.08, 0), Vector3(0.117, 0.149, 0.12), IVORY, 8, 5)
	w.cyl(Vector3(0, -0.194, 0), 0.060, 0.088, 0.106, CREAM)
	w.cyl(Vector3(0, -0.237, 0), 0.075, 0.071, 0.034, BLACK)
	w.cyl(Vector3(0, -0.260, 0), 0.085, 0.075, 0.017, m(TRIM, GOLD))
	w.cyl(Vector3(0, -0.282, 0), 0.112 if d > 0 else 0.086, 0.067, 0.047, IVORY)
	if d < 0:
		# Cupped palm supporting the lower cover.
		w.at(Vector3(-0.228, -0.143, -0.249), Vector3(0.15, 0.0, -0.21))
		w.ball(Vector3.ZERO, Vector3(0.076, 0.062, 0.094), m(FLESH, SKIN))
		w.ball(Vector3(0.064, 0.021, -0.012), Vector3(0.033, 0.036, 0.048), m(FLESH, SKIN), 6, 4)
	else:
		w.ball(Vector3(0, -0.342, 0), Vector3(0.066, 0.082, 0.060), m(FLESH, SKIN))
		w.ball(Vector3(0, -0.338, -0.054), Vector3.ONE * 0.038, m(FLESH, SKIN), 6, 4)
	return w.mesh()

# ------------------------------------------------------------------ head
const FACE := 0.74
const INK := 0.89
const IRIS := 0.92
const LASH := Color("301b29")
# Height, half-width and depth of each ring around the head.
const CHEEKS := [
	Vector3(-0.375, 0.001, 0.001), Vector3(-0.365, 0.125, 0.164),
	Vector3(-0.332, 0.257, 0.268), Vector3(-0.284, 0.345, 0.325), Vector3(-0.226, 0.385, 0.355),
	Vector3(-0.126, 0.415, 0.379), Vector3(0.02, 0.418, 0.39),
	Vector3(0.18, 0.368, 0.346), Vector3(0.29, 0.24, 0.22), Vector3(0.36, 0.001, 0.001)
]

static func cheek(ring: Vector3, a: float) -> Vector3:
	var f := cos(a)
	return Vector3(ring.y * sin(a), ring.x, -ring.z * f * (1.0 + 0.32 * (1.0 - f * f)))

static func on_face(x: float, y: float, off := 0.005) -> Vector3:
	var i := 0
	while i < CHEEKS.size() - 2 and CHEEKS[i + 1].x < y: i += 1
	var ring: Vector3 = CHEEKS[i].lerp(CHEEKS[i + 1], inverse_lerp(CHEEKS[i].x, CHEEKS[i + 1].x, y))
	return cheek(ring, asin(clampf(x / ring.y, -1, 1))) + Vector3.FORWARD * off

func face() -> ArrayMesh:
	var w := Sew.new()
	w.grid(24, CHEEKS.size() - 1, func(s, t): return cheek(CHEEKS[roundi(t * (CHEEKS.size() - 1))], s * TAU), one(FLESH, FACE), Callable(), true)
	for d in [-1.0, 1.0]:
		w.egg(Vector3(d * 0.41, -0.143, 0), Vector3(0.053, 0.080, 0.044), m(FLESH, SKIN), 8, 5)
		w.grid(10, 1, func(s, t):
			return on_face(d * (0.247 + 0.061 * cos(TAU * s) * t), -0.221 + 0.024 * sin(TAU * s) * t),
			one(Color("ffb399"), INK), Callable(), true)
		w.grid(6, 1, func(s, t):
			return on_face(d * (0.086 + 0.179 * s), 0.016 + 0.012 * d + 0.019 * sin(PI * s) - 0.026 * s + 0.014 * t * (1.0 - s)), one(Color("ad4c26"), INK))
	# Lift one corner of her smile a little higher.
	w.grid(12, 2, func(s, t):
		var x: float = 2.0 * s - 1.0
		var y := -0.262 + 0.026 * x * x - 0.007 * x
		return on_face(0.069 * x, y + (t - 0.5) * (0.004 + 0.012 * sin(PI * s)), 0.008), one(Color("7c3036"), INK))
	return w.mesh()

func eye(w: Sew, d: float) -> void:
	# One curved patch per eye. The lids clip the iris and catchlight together.
	var oval := func(s: float, t: float) -> Vector2:
		var arc := pow(maxf(0, sin(s * PI)), 0.60)
		return Vector2(0.071 + 0.226 * s, -0.122 + 0.005 * s + arc * lerpf(-0.075, 0.053 + 0.005 * d, t))
	w.grid(14, 4, func(s, t):
		var p: Vector2 = oval.call(s, t)
		return on_face(d * p.x, p.y, 0.007), one(Color.WHITE, IRIS),
		func(s, t): return (oval.call(s, t) - Vector2(0.171, -0.123)) * Vector2(d / 0.077, 1.0 / 0.073))
	w.grid(14, 1, func(s, t):
		var p: Vector2 = oval.call(s, 1.0)
		return on_face(d * p.x, p.y + (t - 0.25) * (0.010 + 0.030 * sin(PI * s * 0.73)), 0.012), one(LASH, INK))
	w.grid(4, 1, func(s, t):
		return on_face(d * (0.254 + s * 0.073), -0.078 + 0.028 * s + (t - 0.5) * 0.030 * (1.0 - s), 0.014), one(LASH, INK))

func lid(w: Sew, d: float) -> void:
	w.grid(10, 1, func(s, t):
		var y := lerpf(-0.141, -0.135, s) + 0.038 * sin(PI * s)
		return on_face(d * (0.071 + 0.235 * s), y + t * (0.006 + 0.016 * sin(PI * s))), one(LASH, INK))

# A few broad locks. Only the loose ends catch the wind.
func lock(w: Sew, path: Array, width: float, col: Color, sway := 0.0, phase := 0.0) -> void:
	w.tube(path, func(t):
		return width * lerpf(0.55, 1.0, smoothstep(0.0, 0.31, t)) * lerpf(1.0, 0.012, smoothstep(0.65, 1.0, t)),
		0.60, func(s, t): return m(col.lerp(HAIR2, 0.23 * t).darkened(0.18 * absf(cos(TAU * s))), HAIR),
		func(_s, t): return Vector2(sway * t * t, phase), 6, (path.size() - 1) * 2, Vector3(0, 0.3, -1))

func hair() -> ArrayMesh:
	var w := Sew.new()
	# The two innermost locks overlap down the middle, with no separate tail.
	for i in 8:
		var a := lerpf(-1.38, 1.38, i / 7.0)
		var side := sin(a)
		var z := cos(a)
		var flip := -1.0 if i % 2 else 1.0
		var bend := flip * smoothstep(0.2, 0.7, absf(side))
		lock(w, [Vector3(side * 0.23, 0.19, z * 0.27), Vector3(side * 0.365, -0.12, z * 0.37 + 0.05),
			Vector3(side * 0.34, -0.47, z * 0.34 + 0.08), Vector3(side * 0.48 + bend * 0.045, -0.74, z * 0.35 + 0.08),
			Vector3(side * 0.38 + bend * 0.07, -0.94 + 0.05 * bend, z * 0.36 + 0.08), Vector3(side * 0.22, -0.88 + 0.062 * bend, z * 0.26 + 0.06)],
			0.164, HAIR0.lerp(HAIR1, 0.68 + 0.22 * flip), 0.073, a)
	for d in [-1.0, 1.0]:
		lock(w, [Vector3(d * 0.33, 0.08, 0.08), Vector3(d * 0.43, -0.29, 0.07), Vector3(d * 0.49, -0.49, 0.05),
			Vector3(d * 0.605, -0.72, 0.035), Vector3(d * 0.55, -0.91, 0.02), Vector3(d * 0.41, -0.94, 0.02), Vector3(d * 0.36, -0.85, 0.01)],
			0.109, HAIR1, 0.055, d)
		lock(w, [Vector3(d * 0.40, -0.05, 0.08), Vector3(d * 0.49, -0.34, 0.046), Vector3(d * 0.65, -0.55, 0.021),
			Vector3(d * 0.691, -0.74, -0.018), Vector3(d * 0.619, -0.835, -0.015)], 0.034, HAIR1, 0.06, d)
	return w.mesh()

# Overlapping ridges start at the part, wrap the skull, then separate into points.
# These short locks turn with her head, the longer curls underneath stay on her back.
func crown(w: Sew, part: Vector3) -> void:
	for i in range(-5, 6):
		var angle := i * 0.339
		var reach := 0.595 - 0.051 * absf(i) + 0.043 * cos(2.6 * i + 0.6)
		var col := HAIR1.lerp(HAIR0, 0.11 + 0.105 * sin(i * 4.0))
		w.grid(5, 12, func(s, t):
			var x: float = 2.0 * s - 1.0
			var arc := minf(t * 1.5, 1.0) * PI * 0.5
			var tail := maxf(0.0, t * 3.0 - 2.0)
			var taper := 1.0 - pow(tail, 2.4)
			var a := angle * (1.0 - 0.36 * tail * tail) + 0.204 * x * taper + 0.09 * sin(PI * t * 1.5)
			var crest := (1.0 - x * x) * taper
			var radius := 0.465 + 0.046 * crest + 0.041 * sin(tail * 2.6)
			var p := Vector3(sin(a) * radius * sin(arc), (0.462 + 0.026 * crest) * cos(arc) - tail * reach, cos(a) * radius * sin(arc))
			return p + Vector3(part.x, 0, part.z) * (1.0 - sin(arc)),
			func(s, t):
				var shade := 0.24 * pow(absf(s * 2.0 - 1.0), 2.0)
				return m(col.lerp(HAIR2, 0.20 * t).darkened(shade), HAIR))

func fringe() -> ArrayMesh:
	var w := Sew.new()
	w.grid(20, 8, func(s, t):
		var a: float = s * TAU
		var b: float = t * lerpf(2.43, 1.28, smoothstep(-0.3, 0.69, cos(a)))
		return Vector3(0.474 * sin(a) * sin(b), 0.006 + 0.458 * cos(b), -0.45 * cos(a) * sin(b)),
		one(HAIR0, HAIR), Callable(), true)
	var part := Vector3(0.052, 0.434, -0.042)
	crown(w, part)
	for d in [-1.0, 1.0]:
		lock(w, [part, Vector3(d * 0.29, 0.31, -0.136), Vector3(d * 0.432, 0.055, -0.18),
			Vector3(d * 0.43, -0.225, -0.17), Vector3(d * 0.339, -0.406, -0.185)], 0.116, HAIR1)
		lock(w, [part, Vector3(d * 0.23, 0.298, -0.258), Vector3(d * 0.338, 0.096, -0.305),
			Vector3(d * 0.358, -0.102, -0.306), Vector3(d * 0.282, -0.205, -0.304)], 0.096, HAIR1)
		# Behind the ear, or one looks into the hollow under the crown when she turns away.
		lock(w, [Vector3(d * 0.35, 0.12, 0.07), Vector3(d * 0.385, -0.10, 0.075), Vector3(d * 0.35, -0.27, 0.085), Vector3(d * 0.27, -0.39, 0.09)], 0.115, HAIR1)
		lock(w, [Vector3(d * 0.25, 0.10, 0.17), Vector3(d * 0.29, -0.12, 0.19), Vector3(d * 0.25, -0.27, 0.18), Vector3(d * 0.17, -0.37, 0.15)], 0.15, HAIR0.lerp(HAIR1, 0.5))
	lock(w, [part, Vector3(-0.11, 0.349, -0.265), Vector3(-0.185, 0.200, -0.368), Vector3(-0.237, 0.078, -0.375), Vector3(-0.331, -0.007, -0.33)], 0.115, HAIR1)
	lock(w, [part, Vector3(0.158, 0.321, -0.29), Vector3(0.222, 0.130, -0.395), Vector3(0.237, -0.011, -0.358)], 0.101, HAIR1)
	lock(w, [part, Vector3(0.028, 0.361, -0.281), Vector3(0.040, 0.174, -0.421), Vector3(0.025, 0.006, -0.443), Vector3(-0.047, -0.104, -0.409)], 0.134, HAIR1)
	var pin := Mk.new()
	var at := frame(Vector3(-0.395, 0.202, -0.358), Vector3(-0.55, 0.25, -1))
	ribbon(pin, at * Transform3D(Basis(Vector3.BACK, 0.32), Vector3(0.055, -0.101, -0.021)), 0.141)
	flower(pin, at, 0.132, 10)
	w.append_flat(pin)
	return w.mesh()


# ------------------------------------------------------------------ what she brings along
func book() -> ArrayMesh:
	## Open, its spine along y, looking along -z.
	var w := Sew.new()
	for d in [-1.0, 1.0]:
		var page := func(s: float, t: float, z: float) -> Vector3: return Vector3(d * (0.004 + 0.118 * s), (t - 0.5) * 0.170, -0.012 - 0.020 * sin(s * 2.6) * (1.0 - s * 0.35) - z)
		w.grid(6, 2, func(s, t): return Vector3(d * (0.0 + 0.128 * s), (t - 0.5) * 0.186, 0.004 - 0.008 * s), one(LEATHER)); w.grid(6, 2, func(s, t): return Vector3(d * (0.0 + 0.128 * s), (t - 0.5) * 0.186, -0.002 - 0.008 * s), one(LEATHER.lightened(0.08)), Callable(), false, true)
		w.grid(6, 1, func(s, t): return page.call(s, t, 0.006), one(Color("fff6e0")))
		# Page edges visible above the leather cover.
		var edge := func(s: float, t: float, h: float) -> Vector3:
			var p: Vector3 = page.call(s, t, 0.006)
			p.z = lerpf(-0.003 - 0.008 * s, p.z, h)
			return p
		for end in [0.0, 1.0]:
			w.grid(6, 1, func(s, t): return edge.call(s, end, t), one(CREAM))
		w.grid(1, 1, func(s, t): return edge.call(1.0, s, t), one(CREAM))
		for k in 4: w.grid(4, 1, func(s, t): return page.call(0.14 + 0.72 * s * (0.6 if k == 3 else 1.0), 0.80 - k * 0.18 + t * 0.04, 0.009), one(Color("c88a5a"), DECAL))
		emblem(w, frame(Vector3(d * 0.066, 0, 0.0075), Vector3.BACK), 0.045, TRIM, 8); for q in [-1.0, 1.0]: w.egg(Vector3(d * 0.122, q * 0.088, 0.0), Vector3(0.009, 0.009, 0.006), m(TRIM, GOLD), 5, 3)
	w.grid(2, 8, func(s, t): return Vector3((s - 0.5) * 0.012, 0.085 - 0.27 * t, -0.040 + 0.05 * t * t), one(ORANGE), func(_s, t): return Vector2(0.05 * t * t, 1.0))
	return w.mesh()

func page() -> ArrayMesh:
	var w := Sew.new(); w.grid(6, 5, func(s, t): return Vector3((s - 0.5) * 0.15, (t - 0.5) * 0.21, 0.016 * sin(s * 4.0 + t * 2.0)), one(Color("fff8e8")), func(s, t): return Vector2(0.02, s * 3.0 + t))
	for k in 7: w.grid(4, 1, func(s, t): var x: float = 0.14 + 0.72 * s * (0.55 if k == 4 else 1.0); var y: float = 0.86 - k * 0.11 + t * 0.022; return Vector3((x - 0.5) * 0.15, (y - 0.5) * 0.21, 0.016 * sin(x * 4.0 + y * 2.0) + 0.002), one(Color("d8925a"), DECAL)); w.grid(4, 1, func(s, t): var x: float = 0.14 + 0.72 * s; var y: float = 0.86 - k * 0.11 + t * 0.022; return Vector3((x - 0.5) * 0.15, (y - 0.5) * 0.21, 0.016 * sin(x * 4.0 + y * 2.0) - 0.002), one(Color("d8925a"), DECAL))
	return w.mesh()

func halo() -> ArrayMesh:
	## The sun behind her: long and short rays around two rings.
	var w := Sew.new(); var g := one(Color.WHITE, GLOW)
	for q in [[0.60, 0.016], [0.67, 0.006], [1.02, 0.007]]: w.grid(72, 1, func(s, t): var a: float = s * TAU; return Vector3(cos(a), sin(a), 0) * (q[0] + q[1] * (t - 0.5) * 2.0), g, Callable(), true)
	for k in 24:
		var a := k * TAU / 24; var d := Vector3(cos(a), sin(a), 0); var s := Vector3(-sin(a), cos(a), 0); var l := [1.42, 0.90, 1.16, 0.90][k % 4] as float; var b := [0.050, 0.022, 0.036, 0.022][k % 4] as float
		w.fan(PackedVector3Array([d * 0.71, d * 0.80 + s * b, d * l, d * 0.80 - s * b]), d * 0.82, Vector3.FORWARD, m(Color.WHITE, GLOW), m(Color.WHITE, GLOW))
	return w.mesh()

func feather() -> ArrayMesh:
	## One feather of her wings, a long petal of light from the origin along +y.
	var w := Sew.new(); w.grid(6, 12, func(s, t): var x: float = (s - 0.5) * 2.0; return Vector3(x * 0.075 * pow(sin(PI * clampf(t * 0.9 + 0.08, 0.0, 1.0)), 0.8) * (1.0 - 0.45 * t), t, 0.10 * t * t + 0.02 * x * x), func(s, t): return m(Color("fff0c8").lerp(ORANGE, t), GLOW if absf(s - 0.5) < 0.10 or t > 0.9 else CLOTH), func(_s, t): return Vector2(0.10 * t * t, 0.0)); return w.mesh()

func _init() -> void:
	var d := LadyData.new()
	d.parts = {"dress": dress(), "face": face(), "hair": hair(), "fringe": fringe(), "book": book(), "page": page(), "halo": halo(), "feather": feather(),
		"armr": arm(1.0), "arml": arm(-1.0)}
	var e := Sew.new(); for s in [-1.0, 1.0]: eye(e, s)
	d.parts.eyes = e.mesh(); var l := Sew.new(); for s in [-1.0, 1.0]: lid(l, s)
	d.parts.lids = l.mesh(); var sum := 0
	for k in d.parts:
		var mesh: ArrayMesh = d.parts[k]
		var indices := mesh.surface_get_array_index_len(0)
		var t := (indices if indices else mesh.surface_get_array_len(0)) / 3
		sum += t
		print("%8s %6d triangles  %s" % [k, t, mesh.get_aabb()])
	print(sum, " triangles, ", ResourceSaver.save(d, "res://data/lady.res", ResourceSaver.FLAG_COMPRESS)); quit()
