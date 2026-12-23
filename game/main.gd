extends Node3D
## Boot order and game flow.
var ui: Ui
var tcam: Camera3D
var args: PackedStringArray
var hero: Rig                      # stands on a roof behind the title menu
const ROOF := Vector3(-43.5, 0, 141.5)

func _ready() -> void:
	args = OS.get_cmdline_user_args()
	ui = Ui.new(); add_child(ui)
	ui.on_start = start; ui.on_quit = to_title; ui.on_color = _hero
	var w := World.new(); add_child(w)
	await w.setup(ui.progress)
	add_child(Fx.new()); add_child(Combat.new()); add_child(Enemies.new())
	Game.drops = Drops.new(); add_child(Game.drops)
	await ui.progress(0.9, "Bribing the shopkeepers")
	Game.poi = Pois.new(); add_child(Game.poi)
	tcam = Camera3D.new(); tcam.far = 1500; tcam.fov = 50; add_child(tcam); _hero()
	ui.apply_quality(int(Game.settings.quality))
	_dummies()
	tcam.make_current(); _process(0.0); await Combat.I.rehearse(roof + Vector3(-1.0, 0.1, -1.0))
	await ui.progress(1.0, "Ready")
	Net.joined.connect(_joined)
	to_title()
	for a in args:
		if a.begins_with("--play="): add_child(load("res://tools/%s.gd" % a.trim_prefix("--play=")).new())
	if args.has("--shots"): add_child(load("res://tools/shots.gd").new())

func _dummies() -> void:
	for p in World.I.data.poi: if p.t == "dummy" and Net.is_host: Enemies.I.spawn("dummy", p.p, 0.0, -1, [""])

func start(mode: String, code: String) -> void:
	if mode == "solo": _begin(); return
	Net.join(Net.default_url(), code if mode == "join" else "", Game.pname, Game.color)

func _joined() -> void:
	if not Game.playing: _begin()
	elif Net.by_hand: ui.close_all()
	Game.enter_room()
	Game.toast(Loc.f("Back in room {0}", [Net.room]) if Net.retrying() else Loc.f("Room {0}. Share the code, or copy an invite from the pause menu.", [Net.room]), Kit.SUN)

func _begin() -> void:
	Game.end_session()
	Game.bosses_down = Game.my_bosses.duplicate()
	var p := Player.new(); p.spawn_point = Game.poi.spawnp + Vector3(0, 0.4, 0); Game.player = p
	add_child(p); p.global_position = p.spawn_point
	Game.playing = true; Game.recompute(); p.hp = p.max_hp; p.pid = Net.my_id
	var c := Geo.CITY; p.yaw = atan2(p.global_position.x - c.x, p.global_position.z - c.y)
	for q in World.I.data.poi: if q.t == "station" and q.n == Geo.TOWNS[0].n: Game.stations[str(q.id)] = true
	hero.visible = false; World.I.tod = 0.36
	Enemies.I.paused = false
	ui.enter_play()
	Game.save()
	if Game.owed > 0: Game.later(4.0, Game.offer_perk)

func to_title() -> void:
	if Game.playing:
		Game.poi.settle(); Game.drops.bank(); Game.save(); Net.leave(); Net.forget(); Game.playing = false
		var p := Game.player
		Game.player = null; Game.end_session(); p.queue_free()       # nothing from this run may reach the next one
		Combat.I.clear(); Game.drops.clear(); Enemies.I.clear(); Game.poi.reset(); _dummies()
	Enemies.I.paused = true
	hero.visible = true; World.I.tod = 0.68
	tcam.make_current(); ui.show_title()

var _st := 0.0
func _process(dt: float) -> void:
	if World.I == null or World.I.env == null: return
	if Game.player:
		_st -= dt
		if _st <= 0.0: _st = 0.15; World.I.stream_props(Game.player.global_position)
	elif tcam and tcam.current:
		var t := World.I.gt; var wide := get_viewport().get_visible_rect().size.aspect() > 1.3
		var p := roof + Vector3(1.0 + sin(t * 0.23) * 0.16, 1.55 + sin(t * 0.31) * 0.06, 4.9)
		tcam.look_at_from_position(p, roof + Vector3(-1.75 if wide else -1.2, 1.95, -2.0)); World.I.cam_pos = p; hero.animate(dt, 0.0)

var roof := Vector3.ZERO
func _hero() -> void:
	if hero: hero.queue_free()
	if roof == Vector3.ZERO: roof = ROOF; roof.y = World.I.ground_ray(Vector3(ROOF.x, 70, ROOF.z), 0.0, 60.0)
	hero = Rig.new().build("hero", Game.HERO_COLORS[Game.color], Color("343a52"), Color("f0c8a4"), Color("9ff4ff")); add_child(hero); hero.position = roof; hero.rotation.y = 0.55
