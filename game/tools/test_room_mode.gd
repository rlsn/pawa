extends SceneTree
## godot --headless --path game -s tools/test_room_mode.gd
var fails := 0

func check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok: fails += 1

func _init() -> void:
	await process_frame
	var completed := _run()
	print("%d failures" % fails)
	quit(0 if completed and fails == 0 else 1)

func _run() -> bool:
	var g = root.get_node("Game")
	var net = root.get_node("Net")
	var worlds = g.worlds.get_script()
	worlds.stale = true      # all test puts and erases stay in memory
	root.add_child(load("res://world/waves.gd").new())
	g.worlds = worlds.new()
	for i in worlds.KEEP:
		g.new_game(i, "saved%03d" % i)
		g.gold = 100 + i
		g.inv = {"fire": 2}
		g.worlds.put(g.world, {"kept": true, "asc": i, "p": JSON.parse_string(g._pack())})
	var saved: Dictionary = g.worlds.all.duplicate(true)
	var before: String = g.world
	var menu = load("res://ui/menu_ui.gd").new()
	root.add_child(menu)
	var lobby = menu.lobby
	lobby.opened("host")
	lobby.swap = "saved000"
	g.swap = lobby.swap
	lobby._pick_mode(lobby.TEST_FILTER, false)
	var opts: Dictionary = lobby.opts("host").new
	check("selecting test mode cancels pending replacement", lobby.swap == "" and g.swap == "" and opts.test and opts.asc == 0)
	lobby._pick_mode(10, false)
	opts = lobby.opts("host").new
	check("returning to endless removes the test flag", not opts.get("test", false) and opts.asc == 10)
	lobby._pick_mode(lobby.TEST_FILTER, false)
	lobby.opened("new")
	check("a solo adventure never inherits test mode", not lobby.test_mode and lobby.level == 0)
	menu.free()
	g.fresh = {"fire": true}
	var story = load("res://core/story.gd")
	story.n["torn"] = 1
	var original_story: Dictionary = story.pack().duplicate(true)
	g.swap = "saved000"
	net.test_mode = true
	net.online = true
	net.world = "x0000002a00112233"
	var resumed: bool = g.enter_room_world(net.world)
	check("a test room starts fresh with every save occupied", g.worlds.full() and not resumed and g.world == net.world and g.gold == 0)
	g.playing = true
	g.recompute()
	g.begin_world()
	check("open world, unlimited lives, no leaderboard", g.test_mode and not g.practice and g.asc == 0 and g.unlimited() and not g.run.ok)
	check("every module including hidden ones", g.inv.size() == Mods.order.size() and g.inv.has("impfire") and Mods.order.all(func(k): return g.inv.get(k) == 1))
	var editor = load("res://ui/build_ui.gd").new()
	var by_type := []
	for category in 6:
		editor.filter = category
		by_type.append_array(editor._bag())
	check("the six categories cover the catalog", by_type.size() == Mods.order.size() and Mods.order.all(func(k): return k in by_type))
	editor.filter = editor.HIDDEN
	check("hidden tab contains only internal modules", "impfire" in editor._bag() and editor._bag().all(func(k): return Mods.db[k].get("hidden", false)))
	editor.seek.on = true
	editor.seek.text = "impfire"
	check("search by internal ID", editor._bag() == ["impfire"])
	editor.seek.free()
	editor.free()
	check("taking the same module twice keeps it available", g.remove_mod("fire") and g.remove_mod("fire") and g.inv.get("fire") == 1 and g.bag_fits())
	var p: Power = g.powers[0]
	p.set_slots(["nuke"])
	check("both hands have free charges", not p.spends and not g.powers[1].spends and not p.cast().is_empty() and p.slots[0] == "nuke")
	net.leave()
	story.n.erase("torn")
	story.note("lost")
	story.got["test_scene"] = 1
	g.stats.time = worlds.WORTH + 1
	g.save()
	check("autosave uses the original story", g._keep.story == original_story)
	g.keep_instead("saved001")
	check("disconnect and autosave leave all worlds intact", g.test_mode and not g.unsaved() and g.swap == "" and g.worlds.all == saved)
	g.playing = false
	g.leave_test()
	check("story progress is restored after leaving", story.pack() == original_story)
	check("the previous profile returns", not g.free_build() and g.world == before and g.gold == saved[before].p.gold and g.inv == {"fire": 2} and g.fresh.has("fire"))
	check("an ordinary room reopens its save", g.enter_room_world("saved000") and g.gold == 100)
	g.recompute()
	check("normal rooms spend charges and modules", not g.unlimited() and g.powers[0].spends and g.remove_mod("fire") and g.inv == {"fire": 1})
	g.poi = load("res://world/pois.gd").new()
	g.drops = load("res://world/drops.gd").new()
	g.enter_practice()
	check("museum practice still excludes hidden modules", g.practice and g.free_build() and not g.test_mode and g.inv.has("fire") and not g.inv.has("impfire"))
	g.leave_practice()
	g.drops.free()
	g.poi.toys.free()      # off-tree, so Pois._ready never parented this child
	g.poi.free()
	check("practice also restores the inventory", not g.free_build() and g.inv == {"fire": 1} and g.worlds.all == saved)
	return true
