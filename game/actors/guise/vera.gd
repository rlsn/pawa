extends Guise
## VERA, THE FINE PRINT. A contract, and a well-dressed one: wings of written pages with their tips dipped in ink, a skirt of pages with one corner folded
## for whoever reads on, a seal, a bookmark nobody has ever moved, and instead of a halo a little star that says there is more about her further down.

const HAIR := Color("c9ad6c"); const DARK := Color("967440"); const LIGHT := Color("dcc690"); const SUIT := Color("3c4273"); const DEEP := Color("2b2f56"); const PAGE := Color("e9d6b0"); const OLD := Color("cfb588"); const WAX := Color("d8353f"); const TEXT := Color("7a7294"); const SHIRT := Color("a9aed2"); const INKY := Color("2a3a9a"); const LEAF := Color("bf9c6a"); const YOUNG := Color("d4b886")

func wear() -> void:
	glow = Color("ffd9a0"); skin = Color("ffe4d2"); open = 0.9; high = 2.72; _face(); _hair(); _suit(); _skirt(); _wings(); _rest()

func _face() -> void:
	skull(); gaze({"tall": 0.16, "wide": 0.118, "tilt": 0.02, "y": 0.226, "lash": Color("2c2346"), "light": [Color("1c2a78"), Color("2a44b4"), Color("3f6bf0"), Color("7fa8ff")]}); mouth("smirk", Color("a84048")); blush(Color("ff7a80"))
	var h: Mk = m.head; for q in [[-0.1, 0.362, 0.16], [0.1, 0.332, 0.02]]: h.at(Vector3(q[0], q[1], -0.2), Vector3(0, 0, q[2])); h.box(Vector3.ZERO, Vector3(0.09, 0.017, 0.02), DARK.darkened(0.35))
	for s in [-1.0, 1.0]:
		for i in 3: h.at(Vector3(s * (0.127 + i * 0.02), 0.116, -0.206), Vector3(0, 0, -0.5)); h.box(Vector3.ZERO, Vector3(0.007, 0.026, 0.008), Color("e0505a"))
		# half-moons, low on the nose, for reading people over the top of them
		h.at(); var c := Vector3(s * 0.088, 0.148, -0.252); rod(h, c + Vector3(-0.056, 0, 0), c + Vector3(0.056, 0, 0), 0.0055, GOLD, 4)
		for i in 6: var a := PI + i * PI / 6.0; var b := PI + (i + 1) * PI / 6.0; rod(h, c + Vector3(cos(a) * 0.056, sin(a) * 0.046, 0), c + Vector3(cos(b) * 0.056, sin(b) * 0.046, 0), 0.0055, GOLD, 4)
		rod(h, c + Vector3(s * 0.056, 0, 0), Vector3(s * 0.215, 0.19, -0.1), 0.0055, GOLD, 4); rod(h, Vector3(0, 0.15, -0.252), c + Vector3(-s * 0.056, 0, 0), 0.0055, GOLD, 4)
		for i in 7: var u := i / 6.0; h.ball(Vector3(s * (0.262 + 0.012 * sin(u * PI)), 0.165 - 0.13 * sin(u * PI), lerpf(-0.1, 0.12, u)), Vector3.ONE * 0.0095, GOLD, 4, 3)
	h.at()

func _hair() -> void:
	# strict, except for two locks that have been rolled up for too long
	var h: Mk = m.head; cap(HAIR, 0.17); nape(HAIR, 0.05, 0.07); sides(HAIR, 0.06, -0.16, 0.042)
	for q in [[0.15, 0.205, 0.24, 0.12], [-0.155, -0.21, 0.27, 0.1]]: fringe(DARK, [q])
	for q in [[-0.105, -0.18, 0.325, 0.1, 0], [-0.07, -0.11, 0.362, 0.1, 1], [-0.02, -0.01, 0.376, 0.11, 0], [0.03, 0.08, 0.35, 0.12, 1], [0.08, 0.17, 0.312, 0.12, 0]]: lock(h, [Vector3(-0.06 + q[0] * 0.3, 0.52, -0.1), Vector3(lerpf(-0.06, q[0], 0.7), 0.475, -0.205), Vector3(lerpf(q[0], q[1], 0.6), 0.412, -0.243), Vector3(q[1], q[2], -0.226)], [0.05, q[3], q[3] * 0.9, 0.015], 0.04, LIGHT if q[4] else HAIR, Vector3(0, 0.3, -1))
	for s in [-1.0, 1.0]:
		for i in 4: lock(h, [Vector3(s * 0.232, 0.45 - i * 0.095, -0.17), Vector3(s * 0.25, 0.42 - i * 0.092, -0.03), Vector3(s * 0.248, 0.31 - i * 0.055, 0.12), Vector3(s * 0.2, 0.215 - i * 0.02, 0.24), Vector3(s * 0.1, 0.17, 0.28)], [0.11, 0.13, 0.11, 0.075, 0.03], 0.045, HAIR.darkened(0.08 * (i % 2)), Vector3(s, 0.1, 0.1))      # combed back into the knot
		var k := Mk.new(); var way := [Vector3(0, 0, 0), Vector3(s * 0.032, -0.12, -0.02), Vector3(s * 0.03, -0.28, -0.03), Vector3(s * 0.01, -0.42, -0.03)]
		for i in 9: var a := -0.2 + i * 0.72; var r := 0.085 - i * 0.0075; way.append(Vector3(s * (0.09 - cos(a) * r), -0.47 - sin(a) * r, -0.03 - i * 0.002))
		lock(k, way, [0.05, 0.085, 0.085, 0.08, 0.075, 0.07, 0.068, 0.064, 0.06, 0.056, 0.05, 0.045, 0.04], 0.03, HAIR, Vector3(s, 0, -0.35), LIGHT)
		lock(k, [Vector3(s * 0.01, 0.01, 0.03), Vector3(s * 0.05, -0.12, 0.018), Vector3(s * 0.045, -0.26, 0.01), Vector3(s * 0.025, -0.36, 0.0)], [0.05, 0.075, 0.06, 0.0], 0.026, DARK, Vector3(s, 0, -0.35))
		hang("curl" + ("l" if s < 0 else "r"), k, Vector3(s * 0.208, 0.4, -0.19), "head", {"front": true, "free": 0.05, "lift": 0.5, "soft": 1.5})
	for i in 7: var x := (i - 3) * 0.07; lock(h, [Vector3(x * 0.8, 0.515, 0.12), Vector3(x, 0.45, 0.242), Vector3(x * 0.95, 0.33, 0.26), Vector3(x * 0.55, 0.22, 0.28)], [0.06, 0.076, 0.072, 0.05], 0.032, [DARK, HAIR, LIGHT, HAIR, LIGHT, HAIR, DARK][i], Vector3(x * 0.5, 0.2, 1))
	for i in 4: var x := (i - 1.5) * 0.1; lock(h, [Vector3(x * 1.05, 0.03 + 0.012 * (i % 2), 0.235), Vector3(x * 0.95, 0.09, 0.262), Vector3(x * 0.6, 0.15, 0.28)], [0.06, 0.1, 0.06], 0.03, DARK if i % 2 else HAIR, Vector3(0, 0, 1))      # from the neck upwards
	# the knot: one long strand, rolled up like a contract, and sealed
	h.ball(Vector3(0, 0.15, 0.29), Vector3(0.155, 0.14, 0.1), DARK, 8, 5)
	for t in 2:
		var way := []; var wide := []; for i in 13: var a := i * 0.7 + t * PI; var r := lerpf(0.128, 0.03, i / 12.0); way.append(Vector3(cos(a) * r, 0.15 + sin(a) * r * 0.93, 0.33 + 0.052 * i / 12.0)); wide.append(lerpf(0.06, 0.036, i / 12.0))
		lock(h, way, wide, 0.05, [LIGHT, DARK][t], Vector3(0, 0, 1))
	_seal(h, Vector3(0, 0.15, 0.405), 0.036, 1.0)
	# and the quill it is pinned up with. She only ever needs one
	rod(h, Vector3(-0.235, 0.235, 0.335), Vector3(0.2, 0.09, 0.335), 0.011, SUIT); rod(h, Vector3(-0.285, 0.252, 0.335), Vector3(-0.235, 0.235, 0.335), 0.016, GOLD, 4); lock(h, [Vector3(0.14, 0.112, 0.335), Vector3(0.22, 0.085, 0.335), Vector3(0.31, 0.035, 0.325), Vector3(0.375, -0.06, 0.31)], [0.03, 0.09, 0.085, 0.0], 0.014, PAGE, Vector3(0, 0, 1), SUIT)

static func _seal(k: Mk, p: Vector3, r: float, way: float) -> void:
	## Red wax with a little star in it. way: 1 looks back, -1 forward.
	k.at(p, Vector3(PI * 0.5, 0, 0)); k.cyl(Vector3.ZERO, r, r, 0.024, WAX, 9); k.at(); for i in 3: k.at(p + Vector3(0, 0, 0.013 * way), Vector3(0, 0, i * PI / 3.0)); k.box(Vector3.ZERO, Vector3(r * 0.24, r * 1.25, 0.008), Color("ff9a90"))
	k.at()

static func _print(k: Mk, a: Vector3, b: Vector3, d: Vector3, e: Vector3, rows: int, out: Vector3, c := TEXT, seed := 0, edge := 0.13) -> void:
	## What is written between a and b at the top and e and d at the bottom. Please read it.
	for i in rows:
		var v := (i + 0.3) / rows; var w := (i + 0.56) / rows; var far: float = edge + (1.0 - edge * 2.0) * [1.0, 0.86, 0.95, 0.55][(i + seed) % 4]; var n := out.normalized() * 0.006
		four(k, a.lerp(e, v).lerp(b.lerp(d, v), edge) + n, a.lerp(e, v).lerp(b.lerp(d, v), far) + n, a.lerp(e, w).lerp(b.lerp(d, w), far) + n, a.lerp(e, w).lerp(b.lerp(d, w), edge) + n, c, out)

func _suit() -> void:
	var b: Mk = m.body; b.box(Vector3(0, 0.335, 0), Vector3(0.5, 0.55, 0.34), SUIT, 0.92); b.box(Vector3(0, 0.0, 0), Vector3(0.38, 0.14, 0.27), DEEP); b.box(Vector3(0, 0.45, -0.166), Vector3(0.17, 0.32, 0.02), SHIRT, 1.3); for i in 3: b.ball(Vector3(0, 0.47 - i * 0.075, -0.18), Vector3.ONE * 0.012, GOLD, 4, 3)
	for s in [-1.0, 1.0]:
		var l := [Vector3(s * 0.055, 0.615, -0.178), Vector3(s * 0.2, 0.6, -0.178), Vector3(s * 0.19, 0.42, -0.198), Vector3(s * 0.02, 0.24, -0.2)]; four(b, l[0], l[1], l[2], l[3], PAGE, Vector3.FORWARD); four(b, l[1], l[1] + Vector3(0, 0, 0.03), l[2] + Vector3(0, 0, 0.03), l[2], OLD, Vector3(s, 0, 0)); four(b, l[2], l[2] + Vector3(0, 0, 0.03), l[3] + Vector3(0, 0, 0.03), l[3], OLD, Vector3(s, -1, 0))
		for i in 7: var u := 0.1 + i * 0.125; var p: Vector3 = l[0].lerp(l[3], u); var w: float = lerpf(0.11, 0.135, u) if u < 0.5 else lerpf(0.135, 0.02, (u - 0.5) * 2.0); b.box(p + Vector3(s * (w * 0.5 + 0.022), 0, -0.004), Vector3(w, 0.011, 0.008), TEXT)
		b.at(Vector3(s * 0.055, 0.63, -0.14), Vector3(0.4, 0, s * 0.35)); b.box(Vector3.ZERO, Vector3(0.12, 0.085, 0.03), SHIRT.lightened(0.25)); b.at()
		b.at(Vector3(s * 0.29, 0.595, 0), Vector3(0, 0, -s * 0.14)); b.box(Vector3.ZERO, Vector3(0.17, 0.07, 0.24), SUIT.lightened(0.05)); b.at()
		for i in 2: b.ball(Vector3(s * 0.075, 0.18 - i * 0.085, -0.175), Vector3(0.02, 0.02, 0.014), GOLD, 6, 4)
		lock(b, [Vector3(0, 0.575, -0.19), Vector3(s * 0.05, 0.53, -0.2), Vector3(s * 0.045, 0.44, -0.205)], [0.03, 0.05, 0.03], 0.014, DEEP, Vector3(0, 0, -1)); lock(b, [Vector3(0, 0.58, -0.195), Vector3(s * 0.06, 0.61, -0.215), Vector3(s * 0.1, 0.575, -0.205)], [0.03, 0.065, 0.05], 0.03, DEEP, Vector3(0, 0, -1))
	b.ball(Vector3(0, 0.58, -0.21), Vector3.ONE * 0.025, GOLD, 6, 4); b.box(Vector3(0, 0.64, 0.05), Vector3(0.28, 0.08, 0.24), SHIRT.lightened(0.25))
	# sealed
	b.at(Vector3(-0.15, 0.45, -0.212), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.066, 0.06, 0.03, WAX, 9); b.cyl(Vector3(0, -0.018, 0), 0.04, 0.046, 0.01, WAX.darkened(0.22), 9); b.at()
	for i in 3: b.at(Vector3(-0.15, 0.45, -0.236), Vector3(0, 0, i * PI / 3.0)); b.box(Vector3.ZERO, Vector3(0.012, 0.055, 0.01), Color("ff8a80"))
	b.at(); for q in [[-0.175, -0.2], [-0.125, 0.14]]: lock(b, [Vector3(-0.15, 0.42, -0.2), Vector3(q[0], 0.35, -0.208), Vector3(q[0] + q[1] * 0.1, 0.27, -0.205)], [0.035, 0.045, 0.04], 0.01, WAX.darkened(0.1), Vector3(0, 0, -1))
	arms(SUIT, SUIT.lightened(0.05), PAGE, Color("e9dfe4")); legs(Color("3a3f6c"), Color("3a3f6c"), DEEP, WAX)
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var f: Mk = m["fore" + s]; f.box(Vector3(0, -0.2, 0), Vector3(0.165, 0.04, 0.175), DEEP); f.ball(Vector3(x * 0.088, -0.24, 0), Vector3.ONE * 0.018, GOLD, 5, 3); for i in 2: m["arm" + s].box(Vector3(x * 0.088, -0.06 - i * 0.03, 0), Vector3(0.016, 0.012, 0.12 - i * 0.04), PAGE)
		var g: Mk = m["leg" + s]; var t: Mk = m["shin" + s]; for i in 3: g.box(Vector3(x * 0.101, -0.13 - i * 0.1, 0), Vector3(0.008, 0.055 - 0.02 * (i % 2), 0.02), OLD); t.box(Vector3(x * 0.086, -0.04 - i * 0.1, 0), Vector3(0.008, 0.05 - 0.02 * (i % 3), 0.02), OLD)
		t.box(Vector3(0, -0.335, 0), Vector3(0.185, 0.03, 0.205), GOLD); t.box(Vector3(0, -0.405, -0.2), Vector3(0.205, 0.125, 0.06), PAGE, 0.9); t.box(Vector3(0, -0.34, -0.1), Vector3(0.1, 0.03, 0.12), DEEP)
	m.forer.box(Vector3(-0.035, -0.375, -0.055), Vector3(0.055, 0.05, 0.06), SUIT.darkened(0.25))      # she signs everything herself

func _skirt() -> void:
	# pages and pages. What is in front goes up with her knees
	var b: Mk = m.body; skirt(0.03, 0.33, 0.25, 0.35, DEEP, SUIT, 12); var n := 10; var lap := {}; for q in extra: if q[0] in ["skirtl", "skirtr"]: lap[q[0]] = q[1]
	for q in loose: if q.part in lap: q.much = 0.7
	for tier in 2:
		for i in n:
			var a := (i + 0.5 * tier) * TAU / n + 0.314; a = wrapf(a, -PI, PI); var w := 0.36 if tier == 0 else 0.32; var top := 0.262 + 0.01 * (i % 2) + 0.012 * tier; var hem := (0.425 if tier == 0 else 0.385) + 0.014 * (i % 2); var low := -0.375 if tier == 0 else -0.19
			var c: Color = (PAGE if i % 2 else PAGE.darkened(0.06)) if tier else (OLD if i % 2 else OLD.lightened(0.18)); var halves := [[-1.0, 1.0]] if absf(a) > 0.1 else [[-1.0, 0.0], [0.0, 1.0]]
			for f in halves:
				var front := absf(a) < 1.1; var side: float = a + f[0] + f[1]; var k: Mk = lap["skirtl" if side < 0.0 else "skirtr"] if front else b; var up := Vector3(0, -0.03 if front else 0.0, 0)
				var at := func(t: float, r: float, y: float) -> Vector3: return Vector3(sin(t) * r, y, -cos(t) * r * 0.74) + up
				var p: Vector3 = at.call(a + w * 0.95 * f[0], top, 0.045); var q: Vector3 = at.call(a + w * 0.95 * f[1], top, 0.045); var r: Vector3 = at.call(a + w * f[1], hem, low); var t: Vector3 = at.call(a + w * f[0], hem, low); var o := Vector3(sin(a), 0.25, -cos(a))
				if tier == 0 and i == 0:      # somebody has folded down a corner. She has never found out who
					var x := r.lerp(t, 0.36); var y := r.lerp(q, 0.24); four(k, p, q, y, t, c, o); three(k, y, x, t, c, o); three(k, y + o * 0.014, x + o * 0.014, x.lerp(y, 0.5) + (x.lerp(y, 0.5) - r) * 0.85 + o * 0.02, WAX, o)
				else: four(k, p, q, r, t, c, o)
				four(k, p - o * 0.004, q - o * 0.004, r - o * 0.004, t - o * 0.004, OLD.darkened(0.25), -o); _print(k, p.lerp(t, 0.5 if tier == 0 else 0.3), q.lerp(r, 0.5 if tier == 0 else 0.3), r.lerp(q, 0.08), t.lerp(p, 0.08), 4 if tier == 0 else 3, o, WAX if (i + tier * 3) % 7 == 4 else TEXT, i, 0.16)
	b.box(Vector3(0, 0.045, 0), Vector3(0.53, 0.05, 0.37), DEEP); b.box(Vector3(0, 0.045, -0.188), Vector3(0.08, 0.06, 0.02), GOLD)

static func _feather(k: Mk, s: float, base: Vector2, turn: float, long: float, wide: float, z: float, c: Color, rows: int, o := {}) -> void:
	## A page of a wing: written on, and the end of it has been in the ink. droop: how far it bends down on the way. dip: no ink on the short ones. one: nobody sees the other side.
	var dip: bool = o.get("dip", true); var droop: float = o.get("droop", 0.35); var l := []; var p := Vector3(base.x * s, base.y, z); var at := [0.0, 0.22, 0.5, 0.76, 0.795, 0.9, 1.0] if dip else [0.0, 0.3, 0.72, 1.0]; var fat := [0.22, 0.42, 0.5, 0.5, 0.48, 0.3, 0.02] if dip else [0.25, 0.46, 0.5, 0.06]; var was := 0.0
	for i in at.size():
		var w: float = at[i]; var d := turn - droop * w * w; p += Vector3(cos(d) * s, sin(d), 0.1 * w) * long * (w - was); was = w; var v := Vector3(-sin(d) * s, cos(d), 0); l.append([p + v * wide * fat[i], p - v * wide * fat[i]])
	var n := l.size() - 1
	for d in [o.get("look", Vector3.FORWARD)] if o.get("one", false) else [Vector3.FORWARD, Vector3.BACK]:
		var h: Vector3 = d * 0.005; for i in n: four(k, l[i][0] + h, l[i][1] + h, l[i + 1][1] + h, l[i + 1][0] + h, (c if i < 3 else GOLD if i == 3 else SUIT) if dip else c, d)
		if rows > 0: _print(k, l[1][0], l[1][1], l[2][1], l[2][0], rows, d, o.get("ink", TEXT), rows + int(long * 53.0), 0.2); if dip: _print(k, l[2][0], l[2][1], l[3][1], l[3][0], rows - 1, d, o.get("ink", TEXT), rows + int(long * 31.0), 0.2)
func _wings() -> void:
	# they go up over her shoulders in an arch and come down beside her, and between them there is only her
	var bone := [Vector2(0.02, 0.0), Vector2(0.27, 0.3), Vector2(0.56, 0.5)]; var far := Vector2(0.36, 0.1)
	for s in [-1.0, 1.0]:
		var n := "l" if s < 0 else "r"; var w := Mk.new(); var x := Mk.new()
		for i in 6:
			var u := i / 5.0; var p: Vector2 = (bone[0] as Vector2).lerp(bone[1], minf(u * 2.0, 1.0)).lerp(bone[2], maxf(u * 2.0 - 1.0, 0.0))
			_feather(w, s, p, deg_to_rad(lerpf(-80, -58, u)), lerpf(0.42, 0.86, u), 0.17, 0.02 + 0.009 * i, LEAF.lightened(0.09 * (i % 2)), 4, {"droop": 0.25}); _feather(w, s, p + Vector2(0.0, 0.01), deg_to_rad(lerpf(-84, -62, u)), lerpf(0.26, 0.42, u), 0.15, -0.012 + 0.005 * i, YOUNG.darkened(0.06 * (i % 2)), 3, {"dip": false, "droop": 0.2, "one": true})
			_feather(w, s, p + Vector2(0.0, 0.02), deg_to_rad(lerpf(-84, -62, u)), lerpf(0.13, 0.2, u), 0.13, -0.034 + 0.004 * i, PAGE if i % 2 else PAGE.darkened(0.06), 0, {"dip": false, "droop": 0.1, "one": true})
		for i in 6:
			var u := i / 5.0; var p := far * u
			_feather(x, s, p, deg_to_rad(lerpf(-52, 34, u)), [0.92, 0.99, 1.02, 1.0, 0.92, 0.78][i], 0.17, 0.02 + 0.009 * i, LEAF.lightened(0.09 * (i % 2)), 4, {"droop": 0.45, "ink": WAX if i == 2 else TEXT}); _feather(x, s, p + Vector2(0.0, 0.01), deg_to_rad(lerpf(-56, 26, u)), lerpf(0.44, 0.36, u), 0.14, -0.012 + 0.005 * i, YOUNG.darkened(0.06 * (i % 2)), 3, {"dip": false, "droop": 0.3, "one": true})
			_feather(x, s, p + Vector2(0.0, 0.02), deg_to_rad(lerpf(-56, 20, u)), 0.2, 0.12, -0.034 + 0.004 * i, PAGE if i % 2 else PAGE.darkened(0.06), 0, {"dip": false, "droop": 0.2, "one": true})
		for i in 5:
			var u := i / 4.0; var p: Vector2 = (bone[0] as Vector2).lerp(bone[1], minf(u * 2.0, 1.0)).lerp(bone[2], maxf(u * 2.0 - 1.0, 0.0)); _feather(w, s, p, deg_to_rad(lerpf(-84, -62, u)), lerpf(0.2, 0.34, u), 0.18, 0.055 + 0.01 * i, YOUNG.darkened(0.06 * (i % 2)), 0 if i == 4 else 2, {"dip": false, "droop": 0.1, "one": true, "look": Vector3.BACK})
			p = far * u; _feather(x, s, p, deg_to_rad(lerpf(-56, 26, u)), 0.34, 0.16, 0.055 + 0.01 * i, YOUNG.darkened(0.06 * (i % 2)), 2, {"dip": false, "droop": 0.2, "one": true, "look": Vector3.BACK})
		for i in 2: rod(w, Vector3(bone[i].x * s, bone[i].y, 0.0), Vector3(bone[i + 1].x * s, bone[i + 1].y, 0.0), 0.034 - i * 0.006, PAGE, 6)
		rod(x, Vector3.ZERO, Vector3(s * far.x, far.y, 0.0), 0.024, PAGE, 6); w.ball(Vector3(bone[1].x * s, bone[1].y, 0.0), Vector3.ONE * 0.038, GOLD, 6, 4); x.ball(Vector3(s * far.x, far.y, 0.0), Vector3.ONE * 0.03, GOLD, 6, 4)
		_seal(x, Vector3(0, 0, -0.045), 0.045, -1.0); _seal(x, Vector3(0, 0, 0.1), 0.045, 1.0)
		beat("paper" + n, w, Vector3(s * 0.1, 0.28, 0.27), "body", {"axis": Vector3(0, 0, s), "by": 0.06, "hz": 1.7, "run": 1.2, "turn": Vector3(0, -s * 0.42, s * 0.02)}); beat("quill" + n, x, Vector3(bone[2].x * s, bone[2].y, 0.0), "paper" + n, {"axis": Vector3(0, s * 0.5, s).normalized(), "by": 0.08, "hz": 1.7, "run": 1.2, "ph": -0.9, "turn": Vector3(0, -s * 0.1, 0)})

func _rest() -> void:
	# * There is more about her further down.
	var k := Mk.new(); for i in 6: k.at(Vector3(0, 0, 0), Vector3(0, 0, i * PI / 3.0)); k.box(Vector3(0, 0.068, 0), Vector3(0.042, 0.13, 0.05), G(), 1.35); k.box(Vector3(0, 0.072, 0), Vector3(0.072, 0.162, 0.03), Color("e0962e"), 1.3)
	float_("star", k, Vector3(0.02, 0.76, 0.02), "head", {"bob": 0.03, "hz": 1.8, "turn": Vector3(0, 0, 0.22)})
	# the bookmark. It has been at page one for as long as anybody can remember
	var a := Mk.new(); lock(a, [Vector3(0, 0.05, 0), Vector3(0.01, -0.15, 0.03), Vector3(0, -0.42, 0.02)], [0.09, 0.1, 0.1], 0.014, WAX); hang("mark", a, Vector3(0.02, 0.05, 0.375), "head", {"lift": 0.9, "free": 0.05, "side": 1.2, "soft": 1.2})
	var d := Mk.new(); lock(d, [Vector3(0, 0.0, 0), Vector3(-0.01, -0.2, 0.01), Vector3(0, -0.36, 0.0)], [0.1, 0.1, 0.1], 0.014, WAX.darkened(0.08)); for s in [-1.0, 1.0]: three(d, Vector3(0, -0.36, 0.006), Vector3(s * 0.05, -0.36, 0.006), Vector3(s * 0.05, -0.43, 0.006), GOLD, Vector3.BACK); three(d, Vector3(0, -0.36, -0.006), Vector3(s * 0.05, -0.36, -0.006), Vector3(s * 0.05, -0.43, -0.006), GOLD, Vector3.FORWARD)
	hang("mark2", d, Vector3(0, -0.415, 0.02), "mark", {"lift": 0.5, "free": 0.09, "side": 1.0, "soft": 1.3})
	# and on the last page it says to turn her over
	var p := Mk.new(); var l := [Vector3(-0.19, 0, 0), Vector3(0.19, 0, 0), Vector3(0.23, -0.62, 0.03), Vector3(-0.23, -0.62, 0.03)]; four(p, l[0], l[1], l[2], l[3], PAGE, Vector3.BACK); four(p, l[0] - Vector3(0, 0, 0.012), l[1] - Vector3(0, 0, 0.012), l[2] - Vector3(0, 0, 0.012), l[3] - Vector3(0, 0, 0.012), OLD, Vector3.FORWARD); _print(p, l[0].lerp(l[3], 0.08), l[1].lerp(l[2], 0.08), l[1].lerp(l[2], 0.74), l[0].lerp(l[3], 0.74), 8, Vector3.BACK, TEXT, 1, 0.1); word(p, "PTO", Vector3(0.105, -0.535, 0.032), 0.015, WAX, Vector3.ZERO)
	hang("last", p, Vector3(0, 0.02, 0.24), "body", {"turn": Vector3(-0.2, 0, 0), "lift": 0.6, "free": 0.025, "side": 0.5})
