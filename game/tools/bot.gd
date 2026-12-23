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
