class_name Drops
extends Node3D
## Coins and items on the ground. Local to each client; coins fly to you, items pop when touched.

var coins: Array = []          # {p, v, n, t}
var items: Array = []          # {p, v, it, node, t, id}
var shared := {}               # id -> item dict
var gone := {}                 # shared item id -> who got it. Everybody remembers, so any of us can take over as judge
var mm: MultiMesh

func _ready() -> void:
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var m := Mk.new(); m.at(Vector3.ZERO, Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.22, 0.22, 0.07, Color(1, 1, 1, 0), 10)
	mm.mesh = m.mesh(); mm.instance_count = 220; mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/actor.gdshader"); mt.set_shader_parameter("glow_col", Color("ffc93d")); n.material_override = mt
	n.custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func add(pos: Vector3, gold: int, its: Array, sh := -1) -> void:
	var n := clampi(int(sqrt(gold) * 1.3), 0, 16) if gold > 0 else 0
	for i in n:
		if coins.size() > 210: Game.gold += maxi(gold / n, 1); continue
		coins.append({"p": pos, "v": Vector3(randf_range(-5, 5), randf_range(5, 10), randf_range(-5, 5)), "n": gold / n + (1 if i < gold % n else 0), "t": 0.0})
	for i in its.size():
		var a := randf() * TAU
		var it = its[i]
		var d := {"p": pos, "v": Vector3(cos(a) * 3.6, 8.5, sin(a) * 3.6), "it": it, "t": 0.0, "id": sh, "node": _visual(it)}
		items.append(d)
		if sh >= 0: shared[sh] = d

func loose() -> int:
	var n := 0
	for o in coins: n += o.n
	return n

func bank() -> void: Game.gold += loose(); coins.clear()      # coins never get lost: far away ones, or those left when you quit, are paid out

func clear() -> void:
	for o in items: o.node.queue_free()
	coins.clear(); items.clear(); shared.clear(); gone.clear(); mm.visible_instance_count = 0

func shared_list() -> Array: return shared.values().map(func(o): return [o.p, o.it, o.id])

func keep() -> void:
	## Things lying here when we move to somebody else's world become ours alone.
	for o in items: o.id = -1; o.t = minf(o.t, 100.0)
	shared.clear(); gone.clear()

func rarity(it) -> Color:
	if it is Dictionary: return Mods.RARITY_COLOR[it.pot.rar]
	if it.begins_with("m:"): return Mods.RARITY_COLOR[Mods.get_mod(it.substr(2)).rar]
	return Color("ff6f8a")

func _visual(it) -> Node3D:
	var n := Node3D.new(); var c := rarity(it)
	var s := Sprite3D.new(); s.texture = Icons.tex("pot" if it is Dictionary else (it.substr(2) if it.begins_with("m:") else ("heart" if it == "heart" else (it if Game.DRINKS.has(it) else "cola"))))
	s.pixel_size = 0.0085; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.position.y = 0.75; s.render_priority = 2
	n.add_child(s)
	var b := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = 0.02; q.bottom_radius = 0.16; q.height = 5.0; q.radial_segments = 6; q.cap_top = false; b.mesh = q; b.position.y = 2.5
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = Color(c, 0.35); m.disable_fog = true; b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	add_child(n)
	return n

func _physics_process(dt: float) -> void:
	var pl := Game.player
	if pl == null: return
	var c := pl.center()
	var i := 0
	while i < coins.size():
		var o: Dictionary = coins[i]
		o.t += dt
		var to: Vector3 = c - o.p; var d := to.length()
		if o.t > 0.55 and d < 16.0 and not pl.down:
			o.v = o.v.lerp(to / maxf(d, 0.01) * (16.0 + o.t * 14.0), 1.0 - exp(-dt * 9.0)); o.p += o.v * dt
			if d < 1.1:
				Game.gold += o.n; Game.picked_up(); Sfx.play("coin", -14.0, randf_range(0.95, 1.2)); coins[i] = coins[-1]; coins.pop_back(); Game.changed.emit(); continue
		else: _fall(o, dt, 0.25)
		if o.t > 90.0: Game.gold += o.n; coins[i] = coins[-1]; coins.pop_back(); continue
		i += 1
	for k in mini(coins.size(), 220): mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, Fx.I.now * 4.0 + k), coins[k].p))
	mm.visible_instance_count = mini(coins.size(), 220)
	i = 0
	while i < items.size():
		var o: Dictionary = items[i]
		o.t += dt; _fall(o, dt, 0.05)
		var gap: float = o.p.distance_to(pl.global_position)
		if o.id < 0 and o.t > 0.9 and gap < 7.0 and not pl.down: o.p = o.p.lerp(pl.global_position + Vector3.UP * 0.3, 1.0 - exp(-dt * (9.0 - gap))); o.v = Vector3.ZERO
		o.node.position = o.p + Vector3.UP * (sin(Fx.I.now * 2.5 + i) * 0.1)
		if o.t > (0.7 if o.id < 0 else 1.6) and o.p.distance_to(pl.global_position) < 2.3 and not pl.down:
			if o.id >= 0:
				if o.t > o.get("ask", 0.0): o["ask"] = o.t + 1.5; Net.to_host("take", [o.id])      # ask again if the answer got lost with a host
			else:
				Fx.shell(o.p + Vector3.UP * 0.7, 1.3, rarity(o.it), 0.25); Game.give(o.it); o.node.queue_free(); items.remove_at(i); continue
		if o.t > 240.0: o.node.queue_free(); shared.erase(o.id); items.remove_at(i); continue
		i += 1

func taken(id: int, by: int) -> void:
	gone[id] = by
	if not shared.has(id): return
	var o: Dictionary = shared[id]; shared.erase(id); items.erase(o)
	Fx.shell(o.p + Vector3.UP * 0.7, 1.3, rarity(o.it), 0.25); o.node.queue_free()
	if by == Net.my_id: Game.give(o.it)

func _fall(o: Dictionary, dt: float, h: float) -> void:
	if o.v == Vector3.ZERO: return
	o.v.y -= 24.0 * dt
	var np: Vector3 = o.p + o.v * dt
	var hit := Combat.I._ray(o.p + Vector3.UP * 0.1, np, 1)
	if hit:
		o.p = hit.position + hit.normal * h
		o.v = o.v.bounce(hit.normal) * 0.38 if o.v.length() > 3.0 else Vector3.ZERO
		if hit.normal.y < 0.5 and o.v == Vector3.ZERO: o.v = hit.normal * 2.0
	else: o.p = np
	var g := World.I.height(o.p.x, o.p.z)
	if o.p.y < maxf(g, -0.4) - 0.05: o.p.y = maxf(g, -0.4) + h; o.v = Vector3.ZERO
