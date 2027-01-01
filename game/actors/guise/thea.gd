extends Guise
## THEA, FOURTH FROM THE FRONT. Margot's little sister, and she has been sitting in a small blue car for so long that she wears most of it: the aerial, the seat belt,
## the number plate, the fluffy dice, and the one headlight that still works. Around her neck is the key to a house with a light on.

const HAIR := Color("b4502c"); const TIP := Color("3f8fe8"); const SKY := Color("4a98ea"); const DUSK := Color("2f6cc0"); const NAVY := Color("2c3a68"); const SAND := Color("dcb878"); const CREAM := Color("fff0d8"); const RED := Color("e8492f"); const CHROME := Color("aebccf"); const TIGHTS := Color("45508c")

func wear() -> void:
	glow = Color("45b6ff"); high = 2.8; skin = Color("ffe2cc"); skull(); _face(); _hair(); _headset(); _clothes(); _jacket(); _back(); _legs()

func _face() -> void:
	# her sister's, if her sister had ever been on a road trip
	gaze({"tall": 0.165, "tilt": -0.1, "lash": Color("4a2418"), "light": [Color("163f70"), Color("1f5c9c"), Color("2f86cc"), Color("55b4e8")]}); brows(HAIR.darkened(0.25), 0.2, 0.352, 0.012); blush(Color("ff8a7a"))
	for q in [[0.105, 0.147], [0.17, 0.15], [0.135, 0.095], [0.02, 0.135]]: for s in [-1.0, 1.0]: m.head.box(Vector3(s * q[0], q[1], -0.203), Vector3(0.016, 0.014, 0.008), Color("d98a5c"))
	var q := Mk.new(); slab(q, PackedVector2Array([Vector2(-0.062, 0.022), Vector2(0.062, 0.03), Vector2(0.046, -0.014), Vector2(0.01, -0.034), Vector2(-0.032, -0.022)]), Vector3.ZERO, Vector3.ZERO, 0.012, Color("8a3a44")); for s in [-1.0, 1.0]: q.box(Vector3(s * 0.024, 0.013, -0.006), Vector3(0.04, 0.018, 0.008), Color.WHITE)      # a gap between the front teeth
	q.box(Vector3(0.006, -0.02, -0.006), Vector3(0.036, 0.012, 0.006), Color("ff7a86")); add("mouth", q, Vector3(0, 0.072, -0.203), "head")

static func dip(k: Mk, way: Array, wide: Array, thick: float, c: Color, out: Vector3, n := 1) -> void:
	## A lock whose last n pieces have been in the blue pot.
	var z := way.size(); lock(k, way.slice(0, z - n), wide.slice(0, z - n), thick, c, out); lock(k, way.slice(z - n - 1), wide.slice(z - n - 1), thick, TIP, out)

func _hair() -> void:
	var h: Mk = m.head; cap(HAIR); nape(HAIR, 0.08); sides(HAIR, 0.06, -0.14)
	fringe(HAIR, [[-0.15, -0.215, 0.24, 0.12], [-0.06, -0.125, 0.31, 0.14], [0.03, -0.02, 0.335, 0.12], [0.09, 0.10, 0.315, 0.15], [0.17, 0.215, 0.23, 0.11]]); dip(h, [Vector3(-0.135, 0.47, -0.19), Vector3(-0.155, 0.395, -0.246), Vector3(-0.175, 0.31, -0.252), Vector3(-0.2, 0.235, -0.24)], [0.06, 0.075, 0.07, 0.0], 0.03, HAIR.lightened(0.07), Vector3(0, 0.1, -1))
	for s in [-1.0, 1.0]:
		dip(h, [Vector3(s * 0.205, 0.44, -0.13), Vector3(s * 0.245, 0.3, -0.17), Vector3(s * 0.235, 0.16, -0.18), Vector3(s * 0.215, 0.075, -0.19), Vector3(s * 0.285, -0.005, -0.235)], [0.1, 0.1, 0.095, 0.085, 0.0], 0.05, HAIR, Vector3(s, 0, -0.35), 2)
	for s in [-1.0, 1.0]: dip(h, [Vector3(s * 0.225, 0.4, 0.13), Vector3(s * 0.262, 0.25, 0.15), Vector3(s * 0.262, 0.11, 0.16), Vector3(s * 0.28, 0.05, 0.155), Vector3(s * 0.355, -0.02, 0.16)], [0.1, 0.13, 0.12, 0.085, 0.0], 0.05, HAIR, Vector3(s, 0, 0.3), 2)
	for i in 7: var x := (i - 3) * 0.073; var s := signf(x); var e: float = [0.0, -0.05, 0.02, -0.06, -0.01, -0.055, 0.01][i]; dip(h, [Vector3(x, 0.3, 0.24), Vector3(x * 1.08, 0.16, 0.272), Vector3(x * 1.2, 0.07 + e * 0.5, 0.275), Vector3(x * 1.55 + s * 0.02, -0.025 + e, 0.37)], [0.09, 0.1, 0.085, 0.0], 0.05, HAIR.darkened(0.05 + 0.06 * (i % 2)), Vector3(0, 0, 1))
	for q in [[-0.175, 0.13, 0.1], [-0.09, 0.2, 0.13], [0.005, 0.1, 0.13], [0.1, 0.17, 0.125], [0.18, 0.11, 0.1]]: lock(h, [Vector3(q[0] * 0.55, 0.55, 0.19), Vector3(q[0] * 0.95, 0.45, 0.262), Vector3(q[0] * 1.06, 0.3, 0.292), Vector3(q[0] * 1.1, q[1] + 0.07, 0.3), Vector3(q[0] * 1.3, q[1], 0.335)], [0.07, q[2], q[2] * 1.08, q[2] * 0.75, 0.0], 0.05, HAIR.lightened(0.05 if q[1] > 0.12 else 0.0), Vector3(q[0], 0.1, 1))
	# the rest of it went up in a hurry, a few years ago
	var t := Mk.new(); t.torus(Vector3(0, 0.03, 0), 0.075, 0.038, RED, 10, 5); t.ball(Vector3(0, 0.07, 0.01), Vector3(0.1, 0.08, 0.1), HAIR, 8, 5)
	for q in [      # up, over and down again: where the top of its arc is, where it ends, how wide
			[0.02, 0.46, -0.02, -0.14, 0.52, -0.06, 0.12], [0.2, 0.52, 0.0, 0.4, 0.46, -0.02, 0.15], [0.4, 0.38, 0.03, 0.54, 0.02, 0.02, 0.15], [-0.18, 0.36, 0.02, -0.34, 0.16, 0.0, 0.13], [0.12, 0.4, -0.08, 0.14, 0.5, -0.2, 0.11],
			[0.12, 0.5, 0.14, 0.18, 0.5, 0.34, 0.14], [0.3, 0.36, 0.2, 0.42, 0.1, 0.32, 0.14], [0.06, 0.34, 0.3, 0.08, 0.06, 0.42, 0.15], [-0.14, 0.34, 0.2, -0.24, 0.1, 0.32, 0.13], [0.2, 0.2, 0.2, 0.26, -0.04, 0.27, 0.12]]:
		var u := Vector3(q[0], q[1], q[2]); var e := Vector3(q[3], q[4], q[5]); var o := Vector3(0, 0.05, 0.01); var l := []; for i in 5: var v := i / 4.0; l.append(o.lerp(u, v).lerp(u.lerp(e, v), v))
		dip(t, l, [0.06, q[6], q[6] * 1.15, q[6] * 0.72, 0.0], 0.08, HAIR.lightened(0.06 if q[5] < 0.0 else 0.0).darkened(0.05 if q[4] < 0.11 else 0.0), Vector3(0, 0.15, -1) if q[5] < 0.1 else Vector3(0, 0.5, 1), 2)
	beat("tail", t, Vector3(0.06, 0.52, 0.13), "head", {"axis": Vector3(1, 0, 0.3).normalized(), "by": 0.05, "hz": 2.2, "run": 3.0, "turn": Vector3(0.12, 0, -0.2)})

func _headset() -> void:
	# a car radio, with the car taken off
	var h: Mk = m.head; lock(h, [Vector3(-0.285, 0.26, 0.0), Vector3(-0.285, 0.44, 0.0), Vector3(-0.19, 0.565, 0.0), Vector3(0, 0.595, 0.0), Vector3(0.19, 0.565, 0.0), Vector3(0.285, 0.44, 0.0), Vector3(0.285, 0.26, 0.0)], [0.045], 0.1, NAVY, Vector3(0, 0, 1)); lock(h, [Vector3(-0.17, 0.592, 0.0), Vector3(0, 0.618, 0.0), Vector3(0.17, 0.592, 0.0)], [0.035], 0.12, SKY, Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:
		for q in [[0.262, 0.125, 0.05, NAVY], [0.3, 0.115, 0.05, SKY], [0.332, 0.085, 0.02, CHROME], [0.345, 0.062, 0.02, G()]]: h.at(Vector3(s * q[0], 0.2, 0.01), Vector3(0, 0, PI * 0.5)); h.cyl(Vector3.ZERO, q[1], q[1], q[2], q[3], 10)
		h.at(Vector3(s * 0.358, 0.2, 0.01), Vector3(0.5, 0, 0)); h.box(Vector3(0, 0.02, 0), Vector3(0.014, 0.07, 0.016), RED); h.at()
	lock(h, [Vector3(0.3, 0.14, -0.05), Vector3(0.3, 0.07, -0.16), Vector3(0.24, 0.025, -0.25), Vector3(0.14, 0.02, -0.285)], [0.024], 0.02, NAVY, Vector3(0, 1, 0)); h.ball(Vector3(0.125, 0.022, -0.285), Vector3(0.042, 0.034, 0.034), INK, 7, 5); h.box(Vector3(0.165, 0.022, -0.28), Vector3(0.016, 0.05, 0.05), RED)
	# the aerial has been through a car wash it should not have been through
	var a := Mk.new(); for i in 4: a.cyl(Vector3(0, 0.018 + i * 0.026, 0), 0.036 - i * 0.004, 0.036 - i * 0.004, 0.015, CHROME if i % 2 else INK, 8)
	var l := [Vector3(0, 0.1, 0), Vector3(-0.07, 0.36, 0.02), Vector3(0.0, 0.5, 0.03), Vector3(-0.12, 0.72, 0.04)]; for i in 3: rod(a, l[i], l[i + 1], [0.018, 0.015, 0.012][i], CHROME); a.ball(l[i + 1], Vector3.ONE * [0.026, 0.024, 0.04][i], RED if i == 2 else CHROME.darkened(0.2), 6, 4)
	beat("aerial", a, Vector3(-0.3, 0.3, 0.03), "head", {"by": 0.035, "hz": 2.6, "run": 2.5, "turn": Vector3(0, 0, 0.27)})
	var f := Mk.new(); four(f, Vector3(0, 0.085, 0.008), Vector3(0, -0.085, 0.008), Vector3(-0.27, -0.03, 0.008), Vector3(-0.27, 0.0, 0.008), CREAM, Vector3.BACK); four(f, Vector3(0, 0.085, -0.008), Vector3(0, -0.085, -0.008), Vector3(-0.27, -0.03, -0.008), Vector3(-0.27, 0.0, -0.008), CREAM, Vector3.FORWARD); f.box(Vector3(-0.065, -0.015, 0), Vector3(0.062, 0.05, 0.03), RED); f.box(Vector3(-0.065, 0.028, 0), Vector3(0.09, 0.036, 0.03), DUSK, 0.1); f.box(Vector3(-0.065, -0.02, 0), Vector3(0.018, 0.03, 0.034), G())
	beat("flag", f, Vector3(-0.092, 0.61, 0.035), "aerial", {"axis": Vector3.UP, "by": 0.28, "hz": 4.0, "run": 1.2, "turn": Vector3(0, 0.5, 0)})
	for i in 2:
		var d := Mk.new(); var n := 0.1 + 0.2 * i; d.cyl(Vector3(0, -n * 0.5, 0), 0.007, 0.007, n, CREAM, 4); var c: Color = [RED, SKY][i]
		for k in 2: d.at(Vector3(0, -n - 0.05, 0), Vector3(0.35 + k * 0.3, 0.5 + k * 0.35, 0.25 * k)); d.box(Vector3.ZERO, Vector3.ONE * 0.12, c.lightened(0.08 * k))
		d.at(Vector3(0, -n - 0.05, 0), Vector3(0.35, 0.5, 0)); for z in [-1.0, 1.0]: for q in ([[0, 0]] if z > 0.0 else [[-1, -1], [1, 1], [0, 0]]): d.box(Vector3(q[0] * 0.03, q[1] * 0.03, z * 0.068), Vector3(0.024, 0.024, 0.012), CREAM); d.box(Vector3(z * 0.068, q[0] * 0.03, q[1] * 0.03), Vector3(0.012, 0.024, 0.024), CREAM)
		hang("dice%d" % i, d, Vector3(-0.07, 0.355, 0.02), "aerial", {"free": 0.12, "lift": 0.7, "soft": 1.5, "turn": Vector3(-0.42 * i, 0, -0.27 - 0.32 * i)})

func _clothes() -> void:
	var b: Mk = m.body; torso(CREAM, SAND); for i in 2: b.box(Vector3(0, 0.1 + i * 0.115, 0), Vector3(0.56 - i * 0.015, 0.055, 0.348 - i * 0.008), DUSK, 0.99)
	b.box(Vector3(0, 0.44, 0), Vector3(0.522, 0.27, 0.328), NAVY.lightened(0.04), 0.93)      # plain up here, so that you see what matters
	b.box(Vector3(0, 0.62, 0), Vector3(0.28, 0.05, 0.28), RED); b.box(Vector3(0, 0.02, 0), Vector3(0.53, 0.06, 0.35), INK); b.box(Vector3(0, -0.06, 0), Vector3(0.5, 0.1, 0.33), SAND)
	# the belt came with her when she got out. It is still plugged in
	lock(b, [Vector3(-0.16, 0.645, 0.1), Vector3(-0.155, 0.65, -0.1), Vector3(-0.13, 0.57, -0.235), Vector3(0.05, 0.33, -0.25), Vector3(0.215, 0.09, -0.262)], [0.095], 0.022, INK.lightened(0.08), Vector3(0, 0.35, -1)); lock(b, [Vector3(-0.155, 0.663, -0.1), Vector3(-0.13, 0.575, -0.249), Vector3(0.05, 0.333, -0.262), Vector3(0.2, 0.11, -0.272)], [0.03], 0.012, CHROME.darkened(0.2), Vector3(0, 0.35, -1))
	b.at(Vector3(0.235, 0.05, -0.262), Vector3(0, 0, 0.62)); b.box(Vector3.ZERO, Vector3(0.125, 0.14, 0.05), INK); b.box(Vector3(0, 0.082, 0), Vector3(0.1, 0.035, 0.022), CHROME); b.box(Vector3(0, -0.012, -0.03), Vector3(0.08, 0.06, 0.02), RED); b.at()
	var e := Mk.new(); lock(e, [Vector3.ZERO, Vector3(0, -0.2, 0.02), Vector3(0.01, -0.42, 0.0)], [0.095], 0.02, INK.lightened(0.08)); lock(e, [Vector3(0, 0, 0.011), Vector3(0, -0.2, 0.031), Vector3(0.01, -0.42, 0.011)], [0.03], 0.012, CHROME.darkened(0.2)); e.box(Vector3(0.01, -0.455, 0), Vector3(0.13, 0.08, 0.035), CHROME); e.box(Vector3(0.01, -0.53, 0), Vector3(0.075, 0.08, 0.02), CHROME.lightened(0.2)); e.box(Vector3(0.01, -0.53, 0), Vector3(0.032, 0.03, 0.024), INK)
	hang("strap", e, Vector3(0.19, -0.03, 0.262), "body", {"free": 0.07, "lift": 1.0, "turn": Vector3(-0.12, 0, 0.14)})
	# the key
	for s in [-1.0, 1.0]: rod(b, Vector3(0.03 + s * 0.1, 0.645, -0.15), Vector3(0.125, 0.55, -0.2), 0.009, HAIR.darkened(0.45))
	var k := Mk.new(); k.at(Vector3(0, -0.05, 0), Vector3(PI * 0.5, 0, 0)); k.torus(Vector3.ZERO, 0.056, 0.021, GOLD, 8, 4); k.at(); k.box(Vector3(0, -0.168, 0), Vector3(0.03, 0.14, 0.026), GOLD); for i in 2: k.box(Vector3(0.034, -0.178 - i * 0.044, 0), Vector3(0.046, 0.025, 0.026), GOLD)
	hang("key", k, Vector3(0.125, 0.56, -0.212), "body", {"front": true, "free": 0.05, "soft": 1.5, "lift": 0.3})

func _jacket() -> void:
	# two sizes too big, and one shoulder has given up
	var b: Mk = m.body; slab(b, PackedVector2Array([Vector2(-0.3, 0.645), Vector2(0.1, 0.645), Vector2(0.31, 0.37), Vector2(0.325, 0.02), Vector2(-0.325, 0.02)]), Vector3(0, 0, 0.212), Vector3.ZERO, 0.075, SKY)
	b.box(Vector3(-0.3, 0.3, 0.0), Vector3(0.05, 0.6, 0.38), DUSK); b.box(Vector3(0.3, 0.18, 0.0), Vector3(0.05, 0.36, 0.38), DUSK); b.box(Vector3(-0.235, 0.635, 0.02), Vector3(0.2, 0.06, 0.42), SKY)
	b.at(Vector3(-0.235, 0.32, -0.205), Vector3(0, 0, -0.06)); b.box(Vector3.ZERO, Vector3(0.17, 0.63, 0.055), SKY, 0.95); b.box(Vector3(0.085, 0, -0.005), Vector3(0.018, 0.63, 0.06), CREAM); b.box(Vector3(-0.02, -0.16, -0.03), Vector3(0.12, 0.03, 0.02), DUSK)
	b.at(Vector3(0.255, 0.19, -0.205), Vector3(0, 0, 0.1)); b.box(Vector3.ZERO, Vector3(0.14, 0.37, 0.055), SKY, 0.95); b.box(Vector3(-0.07, 0, -0.005), Vector3(0.018, 0.37, 0.06), CREAM); b.at()
	for q in [[0.0, 0.215, 0.66, 0.1], [-0.245, -0.205, 0.19, 0.075], [0.265, -0.205, 0.15, 0.075]]: b.box(Vector3(q[0], -0.015, q[1]), Vector3(q[2], 0.09, q[3]), NAVY); b.box(Vector3(q[0], -0.015, q[1] * 1.01), Vector3(q[2] + 0.004, 0.022, q[3] + 0.006), CREAM)
	# its collar starts at her ear and ends at her elbow
	lock(b, [Vector3(-0.235, 0.5, -0.24), Vector3(-0.235, 0.635, -0.205), Vector3(-0.235, 0.69, 0.0), Vector3(-0.16, 0.7, 0.19), Vector3(0.03, 0.68, 0.245), Vector3(0.2, 0.54, 0.25), Vector3(0.3, 0.4, 0.22)], [0.02, 0.12, 0.13, 0.15, 0.16, 0.15, 0.13], 0.07, NAVY, Vector3(0, 0.1, 1))
	# a lemon one, with the one candle, for luck. And the smell of a new car
	b.box(Vector3(-0.24, 0.29, -0.245), Vector3(0.12, 0.065, 0.03), CREAM); b.box(Vector3(-0.24, 0.326, -0.247), Vector3(0.13, 0.03, 0.036), GOLD); for i in 2: b.box(Vector3(-0.268 + i * 0.05, 0.305, -0.248), Vector3(0.024, 0.03, 0.034), GOLD)
	b.box(Vector3(-0.24, 0.366, -0.246), Vector3(0.026, 0.055, 0.02), RED); b.box(Vector3(-0.24, 0.415, -0.246), Vector3(0.036, 0.05, 0.022), Color("ffb13d"), 0.2)
	var t := Mk.new(); t.cyl(Vector3(0, -0.03, 0), 0.008, 0.008, 0.1, NAVY, 4); for i in 3: t.box(Vector3(0, -0.12 - i * 0.05, 0), Vector3(0.1 + i * 0.03, 0.065, 0.02), Color("2f9a62").lightened(0.06 * i), 0.4)
	t.box(Vector3(0, -0.265, 0), Vector3(0.03, 0.04, 0.02), Color("8a5a34")); knee("tree", t, Vector3(-0.17, -0.04, -0.19), "l", {"much": 0.75})
	# sleeves
	arm("l", SKY, SKY, NAVY, skin, 1.2, 1.35); arm("r", CREAM, SKY, NAVY, skin, 1.0, 1.35); var a: Mk = m.armr; for i in 2: a.box(Vector3(0, -0.01 - i * 0.1, 0), Vector3(0.188 - i * 0.005, 0.045, 0.2 - i * 0.005), DUSK)
	a.box(Vector3(0.005, -0.27, 0), Vector3(0.235, 0.2, 0.245), SKY, 1.06); a.at(Vector3(0.005, -0.17, 0), Vector3(0, 0, -0.16)); a.box(Vector3.ZERO, Vector3(0.265, 0.075, 0.275), NAVY); a.at()
	for s in ["l", "r"]: var f: Mk = m["fore" + s]; f.box(Vector3(0, -0.245, 0), Vector3(0.222, 0.07, 0.235), NAVY); f.box(Vector3(0, -0.245, 0), Vector3(0.226, 0.018, 0.239), CREAM)
	# on her sleeve, the only traffic light she has ever seen that stays like this
	a = m.arml; a.box(Vector3(-0.112, -0.165, 0), Vector3(0.03, 0.255, 0.115), INK); a.box(Vector3(-0.11, -0.165, 0), Vector3(0.022, 0.28, 0.14), CREAM); for i in 3: a.at(Vector3(-0.128, -0.09 - i * 0.075, 0), Vector3(0, 0, PI * 0.5)); a.cyl(Vector3.ZERO, 0.03, 0.03, 0.014, [RED, Color("7a5a34"), Color("2c6650")][i], 8); a.at()

func _back() -> void:
	var b: Mk = m.body; var z := 0.252; b.at(Vector3(-0.09, 0.4, z + 0.002), Vector3(0, 0, 0.12)); b.box(Vector3.ZERO, Vector3(0.3, 0.1, 0.014), GOLD); b.at(); word(b, "+11", Vector3(-0.136, 0.3945, z + 0.012), 0.0135, NAVY, Vector3(0, 0, 0.12)); b.at(Vector3(-0.016, 0.409, z + 0.012), Vector3(0, 0, 0.12)); for i in 25: if "1000111011101011000110001"[i] == "1": b.box(Vector3(i % 5 - 2, 2 - i / 5, 0) * 0.0135, Vector3(0.0135, 0.0135, 0.008), NAVY)
	b.at()      # so far she once got in a single day
	# seen from behind she is, in every way that counts, a car
	b.box(Vector3(0, 0.235, z), Vector3(0.36, 0.145, 0.018), NAVY); b.box(Vector3(0, 0.235, z + 0.006), Vector3(0.335, 0.12, 0.02), CREAM); b.box(Vector3(-0.146, 0.235, z + 0.008), Vector3(0.042, 0.12, 0.022), DUSK); word(b, "THEA", Vector3(0.022, 0.235, z + 0.018), 0.0175, NAVY, Vector3.ZERO)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.255, 0.235, z), Vector3(0.095, 0.145, 0.03), CHROME.darkened(0.15)); b.box(Vector3(s * 0.255, 0.262, z + 0.012), Vector3(0.075, 0.07, 0.03), RED); b.box(Vector3(s * 0.255, 0.196, z + 0.012), Vector3(0.075, 0.038, 0.03), Color("ffb13d"))
	b.box(Vector3(0, 0.095, z + 0.01), Vector3(0.6, 0.06, 0.05), CHROME); b.box(Vector3(0, 0.083, z + 0.014), Vector3(0.61, 0.02, 0.052), CHROME.darkened(0.3))

func _legs() -> void:
	legs(TIGHTS, TIGHTS, RED, CREAM)
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var g: Mk = m["leg" + s]; var f: Mk = m["shin" + s]
		g.box(Vector3(0, -0.07, 0), Vector3(0.235, 0.2, 0.265), SAND, 0.95); g.box(Vector3(0, -0.175, 0), Vector3(0.25, 0.045, 0.28), SAND.lightened(0.35)); g.box(Vector3(x * 0.06, -0.09, 0.13), Vector3(0.1, 0.08, 0.012), SAND.darkened(0.18))
		for i in 2: g.box(Vector3(x * 0.1, -0.26 - i * 0.1, 0), Vector3(0.012, 0.06, 0.03), CREAM); f.box(Vector3(x * 0.086, -0.05 - i * 0.1, 0), Vector3(0.012, 0.06, 0.03), CREAM)      # the middle of the road
		f.box(Vector3(0, -0.285, 0.005), Vector3(0.2, 0.13, 0.22), RED); f.box(Vector3(0, -0.222, 0.005), Vector3(0.21, 0.03, 0.23), CREAM); f.box(Vector3(0, -0.4, -0.2), Vector3(0.205, 0.11, 0.06), CREAM); for i in 3: f.box(Vector3(0, -0.27 - i * 0.035, -0.112 - i * 0.012), Vector3(0.11, 0.014, 0.02), CREAM)
		f.box(Vector3(0, -0.43, 0.125), Vector3(0.1, 0.05, 0.02), DUSK)
		f.at(Vector3(0, -0.385, -0.24), Vector3(PI * 0.5, 0, 0)); f.cyl(Vector3.ZERO, 0.06, 0.06, 0.045, CHROME, 10); f.cyl(Vector3(0, -0.024, 0), 0.044, 0.044, 0.012, G() if s == "l" else INK.lightened(0.12), 10); f.at()
		if s == "r": for w in [-1.0, 1.0]: f.at(Vector3(0, -0.385, -0.272), Vector3(0, 0, w * 0.78)); f.box(Vector3.ZERO, Vector3(0.12, 0.022, 0.006), CREAM)      # one of them has been broken since the first week
		f.at()
