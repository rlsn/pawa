class_name Street
extends Node3D
## Mellow Springs, once Thea is home: the house stands where it was fought, with a car in the driveway, the light on, and two people who talk to you, see Story.
var people := {}
var lit := 0.0

func _ready() -> void:
	var a := Geo.arena("hoa"); var at := Vector3(a.p.x, 0.0, a.p.y) + Vector3(0, 0, -17.0); at.y = World.I.height(at.x, at.z); position = at
	var b := Boss.new(); b.name = "house"; add_child(b); b.exhibit("hoa"); b.set_process(false); b.visuals(0.016); b.rotation.y = PI      # its door looks at the middle of the lawn
	b.root.scale = Vector3.ONE
	if b.hoa_visual:
		b.hoa_visual.park()
		# The parked façade has the same footprint as the moving shell.
		_solid(Vector3.ZERO, Vector3(5.96, 4.0, 5.96))
		_solid(Vector3(0, 4.0, 0), Vector3(5.96, 0.7, 3.0))
		_solid(Vector3(0, 4.7, 0), Vector3(5.96, 0.6, 1.4))
		_solid(Vector3(-3.22, 0.28, -0.44), Vector3(0.55, 1.96, 2.95))
	else:
		for n in ["arml", "armr", "leg0", "leg1", "leg2", "leg3", "sh0", "sh1", "sh2", "sh3", "sh4"]: b.nodes[n].visible = false
		b.nodes.body.position = Vector3(0, 2.3, 0); b.nodes.body.rotation = Vector3.ZERO; _solid(Vector3.ZERO, Vector3(6.4, 7.0, 5.4))
	var m := Mk.new(); m.box(Vector3(6.2, 0.03, 4.0), Vector3(3.6, 0.06, 12.0), Color("b9b4aa")); m.at(Vector3(6.2, 0.05, 3.6)); Boss.car(m, 0); m.at()      # Boss.car leaves the pen at a wheel
	for i in 9: for s in [-1.0, 1.0]: m.box(Vector3(s * (9.6 + 0.0), 0.5, -2.0 + i * 1.2), Vector3(0.12, 1.0, 0.5), Color("fffdf2"), 0.7)
	m.cyl(Vector3(-2.6, 1.5, 3.4), 0.06, 0.08, 3.0, Color("3a4152"), 6); m.box(Vector3(-2.6, 3.1, 3.4), Vector3(0.5, 0.6, 0.5), Color(1, 1, 1, 0))
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = MuseumUi.mat_of(Color("ffd98a")); add_child(n); _solid(Vector3(6.2, 0, 3.6), Vector3(2.6, 2.0, 4.8))
	for q in [["margot", Story.WHO.margot, Vector3(-1.4, 0, 5.4)], ["thea", Story.WHO.thea, Vector3(3.4, 0, 5.6)]]:
		var r := Guise.of(q[0]); add_child(r); r.position = q[2]; r.position.y = World.I.height(at.x + q[2].x, at.z + q[2].z) - at.y; people[q[0]] = r
		var l := Label3D.new(); l.font = Kit.font("bold"); l.text = Loc.t(q[1].n); l.font_size = 60; l.outline_size = 16; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = r.get_meta("high", 2.4); l.modulate = (q[1].c as Color).lightened(0.3); l.visibility_range_end = 30.0; r.add_child(l)

func _solid(p: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; c.position.y = s.y * 0.5; b.add_child(c); b.position = p; add_child(b)

func _process(dt: float) -> void:
	var p := Game.player; if p == null: return
	var d := p.global_position.distance_to(global_position); visible = d < 260.0; if d > 90.0: return
	for k in people: var r: Rig = people[k]; var o := p.global_position - r.global_position; r.animate(dt, 0.0); r.rotation.y = lerp_angle(r.rotation.y, atan2(-o.x, -o.z) if o.length() < 14.0 else PI, dt * 3.0)
	lit -= dt; if lit <= 0.0: lit = 0.4; Fx.light(global_position + Vector3(-2.6, 3.2, 3.4), Color("ffd98a"), 2.4, 11.0, 0.55)
