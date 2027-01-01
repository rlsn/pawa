extends Guise
## ADA, THE NIGHT SHIFT. Forty years without a hairdresser, and all of it still tied up with the first pencil. On her back the only colleague she has: an old
## screen, as tired as she is.

const HAIR := Color("5a3d60"); const MUSTARD := Color("d09a30"); const CREAM := Color("e9d8b0"); const PLUM := Color("7a4a72"); const GREEN := Color("3a6a58"); const BLUE := Color("3f97c6"); const CASE := Color("c4b08a"); const NIGHT := Color("2a1a18")

func wear() -> void:
	eye = Color("a04e10"); glow = Color("ffa04a"); skin = Color("f7dcc8"); open = 0.7; high = 2.6; skull(); eyes({"tall": 0.1}); brows(HAIR, 0.15, 0.32); glasses(GOLD); hair(HAIR, {"low": -0.5, "side": -0.34, "deep": 0.17, "fringe": [[-0.1, 0.2], [0.13, 0.15]]}); var h: Mk = m.head
	h.ball(Vector3(0, 0.55, 0.06), Vector3(0.17, 0.14, 0.17), HAIR.lightened(0.08), 7, 5); h.at(Vector3(0, 0.56, 0.06), Vector3(0, 0.4, 1.2)); h.box(Vector3.ZERO, Vector3(0.035, 0.56, 0.035), GOLD); h.box(Vector3(0, 0.29, 0), Vector3(0.04, 0.05, 0.04), Color("e8788c")); h.at()
	torso(CREAM, GREEN); var b: Mk = m.body; for i in 2: b.box(Vector3(0, 0.22 + i * 0.16, 0), Vector3(0.565, 0.05, 0.345), PLUM, 0.97)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.21, 0.26, 0), Vector3(0.19, 0.66, 0.42), MUSTARD); b.box(Vector3(s * 0.21, 0.07, -0.215), Vector3(0.14, 0.13, 0.02), MUSTARD.darkened(0.15))
	skirt(0.06, 0.34, 0.27, 0.4, GREEN); arms(MUSTARD, MUSTARD.darkened(0.06), MUSTARD.darkened(0.2), skin, 1.2, 1.15); leg("l", PLUM, CREAM, BLUE, BLUE.darkened(0.25)); leg("r", PLUM, PLUM, BLUE, BLUE.darkened(0.25))
	var k := Mk.new(); k.box(Vector3(0, 0, 0), Vector3(0.48, 0.38, 0.24), CASE); k.box(Vector3(0, 0.03, 0.125), Vector3(0.38, 0.26, 0.02), NIGHT); for s in [-1.0, 1.0]: k.box(Vector3(s * 0.08, 0.03, 0.137), Vector3(0.1, 0.035, 0.01), G()); k.at(Vector3(s * 0.1, 0.3, 0), Vector3(0, 0, -s * 0.45)); k.box(Vector3.ZERO, Vector3(0.015, 0.26, 0.015), NIGHT); k.at()
	add("temp", k, Vector3(0, 0.24, 0.46), "body")
