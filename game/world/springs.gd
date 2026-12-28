class_name Springs
## A local surface pass, after loading either kind of world. All distances in metres.
## The same texture drives the trails on the map, the turf, grass coverage and planting.
var origin := Vector2i(-512, 0)
var size_m := Vector2i(1024, 800)
const STEP := 2
const CENTER := Vector2(1,1)
const TYPES := ["oak", "birch", "rock", "bush", "pine", "palm"]
var region := Geo.B.PLAINS
var neighbours: Array[Springs] = []
var wastes: Springs
var highway: Springs
var zen: Springs
var pads: ImageTexture
var blend: BiomeBlend
var arena: Dictionary
const STOPS := ["camp", "station", "shop", "gacha", "arcade", "blood", "chest", "pad", "beacon"]
var field: Image
var texture: ImageTexture
var stops: Array[Dictionary] = []
var paths: Array[PackedVector2Array] = []
var rng := RandomNumberGenerator.new()
var density := FastNoiseLite.new()
var world: World
var flowers := {}
var gravel := {}
var rock_shade := {}
var headlands := {}
var details := {"fern": {}, "reed": {}, "bells": {}, "ledge": {}, "flowers": {}, "shrub": {}, "clover": {}, "daisy": {}}
var trail_edges: Dictionary = {}
var buoys := {}

# One texel per metre. All grass layers can bend around crowds with one lookup.
const TRACK_SIZE := 64
var tracks := Image.create_empty(TRACK_SIZE,TRACK_SIZE,false,Image.FORMAT_RG8)
var track_map := ImageTexture.create_from_image(tracks)
var track_tick := 0.0
var last_step := Vector3.INF

func build(w: World) -> void:
	blend = BiomeBlend.new()
	blend.build(w)
	_build_region(w)
	for b in [Geo.B.FOREST,Geo.B.ISLAND,Geo.B.GRAVE,Geo.B.ZEN,Geo.B.DESERT]:
		var area := Springs.new()
		area.region = b
		area.blend = blend
		var rect: Rect2i = blend.bounds[b]
		area.origin = rect.position
		area.size_m = rect.size
		area._build_region(w)
		if b == Geo.B.ZEN: zen = area
		if b == Geo.B.GRAVE: wastes = area
		elif b == Geo.B.DESERT: highway = area
		else: neighbours.append(area)

func bind(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("regions",blend.texture)
	mat.set_shader_parameter("springs",texture)
	mat.set_shader_parameter("waste_field",wastes.texture)
	mat.set_shader_parameter("waste_origin",Vector2(wastes.origin))
	mat.set_shader_parameter("route_field",highway.texture)
	mat.set_shader_parameter("route_origin",Vector2(highway.origin))
	mat.set_shader_parameter("zen_pads",zen.pads)
	for area in neighbours:
		var name: String = {Geo.B.FOREST:"forest",Geo.B.ISLAND:"coast",Geo.B.ZEN:"zen"}[area.region]
		mat.set_shader_parameter(name+"_field",area.texture)
		mat.set_shader_parameter(name+"_origin",Vector2(area.origin))

func _build_region(w: World) -> void:
	world = w
	arena = Geo.arena_in(region)
	rng.seed = 73001 + Geo.map + 103 * region
	density.seed = 57 + Geo.map + 113 * region
	density.frequency = 0.020 if region == Geo.B.FOREST else 0.029
	density.fractal_octaves = 2
	for d in w.data.poi:
		if d.t in STOPS and w.biome(d.p.x, d.p.z, d.p.y) == region:
			stops.append(d)
	var trails: Array = world.once("trails%d" % region,func() -> Array:
		_routes()
		return [field.save_webp_to_buffer(false) if World.notes is Dictionary else null,paths,trail_edges,buoys])
	if field == null:
		field = Image.new()
		field.load_webp_from_buffer(trails[0])
		field.convert(Image.FORMAT_RGBA8)
		paths.assign(trails[1])
		trail_edges = trails[2]
		buoys = trails[3]
	if region == Geo.B.ZEN:
		blend.zen_field = field
		ZenMeadow.new().plant(self)
		texture = ZenDrifts.bake(self)
		return
	# Dry basins share the trail network and encounter masks. Their rock
	# shelves and scrub use a separate planting pass after terrain refinement.
	if region in [Geo.B.GRAVE,Geo.B.DESERT]:
		texture = ImageTexture.create_from_image(field)
		return
	_plant()
	if region == Geo.B.FOREST: _veterans()
	elif region == Geo.B.ISLAND: _palm_groves()
	_dress()
	# Append after trail rocks, preserving every index in existing saves.
	if region == Geo.B.ISLAND: _headlands()
	_skirts()
	if region==Geo.B.ISLAND:
		_coastal_yards()
		_strandline()
	texture = DuneCover.new().paint(self) if region==Geo.B.ISLAND else ImageTexture.create_from_image(field)

func part_grass(dt: float) -> void:
	track_tick -= dt
	if track_tick > 0.0 or not Enemies.I: return
	# The velvet pile lifts in a short wake. Reset on jumps between zones
	# so the ground never receives a sweep across a teleport.
	if Game.player:
		var foot_pos: Vector3 = Game.player.global_position
		if last_step.distance_squared_to(foot_pos)>6.25:
			last_step = foot_pos
		else:
			last_step = last_step.lerp(foot_pos,1.0-exp(-7.0*(0.05-track_tick)))
	track_tick = 0.05
	var track_origin := Vector2(world.cam_pos.x,world.cam_pos.z).floor() - Vector2.ONE * (TRACK_SIZE * 0.5)
	tracks.fill(Color.BLACK)
	if world.pasture.active:
		for g in world.pasture.herd:
			if not g.animal or not g.animal.visible or g.animal.mode==ZenAlpaca.AIR: continue
			var foot := Vector2(g.animal.position.x,g.animal.position.z)-track_origin-Vector2.ONE*0.5
			if Rect2(0,0,TRACK_SIZE,TRACK_SIZE).has_point(foot): _mark_cover(foot,0,0.53)
	for e: Enemy in Enemies.I.units:
		if e.dead or e.flying: continue
		var p := Vector2(e.position.x,e.position.z) - track_origin - Vector2.ONE * 0.5
		if not Rect2(0,0,TRACK_SIZE,TRACK_SIZE).has_point(p): continue
		# The desert has its own vegetation map. Keep its original actor
		# colours, and part only the cover in front of visible enemies.
		if not e.spring_contrast:
			if world.highway.weight(highway,e.position)<0.05: continue
			if e.is_dummy() or e.type=="fake" or (not e.woken and e.def.has("ambush")): continue
		if absf(e.position.y - world.ground(e.position.x,e.position.z)) > 1.6: continue
		_mark_cover(p,0,1.0)
		# A taller bush can hide an enemy several metres behind it. Mark
		# only the obstructing part of the sight line in a separate channel
		# so the grass between the player and the enemy stays tall.
		var to_eye: Vector3 = world.cam_pos - (e.position + Vector3.UP)
		var span := Vector2(to_eye.x,to_eye.z).length()
		for i in range(2,mini(17,floori(span)),2):
			var q: Vector3 = e.position + Vector3.UP + to_eye*(i/span)
			if q.y-world.ground(q.x,q.z) > 3.0: continue
			var f := (1.0-smoothstep(12.0,17.0,i))*smoothstep(0.0,2.0,span-i)
			_mark_cover(Vector2(q.x,q.z)-track_origin-Vector2.ONE*0.5,1,f)
	# Keep grass high during exploration. Only flatten it under active damage
	# zones and projected attacks, using their actual positions and radii.
	if Combat.I:
		for zone in Combat.I.zones:
			if absf(zone.pos.y-world.ground(zone.pos.x,zone.pos.z)) < 2.0:
				_clear_disc(Vector2(zone.pos.x,zone.pos.z)-track_origin,zone.r)
		for t in Combat.I.teles:
			if t.get("free",false) or absf(t.pos.y-world.ground(t.pos.x,t.pos.z)) > 2.0: continue
			var start := Vector2(t.pos.x,t.pos.z)-track_origin
			if t.has("len"):
				var delta: Vector2 = Vector2(t.dir.x,t.dir.z)*t.len
				var n := maxi(1,ceili(delta.length()/maxf(t.w,1.0)))
				for i in n+1: _clear_disc(start+delta*float(i)/n,t.w)
			else: _clear_disc(start,t.node.scale.x)
	track_map.update(tracks)
	world.brush_mat.set_shader_parameter("track_origin",track_origin)
	if not world.grass: return
	for patch in [world.grass,world.close_grass,world.mid_grass,world.short_grass]:
		patch.material_override.set_shader_parameter("track_origin",track_origin)
		if last_step.is_finite(): patch.material_override.set_shader_parameter("last_step",last_step)

func _mark_cover(p: Vector2, channel: int, strength: float) -> void:
	var centre := Vector2i(p.round())
	for y in range(maxi(0,centre.y-2),mini(TRACK_SIZE,centre.y+3)):
		for x in range(maxi(0,centre.x-2),mini(TRACK_SIZE,centre.x+3)):
			var f := strength*(1.0-smoothstep(0.6,2.4,p.distance_to(Vector2(x,y))))
			var c := tracks.get_pixel(x,y)
			if f > c[channel]:
				c[channel] = f
				tracks.set_pixel(x,y,c)

func _clear_disc(p: Vector2, radius: float) -> void:
	# Rasterize by scanline, with a small margin for the bent tips.
	var r := radius+0.92
	if p.x < -r or p.x > TRACK_SIZE+r: return
	for y in range(maxi(0,floori(p.y-r)),mini(TRACK_SIZE,ceili(p.y+r))):
		var dy := y+0.5-p.y
		var dx := sqrt(maxf(0.0,r*r-dy*dy))
		var first := maxi(0,ceili(p.x-dx-0.5))
		var end := mini(TRACK_SIZE,floori(p.x+dx-0.5)+1)
		if end > first: tracks.fill_rect(Rect2i(first,y,end-first,1),Color.WHITE)

func _routes() -> void:
	# R blends the region boundary, G is the path profile, B is canopy shade,
	# A keeps the centres of encounters and interactions free of tall grass.
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, size_m.x / STEP, size_m.y / STEP)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	# Most of the square is another region or too steep, so open what can be walked.
	grid.fill_solid_region(grid.region)
	var side := grid.region.size
	var marks := PackedByteArray()
	marks.resize(side.x*side.y*4)
	var steep := 4.35 if region in [Geo.B.ISLAND,Geo.B.GRAVE,Geo.B.DESERT] else 3.8
	for j in side.y:
		var z := float(origin.y+j*STEP+1)
		for i in side.x:
			var x := float(origin.x+i*STEP+1)
			var inside := world.biome(x,z) == region
			if not inside and region not in [Geo.B.GRAVE,Geo.B.DESERT]: continue
			var k := Vector2i(i,j)
			var p := Vector2(x,z)
			if inside: marks[4*(j*side.x+i)] = 255
			# A shuffled basin can have an isolated camp on the other side of
			# a shallow saddle. Allow a short detour along the blended fringe.
			elif region==Geo.B.DESERT and Geo.map!=0:
				# A canyon rim can cut a spur off from town. Permit a short
				# detour through the lower-level side of the pass.
				var fringe := false
				if Geo.LEVEL[world.biome(p.x,p.y)]<=Geo.LEVEL[region] and not world.lava(p.x,p.y):
					for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
						var near: Vector2 = p+dir*23.0
						if world.biome(near.x,near.y)==region:
							fringe = true
							break
				if not fringe: continue
			elif region!=Geo.B.GRAVE or blend.sample_wastes(Vector3(p.x,0,p.y))<0.09: continue
			var h := world.ground(x,z)
			# Swimming is only a fallback for outlying islets. Stay away
			# from the whirlpool and keep the landing on a gentle slope.
			if region == Geo.B.ISLAND and h < 0.65 and not Geo.deep(p.x,p.y):
				grid.set_point_solid(k,false)
				grid.set_point_weight_scale(k,22.0)
				continue
			if h < 0.65 or world.blocked(x,z): continue
			var grade := maxf(absf(world.ground(x+2,z)-world.ground(x-2,z)), absf(world.ground(x,z+2)-world.ground(x,z-2)))
			if grade > steep: continue
			var road := world.data.road(x,z)
			grid.set_point_solid(k,false)
			grid.set_point_weight_scale(k, 16.0 if not inside else 1.0 if road < 4.5 else 3.2 + grade * grade + 0.55 * density.get_noise_2dv(p))
	# A camp's three tents are physical props, outside the building grid.
	for k in world.data.props:
		if not world.data.props[k].has("tent") or Realms.layer(k) != 0: continue
		var tents: PackedFloat32Array = world.data.props[k].tent
		for i in range(0,tents.size(),6):
			var p := Vector2(tents[i],tents[i+2])
			if world.biome(p.x,p.y) != region: continue
			var cell := _cell(p)
			for x in range(-2,3):
				for y in range(-2,3):
					var q := cell + Vector2i(x,y)
					if p.distance_to(Vector2(origin+q*STEP)+CENTER) < 3.4: grid.set_point_solid(q)
	var mask := Image.create_from_data(side.x,side.y,false,Image.FORMAT_RGBA8,marks)
	mask.resize(size_m.x / 12, size_m.y / 12, Image.INTERPOLATE_BILINEAR)
	mask.resize(size_m.x, size_m.y, Image.INTERPOLATE_BILINEAR)
	field = mask
	var home := _cell(Geo.town(region).p)
	# Walk back to town from each destination. Prefer already used stretches.
	for stop in stops:
		var p := Vector2(stop.p.x,stop.p.z)
		if stop.t == "shop": p += Vector2(0,8).rotated(-stop.yaw)
		var camp: bool = stop.t == "camp"
		_stamp(p, 12.5 if camp else 4.5, 3)
		if camp: _stamp(p, 8.0, 1, 0.79)
		var start := _cell(p)
		if grid.is_point_solid(start):
			var best := INF
			var initial := start
			for x in range(-3,4):
				for y in range(-3,4):
					var near := initial + Vector2i(x,y)
					var dist := p.distance_to(Vector2(origin + near * STEP) + CENTER)
					if dist < best and not grid.is_point_solid(near):
						start = near; best = dist
		var route := grid.get_id_path(start,home)
		if route.is_empty() and region==Geo.B.DESERT and Geo.map!=0:
			route = _desert_pass(grid,start,home)
		if route.is_empty():
			push_warning("No trail in %s to %s %s" % [Geo.BIOME_NAME[region],stop.t,p])
			continue
		var line := PackedVector2Array([p])
		for k in route:
			var q := Vector2(origin + k * STEP) + CENTER
			if region == Geo.B.ISLAND and world.ground(q.x,q.y) < 0.65:
				grid.set_point_weight_scale(k,15.0)
				if world.ground(q.x,q.y) < -0.7: _buoy(q)
			elif Extras.road(world.data,q) < 4.5: grid.set_point_weight_scale(k,1.0)
			else: grid.set_point_weight_scale(k,1.18)
			if line[-1].distance_to(q) > 0.5:
				if line.size() % 6 == 0 and not trail_edges.has(k) and Extras.road(world.data,q) > 10:
					trail_edges[k] = (q-line[-1]).normalized().orthogonal()
				line.append(q)
		paths.append(line)
		# Round bends, including the join to other paths. The painted lane hides
		# the part under the existing paved network.
		var prev := p
		for i in range(1,line.size()):
			var end := line[i] if i == line.size()-1 else line[i].lerp(line[i+1],0.5)
			if Extras.road(world.data,prev) > 1.5 or Extras.road(world.data,end) > 1.5:
				var steps := ceili(prev.distance_to(end))
				for j in steps:
					var q := prev.bezier_interpolate(line[i],line[i],end,float(j)/steps)
					if region != Geo.B.ISLAND or world.ground(q.x,q.y) > 0.1:
						_stamp(q, 3.45 + 0.78 * density.get_noise_2dv(q), 1)
			prev = end

# On a narrow rim the cross-slope can close every cell even though a
# contour path is dry and walkable. Check the rise along each 2 m step
# instead. Keep the normal grid intact and rejoin it at the first exit
# that actually reaches town, without opening a shortcut across the cliff.
func _desert_pass(grid: AStarGrid2D, start: Vector2i, home: Vector2i) -> Array[Vector2i]:
	var queue: Array[Vector2i] = [start]
	var back := {start:start}
	var i := 0
	var rise := STEP*tan(deg_to_rad(52.0)) # Player.floor_max_angle
	var steps := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,
			Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]
	while i<queue.size() and i<4096:
		var a := queue[i]
		i += 1
		var p := Vector2(origin+a*STEP)+CENTER
		var h := world.ground(p.x,p.y)
		for dir: Vector2i in steps:
			var b: Vector2i = a+dir
			if back.has(b) or not grid.region.has_point(b): continue
			var q := Vector2(origin+b*STEP)+CENTER
			var y := world.ground(q.x,q.y)
			if y<0.65 or world.blocked(q.x,q.y) or world.biome(q.x,q.y)!=region: continue
			var limit := rise
			if a.x!=b.x and a.y!=b.y:
				if world.blocked(p.x,q.y) or world.blocked(q.x,p.y): continue
				if minf(world.ground(p.x,q.y),world.ground(q.x,p.y))<0.65: continue
				limit *= sqrt(2.0)
			if absf(y-h)>limit: continue
			var mid := (p+q)*0.5
			var bed := world.ground(mid.x,mid.y)
			if bed<0.65 or maxf(absf(y-bed),absf(h-bed))>limit: continue
			back[b] = a
			queue.append(b)
			if not grid.is_point_solid(a) or grid.is_point_solid(b): continue
			var route := grid.get_id_path(b,home)
			if route.is_empty(): continue
			var prefix: Array[Vector2i] = [a]
			while prefix[-1]!=start: prefix.append(back[prefix[-1]])
			prefix.reverse()
			prefix.append_array(route)
			return prefix
	return []

func _buoy(p: Vector2) -> void:
	var key := Vector2i((p/13.0).floor())
	for dx in range(-1,2):
		for dz in range(-1,2):
			var other := key+Vector2i(dx,dz)
			if buoys.has(other) and p.distance_squared_to(buoys[other]) < 100.0: return
	buoys[key] = p

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - Vector2(origin) - CENTER) / STEP).round())

func _stamp(p: Vector2, radius: float, channel: int, strength := 1.0, loose_rock := false) -> void:
	var center := p - Vector2(origin) - Vector2(0.5,0.5)
	var r := ceili(radius)
	for j in range(maxi(0,int(center.y)-r),mini(size_m.y,int(center.y)+r+1)):
		for i in range(maxi(0,int(center.x)-r),mini(size_m.x,int(center.x)+r+1)):
			var f := 1.0 - center.distance_squared_to(Vector2(i,j)) / (radius * radius)
			if f <= 0.0: continue
			var c := field.get_pixel(i,j)
			# Preserve non-rock shade while the saved rock slots are provisional.
			if loose_rock:
				if not rock_shade.has(Vector2i(i,j)): rock_shade[Vector2i(i,j)] = c.b
			elif channel==2 and rock_shade.has(Vector2i(i,j)):
				rock_shade[Vector2i(i,j)] = maxf(rock_shade[Vector2i(i,j)],strength*f)
			if strength * f > c[channel]:
				c[channel] = strength * f
				field.set_pixel(i,j,c)

# Exposed sea cliffs have no soil to anchor clumps or low outcrops.
func _cliff(p: Vector2) -> bool:
	var x := world.ground(p.x+1,p.y)-world.ground(p.x-1,p.y)
	var z := world.ground(p.x,p.y+1)-world.ground(p.x,p.y-1)
	return x*x+z*z > 2.56

func _free(p: Vector2, tree: bool, shore := false) -> bool:
	var uv := Vector2i((p - Vector2(origin)).floor())
	if uv.x<0 or uv.y<0 or uv.x>=size_m.x or uv.y>=size_m.y: return false
	var c := field.get_pixelv(uv)
	if c.r < 0.55 or c.g > 0.02 or c.a > 0.02 or c.b > (0.44 if tree else 0.94): return false
	if world.data.road(p.x,p.y) < (9.5 if tree else 7.3) or world.ground(p.x,p.y) < (0.12 if shore else 0.95): return false
	if world.blocked(p.x,p.y) or world.biome(p.x,p.y) != region: return false
	if region == Geo.B.ISLAND and _cliff(p): return false
	if tree:
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if world.blocked(p.x+dir.x*3.0,p.y+dir.y*3.0): return false
	if p.distance_to(arena.p) < arena.r + 6.0: return false
	return true

# Keep neighbouring crowns in families. Each stand has one tall tree,
# a smaller pair on its flank and, sometimes, a tail of young trees.
# Only move existing props within their original cell and keep their IDs.
const TREE_GRID := 14.0
var trunks := {}
var stands: Array[Vector3] = [] # centre x, z and the long axis of the stand

func _spacing(p: Vector2) -> float:
	var k := Vector2i((p/TREE_GRID).floor())
	var nearest := TREE_GRID*TREE_GRID
	for z in range(k.y-1,k.y+2):
		for x in range(k.x-1,k.x+2):
			for q: Vector2 in trunks.get(Vector2i(x,z),[]):
				nearest = minf(nearest,p.distance_squared_to(q))
	return sqrt(nearest)

func _forest_trees(cell: Vector2i, src: PackedFloat32Array) -> void:
	var corner := Realms.corner(cell)
	var leader := Vector2.ZERO
	var angle := 0.0
	var scale := 1.0
	var family := 0.0
	var size := 0
	var rank := 0
	for i in range(0,src.size(),6):
		var p := Vector2(src[i],src[i+2])
		if world.biome(p.x,p.y) != region: continue
		var member := false
		if rank < size:
			# Fan out asymmetrically. A stand must not jump a trail or straddle a stream.
			for trial in 10:
				var a: float = angle + [0.0,0.0,2.33,-1.14,3.89,1.12][rank] + rng.randf_range(-0.45,0.45)
				var q := leader + Vector2.from_angle(a)*rng.randf_range(6.9,11.8)
				if Realms.cell(0,q.x,q.y) != cell or not _free(q,true) or _spacing(q)<5.6: continue
				var mid := leader.lerp(q,0.5)
				if field.get_pixelv(Vector2i(mid-Vector2(origin))).g>0.02 or world.ground(mid.x,mid.y)<0.95: continue
				p = q
				member = true
				break
		if not member:
			# Broad low-frequency pockets stay open between stands. In a
			# cramped cell prefer a little extra space to another tall crown.
			var best := -INF
			var gap := _spacing(p)
			for trial in 18:
				var q := p if trial==0 else corner+Vector2(rng.randf(),rng.randf())*Geo.CELL
				if not _free(q,true): continue
				var distance := _spacing(q)
				var score := density.get_noise_2dv(q*0.64) + 0.14*distance
				if score <= best: continue
				best = score
				p = q
				gap = distance
			leader = p
			angle = rng.randf()*TAU
			family = src[i+5]
			size = rng.randi_range(3,6)
			rank = 0
			scale = rng.randf_range(1.74,2.24)*lerpf(0.56,1.0,smoothstep(5.0,12.0,gap))
			if gap>9.0: stands.append(Vector3(p.x,p.y,angle))
		var s := scale
		if member:
			s = maxf(0.80,scale*(0.76 if rank==1 else rng.randf_range(0.40,0.66)))
			if rank<=2 or rng.randf()<0.69: src[i+5] = family
		src[i] = p.x
		src[i+1] = world.ground(p.x,p.y)-0.14
		src[i+2] = p.y
		src[i+4] = s
		var key := Vector2i((p/TREE_GRID).floor())
		if not trunks.has(key): trunks[key] = []
		trunks[key].append(p)
		_stamp(p,3.2*s,2,0.85)
		rank += 1

func _plant() -> void:
	# Keep the same prop keys and indices for saved worlds and networked destruction.
	# Move the solitary plants within their original streaming cell into shared groves.
	var edges := {}
	for cell in trail_edges:
		var center := Vector2(origin + cell * STEP) + CENTER
		var normal: Vector2 = trail_edges[cell]
		for sign_x in [-1,1]:
			var q: Vector2 = center + normal * 6.4 * sign_x
			var key := Realms.cell(0,q.x,q.y)
			if not edges.has(key): edges[key] = []
			edges[key].append(q)
			if rng.randf() < 0.57: _stones(center+normal*3.8*sign_x,normal)
	for k in world.data.props:
		if Realms.layer(k) != 0: continue
		var corner := Realms.corner(k)
		if not Rect2(Vector2(origin),Vector2(size_m)).intersects(Rect2(corner,Vector2.ONE*Geo.CELL)): continue
		var by_type: Dictionary = world.data.props[k]
		if region == Geo.B.FOREST:
			for t in ["pine","oak","birch"]:
				if by_type.has(t): _forest_trees(k,by_type[t])
		for t in TYPES:
			if not by_type.has(t): continue
			if region == Geo.B.FOREST and t in ["pine","oak","birch"]: continue
			var src: PackedFloat32Array = by_type[t]
			var tree: bool = t in ["oak","birch","pine","palm"]
			var rock: bool = t == "rock"
			var original := src.size()
			for i in range(0,original,6):
				var p := Vector2(src[i],src[i+2])
				if world.biome(p.x,p.y) != region: continue
				# Five palms mark the perimeter of each existing beach camp.
				if t == "palm" and field.get_pixelv(Vector2i(p-Vector2(origin))).a > 0.02: continue
				var best := -INF
				for trial in (9 if region == Geo.B.FOREST else 14):
					var q := p if trial == 0 else corner + Vector2(rng.randf_range(3,125),rng.randf_range(3,125))
					if trial > 8 and edges.has(k) and (rock or t == "bush"):
						q = edges[k][rng.randi()%edges[k].size()]
					if not _free(q,tree or rock): continue
					var score := density.get_noise_2dv(q)
					if rock: score = 0.5 * score + 0.4 * density.get_noise_2dv(q + Vector2(76,21)) + (0.5 if trial > 8 and edges.has(k) else 0.0)
					if score > best: best = score; p = q
				var scale := rng.randf_range(0.85,1.65) if tree else rng.randf_range(0.65,1.35)
				if rock: scale = rng.randf_range(1.15,2.35)
				elif t == "palm": scale = rng.randf_range(0.76,1.67)
				src[i] = p.x; src[i+1] = world.ground(p.x,p.y)-0.14; src[i+2] = p.y; src[i+4] = scale
				var shade_radius := (3.2 if region == Geo.B.FOREST else 4.5) if tree else 2.1
				_stamp(p, shade_radius*scale,2,0.85,rock)
				# Small companions around a stronger silhouette, with gaps between groups.
				var n := rng.randi_range(1,3) if not tree else int(best > 0.28 and t in ["oak","palm"])
				for j in n:
					var q := p + Vector2.from_angle(rng.randf()*TAU) * scale * (4.2 if tree else 1.6)
					if Realms.cell(0,q.x,q.y) != k or not _free(q,tree): continue
					var s := scale * rng.randf_range(0.36,0.72)
					src.append_array([q.x, world.ground(q.x,q.y)-0.1, q.y, rng.randf()*TAU, s, rng.randf()])
					_stamp(q, (4.0 if tree else 2.0)*s,2,0.7,rock)
			by_type[t] = src
		# Understorey in the groves and small drifts of seed heads on their margins.
		for i in (47 if region == Geo.B.ISLAND else 95):
			var p := corner + Vector2(rng.randf(),rng.randf())*Geo.CELL
			if not _free(p,false): continue
			var c := field.get_pixelv(Vector2i((p-Vector2(origin)).floor()))
			if c.b < 0.08 and density.get_noise_2dv(p) < 0.08 and i > 14: continue
			var s := rng.randf_range(0.68,1.32)
			var xf := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),Vector3(p.x,world.ground(p.x,p.y)-0.06,p.y))
			if not flowers.has(k): flowers[k] = []
			flowers[k].append(xf)


# A mature palm shelters a few smaller palms and broad-leafed plants.
# Grow on the landward flank and let the fronds lean out towards the sea.
func _palm_groves() -> void:
	rng.seed = 9216+Geo.map
	for cell in world.data.props:
		if Realms.layer(cell)!=0 or not world.data.props[cell].has("palm"): continue
		var src: PackedFloat32Array = world.data.props[cell].palm
		for i in range(0,src.size(),6):
			var p := Vector2(src[i],src[i+2])
			if world.biome(p.x,p.y)!=region: continue
			var grade := Vector2(world.ground(p.x-6,p.y)-world.ground(p.x+6,p.y),
				world.ground(p.x,p.y-6)-world.ground(p.x,p.y+6))
			var sea := grade.angle() if grade.length()>0.67 else rng.randf_range(-1.1,0.57)
			src[i+3] = -sea+rng.randf_range(-0.58,0.58)
			src[i+4] = clampf(src[i+4]*rng.randf_range(0.91,1.31),0.60,1.86)
			if src[i+4]<0.94 or rng.randf()<0.25: continue
			var shore := Vector2.from_angle(sea)
			var tangent := shore.orthogonal() * (1.0 if rng.randf()<0.5 else -1.0)
			for j in 4:
				var q := p + tangent*(3.6+2.8*j) - shore*rng.randf_range(-1.8,4.0)
				if Realms.cell(0,q.x,q.y)!=cell or not _free(q,true): continue
				var s := rng.randf_range(0.63,1.31) if j<2 else rng.randf_range(0.56,0.84)
				src.append_array([q.x,world.ground(q.x,q.y)-0.11,q.y,-sea+rng.randf_range(-0.93,0.93),s,rng.randf()])
				_stamp(q,4.75*s,2,0.76)
			for j in 7:
				var q := p+tangent*rng.randf_range(-1.4,6.7)-shore*rng.randf_range(0.6,3.8)
				if not _free(q,false): continue
				var kind := "fan" if j<2 else "runner" if j<5 else "seagrape"
				_detail(kind,q,rng.randf_range(0.66,1.21),-sea+0.87*j)
				_stamp(q,2.7,2,0.52)
		world.data.props[cell].palm = src

# Wind-carved limestone rises in short groups above the high tide line.
# Select one shoulder per existing rock batch and keep both the collision
# cylinder and the talus clear of trails, built areas and POI approaches.
func _headlands() -> void:
	var ridges := RandomNumberGenerator.new()
	ridges.seed = 5814+Geo.map
	var crests := PackedVector2Array()
	for cell in world.data.props:
		if Realms.layer(cell)!=0 or not world.data.props[cell].has("rock"): continue
		var corner := Realms.corner(cell)
		if not Rect2(Vector2(origin),Vector2(size_m)).intersects(Rect2(corner,Vector2.ONE*Geo.CELL)): continue
		var best := -INF
		var centre := Vector2.ZERO
		var tangent := Vector2.RIGHT
		for i in 84:
			var p := corner+Vector2(ridges.randf(),ridges.randf())*(Geo.CELL-32)+Vector2.ONE*16
			var h := world.ground(p.x,p.y)
			if h<5.1 or not _free(p,true): continue
			var grade := Vector2(world.ground(p.x+12,p.y)-world.ground(p.x-12,p.y),
				world.ground(p.x,p.y+12)-world.ground(p.x,p.y-12))
			if grade.length_squared()<7.0: continue
			var score := minf(26.0,h)*0.42+minf(14.0,grade.length())+density.get_noise_2dv(p)*4.0
			if score<=best or not _room_for_rock(p,7.4): continue
			best = score
			centre = p
			tangent = grade.normalized().orthogonal()
		if best == -INF: continue
		var crowded := false
		for other in crests:
			if centre.distance_squared_to(other)<70.0*70.0: crowded = true
		if crowded: continue
		crests.append(centre)
		var rocks: PackedFloat32Array = world.data.props[cell].rock
		var scale := ridges.randf_range(3.76,4.97)
		var start := rocks.size()
		headlands[cell] = start
		for j in 3:
			var s := scale if j==0 else scale*(0.77 if j==1 else 0.49)
			var q := centre if j==0 else centre+tangent*(7.4 if j==1 else -6.3)+tangent.orthogonal()*ridges.randf_range(-2.6,2.6)
			if j>0 and (not _free(q,true) or not _room_for_rock(q,1.56*s)): continue
			rocks.append_array([q.x,world.ground(q.x,q.y)-s*0.19,q.y,ridges.randf()*TAU,s,ridges.randf()])
		for i in range(start,rocks.size(),6):
			_stamp(Vector2(rocks[i],rocks[i+2]),2.0*rocks[i+4],2,0.88)
		world.data.props[cell].rock = rocks

func _room_for_rock(p: Vector2, radius: float) -> bool:
	for j in 10:
		if not _free(p+Vector2.from_angle(j*TAU/10)*radius,false): return false
	return true

# Plant tall veterans off the approach paths. Use a real tree slot in the
# original cell so trunks block movement, break and sync like other trees.
func _veterans() -> void:
	for stop in stops:
		if stop.t not in ["camp","shop","station","beacon"]: continue
		var centre := Vector2(stop.p.x,stop.p.z)
		var radius: float = 19.0 if stop.t == "camp" else arena.r+9.0 if stop.t == "beacon" else 23.0
		for i in 46:
			var p: Vector2 = centre + Vector2.from_angle(stop.id*2.4+i*2.40)*(radius+float(i%7)*1.65)
			var cell := Realms.cell(0,p.x,p.y)
			var types: Dictionary = world.data.props.get(cell,{})
			if not types.has("pine") or not _free(p,true) or _spacing(p)<6.0: continue
			var h := world.ground(p.x,p.y)
			if absf(h-world.ground(p.x+3,p.y)) + absf(h-world.ground(p.x,p.y+3)) > 2.2: continue
			var s := 2.78 + 0.35*absf(sin(stop.id*0.8))
			var src: PackedFloat32Array = types.pine
			src.append_array([p.x,h-0.18,p.y,stop.id*1.73,s,0.77])
			types.pine = src
			_stamp(p,11.5,2,0.92)
			stands.append(Vector3(p.x,p.y,stop.id*1.73))
			break
	trunks.clear()

# Place a bank on one flank of the grove, then step down through ferns
# towards the light. Clearings between stands stay open under the high canopy.
func _undergrowth(centres: Dictionary) -> void:
	for stand in stands:
		var centre := Vector2(stand.x,stand.y)
		var axis := Vector2.from_angle(stand.z)
		var side := axis.orthogonal()
		if rng.randf()<0.5: side = -side
		var p := centre + side*rng.randf_range(2.7,5.4)
		if rng.randf()<0.82: _bank(centres,p,axis)
		for j in 3:
			var along := rng.randf_range(-5.6,6.4)
			var q := p + axis*along + side*(1.86+0.046*along*along)
			if not _free(q,false): continue
			_drift(q,axis,"fern")
			if j == 0 and rng.randf()<0.36: _detail("ledge",q,1.28,-axis.angle())
	stands.clear()

# Keep accent placement independent of the saved prop order and the grove RNG.
func _dress() -> void:
	rng.seed = 82057 + Geo.map
	for cell in trail_edges:
		var center := Vector2(origin + cell * STEP) + CENTER
		var side: Vector2 = trail_edges[cell] * (1.0 if rng.randf() < 0.5 else -1.0)
		# Leave one shoulder open. Skip stretches rather than lining both sides.
		if rng.randf() < 0.28: continue
		var p := center + side*rng.randf_range(4.8,7.4)
		if not _free(p,false): continue
		if rng.randf() < 0.46: _outcrop(p+side*2.8,side.orthogonal())
		_drift(p,side.orthogonal(),"bells" if rng.randf() < 0.58 else "fern")
		if rng.randf() < 0.76: _detail("ledge",p,0.88,-side.angle()+1.57)
	# Low, spreading leaves under canopies. Bloom in pockets of better light.
	for k in flowers:
		for xf: Transform3D in flowers[k]:
			var p := Vector2(xf.origin.x,xf.origin.z)
			var shade := field.get_pixelv(Vector2i(p-Vector2(origin))).b
			if rng.randf() > 0.24 + shade*0.62: continue
			var axis := Vector2.from_angle(rng.randf()*TAU)
			_drift(p,axis,"fern" if shade > 0.19 or rng.randf() < 0.38 else "bells")
			if shade > 0.17: _detail("ledge",p,1.05,-axis.angle())
	# Fans of reeds and rock shelves follow the actual waterline on every seed.
	for z in range(origin.y,origin.y+size_m.y,6):
		for x in range(origin.x,origin.x+size_m.x,6):
			var h := world.ground(x,z)
			if h < 0.3 or h > 2.8: continue
			var p := Vector2(x,z)
			if density.get_noise_2dv(p) < -0.28 or not _free(p,false,true): continue
			var grad := Vector2(world.ground(x+2,z)-world.ground(x-2,z),world.ground(x,z+2)-world.ground(x,z-2))
			if grad.length() < 0.38: continue
			var side := grad.normalized()
			if world.ground(x-side.x*7,z-side.y*7) > 0.1: continue
			var axis := side.orthogonal()
			if rng.randf() < (0.54 if region == Geo.B.ISLAND else 0.30): _outcrop(p+side*3.6,axis)
			_detail("ledge",p,rng.randf_range(0.76,1.16),-axis.angle())
			_drift(p-side*0.56,axis,"reed")

# Break up the junction between large props and grass. Index the rock footprints
# once so the flower stems never sprout through a face, including the new rocks.
func _skirts() -> void:
	for k in world.data.props:
		if Realms.layer(k) != 0: continue
		var types: Dictionary = world.data.props[k]
		for kind in ["rock","oak","birch","pine","palm"]:
			if not types.has(kind): continue
			var src: PackedFloat32Array = types[kind]
			for i in range(0,src.size(),6):
				var p := Vector2(src[i],src[i+2])
				if not Rect2(Vector2(origin),Vector2(size_m)).has_point(p) or world.biome(p.x,p.y) != region: continue
				var rock: bool = kind == "rock"
				var scale := src[i+4]
				if region == Geo.B.FOREST and not rock: continue
				if scale < 1.0 or rng.randf() > (0.87 if rock else 0.56): continue
				var dir := Vector2.from_angle(rng.randf()*TAU)
				var q := p + dir*(1.4*scale+0.56 if rock else 1.9*scale)
				if not _free(q,false): continue
				_detail("shrub",q,rng.randf_range(0.72,1.15),rng.randf()*TAU)
				_drift(q+dir*0.44,dir.orthogonal(),"fern")
				if rock and _free(q+dir*0.22,false): _detail("ledge",q+dir*0.22,0.82,-dir.angle())
	_thickets()
	_glades()
	var rocks := _settle_rocks()
	var plants := [flowers]
	for kind in details:
		if kind not in ["ledge","shelf"]: plants.append(details[kind])
	for groups in plants:
		for k in groups.keys():
			groups[k] = groups[k].filter(func(xf: Transform3D) -> bool:
				var p := Vector2(xf.origin.x,xf.origin.z)
				for rock: Vector3 in rocks.get(Vector2i((p/8.0).floor()),[]):
					if p.distance_squared_to(Vector2(rock.x,rock.y)) < rock.z: return false
				return true)
			if groups[k].is_empty(): groups.erase(k)

# A given opening carries just one flower colour. Short staggered runs of
# rosettes merge into the fern fringe, leaving bare sand / tall grass between.
func _glades() -> void:
	if region == Geo.B.PLAINS: return
	var sea := region == Geo.B.ISLAND
	var stride := 9 if sea else 8
	rng.seed = 42866+Geo.map+region
	for z in range(origin.y,origin.y+size_m.y,stride):
		for x in range(origin.x,origin.x+size_m.x,stride):
			var p := Vector2(x,z)+Vector2(rng.randf(),rng.randf())*stride
			if not _free(p,false): continue
			var shelter := field.get_pixelv(Vector2i(p-Vector2(origin))).b
			var mass := density.get_noise_2dv(p*2.08)
			if sea and world.ground(p.x,p.y)>2.05 and shelter<0.58 and (mass>0.25 or (shelter>0.13 and mass< -0.22)):
				var dune := Vector2.from_angle(0.42+mass*0.63)
				_detail("spinifex",p,1.04+mass*0.36,-dune.angle())
				var edge := p-dune*1.55
				if _free(edge,false): _detail("runner",edge,0.91,-dune.angle()+0.25)
			if sea and shelter<0.09 and mass<0.17: continue
			if not sea and mass < -0.29 and shelter<0.18: continue
			var axis := Vector2.from_angle(0.42+mass*(0.63 if sea else 2.35))
			var type := "bindweed" if sea else "violet" if mass>0.26 else "anemone"
			var size := rng.randf_range(0.79,1.22)
			var blooms := rng.randf() < (0.67 if sea else 0.56)
			for j in rng.randi_range(5,9):
				var u := sin(j*2.4)*j*0.46
				var q := p+axis*u+axis.orthogonal()*rng.randf_range(-0.86,0.86)
				if not _free(q,false): continue
				var s := size*(1.24-0.15*absf(u))*rng.randf_range(0.79,1.17)
				if blooms and j%3!=0: _detail(type,q,s,rng.randf()*TAU)
				elif sea: _detail("runner",q,s,0.42+mass)
				else: _detail("fern",q,s*0.94,rng.randf()*TAU)
				_stamp(q,1.54*s,2,0.58 if sea else 0.66)
			# Leave an occasional mossy branch in a damp opening. Reject
			# slopes where either end would float, and keep it off the trail.
			if not sea and not blooms and shelter>0.16 and mass<0.08:
				var h := world.ground(p.x,p.y)
				var level := true
				for sign_x: int in [-1,1]:
					var end := p+axis*1.54*sign_x
					if not _free(end,false) or absf(world.ground(end.x,end.y)-h)>0.15: level = false
				if level:
					_detail("deadfall",p,1.0,-axis.angle())
					_stamp(p,2.68,2,0.88)
			if sea and mass>0.14:
				var back := p+axis.orthogonal()*0.96
				if _free(back,false): _detail("fan",back,size*1.42,rng.randf()*TAU)

# Short, asymmetric thickets with one crest and two tails. A separate seed
# keeps the decorative layer from changing the saved, destructible props.
func _thickets() -> void:
	rng.seed = 63017+Geo.map
	var centres := {}
	# Tangents put a short run of shrubs on one side of a bend, leaving the
	# next shoulder open. Camp entrances already have an exclusion in field.a.
	for cell in trail_edges:
		if rng.randf() < 0.45: continue
		var p := Vector2(origin + cell*STEP)+CENTER
		var side: Vector2 = trail_edges[cell]*(1.0 if rng.randf() < 0.5 else -1.0)
		_bank(centres,p+side*rng.randf_range(5.9,8.8),side.orthogonal())
	for stop in stops:
		if stop.t != "camp": continue
		var p := Vector2(stop.p.x,stop.p.z)
		for j in 3:
			var dir := Vector2.from_angle(stop.id*1.73+j*2.23)
			_bank(centres,p+dir*rng.randf_range(14.8,18.0),dir.orthogonal())
	# Occasional longer thickets bridge the space between camps and the
	# open meadow. Grow across the slope, never across a trail.
	for stop in stops:
		if stop.t != "camp": continue
		var p := Vector2(stop.p.x,stop.p.z)
		for j in 5:
			var dir := Vector2.from_angle(stop.id*1.73+0.67+j*1.34)
			var q := p+dir*rng.randf_range(16.0,25.4)
			_bank(centres,q,dir.orthogonal())
	if region == Geo.B.FOREST: _undergrowth(centres)
	# Open slopes get occasional groups. Denser strips follow the lee of a grove.
	for z in range(origin.y,origin.y+size_m.y,21):
		for x in range(origin.x,origin.x+size_m.x,21):
			var p := Vector2(x,z)+Vector2(rng.randf(),rng.randf())*21.0
			var mass := density.get_noise_2dv(p)
			if region == Geo.B.ISLAND: mass = density.get_noise_2d(p.x*0.45,p.y*1.5)
			if region == Geo.B.FOREST and mass < 0.16: continue
			if mass < -0.24 or rng.randf() > 0.54+mass: continue
			_bank(centres,p,Vector2.from_angle(mass*0.63-0.24 if region == Geo.B.ISLAND else mass*2.8+0.32))
	# Smaller pockets of herbs and flowers connect the masses at ground level.
	for k in flowers:
		for xf: Transform3D in flowers[k]:
			if rng.randf() > 0.37: continue
			var p := Vector2(xf.origin.x,xf.origin.z)
			_groundcover(p,Vector2.from_angle(rng.randf()*TAU),rng.randf()<0.45)
	# Let flowers spill out into the grass beyond the shrub line. Use one
	# species at a time with broad gaps, keeping the playable centre clear.
	for stop in stops:
		if stop.t != "camp": continue
		var p := Vector2(stop.p.x,stop.p.z)
		for i in 8:
			var dir := Vector2.from_angle(stop.id*1.1+i*2.4)
			var q := p+dir*rng.randf_range(15.0,27.0)
			if not _free(q,false): continue
			_groundcover(q,dir.orthogonal(),i%3 != 0)
			if i%3 == 0: _drift(q,dir.orthogonal(),"bells")
	for cell in trail_edges:
		if rng.randf() > 0.48: continue
		var p := Vector2(origin + cell*STEP)+CENTER
		var side: Vector2 = trail_edges[cell]*(1 if rng.randf()<0.5 else -1)
		_groundcover(p+side*4.8,side.orthogonal(),true)

func _bank(centres: Dictionary, p: Vector2, axis: Vector2) -> void:
	if not _free(p,false): return
	var cell := Vector2i((p/10.0).floor())
	for z in range(-1,2):
		for x in range(-1,2):
			var nearby := cell+Vector2i(x,z)
			if centres.has(nearby) and p.distance_squared_to(centres[nearby]) < 94.0: return
	centres[cell] = p
	var size := rng.randf_range(0.86,1.34)
	if region == Geo.B.FOREST: size *= 1.18
	var side := axis.orthogonal()
	if rng.randf() < 0.5: axis = -axis
	var count := rng.randi_range(3,6)
	for i in count:
		var along: float = [0.0,1.64,-1.52,2.98,-2.73,4.28][i]
		var q := p + (axis*along + side*(rng.randf_range(-0.61,0.61)+0.08*along*along))*size
		if not _free(q,false): continue
		var s := size*(1.0-0.13*absf(along))*rng.randf_range(0.91,1.06)
		var kind := "salal" if region==Geo.B.FOREST and i<3 and size>1.14 else "shrub"
		_detail(kind,q,s,-axis.angle()+rng.randf_range(-0.53,0.53))
		_stamp(q,2.45*s,2,0.42) # low shrubs must not displace the landmark trees
	_groundcover(p+side*1.34*size,axis,rng.randf() < 0.46)
	if count > 3: _groundcover(p-side*1.17*size+axis*1.3,axis,false)

func _groundcover(p: Vector2, axis: Vector2, bloom: bool) -> void:
	var size := rng.randf_range(0.90,1.21)
	var length := rng.randf_range(1.2,2.9)
	for i in rng.randi_range(4,7):
		var u := rng.randf_range(-1.0,1.0)
		var q := p+axis*u*length+axis.orthogonal()*rng.randf_range(-0.71,0.71)
		if not _free(q,false): continue
		var t := "daisy" if bloom and absf(u)<0.62 else ("fern" if i%3 == 1 else "clover")
		_detail(t,q,size*(1.12-0.26*absf(u)),rng.randf()*TAU)
		_stamp(q,1.72*size,2,0.41)

# After generating the saved prop slots and the surrounding grove, settle the
# stones within their original cells. Use separate randomness: moving a rock
# cannot change the seed, index or transform of a tree in a later cell.
func _settle_rocks() -> Dictionary:
	for uv: Vector2i in rock_shade:
		var c := field.get_pixelv(uv)
		c.b = rock_shade[uv]
		field.set_pixelv(uv,c)
	rock_shade.clear()
	# A broad verge along painted trails supplements the baked road distance.
	var verge := Image.create_empty(ceili(size_m.x/4.0),ceili(size_m.y/4.0),false,Image.FORMAT_R8)
	for line in paths:
		for q in line:
			var uv := Vector2i((q-Vector2(origin))*0.25)
			verge.fill_rect(Rect2i(uv-Vector2i(4,4),Vector2i(9,9)),Color.WHITE)
	# Sparse, short runs of chips mark bends. Keep the nearby verge bare on
	# most stretches, including the original satellites of relocated rocks.
	for groups: Dictionary in [gravel,details.ledge,details.get("shelf",{})]:
		for k in groups.keys():
			groups[k] = groups[k].filter(func(xf: Transform3D) -> bool:
				var p := Vector2(xf.origin.x,xf.origin.z)
				if _by_road(p,verge) and density.get_noise_2dv(p*0.74)<0.34: return false
				return _free(p,false,true))
			if groups[k].is_empty(): groups.erase(k)
	var rocks := {}
	for cell in world.data.props:
		var types: Dictionary = world.data.props[cell]
		if Realms.layer(cell)!=0 or not types.has("rock"): continue
		var src: PackedFloat32Array = types.rock
		var ids: Array[int] = []
		var occupied: Array[Vector3] = []
		for i in range(0,src.size(),6):
			if world.biome(src[i],src[i+2])!=region: continue
			# Coastal pinnacles are already anchored to their own headland.
			if i<headlands.get(cell,src.size()): ids.append(i)
			else: occupied.append(Vector3(src[i],src[i+2],1.35*src[i+4]))
		if ids.is_empty() and occupied.is_empty(): continue
		_place_rocks(cell,src,ids,occupied,verge)
		types.rock = src
		for i in range(0,src.size(),6):
			if world.biome(src[i],src[i+2])!=region: continue
			var p := Vector2(src[i],src[i+2])
			var r := src[i+4]*1.38+0.36
			var lo := Vector2i(((p-Vector2.ONE*r)/8.0).floor())
			var hi := Vector2i(((p+Vector2.ONE*r)/8.0).floor())
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var key := Vector2i(x,z)
					if not rocks.has(key): rocks[key] = []
					rocks[key].append(Vector3(p.x,p.y,r*r))
	return rocks

# Scatter a few leading slabs on the slope, then set smaller pieces along
# the same contour. Sort only the indices to keep every stored ID intact.
func _place_rocks(cell: Vector2i, src: PackedFloat32Array, ids: Array[int], occupied: Array[Vector3], verge: Image) -> void:
	var types: Dictionary = world.data.props[cell]
	var geology := RandomNumberGenerator.new()
	for t in ["oak","birch","pine","palm","tent"]:
		var other: PackedFloat32Array = types.get(t,PackedFloat32Array())
		for j in range(0,other.size(),6):
			occupied.append(Vector3(other[j],other[j+2],other[j+4]*(2.6 if t=="tent" else 0.67)))
	geology.seed = hash([59817,Geo.map,region,cell])
	ids.sort_custom(func(a: int,b: int) -> bool: return src[a+4]>src[b+4])
	var corner := Realms.corner(cell)
	while not ids.is_empty():
		var centre := Vector2.ZERO
		var axis := Vector2.RIGHT
		var radius := 0.0
		var count := mini(ids.size(),geology.randi_range(2,5))
		for j in count:
			var i: int = ids.pop_front() if j==0 or (j==1 and count>3) else ids.pop_back()
			var p := Vector2(src[i],src[i+2])
			var s := src[i+4]
			var best := -INF
			var tangent := axis
			for trial in 32:
				var q := corner+Vector2.ONE*5.0+Vector2(geology.randf(),geology.randf())*(Geo.CELL-10.0)
				if j>0 and trial<20:
					var side := axis if trial%2==0 else -axis
					q = centre+side.rotated(geology.randf_range(-0.76,0.76))*(radius+s)*geology.randf_range(1.16,2.15)
					if Realms.cell(0,q.x,q.y)!=cell: continue
				if not _free(q,false) or _cliff(q): continue
				var h := world.ground(q.x,q.y)
				var grade := Vector2(world.ground(q.x+5,q.y)-world.ground(q.x-5,q.y),world.ground(q.x,q.y+5)-world.ground(q.x,q.y-5))
				var score := minf(grade.length(),4.0)+2.3*(1.0-smoothstep(1.2,4.7,h))+geology.randf()
				if j>0 and trial<20: score += 9.0
				# Let the occasional outcrop reach the verge, rather than carving
				# a perfectly empty corridor parallel to every path.
				if _by_road(q,verge) and density.get_noise_2dv(q*0.74)<0.28: score -= 15.0
				if score<=best or not _rock_fits(q,s,occupied): continue
				best = score
				p = q
				tangent = grade.normalized().orthogonal() if grade.length()>0.1 else Vector2.from_angle(geology.randf()*TAU)
			# Very narrow land on boundary cells can escape all random probes.
			# In that case check the cell on a four-metre grid before falling back.
			if best == -INF and not _rock_fits(p,s,occupied):
				var n := int(Geo.CELL/4.0)
				for k in n*n:
					var q := corner+Vector2(k%n,k/n)*4.0+Vector2.ONE*2.0
					if _free(q,false) and not _cliff(q) and _rock_fits(q,s,occupied):
						p = q
						best = 0.0
						break
			if j==0:
				centre = p
				axis = tangent
				radius = s
			if best != -INF:
				src[i] = p.x
				src[i+1] = world.ground(p.x,p.y)-0.16
				src[i+2] = p.y
				src[i+3] = -axis.angle()+geology.randf_range(-0.6,0.6)
			occupied.append(Vector3(p.x,p.y,1.18*s))
			_stamp(p,2.16*s,2,0.86)

func _by_road(p: Vector2, verge: Image) -> bool:
	var uv := Vector2i((p-Vector2(origin))*0.25)
	if not Rect2i(Vector2i.ZERO,verge.get_size()).has_point(uv): return true
	return verge.get_pixelv(uv).r>0.0 or Extras.road(world.data,p)<17.0

func _rock_fits(p: Vector2, s: float, occupied: Array[Vector3]) -> bool:
	for other in occupied:
		if p.distance_squared_to(Vector2(other.x,other.y))<pow(1.12*s+other.z,2): return false
	var r := 1.45*s+0.35
	if not Rect2(Vector2(origin),Vector2(size_m)).grow(-r).has_point(p): return false
	for z in range(-ceili(r),ceili(r)+1):
		for x in range(-ceili(r),ceili(r)+1):
			var q := p.floor()+Vector2(x+0.5,z+0.5)
			if p.distance_squared_to(q)>r*r: continue
			var pixel := field.get_pixelv(Vector2i(q-Vector2(origin)))
			if pixel.g>0.02 or pixel.a>0.02 or Extras.road(world.data,q)<6.0 or world.blocked(q.x,q.y): return false
	return true

func _outcrop(p: Vector2, axis: Vector2) -> void:
	var k := Realms.cell(0,p.x,p.y)
	var types: Dictionary = world.data.props.get(k,{})
	# Add solid, breakable boulders only in cells with an existing rock batch.
	if not types.has("rock") or not _free(p,true): return
	var src: PackedFloat32Array = types.rock
	var scale := rng.randf_range(1.18,2.04)
	for i in [0,1,-1]:
		var q: Vector2 = p + axis*(i*scale*1.6)
		if i != 0 and (Realms.cell(0,q.x,q.y) != k or not _free(q,true)): continue
		var s := scale if i == 0 else scale*rng.randf_range(0.35,0.73)
		src.append_array([q.x,world.ground(q.x,q.y)-0.18,q.y,-axis.angle()+rng.randf_range(-0.35,0.35),s,rng.randf()])
		_stamp(q,2.35*s,2,0.86,true)
		_stones(q,axis)
	types.rock = src

func _drift(p: Vector2, axis: Vector2, kind: String) -> void:
	var shore := kind == "reed"
	var length := rng.randf_range(1.6,3.8)
	for i in rng.randi_range(4,8):
		var q := p + axis*rng.randf_range(-length,length) + axis.orthogonal()*rng.randf_range(-0.96,0.96)
		if not _free(q,false,shore): continue
		var flower := kind == "bells" and i%3 != 1
		var s := rng.randf_range(0.74,1.38)
		_detail(kind if shore or flower else "fern",q,s,rng.randf()*TAU)
		if flower and i%2 == 0: _detail("flowers",q,s*1.12,rng.randf()*TAU)

func _detail(kind: String, p: Vector2, s: float, yaw: float) -> void:
	# Small species spill across the border in patches, without adding
	# collision bodies. A patch always picks the same habitat on a reload.
	var habitat := region
	if region != Geo.B.ZEN and kind not in ["ledge","shrub","salal","reed"]:
		var w := blend.sample(Vector3(p.x,0,p.y))
		var chance := 0.5+0.5*sin(p.floor().dot(Vector2(0.25,0.39))+density.get_noise_2dv(p))
		if chance < w.y: habitat = Geo.B.FOREST
		elif chance < w.y+w.z: habitat = Geo.B.ISLAND
		elif chance < w.x+w.y+w.z: habitat = Geo.B.PLAINS
	if habitat == Geo.B.FOREST:
		# Damp shade favours broad ferns and shelves of russet mushrooms.
		if kind == "daisy" or kind == "flowers": kind = "caps"
		elif kind == "clover" and density.get_noise_2dv(p) > 0.1: kind = "fern"
		if kind == "fern":
			if sin(p.x*0.55+p.y*0.28)>0.13: kind = "sword"
			s *= 1.22
		if kind == "caps": s *= 0.85
	elif habitat == Geo.B.ISLAND:
		if _cliff(p): return
		# Combed by the same sea wind, in broken bands on the dune crests.
		var band := density.get_noise_2d(p.x*0.61,p.y*1.83)
		match kind:
			"ledge":
				kind = "shelf"
				s *= 1.38
			"shrub":
				kind = "seagrape"
				s *= 0.79
				yaw = 0.2 + 0.42*sin(p.y*0.2)
			"clover","daisy":
				if band < 0.04: return
				kind = "runner"
				s *= 0.91
				yaw = 0.34+band
			"fern":
				if band < 0.06: return
				kind = "fan"
				s *= 1.13
			"bells","reed","flowers":
				if band < -0.04 or world.ground(p.x,p.y)<1.05: return
				kind = "oats"
				yaw = 0.24+band*0.78
	if not details.has(kind): details[kind] = {}
	# Smaller cells than the tree batches keep the detailed leaves culled nearby.
	var groups: Dictionary = details[kind]
	var key := Vector2i((p/40.0).floor())
	if not groups.has(key): groups[key] = []
	# The low runners have no stem. Only tuck the leaf bases into sand.
	var inset := 0.014 if kind=="runner" else 0.08
	var pos := Vector3(p.x,world.ground(p.x,p.y)-inset,p.y)
	var basis := Basis(Vector3.UP,yaw)
	# Creepers and low shrub skirts follow the dune across their entire
	# footprint. Upright stems and taller flowering plants stay vertical.
	if kind in ["runner","spinifex","seagrape","shelf","ledge"]:
		var slope := Vector3(world.ground(p.x-0.65,p.y)-world.ground(p.x+0.65,p.y),
			1.3,world.ground(p.x,p.y-0.65)-world.ground(p.x,p.y+0.65))
		basis = Basis(Quaternion(Vector3.UP,slope.normalized()))*basis
	groups[key].append(Transform3D(basis.scaled(Vector3.ONE*s),pos))

# Shelter at the foot of the village walls catches seeds. Pick a side wall
# facing away from the prevailing wind, and leave the front steps clear.
func _coastal_yards() -> void:
	var town := Geo.town(region)
	var boxes := world.data.boxes
	var wind := Vector2(0.93,0.37)
	var plants := RandomNumberGenerator.new()
	plants.seed = 36207+Geo.map
	for i in range(0,boxes.size(),7):
		var centre := Vector2(boxes[i],boxes[i+2])
		var width := boxes[i+3]
		var depth := boxes[i+5]
		if width<8.0 or width>11.0 or depth<7.0 or depth>9.0: continue
		if centre.distance_to(town.p)>town.r+8.0 or world.biome(centre.x,centre.y)!=region: continue
		var axis := Vector2.from_angle(-boxes[i+6])
		var front := Vector2(-axis.y,axis.x)
		var outward := axis if axis.dot(wind)>0.0 else -axis
		var start := centre+outward*(width*0.5+1.42)+front*plants.randf_range(-2.8,2.2)
		for j in plants.randi_range(3,7):
			var p := start+front*(j-1.5)*0.94+outward*plants.randf_range(-0.28,0.88)
			if world.blocked(p.x,p.y) or Extras.road(world.data,p)<5.0: continue
			var q := Vector2i((p-Vector2(origin)).floor())
			if not Rect2i(Vector2i.ZERO,size_m).has_point(q): continue
			var mask := field.get_pixelv(q)
			if mask.g>0.02 or mask.a>0.02 or mask.b>0.38 or world.biome(p.x,p.y)!=region: continue
			var kind := "seagrape" if j==1 or j==2 else "fan" if j==0 else "runner"
			var s := plants.randf_range(0.64,1.16)*(1.22 if j==1 else 1.0)
			_detail(kind,p,s,plants.randf_range(0.0,TAU))

# Small, broken fans of washed-up shingle follow the high-water contour.
# Vary the length of each run and leave most of the beach open.
func _strandline() -> void:
	var tide := RandomNumberGenerator.new()
	tide.seed = 93371+Geo.map
	for z in range(origin.y+4,origin.y+size_m.y,6):
		for x in range(origin.x+4,origin.x+size_m.x,6):
			var p := Vector2(x+tide.randf_range(-2.0,2.0),z+tide.randf_range(-2.0,2.0))
			var h := world.ground(p.x,p.y)
			if h<0.15 or h>1.52 or tide.randf()>0.67 or not _free(p,false,true): continue
			var uphill := Vector2(world.ground(p.x+2,p.y)-world.ground(p.x-2,p.y),world.ground(p.x,p.y+2)-world.ground(p.x,p.y-2))
			if uphill.length()<0.22 or uphill.length()>1.94: continue
			var axis := uphill.orthogonal().normalized()
			for i in tide.randi_range(5,17):
				var t := tide.randfn(0.0,1.38)
				var q := p+axis*t+axis.orthogonal()*tide.randfn(0.0,0.46)
				var y := world.ground(q.x,q.y)
				if y<0.12 or y>1.54 or not _free(q,false,true): continue
				var size := tide.randf_range(0.08,0.32)/(1.0+absf(t)*0.51)
				var basis := Basis(Vector3.UP,-axis.angle()+tide.randf_range(-0.7,0.7))
				var k := Realms.cell(0,q.x,q.y)
				if not gravel.has(k): gravel[k] = []
				gravel[k].append(Transform3D(basis.scaled_local(Vector3(1.29,0.53,0.89)*size),Vector3(q.x,y-0.085*size,q.y)))

func _stones(p: Vector2, normal: Vector2) -> void:
	# Small, embedded stones on the shoulder, below step height.
	for i in rng.randi_range(3,7):
		var q := p + normal.orthogonal()*rng.randf_range(-2.5,2.5) + normal*rng.randf_range(-1.6,1.6)
		var h := world.ground(q.x,q.y)
		if h < 0.8 or world.blocked(q.x,q.y) or world.biome(q.x,q.y) != region: continue
		var k := Realms.cell(0,q.x,q.y)
		if region == Geo.B.ISLAND and _cliff(q): continue
		var s := rng.randf_range(0.10,0.58)
		var xf := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(s,s*0.63,s)),Vector3(q.x,h-0.08,q.y))
		if not gravel.has(k): gravel[k] = []
		gravel[k].append(xf)

func _scatter(mesh: Mesh, groups: Dictionary, distance := 112.0, brush := false, shadows := false, material: Material = null) -> void:
	# Use finer render cells than the save grid. Large groups otherwise keep
	# submitting all their high-detail leaves long after they have faded.
	var cells := {}
	for group: Array in groups.values():
		for xf: Transform3D in group:
			var key := Vector2i(floori(xf.origin.x/32.0),floori(xf.origin.z/32.0))
			if not cells.has(key): cells[key] = []
			cells[key].append(xf)
	for instances: Array in cells.values():
		await world.breathe()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.use_custom_data = true
		mm.use_colors = true
		mm.instance_count = instances.size()
		var scale_max := 0.0
		var roots := AABB()
		for i in mm.instance_count:
			var xf: Transform3D = instances[i]
			scale_max = maxf(scale_max,xf.basis.x.length())
			mm.set_instance_color(i,Color.WHITE)
			roots = AABB(xf.origin,Vector3.ZERO) if i==0 else roots.expand(xf.origin)
			mm.set_instance_transform(i,xf)
			mm.set_instance_custom_data(i,Color(distance,0,0,0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = world.brush_mat if brush else world.grove_mat
		if material: node.material_override = material
		if not shadows: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.surface.add_child(node)
		world.bind_distance(node,roots,distance,scale_max)

# Let a few large outcrops shed a short fan of chips on the downhill side.
# Root these separately so they follow the grade, even on generated maps.
# The chips are below step height and never join the destructible prop list.
func _scree() -> void:
	var beds := {}
	for cell in world.data.props:
		if Realms.layer(cell)!=0: continue
		var src: PackedFloat32Array = world.data.props[cell].get("rock",PackedFloat32Array())
		for i in range(0,src.size(),6):
			var s := src[i+4]
			var p := Vector2(src[i],src[i+2])
			var phase := p.dot(Vector2(0.713,0.529))
			if s<0.92 or s>2.8 or sin(phase)<0.11: continue
			var b := world.biome(p.x,p.y)
			var down := Vector2(world.ground(p.x-1,p.y)-world.ground(p.x+1,p.y),
					world.ground(p.x,p.y-1)-world.ground(p.x,p.y+1))
			if down.length_squared()>2.56: continue
			var angle := down.angle() if down.length_squared()>0.04 else phase
			for j in 3:
				var yaw := angle+sin(phase*4.37+j*1.41)*0.58
				var q := p+Vector2.from_angle(yaw)*(1.47*s+0.36+j*0.39)
				var h := world.ground(q.x,q.y)
				if h<0.72 or _cliff(q) or world.blocked(q.x,q.y) or world.biome(q.x,q.y)!=b: continue
				if Extras.road(world.data,q)<7.0: continue
				if b in BiomeBlend.REGIONS:
					var area := self
					for other in neighbours:
						if other.region==b: area = other
					if not area._free(q,false): continue
				var size := (0.49+0.098*cos(phase*1.86))*(1.0-0.31*j)
				var slope := Vector3(world.ground(q.x-0.5,q.y)-world.ground(q.x+0.5,q.y),1.0,
						world.ground(q.x,q.y-0.5)-world.ground(q.x,q.y+0.5))
				var basis := Basis(Quaternion(Vector3.UP,slope.normalized()))*Basis(Vector3.UP,yaw+0.48*j)
				basis *= Basis.from_scale(Vector3(size,0.64*size,0.85*size))
				if not beds.has(b): beds[b] = []
				beds[b].append(Transform3D(basis,Vector3(q.x,h-0.03,q.y)))
	for b in beds: _scatter(SpringArt.mesh("gravel",b),{0:beds[b]},84.0)

func decorate() -> void:
	for area in neighbours: area.decorate()
	if wastes: wastes.decorate()
	if not neighbours.is_empty(): _scree()
	var coast := region == Geo.B.ISLAND
	if coast: Limestone.build(self)
	_scatter(SpringArt.mesh("oats" if coast else "sword" if region == Geo.B.FOREST else "flowers"),flowers,82.0 if coast else 112.0,true)
	_scatter(SpringArt.mesh("gravel",region),gravel)
	for kind in details:
		if details[kind].is_empty(): continue
		var far := 124.0 if kind in ["shrub","salal","seagrape","shelf"] else 98.0 if kind == "ledge" else 64.0
		if kind in ["anemone","violet","bindweed","deadfall","spinifex","runner"]: far = 43.0
		_scatter(SpringArt.mesh(kind,region),details[kind],far,kind not in ["ledge","shelf","deadfall"])
	if not buoys.is_empty():
		var float_mesh := SpringArt.buoy()
		for pos: Vector2 in buoys.values():
			_place(float_mesh,pos,1.0,0.0,180.0,true)
	var tower := SpringArt.standard(true,false,region)
	var lamp := SpringArt.standard(false,false)
	var cache := SpringArt.standard(false,true)
	var accent := SpringArt.mesh("palm" if region == Geo.B.ISLAND else "gold") if region not in [Geo.B.GRAVE,Geo.B.ZEN] else null
	for stop in stops:
		if stop.t == "beacon": continue # Already has a beacon and a sky beam.
		var p := Vector2(stop.p.x,stop.p.z)
		var camp: bool = stop.t == "camp"
		var loot: bool = stop.t == "chest"
		if loot and stop.get("camp",false): continue
		var offset := Vector2(3.4,-5.4) if camp else Vector2(2.6,0)
		if stop.t == "shop": offset = Vector2(10.7,5.4).rotated(-stop.yaw)
		elif stop.t == "station": offset = Vector2(2.8,0).rotated(-stop.id*2.399)
		_place(tower if camp else cache if loot else lamp,p+offset,1.0,0.38+stop.id*0.37,480 if camp else 280)
		if not camp or region in [Geo.B.FOREST,Geo.B.GRAVE,Geo.B.ZEN]: continue
		for j in 12:
			var q := p + Vector2.from_angle(stop.id + j * TAU/12.0)*16.0
			if not _free(q,true): continue
			_place(accent,q,1.86,stop.id,420)
			break

var markers := {}

func _place(mesh: Mesh, p: Vector2, s: float, angle: float, far: float, floating := false) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = Vector3(p.x,0.0 if floating else world.ground(p.x,p.y),p.y)
	n.scale = Vector3.ONE * s
	n.rotation.y = angle
	if not markers.has(far):
		var mat: ShaderMaterial = (world.grove_mat if s>1.0 else world.prop_mat).duplicate()
		mat.set_shader_parameter("marker_range",far)
		markers[far] = mat
	n.material_override = markers[far]
	n.visibility_range_end = far+mesh.get_aabb().size.length()*s
	world.surface.add_child(n)
