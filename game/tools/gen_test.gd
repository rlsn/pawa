extends SceneTree
## Compares two builds:  -s tools/gen_test.gd -- 0|seed
func _init() -> void:
	var sd := int(OS.get_cmdline_user_args()[0]); var t0 := Time.get_ticks_usec(); var g := WorldGen.new(sd)
	var fine := await g.land(); var t1 := Time.get_ticks_usec(); print("seed ", sd, "  ", Geo.ARENAS.map(func(a): return Geo.B.keys()[a.b]), "  walkable ", fine, " ", g.share.values().map(func(v): return snappedf(v, 0.01)))
	var d := await g.finish(); var t2 := Time.get_ticks_usec(); print("land %d ms, rest %d ms, mark %d, poi %d, camps %d, gate %s" % [(t1 - t0) / 1000, (t2 - t1) / 1000, g.mark(), d.poi.size(), d.poi.filter(func(p): return p.t == "camp").size(), Geo.REALMS[2].gate])
	if sd == 0:
		var o: WorldData = load("res://data/world.res"); var worst := 0.0; var bad := 0; for i in o.heights.size(): var e := absf(o.heights[i] - d.heights[i]); worst = maxf(worst, e); bad += int(e > 0.001)
		var bb := 0; for i in o.biome.size(): bb += int(o.biome[i] != d.biome[i] and o.heights[i] > -25.9)
		print("heights differ in ", bad, " places, at most ", worst, "; regions in ", bb, "; block same ", o.block == d.block, "; boxes same ", o.boxes == d.boxes, "; props ", o.props.keys().all(func(c): return d.props.has(c) and o.props[c].hash() == d.props[c].hash()), "; kit ", o.kit.keys().all(func(c): return d.kit.has(c) and o.kit[c].hash() == d.kit[c].hash()))
		d.map.save_png("res://../shots/gen_map.png"); o.map.save_png("res://../shots/old_map.png")
	quit()
