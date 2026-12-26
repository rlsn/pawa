extends Node3D
var views := []      # one per region, over its town
func _ready() -> void:
	var W := World.I
	var cam := Camera3D.new(); cam.far = 1600; cam.fov = 70; add_child(cam); cam.make_current()
	W.set_quality(2, true, 2)
	for i in Geo.B.size(): var p: Vector2 = Geo.CITY if i == Geo.B.CITY else Geo.town(i).p; var h := W.height(p.x, p.y); views.append([Geo.B.keys()[i].to_lower(), Vector3(p.x + 60, h + 38, p.y + 110), Vector3(p.x, h + 6, p.y), 0.42])
	# height() must agree with physics
	await get_tree().physics_frame
	await get_tree().physics_frame
	var worst := 0.0
	for i in 400:
		var x := randf_range(-1000, 1000); var z := randf_range(-1000, 1000)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 400, z), Vector3(x, -60, z), 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r and r.collider.has_meta("ground"): worst = maxf(worst, absf(r.position.y - W.height(x, z)))
	print("height vs physics worst error: ", worst)
	for v in views:
		W.tod = v[3]; W.cam_pos = v[1]
		cam.look_at_from_position(v[1], v[2]); W.fog_tint = W.FOG_BIOME[W.biome(v[1].x, v[1].z, v[1].y)]
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../shots/%s.jpg" % v[0]), 0.85)
		print(v[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
