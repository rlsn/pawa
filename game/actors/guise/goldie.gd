extends Guise
## GOLDIE, THE FOUNDER. Hair like a fire that has been told it is growth, shoulders for a company of four hundred, and a tie that only goes up.
## "early": the dragon is still an egg, and the egg comes along on her back.

const HAIR := Color("f0b429"); const TIP := Color("f07a1e"); const CREAM := Color("f2e4c6"); const SAND := Color("d09a34"); const PLUM := Color("4a2440"); const UP := Color("1fa868"); const SHELL := Color("8c3a66")

func wear() -> void:
	eye = Color("b86c10"); glow = Color("ffe06a"); skin = Color("ffdcbc"); high = 2.8; skull(); eyes({"tall": 0.12, "tilt": 0.1}); brows(TIP.darkened(0.25), -0.2); hair(HAIR, {"low": -0.3, "side": 0.02, "deep": 0.14, "fringe": [[0.1, 0.24]]}); var h: Mk = m.head
	for q in [[-0.16, 0.0, 0.28, 0.34], [0.0, -0.08, 0.02, 0.42], [0.16, 0.0, -0.28, 0.34], [-0.1, 0.16, 0.3, 0.34], [0.1, 0.16, -0.3, 0.34]]: spike(h, Vector3(q[0], 0.42, q[1]), Vector3(0.45, 0, q[2]), 0.12, q[3], HAIR if q[3] > 0.4 else TIP)
	h.box(Vector3(0, -0.26, 0.205), Vector3(0.38, 0.12, 0.13), TIP)
	for s in [-1.0, 1.0]: h.box(Vector3(s * 0.11, 0.42, -0.235), Vector3(0.16, 0.1, 0.05), Color("7a3a1a")); h.box(Vector3(s * 0.11, 0.42, -0.262), Vector3(0.11, 0.06, 0.01), GOLD)
	torso(CREAM, PLUM); var b: Mk = m.body; tails(CREAM.darkened(0.06), 0.24, 0.62); b.box(Vector3(0, 0.38, -0.17), Vector3(0.15, 0.42, 0.03), Color("fffaf0")); b.box(Vector3(0, 0.34, -0.19), Vector3(0.07, 0.3, 0.02), UP); b.box(Vector3(0, 0.52, -0.19), Vector3(0.17, 0.09, 0.02), UP, 0.1); b.box(Vector3(0, 0.07, 0), Vector3(0.58, 0.07, 0.4), SAND)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.37, 0.59, 0), Vector3(0.3, 0.13, 0.4), SAND, 0.8)
	for i in 3: b.box(Vector3(-0.17, 0.5 - i * 0.1, -0.18), Vector3(0.12, 0.07, 0.03), [Color("fffaf0"), UP, TIP][i])
	arms(CREAM, CREAM.darkened(0.08), SAND, skin, 1.15, 1.1); legs(PLUM, PLUM.darkened(0.12), TIP, GOLD)
	if form != "early": return
	var e := Mk.new(); e.ball(Vector3(0, 0.02, 0), Vector3(0.21, 0.27, 0.2), SHELL, 8, 6); e.box(Vector3(0, -0.2, 0), Vector3(0.36, 0.14, 0.34), Color("8a5a34")); for q in [[-0.1, 0.1], [0.08, 0.16], [0.02, -0.04]]: e.box(Vector3(q[0], q[1], 0.17), Vector3(0.07, 0.07, 0.07), GOLD)
	beat("egg", e, Vector3(0, 0.34, 0.42), "body", {"by": 0.05, "hz": 5.0})
