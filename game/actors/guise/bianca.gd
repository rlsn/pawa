extends Guise
## BIANCA, SIXTEEN DEGREES. The emergency blanket of the lodge, worn like a coronation robe. Along its hem dance the twelve colleagues she could not let go, and the one
## in the party hat is Derek. A crown that would melt at seventeen, a braid as heavy as the evening, and a hot water bottle that is not hers.

const HAIR := Color("a6d0ea"); const TIP := Color("4a82d2"); const NIGHT := Color("1c2f63"); const ROYAL := Color("2a478c"); const KNIT := Color("4f80bf"); const KNIT2 := Color("3f6cab"); const FLUFF := Color("f0e6da"); const FLUFF2 := Color("cfc8d6")
const ICE := Color("9fdcf5"); const DEEP := Color("4a9fd8"); const LINING := Color("25407f"); const CORAL := Color("e0485a"); const NAVY := Color("202c56"); const SILVER := Color("a9bdd6")
const FLAKE := ["      o      ", "    o o o    ", "  o  ooo  o  ", "   o  o  o   ", " o  o o o  o ", "  o  ooo  o  ", "ooooooooooooo", "  o  ooo  o  ", " o  o o o  o ", "   o  o  o   ", "  o  ooo  o  ", "    o o o    ", "      o      "]

func wear() -> void:
	glow = Color("58b4ff"); skin = Color("fbe3dc"); high = 2.62; skull(); eyes(NAVY, {"y": 0.205}); _bored(); brows(NAVY.lightened(0.1), -0.1, 0.298, 0.044); mouth("smirk"); blush(Color("eda0b4"))
	m.head.box(Vector3(0, 0.143, -0.206), Vector3(0.036, 0.026, 0.02), Color("f0808c"))      # a cold nose
	_hair(); _crown(); _dress(); _robe()
	for i in 2:      # it snows, but only around her
		var k := Mk.new(); for j in 3: var a := j * TAU / 3.0 + i; star(k, Vector3(cos(a), 0, sin(a)) * (0.7 - 0.06 * i) + Vector3.UP * j * 0.17, 0.05 + 0.012 * ((i + j) % 2), G() if j == 0 else FLUFF, Vector3(0.3, -a + PI * 0.5, 0.2 * j), 0.014, 6, 0.34)
		float_("snow%d" % i, k, Vector3(0, 0.55 + i * 1.5, 0), "", {"spin": 0.45 if i else -0.35, "bob": 0.09, "hz": 1.1 + i * 0.3})

func _bored() -> void:
	## Her eyes, which have seen better. Half shut, a little frost on the lids, and a line along the lashes that took her all morning.
	for i in 2:
		var x := i * 2.0 - 1.0; var e := Mk.new(); extra[i][1] = e; e.box(Vector3(0, -0.01, 0), Vector3(0.106, 0.14, 0.02), Color("1d4796")); e.box(Vector3(0, -0.05, -0.004), Vector3(0.082, 0.046, 0.02), Color("3f86dc")); e.box(Vector3(0, -0.062, -0.008), Vector3(0.054, 0.018, 0.02), G()); e.box(Vector3(0, -0.018, -0.006), Vector3(0.04, 0.05, 0.02), NAVY)
		e.box(Vector3(0.026, -0.014, -0.014), Vector3(0.028, 0.026, 0.012), Color.WHITE); e.box(Vector3(-0.026, -0.05, -0.014), Vector3(0.014, 0.014, 0.01), Color.WHITE)
		e.box(Vector3(0, 0.04, -0.008), Vector3(0.118, 0.064, 0.026), skin.lerp(Color("8fa8e6"), 0.5)); e.at(Vector3(x * 0.004, 0.008, -0.014), Vector3(0, 0, x * 0.05)); e.box(Vector3.ZERO, Vector3(0.134, 0.022, 0.03), NAVY)
		e.at(Vector3(x * 0.075, 0.02, -0.012), Vector3(0, 0, x * 0.55)); e.box(Vector3.ZERO, Vector3(0.04, 0.018, 0.026), NAVY); e.at()
	star(m.head, Vector3(-0.15, 0.112, -0.206), 0.026, DEEP, Vector3.ZERO, 0.012, 4, 0.36)      # one flake that never melted

func _hair() -> void:
	var h: Mk = m.head; cap(HAIR); nape(HAIR, 0.05, 0.09); sides(HAIR, 0.05, -0.15, 0.05); var shade := HAIR.darkened(0.13)
	# brushed over to one side, as by a cold wind that knows its manners
	for q in [[0.12, 0.222, 0.215, 0.13], [0.07, 0.165, 0.265, 0.12], [0.01, 0.1, 0.3, 0.12], [-0.05, 0.03, 0.325, 0.12]]: lock(h, [Vector3(q[0] - 0.05, 0.5, -0.15), Vector3(lerpf(q[0], q[1], 0.3), 0.435, -0.228), Vector3(lerpf(q[0], q[1], 0.75), lerpf(0.38, q[2], 0.35), -0.238), Vector3(q[1], q[2], -0.222)], [q[3] * 0.8, q[3], q[3] * 0.8, 0.01], 0.05, HAIR, Vector3(0, 0.15, -1), HAIR.lerp(TIP, 0.5))
	lock(h, [Vector3(-0.13, 0.5, -0.16), Vector3(-0.18, 0.43, -0.225), Vector3(-0.213, 0.33, -0.222), Vector3(-0.222, 0.24, -0.215)], [0.1, 0.12, 0.07, 0.01], 0.05, HAIR, Vector3(-0.2, 0.15, -1), HAIR.lerp(TIP, 0.4))
	lock(h, [Vector3(0.21, 0.43, -0.13), Vector3(0.255, 0.28, -0.16), Vector3(0.245, 0.14, -0.175), Vector3(0.215, 0.02, -0.2)], [0.1, 0.1, 0.085, 0.0], 0.06, HAIR, Vector3(1, 0, -0.45), TIP)
	# one long strand in front of the left shoulder, held by a ring
	var f := Mk.new(); lock(f, [Vector3(0.03, 0.02, 0.03), Vector3(-0.01, -0.13, -0.01), Vector3(-0.005, -0.28, -0.02), Vector3(0.015, -0.41, -0.05), Vector3(-0.02, -0.56, -0.1), Vector3(0.0, -0.7, -0.09), Vector3(0.05, -0.79, -0.08)], [0.11, 0.12, 0.11, 0.075, 0.1, 0.075, 0.0], 0.065, HAIR, Vector3(-1, 0, -0.6), TIP); f.at(Vector3(0.015, -0.415, -0.05), Vector3(0.3, 0, 0)); f.torus(Vector3.ZERO, 0.042, 0.02, CORAL, 7, 4)
	hang("strand", f, Vector3(-0.245, 0.41, -0.155), "head", {"front": true, "free": 0.025, "side": 0.8})
	# everything else is combed back from the temples, and becomes the braid
	var knot := Vector3(0.02, 0.27, 0.3)
	for q in [[-0.2, 0.47, 0.06, -0.15, 0.43, 0.27, 0.13], [0.2, 0.47, 0.06, 0.15, 0.43, 0.27, 0.13], [-0.02, 0.53, 0.12, -0.01, 0.44, 0.275, 0.14]]: lock(h, [Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), knot + Vector3(q[3] * 0.3, 0.06, 0.01), knot], [q[6], q[6] * 1.1, q[6] * 0.8, 0.05], 0.07, HAIR if q[0] > -0.1 else shade, Vector3(q[0], 0.2, 1), HAIR.lerp(TIP, 0.15))
	for s in [-1.0, 1.0]: for y in [0.33, 0.2]: lock(h, [Vector3(s * 0.235, y + 0.07, -0.08), Vector3(s * 0.25, y + 0.02, 0.09), Vector3(s * 0.2, y - 0.02, 0.265), Vector3(s * 0.09 + 0.02, lerpf(y, 0.27, 0.6), 0.3), knot], [0.06, 0.12, 0.13, 0.11, 0.04], 0.06, HAIR if y > 0.3 else shade, Vector3(s, 0, 0.9), HAIR.lerp(TIP, 0.2))
	for i in 4: lock(h, [Vector3(-0.19 + i * 0.07, 0.14, 0.25), Vector3(-0.2 + i * 0.08, 0.04, 0.28), Vector3(-0.21 + i * 0.09, -0.05 - 0.04 * (i % 2), 0.25)], [0.09, 0.1, 0.0], 0.05, HAIR if i % 2 else shade, Vector3(0, 0, 1), HAIR.lerp(TIP, 0.6))
	bow(h, knot + Vector3(-0.02, 0.05, 0.07), 0.3, CORAL, Vector3(0, 0, 0.25))
	for i in 4: var u := i / 3.0; _link(h, Vector3(lerpf(0.05, 0.25, u), lerpf(0.2, -0.04, u), 0.31 - 0.03 * u), 0.55, lerpf(0.125, 0.14, u), HAIR, i)
	# it comes round over the right shoulder, and ends at the knee, where the skating begins
	var l := [[0.142, 3, 0.0], [0.126, 3, 0.12], [0.106, 2, 0.35]]; var on := "body"; var at := Vector3(0.27, 0.6, -0.2)
	for p in 3:
		var k := Mk.new(); var r: float = l[p][0]; var n: int = l[p][1]; var step := r * 0.86
		for i in n: var u: float = l[p][2] + 0.18 * i / n; _link(k, Vector3(0, -step * (i + 0.3), 0), 0.0, r * (1.0 - 0.1 * i / n), HAIR.lerp(TIP, u), i)
		for i in 2: k.at(Vector3(0.055 - 0.11 * i, -step * (0.9 + 1.3 * i), -r * 0.78), Vector3(0.5, 0, 0.5 - i)); _gem(k, 0.038, 0.11, G() if (i + p) % 2 else ICE)
		if p == 2: k.at(Vector3(0, -step * n, 0)); k.torus(Vector3.ZERO, 0.055, 0.025, CORAL, 8, 4); k.at(); for i in 3: lock(k, [Vector3(0, -step * n, 0), Vector3((i - 1) * 0.06, -step * (n + 0.9), -0.01), Vector3((i - 1) * 0.05, -step * (n + 1.9 + 0.3 * (i % 2)), 0.0)], [0.06, 0.085, 0.0], 0.06, TIP, Vector3(0, 0, -1), ROYAL)
		hang("braid%d" % p, k, at, on, {"front": true, "free": 0.03, "soft": 0.7, "side": 1.2, "turn": Vector3(0.03, 0, [0.25, -0.1, -0.13][p])}); on = "braid%d" % p; at = Vector3(0, -step * n, 0)

func _link(k: Mk, p: Vector3, lean: float, r: float, c: Color, i: int) -> void:
	## One turn of the braid: a strand from the left over a strand from the right.
	for s in [-1.0, 1.0]: k.at(p + Vector3(s * r * 0.42 * cos(lean), s * r * 0.42 * sin(lean) + s * r * 0.1, 0), Vector3(0, 0, s * 0.75 + lean)); k.ball(Vector3.ZERO, Vector3(r * 0.56, r * 0.86, r * 0.74), c if (i % 2 == 0) == (s > 0.0) else c.darkened(0.07), 6, 4)
	k.at()
func _gem(k: Mk, r: float, high: float, c: Color) -> void: k.cyl(Vector3(0, high * 0.3, 0), r, 0.0, high * 0.6, c, 5, false); k.cyl(Vector3(0, -high * 0.2, 0), 0.0, r, high * 0.4, c, 5, false)

func _crown() -> void:
	var h: Mk = m.head; var o := Vector3(0, 0.5, 0.0)
	for i in 9:
		var a := (i - 4) * 0.42; var u := Vector3(sin(a), 0, -cos(a)); var tall: float = [0.1, 0.15, 0.12, 0.21, 0.32, 0.17, 0.25, 0.12, 0.14][i]
		h.at(o + u * 0.222, Vector3(0, -a, 0)); h.box(Vector3.ZERO, Vector3(0.1, 0.035, 0.026), SILVER); h.at(o + u * 0.225 + Vector3.UP * 0.01, Vector3(0.1, -a, -a * 0.16)); var r := 0.047 if i % 2 == 0 else 0.038; h.cyl(Vector3(0, tall * 0.2, 0), r, r * 0.6, tall * 0.4, DEEP, 5, false); h.cyl(Vector3(0, tall * 0.7, 0), r * 0.6, 0.0, tall * 0.6, ICE, 5, false)
		h.at(o + u * 0.232 - Vector3.UP * 0.045, Vector3(0, -a, 0)); h.cyl(Vector3.ZERO, 0.0, 0.016, [0.05, 0.07][i % 2], ICE, 4, false)
	h.at(o + Vector3(0, 0.07, -0.262), Vector3.ZERO); _gem(h, 0.03, 0.11, G()); h.at()

func _dress() -> void:
	# a knitted dress with a collar up to the chin. Two sheep and one winter
	var b: Mk = m.body; torso(KNIT, KNIT2, 0.86, 0.52); b.box(Vector3(0, 0.61, 0), Vector3(0.27, 0.11, 0.26), KNIT2); b.box(Vector3(0, 0.645, 0), Vector3(0.285, 0.05, 0.275), KNIT)
	for q in [[0.2, FLUFF], [0.07, FLUFF]]: b.box(Vector3(0, q[0], -0.166), Vector3(0.515 - q[0] * 0.1, 0.02, 0.02), q[1])
	b.box(Vector3(0, 0.135, -0.16), Vector3(0.5, 0.11, 0.02), ROYAL); for i in 5: star(b, Vector3((i - 2) * 0.098, 0.135, -0.172), 0.042, FLUFF, Vector3.ZERO, 0.014, 4, 0.4)
	b.box(Vector3(0, 0.035, 0), Vector3(0.526, 0.04, 0.35), CORAL); skirt(0.03, 0.30, 0.27, 0.41, KNIT, KNIT2, 20, 0.72); var front := [extra[-2][1], extra[-1][1]]; for i in [-1, -2]: loose[i].much = 0.74
	for q in [[-0.17, 0.372, 0.02, FLUFF], [-0.268, 0.418, 0.06, FLUFF]]:
		for i in 20:
			var mid := (i + 0.5) * TAU / 20.0; var mine := -sin(mid) > 0.45; var k: Mk = b if not mine else front[0] if cos(mid) < 0.0 else front[1]; var l := []; for j in 2: for y in [-0.5, 0.5]: l.append(Vector3(cos((i + j) * TAU / 20.0) * (q[1] - y * q[2] * 0.3), q[0] + y * q[2] - (0.03 if mine else 0.0), sin((i + j) * TAU / 20.0) * (q[1] - y * q[2] * 0.3) * 0.73))
			four(k, l[0], l[2], l[3], l[1], q[3] if i % 2 or q[2] < 0.03 else FLUFF2, l[0] * Vector3(1, 0, 1))
	for i in 4: var a := -PI * 0.5 + (i - 1.5) * 0.4; star(front[0 if i < 2 else 1], Vector3(0, -0.13, 0) + Vector3(cos(a), 0, sin(a) * 0.72) * 0.352, 0.05, FLUFF, Vector3(0.0, atan2(cos(a) * 0.72, sin(a)), 0), 0.02, 6, 0.36)
	arms(KNIT, KNIT, FLUFF, skin, 1.0, 1.06)
	for s in ["l", "r"]: m["arm" + s].box(Vector3(0, -0.27, 0), Vector3(0.19, 0.025, 0.2), FLUFF); m["fore" + s].box(Vector3(0, -0.1, 0), Vector3(0.172, 0.06, 0.182), ROYAL); m["fore" + s].box(Vector3(0, -0.145, 0), Vector3(0.174, 0.016, 0.184), FLUFF); m["fore" + s].box(Vector3(0, -0.24, 0), Vector3(0.195, 0.065, 0.21), FLUFF); m["fore" + s].box(Vector3(0, -0.3, 0), Vector3(0.155, 0.07, 0.175), CORAL)
	# thick tights, thicker leg warmers, and skates
	for s in ["l", "r"]:
		m["leg" + s].box(Vector3(0, -0.2, 0), Vector3(0.19, 0.42, 0.21), NAVY.lightened(0.1)); var f: Mk = m["shin" + s]; f.box(Vector3(0, -0.12, 0), Vector3(0.165, 0.26, 0.185), NAVY)
		for i in 4: f.box(Vector3(0, 0.0 - i * 0.065, 0), Vector3(0.215 + i * 0.012, 0.055, 0.235 + i * 0.014), CORAL if i == 1 else (FLUFF if i % 2 else FLUFF2))
		f.box(Vector3(0, -0.31, 0), Vector3(0.19, 0.14, 0.21), KNIT); f.box(Vector3(0, -0.34, -0.1), Vector3(0.19, 0.08, 0.18), KNIT, 0.86); f.box(Vector3(0, -0.385, -0.05), Vector3(0.2, 0.025, 0.33), NIGHT)
		for i in 2: f.box(Vector3(0, -0.29 - i * 0.035, -0.115 - i * 0.03), Vector3(0.11, 0.014, 0.03), FLUFF)
		f.ball(Vector3(0, -0.285, -0.145), Vector3.ONE * 0.04, CORAL, 6, 4); for z in [-0.15, 0.06]: f.box(Vector3(0, -0.41, z), Vector3(0.05, 0.04, 0.05), SILVER)
		f.box(Vector3(0, -0.442, -0.05), Vector3(0.03, 0.03, 0.44), SILVER); f.box(Vector3(0, -0.463, -0.05), Vector3(0.022, 0.014, 0.46), G()); f.box(Vector3(0, -0.435, -0.28), Vector3(0.03, 0.05, 0.03), SILVER)
	# not hers. She is holding it for somebody
	var w := Mk.new(); w.box(Vector3(0, -0.16, 0), Vector3(0.19, 0.22, 0.075), CORAL, 0.9); w.box(Vector3(0, -0.04, 0), Vector3(0.08, 0.05, 0.05), CORAL.darkened(0.15), 0.8); w.cyl(Vector3(0, 0.0, 0), 0.03, 0.035, 0.035, FLUFF, 6)
	for z in [-1.0, 1.0]: heart(w, Vector3(0, -0.155, z * 0.04), 0.1, FLUFF, Vector3.ZERO, 0.014)
	hang("bottle", w, Vector3(-0.3, 0.02, -0.155), "body", {"free": 0.05, "lift": 0.9, "turn": Vector3(0, 0.45, -0.12)})

func _sheet(k: Mk, where: Callable, rows: Array, v0: float, v1: float, o: Vector3, colors: Dictionary, inside: Color) -> void:
	## A piece of knitting. rows: [how high, what is in it, 48 stitches wide]. where: a place on it, across (-1 to 1) and down.
	var sum := 0.0; for r in rows: sum += r[0]
	var y := v0
	for r in rows:
		var y2: float = y + (v1 - v0) * r[0] / sum; var i := 0
		while i < 48:
			var j := i + 1; while j < 48 and j % 4 and r[1][j] == r[1][i]: j += 1
			var q := [where.call(i / 24.0 - 1.0, y), where.call(j / 24.0 - 1.0, y), where.call(j / 24.0 - 1.0, y2), where.call(i / 24.0 - 1.0, y2)]; var out: Vector3 = (q[0] + q[1]) * 0.5; out = Vector3(out.x * 0.5, 0.05, out.z + 0.1)
			four(k, q[0] - o, q[1] - o, q[2] - o, q[3] - o, colors[r[1][i]], out); i = j
		y = y2
	for j in 4: for i in 12:
		var p := []; for c in [[0, 0], [1, 0], [1, 1], [0, 1]]: p.append(where.call((i + c[0]) / 6.0 - 1.0, lerpf(v0, v1, (j + c[1]) / 4.0)) - o)
		var out: Vector3 = (p[0] + p[2]) * 0.5 + o; four(k, p[0], p[1], p[2], p[3], inside if i % 2 else inside.darkened(0.08), Vector3(-out.x * 0.5, -0.05, -out.z - 0.1))
static func _hangs(u: float, v: float) -> Vector3:
	## The blanket: round the shoulders, in folds down the back, and a good way along the floor.
	## Its two edges are folded forward past the arms, so that she is well inside.
	var far := maxf(absf(u) - 0.8333, 0.0) * 6.0; u = clampf(u / 0.8333, -1.0, 1.0); var a := signf(u) * pow(absf(u), 1.3) * lerpf(1.52, 1.34, v); var w := lerpf(0.5, 0.65, smoothstep(0.0, 1.0, v)); var d := lerpf(0.26, 0.44, pow(v, 0.55)) + 0.28 * smoothstep(0.8, 1.0, v); var fold := 0.03 * v * cos(a * 9.0)
	return Vector3(signf(a) * (pow(absf(sin(a)), 0.75) * (w + fold) - far * 0.05), maxf(0.56 - 1.5 * v, -0.845 + 0.03 * absf(u)), pow(maxf(cos(a), 0.0), 0.62) * (d + fold) - far * lerpf(0.2, 0.26, v))
static func _row(s: String, edge := "ww") -> String: return edge + (s + " ".repeat(44)).left(44) + edge
static func _mid(s: String, sp := 0) -> String: var l := (44 - s.length()) / 2 + sp; return " ".repeat(l) + s + " ".repeat(44 - l - s.length())

func _robe() -> void:
	var c := {" ": ROYAL, "o": FLUFF, "w": KNIT, "d": NIGHT, "i": ICE, "r": CORAL, "h": HAIR, "s": Color("f2c9b4")}
	var top := []; var low := []
	for i in 2: top.append([0.125, _row("")])
	for f in FLAKE: top.append([0.036, _row(_mid(f))])
	top.append([0.06, _row("")])
	# the twelve of them, in a line, holding hands
	low.append([0.06, _row("")]); low.append([0.03, _row("i".repeat(44))]); var folk := ["", "", "", "", ""]
	for i in 11: folk[0] += " r  " if i == 5 else "    "; folk[1] += " s  "; folk[2] += "oooo" if i % 2 else "iiii"; folk[3] += "ooo " if i % 2 else "iii "; folk[4] += "o o " if i % 2 else "i i "
	for f in ["    "] + folk + ["    "]: low.append([0.042, _row((f.repeat(11) if f.length() == 4 else f).replace(" ", "d"))])
	low.append([0.03, _row("i".repeat(44))]); low.append([0.09, _row("")])
	for z in ["oo  ", "  oo"]: low.append([0.032, _row(z.repeat(11))])
	low.append([0.08, _row("")]); low.append([0.08, _row("")]); low.append([0.05, "w".repeat(48)]); low.append([0.05, "o".repeat(48)])
	var cut := 0.47; var o := Vector3(0, 0.56, 0.2); var o2 := Vector3(0, _hangs(0, cut).y, 0.3)
	var k := Mk.new(); _sheet(k, _hangs, top, 0.0, cut, o, c, LINING); hang("blanket", k, o, "body", {"turn": Vector3(-0.09, 0, 0), "lift": 0.62, "free": 0.015, "side": 0.5, "soft": 0.6})
	var q := Mk.new(); _sheet(q, _hangs, low, cut - 0.025, 1.0, o2, c, LINING); for i in 12: var e := _hangs((i + 0.5) / 6.0 - 1.0, 1.0); q.ball(e - o2 + Vector3(0, 0.025, 0), Vector3(0.1, 0.05, 0.07), FLUFF2 if i % 2 else FLUFF, 5, 3)
	for s in [-1.0, 1.0]: for p in 2:      # all along the edge, the good wool
		var w := []; var wide := []; var from := [0.03, cut - 0.02][p] as float; var to := [cut + 0.01, 0.985][p] as float; var n: int = [11, 13][p]
		for i in n: w.append(_hangs(s, lerpf(from, to, i / (n - 1.0))) - (o2 if p else o) + Vector3(s * 0.008 * (i % 3), 0.01, -0.03 * (i % 2))); wide.append(0.155 if i % 2 else 0.1)
		lock(q if p else k, w, wide, 0.12, FLUFF, Vector3(s, 0, -0.25), FLUFF2 if p else Color(0, 0, 0, 0))
	hang("blanket2", q, o2 - o, "blanket", {"turn": Vector3(0.09, 0, 0), "lift": 0.28, "free": 0.02, "side": 0.4, "soft": 0.6})
	# over the shoulders, and the collar, which is mostly cloud
	var b: Mk = m.body; var n := 14
	var way := [[0.2, 0.17, 0.68], [0.36, 0.215, 0.645], [0.49, 0.25, 0.598], [0.525, 0.275, 0.47], [0.55, 0.29, 0.34]]
	for i in n: for v in 4:
		var l := []; for j in 2: for w in 2: var a := ((i + j) / float(n) * 2.0 - 1.0) * 2.2; var e: Array = way[v + w]; var high: float = e[2] + (0.0 if v + w < 4 else 0.06 * pow(sin(a), 2) - 0.03); l.append(Vector3(sin(a) * e[0], high, cos(a) * e[1]))
		var up: Vector3 = l[0] * Vector3(1, 0, 1) + Vector3.UP * (0.4 - v * 0.1); four(b, l[0], l[1], l[3], l[2], ROYAL.darkened(0.04 * (i % 2)), up); four(b, l[0], l[1], l[3], l[2], LINING, -up)
	for i in 13: var a := i * TAU / 13.0; var back := 0.5 + 0.5 * cos(a); b.ball(Vector3(sin(a) * 0.335, lerpf(0.51, 0.69, smoothstep(0.0, 0.7, back)), cos(a) * 0.25), Vector3(0.14, 0.09 + 0.055 * back, 0.11) * (1.0 + 0.12 * (i % 2)), FLUFF if i % 2 == 0 else FLUFF2, 6, 4, 0.1)
	# what holds it together
	b.box(Vector3(0, 0.43, -0.325), Vector3(0.18, 0.13, 0.04), SILVER); b.box(Vector3(0, 0.43, -0.343), Vector3(0.15, 0.1, 0.014), NAVY); b.box(Vector3(-0.059, 0.463, -0.352), Vector3(0.016, 0.016, 0.008), G())
	for e in [[-0.036, 0.0, 0.016, 0.08], [0.01, 0.0, 0.016, 0.08], [0.028, -0.032, 0.036, 0.016], [0.028, 0.0, 0.036, 0.016], [0.028, 0.032, 0.036, 0.016], [0.039, -0.016, 0.014, 0.032]]: b.box(Vector3(0.012 - e[0], 0.43 + e[1], -0.352), Vector3(e[2], e[3], 0.008), G())
	for s in [-1.0, 1.0]: b.ball(Vector3(s * 0.1, 0.43, -0.325), Vector3.ONE * 0.026, CORAL, 6, 4)
