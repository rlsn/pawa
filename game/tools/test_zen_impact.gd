## godot --headless --fixed-fps 60 --path game --quit-after 2600 -- --play=test_zen_impact
extends Node

var player: Player
var failures := 0
var marks := 0

func _ready() -> void:
	Game.ui.allow_pointer_capture = false
	seed(3)
	Enemies.I.rng.seed = 3
	Game.me_file = "user://test_zen_impact.json"
	Game.worlds.open("user://test_zen_impact/")
	Game.reset_profile()
	Game.new_game(0, Worlds.new_id())
	await get_parent().start("solo", "")
	player = Game.player
	player.bot = {"still": true}
	Enemies.I.paused = true
	Weather.I.set_all("clear")
	World.I.set_quality(2, true, 2)
	Game.ui.hud.step = Hud.STEPS.size()
	var herd := World.I.pasture.herd
	if herd.size() < 5:
		push_error("Expected a family of five on the classic map")
		get_tree().quit(1)
		return
	var centre := herd[0].centre
	_stand(Vector3(centre.x, 0, centre.y + 4))
	World.I.cam_pos = player.position
	World.I.stream_props(player.position)
	World.I.settle()
	await _ticks(24)
	var family := World.I.pasture.nearby(player.center(), 28.0)
	_check("five active grazers", family.size() >= 5)
	if family.size() < 5:
		get_tree().quit(1)
		return
	var before := [Game.gold, Game.stats.kills, Game.stats.dmg, Game.stats.best, player.hp]
	Game.hitmark.connect(func(_crit): marks += 1)
	var walk := await _ram(family[0], false)
	var dash := await _ram(family[0], true)
	_check("dash flies farther and higher", dash.x > walk.x * 1.5 and dash.y > walk.y)
	await _blocked(family[1])
	for i in 4:
		await _attack(family[i + 1], ["spark", "zap", "bat", "blast"][i])
	_check("no health loss, kills, damage, hit markers or reward",
		before == [Game.gold, Game.stats.kills, Game.stats.dmg, Game.stats.best, player.hp] and marks == 0)
	_check("same neutral bodies survive all impacts", family.all(func(a):
		return is_instance_valid(a) and a.visible and a.collision_layer == ZenAlpaca.LAYER and not a.has_meta("enemy") and not a.has_meta("props")))
	# Stream this family out in mid-air and back in. A retired body must never block a shot.
	var eye := World.I.cam_pos
	World.I.cam_pos = Vector3(0, 12, 470)
	World.I.pasture.update(World.I, World.I.cam_pos, 0.1)
	_check("hidden grazers have no collision", family.all(func(a):
		return not a.visible and a.collision_layer == 0 and a.collision_mask == 0 and not a.is_physics_processing()))
	World.I.cam_pos = eye
	World.I.pasture.update(World.I, player.position, 0.1)
	_check("the same family grazes again on re-entry", family.all(func(a):
		return a.visible and a.mode == ZenAlpaca.GRAZING and a.collision_layer == ZenAlpaca.LAYER and a.velocity.is_zero_approx()))
	_check("pointer stays free", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	print("ZEN_IMPACT failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func _check(label: String, ok: bool) -> void:
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func _ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func _stand(at: Vector3) -> void:
	player.position = Vector3(at.x, World.I.ground(at.x, at.z) + 0.08, at.z)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.face = 0.0
	player.pitch = 0.0

func _ram(a: ZenAlpaca, dash: bool) -> Vector2:
	# Only drive the real movement controls. The player's slide contact must cause lift-off.
	var label := "dash" if dash else "walk"
	var approach := a.position + Vector3.BACK * 3.4
	_stand(approach)
	await _ticks(8)
	player.bot[KEY_W] = true
	if dash: player._dash()
	var contact := false
	for i in 48:
		await get_tree().physics_frame
		for j in player.get_slide_collision_count():
			if player.get_slide_collision(j).get_collider() == a: contact = true
		if a.mode == ZenAlpaca.AIR: break
	player.bot.erase(KEY_W)
	_check(label + " physical contact and launch", contact and a.mode == ZenAlpaca.AIR)
	var start := a.position
	var travel := Vector2.ZERO
	var landed := false
	for i in (1450 if dash else 360):
		await get_tree().physics_frame
		if i == 18: _stand(approach) # Leave the landing and return route clear.
		if a.mode == ZenAlpaca.AIR:
			var delta := a.position - start
			travel.x = maxf(travel.x, Vector2(delta.x, delta.z).length())
			travel.y = maxf(travel.y, delta.y)
		if a.mode == ZenAlpaca.RECOVER: landed = true
		if a.mode == ZenAlpaca.GRAZING: break
	print(label, " travel/height in metres ", travel, " end=", a.position, " home=", a.home.origin)
	_check(label + " landing and return", landed and a.mode == ZenAlpaca.GRAZING and a.position.distance_to(a.home.origin) < 0.25)
	return travel

func _context(dir: Vector3, auth := true) -> Dictionary:
	return Player.ctx([0, [], player.center(), dir, 3, 1.0, 1.0, 1.0, 0.0, 0.0], auth, player)

func _cast(a: ZenAlpaca, id: String, auth := true) -> void:
	var from := player.center()
	var dir := from.direction_to(a.center())
	var context := _context(dir, auth)
	if id == "blast":
		Combat.I.explode(from + dir * 0.4, 3.6, 10000.0, 0, context, 5.0)
	else:
		var power := Mods.starter_potential(Mods.LATENT).duplicate()
		power.mana = 600.0
		Combat.I.cast(context, Power.new(power, [id]).cast(), from, dir)

func _blocked(a: ZenAlpaca) -> void:
	_stand(a.position + Vector3.BACK * 3.0)
	await _ticks(6)
	Combat.I.explode(player.center(), 1.0, 10000.0, 0, _context(Vector3.FORWARD), 5.0)
	_check("outside blast radius, unaffected", a.mode == ZenAlpaca.GRAZING)
	var hostile := _context(Vector3.FORWARD)
	hostile.team = 1
	Combat.I.explode(a.center(), 1.0, 10000.0, 0, hostile, 5.0)
	_check("hostile blast leaves the herd alone", a.mode == ZenAlpaca.GRAZING)
	var wall := StaticBody3D.new()
	wall.collision_layer = 8
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	wall.position = player.center().lerp(a.center(), 0.5)
	await _ticks(2)
	for id in ["spark", "zap", "bat", "blast"]: _cast(a, id)
	await _ticks(10)
	_check("solid cover blocks projectile, ray, swing and blast", a.mode == ZenAlpaca.GRAZING)
	wall.queue_free()
	await _ticks(2)
	for id in ["spark", "zap", "bat", "blast"]: _cast(a, id, false)
	await _ticks(10)
	_check("remote visual playback cannot launch again", a.mode == ZenAlpaca.GRAZING)

func _attack(a: ZenAlpaca, id: String) -> void:
	_stand(a.position + Vector3.BACK * 3.0)
	await _ticks(4)
	_check(id + " starts with an unhurt grazer", a.mode == ZenAlpaca.GRAZING)
	var at := a.position
	_cast(a, id)
	await _ticks(12)
	_check(id + " lifts the grazer", a.mode == ZenAlpaca.AIR and a.position.y > at.y + 0.3)
