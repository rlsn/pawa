extends Guise
## GOLDIE, THE FOUNDER. Hair like a fire that has been told it is growth, shoulders for a company of four hundred, and badges for all of them, which are her.
## A dragon lives with her, and it shows: half a shell on one shoulder, one sleeve eaten, and his sheep on her belt.
## "early": the dragon is still an egg, and the egg comes along, in a stove that she carries.

const HAIR := Color("dca42a"); const LIT := Color("e9ba44"); const DEEP := Color("bf7c1c"); const TIP := Color("e86416"); const CREAM := Color("ecdcba"); const TONE := Color("d3a552"); const SAND := Color("c8922e"); const PLUM := Color("43203a"); const EMBER := Color("d8402a"); const UP := Color("1fa868"); const SHELL := Color("8c3a66"); const CAPE := Color("8a2f4a")
var early := false

func wear() -> void:
	glow = Color("ffe06a"); skin = Color("ffdcbc"); early = form == "early"; high = 2.75
	_face(); _mane(); _jacket(); _below()
	if early: _cape(); _stove()
	else: _dragonish()

func _face() -> void:
	skull(); gaze({"tall": 0.17, "tilt": 0.05, "y": 0.21, "spark": 0.0, "lash": Color("4a2416"), "light": [Color("6a3008"), Color("a85410"), Color("d88418"), Color("f0b030")]})
	for q in extra: if q[0].begins_with("eye"):
		var e: Mk = q[1]; star(e, Vector3(0.002, 0.022, -0.016), 0.05, Color.WHITE, Vector3.ZERO, 0.006, 4, 0.34)      # a star in each of them, for you
	for s in [-1.0, 1.0]: var y := 0.362 if s < 0.0 else 0.346; m.head.at(Vector3(s * 0.08, y, -0.2), Vector3(0, 0, s * 0.16)); m.head.box(Vector3.ZERO, Vector3(0.066, 0.019, 0.02), DEEP.darkened(0.3)); m.head.at(Vector3(s * 0.132, y - 0.001, -0.2), Vector3(0, 0, s * -0.42)); m.head.box(Vector3.ZERO, Vector3(0.05, 0.015, 0.02), DEEP.darkened(0.3))
	m.head.at(); blush(Color("ff8a6a"))
	var q := Mk.new(); q.box(Vector3.ZERO, Vector3(0.096, 0.06, 0.01), Color("7a2434"), 1.7); q.box(Vector3(0, 0.019, -0.004), Vector3(0.142, 0.019, 0.01), Color.WHITE, 1.1); q.box(Vector3(0, -0.018, -0.003), Vector3(0.056, 0.018, 0.01), Color("ff7a7a"), 1.2); q.box(Vector3(0, -0.033, -0.003), Vector3(0.088, 0.013, 0.014), Color("d8404a"))
	q.at(Vector3(0.048, 0.0, -0.005), Vector3(PI, 0, 0)); q.cyl(Vector3.ZERO, 0.014, 0.0, 0.034, Color.WHITE, 4); q.at(); add("mouth", q, Vector3(0, 0.082, -0.203), "head")
	m.head.at(Vector3(0.165, 0.155, -0.199), Vector3(0, 0, 0.5)); m.head.box(Vector3.ZERO, Vector3(0.05, 0.016, 0.008), Color("6a5048")); m.head.box(Vector3(-0.012, -0.022, 0), Vector3(0.034, 0.014, 0.008), Color("6a5048")); m.head.at()      # soot

static func _lick(k: Mk, keys: Array, wide: float, c: Color, hub: Vector3, out := Vector3.ZERO, body := [0.75, 1.0, 0.8], tip := TIP, flat := 0.5) -> void:
	## Hair like a flame: bends softly through keys, has a ridge, and ends in a glowing point. hub: what it lies around, or out: where it looks.
	var way := []; var n := keys.size()
	for i in n - 1: way.append(keys[i]); way.append((keys[i] as Vector3).cubic_interpolate(keys[i + 1], keys[maxi(i - 1, 0)], keys[mini(i + 2, n - 1)], 0.5))
	way.append(keys[-1]); n = way.size(); var l := []; var was := Vector3.ZERO
	for i in n:
		var p: Vector3 = way[i]; var u := float(i) / (n - 1); var t: Vector3 = ((way[mini(i + 1, n - 1)] as Vector3) - way[maxi(i - 1, 0)]).normalized(); var o := out if out != Vector3.ZERO else p - hub; var side := t.cross(o).normalized(); side = -side if side.dot(was) < 0.0 else side; was = side
		var nn := side.cross(t).normalized(); nn = -nn if nn.dot(o) < 0.0 else nn; var w: float = wide * 0.5 * (lerpf(body[0], body[1], smoothstep(0.0, 0.35, u)) if u < 0.35 else lerpf(body[1], body[2], (u - 0.35) / 0.35) if u < 0.7 else body[2] * (1.0 - pow((u - 0.7) / 0.3, 1.4)))
		l.append([p - side * w, p + nn * w * flat * 1.25, p + side * w, p - nn * w * flat * 0.75])
	for i in n - 1:
		var col := c.lerp(tip, pow(float(i) / (n - 2), 2.4))
		for j in 4:
			var a: Vector3 = l[i][j]; var b: Vector3 = l[i][(j + 1) % 4]; var away: Vector3 = (a + b) * 0.5 - way[i]; var d: Color = col if j == 0 else col.darkened(0.05) if j == 1 else col.lerp(Color("e0701a"), 0.35)
			if i == n - 2: three(k, a, b, way[-1], d, away)
			else: four(k, a, b, l[i + 1][(j + 1) % 4], l[i + 1][j], d, away)
static func _fall(k: Mk, a: Vector3, b: Vector3, wave: float, ph: float, wide: float, c: Color, flick: Vector3, out: Vector3) -> void:
	## Long hair from a to b, in waves, and at the end it turns up.
	var keys := []; var side := (b - a).cross(out).normalized()
	for i in 4: var u := i / 4.0; keys.append(a.lerp(b, u) + (side * sin(u * 6.6 + ph) * wave + out.normalized() * cos(u * 6.6 + ph) * wave * 0.5) * minf(u * 3.0, 1.0))
	keys.append(b); keys.append(b + flick); _lick(k, keys, wide, c, Vector3.ZERO, out, [0.8, 1.05, 0.85])
func _mane() -> void:
	# a parting on her right, and from there all of it blows the same way. There is no wind
	var h: Mk = m.head; cap(HAIR, 0.2); nape(DEEP, 0.06, 0.06); sides(DEEP, 0.07, -0.14, 0.035); var hub := Vector3(0, 0.25, 0); var tones := [HAIR, LIT, HAIR.darkened(0.07)]
	# over the forehead: a long sweep to her left, a short one to her right
	_lick(h, [Vector3(0.07, 0.5, -0.17), Vector3(-0.03, 0.42, -0.255), Vector3(-0.15, 0.365, -0.265), Vector3(-0.25, 0.23, -0.235), Vector3(-0.275, 0.08, -0.215), Vector3(-0.34, 0.02, -0.21)], 0.15, LIT, hub)
	_lick(h, [Vector3(0.05, 0.52, -0.16), Vector3(-0.08, 0.475, -0.235), Vector3(-0.2, 0.39, -0.24), Vector3(-0.265, 0.25, -0.2), Vector3(-0.28, 0.12, -0.17), Vector3(-0.36, 0.06, -0.17)], 0.17, HAIR, hub)
	_lick(h, [Vector3(0.07, 0.5, -0.17), Vector3(0.15, 0.42, -0.25), Vector3(0.24, 0.3, -0.23), Vector3(0.262, 0.16, -0.2), Vector3(0.33, 0.1, -0.2)], 0.14, HAIR, hub)
	_lick(h, [Vector3(0.05, 0.47, -0.2), Vector3(0.02, 0.4, -0.25), Vector3(-0.045, 0.335, -0.24), Vector3(-0.09, 0.315, -0.235)], 0.07, HAIR.darkened(0.07), hub)
	# up from the parting, over, and down her left side
	for i in 4:
		var z: float = [-0.13, -0.01, 0.11, 0.2][i]; var y: float = [0.60, 0.69, 0.70, 0.6][i]; var e: float = [0.1, -0.02, 0.06, 0.0][i]
		_lick(h, [Vector3(0.17, y - 0.1, z), Vector3(0.0, y, z), Vector3(-0.19, y - 0.06, z + 0.01), Vector3(-0.285, 0.44, z + 0.04), Vector3(-0.3, 0.24, z - 0.02), Vector3(-0.37 - 0.03 * (i % 2), e, z + 0.03), Vector3(-0.52 - 0.05 * (i % 2), e + 0.07, z + 0.05)], 0.21, tones[i % 3], hub, Vector3.ZERO, [0.9, 1.1, 0.8])
	for i in 3: var z: float = [-0.09, 0.04, 0.16][i]; var e: float = [0.12, 0.02, 0.07][i]; _lick(h, [Vector3(0.1, 0.57, z), Vector3(0.21, 0.5, z), Vector3(0.262, 0.34, z + 0.04), Vector3(0.25, 0.18, z - 0.02), Vector3(0.28, e, z + 0.02), Vector3(0.38, e + 0.02, z + 0.05)], 0.19, tones[(i + 1) % 3], hub)
	# the fire on top. Two tongues of it, and they flicker
	var a := Mk.new(); var up := Vector3(0, -0.4, 0)
	_lick(a, [Vector3(0.14, 0.02, -0.09), Vector3(0.12, 0.17, -0.1), Vector3(-0.02, 0.27, -0.09), Vector3(-0.19, 0.28, -0.07), Vector3(-0.3, 0.4, -0.05)], 0.28, LIT, up)
	_lick(a, [Vector3(-0.08, 0.1, -0.1), Vector3(-0.2, 0.15, -0.11), Vector3(-0.32, 0.1, -0.1), Vector3(-0.47, 0.14, -0.08), Vector3(-0.56, 0.27, -0.06)], 0.23, HAIR, up)
	_lick(a, [Vector3(-0.2, -0.02, -0.12), Vector3(-0.3, -0.04, -0.13), Vector3(-0.4, -0.12, -0.11), Vector3(-0.54, -0.11, -0.09), Vector3(-0.65, 0.0, -0.07)], 0.21, HAIR.darkened(0.06), up)
	beat("flame1", a, Vector3(0, 0.5, 0), "head", {"by": 0.04, "hz": 4.2, "run": 1.2})
	var b := Mk.new()
	_lick(b, [Vector3(0.17, 0.0, 0.05), Vector3(0.19, 0.2, 0.05), Vector3(0.07, 0.36, 0.06), Vector3(-0.07, 0.4, 0.08), Vector3(-0.15, 0.56, 0.1)], 0.32, HAIR, up)
	_lick(b, [Vector3(0.0, 0.15, 0.1), Vector3(-0.13, 0.27, 0.13), Vector3(-0.28, 0.25, 0.16), Vector3(-0.4, 0.34, 0.2), Vector3(-0.45, 0.49, 0.22)], 0.28, LIT, up)
	_lick(b, [Vector3(-0.16, 0.02, 0.1), Vector3(-0.29, 0.03, 0.14), Vector3(-0.41, -0.04, 0.18), Vector3(-0.56, 0.01, 0.22), Vector3(-0.65, 0.14, 0.25)], 0.24, HAIR, up)
	_lick(b, [Vector3(0.1, 0.05, 0.16), Vector3(0.02, 0.17, 0.25), Vector3(-0.1, 0.17, 0.32), Vector3(-0.2, 0.25, 0.37)], 0.2, HAIR.darkened(0.06), up)
	beat("flame2", b, Vector3(0, 0.48, 0), "head", {"by": 0.05, "hz": 3.5, "ph": 1.0, "run": 1.2})
	for i in 5: var x := 0.17 - i * 0.085; _lick(h, [Vector3(x * 0.5 + 0.03, 0.6, 0.06), Vector3(x * 0.95, 0.53, 0.235), Vector3(x * 1.15, 0.38, 0.285), Vector3(x * 1.1 - 0.03, 0.17 - 0.06 * (i % 2), 0.3), Vector3(x * 1.1 - 0.1, 0.07 - 0.06 * (i % 2), 0.36)], 0.17, tones[i % 3], hub)
	# and the long hair: behind her it gets longer from her right to her left, so that one can still see the numbers
	var k := Mk.new(); var w := Mk.new(); var back := Vector3(0, 0.15, 1)
	for i in 3: var x := 0.12 - i * 0.12; _fall(k, Vector3(x, 0.1, -0.02), Vector3(x - 0.08, -0.26 - i * 0.06, 0.02), 0.02, 0.3 * i, 0.21, DEEP, Vector3(-0.05, -0.05, 0.02), back)
	for i in 5: var x := 0.17 - i * 0.1; _fall(k, Vector3(x, 0.1, 0.02), Vector3(x - 0.05 - i * 0.012, [-0.3, -0.33, -0.38, -0.42, -0.46][i], 0.06), 0.045, 0.6 + i * 0.35, 0.17, tones[(i + 1) % 3], Vector3(-0.1, 0.02, 0.07), back)
	if not early: hang("mane", k, Vector3(0, 0.3, 0.215), "head", {"turn": Vector3(-0.1, 0, 0), "lift": 0.6, "free": 0.03, "side": 0.8})
	for i in 4: var x: float = [0.02, -0.05, -0.1, -0.01][i]; _fall(w, Vector3(x, 0.1, -0.035 * i), Vector3(x - 0.08, [-0.62, -0.5, -0.36, -0.56][i] * (0.8 if early else 1.0), 0.04 - 0.02 * i), 0.05, 1.9 + i * 0.35, 0.18, tones[i % 3], Vector3(-0.15, 0.06, 0.03), Vector3(-0.35, 0.1, 1))
	hang("mane2", w, Vector3(-0.25, 0.28, 0.27 if early else 0.2), "head", {"turn": Vector3(-0.1, 0, -0.13), "lift": 0.75, "free": 0.05, "side": 1.3, "soft": 0.8})
	for s in [-1.0, 1.0]:
		var q := Mk.new(); var long := -0.46 if s < 0.0 else -0.4; var ph := 3.4 if s < 0.0 else 0.3
		_fall(q, Vector3(0, 0.06, 0), Vector3(s * 0.03, long, -0.03), 0.065, ph, 0.14, LIT, Vector3(s * 0.12, 0.05, -0.02), Vector3(s * 0.35, 0, -1)); _fall(q, Vector3(s * 0.05, 0.05, 0.05), Vector3(s * 0.1, long * 0.72, 0.0), 0.055, ph + 0.4, 0.13, HAIR, Vector3(s * 0.12, 0.06, 0.0), Vector3(s * 0.6, 0, -1))
		hang("front" + ("l" if s < 0.0 else "r"), q, Vector3(-0.285 if s < 0.0 else 0.32, 0.14, -0.17), "head", {"front": true, "free": 0.035, "side": 0.7})
	var f := Mk.new(); for q in [[-0.28, 0.0, 0.05, 0.03], [-0.6, -0.1, 0.0, 0.026], [-0.66, -0.34, 0.08, 0.022], [-0.5, 0.06, 0.1, 0.02]]: f.at(Vector3(q[0], q[1], q[2]), Vector3(0.6, 0.4, 0.7)); f.box(Vector3.ZERO, Vector3.ONE * q[3], G())
	float_("sparks", f, Vector3(0, 1.0, 0), "head", {"bob": 0.05, "hz": 2.6})
	# sunglasses out of two coins. She has two hundred pairs
	for x in [-1.0, 1.0]:
		h.at(Vector3(x * 0.1, 0.478, -0.285), Vector3(-PI * 0.5 + 0.35, 0, 0)); h.cyl(Vector3.ZERO, 0.092, 0.092, 0.028, GOLD, 10); h.cyl(Vector3(0, 0.014, 0), 0.07, 0.07, 0.014, Color("6a2c1c"), 10); h.box(Vector3(0.016, 0.024, -0.012), Vector3(0.018, 0.006, 0.08), G()); h.box(Vector3(-0.016, 0.024, -0.004), Vector3(0.01, 0.006, 0.05), Color.WHITE)
	h.at(Vector3(0, 0.478, -0.289), Vector3(0.35, 0, 0)); h.box(Vector3.ZERO, Vector3(0.05, 0.022, 0.022), GOLD); h.at()
	# the arrow. It only ever goes up
	var l := [Vector3(0.29, 0.27, -0.15), Vector3(0.355, 0.4, -0.15), Vector3(0.285, 0.5, -0.15), Vector3(0.42, 0.72, -0.12)]; for i in 3: rod(h, l[i], l[i + 1], 0.027, UP, 4)
	var d: Vector3 = (l[3] - l[2]).normalized(); h.xf = Transform3D(Basis(Quaternion(Vector3.UP, d)), l[3]); h.cyl(Vector3(0, 0.05, 0), 0.088, 0.0, 0.14, UP.lightened(0.1), 4); h.at()
	# earrings: her first two coins
	for s in [-1.0, 1.0]: h.box(Vector3(s * 0.196, 0.06, -0.21), Vector3(0.014, 0.05, 0.014), GOLD); h.at(Vector3(s * 0.2, -0.012, -0.222), Vector3(PI * 0.5, 0, 0)); h.cyl(Vector3.ZERO, 0.054, 0.054, 0.016, Color("ffe27a"), 8); h.cyl(Vector3.ZERO, 0.036, 0.036, 0.022, EMBER, 8); h.at(Vector3(s * 0.2, -0.012, -0.235), Vector3(0, 0, PI * 0.25)); h.box(Vector3.ZERO, Vector3(0.026, 0.026, 0.01), G()); h.at()

static func _ink(k: Mk, w: String, p: Vector3, px: float, turn: Vector3) -> void:
	## Letters, only printed.
	k.at(p, turn); for i in w.length(): for q in 15: if FONT[w[i]][q] == "1": var o := Vector3((i * 4 + q % 3 - w.length() * 2 + 1) * px, (2 - q / 3) * px, 0); var h := px * 0.5; four(k, o + Vector3(-h, -h, 0), o + Vector3(h, -h, 0), o + Vector3(h, h, 0), o + Vector3(-h, h, 0), PLUM, Vector3.BACK)
	k.at()
static func _sash(k: Mk, a: float, b: float, y0: float, y1: float, r0: float, r1: float, c: Color, deep := 0.72) -> void:
	## A piece of cloth around her, from the angle a to b (0 is in front), seen from both sides.
	var p := [Vector3(sin(a) * r0, y0, -cos(a) * r0 * deep), Vector3(sin(b) * r0, y0, -cos(b) * r0 * deep), Vector3(sin(b) * r1, y1, -cos(b) * r1 * deep), Vector3(sin(a) * r1, y1, -cos(a) * r1 * deep)]; var o := Vector3(sin((a + b) * 0.5), 0.1, -cos((a + b) * 0.5)); four(k, p[0], p[1], p[2], p[3], c, o); four(k, p[0], p[1], p[2], p[3], c.darkened(0.3), -o)
func _jacket() -> void:
	# wide at the top, narrow in the middle, and it swings out over the hips
	var b: Mk = m.body; b.box(Vector3(0, 0.52, 0), Vector3(0.495, 0.22, 0.31), CREAM, 1.09); b.box(Vector3(0, 0.35, 0), Vector3(0.43, 0.13, 0.29), CREAM, 1.15); b.box(Vector3(0, 0.19, 0), Vector3(0.365, 0.2, 0.255), TONE, 1.17); b.box(Vector3(0, 0.287, 0), Vector3(0.44, 0.02, 0.305), GOLD); b.box(Vector3(0, 0.0, 0), Vector3(0.45, 0.17, 0.29), PLUM, 0.84)
	b.box(Vector3(0, 0.36, -0.158), Vector3(0.17, 0.5, 0.02), PLUM, 1.15); b.box(Vector3(0, 0.63, 0), Vector3(0.2, 0.06, 0.2), skin)
	for i in 12: var a := 0.62 + (TAU - 1.24) * i / 12.0; var c := 0.62 + (TAU - 1.24) * (i + 1) / 12.0; _sash(b, a, c, 0.1, -0.035, 0.195, 0.315, TONE if i % 2 else CREAM); _sash(b, a, c, -0.035, -0.058, 0.316, 0.322, GOLD)
	for s in [-1.0, 1.0]:
		b.at(Vector3(s * 0.12, 0.455, -0.178), Vector3(0, 0, s * 0.3)); b.box(Vector3.ZERO, Vector3(0.085, 0.3, 0.026), SAND, 1.3); b.at(Vector3(s * 0.088, 0.2, -0.155), Vector3(0, 0, s * -0.06)); b.box(Vector3.ZERO, Vector3(0.022, 0.2, 0.02), GOLD); b.at()
		for i in 2: b.at(Vector3(s * 0.13, 0.235 - i * 0.075, -0.15), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.022, 0.014, 0.03, GOLD, 6)
		b.at()
	# what she is: all of it
	for i in 3: var w: String = ["CEO", "CFO", "HR"][i]; var p := Vector3(0.168, 0.5 - i * 0.088, -0.192); b.at(p, Vector3(0, 0, [-0.06, 0.05, -0.1][i])); b.box(Vector3.ZERO, Vector3(0.15, 0.075, 0.016), Color("fff3d8")); b.box(Vector3(0, 0.0, 0.003), Vector3(0.166, 0.09, 0.014), [GOLD, UP, EMBER][i]); _ink(b, w, p + Vector3(0, 0, -0.0095), 0.0105, Vector3(0, PI, [0.06, -0.05, 0.1][i]))
	# a green bow. It has been near him
	var t := Mk.new(); bow(t, Vector3.ZERO, 0.19, UP, Vector3.ZERO, UP.darkened(0.2), false)
	for s in [-1.0, 1.0]: var long := -0.3 if s < 0.0 else -0.24; lock(t, [Vector3.ZERO, Vector3(s * 0.03, long * 0.45, -0.012), Vector3(s * 0.045, long, -0.004)], [0.04, 0.065, 0.075], 0.016, UP.darkened(0.08), Vector3(0, 0, -1))
	t.at(Vector3(0.046, -0.25, -0.004), Vector3(0, 0, 0.15)); t.box(Vector3.ZERO, Vector3(0.079, 0.026, 0.02), Color("3a2a26")); t.box(Vector3(-0.02, -0.018, 0), Vector3(0.028, 0.02, 0.018), G()); t.box(Vector3(0.022, -0.016, 0), Vector3(0.02, 0.014, 0.018), TIP); t.at()
	hang("tie", t, Vector3(0, 0.56, -0.2), "body", {"front": true, "free": 0.06, "soft": 1.3})
	# the back: the numbers, and they are burning
	for i in 4: var x := -0.15 + i * 0.105; var g: float = [0.08, 0.15, 0.23, 0.33][i]; b.box(Vector3(x, 0.13 + g * 0.5, 0.155), Vector3(0.078, g, 0.05), [EMBER, EMBER.lerp(TIP, 0.5), TIP, TIP.lerp(GOLD, 0.5)][i]); _tongue(b, Vector3(x, 0.13 + g, 0.181), 0.078, 0.085, GOLD, Vector3.BACK)
	b.box(Vector3(0, 0.12, 0.155), Vector3(0.41, 0.022, 0.056), PLUM)
	# sleeves: a cloud at the top, a gold line all the way down
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var a: Mk = m["arm" + s]; var f: Mk = m["fore" + s]; var bare: bool = s == "l" and not early
		if bare or early: a.ball(Vector3(x * 0.01, -0.05, 0), Vector3(0.14, 0.145, 0.16), CREAM, 9, 6); a.at(Vector3(x * 0.05, 0.085, 0), Vector3(0, 0, -x * 0.35)); a.box(Vector3.ZERO, Vector3(0.15, 0.025, 0.14), GOLD, 0.9); a.at(); for i in 3: a.box(Vector3(x * 0.137, 0.025 - 0.02 * (i % 2), (i - 1) * 0.055), Vector3(0.016, 0.07, 0.03), SAND if i % 2 else GOLD)
		a.box(Vector3(0, -0.17, 0), Vector3(0.165, 0.2, 0.175), CREAM, 1.06); a.box(Vector3(0, -0.285, 0), Vector3(0.158, 0.13, 0.168), TONE, 1.05); a.box(Vector3(x * 0.086, -0.2, 0), Vector3(0.014, 0.3, 0.04), GOLD)
		if bare:      # this sleeve he has eaten, up to the elbow
			for i in 10: var u := i * TAU / 10.0; a.at(Vector3(cos(u) * 0.07, -0.355, sin(u) * 0.075), Vector3(PI, u, 0)); a.box(Vector3.ZERO, Vector3(0.03, 0.05 + 0.04 * (i * 7 % 3), 0.06), TONE.darkened(0.1) if i % 3 else Color("5a3a2a"), 0.1)
			a.at(); f.box(Vector3(0, -0.14, 0), Vector3(0.125, 0.28, 0.135), skin); for i in 3: f.at(Vector3(0, -0.15 - i * 0.042, 0), Vector3(0.1 * (i - 1), 0, 0.12 * (i - 1))); f.box(Vector3.ZERO, Vector3(0.158, 0.02, 0.168), [GOLD, EMBER, GOLD][i])
			f.at()
		else: f.box(Vector3(0, -0.13, 0), Vector3(0.15, 0.27, 0.16), CREAM, 0.94); f.box(Vector3(x * 0.077, -0.12, 0), Vector3(0.014, 0.25, 0.04), GOLD); f.box(Vector3(0, -0.235, 0), Vector3(0.185, 0.07, 0.195), TONE, 0.88); f.box(Vector3(0, -0.27, 0), Vector3(0.19, 0.018, 0.2), GOLD)
		f.box(Vector3(0, -0.325, 0), Vector3(0.125, 0.13, 0.145), skin); f.box(Vector3(0.03, -0.335, -0.075), Vector3(0.036, 0.032, 0.02), GOLD); f.box(Vector3(-0.03, -0.335, -0.075), Vector3(0.032, 0.032, 0.02), UP); for i in 3: f.box(Vector3((i - 1) * 0.04, -0.378, -0.072), Vector3(0.026, 0.03, 0.012), EMBER)

static func _tongue(k: Mk, p: Vector3, wide: float, high: float, c: Color, out: Vector3, lean := 0.0) -> void:
	## One flame on something flat: p is the middle of its foot.
	var s := Vector3.UP.cross(out).normalized(); three(k, p - s * wide * 0.5, p + s * wide * 0.5, p + Vector3.UP * high + s * lean, c, out)
static func _blaze(k: Mk, y: float, x: float, z: float, tall: float, seed: int) -> void:
	## Fire all round a leg that is 2 x wide and 2 z deep, from y up: red, and yellow in front of it.
	for j in 4:
		var out: Vector3 = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][j]; var far := z if j < 2 else x; var wide := (x if j < 2 else z) * 2.0; var side := Vector3.UP.cross(out)
		for i in 3: var q := (i - 1) * wide / 3.0; _tongue(k, out * (far + 0.003) + side * q + Vector3.UP * y, wide * 0.42, tall * [0.58, 1.0, 0.7][(i + j + seed) % 3], EMBER, out, 0.012); _tongue(k, out * (far + 0.007) + side * q + Vector3.UP * (y - 0.07), wide * 0.3, tall * [0.54, 0.79, 0.62][(i + j + seed) % 3], GOLD, out, 0.01)
func _below() -> void:
	for s in ["l", "r"]:      # trousers on fire, from below, and one leg more than the other
		var t: Mk = m["leg" + s]; var f: Mk = m["shin" + s]; var hot: bool = s == "l"; t.box(Vector3(0, -0.2, 0), Vector3(0.165, 0.42, 0.18), PLUM, 1.18); f.box(Vector3(0, -0.18, 0), Vector3(0.158, 0.36, 0.174), EMBER if hot else PLUM.darkened(0.12))
		if hot: _blaze(t, -0.4, 0.086, 0.094, 0.27, 1); _blaze(f, -0.24, 0.079, 0.087, 0.34, 0); t.box(Vector3(0, -0.405, 0), Vector3(0.172, 0.03, 0.188), EMBER)
		else: _blaze(f, -0.27, 0.079, 0.087, 0.26, 2)
		f.box(Vector3(0, -0.31, 0), Vector3(0.178, 0.1, 0.195), EMBER); f.box(Vector3(0, -0.40, -0.05), Vector3(0.2, 0.13, 0.34), CREAM); f.box(Vector3(0, -0.45, -0.05), Vector3(0.215, 0.05, 0.365), G())
		f.box(Vector3(0, -0.365, 0.03), Vector3(0.215, 0.07, 0.2), EMBER); f.box(Vector3(0, -0.395, -0.19), Vector3(0.208, 0.08, 0.07), EMBER); f.box(Vector3(0, -0.342, -0.05), Vector3(0.15, 0.04, 0.2), TONE); for i in 3: f.box(Vector3(0, -0.322 - i * 0.004, -0.06 - i * 0.045), Vector3(0.17, 0.02, 0.024), UP)
		for x in [-1.0, 1.0]: _tongue(f, Vector3(x * 0.1085, -0.42, 0.02), 0.13, 0.09, GOLD, Vector3(x, 0, 0), 0.03)
	if not early: for i in 4: m.shinl.at(Vector3(-0.075 + i * 0.05, -0.38 - 0.02 * (i % 2), -0.226), Vector3(0, 0, PI)); m.shinl.box(Vector3.ZERO, Vector3(0.036, 0.05, 0.012), PLUM, 0.1)      # he has tried the shoe, too
	m.shinl.at(); var b: Mk = m.body; b.box(Vector3(0, 0.085, 0), Vector3(0.405, 0.065, 0.29), Color("6a3a24")); b.at(Vector3(0, 0.085, -0.155), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.06, 0.06, 0.03, GOLD, 10); b.cyl(Vector3(0, -0.012, 0), 0.038, 0.038, 0.022, G(), 8); b.at()
	# money on a chain, from the buckle to the hip, twice
	var c := Mk.new()
	for r in 2: for i in 6 + r: var u := (i + 0.4) / (6.0 + r); var a := u * 1.65; c.at(Vector3(sin(a) * 0.3, -sin(u * PI) * (0.08 + 0.085 * r) - 0.01 - u * 0.03, -cos(a) * 0.235), Vector3(0, -a, 0)); c.xf.basis = c.xf.basis * Basis(Vector3.RIGHT, PI * 0.5); c.cyl(Vector3.ZERO, 0.035, 0.035, 0.014, GOLD if (i + r) % 2 else Color("e89a1e"), 6)
	c.at(); knee("coins", c, Vector3(0, 0.075, 0), "r", {"much": 0.42})
	if early: return
	# lunch on the other. He may only chew it
	var h := Mk.new(); h.cyl(Vector3(0, -0.03, 0), 0.006, 0.006, 0.07, INK, 4); h.ball(Vector3(0, -0.12, 0.01), Vector3(0.055, 0.062, 0.085), Color("f4ead8"), 7, 5, 0.1); h.box(Vector3(0, -0.1, -0.085), Vector3(0.05, 0.06, 0.05), Color("4a3a40")); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.034, -0.082, -0.08), Vector3(0.03, 0.014, 0.02), Color("4a3a40")); for z in [-0.03, 0.05]: h.box(Vector3(s * 0.025, -0.19, z), Vector3(0.018, 0.04, 0.018), Color("4a3a40"))
	h.box(Vector3(-0.026, -0.092, -0.1), Vector3(0.008, 0.016, 0.014), Color.WHITE); h.ball(Vector3(0, -0.065, -0.07), Vector3.ONE * 0.026, Color("f4ead8"), 6, 4); h.box(Vector3(-0.056, -0.13, 0.03), Vector3(0.012, 0.04, 0.045), UP)
	hang("sheep", h, Vector3(-0.3, -0.04, -0.06), "body", {"free": 0.1, "lift": 0.8, "soft": 1.3})

static func _hose(k: Mk, way: Array, r: Array) -> void:
	## A tail, round, red above and sand below.
	var l := []; var n := way.size()
	for i in n: var t: Vector3 = ((way[mini(i + 1, n - 1)] as Vector3) - way[maxi(i - 1, 0)]).normalized(); var x := t.cross(Vector3.UP).normalized(); var y := x.cross(t); l.append(range(7).map(func(j): var a: float = (j + 0.5) * TAU / 7.0 - PI * 0.5; return way[i] + (x * cos(a) + y * sin(a)) * float(r[i])))
	for i in n - 1: for j in 7: var q: int = (j + 1) % 7; four(k, l[i][j], l[i][q], l[i + 1][q], l[i + 1][j], Color("dca04a") if j == 6 or j == 0 else EMBER if j % 2 else EMBER.lightened(0.05), ((l[i][j] as Vector3) + l[i][q]) * 0.5 - way[i])
func _dragonish() -> void:
	var b: Mk = m.body
	for r in 2: for i in 10 - r:      # a collar out of what he sheds
		var a := (i - (9 - r) * 0.5) * 0.43; var u := Vector3(sin(a), 0, cos(a)); var p := Vector3(0, 0.632 - r * 0.02, 0.02) + Vector3(u.x * 0.17, 0, u.z * 0.14) * (1.0 + 0.3 * r); var hi := p + u * (0.13 - 0.02 * r) + Vector3.UP * (0.012 - 0.03 * r)
		lock(b, [p, p.lerp(hi, 0.5) + Vector3.UP * 0.02, hi], [0.12, 0.13, 0.0], 0.03, EMBER if (i + r) % 2 else EMBER.darkened(0.2), u * 0.4 + Vector3.UP)
	# the left half of an egg, on the right
	b.box(Vector3(0.28, 0.58, 0), Vector3(0.16, 0.12, 0.34), CREAM, 0.9); b.at(Vector3(0.375, 0.605, 0.0), Vector3(0, 0.3, -0.3)); var pts := []
	for j in 4: for i in 10: var t := j * 0.5; var a := i * TAU / 10.0; var d := 0.045 * (1.0 if i % 2 else -1.0) if j == 3 else 0.0; pts.append(Vector3(sin(t) * cos(a) * 0.235, cos(t) * 0.235 - 0.05 - d, sin(t) * sin(a) * 0.255))
	for j in 3: for i in 10: var q := [pts[j * 10 + i], pts[j * 10 + (i + 1) % 10], pts[j * 10 + 10 + (i + 1) % 10], pts[j * 10 + 10 + i]]; var o: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25 + Vector3.UP * 0.05; four(b, q[0], q[1], q[2], q[3], [SHELL, SHELL.darkened(0.06)][(i + j) % 2], o); four(b, q[0] * 0.94, q[1] * 0.94, q[2] * 0.94, q[3] * 0.94, Color("ffe6b8"), -o)
	for q in [[0.5, 0.4, 0.05], [1.0, 2.4, 0.046], [1.0, 5.0, 0.056], [0.7, 3.9, 0.04], [1.25, 0.4, 0.05], [1.3, 5.9, 0.034]]: var n := Vector3(sin(q[0]) * cos(q[1]), cos(q[0]), sin(q[0]) * sin(q[1])); b.ball(Vector3(n.x * 0.235, n.y * 0.235 - 0.05, n.z * 0.255), Vector3.ONE * q[2] * 0.8, GOLD, 5, 3)
	b.at()
	# and a tail, because he has one
	var t := Mk.new(); _hose(t, [Vector3(0.02, 0.03, -0.07), Vector3(0.0, -0.02, 0.03), Vector3(-0.03, -0.08, 0.13), Vector3(-0.1, -0.11, 0.22)], [0.085, 0.092, 0.085, 0.076])
	for i in 2: t.at(Vector3(-0.006 - i * 0.035, 0.075 - i * 0.07, 0.05 + i * 0.1), Vector3(0.5, -0.3 * i, 0)); t.box(Vector3.ZERO, Vector3(0.032, 0.1, 0.085), GOLD, 0.15)
	beat("tail", t, Vector3(-0.02, 0.02, 0.17), "body", {"axis": Vector3.UP, "by": 0.25, "hz": 4.0, "run": 0.8})
	var e := Mk.new(); _hose(e, [Vector3.ZERO, Vector3(-0.13, 0.0, 0.1), Vector3(-0.28, 0.06, 0.13), Vector3(-0.39, 0.18, 0.1), Vector3(-0.42, 0.3, 0.05)], [0.076, 0.07, 0.058, 0.044, 0.028])
	for q in [[-0.07, 0.075, 0.06, 0.1, 1.0], [-0.19, 0.095, 0.12, 0.3, 0.9], [-0.3, 0.135, 0.125, 0.7, 0.8], [-0.365, 0.215, 0.095, 1.1, 0.62]]: e.at(Vector3(q[0], q[1], q[2]), Vector3(0, 0, q[3])); e.box(Vector3.ZERO, Vector3(0.085, 0.085, 0.03) * float(q[4]), GOLD, 0.15)
	e.at(); for q in [[0.22, TIP, 0.14, 0.0], [0.14, Color(1, 1, 1, 0), 0.08, -0.012]]: for x in 2: lock(e, [Vector3(-0.42, 0.27, 0.05), Vector3(-0.425, 0.27 + q[0] * 0.42, 0.05), Vector3(-0.4, 0.27 + q[0], 0.04)], [0.05, q[2], 0.0], 0.05 if q[2] > 0.1 else 0.065, q[1], Vector3(1, 0, 0) if x else Vector3(0, 0, 1))
	beat("tail2", e, Vector3(-0.1, -0.11, 0.21), "tail", {"axis": Vector3(0.3, 1, 0).normalized(), "by": 0.3, "hz": 4.0, "ph": -0.9, "run": 0.8})

func _cape() -> void:
	## It has seen nine hundred roads, and been slept under on most of them.
	var b: Mk = m.body; var deep := CAPE.darkened(0.2)
	for s in [-1.0, 1.0]:
		b.at(Vector3(s * 0.335, 0.655, 0.03), Vector3(0, 0, s * 0.24)); b.box(Vector3.ZERO, Vector3(0.36, 0.09, 0.45), CAPE, 0.84); b.box(Vector3(s * 0.01, -0.045, 0), Vector3(0.38, 0.035, 0.47), GOLD); b.at(Vector3(s * 0.19, 0.63, -0.17), Vector3(0.35, 0, s * 0.5)); b.box(Vector3.ZERO, Vector3(0.24, 0.12, 0.05), deep); b.at()
		var c := Mk.new(); 
		for i in 4:      # in folds, and it ends where the stove does
			var u := i / 4.0; var v := (i + 1) / 4.0; var z := [0.0, 0.05, -0.01, 0.04, -0.03]; var p := [Vector3(s * 0.26 * u, 0, z[i] * 0.3), Vector3(s * 0.26 * v, 0, z[i + 1] * 0.3), Vector3(s * (0.02 + 0.4 * v), -0.7 + 0.03 * v, z[i + 1]), Vector3(s * (0.02 + 0.4 * u), -0.7 + 0.03 * u, z[i])]; var e := Vector3(0, 0.045, 0)
			for o in [Vector3.BACK, Vector3.FORWARD]: var d: Vector3 = o * 0.012; four(c, p[0] + d, p[1] + d, p[2] + d, p[3] + d, (CAPE if i % 2 else CAPE.darkened(0.14)) if o.z > 0.0 else deep, o); four(c, p[3] + e + d * 1.5, p[2] + e + d * 1.5, p[2] + d * 1.5, p[3] + d * 1.5, GOLD, o)
			if i == 3: four(c, p[1] + Vector3(0, 0, 0.012), p[1] - Vector3(0, 0, 0.012), p[2] - Vector3(0, 0, 0.012), p[2] + Vector3(0, 0, 0.012), GOLD, Vector3(s, 0, 0))
		c.at(Vector3(s * 0.26, -0.5, 0.045), Vector3(0, 0, s * 0.2)); c.box(Vector3.ZERO, Vector3(0.14, 0.13, 0.014), [UP, SAND][int(s > 0.0)]); for i in 3: c.box(Vector3(-0.05 + i * 0.05, 0.07, 0.004), Vector3(0.012, 0.035, 0.016), WHITE)
		c.at(); hang("cape" + ("l" if s < 0 else "r"), c, Vector3(s * 0.22, 0.64, 0.235), "body", {"turn": Vector3(-0.1, s * -0.25, s * 0.1), "lift": 0.75, "free": 0.03, "side": 0.4})
	for i in 7: var a := (i - 3) * 0.55; var u := Vector3(sin(a), 0, cos(a)); var p := Vector3(u.x * 0.24, 0.58 if absi(i - 3) < 2 else 0.63, u.z * 0.22 + 0.04); lock(b, [p, p + u * 0.07 + Vector3.UP * 0.1, p + u * 0.13 + Vector3.UP * 0.12], [0.24, 0.24, 0.2], 0.05, CAPE if i % 2 else deep, u)
	b.at(Vector3(0, 0.625, -0.215), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.055, 0.055, 0.03, GOLD, 8); b.cyl(Vector3(0, -0.018, 0), 0.03, 0.03, 0.014, EMBER, 6); b.at()
func _stove() -> void:
	## A stove to carry, and in it the company.
	var b: Mk = m.body; var brass := Color("b87a34"); var dark := Color("4e3230")
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.235, 0.3, -0.176), Vector3(0.05, 0.56, 0.02), dark); b.box(Vector3(s * 0.235, 0.16, -0.184), Vector3(0.07, 0.05, 0.02), brass)
	b.box(Vector3(0, 0.25, 0.2), Vector3(0.44, 0.5, 0.05), dark); b.box(Vector3(0, 0.0, 0.43), Vector3(0.58, 0.15, 0.44), brass, 0.92); b.box(Vector3(0, -0.08, 0.43), Vector3(0.5, 0.04, 0.38), dark)
	for i in 4: b.box(Vector3(-0.165 + i * 0.11, 0.0, 0.648), Vector3(0.07, 0.07, 0.014), G())
	for s in [-1.0, 1.0]: for i in 3: b.box(Vector3(s * 0.285, 0.0, 0.31 + i * 0.12), Vector3(0.014, 0.07, 0.07), G())
	b.cyl(Vector3(0, 0.16, 0.43), 0.21, 0.2, 0.18, EMBER.darkened(0.15), 8); b.cyl(Vector3(0.03, 0.28, 0.43), 0.2, 0.17, 0.08, CREAM.darkened(0.1), 8)      # it sits on all her jumpers
	b.at(Vector3(0, 0.3, 0.43)); b.torus(Vector3.ZERO, 0.265, 0.018, brass, 10, 3); b.at(); for i in 4: var a := (i + 0.5) * PI * 0.5; b.box(Vector3(cos(a) * 0.262, 0.19, 0.43 + sin(a) * 0.262), Vector3(0.028, 0.24, 0.028), brass)
	var l := [Vector3(0.3, 0.0, 0.36), Vector3(0.5, 0.1, 0.4), Vector3(0.5, 0.42, 0.4), Vector3(0.63, 0.58, 0.4), Vector3(0.63, 0.9, 0.4)]; for i in 4: rod(b, l[i], l[i + 1], 0.045, dark if i == 0 else brass, 7)
	for q in [l[2], l[3]]: b.ball(q, Vector3.ONE * 0.055, dark, 6, 4)
	b.cyl(Vector3(0.63, 0.93, 0.4), 0.03, 0.03, 0.06, dark, 5); b.cyl(Vector3(0.63, 0.99, 0.4), 0.13, 0.0, 0.085, Color("8a4a2c"), 7)
	# his bottle, for the day he comes out
	b.cyl(Vector3(-0.33, 0.1, 0.4), 0.05, 0.05, 0.17, Color("f4ead8"), 6); b.cyl(Vector3(-0.33, 0.2, 0.4), 0.055, 0.055, 0.035, UP, 6); b.cyl(Vector3(-0.33, 0.24, 0.4), 0.03, 0.012, 0.05, PINK, 6); b.box(Vector3(-0.33, 0.07, 0.4), Vector3(0.11, 0.04, 0.11), dark)
	var e := Mk.new(); e.ball(Vector3(0, 0.2, 0), Vector3(0.225, 0.275, 0.21), SHELL, 9, 6); for q in [[1.1, 0.3, 0.05], [1.5, 2.7, 0.055], [1.9, 0.9, 0.045], [1.0, 3.5, 0.04], [1.75, 2.0, 0.04], [1.3, 5.2, 0.05], [1.8, 4.2, 0.05]]: var n := Vector3(sin(q[0]) * cos(q[1]) * 0.222, cos(q[0]) * 0.27 + 0.2, sin(q[0]) * sin(q[1]) * 0.207); e.ball(n, Vector3.ONE * q[2] * 0.8, GOLD, 5, 3)
	var z := 0.2; var w := [[-0.14, 0.24], [-0.1, 0.3], [-0.06, 0.255], [-0.01, 0.31], [0.04, 0.26], [0.09, 0.305], [0.14, 0.25], [0.1, 0.18], [0.05, 0.215], [0.0, 0.165], [-0.05, 0.21], [-0.1, 0.175]]; var pts := PackedVector2Array(); for q in w: pts.append(Vector2(q[0], q[1] - 0.235))
	slab(e, pts, Vector3(0, 0.235, z), Vector3.ZERO, 0.04, Color("2a1420")); for s in [-1.0, 1.0]: e.at(Vector3(s * 0.055, 0.237, z + 0.022), Vector3(0, 0, s * 0.2)); e.box(Vector3.ZERO, Vector3(0.066, 0.066, 0.012), G()); e.box(Vector3(0, 0, 0.004), Vector3(0.014, 0.058, 0.012), Color("2a1420"))
	e.at(); for q in [[0.14, 0.25, 0.2, 0.2], [-0.14, 0.24, -0.2, 0.19], [0.0, 0.165, 0.03, 0.06]]: lock(e, [Vector3(q[0], q[1], z - 0.005), Vector3((q[0] + q[2]) * 0.5 + 0.02, (q[1] + q[3]) * 0.5 - 0.02, z - 0.015), Vector3(q[2], q[3], z - 0.055)], [0.03, 0.022, 0.0], 0.03, Color("2a1420"), Vector3(0, 0, 1))
	e.at(Vector3(0, 0.0, 0)); e.cyl(Vector3(0, 0.385, 0), 0.205, 0.17, 0.055, CREAM, 10); e.cyl(Vector3(0, 0.45, 0), 0.165, 0.1, 0.08, UP, 9); _lick(e, [Vector3(-0.05, 0.45, 0), Vector3(0.04, 0.56, -0.02), Vector3(0.18, 0.58, -0.07), Vector3(0.29, 0.5, -0.11), Vector3(0.33, 0.38, -0.12)], 0.2, UP, Vector3(0.1, 0.3, 0), Vector3.ZERO, [1.0, 0.95, 0.75], UP.darkened(0.15), 0.9); e.ball(Vector3(0.325, 0.4, -0.12), Vector3.ONE * 0.068, CREAM, 6, 4)      # she knitted it in March
	beat("egg", e, Vector3(0.07, 0.31, 0.43), "body", {"turn": Vector3(0, 0, -0.2), "axis": Vector3(0, 0, 1), "by": 0.07, "hz": 6.5, "run": 1.0})
	var p := Mk.new(); for q in [[0.0, 0.0, 0.085], [-0.05, 0.17, 0.066], [0.03, 0.31, 0.044]]: p.ball(Vector3(q[0], q[1], 0), Vector3.ONE * q[2], Color("e8a890"), 6, 3)
	float_("puff", p, Vector3(0.74, 1.14, 0.48), "body", {"bob": 0.03, "hz": 2.2})
