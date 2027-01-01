extends Guise
## LUCIA. Always the same girl: a chestnut bob that flips outwards, one lock that will not stay down, big earnest eyes with a mole under the left one, a pencil
## in the loop behind her ear, and a badge with her name on it. With every promotion she loses some of it, a letter of her name too, and then she comes back.
## Her eyes go the same way: amber, then hazel, then red, then ice with one warm grain left in it, and at the end amber again.

const CREAM := Color("f6e6c8"); const NOTE := Color("ffd23f"); const ROSE := Color("e8788c"); const MINT := Color("6fc9a4"); const CORAL := Color("e0503f"); const WOOD := Color("9a6840"); const COFFEE := Color("7a4a2c"); const STEEL := Color("8e98b0")
var hair := Color("643c2a"); var tip := Color("b8763f")

func wear() -> void:
	skin = Color("fbd3b8"); skull(); m.head.box(Vector3(-0.072, 0.108, -0.2), Vector3(0.017, 0.017, 0.012), Color("6b3a2c"))
	match form:
		"2": _lead()
		"3": _director()
		"4": _vice()
		"5": _herself()
		_: _intern()

# ------------------------------------------------------------------ cloth and round things
static func lathe(k: Mk, rows: Array, seg := 12, square := 0.6) -> void:
	## Something round, or nearly: [how high, how wide, how deep, colour, how far back] from the bottom up. square: 0 is round, 1 a box.
	var l := []
	for q in rows:
		var r := []; for i in seg: var a := (i + 0.5) * TAU / seg; var u := Vector3(cos(a), 0, sin(a)); var f := lerpf(1.0, 1.0 / maxf(absf(u.x), absf(u.z)), square) * 0.5; r.append(Vector3(u.x * f * q[1], q[0], u.z * f * q[2] + (q[4] if q.size() > 4 else 0.0)))
		l.append(r)
	for j in rows.size() - 1: for i in seg: var n := (i + 1) % seg; var out: Vector3 = l[j][i] + l[j][n] + l[j + 1][i] + l[j + 1][n]; four(k, l[j][i], l[j][n], l[j + 1][n], l[j + 1][i], rows[j][3], Vector3(out.x, 0, out.z))
	for e in [0, rows.size() - 1]: var mid := Vector3(0, rows[e][0], rows[e][4] if rows[e].size() > 4 else 0.0); for i in seg: three(k, mid, l[e][i], l[e][(i + 1) % seg], rows[e][3], Vector3.UP if e else Vector3.DOWN)
static func cloth(k: Mk, line: Array, rows: Array, cols: Array, lining: Color, s := 1.0, p := Vector3.ZERO) -> void:
	## Half a coat: line is how it goes around her as seen from above, rows are [how high, how much wider, how much deeper, a colour of its own] from the top down
	## (how high may be one for each corner), cols are the colours along the line. s: -1 is her left.
	var spot := func(i: int, q: Array, deep: float) -> Vector3: var a: Vector2 = line[i]; var y: float = q[0][i] if q[0] is Array else q[0]; var v := Vector3(a.x * q[1], 0, a.y * q[2]); return (v - v.normalized() * deep + Vector3(0, y, 0)) * Vector3(s, 1, 1) + p
	for j in rows.size() - 1: for i in line.size() - 1:
		var a: Vector2 = line[i]; var b: Vector2 = line[i + 1]; var n := Vector2(b.y - a.y, a.x - b.x); n = n if n.dot(a + b) > 0.0 else -n; var out := Vector3(n.x * s, 0, n.y); var c: Color = rows[j][3] if rows[j].size() > 3 else cols[i % cols.size()]
		four(k, spot.call(i, rows[j], 0.0), spot.call(i + 1, rows[j], 0.0), spot.call(i + 1, rows[j + 1], 0.0), spot.call(i, rows[j + 1], 0.0), c, out); four(k, spot.call(i, rows[j], 0.014), spot.call(i + 1, rows[j], 0.014), spot.call(i + 1, rows[j + 1], 0.014), spot.call(i, rows[j + 1], 0.014), lining, -out)
		if j == rows.size() - 2: four(k, spot.call(i, rows[j + 1], 0.0), spot.call(i + 1, rows[j + 1], 0.0), spot.call(i + 1, rows[j + 1], 0.014), spot.call(i, rows[j + 1], 0.014), c, Vector3.DOWN)
func piece(name: String) -> Mk:
	for q in extra: if q[0] == name: return q[1]
	return null

# ------------------------------------------------------------------ her eyes
# ------------------------------------------------------------------ what never changes
static func rim(a: float, r: float, y: float) -> Vector3:
	## On a rounded square around the head. a: 0 is behind, + is her right.
	var u := Vector3(sin(a), 0, cos(a)); return u * r * lerpf(1.0, 1.0 / maxf(absf(u.x), absf(u.z)), 0.62) + Vector3(0, y, 0.02 + 0.035 * maxf(u.z, 0.0))
func crown(c := hair, y := 0.0) -> void:
	## The top of her head, round like a bun in a bakery.
	lathe(m.head, [[0.33, 0.45, 0.445, c.darkened(0.08), 0.02], [0.43, 0.455, 0.45, c, 0.02], [0.495 + y, 0.425, 0.42, c.lightened(0.03), 0.02], [0.54 + y, 0.33, 0.32, c.lightened(0.06), 0.02], [0.56 + y, 0.17, 0.17, c, 0.02]], 16, 0.7)
func flips(from: float, to: float, n: int, low := 0.05, far := 0.13, wide := 0.16, c := hair, up := 0.06, top := 0.5, behind := 1.0) -> void:
	## Locks side by side, from the crown of her head down, each one turned outwards at the end. Every third one has the sun in it.
	for i in n:
		var a := lerpf(from, to, i / maxf(n - 1, 1)); var u := rim(a, 1.0, 0.0) * Vector3(1, 0, 1); u = u.normalized(); var k := 0.016 * (i % 2); var d := 0.024 * sin(i * 2.3); var far2 := far * lerpf(1.0, behind, clampf(u.z * 1.6, 0.0, 1.0)); var col := c.lerp(tip, 0.28) if i % 3 == 1 else c if i % 2 else c.darkened(0.1)
		lock(m.head, [rim(a, 0.09, top + 0.066), rim(a, 0.185 + k, top + 0.018), rim(a, 0.232 + k, lerpf(top, low, 0.25)), rim(a, 0.242 + k, low + 0.085 + d), rim(a, 0.252 + far2 * 0.25, low + d), rim(a, 0.25 + far2 * 0.72, low + 0.005 + d), rim(a, 0.25 + far2, low + up + d)], [wide * 0.3, wide * 0.8, wide * 1.05, wide * 1.05, wide * 0.95, wide * 0.62, 0.0], 0.055, col, u * 0.8 + Vector3.UP, tip)
func cheeks(low := 0.07, out := 0.1, c := hair) -> void:
	## The two long locks that frame her face, so that no temple is bare.
	for s in [-1.0, 1.0]: lock(m.head, [Vector3(s * 0.17, 0.5, -0.13), Vector3(s * 0.235, 0.38, -0.17), Vector3(s * 0.24, 0.22, -0.18), Vector3(s * 0.232, low + 0.05, -0.185), Vector3(s * (0.245 + out * 0.4), low - 0.02, -0.19), Vector3(s * (0.245 + out), low + 0.03, -0.18)], [0.08, 0.11, 0.1, 0.085, 0.055, 0.0], 0.055, c.lightened(0.04), Vector3(s, 0.25, -0.55), tip)
func cowlick(s := 1.0, to := Vector3(0.14, 0.13, 0.0), c := hair, t := tip, at := Vector3(0.02, 0.545, 0.0), by := 0.13) -> void:
	## It gets up again whatever she does. On each floor of the building a little less.
	var k := Mk.new(); lock(k, [Vector3(0.01, -0.03, 0.02), Vector3(-0.045, 0.09, 0.0) * s, Vector3(-0.03, 0.2, 0.0) * s, Vector3(0.055, 0.245, 0.0) * s, to * s], [0.06 * s, 0.1 * s, 0.11 * s, 0.085 * s, 0.0], 0.05 * s, c, Vector3(0.3, 0.1, -1), t)
	lock(k, [Vector3(0.02, -0.03, 0.0), Vector3(0.05, 0.07, 0.02) * s, Vector3(0.12, 0.1, 0.03) * s], [0.06 * s, 0.055 * s, 0.0], 0.04 * s, c, Vector3(0.3, 0.1, -1), t); beat("cowlick", k, at, "head", {"by": by, "hz": 2.3, "run": 1.4})
func ear(s := -1.0) -> void:
	## The hair is tucked behind it.
	var l := PackedVector2Array([Vector2(-0.006, -0.062), Vector2(0.02, -0.05), Vector2(0.03, -0.01), Vector2(0.05, 0.02), Vector2(0.046, 0.05), Vector2(0.018, 0.066), Vector2(-0.02, 0.058), Vector2(-0.036, 0.02), Vector2(-0.028, -0.03)]); if s > 0.0: for i in l.size(): l[i].x *= -1.0
	slab(m.head, l, Vector3(s * 0.276, 0.232, -0.05), Vector3(0, -PI * 0.5 - s * 0.25, 0), 0.04, skin); for i in l.size(): l[i] = l[i] * 0.58 + Vector2(0, 0.006)
	slab(m.head, l, Vector3(s * 0.294, 0.232, -0.054), Vector3(0, -PI * 0.5 - s * 0.25, 0), 0.01, skin.lerp(CORAL, 0.3))
func brow(c: Color, worry := 0.0, y := 0.35, one := 0.0, z := -0.252, wide := 0.1) -> void:
	## Drawn over the fringe, so that one can always see what she thinks. worry: + the inner ends go up, - they go down. one: so much higher is the left one.
	for s: float in [-1.0, 1.0]: var at := Vector3(s * 0.1, y + (one if s < 0.0 else 0.0), z); var d := Vector3(wide * 0.5, 0, 0) * s; var up := Vector3(0, worry * 0.5 * wide, 0); lock(m.head, [at - d + up, at + Vector3(0, 0.008, -0.002), at + d - up + Vector3(0, 0, 0.012)], [0.016, 0.02, 0.006], 0.012, c, Vector3(0, 0, -1))
func pencil(loop := Color("5b3a34")) -> void:
	## Behind her left ear, in a loop she has sewn for it. Its point looks over her shoulder at whatever she is going to write down.
	var h: Mk = m.head; ear(); stick(h, Vector3(-0.268, 0.262, 0.17), Vector3(-0.335, 0.428, -0.3), 0.023); h.xf = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-0.067, 0.166, -0.47).normalized())), Vector3(-0.285, 0.306, 0.045)); h.cyl(Vector3.ZERO, 0.034, 0.034, 0.045, loop, 7); h.at()

static func stick(h: Mk, a: Vector3, b: Vector3, r := 0.019) -> void:
	## A pencil from its rubber at a to its point at b.
	var d := (b - a).normalized(); rod(h, a, a + d * 0.035, r, ROSE, 6); rod(h, a + d * 0.035, a + d * 0.055, r * 1.08, Color("b9c2d4"), 6); rod(h, a + d * 0.055, b - d * 0.05, r, Color("f0b429"), 6)
	h.xf = Transform3D(Basis(Quaternion(Vector3.UP, d)), b - d * 0.025); h.cyl(Vector3.ZERO, r, r * 0.3, 0.05, Color("f0cfa0"), 6); h.cyl(Vector3(0, 0.03, 0), r * 0.34, 0.0, 0.02, INK, 5); h.at()
func badge(w: String, band: Color, card: Color, ink: Color, p := Vector3(0, 0.345, -0.2), px := 0.0098, photo := true) -> Mk:
	## Around her neck, with her name on it as long as they let her have one.
	for s in [-1.0, 1.0]: lock(m.body, [Vector3(s * 0.13, 0.63, -0.1), Vector3(s * 0.115, 0.56, p.z + 0.008), Vector3(s * 0.01, p.y, p.z)], [0.03, 0.03, 0.03], 0.014, band, Vector3(0, 0.1, -1))
	var k := Mk.new(); k.box(Vector3(0, -0.012, 0), Vector3(0.03, 0.04, 0.02), STEEL); k.box(Vector3(0, -0.1, 0), Vector3(0.215, 0.145, 0.014), card); k.box(Vector3(0, -0.042, -0.002), Vector3(0.215, 0.03, 0.016), band); word(k, w, Vector3(0, -0.142 if photo else -0.11, -0.009), px, ink)
	if photo: k.box(Vector3(0, -0.088, -0.006), Vector3(0.05, 0.045, 0.01), skin); k.box(Vector3(0, -0.068, -0.008), Vector3(0.066, 0.022, 0.012), hair); for s in [-1.0, 1.0]: k.box(Vector3(s * 0.03, -0.082, -0.008), Vector3(0.014, 0.05, 0.012), hair)
	hang("badge", k, p, "body", {"front": true, "free": 0.05, "soft": 1.5}); return k
static func note(k: Mk, p: Vector3, turn: Vector3, c := NOTE, s := 0.1, lines := 2) -> void:
	## A sticky note in her handwriting: glued at the top, curling up below. Its front looks to -z.
	k.at(p, turn); k.box(Vector3(0, s * 0.2, 0), Vector3(s, s * 0.6, 0.01), c); k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(0.45, 0, 0)), Vector3(0, -s * 0.1, 0)); k.box(Vector3(0, -s * 0.2, 0), Vector3(s, s * 0.42, 0.01), c.lightened(0.15)); k.at(p, turn)
	for i in lines: k.box(Vector3(-s * 0.06 * i, s * (0.32 - 0.2 * i), -0.007), Vector3(s * (0.66 - 0.16 * i), s * 0.07, 0.004), Color("5a4a6a"))
	k.at()
static func cup(k: Mk, y: float, c: Color, sleeve: Color, lid := Color("f4ead8")) -> void: k.cyl(Vector3(0, y + 0.065, 0), 0.062, 0.084, 0.13, c, 8); k.cyl(Vector3(0, y + 0.062, 0), 0.075, 0.084, 0.06, sleeve, 8); k.cyl(Vector3(0, y + 0.138, 0), 0.092, 0.08, 0.022, lid, 8)

# ------------------------------------------------------------------ 1, the intern
func _intern() -> void:
	glow = Color("a8641e"); high = 2.8; var b: Mk = m.body; var coat := Color("c48d36"); var side := Color("a8742c"); var dark := Color("7c4a24"); var plum := Color("4a3a5c"); var old := Color("d9c49a")
	gaze({"tilt": -0.12, "y": 0.212, "tall": 0.176}); brow(hair.darkened(0.45), 0.62, 0.352); blush(); mouth("oh")
	crown(); nape(hair.darkened(0.12), 0.06, 0.09); sides(hair, 0.07, -0.15, 0.045); flips(-1.9, 1.9, 9); cheeks(); cowlick(); pencil()
	fringe(hair.lightened(0.05), [[0.15, 0.2, 0.25, 0.12], [0.07, 0.13, 0.305, 0.13], [-0.03, 0.03, 0.33, 0.12], [-0.08, -0.1, 0.285, 0.14], [-0.17, -0.2, 0.255, 0.11]], 0.45, hair.lerp(tip, 0.6))
	# a blazer for somebody two sizes bigger, and every button one hole too high
	torso(CREAM, plum, 0.9, 0.5); skirt(0.02, 0.36, 0.27, 0.42, CREAM.darkened(0.04), old, 16, 0.72)
	var line := [Vector2(0.06, -0.25), Vector2(0.235, -0.252), Vector2(0.345, -0.15), Vector2(0.345, 0.16), Vector2(0.24, 0.265), Vector2(0.0, 0.27)]; var cols := [coat, side, side.darkened(0.08), side, coat.darkened(0.08)]
	for s in [-1.0, 1.0]:
		var low := 0.06 if s < 0.0 else 0.0; var q := "l" if s < 0.0 else "r"
		cloth(b, line, [[0.63, 0.66, 0.66], [0.585, 0.87, 0.85], [0.34, 0.97, 0.97], [0.09, 1.0, 1.0]], cols, dark, s); cloth(b, line.slice(2), [[0.09, 1.0, 1.0], [-0.12 - low, 1.06, 1.1], [-0.15 - low, 1.07, 1.11]], cols.slice(2), dark, s)
		var flap := Mk.new(); cloth(flap, line.slice(0, 3), [[0.0, 1.0, 1.0], [-0.21 - low, 1.06, 1.1], [-0.24 - low, 1.07, 1.11]], cols, dark, s); flap.box(Vector3(s * 0.165, -0.03 - low, -0.262), Vector3(0.15, 0.04, 0.016), dark); flap.box(Vector3(s * 0.165, -0.065 - low, -0.27), Vector3(0.13, 0.05, 0.012), side); if s > 0.0: flap.ball(Vector3(0.095, -0.05, -0.27), Vector3(0.024, 0.024, 0.014), CORAL, 6, 4); flap.box(Vector3(0.2, 0.0, -0.265), Vector3(0.018, 0.07, 0.014), Color("5b8fd0"))
		knee("flap" + q, flap, Vector3(0, 0.09, 0), q, {"much": 0.62}); b.at(Vector3(s * 0.125, 0.46, -0.222), Vector3(0.09, 0, s * 0.34)); b.box(Vector3.ZERO, Vector3(0.1, 0.34, 0.02), dark, 1.2); b.at(Vector3(s * 0.185, 0.55, -0.222), Vector3(0.09, 0, s * 0.9)); b.box(Vector3.ZERO, Vector3(0.05, 0.1, 0.022), dark.lightened(0.1))
		b.at(Vector3(s * 0.315, 0.61 - low * 0.8, 0), Vector3(0, 0, -s * (0.16 + low * 3.0))); b.box(Vector3.ZERO, Vector3(0.28, 0.085, 0.37), coat.lightened(0.06), 0.88); b.box(Vector3(s * 0.135, -0.02, 0), Vector3(0.02, 0.07, 0.375), dark); b.at()
	b.box(Vector3(0, 0.62, 0.03), Vector3(0.36, 0.06, 0.3), CREAM); b.ball(Vector3(0.095, 0.13, -0.262), Vector3(0.024, 0.024, 0.014), CORAL, 6, 4)
	arms(coat, coat, CREAM, skin, 1.3, 1.42); legs(plum, plum, Color("7a4a34"), Color("dccaa8")); bow(b, Vector3(0.02, 0.575, -0.235), 0.21, CORAL, Vector3(0, 0, 0.3)); badge("LUCIA", MINT, Color("f7ecd6"), Color("4a5a9a"), Vector3(0, 0.345, -0.262))
	for s in ["l", "r"]:      # cuffs turned up twice, so that her hands come out at all
		var x := -1.0 if s == "l" else 1.0; var f: Mk = m["fore" + s]; f.box(Vector3(0, -0.225, 0), Vector3(0.255, 0.1, 0.27), CREAM, 1.08); f.box(Vector3(0, -0.28, 0), Vector3(0.2, 0.02, 0.21), dark); lathe(f, [[-0.1, 0.16, 0.02, dark, 0.118], [-0.03, 0.17, 0.02, dark, 0.118], [0.03, 0.1, 0.02, dark, 0.118]], 8); m["arm" + s].box(Vector3(x * 0.005, -0.3, 0), Vector3(0.24, 0.02, 0.25), side)
		for i in 3: f.box(Vector3(0, -0.262 + i * 0.034, 0), Vector3(0.258 + i * 0.007, 0.013, 0.273 + i * 0.007), CORAL)
	for s in [-1.0, 1.0]: m["shinl" if s < 0.0 else "shinr"].box(Vector3(0, -0.29 if s < 0.0 else -0.14, 0), Vector3(0.195, 0.07, 0.215), CORAL if s < 0.0 else MINT); m["shinl" if s < 0.0 else "shinr"].box(Vector3(0, -0.235 if s > 0.0 else -0.33, 0), Vector3(0.18, 0.18 if s > 0.0 else 0.06, 0.2), MINT if s > 0.0 else CORAL); bow(m["shinl" if s < 0.0 else "shinr"], Vector3(0, -0.325, -0.16), 0.09, NOTE, Vector3(-PI * 0.5, 0, 0))
	# Tuesday's coffee, on the good skirt
	for q in [[0.1, -0.2, 0.07], [0.15, -0.265, 0.045], [0.065, -0.285, 0.022]]: var a: float = q[0] * 2.5; star(piece("skirtr"), Vector3(q[0], q[1] - 0.02, -0.27 * cos(a) - (-0.2 - q[1]) * 0.32 - 0.006), q[2], COFFEE.lightened(0.12), Vector3(0.31, -a * 0.72, 0), 0.02, 6, 0.8)
	# what she has to remember, on the sleeve where she cannot lose it
	var l: Mk = m.arml; note(l, Vector3(-0.118, -0.07, -0.02), Vector3(0, PI * 0.5, 0.1)); note(l, Vector3(-0.12, -0.2, 0.045), Vector3(0, PI * 0.5, -0.15), ROSE.lightened(0.2), 0.085); note(m.forer, Vector3(0.112, -0.09, 0), Vector3(0, -PI * 0.5, 0.12), MINT.lightened(0.2), 0.09)
	var flap := Mk.new(); note(flap, Vector3(0, -0.05, 0), Vector3(0, PI * 0.5, 0)); hang("memo", flap, Vector3(-0.115, -0.05, 0.0), "forel", {"free": 0.12, "soft": 2.0, "turn": Vector3(0, 0, -0.1)})
	# a frame on her back. Twelve coffees, and one tea for the lady upstairs
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.245, 0.4, -0.222), Vector3(0.06, 0.5, 0.016), plum); b.box(Vector3(s * 0.245, 0.3, -0.232), Vector3(0.085, 0.05, 0.016), STEEL); b.box(Vector3(s * 0.245, 0.662, 0.05), Vector3(0.06, 0.016, 0.52), plum); rod(b, Vector3(s * 0.2, -0.06, 0.3), Vector3(s * 0.2, 0.86, 0.32), 0.022, WOOD); rod(b, Vector3(s * 0.2, 0.0, 0.3), Vector3(s * 0.2, 0.0, 0.62), 0.02, WOOD); rod(b, Vector3(s * 0.2, 0.32, 0.31), Vector3(s * 0.2, 0.01, 0.6), 0.014, WOOD.darkened(0.2))
	b.box(Vector3(0, 0.02, 0.46), Vector3(0.48, 0.03, 0.34), WOOD.lightened(0.08)); b.box(Vector3(0, 0.66, 0.31), Vector3(0.44, 0.05, 0.03), WOOD.lightened(0.08)); b.box(Vector3(0, 0.84, 0.32), Vector3(0.48, 0.06, 0.03), WOOD.lightened(0.08))
	var colors := [CORAL, MINT, Color("5b8fd0"), NOTE, ROSE, Color("8a6ab8"), CREAM]; var on := "body"; var at := Vector3(-0.07, 0.035, 0.47)
	for i in 4:
		var k := Mk.new(); var n := 3 if i == 0 else 2; for j in n: var c: Color = colors[(i * 2 + j + int(i > 0)) % 7]; k.at(Vector3(sin(i * 2.1 + j * 2.6) * 0.016, j * 0.152, cos(i + j * 2.2) * 0.012)); cup(k, 0.0, Color("efe0c4"), c, Color("fff4de") if (i + j) % 3 else COFFEE)
		if i == 3: k.at(); k.cyl(Vector3(0, 0.318, 0), 0.1, 0.11, 0.018, Color("e9e2f4"), 10); k.cyl(Vector3(0, 0.385, 0), 0.06, 0.095, 0.115, Color("d6cdf0"), 10); k.cyl(Vector3(0, 0.444, 0), 0.08, 0.08, 0.01, Color("c9743a"), 8); k.at(Vector3(0.115, 0.39, 0), Vector3(PI * 0.5, 0, 0)); k.torus(Vector3.ZERO, 0.035, 0.012, Color("d6cdf0"), 8, 4); k.at(); k.box(Vector3(-0.05, 0.4, -0.085), Vector3(0.008, 0.09, 0.008), CREAM); k.box(Vector3(-0.05, 0.345, -0.088), Vector3(0.05, 0.05, 0.012), ROSE)
		beat("cups%d" % i, k, at, on, {"by": 0.035, "hz": 2.0, "run": 2.2, "ph": -i * 0.7, "turn": Vector3(-0.03, 0, [0.03, 0.1, 0.02, -0.2][i])}); on = "cups%d" % i; at = Vector3(0, n * 0.152, 0)
	for i in 4: b.at(Vector3(0.11 + i * 0.028, 0.17 - 0.012 * (i % 3), 0.45), Vector3(0, 0, -0.06 * i + 0.05)); b.box(Vector3.ZERO, Vector3(0.018, 0.27, 0.22), [MINT, CORAL, NOTE, Color("5b8fd0")][i]); b.box(Vector3(0, 0.03, 0.005), Vector3(0.012, 0.25, 0.22), CREAM)
	b.at(); b.box(Vector3(0.185, 0.47, 0.34), Vector3(0.21, 0.3, 0.012), Color("f7ecd6")); word(b, "12+1", Vector3(0.185, 0.56, 0.348), 0.0125, Color("4a5a9a"), Vector3.ZERO); word(b, "TEA", Vector3(0.185, 0.4, 0.348), 0.0125, ROSE.darkened(0.15), Vector3.ZERO); b.box(Vector3(0.185, 0.49, 0.347), Vector3(0.17, 0.008, 0.006), STEEL)
# ------------------------------------------------------------------ 2, the team lead
func _lead() -> void:
	glow = Color("3f9a58"); high = 2.6; var b: Mk = m.body; var h: Mk = m.head; var mint := Color("58b48c"); var deep := Color("2c7260"); var navy := Color("37426a"); var board := Color("dfe6ea")
	gaze({"tilt": -0.03, "y": 0.212, "light": [Color("3a2a1c"), Color("5e4420"), Color("6f7a30"), Color("4f9a58"), Color("7cc07c")]}); brow(hair.darkened(0.45), -0.1, 0.35, 0.026); blush(); _lips([[-0.045, 0.006, 0.5], [-0.016, 0.004, -0.55], [0.014, 0.004, 0.55], [0.045, 0.01, 0.35]])
	# half of it up, for the half of the day that is meetings
	crown(); nape(hair.darkened(0.12), 0.06, 0.09); sides(hair, 0.07, -0.15, 0.045); flips(-1.9, 1.9, 9, 0.06, 0.1); cheeks(0.08, 0.085); cowlick(0.95, Vector3(0.15, 0.13, 0), hair, tip, Vector3(0.02, 0.55, -0.06)); pencil()
	fringe(hair.lightened(0.05), [[0.17, 0.215, 0.24, 0.1], [0.1, 0.17, 0.295, 0.13], [0.0, 0.07, 0.32, 0.14], [-0.1, -0.06, 0.3, 0.12], [-0.17, -0.2, 0.26, 0.11]], 0.45, hair.lerp(tip, 0.6))
	h.at(Vector3(0, 0.515, 0.225), Vector3(0.75, 0, 0)); h.cyl(Vector3.ZERO, 0.095, 0.075, 0.05, CORAL, 8); h.at(); h.ball(Vector3(0, 0.575, 0.285), Vector3(0.115, 0.105, 0.11), hair.lightened(0.08), 9, 6); for s in [-1.0, 0.1, 1.0]: lock(h, [Vector3(s * 0.04, 0.6, 0.34), Vector3(s * 0.1, 0.675, 0.37), Vector3(s * 0.17 + 0.02, 0.66 + 0.04 * absf(s), 0.45)], [0.09, 0.075, 0.0], 0.045, hair, Vector3(0, 0.6, 1), tip)
	rod(h, Vector3(0.2, 0.62, 0.3), Vector3(-0.15, 0.525, 0.29), 0.024, Color("3a66b0"), 7); rod(h, Vector3(-0.15, 0.525, 0.29), Vector3(-0.215, 0.507, 0.288), 0.018, INK, 6)
	# a headset, with nobody on the other end
	for i in 5: var a := (i - 1) * 0.5; h.at(Vector3(sin(a) * 0.29, 0.3 + cos(a) * 0.272, 0.02), Vector3(0, 0, -a)); h.box(Vector3.ZERO, Vector3(0.145, 0.03, 0.06), navy if i % 2 == 0 else navy.lightened(0.15))
	h.at(Vector3(0.3, 0.235, 0.02), Vector3(0, 0, PI * 0.5)); h.cyl(Vector3.ZERO, 0.085, 0.085, 0.05, navy, 8); h.cyl(Vector3(0, -0.035, 0), 0.05, 0.06, 0.03, G(), 8); h.at(); rod(h, Vector3(0.285, 0.18, -0.04), Vector3(0.235, 0.07, -0.25), 0.011, navy); rod(h, Vector3(0.235, 0.07, -0.25), Vector3(0.14, 0.055, -0.27), 0.011, navy); h.ball(Vector3(0.125, 0.053, -0.27), Vector3(0.03, 0.022, 0.022), G(), 6, 4)
	# a cardigan with the sleeves pushed up. A shirt. A tie that somebody on the internet showed her how to do
	torso(mint, navy, 0.9, 0.55); b.box(Vector3(0, 0.44, -0.158), Vector3(0.15, 0.36, 0.05), CREAM, 1.5); b.box(Vector3(0, 0.62, 0), Vector3(0.34, 0.06, 0.3), CREAM); b.box(Vector3(0, 0.0, 0), Vector3(0.6, 0.1, 0.385), deep)
	for s in [-1.0, 1.0]: b.at(Vector3(s * 0.095, 0.44, -0.178), Vector3(0, 0, s * 0.27)); b.box(Vector3.ZERO, Vector3(0.05, 0.38, 0.03), deep); b.at(Vector3(s * 0.075, 0.6, -0.165), Vector3(0.35, 0, s * 0.45)); b.box(Vector3.ZERO, Vector3(0.13, 0.075, 0.03), Color("fff6e4")); b.at(); b.box(Vector3(s * 0.19, 0.12, -0.176), Vector3(0.13, 0.12, 0.02), mint.darkened(0.1)); b.box(Vector3(s * 0.19, 0.185, -0.178), Vector3(0.14, 0.025, 0.022), deep)
	b.box(Vector3(0, 0.15, -0.174), Vector3(0.05, 0.26, 0.022), deep); for i in 3: b.ball(Vector3(0, 0.235 - i * 0.085, -0.19), Vector3(0.02, 0.02, 0.012), NOTE, 6, 4)
	b.at(Vector3(0, 0.565, -0.195), Vector3(0, 0, 0.1)); b.box(Vector3.ZERO, Vector3(0.07, 0.05, 0.03), CORAL.darkened(0.1), 1.2); b.at(Vector3(0.012, 0.44, -0.19), Vector3(0, 0, 0.1)); b.box(Vector3.ZERO, Vector3(0.095, 0.21, 0.018), CORAL, 0.6); b.at(); badge("LUCI", Color("5b8fd0"), Color("f7ecd6"), Color("2c7260"), Vector3(0, 0.345, -0.215))
	for i in 2: b.box(Vector3(0.15 + i * 0.035, 0.215 + i * 0.01, -0.185), Vector3(0.02, 0.09, 0.02), [Color("5b8fd0"), CORAL][i])
	for s in ["l", "r"]: arm(s, mint, skin, mint.darkened(0.08), skin, 1.12, 1.0); m["fore" + s].box(Vector3(0, -0.02, 0), Vector3(0.215, 0.09, 0.22), deep); m["fore" + s].box(Vector3(0, -0.24, 0), Vector3(0.165, 0.055, 0.185), NOTE if s == "l" else Color("5b8fd0"))
	m.forel.box(Vector3(-0.088, -0.24, 0), Vector3(0.012, 0.07, 0.075), CREAM); m.arml.box(Vector3(0, -0.16, 0), Vector3(0.212, 0.1, 0.222), CORAL); word(m.arml, "TEAM", Vector3(-0.11, -0.16, 0), 0.0115, CREAM, Vector3(0, -PI * 0.5, 0))
	# trousers for somebody who will be on her feet, rolled up in a hurry, two pens and a felt tip that was open in her lap. And still two different socks
	legs(navy, CREAM.darkened(0.06), Color("4f9f80"), CREAM)
	for s in ["l", "r"]:
		var l: Mk = m["leg" + s]; var f: Mk = m["shin" + s]; var up := 0.07 if s == "l" else 0.0; var sock := CORAL if s == "l" else MINT; l.box(Vector3(0, -0.24, 0), Vector3(0.235, 0.4, 0.255), navy, 0.9); f.box(Vector3(0, -0.07 + up * 0.5, 0), Vector3(0.235, 0.22 - up, 0.255), navy.darkened(0.05)); f.box(Vector3(0, -0.175 + up, 0), Vector3(0.262, 0.075, 0.282), navy.lightened(0.2), 1.05); f.box(Vector3(0, -0.14 + up, 0), Vector3(0.27, 0.012, 0.29), CREAM)
		f.box(Vector3(0, -0.27, 0), Vector3(0.182, 0.2, 0.202), sock); f.box(Vector3(0, -0.34, 0.01), Vector3(0.215, 0.05, 0.23), Color("2c7260")); f.box(Vector3(0, -0.34, -0.12), Vector3(0.12, 0.05, 0.16), CREAM); f.box(Vector3(0, -0.425, -0.2), Vector3(0.212, 0.07, 0.06), CREAM)
		for i in 2: f.box(Vector3(0, -0.225 - i * 0.05, 0), Vector3(0.186, 0.018, 0.206), CREAM); f.box(Vector3(0, -0.327, -0.09 - i * 0.055), Vector3(0.14, 0.018, 0.022), NOTE)
	for q in [[0.03, -0.36, 0.05, 0.3], [-0.045, -0.325, 0.026, 0.9], [0.07, -0.29, 0.016, 0.0]]: star(m.legr, Vector3(q[0], q[1], -0.131), q[2], Color("5b8fd0"), Vector3(0, 0, q[3]), 0.012, 7, 0.75)
	var l2: Mk = m.legl; l2.box(Vector3(-0.118, -0.2, -0.02), Vector3(0.03, 0.17, 0.16), navy.lightened(0.1)); l2.box(Vector3(-0.122, -0.125, -0.02), Vector3(0.034, 0.035, 0.17), navy.lightened(0.22)); for i in 2: rod(l2, Vector3(-0.122, -0.14, -0.055 + i * 0.05), Vector3(-0.126, -0.05 - i * 0.02, -0.06 + i * 0.06), 0.014, [CORAL, NOTE][i], 6)
	# the plan, on her back, where the team can see it. In front there is cork, for everything that is not the plan
	b.box(Vector3(0, 0.34, 0.29), Vector3(0.42, 0.44, 0.25), deep); for s in [-1.0, 1.0]: b.box(Vector3(s * 0.2, 0.42, -0.17), Vector3(0.05, 0.42, 0.025), navy); b.box(Vector3(s * 0.2, 0.625, 0.04), Vector3(0.05, 0.02, 0.42), navy)
	var w := Mk.new(); w.box(Vector3(0, 0, 0), Vector3(1.1, 0.8, 0.03), Color("b98a58")); w.box(Vector3(0, 0, 0.02), Vector3(1.06, 0.76, 0.02), board)
	for s in [-1.0, 1.0]: w.box(Vector3(s * 0.55, 0, 0.005), Vector3(0.04, 0.84, 0.06), STEEL); w.box(Vector3(0, s * 0.4, 0.005), Vector3(1.14, 0.04, 0.06), STEEL); for t in [-1.0, 1.0]: w.box(Vector3(s * 0.55, t * 0.4, 0.005), Vector3(0.07, 0.07, 0.075), deep)
	for i in 2: word(w, ["PLAN A", "PLAN B"][i], Vector3(-0.2, 0.27 - i * 0.15, 0.034), 0.018, Color("3a66b0"), Vector3.ZERO); w.at(Vector3(-0.2, 0.27 - i * 0.15, 0.04), Vector3(0, 0, 0.05 - 0.1 * i)); w.box(Vector3.ZERO, Vector3(0.48, 0.02, 0.008), CORAL); w.at()
	word(w, "C?", Vector3(-0.3, -0.08, 0.034), 0.03, deep, Vector3.ZERO); var loop_ := [Vector2(0.18, 0.28), Vector2(0.4, 0.2), Vector2(0.36, -0.06), Vector2(0.08, -0.16), Vector2(-0.04, -0.02), Vector2(0.16, 0.08), Vector2(0.42, -0.2), Vector2(0.1, -0.28), Vector2(-0.16, -0.24)]
	for i in loop_.size() - 1: var p := Vector3(loop_[i].x, loop_[i].y, 0.034); var q := Vector3(loop_[i + 1].x, loop_[i + 1].y, 0.034); w.at((p + q) * 0.5, Vector3(0, 0, atan2(q.y - p.y, q.x - p.x))); w.box(Vector3.ZERO, Vector3(p.distance_to(q) + 0.012, 0.014, 0.008), Color("3a66b0")); w.at()
	for q in [[0.18, 0.28, CORAL], [0.38, 0.07, NOTE], [0.06, -0.14, Color("5fae8c")]]: w.box(Vector3(q[0], q[1], 0.036), Vector3(0.13, 0.085, 0.012), q[2]); w.box(Vector3(q[0], q[1], 0.041), Vector3(0.1, 0.055, 0.012), board)
	w.at(Vector3(-0.2, -0.24, 0.036), Vector3(0, 0, PI * 0.5)); w.box(Vector3.ZERO, Vector3(0.07, 0.07, 0.01), Color("3a66b0"), 0.05); w.at(); w.box(Vector3(0, -0.4, 0.055), Vector3(0.6, 0.02, 0.08), STEEL); for i in 3: rod(w, Vector3(-0.22 + i * 0.13, -0.375, 0.06), Vector3(-0.12 + i * 0.13, -0.375, 0.06), 0.016, [CORAL, Color("3a66b0"), deep][i]); w.at(); w.box(Vector3(0.22, -0.365, 0.06), Vector3(0.1, 0.05, 0.05), ROSE)
	for q in [[0.42, 0.27, NOTE, 0.1], [0.44, 0.08, ROSE, -0.1], [-0.43, 0.25, MINT, -0.14], [-0.41, 0.07, NOTE, 0.08], [0.3, 0.3, CREAM, -0.05], [-0.45, -0.12, CREAM, 0.06], [0.45, -0.12, MINT, 0.05]]: note(w, Vector3(q[0], q[1], -0.022), Vector3(0, 0, q[3]), q[2], 0.13, 3); w.ball(Vector3(q[0], q[1] + 0.055, -0.035), Vector3.ONE * 0.016, CORAL, 5, 3)
	beat("board", w, Vector3(0, 0.48, 0.45), "body", {"by": 0.045, "hz": 2.0, "run": 1.6, "turn": Vector3(-0.05, 0, 0.05)})
	# a cup in a holster, and the whole rest of the team
	b.box(Vector3(0, -0.055, 0), Vector3(0.5, 0.05, 0.35), COFFEE); var c := Mk.new(); c.at(Vector3(0, -0.14, 0)); cup(c, 0.0, CREAM, CORAL); c.at(); c.box(Vector3(0, -0.12, 0), Vector3(0.15, 0.1, 0.15), COFFEE.lightened(0.1)); c.box(Vector3(0.05, -0.04, 0), Vector3(0.02, 0.12, 0.05), COFFEE); hang("holster", c, Vector3(-0.345, -0.03, -0.03), "body", {"free": 0.04, "lift": 0.5})
	var t := Mk.new(); t.box(Vector3(0, 0.085, 0), Vector3(0.25, 0.15, 0.2), Color("cdd6de")); t.box(Vector3(0, 0.17, 0), Vector3(0.27, 0.035, 0.22), navy); t.box(Vector3(0, 0.21, 0.07), Vector3(0.18, 0.06, 0.015), Color("c9cde0")); t.box(Vector3(0, 0.1, -0.1), Vector3(0.2, 0.08, 0.012), INK); t.box(Vector3(0, 0.03, -0.105), Vector3(0.17, 0.018, 0.02), navy)
	for x in [-1.0, 1.0]: t.box(Vector3(x * 0.05, 0.1, -0.108), Vector3(0.045, 0.045, 0.01), G()); t.box(Vector3(x * 0.05, 0.116, -0.112), Vector3(0.056, 0.022, 0.012), INK)
	beat("printer", t, Vector3(-0.47, 0.29, -0.14), "board", {"by": 0.05, "hz": 3.1, "run": 2.0})
	var r := Mk.new(); lock(r, [Vector3(0, 0.01, 0.02), Vector3(0, -0.01, -0.02), Vector3(0, -0.1, -0.035), Vector3(0, -0.2, -0.015), Vector3(0, -0.3, -0.03), Vector3(0, -0.34, -0.07)], [0.13], 0.01, Color("c9cde0"), Vector3(0, 0.4, -1)); for i in 4: r.box(Vector3(-0.01 * (i % 2), -0.07 - i * 0.05, -0.034 + absf(i - 1.6) * 0.002), Vector3(0.08, 0.012, 0.012), Color("5b8fd0")); hang("strip", r, Vector3(0, 0.03, -0.105), "printer", {"free": 0.1, "front": true, "soft": 2.0})
func _lips(l: Array, c := Color("8a3a44")) -> void:
	## A mouth of her own: short strokes, [where (x, y), how it is turned].
	var q := Mk.new(); for s in l: q.at(Vector3(s[0], s[1], 0), Vector3(0, 0, s[2])); q.box(Vector3.ZERO, Vector3(s[3] if s.size() > 3 else 0.038, 0.015, 0.012), c)
	add("mouth", q, Vector3(0, 0.074, -0.203), "head")
# ------------------------------------------------------------------ 3, the director
func _director() -> void:
	glow = Color("b03c48"); high = 2.65; var b: Mk = m.body; var h: Mk = m.head; var red := Color("a83244"); var wine := Color("571c34"); var gold := Color("e0a93a"); hair = Color("59342a"); tip = Color("b06a3c")
	gaze({"tall": 0.128, "wide": 0.124, "tilt": 0.17, "y": 0.208, "up": 0.02, "thick": 0.036, "spark": 0.9, "lash": Color("2c1218"), "light": [Color("3a1018"), Color("6a1c2a"), Color("a02c3a"), Color("c84a4c"), Color("e08868")]}); brow(hair.darkened(0.45), -0.32, 0.318, 0.018, -0.204, 0.105)
	_lips([[0.02, -0.002, 0.04, 0.05], [-0.022, 0.006, -0.42, 0.04]])
	# combed back until it hurts. Two hairs at the neck and one in front did not hear about it
	crown(hair, 0.005); sides(hair, 0.12, -0.13, 0.035); nape(hair.darkened(0.1), 0.04, 0.07); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.212, 0.115, 0.145), Vector3(0.036, 0.19, 0.18), hair.darkened(0.05))
	for i in 7: var x := (i - 3) * 0.056; lock(h, [Vector3(x, 0.47, -0.195), Vector3(x * 1.02, 0.55 - absf(x) * 0.18, -0.17), Vector3(x * 0.92, 0.578 - absf(x) * 0.2, -0.02), Vector3(x * 0.4, 0.57, 0.17)], [0.09, 0.09, 0.09, 0.05], 0.03, hair.lerp(tip, 0.25) if i % 2 else hair.darkened(0.05), Vector3(0, 1, -0.3))
	for s in [-1.0, 1.0]: for i in 4: lock(h, [Vector3(s * 0.216, 0.4 - i * 0.085, -0.16 + i * 0.045), Vector3(s * 0.25, 0.42 - i * 0.082, 0.03), Vector3(s * 0.205, 0.5 - i * 0.07, 0.235), Vector3(s * 0.04, 0.55, 0.27)], [0.05, 0.1, 0.11, 0.05], 0.03, hair.lerp(tip, 0.25) if i % 2 else hair, Vector3(s, 0.3, 0))
	for i in 5: var x := (i - 2) * 0.075; lock(h, [Vector3(x * 1.25, 0.05, 0.225), Vector3(x * 1.2, 0.2, 0.265), Vector3(x * 0.8, 0.4, 0.28), Vector3(x * 0.3, 0.55, 0.27)], [0.06, 0.1, 0.09, 0.05], 0.03, hair.lerp(tip, 0.25) if i % 2 else hair, Vector3(x, 0.2, 1))
	for s in [-1.0, 1.0]:
		lock(h, [Vector3(0.05 + s * 0.02, 0.56, -0.12), Vector3(0.04 + s * 0.07, 0.49, -0.22), Vector3(s * 0.16, 0.415, -0.236), Vector3(s * 0.235, 0.345, -0.195), Vector3(s * 0.262, 0.32, -0.06), Vector3(s * 0.25, 0.36, 0.08)], [0.08, 0.15, 0.15, 0.13, 0.1, 0.0], 0.05, hair.lightened(0.08), Vector3(s * 0.35, 0.5, -1))
		lock(h, [Vector3(s * 0.205, 0.38, -0.16), Vector3(s * 0.25, 0.25, -0.18), Vector3(s * 0.243, 0.1, -0.185), Vector3(s * 0.235, -0.03, -0.2), Vector3(s * 0.27, -0.085, -0.205), Vector3(s * 0.35, -0.07, -0.205)], [0.08, 0.09, 0.08, 0.065, 0.045, 0.0], 0.045, hair, Vector3(s * 0.5, 1.0, -0.6), tip)
		lock(h, [Vector3(s * 0.19, 0.16, 0.235), Vector3(s * 0.225, 0.03, 0.25), Vector3(s * 0.2, -0.05, 0.255), Vector3(s * 0.25, -0.13, 0.27)], [0.035, 0.035, 0.026, 0.0], 0.02, hair, Vector3(s, 0, 0.6), tip)
	lock(h, [Vector3(0.05, 0.47, -0.235), Vector3(0.0, 0.42, -0.266), Vector3(-0.015, 0.35, -0.266), Vector3(0.02, 0.29, -0.25)], [0.05, 0.055, 0.04, 0.0], 0.025, hair.lightened(0.05), Vector3(0, 0.2, -1), tip); cowlick(0.62, Vector3(0.16, 0.16, 0), hair, tip, Vector3(0.05, 0.545, -0.05), 0.07); pencil(gold)
	for i in 2: h.at(Vector3(0.252, 0.37 - i * 0.07, -0.05 + i * 0.02), Vector3(0.5 - i * 1.0, 0, 0)); h.box(Vector3.ZERO, Vector3(0.03, 0.022, 0.13), gold)
	h.at(Vector3(0, 0.575, 0.25), Vector3(0.75, 0, 0)); h.cyl(Vector3.ZERO, 0.105, 0.085, 0.1, gold, 8); h.cyl(Vector3.ZERO, 0.112, 0.112, 0.03, wine, 8); h.at()
	# the tail: one big swing out to her left, so that everybody can read her back
	var tail := Mk.new(); lock(tail, [Vector3(0, -0.03, -0.03), Vector3(-0.03, 0.14, 0.08), Vector3(-0.12, 0.15, 0.2), Vector3(-0.25, 0.0, 0.28), Vector3(-0.34, -0.2, 0.28)], [0.11, 0.16, 0.2, 0.22, 0.2], 0.14, hair, Vector3(-0.2, 0.35, 1), hair.lerp(tip, 0.35))
	for s in [-1.0, 1.0]: lock(tail, [Vector3(s * 0.03, 0.0, 0.0), Vector3(-0.03 + s * 0.05, 0.12, 0.12), Vector3(-0.13 + s * 0.08, 0.09, 0.24), Vector3(-0.25 + s * 0.1, -0.1, 0.28), Vector3(-0.31 + s * 0.13, -0.3, 0.27), Vector3(-0.33 + s * 0.22, -0.46, 0.3)], [0.08, 0.1, 0.13, 0.12, 0.09, 0.0], 0.09, hair.lightened(0.06), Vector3(s * 0.4 - 0.2, 0.35, 1), tip)
	hang("tail", tail, Vector3(0, 0.6, 0.27), "head", {"lift": 0.55, "free": 0.05, "side": 1.3}); var end := Mk.new()
	lock(end, [Vector3(0.01, 0.05, 0), Vector3(-0.03, -0.16, 0.0), Vector3(-0.02, -0.36, -0.01), Vector3(-0.12, -0.56, 0.04)], [0.19, 0.19, 0.13, 0.0], 0.12, hair.lerp(tip, 0.35), Vector3(-0.2, 0.2, 1), tip); lock(end, [Vector3(-0.07, 0.03, 0.01), Vector3(-0.13, -0.14, 0.01), Vector3(-0.15, -0.28, 0.0), Vector3(-0.26, -0.4, 0.03)], [0.1, 0.1, 0.07, 0.0], 0.07, hair.lerp(tip, 0.5), Vector3(-0.5, 0.2, 1), tip); lock(end, [Vector3(0.08, 0.03, 0.01), Vector3(0.05, -0.17, 0.02), Vector3(0.06, -0.34, 0.03)], [0.09, 0.08, 0.0], 0.06, hair.lerp(tip, 0.2), Vector3(0.3, 0.2, 1), tip)
	hang("tailend", end, Vector3(-0.34, -0.19, 0.28), "tail", {"lift": 0.35, "free": 0.07, "side": 1.6, "soft": 0.8})
	# thin glasses. She can see perfectly well
	for s in [-1.0, 1.0]: h.box(Vector3(s * 0.105, 0.272, -0.24), Vector3(0.15, 0.015, 0.014), gold); h.box(Vector3(s * 0.105, 0.14, -0.24), Vector3(0.12, 0.011, 0.014), gold); h.box(Vector3(s * 0.215, 0.258, -0.14), Vector3(0.012, 0.014, 0.2), gold); for x in [0.036, 0.174]: h.box(Vector3(s * x, 0.206, -0.24), Vector3(0.012, 0.128, 0.014), gold)
	h.box(Vector3(0, 0.235, -0.24), Vector3(0.07, 0.013, 0.013), gold); for s in [-1.0, 1.0]: h.ball(Vector3(s * 0.282, 0.145, -0.04), Vector3.ONE * 0.022, gold, 6, 4); h.box(Vector3(s * 0.284, 0.09, -0.04), Vector3(0.014, 0.08, 0.03), gold, 0.4)
	ear(1.0)
	# a suit that fits at last, and shoes that do not
	b.at(); b.box(Vector3(0, -0.02, 0), Vector3(0.48, 0.16, 0.31), wine); b.box(Vector3(0, 0.36, 0), Vector3(0.3, 0.5, 0.25), CREAM, 1.2); b.box(Vector3(0, 0.625, -0.01), Vector3(0.27, 0.09, 0.28), CREAM)
	var line := [Vector2(0.0, -0.178), Vector2(0.17, -0.178), Vector2(0.27, -0.105), Vector2(0.27, 0.105), Vector2(0.17, 0.178), Vector2(0.0, 0.178)]; var deep := Color("7e2238"); var cols := [red, deep, deep.darkened(0.12), deep, red.darkened(0.08)]
	for s in [-1.0, 1.0]:
		var q := "l" if s < 0.0 else "r"; cloth(b, line, [[0.62, 0.8, 0.85], [0.55, 1.0, 0.98], [0.38, 1.0, 1.02], [0.2, 0.84, 0.93], [0.08, 0.78, 0.9]], cols, wine, s); cloth(b, line.slice(2), [[0.07, 0.8, 0.92], [-0.07, 0.99, 1.08], [-0.095, 1.02, 1.11, gold], [-0.11, 1.03, 1.12]], cols.slice(2), wine, s)
		var flap := Mk.new(); cloth(flap, line.slice(0, 3), [[[0.0, 0.0, 0.0], 0.8, 0.95], [[-0.1, -0.17, -0.14], 0.99, 1.16], [[-0.122, -0.195, -0.165], 1.02, 1.2, gold], [[-0.135, -0.21, -0.18], 1.03, 1.21]], cols, wine, s); knee("flap" + q, flap, Vector3(0, 0.07, 0), q, {"much": 0.6})
		b.at(Vector3(s * 0.05, 0.47, -0.182), Vector3(0.0, 0, s * 0.16)); b.box(Vector3.ZERO, Vector3(0.05, 0.3, 0.012), CREAM, 1.5); lock(b.at(), [Vector3(s * 0.15, 0.62, -0.165), Vector3(s * 0.165, 0.5, -0.19), Vector3(s * 0.1, 0.32, -0.195), Vector3(s * 0.03, 0.14, -0.175)], [0.07, 0.12, 0.09, 0.02], 0.024, wine, Vector3(0, 0, -1)); lock(b, [Vector3(s * 0.19, 0.52, -0.2), Vector3(s * 0.25, 0.56, -0.19)], [0.07, 0.0], 0.02, wine, Vector3(0, 0, -1))
		for i in 2: b.ball(Vector3(s * 0.085, 0.215 - i * 0.075, -0.178), Vector3(0.024, 0.024, 0.016), gold, 6, 4)
	b.box(Vector3(0, 0.075, 0), Vector3(0.445, 0.045, 0.345), wine); b.box(Vector3(0, 0.075, -0.176), Vector3(0.07, 0.06, 0.02), gold)
	badge("L", wine, gold, wine, Vector3(0, 0.37, -0.205), 0.02, false); b.at(Vector3(0, 0.585, -0.165)); b.box(Vector3.ZERO, Vector3(0.05, 0.05, 0.03), gold); b.at()
	arms(red, red.darkened(0.06), CREAM, skin, 1.05, 1.08); legs(wine, wine, red, gold); for s in ["l", "r"]: var f: Mk = m["shin" + s]; m["leg" + s].box(Vector3(0, -0.2, -0.112), Vector3(0.018, 0.4, 0.012), red); f.box(Vector3(0, -0.15, -0.098), Vector3(0.018, 0.3, 0.012), red); m["fore" + s].box(Vector3(0.088 if s == "r" else -0.088, -0.215, 0), Vector3(0.014, 0.035, 0.035), gold); f.box(Vector3(0, -0.315, 0), Vector3(0.176, 0.05, 0.196), skin); f.at(Vector3(0, -0.36, -0.16), Vector3(0.35, 0, 0)); f.box(Vector3.ZERO, Vector3(0.1, 0.03, 0.1), gold); f.at()
	m.forel.box(Vector3(0, -0.185, 0), Vector3(0.185, 0.04, 0.195), gold); m.forel.at(Vector3(-0.096, -0.185, 0), Vector3(0, 0, PI * 0.5)); m.forel.cyl(Vector3.ZERO, 0.045, 0.045, 0.02, CREAM, 8); m.forel.at()
	m.shinr.box(Vector3(0, -0.318, 0.1), Vector3(0.1, 0.035, 0.012), Color("f0c48a")); m.shinr.box(Vector3(0, -0.318, 0.104), Vector3(0.035, 0.03, 0.012), CREAM)
	# the coat is not on, it is over her shoulders. So nobody thinks that she is staying
	b.box(Vector3(0, 0.63, 0.08), Vector3(0.52, 0.07, 0.3), wine); for s in [-1.0, 1.0]:
		b.at(Vector3(s * 0.38, 0.655, 0.03), Vector3(0, 0, s * 0.16)); b.box(Vector3.ZERO, Vector3(0.3, 0.07, 0.37), wine.lightened(0.05)); b.box(Vector3(0, -0.043, 0), Vector3(0.32, 0.02, 0.385), gold); b.at(Vector3(s * 0.545, 0.72, 0.03), Vector3(0, 0, -s * 1.0)); b.box(Vector3.ZERO, Vector3(0.09, 0.1, 0.34), wine.lightened(0.05), 0.15)
		b.at(Vector3(s * 0.205, 0.57, -0.19), Vector3(0.1, 0, s * 0.32)); b.box(Vector3.ZERO, Vector3(0.1, 0.24, 0.03), wine.lightened(0.05), 1.3); b.at()
	for i in 9: var u := (i - 4) / 4.0; b.ball(Vector3(u * 0.2, 0.47 + u * u * 0.035, -0.215), Vector3(0.018, 0.014, 0.012), gold, 5, 3)
	b.at(Vector3(0, 0.7, 0.2), Vector3(-0.2, 0, 0)); b.box(Vector3.ZERO, Vector3(0.44, 0.17, 0.05), wine.lightened(0.05), 1.15); b.at()
	var c := Mk.new(); c.box(Vector3(0, -0.37, 0), Vector3(0.9, 0.74, 0.045), wine, 0.8); c.box(Vector3(0, -0.37, -0.028), Vector3(0.86, 0.72, 0.012), red, 0.8); for s in [-1.0, 1.0]: c.at(Vector3(s * 0.392, -0.37, 0.012), Vector3(0, 0, s * 0.121)); c.box(Vector3.ZERO, Vector3(0.022, 0.745, 0.04), gold)
	c.at()      # who is above whom, in gold. She is the red one, and there is nobody next to it
	for q in [[0.0, -0.2, 0.2], [-0.2, -0.43, 0.145], [0.2, -0.43, 0.145], [-0.3, -0.64, 0.115], [-0.105, -0.64, 0.115], [0.105, -0.64, 0.115], [0.3, -0.64, 0.115]]: c.box(Vector3(q[0], q[1], 0.027), Vector3(q[2], q[2] * 0.6, 0.014), gold); if q[1] > -0.25: c.box(Vector3(q[0], q[1], 0.034), Vector3(0.16, 0.085, 0.014), Color("e03444")); c.box(Vector3(q[0], q[1], 0.042), Vector3(0.1, 0.018, 0.01), CREAM)
	for q in [[0.0, -0.285, 0.016, 0.06], [0.0, -0.315, 0.416, 0.016], [-0.2, -0.35, 0.016, 0.07], [0.2, -0.35, 0.016, 0.07], [-0.2025, -0.535, 0.21, 0.016], [0.2025, -0.535, 0.21, 0.016], [-0.2, -0.5, 0.016, 0.07], [0.2, -0.5, 0.016, 0.07], [-0.3, -0.57, 0.016, 0.08], [-0.105, -0.57, 0.016, 0.08], [0.105, -0.57, 0.016, 0.08], [0.3, -0.57, 0.016, 0.08]]: c.box(Vector3(q[0], q[1], 0.026), Vector3(q[2], q[3], 0.01), gold)
	hang("coat", c, Vector3(0, 0.64, 0.225), "body", {"turn": Vector3(-0.09, 0, 0), "lift": 0.7, "free": 0.02, "side": 0.4})
	for s in [-1.0, 1.0]:
		var d := Mk.new(); slab(d, PackedVector2Array([Vector2(-0.225, 0.2), Vector2(0.225, 0.2), Vector2(0.25, -0.12), Vector2(s * 0.28, -0.32), Vector2(-0.25, -0.12)]), Vector3(0, -0.19, 0), Vector3.ZERO, 0.045, wine); d.at(Vector3(s * 0.01, -0.405, 0), Vector3(0, 0, -s * 0.37)); d.box(Vector3.ZERO, Vector3(0.56, 0.035, 0.055), gold); d.at()
		if s > 0.0: note(d, Vector3(0.02, -0.12, 0.03), Vector3(0, PI, 0.12), NOTE, 0.19, 0); word(d, "LUNCH?", Vector3(0.02, -0.088, 0.038), 0.0074, Color("5a4a6a"), Vector3(0, 0, -0.12))
		hang("coat" + ("l" if s < 0.0 else "r"), d, Vector3(s * 0.225, -0.73, 0), "coat", {"lift": 0.35, "free": 0.04, "side": 0.5})
	# and lunch, for one, in a cloth with ears
	var k := Mk.new(); k.box(Vector3(0, -0.13, 0), Vector3(0.16, 0.12, 0.2), ROSE, 0.9); k.box(Vector3(0, -0.13, 0), Vector3(0.165, 0.03, 0.205), CREAM); for s in [-1.0, 1.0]: lock(k, [Vector3(0, -0.07, 0), Vector3(0, 0.0, s * 0.04), Vector3(0, 0.06, s * 0.08)], [0.05, 0.06, 0.0], 0.04, ROSE, Vector3(1, 0, 0)); hang("lunch", k, Vector3(-0.36, -0.03, -0.1), "body", {"free": 0.06, "lift": 0.6})
# ------------------------------------------------------------------ 4, the vice president
func _vice() -> void:
	glow = Color("7f9cd0"); high = 2.95; var b: Mk = m.body; var h: Mk = m.head; var silver := Color("98a4c4"); var steel := Color("7c88ac"); var pale := Color("cdd6ea"); var slate := Color("47506f"); var black := Color("20222f"); var night := Color("232a4a"); hair = Color("43302f"); tip = Color("a9a8c8"); var streak := Color("c2c6e0"); skin = Color("f4cfc2")
	gaze({"tall": 0.1, "wide": 0.13, "tilt": 0.12, "y": 0.198, "up": 0.0, "thick": 0.036, "spark": 0.62, "pupil": 0.72, "lash": Color("171325"), "warm": true, "light": [Color("161a34"), Color("2c3a66"), Color("5470a4"), Color("86a6cc"), Color("b4cce4")]}); brow(hair.darkened(0.4), -0.13, 0.306, 0.0, -0.204, 0.11)
	_lips([[0.0, 0.0, 0.05, 0.05]], Color("7c3442")); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.102, 0.128, -0.2), Vector3(0.07, 0.008, 0.01), skin.darkened(0.14))
	# long, smooth, parted with a ruler, and one streak that went white in a week. It flows over her shoulders in two rivers, and between them is the clock
	crown(hair, 0.004); sides(hair, 0.0, -0.15, 0.045); nape(hair.darkened(0.1), 0.02, 0.07)
	for s in [-1.0, 1.0]:
		lock(h, [Vector3(s * 0.01, 0.565, -0.06), Vector3(s * 0.05, 0.525, -0.19), Vector3(s * 0.13, 0.44, -0.242), Vector3(s * 0.205, 0.33, -0.24), Vector3(s * 0.24, 0.17, -0.212)], [0.06, 0.13, 0.17, 0.12, 0.0], 0.045, hair.lightened(0.07), Vector3(s * 0.3, 0.3, -1)); lock(h, [Vector3(s * 0.16, 0.5, -0.1), Vector3(s * 0.24, 0.38, -0.15), Vector3(s * 0.245, 0.16, -0.165), Vector3(s * 0.25, -0.08, -0.2), Vector3(s * 0.262, -0.28, -0.225), Vector3(s * 0.25, -0.46, -0.235)], [0.1, 0.13, 0.125, 0.11, 0.08, 0.0], 0.055, hair, Vector3(s * 0.7, 0.35, -0.6), tip)
		lock(h, [Vector3(s * 0.19, 0.48, 0.02), Vector3(s * 0.252, 0.36, 0.03), Vector3(s * 0.262, 0.16, 0.03), Vector3(s * 0.258, -0.02, 0.06)], [0.1, 0.17, 0.17, 0.12], 0.04, hair.lightened(0.05), Vector3(s, 0.15, 0)); lock(h, [Vector3(s * 0.17, 0.49, 0.12), Vector3(s * 0.25, 0.36, 0.16), Vector3(s * 0.262, 0.14, 0.17), Vector3(s * 0.27, -0.06, 0.19)], [0.1, 0.15, 0.16, 0.12], 0.045, hair, Vector3(s, 0.15, 0.25))
	lock(h, [Vector3(-0.012, 0.58, -0.05), Vector3(-0.055, 0.54, -0.2), Vector3(-0.14, 0.45, -0.268), Vector3(-0.222, 0.33, -0.262), Vector3(-0.262, 0.14, -0.225), Vector3(-0.27, -0.1, -0.24), Vector3(-0.28, -0.3, -0.262), Vector3(-0.262, -0.52, -0.265)], [0.035, 0.07, 0.085, 0.08, 0.075, 0.07, 0.05, 0.0], 0.035, streak, Vector3(-0.35, 0.25, -1), Color("e6e8f6"))
	for i in 7: var x := (i - 3) * 0.066; var low: float = [-0.1, -0.2, -0.33, -0.39, -0.36, -0.22, -0.12][i]; lock(h, [Vector3(x * 0.3, 0.57, 0.1), Vector3(x * 0.8, 0.52, 0.215), Vector3(x * 1.05, 0.36, 0.262), Vector3(x * 1.08, 0.14, 0.275), Vector3(x * 1.05, lerpf(0.1, low, 0.6), 0.285), Vector3(x * 0.8, low, 0.3)], [0.04, 0.09, 0.105, 0.11, 0.09, 0.0], 0.05, streak.darkened(0.06) if i == 2 else hair.lightened(0.06) if i % 2 else hair.darkened(0.05), Vector3(x, 0.15, 1), Color("e6e8f6") if i == 2 else hair.lerp(tip, 0.35))
	for s: float in [-1.0, 1.0]:
		var up := Mk.new(); var lo := Mk.new(); var q := "l" if s < 0.0 else "r"
		for j in 4:
			var u := (j - 1.2) * 0.075 * s; var c := streak if j == (2 if s < 0.0 else 0) else hair if j % 2 else hair.lightened(0.07); var mid := c.lerp(tip, 0.6); var out := Vector3(s * 0.45, 0.1, 1); var far: float = [0.44, 0.62, 0.5, 0.36][j]
			lock(up, [Vector3(u * 0.6, 0.2, -0.03), Vector3(u + s * 0.03, -0.04, 0.03), Vector3(u * 1.15 + s * 0.13, -0.3, 0.035), Vector3(u * 1.3 + s * 0.2, -0.52, 0.04)], [0.1, 0.13, 0.14, 0.13], 0.06, c, out, mid)
			lock(lo, [Vector3(u * 1.3, 0.03, 0.0), Vector3(u * 1.4 + s * 0.05, -far * 0.35, 0.035), Vector3(u * 1.5 + s * 0.04, -far * 0.7, 0.03), Vector3(u * 1.9 + s * 0.14, -far, 0.1)], [0.13, 0.13, 0.095, 0.0], 0.055, mid, out, Color("e6e8f6") if c == streak else tip.lightened(0.15))
		hang("long" + q, up, Vector3(s * 0.155, 0.1, 0.265), "head", {"lift": 0.8, "free": 0.035, "side": 1.0}); hang("ends" + q, lo, Vector3(s * 0.2, -0.51, 0.04), "long" + q, {"lift": 0.5, "free": 0.07, "side": 1.5, "soft": 0.8})
	cowlick(0.45, Vector3(-0.17, 0.12, 0.0), streak, Color("e6e8f6"), Vector3(-0.02, 0.555, -0.08), 0.04); h.at(Vector3(-0.03, 0.575, -0.08), Vector3(0, 0.2, 0)); h.box(Vector3.ZERO, Vector3(0.12, 0.02, 0.03), slate)
	# the loop is silver now, and nothing is in it. One can still see where the pencil was
	ear(); rod(h, Vector3(-0.292, 0.28, 0.13), Vector3(-0.27, 0.368, -0.15), 0.009, hair.lightened(0.28), 4); h.at(Vector3(-0.302, 0.333, -0.045), Vector3(0, 0, PI * 0.5 + 0.12)); h.torus(Vector3.ZERO, 0.044, 0.012, Color("e4eaf8"), 10, 4)
	h.at()
	# a coat like a closed door: silver, sharp at every edge, and midnight inside
	b.box(Vector3(0, -0.02, 0), Vector3(0.48, 0.17, 0.31), black); b.box(Vector3(0, 0.34, 0), Vector3(0.34, 0.58, 0.28), night); b.box(Vector3(0, 0.36, -0.15), Vector3(0.22, 0.56, 0.1), night, 1.3); b.box(Vector3(0, 0.63, 0), Vector3(0.3, 0.1, 0.3), night)
	var line := [Vector2(0.105, -0.208), Vector2(0.2, -0.195), Vector2(0.285, -0.11), Vector2(0.285, 0.12), Vector2(0.19, 0.195), Vector2(0.0, 0.2)]; var cols := [silver, steel, steel.darkened(0.1), steel, silver]
	for s in [-1.0, 1.0]:
		var q := "l" if s < 0.0 else "r"; cloth(b, line, [[0.64, 0.8, 0.8], [0.57, 1.0, 0.96], [0.4, 1.02, 1.03], [0.2, 0.86, 0.93], [0.06, 0.8, 0.88]], cols, night, s)
		lock(b, [Vector3(s * 0.1, 0.64, -0.178), Vector3(s * 0.112, 0.56, -0.21), Vector3(s * 0.11, 0.4, -0.222), Vector3(s * 0.092, 0.2, -0.202), Vector3(s * 0.084, 0.06, -0.192)], [0.026], 0.02, pale, Vector3(0, 0, -1)); for i in 2: b.box(Vector3(s * 0.045, 0.18 - i * 0.05, -0.2), Vector3(0.036, 0.024, 0.016), pale)
		b.at(); lock(b, [Vector3(s * 0.15, 0.61, -0.18), Vector3(s * 0.19, 0.5, -0.215), Vector3(s * 0.13, 0.36, -0.235)], [0.09, 0.1, 0.0], 0.02, steel.darkened(0.12), Vector3(0, 0, -1))
		# shoulders one could cut oneself on
		lock(b, [Vector3(s * 0.14, 0.645, 0.01), Vector3(s * 0.34, 0.668, 0.01), Vector3(s * 0.5, 0.69, 0.015), Vector3(s * 0.63, 0.765, 0.03)], [0.36, 0.38, 0.27, 0.0], 0.05, pale, Vector3(0, 1, 0)); lock(b, [Vector3(s * 0.16, 0.6, 0.01), Vector3(s * 0.36, 0.617, 0.01), Vector3(s * 0.49, 0.62, 0.015), Vector3(s * 0.585, 0.655, 0.03)], [0.37, 0.4, 0.29, 0.0], 0.045, night, Vector3(0, 1, 0)); b.ball(Vector3(s * 0.34, 0.7, 0.01), Vector3(0.03, 0.016, 0.03), night, 6, 4)
		# a collar that nobody looks over
		cloth(b, [Vector2(0.16, -0.165), Vector2(0.235, -0.1), Vector2(0.25, 0.02), Vector2(0.2, 0.14), Vector2(0.0, 0.17)], [[[0.78, 0.86, 0.82, 0.78, 0.8], 1.3, 1.2, pale], [[0.752, 0.835, 0.796, 0.757, 0.777], 1.28, 1.18], [0.6, 0.98, 1.0]], [silver, silver, steel, silver], night, s)
		# the sides of it, and the two tails: they are the hands of the clock
		var e := Mk.new(); cloth(e, [Vector2(0.235, -0.175), Vector2(0.3, -0.1), Vector2(0.315, 0.07), Vector2(0.24, 0.185)], [[0.0, 0.85, 0.9], [-0.25, 1.06, 1.06], [[-0.6, -0.5, -0.47, -0.53], 1.28, 1.24], [[-0.64, -0.53, -0.495, -0.56], 1.3, 1.26, pale]], [silver, steel, steel.darkened(0.08)], night, s); hang("side" + q, e, Vector3(0, 0.06, 0), "body", {"lift": 0.5, "free": 0.02, "side": 0.4})
		var fl := Mk.new(); cloth(fl, [Vector2(0.075, -0.2), Vector2(0.16, -0.205), Vector2(0.235, -0.175)], [[0.0, 0.9, 0.95], [[-0.3, -0.22, -0.2], 1.06, 1.2], [[-0.335, -0.25, -0.228], 1.07, 1.22, pale]], [silver, steel], night, s); knee("flap" + q, fl, Vector3(0, 0.05, 0), q, {"much": 0.7})
		hang("hand" + q, _hand(s, 0.85 if s > 0.0 else 0.72, silver, steel, pale, night), Vector3(s * 0.1, 0.03, 0.2), "body", {"turn": Vector3(-0.06, 0, s * 0.02), "lift": 1.0, "free": 0.04, "side": 0.6})
	b.at(); b.box(Vector3(0, 0.055, 0), Vector3(0.49, 0.075, 0.385), black); b.box(Vector3(0, 0.055, -0.196), Vector3(0.13, 0.075, 0.02), pale); b.box(Vector3(0, 0.055, -0.206), Vector3(0.085, 0.036, 0.01), black); b.at(Vector3(0, 0.585, -0.212), Vector3(0, 0, PI * 0.25)); b.box(Vector3.ZERO, Vector3(0.06, 0.06, 0.016), pale); b.box(Vector3.ZERO, Vector3(0.03, 0.03, 0.026), G()); b.at()
	var tag := badge("", slate, pale, slate, Vector3(0, 0.4, -0.235), 0.02, false); tag.box(Vector3(0, -0.105, -0.007), Vector3(0.16, 0.06, 0.008), Color("f4f7ff"))
	arms(silver, silver, pale, black, 1.06, 1.1)
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var a: Mk = m["arm" + s]; var f: Mk = m["fore" + s]; a.box(Vector3(0, -0.285, 0), Vector3(0.2, 0.05, 0.21), night); a.box(Vector3(0, -0.262, 0), Vector3(0.202, 0.012, 0.212), pale); a.box(Vector3(x * 0.088, -0.15, 0), Vector3(0.02, 0.2, 0.13), steel); lathe(f, [[-0.265, 0.19, 0.2, pale], [-0.25, 0.185, 0.195, night], [-0.12, 0.215, 0.225, pale], [-0.1, 0.22, 0.23, night], [-0.095, 0.17, 0.18, night]], 8, 0.8); lock(f, [Vector3(x * 0.1, -0.11, 0), Vector3(x * 0.14, -0.02, 0.01), Vector3(x * 0.17, 0.03, 0.03)], [0.17, 0.11, 0.0], 0.02, pale, Vector3(x, 0, 0)); f.box(Vector3(0, -0.335, -0.082), Vector3(0.1, 0.012, 0.012), slate)
	# boots to the knee. And above them, where nobody is supposed to look, still two different socks
	legs(black.lightened(0.05), black, black, pale)
	for s in ["l", "r"]: var f: Mk = m["shin" + s]; m["leg" + s].box(Vector3(0, -0.378, 0), Vector3(0.204, 0.026, 0.224), CORAL.darkened(0.1) if s == "l" else MINT.darkened(0.1)); lathe(f, [[-0.34, 0.185, 0.205, black], [-0.06, 0.205, 0.23, pale], [-0.035, 0.212, 0.238, night], [0.02, 0.215, 0.24, night]], 8, 0.85); f.at(Vector3(0, 0.01, -0.12)); f.box(Vector3.ZERO, Vector3(0.13, 0.13, 0.025), pale, 0.15); f.at(Vector3(0, -0.07, -0.118), Vector3(PI, 0, 0)); f.box(Vector3.ZERO, Vector3(0.13, 0.05, 0.022), pale, 0.1); f.at(); f.box(Vector3(0, -0.33, 0), Vector3(0.19, 0.025, 0.21), slate); f.box(Vector3(0, -0.2, -0.105), Vector3(0.016, 0.24, 0.012), slate); f.box(Vector3(0, -0.4, -0.2), Vector3(0.16, 0.085, 0.06), pale, 0.7); f.box(Vector3(0, -0.44, 0.09), Vector3(0.12, 0.07, 0.07), pale)
	# the back of it is a clock. It is half past four
	b.box(Vector3(0, 0.33, 0.2), Vector3(0.018, 0.5, 0.02), slate); b.at(Vector3(0, 0.07, 0.22), Vector3(PI * 0.5, 0, 0)); b.cyl(Vector3.ZERO, 0.155, 0.165, 0.035, pale, 14); b.cyl(Vector3(0, 0.02, 0), 0.136, 0.136, 0.014, night, 14); b.at()
	for i in 12: var a := i * TAU / 12.0; b.at(Vector3(sin(a) * 0.11, 0.07 + cos(a) * 0.11, 0.25), Vector3(0, 0, -a)); b.box(Vector3.ZERO, Vector3(0.022 if i == 5 else 0.014, 0.034 if i % 3 == 0 else 0.018, 0.01), NOTE if i == 5 else pale)
	b.at(Vector3(0, 0.028, 0.253)); b.box(Vector3.ZERO, Vector3(0.02, 0.1, 0.01), Color("e4eaf8"), 0.6); b.at(Vector3(0.022, 0.05, 0.254), Vector3(0, 0, 0.82)); b.box(Vector3.ZERO, Vector3(0.022, 0.07, 0.01), Color("e4eaf8"), 0.6); b.at(Vector3(0, 0.07, 0.255)); b.box(Vector3.ZERO, Vector3(0.03, 0.03, 0.012), G()); b.at()
	_boxes(pale, night, steel)
static func _hand(s: float, far: float, a: Color, c: Color, edge: Color, lining: Color) -> Mk:
	## One tail of the coat, long and pointed like the hand of a clock, with a fold down the middle and a bright edge.
	var d := Mk.new(); var l := [[0.0, 0.0, 0.105, 0.0], [0.28, 0.035, 0.145, 0.05], [0.58, 0.075, 0.165, 0.055], [0.84, 0.115, 0.1, 0.075], [1.0, 0.145, 0.004, 0.11]]
	var at := func(i: int, x: float, lift: float) -> Vector3: return Vector3(s * (l[i][1] + x * l[i][2]), -far * l[i][0], l[i][3] + lift)
	for i in 4:
		for q in [[-1.0, -0.82, edge, 0.0, 0.006], [-0.82, 0.0, c, 0.006, 0.03], [0.0, 0.82, a, 0.03, 0.006], [0.82, 1.0, edge, 0.006, 0.0]]: four(d, at.call(i, q[0], q[3]), at.call(i, q[1], q[4]), at.call(i + 1, q[1], q[4]), at.call(i + 1, q[0], q[3]), q[2], Vector3.BACK)
		four(d, at.call(i, -1.0, 0.0), at.call(i, 1.0, 0.0), at.call(i + 1, 1.0, 0.0), at.call(i + 1, -1.0, 0.0), lining, Vector3.FORWARD)
	return d
func _boxes(pale: Color, night: Color, steel: Color) -> void:
	## Everybody who works for her, as a crown. At five there is somebody else, on a chain of her own, and she has not had that one taken off yet.
	var k := Mk.new(); var r := 0.41; var n := 9; var spot := func(a: float) -> Vector3: return Vector3(-sin(a) * r * 1.12, cos(a) * r, 0)
	for i in n:
		var a := (i - 4) * 0.5; var q: Vector3 = spot.call(a); var t := 1.5 - absf(i - 4) * 0.17; var turn := Vector3(0, 0, a); if i < n - 1: for j in 2: rod(k, spot.call(a + j * 0.25), spot.call(a + (j + 1) * 0.25), 0.011, steel, 4)
		if i < n - 1: var w := a + 0.25; var p: Vector3 = spot.call(w); var o := p.normalized(); var side := Vector3(-o.y, o.x, 0); var far := 0.27 - absf(i - 3.5) * 0.04; var z := Vector3(0, 0, 0.016); for e in [-1.0, 1.0]: three(k, p - o * 0.05, p + o * far, p + side * 0.03 * e + z, pale, Vector3(0, 0, 1)); three(k, p - o * 0.05, p + o * far, p + side * 0.03 * e - z, pale, Vector3(0, 0, -1)); three(k, p - o * 0.05, p + side * 0.03 * e + z, p + side * 0.03 * e - z, pale, side * e); three(k, p + o * far, p + side * 0.03 * e + z, p + side * 0.03 * e - z, pale, side * e)
		if i == 4: k.at(q + Vector3(0, 0.1, 0), Vector3(0, 0, PI * 0.25)); k.box(Vector3.ZERO, Vector3(0.09, 0.09, 0.03), pale); k.box(Vector3.ZERO, Vector3(0.045, 0.045, 0.045), G())
		k.at(q, turn); k.box(Vector3.ZERO, Vector3(0.14, 0.1, 0.045) * t, pale); k.box(Vector3.ZERO, Vector3(0.112, 0.072, 0.06) * t, night); for z in [-1.0, 1.0]: k.box(Vector3(0, 0.013 * t, z * 0.032 * t), Vector3(0.078, 0.013, 0.006) * t, G()); k.box(Vector3(-0.012 * t, -0.014 * t, z * 0.032 * t), Vector3(0.05, 0.01, 0.006) * t, G())
	var end: Vector3 = spot.call(2.0); for i in 3: k.at(end + Vector3(-0.006 * i, -0.075 - i * 0.028, 0), Vector3(0, PI * 0.5 * (i % 2), 0)); k.box(Vector3.ZERO, Vector3(0.022, 0.03, 0.008), pale)
	k.at(end + Vector3(-0.02, -0.19, 0), Vector3(0, 0, 0.16)); k.box(Vector3.ZERO, Vector3(0.145, 0.1, 0.045), NOTE); k.box(Vector3.ZERO, Vector3(0.116, 0.072, 0.058), Color("fff0b0")); for z in [-1.0, 1.0]: for s in [-1.0, 1.0]: k.box(Vector3(s * 0.022, 0.014, z * 0.031), Vector3(0.012, 0.018, 0.005), COFFEE); k.box(Vector3(0, -0.016, z * 0.031), Vector3(0.05, 0.009, 0.005), COFFEE)
	k.at(); float_("chart", k, Vector3(0, 0.54, 0.3), "head", {"bob": 0.014, "hz": 1.2, "turn": Vector3(-0.12, 0, 0)})
# ------------------------------------------------------------------ 5, Lucia
func _herself() -> void:
	glow = Color("b0681c"); high = 2.75; var b: Mk = m.body; var h: Mk = m.head; var knit := Color("d2708a"); var deep := Color("b4566f"); var plum := Color("4a3a5c"); var honey := Color("c48d36"); var bark := Color("8e5826"); hair = Color("6c412c"); tip = Color("c6823f")
	gaze({"tilt": -0.05, "y": 0.214, "tall": 0.176, "wide": 0.124, "laugh": true, "spark": 1.12, "light": [Color("4e2616"), Color("84421a"), Color("b4641c"), Color("d48628"), Color("eab050")]}); brow(hair.darkened(0.4), 0.2, 0.362); blush(Color("ff8f9c"))
	for q in [[0.06, 0.128], [0.1, 0.108], [0.135, 0.138], [-0.105, 0.128], [-0.14, 0.108], [-0.045, 0.135], [0.012, 0.15]]: h.box(Vector3(q[0], q[1], -0.203), Vector3(0.012, 0.012, 0.01), Color("d08a64"))
	var q := Mk.new(); pane(q, Vector3(0, -0.006, -0.002), 0.08, 0.05, [Color("8a3a44")], 0.0, 0.75, 6); pane(q, Vector3(0, 0.0125, -0.006), 0.07, 0.013, [Color.WHITE], 0.0, 0.3, 2); pane(q, Vector3(0, -0.02, -0.006), 0.046, 0.016, [Color("e8788c")], 0.6, 0.6, 4); for s in [-1.0, 1.0]: q.at(Vector3(s * 0.046, 0.022, -0.002), Vector3(0, 0, s * 0.6)); q.box(Vector3.ZERO, Vector3(0.026, 0.012, 0.012), Color("8a3a44"))
	add("mouth", q, Vector3(0, 0.064, -0.203), "head")
	# the bob as it wants to be, with the pencil back in it, and a flower where it was
	crown(hair, 0.01); nape(hair.darkened(0.12), 0.06, 0.09); sides(hair, 0.07, -0.15, 0.045); flips(-1.95, 1.95, 9, 0.04, 0.16, 0.17, hair, 0.075, 0.51, 0.45); cheeks(0.065, 0.12); cowlick(1.15, Vector3(0.15, 0.14, 0.0), hair, tip, Vector3(0.02, 0.555, 0.0), 0.18)
	fringe(hair.lightened(0.06), [[0.16, 0.215, 0.235, 0.12], [0.07, 0.145, 0.295, 0.14], [-0.02, 0.045, 0.33, 0.13], [-0.07, -0.1, 0.3, 0.13], [-0.16, -0.205, 0.24, 0.12]], 0.455, hair.lerp(tip, 0.65))
	for i in 3: lock(h, [Vector3(-0.27, 0.36, -0.12), Vector3(-0.32, [0.42, 0.3, 0.22][i], -0.06 + i * 0.03), Vector3(-0.345, [0.47, 0.3, 0.16][i], 0.0 + i * 0.03)], [0.03, 0.08, 0.0], 0.02, Color("5c9650"), Vector3(-1, 0.2, -0.4))
	flower(h, Vector3(-0.312, 0.372, -0.155), 0.128, Color("fff0e6"), NOTE, Vector3(0, PI * 0.5 - 0.85, 0.2), 6); flower(h, Vector3(-0.3, 0.252, -0.15), 0.064, ROSE, NOTE, Vector3(0, PI * 0.5 - 0.8, 0), 5); flower(h, Vector3(-0.3, 0.462, -0.05), 0.05, NOTE, CORAL, Vector3(0, PI * 0.5 - 0.5, 0), 5)
	h.ball(Vector3(0.02, 0.5, 0.3), Vector3(0.125, 0.115, 0.1), hair.lightened(0.08), 9, 6); stick(h, Vector3(0.22, 0.65, 0.28), Vector3(-0.2, 0.37, 0.36), 0.022); for s in [-1.0, 1.0]: lock(h, [Vector3(0.02 + s * 0.04, 0.56, 0.32), Vector3(0.02 + s * 0.09, 0.64, 0.36), Vector3(0.02 + s * 0.17, 0.67, 0.4)], [0.07, 0.07, 0.0], 0.04, hair, Vector3(0, 0.3, 1), tip)
	# a jumper to disappear in: round, thick, with a collar up to her chin and cups on it, and for once it is hers
	torso(deep, plum, 0.7, 0.5); skirt(0.0, 0.34, 0.27, 0.42, CREAM.darkened(0.04), Color("d9c49a"), 16, 0.72)
	lathe(b, [[-0.125, 0.6, 0.4, knit.darkened(0.2)], [-0.055, 0.62, 0.42, knit.darkened(0.05)], [-0.03, 0.69, 0.465, knit], [0.015, 0.7, 0.47, CREAM], [0.03, 0.7, 0.468, deep], [0.17, 0.685, 0.455, CREAM], [0.185, 0.68, 0.452, knit], [0.36, 0.64, 0.42, knit.lightened(0.04)], [0.5, 0.58, 0.39, knit.lightened(0.08)], [0.6, 0.42, 0.34, knit]], 16, 0.78)
	lathe(b, [[0.575, 0.38, 0.35, deep.lightened(0.08)], [0.6, 0.46, 0.42, knit.lightened(0.12)], [0.645, 0.465, 0.425, knit.lightened(0.16)], [0.667, 0.41, 0.375, knit]], 14, 0.55)
	for i in 8: var x := (i - 3.5) * 0.07; for z in [-1.0, 1.0]: lock(b, [Vector3(x, -0.05, z * 0.211), Vector3(x, -0.118, z * 0.202)], [0.026, 0.026], 0.014, knit, Vector3(0, 0, z))
	for i in 5:
		var x := (i - 2) * 0.1
		if i % 2 == 0: b.box(Vector3(x, 0.092, -0.236), Vector3(0.058, 0.055, 0.012), CREAM); b.box(Vector3(x + 0.038, 0.096, -0.235), Vector3(0.014, 0.03, 0.01), CREAM); b.box(Vector3(x, 0.137, -0.235), Vector3(0.012, 0.02, 0.01), CREAM)
		else: heart(b, Vector3(x, 0.1, -0.236), 0.062, CORAL.lightened(0.1), Vector3.ZERO, 0.012)
	badge("LUCIA", NOTE, Color("fff4e0"), CORAL, Vector3(0.0, 0.4, -0.232), 0.0098); heart(b, Vector3(0.155, 0.43, -0.207), 0.09, CORAL, Vector3(-0.12, 0, 0.15), 0.02)
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var a: Mk = m["arm" + s]; var f: Mk = m["fore" + s]
		lathe(a, [[-0.36, 0.215, 0.225, knit], [-0.3, 0.225, 0.235, CREAM], [-0.275, 0.228, 0.24, deep], [-0.25, 0.23, 0.242, knit], [-0.06, 0.225, 0.235, knit.lightened(0.04)], [0.01, 0.2, 0.2, knit.lightened(0.08)], [0.035, 0.12, 0.13, knit]], 10, 0.72)
		lathe(f, [[-0.27, 0.17, 0.18, deep], [-0.215, 0.18, 0.19, knit.darkened(0.08)], [-0.19, 0.245, 0.255, knit.darkened(0.04)], [-0.11, 0.262, 0.272, knit], [0.0, 0.23, 0.24, knit], [0.05, 0.16, 0.17, knit]], 10, 0.72); f.box(Vector3(0, -0.325, 0), Vector3(0.14, 0.13, 0.16), skin); heart(f, Vector3(x * 0.131, -0.09, 0.01), 0.13, CORAL, Vector3(0, PI * 0.5, 0), 0.014)
	# a heart over the coffee stain, and still two different socks
	star(piece("skirtr"), Vector3(0.13, -0.235, -0.262), 0.075, COFFEE.lightened(0.15), Vector3(0.31, -0.2, 0), 0.014, 6, 0.8); heart(piece("skirtr"), Vector3(0.13, -0.235, -0.268), 0.115, CORAL, Vector3(0.31, -0.2, 0.1), 0.02)
	legs(plum, plum, Color("5fb592"), CREAM); for s in ["l", "r"]: var f: Mk = m["shin" + s]; var c := CORAL if s == "l" else MINT; f.box(Vector3(0, -0.25 if s == "r" else -0.3, 0), Vector3(0.19, 0.2 if s == "r" else 0.1, 0.21), c); f.box(Vector3(0, -0.15 if s == "r" else -0.24, 0), Vector3(0.205, 0.045, 0.225), c.lightened(0.2)); f.box(Vector3(0, -0.42, -0.2), Vector3(0.19, 0.08, 0.05), CREAM); bow(f, Vector3(0, -0.33, -0.15), 0.1, NOTE, Vector3(-PI * 0.5, 0, 0))
	# the old blazer makes a good rucksack
	b.box(Vector3(0, 0.3, 0.29), Vector3(0.46, 0.5, 0.22), honey, 0.92); b.box(Vector3(0, 0.45, 0.3), Vector3(0.48, 0.2, 0.25), honey.lightened(0.08), 0.94); b.box(Vector3(0, 0.345, 0.428), Vector3(0.46, 0.025, 0.012), bark); b.box(Vector3(0, 0.15, 0.41), Vector3(0.32, 0.18, 0.06), honey.darkened(0.08)); b.box(Vector3(0, 0.235, 0.415), Vector3(0.34, 0.035, 0.07), bark); for i in 2: b.ball(Vector3(-0.1 + i * 0.2, 0.37, 0.436), Vector3(0.026, 0.026, 0.016), CORAL, 6, 4)
	for s in [-1.0, 1.0]: lock(b, [Vector3(s * 0.19, 0.58, 0.24), Vector3(s * 0.2, 0.635, 0.08), Vector3(s * 0.2, 0.62, -0.1), Vector3(s * 0.205, 0.53, -0.195), Vector3(s * 0.215, 0.36, -0.217), Vector3(s * 0.23, 0.2, -0.225)], [0.066], 0.026, bark, Vector3(0, 0.3, -1)); b.box(Vector3(s * 0.217, 0.3, -0.226), Vector3(0.085, 0.045, 0.02), NOTE)
	# room for two on it
	b.at(Vector3(0, -0.035, 0.375), Vector3(0, 0, PI * 0.5)); b.cyl(Vector3.ZERO, 0.085, 0.085, 0.52, MINT.darkened(0.08), 10); for i in 4: b.cyl(Vector3(0, -0.21 + i * 0.14, 0), 0.089, 0.089, 0.03, CREAM, 10); for s in [-1.0, 1.0]: b.cyl(Vector3(0, s * 0.263, 0), 0.055, 0.055, 0.01, CREAM, 8)
	b.at(); for s in [-1.0, 1.0]: b.at(Vector3(s * 0.14, -0.035, 0.375), Vector3(0, 0, PI * 0.5)); b.cyl(Vector3.ZERO, 0.094, 0.094, 0.035, bark, 10); b.at(); b.box(Vector3(s * 0.14, 0.055, 0.41), Vector3(0.035, 0.1, 0.05), bark)
	note(b, Vector3(0.1, 0.16, 0.447), Vector3(0, PI, -0.1), NOTE, 0.13, 0); for s in [-1.0, 1.0]: b.box(Vector3(0.1 + s * 0.022, 0.195, 0.455), Vector3(0.012, 0.022, 0.006), COFFEE); b.at(Vector3(0.1 + s * 0.016, 0.158, 0.455), Vector3(0, 0, s * 0.5)); b.box(Vector3.ZERO, Vector3(0.036, 0.01, 0.006), COFFEE); b.at()
	# a little cup to squeeze, with a face
	var k := Mk.new(); k.box(Vector3(0, -0.03, 0), Vector3(0.012, 0.07, 0.012), CREAM); k.cyl(Vector3(0, -0.155, 0), 0.072, 0.095, 0.16, CREAM, 8); k.cyl(Vector3(0, -0.07, 0), 0.105, 0.095, 0.03, COFFEE.lightened(0.1), 8); k.cyl(Vector3(0, -0.185, 0), 0.083, 0.088, 0.045, ROSE, 8)
	for z in [-1.0, 1.0]: for s in [-1.0, 1.0]: k.box(Vector3(s * 0.033, -0.13, z * 0.092), Vector3(0.016, 0.026, 0.012), INK); k.box(Vector3(s * 0.056, -0.152, z * 0.084), Vector3(0.022, 0.012, 0.012), ROSE)
	for s in [-1.0, 1.0]: rod(k, Vector3(s * 0.035, -0.22, 0), Vector3(s * 0.045, -0.29, -0.01), 0.02, CREAM.darkened(0.1))
	hang("plush", k, Vector3(-0.27, 0.2, 0.33), "body", {"free": 0.12, "lift": 1.0, "soft": 1.3})
