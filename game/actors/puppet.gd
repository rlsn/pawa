class_name Puppet
extends Node3D
## Another player, replayed from the network.
var pid := 0
var pname := ""
var color := 0
var look: Array = []
var hp := 100.0
var max_hp := 100.0
var down := false
var velocity := Vector3.ZERO
var rig: Rig
var tp := Vector3.ZERO
var ty := 0.0
var pitch := 0.0
var ground := true
var firing := false
var got := false
var gliding := false

func _ready() -> void:
	rig = Look.hero(color, look); add_child(rig); visible = false
	Net.on("ps", func(f, a): if Game.puppets.has(f): Game.puppets[f]._ps(a[0]))
	Net.on("pcast", func(f, a): if Game.puppets.has(f): Game.puppets[f]._cast(a))
	Net.on("pdown", func(f, _a): if Game.puppets.has(f): Game.event(Loc.f("{0} is down! Hold F to help", [Game.name_of(f)]), Color("ff7a7a")); Fx.boom(Game.puppets[f].center(), 3.0, 0, Color("ff7a7a")))

func center() -> Vector3: return global_position + Vector3.UP * 0.95
func can_be_hit() -> bool: return not down
func restyle(c: int, l: Array) -> void:
	color = c; look = l; if rig == null: return
	var old := rig; rig = Look.hero(c, l); rig.rotation = old.rotation; rig.swim = old.swim; add_child(rig); old.queue_free(); rig.animate(0.0, 0.0)
func hurt(_a, _b, _c, _d, _e := false) -> void: pass

func _ps(b: PackedByteArray) -> void:
	if b.size() < 24: return
	tp = Vector3(b.decode_float(0), b.decode_float(4), b.decode_float(8)); velocity = Vector3(b.decode_half(12), b.decode_half(14), b.decode_half(16))
	ty = b.decode_u8(18) / 255.0 * TAU; pitch = b.decode_s8(19) / 80.0
	var f := b.decode_u8(20); if down and f & 2 == 0: Game.event(Loc.f("{0} is back up", [pname]), Color("8dffb0"))
	ground = f & 1 != 0; down = f & 2 != 0; firing = f & 4 != 0; rig.swim = f & 8 != 0; gliding = f & 16 != 0; rig.busy = firing; hp = b.decode_u16(21); max_hp = b.decode_u8(23) * 5.0
	if not got or position.distance_to(tp) > 25.0: position = tp; got = true; visible = true

func _cast(a: Array) -> void:
	Combat.I.cast(Player.ctx(a, false, self), a[1], a[2], a[3])
	if a[0] < 2: rig.arm["l" if a[0] == 0 else "r"] = 1.0      # 2: not from a hand
	Melee.wield(rig, a[0], a[1])
	Sfx.at(Player._snd(Mods.at(a[1][1][0][0])), a[2], -10.0)

func _process(dt: float) -> void:
	tp += velocity * dt * 0.8
	position = position.lerp(tp, 1.0 - exp(-dt * 14.0)); rig.rotation.y = lerp_angle(rig.rotation.y, ty, 1.0 - exp(-dt * 14.0))
	if down: rig.rotation.x = lerpf(rig.rotation.x, -PI * 0.5, dt * 8.0); return
	rig.rotation.x = 0.0; rig.position = Vector3.ZERO
	rig.under = position.x > 1900.0 and Geo.realm_at(position.x, position.z) == 3; rig.tilt = atan2(velocity.y, maxf(Vector2(velocity.x, velocity.z).length(), 1.0)) if rig.under else 0.0
	rig.animate(dt, velocity.length() if rig.under else Vector2(velocity.x, velocity.z).length(), ground or rig.swim, velocity.y, pitch if firing else 0.0, 0.0)
