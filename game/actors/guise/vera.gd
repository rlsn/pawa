extends Guise
## VERA, THE FINE PRINT. A contract, and a well-dressed one: wings of written pages, a seal, and instead of a halo a little star that says there is more about
## her further down.

const HAIR := Color("e0c272"); const SUIT := Color("3c4273"); const DEEP := Color("2b2f56"); const PAGE := Color("f2e4c4"); const WAX := Color("d8353f"); const TEXT := Color("7a7294")

func wear() -> void:
	eye = Color("2f52c4"); glow = Color("6a9cff"); skin = Color("ffe4d2"); open = 0.85; high = 2.85; skull(); eyes(); brows(HAIR.darkened(0.35), 0.05); hair(HAIR, {"low": 0.14, "side": 0.06, "fringe": [[0.05, 0.32]]}); var h: Mk = m.head; h.ball(Vector3(0, 0.26, 0.3), Vector3(0.14, 0.14, 0.11), HAIR.darkened(0.1), 7, 5); h.box(Vector3(0, 0.26, 0.38), Vector3(0.44, 0.03, 0.03), DEEP)
	var a := Mk.new(); for i in 3: a.at(Vector3.ZERO, Vector3(0, 0, i * PI / 3.0)); a.box(Vector3.ZERO, Vector3(0.05, 0.28, 0.04), G())
	float_("more", a, Vector3(0, 0.72, 0.02), "head", {"bob": 0.03, "hz": 1.8})
	torso(SUIT, DEEP, 0.9); var b: Mk = m.body; b.box(Vector3(0, 0.44, -0.165), Vector3(0.16, 0.34, 0.03), PAGE); b.box(Vector3(0, 0.44, -0.185), Vector3(0.06, 0.3, 0.02), DEEP); b.at(Vector3(-0.18, 0.42, -0.19), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.07, 0.07, 0.04, WAX, 8); b.at(); b.box(Vector3(-0.18, 0.31, -0.18), Vector3(0.06, 0.13, 0.02), WAX)
	skirt(0.1, 0.32, 0.27, 0.42, PAGE); for i in 3: b.box(Vector3(0, 0.0 - i * 0.07, -0.33 - i * 0.035), Vector3(0.22, 0.02, 0.02), TEXT)
	arms(SUIT, SUIT.darkened(0.08), PAGE, skin); legs(DEEP, DEEP, SUIT, WAX)
	for s in [-1.0, 1.0]:      # two pages to a side. The fight moves them by their names
		var n := "l" if s < 0 else "r"; var w := Mk.new(); var x := Mk.new(); w.at(Vector3(s * 0.24, 0.16, 0), Vector3(0, 0, -s * 0.5)); w.box(Vector3.ZERO, Vector3(0.52, 0.5, 0.025), PAGE); for i in 3: w.box(Vector3(0, 0.13 - i * 0.12, 0), Vector3(0.38, 0.025, 0.035), TEXT)
		x.at(Vector3(s * 0.26, 0.06, 0), Vector3(0, 0, -s * 0.2)); x.box(Vector3.ZERO, Vector3(0.56, 0.4, 0.025), PAGE.darkened(0.06)); for i in 2: x.box(Vector3(0, 0.08 - i * 0.12, 0), Vector3(0.4, 0.025, 0.035), TEXT)
		x.box(Vector3(s * 0.26, 0, 0), Vector3(0.05, 0.4, 0.03), SUIT); beat("paper" + n, w, Vector3(s * 0.1, 0.28, 0.24), "body", {"by": 0.06, "hz": 1.7, "run": 1.2, "turn": Vector3(0, -s * 0.42, s * 0.02)}); beat("quill" + n, x, Vector3(s * 0.44, 0.3, 0.01), "paper" + n, {"by": 0.08, "hz": 1.7, "run": 1.2, "ph": -0.9, "turn": Vector3(0, -s * 0.1, 0)})
