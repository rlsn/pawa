extends Guise
## VALENTINA, THE MOST RECOMMENDED. A ring light for a halo and screens for wings: everything about her is there to be seen, and seen again. The soles are as
## high as the posters promise, the dress is pinned together at the back because nobody films that, and the applause hangs from her belt on a tape.
## "home" is who was underneath: shorter, brown eyed, in a hoodie from the soup place, with a plant in the pocket that never claps.

const HAIR := Color("e070b6"); const LILAC := Color("9a7ce4"); const ROSE := Color("c92f78"); const HOT := Color("f03a80"); const PALE := Color("f6cede"); const VELVET := Color("74389a"); const VELVET2 := Color("5d2b82"); const PLUM := Color("5c2a63"); const SUN := Color("ffc533"); const RED := Color("e8283c")
const ROOT := Color("7a4638"); const KNIT := Color("a98fd8"); const KNIT2 := Color("8a6ebe"); const CREAM := Color("f6e6cf"); const JEANS := Color("56618f")
const GLOSS := Color("f5a9d8"); const FROST := Color("f3a9cb"); const GLOVE := Color("eda2ca"); const TIGHTS := Color("8a68d2"); const LINING := Color("9a4fb0")

func wear() -> void:
	if form == "home": _home()
	else: _show()

# ------------------------------------------------------------------ on air
func _show() -> void:
	glow = Color("ff4aa6"); skin = Color("ffe0d0"); winks = true; high = 2.72; skull(); gaze({"tall": 0.168, "tilt": 0.05, "spark": 0.0, "lash": Color("7a2452"), "light": [Color("6a1848"), Color("a02a74"), Color("d0489c"), Color("f080c8")]}); _hearts(); brows(HAIR.darkened(0.3), 0.12, 0.345, 0.012); blush(Color("ff7ab0")); _beam()
	var h: Mk = m.head; cap(HAIR, 0.2); nape(HAIR.darkened(0.08), 0.03); sides(HAIR.darkened(0.05), 0.02, -0.15)
	var fr := [[-0.17, -0.2, 0.235, 0.11], [-0.1, -0.145, 0.3, 0.13], [-0.01, -0.05, 0.325, 0.14], [0.16, 0.185, 0.24, 0.13], [0.08, 0.07, 0.3, 0.15]]; fringe(HAIR, fr, 0.447, HAIR.lightened(0.07))
	for q in fr: var u := Vector3(lerpf(q[0], q[1], 0.45), 0.422, -0.256); var w := Vector3(q[1], q[2], -0.246); var wide: float = q[3]; lock(h, [u.lerp(w, 0.04), u.lerp(w, 0.34)], [wide * 0.6, wide * 0.42], 0.014, GLOSS, Vector3(0, 0.15, -1))      # the shine that goes round the whole head
	heart(h, Vector3(0.14, 0.115, -0.207), 0.066, HOT, Vector3(0, 0, 0.2), 0.012); star(h, Vector3(-0.15, 0.43, -0.272), 0.066, SUN, Vector3(0, 0.1, 0.3), 0.03); star(h, Vector3(-0.235, 0.375, -0.262), 0.036, WHITE, Vector3(0, 0.3, 0), 0.03)
	for s in [-1.0, 1.0]:
		var q := Mk.new(); lock(q, [Vector3(0, 0.05, 0.02), Vector3(s * 0.045, -0.14, -0.03), Vector3(s * 0.015, -0.32, -0.04), Vector3(s * 0.04, -0.47, -0.05), Vector3(s * 0.1, -0.56, -0.05), Vector3(s * 0.155, -0.53, -0.05), Vector3(s * 0.14, -0.47, -0.05)], [0.1, 0.12, 0.1, 0.085, 0.065, 0.045, 0.0], 0.06, HAIR, Vector3(s * 0.55, 0, -1), LILAC)
		lock(q, [Vector3(s * 0.02, 0.05, 0.07), Vector3(s * 0.045, -0.12, 0.05), Vector3(s * 0.03, -0.26, 0.03), Vector3(s * 0.06, -0.37, 0.02)], [0.09, 0.1, 0.07, 0.0], 0.05, HAIR.darkened(0.08), Vector3(s, 0, -0.4), LILAC); hang("lock" + ("l" if s < 0.0 else "r"), q, Vector3(s * 0.212, 0.37, -0.15), "head", {"front": true, "free": 0.03, "side": 0.6})
		for i in 4:      # combed back, and up to the bow
			var y := 0.07 + i * 0.095; var far := Vector3(-0.235, y + 0.07, 0.235) if s < 0.0 else Vector3(0.236, 0.4 + i * 0.03, 0.12); lock(h, [Vector3(s * 0.235, y - 0.03, -0.14), Vector3(s * 0.258, lerpf(y, far.y, 0.4), lerpf(-0.14, far.z, 0.45)), far], [0.06, 0.115, 0.1], 0.045, [HAIR.darkened(0.1), HAIR, HAIR.lightened(0.06), HAIR][i], Vector3(s, 0, 0))
		heart(h, Vector3(s * 0.285, 0.14, -0.045), 0.11, PALE, Vector3(0, PI * 0.5, 0), 0.03); heart(h, Vector3(s * 0.292, 0.142, -0.045), 0.07, G(), Vector3(0, PI * 0.5, 0), 0.036)
	_swept(h)
	for i in 6: var x := (i - 2.5) * 0.077; var y: float = [-0.1, -0.16, -0.11, -0.19, -0.13, -0.09][i]; var o := signf(x); lock(h, [Vector3(x, 0.08, 0.235), Vector3(x * 1.05, -0.02, 0.262), Vector3(x * 1.15, y * 0.75, 0.245), Vector3(x * 1.2 + o * 0.05, y, 0.28)], [0.085, 0.095, 0.07, 0.0], 0.05, HAIR.darkened(0.06 * (i % 2)), Vector3(0, 0, 1), LILAC)      # too short for it
	# the tail: one, to the knee, thick as an arm, with the biggest bow there is
	var t := Mk.new(); var ca := [HAIR, HAIR.darkened(0.1), HAIR.lightened(0.16), HAIR.darkened(0.04), HAIR.lightened(0.06), HAIR.darkened(0.13)]; var cb := HAIR.lerp(LILAC, 0.45); var cc := LILAC.lightened(0.05)
	sheaf(t, [Vector3(-0.05, -0.02, 0), Vector3(0.05, 0.075, 0), Vector3(0.18, 0.08, 0.005), Vector3(0.28, -0.02, 0.01), Vector3(0.335, -0.2, 0.02), Vector3(0.33, -0.38, 0.03), Vector3(0.3, -0.54, 0.03)], [0.06, 0.085, 0.125, 0.15, 0.165, 0.16, 0.145], 0.0, 1.1, ca, HAIR, HAIR)
	lock(t, [Vector3(0.16, 0.19, 0.03), Vector3(0.33, 0.15, 0.03), Vector3(0.47, 0.0, 0.04), Vector3(0.53, -0.18, 0.04), Vector3(0.6, -0.27, 0.05), Vector3(0.67, -0.24, 0.05)], [0.06, 0.1, 0.11, 0.09, 0.06, 0.0], 0.06, HAIR.lightened(0.1), Vector3(0, 0, 1)); hang("tail", t, Vector3(0.24, 0.44, 0.13), "head", {"lift": 0.3, "free": 0.03, "side": 0.6})
	var u2 := Mk.new(); sheaf(u2, [Vector3(0, 0.05, 0), Vector3(-0.01, -0.08, 0.0), Vector3(0.0, -0.24, 0.01), Vector3(0.05, -0.4, 0.01), Vector3(0.08, -0.52, 0.0)], [0.14, 0.145, 0.14, 0.125, 0.11], 1.1, 2.2, ca, HAIR, cb)
	for q in [[Vector3(0.11, 0.0, -0.03), 1.0, 0.36, 0.1], [Vector3(-0.1, -0.06, 0.05), -1.0, 0.34, 0.09], [Vector3(0.12, -0.16, 0.05), 1.0, 0.36, 0.08]]: var o: Vector3 = q[0]; var x: float = q[1]; var y: float = q[2]; var w: float = q[3]; lock(u2, [o, o + Vector3(x * 0.03, -y * 0.4, 0), o + Vector3(x * 0.04, -y * 0.75, 0), o + Vector3(x * 0.1, -y, 0), o + Vector3(x * 0.17, -y * 0.93, 0)], [w, w * 1.1, w * 0.8, w * 0.5, 0.0], 0.06, HAIR.lightened(0.08), Vector3(0, 0, 1), LILAC.lightened(0.1))
	u2.at(Vector3(0, 0.0, 0)); u2.cyl(Vector3.ZERO, 0.165, 0.165, 0.05, HOT, 10); u2.at(); for z in [-0.165, 0.165]: star(u2, Vector3(-0.02, 0.0, z), 0.085, SUN, Vector3.ZERO, 0.03)
	hang("tail2", u2, Vector3(0.3, -0.54, 0.03), "tail", {"lift": 0.28, "free": 0.04, "side": 0.6})
	var v := Mk.new(); sheaf(v, [Vector3(-0.01, 0.05, 0), Vector3(0.0, -0.08, 0), Vector3(0.05, -0.2, 0), Vector3(0.16, -0.255, 0), Vector3(0.27, -0.2, 0), Vector3(0.285, -0.09, 0), Vector3(0.2, -0.04, 0), Vector3(0.145, -0.1, 0), Vector3(0.18, -0.14, 0)], [0.11, 0.108, 0.1, 0.085, 0.07, 0.055, 0.042, 0.028, 0.0], 2.2, 4.0, ca, cb, cc)
	lock(v, [Vector3(-0.05, 0.02, 0.03), Vector3(-0.08, -0.14, 0.03), Vector3(-0.05, -0.26, 0.03), Vector3(0.02, -0.36, 0.03), Vector3(0.1, -0.37, 0.03)], [0.09, 0.09, 0.07, 0.045, 0.0], 0.05, cb, Vector3(0, 0, 1), cc.lightened(0.15))
	hang("tail3", v, Vector3(0.085, -0.52, 0), "tail2", {"lift": 0.25, "free": 0.06, "side": 0.6})
	big_bow(h, Vector3(0.2, 0.585, 0.0), 0.6, HOT, Vector3(0, -0.2, -0.2)); star(h, Vector3(0.17, 0.58, -0.135), 0.1, SUN, Vector3(0, -0.25, -0.1), 0.05); star(h, Vector3(0.22, 0.58, 0.125), 0.09, SUN, Vector3(0, -0.2, 0.1), 0.05)
	_ring(); for s in [-1.0, 1.0]: _wing(s)
	_gown()

func _swept(k: Mk) -> void:
	## The back of her head: a fan of strands, all on their way to the same place, with the shine across them.
	var tie := Vector3(0.2, 0.475, 0.2); var rim := [Vector3(0.232, 0.24, 0.2), Vector3(0.225, 0.02, 0.235), Vector3(0.0, -0.02, 0.25), Vector3(-0.21, 0.02, 0.24), Vector3(-0.238, 0.22, 0.22), Vector3(-0.232, 0.43, 0.215), Vector3(-0.17, 0.53, 0.19), Vector3(0.02, 0.565, 0.16)]; var n := 24; var l := []
	for i in n + 1:
		var f := i / float(n) * (rim.size() - 1); var o := mini(int(f), rim.size() - 2); var q: Vector3 = (rim[o] as Vector3).lerp(rim[o + 1], f - o); var bend := Vector3(-0.02, 0.05, 0) * smoothstep(0.1, 0.5, i / float(n)); var ridge := 0.01 if i % 2 else -0.008
		l.append([0.0, 0.2, 0.42, 0.52, 0.78, 1.0].map(func(t): return q.lerp(tie, t) + bend * sin(t * PI) + Vector3(0, 0, sin(minf(t * 1.25, 1.0) * PI * 0.72) * 0.085 + ridge * (1.0 - t))))
	for i in n: for j in 5: var c := [HAIR.darkened(0.1), HAIR.lightened(0.06), HAIR, HAIR.lightened(0.15), HAIR.darkened(0.05), HAIR.lightened(0.1)][(i / 2) % 6] as Color; four(k, l[i][j], l[i + 1][j], l[i + 1][j + 1], l[i][j + 1], GLOSS if j == 2 and i > 4 and i < 19 else c, Vector3(0, 0, 1))
func sheaf(k: Mk, way: Array, fat: Array, from: float, to: float, tones: Array, a: Color, b: Color) -> void:
	## A thick tail of hair: strands side by side all round it, which wind about each other on the way. fat: how thick it is at each point. It fades from a to b.
	var n := tones.size(); var l := []; var z := way.size()
	for j in z:
		var t: Vector3 = ((way[mini(j + 1, z - 1)] as Vector3) - way[maxi(j - 1, 0)]).normalized(); var x := Vector3(-t.y, t.x, 0).normalized(); var y := t.cross(x); var r := []; var w: float = fat[j]
		for i in n * 2: var g := i * PI / n + lerpf(from, to, float(j) / (z - 1)); r.append((way[j] as Vector3) + (x * cos(g) + y * sin(g) * 0.85) * w * (1.08 if i % 2 else 0.84))
		l.append(r)
	for j in z - 1:
		var f := (j + 0.5) / (z - 1)
		for i in n * 2: var q := (i + 1) % (n * 2); var tone: Color = tones[i / 2]; var c := Color(tone.r + lerpf(a.r, b.r, f) - HAIR.r, tone.g + lerpf(a.g, b.g, f) - HAIR.g, tone.b + lerpf(a.b, b.b, f) - HAIR.b).clamp(); four(k, l[j][i], l[j][q], l[j + 1][q], l[j + 1][i], c, (l[j][i] as Vector3) + l[j][q] - (way[j] as Vector3) * 2.0)
	for i in n * 2: var q := (i + 1) % (n * 2); three(k, way[0], l[0][i], l[0][q], a, (way[0] as Vector3) - way[1]); three(k, way[-1], l[-1][i], l[-1][q], b, (way[-1] as Vector3) - way[-2])
func _ring() -> void:
	## The light she takes with her: bright from both sides, with a crown of rays, three glints, and a phone in it that films.
	const R := 0.5; var r := Mk.new(); r.at(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)); r.torus(Vector3.ZERO, R, 0.055, G(), 28, 6); r.at()
	for i in 28: var u := Vector3(cos(i * TAU / 28.0), sin(i * TAU / 28.0), 0); var w := Vector3(cos((i + 1) * TAU / 28.0), sin((i + 1) * TAU / 28.0), 0); for z in [-0.052, 0.052]: var q := Vector3(0, 0, z); four(r, u * (R - 0.018) + q, w * (R - 0.018) + q, w * (R + 0.018) + q, u * (R + 0.018) + q, Color.WHITE, q)
	for i in 13: var a := 0.42 + i * (PI - 0.84) / 12.0; var long := 0.15 if i % 2 == 0 else 0.085; r.at(Vector3(cos(a), sin(a), 0) * (R + 0.085 + long * 0.5), Vector3(0, 0, a - PI * 0.5)); r.cyl(Vector3.ZERO, 0.019, 0.0, long, G(), 4, false)
	for q in [[2.45, 0.12], [-0.5, 0.09], [-2.2, 0.075]]: var a: float = q[0]; var w: float = q[1]; star(r, Vector3(cos(a), sin(a), 0) * R, w, Color.WHITE, Vector3(0, 0, 0.2), 0.14, 4, 0.3)
	var p := Vector3(cos(2.0), sin(2.0), 0); var turn := Vector3(0, 0, 2.0 - PI * 0.5); r.at(p * (R + 0.15), turn); r.box(Vector3.ZERO, Vector3(0.12, 0.19, 0.03), PLUM); r.box(Vector3(0, 0, 0.012), Vector3(0.095, 0.16, 0.015), LILAC); r.box(Vector3(0, 0, 0.018), Vector3(0.095, 0.03, 0.01), G()); r.box(Vector3(0.03, 0.06, -0.018), Vector3(0.034, 0.034, 0.02), PALE); r.box(Vector3(-0.032, 0.066, -0.018), Vector3(0.02, 0.02, 0.02), RED); r.at(p * (R + 0.03), turn); r.box(Vector3.ZERO, Vector3(0.08, 0.07, 0.13), SUN); r.at()
	rod(r, Vector3(-0.3, -0.4, 0), Vector3(-0.33, -0.62, -0.03), 0.014, PLUM, 5); rod(r, Vector3(-0.33, -0.62, -0.03), Vector3(-0.245, -0.88, -0.17), 0.014, PLUM, 5); r.ball(Vector3(-0.33, -0.62, -0.03), Vector3.ONE * 0.03, SUN, 5, 3)
	float_("ring", r, Vector3(0, 0.97, 0.35), "body", {"bob": 0.012, "hz": 1.6})

func _hearts() -> void:
	## What sparkles in her eyes.
	for q in extra: if q[0] in ["eyel", "eyer"]: heart(q[1], Vector3(0.012, 0.026, -0.016), 0.066, Color.WHITE, Vector3.ZERO, 0.01); pane(q[1], Vector3(-0.026, -0.04, -0.013), 0.022, 0.024, [Color.WHITE], 0.5, 0.5, 3)
func _beam() -> void:
	## The smile from the poster.
	var q := Mk.new(); var l := [Vector2(-0.064, 0.022), Vector2(-0.034, 0.013), Vector2(0.034, 0.013), Vector2(0.064, 0.022), Vector2(0.05, -0.012), Vector2(0.02, -0.03), Vector2(-0.02, -0.03), Vector2(-0.05, -0.012)]; slab(q, PackedVector2Array(l), Vector3.ZERO, Vector3.ZERO, 0.012, Color("a82a50")); slab(q, PackedVector2Array(l.map(func(v): return Vector2(v.x * 0.84, v.y * 0.72 + 0.001))), Vector3.ZERO, Vector3.ZERO, 0.022, Color.WHITE); add("mouth", q, Vector3(0, 0.083, -0.203), "head")
func _wing(s: float) -> void:
	## Three screens that follow her around. They only ever show what she hopes for.
	var k := Mk.new(); var l := [[0.66, 0.8, 1.16], [0.16, 0.82, 1.04], [-0.33, 0.7, 0.84]]
	for i in 3:
		var a: float = l[i][0]; var z: float = l[i][2]; var p := Vector3(s * cos(a) * l[i][1], sin(a) * l[i][1], 0.03 * i); var turn := Vector3(0, 0, s * (a - 0.1) * 0.7); var lit := i % 2 == (0 if s < 0.0 else 1)
		_pane(k, p, Vector2(0.27, 0.215) * z, 0.03, [HOT, PALE, LILAC, HOT][i], turn); _pane(k, p, Vector2(0.226, 0.17) * z, 0.042, G() if lit else PLUM, turn, true); var c := ROSE if lit else G()
		match (i + (0 if s < 0.0 else 2)) % 4:
			0: heart(k, p, 0.12 * z, c, turn, 0.055)
			1: _thumb(k, p, z, c, turn)
			2: _eye(k, p, z, c, turn, lit)
			3: star(k, p, 0.072 * z, c, turn, 0.055)
		k.at()
	beat("wing" + ("l" if s < 0.0 else "r"), k, Vector3(s * 0.1, 0.46, 0.3), "body", {"axis": Vector3(0, 1, 0), "by": 0.14, "hz": 1.7, "run": 0.8, "ph": 0.0 if s < 0.0 else PI, "turn": Vector3(0, -s * 0.15, 0)})
static func _pane(k: Mk, p: Vector3, s: Vector2, deep: float, c: Color, turn: Vector3, flat := false) -> void:
	## A screen with the corners taken off.
	var x := s.x * 0.5; var y := s.y * 0.5; var q := s.y * 0.17; var l := PackedVector2Array([Vector2(-x, y - q), Vector2(-x + q, y), Vector2(x - q, y), Vector2(x, y - q), Vector2(x, -y + q), Vector2(x - q, -y), Vector2(-x + q, -y), Vector2(-x, -y + q)])
	if not flat: slab(k, l, p, turn, deep, c); return
	k.at(p, turn); for w in [-0.5, 0.5]: for i in 8: three(k, Vector3(0, 0, deep * w), Vector3(l[i].x, l[i].y, deep * w), Vector3(l[(i + 1) % 8].x, l[(i + 1) % 8].y, deep * w), c, Vector3(0, 0, w))
	k.at()
static func _thumb(k: Mk, p: Vector3, z: float, c: Color, turn: Vector3) -> void: k.at(p, turn); k.box(Vector3(0.012, -0.02, 0) * z, Vector3(0.075, 0.07, 0.055) * z, c); k.box(Vector3(-0.005, 0.035, 0) * z, Vector3(0.03, 0.06, 0.055) * z, c); k.box(Vector3(-0.05, -0.02, 0) * z, Vector3(0.025, 0.075, 0.055) * z, c)
static func _eye(k: Mk, p: Vector3, z: float, c: Color, turn: Vector3, lit: bool) -> void: slab(k, PackedVector2Array([Vector2(-0.08, 0), Vector2(-0.04, 0.038), Vector2(0.04, 0.038), Vector2(0.08, 0), Vector2(0.04, -0.038), Vector2(-0.04, -0.038)]), p, turn, 0.055, c); k.at(p, turn); k.box(Vector3.ZERO, Vector3(0.04, 0.05, 0.07) * z, G() if lit else PLUM)

func _gown() -> void:
	var b: Mk = m.body; b.at(); b.box(Vector3(0, 0.45, 0), Vector3(0.52, 0.32, 0.335), VELVET, 0.92); b.box(Vector3(0, 0.18, 0), Vector3(0.44, 0.24, 0.31), VELVET, 1.17); b.box(Vector3(0, -0.02, 0), Vector3(0.46, 0.16, 0.31), VELVET2)
	b.box(Vector3(0, 0.45, -0.165), Vector3(0.27, 0.3, 0.02), PALE, 1.05); b.box(Vector3(0, 0.18, -0.15), Vector3(0.2, 0.26, 0.026), PALE, 1.33); for i in 3: b.at(Vector3(0, 0.2 + i * 0.1, -0.17 - 0.012 * mini(i, 1)), Vector3(0, 0, PI * 0.25)); b.box(Vector3.ZERO, Vector3(0.05, 0.05, 0.016), ROSE)
	b.at()
	for s in [-1.0, 1.0]: lock(b, [Vector3(s * 0.2, 0.62, -0.12), Vector3(s * 0.175, 0.46, -0.19), Vector3(s * 0.12, 0.28, -0.185), Vector3(s * 0.05, 0.1, -0.18)], [0.085, 0.09, 0.07, 0.05], 0.03, HOT, Vector3(0, 0, -1)); lock(b, [Vector3(s * 0.155, 0.62, -0.13), Vector3(s * 0.126, 0.46, -0.195), Vector3(s * 0.082, 0.28, -0.19), Vector3(s * 0.022, 0.1, -0.182)], [0.014], 0.03, SUN, Vector3(0, 0, -1))
	frill(b, 0.635, 0.07, 0.2, 0.29, PALE, FROST, 20, 0.85); b.cyl(Vector3(0, 0.655, 0), 0.155, 0.15, 0.05, PLUM, 10); heart(b, Vector3(0, 0.615, -0.2), 0.1, SUN, Vector3.ZERO, 0.03); heart(b, Vector3(0, 0.617, -0.212), 0.062, RED, Vector3.ZERO, 0.03)
	b.at(Vector3(-0.135, 0.42, -0.215), Vector3(0, 0, 0.1)); b.box(Vector3.ZERO, Vector3(0.19, 0.09, 0.025), RED); b.box(Vector3.ZERO, Vector3(0.205, 0.105, 0.015), PALE); b.at(); _print(b, "LIVE", Vector3(-0.135, 0.42, -0.229), 0.0105, Color.WHITE, Vector3(0, PI, -0.1))
	# three layers, and over them a long train of evening with stars in it, for the camera behind
	var fl := Mk.new(); var fr := Mk.new(); knee("skirtl", fl, Vector3(0, 0.06, 0), "l"); knee("skirtr", fr, Vector3(0, 0.06, 0), "r")
	_layer(fl, fr, -0.01, 0.3, 0.255, 0.45, LILAC, LILAC.lightened(0.14), PALE); _layer(fl, fr, -0.005, 0.222, 0.26, 0.425, PALE, FROST, HOT); _layer(fl, fr, 0.0, 0.14, 0.265, 0.388, HOT, ROSE, SUN)
	b.box(Vector3(0, 0.07, 0), Vector3(0.48, 0.06, 0.345), PLUM); heart(b, Vector3(0, 0.07, -0.2), 0.16, SUN, Vector3.ZERO, 0.04); heart(b, Vector3(0, 0.072, -0.215), 0.085, G(), Vector3.ZERO, 0.03)
	_train()
	# laced up, as far as the lace went. What nobody films: the rest is held with clips, and there is a box that runs it all
	b.box(Vector3(0, 0.33, 0.165), Vector3(0.12, 0.5, 0.016), ROSE); for s in [-1.0, 1.0]: b.box(Vector3(s * 0.064, 0.34, 0.172), Vector3(0.018, 0.48, 0.02), SUN)
	for i in 3: for s in [-1.0, 1.0]: b.at(Vector3(0, 0.165 + i * 0.055, 0.178 + 0.004 * s), Vector3(0, 0, s * 0.5)); b.box(Vector3.ZERO, Vector3(0.14, 0.02, 0.01), PALE)
	b.at(); for i in 2: var y := 0.34 + i * 0.075; b.box(Vector3(0, y, 0.187), Vector3(0.15, 0.05, 0.03), [Color("35b8c8"), SUN][i], 0.8); b.at(Vector3(0, y, 0.21), Vector3(0.5, 0, 0)); b.box(Vector3.ZERO, Vector3(0.07, 0.06, 0.012), PLUM); b.at()
	b.box(Vector3(-0.235, 0.1, 0.14), Vector3(0.06, 0.15, 0.11), PLUM); b.box(Vector3(-0.268, 0.13, 0.14), Vector3(0.01, 0.02, 0.05), G()); rod(b, Vector3(-0.2, 0.17, 0.17), Vector3(-0.07, 0.42, 0.185), 0.008, PLUM, 4)
	big_bow(b, Vector3(0, 0.075, 0.235), 0.34, HOT, Vector3(0, 0, 0), false); star(b, Vector3(0, 0.075, 0.28), 0.06, SUN, Vector3.ZERO, 0.03)
	# one sleeve for the slow songs, one for the fast ones
	arm("l", VELVET, VELVET, PALE, GLOVE); arm("r", skin, GLOVE, SUN, GLOVE)
	var l: Mk = m.forel; _cuff(l, -0.07, 0.2, 0.09, 0.19, PALE, FROST); _cuff(l, -0.06, 0.13, 0.088, 0.165, HOT, ROSE); l.box(Vector3(0, -0.06, 0), Vector3(0.165, 0.03, 0.175), SUN); star(m.arml, Vector3(-0.095, -0.14, 0), 0.065, SUN, Vector3(0, PI * 0.5, 0), 0.02); star(m.arml, Vector3(-0.092, -0.27, 0.035), 0.035, WHITE, Vector3(0, PI * 0.5, 0.3), 0.02)
	var q: Mk = m.armr; q.ball(Vector3(0.01, -0.04, 0), Vector3(0.16, 0.13, 0.15), VELVET, 8, 5); frill(q, -0.1, 0.07, 0.11, 0.16, PALE, FROST, 14, 1.0); m.forer.box(Vector3(0, -0.01, 0), Vector3(0.17, 0.05, 0.18), ROSE); heart(m.forer, Vector3(0.08, -0.13, 0), 0.085, HOT, Vector3(0, PI * 0.5, 0), 0.02)
	# boots up to there, on heels up to there
	for s in ["l", "r"]:
		var g: Mk = m["leg" + s]; var f: Mk = m["shin" + s]; var x := -1.0 if s == "l" else 1.0
		g.box(Vector3(0, -0.17, 0), Vector3(0.188, 0.34, 0.208), TIGHTS); g.box(Vector3(0, -0.365, 0), Vector3(0.196, 0.1, 0.216), HOT, 1.05); g.box(Vector3(0, -0.315, 0), Vector3(0.222, 0.034, 0.242), SUN); star(g, Vector3(0, -0.345, -0.118), 0.06, WHITE, Vector3.ZERO, 0.02)
		f.box(Vector3(0, -0.16, 0), Vector3(0.142, 0.34, 0.16), HOT, 1.38); star(f, Vector3(x * 0.094, -0.09, 0.02), 0.075, WHITE, Vector3(0, PI * 0.5, 0), 0.02); star(f, Vector3(x * 0.084, -0.21, -0.02), 0.045, SUN, Vector3(0, PI * 0.5, 0.3), 0.02)
		for y in 3: f.box(Vector3(0, -0.06 - y * 0.085, -0.108 + y * 0.0085), Vector3(0.11 - y * 0.012, 0.022, 0.012), PALE)
		f.at(Vector3(0, -0.355, -0.03), Vector3(-0.24, 0, 0)); f.box(Vector3.ZERO, Vector3(0.158, 0.1, 0.24), HOT, 0.9); f.at(); f.box(Vector3(0, -0.385, -0.145), Vector3(0.19, 0.075, 0.2), HOT, 0.8); f.box(Vector3(0, -0.442, -0.135), Vector3(0.2, 0.056, 0.225), ROSE); f.box(Vector3(0, -0.418, -0.135), Vector3(0.206, 0.018, 0.231), G()); f.box(Vector3(0, -0.415, 0.07), Vector3(0.07, 0.11, 0.07), SUN, 1.7); star(f, Vector3(0, -0.375, -0.243), 0.05, SUN, Vector3(-0.1, 0, 0), 0.02)
	# the applause. The other side is rain
	var c := Mk.new(); c.cyl(Vector3(0, -0.03, 0), 0.007, 0.007, 0.07, SUN, 4); c.at(Vector3(0, -0.12, 0), Vector3(0, 0, 0.12)); c.box(Vector3.ZERO, Vector3(0.17, 0.11, 0.03), LILAC); c.box(Vector3(0, 0.012, 0), Vector3(0.14, 0.055, 0.036), PALE); for x in [-0.035, 0.035]: c.box(Vector3(x, 0.008, 0), Vector3(0.028, 0.028, 0.044), PLUM)
	c.at(); hang("tape", c, Vector3(-0.19, -0.02, -0.3), "skirtl", {"free": 0.06, "front": true, "soft": 1.4})

func _layer(fl: Mk, fr: Mk, y: float, far: float, top: float, hem: float, a: Color, b: Color, edge: Color) -> void:
	## One ruffle of the skirt, in waves, with a seam of another colour. Its front goes up with the knees.
	var n := 28; var l := []
	for i in n: var g := i * TAU / n; var w := 1.0 if i % 2 else 0.89; var u := Vector3(cos(g), 0, sin(g) * 0.75); l.append([Vector3(0, y, 0) + u * top, Vector3(0, y - far * (1.0 if i % 2 else 0.94), 0) + u * hem * w, u])
	for i in n:
		var p: Array = l[i]; var q: Array = l[(i + 1) % n]; var g := (i + 0.5) * TAU / n; var front := -sin(g) > 0.45; var k: Mk = (fl if cos(g) < 0.0 else fr) if front else m.body; var o := Vector3.ZERO if front else Vector3(0, 0.06, 0); var out: Vector3 = p[2] + q[2]; var e: Vector3 = ((p[1] as Vector3) - p[0]) * 0.07; var f: Vector3 = ((q[1] as Vector3) - q[0]) * 0.07
		four(k, o + p[0], o + q[0], o + q[1], o + p[1], a if i % 2 else b, out); four(k, o + p[1], o + q[1], o + q[1] + f, o + p[1] + e, edge, out); if a != LILAC: continue
		var c := b.darkened(0.3); four(k, o + p[0] * 0.97, o + q[0] * 0.97, o + q[1] * 0.985 + f, o + p[1] * 0.985 + e, c, -out)
func _train() -> void:
	## From the hips round the back, longest in the middle. Outside it is a night with stars, and the seam foams.
	var k := Mk.new(); var n := 18; var l := []; var rows := [0.0, 0.3, 0.68, 0.9, 1.0]; var spot := func(g: float, v: float, more: float) -> Vector3: var long := lerpf(0.83, 0.4, pow(absf(g) / 1.6, 1.25)); var r := lerpf(0.3, 0.535, pow(v, 0.72)) + more; return Vector3(sin(g) * r, -long * v, cos(g) * r * 0.84 - 0.12)
	for i in n + 1: var g := lerpf(-1.6, 1.6, i / float(n)); var w := 0.018 if i % 2 else -0.018; l.append(rows.map(func(v): return spot.call(g, v, w * v * (1.0 if v < 0.85 else 1.9))))
	for i in n:
		for j in 4: var a: Vector3 = l[i][j]; var b: Vector3 = l[i + 1][j]; var d: Vector3 = l[i + 1][j + 1]; var e: Vector3 = l[i][j + 1]; var out := Vector3(a.x + b.x, 0.1, a.z + b.z + 0.24); var c: Color = [VELVET, VELVET, VELVET.lerp(LILAC, 0.35), PALE][j]; four(k, a, b, d, e, c if i % 2 else c.darkened(0.09) if j < 3 else FROST, out); var z := Vector3(out.x, 0, out.z).normalized() * 0.01; four(k, a - z, b - z, d - z, e - z, LINING if i % 2 else LINING.darkened(0.08), -out)
		var p: Vector3 = l[i][3]; var q: Vector3 = l[i + 1][3]; var up := Vector3(0, 0.022, 0); var o := Vector3(p.x + q.x, 0, p.z + q.z + 0.24); var s := o.normalized() * 0.008; four(k, p + s, q + s, q + s + up, p + s + up, SUN, o)
	for q in [[-0.95, 0.5, 0.04], [-0.55, 0.72, 0.055], [-0.3, 0.44, 0.036], [0.0, 0.68, 0.075], [0.3, 0.5, 0.036], [0.55, 0.74, 0.055], [0.95, 0.52, 0.04]]: var g: float = q[0]; k.at(spot.call(g, q[1], 0.03), Vector3(-0.3, g, 0.2)); for i in 10: var o: float = q[2]; var e := PI * 0.5 + i * PI / 5.0; var w := e + PI / 5.0; three(k, Vector3.ZERO, Vector3(cos(e), sin(e), 0) * o * (1.0 if i % 2 == 0 else 0.45), Vector3(cos(w), sin(w), 0) * o * (0.45 if i % 2 == 0 else 1.0), WHITE if absf(g) == 0.3 else SUN, Vector3.BACK)
	k.at()
	hang("train", k, Vector3(0, 0.055, 0.12), "body", {"turn": Vector3(-0.1, 0, 0), "lift": 0.5, "free": 0.02, "side": 0.4})
static func _print(k: Mk, w: String, p: Vector3, px: float, c: Color, turn: Vector3) -> void:
	## Letters like word(), but only printed on.
	k.at(p, turn)
	for i in w.length(): for q in 15: if FONT[w[i]][q] == "1": var o := Vector3((i * 4 + q % 3 - (w.length() * 4 - 2) * 0.5) * px, (2 - q / 3) * px, 0); var x := Vector3(px * 0.5, 0, 0); var y := Vector3(0, px * 0.5, 0); four(k, o - x - y, o + x - y, o + x + y, o - x + y, c, Vector3(0, 0, 1))
	k.at()
func _cuff(k: Mk, y: float, far: float, top: float, hem: float, a: Color, b: Color) -> void:
	## A wide end of a sleeve. One looks into it from below, and it is pink in there.
	var n := 14; var l := []; for i in n: var u := Vector3(cos(i * TAU / n), 0, sin(i * TAU / n)); l.append([Vector3(0, y, 0) + u * top, Vector3(0, y - far * (1.0 if i % 2 else 0.93), 0) + u * hem * (1.0 if i % 2 else 0.88), u])
	for i in n: var p: Array = l[i]; var q: Array = l[(i + 1) % n]; four(k, p[0], q[0], q[1], p[1], a if i % 2 else b, p[2] + q[2]); three(k, Vector3(0, y - far + 0.09, 0), p[1], q[1], HOT.darkened(0.25), Vector3.DOWN)

static func big_bow(k: Mk, p: Vector3, s: float, c: Color, turn: Vector3, ends := true) -> void:
	## Two wide loops with folds in them and a gold edge, and two long ends.
	var b := Basis.from_euler(turn)
	for x in [-1.0, 1.0]:
		var l := PackedVector2Array(); var rim := PackedVector2Array(); var i := PackedVector2Array()
		for q in [Vector2(-0.36, 0.06), Vector2(-0.05, 0.2), Vector2(0.24, 0.35), Vector2(0.38, 0.27), Vector2(0.3, 0.0), Vector2(0.38, -0.2), Vector2(0.24, -0.27), Vector2(-0.05, -0.16), Vector2(-0.36, -0.06)]: l.append(Vector2(q.x * x, q.y) * s); rim.append(Vector2(q.x * x * 1.075, q.y * 1.1) * s); i.append(Vector2(q.x * x * 0.6 - x * 0.03, q.y * 0.5) * s)
		var tilt := turn + Vector3(0, -x * 0.25, x * 0.12); slab(k, l, p + b * (Vector3(x * 0.36, 0.06, 0.0) * s), tilt, 0.2 * s, c); slab(k, rim, p + b * (Vector3(x * 0.36, 0.06, 0.0) * s), tilt, 0.07 * s, SUN)
		slab(k, i, p + b * (Vector3(x * 0.41, 0.07, 0.0) * s), tilt, 0.23 * s, ROSE.darkened(0.12)); if not ends: continue
		lock(k, [p, p + b * (Vector3(x * 0.2, -0.3, 0.12) * s), p + b * (Vector3(x * 0.3, -0.68, 0.1) * s)], [0.1 * s, 0.2 * s, 0.26 * s], 0.06 * s, c.darkened(0.1))
func frill(k: Mk, y: float, high: float, top: float, hem: float, a: Color, b: Color, seg := 20, deep := 0.74) -> void:
	## A ruffle around something, in waves. Closed underneath.
	var l := []; for i in seg: var w := 1.0 if i % 2 else 0.88; var u := Vector3(cos(i * TAU / seg), 0, sin(i * TAU / seg) * deep); l.append([Vector3(0, y, 0) + u * top, Vector3(0, y - high * (1.0 if i % 2 else 0.93), 0) + u * hem * w, u])
	var mid := Vector3(0, y - high * 0.8, 0)
	for i in seg: var p: Array = l[i]; var q: Array = l[(i + 1) % seg]; four(k, p[0], q[0], q[1], p[1], a if i % 2 else b, p[2] + q[2]); three(k, mid, p[1], q[1], b.darkened(0.3), Vector3.DOWN); three(k, Vector3(0, y, 0), p[0], q[0], a, Vector3.UP)

# ------------------------------------------------------------------ off air
func _home() -> void:
	glow = Color("64320f"); skin = Color("ffe0d0"); size = 0.94; skull(); gaze({"tall": 0.155, "tilt": -0.06, "lash": Color("5c3226"), "light": [Color("3c2014"), Color("5e341e"), Color("86502c"), Color("b07a48")]}); brows(ROOT, 0.22, 0.322); blush(Color("ff8a9c")); var q := Mk.new()
	for s in [-1.0, 1.0]: q.at(Vector3(s * 0.016, 0, 0), Vector3(0, 0, s * 0.45)); q.box(Vector3.ZERO, Vector3(0.036, 0.015, 0.012), Color("9a4450"))
	add("mouth", q, Vector3(0.004, 0.084, -0.203), "head"); var h: Mk = m.head; h.box(Vector3(0, 0.137, -0.204), Vector3(0.034, 0.02, 0.01), Color("ff9a94"))      # she has a cold, and is quite proud of it
	# the colour is growing out, in points, and nobody has brushed it
	h.box(Vector3(0, 0.413, 0.02), Vector3(0.455, 0.106, 0.45), ROOT, 0.97); h.box(Vector3(0, 0.508, 0.02), Vector3(0.441, 0.084, 0.436), ROOT.lightened(0.05), 0.74); sides(HAIR.darkened(0.06), 0.03, -0.15, 0.045); nape(HAIR.darkened(0.06), 0.03, 0.08)
	for l in [[-0.15, -0.205, 0.19, 0.12], [0.0, -0.05, 0.325, 0.13], [-0.07, -0.15, 0.27, 0.14], [0.15, 0.205, 0.18, 0.13], [0.07, 0.1, 0.28, 0.15]]: lock(h, [Vector3(l[0], 0.475, -0.17), Vector3(lerpf(l[0], l[1], 0.45), 0.42, -0.234), Vector3(lerpf(l[0], l[1], 0.8), lerpf(0.42, l[2], 0.5), -0.238), Vector3(l[1], l[2], -0.222)], [l[3], l[3] * 0.95, l[3] * 0.6, 0.012], 0.045, ROOT, Vector3(0, 0.15, -1), HAIR)
	for s in [-1.0, 1.0]:
		for i in 4: var z := -0.14 + i * 0.115; var y: float = [-0.04, 0.03, -0.06, 0.0][i]; lock(h, [Vector3(s * 0.215, 0.42, z), Vector3(s * 0.25, 0.28, z), Vector3(s * 0.258, 0.12, z), Vector3(s * 0.25, y, z + 0.015)], [0.12, 0.125, 0.11, 0.0], 0.04, HAIR.darkened(0.07 * (i % 2)), Vector3(s, 0, 0), HAIR.lerp(LILAC, 0.3))
		for i in 4: var z := -0.145 + i * 0.115; var y: float = [0.16, 0.33, 0.12, 0.25][i]; lock(h, [Vector3(s * 0.205, 0.475, z), Vector3(s * 0.258, 0.395, z), Vector3(s * 0.274, y, z + 0.01)], [0.115, 0.125, 0.0], 0.035, ROOT.lightened(0.07 * (i % 2)), Vector3(s, 0, 0), HAIR)
	for i in 6: var x := (i - 2.5) * 0.078; var y: float = [0.2, 0.34, 0.13, 0.3, 0.17, 0.35][i]; lock(h, [Vector3(x * 0.9, 0.49, 0.215), Vector3(x * 1.05, 0.4, 0.272), Vector3(x * 1.08, y, 0.3)], [0.09, 0.1, 0.0], 0.035, ROOT.lightened(0.07 * (i % 2)), Vector3(0, 0, 1), HAIR)
	# half of it is up, more or less, with what was lying on the kitchen table
	for i in 7: var a := i * TAU / 7.0; var u := Vector3(cos(a), 0, sin(a)); var w := Vector3(cos(a + 1.3), 0, sin(a + 1.3)); var o := Vector3(0.02, 0.0, 0.09); lock(h, [o + u * 0.07 + Vector3(0, 0.55, 0), o + u * 0.125 + Vector3(0, 0.615, 0), o + (u + w) * 0.06 + Vector3(0, 0.685, 0), o + w * 0.02 + Vector3(0, 0.7, 0)], [0.1, 0.115, 0.085, 0.03], 0.05, ROOT if i % 2 else HAIR.lerp(ROOT, 0.35), u + Vector3(0, 0.5, 0), HAIR if i % 2 else HAIR.lightened(0.08))
	h.ball(Vector3(0.02, 0.61, 0.09), Vector3(0.1, 0.09, 0.1), HAIR.lerp(ROOT, 0.5), 7, 5); lock(h, [Vector3(0.05, 0.68, 0.08), Vector3(0.14, 0.735, 0.06), Vector3(0.22, 0.7, 0.04), Vector3(0.255, 0.61, 0.03), Vector3(0.31, 0.56, 0.02)], [0.07, 0.08, 0.075, 0.06, 0.0], 0.035, HAIR.lightened(0.05), Vector3(0.5, 1, 0), LILAC); lock(h, [Vector3(-0.08, 0.63, 0.14), Vector3(-0.15, 0.62, 0.18), Vector3(-0.19, 0.55, 0.2)], [0.06, 0.055, 0.0], 0.03, HAIR.lightened(0.08), Vector3(-0.5, 1, 0))
	rod(h, Vector3(-0.13, 0.61, 0.0), Vector3(0.18, 0.66, 0.19), 0.011, Color("b98a52"), 5); rod(h, Vector3(-0.12, 0.655, 0.02), Vector3(0.19, 0.625, 0.17), 0.011, Color("c99a60"), 5)      # chopsticks
	lock(h, [Vector3(0.02, 0.53, -0.12), Vector3(0.07, 0.585, -0.15), Vector3(0.13, 0.57, -0.17)], [0.05, 0.045, 0.0], 0.025, ROOT.lightened(0.08), Vector3(0, 1, 0.3))      # and some of it stands up
	star(h, Vector3(0.165, 0.37, -0.262), 0.06, SUN, Vector3(0, -0.25, 0.25), 0.03)
	heart(h, Vector3(-0.11, 0.425, -0.264), 0.055, PALE, Vector3(-0.15, 0.1, 0.4), 0.014); star(h, Vector3(-0.285, 0.3, 0.1), 0.036, SUN, Vector3(0, PI * 0.5, 0.3), 0.014); heart(h, Vector3(0.1, 0.25, 0.312), 0.06, SUN, Vector3(0.1, 0, -0.4), 0.014)      # four hours of sweeping, and it is still everywhere
	for s in [-1.0, 1.0]:
		var k := Mk.new(); lock(k, [Vector3(0, 0.06, 0), Vector3(s * 0.035, -0.1, -0.01), Vector3(s * 0.005, -0.26, -0.03), Vector3(s * 0.05, -0.42, -0.04), Vector3(s * 0.01, -0.56, -0.03), Vector3(s * 0.05, -0.66, -0.02)], [0.11, 0.13, 0.12, 0.11, 0.07, 0.0], 0.07, HAIR, Vector3(s * 0.6, 0, -1), LILAC); lock(k, [Vector3(s * 0.03, 0.05, 0.07), Vector3(s * 0.065, -0.12, 0.06), Vector3(s * 0.03, -0.3, 0.03), Vector3(s * 0.08, -0.46, 0.02)], [0.1, 0.12, 0.1, 0.0], 0.06, HAIR.darkened(0.08), Vector3(s, 0, -0.4), LILAC)
		hang("lock" + ("l" if s < 0.0 else "r"), k, Vector3(s * 0.222, 0.19, -0.15), "head", {"front": true, "free": 0.03, "side": 0.5})
	# the rest lies over the hood
	var a := Mk.new(); for i in 7: var x := (i - 3) * 0.068; var y: float = [-0.28, -0.4, -0.33, -0.46, -0.35, -0.42, -0.3][i]; var o := signf(x) if i != 3 else -1.0; lock(a, [Vector3(x, 0.13, 0.0), Vector3(x * 1.06, 0.0, 0.07), Vector3(x * 1.14 + 0.01, -0.13, 0.19), Vector3(x * 1.2 - 0.01, y * 0.72, 0.215), Vector3(x * 1.25 + o * 0.05, y, 0.2)], [0.1, 0.115, 0.125, 0.1, 0.0], 0.06, HAIR.darkened(0.1 * (i % 2)), Vector3(0, 0.3, 1), HAIR.lerp(LILAC, 0.5).lightened(0.08 * (i % 2)))
	hang("hair", a, Vector3(0, 0.16, 0.25), "head", {"lift": 0.45, "free": 0.02, "side": 0.5, "turn": Vector3(-0.03, 0, 0)})
	# a hoodie two sizes too big, from the place with the soup
	var b: Mk = m.body; torso(KNIT, KNIT2, 0.88, 0.58); b.box(Vector3(0, 0.1, 0), Vector3(0.62, 0.34, 0.41), KNIT, 0.95); b.box(Vector3(0, -0.085, 0), Vector3(0.6, 0.07, 0.4), KNIT2)
	# its hood, deep enough to hide in
	for s in [-1.0, 1.0]: lock(b, [Vector3(s * 0.03, 0.565, -0.2), Vector3(s * 0.17, 0.6, -0.17), Vector3(s * 0.275, 0.645, 0.0), Vector3(s * 0.285, 0.62, 0.17), Vector3(s * 0.17, 0.58, 0.315), Vector3(0, 0.56, 0.355)], [0.09, 0.12, 0.16, 0.19, 0.2, 0.2], 0.11, KNIT2, Vector3(s * 0.2, 1, 0.3))
	b.ball(Vector3(0, 0.47, 0.25), Vector3(0.275, 0.16, 0.13), KNIT2, 10, 6); b.ball(Vector3(0, 0.37, 0.27), Vector3(0.15, 0.13, 0.085), KNIT2.darkened(0.06), 8, 5); b.cyl(Vector3(0, 0.6, 0.0), 0.2, 0.2, 0.05, KNIT2.darkened(0.3), 10)
	for s in [-1.0, 1.0]: rod(b, Vector3(s * 0.07, 0.56, -0.2), Vector3(s * (0.085 if s < 0.0 else 0.07), 0.56 - (0.2 if s < 0.0 else 0.12), -0.205), 0.011, CREAM, 4); b.box(Vector3(s * (0.085 if s < 0.0 else 0.07), 0.55 - (0.2 if s < 0.0 else 0.12), -0.205), Vector3(0.03, 0.04, 0.03), SUN)
	b.box(Vector3(0, 0.09, -0.21), Vector3(0.38, 0.2, 0.05), KNIT2, 0.8); b.box(Vector3(0, 0.19, -0.212), Vector3(0.3, 0.02, 0.055), KNIT2.darkened(0.2)); _plant(b, Vector3(0.05, 0.2, -0.235))
	_soup(b, Vector3(0, 0.135, 0.214)); _print(b, "SOUP", Vector3(0, 0.005, 0.214), 0.019, CREAM, Vector3.ZERO)
	arms(KNIT, KNIT, KNIT2, skin, 1.16, 1.24); for s in ["l", "r"]: var f: Mk = m["fore" + s]; f.box(Vector3(0, -0.15, 0), Vector3(0.215, 0.18, 0.225), KNIT, 0.88); f.box(Vector3(0, -0.285, 0), Vector3(0.19, 0.1, 0.2), KNIT2, 1.14); f.box(Vector3(0, -0.23, 0), Vector3(0.222, 0.018, 0.232), CREAM)      # down to the fingers
	for s in ["l", "r"]: m["arm" + s].box(Vector3(0, -0.24, 0), Vector3(0.208, 0.035, 0.218), CREAM); m["arm" + s].box(Vector3(0, -0.285, 0), Vector3(0.21, 0.035, 0.22), HAIR)
	heart(m.arml, Vector3(-0.108, -0.12, 0), 0.085, HOT, Vector3(0, PI * 0.5, 0.1), 0.016); bow(m.forer, Vector3(0.118, -0.27, 0), 0.15, HOT, Vector3(0, PI * 0.5, 0))      # the bow is for her wrist now, in case of wind
	legs(JEANS, JEANS, CREAM, Color("e0cdb0"))
	var g: Mk = m.shinr; g.at(Vector3(0.01, -0.02, -0.104), Vector3(0, 0, 0.12)); g.box(Vector3.ZERO, Vector3(0.13, 0.12, 0.016), HAIR.darkened(0.05)); g.box(Vector3(0, 0, -0.003), Vector3(0.102, 0.092, 0.016), Color("fbd3e4")); g.at(); heart(g, Vector3(0.01, -0.022, -0.116), 0.06, HOT, Vector3(0, 0, 0.12), 0.014)      # she sewed that on herself
	var d: Mk = m.legl; for e in [[-0.03, 0.02, 0.055], [0.035, -0.035, 0.035]]: var w: float = e[2]; for z in 2: d.at(Vector3(e[0], -0.25 + e[1], -0.112), Vector3(0, 0, PI * 0.25 + z * PI * 0.5)); d.box(Vector3.ZERO, Vector3(w, 0.01, 0.006), CREAM)      # a star or two in biro
	d.at()
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var f: Mk = m["shin" + s]; var y := -0.29 if s == "r" else -0.2; f.box(Vector3(0, y, 0), Vector3(0.212, 0.075, 0.232), JEANS.lightened(0.25)); f.box(Vector3(0, y + 0.03, 0), Vector3(0.216, 0.014, 0.236), JEANS.darkened(0.15))
		if s == "l": for i in 3: f.box(Vector3(0, -0.256 - i * 0.034, 0), Vector3(0.174, 0.034, 0.194), [CREAM, HOT, SUN][i])
		f.box(Vector3(0, -0.335, 0), Vector3(0.176, 0.05, 0.196), CREAM if s == "l" else HOT); f.box(Vector3(0, -0.38, -0.21), Vector3(0.202, 0.08, 0.06), HAIR, 0.85); f.box(Vector3(0, -0.4, 0.1), Vector3(0.205, 0.1, 0.05), HAIR); star(f, Vector3(x * 0.1, -0.385, 0.02), 0.04, HOT, Vector3(0, PI * 0.5, 0), 0.012)
		if s == "r": bow(f, Vector3(0, -0.325, -0.15), 0.15, Color.WHITE, Vector3(-0.9, 0, 0))
		else: lock(f, [Vector3(0, -0.33, -0.15), Vector3(x * 0.08, -0.33, -0.2), Vector3(x * 0.13, -0.42, -0.2), Vector3(x * 0.17, -0.455, -0.26)], [0.025, 0.025, 0.025, 0.02], 0.02, Color.WHITE, Vector3(0, 1, -0.5)); lock(f, [Vector3(0, -0.33, -0.15), Vector3(0.05, -0.335, -0.22), Vector3(0.02, -0.4, -0.24), Vector3(0.06, -0.455, -0.3)], [0.025, 0.025, 0.025, 0.02], 0.02, Color.WHITE, Vector3(0, 1, -0.5))      # you noticed it first
func _plant(b: Mk, p: Vector3) -> void:
	## It never claps.
	b.cyl(p, 0.045, 0.06, 0.09, Color("c8643c"), 8); b.cyl(p + Vector3(0, 0.05, 0), 0.066, 0.066, 0.022, Color("d97a50"), 8)
	for i in 5: var a := (i - 2) * 0.55; var u := Vector3(sin(a), cos(a), -0.25 * (i % 2)); lock(b, [p + Vector3(0, 0.05, 0), p + Vector3(0, 0.06, 0) + u * 0.06, p + Vector3(0, 0.06, -0.01) + u * 0.12], [0.02, 0.055, 0.0], 0.02, Color("4a9a5a") if i % 2 else Color("6ab868"), Vector3(0, 0, -1))
func _soup(b: Mk, p: Vector3) -> void:
	slab(b, PackedVector2Array([Vector2(-0.12, 0.045), Vector2(0.12, 0.045), Vector2(0.1, -0.02), Vector2(0.05, -0.06), Vector2(-0.05, -0.06), Vector2(-0.1, -0.02)]), p, Vector3.ZERO, 0.02, CREAM); b.box(p + Vector3(0, 0.05, 0), Vector3(0.26, 0.022, 0.024), HOT)
	for i in 3: var x := -0.06 + i * 0.06; lock(b, [p + Vector3(x, 0.075, 0), p + Vector3(x + 0.018, 0.1, 0), p + Vector3(x - 0.012, 0.13, 0), p + Vector3(x + 0.01, 0.16, 0)], [0.018, 0.02, 0.018, 0.0], 0.016, CREAM)
