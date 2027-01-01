extends Guise
## VALENTINA, THE MOST RECOMMENDED. A ring light for a halo and screens for wings: everything about her is there to be seen, and seen again.
## "home" is who was underneath: shorter, brown eyed, in a hoodie from the soup place.

const HAIR := Color("f07cc0"); const ROOT := Color("7a4638"); const HOT := Color("f03a80"); const PALE := Color("fbdcea"); const VELVET := Color("74389a"); const SUN := Color("ffc533"); const KNIT := Color("a98fd8"); const CREAM := Color("f6e6cf"); const JEANS := Color("56618f")

func wear() -> void:
	skin = Color("ffe0d0"); if form == "home": _home(); return
	eye = Color("c82874"); glow = Color("ff8ad0"); winks = true; high = 2.75; skull(); eyes({"tall": 0.13, "wide": 0.09}); hair(HAIR, {"low": 0.0, "side": 0.06, "fringe": [[-0.1, 0.22], [0.14, 0.14]]}); var h: Mk = m.head
	for s in [-1.0, 1.0]: var t := Mk.new(); t.box(Vector3(0, -0.28, 0), Vector3(0.17, 0.56, 0.16), HAIR, 0.75); t.box(Vector3(0, -0.6, 0), Vector3(0.13, 0.12, 0.13), VELVET.lightened(0.25), 1.3); h.ball(Vector3(s * 0.24, 0.4, 0.06), Vector3.ONE * 0.06, SUN, 6, 4); hang("bunch" + ("l" if s < 0 else "r"), t, Vector3(s * 0.31, 0.4, 0.08), "head", {"free": 0.07, "turn": Vector3(0, 0, s * 0.2)})
	bow(h, Vector3(0, 0.53, 0.05), 0.55, HOT, Vector3.ZERO, SUN, false); h.at(Vector3(0, 0.3, 0.32), Vector3(PI * 0.5, 0, 0)); h.torus(Vector3.ZERO, 0.46, 0.03, G(), 16, 4); h.at()
	torso(PALE, HOT, 0.94, 0.5); var b: Mk = m.body; for s in [-1.0, 1.0]: b.box(Vector3(s * 0.2, 0.38, 0), Vector3(0.15, 0.46, 0.38), VELVET)
	b.box(Vector3(0, 0.38, 0.17), Vector3(0.5, 0.46, 0.05), VELVET); heart(b, Vector3(0, 0.47, -0.19), 0.15, HOT); skirt(0.12, 0.3, 0.27, 0.48, HOT, SUN); b.box(Vector3(0, 0.12, 0), Vector3(0.52, 0.07, 0.37), SUN)
	arms(VELVET, VELVET.lightened(0.08), SUN, PALE, 1.3); legs(PALE, HOT, HOT.darkened(0.15), SUN)
	for s in [-1.0, 1.0]: for i in 2: var p := Mk.new(); p.box(Vector3.ZERO, Vector3(0.26, 0.34, 0.03), INK); p.box(Vector3(0, 0, 0.005), Vector3(0.21, 0.28, 0.035), HOT if i else VELVET); heart(p, Vector3.ZERO, 0.13, Color.WHITE, Vector3.ZERO, 0.06); float_("screen%d%s" % [i, "l" if s < 0 else "r"], p, Vector3(s * (0.58 + i * 0.22), 0.5 - i * 0.34, 0.36), "body", {"bob": 0.04, "hz": 1.8 + i * 0.4, "turn": Vector3(0, s * -0.35, s * -0.15)})
func _home() -> void:
	eye = Color("6a3c1c"); glow = Color("b06a3a"); size = 0.94; high = 2.3; skull(); eyes(); hair(HAIR, {"low": -0.06, "side": 0.02, "high": 0.05, "fringe": [[-0.1, 0.22], [0.14, 0.14]]}); var h: Mk = m.head; h.box(Vector3(0, 0.43, 0.03), Vector3(0.45, 0.1, 0.45), ROOT, 0.86); h.ball(Vector3(0, 0.55, 0.1), Vector3(0.13, 0.12, 0.13), HAIR, 7, 5)
	torso(KNIT, KNIT.darkened(0.12), 0.94, 0.6); var b: Mk = m.body; b.box(Vector3(0, 0.6, 0.06), Vector3(0.5, 0.16, 0.44), KNIT.darkened(0.12)); b.box(Vector3(0, 0.14, -0.18), Vector3(0.34, 0.16, 0.04), KNIT.darkened(0.12)); for s in [-1.0, 1.0]: b.box(Vector3(s * 0.06, 0.44, -0.175), Vector3(0.02, 0.18, 0.02), CREAM)
	heart(b, Vector3(0, 0.36, 0.18), 0.2, CREAM); arms(KNIT, KNIT, KNIT.darkened(0.15), skin, 1.25, 1.2); legs(JEANS, JEANS, Color("e8507c"), CREAM)
