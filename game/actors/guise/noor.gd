extends Guise
## NOOR, who wished for silence. A dressing gown the colour of three in the morning, ear muffs for somebody who hears nothing anyway, and the moon, because it
## has never said a word. She is MIRA turned inside out, and under the dark the lining is her sister's pink.

const HAIR := Color("8fa5e6"); const NIGHT := Color("2f3776"); const DUSK := Color("4c55a6"); const MILK := Color("e6e6fa"); const FLUFF := Color("c9cbe8"); const BUTTER := Color("ffd873"); const CANDY := Color("f0609e")

func wear() -> void:
	eye = Color("4455b8"); glow = Color("b4d0ff"); skin = Color("ffe0cc"); open = 0.6; high = 2.8; skull(); eyes({"only": "l"}); hair(HAIR, {"low": -0.34, "side": -0.24, "deep": 0.15, "fringe": [[-0.06, 0.3]]}); var h: Mk = m.head
	h.box(Vector3(0.12, 0.2, -0.215), Vector3(0.18, 0.44, 0.05), HAIR.darkened(0.06)); h.box(Vector3(-0.02, 0.46, -0.2), Vector3(0.4, 0.1, 0.07), NIGHT)      # one eye is enough, and the mask is for later
	for s in [-1.0, 1.0]: h.ball(Vector3(s * 0.27, 0.23, 0.03), Vector3(0.09, 0.14, 0.14), MILK, 7, 4)
	h.box(Vector3(0, 0.48, 0.03), Vector3(0.52, 0.05, 0.08), DUSK)
	var o := Mk.new(); moon(o, Vector3.ZERO, 0.3, BUTTER, Vector3(0, 0, 0.9), 0.05); float_("moon", o, Vector3(0, 0.6, 0.3), "head", {"bob": 0.03, "hz": 1.2})
	torso(NIGHT, NIGHT, 0.94); var b: Mk = m.body; b.box(Vector3(0, 0.36, -0.165), Vector3(0.14, 0.5, 0.03), MILK); b.box(Vector3(0, 0.62, 0.02), Vector3(0.5, 0.12, 0.44), FLUFF); b.box(Vector3(0, 0.1, 0), Vector3(0.58, 0.08, 0.4), DUSK)
	skirt(0.1, 0.5, 0.28, 0.44, NIGHT, CANDY); bow(b, Vector3(0, 0.1, -0.24), 0.28, BUTTER)
	arms(NIGHT, NIGHT.lightened(0.04), CANDY, skin, 1.15, 1.5); legs(MILK, MILK, MILK, FLUFF)
	for s in ["l", "r"]: for x in [-1.0, 1.0]: m["shin" + s].box(Vector3(x * 0.05, -0.28, -0.16), Vector3(0.05, 0.14, 0.03), MILK)
