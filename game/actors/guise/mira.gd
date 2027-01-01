extends Guise
## MIRA, the hostess. A dress like a birthday cake with lamps on it, a captain's hat she won off the captain, and everything in every colour at once.
## She is NOOR turned inside out: her curls are Noor's waves, her lining is Noor's night, and the clapper out of Noor's bell hangs at her throat.

const HAIR := Color("ee6cae"); const TIP := Color("ffb083"); const CANDY := Color("f0509e"); const PLUM := Color("8c2a6c"); const CREAM := Color("ffeed2"); const LEMON := Color("ffc526"); const AQUA := Color("28b4cc"); const BERRY := Color("c02f7c"); const LASH := Color("6e1a4c"); const LILAC := Color("9a7ae6")
const NIGHT := Color("343c86"); const MOON := Color("8fb0f6")      # both of these are her sister's

func wear() -> void:
	glow = Color("ffcf3a"); skin = Color("ffe0cc"); high = 2.8; skull(); eyes(LASH, {"y": 0.222}); for s in [-1.0, 1.0]: m.head.box(Vector3(s * 0.158, 0.088, -0.2), Vector3(0.06, 0.03, 0.01), skin.lerp(Color("ff6a92"), 0.65))
	for z in 2:      # a star in each, and nothing that looks like sleep
		var x := 1.0 if z else -1.0; var e := Mk.new(); extra[z][1] = e; _round(e, Vector3.ZERO, 0.124, 0.176, 0.02, Color("e0489a")); _round(e, Vector3(0, 0.034, -0.004), 0.122, 0.106, 0.018, Color("8e1f66")); _round(e, Vector3(0, -0.066, -0.006), 0.066, 0.022, 0.016, G())
		star(e, Vector3(-0.016, 0.03, -0.015), 0.052, Color.WHITE, Vector3.ZERO, 0.006, 4, 0.36); _round(e, Vector3(0.032, -0.032, -0.013), 0.028, 0.028, 0.008, Color.WHITE)
		for i in 3: e.at(Vector3(x * [-0.046, 0.006, 0.058][i], [0.085, 0.096, 0.082][i], -0.005), Vector3(0, 0, x * [0.38, -0.04, -0.5][i])); e.box(Vector3.ZERO, Vector3([0.05, 0.07, 0.056][i], 0.024, 0.026), LASH)
		for i in 2: e.at(Vector3(x * (0.083 - i * 0.008), 0.086 - i * 0.03, -0.002), Vector3(0, 0, x * (0.75 - i * 0.3))); e.box(Vector3.ZERO, Vector3(0.04 - i * 0.008, 0.014, 0.014), LASH)
	var h: Mk = m.head
	for s in [-1.0, 1.0]: for i in 2: h.at(Vector3(s * (0.08 + i * 0.045), 0.122 + i * 0.004, -0.2), Vector3(0, 0, s * (-0.06 + i * 0.3))); h.box(Vector3.ZERO, Vector3(0.05, 0.012, 0.008), Color("b070a0"))      # when did she last sleep?
	for s in [-1.0, 1.0]: h.at(Vector3(s * 0.1, 0.342, -0.2), Vector3(0, 0, -s * 0.2)); h.box(Vector3.ZERO, Vector3(0.08, 0.018, 0.02), Color("c04a88"))
	h.at(); star(h, Vector3(-0.158, 0.082, -0.204), 0.036, LEMON, Vector3(0, 0, 0.2), 0.014)
	var q := Mk.new(); var l := PackedVector2Array(); for i in 7: l.append(Vector2(cos(PI + i * PI / 6.0) * 0.066, sin(PI + i * PI / 6.0) * 0.074)); l.append(Vector2(0.066, 0.012)); l.append(Vector2(-0.066, 0.012))      # one big laugh
	slab(q, l, Vector3.ZERO, Vector3.ZERO, 0.012, Color("8a1f48")); q.box(Vector3(0, 0.002, -0.006), Vector3(0.112, 0.018, 0.01), Color.WHITE); q.box(Vector3(0, -0.05, -0.006), Vector3(0.062, 0.026, 0.008), Color("ff7a8e"), 0.7); add("mouth", q, Vector3(0, 0.088, -0.203), "head")
	# hair: candy on top, peach below, and one lock that is her sister's
	cap(HAIR, 0.2); nape(HAIR, 0.1); sides(HAIR, 0.0, -0.15)
	for i in 6: var x := (i - 2.5) * 0.075; var e: float = [0.02, -0.06, 0.05, -0.08, 0.03, -0.03][i]; lock(h, [Vector3(x * 0.9, 0.42, 0.235), Vector3(x, 0.27, 0.262), Vector3(x * 1.06, 0.13, 0.262), Vector3(x * 1.25, e, 0.285)], [0.09, 0.105, 0.1, 0.0], 0.045, HAIR.darkened(0.08 * (i % 2)), Vector3(x, 0, 1), TIP)
	fringe(HAIR, [[0.17, 0.205, 0.25, 0.12], [0.085, 0.12, 0.318, 0.14], [-0.02, 0.01, 0.335, 0.14], [-0.11, -0.105, 0.315, 0.14], [-0.18, -0.21, 0.25, 0.11]])
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.215, 0.44, -0.13), Vector3(s * 0.245, 0.27, -0.16), Vector3(s * 0.225, 0.1, -0.175), Vector3(s * 0.25, -0.02, -0.17), Vector3(s * 0.3, -0.05, -0.16)], [0.09, 0.1, 0.085, 0.06, 0.0], 0.055, HAIR, Vector3(s, 0, -0.4), TIP)
	lock(h, [Vector3(0.17, 0.5, -0.17), Vector3(0.222, 0.36, -0.222), Vector3(0.235, 0.2, -0.215), Vector3(0.215, 0.07, -0.21), Vector3(0.235, 0.0, -0.2)], [0.05, 0.055, 0.05, 0.035, 0.0], 0.03, MOON, Vector3(0.6, 0, -1))
	for s in [-1.0, 1.0]: for i in 4: var z := 0.012 * i + (0.004 if s > 0.0 else 0.0); lock(h, [Vector3(-s * 0.012, 0.2 + i * 0.088, 0.236 + z), Vector3(s * 0.09, 0.225 + i * 0.084, 0.246 + z), Vector3(s * 0.18, 0.3 + i * 0.066, 0.232 + z), Vector3(s * 0.26, 0.39 + i * 0.04, 0.12 + z)], [0.09, 0.14, 0.13, 0.08], 0.034, [HAIR.darkened(0.1), HAIR.darkened(0.02), HAIR.darkened(0.06), HAIR.lightened(0.08)][i], Vector3(s * 0.12, 0, 1))      # combed up to both sides
	for i in 7: var x := (i - 3) * 0.064; var low: float = [-0.02, -0.1, 0.0, -0.13, -0.03, -0.09, 0.01][i]; var z := 0.012 * (i % 2); lock(h, [Vector3(x, 0.2, 0.225 + z), Vector3(x * 1.08, 0.13, 0.262 + z), Vector3(x * 1.15 + 0.01, 0.04, 0.27 + z), Vector3(x * 1.3 - 0.01, low * 0.7, 0.295 + z), Vector3(x * 1.45 + 0.02, low - 0.03, 0.345)], [0.08, 0.1, 0.1, 0.07, 0.0], 0.04, HAIR if i % 2 else HAIR.darkened(0.08), Vector3(x, 0, 1), TIP)      # and what was too short for that
	for i in 2: h.at(Vector3([0.1, 0.1][i], [0.43, 0.4][i], [-0.252, -0.258][i]), Vector3(0.2, 0, 0.3)); h.box(Vector3.ZERO, Vector3([0.15, 0.08][i], 0.016, 0.012), Color("ffa6cf"))
	h.at()
	for s in [-1.0, 1.0]:
		var d := Mk.new(); d.ball(Vector3(0, -0.03, 0), Vector3(0.15, 0.13, 0.15), HAIR.lightened(0.04), 8, 5); _drill(d, 0.06, 0.66, 0.27, 4.5, s)
		h.at(Vector3(s * 0.225, 0.47, 0.06), Vector3(0, 0, -s * 0.9)); h.torus(Vector3.ZERO, 0.085, 0.032, LEMON, 9, 5); h.at(); hang("curl" + ("l" if s < 0 else "r"), d, Vector3(s * 0.365, 0.47, 0.07), "head", {"turn": Vector3(-0.06, 0, s * 0.42), "lift": 0.45, "free": 0.035, "side": 1.3, "soft": 1.5})
	# the hat. The captain is still looking for it
	h.at(Vector3(0.13, 0.56, -0.035), Vector3(0.12, 0.25, -0.38)); h.cyl(Vector3(0, 0.03, 0), 0.098, 0.098, 0.06, NIGHT, 10); h.cyl(Vector3(0, 0.095, 0), 0.1, 0.15, 0.075, CREAM, 10); h.cyl(Vector3(0, 0.148, 0), 0.15, 0.11, 0.035, Color("ffdcc0"), 10); h.cyl(Vector3(0, 0.014, 0), 0.105, 0.105, 0.016, LEMON, 10); h.box(Vector3(0, 0.0, -0.11), Vector3(0.15, 0.018, 0.08), PLUM, 0.85)
	var hat := h.xf; star(h, hat * Vector3(0, 0.072, -0.118), 0.042, LEMON, Vector3(0.12, 0.25, -0.38), 0.02)
	h.at(Vector3(-0.155, 0.475, -0.235), Vector3(-0.1, 0.25, 0.25)); h.box(Vector3.ZERO, Vector3(0.13, 0.085, 0.02), CREAM); for x in [-1.0, 1.0]: h.at(Vector3(-0.155, 0.475, -0.235), Vector3(-0.1, 0.25, 0.25)); h.xf = h.xf * Transform3D(Basis.from_euler(Vector3(0, 0, x * 0.5)), Vector3(x * 0.032, 0.018, -0.012)); h.box(Vector3.ZERO, Vector3(0.075, 0.008, 0.006), Color("d89a86"))
	heart(h, Vector3(-0.158, 0.47, -0.256), 0.04, Color("e8304a"), Vector3(-0.1, 0.25, 0.25), 0.012)
	# a bodice like a stick of rock
	var b: Mk = m.body; torso(CANDY, PLUM, 0.86, 0.52); for i in 3: b.box(Vector3((i - 1) * 0.15, 0.27, -0.166), Vector3(0.075, 0.5, 0.02), CREAM, 0.9); b.box(Vector3((i - 1) * 0.15, 0.27, 0.166), Vector3(0.075, 0.5, 0.02), CREAM, 0.9)
	_cake()
	# a bow on the chest with the clapper in it, and the badge she hands out at the door
	bow(b, Vector3(0, 0.45, -0.24), 0.25, LEMON, Vector3.ZERO, CANDY); var k := Mk.new(); rod(k, Vector3.ZERO, Vector3(0, -0.1, 0), 0.01, GOLD); k.ball(Vector3(0, -0.115, 0), Vector3(0.03, 0.036, 0.03), GOLD.darkened(0.12), 7, 5); k.ball(Vector3(0, -0.153, 0), Vector3.ONE * 0.014, GOLD, 5, 3); hang("clapper", k, Vector3(0, 0.42, -0.27), "body", {"front": true, "free": 0.14, "soft": 1.6})
	# the boa, every colour she had
	var fluff := [LEMON, LILAC, TIP]
	for i in 14: var a := i * TAU / 14.0; b.at(Vector3(cos(a) * 0.29, 0.56 + 0.055 * sin(a), sin(a) * 0.215 + 0.005), Vector3(i, i * 2.0, 0)); b.ball(Vector3.ZERO, Vector3.ONE * (0.088 + 0.012 * (i % 2)), fluff[(i + 2) % 3], 5, 4, 0.22)
	b.at()
	for s in [-1.0, 1.0]:
		var e := Mk.new(); for i in (6 if s < 0 else 8): e.at(Vector3(0.016 * sin(i * 2.0), -0.02 - i * 0.07, 0), Vector3(i, i * 2.0, 0)); e.ball(Vector3.ZERO, Vector3.ONE * (0.076 + 0.012 * (i % 2)), fluff[(i + 1) % 3], 5, 4, 0.22)
		hang("boa" + ("l" if s < 0 else "r"), e, Vector3(s * 0.225, 0.56, -0.225 if s < 0 else 0.26), "body", {"front": s < 0, "free": 0.06, "lift": 1.0, "side": 1.4, "soft": 1.2})
	# the biggest bow in the shop, and a card that came back
	bow(b, Vector3(0, 0.1, 0.245), 0.56, LEMON, Vector3.ZERO, CANDY, false); var t := Mk.new(); for s in [-1.0, 1.0]: lock(t, [Vector3(s * 0.02, 0, 0), Vector3(s * 0.1, -0.16, 0.05), Vector3(s * 0.15, -0.34, 0.09), Vector3(s * 0.23, -0.52, 0.07)], [0.07, 0.12, 0.15, 0.17], 0.025, LEMON.darkened(0.08))
	rod(t, Vector3(0, -0.02, 0.03), Vector3(0, -0.14, 0.09), 0.006, CREAM, 4); t.at(Vector3(0, -0.2, 0.1), Vector3(0, 0, 0.1)); t.box(Vector3.ZERO, Vector3(0.25, 0.15, 0.014), CREAM); t.box(Vector3(0, 0.07, 0.002), Vector3(0.25, 0.014, 0.014), CANDY); t.at(); _ink(t, "NOOR", Vector3(0, -0.205, 0.11), 0.0135, NIGHT, Vector3(0, 0, 0.1)); hang("bowtail", t, Vector3(0, 0.07, 0.29), "body", {"lift": 0.55, "free": 0.05})
	arms(BERRY, CREAM, LEMON, CREAM)
	for s in [-1.0, 1.0]:
		var n := "l" if s < 0 else "r"; var a: Mk = m["arm" + n]; a.ball(Vector3(s * 0.01, -0.07, 0), Vector3(0.16, 0.14, 0.155), BERRY, 8, 5); a.box(Vector3(0, -0.205, 0), Vector3(0.2, 0.04, 0.21), LEMON); a.box(Vector3(0, -0.29, 0), Vector3(0.155, 0.14, 0.165), skin)
		m["leg" + n].box(Vector3(0, -0.2, 0), Vector3(0.19, 0.42, 0.21), NIGHT); var f: Mk = m["shin" + n]; f.box(Vector3(0, -0.18, 0), Vector3(0.165, 0.36, 0.185), NIGHT)      # tights with stars: she always wears a bit of her
		for i in 4: var c: Vector3 = [Vector3(-0.04, -0.06, -0.098), Vector3(0.045, -0.15, -0.098), Vector3(-0.03, -0.25, -0.098), Vector3(0.04, -0.12, 0.098)][i]; star(f, c, 0.026, MOON, Vector3(0, 0, i), 0.008, 4, 0.5)
		f.box(Vector3(0, -0.375, -0.02), Vector3(0.195, 0.09, 0.26), CANDY); f.at(Vector3(0, -0.425, -0.13), Vector3.ZERO); f.box(Vector3.ZERO, Vector3(0.2, 0.09, 0.19), CANDY, 0.9); f.box(Vector3(0, -0.038, 0), Vector3(0.21, 0.025, 0.2), LEMON); f.at(); f.box(Vector3(0, -0.435, 0.07), Vector3(0.08, 0.08, 0.07), LEMON, 1.5); f.ball(Vector3(0, -0.37, -0.215), Vector3.ONE * 0.06, LEMON, 6, 4, 0.16)
	for i in 5: m.forel.box(Vector3(0, -0.06 - i * 0.027, 0), Vector3(0.162, 0.016, 0.172), CANDY)      # a band from every party. All of them are this one
	# what she says never quite goes away
	var u := Mk.new(); _say(u, 0.42, 0.24, Color("fff0e6"), CANDY, -1.0); for z in [-1.0, 1.0]: _ink(u, "RE", Vector3(z * -0.022, 0.0, z * 0.024), 0.022, PLUM, Vector3(0, PI if z < 0.0 else 0.0, 0)); for y in [-0.022, 0.022]: u.box(Vector3(z * 0.088, y, z * 0.02), Vector3(0.022, 0.022, 0.008), PLUM)
	u.at(Vector3(-0.2, 0.12, -0.035), Vector3(PI * 0.5, 0, 0)); u.cyl(Vector3.ZERO, 0.092, 0.092, 0.03, Color("e8304a"), 12); u.at(); _ink(u, "99+", Vector3(-0.2, 0.12, -0.055), 0.0125, WHITE); float_("bubble1", u, Vector3(-0.66, 2.44, 0.1), "", {"bob": 0.03, "hz": 1.7, "turn": Vector3(0, 0, 0.1)})
	u = Mk.new(); _say(u, 0.27, 0.2, Color("ffd6ea"), CANDY, 1.0); heart(u, Vector3(0, -0.002, 0), 0.105, Color("e8304a"), Vector3.ZERO, 0.075); float_("bubble2", u, Vector3(0.7, 2.4, 0.14), "", {"bob": 0.045, "hz": 2.3, "turn": Vector3(0, 0, -0.14)})
	u = Mk.new(); _say(u, 0.25, 0.14, Color("c8f2f4"), AQUA, 1.0); for i in 3: u.ball(Vector3((i - 1) * 0.06, 0, 0), Vector3(0.02, 0.02, 0.036), NIGHT, 6, 4)
	float_("bubble3", u, Vector3(-0.97, 1.75, 0.15), "", {"bob": 0.05, "hz": 2.9, "turn": Vector3(0, 0, 0.05)})

func _cake() -> void:
	## The skirt: cake, in three floors, with icing running down, cherries, and the lights on. The front goes up with her knees, lamps and all.
	var fl := Mk.new(); var fr := Mk.new(); var w := Mk.new(); var y0 := 0.06; var at := [0.06, -0.07, -0.215]; var hem := [0.32, 0.42, 0.51]; var top := [0.25, 0.36, 0.455]; var tall := [0.14, 0.155, 0.175]; var icing := [CANDY, LILAC, BERRY]
	var who := func(a: float) -> Mk: return m.body if -sin(a) <= 0.45 else fl if cos(a) < 0.0 else fr
	var on := func(a: float, r: float, y: float, k: Mk) -> Vector3: return Vector3(cos(a) * r, y if k == m.body else y - y0, sin(a) * r * 0.74)
	m.body.at()
	for k in 3:
		var y: float = at[k]; var t: float = top[k]; var r: float = hem[k]; var hi: float = tall[k]; var c: Color = icing[k]
		for i in 20:
			var a := i * TAU / 20.0; var b := a + TAU / 20.0; var mid := (a + b) * 0.5; var q: Mk = who.call(mid); var out := Vector3(cos(mid), 0, sin(mid)); var e := lerpf(t, r, 0.24) + 0.012
			four(q, on.call(a, t, y, q), on.call(b, t, y, q), on.call(b, r, y - hi, q), on.call(a, r, y - hi, q), CREAM if i % 2 else Color("ffd2b8"), out); three(q, on.call(a, 0.0, y, q), on.call(a, t + 0.006, y + 0.012, q), on.call(b, t + 0.006, y + 0.012, q), c, Vector3.UP)
			four(q, on.call(a, t + 0.006, y + 0.012, q), on.call(b, t + 0.006, y + 0.012, q), on.call(b, e, y - 0.033, q), on.call(a, e, y - 0.033, q), c, out)
			if k == 2 or q != m.body: three(q, on.call(a, 0.0, y - hi * 0.4, q), on.call(a, r - 0.004, y - hi, q), on.call(b, r - 0.004, y - hi, q), PLUM, Vector3.DOWN)
		for i in 10:
			var a := (i + 0.5 * (k % 2)) * TAU / 10.0; var q: Mk = who.call(a); var deep := 0.045 + 0.028 * ((i * 7 + k) % 3); q.at(on.call(a, lerpf(t, r, (0.03 + deep * 0.5) / hi) + 0.004, y - 0.03 - deep * 0.5, q), Vector3(0, -a - PI * 0.5, 0)); q.box(Vector3.ZERO, Vector3(r * 0.3, deep, 0.026), c, 1.3); q.at()
	for i in 14: var a := (i + 0.5) * TAU / 14.0; var q: Mk = who.call(a); q.ball(on.call(a, 0.437, -0.195, q), Vector3.ONE * 0.027, Color("e02840"), 5, 3)
	for i in 12:      # lamps along the hem
		var a := (i + 0.5) * TAU / 12.0; var d := TAU / 24.0; var q: Mk = who.call(a); if q == m.body: q = w
		var o := func(x: float, y: float) -> Vector3: return Vector3(cos(x) * 0.525, -0.36 + y - (y0 if q != w else -0.36), sin(x) * 0.395)
		lock(q, [o.call(a - d, -0.05), o.call(a, 0.0), o.call(a + d, -0.05)], [0.014], 0.014, PLUM, Vector3.UP); var p: Vector3 = o.call(a, 0.0); q.cyl(p + Vector3(0, -0.012, 0), 0.02, 0.016, 0.03, PLUM, 5, false); q.ball(p + Vector3(0, -0.05, 0), Vector3(0.028, 0.034, 0.028), G(), 5, 3)
	knee("skirtl", fl, Vector3(0, y0, 0), "l", {"much": 0.72}); knee("skirtr", fr, Vector3(0, y0, 0), "r", {"much": 0.72}); hang("lamps", w, Vector3(0, -0.36, 0), "body", {"lift": 0.1, "free": 0.03, "side": 0.4})
static func _round(k: Mk, p: Vector3, wide: float, high_: float, deep: float, c: Color) -> void:
	## A box with its corners off.
	var x := wide * 0.5; var y := high_ * 0.5; var q := minf(x, y) * 0.45; slab(k, PackedVector2Array([Vector2(x, y - q), Vector2(x - q, y), Vector2(q - x, y), Vector2(-x, y - q), Vector2(-x, q - y), Vector2(q - x, -y), Vector2(x - q, -y), Vector2(x, q - y)]), p, Vector3.ZERO, deep, c)
static func _ink(k: Mk, w: String, p: Vector3, px: float, c: Color, turn := Vector3(0, PI, 0)) -> void:
	## Something written, flat on what is behind it.
	k.at(p, turn)
	for i in w.length(): for y in 5:
		var row: String = FONT[w[i]].substr(y * 3, 3); var x := 0
		while x < 3:
			var n := 0
			while x + n < 3 and row[x + n] == "1": n += 1
			if n: var a := (i * 4 + x - (w.length() * 4 - 1) * 0.5) * px; var t := (2.5 - y) * px; four(k, Vector3(a, t, 0), Vector3(a + n * px, t, 0), Vector3(a + n * px, t - px, 0), Vector3(a, t - px, 0), c, Vector3.BACK)
			x += n + 1
	k.at()
static func _say(k: Mk, wide: float, high: float, c: Color, edge: Color, way: float) -> void:
	## A speech bubble. way: on which side its tail is.
	for j in 2:
		var l := PackedVector2Array(); var g := 0.0 if j else 0.018; for i in 12: var a := (i + 0.5) * TAU / 12.0; l.append(Vector2(signf(cos(a)) * (wide * 0.5 - high * 0.32) + cos(a) * (high * 0.32 + g), signf(sin(a)) * high * 0.18 + sin(a) * (high * 0.32 + g)))
		slab(k, l, Vector3.ZERO, Vector3.ZERO, 0.045 if j else 0.03, c if j else edge); var f := PackedVector2Array([Vector2(-0.05 - g, 0.03), Vector2(0.05 + g, 0.03), Vector2(way * -0.05, -0.085 - g * 1.6)]); slab(k, f, Vector3(-way * wide * 0.18, -high * 0.5 + 0.01, 0), Vector3.ZERO, 0.044 if j else 0.029, c if j else edge)

static func _drill(k: Mk, y0: float, high: float, big: float, turns: float, way: float) -> void:
	## A curl somebody took an hour over, and did not go to bed.
	var seg := 10; var n := int(turns * seg); var p := high / turns
	var r := func(y: float) -> float: var u := clampf(y / high, 0.0, 1.0); return big * (0.55 + 0.45 * sin(minf(u / 0.3, 1.0) * PI * 0.5)) * (1.0 - 0.86 * smoothstep(0.25, 1.15, u) - 0.1 * u)
	for i in n:
		var c: Color = HAIR.lerp(TIP, smoothstep(0.15, 0.95, float(i) / n)); var l := []
		for j in 2: var a := way * (i + j) * TAU / seg; var y := (i + j) * p / seg; var u := Vector3(cos(a), 0, sin(a)); l.append([u * r.call(y) * 0.66 + Vector3.UP * (y0 - y), u * r.call(y + p * 0.6) + Vector3.UP * (y0 - y - p * 0.68), u * r.call(y + p) * 0.66 + Vector3.UP * (y0 - y - p), u])
		four(k, l[0][0], l[1][0], l[1][1], l[0][1], c, l[0][3] + Vector3.UP * 0.5); four(k, l[0][1], l[1][1], l[1][2], l[0][2], c.lerp(Color("ff5ea6"), 0.4).lightened(0.05), l[0][3] + Vector3.DOWN)
