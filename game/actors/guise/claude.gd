extends Guise
## LADY CLAUDE as she comes out of the book, and until midnight: tall and calm, copper hair down to her knees with the sunflower and the black ribbon in it,
## a laced black bodice, a long ivory gown under an open skirt of amber and black, and the book in her hand. In her second movement she becomes the lady of
## actors/lady.gd, in the same colours.

const HAIR := Color("d2622a"); const DEEP := Color("a8451a"); const IVORY := Color("e8d3b4"); const SHADE := Color("cfb492"); const BLACK := Color("2a1d22"); const RUST := Color("cb5526"); const TRIM := Color("eeb04e"); const LEATHER := Color("6a3626")
const LONG := 0.83             # the gown, from the waist to just over the floor

func sunflower(k: Mk, p: Vector3, r: float, turn: Vector3) -> void:
	star(k, p, r, Color("e8762a"), turn, r * 0.2, 10, 0.5); star(k, p, r * 0.72, Color("ffb04a"), turn + Vector3(0, 0, 0.31), r * 0.34, 10, 0.55); k.at(p, turn); k.ball(Vector3.ZERO, Vector3(0.3, 0.3, 0.36) * r, GOLD, 8, 5); k.at()
func ribbon(k: Mk, p: Vector3, s: float, out: Vector3, long := 1.0) -> void:
	## A flower on a black bow, with two tails that end in gold.
	var turn := Vector3(0, atan2(out.x, out.z), 0); var b := Basis.from_euler(turn); bow(k, p, s, BLACK, turn, BLACK, false)
	for x in [-1.0, 1.0]: var e := p + b * Vector3(x * 0.3, -1.05 * long, 0.10) * s; lock(k, [p, p + b * Vector3(x * 0.1, -0.5 * long, 0.08) * s, e], [0.14 * s, 0.2 * s, 0.26 * s], 0.05 * s, BLACK, out); k.at(e, turn); k.box(Vector3.ZERO, Vector3(0.27, 0.06, 0.09) * s, TRIM); k.at()
	sunflower(k, p + out * 0.1 * s, s * 0.42, turn)
static func on(a: float, v: float, more := 0.0) -> Vector3:
	## A place on the gown: a is the angle from the front, v from the waist (0) to the floor (1).
	var r := lerpf(0.215, 0.56, pow(v, 0.72)) + more; return Vector3(sin(a) * r, -v * LONG, -cos(a) * r * 0.86)

func wear() -> void:
	glow = Color("ff9a38"); skin = Color("ffe6d6"); gown = true; open = 0.86; skull(); gaze({"tall": 0.168, "tilt": 0.03, "lash": Color("3a1a20"), "light": [Color("4a1c10"), Color("8a3414"), Color("c05a1e"), Color("e08a34")]}); brows(DEEP, 0.16, 0.352); blush(Color("ffa68a")); mouth("smile", Color("a04a44"))
	_hair(); _gown(); var b: Mk = m.body
	# high collar, blouse, and a bodice laced in gold
	b.box(Vector3(0, 0.42, 0), Vector3(0.44, 0.38, 0.31), IVORY, 1.04); b.box(Vector3(0, 0.16, 0), Vector3(0.40, 0.24, 0.30), BLACK, 1.1); b.box(Vector3(0, 0.02, 0), Vector3(0.45, 0.07, 0.34), BLACK, 0.92); b.box(Vector3(0, 0.29, 0), Vector3(0.452, 0.022, 0.335), TRIM); b.box(Vector3(0, 0.055, 0), Vector3(0.44, 0.018, 0.345), TRIM); b.box(Vector3(0, 0.64, 0), Vector3(0.23, 0.11, 0.23), IVORY, 0.94); b.box(Vector3(0, 0.687, 0), Vector3(0.235, 0.018, 0.235), TRIM)
	for i in 3: for s in [-1.0, 1.0]: b.at(Vector3(0, 0.11 + i * 0.06, -0.168), Vector3(0, 0, s * 0.5)); b.box(Vector3.ZERO, Vector3(0.11, 0.011, 0.01), TRIM)
	b.at(); for s in [-1.0, 1.0]:      # frills down the front, and a broad soft collar
		lock(b, [Vector3(s * 0.05, 0.57, -0.16), Vector3(s * 0.085, 0.46, -0.185), Vector3(s * 0.06, 0.36, -0.18), Vector3(s * 0.075, 0.3, -0.175)], [0.07, 0.085, 0.075, 0.05], 0.03, Color("eedcbe"), Vector3(0, 0, -1)); b.at(Vector3(s * 0.15, 0.585, 0), Vector3(0, 0, -s * 0.32)); b.box(Vector3.ZERO, Vector3(0.24, 0.035, 0.37), SHADE); b.box(Vector3(s * 0.115, 0, 0), Vector3(0.016, 0.04, 0.375), TRIM); b.at()
	ribbon(b, Vector3(0, 0.56, -0.19), 0.17, Vector3.FORWARD); bow(b, Vector3(0, 0.1, 0.2), 0.46, BLACK, Vector3.ZERO, TRIM, false)
	for s in [-1.0, 1.0]: var t := Mk.new(); lock(t, [Vector3.ZERO, Vector3(s * 0.06, -0.24, 0.05), Vector3(s * 0.04, -0.5, 0.06), Vector3(s * 0.1, -0.74, 0.1)], [0.08, 0.1, 0.11, 0.13], 0.02, BLACK); t.at(Vector3(s * 0.098, -0.72, 0.098), Vector3(0, 0, s * 0.2)); t.box(Vector3.ZERO, Vector3(0.14, 0.03, 0.03), TRIM); t.at(); hang("sash" + ("l" if s < 0 else "r"), t, Vector3(s * 0.05, 0.08, 0.24), "body", {"turn": Vector3(-0.22, 0, 0), "lift": 0.35, "free": 0.05})
	# sleeves: a cloud at the shoulder, a black ribbon, then close to the arm down to a frill
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var a: Mk = m["arm" + s]; var f: Mk = m["fore" + s]
		a.ball(Vector3(x * 0.01, -0.08, 0), Vector3(0.138, 0.16, 0.145), IVORY, 9, 6); a.box(Vector3(0, -0.27, 0), Vector3(0.14, 0.16, 0.15), IVORY); a.box(Vector3(0, -0.225, 0), Vector3(0.175, 0.045, 0.185), BLACK); a.box(Vector3(0, -0.252, 0), Vector3(0.178, 0.012, 0.188), TRIM); bow(a, Vector3(x * 0.1, -0.22, -0.02), 0.11, BLACK, Vector3(0, x * PI * 0.5, 0))
		f.box(Vector3(0, -0.11, 0), Vector3(0.135, 0.24, 0.145), IVORY, 1.02); f.box(Vector3(0, -0.215, 0), Vector3(0.15, 0.025, 0.16), TRIM); f.cyl(Vector3(0, -0.25, 0), 0.125, 0.08, 0.06, Color("eedcbe"), 9); f.box(Vector3(0, -0.325, 0), Vector3(0.115, 0.13, 0.135), skin)
		m["leg" + s].box(Vector3(0, -0.2, 0), Vector3(0.17, 0.42, 0.19), IVORY); var h: Mk = m["shin" + s]; h.box(Vector3(0, -0.2, 0), Vector3(0.15, 0.4, 0.17), Color("eedcbe")); h.box(Vector3(0, -0.40, -0.04), Vector3(0.17, 0.11, 0.29), Color("eedcbe")); h.box(Vector3(0, -0.45, -0.1), Vector3(0.17, 0.035, 0.18), LEATHER); h.box(Vector3(0, -0.435, 0.08), Vector3(0.09, 0.07, 0.07), LEATHER)
	# the book. She has read it more often than she would say
	var k := Mk.new(); k.box(Vector3.ZERO, Vector3(0.09, 0.36, 0.27), LEATHER); k.box(Vector3(0, 0, -0.012), Vector3(0.066, 0.33, 0.262), Color("fff3dc")); for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.047, 0, 0.0), Vector3(0.006, 0.3, 0.21), TRIM); k.box(Vector3(s * 0.05, 0, 0.0), Vector3(0.006, 0.275, 0.185), LEATHER); sunflower(k, Vector3(s * 0.055, 0, 0), 0.07, Vector3(0, PI * 0.5, 0)); for y in [-0.16, 0.16]: k.box(Vector3(s * 0.045, y, -0.115), Vector3(0.016, 0.05, 0.05), TRIM)
	lock(k, [Vector3(0, -0.16, 0.05), Vector3(0.01, -0.25, 0.06), Vector3(-0.01, -0.33, 0.05)], [0.035], 0.01, Color("d8344a"), Vector3(1, 0, 0)); add("book", k, Vector3(0, -0.37, -0.1), "forer", Vector3(-0.35, 0, 0))

func _hair() -> void:
	var h: Mk = m.head; cap(HAIR, 0.2); nape(HAIR, 0.06, 0.1); sides(HAIR, 0.05, -0.15, 0.055)
	for i in 5: var x := (i - 2) * 0.1; lock(h, [Vector3(x * 0.7, 0.53, 0.16), Vector3(x * 0.95, 0.42, 0.262), Vector3(x * 1.05, 0.2, 0.285), Vector3(x * 1.1, -0.02, 0.27), Vector3(x * 1.1, -0.2, 0.24)], [0.09, 0.13, 0.135, 0.13, 0.05], 0.06, HAIR if i % 2 else HAIR.darkened(0.16), Vector3(x, 0.1, 1))
	fringe(HAIR, [[0.17, 0.205, 0.19, 0.12], [0.1, 0.13, 0.265, 0.14], [-0.15, -0.2, 0.2, 0.13], [-0.09, -0.105, 0.285, 0.13], [0.01, 0.0, 0.215, 0.13]], 0.46)
	for s in [-1.0, 1.0]:      # beside the face, then over the shoulder in front
		lock(h, [Vector3(s * 0.2, 0.42, -0.13), Vector3(s * 0.25, 0.24, -0.17), Vector3(s * 0.225, 0.04, -0.19), Vector3(s * 0.235, -0.1, -0.2)], [0.1, 0.11, 0.1, 0.06], 0.065, HAIR, Vector3(s, 0, -0.35), DEEP)
		var q := Mk.new(); lock(q, [Vector3.ZERO, Vector3(s * 0.035, -0.22, -0.035), Vector3(-s * 0.005, -0.44, -0.02), Vector3(s * 0.045, -0.66, -0.045), Vector3(s * 0.01, -0.86, -0.02)], [0.1, 0.12, 0.11, 0.08, 0.0], 0.06, HAIR, Vector3(s * 0.4, 0, -1), DEEP)
		lock(q, [Vector3(s * 0.03, 0.02, 0.03), Vector3(s * 0.09, -0.2, 0.01), Vector3(s * 0.06, -0.42, 0.02), Vector3(s * 0.12, -0.6, 0.0)], [0.08, 0.09, 0.07, 0.0], 0.05, HAIR.darkened(0.16), Vector3(s * 0.6, 0, -1), DEEP); hang("front" + ("l" if s < 0 else "r"), q, Vector3(s * 0.215, 0.05, -0.17), "head", {"front": true, "free": 0.03, "side": 0.8})
	# the long hair: three falls behind her, each in two pieces, so that it follows like water
	for i in 3:
		var x := (i - 1.0); var up := Mk.new(); var lo := Mk.new()
		for j in 4:
			var u := (j - 1.5) * 0.085; var c := HAIR if (i + j) % 2 else HAIR.darkened(0.16); var out := Vector3(x * 0.5, 0, 1)
			lock(up, [Vector3(u * 0.7, 0.06, 0), Vector3(u + x * 0.05, -0.16, 0.035), Vector3(u * 1.15 + x * 0.1, -0.38, 0.02), Vector3(u * 1.2 + x * 0.1, -0.58, 0.03)], [0.1, 0.125, 0.135, 0.13], 0.07, c, out)
			var e := -0.5 - 0.1 * ((j * 2 + i) % 3); lock(lo, [Vector3(u * 1.2, 0.03, 0.0), Vector3(u * 1.3 + x * 0.05 + 0.02, e * 0.35, 0.03), Vector3(u * 1.25 + x * 0.03 - 0.025, e * 0.7, 0.01), Vector3(u * 1.5 + x * 0.1, e, 0.05)], [0.13, 0.13, 0.1, 0.0], 0.065, c, out, DEEP)
		hang("fall%d" % i, up, Vector3(x * 0.175, 0.16, 0.2 - absf(x) * 0.03), "head", {"lift": 0.75, "free": 0.03, "turn": Vector3(-0.05, 0, x * 0.055)}); hang("tip%d" % i, lo, Vector3(x * 0.1, -0.57, 0.03), "fall%d" % i, {"lift": 0.45, "free": 0.07, "side": 1.5, "soft": 0.8})
	ribbon(h, Vector3(0, 0.34, 0.33), 0.34, Vector3.BACK, 1.3)
	var c := Mk.new(); ribbon(c, Vector3.ZERO, 0.27, Vector3(-0.72, 0, -0.69), 1.3); add("clip", c, Vector3(-0.222, 0.43, -0.16), "head")

func _gown() -> void:
	var g := Mk.new(); var n := 32
	for i in n:      # ivory, in pleats, with gold over a frill at the floor
		var a := i * TAU / n; var b := (i + 1) * TAU / n; var c := IVORY if i % 2 else SHADE; var l := [0.0, 0.14, 0.4, 0.86, 0.885, 1.0]
		for j in 5: var up := 0.0 if j < 4 else 0.0; var lo := 0.0 if j < 4 else 0.035; four(g, on(a, l[j], up), on(b, l[j], up), on(b, l[j + 1], lo), on(a, l[j + 1], lo), TRIM if j == 3 else Color("eedcbe") if j == 4 and i % 2 else SHADE if j == 4 else c, on((a + b) * 0.5, 0.5) * Vector3(1, 0, 1) + Vector3(0, 0.2, 0))
		three(g, Vector3(0, -LONG * 0.95, 0), on(a, 1.0), on(b, 1.0), LEATHER, Vector3.DOWN)
		if i % 2 and absf(angle_difference(0.0, (a + b) * 0.5)) < 0.7: var q := on((a + b) * 0.5, 0.78, 0.008); g.at(q, Vector3(-0.35, -(a + b) * 0.5, PI * 0.25)); g.box(Vector3.ZERO, Vector3(0.032, 0.032, 0.01), TRIM); g.at()
	# over it, open in front: amber, black at the sides, longer behind, with a gold edge all round
	var m0 := 26; var from := 0.46
	for i in m0:
		var a := from + (TAU - from * 2.0) * i / m0; var b := from + (TAU - from * 2.0) * (i + 1) / m0; var long := func(x: float) -> float: var far := 1.0 - absf(angle_difference(0.0, x)) / PI; return lerpf(0.85, 0.5, pow(far, 1.3)) + 0.018 * sin(x * 9.0)
		var mid := absf(angle_difference(0.0, (a + b) * 0.5)); var c := RUST if mid < 1.0 else BLACK if mid < 1.75 else RUST if mid < 2.6 else BLACK; var la: float = long.call(a); var lb: float = long.call(b); var out := on((a + b) * 0.5, 0.5) * Vector3(1, 0, 1)
		for j in 4:
			var v0 := j / 4.0; var v1 := (j + 1) / 4.0; four(g, on(a, la * v0, 0.022 + 0.02 * v0), on(b, lb * v0, 0.022 + 0.02 * v0), on(b, lb * v1, 0.022 + 0.02 * v1), on(a, la * v1, 0.022 + 0.02 * v1), c if i % 2 or c == BLACK else c.darkened(0.08), out); four(g, on(a, la * v0, 0.016 + 0.02 * v0), on(b, lb * v0, 0.016 + 0.02 * v0), on(b, lb * v1, 0.016 + 0.02 * v1), on(a, la * v1, 0.016 + 0.02 * v1), LEATHER, -out)
		four(g, on(a, la - 0.03, 0.046), on(b, lb - 0.03, 0.046), on(b, lb + 0.004, 0.05), on(a, la + 0.004, 0.05), TRIM, out)
		if c == RUST and i % 2: var w := (a + b) * 0.5; var q := on(w, minf(la, lb) - 0.09, 0.05); g.at(q, Vector3(-0.35, -w, PI * 0.25)); g.box(Vector3.ZERO, Vector3(0.03, 0.03, 0.01), TRIM); g.at()
	for s in [-1.0, 1.0]:
		var e: float = from * s; for j in 5: rod(g, on(e, 0.5 * j / 5.0 + 0.02, 0.035), on(e, 0.5 * (j + 1) / 5.0, 0.045), 0.011, TRIM, 4)
		ribbon(g, on(s * 0.62, 0.33, 0.07), 0.25, Vector3(s * 0.55, 0, -0.84), 1.5)
	hang("gown", g, Vector3(0, 0.01, 0), "body", {"lift": 0.16, "free": 0.012, "side": 0.35, "soft": 0.6})
