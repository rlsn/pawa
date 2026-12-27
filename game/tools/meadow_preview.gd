## Run with --fixed-fps 45 -- --play=meadow_preview. Saves full game views in ../shots.
extends Node

func _ready() -> void:
	# enter_play calls close_all, which normally captures the OS pointer immediately.
	Game.ui.allow_pointer_capture = false
	seed(3)
	Enemies.I.rng.seed = 3
	Game.me_file = "user://test_meadow.json"
	Game.worlds.open("user://test_meadow/")
	Game.reset_profile()
	Game.new_game(0, Worlds.new_id())
	Game.look = Look.fix([])
	get_parent().ui.set_lang("zh")
	await get_parent().start("solo", "")
	var p: Player = Game.player
	p.bot = {"x": false}
	p.god = true
	if DisplayServer.get_name() == "headless":
		for i in 60: await get_tree().process_frame
		var safe: bool = not Game.ui.want_lock and Game.ui.tries == 0 and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		print("Preview without pointer capture: ",safe)
		var readable := _check_contrast(World.I)
		print("Monster colours and grass mask: ",readable)
		get_tree().quit(0 if safe and readable else 1)
		return
	Weather.I.set_all("clear")
	var w := World.I
	w.set_quality(2, true, 2)
	Game.stats.time = 700.0
	Game.ui.hud.step = Hud.STEPS.size()
	for i in 275: await get_tree().process_frame
	if "--film" in OS.get_cmdline_user_args():
		await _film(w,p)
		get_tree().quit()
		return
	var out := ProjectSettings.globalize_path("res://../shots")
	DirAccess.make_dir_recursive_absolute(out)
	for shot in [
		["town",0,470,0.0,-0.13,0.42],
		["hill",46,405,-0.57,-0.17,0.43],
		["lake",54,389,-0.70,-0.11,0.43],
		["night",54,389,-0.70,-0.11,0.9],
		["south",-23,562,2.86,-0.12,0.39],
		["path",39,402,-0.91,-0.16,0.44],
		["approach",30,411,-0.87,-0.13,0.44],
		["east",82,489,-1.57,-0.11,0.44],
		["west",-89,434,0.98,-0.18,0.42],
		["slope",-48,554,-2.74,-0.16,0.59],
		["wood",39,391,-1.1,-0.08,0.4],
		["bank",59,383,-0.85,-0.09,0.43],
		["ridge",-85,454,0.60,-0.12,0.41],
		["camp",77,397,0.35,-0.16,0.4],
		["moon",77,397,0.35,-0.16,0.92],
	]:
		var x: float = shot[1]; var z: float = shot[2]
		p.global_position = Vector3(x,w.ground(x,z)+0.15,z)
		p.velocity = Vector3.ZERO; p.yaw = shot[3]; p.pitch = shot[4]; p.face = p.yaw
		w.tod = shot[5]; w.cam_pos = p.position; w.settle()
		for i in 41: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		pic.save_jpg(out.path_join("spring-%s.jpg" % shot[0]),0.96)
		print(shot[0], " ",p.position," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

func _check_contrast(w: World) -> bool:
	var pos := Vector3(64,w.ground(64,388),388)
	w.set_quality(2,true,2)
	w.cam_pos = pos
	var e := Enemies.I.spawn("rat",pos,0)
	e.visuals(0.016)
	if not e.spring_contrast or not e.rig.mat.get_shader_parameter("spring_contrast"): return false
	w.springs.part_grass(1.0)
	var middle := Springs.TRACK_SIZE / 2
	if w.springs.tracks.get_pixel(middle,middle).r < 0.9: return false
	e.position = Vector3(Geo.CITY.x,3,Geo.CITY.y)
	w.cam_pos = e.position
	e.visuals(0.016)
	if e.spring_contrast or e.rig.mat.get_shader_parameter("spring_contrast"): return false
	w.cam_pos = pos
	var mimic := Enemies.I.spawn("mimic",pos,0)
	mimic.visuals(0.016)
	w.springs.part_grass(1.0)
	if mimic.spring_contrast or w.springs.tracks.get_pixel(middle,middle).r > 0.0: return false
	Combat.I._tele_visual(pos,2.0,1.0,Color.RED)
	Combat.I.line(pos,Vector3.RIGHT,8.0,1.0,1.0,0.0,0,{})
	w.springs.part_grass(1.0)
	var mask := w.springs.tracks
	if mask.get_pixel(middle,middle).r < 0.9 or mask.get_pixel(middle+6,middle).r < 0.9: return false
	if mask.get_pixel(middle,middle+5).r > 0.0: return false
	for quality in [0,1,2]:
		w.set_quality(quality,true,quality)
		if quality == 0:
			if w.grass != null: return false
		elif w.short_grass.multimesh.instance_count != (4096 if quality == 2 else 2304): return false
	mimic.woken = true
	mimic.visuals(0.016)
	return mimic.spring_contrast

# Four real-time clips for comparing silhouettes, grass motion and combat.
func _film(w: World,p: Player) -> void:
	var out := ProjectSettings.globalize_path("res://../shots/frames")
	DirAccess.make_dir_recursive_absolute(out)
	var frame := 0
	for scene in [
		[0,470,0.27,-0.11,0.42,0.0,0.0,135],
		[29,415,-0.79,-0.14,0.43,-0.86,3.25,191],
		[76,399,0.56,-0.13,0.42,0.29,1.15,151],
		[80,405,0.24,-0.10,0.91,0.52,0.8,145]
	]:
		var x: float = scene[0]; var z: float = scene[1]
		p.position = Vector3(x,w.ground(x,z)+0.2,z)
		p.velocity = Vector3.ZERO; p.yaw = scene[2]; p.pitch = scene[3]; p.face = p.yaw
		w.tod = scene[4]; w.cam_pos = p.position; w.settle()
		p.bot = {"x":false}
		for i in 18: await get_tree().process_frame
		for i in scene[7]:
			var t: float = float(i)/scene[7]
			p.bot[KEY_W] = i > 9 and i < 9 + scene[6]*45.0
			p.yaw = lerpf(scene[2],scene[5],smoothstep(0.0,1.0,t))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(out.path_join("%04d.jpg" % frame),0.94)
			frame += 1
		print("clip end ",frame," at ",p.position)
