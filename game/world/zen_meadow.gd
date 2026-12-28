class_name ZenMeadow
## Flowering terraces. Keep the saved prop slots, including the camp cherries.
## Group tall plants on a few folds, leaving the other slopes for coloured turf.
var area: Springs
var world: World
var rng: RandomNumberGenerator
var roots: Array[Vector2] = []
var blooms := RandomNumberGenerator.new()
var flowering := {}

# The distance between the nearest two seeds leaves narrow seams between
# connected mounds. Bake this once for physics, ground, map and all grass LODs.
static func sculpt(a: Springs, heights: PackedFloat32Array) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 4037+Geo.map
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.frequency = 0.119
	noise.domain_warp_enabled = true
	noise.domain_warp_frequency = 0.042
	noise.domain_warp_amplitude = 5.6
	noise.domain_warp_fractal_type = FastNoiseLite.DOMAIN_WARP_FRACTAL_NONE
	var pads := noise.get_image(a.size_m.x*3/4,a.size_m.y,false,false,false)
	pads.resize(a.size_m.x,a.size_m.y,Image.INTERPOLATE_BILINEAR)
	a.pads = ImageTexture.create_from_image(pads)
	var town := Geo.town(a.region)
	var town_at: Vector2 = town.p
	var town_r: float = town.r+8
	var arena_at: Vector2 = a.arena.p
	var arena_r: float = a.arena.r+10
	var field := a.field
	var w := a.world
	var stride := int(GroundGrid.STEP)
	# The grid is aligned to the world, while generated region origins can be odd.
	for z in range(a.origin.y+posmod(-a.origin.y,stride),a.origin.y+a.size_m.y,stride):
		var row := int((z+Geo.HALF)/stride)
		if row<=0 or row>=GroundGrid.N-1: continue
		for x in range(a.origin.x+posmod(-a.origin.x,stride),a.origin.x+a.size_m.x,stride):
			var col := int((x+Geo.HALF)/stride)
			if col<=0 or col>=GroundGrid.N-1: continue
			var k := row*GroundGrid.N+col
			var y := heights[k]
			if y<0.05 or y>7.5: continue
			var uv := Vector2i(x,z)-a.origin
			var mask := field.get_pixelv(uv)
			if mask.r<0.88 or mask.a>0.0 or mask.g>0.0 or mask.b>0.18: continue
			var p := Vector2(x,z)
			var road := w.data.road(x,z)
			if road<=6.5: continue
			if p.distance_to(town_at)<town_r or p.distance_to(arena_at)<arena_r: continue
			if w.blocked(x,z) or w.biome(x,z)!=a.region: continue
			var margin := smoothstep(6.5,12.0,road)*smoothstep(0.88,1.0,mask.r)
			if margin<=0.0: continue
			var seam := pads.get_pixelv(uv).r
			var pad := smoothstep(0.012,0.205,seam)
			var basin := a.density.get_noise_2dv(p)
			var wet := (1.0-smoothstep(1.05,2.6,y))*smoothstep(-0.42,0.02,basin)
			var channel := 1.0-smoothstep(0.023,0.105,seam)
			# The lowest channels only wet the feet. Keep the swimming threshold
			# and the shore of deep water unchanged, including in saved worlds.
			var shift := (0.24*pad-0.069)*(1.0-smoothstep(2.6,7.5,y))-1.04*wet*channel
			heights[k] = maxf(-0.28,y+shift*margin*smoothstep(0.05,0.43,y))

# Once the roots have been seated, pull the dry flowers back from the
# flooded cuts. The shelves and their sides carry continuous turf.
static func dress_banks(a: Springs) -> void:
	for kind in ["cotton","shrub","spirea","fern"]:
		for group: Array in a.details.get(kind,{}).values():
			for i in range(group.size()-1,-1,-1):
				var xf: Transform3D = group[i]
				if xf.origin.y<0.075: group.remove_at(i)

func plant(a: Springs) -> void:
	area = a
	world = a.world
	rng = a.rng
	# A separate stream keeps all the established tree and trail positions.
	blooms.seed = 142903+Geo.map
	# A short lawn in the arena, with a graded margin beneath the ring of stones.
	a._stamp(a.arena.p,a.arena.r+6.0,3,1.0)
	_approach()
	_gardens()
	for cell in world.data.props:
		if Realms.layer(cell) != 0: continue
		if not Rect2(a.origin,a.size_m).intersects(Rect2(Realms.corner(cell),Vector2.ONE*Geo.CELL)): continue
		var types: Dictionary = world.data.props[cell]
		for kind in ["rock","toro","cherry","bamboo","bush"]:
			if types.has(kind): _grove(cell,types[kind],kind)
	for p in roots:
		# One side lush, one side open. The occasional solitary tree stays bare.
		if rng.randf() < 0.37: continue
		var d := Vector2.from_angle(rng.randf()*TAU)
		var foot := p+d*rng.randf_range(1.95,3.4)
		_patch(foot,d.orthogonal(),"fern",rng.randi_range(3,7),0.92)
		if rng.randf() < 0.48:
			_patch(foot+d*1.2,d.orthogonal(),"shrub",rng.randi_range(3,5),0.77)
			_patch(foot+d*2.4,d.orthogonal(),"spirea",4,1.04)
	# Off-centre pockets of white flowers connect the trail to the
	# banks. Leave long stretches with only grass on either side.
	for cell in a.trail_edges:
		if rng.randf() > 0.48: continue
		var normal: Vector2 = a.trail_edges[cell] * (1 if rng.randf()<0.5 else -1)
		var p := Vector2(a.origin+cell*a.STEP)+a.CENTER+normal*5.5
		if not a._free(p,false,true): continue
		_patch(p,normal.orthogonal(),"spirea" if rng.randf()<0.43 else "cotton",6,1.0)
	_terraces()

# The gate can move on a shuffled world. Follow its actual opening and
# finish at the first street, keeping the last few metres free of shrubs.
func _approach() -> void:
	var gate := ZenLandmarks.gate(world)
	if not gate.is_finite(): return
	var town: Vector2 = Geo.town(Geo.B.ZEN).p
	var axis := Vector2.ONE.normalized()
	if axis.dot(town-gate)<0.0: axis = -axis
	for dir: int in [-1,1]:
		for i in (54 if dir>0 and axis.dot(gate.direction_to(town))>0.95 else 13):
			var q := gate+axis*(dir*i)
			if world.biome(q.x,q.y)!=Geo.B.ZEN or world.blocked(q.x,q.y) or world.ground(q.x,q.y)<0.6: break
			area._stamp(q,3.05+0.26*cos(i*0.24),1)
			if Extras.road(world.data,q)<3.8: break

func _gardens() -> void:
	var town := Geo.town(Geo.B.ZEN)
	var boxes := world.data.boxes
	var beds: Array[Vector2] = []
	var sides: Array[Vector2] = []
	for i in range(0,boxes.size(),7):
		var p := Vector2(boxes[i],boxes[i+2])
		var width := boxes[i+3]
		var depth := boxes[i+5]
		if width<8 or width>11 or depth<7 or depth>9 or p.distance_to(town.p)>town.r+8: continue
		# Cut back the grass by the foundations. One flowering border follows
		# a side wall, so the doors and the front of each shop stay clear.
		area._stamp(p,minf(width,depth)*0.82,3,0.93)
		var side := Vector2.from_angle(-boxes[i+6])
		if side.dot(p-town.p)<0.0: side = -side
		beds.append(p+side*(width*0.5+2.6))
		sides.append(side)
	var layout := rng.state
	for i in beds.size():
		var q := beds[i]
		var side := sides[i]
		_patch(q,side.orthogonal(),"shrub",5,0.92)
		_patch(q+side*1.07,side.orthogonal(),"spirea",5,1.0)
	rng.state = layout

func _grove(cell: Vector2i, src: PackedFloat32Array, kind: String) -> void:
	var corner := Realms.corner(cell)
	var tall := kind in ["cherry","bamboo"]
	var bamboo := kind == "bamboo"
	var leader := Vector2.ZERO
	var left := 0
	var angle := 0.0
	for i in range(0,src.size(),6):
		var p := Vector2(src[i],src[i+2])
		if world.biome(p.x,p.y) != Geo.B.ZEN: continue
		var s := src[i+4]
		var local := Vector2i(p-Vector2(area.origin))
		var mask := area.field.get_pixelv(local)
		# Keep the landmarks and their hand-placed trees. A relocated plant
		# must stay in its own network cell, away from access routes.
		if mask.a < 0.02 and (tall or mask.g > 0.02):
			var score := -INF
			var member := false
			var original := p
			for j in 16:
				var nearby := left>0 and j<10
				var q := corner+Vector2(rng.randf(),rng.randf())*Geo.CELL
				if nearby:
					var d := Vector2.from_angle(angle+left*2.4+rng.randf_range(-0.56,0.56))
					q = leader+d*(rng.randf_range(3.5,6.3) if bamboo else rng.randf_range(6.4,10.2))
				elif j==10: q = original
				if Realms.cell(0,q.x,q.y)!=cell or not area._free(q,true) or area._cliff(q): continue
				var gap := area._spacing(q)
				if gap < (3.2 if bamboo else 5.4): continue
				var value := area.density.get_noise_2dv(q*0.53) + (2.0 if nearby else gap*0.028)
				if value <= score: continue
				score = value
				p = q
				member = nearby
			if score > -INF:
				if tall:
					if member:
						left -= 1
						s = rng.randf_range(0.72,1.14)
					else:
						leader = p
						angle = rng.randf()*TAU
						left = rng.randi_range(3,6) if bamboo else rng.randi_range(0,3)
						s = rng.randf_range(1.23,1.72)
				src[i] = p.x
				src[i+1] = world.ground(p.x,p.y)-0.14
				src[i+2] = p.y
				src[i+4] = s
		var key := Vector2i((p/area.TREE_GRID).floor())
		if not area.trunks.has(key): area.trunks[key] = []
		area.trunks[key].append(p)
		area._stamp(p,(3.4 if tall else 1.9)*s,2,0.92)
		if tall or kind == "rock": roots.append(p)

func _terraces() -> void:
	# Read the waterline from this map, including the low 0.8 m shelves.
	# A short fan of rushes on the wet side, irises just behind it, then
	# pockets of cotton grass on the drier terraces.
	for z in range(area.origin.y,area.origin.y+area.size_m.y,7):
		for x in range(area.origin.x,area.origin.x+area.size_m.x,7):
			var p := Vector2(x+rng.randf()*7.0,z+rng.randf()*7.0)
			var h := world.ground(p.x,p.y)
			if h<0.25 or h>3.7 and rng.randf()>0.18: continue
			if not area._free(p,false,true): continue
			var bank := area.density.get_noise_2dv(p)
			var up := Vector2(world.ground(p.x+3,p.y)-world.ground(p.x-3,p.y),
					world.ground(p.x,p.y+3)-world.ground(p.x,p.y-3)).normalized()
			if h<3.7 and up!=Vector2.ZERO and world.ground(p.x-up.x*7,p.y-up.y*7)<0.1:
				if bank < -0.21: continue
				_patch(p-up*0.75,up.orthogonal(),"reed",7,1.06)
				_patch(p+up,up.orthogonal(),"iris",rng.randi_range(4,9),1.03)
			elif bank>0.07 and area._spacing(p)>4.8:
				var d := Vector2.from_angle(0.42+bank)
				_patch(p,d,"cotton",rng.randi_range(5,10),1.09)
				if bank>0.31: _patch(p+d*5.1,d.rotated(-0.38),"cotton",5,0.84)

func _patch(p: Vector2, d: Vector2, kind: String, count: int, size: float) -> void:
	# Probe the shelf first. The usable width and centre set the size and
	# position of a colony, without moving the surrounding shrubs or reeds.
	var flower := kind in ["cotton","spirea","iris"]
	var centre := Vector2.ZERO
	var sites := 0
	var vigour := 0.0
	var turn := 0.0
	for j in count:
		var t := (j+0.5)/count
		var q := p+d*(count*0.72*(t-0.5)+rng.randf_range(-0.38,0.38))
		q += d.orthogonal()*(sin(t*3.4)*0.77+rng.randf_range(-0.94,0.94))
		if not area._free(q,false,true) or area._cliff(q) or area._spacing(q)<1.32: continue
		var variation := rng.randf_range(0.78,1.24)
		var angle := rng.randf_range(-0.42,0.42)
		if flower:
			centre += q
			sites += 1
			vigour += variation
			turn += angle
		else:
			area._detail(kind,q,size*variation*(1.12-t*0.38),-d.angle()+angle)
	if sites>0:
		_colony(centre/sites,d.rotated(turn/sites),kind,sites,size*vigour/sites)

# Two scales of fertility leave open turf between groups. Large colonies
# have a dense heart and uneven, lower neighbours on different sides.
func _colony(p: Vector2, axis: Vector2, kind: String, sites: int, size: float) -> void:
	if kind=="iris":
		_clump(p,axis,kind,sites+1,size,0.53)
		return
	# Break up the alignment of neighbouring patches on the open slopes.
	# Leave shoreline roots, gardens and the margins of the trail in place.
	if kind=="cotton" and world.ground(p.x,p.y)>3.7:
		var drift := Vector2(area.density.get_noise_2dv(p*2.05),
				area.density.get_noise_2dv(p*2.05+Vector2(104,37)))
		var q := p+drift*6.5
		if area._free(q,false) and not area._cliff(q) and area._spacing(q)>2.3:
			p = q
	var bank := area.density.get_noise_2dv(p)
	var local := area.density.get_noise_2dv(p*1.63+Vector2(47,93))
	var rich := smoothstep(-0.28,0.49,bank*0.54+local+0.17*blooms.randf())
	var weight := lerpf(0.75,3.83,rich)*blooms.randf_range(0.77,1.19)
	var count := clampi(roundi(sites*weight),3,36)
	var d := axis.rotated(blooms.randf_range(-1.32,1.32))
	if blooms.randf()<0.5: d = -d
	if kind=="cotton": size *= 0.81
	_clump(p,d,kind,count,size,lerpf(0.78,0.53,rich))
	if count<7: return
	var side := -1.0 if blooms.randf()<0.5 else 1.0
	var reach := sqrt(count)*0.61
	var heading := d.rotated(side*blooms.randf_range(0.24,1.33))
	var flank := p+heading*reach*blooms.randf_range(0.89,1.56)
	var n := roundi(count*blooms.randf_range(0.31,0.61))
	_clump(flank,heading.orthogonal(),kind,n,size*0.92,0.68)
	if count>=13 and blooms.randf()<0.83:
		# A separated accent leaves a wedge of unbroken turf. Measure
		# from the heart again so the groups never march along a line.
		var across := heading.rotated(-side*blooms.randf_range(1.10,2.30))
		var spot := p+across*reach*blooms.randf_range(1.39,2.35)
		_clump(spot,across,kind,blooms.randi_range(2,6),size*0.88,0.85)

# A lopsided, folded footprint with tight spacing at the centre. The outer
# few plants can escape the silhouette without forming a ring around it.
func _clump(p: Vector2, d: Vector2, kind: String, count: int, size: float, spacing: float) -> void:
	var radius := sqrt(count)*spacing
	var breadth := blooms.randf_range(0.57,0.96)
	var bend := blooms.randf_range(-0.52,0.52)
	var phase := blooms.randf()*TAU
	for i in count:
		var a := phase+2.40*i+blooms.randf_range(-0.41,0.41)
		var t := (i+blooms.randf_range(0.12,0.98))/count
		var r := sqrt(t)*(0.79+0.29*t)
		if t>0.84: r *= blooms.randf_range(1.0,1.56)
		var u := r*cos(a)
		var v := r*sin(a)*breadth*(1.0-0.30*u)+bend*u*u
		var q := p+(d*u+d.orthogonal()*v)*radius
		if not area._free(q,false,true) or area._cliff(q) or area._spacing(q)<1.32: continue
		if not _flower_room(q): continue
		var scale := size*blooms.randf_range(0.86,1.16)*(1.13-0.22*t)
		area._detail(kind,q,scale,-d.angle()+blooms.randf_range(-1.35,1.35))

# Neighbouring clusters may overlap, but the roots still need room on
# both sides of a grid boundary.
func _flower_room(p: Vector2) -> bool:
	const GAP := 0.38
	var key := Vector2i((p/GAP).floor())
	if flowering.has(key): return false
	for y in range(key.y-1,key.y+2):
		for x in range(key.x-1,key.x+2):
			var other: Vector2 = flowering.get(Vector2i(x,y),Vector2.INF)
			if p.distance_squared_to(other)<GAP*GAP: return false
	flowering[key] = p
	return true
