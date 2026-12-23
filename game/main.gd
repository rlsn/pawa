extends Node3D
## Boot order and game flow.
var ui: Ui
var tcam: Camera3D
var args: PackedStringArray

func _ready() -> void:
	args = OS.get_cmdline_user_args()
	ui = Ui.new(); add_child(ui)
	ui.on_start = start; ui.on_quit = to_title
	var w := World.new(); add_child(w)
	await w.setup(ui.progress)
	add_child(Fx.new()); add_child(Combat.new()); add_child(Enemies.new())
	Game.drops = Drops.new(); add_child(Game.drops)
	await ui.progress(0.9, "Bribing the shopkeepers")
	Game.poi = Pois.new(); add_child(Game.poi)
	tcam = Camera3D.new(); tcam.far = 1500; tcam.fov = 65; add_child(tcam)
	ui.apply_quality(int(Game.settings.quality))
	_dummies()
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
	Game.enter_room()
	Game.toast("Room %s. Share the code, or copy an invite from the pause menu." % Net.room, Kit.SUN)

func _begin() -> void:
	Game.bosses_down = Game.my_bosses.duplicate()
	var p := Player.new(); p.spawn_point = Game.poi.spawnp + Vector3(0, 0.4, 0); Game.player = p
	add_child(p); p.global_position = p.spawn_point
	Game.playing = true; Game.recompute(); p.hp = p.max_hp; p.pid = Net.my_id
	var c := Geo.CITY; p.yaw = atan2(p.global_position.x - c.x, p.global_position.z - c.y)
	for q in World.I.data.poi: if q.t == "station" and q.n == Geo.TOWNS[0].n: Game.stations[str(q.id)] = true
	Enemies.I.paused = false
	ui.enter_play()
	Game.save()

func to_title() -> void:
	if Game.playing:
		Game.save(); Net.leave(); Game.playing = false
		for id in Game.puppets.keys(): Game.puppets[id].queue_free()
		Game.puppets.clear(); Game.boss = null; Enemies.I.clear(); _dummies()
		Game.player.queue_free(); Game.player = null
	Enemies.I.paused = true
	tcam.make_current(); ui.show_title()

var _st := 0.0
func _process(dt: float) -> void:
	if World.I == null or World.I.env == null: return
	if Game.player:
		_st -= dt
		if _st <= 0.0: _st = 0.15; World.I.stream_props(Game.player.global_position)
	elif tcam and tcam.current:
		var a := World.I.gt * 0.035 + 0.6; var c := Vector3(0, 40, -40)
		var p := Vector3(cos(a) * 330, 95 + sin(a * 2.0) * 25, sin(a) * 330 - 40)
		tcam.look_at_from_position(p, c); World.I.cam_pos = p
