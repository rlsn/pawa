extends Guise
## PETRA, THE INSPECTOR. Small, and she glows a little, which is within limits. She wears everything the regulations ask for, two sizes up, and a sign on her
## back for how close you may come. Only Kevin may come closer. He has clearance, and a hard hat.

const HAIR := Color("3fb58c"); const COAT := Color("f0bc22"); const SHADE := Color("bf8416"); const HAT := Color("f08a2a"); const RUBBER := Color("3a9a74"); const COAL := Color("32363f"); const PAPER := Color("f4ecd2"); const RED := Color("d84038")

func wear() -> void:
	size = 0.9; eye = Color("2c8c2c"); glow = Color("7dff4a"); skin = Color("f0e2bd"); high = 2.55; var calm := form == "home"; skull(); eyes({"tall": 0.12, "y": 0.2}); brows(HAIR.darkened(0.4), 0.15 if calm else -0.3, 0.3); hair(HAIR, {"low": 0.06, "side": 0.1, "fringe": [[0.0, 0.42]]}); var h: Mk = m.head
	for s in [-1.0, 1.0]: spike(h, Vector3(s * 0.2, 0.3, 0.08), Vector3(0.3, 0, -s * 1.0), 0.11, 0.38, HAIR)
	h.cyl(Vector3(0, 0.44, 0), 0.37, 0.35, 0.05, HAT.darkened(0.12), 10); h.cyl(Vector3(0, 0.54, 0), 0.3, 0.2, 0.18, HAT, 10); h.box(Vector3(0, 0.56, 0), Vector3(0.09, 0.2, 0.5), HAT.lightened(0.15), 0.7); h.box(Vector3(0, 0.54, -0.28), Vector3(0.16, 0.13, 0.07), COAL); h.box(Vector3(0, 0.54, -0.32), Vector3(0.11, 0.09, 0.02), G())
	torso(COAT, COAL, 0.92, 0.62); tails(COAT, 0.3, 0.72); var b: Mk = m.body; b.box(Vector3(0, 0.3, -0.19), Vector3(0.06, 0.6, 0.03), SHADE); b.box(Vector3(0, 0.63, 0), Vector3(0.52, 0.16, 0.44), COAT.darkened(0.06)); b.box(Vector3(0, 0.2, 0), Vector3(0.64, 0.06, 0.39), G()); b.box(Vector3(0, -0.16, 0), Vector3(0.735, 0.05, 0.49), G())
	b.box(Vector3(-0.17, 0.42, -0.19), Vector3(0.13, 0.11, 0.05), COAL); b.box(Vector3(-0.17, 0.43, -0.22), Vector3(0.09, 0.05, 0.01), G()); b.box(Vector3(0, 0.36, 0.21), Vector3(0.42, 0.26, 0.03), RED); b.box(Vector3(0, 0.36, 0.22), Vector3(0.36, 0.2, 0.03), PAPER); word(b, "8 M" if calm else "10 M", Vector3(0, 0.36, 0.238), 0.022, COAL, Vector3.ZERO)
	arms(COAT, COAT.darkened(0.06), G(), RUBBER, 1.3, 1.25); legs(COAL, RUBBER, RUBBER.darkened(0.15), COAL)
	var k := Mk.new(); k.box(Vector3(0, 0.05, 0), Vector3(0.14, 0.09, 0.2), Color("8a4f2c")); k.box(Vector3(0, 0.12, -0.05), Vector3(0.1, 0.05, 0.1), COAT, 0.7); for s in [-1.0, 1.0]: k.box(Vector3(s * 0.035, 0.065, -0.105), Vector3(0.03, 0.03, 0.01), INK)
	float_("kevin", k, Vector3(-0.37, 0.62, 0), "body", {"bob": 0.008, "hz": 3.1, "turn": Vector3(0, 0.25, 0)})
