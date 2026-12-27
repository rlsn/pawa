class_name Springs
## A local surface pass, after loading either kind of world. All distances in metres.
## The same texture drives the trails on the map, the turf, grass coverage and planting.
const ORIGIN := Vector2i(-512, 0)
const SIZE := Vector2i(1024, 800)
const STEP := 2
const CENTER := Vector2(1,1)
const TYPES := ["oak", "birch", "rock", "bush"]
const STOPS := ["camp", "station", "shop", "gacha", "arcade", "blood", "chest", "pad", "beacon"]
var field := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
var texture: ImageTexture
var stops: Array[Dictionary] = []
var paths: Array[PackedVector2Array] = []
var rng := RandomNumberGenerator.new()
var density := FastNoiseLite.new()
var world: World
var flowers := {}
var gravel := {}
var details := {"fern": {}, "reed": {}, "bells": {}, "ledge": {}, "flowers": {}, "shrub": {}, "clover": {}, "daisy": {}}
var trail_edges: Dictionary = {}

# One texel per metre. All grass layers can bend around crowds with one lookup.
const TRACK_SIZE := 64
var tracks := Image.create_empty(TRACK_SIZE,TRACK_SIZE,false,Image.FORMAT_R8)
var track_map := ImageTexture.create_from_image(tracks)
var track_tick := 0.0

func build(w: World) -> void:
	world = w
	rng.seed = 73001 + Geo.map
	density.seed = 57 + Geo.map
	density.frequency = 0.029
	density.fractal_octaves = 2
	for d in w.data.poi:
		if d.t in STOPS and w.biome(d.p.x, d.p.z, d.p.y) == Geo.B.PLAINS:
			stops.append(d)
	_routes()
	_plant()
	_dress()
	_skirts()
	texture = ImageTexture.create_from_image(field)

func part_grass(dt: float) -> void:
	track_tick -= dt
	if track_tick > 0.0 or not Enemies.I: return
	track_tick = 0.05
	var origin := Vector2(world.cam_pos.x,world.cam_pos.z).floor() - Vector2.ONE * (TRACK_SIZE * 0.5)
	tracks.fill(Color.BLACK)
	for e: Enemy in Enemies.I.units:
		if e.dead or e.flying or not e.spring_contrast: continue
		var p := Vector2(e.position.x,e.position.z) - origin - Vector2.ONE * 0.5
		if not Rect2(0,0,TRACK_SIZE,TRACK_SIZE).has_point(p): continue
		if absf(e.position.y - world.ground(e.position.x,e.position.z)) > 1.6: continue
		var centre := Vector2i(p.round())
		for y in range(maxi(0,centre.y-2),mini(TRACK_SIZE,centre.y+3)):
			for x in range(maxi(0,centre.x-2),mini(TRACK_SIZE,centre.x+3)):
				var f := 1.0 - smoothstep(0.6,2.4,p.distance_to(Vector2(x,y)))
				if f > tracks.get_pixel(x,y).r: tracks.set_pixel(x,y,Color(f,0,0))
	# Keep grass high during exploration. Only flatten it under active damage
	# zones and projected attacks, using their actual positions and radii.
	if Combat.I:
		for zone in Combat.I.zones:
			if absf(zone.pos.y-world.ground(zone.pos.x,zone.pos.z)) < 2.0:
				_clear_disc(Vector2(zone.pos.x,zone.pos.z)-origin,zone.r)
		for t in Combat.I.teles:
			if t.get("free",false) or absf(t.pos.y-world.ground(t.pos.x,t.pos.z)) > 2.0: continue
			var start := Vector2(t.pos.x,t.pos.z)-origin
			if t.has("len"):
				var delta: Vector2 = Vector2(t.dir.x,t.dir.z)*t.len
				var n := maxi(1,ceili(delta.length()/maxf(t.w,1.0)))
				for i in n+1: _clear_disc(start+delta*float(i)/n,t.w)
			else: _clear_disc(start,t.node.scale.x)
	track_map.update(tracks)
	for patch in [world.grass,world.close_grass,world.short_grass]:
		patch.material_override.set_shader_parameter("track_origin",origin)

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
	grid.region = Rect2i(0, 0, SIZE.x / STEP, SIZE.y / STEP)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var mask := Image.create_empty(grid.region.size.x, grid.region.size.y, false, Image.FORMAT_RGBA8)
	mask.fill(Color(0,0,0,0))
	for j in grid.region.size.y:
		for i in grid.region.size.x:
			var k := Vector2i(i,j)
			var p := Vector2(ORIGIN + k * STEP) + CENTER
			if world.biome(p.x,p.y) != Geo.B.PLAINS:
				grid.set_point_solid(k)
				continue
			mask.set_pixelv(k, Color(1,0,0,0))
			var h := world.ground(p.x,p.y)
			if h < 0.65 or world.blocked(p.x,p.y):
				grid.set_point_solid(k)
				continue
			var grade := maxf(absf(world.ground(p.x+2,p.y)-world.ground(p.x-2,p.y)), absf(world.ground(p.x,p.y+2)-world.ground(p.x,p.y-2)))
			if grade > 3.8:
				grid.set_point_solid(k)
				continue
			var road := Extras.road(world.data,p)
			grid.set_point_weight_scale(k, 1.0 if road < 4.5 else 3.2 + grade * grade + 0.55 * density.get_noise_2dv(p))
	# A camp's three tents are physical props, outside the building grid.
	for k in world.data.props:
		if not world.data.props[k].has("tent") or Realms.layer(k) != 0: continue
		var tents: PackedFloat32Array = world.data.props[k].tent
		for i in range(0,tents.size(),6):
			var p := Vector2(tents[i],tents[i+2])
			if world.biome(p.x,p.y) != Geo.B.PLAINS: continue
			var cell := _cell(p)
			for x in range(-2,3):
				for y in range(-2,3):
					var q := cell + Vector2i(x,y)
					if p.distance_to(Vector2(ORIGIN+q*STEP)+CENTER) < 3.4: grid.set_point_solid(q)
	mask.resize(SIZE.x / 12, SIZE.y / 12, Image.INTERPOLATE_BILINEAR)
	mask.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
	field = mask
	var home := _cell(Geo.town(Geo.B.PLAINS).p)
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
			var origin := start
			for x in range(-3,4):
				for y in range(-3,4):
					var near := origin + Vector2i(x,y)
					var dist := p.distance_to(Vector2(ORIGIN + near * STEP) + CENTER)
					if dist < best and not grid.is_point_solid(near):
						start = near; best = dist
		var route := grid.get_id_path(start,home)
		if route.is_empty():
			push_warning("No Springs trail to %s %s" % [stop.t,p])
			continue
		var line := PackedVector2Array([p])
		for k in route:
			var q := Vector2(ORIGIN + k * STEP) + CENTER
			if Extras.road(world.data,q) < 4.5: grid.set_point_weight_scale(k,1.0)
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
					_stamp(q, 3.45 + 0.78 * density.get_noise_2dv(q), 1)
			prev = end

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - Vector2(ORIGIN) - CENTER) / STEP).round())

func _stamp(p: Vector2, radius: float, channel: int, strength := 1.0) -> void:
	var center := p - Vector2(ORIGIN) - Vector2(0.5,0.5)
	var r := ceili(radius)
	for j in range(maxi(0,int(center.y)-r),mini(SIZE.y,int(center.y)+r+1)):
		for i in range(maxi(0,int(center.x)-r),mini(SIZE.x,int(center.x)+r+1)):
			var f := 1.0 - center.distance_squared_to(Vector2(i,j)) / (radius * radius)
			if f <= 0.0: continue
			var c := field.get_pixel(i,j)
			if strength * f > c[channel]:
				c[channel] = strength * f
				field.set_pixel(i,j,c)

func _free(p: Vector2, tree: bool, shore := false) -> bool:
	var uv := Vector2i((p - Vector2(ORIGIN)).floor())
	if not Rect2i(Vector2i.ZERO,SIZE).has_point(uv): return false
	var c := field.get_pixelv(uv)
	if c.r < 0.55 or c.g > 0.02 or c.a > 0.02 or c.b > (0.44 if tree else 0.94): return false
	if Extras.road(world.data,p) < (9.5 if tree else 7.3) or world.blocked(p.x,p.y): return false
	if world.biome(p.x,p.y) != Geo.B.PLAINS or world.ground(p.x,p.y) < (0.12 if shore else 0.95): return false
	if tree:
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if world.blocked(p.x+dir.x*3.0,p.y+dir.y*3.0): return false
	if p.distance_to(Geo.ARENAS[0].p) < 56.0: return false
	return true

func _plant() -> void:
	# Keep the same prop keys and indices for saved worlds and networked destruction.
	# Move the solitary plants within their original streaming cell into shared groves.
	var edges := {}
	for cell in trail_edges:
		var center := Vector2(ORIGIN + cell * STEP) + CENTER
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
		if not Rect2(Vector2(ORIGIN),Vector2(SIZE)).intersects(Rect2(corner,Vector2.ONE*Geo.CELL)): continue
		var by_type: Dictionary = world.data.props[k]
		for t in TYPES:
			if not by_type.has(t): continue
			var src: PackedFloat32Array = by_type[t]
			var tree: bool = t == "oak" or t == "birch"
			var rock: bool = t == "rock"
			var original := src.size()
			for i in range(0,original,6):
				var p := Vector2(src[i],src[i+2])
				if world.biome(p.x,p.y) != Geo.B.PLAINS: continue
				var best := -INF
				for trial in 14:
					var q := p if trial == 0 else corner + Vector2(rng.randf_range(3,125),rng.randf_range(3,125))
					if trial > 8 and edges.has(k) and (rock or t == "bush"):
						q = edges[k][rng.randi()%edges[k].size()]
					if not _free(q,tree or rock): continue
					var score := density.get_noise_2dv(q)
					if rock: score = 0.5 * score + 0.4 * density.get_noise_2dv(q + Vector2(76,21)) + (0.5 if trial > 8 and edges.has(k) else 0.0)
					if score > best: best = score; p = q
				var scale := rng.randf_range(0.85,1.65) if tree else rng.randf_range(0.65,1.35)
				if rock: scale = rng.randf_range(1.15,2.35)
				src[i] = p.x; src[i+1] = world.ground(p.x,p.y)-0.14; src[i+2] = p.y; src[i+4] = scale
				_stamp(p, (4.5 if tree else 2.1)*scale,2,0.85)
				# Small companions around a stronger silhouette, with gaps between groups.
				var n := rng.randi_range(1,3) if not tree else int(best > 0.28 and t == "oak")
				for j in n:
					var q := p + Vector2.from_angle(rng.randf()*TAU) * scale * (4.2 if tree else 1.6)
					if Realms.cell(0,q.x,q.y) != k or not _free(q,tree): continue
					var s := scale * rng.randf_range(0.36,0.72)
					src.append_array([q.x, world.ground(q.x,q.y)-0.1, q.y, rng.randf()*TAU, s, rng.randf()])
					_stamp(q, (4.0 if tree else 2.0)*s,2,0.7)
			by_type[t] = src
		# Understorey in the groves and small drifts of seed heads on their margins.
		for i in 95:
			var p := corner + Vector2(rng.randf(),rng.randf())*Geo.CELL
			if not _free(p,false): continue
			var c := field.get_pixelv(Vector2i((p-Vector2(ORIGIN)).floor()))
			if c.b < 0.08 and density.get_noise_2dv(p) < 0.08 and i > 14: continue
			var s := rng.randf_range(0.68,1.32)
			var xf := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),Vector3(p.x,world.ground(p.x,p.y)-0.06,p.y))
			if not flowers.has(k): flowers[k] = []
			flowers[k].append(xf)


# Keep accent placement independent of the saved prop order and the grove RNG.
func _dress() -> void:
	rng.seed = 82057 + Geo.map
	for cell in trail_edges:
		var center := Vector2(ORIGIN + cell * STEP) + CENTER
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
			var shade := field.get_pixelv(Vector2i(p-Vector2(ORIGIN))).b
			if rng.randf() > 0.24 + shade*0.62: continue
			var axis := Vector2.from_angle(rng.randf()*TAU)
			_drift(p,axis,"fern" if shade > 0.19 or rng.randf() < 0.38 else "bells")
			if shade > 0.17: _detail("ledge",p,1.05,-axis.angle())
	# Fans of reeds and rock shelves follow the actual waterline on every seed.
	for z in range(ORIGIN.y,ORIGIN.y+SIZE.y,6):
		for x in range(ORIGIN.x,ORIGIN.x+SIZE.x,6):
			var h := world.ground(x,z)
			if h < 0.3 or h > 2.8: continue
			var p := Vector2(x,z)
			if density.get_noise_2dv(p) < -0.28 or not _free(p,false,true): continue
			var grad := Vector2(world.ground(x+2,z)-world.ground(x-2,z),world.ground(x,z+2)-world.ground(x,z-2))
			if grad.length() < 0.38: continue
			var side := grad.normalized()
			if world.ground(x-side.x*7,z-side.y*7) > 0.1: continue
			var axis := side.orthogonal()
			if rng.randf() < 0.30: _outcrop(p+side*3.6,axis)
			_detail("ledge",p,rng.randf_range(0.76,1.16),-axis.angle())
			_drift(p-side*0.56,axis,"reed")

# Break up the junction between large props and grass. Index the rock footprints
# once so the flower stems never sprout through a face, including the new rocks.
func _skirts() -> void:
	var rocks := {}
	for k in world.data.props:
		if Realms.layer(k) != 0: continue
		var types: Dictionary = world.data.props[k]
		for kind in ["rock","oak","birch"]:
			if not types.has(kind): continue
			var src: PackedFloat32Array = types[kind]
			for i in range(0,src.size(),6):
				var p := Vector2(src[i],src[i+2])
				if not Rect2(Vector2(ORIGIN),Vector2(SIZE)).has_point(p) or world.biome(p.x,p.y) != Geo.B.PLAINS: continue
				var rock: bool = kind == "rock"
				var scale := src[i+4]
				if rock:
					var r := scale*1.38 + 0.36
					var lo := Vector2i(((p-Vector2.ONE*r)/8.0).floor())
					var hi := Vector2i(((p+Vector2.ONE*r)/8.0).floor())
					for z in range(lo.y,hi.y+1):
						for x in range(lo.x,hi.x+1):
							var cell := Vector2i(x,z)
							if not rocks.has(cell): rocks[cell] = []
							rocks[cell].append(Vector3(p.x,p.y,r*r))
				if scale < 1.0 or rng.randf() > (0.87 if rock else 0.56): continue
				var dir := Vector2.from_angle(rng.randf()*TAU)
				var q := p + dir*(1.4*scale+0.56 if rock else 1.9*scale)
				if not _free(q,false): continue
				_detail("shrub",q,rng.randf_range(0.72,1.15),rng.randf()*TAU)
				_drift(q+dir*0.44,dir.orthogonal(),"fern")
				if rock and _free(q+dir*0.22,false): _detail("ledge",q+dir*0.22,0.82,-dir.angle())
	_thickets()
	for groups in [flowers,details.flowers,details.bells,details.reed,details.fern,details.shrub,details.clover,details.daisy]:
		for k in groups.keys():
			groups[k] = groups[k].filter(func(xf: Transform3D) -> bool:
				var p := Vector2(xf.origin.x,xf.origin.z)
				for rock: Vector3 in rocks.get(Vector2i((p/8.0).floor()),[]):
					if p.distance_squared_to(Vector2(rock.x,rock.y)) < rock.z: return false
				return true)
			if groups[k].is_empty(): groups.erase(k)

# Short, asymmetric thickets with one crest and two tails. A separate seed
# keeps the decorative layer from changing the saved, destructible props.
func _thickets() -> void:
	rng.seed = 63017+Geo.map
	var centres := {}
	# Tangents put a short run of shrubs on one side of a bend, leaving the
	# next shoulder open. Camp entrances already have an exclusion in field.a.
	for cell in trail_edges:
		if rng.randf() < 0.45: continue
		var p := Vector2(ORIGIN + cell*STEP)+CENTER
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
	# Open slopes get occasional groups. Denser strips follow the lee of a grove.
	for z in range(ORIGIN.y,ORIGIN.y+SIZE.y,21):
		for x in range(ORIGIN.x,ORIGIN.x+SIZE.x,21):
			var p := Vector2(x,z)+Vector2(rng.randf(),rng.randf())*21.0
			var mass := density.get_noise_2dv(p)
			if mass < -0.24 or rng.randf() > 0.54+mass: continue
			_bank(centres,p,Vector2.from_angle(mass*2.8+0.32))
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
		var p := Vector2(ORIGIN + cell*STEP)+CENTER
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
	var side := axis.orthogonal()
	if rng.randf() < 0.5: axis = -axis
	var count := rng.randi_range(3,6)
	for i in count:
		var along: float = [0.0,1.64,-1.52,2.98,-2.73,4.28][i]
		var q := p + (axis*along + side*(rng.randf_range(-0.61,0.61)+0.08*along*along))*size
		if not _free(q,false): continue
		var s := size*(1.0-0.13*absf(along))*rng.randf_range(0.91,1.06)
		_detail("shrub",q,s,-axis.angle()+rng.randf_range(-0.53,0.53))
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
		_stamp(q,2.35*s,2,0.86)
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
	# Smaller cells than the tree batches keep the detailed leaves culled nearby.
	var groups: Dictionary = details[kind]
	var key := Vector2i((p/40.0).floor())
	if not groups.has(key): groups[key] = []
	var pos := Vector3(p.x,world.ground(p.x,p.y)-0.08,p.y)
	groups[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s),pos))

func _stones(p: Vector2, normal: Vector2) -> void:
	# Small, embedded stones on the shoulder, below step height.
	for i in rng.randi_range(3,7):
		var q := p + normal.orthogonal()*rng.randf_range(-2.5,2.5) + normal*rng.randf_range(-1.6,1.6)
		var h := world.ground(q.x,q.y)
		if h < 0.8 or world.blocked(q.x,q.y) or world.biome(q.x,q.y) != Geo.B.PLAINS: continue
		var k := Realms.cell(0,q.x,q.y)
		var s := rng.randf_range(0.10,0.58)
		var xf := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(s,s*0.63,s)),Vector3(q.x,h-0.08,q.y))
		if not gravel.has(k): gravel[k] = []
		gravel[k].append(xf)

func _scatter(mesh: Mesh, groups: Dictionary, distance := 112.0) -> void:
	for k in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = groups[k].size()
		for i in mm.instance_count: mm.set_instance_transform(i,groups[k][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = world.grove_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.surface.add_child(node)
		node.visibility_range_end = distance

func decorate() -> void:
	_scatter(SpringArt.mesh("flowers"),flowers)
	_scatter(SpringArt.mesh("rock"),gravel)
	for kind in details:
		var far := 124.0 if kind == "shrub" else 98.0 if kind == "ledge" else 64.0
		_scatter(SpringArt.mesh(kind),details[kind],far)
	var tower := SpringArt.standard(true,false)
	var lamp := SpringArt.standard(false,false)
	var cache := SpringArt.standard(false,true)
	var gold := SpringArt.mesh("gold")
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
		if not camp: continue
		for j in 12:
			var q := p + Vector2.from_angle(stop.id + j * TAU/12.0)*16.0
			if not _free(q,true): continue
			_place(gold,q,1.86,stop.id,420)
			break

func _place(mesh: Mesh, p: Vector2, s: float, angle: float, far: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = Vector3(p.x,world.ground(p.x,p.y),p.y)
	n.scale = Vector3.ONE * s
	n.rotation.y = angle
	n.material_override = world.grove_mat if s > 1.0 else world.prop_mat
	n.visibility_range_end = far
	world.surface.add_child(n)
