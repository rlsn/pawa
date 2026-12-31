class_name Photo
extends Control
## The team photo. A moment after a boss falls everybody who fought it is on a picture: in a row, each in a pose of their own, with the boss behind them.
## Nobody has to stand still for it. The people are copies on a small stage of their own, laid over a picture of the place, so the real ones keep their
## controls and a monster can do no more than walk through the background. The print slides in at the edge, one key saves it, and it leaves by itself.

const PIC := Vector2i(1536, 864)       # the picture
const PAPER := Vector2i(1600, 1050)    # and the paper around it
const AT := Vector2(32, 32)
const WAIT := 2.0              # seconds after the boss fell, when the smoke is gone
const STAYS := 9.0
const KEEP := 24               # photos that can still be looked at. They live as long as the page is open
const APART := 1.25            # metres between two people
const FOV := 36.0
const HIDDEN := 1 << 19        # the layer of the real players while the place is photographed
static var I: Photo

var all: Array = []            # {boss, sub, day, file, who, jpg, thumb}, the newest last
var t := -1.0                  # how long the print has been on the screen, or -1
var said := -1.0               # since it was saved
var busy := false
var snaps := 0                 # how many were ever taken

func _init() -> void: I = self
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false

# ------------------------------------------------------------------ taking it
func due(b: Boss) -> void:
	## A boss has fallen. Everybody makes the same picture for themselves, so all that is random comes from the boss.
	if Game.practice: return
	var d := {"type": b.type, "seed": hash([b.type, b.eid]), "at": b.global_position, "ids": b.credit.keys(), "boss": b.title(), "sub": _where(b)}
	Game.later(WAIT, func(): _take(d))

func _where(b: Boss) -> String:
	var l := [Loc.t(Geo.BIOME_NAME[World.I.biome(b.global_position.x, b.global_position.z, b.global_position.y)])]
	if Floors.endless(): l.append(Loc.f("Wave {0}", [Floors.wave]))
	else:
		if Floors.plus > 0: l.append(Loc.f("NG+{0}", [Floors.plus]))
		if Game.asc > 0: l.append(Loc.f("Ascension {0}", [Game.asc]))
	return "   ".join(l)

static func _cast(d: Dictionary) -> Array:
	## Who is on it: whoever hurt it or was around, in an order that is the same for everybody.
	var l := Game.players().filter(func(p): return p.pid in d.ids or p == Game.player and Net.my_id in d.ids or p.global_position.distance_to(d.at) < 160.0)
	l.sort_custom(func(a, b): return _id(a) < _id(b)); return l
static func _id(p: Node3D) -> int: return Net.my_id if p == Game.player else p.pid

func _take(d: Dictionary) -> void:
	var cast := _cast(d); if busy or cast.is_empty(): return
	busy = true; var run := Game.session; var now := Time.get_datetime_dict_from_system()
	var pic := {"boss": d.boss, "sub": d.sub, "day": "%d-%02d-%02d" % [now.year, now.month, now.day], "who": cast.map(func(p): return p.pname), "jpg": PackedByteArray(), "thumb": null}
	pic["file"] = "pawa-%s-%s-%02d%02d%02d.jpg" % [d.type, pic.day, now.hour, now.minute, now.second]
	if DisplayServer.get_name() != "headless":      # one step a picture, so that none of them takes long
		var hub := Node.new(); add_child(hub); var far := distance(cast.size()); var stage := MuseumUi.room(hub, PIC)
		var row := _line_up(stage.get_node("hall"), cast, d.seed); await get_tree().process_frame
		_beaten(stage.get_node("hall"), d.type, cast.size()); await get_tree().process_frame
		var place := _place(hub, d.at, far); var real := _apart(true); await get_tree().process_frame
		_apart(false, real); var cam: Camera3D = stage.get_node("cam"); cam.fov = FOV; cam.look_at_from_position(EYE + Vector3(0, 0, far), AIM); stage.render_target_update_mode = SubViewport.UPDATE_ONCE; await get_tree().process_frame
		var tags := []; for i in row.size(): var q := cam.unproject_position(row[i].foot); tags.append([q, pic.who[i], Game.HERO_COLORS[posmod(row[i].color, Game.HERO_COLORS.size())]])
		var paper := SubViewport.new(); paper.size = PAPER; paper.disable_3d = true; paper.render_target_update_mode = SubViewport.UPDATE_ONCE; hub.add_child(paper)
		var sheet := Control.new(); sheet.size = PAPER; sheet.draw.connect(_print.bind(sheet, [place.get_texture(), stage.get_texture()], tags, pic)); paper.add_child(sheet); await get_tree().process_frame
		var img := paper.get_texture().get_image(); hub.queue_free(); await get_tree().process_frame
		img.convert(Image.FORMAT_RGB8); pic.jpg = img.save_jpg_to_buffer(0.9); img.resize(PAPER.x * 3 / 10, PAPER.y * 3 / 10, Image.INTERPOLATE_BILINEAR); pic.thumb = ImageTexture.create_from_image(img)
	busy = false; all.append(pic); snaps += 1; if all.size() > KEEP: all.pop_front()
	if run == Game.session and Game.playing: t = 0.0; said = -1.0; Sfx.play("pickup", -10.0, 1.6)

const EYE := Vector3(0, 1.9, 0)
const AIM := Vector3(0, 1.45, 0)
static func distance(n: int) -> float: return maxf(6.2, 3.4 + n * APART * 0.95)      # all of them fit in, with room for the boss

func _apart(on: bool, was := []) -> Array:
	## The real players step out of the picture, and nobody sees it: only the camera of the photo ignores that layer.
	if on:
		var l := Game.players(); for q in Game.poi.nodes.values(): if q.d.t == "beacon": for k in ["node", "l", "beam"]: if q.get(k) is Node3D: l.append(q[k])      # nor the sign that calls the boss, which would stand right in the middle
		for p in l:
			var vs: Array = p.find_children("*", "VisualInstance3D", true, false); if p is VisualInstance3D: vs.append(p)
			for v in vs: was.append([v, v.layers]); v.layers = HIDDEN
	else: for q in was: if is_instance_valid(q[0]): q[0].layers = q[1]
	return was

func _place(hub: Node, at: Vector3, far: float) -> SubViewport:
	## Where it happened, from the side with the best view.
	var v := SubViewport.new(); v.size = PIC; v.msaa_3d = Viewport.MSAA_2X; hub.add_child(v); var c := Camera3D.new(); c.fov = FOV; c.far = 1200.0; c.cull_mask &= ~HIDDEN; v.add_child(c); c.current = true
	var o := Vector3(at.x, World.I.ground_ray(at, 3.0, 40.0), at.z); var best := Vector2(0, 1); var most := -1e9
	for i in 24:
		var u := Vector2.from_angle(i * TAU / 24.0); var n := _view(o, Vector3(u.x, 0, u.y), far); if n > most: most = n; best = u
	c.look_at_from_position(o + Vector3(best.x, 0, best.y) * far + EYE, o + AIM); v.render_target_update_mode = SubViewport.UPDATE_ONCE
	return v

static func _view(o: Vector3, u: Vector3, far: float) -> float:
	## How good it looks with the camera in direction u: nothing in the way, level ground under everybody, and something to see far behind them.
	var eye := o + u * far + EYE; var n := 0.0; var side := u.cross(Vector3.UP)
	if not Combat.I._ray(o + EYE, eye + u * 0.5, 1).is_empty(): n -= 40.0
	for k in [0.4, 1.0]: n -= 4.0 * absf(World.I.ground_ray(o + u * far * k, 6.0, 20.0) - o.y)
	for k in [-2.0, 2.0]: n -= 2.0 * absf(World.I.ground_ray(o + side * k, 6.0, 20.0) - o.y)
	for a in [-0.4, 0.0, 0.4]:
		var w := (-u).rotated(Vector3.UP, a); var hit := Combat.I._ray(o + EYE, o + EYE + w * 60.0 + Vector3.UP * 4.0, 1); var d: float = 60.0 if hit.is_empty() else o.distance_to(hit.position)
		n += minf(d, 30.0) * 0.2 - (3.0 if d > 59.0 else 0.0)      # a skyline is nicer than nothing at all
	return n

# ------------------------------------------------------------------ the stage. The camera looks along -z

func _line_up(hall: Node3D, cast: Array, sd: int) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = sd; var poses := range(POSES.size()); for i in range(poses.size() - 1, 0, -1): var j := rng.randi_range(0, i); var x: int = poses[i]; poses[i] = poses[j]; poses[j] = x
	var out := []; var up := cast.filter(func(p): return not p.down); var low := cast.size() - up.size(); var lying := 0; var mid := -0.85 if up.size() < 3 else 0.0      # one or two make room for the boss
	for i in cast.size():
		var p: Node3D = cast[i]; var r := Look.of(p); hall.add_child(r); r.animate(0.016, 0.0); var o := Vector3.ZERO
		if p.down:      # still on the floor, and making the best of it
			o = Vector3((lying - (low - 1) * 0.5) * 2.3, 0, 1.2); lying += 1
			r.transform.basis = Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI); pose(r, LIES); r.position = o; r.rest()
		else:
			var k := up.find(p); var x := (k - (up.size() - 1) * 0.5) * APART; o = Vector3(x + mid, 0, 0.0 if up.size() < 3 else 0.35 * absf(x) / APART)
			r.rotation.y = PI - x * 0.06; r.position = o; pose(r, POSES[poses[k % poses.size()]])
		out.append({"color": p.color if p is Puppet else Game.color, "foot": o + Vector3(0, 0, 0.35)}); _shade(hall, o + Vector3.UP * 0.01, Vector2(2.2, 0.8) if p.down else Vector2(1.1, 0.7), 0.5)
	return out

## hip height, hop, body, head, and for the left and the right side: arm, forearm, leg, shin. What is written for the right is mirrored for the left if there is only one.
const HIP := [Vector3(-0.3, 0, 0.85), Vector3(0.3, 0, -1.5)]      # a hand on the hip
const STAND := [Vector3(0, 0, 0.14), Vector3.ZERO]
const POSES := [
	{"arm": [[Vector3(0, 0, 1.5), Vector3(0, 0, 1.75)]], "leg": [[Vector3(0, 0, 0.24), Vector3.ZERO]], "head": Vector3(0.1, 0.5, 0)},                                                          # flexing
	{"arm": [[Vector3(0, 0, 2.65), Vector3(0, 0, 0.1)]], "leg": [[Vector3(0, 0, 0.45), Vector3(-0.5, 0, 0)]], "hop": 0.5, "head": Vector3(0.2, 0, 0)},                                      # a star jump
	{"arm": [HIP, [Vector3(2.95, 0, 0.35), Vector3(0.05, 0, 0)]], "leg": [STAND, [Vector3(0, 0, 0.3), Vector3.ZERO]], "body": Vector3(0, 0, -0.1), "head": Vector3(0.3, -0.3, 0)},       # one finger to the sky
	{"arm": [[Vector3(1.5, 0, -0.9), Vector3(0.3, 0, -1.3)], [Vector3(0, 0, 2.2), Vector3.ZERO]], "leg": [[Vector3(0.1, 0, 0.35), Vector3.ZERO], STAND], "body": Vector3(-0.15, 0, 0.18), "head": Vector3(-0.45, 0.35, 0.2)},      # the dab
	{"arm": [HIP, [Vector3(1.5, 0, 0.05), Vector3.ZERO]], "leg": [STAND], "body": Vector3(0, 0.25, 0)},                                                                                  # you there, behind the camera
	{"arm": [[Vector3(1.0, 0, 1.25), Vector3(0.5, 0, 0)]], "leg": [[Vector3(-0.15, 0, 0.1), Vector3(-1.45, 0, 0)], [Vector3(1.5, 0, 0.1), Vector3(-1.5, 0, 0)]], "hip": 0.52, "head": Vector3(0.15, 0, 0)},      # on one knee: ta-da
	{"arm": [HIP], "leg": [[Vector3(0, 0, 0.26), Vector3.ZERO]], "body": Vector3(0.12, 0, 0), "head": Vector3(0.2, 0, 0.1)}]                                                             # the hero
const LIES := {"arm": [[Vector3(0, 0, 0.1), Vector3.ZERO], [Vector3(0, 0, 2.6), Vector3(0, 0, 0.9)]], "leg": [[Vector3(0.9, 0, 0), Vector3(-1.4, 0, 0)], [Vector3.ZERO, Vector3.ZERO]], "head": Vector3(0, 0, 0.3)}

static func pose(r: Rig, q: Dictionary) -> void:
	var hip: float = q.get("hip", r.parts.legl.position.y); var dy: float = hip - r.parts.legl.position.y; for n in ["body", "legl", "legr"]: r.parts[n].position.y += dy
	r.rot("body", q.get("body", Vector3.ZERO)); r.rot("head", q.get("head", Vector3.ZERO)); r.position.y += q.get("hop", 0.0)
	for w in [["arm", "fore"], ["leg", "shin"]]:
		for i in 2: var l: Array = q[w[0]]; var a: Array = l[mini(i, l.size() - 1)]; var m := Vector3(1, 1, 1 if i else -1); for k in 2: r.rot(w[k] + "lr"[i], a[k] * m)

func _beaten(hall: Node3D, type: String, n: int) -> void:
	## The boss behind them, small enough to fit in and out cold. Only the lady keeps her dignity.
	var her := type == Geo.DAIS.boss; var tilt := Node3D.new(); hall.add_child(tilt); var tall := minf(distance(n) * 0.5, 4.0); var x := 1.25 if n < 3 else 0.0
	if her: var l := Lady.new(); l.rig = Rig.new(); l.rig.mat = Lady.skin(); l.parts = (load("res://data/lady.res") as LadyData).parts; l.dress_up(tilt); l.rig.free(); l.free()
	else: var b := Boss.new(); tilt.add_child(b); b.exhibit(type); b.visuals(0.016)
	var m := MuseumUi._measure(tilt); var k := minf(tall / maxf(m.hi - m.lo, 0.1), tall * 0.95 / maxf(m.r, 0.1)); var z: float = -1.2 - m.r * k * 0.8
	tilt.scale = Vector3.ONE * k; tilt.rotation = Vector3(0, PI - 0.25, 0.0 if her else 0.16); tilt.position = Vector3(x, -m.lo * k, z); _shade(hall, Vector3(x, 0.0, z), Vector2(m.r * k * 2.2, m.r * k * 1.6), 0.45)
	if her: return
	var s := Mk.new(); for i in 7: var a := i * TAU / 7.0; for q in 2: s.at(Vector3(cos(a) * 1.3, sin(a) * 0.3, sin(a) * 0.6), Vector3(0, 0, a + q * PI * 0.25)); s.box(Vector3.ZERO, Vector3(0.2, 0.2, 0.06), Color("ffd23f"))
	var mi := MeshInstance3D.new(); mi.mesh = s.mesh(); mi.material_override = MuseumUi.mat_of(Kit.SUN); mi.position = Vector3(x - 0.16 * (m.hi - m.lo) * k, (m.hi - m.lo) * k + 0.2, z + 0.5); hall.add_child(mi)

static var _blot: GradientTexture2D
static func _shade(hall: Node3D, p: Vector3, s: Vector2, a: float) -> void:
	if _blot == null:
		_blot = GradientTexture2D.new(); _blot.fill = GradientTexture2D.FILL_RADIAL; _blot.fill_from = Vector2(0.5, 0.5); _blot.fill_to = Vector2(1.0, 0.5); _blot.width = 64; _blot.height = 64
		var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); _blot.gradient = g
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = _blot; m.albedo_color = Color(0.05, 0.03, 0.1, a)
	var q := PlaneMesh.new(); q.size = s; var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = m; mi.position = p; hall.add_child(mi)

# ------------------------------------------------------------------ the paper
func _print(c: Control, pics: Array, tags: Array, pic: Dictionary) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, PAPER), Color("fbf8f0")); var r := Rect2(AT, PIC); c.draw_rect(r.grow(3), Color(Kit.INK, 0.25))
	for q in pics: c.draw_texture_rect(q, r, false)
	for q in tags: Kit.text(c, AT + q[0] + Vector2(0, 34), q[1], Kit.fit(q[1], 26, 190.0, "bold"), q[2].lightened(0.45), "bold", 1, 200.0, 9)
	var y := r.end.y; var w := Kit.width(pic.day, 24, "num"); var W := Kit.width("pawa.dev", 34, "head")
	Kit.text(c, Vector2(44, y + 76), Loc.f("{0} defeated", [pic.boss]), 58, Kit.INK, "head", 0, PAPER.x - 160.0 - maxf(w, W)); Kit.text(c, Vector2(46, y + 118), pic.sub, 26, Color(Kit.INK, 0.65), "bold", 0, 1000.0)
	Kit.text(c, Vector2(PAPER.x - 46, y + 70), "pawa.dev", 34, Kit.HOT, "head", 2); Kit.text(c, Vector2(PAPER.x - 46, y + 116), pic.day, 24, Color(Kit.INK, 0.65), "num", 2)

func save(pic: Dictionary) -> void:
	## Into the downloads of the browser, or among the pictures of this computer.
	if pic.jpg.is_empty(): return
	if OS.has_feature("web"): JavaScriptBridge.download_buffer(pic.jpg, pic.file, "image/jpeg"); _kept(pic, Loc.t("You find it in your downloads.")); return
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES); dir = (dir if dir != "" else OS.get_user_data_dir()).path_join("PAWA"); DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join(pic.file), FileAccess.WRITE)
	if f == null: Game.toast(Loc.t("The photo could not be saved"), Kit.RED); Sfx.play("deny", -6.0); return
	f.store_buffer(pic.jpg); f.close(); _kept(pic, dir.path_join(pic.file))

func _kept(pic: Dictionary, where: String) -> void: pic["saved"] = true; said = 0.0; Sfx.play("chime", -8.0); Game.toast(Loc.t("Photo saved"), Kit.SUN, "", where)

# ------------------------------------------------------------------ the print at the edge
func showing() -> bool: return t >= 0.0 and Game.playing and not Game.ui_open and not Game.player.down

func press() -> bool:
	## The key: saves the print that is there, else opens all of them.
	if showing():
		if said < 0.0: save(all[-1])
	elif all.is_empty(): return false
	else: Game.ui.open_album()
	return true

func _process(dt: float) -> void:
	if not Game.playing: t = -1.0
	visible = showing(); if not visible: return      # it waits behind an open page
	t += dt; if said >= 0.0: said += dt
	if t > STAYS or said > 1.8: t = -1.0; visible = false; return
	queue_redraw()

func box() -> Rect2: var w := clampf(size.x * 0.17, 180.0, 270.0); return Rect2(size.x - w - 40.0, size.y - 264.0 - w * PAPER.y / PAPER.x, w, w * PAPER.y / PAPER.x)      # over your powers and the choice that waits, under the radar

func _draw() -> void:
	var r := box(); var pic: Dictionary = all[-1]; var out := smoothstep(STAYS - 0.4, STAYS, t) if said < 0.0 else smoothstep(1.4, 1.8, said); var e := 1.0 - pow(1.0 - clampf(t * 2.6, 0.0, 1.0), 3.0) - out
	var c := r.get_center() + Vector2((1.0 - e) * (r.size.x + 60.0), 0); draw_set_transform(c, 0.035 + (1.0 - e) * 0.25); var q := Rect2(-r.size * 0.5, r.size)
	draw_rect(Rect2(q.position + Vector2(4, 6), q.size), Color(0, 0, 0, 0.35)); draw_rect(q.grow(2), Color("fbf8f0"))
	if pic.thumb: draw_texture_rect(pic.thumb, q, false)
	var k := r.size.x / PAPER.x; draw_rect(Rect2(q.position + AT * k, Vector2(PIC) * k), Color(1, 1, 1, 1.0 - smoothstep(0.3, 1.3, t)))      # it develops
	draw_set_transform(Vector2.ZERO); var s := Loc.t("Photo saved") if said >= 0.0 else Loc.t("Save the photo"); var kn := Game.key_name("photo"); var kw := maxf(Kit.width(kn, 15, "num") + 16.0, 28.0) if said < 0.0 else 0.0; var x := c.x - (kw + 8.0 + Kit.width(s, 17, "bold")) * 0.5; var y := r.end.y + 26.0
	if said < 0.0: Kit.key(self, Vector2(x, y - 6), kn, e, 15)
	Kit.text(self, Vector2(x + kw + 8.0, y), s, 17, Color(Kit.SUN if said >= 0.0 else Color.WHITE, clampf(e, 0.0, 1.0)), "bold", 0, 0.0, 6)
