extends Guise
## ASH, THE LAST LUMBERJACK. A big man who is careful where he puts his feet. The wood has started to grow on him and he has not the heart to brush it off.
## On his back: Doug, who has a pot, a scarf, a face that Ash painted on him, and exactly three leaves.

const HAIR := Color("5a3322"); const SUEDE := Color("c07a3c"); const FLEECE := Color("f0dcb8"); const RED := Color("c03c30"); const WINE := Color("7a2428"); const DENIM := Color("3a4c68"); const BOOT := Color("4a2c20"); const SKY := Color("3f9ccf"); const MOSS := Color("6a9a3c"); const LEAF := Color("6fb53a")

func wear() -> void:
	size = 1.1; eye = Color("7a3e18"); glow = Color("ffb35a"); skin = Color("efba92"); high = 2.4 if form == "home" else 3.0; skull(); eyes({"tall": 0.09, "tilt": -0.08}); brows(HAIR.darkened(0.2), 0.28); hair(HAIR, {"low": 0.0, "side": 0.16, "high": 0.16, "fringe": [[-0.11, 0.2], [0.13, 0.16]]}); var h: Mk = m.head
	spike(h, Vector3(0.06, 0.48, -0.06), Vector3(-0.5, 0, -0.4), 0.1, 0.22, HAIR); h.at(Vector3(-0.1, 0.57, 0.04), Vector3(0, 0, 0.5)); h.box(Vector3.ZERO, Vector3(0.16, 0.02, 0.09), LEAF); h.at()
	torso(RED, DENIM, 0.95, 0.6); var b: Mk = m.body; for i in 2: b.box(Vector3(0, 0.18 + i * 0.22, 0), Vector3(0.605, 0.06, 0.355), WINE, 0.99)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.22, 0.3, 0), Vector3(0.2, 0.6, 0.4), SUEDE); b.box(Vector3(s * 0.125, 0.3, -0.2), Vector3(0.05, 0.6, 0.04), FLEECE)
	b.box(Vector3(0, 0.3, 0.18), Vector3(0.6, 0.6, 0.06), SUEDE); b.box(Vector3(0, 0.63, 0.04), Vector3(0.52, 0.1, 0.42), FLEECE); b.box(Vector3(0, 0.0, 0), Vector3(0.54, 0.07, 0.36), BOOT); b.box(Vector3(0, 0.0, -0.19), Vector3(0.1, 0.08, 0.02), GOLD)
	b.ball(Vector3(0.36, 0.64, 0.02), Vector3(0.19, 0.1, 0.2), MOSS, 7, 4); b.cyl(Vector3(0.4, 0.76, 0), 0.03, 0.03, 0.1, FLEECE, 5); b.cyl(Vector3(0.4, 0.83, 0), 0.1, 0.03, 0.07, RED, 7)
	arms(RED, WINE, FLEECE, skin, 1.3, 1.25); legs(DENIM, DENIM.darkened(0.08), BOOT, BOOT.darkened(0.3))
	if form == "home": _can()
	else: var k := Mk.new(); doug(k); add("doug", k, Vector3(0, 0.14, 0.38), "body"); b.box(Vector3(0, 0.1, 0.34), Vector3(0.4, 0.06, 0.34), SUEDE.darkened(0.2))

func _can() -> void:
	## Where he was, there is a watering can now.
	var c := Mk.new(); c.cyl(Vector3(0, -0.08, 0), 0.14, 0.13, 0.24, SKY, 8); rod(c, Vector3(0.1, -0.12, 0), Vector3(0.34, 0.1, 0), 0.03, SKY.darkened(0.15)); c.box(Vector3(-0.17, -0.06, 0), Vector3(0.05, 0.18, 0.04), SKY.darkened(0.15)); hang("can", c, Vector3(0, 0.34, 0.37), "body", {"free": 0.02})
static func leaf(k: Mk, way: Array, wide: float, c: Color, up: Vector3) -> void: lock(k, way, [0.03, wide, 0.0], 0.03, c, up)      # way: where it starts, over where, and its tip. up: where its face looks
static func doug(k: Mk, pot := true) -> void:
	## Doug, with the ground under his pot at the origin. pot: false when he has been planted. Three leaves. Ash has counted.
	if pot:
		var clay := Color("c4602e"); k.at(); k.cyl(Vector3(0, 0.15, 0), 0.125, 0.18, 0.3, clay, 8); k.cyl(Vector3(0, 0.3, 0), 0.2, 0.2, 0.06, clay.lightened(0.12), 8); k.cyl(Vector3(0, 0.23, 0), 0.185, 0.19, 0.07, SKY, 8)
		for s in [-1.0, 1.0]: for z in [-1.0, 1.0]: k.box(Vector3(s * 0.05, 0.14, z * 0.155), Vector3(0.03, 0.05, 0.03), INK)
	rod(k, Vector3(0, 0.3 if pot else 0.0, 0), Vector3(0.02, 0.75, 0.02), 0.035, Color("7a5a42")); rod(k, Vector3(0.02, 0.75, 0.02), Vector3(-0.04, 1.25, 0), 0.028, Color("8a684c"))
	leaf(k, [Vector3(-0.05, 1.22, 0), Vector3(-0.26, 1.42, 0), Vector3(-0.5, 1.3, 0)], 0.24, LEAF, Vector3(-0.2, 0.9, -0.5)); leaf(k, [Vector3(-0.03, 1.22, 0), Vector3(0.2, 1.44, 0), Vector3(0.44, 1.34, 0)], 0.24, LEAF.darkened(0.08), Vector3(0.2, 0.9, -0.5)); leaf(k, [Vector3(-0.04, 1.24, 0), Vector3(-0.06, 1.45, 0.02), Vector3(0.02, 1.66, 0)], 0.22, LEAF.lightened(0.08), Vector3(0, 0.1, -1))
