extends Node3D
## Pictures of the people of the story, without the game around them. A few seconds.
##   WHO=margot,lucia:3 SHOTS=<dir> ./gd.sh tools/wardrobe.tscn        a sheet of each: all round, running, casting, what they fight with, and their face
##   WHO=... LINE=1: all of them next to each other, and as shadows
const SKY := Color("8fb8e8")
var out := ""

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(320, 180)); Story.wake(); print("READY after %.1f s" % (Time.get_ticks_msec() / 1000.0)); var box := OS.get_environment("ASKS")
	if box == "": await _do(OS.get_environment("WHO"), OS.get_environment("SHOTS"), OS.get_environment("LINE") != ""); get_tree().quit(); return
	# stays open and waits for notes in that folder: who, where to, 1 for a line. Whoever asks gets what their file says right now
	Guise.fresh = true; var idle := 0.0
	while idle < 1500.0:
		await get_tree().create_timer(0.1).timeout; idle += 0.1
		for f in DirAccess.get_files_at(box): if f.ends_with(".ask"):
			idle = 0.0; var q := FileAccess.get_file_as_string(box.path_join(f)).strip_edges().split("|"); DirAccess.remove_absolute(box.path_join(f)); print("ASK " + f); await _do(q[0], q[1], q[2] == "1"); print("DONE " + f)
	get_tree().quit()
func _do(who: String, to: String, line: bool) -> void:
	out = to; DirAccess.make_dir_recursive_absolute(out); var l := Array(who.split(",", false))
	if line: await _line(l)
	else: for w in l: await _sheet(w)

func _body(w: String) -> Rig: return Guise.make(w)
func _stage(s: Vector2i, back: Color) -> SubViewport:
	var v := MuseumUi.room(self, s); v.transparent_bg = false; var e: Environment = v.get_child(0).environment; e.background_color = back; e.ambient_light_energy = 0.9; return v
func _still(v: SubViewport) -> Image: v.render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var i := v.get_texture().get_image(); i.convert(Image.FORMAT_RGB8); v.queue_free(); return i
func _pose(r: Rig, speed: float, cast := false, up := false) -> void:
	for i in 80:
		if cast: r.arm.r = 1.0
		r.animate(1.0 / 60.0, speed, not up, 4.0 if up else 0.0)
	for s in ["eyel", "eyer"]: if r.parts.has(s): r.parts[s].scale.y = r.lids.open

func _armed(w: String) -> Rig:
	## With what they fight with in their hands, as their boss makes them.
	var id := w.get_slice(":", 0)
	for t in Story.CAST:
		var b = Boss.make(t); if not b is Persona or not b.human() or t == "sisters" or (t == "goldie_early") != (w == "goldie:early") or Story.WHO.get(b.who, {}).get("guise", "").get_slice(":", 0) != id: b.free(); continue
		var was: Dictionary = Story.WHO[b.who]; Story.WHO[b.who] = was.merged({"guise": w}, true); if id == "lucia" and ":" in w: b.n = int(w.get_slice(":", 1)); b.relaxed = b.n == 5
		add_child(b); b.exhibit(t); Story.WHO[b.who] = was; var r: Rig = b.doll; r.get_parent().remove_child(r); r.scale = Vector3.ONE; r.visible = true; b.queue_free(); return r
	return null

func _sheet(w: String) -> void:
	var v := _stage(Vector2i(1860, 640), SKY); var hall: Node3D = v.get_node("hall"); var cam: Camera3D = v.get_node("cam"); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.95; cam.look_at_from_position(Vector3(0, 1.75, 12), Vector3(0, 1.32, 0))
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(40, 40); f.mesh = p; f.material_override = MuseumUi.mat_of(Color.WHITE); f.position.y = -0.01; f.scale = Vector3(1, 1, 1); hall.add_child(f); var tint := Mk.new(); tint.box(Vector3(0, -0.06, 0), Vector3(30, 0.1, 30), Color("79b56a")); f.mesh = tint.mesh()
	var turns := [PI, PI - 0.6, PI * 0.5, 0.45, PI - 0.75, PI - 0.5]; var tris := 0
	for i in 6:
		var r := _armed(w) if i == 5 else _body(w); if r == null: r = _body(w)
		if i == 0: for n in r.parts: if r.parts[n] is MeshInstance3D and r.parts[n].mesh and r.parts[n].mesh.get_surface_count(): tris += r.parts[n].mesh.surface_get_array_len(0) / 3
		hall.add_child(r); r.position.x = (i - 2.5) * 1.32; r.rotation.y = turns[i]; _pose(r, [0.0, 0.0, 0.0, 0.0, 12.0, 0.0][i], i == 5)
	var a := await _still(v); var all := Image.create_empty(1860, 1100, false, Image.FORMAT_RGB8); all.blit_rect(a, Rect2i(0, 0, 1860, 640), Vector2i.ZERO)
	# the face as it is next to what they say, from nearer, from behind, in the air, and as small as in a fight
	for i in 4:
		v = _stage(Vector2i(460, 460), Color("2a2440") if i == 0 else SKY); var r := _body(w); v.get_node("hall").add_child(r); _pose(r, 0.0 if i != 3 else 9.0, false, i == 3); cam = v.get_node("cam")
		match i:
			0: r.rotation.y = PI - 0.35; cam.look_at_from_position(Vector3(0, 1.74, 2.35), Vector3(0, 1.66, 0))
			1: r.rotation.y = PI + 0.25; cam.look_at_from_position(Vector3(0, 1.85, 1.75), Vector3(0, 1.74, 0))
			2: r.rotation.y = 0.5; cam.look_at_from_position(Vector3(0, 1.95, 2.9), Vector3(0, 1.5, 0))
			3: r.rotation.y = PI - 0.9; cam.look_at_from_position(Vector3(0, 1.0, 5.6), Vector3(0, 1.15, 0))
		all.blit_rect(await _still(v), Rect2i(0, 0, 460, 460), Vector2i(i * 466, 640))
	all.save_png(out.path_join(w.replace(":", "_") + ".png")); print("SHEET %s %d triangles, %.1f s since the start" % [w, tris, Time.get_ticks_msec() / 1000.0])

func _line(l: Array) -> void:
	var n := l.size(); var wide := 1.15 * n; var h := 2.7; var s := Vector2i(mini(190 * n, 2400), 0); s.y = int(s.x * h / wide); var all := Image.create_empty(s.x, s.y * 2, false, Image.FORMAT_RGB8)
	for k in 2:
		var v := _stage(s, SKY if k == 0 else Color("e8e4f0")); var cam: Camera3D = v.get_node("cam"); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = h; cam.look_at_from_position(Vector3(0, 1.5, 12), Vector3(0, 1.2, 0))
		for i in n:
			var r := _body(l[i]); v.get_node("hall").add_child(r); r.position.x = (i - (n - 1) * 0.5) * 1.15; r.rotation.y = PI - 0.4; _pose(r, 0.0)
			if k: var ink := StandardMaterial3D.new(); ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ink.albedo_color = Color("1a1626"); for q in r.parts: if r.parts[q] is MeshInstance3D: r.parts[q].material_override = ink
		all.blit_rect(await _still(v), Rect2i(Vector2i.ZERO, s), Vector2i(0, k * s.y))
	all.save_png(out.path_join("line.png")); print("LINE")
