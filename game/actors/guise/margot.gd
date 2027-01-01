extends Guise
## MARGOT, THE CHAIRWOMAN. The coat of somebody who runs a street, thrown over her shoulders because there was no time to put it on. A garden fence for a crown,
## with one picket that will not stand straight, roof tiles for epaulettes, a key to every house, and the porch light that stays on, which she takes along.

const HAIR := Color("b4502c"); const LIT := Color("c9633a"); const GREEN := Color("34805a"); const DEEP := Color("1f4f3b"); const CREAM := Color("f0deba"); const MOSS := Color("7fb48c"); const TILE := Color("d4502f"); const WOOD := Color("7a4a30")

func wear() -> void:
	glow = Color("52b47e"); skin = Color("ffe0ca"); high = 2.6; skull(); gaze({"tall": 0.162, "tilt": 0.15, "lash": Color("4a2418"), "light": [Color("173a2c"), Color("24604a"), Color("3c8a66"), Color("62b488")]}); brows(HAIR.darkened(0.35), -0.2, 0.34); blush(Color("ff8f86")); mouth("smirk")
	for q in [[-0.07, 0.145], [-0.1, 0.16], [0.07, 0.145], [0.1, 0.16], [0.0, 0.15]]: m.head.box(Vector3(q[0], q[1], -0.2), Vector3(0.014, 0.014, 0.01), Color("e09a78"))      # the family freckles
	for s in [-1.0, 1.0]: m.head.at(Vector3(s * 0.172, 0.29, -0.205), Vector3(0, 0, s * 0.7)); m.head.box(Vector3.ZERO, Vector3(0.05, 0.014, 0.014), Color("4a2418")); m.head.at()
	_hair(); _blazer(); _coat()
	# keys on one side, the light on the other
	var k := Mk.new(); k.at(Vector3(0, -0.07, 0), Vector3(0, 0, PI * 0.5)); k.torus(Vector3.ZERO, 0.07, 0.013, GOLD, 12, 4); for i in 6: var a := (i - 2.5) * 0.32; k.at(Vector3(0, -0.13, 0), Vector3(a, 0, 0)); k.box(Vector3(0, -0.1, 0), Vector3(0.015, 0.16, 0.024), [GOLD, Color("dfe6f2"), TILE, Color("5aa9ff"), GOLD, PINK][i]); k.box(Vector3(0, -0.165, 0.02), Vector3(0.015, 0.024, 0.034), GOLD)
	hang("keys", k, Vector3(0.3, 0.04, -0.05), "body", {"free": 0.1, "lift": 0.9, "soft": 1.6})
	var n := Mk.new(); n.cyl(Vector3(0, -0.03, 0), 0.008, 0.008, 0.06, INK, 4); n.cyl(Vector3(0, -0.085, 0), 0.1, 0.022, 0.07, INK, 6); n.cyl(Vector3(0, -0.185, 0), 0.06, 0.074, 0.14, Color("ffe6a0"), 6); n.cyl(Vector3(0, -0.185, 0), 0.078, 0.078, 0.02, INK, 6); n.cyl(Vector3(0, -0.265, 0), 0.08, 0.08, 0.026, INK, 6); n.ball(Vector3(0, -0.18, 0), Vector3(0.03, 0.05, 0.03), Color("fffbe8"), 6, 4); for i in 3: var a := i * TAU / 3.0; n.box(Vector3(cos(a) * 0.072, -0.185, sin(a) * 0.072), Vector3(0.012, 0.15, 0.012), INK)
	hang("porch", n, Vector3(-0.33, 0.04, -0.07), "body", {"free": 0.08, "lift": 0.9, "soft": 1.3})

func _hair() -> void:
	## Up, out of the way, with two pencils through it. Some of it does as it likes.
	var h: Mk = m.head; cap(HAIR); nape(HAIR, 0.08); sides(HAIR, 0.1, -0.15); fringe(HAIR, [[0.14, 0.2, 0.25, 0.13], [0.05, 0.11, 0.325, 0.15], [-0.16, -0.2, 0.23, 0.13], [-0.07, -0.045, 0.3, 0.17]])
	for i in 6: var x := (i - 2.5) * 0.085; lock(h, [Vector3(x * 0.6, 0.53, 0.17), Vector3(x * 0.95, 0.4, 0.262), Vector3(x * 1.08, 0.25, 0.275), Vector3(x * 0.9, 0.1 + 0.04 * (i % 2), 0.235)], [0.07, 0.11, 0.115, 0.0], 0.055, LIT if i % 2 else HAIR, Vector3(x, 0.1, 1))
	for s in [-1.0, 1.0]:
		lock(h, [Vector3(s * 0.2, 0.44, -0.1), Vector3(s * 0.258, 0.28, -0.15), Vector3(s * 0.25, 0.1, -0.17), Vector3(s * 0.2, -0.04, -0.2), Vector3(s * 0.225, -0.13, -0.2), Vector3(s * 0.285, -0.12, -0.19)], [0.1, 0.12, 0.1, 0.075, 0.05, 0.0], 0.06, HAIR, Vector3(s, 0, -0.3), LIT); h.ball(Vector3(s * 0.235, 0.09, 0.02), Vector3.ONE * 0.026, GOLD, 6, 4)
		for q in [0.0, 1.0]: lock(h, [Vector3(s * 0.19, 0.5, 0.1 - q * 0.09), Vector3(s * 0.25, 0.38, 0.14 - q * 0.1), Vector3(s * 0.25, 0.22, 0.17 - q * 0.1), Vector3(s * 0.225, 0.08, 0.16 - q * 0.08)], [0.1, 0.115, 0.1, 0.0], 0.05, LIT if q else HAIR, Vector3(s, 0, 0))
	var b := Vector3(0, 0.66, 0.12); h.ball(b, Vector3(0.2, 0.165, 0.19), HAIR, 10, 6); for i in 5: var a := i * TAU / 5.0 + 0.3; var u := Vector3(cos(a), 0, sin(a)); lock(h, [b + u * 0.19 + Vector3(0, -0.07, 0), b + u.rotated(Vector3.UP, 0.5) * 0.205 + Vector3(0, 0.04, 0), b + u.rotated(Vector3.UP, 1.1) * 0.13 + Vector3(0, 0.15, 0), b + u.rotated(Vector3.UP, 2.0) * 0.03 + Vector3(0, 0.17, 0)], [0.07, 0.12, 0.1, 0.03], 0.05, LIT if i % 2 else HAIR.darkened(0.06), u)
	h.at(Vector3(0, 0.55, 0.1), Vector3(0.2, 0, 0)); h.torus(Vector3.ZERO, 0.135, 0.034, TILE, 12, 5); h.at()
	rod(h, Vector3(-0.34, 0.82, 0.19), Vector3(0.27, 0.57, 0.08), 0.02, GOLD); rod(h, Vector3(0.27, 0.57, 0.08), Vector3(0.315, 0.552, 0.072), 0.014, WOOD); rod(h, Vector3(0.3, 0.86, 0.13), Vector3(-0.25, 0.56, 0.15), 0.02, Color("4d9df0")); h.ball(Vector3(0.305, 0.863, 0.13), Vector3.ONE * 0.03, PINK, 6, 4)
	for s in [-1.0, 1.0]: var w := Mk.new(); lock(w, [Vector3.ZERO, Vector3(s * 0.05, -0.12, 0.05), Vector3(s * 0.03, -0.26, 0.06), Vector3(s * 0.08, -0.38, 0.09)], [0.04, 0.055, 0.04, 0.0], 0.03, LIT); hang("wisp" + ("l" if s < 0 else "r"), w, Vector3(s * 0.13, 0.56, 0.26), "head", {"free": 0.08, "soft": 1.5})
	var n := 13; for i in n:      # the fence, all the way round
		var a := (i - 6) * TAU / (n + 1.0); var u := Vector3(sin(a), 0, -cos(a)); var o := Vector3(0, 0.55, 0.025) + u * 0.238; var bad := i == 8; var tall := 0.17 + 0.025 * maxf(cos(a), 0.0); h.at(o, Vector3(0.06 if not bad else -0.25, -a, 0.3 if bad else 0.0)); h.box(Vector3.ZERO, Vector3(0.06, tall, 0.024), Color("fffaf0")); h.at(o + h.xf.basis * Vector3(0, tall * 0.5 + 0.024, 0), h.xf.basis.get_euler()); h.box(Vector3.ZERO, Vector3(0.06, 0.05, 0.024), Color("fffaf0"), 0.1)
		for y in [-0.035, 0.03]: h.at(Vector3(0, 0.55 + y, 0.025) + u * 0.222, Vector3(0.06, -a, 0)); h.box(Vector3.ZERO, Vector3(0.115, 0.022, 0.02), Color("d6dfe2"))
	flower(h, Vector3(0.225, 0.51, -0.16), 0.078, Color("ff6f8e"), GOLD, Vector3(0, -0.95, 0.3)); flower(h, Vector3(0.262, 0.455, -0.06), 0.055, CREAM, GOLD, Vector3(0, -1.3, 0)); lock(h, [Vector3(0.24, 0.47, -0.13), Vector3(0.275, 0.42, -0.14), Vector3(0.27, 0.36, -0.16)], [0.03, 0.06, 0.0], 0.014, Color("4f9a58"), Vector3(1, 0, -0.5))

func _blazer() -> void:
	## Two rows of buttons, a soft scarf, and the chain of office with the house on it.
	var b: Mk = m.body; b.box(Vector3(0, 0.43, 0), Vector3(0.52, 0.36, 0.34), GREEN, 0.96); b.box(Vector3(0, 0.15, 0), Vector3(0.45, 0.24, 0.32), GREEN, 1.12); b.box(Vector3(0, -0.03, 0), Vector3(0.48, 0.14, 0.33), DEEP); b.box(Vector3(0, 0.46, -0.162), Vector3(0.2, 0.3, 0.02), CREAM, 1.25)
	bow(b, Vector3(0, 0.565, -0.2), 0.2, CREAM, Vector3.ZERO, TILE)
	for s in [-1.0, 1.0]:
		b.at(Vector3(s * 0.14, 0.455, -0.176), Vector3(0, 0, s * 0.36)); b.box(Vector3.ZERO, Vector3(0.105, 0.31, 0.03), DEEP, 1.25); b.box(Vector3(s * 0.05, 0.0, -0.004), Vector3(0.012, 0.31, 0.03), GOLD); b.at()
		for i in 3: b.ball(Vector3(s * 0.085, 0.265 - i * 0.085, -0.172), Vector3(0.024, 0.024, 0.014), GOLD, 6, 3)
		for i in 6: var u := i / 5.0; b.ball(Vector3(s * lerpf(0.22, 0.035, u), 0.57 - sin(u * PI * 0.5) * 0.25, -0.198), Vector3.ONE * 0.026, GOLD, 6, 4)
	b.box(Vector3(0, 0.275, -0.208), Vector3(0.13, 0.095, 0.03), CREAM); b.at(Vector3(0, 0.352, -0.208)); b.box(Vector3.ZERO, Vector3(0.18, 0.065, 0.036), TILE, 0.15); b.at(); b.box(Vector3(0, 0.258, -0.226), Vector3(0.034, 0.055, 0.01), WOOD); b.box(Vector3(0.04, 0.29, -0.226), Vector3(0.026, 0.026, 0.01), GOLD)
	b.box(Vector3(0, 0.035, 0), Vector3(0.49, 0.07, 0.35), WOOD); b.box(Vector3(0, 0.035, -0.18), Vector3(0.1, 0.085, 0.02), GOLD); skirt(0.0, 0.38, 0.26, 0.45, CREAM, MOSS, 22, 0.66); _hem()
	arms(GREEN, GREEN.darkened(0.08), CREAM, skin); legs(Color("3a3430"), DEEP, WOOD, GOLD.darkened(0.15))
	for s in ["l", "r"]: m["shin" + s].box(Vector3(0, -0.02, 0), Vector3(0.19, 0.055, 0.21), TILE); m["shin" + s].box(Vector3(0, -0.06, 0), Vector3(0.186, 0.018, 0.206), GOLD); m["shin" + s].box(Vector3(0, -0.345, -0.13), Vector3(0.12, 0.03, 0.1), GOLD); m["fore" + s].box(Vector3(0, -0.2, 0), Vector3(0.165, 0.02, 0.185), GOLD)
func _hem() -> void:
	## A red band at the foot of the skirt: on the back of it, and on the two pieces in front that move.
	var n := 22; var deep := 0.66
	for i in n:
		var mid := (i + 0.5) * TAU / n; var front := -sin(mid) > 0.45; var k: Mk = m.body if not front else null; if front: for q in extra: if q[0] == ("skirtl" if cos(mid) < 0.0 else "skirtr"): k = q[1]
		var p := Vector3(cos(i * TAU / n), 0, sin(i * TAU / n) * deep); var q := Vector3(cos((i + 1) * TAU / n), 0, sin((i + 1) * TAU / n) * deep); var hi := Vector3(0, -0.325, 0); var lo := Vector3(0, -0.365, 0); four(k, hi + p * 0.428, hi + q * 0.428, lo + q * 0.449, lo + p * 0.449, TILE, p + q)

func _coat() -> void:
	## With roofs on the shoulders and nobody in the sleeves.
	var b: Mk = m.body; b.box(Vector3(0, 0.625, 0.05), Vector3(0.5, 0.09, 0.36), DEEP); b.box(Vector3(0, 0.68, 0.19), Vector3(0.44, 0.17, 0.06), DEEP.lightened(0.07), 1.14); b.box(Vector3(0, 0.765, 0.19), Vector3(0.505, 0.018, 0.066), GOLD)
	for s in [-1.0, 1.0]:
		b.at(Vector3(s * 0.385, 0.625, 0.02), Vector3(0, 0, -s * 0.34)); b.box(Vector3.ZERO, Vector3(0.32, 0.05, 0.39), DEEP)
		for i in 3: for j in 3: b.box(Vector3(s * (-0.09 + i * 0.105), 0.06 - i * 0.012, -0.135 + j * 0.135), Vector3(0.12, 0.035, 0.125), [TILE, TILE.darkened(0.14), TILE.lightened(0.1)][(i * 2 + j) % 3])
		b.box(Vector3(s * 0.165, 0.005, 0), Vector3(0.025, 0.04, 0.42), GOLD); if s > 0.0: b.box(Vector3(-0.03, 0.14, 0.09), Vector3(0.08, 0.16, 0.08), Color("a8452f")); b.box(Vector3(-0.03, 0.23, 0.09), Vector3(0.1, 0.03, 0.1), CREAM)      # with a chimney
		b.at(); var v := Mk.new(); v.box(Vector3(0, -0.2, 0), Vector3(0.14, 0.44, 0.21), GREEN.darkened(0.14), 0.9); v.box(Vector3(0, -0.39, 0), Vector3(0.155, 0.05, 0.225), DEEP); v.box(Vector3(0, -0.425, 0), Vector3(0.16, 0.025, 0.23), GOLD); hang("sleeve" + ("l" if s < 0 else "r"), v, Vector3(s * 0.49, 0.585, 0.08), "body", {"turn": Vector3(-0.14, 0, s * 0.18), "lift": 0.7})
	var c := Mk.new(); c.box(Vector3(0, -0.3, 0), Vector3(0.9, 0.6, 0.04), DEEP, 0.7); for s in [-1.0, 1.0]: c.at(Vector3(s * 0.38, -0.3, 0.002), Vector3(0, 0, s * 0.225)); c.box(Vector3.ZERO, Vector3(0.02, 0.61, 0.046), GOLD)
	c.at(); c.at(Vector3(0, -0.2, 0.03)); c.box(Vector3.ZERO, Vector3(0.24, 0.17, 0.014), CREAM); c.box(Vector3(0, 0.135, 0), Vector3(0.33, 0.11, 0.018), TILE, 0.12); c.box(Vector3(0, -0.035, 0.008), Vector3(0.06, 0.1, 0.012), WOOD); for s in [-1.0, 1.0]: c.box(Vector3(s * 0.075, 0.01, 0.008), Vector3(0.045, 0.05, 0.012), GOLD)
	c.at(); hang("coat", c, Vector3(0, 0.62, 0.235), "body", {"turn": Vector3(-0.1, 0, 0), "lift": 0.75, "free": 0.02, "side": 0.4})
	var d := Mk.new(); d.box(Vector3(0, -0.25, 0), Vector3(1.06, 0.5, 0.04), DEEP, 0.85); d.box(Vector3(0, -0.18, 0.022), Vector3(0.92, 0.014, 0.012), MOSS); d.box(Vector3(0, -0.385, 0.022), Vector3(1.02, 0.014, 0.012), MOSS); d.box(Vector3(0, -0.47, 0), Vector3(1.08, 0.06, 0.05), GOLD); for s in [-1.0, 1.0]: d.at(Vector3(s * 0.488, -0.24, 0.002), Vector3(0, 0, s * 0.155)); d.box(Vector3.ZERO, Vector3(0.02, 0.47, 0.046), GOLD)
	d.at()
	for i in 6: var x := -0.375 + i * 0.15; d.box(Vector3(x, -0.325, 0.025), Vector3(0.09, 0.1, 0.012), CREAM); d.box(Vector3(x, -0.255, 0.026), Vector3(0.13, 0.055, 0.014), [TILE, GOLD, Color("5aa9ff"), TILE, PINK, MOSS][i], 0.1); d.box(Vector3(x, -0.335, 0.032), Vector3(0.026, 0.055, 0.01), WOOD if i != 2 else Color("ffe08a"))      # the whole street along the hem. In the blue house the light is on
	hang("coat2", d, Vector3(0, -0.58, 0), "coat", {"lift": 0.3, "free": 0.03, "side": 0.3})
