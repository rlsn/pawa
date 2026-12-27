extends SceneTree
## godot --headless --path game -s tools/test_springs.gd
func _init() -> void:
	run.call_deferred()

func run() -> void:
	var failures := 0
	for id in 11:
		var d: WorldData
		if id == 0: d = load("res://data/world.res")
		else:
			var g := WorldGen.new(id)
			if not await g.land(): continue
			d = await g.finish()
		var w = load("res://world/world.gd").new()
		w.data = d; w.H = d.heights; w.blk = d.block
		var keys := d.props.keys().map(func(k): return d.props[k].keys())
		var start := Time.get_ticks_msec()
		w.springs.build(w)
		print("map ",id,": ",w.springs.paths.size()," of ",w.springs.stops.size()," routes (",Time.get_ticks_msec()-start," ms)")
		for kind in w.springs.details:
			var count := 0
			for group in w.springs.details[kind].values():
				count += group.size()
				for xf: Transform3D in group:
					var p := Vector2(xf.origin.x,xf.origin.z)
					var pixel: Color = w.springs.field.get_pixelv(Vector2i(p-Vector2(w.springs.ORIGIN)))
					if pixel.g > 0.02 or pixel.a > 0.02 or w.blocked(p.x,p.y) or w.biome(p.x,p.y) != Geo.B.PLAINS:
						print("Misplaced ",kind," at ",p)
						failures += 1
			if id == 0:
				print("  ",kind," placements: ",count)
				if count == 0: failures += 1
		if id == 0:
			failures += _shrub_groups(w.springs.details.shrub)
		if keys != d.props.keys().map(func(k): return d.props[k].keys()):
			print("Map stamp would invalidate saved POI numbers")
			failures += 1
		if id == 0 and w.springs.stops.filter(func(e): return e.t == "camp").size() != 9:
			failures += 1
		failures += w.springs.stops.size()-w.springs.paths.size()
		for line in w.springs.paths:
			if line[-1].distance_to(Geo.TOWNS[0].p) > 2.0: failures += 1
			for i in range(1,line.size()):
				var p: Vector2 = line[i-1].lerp(line[i],0.5)
				var dirt: bool = w.springs.field.get_pixelv(Vector2i(p - Vector2(w.springs.ORIGIN))).g > 0.38
				if w.ground(p.x,p.y) < 0.1 or w.blocked(p.x,p.y) or (not dirt and Extras.road(d,p) > 5.0):
					print("bad segment ",line[0], " at ",p)
					failures += 1
		w.surface.free()
		w.free()
	print(failures, " failures")
	quit(failures)

# Count neighbours even across the boundary between two rendering batches.
func _shrub_groups(batches: Dictionary) -> int:
	var plants: Array[Transform3D] = []
	for batch in batches.values(): plants.append_array(batch)
	var grouped := 0
	var stepped := 0
	for a in plants:
		var nearby := false
		for b in plants:
			if a == b or a.origin.distance_squared_to(b.origin) > 3.6*3.6: continue
			nearby = true
			if absf(a.basis.y.length()-b.basis.y.length()) > 0.16:
				stepped += 1
				break
		if nearby: grouped += 1
	print("  shrubs with neighbours: ",grouped," / ",plants.size(),", with different heights: ",stepped)
	return int(grouped*2 <= plants.size() or stepped == 0)
