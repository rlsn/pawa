extends Guise
## BIANCA, SIXTEEN DEGREES. The blanket of the lodge, worn like a coronation robe. A crown that would melt at seventeen, a braid as heavy as the evening, and a
## hot water bottle that is not hers.

const HAIR := Color("a6d0ea"); const TIP := Color("5a92dc"); const ROYAL := Color("2a478c"); const KNIT := Color("4f80bf"); const FLUFF := Color("f4ece2"); const ICE := Color("c8f0ff"); const CORAL := Color("e0485a"); const NAVY := Color("202c56")

func wear() -> void:
	eye = Color("2f66c4"); glow = Color("7ac8ff"); skin = Color("fbe3dc"); open = 0.7; high = 2.6; skull(); eyes({"tall": 0.1}); brows(TIP.darkened(0.2), -0.08, 0.3); hair(HAIR, {"low": 0.0, "side": 0.1, "fringe": [[0.09, 0.26]]}); var h: Mk = m.head
	h.box(Vector3(0, 0.47, 0.03), Vector3(0.42, 0.05, 0.42), ICE); for q in [[0.0, -0.17, 0.26], [-0.17, -0.1, 0.19], [0.17, -0.1, 0.19], [-0.17, 0.16, 0.16], [0.17, 0.16, 0.16]]: spike(h, Vector3(q[0], 0.48, q[1]), Vector3.ZERO, 0.055, q[2], ICE)
	var t := Mk.new(); for i in 4: t.ball(Vector3(0, -0.08 - i * 0.15, 0), Vector3(0.1, 0.1, 0.09), HAIR.lerp(TIP, i / 3.0), 6, 4)
	t.box(Vector3(0, -0.62, 0), Vector3(0.09, 0.05, 0.09), CORAL); hang("braid", t, Vector3(-0.25, 0.06, -0.13), "head", {"front": true, "free": 0.03, "soft": 0.7})
	torso(KNIT, NAVY); var b: Mk = m.body; b.box(Vector3(0, 0.28, 0), Vector3(0.57, 0.1, 0.35), FLUFF, 0.97); b.box(Vector3(0, 0.09, 0), Vector3(0.57, 0.05, 0.35), CORAL); b.box(Vector3(0, 0.62, 0.03), Vector3(0.66, 0.17, 0.52), FLUFF); tails(KNIT, 0.2, 0.6)
	var c := Mk.new(); c.box(Vector3(0, -0.56, 0), Vector3(0.84, 1.12, 0.06), ROYAL, 0.72); c.box(Vector3(0, -1.12, 0), Vector3(0.9, 0.1, 0.1), FLUFF); for a in 3: c.at(Vector3(0, -0.52, 0.035), Vector3(0, 0, a * PI / 3.0)); c.box(Vector3.ZERO, Vector3(0.34, 0.04, 0.02), ICE)
	hang("robe", c, Vector3(0, 0.6, 0.26), "body", {"lift": 0.6, "free": 0.02, "soft": 0.7})
	b.box(Vector3(0.22, 0.0, -0.25), Vector3(0.17, 0.22, 0.07), CORAL); b.box(Vector3(0.22, 0.14, -0.25), Vector3(0.06, 0.06, 0.05), FLUFF)
	arms(KNIT, KNIT.darkened(0.08), FLUFF, skin, 1.15, 1.1); legs(NAVY, FLUFF, ROYAL, NAVY)
