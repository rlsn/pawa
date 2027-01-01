class_name Guise
extends RefCounted
## How the people of the story look. They have the player's body, the same pieces on the same joints, so they walk, dance, sit and swim like anybody else. And they
## are as plain as a player: blocks, two lights for eyes, hair in three or four pieces, under a thousand triangles. What makes them somebody is their colours and
## two or three big things nobody can buy, made for one of them each in actors/guise/<who>.gd. What players wear is Look.
##
## A file there "extends Guise" and fills wear(). On each joint there is a Mk in m ("body", "head", "arml", "forel", "legl", "shinl" and the same with r) to be
## drawn into, with the origin at the joint. Forward is -z, left is -x. What moves by itself is added with hang(), float_() and beat().
##   body  (0, 0.88, 0), from -0.1 at the hips to 0.62 at the neck, 0.56 wide and 0.34 deep      head  0.64 over it, a box of 0.40 from 0.01 to 0.43
##   arm   (+-0.365, 0.54, 0) on the body, hangs to -0.34      fore  from there, the hand is at -0.32      leg  (+-0.135, 0.88, 0), to -0.41      shin  from there, the sole is at -0.47

const FILL := 0.24             # how much of their own colour they have in the shade
const INK := Color("2b2f42")
const WHITE := Color("fffaf2")
const GOLD := Color("ffc93d")
const PINK := Color("ff9ab4")
const JOINTS := {"body": [Vector3(0, 0.88, 0), ""], "head": [Vector3(0, 0.64, 0), "body"],
	"arml": [Vector3(-0.365, 0.54, 0), "body"], "armr": [Vector3(0.365, 0.54, 0), "body"], "forel": [Vector3(0, -0.34, 0), "arml"], "forer": [Vector3(0, -0.34, 0), "armr"],
	"legl": [Vector3(-0.135, 0.88, 0), ""], "legr": [Vector3(0.135, 0.88, 0), ""], "shinl": [Vector3(0, -0.41, 0), "legl"], "shinr": [Vector3(0, -0.41, 0), "legr"]}
static var made := {}          # "lucia:3" -> everything it takes to build her again
static var fresh := false      # tools/wardrobe.gd: read the files again each time

var form := ""                 # what is after the colon: the same person on another day
var eye := INK                 # a plain colour: lights get lost on a pale face
var glow := Color("ffe45c")    # all that is drawn with G()
var skin := Color("ffe0c8")
var m := {}                    # joint -> Mk
var extra: Array = []          # [name, Mk, where, on what, turned how]
var loose: Array = []          # what moves by itself, see Rig._hang
var open := 1.0                # how far their eyes are open
var winks := false
var gown := false             # down to the floor: they take small steps
var high := 2.45               # where their name floats
var size := 1.0                # next to a player. In a fight WHO.big says it

func wear() -> void: pass      # in actors/guise/<who>.gd

static func has(id: String) -> bool: return Story.WHO.get(id, {}).has("guise")
static func of(id: String, as_form := "") -> Rig:
	## id is somebody in Tale.WHO. as_form: not as they are today, but like this.
	var tag: String = Story.WHO.get(id, {}).get("guise", id)
	var r := make(tag if as_form == "" else tag.get_slice(":", 0) + ":" + as_form); r.who = id; return r
static func make(tag: String) -> Rig:
	if not made.has(tag) or fresh: made[tag] = _sew(tag)
	var o: Dictionary = made[tag]; var r := Rig.new(); r.plan = "biped"; r.glow = o.glow; r.mat = ShaderMaterial.new(); r.mat.shader = load("res://shaders/actor.gdshader"); r.mat.set_shader_parameter("glow_col", o.glow); r.mat.set_shader_parameter("fill", FILL)
	for q in o.parts: r._part(q[0], q[1], q[2], r.parts.get(q[3])).rotation = q[4]
	for q in o.loose: r.loose.append(q.merged({"n": r.parts[q.part], "home": r.parts[q.part].position, "rest": r.parts[q.part].basis, "a": Vector2.ZERO, "v": Vector2.ZERO}))
	r.scale = Vector3.ONE * o.size; r.gown = o.gown; r.set_meta("high", o.high); r.lids = {"open": o.open, "winks": o.winks, "next": randf_range(0.5, 4.0), "shut": 0.0, "one": false}; return r
static var kept := {}         # files read ahead, so that nobody forgets them again
static func ahead() -> bool:
	## Makes one more of what the game would stand still for later: the models, and the files of whoever can be fought. True while there is more. Behind the
	## loading screen in a browser, at the title elsewhere, see Main._lit and TalkUi.
	Story.wake()
	for w in Story.WHO:
		var tag: String = Story.WHO[w].get("guise", ""); if tag == "" or made.has(tag): continue
		if _near("res://actors/guise/%s.gd" % tag.get_slice(":", 0)): made[tag] = _sew(tag)
		return true
	for t in Story.CAST: var f := "res://actors/cast/%s.gd" % Story.CAST[t]; if not kept.has(f): _near(f); return true
	return false
static func _near(f: String) -> bool:
	## Is this file read? If not it will be, beside the game where there are threads.
	if kept.has(f): return true
	if OS.has_feature("web"): kept[f] = load(f); return true
	var s := ResourceLoader.load_threaded_get_status(f); if s == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(f)
	elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS: kept[f] = ResourceLoader.load_threaded_get(f)
	return kept.has(f)
static func _sew(tag: String) -> Dictionary:
	var f := "res://actors/guise/%s.gd" % tag.get_slice(":", 0); var g: Guise = (load(f) if not fresh else ResourceLoader.load(f, "", ResourceLoader.CACHE_MODE_IGNORE)).new(); g.form = tag.get_slice(":", 1) if ":" in tag else ""
	for j in JOINTS: g.m[j] = Mk.new()
	g.wear(); if g.form == "fake": g._fake()
	var l := []; for j in JOINTS: l.append([j, g.m[j].mesh(), JOINTS[j][0], JOINTS[j][1], Vector3.ZERO])
	for q in g.extra: l.append([q[0], q[1].mesh(), q[2], q[3], q[4]])
	return {"parts": l, "loose": g.loose, "glow": g.glow, "open": g.open, "winks": g.winks, "size": g.size, "gown": g.gown, "high": g.high}
func _fake() -> void:
	## MIMI being somebody. Nearly right.
	glow = Color("ff6af0"); var b := Mk.new(); for q in [[0.34, 0.5, 0.1, 0.09], [-0.36, 0.1, -0.1, 0.07], [0.3, -0.2, 0.18, 0.06], [-0.28, 0.78, 0.12, 0.08], [0.24, 1.02, 0.0, 0.05]]: b.box(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], G()); b.box(Vector3(-q[0] * 1.1, q[1] + 0.13, q[2]), Vector3(q[3] * 1.8, q[3] * 0.4, q[3]), Color("2ec8e8"))
	float_("glitch", b, Vector3.ZERO, "body", {"bob": 0.03, "hz": 9.0})

# ------------------------------------------------------------------ what moves
func add(name: String, mk: Mk, at := Vector3.ZERO, on := "body", turn := Vector3.ZERO) -> void:
	## A piece with a joint of its own. Any name that is not taken. on: another piece, or "" for the ground they stand on.
	extra.append([name, mk, at, on, turn])
func hang(name: String, mk: Mk, at: Vector3, on := "body", o := {}) -> void:
	## Hangs from `at` and swings: hair, ribbons, coat tails, a key ring. Drawn downwards from the origin.
	## lift: how far it flies back at a full run. free: how much it sways on its own. side: how much turning throws it. soft: 0.5 heavy .. 2 light.
	## front: it hangs in front of them, so it may swing that way and not into them. turn: how it is turned at rest.
	add(name, mk, at, on, o.get("turn", Vector3.ZERO)); loose.append({"k": "hang", "lift": 0.8, "free": 0.05, "side": 1.0, "soft": 1.0, "front": false, "ph": extra.size() * 1.7}.merged(o, true).merged({"part": name}, true))
func float_(name: String, mk: Mk, at: Vector3, on := "", o := {}) -> void:
	## Floats at `at`. bob: how high it goes up and down, hz: how fast, spin: radians a second around itself (draw it off the middle and it goes around them).
	add(name, mk, at, on, o.get("turn", Vector3.ZERO)); loose.append({"k": "float", "bob": 0.05, "hz": 2.0, "spin": 0.0, "ph": extra.size() * 1.3}.merged(o, true).merged({"part": name}, true))
func beat(name: String, mk: Mk, at: Vector3, on := "body", o := {}) -> void:
	## Turns to and fro around an axis: wings, ears, a wagging tail. by: how far, hz: how fast, run: how much more of it on the run.
	add(name, mk, at, on, o.get("turn", Vector3.ZERO)); loose.append({"k": "beat", "axis": Vector3(0, 0, 1), "by": 0.2, "hz": 2.0, "run": 0.5, "ph": 0.0}.merged(o, true).merged({"part": name}, true))

# ------------------------------------------------------------------ the body everybody has
static func G() -> Color: return Color(1, 1, 1, 0)
func torso(top: Color, hips: Color, taper := 0.86, wide := 0.56) -> void:
	m.body.at(); m.body.box(Vector3(0, 0.30, 0), Vector3(wide, 0.62, 0.34), top, taper); m.body.box(Vector3(0, -0.02, 0), Vector3(wide - 0.08, 0.16, 0.31), hips)
func arms(sleeve: Color, fore: Color, cuff: Color, hand: Color, puff := 1.0, fore_puff := 1.0) -> void:
	for s in ["l", "r"]: arm(s, sleeve, fore, cuff, hand, puff, fore_puff)
func arm(s: String, sleeve: Color, fore: Color, cuff: Color, hand: Color, puff := 1.0, fore_puff := 1.0) -> void:
	m["arm" + s].box(Vector3(0, -0.17, 0), Vector3(0.17 * puff, 0.36, 0.18 * puff), sleeve, 1.1); var f: Mk = m["fore" + s]
	f.box(Vector3(0, -0.13, 0), Vector3(0.15 * fore_puff, 0.26, 0.16 * fore_puff), fore); f.box(Vector3(0, -0.32, 0), Vector3(0.14, 0.14, 0.16), hand); f.box(Vector3(0, -0.24, 0), Vector3(0.17 * fore_puff, 0.05, 0.19 * fore_puff), cuff)
func legs(thigh: Color, shin: Color, shoe: Color, sole: Color) -> void:
	for s in ["l", "r"]: leg(s, thigh, shin, shoe, sole)
func leg(s: String, thigh: Color, shin: Color, shoe: Color, sole: Color) -> void:
	m["leg" + s].box(Vector3(0, -0.2, 0), Vector3(0.2, 0.42, 0.22), thigh); var f: Mk = m["shin" + s]
	f.box(Vector3(0, -0.18, 0), Vector3(0.17, 0.36, 0.19), shin); f.box(Vector3(0, -0.40, -0.05), Vector3(0.2, 0.13, 0.34), shoe); f.box(Vector3(0, -0.455, -0.05), Vector3(0.21, 0.04, 0.36), sole)
func skirt(y: float, high: float, top: float, hem: float, c: Color, trim := Color(0, 0, 0, 0)) -> void:
	## From the waist at y down. top and hem are how wide it is there.
	m.body.cyl(Vector3(0, y - high * 0.5, 0), hem, top, high, c, 10); if trim.a > 0.0: m.body.cyl(Vector3(0, y - high, 0), hem + 0.02, hem, 0.06, trim, 10)
func tails(c: Color, low := 0.34, wide := 0.66) -> void: m.body.box(Vector3(0, 0.06 - low * 0.5, 0), Vector3(wide, low, 0.47), c, 0.84)      # the lower half of a coat
func buttons(c: Color, n := 3, x := 0.06, y := 0.5, step := 0.15) -> void: for i in n: for s in ([-1.0, 1.0] if x > 0.0 else [0.0]): m.body.box(Vector3(s * x, y - i * step, -0.19), Vector3(0.05, 0.05, 0.03), c)

# ------------------------------------------------------------------ the head
func skull(c := Color(0, 0, 0, 0)) -> void: m.head.at(); m.head.box(Vector3(0, 0.22, 0), Vector3(0.40, 0.42, 0.40), c if c.a > 0.0 else skin, 0.94)
func eyes(o := {}) -> void:
	## Two plain blocks, like a player's, in the colour of `eye`. tall, wide, y: their size and where. tilt: outer corners up (+) or down (-). only: "l" or "r" when hair hides the other.
	for s in ["l", "r"]:
		if o.get("only", s) != s: continue
		var x := -1.0 if s == "l" else 1.0; var e := Mk.new(); e.box(Vector3.ZERO, Vector3(o.get("wide", 0.085), o.get("tall", 0.115), 0.02), eye); add("eye" + s, e, Vector3(x * 0.1, o.get("y", 0.21), -0.205), "head", Vector3(0, 0, x * o.get("tilt", 0.0)))
func brows(c: Color, tilt := 0.0, y := 0.31) -> void:
	## tilt: + worried, - cross.
	for s in [-1.0, 1.0]: m.head.at(Vector3(s * 0.1, y, -0.205), Vector3(0, 0, -s * tilt)); m.head.box(Vector3.ZERO, Vector3(0.11, 0.03, 0.02), c)
	m.head.at()
func hair(c: Color, o := {}) -> void:
	## In blocks. high: how far it stands over the head. low: how far down it goes behind, side: and beside the face. fringe: [where (x), how wide] for each piece.
	var h: Mk = m.head; var hh: float = o.get("high", 0.13); var low: float = o.get("low", 0.12); var deep: float = o.get("deep", 0.11); h.at(); h.box(Vector3(0, 0.33 + hh * 0.5, 0.03), Vector3(0.47, hh, 0.475), c, 0.93); h.box(Vector3(0, (0.42 + low) * 0.5, 0.135 + deep * 0.5), Vector3(0.45, 0.42 - low, deep), c)
	if o.has("side"): for s in [-1.0, 1.0]: h.box(Vector3(s * 0.215, (0.42 + float(o.side)) * 0.5, 0.05), Vector3(0.07, 0.42 - float(o.side), 0.34), c)
	for q in o.get("fringe", [[0.0, 0.42]]): h.box(Vector3(q[0], 0.375, -0.2), Vector3(q[1], 0.09, 0.05), c.darkened(0.12))
func spike(k: Mk, p: Vector3, turn: Vector3, r: float, l: float, c: Color) -> void: k.at(p, turn); k.cyl(Vector3(0, l * 0.5, 0), r, 0.0, l, c, 4); k.at()
func glasses(c: Color) -> void: for s in [-1.0, 1.0]: m.head.at(Vector3(s * 0.1, 0.21, -0.225), Vector3(PI * 0.5, 0, 0)); m.head.torus(Vector3.ZERO, 0.085, 0.014, c, 10, 4); m.head.at(); m.head.box(Vector3(s * 0.2, 0.22, -0.1), Vector3(0.015, 0.025, 0.25), c)

# ------------------------------------------------------------------ all that bends
static func lock(k: Mk, way: Array, wide: Array, thick: float, c: Color, out := Vector3(0, 0, 1), tip := Color(0, 0, 0, 0)) -> void:
	## A strand of hair, a ribbon, a scarf: along the points of way, as wide as wide says at each of them (0 at the end for a tip). out: where its flat side looks.
	## tip: the colour it fades to. Uses where k is at (Mk.at).
	var l := []; var n := way.size()
	for i in n:
		var t: Vector3 = ((way[mini(i + 1, n - 1)] as Vector3) - way[maxi(i - 1, 0)]).normalized(); var side := t.cross(out).normalized(); var nn := side.cross(t).normalized(); var w: float = wide[mini(i, wide.size() - 1)] * 0.5; var d: float = thick * 0.5 * clampf(w * 6.0 / maxf(thick, 0.001), 0.15, 1.0)
		l.append([way[i] - side * w - nn * d, way[i] + side * w - nn * d, way[i] + side * w + nn * d, way[i] - side * w + nn * d, side, nn])
	for i in n - 1:
		var a: Array = l[i]; var b: Array = l[i + 1]; var s: Vector3 = a[4]; var q: Vector3 = a[5]; var col := c if tip.a == 0.0 else c.lerp(tip, smoothstep(0.0, 1.0, float(i) / maxf(n - 2, 1)))
		four(k, a[0], a[1], b[1], b[0], col, -q); four(k, a[2], a[3], b[3], b[2], col, q); four(k, a[1], a[2], b[2], b[1], col.darkened(0.06), s); four(k, a[3], a[0], b[0], b[3], col.darkened(0.06), -s)
	var e: Array = l[0]; var z: Array = l[-1]; four(k, e[0], e[1], e[2], e[3], c, (way[0] as Vector3) - way[1]); four(k, z[0], z[1], z[2], z[3], c if tip.a == 0.0 else tip, (way[-1] as Vector3) - way[-2])
static func three(k: Mk, a: Vector3, b: Vector3, d: Vector3, c: Color, out: Vector3) -> void:
	if (d - a).cross(b - a).dot(out) >= 0.0: k.tri(a, b, d, c)
	else: k.tri(a, d, b, c)
static func four(k: Mk, a: Vector3, b: Vector3, d: Vector3, e: Vector3, c: Color, out: Vector3) -> void: three(k, a, b, d, c, out); three(k, a, d, e, c, out)
static func rod(k: Mk, a: Vector3, b: Vector3, r: float, c: Color, seg := 5) -> void: k.xf = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5); k.cyl(Vector3.ZERO, r, r, a.distance_to(b), c, seg); k.at()

# ------------------------------------------------------------------ small things. p: the middle, turn: as in Mk.at, unturned they look to +z and -z
static func slab(k: Mk, pts: PackedVector2Array, p: Vector3, turn: Vector3, deep: float, c: Color) -> void:
	## Any flat shape that can be seen whole from its middle, cut out of something so thick.
	k.at(p, turn); var n := pts.size(); var z := Vector3(0, 0, deep * 0.5)
	for i in n:
		var a := Vector3(pts[i].x, pts[i].y, 0); var b := Vector3(pts[(i + 1) % n].x, pts[(i + 1) % n].y, 0); var o := (a + b) * 0.5; var nn := Vector3(b.y - a.y, a.x - b.x, 0); nn = nn if nn.dot(o) > 0.0 else -nn
		three(k, z, a + z, b + z, c, Vector3.BACK); three(k, -z, a - z, b - z, c, Vector3.FORWARD); four(k, a - z, b - z, b + z, a + z, c.darkened(0.12) if c.a > 0.0 else c, nn)
	k.at()
static func heart(k: Mk, p: Vector3, s: float, c: Color, turn := Vector3.ZERO, deep := 0.03) -> void:
	slab(k, PackedVector2Array([Vector2(0, -0.55), Vector2(0.52, 0.05), Vector2(0.5, 0.36), Vector2(0.26, 0.5), Vector2(0, 0.28), Vector2(-0.26, 0.5), Vector2(-0.5, 0.36), Vector2(-0.52, 0.05)].map(func(q): return q * s)), p, turn, deep, c)
static func star(k: Mk, p: Vector3, r: float, c: Color, turn := Vector3.ZERO, deep := 0.03, n := 5, inner := 0.45) -> void:
	var l := PackedVector2Array(); for i in n * 2: var a := PI * 0.5 + i * PI / n; l.append(Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * inner))
	slab(k, l, p, turn, deep, c)
static func moon(k: Mk, p: Vector3, r: float, c: Color, turn := Vector3.ZERO, deep := 0.03) -> void:
	## A crescent, open to +x.
	k.at(p, turn); var z := Vector3(0, 0, deep * 0.5)
	for i in 10:
		var l := []; for j in 2: var a := 0.7 + (TAU - 1.4) * (i + j) / 10.0; var u := Vector3(cos(a), sin(a), 0) * r; l.append([u, (u - Vector3(r * 0.36, 0, 0)).limit_length(r * 0.78) + Vector3(r * 0.36, 0, 0) if u.x < r * 0.7 else u])
		four(k, l[0][0] + z, l[1][0] + z, l[1][1] + z, l[0][1] + z, c, Vector3.BACK); four(k, l[0][0] - z, l[1][0] - z, l[1][1] - z, l[0][1] - z, c, Vector3.FORWARD); four(k, l[0][0] - z, l[1][0] - z, l[1][0] + z, l[0][0] + z, c, l[0][0]); four(k, l[0][1] - z, l[1][1] - z, l[1][1] + z, l[0][1] + z, c, Vector3(r * 0.36, 0, 0) - l[0][1])
	k.at()
static func bow(k: Mk, p: Vector3, s: float, c: Color, turn := Vector3.ZERO, knot := Color(0, 0, 0, 0), tails := true) -> void:
	## A ribbon, tied. About 1.3 s wide.
	for x in [-1.0, 1.0]:
		k.at(p, turn); lock(k, [Vector3(0, 0, 0), Vector3(x * 0.3, 0.13, 0.05) * s, Vector3(x * 0.62, 0.16, 0) * s], [0.12 * s, 0.3 * s, 0.44 * s], 0.12 * s, c); if tails: lock(k, [Vector3(0, 0, 0), Vector3(x * 0.16, -0.25, 0.02) * s, Vector3(x * 0.3, -0.58, 0) * s], [0.1 * s, 0.17 * s, 0.22 * s], 0.05 * s, c.darkened(0.1))
	k.at(p, turn); k.box(Vector3.ZERO, Vector3(0.17, 0.2, 0.2) * s, knot if knot.a > 0.0 else c.darkened(0.15)); k.at()
static func flower(k: Mk, p: Vector3, r: float, c: Color, mid := GOLD, turn := Vector3.ZERO, n := 5) -> void:
	star(k, p, r, c, turn, r * 0.28, n, 0.6); k.at(p, turn); k.ball(Vector3.ZERO, Vector3(0.34, 0.34, 0.3) * r, mid, 6, 4); k.at()
const FONT := {"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101", "I": "111010010010111", "K": "101101110101101", "L": "100100100100111", "M": "101111111101101", "N": "110101101101101", "O": "111101101101111", "P": "111101111100100", "R": "111101110101101", "S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101", "Y": "101101010010010", "Z": "111001010100111",
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001010010010", "8": "111101111101111", "9": "111101111001111", "+": "000010111010000", "!": "010010010000010", "?": "111001010000010", "*": "101010111010101", "%": "101001010100101", "-": "000000111000000", ".": "000000000000010", ">": "100010001010100", " ": "000000000000000"}
static func word(k: Mk, w: String, p: Vector3, px: float, c: Color, turn := Vector3(0, PI, 0), deep := 0.008) -> void:
	## Letters out of blocks, three wide and five high, each px. Read from the front of somebody as they are. On their back: turn = ZERO.
	var b := Basis.from_euler(turn)
	for i in w.length():
		for q in 15: if FONT[w[i]][q] == "1": k.at(p + b * Vector3((i * 4 + q % 3 - (w.length() * 4 - 2) * 0.5) * px, (2 - q / 3) * px, 0), turn); k.box(Vector3.ZERO, Vector3(px, px, deep), c)
	k.at()
