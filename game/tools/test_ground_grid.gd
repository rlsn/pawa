extends SceneTree
## godot --headless --path game -s tools/test_ground_grid.gd
var failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print("  ", "ok   " if ok else "FAIL ", label)
	if not ok: failures += 1

func _run() -> void:
	# Load after the game autoloads are available, as in test_springs.
	var grid = load("res://world/ground_grid.gd")
	_check(Geo.STEP == 4.0 and grid.STEP == 1.0 and grid.N == 2561, "4 m source to 1 m runtime grid")
	_interpolation(grid)
	var w = load("res://world/world.gd").new()
	var d: WorldData = load("res://data/world.res")
	var original := d.heights.duplicate()
	var blocks := d.block.duplicate()
	w.data = d
	w.H = d.heights
	w.blk = d.block
	w.springs.build(w)
	var start := Time.get_ticks_msec()
	w.refine_ground()
	print("  regional refinement in ", Time.get_ticks_msec() - start, " ms")
	_check(d.heights == original and d.block == blocks, "saved heights and building map unchanged")
	_landmarks(w)
	# Use the real mesh and body, isolated from roofs, props and cave floors.
	w.add_child(w.surface)
	w._textures()
	w._terrain()
	root.add_child(w)
	w.set_process(false)
	await physics_frame
	await physics_frame
	_geometry(w, grid)
	_plant_detail(w)
	_rays(w)
	w.free()
	_realms()
	print("Ground grid: ", failures, " failures")
	quit(mini(failures, 1))

func _interpolation(grid) -> void:
	# A tilted plane crosses a tile seam. Both axes and every quarter step
	# should reproduce the same slope, including off-vertex samples.
	var src := PackedFloat32Array()
	src.resize(Geo.N * Geo.N)
	src.fill(-8.0)
	for j in range(28, 37):
		for i in range(28, 37):
			src[j * Geo.N + i] = (i - 32) * 2.0 + (j - 32)
	# A steep bank between flat shelves should ease into both ends.
	for i in range(4, 8): src[i] = 8.0
	src[-1] = 8.0
	var h: PackedFloat32Array = grid.refine(src)
	_check(h.size() == grid.N * grid.N and h[0] == -8.0 and h[-1] == 8.0, "opposite corners preserved")
	_check(h[11] == -8.0 and h[12] == -8.0 and -8.0 < h[13] and h[13] < -4.0
			and h[14] == 0.0 and 4.0 < h[15] and h[15] < 8.0 and h[16] == 8.0 and h[17] == 8.0,
			"bank tangent softens on both shelves without overshoot")
	var seam := Geo.CELL - Geo.HALF
	var error := 0.0
	for z in range(-4, 5):
		for x in range(-4, 5):
			var expected := (x + 0.25) * 0.5 + (z + 0.5) * 0.25
			var actual: float = grid.sample(h, seam + x + 0.25, seam + z + 0.5)
			error = maxf(error, absf(expected - actual))
	_check(error < 0.0001, "continuous slope across a tile corner")
	var last: float = grid.sample(h, Geo.HALF - 0.25, Geo.HALF - 0.25)
	_check(last > 0.0 and last < 8.0 and grid.sample(h, -Geo.HALF - 0.1, 0) == -26.0
			and grid.sample(h, 0, Geo.HALF + 0.1) == -26.0, "last cell and off-map floor")

func _landmarks(w) -> void:
	var error := 0.0
	for pad in Geo.TOWNS + Geo.ARENAS:
		for r in [0, 20, 40]:
			for i in 16:
				var p: Vector2 = pad.p + Vector2.from_angle(TAU * i / 16) * r
				error = maxf(error, absf(w.ground(p.x, p.y) - pad.h))
	_check(error < 0.01, "town and arena ground within 1 cm of designed height")
	var count := 0
	var max_offset := 0.0
	for poi in w.data.poi:
		if poi.t not in ["shop", "station", "beacon", "dummy", "camp"]: continue
		count += 1
		max_offset = maxf(max_offset, absf(poi.p.y - w.ground(poi.p.x, poi.p.z)))
	_check(count > 0 and max_offset < 0.25, "%d landmarks seated (max offset %.3f m)" % [count, max_offset])
	var pool: Vector2 = w.highway.wash
	_check(pool.is_finite() and w.ground(pool.x, pool.y) < w.highway.water_y,
			"Route 99 pool carved under its water plane")

func _geometry(w, grid) -> void:
	_check(w.high.get_width() == grid.N and w.high.get_height() == grid.N, "height texture covers the grid")
	var mesh: ArrayMesh = w.terrain_fine
	var side: int = grid.CHUNK
	var size := mesh.get_aabb().size
	_check(size.x == Geo.CELL and size.z == Geo.CELL and mesh.surface_get_array_len(0) == (side + 1) ** 2
			and mesh.surface_get_array_index_len(0) == side * side * 6, "full-resolution terrain tile")
	var start: Vector2 = Geo.TOWNS[0].p
	w.update_detail(Vector3(start.x, 0, start.y))
	var near := false
	for tile in w.terrain_tiles:
		var corner := Vector2(tile.position.x, tile.position.z)
		if Rect2(corner, Vector2.ONE * Geo.CELL).has_point(start): near = tile.mesh == mesh
	_check(near, "fine mesh active at spawn")
	var far: ArrayMesh = w.terrain_far
	_check(far.get_aabb().size == size and far.surface_get_array_index_len(0)*4 == mesh.surface_get_array_index_len(0),
			"2 m distant tiles share the near tile perimeter")

func _plant_detail(w) -> void:
	# Two separate stands in the same group. Only the second can be near
	# the camera at the right edge. Jump away and come back through the
	# hysteresis band, where the previous mesh still matters.
	var full := BoxMesh.new()
	var proxy := QuadMesh.new()
	full.set_meta("proxy", proxy)
	full.set_meta("blend_end", 40.0)
	var plants := []
	for x in [2, 124]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.mesh = full
		w.surface.add_child(node)
		w.bind_distance(node, AABB(Vector3(x, 5, 2), Vector3.ZERO), 100.0, 1.0)
		plants.append(node.multimesh)
	var ok := true
	for step in [[164, full], [172, full], [800, proxy], [900, proxy], [172, proxy], [164, full]]:
		w.update_detail(Vector3(step[0], 5, 2))
		ok = ok and plants[0].mesh == proxy and plants[1].mesh == step[1]
	_check(ok, "plant groups keep individual detail thresholds across teleports")

func _rays(w) -> void:
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	var misses := 0
	var count := 0
	var worst := 0.0
	var biomes := {}
	# Probe both triangles of non-flat cells, including coast and map edges.
	for j in range(-int(Geo.HALF), int(Geo.HALF), 37):
		for i in range(-int(Geo.HALF), int(Geo.HALF), 33):
			if Geo.pit(i, j) < Geo.PIT + 5: continue
			for offset: Vector2 in [Vector2(0.25, 0.375), Vector2(0.75, 0.625)]:
				var p := Vector2(i, j) + offset
				var y: float = w.ground(p.x, p.y)
				ray.from = Vector3(p.x, y + 6.0, p.y)
				ray.to = Vector3(p.x, y - 6.0, p.y)
				var hit := space.intersect_ray(ray)
				if hit.is_empty() or not hit.collider.has_meta("ground"):
					misses += 1
					continue
				count += 1
				worst = maxf(worst, absf(hit.position.y - y))
				if y > 0.0: biomes[w.biome(p.x, p.y)] = true
	_check(misses == 0 and biomes.size() == Geo.MAIN and worst < 0.01,
			"%d ground hits, %d misses, %d regions, max error %.5f m" % [count, misses, biomes.size(), worst])
	var gate: Vector3 = Geo.REALMS[2].gate
	ray.from = gate + Vector3.UP * 60.0
	ray.to = gate - Vector3.UP * 100.0
	_check(space.intersect_ray(ray).is_empty(), "pit remains open in the collider")

func _realms() -> void:
	var realms = load("res://world/realms.gd").new()
	realms.setup(WorldData.new())
	var n: int = realms.SIDE
	_check(n == 257 and realms.STEP == 2.0, "hidden region grids doubled")
	for r in range(1,4):
		var floor_h: PackedFloat32Array = realms.floors[r-1]
		var lid: PackedFloat32Array = realms.lids[r-1]
		var valid := floor_h.size() == n*n and lid.size() == n*n
		for i in floor_h.size():
			var gap := lid[i] - floor_h[i]
			if (r == 1 and gap > 0.0) or (r != 1 and gap < 0.0): valid = false
		for z in Geo.RN:
			for x in Geo.RN:
				var k := 2*z*n + 2*x
				var src := z*Geo.RN+x
				if floor_h[k] != realms.data.floors[r-1][src]: valid = false
				if not is_equal_approx(lid[k],realms.data.tops[r-1][src]): valid = false
		_check(valid, "realm %d retains baked vertices and shell orientation" % r)
	realms.free()
