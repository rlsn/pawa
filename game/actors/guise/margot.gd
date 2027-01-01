extends Guise
## MARGOT, THE CHAIRWOMAN. A garden fence for a crown, roof tiles for epaulettes, and the porch light that stays on, which she takes along.

const HAIR := Color("b4502c"); const GREEN := Color("34805a"); const DEEP := Color("1f4f3b"); const CREAM := Color("f4e8cf"); const TILE := Color("d4502f"); const WOOD := Color("7a4a30")

func wear() -> void:
	eye = Color("24805a"); glow = Color("5fd49a"); skin = Color("ffe0ca"); high = 2.5; skull(); eyes({"tilt": 0.12}); brows(HAIR.darkened(0.3), -0.22); hair(HAIR, {"low": -0.16, "side": -0.02, "fringe": [[-0.08, 0.27]]})
	var h: Mk = m.head; h.box(Vector3(0, 0.49, 0.03), Vector3(0.5, 0.04, 0.5), CREAM)
	for q in [[-0.2, -0.22], [0.0, -0.22], [0.2, -0.22], [-0.2, 0.28], [0.0, 0.28], [0.2, 0.28], [-0.24, 0.03], [0.24, 0.03]]: var s := Vector3(0.1, 0.17, 0.03) if absf(q[0]) < 0.23 else Vector3(0.03, 0.17, 0.1); h.box(Vector3(q[0], 0.53, q[1]), s, CREAM); h.box(Vector3(q[0], 0.645, q[1]), Vector3(s.x, 0.06, s.z), CREAM, 0.1)
	torso(GREEN, DEEP, 0.9); tails(DEEP); var b: Mk = m.body; b.box(Vector3(0, 0.44, -0.165), Vector3(0.16, 0.32, 0.03), CREAM); b.box(Vector3(0, 0.07, 0), Vector3(0.58, 0.07, 0.4), WOOD); buttons(GOLD, 3, 0.13)
	for s in [-1.0, 1.0]: b.at(Vector3(s * 0.34, 0.63, 0), Vector3(0, 0, -s * 0.35)); b.box(Vector3.ZERO, Vector3(0.34, 0.07, 0.42), TILE); b.box(Vector3(s * 0.05, 0.05, 0), Vector3(0.22, 0.05, 0.4), TILE.darkened(0.15))
	b.at(); arms(GREEN, GREEN.darkened(0.08), GOLD, CREAM, 1.15, 1.1); legs(CREAM, DEEP, WOOD, WOOD.darkened(0.3))
	var l := Mk.new(); l.box(Vector3(0, -0.04, 0), Vector3(0.02, 0.1, 0.02), WOOD); l.box(Vector3(0, -0.17, 0), Vector3(0.13, 0.16, 0.13), G()); l.box(Vector3(0, -0.1, 0), Vector3(0.18, 0.05, 0.18), WOOD, 0.5); l.box(Vector3(0, -0.26, 0), Vector3(0.17, 0.03, 0.17), WOOD); hang("porch", l, Vector3(-0.3, 0.06, -0.2), "body", {"front": true})
