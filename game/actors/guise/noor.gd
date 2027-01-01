extends Guise
## NOOR, who wished for silence. A dressing gown the colour of three in the morning, ear muffs for somebody who hears nothing anyway, and the moon, because it
## has never said a word. She is MIRA turned inside out: the same curls, let go of, and under the dark the whole lining is her sister's pink, full of stars.

const HAIR := Color("7f97dd"); const TIP := Color("cbd6fa"); const NIGHT := Color("2f3776"); const DUSK := Color("4c55a6"); const PALE := Color("b9c6f2"); const WOOL := Color("7d83cf"); const MILK := Color("e6e6fa"); const FLUFF := Color("c9cbe8"); const SHADE := Color("9fa3d6"); const BUTTER := Color("ffd873")
const LASH := Color("2a2f6a"); const CANDY := Color("f0609e")      # her sister's, on the inside, where nobody looks

func wear() -> void:
	glow = Color("9fc0ff"); skin = Color("ffe0cc"); open = 0.62; high = 2.75; skull(); eyes(LASH, {"y": 0.2, "only": "l"})
	var e0 := Mk.new(); extra[0][1] = e0; for e in [e0]:      # nobody has seen the other one for years
		_round(e, Vector3(0, -0.014, 0), 0.122, 0.168, 0.02, Color("5272d8")); _round(e, Vector3(0, 0.02, -0.004), 0.12, 0.1, 0.018, LASH); _round(e, Vector3(0, -0.068, -0.006), 0.07, 0.026, 0.016, G())
		moon(e, Vector3(-0.014, 0.0, -0.016), 0.034, Color.WHITE, Vector3(0, PI, -0.5), 0.006); e.box(Vector3(0.034, -0.05, -0.014), Vector3(0.018, 0.03, 0.008), Color.WHITE)      # her sister has stars there
	blush(Color("d890b0"))
	var h: Mk = m.head
	for s in [-1.0]:      # too heavy, for about three years now
		h.at(Vector3(s * 0.1, 0.27, -0.204), Vector3(0, 0, -s * 0.2)); h.box(Vector3.ZERO, Vector3(0.134, 0.05, 0.018), skin.lerp(Color("c9a4cf"), 0.28)); h.box(Vector3(-s * 0.004, -0.03, -0.006), Vector3(0.136, 0.022, 0.024), LASH)
		for i in 2: h.at(Vector3(s * (0.17 - i * 0.012), 0.212 - i * 0.02, -0.208), Vector3(0, 0, -s * (0.75 + i * 0.3))); h.box(Vector3.ZERO, Vector3(0.042 - i * 0.008, 0.013, 0.014), LASH)
		h.at(Vector3(s * 0.1, 0.362, -0.2), Vector3(0, 0, -s * 0.16)); h.box(Vector3.ZERO, Vector3(0.085, 0.018, 0.02), HAIR.darkened(0.3))
	h.at()
	moon(h, Vector3(-0.132, 0.084, -0.204), 0.032, BUTTER, Vector3(0, PI, -0.3), 0.014)
	var q := Mk.new(); q.box(Vector3.ZERO, Vector3(0.06, 0.014, 0.012), Color("8a4a66")); q.at(Vector3(0.034, -0.003, 0), Vector3(0, 0, -0.5)); q.box(Vector3.ZERO, Vector3(0.018, 0.012, 0.012), Color("8a4a66")); add("mouth", q, Vector3(0, 0.07, -0.203), "head")
	# hair: her sister's, if nobody did anything to it for years
	cap(HAIR, 0.19); nape(HAIR, 0.02); sides(HAIR, 0.02, -0.15); fringe(HAIR, [[-0.175, -0.21, 0.25, 0.1], [-0.095, -0.13, 0.325, 0.13], [-0.01, -0.035, 0.3, 0.13]])
	lock(h, [Vector3(0.05, 0.475, -0.17), Vector3(0.08, 0.4, -0.235), Vector3(0.118, 0.27, -0.24), Vector3(0.122, 0.16, -0.238), Vector3(0.155, 0.06, -0.235), Vector3(0.13, -0.03, -0.24)], [0.13, 0.17, 0.175, 0.16, 0.08, 0.0], 0.05, HAIR, Vector3(0.1, 0.1, -1), TIP)
	lock(h, [Vector3(0.18, 0.47, -0.15), Vector3(0.22, 0.33, -0.19), Vector3(0.24, 0.14, -0.19), Vector3(0.215, -0.04, -0.22), Vector3(0.25, -0.2, -0.265), Vector3(0.21, -0.34, -0.27), Vector3(0.245, -0.44, -0.25)], [0.1, 0.12, 0.12, 0.12, 0.1, 0.07, 0.0], 0.06, HAIR.darkened(0.04), Vector3(0.6, 0, -1), TIP)
	lock(h, [Vector3(-0.2, 0.45, -0.14), Vector3(-0.245, 0.28, -0.17), Vector3(-0.235, 0.08, -0.18), Vector3(-0.255, -0.1, -0.22), Vector3(-0.225, -0.24, -0.265), Vector3(-0.26, -0.34, -0.25)], [0.08, 0.1, 0.1, 0.1, 0.075, 0.0], 0.055, HAIR, Vector3(-0.8, 0, -1), TIP)
	lock(h, [Vector3(-0.2, 0.5, -0.16), Vector3(-0.246, 0.34, -0.205), Vector3(-0.242, 0.16, -0.21), Vector3(-0.262, 0.0, -0.235), Vector3(-0.245, -0.12, -0.26)], [0.04, 0.045, 0.045, 0.035, 0.0], 0.03, CANDY, Vector3(-0.7, 0, -1))
	for g in 3:
		var k := Mk.new(); var s := g - 1.0
		for i in ([4, 5, 4][g]):
			var x: float = (i - 2) * 0.085 if g == 1 else s * (0.0 + i * 0.045); var z: float = (0.03 if i % 2 else 0.0) + (0.0 if g == 1 else 0.05 - i * 0.045); var long: float = [0.9, 1.04, 0.94, 1.1, 0.86][i] if g == 1 else 0.94 - i * 0.1; var w := [Vector3(x * 0.85 - s * 0.03, 0.10 if g == 1 else 0.07, -0.05)]
			for j in 7: var u := j / 6.0; w.append(Vector3(x * (1.0 + u * 0.75) + s * u * 0.13 + sin(u * 8.5 + i * 0.9 + g) * 0.05 * minf(u * 2.0, 1.0), -long * u, z + 0.05 * sin(u * PI) + cos(u * 8.5 + i * 2.0) * 0.035 * u))
			w.append(w[7] + Vector3((1.0 if i % 2 else -1.0) * 0.08, 0.05, 0.05)); lock(k, w, [0.1, 0.14, 0.165, 0.17, 0.17, 0.16, 0.13, 0.08, 0.0], 0.07, HAIR if i % 2 else HAIR.darkened(0.07), Vector3(s * 0.5, 0, 1), TIP)
		if g == 1: lock(k, [Vector3(0.05, -0.3, -0.02), Vector3(0.07, -0.6, 0.02), Vector3(0.03, -0.85, 0.01), Vector3(0.09, -1.08, 0.04), Vector3(0.05, -1.16, 0.06)], [0.1, 0.12, 0.11, 0.07, 0.0], 0.04, CANDY)
		if g == 1: for i in 3: star(k, Vector3([-0.1, 0.12, -0.03][i], [-0.28, -0.46, -0.72][i], [0.105, 0.135, 0.118][i]), [0.046, 0.036, 0.042][i], BUTTER, Vector3(0, 0, i * 0.5), 0.02)
		hang("hair%d" % g, k, Vector3(s * 0.2, 0.40, 0.24 if g == 1 else 0.17), "head", {"lift": 0.6, "free": 0.035, "side": 0.8, "soft": 0.7})
	# ear muffs the size of her opinion of noise
	for s in [-1.0, 1.0]: h.at(Vector3(s * 0.285, 0.22, 0.0), Vector3(0, 0, 0)); _fluffy(h, s); h.at(Vector3(s * 0.398, 0.22, 0), Vector3(0, 0, PI * 0.5)); h.cyl(Vector3.ZERO, 0.1, 0.1, 0.04, DUSK, 10); h.at(Vector3(s * 0.42, 0.22, 0)); h.box(Vector3(0, -0.038, s * 0.022), Vector3(0.008, 0.042, 0.054), MILK); h.box(Vector3(0, 0.008, -s * 0.001), Vector3(0.008, 0.11, 0.016), MILK); h.box(Vector3(0, 0.05, -s * 0.022), Vector3(0.008, 0.026, 0.05), MILK); h.box(Vector3(0, 0.03, -s * 0.042), Vector3(0.008, 0.03, 0.016), MILK); h.at(Vector3(s * 0.424, 0.22, 0), Vector3(s * 0.78, 0, 0)); h.box(Vector3.ZERO, Vector3(0.012, 0.185, 0.02), CANDY); h.at()
	for i in 9: var a := (i - 4) * 0.38; h.at(Vector3(sin(a) * 0.29, 0.3 + cos(a) * 0.3, 0.01), Vector3(0, 0, -a)); h.box(Vector3.ZERO, Vector3(0.125, 0.04, 0.075), DUSK)
	h.at()
	# a sleep mask, for when closing her eyes is not enough
	var half := [Vector2(0, 0.05), Vector2(0.06, 0.074), Vector2(0.15, 0.07), Vector2(0.2, 0.03), Vector2(0.19, -0.035), Vector2(0.14, -0.078), Vector2(0.075, -0.074), Vector2(0.03, -0.03)]; var mask := PackedVector2Array(half); mask.append(Vector2(0, -0.022)); for i in 7: mask.append(half[7 - i] * Vector2(-1, 1))
	var tilt := Vector3(0.1, 0, 0.1); slab(h, mask, Vector3(0, 0.463, -0.236), tilt, 0.04, DUSK); var big := PackedVector2Array(); for v in mask: big.append(v * 1.1 + Vector2(0, signf(v.y) * 0.004)); slab(h, big, Vector3(0, 0.463, -0.23), tilt, 0.036, MILK.darkened(0.08))
	for i in 3: h.at(Vector3([-0.235, 0.235, 0.0][i], 0.463, [0.0, 0.0, 0.25][i])); h.box(Vector3.ZERO, Vector3(0.02 if i < 2 else 0.47, 0.04, 0.48 if i < 2 else 0.02), DUSK.darkened(0.25))
	h.at(Vector3(0, 0.463, -0.236), tilt); var at := h.xf
	for s in [-1.0, 1.0]: for i in 5: var a := (i - 2) * 0.52; h.xf = at * Transform3D(Basis.from_euler(Vector3(0, 0, a)), Vector3(s * 0.11 + sin(a) * 0.06, 0.04 - cos(a) * 0.05, -0.024)); h.box(Vector3.ZERO, Vector3(0.034, 0.012, 0.01), BUTTER); if i % 2 == 0: h.box(Vector3(0, -0.018, 0), Vector3(0.011, 0.03, 0.01), BUTTER)
	h.at()
	# the moon
	var c := Mk.new(); _crescent(c, 0.57, 0.47, 0.215, 0.12); hang("moon", c, Vector3(0, 0.48, 0.31), "head", {"turn": Vector3(-0.1, 0, 0.06), "lift": 0.0, "free": 0.02, "side": 0.5})
	# a dressing gown over a nightdress. Plain outside
	var b: Mk = m.body; torso(NIGHT, NIGHT, 0.86, 0.54); b.box(Vector3(0, 0.36, -0.166), Vector3(0.2, 0.5, 0.02), PALE, 1.15); _night(); b.at()
	for s in [-1.0, 1.0]: b.at(Vector3(s * 0.11, 0.3, -0.178), Vector3(0, 0, -s * 0.2)); b.box(Vector3.ZERO, Vector3(0.1, 0.48, 0.025), DUSK); b.box(Vector3(-s * 0.055, 0, 0), Vector3(0.014, 0.48, 0.03), CANDY)
	b.at(Vector3(0, 0.05, 0)); b.box(Vector3.ZERO, Vector3(0.545, 0.085, 0.37), WOOL); b.at(); bow(b, Vector3(-0.1, 0.05, -0.2), 0.24, WOOL)
	var w := Mk.new(); _robe(w); hang("gown", w, Vector3(0, 0.02, 0), "body", {"lift": 0.3, "free": 0.02, "side": 0.3, "soft": 0.7})
	for s in ["l", "r"]: m["arm" + s].box(Vector3(0, -0.17, 0), Vector3(0.17, 0.36, 0.18), NIGHT, 1.1); m["fore" + s].box(Vector3(0, -0.1, 0), Vector3(0.13, 0.26, 0.14), NIGHT); m["fore" + s].box(Vector3(0.025 if s == "r" else -0.025, -0.3, 0), Vector3(0.09, 0.14, 0.11), skin)
	for s in [-1.0, 1.0]: var k := Mk.new(); _sleeve(k, s); hang("sleeve" + ("l" if s < 0 else "r"), k, Vector3(s * 0.01, -0.02, 0), "forel" if s < 0 else "forer", {"turn": Vector3(0, 0, s * 0.12), "lift": 0.1, "free": 0.04, "side": 1.3, "soft": 0.8})
	var d := Mk.new(); d.box(Vector3(0, -0.2, 0), Vector3(0.23, 0.29, 0.016), BUTTER); d.box(Vector3(0, -0.335, 0.001), Vector3(0.23, 0.022, 0.018), DUSK); d.at(Vector3(0, -0.035, 0), Vector3(PI * 0.5, 0, 0)); d.torus(Vector3.ZERO, 0.036, 0.011, BUTTER, 10, 4); d.at(); word(d, "SHH", Vector3(0, -0.17, 0.011), 0.0165, NIGHT, Vector3.ZERO); moon(d, Vector3(0, -0.28, 0.01), 0.032, CANDY, Vector3.ZERO, 0.012); hang("sign", d, Vector3(-0.05, -0.1, 0.262), "gown", {"turn": Vector3(-0.15, 0, 0.1), "lift": 0.25, "free": 0.05})
	# a shawl around all that, knotted, and the bell. It has never rung
	b.box(Vector3(0, 0.625, 0), Vector3(0.33, 0.11, 0.3), WOOL.darkened(0.12), 0.95)
	for i in 16:
		var a := i * TAU / 16.0; var a2 := (i + 1) * TAU / 16.0; var u := Vector3(cos(a), 0, sin(a)); var v := Vector3(cos(a2), 0, sin(a2)); var f := func(q: Vector3, rx: float, rz: float, y: float) -> Vector3: return Vector3(q.x * rx, y - 0.075 * pow(maxf(-q.z, 0.0), 2.0), q.z * rz)
		for j in 3: var o: Array = [[0.19, 0.2, 0.68], [0.40, 0.26, 0.65], [0.515, 0.285, 0.55], [0.53, 0.292, 0.415]]; four(b, f.call(u, o[j][0], o[j][1], o[j][2]), f.call(v, o[j][0], o[j][1], o[j][2]), f.call(v, o[j + 1][0], o[j + 1][1], o[j + 1][2]), f.call(u, o[j + 1][0], o[j + 1][1], o[j + 1][2]), ([WOOL, FLUFF.lightened(0.25), WOOL.lightened(0.1)][j] as Color).darkened(0.09 * (i % 2)), u + Vector3.UP * 0.5)
		lock(b, [f.call((u + v) * 0.5, 0.52, 0.29, 0.42), f.call((u + v) * 0.5, 0.53, 0.297, 0.365), f.call((u + v) * 0.5, 0.535, 0.3, 0.315)], [0.13, 0.07, 0.03], 0.02, MILK, u)
	var k := Mk.new(); bow(k, Vector3(0, 0, 0), 0.17, CANDY); k.cyl(Vector3(0, -0.07, 0), 0.07, 0.04, 0.09, GOLD, 9); k.cyl(Vector3(0, -0.12, 0), 0.08, 0.072, 0.02, GOLD.darkened(0.15), 9); k.cyl(Vector3(0, -0.131, 0), 0.055, 0.055, 0.003, Color("5a3a20"), 9); hang("bell", k, Vector3(0, 0.385, -0.315), "body", {"front": true, "free": 0.07, "soft": 0.9})
	# 4,112 of them
	k = Mk.new(); rod(k, Vector3(0.03, 0.02, 0.02), Vector3(0, -0.17, 0), 0.006, BUTTER, 4); k.at(Vector3(0, -0.26, 0), Vector3(0, 0, 0.1)); k.box(Vector3.ZERO, Vector3(0.115, 0.19, 0.026), CANDY); k.box(Vector3(0, 0.0, -0.01), Vector3(0.097, 0.166, 0.016), Color("232a5c"))
	var l := PackedVector2Array([Vector2(-0.018, 0.024), Vector2(-0.018, -0.024), Vector2(0.024, 0.0)]); at = k.xf; slab(k, l, at * Vector3(0, 0.022, -0.019), Vector3(0, PI, -0.1), 0.006, G()); k.xf = at
	for i in 6: k.box(Vector3(-0.034 + i * 0.0136, -0.04, -0.019), Vector3(0.007, [0.014, 0.034, 0.022, 0.042, 0.018, 0.028][i], 0.004), G())
	k.at(at * Vector3(-0.055, 0.09, -0.01), Vector3(PI * 0.5, 0, 0)); k.cyl(Vector3.ZERO, 0.026, 0.026, 0.03, Color("e8304a"), 9); k.at(); hang("phone", k, Vector3(0.15, 0.37, -0.305), "body", {"front": true, "free": 0.06, "soft": 0.8})
	# and bunnies for her feet, who are asleep as well
	legs(DUSK, DUSK, FLUFF, WOOL); for i in 4: m.shinl.box(Vector3(0, -0.04 - i * 0.075, 0), Vector3(0.178, 0.036, 0.198), CANDY)      # one of these socks is not hers
	for i in 3: star(m.shinr, Vector3([-0.04, 0.045, -0.02][i], -0.06 - i * 0.09, -0.098), 0.024, PALE, Vector3(0, 0, i), 0.008, 4, 0.5)
	for s in ["l", "r"]:
		var f: Mk = m["shin" + s]; f.ball(Vector3(0, -0.385, -0.16), Vector3(0.118, 0.085, 0.115), MILK, 8, 5); f.box(Vector3(0, -0.325, 0.0), Vector3(0.21, 0.05, 0.23), MILK.darkened(0.08)); for x in [-1.0, 1.0]: f.box(Vector3(x * 0.045, -0.37, -0.262), Vector3(0.034, 0.01, 0.02), NIGHT)
		f.box(Vector3(0, -0.392, -0.272), Vector3(0.026, 0.018, 0.016), CANDY); var e := Mk.new()
		for x in [-1.0, 1.0]: lock(e, [Vector3(x * 0.045, -0.01, 0), Vector3(x * 0.065, 0.09, -0.01), Vector3(x * 0.1, 0.14, 0.02), Vector3(x * 0.15, 0.1, 0.04), Vector3(x * 0.17, 0.03, 0.04)], [0.05, 0.07, 0.075, 0.065, 0.02], 0.03, MILK, Vector3(0, 0, -1)); lock(e, [Vector3(x * 0.05, 0.02, -0.017), Vector3(x * 0.066, 0.09, -0.027), Vector3(x * 0.1, 0.125, 0.0)], [0.02, 0.035, 0.02], 0.012, CANDY.lightened(0.3), Vector3(0, 0, -1))
		beat("ears" + s, e, Vector3(0, -0.33, -0.15), "shin" + s, {"axis": Vector3(1, 0, 0), "by": 0.06, "hz": 1.3, "run": 0.3})

static func _fluffy(k: Mk, s: float) -> void:
	## One half of the ear muffs, with tufts all round. Lighter above.
	k.at(Vector3(s * 0.285, 0.22, 0.0)); var l := [Vector3(0, 0, 0)]
	for i in 11: var a := i * TAU / 11.0; l.append(Vector3(0, cos(a), sin(a)))
	for i in 11:
		var a: Vector3 = l[i + 1]; var b: Vector3 = l[(i + 1) % 11 + 1]; var mid := (a + b) * 0.5; var c := FLUFF if mid.y > -0.25 else FLUFF.lerp(SHADE, 0.55) if mid.y > -0.6 else SHADE; var x := Vector3(s * 0.11, 0, 0); var z := Vector3(-s * 0.08, 0, 0); var r := Vector3(1, 0.205, 0.2)
		four(k, a * r, b * r, b * r * 0.72 + x, a * r * 0.72 + x, c, mid + Vector3(s, 0, 0)); four(k, a * r, b * r, b * r * 0.8 + z, a * r * 0.8 + z, c.darkened(0.06), mid - Vector3(s, 0, 0)); three(k, x, a * r * 0.72 + x, b * r * 0.72 + x, c, Vector3(s, 0, 0))
		var tip := mid * (0.262 + 0.02 * (i % 2)) + Vector3(s * (0.03 if i % 2 else -0.01), 0, 0) + Vector3(0, a.z - b.z, b.y - a.y) * 0.05; for e in [-1.0, 1.0]: three(k, a * r * 0.96 + Vector3(s * 0.03 * e, 0, 0), b * r * 0.96 + Vector3(s * 0.03 * e, 0, 0), tip, c if e > 0.0 else c.darkened(0.08), Vector3(s * e, 0, 0) + mid * 0.3)
static func _round(k: Mk, p: Vector3, wide: float, high_: float, deep: float, c: Color) -> void:
	## A box with its corners off.
	var x := wide * 0.5; var y := high_ * 0.5; var q := minf(x, y) * 0.45; slab(k, PackedVector2Array([Vector2(x, y - q), Vector2(x - q, y), Vector2(q - x, y), Vector2(-x, y - q), Vector2(-x, q - y), Vector2(q - x, -y), Vector2(x - q, -y), Vector2(x, q - y)]), p, Vector3.ZERO, deep, c)
func _night() -> void:
	## The nightdress under it, with a frill. The front goes up with her knees.
	var fl := Mk.new(); var fr := Mk.new(); var y0 := 0.04; m.body.at()
	for i in 16:
		var a := i * TAU / 16.0; var b := a + TAU / 16.0; var mid := (a + b) * 0.5; var q: Mk = m.body if -sin(mid) <= 0.45 else fl if cos(mid) < 0.0 else fr; var o := Vector3(0, 0.0 if q == m.body else -y0, 0)
		var on := func(x: float, r: float, y: float) -> Vector3: return Vector3(cos(x) * r, y, sin(x) * r * 0.7) + o
		var out := Vector3(cos(mid), 0, sin(mid)); four(q, on.call(a, 0.235, 0.02), on.call(b, 0.235, 0.02), on.call(b, 0.33, -0.36), on.call(a, 0.33, -0.36), PALE if i % 2 else PALE.darkened(0.1), out); four(q, on.call(a, 0.322, -0.345), on.call(b, 0.322, -0.345), on.call(b, 0.365, -0.415), on.call(a, 0.365, -0.415), FLUFF.lightened(0.5) if i % 2 else FLUFF, out)
		three(q, on.call(a, 0.0, -0.3), on.call(a, 0.363, -0.415), on.call(b, 0.363, -0.415), DUSK, Vector3.DOWN)
	knee("skirtl", fl, Vector3(0, y0, 0), "l", {"much": 0.72}); knee("skirtr", fr, Vector3(0, y0, 0), "r", {"much": 0.72})
static func _robe(k: Mk) -> void:
	## The lower half, open in front. All that is in there is nobody's business.
	var n := 14; var o: Array = [[0.285, 0.2, 0.0, 0.5], [0.34, 0.25, -0.2, 0.56], [0.39, 0.3, -0.4, 0.66], [0.425, 0.33, -0.56, 0.78], [0.43, 0.335, -0.61, 0.8]]; var pt := func(j: int, i: float, d: float) -> Vector3: var a := lerpf(-PI * 0.5 + (o[j][3] as float), PI * 1.5 - (o[j][3] as float), i / n); return Vector3(cos(a) * (o[j][0] - d), o[j][2], sin(a) * (o[j][1] - d))
	for j in 4: for i in n:
		var u: Vector3 = pt.call(j, i + 0.5, 0.0) * Vector3(1, 0, 1); four(k, pt.call(j, i, 0.0), pt.call(j, i + 1, 0.0), pt.call(j + 1, i + 1, 0.0), pt.call(j + 1, i, 0.0), [NIGHT, NIGHT.lerp(DUSK, 0.3), DUSK, PALE][j] if i % 2 else [NIGHT, NIGHT.lerp(DUSK, 0.3), DUSK, PALE][j].darkened(0.06), u); four(k, pt.call(j, i, 0.02), pt.call(j, i + 1, 0.02), pt.call(j + 1, i + 1, 0.02), pt.call(j + 1, i, 0.02), CANDY if i % 2 else CANDY.darkened(0.07), -u)
	for j in 4: for e in [0.0, float(n)]: four(k, pt.call(j, e, 0.0), pt.call(j, e, 0.02), pt.call(j + 1, e, 0.02), pt.call(j + 1, e, 0.0), PALE, Vector3(0, 0, -1))
	for i in 7: var q: Vector3 = pt.call(1 + i % 2, 0.6 + i * 2.1, 0.03); star(k, q + Vector3.DOWN * 0.1, 0.035, BUTTER, Vector3(0, atan2(q.x, q.z), i), 0.008)
static func _sleeve(k: Mk, s: float) -> void:
	## Long enough to keep the world out. Cut so that one sees inside when she forgets to hold them shut.
	var o: Array = [[0.1, -0.115, 0.115, -0.02, -0.02], [0.125, -0.14, 0.165, -0.3, -0.34], [0.155, -0.15, 0.22, -0.42, -0.66]]; var pt := func(j: int, c: int, d: float) -> Vector3: var x: float = (o[j][0] - d) * (1.0 if c in [1, 2] else -1.0) + s * 0.02 * j; return Vector3(x, o[j][4] if c > 1 else o[j][3], o[j][2] - d if c > 1 else o[j][1] + d)
	for j in 2: for c in 4:
		var e := (c + 1) % 4; var u: Vector3 = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][c]; four(k, pt.call(j, c, 0.0), pt.call(j, e, 0.0), pt.call(j + 1, e, 0.0), pt.call(j + 1, c, 0.0), NIGHT.lerp(DUSK, 0.45 * j), u); four(k, pt.call(j, c, 0.014), pt.call(j, e, 0.014), pt.call(j + 1, e, 0.014), pt.call(j + 1, c, 0.014), CANDY, -u)
	for c in 4: var e := (c + 1) % 4; lock(k, [pt.call(2, c, 0.007), pt.call(2, e, 0.007)], [0.03, 0.03], 0.03, PALE, [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][c])
	for i in 3: star(k, Vector3(s * 0.04 + [0.06, -0.06, 0.03][i], [-0.43, -0.49, -0.57][i], [0.155, 0.168, 0.184][i]), [0.034, 0.03, 0.024][i], BUTTER, Vector3(-0.17, 0, i), 0.008)

static func _crescent(k: Mk, r: float, r2: float, off: float, deep: float) -> void:
	## Most of a ring, thick above and thin where it nearly closes, with an edge to catch the light.
	var n := 18; var l := []
	for i in n + 1:
		var a := lerpf(-0.16, PI + 0.86, float(i) / n); var u := Vector3(cos(a), sin(a), 0); var t := sin(PI * pow(float(i) / n, 1.25)); l.append([u * r, u * (r - 0.02 - off * pow(t, 0.8)), u * (r - 0.01 - off * 0.5 * t) + Vector3(0, 0, deep * 0.5 * t + 0.004), u])
	for i in n:
		var a: Array = l[i]; var b: Array = l[i + 1]
		for z in [-1.0, 1.0]: var f := Vector3(1, 1, z); four(k, a[0] * f, b[0] * f, b[2] * f, a[2] * f, BUTTER, a[3] + Vector3(0, 0, z)); four(k, a[2] * f, b[2] * f, b[1] * f, a[1] * f, Color("ffe7a6"), -a[3] + Vector3(0, 0, z * 3))
	rod(k, Vector3(cos(-0.12) * r * 0.97, sin(-0.12) * r * 0.97, 0), Vector3(cos(-0.12) * r * 0.97 - 0.04, sin(-0.12) * r - 0.16, 0), 0.004, PALE, 4); star(k, Vector3(cos(-0.12) * r * 0.97 - 0.045, sin(-0.12) * r - 0.2, 0), 0.06, G(), Vector3(0, 0, 0.2), 0.03)
