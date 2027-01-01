extends Guise
## THEA, FOURTH FROM THE FRONT. Margot's little sister, and she has been in a small blue car for so long that she wears it: the aerial, the seat belt and the
## number plate. Around her neck is the key to a house with a light on.

const HAIR := Color("b4502c"); const TIP := Color("3f8fe8"); const SKY := Color("4a98ea"); const NAVY := Color("2c3a68"); const CREAM := Color("fff0d8"); const RED := Color("e8492f"); const CHROME := Color("aebccf")

func wear() -> void:
	eye = Color("2878d0"); glow = Color("5ac8ff"); skin = Color("ffe2cc"); high = 2.75; skull(); eyes({"tall": 0.12}); hair(HAIR, {"low": 0.18, "fringe": [[0.06, 0.3]]}); var h: Mk = m.head
	for s in [-1.0, 1.0]: h.box(Vector3(s * 0.26, 0.22, 0.02), Vector3(0.08, 0.2, 0.2), NAVY)
	h.box(Vector3(0, 0.49, 0.02), Vector3(0.54, 0.05, 0.1), NAVY); h.box(Vector3(-0.3, 0.55, 0.02), Vector3(0.02, 0.55, 0.02), CHROME); h.ball(Vector3(-0.3, 0.84, 0.02), Vector3.ONE * 0.04, RED, 6, 4)
	var t := Mk.new(); t.box(Vector3(0, 0, 0.03), Vector3(0.14, 0.12, 0.1), TIP); t.at(Vector3(0, 0.08, 0.16), Vector3(0.95, 0, 0)); t.box(Vector3.ZERO, Vector3(0.19, 0.3, 0.17), HAIR, 1.35); t.box(Vector3(0, 0.21, 0), Vector3(0.25, 0.14, 0.22), TIP, 0.6); beat("tuft", t, Vector3(0, 0.42, 0.22), "head", {"axis": Vector3(1, 0, 0), "by": 0.08, "hz": 3.0})
	torso(CREAM, NAVY); var b: Mk = m.body; for s in [-1.0, 1.0]: b.box(Vector3(s * 0.2, 0.3, 0), Vector3(0.18, 0.62, 0.38), SKY)
	b.box(Vector3(0, 0.3, 0.17), Vector3(0.56, 0.6, 0.06), SKY); b.box(Vector3(0, 0.24, 0.21), Vector3(0.36, 0.14, 0.03), CREAM); word(b, "THEA", Vector3(0, 0.24, 0.228), 0.018, NAVY, Vector3.ZERO)
	b.at(Vector3(0, 0.3, -0.2), Vector3(0, 0, 0.75)); b.box(Vector3.ZERO, Vector3(0.08, 0.66, 0.02), NAVY); b.at(); b.box(Vector3(0, 0.42, -0.215), Vector3(0.09, 0.09, 0.03), GOLD); b.box(Vector3(0, 0.33, -0.215), Vector3(0.03, 0.12, 0.03), GOLD)
	arms(SKY, SKY.darkened(0.1), CREAM, skin, 1.15, 1.1); legs(NAVY, NAVY.darkened(0.1), RED, CREAM)
