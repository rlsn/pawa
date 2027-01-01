class_name World
extends Node3D
## Runtime world: terrain, kitbash buildings, props, water, sky, day/night, weather.

static var I: World
const CH := GroundGrid.CHUNK                     # quads per terrain chunk
const BLK := (Geo.N - 1) * 2        # 2 m cells
const DAY_LEN := 720.0

var data: WorldData
var springs := Springs.new()
var pasture := ZenPasture.new()
var mesas := preload("res://world/mesa.gd").new()
const RustArt = preload("res://world/rust_art.gd")
var badlands := RustArt.new()
const Route99 = preload("res://world/route99.gd")
const RouteFloor = preload("res://world/route_floor.gd")
const RouteBlades = preload("res://world/route_blades.gd")
var highway := Route99.new()
const SectorSeven = preload("res://world/sector_seven.gd")
var sector := SectorSeven.new()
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
var blossom_mat: ShaderMaterial
var brush_mat: ShaderMaterial
var kit_mat: ShaderMaterial
var prop_mm := {}                  # cell -> {type: MultiMesh or PropVariants}
var prop_nodes: Array = []
var ranges: Array = []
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
var mid_grass: MultiMeshInstance3D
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
	_gate = Geo.REALMS[2].gate; _low = _gate.y - 25.0
	data = made if made else ResourceLoader.load("res://data/world.res", "", ResourceLoader.CACHE_MODE_IGNORE)      # not from the cache: the hidden places write into it
	realms = Realms.new(); realms.setup(data); H = realms.carve(data.heights); add_child(surface)
	blk = data.block
	if not made:
		# The classic map still carries the station's original name.
		for pin in data.poi:
			if pin.t == "station" and pin.n == "Pension Point":
				pin.n = Geo.town(Geo.B.GRAVE).n
			# And this one up on the wall of the crater.
			if pin.t == "station" and pin.n == Geo.BOSS_NAME.burnrate + " Outskirts":
				var stop := WorldGen.crater_stop(Geo.arena("burnrate")); pin.p = Vector3(stop.x, ground(stop.x, stop.y), stop.y)
		data.poi.append_array(Extras.list(ground))
	if progress.is_valid(): await progress.call(0.08, "Unrolling the terrain")
	springs.build(self)
	refine_ground()
	preload("res://world/sector_plant.gd").build(self)
	_textures(); _draw_picture(not made)
	_terrain()
	if progress.is_valid(): await progress.call(0.12, "Pouring concrete")
	_kit()
	_colliders()
	if progress.is_valid(): await progress.call(0.18, "Planting 8,000 trees")
	_props(); springs.decorate()
	ZenLandmarks.build(self)
	pasture.plan(springs.zen)
	Net.on("flock",pasture.remote_launch)
	sun_gate.build(self)
	if later: whole = false
	else: await _far()
	if progress.is_valid(): await progress.call(0.22, "Hanging the sun")
	_atmosphere(); add_child(realms); add_child(Terrace.new())
	_landmarks()

# ------------------------------------------------------------------ what can wait
# From the roof behind the title you cannot see the mesas, the rust valley, the highway and the vents. With `later` set, setup() leaves them out and finish() adds
# them while the title is up, a few milliseconds per frame. Nobody may start playing before `whole` is true, see _whole() in main.gd.
signal completed
signal _next
var later := false; var whole := true
var dropped := false      # another map is on its way, so the rest is not needed any more
var _slice := 0; var _due := 0      # how long to work in one frame, in microseconds, and until when in this one. 0 = without a break
var _quality := []
func breathe() -> void:
	## Awaited between two pieces of work. Waits for _process() and not for the tree: when the world is taken down meanwhile, the rest is simply never done.
	if _slice > 0 and Time.get_ticks_usec() > _due: await _next; _due = Time.get_ticks_usec() + _slice

func finish(slice := 5000) -> void:
	## Asked again, it only changes the pace.
	if whole: return
	if _slice > 0: _slice = slice; return
	_slice = slice; await breathe(); await _far(); _slice = 0; whole = true
	if _quality: set_quality.callv(_quality)
	completed.emit()

func _far() -> void:
	await mesas.build(self); await badlands.build(self); await highway.build(self); await sector.build(self)
	await preload("res://world/sector_flora.gd").build(self,sector.colonies)

# ------------------------------------------------------------------ worked out beforehand
# What takes long to find but little to write down, such as the course of the trails, comes with the game for the classic map. tools/bake_classic.gd writes it
# during build.sh. Only an exported game reads it: whoever works on this code always sees what it does now.
const KNOWN := "res://data/classic.bin"
static var known := {}; static var notes = null      # what was read, and what is being written down
func once(key: String, work: Callable):
	if Geo.map != 0: return work.call()
	if notes is Dictionary: notes[key] = work.call(); return notes[key]
	if known.is_empty(): known = {"": 0}; if OS.has_feature("template") and FileAccess.file_exists(KNOWN): known = bytes_to_var(FileAccess.get_file_as_bytes(KNOWN))
	return known[key].duplicate(true) if known.has(key) else work.call()      # a copy: some of it is added to while building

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

# These three are asked millions of times while the world is built, so they do on their own what GroundGrid.sample() and Geo.realm_at() would.
var _gate := Vector3.ZERO; var _low := 0.0      # the way down to the cave, and how deep it gets dark in it
func ground(x: float, z: float) -> float:
	var n := GroundGrid.N; var fx := (x + Geo.HALF) / GroundGrid.STEP; var fz := (z + Geo.HALF) / GroundGrid.STEP
	if H.size() == Geo.N * Geo.N: n = Geo.N; fx = (x + Geo.HALF) / Geo.STEP; fz = (z + Geo.HALF) / Geo.STEP      # not refined yet
	if fx < 0.0 or fz < 0.0 or fx >= n - 1 or fz >= n - 1: return -26.0
	var i := int(fx); var j := int(fz); var k := j * n + i; fx -= i; fz -= j
	if fx + fz <= 1.0: var a := H[k]; return a + (H[k + 1] - a) * fx + (H[k + n] - a) * fz
	var b := H[k + n + 1]; return b + (H[k + n] - b) * (1.0 - fx) + (H[k + 1] - b) * (1.0 - fz)

# Keep paths, object IDs and deterministic placement on the authored grid.
# Only after planting, re-seat the same roots on the final collision surface.
func refine_ground() -> void:
	var src := H
	var valley := RouteFloor.valley(src,data)
	H = GroundGrid.refine(valley,data)
	GroundGrid.shoulders(H,data,springs.neighbours[1])
	GroundGrid.dunes(H,data,springs.wastes)
	ZenMeadow.sculpt(springs.zen,H)
	RouteFloor.seat(self,src,valley)
	highway.plan(self)
	for cell in data.props:
		if Realms.layer(cell)!=0: continue
		for kind in data.props[cell]:
			var group: PackedFloat32Array = data.props[cell][kind]
			for i in range(0,group.size(),6):
				var x := group[i]
				var z := group[i+2]
				var low := GroundGrid.sample(src,x,z)
				var offset := group[i+1]-low
				if kind in Route99.SKINS and (offset < -0.35 or offset>0.04) and biome(x,z)==Geo.B.DESERT:
					# On old, steep banks the baked bilinear sample can be
					# several metres off a triangle. Seat natural rocks too.
					group[i+1] = ground(x,z)-0.15
				elif absf(offset)<1.6:
					group[i+1] += ground(x,z)-low
	for area: Springs in [springs]+springs.neighbours:
		for groups: Dictionary in [area.flowers,area.gravel]+area.details.values():
			for patch: Array in groups.values():
				for i in patch.size():
					var xf: Transform3D = patch[i]
					var p := xf.origin
					xf.origin.y += ground(p.x,p.z)-GroundGrid.sample(src,p.x,p.z)
					patch[i] = xf
	ZenMeadow.dress_banks(springs.zen)
	mesas.plan(self)
	badlands.plan(self)
	sector.plan(self)

func biome(x: float, z: float, y := 0.0) -> int:
	if y > Geo.SKY_Y or y <= Geo.DIVE_Y:
		var r := Geo.realm_at(x, z, y); if r > 0: return Geo.REALMS[r].b
	elif y < _low and Vector2(x - _gate.x, z - _gate.z).length() < Geo.PIT + 0.5: return Geo.REALMS[2].b
	if Vector2(x, z).distance_to(Geo.CITY) < Geo.CITY_R + 14: return Geo.B.CITY
	return data.biome[clampi(roundi((z + Geo.HALF) * 0.25), 0, Geo.N - 1) * Geo.N + clampi(roundi((x + Geo.HALF) * 0.25), 0, Geo.N - 1)]

func lava(x: float, z: float, y := 0.0) -> bool: var b := biome(x, z, y); return ground(x, z) < Geo.LAVA_Y if b == Geo.B.LAVA else b == Geo.B.CAVE and height(x, z, y) - Geo.REALMS[2].y < Geo.LAVA_Y      # on the rim of the pit, what counts is the hill and not the cave far below
func roof(x: float, z: float, y := 0.0) -> float:      # nothing flies higher than this
	var r := Geo.realm_at(x, z, y); return 1e9 if r < 2 or r == 2 and Geo.pit(x, z) < Geo.PIT else realms.lid(2, x, z) if r == 2 else Geo.DIVE_Y + 0.5

func blocked(x: float, z: float, y := 0.0) -> bool:
	if y > Geo.SKY_Y or y <= Geo.DIVE_Y:
		var r := Geo.realm_at(x, z, y); if r > 0: return realms.open(r, x, z) != 1
	elif y < _low and Vector2(x - _gate.x, z - _gate.z).length() < Geo.PIT + 0.5: return realms.open(2, x, z) != 1
	var i := int((x + Geo.HALF) * 0.5); var j := int((z + Geo.HALF) * 0.5)
	if i < 0 or j < 0 or i >= BLK or j >= BLK: return true
	return blk[j * BLK + i] != 0

# blocked() knows the buildings and roughly where the big rocks are, on squares of 2 m that are drawn before the rocks have their final shape. What sticks out of
# those squares, above all the ledges at the foot of the cliffs along Route 99, looked free to monsters: they ended up inside, where no shot gets in. So for
# them it is the very shapes that stop a shot that count. Every square metre is looked at once, when the first monster gets there.
# It is kept apart from blk, which also decides where camps and plants are, and those have to be the same for everybody in the room.
const ROCK_Y := [0.5, 1.1]      # above the ground: the middle of a small monster, and of a big one
var _rocks: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray()]      # by place, see Geo.REALMS. Two bits for a square metre: whether it has been looked at, and whether it is solid
func solid(x: float, z: float, y := 0.0) -> bool:
	## Is this in the middle of something?
	var r := Geo.realm_at(x, z, y); var n := 2560; var i := int(x + Geo.HALF); var j := int(z + Geo.HALF)
	if r > 0: var c: Vector2 = Geo.REALMS[r].c; n = 512; i = int(x - c.x + Geo.RHALF); j = int(z - c.y + Geo.RHALF)
	if i < 0 or j < 0 or i >= n or j >= n or not whole: return false
	var k := j * n + i; var seen := _rocks[r]; var at := (k & 3) * 2
	if seen.is_empty(): seen.resize(n * n / 4); _rocks[r] = seen
	var b := seen[k >> 2] >> at
	if b & 1 == 0: b = 3 if _rocky(r, floorf(x) + 0.5, floorf(z) + 0.5, y) else 1; _rocks[r][k >> 2] |= b << at
	return b & 2 != 0
var _column: PhysicsShapeQueryParameters3D; var _square: PhysicsShapeQueryParameters3D; var _soil: StaticBody3D
func _rocky(r: int, x: float, z: float, y: float) -> bool:
	if r == 0:      # most squares have nothing on them from the ground to the sky, and that is one question
		if _column == null: var b := BoxShape3D.new(); b.size = Vector3(1.3, 94.0, 1.3); _column = PhysicsShapeQueryParameters3D.new(); _column.shape = b; _column.collision_mask = 1
		_column.exclude = _passing(); var space := get_world_3d().direct_space_state; _column.transform.origin = Vector3(x, height(x, z, y) + 43.0, z)
		if space.intersect_shape(_column, 1).is_empty():      # in the middle of the tallest rocks that sometimes finds nothing, a ray does
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(_column.transform.origin + Vector3.UP * 47.0, _column.transform.origin + Vector3.DOWN * 42.5, 1, _column.exclude)).is_empty(): return false
	# The surface of something anywhere in the square, and a hand's width around it: whoever stands right at the edge has to have its middle outside.
	if _square == null: _square = PhysicsShapeQueryParameters3D.new(); _square.shape = BoxShape3D.new(); _square.collision_mask = 1
	_square.exclude = _passing()
	var g := [height(x, z, y), height(x - 0.6, z - 0.6, y), height(x + 0.6, z - 0.6, y), height(x - 0.6, z + 0.6, y), height(x + 0.6, z + 0.6, y)]; var lo: float = g.min() + ROCK_Y[0] - 0.1; var hi: float = g.max() + ROCK_Y[1] + 0.1
	_square.shape.size = Vector3(1.2, hi - lo, 1.2); _square.transform.origin = Vector3(x, (lo + hi) * 0.5, z)
	for h in get_world_3d().direct_space_state.intersect_shape(_square, 4): if not h.collider.has_meta("ground"): return true
	return _in_rock(x, z, y) or _in_rock(x + 0.23, z - 0.31, y) or _in_rock(x - 0.37, z + 0.19, y)      # no surface there: all of it is outside, or all of it is inside. One look can slip through where two faces meet, three do not
func _passing() -> Array[RID]:      # what does not count: the soil, and Drawing the Line, which is gone in a moment while the answer stays
	var l: Array[RID] = [_soil.get_rid()]; if Gags.I and not Gags.I.walls.is_empty(): l.append_array(Gags.I.bodies())
	return l
func _in_rock(x: float, z: float, y: float) -> bool:
	## The shapes only have an outer side, and they lie in and on one another. So count: from above, every top on the way down here is one more to be in, and every underside on the way up is one that is only overhead.
	var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1; q.exclude = _passing(); var space := get_world_3d().direct_space_state; var g := height(x, z, y)
	for h: float in ROCK_Y:
		var c := Vector3(x, g + h, z); var top := c + Vector3.UP * 90.0; var n := 0
		for down: bool in [true, false]:
			q.from = top if down else c; q.to = c if down else top
			for i in 24:
				var d := space.intersect_ray(q); if d.is_empty(): break
				q.from = d.position + (Vector3.DOWN if down else Vector3.UP) * 0.002; if not d.collider.has_meta("ground"): n += 1 if down else -1
			if down and n == 0: break
		if n > 0: return true
	return false
func forget_rocks() -> void: for r in 4: _rocks[r] = PackedByteArray()      # something big has come or gone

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
	var img := GroundGrid.height_image(H)
	high = ImageTexture.create_from_image(img); paint = ImageTexture.create_from_image(data.map)
	RenderingServer.global_shader_parameter_set("height_tex", high)
	RenderingServer.global_shader_parameter_set("map_tex", paint)

static func pit_at() -> Vector3: var g: Vector3 = Geo.REALMS[2].gate; return Vector3(g.x, g.z, Geo.PIT + 1.0)
var high: ImageTexture; var paint: ImageTexture
const MAP_LAYERS := ["mapview", "mapview_regions", "mapview_trails", "mapview_sector"]      # one on top of the other: together they need more textures than a browser has room for
func _draw_picture(classic: bool) -> void:
	## The graphics card is far quicker at this, and nothing in the game depends on what it says.
	var v := SubViewport.new(); v.size = Vector2i(BLK, BLK); v.render_target_update_mode = SubViewport.UPDATE_ONCE; v.disable_3d = true; add_child(v)
	var houses := ImageTexture.create_from_image(Image.create_from_data(BLK, BLK, false, Image.FORMAT_L8, blk))
	for layer in MAP_LAYERS:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % layer); m.set_shader_parameter("ground", paint); m.set_shader_parameter("high", high); m.set_shader_parameter("walls", houses)
		springs.bind(m)
		sector.bind(m)
		m.set_shader_parameter("classic", classic)
		if classic: m.set_shader_parameter("baked", load("res://data/map_ui.webp"))
		var r := ColorRect.new(); r.size = Vector2(BLK, BLK); r.material = m; v.add_child(r)
	picture = v.get_texture()

# Both grids read the same height texture. Beyond TERRAIN_END the extra
# midpoints lie on the coarse triangles before a batch releases them.
const TERRAIN_END := 212.0
var terrain_tiles: Array[MeshInstance3D] = []
var terrain_fine: ArrayMesh
var terrain_far: ArrayMesh

func _terrain_mesh(stride: int) -> ArrayMesh:
	var side := CH/stride
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	for j in side + 1:
		for i in side + 1:
			v.append(Vector3(i,0,j)*(GroundGrid.STEP*stride))
			nn.append(Vector3.UP)
	for j in side:
		for i in side:
			var a := j * (side + 1) + i
			ix.append_array([a,a+1,a+side+1,a+1,a+side+2,a+side+1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

func terrain_material(limestone := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader"); springs.bind(mat); mat.set_shader_parameter("pit", pit_at())
	mat.set_shader_parameter("zen_town",Geo.town(Geo.B.ZEN).p)
	mat.set_shader_parameter("terrain_end",TERRAIN_END)
	sector.bind(mat)
	mat.set_shader_parameter("lava_line",Geo.LAVA_Y)
	mat.set_shader_parameter("ground_detail",preload("res://data/ground_detail.png"))
	mat.set_shader_parameter("rubble_shade",highway.rubble_shade)
	mat.set_shader_parameter("limestone",limestone)
	return mat

func _terrain() -> void:
	terrain_fine = _terrain_mesh(1)
	terrain_far = _terrain_mesh(2)
	var mat := terrain_material()
	for cz in (GroundGrid.N - 1) / CH:
		for cx in (GroundGrid.N - 1) / CH:
			var lo := 999.0; var hi := -999.0
			for j in range(0, CH + 1, 4):
				for i in range(0, CH + 1, 4):
					var h := H[(cz * CH + j) * GroundGrid.N + cx * CH + i]
					lo = minf(lo, h); hi = maxf(hi, h)
			if hi < -20.0: continue
			var m := MeshInstance3D.new()
			m.mesh = terrain_far; m.material_override = mat
			terrain_tiles.append(m)
			m.position = Vector3(cx * 128.0 - Geo.HALF, 0, cz * 128.0 - Geo.HALF)
			m.custom_aabb = AABB(Vector3(0, lo - 6, 0), Vector3(128, hi - lo + 12, 128))
			surface.add_child(m)
	var hs := GroundGrid.collider(H)
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
	var cs := CollisionShape3D.new(); cs.shape = hs; cs.scale = Vector3.ONE * GroundGrid.STEP
	body.add_child(cs); body.set_meta("ground", true); _soil = body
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

var sun_gate := preload("res://world/sun_gate.gd").new()

func _kit() -> void:
	sun_gate.locate(self)
	var town: Vector2 = Geo.town(Geo.B.GRAVE).p
	kit_mat = ShaderMaterial.new(); kit_mat.shader = load("res://shaders/kit.gdshader")
	var meshes := {}
	for c in data.kit:
		for s in data.kit[c]:
			if not meshes.has(s): meshes[s] = _unit(s)
			var bf: PackedFloat32Array = data.kit[c][s]
			if Realms.layer(c)==0 and (Realms.corner(c)+Vector2.ONE*64.0).distance_to(town)<280.0:
				bf = sun_gate.dress(self,s,bf)
				if bf.is_empty(): continue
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
# The shader fades each instance at its own distance. Pad the engine's
# cell-centred visibility bound so it cannot remove a still-visible corner.
class LodCell:
	var batch: MultiMesh
	var full: Mesh
	var bounds: AABB
	var end: float
	var detailed := true

	func update(eye: Vector3) -> void:
		var delta := eye.clamp(bounds.position,bounds.end)-eye
		var threshold := end+(11.0 if detailed else 6.0)
		var close := delta.length_squared()<threshold*threshold
		if close == detailed: return
		detailed = close
		batch.mesh = full if close else full.get_meta("proxy")

# A group needs an exact pass when the camera leaves it, so its last
# detailed meshes can switch back. Subsequent distant passes cost one test.
class LodGroup:
	var cells: Array[LodCell] = []
	var reach: AABB
	var active := true

	func add(cell: LodCell) -> void:
		# Full quality has the longest blend. Include the 11 m hysteresis
		# and a metre of slack for rounding at the edges of the box.
		var box := cell.bounds.grow(cell.end + 12.0)
		reach = box if cells.is_empty() else reach.merge(box)
		cells.append(cell); active = true      # its turn at the next update(), even when it comes late

	func update(eye: Vector3) -> void:
		var near := reach.has_point(eye)
		if not near and not active: return
		active = near
		for cell in cells: cell.update(eye)

var lod_groups: Dictionary[Vector2i, LodGroup] = {}
var lod_eye := Vector3.INF

func bind_distance(node: MultiMeshInstance3D, roots: AABB, far: float, scale_max: float) -> void:
	var mm := node.multimesh
	# Keep the batch centre fixed when a destroyed prop is moved below ground.
	# A symmetric box accounts for rotation, wind and the full LOD silhouette.
	var box := mm.mesh.get_aabb()
	var extent := box.position.abs().max(box.end.abs())
	var radius := Vector2(extent.x,extent.z).length()
	var margin := Vector3(radius,extent.y,radius)*scale_max+Vector3.ONE
	node.custom_aabb = AABB(roots.position-margin,roots.size+2.0*margin)
	var pad := roots.size.length()*0.5+2.0
	node.visibility_range_end = far+pad
	ranges.append([node,far,pad])
	if mm.mesh.has_meta("proxy"):
		var cell := LodCell.new()
		cell.batch = mm
		cell.bounds = roots
		cell.full = mm.mesh
		cell.end = mm.mesh.get_meta("blend_end")
		var centre := roots.get_center()
		var key := Realms.cell(0,centre.x,centre.z)
		if not lod_groups.has(key): lod_groups[key] = LodGroup.new()
		lod_groups[key].add(cell)

func update_detail(eye: Vector3) -> void:
	if eye.distance_squared_to(lod_eye)<25.0: return
	lod_eye = eye
	var p := Vector2(eye.x,eye.z)
	for tile in terrain_tiles:
		var corner := Vector2(tile.position.x,tile.position.z)
		var d := p.distance_to(p.clamp(corner,corner+Vector2.ONE*Geo.CELL))
		var detailed := tile.mesh==terrain_fine
		if d<TERRAIN_END+10.0 and not detailed: tile.mesh = terrain_fine
		elif d>TERRAIN_END+23.0 and detailed: tile.mesh = terrain_far
	for key in lod_groups: lod_groups[key].update(eye)
	sector.update_detail(eye)

# Rendering may split one physical prop type into several species. Destruction,
# save files and network messages still use the original (cell, type, index).
class PropVariants:
	var meshes: Array[MultiMesh] = []
	var slots: Array[Vector2i] = []
	func get_instance_transform(i: int) -> Transform3D:
		var slot := slots[i]
		if slot.x<0: return Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO)
		return meshes[slot.x].get_instance_transform(slot.y)
	func set_instance_transform(i: int, xf: Transform3D) -> void:
		var slot := slots[i]
		if slot.x<0: return
		meshes[slot.x].set_instance_transform(slot.y,xf)

func _thinned(c: Vector2i, t: String, i: int) -> bool:
	return badlands.thinned(c,t,i) or sector.thinned(c,t,i)

func _props() -> void:
	grove_mat = ShaderMaterial.new(); grove_mat.shader = load("res://shaders/grove.gdshader")
	grove_mat.set_shader_parameter("regions",springs.blend.texture)
	grove_mat.set_shader_parameter("sprig",SpringArt.sprig_mask())
	blossom_mat = grove_mat.duplicate()
	blossom_mat.set_shader_parameter("sprig",ZenCanopy.blossom_mask())
	blossom_mat.set_shader_parameter("blossom",true)
	brush_mat = grove_mat.duplicate()
	brush_mat.set_shader_parameter("low_growth",true)
	brush_mat.set_shader_parameter("track_map",springs.track_map)
	prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader")
	var meshes := {}
	for c in data.props:
		prop_mm[c] = {}
		for t in data.props[c]:
			var src: PackedFloat32Array = data.props[c][t]
			var batches := {}
			var sparse := false
			var scrub: bool = Realms.layer(c)==0 and t in ["maple","grave","dead","jacko"]
			var natural: bool = Realms.layer(c) == 0 and (t in Springs.TYPES or t in ["tent","shroom","cherry","bamboo"])
			for i in src.size()/6:
				if _thinned(c,t,i):
					sparse = true
					continue
				var o := i*6
				var skin := ""
				if t in SectorSeven.KINDS and Realms.layer(c)==0 and biome(src[o],src[o+2])==Geo.B.TOXIC:
					skin = "sector/%s/%d" % [t,clampi(floori(src[o+5]*3.0),0,2)]
				elif t in Route99.SKINS and Realms.layer(c)==0 and biome(src[o],src[o+2])==Geo.B.DESERT:
					skin = "route/%s/%d" % [Route99.SKINS[t],clampi(floori(src[o+5]*3.0),0,2)]
				elif t == "rock":
					var layer := Realms.layer(c)
					var b: int = biome(src[o],src[o+2]) if layer==0 else Geo.REALMS[layer].b
					var kind := SpringArt.species(t,b,src[o+4],src[o+5])
					var styles := 2 if kind=="stack" else 3
					var variant := clampi(floori(src[o+5]*styles),0,styles-1)
					skin = "%s/%d/%d" % [kind,b,variant]
				elif scrub and biome(src[o],src[o+2])==Geo.B.GRAVE:
					skin = "rust/%s/%d" % [t,clampi(floori(src[o+5]*3.0),0,2)]
				elif natural:
					var b := biome(src[o],src[o+2])
					if b in BiomeBlend.REGIONS: skin = SpringArt.species(t,b,src[o+4],src[o+5])
				# One save cell spans 128 m. Keep only densely planted stands in
				# smaller render cells, independent of their persistent indices.
				var batch := skin
				if not skin.is_empty() and t not in ["rock","tent","shroom"] and src.size()>=60:
					batch += "|%d,%d" % [floori(src[o]/32.0),floori(src[o+2]/32.0)]
				if not batches.has(batch): batches[batch] = []
				batches[batch].append(i)
			var parts: PropVariants
			if sparse or batches.size() > 1:
				parts = PropVariants.new()
				parts.slots.resize(src.size()/6)
				if sparse: parts.slots.fill(Vector2i(-1,-1))
				prop_mm[c][t] = parts
			for batch: String in batches:
				var ids: Array = batches[batch]
				var mm := _prop_batch(c,t,batch.get_slice("|",0),src,ids,meshes)
				if parts == null: prop_mm[c][t] = mm
				else:
					for j in ids.size(): parts.slots[ids[j]] = Vector2i(parts.meshes.size(),j)
					parts.meshes.append(mm)

func _prop_batch(c: Vector2i, t: String, skin: String, src: PackedFloat32Array, ids: Array, meshes: Dictionary) -> MultiMesh:
	var local := not skin.is_empty()
	var key := "springs_" + skin if local else t
	if not meshes.has(key):
		if skin.begins_with("sector/"):
			meshes[key] = SectorSeven.Spire.form(t,skin.get_slice("/",2).to_int())
		elif skin.begins_with("route/"):
			meshes[key] = Route99.skin(skin.get_slice("/",1),skin.get_slice("/",2).to_int())
		elif t == "rock":
			var style := skin.split("/")
			meshes[key] = SpringArt.mesh(style[0],int(style[1]),int(style[2]))
		elif skin.begins_with("rust/"):
			meshes[key] = RustArt.mesh(t,skin.get_slice("/",2).to_int())
		else: meshes[key] = SpringArt.mesh(skin) if local else PropLib.build(t)
	var far: float = PropLib.INFO[t].far
	if skin.begins_with("stack/"): far = 460.0
	elif skin.begins_with("rust/"): far = minf(far,327.0 if t=="maple" else 186.0)
	elif local and t!="rock": far = minf(far,420.0 if skin=="elder" else 275.0 if t in ["oak","birch","pine","palm","cherry","bamboo"] else 175.0)
	var roots := AABB()
	var scale_max := 0.0
	var bf := PackedFloat32Array(); bf.resize(ids.size()*20)
	for i in ids.size():
		var o: int = ids[i]*6; var w := i*20
		var p := Vector3(src[o],src[o+1],src[o+2])
		roots = AABB(p,Vector3.ZERO) if i==0 else roots.expand(p)
		var s := src[o + 4]; var cy := cos(src[o + 3]) * s; var sy := sin(src[o + 3]) * s
		bf[w] = cy; bf[w + 2] = sy; bf[w + 3] = src[o]
		bf[w + 5] = s; bf[w + 7] = src[o + 1]
		bf[w + 8] = -sy; bf[w + 10] = cy; bf[w + 11] = src[o + 2]
		var k := 0.91 + src[o+5]*0.13 if local else 0.85 + src[o + 5] * 0.3
		var col := Color(k, k, k * (0.94 + 0.12 * fmod(src[o + 5] * 7.0, 1.0)))
		if t == "car": col = CAR_TINT[int(src[o + 5] * 7.99)]
		bf[w + 12] = col.r; bf[w + 13] = col.g; bf[w + 14] = col.b; bf[w + 15] = 1.0
		bf[w+16] = far
		scale_max = maxf(scale_max,s)
	var mat := prop_mat
	if local and t not in ["tent","jacko"]: mat = brush_mat if t in ["bush","drybush"] else grove_mat
	if skin in ["sakura","weeping"]: mat = blossom_mat
	if skin.begins_with("route/slab/"): mat = Route99.Rock.material()
	if skin.begins_with("sector/"): mat = sector.mat
	var node := _mmi(meshes[key],mat,bf,true,far,c)
	bind_distance(node,roots,far,scale_max)
	prop_nodes.append([node,PropLib.INFO[t].h>1.4])
	return node.multimesh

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
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/water.gdshader"); springs.bind(wm); wm.set_shader_parameter("pit", pit_at())
	wm.set_shader_parameter("geology",sector.ground_map)
	water.material_override = wm; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_make_grass(9000)

var tufts := -1
var field_meshes: Array[Mesh] = []
var zen_meshes: Array[Mesh] = []
var zen_verge: MultiMeshInstance3D
var zen_far: MultiMeshInstance3D
var verge_check := Vector2.INF
var dry_meshes: Array[Mesh] = []
var soft_grass := false
var dry_grass := false
var moss_meshes: Array[Mesh] = []
var moss_grass := false

func _grass_shape(enabled: bool, desert := false, moss := false) -> void:
	if not grass: return
	if enabled:
		var eye := Vector2(cam_pos.x,cam_pos.z)
		if not soft_grass or eye.distance_squared_to(verge_check)>9.0:
			verge_check = eye
			zen_verge.visible = ZenBlades.near_verge(springs.zen,eye)
		if zen_verge.visible:
			zen_verge.material_override.set_shader_parameter("track_origin",short_grass.material_override.get_shader_parameter("track_origin"))
	elif soft_grass:
		zen_verge.visible = false
	desert = desert and not enabled
	moss = moss and not (enabled or desert)
	if enabled==soft_grass and desert==dry_grass and moss==moss_grass: return
	soft_grass = enabled
	dry_grass = desert
	moss_grass = moss
	var forms := zen_meshes if enabled else dry_meshes if desert else field_meshes
	if moss:
		if moss_meshes.is_empty():
			for tier in 3: moss_meshes.append(RustArt.moss_mesh(tier))
		forms = moss_meshes
	short_grass.multimesh.mesh = forms[0]
	close_grass.multimesh.mesh = forms[1]
	mid_grass.multimesh.mesh = forms[2]

func _make_grass(count: int) -> void:
	if grass: grass.queue_free(); grass = null
	zen_verge = null
	zen_far = null
	if count <= 0: return
	grass = _tuft_patch(count, false)
	add_child(grass)
	close_grass = _tuft_patch(count * 9 / 20, true)
	grass.add_child(close_grass)
	# Sparse fans bridge the fine carpet and the coarse, distant triangles.
	mid_grass = _tuft_patch(count * 9 / 20,true,false,true)
	close_grass.add_child(mid_grass)
	# A separate carpet of five inexpensive blades fills gaps close to the lens.
	# Parenting it to the near patch also gates it by biome and quality.
	var side := 64 if count >= 9000 else 48
	short_grass = _tuft_patch(side*side,true,true)
	close_grass.add_child(short_grass)
	# Keep all batches and fixed roots when exchanging the three local meshes.
	field_meshes = [short_grass.multimesh.mesh,close_grass.multimesh.mesh,mid_grass.multimesh.mesh]
	if zen_meshes.is_empty():
		zen_meshes = [ZenBlades.build(0),ZenBlades.build(1),ZenBlades.build(2)]
	if dry_meshes.is_empty():
		dry_meshes = [RouteBlades.build(0),RouteBlades.build(1),RouteBlades.build(2)]
	soft_grass = false
	dry_grass = false
	moss_grass = false
	_grass_shape(springs.blend.sample_zen(cam_pos)>0.05,highway.weight(springs.highway,cam_pos)>0.25,
			springs.blend.sample_wastes(cam_pos)>0.34)

func _tuft_patch(count: int, close: bool, short_blades := false, mid_blades := false) -> MultiMeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 4 if mid_blades else 5 if short_blades else 7 if close else 3
	for k in blades:
		var a := k * (2.4 if close else 2.1); var d := Vector3(cos(a), 0, sin(a)); var o := d.rotated(Vector3.UP, 1.3) * 0.16
		if mid_blades:
			var root := o*(0.45+0.31*k)+Vector3.DOWN*0.05
			var tip := root+o*(0.62+0.12*k)+Vector3.UP*(0.41+0.055*k)
			var width := d*(0.061-0.004*k)
			for q in [[root-width,0.0],[root+width,0.0],[tip,1.0]]:
				st.set_uv(Vector2(k*0.25,q[1])); st.set_normal(Vector3.UP); st.add_vertex(q[0])
			continue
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
	var r := RandomNumberGenerator.new(); r.seed = 178 if mid_blades else 391 if short_blades else 85 if close else 5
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
	var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/grass.gdshader"); springs.bind(gm); gm.set_shader_parameter("pit", pit_at())
	gm.set_shader_parameter("track_map",springs.track_map)
	sector.bind(gm)
	gm.set_shader_parameter("zen_town",Geo.town(Geo.B.ZEN).p)
	if close:
		gm.set_shader_parameter("span",18.0 if short_blades else 52.0 if mid_blades else 30.0)
		gm.set_shader_parameter("mid_blades",mid_blades)
		gm.set_shader_parameter("understory",true)
		gm.set_shader_parameter("short_blades",short_blades)
	patch.material_override = gm; patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.custom_aabb = AABB(Vector3.ONE * -4000, Vector3.ONE * 8000)
	if not close:
		zen_far = ZenBlades.distant(bf,springs)
		patch.add_child(zen_far)
	if short_blades:
		zen_verge = ZenBlades.verge(bf,springs)
		patch.add_child(zen_verge)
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
			if _thinned(k,t,i): continue
			var o := i * 6; var s := src[o + 4]
			var stack := false
			if t == "rock" and Realms.layer(k) == 0:
				stack = SpringArt.species(t,biome(src[o],src[o+2]),s,src[o+5]) == "stack"
			var sk := "%s%.1f" % ["stack" if stack else t, s]
			if not prop_shapes.has(sk):
				var rid: RID
				if t == "car":
					rid = PhysicsServer3D.box_shape_create(); PhysicsServer3D.shape_set_data(rid, Vector3(0.95, 0.75, 2.15) * s)
				elif stack:
					rid = PhysicsServer3D.cylinder_shape_create()
					PhysicsServer3D.shape_set_data(rid, {"radius": 1.24*s, "height": SpringArt.STACK_HEIGHT*s})
				elif t == "rock":
					rid = PhysicsServer3D.sphere_shape_create(); PhysicsServer3D.shape_set_data(rid, 1.35 * s)
				else:
					rid = PhysicsServer3D.cylinder_shape_create(); PhysicsServer3D.shape_set_data(rid, {"radius": inf.r * s, "height": inf.h * s})
				prop_shapes[sk] = rid
			var y: float = 0.3 * s if t == "rock" else (0.75 * s if t == "car" else inf.h * s * 0.5)
			if stack: y = SpringArt.STACK_HEIGHT*s*0.5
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

func hit_prop(body: Object, shape: int, dmg: float, by := Net.my_id) -> void:
	## Somebody who is played on this machine damaged a prop. Breaking it is announced to everyone.
	var k: Vector2i = body.get_meta("props")
	if not prop_body.has(k) or shape >= prop_body[k].list.size(): return
	var e: Array = prop_body[k].list[shape]
	_dent(k, e[0], e[1], dmg, by)

func _dent(k: Vector2i, t: String, i: int, dmg: float, by := Net.my_id) -> void:
	if _thinned(k,t,i): return
	var key := _pk(k, t, i)
	if dead_props.has(key): return
	var hp: float = prop_hp.get(key, PropLib.INFO[t].hp) - dmg
	prop_hp[key] = hp
	if hp <= 0.0: Net.cast_all("prop", [k.x, k.y, t, i, by])

func blast_props(p: Vector3, r: float, dmg: float, by := Net.my_id) -> void:
	for k in prop_body:
		var o: Vector2 = prop_body[k].mid; if absf(o.x - p.x) > 66 + r or absf(o.y - p.z) > 66 + r: continue
		for t in data.props[k]:
			if PropLib.INFO[t].hp == 0: continue
			var src: PackedFloat32Array = data.props[k][t]
			for i in range(0, src.size(), 6):
				var dx := src[i] - p.x; var dz := src[i + 2] - p.z
				if dx * dx + dz * dz < r * r and absf(src[i + 1] - p.y) < r + 4.0: _dent(k, t, i / 6, dmg, by)

func break_prop(cx: int, cz: int, t: String, i: int, by: int) -> void:
	var k := Vector2i(cx, cz)
	if _thinned(k,t,i): return
	var key := _pk(k, t, i)
	if dead_props.has(key) or not data.props.has(k): return
	dead_props[key] = true; if by == Net.my_id: Awards.note("prop")
	var src: PackedFloat32Array = data.props[k][t]
	var o := i * 6
	var pos := Vector3(src[o], src[o + 1], src[o + 2])
	prop_mm[k][t].set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), pos))
	_disable_prop(k,t,i)
	var inf: Dictionary = PropLib.INFO[t]
	if cam_pos.distance_to(pos) < 260.0:
		Fx.debris(pos + Vector3.UP * inf.h * 0.45, inf.get("fx", Color.GRAY), 14, 6.0 + inf.h)
		Sfx.at("break", pos, -4.0)
	if inf.has("boom"): Combat.I.prop_boom(pos + Vector3.UP * 0.6, inf.boom, inf.bd, by)
	if inf.has("water"): Combat.I.add_zone("wet", pos, 4.0, 20.0, 0.0, by)
	if inf.has("loot") and Net.is_host:
		var rolls := {}
		for id in Game.nearby(pos, by): rolls[id] = {"items": [Loot.drink(Enemies.I.rng)], "gold": 8}
		Game.prizes(pos + Vector3.UP, rolls)

func _disable_prop(k: Vector2i, t: String, i: int) -> void:
	if not prop_body.has(k): return
	var l: Array = prop_body[k].list
	for s in l.size():
		if l[s][0] == t and l[s][1] == i:
			PhysicsServer3D.body_set_shape_disabled(prop_body[k].body.get_rid(), s, true)
			break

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
		# Older saves may include a companion that no longer grows here.
		if not data.props.has(k) or not data.props[k].has(s[2]): continue
		var i := int(s[3])
		if i < 0 or i*6 >= data.props[k][s[2]].size(): continue
		if _thinned(k,s[2],i): continue
		dead_props[key] = true
		_disable_prop(k,s[2],i)
		prop_mm[k][s[2]].set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.DOWN * 80))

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
const FOG_BIOME := [Color("ffffff"), Color("d8f0d8"), Color("f0f6ff"), Color("ffe2bc"), Color("cfe08a"), Color("e8fbff"), Color("e4e2f2"), Color("ffe1d4"), Color("ffe3ef"), Color("e8956e"), Color("7f8fe0"), Color("ffffff"), Color("6a5a58"), Color("7fc8e0")]

const FOG_NEAR := {Geo.B.TOXIC: 0.5, Geo.B.GRAVE: 0.42, Geo.B.LAVA: 0.45, Geo.B.VOID: 0.35}

func settle() -> void:
	## The camera has jumped to another country: its weather is there at once instead of blowing in.
	meadow = minf(1.0,springs.blend.sample(cam_pos).dot(Vector3.ONE))
	Weather.I.shade(60.0); fog_tint = FOG_BIOME[biome(cam_pos.x, cam_pos.z, cam_pos.y)]; wetness = 1.0 if Weather.I.look.rain > 0.3 else 0.0

func _process(dt: float) -> void:
	if not dropped: _next.emit()
	if env == null: return
	update_detail(cam_pos)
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
	var weights := springs.blend.sample(cam_pos)
	var strength := minf(1.0,weights.dot(Vector3.ONE))
	if Game.playing and Game.player: pasture.update(self,Game.player.global_position,dt)
	var toxic := sector.weight(self,cam_pos)
	var near_field := strength > 0.0 or meadow > 0.005 or toxic>0.0 or springs.blend.near_field(cam_pos)
	if grass:
		close_grass.visible = near_field
		var zen_bounds: Rect2i = springs.blend.bounds[Geo.B.ZEN]
		zen_far.visible = Geo.where(cam_pos)==0 and zen_bounds.grow(116).has_point(Vector2i(cam_pos.x,cam_pos.z))
	# Even with blades disabled the low flowers must yield to attack markers.
	if near_field: springs.part_grass(dt)
	var tint: Color = FOG_BIOME[bi]
	if bi in BiomeBlend.REGIONS:
		tint = Color.WHITE.lerp(Color("c0e2d7"),weights.y).lerp(Color("c5f2f7"),weights.z)
	fog_tint = fog_tint.lerp(tint, 1.0 - exp(-dt * 0.8))
	var dark := 1.0 - night * (0.78 if L.moon < 0.5 else 0.35)
	top = top.lerp(W.top * dark, L.t); hor = (hor * fog_tint).lerp(W.hor * dark, L.t); sc = sc.lerp(W.suncol, W.sunk)
	var ang := (tod - 0.25) * TAU          # sunrise at 0.25
	var sd := Vector3(cos(ang), sin(ang) * 0.85, 0.42).normalized()
	var ld := sd if sd.y > 0.03 else Vector3(-sd.x, maxf(-sd.y, 0.12) + 0.3, -sd.z).normalized()
	if ld.y < 0.14: ld.y = 0.14; ld = ld.normalized()
	sun.look_at_from_position(ld * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = sc; sun.visible = true; _reach()
	sun.light_energy = lerpf(a[4], b[4], t) * 0.92 * (1.0 - rain * 0.45) * L.sun + W.flash * 1.4
	env.ambient_light_color = (a[5] as Color).lerp(b[5], t)
	env.ambient_light_energy = lerpf(0.46, 0.8, night) + W.flash * 0.9
	env.fog_depth_end = minf(lerpf(860.0, 330.0, FOG_NEAR.get(bi, 0.0)), L.far); env.fog_depth_begin = minf(L.near, env.fog_depth_end * 0.4)
	# Ease the light across the border. Keep actors and spells colourful.
	meadow = lerpf(meadow, strength, 1.0 - exp(-dt*2.5))
	env.adjustment_saturation = lerpf(1.12,0.94,meadow)
	env.adjustment_contrast = lerpf(1.04,0.99,meadow)
	sun.light_energy *= 1.0 - meadow*0.32 - weights.y*0.03
	env.ambient_light_color = env.ambient_light_color.lerp(Color("c1d9eb").lerp(Color("6480a1"),night),meadow*0.64)
	env.ambient_light_energy += meadow*0.055
	env.fog_light_color = hor.lerp(Color("93bdd8").lerp(Color("23335a"),night),meadow*0.65)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(env.fog_depth_end,lerpf(495-weights.y*116.0+weights.z*44.0,320,night)),meadow)
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(env.fog_depth_begin,28.0),meadow)
	# Cool aerial perspective separates the tall trunks across a clearing.
	# Preserve weather with shorter visibility and the near combat plane.
	var forest := weights.y
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(env.fog_depth_begin,10.0),forest)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(env.fog_depth_end,208.0),forest)
	env.fog_depth_curve = lerpf(1.35,0.98,forest)
	env.fog_light_color = env.fog_light_color.lerp(Color("8ccbc9").lerp(Color("1b4259"),night),forest*0.78)
	# Salt haze gives the farther headlands a blue silhouette. The first
	# few metres stay clear for combat, and storm visibility still wins.
	var coast := weights.z
	var clear: float = coast*(1.0-L.t)*(1.0-night)*smoothstep(0.04,0.58,sd.y)
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(env.fog_depth_begin,15.0),coast)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(env.fog_depth_end,343.0),coast)
	env.fog_depth_curve = lerpf(env.fog_depth_curve,1.07,coast)
	env.fog_light_color = env.fog_light_color.lerp(Color("93d6e5"),clear*0.79)
	env.ambient_light_color = env.ambient_light_color.lerp(Color("96c5e6"),clear*0.64)
	env.ambient_light_energy += 0.062*clear
	sun.light_color = sun.light_color.lerp(Color("ffefd3"),clear*0.35)
	top = top.lerp(Color("267fc8").lerp(Color("27baca"),weights.z),meadow*(1.0-night)*(1.0-L.t)*0.38)
	# Cool distance between the blossom canopies and the lavender hills.
	var zen := minf(weights.x,springs.blend.sample_zen(cam_pos))
	var desert := highway.weight(springs.highway,cam_pos)
	var wastes := springs.blend.sample_wastes(cam_pos)
	_grass_shape(zen>(0.015 if soft_grass else 0.05),desert>(0.12 if dry_grass else 0.25),
			wastes>(0.18 if moss_grass else 0.34))
	var sky_light: float = zen*(1.0-L.t)
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(env.fog_depth_begin,16.0),zen)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(env.fog_depth_end,335.0),zen)
	env.fog_depth_curve = lerpf(env.fog_depth_curve,1.08,zen)
	env.fog_light_color = env.fog_light_color.lerp(Color("b5c5dd").lerp(Color("3c3d64"),night),sky_light*0.79)
	env.ambient_light_color = env.ambient_light_color.lerp(Color("c7dcea").lerp(Color("9295bf"),night),sky_light*0.63)
	env.ambient_light_energy += 0.036*sky_light
	sky_mat.set_shader_parameter("zen",zen)
	var arid := minf(1.0,wastes+desert)
	# Cool skylight in the cuts, warm airborne sand beyond. Keep storm fog.
	var haze: float = arid*(1.0-L.t)
	var dusk := 1.0-smoothstep(0.02,0.69,sd.y)
	mesas.wind(haze)
	var peach := Color("e8c9bb").lerp(Color("dc9383"),dusk).lerp(Color("645578"),night)
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(env.fog_depth_begin,14.0),arid)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(env.fog_depth_end,437.0),arid)
	env.fog_depth_curve = lerpf(env.fog_depth_curve,0.88,arid)
	env.fog_light_color = env.fog_light_color.lerp(peach,haze*0.94)
	sun.light_color = sun.light_color.lerp(Color("ffe3c6"),haze*0.44*(1.0-night))
	sun.light_energy *= 1.0-arid*0.24
	env.ambient_light_energy += 0.106*haze
	env.ambient_light_color = env.ambient_light_color.lerp(Color("b1c0e4").lerp(Color("9590c1"),night),haze*0.81)
	sky_mat.set_shader_parameter("arid",arid)
	var dust_light: float = desert*(1.0-L.t)*(1.0-night)
	sky_mat.set_shader_parameter("route_dust",desert)
	# Warm crests against a blue skylight. Keep distant silhouettes
	# separate from the sunlit approaches even when looking into the west.
	sun.light_energy *= 1.0-0.049*dust_light
	env.ambient_light_energy -= 0.082*dust_light
	env.ambient_light_color = env.ambient_light_color.lerp(Color("afb7eb"),dust_light*0.83)
	env.fog_light_color = env.fog_light_color.lerp(Color("b4c8df").lerp(Color("e99585"),dusk),dust_light*0.87)
	env.fog_depth_curve = lerpf(env.fog_depth_curve,0.91,dust_light)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(318.0,env.fog_depth_end),desert)
	top = top.lerp(Color("4098d4"),dust_light*0.72)
	env.adjustment_saturation = lerpf(env.adjustment_saturation,0.89,arid)
	# Mute the red basin as a whole. The shared road palette stays unchanged.
	env.adjustment_saturation *= 1.0-0.16*wastes
	env.adjustment_contrast = lerpf(env.adjustment_contrast,0.98,arid)
	# Clear days over the rust basin have cool reflected light below the
	# shelves. Leave storm, dusk and the neighbouring highway on their own ramps.
	var basin_day: float = wastes*(1.0-L.t)*(1.0-night)*(1.0-dusk)
	env.fog_light_color = env.fog_light_color.lerp(Color("b2d8d3"),basin_day*0.85)
	env.fog_depth_curve = lerpf(env.fog_depth_curve,1.095,basin_day)
	env.ambient_light_energy -= 0.058*basin_day
	env.ambient_light_color = env.ambient_light_color.lerp(Color("a9c0d2"),0.64*basin_day)
	sky_mat.set_shader_parameter("basin_day",basin_day)
	# Sunlight filters through a low sulphur inversion. Keep the foreground
	# clear for combat and let the weather take over during an acid storm.
	var sulphur_light: float = toxic*(1.0-L.t)
	var smog := Color("d8db8d").lerp(Color("e1ae58"),dusk*0.73).lerp(Color("536339"),night)
	env.fog_depth_begin = lerpf(env.fog_depth_begin,minf(11.0,env.fog_depth_begin),toxic)
	env.fog_depth_end = lerpf(env.fog_depth_end,minf(254.0,env.fog_depth_end),toxic)
	env.fog_depth_curve = lerpf(env.fog_depth_curve,1.035,toxic)
	env.fog_light_color = env.fog_light_color.lerp(smog,sulphur_light)
	env.ambient_light_color = env.ambient_light_color.lerp(Color("b3c7ae").lerp(Color("72857b"),night),sulphur_light)
	env.ambient_light_energy += 0.064*sulphur_light
	env.adjustment_saturation = lerpf(env.adjustment_saturation,0.941,toxic)
	env.adjustment_contrast = lerpf(env.adjustment_contrast,1.012,toxic)
	sun.light_color = sun.light_color.lerp(Color("fff1c1").lerp(Color("c5f0af"),night),sulphur_light*(0.8-0.32*dusk))
	sun.light_energy *= 1.0-0.26*sulphur_light
	sky_mat.set_shader_parameter("sulphur",toxic)
	sky_mat.set_shader_parameter("habitats", Vector2(weights.y,weights.z))
	sky_mat.set_shader_parameter("marine_haze",env.fog_light_color)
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
		Geo.B.GRAVE: rate = 12.0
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
	elif b == Geo.B.GRAVE:
		# A handful of glints run low across the ground, beneath the skyline.
		var p := c+Vector3(randf_range(-23,17),0,randf_range(-20,20))
		p.y = maxf(ground(p.x,p.z),0.0)+randf_range(0.34,2.9)
		var dust := Color(1.0,0.77,0.52,0.48).lerp(Color(0.42,0.88,0.90,0.6),night)
		Fx.air(p,Vector3(randf_range(2.2,4.1),0.14,1.13),dust,3.4,0.043,0.013)
	elif b == Geo.B.LAVA: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(-4, 4), randf_range(-20, 20)), Vector3(randf_range(-0.8, 1.4), randf_range(1.2, 3.0), randf_range(-0.8, 0.8)), Color(1.0, randf_range(0.35, 0.7), 0.12, 1.0), 2.6, 0.08, 0.02)      # embers
	elif b == Geo.B.VOID: Fx.air(c + Vector3(roundf(randf_range(-18, 18)), randf_range(-4, 4), roundf(randf_range(-18, 18))), Vector3(0, randf_range(1.0, 4.0), 0), Color("3dd8f5") if randf() < 0.7 else Color("ff3d9a"), 2.2, 0.09, 0.09)      # loose bits
	elif b == Geo.B.DESERT:
		var p := c+Vector3(randf_range(-20,20),0,randf_range(-20,20))
		p.y = ground(p.x,p.z)+randf_range(0.08,1.13)
		Fx.air(p,Vector3(5,0.12,1.5),Color(0.9,0.61,0.43,0.14),2.3,0.26,0.82,0.0,1.72)
	else: Fx.air(c + Vector3(randf_range(-18, 18), randf_range(-3, 3), randf_range(-18, 18)), Vector3(randf_range(-0.8, 0.8), randf_range(-0.1, 0.5), randf_range(-0.8, 0.8)), Color(1.0, 0.92, 0.35, 1.0), 3.0, 0.10, 0.04)

func _reach() -> void:
	## How far away the sun still casts shadows. In the cave it is black, so there is no need to draw them.
	if _quality.is_empty(): return
	var d: float = [0.0, 90.0, 140.0][_quality[0]] * (0.01 if Realms.I.here == 2 and cam_pos.y < Geo.CAVE_Y else 1.0)
	if not is_equal_approx(sun.directional_shadow_max_distance, d): sun.directional_shadow_max_distance = d

func set_quality(shade: int, glow: bool, far: int) -> void:
	## Each from 0 to 2: how far shadows reach, and how much grows and how far away it can be seen.
	_quality = [shade, glow, far]; sun.shadow_enabled = shade > 0
	_reach()
	env.glow_enabled = glow
	if tufts != far: tufts = far; _make_grass([0, 6000, 12000][far])
	var distance_scale: float = [0.55,0.8,1.0][far]
	var canopy_scale := lerpf(0.46,1.0,distance_scale)
	for mat: ShaderMaterial in [prop_mat,grove_mat,brush_mat,blossom_mat,sector.mat]:
		mat.set_shader_parameter("detail_scale",distance_scale)
		mat.set_shader_parameter("canopy_scale",canopy_scale)
	for key in lod_groups:
		for cell in lod_groups[key].cells:
			cell.end = float(cell.full.get_meta("blend_end"))*canopy_scale
	lod_eye = Vector3.INF
	update_detail(cam_pos)
	for e in ranges:
		e[0].visibility_range_end = e[1]*distance_scale+e[2]
	for e in prop_nodes:
		e[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade == 2 or e[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # bushes and bins are not worth a second draw
