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
		var intact := _check_variants(World.I)
		print("Tree and rock batches match saved prop indices: ",intact)
		var aligned := _check_ground(World.I)
		print("Terrain and raycast heights match: ",aligned)
		var grazing := _check_grazing(World.I)
		print("Meadow herd, terrain contact and visibility: ",grazing)
		var caps := _check_mesas(World.I)
		print("Badlands landmark and walkable caps: ",caps)
		var moss : bool = await _check_moss(World.I)
		print("Badlands moss batches and paths: ",moss)
		get_tree().quit(0 if safe and readable and intact and aligned and grazing and caps and moss else 1)
		return
	if not _check_variants(World.I):
		push_error("Split tree batches lost their original transforms")
		get_tree().quit(1)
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
		["meadow",-54,563,-2.70,-0.30,0.42],
		["forestedge",-210,364,0.8,-0.23,0.44],
		["whisperwood",-468,477,-0.55,-0.16,0.455],
		["pine",-478,327,-1.19,-0.17,0.43],
		["coast",79,948,-2.47,-0.13,0.42],
		["runners",-390.9,809.65,1.710,-0.748,0.43],
		["badlands",-894,186,0.81,-0.164,0.418],
		["sundial",-853,301,0.73,0.093,0.421],
		["palm",227,785,-2.09,-0.15,0.405],
		["zenpond",-783,-489,2.89,-0.17,0.429],
		["zengrove",-185,-873,-0.33,-0.12,0.408],
		["zengate",-586,-525,-2.39,0.04,0.43],
		["zentower",-339,-758,-0.88,-0.12,0.417],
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

# The same cell may now contain four silhouettes indexed by one prop ID.
# Exercise the network destruction and restore path on a non-first batch.
func _check_variants(w: World) -> bool:
	var split := 0
	var key := ""
	var source: Transform3D
	var target: World.PropVariants
	var index := 0
	for cell in w.prop_mm:
		for kind in w.prop_mm[cell]:
			var group = w.prop_mm[cell][kind]
			if not group is World.PropVariants: continue
			split += 1
			var seen := {}
			var src: PackedFloat32Array = w.data.props[cell][kind]
			if group.slots.size() != src.size()/6: return false
			for i in group.slots.size():
				var slot: Vector2i = group.slots[i]
				if w._thinned(cell,kind,i):
					if slot!=Vector2i(-1,-1): return false
					continue
				if slot.x < 0 or slot.y < 0 or slot.x >= group.meshes.size() or seen.has(slot) or slot.y >= group.meshes[slot.x].instance_count: return false
				seen[slot] = true
				if DisplayServer.get_name() != "headless" and not group.get_instance_transform(i).is_equal_approx(w._prop_xf(src,i)): return false
				if key == "" and kind == "pine" and slot.x > 0:
					target = group
					index = i
					key = w._pk(cell,kind,i)
					source = w._prop_xf(src,i)
	if split < 2 or key == "": return false
	w.apply_prop_sync([key])
	if not w.dead_props.has(key): return false
	# Dummy rendering stores no transforms. A rendered preview additionally
	# checks every initial transform, the hidden slot and its restoration.
	var rendered := DisplayServer.get_name() != "headless"
	if rendered and target.get_instance_transform(index).origin.y != -80.0: return false
	w.reset_props()
	if w.dead_props.has(key): return false
	return not rendered or target.get_instance_transform(index).is_equal_approx(source)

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
	# A shrub halfway to the enemy bends without making a bald line in the grass.
	w.cam_pos = pos + Vector3(0,1.2,10)
	w.springs.part_grass(1.0)
	var cover := w.springs.tracks.get_pixel(middle,middle-6)
	if cover.g < 0.9 or cover.r > 0.0: return false
	e.position = Vector3(Geo.CITY.x,3,Geo.CITY.y)
	w.cam_pos = e.position
	e.visuals(0.016)
	if e.spring_contrast or e.rig.mat.get_shader_parameter("spring_contrast"): return false
	for b in [Geo.B.ISLAND,Geo.B.FOREST,Geo.B.ZEN]:
		var town: Vector2 = Geo.town(b).p
		w.cam_pos = Vector3(town.x,w.ground(town.x,town.y),town.y)
		e.position = w.cam_pos
		e.visuals(0.016)
		if not e.spring_contrast: return false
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
			if w.grass != null or w.zen_far != null: return false
			w.springs.tracks.fill(Color.BLACK)
			w.springs.part_grass(1.0)
			if w.springs.tracks.get_pixel(middle,middle).r<0.9: return false
		else:
			if w.short_grass.multimesh.instance_count != (4096 if quality == 2 else 2304): return false
			if w.mid_grass.multimesh.instance_count != (5400 if quality == 2 else 2700): return false
			# Keep the distant meadow within one unshadowed quad per grid cell.
			if not w.zen_far or w.zen_far.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: return false
			var distant := w.zen_far.multimesh
			var side := int(w.zen_far.material_override.get_shader_parameter("grid"))
			if side != (96 if quality == 2 else 72) or not distant.mesh is QuadMesh: return false
			if distant.visible_instance_count != side*side or distant.instance_count < side*side: return false
			# Crossing into and out of the meadow keeps the root batches and
			# exchanges only the curved leaf meshes, at either detail setting.
			var tiers := [w.short_grass,w.close_grass,w.mid_grass]
			var roots := w.short_grass.multimesh
			for enabled in [true,false]:
				w._grass_shape(enabled)
				if w.short_grass.multimesh != roots: return false
				for i in tiers.size():
					var mesh: Mesh = tiers[i].multimesh.mesh
					if mesh != (w.zen_meshes[i] if enabled else w.field_meshes[i]): return false
					if enabled and mesh.get_faces().size() <= w.field_meshes[i].get_faces().size(): return false
			for layer in [w.grass,w.close_grass,w.mid_grass,w.short_grass]:
				if layer.material_override.get_shader_parameter("regions") != w.springs.blend.texture: return false
				if not layer.material_override.get_shader_parameter("zen_field") is ImageTexture: return false
				if layer.material_override.get_shader_parameter("zen_pads") != w.springs.zen.pads: return false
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

# Sample both triangles at non-grid positions, including the steep crossing.
# Ignore any ray intercepted by a prop rather than the terrain body.
func _check_grazing(w: World) -> bool:
	if w.pasture.herd.is_empty(): return false
	var saved := w.gt
	var old := w.cam_pos
	for g in w.pasture.herd:
		w.cam_pos = Vector3(g.centre.x,w.ground(g.centre.x,g.centre.y)+2.0,g.centre.y)
		for j in 30:
			w.gt = saved+j
			w.pasture.update(w,w.cam_pos,1.0)
			if not g.animal or not g.animal.visible: return false
			var p := g.animal.position
			if absf(p.y-w.ground(p.x,p.z))>0.001 or p.y<0.05: return false
			if not g.animal.transform.is_finite(): return false
			for bone in g.animal.rig.get_bone_count():
				if not g.animal.rig.get_bone_pose(bone).is_finite(): return false
	w.cam_pos = Vector3(0,12,470)
	w.pasture.update(w,w.cam_pos,0.1)
	for g in w.pasture.herd:
		if g.animal.visible: return false
	w.gt = saved
	w.cam_pos = old
	return true

func _check_ground(w: World) -> bool:
	if w.H.size()!=GroundGrid.N*GroundGrid.N or w.high.get_width()!=GroundGrid.N: return false
	var space := w.get_world_3d().direct_space_state
	var samples := 0
	var error := 0.0
	for anchor: Vector2 in [Vector2(-886,132),Vector2(-900,91),Vector2(88,1018),Vector2(-120,825),Vector2(-15,385),Vector2(-462,438),Vector2(-783,-489),Vector2(-185,-873),Vector2(-796,-458),Vector2(-864,-463)]:
		for j in 11:
			for i in 11:
				var q := anchor+Vector2(i*1.37-5.7,j*1.87-6.2)
				var p := Vector3(q.x,w.ground(q.x,q.y),q.y)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*6,p-Vector3.UP*6,1))
				if hit.is_empty() or not hit.collider.has_meta("ground"): continue
				samples += 1
				error = maxf(error,absf(hit.position.y-p.y))
	print("  ground rays ",samples," maximum error ",error)
	return samples>=300 and error<0.01

func _check_mesas(w: World) -> bool:
	if not w.sun_gate.found or w.mesas.pillars.is_empty(): return false
	var space := w.get_world_3d().direct_space_state
	var checked := 0
	for v in w.mesas.pillars:
		var p := Vector3(v.x,w.ground(v.x,v.y),v.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*165.0,p,1))
		if hit.is_empty() or not hit.collider.has_meta("mesa"): continue
		if hit.position.y > p.y+1.5: checked += 1
	print("  pillar centres above ground ",checked," / ",w.mesas.pillars.size())
	return checked>=w.mesas.pillars.size()*0.94

# The moss pass packs moisture into the unused red GPU channel only.
# Paths, scree and combat clearings must remain exactly as planned.
func _check_moss(w: World) -> bool:
	var area := w.springs.wastes
	if not w.springs.blend.near_field(Vector3(-894,24,186)): return false
	# The headless renderer has no GPU texture readback. Exercise the
	# packing code with a known shrub, then check all three saved masks.
	var shrub := Transform3D(Basis.IDENTITY,Vector3(-894.5,24,186.5))
	var live: Image = await World.RustArt.moss_image(area,[shrub])
	if not live or live.get_size()!=area.size_m: return false
	if live.get_pixelv(Vector2i(-895,186)-area.origin).r<0.80: return false
	var lo := 1.0
	var hi := 0.0
	for z in range(0,area.size_m.y,9):
		for x in range(0,area.size_m.x,9):
			var c := live.get_pixel(x,z)
			var f := area.field.get_pixel(x,z)
			if c.g!=f.g or c.b!=f.b or c.a!=f.a: return false
			if f.r<0.8: continue
			lo = minf(lo,c.r)
			hi = maxf(hi,c.r)
	print("  moisture range ",lo," to ",hi)
	if hi-lo<0.47: return false
	var saved := w.tufts
	for quality in [1,2,0,saved]:
		w._make_grass([0,6000,12000][quality])
		if quality==0:
			if w.grass: return false
			continue
		w._grass_shape(false,false,true)
		if not w.moss_grass or not w.short_grass.multimesh.mesh: return false
		if w.short_grass.multimesh.mesh!=w.moss_meshes[0]: return false
		w._grass_shape(false)
		if w.short_grass.multimesh.mesh!=w.field_meshes[0]: return false
	return true
