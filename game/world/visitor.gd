class_name Visitor
extends Node3D
## Somebody of the cast who stands around in the world and can be talked to, see Story.visit. They look at whoever comes close, and wave.
var who := ""; var duel := ""      # the boss they are when you take them up on it
var spot: Array = []      # where they were put, as it is written on the page
var rig: Rig; var leaving := -1.0; var waved := false

func _ready() -> void:
	var w: Dictionary = Story.WHO[who]; position.y = World.I.height(position.x, position.z, position.y); rig = Guise.of(who); add_child(rig); rig.rotation.y = randf() * TAU
	var l := Label3D.new(); l.font = Kit.font("bold"); l.text = Loc.t(w.n); l.font_size = 60; l.outline_size = 16; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = rig.get_meta("high", 2.4); l.modulate = (w.c as Color).lightened(0.3); l.visibility_range_end = 40.0; add_child(l)
	Fx.shell(global_position + Vector3.UP, 5.0, w.c, 0.6, true); if duel != "": Sfx.at("chime", global_position, 0.0)
func go() -> void: leaving = 0.0; Fx.shell(global_position + Vector3.UP, 4.0, Story.WHO[who].c, 0.4, true); queue_free()
func _process(dt: float) -> void:
	var p := Game.player; if p == null: return
	var o := p.global_position - global_position; visible = o.length() < 260.0; if o.length() > 90.0: return
	rig.animate(dt, 0.0); if o.length() < 18.0: rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-o.x, -o.z), dt * 4.0); if not waved: waved = true; rig.act = 6; rig.act_t = 0.0
	if rig.act == 6 and rig.act_t > 2.4: rig.act = -1
	elif waved and o.length() > 45.0: waved = false      # and again when you come back
	if duel != "" and fmod(Fx.I.now, 1.4) < dt: Fx.shell(global_position + Vector3.UP * 0.2, 2.2, Color(Story.WHO[who].c, 0.6), 1.2, true)
