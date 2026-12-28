class_name Props
## What the shots of the big batch look like. Low-poly like everything else. Forward is -Z, and whatever has an alpha of 0 glows in the colour of the shot.
const ALL := ["flask", "spear", "imp", "frog", "note", "ring", "potato", "cone", "duck", "toast", "pigeon", "broom", "hook", "vending", "micro", "disco", "stag", "bones", "runner", "gate", "mallet", "arms", "piano", "train", "dragon", "moon", "banana", "desk", "blade"]
const MOST := 96               # of each at once
const POSE := {"flask": 2, "imp": 7, "note": 3, "ring": 3, "potato": 2, "cone": 2, "duck": 7, "toast": 2, "broom": 5, "vending": 6, "micro": 7, "disco": 5, "bones": 7, "runner": 7, "gate": 7, "mallet": 10, "arms": 6, "piano": 6, "moon": 6, "banana": 6, "desk": 6}      # see Combat._draw_projs. The rest looks where it flies
static var _made := {}
static var _paint: StandardMaterial3D

static func shape(v: String) -> Mesh:
	if not _made.has(v): _made[v] = _build(v)
	return _made[v]
static func paint() -> StandardMaterial3D:
	## For one that is worn or stands around, outside of the shots.
	if _paint == null: _paint = StandardMaterial3D.new(); _paint.vertex_color_use_as_albedo = true; _paint.roughness = 1.0
	return _paint

static func _legs(m: Mk, y: float, x: float, z: float, h: float, r: float, col: Color) -> void:
	for q in [[1, 1], [-1, 1], [1, -1], [-1, -1]]: m.cyl(Vector3(q[0] * x, y, q[1] * z), r * 0.7, r, h, col, 5)

static func _build(v: String) -> Mesh:
	var m := Mk.new(); var G := Color(1, 1, 1, 0); var dark := Color("2f3444"); var steel := Color("c9d1e0"); var wood := Color("a8713f"); var W := Color("f6f3ea")
	match v:
		"flask":
			m.ball(Vector3(0, -0.08, 0), Vector3.ONE * 0.27, G, 8, 6); m.cyl(Vector3(0, 0.24, 0), 0.09, 0.08, 0.26, Color("dfeaf6"), 7); m.cyl(Vector3(0, 0.4, 0), 0.07, 0.09, 0.1, wood, 6)
		"spear":
			m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.cyl(Vector3(0, -0.2, 0), 0.05, 0.05, 1.5, wood, 6); m.cyl(Vector3(0, 0.78, 0), 0.15, 0.0, 0.5, G, 4); m.cyl(Vector3(0, 0.5, 0), 0.08, 0.08, 0.1, Color("ffd23f"), 6)
		"imp":
			m.ball(Vector3(0, 0.05, 0), Vector3(0.24, 0.28, 0.2), Color("e2543a"), 8, 6); m.ball(Vector3(0, 0.46, -0.04), Vector3(0.24, 0.22, 0.22), Color("f06a48"), 8, 6)
			for s in [-1.0, 1.0]: m.at(Vector3(s * 0.16, 0.66, 0), Vector3(0, 0, -s * 0.35)); m.cyl(Vector3.ZERO, 0.06, 0.0, 0.24, W, 5); m.at(Vector3(s * 0.3, 0.2, 0.16), Vector3(0.2, s * 0.5, -s * 0.5)); m.box(Vector3.ZERO, Vector3(0.36, 0.26, 0.02), Color("8f2f3a"), 0.3)
			m.at(); for s in [-0.09, 0.09]: m.ball(Vector3(s, 0.5, -0.23), Vector3.ONE * 0.055, G, 5, 4); m.cyl(Vector3(s * 1.3, -0.3, 0), 0.05, 0.07, 0.26, Color("c2412e"), 5)
			m.at(Vector3(0, -0.02, 0.28), Vector3(0.9, 0, 0)); m.cyl(Vector3.ZERO, 0.04, 0.02, 0.4, Color("c2412e"), 4)
		"frog":
			m.ball(Vector3(0, 0, 0.03), Vector3(0.3, 0.2, 0.36), Color("5fb93a"), 8, 5); m.ball(Vector3(0, -0.06, -0.1), Vector3(0.24, 0.13, 0.26), Color("cfe89a"), 8, 4)
			for s in [-1.0, 1.0]: m.ball(Vector3(s * 0.15, 0.2, -0.18), Vector3.ONE * 0.095, W, 6, 4); m.ball(Vector3(s * 0.15, 0.21, -0.25), Vector3.ONE * 0.05, dark, 5, 3); m.ball(Vector3(s * 0.3, -0.06, 0.2), Vector3(0.1, 0.13, 0.2), Color("4a9a2e"), 6, 4); m.box(Vector3(s * 0.3, -0.18, -0.12), Vector3(0.16, 0.05, 0.24), Color("4a9a2e"))
		"note": m.box(Vector3.ZERO, Vector3(0.6, 0.04, 0.6), Color("ffe95c")); m.box(Vector3(0, 0.03, 0.22), Vector3(0.6, 0.02, 0.15), Color("f0cf3a")); for k in 3: m.box(Vector3(-0.04, 0.03, -0.18 + k * 0.13), Vector3(0.38 - k * 0.06, 0.02, 0.04), Color("6b5a2a"))
		"ring": m.torus(Vector3.ZERO, 0.24, 0.055, G, 14, 5)
		"potato":
			m.ball(Vector3.ZERO, Vector3(0.26, 0.24, 0.36), Color("c79a5a"), 8, 6, 0.07); for q in [[0.2, 0.1, 0.1], [-0.18, 0.08, -0.14], [0.06, -0.2, 0.05], [-0.05, 0.22, 0.12]]: m.ball(Vector3(q[0], q[1], q[2]), Vector3.ONE * 0.045, Color("7d5a2e"), 5, 3)
		"cone":
			m.box(Vector3(0, 0.03, 0), Vector3(0.62, 0.06, 0.62), Color("e8641e")); m.cyl(Vector3(0, 0.2, 0), 0.24, 0.17, 0.28, Color("ff8a2a"), 9); m.cyl(Vector3(0, 0.4, 0), 0.17, 0.12, 0.13, W, 9); m.cyl(Vector3(0, 0.57, 0), 0.12, 0.06, 0.21, Color("ff8a2a"), 9)
		"duck":
			m.ball(Vector3(0, 0, 0.05), Vector3(0.29, 0.22, 0.36), Color("ffd83d"), 9, 6); m.ball(Vector3(0, 0.3, -0.15), Vector3.ONE * 0.19, Color("ffd83d"), 8, 6); m.box(Vector3(0, 0.28, -0.36), Vector3(0.18, 0.06, 0.16), Color("ff8a2a"))
			for s in [-0.12, 0.12]: m.ball(Vector3(s, 0.35, -0.28), Vector3.ONE * 0.04, dark, 5, 3); m.ball(Vector3(s * 2.2, 0.06, 0.1), Vector3(0.07, 0.12, 0.2), Color("f0bf28"), 6, 4)
			m.at(Vector3(0, 0.12, 0.4), Vector3(0.7, 0, 0)); m.cyl(Vector3.ZERO, 0.1, 0.0, 0.2, Color("ffd83d"), 5)
		"toast":
			m.box(Vector3(0, 0, 0.04), Vector3(0.48, 0.11, 0.42), Color("d99a4e")); m.box(Vector3(0, 0, -0.2), Vector3(0.56, 0.11, 0.16), Color("d99a4e")); m.box(Vector3(0, 0.06, 0.02), Vector3(0.38, 0.03, 0.36), Color("f7dfa6")); m.box(Vector3(0.02, 0.09, 0), Vector3(0.14, 0.04, 0.14), G)
		"pigeon":
			m.ball(Vector3.ZERO, Vector3(0.17, 0.17, 0.32), Color("8d97ab"), 8, 5); m.ball(Vector3(0, 0.17, -0.27), Vector3.ONE * 0.12, Color("6a7690"), 7, 5); m.cyl(Vector3(0, 0.08, -0.22), 0.13, 0.11, 0.09, Color("4fb08a"), 7); m.at(Vector3(0, 0.15, -0.43), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.035, 0.0, 0.12, Color("ffb84d"), 4)
			m.at(); m.box(Vector3(0, 0.01, 0.42), Vector3(0.2, 0.03, 0.28), Color("5d6880")); for s in [-1.0, 1.0]: m.at(Vector3(s * 0.38, 0.12, 0.02), Vector3(0, 0, s * 0.35)); m.box(Vector3.ZERO, Vector3(0.6, 0.03, 0.26), Color("aeb7c8"), 0.7); m.box(Vector3(s * 0.2, 0.005, 0.06), Vector3(0.2, 0.035, 0.2), dark)
		"broom":
			m.at(Vector3.ZERO, Vector3(PI / 2 - 0.5, 0, 0)); m.cyl(Vector3(0, 0.45, 0), 0.05, 0.05, 1.9, wood, 6); m.cyl(Vector3(0, -0.62, 0), 0.2, 0.09, 0.3, Color("c0392b"), 8); m.cyl(Vector3(0, -0.98, 0), 0.4, 0.2, 0.5, Color("e6c25e"), 9)
		"hook":
			m.torus(Vector3(0, 0, 0.18), 0.12, 0.05, steel, 8, 4); m.at(Vector3(0, 0, -0.1), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.07, 0.07, 0.5, steel, 6)
			for k in 3: var a := k * TAU / 3; m.at(Vector3(cos(a) * 0.16, sin(a) * 0.16, -0.3), Vector3(PI / 2 + sin(a) * 0.7, 0, -cos(a) * 0.7)); m.cyl(Vector3.ZERO, 0.055, 0.0, 0.36, G if k == 0 else steel, 5)
		"vending":
			m.box(Vector3(0, 0.6, 0), Vector3(1.3, 2.4, 1.0), Color("d8344a")); m.box(Vector3(-0.14, 0.8, -0.5), Vector3(0.86, 1.6, 0.06), Color("26304a")); m.box(Vector3(0.47, 0.9, -0.5), Vector3(0.24, 0.5, 0.06), G); m.box(Vector3(-0.1, -0.3, -0.5), Vector3(0.8, 0.26, 0.06), dark)
			for y in 3: for x in 4: m.cyl(Vector3(-0.44 + x * 0.2, 0.3 + y * 0.48, -0.55), 0.065, 0.065, 0.24, [Color("ffd23f"), Color("4ade80"), Color("4aa8ff"), Color("ff8a2a")][(x + y) % 4], 6)
		"micro":
			m.box(Vector3(0, -0.2, 0), Vector3(1.3, 0.8, 0.8), Color("e4e8f0")); m.box(Vector3(-0.16, -0.2, -0.4), Vector3(0.84, 0.6, 0.05), dark); m.box(Vector3(-0.16, -0.2, -0.43), Vector3(0.62, 0.38, 0.03), G); m.box(Vector3(0.47, -0.05, -0.41), Vector3(0.2, 0.14, 0.04), G); for k in 3: m.box(Vector3(0.47, -0.24 - k * 0.1, -0.41), Vector3(0.2, 0.05, 0.04), Color("9aa4b8"))
			_legs(m, -0.64, 0.5, 0.28, 0.12, 0.06, dark)
		"disco":
			m.ball(Vector3.ZERO, Vector3.ONE * 0.5, Color("b8c4dc"), 12, 8); m.cyl(Vector3(0, 1.1, 0), 0.02, 0.02, 1.3, dark, 4); m.cyl(Vector3(0, 0.5, 0), 0.12, 0.08, 0.12, steel, 6)
			for k in 26: var y := 1.0 - 2.0 * (k + 0.5) / 26.0; var a := k * 2.4; var r := sqrt(1.0 - y * y); m.ball(Vector3(cos(a) * r, y, sin(a) * r) * 0.5, Vector3.ONE * 0.07, G, 4, 3)
		"stag":
			m.ball(Vector3(0, 0.35, 0.1), Vector3(0.34, 0.36, 0.72), G, 9, 6); m.at(Vector3(0, 0.75, -0.6), Vector3(-0.7, 0, 0)); m.cyl(Vector3.ZERO, 0.2, 0.13, 0.7, G, 7); m.at(); m.ball(Vector3(0, 1.1, -0.92), Vector3(0.15, 0.16, 0.28), G, 7, 5)
			for s in [-1.0, 1.0]:
				for q in [[0.16, 1.42, -0.75, 0.55, 0.5], [0.36, 1.72, -0.72, 0.42, 0.9], [0.3, 1.62, -0.9, 0.3, 0.1]]: m.at(Vector3(s * q[0], q[1], q[2]), Vector3(-0.25, 0, -s * q[4])); m.cyl(Vector3.ZERO, 0.045, 0.02, q[3], W, 5)
				for z in [-0.35, 0.55]: m.at(Vector3(s * 0.2, -0.28, z), Vector3(0.45 * signf(z), 0, 0)); m.cyl(Vector3.ZERO, 0.05, 0.1, 0.95, G, 5)
		"bones":
			var B := Color("ece7d6"); m.ball(Vector3(0, 0.72, 0), Vector3(0.2, 0.22, 0.2), B, 8, 6); m.box(Vector3(0, 0.55, -0.08), Vector3(0.2, 0.1, 0.18), B, 0.9)
			for s in [-0.08, 0.08]: m.ball(Vector3(s, 0.75, -0.17), Vector3.ONE * 0.06, G, 5, 4)
			m.cyl(Vector3(0, 0.12, 0), 0.05, 0.05, 0.85, B, 5); for k in 3: m.torus(Vector3(0, 0.12 + k * 0.13, 0), 0.19 - 0.02 * k, 0.03, B, 9, 4)
			m.box(Vector3(0, -0.24, 0), Vector3(0.3, 0.12, 0.16), B)
			for s in [-1.0, 1.0]: m.at(Vector3(s * 0.13, -0.56, 0), Vector3(s * 0.25, 0, 0)); m.cyl(Vector3.ZERO, 0.045, 0.045, 0.6, B, 5); m.at(Vector3(s * 0.3, 0.2, -0.12), Vector3(-0.9 if s > 0 else -0.3, 0, s * 0.3)); m.cyl(Vector3.ZERO, 0.04, 0.04, 0.55, B, 5)
			m.at(Vector3(0.36, 0.18, -0.52), Vector3(-1.1, 0, 0)); m.box(Vector3.ZERO, Vector3(0.06, 0.9, 0.12), Color("8a93a5")); m.at(); m.box(Vector3(0, 0.93, 0), Vector3(0.44, 0.05, 0.3), dark); m.box(Vector3(0, 0.99, 0.02), Vector3(0.26, 0.12, 0.24), dark)      # an office hat
		"runner":
			m.box(Vector3(0, 0.25, 0), Vector3(0.42, 0.55, 0.28), G, 1.1); m.ball(Vector3(0, 0.75, -0.04), Vector3.ONE * 0.22, G, 8, 6); m.box(Vector3(0, 0.78, -0.2), Vector3(0.3, 0.09, 0.08), dark)
			for s in [-1.0, 1.0]: m.at(Vector3(s * 0.12, -0.3, s * 0.18), Vector3(s * 0.7, 0, 0)); m.cyl(Vector3.ZERO, 0.07, 0.09, 0.65, G, 6); m.at(Vector3(s * 0.3, 0.28, -s * 0.16), Vector3(-s * 0.9, 0, s * 0.2)); m.cyl(Vector3.ZERO, 0.055, 0.07, 0.5, G, 6)
			m.at(Vector3(0, 0.85, 0.25), Vector3(1.2, 0, 0)); m.box(Vector3.ZERO, Vector3(0.07, 0.4, 0.03), Color("d8344a"))
		"gate":
			m.at(Vector3.ZERO, Vector3(PI / 2, 0, 0)); m.torus(Vector3.ZERO, 0.62, 0.06, G, 20, 5); m.torus(Vector3.ZERO, 0.42, 0.03, G, 16, 4); m.torus(Vector3.ZERO, 0.2, 0.03, G, 12, 4)
		"blade":
			m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.box(Vector3(0, 0.3, 0), Vector3(0.15, 1.1, 0.04), Color("e6edf8"), 0.25); m.box(Vector3(0, -0.28, 0), Vector3(0.42, 0.08, 0.1), G); m.cyl(Vector3(0, -0.45, 0), 0.04, 0.04, 0.3, Color("7a4a2a"), 6); m.ball(Vector3(0, -0.62, 0), Vector3.ONE * 0.06, G, 5, 4)
		"mallet":
			m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.cyl(Vector3(0, -0.35, 0), 0.06, 0.06, 1.1, Color("6b4a33"), 7); m.box(Vector3(0, 0.36, 0), Vector3(0.92, 0.5, 0.52), Color("8a93a5")); m.box(Vector3(0.48, 0.36, 0), Vector3(0.08, 0.56, 0.58), G); m.box(Vector3(-0.48, 0.36, 0), Vector3(0.08, 0.56, 0.58), G); m.cyl(Vector3(0, -0.92, 0), 0.09, 0.09, 0.1, G, 7)
		"arms":
			for k in 6:
				var a := k * TAU / 6; var o := Vector3(cos(a), 0, sin(a)); for j in 5: var r := 1.0 + j * 0.42 * (1.0 if k % 2 else 0.7); m.at(o * (3.4 - 0.25 * j * j * 0.4) + Vector3.UP * (j * 0.95 - 0.4), Vector3(-o.z, 0, o.x) * (0.12 + j * 0.13)); m.cyl(Vector3.ZERO, 0.5 - 0.09 * j, 0.42 - 0.09 * j, 1.05, Color("7a3ac0").lightened(0.06 * j), 7); m.ball(Vector3(0, 0, 0) - Vector3(o.x, 0, o.z) * (0.42 - 0.08 * j), Vector3.ONE * (0.15 - 0.02 * j), G, 5, 3)
		"piano":
			var K := Color("23202e"); m.box(Vector3(0, 0.55, 0.2), Vector3(3.0, 0.6, 2.0), K); m.box(Vector3(-0.6, 0.55, 1.6), Vector3(1.7, 0.6, 1.2), K); m.at(Vector3(-0.2, 1.7, 1.0), Vector3(0, 0, 0.55)); m.box(Vector3.ZERO, Vector3(3.0, 0.1, 2.9), Color("2f2b3e")); m.at()
			m.box(Vector3(0, 0.6, -1.0), Vector3(2.8, 0.16, 0.5), W); for k in 13: if not k % 7 in [2, 6]: m.box(Vector3(-1.25 + k * 0.2, 0.71, -0.9), Vector3(0.09, 0.08, 0.3), K)
			for q in [[-1.2, -0.6], [1.2, -0.6], [-0.6, 1.9]]: m.cyl(Vector3(q[0], -0.2, q[1]), 0.09, 0.14, 1.0, K, 6)
			m.box(Vector3(0, 0.3, -0.82), Vector3(0.7, 0.08, 0.06), Color("ffd23f"))
		"train":
			for k in 3:
				var z := k * 6.2; m.box(Vector3(0, 1.9, z), Vector3(3.0, 2.7, 5.9), Color("ffc93d") if k == 0 else Color("e8b52e")); m.box(Vector3(0, 3.35, z), Vector3(2.6, 0.3, 5.7), steel); m.box(Vector3(0, 0.45, z), Vector3(2.5, 0.5, 5.4), dark)
				for s in [-1.51, 1.51]: for w in 4: m.box(Vector3(s, 2.3, z - 2.1 + w * 1.4), Vector3(0.05, 0.95, 1.0), Color("bfe6ff")); m.box(Vector3(s, 1.1, z), Vector3(0.05, 0.3, 5.9), Color("d8344a"))
			m.box(Vector3(0, 2.4, -2.97), Vector3(2.4, 1.1, 0.06), Color("26304a")); for s in [-1.0, 1.0]: m.ball(Vector3(s, 1.1, -3.0), Vector3.ONE * 0.28, G, 7, 5)
			m.box(Vector3(0, 0.5, -3.1), Vector3(2.4, 0.6, 0.4), Color("d8344a"), 0.7)
		"dragon":
			var R := Color("c73a26"); var B := Color("ffb45a")
			for k in 7: var u := k / 6.0; var r := 1.0 - 0.85 * absf(u - 0.35) * 1.3; m.ball(Vector3(0, 0.25 * sin(k * 0.9), -1.6 + k * 1.25), Vector3(r * 0.95, r * 0.9, 1.0), R.darkened(0.05 * (k % 2)), 8, 6); m.at(Vector3(0, r * 0.95 + 0.25 * sin(k * 0.9), -1.6 + k * 1.25)); m.cyl(Vector3.ZERO, 0.22 * r + 0.05, 0.0, 0.6, B, 4); m.at()
			m.at(Vector3(0, 0.9, -3.1), Vector3(-0.9, 0, 0)); m.cyl(Vector3.ZERO, 0.62, 0.42, 1.8, R, 8); m.at(); m.box(Vector3(0, 1.6, -4.2), Vector3(0.9, 0.7, 1.1), R, 0.85); m.box(Vector3(0, 1.5, -5.1), Vector3(0.62, 0.36, 1.0), R.lightened(0.08), 0.8); m.box(Vector3(0, 1.14, -5.0), Vector3(0.5, 0.14, 0.9), B)
			for s in [-1.0, 1.0]:
				m.at(); m.ball(Vector3(s * 0.4, 1.8, -4.55), Vector3.ONE * 0.13, G, 5, 4); m.at(Vector3(s * 0.32, 2.2, -3.85), Vector3(0.7, 0, 0)); m.cyl(Vector3.ZERO, 0.13, 0.0, 0.9, W, 5)
				m.at(); for f in 3: var x0: float = s * (0.7 + f * 1.9); var x1: float = s * (2.6 + f * 1.9); var y0 := 0.7 + 0.75 * f - 0.2 * f * f; var y1 := 0.7 + 0.75 * (f + 1) - 0.2 * (f + 1) * (f + 1); var a := Vector3(x0, y0, -0.9 + f * 0.25); var b := Vector3(x1, y1, -0.65 + f * 0.35); var c := Vector3(x1, y1 - 0.15, 1.6 + f * 0.2); var d := Vector3(x0, y0 - 0.1, 2.4 - f * 0.4); m.quad(a, b, c, d, R.darkened(0.25)); m.quad(d, c, b, a, B); m.box((a + b) * 0.5, Vector3(absf(x1 - x0), 0.16, 0.16), R)
			m.at(Vector3(0, 0, 6.7)); m.box(Vector3.ZERO, Vector3(0.9, 0.1, 0.8), B, 0.4)
		"moon":
			m.ball(Vector3(0, 6.0, 0), Vector3.ONE * 9.0, Color("d9dce8"), 16, 11, 0.015)
			for q in [[0.3, -0.85, 0.4, 2.0], [-0.6, -0.6, -0.5, 1.6], [0.75, -0.3, -0.55, 1.8], [-0.7, -0.1, 0.7, 2.2], [0.0, -0.95, -0.3, 1.2], [0.9, 0.2, 0.35, 1.5], [-0.35, -0.7, 0.6, 1.1], [0.1, 0.1, -1.0, 2.1]]: var o := Vector3(q[0], q[1], q[2]).normalized(); m.ball(Vector3(0, 6.0, 0) + o * 8.55, Vector3.ONE * q[3] * 0.62, Color("aab0c6"), 8, 5)
		"banana":
			for k in 3: var a := k * TAU / 3 + 0.4; var o := Vector3(cos(a), 0, sin(a)); m.at(o * 0.26 + Vector3.UP * 0.12, Vector3(o.z, 0, -o.x) * 0.9); m.box(Vector3.ZERO, Vector3(0.18, 0.5, 0.16), Color("ffe14a"), 0.6); m.at(o * 0.5 + Vector3.UP * 0.01, Vector3(o.z, 0, -o.x) * 1.5); m.box(Vector3.ZERO, Vector3(0.14, 0.34, 0.1), Color("f7d233"), 0.3)
			m.at(); m.cyl(Vector3(0, 0.36, 0), 0.13, 0.05, 0.26, Color("ffe14a"), 6); m.cyl(Vector3(0, 0.52, 0), 0.05, 0.04, 0.1, Color("7a5a20"), 5)
		"desk":
			m.box(Vector3(0, 1.05, 0), Vector3(1.9, 0.1, 0.95), Color("d9a566")); for s in [-0.75, 0.75]: m.box(Vector3(s, 0.52, 0), Vector3(0.1, 1.0, 0.12), steel); m.box(Vector3(s, 0.04, 0), Vector3(0.14, 0.08, 0.8), dark)
			m.box(Vector3(0, 1.5, 0.14), Vector3(0.8, 0.5, 0.06), dark); m.box(Vector3(0, 1.5, 0.1), Vector3(0.72, 0.42, 0.03), G); m.box(Vector3(0, 1.18, 0.16), Vector3(0.12, 0.2, 0.08), steel); m.box(Vector3(0, 1.12, -0.24), Vector3(0.6, 0.04, 0.2), W); m.cyl(Vector3(0.7, 1.2, -0.1), 0.08, 0.1, 0.2, Color("ff5a5f"), 7)
			m.cyl(Vector3(-0.72, 1.16, 0.1), 0.09, 0.11, 0.14, Color("b5663a"), 7); m.ball(Vector3(-0.72, 1.36, 0.1), Vector3(0.16, 0.18, 0.16), Color("4aa83a"), 6, 4, 0.2)
	return m.mesh()

static func tool(id: String) -> Mesh:
	## What the close-combat ones hold, by the grip and pointing away from the hand (-Y), like Melee.tool().
	var m := Mk.new(); var G := Color(1, 1, 1, 0); var steel := Color("c9d1e0")
	match id:
		"longarm":
			m.cyl(Vector3(0, -1.0, 0), 0.09, 0.12, 2.0, Color("3a5a9a"), 7); m.cyl(Vector3(0, -2.05, 0), 0.13, 0.13, 0.16, Color.WHITE, 8); m.ball(Vector3(0, -2.35, 0), Vector3(0.24, 0.26, 0.24), Color("f2b48a"), 8, 6)
		"bite": m.ball(Vector3(0, -0.32, 0), Vector3.ONE * 0.3, G, 9, 6); for k in 3: m.at(Vector3(0, -0.32, 0), Vector3(k * 1.0, 0, k * 0.8)); m.torus(Vector3.ZERO, 0.4, 0.025, G, 14, 4)
		"shake40": for q in [[0.0, 0.0], [0.24, -0.3], [-0.22, -0.2], [0.12, 0.26], [-0.18, 0.2]]: m.ball(Vector3(q[0], -0.4 - absf(q[1]), q[1]), Vector3(0.14, 0.17, 0.14), Color("f2b48a"), 7, 5); m.cyl(Vector3(q[0], -0.18, q[1]), 0.08, 0.08, 0.2, Color.WHITE, 6)
		"cutfirst": m.cyl(Vector3(0, -0.1, 0), 0.045, 0.045, 0.42, Color("3a2a4a"), 6); m.cyl(Vector3(0, -0.33, 0), 0.12, 0.12, 0.04, Color("ffd23f"), 10); m.box(Vector3(0, -1.05, 0), Vector3(0.035, 1.4, 0.1), Color("eef4ff"), 0.6)
		"trolley":
			m.box(Vector3(0, -0.12, 0), Vector3(0.9, 0.07, 0.07), Color("d8344a")); for s in [-0.42, 0.42]: m.box(Vector3(s, -0.7, 0.2), Vector3(0.05, 1.1, 0.05), steel); m.box(Vector3(s, -0.7, -0.2), Vector3(0.05, 1.1, 0.05), steel); m.ball(Vector3(s, -0.25, 0.55), Vector3.ONE * 0.09, Color("2f3444"), 6, 4); m.ball(Vector3(s, -1.15, 0.55), Vector3.ONE * 0.09, Color("2f3444"), 6, 4)
			for k in 5: m.box(Vector3(-0.42 + k * 0.21, -0.7, 0.2), Vector3(0.03, 1.1, 0.03), steel); m.box(Vector3(-0.42 + k * 0.21, -1.2, 0), Vector3(0.03, 0.03, 0.45), steel)
		"once": m.ball(Vector3(0, -0.12, 0), Vector3(0.26, 0.28, 0.27), Color("d8344a"), 9, 6); m.torus(Vector3(0, 0.1, 0), 0.17, 0.05, Color("ffd23f"), 10, 4); m.ball(Vector3(0, -0.12, 0), Vector3.ONE * 0.34, G, 5, 3, 0.4)
		_: return null
	return m.mesh()
