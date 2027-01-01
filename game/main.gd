extends Node3D
## Boot order and game flow.
var ui: Ui
var tcam: Camera3D
var args: PackedStringArray
var hero: Rig                      # stands on a roof behind the title menu
const ROOF := Vector3(553, 0, 277)

func _ready() -> void:
	args = OS.get_cmdline_user_args()
	ui = Ui.new(); add_child(ui)
	ui.on_start = start; ui.on_quit = to_title; ui.on_renew = renew; ui.on_color = _restyle
	_lone = OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.pawaWarm?.lone", true)); RenderingServer.render_loop_enabled = not _lone      # nobody sees it yet, the page has a bar of its own
	await ui.progress(0.05, "Unrolling the terrain")
	var w := World.new(); w.later = true; add_child(w)
	await w.setup(ui.progress)
	add_child(Fx.new()); add_child(Combat.new()); add_child(Enemies.new()); add_child(Weather.new()); add_child(Waves.new()); add_child(Goals.new()); add_child(Mates.new())
	Game.drops = Drops.new(); add_child(Game.drops)
	await ui.progress(0.92, "Bribing the shopkeepers", 16.0)      # and the first picture, by far the longest wait
	Game.poi = Pois.new(); add_child(Game.poi)
	tcam = Camera3D.new(); tcam.far = 1500; tcam.fov = 50; add_child(tcam); _hero()
	ui.apply_video()
	_dummies()
	RenderingServer.render_loop_enabled = true; tcam.make_current(); _process(0.0); await Combat.I.rehearse(roof + Vector3(-1.0, 0.1, -1.0))
	await ui.progress(1.0, "Ready")
	Net.joined.connect(_joined); Net.lost.connect(func(_r): if not _busy: ui.wait_for(false))      # no room after all, see start()
	to_title(); ui.loaded(); Count.say("title"); w.finish(); if not args.is_empty(): await _whole()
	for a in args:
		if a.begins_with("--play="): add_child(load("res://tools/%s.gd" % a.trim_prefix("--play=")).new())
	if args.has("--shots"): add_child(load("res://tools/shots.gd").new())
	for a in args: if a.begins_with("--shaders="): _tour(int(a.get_slice("=", 1)))

func _tour(part: int) -> void:
	## For tools/shaders.js, which listens to what gets compiled, and at which graphics setting: the title, then what happens in a game. What is missed here makes a browser stand still later.
	## Three parts, for three browsers side by side: the endless waves, the classic map, and one of the others. They are drawn with shaders of their own.
	if part == 0: for q in [1, 0, 2]: await _stage(false, q)
	JavaScriptBridge.eval("window.pawaStage=5;window.pawaFirst=64", true); Game.new_game(Asc.TOP if part == 0 else 0, Worlds.new_id() if part < 2 else Worlds.on_map(1, OS.get_entropy(4))); await start("solo", ""); Game.player.god = true
	await get_tree().create_timer(8.0).timeout; for i in 40: await get_tree().process_frame      # some things take a while to turn up
	var all := _tour_world(); await _tour_fight(); for q in [1, 0, 2]: await _stage(true, q); await _tour_fight()
	for n in all: n.queue_free()
	var later := func() -> void: JavaScriptBridge.eval("window.pawaFirst=0", true)      # what comes after this need not be ready before you may start, see _lit(). Every region has to: some have shaders of their own, and Firefox stood still for seconds when you got there
	if part == 0: later.call(); Photo.I._take({"type": "hermit", "seed": 1, "at": Game.player.global_position, "ids": [], "boss": "", "sub": ""}); while Photo.I.busy: await get_tree().process_frame
	else:
		var l := Geo.TOWNS + Geo.ARENAS + Geo.HIDDEN; for i in l.size(): if i % 2 == part - 1: var a: Dictionary = l[i]; Game.player.global_position = World.I.stand(a) + Vector3.UP; await get_tree().create_timer(0.5).timeout; await _tour_fight(); for q in [1, 0, 2]: await _stage(true, q)
		later.call(); if part == 1: await _tour_lake()
	JavaScriptBridge.eval("window.pawaToured=true", true)

func _stage(run: bool, q: int) -> void: JavaScriptBridge.eval("window.pawaStage=%d" % (q + 3 * int(run)), true); ui.apply_quality(q); for i in 6: await get_tree().process_frame

func _tour_fight() -> void:
	## Shots, blasts and a flash that reaches everything around: whatever a lamp shines on has another shader.
	var p := Game.player; var at := p.global_position; var e := Enemies.I.spawn("thug", at + Vector3(3, 0.5, 0), 1.0); var l := _tour_things(at); for i in 4: p.yaw += PI * 0.5; for k in 2: await get_tree().process_frame
	Fx.light(at + Vector3.UP * 2.0, Color.WHITE, 1.0, 60.0, 60.0); Combat.I.ring(at, 4.0, 9.0, 0.0, 0, Combat.I.hostile_ctx(null, 0.0)); await Combat.I.rehearse(at)
	for i in 4: p.yaw += PI * 0.5; for k in 2: await get_tree().process_frame      # what is behind you is not drawn
	if is_instance_valid(e): Enemies.I.despawn(e)
	for n in l: n.queue_free()
	for a in Melee.I.arcs: a.t = a.life
	for q in Fx.I.lights: q[1] = minf(q[1], 0.001)      # it had to last until we had turned round, however slow this computer is

func _tour_things(at: Vector3) -> Array:
	## What Combat.rehearse() does not draw: the arc of a swing, loot with its light, a dome, something worn, and the window of a train.
	var s := Combat.Proj.new(); s.pos = at + Vector3.UP; s.col = Color.WHITE; Melee.I.arc(s, Vector3.FORWARD, 3.0, 2.0, 60.0); Combat.I.add_zone("shield", at, 3.0, 3.0, 0.0)
	var l := [Game.drops._visual("m:cola")]; l[0].position = at + Vector3(0, 0, -2)
	for q in [[Props.shape("cone"), Props.paint()], [QuadMesh.new(), ShaderMaterial.new()]]: var n := MeshInstance3D.new(); n.mesh = q[0]; n.material_override = q[1]; add_child(n); n.position = at + Vector3(0, 1.0, -2); l.append(n)
	l[2].material_override.shader = load("res://shaders/pane.gdshader"); return l

func _tour_world() -> Array:
	## One of everything the world is made of, right beside you. Much of it is only drawn close by, somewhere in its own region, and no tour gets to all of that.
	var at := Game.player.global_position; var seen := {}; var l := []; var wool := ShaderMaterial.new(); wool.shader = load("res://shaders/zen_wool.gdshader"); var pet := ZenAlpaca.new(); add_child(pet); pet.setup(wool, 0); pet.position = at; pet.visible = true; l.append(pet)      # they only turn up when somebody comes
	for n: GeometryInstance3D in World.I.find_children("*", "GeometryInstance3D", true, false) + Game.poi.find_children("*", "GeometryInstance3D", true, false):
		var many := n is MultiMeshInstance3D; if not many and not n is MeshInstance3D or Terrace.I.is_ancestor_of(n): continue      # the lake has a tour of its own
		var mesh: Mesh = (n.multimesh.mesh if n.multimesh else null) if many else n.mesh; if mesh == null or mesh.get_surface_count() == 0: continue
		var mt: Material = n.material_override if n.material_override else mesh.surface_get_material(0); if mt == null: continue
		var k := [mt.shader if mt is ShaderMaterial else _kind(mt), many, n.cast_shadow]; if seen.has(k): continue
		seen[k] = true; var c: GeometryInstance3D
		if many: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = n.multimesh.use_colors; mm.use_custom_data = n.multimesh.use_custom_data; mm.mesh = mesh; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); c = MultiMeshInstance3D.new(); c.multimesh = mm
		else: c = MeshInstance3D.new(); c.mesh = mesh
		c.material_override = mt; c.cast_shadow = n.cast_shadow; c.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0); add_child(c); c.position = at; l.append(c)
	return l

func _tour_lake() -> void:
	## Once through everything of LADY CLAUDE's, or her entrance would stand still for a second each time she shows something new. Three times as fast: a CI machine draws two pictures a second.
	Engine.time_scale = 3.0; for id in Terrace.KEYS: Game.bosses_down[id] = true
	Terrace.I.raise(true); var p := Game.player; p.god = true; p.global_position = Vector3(0, Terrace.Y + 0.5, 26); await get_tree().create_timer(1.0).timeout; Game.poi._on_summon(1, [Terrace.ID]); await get_tree().create_timer(4.0).timeout; var l := Game.boss as Lady
	if l == null: return
	l.intro = 0.01
	for q in [[1, ["pages", "gridlock"]], [2, ["attend", "bluescreen"]], [3, ["bloom", "teapot"]]]:
		l._next(q[0]); await get_tree().create_timer(1.0).timeout; l.rest_t = 0.0
		for k in q[1]: l.queue.clear(); l.act_cd = l._spell(k); await get_tree().create_timer(2.5).timeout
	for q in [1, 0, 2]: await _stage(true, q)
	l._farewell(); await get_tree().create_timer(3.0).timeout; Engine.time_scale = 1.0

func _dummies() -> void:
	for p in World.I.data.poi: if p.t == "dummy" and Net.is_host: Enemies.I.spawn("dummy", p.p, 0.0, -1, [""])

func start(mode: String, code: String) -> void:
	if _busy or Net.connecting and ui.loading.visible: return
	Net.leave(); Net.forget()      # a room may still be answering
	if mode == "practice": _light(); await _whole(); await _lit(); _begin(); return      # on whatever map is there
	if mode == "solo": Game.world = await _ground(Game.world, Game.worlds.all.has(Game.world)); _begin(); return
	var o: Dictionary = ui.menu.lobby.opts(mode, code)
	if o.has("new"):
		o.new.world = await _ground(o.new.world, Game.worlds.all.has(o.new.world), true)
		if ui.loading.visible: await ui.progress(1.0, "Connecting...")      # stays until we are in, or Net.lost: at the title they would press the button again, and wait for yet another map
	Net.join(Net.default_url(), code if mode == "join" else "", Game.pname, Game.color, o)

var _lone := false                 # a browser that compiles shaders one by one, which is Firefox. Whatever is drawn waits until it is through with all it was given
var _drawn := 0
func _rarely() -> void:
	## So there the loading screen moves only now and then, and the world is made meanwhile.
	if not _lone or not ui._open: return
	if not ui.loading.visible or Game.playing: RenderingServer.render_loop_enabled = true; return
	var t := Time.get_ticks_msec(); var now := t - _drawn > 1500; RenderingServer.render_loop_enabled = now; if now: _drawn = t

var _busy := false
func _whole(stay := false) -> void:
	## Waits for what World.finish() still has to build, faster than behind the title.
	if World.I.whole: return
	_busy = true; ui.wait_for(true); World.I.finish(100000); await ui.progress(0.9, "Planting 8,000 trees")
	if not World.I.whole: await World.I.completed
	_busy = false; if not stay: ui.wait_for(false)

func _ground(id: String, known: bool, stay := false) -> String:
	## Sees to it that the right map is there for a world, which may take some seconds. A new one gets another number when its paths
	## turn out to be blocked, so it is asked before anybody else hears of it. Returns the id it has in the end.
	## stay: leaves the loading screen up when there was something to build.
	_light()
	if Worlds.map_of(id) == Geo.map: await _whole(true); await _lit(); if not stay: ui.wait_for(false)
	if Worlds.map_of(id) == Geo.map: return id
	World.I.dropped = true; _busy = true; ui.wait_for(true); await ui.progress(0.02, "Moving the regions around" if Worlds.map_of(id) else "Unrolling the terrain")
	var made: WorldData = null
	if Worlds.map_of(id) == 0: Geo.shuffle(0)
	else:
		var g: WorldGen
		while true:
			g = WorldGen.new(Worlds.map_of(id)); g.tick = func(f: float): ui.loading.goal = f * 0.7; await get_tree().process_frame
			if (known or Geo.beach_at_sea()) and (await g.land() or known): break      # who was there before gets the same map, whatever it is like
			id = Worlds.on_map(Worlds.map_of(id) + 1, id.substr(9, 8).hex_decode()) + id.substr(17)      # everybody who begins with the same id ends up with the same one
		made = await g.finish()
	await _rebuild(made); await _lit(); _busy = false; if not stay: ui.wait_for(false)
	return id

func _light() -> void:
	## Tells the page that a game is about to start. It compiles the shaders for its first minutes while the world is made, see warm() in web/shell.html.
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaPlay&&pawaPlay()", true)

func _lit() -> void:
	## Waits for them behind the loading screen, but not forever. Without this Firefox stood still for seconds at the first steps and the first shot.
	if not OS.has_feature("web"): return
	var was := _busy; var end := Time.get_ticks_msec() + 60000; var all := 0
	while Guise.ahead():      # the people are made meanwhile
		if not ui.loading.visible: ui.wait_for(true)
		_busy = true; ui.loading.note = Loc.t("Hanging the sun"); await get_tree().process_frame
	while Time.get_ticks_msec() < end:
		var n := int(JavaScriptBridge.eval("window.pawaWarm?.first||0", true)); all = maxi(all, n)
		if n == 0: break
		if not ui.loading.visible: ui.wait_for(true)
		_busy = true; ui.loading.goal = maxf(ui.loading.goal, 1.0 - 0.3 * n / all); ui.loading.note = Loc.t("Hanging the sun"); await get_tree().create_timer(0.1).timeout
	_busy = was

var _shaders := {}                # a shader that nobody uses is forgotten, and compiling it again for the next world took a browser 18 seconds
static func _kind(m: BaseMaterial3D) -> Array:
	## Materials with the same switches share one shader. The engine does not tell which one that is.
	return m.get_property_list().filter(func(p): return p.type in [TYPE_BOOL, TYPE_INT] and p.usage & PROPERTY_USAGE_STORAGE and p.name != "render_priority").map(func(p): return m.get(p.name))
func _rebuild(made: WorldData) -> void:
	## Takes the world down and puts another one in its place. Only while nobody is playing in it.
	var away := [Combat.I, Enemies.I, Weather.I, Game.drops, Fx.I]; for n in away: n.process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = true      # half a world looks different, and would have its own shaders compiled behind the loading screen
	for f in ResourceLoader.list_directory("res://shaders/"): if f.ends_with(".gdshader") and ResourceLoader.has_cached("res://shaders/" + f): _shaders[f] = load("res://shaders/" + f)
	for n in Game.poi.find_children("*", "MeshInstance3D", true, false): var mt := (n as MeshInstance3D).material_override as BaseMaterial3D; if mt: _shaders[_kind(mt)] = mt      # the beams over bosses and shops have one of their own as well
	Combat.I.clear(); Game.drops.clear(); Enemies.I.clear(); Game.poi.free(); Game.poi = null; World.I.free(); Game._map = 0
	var w := World.new(); add_child(w); move_child(w, 1)
	var p := func(f: float, t: String): await ui.progress(0.7 + f, t)
	await w.setup(p, made); Enemies.I.settle(); await ui.progress(0.95, "Bribing the shopkeepers")
	Game.poi = Pois.new(); add_child(Game.poi); for n in away: n.process_mode = Node.PROCESS_MODE_INHERIT
	ui.apply_video(); await get_tree().physics_frame; roof = Vector3.ZERO; _hero(); _dummies(); get_viewport().disable_3d = false
	for i in 3: await get_tree().process_frame      # the first picture may take the graphics driver many seconds. The room server does not wait that long for a hello, so not after we have called it

func _joined() -> void:
	var back := false
	if not Game.playing:
		if Worlds.map_of(Net.world) != Geo.map or not World.I.whole or OS.has_feature("web"):      # the others are playing already. What they say meanwhile waits
			var w := Net.world; Net.held = true; await _ground(w, true); Net.held = false
			if not Net.online or Net.world != w: Net.leave(); Net.forget(); ui.show_title(); ui.say(Loc.t("Connection lost"), true); return
		back = Game.enter_room_world(Net.world); _begin()
	elif Net.by_hand: ui.close_all()
	Game.enter_room()
	if Net.retrying(): Game.toast(Loc.f("Back in room {0}", [Net.room]), Kit.SUN); return
	if Game.test_mode: Game.toast(Loc.t("All modules unlocked"), Kit.MINT, "", Loc.t("This room uses no save slot. Progress is not saved."))
	else: Game.toast(Loc.t("Welcome back. Everything of yours in this world is still here.") if back else Loc.t("New world, fresh start. Your other worlds are safe."), Kit.MINT)
	Game.toast(Loc.f("Room {0}. Share the code, or copy an invite from the pause menu.", [Net.room]), Kit.SUN)

func _begin() -> void:
	Game.end_session(); Game.new_world()
	var p := Player.new(); p.spawn_point = Game.poi.spawnp + Vector3(0, 0.4, 0); Game.player = p
	add_child(p); p.global_position = p.spawn_point
	Game.playing = true; Game.recompute(); p.hp = p.max_hp; p.pid = Net.my_id
	var c := Geo.CITY; p.yaw = atan2(p.global_position.x - c.x, p.global_position.z - c.y)
	for q in World.I.data.poi: if q.t == "station" and q.n == Geo.TOWNS[0].n: Game.stations[q.n] = true
	hero.visible = false; World.I.tod = 0.36
	Enemies.I.paused = Game.practice; Weather.I.reset(); Daily.begin(); if not Game.practice: Game.begin_world()
	if Game.practice:            # face the training dummies
		var c0 := Vector3.ZERO; var n := 0
		for q in World.I.data.poi: if q.t == "dummy": c0 += q.p; n += 1
		c0 /= maxi(n, 1); var away := (p.spawn_point - c0) * Vector3(1, 0, 1); var at := c0 + away.normalized() * 9.0; at.y = World.I.height(at.x, at.z, at.y) + 0.3; p.global_position = at; p.yaw = atan2(at.x - c0.x, at.z - c0.z)
	ui.enter_play(); ui.talk.prepare()
	Game.save(); Game.count_play()

func to_title() -> void:
	if Game.playing:
		Game.poi.halt(); Game.drops.bank(); Game.save(); Net.leave(); Net.forget(); _end()
	Game.leave_test()
	if Game.world == "": Game.reset_profile()      # that run is over
	var back := Game.practice; Game.leave_practice(); Enemies.I.paused = true
	hero.visible = true; World.I.tod = 0.68
	tcam.make_current(); ui.show_title()
	if back: ui.open_museum()

func _end() -> void:
	## Nothing from this run may reach the next one.
	var p := Game.player; Game.playing = false; Game.player = null; Daily.now = ""; Game.end_session(); p.queue_free()
	Combat.I.clear(); Game.drops.clear(); Enemies.I.clear(); _dummies()

func renew(id: String, level: int, ask := false) -> void:
	## A new run in the same room: the same people, and everybody starts from nothing. The host's world follows, as for somebody who joins.
	## Or the lift, also without a room: the next world, where everybody keeps what they carry, see Game.follow. Until we are there the save is the old one.
	## If it is on another map, everybody builds that first, and what the others say meanwhile waits. ask: the host has told us already, but we could not use it yet.
	var known := [Game.peer_builds, Game.peer_perks, Game.peer_powers, Game.peer_score].map(func(d): return d.duplicate())
	var on := Worlds.follows(id, Game.world); var alone := not Net.online; var ai := Mates.I.state() if on and Net.is_host else []      # an AI teammate takes the lift with you, but a new run begins without one
	Game.poi.halt(); Game.drops.bank(); Game.save(); ui.over.visible = false; _end()
	if Worlds.map_of(id) != Geo.map:
		Net.held = true; tcam.make_current(); id = await _ground(id, false, true); Net.held = false
		if not Net.online and not alone: Net.leave(); Net.forget(); ui.show_title(); ui.say(Loc.t("Connection lost"), true); return
	if alone: Game.follow(id); _begin(); Mates.I.restore(ai); Game.say_plus(); return
	Net.move_on(id, level); Game.enter_room_world(id); _begin(); Game.enter_room(); Mates.I.restore(ai)
	Game.peer_builds = known[0]; Game.peer_perks = known[1]; Game.peer_powers = known[2]; Game.peer_score = known[3]      # nobody says it again just because we begin anew
	if Net.is_host: for q in Net.peers: Game._send_world(q, true)
	elif ask: Net.to_host("resync", [])
	if on: Game.say_plus(); return
	Game.toast(Loc.t("A new run begins"), Kit.MINT, "door", Loc.f("Still room {0}. Everybody starts from nothing.", [Net.room]))

var _st := 0.0
func _process(dt: float) -> void:
	_rarely()
	if World.I == null or World.I.env == null: return
	if Game.player:
		_st -= dt
		if _st <= 0.0: _st = 0.15; World.I.stream_props(Game.player.global_position)
	elif tcam and tcam.current:
		var t := World.I.gt; var wide := get_viewport().get_visible_rect().size.aspect() > 1.3
		var p := roof + Vector3(1.0 + sin(t * 0.23) * 0.16, 1.55 + sin(t * 0.31) * 0.06, 4.9)
		tcam.look_at_from_position(p, roof + Vector3(-1.75 if wide else -1.2, 1.95, -2.0)); World.I.cam_pos = p; hero.animate(dt, 0.0)

func _restyle() -> void:
	_hero(); hero.visible = not Game.playing
	if Game.player: Game.player.restyle()
	if Net.online: Game.send_look(0)

var roof := Vector3.ZERO
func _hero() -> void:
	if hero: hero.queue_free()
	if roof == Vector3.ZERO: roof = ROOF; roof.y = World.I.ground_ray(Vector3(ROOF.x, 70, ROOF.z), 0.0, 60.0)
	hero = Look.hero(Game.color, Game.look); add_child(hero); hero.position = roof; hero.rotation.y = 0.55
