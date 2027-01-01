extends Guise
## ODETTE, THE HEADHUNTER. A magpie in a perfect suit: she collects people who shine. A hat as wide as a doorway, a coat with two tails like a bird's, and a
## crow folded out of somebody's CV.

const HAIR := Color("2a2246"); const VIO := Color("7c5ae0"); const COAT := Color("483a68"); const NIGHT := Color("211b34"); const PAPER := Color("efe7fa"); const SILVER := Color("b9bfdc")

func wear() -> void:
	eye = Color("6a3ad8"); glow = Color("a884ff"); skin = Color("fbe0d8"); open = 0.8; high = 2.5; skull(); eyes({"tilt": 0.16}); brows(HAIR, -0.12); hair(HAIR, {"low": -0.4, "side": -0.14, "fringe": [[-0.1, 0.22], [0.14, 0.14]]}); var h: Mk = m.head
	h.at(Vector3(0, 0.44, 0), Vector3(0.05, 0, -0.1)); h.cyl(Vector3.ZERO, 0.52, 0.5, 0.035, NIGHT, 12); h.cyl(Vector3(0, 0.1, 0), 0.25, 0.22, 0.2, NIGHT, 10); h.cyl(Vector3(0, 0.05, 0), 0.258, 0.25, 0.07, VIO, 10); h.box(Vector3(0.05, 0.09, -0.245), Vector3(0.13, 0.08, 0.02), PAPER)
	lock(h, [Vector3(0.2, 0.06, 0.1), Vector3(0.3, 0.3, 0.2), Vector3(0.42, 0.46, 0.34)], [0.05, 0.13, 0.0], 0.03, VIO, Vector3(-0.4, 0, 1)); h.at()
	torso(COAT, NIGHT, 0.9); var b: Mk = m.body; b.box(Vector3(0, 0.45, -0.17), Vector3(0.15, 0.32, 0.04), PAPER, 1.2); b.box(Vector3(0, 0.56, -0.2), Vector3(0.08, 0.08, 0.02), VIO); for s in [-1.0, 1.0]: b.at(Vector3(s * 0.13, 0.42, -0.175), Vector3(0, 0, s * 0.22)); b.box(Vector3.ZERO, Vector3(0.07, 0.38, 0.03), VIO)
	b.at(); buttons(SILVER, 2, 0.06, 0.2, 0.1)
	for s in [-1.0, 1.0]: var t := Mk.new(); t.box(Vector3(0, -0.28, 0), Vector3(0.2, 0.56, 0.05), COAT, 1.25); t.box(Vector3(0, -0.58, 0), Vector3(0.2, 0.06, 0.055), VIO); hang("tail" + ("l" if s < 0 else "r"), t, Vector3(s * 0.14, 0.06, 0.2), "body", {"lift": 1.0, "free": 0.05})
	arms(COAT, COAT.darkened(0.1), PAPER, NIGHT); legs(NIGHT, NIGHT.lightened(0.05), COAT, VIO)
	var c := Mk.new(); c.box(Vector3(0, 0.06, 0), Vector3(0.1, 0.1, 0.18), NIGHT); c.box(Vector3(0, 0.14, -0.1), Vector3(0.09, 0.09, 0.09), NIGHT); c.box(Vector3(0, 0.13, -0.17), Vector3(0.03, 0.03, 0.07), SILVER); c.box(Vector3(0, 0.07, 0.14), Vector3(0.07, 0.03, 0.14), PAPER); for s in [-1.0, 1.0]: c.box(Vector3(s * 0.04, 0.155, -0.13), Vector3(0.02, 0.025, 0.04), G()); c.box(Vector3(s * 0.06, 0.07, 0.02), Vector3(0.02, 0.08, 0.16), PAPER)
	float_("crow", c, Vector3(0.37, 0.6, 0), "body", {"bob": 0.006, "hz": 2.3, "turn": Vector3(0, -0.5, 0)})
