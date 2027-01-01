extends Guise
## ADA, THE NIGHT SHIFT. Forty years without a hairdresser, and all of it still tied up with the first pencil and a punch card. On her back the only colleague she has:
## an old screen, as tired as she is. The moth lives with her. It was the first bug she ever found, and she could not bring herself to fix it.

const HAIR := Color("4b3350"); const DARK := Color("3a2740"); const TIP := Color("99603f"); const MUSTARD := Color("c98f2c"); const OCHRE := Color("a87020"); const BROWN := Color("6b4532"); const BROWN2 := Color("57362a"); const CREAM := Color("e9d8b0")
const BLUE := Color("3f97c6"); const CASE := Color("b9a67e"); const CASE2 := Color("94825f"); const NIGHT := Color("2a1a18"); const CARD := Color("eedda8"); const PLUM := Color("7a4a72"); const GREEN := Color("3a6a58"); const GREEN2 := Color("2f594b"); const TIGHTS := Color("43304a"); const COPPER := Color("c05a26")

func wear() -> void:
	glow = Color("ff7e1a"); skin = Color("f7dcc8"); high = 2.62; skull(); eyes(DARK, {"y": 0.214}); _tired(); brows(HAIR, 0.2, 0.318); mouth("flat"); var k := Mk.new(); k.box(Vector3.ZERO, Vector3(0.085, 0.017, 0.012), Color("70363c")); extra[-1][1] = k; extra[-1][2].y = 0.062
	_face(); _hair(); _clothes(); _screen(); _moth()

func _tired() -> void:
	## They were lively once. Now the lids do most of the work.
	for i in 2:
		var x := i * 2.0 - 1.0; var e := Mk.new(); extra[i][1] = e; e.box(Vector3(0, -0.01, 0), Vector3(0.108, 0.13, 0.02), Color("5a2c22")); e.box(Vector3(0, -0.044, -0.004), Vector3(0.084, 0.05, 0.02), COPPER); e.box(Vector3(0, -0.06, -0.008), Vector3(0.05, 0.016, 0.02), Color("f2a25a")); e.box(Vector3(0, -0.02, -0.006), Vector3(0.042, 0.05, 0.02), DARK.darkened(0.3))
		e.box(Vector3(0.026, -0.022, -0.014), Vector3(0.026, 0.02, 0.012), Color.WHITE); e.box(Vector3(-0.026, -0.048, -0.014), Vector3(0.014, 0.014, 0.01), Color.WHITE)
		e.at(Vector3(0, 0.014, -0.008), Vector3(0, 0, -x * 0.1)); e.box(Vector3(0, 0.02, 0), Vector3(0.122, 0.068, 0.026), skin.lerp(PLUM, 0.3)); e.box(Vector3(0, 0.03, -0.004), Vector3(0.1, 0.008, 0.026), skin.lerp(PLUM, 0.6)); e.box(Vector3(0, -0.018, -0.004), Vector3(0.132, 0.02, 0.03), DARK); e.box(Vector3(x * 0.066, -0.027, -0.002), Vector3(0.022, 0.026, 0.026), DARK); e.at()

func _face() -> void:
	var h: Mk = m.head
	for s in [-1.0, 1.0]:
		h.box(Vector3(s * 0.1, 0.132, -0.2), Vector3(0.104, 0.018, 0.012), skin.lerp(PLUM, 0.45)); h.box(Vector3(s * 0.1, 0.116, -0.2), Vector3(0.07, 0.014, 0.012), skin.lerp(PLUM, 0.28))      # nobody has slept here
		h.at(Vector3(s * 0.108, 0.16, -0.234), Vector3(PI * 0.5 + 0.12, 0, 0)); h.torus(Vector3.ZERO, 0.092, 0.011, GOLD.darkened(0.15), 14, 4); h.at()
	h.at(Vector3(0.163, 0.204, -0.24), Vector3(0, 0, 0.75)); h.box(Vector3.ZERO, Vector3(0.011, 0.045, 0.004), Color.WHITE); h.at()
	h.box(Vector3(0, 0.17, -0.238), Vector3(0.04, 0.014, 0.014), GOLD.darkened(0.15))

func _hair() -> void:
	var h: Mk = m.head; cap(HAIR, 0.2); nape(HAIR, 0.0, 0.12); sides(HAIR, 0.03, -0.155, 0.05)
	fringe(HAIR, [[0.17, 0.2, 0.225, 0.13], [0.1, 0.13, 0.3, 0.13], [0.03, 0.025, 0.255, 0.1], [-0.04, -0.07, 0.315, 0.13], [-0.12, -0.15, 0.285, 0.12], [-0.17, -0.215, 0.2, 0.11]], 0.45, HAIR.lerp(TIP, 0.2))
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.19, 0.46, -0.19), Vector3(s * 0.228, 0.34, -0.205), Vector3(s * 0.22, 0.2, -0.2), Vector3(s * 0.235, 0.08, -0.19), Vector3(s * 0.215, -0.02, -0.21)], [0.1, 0.1, 0.085, 0.08, 0.0], 0.07, HAIR.lightened(0.04), Vector3(s * 0.8, 0, -1), HAIR.lerp(TIP, 0.6))
	for q in [[-0.17, 0.05, 0], [-0.085, 0.16, 1], [0.0, 0.08, 2], [0.09, 0.18, 0], [0.17, 0.02, 1]]: lock(h, [Vector3(q[0] * 0.45, 0.545, 0.1), Vector3(q[0] * 0.9, 0.46, 0.262), Vector3(q[0] * 1.1 + 0.02, 0.33, 0.315), Vector3(q[0] * 1.2 - 0.02, q[1] + 0.06, 0.33), Vector3(q[0] * 1.3 + 0.03, q[1] - 0.07, 0.35)], [0.07, 0.12, 0.14, 0.1, 0.0], 0.06, [HAIR.lightened(0.05), DARK, HAIR][q[2]], Vector3(q[0], 0.2, 1), HAIR.lerp(TIP, 0.32))
	# a knot, held by what was at hand
	h.ball(Vector3(0.05, 0.61, 0.08), Vector3(0.14, 0.12, 0.13), HAIR.lightened(0.05), 8, 5, 0.06)
	for q in [[0.18, 0.78, 0.02], [-0.1, 0.8, 0.06], [0.25, 0.66, 0.16], [0.07, 0.83, 0.16], [-0.14, 0.68, 0.0]]: lock(h, [Vector3(0.05, 0.6, 0.08), Vector3(lerpf(0.05, q[0], 0.55), lerpf(0.62, q[1], 0.75), lerpf(0.08, q[2], 0.6)), Vector3(q[0] * 1.25, q[1] - 0.02, q[2])], [0.13, 0.09, 0.0], 0.05, HAIR, Vector3(0, 0, -1), TIP)
	rod(h, Vector3(-0.2, 0.55, -0.02), Vector3(0.28, 0.7, 0.1), 0.018, BLUE); rod(h, Vector3(0.28, 0.7, 0.1), Vector3(0.315, 0.711, 0.109), 0.018, PINK); rod(h, Vector3(-0.2, 0.55, -0.02), Vector3(-0.24, 0.537, -0.03), 0.011, CREAM)
	rod(h, Vector3(0.13, 0.5, 0.2), Vector3(-0.15, 0.78, 0.24), 0.016, Color("d8485a")); rod(h, Vector3(0.13, 0.5, 0.2), Vector3(0.155, 0.475, 0.196), 0.01, CREAM)      # the one she was looking for
	_card(h, Vector3(-0.1, 0.66, 0.02), Vector3(0.1, 0.25, 0.32), 0.8)
	# and the rest of it, which has been left to its own devices
	for s in [-1.0, 1.0]:
		var f := Mk.new(); lock(f, [Vector3(0, 0, 0), Vector3(s * 0.05, -0.16, -0.02), Vector3(s * 0.02, -0.3, -0.05), Vector3(s * 0.065, -0.43, -0.04), Vector3(s * 0.025, -0.54, -0.04), Vector3(s * 0.08, -0.64, -0.01)], [0.14, 0.17, 0.15, 0.13, 0.09, 0.0], 0.08, HAIR, Vector3(s * 0.5, 0, -1), TIP)
		lock(f, [Vector3(s * 0.05, 0.02, 0.05), Vector3(s * 0.12, -0.15, 0.03), Vector3(s * 0.08, -0.27, 0.02), Vector3(s * 0.15, -0.37, 0.0), Vector3(s * 0.12, -0.44, -0.03)], [0.12, 0.14, 0.11, 0.07, 0.0], 0.07, DARK, Vector3(s, 0, -0.6), TIP)
		hang("front" + ("l" if s < 0 else "r"), f, Vector3(s * 0.215, 0.16, -0.14), "head", {"front": true, "free": 0.03, "soft": 0.8})
		var b := Mk.new()
		for i in 5:
			var x: float = s * i * 0.062; var z := -0.055 * i; var k := 1.0 - 0.09 * (i * 3 % 5); var curl: float = 0.055 if i % 2 else -0.045
			lock(b, [Vector3(x * 0.3, 0.16 - i * 0.025, z * 0.7), Vector3(s * 0.05 + x * 0.9, -0.06, 0.05 + z), Vector3(s * 0.1 + x * 1.15 + s * curl, -0.36 * k, 0.07 + z), Vector3(s * 0.1 + x * 1.35 - s * curl, -0.68 * k, 0.09 + z), Vector3(s * 0.13 + x * 1.45 + s * curl, -0.98 * k, 0.07 + z), Vector3(s * 0.14 + x * 1.6 - s * curl, -1.22 * k, 0.08 + z), Vector3(s * 0.27 + x * 1.7, -1.4 * k, 0.03 + z)], [0.13, 0.17, 0.17, 0.165, 0.14, 0.1, 0.0], 0.08, [HAIR, DARK, HAIR.lightened(0.07)][i % 3], Vector3(s * (0.25 + i * 0.35), 0, 1), TIP)
		hang("mane" + ("l" if s < 0 else "r"), b, Vector3(s * 0.15, 0.25, 0.21), "head", {"lift": 0.5, "free": 0.03, "side": 0.8, "soft": 0.7})
		for q in [[0.3, 0.33, 0.33, 0.02], [0.18, 0.31, 0.12, 0.05], [0.44, 0.3, 0.52, 0.1]]: lock(h, [Vector3(s * 0.2, q[0] + 0.05, q[3]), Vector3(s * 0.265, q[0] + 0.02, q[3]), Vector3(s * q[1], q[2] - 0.03, q[3] + 0.02)], [0.09, 0.07, 0.0], 0.04, HAIR, Vector3(0, 0, -1), HAIR.lerp(TIP, 0.5))      # some of it has given up on gravity
	var c := Mk.new(); for i in 5: var x := (i - 2) * 0.095; var w := 0.03 if i % 2 else -0.03; lock(c, [Vector3(x * 0.9, 0.1, 0.0), Vector3(x + w, -0.2, 0.03), Vector3(x - w, -0.5, 0.03), Vector3(x * 1.1 + w, -0.8, 0.04), Vector3(x * 1.2 - w, -1.04, 0.03), Vector3(x * 1.35 + w, -1.3 - 0.07 * (i % 2), 0.05)], [0.14, 0.17, 0.17, 0.16, 0.12, 0.0], 0.07, DARK if i % 2 else HAIR, Vector3(0, 0, 1), TIP)
	hang("maneb", c, Vector3(0, 0.14, 0.235), "head", {"lift": 0.3, "free": 0.02, "side": 0.5, "soft": 0.7})
	for q in [[-0.16, 0.52, -0.12, 0.3], [0.2, 0.3, 0.2, 1.1], [0.07, 0.36, 0.35, 0.5], [-0.17, 0.25, 0.365, 0.9], [-0.06, 0.44, 0.3, 0.2], [0.14, 0.525, 0.02, 0.7]]: h.at(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 2.0, q[3])); h.box(Vector3.ZERO, Vector3(0.03, 0.036, 0.03), CARD)      # what falls out of punch cards has to go somewhere
	h.at()

func _card(k: Mk, p: Vector3, turn: Vector3, s: float) -> void:
	k.at(p, turn); k.box(Vector3.ZERO, Vector3(0.2, 0.3, 0.012) * s, CARD); k.box(Vector3(0, 0.13, 0) * s, Vector3(0.2, 0.035, 0.014) * s, BLUE)
	for z in [-1.0, 1.0]: for q in 9: if q * 5 % 7 < 4: k.box(Vector3(-0.06 + 0.06 * (q % 3), 0.06 - 0.065 * (q / 3), z * 0.008) * s, Vector3(0.026, 0.04, 0.004) * s, NIGHT)
	k.at()

func _clothes() -> void:
	var b: Mk = m.body; torso(CREAM, BROWN, 0.88, 0.5); for i in 4: b.box(Vector3(0, 0.1 + i * 0.1, -0.168), Vector3(0.3, 0.03, 0.01), PLUM)
	skirt(0.05, 0.42, 0.27, 0.42, GREEN, GREEN2, 24, 0.72); var front := [extra[-2][1], extra[-1][1]]; for i in [-1, -2]: loose[i].much = 0.66
	for i in 24:
		var mid := (i + 0.5) * TAU / 24.0; var mine := -sin(mid) > 0.45; var k: Mk = b if not mine else front[0] if cos(mid) < 0.0 else front[1]; var l := []; for j in 2: for y in [-0.315, -0.345]: l.append(Vector3(cos((i + j) * TAU / 24.0), 0, sin((i + j) * TAU / 24.0) * 0.72) * (0.272 - (y - 0.05) * 0.357 + 0.004) + Vector3.UP * (y - (0.05 if mine else 0.0)))
		four(k, l[0], l[2], l[3], l[1], OCHRE, l[0] * Vector3(1, 0, 1))
	# the cardigan. It fitted somebody, once
	b.box(Vector3(0, 0.3, 0.07), Vector3(0.62, 0.62, 0.3), MUSTARD, 0.84); b.box(Vector3(0, 0.6, 0.06), Vector3(0.42, 0.08, 0.28), OCHRE)
	for s in [-1.0, 1.0]:
		b.box(Vector3(s * 0.225, 0.3, -0.13), Vector3(0.17, 0.62, 0.14), MUSTARD, 0.86); b.at(Vector3(s * 0.135, 0.33, -0.195), Vector3(0, 0, s * 0.1)); b.box(Vector3.ZERO, Vector3(0.055, 0.56, 0.04), OCHRE); b.at()
		var t := Mk.new(); var o := Vector3(s * 0.205, 0, 0); var turn := Vector3(0, -s * 0.2, s * 0.08); var way := Basis.from_euler(turn); t.at(o, turn); t.box(Vector3(0, -0.13, 0), Vector3(0.2, 0.3, 0.05), MUSTARD, 0.92); t.box(Vector3(0, -0.3, 0), Vector3(0.21, 0.06, 0.06), OCHRE)
		if s < 0.0: t.at(o + way * Vector3(0.0, -0.07, -0.034), turn + Vector3(0, 0, 0.2)); t.box(Vector3.ZERO, Vector3(0.13, 0.11, 0.012), Color("fff3df")); heart(t, o + way * Vector3(0.0, -0.06, -0.043), 0.045, Color("d8485a"), turn)      # it came on Monday. She has not opened it
		else: _card(t, o + way * Vector3(0.02, -0.04, -0.032), turn + Vector3(0, 0, -0.2), 0.45)
		t.at(o, turn); t.box(Vector3(0, -0.17, -0.03), Vector3(0.145, 0.13, 0.03), OCHRE); t.at(); knee("flap" + ("l" if s < 0 else "r"), t, Vector3(0, 0.0, -0.19), "l" if s < 0 else "r", {"much": 0.7, "turn": Vector3(0.16, 0, 0)})
	for q in [[0.44, BLUE, 0.03], [0.3, Color("d8485a"), 0.024], [0.16, CREAM, 0.034], [0.04, Color("6fae6a"), 0.022]]: b.ball(Vector3(0.14 - q[0] * 0.02, q[0], -0.222), Vector3(q[2], q[2], 0.014), q[1], 6, 4)
	b.at(Vector3(0, 0, 0.2), Vector3(-0.14, 0, 0)); b.box(Vector3(0, -0.15, 0), Vector3(0.66, 0.34, 0.05), MUSTARD, 0.92); b.box(Vector3(0, -0.34, 0), Vector3(0.68, 0.07, 0.06), OCHRE); b.at()
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; arm(s, MUSTARD, MUSTARD.darkened(0.05), OCHRE, skin, 1.25, 1.4); var f: Mk = m["fore" + s]; f.box(Vector3(0, -0.3, 0), Vector3(0.235, 0.14, 0.25), MUSTARD, 0.9); f.box(Vector3(0, -0.375, 0), Vector3(0.245, 0.04, 0.26), OCHRE); m["arm" + s].box(Vector3(0, -0.3, 0.1), Vector3(0.13, 0.13, 0.05), PLUM if x < 0 else BLUE)
	# no two socks alike, and the softest slippers in the world
	for s in ["l", "r"]:
		var l: bool = s == "l"; m["leg" + s].box(Vector3(0, -0.2, 0), Vector3(0.18, 0.42, 0.2), TIGHTS); var f: Mk = m["shin" + s]; f.box(Vector3(0, -0.16, 0), Vector3(0.17, 0.4, 0.19), PLUM if l else Color("d9822f"))
		for i in 4 if l else 3: f.box(Vector3(0, 0.0 - i * (0.09 if l else 0.12), 0), Vector3(0.182, 0.04 if l else 0.055, 0.202), CREAM if l else Color("5f8f86"))
		f.ball(Vector3(0, -0.375, -0.08), Vector3(0.155, 0.115, 0.22), BLUE, 8, 5); f.box(Vector3(0, -0.445, -0.06), Vector3(0.25, 0.05, 0.38), BLUE.darkened(0.25)); f.torus(Vector3(0, -0.33, 0.0), 0.11, 0.045, CREAM, 8, 4)
		for z in [-1.0, 1.0]: f.box(Vector3(z * 0.055, -0.335, -0.255), Vector3(0.05, 0.014, 0.02), NIGHT)      # they are asleep as well
		for z in [-1.0, 1.0]: lock(f, [Vector3(0, -0.4, 0.12), Vector3(z * 0.02, -0.36, 0.2), Vector3(z * 0.075, -0.3, 0.235)], [0.06, 0.07, 0.03], 0.03, BLUE, Vector3(0, 1, -0.6))
	# headphones, so that nobody has to be told that she is not listening
	for s in [-1.0, 1.0]: b.at(Vector3(s * 0.2, 0.56, -0.21), Vector3(PI * 0.5 - 0.2, 0, s * 0.5)); b.cyl(Vector3.ZERO, 0.085, 0.085, 0.07, NIGHT.lightened(0.1), 8); b.cyl(Vector3(0, -0.045, 0), 0.06, 0.07, 0.03, BLUE, 8); b.at()
	for i in 8: var a := (i / 7.0 * 2.0 - 1.0) * 2.5; var a2 := ((i + 1) / 7.0 * 2.0 - 1.0) * 2.5; if i < 7: rod(b, Vector3(sin(a) * 0.27, 0.62, cos(a) * 0.25), Vector3(sin(a2) * 0.27, 0.62, cos(a2) * 0.25), 0.026, NIGHT.lightened(0.1))
	var w := Mk.new(); for i in 12: rod(w, Vector3(0.025 if i % 2 else -0.025, -i * 0.032, 0), Vector3(-0.025 if i % 2 else 0.025, -(i + 1) * 0.032, 0), 0.01, BLUE, 3)
	# five past four, for as long as anybody can remember
	var at := Vector3(0.18, -0.35, 0.0); for x in [0.075, 0.325]: rod(w, Vector3(x, -0.17, 0.02), at, 0.008, GOLD, 4)
	w.at(at, Vector3(PI * 0.5, 0, 0)); w.cyl(Vector3.ZERO, 0.085, 0.085, 0.035, BROWN, 10); w.cyl(Vector3(0, -0.006, 0), 0.066, 0.066, 0.036, CREAM, 10)
	rod(w, at - Vector3(0, 0, 0.026), at + Vector3(-0.033, -0.021, -0.026), 0.009, NIGHT, 3); rod(w, at - Vector3(0, 0, 0.026), at + Vector3(-0.026, 0.044, -0.026), 0.007, NIGHT, 3)
	hang("cord", w, Vector3(-0.2, 0.5, -0.265), "body", {"front": true, "free": 0.06, "soft": 1.6})

func _screen() -> void:
	## It is switched on. It wishes it were not.
	var k: Mk = Mk.new(); k.box(Vector3.ZERO, Vector3(0.62, 0.52, 0.2), CASE); k.at(Vector3(0, 0, -0.16), Vector3(PI * 0.5, 0, 0)); k.box(Vector3.ZERO, Vector3(0.5, 0.16, 0.42), CASE2, 1.12); k.at()
	k.box(Vector3(0, 0.03, 0.095), Vector3(0.52, 0.39, 0.03), CASE2); k.box(Vector3(0, 0.03, 0.105), Vector3(0.47, 0.34, 0.03), NIGHT)
	for s in [-1.0, 1.0]: k.box(Vector3(s * 0.11, 0.06, 0.122), Vector3(0.1, 0.035, 0.01), G()); k.box(Vector3(s * 0.11, 0.095, 0.122), Vector3(0.13, 0.014, 0.01), G()); k.box(Vector3(s * 0.11, 0.01, 0.122), Vector3(0.06, 0.01, 0.01), G())
	k.box(Vector3(0, -0.06, 0.122), Vector3(0.1, 0.018, 0.01), G()); k.box(Vector3(-0.18, -0.1, 0.122), Vector3(0.035, 0.014, 0.01), G())
	for i in 3: k.at(Vector3(0.14 + i * 0.055, -0.215, 0.1), Vector3(PI * 0.5, 0, 0)); k.cyl(Vector3.ZERO, 0.018, 0.018, 0.03, [BLUE, CASE2, G()][i], 6)
	k.at(); k.box(Vector3(-0.1, -0.215, 0.105), Vector3(0.27, 0.075, 0.012), Color("fff3df")); word(k, "TEMP", Vector3(-0.1, -0.215, 0.113), 0.0145, Color("c03a3a"), Vector3.ZERO)
	for s in [-1.0, 1.0]: var e := Vector3(s * (0.36 if s < 0.0 else 0.46), 0.66 if s < 0.0 else 0.5, -0.1); rod(k, Vector3(s * 0.04, 0.25, -0.02), e, 0.012, CASE2.darkened(0.25), 4); k.ball(e, Vector3.ONE * 0.034, BLUE, 6, 4)
	k.box(Vector3(0, 0.25, -0.02), Vector3(0.14, 0.04, 0.1), CASE2)
	add("screen", k, Vector3(0.0, 0.41, 0.43), "body", Vector3(0.1, 0, -0.07))
	var p := Mk.new(); lock(p, [Vector3(0, 0, 0), Vector3(0.09, 0.02, 0), Vector3(0.12, -0.16, 0.03), Vector3(0.07, -0.38, -0.02), Vector3(0.14, -0.58, 0.03), Vector3(0.08, -0.78, 0.0), Vector3(0.17, -0.94, 0.02)], [0.09], 0.01, CARD, Vector3(0.2, 0, 1))
	for i in 9: p.box(Vector3(0.1 + 0.025 * sin(i * 1.5), -0.1 - i * 0.085, 0.01), Vector3(0.02, 0.03, 0.05), NIGHT)
	hang("tape", p, Vector3(0.3, 0.0, 0.05), "screen", {"free": 0.06, "lift": 0.7, "soft": 1.5})      # it still has things to say
	var b: Mk = m.body; for s in [-1.0, 1.0]:      # it is heavier than it looks, and she has never once put it down
		lock(b, [Vector3(s * 0.25, 0.63, 0.36), Vector3(s * 0.25, 0.675, 0.24), Vector3(s * 0.245, 0.655, 0.02), Vector3(s * 0.235, 0.61, -0.15), Vector3(s * 0.225, 0.48, -0.225), Vector3(s * 0.215, 0.2, -0.235), Vector3(s * 0.23, 0.02, -0.215)], [0.07], 0.035, BROWN, Vector3(0, 1, -1)); b.box(Vector3(s * 0.218, 0.3, -0.246), Vector3(0.09, 0.07, 0.02), GOLD.darkened(0.15)); b.box(Vector3(s * 0.218, 0.3, -0.25), Vector3(0.05, 0.035, 0.02), BROWN)
	# and it is plugged into her pocket. One of the two keeps the other one running
	var way := [Vector3(-0.22, 0.17, 0.42), Vector3(-0.35, 0.0, 0.45), Vector3(-0.44, -0.16, 0.34), Vector3(-0.44, -0.27, 0.08), Vector3(-0.41, -0.2, -0.13), Vector3(-0.33, -0.08, -0.2)]; var was := []; var n := 88
	for i in n + 1:
		var u := i / float(n) * (way.size() - 1.0); var q := mini(int(u), way.size() - 2); var mid: Vector3 = (way[q] as Vector3).cubic_interpolate(way[q + 1], way[maxi(q - 1, 0)], way[mini(q + 2, way.size() - 1)], u - q); var ahead: Vector3 = ((way[mini(q + 2, way.size() - 1)] as Vector3) - way[maxi(q - 1, 0)]).normalized(); var side := ahead.cross(Vector3(0.3, 1, 0.2)).normalized()
		var out := side * cos(i * TAU / 16.0) + ahead.cross(side) * sin(i * TAU / 16.0); var to := mid + out * 0.05 * smoothstep(0.0, 6.0, minf(i, n - i)); var now := [to + out * 0.03, to + (ahead - out).normalized() * 0.03, to - (ahead + out).normalized() * 0.03]
		if i: for e in 3: four(b, was[e], was[(e + 1) % 3], now[(e + 1) % 3], now[e], BLUE if e else BLUE.lightened(0.15), (now[e] + now[(e + 1) % 3]) * 0.5 - to)
		was = now
	b.at(way[-1], Vector3(0, 0.3, -0.8)); b.box(Vector3.ZERO, Vector3(0.06, 0.09, 0.06), NIGHT.lightened(0.1)); b.at()

func _moth() -> void:
	var o := Mk.new(); o.ball(Vector3(0.44, 0, 0), Vector3(0.032, 0.032, 0.075), CREAM, 6, 4); o.ball(Vector3(0.44, 0.01, -0.075), Vector3.ONE * 0.035, CREAM.darkened(0.12), 6, 4)
	for s in [-1.0, 1.0]: rod(o, Vector3(0.44 + s * 0.012, 0.03, -0.09), Vector3(0.44 + s * 0.05, 0.085, -0.14), 0.006, BROWN, 3); o.box(Vector3(0.44 + s * 0.02, 0.018, -0.107), Vector3(0.012, 0.014, 0.01), NIGHT)
	float_("moth", o, Vector3(0, 0.66, 0), "head", {"spin": 0.9, "bob": 0.07, "hz": 2.6})
	for s in [-1.0, 1.0]:
		var w := Mk.new(); four(w, Vector3(0, 0, -0.06), Vector3(s * 0.21, 0, -0.12), Vector3(s * 0.17, 0, 0.03), Vector3(0, 0, 0.02), CREAM, Vector3.UP); four(w, Vector3(0, 0, -0.06), Vector3(s * 0.21, 0, -0.12), Vector3(s * 0.17, 0, 0.03), Vector3(0, 0, 0.02), CREAM.darkened(0.1), Vector3.DOWN)
		four(w, Vector3(0, 0, 0.01), Vector3(s * 0.15, 0, 0.03), Vector3(s * 0.11, 0, 0.14), Vector3(s * 0.02, 0, 0.07), OCHRE, Vector3.UP); four(w, Vector3(0, 0, 0.01), Vector3(s * 0.15, 0, 0.03), Vector3(s * 0.11, 0, 0.14), Vector3(s * 0.02, 0, 0.07), OCHRE, Vector3.DOWN); w.box(Vector3(s * 0.12, 0, -0.045), Vector3(0.045, 0.008, 0.036), G())
		beat("wing" + ("l" if s < 0 else "r"), w, Vector3(0.44, 0.02, 0), "moth", {"axis": Vector3(0, 0, s), "by": 0.75, "hz": 17.0, "run": 0.2, "turn": Vector3(0, 0, s * 0.3)})
