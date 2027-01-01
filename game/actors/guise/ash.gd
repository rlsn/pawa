extends Guise
## ASH, THE LAST LUMBERJACK. A big man who is careful where he puts his feet. The wood has started to grow on him and he has not the heart to brush it off. On his
## back, in a carrier he made himself: Doug, who has a pot, a scarf, a face that Ash painted on him, and exactly three leaves.

const HAIR := Color("4a261a"); const DARK := Color("2e1814"); const TIP := Color("8a4c2a"); const SUEDE := Color("c06a30"); const FLEECE := Color("f0dcb8"); const RED := Color("b8382c"); const WINE := Color("6e1f26"); const HONEY := Color("b8742a")
const DENIM := Color("35455e"); const HIDE := Color("5e3a26"); const BOOT := Color("4a2c20"); const SKY := Color("3f9ccf"); const MOSS := Color("5c8a34"); const LIGHT := Color("86b548"); const LEAF := Color("6fb53a"); const WOOD := Color("a67a48")

func wear() -> void:
	size = 1.1; glow = Color("c8742c"); skin = Color("efba92"); open = 0.9; high = 2.5 if form == "home" else 3.1; _face(); _hair(); _clothes(); _wood()
	if form == "home": _can(); return      # Doug has moved out
	var d := Mk.new(); doug(d); hang("doug", d, Vector3(0, 0.1, 0.375), "body", {"front": true, "lift": -0.12, "free": 0.02, "side": 0.3, "soft": 0.7})

func _face() -> void:
	## Somebody who would hold the door open for a snail.
	var h: Mk = m.head; h.at(); var l := [[0.012, 0.15, -0.18], [0.06, 0.188, -0.198], [0.17, 0.2, -0.2], [0.43, 0.19, -0.19]]      # a softer jaw than the others have
	for i in 4:
		var q: Array = l[i]; var x: float = q[1]; var z: float = q[2]
		if i == 0: four(h, Vector3(-x, q[0], z), Vector3(x, q[0], z), Vector3(x, q[0], 0.19), Vector3(-x, q[0], 0.19), skin, Vector3.DOWN)
		else:
			var w: Array = l[i - 1]; var u: float = w[1]; var v: float = w[2]; four(h, Vector3(-u, w[0], v), Vector3(u, w[0], v), Vector3(x, q[0], z), Vector3(-x, q[0], z), skin, Vector3.FORWARD); four(h, Vector3(-u, w[0], 0.19), Vector3(u, w[0], 0.19), Vector3(x, q[0], 0.19), Vector3(-x, q[0], 0.19), skin, Vector3.BACK)
			for s in [-1.0, 1.0]: four(h, Vector3(s * u, w[0], v), Vector3(s * u, w[0], 0.19), Vector3(s * x, q[0], 0.19), Vector3(s * x, q[0], z), skin, Vector3(s, 0, 0))
	var home := form == "home"; gaze({"tall": 0.165, "wide": 0.116, "tilt": -0.13, "y": 0.213, "lash": Color("2c1715"), "light": [Color("4a2010"), Color("7c3e18"), Color("b06a22"), Color("d8983c")]})
	for s in [-1.0, 1.0]: h.at(Vector3(s * 0.102, 0.34, -0.202), Vector3(0, 0, -s * (0.06 if home else 0.24))); h.box(Vector3(s * -0.004, 0, 0), Vector3(0.108, 0.025, 0.02), Color("5e4134"))
	h.at(); var k := Mk.new(); var lip := Color("8c3f38")
	if home: k.box(Vector3.ZERO, Vector3(0.062, 0.036, 0.01), lip, 1.45); k.box(Vector3(0, -0.01, -0.002), Vector3(0.036, 0.014, 0.01), Color("e8807a"), 1.2); k.box(Vector3(0, 0.014, -0.002), Vector3(0.078, 0.01, 0.01), WHITE)      # he has been practising
	else: for s in [-1.0, 1.0]: k.at(Vector3(s * 0.019, 0, 0), Vector3(0, 0, s * 0.36)); k.box(Vector3.ZERO, Vector3(0.042, 0.014, 0.012), lip)
	add("mouth", k, Vector3(0, 0.078, -0.2), "head")
	for s in [-1.0, 1.0]: h.box(Vector3(s * 0.135, 0.106, -0.2), Vector3(0.075, 0.032, 0.008), skin.lerp(Color("ff6a5c"), 0.5))
	h.box(Vector3(0, 0.124, -0.2), Vector3(0.026, 0.014, 0.012), skin.darkened(0.14))
	if not home: slab(h, PackedVector2Array([Vector2(0, 0.036), Vector2(0.018, 0.004), Vector2(0.014, -0.016), Vector2(0, -0.023), Vector2(-0.014, -0.016), Vector2(-0.018, 0.004)]), Vector3(0.163, 0.118, -0.207), Vector3.ZERO, 0.016, Color("58b4f0")); h.box(Vector3(0.157, 0.112, -0.216), Vector3(0.009, 0.014, 0.004), Color.WHITE)      # it is nothing. It is pollen

static func around(r: float) -> Vector3:
	## From the middle of his head outwards, a little square, as heads are here. 0 is behind, and it goes round to his right.
	var u := Vector3(sin(r), 0, cos(r)); return u / pow(maxf(absf(u.x), absf(u.z)), 0.75)
func _hair() -> void:
	var h: Mk = m.head; h.box(Vector3(0, 0.41, 0.04), Vector3(0.45, 0.1, 0.4), HAIR, 0.98); h.box(Vector3(0, 0.495, 0.015), Vector3(0.44, 0.08, 0.41), HAIR, 0.76); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.2, 0.42, -0.17), Vector3(0.06, 0.16, 0.13), HAIR, 0.9)
	nape(HAIR, 0.05, 0.07); sides(HAIR, 0.06, -0.15, 0.045)
	# slept in, every day, for eight years, and it has never once looked bad
	for i in 10: var r := -2.1 + i * 0.466; var u := around(r); var q := Vector3(0, 0, 0.02); var f: float = [0.0, 0.06, -0.02, 0.05, 0.01][i % 5]; lock(h, [q + u * 0.17 + Vector3.UP * 0.47, q + u * 0.25 + Vector3.UP * 0.37, q + u * 0.25 + Vector3.UP * (0.22 + f), q + u * 0.31 + Vector3.UP * (0.12 + f)], [0.12, 0.17, 0.14, 0.0], 0.07, HAIR if i % 2 else HAIR.lerp(DARK, 0.5), u, TIP)
	for i in 9: var r := -2.0 + i * 0.5; var u := around(r); var q := Vector3(0.03, 0, 0.0); var f: float = [0.04, -0.05, 0.06, -0.03, 0.0][i % 5]; var v := Vector3(u.z, 0, -u.x) * -0.06; lock(h, [q + u * 0.03 + Vector3.UP * 0.55, q + u * 0.13 + Vector3.UP * (0.625 + f * 0.6), q + u * 0.255 + v + Vector3.UP * (0.54 + f), q + u * 0.33 + v * 2.2 + Vector3.UP * (0.44 + f * 1.3)], [0.1, 0.19, 0.15, 0.0], 0.08, HAIR.lightened(0.07) if i % 2 else HAIR, u + Vector3.UP * 0.8, TIP)
	for i in 6: var x := (i - 2.5) * 0.08; var l: float = [0.05, -0.02, 0.03, -0.04, 0.02, 0.06][i]; lock(h, [Vector3(x * 0.9, 0.36, 0.2), Vector3(x, 0.22, 0.265), Vector3(x * 1.1, 0.09 + l, 0.25), Vector3(x * 1.35 + 0.01, 0.0 + l, 0.3)], [0.1, 0.125, 0.1, 0.0], 0.06, HAIR if i % 2 else HAIR.lerp(DARK, 0.5), Vector3(x, 0, 1), TIP)
	# parted on one side. It stands up first and then falls into his eyes, mostly when he is sorry, so always
	for q in [[[0.1, 0.55, -0.06], [0.15, 0.6, -0.16], [0.215, 0.5, -0.225], [0.225, 0.36, -0.232], [0.275, 0.29, -0.22], 0.14, 1], [[0.09, 0.55, -0.08], [0.11, 0.585, -0.19], [0.155, 0.48, -0.236], [0.15, 0.39, -0.236], [0.185, 0.335, -0.228], 0.1, 0],
		[[0.05, 0.55, -0.08], [0.02, 0.625, -0.17], [-0.1, 0.56, -0.24], [-0.2, 0.41, -0.25], [-0.245, 0.24, -0.212], 0.14, 1], [[0.05, 0.55, -0.08], [0.02, 0.59, -0.2], [-0.06, 0.5, -0.248], [-0.13, 0.4, -0.25], [-0.185, 0.29, -0.226], 0.13, 0], [[0.06, 0.55, -0.08], [0.04, 0.575, -0.205], [0.0, 0.48, -0.242], [-0.05, 0.4, -0.242], [-0.105, 0.325, -0.226], 0.115, 1], [[0.07, 0.54, -0.1], [0.065, 0.55, -0.21], [0.05, 0.46, -0.236], [0.02, 0.37, -0.238], [-0.015, 0.285, -0.226], 0.075, 0]]:
		lock(h, q.slice(0, 5).map(func(p): return Vector3(p[0], p[1], p[2])), [0.07, q[5], q[5] * 1.05, q[5] * 0.75, 0.0], 0.05, HAIR.lightened(0.08) if q[6] else HAIR, Vector3(0, 0.25, -1), TIP)
	for q in [[0.05, 0.03, 0.16, 0.1], [0.1, 0.1, 0.13, -0.08]]: lock(h, [Vector3(q[0], 0.57, q[1]), Vector3(q[0] + q[3] * 0.2, 0.57 + q[2] * 0.6, q[1]), Vector3(q[0] + q[3], 0.57 + q[2], q[1] + 0.03)], [0.09, 0.08, 0.0], 0.05, HAIR.lightened(0.07), Vector3(0, 0.3, -1), TIP)
	for s in [-1.0, 1.0]: lock(h, [Vector3(s * 0.2, 0.44, -0.12), Vector3(s * 0.24, 0.32, -0.15), Vector3(s * 0.222, 0.21, -0.175), Vector3(s * 0.235, 0.13, -0.195)], [0.09, 0.1, 0.065, 0.0], 0.05, HAIR, Vector3(s, 0, -0.4), TIP)
	# what stuck in it on the way
	leaf(h, [Vector3(-0.17, 0.53, -0.16), Vector3(-0.24, 0.6, -0.2), Vector3(-0.35, 0.57, -0.24)], 0.09, Color("e0902c"), Vector3(-0.2, 0.7, -0.7)); leaf(h, [Vector3(0.2, 0.44, -0.16), Vector3(0.28, 0.44, -0.2), Vector3(0.32, 0.36, -0.22)], 0.08, LEAF, Vector3(0.5, 0.4, -0.7)); leaf(h, [Vector3(-0.1, 0.42, 0.26), Vector3(-0.17, 0.46, 0.3), Vector3(-0.24, 0.4, 0.29)], 0.09, Color("c8442c"), Vector3(0, 0.3, 1))
	# the bird. It was there one morning
	var b := Mk.new(); b.ball(Vector3(0, 0.075, 0), Vector3(0.085, 0.08, 0.095), SKY, 7, 5); b.ball(Vector3(0, 0.062, -0.026), Vector3(0.07, 0.066, 0.078), Color("f0a050"), 7, 5); b.at(Vector3(0, 0.095, -0.1), Vector3(-PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.02, 0.0, 0.045, GOLD, 4); b.at()
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.042, 0.112, -0.076), Vector3(0.02, 0.024, 0.018), INK); lock(b, [Vector3(s * 0.075, 0.1, -0.02), Vector3(s * 0.1, 0.07, 0.04), Vector3(s * 0.08, 0.06, 0.12)], [0.05, 0.075, 0.0], 0.025, SKY.darkened(0.25), Vector3(s, 0.2, 0))
	lock(b, [Vector3(0, 0.09, 0.07), Vector3(0, 0.12, 0.15), Vector3(0, 0.15, 0.19)], [0.05, 0.055, 0.045], 0.02, SKY.darkened(0.25), Vector3(0, 1, 0)); lock(b, [Vector3(0, 0.14, -0.01), Vector3(0, 0.18, 0.01), Vector3(0, 0.19, 0.045)], [0.03, 0.03, 0.0], 0.03, SKY)
	beat("bird", b, Vector3(0.12, 0.6, -0.08), "head", {"axis": Vector3(0, 1, 0), "by": 0.35, "hz": 1.1, "turn": Vector3(0, 0.3, 0)})
	# one braid, over the shoulder, because somebody small once asked to do it
	var z := Mk.new(); for i in 4: z.at(Vector3(0, -0.03 - i * 0.055, 0), Vector3(0, 0, 0.3 if i % 2 else -0.3)); z.box(Vector3.ZERO, Vector3(0.06 - i * 0.005, 0.066, 0.05), HAIR.lightened(0.06) if i % 2 else HAIR.lerp(TIP, 0.45), 0.85)
	z.at(); z.box(Vector3(0, -0.245, 0), Vector3(0.05, 0.03, 0.05), SKY); lock(z, [Vector3(0, -0.25, 0), Vector3(0, -0.3, 0), Vector3(0.01, -0.35, 0)], [0.045, 0.065, 0.0], 0.04, TIP, Vector3.FORWARD)
	hang("braid", z, Vector3(0.243, 0.17, -0.165), "head", {"front": true, "free": 0.05, "soft": 1.3, "turn": Vector3(0.24, 0, 0.1)})

static func checks(k: Mk, p: Vector3, s: Vector3, n: Vector3i) -> void:
	## Flannel: red, with dark and light bands that cross.
	k.box(p, s, RED)
	for i in n.y: var y := p.y + s.y * ((i + 0.5) / n.y - 0.5); k.box(Vector3(p.x, y, p.z), Vector3(s.x + 0.008, s.y / n.y * 0.42, s.z + 0.008), WINE)
	for i in n.x: var x := p.x + s.x * ((i + 0.5) / n.x - 0.5); k.box(Vector3(x, p.y, p.z), Vector3(s.x / n.x * 0.3, s.y - 0.004, s.z + 0.014), WINE.lerp(RED, 0.25)); k.box(Vector3(x + s.x / n.x * 0.34, p.y, p.z), Vector3(0.008, s.y - 0.004, s.z + 0.014), Color("e8a060"))
	for i in n.z: var z := p.z + s.z * ((i + 0.5) / n.z - 0.5); k.box(Vector3(p.x, p.y, z), Vector3(s.x + 0.014, s.y - 0.004, s.z / n.z * 0.3), WINE.lerp(RED, 0.25))

static func edge(y: float, s: float, way := 0.0) -> Array:
	## The outline of his vest at that height, from the opening in front around to the middle of his back.
	var w: float = lerpf(0.272, 0.322, smoothstep(0.16, 0.46, y)) + way; var f := lerpf(0.182, 0.212, smoothstep(0.16, 0.44, y)) + way; var b := 0.205 + way
	return [Vector3(s * 0.15, y, -f), Vector3(s * (w - 0.06), y, -f), Vector3(s * w, y, -f + 0.06), Vector3(s * w, y, b - 0.05), Vector3(s * (w - 0.05), y, b), Vector3(0, y, b)]
func _clothes() -> void:
	var b: Mk = m.body; checks(b, Vector3(0, 0.44, 0), Vector3(0.54, 0.36, 0.35), Vector3i(4, 3, 2)); checks(b, Vector3(0, 0.16, 0), Vector3(0.49, 0.2, 0.325), Vector3i(4, 2, 2)); b.box(Vector3(0, -0.02, 0), Vector3(0.48, 0.17, 0.32), DENIM)
	# a vest of sheepskin, wool side in, and cut to fit him by somebody who can sew. It was Margot
	for s in [-1.0, 1.0]:
		var ys := [0.15, 0.24, 0.36, 0.5, 0.63]
		for j in 4:
			var lo := edge(ys[j], s); var hi := edge(ys[j + 1], s)
			for i in 5: four(b, lo[i], lo[i + 1], hi[i + 1], hi[i], [SUEDE.darkened(0.07), SUEDE, SUEDE, SUEDE.lightened(0.07)][j], ((lo[i] + lo[i + 1]) * 0.5 * Vector3(1 if i > 0 else 0, 0, 1 if i != 2 else 0)))
		var hem := edge(0.15, s, 0.004); for i in 5: var d: Vector3 = (hem[i + 1] - hem[i]).normalized(); lock(b, [hem[i] - d * 0.012, hem[i + 1] + d * 0.012], [0.062, 0.062], 0.05, FLEECE if i % 2 == 0 else FLEECE.darkened(0.04), Vector3(d.z, 0, -d.x) * s)
		lock(b, [0.13, 0.24, 0.36, 0.5, 0.62].map(func(y): return edge(y, s, 0.002)[0] - Vector3(s * 0.01, 0, 0)), [0.045], 0.055, FLEECE, Vector3.FORWARD)
		b.box(Vector3(s * 0.235, 0.637, 0), Vector3(0.22, 0.045, 0.39), SUEDE.lightened(0.07)); b.box(Vector3(s * 0.345, 0.6, 0), Vector3(0.05, 0.09, 0.3), FLEECE)
		lock(b, [Vector3(s * 0.2, 0.672, 0.2), Vector3(s * 0.2, 0.676, -0.16), Vector3(s * 0.212, 0.58, -0.232), Vector3(s * 0.222, 0.42, -0.232), Vector3(s * 0.205, 0.175, -0.2)], [0.05], 0.024, HIDE, Vector3(0, 0.6, -1)); b.box(Vector3(s * 0.22, 0.43, -0.245), Vector3(0.075, 0.055, 0.016), GOLD); b.box(Vector3(s * 0.22, 0.43, -0.251), Vector3(0.036, 0.022, 0.016), HIDE)
	for i in 8: var a := PI + (i - 3.5) * 0.73; b.ball(Vector3(sin(a) * 0.2, 0.642 - absf(i - 3.5) * 0.008, -0.01 + cos(a + PI) * 0.175), Vector3(0.088, 0.07, 0.08), FLEECE if i % 2 else FLEECE.darkened(0.07), 6, 4)
	b.box(Vector3(0, 0.035, 0), Vector3(0.515, 0.07, 0.35), BOOT); b.box(Vector3(0, 0.035, -0.18), Vector3(0.11, 0.09, 0.02), GOLD); b.box(Vector3(0, 0.035, -0.187), Vector3(0.06, 0.045, 0.02), BOOT)
	# the carrier, with a shelf to stand on and his name
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.2, 0.35, 0.225), Vector3(0.045, 0.66, 0.035), WOOD); b.box(Vector3(s * 0.2, 0.69, 0.225), Vector3(0.055, 0.03, 0.045), GOLD); rod(b, Vector3(s * 0.2, 0.5, 0.235), Vector3(s * 0.14, 0.09, 0.5), 0.012, HIDE)
	for y in [0.25, 0.5]: b.box(Vector3(0, y, 0.222), Vector3(0.44, 0.05, 0.03), WOOD.darkened(0.15))
	b.box(Vector3(0, 0.082, 0.375), Vector3(0.4, 0.036, 0.34), WOOD); b.box(Vector3(0, 0.035, 0.54), Vector3(0.34, 0.12, 0.025), FLEECE); word(b, "DOUG", Vector3(0, 0.035, 0.556), 0.0185, HIDE, Vector3.ZERO)
	# a heart, whittled, on a string. And in the pocket there is usually a sandwich
	for s in [-1.0, 1.0]: rod(b, Vector3(s * 0.1, 0.58, -0.19), Vector3(0, 0.45, -0.2), 0.007, HIDE, 4)
	heart(b, Vector3(0, 0.395, -0.205), 0.12, WOOD.lightened(0.15), Vector3(0, 0, 0.1), 0.035); heart(b, Vector3(0, 0.395, -0.225), 0.055, G(), Vector3(0, 0, 0.1), 0.01)
	b.box(Vector3(-0.235, 0.25, -0.21), Vector3(0.13, 0.13, 0.03), SUEDE.darkened(0.2)); b.at(Vector3(-0.235, 0.335, -0.215), Vector3(0, 0, 0.2)); for i in 5: b.box(Vector3((i - 2) * 0.022, 0.006 * (i % 2), 0), Vector3(0.024, 0.1 if i % 4 == 0 else 0.108, 0.04 if i % 4 == 0 else 0.046), [Color("d89a50"), Color("f4d8a0"), LEAF, Color("e0503c"), Color("d89a50")][i])
	b.at()
	# sleeves up
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; checks(m["arm" + s], Vector3(x * 0.02, -0.15, 0), Vector3(0.21, 0.36, 0.22), Vector3i(2, 3, 2)); var f: Mk = m["fore" + s]
		f.box(Vector3(x * 0.015, -0.015, 0), Vector3(0.225, 0.075, 0.235), RED.lightened(0.12)); f.box(Vector3(x * 0.015, -0.06, 0), Vector3(0.205, 0.035, 0.215), WINE); f.box(Vector3(0, -0.16, 0), Vector3(0.155, 0.2, 0.17), skin, 1.12); f.box(Vector3(0, -0.32, 0), Vector3(0.16, 0.15, 0.18), skin); f.box(Vector3(x * -0.075, -0.3, -0.05), Vector3(0.05, 0.09, 0.07), skin.darkened(0.04))
	for i in 3: m.forel.box(Vector3(0, -0.215 - i * 0.02, 0), Vector3(0.172, 0.014, 0.19), [SKY, GOLD, RED][i])      # threads, from the children of Mellow Springs
	for s in ["l", "r"]:
		m["leg" + s].box(Vector3(0, -0.2, 0), Vector3(0.235, 0.44, 0.25), DENIM); var f: Mk = m["shin" + s]; f.box(Vector3(0, -0.1, 0), Vector3(0.215, 0.22, 0.235), DENIM.lightened(0.03)); f.box(Vector3(0, -0.205, 0), Vector3(0.24, 0.05, 0.26), DENIM.lightened(0.3)); f.box(Vector3(0, -0.245, 0), Vector3(0.215, 0.05, 0.235), FLEECE)
		f.box(Vector3(0, -0.33, 0), Vector3(0.22, 0.16, 0.24), BOOT); f.box(Vector3(0, -0.385, -0.06), Vector3(0.245, 0.12, 0.38), BOOT.lightened(0.06), 0.92); f.box(Vector3(0, -0.45, -0.06), Vector3(0.262, 0.05, 0.41), Color("2c1c1c")); f.box(Vector3(0, -0.395, -0.22), Vector3(0.235, 0.075, 0.07), Color("7a5038"))
		for i in 3: f.box(Vector3(0, -0.275 - i * 0.042, -0.125 - maxi(i - 1, 0) * 0.05), Vector3(0.13, 0.016, 0.02), SKY)
		bow(f, Vector3(0, -0.265, -0.14), 0.1, SKY, Vector3.ZERO, SKY)
	m.shinl.box(Vector3(0, -0.02, -0.12), Vector3(0.15, 0.15, 0.02), RED); m.shinl.box(Vector3(0, -0.02, -0.125), Vector3(0.05, 0.15, 0.02), WINE); m.shinl.box(Vector3(0, -0.02, -0.126), Vector3(0.15, 0.05, 0.02), WINE); m.shinr.at(Vector3(0, -0.02, -0.12), Vector3(0, 0, 0.12)); m.shinr.box(Vector3.ZERO, Vector3(0.15, 0.14, 0.02), SUEDE); for q in [[-0.06, 0.05], [0.06, 0.05], [-0.06, -0.05], [0.06, -0.05]]: m.shinr.box(Vector3(q[0], q[1], -0.01), Vector3(0.022, 0.01, 0.01), FLEECE)
	m.shinr.at()
	# what he cries into, and what he found the nut in
	var n := Mk.new(); n.box(Vector3(0, -0.13, 0), Vector3(0.17, 0.25, 0.022), SKY, 0.55); n.at(Vector3(0.03, -0.2, 0.02), Vector3(0, 0, 0.5)); n.box(Vector3.ZERO, Vector3(0.14, 0.14, 0.016), SKY.darkened(0.15)); n.at(); for i in 5: for z in [-0.014, 0.014]: n.box(Vector3([-0.04, 0.03, -0.01, 0.05, -0.05][i], -0.07 - i * 0.038, z * 2.0), Vector3(0.02, 0.02, 0.006), FLEECE)
	hang("hankie", n, Vector3(-0.2, 0.02, 0.2), "body", {"free": 0.07, "lift": 0.9, "soft": 1.5})
	var t := Mk.new(); t.box(Vector3(0, -0.05, 0), Vector3(0.025, 0.1, 0.03), HIDE); t.box(Vector3(0, -0.17, 0), Vector3(0.09, 0.15, 0.2), Color("d8a02c")); t.box(Vector3(0, -0.125, 0), Vector3(0.1, 0.02, 0.21), Color("f0c860")); heart(t, Vector3(0.048, -0.185, 0), 0.08, RED, Vector3(0, PI * 0.5, 0), 0.01); hang("lunch", t, Vector3(0.335, 0.03, 0.02), "body", {"free": 0.04, "lift": 0.5, "soft": 1.2})

func _wood() -> void:
	## What has settled on him: on the left shoulder, which he hardly moves any more, so as not to wake it.
	var a: Mk = m.arml; for q in [[0.0, 0.05, 0.0, 0.19, 0.11], [-0.07, 0.0, -0.1, 0.11, 0.09], [-0.1, -0.02, 0.07, 0.12, 0.1], [0.05, 0.06, 0.1, 0.11, 0.08], [-0.02, 0.11, -0.03, 0.12, 0.08], [0.06, 0.04, -0.12, 0.09, 0.07]]: a.ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[3]), MOSS if int(q[3] * 100) % 2 else LIGHT, 6, 4, 0.07)
	for q in [[-0.1, -0.1, 0.2], [-0.115, 0.0, 0.27], [-0.09, 0.1, 0.17], [0.0, -0.125, 0.16]]: lock(a, [Vector3(q[0], 0.0, q[1]), Vector3(q[0] * 1.15, -q[2] * 0.5, q[1] * 1.08), Vector3(q[0] * 1.1, -q[2], q[1] * 1.05)], [0.08, 0.07, 0.0], 0.03, LIGHT, Vector3(q[0], 0, q[1] * 1.3), MOSS)
	a = m.body; for q in [[-0.37, 0.64, -0.12, 1.0, 0.15], [-0.285, 0.65, -0.13, 0.65, -0.25]]:      # two that came together
		a.at(Vector3(q[0], q[1], q[2]), Vector3(-0.25, 0, q[4])); a.cyl(Vector3(0, 0.03, 0) * q[3], 0.024 * q[3], 0.018 * q[3], 0.09 * q[3], FLEECE, 6); a.cyl(Vector3(0, 0.085, 0) * q[3], 0.066 * q[3], 0.04 * q[3], 0.035 * q[3], Color("d8452e"), 8); a.cyl(Vector3(0, 0.113, 0) * q[3], 0.04 * q[3], 0.01 * q[3], 0.022 * q[3], Color("d8452e"), 8); for i in 4: a.box(Vector3(sin(i * 1.6 + 0.4) * 0.05, 0.093, cos(i * 1.6 + 0.4) * 0.05) * q[3], Vector3.ONE * 0.018 * q[3], FLEECE)
	a.at(); var f := Mk.new()
	for i in 5:
		var r := i * TAU / 5.0 + 0.3; var u := Vector3(cos(r), 0, sin(r)); if u.x > 0.3: u *= 0.45
		var l := 0.34 - (i % 2) * 0.07; var was := Vector3.ZERO; var side := u.cross(Vector3.UP).normalized()
		for j in 6:
			var w := (j + 1) / 6.0; var p := u * l * w + Vector3.UP * sin(w * 2.3) * l * 0.62; var go := (p - was).normalized(); var c := MOSS.lerp(LIGHT.lightened(0.12), w); rod(f, was, p, 0.006, MOSS, 3); var long := 0.105 * sin(0.5 + w * 2.5)
			for s in [-1.0, 1.0]: blade(f, p - go * 0.028, p + go * 0.018, p + side * s * long + go * long * 0.35 - Vector3.UP * 0.02, c)
			was = p
	beat("fern", f, Vector3(-0.39, 0.66, 0.05), "body", {"axis": Vector3(1, 0, 0.4), "by": 0.06, "hz": 1.7, "run": 1.2})

func _can() -> void:
	## Where Doug used to stand there is a watering can now. He never goes anywhere without it.
	var c := Mk.new(); var tin := SKY.darkened(0.08); c.cyl(Vector3(0, 0.15, 0), 0.165, 0.14, 0.28, tin, 10); c.cyl(Vector3(0, 0.05, 0), 0.175, 0.172, 0.04, SKY.lightened(0.25), 10); c.cyl(Vector3(0, 0.27, 0), 0.15, 0.148, 0.04, SKY.lightened(0.25), 10); c.cyl(Vector3(0, 0.295, 0), 0.12, 0.12, 0.01, DENIM, 10)
	rod(c, Vector3(0.12, 0.1, 0), Vector3(0.4, 0.42, 0), 0.03, tin, 6); c.at(Vector3(0.42, 0.445, 0), Vector3(0, 0, -0.75)); c.cyl(Vector3.ZERO, 0.035, 0.085, 0.07, SKY.lightened(0.25), 9); c.at(); var was := Vector3(-0.13, 0.08, 0); for i in 6: var r := -1.2 + i * 0.62; var p := Vector3(-0.16 - cos(r) * 0.13, 0.19 + sin(r) * 0.15, 0) if i < 5 else Vector3(-0.1, 0.29, 0); rod(c, was, p, 0.019, GOLD); was = p
	heart(c, Vector3(0, 0.16, 0.158), 0.13, RED, Vector3(-0.09, 0, 0), 0.03); flower(c, Vector3(-0.04, 0.44, 0.02), 0.1, GOLD, HIDE, Vector3(0.3, 0.2, 0), 7); rod(c, Vector3(0, 0.27, 0), Vector3(-0.04, 0.43, 0.01), 0.01, MOSS); flower(c, Vector3(0.07, 0.38, 0.03), 0.07, FLEECE, GOLD, Vector3(0.2, -0.2, 0.3)); rod(c, Vector3(0.02, 0.27, 0), Vector3(0.07, 0.37, 0.02), 0.01, MOSS)
	hang("can", c, Vector3(0, 0.1, 0.375), "body", {"front": true, "lift": -0.12, "free": 0.02, "side": 0.3, "soft": 0.7})

static func blade(k: Mk, a: Vector3, b: Vector3, d: Vector3, c: Color) -> void: k.tri(a, b, d, c); k.tri(a, d, b, c.darkened(0.08))
static func leaf(k: Mk, way: Array, wide: float, c: Color, up: Vector3) -> void:
	## An oak leaf, with lobes, folded a little along the middle. way: where it starts, over where, and its tip. up: where its face looks.
	var was := []; var rib := []; var n := [[0.0, 0.06], [0.12, 0.42], [0.2, 0.3], [0.36, 0.82], [0.45, 0.5], [0.62, 1.0], [0.72, 0.6], [0.86, 0.66], [1.0, 0.0]]
	for q in n:
		var u: float = q[0]; var p: Vector3 = (way[0] as Vector3).lerp(way[1], u).lerp((way[1] as Vector3).lerp(way[2], u), u); var t: Vector3 = ((way[1] as Vector3) - way[0]).lerp((way[2] as Vector3) - way[1], u).normalized(); var side: Vector3 = t.cross(up).normalized(); var nn: Vector3 = side.cross(t); var w: float = q[1] * wide * 0.5; var now := [p, p - side * w + nn * w * 0.35, p + side * w + nn * w * 0.35]
		if not was.is_empty():
			for i in 2:
				var a: Vector3 = was[0]; var b: Vector3 = was[1 + i]; var d: Vector3 = now[1 + i]; var col := c if i else c.lightened(0.1)
				for e in [[a, b, d], [a, d, now[0]]]: blade(k, e[0], e[1], e[2], col)
		was = now; if int(u * 100) in [0, 36, 72, 100]: rib.append(p + nn * 0.004)
	if wide > 0.15: for i in 3: rod(k, rib[i], rib[i + 1], 0.008, c.darkened(0.25), 3)
static func doug(k: Mk, pot := true) -> void:
	## Doug, with the ground under his pot at the origin. pot: false when he has been planted. Three leaves. Ash has counted.
	if pot:
		var clay := Color("c4602e"); k.at(); k.cyl(Vector3(0, 0.15, 0), 0.125, 0.175, 0.28, clay, 10); k.cyl(Vector3(0, 0.305, 0), 0.2, 0.2, 0.06, clay.lightened(0.12), 10); k.cyl(Vector3(0, 0.32, 0), 0.165, 0.165, 0.05, Color("4a3428"), 10)
		for s in [-1.0, 1.0]: k.box(Vector3(s * 0.05, 0.165, 0.152), Vector3(0.026, 0.045, 0.02), INK); k.at(Vector3(s * 0.016, 0.11, 0.144), Vector3(0, 0, s * 0.4)); k.box(Vector3.ZERO, Vector3(0.038, 0.014, 0.02), INK); k.at(); k.box(Vector3(s * 0.085, 0.125, 0.128), Vector3(0.036, 0.02, 0.02), PINK)      # he painted that himself
		for i in 10: var r := i * TAU / 10.0; k.at(Vector3(sin(r) * 0.168, 0.24, cos(r) * 0.168), Vector3(0, r, 0)); k.box(Vector3.ZERO, Vector3(0.112, 0.07, 0.05), SKY if i % 2 else FLEECE)
		k.at(Vector3(0.09, 0.17, 0.19), Vector3(-0.12, 0.45, 0.12)); for i in 3: k.box(Vector3(0, -i * 0.045, 0), Vector3(0.07, 0.046, 0.03), SKY if i % 2 == 0 else FLEECE)
		k.at()
	var way := [Vector3(0, 0.3 if pot else 0.0, 0), Vector3(0.05, 0.5, 0.02), Vector3(-0.03, 0.74, 0.03), Vector3(-0.07, 0.98, 0.0), Vector3(-0.05, 1.2, -0.02)]; var bark := Color("7a5a42")
	for i in 4: rod(k, way[i], way[i + 1] + Vector3.UP * 0.01, 0.036 - i * 0.004, bark.darkened(0.1 * (i % 2)), 6)
	# he has branched out. One to each side, and a bud that has been about to open for a year
	for q in [[way[4], Vector3(-0.2, 1.3, -0.02), Vector3(-0.29, 1.31, -0.03)], [way[4], Vector3(0.09, 1.33, -0.02), Vector3(0.18, 1.36, -0.03)], [way[4], Vector3(-0.05, 1.33, -0.02), Vector3(-0.07, 1.4, -0.02)]]: rod(k, q[0], q[1], 0.021, bark, 5); rod(k, q[1], q[2], 0.014, LIGHT.darkened(0.2), 4)
	leaf(k, [Vector3(-0.28, 1.31, -0.03), Vector3(-0.44, 1.46, -0.04), Vector3(-0.64, 1.33, -0.1)], 0.25, LEAF, Vector3(-0.2, 0.7, -0.75)); leaf(k, [Vector3(0.17, 1.36, -0.03), Vector3(0.33, 1.52, -0.04), Vector3(0.52, 1.4, -0.1)], 0.23, LEAF.darkened(0.08), Vector3(0.2, 0.7, -0.75)); leaf(k, [Vector3(-0.07, 1.39, -0.02), Vector3(-0.12, 1.55, 0.03), Vector3(-0.02, 1.7, -0.04)], 0.24, LEAF.lightened(0.06), Vector3(0.1, 0.3, -1))
	rod(k, Vector3(0.04, 1.28, -0.02), Vector3(0.07, 1.4, -0.03), 0.01, LIGHT.darkened(0.2), 4); k.at(Vector3(0.075, 1.43, -0.03), Vector3(0, 0, -0.25)); k.ball(Vector3.ZERO, Vector3(0.03, 0.055, 0.03), Color("c4e070"), 6, 5); k.at()
