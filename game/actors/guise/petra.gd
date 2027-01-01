extends Guise
## PETRA, THE INSPECTOR. Small, and she glows a little, which is within limits. She wears everything the regulations ask for, two sizes up, and all of it has been
## inspected and has the sticker to prove it. Nobody comes closer than ten metres except Kevin, who has clearance and a hard hat.

const HAIR := Color("3fb58c"); const DARK := Color("24806a"); const COAT := Color("e6b21e"); const SHADE := Color("bf8416"); const HAT := Color("e8862a"); const TAPE := Color("f2c62c"); const RUBBER := Color("3a9a74"); const COAL := Color("32363f")
const PAPER := Color("f4ecd2"); const RED := Color("d84038"); const TIGHTS := Color("37564f"); const WOOD := Color("9a643c"); const TICK := Color("3f9a3a")

func wear() -> void:
	size = 0.9; glow = Color("52d42a"); skin = Color("f0e2bd"); var calm := form == "home"; skull(); gaze({"tall": 0.15, "wide": 0.126, "tilt": 0.02 if calm else 0.2, "y": 0.22, "lash": Color("1c463c"), "light": [Color("143c20"), Color("1f6a30"), Color("34a03a"), Color("62d44a")]}); mouth("smirk" if calm else "pout")
	for s in [-2, -1]: var e: Mk = extra[s - 1][1]; e.at(); e.box(Vector3(0, -0.012, -0.0052), Vector3(0.034, 0.062, 0.02), Color("123a26"))
	if calm: for s in [-1.0, 1.0]: m.head.box(Vector3(s * 0.135, 0.098, -0.2), Vector3(0.085, 0.034, 0.008), skin.lerp(Color("ff8f6a"), 0.55))      # somebody has shaken her hand
	for s in [-1.0, 1.0]: for q in [[0.075, 0.118], [0.118, 0.1], [0.16, 0.12]]: m.head.at(Vector3(s * q[0], q[1], -0.204), Vector3(0, 0, PI * 0.25)); m.head.box(Vector3.ZERO, Vector3(0.018, 0.018, 0.01), G())      # within limits
	for s in [-1.0, 1.0]: m.head.at(Vector3(s * 0.098, 0.334 if calm else 0.318, -0.236), Vector3(0, 0, s * (0.12 if calm else 0.42))); m.head.box(Vector3(s * 0.005, 0, 0), Vector3(0.125, 0.032, 0.03), DARK.darkened(0.45))      # over the hair, so that nobody can miss them
	m.head.at(); _hair(); _hat(); _coat(calm); _kit(calm); _kevin()

func _hair() -> void:
	var h: Mk = m.head; cap(HAIR, 0.1); nape(DARK, 0.1, 0.09); sides(HAIR, 0.16, -0.11); fringe(HAIR, [[0.15, 0.19, 0.25, 0.11], [0.08, 0.11, 0.3, 0.1], [0.01, 0.0, 0.265, 0.1], [-0.07, -0.08, 0.305, 0.1], [-0.14, -0.18, 0.24, 0.12]], 0.4)
	for i in 5: var x := (i - 2) * 0.088; lock(h, [Vector3(x, 0.4, 0.2), Vector3(x * 1.04, 0.3, 0.268), Vector3(x * 1.06, 0.17, 0.268), Vector3(x * 1.0, 0.1 - 0.02 * (i % 2), 0.235)], [0.092, 0.098, 0.096, 0.04], 0.05, HAIR if i % 2 else HAIR.lerp(DARK, 0.45), Vector3(x * 0.6, 0, 1))      # cut by herself, with a ruler
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.2, 0.38, 0.13), Vector3(s * 0.25, 0.27, 0.15), Vector3(s * 0.245, 0.15, 0.15), Vector3(s * 0.225, 0.07, 0.14)], [0.14, 0.15, 0.13, 0.04], 0.05, HAIR.lerp(DARK, 0.25), Vector3(s, 0, 0.2))
	# and two bunches, tied so tight that they stand
	var p := Mk.new()
	for s in [-1.0, 1.0]:
		p.at(Vector3(s * 0.1, 0.0, 0.02), Vector3(PI * 0.5 - 0.5, s * 0.5, 0)); p.cyl(Vector3.ZERO, 0.056, 0.056, 0.045, TAPE, 7); p.at()
		lock(p, [Vector3(s * 0.1, 0.0, 0.0), Vector3(s * 0.125, 0.0, 0.07), Vector3(s * 0.155, -0.045, 0.13), Vector3(s * 0.18, -0.11, 0.155), Vector3(s * 0.215, -0.15, 0.2)], [0.06, 0.12, 0.14, 0.1, 0.025], 0.1, HAIR, Vector3(s * 0.25, 0.7, 1), Color("8fe0b4")); p.ball(Vector3(s * 0.218, -0.153, 0.205), Vector3.ONE * 0.03, G(), 6, 4)
	beat("tail", p, Vector3(0, 0.25, 0.265), "head", {"axis": Vector3(1, 0, 0), "by": 0.05, "hz": 4.0, "run": 2.5, "ph": 0.8})
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.21, 0.4, -0.12), Vector3(s * 0.235, 0.24, -0.16), Vector3(s * 0.225, 0.08, -0.17), Vector3(s * 0.26, 0.02, -0.19)], [0.09, 0.1, 0.07, 0.0], 0.05, HAIR, Vector3(s, 0, -0.5), Color("8fe0b4"))
	# two tufts that no hat can hold
	for s in [-1.0, 1.0]:
		var t := Mk.new(); for q in [[[0.0, 0.0], [0.13, 0.03], [0.24, 0.13], [0.27, 0.3], [0.36, 0.44], [0.47, 0.47]], [[0.0, -0.02], [0.14, -0.03], [0.28, 0.03], [0.38, 0.16], [0.5, 0.2]], [[0.0, -0.03], [0.12, -0.09], [0.25, -0.1], [0.38, -0.03]]]:
			var n: int = 6 - q.size(); var l: Array = q.map(func(p): return Vector3(s * p[0], p[1], 0.012 * n)); var w: Array = [[0.09, 0.14, 0.15, 0.115, 0.09, 0.03], [0.08, 0.13, 0.12, 0.08, 0.0], [0.08, 0.11, 0.09, 0.0]][n]; lock(t, l, w, 0.1 - n * 0.015, [HAIR, HAIR.lerp(DARK, 0.4), DARK][n], Vector3(0, 0.1, -1), Color("8fe0b4"))
		t.at(); t.ball(Vector3(s * 0.49, 0.475, 0), Vector3(0.05, 0.05, 0.05), G(), 7, 5); t.at(Vector3(s * 0.05, -0.01, 0.01), Vector3(0, 0, PI * 0.5)); t.cyl(Vector3.ZERO, 0.08, 0.08, 0.045, TAPE, 7); t.at()
		beat("tuft" + ("l" if s < 0 else "r"), t, Vector3(s * 0.235, 0.27, 0.08), "head", {"by": 0.05, "hz": 5.0, "run": 3.0, "ph": 0.0 if s < 0 else 1.6})

static func okay(k: Mk, p: Vector3, turn := Vector3.ZERO, s := 1.0) -> void:
	## Inspected.
	k.at(p, turn); k.box(Vector3.ZERO, Vector3(0.1, 0.075, 0.008) * s, PAPER); k.box(Vector3(0, 0, -0.003) * s, Vector3(0.088, 0.063, 0.008) * s, TICK); var b := Basis.from_euler(turn); k.at(p + b * Vector3(0.017, -0.004, -0.008) * s, Basis(b * Basis(Vector3.BACK, 0.75)).get_euler()); k.box(Vector3.ZERO, Vector3(0.034, 0.014, 0.006) * s, PAPER); k.at(p + b * Vector3(-0.012, 0.004, -0.008) * s, Basis(b * Basis(Vector3.BACK, -0.9)).get_euler()); k.box(Vector3.ZERO, Vector3(0.056, 0.014, 0.006) * s, PAPER); k.at()

static func shell(k: Mk, r: float, c: Color, seg := 12) -> void:
	## A hard hat, r wide, from where k is at.
	var o := [[1.0, 0.0], [0.97, 0.3], [0.84, 0.58], [0.58, 0.78], [0.25, 0.87], [0.0, 0.88]]
	for i in 5: k.cyl(Vector3(0, (o[i][1] + o[i + 1][1]) * 0.5 * r, 0), o[i][0] * r, o[i + 1][0] * r, (o[i + 1][1] - o[i][1]) * r, c, seg, false)
	k.cyl(Vector3(0, 0, 0), 1.16 * r, 1.16 * r, 0.1 * r, c.darkened(0.14), seg); k.box(Vector3(0, -0.01 * r, -1.02 * r), Vector3(1.1, 0.1, 0.62) * r, c.darkened(0.14))
	for x in [-0.3, 0.0, 0.3]:
		var l := []; for i in 7: var a := -1.25 + i * 2.5 / 6.0; var w := sqrt(1.0 - x * x * 0.9); l.append(k.xf * (Vector3(x, cos(a) * 0.9 * w + (0.06 if x == 0.0 else 0.0), sin(a) * w) * r))
		var keep := k.xf; k.at(); for i in 6: var p: Vector3 = l[i]; var q: Vector3 = l[i + 1]; var mid := keep * Vector3.ZERO; lock(k, [p, q], [0.17 * r, 0.17 * r], 0.12 * r, c.lightened(0.18), (p + q) * 0.5 - mid)
		k.xf = keep

func _hat() -> void:
	var h: Mk = m.head; var set := Vector3(0.1, 0, -0.07); h.at(Vector3(0, 0.395, 0.0), set); shell(h, 0.37, HAT, 14)
	h.at(Vector3(0, 0.395, 0.0), set); h.box(Vector3(0, 0.14, -0.375), Vector3(0.2, 0.17, 0.07), COAL); h.box(Vector3(0, 0.14, -0.415), Vector3(0.15, 0.12, 0.03), G()); h.box(Vector3(0, 0.235, -0.37), Vector3(0.22, 0.03, 0.11), COAL.lightened(0.15)); h.cyl(Vector3(0, 0.05, 0), 0.378, 0.376, 0.045, COAL, 14, false)
	h.cyl(Vector3(0, 0.34, 0), 0.15, 0.135, 0.05, COAL, 10); h.cyl(Vector3(0, 0.372, 0), 0.125, 0.125, 0.02, Color("c8d0d8"), 10)
	h.at(); okay(h, Vector3(-0.235, 0.525, -0.275), Vector3(0.45, 0.72, 0.1), 1.25); okay(h, Vector3(0.205, 0.53, 0.268), Vector3(0.35, PI + 0.65, 0), 1.2)
	word(h, "4", Vector3(0.0, 0.53, 0.375), 0.03, PAPER, Vector3(-0.28, 0, 0))      # reactor four
	# it has been going round since that day
	var b := Mk.new(); var glass := Color("e03c22"); b.cyl(Vector3(0, -0.01, 0), 0.108, 0.104, 0.1, glass, 10, false); b.cyl(Vector3(0, 0.06, 0), 0.104, 0.07, 0.045, glass.lightened(0.12), 10, false); b.cyl(Vector3(0, 0.092, 0), 0.07, 0.02, 0.02, glass.lightened(0.25), 10)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.06, -0.005, 0), Vector3(0.11, 0.074, 0.1), COAL); b.box(Vector3(s * 0.064, -0.005, 0), Vector3(0.11, 0.056, 0.08), G())
	float_("alarm", b, Vector3(0.03, 0.828, 0.04), "head", {"bob": 0.0, "spin": 5.0, "turn": Vector3(0.1, 0, -0.07)})

func _coat(calm: bool) -> void:
	var b: Mk = m.body; b.box(Vector3(0, 0.33, 0), Vector3(0.58, 0.56, 0.38), COAT, 0.88); b.box(Vector3(0, -0.02, 0), Vector3(0.46, 0.16, 0.3), TIGHTS)
	skirt(0.1, 0.2, 0.325, 0.405, COAT, COAT.darkened(0.07), 16, 0.74); var n := extra.size(); skirt(-0.1, 0.055, 0.407, 0.43, COAL, TAPE, 24, 0.74)
	for i in 2:      # the stripe goes up with the front it is sewn on
		var top: Mk = extra[n - 2 + i][1]; var hem: Mk = extra[n + i][1]; for v in hem.v: top.v.append(v + Vector3(0, -0.2, 0))
		top.n.append_array(hem.n); top.c.append_array(hem.c)
	extra.resize(n); loose.resize(loose.size() - 2)
	b.box(Vector3(0, 0.33, -0.19), Vector3(0.11, 0.5, 0.045), SHADE); for y in [0.47, 0.33, 0.13]: b.box(Vector3(0.0, y, -0.217), Vector3(0.13, 0.035, 0.02), COAL); b.box(Vector3(0.045, y, -0.226), Vector3(0.03, 0.05, 0.02), Color("c8d0d8"))
	for q in [[0.235, 0.592]]: b.box(Vector3(0, q[0], 0), Vector3(q[1], 0.1, 0.4), Color("b8c0b4")); b.box(Vector3(0, q[0], 0), Vector3(q[1] + 0.01, 0.045, 0.41), G())
	# the collar is up. It is always up
	b.box(Vector3(0, 0.69, 0.235), Vector3(0.58, 0.22, 0.05), COAT, 1.06); b.box(Vector3(0, 0.69, 0.207), Vector3(0.54, 0.2, 0.02), SHADE, 1.06)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.28, 0.67, 0.02), Vector3(0.05, 0.18, 0.44), COAT); b.at(Vector3(s * 0.165, 0.645, -0.232), Vector3(0.12, -s * 0.18, s * 0.22)); b.box(Vector3.ZERO, Vector3(0.25, 0.13, 0.045), COAT); b.box(Vector3(0, 0.055, -0.002), Vector3(0.25, 0.022, 0.055), SHADE); b.at()
	b.box(Vector3(0, 0.6, 0), Vector3(0.5, 0.08, 0.42), SHADE)
	# big gloves. Somebody might want to shake hands
	arms(COAT, COAT.darkened(0.05), SHADE, RUBBER, 1.28, 1.25)
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var f: Mk = m["fore" + s]; m["arm" + s].box(Vector3(0, -0.21, 0), Vector3(0.235, 0.075, 0.245), Color("b8c0b4")); m["arm" + s].box(Vector3(0, -0.21, 0), Vector3(0.245, 0.032, 0.255), G()); var bare: bool = calm and s == "r"
		if bare: f.box(Vector3(0, -0.32, 0), Vector3(0.145, 0.145, 0.165), skin)
		else: f.box(Vector3(0, -0.325, 0), Vector3(0.18, 0.17, 0.2), RUBBER); f.box(Vector3(0, -0.245, 0), Vector3(0.215, 0.045, 0.235), Color("7fd0a4")); f.box(Vector3(x * -0.09, -0.3, -0.06), Vector3(0.055, 0.1, 0.075), RUBBER.darkened(0.08)); f.box(Vector3(x * 0.093, -0.33, 0), Vector3(0.01, 0.06, 0.1), Color("7fd0a4"))
	okay(m.armr, Vector3(0.113, -0.09, 0), Vector3(0, -PI * 0.5, 0), 1.1)
	for s in ["l", "r"]:
		m["leg" + s].box(Vector3(0, -0.2, 0), Vector3(0.2, 0.42, 0.22), TIGHTS); var f: Mk = m["shin" + s]; f.box(Vector3(0, -0.1, 0), Vector3(0.175, 0.2, 0.195), TIGHTS); f.box(Vector3(0, -0.28, 0), Vector3(0.235, 0.27, 0.255), RUBBER, 1.05); f.box(Vector3(0, -0.14, 0), Vector3(0.262, 0.045, 0.285), Color("7fd0a4")); f.box(Vector3(0, -0.385, -0.085), Vector3(0.25, 0.14, 0.34), RUBBER, 0.9); f.box(Vector3(0, -0.44, -0.06), Vector3(0.268, 0.07, 0.42), COAL); f.box(Vector3(0, -0.435, -0.06), Vector3(0.274, 0.02, 0.426), G())
		f.box(Vector3(0, -0.395, -0.245), Vector3(0.2, 0.07, 0.045), TAPE); f.box(Vector3(0, -0.1, 0.14), Vector3(0.07, 0.1, 0.02), TAPE)
	okay(m.shinl, Vector3(0, -0.24, -0.137), Vector3(0, 0, PI + 0.1), 1.25); okay(m.shinr, Vector3(0, -0.24, -0.137), Vector3(0, 0, 0.08), 1.25)      # one of them is upside down. Nobody has dared to tell her
	m.legl.box(Vector3(0, -0.37, -0.11), Vector3(0.17, 0.14, 0.05), COAL); m.legl.box(Vector3(0, -0.37, -0.13), Vector3(0.11, 0.08, 0.03), TAPE); m.legr.box(Vector3(0, -0.37, -0.11), Vector3(0.17, 0.14, 0.05), COAL); m.legr.box(Vector3(0, -0.37, -0.13), Vector3(0.11, 0.08, 0.03), TAPE)

func _kit(calm: bool) -> void:
	var b: Mk = m.body; b.box(Vector3(0, 0.065, 0), Vector3(0.645, 0.07, 0.475), COAL); b.box(Vector3(0, 0.065, -0.24), Vector3(0.12, 0.09, 0.03), Color("c8d0d8")); b.box(Vector3(0, 0.065, -0.25), Vector3(0.07, 0.045, 0.03), G())
	# the counter, which has an opinion, and two pencils
	b.box(Vector3(-0.19, 0.43, -0.205), Vector3(0.16, 0.14, 0.06), COAL); b.box(Vector3(-0.19, 0.445, -0.232), Vector3(0.12, 0.075, 0.02), G()); b.at(Vector3(-0.175, 0.44, -0.244), Vector3(0, 0, -0.6)); b.box(Vector3.ZERO, Vector3(0.012, 0.07, 0.008), COAL); b.at(); b.cyl(Vector3(-0.225, 0.385, -0.236), 0.012, 0.012, 0.02, RED, 5); b.ball(Vector3(-0.155, 0.38, -0.236), Vector3.ONE * 0.014, RED, 5, 3)
	b.box(Vector3(0.18, 0.42, -0.2), Vector3(0.14, 0.12, 0.03), SHADE); for i in 2: b.box(Vector3(0.15 + i * 0.045, 0.495, -0.2), Vector3(0.02, 0.09, 0.02), [RED, TICK][i]); b.box(Vector3(0.15 + i * 0.045, 0.55, -0.2), Vector3(0.02, 0.03, 0.02), PAPER, 0.1)
	# PASS, which is nearly worn through, and the other one
	for s in [-1.0, 1.0]:
		var w := Mk.new(); var bad: bool = s < 0; w.cyl(Vector3(0, -0.03, 0), 0.01, 0.01, 0.06, COAL, 4); w.ball(Vector3(0, -0.08, 0), Vector3(0.045, 0.04, 0.045), WOOD, 7, 4); w.cyl(Vector3(0, -0.125, 0), 0.032, 0.022, 0.07, WOOD, 6); w.box(Vector3(0, -0.185, 0), Vector3(0.19, 0.08, 0.11), RED if bad else TICK); w.box(Vector3(0, -0.232, 0), Vector3(0.18, 0.02, 0.1), COAL if not bad or calm else Color("f0a8a0")); word(w, "FAIL" if bad else "PASS", Vector3(0, -0.185, -0.058), 0.0115, PAPER)
		if bad and not calm: bow(w, Vector3(0, -0.118, -0.045), 0.15, PAPER, Vector3.ZERO, RED)      # never used. Some nights she takes it out and looks at it
		hang("stamp" + ("l" if bad else "r"), w, Vector3(s * 0.255, -0.05, -0.285), "skirt" + ("l" if bad else "r"), {"front": true, "free": 0.05, "soft": 1.4, "turn": Vector3(0, -s * 0.3, 0)})
	# tape measure and whistle
	var t := Mk.new(); t.at(Vector3(0, -0.11, 0), Vector3(0, 0, PI * 0.5)); t.cyl(Vector3.ZERO, 0.085, 0.085, 0.075, HAT, 10); t.cyl(Vector3.ZERO, 0.05, 0.05, 0.085, PAPER, 8); t.at(); t.box(Vector3(0, -0.02, 0), Vector3(0.03, 0.05, 0.04), COAL); t.box(Vector3(0, -0.27, 0.075), Vector3(0.045, 0.28, 0.012), TAPE); for i in 6: t.box(Vector3(0.008, -0.17 - i * 0.04, 0.075), Vector3(0.03, 0.008, 0.016), COAL); t.box(Vector3(0, -0.415, 0.07), Vector3(0.05, 0.014, 0.03), Color("c8d0d8"))
	hang("measure", t, Vector3(0.345, 0.05, 0.02), "body", {"free": 0.06, "lift": 0.8, "soft": 1.3})
	var e := Mk.new(); for s in [-1.0, 1.0]: rod(e, Vector3(s * 0.05, 0.02, 0.02), Vector3(0, -0.1, 0), 0.006, RED, 4)
	e.at(Vector3(0.005, -0.13, 0), Vector3(PI * 0.5, 0, 0)); e.cyl(Vector3.ZERO, 0.032, 0.032, 0.04, RED, 8); e.at(); e.box(Vector3(-0.035, -0.11, 0), Vector3(0.06, 0.026, 0.036), RED.lightened(0.15)); hang("whistle", e, Vector3(0, 0.6, -0.24), "body", {"front": true, "free": 0.06, "soft": 1.6})
	# how close you may come, for whoever is behind her
	var g := Mk.new(); rod(g, Vector3(-0.17, -0.06, 0), Vector3(0, 0.04, -0.02), 0.008, COAL, 4); rod(g, Vector3(0.17, -0.06, 0), Vector3(0, 0.04, -0.02), 0.008, COAL, 4); g.box(Vector3(0, -0.2, 0), Vector3(0.46, 0.33, 0.025), RED); g.box(Vector3(0, -0.2, 0.006), Vector3(0.41, 0.28, 0.025), PAPER); word(g, "10 M", Vector3(0, -0.15, 0.02), 0.025, COAL, Vector3.ZERO)
	g.box(Vector3(0, -0.285, 0.02), Vector3(0.24, 0.022, 0.01), RED); for s in [-1.0, 1.0]: for z in [-1.0, 1.0]: g.at(Vector3(s * 0.125, -0.285 + z * 0.018, 0.02), Vector3(0, 0, -s * z * 0.75)); g.box(Vector3.ZERO, Vector3(0.065, 0.02, 0.01), RED)
	g.at()
	if calm: g.at(Vector3(-0.08, -0.15, 0.028), Vector3(0, 0, 0.5)); g.box(Vector3.ZERO, Vector3(0.24, 0.024, 0.008), RED); g.at(Vector3(0.12, -0.335, 0.022), Vector3(0, 0, -0.12)); g.box(Vector3.ZERO, Vector3(0.24, 0.14, 0.02), TAPE); g.at(); word(g, "8 M", Vector3(0.12, -0.335, 0.037), 0.019, COAL, Vector3(0, 0, -0.12))      # she knows. She is being reckless
	hang("sign", g, Vector3(0, 0.6, 0.262), "body", {"free": 0.03, "lift": 0.45, "side": 0.5})
	# the rest of a roll, tied at the back
	for s in [-1.0, 1.0]:
		var r := Mk.new(); for i in 7: var y := -i * 0.062; lock(r, [Vector3(s * i * 0.012, y, 0.01 * sin(i * 1.3)), Vector3(s * (i + 1) * 0.012, y - 0.063, 0.01 * sin((i + 1) * 1.3))], [0.085, 0.085], 0.02, TAPE if i % 2 == 0 else COAL)
		hang("tape" + ("l" if s < 0 else "r"), r, Vector3(s * 0.06, 0.05, 0.285), "body", {"lift": 1.0, "free": 0.09, "soft": 1.6, "turn": Vector3(-0.12, 0, s * 0.22)})
	bow(b, Vector3(0, 0.065, 0.285), 0.3, TAPE, Vector3.ZERO, COAL, false); b.box(Vector3(0, 0.065, 0.295), Vector3(0.07, 0.08, 0.07), COAL)

func _kevin() -> void:
	var k := Mk.new(); var c := Color("8a4f2c"); k.ball(Vector3(0, 0.095, 0.01), Vector3(0.115, 0.1, 0.135), c, 9, 6); k.ball(Vector3(0, 0.085, -0.035), Vector3(0.095, 0.08, 0.1), Color("d8a468"), 8, 5); k.box(Vector3(0, 0.12, 0.09), Vector3(0.012, 0.14, 0.11), c.darkened(0.3))
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.042, 0.1, -0.13), Vector3(0.036, 0.046, 0.02), INK); k.box(Vector3(s * 0.042 + 0.007, 0.112, -0.141), Vector3(0.014, 0.014, 0.006), Color.WHITE); k.box(Vector3(s * 0.072, 0.066, -0.122), Vector3(0.024, 0.014, 0.012), PINK); for i in 3: lock(k, [Vector3(s * 0.085, 0.06, -0.06 + i * 0.065), Vector3(s * 0.14, 0.05, -0.07 + i * 0.075), Vector3(s * 0.155, -0.005, -0.075 + i * 0.08)], [0.026, 0.022, 0.016], 0.02, c.darkened(0.2), Vector3.UP)
		k.at(Vector3(s * 0.011, 0.064, -0.134), Vector3(0, 0, s * 0.5)); k.box(Vector3.ZERO, Vector3(0.026, 0.009, 0.01), INK); k.at()
	k.at(Vector3(0, 0.155, -0.005), Vector3(0.12, 0, 0.1)); shell(k, 0.088, TAPE, 9); k.at(Vector3(0, 0.155, -0.005), Vector3(0.12, 0, 0.1)); k.box(Vector3(0, 0.035, -0.09), Vector3(0.05, 0.04, 0.02), G()); k.at()
	float_("kevin", k, Vector3(-0.37, 0.6, -0.03), "body", {"bob": 0.008, "hz": 3.1, "turn": Vector3(0, 0.25, 0.08)})
	var f := Mk.new(); for s in [-1.0, 1.0]: lock(f, [Vector3(s * 0.03, 0, 0), Vector3(s * 0.07, 0.07, -0.08), Vector3(s * 0.13, 0.08, -0.15), Vector3(s * 0.17, 0.03, -0.19)], [0.018, 0.016, 0.014, 0.01], 0.016, c.darkened(0.25), Vector3.UP); f.ball(Vector3(s * 0.17, 0.03, -0.19), Vector3.ONE * 0.015, G(), 5, 3)
	beat("feelers", f, Vector3(0, 0.13, -0.09), "kevin", {"axis": Vector3(1, 0, 0), "by": 0.16, "hz": 3.7, "run": 1.0})
