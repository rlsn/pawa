extends Node
## Scripted playtests against the real game loop.
##   ./gd.sh -- --play=bot --scene=combat
var shots: Array[Image] = []
var scene := "combat"
var P: Player
var t0 := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--scene="): scene = a.trim_prefix("--scene=")
	seed(3); Enemies.I.rng.seed = 3
	Game.reset_profile(); Game.settings.quality = 2
	if scene == "title": await wait(1.5); await snap(); finish(); return
	get_parent().start("solo", ""); await wait(0.4); P = Game.player; P.bot = {"x": false}; Game.stats.time = 200.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Game.ui.want_lock = false
	t0 = Time.get_ticks_msec()
	await call("s_" + scene)
	finish()

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func snap() -> void:
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(960, 540, Image.INTERPOLATE_BILINEAR); shots.append(i)

func finish() -> void:
	if shots.is_empty(): get_tree().quit(); return
	var n := shots.size(); var cols := 1 if n == 1 else 2; var sheet := Image.create(960 * cols, 540 * ceili(n / float(cols)), false, Image.FORMAT_RGB8)
	for i in n: sheet.blit_rect(shots[i], Rect2i(0, 0, 960, 540), Vector2i((i % cols) * 960, int(i / cols) * 540))
	sheet.save_jpg(ProjectSettings.globalize_path("res://").path_join("../shots/%s.jpg" % scene), 0.88)
	print("[%s] done  fps %d  draws %d  units %d  hp %d  kills %d  gold %d  inv %s" % [scene, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Enemies.I.units.size(), int(P.hp) if P else 0, Game.stats.kills, Game.gold, str(Game.inv)])
	get_tree().quit()

func face(p: Vector3) -> void:
	var d := (p - P.cam.global_position).normalized(); P.yaw = atan2(-d.x, -d.z); P.pitch = asin(clampf(d.y, -1, 1))

func go(x: float, z: float, up := 0.5) -> void:
	P.global_position = Vector3(x, World.I.height(x, z) + up, z); P.velocity = Vector3.ZERO; World.I.cam_pos = P.global_position; World.I.stream_props(P.global_position)

func equip(i: int, slots: Array, pot := {}) -> void:
	var p := Mods.starter_potential(i == 1).duplicate(); p.cap = 10; p.mana = 600; p.regen = 200; p.rar = 3; p.name = "Restless Obsession"; p.merge(pot, true)
	Game.powers[i] = Power.new(p, slots); Game.touch()

func fight(sec: float, snaps: Array, fire1 := true) -> void:
	var t := 0.0; var k := 0
	while t < sec:
		var e: Node3D = Combat.I.nearest(P.global_position, 90.0, 0, {})
		if e: face(e.center() + Vector3.UP * 0.3)
		P.bot = {"fire0": true, "fire1": fire1, KEY_W: false, KEY_A: fmod(t, 3.0) < 1.5, KEY_D: fmod(t, 3.0) >= 1.5}
		await get_tree().process_frame; t += get_process_delta_time()
		if k < snaps.size() and t >= snaps[k]: k += 1; await snap()

func s_start() -> void:
	Enemies.I.paused = true; await wait(1.0); await snap()
	P.bot = {KEY_W: true, KEY_SHIFT: true}; await wait(2.0); await snap()
	var g := P.global_position; P.bot = {"x": 1}; P.jbuf = 0.1; await wait(0.3); P.jbuf = 0.1; await wait(0.25); print("jump gained ", P.global_position.y - g.y); await snap()
	Game.ui.open_map(true); await wait(0.3); await snap()

func s_combat() -> void:
	go(120, 330); equip(0, ["home", "x2", "spark_t", "fire", "pulse"]); equip(1, ["rocket", "nade"]); P.god = true
	for q in [["thug", 0], ["wolf", 1], ["wasp", 2], ["treant", -1], ["rat", -1], ["drone", -1]]: Enemies.I.spawn(q[0], P.global_position + Vector3(randf_range(-10, 10), 1, -16 + randf_range(-4, 4)), 1.0, q[1])
	await fight(7.0, [0.8, 1.8, 3.2, 5.0])

func code_file() -> String: return ProjectSettings.globalize_path("res://").path_join("../shots/room.txt")

func s_cohost() -> void:
	## Pairs with s_cojoin through a running server.
	DirAccess.remove_absolute(code_file())
	Net.join("ws://localhost:8090/ws", "", "Hosty", 1); while not Net.online: await wait(0.1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close()
	go(120, 330); P.god = true
	while Game.puppets.is_empty(): await wait(0.1)
	await wait(1.0); equip(0, ["home", "x2", "spark_t", "fire", "pulse"])
	for i in 5: Enemies.I.spawn("riot", P.global_position + Vector3(i * 3 - 6, 0, -14), 0.0, i % 5 - 1)
	await fight(5.0, [1.5, 4.0], false); P.bot = {"x": 1}
	var id: int = Game.puppets.keys()[0]; print("host sees peer moved: ", Game.puppets[id].position.distance_to(P.global_position) < 40.0, "  peer build: ", Game.build_of(id), "  units ", Enemies.I.units.size())
	print("sent %d KB, received %d KB" % [Net.bytes_out / 1024, Net.bytes_in / 1024])
	Net.leave()          # host vanishes mid-fight

func s_cojoin() -> void:
	await wait(1.0)
	while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2)
	Net.join("ws://localhost:8090/ws", FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	P.god = true; go(124, 334); equip(0, ["m_ice", "s3", "frost", "frost", "frost"]); print("joined, host: ", Net.is_host)
	await wait(2.2); print("joiner sees units: ", Enemies.I.units.size(), "  projectiles: ", Combat.I.projs.size())
	await fight(2.5, [0.5, 2.0], false)
	while Net.online and not Net.is_host: await wait(0.1)
	var n := Enemies.I.units.size(); print("promoted to host with ", n, " monsters carried over"); await fight(3.0, [2.0], false)
	print("after migration still simulating, kills ", Game.stats.kills, "  loot seen ", Game.drops.items.size() + Game.inv.size())

func s_zoo() -> void:
	Enemies.I.paused = true; go(0, 250); P.god = true; var i := 0; World.I.tod = 0.42
	for k in EnemyDB.E:
		if k == "dummy": continue
		var e := Enemies.I.spawn(k, P.global_position + Vector3(-9 + (i % 7) * 3.1, 0.3, -4.5 - int(i / 7) * 4.6), 0.0, -1); e.def = e.def.duplicate(); e.def.ai = "none"; e.yaw = PI; i += 1
		e.position.y = World.I.height(e.position.x, e.position.z) + (1.4 if e.flying else 0.0)
	P.yaw = 0; P.pitch = -0.12; await wait(1.4); await snap(); P.global_position.x += 5; P.global_position.z -= 3; P.yaw = PI * 0.92; await wait(0.8); await snap()

func s_build() -> void:
	for k in 60: Game.add_mod(Mods.roll(Enemies.I.rng, 5.0), 1, true)
	for k in 5: Game.pots.append(Mods.roll_potential(Enemies.I.rng, k * 1.2))
	equip(0, ["home", "x2", "spark_t", "m_fire", "fire", "nail", "dmg", "pulse"]); equip(1, ["rocket", "add_d", "nade", "x3", "bees", "boom", "cryo"], {"rar": 2, "always": "m_zap"})
	Game.ui.open_build(); await wait(0.6); await snap(); Game.ui.build.mouse = Vector2(300, 285); await wait(0.1); await snap()

func s_powers() -> void:
	Enemies.I.paused = true; go(-40, 330); P.god = true; P.yaw = 0.6
	for k in 6: var e := Enemies.I.spawn("treant", P.global_position + Vector3(-14 + k * 3.0, 0, -15), 6.0, -1); e.def = e.def.duplicate(); e.def.ai = "none"
	for b in [["x3", "zap", "plasma", "laser"], ["hole"], ["nado", "sedan"], ["meteor", "orbital"], ["cat", "saw", "bowl", "hubcap"], ["nuke"], ["m_tox", "acid", "oil", "molotov"], ["x4", "fworks", "slash", "sign", "bees"]]:
		equip(0, b); await fight(1.5, [1.2], false); P.bot = {"x": 1}; await wait(0.3)

func _boss(id: String, times: Array, dur: float) -> void:
	for a in Geo.ARENAS: if a.boss == id: go(a.p.x, a.p.y + 26, 1.0)
	P.god = true; equip(0, ["spark", "spark"]); await wait(0.3)
	for n in Game.poi.nodes: if Game.poi.nodes[n].d.get("boss", "") == id: Enemies.I._director(); Game.poi._on_summon(1, [n])
	await wait(0.1); await fight(dur, times, false)
	var h0: float = Game.boss.hpf if Game.boss else -1.0
	if Game.boss: Game.boss.hp = Game.boss.maxhp * 0.5; await fight(4.0, [3.0], false)
	if Game.boss: Game.boss.take(1e7, 0, Vector3.ZERO, 1); await wait(1.2)
	print("  boss ", id, " hp after fight ", snappedf(h0, 0.01), "  defeated: ", Game.bosses_down.has(id))
	await wait(3.0); print("  perk offer visible: ", Game.ui.over.visible)
func s_oldgrowth() -> void: await _boss("oldgrowth", [3.0, 5.5, 8.0], 9.0)
func s_abszero() -> void: await _boss("abszero", [3.0, 5.5, 8.0], 9.0)
func s_gridlock() -> void: await _boss("gridlock", [4.0, 6.5, 8.5], 9.0)
func s_meltdown() -> void: await _boss("meltdown", [3.0, 5.5, 8.0], 9.0)
func s_hermit() -> void: await _boss("hermit", [3.0, 5.5, 8.0], 9.0)
func s_algorithm() -> void: World.I.tod = 0.85; await _boss("algorithm", [3.0, 5.5, 8.0], 9.0)

func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n)

func s_econ() -> void:
	Enemies.I.paused = true; Game.gold = 2000; var poi := Game.poi; P.god = true
	var find := func(t: String, far := true) -> Dictionary:
		for id in poi.nodes: if poi.nodes[id].d.t == t and not poi.nodes[id].d.get("roof", false) and not poi.nodes[id].d.get("camp", false): return poi.nodes[id].d
		return {}
	var c: Dictionary = find.call("chest"); P.global_position = c.p + Vector3(1.6, 0.4, 0); await wait(0.3)
	check("chest prompt: " + str(poi.near.get("text", "none")), poi.near.has("id")); await snap(); var before := Game.inv.duplicate(); var g := Game.gold; poi.use(); await wait(2.2)
	check("chest pays out and charges", Game.inv != before and Game.gold < g); check("chest cannot be reopened", not (poi.near.has("id") and poi.near.d.t == "chest"))
	for id in poi.stock:
		var e: Dictionary = poi.stock[id].list[0]; P.global_position = e.p + Vector3(0, 0.3, 1.2).rotated(Vector3.UP, poi.stock[id].d.yaw); P.yaw = poi.stock[id].d.yaw; P.pitch = -0.15; break
	await wait(0.6); check("shop prompt: " + str(poi.near.get("text", "none")), poi.near.has("buy")); await snap(); g = Game.gold; poi.use(); await wait(0.2); check("shop purchase", Game.gold < g)
	var ga: Dictionary = find.call("gacha"); P.global_position = ga.p + Vector3(0, 0.4, 2); await wait(0.3); check("gacha prompt", str(poi.near.get("text", "")).begins_with("Pull")); g = Game.gold; poi.use(); await wait(1.5); check("gacha", Game.gold < g)
	var st: Dictionary = find.call("station"); P.global_position = st.p + Vector3(0, 0.4, 2); await wait(0.4); check("station unlocks", Game.stations.size() >= 1); poi.use(); await wait(0.2); check("metro map opens", Game.ui.map.visible and Game.ui.map.travel); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bl: Dictionary = find.call("blood"); P.global_position = bl.p + Vector3(0, 0.4, 1.8); await wait(0.3); P.hp = P.max_hp; g = Game.gold; poi.use(); await wait(2.0); check("blood bank", Game.gold > g and P.hp < P.max_hp)
	var pad: Dictionary = poi.pads[0]; P.global_position = pad.p + Vector3(0, 0.3, 0); var y: float = pad.p.y; var top := y
	for i in 100: await get_tree().physics_frame; top = maxf(top, P.global_position.y)
	check("launch pad reaches its roof (%.1f m of %.1f)" % [top - y, pad.v * pad.v / 48.0 - 5.0], top - y > pad.v * pad.v / 48.0 - 5.0)
	var ar: Dictionary = find.call("arcade"); P.global_position = ar.p + Vector3(0, 0.4, 2); await wait(0.3); poi.use(); await wait(2.6); var n := Enemies.I.units.filter(func(e): return not e.is_dummy()).size(); check("arcade wave spawns (%d)" % n, n >= 5); await snap()
	for e in Enemies.I.units.duplicate(): e.take(1e6, 0, Vector3.ZERO, 1)
	await wait(1.8); for e in Enemies.I.units.duplicate(): e.take(1e6, 0, Vector3.ZERO, 1)
	await wait(1.2); check("arcade prize drops", Game.drops.items.size() > 3)
	Game.hearts = 1; Game.perks = ["cardio"]; Game.my_bosses = {"hermit": true}; Game.recompute(); equip(0, ["zap", "", "dmg"]); Game.save(); var inv := Game.inv.duplicate(); Game.reset_profile(); Game.load_save()
	check("save and load", Game.inv == inv and Game.hearts == 1 and Game.my_bosses.has("hermit") and Game.powers[0].slots[2] == "dmg" and Game.powers[0].slots.size() == 10); Game.reset_profile(); Game.save()
	P.god = false; P.hurt(1e6, 0, Vector3.ZERO, null); check("death", P.down); await wait(4.6); check("respawn", not P.down and P.hp > 0); await snap()

func s_life() -> void:
	## A mediocre player with the starter kit, walking out of town and taking what comes.
	Game.stats.time = 200; P.yaw = 0.3; var low := 100.0; var t := 0.0; var goal := Vector3(120, 0, 330); var taken := 0
	while t < 40.0:
		var e: Node3D = Combat.I.nearest(P.global_position, 42.0, 0, {}); if e and e.is_dummy(): e = null
		if e: face(e.center() + Vector3(randf_range(-0.6, 0.6), 0.2, 0))
		else:
			var d := goal - P.global_position; P.yaw = atan2(-d.x, -d.z); P.pitch = -0.1
			if Vector2(d.x, d.z).length() < 12: goal = Vector3(randf_range(-250, 250), 0, randf_range(230, 420))
		var near: bool = e != null and e.global_position.distance_to(P.global_position) < 9.0
		P.bot = {"fire0": e != null, "fire1": e != null, KEY_W: e == null, KEY_SHIFT: e == null, KEY_S: near, KEY_A: e != null and fmod(t, 2.4) < 1.2, KEY_D: e != null and fmod(t, 2.4) >= 1.2}
		if near and randf() < 0.02: P.jbuf = 0.1
		if P.hp < 35 and Game.drinks.cola > 0: Game.drink("cola"); taken += 1
		await get_tree().process_frame; t += get_process_delta_time(); low = minf(low, P.hp)
		if absf(t - 14.0) < 0.009 or absf(t - 30.0) < 0.009: await snap()
	print("40 s of play: kills %d, deaths %d, lowest hp %d, colas %d, gold %d, modules %d, potentials %d" % [Game.stats.kills, Game.stats.deaths, int(low), taken, Game.gold, Game.inv.values().reduce(func(a, b): return a + b, 0), Game.pots.size()])

func s_stress() -> void:
	Enemies.I.paused = true; go(-40, 330); P.god = true; var b0 := 0.0
	for i in 60: await get_tree().process_frame; b0 += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("empty world physics step %.2f ms" % (b0 / 60 * 1000))
	for k in 60: Enemies.I.spawn(["thug", "wasp", "slime", "wolf", "scorp", "drone"][k % 6], P.global_position + Vector3(randf_range(-30, 30), 1, randf_range(-45, -10)), 9.0, k % 5 - 1)
	equip(0, ["x4", "omg", "bees", "fworks", "saw", "x3", "zap", "split", "ball", "nail"], {"mana": 99999, "regen": 99999, "delay": 0.05, "rech": 0.05}); var fr := 0; var worst := 0.0; var pk := 0; var t := 0.0; var ph := 0.0; var pr := 0.0; var t1 := 0
	P.bot = {"fire0": true}
	Enemies.I.prof = 0; Combat.I.prof = 0; Combat.I.prof_n = 0
	while t < 6.0:
		var e: Node3D = Combat.I.nearest(P.global_position, 90.0, 0, {}); if e: face(e.center())
		await get_tree().process_frame; var d := get_process_delta_time(); t += d; fr += 1; if t > 1: worst = maxf(worst, d)
		pk = maxi(pk, Combat.I.projs.size()); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); pr += Performance.get_monitor(Performance.TIME_PROCESS)
		if fr == 200: await snap()
	print("per tick: monsters %.2f ms, projectiles %.2f ms" % [Enemies.I.prof / 1000.0 / Combat.I.prof_n, Combat.I.prof / 1000.0 / Combat.I.prof_n])
	print("stress: avg %.0f fps, worst frame %.0f ms, peak projectiles %d, physics step %.2f ms" % [fr / t, worst * 1000, pk, ph / fr * 1000])

func s_still() -> void:
	## Do monsters actually connect? Stand still and log what each type does.
	Enemies.I.paused = true; go(-40, 330)
	var ks := EnemyDB.E.keys(); var half := OS.get_cmdline_user_args().has("--b")
	for q in ks.size():
		var k: String = ks[q]
		if k == "dummy" or (q % 2 == 0) == half: continue
		P.hp = 1000.0; P.max_hp = 1000.0; P.down = false; go(-40, 330); var ev := []
		for i in 2: ev.append(Enemies.I.spawn(k, P.global_position + Vector3(i * 5 - 2.5, 2.0 if EnemyDB.E[k].ai == "fly" else 0.0, -8.5), 0.0, -1))
		await wait(3.4); print("  %-9s dps to a standing player %.1f  deck %s" % [k, (1000.0 - P.hp) / 3.4, str(ev[0].deck) if is_instance_valid(ev[0]) else "(spent)"])
		for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I.despawn(e)
		P.burn = 0; P.tox = 0

func s_victory() -> void:
	## Five bosses down, then the finale: gate opens, perk and victory screens both appear.
	World.I.tod = 0.85; go(0, -10, 1.0); P.god = true; var id := -1
	for n in Game.poi.nodes: if Game.poi.nodes[n].d.get("boss", "") == "algorithm": id = n
	Game.bosses_down = {"oldgrowth": true, "abszero": true, "gridlock": true, "meltdown": true}; P.global_position = Game.poi.nodes[id].d.p + Vector3(0, 0.5, 3); await wait(0.3); Game.poi.use(); await wait(0.3); check("finale locked at 4/5", Game.boss == null)
	Game.bosses_down["hermit"] = true; await wait(0.2); Game.poi.use(); await wait(0.5); check("finale opens at 5/5", Game.boss != null)
	P.bot = {"x": 1}; go(0, 0, 1.0); await fight(6.0, [5.0], false); Game.boss.take(1e8, 0, Vector3.ZERO, 1); await wait(4.2); check("perk screen", Game.ui.over.visible); check("solo world pauses in menus", get_tree().paused); await snap()
	Game.add_perk("vamp"); Game.ui._done(); await wait(4.0); check("victory screen", Game.won and Game.ui.over.visible); await snap(); Game.ui._done(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await wait(0.3); check("world resumes", not get_tree().paused)

func s_weather() -> void:
	World.I.rain = 1.0; World.I.rain_target = 1.0; World.I.wetness = 1.0; Enemies.I.paused = true; go(20, 160); P.yaw = 0.0; P.pitch = 0.0; await wait(1.6); await snap()
	World.I.rain = 0.0; World.I.rain_target = 0.0; go(-90, -480); P.yaw = 0.0; await wait(1.6); await snap()
	World.I.tod = 0.9; go(-430, 300); P.yaw = 0.0; await wait(1.6); await snap(); World.I.tod = 0.4; go(440, 392); P.yaw = 0.6; await wait(1.6); await snap()
