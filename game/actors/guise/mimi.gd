extends Guise
## MIMI, SOMEBODY YOU KNOW. She was the light on a hook, and the bell of a jellyfish is the only thing about her that is hers: the bell, the lamp over it and the
## tune. The rest she has put on from memory: Margot's sleeve, Roxy's other sleeve, Petra's boot. The sticker is for her name. She is still thinking.

const BELL := Color("d060e0"); const DEEP := Color("57329a"); const NIGHT := Color("3b2474"); const SEA := Color("45b4cf"); const ROSE := Color("ef86cf"); const LAV := Color("8d68dc"); const GREEN := Color("34805a"); const RUBBER := Color("3a9a74"); const WOOD := Color("7a4a30")

func wear() -> void:
	eye = Color("a428b4"); glow = Color("ff8af0"); skin = Color("fbdcd8"); high = 2.85; skull(); eyes({"tall": 0.13}); hair(LAV, {"low": 0.1, "fringe": [[0.0, 0.42]]}); var h: Mk = m.head
	h.ball(Vector3(0, 0.42, 0.02), Vector3(0.36, 0.25, 0.36), BELL, 10, 6); h.cyl(Vector3(0, 0.4, 0.02), 0.38, 0.38, 0.05, ROSE, 10)
	for i in 5: var a := [-1.25, -0.6, 0.0, 0.6, 1.25][i] as float; var t := Mk.new(); t.box(Vector3(0, -0.2, 0), Vector3(0.1, 0.4, 0.05), [ROSE, SEA, BELL, SEA, ROSE][i]); t.box(Vector3(0, -0.47, 0), Vector3(0.06, 0.16, 0.04), [ROSE, SEA, BELL, SEA, ROSE][i], 1.5); hang("arm%d" % i, t, Vector3(sin(a) * 0.3, 0.4, 0.03 + cos(a) * 0.27), "head", {"free": 0.12, "lift": 0.7, "turn": Vector3(0, a, 0)})
	var k := Mk.new(); rod(k, Vector3.ZERO, Vector3(0, 0.22, -0.06), 0.022, DEEP); rod(k, Vector3(0, 0.22, -0.06), Vector3(0, 0.3, -0.28), 0.02, DEEP); beat("stalk", k, Vector3(0, 0.64, 0), "head", {"axis": Vector3(1, 0, 0), "by": 0.06, "hz": 1.6})
	# whoever she is, this is always her (the one the others get in the fight is in cast/mimi.gd)
	var o := Mk.new(); o.cyl(Vector3(0, -0.02, 0), 0.05, 0.02, 0.05, DEEP, 6); o.ball(Vector3(0, -0.105, 0), Vector3.ONE * 0.09, G(), 7, 5); hang("lamp", o, Vector3(0, 0.3, -0.28), "stalk", {"lift": 0.5, "free": 0.12, "soft": 1.4})
	torso(DEEP, NIGHT); var b: Mk = m.body; b.box(Vector3(0, 0.38, -0.18), Vector3(0.26, 0.2, 0.02), Color.WHITE); b.box(Vector3(0, 0.45, -0.19), Vector3(0.26, 0.06, 0.02), Color("e8323c")); word(b, "?", Vector3(0, 0.355, -0.195), 0.018, INK); skirt(0.1, 0.3, 0.27, 0.46, LAV, SEA)
	arm("l", GREEN, GREEN.darkened(0.1), GOLD, skin, 1.2, 1.1); arm("r", Color("dccdf0"), Color("dccdf0"), Color("8c97b4"), skin); m.armr.box(Vector3(0, -0.16, 0), Vector3(0.18, 0.09, 0.19), Color("f0389c"), 1.05); m.forer.box(Vector3(0, -0.1, 0), Vector3(0.16, 0.09, 0.17), Color("f0389c"))
	leg("l", NIGHT, RUBBER, RUBBER.darkened(0.15), INK); leg("r", NIGHT, WOOD.lightened(0.15), WOOD, INK)
