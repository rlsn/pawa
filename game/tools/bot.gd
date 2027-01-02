extends Node
## Scripted playtests against the real game loop.
##   ./gd.sh -- --play=bot --scene=combat
var shots: Array[Image] = []
var scene := "combat"
var P: Player
var t0 := 0
var fails := 0; var skips := 0
var blind := DisplayServer.get_name() == "headless"      # no pictures and no mouse: only the logic is tested

func _ready() -> void:
	if OS.get_environment("FILM") != "": RenderingServer.render_loop_enabled = false      # see _film
	for a in OS.get_cmdline_user_args(): if a.begins_with("--scene="): scene = a.trim_prefix("--scene=")
	seed(3); Enemies.I.rng.seed = 3; Ploy.pace = scene.begins_with("pace")      # the other scenes do not have 200 seconds for a boss
	Game.me_file = "user://test_%s_me.json" % scene; Game.world = ""; Game.worlds.open("user://test_%s/" % scene); for id in Game.worlds.all.keys(): Game.worlds.erase(id)      # never the worlds of whoever sits here
	Game.reset_profile(); if scene != "starters": Game.powers = [Power.classic(false), Power.classic(true)]      # the scenes count on these
	if scene != "maps": get_parent().ui.menu.lobby.fresh_map = false      # and on places of the classic map
	Game.look = Look.fix([]); Game.settings.quality = 2; Game.settings.lang = "en"
	var lang := "en"; for a in OS.get_cmdline_user_args(): if a.begins_with("--lang="): lang = a.trim_prefix("--lang=")
	get_parent().ui.set_lang(lang)
	if scene == "title":
		var m: MenuUi = get_parent().ui.menu; await wait(1.6); await snap(); m.hover = "join"; m.kb = true; m._side("settings"); await wait(0.6); await snap(); m._press(m._hit("page2")); await wait(0.3); await snap()
		m._press(m._hit("key_use")); check("a key waits for its new one", m.listen == "use"); m._press(m._hit("page0")); check("and no longer on another page", m.listen == ""); await wait(0.3); await snap(); m._press(m._hit("page3")); await wait(0.3); check("the audio tab has the three volumes", ["vol", "music", "sfx"].all(func(id): return not m._hit(id).is_empty())); await snap(); m._side("join"); await wait(0.6); await snap()
		m._press(m._hit("look")); await wait(0.3); check("the wardrobe is next to your name", get_parent().ui.looks.visible); get_parent().ui.close_look(); if blind: finish(); return      # a window nobody sees has no size to change
		Game.settings.uisize = 2; get_window().size = Vector2i(900, 506); get_parent().ui.rescale(); await wait(0.6); check("a small window with large text: it keeps clear of the language", not m._hit("look")[0].grow(12).intersects(m._hit("lang")[0])); await snap(); m._side("settings"); await wait(0.3); m._press(m._hit("page2")); await wait(0.5); await snap(); m._press(m._hit("page3")); await wait(0.5); await snap(); m._press(m._hit("page0")); await wait(0.5); await snap(); Game.settings.uisize = 1; finish(); return
	if scene == "museum":
		var u: Ui = get_parent().ui; var m := u.museum; await wait(0.5); u.open_museum(); await wait(3.0); await snap()
		for q in [["mon", "roomba", 2], ["mon", "gull", -1], ["mon", "gridlock", -1], ["mon", "hermit", -1], ["mod", "rushhour", -1], ["mod", "m_fire", -1], ["mod", "spit", -1], ["pot", "1:3", -1], ["pot", "7:4", 1], ["pot", "8:1", -1]]:
			m._go(q[0], q[1]); if q[0] == "mon" and q[2] >= 0: m.elite = q[2]; m._show()
			await wait(0.5)
			if q[0] == "pot" and q[2] >= 0: m._press(m._hit("roll")); await wait(0.5)
			await snap()
		check("every monster stood on the small stage", m.queue.is_empty() and m.sitter == null)
		seen("every monster has a portrait", m.faces.size() == EnemyDB.E.size() + BossDB.B.size() and m.faces.values().all(func(t): return t != null))
		var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.pressed = true; Input.parse_input_event(e); await wait(0.3); check("Esc goes back to the title", u.in_title() and not m.visible and not get_viewport().disable_3d); finish(); return
	if scene == "padtitle":
		## Every page of the title with a controller: what it begins with, and that everything on it can be reached.
		var u: Ui = get_parent().ui; var m := u.menu; await wait(0.5); u.pad.away = false
		var hit := func(b: int) -> void:
			for on in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.pressed = on; Input.parse_input_event(e); await wait(0.1)
		check("nothing is lit up for the mouse", m.hover == ""); await hit.call(Pad.A); await wait(0.3); check("the first press only lights up the top of the title (%s)" % m.hover, m.side == "" and m.hover == m.stops()[0][0]); await hit.call(Pad.DOWN); check("  the next one goes on", m.hover == m.stops()[1][0]); _reach(m, "the title"); await snap()
		for q in [["new", "map0"], ["join", ""], ["settings", "page0"]]:
			m.hover = q[0]; await wait(0.1); await hit.call(Pad.A); await wait(0.5); check("A opens %s and goes there (%s)" % [q[0], m.hover], m.side == q[0] and m._hit(m.hover)[0].position.x > 540.0 and (q[1] == "" or m.hover == q[1])); _reach(m, q[0]); await snap()
			if q[0] == "join": var h: Array = m.hots.filter(func(a): return "host" in a[1]); if not h.is_empty(): m._press(h[0]); await wait(0.4); print("  ", m.side); _reach(m, "opening a room"); await snap(); m.side = "join"; await wait(0.2)
			await hit.call(Pad.B); await wait(0.2); check("  B goes back to it", m.side == "" and m.hover == q[0])
		m.hover = "changes"; await wait(0.1); await hit.call(Pad.A); await wait(0.5); var e := InputEventJoypadMotion.new(); e.axis = JOY_AXIS_RIGHT_Y; e.axis_value = 1.0; Input.parse_input_event(e); await wait(0.6); e = e.duplicate(); e.axis_value = 0.0; Input.parse_input_event(e); check("the right stick scrolls the changelog (%d)" % m.changes.scroll, m.changes.scroll > 100.0); await snap(); await hit.call(Pad.B)
		m.hover = "museum"; await wait(0.1); await hit.call(Pad.A); await wait(1.2)
		for t in MuseumUi.TABS: check("the museum shows %s, and the light is on it" % t[0], u.museum.tab == t[0] and u.museum.hover == "tab" + t[0]); _reach(u.museum, "museum, " + t[0]); await snap(); await hit.call(Pad.RB); await wait(0.6)
		await hit.call(Pad.B); await wait(0.2); check("back at the title, where you were", u.in_title() and m.hover == "museum")
		m.hover = "look"; await wait(0.1); await hit.call(Pad.A); await wait(1.0)
		for i in LookUi.TABS.size(): _reach(u.looks, "looks, " + LookUi.TABS[i]); await snap(); await hit.call(Pad.RB); await wait(0.4)
		await hit.call(Pad.B); await wait(0.2)
		m.hover = "board"; await wait(0.1); await hit.call(Pad.A); await wait(0.5); var o := u.board; o.top = range(12).map(func(i): return {"id": "r%d" % i, "wave": 40 - i, "names": ["Mochi"], "colors": [i], "time": 4000, "day": 1766900000000.0, "at": 1766900000000.0}); o.state = "ok"; o.pick = "r0"; o.runs["r0"] = {"wave": 40, "time": 4000, "at": 1766900000000.0, "players": [{"name": "Mochi", "color": 2, "kills": 900, "best": 5000.0, "hearts": 3, "perks": ["crit", "vits", "cardio"], "powers": [{"pot": Mods.pot_base(6, 3), "slots": ["dmg", "spark", "", "nail"], "grow": {}, "rech": "1.0 s"}, {"pot": Mods.pot_base(2, 2), "slots": ["nade", "x2"], "grow": {}, "rech": "1.0 s"}]}]}
		await wait(0.5); check("the Pawaboard begins with the best run", o.hover == "run0"); _reach(o, "the Pawaboard"); await snap(); await hit.call(Pad.B); finish(); return
	if scene == "looks":
		var u: Ui = get_parent().ui; await wait(0.5); await snap(); u.open_look(); await wait(2.0); await snap()
		var l := u.looks; l._wear(Look.OUTFIT, 5); l._go(1); await wait(1.0); l._wear(Look.HAIR, 4); l._go(2); await wait(1.0); await snap(); l._wear(Look.HAT, 0); l._go(3); await wait(1.0); await snap(); l._wear(Look.BACK, 2); l._go(4); await wait(1.0); await snap()
		check("every option was tried on", l.queue.is_empty() and l.sitter == null); seen("a thumbnail for every option", l.thumbs.size() == Look.size(4) and l.thumbs.values().all(func(t): return t != null)); check("looks survive saving", Look.fix(JSON.parse_string(Game._pack()).look) == Game.look and Game.look[0] == 5)
		check("nonsense is made safe", Look.fix([99, -4, "x", null]) == [Look.size(0) - 1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		u.close_look(); await wait(0.2); check("closing goes back to the title", u.in_title() and not get_viewport().disable_3d)
		var vp := MuseumUi.room(self, Vector2i(1920, 1080)); var c: Camera3D = vp.get_node("cam"); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; u.visible = false
		var tr := TextureRect.new(); var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl); var bg := ColorRect.new(); bg.color = Color("241d3d"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(bg); tr.texture = vp.get_texture(); tr.set_anchors_preset(Control.PRESET_FULL_RECT); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; cl.add_child(tr)
		for page in 4:
			var row := []
			for i in 14:
				var lk := [i % 11, i % 12, i % 14, i % 10, i % 10, i % 6, (i * 5) % 12, i % 10, i % 8] if page % 2 == 0 else [(i * 3 + 4) % 11, (i * 7 + 2) % 12, (i + 5) % 14, (i * 3 + 1) % 10, (i + 3) % 10, (i * 3) % 10, (i * 5 + 3) % 12, (i * 3) % 10, i % 8]
				var r := Look.hero(i, lk); vp.get_node("hall").add_child(r); r.position = Vector3((i % 7 - 3) * 1.35, 0.0 if i > 6 else 2.75, 0.0); for q in 12: r.animate(0.05, 6.0 if page > 1 else 0.0)
				r.rotation.y = PI - 0.4 if page < 2 else 0.5; row.append(r)
			c.look_at_from_position(Vector3(0, 2.7, 11.6), Vector3(0, 2.5, 0)); await wait(0.3); await snap(); for r in row: r.queue_free()
		finish(); return
	if scene == "feater":
		# the wardrobe with what has to be earned
		var u: Ui = get_parent().ui; Feats.n = {"goose": 1.0, "fan": 7.0, "lava": 3.0, "swim": 1204.0, "roll": 150.0, "rich": 1.0, "still": 64.0, "fever": 121.0}; await wait(0.3); u.open_look(); var l := u.looks; l.kb = true; l._go(Look.HAT); await wait(1.5); l.hover = "o14"; await wait(0.3); await snap()
		l._wear(Look.HAT, 14); check("what is locked stays on the hook", Game.look[Look.HAT] == 0); l._wear(Look.HAT, 15); check("what you have earned you can wear", Game.look[Look.HAT] == 15); l._go(LookUi.FEATS); await wait(1.5); await snap()
		for q in [["f1", Look.HAT, 15], ["f10", Look.BACK, 10], ["f13", Look.HAT, 15]]: l.hover = q[0]; await wait(1.2); check("pointing at %s shows it" % q[0], l.rig.look[q[1]] == q[2]); await snap()
		check("a dance is danced", l.rig.act == 9); check("trying is not wearing", Game.look[Look.BACK] == 0); l._pick(Feats.row("rich")); check("a click puts it on", Game.look[Look.BACK] == 11); check("a click on a locked one does not", (func(): l._pick(Feats.row("mix")); return Game.look[Look.HAT] == 15).call())
		for i in 40: l._surprise(); if range(5).any(func(q): return Feats.locked(q, Game.look[q])): check("a surprise only takes what is yours", false)
		l.hover = ""; await wait(0.2); check("and then it is you again", l.trying < 0 and l.rig.look == Game.look); u.close_look(); Feats.n = {}; finish(); return
	if scene in ["maps", "newgame", "awardhost", "awardjoin", "rhost", "rjoin", "lobby", "roomhost", "roomjoin", "ascend", "wxhost", "wxjoin", "shophost", "shopjoin", "bosshost", "bossjoin", "modelhost", "modeljoin", "farhost", "farjoin", "ladyhost", "ladyjoin", "endhost", "endjoin", "worldhost", "worldjoin", "deephost", "deepjoin", "lifthost", "liftjoin", "wavehost", "wavejoin", "endless", "onelife", "boardhost", "boardjoin", "naphost", "napjoin", "permadeath", "fallhost", "falljoin", "backhost", "backjoin"]: await call("s_" + scene); finish(); return
	if scene == "roofs":
		var m := get_parent(); m.ui.menu.visible = false; m.set_process(false); m.hero.rotation.y = 0.5
		# where could the hero stand? A flat roof, room for the camera behind, a skyline ahead (-z, a little to the left)
		var top := func(x: float, z: float) -> float: World.I.stream_props(Vector3(x, 0, z)); return World.I.ground_ray(Vector3(x, 120, z), 0, 150)
		var good := []; var C := Geo.CITY
		for ix in range(-34, 35):
			for iz in range(-34, 35):
				var x := C.x + ix * 4.0; var z := C.y + iz * 4.0; var h: float = top.call(x, z)
				if h < 20.0 or h > 46.0: continue
				var flat := true
				for o in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(1.2, 5.2), Vector2(0.5, 3.5)]: if absf(top.call(x + o.x, z + o.y) - h) > 0.35: flat = false; break
				if not flat: continue
				var sc := 0.0
				for i in 7:
					var dir := Vector2(0, -1).rotated(-0.75 + i * 0.2)
					for d in [9.0, 15.0, 22.0, 32.0, 45.0, 60.0, 80.0, 105.0]: var y: float = top.call(x + dir.x * d, z + dir.y * d); sc += (-3.0 if y > h - 1.0 else 0.4) if d < 25.0 else (clampf((y - h) * 0.12, 0.0, 1.6) - (2.0 if y - h > d * 0.8 else 0.0))
				good.append([sc, Vector3(x, h, z)])
		good.sort_custom(func(p, q): return p[0] > q[0]); var used := []
		for q in good:
			if used.any(func(u): return u.distance_to(q[1]) < 14.0): continue
			used.append(q[1]); print("  roof ", q); m.hero.position = q[1]; var c: Vector3 = q[1] + Vector3(1.0, 1.55, 4.9); m.tcam.look_at_from_position(c, q[1] + Vector3(-1.75, 1.95, -2.0)); World.I.cam_pos = c; World.I.stream_props(c); await wait(0.4); await snap()
			if used.size() >= 8: break
		finish(); return
	get_parent().start("solo", ""); await wait(0.4); P = Game.player; P.bot = {"x": false}; Game.stats.time = 200.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Game.ui.want_lock = false; Weather.I.set_all("clear")      # scenes about the weather bring their own
	t0 = Time.get_ticks_msec()
	await call("s_" + scene)
	finish()

func _realm(r: int, at := Vector3.INF, yaw := 0.0) -> void:
	Realms.I.ensure(r); P.global_position = Realms.entry(r) if at == Vector3.INF else Realms.spot(r, at); P.velocity = Vector3.ZERO; P.yaw = yaw + (_seaward() if r == 3 else 0.0); P.pitch = -0.08; World.I.cam_pos = P.global_position; for i in 9: World.I.stream_props(P.global_position)

func _seaward() -> float: return Geo.turns * PI * 0.5      # looking from the whirlpool at the middle of The Deep End
func s_spout() -> void:
	## The way into The Deep End: next to the beach, and a waterspout over it that you see from everywhere.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; World.I.tod = 0.42; var g: Vector3 = Geo.REALMS[3].gate; var t: Vector2 = Geo.town(Geo.B.ISLAND).p; var u := Vector2(g.x, g.z).normalized()
	check("%d m from the town at the beach" % Vector2(g.x, g.z).distance_to(t), Vector2(g.x, g.z).distance_to(t) < 400.0); check("it is there", Realms.I.spout.visible and Realms.I.spout.position.y > 100.0)
	P.set_physics_process(false)
	for q in [Vector3(t.x, World.I.height(t.x, t.y) + 9.0, t.y), Vector3(g.x - u.x * 110.0, 9.0, g.z - u.y * 110.0), Vector3(0, World.I.height(0, 470) + 12.0, 470), Vector3(Geo.CITY.x, 90, Geo.CITY.y), Vector3(-300, 120, -500)]:
		P.global_position = q; P.yaw = atan2(q.x - g.x, q.z - g.z); P.pitch = 0.22; World.I.cam_pos = q; World.I.stream_props(q); print("  from ", int(q.distance_to(g)), " m"); await wait(0.9); await snap()
	P.pitch = 0.1; World.I.tod = 0.98; await wait(0.8); await snap(); World.I.tod = 0.42; Weather.I.set_all("fog"); await wait(6.0); await snap(); Weather.I.set_all("clear")
	P.global_position = Vector3(g.x + 12.0, -1.0, g.z); P.pitch = 1.2; await wait(0.8); await snap(); P.set_physics_process(true); _realm(3); await wait(0.6); check("not to be seen from below", not Realms.I.spout.visible); await snap()

func s_realmzoo() -> void:
	## Everybody who lives in a hidden place, in a row, and then a fight with them.
	var r := 1; for a in OS.get_cmdline_user_args(): if a.begins_with("--r="): r = int(a.trim_prefix("--r="))
	P.god = true; Enemies.I.paused = true; var b: int = Geo.REALMS[r].b; Weather.I.change(b, "clear" if r != 2 else "lights", 900.0)
	_realm(r, [Vector3.ZERO, Vector3(0, 0, -30), Vector3(0, 0, -50), Vector3(0, 7, -50)][r]); await wait(0.5)
	var ks := EnemyDB.E.keys().filter(func(k): return b in EnemyDB.E[k].b); var es := []
	for i in ks.size(): var e: Enemy = Enemies.I.spawn(ks[i], P.global_position + Vector3((i - (ks.size() - 1) * 0.5) * 3.2, 0.9 if EnemyDB.E[ks[i]].ai == "fly" and ks[i] != "fake" else 0.0, -9.0), 0.0); e.def = e.def.duplicate(); e.def.ai = "none"; e.yaw = PI; es.append(e)
	await wait(0.8); await snap(); for e in es: print("  ", e.title())
	Enemies.I.clear(); P.god = false; P.max_hp = 1e5; P.hp = 1e5
	for i in ks.size(): Enemies.I.spawn(ks[i], P.global_position + Vector3((i - (ks.size() - 1) * 0.5) * 5.0, 0.5, -16.0), Enemies.I.level_at(P.global_position))
	await wait(2.5); await snap(); await wait(6.0); await snap(); print("  damage taken in 9 s: ", int(1e5 - P.hp), "  left ", Enemies.I.units.map(func(e): return e.type))

func s_realmlook() -> void:
	## What the three hidden places look like.
	P.god = true; Enemies.I.paused = true; var r := 0; for a in OS.get_cmdline_user_args(): if a.begins_with("--r="): r = int(a.trim_prefix("--r="))
	Weather.I.change([Geo.B.PLAINS, Geo.B.CLOUD, Geo.B.CAVE, Geo.B.DEEP, Geo.B.PLAINS][r], "clear", 900.0); await wait(0.5)
	if r == 4:      # the seams: down the pit, back at it from inside the cave, and at the rim of the sea
		var g: Vector3 = Geo.REALMS[2].gate; Weather.I.change(Geo.B.CAVE, "clear", 900.0); Weather.I.change(Geo.B.DEEP, "clear", 900.0); World.I.tod = 0.42; go(g.x, g.z + 30.0); await wait(0.6); P.set_physics_process(false)
		P.global_position = g + Vector3(0, 12, 6); P.yaw = 0.0; P.pitch = -1.35; await wait(0.8); await snap()
		for want: float in [24.0, 40.0, 50.0, 60.0]:
			var q := Vector3.INF
			for k in 720:
				var u := Vector2.from_angle(k * TAU / 720.0) * want; var s := Realms.spot(2, Vector3(u.x, 0.2, 200.0 + u.y)); if World.I.realms.open(2, s.x, s.z) == 1 and Realms.inside(s) and Combat.I._ray(s + Vector3.UP * 2.0, Vector3(g.x, s.y + 6.0, g.z), 1).is_empty(): q = s; break
			if q == Vector3.INF: print("  no view from ", want, " m"); continue
			print("  ", int(Geo.pit(q.x, q.z)), " m from the pit"); P.global_position = q; P.yaw = atan2(q.x - g.x, q.z - g.z); P.pitch = 0.25; World.I.cam_pos = q; await wait(0.9); await snap()
		P.set_physics_process(true); var c: Vector2 = Geo.REALMS[3].c; P.bot = {"x": 1}; var rim := c + Geo.turn(Vector2(0, 240)); P.global_position = Vector3(rim.x, -4.5, rim.y); P.velocity = Vector3.ZERO; P.yaw = _seaward(); P.pitch = 0.0; await wait(0.9); await snap(); print("  seen as ", Realms.I.here, " camera ", int(Vector2(World.I.cam_pos.x, World.I.cam_pos.z).distance_to(c)), " m out"); return
	if r == 0:
		go(0, 300); P.global_position = Vector3(40, 14, 320); P.yaw = 0.15; P.pitch = 0.62; await wait(0.6); await snap(); var g: Vector3 = Geo.REALMS[3].gate; P.set_physics_process(false)
		for q in [[g + Vector3(0, 26, 46), 0.0, -0.5], [Vector3(20, 60, 330), 0.1, 0.45], [Geo.REALMS[2].gate + Vector3(-150, 30, 90), -1.03, -0.1], [Geo.REALMS[2].gate + Vector3(0, 9, 32), 0.0, -0.2], [Geo.REALMS[2].gate + Vector3(-14, 24, 14), -PI / 4, -0.9], [Geo.REALMS[2].gate + Vector3(0, -30, -4), PI, 0.5], [Geo.REALMS[2].gate + Vector3(0, -90, 0), 0.0, 1.35], [Geo.REALMS[2].gate + Vector3(0, -112, -4), PI, 0.3]]: P.global_position = q[0]; P.velocity = Vector3.ZERO; P.yaw = q[1]; P.pitch = q[2]; await wait(1.1); await snap()
		P.set_physics_process(true); return
	for q in {1: [[Vector3(0, 0, 204), 0.0], [Vector3(0, 0, -30), 0.0], [Vector3(-122, 0, 96), -0.9]], 2: [[Vector3(0, 0, 206), 0.0], [Vector3(-16, 0, 122), 0.4], [Vector3(0, 0, -40), 0.0], [Vector3(-100, 0, 66), 1.4]], 3: [[Vector3(0, 22, 186), 0.0], [Vector3(0, 8, -40), 0.0], [Vector3(-60, 10, 70), 0.3], [Vector3(30, 5, 45), 1.2]]}[r]:
		_realm(r, q[0], q[1]); await wait(0.9); await snap()
	print("  fps ", Engine.get_frames_per_second(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	Game.ui.open_map(false); await wait(0.5); await snap()

func s_ride() -> void:
	var by := {}; for n in Game.poi.nodes.values(): if n.d.t == "station": by[n.d.n] = n.d; Game.stations[n.d.n] = true
	var u: Ui = Game.ui
	for pair in [[0, 3], [6, 7], [2, 1], [4, 9], [5, 8]]:
		var a: Dictionary = by[Geo.TOWNS[pair[0]].n]; var b: Dictionary = by[Geo.TOWNS[pair[1]].n]; P.global_position = a.p + Vector3(0, 0.4, 2.6); await wait(0.3); u.open_map(true); u.map._ride(b)
		if pair[0] == 0: await wait(0.25); await snap()
		await wait(1.5 if pair[0] else 1.2); await snap(); await wait(1.9); await snap()
		if pair[0] == 0: await wait(1.55); await snap()
		check("the train is where you arrive", u.ride.stage < 2 or World.I.cam_pos.distance_to(b.p) < 140.0)
		var n := 0; while u.ride.visible and n < 40: await wait(0.1); n += 1
		check("%s to %s" % [a.n, b.n], P.global_position.distance_to(b.p) < 6.0 and not Game.ui_open and P.cam.current and u.hud.modulate.a == 1.0 and u.ride.metro == null)
	P.global_position = by[Geo.TOWNS[0].n].p; await wait(0.2); u.open_map(true); u.map._ride(by[Geo.TOWNS[1].n]); await wait(0.9); var t1 := Time.get_ticks_msec(); u.ride.skip(); while u.ride.visible: await wait(0.05)
	check("skipping takes about a second (%d ms)" % (Time.get_ticks_msec() - t1), Time.get_ticks_msec() - t1 < 1300)
	var r := by.values().map(func(d): return d.p.distance_to(P.global_position)); P.respawn(); check("you wake up at the nearest station", P.global_position.distance_to(by[Geo.TOWNS[1].n].p) < 6.0); r.clear()

func s_ridelook() -> void:
	## The metro leaving and reaching stations at several hours, in several weathers. --r=0..4: a fifth of all stations each.
	## With --fixed-fps 60 the waiting is not drawn, which takes most of the time without a graphics card.
	get_viewport().scaling_3d_scale = 0.5; P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; var all := []; var still := func(s: float) -> void: RenderingServer.render_loop_enabled = false; await wait(s); RenderingServer.render_loop_enabled = true; for k in 3: await get_tree().process_frame
	for n in Game.poi.nodes.values(): if n.d.t == "station": all.append(n.d)
	for i in all.size():
		if _tag() != "" and i % 5 != _r(): continue
		var a: Dictionary = all[i]; var b: Dictionary = all[(i + all.size() / 2) % all.size()]; var ba := World.I.biome(a.p.x, a.p.z, a.p.y); var bb := World.I.biome(b.p.x, b.p.z, b.p.y)
		World.I.tod = [0.45, 0.75, 0.95, 0.3][i % 4]; P.teleport(a.p + Vector3(0, 0.4, 2.6), true)
		for q in [[ba, 0], [bb, 1]]: var kinds := Weather.odds(q[0]).keys(); Weather.I.change(q[0], kinds[(i + q[1]) % kinds.size()], 900.0)
		await still.call(0.2); var r: RideUi = Game.ui.ride; var t1 := Time.get_ticks_usec(); Game.ui.open_ride(a, b); var ms := (Time.get_ticks_usec() - t1) / 1000
		World.I.cam_pos = a.p; World.I.settle(); r.t = r.SHUT; await get_tree().process_frame; r.t = 1.5; r.x = 60.0; await still.call(0.5); await snap()
		r.t = r.CUT; await get_tree().process_frame; r.t = 3.3; r.x = -45.0; await still.call(0.5); await snap()
		print("  %02d %s (%s, %s, %.0f m up) to %s (%s, %s, %.0f m up), %d ms" % [i, a.n, Geo.B.keys()[ba], Weather.I.kind[ba], r.away.origin.y - a.p.y, b.n, Geo.B.keys()[bb], Weather.I.kind[bb], r.home.origin.y - b.p.y, ms])
		Game.ui.close_all(); await wait(0.1)

func tap(k: Key) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); await wait(0.05)

func s_music() -> void:
	## Stand in every biome in turn and listen: the right record, at a sensible loudness, never silence.
	check("the title had a tune of its own", Sfx.tune.has(Sfx.TITLE))
	P.god = true; Enemies.I.paused = true; Sfx.start_music(); var cap := AudioEffectCapture.new(); cap.buffer_length = 6.0; AudioServer.add_bus_effect(0, cap); Game.settings.vol = 0.6; Game.settings.music = 1.0; Sfx.apply_volume(); Fx.I.set_process(true)
	var part := 0; for a in OS.get_cmdline_user_args(): if a.begins_with("--r="): part = int(a.trim_prefix("--r="))      # three parts, to listen to at the same time
	for b in range(part * 5, mini(part * 5 + 5, Geo.B.size())):
		if b >= Geo.MAIN: _realm(b - Geo.MAIN + 1)
		else: var p: Vector2 = Geo.CITY if b == Geo.B.CITY else Geo.town(b).p; go(p.x, p.y, 1.0)
		await wait(5.4); cap.clear_buffer(); await wait(1.2); var f := cap.get_buffer(cap.get_frames_available()); var e := 0.0; var pk := 0.0
		for q in f: e += q.x * q.x; pk = maxf(pk, absf(q.x))
		e = sqrt(e / maxi(f.size(), 1)); check("%s plays %s (rms %.3f, peak %.2f)" % [Geo.BIOME_NAME[b], Sfx.TUNES[b], e, pk], Sfx.tune[Sfx.deck] == b and Sfx.gain[Sfx.deck] > 0.95 and Sfx.gain[1 - Sfx.deck] == 0.0 and e > 0.008 and pk < 0.95)
		AudioServer.lock(); var apart: float = absf(Sfx.mus[Sfx.deck * 2].get_playback_position() - Sfx.mus[Sfx.deck * 2 + 1].get_playback_position()); AudioServer.unlock(); check("  and its two layers are in step (%.2f ms apart)" % (apart * 1000.0), apart < 0.0001)
	if part > 0: return
	# hitting a training dummy is practice, not a fight: the drummer only comes in for something that bites
	Enemies.I.clear(); go(Geo.town(0).p.x, Geo.town(0).p.y, 1.0); Sfx.heat = 0.0; await wait(0.2)
	for t in ["dummy", "thug"]:
		var u: Enemy = Enemies.I.spawn(t, P.global_position + Vector3(0, 0, -4), 0.0, -1, [""]); u.target = P; u.provoked = true; await wait(1.0)
		check("a %s %s the drummer (heat %.2f)" % [t, "does not call" if t == "dummy" else "calls", Sfx.heat], u.target == P and (Sfx.heat == 0.0 if t == "dummy" else Sfx.heat > 0.3)); Enemies.I.clear()

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func snap() -> void:
	if blind: await get_tree().process_frame; return      # nothing is ever drawn, so waiting for a drawn frame would never end
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image(); if OS.get_environment("SHOTS") != "": i.save_png("%s/%s_%s_%02d.png" % [OS.get_environment("SHOTS"), scene, Loc.lang, shots.size()])      # full size, for looking at closely
	i.convert(Image.FORMAT_RGB8); i.resize(960, 540, Image.INTERPOLATE_BILINEAR); shots.append(i)

func _tag() -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--r="): return a.trim_prefix("--r=")
	return ""

func finish() -> void:
	## The last line is the proof that a scene ran to its end; the exit code says whether it passed.
	if shots.is_empty(): _bye(); return
	var n := shots.size(); var cols := 1 if n == 1 else 2; var sheet := Image.create(960 * cols, 540 * ceili(n / float(cols)), false, Image.FORMAT_RGB8)
	for i in n: sheet.blit_rect(shots[i], Rect2i(0, 0, 960, 540), Vector2i((i % cols) * 960, int(i / cols) * 540))
	sheet.save_jpg(ProjectSettings.globalize_path("res://").path_join("../shots/%s.jpg" % (scene + _tag() + ("" if Loc.lang == "en" else "_" + Loc.lang))), 0.88)
	print("[%s] done  fps %d  draws %d  units %d  hp %d  kills %d  gold %d  inv %s" % [scene, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Enemies.I.units.size(), int(P.hp) if P else 0, Game.stats.kills, Game.gold, str(Game.inv)])
	_bye()

func _bye() -> void:
	# The engine never lets go of a sound that still plays when it quits. Silence first, then anything it reports as left over is a real leak.
	get_tree().paused = true; Sfx.set_process(false); Sfx.lib.clear()      # timers and friends may still ask for one
	for p in Sfx.get_children(): if p.has_method("stop"): p.stop()
	await wait(0.4); print("BOT DONE scene=%s fails=%d skips=%d" % [scene, fails, skips]); get_tree().quit(mini(fails, 100))

func face(p: Vector3) -> void:
	var d := (p - P.cam.global_position).normalized(); P.yaw = atan2(-d.x, -d.z); P.pitch = asin(clampf(d.y, -1, 1))

func go(x: float, z: float, up := 0.5) -> void:
	P.global_position = Vector3(x, World.I.height(x, z) + up, z); P.velocity = Vector3.ZERO; World.I.cam_pos = P.global_position; World.I.stream_props(P.global_position)

func equip(i: int, slots: Array, pot := {}) -> void:
	var p := Mods.starter_potential(Mods.TEMPER if i == 1 else Mods.LATENT).duplicate(); p.cap = 10; p.mana = 600; p.regen = 200; p.rar = 3; p.name = "Restless Obsession"; p.merge(pot, true)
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

func code_file() -> String: return OS.get_environment("PAWA_ROOM_FILE") if OS.has_environment("PAWA_ROOM_FILE") else ProjectSettings.globalize_path("res://").path_join("../shots/room%s.txt" % OS.get_environment("PAIR"))      # several pairs at once

func s_cohost() -> void:
	## Pairs with s_cojoin through a running server.
	DirAccess.remove_absolute(code_file())
	Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close()
	go(120, 330); P.god = true
	Net.cast_all("drop", [P.global_position + Vector3(40, 1, 0), 0, ["m:zap", "heart2"], Game.loot_id()]); while Game.puppets.is_empty(): await wait(0.1)
	await wait(1.0); equip(0, ["home", "x2", "spark_t", "fire", "pulse"])
	P.bot = {}; Game.ui.open_build(); var from := P.global_position; var ev := InputEventKey.new(); ev.physical_keycode = KEY_W; ev.pressed = true; Input.parse_input_event(ev); await wait(1.5)
	print("host walked %.1f m with the editor open, paused: %s" % [from.distance_to(P.global_position), get_tree().paused]); ev = ev.duplicate(); ev.pressed = false; Input.parse_input_event(ev); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; P.global_position = from
	var pile := P.global_position + Vector3(12, 1, 12); Net.cast_all("drop", [pile, 0, ["m:laser", "m:nuke", "cola"], Game.loot_id()]); await wait(1.6); var mine := Game.drops.items.map(func(o): return [o.it, o.p.snapped(Vector3.ONE * 0.1)]); print("host pile ", mine)
	await wait(1.6); print("host still sees after the joiner took some: ", Game.drops.items.map(func(o): return o.it))
	for i in 5: Enemies.I.spawn("riot", P.global_position + Vector3(i * 3 - 6, 0, -14), 0.0, i % 5 - 1)
	await fight(5.0, [1.5, 4.0], false); P.bot = {"x": 1}
	var id: int = Game.puppets.keys()[0]; print("host sees peer at distance: ", snappedf(Game.puppets[id].position.distance_to(P.global_position), 0.1), "  peer build: ", Game.build_of(id), "  units ", Enemies.I.units.size())
	print("sent %d KB, received %d KB" % [Net.bytes_out / 1024, Net.bytes_in / 1024])
	Net.leave()          # host vanishes mid-fight

func s_cojoin() -> void:
	await wait(1.0)
	while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2)
	Net.join(Net.default_url(), FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	P.god = true; go(124, 334); equip(0, ["m_ice", "s3", "frost", "frost", "frost"]); print("joined, host: ", Net.is_host)
	await wait(0.6); var h0: Vector3 = Game.puppets[Net.host_id].global_position; var far := 0.0; for i in 24: await wait(0.1); far = maxf(far, h0.distance_to(Game.puppets[Net.host_id].global_position))
	print("joiner saw the host walk %.1f m" % far); print("joiner sees what lay there before: ", Game.drops.items.map(func(o): return o.it))
	for i in 40: if not Game.drops.items.any(func(o): return str(o.it) == "m:laser"): await wait(0.1)
	await wait(1.4); print("join pile ", Game.drops.items.filter(func(o): return str(o.it) in ["m:laser", "m:nuke", "cola"]).map(func(o): return [o.it, o.p.snapped(Vector3.ONE * 0.1)])); var nk: Array = Game.drops.items.filter(func(o): return str(o.it) == "m:nuke"); if not nk.is_empty(): P.global_position = nk[0].p + Vector3.UP * 0.2; await wait(0.5); print("joiner took the nuke: ", Game.inv.has("nuke")); P.global_position += Vector3(8, 0, 0)
	await wait(0.6); print("joiner sees units: ", Enemies.I.units.size(), "  projectiles: ", Combat.I.projs.size())
	await fight(2.5, [0.5, 2.0], false)
	while Net.online and not Net.is_host: await wait(0.1)
	var n := Enemies.I.units.size(); print("promoted to host with ", n, " monsters carried over"); await fight(3.0, [2.0], false)
	print("after migration still simulating, kills ", Game.stats.kills, "  loot seen ", Game.drops.items.size() + Game.inv.size())

func s_zoo() -> void:
	## The whole bestiary, fourteen at a time.
	Enemies.I.paused = true; go(0, 330); P.god = true; World.I.tod = 0.42; P.yaw = 0; P.pitch = -0.16; var all := EnemyDB.E.keys().filter(func(k): return k != "dummy")
	for p in ceili(all.size() / 14.0):
		Enemies.I.clear(); var i := 0
		for k in all.slice(p * 14, p * 14 + 14):
			var e := Enemies.I.spawn(k, P.global_position + Vector3(-7.8 + (i % 7) * 2.6, 0.3, -5.5 - int(i / 7) * 4.6), 0.0, -1); e.def = e.def.duplicate(); e.def.ai = "none"; e.yaw = PI - 0.35; i += 1
			e.position.y = World.I.height(e.position.x, e.position.z, e.position.y) + (1.4 if e.flying else 0.0)
		await wait(0.9); await snap()

func s_biomes() -> void:
	## A postcard from everywhere.
	Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; World.I.tod = 0.40; Game.ui.hud.visible = false
	for q in [[-85, 760, 2.2], [-640, 180, 0.6], [-880, 250, -0.9], [-560, -640, 0.4], [-700, -470, -2.2], [400, -330, 0.25], [250, -330, 0.6], [800, -40, -2.2], [900, 200, 1.4], [330, 380, -0.7]]:
		go(q[0], q[1], 1.0); P.yaw = q[2]; P.pitch = 0.02; await wait(1.1); await snap()

func s_build() -> void:
	## The editor has to work on the move: real key and mouse events, monsters around, nothing paused.
	for k in 60: Game.add_mod(Mods.roll(Enemies.I.rng, 5.0), 1, true)
	for k in 5: Game.pots.append(Mods.roll_potential(Enemies.I.rng, k * 1.2))
	equip(0, ["home", "x2", "spark_t", "m_fire", "fire", "nail", "dmg", "pulse"]); equip(1, ["rocket", "add_d", "nade", "x3", "bees", "boom", "cryo"], {"rar": 2, "always": "m_zap"})
	var check := func(n: String, ok: bool): self.check(n, ok, "mouse" in n or "captured" in n or "cursor" in n or "drag" in n or "swaps" in n or "tooltip" in n or "back again" in n or "stops turning" in n or "click" in n or "inventory went" in n)
	var key := func(k: Key, down: bool): var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
	var b: BuildUi = Game.ui.build; var sc: float = get_window().content_scale_factor * minf(get_window().size.x / 1536.0, get_window().size.y / 864.0)
	var ptr := func(p: Vector2, btn := 0, down := false, rel := Vector2.ZERO):
		var e: InputEventMouse = InputEventMouseMotion.new() if btn == 0 else InputEventMouseButton.new()
		if btn == 0: e.relative = (rel if rel != Vector2.ZERO or not Game.ui.held() else p - Game.ui.at) * sc; e.button_mask = MOUSE_BUTTON_MASK_LEFT
		else: e.button_index = btn; e.pressed = down
		e.position = p * sc; e.global_position = p * sc; Input.parse_input_event(e)
	P.god = true; P.bot = {}; go(0, 440); Enemies.I.paused = true; await wait(0.8); Game.ui.close_all(); await wait(0.2); Game.ui.open_build(); await wait(0.5); await snap()
	check.call("solo world keeps running", not get_tree().paused); check.call("mouse stays captured, own cursor shown", Game.ui.held())
	var at: Vector3 = P.global_position; key.call(KEY_W, true); await wait(1.0); check.call("W walks (%.1f m)" % at.distance_to(P.global_position), at.distance_to(P.global_position) > 4.0)
	key.call(KEY_SPACE, true); await wait(0.15); key.call(KEY_SPACE, false); check.call("Space jumps", P.velocity.y > 2.0)
	var y0: float = P.yaw; var v := Vector2(500, 400); ptr.call(v); await wait(0.05); ptr.call(v, 1, true); await wait(0.05); ptr.call(v + Vector2(80, 0), 0, false, Vector2(80, 0)); await wait(0.05); ptr.call(v + Vector2(80, 0), 1, false); await wait(0.05)
	check.call("dragging the view turns (%.2f)" % (P.yaw - y0), absf(P.yaw - y0) > 0.1); y0 = P.yaw; ptr.call(v, 0, false, Vector2(-80, 0)); await wait(0.05); check.call("letting go stops turning", P.yaw == y0)
	var pos := func(kind: String, data) -> Vector2:
		for a in b.areas: if a[1] == kind and str(a[2]) == str(data): return a[0].get_center()
		return Vector2.ZERO
	var s0: Vector2 = pos.call("slot", [0, 0]); var s9: Vector2 = pos.call("slot", [0, 8]); var fired: float = P.fire_t; at = P.global_position
	ptr.call(s0); await wait(0.05); ptr.call(s0, 1, true); await wait(0.1); ptr.call((s0 + s9) * 0.5); await wait(0.2); await snap(); ptr.call(s9); await wait(0.1); ptr.call(s9, 1, false); await wait(0.1)
	check.call("module dragged while walking", Game.powers[0].slots[0] == "" and Game.powers[0].slots[8] == "home" and at.distance_to(P.global_position) > 2.0); check.call("editor clicks do not fire", P.fire_t > fired)
	var inv: Dictionary = Game.inv.duplicate(); var first: String = b._sorted()[0]; ptr.call(pos.call("inv", first)); await wait(0.3); await snap(); ptr.call(pos.call("inv", first), 1, true); await wait(0.05); ptr.call(pos.call("inv", first), 1, false); await wait(0.1)
	check.call("click fits a module", Game.powers[0].slots[0] == first or Game.powers[1].slots.has(first)); key.call(KEY_W, false); check.call("inventory went down", Game.inv.get(first, 0) == inv[first] - 1)
	var p0: Power = Game.powers[0]; var h0: Vector2 = pos.call("head", 0) - Vector2(0, 20); var h1: Vector2 = pos.call("head", 1); ptr.call(h0); await wait(0.05); ptr.call(h0, 1, true); await wait(0.05); ptr.call(h0 + Vector2(6, 30)); await wait(0.1); ptr.call(h0 + Vector2(6, 30), 1, false); await wait(0.1); check.call("a small tug swaps nothing", Game.powers[0] == p0)
	ptr.call(h0); await wait(0.05); ptr.call(h0, 1, true); await wait(0.05); ptr.call((h0 + h1) * 0.5 + Vector2(0, 40)); await wait(0.25); await snap(); ptr.call(h1); await wait(0.1); ptr.call(h1, 1, false); await wait(0.6); await snap(); check.call("dragging a header swaps the powers", Game.powers[1] == p0 and Game.powers.size() == 2)
	h1 = pos.call("head", 1) - Vector2(0, 20); ptr.call(h1); await wait(0.05); ptr.call(h1, 1, true); await wait(0.05); ptr.call(pos.call("head", 0)); await wait(0.1); ptr.call(pos.call("head", 0), 1, false); await wait(0.1); check.call("and back again", Game.powers[0] == p0)
	Game.powers[1].set_pot(Mods.roll_type(Enemies.I.rng, 4, 2)); Game.touch(); ptr.call(pos.call("pot", 1)); await wait(0.3); await snap(); check.call("bag potential shows its tooltip", b.tip.get("pot") == Game.pots[1]); ptr.call(pos.call("potslot", 1)); await wait(0.3); await snap()
	key.call(KEY_E, true); await wait(0.1); key.call(KEY_E, false); check.call("E closes", not b.visible); check.call("mouse was never let go", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	Game.fog.reveal(0, 0, 0, 4000.0); Game.ui.open_map(false); await wait(0.6); var bh: Array = Game.ui.map.hots.filter(func(a): return a[1] == "bgridlock")[0]; ptr.call(bh[0].get_center()); await wait(0.2); await snap(); check.call("map hover follows the cursor", Game.ui.map.hover == "bgridlock"); Game.ui.close_all()
	Game.ui.show_perks(["insure", "crit", "dash"]); await wait(1.2); var ph: Array = Game.ui.over.hots[1]; ptr.call(ph[0].get_center()); await wait(0.2); await snap(); ptr.call(ph[0].get_center(), 1, true); ptr.call(ph[0].get_center(), 1, false); await wait(0.6); check.call("perk picked with the cursor", Game.perks.size() == 1 and not Game.ui.over.visible); check.call("still captured", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	Game.ui.open_pause(); await wait(0.1); check.call("pause gives the mouse back", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE); Game.ui.open_build(true); await wait(0.5); check.call("from the pause menu time stays stopped", get_tree().paused); await snap(); Game.ui.close_all()
	Enemies.I.paused = false; P.bot = {"x": 1}; Enemies.I.spawn("boss:gridlock", P.global_position + Vector3(0, 0, -30), 1); await wait(3.0); Game.ui.open_build(); await wait(1.0); await snap(); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func s_windows() -> void:
	## Houses at night: each window is either lit or dark, never speckled.
	World.I.tod = 0.92; Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; var seen := []
	for c in World.I.data.kit: for sh in World.I.data.kit[c]:
		var bf: PackedFloat32Array = World.I.data.kit[c][sh]
		for o in range(0, bf.size(), 20):
			if int(bf[o + 16] + 0.5) != 1: continue
			var t := Transform3D(Basis(Vector3(bf[o], bf[o + 4], bf[o + 8]), Vector3(bf[o + 1], bf[o + 5], bf[o + 9]), Vector3(bf[o + 2], bf[o + 6], bf[o + 10])), Vector3(bf[o + 3], bf[o + 7], bf[o + 11]))
			if t.basis.y.length() < 9.0 and seen.all(func(q): return q.origin.distance_to(t.origin) > 90.0): seen.append(t)
	print("  houses ", seen.size())
	for k in 8:
		var t: Transform3D = seen[k * seen.size() / 8]; var d := (t.basis.z if k % 2 else t.basis.x).normalized(); var at := t.origin + d * (t.basis.z if k % 2 else t.basis.x).length() * 0.5 + d.rotated(Vector3.UP, 0.5) * 11.0
		go(at.x, at.z, 0.6); P.yaw = atan2(d.x, d.z) + 0.4; P.pitch = 0.0; await wait(0.7); await snap()

func s_powers() -> void:
	Enemies.I.paused = true; go(-40, 330); P.god = true; P.yaw = 0.6
	for k in 6: var e := Enemies.I.spawn("treant", P.global_position + Vector3(-14 + k * 3.0, 0, -15), 6.0, -1); e.def = e.def.duplicate(); e.def.ai = "none"
	for b in [["x3", "zap", "plasma", "laser"], ["hole"], ["nado", "sedan"], ["meteor", "orbital"], ["cat", "saw", "bowl", "hubcap"], ["nuke"], ["m_tox", "acid", "oil", "molotov"], ["x4", "fworks", "slash", "sign", "bees"]]:
		equip(0, b); await fight(1.5, [1.2], false); P.bot = {"x": 1}; await wait(0.3)

func _boss(id: String, times: Array, dur: float) -> void:
	for a in Geo.ARENAS: if a.boss == id: go(a.p.x, a.p.y + 26, 1.0)
	for i in 3: if Geo.HIDDEN[i].boss == id: _realm(i + 1, Vector3(Geo.HIDDEN[i].at.x, 6.0 if i == 2 else 0.0, Geo.HIDDEN[i].at.y + 26)); Weather.I.change(Geo.HIDDEN[i].b, "clear", 900.0)
	P.god = true; equip(0, ["spark", "spark"]); await wait(0.3)
	for n in Game.poi.nodes: if Game.poi.nodes[n].d.get("boss", "") == id: Enemies.I._director(); Game.poi._on_summon(1, [n])
	await wait(0.1); print("  builds: ", Game.boss.deck if Game.boss else [])
	await fight(dur, times.slice(0, 1), false); print("  fps ", Engine.get_frames_per_second(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	for k in 3:          # make it use each build in turn, whatever the dice say
		if Game.boss: Game.boss.queue.clear(); Game.boss.act_cd = Game.boss._build(k); await fight(2.6, [1.9], false)
	var h0: float = Game.boss.hpf if Game.boss else -1.0
	if Game.boss: Game.boss.hp = Game.boss.maxhp * 0.5; await fight(4.0, [3.0], false)
	var sig: String = BossDB.B[id].sig; if Game.boss: P.global_position = Game.boss.position + Vector3(6, 1, 0); Game.boss.take(1e7, 0, Vector3.ZERO, 1); await _see_off(); await wait(1.2)
	print("  signature dropped: ", Game.inv.has(sig) or Game.drops.items.any(func(o): return o.it is String and o.it == "m:" + sig))
	print("  boss ", id, " hp after fight ", snappedf(h0, 0.01), "  defeated: ", Game.bosses_down.has(id))
	await wait(3.0); print("  perk offer visible: ", Game.ui.over.visible)
func s_oldgrowth() -> void: await _boss("oldgrowth", [3.0, 5.5, 8.0], 9.0)
func s_abszero() -> void: await _boss("abszero", [3.0, 5.5, 8.0], 9.0)
func s_gridlock() -> void: await _boss("gridlock", [4.0, 6.5, 8.5], 9.0)
func s_meltdown() -> void: await _boss("meltdown", [3.0, 5.5, 8.0], 9.0)
func s_hermit() -> void: await _boss("hermit", [3.0, 5.5, 8.0], 9.0)
func s_algorithm() -> void: World.I.tod = 0.85; await _boss("algorithm", [3.0, 5.5, 8.0], 9.0)
func _cast_at(id: String, up := 18.0) -> Persona:
	## One of the cast, where they live. Guests come to you, in the first region.
	var a := Geo.arena("hoa" if Geo.GUEST.has(id) else id); var r := Geo.HIDDEN.map(func(h): return h.boss).find(id) + 1; var c: Vector3
	if r > 0: _realm(r, Vector3(Geo.HIDDEN[r - 1].at.x, 6.0 if r == 3 else 0.0, Geo.HIDDEN[r - 1].at.y + up)); c = World.I.stand(Geo.hidden(r))
	else: go(a.p.x, a.p.y + up, 1.0); c = Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y)
	Weather.I.change(a.b, "clear", 900.0); await wait(0.3); Enemies.I.spawn("boss:" + id, c, Floors.front()); await wait(0.2); return Game.boss as Persona
func s_castlook() -> void:
	## For the eye. CAST=boss types (hoa,lucia ...), LOOK=enter, bow, margins, talk, or some attacks: LOOK=order,porch. talk:margot,thea puts people there one after the other and talks to them.
	Story.wake(); P.god = true; Enemies.I.paused = true; World.I.tod = 0.42; var what := OS.get_environment("LOOK"); var id := OS.get_environment("CAST"); P.bot = {"x": 1}; Story.begin(); if OS.has_environment("RANK"): Story.put("lucia_rank", int(OS.get_environment("RANK")))
	if what == "margins":
		for k in Story.SCENES.keys().filter(func(q): return hash(q) % 3 > 0): Story.got[k] = 1
		var mu: MuseumUi = Game.ui.museum; var all := Story.got.duplicate(); Story.got.clear(); Game.ui.open_museum(); mu._go("tale"); await wait(1.0); await snap(); Story.got = all; mu._go("tale"); await wait(0.6); await snap(); mu._go("tale", "claude"); mu.scroll = 400.0; await wait(0.4); await snap(); return
	if what == "map":      # who is where, and somebody from close up
		_half_way(); await wait(3.0); for i in 14: await wait(0.25)
		Game.ui.open_map(false); await wait(0.8); var mp: MapUi = Game.ui.map; await snap(); var there: Array = mp.hots.filter(func(h): return h[1] is String and h[1].begins_with("f")).map(func(h): return h[1]); print("  on the map: ", there); if not there.is_empty(): mp.hover = there[0]; mp.kb = true; await wait(0.4); await snap()
		Game.ui.close_all(); for w in Story.page.near.keys().slice(0, 4): var s: Array = Story.page.near[w]; go(s[0] + 3.0, s[2] + 5.0); await wait(2.2); face(Vector3(s[0], s[1] + 1.4, s[2])); await wait(0.4); await snap()
		return
	if what.begins_with("talk"):      # talk:who
		go(0, 330); await wait(0.4); var at := P.global_position + Vector3(1.2, 0, -2.4)
		for w in what.get_slice(":", 1).split(","): Story.visit(w, at); await wait(0.9); face(at + Vector3(0, 1.4, 0)); await wait(0.5); await snap(); Game.poi.use(); await wait(0.9); await snap(); Story.leave(w); Game.ui.talk.hush(); await wait(0.3)
		return
	for q in id.split(","):      # several, one after the other, in one world
		Story.begin(); await _castshow(q, what); Barrage.here().wipe(); Enemies.I.clear(); Game.boss = null; Game.boss_changed.emit(); Game.ui.talk.hush(); await wait(0.5)
func _castshow(id: String, what: String) -> void:
	var l := await _cast_at(id)
	if what == "enter":
		for t in [0.5, 0.7, 0.8, 1.0, 1.2, 1.6, 1.6]: await wait(t); face(l.center() + Vector3(0, 1.0, 0)); await snap()
		return
	await wait(2.6); l.hurry(); await wait(2.2)
	if what == "bow":
		l.take(1e9, 0, Vector3.ZERO, P.pid)
		for t in [0.8, 1.2, 2.0, 2.6, 1.2, 1.5]:
			await wait(t); if is_instance_valid(l): face(l.center())
			await snap()
		return
	l.heat = 0.5; l.rush = 0.5
	for q in what.split(","):
		l._stop(); Barrage.here().wipe(); l.act_cd = 99.0; l.trick_t = 99.0; l.target = P; var s: float = l.call(("_a_" if l.has_method("_a_" + q) else "_") + q); print("  ", q, " ", s)
		for i in 4: await wait(s / 4.6); face(l.center()); await snap()
		await wait(0.8)
var nth := 0
func s_cast1() -> void: nth = 1; await s_cast()
func s_cast2() -> void: nth = 2; await s_cast()
func s_cast3() -> void: nth = 3; await s_cast()
func s_cast4() -> void: nth = 4; await s_cast()
func s_cast5() -> void: nth = 5; await s_cast()
func s_cast6() -> void: nth = 6; await s_cast()
func s_cast7() -> void: nth = 7; await s_cast()
func s_cast8() -> void: nth = 8; await s_cast()
func s_cast9() -> void: nth = 9; await s_cast()
func s_cast10() -> void: nth = 10; await s_cast()
func s_cast11() -> void: nth = 11; await s_cast()
func s_cast12() -> void: nth = 12; await s_cast()
func s_cast13() -> void: nth = 13; await s_cast()
func s_cast14() -> void: nth = 14; await s_cast()
func s_cast15() -> void: nth = 15; await s_cast()
func s_cast16() -> void: nth = 16; await s_cast()

func s_cast() -> void:
	## One of the cast from the first word to the last, and their story over many runs. CAST=boss type.
	Story.wake(); var id := OS.get_environment("CAST"); if id == "": var l := Story.CAST.keys().filter(func(k): return Geo.GUEST.has(k)); id = l[nth] if nth < l.size() else ""
	if id == "": return
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({}); Story.begin()
	var b := await _cast_at(id); check("%s is somebody" % id, b is Persona and Story.WHO.has(b.who)); if b == null: return
	if Story.BEHIND.has(id): Game.bosses_down[Story.BEHIND[id]] = true      # or she would not be here
	var w := b.who; Story.leave(w); var A := acts_of(b); check("every attack is there and has a name %s" % [A.filter(func(q): return not b.has_method("_a_" + q))], A.all(func(q): return b.has_method("_a_" + q))); await wait(2.6)
	var H: Array = b.bars(); check("a health bar for each of two phases (%d)" % H.size(), (H.size() == 2 or id == "sisters" and b.part.size() == 2) and b.bar() > 0.98); check("  with six attacks in each, no matter how early in the run", range(2).all(func(ph): b.phase = ph + 1; return b.acts().size() >= 6)); b.phase = 1
	check("as much health and blows as hard as a world boss of that level", absf(b.maxhp / (Boss.health("", b.level) * Asc.hp(true)) - 1.0) < 0.001 and is_equal_approx(b.dm, Floors.blow(b.level) * Asc.dmg())); check("  and three powers on top %s" % [b.deck], b.deck.size() == 3); check("there she is, at once", b.out and b.phase == 1); check("  with music of her own", Sfx.files(id).all(func(n): return ResourceLoader.exists("res://audio/%s.wav" % n)) and await _until(func(): return Sfx.foe_id == id, 3.0) and is_equal_approx(Sfx.foe[0].stream.get_length(), Sfx.foe[1].stream.get_length()))
	for i in range(1, H.size()):
		await _until(func(): return not b.safe() and not b.sealed(), 6.0); b.take(1e9, 0, Vector3.ZERO, P.pid); check("one blow, however hard, ends phase %d (%.2f)" % [i, b.hp / b.maxhp], absf(b.hp / b.maxhp - H[i]) < 0.01)
		check("  and the next one begins with a whole bar", await _until(func(): return b.phase == i + 1, 5.0) and b.bar() > 0.98)
	await _until(func(): return not b.safe() and not b.sealed(), 6.0); check("and you can hurt her again", not b.safe()); b.act_cd = 0.0; var from := b.position; var far := 0.0; for i in 80:
		await wait(0.1); if far > 2.5: break
		if is_instance_valid(b): far = maxf(far, from.distance_to(b.position))
	check("she does not stand around (%.0f m)" % far, far > 2.0); check("she attacks", b.last_act != "")
	b.take(b.hp - b.maxhp * 0.1, 0, Vector3.ZERO, P.pid); check("one last thing", await _until(func(): return b.last_word, 8.0)); await wait(1.0); b.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.1); if b.bow_t < 0.0: b.take(1e9, 0, Vector3.ZERO, P.pid)      # there may be two of them
	check("she does not fall", b.bow_t >= 0.0 and not b.dead)
	check("then she is gone, once", await _until(func(): return Game.boss == null, 14.0) and not Game.bosses_down.has(id) and Game.owed == 0)
	var who := "mira" if id == "sisters" else w; Game.ui.talk.hush()
	if id == "mimi": check("she comes ashore in a town", await _until(func(): return Story.page.near.has(who), 14.0))
	elif Story.BEHIND.has(id): check("she goes back to her arena", await _until(func(): return Story.page.near.has(who), 14.0)); if Story.page.near.has(who): var s: Array = Story.page.near[who]; go(s[0], s[2] + 3.0)
	if not id in ["mimi", "goldie_early"]: check("she stays, and can be talked to", await _until(func(): return Story.here.has(who), 12.0) and Story.here[who].duel == ""); if Story.here.has(who): Story.chat(who); check("  about something new", Game.ui.talk.busy() and not Story.page.get("chat_" + who, []).is_empty())
	_pages(Story.tale_of(w).id)
func s_flee() -> void:
	## Somebody you are no match for: you run, they let it be, go home and are as good as new. And the seven who walk about are where they belong, and as far as you are.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({}); Story.begin(); for b4 in Geo.ARENAS: if Geo.boss_level(b4.boss) in [0, 3]: Game.bosses_down[b4.boss] = true
	check("all of them are in the world", await _until(func(): return Story.SEAT.keys().all(func(w): return Story.page.near.has(w)), 12.0))
	for w in Story.SEAT:
		var s: Array = Story.page.near.get(w, [0.0, 0.0, 0.0, ""]); var a := Geo.arena(Story.SEAT[w]); var q := Vector3(s[0], s[1], s[2]); var d := Vector2(q.x - World.I.stand(a).x, q.z - World.I.stand(a).z).length()
		var flat := 0; for k in 16: var r := 10.0 if k % 2 else 20.0; var x := q.x + cos(k * PI / 8.0) * r; var z := q.z + sin(k * PI / 8.0) * r; flat += int(absf(World.I.height(x, z, q.y) - q.y) < r * 0.4 and not World.I.blocked(x, z, q.y))
		check("%s lives in the region of %s, %.0f m from it (%d of 16 free)" % [w, Story.SEAT[w], d, flat], World.I.biome(q.x, q.z, q.y) == a.b and d > a.r + 30.0 and flat >= 11 and str(s[3]) == w)
	var w0 := "odette"; var at := Vector3(Story.page.near[w0][0], Story.page.near[w0][1], Story.page.near[w0][2]); go(at.x, at.z + 3.0); await _until(func(): return Story.here.has(w0), 4.0); var v: Node3D = Story.here[w0]; var near := func() -> void: if is_instance_valid(v): P.global_position = v.global_position + Vector3(0, 0.3, 1.8); face(v.global_position + Vector3.UP * 1.4)
	near.call(); await wait(0.3); near.call(); check("first you talk", await _until(func(): near.call(); return str(Game.poi.near.get("text", "")).begins_with("Talk"), 3.0)); Game.poi.use(); await wait(0.3); check("  and she answers", Game.ui.talk.busy()); await snap(); Game.ui.talk.hush()
	check("then you may ask for a fight", await _until(func(): near.call(); return str(Game.poi.near.get("text", "")).begins_with("Challenge"), 3.0)); check("  and are told what to bring: %s" % Game.poi.near.get("sub"), Game.poi.near.get("sub", "") == Boss.advice(w0)); Game.poi.use(); check("  which begins", await _until(func(): return Game.boss is Persona and Game.boss.who == w0, 6.0)); if Game.boss == null: return
	var b := Game.boss as Persona; var lv := Floors.front(); check("  at the level we have come to, wherever she lives (%d and %d)" % [b.level, lv], int(b.level) == 4 and lv == 4); check("  with the health and the blows of that level (%d)" % b.maxhp, absf(b.maxhp / (Boss.health("", lv) * Asc.hp(true)) - 1.0) < 0.001 and is_equal_approx(b.dm, Floors.blow(lv) * Asc.dmg())); await wait(2.5); check("  without a speech", not Game.ui.talk.busy()); await snap()
	await _until(func(): return not b.safe(), 4.0); b.take(b.maxhp * 0.3, 0, Vector3.ZERO, P.pid); check("she is hurt", b.hpf < 0.8 or b.hp < b.maxhp * 0.8); var home := b.arena; go(home.x + b.arena_r + Persona.LET_GO - 14.0, home.z); await wait(Persona.PATIENT + 1.5); check("%.0f m away is not far enough" % P.global_position.distance_to(home), Game.boss == b and is_instance_valid(b)); check("  and you are told (%.0f m left)" % b.leash(P), b.leash(P) > 5.0 and b.leash(P) < Hud.LEASH); await snap(); go(home.x + b.arena_r + Persona.LET_GO + 14.0, home.z); await wait(0.3); check("  then it is too far", is_instance_valid(b) and b.leash(P) < 0.0); await snap(); check("you run, and she lets you", await _until(func(): return Game.boss == null, 8.0))
	check("she is back at her place", await _until(func(): return Story.page.near.has(w0) and str(Story.page.near[w0][3]) == w0, 4.0)); check("  and not beaten", not Story.beaten(w0) and Game.owed == 0)
	go(at.x, at.z + 3.0); await _until(func(): return Story.here.has(w0) and is_instance_valid(Story.here[w0]), 4.0); await wait(0.5); await _until(func(): if is_instance_valid(Story.here.get(w0)): P.global_position = Story.here[w0].global_position + Vector3(0, 0.3, 1.8); return str(Game.poi.near.get("text", "")).begins_with("Challenge"), 3.0); Game.poi.use(); await _until(func(): return Game.boss is Persona, 6.0); check("and the next fight begins with all her health", Game.boss != null and Game.boss.hp >= Game.boss.maxhp * 0.99)
func s_advice() -> void:
	## What to bring against a boss is written where you start the fight, and is true: 200 to 300 seconds for all the health it then has.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({}); Story.begin(); var poi := Game.poi; var start := P.global_position
	for up in [0, 9]:
		Game.asc = up
		for t in (Geo.ARENAS + Geo.HIDDEN).map(func(a): return a.boss) + [Geo.DAIS.boss] + Geo.GUEST.keys():
			var guest: bool = Geo.GUEST.has(t); var lv := float(Floors.front()); var l := Boss.wants(t); var says := Boss.advice(t)
			Enemies.I.spawn("boss:" + t, start, lv); var b := Enemies.I.boss; check("%s at ascension %d: %s (%s HP)" % [t, up, says, Kit.num(b.maxhp)], absf(b.maxhp / 300.0 / l[0] - 1.0) < 0.001 and absf(b.maxhp / 200.0 / l[1] - 1.0) < 0.001)
			Enemies.I.clear(); Game.boss = null; Enemies.I.boss = null; await get_tree().process_frame
	Game.asc = 0; Story.recall({}); Story.begin(); Game.ui.hud.ban = {}
	var at := func(t: String) -> void: for n in poi.nodes: if poi.nodes[n].d.get("boss", "") == t and poi.nodes[n].d.t == "beacon": P.global_position = poi.nodes[n].d.p + Vector3(0, 0.5, 3); P.velocity = Vector3.ZERO
	at.call("hoa"); await wait(0.5); check("it stands below the button: %s / %s" % [poi.near.get("text"), poi.near.get("sub")], poi.near.get("sub", "") == Boss.advice("hoa")); await snap()
	Game.bosses_down["hoa"] = true; await wait(0.3); check("but not once it is beaten", poi.near.has("text") and not poi.near.has("sub")); Game.bosses_down.erase("hoa")
	at.call("algorithm"); await wait(0.5); check("nor while nobody can fight it: %s" % poi.near.get("text"), Game.boss_locked("algorithm") and poi.near.has("text") and not poi.near.has("sub"))
	for n in poi.nodes: if poi.nodes[n].d.t == "arcade": P.global_position = poi.nodes[n].d.p + Vector3(0, 0.5, 2); break
	await wait(0.5); check("an arcade says its level: %s" % poi.near.get("text"), str(poi.near.get("text", "")).contains(Loc.f("Level {0}", [Floors.lv(World.I.biome(P.global_position.x, P.global_position.z, P.global_position.y)) + 1]))); await snap()
func s_spoils() -> void:
	## Whoever is beaten leaves something behind: modules on the ground, coins, and what only they have.
	Story.wake(); P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Loot.sig_chance = 1.0; Story.begin(); var poor := []
	for id in Story.CAST:
		var b := await _cast_at(id); if b == null: check("%s is there" % id, false); continue
		Game.drops.clear(); var had: int = Game.gold; await _see_off(); await wait(1.6); var l: Array = Game.drops.items.map(func(o): return str(o.it)); var coins: int = Game.gold + Game.drops.loose() - had; var sig: String = BossDB.B[id].sig if BossDB.B.has(id) else ""
		print("  ", id, " ", coins, " ", l); if coins <= 0 or l.is_empty() and not Geo.GUEST.has(id) or sig != "" and not l.any(func(q): return q == "m:" + sig): poor.append(id)
		Game.owed = 0; Game.ui.over.visible = false; Game.ui.close_all(); Enemies.I.clear(); Game.boss = null
	check("everybody leaves something behind %s" % [poor], poor.is_empty())
func acts_of(b: Boss) -> Array:
	var was := b.phase; var l := []; for ph in 2: b.phase = ph + 1; l.append_array(b.acts())
	b.phase = was; return l
func _pages(f: String) -> void:
	## A run after another: nothing comes before what it needs, and in the end everything has been heard.
	var mine := Story.SCENES.keys().filter(func(k): return Story.ARC[k] == f); var places := {}; for k in mine: places[Story.SCENES[k].at] = 1
	if "lax" in Story.tale(f): Story.tale(f).lax = true
	var known := {}; for k in mine: for q in Story.SCENES[k].get("need", []): if Story.ARC[q] != f: known[q] = 1      # what others have to tell first
	var heard := {}; Story.got = known.duplicate(); var early := []; var home := [-1]; var folk: Array = Story.WHO.keys().filter(func(w): return Story.tale_of(w).id == f); var told := {}
	for w in folk: for q in ["talk", "door", "dare", "bow"]: told[w + "." + q] = 1; told[Story.tale_of(w).place(w, q)] = 1      # where somebody has to ask them
	var hear := func(k: String, i: int) -> void:
		if not Story.SCENES[k].get("need", []).all(func(q): return heard.has(q) or known.has(q)): early.append(k)
		heard[k] = 1; Story.got[k] = 1; if Story.ENDS.get(f, "") == k: Story.page.now[f] = true; if home[0] < 0: home[0] = i + 1
	Game.bosses_down = {}
	for i in 60:
		Story.begin()
		for turn in 8 if f == "lucia" else 2:      # she is promoted three times a run
			var won := turn % 2 == 1; if f == "lucia": Story.put("lucia_rank", turn / 2 + 1); Story.put("beat_lucia", 0)
			for at in places.keys(): var k := Story.pick(at) if not Story.said(at) and (not told.has(at) or at.ends_with(".door")) else ""; if k != "": Story.page.said[at] = k; hear.call(k, i)
			for w in folk:
				if won: Story.put("beat_" + w, 1); if w in ["mira", "noor"]: Story.put("beat_sisters", 1)
				var had: Array = Story.page.get_or_add("chat_" + w, []); for q in 6: var k := Story.topic(w, had); if k != "": had.append(k); hear.call(k, i)
	check("nothing comes before what it needs %s" % [early], early.is_empty()); check("everything can be found (%d of %d) %s" % [heard.size(), mine.size(), mine.filter(func(k): return not heard.has(k))], heard.size() == mine.size())
	if "lax" in Story.tale(f): Story.tale(f).lax = false
	if Story.ENDS.has(f) and f != "claude": check("their story comes home in run %d" % home[0], home[0] >= 2 and home[0] <= 10)      # hers when those of three others have
	var long := mine.filter(func(k): return Story.SCENES[k].say.size() > 3 or Story.SCENES[k].say.any(func(l): return l[1].length() > 78)); check("nobody makes a speech %s" % [long], long.is_empty()); check("everybody in it is known", mine.all(func(k): return Story.SCENES[k].say.all(func(l): return Story.WHO.has(l[0]))) and places.keys().all(func(q): return Story.PLACE.has(q)))
	Story.got = {}; Story.begin()
func s_casthost() -> void:
	## Pairs with s_castjoin: somebody of the cast in company. CAST=boss type.
	Story.wake(); var id := OS.get_environment("CAST"); if id == "": id = "margot"
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); Story.begin(); await _until(func(): return Net.room != ""); print("  room ", Net.room, " ", Net.online); _signal(Net.room); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); await wait(2.0)
	Enemies.I.spawn("boss:" + id, P.global_position + Vector3(0, 0, -16), 0.0); await wait(3.0); var b := Game.boss as Persona
	check("she begins", await _until(func(): return not b.safe(), 8.0)); check("  with twice the health for two (%.2f)" % (b.maxhp / Boss.health("", b.level)), absf(b.maxhp / (Boss.health("", b.level) * Asc.hp(true)) - 2.0) < 0.01); b.hp = b.maxhp * 0.6; await wait(12.0); check("she attacks", b.last_act != ""); b.last_word = true; b.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.5); if b.bow_t < 0.0: b.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.3)      # there may be two of them
	check("she says goodbye", b.bow_t >= 0.0)
	check("then she is gone", await _until(func(): return Game.boss == null, 14.0)); check("the friend leaves", await _until(func(): return Game.puppets.is_empty(), 25.0))
func s_castjoin() -> void:
	Story.wake(); await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	print("  in ", Net.room, " ", Net.online, " ", Net.is_host); P = Game.player; P.god = true; P.bot = {"x": false}; go(0, 330); check("she is here too", await _until(func(): return Game.boss is Persona, 20.0)); var b := Game.boss as Persona; check("she steps out", await _until(func(): return is_instance_valid(b) and b.out and b.doll.visible, 12.0)); await wait(1.0)
	var from := b.global_position; check("she moves here as well", await _until(func(): return is_instance_valid(b) and b.global_position.distance_to(from) > 3.0, 15.0)); check("and says goodbye", await _until(func(): return is_instance_valid(b) and b.bow_t >= 0.0, 30.0)); check("then she is gone", await _until(func(): return Game.boss == null, 14.0)); await wait(1.0)
func s_castdance() -> void:
	## How hard their attacks are to dodge. CAST=boss type, DANCE_LEVEL as in _dance.
	Story.wake(); await _dance(Boss.ACTS.keys().find(OS.get_environment("CAST")))
func s_story() -> void:
	## The page, the save and the messages; and all the stories of the cast.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({"got": {"m_light": 2.0, "nonsense": 1.0, "b_fine": "x"}, "n": {"margot": 1.0}}); check("nonsense is not kept", Story.got == {"m_light": 2} and Story.n == {"margot": 1})
	Story.begin(); Story.put("test", 3); Story.visit("margot", P.global_position + Vector3(2, 0, -1)); await wait(1.2); check("somebody stands around", Story.here.has("margot") and is_instance_valid(Story.here.margot)); check("  and can be talked to", await _until(func(): return Game.poi.near.get("talk", "") == "margot", 3.0)); Game.poi.use(); check("  and says something", Game.ui.talk.busy())
	var st: Dictionary = JSON.parse_string(JSON.stringify(Game._state().story)); Story.begin(); check("a new page is empty", Story.here.is_empty() and Story.x("test") == 0); Story.open(st); await wait(0.8); check("a save remembers it", Story.x("test") == 3 and Story.here.has("margot")); Story.leave("margot"); await wait(0.8); check("and she leaves", Story.here.is_empty())
	Story.open({"said": {"margot.door": "nope", "x": "m_light"}, "x": {"a": {"b": 1}}, "near": {"margot": 3, "nobody": [0, 0, 0, ""]}}); check("nonsense from others is dropped", Story.page.said.is_empty() and Story.page.x.is_empty() and Story.page.near.is_empty())
	Story.begin(); Story.page.now["street"] = true; Game.bosses_down["hoa"] = true; await wait(1.2); check("no car yet, she wants a word with you first", not is_instance_valid(Story.tale("street").street)); Story.put("beat_margot", 1); check("the car is in the driveway", await _until(func(): return is_instance_valid(Story.tale("street").street), 3.0)); P.global_position = Story.tale("street").street.people.thea.global_position + Vector3(0, 0.3, 1.5); await wait(0.4); Game.ui.talk.hush(); check("you can talk to her", Game.poi.near.get("talk", "") == "thea"); Game.poi.use(); check("  and she answers", Game.ui.talk.busy())
	Game.bosses_down.erase("hoa"); Story.recall({}); Story.begin(); check("a friend who is further does not end it for you", Story.pick("thea.talk", [{}, {"t_name": 1, "m_unkind": 1, "j_row": 1, "c_home": 1}]) != "c_home"); Story.play("c_home"); check("  and what you see of theirs is not yours yet", not Story.got.has("c_home"))
	Story.got = {"c_home": 1}; for k in Story.AT["thea.talk"]: Story.got[k] = 1
	check("she comes home once", Story.pick("thea.talk") != "c_home"); Story.recall({}); Story.begin(); go(Geo.arena("gridlock").p.x + 90.0, Geo.arena("gridlock").p.y)
	for i in 8: Story.quiet = 400.0; P.fire_t = 9.0; P.hurt_t = 9.0; Game.ui.talk.hush(); await wait(0.5)
	check("nobody says anything out of nowhere %s" % [Story.page.said.keys()], Story.page.said.keys().all(func(k): return k.begins_with("hand.")) and (not Game.ui.talk.busy() or Game.ui.talk.line.is_empty() or Game.ui.talk.line[0] == "hand"))
	Story.begin(); var jam := _someone("gridlock"); jam.arena = P.global_position; jam.add_child(jam.root); add_child(jam); Story.fell(jam); jam.queue_free(); check("somebody has left the radio on", await _until(func(): return Story.here.has("thea"), 6.0)); if Story.here.has("thea"): P.global_position = Story.here.thea.global_position + Vector3(0, 0.3, 1.6); check("  and it can be answered", await _until(func(): return Game.poi.near.get("talk", "") == "thea", 3.0) and "radio" in str(Game.poi.near.text)); Game.poi.use(); check("  there she is", Game.ui.talk.busy())
	var all := {}; for k in Story.AT["thea.talk"]: all[k] = 1
	var less := all.duplicate(); less.erase("t_cake"); check("two in a room: what one of them has not heard", Story.pick("thea.talk", [less, all]) == "t_cake")
	for t in Story.tales: print("  -- ", t.id); _pages(t.id)
	var twice := {}; for t in Story.tales: for k in (t.get_script() as GDScript).get_script_constant_map().get("SCENES", {}): twice[k] = twice.get(k, 0) + 1
	check("no two scenes have the same name %s" % [twice.keys().filter(func(k): return twice[k] > 1)], twice.values().all(func(q): return q == 1)); print("  %d scenes by %d people" % [Story.SCENES.size(), Story.WHO.size()])
func _asks(w: String, t := "") -> bool:
	## Talks to somebody first, and then challenges them. True when the fight is on.
	var near := func(k: String) -> bool:
		if is_instance_valid(Story.here.get(w)): P.global_position = Story.here[w].global_position + Vector3(0, 0.3, 1.7)
		return str(Game.poi.near.get("text", "")).begins_with(k)
	check("%s waits until you ask" % w, await _until(func(): return near.call("Talk"), 4.0) and Game.boss == null); if str(Game.poi.near.get("text", "")) == "" or Game.poi.near.get("talk", "") != w: print("  instead: %s, %s at %s, me at %s" % [Game.poi.near, w, Story.here[w].global_position if Story.here.has(w) else "nowhere", P.global_position])
	if not Story.here.has(w): return false
	face(Story.here[w].global_position + Vector3.UP * 1.4); await wait(0.2); near.call("Talk"); Game.poi.use(); await wait(0.3); check("  then there is an answer", Game.ui.talk.busy()); await snap(); Game.ui.talk.hush()
	check("  and a fight for whoever wants one", await _until(func(): return near.call("Challenge"), 3.0)); Game.poi.use(); return await _until(func(): return Game.boss is Persona and Game.boss.type == (t if t != "" else w), 8.0)
func s_swing() -> void:
	## Swings and shots leave whoever they hit where they are, except for blasts and those that say they send you flying. And what Vampire Hours gives back, up close and from afar.
	await _perk_stage(); var far := {}
	for q in [["jab"], ["pan"], ["axe"], ["bat"], ["kb", "jab"], ["spark"], ["buck"], ["cannon"], ["sign"], ["kb", "spark"], ["heavy", "nail"], ["water"], ["blower"], ["broom"], ["rocket"], ["boom"], ["shake40"]]:
		own([]); equip(0, q, {"spread": 0.0}); await wait(0.2); var e := mob("thug", Vector3(0, 0, -2.6), 1e6); e.def = e.def.merged({"sp": 0.0}, true); e.idle_t = 99.0; await wait(0.3); var z := e.position; face(e.center()); await get_tree().physics_frame
		Game.powers[0].wait_cast = 0.0; Game.powers[0].wait_rech = 0.0; var h := e.hp; P._fire(0, Game.powers[0], 0); await wait(0.7 if q != ["shake40"] else 1.7); var k: String = "+".join(q); far[k] = e.position.distance_to(z); check("%s hits, %.2f m" % [k, far[k]], e.hp < h)
	check("a swing pushes nobody", far.jab < 0.1 and far.pan < 0.1 and far.axe < 0.1); check("but the bat does, and a module that says so, and the last handshake", far.bat > 1.0 and far["kb+jab"] > 0.3 and far.shake40 > 0.3)
	check("neither does a shot, however heavy", ["spark", "buck", "cannon", "sign"].all(func(k): return far[k] < 0.1)); check("unless a modifier or its text says so", ["kb+spark", "heavy+nail", "water", "blower", "broom"].all(func(k): return far[k] > 0.3)); check("and a blast throws them", far.rocket > 0.3 and far.boom > 0.3)
	var heals := func(id: String) -> float:
		own([]); var e := mob("thug", Vector3(0, 0, -3), 1e9); P.god = false; P.max_hp = 1000.0; P.hp = 1.0; P.leech_left = 100.0; P.leech_more = 100.0; Combat.I._by = id
		Combat.I.raw_damage(e, 1e6, 0, Vector3.ZERO, e.center(), Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, -9.0], true, P), 0.0, 0, 0.03, {"night": 2.0, "steal": 0.03}); Combat.I._by = ""; var got := P.hp - 1.0; P.god = true; Enemies.I.clear(); return got
	var near: float = heals.call("jab"); var away: float = heals.call("spark"); check("Vampire Hours: %d of 1000 HP at once with a swing, %d with a shot" % [near, away], absf(near - 200.0) < 1.0 and absf(away - 100.0) < 1.0)
func s_catchup() -> void:
	## No region is further behind you than three levels. Bosses, shops and prices stay as they were, and whoever can be challenged is always at your level.
	await _perk_stage(); Game.bosses_down.clear(); var E := Enemies.I
	var of := func(l: int) -> Dictionary: return Geo.ARENAS.filter(func(a): return Geo.boss_level(a.boss) == l)[0]
	var at := func(l: int) -> Vector3: var a: Dictionary = of.call(l); return Vector3(a.p.x, 0.0, a.p.y)
	var levels := func() -> Array: return range(Geo.MAIN).map(func(l): return Floors.wild(of.call(l).b) + 1)
	var shop: Array = range(Geo.MAIN).map(func(l): return Floors.pay(of.call(l).b))
	var fell := func(l: int) -> void: Game.bosses_down[of.call(l).boss] = true; await wait(0.2)
	await wait(0.2); check("at first every region has its own level", levels.call() == range(1, 12) and Floors.front() == 0); var thug: Enemy = mob("thug", Vector3(0, 0, -9)); var weak := thug.maxhp; E.clear()
	for l in 3: await fell.call(l)
	check("nothing changes until level 4 is beaten", levels.call() == range(1, 12) and Floors.front() == 3); var before := E.level_at(at.call(0)); await fell.call(3); check("then the first region is at level 2 %s" % [levels.call()], levels.call() == [2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11] and Floors.front() == 4)
	var now := E.level_at(at.call(0)); var second := E.level_at(at.call(1)); check("  its monsters are as strong as those of the second (%.2f, it was %.2f)" % [now, before], absf(now - second) < 0.05 and now > before + 0.5); var e: Enemy = E.spawn("thug", P.global_position + Vector3(0, 0, -9), now); check("  and really have more health (%d, it was %d)" % [e.maxhp, weak], e.maxhp > weak * 3.0); E.clear()
	check("  a boss keeps its level", range(Geo.MAIN).all(func(l): return Geo.boss_level(of.call(l).boss) == l)); check("  and so do the shops", range(Geo.MAIN).map(func(l): return Floors.pay(of.call(l).b)) == shop); check("  and everybody you can challenge is at level 5", Geo.GUEST.keys().all(func(g): return Geo.boss_level(g) == 4))
	await fell.call(6); check("whoever goes ahead takes the others along %s" % [levels.call()], levels.call() == [5, 5, 5, 5, 5, 6, 7, 8, 9, 10, 11] and Floors.front() == 7)
	for l in Geo.MAIN: await fell.call(l)
	check("the city down: nothing below level 9 %s" % [levels.call()], levels.call().min() == 9 and Floors.front() == 11); Game.bosses_down[Geo.HIDDEN[0].boss] = true; await wait(0.2); check("a hidden boss: nobody below 11, and duels at 14", levels.call().min() == 11 and Floors.front() == 13); Game.bosses_down[Geo.DAIS.boss] = true; await wait(0.2); check("  which is the end of it", Floors.front() == 13)
	Floors.plus = 1; Game.bosses_down.clear(); await wait(0.2); check("in NG+1 it begins anew, ten levels up", Floors.front() == 10 and Floors.wild(Geo.B.PLAINS) == 10); Floors.plus = 0; Game.bosses_down.clear(); await wait(0.2); check("and a new world is like the first", Floors.front() == 0)
func s_roads() -> void:
	## Those two of the cast who come to you: LUCIA after every few bosses, a little higher up each time, and NICO, who runs past and has to be caught.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({}); Story.begin(); go(0, 330); await wait(0.3); var lu: Tale = Story.tale("lucia"); var ni: Tale = Story.tale("nico"); var fake := func(t: String) -> Boss: var b := Boss.new(); b.type = t; b.add_child(b.root); add_child(b); b.global_position = P.global_position + Vector3(0, 0, -6); return b
	var order := Geo.ARENAS.map(func(a): return a.boss); var seen := []; var titles := []
	for i in 10:
		var b: Boss = fake.call(order[i]); Story.fell(b); b.queue_free(); await wait(0.1); lu.wait = minf(lu.wait, 0.5); await wait(1.7); Game.ui.talk.hush()
		if not Story.here.has("lucia"): continue
		seen.append(i + 1); titles.append(Story.WHO.lucia.title); if i != 3: Story.leave("lucia"); await wait(0.7); continue
		check("  and there is a duel", await _asks("lucia")); if Game.boss == null: return
		await wait(3.2); check("  by a team lead: %s, %d attacks" % [Game.boss.title(), Game.boss.acts().size()], Game.boss.n == 2 and Game.boss.acts().size() >= 6); var down := Game.bosses_down.size(); Enemies.I.despawn(Game.boss); check("if she wins she is there again", await _until(func(): return Story.here.has("lucia"), 4.0) and Game.bosses_down.size() == down); Story.leave("lucia"); await wait(0.7)
	check("four times, after %s: %s" % [seen, titles], seen == [2, 4, 6, 9] and titles[-1].contains("VICE")); var b2: Boss = fake.call("terms"); Story.fell(b2); b2.queue_free(); await wait(0.2); check("and never more", lu.rank() == 4)
	Story.got = {"lu_yours": 1, "lu3_quiet": 1}; check("the last one tells you", Story.pick("lucia.bow4") == lu.get_script().get_script_constant_map().END); Story.begin(); Story.page.after["lucia"] = true; await wait(0.6); check("then she is only Lucia", Story.WHO.lucia.title == "LUCIA" and lu.place("lucia", "bow") == "lucia.bow"); Story.visit("lucia", P.global_position + Vector3(1.4, 0, 0)); await wait(1.0); var there := Game.drops.items.size(); check("  who is glad to see you", Game.poi.near.get("talk", "") == "lucia"); Game.poi.use(); await wait(0.4); check("  and has something for you, once", Game.drops.items.size() == there + 1); var g0 := Game.gold; lu.talk("lucia"); await wait(0.3); check("    really", Game.gold == g0)
	Story.begin(); var t0 := Time.get_ticks_msec(); var good := 0; var far := 0.0; var l := WorldGen._edges(); for e in l: var w: PackedVector2Array = ni.trace(e[0], e[1]); good += int(not w.is_empty()); for q in w: far = maxf(far, World.I.data.road(q.x, q.y))
	check("he knows the roads (%d of %d, never more than %.0f m beside one, %.0f ms each)" % [good, l.size(), far, (Time.get_ticks_msec() - t0) / float(l.size())], good >= l.size() - 2)
	var rd: PackedVector2Array = ni.trace(l[0][0], l[0][1]); var mid := rd[rd.size() / 2]; go(mid.x + 5.0, mid.y); await wait(0.4); Game.ui.talk.hush(); Story.quiet = 20.0; P.fire_t = 9.0; P.hurt_t = 9.0; ni.next = 0.0; check("he comes past", await _until(func(): return is_instance_valid(ni.run), 4.0)); if not is_instance_valid(ni.run): return
	var on: Vector2 = ni.run.way[mini(7, ni.run.way.size() - 1)]; go(on.x + 4.0, on.y)      # he may have taken another road than the one I stood on
	var near := [999.0]; await _until(func(): if is_instance_valid(ni.run): near[0] = minf(near[0], ni.run.global_position.distance_to(P.global_position)); return near[0] < 12.0, 22.0); await snap(); check("  close enough to be seen (%.0f m)" % near[0], near[0] < 14.0); P.global_position = ni.run.global_position + Vector3(1.5, 0.3, 0); check("  and can be caught", await _until(func(): if is_instance_valid(ni.run): P.global_position = ni.run.global_position + Vector3(1.5, 0.3, 0); return Game.poi.near.has("nico"), 3.0)); Game.poi.use(); await wait(0.2); check("  he stops", not is_instance_valid(ni.run)); await snap(); check("  and there is a duel, if you like", await _asks("nico")); if Game.boss == null: return
	await wait(4.2); var had := Game.drops.items.size(); Game.boss.rest_t = 0.0; await _see_off(); check("  he drops the parcel and runs", await _until(func(): return Game.boss == null, 16.0) and Game.drops.items.size() > had and Story.x("nico_beat") == 1)
	go(Geo.TOWNS[1].p.x + 4.0, Geo.TOWNS[1].p.y + 6.0); check("and then he is in town", await _until(func(): return Story.here.has("nico"), 5.0)); if not Story.here.has("nico"): return
	P.global_position = Story.here.nico.global_position + Vector3(0, 0.3, 1.5); face(Story.here.nico.global_position + Vector3.UP * 1.4); check("  to talk to", await _until(func(): return Game.poi.near.get("talk", "") == "nico", 3.0)); Game.poi.use(); await wait(0.6); check("  about somebody else %s" % [Story.got.keys()], Story.got.keys().any(func(k): return k.begins_with("ni_"))); await snap()
	go(0, 330); check("and not there for nobody", await _until(func(): return not Story.here.has("nico") or Story.here.nico.global_position.distance_to(P.global_position) < 200.0, 5.0)); print("  %s" % [Story.page.near])
func s_pitch() -> void:
	## GOLDIE by the road: she is there, she fights, she runs and loses coins. And who turns up again after a boss: ROXY with a machine, GOLDIE with her dragon.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({}); Story.begin(); var q := Vector2.INF
	for i in 4000: var w := Vector2(randf_range(-300, 100), randf_range(350, 700)); if World.I.on_road(w.x, w.y) and World.I.on_road(w.x, w.y - 9.0) and not Enemies.I.in_town(Vector3(w.x, World.I.height(w.x, w.y), w.y)): q = w; break
	go(q.x, q.y); await wait(0.5); var calm := func() -> void: Game.ui.talk.hush(); Story.quiet = 99.0; P.fire_t = 9.0; P.hurt_t = 9.0
	calm.call(); await wait(1.2); check("nobody pitches before the first boss", not Story.here.has("goldie_early")); Game.bosses_down["hoa"] = true; calm.call(); check("then she stands by the road", await _until(func(): calm.call(); return Story.here.has("goldie_early"), 8.0)); if not Story.here.has("goldie_early"): return
	var at: Vector3 = Story.here.goldie_early.global_position; check("  %.0f m ahead" % at.distance_to(P.global_position), at.distance_to(P.global_position) < 60.0); check("  and there is a duel", await _asks("goldie_early")); if Game.boss == null: return
	var b := Game.boss; var whole := Boss.health("", float(Geo.boss_level(b.type))); check("  as tough as any boss here (%.2f)" % (b.maxhp / whole), absf(b.maxhp / whole - 1.0) < 0.01); await wait(4.0); b.rest_t = 0.0; var gold := Game.gold; await _see_off()
	check("she runs", await _until(func(): return Game.boss == null, 8.0)); await wait(0.5); await snap(); check("  and is no world boss, but remembers it", not Game.bosses_down.has("goldie_early") and Story.x("goldie_no") == 1); check("  and lost %d coins on the way" % (Game.gold - gold), Game.gold > gold); calm.call(); await wait(1.5); check("she does not ask twice", not Story.here.has("goldie_early"))
	await _behind("goldie")
func _behind(w: String) -> void:
	## Whoever was a part of a boss waits where it stood, once it has fallen, and nothing happens until you ask.
	var type: String = Story.BEHIND[w]; var r := Geo.HIDDEN.map(func(h): return h.boss).find(type) + 1; var mid := World.I.stand(Geo.arena(type)); if r == 0: go(mid.x, mid.z + 14.0); await wait(0.4)
	check("%s is nowhere before %s has fallen" % [w, type], not Story.page.near.has(w)); var b := _someone(type); b.arena = mid; b.add_child(b.root); add_child(b); Game.bosses_down[type] = true; Story.fell(b); b.queue_free()
	check("  then she waits in the arena", await _until(func(): return Story.page.near.has(w), 12.0)); if not Story.page.near.has(w): return
	var s: Array = Story.page.near[w]; var q := Vector3(s[0], s[1], s[2]); check("  close to the middle (%.0f m), ready for a duel" % q.distance_to(mid), q.distance_to(mid) < 22.0 and str(s[3]) == w); await wait(4.0); check("  and does not begin one", Game.boss == null)
	if r > 0: return
	go(q.x, q.z + 3.0); await _until(func(): return Story.here.has(w), 4.0); check("  you can", await _asks(w)); if Game.boss == null: return
	var p := Game.boss as Persona; check("  one level above it (%d)" % p.level, absf(p.level - Geo.boss_level(type) - 1.0) < 0.01 and Geo.boss_level(w) == int(p.level)); check("  in the same circle", p.arena.distance_to(mid) < 1.0 and is_equal_approx(p.arena_r, Geo.arena(type).r)); Enemies.I.despawn(p); check("whoever loses may ask again", await _until(func(): return Story.page.near.has(w) and str(Story.page.near[w][3]) == w, 5.0) and not Story.beaten(w))
	Story.put("beat_" + w, 1); Story.leave(w); await _until(func(): return Story.page.near.has(w), 5.0); check("once beaten she only talks", Story.page.near.has(w) and str(Story.page.near[w][3]) == "")
func s_behind() -> void: await _all_behind(["margot", "mira", "noor"])
func s_behind2() -> void: await _all_behind(["goldie", "valentina", "mimi"])
func _all_behind(l: Array) -> void:
	P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}; Story.recall({})
	for w in l: Game.bosses_down.clear(); Story.begin(); Game.ui.talk.hush(); await wait(0.6); await _behind(w)
	Game.bosses_down.clear()

func _r() -> int:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--r="): return int(a.trim_prefix("--r="))
	return 1
var way := 0
func s_ways() -> void:
	## All the ways in and out, one after the other.
	for r in [2, 5, 6, 8]: way = r; await s_realmways()
func s_realmways() -> void:
	## In and out of the hidden places on foot, by water and by air. --r=1 flying up, 2 ways in and out, 3 air and respawn, 4 the weather that brings monsters back.
	Enemies.I.paused = true; for b in [Geo.B.PLAINS, Geo.B.CLOUD, Geo.B.CAVE, Geo.B.DEEP, Geo.B.LAVA]: Weather.I.change(b, "clear", 900.0)
	match way if way > 0 else _r():
		1:
			for q in [[["rc_up", "rc_up", "nail"], "talent"], [["rc_up", "rc_up", "rc_up", "nail"], "legend"]]:
				P.god = true; go(0, 60); own([]); var rar: int = {"talent": 2, "legend": 4}[q[1]]; var pot: Dictionary = Mods.pot_base(0, rar); equip(0, q[0], {}); Game.powers[0].pot.merge(pot, true); Game.touch(); print("  ", q[1], " ", Game.powers[0].pot)
				P.global_position = Vector3(46, 14, 6); P.yaw = PI / 2; P.pitch = -1.45; await wait(0.3); P.bot = {"fire0": true, "jump": true}; var top := 0.0; var t := 0.0; step_max = 0.0
				while t < 16.0 and P.global_position.y < Geo.REALMS[1].y + 52.0: await wait(0.1); t += 0.1; top = maxf(top, P.global_position.y)
				print("  ", q[1], ": ", int(top), " m after ", snappedf(t, 0.1), " s, in the sky: ", Geo.where(P.global_position) == 1); P.bot = {"fire0": true, "jump": true, "fwd": true, KEY_W: true}; t = 0.0
				while t < 5.0 and P.global_position.x > 12.0: await wait(0.05); t += 0.05
				P.bot = {"x": 1}; await _until(func(): return P.is_on_floor(), 8.0); check("standing on the first island (%s), without a jump on the way (%.1f m at once)" % [P.global_position.snapped(Vector3.ONE), step_max], P.is_on_floor() and Geo.where(P.global_position) == 1 and step_max < 3.0); await snap()
		2:
			P.god = true; var g: Vector3 = Geo.REALMS[2].gate; go(g.x - 27.0, g.z - 6.0); P.yaw = -PI / 2; P.pitch = -0.25; await wait(0.8); await snap(); step_max = 0.0; P.bot = {KEY_W: true, "fwd": true, "jump": true}; var low := 0.0
			check("you walk in", await _until(func(): return P.global_position.y < g.y - 9.0 and Geo.pit(P.global_position.x, P.global_position.z) < Geo.PIT, 9.0)); await snap(); P.bot = {"x": 1}; check("and fall into the cave", await _until(func(): return P.is_on_floor(), 9.0) and Geo.where(P.global_position) == 2); low = P.global_position.y; await wait(0.6); await snap()
			P.pitch = 1.2; await wait(0.5); await snap(); P.pitch = -0.1; var l := Realms.lift(); face(Vector3(l.x, low + 1.5, l.y)); await wait(0.2); await snap(); P.bot = {KEY_W: true, "fwd": true}; check("hot air takes you up from %d m" % low, await _until(func(): var o := Vector2(P.global_position.x, P.global_position.z) - l; face(Vector3(l.x, P.global_position.y + 1.7, l.y)); return o.length() < 2.4 and P.velocity.y > 10.0, 9.0)); P.bot = {"x": 1}
			check("and out", await _until(func(): return P.global_position.y > g.y, 9.0)); await wait(0.4); await snap(); await _until(func(): return P.is_on_floor(), 6.0); await wait(0.5); var away := Vector2(P.global_position.x - g.x, P.global_position.z - g.z).length(); check("to stand beside the pit, %.1f m from its middle, having moved %.1f m at once at most" % [away, step_max], P.is_on_floor() and away > Geo.PIT and P.global_position.y > g.y - 6.0 and step_max < 3.0); await snap()
		7:      # through the roof of a cave, and through its walls
			P.god = true; _realm(2); await wait(0.3); var bad := 0; var n := 0; var out := 0; var tries := 0; var R := RandomNumberGenerator.new(); R.seed = 5
			while n < 260 and tries < 9000:
				tries += 1; var q := Realms.spot(2, Vector3(R.randf_range(-230, 230), 0.1, R.randf_range(-230, 230))); if not Realms.inside(q) or World.I.roof(q.x, q.z, q.y) > 1e6: continue
				n += 1; P.global_position = q; P.teleport(Vector3(q.x, World.I.roof(q.x, q.z, q.y) - 0.6, q.z), true); if not Realms.inside(P.global_position) or P.global_position.y + 1.8 > World.I.roof(q.x, q.z, q.y): bad += 1
				P.global_position = q + Vector3(0, minf(R.randf_range(0, 6), World.I.roof(q.x, q.z, q.y) - q.y - 2.0), 0); var a := R.randf() * TAU; var b := P.fx.blink_to(Vector3(cos(a), 0, sin(a))); if b != Vector3.INF and not Realms.inside(b): out += 1
			check("%d teleports into the ceiling stay below it (%d wrong)" % [n, bad], n > 200 and bad == 0); check("%d dashes through walls stay in the caves (%d wrong)" % [n, out], out == 0);
		5:
			P.god = true; var g: Vector3 = Geo.REALMS[3].gate; P.global_position = Vector3(g.x + 24, -0.8, g.z); P.velocity = Vector3.ZERO; P.pitch = -0.1; World.I.stream_props(P.global_position); await wait(0.3); step_max = 0.0; for k in 8: await wait(0.4); print("  ", snappedf(Vector2(P.global_position.x - g.x, P.global_position.z - g.z).length(), 0.1), " swim ", P.swim, " v ", P.velocity.snapped(Vector3.ONE * 0.1)); await snap()
			check("the whirlpool pulls you down", await _until(func(): return Geo.where(P.global_position) == 3 and P.global_position.y < -14.0, 12.0)); await wait(0.6); check("swimming down there", P.swim and P.dive); await snap(); P.yaw = _seaward(); P.pitch = 0.9; await wait(0.3); await snap()
			P.pitch = 0.0; P.bot = {KEY_W: true, "fwd": true}; await wait(1.6); P.pitch = 1.3; check("up is the surface", await _until(func(): return P.global_position.y > -1.8 and not P.dive, 12.0)); P.pitch = 0.0; P.bot = {"x": 1}; await wait(1.5); check("where you float (%.1f)" % P.global_position.y, P.swim and not P.dive and absf(P.global_position.y + 1.1) < 0.4 and step_max < 3.0); await snap()
			P.pitch = -1.0; P.bot = {KEY_W: true, "fwd": true}; check("look down and swim, and you dive", await _until(func(): return P.global_position.y < -10.0, 6.0) and P.dive); P.bot = {"x": 1}; var c: Vector2 = Geo.REALMS[3].c; P.pitch = 0.0; var rim := c + Geo.turn(Vector2(0, -200)); P.global_position = Vector3(rim.x, -30, rim.y); P.yaw = _seaward(); P.bot = {KEY_W: true, "fwd": true, "jump": true}; await wait(4.0); check("past the rim you come up (%s)" % P.global_position.snapped(Vector3.ONE), P.swim and Vector2(P.global_position.x, P.global_position.z).distance_to(c) < Geo.DEEP_R + 1.0); P.bot = {"x": 1}
			for k in 12:      # in and out of the disc on the surface, along the edge of the map: nobody is thrown about
				var a := k * TAU / 12; var q := c + Vector2.from_angle(a) * (Geo.DEEP_R + 4.0); if World.I.ground(q.x, q.y) > -3.0: continue
				P.global_position = Vector3(q.x, -1.0, q.y); P.velocity = Vector3.ZERO; await get_tree().physics_frame; var was := P.global_position; await wait(0.3); if was.distance_to(P.global_position) > 9.0: check("  thrown from %s to %s" % [was, P.global_position], false)
		8: await _borders()
		6:
			P.god = true; _realm(1); await wait(0.8); await _until(func(): return P.is_on_floor(), 4.0); check("standing on the first island (%s)" % P.global_position, P.is_on_floor()); await snap(); step_max = 0.0; P.yaw = -PI / 2; P.pitch = -0.5; P.bot = {KEY_W: true, "fwd": true, "jump": true}; check("you step off the edge", await _until(func(): return P.global_position.y < Geo.SKY_Y, 14.0)); P.bot = {"x": 1}; P.pitch = -1.2; await wait(0.8); await snap(); var up := 0.0
			for k in 160: await wait(0.05); up = maxf(up, P.velocity.y); if P.is_on_floor() or P.swim: break
			await wait(0.7); check("and land on the ground or in the lake at %s, nothing throws you back (%.1f m/s, %.1f m at once)" % [P.global_position.snapped(Vector3.ONE), up, step_max], (P.is_on_floor() or P.swim) and P.global_position.y < 60.0 and Geo.where(P.global_position) == 0 and up < 12.0 and step_max < 3.0); P.pitch = 0.6; await snap()
		3:
			P.god = false; _realm(3, Vector3(-60, 12, 70)); P.hp = P.max_hp; await wait(1.0); await snap(); _haste(8); await wait(90.0); _haste(1); check("a minute and a half under water costs nothing (%.0f HP, %.0f m deep)" % [P.hp, -P.global_position.y], P.dive and P.hp >= P.max_hp and not P.down); check("bubbles still rise from the bottom (%d places)" % Realms.I.vents.size(), not Realms.I.vents.is_empty())
			Game.run["lives"] = true      # only then you wake up by yourself
			for r in [1, 2, 3]:
				_realm(r, Vector3.INF); await wait(0.5); P.iframe = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null, true); await wait(0.6); check("%d: down" % r, P.down); await _until(func(): return not P.down, 25.0); await wait(0.8); check("%d: back up, in realm %d at %s" % [r, Geo.where(P.global_position), P.global_position.snapped(Vector3.ONE)], not P.down and Geo.where(P.global_position) == r)
		4:
			P.god = true; _realm(1, Vector3(0, 0, -30)); Enemies.I.clear(); Weather.I.change(Geo.B.CLOUD, "backup", 900.0); await wait(1.0); var n := 0; var back := 0
			for i in 24: Enemies.I.spawn("plane", P.global_position + Vector3(randf_range(-9, 9), 4, -14), 1.0)
			await wait(0.5); n = Enemies.I.units.size(); for e in Enemies.I.units.duplicate(): e.take(1e6, 0, Vector3.ZERO, P.pid)
			await wait(4.0); back = Enemies.I.units.size(); check("about half come back (%d of %d)" % [back, n], back > n * 0.2 and back < n * 0.8); for e in Enemies.I.units.duplicate(): e.take(1e6, 0, Vector3.ZERO, P.pid)
			await wait(4.0); check("but only once", Enemies.I.units.is_empty())

func _borders() -> void:
	## Where one place ends and the next begins. Each of these went wrong once.
	Enemies.I.paused = true; Enemies.I.clear(); Weather.I.change(Geo.B.LAVA, "clear", 900.0); P.bot = {"x": 1}; var g: Vector3 = Geo.REALMS[2].gate; var c: Vector2 = Geo.REALMS[3].c; var R := World.I.realms
	P.god = false; P.hp = P.max_hp; P.burn = 0.0; var ok := 0; var on := 0
	for k in 8: var a := k * TAU / 8 + 0.2; P.global_position = Vector3(g.x + cos(a) * (Geo.PIT + 0.35), g.y + 2.6, g.z + sin(a) * (Geo.PIT + 0.35)); P.velocity = Vector3.ZERO; World.I.stream_props(P.global_position); await wait(0.5); on += int(Geo.pit(P.global_position.x, P.global_position.z) < Geo.PIT + 1.5 and P.is_on_floor()); ok += int(P.burn <= 0.0)
	check("nobody catches fire on the rim of the pit (%d of 8, %d of them stood on it)" % [ok, on], ok == 8 and on > 4 and P.hp >= P.max_hp); P.god = true
	var n := 0; var out := 0
	for k in 24:
		P.global_position = Vector3(g.x + cos(k) * 5.0, g.y - 30.0 - k, g.z + sin(k) * 5.0); var d := Vector3(cos(k * 1.7), 0, sin(k * 1.7)); var b := P.fx.blink_to(d); n += 1; out += int(b != Vector3.INF and Geo.pit(b.x, b.z) > Geo.PIT)
		var was := P.global_position; P.teleport(was + d * 25.0, true); out += int(P.global_position.y > was.y + 3.0 or Geo.pit(P.global_position.x, P.global_position.z) > Geo.PIT)
	check("no blink out of the shaft (%d of %d did)" % [out, n * 2], out == 0)
	P.global_position = Vector3(g.x - 8.0, g.y - 6.0, g.z); var hill := Vector3(g.x + 36.0, World.I.ground(g.x + 36.0, g.z) + 9.0, g.z); P.teleport(hill, true); check("but a bolt shot out of its mouth takes you along", P.global_position.distance_to(hill) < 1.0)
	go(g.x + Geo.PIT + 4.0, g.z); await wait(0.3); var foot := Realms.spot(2, Vector3(0, 0.2, 190)); var m := Enemies.I.spawn("mole", foot, 5.0); m.target = P; for k in 30: m.blink_t = 0.0; m._blink(0.1, 5.0)
	check("a mole does not blink up to you", Geo.where(m.position) == 2); Enemies.I.despawn(m)
	var a3 := Geo.hidden(3); var off: Vector2 = a3.p + Geo.turn(Vector2(0, -20)); var mid := Vector3(off.x, 0, off.y); check("the sea floor is where it is past the edge of the map too (%.0f m)" % World.I.height(mid.x, mid.z, -40.0), World.I.height(mid.x, mid.z, -40.0) < -60.0)
	P.global_position = Vector3(mid.x, -60.0, mid.z); P.velocity = Vector3.ZERO; P.pitch = 0.0; await wait(1.0); check("  and you can swim down there (%.0f m)" % P.global_position.y, P.dive and P.global_position.y < -55.0)
	var bad := 0; var dn := 0; Enemies.I.clear()      # fish hunt a swimmer who leaves over the rim, on every side
	for k in 12:
		var u := Vector2.from_angle(k * TAU / 12); var q := c + u * 226.0; if World.I.height(q.x, q.y, -5.0) > -7.0: continue
		var e := Enemies.I.spawn("shark", Vector3(q.x, -5.0, q.y), 5.0); dn += 1; for t in 200: e._physics(Vector3(u.x, 0.6, u.y) * 9.0, 0.05); if e.position.y > Geo.DIVE_Y or not Geo.deep(e.position.x, e.position.z): bad += 1; break
	check("fish stay in the sea (%d of %d left it)" % [bad, dn], bad == 0 and dn > 5); Enemies.I.clear(); var f := Enemies.I.spawn("fake", Vector3(c.x, 3.0, c.y), 5.0); check("and start in it", f.position.y < Geo.DIVE_Y); Enemies.I.clear()
	var far := c.normalized() * Player.EDGE; var thrown := 0.0
	for s in [-1.0, 1.0]: for k in 30:
		var q := far.rotated(s * k * 0.012); P.global_position = Vector3(q.x, -1.0, q.y); P.velocity = Vector3(q.x, 0, q.y).normalized() * 9.0; var o := P.global_position; await get_tree().physics_frame; await get_tree().physics_frame; thrown = maxf(thrown, o.distance_to(P.global_position))
	check("nobody is thrown about at the edge of the map beside it (%.1f m)" % thrown, thrown < 3.5)
	Geo.move_gate(Vector3(149, 12.1, -951)); var lair := World.I.stand(Geo.hidden(2)); P.global_position = lair + Vector3.UP * 0.3; P.velocity = Vector3.ZERO; for k in 4: await get_tree().physics_frame      # as on random map 3
	check("a cave that reaches past the edge of the map lets you stay (%d m out)" % Vector2(lair.x, lair.z).length(), Vector2(P.global_position.x - lair.x, P.global_position.z - lair.z).length() < 1.0 and Vector2(lair.x, lair.z).length() > Player.EDGE + 20.0); Geo.move_gate(g)
	P.global_position = Vector3(c.x, -1.1, c.y); check("you see a friend's name through the surface", Hud.near_me(Vector3(c.x + 3.0, -8.0, c.y)) and not Hud.near_me(Vector3(c.x, -70.0, c.y)))
	Game.run["lives"] = true; P.god = false; P.global_position = Vector3(c.x + 150.0, -6.0, c.y); P.velocity = Vector3.ZERO; await wait(0.3); P.iframe = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null, true); await wait(0.2); var there := P.down and Geo.where(P.global_position) == 3; await _until(func(): return not P.down, 25.0); await wait(0.3); check("who dies just under the surface wakes up at the way in", there and Geo.where(P.global_position) == 3); P.god = true
	var lost := 0; var sky: Vector2 = Geo.REALMS[1].c; var gaps := 0; go(0, 330)
	for k in 400:
		var p := Vector3(sky.x + randf_range(-200, 200), randf_range(300, 335), sky.y + randf_range(-200, 200)); if R.open(1, p.x, p.z) > 0: continue
		gaps += 1; var q := R.ashore(p); if R.open(1, q.x, q.z) == 0 or q.y < 290.0: lost += 1
	check("what falls between the islands is washed ashore (%d of %d is not)" % [lost, gaps], lost == 0 and gaps > 100)
	_realm(1); Game.drops.clear(); var e := Enemies.I.spawn("plane", Vector3(sky.x + 34.0, 318.0, sky.y + 190.0), 5.0); for k in 24: await get_tree().process_frame; Enemies.I._on_die(1, [e.eid, 0, 9, ["cola", "m:laser"], e.center(), Game.loot_id(), []]); e = Enemies.I.spawn("plane", Vector3(sky.x - 160.0 + k * 13, 326.0, sky.y + 100.0 + 9 * (k % 7)), 5.0)
	await wait(3.0); check("so the loot of who dies beside one stays up there (%s)" % [Game.drops.items.map(func(o): return int(o.p.y))], Game.drops.items.size() > 40 and Game.drops.items.all(func(o): return o.p.y > 290.0)); Game.drops.clear(); Enemies.I.clear()
	var camp: Dictionary = Enemies.I.camps[0]; camp.left = 2; camp.live = true; var x := Enemies.I.spawn("thug", camp.p - Vector3(0, 45, 0), 1.0, -1, [], 0); Enemies.I.despawn(x); check("running from a camp does not make it bigger", camp.left == 2); Enemies.I.reset()
	for h in Geo.HIDDEN + Geo.ARENAS: Game.bosses_down[h.boss] = true
	var hot := Enemies.I.hot_camps(); check("a fallen boss changes a camp of its own place", hot.size() > 10 and hot.keys().all(func(id): var q: Dictionary = Enemies.I.camps.filter(func(z): return z.id == id)[0]; return (Geo.where(q.p + Vector3.UP) == 0) == not Geo.HIDDEN.any(func(z): return z.boss == hot[id])))
	Game.bosses_down.clear(); var under := {}; for id in Game.poi.nodes: Game.found[str(id)] = true; if Geo.where(Game.poi.nodes[id].d.p + Vector3.UP) > 0: under["f" + str(id)] = true
	for z in Enemies.I.camps: Game.found[str(z.id)] = true; if Geo.where(z.p + Vector3.UP) > 0: under["f" + str(z.id)] = true
	go(0, 330); Game.fog.reveal(0, 0, 0, 4000.0); Game.settings.map = MapUi.KINDS.keys(); await wait(0.3); Game.ui.open_map(false); await wait(0.5); var hots: Array = Game.ui.map.hots.map(func(h): return h[1]); check("the map of the surface shows nothing of what is hidden (%d places)" % under.size(), hots.size() > 60 and not hots.any(func(h): return under.has(h))); await snap(); Game.ui.close_all()

var step_max := 0.0; var _was := Vector3.INF      # the furthest the player got from one physics frame to the next
func _physics_process(_dt: float) -> void:
	if P == null or not is_instance_valid(P): return
	if _was != Vector3.INF: step_max = maxf(step_max, _was.distance_to(P.global_position))
	_was = P.global_position

func _share(r: int) -> float:      # how much of a page is known
	var n := 0
	for b in Game.fog._bits[r]: for k in 8: n += b >> k & 1
	return float(n) / (Fog.SIDE[r] * Fog.SIDE[r])
func s_fog() -> void:
	## Nobody knows what lies where nobody has been: on the map page, in the save, and for friends.
	Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; var F := Game.fog; Game.reset_profile(); Game.bosses_down = {}; var m: MapUi = Game.ui.map; Game.settings.map = MapUi.KINDS.keys()
	check("a new world is unknown", _share(0) == 0.0 and not F.old); var t := Geo.TOWNS[0].p as Vector2; go(t.x, t.y); await wait(0.6); check("but not where you stand (%.1f%%)" % (_share(0) * 100.0), F.known(0, t.x, t.y) and F.known(0, t.x + 140.0, t.y) and not F.known(0, t.x, t.y - 200.0) and _share(0) < 0.03)
	Game.ui.open_map(false); await wait(0.6); await snap(); var ids := func(c: String) -> Array: return m.hots.map(func(h): return h[1]).filter(func(k): return k.begins_with(c) and k.substr(1).is_valid_int() if c in ["t", "s"] else k.begins_with(c))
	check("the map keeps quiet: stations %d, shops %d, names %d" % [ids.call("t").size(), ids.call("s").size(), ids.call("bio").size()], ids.call("t").size() in [1, 2] and ids.call("s").size() == 1 and ids.call("bio").size() == 1); var bosses: Array = Geo.ARENAS.map(func(a): return "b" + a.boss)
	check("only the next boss is on it", m.hots.filter(func(h): return h[1] in bosses).size() == 1 and m._hit("bhoa").size() > 0); Game.ui.close_all()
	var a: Dictionary = Geo.ARENAS[2]; go(a.p.x, a.p.y); await wait(0.6); Game.ui.open_map(false); await wait(0.5); await snap(); check("once you were at one, it stays", m.hots.filter(func(h): return h[1] in bosses).size() == 2); Game.ui.close_all()
	var o := Geo.ARENAS[7].p as Vector2; var low: float = _share(0); P.global_position = Vector3(-300, 255, 300); await wait(0.6); check("from high up you see further (%.1f%% more)" % ((_share(0) - low) * 100.0), F.known(0, -300, 300 + 280)); P.velocity = Vector3.ZERO
	_realm(2); await wait(0.6); var here := P.global_position; check("a hidden place has its own", F.known(2, here.x, here.z) and _share(2) < 0.2 and _share(3) == 0.0); Game.ui.open_map(false); await wait(0.6); await snap(); Game.ui.close_all(); await wait(0.2); await snap(); go(t.x, t.y)
	var had := [_share(0), _share(2)]; var us := Time.get_ticks_usec(); var txt := JSON.stringify(F.pack()); var ms := (Time.get_ticks_usec() - us) / 1000.0; F.clear(); F.unpack(JSON.parse_string(txt)); check("a save keeps it (%d letters, %.2f ms)" % [txt.length(), ms], [_share(0), _share(2)] == had and not F.old and txt.length() < 9000)
	var whole: Dictionary = JSON.parse_string(Game._pack()); check("  together with your things", whole.fog is Array and whole.fog.size() == 4); var mine := F.pages(); F.clear(); F.reveal(0, 900, 0, 100); var n: float = _share(0); F.merge(mine); check("what a friend knows is added to it", F.known(0, 900, 0) and is_equal_approx(_share(0), n + had[0]))
	var was: float = _share(0); for bad in [null, 5, [], [1, 2, 3, 4], ["", "", "", ""], [PackedByteArray([255]), null, {}, "x"]]: F.merge(bad)
	check("nonsense is not", _share(0) == was); F.unpack(null); check("a save from before the fog", F.old); var c: Dictionary = Enemies.I.camps.filter(func(q): return Geo.where(q.p + Vector3.UP) == 0)[-1]; Game.found = {str(c.id): 1}; Game.stations = {Geo.TOWNS[4].n: true}; Game.bosses_down = {"burnrate": true, "legacy": true}; F.merge(F.pages()); check("  what it remembers goes to friends right away", not F.old and F.known(0, c.p.x, c.p.z)); await wait(0.6)
	var br := Geo.arena("burnrate").p as Vector2; var t4 := Geo.TOWNS[4].p as Vector2; check("  knows the places where you found something", not F.old and F.known(0, c.p.x, c.p.z) and F.known(0, t4.x, t4.y) and F.known(0, br.x, br.y) and not F.known(0, o.x, o.y)); var hc := Enemies.I.hot_camps(); Game.ui.open_map(false); await wait(0.6); await snap(); check("the camp that got tougher is on it, fog or not", hc.size() == 2 and m._hit("f" + str(hc.find_key("burnrate"))).size() > 0); Game.ui.close_all()
	us = Time.get_ticks_usec(); for i in 20: F.clear(); F.reveal(0, 0, 0, 300.0)
	print("  the widest look around takes %.2f ms" % ((Time.get_ticks_usec() - us) / 20000.0)); F.reveal(0, 0, 0, 4000.0); check("and in the end you know it all", _share(0) == 1.0); Game.bosses_down = {}; Game.ui.open_map(false); await wait(0.6); await snap(); check("  with everything on the map", m.hots.filter(func(h): return h[1] in bosses).size() == Geo.ARENAS.size() and ids.call("bio").size() == Geo.MAIN); Game.ui.close_all()

const WAYS := [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
func _reach(p: Scr, what: String) -> void:
	## With a pad there is no cursor, so everything has to be reachable from what is lit up, one step at a time.
	var seen_ := {p.hover: true}; var line := [p.hover]
	while not line.is_empty():
		var a := p._hit(line.pop_front()); if a.is_empty(): continue
		for d in WAYS: if d.x == 0.0 or not a[3].is_valid(): var n := p.beside(a, d); if n != "" and not seen_.has(n): seen_[n] = true; line.append(n)
	var lost := p.hots.map(func(a): return a[1]).filter(func(k): return k != "stage" and not seen_.has(k)); check("%s: all %d things can be reached %s" % [what, p.hots.size(), lost if lost else ""], lost.is_empty() and p.hots.size() > 1)
func _reach_build(what: String) -> void:
	var b: BuildUi = Game.ui.build; var from := b.mouse; var all := b.areas.filter(func(a): return a[1] in BuildUi.NAV and a[1] != "drink"); var seen_ := {str(b._at(b.mouse)): true}; var line := [b.mouse]
	while not line.is_empty():
		var at: Vector2 = line.pop_front()
		for d in WAYS: b.mouse = at; b._nav(d); var k := str(b._at(b.mouse)); if not seen_.has(k): seen_[k] = true; line.append(b.mouse)
	b.mouse = from; b.scroll = 0.0; var lost := all.filter(func(a): return not seen_.has(str(b._at(a[0].get_center())))).map(func(a): return a.slice(1)); check("%s: all %d things can be reached %s" % [what, all.size(), lost if lost else ""], lost.is_empty() and all.size() > 10)

func s_padaim() -> void:
	## Neither stick moves. Both attacks would miss by several metres if they followed the crosshair.
	Enemies.I.paused = true; P.god = true; P.bot = {}; Game.ui.close_all(); Pad.I.away = false
	go(60, 330); P.yaw = 0.0; P.pitch = 0.0; await wait(0.6)
	var trigger := func(hand: int, on: bool):
		var ev := InputEventJoypadMotion.new(); ev.axis = (JOY_AXIS_TRIGGER_LEFT + hand) as JoyAxis
		ev.axis_value = 1.0 if on else 0.0; Input.parse_input_event(ev)
	var a := _mob(Vector3(5, 0, -12)); var b := _mob(Vector3(-6, 0, -12)); await _hold(0.15)
	var view := Vector2(P.yaw, P.pitch)
	check("automatic controller aim by default", Pad.aim_mode() == Pad.Aim.AUTO)
	for i in 2:
		equip(i, [["spark"], ["divineblade"]][i], {"spread": 0.0}); trigger.call(i, true); await _hold(0.1)
		check("hand %d picks the enemy closer to the crosshair" % i, Pad.I.target == a)
		trigger.call(i, false); await _hold(0.45)
		check("hand %d hits without moving the camera" % i, _lost(a) > 0 and _lost(b) == 0 and Vector2(P.yaw, P.pitch).is_equal_approx(view))
	var block := StaticBody3D.new(); var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = Vector3(2, 5, 1)
	block.add_child(shape); add_child(block); block.global_position = P.center().lerp(a.center(), 0.5); await _hold(0.1)
	equip(0, ["laser"], {"spread": 0.0}); trigger.call(0, true); await _hold(0.1)
	check("a wall rules out the better target", Pad.I.target == b and _lost(a) == 0 and _lost(b) > 0)
	block.queue_free(); await _hold(0.8)
	check("holding the trigger can switch targets", Pad.I.target == a and _lost(a) > 0)
	trigger.call(0, false); await _hold(0.2)
	for mode in [Pad.Aim.ASSIST, Pad.Aim.OFF]:
		Game.settings.pad_auto = false; Game.settings.assist = mode == Pad.Aim.ASSIST
		equip(0, ["laser"], {"spread": 0.0}); trigger.call(0, true); await _hold(0.15); trigger.call(0, false); await _hold(0.2)
		check("no automatic shots in mode %d" % mode, P.fire_t < 0.5 and _lost(a) == 0 and _lost(b) == 0)
	Game.settings.pad_auto = true; Game.settings.assist = true; Pad.I._leave()
	check("switching to mouse leaves the crosshair alone", not Pad.live() and P.attack_point(P.center()) == P.aim_point())
	Enemies.I.clear(); _mob(Vector3(0, 0, 6)); _mob(Vector3(0, 0, -90)); _mob(Vector3(20, 0, -3)); await _hold(0.1)
	trigger.call(0, true); await _hold(0.1)
	check("no lock behind, far away or off screen", not is_instance_valid(Pad.I.target) and P.attack_point(P.center(), 0) == P.aim_point())
	trigger.call(0, false)

func s_pad() -> void:
	## A controller, from walking to rearranging a power. The events are made up, everything behind them is real.
	Enemies.I.paused = true; P.god = true; P.bot = {}; var u: Ui = Game.ui; var pad := u.pad; u.close_all(); await wait(0.3); pad.away = false; Game.settings.pad = {}; Game.settings.assist = true
	var press := func(b: int, down: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e); await wait(0.08)
	var hit := func(b: int) -> void: await press.call(b, true); await press.call(b, false)
	var axis := func(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
	var key := Game.key_name("use"); go(20.0, 330.0); await wait(0.6)
	# in play
	var from := P.global_position; axis.call(JOY_AXIS_LEFT_Y, -1.0); await wait(0.7); var v := Vector2(P.velocity.x, P.velocity.z).length(); check("the left stick walks (%.1f m/s), and the pad is in use" % v, pad.on and v > 7.0 and (P.global_position - from).dot(P.aim_flat()) > 2.0)
	axis.call(JOY_AXIS_LEFT_Y, -0.5); await wait(0.5); v = Vector2(P.velocity.x, P.velocity.z).length(); check("  slowly when it is pushed a little (%.1f m/s)" % v, v > 1.5 and v < 6.0)
	axis.call(JOY_AXIS_LEFT_Y, -1.0); await press.call(Pad.LB, true); await wait(0.6); check("holding LB dashes and sprints", P.sprinting and P.dashes < 2.0); var y0 := P.yaw; P.fire_t = 9.0; axis.call(JOY_AXIS_RIGHT_X, 0.6); axis.call(JOY_AXIS_TRIGGER_RIGHT, 1.0); await wait(0.4); check("  while you look around and fire", P.sprinting and P.yaw < y0 - 0.1 and P.fire_t < 0.5); axis.call(JOY_AXIS_RIGHT_X, 0.0); axis.call(JOY_AXIS_TRIGGER_RIGHT, 0.0); await press.call(Pad.LB, false); axis.call(JOY_AXIS_LEFT_Y, 0.0); await wait(0.5)
	var yaw := P.yaw; var pitch := P.pitch; axis.call(JOY_AXIS_RIGHT_X, 1.0); await wait(0.3); axis.call(JOY_AXIS_RIGHT_X, 0.0); axis.call(JOY_AXIS_RIGHT_Y, -1.0); await wait(0.2); axis.call(JOY_AXIS_RIGHT_Y, 0.0); await wait(0.1); check("the right stick looks to the right and up", P.yaw < yaw - 0.3 and P.pitch > pitch + 0.1); P.pitch = -0.05
	await press.call(Pad.RB, true); await wait(0.1); check("RB jumps", P.velocity.y > 1.0); await press.call(Pad.RB, false); await wait(1.4); await press.call(Pad.A, true); await wait(0.1); check("and so does A", P.velocity.y > 1.0); await press.call(Pad.A, false); await wait(1.2)
	for i in 2: P.fire_t = 9.0; axis.call(JOY_AXIS_TRIGGER_LEFT + i, 1.0); await wait(0.4); check("%s fires the %s power" % ["LT" if i == 0 else "RT", "left" if i == 0 else "right"], P.fire_t < 0.5 and P.holding == [i == 0, i == 1]); axis.call(JOY_AXIS_TRIGGER_LEFT + i, 0.0); await wait(0.2)
	check("and stops", P.holding == [false, false])
	for i in 4: Game.drinks[Game.DRINK_KEYS[i]] = 1; P.hp = P.max_hp * 0.3; await hit.call([Pad.UP, Pad.RIGHT, Pad.DOWN, Pad.LEFT][i]); check("the D-pad drinks %s" % Game.DRINK_KEYS[i], Game.drinks[Game.DRINK_KEYS[i]] == 0)
	Game._mark_t = -9.0; await hit.call(Pad.R3); check("R3 signals the team", Game._mark_t >= 0.0)
	check("the hints name its buttons", Game.key_name("use") == "X" and Game.key_name("dash") == "LB" and Game.key_name("jump") == "RB" and Game.key_name("d0") == "↑" and Pad.cap("Tab") == "B" and Pad.mouse("RMB") == "RT"); await snap()
	for s in [JOY_AXIS_RIGHT_X, JOY_AXIS_LEFT_X]:
		await press.call(Pad.B, true); await wait(0.3); check("B holds the wheel open", u.wheel.on); await snap(); from = P.global_position; axis.call(s, 1.0); await wait(0.3); var i2 := u.wheel.hot(); check("  the %s stick points at one" % ("right" if s == JOY_AXIS_RIGHT_X else "left"), i2 == 2); await snap()
		await press.call(Pad.B, false); await wait(0.7); check("  letting go does it, and nobody walks", not u.wheel.on and P.rig.act == u.wheel.l[i2] and P.global_position.distance_to(from) < 0.3); axis.call(s, 0.0); await wait(0.5)
	axis.call(JOY_AXIS_LEFT_X, 1.0); await wait(0.3); from = P.global_position; await press.call(Pad.B, true); await wait(0.4); check("whoever is walking goes on, and picks nothing by it", u.wheel.on and u.wheel.hot() < 0 and P.global_position.distance_to(from) > 1.0); axis.call(JOY_AXIS_LEFT_X, 0.0); await press.call(Pad.B, false); await wait(0.4)
	# vibration
	var ow: Array = [P.iframe, P.shaken]; P.iframe = 0.0; P.shaken = 0.0; P.grace = 0.0; P.hp = P.max_hp; pad.buzz = Vector2.ZERO; pad.buzz_end = -9.0; await wait(0.2); Game.hitmark.emit(false); var tick0 := pad.buzz; var at0 := pad.buzz_at; check("a hit is a short tick", tick0.x > 0.1 and tick0.y == 0.0 and pad.buzz_end - at0 < 0.1); await wait(0.03); Game.hitmark.emit(false); check("  a hail of them does not become one long buzz", pad.buzz_at == at0)
	P.god = false; P.hurt(P.max_hp * 0.05, 0, Vector3.ZERO, null); var soft := pad.buzz; check("being hit can be felt more", soft.y > 0.4 and pad.buzz_end - pad.buzz_at > 0.15); await wait(0.16); Game.hitmark.emit(true); check("  a tick does not cut it short", pad.buzz == soft); await wait(1.2)
	P.iframe = 0.0; P.shaken = 0.0; P.hurt(P.max_hp * 0.3, 0, Vector3.ZERO, null); check("  and the harder the hit, the stronger", pad.buzz.length() > soft.length() + 0.1); await wait(0.5); pad.buzz = Vector2.ZERO; P.hurt(1.0, Mods.FIRE, Vector3.ZERO, null, true); check("burning is no hit", pad.buzz == Vector2.ZERO)
	Game.settings.rumble = 0.0; Game.hitmark.emit(true); check("  and it can be turned off", pad.buzz == Vector2.ZERO); Game.settings.rumble = 1.0; P.god = true; P.hp = P.max_hp; P.iframe = ow[0]
	# aim assist
	var o := P.global_position; var e := Enemies.I.spawn("thug", o + P.aim_flat() * 14.0, 0.0); e.def = e.def.duplicate(); e.def.ai = "none"; await wait(0.4); var to := e.center() - P.cam.global_position; P.pitch = atan2(to.y, Vector2(to.x, to.z).length()); P.yaw = atan2(-to.x, -to.z) + 0.07; await wait(0.1)
	var off := func() -> float: return (-P.sight.z).angle_to(e.center() - P.cam.global_position)
	var a0: float = off.call(); await wait(0.5); check("nothing turns while you do not", absf(off.call() - a0) < 0.01); axis.call(JOY_AXIS_RIGHT_X, 0.24); await wait(0.6); var a1: float = off.call(); axis.call(JOY_AXIS_RIGHT_X, 0.0); check("near a monster the aim is drawn to it (%.3f to %.3f)" % [a0, a1], a1 < a0 * 0.6); Enemies.I.clear()
	# menus: no cursor, something is always lit up instead
	axis.call(JOY_AXIS_LEFT_X, 1.0); await hit.call(Pad.Y); await wait(0.5); var b := u.build; check("Y opens the powers, and the first slot is lit up", b.visible and b._at(b.mouse).slice(1) == ["slot", [0, 0]] and b.kb); check("  whoever was walking does not run through them", P.velocity.length() < 1.0)
	axis.call(JOY_AXIS_LEFT_X, 0.0); await wait(0.1); axis.call(JOY_AXIS_LEFT_X, 1.0); await wait(0.15); axis.call(JOY_AXIS_LEFT_X, 0.0); await wait(0.1); check("one push of the left stick is one step", b._at(b.mouse).slice(1) == ["slot", [0, 1]]); await snap()
	var at := [0, 1]; var id: String = Game.powers[0].slots[1]; var had: int = Game.inv.get(id, 0); await hit.call(Pad.A); check("A takes the module out", id != "" and Game.powers[0].slots[1] == "" and Game.inv.get(id, 0) == had + 1); await hit.call(Pad.L3); check("L3 takes that back", Game.powers[0].slots[1] == id)
	await press.call(Pad.A, true); await hit.call(Pad.RIGHT); await hit.call(Pad.RIGHT); await snap(); await press.call(Pad.A, false); check("held, it comes along to another slot", Game.powers[0].slots[1] == "" and Game.powers[0].slots[3] == id); await hit.call(Pad.L3)
	for i in 2: await hit.call(Pad.LEFT)
	await hit.call(Pad.X); check("X hands it to the other power", Game.powers[1].slots.has(id) and Game.powers[0].slots.count(id) == 1); await hit.call(Pad.L3)
	for k in ["zap", "dmg", "x2", "nail", "frost", "bounce", "nade", "laser"]: Game.add_mod(k, 1, true)
	Game.ideas = 1; Game.gold = 500; await wait(0.2); _reach_build("the powers"); b.mouse = b.areas.filter(func(q): return q[1] == "inv")[0][0].get_center(); await wait(0.1); await hit.call(Pad.R3); check("R3 on a module in the bag is your own idea", b.putting != "" or Game.ideas == 1 and not Game.fits_in(b._at(b.mouse)[2])); await snap(); await hit.call(Pad.B); check("  B puts it back", b.putting == "" and b.visible); Game.ideas = 0
	await hit.call(Pad.RB); check("RB is the next kind", b.filter == 0); await hit.call(Pad.LB); check("LB goes back", b.filter == -1)
	axis.call(JOY_AXIS_TRIGGER_LEFT, 1.0); await wait(0.1); check("LT is there to scrap", b.alt and b.selling()); await snap()
	for kind in ["inv", "drink"]:
		Game.drinks.cola = 1; await wait(0.1); var on: Array = b.areas.filter(func(q): return q[1] == kind)[0]; b.mouse = on[0].get_center(); await wait(0.1); var coins := Game.gold; var worth := b._value(on); await press.call(Pad.A, true); await wait(0.2); await press.call(Pad.A, false); check("  with A, however long it is pressed (%s)" % kind, worth > 0 and Game.gold == coins + worth)
	check("  the drink is gone", Game.drinks.cola == 0); axis.call(JOY_AXIS_TRIGGER_LEFT, 0.0); await wait(0.1); check("  as long as it is held", not b.alt); await hit.call(Pad.Y); check("Y closes them", not b.visible and not Game.ui_open)
	await hit.call(Pad.VIEW); await wait(0.2); var mp: MapUi = u.map; check("View opens the map, with the cursor on you", mp.visible and pad.tip.distance_to(mp._on(mp._here())) < 3.0 and u.at == pad.tip); await snap()
	for w in [[JOY_AXIS_LEFT_X, 1.0], [JOY_AXIS_LEFT_Y, 1.0], [JOY_AXIS_LEFT_X, -1.0], [JOY_AXIS_LEFT_Y, -1.0]]:
		var t0 := pad.tip; axis.call(w[0], w[1]); await wait(0.15); var t1 := pad.tip; await wait(1.6 if w[0] == JOY_AXIS_LEFT_X else 2.4); axis.call(w[0], 0.0); await wait(0.1); var far: bool = absf((pad.tip - (mp.area.end if w[1] > 0.0 else mp.area.position))[0 if w[0] == JOY_AXIS_LEFT_X else 1]) < Pad.RIM + 1.0
		check("  the left stick moves it to the edge and no further", (t1 != t0 or t0 == pad.tip) and far and mp.area.has_point(pad.tip) and u.at == pad.tip and mp.zoom == 1.0)
	var spot: Array = mp.hots.filter(func(q): return mp.area.has_point(q[0].get_center()) and q[1].begins_with("b"))[0]; pad.tip = spot[0].get_center(); mp.kb = false; await wait(0.15); check("  what it is on says what it is (%s)" % mp.hover, mp.hover == spot[1]); await snap()
	pad.tip = mp.area.get_center(); mp.kb = false; await wait(0.1); var uv := mp._uv(pad.tip); axis.call(JOY_AXIS_RIGHT_Y, -1.0); await wait(0.5); axis.call(JOY_AXIS_RIGHT_Y, 0.0); await wait(0.5); check("  the right stick looks closer (x%.1f), at the cursor" % mp.zoom, mp.zoom > 1.2 and mp._uv(pad.tip).distance_to(uv) < 0.01)
	var tl := mp.tl; axis.call(JOY_AXIS_LEFT_X, 1.0); await wait(1.6); axis.call(JOY_AXIS_LEFT_X, 0.0); await wait(0.1); check("  and at the edge the map moves", mp.tl.x > tl.x and mp.area.has_point(pad.tip)); await snap()
	var marks := Game.marks.size(); await hit.call(Pad.R3); await wait(0.2); check("  R3 signals from the cursor", Game.marks.size() > marks or marks > 0); mp._whole(); await wait(0.1); await hit.call(Pad.UP); _reach(mp, "the map")
	var beside := false; var put := true; var kept: Vector2
	for i in 60: kept = pad.tip; await hit.call(Pad.RB); put = put and mp.area.has_point(pad.tip); if mp.kb and not mp.area.has_point(pad.lit): beside = true; break
	check("  RB lights up what is beside the map, and the cursor stays", beside and put and pad.tip == kept); await snap(); await hit.call(Pad.DOWN); check("  the D-pad goes on from there", mp.kb and not mp._hit(mp.hover).is_empty()); axis.call(JOY_AXIS_LEFT_X, -0.7); await wait(0.15); axis.call(JOY_AXIS_LEFT_X, 0.0); check("  and the stick takes over again", not mp.kb and mp.area.has_point(pad.tip)); await hit.call(Pad.B); check("  B closes it", not Game.ui_open)
	for n in Game.poi.nodes.values(): if n.d.t == "station": Game.stations[n.d.n] = true
	u.open_map(true); await wait(0.4); check("at a station it begins with a station", u.map.hover.begins_with("t") and mp.area.has_point(pad.tip) and pad.tip == pad.lit); _reach(u.map, "the metro"); await snap(); var been := {}; for i in u.map.hots.size(): been[u.map.hover] = true; u.pad._page(u.map, 1)
	check("RB goes through all of them (%d of %d)" % [been.size(), u.map.hots.size()], been.size() == u.map.hots.size()); u.close_all(); await wait(0.1)
	await hit.call(Pad.MENU); await wait(0.6); check("Menu pauses, on Resume", u.menu.visible and u.menu.mode == "pause" and u.menu.hover == "resume"); _reach(u.menu, "the pause menu"); u.menu.hover = "settings"; u.menu.kb = true; await wait(0.1); await hit.call(Pad.A); await wait(0.2); check("A opens the settings, and goes there", u.menu.side == "settings" and u.menu.hover == "page0"); for i in MenuUi.PAGES.size(): _reach(u.menu, "settings %d" % u.menu.page); await hit.call(Pad.RB); await wait(0.1)
	u.menu.page = 1; await hit.call(Pad.RB); check("RB turns to the controls", u.menu.page == 2); await wait(0.4); await snap()
	for mode in [Pad.Aim.ASSIST, Pad.Aim.OFF, Pad.Aim.AUTO]:
		u.menu.hover = "assist%d" % mode; u.menu.kb = true; await wait(0.1); await hit.call(Pad.A)
		check("controller aim option %d" % mode, Pad.aim_mode() == mode)
	u.menu.hover = "key_use"; u.menu.kb = true; await wait(0.1); await hit.call(Pad.A); check("a button waits for its new place", u.menu.listen == "use"); await hit.call(Pad.RB); check("it has it, and the two are swapped", u.menu.listen == "" and Pad.button("use") == Pad.RB and Pad.button("jump") == Pad.X); await snap()
	u.menu.hover = "padsens"; u.menu.kb = true; await wait(0.1); var sens: float = Game.settings.padsens; await hit.call(Pad.RIGHT); check("the D-pad moves a slider", Game.settings.padsens > sens); u.menu.hover = "keysreset"; await wait(0.1); await hit.call(Pad.A); check("back to the usual buttons", Game.settings.pad.is_empty() and Pad.button("use") == Pad.X); Game.settings.padsens = 1.0
	await hit.call(Pad.B); await wait(0.1); check("B leaves the settings first", u.menu.visible and u.menu.side == "" and u.menu.hover == "settings"); await hit.call(Pad.B); check("  then the menu", not Game.ui_open)
	Game.owed = 1
	if Game.choices() > 0:
		await hit.call(Pad.Y); await wait(0.5); check("Y opens the powers at the perk that waits", b.visible and b._at(b.mouse)[1] == "choose"); await snap(); await hit.call(Pad.RIGHT); check("  the rest is a step away", b._at(b.mouse)[1] != "choose"); b.mouse = b.areas.filter(func(q): return q[1] == "slot")[0][0].get_center(); _reach_build("the powers with a perk to choose"); await hit.call(Pad.Y); await hit.call(Pad.Y); await wait(0.5); await hit.call(Pad.A); await wait(0.3); check("  A opens its tickets", u.over.visible); await wait(1.0); await snap(); _reach(u.over, "the tickets"); await hit.call(Pad.RIGHT); check("  the D-pad goes to the next", u.over.hover == "p1"); await hit.call(Pad.B); await wait(0.3); check("  B decides later", not u.over.visible and Game.choices() == 1)
		if not b.visible: await hit.call(Pad.Y)
		await wait(0.5); await hit.call(Pad.A); await wait(1.0); await hit.call(Pad.RIGHT); await hit.call(Pad.A); await wait(0.9); check("  A takes it", Game.perks.size() >= 1 and not u.over.visible)
	if Game.ui_open: u.close_all()
	Photo.I.all.append({"boss": "x", "sub": "", "day": "", "file": "x.jpg", "who": [], "jpg": PackedByteArray(), "thumb": null}); Photo.I.t = 0.0; Photo.I.said = -1.0; await wait(0.3); check("a photo names the button of the map", Game.key_name("photo") == "View"); await press.call(Pad.VIEW, true); check("  which saves it", pad.held[Pad.VIEW].get_bound_arguments()[0] == Game.key("photo") and not u.map.visible); await press.call(Pad.VIEW, false); Photo.I.said = 0.0; await hit.call(Pad.VIEW); await wait(0.1); check("  and is the map again", u.map.visible); await hit.call(Pad.B); Photo.I.t = -1.0; Photo.I.all.clear()
	# every family has its own letters, and the keyboard takes over again
	pad.kind = "ps"; check("on a PlayStation pad", Game.key_name("use") == "□" and Game.key_name("map") == "Share"); u.open_build(); await wait(0.5); await snap(); u.close_all(); pad.kind = "nin"; check("on a Nintendo pad", Game.key_name("jump") == "R" and Game.key_name("use") == "Y"); pad.kind = "xbox"
	axis.call(JOY_AXIS_LEFT_Y, -1.0); await wait(0.2); await tap(KEY_H); check("a key, and the hints are for the keyboard", not pad.on and Game.key_name("use") == key and Pad.cap("Tab") == "Tab"); await wait(0.6); check("and the stick holds nobody any more", P.velocity.length() < 1.0); axis.call(JOY_AXIS_LEFT_Y, 0.0); await wait(0.1)
	# without the mouse, as in a browser that does not give it to a pad
	await hit.call(Pad.A); u.allow_pointer_capture = false; u.want_lock = true; u.had_lock = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await wait(0.8); check("no mouse is no reason to pause", not Game.ui_open and not u.soft and u.looking()); await hit.call(Pad.Y); await wait(0.3); await hit.call(Pad.RIGHT); check("and the menus work", b.visible and b._at(b.mouse).slice(1) == ["slot", [0, 1]]); await hit.call(Pad.B); check("  and close", not Game.ui_open)
	await press.call(Pad.A, true); Input.joy_connection_changed.emit(0, false); await wait(0.2); check("a pad that goes out pauses", u.menu.visible and not pad.on and pad.held.is_empty()); u.allow_pointer_capture = true; u.close_all()

func s_mapzoom() -> void:
	## The map page: wheel, buttons, keys and dragging, on the world map and on the one of a hidden place.
	Enemies.I.paused = true; P.god = true; var g: Vector3 = Geo.REALMS[2].gate; go(g.x - 24.0, g.z); await wait(0.5); await snap(); for i in 40: Game.found[str(Game.poi.nodes.keys()[i * 3])] = true
	Game.ui.open_map(false); var m: MapUi = Game.ui.map; await wait(0.5); await snap(); check("the whole map first", m.zoom == 1.0)
	var found := func() -> int: return m.hots.filter(func(h): return h[1].left(1) == "f" or h[1].left(1) == "s").size()
	check("from afar without what you have found", found.call() == 0 and m._hit("k:chest").size() > 0); m._press(m._hit("k:chest")); await wait(0.3); check("  until you ask for it (%d)" % found.call(), found.call() > 0 and Game.settings.map == ["chest"]); m._press(m._hit("k:chest")); m.hover = ""; m.mouse = Vector2(-9, -9); await wait(0.3); check("  and gone again", found.call() == 0 and Game.settings.map.is_empty())
	var ev := func(b: int, at: Vector2, down := true) -> void: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = at; e.factor = 1.0; m._gui_input(e)
	var at: Vector2 = m._on(m._here()) + Vector2(60, -40); var uv := m._uv(at); for i in 5: ev.call(MOUSE_BUTTON_WHEEL_UP, at); await wait(0.05)
	await wait(0.6); check("the wheel makes it bigger (x%.2f), and what is under the pointer stays there (%.1f px off)" % [m.zoom, m._on(uv).distance_to(at)], m.zoom > 2.5 and m._on(uv).distance_to(at) < 3.0); await snap(); m.kb = false; await wait(0.2)
	Game.marks.clear(); Game._mark_t = -9.0; var want := m._place(at); ev.call(MOUSE_BUTTON_MIDDLE, at); ev.call(MOUSE_BUTTON_MIDDLE, at, false); var mk: Dictionary = Game.marks.get(Net.my_id, {}); check("the wheel button signals from the map (%s)" % [want.round()], not mk.is_empty() and mk.k in ["here", "boss"] and Vector2(mk.p.x - want.x, mk.p.z - want.z).length() < 40.0 and m._on((Vector2(want.x, want.z) / Geo.HALF + Vector2.ONE) * 0.5).distance_to(at) < 1.0); await snap()
	Game.marks.clear(); ev.call(MOUSE_BUTTON_MIDDLE, at); check("  not twice at once", Game.marks.is_empty()); Game._mark_t = -9.0; ev.call(MOUSE_BUTTON_MIDDLE, m.area.position - Vector2(20, 20)); check("  nor beside the map", Game.marks.is_empty())
	check("nothing lies outside the map", m.hots.all(func(h): return h[1].left(2) in ["pk", "bi", "k:"] or h[1].left(1) == "r" or m.area.grow(40.0).intersects(h[0])))
	var mv := func(to: Vector2) -> void: var e := InputEventMouseMotion.new(); e.position = to; m._gui_input(e); m.mouse = to
	var free := m.area.position + Vector2(90, 300); m.mouse = free; var was := m.tl; ev.call(MOUSE_BUTTON_LEFT, free); mv.call(free + Vector2(-70, 30)); check("dragging moves it", m.tl.distance_to(was + Vector2(70, -30) / (m.area.size.x * m.zoom)) < 0.001); ev.call(MOUSE_BUTTON_LEFT, free, false); mv.call(free); check("  until you let go", m.tl.distance_to(was + Vector2(70, -30) / (m.area.size.x * m.zoom)) < 0.001)
	for i in 30: ev.call(MOUSE_BUTTON_WHEEL_UP, m.area.position + Vector2(5, 5))
	await wait(0.8); check("there is an end to it (x%.1f)" % m.zoom, absf(m.zoom - MapUi.MOST) < 0.01 and m.tl.x >= 0.0 and m.tl.y >= 0.0); await snap(); for i in 30: ev.call(MOUSE_BUTTON_WHEEL_DOWN, m.area.end - Vector2(5, 5))
	await wait(0.8); ev.call(MOUSE_BUTTON_WHEEL_UP, Vector2(m.area.end.x + 60, 400)); await wait(0.5); check("beside the map the wheel is about you", m.zoom > 1.2 and m._seen(m._on(m._here()))); ev.call(MOUSE_BUTTON_WHEEL_DOWN, Vector2(m.area.end.x + 60, 400)); await wait(0.8); check("and back to the whole map", m.zoom == 1.0 and m.tl.length() < 0.001); m._press(m._hit("zin")); await wait(0.5); check("the button, around you", m.zoom > 1.4 and m._seen(m._on(m._here()))); var k := InputEventKey.new(); k.pressed = true; k.physical_keycode = KEY_EQUAL; m._unhandled_key_input(k); await wait(0.5); check("the key", m.zoom > 2.0); Game.ui.close_all()
	for r in [1, 2, 3]: _realm(r); await wait(0.5); Game.ui.open_map(false); await wait(0.3); check("a page of its own in %s, whole" % Geo.BIOME_NAME[Geo.REALMS[r].b], m.zoom == 1.0 and m.page == r); Game.marks.clear(); Game._mark_t = -9.0; ev.call(MOUSE_BUTTON_MIDDLE, m.area.get_center() + Vector2(20, 60)); check("  a signal stays in there", Game.marks.has(Net.my_id) and Geo.where(Game.marks[Net.my_id].p) == r); m.closer(2.5); await wait(0.6); check("  bigger there too", m.zoom > 2.4); await snap(); Game.ui.close_all()

func s_maplook() -> void:
	## The radar and the map page as somebody sees them half way through the world. --r=2: in the endless waves. --r=3: in a hidden place.
	get_viewport().scaling_3d_scale = 0.4; P.god = true; Enemies.I.paused = true; P.bot = {"x": 1}
	if _r() == 3: _realm(2, Vector3(-16, 0, 122)); await wait(1.0); await snap(); Game.ui.open_map(false); await wait(0.6); await snap(); return
	if _r() == 2:
		await _wave(18, ["hot", "tiles"], "merge"); await wait(1.6); check("a photo of the ring", Waves.I.photo.done and Waves.I.photo.c.distance_to(Vector2(Waves.I.s.c.x, Waves.I.s.c.z)) < 0.1); await snap(); Game.ui.open_map(false); await wait(0.6); await snap(); Game.ui.close_all()
		Waves.I._fight(18); Enemies.I.paused = false; await wait(6.0); await snap(); Game.ui.open_map(false); await wait(0.6); await snap(); return
	_half_way(); for t in ([Vector2(-20, 420), Vector2(-417, 170), Vector2(-540, -60)] if _tag() == "" else [Vector2(-20, 420)]): go(t.x, t.y); P.yaw = 0.6; Enemies.I.paused = false; await wait(2.5); Enemies.I.paused = true; await snap()
	Game.ui.open_map(false); var m: MapUi = Game.ui.map; await wait(0.6); await snap(); m.closer(3.0); await wait(0.7); await snap(); Game.settings.map = ["chest"]; m._whole(); m.hover = "rhoa"; m.kb = true; await wait(0.4); await snap(); Game.settings.map = []; Game.ui.open_map(true); await wait(0.6); await snap()

func _half_way() -> void:
	## Four bosses down, half of the ring walked, and everything on the way found.
	for k in ["hoa", "hermit", "oldgrowth", "headhunter"]: Game.bosses_down[k] = true
	for q in [Vector2(0, 470), Vector2(59, 838), Vector2(-175, 612), Vector2(-446, 839), Vector2(-395, 368), Vector2(-417, 104), Vector2(-788, 318), Vector2(-963, -118), Vector2(-512, -90), Vector2(-250, 700), Vector2(-600, 350), Vector2(-850, 100), Vector2(-150, 250)]: Game.fog.reveal(0, q.x, q.y, 190.0)
	for id in Game.poi.nodes: var d: Dictionary = Game.poi.nodes[id].d; if Geo.where(d.p) == 0 and Game.fog.knows(d.p): Game.found[str(id)] = true; if d.t == "station": Game.stations[d.n] = true
	for c in Enemies.I.camps: if Geo.where(c.p + Vector3.UP) == 0 and Game.fog.knows(c.p): Game.found[str(c.id)] = true

func s_realmsigs() -> void:
	## What the three hidden bosses leave behind, and what helps you to get to them.
	Enemies.I.paused = true; P.god = true; go(-40, 330); P.yaw = 0.0; P.pitch = -0.08; P.bot = {"x": 1}; await wait(0.3); var S := Sigs.I
	var goal := [null]; var cast := func(id: Array) -> void: var o := P.center() + Vector3.UP * 0.4; P.send([0, _tree(id), o, P.look_dir() if goal[0] == null else (goal[0].center() - o).normalized(), randi(), 1.0, 1.0, 1.0, 0.0, 0.0], {})
	# fine print
	var a := _mob(Vector3(0, 0, -9)); a.maxhp = 1e5; a.hp = 1e5; goal[0] = a; await wait(0.05)
	cast.call(["fineprint", "laser"]); await _hold(0.2); var d1 := a.maxhp - a.hp; cast.call(["laser"]); cast.call(["laser"]); await _hold(0.4); var d2 := a.maxhp - a.hp; await _hold(1.6); check("nothing is charged early", is_equal_approx(a.maxhp - a.hp, d2)); await _hold(1.3)
	check("Fine Print: %d, then %d in all, and the bill makes it %d" % [d1, d2, a.maxhp - a.hp], absf((a.maxhp - a.hp) - d2 * 1.4) < 2.5 or d2 * 1.4 - (a.maxhp - a.hp) < 0.0); await _hold(3.4); var d3 := a.maxhp - a.hp; await _hold(0.5); check("one contract at a time, and it ends", is_equal_approx(d3, a.maxhp - a.hp)); await snap()
	# legacy code
	goal[0] = null
	S.past.clear(); Combat.I.projs.clear(); cast.call(["pulse"]); cast.call(["nail"]); Combat.I.projs.clear(); cast.call(["legacycode"]); var ran := Combat.I.projs.map(func(p): return p.d.id); check("Legacy Code runs the last two: %s" % [ran], ran.has("pulse") and ran.has("nail") and ran.size() == 2)
	check("at 70%% damage (%s)" % [Combat.I.projs.map(func(p): return snappedf(p.dmg / p.d.d, 0.01))], Combat.I.projs.all(func(p): return is_equal_approx(p.dmg, p.d.d * 0.7)))
	Combat.I.projs.clear(); cast.call(["dmg", "legacycode"]); check("modifiers in front of it count", Combat.I.projs.all(func(p): return p.dmg > p.d.d * 0.75)); Combat.I.projs.clear(); cast.call(["legacycode"]); check("it never runs itself", Combat.I.projs.size() == 2)
	Combat.I.projs.clear(); cast.call(["div10", "dup3", "spark"]); var one := Combat.I.projs.size(); cast.call(["div10", "dup3", "nail"]); Combat.I.projs.clear(); var t0 := Time.get_ticks_usec(); cast.call(["div10", "dup3", "legacycode"]); check("many copies of it stay in hand: %d shots out of casts of %d, %.1f ms" % [Combat.I.projs.size(), one, (Time.get_ticks_usec() - t0) / 1000.0], Combat.I.projs.size() < 128 + 64 and Combat.I.projs.size() >= 100); var hold: float = Combat.I.projs.reduce(func(n, p): return n + p.m.get("dmul", 1.0) / 0.7, 0.0); check("and none of them is lost (%.0f)" % hold, absf(hold - 2.0 * pow(1.0 + 4.0 + 1.2, 2.0)) < 0.8); Combat.I.projs.clear()
	# deepfake
	Combat.I.projs.clear(); Enemies.I.clear(); pinned.clear(); S.rested.clear(); cast.call(["decoy"]); check("a copy stands there", S.decoys.has(P.pid)); var m := _mob(Vector3(-6, 0, -12)); m._retarget(); check("monsters go for the copy", m.target is Sigs.Decoy)
	cast.call(["pulse"]); check("it repeats your shot at half damage", Combat.I.projs.size() == 2 and is_equal_approx(Combat.I.projs[0].dmg, Combat.I.projs[1].dmg * 0.5)); await _hold(0.3); await snap(); cast.call(["decoy"]); check("the next one has to wait", S.rested[P.pid] < Fx.I.now + Sigs.COPY_WAIT - 0.2)
	var y := P.global_position; cast.call(["blink"]); await _hold(0.1); check("a copied Blink moves only you, once (%.0f m)" % P.global_position.distance_to(y), P.global_position.distance_to(y) < 13.5)
	await _hold(7.2); check("after 7 s it is gone", S.decoys.is_empty()); m._retarget(); check("and they turn back to you", m.target == P); Enemies.I.clear(); pinned.clear()
	# light and flippers
	Weather.I.change(Geo.B.CAVE, "clear", 900.0); _realm(2, Vector3(-16, 0, 122)); await wait(0.6); check("it is dark here (%s)" % Weather.I.kind[Geo.B.CAVE], Realms.I.dark(P.global_position)); await snap(); var l0: float = Realms.I.lamps[0].omni_range; cast.call(["flare"]); await wait(1.6); check("the flare burns", Realms.I.flares.size() == 1); await snap()
	equip(1, ["p_glow"]); await wait(0.2); check("Glow Stick: %.0f m becomes %.0f m" % [l0, Realms.I.lamps[0].omni_range], Realms.I.lamps[0].omni_range > l0 + 10.0); await snap()

func _tree(ids: Array) -> Array: var w := Power.new({"name": "", "rar": 0, "shuffle": false, "casts": 1, "delay": 0.1, "rech": 0.1, "mana": 9999, "regen": 999, "cap": 12, "spread": 0.0, "always": "", "affix": {}}, ids); return w.cast()

func s_terms() -> void: await _boss("terms", [3.0, 5.5, 8.0], 9.0)
func s_legacy() -> void: await _boss("legacy", [3.0, 5.5, 8.0], 9.0)
func s_deepfake() -> void: await _boss("deepfake", [3.0, 5.5, 8.0], 9.0)
func _lady(at := Vector3(0, 3.0, 22)) -> Lady:
	## Everything she waits for has happened, and the book is open.
	World.I.tod = 0.42; for id in Terrace.KEYS: Game.bosses_down[id] = true
	Terrace.I.raise(true); P.global_position = at; P.velocity = Vector3.ZERO; World.I.cam_pos = at; World.I.stream_props(at); await wait(0.3); Net.to_host("summon", [Terrace.ID]); await wait(0.2); return Game.boss as Lady

func s_ladylook() -> void:
	## For the eye. LADY=rise, LADY=entry, LADY=acts, or some of her spells: LADY=2:gridlock,3:burnrate (phase and name).
	P.god = true; Enemies.I.paused = true; var what := OS.get_environment("LADY"); P.bot = {"x": 1}
	if what == "rise":
		World.I.tod = 0.42; go(6, 150, 1.0); P.global_position.y = 3.0; P.set_physics_process(false); P.yaw = 0.05; P.pitch = 0.06; for id in Terrace.KEYS: Game.bosses_down[id] = true
		Terrace.I.known = 9.0; for t in [1.2, 2.6, 2.6, 2.2, 1.8]: await wait(t); await snap()
		for q in [[Vector3(3, 14, 100), 0.0, -0.12], [Vector3(20, 4.2, 44), 0.5, 0.05], [Vector3(-22, 4.0, -30), 0.7, -0.05], [Vector3(0, 4.0, 5), 0.0, -0.1], [Vector3(0, 70, 95), 0.0, -0.6]]: P.global_position = q[0]; World.I.cam_pos = q[0]; World.I.stream_props(q[0]); P.yaw = q[1]; P.pitch = q[2]; await wait(0.8); await snap()
		return
	var l: Lady = await _lady()
	if what == "entry": for t in [0.8, 1.4, 1.0, 0.7, 0.9, 1.1, 0.9, 1.3, 1.2]: await wait(t); await snap()
	if what == "entry": return
	l.intro = 0.01; await wait(0.2); var t0_ := 0.0
	if what == "acts":
		for ph in [2, 3, 4]: l._turn(ph); for t in [0.5, 0.9, 1.4, 3.4]: await wait(t); face(l.center()); await snap()
		l._farewell(); for t in [0.6, 1.6, 2.2, 1.4, 2.6, 1.4, 5.0]:
			await wait(t); if is_instance_valid(l): face(l.center())
			await snap()
		return
	for q in what.split(","):
		var ph := int(q.get_slice(":", 0)); if l.phase != ph: l._turn(ph); await wait(l.BETWEEN + 0.3)
		l.queue.clear(); l.bag.clear(); l.act_cd = l._spell(q.get_slice(":", 1)); P.set_physics_process(false); P.global_position = Vector3(0, Terrace.Y + 0.1, 24); t0_ = 0.0
		for t in [1.7, 1.6, 1.9, 1.6]: await wait(t); face(l.center() + Vector3(0, 1.5, 0)); await snap(); t0_ = maxf(t0_, Barrage.I.count())
		print("  %s: %d in the air, %d fps, %d draws" % [q, t0_, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]); l._clear(); Barrage.I.wipe(); await wait(0.5)

func s_lady() -> void:
	## From the lake that opens to the flower between the pages.
	Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; var T := Terrace.I; T.known = 9.0
	check("nobody tells you about her", not BossDB.B.has("claude") and (Geo.ARENAS + Geo.HIDDEN).all(func(a): return a.boss != "claude")); Game.bosses_down.terms = true; Game.bosses_down.legacy = true; await wait(0.3)
	check("two of the three are not enough", not Terrace.called() and T.up <= 0.0 and World.I.height(0, 0) < -1.0); go(0, 40, 6.0); Game.bosses_down.deepfake = true; await wait(1.0); check("then the lake opens (%.2f)" % T.up, T.up > 0.0 and T.up < 1.0 and not T.there)
	T.up = 0.98; await _until(func(): return T.there); P.global_position = Vector3(0, 3.0, 40); await wait(0.8); check("there is a floor, for the shader too", absf(World.I.height(12, -7) - Terrace.Y) < 0.01 and P.is_on_floor() and not P.swim and absf(P.global_position.y - Terrace.Y) < 0.4)
	check("with a lot of room (%d m)" % (Terrace.R * 2), Terrace.R > 120.0 and absf(World.I.height(100, 60) - Terrace.Y) < 0.01); check("and pages to the shore (%d)" % T.pages.size(), T.pages.size() > 3)
	Net.to_host("summon", [Terrace.ID]); await wait(0.3); var l := Game.boss as Lady; check("whoever opens the book meets her", l != null and l.type == "claude")
	var best: float = ["terms", "legacy", "deepfake"].map(func(b): return Boss.health(b)).max(); check("two levels tougher than the three (%d)" % l.maxhp, absf(l.maxhp / (best * Asc.hp(true)) - pow(Floors.GROW, 2.0)) < 0.01)
	Enemies.I.spawn("thug", Vector3(20, 3, 20), 3.0); var h0 := l.hp; l.take(5000.0, 0, Vector3.ZERO, 1); await wait(1.3); check("nothing hurts her while she makes her entrance", l.hp == h0); l.intro = 0.05; await wait(1.4); check("she fights alone", Enemies.I.units.all(func(e): return e.boss or e.is_dummy()))
	P.global_position = Vector3(0, 3.0, Terrace.R - 9.0); await wait(0.1)
	for i in 30: P.velocity = Vector3(0, 9, 34); await get_tree().physics_frame
	check("nobody is thrown into the lake (%.1f)" % P.global_position.z, P.global_position.z < Terrace.R - 3.0 and P.global_position.y > Terrace.Y - 0.5); P.global_position = Vector3(0, 3.0, 30)
	l.take(1e8, 0, Vector3.ZERO, 1); await wait(0.2); check("the first movement ends where the second begins", l.phase == 2 and absf(l.hpf - Lady.PARTS[1]) < 0.01 and l.rest_t > 0.0); l.take(1e8, 0, Vector3.ZERO, 1); check("she cannot be hurt between two phases", l.phase == 2); await wait(Lady.BETWEEN + 0.6)
	check("then she goes on", l.card != "" and l.phase == 2); l.take(1e8, 0, Vector3.ZERO, 1); await wait(0.2); check("and the second where the third does", l.phase == 3 and absf(l.hpf - Lady.PARTS[2]) < 0.01); await wait(Lady.BETWEEN + 0.3)
	l.take(1e8, 0, Vector3.ZERO, 1); await wait(0.5); check("she takes a bow, and the morning comes", l.phase == 3 and l.mock_t >= 0.0 and T.act_to == 4 and Barrage.I.count() == 0 and l.bow_t < 0.0); await _until(func(): return l.phase == 4, 12.0); check("but there is one more page", l.phase == 4 and T.act_to == 5 and l.mock_t < 0.0); await wait(Lady.BETWEEN + 0.3); l.hp = l.maxhp * 0.05; await wait(0.3); check("she has one last spell", l.last_word)
	await wait(1.5); check("the sky is full of it (%d)" % Barrage.I.count(), Barrage.I.count() > 300); l.take(1e8, 0, Vector3.ZERO, 1); await wait(0.4); check("she takes a bow, and every shot is gone", l.bow_t >= 0.0 and Barrage.I.count() == 0 and not Game.bosses_down.has("claude"))
	await _until(func(): return Game.boss == null); await wait(0.5); check("and is gone", Game.bosses_down.has("claude") and Game.drops.items.size() > 5); Net.to_host("summon", [Terrace.ID]); await wait(0.3); check("once in a world", Game.boss == null and T.there); check("her book is a lift now", Game.lift_open() and Game.poi.nodes.has(Terrace.ID) and Game.poi._prompt(Terrace.ID, Game.poi.nodes[Terrace.ID].d).contains("lift")); await wait(1.0)

func s_terrace() -> void:
	## What the terrace sounds like: a piece of its own from the moment it starts to rise, nothing of it while she fights, and it again when she is gone.
	P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; Sfx.start_music(); var cap := AudioEffectCapture.new(); cap.buffer_length = 6.0; AudioServer.add_bus_effect(0, cap); Game.settings.vol = 0.6; Game.settings.music = 1.0; Sfx.apply_volume()
	var t0: Vector2 = Geo.town(0).p; var on := func(n: int) -> bool: return Sfx.tune[Sfx.deck] == n and Sfx.gain[Sfx.deck] > 0.95
	go(0, 40, 6.0); await wait(3.0); check("while the lake is closed it is the land around that plays (%d)" % Sfx.tune[Sfx.deck], Sfx.tune[Sfx.deck] < Sfx.TITLE)
	Game.bosses_down.terms = true; Game.bosses_down.legacy = true; await wait(3.0); check("and two of the three do not change that", Terrace.I.up <= 0.0 and Sfx.tune[Sfx.deck] < Sfx.TITLE)
	Terrace.I.known = 9.0; go(0, 180, 6.0); Game.bosses_down.deepfake = true; await _until(func(): return Sfx.tune[Sfx.deck] == Sfx.TERRACE, 8.0); check("it begins while the terrace is still rising (%.2f)" % Terrace.I.up, Sfx.tune[Sfx.deck] == Sfx.TERRACE and Terrace.I.up > 0.0 and not Terrace.I.there)
	go(0, 420); await _until(func(): return Sfx.tune[Sfx.deck] < Sfx.TITLE, 9.0); check("but not for somebody far away", Sfx.tune[Sfx.deck] < Sfx.TITLE)
	await _until(func(): return Terrace.I.there, 12.0); P.global_position = Vector3(0, 3.0, 60); await _until(func(): return on.call(Sfx.TERRACE), 9.0); check("on the terrace it has a piece of its own", on.call(Sfx.TERRACE) and Sfx.mus[Sfx.deck * 2].playing and not Sfx.mus[Sfx.deck * 2 + 1].playing)
	var s: AudioStreamWAV = Sfx.mus[Sfx.deck * 2].stream; check("four minutes of it, in stereo, round and round", s.get_length() > 250.0 and s.stereo and s.loop_mode == AudioStreamWAV.LOOP_FORWARD and s.loop_begin == 0 and absi(s.loop_end - roundi(s.get_length() * s.mix_rate)) < 2)
	Sfx.clock = Sfx.PART * 6.0; await _until(func(): return Sfx.swell > 0.97, 8.0); cap.clear_buffer(); await wait(2.0); var f := cap.get_buffer(cap.get_frames_available()); var e := 0.0; var pk := 0.0
	for q in f: e += q.x * q.x; pk = maxf(pk, absf(q.x))
	e = sqrt(e / maxi(f.size(), 1)); check("which you can hear, and it never rests (rms %.3f, peak %.2f, swell %.2f)" % [e, pk, Sfx.swell], e > 0.008 and pk < 0.95 and Sfx.swell > 0.97)
	check("but not in something far below the lake", Sfx._above(Vector3(0, 3, 0)) and range(1, Geo.HIDDEN.size() + 1).all(func(r): var h := Geo.hidden(r); return not Sfx._above(Vector3(h.p.x, h.get("y", -400.0), h.p.y))))
	var l: Lady = await _lady(); await _until(func(): return Sfx.gain[Sfx.deck] <= 0.0 and Sfx.her_on, 20.0); check("when she comes, it leaves, and hers begins", l != null and Sfx.gain[Sfx.deck] <= 0.0 and Sfx.her_on)
	var m: AudioStreamWAV = Sfx.hers.stream; var back := float(m.loop_begin) / m.mix_rate; check("one recording with everything in it, and it goes back to its 29th bar (%.2f s of %.1f)" % [back, m.get_length()], m.stereo and m.get_length() > 200.0 and absf(back - 28 * 4 * 60.0 / 174.0) < 0.001 and m.loop_mode == AudioStreamWAV.LOOP_FORWARD and absi(m.loop_end - roundi(m.get_length() * m.mix_rate)) < 2)
	AudioServer.lock(); var due: float = Sfx.hers.get_playback_position() + l.intro; AudioServer.unlock(); check("its theme comes when her entrance ends (%.2f s off)" % (due - Sfx.LEAD), absf(due - Sfx.LEAD) < 0.15)
	await _until(func(): return l.intro <= 0.0 and Sfx.her > 0.94, 12.0); cap.clear_buffer(); await wait(2.0); f = cap.get_buffer(cap.get_frames_available()); e = 0.0; pk = 0.0
	for q in f: e += q.x * q.x; pk = maxf(pk, absf(q.x))
	e = sqrt(e / maxi(f.size(), 1)); check("and all of it from the first phase on (rms %.3f, peak %.2f)" % [e, pk], l.phase == 1 and Sfx.her > 0.94 and e > 0.02 and pk < 1.0)
	Sfx.hers.seek(m.get_length() - 1.0); await wait(2.0); var at_: float = Sfx.hers.get_playback_position(); check("round and round (%.1f s)" % at_, Sfx.hers.playing and at_ > back and at_ < back + 3.0)
	P.god = true; l.take(1e8, 0, Vector3.ZERO, 1); await wait(0.2); var was := Sfx.hers.get_playback_position(); await wait(Lady.BETWEEN + 1.6); at_ = Sfx.hers.get_playback_position(); check("the next phase does not start it again (%.1f s, then %.1f)" % [was, at_], l.phase == 2 and at_ > was + 5.0 and Sfx.her > 0.9)
	go(0, 420); await _until(func(): return Game.boss == null, 14.0); await _until(func(): return Sfx.tune[Sfx.deck] < Sfx.TITLE and Sfx.gain[Sfx.deck] > 0.95, 9.0); check("away from there it is the land again", Sfx.tune[Sfx.deck] < Sfx.TITLE and Game.boss == null)
	P.global_position = Vector3(0, 3.0, 60); await _until(func(): return on.call(Sfx.TERRACE), 9.0); check("and whoever returns hears it again", on.call(Sfx.TERRACE)); go(t0.x, t0.y, 1.0)

func s_ladyagain() -> void:
	## When everybody leaves her, the book opens again. And a new world knows nothing of her.
	Enemies.I.paused = true; P.bot = {"x": 1}; var l: Lady = await _lady(); l.intro = 0.05; await wait(3.0); go(0, 420); await _until(func(): return Game.boss == null, 14.0)
	check("left alone, she leaves", Game.boss == null and not Game.bosses_down.has("claude")); await wait(0.5); check("and takes her sky with her", Terrace.I.act_to == 0 and Barrage.I.count() == 0 and Terrace.I.there)
	l = await _lady(); check("she comes again", l != null); l.intro = 0.05; await wait(0.5); _drop_dead(); await wait(0.5); check("down", P.down); await wait(1.5); check("she is sorry about it (%s)" % Story.page.said.get("claude.lost", ""), Story.said("claude.lost") and Story.lament() > 2.0)
	var m := get_parent(); m.to_title(); await wait(0.6); check("nothing of her on the title screen", Terrace.I == null or Terrace.I.act_to == 0 and Terrace.I.up <= 0.0); Game.new_game(0); m.start("solo", ""); await wait(0.8); P = Game.player; P.god = true
	check("a new world has a lake again", Game.boss == null and Terrace.I.up <= 0.0 and World.I.height(0, 0) < -1.0 and (Barrage.I == null or Barrage.I.count() == 0) and not Terrace.I.dome.visible)

func s_ladyhost() -> void:
	## Pairs with s_ladyjoin: two of you, and the second one comes in the middle of it.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; var l: Lady = await _lady(); check("she is here", l != null); l.intro = 0.02; await wait(0.3); l.take(1e9, 0, Vector3.ZERO, 1); await wait(0.3)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 40.0)); await wait(9.0)
	check("second phase", l.phase == 2); l.take(1e9, 0, Vector3.ZERO, 1); await wait(9.0); check("third phase", l.phase == 3); l.take(1e9, 0, Vector3.ZERO, 1); check("and the page after that", await _until(func(): return l.phase == 4, 12.0)); await wait(6.5); l.take(1e9, 0, Vector3.ZERO, 1); check("beaten", await _until(func(): return Game.bosses_down.has("claude"), 20.0)); check("the friend leaves", await _until(func(): return Game.puppets.is_empty(), 20.0))

func s_ladyjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	var got := []; Count.tap = func(d): got.append([d, Game._wait])
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; check("the terrace is there for a friend too", await _until(func(): return Terrace.I.there, 14.0) and absf(World.I.height(5, 5) - Terrace.Y) < 0.01); P.global_position = Vector3(6, 3.0, 26)
	check("and so is she", await _until(func(): return Game.boss is Lady, 10.0)); var l := Game.boss as Lady; await wait(1.0); check("in the phase she is in, without another entrance (%d)" % l.phase, l.phase == 2 and l.intro <= 0.0 and l.cam == null); check("her sky as well", Terrace.I.act_to == 2)
	check("her shots are here (%d)" % Barrage.I.fired, await _until(func(): return Barrage.I.count() > 60, 10.0))
	Net.to_host("ehit", [[[l.eid, 1.0, 0, Vector3.ZERO]]])
	check("the next phase comes at the same time", await _until(func(): return l.phase == 3, 20.0) and Terrace.I.act_to == 3); check("the page after that as well", await _until(func(): return l.phase == 4, 30.0) and Terrace.I.act_to == 5); check("and her farewell", await _until(func(): return l.bow_t >= 0.0, 25.0))
	check("beaten for everybody", await _until(func(): return Game.bosses_down.has("claude"), 20.0)); await wait(0.5); var pl := got.filter(func(q): return q[0].e == "play"); check("counted as one game, once the host had told us about it", pl.size() == 1 and pl[0][0].m == "join" and not pl[0][1]); check("and she counts for us too", got.any(func(q): return q[0].e == "boss" and q[0].b == "claude" and q[0].l == 14)); Count.tap = Callable()

func _dodge(secs: float, still: bool, mid := Vector3.ZERO, room := 100.0) -> Array:
	## Somebody who looks a second ahead and walks where it is emptiest. How often are they hit?
	var hits := 0; var fr := 0; var t := 0.0; var most := 0; var B := Barrage.here(); var C := Combat.I; P.yaw = 0.0; var keys := {}
	while t < secs:
		await get_tree().physics_frame; t += get_physics_process_delta_time(); fr += 1; P.yaw = 0.0; if not B.is_processing(): B._process(get_physics_process_delta_time())
		P.hp = P.max_hp; P.down = false; most = maxi(most, B.count() + C.foes)
		if P.shaken > 0.0 and P.shaken > P.get_meta("sh", 0.0): hits += 1
		P.set_meta("sh", P.shaken)
		if still or fr % 6: continue
		var best := 1e9; var c := P.center(); var leap: bool = C.rings.any(func(g): var x: float = Vector2(c.x - g.pos.x, c.z - g.pos.z).length() - g.r; return g.c.team == 1 and x > 0.0 and x < g.sp * 0.24)
		var shots := C.projs.filter(func(q): return q.c.team == 1 and not q.dead and q.pos.distance_squared_to(c) < 900.0)
		for k in 17:
			var a := (k - 1) * TAU / 8.0; var run := k > 8; var u := Vector3.ZERO if k == 0 else Vector3(sin(a), 0, cos(a)); var sp := 12.0 if run else 8.0; var bad := maxf(Vector2(c.x + u.x * 8.0 - mid.x, c.z + u.z * 8.0 - mid.z).length() - room, 0.0) * 0.05 + 0.02 * int(run)
			for q in 7:
				var s := 0.12 + q * 0.13; var p := c + u * sp * s; var near := B.touch(p, B.now + s)
				if not near.is_empty(): bad += (6.0 if near[0] <= 0.05 else 0.5 * (0.55 - near[0])) * (1.4 - s)
				for z in shots: var o: Vector3 = z.pos + z.vel * s - p; if o.length() < 1.3: bad += 5.0 * (1.4 - s)
				for z in C.teles:
					if z.get("dmg", 0.0) <= 0.0 or absf(z.dur - z.t - s) > 0.14: continue
					var o: Vector3 = p - z.pos; o.y = 0.0
					if z.has("len"): var al := clampf(o.dot(z.dir), 0.0, z.len); bad += 5.0 if (o - z.dir * al).length() < z.w + 0.9 else 0.0
					else: bad += 5.0 if o.length() < z.r + 0.6 else 0.0
			if bad < best: best = bad; keys = {"x": 1} if k == 0 else {KEY_W: u.z < -0.3, KEY_S: u.z > 0.3, KEY_A: u.x < -0.3, KEY_D: u.x > 0.3, Game.KEYS["dash"][0]: run}
		keys[KEY_SPACE] = leap; P.bot = keys
	return [hits, most]

const TALE_C := preload("res://core/tales/claude.gd")
func _opus(part: int, beat := 0) -> Lady:
	## In the middle of that movement, with the clock as far as she needs it for what comes next.
	Ploy.pace = true; Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; var l: Lady = await _lady(); l.intro = 0.02; await wait(0.3); if part > 1: l._turn(part); l.rest_t = 0.05; await wait(0.3)
	l.hp = l.maxhp * (Lady.PARTS[part - 1] - 0.001); l.opus().beat = beat; l.opus().part_t = 70.0; return l
func _put(at: Vector3) -> void: P.global_position = Vector3(at.x, Terrace.Y + 0.1, at.z); P.velocity = Vector3.ZERO
func _over(l: Lady) -> void:
	await _until(func(): return not l.ploy.on, 25.0); l.open_t = 0.0; l.opus().gap = 0.0

func s_opuslook() -> void:
	## For the eye. LOOK=wish,token,dark,again,mock,words,turn,twin,sides,choir
	for k in OS.get_environment("LOOK").split(","):
		var part: int = {"wish": 1, "token": 1, "dark": 2, "sides": 2, "again": 3, "mock": 3}.get(k, 4); var l: Lady = Game.boss if is_instance_valid(Game.boss) else await _opus(part); var o := l.opus(); if l.phase != part: l._turn(part); l.rest_t = 0.05; await wait(3.5)
		o.gap = 99.0; P.set_physics_process(false); _put(Vector3(0, 0, 24)); l.queue.clear(); l.bag.clear(); l.act_cd = 99.0; l._clear(); Barrage.I.wipe()
		match k:
			"wish": o.wish()
			"token", "dark", "again": o.piece(k)
			"mock": l._next(4)
			"choir": o.gap = 0.0; o.beat = 0; l.hp = l.maxhp * 0.12; o._come()
			_: l.act_cd = l._spell(k)
		for t in {"again": [1.5, 1.2, 1.6, 1.2, 1.0], "mock": [1.5, 1.7, 2.4, 1.0, 1.2, 4.5], "choir": [2.4, 1.3, 4.5, 8.0, 5.5, 3.0], "token": [1.0, 1.2, 2.0], "dark": [1.2, 3.0], "wish": [1.0, 2.0]}.get(k, [1.4, 1.5, 1.6, 1.6]): await wait(t); face(l.center() + Vector3(0, 1.5, 0)); await snap()
		print("  -- %s: %d in the air, %d fps" % [k, Barrage.I.count(), Engine.get_frames_per_second()]); if o.on: o.finish(-1)
		await wait(0.3)
func s_opus0() -> void:
	## How she may help: take it, say nothing, or say no.
	var l: Lady = await _opus(1); var o := l.opus(); o.part_t = 5.0; l.take(1e9, 0, Vector3.ZERO, 1); await wait(0.2); check("too early: she finishes her thought first (%s)" % o.kind, o.on and o.kind == "hold" and l.phase == 1 and l.hpf > 0.9); l.take(1e9, 0, Vector3.ZERO, 1); check("and nothing gets through", l.hpf > 0.9)
	o.left = 0.05; o.part_t = 70.0; await _until(func(): return o.kind == "wish", 6.0); check("then she asks how she may help", o.on and o.offers.size() == 4 and o.offers[3] == "no" and not o.offers.slice(0, 3).any(func(k): return k == "no")); await wait(0.6); check("nobody shoots while you choose (%d)" % Barrage.I.count(), Barrage.I.count() == 0)
	o.offers[1] = "might"; var d0 := Game.dmg_mult(); _put(o.spots[1]); check("whoever stands in a circle has chosen", await _until(func(): return Opus.has("might"), 5.0) and not o.on); check("you get it (x%.2f)" % (Game.dmg_mult() / d0), absf(Game.dmg_mult() / d0 - 1.3) < 0.02); check("and she gets her share", absf(l.barrage.dm / l.dm - 1.0) < 0.01)
	o.beat = 0; o.gap = 0.0; o.due = true; await _until(func(): return o.kind == "wish", 4.0); check("what you have is not offered again", not "might" in o.offers); _put(l.arena + Vector3(40, 0, 40)); o.left = 0.3; var n := Opus.boon.size(); await wait(0.6); check("who says nothing has said yes", Opus.boon.size() == n + 1); var face_ := Node3D.new(); add_child(face_); Lady.doll(face_); face_.queue_free(); check("a portrait of her takes nothing away", Opus.boon.size() == n + 1)
	o.beat = 0; o.gap = 0.0; o.due = true; await _until(func(): return o.kind == "wish", 4.0); _put(o.spots[3]); check("no, thank you", await _until(func(): return o.nos == 1, 5.0) and Opus.boon.size() == n + 1); check("leaves her wide open (%.1f s)" % l.open_t, l.open_t > 5.0 and l.armor_at(Vector3.ZERO) == 2.0 and not l.sealed()); var h := l.hp; l.take(l.maxhp * 0.01, 0, Vector3.ZERO, 1); check("and she can be hurt", l.hp < h)
	l.hp = l.maxhp * 0.9; await wait(1.0); var q := Barrage.I.fired; await wait(1.0); check("she does nothing meanwhile", Barrage.I.fired == q)
	Enemies.I.despawn(l); await wait(0.5); check("everything granted is gone with her", Opus.boon.is_empty() and Terrace.I.gloom == 0.0)

func s_opus1() -> void:
	## The centrepieces of the first two movements.
	var l: Lady = await _opus(1, 1); var o := l.opus(); l.take(1e9, 0, Vector3.ZERO, 1); check("she looks for a word", await _until(func(): return o.kind == "token" and not o.words.is_empty(), 5.0)); var h := l.hp
	var w: Work = o.works.filter(func(x): return o.words[x.no] == 2)[0]; w.take(1e12, 0, Vector3.ZERO, 1); await wait(0.1); check("the wrong one only makes it worse", o.have == 0.0 and w.dead if is_instance_valid(w) else o.have == 0.0)
	for i in 3: check("word %d" % (i + 1), await _until(func(): return not o.words.is_empty() or not o.on, 4.0)); var r: Work = o.works.filter(func(x): return is_instance_valid(x) and not x.dead and o.words[x.no] == 1)[0]; r.take(1e12, 0, Vector3.ZERO, 1); await wait(0.05)
	await wait(0.3); check("three words, and she is wide open", not o.on and l.open_t > 4.0); await _over(l)
	l._turn(2); l.rest_t = 0.05; await wait(0.3); o.beat = 1; o.part_t = 70.0; l.take(1e9, 0, Vector3.ZERO, 1); check("she forgets who you are", await _until(func(): return o.kind == "dark", 5.0)); await wait(1.2); check("it is dark (%.2f)" % o.gloom, o.gloom > 0.9 and World.I.env.fog_depth_end < 30.0)
	P.god = false; P.hp = P.max_hp; Game.hearts = 8; _put(o.mid + Vector3(0, 0, 32)); o.out_t = 0.0; await wait(1.5); var hp := P.hp; await wait(1.9); check("the dark hurts after a while (%d)" % (hp - P.hp), P.hp < hp or P.down); P.god = true; P.hp = P.max_hp
	for x in o.works.duplicate(): var no: int = x.no; _put(x.global_position); check("a memory is lit", await _until(func(): return not o.on or o.by_no(no).spent, 3.0)); check("and it is safe there", not o.on or o.lit_at(P.global_position))
	await wait(0.4); check("she remembers", not o.on and l.open_t > 4.0); await wait(1.5); check("and the light comes back", o.gloom < 0.05)

func s_opus2() -> void:
	## Once more, please. And then the one thing she cannot do again.
	var l: Lady = await _opus(3, 1); var o := l.opus(); l.take(1e9, 0, Vector3.ZERO, 1); check("she wants to try that again", await _until(func(): return o.kind == "again", 5.0)); P.god = false; Game.hearts = 8
	for i in 3:
		if not await _until(func(): return o.ring.is_finite() and o.n == 1, 6.0): break
		var good := i != 1; _put(o.ring if good else o.ring + Vector3(16, 0, 0)); var at := P.global_position; P.god = true; await _until(func(): return not o.ghosts.is_empty(), 4.0); await wait(0.5); _put(o.mid + Vector3(-20, 0, 20)); await _until(func(): return o.n == 4, 4.0); await get_tree().physics_frame; check("back to where the bell found you (%.1f m)" % Opus.flat(P.global_position, at), Opus.flat(P.global_position, at) < 2.5); P.god = false; P.hp = P.max_hp; P.iframe = 0.0; Barrage.I.wipe(); await _until(func(): return o.n != 4 or not o.on, 3.0); await wait(0.1); check("the circle holds" if good else "outside it does not (%d of %d)" % [P.hp, P.max_hp], (P.hp >= P.max_hp * 0.95) == good); P.god = true
	await wait(0.3); check("two of three are enough", not o.on and l.open_t > 4.0); await _over(l)
	o.part_t = 90.0; l.take(1e9, 0, Vector3.ZERO, 1); await wait(0.6); l.take(1e9, 0, Vector3.ZERO, 1); await _until(func(): return l.mock_t >= 0.0, 4.0); check("she takes a bow (%d)" % l.phase, l.mock_t >= 0.0 and l.phase == 3 and Terrace.I.act_to == 4); await wait(2.0); var h := l.hp; l.take(1e9, 0, Vector3.ZERO, 1); check("nothing can hurt her meanwhile", l.hp == h and l.bow_t < 0.0)
	check("there is one more page", await _until(func(): return l.phase == 4, 9.0) and Terrace.I.act_to == 5); await wait(Lady.BETWEEN + 1.5); check("and she writes on it", l.card in ["words", "twin", "turn", "think", "bloom", "mandala", "compact", "burnrate"] and Barrage.I.count() > 30)

func s_opus3() -> void:
	## The end: everybody says it, the music stops, and somebody has to walk up to her.
	var l: Lady = await _opus(4); var o := l.opus(); l.take(1e9, 0, Vector3.ZERO, 1); await wait(0.2); check("everybody you have met is on the way (%d)" % o.choir.size(), o.choir.size() >= 6 and l.last_word and o.singing); var n := o.choir.size(); var h := l.hp
	l.take(1e9, 0, Vector3.ZERO, 1); check("she does not fall before all of them have said it", l.hp > 0.0 and l.bow_t < 0.0); await _until(func(): return o.swell == 2, 9.0); check("one by one (%d left)" % o.choir.size(), o.choir.size() == n - 2 and l.hp < h and o.props.size() == 2)
	check("then everything stands still", await _until(func(): return o.still, 40.0)); await wait(0.6); var c := Barrage.I.count(); check("the storm hangs in the air (%d)" % c, c > 100); await wait(1.5); check("and stays there", absi(Barrage.I.count() - c) < 20 and Barrage.I.rate < 0.05)
	_put(l.position + Vector3(0, 0, 40)); await wait(0.1); l.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.1); check("from far away nothing happens any more", l.bow_t < 0.0); _put(l.position + Vector3(0, 0, 6)); await wait(0.1); l.take(1.0, 0, Vector3.ZERO, P.pid); await wait(0.2); check("but from close by, one word is enough", l.bow_t >= 0.0 and Barrage.I.count() == 0)
	check("and she is beaten", await _until(func(): return Game.bosses_down.has("claude"), 15.0))

func s_opushost() -> void:
	## Pairs with s_opusjoin: the second one comes while it is dark, and then has a part in everything.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; var l: Lady = await _opus(2); var o := l.opus(); o._grow("might"); o.gap = 99.0; o.piece("dark"); o.left = 400.0; o.secs = 400.0
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 60.0)); _put(o.mid + Vector3(0, 0, 4)); o.left = 400.0
	check("the friend lights all four", await _until(func(): return not o.on, 40.0) and l.open_t > 3.0); await wait(2.0)
	o.wish(); _put(o.spots[3]); o.left = 30.0; check("both say no", await _until(func(): return o.nos == 1, 25.0)); await wait(1.5)
	o.piece("token"); o.left = 90.0; o.secs = 90.0; check("the friend finds the words", await _until(func(): return not o.on, 60.0) and l.open_t > 3.0); await wait(1.5); l._turn(3); await wait(1.5); l.rest_t = 0.1; await wait(0.5); o.gap = 99.0
	_put(o.mid); o.piece("again"); await _until(func(): return o.ring.is_finite(), 5.0); _put(o.ring); await _until(func(): return o.n == 4, 9.0); await wait(0.1); check("back in the circle", Opus.flat(P.global_position, o.ring) < 3.0); await _until(func(): return not o.on, 20.0)
	l._next(4); check("one more page", await _until(func(): return l.phase == 4, 12.0)); await wait(Lady.BETWEEN + 0.5); o.gap = 0.0; l.hp = l.maxhp * 0.12; o._come(); check("everything stands still", await _until(func(): return o.still, 50.0)); _put(l.position + Vector3(0, 0, 50))
	check("and the friend goes to her", await _until(func(): return l.bow_t >= 0.0, 30.0)); check("beaten", await _until(func(): return Game.bosses_down.has("claude"), 20.0)); await wait(3.0)

func s_opusjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; await _until(func(): return Terrace.I.there, 14.0); _put(Vector3(6, 0, 26)); check("she is here", await _until(func(): return Game.boss is Lady, 10.0)); var l := Game.boss as Lady; var o := l.opus()
	check("it is dark for a friend as well", await _until(func(): return o.on and o.kind == "dark" and o.works.size() == 4, 6.0)); check("and what was granted before counts", Opus.has("might")); await wait(1.5); check("gloom %.2f" % o.gloom, o.gloom > 0.9)
	for i in 4:
		var w := o.by_no(i); if w: _put(w.global_position); await _until(func(): return not o.on or o.by_no(i) == null or o.by_no(i).spent, 6.0)
	check("all of them are lit", await _until(func(): return not o.on, 5.0) and l.open_t > 2.0)
	check("how may she help", await _until(func(): return o.kind == "wish" and o.spots.size() == 0 and o.props.size() == 12, 15.0)); _put(o.props[9].position); check("no", await _until(func(): return not o.on and l.open_t > 3.0, 25.0))
	for i in 3:
		if not await _until(func(): return o.kind == "token" and o.ask >= 0 and o.works.any(func(x): return is_instance_valid(x) and not x.dead), 20.0): break
		await wait(0.4); var right: String = Loc.t(TALE_C.TOKENS[o.ask][1]); for w in o.works.duplicate():
			if is_instance_valid(w) and w.kind == "word" and w.rig.find_children("*", "Label3D", true, false).any(func(x): return x.text == right): Net.to_host("ehit", [[[w.eid, 1e12, 0, Vector3.ZERO]]])
		await wait(1.0)
	check("the words were right", await _until(func(): return not o.on and l.open_t > 0.0, 12.0))
	await _until(func(): return o.kind == "again" and not o.ghosts.is_empty(), 25.0); var at := P.global_position; check("a ghost of me stands there", o.ghosts.has(P.pid) and o.ghosts.size() == 2); await wait(0.5); _put(o.mid + Vector3(22, 0, 22)); await wait(2.0); check("and I am back (%.1f m)" % Opus.flat(at, P.global_position), Opus.flat(at, P.global_position) < 3.0)
	check("one more page for me too", await _until(func(): return l.phase == 4, 40.0)); check("everybody says it", await _until(func(): return o.swell >= 3, 40.0)); check("it stands still", await _until(func(): return o.still, 50.0)); await wait(1.0); _put(l.position + Vector3(0, 0, 6)); await wait(0.6); Net.to_host("ehit", [[[l.eid, 1.0, 0, Vector3.ZERO]]])
	check("and I had the last word", await _until(func(): return l.bow_t >= 0.0, 10.0)); check("beaten for everybody", await _until(func(): return Game.bosses_down.has("claude"), 20.0))

func s_opusleft() -> void:
	## Whoever was the host has left, at the worst moments. Somebody else goes on from what everybody knows.
	var l: Lady = await _opus(2, 1); var o := l.opus(); o.piece("dark"); await wait(0.8); l.saved = l.state(); l.take_over(); await wait(0.3); check("the light is back, and she goes on", not o.on and o.beat == 1 and l.phase == 2); await _until(func(): return Barrage.I.count() > 50, 8.0); check("with her next spell", l.card != "")
	l._turn(3); l.rest_t = 0.05; await wait(0.3); l.hp = l.maxhp * Lady.PARTS[3]; l.hpf = Lady.PARTS[3]; l._next(4); await wait(2.0); l.saved = l.state(); l.take_over(); check("there is still one more page", await _until(func(): return l.phase == 4, 12.0) and Terrace.I.act_to == 5); await wait(Lady.BETWEEN + 0.5)
	o.gap = 0.0; l.hp = l.maxhp * 0.11; o._come(); await _until(func(): return o.swell == 2, 12.0); l.saved = l.state(); l.take_over(); check("the others still come", await _until(func(): return o.still, 40.0)); l.saved = l.state(); l.take_over(); await wait(1.0); check("and it stays quiet", o.still and l.bow_t < 0.0 and Barrage.I.rate < 0.05); _put(l.position + Vector3(0, 0, 6)); l.take(1.0, 0, Vector3.ZERO, P.pid); await wait(0.2); check("until somebody is there", l.bow_t >= 0.0)

func s_opusdance() -> void:
	## For tuning, by hand: how often do the centrepieces and the last stand hit somebody who stands still, and somebody who walks and answers nothing?
	var l: Lady = await _opus(1); var o := l.opus(); P.god = false; Game.hearts = 8
	for k in ["token", "dark", "again", "choir"]:
		var part: int = {"token": 1, "dark": 2, "again": 3, "choir": 4}[k]; if l.phase != part: l._turn(part); l.rest_t = 0.05; await wait(0.3)
		var r := []; for still in [true, false]:
			if o.on: o.finish(-1)
			l.queue.clear(); l._clear(); Barrage.I.wipe(); await wait(0.3); P.global_position = Vector3(0, Terrace.Y + 0.1, 24); P.bot = {"x": 1}; P.hp = P.max_hp; o.gap = 99.0; l.act_cd = 99.0
			if k == "choir": l.hp = l.maxhp * 0.11; o.gap = 0.0; o._come()
			else: o.piece(k)
			r.append(await _dodge(17.0, still))
		print("  %-8s standing %2d hits, walking %2d in 17 s, %4d in the air" % [k, r[0][0], r[1][0], maxi(r[0][1], r[1][1])])

func s_pacelady() -> void:
	## How long it takes somebody with no end of damage. What can be answered is answered, and the last steps are taken.
	Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; var l: Lady = await _lady(); l.intro = 0.02; await wait(0.1); var o := l.opus(); var t0 := l.bt; var when := {}; Engine.time_scale = float(OS.get_environment("FAST")) if OS.get_environment("FAST") != "" else 4.0
	while is_instance_valid(l) and l.bow_t < 0.0 and l.bt - t0 < 900.0:
		await get_tree().physics_frame; var tag := "%d%s" % [l.phase, ":still" if o.still else ":choir" if o.singing else ":" + o.kind if o.on else ":mock" if l.mock_t >= 0.0 else ""]; if not when.has(tag): when[tag] = l.bt - t0; print("  -- %6.1f s  %s  %d%%" % [l.bt - t0, tag, l.hpf * 100.0])
		if o.still: _put(l.position + Vector3(0, 0, 5))
		l.take(l.maxhp * 0.02, 0, Vector3.ZERO, P.pid)
	Engine.time_scale = 1.0; var all := l.bt - t0; print("  -- over after %.0f s" % all); check("nobody is through with her sooner than that (%.0f s)" % all, all > 300.0 and all < 480.0)

func s_ladydance() -> void:
	## For tuning, by hand, nothing passes or fails: how often does each of her spells hit? LADY=0/4: the first of four parts. Somebody standing still against somebody who walks, without jumping or dashing.
	Enemies.I.paused = true; var l: Lady = await _lady(); l.intro = 0.02; await wait(0.2); var part := OS.get_environment("LADY"); var n := 0; var sum := [0, 0]; Game.hearts = 8; P.hp = P.max_hp; var way := int(part.get_slice("/", 1)) if "/" in part else 1
	for ph in [1, 2, 3, 4]:
		for k in Lady.CARDS:
			if not ph in Lady.CARDS[k][1] and not (k == "last" and ph == 4): continue
			if OS.get_environment("ONLY") != "" and not k in OS.get_environment("ONLY").split(","): continue
			n += 1; if way > 1 and n % way != int(part.get_slice("/", 0)): continue
			if l.phase != ph: l._turn(ph); l.rest_t = 0.02; await wait(0.1)
			var r := []
			for still in [true, false]: l.queue.clear(); l._clear(); Barrage.I.wipe(); await wait(0.3); P.global_position = Vector3(0, Terrace.Y + 0.1, 24); P.bot = {"x": 1}; P.shaken = 0.0; l.act_cd = l._spell(k) + 5.0; r.append(await _dodge(l.act_cd - 5.0, still))
			sum[0] += r[0][0]; sum[1] += r[1][0]; print("  %d %-12s standing %2d hits, walking %2d, %4d in the air" % [ph, k, r[0][0], r[1][0], maxi(r[0][1], r[1][1])])
			check("%s is loud enough" % k, maxi(r[0][1], r[1][1]) > 120)
	print("DANCE claude: standing %d hits, walking %d" % sum)

func s_dance0() -> void: await _dance(0)
func s_dance1() -> void: await _dance(1)
func s_dance2() -> void: await _dance(2)
func s_dance3() -> void: await _dance(3)
func s_dance4() -> void: await _dance(4)
func s_dance5() -> void: await _dance(5)
func s_dance6() -> void: await _dance(6)
func s_dance7() -> void: await _dance(7)
func s_dance8() -> void: await _dance(8)
func s_dance9() -> void: await _dance(9)
func s_dance10() -> void: await _dance(10)
func s_dance11() -> void: await _dance(11)
func s_dance12() -> void: await _dance(12)
func s_dance13() -> void: await _dance(13)
func _dance(part: int) -> void:
	## The same for another boss, all eight attacks of it. Nobody may be harder than she is, not even in the city: she hits somebody who walks 2.5
	## times a spell and somebody who does not move 6.8 times. DANCE_LEVEL: as deep as that level, counted from 0. Without it, as deep as it gets. DANCE_PHASE=2: only the attacks of that half.
	var lv := float(OS.get_environment("DANCE_LEVEL")) if OS.has_environment("DANCE_LEVEL") else 10.0; Enemies.I.paused = true; P.max_hp = 1e6; P.hp = 1e6; seed(part + 5)
	for id in [Boss.ACTS.keys()[part]]:
		_haste(1); Barrage.here().set_process(true); Enemies.I.clear(); Combat.I.clear(); var r := Geo.HIDDEN.map(func(h): return h.boss).find(id) + 1; var c: Vector3
		if r > 0: _realm(r, Vector3(Geo.HIDDEN[r - 1].at.x, 6.0 if r == 3 else 0.0, Geo.HIDDEN[r - 1].at.y + 20)); c = World.I.stand(Geo.hidden(r)); Weather.I.change(Geo.HIDDEN[r - 1].b, "clear", 900.0)
		else: var ar: Dictionary = Geo.arena("hoa" if Geo.GUEST.has(id) else id); go(ar.p.x, ar.p.y + 18.0, 1.0); c = Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y); Weather.I.change(ar.b, "clear", 900.0)
		await wait(0.2); var b: Boss = Enemies.I.spawn("boss:" + id, c, 0.0); await wait(2.4); await _hear_out(b); var from := P.global_position; b.edge = Tricks.press(lv); b.heat = Tricks.heat(lv); b.rush = Floors.rush(lv); _haste(6); Barrage.I.set_process(false); var sum := [0, 0]; var top := 0; var n := 0      # the shots are judged at every step here, not at every picture
		for ph in Boss.ACTS[id].size(): for a in Boss.ACTS[id][ph]:
			if OS.has_environment("DANCE_PHASE") and int(OS.get_environment("DANCE_PHASE")) != ph + 1: continue
			var out := []; var secs := 0.0
			for still in [true, false]:
				if b is Persona: b.met = true; b.rest_t = 0.0; b.leap.clear(); b.last_word = true
				b.queue.clear(); Combat.I.clear(); b._act("mode", [""]); b.winding = false; b.shell_t = 0.0; b.hop = 0.0; b.goal = Vector3.ZERO; b.phase = ph + 1; b.trick_t = 99.0; b.act_cd = 99.0; b.wave = 3; b.hp = b.maxhp * 0.9; b.target = P; b.stun = 0.0
				Enemies.I.units.filter(func(e): return not e.boss).map(func(e): Enemies.I._remove(e)); if not id in Boss.SNAKES: b.position = c
				P.global_position = from; P.velocity = Vector3.ZERO; P.shaken = 0.0; P.iframe = 0.0; P.bot = {"x": 1}; await get_tree().physics_frame; secs = b.call("_a_" + a); out.append(await _dodge(secs, still, c, Geo.arena(id).r * 0.8))
			sum[0] += out[0][0]; sum[1] += out[1][0]; top = maxi(top, maxi(out[0][1], out[1][1])); n += 1; print("  %-11s %d %-13s %.1f s, standing %2d hits, walking %2d, %4d in the air" % [id, ph + 1, a, secs, out[0][0], out[1][0], maxi(out[0][1], out[1][1])])
		print("DANCE %-11s level %2d: standing %.1f hits an attack, walking %.1f, %4d in the air at most" % [id, int(lv) + 1, sum[0] / float(n), sum[1] / float(n), top])
	_haste(1); Barrage.I.set_process(true); Enemies.I.clear(); Combat.I.clear()

func s_realmacts() -> void:
	## Every attack of a hidden boss, one after the other, while standing still. What does each one cost?
	var r := 1; for a in OS.get_cmdline_user_args(): if a.begins_with("--r="): r = int(a.trim_prefix("--r="))
	var id: String = Geo.HIDDEN[r - 1].boss; Enemies.I.paused = true; _realm(r, Vector3(Geo.HIDDEN[r - 1].at.x, 6.0 if r == 3 else 0.0, Geo.HIDDEN[r - 1].at.y + 20)); Weather.I.change(Geo.HIDDEN[r - 1].b, "clear", 900.0); await wait(0.3)
	var b: Boss = Enemies.I.spawn("boss:" + id, World.I.stand(Geo.hidden(r)), 12.0); P.max_hp = 1e6; P.hp = 1e6; await wait(2.4); await _hear_out(b)
	print("  health ", int(b.maxhp), " (the last boss has ", Boss.health("algorithm"), ")  hits for x", snappedf(b.dm, 0.01)); b.hp = b.maxhp * 0.8
	for ph in [1, 2]:
		b.phase = ph
		for a in Boss.ACTS[id][ph - 1]:
			P.hp = 1e6; b.queue.clear(); var t: float = b.call("_a_" + a); b.act_cd = 99.0; await wait(minf(t * 0.55, 2.2)); if ph == 2: await snap()
			await wait(maxf(t * 0.9 - 2.2, 0.8)); print("  ", a, " ", ph, ": ", int(1e6 - P.hp), " in ", snappedf(t, 0.1), " s")
		Enemies.I.units.filter(func(e): return not e.boss).map(func(e): Enemies.I.despawn(e))

func check(n: String, ok: bool, mouse := false) -> void:
	if mouse and blind: skip(n, "a real mouse"); return
	if not ok: fails += 1
	print("  ", "ok   " if ok else "FAIL ", n)

func seen(n: String, ok: bool) -> void:      # what only a drawn picture can show
	if blind: skip(n, "a real picture")
	else: check(n, ok)
func skip(n: String, why: String) -> void: skips += 1; print("  skip ", n, " (needs ", why, ")")

func s_econ() -> void:
	Enemies.I.paused = true; Game.gold = 2000; var poi := Game.poi; P.god = true
	var find := func(t: String, far := true) -> Dictionary:
		for id in poi.nodes: if poi.nodes[id].d.t == t and not poi.nodes[id].d.get("roof", false) and not poi.nodes[id].d.get("camp", false): return poi.nodes[id].d
		return {}
	var c: Dictionary = find.call("chest"); P.global_position = c.p + Vector3(1.6, 0.4, 0); await wait(0.3)
	check("chest prompt: " + str(poi.near.get("text", "none")), poi.near.has("id")); await snap(); var before := Game.inv.duplicate(); var g := Game.gold; poi.use(); await wait(2.2)
	check("chest pays out and charges", Game.inv != before and Game.gold < g); check("chest cannot be reopened", not (poi.near.has("id") and poi.near.d.t == "chest"))
	for id in [_first_shop()]:
		var e: Dictionary = poi.stock[id].list[0]; P.global_position = e.p + Vector3(0, 0.3, 1.2).rotated(Vector3.UP, poi.stock[id].d.yaw); P.yaw = poi.stock[id].d.yaw; P.pitch = -0.15; break
	await wait(0.6); check("shop prompt: " + str(poi.near.get("text", "none")), poi.near.has("buy")); await snap(); g = Game.gold; poi.use(); await wait(0.2); check("shop purchase", Game.gold < g)
	for id in [_first_shop()]:
		var sd := 1; while not Game.HEARTS.has(poi.stock[id].list[-1].it): poi._shelve(id, sd, 0.0, 0); sd += 1
		var e: Dictionary = poi.stock[id].list[-1]; P.global_position = e.p + Vector3(0, 0.3, 1.2).rotated(Vector3.UP, poi.stock[id].d.yaw); await wait(0.4); var mh: float = P.max_hp; var pr: int = e.price; check("heart on the shelf for %d: %s" % [pr, poi.near.get("text", "none")], Game.HEARTS.has(poi.near.get("it"))); await snap(); poi.use(); await wait(0.2)
		check("a bought heart adds what it says and the next costs more", is_equal_approx(P.max_hp, mh + Game.HEART_HP[e.it]) and Pois.heart_price(e.it) > pr); break
	var ga: Dictionary = find.call("gacha"); P.global_position = ga.p + Vector3(0, 0.4, 2); for k in 30: if not str(poi.near.get("text", "")).begins_with("Pull"): await wait(0.1)
	check("gacha prompt: " + str(poi.near.get("text", "none")), str(poi.near.get("text", "")).begins_with("Pull")); g = Game.gold; poi.use(); await wait(1.5); check("gacha", Game.gold < g)
	var st: Dictionary = find.call("station"); P.global_position = st.p + Vector3(0, 0.4, 2); await wait(0.4); check("station unlocks", Game.stations.size() >= 1); poi.use(); await wait(0.2); check("metro map opens", Game.ui.map.visible and Game.ui.map.travel); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pad: Dictionary = poi.pads[0]; P.global_position = pad.p + Vector3(0, 0.3, 0); var y: float = pad.p.y; var top := y
	for i in 100: await get_tree().physics_frame; top = maxf(top, P.global_position.y)
	check("launch pad reaches its roof (%.1f m of %.1f)" % [top - y, pad.v * pad.v / 48.0 - 5.0], top - y > pad.v * pad.v / 48.0 - 5.0)
	var ar: Dictionary = find.call("arcade"); P.global_position = ar.p + Vector3(0, 0.4, 2); await wait(0.3); poi.use(); await wait(1.2); await snap(); await wait(4.4); var n := Enemies.I.units.filter(func(e): return not e.is_dummy()).size(); check("arcade wave spawns (%d)" % n, n >= 5); await snap()
	var prize := []; Net.on("haul", func(_f: int, m: Array) -> void:
		if m[0].distance_to(ar.p + Vector3.UP * 2) < 0.1: prize.append_array(m[2])
		Game.spawn_drop(m[0], m[1], m[2], m[3], false, true))
	for e in Enemies.I.units.duplicate(): e.take(1e6, 0, Vector3.ZERO, 1)
	await wait(1.8); for e in Enemies.I.units.duplicate(): e.take(1e6, 0, Vector3.ZERO, 1)
	await wait(1.2)
	check("arcade prize drops (%d)" % prize.size(), prize.size() in [1, 2])
	Game.hearts = 1; Game.perks = ["cardio"]; Game.my_bosses = {"hermit": true}; Game.recompute(); equip(0, ["zap", "", "dmg"]); Game.save(); var inv := Game.inv.duplicate(); Game.reset_profile(); Game.load_save()
	check("save and load", Game.inv == inv and Game.hearts == 1 and Game.my_bosses.has("hermit") and Game.powers[0].slots[2] == "dmg" and Game.powers[0].slots.size() == 10); Game.reset_profile(); Game.save()
	Game.run["lives"] = true; P.god = false; P.hurt(1e6, 0, Vector3.ZERO, null, true); check("death", P.down); await wait(4.6); check("respawn", not P.down and P.hp > 0); await snap()

func s_inks() -> void:
	## Pictures of what everybody fires: INKS=0/8, the first of eight parts of all monsters, then what elites do. Nothing to check, only to look at.
	Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; Weather.I.change(0, "clear", 900.0); World.I.tod = 0.42; go(-40, 330, 1.0); await wait(0.5); var at := P.global_position; var part := OS.get_environment("INKS").split("/"); var i := -1
	for k in Signs.INK.keys() + Tricks.ELITES:
		i += 1; if part.size() == 2 and i % int(part[1]) != int(part[0]): continue
		Enemies.I.clear(); Combat.I.clear(); P.global_position = at; P.velocity = Vector3.ZERO; var el: bool = k in Tricks.ELITES; var e := Enemies.I.spawn("suit" if el else k, at + Vector3(0, 1 + 4 * int(not el and EnemyDB.E[k].ai == "fly"), -17), 9.5, 4 + i % 4 if el else -1); e.trick_t = 99.0; e.idle_t = 99.0; e.power.pot.delay = 99.0; e.dash_t = 99.0; e.target = P; e.aim_dir = (P.center() - e.center()).normalized(); face(e.center() + Vector3.UP); Tricks.play(e, k if el else Tricks.SIGN)
		await wait(1.25); print("  ink %02d %s" % [shots.size(), k]); await snap()

func s_camps() -> void:
	## Half as many camps again in every region, none on top of another, and the map keeps its stamp. Then one of each tier, and what a volley costs.
	var E := Enemies.I; var old: Array = E.camps.filter(func(c): return c.id < Extras.CAMPS); var t0 := Time.get_ticks_usec(); Camps._made = []; var new := Camps.more(old); print("  %d camps and %d more, found in %.0f ms" % [old.size(), new.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	var few := []; var tight := 999.0; var tiers := {}; for b in Geo.MAIN: var n := old.filter(func(c): return c.b == b and Geo.where(c.p + Vector3.UP) == 0).size(); var m := new.filter(func(c): return c.b == b).size(); print("    %-16s %d + %d" % [Geo.BIOME_NAME[b], n, m]); if m < n * 0.4: few.append(Geo.BIOME_NAME[b])
	for c in new: for o in E.camps: if o.id != c.id and Geo.where(o.p) == 0: tight = minf(tight, c.p.distance_to(o.p))
	check("half as many again in every region %s" % str(few), few.is_empty()); check("with room between them (%.0f m)" % tight, tight > 80.0); check("everybody finds the same", new.map(func(c): return c.p) == E.camps.filter(func(c): return c.id >= Extras.CAMPS).map(func(c): return c.p))
	for c in E.camps: tiers[E.tier_of(c)] = tiers.get(E.tier_of(c), 0) + 1
	print("  tiers ", tiers); check("camps of all four tiers", tiers.size() == 4); P.god = true; Game.stats.time = 200; Weather.I.change(0, "clear", 900.0); E.boss = null
	for t in [1, 2, 3, 4]:
		var l: Array = E.camps.filter(func(c): return E.tier_of(c) == t and Geo.where(c.p + Vector3.UP) == 0 and (t == 1 or c.id >= Extras.CAMPS)); if l.is_empty(): l = E.camps.filter(func(c): return E.tier_of(c) == t)
		var c: Dictionary = l[0]; E.paused = true; E.clear(); go(c.p.x, c.p.z + 14, 1.0); await wait(0.3); face(c.p + Vector3.UP); E.paused = false; await _until(func(): return c.live, 5.0); await wait(0.4); E.paused = true; var got := E.units.filter(func(e): return e.camp == E.camps.find(c)); var top := got.filter(func(e): return e.elite >= 0); var want := Enemies.crew(t, hash([c.id, "crew"]))
		check("tier %d: %d monsters, %d of them elites of tier %d" % [t, got.size(), want[0], want[1]], top.size() == want[0] and top.all(func(e): return e.rank == want[1] and e.tricks.size() == want[1] + 1) and got.size() >= want[0] + 3); await snap()
		if t == 2: top[0].take(1e9, 0, Vector3.ZERO, 1); await wait(0.2); E.clear(); c.live = false; E.paused = false; await _until(func(): return c.live, 5.0); await wait(0.3); E.paused = true; check("an elite you beat stays beaten", E.units.filter(func(e): return e.camp >= 0 and e.elite >= 0).size() == want[0] - 1)
	E.clear(); var e := E.spawn("suit", P.global_position + Vector3(0, 1, -14), 9.0, 9); e.target = P; await wait(0.2); t0 = Time.get_ticks_usec(); for i in 100: Barrage.of(e, {"f": "ring", "at": e.center(), "u": Vector3.FORWARD, "n": 50, "s": 9.0, "w": 1.0 if i % 2 else 0.0, "r0": 1.0, "life": 6.0})
	print("  a volley of 50 costs %.2f ms" % ((Time.get_ticks_usec() - t0) / 100000.0)); t0 = Time.get_ticks_usec(); for i in 100: Barrage.I.touch(P.center(), Barrage.I.now + 0.5)
	print("  and looking at all of %d shots %.2f ms" % [Barrage.I.count(), (Time.get_ticks_usec() - t0) / 100000.0]); Barrage.I.wipe()

func s_camp() -> void:
	## A cleared camp has to stay empty.
	Game.stats.time = 200; P.god = true; var c: Dictionary = Enemies.I.camps.filter(func(q): return q.b == 1)[0]; go(c.p.x, c.p.z + 20); await wait(3.0)
	var mine := func() -> Array: return Enemies.I.units.filter(func(e): return not e.is_dummy() and e.global_position.distance_to(c.p) < 90.0)
	var n: int = mine.call().size(); check("camp fills when you come close (%d)" % n, n >= 4 and c.live); await snap()
	for k in 4: for e in mine.call(): e.take(1e6, 0, Vector3.ZERO, 1)
	await wait(0.3); check("cleared camp goes to rest", not c.live and c.until > Time.get_ticks_msec() + 800000); await wait(14.0); check("and stays empty (%d after 14 s)" % mine.call().size(), mine.call().is_empty())
	var o: Dictionary = Enemies.I.camps.filter(func(q): return q.p.distance_to(c.p) > 400.0 and q.b == 2)[0]; go(o.p.x, o.p.z + 20); await wait(3.0); var left := Enemies.I.units.filter(func(e): return e.camp >= 0); left[0].take(1e6, 0, Vector3.ZERO, 1); await wait(0.2); var rest: int = o.left
	go(c.p.x, c.p.z); await wait(3.5); go(o.p.x, o.p.z + 20); await wait(3.0); check("running away does not refill it (%d left)" % rest, o.left == rest and Enemies.I.units.filter(func(e): return e.camp >= 0).size() == rest)

func s_practice() -> void:
	## Museum, practice room and back, with the real profile untouched.
	Game.inv = {"dmg": 3}; Game.gold = 77; Game.hearts = 2; Game.pots = [Mods.pot_base(1, 1)]; Game.recompute(); equip(0, ["zap", "", "dmg"]); var m := get_parent(); m.to_title(); await wait(0.5); var u: Ui = Game.ui; u.open_museum(); await wait(2.6); u.museum._go("use", "brew"); await wait(0.4); await snap(); u.museum._go("use", "heart3"); await wait(0.4); await snap()
	u.museum._go("mod", "home"); await wait(0.4); await snap(); u.museum._press(u.museum._hit("try")); await wait(0.9); P = Game.player; P.bot = {"x": 1}; var b: BuildUi = u.build
	check("practice starts with the module fitted", Game.practice and b.visible and Game.powers[0].slots[0] == "home"); check("every module is on the shelf (%d)" % Game.inv.size(), Game.inv.size() == Mods.order.filter(func(x): return not Mods.get_mod(x).get("hidden", false)).size()); await snap()
	b.filter = BuildUi.CORES; await wait(0.3); var pos := func(kind: String, data) -> Vector2:
		for a in b.areas: if a[1] == kind and str(a[2]) == str(data): return a[0].get_center()
		return Vector2.ZERO
	b.mouse = pos.call("core", 22); b.still = 0.0; await wait(0.2); await snap(); b._down(b._at(b.mouse)); b.mouse = pos.call("panel", 1); b._up(b._at(b.mouse)); check("a free potential goes onto a power", Game.powers[1].pot.name == Mods.pot_base(4, 2).name)
	b.mouse = pos.call("drink", "rage"); b.still = 0.0; await wait(0.2); check("consumables explain themselves", b.tip.get("drink", "") == "rage"); await snap(); b.mouse = Vector2(300, 300)
	b.filter = BuildUi.TARGETS; await wait(0.3); await snap(); b._down([Rect2(), "target", "wasp"]); await wait(0.2); check("targets appear", Enemies.I.units.any(func(e): return e.type == "wasp")); b._down([Rect2(), "sweep", 0]); await wait(0.1); check("and are swept away", Enemies.I.units.is_empty())
	u.close_all(); Game.target("dummy"); await wait(0.2); for e in Enemies.I.units: face(e.center())
	P.bot = {"fire0": true}; await wait(3.5); check("damage per second is measured (%d)" % int(Game.dps_now), Game.dps_now > 5.0); await snap(); P.bot = {"x": 1}
	Game.target("hermit"); await wait(2.6); check("a boss waits in its own arena", Game.boss != null and Game.boss.position.distance_to(P.global_position) < 45.0); await snap(); await _see_off(); await wait(0.5); check("practice kills leave nothing", Game.drops.items.is_empty() and Game.bosses_down.is_empty())
	m.to_title(); await wait(0.4); check("back in the museum", u.museum.visible and not Game.practice); check("profile untouched", Game.inv == {"dmg": 3} and Game.gold == 77 and Game.hearts == 2 and Game.pots.size() == 1 and Game.powers[0].slots[0] == "zap"); u.close_museum(); Game.reset_profile(); Game.save()

func _cards(m: MuseumUi, step := 1) -> Array:
	## Points at every module and potential of every lesson. Returns what stays without a card, or has one that is cut off or covers it.
	var out := []; var n := 0
	for l in Guide.LESSONS:
		m._go("craft", l.id); await get_tree().process_frame; await get_tree().process_frame
		for a in m.hots.duplicate():
			if not (a[1].begins_with("g" + l.id + ":") or a[1].begins_with("gp" + l.id + ":")): continue
			n += 1; if n % step: continue
			m.mouse = a[0].get_center(); for i in 4: await get_tree().process_frame
			var c := m.about; if not c.visible or c.spot != a[1].hash() or c.card.intersects(a[0]) or not Rect2(Vector2.ZERO, m.size).encloses(c.card): out.append([a[1], c.card, a[0]])
		if l.id in ["pot", "move"]: await wait(0.3); await snap()
	m.mouse = Vector2(-99, -99); return out

func s_guide() -> void:
	## The course on power crafting: every lesson fits its page, every example is what it says, and a click plays it. GUIDE_SECS=6 measures each of them that long.
	Weather.I.set_all("clear"); var m := get_parent(); var u: Ui = Game.ui; var all := []; var secs := float(OS.get_environment("GUIDE_SECS")); var part := _tag()
	for l in Guide.LESSONS: for k in l.ex.size(): all.append("%s:%d" % [l.id, k])
	var odd := []; var weak := []; var ill := []
	for key in all:
		var e := Guide.example(key); var ps := Guide.powers(key)
		for r in ["row", "right"]: if e.has(r): var ids := Array(e[r].split(" ")); if ids.size() > int(Guide.potential(e).cap) or ids.any(func(s): return Mods.get_mod(s).is_empty() or Mods.get_mod(s).get("hidden", false)): odd.append(key)
		var k := int(key.get_slice(":", 1)); if e.get("up", false) and Guide.worth(key) <= Guide.worth("%s:%d" % [key.get_slice(":", 0), k - 1]) * 1.1: weak.append(key)
		for p in ps:
			if not e.get("wrong", false): var l := Why.look(p); for i in l: if l[i].st == Why.NOT and Why.kind(l[i]) != "wait" and not "if_mob" in p.slots: ill.append([key, p.slots[i], l[i].why[0]])
			if not e.get("wrong", false) and p.sustained().keep < 0.75: ill.append([key, "mana", p.sustained().keep])
	check("every example can be built %s" % str(odd), odd.is_empty()); check("each step is better than the one before %s" % str(weak), weak.is_empty()); check("nothing in them is wasted, except where that is the lesson %s" % str(ill), ill.is_empty())
	m.to_title(); await wait(0.4); u.open_museum(); u.museum._go("craft", "row"); await wait(1.0); var long := []; var mute := await _cards(u.museum)
	for l in Guide.LESSONS:
		u.museum._go("craft", l.id); await wait(0.35 if not blind else 0.08); if part == "": await snap()
		if u.museum.low > u.museum.room_low: long.append([l.id, int(u.museum.low - u.museum.room_low)])
	get_window().size = Vector2i(1000, 563); await wait(0.4)
	for l in Guide.LESSONS: u.museum._go("craft", l.id); await wait(0.08); if u.museum.low > u.museum.room_low: long.append([l.id, "in a small window", int(u.museum.low - u.museum.room_low)])
	mute.append_array(await _cards(u.museum, 4)); check("everything in a lesson explains itself on a card that fits beside it %s" % str(mute), mute.is_empty()); u.museum._go("craft", "row")
	if part == "": await snap()
	get_window().size = Vector2i(1536, 864); await wait(0.4)
	check("every lesson fits its page %s" % str(long), long.is_empty()); if part == "" and not blind and secs == 0.0: return
	var none := []; var at := 0
	for key in all:
		at += 1; if part != "" and part != "9" and at % 4 != int(part) - 1: continue
		if OS.has_environment("GUIDE_ONLY") and not key in OS.get_environment("GUIDE_ONLY").split(","): continue
		var e := Guide.example(key); u.museum._go("craft", key.get_slice(":", 0)); await wait(0.1); if u.museum._hit("try" + key).is_empty(): none.append([key, "no button"]); continue
		u.museum._press(u.museum._hit("try" + key)); await wait(0.25); P = Game.player; P.bot = {"x": 1}; var row: Array = Game.powers[0].slots.filter(func(s): return s != "")
		if row != Array(e.row.split(" ")) or not Game.practice or u.build.visible != e.get("edit", false): none.append([key, "not set up"])
		if u.build.visible: await wait(0.4); await snap()
		var from := P.global_position; u.close_all(false); u.want_lock = false; u.soft = false; var tgt: String = e.get("at", "one"); if tgt == "none": P.pitch = -1.5 if e.row.contains("rc_up") else 0.0
		elif not Enemies.I.units.is_empty(): face(Enemies.I.units[0].center())
		var i := 0; var t := 0.0; var most := 0.0; var moved := 0.0
		if e.has("right"): P.bot = {"fire1": true}; await wait(0.6)
		P.bot = {"fire0": true}
		while t < maxf(secs, 5.0):
			await wait(0.1); t += 0.1; if tgt != "none" and not Enemies.I.units.is_empty(): face(Enemies.I.units[0].center())
			most = maxf(most, Game.dps_now); moved = maxf(moved, P.global_position.distance_to(from))
			if secs == 0.0 and (most > 0.0 or tgt == "none" and moved > 1.5): break
		if tgt == "none" and moved < 1.5 or tgt != "none" and most <= 0.0: none.append([key, "nothing happened"])
		if secs > 0.0: print("  %-10s measured %5d best %5d  promised %5d  %s %s" % [key, int(Game.dps_now), int(Game.dps_best), int(Game.expected()), Game.gap(), "moved %.1f" % moved if tgt == "none" else ""]); await snap(); print("     P ", P.global_position, " yaw ", P.yaw, " pitch ", P.pitch, " units ", Enemies.I.units.map(func(q): return q.global_position))
		P.bot = {"x": 1}; m.to_title(); await wait(0.1); if not u.museum.visible or u.museum.pick.craft != key.get_slice(":", 0): none.append([key, "did not come back"])
	check("every example does something in the practice room, and leads back to its lesson %s" % str(none), none.is_empty())

func s_ramp() -> void:
	## A build out of tools/balance.gd against a pack from the biome of its level, then against the boss there. The player walks in
	## circles (PAWA_ASC=10: at that Ascension) and never dodges, and is healed at once, so what it prints is what a careless player would take.
	## Builds from further up open the seals of a boss like somebody who read what they want. PAWA_SEALS=0 leaves the seals out, PAWA_RULES=habit,close sets the rules of the floor.
	var l := FileAccess.get_file_as_string(OS.get_environment("PAWA_BUILDS")).split("\n", false); var q: Dictionary = JSON.parse_string(l[_r() % l.size()].trim_prefix("BUILD ")); var lv := int(q.lv)
	var ar: Dictionary = Geo.ARENAS.filter(func(a): return Geo.LEVEL[a.b] == lv)[0]; Enemies.I.paused = true; Game.hearts = int(q.hearts); Game.asc = int(OS.get_environment("PAWA_ASC")); Weather.I.change(ar.b, "clear", 900.0); go(ar.p.x, ar.p.y + 16.0, 1.0); Game.recompute(); await wait(0.5)
	if q.has("f"): lv = _floor_of(q)
	for i in 2: Game.powers[i] = Power.new(q.ps[i][0], q.ps[i][1])
	Game._regrow(); Game.touch(); P.god = false; P.hp = P.max_hp; var el := lv * 0.97 + 0.2; var ks := EnemyDB.E.keys().filter(func(k): return ar.b in EnemyDB.E[k].b and not k in ["fake", "dummy"])
	Enemies.I.clear(); for i in 5: Enemies.I.spawn(ks[i % ks.size()], P.global_position + Vector3((i - 2) * 5.0, 1.0, -15.0), el, 0 if i == 4 else -1)
	for part in ([1] if OS.has_environment("PAWA_BOSS") else [0, 1]):      # PAWA_BOSS=1: skip the pack
		if part == 1: Enemies.I.clear(); Enemies.I.spawn("boss:" + ar.boss, Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y), lv); await wait(2.4)
		var hp0: float = Enemies.I.units.reduce(func(n, e): return n + e.maxhp, 0.0); for e in Enemies.I.units: e.maxhp /= q.mult; e.hp = e.maxhp
		_haste(maxi(int(OS.get_environment("PAWA_HASTE")), 1)); var t := 0.0; var took := 0.0; var top := 0.0; var hits := 0; var most := 30.0 if part == 1 else 10.0; var left := 1.0; var log := {}; var most_t := float(OS.get_environment("PAWA_SECS")); if part == 1 and most_t > 0.0: most = most_t
		while t < most and not Enemies.I.units.is_empty():
			var e: Node3D = Game.boss if q.has("f") and is_instance_valid(Game.boss) else Combat.I.nearest(P.global_position, 120.0, 0, {}); if q.has("f") and e != null and e == Game.boss and Game.boss.seal == "staff": e = _tied(e)
			if e: face(e.center())
			var far: bool = e != null and e.global_position.distance_to(P.global_position) > (2.0 if q.get("skill", "").begins_with("melee") or q.get("skill", "").begins_with("hybrid") else 11.0) + e.rad; P.bot = {"fire0": true, "fire1": true, KEY_W: far, KEY_A: fmod(t, 5.0) < 2.5, KEY_D: fmod(t, 5.0) >= 2.5}
			if q.has("f") and is_instance_valid(Game.boss) and Game.boss.seal == "visit" and Game.boss.spot.is_finite(): _walk_to(Game.boss)
			if part == 1 and P.global_position.distance_to(Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y)) > ar.r + 10.0: go(ar.p.x, ar.p.y + 20.0, 1.0); P.velocity = Vector3.ZERO      # a build that throws you out: walk back in
			await get_tree().process_frame; t += get_process_delta_time(); var d := P.max_hp - P.hp; took += d; if d > 4.0: hits += 1; top = maxf(top, d)
			P.hp = P.max_hp; P.down = false; left = Enemies.I.units.reduce(func(n, e): return n + maxf(e.hp, 0.0), 0.0) * q.mult / hp0; if is_instance_valid(Game.boss): _seal_log(Game.boss, t, log)
			if absf(t - 6.0) < 0.009 and DisplayServer.get_name() != "headless": await snap()
		var fled: bool = part == 1 and Enemies.I.units.is_empty() and not Game.bosses_down.has(ar.boss)      # it got bored: the build threw its owner out of the arena
		if Enemies.I.units.is_empty(): left = 0.0
		print("RAMP lv %d %s dps %d hp %d | " % [lv + 1, q.skill, q.dps, int(P.max_hp)], "%s %s hp %d in %.0f s%s, hits x%d, biggest %d%%, a life every %.0f s" % ["pack" if part == 0 else ar.boss, ("dead" if not fled else "FLED") if left == 0.0 else "%d%% left" % int(left * 100), int(hp0), t, "" if left == 0.0 or left > 0.98 else " (~%.0f)" % (t / (1.0 - left)), hits, int(top / P.max_hp * 100), t / maxf(took / P.max_hp, 0.01)], "  boss at %d%%" % int(100.0 * (Game.boss.hpf if is_instance_valid(Game.boss) else 0.0)), "  left: ", Enemies.I.units.map(func(e): return "%s %d%% at %d m" % [e.type, int(e.hpf * 100), int(e.position.distance_to(P.position))]), "  seals ", log, "  clock ", Time.get_ticks_msec() / 1000)
	_haste(1); P.bot = {"x": 1}

func _tied(b: Boss) -> Node3D:
	## The nearest of those who hold a seal.
	var l := b.ties.map(func(i): return Enemies.I.by_id.get(i)).filter(func(e): return e != null); l.sort_custom(func(x, y): return x.position.distance_to(P.position) < y.position.distance_to(P.position)); return l[0] if not l.is_empty() else b
func _walk_to(b: Boss) -> void:
	## Towards the golden circle, with the eyes on the boss and off the trigger: a strong build throws its owner about.
	P.bot.fire0 = false; P.bot.fire1 = false
	var o := b.spot - P.global_position; o.y = 0.0; var f := Vector3(-sin(P.yaw), 0, -cos(P.yaw)); var r := Vector3(cos(P.yaw), 0, -sin(P.yaw)); var u := o.normalized() if o.length() > 1.5 else Vector3.ZERO
	P.bot[KEY_W] = u.dot(f) > 0.35; P.bot[KEY_S] = u.dot(f) < -0.35; P.bot[KEY_D] = u.dot(r) > 0.35; P.bot[KEY_A] = u.dot(r) < -0.35
func _seal_log(b: Boss, t: float, log: Dictionary) -> void:
	## How long every seal held: "0 staff" -> seconds. Minus means it gave up by itself.
	if b.sealed(): log["%d %s" % [b.broken, b.seal]] = snappedf(b.seal_t, 0.1) * (-1.0 if b.seal_t > Boss.PATIENCE - 0.1 else 1.0)

func s_duel() -> void:
	## What a build really does to a boss, next to what the forecast promises. The boss goes through all of its phases by the clock, however hard it is
	## hit, so every build meets the same fight. Nobody dodges, and whoever is thrown out of the arena is put back into it, but wounds are real: that is what healing and shields are for.
	##   PAWA_BUILDS=<file of tools/climb.gd --dump or tools/builds.gd --dump> PAWA_LINES=0,1,2 PAWA_SEEDS=2 PAWA_SECS=24 [PAWA_FOE=algorithm] --scene=duel
	var l := FileAccess.get_file_as_string(OS.get_environment("PAWA_BUILDS")).split("\n", false); var secs := float(OS.get_environment("PAWA_SECS")) if OS.has_environment("PAWA_SECS") else 24.0
	var foe := OS.get_environment("PAWA_FOE") if OS.has_environment("PAWA_FOE") else "algorithm"; var ar: Dictionary = Geo.ARENAS.filter(func(a): return a.boss == foe)[0]; Enemies.I.paused = true
	Engine.max_physics_steps_per_frame = 16
	for i in OS.get_environment("PAWA_LINES").split(",", false):
		var q: Dictionary = JSON.parse_string(l[int(i)].trim_prefix("BUILD ")); var near: bool = ["melee", "hybrid", "mobility"].any(func(k): return q.skill.begins_with(k))
		for sd in maxi(int(OS.get_environment("PAWA_SEEDS")), 1):
			seed(sd * 77 + 5); Enemies.I.rng.seed = sd * 77 + 5; Game.hearts = int(q.hearts); var lv := _floor_of(q) if q.f > 1 else int(q.lv); if q.f <= 1: Floors.clear(); Game.own = {}
			Weather.I.change(ar.b, "clear", 900.0); Enemies.I.clear(); Combat.I.clear(); go(ar.p.x, ar.p.y + 13.0, 1.0)
			for k in 2: Game.powers[k] = Power.new(q.ps[k][0], q.ps[k][1])
			Game._regrow(); Game.recompute(); Game.touch(); P.god = false; P.hp = P.max_hp; var said := 0.0; for p in Game.powers: said += p.sustained().dmg
			var b: Boss = Enemies.I.spawn("boss:" + foe, Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y), lv); await wait(2.4); await _hear_out(b); var need: float = b.maxhp / q.mult; b.maxhp = need * 1000.0; b.hp = b.maxhp
			_haste(4); var t := 0.0; var dealt := 0.0; var took := 0.0; var back := 0.0; var falls := 0; var thrown := 0; var was := P.hp
			while t < secs and is_instance_valid(b):
				face(b.center()); var far: bool = b.global_position.distance_to(P.global_position) > (2.0 if near else 11.0) + b.rad
				P.bot = {"fire0": true, "fire1": true, KEY_W: far, KEY_A: fmod(t, 5.0) < 2.5, KEY_D: fmod(t, 5.0) >= 2.5}
				await get_tree().physics_frame; t += 1.0 / 60.0; if not is_instance_valid(b): break
				dealt += maxf(b.maxhp * (1.0 - 0.9 * maxf(t - 1.0 / 60.0, 0.0) / secs) - b.hp, 0.0) if t > 0.02 else b.maxhp - b.hp; b.hp = b.maxhp * (1.0 - 0.9 * t / secs)
				if b.global_position.distance_to(P.global_position) > 30.0: P.global_position = Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y + 13.0) + 0.2, ar.p.y + 13.0); P.velocity = Vector3.ZERO; thrown += 1      # its own blasts threw it out of the fight. Somebody who plays would come back
				if P.hp < was: took += was - P.hp
				else: back += P.hp - was
				if P.down or P.hp <= 0.0: falls += 1; P.down = false; P.hp = P.max_hp; P.iframe = 0.0
				was = P.hp
			_haste(1); print("DUEL|%s|%d|%d|%s|%.0f|%.0f|%.2f|%.2f|%.2f|%.2f|%d|%d" % [q.skill, q.f, sd, foe, said, dealt / t, dealt / t / maxf(said, 1.0), need / maxf(dealt / t, 0.01), took / P.max_hp / t * 60.0, back / P.max_hp / t * 60.0, falls, thrown])
	P.bot = {"x": 1}; Floors.clear()

func _floor_of(q: Dictionary) -> int:
	## A build out of tools/climb.gd: the last boss of the map, as strong as the boss of its wave.
	Floors.sealing = OS.get_environment("PAWA_SEALS") != "0"; Floors.put([maxi(int(q.f), Floors.wave_far(Floors.FIRST) + 4), Array(OS.get_environment("PAWA_RULES").split(",", false)), ""]); Game.own = q.own
	return int(Floors.level())
func _as(f: int) -> int: return Floors.wave_far(_end(f)) + 4      # the wave that is as hard as the last boss of a floor was (tools/climb.gd still counts in floors)
func _end(f: int) -> float: return 10.0 if f <= 1 else Floors.FIRST + Floors.STEP * (f - 1)

func _haste(k: int) -> void: Engine.time_scale = k; Engine.physics_ticks_per_second = 60 * k      # the same steps, only more of them a second

func s_sky() -> void:
	## How much each boss does to somebody who fights in one particular way for a while. PAWA_WAY: hover, dodge (in the air, out of every
	## mark it can see), ground, far. PAWA_BOSSES: which ones. Nobody shoots, so only what the boss does by itself is counted.
	seed(int(OS.get_environment("PAWA_SEED"))); Enemies.I.rng.seed = int(OS.get_environment("PAWA_SEED")); var way := OS.get_environment("PAWA_WAY"); var who := OS.get_environment("PAWA_BOSSES").split(",", false); Enemies.I.paused = true; Game.hearts = 6; Game.recompute()
	for ar in Geo.ARENAS:
		if not who.is_empty() and not ar.boss in who: continue
		Weather.I.change(ar.b, "clear", 900.0); Enemies.I.clear(); go(ar.p.x, ar.p.y + 20.0, 1.0); await wait(0.3); var c := Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y)
		var b: Boss = Enemies.I.spawn("boss:" + ar.boss, c, Geo.LEVEL[ar.b]); await wait(2.3); await _hear_out(b); _haste(3)
		var t := 0.0; var a := 0.0; var took := 0.0; var hits := 0; var acts := {}; var was := P.hp; var v := Vector3.ZERO; var pos := P.global_position; var high := 9.0 if way in ["hover", "dodge"] else 0.0; var r := 46.0 if way == "far" else 16.0
		while t < 36.0 and is_instance_valid(b):
			await get_tree().physics_frame; var dt := 1.0 / 60.0; t += dt; a += dt * 8.0 / r
			var to := b.position if way != "far" else c; var want := to + Vector3(cos(a) * r, 0, sin(a) * r); var u := want - pos; u.y = 0.0; var w := u.limit_length(1.0) * 8.0
			if way == "dodge":      # away from the middle of every mark that reaches here
				for m in Combat.I.teles:
					if m.fx == "none" or m.c.team == 0: continue
					var near: Vector3 = m.pos if not m.has("dir") else Geometry3D.get_closest_point_to_segment(pos, m.pos, m.pos + m.dir * m.len); var o := pos + Vector3.UP - near; var reach: float = (m.w if m.has("dir") else m.r) + 2.2
					if o.length() < reach: o.y *= 0.4; w = (o + Vector3(0.01, 0, 0)).normalized() * 9.0
			v = v.move_toward(w, 42.0 * dt); pos += v * dt; var g := World.I.height(pos.x, pos.z, pos.y); pos.y = maxf(move_toward(pos.y, g + high, 8.0 * dt), g)
			P.global_position = pos; P.velocity = v; if b.last_act != "": acts[b.last_act] = true
			if P.hp < was - 3.0: took += was - P.hp; hits += 1
			P.hp = P.max_hp; P.down = false; was = P.hp; b.hp = b.maxhp
		_haste(1); print("SKY %s %-11s hits %2d  lives/min %.2f  %s" % [way, ar.boss, hits, took / P.max_hp / t * 60.0, acts.keys()])

func s_answers() -> void:
	## What bosses do about habits: everybody who hangs in the air can be hit, everybody can see it coming, and a jump is no habit.
	## The Gridlock is a body, not a mark: where it breaks the surface was always announced half a second ahead, so it is only printed here.
	Enemies.I.paused = true; Game.hearts = 6; Game.recompute(); var early := []; var harmless := []; var quiet := []
	for ar in Geo.ARENAS:
		_haste(1)
		var c := Vector3(ar.p.x, 0, ar.p.y)
		Weather.I.change(ar.b, "clear", 900.0); Enemies.I.clear(); go(ar.p.x, ar.p.y + 20.0, 1.0); await wait(0.2); c.y = World.I.height(c.x, c.z)
		var b: Boss = Enemies.I.spawn("boss:" + ar.boss, c, Geo.LEVEL[ar.b]); await wait(2.4); await _hear_out(b); _haste(3); b.deck = []; b.edge = 0.0; var act: String = Boss.COUNTER[ar.boss].air; var out := []
		for way in ["hang"]:
			var took := 0.0; var seen := 99.0
			for turn in 2:
				b.queue.clear(); b.act_cd = 99.0; b.phase = 1 + turn; Combat.I.clear(); b.target = P; b.call("_act", "mode", [""]); await get_tree().physics_frame
				var pos := c + Vector3(16, 10, 0); pos.y = World.I.height(pos.x, pos.z) + 10.0; P.global_position = pos; P.velocity = Vector3.ZERO; P.hp = P.max_hp; b.call("_a_" + act); var t := 0.0; var known := {}
				while t < 5.0:
					await get_tree().physics_frame; t += 1.0 / 60.0
					for m in Combat.I.teles:
						if m.fx == "none" or m.c.team == 0: continue
						if not known.has(m): known[m] = true; seen = minf(seen, m.dur)
					P.global_position = pos; P.velocity = Vector3.ZERO; b.act_cd = 99.0
					if P.hp < P.max_hp - 3.0: took += P.max_hp - P.hp
					P.hp = P.max_hp; P.down = false
			out.append(took / P.max_hp); if seen < 0.89 and act != "leap": early.append([act, seen])
		print("  %-11s %-10s hangs there: %.2f lives" % [ar.boss, act, out[0]])
		if out[0] < 0.05 and not act in ["leap", "gravity"]: harmless.append(act)
		var up := c + Vector3(16, 0, 0); up.y = World.I.height(up.x, up.z) + 10.0; P.global_position = up      # getting out of the way may have ended near the ground, where nobody hangs in the air
		b.habits.clear(); b.answered = -9.0
		for i in 60: b._watch([P], 1.0 / 60.0)
		b.target = P; var one := false; for i in 20: one = one or b._counter() != ""
		b.answered = -9.0; for i in 120: b._watch([P], 1.0 / 60.0)
		var habit := false; for i in 20: habit = habit or b._counter() == act
		if one or not habit: quiet.append([ar.boss, one, habit])
	_haste(1); check("every answer can be seen for 0.9 s %s" % str(early), early.is_empty()); check("and hits whoever just hangs there %s" % str(harmless), harmless.is_empty())
	check("it takes a habit, not a jump %s" % str(quiet), quiet.is_empty())
	Enemies.I.clear(); Combat.I.clear()

func s_tricks() -> void:
	## What monsters learn with the level. Every kind has a signature of its own and elites have powers: each one happens, none fills the air, and nobody knows any at home.
	Enemies.I.paused = true; _body(9.5); go(-40, 330, 1.0); var at := P.global_position; var C := Combat.I; P.god = true; await wait(0.3)
	var know := func(ty: String, lv: float, el := -1) -> Array: var e: Enemy = Enemies.I.spawn(ty, at + Vector3(0, 1, -14), lv, el); var l := e.tricks.duplicate(); Enemies.I._remove(e); return l
	check("nobody at home knows a trick", EnemyDB.E.keys().all(func(k): return know.call(k, 0.6).is_empty()))
	var kinds := {}; var few := []
	for k in EnemyDB.E:
		if k == "dummy": continue
		var l: Array = know.call(k, 9.5); if l.size() < 2: few.append(k)
		for t in l: kinds[t] = true
	var signed: Array = EnemyDB.E.keys().filter(func(k): return k != "dummy"); check("every kind has a signature", signed.all(func(k): return Signs.INK.has(k) and Tricks.SIGN in know.call(k, 1.0))); var ink := {}; for k in Signs.INK: ink.get_or_add(str(Signs.INK[k].slice(0, 3)), []).append(k)
	var same := ink.values().filter(func(l): return l.size() > 1); check("and shots of its own %s" % str(same), same.is_empty())
	check("everybody in the city knows some %s" % str(few), few.is_empty()); check("more with every region, and elites one more with every tier", know.call("suit", 1.0).size() == 1 and know.call("suit", 9.0).size() == 4 and range(3).all(func(i): return know.call("suit", 1.0, 1 + 4 * i).size() == i + 2))
	check("two of a kind differ", range(8).map(func(_i): return str(know.call("suit", 9.0, 1))).reduce(func(d, x): d[x] = true; return d, {}).size() > 3)
	P.god = false; P.hp = P.max_hp; _haste(4)
	for t in signed + Tricks.ELITES:
		Enemies.I.clear(); C.clear(); var el: bool = t in Tricks.ELITES; var e: Enemy = Enemies.I.spawn("suit" if el else t, at + Vector3(0, 1 + 5 * int(not el and EnemyDB.E[t].ai == "fly"), -14), 9.5, 9 if el else -1); var B := Barrage.here(); var had := B.fired; e.trick_t = 99.0; e.power.pot.delay = 99.0; e.idle_t = 99.0; e.target = P; e.aim_dir = (P.center() - e.center()).normalized(); var took := 0.0; var most := 0; var marks := 0
		Tricks.play(e, t if el else Tricks.SIGN)
		for i in 240:
			await get_tree().physics_frame; most = maxi(most, C.foes); marks = maxi(marks, C.teles.size() + C.rings.size()); e.idle_t = 99.0; e.trick_t = 99.0; e.dash_t = 9.0; if P.hp < P.max_hp: took += P.max_hp - P.hp
			P.hp = P.max_hp; P.down = false; P.global_position = at; P.velocity = Vector3.ZERO; if is_instance_valid(e): e.hp = e.maxhp
		most += B.fired - had
		print("  %-8s %3d shots, %2d marks, %.2f lives from standing still" % [t, most, marks, took / P.max_hp]); check("%s happens" % t, most + marks > 2 and most < 700)
	# a whole pack
	Enemies.I.clear(); C.clear(); var top := 0; var air := 0; var ks := ["suit", "cam", "cursor", "captcha", "geode", "imp"]
	for k in 24: Enemies.I.spawn(ks[k % 6], at + Vector3(randf_range(-20, 20), 1, randf_range(-28, -10)), 10.0, k % 12 if k % 8 >= 4 else -1)
	for i in 900: await get_tree().physics_frame; top = maxi(top, C.foes); air = maxi(air, Barrage.I.count()); P.hp = P.max_hp; P.down = false; P.global_position = at
	_haste(1); check("and there is room for all of its patterns (%d of %d)" % [air, Barrage.CAP], air > 100 and air < Barrage.CAP * 0.8); check("a pack of 24 leaves room for your own shots (%d hostile ones at most, of %d)" % [top, Combat.PCAP], top > 40 and top < Combat.PCAP * 0.8)
	Enemies.I.clear(); C.clear()

func _body(lv: float, bought := -1.0) -> void:
	## As much HP as somebody who belongs at that level: the hearts they found or bought, and one from every boss before it. What hits them counts on those, see Floors.vigor.
	Game.hearts = (int(lv * 0.8) if bought < 0.0 else bought) + Floors.felled(lv); Game.recompute()
func s_acts0() -> void: await _acts(0)
func s_acts1() -> void: await _acts(1)
func s_acts2() -> void: await _acts(2)
func s_acts3() -> void: await _acts(3)
func s_acts4() -> void: await _acts(4)
func s_acts5() -> void: await _acts(5)
func s_acts6() -> void: await _acts(6)
func s_acts7() -> void: await _acts(7)
func s_acts8() -> void: await _acts(8)
func s_ploys0() -> void: await _ploys(0)
func s_ploys1() -> void: await _ploys(1)
func s_ploys2() -> void: await _ploys(2)
func s_ploys3() -> void: await _ploys(3)
func _ploys(part: int) -> void:
	## The set pieces of the bosses, see Ploy: whoever does what they ask for gets the opening, in both phases, and whoever does nothing does not. PLOY=hoa: only this one.
	Enemies.I.paused = true; P.god = true; P.max_hp = 1e6; P.hp = 1e6; seed(part + 3); var ids: Array = Ploy.K.keys(); ids = range(ids.size()).filter(func(i): return i % 4 == part).map(func(i): return ids[i]); if OS.has_environment("PLOY"): ids = OS.get_environment("PLOY").split(",")
	Engine.max_physics_steps_per_frame = 32
	if part == 0: check("every world boss has one", Boss.ACTS.keys().all(func(k): return Ploy.K.has(k) or Geo.GUEST.has(k) or k == "claude"))
	for id in ids:
		_haste(1); var b: Boss = await _ploy_at(id); _haste(6)
		for ph in [1, 2]: for does in ([true, false] if ph == 1 else [true]):
			b.phase = ph; b.hp = b.maxhp * (0.8 if ph == 1 else 0.3); b.queue.clear(); b.open_t = 0.0; b.reel_t = 0.0; b.act_cd = 99.0; b.trick_t = 99.0; b.wave = 3; b.shell_t = 0.0; b.hop = 0.0; b.goal = Vector3.ZERO; b._act("mode", [""]); if not id in Boss.SNAKES: b.position = b.arena
			P.global_position = b._gnd(b.arena + Vector3(0, 0, 13)) + Vector3.UP * 0.3; P.velocity = Vector3.ZERO; await get_tree().physics_frame; var h0 := b.hp; var list := Enemies.I.list.size(); b.ploy.begin(); var t := 0.0; var long: float = b.ploy.secs; var stand := P.global_position
			while b.ploy.on and t < long + 2.0:
				await get_tree().physics_frame; t += 1.0 / 60.0; b.act_cd = 99.0; P.down = false; P.hp = P.max_hp; P.velocity = Vector3.ZERO
				if does: _ploy_do(b, t)
				else: P.global_position = stand + (b.arena - stand) * Vector3(0, 0, -1.1) * float(id == "oldgrowth"); if id == "gridlock": b.ploy.works.map(func(w): w.put(b.arena + Vector3(0, -40, 0)))      # nobody gets lucky
			var tag := "%s %d" % [id, ph]; await get_tree().physics_frame
			if does: check("%s: answered after %.1f s, and it is wide open" % [tag, t], b.open_t > 0.0 and b.armor_at(Vector3.ZERO) > 1.9 and t < long); check("  it reels for a moment", b.reel_t > 0.0)
			else: check("%s: nobody does anything for %.1f s, and it has recovered (%.1f%%)" % [tag, t, (b.hp - h0) / b.maxhp * 100.0], b.open_t <= 0.0 and b.hp > h0 + b.maxhp * 0.015 and b.hpf <= b.bars()[ph - 1] + 0.01)
			check("  nothing is left behind", b.ploy.works.is_empty() and b.ploy.suns.is_empty() and Enemies.I.list.size() == list and Enemies.I.by_id.keys().all(func(k): return k < 70000))
		b.ploy.begin(); await get_tree().physics_frame; Enemies.I.despawn(b); await get_tree().physics_frame; await get_tree().physics_frame; check("  gone in the middle of it: nothing stays", Enemies.I.list.all(func(e): return is_instance_valid(e) and not e is Work) and Enemies.I.by_id.keys().all(func(k): return k < 70000)); Combat.I.clear()
	_haste(1); Enemies.I.clear(); Combat.I.clear()
func _ploy_at(id: String) -> Boss:
	Enemies.I.clear(); Combat.I.clear(); var r := Geo.HIDDEN.map(func(h): return h.boss).find(id) + 1; var c: Vector3
	if r > 0: _realm(r, Vector3(Geo.HIDDEN[r - 1].at.x, 6.0 if r == 3 else 0.0, Geo.HIDDEN[r - 1].at.y + 20)); c = World.I.stand(Geo.hidden(r)); Weather.I.change(Geo.HIDDEN[r - 1].b, "clear", 900.0)
	else: var ar: Dictionary = Geo.arena(id); go(ar.p.x, ar.p.y + 18.0, 1.0); c = Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y); Weather.I.change(ar.b, "clear", 900.0)
	await wait(0.2); var b: Boss = Enemies.I.spawn("boss:" + id, c, 0.0); await wait(2.4); await _hear_out(b); return b
func _ploy_hit(w: Work, part := 1.0) -> void: if is_instance_valid(w) and Enemies.I.by_id.get(w.eid) == w: Enemies.I._on_hit(P.pid, [[[w.eid, w.maxhp * part * w.armor_at(w.center()), 0, Vector3.ZERO, 0]]])
func _ploy_do(b: Boss, t: float) -> void:
	## Somebody who knows what to do, and gets everywhere at once.
	var p := b.ploy; var l := p.works.filter(func(w): return is_instance_valid(w) and not w.dead and not w.spent and not w.down)
	match b.type:
		"hoa", "terms", "deepfake", "innerpeace", "burnrate": if t > 1.0: for w in l: _ploy_hit(w, 0.02)
		"bluescreen": if t > 1.0: for w in l: if w.kind == "glad": _ploy_hit(w, 0.05)
		"hermit": for w in l: if not w.back and w.went > w.fly[2] * 0.5: _ploy_hit(w, 0.01)
		"oldgrowth": if not p.suns.is_empty(): P.global_position = p.suns[0][0] + Vector3.UP * 0.2
		"headhunter", "gridlock": if not l.is_empty(): var u: Vector3 = l[0].global_position - b.global_position; u.y = 0.0; P.global_position = b._gnd(l[0].global_position + u.normalized() * 3.5) + Vector3.UP * 0.2
		"meltdown", "abszero": if not l.is_empty(): P.global_position = l[0].global_position + Vector3(1.0, 0.2, 0)
		"legacy":
			var mine := l.filter(func(w): return w.by_pid == P.pid); var free := l.filter(func(w): return w.kind == "disk" and w.by_pid == 0); var drive := l.filter(func(w): return w.kind == "drive")
			if not mine.is_empty(): P.global_position = drive[0].global_position + Vector3(1.5, 0.2, 0)
			elif not free.is_empty(): P.global_position = free[0].global_position + Vector3(0.5, 0.2, 0)
		"algorithm": P.global_position = p.by_no(p.order[int(p.have)]).global_position + Vector3.UP * 0.3 if p.run == "go" and p.have < p.order.size() and int(t * 4.0) % 2 == 0 else b._gnd(b.arena)
func s_pace0() -> void: await _pace(0)
func s_pace1() -> void: await _pace(1)
func s_pace2() -> void: await _pace(2)
func s_pace3() -> void: await _pace(3)
func s_pace4() -> void: await _pace(4)
func s_pace5() -> void: await _pace(5)
func s_pace6() -> void: await _pace(6)
func s_pace7() -> void: await _pace(7)
func _pace(part: int) -> void:
	## How long does a fight take? PACE=99: somebody who does 99 times the damage such a boss is made for. PLOY=hoa,lucia: against whom. Nobody gets below Ploy.LEAST.
	Story.wake(); Story.begin(); P.god = true; P.max_hp = 1e6; P.hp = 1e6; seed(part + 9); var ids: Array = Boss.ACTS.keys().filter(func(k): return k != "claude"); ids = range(ids.size()).filter(func(i): return i % 8 == part).map(func(i): return ids[i]); if OS.has_environment("PLOY"): ids = OS.get_environment("PLOY").split(",")
	var k := float(OS.get_environment("PACE")) if OS.has_environment("PACE") else 1e9
	for id in ids:
		_haste(1); Enemies.I.paused = false; Game.practice = false; var b: Boss = await _ploy_at(id); Engine.time_scale = 16.0; Engine.physics_ticks_per_second = 640; Engine.max_physics_steps_per_frame = 64; Net.on("espray", func(_f, _a): pass); var dps: float = b.maxhp / 180.0 * k; var t := 0.0; var safe := 0.0; var cards := 0; var ploys := 0; var was := false; var on_t := 0.0; var long := 0.0
		while is_instance_valid(b) and not b.dead and t < 420.0 and not (b is Persona and b.bow_t >= 0.0):
			await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt; P.down = false; P.hp = P.max_hp; P.velocity = Vector3.ZERO; P.global_position = b._gnd(b.arena + Vector3(sin(t * 0.3), 0, cos(t * 0.3)) * 14.0) + Vector3.UP * 0.3
			for e in Enemies.I.units.duplicate(): if not e.boss: Enemies.I._remove(e)
			if b.ploy.on: safe += dt; on_t += dt; long = maxf(long, on_t)
			else: on_t = 0.0
			if b.ploy.on and not was: cards += int(b.ploy.card); ploys += int(not b.ploy.card)
			if get_tree().paused: get_tree().paused = false      # a choice has come up: the last one is down
			if on_t > 25.0: check("  it ends (%s, %.1f s left, alive %d, away %.1f, intro %.1f, player %.0v boss %.0v arena %.0v)" % [b.ploy.card, b.ploy.left, b._alive().size(), b.away, b.intro, P.global_position, b.position, b.arena], false); break
			was = b.ploy.on; b.struck(dps * dt, 0); b.take(dps * dt * b.armor_at(b.center()), 0, Vector3.ZERO, P.pid)
		print("PACE %-12s x%-5s %.0f s, %.0f of them safe in %d spell cards and %d set pieces, the longest %.0f s" % [id, str(k), t, safe, cards, ploys, long]); check("%s: no fight is over sooner than %d s (%.0f)" % [id, int(Ploy.LEAST), t], t >= Ploy.LEAST - 1.0 and t < 419.0); check("  and never safe for more than 20 s", long <= 20.3)
		Enemies.I.clear(); Combat.I.clear(); Game.boss = null; Game.boss_changed.emit()
	_haste(1)

func s_ployhost() -> void:
	## Pairs with s_ployjoin: a friend comes while a boss is in the middle of it, and answers it. The host only watches.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; Enemies.I.paused = true; var b: Boss = await _ploy_at("hoa"); b.act_cd = 999.0; b.trick_t = 999.0; b.hp = b.maxhp * 0.9; b.hpf = 0.9; b.ploy.begin(); b.ploy.left = 90.0; await get_tree().physics_frame; var three := b.ploy.works.size(); Enemies.I._on_hit(P.pid, [[[b.ploy.works[0].eid, b.ploy.works[0].maxhp * 0.5, 0, Vector3.ZERO, 0]]])
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 40.0)); var pid: int = Game.puppets.keys()[0]
	check("they break every toolbox", await _until(func(): return b.ploy.have >= three or not b.ploy.on, 30.0)); check("and it is wide open", await _until(func(): return not b.ploy.on and b.open_t > 0.0, 3.0))
	await _until(func(): return b.open_t <= 0.0, 9.0); var h := b.hp; b.ploy.cast(10.0); check("a spell card runs its ten seconds", await _until(func(): return not b.ploy.on, 13.0)); check("  and nobody has hurt it", is_equal_approx(b.hp, h)); Enemies.I.despawn(b); await wait(1.0)
	b = await _ploy_at("meltdown"); b.act_cd = 999.0; b.trick_t = 999.0; go(b.arena.x + 30.0, b.arena.z + 40.0); b.ploy.begin(); b.ploy.left = 60.0; check("the friend alone closes every valve", await _until(func(): return not b.ploy.on and b.open_t > 0.0, 50.0)); await wait(1.0); check("the friend leaves", await _until(func(): return not Game.puppets.has(pid), 20.0))
func s_ployjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; var ar: Dictionary = Geo.arena("hoa"); go(ar.p.x, ar.p.y + 18.0); check("the boss is there", await _until(func(): return Game.boss != null, 10.0)); var b: Boss = Game.boss
	check("in the middle of it, for whoever comes late too", await _until(func(): return b.ploy.on and not b.ploy.card, 5.0)); check("  with its toolboxes (%d)" % b.ploy.works.size(), b.ploy.works.size() >= 3); check("  the first is half broken", b.ploy.works[0].hpf < 0.6); check("  and nothing can hurt it", b.sealed()); await wait(0.5)
	for w in b.ploy.works.duplicate(): if is_instance_valid(w): Net.to_host("ehit", [[[w.eid, w.maxhp * 3.0, 0, Vector3.ZERO, 0]]]); await wait(0.7)
	check("they are gone here as well", await _until(func(): return b.ploy.works.is_empty() and not b.ploy.on, 5.0)); check("  and it is wide open", b.open_t > 0.0 and b.open_k == Ploy.OPEN)
	check("then the spell card", await _until(func(): return b.ploy.on and b.ploy.card, 15.0)); check("  which shoots here too", await _until(func(): return Barrage.here().count() > 20, 5.0)); for i in 5: Net.to_host("ehit", [[[b.eid, 500.0, 0, Vector3.ZERO, 0]]]); await wait(0.3)
	await _until(func(): return not b.ploy.on, 12.0); ar = Geo.arena("meltdown"); go(ar.p.x + 8.0, ar.p.y + 18.0); check("the next boss", await _until(func(): return Game.boss != null and Game.boss.type == "meltdown" and Game.boss.ploy.on, 30.0)); b = Game.boss; var t := 0.0
	while b.ploy.on and t < 45.0:
		var l := b.ploy.works.filter(func(w): return is_instance_valid(w) and not w.dead and not w.spent); if not l.is_empty(): P.global_position = l[0].global_position + Vector3(1.0, 0.3, 0); P.velocity = Vector3.ZERO
		await get_tree().physics_frame; t += get_physics_process_delta_time()
	check("the valves are closed here too", not b.ploy.on and b.open_t > 0.0); await wait(1.0); Net.leave() if Net.has_method("leave") else get_parent().quit()

func s_curses() -> void:
	## Everything a boss can put on you that takes no health: does it do what it says, does it end, and is there a way out of it? And the perks against it.
	Enemies.I.paused = true; Story.wake(); P.bot = {"x": 1}; var c := P.curse; go(0, 330); await wait(0.5); equip(0, ["spark"]); equip(1, ["spark"]); var fresh := func(): c.clear(); c.rest.clear(); c.calm = 0.0; c.sly = 0.0; P.iframe = 0.0; P.dashes = 2.0; P.dash_t = 0.0; P.velocity = Vector3.ZERO; P.bot = {"x": 1}; P.hp = P.max_hp
	var moved := func(keys: Dictionary, s := 0.5) -> Vector3: var a := P.global_position; P.bot = keys.merged({"x": 1}); await wait(s); P.bot = {"x": 1}; return P.global_position - a
	check("every one has a picture", Curse.K.values().all(func(q): return Icons.ART.has(q[2]))); fresh.call(); P.yaw = 0.0; var d: Vector3 = await moved.call({Game.KEYS.fwd[0]: true}); check("on your own feet: %.1f m" % -d.z, d.z < -1.5)
	c.take("root"); d = await moved.call({Game.KEYS.fwd[0]: true}); check("root: feet stick (%.2f m)" % d.length(), d.length() < 0.15 and c.has("root")); P._dash(); check("  a dash tears loose", not c.has("root")); await wait(0.3)
	check("  and not straight away again", not c.can("root") and not c.can("hex") and c.can("lag")); fresh.call(); c.take("dizzy"); d = await moved.call({Game.KEYS.fwd[0]: true}); check("dizzy: forward is back (%.1f m)" % d.z, d.z > 1.5)
	fresh.call(); await wait(0.4); c.take("cling"); P.jbuf = 0.12; await get_tree().physics_frame; await get_tree().physics_frame; check("grounded: no jump", P.velocity.y < 1.0); P._dash(); check("  but a dash", P.dash_t > 0.0); await wait(0.4)
	fresh.call(); c.take("heavy"); P._dash(); check("heavy: no dash", P.dash_t <= 0.0 and P.dashes >= 2.0); fresh.call(); await wait(0.3); P.jbuf = 0.12; await get_tree().physics_frame; await get_tree().physics_frame; check("  without it you do jump", P.velocity.y > 1.0); await wait(1.0)
	fresh.call(); P.last_hand = 1; c.take("mute"); P.fire_t = 9.0; P.bot = {"fire1": true}; await wait(0.5); check("silence: the one you used last says nothing", P.fire_t > 9.0 and P.trouble[1].k == "mute"); P.bot = {"fire0": true}; await wait(0.5); check("  the other one still works", P.fire_t < 1.0)
	fresh.call(); c.take("hex"); await wait(0.2); check("hex: an animal", is_instance_valid(c.beast) and c.beast.visible and not P.rig.visible); await snap(); P.fire_t = 9.0; P.bot = {"fire0": true}; await wait(0.3); check("  has no powers", P.fire_t > 9.0); await _until(func(): return not c.has("hex"), 4.0); await wait(0.2); check("  and is you again", c.beast == null and P.rig.visible)
	fresh.call(); c.take("wilt"); P.hp = 50.0; P.heal(20.0, false); check("no healing", is_equal_approx(P.hp, 50.0)); Game.drinks.cola = 2; Game.drink("cola"); check("  a drink ends it, and works", not c.has("wilt") and P.hp > 90.0)
	fresh.call(); var p: Power = Game.powers[0]; p.wait_rech = 2.0; c.take("lag"); await wait(1.0); check("slow recharge: half as fast (%.2f left)" % p.wait_rech, absf(p.wait_rech - 1.5) < 0.12)
	fresh.call(); var far := World.I.env.fog_depth_end; c.take("blind"); await wait(1.2); if not blind: check("short sight: %.0f m instead of %.0f" % [World.I.env.fog_depth_end, far], World.I.env.fog_depth_end < 20.0); await snap(); await _until(func(): return not c.has("blind"), 6.0); await wait(1.0); if not blind: check("  and back", World.I.env.fog_depth_end > far * 0.8)
	fresh.call(); P.iframe = 0.5; check("a dash goes through it", not c.take("root")); fresh.call(); c.take("root"); c.take("wilt"); P._die(); check("whoever is down has nothing left", c.on.is_empty()); P._get_up(1.0)
	var keep := Game.perks; fresh.call(); Game.perks = ["sick"]; Game.touch(); c.take("lag"); check("Sick Note: half as long", is_equal_approx(c.full.lag, 3.5)); fresh.call(); Game.perks = ["spam"]; Game.touch(); check("Spam Filter: the first does nothing", c.take("root") and c.on.is_empty()); c.rest.clear(); c.take("root"); check("  the second does", c.has("root"))
	fresh.call(); Game.perks = ["grudge"]; Game.touch(); var k := Game.dmg_mult(); c.take("root"); check("Hard Feelings: not yet", is_equal_approx(Game.dmg_mult(), k)); c.lift("root"); check("  now", is_equal_approx(Game.dmg_mult(), k * Curse.CROSS_K)); fresh.call(); Game.perks = ["comp"]; Game.touch(); P.hp = 50.0; P.dashes = 0.5; c.take("lag"); check("Hazard Pay: %.0f HP and a dash" % P.hp, P.hp > 55.0 and P.dashes >= 1.5); Game.perks = keep; Game.touch(); fresh.call()
func s_jinxes0() -> void: await _jinxes(0)
func s_jinxes1() -> void: await _jinxes(1)
func s_jinxes2() -> void: await _jinxes(2)
func _jinxes(part: int) -> void:
	## What every boss sends out that does not hurt: does it get hold of somebody who does nothing, can it be shot down, and is it all gone afterwards?
	Story.wake(); Story.begin(); Enemies.I.paused = true; P.max_hp = 1e6; P.hp = 1e6; var all: Array = Boss.ACTS.keys().filter(func(k): return k != "claude"); check("everybody has some", all.all(func(k): return Jinx.OF.has(k) and Jinx.OF[k].all(func(q): return Curse.K.has(q[0])))); var c := P.curse; var ids: Array = Jinx.OF.keys(); ids = range(ids.size()).filter(func(i): return i % 3 == part).map(func(i): return ids[i]); if OS.has_environment("PLOY"): ids = OS.get_environment("PLOY").split(",")
	for id in ids:
		if not all.has(id): check("%s is somebody" % id, false); continue
		_haste(3); var b: Boss = await _ploy_at(id); var say := []
		for q in Jinx.OF[id]:
			b.queue.clear(); b.act_cd = 99.0; b.trick_t = 99.0; b.heat = 1.0; c.clear(); c.rest.clear(); c.calm = 0.0; P.iframe = 0.0; var from := b._gnd(b.arena + Vector3(0, 0, 12)) + Vector3.UP * 0.3; P.global_position = from; P.velocity = Vector3.ZERO; b.target = P; Jinx.cast(b, q[0], q[1]); var n := Jinx.live.size(); var t := 0.0; await wait(0.6); await snap()
			while t < 6.5 and not c.has(q[0]):
				await get_tree().physics_frame; t += get_physics_process_delta_time(); b.act_cd = 99.0; b.trick_t = 99.0; P.velocity = Vector3.ZERO; if q[1] != "ring": P.global_position = from
				else: var near := Jinx.live.filter(func(j): return j.vel != Vector3.ZERO); if not near.is_empty() and t > 0.5: P.global_position = near[0].global_position - Vector3.UP * 0.95
			say.append("%s %s x%d %.1f s" % [q[0], q[1], n, t]); check("%s: %s gets you (%s, %d)" % [id, q[0], q[1], n], c.has(q[0])); Jinx.wipe(b); check("  all gone", Jinx.live.is_empty())
		if part == 0 and id == ids[0]: c.clear(); c.rest = {"mute": 99.0}; Jinx.cast(b, "mute", "orb"); await wait(0.9); var n := Jinx.live.size(); var j: Jinx = Jinx.live[0]; var z := j.global_position; Combat.I.shoot(Player.ctx([0, [], z, Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P), Tricks.bullet(["pulse", 0], 1.0, 5.0, 3.0), z, Vector3.UP, 0); await wait(0.15); check("one can be shot down (%d of %d left)" % [Jinx.live.size(), n], Jinx.live.size() < n)
		print("JINX %-12s %s" % [id, ", ".join(say)]); Jinx.cast(b, "lag", "pool"); Enemies.I.clear(); await get_tree().process_frame; await get_tree().process_frame; check("  nothing outlives it", Jinx.live.is_empty()); Combat.I.clear(); Game.boss = null; Game.boss_changed.emit()
	_haste(1)

func s_carddance0() -> void: await _carddance(0)
func s_carddance1() -> void: await _carddance(1)
func s_carddance2() -> void: await _carddance(2)
func s_carddance3() -> void: await _carddance(3)
func _carddance(part: int) -> void:
	## The same as _dance for the spell cards: hits in ten seconds, standing and walking, as deep as it gets. She is at ten seconds of ladydance. DANCE_LEVEL as there.
	Story.wake(); Enemies.I.paused = true; P.max_hp = 1e6; P.hp = 1e6; seed(part + 5); var lv := float(OS.get_environment("DANCE_LEVEL")) if OS.has_environment("DANCE_LEVEL") else 10.0; var ids: Array = Spellcard.NAME.keys(); ids = range(ids.size()).filter(func(i): return i % 4 == part).map(func(i): return ids[i]); if OS.has_environment("PLOY"): ids = OS.get_environment("PLOY").split(",")
	for id in ids:
		_haste(1); var b: Boss = await _ploy_at(id); var from := P.global_position; var mid := b.arena; b.edge = Tricks.press(lv); b.heat = Tricks.heat(lv); b.rush = Floors.rush(lv); _haste(6); Engine.max_physics_steps_per_frame = 32; Barrage.here().set_process(false); var out := []; b.phase = 2; b.wave = 3
		for go_ in 4:      # three places to stand in, one may be behind a rock, and then walking
			var still: bool = go_ < 3; b.queue.clear(); Combat.I.clear(); Barrage.I.wipe(); b.trick_t = 99.0; b.act_cd = 99.0; b.target = P; if not id in Boss.SNAKES: b.position = mid
			P.global_position = b._gnd(mid + (from - mid).rotated(Vector3.UP, go_ * TAU / 3.0)) + Vector3.UP * 0.3 if go_ in [1, 2] else from; P.velocity = Vector3.ZERO; P.shaken = 0.0; P.iframe = 0.0; P.bot = {"x": 1}; await get_tree().physics_frame; b.ploy.cast(14.0); b.act_cd = 99.0; out.append(await _dodge(14.0, still, mid, Geo.arena(id).r * 0.8)); b.ploy.finish(-1)
		print("CARD %-12s level %2d: in ten seconds standing %.1f hits %s, walking %.1f, %4d in the air at most" % [id, int(lv) + 1, (out[0][0] + out[1][0] + out[2][0]) / 4.2, out.slice(0, 3).map(func(o): return o[0]), out[3][0] / 1.4, maxi(out[0][1], out[3][1])]); check("%s is loud enough" % id, maxi(out[0][1], out[3][1]) > 60)
	_haste(1); Barrage.I.set_process(true); Enemies.I.clear(); Combat.I.clear()
func s_ploylook() -> void:
	## For the eye. PLOY=hoa,hermit: the set piece of each, what it sends out that does not hurt, and its spell card.
	P.god = true; Story.wake(); Enemies.I.paused = true; World.I.tod = 0.42; P.bot = {"x": 1}
	for id in OS.get_environment("PLOY").split(","):
		var b: Boss = await _ploy_at(id); b.wave = 3; b.heat = 1.0; var at := b._gnd(b.arena + Vector3(0, 0, 21)) + Vector3.UP * 0.3
		for what in ([0, 1] if Ploy.K.has(id) else [1]) + [2, 3]:
			b.queue.clear(); Combat.I.clear(); Barrage.here().wipe(); P.curse.clear(); P.curse.rest.clear(); P.curse.calm = 0.0; P.global_position = at; b.target = P; var t := 0.0
			match what:
				0: b.ploy.begin()
				1, 2: var q: Array = Jinx.OF[id][what - 1]; Jinx.cast(b, q[0], q[1])
				3: b.ploy.cast(12.0)
			while t < [3.4, 1.3, 1.3, 7.0][what]: await get_tree().process_frame; t += get_process_delta_time(); b.act_cd = 99.0; b.trick_t = 99.0; P.hp = P.max_hp; face(b.center().lerp(b.arena + Vector3.UP * 3.0, 0.5))
			if what in [1, 2]: P.curse.take(Jinx.OF[id][what - 1][0]); await wait(0.35)
			await snap(); if b.ploy.on: b.ploy.finish(-1)
			Jinx.wipe(b)
		Enemies.I.clear(); Game.boss = null; Game.boss_changed.emit(); Combat.I.clear(); Barrage.here().wipe()

func _acts(part: int) -> void:
	## Every attack of two bosses, as deep as it gets, against somebody who stands still: does it happen, does it fit in, can it be seen coming? How much it hurts is for people to judge. PAWA_EDGE=0: as at home.
	## The Gridlock marks where it breaks the surface half a second ahead, see s_answers.
	Enemies.I.paused = true; var C := Combat.I; var empty := []; var full := []; var early := []; var own := {}; var ids := Boss.ACTS.keys().filter(func(k): return k != "claude"); ids = range(ids.size()).filter(func(i): return i % 9 == part).map(func(i): return ids[i]); var deep := float(OS.get_environment("PAWA_EDGE")) if OS.has_environment("PAWA_EDGE") else 1.0
	for id in Boss.ACTS: for l in Boss.ACTS[id]: for a in l: own.get_or_add(a, {})[id] = true
	check("no two bosses share an attack", own.values().all(func(d): return d.size() == 1))
	check("six to begin with and six once they are angry", Boss.ACTS.keys().all(func(k): return Boss.ACTS[k].size() == 2 and Boss.ACTS[k].all(func(l): return l.size() >= 6))); check("and all of them are there", own.keys().all(func(a): return has_boss_act(a)) and Boss.SHARED.values().all(func(l): return l.all(func(a): return has_boss_act(a))))
	for id in ids:
		_haste(1); Enemies.I.clear(); C.clear(); _body(float(Geo.boss_level(id)), 8.0); var c: Vector3; var r := -1
		for i in 3: if Geo.HIDDEN[i].boss == id: r = i + 1
		if r > 0: _realm(r, Vector3(Geo.HIDDEN[r - 1].at.x, 6.0 if r == 3 else 0.0, Geo.HIDDEN[r - 1].at.y + 20)); c = World.I.stand(Geo.hidden(r)); Weather.I.change(Geo.HIDDEN[r - 1].b, "clear", 900.0)
		else: var ar: Dictionary = Geo.arena("hoa" if Geo.GUEST.has(id) else id); go(ar.p.x, ar.p.y + 18.0, 1.0); c = Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y); Weather.I.change(ar.b, "clear", 900.0)
		await wait(0.2); var b: Boss = Enemies.I.spawn("boss:" + id, c, 0.0); await wait(2.4); await _hear_out(b); var stand := P.global_position; var acts := {}; for ph in Boss.ACTS[id].size(): for a in Boss.ACTS[id][ph]: acts[a] = ph + 1
		_haste(6)
		for a in acts:
			var near := Vector3.ONE * 99.0; var most := 0; var marks := 0; var sooner := 9.0; var secs := 0.0; var shots := 0
			b.queue.clear(); C.clear(); b._act("mode", [""]); b.winding = false; b.shell_t = 0.0; b.hop = 0.0; b.goal = Vector3.ZERO; b.edge = deep; b.heat = maxf(deep, 0.08); b.rush = deep; b.phase = acts[a]; b.trick_t = 99.0; b.act_cd = 99.0; b.wave = 3; b.hp = b.maxhp * 0.9; b.target = P; b.stun = 0.0
			Enemies.I.units.filter(func(e): return not e.boss).map(func(e): Enemies.I._remove(e)); if not id in Boss.SNAKES and id != "deepfake": b.position = c
			P.global_position = stand; P.velocity = Vector3.ZERO; P.hp = P.max_hp; P.iframe = 0.0; P.shaken = 0.0; P.burn = 0.0; P.tox = 0.0; var known := {}; var t := 0.0; var had := Barrage.here().fired; var body: bool = id in Boss.SNAKES and not a in ["dive", "breach"]; if body: b.position = c + Vector3.UP * 26.0      # its body is not what is tested
			await get_tree().physics_frame
			secs = b.call("_a_" + a)
			while t < maxf(secs, 2.0) + 1.5:
				await get_tree().physics_frame; t += 1.0 / 60.0; b.trick_t = 99.0; b.act_cd = 99.0; if body: b.goal = c + Vector3(0, 26, 0) + Vector3(sin(t), 0, cos(t)) * 20.0
				for q in C.projs: if q.c.team == 1: var o: Vector3 = q.pos - P.center(); if o.length() < near.length(): near = o
				most = maxi(most, C.foes); marks = maxi(marks, C.teles.size() + C.rings.size())
				for m in C.teles: if not known.has(m): known[m] = true; if m.get("dmg", 0.0) > 0.0 and m.c.src == b: sooner = minf(sooner, m.dur)
				if not blind and absf(t - minf(secs * 0.55, 2.2)) < 0.009: face(b.center()); P.pitch = -0.3; _haste(1); await snap(); _haste(6)
				P.global_position = stand; P.velocity = Vector3.ZERO
				P.hp = P.max_hp; P.down = false
			shots = maxi(shots, Barrage.I.fired - had)
			var tag := "%s %s" % [id, a] + (" deep" if deep > 0.0 else ""); print("  %-26s %.1f s, %3d shots, %4d in patterns, %2d marks, closest %.1v" % [tag, secs, most, shots, marks, near], "  clock ", Time.get_ticks_msec() / 1000)
			if most + marks + shots == 0 and not a in ["fakes", "recommend", "mirror"]: empty.append(tag)
			if most > Combat.PCAP * 0.75: full.append([tag, most])
			if sooner < 0.75 and id != "gridlock": early.append([tag, snappedf(sooner, 0.01)])
	_haste(1); check("every attack does something %s" % str(empty), empty.is_empty()); check("none fills the air %s" % str(full), full.is_empty())
	check("every mark can be seen in time %s" % str(early), early.is_empty()); Enemies.I.clear(); C.clear()
func has_boss_act(a: String) -> bool: return (["boss"] + Story.CAST.values().map(func(f): return "cast/" + f)).any(func(f): return (load("res://actors/%s.gd" % f) as Script).get_script_method_list().any(func(m): return m.name == "_a_" + a))

func s_volleys0() -> void: await _volleys(0)
func s_volleys1() -> void: await _volleys(1)
func s_volleys2() -> void: await _volleys(2)
func s_volleys3() -> void: await _volleys(3)
func s_volleys4() -> void: await _volleys(4)
func s_volleys5() -> void: await _volleys(5)
func _volleys(part: int) -> void:
	## The powers a boss brings, as deep as the city, next to somebody who runs in circles: they fire, and never fill the air. See BossDB.budget and Boss._build.
	Enemies.I.paused = true; var C := Combat.I; var ids: Array = Geo.ARENAS.map(func(a): return a.boss); ids = range(ids.size()).filter(func(i): return i % 6 == part).map(func(i): return ids[i]); var mute := []; var full := []
	for id in ids:
		_haste(1); Enemies.I.clear(); C.clear(); var ar: Dictionary = Geo.arena(id); go(ar.p.x, ar.p.y + 18.0, 1.0); Weather.I.change(ar.b, "clear", 900.0); var c := Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y); await wait(0.2)
		var b: Boss = Enemies.I.spawn("boss:" + id, c, 0.0); await wait(2.4); await _hear_out(b); var at := P.global_position; _haste(6)
		for lv: float in [10.0]:
			_body(lv); var most := 0; var fired := 0; var secs := 0.0; var before := 0
			for turn in 2:
				var rng := RandomNumberGenerator.new(); rng.seed = turn * 31 + 7; b.deck = BossDB.roll(rng, id, lv); b.edge = Tricks.press(lv); b.dm = Floors.blow(lv)
				for k in 3:
					seed(turn * 7 + k); b.queue.clear(); C.clear(); b._act("mode", [""]); b.winding = false; b.shell_t = 0.0; b.hop = 0.0; b.phase = 2; b.wave = 3; b.hp = b.maxhp * 0.9; b.target = P; if not id in Boss.SNAKES: b.position = c
					P.global_position = at; P.velocity = Vector3.ZERO; P.hp = P.max_hp; P.iframe = 0.0; P.burn = 0.0; P.tox = 0.0; await get_tree().physics_frame
					var t := 0.0; var long: float = b._build(k); secs += long; before = 0
					while t < long + 1.5:
						await get_tree().physics_frame; t += 1.0 / 60.0; b.trick_t = 99.0; b.act_cd = 99.0; most = maxi(most, C.foes); fired += maxi(C.foes - before, 0); before = C.foes; if id in Boss.SNAKES: b.position = c + Vector3.UP * 8.0
						var pos := at + Vector3(sin(t * 0.62), 0, cos(t * 0.62)) * 13.0 - Vector3(0, 0, 13.0); pos.y = World.I.height(pos.x, pos.z, at.y) + 0.1
						P.global_position = pos; P.velocity = Vector3(cos(t * 0.62), 0, -sin(t * 0.62)) * 8.0
						P.hp = P.max_hp; P.down = false
			print("  %-11s level %2d: %5.1f shots a second, %3d in the air at most" % [id, int(lv) + 1, fired / secs, most]); if fired == 0: mute.append(id)
			if most > Combat.PCAP * 0.75: full.append([id, most])
	_haste(1); check("every boss uses what it brings %s" % str(mute), mute.is_empty()); check("none fills the air %s" % str(full), full.is_empty()); Enemies.I.clear(); C.clear()

func s_waves() -> void:
	## Each phase has a bar of its own, and no blow is strong enough to skip one. Help comes while it is a boss, and nobody helps in a duel.
	Enemies.I.paused = true; P.god = true
	for id in ["hoa", "oldgrowth", "algorithm"]:      # the city is the last one: after it the game stops to celebrate
		var ar: Dictionary = Geo.ARENAS.filter(func(a): return a.boss == id)[0]; Enemies.I.clear(); go(ar.p.x, ar.p.y + 20.0, 1.0); await wait(0.3); var b: Boss = Enemies.I.spawn("boss:" + id, Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y), Geo.LEVEL[ar.b]); await wait(2.4); b.deck = []; b.act_cd = 99.0
		var hit := func(to: float) -> void: b.act_cd = 99.0; Net.to_host("ehit", [[[b.eid, b.hp - to * b.maxhp, 0, Vector3.ZERO, 0]]]); await wait(0.1)
		var others := func() -> Array: return Enemies.I.units.filter(func(e): return not e.boss)
		var first: float = b.waves()[0] - 0.01; var H: Array = b.bars(); await hit.call(first); check("%s: all of a blow counts, and it calls for help (%.2f)" % [id, b.hp / b.maxhp], absf(b.hp / b.maxhp - first) < 0.005 and b.wave == 1 and b.bar(b.hp / b.maxhp) < 0.5)
		await wait(2.6); var there: Array = others.call(); check("helpers %s" % str(there.map(func(e): return e.type)), there.size() >= 2 and there.size() <= Boss.ROOM); await snap(); for e in there: e.take(1e7, 0, Vector3.ZERO, 1)
		await wait(0.2); await hit.call(0.05); check("%s: a blow this strong stops where the bar ends (%.2f)" % [id, b.hp / b.maxhp], absf(b.hp / b.maxhp - H[1]) < 0.005); check("  then there is a new one, all of it", await _until(func(): return b.phase == 2, 3.0) and b.bar() > 0.98); await snap(); await wait(2.6); for e in others.call(): e.take(1e7, 0, Vector3.ZERO, 1)
		await _until(func(): return not b.sealed(), 4.0); await wait(0.2); await hit.call(-1.0); check("a blow that is strong enough ends it", await _until(func(): return Game.boss == null, 3.0))
		await wait(1.0); Game.owed = 0; Game.ui.close_all()
	Enemies.I.clear(); await wait(0.3)

func s_drones() -> void:
	## Desk Drones around the hero, few and very many: they must leave the view to the front free.
	P.god = true; P.bot = {"x": false}; Game.tut = {"move": 1, "shoot": 1, "e": 1}; Enemies.I.paused = true; World.I.tod = 0.4; go(0, 330); get_viewport().scaling_3d_scale = 0.6; Combat.I.clear()
	for k in 5: Enemies.I.spawn("bear", P.global_position + Vector3((k - 2) * 4.0, 1, -18 - absf(k - 2) * 2.0), 60.0)
	await wait(0.6)
	for q in [["", 8, 2.0], ["", 40, 2.0], ["", 40, 14.0]]:
		Combat.I.clear(); equip(0, ([q[0]] if q[0] else []) + ["drone"], {"mana": 1e6}); var pw: Power = Game.powers[0]; var up := 0
		for i in 80:
			up = Combat.I.projs.filter(func(p): return not p.dead and p.d.id == "drone").size()
			if up >= q[1]: break
			pw.wait_cast = 0.0; pw.wait_rech = 0.0; pw.mana = 1e6; P._fire(0, pw, 0); await wait(0.03)
		await wait(0.6); face(P.global_position + Vector3(0, q[2], -18)); await wait(0.2); await snap()
		var cam := P.cam; var least := 9.0
		for p in Combat.I.projs: if p.d.id == "drone": var v := cam.global_basis.inverse() * (Combat.I.drone_at(p) - cam.global_position); least = minf(least, Vector2(v.x, v.y).length() / maxf(-v.z, 0.01))
		check("%d drones are up, and none is on the crosshair (%.2f)" % [up, least], up >= q[1] and least >= Combat.CLEAR - 0.01)

func s_travel() -> void:
	## How long it really takes to get about, on foot and by metro.
	Enemies.I.paused = true; P.god = true; var out := {}; go(0, 620); await wait(0.5); var spots := [Vector2(-60, 640), Vector2(60, 330)]
	for way in ["walk", "sprint"]:
		var best := 0.0
		for q in spots:
			go(q.x, q.y, 0.0); P.yaw = PI * 0.5; P.flow = 0.0; P.bot = {KEY_W: true, KEY_SHIFT: way == "sprint"}; await wait(0.6 if way == "walk" else 0.5); best = maxf(best, Vector2(P.velocity.x, P.velocity.z).length()); if way == "sprint": await wait(3.2); out["flow"] = maxf(out.get("flow", 0.0), Vector2(P.velocity.x, P.velocity.z).length())
		out[way] = best
	P.bot = {"x": 1}; print("  m/s ", out); check("walking, sprinting, flow: each clearly faster", out.sprint > out.walk * 1.3 and out.flow > out.sprint * 1.15 and out.flow < Player.FLOW * 1.1)
	var t: Array = Geo.TOWNS.map(func(a): return Vector2(a.p.x, a.p.y)); var legs := []; for i in range(1, t.size()): legs.append(t[i].distance_to(t[i - 1]))
	var mean: float = legs.reduce(func(a, b): return a + b, 0.0) / legs.size(); print("  town to town on average %d m: %.0f s at full flow, in a straight line. The metro: %.1f s" % [mean, mean / Player.FLOW, RideUi.END]); check("the metro is worth it from one town to the next", mean / Player.FLOW > RideUi.END * 3.0)

func s_parry() -> void:
	## The last boss shoots your own build at you, and you send it back. Then the limits on what lies on the ground.
	Enemies.I.paused = true; Enemies.I.clear(); var ar: Dictionary = Geo.ARENAS.filter(func(a): return a.boss == "algorithm")[0]; Weather.I.change(ar.b, "clear", 900.0); go(ar.p.x, ar.p.y + 16.0, 1.0); await wait(0.4)
	P.god = true
	var b: Boss = Enemies.I.spawn("boss:algorithm", Vector3(ar.p.x, World.I.height(ar.p.x, ar.p.y), ar.p.y), 10.0); await wait(2.4)
	for row in [[], ["pulse"], ["sixteen", "heartwood", "fworks"], ["laser"]]:
		var sh: bool = not row.is_empty(); for k in 2: equip(k, ["dmg", "dmg", "dmg", "dmg2", "dmg3"] + (row if sh else ["pulse"]))
		b.queue.clear(); b.act_cd = 99.0; b.hp = b.maxhp; Combat.I.projs.clear(); b._a_mirror(); b.act_cd = 99.0; var t := 0.0; var back := 0; var seen := {}
		while t < 4.6:
			if sh and Combat.I.zones.filter(func(z): return z.mirror).is_empty() and t > 0.4: var c := Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P); Combat.I.add_zone("shield", P.center(), 3.0, 5.0, 0, 0, c); Combat.I.zones[-1].mirror = true
			for p in Combat.I.projs: if p.c.team == 0 and not seen.has(p): seen[p] = true; back += 1
			b.act_cd = 99.0; await get_tree().process_frame; t += get_process_delta_time()
		var lost := (b.maxhp - b.hp) / b.maxhp; print("  %s: sent back %d, the boss lost %.1f%%" % [row, back, lost * 100]); if sh: check("a parried volley of %s hurts, but does not end the fight (%.1f%%)" % [row[-1], lost * 100], (back > 3 or row[-1] == "laser") and lost > 0.02 and lost < 0.4)
		if sh: await snap()
		for z in Combat.I.zones: z.ttl = 0.0
	Enemies.I.clear(); await wait(0.4); var c := Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P); var at := P.global_position + Vector3(0, 0, -14)
	for i in 12: Combat.I.add_zone("oil", at, 3.0, 9.0, 0.0, 0, c); Combat.I._react(at, 1.0, Mods.FIRE, c); await wait(0.05)
	await wait(0.4); var n: int = Combat.I.zones.filter(func(z): return z.kind == "fire").size(); check("twelve flasks of oil, one blaze (%d)" % n, n == 1)
	for z in Combat.I.zones: z.ttl = 0.0
	await wait(0.2); Combat.I.add_zone("wet", at, 4.0, 9.0, 0.0, 0, c); var e := Enemies.I.spawn("thug", at, 9.0); e.def = e.def.duplicate(); e.def.ai = "none"; await wait(0.2); var h0 := e.hp
	Combat.I._react(at, 1.0, Mods.ZAP, Combat.I.hostile_ctx(null, 2.5)); await wait(0.3); check("their lightning leaves them alone", e.hp == h0); Combat.I.zones[-1].tick = 0.0; Combat.I._react(at, 1.0, Mods.ZAP, c); await wait(0.3); check("yours does not (%d of %d)" % [int(h0 - e.hp), int(h0)], e.hp < h0)

func s_life() -> void:
	## A mediocre player with the starter kit, walking out of town and taking what comes.
	Game.stats.time = 200; P.yaw = 0.3; var low := 100.0; var t := 0.0; var goal := Vector3(-60, 0, 380); var taken := 0
	while t < 40.0:
		var e: Node3D = Combat.I.nearest(P.global_position, 42.0, 0, {}); if e and e.is_dummy(): e = null
		if e: face(e.center() + Vector3(randf_range(-0.6, 0.6), 0.2, 0))
		else:
			var d := goal - P.global_position; P.yaw = atan2(-d.x, -d.z); P.pitch = -0.1
			if Vector2(d.x, d.z).length() < 12: goal = Vector3(randf_range(-220, 40), 0, randf_range(330, 600))
		var near: bool = e != null and e.global_position.distance_to(P.global_position) < 9.0
		P.bot = {"fire0": e != null, "fire1": e != null, KEY_W: e == null, KEY_SHIFT: e == null, KEY_S: near, KEY_A: e != null and fmod(t, 2.4) < 1.2, KEY_D: e != null and fmod(t, 2.4) >= 1.2}
		if near and randf() < 0.02: P.jbuf = 0.1
		if P.hp < 35 and Game.drinks.cola > 0: Game.drink("cola"); taken += 1
		await get_tree().process_frame; t += get_process_delta_time(); low = minf(low, P.hp)
		if absf(t - 14.0) < 0.009 or absf(t - 30.0) < 0.009: await snap()
	print("40 s of play: kills %d, deaths %d, lowest hp %d, colas %d, gold %d, modules %d, potentials %d" % [Game.stats.kills, Game.stats.deaths, int(low), taken, Game.gold, Game.inv.values().reduce(func(a, b): return a + b, 0), Game.pots.size()])

func s_crowd() -> void:
	## The shortcuts for a big crowd give the same answers as looking at everybody, and a chain too long for one step still lands on all of them.
	Enemies.I.paused = true; go(-40, 330); P.god = true; var C := Combat.I; var at := P.global_position
	for k in 60: Enemies.I.spawn(["thug", "wasp", "slime", "wolf", "bear", "drone"][k % 6], at + Vector3(randf_range(-25, 25), 1, randf_range(-45, 5)), 9.0, k % 5 - 1)
	await get_tree().physics_frame; var L: Array = Enemies.I.list; C.projs.clear(); for i in 12: C.projs.append(Combat.Proj.new())
	C._stepping = true; C.strangers(); C._look_up(); var lost := 0; var wrong := 0; var seen := 0
	for i in 2000:
		var a := at + Vector3(randf_range(-30, 30), randf_range(0, 4), randf_range(-50, 10)); var far := randf_range(0.1, 2.5); var near := C.around(a, far)
		for k in L.size(): if Vector2(L[k].center().x - a.x, L[k].center().z - a.z).length() < far + L[k].hr: seen += 1; lost += int(not k in near)
		for k in range(1, near.size()): wrong += int(near[k] <= near[k - 1])
		var best: Node3D = null; var bd := 20.0
		for e in L: var d: float = e.center().distance_to(a) - e.rad; if not e.dead and d < bd: bd = d; best = e
		var x := C.nearest(a, 20.0, 0, {}); wrong += int((x == null) != (best == null) or x != null and absf(x.center().distance_to(a) - x.rad - bd) > 0.01)
	check("shots find everybody they could touch (%d of %d missed)" % [lost, seen], lost == 0 and seen > 500); check("and in the same order (%d wrong)" % wrong, wrong == 0)
	var p := Combat.Proj.new(); p.d = Mods.get_mod("spark"); p.c = Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P); p.dmg = 10.0; p.chain = 500; C.projs.clear(); C.hits = []; C._late.clear(); C._linked = 0
	var first: Enemy; var way := {}
	for one in L.filter(func(e): return not e.is_dummy()):      # the plain way to walk down a chain, from wherever it gets farthest: some starts are dead ends
		var to := {one.eid: true}; var from: Vector3 = one.center(); var last: Node3D = one
		while last != null:
			last = null; var bd := 13.0
			for e in L: var d: float = e.center().distance_to(from) - e.rad; if not e.dead and not to.has(e.eid) and d < bd: bd = d; last = e
			if last != null: to[last.eid] = true; from = last.center()
		if to.size() > way.size(): way = to; first = one
	var n := 20; for i in n: C._strike(p, first, Vector3.FORWARD, first.center())
	var now := C.hits.size(); check("a chain storm is spread out (%d hits at once)" % now, now == C.LINKS + n); while not C._late.is_empty(): C._catch_up()
	var got := {}; for h in C.hits: got[h[0]] = got.get(h[0], 0) + 1
	check("and every link of it lands (%d monsters)" % way.size(), way.size() > 30 and got.size() == way.size() and got.values().all(func(k): return k == n))
	C.hits = []; C._linked = C.LINKS; C._ways.clear(); p.chain = 1; p.fl = Mods.F_SPEED; p.vel = Vector3.FORWARD * 100.0; C._strike(p, first, Vector3.FORWARD, first.center()); p.vel = Vector3.ZERO; p.c = {"auth": false}
	var soon: float = C.hits[0][1]; C._catch_up(); check("a late link hits as hard as the shot did then", C.hits.size() == 2 and C.hits[1][1] > soon * 0.2); C.hits = []
	var twin: Enemy = L.filter(func(e): return e != first and not e.is_dummy())[0]; var was := twin.eid; twin.eid = first.eid; C._ways.clear(); C._look_up(); C._on(C._way(first), first); C._on(C._way(twin), twin)
	check("two pieces of one snake each have a chain of their own", C._way(first).size() == 1 and C._way(twin).size() == 1 and C._way(twin)[0] != twin); twin.eid = was; C._ways.clear(); C._stepping = false
	p.c = Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P); p.chain = 500; p.fl = 0; C._linked = 0; C._late.clear()
	for i in 20: C._strike(p, first, Vector3.FORWARD, first.center())
	check("a chain storm from the hand is spread out too (%d hits at once)" % C.hits.size(), C.hits.size() == C.LINKS + 20); C._late.clear(); C.hits = []
	var fx := Fx.I; fx.numbers.clear(); fx.sums.clear(); for i in 50: Fx.damage(900000 + i, at, 10.0, Color.WHITE, false)
	fx.numbers[-1].t = 0.1; Fx.damage(900049, at, 10.0, Color.WHITE, false); fx._process(0.15); check("a number that grows late still shows its sum", fx.numbers[-1].s == "20")
	for i in 400: Fx.damage(910000 + i, at, 10.0, Color.WHITE, false)
	fx._process(0.15); check("old numbers are forgotten (%d kept)" % fx.sums.size(), fx.sums.size() <= 150); fx.numbers.clear()

func s_stress() -> void:
	## PAWA_TALL=100: the same on that floor, with mergers in every module and monsters that split. PAWA_RULES=cover,habit: other rules.
	## With PAWA_BUILDS=<file> --r=<line> as well: a build out of tools/climb.gd instead, both hands.
	Enemies.I.paused = true; go(-40, 330); P.god = true; var b0 := 0.0; var tall := int(OS.get_environment("PAWA_TALL"))
	var ru := OS.get_environment("PAWA_RULES"); if tall > 1: Floors.put([_as(tall), Array(ru.split(",")) if ru != "" else ["split", "many", "hot", "bang"], ""])
	for i in 60: await get_tree().process_frame; b0 += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("empty world physics step %.2f ms" % (b0 / 60 * 1000))
	for k in 60: Enemies.I.spawn(["thug", "wasp", "slime", "wolf", "scorp", "drone"][k % 6], P.global_position + Vector3(randf_range(-30, 30), 1, randf_range(-45, -10)), 9.0 if tall <= 1 else Floors.level(_as(tall)), k % 5 - 1)
	equip(0, ["x4", "omg", "bees", "fworks", "saw", "x3", "zap", "split", "ball", "nail"], {"mana": 99999, "regen": 99999, "delay": 0.05, "rech": 0.05}); var fr := 0
	if OS.get_environment("PAWA_BUILDS") != "":
		var l := FileAccess.get_file_as_string(OS.get_environment("PAWA_BUILDS")).split("\n", false); var q: Dictionary = JSON.parse_string(l[_r() % l.size()].trim_prefix("BUILD ")); _floor_of(q)
		for i in 2: Game.powers[i] = Power.new(q.ps[i][0], q.ps[i][1])
		Game._regrow(); Game.touch(); P.bot = {"fire0": true, "fire1": true}
	elif tall > 1:
		for id in Game.powers[0].slots: if id != "": Game.own[id] = ["chain", "split", "bounce"].filter(func(k): return Mods.can_merge(id, k)).slice(0, 2)
		Game._regrow(); Game.touch()
	var worst := 0.0; var pk := 0; var t := 0.0; var ph := 0.0; var pr := 0.0; var t1 := 0
	P.bot = {"fire0": true, "fire1": OS.get_environment("PAWA_BUILDS") != ""}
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

func _wave(w: int, rules := [], gift := "") -> void:
	## As somebody who has come that far, in an endless game of their own. Nobody comes until the scene wants them to.
	Game.asc = Asc.TOP; Waves.I.forget(); Game.top = maxi(Game.top, 1); Floors.put([w, rules, gift]); Game.keep_up(w); Game.owed = 0; Waves.I.start(); await wait(0.2)
func _wipe() -> void:
	for e in Enemies.I.units.duplicate(): if Waves.here(e): e.take(1e12, 0, Vector3.ZERO, 1)
func _shoo() -> void:      # the same, but they leave nothing behind
	for e in Enemies.I.units.duplicate(): if Waves.here(e): Enemies.I.despawn(e)
func _through(sec := 60.0) -> bool:
	## Beats the wave that is on.
	return await _until(func(): _wipe(); return Waves.I.s.ph != "fight", sec)

func s_endless() -> void:
	## Ascension 10: the break in town, waves in other places, a boss, being beaten, and what is written down.
	var m := get_parent(); Game.new_game(10, ""); m.start("solo", ""); await wait(0.6); P = Game.player; P.bot = {"x": false}; P.god = true; var W := Waves.I; var t0_ := Game.modules_owned()
	check("Ascension 10 begins in a town, at wave 1", Game.asc == 10 and W.resting() and Floors.wave == 1 and Floors.endless() and W.s.boss == ""); check("with a little to begin with (%d modules, %d coins, %d choice)" % [t0_, Game.gold, Game.owed], Game.gold >= 150 and Game.owed == 1); Game.owed = 0; Game.ui.close_all(); await wait(0.5); await snap()
	var shop: Vector3 = Vector3.INF; for id in Game.poi.stock: for e in Game.poi.stock[id].list: if e.p.distance_to(P.global_position) < shop.distance_to(P.global_position): shop = e.p
	check("the shop is right there (%.0f m)" % shop.distance_to(P.global_position), shop.distance_to(P.global_position) < 14.0); check("nobody disturbs you", W.alive() == 0)
	var told := Waves.brings(); check("you are told what is coming: %s" % told, told.contains(Loc.t(Geo.BOSS_NAME[Geo.ARENAS[0].boss])) and told.contains("DPS")); await snap()
	W.s.t = -99.0; await wait(1.0); check("nobody hurries you", W.resting()); Game.ui.open_build(); await wait(0.4); Game.ui.close_all(); await wait(0.2)
	var at := P.global_position; W.ready(); await wait(0.5); check("ready: off you go, right away", W.s.ph == "fight" and P.global_position.distance_to(at) > 60.0); await wait(3.5); await snap()
	var seen_b := []; var gold := Game.gold
	for w in range(1, 5):
		check("wave %d in %s, %d monsters, level %.2f" % [w, Geo.BIOME_NAME[W.s.b], W.s.all, Floors.level()], Floors.wave == w and W.s.ph == "fight" and World.I.biome(P.global_position.x, P.global_position.z) == W.s.b); seen_b.append(W.s.b)
		check("  they live there", await _until(func(): return W.alive() > 0) and Enemies.I.units.all(func(e): return e.is_dummy() or W.s.b in EnemyDB.E[e.type].b)); await wait(1.0)
		P.global_position = W.s.c + Vector3(W.s.r + 30.0, 5.0, 0.0); await wait(0.2); check("  nobody walks out", Vector2(P.global_position.x - W.s.c.x, P.global_position.z - W.s.c.z).length() <= W.s.r); check("  it ends when they are all gone", await _through() and W.s.ph == "break"); await wait(0.5)
		if w == 1: check("  and pays", not Game.drops.items.is_empty() or Game.gold > gold); await snap()
		if w > 1: W.s.t = 0.3
		check("  the next one comes by itself", await _until(func(): return Floors.wave == w + 1 and W.s.ph == "fight", 14.0))
	check("never the same place twice in a row", range(3).all(func(i): return seen_b[i] != seen_b[i + 1])); check("the fifth is a boss, in its arena", W.s.boss == Geo.ARENAS[0].boss and P.global_position.distance_to(W.s.c) < W.s.r); check("it turns up", await _until(func(): return Game.boss != null)); await wait(2.6); await snap()
	var need: float = Game.boss.maxhp / 300.0; check("  as strong as we were told (%s)" % Kit.num(need), told.ends_with(Boss.advice(W.s.boss, Floors.level())) and absf(Boss.wants(W.s.boss, Floors.level())[0] / need - 1.0) < 0.001)
	Game.owed = 0; Game.boss.take(1e9, 0, Vector3.ZERO, 1); await _see_off(); check("it falls: a break, and a choice", await _until(func(): return W.s.ph == "break") and Game.owed == 1); await wait(4.5); await snap(); Game.owed = 0; Game.ui.over.visible = false; Game.ui.close_all(); W.s.t = minf(W.s.t, 0.5)
	check("then town, and wave 6 is next", await _until(func(): return W.resting(), 20.0) and Floors.wave == 6 and W.s.b == Geo.arena(Geo.ARENAS[0].boss).b); check("the record is written down", Game.top == 6 and Game.record == 6); Game.ui.over.visible = false; Game.ui.close_all()
	# what is written down
	var again := func(): Game.save(); var id := Game.world; m.to_title(); await wait(0.3); check("nothing goes on in the title", not W.on()); Game.open_world(id); m.start("solo", ""); await wait(0.6); P = Game.player; P.god = true; P.bot = {"x": false}
	await again.call(); check("loaded: wave 6, in town", Floors.wave == 6 and W.resting() and Game.asc == 10 and Game.top == 6 and W.paid == 5)
	W.ready(); await wait(0.6); P.hp = P.max_hp * 0.3; await again.call(); check("left in the middle of a wave: it starts again, and so does your trouble (%.0f of %.0f HP)" % [P.hp, P.max_hp], Floors.wave == 6 and W.s.ph == "fight" and P.hp < P.max_hp * 0.6)
	check("its prize", await _through() and W.s.ph == "break"); P.hp = P.max_hp * 0.5; await again.call(); check("left between two waves: the next one, and no free night in town", Floors.wave == 7 and W.s.ph == "fight" and P.hp < P.max_hp * 0.8); await snap()

func s_onelife() -> void:
	## The end of the endless waves: everybody down, a last look at it, and nothing to go back to. And ways around it that do not work.
	var m := get_parent(); var W := Waves.I; var o: OverUi = Game.ui.over; m.ui.menu._side("new"); m.ui.menu.lobby.level = 10; m.ui.menu.lobby.fresh_map = false; await wait(0.6); await snap(); Game.record = 9
	var q: Array = m.ui.menu._hit("newgo"); check("the endless waves are on the page of the adventure", not q.is_empty()); m.ui.menu._press(q)
	check("and they begin", await _until(func(): return Game.playing and not m._busy, 20.0) and Game.asc == Asc.TOP and Worlds.map_of(Game.world) == 0); await wait(0.3); P = Game.player; P.bot = {"x": false}; P.god = true; Game.stats.time = 500.0; Game.save(); var id := Game.world
	check("in good health", P.hp > P.max_hp - 0.5); check("a run that counts, saved", Game.run.ok and Game.run.from == 1 and Game.worlds.all[id].kept); W.ready(); await _until(func(): return W.s.ph == "fight"); await wait(1.0); Game.owed = 1
	P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); await wait(0.3); check("down, and it is written down at once", P.down and Game.worlds.all[id].p.run.get("over", false)); await snap()
	m.to_title(); await wait(0.3); Game.open_world(id); m.start("solo", ""); check("leaving now does not help", await _until(func(): return o.visible and o.kind == "fallen", 6.0)); P = Game.player; await wait(1.6); await snap()
	check("playing again has the keyboard, and the end says how far the record was (%d waves short)" % o.to_beat(), o.hover == "fagain" and o.kb and o.fell_at > 0 and o.to_beat() == 10 - o.fell_at)
	check("the save is gone", not Game.worlds.all.has(id) and not FileAccess.file_exists(Game.worlds.dir + id + ".json") and Game.world == ""); check("without a server it does not count", Board.I.state == "none" and Board.mine.due.is_empty()); check("no perk comes in between", o.kind == "fallen" and o.visible and Game.owed == 0)
	Game.save(); check("nothing writes it again", Game.worlds.all.is_empty()); o._press(o._hit("fagain")); check("start over: wave 1, and nothing of before", await _until(func(): return W.resting(), 6.0) and Floors.wave == 1 and not o.visible and Game.stats.kills == 0 and Game.stats.time < 20.0 and Game.world != id and Game.run.t < 5.0 and not Game.run.has("over"))
	# a save from before there was one life
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.stats.time = 500.0; Game.save(); id = Game.world; Game.worlds.all[id].p.erase("run"); m.to_title.call_deferred(); await wait(0.4); Game.worlds.all[id].p.erase("run"); Game.open_world(id); m.start("solo", ""); await wait(0.3); P = Game.player; P.bot = {"x": false}; await wait(0.3); check("an old run goes on, but does not count", W.on() and not Game.run.is_empty() and not Game.run.ok)
	P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); check("and has one life too", await _until(func(): return o.visible and o.kind == "fallen", 8.0) and Board.I.state == "old"); await wait(1.2)
	o._press(o._hit("fback")); await wait(0.5); check("back to the title, with nothing left of it", not Game.playing and m.ui.in_title() and Game.perks.is_empty() and Game.worlds.all.is_empty())

func _drop_dead() -> void: P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null)
func s_permadeath() -> void:
	## One life on the map as well, and -immortal, which takes a run off the Pawaboard for good.
	var m := get_parent(); var W := Waves.I; var o: OverUi = Game.ui.over; var c: ChatUi = Game.ui.chat; var say := func(t: String): c.open(); c.line.text = t; c.send()
	var told := []; Game.toast_added.connect(func(t, _c, _i, _s): told.append(t)); var heard := func(t: String) -> bool: var is_said := told.has(t); told.clear(); return is_said
	var begun := func(): m.start("solo", ""); await wait(0.4); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true
	Game.new_game(3); await begun.call(); check("a new world says so", heard.call("You have one life")); Game.stats.time = 500.0; Game.gold = 100; Game.save(); var id := Game.world
	_drop_dead(); check("down, written down at once, and no coins on the ground", P.down and Game.worlds.all[id].p.run.get("over", false) and Game.gold == 100); await wait(0.5); await snap()
	m.to_title(); await wait(0.3); Game.open_world(id); await begun.call(); check("leaving now does not help", await _until(func(): return o.visible and o.kind == "fallen" and o.fell_at == 0, 6.0)); await wait(1.2); await snap()
	check("the save is gone, and there is nothing for the Pawaboard", not Game.worlds.all.has(id) and Game.world == "" and Board.I.last.is_empty() and Board.mine.due.is_empty()); check("no way there from here", o._hit("fboard").is_empty())
	o._press(o._hit("fagain")); check("start over at the same level, with nothing of before", await _until(func(): return Game.playing and not o.visible, 6.0) and Game.asc == 3 and Game.world != id and Game.stats.time < 20.0 and not Game.run.has("over"))
	P = Game.player; P.bot = {"x": false}; Enemies.I.paused = true; await wait(0.3); _drop_dead(); check("the end comes without closing anything", await _until(func(): return o.visible and o.kind == "fallen", 5.0)); await wait(1.2); o._press(o._hit("fback")); await wait(0.4)
	# a save from before there was one life here
	Game.new_game(0); await begun.call(); Game.stats.time = 500.0; Game.save(); id = Game.world; m.to_title(); await wait(0.3); Game.worlds.all[id].p.erase("run"); Game.open_world(id); told.clear(); await begun.call(); check("an old save is told", heard.call("One life from now on"))
	# unlimited lives
	say.call("-Immortal"); check("-immortal", Game.unlimited() and Game.run.cheat and not Game.run.ok and heard.call("Unlimited lives")); await snap(); _drop_dead(); await wait(0.5); await snap(); check("up again by yourself", await _until(func(): return not P.down, 6.0) and Game.world == id and not o.visible)
	m.to_title(); await wait(0.3); Game.open_world(id); await begun.call(); check("a save remembers it", Game.unlimited() and Game.run.cheat and heard.call("Unlimited lives"))
	var best := Game.record; await _wave(26); await wait(0.4); check("and it stays that way in the waves", W.resting() and Game.unlimited() and Game.run.cheat and not Game.run.ok and Game.run.tok == ""); check("no record for that", Game.record == best); Game.owed = 0; Game.ui.close_all(); var w := Floors.wave
	W._fight(w); await wait(0.6); P = Game.player; _drop_dead(); await wait(0.4); check("down in a wave", P.down); await snap(); check("it starts over, from town", await _until(func(): return W.resting() and not P.down, 6.0) and Floors.wave == w and P.hp > P.max_hp - 1.0 and Game.world == id and not o.visible)
	say.call("-immortal"); check("off again, and still not one that counts", not Game.unlimited() and Game.run.cheat and not Game.run.ok and heard.call("You have one life")); W._fight(w); await wait(0.6); _drop_dead(); check("now it is over", await _until(func(): return o.visible and o.kind == "fallen", 6.0) and o.fell_at == w)
	check("and kept off the Pawaboard", Board.I.state == "cheat" and Board.mine.due.is_empty() and not Game.worlds.all.has(id)); await wait(1.2); await snap(); m.to_title(); await wait(0.3)
	Game.enter_practice(); m.start("practice", ""); await wait(0.4); P = Game.player; P.bot = {"x": false}; say.call("-immortal"); check("nothing to turn on in the practice room", c.log.any(func(q): return q.text == "No run ends in the practice room") and not Game.run.get("lives", false)); Game.immortal = false; await wait(0.1); P.iframe = 0.0; _drop_dead(); check("where you get up as before", P.down and await _until(func(): return not P.down, 6.0) and not o.visible); m.to_title(); await wait(0.3)

func _hops(n: int) -> int:
	## How many of n jumps in the air work, pressed one after the other.
	P.velocity = Vector3.ZERO; P.global_position.y += 6.0; for i in 4: await get_tree().physics_frame      # until it knows that it left the ground
	P.jumps = 1; var got := 0
	for i in n: P.velocity.y = -1.0; P.coyote = 0.0; P.jbuf = 0.14; await get_tree().physics_frame; await get_tree().physics_frame; got += int(P.velocity.y > 5.0); P.jbuf = 0.0
	return got
func s_coin() -> void:
	## -coin 500: that many coins, and a run that never counts again, like -immortal.
	var m := get_parent(); var c: ChatUi = Game.ui.chat; var say := func(t: String): c.log.clear(); c.open(); c.line.text = t; c.send(); await wait(0.1)
	var told := []; Game.toast_added.connect(func(t, _c, _i, _s): told.append(t)); var noted := func(t: String) -> bool: return c.log.any(func(q): return t in q.text)
	var begun := func(): m.start("solo", ""); await wait(0.4); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true
	Game.new_game(3); await begun.call(); Game.stats.time = 500.0; Game.gold = 7; Game.save(); var id := Game.world
	for t in ["-coin", "-coin ", "-coin x", "-coin 0", "-coin -5", "-coin 1.5", "-coin 5 5", "-coin 99999999999999999999"]: await say.call(t); check("'%s' gives nothing and says how" % t, Game.gold == 7 and Game.run.ok and not Game.run.cheat and noted.call("like -coin 500"))
	told.clear(); await say.call("-Coin 1500"); check("-coin 1500", Game.gold == 1507 and "You got 1,500 coins" in told); check("said once, and the run is off the Pawaboard", told.size() == 1 and Game.run.cheat and not Game.run.ok and not Game.unlimited() and not Game.flies()); await snap()
	await say.call("-coin  20"); check("again, on top", Game.gold == 1527); await say.call("-coins 20"); check("no other command", Game.gold == 1527)
	m.to_title(); await wait(0.3); Game.open_world(id); await begun.call(); check("a save keeps the coins and remembers it", Game.gold == 1527 and Game.run.cheat and not Game.run.ok)
	await say.call("-coin 999999999"); check("the most at once", Game.gold == 1527 + Game.COINS); m.to_title(); await wait(0.3)
	Game.new_game(0); await begun.call(); id = Game.world; Game.stats.time = 500.0; Game.save(); m.to_title(); await wait(0.3); Game.enter_practice(); m.start("practice", ""); await wait(0.4); P = Game.player; P.bot = {"x": false}; await say.call("-coin 500"); check("none in the practice room", Game.gold == 0 and noted.call("You need no coins")); m.to_title(); await wait(0.3)
	Game.open_world(id); await begun.call(); check("and no run hears of it", Game.gold == 0 and Game.run.ok and not Game.run.cheat); m.to_title(); await wait(0.3)

func s_fly() -> void:
	## -fly: jumps without end, and a run that never counts again, like -immortal.
	var m := get_parent(); var c: ChatUi = Game.ui.chat; var say := func(t: String): c.open(); c.line.text = t; c.send(); await wait(0.1)
	var told := []; Game.toast_added.connect(func(t, _c, _i, _s): told.append(t)); var heard := func(t: String) -> bool: var is_said := told.has(t); told.clear(); return is_said
	var begun := func(): m.start("solo", ""); await wait(0.4); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true
	Game.new_game(3); await begun.call(); Game.stats.time = 500.0; Game.save(); var id := Game.world; var few: int = await _hops(8); check("without it there is one jump in the air (%d)" % few, few == 1 and Game.run.ok)
	await say.call("-Fly"); var many: int = await _hops(8); check("-fly: as many as you like (%d of 8)" % many, many == 8 and heard.call("Unlimited jumps")); check("the run is off the Pawaboard, and still has one life", Game.run.cheat and not Game.run.ok and not Game.unlimited()); await snap()
	go(0, 0); P.global_position.y = 200.0; for i in 40: P.jbuf = 0.14; await wait(0.2)
	check("up into The Cloud that way (%d m)" % P.global_position.y, P.global_position.y > Geo.SKY_Y and not P.down); go(0, 330)
	m.to_title(); await wait(0.3); Game.open_world(id); told.clear(); await begun.call(); check("a save remembers it", Game.flies() and Game.run.cheat and heard.call("Unlimited jumps"))
	var best := Game.record; await _wave(26); await wait(0.4); check("and it stays that way in the waves, without a record", Game.flies() and Game.run.cheat and not Game.run.ok and Game.run.tok == "" and Game.record == best); Game.owed = 0; Game.ui.close_all()
	await say.call("-fly"); P = Game.player; few = await _hops(5); check("off again, and still not one that counts", few == 1 and not Game.flies() and Game.run.cheat and not Game.run.ok and heard.call("No more unlimited jumps"))
	var w := Floors.wave; Waves.I._fight(w); await wait(0.6); _drop_dead(); check("the end is kept off the Pawaboard", await _until(func(): return Game.ui.over.visible, 6.0) and Board.I.state == "cheat" and Board.mine.due.is_empty()); await wait(1.2); await snap(); m.to_title(); await wait(0.3)
	Game.new_game(0); await begun.call(); id = Game.world; Game.stats.time = 500.0; Game.save(); m.to_title(); await wait(0.3); Game.enter_practice(); m.start("practice", ""); await wait(0.4); P = Game.player; P.bot = {"x": false}; await say.call("-fly"); many = await _hops(5); check("free in the practice room", many == 5 and not Game.run.get("cheat", false)); m.to_title(); await wait(0.3)
	Game.open_world(id); await begun.call(); check("and no run hears of it", not Game.flies() and Game.run.ok and not Game.run.cheat); m.to_title(); await wait(0.3)

func s_lastwords() -> void:
	## Every way to go down, and what the screen says about it.
	Enemies.I.paused = true; Enemies.I.clear(); go(0, 330); await wait(0.4); Game.run["lives"] = true; var C := Combat.I; var o: OverUi = Game.ui.over
	var frail := func(hp: float):
		if P.down: P.respawn()
		P.god = false; P.iframe = 0.0; P.grace = 0.0; P.shaken = 0.0; P.burn = 0.0; P.tox = 0.0; P.wet_t = 0.0; P.hp = hp
	var dies := func(n: String, want: String): var there := await _until(func(): return P.down, 5.0); check("%s: %s" % [n, P.last_words()], there and P.last_words() == want)
	var e := mob("thug", Vector3(0, 0, -8), 1e6); var who := e.title(); check("nobody knows yet", P.last_words() == "")
	frail.call(1.0); enemy_shot(e.center(), P.center()); await dies.call("a shot", "Killed by " + who); await snap()
	frail.call(1.0); C.telegraph(P.global_position, 4.0, 0.3, 50.0, 0, C.hostile_ctx(e, 1.0)); Enemies.I.despawn(e); await wait(0.1); check("  the one who did it is gone", not is_instance_valid(e)); await dies.call("a blast of somebody who is gone", "Killed by " + who)
	e = mob("thug", Vector3(0, 0, -8), 1e6); e.elite = 0; who = e.title(); frail.call(1.0); Net.send_to(P.pid, "bump", [15.0, Vector3.ZERO, e.eid]); await dies.call("run over by an elite", "Killed by " + who)
	frail.call(P.max_hp); P.hurt(1.0, Mods.FIRE, Vector3.ZERO, e, false, "", C.hostile_ctx(e, 1.0).by); P.hp = 0.5; await dies.call("fire", "Burned to death by " + who)
	frail.call(P.max_hp); P.hurt(1.0, Mods.TOX, Vector3.ZERO, e, false, "", C.hostile_ctx(e, 1.0).by); P.hp = 0.5; await dies.call("poison", "Poisoned by " + who)
	frail.call(1.0); C.add_zone("tox", P.global_position, 4.0, 3.0, 20.0, 0, C.hostile_ctx(e, 1.0)); await dies.call("a pool", "Stood too long in what %s left behind" % who); C.clear()
	frail.call(1.0); Net.cast_all("tele", [e.eid, P.global_position, 3.4, 0.3, 15.0, 0, "tile"]); await dies.call("a tile", "Hit by a piece of the ceiling")
	for q in [["bolt", "Struck by lightning"], ["rock", "Hit by a falling rock"], ["bomb", "Killed by a lava bomb"], ["spore", "Poisoned by a puffball"]]:
		frail.call(1.0); Weather.I._land({"ev": q[0], "pos": P.global_position, "id": -1, "by": 0}); await dies.call(q[0], q[1]); C.clear()
	frail.call(1.0); C.prop_boom(P.global_position + Vector3(1, 0, 0), 5.0, 60.0, 0); await dies.call("a barrel", "Caught in an explosion")
	for q in [["lava", "Killed by lava"], ["cold", "Frozen to death"]]: frail.call(1.0); P.hurt(5.0, 0, Vector3.ZERO, null, true, q[0]); await dies.call(q[0], q[1])
	for l in ["zh", "ja"]: Loc.set_lang(l); await wait(0.2); await snap()
	Loc.set_lang("en")
	Game.run["lives"] = false; e = mob("thug", Vector3(0, 0, -8), 1e6); frail.call(1.0); enemy_shot(e.center(), P.center()); check("the last screen says it too", await _until(func(): return o.visible and o.kind == "fallen", 8.0) and o.fell_by == P.last_words() and o.fell_by != ""); await wait(1.2); await snap()
	o.fell_at = 12; await wait(0.3); await snap()

func s_crawl() -> void:
	## Down, but not stuck: you roll head over heels, slowly, and nothing else. Then a friend helps, and the other way round.
	Enemies.I.paused = true; Enemies.I.clear(); go(0, 330); P.yaw = 0.0; await wait(0.5); Game.stats.time = 500.0
	var q := Puppet.new(); q.pid = 99; q.pname = "Pal"; q.color = 3; get_parent().add_child(q); Game.puppets[99] = q; var put := func(o: Vector3): q.position = P.global_position + o; q.position.y = World.I.height(q.position.x, q.position.z) + 0.05; q.tp = q.position; q.got = true; q.visible = true; q.age = -1e4; q.velocity = Vector3.ZERO
	put.call(Vector3(0, 0, -30)); var w: int = Game.KEYS.fwd[0]; _drop_dead(); await wait(0.4); check("down", P.down); await snap()
	var a := P.global_position; P.bot = {w: true, Game.KEYS.dash[0]: true, Game.KEYS.jump[0]: true, "fire0": true}; var top := 0.0; var high := 0.0; var shots := 0; var tipped: float = P.rig.tum
	for i in 20: await wait(0.1); top = maxf(top, Vector2(P.velocity.x, P.velocity.z).length()); high = maxf(high, P.velocity.y); shots = maxi(shots, ours().size()); if i == 8 or i == 14: await snap()
	var far := Vector2(P.global_position.x - a.x, P.global_position.z - a.z).length(); check("rolls, slowly (%.1f m in 2 s, %.1f m/s at most)" % [far, top], far > 2.0 and far < 5.0 and top < 2.0); check("no jumping, no shooting", high < 1.0 and shots == 0 and P.down)
	check("head over heels (%.1f times)" % ((tipped - P.rig.tum) / TAU), tipped - P.rig.tum > TAU * 0.75)
	P.bot = {"x": false}; await wait(0.4); a = P.global_position; await wait(1.6); check("and stops", P.global_position.distance_to(a) < 0.05); check("flat on the face, seeing stars", absf(angle_difference(P.rig.rotation.x, -PI * 0.5)) < 0.1 and P.rig.dizzy > 0.0); await snap()
	put.call(Vector3(1.4, 0, 0)); q.rig.helping = true; await wait(0.2); a = P.global_position; P.bot = {w: true}; await wait(1.0); check("holds still while somebody helps", Rescue.helper(P) == q and P.global_position.distance_to(a) < 0.3); await snap()
	P.bot = {"x": false}; q.rig.helping = false; P._get_up(0.3); await wait(1.2); check("up again", not P.down and P.rig.tum == 0.0); P.bot = {w: true}; top = 0.0; for i in 4: await wait(0.1); top = maxf(top, P.velocity.length())
	check("and as quick as before (%.1f m/s)" % top, top > 6.0); P.bot = {"x": false}; P.god = true; await wait(0.5)
	q.down = true; put.call(Vector3(0.6, 0, -1.8)); q.velocity = Vector3(0, 0, -1.8); await wait(0.3); q.velocity = Vector3.ZERO; put.call(Vector3(0.6, 0, -1.8)); P.bot = {Game.KEYS.use[0]: true}; await wait(0.9); check("helping shows how far it is", P.help_t > 0.3 and q.rig.helped > 0.1); await snap()
	P.bot = {"x": false}; Game.puppets.erase(99); q.queue_free(); await wait(0.1)

func _signal(t: String) -> void: var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(t); f.close()
func _awaits(t: String, sec := 40.0) -> bool: return await _until(func(): return FileAccess.file_exists(code_file()) and FileAccess.get_file_as_string(code_file()) == t, sec)
func s_fallhost() -> void:
	## Pairs with s_falljoin: on the map a friend stays down until somebody helps, lives are the host's to give, and when both are down it is over for both.
	var m := get_parent(); DirAccess.remove_absolute(code_file()); m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); await wait(0.3); var o: OverUi = Game.ui.over; _signal(Net.room)
	check("a friend comes and falls", await _until(func(): return not Game.puppets.is_empty() and Game.puppets.values()[0].down, 40.0)); var q: Node3D = Game.puppets.values()[0]; await wait(16.0); check("nobody gets up alone", q.down and not o.visible and not Game.run.has("over"))
	Net.send_to(q.pid, "revive", []); check("but with a friend", await _until(func(): return not q.down, 5.0)); await _awaits("asked"); check("a guest cannot give lives", not Game.unlimited() and Game.run.ok)
	Game.give_coins(500); check("coins from the host", Game.gold == 500); Game.toggle_fly(); Game.toggle_lives(); check("the host can", Game.unlimited() and Game.flies()); _drop_dead(); _signal("lives"); check("both down, and up again", await _until(func(): return q.down, 10.0) and await _until(func(): return not q.down and not P.down, 20.0) and not o.visible)
	Game.toggle_lives(); check("one life again", not Game.unlimited() and Game.run.cheat); P.iframe = 0.0; _drop_dead(); _signal("one"); check("one is down", await _until(func(): return P.down)); check("both down: over", await _until(func(): return o.visible and o.kind == "fallen", 20.0)); check("the save is gone", Game.worlds.all.is_empty()); check("nobody starts over alone while the room is there", o._hit("fagain").is_empty()); await snap()
	_signal(Net.room + "!"); await _until(func(): return Game.puppets.is_empty(), 10.0); await _until(func(): return not Game.puppets.is_empty(), 10.0); await _until(func(): return Game.puppets.is_empty(), 10.0)
	var code := Net.room; var was := Net.world; await wait(1.2); o._press(o._hit("froom")); check("back to the room, alone: a new run at once", await _until(func(): return not o.visible and Game.world != "", 3.0) and Net.room == code and Net.is_host and Net.world == Game.world and Game.world != was)
	P = Game.player; P.god = true; P.bot = {"x": false}; check("with nothing of before", not P.down and not Game.run.has("over") and not Game.run.cheat and Game.stats.time < 10.0 and Enemies.I.units.any(func(e): return e.is_dummy())); _signal(code + "?"); check("and friends can come again", await _until(func(): return not Game.puppets.is_empty(), 15.0)); await _awaits("bye"); await wait(0.5)

func s_falljoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); var code := FileAccess.get_file_as_string(code_file()); m.start("join", code); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; var o: OverUi = Game.ui.over; await _until(func(): return not Game.puppets.is_empty() and not Game._wait); go(0, 334); await wait(1.0); _drop_dead(); check("down", P.down); await wait(1.0); await snap()
	check("up with help", await _until(func(): return not P.down, 30.0)); check("with 30%% of your health (%.0f of %.0f)" % [P.hp, P.max_hp], absf(P.hp - P.max_hp * 0.3) < P.max_hp * 0.01); P.god = true; var c: ChatUi = Game.ui.chat; c.open(); for t in ["-immortal", "-fly", "-coin 500"]: c.log.clear(); c.open(); c.line.text = t; c.send(); check("%s: not ours to give" % t, c.log.any(func(q): return "chooses, because it is their room" in q.text) and not Game.unlimited() and not Game.flies() and Game.gold == 0)
	await wait(0.6); _signal("asked")
	await _awaits("lives"); check("the host gave us lives", await _until(func(): return Game.unlimited() and Game.flies(), 5.0) and Game.run.cheat); check("and coins", Game.gold == 500); _drop_dead(); check("down and up by ourselves", P.down and await _until(func(): return not P.down, 20.0) and not o.visible); P.god = true
	await _awaits("one"); check("and took them back", await _until(func(): return not Game.unlimited(), 5.0) and Game.run.cheat); await wait(1.0); P.god = false; _drop_dead(); check("the end comes here as well", await _until(func(): return o.visible and o.kind == "fallen", 10.0)); check("this save is gone too", Game.worlds.all.is_empty())
	await _awaits(code + "!"); m.to_title(); await wait(0.5); m.ui.go("join", code); check("coming back is too late", await _until(func(): return m.ui.menu.status == Loc.t("That run has just ended."), 8.0) and not Game.playing and Game.worlds.all.is_empty())
	await _awaits(code + "?"); m.ui.go("join", code); check("but not for the next run", await _until(func(): return Game.playing and not Game._wait and not Game.puppets.is_empty(), 10.0)); await wait(1.0); check("which the server knows about", Game.playing and Game.world == Net.world and Game.world == Game.room_run and not Game.ended and not Game.player.down); _signal("bye"); m.to_title(); await wait(0.5)

func s_boardhost() -> void:
	## Pairs with s_boardjoin: two friends fall in the first wave, and the Pawaboard has both of them with what they carried.
	var m := get_parent(); var W := Waves.I; Board.loud = true; DirAccess.remove_absolute(code_file()); m.ui.menu.lobby.level = 10; m.ui.menu.name_in.text = "Hosty"; m.ui.go("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; check("a ticket for the run", await _until(func(): return Game.run.tok != "")); var tok: String = Game.run.tok; Game.powers[0].set_slots(["dmg", "spark", "fire"]); Game.own = {"spark": ["home"]}; Game.perks = ["cardio", "umbrella"]; Game._regrow(); Game.recompute(); Game.touch()
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); W.ready(); await _until(func(): return Game.puppets.values()[0].down, 25.0)
	check("one is down, the wave goes on", W.s.ph == "fight" and not Game.ui.over.visible); await wait(4.0); check("for as long as the other one stands", W.s.ph == "fight"); Game.powers[1].set_slots(["nade"]); Game.touch(); P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null)
	var o: OverUi = Game.ui.over; check("both down: the run is over", await _until(func(): return o.visible and o.kind == "fallen", 8.0)); check("sent, and it is number 1", await _until(func(): return Board.I.state == "done", 15.0) and Board.I.rank == 1 and Board.mine.due.is_empty()); await wait(0.8); await snap(); check("nobody starts over alone while the room is there", o._hit("fagain").is_empty())
	var f2 := FileAccess.open(code_file(), FileAccess.WRITE); f2.store_string(Net.room + "!"); f2.close(); await wait(9.0); check("the friend is back at the title", Game.puppets.is_empty()); o._press(o._hit("fboard")); await wait(0.4); var b: BoardUi = m.ui.board; check("the Pawaboard opens at the run", b.visible and b.pick == Board.id_of(tok)); check("with everything about it", await _until(func(): return b.runs.get(b.pick, {}).has("players"))); await wait(0.5); await snap()
	var e: Dictionary = b.runs.get(b.pick, {"players": []}); check("one entry for the two of them, wave 1", b.top.size() == 1 and e.players.size() == 2 and b.top[0].names.size() == 2 and int(b.top[0].wave) == 1); var me: Dictionary = {}; for q in e.players: if q.name == "Hosty": me = q
	check("names and final builds", "Joiny" in b.top[0].names and not me.is_empty() and me.powers.size() == 2 and me.powers[0].slots.slice(0, 3) == ["dmg", "spark", "fire"] and me.powers[1].slots[0] == "nade" and me.powers[0].grow.spark == "spark~home" and me.perks == ["cardio", "umbrella"]); b.who = 1; await wait(0.3); await snap()
	b.mouse = b.position + Vector2(-9, -9); for y in range(150, int(b.size.y), 6): if b.tip.is_empty(): b.mouse = Vector2(b.size.x * 0.38 + 90.0, y); await wait(0.05)
	check("modules and potentials explain themselves", b.tip.has("text")); await snap(); m.ui.close_board(); check("and back to the end of the run, still in the room", Net.online and o.visible and not b.visible and not m.ui.in_title())

func s_boardjoin() -> void:
	## Joins, falls first, and does not want its name on the list at first.
	Board.loud = true; await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); m.ui.menu.name_in.text = "Joiny"; m.ui.go("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; var W := Waves.I; check("the same run", await _until(func(): return W.on() and Game.run.get("tok", "") != "")); Game.settings.board = false; check("whoever does not want to has no name", Board.card().name == ""); Game.settings.board = true
	Game.owed = 0; Game.ui.over.visible = false; Game.ui.close_all(); await wait(0.5); W.ready(); await _until(func(): return W.s.ph == "fight", 20.0); P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); check("down first", P.down)
	check("the end comes here as well", await _until(func(): return Game.ui.over.visible and Game.ui.over.kind == "fallen", 25.0)); check("and is the same place on the list", await _until(func(): return Board.I.state == "done", 15.0) and Board.I.rank == 1); check("this save is gone too", Game.worlds.all.is_empty()); await _until(func(): return FileAccess.get_file_as_string(code_file()).ends_with("!")); m.to_title(); await wait(0.5)
	m.ui.go("join", FileAccess.get_file_as_string(code_file()).trim_suffix("!")); check("coming back is too late", await _until(func(): return m.ui.menu.status == Loc.t("That run has just ended."), 8.0) and not Game.playing and Game.worlds.all.is_empty())

func _tale(l: Dictionary) -> void: Awards.tally = l; for k in l: l[k] = float(l[k])
func s_awards() -> void:
	## The prize-giving: what is counted, who gets what, and that nobody is stuck in it.
	check("the most generous wins even with another record", Awards.give({1: {"give": 1.0}, 2: {"give": 2.0, "lava": 900.0}})[2].k == "give")
	var o: OverUi = Game.ui.over; Enemies.I.paused = true; Awards.on = true; check("nothing yet", Awards.sheet().keys().all(func(k): return k in ["down", "kill", "bag", "peace", "idle", "run"]))
	P.god = true; P.bot = {KEY_W: true}; await wait(1.0); P.bot = {"x": false}; P._dash(); P._jump(P.JUMP); Game.gold = 90; Game.spend(70); Game.give("cola", true); P.hp = 10.0; Game.drink("cola"); await wait(1.0); P.god = false; P.iframe = 0.0; P.grace = 0.0; P.hurt(1.0, 0, Vector3.ZERO, null); P.god = true
	var s := Awards.sheet(); print("  ", s); check("it counts", s.run >= 4.0 and s.dash == 1.0 and s.jump == 1.0 and s.spent == 70.0 and s.drink == 1.0 and s.hit == 1.0)
	Game.save(); var kept = JSON.parse_string(Game._pack()).tally; Awards.load_tally(kept); check("and is saved with the world", Awards.sheet() == s); check("nonsense is made safe", Awards.tidy({"lava": NAN, "jump": -4, "dash": "x", "what": 3.0, "run": 1e300}) == {"run": 1e12} and Awards.tidy("x").is_empty())
	var l := {3: {"lava": 9.0, "jump": 200.0, "aid": 1.0}, 1: {"aid": 4.0, "lava": 2.0}, 2: {}}; var g := Awards.give(l); print("  ", g); check("everybody gets one", g.size() == 3 and g[2].k == ""); check("for what they did most", g[1].k == "aid" and g[3].k in ["lava", "jump"])
	check("the same in every game", Awards.give({2: l[2], 1: l[1], 3: l[3]}).hash() == g.hash() or range(1, 4).all(func(i): return Awards.give({2: l[2], 1: l[1], 3: l[3]})[i] == g[i])); var six := {}; for i in 6: six[i + 1] = {}; for k in Awards.KINDS: six[i + 1][k] = 1000.0
	var all := Awards.give(six).values().map(func(q): return q.k); check("no prize twice: %s" % [all], range(6).all(func(i): return all.count(all[i]) == 1 and all[i] != "")); check("calm people are pacifists", Awards.give({1: {"peace": 90.0, "kill": 4.0}})[1] == {"k": "peace", "n": 4.0})
	for k in Awards.KINDS: check("%s has a picture" % k, Icons.ART.has(Awards.KINDS[k][2]))
	_tale({"lava": 14, "jump": 60}); P.shaken = 0.0; _drop_dead(); check("first the prizes", await _until(func(): return o.visible and o.kind == "fallen" and o.gala and o.cast.size() == 1, 8.0) and o.cast[0].k == "lava"); check("not the buttons yet", o._hit("fagain").is_empty()); await wait(2.4); await snap()
	var e := InputEventKey.new(); e.physical_keycode = KEY_ENTER; e.pressed = true; Input.parse_input_event(e); await wait(0.3); check("Enter goes on to the end of the run", o.visible and not o.gala and o.rigs.is_empty() and not o._hit("fagain").is_empty()); await wait(1.0); await snap()
	# six of them, on a won run
	var names := ["Shun", "Mochi", "小明", "BigKevin_2009", "さくら", "Al"]; for i in range(1, 6): Net.peers[i + 40] = {"name": names[i], "color": i * 2, "look": Look.random()}; Awards.sheets[i + 40] = [[{}, {"aid": 5.0, "jump": 900.0}, {"down": 7.0, "roll": 44.0}, {"chat": 44.0}, {"build": 1500.0}, {}][i], Time.get_ticks_msec()]
	Game.pname = names[0]; Awards.asked_at = Time.get_ticks_msec(); Awards.sheets[Net.my_id] = [{"lava": 23.0}, Awards.asked_at]; o.victory(); check("six cards", await _until(func(): return o.cast.size() == 6, 5.0) and o.cast[-1].me); await wait(2.0); await snap(); await wait(3.4); await snap(); check("all open", o.turned == 6); o._press(o._hit("on")); await wait(0.6); check("then the victory", o.visible and o.kind == "victory" and not o.gala and not o._hit("keep").is_empty()); o._press(o._hit("keep")); await wait(0.3); check("one button, and the run goes on", not o.visible and Game.playing and not Game.ui_open); Net.peers.clear(); Awards.on = false

func s_awardhost() -> void:
	## Pairs with s_awardjoin: both see the same prizes, and the way back to the room is behind them.
	Awards.on = true; var m := get_parent(); var o: OverUi = Game.ui.over; DirAccess.remove_absolute(code_file()); m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); _signal(Net.room); check("a friend falls", await _until(func(): return not Game.puppets.is_empty() and Game.puppets.values()[0].down, 40.0)); _tale({"aid": 2}); _drop_dead()
	check("both sheets are in", await _until(func(): return o.visible and o.gala and o.cast.size() == 2, 12.0)); var l := {}; for q in o.cast: l[q.id] = q.k
	check("one each: %s" % l, l.get(Net.my_id) == "aid" and l.values().count("lava") == 1 and o.cast[-1].me); await wait(2.6); await snap(); _signal("same"); o._press(o._hit("on")); await wait(1.4); o._press(o._hit("froom")); check("on to the next run", await _until(func(): return not Game.ended and not o.visible, 14.0)); await wait(0.5); check("which counts from nothing", not Awards.tally.has("aid")); await _awaits("bye"); await wait(0.5)

func s_awardjoin() -> void:
	Awards.on = true; await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); var o: OverUi = Game.ui.over; m.start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await _until(func(): return not Game.puppets.is_empty() and not Game._wait); go(0, 334); await wait(1.0); _tale({"lava": 12}); _drop_dead()
	check("the prizes come here as well", await _until(func(): return o.visible and o.gala and o.cast.size() == 2, 20.0)); var l := {}; for q in o.cast: l[q.id] = q.k
	check("the same ones: %s" % l, l.get(Net.my_id) == "lava" and l.get(Net.host_id) == "aid"); await _awaits("same"); check("whoever keeps watching is taken along", await _until(func(): return not Game.ended and not o.visible, 16.0) and o.gala == true); await wait(0.5); check("nobody is left on the stage", o.rigs.is_empty()); _signal("bye"); await wait(0.5)

func s_backhost() -> void:
	## Pairs with s_backjoin: the shops wait until everybody is ready, and after the end both go on in the same room.
	var m := get_parent(); var W := Waves.I; var o: OverUi = Game.ui.over; DirAccess.remove_absolute(code_file()); m.ui.menu.name_in.text = "Hosty"; m.ui.menu.lobby.level = 10; m.ui.go("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.owed = 0; _signal(Net.room); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); await _awaits("in"); Game.owed = 0; o.visible = false; Game.ui.close_all()
	W.ready(); await wait(0.5); check("one of two is ready", W.s.ready.size() == 1 and W.resting()); await snap(); W.ready(); await wait(0.3); check("or not after all", W.s.ready.is_empty()); W.s.t = -99.0; _signal("friend"); check("now the friend is", await _until(func(): return W.s.ready.size() == 1, 10.0) and not W.s.ready.has(Net.my_id)); await wait(3.0); check("and waits for us, however long it takes", W.resting()); await snap()
	W.ready(); check("both are: off they go", await _until(func(): return W.s.ph == "fight", 5.0)); Game.gold = 777; Game.stats.kills = 5; var code := Net.room; var was := Net.world; await wait(1.0); _drop_dead(); _signal("fall")
	check("the run is over", await _until(func(): return o.visible and o.kind == "fallen", 20.0)); check("still in the room", Net.online and Net.room == code and not Game.puppets.is_empty()); check("the friend wants to go back", await _until(func(): return Game.backs.size() == 1, 10.0)); await wait(1.2); check("not without us yet", Game.ended and Game.back_t < Game.BACK); await snap(); o._press(o._hit("froom"))
	check("both want to: a new run", await _until(func(): return not Game.ended and not o.visible, 3.0)); P = Game.player; P.bot = {"x": false}; P.god = true; check("in the same room, another world", Net.room == code and Net.world != was and Game.world == Net.world and Net.is_host); check("from the start, in town", W.resting() and Floors.wave == 1 and W.s.ready.is_empty() and Game.stats.kills == 0 and Game.gold < 777 and not P.down)
	check("the friend is there, on their feet", await _until(func(): return Game.puppets.size() == 1 and not Game.puppets.values()[0].down and Game.puppets.values()[0].global_position.distance_to(P.global_position) < 12.0, 8.0)); check("and we know what they carry", not Game.peer_builds.is_empty()); _signal(Net.world); Game.owed = 0; o.visible = false; Game.ui.close_all(); await wait(1.0); await snap()
	W.ready(); check("off again", await _until(func(): return W.s.ph == "fight", 15.0)); await _awaits("fight", 15.0); await wait(1.0); was = Net.world; _drop_dead(); check("over again", await _until(func(): return o.visible and Game.ended, 20.0)); check("the friend goes back, we do nothing", await _until(func(): return Game.backs.size() == 1, 10.0)); check("and are taken along after a while", await _until(func(): return not Game.ended, Game.BACK + 3.0) and Net.world != was and W.resting())
	_signal("last"); check("the friend leaves", await _until(func(): return Game.puppets.is_empty(), 10.0)); await wait(0.5); W.ready(); check("whoever left is not waited for", await _until(func(): return W.s.ph == "fight", 3.0))

func s_backjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); var W := Waves.I; var o: OverUi = Game.ui.over; m.ui.menu.name_in.text = "Joiny"; m.ui.go("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await _until(func(): return W.resting() and not Game._wait); Game.owed = 0; await wait(0.5); _signal("in"); await _awaits("friend"); check("nobody is ready", W.s.ready.is_empty()); W.ready(); check("the host has heard", await _until(func(): return W.s.ready.has(Net.my_id), 3.0)); await _awaits("fall"); var was := Net.world; _drop_dead()
	check("the run is over", await _until(func(): return o.visible and o.kind == "fallen", 20.0)); check("nobody starts over alone", o._hit("fagain").is_empty()); await wait(1.2); o._press(o._hit("froom")); check("a new run, when the host wants to as well", await _until(func(): return not Game.ended and not o.visible, 15.0)); P = Game.player; P.god = true; P.bot = {"x": false}
	check("in town, at the first wave", await _until(func(): return W.resting() and not Game._wait, 5.0) and Floors.wave == 1 and Game.stats.kills == 0 and not P.down and Net.online and not Net.is_host); check("the same world as the host", Net.world != was and await _awaits(Net.world, 15.0) and Game.world == Net.world); check("the host is there", Game.puppets.size() == 1 and not Game.peer_builds.is_empty())
	Game.owed = 0; o.visible = false; await wait(0.5); W.ready(); check("the same monsters come here", await _until(func(): return W.s.ph == "fight" and W.alive() > 0, 20.0)); _signal("fight"); await wait(0.5); _drop_dead(); check("over again", await _until(func(): return o.visible and Game.ended, 20.0)); was = Net.world; await wait(1.2); o._press(o._hit("froom")); check("on to the third", await _until(func(): return not Game.ended and W.resting(), 16.0) and Net.world != was); await _awaits("last"); m.to_title(); await wait(0.5)

func s_sites() -> void:
	## Where the waves take place: for every region how good the rings are, how long it takes to find one, and what one looks like. --r=<region> for one of them.
	P.god = true; Enemies.I.paused = true; Game.asc = Asc.TOP; await _wave(12); var W := Waves.I; var one := _tag() != ""
	for b in Geo.MAIN:
		if one and b != _r(): continue
		var worst := 0.0; var sum := 0.0; var most := 0; var spots := {}
		for i in 12: var t := Time.get_ticks_usec(); var c := W.site(b, 40.0); most = maxi(most, Time.get_ticks_usec() - t); var f := W._fault(b, Vector2(c.x, c.z), 40.0, 9.0); worst = maxf(worst, f); sum += f; spots[Vector2i(int(c.x / 20.0), int(c.z / 20.0))] = true
		check("%s: %.2f on average, %.2f at worst, %d places in 12, %.1f ms at most" % [Geo.BIOME_NAME[b], sum / 12.0, worst, spots.size(), most / 1000.0], worst < 0.6 and spots.size() > 5)
		Weather.I.change(b, "clear", 900.0); var at := W.site(b, 40.0); var t1 := Time.get_ticks_usec(); W._move({"ph": "fight", "b": b, "boss": "", "c": at, "r": 40.0, "cast": range(3).map(func(_i): return EnemyDB.pick(W.rng, b)), "left": 12, "all": 12, "t": 0.0, "ready": {}}); print("    everybody is there after %.0f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
		if blind: await wait(0.2); continue
		W.next_t = 1.0; Enemies.I.paused = false; await wait(4.0); await snap(); P.global_position = W.s.c + Vector3(30, 0, 0); P.global_position.y = World.I.height(P.global_position.x, P.global_position.z) + 0.3; P.yaw = -PI * 0.5; await wait(0.4); await snap()
		P.set_physics_process(false); P.global_position = W.s.c + Vector3(0, 60, 62); P.yaw = 0.0; P.pitch = -0.75; World.I.cam_pos = P.global_position; await wait(0.6); await snap(); P.set_physics_process(true); Enemies.I.paused = true; Enemies.I.clear()

func s_wavelook() -> void:
	## What the endless waves say on the screen, one after another. --r=1: the pages around them, --r=2: a boss, and losing to it.
	get_viewport().scaling_3d_scale = 0.4; P.god = true; Enemies.I.paused = true; Game.top = 17; Game.record = 23
	if _r() == 1 and _tag() != "":
		await _wave(26); await wait(1.2); Game.ui.open_map(false); await wait(0.6); await snap(); Game.ui.close_all(); Game.ui.open_pause(); await wait(0.6); await snap(); Game.save(); get_parent().to_title(); await wait(0.5)
		var u: Ui = Game.ui; u.menu._side("saves"); await wait(0.6); await snap(); u.menu._side("new"); u.menu.lobby.level = 10; await wait(0.6); await snap(); return
	await _wave(18, ["hot", "tiles"], "merge"); Game.owed = 0; await wait(1.4); await snap()
	if _tag() != "2": Waves.I._fight(18); await wait(1.4); await snap(); await wait(4.0); await snap(); await _through(); await wait(0.6); await snap(); return
	Waves.I._fight(20); await wait(1.4); await snap(); await wait(4.0); await snap(); P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); await wait(1.0); await snap(); await _until(func(): return Game.ui.over.visible and Game.ui.over.kind == "fallen"); await wait(1.4); await snap()

func s_waveramp() -> void:
	## A build out of tools/balance.gd --endless=1 --show=1 (PAWA_BUILDS, --r=<line>) in the last wave before its boss, and then against the boss, five
	## times as fast as usual. The player walks in circles, never dodges and is healed at once: "lives" is how often that would have been the end.
	var l := FileAccess.get_file_as_string(OS.get_environment("PAWA_BUILDS")).split("\n", false); var q: Dictionary = JSON.parse_string(l[_r() % l.size()].trim_prefix("BUILD ")); var w := int(q.lv); var W := Waves.I
	Game.top = w; await _wave(w - 1); Game.hearts = int(q.hearts); for i in 2: Game.powers[i] = Power.new(q.ps[i][0], q.ps[i][1])
	Floors.sealing = OS.get_environment("PAWA_SEALS") != "0"; Game._regrow(); Game.recompute(); Game.touch(); P.god = false; _haste(5)
	for k in 2:
		W._fight(w - 1 + k); var t := 0.0; var took := 0.0; var most := 0; var log := {}
		while W.s.ph == "fight" and t < 240.0:
			var e: Node3D = Game.boss if is_instance_valid(Game.boss) else Combat.I.nearest(P.global_position, 120.0, 0, {}); if e != null and e == Game.boss and e.seal == "staff": e = _tied(e)
			if e: face(e.center())
			P.bot = {"fire0": e != null, "fire1": e != null, KEY_W: e != null and e.global_position.distance_to(P.global_position) > 11.0 + e.rad, KEY_A: fmod(t, 5.0) < 2.5, KEY_D: fmod(t, 5.0) >= 2.5}; most = maxi(most, W.alive())
			if is_instance_valid(Game.boss): _seal_log(Game.boss, t, log); if Game.boss.seal == "visit" and Game.boss.spot.is_finite(): _walk_to(Game.boss)
			await get_tree().process_frame; t += get_process_delta_time(); took += P.max_hp - P.hp; P.hp = P.max_hp; P.down = false
		print("WAVE %d %s dps %d: %s in %.0f s, %.1f lives, %d at once%s" % [w - 1 + k, q.skill, q.dps, W.s.boss if W.s.boss != "" else Geo.BIOME_NAME[W.s.b], t, took / P.max_hp, most, "" if W.s.ph != "fight" else ", not done (%d left, boss at %d%%)" % [W.remaining(), int(Game.boss.hpf * 100) if is_instance_valid(Game.boss) else 0]], "" if log.is_empty() else "  seals %s" % log)
	_haste(1)

func _no_one_left() -> void: for b in Geo.ARENAS.map(func(a): return a.boss) + Terrace.KEYS + ["claude"]: Game.bosses_down[b] = true
func s_lift() -> void:
	## Once LADY CLAUDE is beaten, her book is a lift to the next world, ten levels higher. THE ALGORITHM leaves none behind.
	P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; Game.asc = 3; var poi := Game.poi; var id := -1; for n in poi.nodes: if poi.nodes[n].d.get("boss", "") == "algorithm": id = n
	Game.add_mod("home", 2, true); Game.powers[0].set_slots(["dmg", "spark", "fire", "", ""]); Game.touch(); Game.gold = 50000; Game.perks = ["cardio"]; Game.sigs = {"bylaw": true}; Game.hearts = 14.0; Game.gifts = 14; Game.stats.time = 500.0; Game.stats.kills = 77; Game.won = true; _no_one_left(); Game.bosses_down.erase("claude"); Terrace.I.raise(true)
	P.global_position = poi.nodes[id].d.p + Vector3(0, 0.5, 3); await wait(0.4); poi.use(); check("no lift where THE ALGORITHM stood", not Game.lift_open() and poi.near.get("text", "").contains("will not come back") and not Game.ui.over.visible)
	P.global_position = Vector3(0, Terrace.Y + 0.5, 3); await wait(0.4); check("the book opens a fight", poi.near.get("text", "") == "Open the book" and poi.nodes[Terrace.ID].l.text == "?"); Game.bosses_down["claude"] = true; Game.my_bosses = Game.bosses_down.duplicate(); await wait(0.4); check("and is a lift when she is beaten", poi.near.get("text", "").contains("lift") and poi.nodes[Terrace.ID].l.text == "LIFT"); await snap()
	var was := Game.world; var end := Boss.health("algorithm"); poi.use(); await wait(0.7); var o: OverUi = Game.ui.over; check("it says where it goes", o.visible and o.kind == "lift"); await snap(); o._press(o._hit("stay")); await wait(0.3); check("not yet", not o.visible and Game.world == was); poi.use(); await wait(0.7)
	Game.save(); check("the first world is saved", Game.worlds.all[was].kept); o._press(o._hit("go")); check("another world", await _until(func(): return Game.world != was and Game.playing and Game.player != null, 30.0)); P = Game.player; P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; await wait(0.8); poi = Game.poi
	check("NG+1, at the same ascension", Floors.plus == 1 and Game.asc == 3 and not Floors.endless() and Worlds.after(was) == Game.world); _levels(1); check("the first boss has as much as the last one had", is_equal_approx(Boss.health("hoa"), end)); await snap()
	check("you keep everything", Game.powers[0].slots[1] == "spark" and Game.inv.get("home", 0) == 2 and Game.gold == 50000 and Game.perks == ["cardio"] and Game.sigs.has("bylaw") and Game.owed == 0 and Game.stats.kills == 77 and Game.hearts == 14.0 and Game.skipped == 0)
	check("nobody has been beaten here", Game.bosses_down.is_empty() and Game.my_bosses.is_empty() and not Game.won and not o.visible); check("the shops open one by one again", poi.stock.keys().all(func(k): return poi.shut(k) == mini(Geo.LEVEL[poi.stock[k].d.b], 10)))
	check("the terrace is gone, and the book with it", not Terrace.I.there and not poi.nodes.has(Terrace.ID) and World.I.height(0, 0) < -1.0); check("it takes the place of the old save", not Game.worlds.all.has(was) and Game.worlds.all[Game.world].kept and Game.worlds.saves().size() == 1)
	go(0, 330); Enemies.I.spawn("thug", P.global_position + Vector3(0, 0, -9), Enemies.I.level_at(P.global_position)); await wait(0.2); var e: Enemy = Enemies.I.units[-1]; check("its monsters are at level 11 (%.1f, %s HP)" % [e.level + 1.0, Kit.num(e.maxhp)], e.level >= 10.0 and e.level < 10.5 and e.maxhp > Floors.lasts(1.0) * Floors.ramp(9.5)); Enemies.I.clear()
	var hp: float = P.max_hp; await _kill("hoa", 60.0); check("a boss pays a choice and max HP again", Game.owed == 1 and Game.hearts == 15.0 and P.max_hp > hp and Game.my_bosses.has("hoa")); check("and what is for sale grows with it (x%d)" % Floors.n, Floors.n > 1 and Game.poi.stock.keys().any(func(k): return poi.shut(k) == 0 and Geo.LEVEL[poi.stock[k].d.b] == 1))
	var m := get_parent(); id = Floors.n; was = Game.world; m.to_title(); await wait(0.5); m.ui.menu._side("saves"); await wait(0.4); check("the save says which world it is", m.ui.menu.lobby.title_of(Game.worlds.all[was]).contains("NG+1")); await snap(); Game.open_world(was); m.ui.go("solo", ""); await _begun()
	check("and goes on there", Floors.plus == 1 and Floors.n == id and Game.tier() == 1 and Game.gold >= 50000 and Game.hearts == 15.0); Game.enter_practice(); check("the practice room is not harder for it", Floors.base() == 0); Game.leave_practice(); check("and the world still is", Floors.base() == 10)
	_no_one_left(); Game.my_bosses = Game.bosses_down.duplicate(); Game.take_lift(); check("and on to NG+2", await _until(func(): return Game.world != was and Game.playing and Game.player != null, 30.0)); P = Game.player; P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; await wait(0.5); _levels(2); check("still with everything", Game.gold >= 50000 and Game.inv.get("home", 0) == 2 and Game.hearts == 15.0)

func _levels(k: int) -> void:
	var by := 10 * k + 1; check("NG+%d: the regions from level %d, THE ALGORITHM at %d, the hidden three at %d, LADY CLAUDE at %d" % [k, by, by + 10, by + 12, by + 14], Floors.plus == k and range(11).all(func(l): return Floors.lv(Geo.ARENAS[l].b) + 1 == by + l and Geo.boss_level(Geo.ARENAS[l].boss) + 1 == by + l) and Geo.boss_level("algorithm") + 1 == by + 10 and Geo.HIDDEN.all(func(h): return Geo.boss_level(h.boss) + 1 == by + 12) and Geo.boss_level("claude") + 1 == by + 14)

func s_liftmap() -> void:
	## From a random map the lift goes to another random one.
	var m := get_parent(); m.to_title(); await wait(0.5); Game.new_game(2, Worlds.on_map(42, PackedByteArray([1, 2, 3, 4]))); m.ui.go("solo", ""); check("a random map", await _begun(90.0) and Geo.map > 0); var sd: int = Geo.map; var was := Game.world; Game.gold = 4321; Game.stats.time = 500.0; _no_one_left(); Game.my_bosses = Game.bosses_down.duplicate(); Game.found = {"1": 1}
	Game.take_lift(); check("on we go", await _until(func(): return Game.world != was and Game.playing and not m._busy, 90.0)); P = Game.player; P.god = true; await wait(0.8); check("another random map (%d, then %d)" % [sd, Geo.map], Geo.map > 0 and Geo.map != sd and Worlds.map_of(Game.world) == Geo.map); _levels(1)
	check("with what we had, and nothing of the old map", Game.gold == 4321 and not Game.found.has("1") and Game.tier() == 0 and Worlds.follows(Game.world, was) and not Game.worlds.all.has(was) and P.is_on_floor()); await snap()

func s_firsthp() -> void:
	## Same monster and combat level on both sides of the region boundary, even after the arcade bonus.
	var E := Enemies.I; E.paused = true
	var here := Vector3(0, 10, 470); var there := Vector3(59, 5, 838)
	var first := E.camps.find_custom(func(c): return c.b == Geo.B.PLAINS)
	var second := E.camps.find_custom(func(c): return c.b == Geo.B.ISLAND)
	check("both regions have camps", first >= 0 and second >= 0)
	for el in [-1, EnemyDB.coded(0, 1), EnemyDB.coded(0, 2), EnemyDB.coded(0, 3)]:
		var lv := E.level_at(here) + (0.5 if el >= 0 else 0.0)
		var a := E.spawn("thug", here, lv, el); var b := E.spawn("thug", there, lv, el)
		check("level 1, rank %d: %.1f HP instead of %.1f, same damage" % [a.rank, a.hp, b.hp], is_equal_approx(a.maxhp, Floors.FIRST_MONSTER_HP * b.maxhp) and a.hp == a.maxhp and a.dm == b.dm and a.tough == b.tough)
		var outside := E.spawn("thug", there, lv, el, [], first)
		var inside := E.spawn("thug", here, lv, el, [], second)
		check("a camp keeps its own health on either side of a border, rank %d" % a.rank, is_equal_approx(outside.maxhp, a.maxhp) and is_equal_approx(inside.maxhp, b.maxhp))
		a.rescale(3); b.rescale(3); check("the same ratio with three players", is_equal_approx(a.hp, Floors.FIRST_MONSTER_HP * b.hp))
	var dummy := E.spawn("dummy", here, 0.0, -1, [""]); check("practice dummies keep full health", dummy.hp == EnemyDB.E.dummy.hp)

func s_learning() -> void:
	## What builds learn in the endless waves: mergers, stronger potentials, your own idea. And saves from when there were floors.
	P.god = true; Enemies.I.paused = true; Game.powers[0].set_slots(["dmg", "spark", "fire", "", ""]); check("levels stay what they are on the map", Floors.lv(Geo.B.PLAINS) == 0)
	await _wave(26); Game.add_mod("home", 2, true); Game.touch(); Game.gold = 50000; Game.inv["home"] = 2; check("the endless waves", Game.asc == 10 and Floors.wave == 26 and Waves.I.resting())
	Game.choose_perk("merge:spark:home"); Game.owed = 0; check("a merger takes no slot", Game.own.spark == ["home"] and Game.powers[0].slots.count("home") == 0 and Mods.get_mod(Game.grow.spark).own_ids == ["home"])
	var twice := 2 if Floors.pays("core") else 1; var pm: int = Game.powers[1].pot.mana; Game.choose_perk("core:1"); check("a stronger potential", Game.powers[1].pot.mana > pm and Game.powers[1].pot.up == twice)
	var cap: int = Game.powers[0].pot.cap; for k in ["slot", "always:kb", "always:home", "affix:crit", "affix:crit"]: Game.choose_perk("core:0:" + k)
	var pt: Dictionary = Game.powers[0].pot; check("a potential learns: a slot, two free modules, two bonuses", pt.cap == cap + twice and Game.powers[0].slots.size() == pt.cap and Mods.gifts(pt).size() == 2 * twice and Mods.bonus(pt.affix, "crit") == 2 * twice)
	# your own idea, by hand: J at the bag, J at the shot
	Game.add_mod("nade", 2, true); Game.choose_perk("idea"); Game.owed = 0; Game.ui.open_build(); await wait(0.6); var u: BuildUi = Game.ui.build
	for a in u.areas: if a[1] == "inv" and a[2] == "nade": u.mouse = a[0].get_center()
	u._idea(); check("something in hand", u.putting == "nade"); await wait(0.3); await snap()
	for a in u.areas: if a[1] == "slot" and a[2] == [0, 1]: u.mouse = a[0].get_center()
	var left_n: int = Game.inv.nade; u._idea(); check("a grenade inside of every spark", Game.own.spark == ["home", "nade"] and Game.inv.nade == left_n - 1 and Game.ideas == 0 and u.putting == ""); Game.ui.close_all()
	P.pitch = -1.2; P.bot = {"fire0": true}; var seen_n := false; for _i in 90: await get_tree().process_frame; seen_n = seen_n or Combat.I.projs.any(func(q): return q.d.id == "nade")
	P.bot = {"x": false}; check("and it comes out", seen_n)
	var learnt: Dictionary = Game.powers[0].pot.duplicate(true); var days := Game.diary.size(); var w := Floors.wave; Game.save(); var t := Game._pack(); var ow := Game.own.duplicate(true); Game._unpack(t); check("all of it is saved", Floors.wave == w and Game.own == ow and Game.powers[1].pot.up == twice and Game.powers[0].pot == learnt and Game.diary.size() == days and days > 4); Game.recompute()
	# saves from before
	var bought: Dictionary = JSON.parse_string(t); bought["ups"] = {"spark": 9, "nade": 4}; Game._unpack(JSON.stringify(bought)); check("upgrades in an old save are gone, what is built in stays", Game.own == ow and Game.grow.keys() == ["spark"] and not Game._pack().contains("\"ups\"")); Game._unpack(t); Game.recompute()
	var old: Dictionary = JSON.parse_string(t); old.erase("wave"); old.asc = 4.0; old.bosses = {"hoa": true}; var up := {"asc": 4.0, "p": old.duplicate(true)}; up.p["floor"] = [5.0, ["hot"], "cash"]; Worlds._modern(up)
	check("somebody from floor 5 goes on in the waves (wave %d, level %.1f)" % [up.p.wave[0], Floors.level(up.p.wave[0])], up.asc == 10 and absf(Floors.far_of(up.p.wave[0]) - 26.0) < 2.0 and up.p.moved == "floors" and up.p.bosses.is_empty()); var g := str(up); Worlds._modern(up); check("only once", str(up) == g)
	var ten := {"asc": 10.0, "p": old.duplicate(true)}; ten.p["floor"] = [1.0, [], ""]; Worlds._modern(ten); check("a run at 10 goes on at 9", ten.asc == 9 and ten.p.wave[0] == 0 and ten.p.bosses.has("hoa") and ten.p.moved == "ten"); var four := {"asc": 4.0, "p": old.duplicate(true)}; Worlds._modern(four); check("all others stay as they are", four.asc == 4 and four.p.wave[0] == 0 and not four.p.has("moved"))
	Game._unpack(JSON.stringify(four.p)); check("and can be opened", not Floors.endless() and Floors.n == 1); Game._unpack(t); Game.recompute(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func s_seals() -> void:
	## Every seal holds against any blow, opens for what it asks and for nothing else, and gives up in the end. Then the rules that look at how you hit.
	P.god = true; Enemies.I.paused = true; check("no seals on the map", Floors.seals("algorithm").is_empty()); Floors.put([170, [], ""]); Game.recompute(); var a := Geo.arena("hoa"); go(a.p.x, a.p.y + 20.0, 1.0); await wait(0.3)
	var b: Boss = Enemies.I.spawn("boss:hoa", Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y), 1.0); await wait(2.4); b.act_cd = 1e9; b.def.sp = 0.0; var pic := 0
	check("wave 170: two seals, and the map knows them", Floors.seals("hoa").size() == 2 and MapUi._seals("hoa").contains(Loc.t(Floors.SEALS[Floors.seals("hoa")[0]][0])))
	b.take(1e30, 0, Vector3.ZERO, 1); check("no blow goes through a seal", not b.dead and b.sealed() and absf(b.hp / b.maxhp - Floors.seal_at(0, 2)) < 0.001)
	for k in Floors.SEALS:
		b.queue.clear(); b.broken = 0; b.hp = b.maxhp * 0.6; b.open_t = 0.0; b.wave = 3; b.phase = 2; b._close(k); await wait(0.1); var h := b.hp; var c := Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)
		b.take(1e30, 0, Vector3.ZERO, 1); await wait(0.3); check("%s: closed" % k, b.sealed() and is_equal_approx(b.hp, h))
		if k in ["staff", "visit"]:
			for i in 40: Combat.I.raw_damage(b, 50.0, 0, Vector3.ZERO, b.center(), c); c.i = 1 - c.i
			await wait(0.4); check("%s: shooting it is no help" % k, b.sealed())
		await snap()
		match k:
			"staff":
				await wait(0.8); check("staff: they are here, and marked", b.ties.size() == int(b.seal_goal) and Hud._wanted().size() == b.ties.size()); for i in b.ties.duplicate(): Enemies.I.by_id[i].take(1e30, 0, Vector3.ZERO, 1)
			"stamp": for i in int(b.seal_goal): Combat.I.raw_damage(b, 1.0, 0, Vector3.ZERO, b.center(), c)
			"turns":
				for i in 20: Combat.I._by = "nail"; Combat.I.raw_damage(b, 50.0, 0, Vector3.ZERO, b.center(), c)
				await wait(0.3); check("turns: the same module hardly counts (%.2f)" % b.seal_have, b.seal_have <= 2.0)
				for i in int(b.seal_goal) + 2: Combat.I._by = ["spark", "nail"][i % 2]; Combat.I.raw_damage(b, 50.0, 0, Vector3.ZERO, b.center(), c); await wait(0.25)
				Combat.I._by = ""
			"air":
				b.burn = 0.0; await wait(1.5); var had := b.seal_have; await wait(1.0); check("air: a pause costs progress", b.seal_have < had or had == 0.0)
				for i in 100:
					if not b.sealed(): break
					Combat.I.raw_damage(b, 1.0, 0, Vector3.ZERO, b.center(), c); await wait(0.1)
			"visit":
				var spots := {}
				for i in 100:
					if not b.sealed(): break
					spots[b.spot] = true; P.global_position = b.spot + Vector3.UP * 0.3; await wait(0.1)
				check("visit: it moved", spots.size() >= 2)
		await wait(0.4); check("%s: open" % k, not b.sealed() and b.broken == 1 and b.open_t > 0.0 and b.armor_at(b.center()) > 1.4 and b.spot_node == null)
	b.broken = 1; b.hp = b.maxhp * 0.5; b._close("turns"); var st := Enemies.I.state(); b.seal = ""; b.broken = 0; Enemies.I.apply_state(st); check("whoever joins sees the same seal", b.seal == "turns" and b.broken == 1)
	b.seal_t = Boss.PATIENCE; await wait(0.2); check("nobody is stuck for ever", not b.sealed()); b.take(1e30, 0, Vector3.ZERO, 1); check("behind the last seal it dies", b.dead or b is Persona and (b.bow_t >= 0.0 or b.out)); await wait(0.3); Enemies.I.clear()
	# the rules
	var mob := func(k: String, off: Vector3, el := -1) -> Enemy: var e := Enemies.I.spawn(k, P.global_position + off, 40.0, el); e.def = e.def.merged({"sp": 0.0, "ai": "none"}, true); return e
	var hit := func(e: Enemy, by: String) -> float: Combat.I.hits.clear(); Combat.I._by = by; Combat.I.raw_damage(e, 100.0, 0, Vector3.ZERO, e.center(), Player.ctx([0, [], P.center(), Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, -9.0], true, P)); Combat.I._by = ""; return snappedf(Combat.I.hits[-1][1], 0.1)
	go(-40, 330); await wait(0.3); Floors.put([10, ["habit"], ""]); var e: Enemy = mob.call("thug", Vector3(0, 0, -5)); var got := [hit.call(e, "nail"), hit.call(e, "nail"), hit.call(e, "spark"), hit.call(e, "")]; check("Seen It Before %s" % [got], got == [100.0, 65.0, 160.0, 100.0])
	Floors.put([10, ["close"], ""]); got = [hit.call(mob.call("thug", Vector3(0, 0, -5)), "nail"), hit.call(mob.call("thug", Vector3(0, 0, -15)), "nail"), hit.call(mob.call("thug", Vector3(0, 0, -30)), "nail")]; check("Return to Office %s" % [got], got == [140.0, 100.0, 50.0])
	Enemies.I.clear(); Floors.put([10, ["cover"], ""]); e = mob.call("thug", Vector3(0, 0, -5)); var boss_e: Enemy = mob.call("thug", Vector3(4, 0, -5), 1); got = [hit.call(e, "nail"), hit.call(boss_e, "nail")]; boss_e.take(1e30, 0, Vector3.ZERO, 1); await wait(0.5); got.append(hit.call(e, "nail")); check("Middle Management %s" % [got], got == [15.0, 100.0, 100.0])
	check("Overtime: %.2f at first, %.2f after half a minute" % [Enemy.overtime(3.0), Enemy.overtime(30.0)], Enemy.overtime(3.0) == 1.0 and Enemy.overtime(30.0) > 1.6 and Enemy.overtime(1e6) < 2.0); Enemies.I.clear(); Floors.clear()

func s_upstairs() -> void:
	## Every screen that knows about the endless waves, as somebody who is far sees it.
	P.god = true; Enemies.I.paused = true; Game.add_mod("home", 2, true); Game.powers[0].set_slots(["dmg", "spark", "fire", "", ""]); Game.gold = 125000; Game.perks = ["cardio"]; Game.record = 97
	for k in ["slot", "always:kb", "always:crit", "always:chain", "affix:crit", "affix:fire", "affix:crit"]: Mods.learn(Game.powers[0].pot, k)
	Game.powers[0].set_pot(Game.powers[0].pot)
	Game.ideas = 1; Game.own = {"spark": ["chain", "m_fire", "nade", "crit", "crit", "split", "saw", "big"], "dmg": ["crit"]}; Game.top = 91; await _wave(91, ["front", "many", "tiles"], "merge"); Game._regrow(); Game.touch(); await wait(2.0); await snap()
	Game.ui.open_build(); await wait(0.8); var u: BuildUi = Game.ui.build
	for a in u.areas: if a[1] == "slot" and a[2][0] == 0 and a[2][1] == 1: u.mouse = a[0].get_center(); Game.ui.at = u.mouse
	await wait(0.8); check("the module under the mouse, with all that is in it", u.tip.get("id", "") == "spark" and not u.areas.any(func(a): return a[1] == "grow")); await snap(); Game.ui.close_all(); Game.ui.open_map(false); await wait(0.6); await snap(); Game.ui.close_all()
	Game.ui.open_pause(); await wait(0.6); await snap(); Game.ui.close_all()
	# what a build that has come far gets to choose from
	Game.ui.over.perks(["merge:fire:nade", "core:0:always:home", "core:1:slot", "idea"]); await wait(1.4); await snap(); Game.ui.over.visible = false

func s_rules() -> void:
	## Every monster and every boss under every rule, and then so far up that numbers get long.
	Enemies.I.paused = true; P.god = true; Game.gold = 0
	for r in Floors.RULES:
		Floors.put([85, [r], "rare"]); Game.recompute(); go(-40, 330); var bad := []; var n := 0
		for k in EnemyDB.E:
			if k == "dummy": continue
			var e := Enemies.I.spawn(k, P.global_position + Vector3(n % 7 * 3 - 9, 3.0 if EnemyDB.E[k].ai == "fly" else 0.0, -9.0 - n / 7 * 3), Enemies.I.level_at(P.global_position), n % 4 if n % 5 == 0 else -1); n += 1
			if not is_finite(e.maxhp) or e.maxhp < 100.0 or e.maxhp > 1e7: bad.append([k, e.maxhp])
		check("%s: all monsters of wave 85 %s" % [r, bad], bad.is_empty()); await wait(1.6)
		for e in Enemies.I.units.duplicate(): if not e.boss and not e.is_dummy() and not e.dead: e.take(1e12, 0, Vector3.ZERO, 1)
		await wait(0.3); var left := Enemies.I.units.filter(func(e): return not e.is_dummy()).size(); check("%s: %d pieces left" % [r, left], (left > 20) if r == "split" else left < 24)
		for i in 2:
			for e in Enemies.I.units.duplicate(): if not e.is_dummy() and not e.dead: e.take(1e12, 0, Vector3.ZERO, 1)
		check("%s: and pieces do not split again" % r, Enemies.I.units.filter(func(e): return not e.is_dummy()).size() < 8); Enemies.I.clear()
	for f in [85, 1500, 70000, 900000000]:
		Floors.put([f, ["joint"], "core"]); Game.recompute(); var a := Geo.arena("hoa"); go(a.p.x, a.p.y + 20.0, 1.0); await wait(0.2); var b: Boss = Enemies.I.spawn("boss:hoa", Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y), 1.0); await wait(3.5)
		print("  wave %d: %s, %s HP, damage x%s, monsters %s HP" % [f, b.title(), Kit.num(b.maxhp), Kit.num(b.dm), Kit.num(30.0 * Enemy.ramp(Enemies.I.level_at(P.global_position)))]); check("wave %d: a partner, and numbers that mean something" % f, b.mate != "" and is_finite(b.maxhp) and b.maxhp > 1e5 and b.hpf == 1.0)
		Floors.sealing = false      # what opens them is up to the scene "seals"
		b.take(b.maxhp * 0.6, 0, Vector3.ZERO, 1); await wait(3.0); check("wave %d: second phase" % f, is_instance_valid(b) and b.phase == 2 and absf(b.hp / b.maxhp - b.bars()[1]) < 0.01); await snap(); await _see_off(); await wait(0.3); check("wave %d: it falls" % f, Game.boss == null); Floors.sealing = true; Enemies.I.clear(); Game.owed = 0

func s_victory() -> void:
	## Every other boss down, then the finale: gate opens, perk and victory screens both appear.
	World.I.tod = 0.85; go(Geo.CITY.x, Geo.CITY.y - 10, 1.0); P.god = true; var id := -1
	for n in Game.poi.nodes: if Game.poi.nodes[n].d.get("boss", "") == "algorithm": id = n
	Game.bosses_down = {}; for q in Geo.ARENAS: if not q.boss in ["hermit", "algorithm"]: Game.bosses_down[q.boss] = true
	P.global_position = Game.poi.nodes[id].d.p + Vector3(0, 0.5, 3); await wait(0.3); Game.poi.use(); await wait(0.3); check("finale locked with one to go", Game.boss == null)
	Game.bosses_down["hermit"] = true; await wait(0.2); Game.poi.use(); await wait(0.5); check("finale opens when all others are down", Game.boss != null)
	P.bot = {"x": 1}; go(Geo.CITY.x, Geo.CITY.y, 1.0); await fight(6.0, [5.0], false); await _see_off(); await wait(4.2); check("the perk waits, nothing opens by itself", Game.owed == 1 and not Game.ui.over.visible); Game.ui.unfold(); await wait(0.6); check("perk screen", Game.ui.over.visible); check("solo world pauses in menus", get_tree().paused); await snap()
	Game.add_perk("vamp"); Game.ui._done(); await wait(4.0); check("victory screen", Game.won and Game.ui.over.visible); await snap(); Game.ui._done(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await wait(0.3); check("world resumes", not get_tree().paused)

func s_weather() -> void:
	## Every kind of weather where it belongs, once.
	Enemies.I.paused = true; P.god = true; var spots := {"rainbow": [0, 330], "spores": [-300, 300], "blizzard": [330, -760], "devils": [-560, -30], "acid": [-130, -560], "happy": [90, 760], "clock": [425, 330], "blood": [-740, 400], "float": [-560, -640], "ash": [360, -330], "packet": [800, 0]}
	for k in Weather.K:
		var at: Array = spots.get(k, [0, 330]); World.I.tod = 0.4; go(at[0], at[1]); Weather.I.set_all(k); P.yaw = 0.4 if k != "blood" else 0.5; P.pitch = 0.05; if k == "rainbow": P.yaw = 1.7; P.pitch = 0.25
		if k in ["storm", "ash", "spores", "devils"]: for i in 3: Weather.I._aim(Weather.K[k].ev[0], P)
		var low := 999.0; for i in 45: await wait(0.1); low = minf(low, Engine.get_frames_per_second())
		print("%s: at least %d fps" % [k, low]); await snap()

func _took(dmg: float, el: int) -> float:
	P.god = false; P.hp = P.max_hp; P.iframe = 0.0; P.grace = 0.0; P.shaken = 0.0; P.hurt_t = 0.0; P.hurt(dmg, el, Vector3.ZERO, null); P.god = true; P.burn = 0.0; P.tox = 0.0; return P.max_hp - P.hp

func _wx(k: String) -> void: Weather.I.set_all(k); await wait(0.15)

func s_wxrules() -> void:
	## What each kind of weather promises, and the perks against it.
	Enemies.I.paused = true; P.god = true; Game.perks = []; go(0, 330); await wait(0.5); var W := Weather.I
	for k in Weather.K: check("%s has an icon and words" % k, Icons.ART.has("w_" + k) and Weather.K[k].d != "")
	for b in 11: check("%s: its own weather, and clear skies" % Geo.BIOME_NAME[b], Weather.odds(b).has(Weather.OWN[b]) and Weather.odds(b).has("clear"))
	await _wx("clear"); check("clear: shock does 20", is_equal_approx(_took(20.0, 4), 20.0))
	await _wx("storm"); check("storm: the same shock does 30", is_equal_approx(_took(20.0, 4), 30.0)); check("storm: plain damage is the same", is_equal_approx(_took(20.0, 0), 20.0))
	var e := Enemies.I.spawn("dummy", P.global_position + Vector3(0, 0, -8), 0.0, -1, [""]); await wait(0.6); check("monsters are soaked", e.st & Mods.WET != 0 and P.wet_t > 0.0)
	Game.perks = ["soles"]; Game.touch(); Game.powers[0].mana = 0.0; check("Rubber Soles: no damage, mana back", _took(20.0, 4) == 0.0 and Game.powers[0].mana > 10.0); Game.perks = []; Game.touch()
	W._on_event(0, ["bolt", P.global_position, 0, 0.0]); P.god = false; P.hp = P.max_hp; await wait(1.4); check("lightning hurts (%d HP left)" % P.hp, P.hp < P.max_hp - 15.0); P.god = true
	Game.perks = ["umbrella"]; Game.touch(); W._on_event(0, ["bolt", P.global_position, 0, 0.0]); P.god = false; P.hp = P.max_hp; await wait(1.4); check("Umbrella: it bounces off", P.hp >= P.max_hp - 0.5); P.god = true
	Game.perks = ["rod"]; Game.touch(); var th := Enemies.I.spawn("thug", P.global_position + Vector3(6, 0, -6), 0.0); W._aim("bolt", P); check("Lightning Rod: it goes for the monster", W.falling[-1].by == P.pid and W.falling[-1].pos.distance_to(th.global_position) < 6.0 or W.falling[-1].pos.distance_to(e.global_position) < 6.0); await wait(1.4); Game.perks = []; Game.touch()
	await _wx("acid"); check("acid: 20 becomes 26", is_equal_approx(_took(20.0, 0), 26.0)); Game.perks = ["shots"]; Game.touch(); P.hp = 50.0; P.god = false; P.iframe = 0.0; P.shaken = 0.0; P.hurt(20.0, 8, Vector3.ZERO, null); P.god = true; check("Allergy Shots: poison heals", P.hp > 55.0); Game.perks = []; Game.touch()
	await _wx("heat"); check("heat: fire does 40% more", is_equal_approx(_took(20.0, 1), 28.0)); Game.perks = ["spf"]; Game.touch(); check("SPF 5000: none", _took(20.0, 1) == 0.0); Game.perks = ["chaser"]; Game.touch(); check("Storm Chaser: +25%", is_equal_approx(Game.dmg_mult(), 1.25)); await _wx("clear"); check("Storm Chaser rests in the sun", is_equal_approx(Game.dmg_mult(), 1.0)); Game.perks = []; Game.touch()
	var tops := []
	for k in ["clear", "float"]:
		await _wx(k); await wait(0.6); var y := P.global_position.y; var most := 0.0; P.jbuf = 0.14
		for i in 25: await wait(0.05); most = maxf(most, P.global_position.y - y)
		tops.append(most); await wait(1.6)
	check("Letting Go: jump %.1f m, usually %.1f" % [tops[1], tops[0]], tops[1] > tops[0] * 1.8)
	await _wx("gale"); W.ang.fill(0.0); await wait(0.3); var x := P.global_position.x; P.jbuf = 0.14; await wait(0.9); check("gale: a jump drifts %.1f m" % (P.global_position.x - x), P.global_position.x - x > 1.0)
	equip(0, ["spark"], {"spread": 0.0}); Combat.I.projs.clear(); P.send([2, [{}, [[Mods.get_mod("spark").i, 0, 0.0, null]], []], P.center() + Vector3.UP * 4.0, Vector3(0, 0, -1), 5, 1.0, 1.0, 1.0, 0.0, 0.0], {}); await wait(0.5); check("gale: shots drift", Combat.I.projs.is_empty() or Combat.I.projs[0].vel.x > 3.0)
	await _wx("packet"); Combat.I.projs.clear(); var n := 0; for i in 200: Combat.I.projs.clear(); Combat.I.cast(Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, i, 1.0, 1.0, 1.0, 0.0, 0.0], false, P), [{}, [[Mods.get_mod("spark").i, 0, 0.0, null]], []], P.center(), Vector3.UP); n += 1 if Combat.I.projs.size() == 1 else (100 if Combat.I.projs.size() == 2 else 10000)
	check("packet loss: %d lost, %d doubled of 200" % [n / 10000, n % 10000 / 100], n / 10000 > 20 and n % 10000 / 100 > 35)
	await _wx("blizzard"); P.god = false; P.hp = P.max_hp; P.cold = 0.0; await wait(4.4); check("blizzard: standing still freezes (chill %.2f, %d HP)" % [P.chill, P.hp], P.chill > 0.7 and P.hp < P.max_hp); Combat.I.add_zone("fire", P.global_position + Vector3(5, 0, 0), 2.0, 6.0, 0.0); await wait(3.4); check("a fire warms you up (cold %.1f)" % P.cold, P.cold < 1.0); P.god = true
	await _wx("blood"); P.hp = 50.0; Game.on_hit(false, 100.0); check("blood moon: dealing damage heals", P.hp >= 53.9); th = Enemies.I.spawn("thug", P.global_position + Vector3(9, 0, 0), 0.0); th.hp = 5.0; P.god = false; P.iframe = 0.0; P.shaken = 0.0; P.hurt(10.0, 0, Vector3.ZERO, th); P.god = true; check("blood moon: so does being a monster", th.hp > 10.0)
	await _wx("acid"); Game.perks = ["umbrella"]; Game.touch(); check("an umbrella keeps acid off", is_equal_approx(_took(20.0, 0), 20.0)); Game.perks = []; Game.touch()
	await _wx("blood"); var gone := Enemy.new(); gone.free(); P.god = false; P.hp = 5.0; P.iframe = 0.0; P.shaken = 0.0; P.hurt(50.0, 0, Vector3.ZERO, gone); check("a dead monster's last shot still counts", P.down); P._get_up(1.0); P.god = true
	Game._on_build(77, [3000000000, 5]); Game._on_build(77, [[], [], 1 << 62]); Game._on_build(77, [[["spark", 5, "nope"]], ["rod", 7, "nope"], [{"pot": {}}, 9]]); check("nonsense from strangers is dropped", Game.peer_builds[77] == [["spark"]] and Game.peer_perks[77] == ["rod"] and Game.peer_powers[77] == []); Game.peer_builds.erase(77); Game.peer_perks.erase(77); Game.peer_powers.erase(77)
	await _wx("devils"); P.velocity = Vector3.ZERO; W._on_event(0, ["devil", P.global_position - Vector3(5, 0, 4), 0, 0.0]); var hi := P.global_position.y; var top := hi; for i in 40: await wait(0.06); top = maxf(top, P.global_position.y)
	check("whirlwind: up %.1f m" % (top - hi), top - hi > 6.0)
	W.apply(W.sync().duplicate(true)); check("the host repeating itself is no news", W.at_biome >= 0); W.apply([W.kind.map(func(_k): return "fog"), W.next, W.left, W.ang]); check("a change that got lost is", W.at_biome < 0 and W.kind[0] == "fog")
	await _wx("clear"); W.at_biome = 0; Net.to_host("wxask", [0, "storm"]); check("Rain Dance brings a storm", W.kind[0] == "storm" and W.left[0] <= 45.0)
	W.left[0] = 10.0; Net.to_host("wxask", [0, "storm"]); check("and again makes it stay", W.kind[0] == "storm" and W.left[0] > 44.0)
	for b in 11: W.left[b] = 0.0
	await wait(0.1); check("it moves on by itself", W.kind[0] != "storm" and W.left[0] > 60.0)

func _mob(o: Vector3, hp := 1e5) -> Enemy:      # a monster that stands still where you put it, seen from the player
	var e: Enemy = Enemies.I.spawn("thug", P.global_position + Basis(Vector3.UP, P.yaw) * o, 0.0); e.maxhp = hp; e.hp = hp; e.set_meta("home", e.global_position); pinned.append(e); return e
var pinned := []
func _pin() -> void:
	for e in pinned: if is_instance_valid(e) and not e.dead: e.global_position = e.get_meta("home"); e.vel = Vector3.ZERO
func _hold(sec: float) -> void:
	while sec > 0.0: _pin(); await get_tree().physics_frame; sec -= 1.0 / 60.0
func _swing(slots: Array, sec := 0.35) -> void:      # one cast, straight ahead
	equip(0, slots); await _hold(0.05); P._fire(0, Game.powers[0], 0); await _hold(sec)
func _lost(e: Enemy) -> int: var n := roundi(e.maxhp - e.hp); e.hp = e.maxhp; e.hpf = 1.0; e.st = 0; return n

func s_blows() -> void:
	## What it takes to stand next to a monster, and what it feels like: a swing leaves your feet where they are, breaks off what they do, and for a moment you take less.
	Weather.I.set_all("clear"); Enemies.I.paused = true; P.god = true; Game.perks = []; Game.touch(); go(60, 330); P.yaw = 0.0; P.pitch = 0.0; await wait(0.5); Enemies.I.clear()
	for w in ["jab", "bat", "pan", "chair", "opener", "axe", "longarm", "bite", "shake40", "once"]:
		var r: float = Mods.get_mod(w).reach; var moved := 0.0; var hurt := []; var near := minf(r - 0.6, 8.0)      # there is a hump in the ground 10 m ahead
		for far in [near, r + 2.4]:
			go(60, 330); await wait(0.15); var e := _mob(Vector3(0, 0, -far)); await wait(0.1); var at := P.global_position; await _swing([w], 0.6); moved = maxf(moved, at.distance_to(P.global_position)); hurt.append(e.hp < e.maxhp); Enemies.I.clear()
		check("%s: hits at %.1f m, not at %.1f m, and you stay where you are (%.2f m)" % [w, near, r + 2.4, moved], hurt == [true, false] and moved < 0.4)
	for w in ["", "shake40"]:
		go(60, 330); await wait(0.15); var e := _mob(Vector3(0, 0, -3)); await wait(0.1); equip(0, [w] if w != "" else []); var at := P.global_position; if w != "": P._fire(0, Game.powers[0], 0)
		P.bot = {KEY_S: true}; await _hold(0.5); P.bot = {"x": false}; var way := at.distance_to(P.global_position); check("you can walk away%s (%.1f m in half a second)" % [" while you shake hands" if w != "" else "", way], way > 2.0 and (w == "" or e.hp < e.maxhp)); await wait(0.6); Enemies.I.clear()
	var a: Enemy
	# what they were about to do
	Enemies.I.clear(); go(60, 330); await wait(0.15); a = _mob(Vector3(0, 0, -3)); await wait(0.1); a.wind = 0.6; a.winding = true; await _swing(["bat"], 0.2); check("a hit breaks off what it was about to do", not a.winding and a.stun > 0.0)
	Enemies.I.clear(); a = Enemies.I.spawn("thug", P.global_position + Vector3(0, 0, -3), 0.0, 1); a.maxhp = 1e5; a.hp = 1e5; a.stagger(); a.stun = 0.0; a.stagger(); check("an elite only once in a while", a.stun == 0.0)
	Enemies.I.clear(); a = _mob(Vector3(0, 0, -3)); await wait(0.1); P.brace_t = 0.0; var plain := _took(20.0, 0); await _swing(["bat"], 0.1); var braced := _took(20.0, 0); await wait(0.8); check("for a moment after a hit you take less: %.0f, then %.0f, then %.0f" % [plain, braced, _took(20.0, 0)], is_equal_approx(braced, plain * 0.7) and is_equal_approx(_took(20.0, 0), plain))
	# what you see of it
	Enemies.I.clear(); go(60, 330); await wait(0.15); a = _mob(Vector3(0, 0, -3)); await wait(0.1); equip(0, ["bat"]); P._fire(0, Game.powers[0], 0); var held := 0.0; var leant := false; var jarred := 0.0
	for i in 30: await get_tree().process_frame; held = maxf(held, a.held); leant = leant or a.bent; jarred = maxf(jarred, P.jar.length())
	check("it stands still for %d ms, bends back, and the camera feels it (%.3f)" % [held * 1000, jarred], held > 0.02 and held < 0.1 and leant and jarred > 0.005); await wait(1.0); check("and all of it goes back to where it was", not a.bent and a.rig.scale.is_equal_approx(a.size0) and P.jar.length() < 0.001)
	Enemies.I.clear(); await wait(0.1); var aim := (P.aim_point() - P.center()).normalized(); var cam := P.cam.global_basis.z; P.jar = Vector3(0.12, 0.1, 0.0); await get_tree().process_frame; await get_tree().process_frame
	check("the camera is knocked (%.2f), the aim is not (%.3f)" % [cam.angle_to(P.cam.global_basis.z), aim.angle_to((P.aim_point() - P.center()).normalized())], cam.angle_to(P.cam.global_basis.z) > 0.03 and aim.angle_to((P.aim_point() - P.center()).normalized()) < 0.01); await wait(0.6)
	# whoever falls
	Enemies.I.clear(); var marks_ := [0, 0]; var tell := func(big: bool): marks_[int(big)] += 1
	Game.killmark.connect(tell); a = _mob(Vector3(0, 0, -3), 5.0); await wait(0.1); equip(0, ["bat"]); P._fire(0, Game.powers[0], 0); await wait(0.12); check("the body flies", Feel.I.bodies.size() == 1); await snap(); await wait(1.2); check("and is gone again", Feel.I.bodies.is_empty() and Feel.I.get_child_count() == 0); check("a red cross tells you (%s)" % [marks_], marks_ == [1, 0]); Game.killmark.disconnect(tell)
	for i in 40: var o := _mob(Vector3(cos(i * 0.4), 0, sin(i * 0.4)) * 3.0, 5.0); Enemies.I.kill(o, P.pid)
	check("a heap of them does not become a heap of bodies (%d)" % Feel.I.bodies.size(), Feel.I.bodies.size() <= Feel.BODIES); await wait(1.2)
	Feel.slow(60, 90, 0.05); check("time all but stops", Engine.time_scale < 0.1); var ms := Time.get_ticks_msec(); while Engine.time_scale < 1.0 and Time.get_ticks_msec() - ms < 2000: await get_tree().process_frame
	check("and is back after %d ms" % (Time.get_ticks_msec() - ms), Engine.time_scale == 1.0 and Time.get_ticks_msec() - ms < 400)
	Engine.time_scale = 0.5; Feel.slow(60, 90, 0.05); check("but not when somebody else has set the clock", Engine.time_scale == 0.5); Engine.time_scale = 1.0; pinned.clear(); Enemies.I.clear()

func s_blades() -> void:
	## Local hand attacks only. Compare on a real enemy with no random crits.
	Weather.I.set_all("clear"); Enemies.I.paused = true; P.god = true; Game.perks = []; Game.touch()
	go(60, 330); P.yaw = 0.0; P.pitch = 0.0; await wait(0.6)
	var a := _mob(Vector3(0, 0, -3)); await _hold(0.15)
	var odds := {}
	for id in ["bat", "divineblade", "pulse", "chair", "shake40", "boom"]:
		var mod := Mods.get_mod(id); odds[id] = mod.cr; mod.cr = 0.0
	await _swing(["bat"]); var base := _lost(a)
	P.hp = P.max_hp - 40.0; var hp := P.hp
	var combo := []
	for i in 3:
		await _swing(["strike3", "critsip", "bat"]); combo.append(_lost(a))
	check("3 swings %s, %.2f HP restored" % [combo, P.hp - hp], combo == [base, base, 2 * base] and absf(P.hp - hp - base * 0.06) < 0.04)
	await _swing(["strike3", "chair"], 0.85); _lost(a)
	await _swing(["strike3", "shake40"], 1.25); _lost(a)
	check("multi-hit weapons count once each", P.blade.count == 2)
	a.set_meta("home", P.global_position + Vector3.BACK * 9.0); await _swing(["strike3", "bat"])
	a.set_meta("home", P.global_position + Vector3.FORWARD * 3.0); await _swing(["strike3", "bat"])
	check("a miss breaks the streak", _lost(a) == base and P.blade.count == 1)
	var moments := []
	var hit := func(_critical: bool): moments.append(Engine.get_physics_frames())
	Game.hitmark.connect(hit)
	await _swing(["shrine", "strike3", "bat"], 1.2); var cuts := _lost(a)
	Game.hitmark.disconnect(hit)
	check("10 separate impacts over the cycle (%d)" % moments.size(), moments.size() == 10 and moments[-1] > moments[0] + 4)
	check("ten cuts, %d vs %d, one count" % [cuts, base], absi(cuts - base) <= 1 and P.blade.count == 2 and P.blade.pending.is_empty())
	hp = P.hp
	equip(1, ["sure", "pulse"]); P._fire(1, Game.powers[1], 0); await _hold(0.5); var bullet := _lost(a)
	equip(1, ["critsip", "strike3", "shrine", "sure", "pulse"]); P._fire(1, Game.powers[1], 0); await _hold(0.5)
	var other := _lost(a)
	check("other hand bullet %d vs %d, no heal or streak" % [other, bullet], other == bullet and bullet > 0 and absf(P.hp - hp) < 0.01 and P.blade.count == 2)
	await _swing(["critsip", "strike3", "shrine", "bat"], 1.2)
	check("third rapid swing crits, heals 3% in total", absi(_lost(a) - 2 * base) <= 1 and absf(P.hp - hp - base * 0.06) < 0.04)
	await _swing(["sidekick", "bat"], 0.4); var shadow := _lost(a)
	check("one delayed 35%% swing (%d)" % shadow, absi(shadow - roundi(base * 1.35)) <= 1)
	await _hold(1.7); await _swing(["annual", "bat"]); var first := _lost(a); await _swing(["annual", "bat"])
	check("one year-end bonus (%d)" % first, absi(first - roundi(base * 2.6)) <= 1 and _lost(a) == base)
	await _swing(["decline", "reclaim", "bat"], 0.05); _lost(a)
	P.brace_t = 0.0; P.iframe = 0.0; P.god = false; hp = P.hp; P.hurt(20, 0, Vector3.BACK, a); P.god = true
	check("guarded loss %.2f, gray %.2f" % [hp - P.hp, P.blade.gray], absf(hp - P.hp - 9.0) < 0.1 and absf(P.blade.gray - 3.15) < 0.1)
	hp = P.hp; await _swing(["reclaim", "bat"])
	check("counterattack and reclaim", _lost(a) == roundi(base * 1.5) and absf(P.hp - hp - minf(3.15, 0.025 * P.max_hp)) < 0.1)
	# Shoot through a trigger: even a guaranteed critical hand weapon is a proxy.
	P.hp = P.max_hp - 40.0; hp = P.hp
	await _swing(["spark_t", "strike3", "critsip", "sure", "shrine", "bat"], 0.6)
	check("a triggered bat is not a hand attack", _lost(a) >= base * 2 and absf(P.hp - hp) < 0.01 and P.blade.count == 0 and P.blade.pending.is_empty())
	await _swing(["sure", "x2", "bat", "pulse"], 1.0); var mixed := _lost(a)
	hp = P.hp
	await _swing(["critsip", "shrine", "sure", "x2", "bat", "pulse"], 1.0); var rapid := _lost(a)
	check("mixed cast %d vs %d, bat alone heals %.2f" % [mixed, rapid, P.hp - hp], mixed == rapid and mixed > 2 * base and absf(P.hp - hp - 0.06 * base) < 0.04)
	await _swing(["add_t", "bat", "boom"], 1.0); var loaded := _lost(a)
	await _swing(["shrine", "add_t", "bat", "boom"], 1.0); var payload := _lost(a)
	check("payload fires once (%d vs %d)" % [loaded, payload], absf(loaded - payload) <= 1 and loaded > base)
	await _swing(["magnet", "bat"], 0.1)
	check("magnet pulls once", a.blade_pull_at > Fx.I.now and _lost(a) >= base + 6)
	var b := _mob(Vector3(0, 0, -9)); var side := _mob(Vector3(3.2, 0, 0.6))
	await _swing(["divineblade"]); var line := [_lost(a), _lost(b), _lost(side)]
	check("blade pierces only the line %s" % [line], line == [96, 96, 0])
	check("80 m reach", Melee.pierced(a, a.center() + Vector3.BACK * 79.9, Vector3.FORWARD, 80.0, 1.0) and not Melee.pierced(a, a.center() + Vector3.BACK * 82.0, Vector3.FORWARD, 80.0, 1.0))
	var wall := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(8, 5, 0.25); shape.shape = box; wall.add_child(shape); add_child(wall)
	wall.global_position = P.center() + Vector3.FORWARD * 5.0
	await _swing(["divineblade"]); var blocked := [_lost(a), _lost(b)]
	check("cover stops the blade %s" % [blocked], blocked == [96, 0])
	wall.queue_free(); await _hold(0.1)
	equip(0, ["near", "divineblade"]); var spear: Power = Game.powers[0]
	var far := spear.distant_damage()
	check("near and distant forecasts", far > 0 and absf(spear.sustained().dmg / far - 1.7) < 0.01)
	await _swing(["near", "divineblade"]); var ranged := [_lost(a), _lost(b)]
	check("no distant point-blank bonus %s" % [ranged], ranged == [163, 96])
	await _swing(["broomswing", "bat"]); var edge := _lost(side)
	check("sweep rim %d, centre full" % edge, edge == roundi(0.6 * base) and _lost(a) == base)
	await _swing(["cosign", "bat"]); _lost(a); equip(1, ["bat"]); P._fire(1, Game.powers[1], 0); await _hold(0.3)
	var stamped := _lost(a); check("other hand tears mark %d" % stamped, stamped == roundi(1.4 * base))
	a.set_meta("home", P.global_position + Vector3.LEFT * 10.0); await _hold(0.15)
	var start := P.global_position; equip(0, ["roundtrip", "bat"]); P.blade.pressed[0] = true; P._fire(0, Game.powers[0], 0)
	await _hold(0.12); var travel := P.global_position.distance_to(start)
	var back := P.blade.back(P, 0); await _hold(0.12)
	check("round trip %.2f m and back" % travel, travel > 5.0 and back and P.global_position.distance_to(start) < 0.3 and _lost(b) >= base)
	b.set_meta("home", start + Vector3.FORWARD * 7.5)
	side.set_meta("home", start + Vector3.RIGHT * 14.0)
	await _hold(0.95)
	equip(0, ["fast", "bat"]); P.bot = {KEY_W: true}; P._fire(0, Game.powers[0], 0); P.bot = {"x": 1}
	var step := P.global_position.distance_to(start); await _hold(0.15)
	check("walking forward steps %.2f m into range" % step, step > 1.8 and step < 3.1 and _lost(b) >= base)
	go(60, 330); await _hold(0.5); var home := P.global_position
	await _swing(["shrine", "t_oil", "lunge"], 1.15)
	var oil := Combat.I.zones.filter(func(z): return z.kind == "oil").size()
	check("one lunge %.1f m, %d trail patches" % [P.global_position.distance_to(home), oil], oil == 3 and P.global_position.distance_to(home) < 12.0 and P.global_position.distance_to(home) > 6.0)
	check("no melee upgrades on bullets or flying blades", Mods.HAND_MODS.all(func(k): return not Mods.can_merge("pulse", k) and not Mods.can_merge("slash", k) and not Mods.can_merge("saw0", k)))
	for id in odds: Mods.get_mod(id).cr = odds[id]
	pinned.clear(); Enemies.I.clear()

func s_melee() -> void:
	## What every melee module promises.
	Weather.I.set_all("clear"); Enemies.I.paused = true; P.god = true; Game.perks = []; Game.touch(); go(60, 330); P.yaw = 0.0; P.pitch = 0.0; await wait(0.6)
	var a := _mob(Vector3(0, 0, -3)); var b := _mob(Vector3(-2.4, 0, -2)); var c := _mob(Vector3(0, 0, 3)); var far := _mob(Vector3(0, 0, -6.2)); await wait(0.3)
	var at := P.global_position; await _swing(["focus", "bat"]); var h := [_lost(a), _lost(b), _lost(c), _lost(far)]; check("Bat: front %d, side %d, behind %d, out of reach %d" % h, h[0] >= 28 and h[1] >= 28 and h[2] == 0 and h[3] == 0); check("no recoil", P.global_position.distance_to(at) < 0.3)
	far.set_meta("home", far.get_meta("home") + Vector3(0, 0, 0.9)); await _swing(["reach", "bat"]); check("Selfie Stick reaches the far one", _lost(far) >= 28); _lost(a); _lost(b)
	await _swing(["follow", "bat"], 0.6); h = [_lost(a), _lost(far)]; check("Follow-Through: %d near, %d beyond" % h, h[0] >= 28 and h[1] >= 14); _lost(b)
	await _swing(["chair"], 0.9); h = [_lost(a), _lost(b), _lost(c)]; check("Chair: all round, four times (%d %d %d)" % h, h.min() >= 13 * 4)
	await _swing(["opener"]); var crit := a.maxhp - a.hp; a.hpf = 0.5; a.hp = a.maxhp; await _swing(["opener"]); check("Letter Opener: %d at full health" % crit, crit >= 115)
	h = [999, 999]; for k in 6: a.open_until = a.open_until if k < 3 else 0.0; _lost(a); await _swing(["bat"], 0.25); h[k / 3] = mini(h[k / 3], _lost(a))      # the least of three each, as any of them can be a lucky one
	check("  and an opening for the rest: %d, %d without" % h, absf(h[0] / float(h[1]) - 1.4) < 0.06); _lost(b)
	_lost(a); _lost(b); await _swing(["near", "bat"]); check("In Your Face: %d" % (a.maxhp - a.hp), a.maxhp - a.hp >= 47); _lost(a); _lost(b)
	await _swing(["p_melee", "bat"]); check("Gym Membership: %d" % (a.maxhp - a.hp), a.maxhp - a.hp >= 37); _lost(a); _lost(b)
	P.stamps = 0; P.stamp_t = 0.0; for i in 6: await _swing(["punch", "bat"], 0.1)
	check("Punch Card: %d stamps" % P.stamps, P.stamps == 10); _lost(a); _lost(b); await _swing(["punch", "bat"]); check("  and %d damage" % (a.maxhp - a.hp), a.maxhp - a.hp >= 50); _lost(a); _lost(b)
	equip(0, ["grease", "bat"], {"regen": 0}); await wait(0.05); Game.powers[0].mana = 50.0; P._fire(0, Game.powers[0], 0); await _hold(0.1); check("Elbow Grease: 50 - 5 + 8 = %d" % Game.powers[0].mana, absf(Game.powers[0].mana - 53.0) < 0.6)
	await _swing(["p_guard", "bat"], 0.1); P.brace_t = 0.0; check("Mouthguard: 20 becomes %d" % _took(20.0, 0), is_equal_approx(_took(20.0, 0), 14.0)); P.guard_t = 0.0; _lost(a); _lost(b)
	await _swing(["add_t", "bat", "boom"], 0.4); check("a trigger goes off at everybody it hits (%d, %d)" % [a.maxhp - a.hp, b.maxhp - b.hp], a.maxhp - a.hp >= 120 and b.maxhp - b.hp >= 80); _lost(a); _lost(b); _lost(c); _lost(far)
	go(60, 330); await _hold(0.4); await _swing(["spark_t", "bat"], 0.5); check("a bolt can swing a bat where it lands (%d)" % (a.maxhp - a.hp), a.maxhp - a.hp >= 38); for e in [a, b, c, far]: _lost(e)
	h = [999]; for i in 4: await _swing(["axe"]); h[0] = mini(h[0], _lost(a)); a.burn = 0.0      # the least of four, since a lucky one crits as well
	a.burn = 5.0; await _swing(["axe"]); check("Axe: %d, burning %d" % [h[0], a.maxhp - a.hp], h[0] >= 72 and a.maxhp - a.hp >= h[0] * 1.5)
	Enemies.I.clear(); await wait(0.1); _mob(Vector3(0, 0, -30)); enemy_shot(P.center() + Vector3(0, 0.2, -9), P.center()); await wait(0.12); var n := 0
	for i in 30:
		if Combat.I.projs.any(func(p): return p.c.team == 1 and p.pos.distance_to(P.center()) < 4.0): equip(0, ["pan"]); P._fire(0, Game.powers[0], 0); break
		await wait(0.02)
	await wait(0.05); n = Combat.I.projs.filter(func(p): return p.c.team == 0 and p.d.kind != "swing" and p.vel.z < 0.0).size(); check("Frying Pan sends it back", n >= 1); Combat.I.projs.clear()
	a = _mob(Vector3(0, 0, -5)); b = _mob(Vector3(0.6, 0, -8)); at = P.global_position; await _swing(["lunge"], 0.5); h = [_lost(a), _lost(b)]; check("Closing Argument: %.1f m, %d and %d on the way" % [P.global_position.distance_to(at), h[0], h[1]], P.global_position.distance_to(at) > 7.0 and h.min() >= 46)
	# two blows are compared, so neither may be a lucky one
	Enemies.I.clear(); go(60, 330); P.yaw = 0.0; await wait(0.4); a = _mob(Vector3(0, 0, -3)); var hm := Mods.get_mod("hammer"); var cr: float = hm.cr; hm.cr = 0.0; await _swing(["hammer"], 0.5); var low := _lost(a); go(60, 330, 22.0); await wait(0.05); equip(0, ["hammer"]); P._fire(0, Game.powers[0], 0); var t := 0.0
	while not P.is_on_floor() and t < 3.0: await wait(0.02); t += 0.02
	await wait(0.2); hm.cr = cr; var high := _lost(a); check("Sledgehammer: %d standing, %d from 20 m up, down in %.2f s" % [low, high, t], low >= 40 and high > low * 2.0 and t < 0.9)
	Enemies.I.clear(); go(60, 330); P.yaw = 0.0; await wait(0.3); a = _mob(Vector3(0, 0, -3)); var q := Puppet.new(); q.pid = 99; q.pname = "Mango"; add_child(q); q.global_position = P.global_position + Vector3(1.0, 0, 0); q.tp = q.global_position; q.visible = true; Game.puppets[99] = q
	for w in Mods.order: if Melee.swings(Mods.get_mod(w)): q._cast([0, [{"fl": Mods.F_GUST | Mods.F_PUNCH, "reach": 0.5}, [[Mods.get_mod(w).i, 0, 0.0, null]], []], q.center(), Vector3(0, 0, -1), 7, 1.0, 1.0, 1.0, 0.0, 0.0]); await _hold(0.15)
	await _hold(0.8); check("a friend's swings show here, and only they deal the damage (%d)" % (a.maxhp - a.hp), a.hp == a.maxhp and q.rig.tool.size() == 1 and not Combat.I.projs.any(func(p): return Melee.swings(p.d))); await snap()
	var hd: Hud = Game.ui.hud; check("a friend's name floats over their head (%s)" % hd.whereabouts(q), hd.tagged() == [q] or not q.got); q.got = true; check("  once they have said where they are", hd.tagged() == [q])
	for r in [1, 2, 3]: q.global_position = Realms.entry(r); check("  not while they are in %s, the list says so" % Geo.BIOME_NAME[Geo.REALMS[r].b], hd.tagged().is_empty() and hd.whereabouts(q) == Loc.t(Geo.BIOME_NAME[Geo.REALMS[r].b]))
	var me := P.global_position; P.global_position = q.global_position + Vector3(4, 0, 0); check("  in the same hidden place it is there again", hd.tagged() == [q] and hd.whereabouts(q) == "4 m"); q.global_position = me; check("  and from in there, friends outside have none", hd.tagged().is_empty()); P.global_position = me
	check("the edge of the map is only at the edge of the map", hd.edge(Vector3(1195, 0, 0)) == 1.0 and [me, Geo.REALMS[3].gate, Vector3(0, 0, 900), Vector3(Geo.REALMS[3].c.x, 0, Geo.REALMS[3].c.y)].all(func(v): return hd.edge(v) == 0.0) and [1, 2, 3].all(func(r): return hd.edge(Realms.entry(r)) == 0.0 and hd.edge(World.I.stand(Geo.hidden(r))) == 0.0))
	Game.puppets.erase(99); q.queue_free()
	Enemies.I.clear(); _mob(Vector3(0, 0, -2.5)); await _hold(0.1); P.god = false; P.hp = P.max_hp; P.iframe = 0.0; Combat.I.cast(Combat.I.hostile_ctx(Enemies.I.units[0], 1.0), [{}, [[Mods.get_mod("bat").i, 0, 0.0, null]], []], Enemies.I.units[0].center(), Vector3(0, 0, 1)); await _hold(0.1); check("a monster could swing one too (%d HP left)" % P.hp, P.hp < P.max_hp - 20.0); P.god = true; P.hp = P.max_hp
	Enemies.I.clear(); var crowd := []; for i in 14: crowd.append(_mob(Vector3(cos(i * 0.45) * 2.6, 0, sin(i * 0.45) * 2.6)))
	var t0 := Time.get_ticks_usec(); await _swing(["overflow", "split", "chain", "x4", "chair", "bat", "axe", "lunge"], 0.8); check("a crowd and Stack Overflow stay in hand (%d fps, %d shots)" % [Engine.get_frames_per_second(), Combat.I.projs.size()], Combat.I.projs.size() < 200); Enemies.I.clear()
	for w in ["spark", "slash", "saw0", "jab", "bat", "pan", "chair", "lunge", "opener", "hammer", "axe"]:      # damage per second on one target, starter potential
		go(60, 330); P.yaw = 0.0; await wait(0.1); a = _mob(Vector3(0, 0, -2.6), 1e6); equip(0, [w], {"mana": 110, "regen": 42, "cap": 5, "delay": 0.13, "rech": 0.32}); a.maxhp = 2e6; var d0 := a.hp; P.bot = {"fire0": true}
		for i in 40: await _hold(0.1); P.global_position = Vector3(60, P.global_position.y, 330) if w == "lunge" else P.global_position; a.hpf = 0.5
		P.bot = {"x": 1}; print("  %s: %d damage per second" % [w, (d0 - a.hp) / 4.0]); Enemies.I.clear()

func s_meleelook() -> void:
	## Every swing halfway through, from the front and from behind.
	Weather.I.set_all("clear"); Enemies.I.paused = true; P.god = true; go(60, 330); P.yaw = 0.4; P.pitch = -0.1; await wait(0.8); var a := _mob(Vector3(0.4, 0, -3.2)); _mob(Vector3(-2, 0, -2.4)); await wait(0.3)
	for w in ["jab", "bat", "pan", "chair", "opener", "axe", "lunge", "hammer", "longarm", "bite"]:
		go(60, 330); await _hold(0.25); equip(0, [w]); await _hold(0.05); P._fire(0, Game.powers[0], 0); await _hold(0.12 if w != "hammer" else 0.16); await snap()
	Game.ui.open_build(); await wait(0.4); Game.inv = {}; for m in ["jab", "bat", "pan", "chair", "opener", "axe", "lunge", "hammer", "near", "reach", "grease", "punch", "follow", "p_melee", "p_guard"]: Game.inv[m] = 1
	Game.changed.emit(); await wait(0.4); await snap(); var b: BuildUi = Game.ui.build
	for ar in b.areas: if ar.size() > 2 and str(ar[2]) == "punch": b.mouse = ar[0].get_center()
	b.still = 0.0; await wait(0.4); await snap()

func s_dance() -> void:
	## Rain Dance in the practice room, cast like a player would.
	var m := get_parent(); m.to_title(); await wait(0.3); Game.enter_practice(); m.start("practice", ""); await wait(0.6); Game.ui.close_all(); P = Game.player; P.bot = {"x": 1}; var W := Weather.I
	W.set_all("fog"); equip(0, ["dance"], {"mana": 500}); await wait(0.3); P.bot = {"fire0": true}; await wait(0.4); P.bot = {"x": 1}; check("it starts to storm", W.here == "storm" and W.left[0] > 40.0); await snap()
	var n := 0; var seen := 0
	for i in 100: await wait(0.1); n += int(W.falling.size() > seen); seen = W.falling.size()
	check("lightning falls, even here (%d in 10 s)" % n, n >= 2); await snap()
	W.left.fill(0.3); await wait(0.5); check("then the fog you chose is back, to stay", W.here == "fog" and W.left[0] > 1e5); await wait(0.5); await snap()

func _entry(n: String, host: String, pl: int, lock: bool, asc: int, down: int) -> Dictionary: return {"code": "T%03d" % (n.hash() % 1000), "name": n, "host": host, "players": pl, "max": 6, "locked": lock, "asc": asc, "bosses": Geo.ARENAS.slice(0, down).map(func(a): return a.boss), "v": Net.version()}

func s_lobby() -> void:
	## The three panels on the title, with a made-up list.
	var m := get_parent(); var u: Ui = m.ui; m.to_title(); await wait(0.6); var L := u.menu.lobby
	u.menu._side("new"); await wait(0.5); await snap(); L.level = 7; await wait(0.3); await snap()
	u.menu._side("host"); await wait(0.5); await snap(); L.closed = true; L.pass_in.text = "hunter2"; L.room_in.text = "Friday night"; L.level = 4; await wait(0.3); await snap()
	u.menu._side("join"); await wait(0.4); L.next = 1e9; L.state = "ok"; L.list = [_entry("Friday night run", "Biscuit", 3, false, 0, 2), _entry("no mercy", "Turnip", 6, false, 10, 7), _entry("Miso's room", "Miso", 1, true, 4, 0), _entry("beginners welcome", "Pixel", 2, false, 0, 1), _entry("Speedrun?", "Noodle", 4, true, 10, 10), _entry("weather watchers", "Yuzu", 5, false, 7, 5), _entry("late shift", "Mango", 1, false, 2, 3), _entry("one more boss", "Kai", 2, false, 5, 9)]
	await wait(0.4); await snap(); check("open rooms first, full ones last", not L.shown()[0].locked and L.shown()[-1].players == 6)
	L.want = 10; check("by level", L.shown().size() == 2); L.want = -1; L.open_only = true; check("without locked ones", L.shown().size() == 6); L.open_only = false; L.find_in.text = "MISO"; check("by name or host", L.shown().size() == 1); await wait(0.3); L.pick(L.shown()[0]); await wait(0.3); check("a locked one asks for its password", L.key_in.visible and not L.ask.is_empty()); await snap()
	L.find_in.text = ""; L.ask = {}; L.list = []; await wait(0.3); await snap()
	# a room server of your own
	var odd := {"192.168.1.20": "ws://192.168.1.20:8090/ws", " my.place:9000 ": "ws://my.place:9000/ws", "https://My.place": "wss://my.place/ws", "http://my.place/": "ws://my.place/ws", "wss://my.place/ws": "wss://my.place/ws", "https://my.place/pawa/?room=ABC#p=x": "wss://my.place/pawa/ws", "ws://127.0.0.1:81/ws": "ws://127.0.0.1:81/ws", "::1": "ws://[::1]:8090/ws", "[::1]:81": "ws://[::1]:81/ws", "pawa.dev": Net.ROOMS, "https://pawa.dev/": Net.ROOMS, "": "", " ": "", "https://": ""}; for q in odd: check("the server in '%s'" % q, Net.where(q) == odd[q])
	var told := Net.told; Net.told = ""; u.menu._side("settings"); u.menu.page = 0; await wait(0.4); check("the settings have a place for it", u.menu.serve_in.visible and Net.custom() == ""); await snap()
	u.menu.serve_in.text = "10.0.0.7"; u.menu.serve_in.text_changed.emit("10.0.0.7"); check("rooms and the Pawaboard come from there", Net.default_url() == "ws://10.0.0.7:8090/ws" and Lobby.address() == "http://10.0.0.7:8090/rooms" and L.list.is_empty()); await wait(0.3); await snap()
	Net.room = "ABC123"; u.copy_invite(); check("an invite is only the code", u.menu.status == Loc.f("Copied: {0}", ["ABC123"])); Net.room = ""; u.menu.status = ""
	Board.mine.due = [{"run": "a.1", "to": "https://rooms.pawa.dev/rooms"}, {"run": "b.1"}, {"run": "c.1", "to": Lobby.address()}]; var was := Board.I; var B := Board.new(); Board.loud = true; B.busy = {"c.1": true}; B.retry(); check("runs from another server wait until you are back there", B.busy.size() == 1 and Board.mine.due.size() == 3); Board.loud = false; Board.mine.due = []; B.free(); Board.I = was
	Net.told = Net.where("10.0.0.8:99"); await wait(0.3); check("the command line goes first", Net.default_url() == "ws://10.0.0.8:99/ws" and not u.menu.serve_in.visible); await snap()
	L.state = "none"; L.list = []; u.menu._side("join"); L.next = 1e9; await wait(0.4); await snap(); Net.told = told; Game.settings.server = ""; u.menu.serve_in.text = ""

func s_roomhost() -> void:
	## Pairs with s_roomjoin: a locked room at ascension 4, seen in the list, joined with its password.
	DirAccess.remove_absolute(code_file()); var m := get_parent(); var u: Ui = m.ui; var L := u.menu.lobby; u.menu.name_in.text = "Hosty"
	u.menu._side("host"); L.room_in.text = "Test room"; L.closed = true; L.pass_in.text = "pw 1"; L.level = 4; await wait(0.4)
	L._open_room(); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); check("ascension 4", Game.asc == 4 and Net.title == "Test room"); Weather.I.change(0, "clear", 500.0)
	Game.gold = 250; Game.stats.kills = 12; Game.stats.deaths = 1; Game.stats.dmg = 1234567.0; Game.grown.interest = 40; equip(0, ["home", "x2", "spark_t", "m_fire", "fire", "nail", "dmg", "interest", "pulse"]); Game.perks = ["umbrella", "static"]; Game.touch(); Game.bosses_down = {"hoa": true, "hermit": true}; Net.tell(Game.bosses_down.keys())
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0))
	await wait(2.5); check("the friend's level is the same", Game.peer_score.size() == 1); P.god = false; P.hp = P.max_hp; var hp := P.hp; await wait(4.0); check("a friend's shots do nothing to the host (%.0f HP left)" % P.hp, P.hp >= hp); P.god = true
	await _until(func(): return Game.puppets.is_empty(), 20.0)

func s_roomjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.4); var m := get_parent(); var u: Ui = m.ui; var L := u.menu.lobby; u.menu.name_in.text = "Joiny"; u.menu._side("join"); check("the room is in the list", await _until(func(): return not L.list.is_empty())); var r: Dictionary = L.list.filter(func(q): return q.name == "Test room")[0]; await wait(0.3); await snap()
	check("with host, lock, level and bosses", r.host == "Hosty" and r.locked and r.asc == 4 and r.bosses.size() == 2); u.menu.code_in.text = r.code; u.go("join", r.code); check("a code alone is not enough", await _until(func(): return not L.ask.is_empty()) and not Game.playing)
	L.key_in.text = "wrong"; L._enter(); check("neither is a wrong password", await _until(func(): return u.menu.status == Loc.t("Wrong password"))); await snap(); L.ask = r; L.key_in.text = "pw 1"; L._enter(); check("the right one is", await _until(func(): return Game.playing))
	P = Game.player; P.god = true; P.bot = {"x": false}; go(3, 334); check("same ascension level", Game.asc == 4); check("name card and build arrive", await _until(func(): return Game.peer_powers.size() == 1 and Game.peer_score.get(Game.puppets.keys()[0], [0])[0] == 12)); await wait(0.8); await snap()
	var id: int = Game.puppets.keys()[0]; check("their score", Game.peer_score[id] == [12, 1, 250, 1234567.0, 0, 40, 1.0]); u.open_build(); await wait(0.6); var B := u.build; B.mouse = u.hud.cards[id].get_center(); B._down(B._at(B.mouse)); await wait(0.4); check("a click opens the card", B.friend == id and B.drag.is_empty())
	for a in B.areas: if a[1] == "friendbox": B.mouse = a[0].position + Vector2(24 + 45 * 2 + 20, 46 + 70 + 20)
	B.still = 0.0; await wait(0.3); check("modules explain themselves", B.tip.get("id", "") == "spark_t"); await snap(); B.mouse = B.mouse + Vector2(-90, -70); await wait(0.3); check("so do potentials", B.tip.has("pot")); await snap(); B._down([Rect2(), "friend", id]); check("another click closes it", B.friend == 0); u.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# they see the number that we see ourselves
	Game.gold = 730; Game.grown = {"opinion": 9, "interest": 60}; Game.perks = ["crit", "vits"]; equip(0, ["interest", "dmg", "spark_t", "fire", "opinion"]); equip(1, ["gold", "x2", "nail"]); Game._on_build(id, JSON.parse_string(JSON.stringify(Game.my_build()))); Game._on_score(id, Game._my_score()); var own_: Array = Game.powers.map(func(p): return p.sustained().dmg); var theirs: Array = Game.peer_sums(id).map(func(q): return q.dmg)
	check("a friend's card says what their own page says: %s, %s" % [own_, theirs], own_.size() == 2 and own_.min() > 1.0 and range(2).all(func(i): return absf(own_[i] - theirs[i]) < own_[i] * 0.001)); check("and is only worked out once", is_same(Game.peer_sums(id), Game.peer_sums(id)))
	Game.gold = 0; Game.grown = {"opinion": 0, "interest": 0}; Game.perks = []
	var pu: Puppet = Game.puppets[id]; equip(0, ["pulse"]); P.global_position = pu.global_position + Vector3(0, 0, 6); P.yaw = 0.0; P.pitch = -0.05; await wait(0.6); var h: float = pu.hp
	for i in 12: P.send([0, [{}, [[Mods.get_mod("pulse").i, 0, 0.0, null]], []], P.center(), (pu.center() - P.center()).normalized(), i, 1.0, 1.0, 1.0, 0.0, 0.0], {}); await wait(0.25)
	await wait(1.0); m.to_title(); await wait(0.5)

func s_ascend() -> void:
	## Every rule, compared with the world as it comes.
	var m := get_parent(); m.start("solo", ""); await wait(0.6); P = Game.player; P.bot = {"x": false}; P.god = true; Enemies.I.paused = true; go(0, 330); var q := P.global_position + Vector3(0, 0, -12); var at := {}
	for lv in [0, 1, 2, 7, 8, 10]:
		Game.asc = lv; Game.recompute(); var e := Enemies.I.spawn("thug", q, 0.0); at[lv] = [e.maxhp, e.dm, P.max_hp]; Enemies.I.clear()
	check("1: 25% more HP", is_equal_approx(at[1][0], at[0][0] * 1.25)); check("2: 20% more damage", is_equal_approx(at[2][1], at[0][1] * 1.2)); check("8: 30% less of you", is_equal_approx(at[8][2], at[0][2] * 0.7)); check("10: nothing on top of that, the waves do it", is_equal_approx(at[10][0], at[0][0] * 1.25) and is_equal_approx(at[10][1], at[0][1] * 1.2))
	Game.asc = 3; P.hp = 10.0; P.heal(10.0, false); check("3: healing is weaker", is_equal_approx(P.hp, 16.0)); Game.asc = 5; check("6: prices (5: %d" % Pois.heart_price() + ")", Pois.heart_price() == 120); Game.asc = 6; check("6: %d" % Pois.heart_price(), Pois.heart_price() == 180)
	var back := []
	for lv in [3, 4]:
		Game.asc = lv; Game.recompute(); P.dashes = 0.0; for i in 60: await get_tree().physics_frame
		back.append(P.dashes)
	check("a dash takes 4.4 s to come back (%.2f in a second)" % back[0], absf(back[0] - 1.0 / 4.44) < 0.02)
	check("4: dashes come back 25%% slower (%.2f and %.2f in a second)" % back, absf(back[1] / back[0] - 0.75) < 0.03); Game.asc = 4; P.god = false; P.hp = P.max_hp; P.iframe = 0.0; Combat.I.explode(P.center() + Vector3(1, 0, 0), 4.0, 400.0, 0, Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)); check("your own blast never hurts you", P.hp == P.max_hp); P.god = true
	Game.asc = 9; Weather.I.reset(); var sun := 0; for i in 300: sun += int(Weather.I._pick(i % 11, "") == "clear")
	check("9: no clear skies", sun == 0 and not Weather.I.kind.has("clear"))
	Game.asc = 7; Game.save(); Game.asc = 0; Game.open_world(Game.world); check("a saved game keeps its level", Game.asc == 7); Game.ui.open_pause(); await wait(0.5); await snap(); Game.ui.close_all(); await wait(0.4); await snap(); Game.enter_practice(); check("the practice room is level 0", Game.asc == 0); Game.leave_practice(); check("and gives it back", Game.asc == 7)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Game.ui.open_build(); Game.ui.want_lock = false; await wait(0.2); seen("a late mouse still gets a cursor", Game.ui.held()); await snap(); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func s_wxhost() -> void:
	## Pairs with s_wxjoin.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); Weather.I.change(0, "storm", 60.0)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty())); await wait(6.0)
	Weather.I.change(3, "devils", 50.0); await wait(1.0); Net.leave()

func s_wxjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; go(4, 334); check("the friend walks into the same storm", await _until(func(): return Weather.I.here == "storm")); check("with the same time left (%d s)" % Weather.I.left[0], Weather.I.left[0] < 60.0 and Weather.I.left[0] > 40.0)
	check("lightning falls here too", await _until(func(): return not Weather.I.falling.is_empty())); await snap(); check("a change arrives", await _until(func(): return Weather.I.kind[3] == "devils"))
	check("the host leaves, we carry on", await _until(func(): return Net.is_host)); Weather.I.left[0] = 0.0; await wait(0.2); check("and the weather still turns", Weather.I.kind[0] != "storm")

func s_wxmuseum() -> void:
	## Every weather on its pedestal, then the HUD, the map and the practice room.
	var m := get_parent(); m.to_title(); await wait(0.4); var u: Ui = Game.ui; u.open_museum(); await wait(1.0); var ks := Weather.K.keys(); var from := 0 if OS.get_environment("HALF") != "2" else 9
	for id in ks.slice(from, from + 9): u.museum._go("wx", id); await wait(0.45); await snap()
	if from > 0: return
	u.museum._go("perk", "umbrella"); await wait(0.4); await snap(); u.museum._go("wx", "storm"); u.museum._try(); await wait(3.0); await snap(); u.open_pause(); await wait(0.5); await snap(); m.to_title(); u.close_museum()
	m.start("solo", ""); await wait(0.6); P = Game.player; P.bot = {"x": false}; go(0, 330); Weather.I.change(0, "gale"); await wait(1.0); await snap(); u.open_map(false); u.map.hover = "bio0"; u.map.kb = true; await wait(0.5); await snap(); u.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func s_starters() -> void:
	## New games one after another: an empty bag, other powers every time, and both of them hurt something.
	var m := get_parent(); var seen := {}; Game.hitmark.connect(func(_c): marks += 1)
	for i in 5:
		m.to_title(); await wait(0.2); Game.new_game(); m.start("solo", ""); await wait(0.5); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); await wait(0.3)
		check("the bag is empty", Game.inv.is_empty() and Game.pots.is_empty()); seen[str([Game.powers[0].to_save(), Game.powers[1].to_save()])] = true; var now := [Game.powers[0].slots, Game.powers[1].slots]; Game.ui.open_build(); await wait(0.5)
		if i == 4: Game.ui.build.mouse = Vector2(Game.ui.build.size.x - Game.ui.build.dock_w() + 14 + 40, 90); Game.ui.build.still = 0.0; await wait(0.3)
		await snap(); Game.ui.close_all()
		for b in 2: var dummy := mob("dummy", Vector3(0, 0, -2.4)); marks = 0; P.yaw = 0.0; P.pitch = -0.1; P.bot = {"fire%d" % b: true}; await wait(1.6); P.bot = {"x": false}; check("%s hurts" % str(now[b].filter(func(s): return s != "")), marks > 0); Enemies.I.clear(); await wait(0.1)
		if i == 0: var was := [Game.powers[0].to_save(), Game.powers[1].to_save()]; Game.save(); Game.open_world(Game.world); check("a save keeps them", range(2).all(func(k): return was[k].slots == Game.powers[k].slots and was[k].pot.name == Game.powers[k].pot.name and was[k].pot.casts == Game.powers[k].pot.casts and ["delay", "speed", "rech", "mana", "regen", "spread", "cap"].all(func(a): return is_equal_approx(was[k].pot[a], Game.powers[k].pot[a]))))
	check("five different starts", seen.size() == 5); m.to_title(); await wait(0.2)
	var two := func() -> bool: var of := Game.powers.map(func(p): return Mods.starter_of(p.pot)); return of[0] >= 0 and of[1] >= 0 and of[0] != of[1]
	for q in [["alone", func(): Game.new_game(0)], ["in Endless mode", func(): Game.new_game(Asc.TOP)], ["in somebody's room", func(): Game.enter_room_world(Worlds.new_id())]]:
		var pots := {}; var good := true; for i in 20: q[1].call(); good = good and two.call(); for p in Game.powers: pots[p.pot.name] = true
		check("a new run %s: two different starters, and all four turn up" % q[0], good and pots.size() == Mods.STARTERS.size())
	Game.powers = [Power.classic(false), Power.classic(true)]; var old := Game._pack(); Game.reset_profile(); Game._unpack(old); check("a world from before keeps its potentials", Game.powers.map(func(p): return p.pot.name) == ["Latent Spark", "Bad Temper"]); Game.world = ""; Game.reset_profile(); m.start("solo", ""); await wait(0.5)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; var fly := []
	for v in [1.0, 2.0, 0.5]: equip(0, ["spark"], {"speed": v, "spread": 0.0, "casts": 1, "always": "", "affix": {}}); Combat.I.projs.clear(); P._fire(0, Game.powers[0], 0); fly.append(Combat.I.projs[0].vel.length() if not Combat.I.projs.is_empty() else 0.0)
	check("a potential makes shots faster and slower (%s m/s)" % [fly.map(func(q): return roundi(q))], fly[0] > 1.0 and absf(fly[1] / fly[0] - 2.0) < 0.05 and absf(fly[2] / fly[0] - 0.5) < 0.05)
	m.to_title(); await wait(0.3); Game.ui.open_museum(); await wait(0.6); for k in Mods.STARTERS.size(): Game.ui.museum._go("pot", "s:%d" % k); await wait(0.5); await snap()

func s_wxground() -> void:
	## Whatever falls lands on something, however high the player is, and the whole circle lies on it. So does a Rain Dance.
	Enemies.I.paused = true; P.god = true; var W := Weather.I; W.set_all("storm"); P.set_physics_process(false); await wait(0.3)
	var tot := 0; var air := 0; var hang := 0; var cliff := 0; var roofs := 0; var few := 0; var top := func(x: float, z: float) -> float: return maxf(World.I.ground_ray(Vector3(x, World.I.height(x, z), z), 60.0, 62.0), 0.0)
	var at := []; for q in World.I.data.poi: if Geo.where(q.p) == 0 and q.t != "hatch": at.append(q.p)
	for i in 60: at.append(Vector3(randf_range(-1200, 1200), 0, randf_range(-1200, 1200)))
	for k in at.size():
		var q: Vector3 = at[k]; if World.I.height(q.x, q.z, q.y) < -12.0: continue
		P.global_position = Vector3(q.x, maxf(World.I.height(q.x, q.z, q.y), 0.0) + [0.0, 7.0, 22.0, 55.0][k % 4], q.z); P.velocity = Vector3(5, 3, 2); if k % 8 == 0: await get_tree().physics_frame
		W.falling.clear(); for i in 6: W._aim("bolt", P)
		if W.falling.size() < 3 and not W._calm(P.global_position): few += 1
		for f in W.falling:
			if range(6).any(func(n): return top.call(f.pos.x + cos(n * TAU / 6) * 2.89, f.pos.z + sin(n * TAU / 6) * 2.89) < f.pos.y - 2.3): cliff += 1; print("  over a cliff: ", f.pos, ", the pit ", int(Geo.pit(f.pos.x, f.pos.z)), " m away, around it ", range(6).map(func(n): return snappedf(top.call(f.pos.x + cos(n * TAU / 6) * 2.89, f.pos.z + sin(n * TAU / 6) * 2.89) - f.pos.y, 0.1)))
			var y: float = top.call(f.pos.x, f.pos.z); tot += 1; if absf(f.pos.y - y) > 0.3: air += 1
			if y - maxf(World.I.height(f.pos.x, f.pos.z, f.pos.y), 0.0) > 1.0: roofs += 1; if range(8).any(func(n): return absf(top.call(f.pos.x + cos(n * TAU / 8) * 2.6, f.pos.z + sin(n * TAU / 8) * 2.6) - y) > 2.0): hang += 1
	check("%d strikes, %d on roofs: none in the air (%d), none over an edge (%d) or a cliff (%d)" % [tot, roofs, air, hang, cliff], tot > 200 and air == 0 and hang == 0 and cliff == 0); check("nearly everywhere finds a spot (%d of %d do not)" % [few, at.size()], few < at.size() * 0.08)
	W.falling.clear(); W.set_all("clear"); go(0, 330); var g := World.I.height(0, 330)
	for up in [0.0, 12.0, 90.0]: var u := Combat.I._under(Vector3(0, g + up + 1.0, 330)); check("Rain Dance from %d m up strikes the ground" % up, absf(u.y - g) < 0.4)
	var cl: Vector2 = Geo.REALMS[1].c; var gap := Vector3.ZERO
	for i in 400: var q := Vector3(cl.x + randf_range(-150, 150), 330, cl.y + randf_range(-150, 150)); if World.I.blocked(q.x, q.z, q.y): gap = q; break
	var hit: float = Combat.I._under(gap).y; check("between the islands it strikes the ground far below (%.0f m)" % hit, gap != Vector3.ZERO and hit < 80.0 and hit >= 0.0)
	Combat.I.clear(); Enemies.I.spawn("bug", Vector3(6, g + 5.0, 330), -1.6, -1, ["spit"]); await wait(0.1); var bug: Enemy = Enemies.I.units[-1]; bug.position = Vector3(6, World.I.height(6, 330) + 5.0, 330); bug.take(9999.0, 0, Vector3.ZERO, 0); await wait(0.1)
	check("a bug shot in mid-leap bursts on the ground (%d)" % Combat.I.teles.size(), Combat.I.teles.size() == 1 and absf(Combat.I.teles[0].pos.y - World.I.height(6, 330)) < 0.5); Combat.I.clear()
	check("over the sea it strikes the water", Combat.I._under(Vector3(1270, 60, 1270)).y >= 0.0); P.global_position = Vector3(0, g + 9.0, 330); P.velocity = Vector3.ZERO; equip(0, ["dance"], {"mana": 400}); Game.ui.close_all(); P.pitch = -0.35; await wait(0.2); await snap()
	P.set_physics_process(true); P.bot = {"fire0": true}; P.velocity = Vector3.UP * 14.0; await wait(0.22); await snap(); P.bot = {"x": false}; await wait(1.0); await snap()

func s_wxbuild() -> void:
	## The weather on the build page: the chip, its popup for every kind, and that it follows the player. --r=1 Chinese, 2 Japanese.
	Enemies.I.paused = true; P.god = true; Game.ui.set_lang(["en", "zh", "ja"][_r()]); go(0, 330); Game.perks = ["umbrella"]; Game.gold = 12345; var B: BuildUi = Game.ui.build; await wait(0.4)
	Weather.I.change(0, "storm", 90.0); await wait(0.5); Game.ui.open_build(); await wait(0.6); var S := B.size; var at := Vector2(S.x - B.dock_w() + 14 + 24, 24); var look := func(): B.mouse = at; B.still = 0.0; await wait(0.25)
	await snap(); await look.call(); check("the chip opens a popup", B.tip.get("wx", "") == "storm"); check("with the time that is left", B.tip.left < 90.0 and B.tip.left > 80.0); await snap()
	for k in Weather.K: Weather.I.change(0, k, 100.0); await look.call(); check("%s explains itself" % k, B.tip.get("wx", "") == k); if k in ["lights", "blizzard", "clear", "blood", "clock"]: await snap()
	Weather.I.change(Geo.B.FOREST, "spores", 100.0); go(-700, -200); var there := World.I.biome(P.global_position.x, P.global_position.z, P.global_position.y); await look.call(); check("elsewhere it shows the weather there", B.tip.get("wx", "") == Weather.I.kind[there])
	Game.ui.close_all(); await wait(0.2); go(0, 330); Weather.I.change(0, "acid", 60.0); Game.ui.open_build(true); await wait(0.6); await look.call(); check("from the pause menu too", B.tip.get("wx", "") == "acid"); await snap(); Game.ui.close_all()
	get_window().size = Vector2i(1024, 640); await wait(0.5); Weather.I.change(0, "lights", 60.0); Game.ui.open_build(); await wait(0.6); await snap(); Game.ui.close_all()

func s_ui() -> void:
	## Every screen once, for reviewing a language or a restyle.
	Enemies.I.paused = true; go(0, 440); await wait(1.2); Game.gold = 340; Game.add_mod("omega"); Game.add_mod("fork"); Game.toast(Loc.f("{0} joined", ["Mango"]), Kit.MINT); await wait(0.5); await snap()
	for k in 40: Game.add_mod(Mods.roll(Enemies.I.rng, 5.0), 1, true)
	for k in 5: Game.pots.append(Mods.roll_potential(Enemies.I.rng, k * 1.2))
	equip(0, ["home", "x2", "spark_t", "m_fire", "fire", "nail", "dmg", "pulse"]); equip(1, ["rocket", "add_d", "nade", "x3", "bees", "boom", "cryo"], {"always": "m_zap", "shuffle": true, "affix": Mods.AFFIX[5]})
	Game.ui.open_build(); await wait(0.5); Game.ui.build.mouse = Vector2(1100, 170); await wait(0.3); await snap(); Game.ui.build.mouse = Vector2(1050, 620); await wait(0.3); await snap()
	Game.perks = ["bogo", "luck"]; Game.bosses_down = {"oldgrowth": true}; Game.stations = {}; for id in Game.poi.nodes: if Game.poi.nodes[id].d.t == "station" and randf() < 0.6: Game.stations[Game.poi.nodes[id].d.n] = true
	Game.ui.open_map(true); Game.ui.map.hover = "babszero"; Game.ui.map.kb = true; await wait(0.5); await snap(); Game.ui.open_pause(); Game.ui.menu._side("settings"); await wait(0.5); await snap()
	Game.ui.close_all(); Game.banner.emit(Loc.t("MELTDOWN"), Loc.t("Reactor 4 has feelings now"), Color("8dff3a")); await wait(1.2); await snap()
	Game.ui.show_perks(["insure", "crit", "dash"]); await wait(1.2); await snap(); Game.ui._done(); P.down = true; P.dead_t = 3.2; await wait(0.2); await snap(); P.down = false
	Game.ui.show_victory(); await wait(2.6); await snap(); Game.ui._done(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func s_site() -> void:
	## Pictures for the web pages. --r=1 city, 2 a boss, 3 the power editor, 4 snow. Pick from shots/site*.jpg by hand.
	var n := _r(); var c := 0; P.god = true; World.I.tod = [0.0, 0.78, 0.34, 0.4, 0.42][n]; for b in Geo.MAIN: Weather.I.change(b, "clear", 900.0)
	match n:
		1: go(553, 330)
		2: for a in Geo.ARENAS: if a.boss == "hermit": go(a.p.x, a.p.y + 24, 1.0)
		3: go(120, 330)
		4: for a in Geo.ARENAS: if a.boss == "abszero": go(a.p.x, a.p.y + 70, 1.0)
	for id in ["cardio", "legday"]: Game.perks.append(id)
	Game.tut = {"move": 1, "shoot": 1, "e": 1}; Game.gold = 1240; Game.recompute(); P.hp = P.max_hp * 0.8; await wait(6.0)
	if n == 3:
		for k in 46: Game.add_mod(Mods.roll(Enemies.I.rng, 5.0), 1, true)
		for k in 5: Game.pots.append(Mods.roll_potential(Enemies.I.rng, k * 1.2))
		equip(0, ["home", "x2", "spark_t", "m_fire", "fire", "nail", "dmg", "pulse"]); equip(1, ["rocket", "add_d", "nade", "x3", "bees", "boom", "cryo"], {"rar": 3, "always": "m_zap"}); Game.ui.open_build(); await wait(4.0); Game.ui.build.mouse = Vector2(1050, 620); await wait(0.6); await _pic("%d_%d" % [n, 0]); return
	equip(0, ["home", "x3", "spark_t", "m_fire", "fire", "pulse"], {"rech": 0.2}); equip(1, ["rocket", "nade"])
	if n == 2: Enemies.I.spawn("boss:hermit", P.global_position + Vector3(0, 0, -20), 0.0); await wait(2.6)
	else: for q in ([["thug", 0], ["thug", 1], ["drone", 2], ["pigeon", -1], ["roomba", 2], ["thug", -1]] if n == 1 else [["wolf", 1], ["snowman", -1], ["wolf", -1], ["snowman", 1], ["yeti", -1]]): if EnemyDB.E.has(q[0]): Enemies.I.spawn(q[0], P.global_position + Vector3(randf_range(-9, 9), 1, -13 + randf_range(-5, 4)), 3.0, q[1])
	for k in 7: await fight(0.9, [], false); await _pic("%d_%d" % [n, c]); c += 1

func s_frames() -> void:
	## One frame for each cast, the arrows of a module, and the film of a round, over the kinds of rows that are hard to draw.
	P.god = true; P.bot = {}; go(0, 330); Enemies.I.paused = true; Game.tut = {"move": 1, "shoot": 1, "e": 1, "lab": 1, "test": 1, "guess": 1, "equip": 1}; Game.inv = {"dmg": 2, "x2": 1}; await wait(0.8)
	equip(1, ["dmg", "crit", "x2", "nail", "nail", "spark", "", "fire", "home"], {"cap": 9}); Game.ui.open_build(); var b: BuildUi = Game.ui.build
	var slot := func(k: int) -> Vector2: return b.areas.filter(func(a): return a[1] == "slot" and a[2] == [0, k])[0][0].get_center()
	var head := func() -> Vector2: return b.areas.filter(func(a): return a[1] == "head" and a[2] == 0)[0][0].get_center()
	for q in [["trigger", ["dmg", "spark_t", "x2", "boom", "fire", "nail"], {"cap": 8}, 0], ["wrap", ["spark", "nail", "p_guard", "dmg"], {"cap": 5}, 3], ["copies", ["dup3", "bylaw", "spark", "nail", "add_tm", "spark", "fire"], {}, 1], ["shuffled", ["dmg", "spark", "x2", "nail", "fire"], {"shuffle": true}, 0], ["saw", ["saw0", "axe"], {"casts": 2, "mana": 154, "regen": 60}, 0], ["dry", ["dmg", "nail", "spark_t", "nuke", "spark"], {"mana": 60, "regen": 10}, 3], ["long", ["dmg", "x2", "spark", "nail", "spark_t", "fire", "nail", "nail", "spark", "crit", "nail", "spark", "nail", "spark", "nail", "spark", "dmg", "fire", "nail", "spark", "nail"], {"cap": 24}, 0]]:
		b.mouse = Vector2(300, 300); equip(0, q[1], q[2]); await wait(0.5); await snap()
		b.mouse = slot.call(q[3]); await wait(0.3); await snap(); var fl := BuildUi.reel(Game.powers[0].preview()); check(q[0] + ": a round takes no longer than 8 s to watch", fl[1] <= 8.01)
		b.mouse = head.call(); await wait(0.7); await snap(); await wait(0.45); check(q[0] + ": the film runs", b.film[0][0] > 0.0); await snap()
	b.mouse = Vector2(300, 300); equip(0, ["dmg", "spark_t", "x2", "boom", "fire", "nail"], {"cap": 8}); get_window().size = Vector2i(1280, 720); await wait(0.5); await snap(); b.mouse = slot.call(1); await wait(0.3); await snap()
	b.mouse = Vector2(300, 300); get_window().size = Vector2i(1100, 560); await wait(0.4); await snap(); b.mouse = slot.call(1); await wait(0.3); await snap(); Game.ui.close_all()

func s_pals() -> void:
	## What friends shoot can be faded in the settings. What you shoot and what is shot at you cannot.
	P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; go(0, 330); P.yaw = 0.0; P.pitch = 0.05; Game.tut = {"move": 1}; await wait(0.8); var C := Combat.I; var qs := []
	for i in 3:
		var q := Puppet.new(); q.pid = 90 + i; q.pname = ["Mango", "Pixel", "Noodle"][i]; q.color = i * 2 + 1; get_parent().add_child(q); Game.puppets[90 + i] = q; q.visible = true; q.got = true
		var at := P.global_position + Vector3([-5.0, 4.0, 7.0][i], 0.0, -2.0 - i); at.y = World.I.height(at.x, at.z); q.position = at; q.tp = at; qs.append(q)
	var tree := func(slots: Array) -> Array: var p := Mods.starter_potential(Mods.LATENT).duplicate(); p.cap = 10; p.mana = 900; return Power.new(p, slots).cast()
	var shot := func(slots: Array, from: Vector3, dir: Vector3) -> Array: return [0, tree.call(slots), from, dir, 7, 1.0, 1.0, 1.0, 0.0, 0.0]
	var builds := [["x3", "fire", "rocket", "buck"], ["x3", "bees", "laser", "molotov"], ["x3", "axe", "nade", "plasma"]]
	var all := func() -> void:
		for i in 3: qs[i].age = 0.0; qs[i]._cast(shot.call(builds[i], qs[i].center() + Vector3.FORWARD, Vector3(-0.1 * (i - 1), 0.06, -1.0).normalized()))
	for v in [1.0, 0.4, 0.0]:
		Game.settings.pals = v; C.clear(); await wait(1.2); seed(1)
		for _k in 4: all.call(); await wait(0.25)
		C.cast(Player.ctx(shot.call(["pulse"], P.center(), Vector3.FORWARD), true, P), tree.call(["pulse"]), P.center() + Vector3.FORWARD, Vector3.FORWARD); await wait(0.1)
		var theirs: Array = C.projs.filter(func(p): return p.c.src != P); var own: Array = C.projs.filter(func(p): return p.c.src == P); await snap()
		check("at %d%% that much is left of what friends shoot (%d shots), and all of yours (%d)" % [roundi(v * 100), theirs.size(), own.size()], not theirs.is_empty() and not own.is_empty() and theirs.all(func(p): return is_equal_approx(Combat.seen(p.c), v)) and own.all(func(p): return Combat.seen(p.c) == 1.0) and Fx.dim == 1.0)
	Game.settings.pals = 0.5; C.clear(); var c: Dictionary = Player.ctx(shot.call(["pulse"], P.center(), Vector3.FORWARD), false, qs[0]); var foe := C.hostile_ctx(null, 1.0); check("what is shot at you stays as it is", Combat.seen(foe) == 1.0)
	for kind in ["fire", "tox", "heal"]: C.add_zone(kind, P.global_position + Vector3(0, 0, -8), 3.0, 1.0, 1.0, 0, c)
	var a := C.zones.map(func(z): return z.node.material_override.get_shader_parameter("col").a); check("their fire and poison fade, a place that heals does not %s" % [a], a == [0.5, 0.5, 1.0]); await wait(0.2)
	var pi := Fx.I.pi; Fx.dim = 0.0; Fx.boom(P.center(), 3.0, 0, Color.WHITE); Fx.dim = 1.0; check("nothing at all is drawn at 0%", Fx.I.pi == pi)
	var u: Ui = Game.ui; u.open_pause(); u.menu._side("settings"); await wait(0.5); check("there is a slider for it", u.menu._hit("pals").size() > 0); await snap(); u.menu._set_slider(0.25, "pals", 0.0, 1.0); u.menu._settle(); check("and it is written down", is_equal_approx(Worlds.read(Game.me_file).settings.pals, 0.25)); u.close_all()
	for q in qs: Game.puppets.erase(q.pid); q.queue_free()
	C.clear(); await wait(0.2)

func s_healer() -> void:
	## Get Well Soon and Friend Request, with somebody made of cardboard for the friend. s_healhost has a real one.
	Enemies.I.clear(); Enemies.I.paused = true; go(0, 330); P.yaw = 0.0; Game.tut = {"move": 1}; P.bot = {"x": 1}; await wait(0.8); var C := Combat.I
	var q := Puppet.new(); q.pid = 99; q.pname = "Pal"; q.color = 3; get_parent().add_child(q); Game.puppets[99] = q; q.visible = true; q.got = true
	var put := func(o: Vector3) -> void: q.position = P.global_position + o; q.position.y = World.I.height(q.position.x, q.position.z); q.tp = q.position
	var tree := func(slots: Array) -> Array: var p := Mods.starter_potential(Mods.LATENT).duplicate(); p.cap = 12; p.mana = 900; return Power.new(p, slots).cast()
	var theirs := func(slots: Array, aim: Vector3) -> float:      # the friend shoots from where they stand. What I gain from it
		C.clear(); P.max_hp = 100.0; P.hp = 40.0; P.hurt_t = 0.0; q.age = 0.0; var from := q.center() + aim * 0.8; q._cast([0, tree.call(slots), from, aim, 5, 1.0, 1.0, 1.0, 0.0, 0.0]); var rest := 0.0; var was := P.hp
		for _i in 120: await get_tree().physics_frame; rest = maxf(rest, P.hp - was)
		return rest
	var me := func() -> Vector3: return (P.center() - q.center()).normalized()
	put.call(Vector3(0, 0, -12)); await wait(0.2); var base := await theirs.call(["spark"], me.call()) as float; var one := await theirs.call(["getwell"], me.call()) as float
	check("a friend's card heals 1 HP (%.2f, %.2f without)" % [one, base], absf(one - base - Asc.heal()) < 0.3)
	var strong := await theirs.call(["crunch", "getwell"], me.call()) as float; check("2.5 times the damage is 2.5 times that (%.2f)" % strong, absf(strong - base - 2.5 * Asc.heal()) < 0.4)
	var off: Vector3 = me.call().rotated(Vector3.UP, 0.6); var miss := await theirs.call(["getwell"], off) as float; var bent := await theirs.call(["friendreq", "getwell"], off) as float; check("aimed past me it misses, with Friend Request it finds me (%.2f, %.2f)" % [miss, bent], miss - base < 0.3 and bent - base > 0.6)
	var found := 0
	for a in [-1.5, -1.0, -0.6, -0.3, 0.3, 1.0, 1.5]: if await theirs.call(["friendreq", "getwell"], me.call().rotated(Vector3.UP, a)) > 0.6: found += 1
	check("and from nearly any side (%d of 7)" % found, found >= 6)
	var mine := func(slots: Array, aim: Vector3) -> void: C.clear(); var a := [0, tree.call(slots), P.center() + aim, aim, 5, 1.0, 1.0, 1.0, 0.0, 0.0]; C.cast(Player.ctx(a, true, P), a[1], a[2], a[3])
	P.hp = 40.0; var him := func() -> Vector3: return (q.center() - P.center()).normalized()
	mine.call(["getwell"], him.call()); await wait(0.1); await snap(); var h0 := P.hp; await wait(0.5); check("it ends at the friend, and heals nobody who shot it", C.projs.is_empty() and P.hp - h0 < 0.5)
	mine.call(["pulse"], him.call()); await wait(0.5); check("anything else flies through friends as before", not C.projs.is_empty() and C.projs[0].pos.distance_to(P.center()) > 14.0)
	q.down = true; mine.call(["friendreq", "getwell"], him.call().rotated(Vector3.UP, 0.5)); await wait(0.1); check("nobody is found who is down", C.projs.all(func(p): return p.pal == null)); q.down = false
	mine.call(["friendreq", "long", "pulse"], him.call().rotated(Vector3.UP, 0.5)); await wait(1.0); var near: float = C.projs[0].pos.distance_to(q.center()) if not C.projs.is_empty() else 99.0; check("other shots stay around the friend (%.1f m)" % near, near < 16.0)
	var e := _mob(Vector3(0, 0, -6)); e.maxhp = 900.0; e.hp = 900.0; put.call(Vector3(9, 0, -9)); await wait(0.1); mine.call(["getwell"], (e.center() - P.center()).normalized()); await wait(0.5); check("a monster only feels a sting (%.1f)" % (900.0 - e.hp), e.hp < 900.0 and e.hp > 890.0); Enemies.I.clear()
	var f := Power.estimate(tree.call(["crunch", "getwell"])); check("the forecast knows (%.2f)" % f.heal, is_equal_approx(f.heal, 2.5) and f.tags.has("pats")); f = Power.estimate(tree.call(["friendreq", "spark"])); check("and what the other one does", f.tags.has("cling"))
	Game.puppets.erase(99); q.queue_free(); C.clear()

func s_healhost() -> void:
	## Pairs with s_healjoin through a running server: the guest shoots cards past the host, who gets better.
	DirAccess.remove_absolute(code_file()); await _perk_stage(); Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	Enemies.I.paused = true; go(0, 330); P.max_hp = 1000.0; P.hp = 200.0; _signal(Net.room); while Game.puppets.is_empty(): await wait(0.1)
	var got := [0.0]; var was := P.hp; var ok := func() -> bool:
		P.max_hp = 1000.0; if P.hp > was and P.hp - was < 8.0 and not Combat.I.projs.is_empty(): got[0] += P.hp - was
		P.hp = 200.0; was = 200.0; return got[0] >= 5.0
	var well: bool = await _until(ok, 25.0); check("cards from a real friend heal (%.1f)" % got[0], well); _signal("bye"); await wait(1.0); Net.leave()
func s_healjoin() -> void:
	await _perk_stage(); await wait(0.8); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2); Net.join(Net.default_url(), FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	P.god = true; P.bot = {"x": false}; go(0, 342); P.yaw = 0.3; P.pitch = 0.0; check("the host is there", await _until(func(): return not Game.puppets.is_empty(), 15.0)); await wait(0.6)
	equip(0, ["friendreq", "getwell", "friendreq", "getwell"]); P.bot = {"fire0": true}; await _awaits("bye"); P.bot = {"x": false}; await wait(0.3)

func s_video() -> void:
	## The graphics settings one by one, and the half of the HUD that is only drawn now and then.
	P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; go(0, 330); Game.tut = {"move": 1}; await wait(0.8); var u: Ui = Game.ui; var vp := get_viewport(); var W := World.I; var st: Dictionary = Game.settings
	var now := func() -> Array: return [snappedf(vp.scaling_3d_scale, 0.01), vp.msaa_3d, W.sun.shadow_enabled, W.sun.directional_shadow_max_distance, W.env.glow_enabled, W.grass.multimesh.instance_count if W.grass else 0]
	var want := [[0.67, 0, false, 0.0, false, 0], [0.85, 0, true, 90.0, true, 6000], [1.0, 1, true, 140.0, true, 12000]]
	for q in 3: u.apply_quality(q); check("%s is what it was" % ["Low", "Medium", "High"][q], now.call() == want[q])
	u.set_video("res", 0.5); u.set_video("glow", 0); check("one thing changes and the rest stays", now.call() == [0.5, 1, true, 140.0, false, 12000] and st.video.size() == 2)
	u.apply_video(); check("it is still so on the next map", now.call()[0] == 0.5)
	Game.save_me(); st.video = {}; Game._person(Worlds.read(Game.me_file)); check("and the next time you play", st.video.size() == 2 and is_equal_approx(st.video.res, 0.5))
	u.set_video("res", 1.0); u.set_video("glow", 1); check("back to what High says is High again", st.video.is_empty() and now.call() == want[2])
	u.open_pause(); var m: MenuUi = u.menu; m._side("settings"); await wait(0.5); await snap(); m._press(m._hit("page1")); await wait(0.4); await snap()
	m._press(m._hit("res0")); await wait(0.1); check("the buttons do it", is_equal_approx(vp.scaling_3d_scale, 0.5)); await snap(); m._press(m._hit("gfx2")); await wait(0.1); check("High puts everything back", now.call() == want[2] and st.video.is_empty())
	m._press(m._hit("fps0")); await wait(0.1); check("the frame rate can be shown", st.fps); m._press(m._hit("fps1")); m._press(m._hit("page2")); await wait(0.3); await snap(); m._press(m._hit("page0")); u.close_all(); await wait(0.5)
	var h: Hud = u.hud; var n := [0, 0]; h.draw.connect(func(): n[0] += 1); h.still.draw.connect(func(): n[1] += 1); h.toasts.clear(); h.biome_t = 9.0; await wait(2.0)
	check("the still half of the HUD is drawn %d times, the rest %d times" % [n[1], n[0]], n[1] >= 1 and n[1] <= 36 and n[0] >= n[1]); check("both know the same", h.still.hp_lag == h.hp_lag or absf(h.still.hp_lag - h.hp_lag) < 0.1); check("you are on the radar", h.dial.has("me")); await snap()
	n[1] = 0; Game.toast("Hello", Kit.SUN); await get_tree().process_frame; await get_tree().process_frame; check("something new shows at once", n[1] >= 1)
	u.open_map(false); await wait(0.2); check("no radar behind the map", h.dial.is_empty()); u.close_all()

func s_groups() -> void:
	## A whole cast in hand, modules making room, and Alt to scrap, with real mouse and key events: each picture shows the row as it will be.
	P.god = true; P.bot = {}; go(0, 330); Enemies.I.paused = true; Game.tut = {"move": 1, "shoot": 1, "e": 1, "lab": 1, "test": 1, "guess": 1, "equip": 1}; Game.inv = {"home": 2, "crit": 1}; await wait(0.8)
	equip(0, ["dmg", "spark_t", "fire", "nail", "boom", "x2", "spark", "spark"], {"cap": 11}); equip(1, ["rocket", "bees", "nade"], {"cap": 9}); Game.ui.open_build(); var b: BuildUi = Game.ui.build; await wait(0.5)
	var ptr := func(p: Vector2, btn := 0, down := false) -> void:
		var e: InputEventMouse = InputEventMouseMotion.new() if btn == 0 else InputEventMouseButton.new(); var sc := get_window().get_final_transform()
		if btn == 0: e.relative = sc.basis_xform(p - (Game.ui.at if Game.ui.held() else b.mouse))
		else: e.button_index = btn; e.pressed = down
		e.position = sc * p; e.alt_pressed = Input.is_key_pressed(KEY_ALT); e.global_position = e.position; Input.parse_input_event(e); await wait(0.12)
	var alt := func(down: bool) -> void: var e := InputEventKey.new(); e.keycode = KEY_ALT; e.physical_keycode = KEY_ALT; e.pressed = down; Input.parse_input_event(e); await wait(0.12)
	var slot := func(i: int, k: int) -> Vector2: return b.areas.filter(func(a): return a[1] == "slot" and a[2] == [i, k])[0][0].get_center()
	var f: Rect2 = b.areas.filter(func(a): return a[1] == "cast" and a[2][0] == 0)[0][0]; var h := Vector2(f.get_center().x, f.end.y - 6); var was: Array = Game.powers[0].slots.duplicate()
	await ptr.call(h); await snap(); await ptr.call(h, 1, true); await ptr.call(h + Vector2(b.seats[0][1] * 2, 4)); check("the row is shown as it will be", b.plan.get("s", -1) > 0); await snap()
	await ptr.call(slot.call(1, 1)); await snap(); await alt.call(true); await snap(); await alt.call(false); await ptr.call(slot.call(1, 1) + Vector2(0, 200)); await snap(); await ptr.call(h + Vector2(b.seats[0][1] * 2, 4)); await ptr.call(h + Vector2(b.seats[0][1] * 2, 4), 1, false); check("a cast dragged with the mouse %s" % [Game.powers[0].slots], Game.powers[0].slots != was and Game.powers[0].slots.filter(func(m): return m != "").size() == 8)
	var bag: Vector2 = b.areas.filter(func(a): return a[1] == "inv" and a[2] == "home")[0][0].get_center(); await ptr.call(bag); await ptr.call(bag, 1, true); await ptr.call(slot.call(1, 1)); await snap(); await alt.call(true); await snap(); await ptr.call(slot.call(1, 1), 1, false); await alt.call(false); check("Alt makes room with the mouse %s" % [Game.powers[1].slots], Game.powers[1].slots.slice(0, 4) == ["rocket", "home", "bees", "nade"]); await snap()
	bag = b.areas.filter(func(a): return a[1] == "inv" and a[2] == "crit")[0][0].get_center(); await ptr.call(bag); await snap(); await alt.call(true); await snap(); var coins := Game.gold; await ptr.call(bag, 1, true); await ptr.call(bag, 1, false); await alt.call(false); check("Alt and a click scrap it", Game.gold > coins and not Game.inv.has("crit"))
	get_window().size = Vector2i(1280, 720); await wait(0.4); await snap(); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _pic(tag: String) -> void:
	await RenderingServer.frame_post_draw; var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(1280, 720, Image.INTERPOLATE_LANCZOS); i.save_jpg(ProjectSettings.globalize_path("res://").path_join("../shots/site%s.jpg" % tag), 0.82)
	i.resize(960, 540); shots.append(i)

func s_card() -> void:
	## The title in the shape of the picture shown when somebody shares the link, as shots/card_title.jpg. That picture itself, web-extra/card.jpg, is put together by tools/make_card.py.
	if blind: skip("the card", "a real picture"); return
	get_parent().to_title(); await wait(1.6); await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image(); if OS.get_environment("SHOTS") != "": i.save_png("%s/%s_%s_%02d.png" % [OS.get_environment("SHOTS"), scene, Loc.lang, shots.size()])      # full size, for looking at closely
	i.convert(Image.FORMAT_RGB8); var h := int(i.get_width() * 630.0 / 1200.0); i = i.get_region(Rect2i(0, 0, i.get_width(), h)); i.resize(1200, 630, Image.INTERPOLATE_LANCZOS); i.save_jpg(ProjectSettings.globalize_path("res://").path_join("../shots/card_title.jpg"), 0.9)

func s_sigs() -> void:
	## Every signature in a player's hands.
	Enemies.I.paused = true; go(-64, 350); P.god = true; P.yaw = 0.6
	for k in 6: var e := Enemies.I.spawn("treant", P.global_position + Vector3(-14 + k * 3.0, 0, -15), 6.0, -1); e.def = e.def.duplicate(); e.def.ai = "none"
	equip(1, ["dmg", "fire", "nail"])
	for b in [["heartwood", "x3", "pulse", "pulse", "pulse"], ["sixteen", "x3", "nail", "nail", "nail"], ["rushhour"], ["halflife", "nade"], ["dnd"], ["crosspromo"], ["bylaw", "nail"], ["interview"], ["breath"], ["yesterday"], ["overflow", "nail"]]:
		var h0 := 0.0; for e in Enemies.I.units: h0 += e.hp
		for k in Enemies.I.units.size(): var e: Enemy = Enemies.I.units[k]; if not e.is_dummy(): e.hp = e.maxhp; e.burn = 0.0; e.tox = 0.0; e.position = P.global_position + Basis(Vector3.UP, 0.6) * Vector3(-7 + k * 2.4, 0, -13); e.position.y = P.global_position.y
		face(Enemies.I.units[3].center()); await wait(0.1); h0 = 0.0; for e in Enemies.I.units: h0 += e.hp
		equip(0, b); P.bot = {"fire0": true}; await wait(1.3); await snap(); await wait(0.6); P.bot = {"x": 1}; await wait(0.9); var h1 := 0.0; for e in Enemies.I.units: h1 += e.hp
		print("  %-10s damage dealt %d" % [b[0] if b[0] != "dnd" else "dnd", int(h0 - h1)])
	for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I.despawn(e)
	P.god = false; P.hp = 100; equip(0, ["dnd"]); var foe := Enemies.I.spawn("thug", P.global_position + Vector3(0, 0, -14), 0.0, -1, ["nail"]); foe.def = foe.def.duplicate(); var fh := foe.hp; face(foe.center()); P.bot = {"fire0": true}
	Enemies.I.paused = false; await wait(4.0); print("  reflected shots hurt the shooter: ", not is_instance_valid(foe) or foe.hp < fh, "   player hp ", int(P.hp)); P.bot = {"x": 1}

func s_forest() -> void:
	## Clear a stretch of forest, stay around it, and count what still turns up.
	P.god = true; var E := Enemies.I; Engine.time_scale = 9.0; Engine.max_physics_steps_per_frame = 60
	var wood: Array = E.camps.filter(func(q): return q.b == 1); var gaps := 0; var tot := 0; var near := 0.0
	for x in range(-1200, 1200, 10): for z in range(-1200, 1200, 10):
		if World.I.biome(x, z) != 1 or World.I.height(x, z) < 0.4: continue
		tot += 1; if not E.camps.any(func(q): return Vector2(q.p.x - x, q.p.z - z).length() < 75.0): gaps += 1
	for q in wood: near += wood.map(func(o): return o.p.distance_to(q.p) if o != q else 9999.0).min()
	print("forest camps %d, nearest neighbour %.0f m, %.0f%% of the forest is over 75 m from any camp" % [wood.size(), near / wood.size(), 100.0 * gaps / tot])
	var c: Dictionary = wood[0]; var seen := {}
	for spot in [["inside", 20.0], ["80 m away", 80.0], ["120 m away", 120.0]]:
		var a := 0.0; var best := -1.0
		for i in 16:
			var q: Vector3 = c.p + Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * spot[1]; if World.I.height(q.x, q.z, q.y) < 0.5 or World.I.blocked(q.x, q.z, q.y): continue
			var m: float = E.camps.map(func(o): return o.p.distance_to(q) if o != c else 9999.0).min(); if m > best: best = m; a = i * TAU / 16
		var n := {"camp": 0, "wander": 0, "in a resting camp": 0}; var late := {"camp": 0, "wander": 0}; var t := 0.0
		while t < 45.0:
			go(c.p.x + cos(a) * spot[1], c.p.z + sin(a) * spot[1]); await wait(0.5); t += 0.5
			for e in E.units.duplicate():
				if e.is_dummy() or e.global_position.distance_to(P.global_position) > 130.0: continue
				if not seen.has(e.eid):
					var k := "camp" if e.camp >= 0 else "wander"; seen[e.eid] = 1; n[k] += 1; if t > 20.0: late[k] += 1
					if E.camps.any(func(o): return o.until > Time.get_ticks_msec() and o.p.distance_to(e.global_position) < 75.0): n["in a resting camp"] += 1
				else: e.take(1e6, 0, Vector3.ZERO, 1)
		print("%s, next camp %.0f m: %s, after the first 20 s %s" % [spot[0], best, n, late])
		check("%s it goes quiet" % spot[0], late.camp == 0 and late.wander <= 9 and n["in a resting camp"] == 0)
		var after := 0; t = 0.0
		while t < 40.0:
			await wait(0.5); t += 0.5
			for e in E.units: if not e.is_dummy() and not seen.has(e.eid): seen[e.eid] = 1; after += 1
			for e in E.units.duplicate(): if not e.is_dummy(): e.take(1e6, 0, Vector3.ZERO, 1)
		print("   the next 40 s: %d" % after); check("and stays quiet", after <= 3)
	var far := 0; seen.clear(); var q0: Vector3 = wood[3].p; for i in 40:
		go(q0.x + i * 9.0, q0.z); await wait(1.0)
		for e in E.units.duplicate(): if not e.is_dummy() and not seen.has(e.eid): seen[e.eid] = 1; far += 1
	print("a 360 m walk meets %d" % far); check("walking on still finds fights", far >= 6)
	_haste(1); await snap()

func s_beams() -> void:
	## One drop of every rarity in a row, by day, at night and from far away, then drinks and a heart.
	P.god = true; Enemies.I.paused = true; Enemies.I.clear(); var x := 6.0; var z := 322.0; go(x, z); var ids := []
	for r in 6:
		ids.append("m:" + Mods.order.filter(func(q): return Mods.get_mod(q).rar == r)[0])
	print(ids); await wait(0.5)
	var row := func(l: Array) -> void:
		Game.drops.clear(); for i in l.size(): var q := Vector3(x + [-7.0, -5.0, -3.2, 1.6, 3.6, 5.6, 7.6, 9.6][i], 0, z - 7); q.y = World.I.height(q.x, q.z, q.y) + 0.3; Game.drops.add(q, 0, [l[i]], 9000 + i); Game.drops.items[-1].v = Vector3.ZERO; Game.drops.items[-1].p = q
	for tod in [0.5, 0.0]:
		World.I.tod = tod; row.call(ids); P.yaw = 0.0; P.pitch = 0.1; await wait(0.8); await snap()
	World.I.tod = 0.5; go(x, z + 25); await wait(0.6); await snap(); go(x, z)
	row.call(["cola", "soup", "heart0", "heart1", "heart2", "heart3", "heart4", {"pot": Mods.pot_base(1, 4)}]); await wait(0.8); await snap()

func s_swim() -> void:
	## Off the beach: tread water, crawl, cast while afloat, jump out, wade back.
	P.god = true; Enemies.I.paused = true; Enemies.I.clear(); World.I.tod = 0.45; var at := Vector3.ZERO
	for r in range(300, 990, 6): for a in 48:
		var q := Vector3(cos(a * TAU / 48) * r, 0, sin(a * TAU / 48) * r); if World.I.height(q.x, q.z, q.y) < -2.5 and World.I.height(q.x + 14, q.z) < -2.5 and World.I.height(q.x, q.z - 14) < -2.5 and not World.I.blocked(q.x, q.z, q.y) and at == Vector3.ZERO: at = q
	print("deep water at ", at); P.global_position = at + Vector3.UP * 6.0; P.velocity = Vector3.ZERO; World.I.cam_pos = at; World.I.stream_props(at)
	P.yaw = 0.7; P.pitch = -0.25; await wait(0.75); await snap(); await wait(1.6); check("floats chest deep (feet at %.2f)" % P.global_position.y, P.swim and absf(P.global_position.y + 1.12) < 0.2)
	var flick := 0; var last := P.swim
	for i in 60: await get_tree().physics_frame; flick += int(P.swim != last); last = P.swim
	check("no flicker between swimming and falling", flick == 0); await snap()
	P.yaw = atan2(-at.x, -at.z); P.bot = {KEY_W: true}; await wait(0.9); check("lies flat to crawl", P.rig.crawl > 0.95 and P.rig.rotation.x < -1.2); await snap(); P.yaw += PI * 0.5; P.bot = {KEY_A: true}; await wait(0.45); await snap(); await wait(0.24); await snap(); await wait(0.24); await snap()
	var pu := Puppet.new(); get_parent().add_child(pu); var by := PackedByteArray(); by.resize(24); var w := P.global_position + Vector3(3, 0, 0)
	by.encode_float(0, w.x); by.encode_float(4, w.y); by.encode_float(8, w.z); by.encode_half(12, 6.0); by.encode_u8(20, 8); by.encode_u16(21, 100); by.encode_u8(23, 20); pu._ps(by); await wait(0.8); check("teammates are seen swimming", pu.rig.swim and pu.rig.crawl > 0.9); pu.queue_free()
	P.bot = {"fire0": true}; await wait(0.6); check("sits up to cast", P.rig.crawl < 0.2); await snap()
	P.bot = {"x": false}; P.jbuf = 0.14; var top := -9.0
	for i in 40: await get_tree().physics_frame; top = maxf(top, P.global_position.y)
	check("jumps out of the water (%.1f m)" % top, top > 1.2); go(0, 330); await wait(0.6); check("back on land stands up (%.2f, %s)" % [P.rig.float_k, P.rig.position], P.rig.float_k == 0.0 and P.rig.rotation.x == 0.0 and P.rig.position == Vector3.ZERO)

func s_greek() -> void:
	## The new logic modules in the real game: shelf, tooltips, a wild build and what it costs in frames.
	P.god = true; var m := get_parent(); m.to_title(); await wait(0.4); var u: Ui = Game.ui; u.open_museum(); await wait(2.4)
	for id in ["mu", "div10"]: u.museum._go("mod", id); await wait(0.5); await snap()
	u.museum._go("mod", "phi"); await wait(0.3); u.museum.filter = Mods.T.META; await wait(0.5); await snap()
	for id in Mods.order: if Mods.get_mod(id).type == Mods.T.META and not Mods.get_mod(id).get("sig", false): check("%s: sample build fires" % id, _fires(id))
	m.start("solo", ""); await wait(0.6); P = Game.player; P.bot = {"x": false}; P.god = true; Enemies.I.paused = true; go(0, 330); P.yaw = 0.0
	for b in [["div10", "bees"], ["div4", "dup3", "m_boom", "x4", "rocket", "nade", "fworks", "ball"], ["mu", "phi", "m_fire", "split", "big", "spark", "saw", "frost"], ["omega", "div4", "phi", "bees", "buck", "boom", "chain"]]:
		equip(0, b, {"cap": 12, "mana": 4000, "regen": 4000}); var low := 999.0; P.bot = {"fire0": true}
		for i in 40: await wait(0.05); low = minf(low, Engine.get_frames_per_second())
		print("%s: %d shots in the air, at least %d fps" % [b, Combat.I.projs.size(), low]); await snap(); P.bot = {"x": false}; await wait(1.0)

func _fires(id: String) -> bool:
	var p := Power.new({"name": "t", "rar": 0, "shuffle": false, "casts": 1, "delay": 0.1, "rech": 0.1, "mana": 900, "regen": 0, "cap": 8, "spread": 0.0, "always": "", "affix": {}}, BuildUi.sample(id)); p.other = ["fire"]
	for i in 3: p.mana = 900; if not p.cast().is_empty(): return true
	return false

func _rich() -> void:
	Game.reset_profile(); Game.gold = 500; Game.hearts = 3; Game.inv = {"nuke": 4}; Game.my_bosses = {"hermit": true}; Game.stats.time = 900.0; Game.powers[0].set_slots(["omega", "nuke"]); Game.color = 5
func _poor(bosses := 0) -> bool: return Game.gold < 40 and Game.hearts == bosses and Game.inv.is_empty() and Game.my_bosses.is_empty() and Game.powers.all(func(p): return Mods.starter_of(p.pot) >= 0) and not "nuke" in Game.powers[0].slots
func _is_rich() -> bool: return Game.gold >= 500 and Game.hearts == 3 and Game.inv == {"nuke": 4.0} or Game.inv == {"nuke": 4} and Game.my_bosses.has("hermit") and Game.powers[0].slots[0] == "omega"

func s_fps() -> void:
	## The chat line without a room: commands work, talking does not, and -fps is remembered.
	var c: ChatUi = Game.ui.chat; var say := func(t: String): c.open(); c.line.text = t; c.send()
	Game.settings.fps = false; await wait(0.5); await tap(KEY_ENTER); check("Enter opens the line alone too", Game.typing and c.visible and c.line.has_focus()); await wait(0.2); await snap()
	c.line.text = "-fps"; await tap(KEY_ENTER); await wait(0.3); check("-fps turns it on, without a word", Game.settings.fps and not Game.typing and c.log.is_empty()); await snap()
	say.call("hello?"); say.call("-ping"); say.call("-dance"); await wait(0.2); print("  ", c.log.map(func(q): return q.text)); check("three answers", c.log.size() == 3); await snap()
	Game.ui.open_build(); await wait(0.5); await snap(); Game.ui.close_all(); say.call("-FPS"); check("and off again", not Game.settings.fps); await wait(0.3); await snap()

func _begun(sec := 40.0) -> bool: var ok: bool = await _until(func(): return Game.playing and not get_parent()._busy, sec); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; await wait(0.5); return ok
func s_maps() -> void:
	## A new world on a random map, from the title: it is another one, it works, a save finds it again, and the classic one is still there.
	var m := get_parent(); var u: Ui = m.ui; var L := u.menu.lobby; m.to_title(); await wait(0.5); var old: int = Game._stamp(); var n0: int = Game.poi.nodes.size(); var dummies: int = Enemies.I.units.size()
	check("ids tell the map", Worlds.map_of("0123456789abcdef") == 0 and Worlds.map_of("roomxyz1") == 0 and Worlds.map_of("x0000002a00112233") == 42 and Worlds.map_of("x0000002a00112233a10") == 42 and Worlds.map_of("xylophones1234567") == 0 and Worlds.map_of(Worlds.new_id()) == 0 and Worlds.map_of(Worlds.new_id(true)) > 0 and Worlds.map_of(Worlds.on_map(42, PackedByteArray([1, 2, 3, 4]))) == 42)
	var w1 := Worlds.after("0123456789abcdef"); var r0 := "x0000002a00112233"; var r1 := Worlds.after(r0); check("and which world they follow (%s, %s)" % [w1, r1], w1 == "0123456789abcdefp1" and Worlds.after(w1) == "0123456789abcdefp2" and Worlds.plus_of(w1) == 1 and Worlds.plus_of(w1 + "a10") == 1 and Worlds.plus_of("0123456789abcdef") == 0 and Worlds.plus_of(r0) == 0 and Worlds.plus_of(Worlds.after(r1)) == 2 and Worlds.map_of(r1) > 0 and r1.length() == 19)
	check("only what comes after goes on", Worlds.follows(w1, "0123456789abcdef") and Worlds.follows(Worlds.after(Worlds.after(r1)), r0) and not Worlds.follows("0123456789abcdef", w1) and not Worlds.follows(w1, w1) and not Worlds.follows(w1, r0) and not Worlds.follows(w1, "") and not Worlds.follows(Worlds.new_id(), "0123456789abcdef"))
	u.menu._side("new"); await wait(0.4); check("random unless you say otherwise", L.fresh_map and Worlds.map_of(L.opts("host").new.world) > 0); u.menu._press(u.menu._hit("map0")); check("classic if you do", not L.fresh_map and Worlds.map_of(L.opts("host").new.world) == 0); u.menu._press(u.menu._hit("map1")); check("the choice", L.fresh_map); await wait(0.2); await snap(); var t := Time.get_ticks_msec(); u.menu._press(u.menu._hit("newgo")); await wait(0.6); check("the loading screen is up", u.loading.visible and not Game.playing); await snap()
	var up := await _begun(); check("a random map in %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0 - 0.5), up and not u.loading.visible); var id := Game.world; var sd: int = Geo.map; var mark: int = Game._stamp()
	check("it is another one", sd > 0 and Worlds.map_of(id) == sd and mark != old and Geo.ARENAS.map(func(a): return a.boss).slice(1, 10) != ["hermit", "oldgrowth", "headhunter", "gridlock", "innerpeace", "meltdown", "abszero", "burnrate", "bluescreen"]); print("  map ", sd, " ", Geo.ARENAS.map(func(a): return a.boss))
	check("you stand in the first town, by the dummies", P.is_on_floor() and P.global_position.distance_to(Vector3(0, P.global_position.y, 470)) < 5.0 and Enemies.I.units.size() == dummies and World.I.biome(P.global_position.x, P.global_position.z, P.global_position.y) == Geo.B.PLAINS); await wait(1.0); await snap()
	check("every camp, station and beacon is on dry land", Game.poi.nodes.values().all(func(q): return not q.d.t in ["station", "beacon"] or Geo.where(q.d.p) > 0 or q.d.p.y > 0.6) and Enemies.I.camps.size() > 60)
	for l in [1, 4, 8]:      # its bosses are where the map says, as strong as their level asks for, whoever they are
		var a: Dictionary = Geo.ARENAS[l]; go(a.p.x, a.p.y + 20.0); P.yaw = 0.0; await wait(0.8); check("level %d: %s in %s" % [l + 1, Geo.BOSS_NAME[a.boss], Geo.BIOME_NAME[a.b]], World.I.biome(a.p.x, a.p.y) == a.b and Geo.LEVEL[a.b] == l and absf(World.I.height(a.p.x, a.p.y) - a.h) < 1.5 and is_equal_approx(Boss.health(a.boss), roundf(Floors.build(l) * Floors.LANDS * Floors.BOSS)))
		var c := Vector3(a.p.x, 200.0, a.p.y); check("  and there is ground to stand on", absf(World.I.ground_ray(c, 0.0, 250.0) - World.I.height(a.p.x, a.p.y)) < 3.5); await snap()
	Game.ui.open_map(false); await wait(0.8); await snap(); Game.ui.close_all(); check("the first boss to go for is still the first", Game.next_boss().boss == "hoa")
	var g: Vector3 = Geo.REALMS[2].gate; go(g.x, g.z + 30.0); P.yaw = 0.0; P.pitch = 0.05; await wait(1.2); check("the old mine stands in The Crunch", range(8).all(func(k): return World.I.biome(g.x + cos(k * TAU / 8) * 20.0, g.z + sin(k * TAU / 8) * 20.0) == Geo.B.LAVA) and P.is_on_floor()); await snap(); P.global_position = g + Vector3(0, 3, 0); P.velocity = Vector3.ZERO
	var fell := await _until(func(): return P.is_on_floor() and Geo.where(P.global_position) == 2, 9.0); check("  you fall in and land in the cave (%s, pit at %s)" % [P.global_position.snapped(Vector3.ONE), g.snapped(Vector3.ONE)], fell); var l := Realms.lift(); P.global_position = Vector3(l.x, P.global_position.y + 0.3, l.y); check("  and come back up", await _until(func(): return P.is_on_floor() and Geo.where(P.global_position) == 0 and Geo.pit(P.global_position.x, P.global_position.z) > Geo.PIT and P.global_position.y > World.I.ground(P.global_position.x, P.global_position.z) - 2.0, 12.0)); P.global_position = Realms.entry(1) + Vector3.UP; P.velocity = Vector3.ZERO; await wait(1.0); await _until(func(): return P.is_on_floor(), 4.0); check("  the first island is up there (%s)" % P.global_position, P.is_on_floor()); P.global_position = Realms.entry(3); await wait(0.6); check("  and the sea is where it should be", P.dive); go(0, 330)
	var pad = Game.poi.pads.filter(func(q): return Vector2(q.p.x, q.p.z).distance_to(Vector2(Geo.town(Geo.B.SNOW).p)) < 700.0 and q.v > 45.0); print("  strong pads near the mountain: ", pad.size())
	Game.gold = 4242; Game.stats.time = 200.0; Game.poi.opened[Game.poi.nodes.keys().filter(func(k): return Game.poi.nodes[k].d.t == "chest")[0]] = World.I.gt; Enemies.I.apply_camps([[2, 900]]); m.to_title(); await wait(0.5); check("the title stands on the same roof", m.hero.position.y > 20.0); await snap()
	u.menu._side("saves"); await wait(0.4); await snap(); Game.new_game(0); m.start("solo", ""); check("a classic world after it", await _begun() and Geo.map == 0 and Game._stamp() == old and Game.poi.nodes.size() == n0 and Geo.ARENAS[1].boss == "hermit"); await wait(0.5); await snap()
	m.to_title(); await wait(0.4); Game.open_world(id); m.start("solo", ""); check("the save goes on where it was", await _begun() and Geo.map == sd and Game._stamp() == mark and Game.gold >= 4242); check("  with its camps and chests", Enemies.I.camp_sync().size() == 1 and Game.poi.opened.size() == 1)
	m.to_title(); await wait(0.4)
	var deaf := TCPServer.new(); deaf.listen(8090, "127.0.0.1")      # somebody is there but never answers. With nobody there some systems refuse before we have looked
	u.menu._side("host"); L.fresh_map = true; L._open_room(); var called := await _until(func(): return Net.connecting, 40.0); var map: int = Geo.map; check("a room on a random map: loading until we are in", called and u.loading.visible and not m._busy); L._open_room(); check("  asking twice changes nothing", Net.connecting and u.loading.visible and not m._busy)
	deaf.stop(); check("  no server: back at the title, which says so", await _until(func(): return not Net.connecting, 15.0) and Geo.map == map and u.in_title() and not u.loading.visible and u.menu.status_bad and not Game.playing)

func s_changes() -> void:
	## The changelog behind its button, and the language that goes round, on the title and in the settings.
	var m := get_parent(); var u: Ui = m.ui; var n: MenuUi = u.menu; u.set_lang("en"); m.to_title(); await wait(0.6); await snap(); n._press(n._hit("changes")); await wait(0.6); var c := n.changes
	check("the button opens the changelog", n.side == "changes" and c._news[0][0] == "v" and c._news.size() > 300 and c._rows.size() > c._news.size()); await snap()
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_WHEEL_DOWN; ev.pressed = true; for i in 5: n._gui_input(ev)
	await wait(0.2); check("the wheel turns its pages", c.scroll == 360.0); await snap(); c.by(1e9); await wait(0.2); check("  to the end", is_equal_approx(c.scroll, c.most - c.room)); await snap()
	var were := []; for i in 3: n._press(n._hit("lang")); await wait(0.4); were.append(Loc.lang); await snap()
	check("one button goes through the languages %s" % [were], were == ["zh", "ja", "en"] and n._hit("langen").is_empty()); n._press(n._hit("changes")); await wait(0.2); check("pressed again it closes", n.side == "")
	n._side("settings"); await wait(0.5); await snap(); n._press(n._hit("sl")); await wait(0.4); check("the same in the settings", Loc.lang == "zh" and Game.settings.lang == "zh"); await snap(); u.set_lang("en"); n._side("")

func s_newgame() -> void:
	## New game from the title, what a save remembers, and what happens when all three are in use.
	var m := get_parent(); var u: Ui = m.ui; var L := u.menu.lobby; u.set_lang("en"); m.to_title(); await wait(0.5); check("nothing saved yet: the adventure is the first stop, and the only one alone", u.menu.stops()[0][0] == "new" and u.menu.stops()[1][0] == "join"); _rich(); m.start("solo", ""); await wait(0.6); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true
	var k: Vector2i = World.I.data.props.keys()[0]; var t: String = World.I.data.props[k].keys()[0]; var was: Transform3D = World.I.prop_mm[k][t].get_instance_transform(0); var ch: int = Game.poi.nodes.keys().filter(func(i): return Game.poi.nodes[i].d.t == "chest")[0]; var shop: int = Game.poi.stock.keys()[0]
	World.I.break_prop(k.x, k.y, t, 0, 1); Game.poi.opened[ch] = World.I.gt - 40.0; Enemies.I.apply_camps([[0, 900]]); Game.drops.add(Vector3(0, 9, 330), 0, ["m:rushhour"], 9100); Game.bosses_down["hoa"] = true; Game.sigs["sprinkler"] = true; Weather.I.change(0, "gale", 77.0); World.I.tod = 0.9
	Game.dry = 72.0; Game.drops.add(Vector3(0, 9, 330), 0, ["m:spark"], 9110, false, true)
	Game.poi.stock[shop].sold |= 4; var goods := _goods(shop); await wait(1.0); m.to_title(); await wait(0.5); var id := Game.world
	check("one save on the title, and the adventure right after it", Game.worlds.saves().size() == 1 and u.menu.stops()[0][0] == "saves" and u.menu.stops()[1][0] == "new"); print("  ", u.menu.stops()[0][2], "   ", FileAccess.get_file_as_string(Game.worlds.dir + id + ".json").length() / 1024, " KB")
	Game.worlds.open(Game.worlds.dir); Game.reset_profile(); Game.world = ""; Game.load_save(); check("found again after a restart", Game.world == id and _is_rich()); u.menu._side("saves"); await wait(0.5); await snap()
	u.menu._press(u.menu._hit("sv00")); await wait(0.8); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; check("quitting and continuing keeps your things", Game.playing and _is_rich() and Game.color == 5)
	check("and the world: broken things, chests", World.I.dead_props.size() == 1 and Game.poi.opened.has(ch) and absf(World.I.gt - Game.poi.opened[ch] - 42.0) < 3.0); check("camps, bosses, signatures", Enemies.I.camp_sync().size() == 1 and Game.bosses_down.has("hoa") and Game.sigs.has("sprinkler"))
	check("a private pile and drought stay mine", Game.dry == 72.0 and Game.drops.items.any(func(o): return o.id == 9110 and o.has("mine")) and not Game.drops.shared.has(9110))
	check("shops, weather, time of day", _goods(shop) == goods and Game.poi.stock[shop].sold & 4 and Weather.I.kind[0] == "gale" and absf(World.I.tod - 0.9) < 0.02); check("and what lies on the ground", Game.drops.items.any(func(o): return o.it is String and o.it == "m:rushhour")); m.to_title(); await wait(0.4)
	u.menu._side("new"); L.level = 3; await wait(0.4); await snap(); u.menu._press(u.menu._hit("newgo")); check("ascension 3 it is", Game.asc == 3); await wait(0.8); P = Game.player; P.god = true
	check("a new game starts with nothing", Game.playing and _poor() and is_equal_approx(P.max_hp, 100.0) and Game.color == 5); check("in an untouched world", World.I.dead_props.is_empty() and Game.poi.opened.is_empty() and Enemies.I.camp_sync().is_empty() and Game.drops.items.is_empty() and Game.bosses_down.is_empty())
	check("broken things stand where they stood", World.I.prop_mm[k][t].get_instance_transform(0).is_equal_approx(was)); await wait(0.6); check("and are solid again", not World.I.prop_body.is_empty()); check("the first save is untouched", Game.worlds.saves().size() == 1 and Game.worlds.all.has(id))
	Game.stats.time = 100.0; m.to_title(); await wait(0.3); check("a second save", Game.worlds.saves().size() == 2); Game.new_game(0); m.start("solo", ""); await wait(0.4); m.to_title(); await wait(0.3); check("a few seconds are not worth a save", Game.worlds.saves().size() == 2); Game.new_game(5); m.start("solo", ""); await wait(0.4); Game.stats.time = 300.0; var third := Game.world; m.to_title(); await wait(0.3); check("three saves", Game.worlds.full())
	Game.worlds.all[third].name = "Friday night run"; Game.worlds.all[third].pals = ["Mango", "Kai", "ゆず"]; Game.worlds.all[third].code = "QWER"; Game.worlds.all[id].t -= 90000.0
	u.menu._side("saves"); L.next = 1e9; await wait(0.3); L.list = [_entry("Friday night run", "Mango", 2, false, 5, 1)]; L.list[0].code = "QWER"; await wait(0.4); await snap(); check("the open room can be rejoined", L._still_open(Game.worlds.all[third]).code == "QWER")
	u.menu._side("new"); await wait(0.4); await snap(); u.menu._press(u.menu._hit("newgo")); check("with three in use it asks which one goes", not Game.playing and Game.worlds.full()); u.menu._press(u.menu._hit("swap1")); await wait(0.3); await snap(); var gone: String = Game.worlds.saves()[1].id
	u.menu._press(u.menu._hit("newgo")); await wait(0.6); check("that one is gone, the others are not", Game.playing and not Game.worlds.all.has(gone) and Game.worlds.all.has(id) and Game.worlds.all.has(third)); Game.stats.time = 200.0; m.to_title(); await wait(0.3); check("the new one took its place", Game.worlds.full())
	var fr := Game.enter_room_world("abcd1234"); m.start("solo", ""); await wait(0.4); Game.stats.time = 90.0; Game.gold = 333; Game.save(); check("a fourth world is not saved, and says so", not fr and Game.unsaved() and Game.worlds.saves().size() == 3 and Game.ui.menu.mode == "title" or Game.unsaved()); await wait(0.4); await snap()
	u.open_pause(); await wait(0.4); await snap(); u.menu._side("keep"); await wait(0.4); await snap(); gone = Game.worlds.saves()[2].id; u.menu._press(u.menu._hit("sv20")); await wait(0.4); check("until you give it a place", not Game.unsaved() and Game.worlds.all.abcd1234.kept and not Game.worlds.all.has(gone)); await snap(); m.to_title(); await wait(0.4)
	check("coming back to it", Game.enter_room_world("abcd1234") and Game.gold == 333); u.menu._side("saves"); await wait(0.3); u.menu._press(u.menu._hit("sv01")); await wait(0.4); check("open as a room: level fixed", L.from == "abcd1234" and u.menu.side == "host" and L.opts("host").new.world == "abcd1234"); await snap()
	u.menu._side("saves"); await wait(0.3); u.menu._press(u.menu._hit("svx0")); await wait(0.2); check("erasing asks first", Game.worlds.all.has("abcd1234")); u.menu._press(u.menu._hit("svx0")); await wait(0.2); check("then does it", not Game.worlds.all.has("abcd1234") and not FileAccess.file_exists(Game.worlds.dir + "abcd1234.json"))
	for i in 9: Game.enter_room_world("visit%04d" % i); Game.playing = true; Game.save(); Game.playing = false
	check("only the latest visits are kept", Game.worlds.all.size() == 2 + Worlds.VISITS)
	# strangers, sleeping hosts and a slow connection
	for q in Game.worlds.all.keys(): Game.worlds.erase(q)
	_rich(); Game.world = "feedbeef"; m.start("solo", ""); await wait(0.4); P = Game.player; P.god = true; Enemies.I.paused = true; Game.bosses_down["oldgrowth"] = true; Game.poi.opened[ch] = World.I.gt - 40.0; Game.save(); var evil := {"tod": 0.5, "bosses": {}, "sigs": {"omega": true}, "props": [], "opened": {}, "wx": [], "camps": [], "shops": {}}
	Net._run(3, "world", [evil]); check("a stranger cannot change the world", Game.bosses_down.size() == 2 and not Game.sigs.has("omega")); m.to_title(); await wait(0.3); var w0: String = Game.worlds.all.feedbeef.w
	Net.online = true; Net.is_host = false; Net.host_id = 2; Net.my_id = 3; Net.world = "feedbeef"; check("coming back as a guest", Game.enter_room_world("feedbeef")); m._begin(); P = Game.player; P.god = true; Game.save(); check("until the host speaks, the save keeps its world", Game.worlds.all.feedbeef.w == w0 and Game.bosses_down.size() == 1)
	Net.host_id = 4; Net.host_changed.emit(); check("another host takes over: we wait for that one", Game._host == 4 and Game._wait); Net.host_id = 2; Net.host_changed.emit(); Net._run(3, "world", [evil]); Net._run(2, "world", [{"tod": NAN, "bosses": {}}]); check("only the host, and only sense", Game._wait); Net.is_host = true; Net.host_id = 3; Net.host_changed.emit(); check("the host never spoke: our own world is back", Game.bosses_down.size() == 2 and Game.poi.opened.has(ch)); Net._run(2, "world", [evil]); check("the first host wakes up late: once", not Game.bosses_down.has("oldgrowth")); evil.bosses = {"hoa": true}; Net._run(2, "world", [evil]); check("and only once", not Game.bosses_down.has("hoa"))
	Game.save(); check("the card still knows what you did", "hermit" in Game.worlds.all.feedbeef.bosses); Net.online = false; Net._drop("x"); check("connection lost: you are number one again", P.pid == Net.my_id); m.to_title(); await wait(0.3); Game.open_world("feedbeef"); m.start("solo", ""); await wait(0.3); check("an older copy does not undo your bosses", Game.bosses_down.has("hermit")); m.to_title(); await wait(0.3)
	Worlds.stale = true; var tm: float = Game.worlds.all.feedbeef.t; Game.worlds.put("feedbeef", {"t": 5.0}); Worlds.stale = false; Game.worlds.open(Game.worlds.dir); check("an old tab writes nothing", absf(Game.worlds.all.feedbeef.t - tm) < 1.0)
	var old: Dictionary = JSON.parse_string(Game._pack()); old.stats.time = 4000.0; var W := Worlds.new(); W.open("user://test_import/"); for q in W.all.keys(): W.erase(q)
	W.import(old, {"ABCD": {"t": 50.0, "p": old}, "EFGH": {"t": 90.0, "p": old}, "IJKL": {"t": 70.0, "p": old}}); check("games from before become saves", W.saves().size() == 3 and W.saves()[0].name == "" and W.saves()[1].name == "EFGH")

func s_rhost() -> void:
	## Hosts through the menu's own path and waits for s_rjoin to come, go and come back.
	Game.color = 9; Game.look = Look.fix([5, 4, 2, 1, 2, 3, 4, 5, 6, 1]); DirAccess.remove_absolute(code_file()); _rich(); Game.color = 9; var m := get_parent(); m.to_title(); await wait(0.3); m.start("host", ""); while not Game.playing: await wait(0.1)
	Game.player.god = true; check("the host starts from nothing", _poor() and Game.bosses_down.is_empty()); var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close()
	var seen := 0; var here := false; var t := 0.0; var worn := []; var changed := false
	while t < 30.0 and not (seen == 2 and not here):
		await wait(0.1); t += 0.1
		if not Game.puppets.is_empty(): worn = Game.puppets.values()[0].look; changed = changed or (worn.size() > 0 and worn[0] == 10)
		if Game.puppets.is_empty() == here: here = not here; seen += int(here)
	check("the friend came twice", seen == 2); print("  ", Game.ui.chat.log.map(func(q): return q.text)); check("chat arrives, commands do not", Game.ui.chat.log.filter(func(q): return q.name != "").map(func(q): return q.text) == ["hello from the lake", "-_- 你好"]); check("comings and goings are in the feed", Game.ui.chat.log.filter(func(q): return q.name == "").size() == 4); check("a change of clothes shows at once", changed); m.to_title(); await wait(0.3)

func s_rjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var code := FileAccess.get_file_as_string(code_file()); _rich(); var m := get_parent(); m.start("join", code); while not Game.playing: await wait(0.1)
	Game.player.god = true; await wait(0.8); check("the friend starts from nothing", _poor() and Net.room == code and Game.world == Net.world); await snap()
	var c: ChatUi = Game.ui.chat; check("sees what the host wears", Game.puppets.size() == 1 and Game.puppets.values()[0].look == [5, 4, 2, 1, 2, 3, 4, 5, 6, 1] and Game.puppets.values()[0].color == 9 and Net.peers.values()[0].color == 9)
	await tap(KEY_ENTER); check("Enter opens the chat", Game.typing and c.line.has_focus() and not Game.player.has_control()); c.line.text = "hello from the lake"; await wait(0.2); await snap(); await tap(KEY_ENTER); await wait(0.4)
	check("Enter sends it and gives control back", not Game.typing and c.log.size() == 1 and c.log[0].text == "hello from the lake"); c.open(); c.line.text = "-_- 你好"; c.send(); c.open(); c.line.text = "-Ping"; c.send(); await wait(0.4); c.open(); c.line.text = "-dance"; c.send(); await wait(0.2)
	print("  ", c.log.map(func(q): return q.text)); check("-ping answers, only here", c.log.size() == 4 and c.log[2].text == "Ping: %d ms to the room server" % Net.ping_ms and c.log[3].text.contains("-dance")); await snap()
	for q in 3: Game.toast("Pickup %d" % q, Kit.SUN)
	c.note(Loc.f("{0} is down! Hold F to help", ["Mango"]), Kit.RED); await wait(0.5); await snap(); await tap(KEY_TAB); check("Tab pauses", Game.ui.menu.visible and Game.ui.menu.mode == "pause"); await wait(0.4); await snap(); await tap(KEY_TAB); check("Tab goes back", not Game.ui.menu.visible and not Game.ui_open)
	Game.color = 10; Game.look = Look.fix([10, 0, 6]); Game.ui.on_color.call(); await wait(0.4)
	Game.add_mod("laser", 2, true); Game.gold = 66; m.to_title(); await wait(0.8)
	m.start("join", code); while not Game.playing: await wait(0.1)
	await wait(0.5); check("rejoining gives the room's things back", Game.inv.get("laser", 0) == 2 and Game.gold >= 66 and not Game.inv.has("nuke")); await snap(); m.to_title(); await wait(0.4)
	m.start("host", ""); while not Game.playing: await wait(0.1)
	await wait(0.3); check("a different room starts from nothing", not Game.inv.has("laser") and _poor()); m.to_title()

func _goods(id: int) -> String: return str(Game.poi.stock[id].list.filter(func(e): return not Game.HEARTS.has(e.it)).map(func(e): return [e.it, e.price]))      # the heart costs everyone something else
func _sold(id: int) -> Array: return range(Loot.SHELF).filter(func(k): return not Game.poi.stock[id].list[k].s.visible)
func _until(ok: Callable, s := 12.0) -> bool:
	while s > 0.0 and not ok.call(): await wait(0.1); s -= 0.1
	return ok.call()
func s_shelf() -> void:
	## Everything on a shelf explains itself: the card of the bag, in the colour of its rarity, with the price under it.
	Enemies.I.paused = true; P.god = true; Game.gold = 200; World.I.tod = 0.45; var poi := Game.poi; var id: int = poi.stock.keys().filter(func(k): return Geo.LEVEL[poi.stock[k].d.b] >= 4)[0]; var ui: ShopUi = Game.ui.hud.shop; var ok := true; var fits := true; _fell(10)
	poi._shelve(id, 11, 0.0, 0); for k in Loot.SHELF:
		await _at_shop(id, k); var e: Dictionary = poi.stock[id].list[k]; ok = ok and ui.visible and ui.modulate.a > 0.9 and is_same(ui.spot, e) and e.name.text == poi.it_name(e.it) and e.name.modulate == Drops.rarity(e.it).lightened(0.15); fits = fits and Rect2(Vector2.ZERO, ui.size).encloses(Rect2(ui.card.position, ui.card.size + Vector2(0, 58))); await snap()
	check("every thing on the shelf has its card and its name in the colour of its rarity", ok); seen("and the card and price fit on the screen", fits)
	poi._shelve(id, 12, 0.0, 1 << 6); await _at_shop(id, 6); check("what is sold has none", poi.stock[id].list[6].name.text == "" and not is_same(ui.spot, poi.stock[id].list[6])); Game.ui.open_build(); await wait(0.3); check("and an open window hides it", not ui.visible); Game.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _first_shop() -> int: return Game.poi.stock.keys().filter(func(k): return Geo.LEVEL[Game.poi.stock[k].d.b] == 0)[0]      # the one that is open from the start
func _fell(n: int) -> void:
	Game.bosses_down = {}; for a in Geo.ARENAS.slice(0, n): Game.bosses_down[a.boss] = true
func s_shoplock() -> void:
	## Every boss opens the shop of the next level. Until then nobody buys or restocks anything there.
	Enemies.I.paused = true; P.god = true; World.I.tod = 0.45; Game.gold = 100000; var poi := Game.poi; var by := {}; for id in poi.stock: by[Geo.LEVEL[poi.stock[id].d.b]] = id
	var open := func() -> Array: var l := by.keys().filter(func(l): return poi.shut(by[l]) == 0); l.sort(); return l
	check("a shop at every level", by.size() == Geo.MAIN); var ok := true; for n in Geo.ARENAS.size(): _fell(n); ok = ok and open.call() == range(n + 1)
	check("every boss opens the next one", ok); _fell(0); Game.bosses_down["claude"] = true; Game.bosses_down["terms"] = true; check("the hidden ones do not count", open.call() == [0]); _fell(0); await wait(0.1)
	var id: int = by[1]; var s: Dictionary = poi.stock[id]; var g := Game.gold; var goods := _goods(id)
	for k in [0, 5, Loot.SHELF]: await _at_shop(id, k); check("shut: %s" % poi.near.get("text", "none"), poi.near.get("shut", -1) == id and poi.near.text == "Opens after one more boss" and not Game.ui.hud.shop.visible); poi.use()
	await snap(); poi._buy(id, 0); check("nothing is sold", Game.gold == g and s.sold == 0 and _goods(id) == goods); check("only outlines, and a sign", s.lock.text == "Opens after one more boss" and s.list.all(func(e): return e.l.text == "" and e.name.text == "" and e.s.visible and e.s.modulate != Color.WHITE))
	Game.bosses_down = {}; await _at_shop(by[3], 2); check("further on it takes more", poi.near.get("text", "") == "Opens after 3 more bosses"); var can: Dictionary = poi.stock[id].cans[0]; P.global_position = can.p + Basis(Vector3.UP, s.d.yaw) * Vector3(0, 0.3, 0.9); await wait(0.4); check("the drink machine is on", is_same(poi.near.get("buy"), can))
	var told := []; Game.toast_added.connect(func(t, _c, _i, _s): told.append(t)); go(0, 330); await _kill("oldgrowth"); check("a boss of another level falls: the next shop opens, no other", open.call() == [0, 1]); check("and everybody hears of it", await _until(func(): return told.has("Now open: " + s.d.n), 9.0))
	Game.gold = 100000; Game.owed = 0; await _at_shop(id, 0); var e: Dictionary = s.list[0]; check("the same goods, with a price", _goods(id) == goods and s.lock.text == "" and e.l.text == Kit.num(e.price) and e.s.modulate == Color.WHITE and is_same(poi.near.get("buy"), e)); await snap(); g = Game.gold; poi.use(); check("sold", s.sold == 1 and Game.gold == g - e.price)
	_fell(0); Floors.put([1, [], ""]); check("in the endless waves they are all open", open.call().size() == by.size()); Floors.clear()

func s_vending() -> void:
	## The drink machine beside every shop: there is room for it in every town, it sells what you stand in front of, and it never runs out.
	Enemies.I.paused = true; P.god = true; World.I.tod = 0.45; var poi := Game.poi; var ui: ShopUi = Game.ui.hud.shop; var space := World.I.get_world_3d().direct_space_state
	check("a machine for every shop, with every drink", poi.stock.size() == Geo.TOWNS.size() + 1 and poi.stock.values().all(func(s): return s.cans.map(func(e): return e.it) == Game.DRINK_KEYS))
	check("and no drinks on the shelves", poi.stock.values().all(func(s): return s.list.all(func(e): return not e.it is String or not Game.DRINKS.has(e.it))))
	for id in poi.stock:
		var s: Dictionary = poi.stock[id]; var bas := Basis(Vector3.UP, s.d.yaw); var at: Vector3 = Transform3D(bas, s.d.p) * Geo.CANS; var bad := []; P.global_position = at + bas * Vector3(0, 0.4, 2.0); P.yaw = s.d.yaw; P.pitch = -0.1; World.I.stream_props(at); await wait(0.5)
		var q := PhysicsShapeQueryParameters3D.new(); var x := BoxShape3D.new(); q.shape = x; q.collision_mask = 1
		x.size = Vector3(4.3, 2.0, 1.0); q.transform = Transform3D(bas, at + Vector3.UP * 1.6); for h in space.intersect_shape(q): if not h.collider.position.is_equal_approx(at): bad.append(["inside it", h.collider])
		x.size = Vector3(4.3, 1.4, 1.6); q.transform = Transform3D(bas, at + bas * Vector3(0, 1.3, 1.4)); for h in space.intersect_shape(q): bad.append(["in front of it", h.collider])
		for k in [-2.1, 0.0, 2.1]: for z in [0.0, 1.5]: var c := at + bas * Vector3(k, 0, z); if absf(World.I.ground(c.x, c.z) - at.y) > 0.3: bad.append(["ground", snappedf(World.I.ground(c.x, c.z) - at.y, 0.01)])
		check("%s: %s" % [s.d.n, "room for it" if bad.is_empty() else str(bad)], bad.is_empty()); await snap()
	var s: Dictionary = poi.stock[poi.stock.keys()[0]]; var ok := true; var fits := true; var price := Pois.drink_price(); Game.gold = price * 10; for k in Game.drinks: Game.drinks[k] = 0
	for e in s.cans:
		P.global_position = e.p + Basis(Vector3.UP, s.d.yaw) * Vector3(0, 0.3, 0.9); P.yaw = s.d.yaw; P.pitch = -0.1; await wait(0.4)
		ok = ok and is_same(poi.near.get("buy"), e) and int(poi.near.cost) == price and ui.visible and is_same(ui.spot, e); fits = fits and Rect2(Vector2.ZERO, ui.size).encloses(Rect2(ui.card.position, ui.card.size + Vector2(0, 58))); await snap()
		poi.use(); poi.use(); ok = ok and Game.drinks[e.it] == 2
	check("you get what you stand in front of, as often as you like", ok); check("and pay for each (%d left)" % Game.gold, Game.gold == price * 2); seen("the card and the price fit on the screen", fits)
	Game.gold = price - 1; poi.use(); check("no coins, no drink", Game.gold == price - 1 and Game.drinks[Game.DRINK_KEYS[-1]] == 2)
	var n := Floors.n; Floors.n = 11; check("it grows with the waves (%d)" % Pois.drink_price(), Pois.drink_price() == price * 4); Floors.n = n

func _at_shop(id: int, k: int) -> void:
	var s: Dictionary = Game.poi.stock[id]; var at: Vector3 = s.list[k].p if k < Loot.SHELF else s.rp; P.global_position = at + Vector3(0, 0.3, 1.2).rotated(Vector3.UP, s.d.yaw); P.yaw = s.d.yaw; P.pitch = -0.15; await wait(0.4)

func _kill(id: String, d := 20.0) -> void:
	Enemies.I.spawn("boss:" + id, P.global_position + Vector3(0, 0, -d), 0.0); await wait(0.5); Game.boss.take(1e9, 0, Vector3.ZERO, P.pid); await _see_off(); await wait(0.5)
func _hear_out(b: Boss) -> void:
	## Whoever has something to say first is asked to get on with it.
	for i in 60: if b is Persona and is_instance_valid(b) and (b.safe() or b.human() and not b.met): b.hurry(); await wait(0.1)
func _see_off(by := 0) -> void:
	## One blow never does more than end a phase, and some have something to say in between.
	while Game.boss and not Game.boss is Lady:
		var b: Boss = Game.boss; if b is Persona: b.hurry()
		# High Endless waves have more than a billion HP. Each hit still stops at the next phase.
		if not (b is Persona and b.safe()): b.take(maxf(1e9, b.maxhp), 0, Vector3.ZERO, by if by else P.pid)
		await wait(0.1)
func _lying(id: String) -> Array: return Game.drops.items.filter(func(o): return str(o.it) == "m:" + str(BossDB.B[id].sig))

func s_deephost() -> void:
	## Pairs with s_deepjoin: the host stays at home while a friend dives, wakes the boss down there and fights it.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; go(0, 330); Game.fog.reveal(0, 900, 100, 90.0); var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); var pu: Puppet = Game.puppets.values()[0]
	check("the friend is in the sea, here too", await _until(func(): return Geo.where(pu.global_position) == 3)); check("and clears the fog for both", await _until(func(): return Game.fog.knows(pu.global_position) and Geo.where(pu.global_position) == 3)); check("  as on their way before", Game.fog.known(0, -900, 100)); check("monsters turn up around them", await _until(func(): return Enemies.I.units.any(func(e): return Geo.where(e.position) == 3 and not e.boss), 15.0))
	check("the friend wakes the boss", await _until(func(): return Game.boss != null, 15.0)); var h: float = Game.boss.hp; check("and hurts it", await _until(func(): return Game.boss != null and Game.boss.hp < h - 50.0, 12.0)); print("  ", h, " -> ", Game.boss.hp if Game.boss else 0.0); print("  fps ", Engine.get_frames_per_second(), "  kB/s out ", Net.bytes_out / 1024)
	check("the copy of the friend shows here", await _until(func(): return not Sigs.I.decoys.is_empty(), 6.0))
	await wait(3.0); await _see_off(); await wait(0.6); check("beaten for both", Game.bosses_down.has("deepfake")); check("the friend leaves", await _until(func(): return Game.puppets.is_empty(), 25.0))

func s_deepjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await wait(0.6); check("knows what the host has seen", Game.fog.known(0, 900, 100) and not Game.fog.known(0, 900, -500)); Game.fog.reveal(0, -900, 100, 90.0); Net.send_all("fog", [Game.fog.pages()]); _realm(3, Vector3(-60, 10, 74)); await wait(0.5); check("dives", P.swim); check("sees monsters down there", await _until(func(): return Enemies.I.units.any(func(e): return Geo.where(e.position) == 3), 15.0)); await snap()
	var a: Vector2 = Geo.HIDDEN[2].at; _realm(3, Vector3(a.x, 6.0, a.y + 24)); await wait(0.5); for n in Game.poi.nodes: if Game.poi.nodes[n].d.get("boss", "") == "deepfake": Net.to_host("summon", [n])
	check("the boss answers", await _until(func(): return Game.boss != null, 10.0)); await wait(1.5); equip(0, ["decoy", "x2", "spark", "pulse", "rocket"], {"rech": 0.2}); P.bot = {"fire0": true}; var here := P.global_position
	for i in 60:
		for k in 6:      # nothing holds a diver, so the recoil would carry them out of range, and the camera with them: hold still and aim all the time
			P.velocity = Vector3.ZERO; P.global_position = here
			if Game.boss: face(Game.boss.center())
			await get_tree().physics_frame
		if i in [18, 40]: await snap()
		if i % 12 == 0 and Game.boss: print("  hpf ", snappedf(Game.boss.hpf, 0.001), " at ", snappedf(P.global_position.distance_to(Game.boss.position), 0.1), " m, shots ", Combat.I.projs.size(), " mana ", int(Game.powers[0].mana))
	P.bot = {"x": false}; check("it has lost health here too", Game.boss == null or Game.boss.hpf < 0.999); check("beaten for both", await _until(func(): return Game.bosses_down.has("deepfake"), 20.0)); await wait(1.2); check("a perk for whoever fought", Game.owed > 0 or Game.ui.over.visible); await snap(); print("  fps ", Engine.get_frames_per_second()); get_parent().to_title(); await wait(0.5)

func s_worldhost() -> void:
	## Pairs with s_worldjoin: a solo save opened as a room, played together, and then reopened by the friend.
	DirAccess.remove_absolute(code_file()); DirAccess.remove_absolute(code_file() + "2"); var m := get_parent(); var u: Ui = m.ui; var L := u.menu.lobby; Game.new_game(4); m.start("solo", ""); await wait(0.5); P = Game.player; Enemies.I.paused = true; Game.stats.time = 500.0; Game.gold = 777; Game.add_mod("nuke", 1, true); Game.my_bosses = {"hoa": true}; Game.bosses_down = {"hoa": true, "hermit": true}; var id := Game.world; m.to_title(); await wait(0.3)
	u.menu._side("saves"); await wait(0.2); u.menu._press(u.menu._hit("sv01")); await wait(0.2); L.room_in.text = "Our world"; L._open_room(); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); check("a solo save as a room, with everything in it", Net.online and Net.world == id and Game.gold == 777 and Game.inv.has("nuke") and Game.asc == 4 and Game.bosses_down.size() == 2)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); check("and goes", await _until(func(): return Game.puppets.is_empty(), 25.0)); m.to_title(); await wait(0.4)
	var d: Dictionary = Game.worlds.all[id]; check("the save knows its room and friends", d.name == "Our world" and d.pals.size() == 1 and d.kept)
	check("the friend opens it instead", await _until(func(): return FileAccess.file_exists(code_file() + "2"), 15.0)); await wait(0.3); u.go("join", FileAccess.get_file_as_string(code_file() + "2")); check("joining works", await _until(func(): return Game.playing)); P = Game.player; P.god = true; P.bot = {"x": false}; await wait(0.8)
	check("my things are still here (%d coins)" % Game.gold, Game.world == id and Game.inv.has("nuke") and not Net.is_host); check("and for the bosses that fell without me what they would have brought", Game.made_up.size() == 2 and Game.made_up.has("oldgrowth") and Game.owed == 2 and Game.gold == 777 + Loot.kit_size(2, false).gold); check("the world went on without me", Game.bosses_down.has("oldgrowth") and Game.bosses_down.size() == 3); await snap(); m.to_title(); await wait(0.3); check("one save, not two", Game.worlds.saves().size() == 1)

func s_worldjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); var u: Ui = m.ui; var L := u.menu.lobby; u.go("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await wait(0.8); var id := Game.world; check("the friend starts in it with what the two bosses down would have brought", id == Net.world and Game.asc == 4 and Game.bosses_down.size() == 2 and Game.made_up.size() == 2 and Game.owed == 2 and Game.my_bosses.is_empty() and Game.hearts == 2 and Game.gold == Loot.kit_size(2, true).gold and Game.pots.size() == Loot.kit_size(2, true).cores and Game.bag_used() == Loot.kit_size(2, true).cores + Loot.kit_size(2, true).mods)
	var pw: Power = Game.powers[0]; pw.set_pot(Mods.pot_base(6, 3)); pw.set_slots(["dmg", "fire", "fire", "fire", "fire", "fire"]); Game.touch(); await wait(0.3); var me := Game.powers.map(func(p): return {"pot": p.pot, "slots": p.slots, "grow": {}})
	var hs := Game.strength(Game.peer_powers.get(Net.host_id, []), Game.peer_perks.get(Net.host_id, []), 0); var raw := Game.strength(me, Game.perks, Game._hundreds()); var now: float = Game.powers.reduce(func(a, p): return a + p.sustained().dmg, 0.0)
	check("built far beyond the host, and still under four fifths of them (%d per second, %d as built, the host %d)" % [now, raw, hs], hs > 0.0 and raw > hs and now <= Game.LATE_CAP * hs * 1.01 and Game.late < 1.0); Game.stats.time = 90.0; Game.gold = 55; Game.add_mod("laser", 1, true); await wait(0.3); m.to_title(); await wait(0.6)
	check("saved here too", Game.worlds.saves().size() == 1 and Game.worlds.saves()[0].name == "Our world"); u.menu._side("saves"); await wait(0.4); await snap(); u.menu._press(u.menu._hit("sv00")); await wait(0.6); P = Game.player; P.god = true; Enemies.I.paused = true; check("goes on alone", Game.playing and not Net.online and Game.gold == 55 and Game.asc == 4 and Game.bosses_down.size() == 2)
	Game.bosses_down["oldgrowth"] = true; m.to_title(); await wait(0.4); u.menu._side("saves"); await wait(0.2); u.menu._press(u.menu._hit("sv01")); await wait(0.2); check("the room keeps its name", L.room_in.text == "Our world"); L._open_room(); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; check("the friend can open it as well", Net.is_host and Game.inv.has("laser") and Net.world == id); var f := FileAccess.open(code_file() + "2", FileAccess.WRITE); f.store_string(Net.room); f.close()
	check("the first player comes back", await _until(func(): return not Game.puppets.is_empty(), 20.0)); await _until(func(): return Game.puppets.is_empty(), 20.0)

func s_onesig() -> void:
	## One perk for each boss, one signature for each world.
	P.god = true; Enemies.I.paused = true; Game.reset_profile(); Game.drops.clear(); var sig: String = BossDB.B.hermit.sig; var far := 60.0; Loot.sig_chance = 1.0
	await _kill("hermit", far); check("first kill: a perk and the signature", Game.owed == 1 and _lying("hermit").size() == 1); var n := Game.drops.items.size()
	await _kill("hermit", far); check("second kill while it lies there: no perk, no copy, and what the dice say", Game.owed == 1 and _lying("hermit").size() == 1 and Game.drops.items.size() <= n + 3)
	for o in Game.drops.items: o.t = 239.9
	await wait(0.4); check("other things vanish, the signature waits", Game.drops.items.size() == 1 and _lying("hermit").size() == 1)
	P.global_position = _lying("hermit")[0].p + Vector3.UP * 0.2; await wait(1.0); check("picked up", Game.inv.get(sig, 0) == 1 and Game.sigs.has(sig)); await _kill("hermit", far); check("taken: later kills never drop it", _lying("hermit").is_empty() and Game.drops.items.size() <= 3)
	Game.save(); Game.reset_profile(); check("a new game has them all again", Game.sig_left("hermit")); Game.open_world(Game.world); check("a saved game remembers", not Game.sig_left("hermit") and Game.my_bosses.has("hermit"))
	var at := -1; for q in Game.poi.nodes: if Game.poi.nodes[q].d.get("boss", "") == "hermit": at = q
	Game.boss = null; Enemies.I.boss = null; Game.poi._on_summon(1, [at]); await wait(0.3); check("a beaten boss does not come back", Game.boss == null and Game.poi._prompt(at, Game.poi.nodes[at].d).contains("will not come back"))
	Game.bosses_down.erase("hermit"); check("one that is not beaten can be called", Game.poi._prompt(at, Game.poi.nodes[at].d).contains("Challenge")); Game.bosses_down["hermit"] = true
	Game.remove_mod(sig); Game.throw_item("m:" + sig); check("thrown away it is still the only one", not Game.sig_left("hermit") and _lying("hermit").size() == 1); Game.drops.clear(); check("giving it away cannot roll it again", not Game.sig_left("hermit"))
	var d: Dictionary = JSON.parse_string(Game._pack()); d.erase("sigs"); d.inv = {sig: 1}; Game._unpack(JSON.stringify(d)); check("an old save keeps what it owns, the rest can drop", not Game.sig_left("hermit") and Game.sig_left("oldgrowth")); Game.reset_profile(); Game.save()
	var got := 0; Loot.sig_chance = 0.05
	for i in 12: await _kill("hermit", far); got += _lying("hermit").size(); Game.drops.clear()
	check("a signature is rare (%d of 12)" % got, got < 5); Game.reset_profile(); Game.save()

func _pals(n: int) -> Array:
	## Friends who only stand around, in a half circle ahead.
	var out := []
	for i in n:
		var q := Puppet.new(); q.pid = 90 + i; q.pname = ["Mango", "Pixel", "小橘", "Noodle", "Biscuit"][i]; q.color = i * 2 + 1; q.look = Look.fix([i * 3 % 11, i * 5 % 12, (i * 4 + 1) % 14, i * 3 % 10, i * 7 % 10, i % 6, i * 5 % 12, i, i % 8]); get_parent().add_child(q); Game.puppets[q.pid] = q
		q.position = P.global_position + Vector3.FORWARD.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.5) * 7.0; q.position.y = World.I.height(q.position.x, q.position.z) + 0.05; q.tp = q.position; q.got = true; q.visible = true; q.age = -1e4; out.append(q)
	return out

func s_photo() -> void:
	## After a boss there is a picture of everybody, and taking it stops nobody.
	var I := Photo.I; var a: AlbumUi = Game.ui.album; Enemies.I.paused = true; Enemies.I.clear(); go(0, 330); P.god = true; Game.stats.time = 900.0; await wait(0.4)
	await tap(Game.KEYS.photo[0]); check("no photo, nothing to open", not Game.ui_open and I.all.is_empty())
	var l := _pals(3); l[1].down = true; l[2].position += Vector3(400, 0, 0); l[2].tp = l[2].position; await _kill("hermit", 24.0); var was := P.global_position; P.bot = {Game.KEYS.back[0]: true}; var free := true; var n := 0
	while I.t < 0.0 and n < 80: await wait(0.05); n += 1; free = free and P.has_control() and not Game.ui_open
	check("a photo after %.1f s, and everybody kept their controls (%.0f m)" % [n * 0.05 + 0.5, P.global_position.distance_to(was)], I.all.size() == 1 and free and P.global_position.distance_to(was) > 5.0); P.bot = {"x": false}
	check("on it: whoever was there, not who is far away %s" % [I.all[0].who], I.all[0].who.size() == 3 and "Mango" in I.all[0].who and "Pixel" in I.all[0].who); check("the real ones are back in the picture", l[0].find_children("*", "VisualInstance3D", true, false).all(func(v): return v.layers != Photo.HIDDEN))
	await wait(1.6); check("the print is at the edge and the game goes on", I.showing() and not Game.ui_open and not get_tree().paused); await snap(); seen("it is a real picture", I.all[0].jpg.size() > 50000)
	P.down = true; await wait(0.1); check("whoever is down sees no print", not I.visible); P.down = false; Game.ui.open_build(); var t := I.t; await wait(0.5); check("it waits behind an open page", not I.visible and I.t == t); Game.ui.close_all(); await wait(0.2); check("and is there again", I.visible)
	await wait(Photo.STAYS); check("it leaves by itself", not I.visible and I.t < 0.0)
	await _kill("oldgrowth", 30.0); await wait(3.2); check("the next boss, the next photo", I.all.size() == 2 and I.showing())
	await wait(Photo.STAYS); await tap(Game.KEYS.photo[0]); await wait(0.6); check("without a print the key opens all of them", a.visible and Game.ui_open and a.at == 1); await snap()
	await tap(KEY_A); check("one back", a.at == 0); await tap(KEY_ESCAPE); await wait(0.3); check("Esc goes back to the game", not a.visible and not Game.ui_open)
	Game.ui.open_pause(true); await wait(0.3); check("the pause menu has them", Game.ui.menu.stops().any(func(q): return q[0] == "album")); await snap(); Game.ui.open_album(); await wait(0.2); Game.ui.close_album(); await wait(0.2); check("and gets you back", Game.ui.menu.visible and Game.ui_open and not a.visible); Game.ui.close_all()
	for q in l: Game.puppets.erase(q.pid); q.queue_free()

func s_bosshost() -> void:
	## Pairs with s_bossjoin.
	Loot.sig_chance = 1.0
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); await _kill("hermit", 60.0); check("alone: perk and signature", Game.owed == 1 and _lying("hermit").size() == 1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty()))
	await wait(3.0); await _kill("hermit", 60.0); check("again: nothing new for the host, no second signature", Game.owed == 1 and _lying("hermit").size() == 1 and Game.sigs.has(BossDB.B.hermit.sig))
	var b := Enemies.I.spawn("boss:oldgrowth", P.global_position + Vector3(0, 0, -60), 0.0)
	await wait(0.5); b.take(1.0, 0, Vector3.ZERO, Game.puppets.keys()[0]); for i in 60: if Game.boss: await wait(0.5); if Game.boss and not (Game.boss is Persona and Game.boss.safe()): Game.boss.take(1e9, 0, Vector3.ZERO, P.pid)
	await wait(0.5)      # he has something to say first
	check("another boss: another perk, and only my own signature", Game.owed == 2 and _lying("oldgrowth").size() == 1)
	check("and both of us are on the photo", await _until(func(): return not Photo.I.all.is_empty() and Photo.I.all[-1].who.size() == 2))
	check("the friend leaves", await _until(func(): return Game.puppets.is_empty()))

func s_bossjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; var sig: String = BossDB.B.hermit.sig; check("what happened before is made up for: its perk, to choose", await _until(func(): return Game.made_up.has("hermit")) and Game.owed == 1)
	check("the host's signature is nowhere to be seen", _lying("hermit").is_empty() and Game.inv.get(sig, 0) == 0 and Game.sig_left("hermit")); go(0, 330)
	check("the next boss pays a perk", await _until(func(): return Game.owed == 2, 45.0)); await wait(0.3); check("and the one made up for nothing more when it falls again", Game.owed == 2 and Game.bosses_down.has("oldgrowth")); check("sees only their own signature, none for just standing near the hermit", _lying("oldgrowth").size() == 1 and _lying("hermit").is_empty()); check("and both are on the photo", await _until(func(): return not Photo.I.all.is_empty() and Photo.I.all[-1].who.size() == 2)); get_parent().to_title(); await wait(0.5)

func s_modelhost() -> void:
	## Pairs with s_modeljoin: a friend who was far away when a boss was called comes and shoots at it, and at somebody of the cast after that.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.owed = 0; Enemies.I.paused = true; go(0, 330); _signal(Net.room); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); await _awaits("far")
	var at := P.global_position + Vector3(0, 0, -30); Enemies.I.spawn("boss:hoa", at, 0.0); _signal("called"); await _awaits("seen"); await _see_off(); await wait(0.5); var b: Boss = Enemies.I.spawn("boss:margot", at, 0.0); await wait(0.5); await _hear_out(b); b.act_cd = 99.0; _signal("out"); await _awaits("bye")

func s_modeljoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.owed = 0; go(0, -330); await wait(0.5); _signal("far"); await _awaits("called")
	check("called while we were far away", await _until(func(): return is_instance_valid(Game.boss), 10.0) and Game.boss.position.distance_to(P.global_position) > 300.0); await wait(3.0); var b: Boss = Game.boss; go(b.position.x, b.position.z + 20.0); await wait(0.5)
	var off: float = await _pelt(b); check("the boss is drawn where it is (%.2f m off)" % off, off < 1.0); check("and can be seen", b.rig.is_visible_in_tree() and b.root.is_visible_in_tree() and b.root.global_basis.get_scale().y > 0.5); _signal("seen")
	await _awaits("out"); check("she is out", await _until(func(): return Game.boss is Persona and Game.boss.out and Game.boss.out_t > 2.0, 10.0)); var w := Game.boss as Persona; off = await _pelt(w); check("and so is she (%.2f m off)" % off, off < 1.0 and w.doll.is_visible_in_tree()); _signal("bye"); get_parent().to_title(); await wait(0.5)

func _paid() -> Dictionary:
	## Counts what is paid out to us from now on.
	var d := {"gold": 0, "items": 0, "camp": 0, "n": 0}; var die: Callable = Net._h["edie"]; var haul: Callable = Net._h["haul"]
	Net.on("edie", func(f, a): d.gold += a[2]; d.items += a[3].size(); d.n += 1; die.call(f, a)); Net.on("haul", func(f, a): d.camp += a[1]; d.items += a[2].size(); haul.call(f, a)); return d

func s_farhost() -> void:
	## Pairs with s_farjoin: a friend at the other end of the map gets half the coins of what we beat, and nothing else.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.owed = 0; Enemies.I.paused = true; go(0, 330); _signal(Net.room); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); await _awaits("far"); await wait(0.5)
	check("who is far away", Game.puppets.values()[0].tp.distance_to(P.global_position) > 250.0); var d := _paid(); var dry: float = Enemies.I.books[Game.puppets.keys()[0]].dry
	for i in 80: Enemies.I.spawn("thug", P.global_position + Vector3(6, 0, 0), 8.0).take(1e9, 0, Vector3.ZERO, P.pid); await get_tree().process_frame
	var c: Dictionary = Enemies.I.camps[0]; for i in 40: Enemies.I._camp_prize(c, [P.pid])
	check("their luck with modules waits for them", Enemies.I.books[Game.puppets.keys()[0]].dry == dry); var few := Enemies.I.spawn("thug", P.global_position + Vector3(90, 0, 0), 8.0); var was: int = d.gold; few.take(1e9, 0, Vector3.ZERO, 0); check("what nobody has beaten pays nobody", d.gold == was)
	await wait(0.5); _signal("%d %d" % [d.gold, d.camp]); await _awaits("bye")

func s_farjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.owed = 0; Game.perks = []; go(0, 30); await wait(1.5); var d := _paid(); var had := Game.gold; _signal("far")
	check("the host is done", await _until(func(): return " " in FileAccess.get_file_as_string(code_file()), 40.0)); await wait(0.5); var h := FileAccess.get_file_as_string(code_file()).split(" ")
	check("half the coins of monsters (%d of %s)" % [d.gold, h[0]], d.n >= 80 and absf(d.gold / float(h[0]) - 0.5) < 0.25); check("and of camps (%d of %s)" % [d.camp, h[1]], absf(d.camp / float(h[1]) - 0.5) < 0.25)
	check("and nothing else", d.items == 0); check("at once, in our purse", Game.gold - had >= d.gold + d.camp); _signal("bye"); get_parent().to_title(); await wait(0.5)

func _pelt(b: Boss) -> float:
	## Eight hits a second for four seconds. How far its picture gets away from where it is.
	var far := 0.0; var t := 0.0; var next := 0.0
	while t < 4.0 and is_instance_valid(b):
		if t >= next: next += 0.12; Feel.push(b, (b.position - P.global_position).normalized(), 0.4)
		await get_tree().process_frame; t += get_process_delta_time(); far = maxf(far, b.rig.position.length())
	return far

func s_lifthost() -> void:
	## Pairs with s_liftjoin: a finished world in company, and then the lift takes both to the next one. The friend leaves, and misses the one after that.
	DirAccess.remove_absolute(code_file()); var m := get_parent(); m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); Enemies.I.clear(); await wait(0.3); var code := Net.room; var was := Game.world; var next := func(): return Game.world != was and Game.playing and Game.player != null
	_signal(code); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 25.0)); await _awaits("in"); _no_one_left(); Game.my_bosses = Game.bosses_down.duplicate(); await wait(1.5); check("the friend cannot call the lift", Game.world == was); Game.take_lift()
	check("on to the next world, in the same room", await _until(next, 20.0) and Net.online and Net.room == code and Net.is_host and Net.world == Game.world and Game.bosses_down.is_empty()); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; _levels(1); check("the friend is there too", await _until(func(): return Game.puppets.size() == 1 and Game.puppets.values()[0].global_position.distance_to(P.global_position) < 30.0, 15.0) and not Game.peer_builds.is_empty())
	check("the friend leaves", await _awaits("gone") and await _until(func(): return Game.puppets.is_empty(), 10.0)); was = Game.world; _no_one_left(); Game.my_bosses = Game.bosses_down.duplicate(); Game.take_lift(); check("and once more, alone", await _until(next, 20.0)); P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; _levels(2); await wait(0.5); Net.tell([]); await wait(0.3); _signal("later")
	check("the friend comes back", await _until(func(): return not Game.puppets.is_empty(), 25.0)); check("and is done", await _awaits("done", 60.0)); m.to_title(); await wait(0.3)

func s_liftjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); var code := FileAccess.get_file_as_string(code_file()); m.start("join", code); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await _until(func(): return not Game._wait); Game.add_mod("nuke", 1, true); Game.gold = 999; Game.hearts = 14.0; Game.stats.time = 500.0; var was := Game.world; _signal("in"); check("all of them fall", await _until(func(): return not Game._wait and Game.world == was, 5.0)); _no_one_left(); Game.take_lift(); await wait(0.2); check("the host presses the button, nobody else", Game.world == was); var keep := Game.modules_owned()
	check("both arrive", await _until(func(): return Game.world != was and Game.playing and Game.player != null and not Game._wait, 25.0) and Net.online and not Net.is_host and Game.world == Net.world); P = Game.player; P.god = true; P.bot = {"x": false}; await wait(1.0); _levels(1)
	check("with everything, and nothing for nothing (%d modules, %d before)" % [Game.modules_owned(), keep], Game.modules_owned() == keep and Game.inv.has("nuke") and Game.gold == 999 and Game.owed == 0 and Game.hearts == 14.0 and Game.skipped == 0); check("in the place of the old world", not Game.worlds.all.has(was) and Game.worlds.saves().size() == 1); was = Game.world
	m.to_title(); await wait(0.5); _signal("gone"); await _awaits("later"); m.start("join", code); check("they went on without us", await _until(func(): return Game.playing and not Game._wait, 25.0) and Game.world == Net.world and Game.world != was); P = Game.player; P.god = true; P.bot = {"x": false}; await wait(0.8); _levels(2)
	check("our things are here, and something for the bosses we missed (%d choices, %d coins, %d hearts)" % [Game.owed, Game.gold, Game.hearts], Game.inv.has("nuke") and Game.owed == Game.EVERY and Game.gold > 999 and Game.hearts == 14.0 + 18.0 and Game.skipped == 0 and not Game.worlds.all.has(was))
	m.to_title(); await wait(0.5); Game.erase_world(Net.world if Net.world != "" else Game.worlds.all.keys()[0]); for k in Game.worlds.all.keys(): Game.worlds.erase(k)
	m.start("join", code); check("somebody new comes", await _until(func(): return Game.playing and not Game._wait, 25.0)); P = Game.player; P.god = true; P.bot = {"x": false}; await wait(0.8); check("and gets what it takes (%d modules, %d choices, %d hearts, potentials +%d)" % [Game.modules_owned(), Game.owed, Game.hearts, Game.powers[0].pot.get("up", 0)], Game.bag_used() >= Game.bag_size() - 1 and Game.pots.size() == 8 and Game.owed == 2 * Game.EVERY and Game.hearts == 36.0 and Game.skipped == 0 and Game.powers.all(func(p): return p.pot.get("up", 0) == Floors.n - 1))
	m.to_title(); await wait(0.3); _signal("done")

func s_wavehost() -> void:
	## Pairs with s_wavejoin: a stranger comes in the middle of wave 23, fights along, gets up again, and has to go on alone.
	var m := get_parent(); DirAccess.remove_absolute(code_file()); m.ui.menu.lobby.level = 10; m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; check("a room at Ascension 10 starts in town", Game.asc == 10 and Waves.I.resting()); await _wave(23, ["tiles"], "cash"); Waves.I._fight(23); await wait(4.0)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("somebody comes", await _until(func(): return not Game.puppets.is_empty())); await wait(1.5)
	var q: Node3D = Game.puppets.values()[0]; check("into the same ring", Waves._flat(q.global_position).distance_to(Waves._flat(Waves.I.s.c)) < Waves.I.s.r and q.global_position.distance_to(P.global_position) < 80.0); check("they go down", await _until(func(): return is_instance_valid(q) and q.down)); check("the wave goes on", Waves.I.s.ph == "fight")
	await _through(); check("the wave is over, and they are up again", await _until(func(): return not q.down, 5.0)); check("wave 24", await _until(func(): return Floors.wave == 24 and Waves.I.s.ph == "fight", 14.0)); var n := FileAccess.open(code_file(), FileAccess.WRITE); n.store_string("over"); n.close(); await wait(0.5); m.to_title(); await wait(0.5)

func s_wavejoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; var W := Waves.I; check("wave 23, under the same rules", await _until(func(): return W.on()) and Game.asc == 10 and Floors.wave == 23 and Floors.rules == ["tiles"] and Floors.gift == "cash" and W.s.ph == "fight"); check("in the ring", P.global_position.distance_to(W.s.c) < W.s.r)
	check("with enough to be of use (%d modules, %d choices, %d coins, %d HP)" % [Game.modules_owned(), Game.owed, Game.gold, P.max_hp], Game.modules_owned() >= 20 and Game.owed >= 4 and Game.gold > 500 and P.max_hp >= 100.0); Game.owed = 0; Game.ui.over.visible = false; Game.ui.close_all(); check("sees the monsters", await _until(func(): return W.alive() > 0))
	P.global_position = W.s.c + Vector3(W.s.r + 20.0, 4.0, 0.0); await wait(0.2); check("the ring holds here as well", Vector2(P.global_position.x - W.s.c.x, P.global_position.z - W.s.c.z).length() <= W.s.r)
	P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); check("down", P.down); check("and up when the wave is over", await _until(func(): return not P.down, 20.0) and P.hp > 1.0); P.god = true
	check("wave 24 with everybody", await _until(func(): return Floors.wave == 24 and W.s.ph == "fight", 14.0) and P.global_position.distance_to(W.s.c) < W.s.r); check("the host leaves, and it is ours", await _until(func(): return Net.is_host, 20.0)); await wait(0.5); check("the wave is still on (%d left)" % W.remaining(), W.s.ph == "fight" and W.remaining() > 0)
	check("and can be won", await _through()); check("on to the boss", await _until(func(): return Floors.wave == 25 and W.s.boss != "" and Game.boss != null, 20.0)); await wait(0.5); get_parent().to_title(); await wait(0.3); Game.open_world(Game.worlds.all.keys()[0]); check("the world is kept, at wave 25", Game.asc == 10 and Floors.wave == 25)

func s_naphost() -> void:
	## Pairs with s_napjoin: the host looks at another tab while a friend comes in, so the friend is made the host before hearing a word.
	var m := get_parent(); DirAccess.remove_absolute(code_file()); m.ui.menu.lobby.level = 10; m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await _wave(25, ["tiles"], "cash"); Waves.I._fight(25); await wait(5.0); check("a boss is up", Game.boss != null)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); var t := 0
	while FileAccess.get_file_as_string(code_file()) == Net.room and t < 400: OS.delay_msec(100); t += 1      # nothing runs here meanwhile
	check("we were replaced", await _until(func(): return not Net.is_host, 5.0)); check("but the room is still where we left it", await _until(func(): return Floors.wave == 25 and Waves.I.fighting() and Waves.I.s.boss != "" and Game.boss != null, 12.0)); await wait(1.0)
	check("same rules, same prize", Floors.rules == ["tiles"] and Floors.gift == "cash" and Waves.I.paid == 20 and Floors.wave == 25 and Game.run.ok and not Game.run.has("over")); Game.save(); m.to_title(); await wait(0.3); Game.open_world(Game.worlds.all.keys()[0]); check("and so is the save", Floors.wave == 25)

func s_napjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var code := FileAccess.get_file_as_string(code_file()); get_parent().start("join", code); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; check("nobody spoke, so it is ours", await _until(func(): return Net.is_host and Waves.I.resting(), 10.0) and Floors.wave == 1); await wait(3.0)
	P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); check("down, all alone", P.down); check("their run is not ours to lose", await _until(func(): return not P.down, 6.0) and Waves.I.resting() and Game.world != "" and not Game.run.ok); P.god = true
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string("over"); f.close()
	check("the host is back, and so is their world", await _until(func(): return Floors.wave == 25 and Waves.I.fighting() and Game.boss != null, 10.0)); check("with enough to be of use", Game.modules_owned() >= 20); await wait(1.0); check("nobody won for nothing", Waves.I.fighting() and Waves.I.paid == 20 and Game.run.ok)
	check("the host leaves", await _until(func(): return Game.puppets.is_empty(), 20.0)); await wait(0.5); check("and it goes on", Floors.wave == 25 and Waves.I.fighting() and Game.boss != null)

func s_shophost() -> void:
	## Pairs with s_shopjoin: each has shelves of their own, and nothing the other buys or restocks changes them.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; Game.gold = 5000; var poi := Game.poi; var id := _first_shop(); var other: int = poi.stock.keys().filter(func(q): return q != id)[0]
	for b in Geo.LEVEL.size(): Weather.I.change(b, "clear", 900.0)      # some weathers rain coins, and every coin is counted here
	await _at_shop(id, 0); poi.use(); check("the host buys the first thing", _sold(id) == [0] and Game.gold < 5000 and poi.pend.is_empty())
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty()))
	var old := _goods(id); var far := _goods(other); var g := Game.gold; await _at_shop(id, Loot.SHELF); print("  prompt: ", poi.near.get("text"), " / ", poi.near.get("sub")); await snap(); poi.use(); check("the host restocks", _goods(id) != old and _sold(id).is_empty() and Game.gold == g - 50 + 10 * (1 - Geo.LEVEL[poi.stock[id].d.b])); old = _goods(id); g = Game.gold; var inv := str(Game.inv)
	check("the friend leaves", await _until(func(): return Game.puppets.is_empty(), 40.0)); check("and comes back", await _until(func(): return not Game.puppets.is_empty(), 40.0)); check("the lootbox they had is not open here", poi.opened.is_empty() and poi.mine.is_empty())
	check("and leaves again", await _until(func(): return Game.puppets.is_empty(), 40.0)); check("whatever they bought, restocked or had a Loyalty Card for, it is all as it was here", _goods(id) == old and _sold(id).is_empty() and _goods(other) == far and Game.gold == g and str(Game.inv) == inv)

func s_shopjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Game.gold = 5000; var poi := Game.poi; var id := _first_shop()
	await wait(1.0); check("what the host bought is still here", _sold(id).is_empty())
	await _at_shop(id, 1); var it: String = poi.stock[id].list[1].it.substr(2); var n: int = Game.inv.get(it, 0); var pr: int = poi.stock[id].list[1].price; poi.use(); poi.use(); check("buys once, even when pressed twice", _sold(id) == [1] and Game.inv.get(it, 0) == n + 1 and Game.gold == 5000 - pr); await snap()
	await wait(0.6); var old := _goods(id); await _at_shop(id, Loot.SHELF); poi.use(); check("restocks", _goods(id) != old and _sold(id).is_empty() and poi.pend.is_empty())
	var c: int = poi.nodes.keys().filter(func(q): return poi.nodes[q].d.t == "chest" and poi.camp_of(q) < 0)[0]; var box: Dictionary = poi.nodes[c].d; var g := Game.gold; var cost: int = poi._cost(box)
	for k in 2: poi.near = {"id": c, "d": box}; poi.use()
	check("a lootbox opens, once, and only for whoever pays", Game.gold >= g - cost and Game.gold < g - cost + Loot.CHEST_COINS and cost > Loot.CHEST_COINS and poi.mine.has(c) and not poi.opened.has(c))
	P.global_position = box.p + Vector3(40, 30, 0); var code := FileAccess.get_file_as_string(code_file()); get_parent().to_title(); await wait(0.5); get_parent().start("join", code); while not Game.playing or Game._wait: await wait(0.05)
	P = Game.player; P.god = true; P.bot = {"x": false}; poi = Game.poi; g = Game.gold; poi.near = {"id": c, "d": poi.nodes[c].d}; poi.use(); await wait(0.5); check("whoever leaves and comes back finds it open", poi.is_open(c) and not poi.opened.has(c) and poi._prompt(c, poi.nodes[c].d) == "" and Game.gold == g)
	var other: int = poi.stock.keys().filter(func(q): return q != id)[0]; var far := _goods(other); old = _goods(id); Game.perks.append("luck"); Game.touch(); check("a Loyalty Card changes the first goods, but not those they paid for", await _until(func(): return _goods(other) != far) and poi.stock[other].luck == 1.0 and _goods(id) == old); print("  first goods ", hash(_goods(other)))
	get_parent().to_title(); await wait(0.5)

func s_cards() -> void:
	## The cards of modules and potentials side by side, in every language, and whether each attribute has its picture.
	var bare := {}; var wide := []; var ids := Mods.db.keys(); P.god = true; Enemies.I.paused = true
	var some := ["dmg", "heavy", "crit", "fire", "zap", "nuke", "buck", "opener", "frost", "water", "acid", "oil", "gossip", "saw", "p_shoes", "ball"].map(func(id): return "m:" + id); var r := RandomNumberGenerator.new(); r.seed = 5
	for k in 8: some.append({"pot": Mods.roll_type(r, k % Mods.POT_KINDS.size(), 1 + k % 4)})
	for l in ["en", "zh", "ja"]:
		Game.ui.set_lang(l)
		for id in ids:
			var rows := BuildUi.mod_rows(id)
			for q in rows: var ic := BuildUi.row_icon(q); if not Icons.ART.has(ic): bare[q[0]] = true
			for c in BuildUi._cells(rows, 286.0)[0]: if Kit.width(c[1][1], 17, "bold") + BuildUi.ICON > c[0].size.x + 1.0: wide.append([l, id, c[1][1]])
		for n in 3:
			var cards := []
			for i in 8:
				var c := CardUi.new(); var it = some[n * 8 + i]; var at := Rect2(200 + i % 4 * 395, 4 + int(i / 4.0) * 440, 0, 0); c.find = func(): return [it, i, at]
				Game.ui.add_child(c); cards.append(c)
			await wait(0.4); check("%d cards are up (%s)" % [cards.size(), l], cards.all(func(c): return c.visible and c.card.size.y > 100.0)); await snap(); for c in cards: c.queue_free()
	Game.ui.set_lang("en"); for q in BuildUi.POT_ROWS + [["Always casts"], ["Bonus"]]: if not Icons.ART.has(BuildUi.row_icon(q)): bare[q[0]] = true
	var cols := Mods.ELEM_NAME.keys().map(func(b): return BuildUi.row_color(["Element", Loc.t(Mods.ELEM_NAME[b])])); check("six elements, six colours, and all of them bright enough", cols.size() == 6 and cols.all(func(c): return cols.count(c) == 1 and c != Color.WHITE and c.get_luminance() > 0.3))
	check("every attribute has a picture %s" % [bare.keys()], bare.is_empty()); check("and every number has room beside it %s" % [wide.slice(0, 5)], wide.is_empty())

func s_counts() -> void:
	## What the anonymous counts say, and when.
	var got := []; var took_ := []; Count.tap = func(d): got.append(d)
	var take := func() -> Array:
		var g := got.duplicate(); got.clear(); return g
	P.god = true; Enemies.I.paused = true; Game.my_bosses = {}; Game.bosses_down = {}; Game._beat = 0.05; await wait(0.2); check("a minute of solo play", take.call() == [{"m": "solo", "a": 0, "e": "beat"}]); await wait(0.5); check("one message a minute", take.call().is_empty())
	Game.count_play(); check("a game started, and nothing was saved before it", take.call() == [{"m": "solo", "old": false, "a": 0, "e": "play"}]); Game.stats.time = 754.0; var n := Game.modules_owned()
	for k in 2:
		Enemies.I.spawn("boss:hermit", P.global_position + Vector3(0, 0, -20), 0.0); await wait(0.4); await _see_off(); await wait(0.4)
		var bs: Array = take.call(); check("a boss is counted once" if k else "a boss with time and modules: %s" % str(bs), bs.is_empty() if k else bs.size() == 1 and bs[0].get("dps", 0) > 0 and bs[0] == {"b": "hermit", "l": 1, "t": 12, "mods": n, "dps": bs[0].dps, "s": bs[0].s, "p": 1, "a": 0, "e": "boss"})
	# two seconds of a fight, two of us: each hears their own part, and the time before the first hit is nobody's
	Enemies.I.spawn("boss:oldgrowth", P.global_position + Vector3(0, 0, -20), 0.0); await wait(1.0); var fb: Boss = Game.boss; var whole := fb.hp; fb.take(whole * 0.1, 0, Vector3.ZERO, P.pid); await wait(2.0); fb.take(whole * 0.1, 0, Vector3.ZERO, 77); var kept: Dictionary = fb.state().shares.duplicate(true); fb.take(whole * 0.1, 0, Vector3.ZERO, P.pid); var part: Array = fb.shares[P.pid].duplicate()
	check("what each of us did to it, since their own first hit: %s" % str(fb.shares), absf(part[0] - whole * 0.2) < whole * 0.001 and absf(part[1] - 2.0) < 0.4 and absf(kept[77][0] - whole * 0.1) < whole * 0.001 and kept[77][1] == 0.0)
	await _see_off(77); await wait(0.4); var fs: Array = take.call(); check("only our part is counted: %s" % str(fs), fs.size() == 1 and absf(fs[0].get("dps", 0) - part[0] / part[1]) < part[0] * 0.03 and fs[0].s in [2, 3])
	go(0, 330); P.god = false; P.iframe = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null, true); await wait(0.2); check("going down, with the region's level", P.down and take.call() == [{"l": Pois.lvl(P.global_position), "a": 0, "e": "down"}])
	# the last boss: the lake itself has no level
	var again := func(): P.down = false; P.hp = P.max_hp; P.god = false; P.iframe = 0.0
	var fall := func() -> Array: again.call(); P.hurt(1e6, 0, Vector3.ZERO, null, true); await wait(0.1); var g: Array = take.call(); again.call(); P.god = true; return g
	again.call(); P.god = true; Game.asc = 4; var l: Lady = await _lady(); l.intro = 0.05; await wait(0.3); took_ = await fall.call(); check("falling to her: %s" % str(took_), took_ == [{"l": Geo.DAIS.lv, "b": "claude", "a": 4, "e": "down"}])
	l.credit[P.pid] = 1.0; Enemies.I.kill(l, P.pid); await wait(0.4); took_ = take.call(); check("beating her: %s" % str(took_), took_.size() == 1 and took_[0].b == "claude" and took_[0].l == Geo.DAIS.lv and took_[0].a == 4)
	Game.asc = Asc.TOP; Floors.put([40, [], ""]); took_ = await fall.call(); check("the endless waves have no regions: %s" % str(took_), took_ == [{"a": 10, "e": "down"}]); Floors.clear(); Game.asc = 0
	# after a cheat
	var said: int = Game.diary.size(); Game.toggle_fly(); check("a cheat", Game.run.cheat); await fall.call(); Enemies.I.spawn("boss:gridlock", P.global_position + Vector3(0, 0, -20), 0.0); await wait(0.4); await _see_off(); await wait(0.3); Game._beat = 0.01; await wait(0.1); Game.count_play()
	Game.toggle_fly(); await fall.call(); check("nothing is counted or noted after it, not even when it is off again", got.is_empty() and Game.diary.size() == said and Game.my_bosses.has("gridlock"))
	# a random map: the level goes with the place
	get_parent().to_title(); await wait(0.3); Game.new_game(2, Worlds.new_id(true)); get_parent().start("solo", ""); await _begun(); took_ = take.call(); check("a new run counts again: %s" % str(took_), took_ == [{"m": "solo", "old": true, "a": 2, "e": "play"}])
	check("map %d has other levels" % Geo.map, Geo.map > 0 and Geo.ARENAS.map(func(a): return a.boss).slice(1, 10) != ["hermit", "oldgrowth", "headhunter", "gridlock", "innerpeace", "meltdown", "abszero", "burnrate", "bluescreen"]); var off := []
	for i in 11:
		if Pois.lvl(Vector3(Geo.ARENAS[i].p.x, Geo.ARENAS[i].h, Geo.ARENAS[i].p.y)) != i or Geo.boss_level(Geo.ARENAS[i].boss) != i: off.append(i)
	for i in Geo.TOWNS.size(): if Pois.lvl(Vector3(Geo.TOWNS[i].p.x, Geo.TOWNS[i].h, Geo.TOWNS[i].p.y)) != i: off.append(Geo.TOWNS[i].n)
	check("every town and arena is on the level it is counted at %s" % str(off), off.is_empty()); var third: String = Geo.ARENAS[3].boss; go(Geo.ARENAS[3].p.x, Geo.ARENAS[3].p.y + 20.0); await wait(0.3); Enemies.I.spawn("boss:" + third, P.global_position + Vector3(0, 0, -20), 3.0); await wait(0.4); await _see_off(); await wait(0.4); took_ = take.call(); check("%s is counted at the level it has here: %s" % [third, str(took_)], took_.size() == 1 and took_[0].b == third and took_[0].l == 3 and took_[0].a == 2); P.god = false
	get_parent().to_title(); await wait(0.3); got.clear(); Game.enter_practice(); get_parent().start("practice", ""); await wait(0.3); P = Game.player; P.bot = {"x": 1}; Game.target("hermit"); await wait(0.4); await _see_off(); await wait(0.3); Game.immortal = false; await wait(0.1); P.iframe = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null, true); await wait(0.2)
	var pr: Array = take.call(); check("practice is a game, its bosses and falls are not: %s" % str(pr), pr.size() == 1 and pr[0].m == "practice"); Count.tap = Callable()

func s_cores() -> void:
	## Every potential icon: museum, bag, practice shelf, tooltip, on the ground, toast.
	P.god = true; Enemies.I.paused = true; Enemies.I.clear(); var seen := {}
	for k in Mods.POT_KINDS.size(): for r in 5: seen[Icons.svg(Icons.pot(Mods.pot_base(k, r)))] = true
	for k in Mods.STARTERS.size(): seen[Icons.svg(Icons.pot(Mods.starter_potential(k)))] = true
	check("every type and grade looks different (%d)" % seen.size(), seen.size() == Mods.POT_KINDS.size() * 5 + Mods.STARTERS.size())
	for k in Mods.POT_KINDS.size(): Game.pots.append(Mods.roll_type(Enemies.I.rng, k, 1 + k % 4))
	go(6, 322); P.yaw = 0.0; for i in 6: var q := Vector3(6 + [-6.0, -4.0, -2.0, 1.6, 3.6, 5.6][i], 0, 315); q.y = World.I.height(q.x, q.z, q.y) + 0.3; Game.drops.add(q, 0, [Game.pack_pot(Mods.pot_base([0, 1, 2, 3, 4, 5][i], [0, 1, 2, 3, 4, 2][i]))], 9200 + i); Game.drops.items[-1].v = Vector3.ZERO; Game.drops.items[-1].p = q
	Game.give(Game.pack_pot(Mods.pot_base(6, 2))); Game.give(Game.pack_pot(Mods.pot_base(7, 4))); await wait(0.7); await snap(); Game.ui.open_build(); await wait(0.6); await snap(); Game.ui.close_all()
	Game.powers = [Power.new(Mods.pot_base(4, 4), "dmg x2 spark_t fire nail crit home pulse boom x3 spark nail ball m_fire frost zap dmg2 rocket big bees".split(" ") as Array), Power.new(Mods.pot_base(5, 4), "dmg spark m_ice nail x2 fire frost".split(" ") as Array)]; Game.touch(); await wait(0.5); await snap(); Game.ui.open_build(); await wait(0.6); await snap(); Game.ui.close_all()      # long rows, on the screen and in the editor
	var m := get_parent(); m.to_title(); await wait(0.3); m.ui.open_museum(); await wait(2.4); m.ui.museum._go("pot", "3:3"); await wait(0.5); await snap()
	m.ui.practice("pot", "3:3", Mods.pot_base(3, 3)); await wait(0.6); m.ui.build.filter = BuildUi.CORES; await wait(0.5); await snap()

var marks := 0
func own(l: Array) -> void: Game.perks = l; Game.touch(); P.hp = P.max_hp; P.iframe = 0.0; P.dashes = 2.0; Combat.I.projs.clear(); Enemies.I.clear(); P.bot = {"x": false}; P.velocity = Vector3.ZERO
func mob(type: String, off: Vector3, hp := 0.0) -> Enemy:
	var p := P.global_position + off; p.y = World.I.height(p.x, p.z, p.y) + maxf(off.y, 0.0); var e := Enemies.I.spawn(type, p, 0.0, -1, [""]); if hp > 0.0: e.maxhp = hp; e.hp = hp
	return e
func enemy_shot(from: Vector3, at: Vector3, id := "spark") -> void:
	var src: Enemy = Enemies.I.units[0]; Combat.I.cast(Combat.I.hostile_ctx(src, 1.0, 0.6, 5), [{}, [[Mods.get_mod(id).i, 0, 0.0, null]], []], from, (at - from).normalized())
func ours() -> Array: return Combat.I.projs.filter(func(p): return p.c.team == 0)

func _perk_stage() -> void:
	Enemies.I.paused = true; Enemies.I.clear(); World.I.tod = 0.45; go(0, 330); P.yaw = 0.0; P.pitch = 0.0; Game.hitmark.connect(func(_c): marks += 1); await wait(0.8); equip(0, ["spark"], {"spread": 0.0, "delay": 0.4, "rech": 0.4}); equip(1, [])

func s_perks() -> void:
	## Every perk that changes the rules, one at a time.
	await _perk_stage(); var g := P.global_position
	var old: Dictionary = JSON.parse_string(Game._pack()); old.perks = ["promo", "cardio"]; Game._unpack(JSON.stringify(old)); check("an old save trades the removed perk for a new choice", Game.perks == ["cardio"] and Game.owed == 1); Game.owed = 0
	var bare := Game.PERKS.keys().filter(func(k): return not Icons.ART.has(OverUi.icon(k))); check("all %d perks have an icon %s" % [Game.PERKS.size(), bare], bare.is_empty())
	var kinds := Game.perks_by_kind(); check("every perk is of one kind", kinds.size() == Game.PERKS.size() and Game.PERKS.keys().all(func(k): return kinds.count(k) == 1))
	equip(0, ["spark"], {"spread": 0.0, "delay": 0.05, "rech": 0.05}); equip(1, [])
	# shots
	for on in [false, true]: own(["ads"] if on else []); mob("dummy", Vector3(4, 0, -16)); marks = 0; await wait(0.1); P.send([0, [{}, [[Mods.get_mod("pulse").i if not Mods.get_mod("pulse").is_empty() else Mods.get_mod("spark").i, 0, 0.0, null]], []], P.center(), Vector3(0, 0, -1), 5, 1.0, 1.0, 1.0, 0.0, 0.0], {}); await wait(0.9); check("Targeted Ads %s: hits %d" % [on, marks], (marks > 0) == on)
	own(["rubber"]); var tree := [{}, [[Mods.get_mod("spark").i, 0, 0.0, null]], []]; P.send([0, tree, P.center(), Vector3(0, -1, -0.6).normalized(), 5, 1.0, 1.0, 1.0, 0.0, 0.0], {}); var q: Combat.Proj = Combat.I.projs[-1]; var d0 := q.dmg; var b0 := q.bounce; await wait(0.25); check("Bouncy Castle: %d bounces, %.1f > %.1f damage" % [b0, q.dmg, d0], q.bounce < b0 and q.dmg > d0 and not q.dead)
	for on in [false, true]:
		own(["bogo"] if on else []); P.fx.casts = 0; Game.powers[0].wait_cast = 0.0; var n := 0; for i in 6: P._fire(0, Game.powers[0], 0); n = ours().size()
		check("Buy One, Get One %s: 6 casts make %d shots" % [on, n], n == (8 if on else 6))
	own(["intern"]); mob("dummy", Vector3(0, 0, -12)); await wait(0.6); P.bot = {"fire0": true}; var helped := false      # its shots are only in the air for a moment
	for i in 180: await get_tree().process_frame; helped = helped or ours().any(func(p): return is_equal_approx(p.c.dm, 0.5)); if helped: break
	check("Unpaid Intern is there and shoots", P.fx.ghosts.has(P.pid) and helped); await snap()
	own([]); equip(0, ["spark", "nail", "ball", "buck"], {"shuffle": true, "rech": 1.0}); own(["filing"]); Game.powers[0].reset(); check("Filing System: in order", Game.powers[0].deck == [0, 1, 2, 3]); for i in 4: Game.powers[0].cast()
	var rest: float = Game.powers[0].wait_rech - Game.powers[0].wait_cast; check("  and recharges 30%% quicker (%.2f s after the cast delay)" % rest, absf(rest - 0.7) < 0.02); equip(0, ["spark"], {"spread": 0.0, "delay": 0.4, "rech": 0.4})
	var cnt := []
	for on in [false, true]:
		own(["deadline"] if on else []); P.hp = P.max_hp * (0.1 if on else 1.0); P.hurt_t = 0.0; P.fx.casts = 0; Game.powers[0].wait_cast = 0.0; Game.powers[0].wait_rech = 0.0; P.bot = {"fire0": true}; for i in 150: await get_tree().physics_frame
		cnt.append(P.fx.casts)
	check("Deadline: %d casts become %d" % cnt, cnt[1] >= cnt[0] * 1.7)
	own(["allin"]); check("All In: %d HP, x%.1f damage" % [P.max_hp, Game.dmg_mult()], P.max_hp == 50.0 and Game.dmg_mult() == 2.0)
	# kills
	own(["commis"]); var m := mob("thug", Vector3(0, 0, -6)); for p in Game.powers: p.mana = 0.0; p.wait_rech = 5.0
	m.take(1e6, 0, Vector3.ZERO, P.pid); await wait(0.05); check("Commission: %d mana, recharge %.1f" % [Game.powers[0].mana, Game.powers[0].wait_rech], Game.powers[0].mana >= 150.0 and Game.powers[0].wait_rech == 0.0)
	own(["sever"]); m = mob("thug", Vector3(0, 0, -7)); var m2 := mob("thug", Vector3(2.4, 0, -7), 900.0); await wait(0.1); m.take(1e6, 0, Vector3.ZERO, P.pid); await wait(0.1); check("Severance Package: neighbour lost %d" % (900 - m2.hp), m2.hp < 899.0); await snap()
	own(["sever"]); m = mob("thug", Vector3(0, 0, -7)); m2 = mob("thug", Vector3(2.4, 0, -7), 900.0); m.burn = 3.0; m.burn_dps = 1e5; m.credit = {P.pid: 5.0}; await wait(0.2); check("  also when it burns to death", m2.hp < 899.0)
	own(["style"]); var gold := Game.gold; var pay := [0, 0]
	for i in 2:
		Game.drops.coins.clear(); own(["style"]); gold = Game.gold; if i == 1: P.global_position = g + Vector3.UP * 9.0; await get_tree().physics_frame; await get_tree().physics_frame
		m = mob("thug", Vector3(0, 0, -12)); Enemies.I._on_die(0, [m.eid, P.pid, 40, [], m.center(), 1]); pay[i] = Game.gold - gold
	check("Style Points: %d coins, %d from the air" % pay, pay[1] == pay[0] * 3); Game.drops.coins.clear(); go(0, 330)

func s_perkmove() -> void:
	await _perk_stage(); var m: Enemy
	own(["static"]); m = mob("thug", Vector3(0, 0, -8), 900.0); P.fx.charge = 24.9; P.velocity = Vector3(9, 0, 0); await wait(0.15); check("Wool Socks: %d damage" % (900 - m.hp), m.hp < 899.0 and P.fx.charge < 10.0)
	go(0, 330); own(["frost"]); m = mob("dummy", Vector3(0, 0, -4)); var fz := 0.0
	for i in 90: await wait(0.1); fz += 0.1; if m.frozen: break
	check("Air Conditioning: frozen after %.1f s" % fz, m.frozen); await snap()
	own(["hotshoe"]); P.bot = {KEY_W: true, KEY_SHIFT: true}; await wait(1.4); check("Hot Shoes: %d flames" % Combat.I.zones.size(), Combat.I.zones.size() >= 4); P.yaw += PI; await wait(0.25); await snap(); P.yaw = 0.0; P.hurt(5.0, Mods.FIRE, Vector3.ZERO, null); check("  and you do not burn", P.burn == 0.0)
	go(0, 330); own([]); P.yaw = 0.0; P.bot = {KEY_W: true}; await wait(0.1); var from := P.global_position; P._dash(); await wait(0.17); var plain := from.distance_to(P.global_position); go(0, 330); own(["skip"]); P.bot = {KEY_W: true}; await wait(0.1); from = P.global_position; P._dash(); var far := from.distance_to(P.global_position); check("Skip Intro: %.1f m instead of %.1f" % [far, plain], far > plain * 1.5)      # a cone stands in the way of the last two metres
	World.I.cam_pos = Vector3(0, 0, 470); World.I.stream_props(World.I.cam_pos); P.global_position = Vector3(0, 60, 470); await wait(0.8); var wall := _wall_spot(); check("found a wall to try", wall != Vector3.INF); if wall != Vector3.INF: P.global_position = wall; P.yaw = PI * 0.5; await wait(0.1); from = P.global_position; P.bot = {KEY_W: true}; P.dashes = 2.0; P._dash(); check("  through a building: %.1f m, ends clear" % from.distance_to(P.global_position), from.distance_to(P.global_position) > 6.0); await wait(0.3); await snap()
	go(0, 330); P.yaw = 0.0; own(["rush"]); m = mob("thug", Vector3(0, 0, -3), 10.0); await wait(0.1); P.bot = {KEY_W: true}; P._dash(); await wait(0.3); check("Hit and Run: run over, dash back (%.1f)" % P.dashes, not is_instance_valid(m) or m.dead); check("  dash refunded", P.dashes > 1.9)
	go(0, 330); own(["refund"]); m = mob("thug", Vector3(0, 0, -20), 900.0); P.bot = {KEY_W: true}; for z in Combat.I.zones: z.ttl = 0.0
	await wait(0.3); m.position = P.global_position + Vector3(14, 3, 0); P.yaw = -PI * 0.5; enemy_shot(P.center() + Vector3(10, 2.5, 0), P.center() + Vector3(1.5, 0, 0)); await get_tree().physics_frame; P._dash(); var mine := []; for i in 12: await get_tree().physics_frame; mine.append_array(ours()); if not mine.is_empty(): break
	check("Return Policy: the shot is ours now", not mine.is_empty()); check("  and nothing hit you", P.hp == P.max_hp); await snap(); await wait(1.0); check("  and hits its owner for %d" % (900 - m.hp), m.hp < 899.0)
	go(0, 330, 14.0); own(["landing"]); mob("dummy", Vector3(0, 0, -3)); marks = 0; await wait(1.3); check("Hard Landing hits what is near (%d)" % marks, marks > 0)
	go(0, 330, 20.0); own(["chute"]); P.bot = {KEY_SPACE: true}; await wait(1.3); var mana0: float = Game.powers[0].mana; check("Golden Parachute: falling at %.1f m/s" % P.velocity.y, P.gliding and P.velocity.y > -3.6); await snap(); P.bot = {"x": false}; await wait(0.6); check("  let go and you drop (%.1f)" % P.velocity.y, not P.gliding and P.velocity.y < -8.0); await wait(1.2)

func s_perkhit() -> void:
	await _perk_stage()
	var got := [0, 0]
	for i in 2:
		go(0, 330); own(["space"] if i == 1 else []); mob("dummy", Vector3(0, 0, -25)); await wait(0.1)
		for k in 14: P.hp = P.max_hp; P.iframe = 0.0; enemy_shot(P.center() + Vector3((k % 7 - 3) * 0.9, 0.3, -14), P.center() + Vector3((k % 7 - 3) * 0.12, 0, 0)); await wait(0.85); got[i] += int(P.hp < P.max_hp - 0.1)
	check("Social Distancing: %d of 14 shots hit, was %d" % [got[1], got[0]], got[1] < got[0] * 0.75)
	go(0, 330); own(["block"]); P.fx.shield_cd = 0.0; P.hurt(30.0, 0, Vector3.ZERO, null); var h1 := P.hp; P.iframe = 0.0; P.hurt(30.0, 0, Vector3.ZERO, null); check("Ad Blocker: %d HP, then %d" % [h1, P.hp], h1 == P.max_hp and P.hp < h1); await wait(0.2); await snap()
	own(["letter"]); mob("dummy", Vector3(4, 0, -6)); marks = 0; P.fx.letter_cd = 0.0; P.shaken = 0.0; P.hurt(10.0, 0, Vector3.ZERO, null); check("Strongly Worded Letter: %d bolts" % ours().size(), ours().size() == 8); await wait(0.15); await snap(); await wait(1.2); check("  %d hit" % marks, marks >= 4)
	own(["copay"]); Game.gold = 100; P.hurt(30.0, 0, Vector3.ZERO, null); check("Copay: lost %d HP and %d coins" % [100 - P.hp, 100 - Game.gold], absf(P.hp - 85.0) < 0.1 and Game.gold == 70); Game.gold = 4; P.hp = 100.0; P.iframe = 0.0; P.grace = 0.0; P.shaken = 0.0; P.hurt(30.0, 0, Vector3.ZERO, null); check("  short of coins: %d HP" % (100 - P.hp), absf(P.hp - 72.0) < 0.1 and Game.gold == 0)
	# choosing
	own([]); Game.owed = 1; Game.ui.unfold(); await wait(0.9); await snap(); Game.ui.over.choices = ["mystery", "second", "rubber"]; await wait(0.6); await snap(); Game.ui.over._choose(1); await wait(1.6); check("Second Opinion takes the choice it came from", Game.perks == ["second"] and Game.owed == 0 and not Game.ui.over.visible)
	Game.owed = 1; Game.ui.unfold(); await wait(1.4); check("  and the next one is between five", Game.ui.over.choices.size() == 5 and Game.owed == 1); await snap()
	Game.ui.over.choices = ["mystery", "ads", "rubber"]; await wait(0.3); Game.ui.over._choose(0); check("Mystery Box: %s" % str(Game.perks), Game.perks.size() == 4 and Game.owed == 0); await wait(1.2); await snap(); check("  and then you are back in the game", not Game.ui.over.visible and not Game.ui_open)
	own(Game.PERKS.keys()); Game.ui.open_map(false); await wait(0.6); var mp: MapUi = Game.ui.map; mp.kb = true; mp.hover = "pklanding"; await wait(0.2); await snap(); Game.ui.close_all(); P.bot = {"fire0": true}; mob("dummy", Vector3(0, 0, -12)); await wait(1.0); await snap(); own([]); Game.reset_profile(); Game.save()

func _wall_spot() -> Vector3:
	## West-facing start with a building 3 m ahead and open ground behind it.
	for z in range(400, 540, 2): for x in range(-70, 72):
		var a := Vector3(x, 0, z)
		a.y = World.I.height(x, z)
		if World.I.blocked(x, z) or World.I.blocked(x + 1.0, z) or a.y < 0.5: continue
		if (World.I.blocked(x - 4, z) or World.I.blocked(x - 6, z)) and not World.I.blocked(x - 10, z) and not World.I.blocked(x - 11, z) and absf(World.I.height(x - 10, z) - a.y) < 1.0 and Combat.I._ray(a + Vector3(-1, 1, 0), a + Vector3(-10, 1, 0), 1): return a + Vector3.UP * 0.1
	return Vector3.INF

func s_perkui() -> void:
	var m := get_parent(); m.to_title(); await wait(0.4); var u: Ui = Game.ui; u.open_museum(); await wait(2.4); u.museum._go("perk", "landing"); await wait(0.6); await snap(); u.museum._go("perk", "second"); await wait(0.6); await snap()
	u.museum._go("perk", "intern"); await wait(0.3); u.museum._press(u.museum._hit("try")); await wait(0.9); P = Game.player; P.bot = {"x": 1}; var b: BuildUi = u.build; check("practice starts with the perk", Game.practice and Game.perks == ["intern"] and b.visible and b.filter == BuildUi.PERKS); await snap()
	var at := Vector2.ZERO; for a in b.areas: if a[1] == "perk" and a[2] == "copay": at = a[0].get_center()
	b.mouse = at; b.still = 0.0; await wait(0.25); await snap(); b._down(b._at(at)); check("a click adds one", Game.perks == ["intern", "copay"]); b._down(b._at(at)); check("another takes it off", Game.perks == ["intern"])
	m.to_title(); await wait(0.4); check("and none come home", Game.perks.is_empty())

func s_perkhost() -> void:
	## Pairs with s_perkjoin through a running server: the joiner has the perks, the host has the monsters.
	DirAccess.remove_absolute(code_file()); await _perk_stage(); Enemies.I.paused = true
	Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); go(6, 330); P.god = true; P.yaw = 0.0
	while Game.puppets.is_empty(): await wait(0.1)
	var id: int = Game.puppets.keys()[0]; var t := 0.0
	while not Game.has_perk(id, "intern") and t < 6.0: await wait(0.1); t += 0.1
	check("host knows the joiner's perks", Game.has_perk(id, "intern")); await wait(0.5); check("host sees the joiner's ghost", P.fx.ghosts.has(id)); check("shots bend away from the joiner here too", PerkFx.repel.has(Game.puppets[id]))
	var w := Enemies.I.spawn("dummy", Vector3(0, World.I.height(0, 322), 322), 0.0, -1, [""]); var a := Enemies.I.spawn("thug", Vector3(0, World.I.height(0, 326), 326), 0.0, -1, [""]); a.maxhp = 30.0; a.hp = 30.0
	var top := 0; var fire := 0; var glide := false; var sh := {}
	for i in 90:
		await wait(0.1); top = maxi(top, Combat.I.projs.size()); fire = maxi(fire, Combat.I.zones.size()); glide = glide or P.fx.chutes.has(id)
		if i == 12 or i == 60: await snap()
	check("the joiner's perks killed a monster of the host's", not is_instance_valid(a) or a.dead); check("host sees the joiner's shots (%d)" % top, top > 2); check("host sees the flames (%d)" % fire, fire > 1); check("host sees the parachute", glide); w = null
	await wait(1.0); Net.leave()

func s_perkjoin() -> void:
	await _perk_stage(); await wait(0.8)
	while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2); Net.join(Net.default_url(), FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	go(0, 330); P.god = true; P.yaw = 0.0; equip(0, ["spark"], {"spread": 0.0, "delay": 0.2, "rech": 0.2}); Game.perks = ["intern", "bogo", "rubber", "space", "sever", "rush", "hotshoe", "chute", "commis"]; Game.touch()
	var t := 0.0; while Enemies.I.units.size() < 2 and t < 12.0: await wait(0.1); t += 0.1
	check("joiner sees the monsters", Enemies.I.units.size() == 2); var k0: int = Game.stats.kills; face(Enemies.I.units[0].center()); P.bot = {KEY_W: true}; await wait(0.05); P._dash(); await wait(0.4); P.bot = {"fire0": true}
	for i in 25: await wait(0.1); var e: Node3D = Combat.I.nearest(P.global_position, 60.0, 0, {}); if e: face(e.center())
	check("joiner gets the kill (%d)" % (Game.stats.kills - k0), Game.stats.kills > k0); P.bot = {KEY_W: true, KEY_SHIFT: true}; P.yaw = PI; await wait(1.2); go(0, 330, 16.0); P.bot = {KEY_SPACE: true}; await wait(1.4); check("joiner glides", P.gliding); await wait(1.5); P.bot = {"x": 1}

func s_team() -> void:
	## The perks that take two, with somebody made of cardboard for the other one. s_teamhost has a real one.
	await _perk_stage(); var g := P.global_position; Net.is_host = true
	var rolls := func() -> Array: return range(20).map(func(k): Game.luck = 500 + k; return Game.tickets().filter(func(q): return q in Game.TEAM_PERKS).size())
	Game.owed = 1; Game.perks = []; check("alone nobody is offered a perk that takes two", rolls.call().max() == 0 and Game.perks_left().all(func(k): return not k in Game.TEAM_PERKS))
	var q := Puppet.new(); q.pid = 99; q.pname = "Pal"; q.color = 3; get_parent().add_child(q); Game.puppets[99] = q; q.visible = true; q.got = true
	var put := func(o: Vector3): q.position = g + o; q.position.y = World.I.height(q.position.x, q.position.z); q.tp = q.position; q.age = 0.0
	var r: Array = rolls.call(); check("with somebody else, one of the choices is one of them %s" % [r], r.count(1) >= 10 and r.count(3) <= 2 and r.count(0) <= 6); Game.peer_perks[99] = ["project"]; check("but none that already works for everybody", not "project" in Game.perks_left() and "five" in Game.perks_left()); Game.owed = 0; put.call(Vector3(-6, 0, 0))
	var theirs := func(e: Enemy, el: int, n := 5.0): Combat.I.raw_damage(e, n, el, Vector3.ZERO, e.center(), Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], false, q)); Net.to_host("ehit", [[[e.eid, n, el, Vector3.ZERO, 0]]])
	var mine := func(e: Enemy, el: int, n := 100.0) -> float: Combat.I.hits.clear(); Combat.I.raw_damage(e, n, el, Vector3.ZERO, e.center(), Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)); return Combat.I.hits[0][1]
	# Group Project
	own([]); Game.peer_perks[99] = []; var e := mob("thug", Vector3(0, 0, -8), 90000.0); await wait(0.1); theirs.call(e, 0); var plain: float = mine.call(e, 0); Game.perks = ["project"]; var ours_: float = mine.call(e, 0); Game.perks = []; Game.peer_perks[99] = ["project"]; var his: float = mine.call(e, 0)
	check("Group Project: %d becomes %d, whoever of us has it (%d)" % [plain, ours_, his], is_equal_approx(ours_, plain * 1.25) and is_equal_approx(his, ours_)); await snap(); await wait(3.1); check("Group Project: not when they stopped", is_equal_approx(mine.call(e, 0), plain))
	# Water Cooler
	own(["cooler"]); Game.peer_perks[99] = []; e = mob("thug", Vector3(0, 0, -8), 90000.0); await wait(0.1); Net.to_host("ehit", [[[e.eid, 1.0, Mods.WET, Vector3.ZERO, 0]]]); await wait(0.1); var alone: float = mine.call(e, Mods.ZAP); theirs.call(e, Mods.WET); await wait(0.1); var two: float = mine.call(e, Mods.ZAP)
	check("Water Cooler: %d on what I soaked, %d on what they soaked" % [alone, two], is_equal_approx(alone, plain * 1.5) and is_equal_approx(two, plain * 3.0)); await snap()
	put.call(Vector3(-3, 0, 0)); own(["cooler"]); e = mob("thug", Vector3(0, 0, -8), 90000.0); await wait(0.1); q._cast([0, [0, [{}, [[Mods.get_mod("water").i, 0, 0.0, null]], []], q.center(), (e.center() - q.center()).normalized(), 5, 1.0, 1.0, 1.0, 0.0, 0.0][1], q.center(), (e.center() - q.center()).normalized(), 5, 1.0, 1.0, 1.0, 0.0, 0.0]); await wait(0.6); check("their real water counts as theirs", Team.who(e, Mods.WET) == [99])
	# Team Chemistry
	own(["chem"]); e = mob("thug", Vector3(0, 0, -8), 90000.0); var near := mob("thug", Vector3(3, 0, -8), 90000.0); var far := mob("thug", Vector3(14, 0, -8), 90000.0); await wait(0.1); mine.call(e, Mods.ICE, 400.0); await wait(0.2); check("Team Chemistry: nothing without their element", near.hp == near.maxhp)
	theirs.call(e, Mods.FIRE); await wait(0.1); var h0 := near.hp; Combat.I.raw_damage(e, 400.0, Mods.ICE, Vector3.ZERO, e.center(), Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)); await wait(0.05); await snap(); await wait(0.2); check("Team Chemistry: it bursts, %d to whoever is near" % (h0 - near.hp), h0 - near.hp > 90.0 and h0 - near.hp < 201.0 and far.hp == far.maxhp)
	# Potluck
	own(["potluck"]); put.call(Vector3(-6, 0, 0)); q.hp = 20.0; q.max_hp = 100.0; P.hp = 40.0; P.fx.plate_t = 1.0; P.heal(30.0, true); check("Potluck: half of what heals me is for them (%.2f)" % P.fx.plate, is_equal_approx(P.fx.plate, 15.0 / P.max_hp)); P.hp = P.max_hp; P.leech_left = 10.0; P.sip(8.0); check("also when I need nothing (%.2f)" % P.fx.plate, P.fx.plate > 18.0 / P.max_hp); P.fx.plate_t = 0.0; await wait(0.1); check("and it is served", P.fx.plate == 0.0)
	own([]); P.hp = 10.0; P.fx._on_pfx(99, ["meal", 0.3]); check("Potluck: what they share heals me (%d)" % P.hp, absf(P.hp - 10.0 - P.max_hp * 0.3 * Asc.heal()) < 1.0); await snap()
	# Shared Budget
	own(["budget"]); e = mob("thug", Vector3(0, 0, -8), 50.0); await wait(0.1); var w: Power = Game.powers[0]; w.mana = 0.0; var reg: float = w.pot.regen; w.pot.regen = 0.0; Game.on_kill(e, 99); check("Shared Budget: their kill fills me up (%d of %d)" % [w.mana, w.pot.mana], is_equal_approx(w.mana, w.pot.mana * 0.15)); Game.on_kill(e, P.pid); check("and mine too", is_equal_approx(w.mana, w.pot.mana * 0.3)); w.pot.regen = reg
	# High Five
	own(["five"]); put.call(Vector3(0, 0, -4)); P.global_position = g; P.yaw = 0.0; await wait(0.2); var m0 := Game.dmg_mult(); P.bot = {KEY_W: true}; await wait(0.05); P._dash(); await wait(0.25); P.bot = {"x": false}; check("High Five: x%.2f" % (Game.dmg_mult() / m0), is_equal_approx(Game.dmg_mult() / m0, 1.5) and P.fx.five_cd > 9.0); await snap(); Game.buff.five = 0.0; Game.recompute()
	P.fx._clap(P.center(), false); check("High Five: not for somebody who only watches", Game.buff.five == 0.0); P.fx._on_pfx(99, ["five", P.pid, P.center()]); check("High Five: whoever is dashed through gets it too", Game.buff.five > 5.0); Game.buff.five = 0.01; await wait(0.1); check("and it ends", is_equal_approx(Game.dmg_mult(), m0))
	# First Aid
	for k in [[], ["aid"]]:
		own(k); P.global_position = g; put.call(Vector3(0, 0, -5.0 if k else -2.0)); q.down = true; q.raised = 0.0; await wait(0.1); P.bot = {KEY_F: true}; var t := 0.0
		while q.down and t < 3.0: await wait(0.05); t += 0.05
		P.bot = {"x": false}; check("%s: up after %.1f s, from %d m" % ["First Aid" if k else "bare hands", t, 5 if k else 2], t < 0.8 if k else (t > 1.1 and t < 2.0))
	own([]); Game.peer_perks[99] = ["aid"]; P._die(); P.dead_t = 99.0; await wait(0.1); Net._run(99, "revive", []); check("First Aid: they get you up with all of your HP (%d)" % P.hp, not P.down and P.hp == P.max_hp)
	# Team Lead
	for k in [0, 1]:
		own(["lead"] if k else []); Game.peer_perks[99] = [] if k else ["lead"]; put.call(Vector3(0, 0, -4) if k else Vector3(0, 0, 6)); P.global_position = g; e = mob("thug", Vector3(0, 0, -12), 900.0); await wait(0.1); e._retarget(); check("Team Lead: monsters go for %s, who is further away" % ("me" if k else "them"), e.target == (P if k else q))
	own([]); P.god = false; P.hp = P.max_hp; P.shaken = 0.0; P.hurt(20.0, 0, Vector3.ZERO, null); var full := P.max_hp - P.hp; own(["lead"]); P.shaken = 0.0; P.grace = 0.0; P.hp = P.max_hp; P.hurt(20.0, 0, Vector3.ZERO, null); check("Team Lead: %.1f becomes %.1f" % [full, P.max_hp - P.hp], is_equal_approx(P.max_hp - P.hp, full * 0.75))
	# what it looks like
	own(["five", "project"]); Game.buff.five = 4.0; Game.recompute(); await wait(0.2); await snap(); Game.buff.five = 0.0; P.god = true; Enemies.I.clear(); Game.ui.over.perks(["cooler", "chem", "thick"]); await wait(1.4); await snap(); Game.ui.over.visible = false
	Game.ui.open_museum(); await wait(0.5); Game.ui.museum._go("perk", "five"); await wait(0.5); await snap(); Game.ui.close_all(); Game.puppets.erase(99); Game.peer_perks.erase(99); q.queue_free()

func s_emotes() -> void:
	## Dances and gestures, the wheel, and what a taunt does. The other player is made of cardboard, s_emotehost has a real one.
	await _perk_stage(); var g := P.global_position; Net.is_host = true; P.god = true; var w: EmoteUi = Game.ui.wheel; var key: int = Game.KEYS.emote[0]
	var press := func(k: int, down: bool): var e := InputEventKey.new(); e.physical_keycode = k as Key; e.pressed = down; Input.parse_input_event(e)
	var push := func(v: Vector2): var e := InputEventMouseMotion.new(); e.relative = v; Input.parse_input_event(e)
	var bare := Emote.LIST.filter(func(q): return not Icons.ART.has("e_" + q[0])); check("every one has an icon", bare.is_empty()); check("every boss has an answer", BossDB.B.keys().all(func(b): return Emote.ANSWER.has(b)))
	for i in Emote.LIST.size():
		Game.stats.time += 1.0; P.emote_at = -9.0; P.yaw = PI if not Emote.dances(i) else 0.0; check("%s starts" % Emote.LIST[i][0], P.emote(i) and P.rig.act == i); P.yaw = 0.0; await wait(0.75); await snap()
		if Emote.dances(i): await wait(2.2); check("  and goes on", P.rig.act == i and P.rig.act_k == 1.0); P.bot = {KEY_W: true}; await wait(0.3); P.bot = {"x": false}; check("  until I walk", P.rig.act == -1); P.global_position = g; P.velocity = Vector3.ZERO; await wait(0.3)
		else: await wait(Emote.LASTS); check("  and ends by itself", P.rig.act == -1)
	# on the run, and with a power
	P.emote_at = -9.0; P.bot = {KEY_W: true}; await wait(0.3); P.emote(4); await wait(0.6); check("a gesture can be done on the run", P.rig.act == 4 and P.rig.calm < 0.1); await snap(); P.bot = {"fire0": true}; await wait(0.2); P.bot = {"x": false}; check("shooting ends it", P.rig.act == -1); P.global_position = g; P.velocity = Vector3.ZERO; await wait(1.2)
	# the wheel
	P.emote_at = -9.0; var yaw := P.yaw; press.call(key, true); await wait(0.3); check("the key opens the wheel", w.on and w.visible); push.call(Vector2(60, 0)); await wait(0.1); check("the mouse picks, and does not turn me", w.hot() == 2 and P.yaw == yaw); await snap()
	press.call(key, false); await wait(0.1); check("letting go does it", not w.on and P.rig.act == 2); await wait(0.6)
	press.call(key, true); await wait(0.4); press.call(key, false); await wait(0.1); check("without a direction nothing happens", P.rig.act == 2)
	press.call(key, true); await wait(0.1); press.call(KEY_7, true); await wait(0.1); press.call(KEY_7, false); press.call(key, false); await wait(0.1); check("a number picks at once, and is not drunk", P.rig.act == 6 and not w.on); await wait(0.5)
	# together
	var q := Puppet.new(); q.pid = 99; q.pname = "Pal"; q.color = 3; get_parent().add_child(q); Game.puppets[99] = q; q.visible = true; q.got = true; q.position = g + Vector3(2.6, 0, -1.0); q.position.y = World.I.height(q.position.x, q.position.z); q.tp = q.position; q.age = 0.0
	Net._run(99, "emote", [0, 0]); await wait(0.5); check("I see the friend dance", q.rig.act == 0 and Emote.partner(P) == q); press.call(key, true); await wait(0.05); press.call(key, false); await wait(0.6); check("a short press joins in", P.rig.act == 0)
	check("in time with each other", P.rig.parts.body.rotation.is_equal_approx(q.rig.parts.body.rotation) and P.rig.parts.arml.rotation.is_equal_approx(q.rig.parts.arml.rotation)); await snap(); Net._run(99, "emote", [-1, 0]); check("and when they stop I see that", q.rig.act == -1)
	for junk in [[], ["x", 0], [99, 0], [4], [1, "x"], [3, -7]]: Net._run(99, "emote", junk)
	check("nonsense does no harm", q.rig.act == 3); Net._run(99, "emote", [-1, 0]); P.bot = {KEY_W: true}; await wait(0.2); P.bot = {"x": false}; P.global_position = g; P.velocity = Vector3.ZERO
	# a taunt
	q.position = g + Vector3(8, 0, -8); q.tp = q.position; var e := mob("thug", Vector3(0, 0, -6), 900.0); var far := mob("thug", Vector3(0, 0, -40), 900.0); await wait(0.1); e._retarget(); check("monsters go for whoever is close", e.target == P)
	Net._run(99, "emote", [4, 0]); e._retarget(); far._retarget(); check("until somebody taunts them", e.target == q and Emote.dared(e) == 99); check("not those far away", Emote.dared(far) == -1); await wait(0.3); await snap()
	e.dared_t = Fx.I.now; e._retarget(); check("for a while", e.target == P); Net._run(99, "emote", [4, 0]); check("and not again right away", Emote.dared(e) == -1)
	Emote.heard.clear(); q.down = true; Net._run(99, "emote", [4, 0]); check("nobody taunts lying down", Emote.dared(e) == -1); q.down = false
	Enemies.I.clear(); var b: Enemy = Enemies.I.spawn("boss:hermit", g + Vector3(0, 0, -16), 0.0); await wait(0.2); P.pitch = 0.1; P.emote_at = -9.0; P.emote(4); await wait(1.5); check("a boss answers", Fx.I.numbers.any(func(n): return n.s == Loc.t(Emote.ANSWER.hermit))); check("and turns to me", Emote.dared(b) == P.pid); await snap()
	Enemies.I.clear(); Game.puppets.erase(99); q.queue_free()

func s_feats() -> void:
	## Absurd things to do, one after the other, and what they bring: clothes, dances, a word to the others.
	Feats.n = {}; await _perk_stage(); var g := P.global_position; Net.is_host = true; P.god = true; var said := []; Game.toast_added.connect(func(t, _c, _i, _s): said.append(t))
	var won := func(id: String, how: String) -> void: check("%s: %s" % [how, Feats.prize(Feats.row(id))], Feats.done(id) and said.any(func(t): return Feats.prize(Feats.row(id)) in t)); said.clear()
	var fall := func() -> void: P.god = false; P.iframe = 0.0; P.shaken = 0.0; P.grace = 0.0; P.hp = 1.0; P.cause = ["", ""]
	var up := func() -> void: P._get_up(1.0); P.iframe = 0.0; P.god = true; Game.run.erase("over"); Game._lost = 0.0; P.global_position = g; P.velocity = Vector3.ZERO
	check("every prize exists, and nobody has it for free", Feats.LIST.all(func(f): return f[5][1] < (Emote.LIST.size() if f[5][0] < 0 else Look.size(f[5][0])) and Feats.locked(f[5][0], f[5][1]))); check("every prize is a different one", Feats.LIST.all(func(f): return Feats.of(f[5][0], f[5][1]) == f))
	var bare := Feats.LIST.filter(func(f): return not Icons.ART.has(Feats.icon(f))); check("with an icon", bare.is_empty()); check("strangers do not wear them", range(300).all(func(_i): var l := Look.random(); return range(5).all(func(q): return Feats.of(q, l[q]).is_empty())))
	check("the wheel has the eight that everybody has", Emote.mine() == range(8))
	# nothing counts in the practice room, or with a cheat
	Game.run["cheat"] = true; Feats.add("trash"); check("a cheat does not count", not Feats.n.has("trash")); Game.run["cheat"] = false; Game.practice = true; Feats.add("trash"); check("nor does the practice room", not Feats.n.has("trash")); Game.practice = false
	# what gets you down
	Game.gold = 0; for q in [["goose", "hit", "a goose"], ["thug", "hit", ""]]:
		var e := mob(q[0], Vector3(0, 0, -5)); fall.call(); P.hurt(50.0, 0, Vector3.ZERO, e); check("down", P.down); if q[2] != "": won.call("goose", q[2])
		up.call(); Enemies.I.clear()
	check("the other one was no goose", Feats.n.get("goose") == 1.0 and not Feats.n.has("lava") and not Feats.n.has("rich"))
	for i in 3: fall.call(); P.hurt(50.0, 1, Vector3.ZERO, null, true, "lava"); up.call()
	won.call("lava", "lava"); Game.gold = 1500; fall.call(); P.hurt(50.0, 0, Vector3.ZERO, null, true); won.call("rich", "with all your money"); up.call(); Game.gold = 0
	Enemies.I.clear(); var b: Enemy = Enemies.I.spawn("boss:hermit", g + Vector3(0, 0, -16), 0.0); Game.boss = b; b.set_process(false); b.set_physics_process(false); Emote.heard.clear(); P.emote_at = -9.0; P.emote(4); await wait(0.1); fall.call(); P.hurt(50.0, 0, Vector3.ZERO, b); won.call("mouth", "all talk"); up.call()
	check("one of ten", Feats.n["fan"] == 1.0 and Feats.n["fan:hermit"] == 1.0); Feats.n["fan:hoa"] = 9.0; for i in 8: fall.call(); P.hurt(50.0, 0, Vector3.ZERO, b); up.call()
	check("another boss does not help", not Feats.done("fan") and Feats.n["fan"] == 9.0); fall.call(); P.hurt(50.0, 0, Vector3.ZERO, b); won.call("fan", "the same boss ten times"); up.call()
	# what you do
	P.emote_at = -9.0; P.emote(2); await wait(4.0); check("half a dance is not enough", not Feats.done("stage")); await wait(4.6); won.call("stage", "a dance for the boss"); check("and it is on the wheel", Emote.mine() == range(9)); Game.boss = null; Enemies.I.clear()
	Feats.n["fever"] = 299.0; await wait(1.3); won.call("fever", "dance fever"); P.bot = {KEY_W: true}; await wait(0.3); P.bot = {"x": false}
	Feats.n["roll"] = 149.0; fall.call(); P.hurt(50.0, 0, Vector3.ZERO, null, true); P.bot = {KEY_W: true}; await wait(1.4); P.bot = {"x": false}; won.call("roll", "rolling"); up.call()
	Game.drinks = {"cola": 2, "brew": 1, "rage": 1, "soup": 1}; for k in ["brew", "rage", "soup"]: Game.drink(k)
	check("three drinks", Feats.n["mix"] == 3.0); P.hp = P.max_hp; Game.drink("cola"); check("one you do not need stays closed", not Feats.done("mix")); P.hp = 5.0; Game.drink("cola"); won.call("mix", "all four"); P.hp = P.max_hp
	Feats.n["bolt"] = 4.0; Weather.I._on_event(0, ["bolt", P.global_position, 0, 0.0]); await wait(1.4); won.call("bolt", "lightning")
	Feats.now["still"] = 178.5; await wait(0.8); check("almost", not Feats.done("still")); await wait(1.2); won.call("still", "a statue"); P.global_position = g + Vector3(0, 60, 0); Feats.now["air"] = 14.0; await wait(1.3); won.call("air", "in the air"); P.global_position = g; P.velocity = Vector3.ZERO; await wait(0.3); check("landing starts it over", not Feats.now.has("air"))
	var best: String = Mods.by_rarity[4][0]; Feats.scrapped("dmg"); check("junk is junk", not Feats.done("trash")); Feats.scrapped(best); won.call("trash", "a legend for scrap")
	Feats.beat_boss(P); check("in good health it is no feat", not Feats.done("scratch")); P.hp = P.max_hp * 0.04; Feats.beat_boss(P); won.call("scratch", "barely"); P.hp = P.max_hp; Feats.n["swim"] = 1999.5; Feats.add("swim", 1.0); won.call("swim", "swimming")
	check("that was all of them", Feats.LIST.all(func(f): return Feats.done(f[0]))); check("the wheel is full", Emote.mine() == range(11))
	# kept, and told
	Game.save_me(); var was := Feats.n.duplicate(); Game._person(Worlds.read(Game.me_file)); check("saved", Feats.n == was); Feats.recall({"goose": "x", "junk": 3.0, "lava": -4.0, "swim": 12.0, "roll": INF}); check("nonsense is not", Feats.n == {"swim": 12.0}); Feats.recall(null); check("nothing is fine", Feats.n.is_empty()); Feats.n = was
	for junk in [[], [3], ["nope"], ["goose", 1]]: Net._run(99, "feat", junk)
	# the wheel with all of them
	var w: EmoteUi = Game.ui.wheel; w.open(); w.t = 1.0; w.pull = Vector2(-60, -10); await wait(0.1); await snap(); check("the last ones are on the left", w.l[w.hot()] in [8, 9]); w.shut()
	for i in [8, 9, 10]: P.emote_at = -9.0; P.emote(i); await wait(0.8); check("%s goes on" % Emote.LIST[i][0], P.rig.act == i); await snap()
	Net.cast_all("emote", [-1, 0]); Feats._won("goose"); await wait(0.6); await snap(); Feats.n = {}

func s_emotehost() -> void:
	## Pairs with s_emotejoin through a running server: the guest dances and taunts, the host has the monster.
	DirAccess.remove_absolute(code_file()); await _perk_stage(); Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); go(0, 330); Enemies.I.paused = true; P.god = true
	while Game.puppets.is_empty(): await wait(0.1)
	var q: Puppet = Game.puppets.values()[0]; var t := 0.0; while q.rig.act != 2 and t < 20.0: await wait(0.05); t += 0.05
	check("the host sees the guest dance", q.rig.act == 2); P.emote(2); t = 0.0
	while q.rig.act != -1 and t < 10.0: await wait(0.05); t += 0.05
	check("and stop", q.rig.act == -1); go(0, 330); var e := mob("thug", Vector3(0, 0, -4), 90000.0); await wait(0.2); e._retarget(); check("the monster is after the host", e.target == P); t = 0.0
	while Emote.dared(e) != q.pid and t < 10.0: await wait(0.05); t += 0.05
	e._retarget(); check("the taunt of the guest works on the host", e.target == q); await wait(1.5); Net.leave()

func s_gaghost() -> void:
	## Pairs with s_gagjoin through a running server: the guest tries what holds monsters up on the ones the host moves, and both help each other.
	DirAccess.remove_absolute(code_file()); await _perk_stage(); Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	Enemies.I.paused = true; P.god = true; go(0, 330); var es := []; for i in 6: es.append(mob("thug", Vector3(-10.0 + i * 4.0, 0, -9), 90000.0))
	_signal(Net.room); while Game.puppets.is_empty(): await wait(0.1)
	var q: Puppet = Game.puppets.values()[0]; var is_so := [func(e): return e.asleep, func(e): return e.quiet, func(e): return e.small, func(e): return e.lost, func(e): return e.rooted, func(e): return e.aloft]; var got := {}
	await _until(func(): return range(6).filter(func(i): return is_so[i].call(es[i])).map(func(i): got[i] = true).size() > -1 and got.size() == 6, 30.0); check("what the guest does to six monsters happens at the host %s" % [got.keys()], got.size() == 6)
	check("the guest is out of sight", await _until(func(): return Gags.I.hidden(q.pid), 15.0)); var e: Enemy = es[2]; e._retarget(); check("and nobody goes for them", e.target != q)
	for k in es: k.def = k.def.duplicate(); k.def.ai = "none"; k.scared_t = 0.0      # they stand still from here on, or they walk out of the way of a train
	await _awaits("cheer"); P.hurry_t = 0.0; check("the frenzy of the guest is for the host as well", await _until(func(): return P.hurry_t > 5.0, 10.0)); await _awaits("train"); var hp: float = es.reduce(func(n, k): return n + k.hp, 0.0)
	check("the train of the guest hits what the host moves", await _until(func(): return es.reduce(func(n, k): return n + k.hp, 0.0) < hp - 100.0, 12.0)); P.yaw = 0.0; P.pitch = 0.0; Game.powers[0].set_slots(["wall"]); Game.touch(); P.bot = {"fire0": true}; await wait(0.3); P.bot = {"x": false}; await wait(3.0); _signal("bye"); await wait(1.0); Net.leave()

func s_gagjoin() -> void:
	await _perk_stage(); await wait(0.8); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2); Net.join(Net.default_url(), FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	P.god = true; P.bot = {"x": false}; await _until(func(): return Enemies.I.units.filter(func(e): return e.type == "thug").size() >= 6 and not Game.puppets.is_empty(), 15.0); await wait(0.5)
	var es: Array = Enemies.I.units.filter(func(e): return e.type == "thug" and e.position.distance_to(Vector3(0, e.position.y, 321)) < 14.0); es.sort_custom(func(a, b): return a.eid < b.eid); check("the guest sees six of them (%d)" % es.size(), es.size() == 6)
	var is_so := [func(e): return e.asleep, func(e): return e.quiet, func(e): return e.small, func(e): return e.lost, func(e): return e.rooted, func(e): return e.aloft]; var ids := ["ooo", "cease", "downsized", "traffic", "webs", "levit"]; var ok := []
	var cast := func(id: String) -> void: Game.powers[0].set_slots([id]); Game.touch(); var p: Power = Game.powers[0]; p.reset(); p.mana = 500.0; p.wait_cast = 0.0; p.wait_rech = 0.0; P.bot = {"fire0": true}; await wait(0.2); P.bot = {"x": false}
	P.pitch = 1.2; await cast.call("spark"); await wait(0.6)
	for i in 6:
		for _try in 4:      # aiming is not what this is about
			if ids[i] in ok: break
			go(es[i].position.x, es[i].position.z + 5.0); P.yaw = 0.0; await wait(0.5); face(es[i].center()); await wait(0.2); await cast.call(ids[i]); if await _until(func(): return is_so[i].call(es[i]), 1.5): ok.append(ids[i])
	check("and what they do to them shows here %s" % [ok], ok.size() == 6); go(8, 336); await wait(0.4); await cast.call("veil"); check("out of sight", P.veil_t > 0.0); await wait(1.5)
	_signal("cheer"); go(3, 331); await wait(0.8); await cast.call("frenzy"); await wait(1.0); _signal("train"); go(0, 334); await wait(0.6)
	for _k in 3: face(es[2].center()); await wait(0.2)      # the camera swings around with every turn
	await cast.call("train")
	await _awaits("bye"); check("the wall of the host stands here too", not Gags.I.walls.is_empty()); await wait(0.5)

func s_emotejoin() -> void:
	await _perk_stage(); await wait(0.8)
	while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2); Net.join(Net.default_url(), FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	go(3, 331); P.god = true; var t := 0.0; while (Game.puppets.is_empty() or not Game.puppets.values()[0].got) and t < 10.0: await wait(0.1); t += 0.1
	var q: Puppet = Game.puppets.values()[0]; await wait(1.0); check("the guest dances", P.emote(2)); t = 0.0; while q.rig.act != 2 and t < 10.0: await wait(0.05); t += 0.05
	check("and sees the host join in", q.rig.act == 2); await wait(0.5); P.bot = {KEY_S: true}; await wait(0.3); P.bot = {"x": false}; check("walking away ends it", P.rig.act == -1); t = 0.0
	while Enemies.I.units.is_empty() and t < 10.0: await wait(0.1); t += 0.1
	await wait(1.0); check("the guest taunts", P.emote(4)); await wait(1.5)

func s_fold() -> void:
	## What bosses leave you to choose waits on one button of the build page, for as long as you like. Nothing opens by itself.
	var o: OverUi = Game.ui.over; var b: BuildUi = Game.ui.build; var tap := func(k: int): for on in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k as Key; e.pressed = on; Input.parse_input_event(e)
	var burnt := func() -> bool: P.hp = 80.0; P.iframe = 0.0; P.hurt(5.0, Mods.FIRE, Vector3.ZERO, null, true, "burn"); return P.hp < 80.0
	var button := func() -> Array: return b.areas.filter(func(a): return a[1] == "choose")
	var click := func():
		b.mouse = button.call()[0][0].get_center(); b._down(b._at(b.mouse)); b._up(b._at(b.mouse))
	var key: int = Game.KEYS.perk[0]; go(0, 330); Enemies.I.clear(); Enemies.I.paused = true; P.max_hp = 100.0; Game.perks = []; Game.owed = 0; Game.gold = 500; Game.my_bosses = {}; Game.bosses_down = {}
	Game.ui.open_build(); await wait(0.5); check("no button without a choice", button.call().is_empty() and not Game.ui.unfold()); Game.ui.close_all()
	P.god = true; var at := P.global_position; for id in ["hermit", "oldgrowth"]: Enemies.I.spawn("boss:" + id, at + Vector3(0, 0, -30), 0.0).intro = 0.0; await _see_off(); await wait(0.3)
	await wait(4.5); check("two bosses, two choices, and nothing opens by itself", Game.owed == 2 and not o.visible and not Game.ui_open); await snap(); P.god = false
	Game.ui.open_build(); await wait(0.6); check("both on one button", button.call().size() == 1 and Game.choices() == 2); await snap()
	click.call(); await wait(0.9); check("which opens the tickets of one", o.visible and not b.visible and o.choices.size() >= 3); await snap(); var l: Array = o.choices.duplicate()
	tap.call(KEY_ESCAPE); await wait(0.5); check("Esc puts them back, on the build page", not o.visible and b.visible and Game.ui_open and o.waiting() == l and Game.owed == 2)
	click.call(); await wait(0.7); check("the same ones again", o.visible and o.choices == l); o.choices[0] = "vits"; o._choose(0); await wait(1.2)
	check("one chosen: back on the build page, with one left", Game.perks == ["vits"] and Game.owed == 1 and not o.visible and b.visible and button.call().size() == 1); await snap()
	Game._unpack(Game._pack()); check("a reload keeps what is waiting", Game.owed == 1); Game.ui.close_all(); await wait(0.3)
	Game.ui.open_build(true); await wait(0.4); click.call(); await wait(0.6); o._fold(); await wait(0.3); check("from the pause menu time stays stopped", b.visible and b.calm and get_tree().paused); Game.ui.close_all(); await wait(0.3)
	# without the page
	l = o.waiting(); tap.call(key); await wait(0.6); check("the key opens them from anywhere", o.visible and o.choices == l); tap.call(key); await wait(0.3); check("and puts them away again", not o.visible and not Game.ui_open and o.waiting() == l)
	# as in a room, where nothing waits for you
	Net.online = true; Game.ui.unfold(); await wait(0.6); check("in a room they are no shield", o.visible and burnt.call() and P.can_be_hit()); await snap()
	P.down = true; await wait(0.3); check("going down puts them away", not o.visible and not b.visible and not Game.ui.unfold() and not o.waiting().is_empty()); P.down = false; P.hp = 100.0; Net.online = false
	# another boss falls in the meantime, and it was THE ALGORITHM. What is taken is named, because Second Opinion would leave one more to choose
	Game.owed = 2; Game.deals = [2]; Game.ui.unfold(); await wait(0.6); o.choices[0] = "crit"; o._choose(0); check("the choice after it keeps its own tickets", Game.owed == 1 and Game.deals == [1]); await wait(1.2); check("and waits its turn", not o.visible and not Game.ui_open)
	var id: String = "merge:fire:dmg"; o.keep([id, "core:0:slot"]); check("what still fits stays", not Game.stale(o.waiting())); Game.perks = ["vits"]; o.keep(["vits", "crit"]); Game.ui.unfold(); await wait(0.3); check("what you have by now is dealt again", o.visible and not "vits" in o.choices)
	await wait(0.6); o.choices[0] = "thick"; o._choose(0); await wait(1.0); check("chosen, and nothing is left over", Game.owed == 0 and o.waiting().is_empty() and not o.visible and not Game.ui_open)

func s_teamhost() -> void:
	## Pairs with s_teamjoin through a running server. The host has the perks and the monsters, the guest the water.
	DirAccess.remove_absolute(code_file()); await _perk_stage(); Enemies.I.paused = true
	Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); go(0, 330); Enemies.I.paused = true; P.god = true; P.yaw = 0.0; Game.perks = ["cooler", "project", "potluck", "budget", "five", "aid"]; Game.touch()
	while Game.puppets.is_empty(): await wait(0.1)
	var id: int = Game.puppets.keys()[0]; var q: Puppet = Game.puppets[id]; var t := 0.0; while not Game.has_perk(id, "lead") and t < 8.0: await wait(0.1); t += 0.1
	var e := Enemies.I.spawn("thug", Vector3(0, World.I.height(0, 320), 320), 0.0, -1, [""]); e.maxhp = 90000.0; e.hp = 90000.0; t = 0.0
	while (Team.who(e, Mods.WET).is_empty() or not e.st & Mods.WET) and t < 8.0: await wait(0.1); t += 0.1      # the water is seen at once, that it is wet comes with the word of the guest
	check("the host sees who soaked it", Team.who(e, Mods.WET) == [id]); Combat.I.hits.clear(); Combat.I.raw_damage(e, 100.0, Mods.ZAP, Vector3.ZERO, e.center(), Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)); var d: float = Combat.I.hits[0][1]; check("lightning of the host on the water of the guest: %d" % d, d > 370.0); await snap()
	t = 0.0; while e.target != q and t < 3.0: e._retarget(); await wait(0.1); t += 0.1
	check("monsters go for the guest, who leads", e.target == q)
	t = 0.0; while q.hp > 60.0 and t < 6.0: await wait(0.1); t += 0.1
	P.heal(P.max_hp * 0.8, true); t = 0.0; while q.hp < 45.0 and t < 4.0: await wait(0.1); t += 0.1
	check("what heals the host heals the guest (%d)" % q.hp, q.hp >= 45.0)
	var a := Enemies.I.spawn("rat", Vector3(4, World.I.height(4, 322), 322), 0.0, -1, [""]); await wait(0.4); Enemies.I.kill(a, P.pid); await wait(0.4)
	P.global_position = q.global_position + Vector3(0, 0.3, 4); P.yaw = 0.0; await wait(0.4); P.bot = {KEY_W: true}; await wait(0.05); P._dash(); await wait(0.3); P.bot = {"x": false}; check("a hand to slap", Game.buff.five > 4.0); await snap()
	t = 0.0; while not q.down and t < 6.0: await wait(0.1); t += 0.1
	P.global_position = q.global_position + Vector3(0, 0.3, 4.6); P.bot = {KEY_F: true}; t = 0.0; while q.down and t < 4.0: await wait(0.05); t += 0.05
	P.bot = {"x": false}; check("the guest is up again after %.1f s" % t, t < 1.6); await wait(2.0); Net.leave()

func s_teamjoin() -> void:
	await _perk_stage(); await wait(0.8)
	while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.2); Net.join(Net.default_url(), FileAccess.get_file_as_string(code_file()), "Joiny", 2); while not Net.online: await wait(0.1)
	go(3, 331); P.yaw = 0.0; P.god = true; equip(0, ["water"], {"spread": 0.0, "delay": 0.2, "rech": 0.2}); equip(1, []); Game.perks = ["lead"]; Game.touch(); var t := 0.0
	while Enemies.I.units.is_empty() and t < 12.0: await wait(0.1); t += 0.1
	check("the guest sees the monster", Enemies.I.units.size() == 1); t = 0.0; var wet := 0
	while wet < 8 and t < 7.0: face(Enemies.I.units[0].center()); P.bot = {"fire0": true}; await wait(0.1); t += 0.1; wet += int(Enemies.I.units[0].st & Mods.WET != 0)
	P.bot = {"x": false}; check("the guest soaks it (%.1f s)" % t, wet > 0); await wait(1.5); var fed := false; var clap := false; var full := false; P.hp = 10.0; var w: Power = Game.powers[0]; w.set_pot(w.pot.merged({"regen": 0.0}, true)); w.mana = 0.0; t = 0.0
	while t < 9.0 and not clap: await wait(0.05); t += 0.05; fed = fed or P.hp > 40.0; full = full or w.mana > 1.0; clap = Game.buff.five > 0.0
	check("the guest is fed", fed); check("a kill of the host gives the guest mana (%d)" % w.mana, full); check("the guest feels the slap", clap); P.velocity = Vector3.ZERO
	P.god = false; P._die(); P.dead_t = 99.0; t = 0.0; while P.down and t < 8.0: await wait(0.05); t += 0.05
	check("picked up with all HP (%d of %d)" % [P.hp, P.max_hp], not P.down and P.hp >= P.max_hp - 1.0)

func s_statics() -> void:
	## The nine new statics, one after the other, on real monsters.
	await _perk_stage(); Game.settings.numbers = true
	for id in ["brim", "venom", "short", "camp", "popcorn", "cloud", "well", "nest", "mine"]:
		own([]); for z in Combat.I.zones: z.ttl = 0.0
		var l := []; for q in [Vector3(-3, 0, -9), Vector3(0, 0, -10.5), Vector3(3, 0, -9)]: l.append(mob("dummy" if id != "well" else "thug", q, 9000.0)); 
		await wait(0.1); marks = 0; var at := P.global_position + Vector3(0, 1.0, -9 if id != "mine" else -5); var n0 := (l[0].position as Vector3).distance_to(l[2].position)
		P.send([0, [{}, [[Mods.get_mod(id).i, 0, 0.0, null]], []], at, Vector3(0, 0, -1), 5, 1.0, 1.0, 1.0, 0.0, 0.0], {})
		if id == "mine": await wait(0.9); check("mine waits", marks == 0 and Combat.I.projs.size() == 1); mob("dummy", Vector3(0, 0, -5)); await wait(0.12); await snap(); await wait(0.2)
		else: await wait(0.45 if id != "nest" else 1.6); await snap(); await wait(1.6)
		if id == "well": var n1 := (l[0].position as Vector3).distance_to(l[2].position); check("well drags them together (%.1f > %.1f m)" % [n0, n1], n1 < n0 - 1.5)
		check("%s: %d hits" % [id, marks], marks > (1 if id != "mine" else 0))

func s_daily() -> void:
	## Every silly rule of the day: which one it is, that monsters wear it, and that it comes off again.
	var K: Array = Daily.RULES.keys(); var d0 := Daily.day(); var run: Array = range(d0, d0 + 400).map(func(d): return Daily.of(d)); check("everybody gets the same one", run == range(d0, d0 + 400).map(func(d): return Daily.of(d)))
	check("never the same two days in a row", range(399).all(func(i): return run[i] != run[i + 1])); check("and all of them come up", K.all(func(k): return k in run.slice(0, K.size() * 2))); check("scripted games have none", Daily.now == "" and Daily.today() == "")
	await _perk_stage(); P.god = true; var home := P.global_position; var kinds := ["thug", "rat", "goose", "drone", "roomba", "suit"]; var g0 := 0.0
	for k in [""] + K:
		Daily.hear(k); go(home.x, home.z); P.velocity = Vector3.ZERO; P.pitch = -0.05; P.yaw = 0.0; await wait(0.4); var es := []
		for i in kinds.size(): var e := mob(kinds[i], Vector3((i - 2.5) * 2.3, 2.2 if kinds[i] == "drone" else 0.0, -10.0), 200.0); e.yaw = PI; e.def = e.def.duplicate(); e.def.ai = "none"; e.shown = 3.0; es.append(e)
		await wait(0.7); var e: Enemy = es[0]; var t := e.rig
		match k:
			"heads": check("heads: theirs and yours", t.parts.head.scale.x > 2.0 and P.rig.parts.head.scale.x > 1.5 and es[3].rig.stage.scale.x > 1.3)
			"moon": check("moon: half the gravity", Daily.grav(1.0) == 0.5 and Daily.grav(0.4) == 0.4)
			"flip": var low: float = t.parts.head.global_position.y - e.position.y; check("flip: the head is at the bottom (%.1f m)" % low, low < 0.6 and t.parts.legl.global_position.y > e.position.y + 0.6)
			"party": check("party: a hat for everybody", es.all(func(q): return q.rig.hat != null))
			"names": check("names: %s" % e.title(), es.all(func(q): return q.title() == "Kevin"))
			"paper": check("paper: flat", absf(t.stage.basis.determinant()) < 0.1)
			"disco": check("disco: they change colour", t.mat.get_shader_parameter("tint") != Color.WHITE)
		if k in ["party", "gas", "polite"]: for q in es: q.rig_wind(0.3)
		if k in ["party", "gas"]: for q in es.slice(0, 4): q.take(1e6, 0, Vector3(0, 4, -8), 1)
		if k in ["party", "gas"]: check(k + ": they are gone", es.slice(0, 4).all(func(q): return not is_instance_valid(q) or q.dead)); await wait(0.5)
		await snap()
		if k == "kick" or k == "": Enemies.I.clear(); await wait(0.1); e = mob("thug", Vector3(0, 0, -6), 1e6); e.def = e.def.duplicate(); e.def.sp = 0.0; e.idle_t = 99.0; var z := e.position.z; e.take(1.0, 0, Vector3(0, 0, -9), 1); await wait(1.2); var far := absf(e.position.z - z); print("  pushed %.1f m" % far); if k == "": g0 = far
		if k == "kick": check("kick: farther than usual", g0 > 0.5 and absf(e.position.z - (home.z - 6.0)) > g0 * 2.0)
		if k in ["hop", "spin"]:      # these only show while they walk
			Enemies.I.clear(); await wait(0.1); var top := 0.0; var turned := 0.0; es = []; for i in 4: var q := mob("suit" if i % 2 else "thug", Vector3((i - 1.5) * 4.0, 0, -22.0), 1e6); q.provoked = true; q.idle_t = 99.0; es.append(q)
			for i in 26: await wait(0.05); for q in es: top = maxf(top, q.position.y - World.I.height(q.position.x, q.position.z, q.position.y)); if q.rig.stage: turned = maxf(turned, fposmod(q.rig.stage.rotation.y, TAU))
			check("%s: hop %.1f m, turn %.1f" % [k, top, turned], top > 0.6 if k == "hop" else turned > 3.0); await snap()
		if k == "moon":
			var up := 0.0; var was: float = P.global_position.y; P.jbuf = 0.14; for i in 30: await wait(0.05); up = maxf(up, P.global_position.y - was)
			check("moon: you jump %.1f m" % up, up > 4.0)
		Enemies.I.clear()
	var e := mob("thug", Vector3(0, 0, -9), 200.0); e.def = e.def.duplicate(); e.def.ai = "none"
	for k in K: Daily.hear(k); await wait(0.12)
	Daily.hear(""); await wait(0.2); check("it all comes off again", e.rig.hat == null and e.rig.parts.head.scale == Vector3.ONE and e.rig.stage.transform == Transform3D.IDENTITY and P.rig.parts.head.scale == Vector3.ONE and e.title() != "Kevin" and e.rig.mat.get_shader_parameter("tint") == Color.WHITE)
	Daily.hear("nonsense"); check("a rule from another version is left out", Daily.now == ""); Daily.hear("names"); check("whoever comes in hears it", Game._state().daily == "names"); var b := Enemies.I.spawn("boss:gridlock", P.global_position + Vector3(0, 0, -40), 1.0); check("the boss as well: " + b.title(), b.title() == "Kevin"); await wait(0.2)

func s_dailylook() -> void:
	## The title and the pause menu. Run it with --daily=<rule>.
	var m := get_parent(); Game.settings.daily = true; m.to_title(); await wait(1.2); await snap(); m.start("solo", ""); await wait(1.0); P = Game.player; P.god = true; await snap(); Game.ui.open_pause(); await wait(0.8); await snap(); Game.ui.menu._side("settings"); await wait(0.6); await snap()

func s_dailyhost() -> void:
	## Pairs with s_dailyjoin through a running server: the host's rule counts, and changes for both.
	DirAccess.remove_absolute(code_file()); await _perk_stage(); Daily.hear("heads"); Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); while Game.puppets.is_empty(): await wait(0.1)
	await wait(3.0); check("the friend has a big head here", Game.puppets.values()[0].rig.parts.head.scale.x > 1.5); Daily.turn(false); await wait(0.5); check("off for the host", Daily.now == ""); while not Game.puppets.is_empty(): await wait(0.1)

func s_dailyjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); var m := get_parent(); m.to_title(); m.start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	var t := 0.0; while Daily.now != "heads" and t < 5.0: await wait(0.1); t += 0.1
	check("the rule is the host's", Daily.now == "heads"); await wait(0.3); check("the host has a big head here", Game.puppets.values()[0].rig.parts.head.scale.x > 1.5); Daily.turn(true); await wait(0.2); check("only the host can change it", Daily.now == "heads")
	t = 0.0; while Daily.now != "" and t < 8.0: await wait(0.1); t += 0.1
	check("off for both", Daily.now == ""); await wait(0.3)

func s_recoil() -> void:
	## On the ground, in the air, straight down, and the four modifiers.
	await _perk_stage(); var got := {}
	var kick := func(build: Array, up: float, pitch: float) -> Vector3:
		go(0, 330, up); own([]); equip(0, build, {"spread": 0.0, "delay": 0.05, "rech": 0.05}); P.pitch = pitch; P.yaw = 0.0; await get_tree().physics_frame; await get_tree().physics_frame; var v := P.velocity; await get_tree().process_frame; P._fire(0, Game.powers[0], 0); return P.velocity - v
	for q in [["spark", ["spark"]], ["buck", ["buck"]], ["sedan", ["sedan"]], ["static", ["camp"]], ["up", ["rc_up", "buck"]], ["off", ["rc_off", "buck"]], ["rev", ["rc_rev", "buck"]]]:
		got[q[0]] = await kick.call(q[1], 12.0, 0.0); print("%s pushes %s" % [q[0], got[q[0]].snapped(Vector3.ONE * 0.1)])
	check("shots push back, big ones more", got.spark.z > 0.3 and got.buck.z > 4.0 and got.sedan.z > 12.0); check("statics do not", absf(got["static"].z) < 0.3); check("Kickback adds, Shock Absorber cancels", got.up.z > 12.0 and absf(got.off.z) < 0.3); check("Reverse Gear pulls", got.rev.z < -4.0)
	var g: Vector3 = await kick.call(["buck"], 0.0, 0.0); await wait(0.25); check("your feet hold on the ground", P.is_on_floor()); go(0, 330); await wait(0.3); var from := P.global_position.z
	for i in 5: P.fire_t = 9.0; Game.powers[0].wait_cast = 0.0; Game.powers[0].wait_rech = 0.0; P._fire(0, Game.powers[0], 0); await wait(0.1)
	await wait(0.3); check("five shots slide you %.1f m" % (P.global_position.z - from), P.global_position.z - from > 0.05 and P.global_position.z - from < 4.0)
	go(0, 330); equip(0, ["rc_up", "nail"], {"spread": 0.0, "delay": 0.1, "rech": 0.1}); P.pitch = -1.45; await wait(0.2); var top := P.global_position.y; var y0 := top; P.bot = {"fire0": true}
	for i in 25: await wait(0.1); top = maxf(top, P.global_position.y); if i == 14: await snap()
	check("Kickback at your feet makes you fly (%.0f m)" % (top - y0), top - y0 > 6.0); check("but not without limit (%.0f m/s)" % P.velocity.length(), P.velocity.length() < 40.0); P.bot = {"x": 1}
	var m := get_parent(); m.to_title(); await wait(0.3); var u: Ui = Game.ui; u.open_museum(); await wait(2.2); for q in [["cloud", Mods.T.STATIC], ["sedan", Mods.T.PROJ], ["rc_dmg", Mods.T.MOD], ["refresh", Mods.T.META]]: u.museum._go("mod", q[0]); u.museum.filter = q[1]; await wait(0.5); await snap()
	u.museum._press(u.museum._hit("try")); await wait(0.9); Game.ui.build.filter = Mods.T.STATIC; await wait(0.4); await snap()

func s_updraft() -> void:
	## It gets you onto a roof, and nobody into the air for good: not with what everybody starts with, and not with mana to waste.
	await _perk_stage(); var go_up := func(pot: Dictionary) -> Array:
		go(0, 330); own([]); equip(0, ["lift"]); Game.powers[0].pot = pot; Game.powers[0].reset(); await wait(0.6); var y0: float = P.global_position.y; var top := 0.0; var air := 0.0; var most := 0.0; P.bot = {"fire0": true}
		for i in 300: await get_tree().physics_frame; top = maxf(top, P.global_position.y - y0); air = 0.0 if P.is_on_floor() else air + get_physics_process_delta_time(); most = maxf(most, air)
		P.bot = {"x": 1}; await wait(2.5); return [top, most]
	var a: Array = await go_up.call(Mods.starter_potential(Mods.LATENT)); check("a starter lifts you %.1f m, for %.1f s at a time" % a, a[0] > 6.0 and a[0] < 13.0 and a[1] < 4.0)
	var rich := Mods.starter_potential(Mods.LATENT); rich.mana = 99999; rich.regen = 9999; rich.delay = 0.05; rich.rech = 0.05
	a = await go_up.call(rich); check("and all the mana there is %.1f m, for %.1f s" % a, a[0] > 6.0 and a[0] < 14.0 and a[1] < 4.0)

func s_family() -> void:
	## Damage, crit and speed modifiers on a dummy that keeps score.
	await _perk_stage(); var hits := {}; var last := [0.0]; var one := func(build: Array, pre := []) -> float:
		own([]); await get_tree().physics_frame; var m := mob("dummy", Vector3(0, 0, -9)); await wait(0.12)
		if not pre.is_empty(): m.wet = pre[0]; m.oil = pre[1]; m.chill = pre[2]; m.tox = pre[3]; await wait(0.05)
		Combat.I.hits.clear(); Game.stats.best = 0.0; equip(0, build, {"spread": 0.0, "casts": 1}); face(m.center()); await wait(0.15); P._fire(0, Game.powers[0], 0); await wait(0.45); return Game.stats.best
	seed(4)
	for q in [["plain", ["nail"]], ["dmg2", ["dmg2", "nail"]], ["dmg3", ["dmg3", "nail"]], ["burn", ["dmgm", "nail"]], ["mach", ["mach", "nail"]], ["mach fast", ["fast2", "mach", "nail"]], ["decel", ["decel", "nail"]]]: hits[q[0]] = await one.call(q[1]); print("%s: %.0f" % [q[0], hits[q[0]]])
	check("damage tiers add up", hits.dmg2 >= hits.plain + 20.0 and hits.dmg3 >= hits.dmg2 + 40.0); check("All-Nighter pays off", hits.burn > hits.plain + 60.0); check("Speeding Ticket likes speed", hits["mach fast"] > hits.mach + 5.0 and hits.mach > 15.0)
	for q in [["critoil", [0.0, 5.0, 0.0, 0.0]], ["critice", [0.0, 0.0, 0.6, 0.0]], ["crittox", [0.0, 0.0, 0.0, 5.0]]]: var v: float = await one.call([q[0], "sign"], q[1]); check("%s crits (%.0f)" % [q[0], v], v >= 115.0)
	var x: float = await one.call(["critx", "critoil", "sign"], [0.0, 5.0, 0.0, 0.0]); check("Overkill makes it 4x (%.0f)" % x, x >= 230.0)
	var m := get_parent(); m.to_title(); await wait(0.3); var u: Ui = Game.ui; u.open_museum(); await wait(2.2); for id in ["light", "critx", "dmgm"]: u.museum._go("mod", id); u.museum.filter = Mods.T.MOD; await wait(0.5); await snap()

func s_cross() -> void:
	## The crosshair with real shots: every hit throws it apart, a hail of criticals is one steady mark, and a power that is ready again says so.
	await _perk_stage(); var h: Hud = Game.ui.hud; mob("dummy", Vector3(0, 0, -7)); await wait(0.3); face(Enemies.I.units[0].center())
	equip(0, ["spark"], {"spread": 0.0, "delay": 0.6, "rech": 0.6, "always": "", "affix": {}}); marks = 0; var ready := 0; var was := 9.0; var t := 0.0; P.bot = {"fire0": true}
	while t < 2.6: await get_tree().process_frame; t += get_process_delta_time(); ready += int(h.ready_t[0] < was); was = h.ready_t[0]
	check("%d hits are marked" % marks, marks >= 2); check("ready again %d times" % ready, ready >= 1 and ready <= 5); await snap()
	var opens := func(build: Array, base: float) -> float:
		P.bot = {"x": false}; await wait(0.8); equip(0, build, {"spread": base, "delay": 0.05, "rech": 0.05, "always": "", "affix": {}}); P.bloom = 0.0; P._fire(0, Game.powers[0], 0); return P.bloom
	var o := []; for q in [[["laser"], 0.0], [["spark"], 0.0], [["spark"], 10.0], [["jitter", "spark"], 0.0], [["rc_up", "spark"], 0.0], [["rc_up", "jitter", "spark"], 0.0], [["buck"], 0.0]]: o.append(await opens.call(q[0], q[1])); if q[0][0] == "buck": await get_tree().process_frame; await snap()
	print("the crosshair opens by ", o.map(func(q): return snappedf(q, 0.1))); check("spread and recoil open the crosshair", o[0] < o[1] and o[1] < o[2] and o[2] < o[3] and o[1] < o[4] and o[3] < o[5] and o[4] < o[5] and o[1] < o[6] and o[5] < Player.OPEN_TOP)
	P.bot = {"x": false}; await wait(1.8); check("it closes again", P.bloom < 0.1); check("nothing left to wait for", h.left_was[0] == 0.0 and h.crit_a > 0.2)
	equip(0, ["crit2", "crit2", "crit2", "spark"], {"spread": 0.0, "delay": 0.05, "rech": 0.05, "always": "", "affix": {}}); P.bot = {"fire0": true}; await wait(0.8); await snap(); P.bot = {"x": false}; await wait(0.3); Game.hitmark.emit(true); await wait(0.08); var gone := 0; var again := 0; was = h.crit_a; t = 0.0
	while t < 1.2: Game.hitmark.emit(true); await get_tree().process_frame; t += get_process_delta_time(); gone += int(h.crit_a >= Hud.CRIT); again += int(h.crit_a < Hud.SLAM * 0.5 and was > Hud.SLAM); was = h.crit_a
	check("the mark of a hail of criticals stays up (%d gone, %d from the start)" % [gone, again], gone == 0 and again == 0 and h.crit_n > 3); await snap()
	# the ones to choose from
	var u: Ui = Game.ui; var m: MenuUi = u.menu; var st: Dictionary = Game.settings; P.bot = {"x": false}; u.open_pause(); m._side("settings"); await wait(0.3); m._press(m._hit("page4")); await wait(0.4); m.hover = "page4"; m.kb = true; _reach(m, "the crosshairs"); await snap()
	for q in Reticle.ALL: m._press(m._hit("cross_" + q[0])); check("%s can be chosen" % q[1], st.cross == q[0])
	Game.save_me(); st.cross = "needles"; Game._person(Worlds.read(Game.me_file)); check("and is still there the next time you play", st.cross == Reticle.ALL[-1][0]); u.close_all()
	for q in Reticle.ALL.map(func(r): return r[0]) + ["gone", 3.0, null]: st.cross = q; h.queue_redraw(); await wait(0.1); await snap()
	check("nobody is left without one", Reticle.row("gone") == Reticle.ALL[0] and Reticle.row(3.0) == Reticle.ALL[0]); st.cross = "needles"

func _goal(w: int, k: String) -> Dictionary:
	## The wave w, asking for k. Returns what it asks for.
	Goals.next = k; Waves.I._fight(w); await wait(0.3); return Waves.I.s.get("goal", {})
func s_goals() -> void:
	## Waves that want something else than everybody dead: a circle, a runner, a machine.
	P.god = true; P.bot = {"x": false}; await _wave(12); var W := Waves.I; var G := Goals.I
	W._fight(12); check("a scripted game has none unless it asks", not W.s.has("goal"))
	var g := await _goal(12, "hold"); var at: Vector3 = g.p; check("a circle, inside the ring and dry (%.0f m from the middle)" % at.distance_to(W.s.c), g.k == "hold" and Waves._free(at) and Waves._flat(at).distance_to(Waves._flat(W.s.c)) < W.s.r - Goals.HOLD_R)
	P.global_position = at + Vector3(Goals.HOLD_R + 3.0, 0.4, 0); await wait(1.0); check("outside of it nothing happens", W.s.goal.have == 0.0); await snap()
	var paid := W.s.left as int; check("everybody comes", await _until(func(): _wipe(); return W.s.left <= 0, 40.0)); _wipe(); await wait(1.0); check("beating them does not end it", W.s.ph == "fight")
	check("more of them come", await _until(func(): return W.alive() > 0, 8.0)); var e: Enemy = Enemies.I.units.filter(Waves.here)[0]; check("with empty pockets", e.bare)
	var coins := Game.gold + Game.drops.items.size(); var dry := Game.dry; _wipe(); await wait(0.3); check("really", Game.dry == dry and paid > 0)
	P.global_position = at + Vector3.UP * 0.4; await wait(2.0); check("in the circle it fills (%.1f s)" % W.s.goal.have, W.s.goal.have > 1.5 and W.s.goal.have < 2.6); await snap(); W.s.goal.have = W.s.goal.need - 0.5; check("full: the wave is over", await _until(func(): return W.s.ph == "break", 3.0)); await wait(0.2); check("whoever is left goes home", W.alive() == 0); check("and there is a drink with the prize", Game.drops.items.any(func(d): return Game.drinks.has(d.it)) or Game.drinks.values().max() > 0); await snap()
	# the runner
	g = await _goal(14, "hunt"); check("the runner is the first to come", await _until(func(): return int(W.s.goal.eid) > 0, 8.0)); var r := Goals.runner(W.s.goal); check("an elite with legs (%s)" % r.type, r.elite >= 0 and EnemyDB.E[r.type].ai in EnemyDB.RUNS)
	var near := INF; var way := 0.0; var last := r.position; for i in 60: await wait(0.1); way += last.distance_to(r.position); last = r.position; near = minf(near, r.position.distance_to(P.global_position))
	check("it runs (%.0f m in 6 s, never closer than %.0f m)" % [way, near], way > 18.0); check("and stays in the ring", Waves.inside(r.position)); face(r.center()); await wait(0.2); await snap(); r.take(1e12, 0, Vector3.ZERO, 1); check("caught: the wave is over", await _until(func(): return W.s.ph == "break", 3.0)); check("the others leave", W.alive() == 0)
	g = await _goal(17, "hunt"); await _until(func(): return int(W.s.goal.eid) > 0, 8.0); var items := Game.drops.items.size(); var before := Game.gold; W.s.goal.have = W.s.goal.need; check("too late: it goes on", await _until(func(): return W.s.ph == "break", 3.0)); await wait(1.0); check("without a prize", Game.drops.items.size() <= items and Game.gold == before and W.paid == 17); await snap()
	# the machine
	g = await _goal(19, "guard"); P.global_position = W.s.c + Vector3(0, 0.4, 9); await wait(0.5); check("a machine stands there", G.relics().size() == 1); face(G.relics()[0].center()); await wait(0.3); await snap(); check("nobody walks through it", not Combat.I._ray(W.s.c + Vector3(0, 1, 6), W.s.c + Vector3(0, 1, 0), 8).is_empty())
	await _until(func(): return W.alive() >= 4, 12.0); check("they go for it", await _until(func(): return Enemies.I.units.any(func(q): return q.target is Goals.Relic), 6.0)); e = Enemies.I.units.filter(func(q): return q.target is Goals.Relic)[0]; e.maxhp *= 100.0; e.hp = e.maxhp; e.take(1.0, 0, Vector3.ZERO, 1); await wait(0.8); check("whoever you hit comes for you", e.target == P); var t := 0.0; var full: float = W.s.goal.need
	while W.s.goal.have > full * 0.75 and t < 60.0: await wait(0.25); t += 0.25
	print("    a quarter of the machine is gone after %.0f s, with nobody helping it" % t); check("left alone it takes harm, slowly", t > 4.0 and t < 60.0); await snap()
	check("nobody is rooted where the machine is out of reach", Goals.fit(W.s.goal, W.rng, "cat", W.s.c + Vector3(300, 0, 0), 8) != "cat" and Goals.fit({}, W.rng, "cat", W.s.c + Vector3(300, 0, 0), 8) == "cat" and Enemies.I.units.all(func(q): return q.is_dummy() or q.def.ai != "turret" or q.target != G.relics()[0] or q._sees()))
	W.s.goal.have = 0.0; check("broken: the wave goes on without a goal", await _until(func(): return W.s.goal.lost, 3.0) and W.s.ph == "fight" and Goals.of("wave").is_empty()); await wait(0.4); await snap(); check("the machine is gone", G.relics().is_empty()); check("and it ends as always", await _through())
	g = await _goal(22, "guard"); await wait(1.0); check("beaten in time: the prize", await _through() and not W.s.goal.lost and W.paid == 22)
	var kinds := {}; Goals.always = ""; for i in 30: Goals.next = ""; W._fight(12 + 5 * i); if W.s.has("goal"): kinds[W.s.goal.k] = kinds.get(W.s.goal.k, 0) + 1; check("a sound state", W._sound([W.s, Floors.state(), 0])) if i == 0 else null
	check("in a real game every kind comes up %s" % kinds, kinds.size() == 3); W._fight(11); check("the first of five waves is a plain one", not W.s.has("goal")); Goals.always = "-"; var bad := W.s.duplicate(); bad["goal"] = {"k": "nonsense"}; check("nonsense is refused", not W._sound([bad, Floors.state(), 0]))

func s_arcgoals() -> void:
	## The same at an arcade.
	P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; World.I.tod = 0.45; var poi := Game.poi; var l: Array = poi.nodes.keys().filter(func(k): return poi.nodes[k].d.t == "arcade" and Geo.where(poi.nodes[k].d.p) == 0)
	for q in [["hold", 0], ["hunt", 1], ["guard", 2], ["guard", 3]]:
		var id: int = l[q[1] % l.size()]; var d: Dictionary = poi.nodes[id].d; P.global_position = d.p + Vector3(3, 0.6, 3); await wait(0.4); Goals.next = q[0]; Net.to_host("arcade", [id]); await wait(0.5); await snap(); check("%s: it says so" % q[0], poi.arcs.has(id) and poi.arcs[id].goal.k == q[0])
		await _until(func(): return poi.arcs[id].left == 0, 14.0); await wait(1.0); face(d.p + Vector3.UP * 2.0); await wait(0.2); await snap(); var g: Dictionary = poi.arcs[id].goal; Game.drops.items.clear()
		match q[0]:
			"hold":
				check("  it fills around the machine", g.have > 0.5)
				var at := func(a: int, r: float) -> Vector3: var o: Vector3 = d.p + Vector3(r, 0, 0).rotated(Vector3.UP, a * TAU / 24); o.y = World.I.height(o.x, o.z) + 0.3; return o
				check("  twice as far out as in a wave, all the way round", Goals.wide(g) == Goals.HOLD_R * 2.0 and range(24).all(func(a): return Goals.within(g, at.call(a, Goals.HOLD_ARC - 1.0))))
				check("  and not beyond", not range(24).any(func(a): return Goals.within(g, at.call(a, Goals.HOLD_ARC + 1.0))))
				g.have = g.need
			"hunt": check("  somebody runs", Goals.runner(g) != null and Goals.runner(g).runs.is_finite()); Enemies.I.kill(Goals.runner(g), 1)
			"guard":
				check("  they attack it", await _until(func(): return g.have < g.need, 25.0))
				if q[1] == 3: g.have = 0.0
				else: for i in poi.arcs[id].ids: if Enemies.I.by_id.has(i): Enemies.I.kill(Enemies.I.by_id[i], 1)
		check("  over", await _until(func(): return not poi.arcs.has(id), 4.0)); await wait(0.4)
		if q[1] == 3: check("  lost: it can be played again", not poi.opened.has(id))
		else: check("  won: a prize, and it can be played again", not poi.is_open(id) and Enemies.I.units.filter(func(e): return not e.is_dummy()).is_empty())
		for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I.despawn(e)

func s_goalhost() -> void:
	## Pairs with s_goaljoin: a friend comes while a circle is being held, fills it, sees the machine suffer, and goes on alone.
	var m := get_parent(); DirAccess.remove_absolute(code_file()); m.ui.menu.lobby.level = 10; m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; await _wave(12); var g := await _goal(12, "hold"); P.global_position = Waves.I.s.c + Vector3(Waves.I.s.r - 4.0, 2.0, 0); g.have = 5.0; var W := Waves.I
	var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("somebody comes", await _until(func(): return not Game.puppets.is_empty(), 40.0))
	check("they fill the circle, also for us", await _until(func(): return W.s.ph == "break", 50.0)); W.s.t = 99.0; await wait(2.0); g = await _goal(14, "guard"); check("a machine", g.k == "guard"); await wait(1.0); W.s.goal.have = W.s.goal.need * 0.4; await wait(8.0); W.s.t = 99.0; await _goal(17, "hunt"); check("a runner", await _until(func(): return int(W.s.goal.eid) > 0)); await wait(3.0)
	var n := FileAccess.open(code_file(), FileAccess.WRITE); n.store_string("over"); n.close(); await wait(0.5); m.to_title(); await wait(0.5)

func s_goaljoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; var W := Waves.I; check("a circle that has begun to fill", await _until(func(): return W.on() and W.s.has("goal") and W.s.goal.k == "hold" and W.s.goal.have >= 5.0))
	P.global_position = W.s.goal.p + Vector3.UP * 0.5; await wait(4.0); check("we fill it (%.1f s)" % W.s.goal.have, W.s.goal.have > 8.0 and Goals.I.shown.has("wave")); check("the wave is won", await _until(func(): return W.s.ph == "break", 40.0))
	check("a machine to protect", await _until(func(): return W.s.ph == "fight" and W.s.has("goal") and W.s.goal.k == "guard", 12.0) and await _until(func(): return Goals.I.relics().size() == 1, 3.0)); check("we see what it has taken (%d%%)" % (100.0 * W.s.goal.have / W.s.goal.need), await _until(func(): return W.s.goal.have < W.s.goal.need * 0.5, 4.0))
	check("a runner", await _until(func(): return W.s.has("goal") and W.s.goal.k == "hunt" and Goals.runner(W.s.goal) != null, 20.0)); check("the host leaves, and it is ours", await _until(func(): return Net.is_host, 25.0)); await wait(1.5)
	var r := Goals.runner(W.s.goal); check("the same one still runs (%.0f s)" % W.s.goal.have, r != null and r.runs.is_finite() and W.s.goal.have > 2.0 and W.s.ph == "fight"); r.take(1e12, 0, Vector3.ZERO, 1); check("and can be caught", await _until(func(): return W.s.ph == "break", 4.0))

func s_unbox() -> void:
	## Opening a lootbox and pulling the gacha are for show: what is in it is rolled and saved at once, comes out when it bursts, and never gets lost on the way.
	P.god = true; Enemies.I.paused = true; P.bot = {"x": false}; var poi := Game.poi; var D := Game.drops; var of := func(t: String, free: bool) -> Dictionary:
		for id in poi.nodes: var d: Dictionary = poi.nodes[id].d; if d.t == t and Geo.where(d.p) == 0 and (not free or poi.camp_of(id) < 0): return d
		return {}
	var d: Dictionary = of.call("chest", true); P.global_position = d.p + Vector3(1.6, 0.6, 0); Game.gold = 5000; var lid: Node3D = poi.nodes[d.id].lid; await wait(0.3); D.clear()
	poi.near = {"id": d.id, "d": d}; poi.use(); var gold := Game.gold; var had := D.items.size(); var bag := Game.bag_used()
	check("what you paid for is in the save at once (%d)" % had, had > 0 and Game._state(true).items.size() == had); check("and not to be seen yet", D.items.all(func(o): return not o.node.visible) and poi.show.busy(d.id) and poi._prompt(d.id, d) != "")
	await wait(0.2); check("nobody picks it up through the lid", D.items.size() == had and Game.bag_used() == bag); poi.near = {"id": d.id, "d": d}; poi.use(); check("the key does not pay twice", Game.gold == gold)
	await wait(0.1); check("it opens at once then", not poi.show.busy(d.id) and poi._prompt(d.id, d) == ""); await wait(2.5); check("everything came out (%d left)" % D.items.size(), D.items.all(func(o): return o.node.visible and not o.has("late"))); check("the lid stays open and the show is over", poi.show.all.is_empty() and is_equal_approx(lid.rotation.x, Unboxing.OPEN))
	await wait(1.5); check("  and is yours (%d)" % (Game.bag_used() - bag), D.items.is_empty() and D.coins.is_empty())
	# without hurrying, the best one comes last
	D.clear(); poi.mine.clear(); poi.refresh(); check("shut again", lid.rotation.x == 0.0); var base := Game.loot_id(); var ids := [Mods.by_rarity[4][0], Mods.by_rarity[0][0], Mods.by_rarity[2][0]]; P.global_position += Vector3(14, 0, 0); poi.mine[d.id] = World.I.gt
	D.boxed = true; Game.spawn_drop(d.p + Vector3.UP * 0.5, 5, ids.map(func(q): return "m:" + q), base, false, true, true); D.boxed = false; poi.show.chest(d.id, [base, base + 1, base + 2]); var out := []; var t := 0.0; var burst := 0.0
	while out.size() < 3 and t < 9.0:
		await get_tree().physics_frame; t += 1.0 / 60.0
		if burst == 0.0 and not poi.show.busy(d.id): burst = t
		for o in D.items: if o.node.visible and not o.id in out: out.append(o.id)
	check("a legendary one takes its time (%.1f s), but not too long" % burst, burst > 2.0 and burst < 3.5); check("the best one comes last %s" % str(out.map(func(i): return i - base)), out == [base + 1, base + 2, base])
	await wait(2.0); check("far away it lies there %s" % str(D.items.map(func(o): return [o.p - d.p, o.v, o.has("hit")])), D.items.size() == 3 and D.items.all(func(o): return o.has("hit") and o.v.length() < 0.1)); D.clear()
	# the gacha
	d = of.call("gacha", false); P.global_position = d.p + Vector3(0, 0.6, 2.4); Game.gold = 5000; await wait(0.3); bag = Game.bag_used(); var cost: int = poi._gacha_cost(d.p)
	poi.near = {"id": d.id, "d": d}; poi.use(); check("one capsule for one price, and it is saved", Game.gold == 5000 - cost and D.items.size() == 1 and Game._state(true).items.size() == 1); check("it bursts by itself", await _until(func(): return not poi.show.busy(d.id), 5.0) and D.items.size() == 1 and D.items[0].node.visible)
	check("and is yours", await _until(func(): return Game.bag_used() == bag + 1, 4.0) and D.items.is_empty()); await wait(1.0); check("nothing is left of it", poi.show.all.is_empty() and poi.show.get_child_count() == 0)
	poi.near = {"id": d.id, "d": d}; poi.use(); await wait(0.9); poi.halt(); check("whoever leaves in the middle still has it", poi.show.all.is_empty() and D.items.size() == 1 and D.items[0].node.visible and not D.items[0].has("held")); await wait(0.1); check("  and nothing stays behind", poi.show.get_child_count() == 0); D.clear()
	# monsters
	P.global_position += Vector3(0, 0, 20); Game.spawn_drop(P.global_position + Vector3(0, 1, -9), 0, ids.map(func(q): return "m:" + q), Game.loot_id(), false, true); check("what falls together jumps out one by one", D.items.filter(func(o): return o.node.visible).size() == 1); await wait(0.5); check("  soon", D.items.all(func(o): return o.node.visible)); D.clear()

var _reel := 0
func _film(every: int) -> void:
	## Draws and keeps only every so many pictures, because without a graphics card each of them takes long.
	if every <= 0 or blind: return
	get_tree().process_frame.connect(func(): _reel += 1; RenderingServer.render_loop_enabled = _reel % every == 0)
	RenderingServer.frame_post_draw.connect(func(): if RenderingServer.render_loop_enabled: get_viewport().get_texture().get_image().save_jpg("%s/f%05d.jpg" % [OS.get_environment("SHOTS"), _reel / every], 0.9))

func s_lootlook() -> void:
	## For looking at: one thing of every rarity falls, then a safe and a lunchbox, then the gacha. LOOT=drops, chest or gacha shows only that one. FILM=4 SHOTS=<folder> with --fixed-fps 60 keeps every fourth picture.
	_film(int(OS.get_environment("FILM"))); var only := OS.get_environment("LOOT"); P.god = true; Enemies.I.paused = true; P.bot = {"x": false}; World.I.tod = 0.44; var poi := Game.poi; var ids := []; for r in 5: ids.append("m:" + str(Mods.by_rarity[r][2]))
	Game.ui.visible = OS.get_environment("HUD") != ""; var cam := Camera3D.new(); add_child(cam); cam.fov = 58.0; cam.far = 3000.0; P.set_physics_process(false)
	var put := func(at: Vector3, f: Vector3, far: float, up: float) -> void:
		## The camera in front of it, and you beside it.
		var s := Vector3(-f.z, 0, f.x); P.global_position = at + f * (far * 0.45) + s * 2.1; P.global_position.y = World.I.height(P.global_position.x, P.global_position.z, at.y + 1.0); P.yaw = atan2(f.x - s.x * 0.6, f.z - s.z * 0.6) ; World.I.cam_pos = P.global_position; World.I.stream_props(at)
		var eye := at + f * far - s * 0.5; eye.y = maxf(World.I.height(eye.x, eye.z, at.y + 1.0), at.y) + 1.9; cam.look_at_from_position(eye, at + Vector3.UP * up); cam.current = true
	var clear := func(d: Dictionary, f: Vector3) -> bool:
		return Geo.where(d.p) == 0 and range(1, 6).all(func(k): var q: Vector3 = d.p + f * k; return absf(World.I.height(q.x, q.z, d.p.y + 0.5) - d.p.y) < 0.8)
	if only in ["", "drops"]:
		var at: Vector3 = Extras.toys(World.I.data)[0].ball + Vector3(0, 0, 8.0); var f := Vector3(0, 0, 1); put.call(at, f, 8.5, 1.4); P.global_position += Vector3(-7, 0, 6); await wait(0.6)
		for r in 5: Game.drops.add(at + Vector3((r - 2) * 2.1, 0.6, 0), 0, [ids[r]], Game.loot_id(), false, true); Game.drops.items[-1].v = Vector3(0, 8.5, 0); await wait(0.55)
		await wait(1.6); Game.drops.clear()
	if only in ["", "chest"]:
		for k in [1, 0]:
			for id in poi.nodes:
				var d: Dictionary = poi.nodes[id].d; if d.t != "chest" or poi.kind(d) != k: continue
				var f: Vector3 = -poi.nodes[id].node.global_basis.z; if not clear.call(d, f): continue
				print("  chest ", id, " ", d.p); put.call(d.p, f, 5.2, 1.3); await wait(0.5)
				var its: Array = [[ids[1], ids[3]], [ids[4], ids[2], "cola"]][k]; var base := Game.loot_id(); poi.mine[id] = World.I.gt; Game.drops.boxed = true; Game.spawn_drop(d.p + Vector3.UP * 0.5, 7, its, base, false, true, true); Game.drops.boxed = false; poi.show.chest(id, range(its.size()).map(func(i): return base + i))
				await _until(func(): return not poi.show.busy(id), 9.0); await wait(2.6); break
	if only in ["", "gacha"]:
		for id in poi.nodes:
			var d: Dictionary = poi.nodes[id].d; if d.t != "gacha": continue
			var f: Vector3 = -poi.nodes[id].node.global_basis.z; if not clear.call(d, f): continue
			print("  gacha ", id, " ", d.p); put.call(d.p, f, 5.6, 1.5); await wait(0.4)
			for r in [1, 4]: var base := Game.loot_id(); Game.drops.boxed = true; Game.spawn_drop(d.p + Vector3.UP * 0.5, 0, [ids[r]], base, false, true, true); Game.drops.boxed = false; poi.show.capsule(id, base); await _until(func(): return not poi.show.busy(id), 9.0); await wait(Unboxing.HOVER[r] + 0.5)
			break

func s_goallook() -> void:
	## Pictures: the circle, the runner, the machine.
	P.god = true; P.bot = {"x": false}; World.I.tod = 0.45; await _wave(12); var W := Waves.I; var g := {}
	for k in ["hold", "guard", "hunt"]:
		g = await _goal(12 + 5 * Goals.KINDS.find(k), k); Weather.I.change(W.s.b, "clear", 900.0); await _until(func(): return W.alive() > 3, 14.0); await wait(2.0); P.global_position = g.p + Vector3(0.0, 0.6, 5.0 if k == "hold" else 9.0); g = W.s.goal; g.have = g.need * (0.72 if k == "guard" else 0.4)
		var to: Vector3 = Goals.runner(g).center() if k == "hunt" else g.p + Vector3.UP * 1.5; if k == "hunt": P.global_position = to + (P.global_position - to).normalized() * 12.0; P.global_position.y = World.I.height(P.global_position.x, P.global_position.z, P.global_position.y) + 0.5
		face(to); await wait(0.5); face(Goals.runner(g).center() if k == "hunt" else to); await wait(0.1); await snap(); await wait(5.0); await snap()

func s_guardtune() -> void:
	## For tuning, not pass or fail: how much of the machine is left when somebody shoots one monster after the other, as long as each should last at its level. --r=<wave>
	P.god = true; P.bot = {"x": false}; var w := maxi(_r(), 2); await _wave(w); var W := Waves.I
	for i in 3:
		await _goal(w, "guard"); var t := 0.0; var e: Enemy = null; var left := 0.0; var n: int = W.s.all; P.global_position = W.s.goal.p + Vector3(6.0, 0.5, 0.0)
		while W.s.ph == "fight" and t < 240.0:
			if not is_instance_valid(e) or e.dead:
				var l := Enemies.I.units.filter(Waves.here); l.sort_custom(func(a, b): return a.position.distance_to(W.s.goal.p) < b.position.distance_to(W.s.goal.p)); e = l[0] if not l.is_empty() else null; left = [6.0, 11.0, 16.0, 25.0][e.rank] if e else 0.0
			if e: left -= 0.25; e.take(e.maxhp * 0.001, 0, Vector3.ZERO, 1); if left <= 0.0: e.take(1e12, 0, Vector3.ZERO, 1)
			await wait(0.25); t += 0.25
		print("    wave %d, %d monsters: %.0f s, machine %d%%" % [w, n, t, 100.0 * W.s.goal.have / W.s.goal.need])

func s_ending() -> void:
	## After LADY CLAUDE: the parcel, your sentence, her answer, everybody on the terrace, and the book closed and opened again. ENDING=look for pictures.
	var eye := OS.get_environment("ENDING") == "look"; var T: Tale = Story.tale("claude"); P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; Story.recall({"n": {"margot": 2.0}}); Story.begin()
	var need: Dictionary = T.pieces(); print("  -- pieces: ", need); var l: Lady = await _lady(); await _until(func(): return Game.ui.talk.busy(), 6.0); if not Game.ui.talk.busy(): print("  -- ", l, " ", l.intro if l else -1.0, " ", l.t_in if l else -1.0, " ", Story.n, Story.on(), Story.page.said, Story.pick("claude.door"), " paused ", get_tree().paused, " ", Engine.get_frames_per_second()); check("she says who she is", Story.said("claude.door") and Story.n.get("claude", 0) == 1 and Game.ui.talk.busy()); if eye: await wait(1.6); await snap()
	check("only as long as nobody can be hurt (%.1f s)" % Story.secs(Story.page.said["claude.door"]), Story.secs(Story.page.said["claude.door"]) + 0.85 < Lady.ENTRY + 0.4)
	var slow := Story.SCENES.keys().filter(func(k): return Story.SCENES[k].get("at", "") == "claude.door" and Story.secs(k) + 0.85 >= Lady.ENTRY + 0.4 or Story.SCENES[k].get("at", "") == "claude.two" and Story.secs(k) >= Lady.BETWEEN); check("whatever she has to say %s" % str(slow), slow.is_empty()); l.intro = 0.01; await wait(0.3)
	l.take(1e9, 0, Vector3.ZERO, P.pid); await wait(1.2); if eye: await wait(1.6); await snap()
	check("at midnight, too", Story.said("claude.two")); await wait(Lady.BETWEEN + 0.4); check("and is quiet when it goes on", not Game.ui.talk.busy()); l.take(1e9, 0, Vector3.ZERO, P.pid); await wait(Lady.BETWEEN + 0.6); l.take(1e9, 0, Vector3.ZERO, P.pid); await _until(func(): return l.phase == 4, 12.0); check("at her first bow, and on the page after that", Story.said("claude.almost") and Story.said("claude.four")); await wait(Lady.BETWEEN + 0.6); l.take(1e9, 0, Vector3.ZERO, P.pid); await wait(2.0)
	check("and when she is beaten", Story.said("claude.bow") and Story.n.get("claude_won", 0) == 1); await _until(func(): return Game.boss == null, 14.0); await wait(1.0)
	if not need.is_empty():
		check("without the pieces it is over, as always", not T.ready() and Game.lift_open()); await wait(13.5); check("  and somebody writes what is missing (%s)" % Story.page.said.get("hand.miss", ""), Story.said("hand.miss") and Story.x("end") == 0)
		for k in need: Story.got[need[k]] = 1
	for f in ["ada", "sisters", "street", "roxy"]: if Story.ENDS.has(f): Story.got[Story.ENDS[f]] = 1
	for w in Story.WHO: if w != "hand": Story.n[w] = maxi(Story.n.get(w, 0), 1)
	Story.page.said.erase("hand.miss"); if Story.x("end") == 0: T.fell(_someone("claude")) if need.is_empty() else Story.put("end", 1)
	check("with them somebody comes up the stairs", T.ready() and await _until(func(): return is_instance_valid(T.finale) and T.finale.people.has("nico"), 12.0)); var F: Node3D = T.finale; P.global_position = Vector3(-3.0, 3.0, 7.0); face(Vector3(0, 4, 20)); check("  in time", await _until(func(): return F.people.nico.here(), 14.0))
	face(F.people.nico.position + Vector3(0, 1.4, 0)); check("  and has something to say", await _until(func(): return Story.said("nico.terrace") and Game.ui.talk.busy(), 4.0)); if eye: await wait(1.0); await snap()
	check("the parcel is yours", await _until(func(): return Game.poi.near.get("end", "") == "take", 3.0)); Game.poi.use(); check("four ends, one of them open", await _until(func(): return F.sheets.size() == 4, 20.0) and Story.x("pick").back() == "open"); P.global_position = Vector3(0, 3.0, 13.5); face(Vector3(0, 4.4, 0)); await wait(2.4); if eye: await snap()
	var k: String = Story.x("pick")[1]; P.global_position = F.sheets[k].position * Vector3(1, 0, 1) + Vector3(0, 3.0, 1.0); check("you write one of them", await _until(func(): return Game.poi.near.get("v", "") == k, 3.0)); await wait(0.3); if eye: await snap()
	Game.poi.use(); await wait(0.3); check("  it is yours now (%s)" % k, Story.x("half") == k and int(Story.n.get("halves", 0)) > 0); P.global_position = Vector3(1.0, 3.0, 7.0); face(Vector3(1.4, 4.2, 0)); check("she says no", await _until(func(): return Story.page.said.get("claude.no", "") == "z_" + k, 6.0)); check("  there she is", F.people.has("claude"))
	for t in 4 if eye else 0: await wait(2.6); await snap()
	check("everybody comes", await _until(func(): return Story.x("end") == 4, 40.0)); await wait(7.0); check("  as many as there is room for (%d of %d)" % [F.people.size(), F._invited().size()], F.people.size() == mini(8, F._invited().size()) and F.get_children().filter(func(q): return "who" in q).size() <= 8 + 1); if eye: P.global_position = Vector3(-1.0, 3.0, 15.0); face(Vector3(0, 3.6, 0)); await wait(1.2); await snap()
	print("  %d fps, %d draws" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]); var seen := {}
	for i in 40:
		var w: Array = F.people.keys().filter(func(q): return not seen.has(q) and is_instance_valid(F.people[q]) and F.people[q].here()); if w.is_empty(): if seen.size() >= F._invited().size(): break
		if w.is_empty(): await wait(1.0); continue
		seen[w[0]] = 1; P.global_position = F.people[w[0]].position + Vector3(0, 0.4, 1.2); await _until(func(): return Game.poi.near.get("v", "") == w[0], 3.0); if Game.poi.near.get("v", "") != w[0]: check("%s can be talked to" % w[0], false); continue
		Game.poi.use(); await wait(0.3); if not Story.said(w[0] + ".end"): check("%s has a last word" % w[0], false)
		if eye and w[0] in ["claude", "ada"]: face(F.people[w[0]].position + Vector3(0, 1.5, 0)); await wait(0.6); await snap()
		Game.ui.talk.hush()
	check("everybody has had a last word (%d of %d)" % [seen.size(), F._invited().size()], seen.size() == F._invited().size() and F._invited().size() >= 3)
	P.global_position = Vector3(0, 3.0, 2.2); check("the lift is still there", await _until(func(): return Game.poi.near.get("text", "").contains("lift") or Loc.lang != "en", 3.0)); P.global_position = F.STAND + Vector3(0, 3.0, 0.9); check("and the book can be closed", await _until(func(): return Game.poi.near.get("end", "") == "close", 3.0)); face(F.STAND + Vector3(0, 3.4, 0)); if eye: await wait(0.4); await snap()
	Game.poi.use(); var o: OverUi = Game.ui.over; check("she says good night, and it closes", Game.ui.talk.busy() and await _until(func(): return o.visible and o.kind == "book", 12.0)); check("everybody is in it (%d pages)" % o.leaves.size(), o.leaves.size() % 2 == 0 and o.leaves.size() >= 6 and o.leaves[-2][0] == "")
	for i in 20:
		await _real(1.0); if eye: await snap()
		if o._hit("next").is_empty(): break
		o._press(o._hit("next"))
	await _real(2.0); if eye: await snap()
	var w0 := Game.world; check("  to the last page", not o._hit("shut").is_empty() and not o._hit("more").is_empty()); o._press(o._hit("more")); await _real(0.3); check("one more page", not o.visible and Game.playing); F._shut(); await _real(0.3); o.spread = o.leaves.size() / 2 - 1; await _real(2.2); o._press(o._hit("shut")); await _real(1.0); check("then the title", not Game.playing and Game.ui.menu.visible and Game.worlds.all.has(w0)); var had: Dictionary = Story.got.duplicate()
	Game.open_world(w0); await get_parent().start("solo", ""); await wait(1.0); P = Game.player; P.god = true; P.bot = {"x": 1}; check("the save is whole", Game.world == w0 and Game.bosses_down.has("claude") and Story.x("end") == 4 and Story.got.size() >= had.size()); check("everybody is still there", await _until(func(): return Terrace.I.there and is_instance_valid(T.finale) and T.finale.people.size() >= 3, 8.0)); check("  and you can go on", await _until(func(): return Story.said("hand.open"), 6.0) and Game.lift_open())
	Game.take_lift(); check("the next world knows nothing of it", await _until(func(): return Game.world != w0 and Game.playing and Game.player != null, 40.0)); await wait(1.2); check("  a clean page", Story.x("end") == 0 and not is_instance_valid(T.finale) and Story.knows("e_after"))
func s_endhost() -> void:
	## Pairs with s_endjoin: the end of the story for two, and the friend does all of it.
	DirAccess.remove_absolute(code_file()); get_parent().start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; var T: Tale = Story.tale("claude"); for k in T.pieces().values(): Story.got[k] = 1
	for w in ["claude", "nico", "lucia", "ada"]: Story.n[w] = 1
	for b in Terrace.KEYS + ["claude"]: Game.bosses_down[b] = true
	Terrace.I.raise(true); P.global_position = Vector3(12, 3.0, 12); await wait(1.0); var f := FileAccess.open(code_file(), FileAccess.WRITE); f.store_string(Net.room); f.close(); check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 40.0)); await wait(1.0); check("a friend who knows nothing is no obstacle", T.ready()); Story.put("end", 1)
	check("the friend writes the end", await _until(func(): return Story.x("half") is String and Story.x("half") != "", 60.0)); check("everybody comes", await _until(func(): return Story.x("end") == 4 and is_instance_valid(T.finale) and T.finale.people.size() >= 4, 50.0)); check("the friend has said thank you", await _until(func(): return Story.said("claude.end"), 40.0)); check("the friend closes the book", await _until(func(): return Game.puppets.is_empty(), 40.0)); await wait(1.0); check("and ours is still open", Game.playing and Story.x("end") == 4 and not Game.ui.over.visible)
func s_endjoin() -> void:
	await wait(1.0); while not FileAccess.file_exists(code_file()): await wait(0.1)
	await wait(0.3); get_parent().start("join", FileAccess.get_file_as_string(code_file())); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; var T: Tale = Story.tale("claude"); check("there is a terrace", await _until(func(): return Terrace.I.there, 14.0)); P.global_position = Vector3(-3.0, 3.0, 7.0); check("and somebody with a parcel", await _until(func(): return is_instance_valid(T.finale) and T.finale.people.has("nico") and T.finale.people.nico.here(), 30.0)); var F: Node3D = T.finale
	check("it is for us", await _until(func(): return Game.poi.near.get("end", "") == "take", 5.0)); Game.poi.use(); await wait(1.5); print("  -- ", Story.page.x); if Game.poi.near.get("end", "") == "take": Game.poi.use()
	if not await _until(func(): return F.sheets.size() == 4, 25.0): check("we get to choose %s" % Story.page.x, false); return
	await wait(2.5); var k: String = Story.x("pick")[0]; P.global_position = F.sheets[k].position * Vector3(1, 0, 1) + Vector3(0, 3.0, 1.0); await _until(func(): return Game.poi.near.get("v", "") == k, 5.0); Game.poi.use()
	check("she says no to it", await _until(func(): return Story.page.said.get("claude.no", "") == "z_" + k, 12.0)); check("and they come", await _until(func(): return Story.x("end") == 4 and F.people.has("claude"), 50.0)); await wait(1.0); P.global_position = F.people.claude.position + Vector3(0, 0.4, 1.2); await _until(func(): return Game.poi.near.get("v", "") == "claude", 5.0); Game.poi.use(); check("we thank her", await _until(func(): return Story.said("claude.end"), 5.0) and Story.knows("w_claude"))
	await wait(1.0); F._shut(); await _real(0.4); var o: OverUi = Game.ui.over; check("our book closes", o.visible and o.kind == "book"); o.spread = o.leaves.size() / 2 - 1; await _real(2.2); o._press(o._hit("shut")); await _real(1.0); check("and that is the title", not Game.playing)
func _someone(t: String) -> Boss: var b := Boss.new(); b.type = t; return b
func _real(t: float) -> void: await get_tree().create_timer(t, true).timeout
