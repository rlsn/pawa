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
var age := 0.0                 # seconds since they last said where they are
var gliding := false
var raised := 0.0              # seconds in which their own game may still say they are down: we have just got them up
var curse := Curse.new(self)   # what a boss has put on them
var help_id := 0               # whom, so the count starts over with the next one
var help_t := 0.0              # how long they have been getting somebody up

func _ready() -> void:
	rig = Look.hero(color, look); add_child(rig); visible = false

func center() -> Vector3: return global_position + Vector3.UP * 0.95
func can_be_hit() -> bool: return not down
func restyle(c: int, l: Array) -> void:
	color = c; look = l; if rig == null: return
	var old := rig; rig = Look.hero(c, l); rig.rotation = old.rotation; rig.swim = old.swim; add_child(rig); old.queue_free(); rig.animate(0.0, 0.0)
func hurt(_a, _b, _c, _d, _e := false) -> void: pass

func raise() -> void:
	## We got them up. They stand here at once, or whoever still holds the key would begin all over again until the news has been there and back.
	if not down: return
	down = false; raised = 1.5; Rescue.up(self)

func _ps(b: PackedByteArray) -> void:
	if b.size() < 24: return
	tp = Vector3(b.decode_float(0), b.decode_float(4), b.decode_float(8)); velocity = Vector3(b.decode_half(12), b.decode_half(14), b.decode_half(16))
	ty = b.decode_u8(18) / 255.0 * TAU; pitch = b.decode_s8(19) / 80.0
	var f := b.decode_u8(20); var back := (down or raised > 0.0) and f & 2 == 0; if back: Game.event(Loc.f("{0} is back up", [pname]), Color("8dffb0"))
	age = 0.0; ground = f & 1 != 0; down = f & 2 != 0 and raised <= 0.0; firing = f & 4 != 0; rig.swim = f & 8 != 0; gliding = f & 16 != 0; rig.helping = f & 32 != 0; rig.dance = f >> 6; rig.busy = firing; hp = b.decode_u16(21); max_hp = b.decode_u8(23) * 5.0
	if not got or position.distance_to(tp) > 25.0: position = tp; got = true; visible = true
	if back and raised <= 0.0: Rescue.up(self)
	if back: raised = 0.0

func _cast(a: Array) -> void:
	Combat.I.cast(Player.ctx(a, false, self), a[1], a[2], a[3])
	if a[0] < 2: rig.arm["l" if a[0] == 0 else "r"] = 1.0      # 2: not from a hand
	Melee.wield(rig, a[0], a[1])
	Sfx.at(Player._snd(Mods.at(a[1][1][0][0])), a[2], -10.0)

func _process(dt: float) -> void:
	age += dt; raised = maxf(raised - dt, 0.0)
	if age < 0.6: tp += velocity * dt * 0.8      # nothing new from them: stop guessing where they went
	position = position.lerp(tp, 1.0 - exp(-dt * 14.0)); rig.rotation.y = lerp_angle(rig.rotation.y, ty, 1.0 - exp(-dt * 14.0))
	help_t = help_t + dt if rig.helping and not down and age < 1.0 else 0.0; var pal: Node3D = Rescue.target(self) if help_t > 0.0 else null; var whom: int = pal.get_instance_id() if pal else 0
	if whom != help_id: help_id = whom; help_t = minf(help_t, dt)
	rig.position = Vector3.ZERO; Daily.wear(rig, true)
	rig.under = Geo.where(position) == 3
	if down: Rescue.lie(self, dt); return
	rig.rotation.x = 0.0; rig.rotation.z = 0.0
	rig.tilt = atan2(velocity.y, maxf(Vector2(velocity.x, velocity.z).length(), 1.0)) if rig.under else 0.0
	Emote.step(self, dt)
	rig.animate(dt, velocity.length() if rig.under else Vector2(velocity.x, velocity.z).length(), ground or rig.swim, velocity.y, pitch if firing else 0.0, 0.0)
	curse.step(dt); rig.visible = true; curse.show(dt, Vector2(velocity.x, velocity.z).length(), ground or rig.swim, velocity.y)
