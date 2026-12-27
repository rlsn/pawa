class_name World
extends Node3D
## Runtime world: terrain, kitbash buildings, props, water, sky, day/night, weather.

static var I: World
const CH := 32                     # quads per terrain chunk
const BLK := (Geo.N - 1) * 2        # 2 m cells
const DAY_LEN := 720.0

var data: WorldData
var springs := Springs.new()
var realms: Realms
var surface := Node3D.new()         # what stands on the open world, to leave it out of the picture down in the caves
var H: PackedFloat32Array
var blk: PackedByteArray
var tod := 0.36                    # 0..1, 0.5 = noon
var night := 0.0
var rain := 0.0
var wetness := 0.0
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var dome: MeshInstance3D
var water: MeshInstance3D
var cam_pos := Vector3.ZERO
var gt := 0.0
var prop_mat: ShaderMaterial
var grove_mat: ShaderMaterial
var kit_mat: ShaderMaterial
var prop_mm := {}                  # cell -> {type: MultiMesh}
var prop_nodes: Array = []
var prop_body := {}                # cell -> {body, list:[[type, i]]}
var prop_shapes := {}
var dead_props := {}               # "cx,cz,type,i" -> true
var prop_hp := {}
var spinners: Array = []
var meadow := 0.0
var fog_tint := Color("bcd7ee")
var grass: MultiMeshInstance3D
var close_grass: MultiMeshInstance3D
var short_grass: MultiMeshInstance3D
var height_err := 0.0

var walls: StaticBody3D; var wall_shapes := {}

func _init() -> void: I = self
func _exit_tree() -> void:
	## Shapes made straight on the physics server are ours to free, once nothing uses them.
	if walls: walls.free(); walls = null
	for k in prop_body: if is_instance_valid(prop_body[k].body): prop_body[k].body.free()
	prop_body.clear()
	for r in wall_shapes.values() + prop_shapes.values(): PhysicsServer3D.free_rid(r)
	wall_shapes.clear(); prop_shapes.clear()

var picture: Texture2D              # the map as the map page and the radar show it

func setup(progress := Callable(), made: WorldData = null) -> void:
	## The classic world is a file. For any other, the result of WorldGen comes in.
	data = made if made else ResourceLoader.load("res://data/world.res", "", ResourceLoader.CACHE_MODE_IGNORE)      # not from the cache: the hidden places write into it
	realms = Realms.new(); realms.setup(data); H = realms.carve(data.heights); add_child(surface)
	blk = data.block
	if not made: data.poi.append_array(Extras.list(ground))
	if progress.is_valid(): await progress.call(0.08, "Unrolling the terrain")
	springs.build(self)
	_textures(); _draw_picture(not made)
	_terrain()
	if progress.is_valid(): await progress.call(0.12, "Pouring concrete")
	_kit()
	_colliders()
	if progress.is_valid(): await progress.call(0.18, "Planting 8,000 trees")
	_props(); springs.decorate()
	if progress.is_valid(): await progress.call(0.22, "Hanging the sun")
	_atmosphere(); add_child(realms); add_child(Terrace.new())
	_landmarks()

# ------------------------------------------------------------------ queries
func height(x: float, z: float, y := 0.0) -> float:
	## The ground at this spot, for somebody at height y: there may be an island above and a cave below. In the pit it is the floor of the cave.
	if y > Geo.SKY_Y: return realms.height(1, x, z) if realms.open(1, x, z) > 0 and y > realms.lid(1, x, z) else ground(x, z)
	if Geo.deep(x, z): var h := realms.height(3, x, z); return h if maxf(absf(x), absf(z)) >= Geo.HALF - Geo.STEP else maxf(ground(x, z), h)      # half of it lies past the edge of the map, where ground() knows nothing
	return realms.height(2, x, z) if Geo.pit(x, z) < Geo.PIT + 0.5 or y < Geo.CAVE_Y and Geo._in(2, x, z) else ground(x, z)

func float_y(x: float, z: float, y := 0.0) -> float:
	## The ground or the water on it, whichever is higher.
	var h := height(x, z, y); return h if y < Geo.DIVE_Y and Geo.realm_at(x, z, y) > 0 or Geo.pit(x, z) < Geo.PIT + 0.5 else maxf(h, 0.0)
func stand(a: Dictionary) -> Vector3: return Vector3(a.p.x, height(a.p.x, a.p.y, a.get("y", 0.0)), a.p.y)      # the middle of an arena
func sea(x: float, z: float, y := 0.0, d := 0.6) -> bool:
	## Open water, at least d deep, or no ground at all.
	return Geo.realm_at(x, z, y) == 0 and height(x, z, y) < -d

func swims(x: float, z: float, y: float, d: float) -> bool: return sea(x, z, y, d) and Geo.pit(x, z) > Geo.PIT + 0.5      # that you could swim in

func ground(x: float, z: float) -> float:
	var fx := (x + Geo.HALF) * 0.25
	var fz := (z + Geo.HALF) * 0.25
	if fx < 0.0 or fz < 0.0 or fx >= Geo.N - 1.0 or fz >= Geo.N - 1.0: return -26.0
	var i := int(fx); var j := int(fz)
	fx -= i; fz -= j
	var k := j * Geo.N + i
	var a := H[k]; var b := H[k + 1]; var c := H[k + Geo.N]; var d := H[k + Geo.N + 1]
	# same diagonal as the render mesh and the physics height field
	if fx + fz <= 1.0: return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)

func biome(x: float, z: float, y := 0.0) -> int:
	var r := Geo.realm_at(x, z, y); if r > 0: return Geo.REALMS[r].b
	if Vector2(x, z).distance_to(Geo.CITY) < Geo.CITY_R + 14: return Geo.B.CITY
	return data.biome[clampi(roundi((z + Geo.HALF) * 0.25), 0, Geo.N - 1) * Geo.N + clampi(roundi((x + Geo.HALF) * 0.25), 0, Geo.N - 1)]

func lava(x: float, z: float, y := 0.0) -> bool: var b := biome(x, z, y); return ground(x, z) < Geo.LAVA_Y if b == Geo.B.LAVA else b == Geo.B.CAVE and height(x, z, y) - Geo.REALMS[2].y < Geo.LAVA_Y      # on the rim of the pit, what counts is the hill and not the cave far below
func roof(x: float, z: float, y := 0.0) -> float:      # nothing flies higher than this
	var r := Geo.realm_at(x, z, y); return 1e9 if r < 2 or r == 2 and Geo.pit(x, z) < Geo.PIT else realms.lid(2, x, z) if r == 2 else Geo.DIVE_Y + 0.5

func blocked(x: float, z: float, y := 0.0) -> bool:
	var r := Geo.realm_at(x, z, y); if r > 0: return realms.open(r, x, z) != 1
	var i := int((x + Geo.HALF) * 0.5); var j := int((z + Geo.HALF) * 0.5)
	if i < 0 or j < 0 or i >= BLK or j >= BLK: return true
	return blk[j * BLK + i] != 0

func on_road(x: float, z: float) -> bool:
	var i := int((x + Geo.HALF) * 0.5); var j := int((z + Geo.HALF) * 0.5)
	return i >= 0 and j >= 0 and i < BLK and j < BLK and data.map.get_pixel(i, j).a < 0.25      # alpha is the distance to a road over 24 m

func ground_ray(p: Vector3, up := 2.0, down := 60.0) -> float:
	## Highest walkable surface under p (roofs included).
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * down, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else height(p.x, p.z, p.y)

# ------------------------------------------------------------------ building
func _textures() -> void:
	var img := Image.create_from_data(Geo.N, Geo.N, false, Image.FORMAT_RF, H.to_byte_array())
	high = ImageTexture.create_from_image(img); paint = ImageTexture.create_from_image(data.map)
	RenderingServer.global_shader_parameter_set("height_tex", high)
	RenderingServer.global_shader_parameter_set("map_tex", paint)

static func pit_at() -> Vector3: var g: Vector3 = Geo.REALMS[2].gate; return Vector3(g.x, g.z, Geo.PIT + 1.0)
var high: ImageTexture; var paint: ImageTexture
func _draw_picture(classic: bool) -> void:
	## The graphics card is far quicker at this, and nothing in the game depends on what it says.
	var v := SubViewport.new(); v.size = Vector2i(BLK, BLK); v.render_target_update_mode = SubViewport.UPDATE_ONCE; v.disable_3d = true; add_child(v)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/mapview.gdshader"); m.set_shader_parameter("ground", paint); m.set_shader_parameter("high", high); m.set_shader_parameter("walls", ImageTexture.create_from_image(Image.create_from_data(BLK, BLK, false, Image.FORMAT_L8, blk)))
	m.set_shader_parameter("springs", springs.texture)
	m.set_shader_parameter("classic", classic)
	if classic: m.set_shader_parameter("baked", load("res://data/map_ui.webp"))
	var r := ColorRect.new(); r.size = Vector2(BLK, BLK); r.material = m; v.add_child(r); picture = v.get_texture()

func _terrain() -> void:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	for j in CH + 1:
		for i in CH + 1:
			v.append(Vector3(i * 4.0, 0, j * 4.0)); nn.append(Vector3.UP)
	for j in CH:
		for i in CH:
			var a := j * (CH + 1) + i
			ix.append_array([a, a + 1, a + CH + 1, a + 1, a + CH + 2, a + CH + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader"); mat.set_shader_parameter("springs", springs.texture); mat.set_shader_parameter("pit", pit_at())
	for cz in (Geo.N - 1) / CH:
		for cx in (Geo.N - 1) / CH:
			var lo := 999.0; var hi := -999.0
			for j in range(0, CH + 1, 2):
				for i in range(0, CH + 1, 2):
					var h := H[(cz * CH + j) * Geo.N + cx * CH + i]
					lo = minf(lo, h); hi = maxf(hi, h)
			if hi < -20.0: continue
			var m := MeshInstance3D.new()
			m.mesh = mesh; m.material_override = mat
			m.position = Vector3(cx * 128.0 - Geo.HALF, 0, cz * 128.0 - Geo.HALF)
			m.custom_aabb = AABB(Vector3(0, lo - 6, 0), Vector3(128, hi - lo + 12, 128))
			surface.add_child(m)
	var hs := HeightMapShape3D.new()
	hs.map_width = Geo.N; hs.map_depth = Geo.N
	var q := PackedFloat32Array(); q.resize(H.size())
	for i in H.size(): q[i] = H[i] * 0.25
	var g: Vector3 = Geo.REALMS[2].gate; var gi := roundi((g.x + Geo.HALF) * 0.25); var gj := roundi((g.z + Geo.HALF) * 0.25)      # a hole where the pit is. The wall around it covers the ragged edge
	for j in range(gj - 5, gj + 6): for i in range(gi - 5, gi + 6): if Geo.pit(i * 4.0 - Geo.HALF, j * 4.0 - Geo.HALF) < Geo.PIT + 0.6: q[j * Geo.N + i] = NAN
	hs.map_data = q
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
	var cs := CollisionShape3D.new(); cs.shape = hs; cs.scale = Vector3.ONE * 4.0
	body.add_child(cs); body.set_meta("ground", true)
	add_child(body)

func _unit(shape: String) -> Mesh:
	var m := Mk.new(); var w := Color.WHITE
	match shape:
		"cyl": m.cyl(Vector3.ZERO, 0.5, 0.5, 1.0, w, 14)
		"cone": m.cyl(Vector3.ZERO, 0.5, 0.0, 1.0, w, 9)
		"sphere": m.ball(Vector3.ZERO, Vector3.ONE * 0.5, w, 10, 7, 0.03)
		"tower":
			for k in 6:
				var r := func(t: float) -> float: return 0.36 + 0.34 * pow(absf(t - 0.68), 1.6)
				m.cyl(Vector3(0, -0.5 + (k + 0.5) / 6.0, 0), r.call(k / 6.0), r.call((k + 1) / 6.0), 1.0 / 6.0, w, 18, false)
		"prism":
			var a := Vector3(-0.5, -0.5, -0.5); var b := Vector3(0.5, -0.5, -0.5); var c := Vector3(0, 0.5, -0.5); var z := Vector3(0, 0, 1)
			m.tri(a, b, c, w); m.tri(b + z, a + z, c + z, w)
			m.quad(b, b + z, c + z, c, w); m.quad(a + z, a, c, c + z, w); m.quad(a, a + z, b + z, b, w)
		_: m.box(Vector3.ZERO, Vector3.ONE, w)
	return m.mesh()

func _kit() -> void:
	kit_mat = ShaderMaterial.new(); kit_mat.shader = load("res://shaders/kit.gdshader")
	var meshes := {}
	for c in data.kit:
		for s in data.kit[c]:
			if not meshes.has(s): meshes[s] = _unit(s)
			var bf: PackedFloat32Array = data.kit[c][s]
			_mmi(meshes[s], kit_mat, bf, true, 0.0, c)

func _mmi(mesh: Mesh, mat: Material, bf: PackedFloat32Array, custom: bool, far: float, cell: Vector2i) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true; mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = bf.size() / (20 if custom else 16)
	mm.buffer = bf
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm; n.material_override = mat
	if far > 0.0: n.visibility_range_end = far
	var r := Realms.layer(cell); (realms.land[r] if r > 0 else surface).add_child(n)
	return n

func _colliders() -> void:
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
	add_child(body)
	walls = body
	var b := data.boxes
	for i in b.size() / 7:
		var o := i * 7; var half := Vector3(b[o + 3], b[o + 4], b[o + 5]) * 0.5
		if not wall_shapes.has(half): wall_shapes[half] = PhysicsServer3D.box_shape_create(); PhysicsServer3D.shape_set_data(wall_shapes[half], half)
		var rid: RID = wall_shapes[half]
		PhysicsServer3D.body_add_shape(body.get_rid(), rid, Transform3D(Basis(Vector3.UP, b[o + 6]), Vector3(b[o], b[o + 1], b[o + 2])))

const CAR_TINT := [Color("e84a4a"), Color("4a7de8"), Color("f2f2f2"), Color("ffc93d"), Color("3fb58a"), Color("8a6ae0"), Color("4a4f5e"), Color("ff8a3d")]
func _props() -> void:
	grove_mat = ShaderMaterial.new(); grove_mat.shader = load("res://shaders/grove.gdshader")
	prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader")
	var meshes := {}
	for c in data.props:
		prop_mm[c] = {}
		for t in data.props[c]:
			var src: PackedFloat32Array = data.props[c][t]
			var local: bool = Realms.layer(c) == 0 and (t in Springs.TYPES or t == "tent")
			if local:
				for o in range(0,src.size(),6):
					if biome(src[o],src[o+2]) != Geo.B.PLAINS: local = false; break
			var key: String = "springs_" + t if local else t
			if not meshes.has(key): meshes[key] = SpringArt.mesh(t) if local else PropLib.build(t)
			var n := src.size() / 6
			var bf := PackedFloat32Array(); bf.resize(n * 16)
			for i in n:
				var o := i * 6; var w := i * 16
				var s := src[o + 4]; var cy := cos(src[o + 3]) * s; var sy := sin(src[o + 3]) * s
				bf[w] = cy; bf[w + 2] = sy; bf[w + 3] = src[o]
				bf[w + 5] = s; bf[w + 7] = src[o + 1]
				bf[w + 8] = -sy; bf[w + 10] = cy; bf[w + 11] = src[o + 2]
				var k := 0.91 + src[o+5]*0.13 if local else 0.85 + src[o + 5] * 0.3
				var col := Color(k, k, k * (0.94 + 0.12 * fmod(src[o + 5] * 7.0, 1.0)))
				if t == "car": col = CAR_TINT[int(src[o + 5] * 7.99)]
				bf[w + 12] = col.r; bf[w + 13] = col.g; bf[w + 14] = col.b; bf[w + 15] = 1.0
			var far: float = PropLib.INFO[t].far
			if local: far = minf(far, 275.0 if t in ["oak", "birch"] else 175.0)
			var node := _mmi(meshes[key], grove_mat if local and t != "tent" else prop_mat, bf, false, far, c)
			prop_nodes.append([node, far, PropLib.INFO[t].h > 1.4])
			prop_mm[c][t] = node.multimesh

func _atmosphere() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_bias = 0.1; sun.shadow_normal_bias = 3.0
	sun.directional_shadow_fade_start = 0.75
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.8
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 60.0; env.fog_depth_end = 780.0; env.fog_depth_curve = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.7; env.glow_bloom = 0.04; env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.render_priority = -100
	var sm := SphereMesh.new(); sm.radius = 900.0; sm.height = 1800.0; sm.radial_segments = 32; sm.rings = 16
	dome = MeshInstance3D.new(); dome.mesh = sm; dome.material_override = sky_mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800)
	add_child(dome)
	var pm := PlaneMesh.new(); pm.size = Vector2(3400, 3400); pm.subdivide_width = 60; pm.subdivide_depth = 60
	water = MeshInstance3D.new(); water.mesh = pm
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/water.gdshader"); wm.set_shader_parameter("springs", springs.texture); wm.set_shader_parameter("pit", pit_at())
	water.material_override = wm; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_make_grass(9000)

var tufts := -1
func _make_grass(count: int) -> void:
	if grass: grass.queue_free(); grass = null
	if count <= 0: return
	grass = _tuft_patch(count, false)
	add_child(grass)
	close_grass = _tuft_patch(count * 2 / 5, true)
	grass.add_child(close_grass)
	# A separate carpet of five inexpensive blades fills gaps close to the lens.
	# Parenting it to the near patch also gates it by biome and quality.
	var side := 64 if count >= 9000 else 48
	short_grass = _tuft_patch(side*side,true,true)
	close_grass.add_child(short_grass)

func _tuft_patch(count: int, close: bool, short_blades := false) -> MultiMeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 5 if short_blades else 7 if close else 3
	for k in blades:
		var a := k * (2.4 if close else 2.1); var d := Vector3(cos(a), 0, sin(a)); var o := d.rotated(Vector3.UP, 1.3) * 0.16
		if short_blades:
			var foot := o*(0.36+0.24*k) + Vector3.DOWN*0.045
			var apex := foot + o*(0.44+0.076*k) + Vector3.UP*(0.255+0.080*fmod(0.61*k,1.0))
			var width := d*(0.047-0.003*k)
			for q in [[foot-width,0.0],[foot+width,0.0],[apex,1.0]]:
				st.set_uv(Vector2(k*0.2,q[1])); st.set_normal(Vector3.UP); st.add_vertex(q[0])
			continue
		if close:
			var root := o * (0.3 + 0.25*k) + Vector3.DOWN * 0.07
			var tip := root + Vector3.UP*(0.45 + 0.21*fmod(0.618*k,1.0)) + o*(0.58+k*0.092)
			var mid := root.lerp(tip,0.55) - o*0.24 + d*(0.014*sin(k*3.7))
			var base := d*0.041; var edge := d*0.024
			for q in [[root-base,0.0],[root+base,0.0],[mid-edge,0.55],[mid-edge,0.55],[root+base,0.0],[mid+edge,0.55],[mid-edge,0.55],[mid+edge,0.55],[tip,1.0]]:
				st.set_uv(Vector2(k/7.0,q[1])); st.set_normal(Vector3.UP); st.add_vertex(q[0])
			continue
		for q in [[o - d * 0.08, 0.0], [o + d * 0.08, 0.0], [o * 1.9 + Vector3(0, 0.62 + 0.14 * k, 0), 1.0]]:
			st.set_uv(Vector2(0, q[1])); st.set_normal(Vector3.UP); st.add_vertex(q[0])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	st.index()
	mm.mesh = st.commit(); mm.instance_count = count
	var bf := PackedFloat32Array(); bf.resize(count * 16)
	var r := RandomNumberGenerator.new(); r.seed = 391 if short_blades else 85 if close else 5
	var grid := floori(sqrt(count))
	for i in count:
		var w := i * 16
		bf[w] = 1; bf[w + 5] = 1; bf[w + 10] = 1
		for k in 4: bf[w + 12 + k] = r.randf()
		# Jitter one root per cell, then scatter any remainder. No empty patches
		# from random clumping, and the roots still stay fixed as the camera moves.
		if close and i < grid*grid:
			bf[w+12] = (i%grid + bf[w+12])/grid
			bf[w+13] = (i/grid + bf[w+13])/grid
	mm.buffer = bf
	var patch := MultiMeshInstance3D.new(); patch.multimesh = mm
	var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/grass.gdshader"); gm.set_shader_parameter("springs", springs.texture); gm.set_shader_parameter("pit", pit_at())
	gm.set_shader_parameter("track_map",springs.track_map)
	if close:
		gm.set_shader_parameter("span",16.0 if short_blades else 26.0)
		gm.set_shader_parameter("understory",true)
		gm.set_shader_parameter("short_blades",short_blades)
	patch.material_override = gm; patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.custom_aabb = AABB(Vector3.ONE * -4000, Vector3.ONE * 8000)
	return patch

func _landmarks() -> void:
	for p in data.poi:
		match p.t:
			"turbine":
				var m := Mk.new()
				m.ball(Vector3.ZERO, Vector3(1.0, 1.0, 1.4), Color("e8edf5"), 7, 5)
				for k in 3:
					m.at(Vector3.ZERO, Vector3(0, 0, k * TAU / 3)); m.box(Vector3(0, 8, 0), Vector3(1.0, 15, 0.22), Color("ffffff"), 0.3)
				_spinner(m.mesh(), Transform3D(Basis(Vector3.UP, p.yaw), p.p + Vector3(0, 0, 1.6).rotated(Vector3.UP, p.yaw)), Vector3(0, 0, 1), 0.9)
			"ferris":
				var m := Mk.new()
				for k in 14:
					var a := k * TAU / 14; var a2 := (k + 1) * TAU / 14
					for s in [-1.4, 1.4]:
						m.at(Vector3((cos(a) + cos(a2)) * 7, (sin(a) + sin(a2)) * 7, s), Vector3(0, 0, (a + a2) * 0.5)); m.box(Vector3.ZERO, Vector3(0.35, 6.4, 0.35), Color("ffffff"))
						m.at(Vector3(cos(a) * 7, sin(a) * 7, s), Vector3(0, 0, a - PI * 0.5)); m.box(Vector3.ZERO, Vector3(0.16, 14, 0.16), Color("dfe5f0"))
					m.at(Vector3(cos(a) * 14, sin(a) * 14, 0)); m.box(Vector3.ZERO, Vector3(2.0, 2.0, 2.0), [Color("ff3d81"), Color("3df2ff"), Color("ffd23f"), Color("8dff4a")][k % 4], 0.8)
					m.ball(Vector3(0, 0, 1.6), Vector3.ONE * 0.4, Color(1, 0.9, 0.6, 0), 5, 3)
				_spinner(m.mesh(), Transform3D(Basis(), p.p), Vector3(0, 0, 1), 0.12)
			"lighthouse":
				var m := Mk.new()
				for s in [0.0, PI]:
					m.at(Vector3.ZERO, Vector3(0, s, 0)); m.cyl(Vector3.ZERO, 0.6, 0.6, 0.1, Color.WHITE)
				var beam := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 6.0; cm.bottom_radius = 0.6; cm.height = 90.0; cm.radial_segments = 12; cm.cap_top = false; cm.cap_bottom = false
				beam.mesh = cm
				var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.albedo_color = Color(1, 0.9, 0.6, 0.10); bm.cull_mode = BaseMaterial3D.CULL_DISABLED
				beam.material_override = bm; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				beam.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 45))
				var piv := Node3D.new(); piv.position = p.p; piv.add_child(beam); add_child(piv)
				spinners.append([piv, Vector3.UP, 0.5, piv.transform.basis])

func _spinner(mesh: Mesh, t: Transform3D, axis: Vector3, sp: float) -> void:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = prop_mat; m.transform = t
	add_child(m)
	spinners.append([m, axis, sp, t.basis])

# ------------------------------------------------------------------ props: streaming physics and destruction
func stream_props(p: Vector3) -> void:
	var c := Realms.cell(0, p.x, p.z); var near := [p.y > Geo.CAVE_Y, p.y > Geo.SKY_Y - 60.0, p.y < Geo.CAVE_Y + 60.0, p.y < 10.0]      # which of the places above and below each other are within reach
	var want := {}
	for r in 4:
		if not near[r]: continue
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := c + Vector2i(dx + r * Realms.LAYER, dz); var ctr := Realms.corner(k) + Vector2.ONE * Geo.CELL * 0.5
				if (Vector2(p.x, p.z) - ctr).abs().x < 124 and (Vector2(p.x, p.z) - ctr).abs().y < 124: want[k] = true
	for k in prop_body.keys():
		if not want.has(k) and (not near[Realms.layer(k)] or (k - Vector2i(Realms.layer(k) * Realms.LAYER, 0) - c).length_squared() > 2):
			prop_body[k].body.queue_free(); prop_body.erase(k)
	for k in want:
		if not prop_body.has(k) and data.props.has(k):
			_build_prop_body(k)
			return       # one cell per call keeps frames smooth

func _build_prop_body(k: Vector2i) -> void:
	var body := StaticBody3D.new(); body.collision_layer = 8; body.collision_mask = 0
	var list := []
	for t in data.props[k]:
		var inf: Dictionary = PropLib.INFO[t]
		if inf.r <= 0.0: continue
		var src: PackedFloat32Array = data.props[k][t]
		for i in src.size() / 6:
			var o := i * 6; var s := src[o + 4]
			var sk := "%s%.1f" % [t, s]
			if not prop_shapes.has(sk):
				var rid: RID
				if t == "car":
					rid = PhysicsServer3D.box_shape_create(); PhysicsServer3D.shape_set_data(rid, Vector3(0.95, 0.75, 2.15) * s)
				elif t == "rock":
					rid = PhysicsServer3D.sphere_shape_create(); PhysicsServer3D.shape_set_data(rid, 1.35 * s)
				else:
					rid = PhysicsServer3D.cylinder_shape_create(); PhysicsServer3D.shape_set_data(rid, {"radius": inf.r * s, "height": inf.h * s})
				prop_shapes[sk] = rid
			var y: float = 0.3 * s if t == "rock" else (0.75 * s if t == "car" else inf.h * s * 0.5)
			PhysicsServer3D.body_add_shape(body.get_rid(), prop_shapes[sk], Transform3D(Basis(Vector3.UP, src[o + 3]), Vector3(src[o], src[o + 1] + y, src[o + 2])), dead_props.has(_pk(k, t, i)))
			list.append([t, i])
	body.set_meta("props", k)
	add_child(body)
	prop_body[k] = {"body": body, "list": list, "mid": Realms.corner(k) + Vector2.ONE * 0.5 * Geo.CELL}

func _pk(k: Vector2i, t: String, i: int) -> String: return "%d,%d,%s,%d" % [k.x, k.y, t, i]

func bulky(body: Object, shape: int) -> bool:
	if not body.has_meta("props") or not prop_body.has(body.get_meta("props")): return false
	var l: Array = prop_body[body.get_meta("props")].list
	if shape >= l.size(): return false
	var inf: Dictionary = PropLib.INFO[l[shape][0]]
	return inf.r >= 0.55 and inf.h >= 1.4

func hit_prop(body: Object, shape: int, dmg: float) -> void:
	## Local player damaged a prop. Breaking it is announced to everyone.
	var k: Vector2i = body.get_meta("props")
	if not prop_body.has(k) or shape >= prop_body[k].list.size(): return
	var e: Array = prop_body[k].list[shape]
	_dent(k, e[0], e[1], dmg)

func _dent(k: Vector2i, t: String, i: int, dmg: float) -> void:
	var key := _pk(k, t, i)
	if dead_props.has(key): return
	var hp: float = prop_hp.get(key, PropLib.INFO[t].hp) - dmg
	prop_hp[key] = hp
	if hp <= 0.0: Net.cast_all("prop", [k.x, k.y, t, i, Net.my_id])

func blast_props(p: Vector3, r: float, dmg: float) -> void:
	for k in prop_body:
		var o: Vector2 = prop_body[k].mid; if absf(o.x - p.x) > 66 + r or absf(o.y - p.z) > 66 + r: continue
		for t in data.props[k]:
			if PropLib.INFO[t].hp == 0: continue
			var src: PackedFloat32Array = data.props[k][t]
			for i in range(0, src.size(), 6):
				var dx := src[i] - p.x; var dz := src[i + 2] - p.z
				if dx * dx + dz * dz < r * r and absf(src[i + 1] - p.y) < r + 4.0: _dent(k, t, i / 6, dmg)

func break_prop(cx: int, cz: int, t: String, i: int, by: int) -> void:
	var k := Vector2i(cx, cz)
	var key := _pk(k, t, i)
	if dead_props.has(key) or not data.props.has(k): return
	dead_props[key] = true; if by == Net.my_id: Awards.note("prop")
	var src: PackedFloat32Array = data.props[k][t]
	var o := i * 6
	var pos := Vector3(src[o], src[o + 1], src[o + 2])
	prop_mm[k][t].set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), pos))
	if prop_body.has(k):
		var l: Array = prop_body[k].list
		for s in l.size():
			if l[s][0] == t and l[s][1] == i: PhysicsServer3D.body_set_shape_disabled(prop_body[k].body.get_rid(), s, true); break
	var inf: Dictionary = PropLib.INFO[t]
	if cam_pos.distance_to(pos) < 260.0:
		Fx.debris(pos + Vector3.UP * inf.h * 0.45, inf.get("fx", Color.GRAY), 14, 6.0 + inf.h)
		Sfx.at("break", pos, -4.0)
	if inf.has("boom"): Combat.I.prop_boom(pos + Vector3.UP * 0.6, inf.boom, inf.bd, by)
	if inf.has("water"): Combat.I.add_zone("wet", pos, 4.0, 20.0, 0.0, by)
	if inf.has("loot") and Net.is_host: Game.host_drop(pos + Vector3.UP, [Loot.drink(Enemies.I.rng)], 8)

func _prop_xf(src: PackedFloat32Array, i: int) -> Transform3D:
	var o := i * 6; return Transform3D(Basis(Vector3.UP, src[o + 3]).scaled(Vector3.ONE * src[o + 4]), Vector3(src[o], src[o + 1], src[o + 2]))

func reset_props() -> void:
	## Everything broken stands again.
	for key in dead_props:
		var s: PackedStringArray = key.split(","); var k := Vector2i(int(s[0]), int(s[1])); var i := int(s[3])
		prop_mm[k][s[2]].set_instance_transform(i, _prop_xf(data.props[k][s[2]], i))
	dead_props.clear(); prop_hp.clear()
	for k in prop_body: prop_body[k].body.queue_free()
	prop_body.clear()           # rebuilt around the player as they are needed

func prop_sync() -> Array: return dead_props.keys()
func apply_prop_sync(keys: Array) -> void:
	for key in keys:
		if dead_props.has(key): continue
		var s: PackedStringArray = key.split(",")
		var k := Vector2i(int(s[0]), int(s[1]))
		if not data.props.has(k): continue
		dead_props[key] = true
		prop_mm[k][s[2]].set_instance_transform(int(s[3]), Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.DOWN * 80))

# ------------------------------------------------------------------ time and weather
const SKY := [   # time, top, horizon, sun colour, light energy, ambient
	[0.00, Color("0b1030"), Color("1d2550"), Color("aebbe6"), 0.34, Color("454e6e")],
	[0.22, Color("141a45"), Color("4a3f78"), Color("aebbe6"), 0.32, Color("4d5474")],
	[0.27, Color("3a5aa8"), Color("ffab7a"), Color("ffb07a"), 0.75, Color("8f86a8")],
	[0.36, Color("3f8fe0"), Color("cfe6f5"), Color("fff0d0"), 1.15, Color("a4b8d4")],
	[0.50, Color("2f80dd"), Color("c4e2f7"), Color("fff8ea"), 1.25, Color("adc2dc")],
	[0.66, Color("3f86d8"), Color("e2dcc8"), Color("ffe9bd"), 1.15, Color("a8b4cc")],
	[0.74, Color("4a4f9a"), Color("ff8a5c"), Color("ff9a5c"), 0.85, Color("9a7fa0")],
	[0.79, Color("1f2358"), Color("8a4a80"), Color("c99ac8"), 0.4, Color("5d5a80")],
	[0.86, Color("0b1030"), Color("1d2550"), Color("aebbe6"), 0.34, Color("454e6e")],
	[1.00, Color("0b1030"), Color("1d2550"), Color("aebbe6"), 0.34, Color("454e6e")]]
const FOG_BIOME := [Color("ffffff"), Color("d8f0d8"), Color("f0f6ff"), Color("ffe2bc"), Color("cfe08a"), Color("e8fbff"), Color("e4e2f2"), Color("d9c4ea"), Color("ffe3ef"), Color("e8956e"), Color("7f8fe0"), Color("ffffff"), Color("6a5a58"), Color("7fc8e0")]

const FOG_NEAR := {Geo.B.TOXIC: 0.5, Geo.B.GRAVE: 0.42, Geo.B.LAVA: 0.45, Geo.B.VOID: 0.35}

func settle() -> void:
	## The camera has jumped to another country: its weather is there at once instead of blowing in.
	meadow = 1.0 if biome(cam_pos.x,cam_pos.z,cam_pos.y) == Geo.B.PLAINS else 0.0
	Weather.I.shade(60.0); fog_tint = FOG_BIOME[biome(cam_pos.x, cam_pos.z, cam_pos.y)]; wetness = 1.0 if Weather.I.look.rain > 0.3 else 0.0

func _process(dt: float) -> void:
	if env == null: return
	gt += dt
	tod = fposmod(tod + dt / DAY_LEN, 1.0)
	RenderingServer.global_shader_parameter_set("gt", fmod(gt, 3600.0))
	var k := 0
	while k < SKY.size() - 2 and SKY[k + 1][0] < tod: k += 1
	var a: Array = SKY[k]; var b: Array = SKY[k + 1]
	var t := smoothstep(a[0], b[0], tod)
	var top: Color = a[1].lerp(b[1], t); var hor: Color = a[2].lerp(b[2], t); var sc: Color = a[3].lerp(b[3], t)
	night = clampf(1.0 - smoothstep(0.225, 0.29, tod) + smoothstep(0.735, 0.80, tod), 0.0, 1.0)
	var W := Weather.I; if W == null: return
	W.shade(dt); var L := W.look; rain = L.rain
	wetness = move_toward(wetness, 1.0 if rain > 0.3 else 0.0, dt * (0.2 if rain > 0.3 else 0.03))
	var bi := biome(cam_pos.x, cam_pos.z, cam_pos.y)
	if grass:
		close_grass.visible = bi == Geo.B.PLAINS or meadow > 0.05
		if close_grass.visible: springs.part_grass(dt)
	fog_tint = fog_tint.lerp(FOG_BIOME[bi], 1.0 - exp(-dt * 0.8))
	var dark := 1.0 - night * (0.78 if L.moon < 0.5 else 0.35)
	top = top.lerp(W.top * dark, L.t); hor = (hor * fog_tint).lerp(W.hor * dark, L.t); sc = sc.lerp(W.suncol, W.sunk)
	var ang := (tod - 0.25) * TAU          # sunrise at 0.25
	var sd := Vector3(cos(ang), sin(ang) * 0.85, 0.42).normalized()
	var ld := sd if sd.y > 0.03 else Vector3(-sd.x, maxf(-sd.y, 0.12) + 0.3, -sd.z).normalized()
	if ld.y < 0.14: ld.y = 0.14; ld = ld.normalized()
	sun.look_at_from_position(ld * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = sc; sun.visible = true
	sun.light_energy = lerpf(a[4], b[4], t) * 0.92 * (1.0 - rain * 0.45) * L.sun + W.flash * 1.4
	env.ambient_light_color = (a[5] as Color).lerp(b[5], t)
	env.ambient_light_energy = lerpf(0.46, 0.8, night) + W.flash * 0.9
	env.fog_depth_end = minf(lerpf(860.0, 330.0, FOG_NEAR.get(bi, 0.0)), L.far); env.fog_depth_begin = minf(L.near, env.fog_depth_end * 0.4)
	# Ease the light across the border. Keep actors and spells colourful.
	meadow = lerpf(meadow, 1.0 if bi == Geo.B.PLAINS else 0.0, 1.0 - exp(-dt*2.5))
	env.adjustment_saturation = lerpf(1.12,0.94,meadow)
	env.adjustment_contrast = lerpf(1.04,0.99,meadow)
	sun.light_energy *= 1.0 - meadow*0.32
	env.ambient_light_color = env.ambient_light_color.lerp(Color("c1d9eb").lerp(Color("6480a1"),night),meadow*0.64)
	env.ambient_light_energy += meadow*0.055
	env.fog_light_color = hor.lerp(Color("93bdd8").lerp(Color("23335a"),night),meadow*0.65)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(env.fog_depth_end,lerpf(495,320,night)),meadow)
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(env.fog_depth_begin,28.0),meadow)
	top = top.lerp(Color("267fc8"),meadow*(1.0-night)*(1.0-L.t)*0.38)
	sky_mat.set_shader_parameter("sun_dir", sd)
	sky_mat.set_shader_parameter("top_col", top); sky_mat.set_shader_parameter("hor_col", hor); sky_mat.set_shader_parameter("sun_col", sc)
	sky_mat.set_shader_parameter("cover", L.cover)
	for q in ["bow", "moon", "glitch"]: sky_mat.set_shader_parameter(q, L[q])
	sky_mat.set_shader_parameter("gloom", smoothstep(0.35, 0.8, L.t) * 0.85); sky_mat.set_shader_parameter("flash", W.flash)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("wet", wetness)
	RenderingServer.global_shader_parameter_set("cam_pos", cam_pos)
	dome.position = cam_pos
	if realms.here > 0: realms.shade(self, dt, top, hor)
	if Terrace.I: Terrace.I.shade(self, dt)
	if Game.playing: _air(bi, dt)
	for s in spinners: s[0].transform.basis = s[3] * Basis(s[1], fmod(gt * s[2], TAU))

var air := 0.0; var air_n := 0; var air_by := Vector3.ZERO      # how far from the camera things fall: on the metro that is outside
func _air(b: int, dt: float) -> void:
	## Snowfall, spores and fireflies, spawned just ahead of the camera. So many a second, whatever the frame rate.
	if Fx.I == null: return
	Weather.I.air(cam_pos + air_by, dt)
	var glowing := b == Geo.B.FOREST or b == Geo.B.PLAINS
	var rate := 0.0
	match b:
		Geo.B.SNOW: rate = 84.0
		Geo.B.ZEN: rate = 45.0
		Geo.B.GRAVE: rate = 27.0
		Geo.B.LAVA: rate = 66.0
		Geo.B.VOID: rate = 36.0
		Geo.B.TOXIC: rate = 30.0
		Geo.B.DESERT: rate = 21.0
		_ when glowing and night > 0.6 and rain < 0.2: rate = 27.0
	air = minf(air + rate * Fx.I.detail * dt, 60.0) if rate > 0.0 else 0.0
	while air >= 1.0: air -= 1.0; air_n += 1; _mote(b)

func _mote(b: int) -> void:
	var c := cam_pos + air_by
	if b == Geo.B.SNOW: Fx.air(c + Vector3(randf_range(-24, 24), randf_range(2, 13), randf_range(-24, 24)), Vector3(randf_range(-2.5, 0.5), -2.4, randf_range(-1, 1)), Color(1, 1, 1, 0.9), 4.0, 0.07, 0.05, 0.4)
	elif b == Geo.B.TOXIC: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(-4, 6), randf_range(-20, 20)), Vector3(randf_range(-0.6, 0.6), 0.7, randf_range(-0.6, 0.6)), Color(0.75, 1.0, 0.25, 0.8), 3.5, 0.06, 0.03)
	elif b == Geo.B.ZEN: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(1, 10), randf_range(-20, 20)), Vector3(randf_range(0.6, 2.2), -1.1, randf_range(-0.8, 0.8)), Color(1.0, 0.68, 0.82, 0.95), 5.0, 0.10, 0.08, 0.5)      # petals
	elif b == Geo.B.GRAVE:                   # falling leaves, and after dark something that is not a firefly
		if night > 0.5 and randf() < 0.4: Fx.air(c + Vector3(randf_range(-18, 18), randf_range(-3, 2), randf_range(-18, 18)), Vector3(randf_range(-0.4, 0.4), 0.7, randf_range(-0.4, 0.4)), Color(0.62, 0.5, 1.0, 0.9), 3.4, 0.16, 0.03)
		else: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(2, 10), randf_range(-20, 20)), Vector3(randf_range(0.8, 2.4), -1.5, randf_range(-0.8, 0.8)), [Color("e8862f"), Color("c9492f"), Color("e8b53a")][randi() % 3], 4.5, 0.11, 0.08, 0.5)
	elif b == Geo.B.LAVA: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(-4, 4), randf_range(-20, 20)), Vector3(randf_range(-0.8, 1.4), randf_range(1.2, 3.0), randf_range(-0.8, 0.8)), Color(1.0, randf_range(0.35, 0.7), 0.12, 1.0), 2.6, 0.08, 0.02)      # embers
	elif b == Geo.B.VOID: Fx.air(c + Vector3(roundf(randf_range(-18, 18)), randf_range(-4, 4), roundf(randf_range(-18, 18))), Vector3(0, randf_range(1.0, 4.0), 0), Color("3dd8f5") if randf() < 0.7 else Color("ff3d9a"), 2.2, 0.09, 0.09)      # loose bits
	elif b == Geo.B.DESERT: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(-3, 3), randf_range(-20, 20)), Vector3(5, 0.2, 1.5), Color(1.0, 0.85, 0.6, 0.35), 2.0, 0.5, 1.4, 0.1)
	else: Fx.air(c + Vector3(randf_range(-18, 18), randf_range(-3, 3), randf_range(-18, 18)), Vector3(randf_range(-0.8, 0.8), randf_range(-0.1, 0.5), randf_range(-0.8, 0.8)), Color(1.0, 0.92, 0.35, 1.0), 3.0, 0.10, 0.04)

func set_quality(shade: int, glow: bool, far: int) -> void:
	## Each from 0 to 2: how far shadows reach, and how much grows and how far away it can be seen.
	sun.shadow_enabled = shade > 0
	sun.directional_shadow_max_distance = [0.0, 90.0, 140.0][shade]
	env.glow_enabled = glow
	if tufts != far: tufts = far; _make_grass([0, 6000, 12000][far])
	for e in prop_nodes:
		e[0].visibility_range_end = e[1] * [0.55, 0.8, 1.0][far]
		e[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade == 2 or e[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # bushes and bins are not worth a second draw
