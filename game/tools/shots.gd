extends Node3D
var views := [
	["town", Vector3(30, 22, 520), Vector3(0, 12, 470), 0.40], ["city", Vector3(120, 60, 220), Vector3(0, 40, -40), 0.62],
	["plaza", Vector3(20, 15, 30), Vector3(0, 40, -120), 0.86], ["forest", Vector3(-560, 45, 380), Vector3(-740, 50, 460), 0.33],
	["snow", Vector3(60, 130, -640), Vector3(180, 95, -770), 0.5], ["desert", Vector3(560, 40, -180), Vector3(480, 14, -280), 0.72],
	["toxic", Vector3(-640, 35, -260), Vector3(-760, 25, -440), 0.45], ["island", Vector3(560, 35, 420), Vector3(430, 14, 340), 0.3]]
func _ready() -> void:
	var W := World.I
	var cam := Camera3D.new(); cam.far = 1600; cam.fov = 70; add_child(cam); cam.make_current()
	W.set_quality(2)
	# height() must agree with physics
	await get_tree().physics_frame
	await get_tree().physics_frame
	var worst := 0.0
	for i in 400:
		var x := randf_range(-800, 800); var z := randf_range(-800, 800)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 400, z), Vector3(x, -60, z), 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r and r.collider.has_meta("ground"): worst = maxf(worst, absf(r.position.y - W.height(x, z)))
	print("height vs physics worst error: ", worst)
	for v in views:
		W.tod = v[3]; W.cam_pos = v[1]
		cam.look_at_from_position(v[1], v[2]); W.fog_tint = W.FOG_BIOME[W.biome(v[1].x, v[1].z)]
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../shots/%s.jpg" % v[0]), 0.85)
		print(v[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
