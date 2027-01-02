class_name Drops
extends Node3D
## Coins and items on the ground. Coins are your own: they are yours the moment they drop, and what flies to you is only for show.
## Only those you lose when you go down have to be fetched. Private drops never enter the shared index,
## the host's pickup arbitration or a world snapshot sent to a peer. Thrown gifts are always shared.

var coins: Array = []          # {p, v, n, t}, n: what it still has to pay, 0 for those that are paid already
var items: Array = []          # {p, v, it, node, t, id, wait, ask}, and left: you dropped it and have not stepped away yet. late: seconds until it jumps out of what it was in. held: the Unboxing moves it. hit: when it landed
var boxed := false             # what is added now waits in a box until the Unboxing lets it out. If that never happens it comes out by itself
var quiet := false             # what is put back from a save or a list makes no noise
var shared := {}               # id -> item dict
var gone := {}                 # shared item id -> who got it. Everybody remembers, so any of us can take over as judge
var mm: MultiMesh
const BOXED := 12.0
const SHOW := 150.0            # paid coins do not follow you farther than this

func _ready() -> void:
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var m := Mk.new(); m.at(Vector3.ZERO, Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.22, 0.22, 0.07, Color(1, 1, 1, 0), 10)
	mm.mesh = m.mesh(); mm.instance_count = 220; mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/actor.gdshader"); mt.set_shader_parameter("glow_col", Color("ffc93d")); n.material_override = mt
	n.custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func clear() -> void:
	for o in items: o.node.queue_free()
	items.clear(); shared.clear(); coins.clear(); gone.clear(); mm.visible_instance_count = 0

func add(pos: Vector3, gold: int, its: Array, base := -1, thrown := false, mine := false) -> void:
	if gold > 0: Game.gold += gold; _toss(pos, gold, true); Game.changed.emit()
	for i in its.size():
		var id := base + i; if shared.has(id) or gone.has(id): continue
		var turn := 0; for k in its.size(): if rank(its[k]) < rank(its[i]) or k < i and rank(its[k]) == rank(its[i]): turn += 1      # one after the other, the best one last
		var a := fmod(float(hash(id) % 6283) / 1000.0 + i * TAU / its.size(), TAU)      # from the id, so it lands in the same place for everyone
		var it = its[i]
		var d := {"p": pos, "v": Vector3(cos(a) * 3.6, 8.5, sin(a) * 3.6), "it": it, "t": 0.0, "id": id, "wait": 1.6 if thrown else LINGER[rank(it)] - 0.2, "ask": 0.0, "node": _visual(it), "thrown": thrown, "late": BOXED if boxed else (0.0 if quiet else turn * 0.13)}
		items.append(d); d.node.visible = false; d.node.position = pos; if d.late <= 0.0: _jump(d)
		if mine: d.mine = true
		else: shared[id] = d

func spill(pos: Vector3, gold: int) -> void: _toss(pos, gold, false)      # you went down: these are not yours again before you fetch them, or before their time is up

func _toss(pos: Vector3, gold: int, paid: bool) -> void:
	var n := clampi(int(sqrt(gold) * 1.3), 0, 16) if gold > 0 else 0
	for i in n:
		var worth := 0 if paid else gold / n + (1 if i < gold % n else 0)
		if coins.size() > 210: Game.gold += worth; continue
		coins.append({"p": pos, "v": Vector3(randf_range(-5, 5), randf_range(5, 10), randf_range(-5, 5)), "n": worth, "t": 0.0, "late": BOXED if boxed else 0.0})

func loose() -> int:
	var n := 0
	for o in coins: n += o.n
	return n

func bank() -> void: Game.gold += loose(); coins.clear()      # coins never get lost: far away ones, or those left when you quit, are paid out

func gather(at: Vector3) -> void:
	## The next wave is somewhere else, and what nobody has picked up yet comes along. The number of an item says where it lies, so it is the same for all.
	for o in items:
		for k in ["late", "held"]: o.erase(k)
		o.node.visible = true; var a := float(hash(o.id) % 6283) / 1000.0; o.p = at + Vector3(cos(a), 0.0, sin(a)) * (2.6 + float(hash(o.id) % 97) / 60.0); o.p.y = World.I.height(o.p.x, o.p.z, at.y) + 0.6; o.v = Vector3(0, -1, 0); o.t = minf(o.t, 60.0); o.node.position = o.p

func shared_list() -> Array: return shared.values().filter(func(o): return not o.has("own")).map(func(o): return [o.p, o.it, o.id])

func keep() -> void: for o in shared.values(): o["own"] = true      # we were cut off: what fell since then is unknown to the host, so nobody else can want it

func agree(loot: Array, taken_by: Dictionary) -> void:
	## The host's list of what lies around. What fell while we were cut off stays ours alone.
	gone = taken_by; var ids := {}
	for l in loot: ids[l[2]] = true
	for o in shared.values():
		if ids.has(o.id): o.erase("own")
		elif gone.has(o.id) or not o.has("own"): _lose(o)
	quiet = true
	for l in loot: if not shared.has(l[2]): add(l[0], 0, [l[1]], l[2])
	quiet = false

func _lose(o: Dictionary) -> void: o.node.queue_free(); shared.erase(o.id); items.erase(o)

## Drinks count as common.
static func rank(it) -> int:
	if it is Dictionary: return int(it.pot.rar)
	if it.begins_with("m:"): return int(Mods.get_mod(it.substr(2)).rar)
	return int(it.right(1)) if Game.HEARTS.has(it) else 0

static func rarity(it) -> Color: return Mods.RARITY_COLOR[rank(it)]

const LINGER := [0.9, 0.9, 1.1, 1.5, 2.0, 2.0]      # seconds before it comes to you by itself, by rarity: what is rare wants to be looked at
const ICON := [0.95, 1.05, 1.18, 1.35, 1.6, 1.6]
const BEAM := [[2.4, 0.12, 0.8, 0.8, 0.0], [5.0, 0.17, 0.95, 1.05, 0.0], [8.5, 0.22, 1.0, 1.35, 0.0], [13.0, 0.28, 1.0, 1.7, 2.1], [22.0, 0.36, 1.0, 2.1, 3.0], [22.0, 0.36, 1.0, 2.1, 3.0]]      # height, width, strength, how wide the ring on the ground is and the rays behind the icon, by rarity
static var beams: Array = []
static func beam(r: int) -> ArrayMesh:
	## The pillar, the ring on the ground and the rays, in one mesh. How tall its node is scaled says how far all of it has grown.
	if beams.is_empty():
		for i in BEAM.size():
			var v := PackedVector3Array(); var ix := PackedInt32Array()
			for k in (3 if BEAM[i][4] > 0.0 else 2): ix.append_array([k * 4, k * 4 + 1, k * 4 + 2, k * 4, k * 4 + 2, k * 4 + 3]); v.append_array([Vector3(-1, 0, k), Vector3(1, 0, k), Vector3(1, 1, k), Vector3(-1, 1, k)])
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = AABB(Vector3(-3, -2.5, -3), Vector3(6, BEAM[i][0] + 3.0, 6))
			var t := ShaderMaterial.new(); t.shader = load("res://shaders/beam.gdshader"); t.render_priority = 1
			t.set_shader_parameter("col", Mods.RARITY_COLOR[i]); t.set_shader_parameter("rank", float(i)); for k in 5: t.set_shader_parameter(["high", "wide", "power", "ring", "rays"][k], BEAM[i][k])
			m.surface_set_material(0, t); beams.append(m)
	return beams[r]

const LOW := 0.95              # how high above the ground the icon floats
func _visual(it) -> Node3D:
	## Its children in this order: the icon, the light, and what it is called, which shows when you come near.
	var n := Node3D.new(); var r := rank(it)
	var s := Sprite3D.new(); s.texture = Icons.tex(Icons.pot(it.pot) + ":world" if it is Dictionary else (it.substr(2) if it.begins_with("m:") else it))
	s.pixel_size = 0.0085; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.position.y = LOW; s.render_priority = 2
	n.add_child(s)
	var b := MeshInstance3D.new(); b.mesh = beam(r); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	var l := Label3D.new(); l.text = says(it); l.font = Kit.font("bold"); l.font_size = 40 + 5 * r; l.outline_size = 12; l.pixel_size = 0.0045; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = rarity(it).lightened(0.25); l.position.y = LOW + 0.55 + 0.11 * r; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; l.render_priority = 3; l.outline_render_priority = 2; l.visibility_range_end = 15.0; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(l)
	add_child(n)
	return n

static func says(it) -> String:
	## Its name, above it how rare it is when that is worth a word, and whether you have never had one.
	var r := rank(it); var mod: bool = it is String and it.begins_with("m:"); var top := PackedStringArray()
	if r >= 2: top.append(Loc.t(Mods.RARITY_NAME[r]))
	if mod and not Game.seen_mods.has(Mods.base(it.substr(2))): top.append(Loc.t("New"))
	return (" · ".join(top) + "\n" if not top.is_empty() else "") + (Loc.pot(it.pot.name) if it is Dictionary else Loc.t(Mods.get_mod(it.substr(2)).name if mod else Pois.info(it)[0]))

# ------------------------------------------------------------------ how it falls
func find(id: int) -> Dictionary:
	for o in items: if o.id == id: return o
	return {}

func let_go(o: Dictionary, at: Vector3, v: Vector3) -> void: o.p = at; o.v = v; o.t = 0.0; o.erase("held"); _jump(o)

func spring(at: Vector3) -> void:      # and the coins that were in there
	for o in coins: if o.late > 0.0 and o.p.distance_to(at) < 3.0: o.late = 0.0

func _jump(o: Dictionary) -> void:
	o.erase("late"); o.node.visible = true; o.node.position = o.p; if quiet: o.hit = 9.0; return
	var r := rank(o.it); var c := rarity(o.it); Fx.sparks(o.p, c, 5 + 6 * r, 6.0 + 2.0 * r, 0.5, 0.11 + 0.015 * r, Vector3.UP); Sfx.at("loot", o.p, -5.0 + r, 1.0 + 0.1 * r)
	if r >= 2: Fx.shell(o.p, 1.2 + 0.5 * r, c, 0.35); Fx.light(o.p, c, 1.5 + r, 7.0 + 3.0 * r, 0.4)

func _land(o: Dictionary) -> void:
	## It hits the ground, and the rarer it is the more people turn round.
	o.hit = 0.0; var r := rank(o.it); var c := rarity(o.it); var at: Vector3 = o.p + Vector3.UP * 0.12
	Fx.shell(at, 1.0 + 0.8 * r, c, 0.4 + 0.07 * r, true); Fx.sparks(at, c, 4 + 7 * r, 4.0 + 2.5 * r, 0.45 + 0.08 * r, 0.12 + 0.015 * r, Vector3.UP * 1.3)
	if r < 2: Sfx.at("capsule", at, -12.0 + 4.0 * r, 0.9); return
	Sfx.at(["loot_rare", "loot_epic", "loot_gold", "loot_gold"][r - 2], at, 3.0 if r > 3 else 1.0); Fx.light(at + Vector3.UP, c, 2.0 + r, 6.0 + 4.0 * r, 0.3 + 0.15 * r)
	if r < 3: return
	Fx.shell(at, 3.0 + 2.5 * (r - 2), c, 0.9, true); Fx.beam(at + Vector3.UP * 45.0, at, c, 0.5 * (r - 2), 0.35 + 0.1 * r); Fx.I.add_shake((0.14 if r == 3 else 0.32) * clampf(1.3 - at.distance_to(World.I.cam_pos) / 40.0, 0.0, 1.0))
	if r > 3: Fx.sparks(at, Color.WHITE, 26, 17.0, 0.9, 0.16, Vector3.UP * 2.0); Fx.beam(at + Vector3.UP * 45.0, at, Color.WHITE, 0.3, 0.3)

func _shine(o: Dictionary, dt: float, i: int) -> void:
	## The icon bobs, the light grows out of the ground once it has landed, and sparks rise from it.
	var n: Node3D = o.node; var d: float = n.position.distance_squared_to(World.I.cam_pos); var r := rank(o.it); if o.has("hit"): o.hit += dt
	if d > 8100.0 and o.get("hit", 0.0) > 1.0: return      # it stands there. Nobody sees more from over there
	var hit: float = o.get("hit", 0.0); var s: Node3D = n.get_child(0); var pop := 1.0 + 0.45 * exp(-o.t * 5.0) * sin(o.t * 18.0) + (0.3 * exp(-hit * 6.0) if o.has("hit") else 0.0); s.scale = Vector3.ONE * ICON[r] * pop; s.position.y = LOW + sin(Fx.I.now * 2.5 + i) * 0.1
	var g := 0.02 if not o.has("hit") else 1.0 - exp(-hit * 7.0) * cos(hit * 9.0); n.get_child(1).scale = Vector3(1.0, maxf(g, 0.02), 1.0); n.get_child(2).visible = o.has("hit")
	if d > 2500.0 or r == 0: return
	var c := rarity(o.it)
	if not o.has("hit"): Fx.p(o.p + Vector3(0, LOW, 0) + Fx.rv() * 0.12, Fx.rv() * 0.5, c, 0.3 + 0.05 * r, 0.16 + 0.04 * r, 0.02)
	elif randf() < dt * (1.5 + 3.0 * r): var a := randf() * TAU; Fx.p(o.p + Vector3(cos(a), 0.1, sin(a)) * randf_range(0.3, 1.0) * BEAM[r][3], Vector3(0, randf_range(0.7, 1.5 + 0.4 * r), 0), c, randf_range(0.8, 1.4), 0.07 + 0.012 * r, 0.02)

func _physics_process(dt: float) -> void:
	var pl := Game.player
	if pl == null: return
	var c := pl.center()
	var i := 0
	while i < coins.size():
		var o: Dictionary = coins[i]
		if o.late > 0.0: o.late -= dt; i += 1; continue
		o.t += dt
		var to: Vector3 = c - o.p; var d := to.length()
		if o.n == 0 and d > SHOW: coins[i] = coins[-1]; coins.pop_back(); continue      # you went somewhere else
		if o.t > 0.55 and (o.n == 0 or d < 16.0) and not pl.down:
			o.v = o.v.lerp(to / maxf(d, 0.01) * (16.0 + o.t * 14.0), 1.0 - exp(-dt * 9.0)); o.p += o.v * dt
			if d < 1.1:
				Game.gold += o.n; Game.picked_up(); Sfx.play("coin", -14.0, randf_range(0.95, 1.2)); coins[i] = coins[-1]; coins.pop_back(); Game.changed.emit(); continue
		else: _fall(o, dt, 0.25)
		if o.t > 90.0: Game.gold += o.n; coins[i] = coins[-1]; coins.pop_back(); continue
		i += 1
	for k in mini(coins.size(), 220): mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, Fx.I.now * 4.0 + k), coins[k].p))
	mm.visible_instance_count = mini(coins.size(), 220)
	i = 0; var alone: bool = Net.peers.is_empty()
	while i < items.size():
		var o: Dictionary = items[i]
		if o.has("held"): o.t += dt; _shine(o, dt, i); i += 1; continue
		if o.has("late"):
			o.late -= dt; i += 1; if o.late <= 0.0: _jump(o)
			continue
		var down: float = o.v.y; o.t += dt; _fall(o, dt, 0.05)
		if not o.has("hit") and down <= 0.0 and (o.v.y > 0.0 or o.v == Vector3.ZERO): _land(o)
		var gap: float = o.p.distance_to(pl.global_position); var room := Game.can_hold(o.it)
		if (alone or o.has("mine")) and room and not o.thrown and o.t > LINGER[rank(o.it)] and gap < 7.0 and not pl.down: o.p = o.p.lerp(pl.global_position + Vector3.UP * 0.3, 1.0 - exp(-dt * (9.0 - gap))); o.v = Vector3.ZERO
		if o.v == Vector3.ZERO and not o.has("hit"): _land(o)
		o.node.position = o.p; _shine(o, dt, i)
		o.ask -= dt; if o.t > o.wait and gap > 2.3: o.erase("left")
		if not room:      # it says so once each time you walk up to it
			if gap > 5.0: o.erase("told")
			elif o.t > o.wait and gap < 2.3 and not pl.down and not o.has("told"): o["told"] = true; Game.bag_full()
		elif o.t > o.wait and o.ask <= 0.0 and o.p.distance_to(pl.global_position) < 2.3 and not pl.down and not o.has("left"):
			o.ask = 1.5
			if o.has("mine"): _collect(o, Net.my_id)
			elif o.has("own"): taken(o.id, Net.my_id)
			else: Net.to_host("take", [o.id])
			if not shared.has(o.id): continue      # ours already; ask again later if the host went quiet
		o.node.visible = o.t < 210.0 or rank(o.it) >= 5 or fmod(o.t, 0.8 if o.t < 230.0 else 0.3) < (0.6 if o.t < 230.0 else 0.2)      # about to go
		if o.t > 240.0 and rank(o.it) < 5: o.node.queue_free(); shared.erase(o.id); items.remove_at(i); continue
		i += 1

func taken(id: int, by: int) -> void:
	gone[id] = by
	if shared.has(id): _collect(shared[id], by)

func _collect(o: Dictionary, by: int) -> void:
	_lose(o); var r := rank(o.it); var at: Vector3 = o.p + Vector3.UP * LOW; Fx.shell(at, 1.3 + 0.3 * r, rarity(o.it), 0.25); Fx.sparks(at, rarity(o.it), 4 + 5 * r, 5.0 + 1.5 * r, 0.4, 0.11)
	if by != Net.my_id:
		if o.has("gift"): Awards.note("give")
		return
	if Net.lab.active: Net.lab.pickup(o.it,o.id)
	Game.give(o.it)

func _fall(o: Dictionary, dt: float, h: float) -> void:
	if o.v == Vector3.ZERO: return
	o.v.y -= 24.0 * dt
	var np: Vector3 = o.p + o.v * dt; var R := World.I.realms; var was: Vector3 = o.p
	var isle: bool = o.p.y > Geo.SKY_Y and R.open(1, o.p.x, o.p.z) > 0 and o.p.y > R.lid(1, o.p.x, o.p.z) - 1.0      # at the rim top and underside meet, and a landing may be a little below both
	var hit := Combat.I._ray(o.p + Vector3.UP * 0.1, np, 1)
	if hit:
		o.p = hit.position + hit.normal * h
		o.v = o.v.bounce(hit.normal) * 0.38 if o.v.length() > 3.0 else Vector3.ZERO
		if hit.normal.y < 0.5 and o.v == Vector3.ZERO: o.v = hit.normal * 2.0
	else: o.p = np
	if isle and R.open(1, o.p.x, o.p.z) == 0: o.p.x = was.x; o.p.z = was.z; o.v.x = 0.0; o.v.z = 0.0      # it stops at the edge of an island
	var g := R.height(1, o.p.x, o.p.z) if isle else World.I.height(o.p.x, o.p.z, o.p.y)
	if World.I.swims(o.p.x, o.p.z, o.p.y, 0.4): g = -0.4      # it floats
	if o.p.y < g - 0.05: o.p.y = g + h; o.v = Vector3.ZERO
