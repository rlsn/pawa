extends Guise
## ODETTE, THE HEADHUNTER. A magpie in a perfect suit: she collects people who shine. A hat as wide as a doorway, a coat with two tails like a bird's, a target on
## the back of it that only meets in the middle when she stands still, and a crow folded out of somebody's CV. On her hip her own annual review. It is a C.

const HAIR := Color("2a2246"); const SHINE := Color("3b3062"); const VIO := Color("7c5ae0"); const COAT := Color("483a68"); const FOLD := Color("5a4a80"); const NIGHT := Color("211b34"); const BOOT := Color("382c58"); const PLUM := Color("4b3f72"); const LILAC := Color("cbbcf2"); const PAPER := Color("efe7fa"); const SILVER := Color("b9bfdc")
const HAT := Vector3(-0.06, 0, -0.2)      # how she wears it

func wear() -> void:
	glow = Color("7040ff"); skin = Color("fbe0d8"); open = 0.92; high = 2.62; _face(); _hair(); _hat(); _veil(); _suit(); _tails(); _crow(); _things()

static func _edge(k: Mk, l: Array, c: Color, out: Vector3, w := 0.016) -> void:
	## A clean line of piping along the points of l.
	for i in l.size() - 1: lock(k, [l[i], l[i + 1]], [w], 0.014, c, out)

func _face() -> void:
	skull(); gaze({"tall": 0.14, "tilt": 0.13, "y": 0.2, "up": 0.12, "lash": Color("1f1830"), "light": [Color("2a1858"), Color("4a2c98"), Color("6f48d0"), Color("9a78f0")]})
	var h: Mk = m.head; for s in [-1.0, 1.0]: for q in [[0.068, 0.042, 0.28], [0.105, 0.042, 0.0], [0.14, 0.04, -0.42]]: h.at(Vector3(s * q[0], 0.306 + (0.0 if q[0] < 0.1 else 0.006 if q[0] < 0.12 else -0.002), -0.201), Vector3(0, 0, s * q[2])); h.box(Vector3.ZERO, Vector3(q[1], 0.01, 0.014), HAIR)      # raised a little: how very interesting
	for s in [-1.0, 1.0]: h.at(Vector3(s * 0.164, 0.254, -0.2), Vector3(0, 0, s * 0.5)); h.box(Vector3.ZERO, Vector3(0.05, 0.016, 0.014), VIO)
	h.at(); h.box(Vector3(0.125, 0.112, -0.206), Vector3(0.018, 0.018, 0.012), Color("3a2440")); blush(Color("e88ab8")); mouth("smile", Color("9a3a68"))

func _hair() -> void:
	# cut with a ruler: over the eyes, at the cheeks and above the waist. At the ends it is violet, for whoever gets that far
	var h: Mk = m.head; h.box(Vector3(0, 0.378, 0.02), Vector3(0.455, 0.066, 0.45), HAIR); h.at(Vector3(0, 0.455, 0.02), HAT); h.box(Vector3(0, -0.06, 0.02), Vector3(0.445, 0.13, 0.41), HAIR); h.at(); nape(HAIR, -0.01); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.22, 0.22, 0.0425), Vector3(0.05, 0.36, 0.385), HAIR)
	for i in 6: var x := -0.172 + i * 0.069; lock(h, [Vector3(x, 0.415, -0.17), Vector3(x, 0.395, -0.232), Vector3(x, 0.34 + 0.006 * (i % 2), -0.228)], [0.074, 0.074, 0.066], 0.045, HAIR if i % 2 else SHINE, Vector3(0, 0.1, -1))
	for s in [-1.0, 1.0]:
		lock(h, [Vector3(s * 0.222, 0.4, -0.15), Vector3(s * 0.24, 0.3, -0.175), Vector3(s * 0.238, 0.14, -0.18), Vector3(s * 0.232, 0.03, -0.175)], [0.12, 0.13, 0.13, 0.125], 0.07, SHINE, Vector3(s, 0, -0.5))
		lock(h, [Vector3(s * 0.215, 0.3, -0.13), Vector3(s * 0.222, 0.1, -0.14), Vector3(s * 0.222, -0.005, -0.137)], [0.12, 0.13, 0.13], 0.06, VIO, Vector3(s, 0, -0.4))
	for i in 3:
		var k := Mk.new(); var g := (i - 1.0)
		for j in 3:
			var u := (j - 1) * 0.053; var n := i * 3 + j; var low := -0.75 - 0.022 * absf(sin(n * 2.3)); var fa := 0.06 * (((n * 5) % 4) / 3.0); var c: Color = [HAIR, SHINE, HAIR.lightened(0.04)][n % 3]; var z := 0.012 * (n % 2); var out := Vector3(g * 0.35, 0, 1)
			var x := func(y: float) -> float: return u * (1.0 - y * 0.35) + g * 0.05 * smoothstep(0.1, 0.7, -y)
			lock(k, [Vector3(u * 0.9, 0.1, z - 0.01), Vector3(x.call(-0.2), -0.2, 0.03 + z), Vector3(x.call(-0.47 - fa), -0.47 - fa, 0.028 + z)], [0.062, 0.066, 0.072], 0.05, c, out); var way := []; for e in 7: var y := lerpf(-0.46 - fa, low, e / 6.0); way.append(Vector3(x.call(y), y, 0.028 + z - 0.01 * e / 6.0))
			lock(k, way, [0.072, 0.073, 0.074, 0.075, 0.074, 0.072, 0.066], 0.05, c, out, VIO)
		lock(k, [Vector3(g * 0.02, -0.1, -0.024), Vector3(g * 0.05, -0.5, -0.018), Vector3(g * 0.07, -0.81, -0.01)], [0.15, 0.185, 0.19], 0.03, VIO.darkened(0.3), Vector3(g * 0.35, 0, 1))
		hang("hair%d" % i, k, Vector3(g * 0.152, 0.28, 0.225 - absf(g) * 0.022), "head", {"lift": 0.62, "free": 0.025, "side": 0.9, "soft": 0.8})
	# what holds a good application together holds a lock of hair as well
	var clip := [Vector2(0.01, -0.03), Vector2(0.01, 0.035), Vector2(-0.018, 0.035), Vector2(-0.018, -0.055), Vector2(0.03, -0.055), Vector2(0.03, 0.06), Vector2(-0.036, 0.06), Vector2(-0.036, -0.03)]
	for i in 7: var a: Vector2 = clip[i]; var b: Vector2 = clip[i + 1]; h.at(Vector3(0.274, 0.1, -0.216), Vector3(0, -0.95, 0.12)); var o := (a + b) * 0.5; h.box(Vector3(o.x, o.y, 0), Vector3(absf(a.x - b.x) + 0.009, absf(a.y - b.y) + 0.009, 0.012), SILVER)
	h.at()

static func _brim(a: float, u: float) -> Vector3: return Vector3(cos(a) * lerpf(0.235, 0.61, u), (0.05 * cos(2.0 * a + 0.9) - 0.01) * u * u, sin(a) * lerpf(0.235, 0.53, u))
func _hat() -> void:
	var k := Mk.new(); var n := 24
	for i in n:
		var a := i * TAU / n; var b := (i + 1) * TAU / n; var lift := Vector3.UP * 0.02
		for j in 3:
			var p := _brim(a, j / 3.0); var q := _brim(b, j / 3.0); var r := _brim(b, (j + 1) / 3.0); var t := _brim(a, (j + 1) / 3.0)
			four(k, p + lift, q + lift, r + lift, t + lift, BOOT if j < 2 else BOOT.lightened(0.07), Vector3.UP); four(k, p, q, r, t, VIO.darkened(0.3) if j < 2 else VIO.darkened(0.1), Vector3.DOWN)
		var e := _brim(a, 1.0); var f := _brim(b, 1.0); var o := Vector3(cos(a), 0, sin(a)); four(k, e, f, f + lift, e + lift, LILAC, o)
	k.cyl(Vector3(0, 0.1, 0), 0.245, 0.225, 0.2, BOOT, 12); k.cyl(Vector3(0, 0.22, 0), 0.225, 0.19, 0.05, BOOT.lightened(0.07), 12); k.cyl(Vector3(0, 0.06, 0), 0.256, 0.252, 0.085, VIO, 12)
	k.at(Vector3(-0.1, 0.115, -0.25), Vector3(0.12, 0.38, 0.16)); k.box(Vector3.ZERO, Vector3(0.17, 0.11, 0.012), PAPER); k.box(Vector3(0.0, 0.02, -0.008), Vector3(0.1, 0.016, 0.01), VIO); k.box(Vector3(0.0, -0.012, -0.008), Vector3(0.12, 0.01, 0.01), PLUM); k.at()
	bow(k, Vector3(0.05, 0.07, 0.265), 0.3, VIO)
	# the longest feather of a tail, from somebody who was very good at what they did
	var way := [Vector3(-0.235, 0.07, -0.06), Vector3(-0.3, 0.2, 0.06), Vector3(-0.36, 0.32, 0.24), Vector3(-0.4, 0.37, 0.43), Vector3(-0.43, 0.34, 0.62)]
	lock(k, way, [0.03, 0.09, 0.12, 0.11, 0.0], 0.016, NIGHT, Vector3(-1, 0.5, 0.1), VIO); lock(k, [way[0], way[1] + Vector3(-0.008, 0.006, 0), way[2] + Vector3(-0.01, 0.006, 0)], [0.02, 0.055, 0.0], 0.014, PAPER, Vector3(-1, 0.5, 0.1))
	add("hat", k, Vector3(0, 0.455, 0.02), "head", HAT)

func _veil() -> void:
	# for condolences. It hangs from the brim over one eye, and the other one keeps looking at you
	var h: Mk = m.head; var t := Transform3D(Basis.from_euler(HAT), Vector3(0, 0.455, 0.02)); var n := 6; var l := []
	for j in 4:
		var row := []
		for i in n:
			var u: float = (i + 0.5 * (j % 2)) / (n - 0.5); var a := lerpf(0.1, 1.2, u); var top: Vector3 = t * _brim(a - PI * 0.5, 0.16); var hem := 0.125 + 0.07 * pow(absf(u - 0.62) * 1.6, 2.0); var v := j / 3.0
			row.append(Vector3(sin(a) * lerpf(0.29, 0.318, v), lerpf(top.y, hem, v), -cos(a) * lerpf(0.265, 0.285, v)))
		l.append(row)
	for j in 3:
		for i in n:
			for d in [0, 1]:
				var e: int = i + d - (1 if j % 2 == 0 else 0); if e >= 0 and e < n: rod(h, l[j][i], l[j + 1][e], 0.0028, Color("7a66ae"), 3)
	for j in [1, 2, 3]: for p in l[j]: h.box(p, Vector3.ONE * (0.01 if j < 3 else 0.014), LILAC if j < 3 else VIO)

func _suit() -> void:
	var b: Mk = m.body; var f0 := Vector3.FORWARD
	b.box(Vector3(0, 0.44, 0), Vector3(0.47, 0.36, 0.33), COAT, 1.05); b.box(Vector3(0, 0.19, 0), Vector3(0.44, 0.2, 0.31), COAT, 1.05); b.box(Vector3(0, 0.0, 0), Vector3(0.5, 0.2, 0.32), COAT, 0.9); b.box(Vector3(0, -0.05, 0), Vector3(0.46, 0.12, 0.3), NIGHT)
	b.box(Vector3(0, 0.27, -0.165), Vector3(0.23, 0.52, 0.03), VIO.darkened(0.12), 1.25)
	for s in [-1.0, 1.0]:
		slab(b, PackedVector2Array([Vector2(-0.06, 0.08), Vector2(0.07, 0.08), Vector2(0.05, -0.02), Vector2(-s * 0.02, -0.1)]), Vector3(s * 0.065, 0.02, -0.17), Vector3.ZERO, 0.03, VIO.darkened(0.12))      # the two points of the waistcoat
		# lapels, and below the button the coat is cut away to the back, like a wing that is closed
		var l := [Vector3(s * 0.075, 0.625, -0.19), Vector3(s * 0.2, 0.6, -0.19), Vector3(s * 0.245, 0.47, -0.195), Vector3(s * 0.185, 0.455, -0.198), Vector3(s * 0.205, 0.42, -0.198), Vector3(s * 0.108, 0.215, -0.196)]; var mid := Vector3(s * 0.135, 0.46, -0.197)
		for i in 6: three(b, mid, l[i], l[(i + 1) % 6], FOLD, f0)
		_edge(b, l, VIO, f0); _edge(b, [l[5], Vector3(s * 0.112, 0.13, -0.186)], VIO, f0); b.box(Vector3(s * 0.155, 0.36, -0.176), Vector3(0.14, 0.3, 0.036), COAT, 1.1)
		var w := [[0.105, 0.14, -0.178, 0.1], [0.215, 0.12, -0.17, -0.02], [0.272, 0.1, -0.06, -0.12], [0.285, 0.1, 0.08, -0.22], [0.25, 0.1, 0.19, -0.3]]; var hem := []
		for i in 5: hem.append(Vector3(s * (w[i][0] + 0.02 * minf(i, 2)), w[i][3], w[i][2] - 0.012))
		for i in 4: var p := Vector3(s * w[i][0], w[i][1], w[i][2]); var q := Vector3(s * w[i + 1][0], w[i + 1][1], w[i + 1][2]); var o := Vector3(s * (0.3 + i), 0, [-1.5, -0.8, 0.0, 1.0][i]); four(b, p, q, hem[i + 1], hem[i], COAT if i % 2 else COAT.lightened(0.03), o); var z := -o.normalized() * 0.01; four(b, p + z, q + z, hem[i + 1] + z, hem[i] + z, VIO.darkened(0.2), -o); lock(b, [hem[i], hem[i + 1]], [0.016], 0.016, VIO, o)
		b.at(Vector3(s * 0.28, 0.592, 0), Vector3(0, 0, -s * 0.08)); b.box(Vector3.ZERO, Vector3(0.25, 0.085, 0.25), COAT.lightened(0.05), 0.88); b.at()
		for i in 3: b.box(Vector3(s * 0.045, 0.24 - i * 0.085, -0.185), Vector3(0.026, 0.026, 0.02), SILVER)
	b.box(Vector3(0, 0.63, 0.1), Vector3(0.4, 0.13, 0.16), FOLD, 1.1); b.box(Vector3(0, 0.625, -0.02), Vector3(0.27, 0.07, 0.24), PAPER); b.box(Vector3(0, 0.1, 0.165), Vector3(0.36, 0.05, 0.02), FOLD); for s in [-1.0, 1.0]: b.box(Vector3(s * 0.13, 0.1, 0.178), Vector3(0.032, 0.032, 0.014), SILVER)
	for q in [[0.545, 0.16, 0.055], [0.47, 0.2, 0.045], [0.385, 0.16, 0.035]]: for i in 3: var x: float = (i - 1) * 0.055 * q[1] / 0.16; b.at(Vector3(x, q[0], -0.2 - q[2] * 0.3), Vector3(0.25, 0, x * 2.6)); b.box(Vector3.ZERO, Vector3(q[1] * 0.38, 0.1, 0.03), PAPER if i % 2 else PAPER.darkened(0.1), 0.72)      # the good collar, ironed
	b.at(Vector3(0, 0.575, -0.24)); b.box(Vector3.ZERO, Vector3(0.1, 0.075, 0.02), SILVER); b.at(Vector3(0, 0.575, -0.25), Vector3(0, 0, PI * 0.25)); b.box(Vector3.ZERO, Vector3(0.05, 0.05, 0.03), G()); b.at()
	arms(COAT, COAT.lightened(0.04), PAPER, LILAC.darkened(0.12)); legs(NIGHT, BOOT, BOOT, VIO)
	for s in ["l", "r"]:      # the white in a magpie's wing
		var x := -1.0 if s == "l" else 1.0; var a: Mk = m["arm" + s]; for i in 4: var z := -0.075 + i * 0.05; lock(a, [Vector3(x * 0.09, 0.03, z), Vector3(x * 0.102, -0.1, z * 1.1), Vector3(x * 0.094, -0.28 + 0.02 * absf(i - 1.5), z * 0.9)], [0.05, 0.062, 0.0], 0.02, LILAC if i % 2 else PAPER, Vector3(x, 0, 0))
		for i in 3: var z := -0.065 + i * 0.065; lock(a, [Vector3(x * 0.075, 0.055, z), Vector3(x * 0.11, 0.0, z * 1.1), Vector3(x * 0.112, -0.14, z)], [0.07, 0.085, 0.0], 0.02, BOOT if i % 2 else NIGHT, Vector3(x, 0, 0))
	for s in ["l", "r"]:
		var f: Mk = m["fore" + s]; f.box(Vector3(0, -0.2, 0), Vector3(0.175, 0.06, 0.185), VIO); f.box(Vector3(0.0, -0.33, -0.084), Vector3(0.035, 0.035, 0.012), G())
		# boots to over the knee, with a point in front
		var t: Mk = m["shin" + s]; var g: Mk = m["leg" + s]; g.box(Vector3(0, -0.36, 0), Vector3(0.215, 0.11, 0.235), BOOT, 1.06); g.box(Vector3(0, -0.305, 0), Vector3(0.235, 0.016, 0.255), VIO); slab(g, PackedVector2Array([Vector2(-0.114, -0.03), Vector2(0.114, -0.03), Vector2(0.07, 0.01), Vector2(0, 0.06), Vector2(-0.07, 0.01)]), Vector3(0, -0.29, -0.118), Vector3.ZERO, 0.02, BOOT); _edge(g, [Vector3(-0.114, -0.305, -0.131), Vector3(0, -0.225, -0.131), Vector3(0.114, -0.305, -0.131)], VIO, f0)
		t.box(Vector3(0, -0.36, -0.12), Vector3(0.18, 0.04, 0.12), COAT); t.box(Vector3(0, -0.3, 0), Vector3(0.185, 0.03, 0.205), SILVER); var x := 1.0 if s == "r" else -1.0
		t.box(Vector3(0, -0.4, -0.235), Vector3(0.13, 0.11, 0.06), BOOT, 0.7); for i in 4: t.box(Vector3(x * 0.088, -0.06 - i * 0.065, 0), Vector3(0.016, 0.026, 0.026), SILVER)

func _tails() -> void:
	# two long points nearly to the floor, and half a target on each of them
	for s in [-1.0, 1.0]:
		var n := "l" if s < 0 else "r"; var k := Mk.new(); var cols := [0.0, 0.1, 0.2, 0.25, 0.3]
		var at := func(x: float, y: float) -> Vector3: return Vector3(s * (x - 0.125 - y * 0.06 * x / 0.3), y, -0.12 * pow(clampf((x - 0.19) / 0.11, 0.0, 1.0), 2.0))
		for i in 4: for j in 2: var y := -j * 0.22 + 0.02 * (1 - j); var z := -0.22 * (j + 1); var o := Vector3(s * [0.0, 0.0, 0.5, 1.2][i], 0, 1); var p: Vector3 = at.call(cols[i], y); var q: Vector3 = at.call(cols[i + 1], y); var r: Vector3 = at.call(cols[i + 1], z); var t: Vector3 = at.call(cols[i], z); four(k, p, q, r, t, COAT, o); var d := -o.normalized() * 0.014; four(k, p + d, q + d, r + d, t + d, VIO.darkened(0.1), -o)
		_edge(k, [at.call(0.0, 0.02), at.call(0.0, -0.44)], VIO, Vector3.BACK); _edge(k, [at.call(0.3, 0.02), at.call(0.3, -0.44)], VIO, Vector3(s, 0, 1))
		for q in [[0.215, 0.172], [0.128, 0.085]]: for i in 8:
			var a := (i / 8.0 - 0.5) * PI; var e := ((i + 1) / 8.0 - 0.5) * PI; var u := func(w: float, r: float) -> Vector3: return at.call(cos(w) * r + 0.006, -0.235 + sin(w) * r) * Vector3(1, 1, 1) + Vector3(0, 0, 0.007)
			four(k, u.call(a, q[1]), u.call(e, q[1]), u.call(e, q[0]), u.call(a, q[0]), LILAC, Vector3.BACK)
		k.box(Vector3(-s * 0.1, -0.235, 0.006), Vector3(0.036, 0.075, 0.012), G())
		hang("tail" + n, k, Vector3(s * 0.13, 0.07, 0.2), "body", {"turn": Vector3(-0.1, 0, s * 0.03), "lift": 0.7, "free": 0.025, "side": 0.5})
		var f := Mk.new(); for q in [[0.125, -0.24, 0.125, 1, 0.018], [-0.055, -0.3, 0.135, 1, 0.01], [0.035, -0.48, 0.21, 0, 0.0]]:      # one long feather and two short ones
			var x: float = s * q[0]; var y: float = q[1]; var w: float = q[2]; var z: float = -q[4]; lock(f, [Vector3(x, 0.03, z), Vector3(x + s * 0.01, y * 0.5, z + 0.012), Vector3(x + s * 0.035, y, z + 0.035)], [w, w * 0.92, 0.0], 0.022, BOOT if q[3] else COAT); lock(f, [Vector3(x, 0.03, z - 0.013), Vector3(x + s * 0.01, y * 0.5, z), Vector3(x + s * 0.035, y - 0.035, z + 0.023)], [w + 0.02, w * 0.92 + 0.03, 0.0], 0.014, VIO)
			if not q[3]: for c in [[0.0, PAPER, 0.3], [-0.04, LILAC, 0.16]]: lock(f, [Vector3(x + s * c[0], y * 0.1, z + 0.014), Vector3(x + s * (c[0] * 0.7 + 0.01), y * 0.5, z + 0.024), Vector3(x + s * (c[0] * 0.3 + 0.03), y * (0.84 + c[0] * 4.0), z + 0.04)], [0.0, w * c[2], 0.0], 0.012, c[1])
		hang("tip" + n, f, Vector3(0, -0.44, 0), "tail" + n, {"lift": 0.35, "free": 0.04, "side": 0.4})

static func _fold(k: Mk, a: Vector3, b: Vector3, up: Vector3, w: float, c: Color, u := 0.35, two := Color(0, 0, 0, 0)) -> void:
	## Something folded from paper, from a to b, with a ridge. two: the colour of its right half.
	if two.a == 0.0: two = c
	var q := a.lerp(b, u); for s in [-1.0, 1.0]: var e := q + Vector3(s * w, 0, 0); var t := q + up; var d := q - up * 0.5; var g := c if s < 0 else two.darkened(0.06); for z in [a, b]: three(k, z, t, e, g, (e + t) * 0.5 - q); three(k, z, d, e, g.darkened(0.12), (e + d) * 0.5 - q)
func _crow() -> void:
	# once it was a very promising CV, and the other half of the sheet was already black
	var big := Transform3D(Basis.from_scale(Vector3.ONE * 1.45), Vector3.ZERO); var k := Mk.new(); k.xf = big
	_fold(k, Vector3(0, 0.055, -0.1), Vector3(0, 0.05, 0.11), Vector3(0, 0.055, 0), 0.066, NIGHT, 0.4, PAPER); _fold(k, Vector3(0, 0.06, 0.05), Vector3(0, 0.035, 0.24), Vector3(0, 0.02, 0), 0.048, NIGHT, 0.8, PAPER)
	_fold(k, Vector3(0, 0.06, 0.0), Vector3(0, 0.155, -0.135), Vector3(0, 0.045, 0.03), 0.052, NIGHT, 0.6, PAPER); _fold(k, Vector3(0, 0.143, -0.09), Vector3(0, 0.085, -0.265), Vector3(0, 0.026, 0), 0.027, SILVER, 0.2)
	k.box(Vector3(-0.042, 0.137, -0.09), Vector3(0.012, 0.024, 0.024), G()); k.box(Vector3(0.042, 0.137, -0.09), Vector3(0.012, 0.024, 0.024), VIO.darkened(0.3)); for s in [-1.0, 1.0]: k.box(Vector3(s * 0.022, 0.012, 0), Vector3(0.01, 0.05, 0.012), SILVER)
	add("crow", k, Vector3(-0.47, 0.632, 0.0), "body", Vector3(0, 0.5, 0))
	for s in [-1.0, 1.0]:
		var w := Mk.new(); w.xf = big; var c := NIGHT if s < 0 else PAPER; var l := [Vector3(0, 0, -0.06), Vector3(s * 0.1, 0.01, -0.045), Vector3(s * 0.19, 0, 0.06), Vector3(s * 0.2, -0.005, 0.2), Vector3(s * 0.085, 0, 0.13), Vector3(0, 0, 0.07)]
		for o in [Vector3.UP, Vector3.DOWN]: var h: Vector3 = o * 0.004; four(w, l[0] + h, l[1] + h, l[4] + h, l[5] + h, c if o.y > 0 else c.darkened(0.1), o); four(w, l[1] + h, l[2] + h, l[3] + h, l[4] + h, VIO if s < 0 else LILAC, o)
		for i in 3: w.box(Vector3(s * 0.06, 0.008, -0.025 + i * 0.045), Vector3(0.085 - i * 0.015, 0.014, 0.012), PLUM)
		beat("crow" + ("l" if s < 0 else "r"), w, Vector3(s * 0.05, 0.115, 0.0), "crow", {"axis": Vector3(0, 0, s), "by": 0.16, "hz": 3.2, "run": 2.0, "turn": Vector3(0, 0, s * 0.85)})

func _things() -> void:
	# a very small hourglass: it is the next appointment
	var b: Mk = m.body; for i in 7: var u := i / 6.0; b.ball(Vector3(lerpf(0.05, 0.215, u), 0.14 - sin(u * PI) * 0.05 - u * 0.03, -0.197), Vector3.ONE * 0.012, SILVER, 4, 3)
	var k := Mk.new(); k.cyl(Vector3(0, -0.02, 0), 0.006, 0.006, 0.05, SILVER, 4); for y in [-0.05, -0.205]: k.cyl(Vector3(0, y, 0), 0.05, 0.05, 0.02, SILVER, 6)
	k.cyl(Vector3(0, -0.092, 0), 0.01, 0.038, 0.065, LILAC, 6); k.cyl(Vector3(0, -0.16, 0), 0.04, 0.01, 0.07, G(), 6); for i in 3: var a := i * TAU / 3.0; k.box(Vector3(cos(a) * 0.044, -0.128, sin(a) * 0.044), Vector3(0.009, 0.14, 0.009), SILVER)
	hang("sand", k, Vector3(0.22, 0.1, -0.215), "body", {"front": true, "free": 0.08, "lift": 0.5, "soft": 1.5})
	# her own review, on the other hip, turned round so that hardly anybody can read it
	var c := Mk.new(); c.box(Vector3(0, -0.14, 0), Vector3(0.03, 0.26, 0.19), PLUM); c.box(Vector3(-0.018, -0.15, 0), Vector3(0.012, 0.21, 0.155), PAPER); c.box(Vector3(-0.02, -0.03, 0), Vector3(0.03, 0.035, 0.08), SILVER); word(c, "C", Vector3(-0.028, -0.115, -0.03), 0.017, Color("d8487c"), Vector3(0, -PI * 0.5, 0)); for i in 3: c.box(Vector3(-0.026, -0.18 - i * 0.025, 0), Vector3(0.008, 0.009, 0.11 - i * 0.02), PLUM)
	hang("review", c, Vector3(-0.295, 0.02, 0.0), "body", {"free": 0.05, "lift": 0.5, "turn": Vector3(0, 0, -0.1)})
