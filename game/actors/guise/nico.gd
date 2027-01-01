extends Guise
## NICO, SAME-DAY. Somebody who has never once been still: his hair is still arriving from the last place, and his scarf from the one before. Two watches, because
## one of them is always wrong. On his belt hangs the only parcel he has never delivered, and it has been getting warm.

const HAIR := Color("2a3552"); const TIP := Color("28b89e"); const TEAL := Color("1fae94"); const PALE := Color("a5ecd9"); const FEATHER := Color("2fa890"); const NIGHT := Color("313c62"); const DARK := Color("222a47"); const SLATE := Color("5b6994"); const BONE := Color("ecdcc4"); const ORANGE := Color("ff7a38"); const CARD := Color("b98350"); const STEEL := Color("a3b1c8")

func wear() -> void:
	glow = Color("3fe0c0"); skin = Color("f6cda8"); open = 0.9; skull(); _face(); _hair(); _jacket(); _arms(); _scarf(); _skates()
	# "nico:road" is only for the picture service: as he comes past in core/tales/nico.gd, which ties the big one on itself
	if form == "road": var k := Mk.new(); parcel(k, Vector3.ZERO, Vector3(0.52, 0.42, 0.28)); add("big", k, Vector3(0, 0.23, 0.35), "body")

static func parcel(k: Mk, p: Vector3, s: Vector3, tape := Color("1fae94")) -> void:
	## Cardboard, tape, where it goes, and arrows that say which side is up. They are the wrong way round, and that is how he carries it.
	k.box(p, s, CARD); k.box(p, Vector3(s.x * 0.19, s.y * 1.03, s.z * 1.03), tape); k.box(p + Vector3(0, s.y * 0.5, 0), Vector3(s.x * 1.004, 0.012 * s.y, s.z * 0.03), CARD.darkened(0.35))
	for y: float in [-1.0, 1.0]: k.box(p + Vector3(0, y * s.y * 0.47, 0), Vector3(s.x * 1.015, s.y * 0.07, s.z * 1.015), CARD.darkened(0.14))
	for z: float in [-1.0, 1.0]:
		var f := p + Vector3(0, 0, z * s.z * 0.51); var x: float = -z      # his label is on his right, whichever side you look at
		k.box(f + Vector3(x * s.x * 0.29, s.y * 0.14, 0), Vector3(s.x * 0.3, s.y * 0.36, s.z * 0.02), BONE); for i in 3: k.box(f + Vector3(x * s.x * (0.27 - 0.02 * (i % 2)), s.y * (0.07 + 0.07 * i), 0), Vector3(s.x * (0.2 - 0.04 * (i % 2)), s.y * 0.026, s.z * 0.03), SLATE)
		k.box(f + Vector3(x * s.x * 0.385, s.y * 0.25, 0), Vector3(s.x * 0.08, s.y * 0.1, s.z * 0.035), ORANGE)
		for i in 2: var a: Vector3 = f + Vector3(-x * s.x * (0.21 + 0.15 * i), 0, 0); k.box(a + Vector3(0, s.y * 0.1, 0), Vector3(s.x * 0.04, s.y * 0.24, s.z * 0.02), DARK); k.box(a - Vector3(0, s.y * 0.1, 0), Vector3(s.x * 0.016, s.y * 0.16, s.z * 0.004), DARK, 7.0)
		k.box(f + Vector3(-x * s.x * 0.285, s.y * 0.29, 0), Vector3(s.x * 0.27, s.y * 0.04, s.z * 0.02), DARK)

func _face() -> void:
	gaze({"tall": 0.14, "wide": 0.116, "tilt": 0.09, "y": 0.208, "up": 0.12, "lash": Color("171d33"), "light": [Color("0f4a48"), Color("15706a"), Color("1f9c8c"), Color("3fd0b4")]}); var h: Mk = m.head
	# one eyebrow has been through a door that was not open yet
	h.at(Vector3(0.1, 0.307, -0.203), Vector3(0, 0, 0.08)); h.box(Vector3.ZERO, Vector3(0.105, 0.024, 0.02), HAIR); h.at(Vector3(-0.1, 0.335, -0.203), Vector3(0, 0, -0.16)); h.box(Vector3(0.022, 0, 0), Vector3(0.068, 0.025, 0.02), HAIR); h.box(Vector3(-0.045, 0, 0), Vector3(0.03, 0.022, 0.02), HAIR); h.at()
	var q := Mk.new(); slab(q, PackedVector2Array([Vector2(0.05, -0.006), Vector2(0.0, 0.0), Vector2(-0.055, 0.03), Vector2(-0.066, 0.02), Vector2(-0.04, -0.024), Vector2(0.0, -0.022)]), Vector3.ZERO, Vector3.ZERO, 0.012, Color("7c3038")); slab(q, PackedVector2Array([Vector2(0.0, -0.004), Vector2(-0.05, 0.02), Vector2(-0.036, -0.012), Vector2(0.0, -0.013)]), Vector3(-0.002, 0.0, -0.005), Vector3.ZERO, 0.01, Color.WHITE)
	add("mouth", q, Vector3(0.006, 0.084, -0.203), "head"); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.235, 0.155, -0.045), Vector3(0.05, 0.085, 0.06), skin); h.box(Vector3(s * 0.262, 0.16, -0.05), Vector3(0.006, 0.045, 0.03), skin.darkened(0.2))
	h.box(Vector3(-0.252, 0.102, -0.045), Vector3(0.03, 0.035, 0.035), ORANGE)

static func dip(k: Mk, way: Array, wide: Array, thick: float, c: Color, out: Vector3, n := 1, tip := TIP) -> void:
	## A lock whose last n pieces have another colour.
	var z := way.size(); lock(k, way.slice(0, z - n), wide.slice(0, z - n), thick, c, out); lock(k, way.slice(z - n - 1), wide.slice(z - n - 1), thick, tip, out)

func _hair() -> void:
	# the wind has always just come from the front, and a little from his right
	var h: Mk = m.head; cap(HAIR, 0.16); nape(HAIR, 0.06); sides(HAIR, 0.14, -0.13); var lit := HAIR.lightened(0.07)
	for i in 5:
		var x: float = [-0.18, -0.1, -0.01, 0.08, 0.165][i]; var u: float = [0.0, 0.05, 0.08, 0.055, 0.0][i]
		dip(h, [Vector3(x + 0.03, 0.4, -0.205), Vector3(x + 0.025, 0.5 + u * 0.4, -0.25), Vector3(x - 0.02, 0.575 + u, -0.12), Vector3(x - 0.08, 0.585 + u, 0.1), Vector3(x - 0.17, 0.59 + u * 1.3, 0.28), Vector3(x - 0.35, 0.64 + u * 1.5, 0.42)], [0.05, 0.13, 0.15, 0.15, 0.11, 0.0], 0.08, HAIR if i % 2 else lit, Vector3(0.0, 1, -0.4))
	# behind, the wind has combed all of it across to his left, where it leaves him
	for i in 5: var x := (i - 2) * 0.095; lock(h, [Vector3(x, 0.3, 0.2), Vector3(x * 1.04, 0.16, 0.268), Vector3(x * 1.08 - 0.02, 0.07, 0.285), Vector3(x * 1.1 - 0.07, 0.0 + 0.03 * (i % 2), 0.33)], [0.12, 0.13, 0.1, 0.0], 0.05, HAIR.darkened(0.08 * (i % 2)), Vector3(0, 0, 1))
	for i in 5:
		var y: float = [0.27, 0.36, 0.45, 0.525, 0.56][i]; var z := 0.018 * i; var e: float = [-0.36, -0.48, -0.42, -0.53, -0.4][i]; var d: float = [0.065, 0.12, 0.255, 0.32, 0.485][i]; var r: float = [0.235, 0.235, 0.235, 0.2, 0.11][i]
		dip(h, [Vector3(r, y - 0.05, 0.1), Vector3(r * 0.84, y, 0.24 + z), Vector3(0.03, lerpf(y, d, 0.1), 0.295 + z), Vector3(-0.1, lerpf(y, d, 0.34), 0.305 + z), Vector3(-0.235, lerpf(y, d, 0.7), 0.3 + z), Vector3(e, d, 0.33 + z)], [0.07, 0.14, 0.165, 0.16, 0.12, 0.0], 0.06, lit if i % 2 else HAIR, Vector3(0, 0.1, 1))
	for s in [-1.0, 1.0]:
		for q in [[0.47, 0.43, 0.14, 0.47], [0.37, 0.27, 0.14, 0.42], [0.27, 0.11, 0.12, 0.36]]:
			var d: float = q[1]; dip(h, [Vector3(s * 0.2, q[0], -0.14), Vector3(s * 0.25, lerpf(q[0], d, 0.2), -0.03), Vector3(s * 0.268, lerpf(q[0], d, 0.6), 0.13), Vector3(s * 0.28 - 0.02, d + 0.005, 0.26), Vector3(s * 0.31 - 0.11, d + 0.01, q[3])], [0.08, q[2], q[2], q[2] * 0.7, 0.0], 0.05, lit if q[0] != 0.37 else HAIR, Vector3(s, 0.2, 0))
		lock(h, [Vector3(s * 0.2, 0.42, -0.17), Vector3(s * 0.232, 0.3, -0.165), Vector3(s * 0.232, 0.19, -0.145), Vector3(s * 0.222, 0.075, -0.15)], [0.08, 0.085, 0.07, 0.0], 0.04, HAIR, Vector3(s, 0, -0.3))
	# the ones that did not want to come along
	for q in [[0.06, 0.13, 0.31, 0.075], [0.0, 0.045, 0.335, 0.06], [-0.09, -0.15, 0.345, 0.06], [0.14, 0.205, 0.275, 0.06]]: lock(h, [Vector3(q[0], 0.44, -0.215), Vector3(lerpf(q[0], q[1], 0.5), 0.41, -0.255), Vector3(q[1], q[2], -0.232)], [q[3] * 0.8, q[3], 0.0], 0.03, HAIR, Vector3(0, 0.1, -1))
	# goggles. At that speed there are flies
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.03, 0.475, -0.285), Vector3(s * 0.17, 0.47, -0.285), Vector3(s * 0.262, 0.44, -0.18), Vector3(s * 0.292, 0.4, 0.0), Vector3(s * 0.29, 0.37, 0.12)], [0.05], 0.03, TEAL, Vector3(s * 0.8, 0.2, -1))
	for s in [-1.0, 1.0]:
		h.at(Vector3(s * 0.092, 0.485, -0.305), Vector3(PI * 0.5 + 0.35, -s * 0.16, 0)); h.cyl(Vector3.ZERO, 0.086, 0.086, 0.06, DARK, 8); h.cyl(Vector3(0, -0.032, 0), 0.07, 0.07, 0.014, ORANGE, 8); h.cyl(Vector3(0, -0.028, 0), 0.08, 0.08, 0.014, STEEL, 8); h.box(Vector3(-0.02, -0.042, -0.018), Vector3(0.05, 0.006, 0.018), Color("ffd9a8")); h.at()

func _stamp(k: Mk, p: Vector3, roll: float, i: int) -> void:
	## From everywhere he has been, which was before anybody else.
	var z := signf(p.z); k.at(p, Vector3(0, 0, roll)); k.box(Vector3.ZERO, Vector3(0.1, 0.082, 0.012), BONE); k.box(Vector3(0, 0, z * 0.004), Vector3(0.078, 0.06, 0.012), [ORANGE, Color("4f8fe0"), GOLD, Color("e86a90"), Color("8a6ad8")][i % 5]); k.at()
	match i % 5:
		0: star(k, p + Vector3(0, 0, z * 0.01), 0.026, BONE, Vector3(0, 0, roll), 0.014)
		1: k.at(p + Vector3(0, 0, z * 0.01), Vector3(0, 0, roll)); k.box(Vector3.ZERO, Vector3(0.05, 0.022, 0.014), BONE, 0.3); k.at()
		2: k.at(p + Vector3(0, 0, z * 0.01), Vector3(0, 0, roll)); k.box(Vector3(0, -0.008, 0), Vector3(0.032, 0.024, 0.014), ORANGE); k.box(Vector3(0, 0.012, 0), Vector3(0.045, 0.018, 0.014), DARK, 0.2); k.at()
		3: heart(k, p + Vector3(0, 0, z * 0.01), 0.04, BONE, Vector3(0, 0, roll), 0.014)
		4: moon(k, p + Vector3(0, 0, z * 0.01), 0.022, GOLD, Vector3(0, 0, roll), 0.014)

func _jacket() -> void:
	# dark like everywhere he gets to before the lights are on, with one side that somebody can see him by
	var b: Mk = m.body; torso(NIGHT, DARK, 0.9, 0.54)
	for z in [-1.0, 1.0]: slab(b, PackedVector2Array([Vector2(-0.125, 0.25), Vector2(0.02, 0.25), Vector2(0.13, -0.25), Vector2(-0.14, -0.25)]), Vector3(-0.125, 0.33, z * 0.165), Vector3.ZERO, 0.04, TEAL)
	b.box(Vector3(-0.262, 0.32, 0), Vector3(0.03, 0.5, 0.3), TEAL.darkened(0.1)); rod(b, Vector3(-0.11, 0.6, -0.19), Vector3(0.01, 0.07, -0.192), 0.012, STEEL, 4); b.box(Vector3(-0.03, 0.235, -0.2), Vector3(0.03, 0.055, 0.02), ORANGE)
	b.box(Vector3(0.15, 0.2, -0.172), Vector3(0.13, 0.022, 0.02), STEEL); b.box(Vector3(0.095, 0.18, -0.182), Vector3(0.022, 0.04, 0.02), ORANGE)
	b.box(Vector3(0, 0.03, 0), Vector3(0.565, 0.085, 0.365), DARK); b.box(Vector3(0, 0.033, 0), Vector3(0.57, 0.024, 0.37), SLATE); b.box(Vector3(0.03, -0.035, 0), Vector3(0.5, 0.05, 0.33), ORANGE.darkened(0.12)); b.box(Vector3(0.0, -0.035, -0.17), Vector3(0.08, 0.06, 0.02), STEEL)
	# the strap, front and back
	for z in [-1.0, 1.0]:
		var p0 := Vector3(0.14, 0.545, z * 0.19); var p1 := Vector3(-0.25, 0.05, z * 0.205); lock(b, [p0, p0.lerp(p1, 0.5), p1], [0.12], 0.025, DARK.lightened(0.03), Vector3(0, 0, z))
		for i in 4: _stamp(b, p0.lerp(p1, ([0.22, 0.42, 0.62, 0.82] if z < 0.0 else [0.5, 0.67, 0.84, 0.84])[i]) + Vector3(0, 0, z * 0.018), 0.93 - PI * 0.5 + [0.1, -0.12, 0.06, -0.08][i], i + (0 if z < 0.0 else 2))
	b.box(Vector3(-0.27, 0.05, 0), Vector3(0.03, 0.09, 0.42), DARK); b.box(Vector3(0.18, 0.605, 0), Vector3(0.11, 0.03, 0.2), DARK)
	# five to six, and he is already there
	b.at(Vector3(0.15, 0.37, 0.185), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.115, 0.115, 0.03, BONE, 12); b.cyl(Vector3(0, 0.01, 0), 0.095, 0.095, 0.03, DARK, 12); b.at()
	for i in 12: var a := i * TAU / 12.0; if i % 3 == 0: b.box(Vector3(0.15 + sin(a) * 0.076, 0.37 + cos(a) * 0.076, 0.212), Vector3(0.018, 0.018, 0.01), BONE)
	for q in [[-TAU / 12.0, 0.085, 0.018], [PI - 0.04, 0.06, 0.024]]: b.at(Vector3(0.15, 0.37, 0.214), Vector3(0, 0, -q[0])); b.box(Vector3(0, q[1] * 0.45, 0), Vector3(q[2], q[1], 0.012), G())
	b.at(); word(b, "EARLY", Vector3(0.118, 0.17, 0.188), 0.0125, BONE, Vector3.ZERO)
	# the small one
	var k := Mk.new(); var old := Color("cba06a"); k.at(Vector3(0, -0.085, -0.075), Vector3(0, 0.14, 0.05)); k.box(Vector3.ZERO, Vector3(0.15, 0.13, 0.12), old); k.box(Vector3(0, 0.03, 0), Vector3(0.153, 0.011, 0.123), G()); k.box(Vector3.ZERO, Vector3(0.155, 0.018, 0.125), BONE); k.box(Vector3.ZERO, Vector3(0.02, 0.134, 0.125), BONE); k.box(Vector3(0.045, -0.036, -0.061), Vector3(0.042, 0.03, 0.006), WHITE); k.at()
	rod(k, Vector3(-0.03, 0.01, 0.0), Vector3(0, -0.02, -0.07), 0.008, BONE, 4); rod(k, Vector3(0.03, 0.01, 0.0), Vector3(0, -0.02, -0.07), 0.008, BONE, 4); bow(k, Vector3(0, -0.012, -0.085), 0.115, ORANGE, Vector3(0.15, 0, 0), ORANGE.darkened(0.2), false); hang("small", k, Vector3(-0.185, 0.07, -0.205), "body", {"front": true, "free": 0.07, "lift": 0.5, "soft": 1.4})

func _arms() -> void:
	arm("r", TEAL, NIGHT, DARK, DARK, 1.06, 1.08); arm("l", NIGHT, skin, DARK, DARK, 1.06, 0.92); var a: Mk = m.armr; var l: Mk = m.arml
	a.box(Vector3(0, -0.28, 0), Vector3(0.2, 0.05, 0.21), BONE); a.box(Vector3(0, -0.325, 0), Vector3(0.195, 0.035, 0.205), ORANGE); for i in 3: lock(a, [Vector3(0.1, -0.16 - i * 0.03, -0.05), Vector3(0.108, -0.14 - i * 0.03, 0.01), Vector3(0.1, -0.08 - i * 0.035, 0.075 - i * 0.02)], [0.03, 0.045, 0.0], 0.02, BONE, Vector3(1, 0, 0))
	l.box(Vector3(0, -0.325, 0), Vector3(0.205, 0.085, 0.215), TEAL); l.box(Vector3(0, -0.055, 0), Vector3(0.205, 0.03, 0.215), SLATE)
	# one says now, the other says now too, and they do not agree
	var f: Mk = m.forel; for i in 2:
		var y := -0.085 - i * 0.075; f.box(Vector3(0, y, 0), Vector3(0.152, 0.04, 0.162), [ORANGE, STEEL][i])
		for q in [Vector3(0, 0, -0.085), Vector3(-0.08, 0, 0)]: f.at(Vector3(0, y, 0) + q, Vector3(PI * 0.5, 0, 0) if q.z else Vector3(0, 0, PI * 0.5)); f.cyl(Vector3.ZERO, 0.036, 0.036, 0.02, DARK, 8); f.cyl(Vector3.ZERO, 0.027, 0.027, 0.026, BONE if i else G(), 8); f.at()
	for s in ["l", "r"]: var g: Mk = m["fore" + s]; g.box(Vector3(0, -0.368, 0), Vector3(0.142, 0.056, 0.162), skin); g.box(Vector3(-0.072 if s == "l" else 0.072, -0.3, 0), Vector3(0.01, 0.045, 0.1), TEAL); for i in 3: g.box(Vector3(0, -0.37, -0.04 + i * 0.04), Vector3(0.144, 0.054, 0.006), skin.darkened(0.25))

func _scarf() -> void:
	var b: Mk = m.body; b.at(Vector3(0, 0.625, 0.01), Vector3(-0.16, 0, 0.04)); b.torus(Vector3.ZERO, 0.205, 0.07, TEAL, 10, 6); b.at(Vector3(0, 0.575, -0.03), Vector3(-0.3, 0, -0.1)); b.torus(Vector3.ZERO, 0.2, 0.062, TEAL.darkened(0.14), 10, 6); b.at()
	for t in 2:
		var on := "body"; var at := Vector3([-0.2, 0.15][t], [0.655, 0.665][t], [0.17, 0.19][t])
		for i in 3:
			var k := Mk.new(); var n: float = [0.46, 0.46, 0.46][i]; var w: float = [0.13, 0.17, 0.21, 0.25][i]; var v: float = [0.17, 0.21, 0.25][i]; var c := TEAL if t == 0 else TEAL.darkened(0.12)
			lock(k, [Vector3(0, 0.02, 0), Vector3(0, -n * 0.5, 0.03), Vector3(0, -n, 0)], [w, (w + v) * 0.5, v], 0.045, c, Vector3([0.45, -0.45][t], 0, 1))
			if i == 2: for q in [[0.17, 0.05, BONE, 0.24], [0.27, 0.09, ORANGE, 0.25], [0.36, 0.03, BONE, 0.256]]: lock(k, [Vector3(0, -q[0], 0.03 * (1.0 - absf(q[0] - 0.23) / 0.23)), Vector3(0, -q[0] - q[1], 0.03 * (1.0 - absf(q[0] + q[1] - 0.23) / 0.23))], [q[3]], 0.058, q[2], Vector3([0.45, -0.45][t], 0, 1))
			if i == 2: k.at(Vector3.ZERO, Vector3(0, [0.42, -0.42][t], 0)); for j in 7: k.box(Vector3(-0.105 + j * 0.035, -n - 0.025, 0), Vector3(0.018, 0.07, 0.024), BONE if j % 2 else c)
			var me := "scarf%d%d" % [t, i]; hang(me, k, at, on, {"lift": [0.6, 0.22, 0.2][i], "free": [0.06, 0.1, 0.13][i], "side": [0.8, 0.5, 0.4][i], "turn": Vector3([-0.9 - 0.25 * t, 0.16, 0.14][i], 0, [[-0.8, 0.18, 0.14], [0.88, -0.24, -0.22]][t][i])}); on = me; at = Vector3(0, -n, 0)

func _skates() -> void:
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var g: Mk = m["leg" + s]; var f: Mk = m["shin" + s]
		g.box(Vector3(0, -0.2, 0), Vector3(0.2, 0.42, 0.22), SLATE); g.box(Vector3(x * 0.1, -0.14, 0), Vector3(0.012, 0.28, 0.05), TEAL if s == "l" else ORANGE); g.box(Vector3(0, -0.33, 0), Vector3(0.21, 0.035, 0.23), DARK)
		if s == "r":      # letters. Nobody has written any since, so these will have to last
			g.box(Vector3(0, -0.215, 0), Vector3(0.212, 0.03, 0.232), DARK); g.at(Vector3(0.02, -0.19, -0.125), Vector3(0, 0, -0.05)); g.box(Vector3(0, -0.03, 0), Vector3(0.15, 0.12, 0.05), TEAL); g.box(Vector3(0, 0.0, -0.005), Vector3(0.158, 0.05, 0.056), TEAL.darkened(0.2)); g.box(Vector3(0, -0.02, -0.03), Vector3(0.03, 0.03, 0.014), ORANGE)
			g.at(Vector3(0.0, -0.12, -0.12), Vector3(0, 0, 0.16)); g.box(Vector3.ZERO, Vector3(0.1, 0.09, 0.016), BONE); g.box(Vector3(0.03, 0.022, -0.006), Vector3(0.024, 0.026, 0.01), ORANGE); g.at(Vector3(0.05, -0.125, -0.112), Vector3(0, 0, -0.22)); g.box(Vector3.ZERO, Vector3(0.08, 0.08, 0.014), Color("e86a90")); g.at()
		f.box(Vector3(0, -0.1, 0), Vector3(0.175, 0.22, 0.195), SLATE.darkened(0.14))
		f.at(Vector3(0, 0.0, -0.115), Vector3(0.1, 0, 0)); f.box(Vector3.ZERO, Vector3(0.18, 0.15, 0.06), DARK, 0.85); f.box(Vector3(0, 0.0, -0.03), Vector3(0.125, 0.09, 0.03), BONE, 0.8); f.at()
		# boots
		f.box(Vector3(0, -0.245, 0.005), Vector3(0.2, 0.15, 0.225), BONE); f.box(Vector3(0, -0.175, 0.005), Vector3(0.215, 0.04, 0.24), TEAL); f.box(Vector3(0, -0.34, -0.045), Vector3(0.2, 0.09, 0.33), BONE); f.box(Vector3(0, -0.345, -0.19), Vector3(0.206, 0.085, 0.05), TEAL); f.box(Vector3(0, -0.28, 0.115), Vector3(0.14, 0.17, 0.02), TEAL)
		f.box(Vector3(0, -0.262, -0.112), Vector3(0.13, 0.13, 0.02), BONE.darkened(0.25)); for i in 3: f.box(Vector3(0, -0.215 - i * 0.045, -0.122), Vector3(0.14, 0.018, 0.016), ORANGE)
		f.box(Vector3(0, -0.392, -0.04), Vector3(0.18, 0.024, 0.35), DARK); f.box(Vector3(0, -0.412, -0.05), Vector3(0.06, 0.05, 0.28), STEEL); f.box(Vector3(0, -0.425, 0.13), Vector3(0.07, 0.06, 0.04), ORANGE)
		for i in 4: f.at(Vector3(0, -0.43, -0.185 + i * 0.09), Vector3(0, 0, PI * 0.5)); f.cyl(Vector3.ZERO, 0.041, 0.041, 0.085, G(), 8); f.cyl(Vector3.ZERO, 0.022, 0.022, 0.094, DARK, 6); f.at()
		# they were on the boots when he found them. Somebody wanted them delivered, he was early, and there was nobody there
		var w := Mk.new(); for i in 4: var v: Vector3 = [Vector3(0.15, 0.29, 0.14), Vector3(0.2, 0.19, 0.17), Vector3(0.2, 0.09, 0.18), Vector3(0.15, 0.0, 0.16)][i] * Vector3(x, 1, 1); dip(w, [Vector3(0, -0.022 * i, 0), v * 0.4 + Vector3(0, -0.02, 0), v * 0.74, v * 1.08 + Vector3(0, 0.03, 0)], [0.05, 0.09, 0.095, 0.0], 0.028, FEATHER.lightened(0.08 * (i % 2)), Vector3(x * 0.7, 0, -1), 1, PALE)
		beat("wing" + s, w, Vector3(x * 0.108, -0.235, 0.03), "shin" + s, {"axis": Vector3(0, 1, 0.3).normalized(), "by": x * 0.3, "hz": 5.0, "run": 1.2})
