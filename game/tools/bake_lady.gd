extends SceneTree
## Sculpts LADY CLAUDE:  godot --headless --path game -s tools/bake_lady.gd
## In metres, as a person of 1.72 m who looks along -z. Her right hand is at +x. actors/lady.gd puts the pieces together and moves them.
## Colour alpha says what something is made of, see shaders/lady.gdshaderinc. UV.x is how much a place sways, UV.y where in the wave it is.
const GLOW := 0.0; const GOLD := 0.3; const HAIR := 0.5; const SKIN := 0.7; const DECAL := 0.86; const BLUSH := 0.78; const CLOTH := 1.0
const IVORY := Color("fbf3e6"); const CREAM := Color("eadcc6"); const BLACK := Color("2a2226"); const ORANGE := Color("e0622a"); const EMBER := Color("c8461c"); const TRIM := Color("e8b45c"); const FLESH := Color("ffeee2"); const LEATHER := Color("4a2a20")
const HAIR0 := Color("b8401a"); const HAIR1 := Color("ea6a2c"); const HAIR2 := Color("ff9a52")
var rng := RandomNumberGenerator.new()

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
	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

static func m(col: Color, what: float) -> Color: return Color(col.r, col.g, col.b, what)
static func one(col: Color, what := CLOTH) -> Callable: var q := m(col, what); return func(_s, _t): return q
static func frame(p: Vector3, z: Vector3, roll := 0.0) -> Transform3D:
	## Something flat that looks along z.
	var u := Vector3.UP if absf(z.normalized().y) < 0.95 else Vector3.BACK; var b := Basis.looking_at(-z, u); return Transform3D(b * Basis(Vector3.BACK, roll), p)

# ------------------------------------------------------------------ things that turn up again and again
func flower(w: Sew, at: Transform3D, r: float, petals := 16, glow := false) -> void:
	## The sunburst: her sign. Two rows of petals and a golden heart.
	var was := w.xf; w.xf = was * at
	for q in 2:
		for k in petals:
			var a := (k + q * 0.5) * TAU / petals; var d := Vector3(cos(a), sin(a), 0); var s := Vector3(-sin(a), cos(a), 0); var l := r * (1.0 if q == 0 else 0.78); var z := 0.012 * r / 0.05 * (1 + q)
			w.grid(4, 4, func(x, t): var h: float = (x - 0.5) * 2.0; var b := l * 0.17 * sin(PI * minf(t * 0.62 + 0.12, 1.0)); return d * lerpf(r * 0.16, l, t) + s * h * b * (1.0 if t < 1.0 else 0.0) + Vector3(0, 0, z + l * (0.13 * sin(t * PI * 0.8) - 0.06 * h * h)), func(_x, t): return m(EMBER.lerp(ORANGE.lightened(0.16), t) if q == 0 else ORANGE.lerp(HAIR2, t), GLOW if glow else CLOTH))
	w.egg(Vector3(0, 0, r * 0.3), Vector3(r * 0.25, r * 0.25, r * 0.13), m(TRIM, GOLD), 12, 7)
	for k in 10: var a := k * TAU / 10; w.egg(Vector3(cos(a) * r * 0.27, sin(a) * r * 0.27, r * 0.3), Vector3.ONE * r * 0.055, m(TRIM.darkened(0.2), GOLD), 6, 4)
	w.xf = was

func emblem(w: Sew, at: Transform3D, r: float, col: Color, rays := 12) -> void:
	## The same, embroidered.
	var was := w.xf; w.xf = was * at
	for k in rays:
		var a := k * TAU / rays; var l := r * (1.0 if k % 2 == 0 else 0.68); var d := Vector3(cos(a), sin(a), 0); var s := Vector3(-sin(a), cos(a), 0); var q := m(col, DECAL)
		w.fan(PackedVector3Array([d * r * 0.2, d * l * 0.6 + s * r * 0.075, d * l, d * l * 0.6 - s * r * 0.075]), d * l * 0.58, Vector3.BACK, q, q)
	var rim := PackedVector3Array(range(10).map(func(k): return Vector3(cos(k * TAU / 10), sin(k * TAU / 10), 0) * r * 0.13))
	w.fan(rim, Vector3.ZERO, Vector3.BACK, m(TRIM, DECAL), m(col, DECAL)); w.xf = was

func bow(w: Sew, at: Transform3D, r: float, tails := 1.0, col := BLACK) -> void:
	var was := w.xf; w.xf = was * at
	for s in [-1.0, 1.0]:
		w.grid(10, 8, func(x, t): var a: float = x * TAU; var k: float = t; var open := sin(PI * minf(k * 0.8 + 0.06, 1.0)); return Vector3(s * r * k * 1.05, cos(a) * r * 0.5 * open + r * 0.12 * k, sin(a) * r * 0.24 * open + r * 0.1 * sin(k * PI)), func(x, t): return m(col.lightened(0.09 * sin(x * TAU) + 0.05 * t), CLOTH), Callable(), true)
		if tails > 0.0: w.grid(5, 9, func(x, t): return Vector3(s * r * (0.12 + 0.5 * t * tails) + (x - 0.5) * r * (0.36 + 0.3 * t), -r * 1.7 * tails * t - (0.18 * r * (1.0 - absf(x - 0.5) * 2.0) * -t), r * 0.1 * sin(t * 5.0 + s) + r * 0.06), func(_x, t): return m(TRIM if t > 0.93 else col.lightened(0.04), GOLD if t > 0.93 else CLOTH), func(_x, t): return Vector2(t * t * r * 0.35, s))
	w.egg(Vector3(0, 0, r * 0.12), Vector3(r * 0.17, r * 0.2, r * 0.16), m(col.lightened(0.06), CLOTH), 9, 6); w.xf = was

func tassel(w: Sew, p: Vector3, l: float, col := ORANGE) -> void:
	w.egg(p, Vector3.ONE * l * 0.13, m(TRIM, GOLD), 8, 6); w.grid(10, 5, func(s, t): var a: float = s * TAU; return p + Vector3(cos(a), 0, sin(a)) * l * (0.06 + 0.12 * sin(t * 1.9)) * (1.0 + 0.16 * sin(a * 5.0)) + Vector3.DOWN * (l * 0.1 + l * 0.9 * t), func(_s, t): return m(TRIM if t < 0.25 else col.lerp(TRIM, 0.35 * t), GOLD if t < 0.25 else CLOTH), func(_s, t): return Vector2(t * l * 0.25, p.x * 9.0), true)

# ------------------------------------------------------------------ the dress
const FLOOR := 0.06
static func skirt_r(y: float) -> float: var s := clampf((1.04 - y) / 0.92, 0.0, 1.0); return 0.088 + 0.085 * smoothstep(0.0, 0.22, s) + 0.30 * pow(s, 1.12)
static func on_skirt(a: float, y: float, more := 0.0) -> Vector3: var r := skirt_r(y) + more; return Vector3(sin(a) * r, y, -cos(a) * r * 0.94)
static func sway_at(y: float, a: float, k := 1.0) -> Vector2: return Vector2(pow(clampf((1.0 - y) / 0.9, 0.0, 1.0), 1.6) * 0.05 * k, a)
static func out_at(a: float) -> Vector3: return Vector3(sin(a), 0.32, -cos(a)).normalized()

func panel(w: Sew, a0: float, a1: float, top: float, end: Callable, off: Callable, col: Color, lining: Color, folds := 0.0, trim := true) -> void:
	## A piece of the skirt between two angles. end(s) is where it ends, off(s, t) how far it stands off the one below.
	var f := func(s: float, t: float) -> Vector3: var a := lerpf(a0, a1, s); var y := lerpf(top, end.call(s), t); return on_skirt(a, y, off.call(s, t) + (folds * t * (absf(fposmod(s * 9.0, 1.0) - 0.5) * 2.0 - 0.5) if folds > 0.0 else 0.0))
	var sw := func(s: float, t: float) -> Vector2: return sway_at(lerpf(top, end.call(s), t), lerpf(a0, a1, s), 1.35)
	var nu := maxi(int(absf(a1 - a0) * 22.0), 8); w.grid(nu, 22, f, func(s, t): return m(col.darkened(0.10 * (1.0 - t)), CLOTH), sw)
	w.grid(nu, 22, func(s, t): var p: Vector3 = f.call(s, t); return p - out_at(lerpf(a0, a1, s)) * 0.006, func(_s, t): return m(lining.darkened(0.18 * (1.0 - t)), CLOTH), sw, false, true)
	if not trim: return
	for q in [[0.915, 0.945], [0.965, 0.998]]: w.grid(nu, 1, func(s, t): return f.call(s, lerpf(q[0], q[1], t)) + out_at(lerpf(a0, a1, s)) * 0.004, one(TRIM if col == BLACK or col == ORANGE else ORANGE, DECAL), func(s, t): return sw.call(s, lerpf(q[0], q[1], t)))
	for q in [0.0, 1.0]: w.grid(22, 1, func(t, s): var e: float = absf(q - s * 0.035 * (6.0 / nu + 0.6)); return f.call(e, t) + out_at(lerpf(a0, a1, e)) * 0.004, one(TRIM if col == BLACK or col == ORANGE else ORANGE, DECAL), func(t, s): return sw.call(q, t))

func vine(w: Sew, a0: float, a1: float, n: int, y: Callable, off: float, col: Color, tall := 0.12) -> void:
	## Twigs that grow out of the hem.
	for i in n:
		var a := lerpf(a0, a1, (i + 0.5) / n); var h := tall * (0.7 + 0.5 * fposmod(i * 0.618, 1.0)); var y0: float = y.call((i + 0.5) / n)
		var place := func(up: float, side: float) -> Vector3: return on_skirt(a + side / maxf(skirt_r(y0), 0.1), y0 + up, off) + out_at(a) * 0.003
		var bend := 0.012 * (1.0 if i % 2 else -1.0); var q := m(col, DECAL); var nn := out_at(a); var sw := sway_at(y0, a, 1.0 if off < 0.01 else 1.35)
		w.grid(1, 6, func(s, t): return place.call(h * t, bend * sin(t * 5.0) + (s - 0.5) * 0.0045), func(_s, _t): return q, func(_s, _t): return sw)
		for k in 7:
			var t := 0.18 + k * 0.125; var s := 1.0 if k % 2 else -1.0; var l := 0.024 * (1.15 - t * 0.6); var b := bend * sin(t * 5.0); var u := h * t
			w.fan(PackedVector3Array([place.call(u, b), place.call(u + l * 0.75, b + s * l * 0.3), place.call(u + l * 0.95, b + s * l), place.call(u + l * 0.25, b + s * l * 0.75)]), place.call(u + l * 0.5, b + s * l * 0.5), nn, q, q, sw)
		w.fan(PackedVector3Array([place.call(h, bend * -0.95), place.call(h + 0.012, 0.007 + bend * -0.95), place.call(h + 0.026, bend * -0.95), place.call(h + 0.012, -0.007 + bend * -0.95)]), place.call(h + 0.012, bend * -0.95), nn, m(TRIM, DECAL), q, sw)

func dress() -> ArrayMesh:
	var w := Sew.new()
	# the long pleated skirt, and two rows of ruffles under it
	w.grid(176, 26, func(s, t): var a: float = s * TAU; var y := lerpf(1.04, 0.135, t); return on_skirt(a, y, 0.030 * pow(t, 0.8) * (absf(fposmod(s * 44.0, 1.0) - 0.5) * 2.0 - 0.5)), func(s, t): return m(IVORY.lerp(CREAM, 0.6 * (1.0 - absf(fposmod(s * 44.0, 1.0) - 0.5) * 2.0) + 0.2 * (1.0 - t)), CLOTH), func(s, t): return sway_at(lerpf(1.04, 0.135, t), s * TAU), true)
	for q in 2: w.grid(240, 5, func(s, t): var a: float = s * TAU; var y := lerpf(0.165 - q * 0.045, 0.085 - q * 0.05, t); return on_skirt(a, y, -0.004 - q * 0.012 + 0.030 * t + 0.020 * t * sin(a * 46.0 + q * 2.0)) + Vector3(0, 0.006 * sin(a * 46.0 + 1.3) * t, 0), func(s, t): return m(Color("fffaf2").darkened(0.10 * (0.5 - 0.5 * sin(s * TAU * 46.0 + q * 2.0)) + 0.05 * q), CLOTH), func(s, t): return sway_at(0.12, s * TAU), true)
	w.grid(120, 1, func(s, t): return on_skirt(s * TAU, 0.178 + t * 0.008, 0.017), one(ORANGE, DECAL), func(s, _t): return sway_at(0.17, s * TAU), true)
	vine(w, -0.72, 0.72, 13, func(_s): return 0.20, 0.014, ORANGE.lightened(0.12), 0.15); vine(w, 0.72, TAU - 0.72, 26, func(_s): return 0.20, 0.014, ORANGE.lightened(0.12), 0.10)
	# black panels at the sides, then the ivory overskirt with its orange lining, folded back at the front
	for d in [-1.0, 1.0]:
		panel(w, d * 0.50, d * 1.62, 1.0, func(s): return 0.235 - 0.06 * sin(s * PI), func(_s, t): return 0.022 + 0.030 * t, BLACK, EMBER, 0.022)
		emblem(w, frame(on_skirt(d * 0.80, 0.36, 0.062), out_at(d * 0.80)), 0.046, TRIM); emblem(w, frame(on_skirt(d * 1.36, 0.33, 0.066), out_at(d * 1.36)), 0.034, TRIM)
		var end := func(s: float) -> float: return lerpf(0.52, 0.235, smoothstep(0.0, 0.62, s))
		panel(w, d * 0.92, d * PI, 1.02, end, func(s, t): return 0.034 + 0.050 * t + 0.13 * pow(1.0 - minf(s * 3.2, 1.0), 2.0) * smoothstep(0.35, 1.0, t), IVORY, ORANGE, 0.034)
		vine(w, d * 1.75, d * 3.05, 9, func(_s): return 0.29, 0.092, ORANGE.lightened(0.12), 0.12)
	# the orange sash, hanging down on her left
	panel(w, -0.10, -0.46, 0.99, func(s): return 0.50 - 0.24 * s, func(s, t): return 0.050 + 0.032 * t + 0.012 * sin(s * 9.0 + t * 3.0), ORANGE, EMBER, 0.0); panel(w, -0.30, -0.60, 0.99, func(s): return 0.60 - 0.10 * s, func(s, t): return 0.066 + 0.030 * t + 0.010 * sin(s * 8.0), ORANGE.darkened(0.08), EMBER, 0.0)
	tassel(w, on_skirt(-0.13, 0.80, 0.085), 0.11); tassel(w, on_skirt(-0.22, 0.86, 0.09), 0.09)
	for d in [-1.0, 1.0]:      # a bow with her flower on each hip
		var a: float = d * 0.70; var q := frame(on_skirt(a, 0.665, 0.085), out_at(a)); bow(w, q, 0.088, 0.95); flower(w, q * Transform3D(Basis(), Vector3(0, 0.01, 0.026)), 0.050); tassel(w, on_skirt(a, 0.60, 0.115), 0.085)
		w.tube([on_skirt(d * 0.42, 0.985, 0.03), on_skirt(d * 0.55, 0.86, 0.075), on_skirt(d * 0.66, 0.72, 0.095)], func(_t): return 0.0035, 1.0, one(TRIM, GOLD), Callable(), 5, 10)
	bow(w, frame(Vector3(0, 0.985, 0.135), Vector3(0, 0.1, 1)), 0.155, 0.0)      # the big one at the back, with tails almost down to the floor
	for d in [-1.0, 1.0]: panel(w, PI - d * 0.03, PI - d * 0.34, 0.97, func(s): return 0.24 - 0.07 * s, func(s, t): return 0.085 + 0.055 * t + 0.014 * sin(t * 7.0 + d), BLACK, BLACK, 0.0); emblem(w, frame(on_skirt(PI - d * 0.2, 0.33, 0.150), out_at(PI)), 0.036, TRIM)
	# the corset
	var waist := func(y: float) -> float: return 0.088 + 0.034 * pow(absf(y - 1.075) / 0.1, 1.6)
	w.grid(40, 12, func(s, t): var a: float = s * TAU; var y := lerpf(0.985, 1.185 - 0.022 * cos(a), t); var r: float = waist.call(y) * (1.0 + 0.012 * absf(sin(a * 10.0))) + 0.004; return Vector3(sin(a) * r, y, -cos(a) * r * 0.86), func(s, t): return m(TRIM if t < 0.05 or t > 0.95 else BLACK.lightened(0.07 * absf(sin(s * TAU * 10.0))), GOLD if t < 0.05 or t > 0.95 else CLOTH), Callable(), true)
	for k in 3: for d in [-1.0, 1.0]: var y := 1.03 + k * 0.045; w.egg(Vector3(d * 0.026, y, -float(waist.call(y)) * 0.86 - 0.006), Vector3(0.0085, 0.0085, 0.006), m(TRIM, GOLD), 9, 6)
	for d in [-1.0, 1.0]: w.tube([Vector3(d * 0.03, 1.03, -0.09), Vector3(d * 0.07, 0.985, -0.098), Vector3(d * 0.105, 1.02, -0.055)], func(_t): return 0.003, 1.0, one(TRIM, GOLD), Callable(), 5, 12)
	# the blouse with its frills, the high collar, the cape
	var bust := func(a: float, y: float) -> Vector3:
		var k := smoothstep(1.16, 1.25, y) * (1.0 - smoothstep(1.27, 1.39, y)); var top := smoothstep(1.30, 1.415, y); var rx := lerpf(0.108 + 0.022 * k, 0.040, top * top); var rz := lerpf(0.086 + 0.010 * k, 0.040, top * top); var f := maxf(cos(a), 0.0)
		return Vector3(sin(a) * rx, y, -cos(a) * rz - f * k * 0.030 * (0.72 + 0.28 * pow(absf(sin(a * 1.6)), 0.8)) + 0.008 * top)
	w.grid(44, 16, func(s, t): return bust.call(s * TAU, lerpf(1.15, 1.42, t)), func(s, t): return m(IVORY.lerp(CREAM, 0.35 * (0.5 + 0.5 * sin(s * TAU * 22.0)) * (1.0 - t)), CLOTH), Callable(), true)
	w.grid(28, 4, func(s, t): var a: float = s * TAU; var r: float = 0.043 + 0.004 * t; return Vector3(sin(a) * r, lerpf(1.405, 1.462, t), -cos(a) * r + 0.008), func(_s, t): return m(TRIM if t > 0.8 or t < 0.2 else IVORY, GOLD if t > 0.8 or t < 0.2 else CLOTH), Callable(), true)
	w.grid(56, 2, func(s, t): var a: float = s * TAU; var r: float = 0.046 + 0.012 * t + 0.004 * t * sin(a * 18.0); return Vector3(sin(a) * r, 1.460 + 0.012 * t, -cos(a) * r + 0.008), one(Color.WHITE), Callable(), true)
	for d in [-1.0, 1.0]: for k in 2: w.grid(30, 3, func(s, t): var y := lerpf(1.385, 1.205, s); var p: Vector3 = bust.call(d * (0.10 + 0.13 * k), y); return p + Vector3(d * 0.026 * t, 0.004 * sin(s * 34.0), -0.010 * t - 0.007 * t * sin(s * 40.0 + k)), func(s, t): return m(Color("fffaf2").darkened(0.08 * (0.5 - 0.5 * sin(s * 40.0 + k))), CLOTH))
	for q in 2: w.grid(8, 8, func(s, t): var x: float = (s - 0.5) * 2.0; return Vector3(x * (0.014 + 0.036 * t) * (1.0 - 0.2 * q), 1.395 - (0.115 - 0.035 * q) * t + 0.022 * absf(x) * t * (1.0 if q == 0 else -0.4), float(bust.call(0.0, 1.395 - 0.11 * t).z) - 0.022 - 0.008 * q - 0.007 * cos(x * 7.0 + q)), func(s, t): return m(TRIM if t > 0.92 else BLACK.lightened(0.06 * cos((s - 0.5) * 14.0) + 0.05 * q), GOLD if t > 0.92 else CLOTH))      # the black cravat
	flower(w, frame(Vector3(0, 1.402, -0.062), Vector3(0, 0.1, -1)), 0.030, 14)
	var cape := func(s: float, t: float, k: float) -> Vector3:
		var a := lerpf(0.42, TAU - 0.42, s); var x := sin(a); var z := -cos(a); var r: float = lerpf(0.050, 0.205, pow(t, 0.72)); var drop := 0.030 * t + 0.115 * pow(t, 2.4); return Vector3(x * r * (1.0 + 0.10 * absf(x)), 1.412 - drop - 0.03 * t * (1.0 - absf(x)), z * r * lerpf(0.86, 0.66, t) + 0.010) + Vector3(x, 0.2, z) * (0.006 * t * sin(s * 60.0) + k)
	w.grid(80, 10, func(s, t): return cape.call(s, t, 0.0), func(s, t): return m(IVORY.lerp(CREAM, 0.3 * (0.5 - 0.5 * sin(s * 60.0)) * t), CLOTH)); w.grid(80, 1, func(s, t): return cape.call(s, 0.90 + 0.035 * t, 0.003), one(ORANGE, DECAL)); w.grid(80, 1, func(s, t): return cape.call(s, 0.965 + 0.035 * t, 0.003), one(TRIM, GOLD))
	for d in [-1.0, 1.0]: emblem(w, frame(cape.call(0.5 - d * 0.285, 0.72, 0.007), Vector3(d, 0.62, -0.42)), 0.031, ORANGE)
	w.tube([Vector3(0, 1.36, 0.004), Vector3(0, 1.44, 0.004), Vector3(0, 1.50, -0.004)], func(_t): return 0.034, 1.0, one(FLESH.darkened(0.05), SKIN), Callable(), 14, 6, Vector3.BACK)
	# boots
	for d in [-1.0, 1.0]:
		w.tube([Vector3(d * 0.062, 0.42, 0.005), Vector3(d * 0.060, 0.22, 0.008), Vector3(d * 0.058, 0.085, 0.010)], func(t): return lerpf(0.050, 0.034, smoothstep(0.0, 0.8, t)), 1.0, one(IVORY), Callable(), 12, 8, Vector3.BACK)
		w.tube([Vector3(d * 0.058, 0.075, 0.030), Vector3(d * 0.060, 0.050, -0.030), Vector3(d * 0.062, 0.020, -0.095), Vector3(d * 0.062, 0.012, -0.135)], func(t): return lerpf(0.036, 0.022, t) * (1.0 if t < 0.97 else 0.4), 0.72, one(IVORY.darkened(0.03)), Callable(), 12, 12, Vector3.UP)
		w.tube([Vector3(d * 0.058, 0.055, 0.036), Vector3(d * 0.058, 0.0, 0.040)], func(t): return lerpf(0.026, 0.013, t), 1.0, one(CREAM.darkened(0.12)), Callable(), 9, 3, Vector3.BACK)
		for k in 5: w.tube([Vector3(d * 0.060 - 0.016, 0.09 + k * 0.026, -0.026), Vector3(d * 0.060, 0.098 + k * 0.026, -0.036), Vector3(d * 0.060 + 0.016, 0.106 + k * 0.026, -0.026)], func(_t): return 0.0028, 1.0, one(ORANGE), Callable(), 4, 6, Vector3.BACK)
	return w.mesh()

# ------------------------------------------------------------------ arms, from the shoulder at the origin. bent: how far the elbow is closed
func arm(d: float, elbow: Vector3, hand: Vector3, fist: float) -> ArrayMesh:
	var w := Sew.new(); var u := Vector3(0, 0, 1)
	var puff := func(t: float) -> float: return 0.036 + 0.030 * pow(sin(PI * clampf(t * 1.02, 0.0, 1.0)), 0.8)
	w.tube([Vector3(-d * 0.02, 0.015, 0), elbow * 0.45 + Vector3(d * 0.008, 0.0, 0), elbow], puff, 0.95, func(s, t): return m(IVORY.lerp(CREAM, 0.45 * (0.5 + 0.5 * sin(s * TAU * 6.0)) * (0.35 + t * 0.65)), CLOTH), Callable(), 24, 14, u)
	w.tube([elbow * 1.0, elbow.lerp(hand, 0.18), elbow.lerp(hand, 0.55)], func(t): return 0.040 + 0.028 * sin(PI * minf(t * 0.9 + 0.1, 1.0)), 1.0, func(s, t): return m(IVORY.lerp(CREAM, 0.45 * (0.5 + 0.5 * sin(s * TAU * 6.0))), CLOTH), Callable(), 24, 10, u)
	w.tube([elbow.lerp(hand, 0.52), elbow.lerp(hand, 0.72), elbow.lerp(hand, 0.93)], func(t): return lerpf(0.036, 0.025, t), 1.0, one(IVORY), Callable(), 16, 6, u); var along := (hand - elbow).normalized()
	for k in 5: var q := elbow.lerp(hand, 0.56 + k * 0.075); w.grid(16, 1, func(s, t): var a: float = s * TAU; var x := along.cross(u).normalized(); var y := x.cross(along); return q + (x * cos(a) + y * sin(a)) * (lerpf(0.036, 0.026, k / 5.0) + 0.0015) + along * (0.004 * t + 0.010 * sin(a * 2.0 + k * PI)), one(ORANGE if k % 2 else TRIM, DECAL), Callable(), true)
	var x := along.cross(u).normalized(); var y := x.cross(along)
	for q in 2: w.grid(60, 4, func(s, t): var a: float = s * TAU; return elbow.lerp(hand, 0.90 + 0.02 * q) + along * (0.034 * t) + (x * cos(a) + y * sin(a)) * (0.026 + (0.030 - 0.007 * q) * t + 0.006 * t * sin(a * 13.0 + q)), func(s, t): return m(Color("fffaf2").darkened(0.08 * (0.5 - 0.5 * sin(s * TAU * 13.0 + q))), CLOTH), Callable(), true)
	# the hand: a palm, a thumb and four fingers
	var palm := hand + along * 0.030; w.tube([hand - along * 0.02, hand + along * 0.012, palm + along * 0.020], func(t): return lerpf(0.016, 0.024, smoothstep(0.0, 0.7, t)), 0.55, one(FLESH, SKIN), Callable(), 10, 6, u)
	for k in 4:
		var o := x * (k - 1.5) * 0.0118 + palm + along * 0.022; var c := 0.0 if fist < 0.0 and k == (0 if d > 0 else 3) else absf(fist); var l := [0.040, 0.046, 0.043, 0.034][k if d > 0 else 3 - k] as float
		var d1 := along.rotated(x, c * 0.9); var d2 := along.rotated(x, c * 2.1); w.tube([o, o + d1 * l * 0.5, o + d1 * l * 0.5 + d2 * l * 0.55], func(t): return lerpf(0.0068, 0.0046, t) * (1.0 if t < 0.96 else 0.5), 1.0, one(FLESH, SKIN), Callable(), 7, 8, u)
	var th := palm + x * d * -0.020; w.tube([th - along * 0.02, th + along * 0.004 - x * d * 0.012, th + along * 0.026 - x * d * 0.014], func(t): return lerpf(0.0085, 0.005, t), 1.0, one(FLESH, SKIN), Callable(), 7, 8, u)
	return w.mesh()

# ------------------------------------------------------------------ the head, from the middle of the neck at the origin
const EYE := Vector3(0.0385, 0.103, 0.0)
static func skull(a: float, b: float) -> Vector3:
	## a: around, 0 is the front. b: 0 at the top, PI under the chin.
	var y := cos(b); var r := sin(b); var low := clampf(-y, 0.0, 1.0); var f := cos(a); var jaw := 1.0 - 0.50 * pow(low, 2.1) * (0.55 + 0.45 * absf(sin(a)))
	return Vector3(sin(a) * r * 0.093 * jaw, 0.120 + y * (0.112 if y > 0 else 0.107), -f * r * (0.098 if f > 0 else 0.108) * lerpf(1.0, 0.80 if f > 0 else 0.62, pow(low, 1.5)) - 0.012 * low * maxf(f, 0.0))
static func on_face(x: float, y: float, off := 0.0012) -> Vector3:
	## The surface of the face straight in front of this place.
	var lo := -0.2; var p := Vector3.ZERO; var b := acos(clampf((y - 0.120) / (0.112 if y > 0.120 else 0.107), -1.0, 1.0)); var a := 0.0
	for _i in 18: p = skull(a, b); a += clampf((x - p.x) / 0.09, -0.3, 0.3)
	return Vector3(x, y, p.z - off)

func eye(w: Sew, d: float) -> void:
	var c := EYE; var F := Vector3(0, 0, -1)
	var at := func(x: float, y: float, off: float) -> Vector3: return on_face(d * (c.x + x), c.y + y, off)
	var shape := func(r: Vector2, off: float, n: int, mid: Vector2, up := 1.0, down := 1.0) -> PackedVector3Array: return PackedVector3Array(range(n).map(func(k): var a: float = k * TAU / n; return at.call(mid.x + cos(a) * r.x, mid.y + sin(a) * r.y * (up if sin(a) > 0 else down), off)))
	w.fan(shape.call(Vector2(0.0258, 0.0220), 0.0014, 24, Vector2(0.001, 0.0), 0.92, 0.94), at.call(0.001, 0, 0.0014), F, m(Color.WHITE, DECAL), m(Color("f0dfe0"), DECAL))
	var iris := func(r: float, off: float, top: Color, low: Color) -> void: w.grid(18, 6, func(s, t): var a: float = s * TAU; return at.call(cos(a) * r * 0.80 * t - 0.0015, sin(a) * r * 1.10 * t - 0.0005, off), func(s, t): return m(top.lerp(low, clampf(0.5 - sin(s * TAU) * t * 0.62, 0.0, 1.0)), DECAL), Callable(), true)
	iris.call(0.0212, 0.0019, Color("5a1c10"), Color("8a3414")); iris.call(0.0192, 0.0023, Color("8a2e12"), Color("ffb24a")); iris.call(0.0088, 0.0027, Color("2e0c0a"), Color("6a2210"))
	w.fan(shape.call(Vector2(0.0085, 0.0040), 0.0030, 12, Vector2(-0.001, -0.0115)), at.call(-0.001, -0.0115, 0.0030), F, m(Color("ffe6a0"), DECAL), m(Color("ffc060"), DECAL))
	w.fan(shape.call(Vector2(0.0046, 0.0060), 0.0034, 12, Vector2(-0.0066 * d, 0.0085)), at.call(-0.0066 * d, 0.0085, 0.0034), F, m(Color.WHITE, DECAL), m(Color.WHITE, DECAL)); w.fan(shape.call(Vector2(0.0022, 0.0026), 0.0034, 8, Vector2(0.0066 * d, -0.0070)), at.call(0.0066 * d, -0.0070, 0.0034), F, m(Color.WHITE, DECAL), m(Color.WHITE, DECAL))
	w.grid(18, 3, func(s, t): var x := lerpf(-0.0290, 0.0300, s); var arc: float = 0.0158 * sqrt(maxf(1.0 - pow((x - 0.001) / 0.0300, 2.0), 0.0)) + 0.0022 * s; return at.call(x, lerpf(arc, 0.0290, t), 0.0032 * (1.0 - t * 0.7)), one(FLESH.darkened(0.02), BLUSH))      # the lid, which keeps her from staring
	w.grid(18, 1, func(s, t): var x := lerpf(-0.0225, 0.0245, s); return at.call(x, 0.0158 * sqrt(maxf(1.0 - pow((x - 0.001) / 0.0300, 2.0), 0.0)) + 0.0022 * s - 0.0052 * t, 0.00315), one(Color("8a5a62"), DECAL))      # and its shadow on the eye
	# lashes: a bold arc above that sweeps outward, a fine one below
	var lash := func(x: float) -> float: return 0.0162 * sqrt(maxf(1.0 - pow((x - 0.001) / 0.0300, 2.0), 0.0)) + 0.0022 * (x + 0.029) / 0.059
	w.grid(24, 2, func(s, t): var x := lerpf(-0.0262, 0.0320, s); var k := 0.0022 + 0.0046 * sin(PI * clampf(s * 0.80 + 0.12, 0.0, 1.0)); return at.call(x, float(lash.call(x)) + (t - 0.30) * k + 0.0040 * pow(s, 9.0), 0.0040), one(Color("34100f"), DECAL))
	for k in 3: var x := 0.0195 + k * 0.0050; var y: float = lash.call(x); w.fan(PackedVector3Array([at.call(x - 0.0035, y + 0.001, 0.0041), at.call(x + 0.0075, y + 0.0088 - k * 0.0024, 0.0041), at.call(x + 0.0025, y - 0.0015, 0.0041)]), at.call(x + 0.0015, y + 0.002, 0.0041), F, m(Color("34100f"), DECAL), m(Color("34100f"), DECAL))
	w.grid(12, 1, func(s, t): var a := lerpf(-0.45, -PI * 0.62, s); return at.call(cos(a) * 0.0222 + 0.001, sin(a) * 0.0222 + (t - 0.5) * 0.0013, 0.0036), one(Color("8a3a28"), DECAL))

func lid(w: Sew, d: float) -> void:      # the same eye, shut
	w.grid(18, 2, func(s, t): var x := lerpf(-0.0235, 0.0265, s); return on_face(d * (EYE.x + x), EYE.y - 0.006 - 0.0075 * (1.0 - pow(x / 0.025, 2.0)) + (t - 0.5) * 0.0042, 0.0030), one(Color("3a1210"), DECAL))
	for k in 3: var x := 0.010 + k * 0.007; var y := EYE.y - 0.006 - 0.0075 * (1.0 - pow(x / 0.025, 2.0)); w.fan(PackedVector3Array([on_face(d * (EYE.x + x - 0.002), y, 0.0031), on_face(d * (EYE.x + x + 0.006), y - 0.0075, 0.0031), on_face(d * (EYE.x + x + 0.002), y, 0.0031)]), on_face(d * (EYE.x + x + 0.002), y - 0.002, 0.0031), Vector3(0, 0, -1), m(Color("3a1210"), DECAL), m(Color("3a1210"), DECAL))

func face() -> ArrayMesh:
	var w := Sew.new()
	w.grid(48, 34, func(s, t): return skull(s * TAU, t * PI), func(s, t): return m(FLESH, SKIN), Callable(), true)
	for d in [-1.0, 1.0]:
		w.grid(10, 1, func(s, t): var x := lerpf(0.018, 0.060, s); return on_face(d * x, 0.1430 + 0.0050 * sin(s * 2.4) + (t - 0.5) * 0.0036 * (1.0 - 0.7 * s), 0.0022), one(HAIR0.darkened(0.12), DECAL))
		w.grid(10, 1, func(s, t): var a := lerpf(PI * 0.84, 0.14, s); return on_face(d * (EYE.x + cos(a) * 0.0262), EYE.y + 0.0060 + sin(a) * 0.0195 + (t - 0.5) * 0.0012, 0.0022), one(Color("d89a86"), DECAL))
		var rim := PackedVector3Array(range(16).map(func(k): return on_face(d * 0.050 + cos(k * TAU / 16) * 0.0165, 0.0690 + sin(k * TAU / 16) * 0.0085, 0.0038))); w.fan(rim, on_face(d * 0.050, 0.0690, 0.0038), Vector3(0, 0, -1), m(Color("ffbba8"), BLUSH), m(FLESH, BLUSH))
		w.egg(Vector3(d * 0.091, 0.098, 0.006), Vector3(0.010, 0.022, 0.015), m(FLESH.darkened(0.03), SKIN), 10, 8); w.tube([Vector3(d * 0.094, 0.078, -0.004), Vector3(d * 0.095, 0.060, -0.004)], func(_t): return 0.0016, 1.0, one(TRIM, GOLD), Callable(), 5, 3, Vector3.BACK); w.egg(Vector3(d * 0.095, 0.053, -0.004), Vector3(0.0055, 0.0085, 0.0055), m(ORANGE, GOLD), 8, 6)
	w.fan(PackedVector3Array([on_face(-0.0022, 0.0760, 0.0022), on_face(0.0026, 0.0790, 0.0022), on_face(0.0010, 0.0725, 0.0022)]), on_face(0.0005, 0.0755, 0.0022), Vector3(0, 0, -1), m(Color("e8a892"), DECAL), m(Color("e8a892"), DECAL))
	w.grid(16, 2, func(s, t): var x := lerpf(-0.0165, 0.0165, s); var k := x / 0.0165; return on_face(x, 0.0480 + 0.0046 * k * k + 0.0008 * k + (t - 0.5) * 0.0026 * (1.15 - k * k), 0.0020), one(Color("a83c30"), DECAL)); w.grid(8, 1, func(s, t): var x := lerpf(-0.006, 0.006, s); return on_face(x, 0.0395 + (t - 0.5) * 0.0018, 0.0016), one(Color("f2b8a4"), DECAL))
	return w.mesh()

func lock(w: Sew, path: Array, wide: float, sway: float, seed := 0.0, thick := 0.42, tip := 0.14, root := 0.55) -> void:
	## One lock of hair. It darkens at the root and in the folds, and catches the light towards the tip.
	var k := 0.5 + 0.5 * sin(seed * 12.9); var tone := 1.0 + 0.10 * sin(seed * 7.7); w.tube(path, func(t): return wide * lerpf(root, 1.0, smoothstep(0.0, 0.25, t)) * lerpf(1.0, tip, pow(smoothstep(0.55, 1.0, t), 1.6)), thick, func(s, t): var up := 0.5 + 0.5 * sin(s * TAU); return m(HAIR0.lerp(HAIR1, clampf(0.30 + 0.45 * up + 0.35 * t, 0.0, 1.0)).lerp(HAIR2, clampf((t - 0.45) * 0.75 + 0.30 * k * up, 0.0, 1.0)) * tone, HAIR), func(_s, t): return Vector2(sway * pow(t, 1.7), seed), 7, path.size() * 3)

func hair() -> ArrayMesh:
	## Combed back over the skull, then a very long curtain that ends in waves.
	var w := Sew.new(); rng.seed = 11
	w.grid(56, 18, func(s, t): var a: float = s * TAU; var front := maxf(cos(a), 0.0); var b: float = t * lerpf(2.15, 0.98, pow(front, 0.55)); var p := skull(a, b); var c := Vector3(0, 0.12, 0.004); return c + (p - c) * (1.115 + 0.018 * absf(sin(a * 14.0)) * t), func(s, t): return m(HAIR0.lerp(HAIR1, 0.45 + 0.4 * absf(sin(s * TAU * 14.0)) - 0.2 * t), HAIR), Callable(), true)
	for layer in 3:      # from the inside out
		var n := [17, 27, 33][layer] as int
		for i in n:
			var s := (i + 0.5) / n * 2.0 - 1.0; var a: float = PI + s * [1.50, 1.62, 1.30][layer]; var x := sin(a); var z := -cos(a); var j := rng.randf_range(-1, 1); var side := absf(x)
			var long: float = [0.66, 0.92, 1.02][layer] - 0.10 * side + 0.07 * j; var wide := [0.95, 1.25, 1.12][layer] as float; var ph := i * 1.7 + layer * 2.1
			var path := [Vector3(x * 0.050, 0.236 - 0.010 * layer * 0.0, z * 0.050 + 0.004), Vector3(x * 0.104, 0.178, z * 0.116), Vector3(x * 0.116, 0.080, z * 0.128 + 0.002)]
			for k in 7: var t := (k + 1) / 7.0; var o := pow(t, 1.35); var wave := (0.020 + 0.036 * t) * minf(t * 2.0, 1.0) * sin(t * 10.5 + ph * 0.6) + 0.10 * pow(t, 4.0) * sin(ph * 2.3); path.append(Vector3(x * (0.118 + 0.24 * wide * o) + wave * z * 1.1, 0.080 - long * t + 0.075 * pow(t, 5.0) * (0.6 + 0.4 * j), z * (0.128 + 0.11 * wide * o) + 0.03 * o + wave * absf(x)))
			lock(w, path, [0.036, 0.027, 0.0185][layer] * rng.randf_range(0.85, 1.15), 0.16 + 0.05 * layer, ph)
	for d in [-1.0, 1.0]:      # what falls in front of the shoulders on each side, and the loose waves that lift off
		for k in 5:
			var o := k * 0.0115; var ph: float = d * 2.0 + k * 1.3; var c := 0.020 * sin(ph * 1.9); var q := 0.05 * k * (1.0 if k % 2 else -0.6)
			lock(w, [Vector3(d * 0.040, 0.232, -0.030), Vector3(d * (0.092 + o * 0.35), 0.176, -0.060 + o), Vector3(d * (0.104 + o * 0.4), 0.090, -0.066 + o), Vector3(d * (0.106 + o), -0.02, -0.084 + o * 0.6), Vector3(d * (0.128 + o * 1.2 + c), -0.15, -0.128 + o * 0.5), Vector3(d * (0.108 + o * 1.7 - c), -0.29, -0.150 + o * 0.5), Vector3(d * (0.146 + o * 2.2 + c), -0.42 - q * 0.3, -0.160), Vector3(d * (0.112 + o * 2.6 - c * 2.0), -0.54 - q * 0.6, -0.178), Vector3(d * (0.160 + o * 3.4), -0.63 - q, -0.170)], [0.0165, 0.0125, 0.0140, 0.0095, 0.0085][k], 0.10, ph, 0.55)
		for k in 7: for q in 3:
			var ph: float = k * 2.4 + d + q * 0.35; var y := 0.0 - k * 0.095 - q * 0.022; var o := 0.19 + 0.026 * k + q * 0.012; var up := 0.05 * sin(k * 1.9 + d)
			lock(w, [Vector3(d * 0.100, 0.13, 0.03 + q * 0.012), Vector3(d * 0.128, y + 0.03, 0.055), Vector3(d * (o + 0.005), y - 0.13, 0.075 + 0.01 * k), Vector3(d * (o + 0.085), y - 0.245, 0.055 + 0.02 * sin(ph)), Vector3(d * (o + 0.165), y - 0.265 + up * 0.5, 0.04 + 0.03 * sin(ph)), Vector3(d * (o + 0.235 - q * 0.02), y - 0.325 + up, 0.05), Vector3(d * (o + 0.305 - q * 0.04), y - 0.300 + up * 1.6 + q * 0.012, 0.045)], [0.0200, 0.0150, 0.0110][q], 0.20, ph, 0.5)
	return w.mesh()

func fringe() -> ArrayMesh:
	## What falls into the face, and the flower with its ribbon over her left ear.
	var w := Sew.new()
	for q in [[-0.074, 0.112, 0.016, 0.0], [-0.052, 0.138, 0.0165, 1.0], [-0.031, 0.142, 0.0155, 2.0], [-0.0125, 0.131, 0.0130, 3.0], [0.006, 0.146, 0.0120, 4.0], [0.0235, 0.138, 0.0150, 5.0], [0.043, 0.144, 0.0165, 6.0], [0.064, 0.132, 0.0165, 7.0], [0.080, 0.108, 0.0150, 8.0]]:
		var x: float = q[0]; var y: float = q[1]; var mid := x * 0.72; lock(w, [Vector3(mid * 0.40 + 0.004, 0.243, -0.022), Vector3(mid * 0.85, 0.222, -0.079), Vector3(x * 0.98, 0.186, -0.108 + absf(x) * 0.42), Vector3(x * 1.06, lerpf(0.186, y, 0.6), -0.115 + absf(x) * 0.48), Vector3(x * 1.05 + 0.006 * signf(x), y - 0.006, on_face(clampf(x, -0.075, 0.075), y).z - 0.010)], q[2], 0.012, q[3], 0.34, 0.05, 0.75)
	for d in [-1.0, 1.0]: lock(w, [Vector3(d * 0.036, 0.238, -0.036), Vector3(d * 0.082, 0.190, -0.078), Vector3(d * 0.097, 0.125, -0.074), Vector3(d * 0.093, 0.062, -0.076), Vector3(d * 0.078, 0.012, -0.084)], 0.0135, 0.03, 9.0 + d, 0.45)
	lock(w, [Vector3(0.0, 0.236, 0.0), Vector3(0.012, 0.268, -0.012), Vector3(0.036, 0.282, -0.010), Vector3(0.054, 0.272, 0.004)], 0.0052, 0.02, 4.4, 0.7)      # one that never stays down
	var o := Vector3(-0.84, 0.42, -0.42).normalized(); var at := frame(Vector3(-0.090, 0.190, -0.042), o, 0.2)
	bow(w, at * Transform3D(Basis(Vector3.BACK, 1.05), Vector3(0.022, -0.020, -0.014)), 0.074, 0.0); flower(w, at * Transform3D(Basis(), Vector3(0, 0.006, 0.012)), 0.056, 18)
	for q in [[-0.026, 0.20, BLACK], [0.000, 0.23, IVORY], [0.026, 0.18, BLACK]]: w.grid(4, 12, func(s, t): return Vector3(-0.122 - 0.036 * t + 0.010 * sin(t * 6.0 + q[1] * 40.0), 0.160 - q[1] * t, -0.040 + q[0] * (0.7 + t * 0.6) + (s - 0.5) * 0.036), func(_s, t): return m(TRIM if t > 0.92 else q[2], GOLD if t > 0.92 else CLOTH), func(_s, t): return Vector2(0.05 * t * t, q[0] * 40.0))
	tassel(w, Vector3(-0.136, 0.000, -0.034), 0.045, IVORY); tassel(w, Vector3(-0.138, -0.028, -0.012), 0.045, IVORY)
	return w.mesh()

# ------------------------------------------------------------------ what she brings along
func book() -> ArrayMesh:
	## Open, its spine along y, looking along -z.
	var w := Sew.new()
	for d in [-1.0, 1.0]:
		var page := func(s: float, t: float, z: float) -> Vector3: return Vector3(d * (0.004 + 0.118 * s), (t - 0.5) * 0.170, -0.012 - 0.020 * sin(s * 2.6) * (1.0 - s * 0.35) - z)
		w.grid(6, 2, func(s, t): return Vector3(d * (0.0 + 0.128 * s), (t - 0.5) * 0.186, 0.004 - 0.008 * s), one(LEATHER)); w.grid(6, 2, func(s, t): return Vector3(d * (0.0 + 0.128 * s), (t - 0.5) * 0.186, -0.002 - 0.008 * s), one(LEATHER.lightened(0.08)), Callable(), false, true)
		for k in 3: w.grid(10, 2, func(s, t): return page.call(s, t, k * 0.003), one(Color("fff6e0").darkened(0.05 * (2 - k))))
		for k in 9: w.grid(5, 1, func(s, t): return page.call(0.14 + 0.72 * s * (0.6 if k in [3, 8] else 1.0), 0.88 - k * 0.088 + t * 0.018, 0.0085), one(Color("c88a5a"), DECAL))
		emblem(w, frame(Vector3(d * 0.066, 0, 0.0075), Vector3.BACK), 0.045, TRIM); for q in [-1.0, 1.0]: w.egg(Vector3(d * 0.122, q * 0.088, 0.0), Vector3(0.009, 0.009, 0.006), m(TRIM, GOLD), 8, 5)
	w.grid(2, 8, func(s, t): return Vector3((s - 0.5) * 0.012, 0.085 - 0.27 * t, -0.040 + 0.05 * t * t), one(ORANGE), func(_s, t): return Vector2(0.05 * t * t, 1.0))
	return w.mesh()

func page() -> ArrayMesh:
	var w := Sew.new(); w.grid(6, 5, func(s, t): return Vector3((s - 0.5) * 0.15, (t - 0.5) * 0.21, 0.016 * sin(s * 4.0 + t * 2.0)), one(Color("fff8e8")), func(s, t): return Vector2(0.02, s * 3.0 + t))
	for k in 7: w.grid(4, 1, func(s, t): var x: float = 0.14 + 0.72 * s * (0.55 if k == 4 else 1.0); var y: float = 0.86 - k * 0.11 + t * 0.022; return Vector3((x - 0.5) * 0.15, (y - 0.5) * 0.21, 0.016 * sin(x * 4.0 + y * 2.0) + 0.002), one(Color("d8925a"), DECAL)); w.grid(4, 1, func(s, t): var x: float = 0.14 + 0.72 * s; var y: float = 0.86 - k * 0.11 + t * 0.022; return Vector3((x - 0.5) * 0.15, (y - 0.5) * 0.21, 0.016 * sin(x * 4.0 + y * 2.0) - 0.002), one(Color("d8925a"), DECAL))
	return w.mesh()

func single() -> ArrayMesh: var w := Sew.new(); flower(w, Transform3D(), 0.05, 10); return w.mesh()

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
	d.parts = {"dress": dress(), "face": face(), "hair": hair(), "fringe": fringe(), "book": book(), "page": page(), "halo": halo(), "feather": feather(), "flower": single(),
		"armr": arm(1.0, Vector3(0.070, -0.205, -0.030), Vector3(0.150, 0.030, -0.165), -1.25), "arml": arm(-1.0, Vector3(-0.065, -0.215, -0.020), Vector3(0.010, -0.150, -0.215), 0.42)}
	var e := Sew.new(); for s in [-1.0, 1.0]: eye(e, s)
	d.parts.eyes = e.mesh(); var l := Sew.new(); for s in [-1.0, 1.0]: lid(l, s)
	d.parts.lids = l.mesh(); var sum := 0
	for k in d.parts: var t: int = d.parts[k].surface_get_array_index_len(0) / 3; sum += t; print("%8s %6d triangles  %s" % [k, t, d.parts[k].get_aabb()])
	print(sum, " triangles, ", ResourceSaver.save(d, "res://data/lady.res", ResourceSaver.FLAG_COMPRESS)); quit()
