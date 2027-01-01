extends Guise
## ROXY, IT SUPPORT. Hair that stands up as if she had just touched something she should not have, a cable where others have a tail, and a note over her heart,
## because tomorrow she will not know any of it.

const HAIR := Color("f0389c"); const TIP := Color("ff7cc4"); const ROOT := Color("2c1a38"); const VEST := Color("3d2f5c"); const DENIM := Color("3c58a8"); const LILAC := Color("dccdf0"); const NOTE := Color("ffd32e"); const CYAN := Color("25b4d8"); const STEEL := Color("8c97b4")

func wear() -> void:
	eye = Color("0f8fb8"); glow = Color("6ae8ff"); skin = Color("ffdfd0"); high = 2.6; skull(); eyes({"tall": 0.13, "tilt": 0.06}); brows(ROOT, -0.18); hair(ROOT, {"low": 0.12, "fringe": [[0.0, 0.42]], "high": 0.1}); var h: Mk = m.head
	for q in [[-0.15, 0.42, -0.08, -0.15, 0.45], [0.15, 0.42, -0.08, -0.15, -0.45], [0.0, 0.44, -0.04, -0.2, 0.0], [-0.17, 0.4, 0.12, 0.5, 0.7], [0.17, 0.4, 0.12, 0.5, -0.7], [0.0, 0.4, 0.17, 0.8, 0.0], [-0.17, 0.25, 0.14, 0.9, 0.9], [0.17, 0.25, 0.14, 0.9, -0.9], [0.0, 0.22, 0.2, 1.4, 0.0]]: spike(h, Vector3(q[0], q[1], q[2]), Vector3(q[3], 0, q[4]), 0.13, 0.34, HAIR if int(q[1] * 100) % 4 else TIP)
	h.box(Vector3(-0.13, 0.36, -0.24), Vector3(0.11, 0.1, 0.03), CYAN)
	torso(VEST, DENIM); var b: Mk = m.body; b.box(Vector3(0, 0.34, -0.17), Vector3(0.18, 0.54, 0.03), LILAC); b.box(Vector3(0, 0.42, -0.187), Vector3(0.18, 0.07, 0.02), HAIR); b.box(Vector3(0, 0.26, -0.187), Vector3(0.18, 0.07, 0.02), HAIR); b.box(Vector3(-0.17, 0.44, -0.185), Vector3(0.11, 0.11, 0.02), NOTE); b.box(Vector3(0, 0.06, 0), Vector3(0.57, 0.07, 0.39), ROOT); b.box(Vector3(0.33, -0.02, 0), Vector3(0.12, 0.22, 0.26), NOTE)
	b.box(Vector3(0, 0.34, 0.18), Vector3(0.28, 0.22, 0.02), NOTE); word(b, "IT", Vector3(0, 0.34, 0.195), 0.03, ROOT, Vector3.ZERO)
	arms(LILAC, LILAC, STEEL, skin); for s in ["l", "r"]: m["arm" + s].box(Vector3(0, -0.16, 0), Vector3(0.18, 0.09, 0.19), HAIR, 1.05); m["fore" + s].box(Vector3(0, -0.1, 0), Vector3(0.16, 0.09, 0.17), HAIR)
	legs(DENIM, DENIM.darkened(0.1), HAIR, LILAC); m.legl.box(Vector3(0, -0.3, -0.11), Vector3(0.13, 0.12, 0.02), CYAN)
	var t := Mk.new(); rod(t, Vector3.ZERO, Vector3(0, -0.3, 0.2), 0.025, ROOT); rod(t, Vector3(0, -0.3, 0.2), Vector3(0, -0.34, 0.45), 0.025, ROOT); t.box(Vector3(0, -0.34, 0.5), Vector3(0.13, 0.12, 0.12), HAIR); for s in [-1.0, 1.0]: t.box(Vector3(s * 0.035, -0.34, 0.6), Vector3(0.025, 0.05, 0.1), STEEL)
	hang("cable", t, Vector3(0, 0.02, 0.18), "body", {"free": 0.14, "lift": 0.7})
