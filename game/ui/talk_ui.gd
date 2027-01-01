class_name TalkUi
extends Control
## What people say, a line at a time, at the foot of the screen. It never stops the game and never waits for a key, see Story.
const FACE := 92.0
var lines: Array = []          # still to come: [who, text]
var line: Array = []           # being said
var t := 0.0; var gap := 0.0
var fresh := false             # it is new to you
var title := ""; var title_t := 99.0      # the name of an attack
var name_of: Array = []; var name_t := 99.0      # who has just come in: name, what they stand for, colour
var faces := {}                # who -> the stage their portrait was taken on
var mask := {}                 # who -> another portrait, as long as they look like that (LADY CLAUDE after midnight)
var todo := []                 # whose is still to be taken
var more := true               # somebody is still to be made, see Guise.ahead
var lamp := []                 # [middle, radius] of the light that is safe to stand in, see the porch light of cast/margot.gd
var dim := 0.0

func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
func scene(l: Array, is_new: bool) -> void: lines = l.duplicate(); line = []; t = 0.0; gap = 0.35; fresh = is_new
func card(s: String) -> void: title = s; title_t = 0.0
func sign(s: String, sub: String, col: Color) -> void: name_of = [s, sub, col]; name_t = 0.0
func hush() -> void: lines.clear(); line = []
func says(w: String) -> bool: return not line.is_empty() and line[0] == w and t < Loc.t(line[1]).length() * (0.034 if Loc.lang == "en" else 0.07)      # their mouth moves
func busy() -> bool: return not line.is_empty() or not lines.is_empty()

func prepare() -> void:
	## Takes the portraits once, while a world is being entered, so that nothing has to be made ready in the middle of a fight.
	if not faces.is_empty() or not todo.is_empty() or DisplayServer.get_name() == "headless": return
	Story.wake(); for w in Story.WHO: if Guise.has(w): todo.append(w)      # one a frame
	todo.append("lady")
func portrait(w: String) -> void:
	## Once more for whoever has changed since.
	if faces.has(w): faces[w].queue_free()
	if w == "lady": _her(); return
	var v := MuseumUi.room(self, Vector2i(192, 192)); var r := Guise.of(w); v.get_node("hall").add_child(r); r.scale = Vector3.ONE; r.animate(0.02, 0.0); r.rotation.y = PI - 0.35
	v.get_node("cam").look_at_from_position(Vector3(0, 1.74, 2.35), Vector3(0, 1.66, 0)); v.render_target_update_mode = SubViewport.UPDATE_ONCE; faces[w] = v; _strike(r)

func _strike(n: Node) -> void: var i := n.get_instance_id(); get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_id_valid(i): instance_from_id(i).queue_free())      # the picture stays, and by then somebody may have taken another
func _her() -> void:
	## LADY CLAUDE after midnight is no player model.
	var v := MuseumUi.room(self, Vector2i(192, 192)); var g := Node3D.new(); v.get_node("hall").add_child(g); var o := Lady.doll(g); o.book.visible = false; o.head.rotation = Vector3(-0.05, 0.12, 0.06); g.rotation.y = PI - 0.35
	v.get_node("cam").look_at_from_position(Vector3(0, 1.30, 2.05), Vector3(0, 1.22, 0)); v.render_target_update_mode = SubViewport.UPDATE_ONCE; faces["lady"] = v; _strike(g)

func _process(dt: float) -> void:
	visible = Game.playing
	if not visible:
		hush(); lamp = []; dim = 0.0
		if more and World.I != null and World.I.whole and not OS.has_feature("web") and DisplayServer.get_name() != "headless": more = Guise.ahead()      # at the title there is time
		return
	if not todo.is_empty(): portrait(todo.pop_front())
	if get_tree().paused: queue_redraw(); return      # nobody talks to a menu
	var p := Game.player; var near: bool = not lamp.is_empty() and p != null and Vector2(p.global_position.x - lamp[0].x, p.global_position.z - lamp[0].z).length() < 90.0
	title_t += dt; name_t += dt; dim = move_toward(dim, 1.0 if near else 0.0, dt * 2.5)
	if line.is_empty():
		gap -= dt; if gap <= 0.0 and not lines.is_empty(): line = lines.pop_front(); t = 0.0; if line[0] == "thea" and not Story.home("street"): Sfx.play("click" if Sfx.lib.has("click") else "slot", -16.0, 0.7)
	else:
		var s := Loc.t(line[1]); var was := t; t += dt; var speed := 0.034 if Loc.lang == "en" else 0.07
		if t < s.length() * speed and int(t / 0.085) != int(was / 0.085) and line[0] != "hand": Sfx.play("lady_voice", -15.0, Story.WHO[line[0]].get("pitch", 1.0) * randf_range(0.93, 1.1))
		if line[0] == "hand" and was == 0.0: Sfx.play("lady_page", -14.0)
		if t > Story.time_of(s): line = []; gap = 0.12
	queue_redraw()

func box() -> Rect2:
	## Between your health and your powers. A narrow window has no room there, so it goes above them.
	var S := size; var w := clampf(S.x - 760.0, minf(520.0, S.x - 40.0), 720.0); return Rect2((S.x - w) * 0.5, S.y - (188.0 if S.x >= 1280.0 else 330.0), w, 104.0)

func _draw() -> void:
	if dim > 0.01: _night()
	if Game.ui_open: return
	if name_t < 3.4:      # at the side, so that you see who it is
		var a := smoothstep(0.0, 0.3, name_t) * smoothstep(3.4, 2.9, name_t); var k := 1.0 - pow(1.0 - clampf(name_t * 1.8, 0.0, 1.0), 3.0); var fs := int(clampf(size.x * 0.036, 30.0, 64.0)); var p := Vector2(size.x * 0.05 - (1.0 - k) * 120.0, size.y * 0.36); var w := Kit.width(name_of[0], fs, "head")
		Kit.slab(self, Rect2(-40.0, p.y - fs * 1.15, (p.x + w + 90.0) * k, fs * 2.35), Color(Kit.INK, 0.78 * a), 30.0); draw_rect(Rect2(p + Vector2(2, fs * 0.24), Vector2(w * k, 4.0)), Color(name_of[2], a)); Kit.text(self, p, name_of[0], fs, Color(1, 1, 1, a), "head", 0, 0, 10); Kit.text(self, p + Vector2(4, fs * 0.8), name_of[1], int(fs * 0.38), Color(name_of[2].lightened(0.4), a), "bold", 0, 0, 5)
	if title_t < 2.0:
		var a := smoothstep(0.0, 0.12, title_t) * smoothstep(2.0, 1.5, title_t); var k := 1.0 - pow(1.0 - clampf(title_t * 4.0, 0.0, 1.0), 3.0); var w := Kit.width(title, 32, "head"); var y := size.y * 0.235
		Kit.slab(self, Rect2(size.x * 0.5 - (w * 0.5 + 44.0) * k, y - 34.0, (w + 88.0) * k, 48.0), Color(Kit.INK, 0.62 * a), 14.0); Kit.text(self, Vector2(size.x * 0.5 + (1.0 - k) * 160.0, y), title, 32, Color(1, 1, 1, a), "head", 1, 0, 6)
	if line.is_empty(): return
	var who: String = line[0]; var q: Dictionary = Story.WHO[who]; var col: Color = q.c; var s := Loc.t(line[1]); var all := Story.time_of(s); var a := smoothstep(0.0, 0.15, t) * smoothstep(all, all - 0.25, t); var r := box(); r.position.y += (1.0 - smoothstep(0.0, 0.2, t)) * 14.0
	Kit.box(self, r, Color(Kit.INK, 0.86 * a), Color(col, 0.9 * a), 2, 14); var face := Rect2(r.position + Vector2(6, 6), Vector2(FACE, FACE)); Kit.box(self, face, Color(col.darkened(0.55), a), Color(0, 0, 0, 0), 0, 10)
	var speaks := t < s.length() * (0.034 if Loc.lang == "en" else 0.07)
	if who == "hand": _quill(face, a)
	elif who == "thea" and not Story.home("street"): _radio(face, a, speaks)
	elif faces.has(mask.get(who, who)): var bob := absf(sin(t * 13.0)) * 3.0 if speaks else 0.0; draw_texture_rect(faces[mask.get(who, who)].get_texture(), Rect2(face.position - Vector2(0, bob), face.size), false, Color(1, 1, 1, a))
	var x := face.end.x + 18.0; Kit.text(self, Vector2(x, r.position.y + 28), Loc.t(q.n), 16, Color(col.lightened(0.25), a), "bold", 0, r.end.x - x - 90.0)
	if fresh and line[0] != "": var nw := Loc.t("New"); var ww := Kit.width(nw, 13, "bold") + 16.0; Kit.box(self, Rect2(r.end.x - ww - 12, r.position.y + 11, ww, 21), Kit.q(Color(Kit.SUN, a)), Color(0, 0, 0, 0), 0, 6); Kit.text(self, Vector2(r.end.x - 12 - ww * 0.5, r.position.y + 26), nw, 13, Color(Kit.INK, a), "bold", 1)
	var room := r.end.x - x - 18.0; var fs := 22 if Kit.lines(s, room, 22, "bold").size() <= 2 else 18; var shown := int(t / (0.034 if Loc.lang == "en" else 0.07)); var y := r.position.y + 57.0
	for l in Kit.lines(s, room, fs, "bold"):      # broken where the whole line breaks, so no word jumps while it is being said
		if shown <= 0: break
		Kit.text(self, Vector2(x, y), l.left(shown), fs, Color(1, 1, 1, a), "bold"); shown -= l.length(); y += fs * 1.32
	if Story.skippable(): Kit.keys(self, Vector2(r.end.x - 4.0, r.position.y - 20.0), [[Game.key_name("use"), Loc.t("Skip")]], a, 2, 14)

func _radio(r: Rect2, a: float, speaks: bool) -> void:
	## Nobody sees Thea until she is home. There is only the dial.
	var c := r.get_center(); draw_circle(c, 33.0, Color(0.04, 0.07, 0.12, a), true, -1, true); draw_arc(c, 33.0, 0, TAU, 40, Color("5aa9ff", a), 2.5, true)
	for i in 7: var h := 5.0 + (absf(sin(t * 17.0 + i * 1.9)) * 22.0 if speaks else 3.0 * absf(sin(t * 2.0 + i))); draw_line(c + Vector2(-21 + i * 7, -h * 0.5), c + Vector2(-21 + i * 7, h * 0.5), Color("9fd0ff", a), 3.5, true)
	Kit.text(self, Vector2(c.x, r.end.y - 4), "99.6", 12, Color("9fd0ff", a), "num", 1)
func _quill(r: Rect2, a: float) -> void:
	var c := r.get_center(); var p := [Vector2(-20, -26), Vector2(20, -26), Vector2(20, 26), Vector2(-20, 26)].map(func(q): return c + q.rotated(-0.08)); draw_colored_polygon(PackedVector2Array(p), Color(1.0, 0.96, 0.87, a))
	for i in 4: draw_line(c + Vector2(-13, -14 + i * 9).rotated(-0.08), c + Vector2(13 if i < 3 else -2 + 9 * sin(t * 3.0), -14 + i * 9).rotated(-0.08), Color("ff9a4a", a), 2.5, true)

func _night() -> void:
	## It gets dark away from the lamp.
	var p := Game.player; if p == null: return
	var out := 1.0 if lamp.is_empty() else smoothstep(lamp[1] * 0.75, lamp[1] * 1.15, Vector2(p.global_position.x - lamp[0].x, p.global_position.z - lamp[0].z).length()); draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.10, dim * lerpf(0.16, 0.42, out)))
