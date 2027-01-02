extends Node3D
## Drive the mechanical house before its hit volumes are sampled. The game owns
## position, damage and spell beats. Clips are in-place, in metres and seconds.

const MODEL := "res://art/hoa/hoa.glb"
const FINISH := preload("res://shaders/hoa.gdshader")
const CLIPS := ["idle", "walk", "mow_brace", "mow_loop", "mow_brake", "cast", "stomp", "rage", "bow"]
const WALK_METRES := 5.0
const LOOP_METRES := 12.0
const HOUSE_MESHES := ["geo_house", "geo_brow_l", "geo_brow_r", "geo_pupil_l", "geo_pupil_r", "geo_jaw", "geo_chimney"]
# First release, interval before difficulty scaling, and gesture. Multi-shot
# volleys use one readable movement per group, not one snap per projectile.
const BEATS := {
	"hedge": [0.60, 0.75, "cast"], "sprinkle": [0.60, 0.84, "cast"],
	"bins": [0.60, 1.20, "stomp"], "patrol": [0.60, 2.60, "cast"],
	"parking": [1.85, 1.60, "stomp"], "fines": [2.70, 2.10, "stomp"],
	"gnomes": [0.60, 1.24, "cast"], "mail": [0.60, 0.72, "cast"],
	"garage": [0.60, 1.25, "cast"], "meeting": [0.60, 0.80, "cast"],
	"bylaw": [1.75, 1.30, "stomp"], "leaves": [0.0, 0.75, "cast"],
	"inspect": [1.60, 0.0, "stomp"]
}

var skeleton: Skeleton3D
var player: AnimationPlayer
var focus_pid := 0
var skill := ""
var elapsed := 0.0
var span := 0.0
var slack := 1.0
var turn := 0.0
var clip := ""
var _last_yaw := 0.0
var _mode := ""
var _mode_age := 0.0
var _age := 0.0
var _blade := 0.0
var _fan := 0.0
var _angular_speed := 0.0
var _before := {}
var _bones := {}
var _letters: Array[MeshInstance3D] = []
var _mech: Array[MeshInstance3D] = []
var _accent := ""
var _accent_t := 0.0
var _new_gesture := false
var _build_t := -1.0
var _backwards := false
var _stride := false
var _pet := false
var _street := false
var _vent := 0.0
var _loop_key := "mow_loop"

func bind(scene: PackedScene, mat: ShaderMaterial, companion := false) -> bool:
	if not scene: return false
	# A joining player may never receive Margot's entrance cue.
	_pet = companion
	var model := scene.instantiate()
	add_child(model)
	var sk := model.find_children("*", "Skeleton3D", true, false)
	var ap := model.find_children("*", "AnimationPlayer", true, false)
	if sk.size() != 1 or ap.size() != 1: return false
	skeleton = sk[0]
	player = ap[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# The editor strips the "_loop" import hint. Runtime GLTFDocument keeps it.
	if not player.has_animation(_loop_key): _loop_key = "mow"
	for key in CLIPS:
		var imported: String = _loop_key if key == "mow_loop" else key
		if not player.has_animation(imported): return false
		player.get_animation(imported).loop_mode = Animation.LOOP_LINEAR if key in ["idle", "walk", "mow_loop"] else Animation.LOOP_NONE
	for i in skeleton.get_bone_count(): _bones[String(skeleton.get_bone_name(i))] = i
	for bone in ["house", "disc_fan", "disc_port", "blade_fan", "blade_port", "rotor", "arm_fan", "arm_port", "sleeve_fan", "sleeve_port", "head_fan", "head_port"]:
		if not _bones.has(bone): return false
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	if parts.is_empty(): return false
	# Both rigid meshes share one atlas. Keep the original actor material for
	# procedural letters, which have no UVs. Rig.fx still controls this instance.
	var imported := (parts[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	if not imported or not imported.albedo_texture or not imported.normal_texture or not imported.roughness_texture:
		return false
	_make_letters(mat.duplicate() as ShaderMaterial)
	mat.shader = FINISH
	mat.set_shader_parameter("base_tex", imported.albedo_texture)
	mat.set_shader_parameter("normal_tex", imported.normal_texture)
	mat.set_shader_parameter("orm_tex", imported.roughness_texture)
	for mesh in parts:
		mesh.material_override = mat
		mesh.extra_cull_margin = 3.0
		if not String(mesh.name).to_lower() in HOUSE_MESHES: _mech.append(mesh)
	_play("idle", 0.0)
	player.advance(0.0)
	return true

func _make_letters(mat: ShaderMaterial) -> void:
	var m := Mk.new()
	var paper := Color("fff3d9")
	m.box(Vector3.ZERO, Vector3(0.78, 0.49, 0.055), Color("88522e"))
	m.box(Vector3.ZERO, Vector3(0.74, 0.45, 0.064), paper)
	for s in [-1, 1]:
		m.at(Vector3(0.17 * s, 0.073, -0.036), Vector3(0, 0, 0.54 * s))
		m.box(Vector3.ZERO, Vector3(0.39, 0.026, 0.014), Color("c9945c"))
	m.at(Vector3(0.0, -0.022, -0.05), Vector3(PI * 0.5, 0, 0))
	m.cyl(Vector3.ZERO, 0.08, 0.08, 0.036, Color("c43e2c"), 8)
	var letter := m.mesh()
	for i in 5:
		var card := MeshInstance3D.new()
		card.mesh = letter
		card.material_override = mat
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(card)
		_letters.append(card)

func begin(which: String, seconds: float, interval: float, pid: int) -> void:
	skill = which
	elapsed = 0.0
	span = seconds
	slack = interval
	focus_pid = pid

func snapshot(mode: String, intro: float) -> Dictionary:
	return {"mode": mode, "intro": intro, "move": skill, "time": elapsed, "duration": span,
		"slack": slack, "pid": focus_pid, "turn": turn, "clip": clip, "mode_age": _mode_age,
		"blade": _blade, "fan": _fan, "motor": _angular_speed, "build_t": _build_t,
		"accent": _accent, "accent_t": _accent_t, "position": player.current_animation_position if player.is_playing() else 0.0}

func restore(d: Dictionary) -> void:
	var joining: bool = _age < 0.1 or d.mode != _mode or d.move != skill or absf(d.time - elapsed) > 0.4
	begin(d.move, d.duration, d.slack, d.pid)
	elapsed = d.time
	_mode = d.mode
	_mode_age = d.mode_age
	_accent = d.accent
	_accent_t = d.accent_t
	_build_t = d.get("build_t", -1.0)
	if not joining: return
	_unlayer()
	turn = d.turn
	_blade = d.get("blade", _blade)
	_fan = d.get("fan", _fan)
	_angular_speed = d.get("motor", _angular_speed)
	if d.clip in CLIPS:
		_play(d.clip, 0.0)
		player.seek(d.position, true)

func _gesture(key: String, at := 0.0) -> void:
	_accent = key
	_accent_t = at
	_new_gesture = true

func cue(key: String, args: Array) -> void:
	match key:
		"mode":
			if _mode == "charge" and args[0] == "": _gesture("mow_brake")
			_mode = args[0]
			_mode_age = 0.0
			if _mode == "brace" or _mode == "charge": _accent = ""
		"phase":
			skill = ""
			_build_t = -1.0
			_gesture("rage")
		"wave", "open":
			if _accent != "rage" and _mode == "": _gesture("stomp")
		"build": _build_t = 0.8 - 0.32
		"out":
			_pet = true
			_mode = ""
			skill = ""
			_build_t = -1.0
			turn = 0.0
			_gesture("bow")
		"bow": _gesture("bow")
		"drop": _gesture("mow_brace")
		"landing": _gesture("stomp", 0.59)
		"lamp", "window": _gesture("cast")

func _play(key: String, blend: float) -> void:
	clip = key
	player.play(_loop_key if key == "mow_loop" else key, blend)

func _advance_beat(dt: float) -> void:
	elapsed += dt
	_accent_t += dt
	if _accent != "" and _accent_t >= player.get_animation(_accent).length: _accent = ""
	if elapsed > span: skill = ""
	if _build_t >= 0.0:
		_build_t -= dt
		if _build_t < 0.0 and _accent == "" and _mode == "": _gesture("cast")
	if _mode != "" or _accent in ["mow_brake", "rage", "bow"] or not BEATS.has(skill): return
	var beat: Array = BEATS[skill]
	var interval: float = beat[1] * (1.0 if skill == "leaves" else slack)
	var offset := 0.59 if beat[2] == "stomp" else 0.32
	var first: float = beat[0] - offset
	var since := elapsed - first
	if since < 0.0: return
	if interval > 0.0: since = fmod(since, interval)
	if since < dt or elapsed <= dt: _gesture(beat[2], since)

func _locomotion(dt: float, speed: float, mode: String) -> void:
	# The lower deck covers the actual displacement. Short arm movements are
	# layered over a moving chassis so a volley never freezes a planted foot.
	_stride = speed > (0.18 if _stride else 0.45)
	var next := "walk" if _stride else "idle"
	if _accent != "" and (not _stride or not _accent in ["cast", "stomp"]): next = _accent
	if mode == "brace": next = "mow_brace"
	if mode == "charge": next = "mow_loop"
	if next != clip or (_new_gesture and next == _accent):
		var repeat := next == clip
		var blend := 0.0 if next == "mow_loop" else (0.07 if next == "mow_brake" else 0.12)
		_play(next, blend)
		if next == _accent and (repeat or _accent_t > dt): player.seek(maxf(0.0, _accent_t - dt), true)
	_new_gesture = false
	var rate := 1.0
	if next == "walk": rate = clampf(speed / WALK_METRES, 0.06, 2.8) * (-1.0 if _backwards else 1.0)
	if next == "mow_loop": rate = clampf(speed / LOOP_METRES * player.get_animation(_loop_key).length, 0.24, 1.5)
	player.speed_scale = rate
	player.advance(dt)

func _unlayer() -> void:
	for idx in _before: skeleton.set_bone_pose(idx, _before[idx])
	_before.clear()

func _layer(name_: String, rot: Quaternion, lift := Vector3.ZERO) -> void:
	if not _bones.has(name_): return
	var idx: int = _bones[name_]
	var local := skeleton.get_bone_pose(idx)
	if not _before.has(idx): _before[idx] = local
	local.basis = Basis(rot) * local.basis
	local.origin += lift
	skeleton.set_bone_pose(idx, local)

func at(name_: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(_bones[name_]).origin

func _turret(dt: float, aim: float, mode: String, kick: float) -> void:
	# In the bind pose bone Y points forward, Z up. Turn only the house and
	# its descendants. The feet and pelvis retain their own movement axes.
	var sweep := 0.0
	var t := (elapsed - 0.6) / slack
	var envelope := smoothstep(0.0, 0.55, elapsed) * smoothstep(0.0, 0.55, span - elapsed)
	match skill:
		"sprinkle": sweep = 2.8 * sin(t * 0.5)
		"hedge": sweep = 1.42 * sin(t * PI / 1.5)
		"patrol": sweep = 1.58 * sin(t * PI / 1.3 - PI * 0.5)
		"bylaw": sweep = 1.26 * cos(t * PI / 1.3)
		"meeting": sweep = t * TAU / 3.2
		"garage", "parking": sweep = 0.68 * sin(t * 3.2)
		"fines", "gnomes", "mail": sweep = 0.44 * sin(t * 4.1)
	var locked := mode in ["brace", "charge"] or _accent == "mow_brake" or _pet
	var wanted := 0.0 if locked else aim + wrapf(sweep, -PI, PI) * envelope
	turn = lerp_angle(turn, wanted, 1.0 - exp(-dt * (13.0 if locked else 8.5)))
	turn = wrapf(turn, -PI, PI)
	if mode == "charge" or mode == "brace" and _mode_age > 0.6: turn = 0.0
	if turn != 0.0: _layer("house", Quaternion(Vector3.BACK, turn))
	if not locked:
		var pulse := 0.0
		if _accent in ["cast", "stomp"]:
			var hit := 0.32 if _accent == "cast" else 0.59
			pulse = smoothstep(0.0, hit, _accent_t) * (1.0 - smoothstep(hit, hit + 0.34, _accent_t))
		var lift := (0.32 if skill in ["leaves", "mail"] else 0.1) * envelope
		var push := 0.12 * kick + pulse * (0.19 if _stride else 0.05)
		var wave := sin(t * 4.2) * envelope if skill in ["sprinkle", "garage", "patrol"] else 0.0
		var extension := 0.78 * minf(1.0, absf(turn) * 1.8)
		_shoulder("fan", 1.0, lift + push * (1.0 + wave * 0.72), extension)
		_shoulder("port", -1.0, lift + push * (1.0 - wave * 0.72), extension)
		if _stride: _layer("jaw", Quaternion.IDENTITY, Vector3(0, 0, -0.09 * pulse))
	_layer("chimney", Quaternion(Vector3.UP, 0.032 * sin(_age * 8.5) + kick * 0.07))

func _shoulder(side: String, sign_: float, pitch: float, extension: float) -> void:
	# Slide the telescopic link clear of the feet as the upper deck turns.
	# Cancel the added shoulder rotation at the gimbal, in the gimbal's own
	# space. This keeps the long rotating blade parallel to the ground.
	var arm := "arm_" + side
	var link := "sleeve_" + side
	var joint := skeleton.get_bone_pose_rotation(_bones[arm]) * skeleton.get_bone_pose_rotation(_bones[link])
	var raise := Quaternion(Vector3.UP, -sign_ * minf(0.30, pitch))
	_layer(arm, raise)
	_layer(link, Quaternion.IDENTITY, Vector3(sign_ * extension, 0, 0))
	_layer("head_" + side, joint.inverse() * raise.inverse() * joint)

func _motors(dt: float, mode: String, phase: int) -> void:
	var fast := mode == "charge" or mode == "brace" and _mode_age > 0.25
	var target := 15.5 if fast else (4.1 if phase == 2 else 1.3)
	_angular_speed = move_toward(_angular_speed, target, dt * (20.0 if fast else 8.0))
	# Limit the angular step below half the spacing between identical blades.
	_blade = fmod(_blade + minf(dt * _angular_speed, 1.22), TAU * 4.0)
	_fan = fmod(_fan + minf(dt * (3.7 + 0.63 * _angular_speed), 0.88), TAU)
	# Correct the short piston travel lost to interpolation between baked
	# frames. Use model space so this also works when the house shrinks.
	for side in ["fan", "port"]:
		var disc := skeleton.get_bone_global_pose(_bones["disc_" + side])
		var tilt := Vector2(disc.basis.z.x, disc.basis.z.z).length()
		var retract := maxf(0.135 + 0.79 * tilt, 2.66 * tilt - 0.35) - disc.origin.y
		if retract > 0.0:
			var head := skeleton.get_bone_global_pose(_bones["head_" + side])
			_layer("rod_" + side, Quaternion.IDENTITY, head.basis.inverse() * Vector3.UP * retract)
	_layer("blade_fan", Quaternion(Vector3.BACK, _blade))
	_layer("blade_port", Quaternion(Vector3.BACK, -_blade))
	_layer("disc_fan", Quaternion(Vector3.BACK, _blade * 0.25))
	_layer("disc_port", Quaternion(Vector3.BACK, -_blade * 0.25))
	_layer("rotor", Quaternion(Vector3.RIGHT, _fan))

func _details(dt: float, mode: String, phase: int, preview: bool) -> void:
	for i in _letters.size():
		var card := _letters[i]
		card.visible = not _pet and skill in ["mail", "fines", "bylaw"] and mode == ""
		if not card.visible: continue
		var a := -_age * (0.85 if phase == 2 else 0.53) + i * TAU / 5
		card.position = Vector3(cos(a) * 5.1, 3.75 + sin(_age * 1.6 + i * 2.0) * 0.55, sin(a) * 4.2)
		card.rotation = Vector3(0.18, -a - PI * 0.5, sin(_age + i) * 0.19)
	if preview or _pet or not Fx.I: return
	_vent -= dt
	if _vent > 0.0: return
	_vent = 0.055 if mode == "charge" else (0.093 if phase == 2 else 0.155)
	var puff := global_basis * Vector3(-1.8, 1.6, 0.0)
	Fx.p(at("FX_flue"), puff, Color(0.48, 0.42, 0.38, 0.54), 1.4, 0.29, 1.0, -1.3, 1.2, 0.0, 0.0, 2.0)
	if mode == "charge":
		for side in ["fan", "port"]:
			Fx.p(at("FX_cut_" + side), global_basis * Vector3(3.5 if side == "fan" else -3.5, 3.0, 4.0), Color("b8c463"), 0.45, 0.17, 0.04, 12.0, 1.1, 0.0, 1.8)

func pose(dt: float, displacement: Vector3, yaw: float, aim: float, mode: String, phase: int, kick: float, preview: bool) -> void:
	if _street: return
	_unlayer()
	_age += dt
	_mode_age += dt
	_advance_beat(dt)
	var flat := Vector2(displacement.x, displacement.z).length()
	var steering := absf(wrapf(yaw - _last_yaw, -PI, PI)) * 1.8
	_last_yaw = yaw
	if flat > 0.0001: _backwards = displacement.dot(Vector3.FORWARD.rotated(Vector3.UP, yaw)) < 0.0
	var speed := maxf(flat, steering) / maxf(dt, 0.0001)
	_locomotion(dt, speed, mode)
	_turret(dt, aim, mode, kick)
	_motors(dt, mode, phase)
	_details(dt, mode, phase, preview)

func park() -> void:
	_street = true
	_unlayer()
	player.stop()
	skeleton.reset_bone_poses()
	for part in _mech: part.visible = false
	for card in _letters: card.visible = false
	position.y = -to_local(at("house")).y
