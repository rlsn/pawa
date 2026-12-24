extends SceneTree
## Writes the classic world to a file, so nobody has to wait for it:  godot --headless --path game -s tools/bake_world.gd
## The work is done by world/world_gen.gd, which makes the random maps while the game runs. New dice for the lootboxes
## (WorldGen.dice) or any other change here moves places, and saves know places by number: they lose their open chests.
const M := 1280

func _init() -> void:
	var t0 := Time.get_ticks_msec(); var g := WorldGen.new(0); await g.land(); var data := await g.finish()
	var err := ResourceSaver.save(data, "res://data/world.res", ResourceSaver.FLAG_COMPRESS)
	print("saved ", err, "  colliders ", g.boxes.size() / 7, "  poi ", g.poi.size(), "  ms ", Time.get_ticks_msec() - t0)
	_picture(g); quit()

func _picture(g: WorldGen) -> void:
	## The map as people see it (shaders/mapview.gdshader does the same for random maps), and one with everything marked for us.
	var pv := g.data.map.duplicate() as Image
	for j in M:
		for i in M:
			var c := pv.get_pixel(i, j)
			var x := i * 2.0 - Geo.HALF; var z := j * 2.0 - Geo.HALF
			var h := g.hat(x, z)
			var sh := clampf(1.0 + (g.hat(x - 4, z - 4) - h) * -0.06, 0.5, 1.4)
			if h < 0: c = Color("2f78b8").lerp(Color("1c4f8a"), clampf(-h / 20, 0, 1)); sh = 1.0
			if c.a * 24 < 5.0 and h > 0: c = Color("4a4d57")
			if g.blk[j * M + i]: c = Color("22242c")
			pv.set_pixel(i, j, Color(c.r * sh, c.g * sh, c.b * sh))
	pv.save_webp("res://data/map_ui.webp", true, 0.86)
	for p in g.poi:
		var col: Color = {"chest": Color.GOLD, "station": Color.CYAN, "beacon": Color.RED, "camp": Color.ORANGE, "shop": Color.MAGENTA, "pad": Color.WHITE}.get(p.t, Color.BLACK)
		pv.fill_rect(Rect2i(int((p.p.x + Geo.HALF) / 2) - 2, int((p.p.z + Geo.HALF) / 2) - 2, 5, 5), col)
	pv.save_png(ProjectSettings.globalize_path("res://").path_join("../shots/map.png"))
