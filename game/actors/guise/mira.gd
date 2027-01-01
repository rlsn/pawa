extends Guise
## MIRA, the hostess. A dress like a birthday cake, a captain's hat she won off the captain, and a bow for whoever unwraps the evening.
## She is NOOR turned inside out, and her lining is Noor's night.

const HAIR := Color("f476b4"); const TIP := Color("ffb083"); const CANDY := Color("f0509e"); const CREAM := Color("ffeed2"); const LEMON := Color("ffc526"); const AQUA := Color("28b4cc"); const NIGHT := Color("343c86")

func wear() -> void:
	eye = Color("b8287a"); glow = Color("ffe04a"); skin = Color("ffe0cc"); high = 2.55; skull(); eyes({"tall": 0.13, "wide": 0.09}); hair(HAIR, {"low": 0.14, "fringe": [[0.0, 0.42]]}); var h: Mk = m.head
	h.at(Vector3(-0.07, 0.5, 0.0), Vector3(0, 0, 0.2)); h.cyl(Vector3(0, 0, 0), 0.17, 0.17, 0.08, NIGHT, 8); h.cyl(Vector3(0, 0.09, 0), 0.19, 0.23, 0.1, Color.WHITE, 8); h.box(Vector3(0, -0.02, -0.19), Vector3(0.24, 0.03, 0.12), NIGHT); h.box(Vector3(0, 0.07, -0.21), Vector3(0.09, 0.09, 0.03), LEMON); h.at()
	for s in [-1.0, 1.0]:      # like bells, and they ring as well
		h.ball(Vector3(s * 0.25, 0.34, 0.06), Vector3.ONE * 0.075, LEMON, 6, 4); var t := Mk.new(); t.cyl(Vector3(0, -0.12, 0), 0.15, 0.08, 0.24, HAIR, 7); t.cyl(Vector3(0, -0.33, 0), 0.19, 0.11, 0.2, HAIR.lerp(TIP, 0.5), 7); t.cyl(Vector3(0, -0.5, 0), 0.0, 0.15, 0.18, TIP, 7); hang("curl" + ("l" if s < 0 else "r"), t, Vector3(s * 0.33, 0.34, 0.06), "head", {"free": 0.08, "turn": Vector3(0, 0, s * 0.3)})
	torso(CANDY, CREAM, 0.94, 0.5); var b: Mk = m.body; b.box(Vector3(0, 0.34, -0.17), Vector3(0.2, 0.5, 0.03), CREAM); buttons(LEMON, 3, 0.0, 0.5, 0.14); b.box(Vector3(0, 0.62, 0), Vector3(0.46, 0.08, 0.4), AQUA)
	skirt(0.12, 0.2, 0.27, 0.42, CANDY, CREAM); skirt(-0.08, 0.16, 0.38, 0.5, AQUA, LEMON); bow(b, Vector3(0, 0.1, 0.27), 0.55, LEMON)
	arms(CANDY, CREAM, LEMON, skin, 1.45); legs(NIGHT, NIGHT, CANDY, LEMON)
