class_name Guise
extends RefCounted
## How the people of the story look. They have the player's body, the same pieces on the same joints, so they walk, dance, sit and swim like anybody else. But
## nothing they wear is for sale: hair, clothes and whatever hangs from them are made for one of them each, in actors/guise/<who>.gd. What players wear is Look.
##
## A file there "extends Guise" and fills wear(). On each joint there is a Mk in m ("body", "head", "arml", "forel", "legl", "shinl" and the same with r) to be
## drawn into, with the origin at the joint. Forward is -z, left is -x. What moves by itself is added with hang(), float_() and beat().
##   body  (0, 0.88, 0), from -0.1 at the hips to 0.62 at the neck, 0.56 wide and 0.34 deep      head  0.64 over it, a box of 0.40 from 0.01 to 0.43
##   arm   (+-0.365, 0.54, 0) on the body, hangs to -0.34      fore  from there, the hand is at -0.32      leg  (+-0.135, 0.88, 0), to -0.41      shin  from there, the sole is at -0.47

const AMBER := [Color("4a2416"), Color("7a3d18"), Color("a95c1a"), Color("c97b22"), Color("e0a040")]      # from the lid down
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
var glow := Color("ffe45c")    # eyes, and all that is drawn with G()
var skin := Color("ffe0c8")
var m := {}                    # joint -> Mk
var extra: Array = []          # [name, Mk, where, on what, turned how]
var loose: Array = []          # what moves by itself, see Rig._hang
var open := 1.0                # how far their eyes are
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

func knee(name: String, mk: Mk, at: Vector3, s: String, o := {}) -> void:
	## Lies over a thigh and goes up with it: the front of a skirt, a pocket flap. s: "l" or "r", which leg. at: where it is sewn on, on the body at the waist.
	## Drawn downwards from there. much: how far it follows, 1 is all the way. Under a skirt everybody wears dark tights or shorts.
	add(name, mk, at, "body", o.get("turn", Vector3.ZERO)); loose.append({"k": "knee", "leg": "leg" + s, "much": 0.5}.merged(o, true).merged({"part": name}, true))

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
func skirt(y: float, high: float, top: float, hem: float, a: Color, b := Color(0, 0, 0, 0), seg := 16, deep := 0.72) -> void:
	## From the waist at y down, with pleats in a and b. top and hem are how wide it is there, deep how much flatter from front to back. Closed underneath.
	## The front is two pieces of its own ("skirtl", "skirtr"), which go up with the knees.
	if b.a == 0.0: b = a
	var fl := Mk.new(); var fr := Mk.new(); knee("skirtl", fl, Vector3(0, y, 0), "l"); knee("skirtr", fr, Vector3(0, y, 0), "r")
	for i in seg:
		var mid := (i + 0.5) * TAU / seg
		if -sin(mid) > 0.45:
			var f := fl if cos(mid) < 0.0 else fr; var p := Vector3(cos(i * TAU / seg), 0, sin(i * TAU / seg) * deep); var q := Vector3(cos((i + 1) * TAU / seg), 0, sin((i + 1) * TAU / seg) * deep); var d := Vector3(0, -high, 0); var col := a if i % 2 else b
			four(f, p * top, q * top, d + q * hem, d + p * hem, col, p + q); four(f, p * (top - 0.012), q * (top - 0.012), d + q * (hem - 0.012), d + p * (hem - 0.012), a.darkened(0.35), -(p + q)); continue
		var u := Vector3(cos(i * TAU / seg), 0, sin(i * TAU / seg) * deep); var w := Vector3(cos((i + 1) * TAU / seg), 0, sin((i + 1) * TAU / seg) * deep); var c := a if i % 2 else b; var t := Vector3(0, y, 0); var h := Vector3(0, y - high, 0)
		four(m.body, t + u * top, t + w * top, h + w * hem, h + u * hem, c, u + w); three(m.body, h, h + u * hem, h + w * hem, a.darkened(0.35), Vector3.DOWN); three(m.body, t, t + u * top, t + w * top, a, Vector3.UP)

# ------------------------------------------------------------------ the head
func skull(c := Color(0, 0, 0, 0)) -> void: m.head.at(); m.head.box(Vector3(0, 0.22, 0), Vector3(0.40, 0.42, 0.40), c if c.a > 0.0 else skin, 0.94)
func eyes(lash := INK, o := {}) -> void:
	## Big ones, with their light in them like a player's, lashes and two sparks. tall, wide: their size. tilt: outer corners up (cat, +) or down (sweet, -). iris: what is
	## around the light, a dark shade of it if not said. only: "l" or "r" when hair hides the other. dull: no sparks.
	var tall: float = o.get("tall", 0.145); var wide: float = o.get("wide", 0.1); var tilt: float = o.get("tilt", 0.0); var iris: Color = o.get("iris", glow.darkened(0.62))
	for s in ["l", "r"]:
		if o.get("only", s) != s: continue
		var x := -1.0 if s == "l" else 1.0; var e := Mk.new(); e.box(Vector3.ZERO, Vector3(wide, tall, 0.02), iris); e.box(Vector3(0, -tall * 0.17, -0.004), Vector3(wide * 0.72, tall * 0.52, 0.02), G())
		if not o.get("dull", false): e.box(Vector3(0.018, tall * 0.2, -0.012), Vector3(0.034, 0.04, 0.01), Color.WHITE); e.box(Vector3(-0.02, -tall * 0.28, -0.014), Vector3(0.018, 0.018, 0.008), Color.WHITE)
		e.at(Vector3(x * 0.006, tall * 0.5 + 0.004, -0.004), Vector3(0, 0, x * tilt)); e.box(Vector3.ZERO, Vector3(wide + 0.026, 0.024, 0.026), lash); e.box(Vector3(x * (wide * 0.5 + 0.012), 0.014, 0), Vector3(0.022, 0.032, 0.02), lash)
		add("eye" + s, e, Vector3(x * 0.1, o.get("y", 0.215), -0.204), "head")
static func pane(k: Mk, p: Vector3, wide: float, tall: float, cols: Array, up := 0.25, down := 0.5, rows := 7) -> void:
	## Something flat and round in her face, seen from the front, with the colours from the top down. up, down: how round it is at each end.
	var half := func(v: float) -> float: return wide * 0.5 * (1.0 - (up if v > 0.0 else down) * pow(absf(v), 2.6))
	for i in rows:
		var a := 1.0 - 2.0 * i / rows; var b := 1.0 - 2.0 * (i + 1) / rows; var ya := Vector3(0, a * tall * 0.5, 0); var yb := Vector3(0, b * tall * 0.5, 0); var ha: float = half.call(a); var hb: float = half.call(b)
		four(k, p + ya - Vector3(ha, 0, 0), p + ya + Vector3(ha, 0, 0), p + yb + Vector3(hb, 0, 0), p + yb - Vector3(hb, 0, 0), cols[i * cols.size() / rows], Vector3.FORWARD)
func gaze(o := {}) -> void:
	## Eyes one could fall into: drawn, not built, with soft lashes. For those who look at you for a while. light: from the lid down. up: a lid that lies flat on them. warm: a last grain of amber in the left one. laugh: the cheeks push.
	var w: float = o.get("wide", 0.122); var t: float = o.get("tall", 0.172); var tilt: float = o.get("tilt", 0.0); var l: Array = o.get("light", AMBER); var up: float = o.get("up", 0.3); var lash: Color = o.get("lash", Color("3c1d1a")); var thick: float = o.get("thick", 0.03); var spark: float = o.get("spark", 1.0); var pupil: float = o.get("pupil", 1.0)
	for s in ["l", "r"]:
		var x := -1.0 if s == "l" else 1.0; var e := Mk.new(); var iris := w * 0.88
		pane(e, Vector3(0, 0, 0.001), w + 0.012, t * 0.95, [Color("cdb9c4"), Color("f4e6e2")], up, 0.55); pane(e, Vector3(0, 0, -0.003), iris, t, [l[0].darkened(0.35)], up, 0.5); pane(e, Vector3(0, -0.002, -0.006), iris - 0.018, t - 0.018, l, up, 0.52, 10)
		pane(e, Vector3(0, t * 0.05, -0.009), iris * 0.36 * pupil, t * 0.4 * pupil, [l[0].darkened(0.6)], 0.4, 0.5, 5); pane(e, Vector3(0, -t * 0.335, -0.009), iris * 0.5, t * 0.1, [G()], 0.1, 0.7, 3)
		if o.get("warm", false) and s == "l": pane(e, Vector3(0.018, -t * 0.2, -0.011), 0.022, 0.026, [Color("e0922c")], 0.6, 0.6, 3)
		if spark > 0.0: pane(e, Vector3(0.024, t * 0.22, -0.012), 0.04 * spark, 0.05 * spark, [Color.WHITE], 0.4, 0.4, 5); if spark > 0.8: pane(e, Vector3(-0.024, -t * 0.2, -0.012), 0.022, 0.024, [Color.WHITE], 0.5, 0.5, 3); pane(e, Vector3(0.03, -t * 0.06, -0.012), 0.012, 0.012, [Color.WHITE], 0.5, 0.5, 3)
		# lashes: a soft bow over it, a long one at the outer corner, a short one before it, and a thin line below
		var y := t * 0.5 + 0.002; var h := w * 0.5; var up2 := tilt * w
		lock(e, [Vector3(-x * (h + 0.002), y - 0.008 - up2 * 0.5, -0.006), Vector3(-x * h * 0.5, y + 0.002 - up2 * 0.25, -0.01), Vector3(x * h * 0.45, y + 0.004 + up2 * 0.25, -0.01), Vector3(x * (h + 0.008), y - 0.016 + up2 * 0.5, -0.008), Vector3(x * (h + 0.032), y + 0.0 + up2 * 1.1, 0.0)], [thick * 0.35, thick * 0.9, thick * 1.1, thick, 0.0], 0.018, lash, Vector3(0, 0, -1))
		lock(e, [Vector3(x * h * 0.7, y + 0.002 + up2 * 0.3, -0.006), Vector3(x * (h + 0.014), y + 0.026 + up2 * 0.9, -0.002)], [thick * 0.6, 0.0], 0.014, lash, Vector3(0, 0, -1))
		if o.get("laugh", false): lock(e, [Vector3(-x * h * 0.15, -t * 0.5 - 0.006, -0.013), Vector3(x * h * 0.4, -t * 0.5 - 0.002, -0.015), Vector3(x * (h + 0.006), -t * 0.5 + 0.012, -0.013)], [0.01, 0.024, 0.024], 0.012, skin.lerp(PINK, 0.25), Vector3(0, 0, -1)); lock(e, [Vector3(-x * h * 0.1, -t * 0.5 + 0.007, -0.018), Vector3(x * h * 0.6, -t * 0.5 + 0.014, -0.018), Vector3(x * (h + 0.008), -t * 0.5 + 0.034, -0.016)], [0.0, 0.01, 0.0], 0.008, lash, Vector3(0, 0, -1))
		else: lock(e, [Vector3(x * h * 0.05, -t * 0.5 - 0.002, -0.008), Vector3(x * h * 0.75, -t * 0.5 + 0.014 + up2 * 0.2, -0.008), Vector3(x * (h + 0.006), -t * 0.5 + 0.045 + up2 * 0.4, -0.006)], [0.0, 0.009, 0.0], 0.008, lash, Vector3(0, 0, -1))
		add("eye" + s, e, Vector3(x * 0.1, o.get("y", 0.215), -0.204), "head")
func brows(c: Color, tilt := 0.0, y := 0.335, one := 0.0) -> void:
	## tilt: + worried, - cross. one: so much higher is the left one.
	for s in [-1.0, 1.0]: m.head.at(Vector3(s * 0.1, y + (one if s < 0.0 else 0.0), -0.2), Vector3(0, 0, -s * tilt)); m.head.box(Vector3.ZERO, Vector3(0.095, 0.02, 0.02), c)
	m.head.at()
func blush(c := PINK) -> void: for s in [-1.0, 1.0]: m.head.box(Vector3(s * 0.145, 0.118, -0.2), Vector3(0.065, 0.03, 0.01), skin.lerp(c, 0.65))
func mouth(k := "smile", c := Color("8a3a44")) -> void:
	## smile, grin (with a fang), smirk, flat, oh, cat, pout. It moves when they speak.
	var q := Mk.new()
	match k:
		"smile": for s in [-1.0, 1.0]: q.at(Vector3(s * 0.022, 0, 0), Vector3(0, 0, s * 0.35)); q.box(Vector3.ZERO, Vector3(0.05, 0.016, 0.012), c)
		"grin": q.box(Vector3.ZERO, Vector3(0.13, 0.05, 0.01), c, 1.25); q.box(Vector3(0, 0.014, -0.004), Vector3(0.13, 0.016, 0.01), Color.WHITE, 1.05); q.at(Vector3(0.04, -0.002, -0.004), Vector3(PI, 0, 0)); q.cyl(Vector3.ZERO, 0.013, 0.0, 0.032, Color.WHITE, 4)
		"smirk": q.at(Vector3(-0.018, 0, 0), Vector3(0, 0, 0.06)); q.box(Vector3.ZERO, Vector3(0.05, 0.015, 0.012), c); q.at(Vector3(0.022, 0.009, 0), Vector3(0, 0, 0.5)); q.box(Vector3.ZERO, Vector3(0.042, 0.015, 0.012), c)
		"flat": q.box(Vector3.ZERO, Vector3(0.07, 0.015, 0.012), c)
		"oh": q.box(Vector3.ZERO, Vector3(0.045, 0.045, 0.012), c, 0.8)
		"cat": for s in [-1.0, 1.0]: for w in [0.0, 1.0]: q.at(Vector3(s * (0.014 + 0.026 * w), 0, 0), Vector3(0, 0, s * (0.6 if w else -0.6))); q.box(Vector3.ZERO, Vector3(0.034, 0.014, 0.012), c)
		"pout": for s in [-1.0, 1.0]: q.at(Vector3(s * 0.018, 0, 0), Vector3(0, 0, -s * 0.4)); q.box(Vector3.ZERO, Vector3(0.04, 0.016, 0.012), c)
	add("mouth", q, Vector3(0, 0.078, -0.203), "head")

# ------------------------------------------------------------------ hair, and all that bends
func cap(c: Color, high := 0.19) -> void:
	## The top of the head of hair, rounded, down to just over the eyebrows at the sides and behind.
	m.head.box(Vector3(0, 0.36 + high * 0.28, 0.02), Vector3(0.455, high * 0.56, 0.45), c, 0.97); m.head.box(Vector3(0, 0.36 + high * 0.78, 0.02), Vector3(0.441, high * 0.44, 0.436), c, 0.76)
func nape(c: Color, low := 0.1, deep := 0.09) -> void: m.head.box(Vector3(0, (0.44 + low) * 0.5, 0.165 + deep * 0.5), Vector3(0.44, 0.44 - low, deep), c, 1.02)
func sides(c: Color, low := 0.14, front := -0.06, thick := 0.05) -> void:
	## Beside the face, from the cap down, and from `front` to the back. Without them the head is bare there.
	for s in [-1.0, 1.0]: m.head.box(Vector3(s * (0.195 + thick * 0.5), (0.45 + low) * 0.5, (front + 0.235) * 0.5), Vector3(thick, 0.45 - low, 0.235 - front), c)
func fringe(c: Color, l: Array, y := 0.445, tip := Color(0, 0, 0, 0)) -> void:
	## Locks over the forehead: [where it starts (x), where its tip is (x, y), how wide]. The eyes are from 0.15 to 0.28.
	for q in l: lock(m.head, [Vector3(q[0], y + 0.03, -0.17), Vector3(lerpf(q[0], q[1], 0.45), y - 0.025, -0.232), Vector3(q[1], q[2], -0.222)], [q[3], q[3] * 0.92, 0.012], 0.045, c, Vector3(0, 0.15, -1), tip)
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
