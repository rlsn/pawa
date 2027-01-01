extends Guise
## ROXY, IT SUPPORT. Hair that stands up as if she had just touched something she should not have, a cable where others have a tail, and notes wherever there
## was room for one, because tomorrow she will not know any of it. The old note over her heart is the one about you.

const HAIR := Color("e02f8e"); const TIP := Color("fa68b4"); const ROOT := Color("2c1a38"); const DARK := Color("33264a"); const VEST := Color("3d2f5c"); const DENIM := Color("3c58a8"); const LILAC := Color("cdbde0"); const NOTE := Color("f2c92e"); const OLD := Color("c9a060"); const CYAN := Color("25b4d8"); const LEATHER := Color("7c4a2c"); const STEEL := Color("7c87a4")

func wear() -> void:
	glow = Color("ff6fd8"); skin = Color("ffdfd0"); high = 2.6; _face(); _hair(); _top(); _work(); _tail()

func _face() -> void:
	skull(); eyes(ROOT, {"only": "l", "tall": 0.17, "wide": 0.125, "tilt": 0.04, "iris": Color("8a1f6a"), "y": 0.215}); eyes(ROOT, {"only": "r", "tall": 0.135, "wide": 0.1, "tilt": 0.05, "iris": Color("17406e"), "y": 0.21})
	for q in extra: if q[0] == "eyel": q[1].at(); q[1].box(Vector3(0, -0.022, -0.0115), Vector3(0.05, 0.07, 0.01), Color("8a1f6a")); q[1].box(Vector3(0.012, -0.004, -0.0135), Vector3(0.022, 0.022, 0.01), Color.WHITE)
	for q in extra: if q[0] == "eyer": q[1].at(); q[1].box(Vector3(0, -0.02, -0.0105), Vector3(0.076, 0.076, 0.01), Color("49d4f0")); q[1].box(Vector3(0, -0.018, -0.014), Vector3(0.026, 0.04, 0.008), Color("17406e"))      # one of them has looked into the blue for too long
	m.head.at(Vector3(-0.1, 0.35, -0.208), Vector3(0, 0, -0.1)); m.head.box(Vector3.ZERO, Vector3(0.11, 0.026, 0.02), ROOT); m.head.at(Vector3(0.098, 0.312, -0.206), Vector3(0, 0, 0.24)); m.head.box(Vector3.ZERO, Vector3(0.1, 0.026, 0.02), ROOT); m.head.at(); blush(Color("ff5a9a"))
	var q := Mk.new(); q.box(Vector3.ZERO, Vector3(0.12, 0.07, 0.01), Color("6a1f48"), 1.6); q.box(Vector3(0.012, -0.022, -0.003), Vector3(0.07, 0.022, 0.01), Color("ff7ab0"), 1.2)
	q.at(Vector3(-0.056, 0.007, -0.006), Vector3(PI, 0, 0)); q.cyl(Vector3.ZERO, 0.021, 0.0, 0.05, Color.WHITE, 4); q.at(); for i in 3: q.box(Vector3(-0.018 + i * 0.034, 0.0245, -0.005), Vector3(0.031, 0.021, 0.01), Color.WHITE)      # one of them means it
	for x in [-1.0, 1.0]: q.at(Vector3(x * 0.1, 0.044, 0), Vector3(0, 0, x * 0.75)); q.box(Vector3.ZERO, Vector3(0.036, 0.016, 0.01), Color("6a1f48"))
	q.at(); add("mouth", q, Vector3(0.012, 0.07, -0.203), "head")
	var w := Basis.from_euler(Vector3(0, 0, -0.1)); for i in 7: m.head.at(w * Vector3((i - 3) * 0.026, 0, 0) + Vector3(0, 0.142, -0.206), Vector3(0, 0, -0.1)); m.head.box(Vector3.ZERO, Vector3(0.0265, 0.034, 0.014), ROOT if i % 2 else NOTE)      # a plaster, more or less
	m.head.at()

func _spike(k: Mk, a: Vector3, d: Vector3, long: float, wide: float, out: Vector3, bend := 0.0) -> void:
	## Stands up. Dark at the root and pink from there on.
	var s := d.cross(out).normalized() * bend; var l := [a - d * 0.05, a + d * long * 0.3 - s * 0.3, a + d * long * 0.62 - s * 0.35, a + d * long + s]
	lock(k, l, [wide, wide * 0.95, wide * 0.6, 0.0], wide * 0.45, HAIR, out, TIP); lock(k, [l[0], l[1]], [wide * 1.06, wide * 1.02], wide * 0.52, ROOT, out)
func _flick(k: Mk, yaw: float, y: float, drop: float, far: float, up: float, wide: float, c: Color, turn := 0.0) -> void:
	## Falls along the head and then thinks better of it. yaw: 0 is behind her, + to her right.
	## turn: how far its tip goes off to the side.
	var a := deg_to_rad(yaw); var u := Vector3(sin(a), 0, cos(a)); var r := 0.235 * minf(1.0 / maxf(absf(u.x), absf(u.z)), 1.22); var o := Vector3(0, y, 0.03)
	var g := Vector3(u.z, 0, -u.x) * turn; var top := o + u * r * 0.74 + Vector3.UP * 0.04 - g * 0.1; var out := (u + Vector3.UP * 0.35).normalized()
	lock(k, [top, o + u * (r + 0.015) + Vector3.DOWN * drop * 0.4 + g * 0.08, o + u * (r + 0.05) + Vector3.DOWN * drop * 0.85 + g * 0.2, o + u * (r + 0.05 + far * 0.55) + Vector3.DOWN * drop + g * 0.3, o + u * (r + 0.05 + far) + Vector3.UP * (up - drop) + g * 0.5], [wide * 0.85, wide, wide * 0.9, wide * 0.55, 0.0], 0.075, c, out, TIP)
	if y > 0.4 and turn > 0.0: lock(k, [top, o + u * (r + 0.02) + Vector3.DOWN * drop * 0.16 + g * 0.02, o + u * (r + 0.03) + Vector3.DOWN * drop * 0.55 + g * 0.1], [wide * 0.88, wide * 0.9, 0.0], 0.085, ROOT, out)      # the roots have grown out, too
func _hair() -> void:
	var h: Mk = m.head; cap(ROOT, 0.15); nape(ROOT, 0.03, 0.07); sides(ROOT, 0.03, -0.12, 0.04)
	# no two of them agree on a direction: [where, how high, how far down, how far out, how far up again, how wide, turned how]
	for q in [[-114, 0.3, 0.25, 0.15, 0.06, 0.21, 0.1], [-76, 0.22, 0.2, 0.2, 0.12, 0.2, -0.22], [-44, 0.33, 0.33, 0.1, 0.02, 0.19, 0.2], [-8, 0.24, 0.26, 0.17, 0.1, 0.2, -0.28], [24, 0.33, 0.34, 0.09, 0.03, 0.18, 0.25], [56, 0.22, 0.22, 0.18, 0.11, 0.2, 0.2], [112, 0.29, 0.25, 0.19, 0.1, 0.21, -0.1]]: _flick(h, q[0], q[1], q[2], q[3], q[4], q[5], HAIR.darkened(0.18), q[6])
	for q in [[-98, 0.43, 0.2, 0.24, 0.14, 0.24, -0.15], [-60, 0.5, 0.26, 0.14, 0.05, 0.2, 0.28], [-26, 0.41, 0.17, 0.22, 0.17, 0.21, -0.3], [8, 0.49, 0.27, 0.13, 0.05, 0.19, 0.2], [42, 0.41, 0.18, 0.21, 0.15, 0.21, 0.32], [70, 0.51, 0.25, 0.15, 0.06, 0.19, -0.25], [95, 0.43, 0.2, 0.25, 0.12, 0.23, 0.1]]: _flick(h, q[0], q[1], q[2], q[3], q[4], q[5], HAIR, q[6])
	for q in [[-80, 0.53, 0.1, 0.18, 0.18, 0.22, 0.2], [-36, 0.57, 0.14, 0.15, 0.1, 0.21, -0.2], [4, 0.54, 0.08, 0.2, 0.2, 0.2, 0.25], [40, 0.57, 0.14, 0.14, 0.11, 0.21, -0.25], [78, 0.53, 0.1, 0.2, 0.15, 0.22, 0.15]]: _flick(h, q[0], q[1], q[2], q[3], q[4], q[5], HAIR.lightened(0.04), q[6])
	for q in [[-0.14, -0.1, -0.5, 0.8, -0.35, 0.22, 0.05], [0.03, -0.12, 0.05, 0.9, -0.5, 0.2, -0.03], [0.14, -0.09, 0.5, 0.8, -0.3, 0.23, -0.05], [-0.07, 0.05, -0.3, 1.0, 0.1, 0.34, 0.08], [0.09, 0.09, 0.35, 0.95, 0.25, 0.3, -0.07], [-0.02, 0.17, -0.05, 0.9, 0.6, 0.3, 0.06]]:
		_spike(h, Vector3(q[0], 0.48, q[1] + 0.02), Vector3(q[2], q[3], q[4]).normalized(), q[5], 0.19, Vector3(0, 0.35, -1) if q[1] < 0.1 else Vector3(0, 0.4, 1), q[6])
	fringe(HAIR, [[-0.17, -0.24, 0.24, 0.12], [-0.09, -0.125, 0.385, 0.13], [0.0, 0.035, 0.30, 0.14], [0.08, 0.1, 0.345, 0.12], [0.165, 0.235, 0.24, 0.13]], 0.455, TIP)
	for q in [[-0.15, 0.13, -0.15], [-0.05, 0.14, -0.05], [0.06, 0.14, 0.05], [0.16, 0.12, 0.14]]: lock(h, [Vector3(q[0], 0.515, -0.14), Vector3(q[0], 0.487, -0.208), Vector3(q[2], 0.415, -0.258)], [q[1], q[1], 0.0], 0.05, ROOT, Vector3(0, 0.5, -1))
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.205, 0.38, -0.13), Vector3(s * 0.25, 0.24, -0.15), Vector3(s * 0.24, 0.1, -0.16), Vector3(s * 0.3, -0.02, -0.18)], [0.1, 0.11, 0.08, 0.0], 0.05, HAIR, Vector3(s, 0, -0.5), TIP)
	# two that will not lie down, so she has tied them up with what was there. They listen
	for s in [-1.0, 1.0]:
		var e := Mk.new(); var l := [Vector3(0, -0.03, 0), Vector3(s * 0.05, 0.1, 0.0), Vector3(s * 0.13, 0.2, 0.0), Vector3(s * 0.15, 0.32, -0.02)]; if s > 0.0: l[3] = Vector3(0.24, 0.24, -0.02)
		for i in 3: rod(e, l[i], l[i + 1], 0.052 - i * 0.006, ROOT, 7)
		for i in 5: var u := (i + 0.5) / 5.0 * 2.4; var k := int(u); var p: Vector3 = (l[k] as Vector3).lerp(l[k + 1], u - k); var d: Vector3 = (l[k + 1] - l[k]).normalized(); e.xf = Transform3D(Basis(Quaternion(Vector3.UP, d)), p); e.torus(Vector3.ZERO, 0.054, 0.016, CYAN if s < 0 else NOTE, 7, 3)
		e.at(); var t: Vector3 = l[3]; var d: Vector3 = (l[3] - l[2]).normalized(); for j in 3: var o := d.rotated(Vector3(0, 0, 1), (j - 1) * 0.55); lock(e, [t - d * 0.02, t + o * 0.1, t + o * (0.2 if j == 1 else 0.16)], [0.06, 0.085, 0.0], 0.05, HAIR, Vector3(0, 0, -1), TIP)
		beat("tuft" + ("l" if s < 0 else "r"), e, Vector3(s * 0.14, 0.5, -0.04), "head", {"by": 0.1, "hz": 3.1 + s * 0.6, "run": 1.5})
	# a piece of somebody, for a hair clip
	slab(h, PackedVector2Array([Vector2(-0.085, -0.06), Vector2(0.06, -0.085), Vector2(0.095, 0.03), Vector2(0.03, 0.085), Vector2(-0.07, 0.07)]), Vector3(0.185, 0.43, -0.258), Vector3(0.1, -0.3, 0.14), 0.03, Color("1f52e0")); var b := Basis.from_euler(Vector3(0.1, -0.3, 0.14))
	for q in [[0.035, 0.025, 0.02, 0.02], [0.035, -0.025, 0.02, 0.02], [-0.02, 0.0, 0.018, 0.045], [-0.036, 0.032, 0.02, 0.022], [-0.036, -0.032, 0.02, 0.022]]: h.at(Vector3(0.185, 0.43, -0.258) + b * Vector3(q[0], q[1], -0.018), Vector3(0.1, -0.3, 0.14)); h.box(Vector3.ZERO, Vector3(q[2], q[3], 0.01), Color.WHITE)
	h.at()

func _note(k: Mk, p: Vector3, turn: Vector3, s := 0.11, c := NOTE, lines := 2) -> void:
	k.at(p, turn); k.box(Vector3.ZERO, Vector3(s, s, 0.01), c); k.box(Vector3(0, s * 0.38, 0), Vector3(s, s * 0.24, 0.013), c.darkened(0.14)); for i in lines: for z in [-1.0, 1.0]: k.box(Vector3(s * 0.06 * i, s * (0.1 - 0.26 * i), z * 0.006), Vector3(s * (0.7 - 0.2 * i), s * 0.09, 0.004), DARK)
	k.at()
func _top() -> void:
	var b: Mk = m.body; torso(VEST, DENIM, 0.9, 0.55)
	b.box(Vector3(0, 0.36, -0.166), Vector3(0.13, 0.5, 0.02), LILAC, 1.7); for i in 5: b.box(Vector3(0, 0.16 + i * 0.1, -0.168), Vector3(0.14 + i * 0.018, 0.045, 0.024), HAIR, 1.05)
	for s in [-1.0, 1.0]: b.at(Vector3(s * 0.105, 0.36, -0.176), Vector3(0, 0, -s * 0.09)); b.box(Vector3.ZERO, Vector3(0.022, 0.5, 0.022), STEEL); b.at(); b.box(Vector3(s * 0.19, 0.22, -0.178), Vector3(0.13, 0.12, 0.03), DARK); b.box(Vector3(s * 0.19, 0.285, -0.184), Vector3(0.14, 0.035, 0.03), DARK.lightened(0.12))
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.23, 0.6, 0), Vector3(0.13, 0.05, 0.35), DARK)
	b.cyl(Vector3(0, 0.63, 0), 0.17, 0.16, 0.11, ROOT, 8); for i in 7: var a := (i + 0.5) * TAU / 9.0 + TAU / 9.0 - PI * 0.5; var u := Vector3(cos(a), 0, sin(a)); var g := Vector3(-u.z, 0, u.x); var p := Vector3(u.x * 0.185, 0.61, u.z * 0.165 + 0.01); var d := u * 0.035 + Vector3.UP * 0.095; four(b, p - g * 0.07, p + g * 0.07, p + g * 0.082 + d, p - g * 0.082 + d, VEST.lightened(0.1) if i % 2 else VEST, u); four(b, p - g * 0.07 - u * 0.02, p + g * 0.07 - u * 0.02, p + g * 0.082 + d, p - g * 0.082 + d, DARK, -u)      # the vest stands up around her neck
	_note(b, Vector3(-0.185, 0.43, -0.182), Vector3(0, 0, 0.1), 0.12, OLD, 0); word(b, "401", Vector3(-0.185, 0.425, -0.19), 0.0085, DARK, Vector3(0, PI, -0.1)); b.at(Vector3(-0.187, 0.487, -0.19), Vector3(0, 0, -0.15)); b.box(Vector3.ZERO, Vector3(0.09, 0.026, 0.008), Color("e8dcae")); b.at()
	_note(b, Vector3(0.2, 0.42, -0.178), Vector3(0, 0, -0.16), 0.11); _note(b, Vector3(0.235, 0.17, -0.2), Vector3(0, 0, 0.2), 0.085, Color("62d490"), 1)
	# goggles, around the neck
	b.at(Vector3(0, 0.6, 0.0), Vector3(-0.25, 0, 0)); b.torus(Vector3.ZERO, 0.215, 0.022, ROOT, 12, 4); for s in [-1.0, 1.0]: b.at(Vector3(s * 0.088, 0.545, -0.215), Vector3(-PI * 0.5 - 0.25, s * -0.2, 0)); b.cyl(Vector3.ZERO, 0.078, 0.07, 0.06, STEEL, 10); b.cyl(Vector3(0, 0.03, 0), 0.056, 0.056, 0.02, G() if s < 0 else CYAN, 10)
	b.at(Vector3(0, 0.55, -0.235)); b.box(Vector3.ZERO, Vector3(0.05, 0.025, 0.03), ROOT); b.at()
	# the back: a note to herself, in large letters, and two more that flap
	_note(b, Vector3(0.0, 0.36, 0.18), Vector3(0, 0, 0.06), 0.3, NOTE, 0); word(b, "ASK", Vector3(0.0, 0.365, 0.188), 0.021, DARK, Vector3(0, 0, 0.06)); word(b, "ADA", Vector3(0.008, 0.255, 0.188), 0.021, DARK, Vector3(0, 0, 0.06)); heart(b, Vector3(0.118, 0.47, 0.19), 0.06, HAIR, Vector3(0, 0, -0.2), 0.02); b.at(Vector3(-0.01, 0.51, 0.19), Vector3(0, 0, -0.1)); b.box(Vector3.ZERO, Vector3(0.14, 0.04, 0.01), LILAC); b.at()
	for q in [["note1", 0.19, 0.57, -0.2, NOTE], ["note2", -0.2, 0.24, 0.25, Color("62d490")]]: var n := Mk.new(); _note(n, Vector3(0, -0.05, 0), Vector3.ZERO, 0.115, q[4], 2); hang(q[0], n, Vector3(q[1], q[2], 0.19), "body", {"turn": Vector3(-0.1, 0, q[3]), "lift": 1.0, "free": 0.1, "soft": 2.0})
	arms(LILAC, LILAC, HAIR, skin, 1.05, 1.08); for s in ["l", "r"]: for i in 3: m["arm" + s].box(Vector3(0, -0.06 - i * 0.11, 0), Vector3(0.192 - i * 0.003, 0.05, 0.2), HAIR); m["fore" + s].box(Vector3(0, -0.04 - i * 0.085 if i < 2 else -0.2, 0), Vector3(0.168, 0.042, 0.178), HAIR)
	for s in ["l", "r"]: m["arm" + s].box(Vector3(0, 0.0, 0), Vector3(0.21, 0.06, 0.22), DARK)
	# one glove fits. The other was on sale
	var g: Mk = m.forel; g.box(Vector3(0, -0.34, 0), Vector3(0.21, 0.2, 0.23), NOTE, 0.92); g.box(Vector3(0, -0.215, 0), Vector3(0.25, 0.07, 0.27), NOTE.darkened(0.18), 1.1); g.box(Vector3(0.1, -0.32, -0.1), Vector3(0.07, 0.13, 0.08), NOTE.darkened(0.08)); g.box(Vector3(-0.107, -0.33, 0), Vector3(0.012, 0.09, 0.13), ROOT)
	g = m.forer; g.box(Vector3(0, -0.3, 0), Vector3(0.155, 0.07, 0.175), ROOT); g.box(Vector3(0.0, -0.275, -0.09), Vector3(0.05, 0.03, 0.012), CYAN); _note(m.armr, Vector3(0.108, -0.18, -0.01), Vector3(0.1, PI * 0.5, 0), 0.1)

func _work() -> void:
	var b: Mk = m.body; legs(DENIM, DENIM.darkened(0.1), DARK, HAIR)
	# the rest of the overalls, tied around her
	b.box(Vector3(0, 0.055, 0.0), Vector3(0.57, 0.11, 0.37), DENIM.lightened(0.07)); b.box(Vector3(0, 0.05, -0.205), Vector3(0.16, 0.12, 0.075), DENIM.lightened(0.14)); for s in [-1.0, 1.0]: b.at(Vector3(s * 0.15, 0.06, -0.195), Vector3(0, 0, s * 0.18)); b.box(Vector3.ZERO, Vector3(0.2, 0.13, 0.05), DENIM.lightened(0.1), 0.9); b.at()
	for s in [-1.0, 1.0]:      # the sleeves, with their cuffs still turned up
		var k := Mk.new(); var l := -0.34 if s < 0.0 else -0.28; lock(k, [Vector3.ZERO, Vector3(s * 0.065, l * 0.3, -0.03), Vector3(s * 0.085, l * 0.68, -0.015), Vector3(s * 0.135, l, -0.01)], [0.09, 0.15, 0.18, 0.17], 0.06, DENIM.lightened(0.2 if s < 0.0 else 0.14), Vector3(0, 0, -1))
		k.at(Vector3(s * 0.138, l - 0.01, -0.01), Vector3(0, 0, s * 0.42)); k.box(Vector3.ZERO, Vector3(0.195, 0.065, 0.08), LILAC); k.box(Vector3(0, 0.0, -0.002), Vector3(0.2, 0.014, 0.082), HAIR); k.at(); knee("knot" + ("l" if s < 0 else "r"), k, Vector3(s * 0.03, 0.03, -0.225), "l" if s < 0 else "r", {"much": 0.75})
	# and the bib behind her, upside down, with buckles that hit everything
	var d := Mk.new(); var edge := DENIM.lightened(0.22); d.box(Vector3(0, -0.13, 0), Vector3(0.36, 0.27, 0.035), DENIM.lightened(0.04), 1.14); d.box(Vector3(0, -0.262, 0), Vector3(0.345, 0.022, 0.045), edge); d.box(Vector3(0, -0.14, 0.022), Vector3(0.2, 0.13, 0.02), DENIM.darkened(0.12)); d.box(Vector3(0, -0.2, 0.026), Vector3(0.21, 0.026, 0.022), edge); heart(d, Vector3(0.055, -0.13, 0.036), 0.055, HAIR, Vector3(0, 0, 0.3), 0.01)
	for s in [-1.0, 1.0]: lock(d, [Vector3(s * 0.13, -0.25, 0.0), Vector3(s * 0.145, -0.33, 0.015), Vector3(s * 0.155, -0.4 - (0.03 if s > 0 else 0.0), 0.0)], [0.055], 0.02, DENIM.lightened(0.16)); var y := -0.43 - (0.03 if s > 0 else 0.0); d.box(Vector3(s * 0.157, y, 0), Vector3(0.085, 0.06, 0.03), NOTE); d.box(Vector3(s * 0.157, y, 0.003), Vector3(0.045, 0.026, 0.034), ROOT); d.cyl(Vector3(s * 0.157, y - 0.045, 0), 0.016, 0.016, 0.03, NOTE, 5)
	hang("bib", d, Vector3(0, 0.08, 0.2), "body", {"turn": Vector3(-0.16, 0, 0), "lift": 0.5, "free": 0.05, "side": 0.5, "soft": 1.2})
	# what she fixes things with. Mostly she does not need it
	b.box(Vector3(0, -0.035, 0), Vector3(0.55, 0.07, 0.36), LEATHER)
	b.box(Vector3(0.3, -0.09, 0.02), Vector3(0.07, 0.17, 0.2), LEATHER.lightened(0.06)); for i in 3: var z := -0.045 + i * 0.065; b.cyl(Vector3(0.305, 0.02, z), 0.012, 0.012, 0.08, STEEL, 5); b.cyl(Vector3(0.305, 0.09, z), 0.022, 0.026, 0.09, [HAIR, NOTE, CYAN][i], 6)
	b.cyl(Vector3(-0.325, -0.05, -0.02), 0.062, 0.062, 0.19, Color("2fb86a"), 9); b.cyl(Vector3(-0.325, 0.055, -0.02), 0.062, 0.05, 0.022, STEEL, 9); b.box(Vector3(-0.325, 0.07, -0.02), Vector3(0.03, 0.01, 0.05), STEEL); b.cyl(Vector3(-0.325, -0.05, -0.02), 0.065, 0.065, 0.045, G(), 9); b.cyl(Vector3(-0.325, -0.125, -0.02), 0.075, 0.075, 0.06, LEATHER.lightened(0.06), 9)
	for s in ["l", "r"]:
		var f: Mk = m["shin" + s]; var x := -1.0 if s == "l" else 1.0; var lace: Color = CYAN if s == "l" else NOTE
		f.box(Vector3(0, -0.3, 0.005), Vector3(0.215, 0.16, 0.235), DARK.lightened(0.07), 1.06); f.box(Vector3(0, -0.215, 0.005), Vector3(0.235, 0.04, 0.255), LILAC); f.box(Vector3(0, -0.4, -0.06), Vector3(0.235, 0.12, 0.37), DARK); f.box(Vector3(0, -0.395, -0.215), Vector3(0.24, 0.105, 0.09), HAIR, 0.94); f.box(Vector3(0, -0.452, -0.05), Vector3(0.25, 0.04, 0.4), LILAC.darkened(0.1))
		for i in 3: f.box(Vector3(0, -0.255 - i * 0.04, -0.118 - i * 0.008), Vector3(0.13, 0.018, 0.02), lace)
		for z in [-1.0, 1.0]: f.at(Vector3(z * 0.045, -0.33, -0.17), Vector3(0.4, 0, z * 0.5)); f.box(Vector3.ZERO, Vector3(0.09, 0.016, 0.03), lace)
		f.at()
	m.shinl.box(Vector3(0, -0.03, -0.02), Vector3(0.19, 0.14, 0.18), CYAN.darkened(0.1)); for z in [-1.0, 1.0]: m.shinl.at(Vector3(0, -0.03, -0.113), Vector3(0, 0, z * 0.7)); m.shinl.box(Vector3.ZERO, Vector3(0.1, 0.02, 0.01), LILAC)
	for s in [-1.0, 1.0]: var t: Mk = m["legl" if s < 0 else "legr"]; t.box(Vector3(s * 0.1, -0.24, 0.0), Vector3(0.03, 0.15, 0.16), DENIM.darkened(0.16)); t.box(Vector3(s * 0.106, -0.175, 0.0), Vector3(0.03, 0.04, 0.17), DENIM.lightened(0.1)); t.box(Vector3(0, -0.1, 0.112), Vector3(0.13, 0.12, 0.012), DENIM.darkened(0.16))
	_note(m.shinr, Vector3(0, -0.09, 0.1), Vector3(0, 0, 0.18), 0.11, HAIR.lightened(0.25)); m.legl.at(Vector3(0.0, -0.33, 0.112), Vector3(0, 0, 0.5)); m.legl.box(Vector3.ZERO, Vector3(0.15, 0.035, 0.01), NOTE); m.legl.box(Vector3.ZERO, Vector3(0.05, 0.035, 0.013), ROOT); m.legl.at()
	m.shinl.at(); _note(m.legr, Vector3(0.02, -0.27, -0.118), Vector3(0, 0, -0.14), 0.115)

func _tail() -> void:
	## It was the longest one in the box.
	var a := Mk.new(); var l := [Vector3.ZERO, Vector3(-0.03, -0.1, 0.1), Vector3(-0.07, -0.14, 0.22)]; for i in 2: rod(a, l[i], l[i + 1], 0.034, CYAN, 7); a.ball(l[i + 1], Vector3.ONE * 0.034, CYAN, 7, 4)
	a.cyl(Vector3(0, 0, 0), 0.05, 0.05, 0.05, ROOT, 7); beat("tail1", a, Vector3(-0.08, 0.0, 0.2), "body", {"axis": Vector3.UP, "by": 0.25, "hz": 3.4, "run": 0.8})
	var b := Mk.new(); l = [Vector3.ZERO, Vector3(-0.08, 0.0, 0.1), Vector3(-0.17, 0.09, 0.13), Vector3(-0.21, 0.21, 0.1)]; for i in 3: rod(b, l[i], l[i + 1], 0.034, CYAN, 7); b.ball(l[i + 1], Vector3.ONE * 0.034, CYAN, 7, 4)
	beat("tail2", b, Vector3(-0.07, -0.14, 0.22), "tail1", {"axis": Vector3.UP, "by": 0.3, "hz": 3.4, "ph": -0.8, "run": 0.8})
	var c := Mk.new(); l = [Vector3.ZERO, Vector3(-0.02, 0.1, -0.03), Vector3(-0.08, 0.19, -0.03)]; for i in 2: rod(c, l[i], l[i + 1], 0.034, CYAN, 7); c.ball(l[i + 1], Vector3.ONE * 0.034, CYAN, 7, 4)
	c.at(Vector3(-0.1, 0.22, -0.03), Vector3(0, 0, 0.5)); c.cyl(Vector3.ZERO, 0.04, 0.085, 0.06, HAIR, 8); c.cyl(Vector3(0, 0.085, 0), 0.1, 0.1, 0.12, HAIR, 8); c.cyl(Vector3(0, 0.15, 0), 0.1, 0.08, 0.02, LILAC, 8); for s in [-1.0, 1.0]: c.cyl(Vector3(s * 0.042, 0.2, 0), 0.017, 0.017, 0.11, NOTE, 5); c.box(Vector3(s * 0.099, 0.08, 0), Vector3(0.02, 0.07, 0.05), G())
	beat("tail3", c, Vector3(-0.21, 0.21, 0.1), "tail2", {"axis": Vector3(0.2, 0, 1).normalized(), "by": 0.3, "hz": 3.4, "ph": -1.6, "run": 0.8})
