class_name Realms
extends Node3D
## The three hidden places: their ground, the ways in and out, and what is different while you are there.
## They are part of the one world, see Geo.REALMS: nobody is ever moved, you fly up, fall in or dive down.

static var I: Realms
const N := Geo.RN
const C := 32                  # baked squares per chunk
const SIDE := (N - 1) * 2 + 1
const STEP := 2.0 * Geo.RHALF / (SIDE - 1)
const WIDTH := C * 2 + 1       # runtime vertices per chunk edge
const ISLES := [[0, 196, 28, 44], [0, -66, 73, 52], [-60, 142, 20, 52], [58, 140, 23, 41], [-122, 88, 32, 47], [118, 90, 30, 57], [-168, 6, 27, 60], [164, 6, 32, 45], [-150, -88, 25, 50], [152, -96, 27, 62], [-112, -172, 30, 45], [104, -180, 26, 53], [0, -196, 32, 66], [-26, 74, 17, 58], [40, 44, 15, 47]]      # x, z, radius, height
const WHIRL := 30.0            # how far the whirlpool reaches
const SPOUT := 330.0           # and how high the water it throws into the sky, to be seen from everywhere

var data: RealmData
var floors: Array[PackedFloat32Array] = []
var lids: Array[PackedFloat32Array] = []
var lit: Array = []            # bytes of the light maps
var tex: Array = [null]        # for the map page
var ground: Array = []         # one material per realm
var jobs: Array = []           # chunks still to be built, [realm, x, z]
var here := 0                  # where the camera is
var last := 0                  # where the player was a moment ago
var amb := Color.BLACK
var lamps: Array = []          # one for every player, then a few that ride on shots
var flares: Array = []         # [light, seconds left]
var whirl: MeshInstance3D; var top: MeshInstance3D; var puffs: MultiMeshInstance3D; var puff_mat := StandardMaterial3D.new(); var draft: MeshInstance3D; var spout: MeshInstance3D
var land: Array = [null]       # everything that belongs to one of them, so it can be left out of the picture

func _init() -> void:
	I = self
	for r in 3: var n := Node3D.new(); add_child(n); land.append(n)

func setup(world: WorldData) -> void:
	## Adds what stands here to the world's own lists, before anything is built from them.
	data = _turned(load("res://data/realms.res"))
	for r in range(1, 4):
		_refine(r)
		var o := _origin(r); _move(data.props[r - 1], world.props, r, o, 6, [0, 1, 2]); _move(data.kit[r - 1], world.kit, r, o, 20, [3, 7, 11])
		var b: PackedFloat32Array = data.boxes[r - 1].duplicate(); for i in range(0, b.size(), 7): var u := _turn(r, b[i], b[i + 2]); b[i] = o.x + u.x; b[i + 1] += o.y; b[i + 2] = o.z + u.y; if r == 3: b[i + 6] += Geo.turns * PI * 0.5
		world.boxes.append_array(b)
	_clear(world)
	for p in data.poi:
		var d: Dictionary = p.duplicate()
		var r := int(d.b) - Geo.MAIN + 1
		var u := _turn(r, d.p.x, d.p.z)
		d.save_p = _origin(r) + Vector3(u.x, d.p.y, u.y)
		d.p = _origin(r) + Vector3(u.x, d.p.y + _shift(r, u.x, u.y), u.y)
		d.id = world.poi.size()
		world.poi.append(d)
	world.poi.append({"t": "hatch", "p": Geo.REALMS[2].gate, "b": Geo.B.LAVA, "id": world.poi.size()})
	for r in 3:
		lit.append((data.lit[r] as Image).get_data()); tex.append(ImageTexture.create_from_image(data.map[r]))
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/realm.gdshader")
		m.set_shader_parameter("water", 1.0 if r == 2 else 0.0)
		m.set_shader_parameter("base", Geo.REALMS[r + 1].y)
		m.set_shader_parameter("islands", r == 0)
		m.set_shader_parameter("ground_detail", preload("res://data/ground_detail.png"))
		if r == 1: m.set_shader_parameter("lava_line", Geo.LAVA_Y)
		ground.append(m)
		for j in 4: for i in 4: jobs.append([r + 1, i, j])

func _refine(r: int) -> void:
	# Interpolate signed thickness so the two surfaces still meet exactly
	# at every island rim and tunnel wall, even between baked vertices.
	var src: PackedFloat32Array = data.floors[r - 1]
	var floor_grid := GroundGrid.double_grid(src, N)
	floors.append(floor_grid)
	if r == 3:
		lids.append(floor_grid) # no ceiling under water
		return
	var gap: PackedFloat32Array = data.tops[r - 1].duplicate()
	for k in gap.size(): gap[k] -= src[k]
	var top_grid := GroundGrid.double_grid(gap, N)
	for k in top_grid.size(): top_grid[k] += floor_grid[k]
	lids.append(top_grid)

func _shift(r: int, x: float, z: float) -> float:
	# bake_realms.gd seats props and points of interest by bilinear height.
	# Keep their original offsets when moving them onto the finer triangles.
	var fx := (x + Geo.RHALF) / (2.0 * STEP)
	var fz := (z + Geo.RHALF) / (2.0 * STEP)
	var i := clampi(int(fx), 0, N - 2)
	var j := clampi(int(fz), 0, N - 2)
	var k := j * N + i
	var src: PackedFloat32Array = data.floors[r - 1]
	var a := lerpf(src[k], src[k + 1], fx - i)
	var b := lerpf(src[k + N], src[k + N + 1], fx - i)
	return _sample(floors[r - 1], x, z) - lerpf(a, b, fz - j)

static func _turn(r: int, x: float, z: float) -> Vector2: return Geo.turn(Vector2(x, z)) if r == 3 else Vector2(x, z)
static func _turned(from: RealmData) -> RealmData:
	## The Deep End is baked with the coast on its +z side. Here its ground turns by Geo.turns quarters, and what stands on it in setup() and _move().
	var q := Geo.turns & 3; if q == 0: return from
	var d := RealmData.new(); for k in ["floors", "tops", "open", "col", "lit", "map"]: d.set(k, from.get(k).duplicate())
	d.kit = from.kit; d.props = from.props; d.boxes = from.boxes; d.poi = from.poi
	for k in ["floors", "tops", "open"]:
		var a = from.get(k)[2]; var b = a.duplicate(); var n := N if k != "open" else N - 1; var l := n - 1
		for j in n: for i in n:
			match q:
				1: b[(l - i) * n + j] = a[j * n + i]
				2: b[(l - j) * n + l - i] = a[j * n + i]
				3: b[i * n + l - j] = a[j * n + i]
		d.get(k)[2] = b
	for k in ["col", "lit", "map"]:
		var m: Image = from.get(k)[2].duplicate(); d.get(k)[2] = m
		if q == 2: m.rotate_180()
		else: m.rotate_90(COUNTERCLOCKWISE if q == 1 else CLOCKWISE)
	return d

static func _origin(r: int) -> Vector3: return Vector3(Geo.REALMS[r].c.x, Geo.REALMS[r].y, Geo.REALMS[r].c.y)
const LAYER := 1000            # cells of the hidden places are told apart from the ones above or below them by this much
static func cell(r: int, x: float, z: float) -> Vector2i: return Vector2i(floori(x / Geo.CELL) + r * LAYER, floori(z / Geo.CELL))
static func layer(k: Vector2i) -> int: return (k.x + LAYER / 2) / LAYER
static func corner(k: Vector2i) -> Vector2: return Vector2(k.x - layer(k) * LAYER, k.y) * Geo.CELL

func _move(from: Dictionary, to: Dictionary, r: int, o: Vector3, w: int, at: Array) -> void:
	## From places counted from the middle of a realm to places in the world.
	for c in from:
		for t in from[c]:
			var bf: PackedFloat32Array = from[c][t]; var by := {}
			for i in range(0, bf.size(), w):
				var q := bf.slice(i, i + w)
				if r == 3:
					if w == 6: var u := Geo.turn(Vector2(q[0], q[2])); q[0] = u.x; q[2] = u.y; q[3] += Geo.turns * PI * 0.5
					else: for k in 4: var u := Geo.turn(Vector2(q[k], q[8 + k])); q[k] = u.x; q[8 + k] = u.y
				if w == 6: q[1] += _shift(r, q[0], q[2])
				for k in 3: q[at[k]] += o[k]
				var h := cell(r, q[at[0]], q[at[2]]); if not by.has(h): by[h] = PackedFloat32Array()
				by[h].append_array(q)
			for h in by:
				if not to.has(h): to[h] = {}
				if to[h].has(t): to[h][t].append_array(by[h])
				else: to[h][t] = by[h]

func _clear(world: WorldData) -> void:
	## Nothing grows where the ground is gone.
	var g: Vector3 = Geo.REALMS[2].gate
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := cell(0, g.x, g.z) + Vector2i(i, j); if not world.props.has(c): continue
			var P: Dictionary = world.props[c].duplicate(); world.props[c] = P
			for t in P.keys():
				var bf: PackedFloat32Array = P[t]; var left := PackedFloat32Array()
				for k in range(0, bf.size(), 6): if Geo.pit(bf[k], bf[k + 2]) > Geo.PIT + 9.0: left.append_array(bf.slice(k, k + 6))
				if left.is_empty(): P.erase(t)
				else: P[t] = left

func carve(H: PackedFloat32Array) -> PackedFloat32Array:
	## The sea bed makes room for the bowl. Where the coast reaches in, the coast wins.
	var c: Vector2 = Geo.REALMS[3].c; var i0 := maxi(int((c.x - Geo.DEEP_R + Geo.HALF) * 0.25), 0); var j0 := maxi(int((c.y - Geo.DEEP_R + Geo.HALF) * 0.25), 0)
	for j in range(j0, mini(j0 + 124, Geo.N)):
		for i in range(i0, mini(i0 + 124, Geo.N)):
			var p := Vector2(i * 4.0 - Geo.HALF, j * 4.0 - Geo.HALF); var d := p.distance_to(c); if d > Geo.DEEP_R + 6.0: continue
			var k := j * Geo.N + i; if d < 200.0 or H[k] < -14.0: H[k] = minf(H[k], height(3, p.x, p.y) - 1.5)
	return H

func _ready() -> void:
	top = _sheet(1, Vector3(Geo.REALMS[3].c.x, 0, Geo.REALMS[3].c.y), 900.0, 1, Color("3f9fc4"), Color("d8fbff")); whirl = _sheet(2, Geo.REALMS[3].gate + Vector3(0, 0.28, 0), WHIRL * 2.0, 1, Color("1f7fb0"), Color("e8fbff"))
	var m := Mk.new(); var r := RandomNumberGenerator.new(); r.seed = 4      # clouds that hang on to the islands. You fall right through them
	m.ball(Vector3.ZERO, Vector3(1.0, 0.5, 1.0), Color("fbfcff"), 9, 6, 0.05); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var at := []
	for q in ISLES: for k in 9: var a := k * TAU / 9 + r.randf(); var d: float = q[2] * r.randf_range(0.7, 1.25); at.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(7, 15)), Vector3(q[0] + cos(a) * d, q[3] - r.randf_range(9, 20), q[1] + sin(a) * d)))
	for k in m.c.size(): m.c[k] = m.c[k] * (0.86 + 0.14 * m.n[k].y); m.c[k].a = 1.0
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; puff_mat.vertex_color_use_as_albedo = true; puff_mat.vertex_color_is_srgb = true
	mm.mesh = m.mesh(); mm.instance_count = at.size(); for k in at.size(): mm.set_instance_transform(k, at[k])
	puffs = MultiMeshInstance3D.new(); puffs.multimesh = mm; puffs.material_override = puff_mat; puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; puffs.position = _origin(1); land[1].add_child(puffs)
	_shaft(); _twister()
	for k in 9: var l := OmniLight3D.new(); l.visible = false; l.light_specular = 0.0; l.omni_attenuation = 1.1; add_child(l); lamps.append(l)

func _twister() -> void:
	## Stands on the whirlpool. The shader gives it its shape, so that it can sway.
	var cy := CylinderMesh.new(); cy.top_radius = 1.0; cy.bottom_radius = 1.0; cy.height = SPOUT; cy.radial_segments = 28; cy.rings = 36; cy.cap_top = false; cy.cap_bottom = false
	spout = MeshInstance3D.new(); spout.mesh = cy; spout.position = Geo.REALMS[3].gate + Vector3(0, SPOUT * 0.5, 0); spout.custom_aabb = AABB(Vector3(-120, -SPOUT * 0.5, -120), Vector3(240, SPOUT, 240)); spout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/draft.gdshader"); m.set_shader_parameter("mode", 1); m.set_shader_parameter("tall", SPOUT); spout.material_override = m; add_child(spout)

func _sheet(mode: int, p: Vector3, size: float, sub: int, a: Color, b: Color) -> MeshInstance3D:
	var q := PlaneMesh.new(); q.size = Vector2(size, size); q.subdivide_width = sub; q.subdivide_depth = sub; var n := MeshInstance3D.new(); n.mesh = q; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/sheet.gdshader"); m.set_shader_parameter("mode", mode); m.set_shader_parameter("a", a); m.set_shader_parameter("b", b); n.material_override = m; add_child(n); return n

# ------------------------------------------------------------------ asking about the ground of one of them. World says which one it is
func height(r: int, x: float, z: float) -> float:
	var c: Vector2 = Geo.REALMS[r].c
	return _sample(floors[r - 1], x - c.x, z - c.y) + Geo.REALMS[r].y

func _sample(h: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + Geo.RHALF) / STEP, 0.0, SIDE - 1)
	var fz := clampf((z + Geo.RHALF) / STEP, 0.0, SIDE - 1)
	var i := mini(int(fx), SIDE - 2)
	var j := mini(int(fz), SIDE - 2)
	fx -= i
	fz -= j
	var k := j * SIDE + i
	var a := h[k]; var b := h[k + 1]; var c := h[k + SIDE]; var d := h[k + SIDE + 1]
	return a + (b - a) * fx + (c - a) * fz if fx + fz <= 1.0 else d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)

func open(r: int, x: float, z: float) -> int:
	## 0 there is no ground, 1 there is, 2 something solid stands on it.
	var c: Vector2 = Geo.REALMS[r].c; var i := floori((x - c.x + Geo.RHALF) * 0.25); var j := floori((z - c.y + Geo.RHALF) * 0.25)
	return 0 if i < 0 or j < 0 or i >= N - 1 or j >= N - 1 else data.open[r - 1][j * (N - 1) + i]
func lid(r: int, x: float, z: float) -> float:
	## The ceiling of the cave, or the underside of an island.
	var c: Vector2 = Geo.REALMS[r].c
	return _sample(lids[r - 1], x - c.x, z - c.y) + Geo.REALMS[r].y

static func walled(a: Vector3, b: Vector3) -> bool:
	## From within the pit there is rock on all sides, however free the hillside may be that lies above it.
	return Geo.pit(a.x, a.z) < Geo.PIT + 0.5 and a.y < Geo.REALMS[2].gate.y and a.y > Geo.CAVE_Y and Geo.pit(b.x, b.z) >= Geo.PIT - 0.6
func ashore(p: Vector3) -> Vector3:
	## Over a gap of The Cloud: a spot on the nearest island. Everybody works out the same one.
	if Geo.where(p) != 1 or open(1, p.x, p.z) > 0 and p.y > lid(1, p.x, p.z): return p
	var c: Vector2 = Geo.REALMS[1].c; var at := Vector2(p.x, p.z) - c; var isle: Array = ISLES[0]; var bd := 1e9
	for q in ISLES: var d: float = at.distance_to(Vector2(q[0], q[1])) - q[2]; if d < bd: bd = d; isle = q
	var m := Vector2(isle[0], isle[1]); var u := (at - m).normalized(); var r := minf(at.distance_to(m), isle[2] - 5.0)
	while r > 0.0 and open(1, c.x + m.x + u.x * r, c.y + m.y + u.y * r) != 1: r -= 2.0
	var to := c + m + u * maxf(r, 0.0); return Vector3(to.x, height(1, to.x, to.y) + 1.5, to.y)
static func inside(p: Vector3) -> bool:
	## Room for a whole body, and not in the rock around the caves.
	if Geo.pit(p.x, p.z) < Geo.PIT + 0.5 and p.y < Geo.REALMS[2].gate.y: return Geo.pit(p.x, p.z) < Geo.PIT - 0.6
	if Geo.where(p) != 2: return true
	return not World.I.blocked(p.x, p.z, p.y) and maxf(p.y, World.I.height(p.x, p.z, p.y)) + 1.85 < World.I.roof(p.x, p.z, p.y)
func light_at(p: Vector3) -> Color:
	var r := Geo.where(p); if r == 0: return Color.WHITE
	var c: Vector2 = Geo.REALMS[r].c; var k := (clampi(roundi((p.z - c.y + Geo.RHALF) * 0.25), 0, N - 1) * N + clampi(roundi((p.x - c.x + Geo.RHALF) * 0.25), 0, N - 1)) * 3; var b: PackedByteArray = lit[r - 1]
	return Color(b[k] / 127.5, b[k + 1] / 127.5, b[k + 2] / 127.5)
func dark(p: Vector3) -> bool: return Geo.where(p) > 1 and light_at(p).get_luminance() < 0.22 and Weather.I.at(p).get("lit", 0.0) == 0.0
static func spot(r: int, p: Vector3) -> Vector3:
	var u := _turn(r, p.x, p.z); var x: float = Geo.REALMS[r].c.x + u.x; var z: float = Geo.REALMS[r].c.y + u.y; return Vector3(x, World.I.height(x, z, [0.0, 1e4, Geo.CAVE_Y - 5.0, Geo.DIVE_Y - 1.0][r]) + p.y, z)
static func reach(from: Vector3, p: Vector3) -> Vector3:
	## Where a teleport from one place to another ends: through a ceiling it only goes as far as it can.
	var ok := func(q: Vector3) -> bool: return inside(q) and not (walled(from, q) and q.y < World.I.ground(q.x, q.z))      # out of the pit's mouth and over the hill is fine
	if not ok.call(p):
		var step := (from - p).limit_length(0.4); var n := mini(int(from.distance_to(p) / 0.4), 40)
		while n > 0 and not ok.call(p): p += step; n -= 1
		if not ok.call(p): p = from
	p.y = maxf(p.y, World.I.height(p.x, p.z, p.y) + 0.05); return p
static func entry(r: int) -> Vector3: return spot(r, Geo.REALMS[r].in)

# ------------------------------------------------------------------ building it, a chunk at a time while nobody is looking
func ensure(r: int) -> void:
	for i in range(jobs.size() - 1, -1, -1): if jobs[i][0] == r: _chunk(jobs[i]); jobs.remove_at(i)

func _chunk(q: Array) -> void:
	var r: int = q[0]
	var x0: int = q[1] * C
	var z0: int = q[2] * C
	var o := _origin(r) + Vector3(x0 * 2 * STEP - Geo.RHALF, 0, z0 * 2 * STEP - Geo.RHALF)
	var cells: PackedByteArray = data.open[r - 1]
	var paint: Image = data.col[r - 1]
	var light: Image = data.lit[r - 1]
	var layers := 1 if r == 3 else 2
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
	var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array()
	var ids := PackedInt32Array()
	ids.resize(WIDTH * WIDTH)
	for l in layers:
		# Preserve the baked opening and shaft footprint. Split only the solid
		# squares, with the same diagonal on both sides of each shell.
		var first := ix.size()
		for j in C:
			for i in C:
				if cells[(z0 + j) * (N - 1) + x0 + i] == 0: continue
				if l == 1 and r == 2 and _over(x0 + i, z0 + j): continue
				for dz in 2:
					for dx in 2:
						var a := (2 * j + dz) * WIDTH + 2 * i + dx
						var b := a + WIDTH
						if l == 0: ix.append_array([a, a + 1, b, a + 1, b + 1, b])
						else: ix.append_array([a, b, a + 1, a + 1, b, b + 1])
		# Do not allocate vertices or sample paint for empty sky or solid rock.
		var surface := floors[r - 1] if l == 0 else lids[r - 1]
		ids.fill(-1)
		for index in range(first, ix.size()):
			var id := ix[index]
			if ids[id] >= 0:
				ix[index] = ids[id]
				continue
			ids[id] = v.size()
			ix[index] = ids[id]
			var i := id % WIDTH
			var j := id / WIDTH
			var x := 2 * x0 + i
			var z := 2 * z0 + j
			var k := z * SIDE + x
			v.append(Vector3(i * STEP, surface[k], j * STEP))
			# All three realms have a margin of empty cells at the map edge.
			var normal := Vector3(surface[k - 1] - surface[k + 1], 2.0 * STEP,
					surface[k - SIDE] - surface[k + SIDE]).normalized()
			n.append(normal if l == 0 else -normal)
			# The new midpoints lie on an original edge or on the diagonal.
			# Interpolate the baked paint and lamp values on that same line.
			var left := x / 2
			var row := z / 2
			var right := left + x % 2
			var tint := paint.get_pixel(right, row)
			var lamp := light.get_pixel(right, row)
			if (x | z) & 1:
				var down := row + z % 2
				tint = tint.lerp(paint.get_pixel(left, down), 0.5)
				lamp = lamp.lerp(light.get_pixel(left, down), 0.5)
			if l == 1:
				if r == 1: tint = Color(0.50, 0.46, 0.62)
				elif tint.r > 240.0 / 255.0: tint = Color(0.27, 0.21, 0.21)
				else: tint *= 0.72
				tint.a = 0.0
			c.append(tint)
			u.append(Vector2(lamp.r, lamp.g))
			w.append(Vector2(lamp.b, 0.0))
	if ix.is_empty(): return
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = w; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var g := MeshInstance3D.new(); g.mesh = m; g.material_override = ground[r - 1]; g.position = o; land[r].add_child(g)
	if r == 2: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; body.set_meta("ground", true); body.position = o; var cs := CollisionShape3D.new(); var sh := m.create_trimesh_shape(); sh.backface_collision = true; cs.shape = sh; body.add_child(cs); add_child(body)

func _over(i: int, j: int) -> bool:
	## Is this square of the ceiling where the pit comes down?
	var x := i * 4.0 - Geo.RHALF; var z := j * 4.0 - Geo.RHALF - 200.0
	return [Vector2(x, z), Vector2(x + 4, z), Vector2(x, z + 4), Vector2(x + 4, z + 4)].any(func(v): return v.length() < Geo.PIT)

func _shaft() -> void:
	## From a low wall around the edge down to the ceiling of the first hall.
	var g: Vector3 = Geo.REALMS[2].gate; var W := World.I; var v := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var A := 48; var rings := 0
	var tall: float = g.y - (Geo.REALMS[2].y + 46.0); var steps := int(tall / 7.0)
	for k in steps + 8:
		var low := k - 5; rings += 1
		for a in A + 1:
			var d := Vector3(cos(a * TAU / A), 0, sin(a * TAU / A)); var gy := W.ground(g.x + d.x * (Geo.PIT + 1.0), g.z + d.z * (Geo.PIT + 1.0)); var r := Geo.PIT; var y := 0.0
			if low < 0: r = Geo.PIT + [9.0, 5.0, 2.2, 0.9, 0.0][k]; y = maxf(W.ground(g.x + d.x * r, g.z + d.z * r), gy - 3.0) + [-1.2, 0.5, 1.3, 1.9, 1.7][k]
			elif low < steps: y = lerpf(gy, Geo.REALMS[2].y + 46.0, (low + 1.0) / steps); r += (sin(a * 5.0 * TAU / A + low * 2.1) * 0.5 + 0.5) * 0.7 * float(low < steps - 1)
			else: var o := low - steps; r = Geo.PIT + [0.0, 3.0, 8.5][o]; y = lid(2, g.x + d.x * r, g.z + d.z * r) + [-0.6, -0.4, 0.6][o]
			v.append(g * Vector3(1, 0, 1) + d * r + Vector3.UP * y); var t := Color("6a4a3e") if low < 0 else (Color("5a4038") if low % 2 else Color("463540")); c.append(Color(t.r, t.g, t.b, 1.0 if low < 0 else 0.35))
			var w := 0.0 if low < 0 else (0.45 if low % 4 == 1 else 0.12); u.append(Vector2(w, w * 0.62))
	for k in rings - 1: for a in A: var i := k * (A + 1) + a; ix.append_array([i, i + 1, i + A + 1, i + 1, i + A + 2, i + A + 1])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in v.size(): st.set_color(c[k]); st.set_uv(u[k]); st.set_uv2(Vector2(u[k].x * 0.3, 0)); st.add_vertex(v[k])
	for k in ix: st.add_index(k)
	st.generate_normals(); var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = ground[1]; add_child(n); shaft = n
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; body.set_meta("ground", true); var cs := CollisionShape3D.new(); var sh := n.mesh.create_trimesh_shape(); sh.backface_collision = true; cs.shape = sh; body.add_child(cs); add_child(body)
	var cy := CylinderMesh.new(); cy.top_radius = LIFT_R; cy.bottom_radius = LIFT_R; cy.height = lift_top() - lift_foot(); cy.radial_segments = 20; cy.rings = 1; cy.cap_top = false; cy.cap_bottom = false
	draft = MeshInstance3D.new(); draft.mesh = cy; draft.position = Vector3(lift().x, (lift_top() + lift_foot()) * 0.5, lift().y); draft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://shaders/draft.gdshader"); m.set_shader_parameter("tall", cy.height); draft.material_override = m; add_child(draft)
var shaft: MeshInstance3D
var vents: Array = []          # where bubbles rise from the bottom of the sea

# ------------------------------------------------------------------ in and out
const LIFT_R := 2.8            # hot air rises along one side of the pit and takes you with it
static func lift() -> Vector2: var g: Vector3 = Geo.REALMS[2].gate; return Vector2(g.x, g.z + 8.0)
static func lift_top() -> float: return Geo.REALMS[2].gate.y + 9.0
static func lift_foot() -> float: var q := lift(); return World.I.height(q.x, q.y, Geo.CAVE_Y - 5.0)
const HINT := ["", "Nothing holds you up between the islands. Step off the edge and you are home again.", "Most of it is dark. Fire, light and anything that glows will show you the way.", "You swim where you look, and you can stay down for as long as you like."]

func _physics_process(dt: float) -> void:
	if not Game.playing or Game.player == null: return
	if not jobs.is_empty(): for q in Game.crew(): _hurry(q.global_position)      # the host fights for everybody
	var P := Game.player; var p := P.global_position; var r := Geo.where(p)
	if r != last:
		last = r; var n: int = Geo.REALMS[r].b if r > 0 else 0
		if r > 0 and not Game.practice and not Game.tut.has("realm%d" % r): Game.did("realm%d" % r); Game.save(); Game.toast(Loc.t("You found a place that is on no map"), Geo.BIOME_COLOR[n], "map", Loc.t(HINT[r]))
	_whirl(dt, P); _lift(dt, P)
	for m in Mates.here: _whirl(dt, m); _lift(dt, m)

func _hurry(p: Vector3) -> void:
	## Whoever is on the way there must find ground to stand on.
	if p.y > 170.0 and Geo._in(1, p.x, p.z): ensure(1)
	if Geo.pit(p.x, p.z) < 60.0 or Geo.where(p) == 2: ensure(2)
	if Geo.deep(p.x, p.z): ensure(3)

func _whirl(dt: float, P: Node3D) -> void:
	var g: Vector3 = Geo.REALMS[3].gate - P.global_position; var y := -g.y; g.y = 0.0; var d := g.length(); if not P.swim or d > WHIRL or y < -16.0 or P.down: return
	var i := g.normalized(); var k := 1.0 - d / WHIRL; var v: float = P.velocity.y
	if y > -2.5:
		P.velocity += (i * 1.5 + i.cross(Vector3.UP) * 0.8) * (k + 0.35) * 16.0 * dt                      # at the edge you can still swim away
		if d < 18.0: P.velocity = P.velocity.lerp(i * 9.0 + i.cross(Vector3.UP) * d * 0.9, 1.0 - exp(-dt * 7.0 * k)); P.velocity.y = v      # further in it has you, and the circles get smaller
	if d < 7.0:
		if y > -1.5 and P is Player: Sfx.play("splash", -6.0, 0.7)
		P.under = 0.6; P.velocity.y = lerpf(v, -15.0, 1.0 - exp(-dt * 6.0))

func _lift(dt: float, P: Node3D) -> void:
	var p := P.global_position; var o := Vector2(p.x, p.z) - lift(); if o.length() > LIFT_R + 0.3 or P.down: return
	var rim: float = Geo.REALMS[2].gate.y + 4.0; if p.y > rim + 6.0 or P.velocity.y < -24.0 and p.y > lift_foot() + 14.0: return      # whoever jumps in at the top falls past
	if p.y < rim: P.velocity.y = lerpf(P.velocity.y, 36.0, 1.0 - exp(-dt * 4.0)); var hold := 1.0 - exp(-dt * 7.0); P.velocity.x = lerpf(P.velocity.x, -o.x * 4.0, hold); P.velocity.z = lerpf(P.velocity.z, -o.y * 4.0, hold); P.launched = true; P.jumps = 1 + int(Combat.stat_of(P, "jumps"))
	elif P.velocity.y > 0.0: P.velocity = Vector3(P.velocity.x, 11.0, 11.0)      # over the edge
	if P is Player and fmod(Fx.I.now, 0.5) < dt: Sfx.play("pad", -16.0, 0.6)

# ------------------------------------------------------------------ light
func shade(W: World, dt: float, top_c: Color, hor_c: Color) -> void:
	## Called by World after it has painted the sky, with the camera in a hidden place or on the way there. k: how far in.
	var L := Weather.I.look; var E := W.env; amb = amb.lerp(light_at(W.cam_pos), 1.0 - exp(-dt * 2.5)); var f := Weather.I.flash; var cy := W.cam_pos.y; var far := E.fog_depth_end; var was := E.fog_light_color
	match here:
		1:
			var k := smoothstep(Geo.SKY_Y - 80.0, Geo.SKY_Y + 30.0, cy); var h := hor_c.lerp(Color.WHITE * (1.0 - W.night * 0.75), 0.35 * k); E.fog_light_color = h; E.fog_depth_end = lerpf(far, minf(700.0, L.far), k); W.sky_mat.set_shader_parameter("hor_col", h)
		2:
			var g: float = Geo.REALMS[2].gate.y; var k := smoothstep(g + 2.0, g - 75.0, cy) if cy > Geo.CAVE_Y else 1.0; var on: float = L.lit * k      # the sun goes black but stays: without one everything has other shaders, and a browser stood still for five seconds to compile them
			W.sun.light_energy *= 1.0 - k; E.ambient_light_color = E.ambient_light_color.lerp(Color(0.075, 0.065, 0.10) + amb * 0.62 + Color(0.62, 0.60, 0.52) * on + Color(1, 1, 1) * f, k); E.ambient_light_energy = lerpf(E.ambient_light_energy, 1.0, k)
			var h := (Color(0.020, 0.014, 0.028) + amb * 0.10).lerp(Color(0.34, 0.31, 0.27), on * 0.8).lerp(Weather.I.hor, L.t * 0.18 * k); E.fog_light_color = was.lerp(h, k); E.fog_depth_begin = lerpf(E.fog_depth_begin, 12.0, k); E.fog_depth_end = lerpf(far, lerpf(190.0, 330.0, on), k); ground[1].set_shader_parameter("glow", 1.0 + on)
			if cy < Geo.CAVE_Y:      # no daylight through the cracks
				var dark := smoothstep(30.0, 45.0, Geo.pit(W.cam_pos.x, W.cam_pos.z)); for q in ["top_col", "hor_col", "sun_col"]: var was_q: Color = W.sky_mat.get_shader_parameter(q); W.sky_mat.set_shader_parameter(q, was_q.lerp(h, dark))
			RenderingServer.global_shader_parameter_set("night", lerpf(W.night, 1.0, k)); RenderingServer.global_shader_parameter_set("wet", W.wetness * (1.0 - k))
		3:
			var k := smoothstep(-84.0, -4.0, cy) * (1.0 - W.night * 0.55); W.sun.light_energy *= 0.55 * k; W.sun.light_color = Color("8fdcff"); E.ambient_light_color = Color(0.10, 0.20, 0.32).lerp(Color(0.36, 0.62, 0.78), k) + amb * 0.42 + Color(0.25, 0.5, 0.45) * L.lit; E.ambient_light_energy = 1.0
			var h := Color("04182c").lerp(Color("2b86ac"), k).lerp(Weather.I.hor, L.t * 0.45); E.fog_light_color = h; E.fog_depth_begin = 3.0; E.fog_depth_end = minf(lerpf(70.0, 150.0, k) * (1.0 + 0.6 * L.lit), L.far); ground[2].set_shader_parameter("water", 0.4 + k)
			for q in ["top_col", "hor_col", "sun_col"]: W.sky_mat.set_shader_parameter(q, h)
			RenderingServer.global_shader_parameter_set("night", 1.0); RenderingServer.global_shader_parameter_set("wet", 0.0)
	if here == 3 and ink > 0.0: var i := clampf(ink, 0.0, 1.0); E.fog_depth_end = lerpf(E.fog_depth_end, 24.0, i); E.fog_light_color = E.fog_light_color.lerp(Color("0a0416"), i * 0.9); E.fog_depth_begin = lerpf(E.fog_depth_begin, 1.0, i)

static func view(c: Vector3) -> int:
	## Like Geo.realm_at, for the picture: it starts to change on the way there, and under water as soon as the camera is.
	if c.y > Geo.SKY_Y - 80.0: return 1 if Geo._in(1, c.x, c.z) else 0
	if Geo.pit(c.x, c.z) < Geo.PIT + 0.5 and c.y < Geo.REALMS[2].gate.y + 2.0 or c.y < Geo.CAVE_Y and Geo._in(2, c.x, c.z) and not Geo.deep(c.x, c.z): return 2
	var diver := Game.player != null and Game.player.dive      # at the rim the camera is outside while you are not
	return 3 if c.y < -0.15 and (Geo.deep(c.x, c.z) or diver and Geo.REALMS[3].c.distance_to(Vector2(c.x, c.z)) < Geo.DEEP_R + 10.0) else 0

func _process(dt: float) -> void:
	if not jobs.is_empty() and Engine.get_process_frames() % 3 == 0 and World.I.env: _chunk(jobs.pop_front())
	var c := World.I.cam_pos; here = view(c); var buried := here == 2 and c.y < Geo.CAVE_Y; var near := Geo.pit(c.x, c.z); var sky := not buried or near < 45.0      # from the middle of the first hall you can see the sky
	whirl.visible = here != 3 and c.distance_to(whirl.position) < 700.0; top.visible = here == 3; land[1].visible = sky and here != 3; land[2].visible = here == 2 or near < 150.0; land[3].visible = here == 3
	spout.visible = here != 3 and not buried
	if spout.visible: spout.material_override.set_shader_parameter("hor", World.I.env.fog_light_color); spout.material_override.set_shader_parameter("far", Weather.I.look.far)
	World.I.surface.visible = sky; World.I.water.visible = not buried and here != 3; if World.I.grass: World.I.grass.visible = sky and here != 3 and c.y < 200.0
	shaft.visible = here != 3 and (sky or near < 150.0); draft.visible = near < 320.0 and shaft.visible
	puff_mat.albedo_color = Color(1.35, 1.38, 1.45).lerp(Color(0.30, 0.34, 0.55), World.I.night)
	Fx.gain = 2.2 if buried or here == 3 else 1.0; ink = maxf(ink - dt, 0.0); _glow(dt)
	if not Game.playing: return
	_smoke(c)
	if here == 0 and whirl.visible and randf() < 0.5: var a := randf() * TAU; var d := randf_range(6, 26); var o := Vector3(cos(a), 0, sin(a)); Fx.p(whirl.position + o * d, o.cross(Vector3.UP) * -12.0 - o * 4.0, Color(0.9, 1, 1, 0.8), 0.7, 0.25, 0.1)
	if here == 0 and spout.visible and c.distance_to(whirl.position) < 260.0:      # spray around its foot
		var a := randf() * TAU; var o := Vector3(cos(a), 0, sin(a)); Fx.p(whirl.position + o * randf_range(4, 9), o.cross(Vector3.UP) * -16.0 + Vector3(0, randf_range(5, 13), 0), Color(0.92, 1, 1, 0.7), 1.1, 0.7, 2.2, 9.0, 0.5)
	if here == 3:
		if vents.is_empty(): vents = World.I.data.poi.filter(func(q): return q.t == "vent").map(func(q): return q.p)
		for v in vents:
			if Vector2(v.x - c.x, v.z - c.z).length() < 90.0 and randf() < 0.35: Fx.p(v + Vector3(randf_range(-2.5, 2.5), 0.5, randf_range(-2.5, 2.5)), Vector3(0, randf_range(7, 11), 0), Color(0.8, 0.97, 1.0, 0.75), 3.4, randf_range(0.12, 0.34), 0.3)
		if randf() < 0.5: Fx.p(c + Vector3(randf_range(-22, 22), randf_range(-10, 10), randf_range(-22, 22)), Vector3(0.2, 0.3, 0), Color(0.7, 0.9, 1.0, 0.35), 4.0, 0.05, 0.04)
	elif buried and randf() < 0.25: Fx.p(c + Vector3(randf_range(-18, 18), randf_range(-4, 7), randf_range(-18, 18)), Vector3(0, 0.25, 0), Color(1.0, 0.8, 0.55, 0.3), 4.0, 0.05, 0.03)

func _smoke(c: Vector3) -> void:
	## Dust and embers over the pit, to be seen from the next hill, and the hot air on its side.
	var g: Vector3 = Geo.REALMS[2].gate; var d := Geo.pit(c.x, c.z); if d > 420.0 or here == 3 or here == 2 and c.y < Geo.CAVE_Y and d > 45.0: return
	if randf() < 0.35 and c.y > g.y - 20.0: var a := randf() * TAU; var q := randf() * 9.0; Fx.p(g + Vector3(cos(a) * q, -2.0, sin(a) * q), Vector3(randf_range(-0.6, 0.6), randf_range(5, 9), randf_range(-0.6, 0.6)), Color(0.30, 0.22, 0.28, 0.55), 5.5, 1.8, 5.0, 0.0, 0.2)
	if randf() < 0.4: var a := randf() * TAU; Fx.p(Vector3(g.x + cos(a) * 8.0, clampf(c.y + randf_range(-20, 12), lift_foot(), g.y), g.z + sin(a) * 8.0), Vector3(0, randf_range(4, 9), 0), Color(1.0, 0.55, 0.2, 0.9), 3.0, 0.12, 0.03)
	if d < 80.0: var l := lift(); var a := randf() * TAU; Fx.p(Vector3(l.x + cos(a) * 2.2, clampf(c.y + randf_range(-18, 10), lift_foot(), lift_top()), l.y + sin(a) * 2.2), Vector3(0, 26, 0), Color(0.5, 1.0, 0.85, 0.7), 0.9, 0.1, 0.05)

func _glow(dt: float) -> void:
	## Everybody carries a little light in the dark places, and shots light up what they pass.
	for i in range(flares.size() - 1, -1, -1):
		var f: Array = flares[i]; f[1] -= dt; f[0].light_energy = 2.6 * clampf(f[1], 0.0, 1.0) * randf_range(0.88, 1.0); if f[1] <= 0.0: f[0].queue_free(); flares.remove_at(i)
	if here < 2 or here == 2 and World.I.cam_pos.y > Geo.CAVE_Y + 40.0 or not Game.playing or Game.player == null:
		for l in lamps: l.visible = false
		return
	var who := Game.players(); var i := 0
	for p in who:
		if i >= 6: break
		var g := glows(p); var l: OmniLight3D = lamps[i]; l.visible = true; l.position = p.global_position + Vector3(0, 2.3, 0); l.omni_range = 15.0 + 23.0 * g; l.light_energy = 0.8 + 1.9 * g; l.light_color = Color("ffe2b8"); i += 1
	while i < 6: lamps[i].visible = false; i += 1
	var pr := Combat.I.projs; var k := 0; var n := pr.size()
	for j in range(n - 1, maxi(n - 24, -1), -1):
		if k >= 3: break
		var q = pr[j]; if q.c.team != 0 or q.d.v == "none" or q.pos.distance_to(World.I.cam_pos) > 80.0: continue
		var l: OmniLight3D = lamps[6 + k]; l.visible = true; l.position = q.pos; l.light_color = q.col; l.omni_range = 9.0 + 3.0 * q.size; l.light_energy = 1.3; k += 1
	while k < 3: lamps[6 + k].visible = false; k += 1

static func glows(p: Node3D) -> float:
	if p == Game.player: return minf(Game.stat("glow"), 2.0) + (0.5 if Game.player.burn > 0.0 else 0.0)
	var n := 0.0; for w in Game.peer_powers.get(p.pid, []): n += w.slots.count("p_glow")
	return minf(n, 2.0)

var ink := 0.0                 # seconds of ink in the water
func flare(p: Vector3, col: Color, secs: float) -> void:
	if here < 2 and Geo.where(p) < 2: return
	if flares.size() > 5: flares[0][0].queue_free(); flares.pop_front()
	var l := OmniLight3D.new(); l.position = p; l.light_color = col; l.omni_range = 30.0; l.light_energy = 2.6; l.light_specular = 0.0; add_child(l); flares.append([l, secs])
