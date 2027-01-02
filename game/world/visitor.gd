class_name Visitor
extends Node3D
## Somebody of the cast who is about in the world, see Story.visit. They walk up and down around their place, stop when somebody comes close, and wave.
const WIDE := 8.0              # so far from their place, at most
const LEG := 10.0              # seconds from one stop to the next
const PACE := 2.7              # metres a second
var who := ""; var duel := ""      # the boss they are when you take them up on it
var l: Label3D; var told := 0
var spot: Array = []      # where they were put, as it is written on the page
var rig: Rig; var waved := false; var still := false      # still: they have sat down, or have something to do here
var home := Vector3.ZERO; var from := Vector3.ZERO; var to := Vector3.ZERO; var leg := -1

func _ready() -> void:
	var w: Dictionary = Story.WHO[who]; position.y = World.I.height(position.x, position.z, position.y); home = position; from = home; to = home; rig = Guise.of(who) if who != "thea" else _radio(); add_child(rig); rig.rotation.y = randf() * TAU
	l = Label3D.new(); l.font = Kit.font("bold"); _sign(); l.font_size = 60; l.outline_size = 16; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = rig.get_meta("high", 2.4); l.modulate = (w.c as Color).lightened(0.3); l.visibility_range_end = 60.0; add_child(l)
	Fx.shell(global_position + Vector3.UP, 5.0, w.c, 0.6, true)
func _sign() -> void: told = Floors.front(); l.text = Loc.t(title()) + ("  " + Loc.f("Level {0}", [told + 1]) if duel != "" else "")      # they keep up with you
func title() -> String: return "Radio" if who == "thea" else Story.WHO.sisters.n if duel == "sisters" else Story.WHO[who].n
func _radio() -> Rig:
	## Nobody sees Thea until she is home. Somebody has lost the radio of a car, and it is still on.
	still = true; var r := Rig.new(); var m := Mk.new(); m.box(Vector3(0, 0.42, 0), Vector3(0.9, 0.5, 0.34), Color("2b3350")); m.box(Vector3(0, 0.5, -0.18), Vector3(0.44, 0.14, 0.02), Color("9fd0ff", 0.0)); for x in [-0.33, 0.33]: m.at(Vector3(x, 0.42, -0.18), Vector3(PI * 0.5, 0, 0)); m.cyl(Vector3.ZERO, 0.09, 0.09, 0.05, Color("c9d1e0"), 10)
	m.at(Vector3(0.36, 0.9, 0), Vector3(0, 0, -0.3)); m.cyl(Vector3.ZERO, 0.012, 0.012, 0.6, Color("c9d1e0"), 5); m.at(); var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = MuseumUi.mat_of(Color("9fd0ff")); r.add_child(n); r.set_meta("high", 1.5); r.seated = true; return r
func go() -> void: Fx.shell(global_position + Vector3.UP, 4.0, Story.WHO[who].c, 0.4, true); queue_free()

func _stop(k: int) -> Vector3:
	## The same one on every screen: it follows from the time. Never into the water, and never through a wall.
	var rng := RandomNumberGenerator.new(); rng.seed = hash([who, k, int(home.x), int(home.z)])
	for _i in 6:
		var q := home + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(2.0, WIDE); var h := World.I.height(q.x, q.z, home.y); if absf(h - home.y) > 4.0 or World.I.sea(q.x, q.z, home.y): continue
		if [0.25, 0.5, 0.75, 1.0].all(func(u): var p := home.lerp(q, u); return not World.I.blocked(p.x, p.z, home.y)): return Vector3(q.x, h, q.z)
	return home
func _process(dt: float) -> void:
	var p := Game.player; if p == null: return
	var o := p.global_position - global_position; visible = o.length() < 260.0; if o.length() > 110.0: return
	if told != Floors.front(): _sign()
	if rig.parts.is_empty(): return      # a radio
	var near := o.length() < 11.0; var k := int(World.I.gt / LEG); var was := position
	if k != leg: leg = k; from = position; to = _stop(k)
	if not near and not still and not rig.seated:
		var d := to - position; d.y = 0.0; if d.length() > 0.15: position += d.normalized() * minf(PACE * dt, d.length())
		position.y = World.I.height(position.x, position.z, position.y)
	var v := position - was; v.y = 0.0; rig.animate(dt, v.length() / maxf(dt, 0.001))
	if v.length() > 0.001: rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-v.x, -v.z), dt * 7.0)
	elif o.length() < 18.0: rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-o.x, -o.z), dt * 4.0); if not waved: waved = true; rig.act = 6; rig.act_t = 0.0
	if rig.act == 6 and rig.act_t > 2.4: rig.act = -1
	elif waved and o.length() > 45.0: waved = false      # and again when you come back
	if duel != "" and fmod(Fx.I.now, 1.4) < dt: Fx.shell(global_position + Vector3.UP * 0.2, 2.2, Color(Story.WHO[who].c, 0.6), 1.2, true)
