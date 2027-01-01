extends Guise
## MIMI, SOMEBODY YOU KNOW. She was the light on a hook, and the bell of a jellyfish is the only thing about her that is hers: the bell, the lamp over it and the
## tune. The rest she has put on from memory. Margot's sleeve, Roxy's other sleeve, Bianca's collar, Petra's boot, a card of Odette's, and everybody's face on
## a chain at her hip. The last of them has no face yet. The sticker is for her name. She is still thinking.

const BELL := Color("c64fd6"); const BELL2 := Color("dd7fe6"); const DEEP := Color("57329a"); const NIGHT := Color("3b2474"); const SEA := Color("45b4cf"); const FOAM := Color("a4dfe8"); const ROSE := Color("ef86cf")
const LAV := Color("8d68dc"); const PEARL := Color("d9b8f2")
const GREEN := Color("356b4c"); const COPPER := Color("b4502c"); const SNOW := Color("dcebf5"); const ICE := Color("a9cbe6"); const NEON := Color("9c3f74"); const SOOT := Color("37304a"); const RUBBER := Color("94642a"); const STEEL := Color("b4bfd2"); const OLDGOLD := Color("c2923a"); const RUST := Color("a04c38")

func wear() -> void:
	glow = Color("ff55e0"); high = 2.85; skin = Color("fbdcd8"); skull(); gaze({"tall": 0.168, "tilt": 0.1, "spark": 0.0, "lash": Color("3b2474"), "light": [Color("3c1a78"), Color("6a2eb0"), Color("a84ad8"), Color("e080f0")]}); _look(); brows(DEEP, 0.16, 0.33, 0.012); blush(Color("ff78c0")); mouth("cat", Color("8a2a6a"))
	var h: Mk = m.head; for s in [-1.0, 1.0]: for i in 3: h.box(Vector3(s * (0.115 + i * 0.027), 0.085 - i * 0.004 + 0.012 * (i % 2), -0.203), Vector3(0.014, 0.014, 0.01), G())      # they light up when she hums
	# hair, as far as it is hair
	h.box(Vector3(0, 0.405, 0.02), Vector3(0.44, 0.09, 0.44), BELL.lerp(DEEP, 0.25)); nape(DEEP.lerp(BELL, 0.5), 0.02); sides(DEEP.lerp(BELL, 0.5), 0.03, -0.15)
	fringe(BELL, [[-0.155, -0.2, 0.2, 0.1], [-0.08, -0.115, 0.325, 0.11], [0.0, 0.012, 0.345, 0.12], [0.085, 0.11, 0.32, 0.11], [0.16, 0.195, 0.215, 0.1]], 0.45, ROSE)
	_bell(h, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, 0.385, 0.02))); _veil()
	# a hook, still in it, and a card that somebody is going to miss
	lock(h, [Vector3(0.25, 0.58, -0.16), Vector3(0.275, 0.485, -0.235), Vector3(0.27, 0.4, -0.28), Vector3(0.225, 0.35, -0.325), Vector3(0.17, 0.37, -0.36), Vector3(0.16, 0.42, -0.355)], [0.032, 0.032, 0.034, 0.032, 0.03, 0.0], 0.03, STEEL, Vector3(-0.5, 0, -1)); h.at(Vector3(0.245, 0.597, -0.145), Vector3(PI * 0.5 - 0.3, 0.5, 0)); h.torus(Vector3.ZERO, 0.026, 0.01, STEEL, 8, 4); h.at()
	h.at(Vector3(-0.2, 0.51, -0.23), Vector3(0.45, 0.65, 0.22)); h.box(Vector3.ZERO, Vector3(0.13, 0.085, 0.012), NIGHT); h.box(Vector3(0, 0, -0.008), Vector3(0.11, 0.065, 0.004), Color("8a6ad8")); h.box(Vector3(0, 0.01, -0.012), Vector3(0.05, 0.012, 0.004), SNOW); h.box(Vector3(0, -0.012, -0.012), Vector3(0.07, 0.01, 0.004), SNOW); h.at()
	for s in [-1.0, 1.0]:
		var e := Mk.new(); var l := [Vector3(s * 0.04, 0.2, 0.03), Vector3(s * 0.2, 0.15, 0.06), Vector3(s * 0.255, -0.015, 0.07), Vector3(s * 0.165, -0.155, 0.04)]
		for i in 3: three(e, Vector3(0, 0.03, 0), l[i], ((l[i] as Vector3) + l[i + 1]) * 0.44, SEA if i % 2 else FOAM, Vector3.FORWARD); three(e, Vector3(0, 0.03, 0), ((l[i] as Vector3) + l[i + 1]) * 0.44, l[i + 1], FOAM if i % 2 else SEA, Vector3.FORWARD); three(e, Vector3(0, 0.03, 0.004), l[i], ((l[i] as Vector3) + l[i + 1]) * 0.44, SEA, Vector3.BACK); three(e, Vector3(0, 0.03, 0.004), ((l[i] as Vector3) + l[i + 1]) * 0.44, l[i + 1], SEA, Vector3.BACK)
		for q in l: rod(e, Vector3(0, 0.02, 0), q, 0.011, BELL, 4)
		beat("ear" + ("l" if s < 0.0 else "r"), e, Vector3(s * 0.255, 0.18, -0.07), "head", {"axis": Vector3(0, 1, 0), "by": 0.22, "hz": 2.6, "run": 1.2, "ph": 0.0 if s < 0.0 else PI})
	# the lamp. Whoever she is, this is always her (the one the others get in the fight is in cast/mimi.gd)
	var k := Mk.new(); lock(k, [Vector3(0, -0.03, 0.02), Vector3(0.01, 0.15, 0.04), Vector3(0.03, 0.29, -0.02), Vector3(0.06, 0.34, -0.15), Vector3(0.09, 0.29, -0.28), Vector3(0.1, 0.23, -0.33)], [0.05, 0.042, 0.036, 0.032, 0.028, 0.026], 0.035, DEEP.lightened(0.12), Vector3(1, 0, 0), BELL); beat("stalk", k, Vector3(0, 0.66, 0.05), "head", {"axis": Vector3(1, 0, 0), "by": 0.05, "hz": 1.7, "run": 1.5})
	var o := Mk.new(); o.cyl(Vector3(0, -0.02, 0), 0.05, 0.02, 0.05, DEEP, 7); o.ball(Vector3(0, -0.105, 0), Vector3.ONE * 0.088, G(), 9, 6); o.at(Vector3(0, -0.105, 0), Vector3(0.35, 0, 0.2)); o.torus(Vector3.ZERO, 0.1, 0.013, ROSE, 12, 4); o.at(); hang("lamp", o, Vector3(0.1, 0.235, -0.33), "stalk", {"lift": 0.5, "free": 0.12, "soft": 1.4})
	_dress()

func _look() -> void:
	## One star and one ring. She has never noticed.
	for q in extra:
		if q[0] == "eyel": var e: Mk = q[1]; star(e, Vector3(0.002, 0.022, -0.016), 0.05, Color.WHITE, Vector3.ZERO, 0.01, 4, 0.4); e.box(Vector3(-0.025, -0.05, -0.016), Vector3(0.018, 0.018, 0.008), Color.WHITE)
		if q[0] == "eyer": var e: Mk = q[1]; e.at(Vector3(0, 0.014, -0.016), Vector3(PI * 0.5, 0, 0)); e.torus(Vector3.ZERO, 0.03, 0.008, Color.WHITE, 8, 4); e.at(); e.box(Vector3(-0.025, -0.05, -0.016), Vector3(0.018, 0.018, 0.008), Color.WHITE)
func _bell(k: Mk, t: Transform3D) -> void:
	## Smooth on top, with a light in each quarter, a hem that never lies flat, and a paler one under it.
	var n := 20; var rings := [[0.0, 0.0], [0.13, 0.0], [0.235, 0.0], [0.3, 0.0], [0.335, 0.012], [0.355, 0.028]]; var up := [0.3, 0.28, 0.215, 0.115, 0.02, -0.05]; var l := []; k.xf = t
	for j in 6: l.append([]); for i in n: var a := i * TAU / n; var r: float = rings[j][0] + rings[j][1] * (1.0 if i % 2 else -1.0); l[j].append(Vector3(cos(a) * r, up[j] + (rings[j][1] * (-0.9 if i % 2 else 0.9)), sin(a) * r))
	for j in 5: for i in n: var a: Vector3 = l[j][i]; var b: Vector3 = l[j][(i + 1) % n]; var d: Vector3 = l[j + 1][(i + 1) % n]; var e: Vector3 = l[j + 1][i]; var c := [BELL.lerp(DEEP, 0.4), BELL.lerp(DEEP, 0.3), BELL.lerp(DEEP, 0.1), BELL, ROSE][j] as Color; four(k, a, b, d, e, c if (i / 2) % 2 or j == 4 else c.lightened(0.09), (a + b + d + e) * 0.25 + Vector3(0, 0.05, 0))
	for i in n: three(k, Vector3(0, -0.01, 0), l[5][i], l[5][(i + 1) % n], DEEP, Vector3.DOWN)
	for i in n:
		var a := i * TAU / n; var b := (i + 1) * TAU / n; if -sin((a + b) * 0.5) > 0.55: continue
		var x := 1.0 if i % 2 else -1.0; var u := Vector3(cos(a), 0, sin(a)); var w := Vector3(cos(b), 0, sin(b)); var o := Vector3(0, -0.005, 0); var p := Vector3(0, -0.1 + 0.018 * x, 0); var q := Vector3(0, -0.1 - 0.018 * x, 0); four(k, o + u * 0.31, o + w * 0.31, q + w * (0.335 + 0.022 * x), p + u * (0.335 - 0.022 * x), PEARL if i % 2 else FOAM, u + w); four(k, o + u * 0.3, o + w * 0.3, q + w * (0.325 + 0.022 * x), p + u * (0.325 - 0.022 * x), DEEP, -u - w)
	for i in 4: var a := PI * 0.25 + i * PI * 0.5; k.xf = t * Transform3D(Basis.from_euler(Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)), Vector3(cos(a) * 0.135, 0.272, sin(a) * 0.135)); k.torus(Vector3.ZERO, 0.052, 0.014, G(), 8, 4)
	for i in 10: var a := (i + 0.5) * TAU / 10.0; k.xf = t * Transform3D(Basis(), Vector3(cos(a) * 0.325, 0.045, sin(a) * 0.325)); k.ball(Vector3.ZERO, Vector3.ONE * 0.02, G(), 5, 3)
	k.at()
func _band(k: Mk, way: Array, wide: Array, c: Color, tip: Color, out: Vector3, lit := false, wave := 0.0) -> void:
	## A ribbon as thin as water. Its two halves catch the light differently. lit: a bright thread down the middle. wave: an edge that ripples.
	var l := []; var n := way.size()
	for i in n:
		var t: Vector3 = ((way[mini(i + 1, n - 1)] as Vector3) - way[maxi(i - 1, 0)]).normalized(); var x := t.cross(out).normalized(); var z := x.cross(t).normalized(); z = z if z.dot(out) > 0.0 else -z; var w: float = wide[i] * 0.5 * (1.0 + wave * (1.0 if i % 2 else -1.0)); var mid := minf(0.009 if lit else 0.0, w); var dip := z * (0.014 + 0.014 * signf(wave) * (1.0 if i % 2 else -1.0)) * minf(w * 20.0, 1.0)
		l.append([(way[i] as Vector3) - x * w - dip, (way[i] as Vector3) - x * mid, (way[i] as Vector3) + x * mid, (way[i] as Vector3) + x * w - dip, z])
	for i in n - 1:
		var a: Array = l[i]; var b: Array = l[i + 1]; var z: Vector3 = a[4]; var q := c.lerp(tip, smoothstep(0.1, 1.0, (i + 0.5) / (n - 1)))
		for s in [1.0, -1.0]: var o: Vector3 = z * 0.007 * s; four(k, a[0] + o, a[1] + o, b[1] + o, b[0] + o, q, z * s); four(k, a[2] + o, a[3] + o, b[3] + o, b[2] + o, q.lightened(0.16), z * s); if lit and s > 0.0: four(k, a[1] + o, a[2] + o, b[2] + o, b[1] + o, G(), z)
func _veil() -> void:
	## What hangs down from it, from one ear round to the other: ribbons with a light in them, and between them softer ones that ripple.
	var v := Mk.new(); var w := Mk.new()
	for i in 6:
		var g: float = [-1.6, -0.92, -0.3, 0.3, 0.92, 1.6][i]; var u := Vector3(sin(g), 0, cos(g)); var p := Vector3(u.x * 0.285, 0.0, u.z * 0.27 - 0.18); var side := Vector3(u.z, 0, -u.x) * 0.03 * (1.0 if i % 2 else -1.0); var far: float = [0.62, 0.82, 1.02, 0.94, 0.86, 0.58][i]
		var l := []; var wide := []; for j in 11: var f := j / 10.0; l.append(p + u * (0.035 * sin(f * 2.4)) + side * sin(f * 7.5) + Vector3(0, 0.02 - f * far, 0)); wide.append(0.2 * (1.0 - pow(f, 2.6)) * lerpf(0.8, 1.0, sin(f * PI)))
		_band(v, l, wide, [LAV, FOAM, LAV, FOAM, LAV, BELL][i], [PEARL, LAV, FOAM, BELL2, PEARL, FOAM][i], u, false, 0.17)
	for i in 7:
		var g: float = [-1.98, -1.25, -0.6, 0.0, 0.6, 1.25, 1.98][i]; var u := Vector3(sin(g), 0, cos(g)); var p := Vector3(u.x * 0.3, -0.02, u.z * 0.295 - 0.18); var c: Color = [LAV, BELL, ROSE, BELL, LAV, ROSE, BELL][i]; var z: Color = [FOAM, PEARL, FOAM, FOAM, PEARL, FOAM, PEARL][i]; var x := signf(g) if i != 3 else 1.0; var mid := c.lerp(z, 0.35); var t := absf(i - 3.0) / 3.0
		var side := Vector3(u.z, 0, -u.x) * 0.03 * (1.0 if i % 2 else -1.0); var s := p + u * 0.075 + side
		_band(v, [p + Vector3(0, 0.03, 0), p + u * 0.045 + side + Vector3(0, -0.17, 0), p + u * 0.065 - side + Vector3(0, -0.4, 0), s + Vector3(0, -0.62, 0)], [0.1, 0.145, 0.13, 0.11], c, mid, u, true)
		var far := 0.1 + 0.2 * t; var o := s * Vector3(1, 0, 1); _band(w, [o + Vector3(0, 0.02, 0), o + Vector3(-side.x * 1.5, -far * 0.6, 0), o + Vector3(0, -far - 0.06, 0.01), o + Vector3(x * 0.06, -far - 0.16, 0.02), o + Vector3(x * 0.16, -far - 0.155, 0.02), o + Vector3(x * 0.185, -far - 0.06, 0.02), o + Vector3(x * 0.115, -far - 0.04, 0.02)], [0.11, 0.11, 0.1, 0.085, 0.07, 0.052, 0.0], mid, z, u if t < 0.9 else Vector3(0, 0, 1), true)
	hang("veil", v, Vector3(0, 0.34, 0.2), "head", {"lift": 0.55, "free": 0.03, "side": 0.6}); hang("veil2", w, Vector3(0, -0.62, 0.0), "veil", {"lift": 0.4, "free": 0.05, "side": 0.7})
	for s in [-1.0, 1.0]:
		var k := Mk.new(); _band(k, [Vector3(0, 0.05, 0.02), Vector3(s * 0.03, -0.12, -0.02), Vector3(s * -0.005, -0.28, -0.05), Vector3(s * 0.03, -0.44, -0.07), Vector3(s * 0.01, -0.56, -0.07), Vector3(s * 0.06, -0.64, -0.07), Vector3(s * 0.13, -0.61, -0.07), Vector3(s * 0.125, -0.53, -0.07), Vector3(s * 0.08, -0.53, -0.07)], [0.1, 0.12, 0.11, 0.1, 0.09, 0.078, 0.064, 0.048, 0.0], BELL, FOAM, Vector3(s * 0.4, 0, -1), true)
		_band(k, [Vector3(s * 0.05, 0.04, 0.08), Vector3(s * 0.075, -0.06, 0.07), Vector3(s * 0.06, -0.16, 0.06), Vector3(s * 0.05, -0.26, 0.05), Vector3(s * 0.07, -0.35, 0.04), Vector3(s * 0.085, -0.44, 0.04)], [0.1, 0.11, 0.1, 0.085, 0.06, 0.0], LAV, PEARL, Vector3(s, 0, -0.3), false, 0.22)
		hang("lock" + ("l" if s < 0.0 else "r"), k, Vector3(s * 0.225, 0.33, -0.17), "head", {"front": true, "free": 0.04, "side": 0.6})
	var o := Mk.new(); for q in [[0.62, 0.3, 0.3, 0.034], [-0.58, 0.72, 0.25, 0.026], [-0.66, 0.16, -0.2, 0.04], [0.52, 1.05, -0.05, 0.022], [0.1, 0.5, 0.66, 0.03]]: var r: float = q[3]; var at := Vector3(q[0], q[1], q[2]); o.ball(at, Vector3.ONE * r, PEARL, 6, 4); o.box(at + Vector3(-r * 0.38, r * 0.42, -r * 0.55), Vector3.ONE * r * 0.42, Color.WHITE)      # she always has a few bubbles with her, also on land
	float_("bubbles", o, Vector3.ZERO, "body", {"bob": 0.06, "hz": 1.3, "spin": 0.35})

func _dress() -> void:
	# a second bell, for everything below
	var b: Mk = m.body; torso(DEEP, NIGHT, 0.88, 0.52); var n := 20; var prof := [[0.1, 0.25, 0.0], [-0.02, 0.335, 0.0], [-0.14, 0.395, 0.0], [-0.25, 0.42, 0.01], [-0.32, 0.435, 0.026]]; var l := []
	var fl := Mk.new(); var fr := Mk.new(); knee("skirtl", fl, Vector3(0, 0.1, 0), "l"); knee("skirtr", fr, Vector3(0, 0.1, 0), "r"); var up := Vector3(0, 0.1, 0)
	frill(fl, fr, -0.2, 0.27, 0.36, 0.44, LAV, FOAM); frill(fl, fr, -0.16, 0.24, 0.37, 0.455, ROSE, BELL2)
	for j in 5: l.append([]); for i in n: var a := i * TAU / n; var r: float = prof[j][1] + prof[j][2] * (1.0 if i % 2 else -1.0); l[j].append(Vector3(cos(a) * r, prof[j][0] - prof[j][2] * (1.0 if i % 2 else -1.0), sin(a) * r * 0.78))
	for j in 4: for i in n: var c := [DEEP, DEEP, DEEP.lerp(BELL, 0.35), BELL][j] as Color; var q := (i + 1) % n; var mid := (i + 0.5) * TAU / n; var u: Vector3 = l[j][i]; var w: Vector3 = l[j][q]; var front := -sin(mid) > 0.45; var k: Mk = (fl if cos(mid) < 0.0 else fr) if front else b; var o := up if front else Vector3.ZERO; four(k, u - o, w - o, (l[j + 1][q] as Vector3) - o, (l[j + 1][i] as Vector3) - o, c if (i / 2) % 2 else c.lightened(0.07), Vector3(u.x + w.x, 0.05, u.z + w.z)); if front: var z := Vector3(0, 0, 0.012) - o; four(k, u + z, w + z, (l[j + 1][q] as Vector3) + z, (l[j + 1][i] as Vector3) + z, NIGHT, -Vector3(u.x + w.x, 0, u.z + w.z))
	# her tune, all the way round. One of them is wrong, and it is always the same one
	for i in 12:
		var a := -PI * 0.5 + (i - 1) * TAU / 12.0; var y: float = [-0.13, -0.1, -0.15, -0.1, -0.08, -0.11][i % 6]; var bad := i % 6 == 0; var c := Color("ff3d3a") if bad else FOAM; var front := -sin(a) > 0.45; var k: Mk = (fl if cos(a) < 0.0 else fr) if front else b; k.at(Vector3(cos(a) * 0.418, y - 0.03 - (0.1 if front else 0.0), sin(a) * 0.418 * 0.78), Vector3(0.14, -a - PI * 0.5, 0.0 if not bad else 0.35))
		k.ball(Vector3(0, -0.035, 0), Vector3(0.027, 0.021, 0.02), c, 5, 3); k.box(Vector3(0.022, 0.01, 0), Vector3(0.009, 0.085, 0.012), c); k.box(Vector3(0.036, 0.04, 0), Vector3(0.034, 0.02, 0.012), c); k.at()
	b.at(); for s in [-1.0, 1.0]: lock(b, [Vector3(s * 0.2, 0.56, -0.16), Vector3(s * 0.17, 0.35, -0.176), Vector3(s * 0.14, 0.12, -0.182)], [0.035, 0.035, 0.035], 0.02, BELL, Vector3(0, 0, -1)); lock(b, [Vector3(s * 0.17, 0.56, 0.155), Vector3(0, 0.34, 0.178), Vector3(s * -0.17, 0.12, 0.18)], [0.035, 0.035, 0.035], 0.02, SEA, Vector3(0, 0, 1))
	b.box(Vector3(0, 0.1, 0), Vector3(0.5, 0.05, 0.35), SEA)
	# Bianca's collar, only it does not keep her warm
	for i in 11: var a := i * TAU / 11.0; b.ball(Vector3(cos(a) * 0.215, 0.615 - 0.025 * sin(a) * -1.0, sin(a) * 0.17), Vector3(0.088, 0.075, 0.08), SNOW if i % 2 else ICE, 6, 4)
	# who she is
	b.at(Vector3(0.0, 0.35, -0.175), Vector3(0, 0, -0.09)); b.box(Vector3.ZERO, Vector3(0.24, 0.19, 0.02), WHITE); b.box(Vector3(0, 0.065, -0.004), Vector3(0.24, 0.06, 0.02), Color("d8344a")); b.at(); _print(b, "I AM", Vector3(0.006, 0.415, -0.19), 0.0095, Color.WHITE, Vector3(0, PI, 0.09)); _print(b, "?", Vector3(-0.002, 0.322, -0.187), 0.019, NIGHT, Vector3(0, PI, 0.09)); b.at(Vector3(0.07, 0.3, -0.188), Vector3(0, 0, 0.5)); b.box(Vector3.ZERO, Vector3(0.05, 0.008, 0.006), Color("8a6ad8")); b.at(Vector3(-0.07, 0.32, -0.188), Vector3(0, 0, -0.1)); b.box(Vector3.ZERO, Vector3(0.05, 0.008, 0.006), Color("8a6ad8")); b.at()
	# one sleeve is Margot's. The other one is Roxy's
	arm("l", GREEN, GREEN.darkened(0.08), OLDGOLD, skin, 1.1, 1.15); arm("r", NEON, NEON, SOOT, skin); m.arml.box(Vector3(-0.01, 0.02, 0), Vector3(0.25, 0.04, 0.25), RUST, 0.8); m.arml.box(Vector3(-0.01, 0.05, 0), Vector3(0.19, 0.035, 0.22), RUST.darkened(0.12), 0.8); m.forel.box(Vector3(0, -0.215, 0), Vector3(0.23, 0.05, 0.24), OLDGOLD)
	for i in 3: m.armr.box(Vector3(0, -0.06 - i * 0.11, 0), Vector3(0.192, 0.05, 0.204), SOOT); if i < 2: m.forer.box(Vector3(0, -0.06 - i * 0.1, 0), Vector3(0.16, 0.046, 0.17), SOOT)
	m.forer.box(Vector3(-0.0, -0.33, -0.084), Vector3(0.1, 0.05, 0.01), RUBBER)
	leg("l", NIGHT.lightened(0.08), Color("27503c"), Color("6a4030"), OLDGOLD.darkened(0.1)); leg("r", NIGHT.lightened(0.08), RUBBER, RUBBER, SOOT); m.shinl.box(Vector3(0, -0.04, 0), Vector3(0.185, 0.05, 0.205), OLDGOLD); m.shinl.box(Vector3(0, -0.345, -0.13), Vector3(0.12, 0.03, 0.1), OLDGOLD)
	m.shinr.box(Vector3(0, -0.1, 0), Vector3(0.215, 0.07, 0.235), RUBBER.lightened(0.15)); m.shinr.box(Vector3(0, -0.24, 0), Vector3(0.195, 0.24, 0.215), RUBBER); m.shinr.box(Vector3(0, -0.4, -0.215), Vector3(0.19, 0.09, 0.04), RUBBER.darkened(0.2)); m.shinr.at(Vector3(0.1, -0.22, 0.0), Vector3(0.1, 0, 0)); m.shinr.box(Vector3.ZERO, Vector3(0.01, 0.07, 0.09), WHITE); m.shinr.box(Vector3(0.004, 0.0, 0), Vector3(0.01, 0.025, 0.05), Color("4a9a5a")); m.shinr.at()
	# a tail. That one she has kept from before
	var t := Mk.new(); lock(t, [Vector3(0, 0.03, -0.03), Vector3(0, -0.12, 0.06), Vector3(0, -0.28, 0.1), Vector3(0, -0.42, 0.1)], [0.2, 0.19, 0.13, 0.09], 0.12, DEEP.lerp(BELL, 0.35), Vector3(0, 0, 1), BELL)
	for s in [-1.0, 1.0]:
		var r := [Vector3(0, -0.56, 0.1), Vector3(s * 0.11, -0.69, 0.12), Vector3(s * 0.24, -0.72, 0.13), Vector3(s * 0.35, -0.66, 0.13), Vector3(s * 0.27, -0.5, 0.12), Vector3(s * 0.13, -0.42, 0.11)]
		for i in 5: var o := Vector3(0, -0.4, 0.1); var mid: Vector3 = ((r[i] as Vector3) + r[i + 1]) * 0.5; mid = mid.lerp(o, 0.14); for z in [-1.0, 1.0]: three(t, o + Vector3(0, 0, z * 0.02), r[i], mid, SEA if i % 2 else FOAM, Vector3(0, 0, z)); three(t, o + Vector3(0, 0, z * 0.02), mid, r[i + 1], FOAM if i % 2 else SEA, Vector3(0, 0, z))
		for i in 6: rod(t, Vector3(0, -0.4, 0.1), r[i], 0.012, BELL, 4)
	beat("tail", t, Vector3(0, 0.06, 0.24), "body", {"axis": Vector3(0, 0, 1), "by": 0.13, "hz": 2.1, "run": 1.0, "turn": Vector3(-0.25, 0, 0)})
	# everybody, so that she has them with her. The last one is still to come
	var q := Mk.new(); q.at(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)); q.torus(Vector3.ZERO, 0.036, 0.011, GOLD, 8, 4); q.at(); var last := Vector3.ZERO
	for i in 4:
		var at: Vector3 = [Vector3(0.085, -0.125, 0.0), Vector3(-0.085, -0.2, 0.0), Vector3(0.085, -0.31, -0.01), Vector3(-0.075, -0.4, -0.015)][i]; rod(q, last, at + Vector3(0, 0.06, 0.02), 0.008, GOLD, 4); last = at; var o := Mk.new(); _mask(o, Vector3.ZERO, i); var turn := Basis(Vector3.BACK, [0.12, -0.1, 0.08, -0.14][i])
		for e in o.v.size(): q.v.append(turn * o.v[e] * 1.42 + at); q.n.append(turn * o.n[e]); q.c.append(o.c[e])
	hang("masks", q, Vector3(0.07, -0.03, -0.235), "skirtr", {"front": true, "free": 0.04, "soft": 1.5, "lift": 0.0, "turn": Vector3(0.36, -0.1, 0)})
static func _print(k: Mk, w: String, p: Vector3, px: float, c: Color, turn: Vector3) -> void:
	## Letters like word(), but only printed on.
	k.at(p, turn)
	for i in w.length(): for q in 15: if FONT[w[i]][q] == "1": var o := Vector3((i * 4 + q % 3 - (w.length() * 4 - 2) * 0.5) * px, (2 - q / 3) * px, 0); var x := Vector3(px * 0.5, 0, 0); var y := Vector3(0, px * 0.5, 0); four(k, o - x - y, o + x - y, o + x + y, o - x + y, c, Vector3(0, 0, 1))
	k.at()
func _mask(k: Mk, p: Vector3, i: int) -> void:
	var c: Color = [COPPER, NEON, ICE, WHITE][i]; slab(k, PackedVector2Array([Vector2(-0.058, 0.05), Vector2(0.058, 0.05), Vector2(0.062, -0.015), Vector2(0.035, -0.06), Vector2(-0.035, -0.06), Vector2(-0.062, -0.015)]), p, Vector3.ZERO, 0.024, WHITE if i == 3 else Color("ffdcc8")); if i == 3: return
	k.box(p + Vector3(0, 0.048, -0.002), Vector3(0.13, 0.04, 0.034), c); k.box(p + Vector3(-0.056, 0.01, -0.002), Vector3(0.022, 0.07, 0.032), c); k.box(p + Vector3(0.056, 0.01, -0.002), Vector3(0.022, 0.07, 0.032), c)
	for s in [-1.0, 1.0]: k.box(p + Vector3(s * 0.022, 0.0, -0.014), Vector3(0.016, 0.024 if i != 2 else 0.01, 0.006), NIGHT); k.at(p + Vector3(s * 0.022, 0.02, -0.014), Vector3(0, 0, s * [0.5, 0.1, -0.1][i])); k.box(Vector3.ZERO, Vector3(0.024, 0.006, 0.006), c.darkened(0.3)); k.at()
	match i:
		0: k.box(p + Vector3(0, -0.033, -0.014), Vector3(0.024, 0.006, 0.006), Color("8a3a44")); for s in 3: k.box(p + Vector3(-0.03 + s * 0.03, 0.08, 0), Vector3(0.016, 0.035, 0.014), WHITE)
		1: k.box(p + Vector3(0, -0.033, -0.014), Vector3(0.05, 0.014, 0.006), Color("8a3a44")); for s in [-1.0, 1.0]: k.at(p + Vector3(s * 0.035, 0.08, 0), Vector3(0, 0, -s * 0.4)); k.box(Vector3.ZERO, Vector3(0.02, 0.05, 0.02), SOOT, 0.2); k.at()
		2: k.box(p + Vector3(0.004, -0.033, -0.014), Vector3(0.022, 0.006, 0.006), Color("8a3a44")); for s in 3: k.box(p + Vector3(-0.03 + s * 0.03, 0.082, 0), Vector3(0.018, 0.04, 0.014), SNOW, 0.1)
func frill(fl: Mk, fr: Mk, y: float, far: float, top: float, hem: float, a: Color, b: Color, seg := 20, deep := 0.78) -> void:
	## A ruffle under the bell, in waves. Its front goes up with the knees, like the rest.
	var l := []; for i in seg: var u := Vector3(cos(i * TAU / seg), 0, sin(i * TAU / seg) * deep); l.append([Vector3(0, y, 0) + u * top, Vector3(0, y - far * (1.0 if i % 2 else 0.9), 0) + u * hem * (1.0 if i % 2 else 0.88), u])
	for i in seg:
		var p: Array = l[i]; var q: Array = l[(i + 1) % seg]; var mid := (i + 0.5) * TAU / seg; var front := -sin(mid) > 0.45; var k: Mk = (fl if cos(mid) < 0.0 else fr) if front else m.body; var o := Vector3(0, 0.1, 0) if front else Vector3.ZERO; var out: Vector3 = p[2] + q[2]; var z := -out.normalized() * 0.01
		four(k, p[0] - o, q[0] - o, q[1] - o, p[1] - o, a if i % 2 else b, out); four(k, p[0] - o + z, q[0] - o + z, q[1] - o + z, p[1] - o + z, NIGHT, -out)
