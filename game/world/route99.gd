## Route 99 keeps the baked roads, buildings and destructible IDs. The two
## abutments of the window are tested separately so the road stays open.
const Rock = preload("res://world/route_rock.gd")
const Flora = preload("res://world/route_flora.gd")
const Cover = preload("res://world/route_cover.gd")
const Talus = preload("res://world/route_talus.gd")
var lips: Array[Vector4] = [] # exposed edge x, z and outward normal x, z
var rubble_shade: ImageTexture
var trunks := PackedVector2Array()
const Sign = preload("res://world/route_sign.gd")
const SKINS := {"cactus":"saguaro","dead":"dragon","drybush":"sage","rock":"slab"}
const DESERT := Geo.B.DESERT
var outcrops: Array[Dictionary] = []
var signs: Array[Transform3D] = []
var trailer: Array[Transform3D] = []
var feet: Array[Vector3] = [] # x, z, radius of each lobe
var rng := RandomNumberGenerator.new()
var wash := Vector2.INF
var water_y := 0.0
var town: Dictionary
var area: Springs

static func skin(kind: String, variant: int) -> Mesh:
	return Rock.mesh(kind,variant) if kind=="slab" else Flora.mesh(kind,variant)

static func weight(a: Springs, eye: Vector3) -> float:
	var q := Vector2i(floori(eye.x),floori(eye.z))-a.origin
	if Geo.where(eye)!=0 or not Rect2i(Vector2i.ZERO,a.size_m).has_point(q): return 0.0
	return a.field.get_pixelv(q).r

func plan(w: World) -> void:
	area = w.springs.highway
	town = Geo.town(DESERT)
	rubble_shade = ImageTexture.create_from_image(Image.create_empty(area.size_m.x*2,area.size_m.y*2,false,Image.FORMAT_RG8))
	outcrops.clear()
	feet.clear()
	signs.clear()
	trailer.clear()
	rng.seed = 35099+Geo.map
	w.blk = w.blk.duplicate()
	# A shallow, seasonal watercourse only where both banks are clear.
	_find_wash(w)
	if wash.is_finite(): _carve(w)
	var lanes := _lanes(w)
	for lane in lanes:
		if _arch(w,lane): break
	for lane in lanes:
		_sign(w,lane)
		if signs.size()>=6: break
	# Link individual walls in staggered bands. Each band follows the
	# canyon instead of putting isolated, upright rocks on a square grid.
	if Geo.map==0:
		_band(w,Vector2(-568,-316),Vector2(0.30,0.95),6,1.54)
		_band(w,Vector2(-517,-314),Vector2(0.23,0.97),7,1.34,3)
		_band(w,Vector2(-655,-235),Vector2(0.22,0.98),5,1.71)
		_band(w,Vector2(-610,-248),Vector2(0.18,0.98),4,1.13,2)
		_river_wall(w)
	for i in 145:
		if outcrops.size()>=110: break
		var p := Vector2(area.origin)+Vector2(rng.randf(),rng.randf())*Vector2(area.size_m)
		if not area._free(p,false) or p.distance_to(town.p)<town.r+24: continue
		var axis := Vector2.from_angle(1.12+area.density.get_noise_2dv(p*0.19)*1.82)
		_band(w,p,axis,rng.randi_range(3,6),rng.randf_range(0.84,1.80))
	_outriders(w)
	_tables(w)
	_skyline(w)
	_reseat(w)
	if not outcrops.is_empty() and outcrops[0].kind=="arch":
		_layby(w,outcrops[0].xf)
	_groves(w)
	trunks.clear()
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		for type in ["cactus","dead"]:
			var g: PackedFloat32Array = w.data.props[cell].get(type,PackedFloat32Array())
			for i in range(0,g.size(),6):
				if w.biome(g[i],g[i+2])==DESERT: trunks.append(Vector2(g[i],g[i+2]))
	area.texture.update(area.field)

# One abandoned load on the approach to the window. Pick the side after
# the authored props are in place, and use the same grid as the pathfinder.
func _layby(w: World, arch: Transform3D) -> void:
	var nearby := PackedVector2Array()
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		for g: PackedFloat32Array in w.data.props[cell].values():
			for i in range(0,g.size(),6):
				var q := Vector2(g[i],g[i+2])
				if q.distance_squared_to(Vector2(arch.origin.x,arch.origin.z))<48*48:
					nearby.append(q)
	var frame := arch.basis.orthonormalized()
	for offset: float in [21,17,25,32,-20,-27]:
		for side: float in [-4,-8,-12,10,14,-16]:
			var anchor := arch.origin+frame.z*offset+frame.x*side
			var p := Vector2(floorf(anchor.x/2)*2+1,floorf(anchor.z/2)*2+1)
			if Extras.road(w.data,p)>16.0 or not _room(w,p,3.1) or not _spaced(p,nearby): continue
			var h := w.ground(p.x,p.y)
			var flat := true
			for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
				var q: Vector2 = p+axis*1.72
				if absf(w.ground(q.x,q.y)-h)>0.13: flat = false
			if not flat: continue
			var xf := Transform3D(frame.rotated(Vector3.UP,0.61),Vector3(p.x,h-0.035,p.y))
			trailer.append(xf)
			for dz in range(-1,2):
				for dx in range(-1,2):
					var rel := xf.basis.inverse()*Vector3(2*dx,0,2*dz)
					if absf(rel.x)<=1.47 and absf(rel.z)<=1.99:
						w.blk[(floori(p.y/2)+640+dz)*World.BLK+floori(p.x/2)+640+dx] = 1
			area._stamp(p,3.72,2,0.91)
			return

# A road candidate is a minimum in the baked distance field. The steepest
# rise across a 12 m chord estimates the normal even on a shuffled bend.
func _lanes(w: World) -> Array[Vector4]:
	var points: Array[Vector4] = []
	if Geo.map==0:
		points.append(Vector4(-543,-289,0.13,0))
		points.append(Vector4(-543,-281,0.12,0))
	for z in range(area.origin.y+14,area.origin.y+area.size_m.y-14,4):
		for x in range(area.origin.x+14,area.origin.x+area.size_m.x-14,4):
			var p := Vector2(x+1,z+1)
			if Extras.road(w.data,p)>1.3 or w.biome(p.x,p.y)!=DESERT: continue
			var d := p.distance_to(town.p)
			if d<town.r+22 or p.distance_to(area.arena.p)<area.arena.r+19: continue
			var best := 0.0
			var angle := 0.0
			for i in 12:
				var u := Vector2.from_angle(PI*i/12.0)*11.0
				var span := minf(Extras.road(w.data,p+u),Extras.road(w.data,p-u))
				if span>best:
					best = span
					angle = u.angle()
			if best>9.0:
				points.append(Vector4(p.x,p.y,angle,1+absf(d-172.0)))
	points.sort_custom(func(a: Vector4,b: Vector4): return a.w<b.w)
	return points

func _arch(w: World, lane: Vector4) -> bool:
	var p := Vector2(lane.x,lane.y)
	var crossway := Vector2.from_angle(lane.z)
	var scale := 1.30
	var a := p-crossway*12.6*scale
	var b := p+crossway*12.6*scale
	var r := 5.28*scale
	if not _room(w,a,r) or not _room(w,b,r): return false
	var h := w.ground(p.x,p.y)
	if absf(w.ground(a.x,a.y)-h)>2.8 or absf(w.ground(b.x,b.y)-h)>2.8: return false
	_place("arch",p,h,-lane.z,scale,scale)
	# The window is cut through a low tilted ridge. Extend its shoulders
	# in uneven steps, leaving the actual opening entirely free.
	var state := rng.state
	for sign_x: float in [-1.0,1.0]:
		var side: Vector2 = crossway*sign_x
		var along := Vector2(-crossway.y,crossway.x)
		for i in 3:
			var q := p+side*(26.0+12.0*i)+along*(2.5*sign_x-3.17*i)
			var size := 1.22-0.18*i
			if not _room(w,q,8.44*size): continue
			var angle := lane.z+0.36*cos(sign_x*0.92+1.25*i)
			var span := Vector2.from_angle(angle)*3.38*size
			var rise := (1.46-0.35*i)*(1.0-0.28*sign_x)
			_place("fin",q,w.ground(q.x,q.y),-angle,size,rise)
			outcrops.back().v = (1+i)%5 if sign_x<0 else (2+i)%5
			for center: Vector2 in [q-span,q,q+span]: _mark(w,center,3.7*size)
	rng.state = state
	_mark(w,a,r-0.9)
	_mark(w,b,r-0.9)
	# Put the first enamel shield on the near shoulder of the pass.
	for offset: float in [21.0,-21.0,14.0,-14.0]:
		var q := p+Vector2(-crossway.y,crossway.x)*offset
		if _sign(w,Vector4(q.x,q.y,lane.z,0)): break
	return true

func _sign(w: World, lane: Vector4) -> bool:
	var axis := Vector2.from_angle(lane.z)
	for d: float in [7.8,-7.8,9.0,-9.0]:
		var p := Vector2(lane.x,lane.y)+axis*d
		var dist := Extras.road(w.data,p)
		if dist<6.5 or dist>10.4 or not _room(w,p,1.0): continue
		var apart := true
		for s in signs:
			if Vector2(s.origin.x,s.origin.z).distance_to(p)<83.0: apart = false
		if not apart: continue
		var root := Vector3(p.x,w.ground(p.x,p.y),p.y)
		signs.append(Transform3D(Basis(Vector3.UP,-lane.z-0.15*signf(d)),root))
		return true
	return false

func _room(w: World, p: Vector2, r: float) -> bool:
	# Keep daylight and an open sight line between the old umbrella trees,
	# the young saguaros and the road at the north end of the cut.
	if Geo.map==0 and r>=1.1 and ((p-Vector2(-493,-201))*Vector2(0.81,1)).length()<22.0+r: return false
	if p.distance_to(town.p)<town.r+11+r or p.distance_to(area.arena.p)<area.arena.r+8+r: return false
	if not area._free(p,false) or _wash_dist(p)<r+5.0: return false
	for s in signs:
		if p.distance_to(Vector2(s.origin.x,s.origin.z))<r+2.0: return false
	var h := w.ground(p.x,p.y)
	for z in range(floori(p.y-r),ceili(p.y+r)+1,2):
		for x in range(floori(p.x-r),ceili(p.x+r)+1,2):
			var q := Vector2(x,z)
			if q.distance_squared_to(p)>r*r: continue
			if not area._free(q,false) or absf(w.ground(x,z)-h)>3.8: return false
	# Physical samples are relative to the formation. The navigation
	# raster snaps differently. A narrow spur must not claim a cell
	# centred on a trail just beyond the last physical sample.
	if r>1.0:
		for z in range(floori((p.y-r)/2),ceili((p.y+r)/2)):
			for x in range(floori((p.x-r)/2),ceili((p.x+r)/2)):
				var q := Vector2(2*x+1,2*z+1)
				if q.distance_squared_to(p)>r*r: continue
				var uv := Vector2i(q)-area.origin
				if not Rect2i(Vector2i.ZERO,area.size_m).has_point(uv): return false
				var c := area.field.get_pixelv(uv)
				if c.g>0.12 or c.a>0.12 or w.biome(q.x,q.y)!=DESERT or w.blocked(q.x,q.y): return false
	return true

func _river_wall(w: World) -> void:
	# A high broken back-stop beyond the last bend. Check the three
	# lobes against trails and crossings before claiming the ground.
	var state := rng.state
	for target in [Vector2(-648,-261),Vector2(-626,-271),Vector2(-615,-252)]:
		for i in 36:
			var p: Vector2 = target+Vector2.from_angle(i*2.4)*0.44*i
			var angle := 0.23+sin(i*1.83)*0.52
			var s := 2.33-0.027*i
			var span := Vector2.from_angle(angle)*s*3.54
			if not _room(w,p,4.45*s) or not _room(w,p-span,4.81*s) or not _room(w,p+span,4.81*s): continue
			_place("fin",p,w.ground(p.x,p.y),-angle,s,2.87)
			outcrops.back().v = 1 if target.x< -630 else 2
			for q: Vector2 in [p-span,p,p+span]: _mark(w,q,3.92*s)
			break
	rng.state = state

func _band(w: World, start: Vector2, axis: Vector2, count: int, size: float, crest := -1) -> void:
	var p := start
	var step := axis.normalized()
	if crest<0: crest = floori(absf(start.x*0.27+start.y*0.36))%count
	for i in count:
		var s := size*rng.randf_range(0.75,1.16)
		var yaw := step.angle()+rng.randf_range(-0.26,0.26)
		var spire := i==count-1 or rng.randf()<0.20
		var shift := Vector2.from_angle(yaw)*3.54*s
		var r := (2.66 if spire else 5.7)*s
		var q := p+step.orthogonal()*rng.randf_range(-2.2,2.2)
		# A high point with a descending shoulder, then low exposed beds.
		var relief := 1.0-smoothstep(0.0,2.7,absf(i-crest))
		var high := s*rng.randf_range(0.97,1.26)*(0.75+0.86*relief)
		if spire:
			high = minf(high,s*(1.13+0.24*relief))
			if _room(w,q,r):
				_place("spire",q,w.ground(q.x,q.y),-yaw,s,high)
				_mark(w,q,s*2.02)
		elif _room(w,q-shift,r) and _room(w,q+shift,r):
			_place("fin",q,w.ground(q.x,q.y),-yaw,s,high)
			_mark(w,q-shift,3.68*s)
			_mark(w,q+shift,3.68*s)
			_mark(w,q,3.90*s)
			if i==crest: outcrops.back().v = 1 if axis.x>0.28 else 3
			elif outcrops.back().v==1: outcrops.back().v = 2
		step = step.rotated(rng.randf_range(-0.34,0.34))
		p += step*s*(6.8 if spire else 12.2)

# Pick roomy sites along the former high contours. Long, broken silhouettes
# are assembled from actual meshes with the same faces used for collision.
func _skyline(w: World) -> void:
	var peaks: Array[Vector3] = []
	var used := PackedVector2Array()
	for z in range(area.origin.y+16,area.origin.y+area.size_m.y-16,12):
		for x in range(area.origin.x+16,area.origin.x+area.size_m.x-16,12):
			if w.biome(x,z)!=DESERT: continue
			var rise := GroundGrid.sample(w.data.heights,x,z)-w.ground(x,z)
			if rise>9.0: peaks.append(Vector3(x,z,rise))
	peaks.sort_custom(func(a: Vector3,b: Vector3): return a.z>b.z)
	var saved := rng.state
	for peak in peaks:
		var p := Vector2(peak.x,peak.y)
		if not area._free(p,false) or p.distance_to(town.p)<town.r+34: continue
		var gap := INF
		for other in used: gap = minf(gap,p.distance_squared_to(other))
		if gap<46.0*46.0: continue
		var direction := 0.46+area.density.get_noise_2dv(p*0.21)*2.32
		for j in 9:
			var s := (3.50-0.17*j)*clampf(peak.z/24,0.79,1.0)
			var yaw := direction+j*1.26
			var end := Vector2.from_angle(yaw)*s*3.53
			if not _room(w,p,s*4.53) or not _room(w,p+end,s*4.87) or not _room(w,p-end,s*4.87): continue
			var kind: int = [1,0,3,2,0][used.size()%5]
			var lift := (0.85+0.41*smoothstep(9,31,peak.z))*s
			_place("fin",p,w.ground(p.x,p.y),-yaw,s,lift)
			outcrops.back().v = kind
			for q: Vector2 in [p-end,p,p+end]: _mark(w,q,3.89*s)
			used.append(p)
			break
		if used.size()>=17: break
	rng.state = saved

# A few broad tables break up the narrower columns. Survey the entire
# footprint before occupying it, including where a trail crosses the rim.
func _tables(w: World) -> void:
	var targets: Array[Vector2] = []
	if Geo.map==0:
		targets = [Vector2(-598,-336),Vector2(-510,-370),Vector2(-674,-256),
				Vector2(-598,-188),Vector2(-442,-273),Vector2(-482,-145),
				Vector2(-491,-256),Vector2(-484,-292),Vector2(-462,-206)]
	else:
		for wall in outcrops:
			if wall.kind!="fin" or wall.v!=1: continue
			var o: Vector3 = wall.xf.origin
			targets.append(Vector2(o.x,o.z))
			if targets.size()==6: break
	var state := rng.state
	for i in targets.size():
		var angle := 0.45+1.94*area.density.get_noise_2dv(targets[i]*0.56)
		for j in 44:
			var shoulder := Geo.map==0 and i>=6
			var s := (2.17 if shoulder else 2.74)-0.019*j
			var p := targets[i]+Vector2.from_angle(j*2.4)*(0.83*j)
			var yaw := angle+0.28*sin(j*1.57)
			if shoulder: yaw = 1.14+0.37*sin(j*1.57+i)
			var span := Vector2.from_angle(yaw)*3.53*s
			if not _room(w,p,4.52*s) or not _room(w,p-span,5.08*s) or not _room(w,p+span,5.08*s): continue
			var h := w.ground(p.x,p.y)
			_place("fin",p,h,-yaw,s,s*(1.0 if i%2 else 1.17))
			outcrops.back().v = 0 if i%2 else 1
			if shoulder: outcrops.back().v = [3,0,2][i-6]
			for q: Vector2 in [p-span,p,p+span]: _mark(w,q,s*3.92)
			break
	rng.state = state

# Leave small and distant rocks isolated. A few surviving shoulders
# cluster on one flank of a taller tower, with a gap on its other side.
func _outriders(w: World) -> void:
	var count := outcrops.size()
	for i in count:
		var item := outcrops[i]
		if item.kind!="spire": continue
		var xf: Transform3D = item.xf
		var scale := xf.basis.x.length()
		if scale<1.05 or (i%3==1 and scale<1.33): continue
		var p := Vector2(xf.origin.x,xf.origin.z)
		var axis := Vector2(xf.basis.x.x,xf.basis.x.z).normalized()
		if i%2==1: axis = -axis
		var rise := xf.basis.y.length()
		for k in (2 if scale>1.36 else 1):
			var q := p+axis.rotated(0.45 if k else -0.14)*scale*(3.16+1.19*k)
			var s := scale*(0.67-0.24*k)
			if not _room(w,q,2.66*s) or absf(w.ground(q.x,q.y)-xf.origin.y)>1.05: continue
			_place("spire",q,w.ground(q.x,q.y),-axis.angle()+0.48,s,rise*(0.54-0.26*k))
			_mark(w,q,s*2.02)

func _place(kind: String, p: Vector2, h: float, yaw: float, s: float, sy: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(s,sy,s)),Vector3(p.x,h,p.y))
	outcrops.append({"kind":kind,"v":rng.randi_range(0,4),"xf":xf})

func _mark(w: World, p: Vector2, radius: float) -> void:
	feet.append(Vector3(p.x,p.y,radius))
	area._stamp(p,radius*1.43+1.5,2,0.74)
	for j in range(floori((p.y-radius+1280)/2),ceili((p.y+radius+1280)/2)):
		for i in range(floori((p.x-radius+1280)/2),ceili((p.x+radius+1280)/2)):
			if Vector2(i*2-1279,j*2-1279).distance_squared_to(p)<=radius*radius:
				w.blk[j*World.BLK+i] = 1

# Move only displaced natural props, without changing their cell, index,
# health or scale. The caller re-seats these original heights on the fine grid.
func _reseat(w: World) -> void:
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		var props: Dictionary = w.data.props[cell]
		var occupied := PackedVector2Array()
		for group: PackedFloat32Array in props.values():
			for j in range(0,group.size(),6):
				occupied.append(Vector2(group[j],group[j+2]))
		for type in SKINS:
			var g: PackedFloat32Array = props.get(type,PackedFloat32Array())
			for i in range(0,g.size(),6):
				var p := Vector2(g[i],g[i+2])
				if w.biome(p.x,p.y)!=DESERT: continue
				if _wash_dist(p)>1.5 and not w.blocked(p.x,p.y): continue
				for k in 95:
					var q := p+Vector2.from_angle(k*2.39996+g[i+5]*TAU)*(3.15+0.30*k)
					if Realms.cell(0,q.x,q.y)!=cell or _wash_dist(q)<1.85: continue
					if not area._free(q,false) or area._cliff(q): continue
					if not _spaced(q,occupied): continue
					g[i] = q.x
					g[i+1] = GroundGrid.sample(w.data.heights,q.x,q.y)
					g[i+2] = q.y
					occupied.append(q)
					break

func _spaced(q: Vector2, occupied: PackedVector2Array) -> bool:
	for other in occupied:
		if q.distance_squared_to(other)<7.3: return false
	for f in feet:
		if q.distance_to(Vector2(f.x,f.y))<f.z+1.65: return false
	return true

# Keep mature trees as the landmarks, and tuck a few of their neighbours
# onto one flank. Use the existing prop slots for every solid trunk so its
# streamed body, save ID and break effect stay with the visible tree.
func _groves(w: World) -> void:
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		var props: Dictionary = w.data.props[cell]
		if not props.has("dead") and not props.has("cactus"): continue
		var occupied := PackedVector2Array()
		for g: PackedFloat32Array in props.values():
			for j in range(0,g.size(),6): occupied.append(Vector2(g[j],g[j+2]))
		for type in ["dead","cactus"]:
			var src: PackedFloat32Array = props.get(type,PackedFloat32Array())
			var tree: bool = type=="dead"
			var leader := Vector2.INF
			var size := 1.0
			var angle := 0.0
			var left := 0
			for i in range(0,src.size(),6):
				var p := Vector2(src[i],src[i+2])
				if w.biome(p.x,p.y)!=DESERT: continue
				var seedling := false
				# Leave the distinct silhouettes at the stream and along the
				# pavement in place. Regroup neighbours on the same slope.
				var gap := p.distance_to(leader)
				if left>0 and gap>13.0 and gap<79.0 and Extras.road(w.data,p)>16.0 and _wash_dist(p)>12.0:
					for j in 9:
						var reach := (7.08 if tree else 4.13)+0.96*sin(j*2.3+src[i+3])
						var q := leader+Vector2.from_angle(angle+j*2.4)*reach
						# The occupancy list covers this cell only.
						if not Rect2(Realms.corner(cell),Vector2.ONE*Geo.CELL).grow(-3).has_point(q): continue
						if not area._free(q,true) or not _room(w,q,0.88): continue
						if _wash_dist(q)<3.6 or not _spaced(q,occupied) or area._cliff(q): continue
						if not area._free(q.lerp(leader,0.5),false): continue
						if absf(w.ground(q.x,q.y)-w.ground(leader.x,leader.y))>1.0: continue
						src[i] = q.x
						src[i+1] = GroundGrid.sample(w.data.heights,q.x,q.y)-0.12
						src[i+2] = q.y
						src[i+4] = size*(0.49+0.18*src[i+5])
						occupied.append(q)
						seedling = true
						left -= 1
						angle += 1.36
						break
				if seedling: continue
				# Scale the whole prop, including the collider. Protect the
				# travelled margins of roads and water, even on shuffled maps.
				var clear := area._free(p,false) and _wash_dist(p)>2.2
				if clear:
					if tree:
						src[i+4] = minf(1.84,src[i+4]*(1.37+0.15*src[i+5]))
					elif src[i+4]>0.92:
						# A few very tall columns make the broken groups readable
						# from across the wash. Shorter stems stay in the gaps.
						src[i+4] *= 1.05+0.18*src[i+5]
				leader = p
				angle = src[i+3]
				size = src[i+4]
				left = 0
				if clear and size>(1.12 if tree else 1.08):
					left = 2 if src[i+5]>0.64 else 1


# A perched pool has a constant waterline. Only its surveyed bed is
# displaced, and the heightfield, player collision and plants all follow it.
func _wash_dist(p: Vector2) -> float:
	if not wash.is_finite(): return INF
	var z := clampf(p.y-wash.y,-29.0,29.0)
	var dx := 3.28*sin(0.145*z)+1.93*sin(0.24*z+0.83)
	return p.distance_to(wash+Vector2(dx,z))-(4.22+0.92*sin(z*0.23-0.70)+0.64*sin(0.39*z))

func _find_wash(w: World) -> void:
	for i in 560:
		wash = Vector2(area.origin)+Vector2(rng.randf(),rng.randf())*Vector2(area.size_m)
		if Geo.map==0 and i==0: wash = Vector2(-632,-216)
		wash = wash.round()
		water_y = w.ground(wash.x,wash.y)-0.12
		if water_y<2.0 or water_y>15.0 or not area._free(wash,false): continue
		if wash.distance_to(town.p)<town.r+46 or wash.distance_to(area.arena.p)<area.arena.r+46: continue
		var clear := true
		for dz in range(-32,33,4):
			for dx in range(-8,9,4):
				var p := wash+Vector2(dx,dz)
				if _wash_dist(p)>3.7: continue
				if absf(w.ground(p.x,p.y)-water_y)>3.28 or not area._free(p,false):
					clear = false
					break
			if not clear: break
		if clear: return
	wash = Vector2.INF

func _carve(w: World) -> void:
	# Cover the same 44 x 88 m on the height grid, independent of the 2 m
	# road and building cells. Include the world offset before rounding.
	var lo := Vector2i(((wash+Vector2.ONE*Geo.HALF-Vector2(22,44))/GroundGrid.STEP).ceil())
	var hi := Vector2i(((wash+Vector2.ONE*Geo.HALF+Vector2(22,44))/GroundGrid.STEP).floor())
	for z in range(maxi(0,lo.y),mini(GroundGrid.N,hi.y+1)):
		for x in range(maxi(0,lo.x),mini(GroundGrid.N,hi.x+1)):
			var p := Vector2(x,z)*GroundGrid.STEP-Vector2.ONE*Geo.HALF
			var d := _wash_dist(p)+0.51*area.density.get_noise_2dv(p*5.4)
			if d>9.5 or not area._free(p,false): continue
			var k := z*GroundGrid.N+x
			var shoulder := 0.68+0.29*area.density.get_noise_2dv(p*2.9)
			var y := water_y+lerpf(-0.36,shoulder,smoothstep(-1.87,3.8,d))
			w.H[k] = lerpf(y,w.H[k],smoothstep(3.24,9.5,d))
			if d<4.6: area._stamp(p,3.8,2,1.0-smoothstep(0.4,5.2,d))

func _pool(w: World) -> void:
	var tile := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(29,78)
	tile.mesh = plane
	tile.position = Vector3(wash.x,water_y,wash.y)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/route_pool.gdshader")
	mat.set_shader_parameter("center",wash)
	tile.material_override = mat
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.surface.add_child(tile)

func build(w: World) -> void:
	var rocks := {}
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	w.surface.add_child(body)
	for item in outcrops:
		await w.breathe()
		var key: String = item.kind+str(item.v)
		if not rocks.has(key):
			rocks[key] = Rock.mesh(item.kind,item.v)
		var instance := MeshInstance3D.new()
		instance.mesh = rocks[key]
		instance.transform = item.xf
		instance.visibility_range_end = 525.0
		w.surface.add_child(instance)
		_solid(body,instance)
		if item.kind=="arch":
			var flag := MeshInstance3D.new()
			flag.mesh = Sign.pennant()
			flag.material_override = w.prop_mat
			flag.transform = instance.transform.translated_local(Vector3(-8.62,15.85,0.24))
			flag.visibility_range_end = 250.0
			w.surface.add_child(flag)
	await _scree(w,body)
	for xf in trailer:
		var cart := MeshInstance3D.new()
		cart.mesh = preload("res://world/route_trailer.gd").mesh()
		cart.transform = xf
		cart.visibility_range_end = 158.0
		w.surface.add_child(cart)
		var hull := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.8,1.32,2.68)
		hull.shape = box
		hull.transform = xf.translated_local(Vector3(0,0.57,0.25))
		body.add_child(hull)
	var shield := Sign.mesh()
	for xf in signs:
		var node := MeshInstance3D.new()
		node.mesh = shield
		node.transform = xf
		node.material_override = w.prop_mat
		node.visibility_range_end = 210.0
		w.surface.add_child(node)
	if wash.is_finite(): _pool(w)
	await _scatter(w)

func _solid(body: StaticBody3D, node: MeshInstance3D) -> void:
	# Bake non-uniform ridge scales into the triangles, not the shape node.
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(node.transform*node.mesh.get_faces())
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

# A broken apron of slumped ledges attaches each outcrop to the actual
# slope. Give the larger steps the same walkable collision as the cliffs.
func _scree(w: World, body: StaticBody3D) -> void:
	lips.clear()
	var tiles := {}
	var saved := rng.state
	await _shelves(w,tiles)
	rng.state = saved
	for f in feet:
		await w.breathe()
		var p := Vector2(f.x,f.y)
		var key := Vector2i((p/64.0).floor())
		if not tiles.has(key): tiles[key] = Mk.new()
		var m: Mk = tiles[key]
		# Talus fans taper in one direction and leave much of the cliff
		# exposed. The long edges follow the outcrop instead of a ring.
		var phase := rng.randf()*TAU
		var radius := minf(2.38,f.z*0.46)*rng.randf_range(0.68,1.16)
		var count := rng.randi_range(2,6)
		for i in count:
			var t := float(i)/count
			var a := phase+t*1.67+rng.randf_range(-0.19,0.19)
			var d := Vector2.from_angle(a)
			var q := p+d*(f.z+radius*(0.24+t*0.72)+0.42)
			if not area._free(q,false) or _wash_dist(q)<1.5 or area._cliff(q): continue
			var width := radius*(1.13-t)*rng.randf_range(0.82,1.21)
			var height := width*rng.randf_range(0.34,0.94)
			var base := q-d*width*0.29
			if _near_trunk(base,width*1.20+0.35): continue
			var lip := base+d*width*0.74
			if width>0.55: lips.append(Vector4(lip.x,lip.y,d.x,d.y))
			m.at(Vector3(base.x,w.ground(base.x,base.y),base.y),Vector3(0,-a+1.34,0))
			Rock._bed(m,rng,Vector2.ZERO,Vector2(width*1.19,width*0.73),height,1.33,8,0.28)
			area._stamp(base,width*1.42,2,0.43)
			area._stamp(base,width*0.83,3,0.9)
	for m: Mk in tiles.values():
		await w.breathe()
		if m.v.is_empty(): continue
		var node := MeshInstance3D.new()
		node.mesh = m.mesh()
		node.material_override = Rock.material()
		node.visibility_range_end = 238.0
		w.surface.add_child(node)
		_solid(body,node)

func _near_trunk(p: Vector2, reach: float) -> bool:
	for tree in trunks:
		if tree.distance_squared_to(p)<reach*reach: return true
	return false

# The foot of a wall breaks into long, overlapping ledges. Follow its local
# strike and leave gaps, especially where a path or a wash cuts across it.
func _shelves(w: World, tiles: Dictionary) -> void:
	for item in outcrops:
		await w.breathe()
		if item.kind!="fin": continue
		var xf: Transform3D = item.xf
		var p := Vector2(xf.origin.x,xf.origin.z)
		var scale := xf.basis.x.length()
		var axis := Vector2(xf.basis.x.x,xf.basis.x.z).normalized()
		var side := axis.orthogonal()*(1.0 if rng.randf()<0.5 else -1.0)
		var along := rng.randf_range(-1.35,1.35)
		var drop := rng.randf_range(1.17,1.94)
		var cut := rng.randf_range(-0.19,0.19)
		for k in (10 if scale>1.08 else 5):
			var j := k%5
			var dir := side if k<5 else -side
			var lower := j>2
			var x := (j-3.5)*3.5 if lower else (j-1.0)*3.81
			var offset := (5.37 if lower else 3.98)+rng.randf_range(-0.32,0.39)
			var q := p+(dir*(offset+x*cut)+axis*(x+along))*scale
			var size := scale*(0.75 if lower else 1.0)
			if area._cliff(q) or _wash_dist(q)<2.9+size*2.7: continue
			if Extras.road(w.data,q)<7.7+size*2.85: continue
			# The inner edge is embedded in the blocked cliff. Check the
			# exposed rim instead, including the ends of the step.
			var end := axis*size*2.22
			var rim := q+dir*size*1.23
			if _near_trunk(q,size*2.89+0.35): continue
			if not area._free(rim,false) or not area._free(rim-end,false) or not area._free(rim+end,false): continue
			var base := w.ground(q.x,q.y)
			var lip := q+dir*size*1.62
			lips.append(Vector4(lip.x,lip.y,dir.x,dir.y))
			if size>1.0:
				var split := lip+axis*size*(1.82 if k%2 else -1.74)
				lips.append(Vector4(split.x,split.y,dir.x,dir.y))
			var h := size*drop*(0.48 if lower else 1.0)*rng.randf_range(0.76,1.18)
			var key := Vector2i((q/64.0).floor())
			if not tiles.has(key): tiles[key] = Mk.new()
			var m: Mk = tiles[key]
			m.at(Vector3(q.x,base,q.y),Vector3(0,-axis.angle()+cut+rng.randf_range(-0.11,0.11),0))
			Rock._bed(m,rng,Vector2.ZERO,Vector2(2.74,1.58)*size,h,2.54,11,0.18,Vector2(0.03,0.08))
			area._stamp(q,size*2.21,2,0.44)
			for shift: float in [-1,0,1]:
				area._stamp(q+axis*size*shift*1.56,size*1.39,3,0.94)

# Scatter larger shrubs only at the sheltered ends of the grass drifts.
func _plantings(w: World) -> Dictionary:
	var groups := {}
	var nurses: Array[Vector4] = []
	var roots: Array[Vector3] = []
	var shrubs: Array[Vector3] = []
	_grass_clearings(w)
	for type in ["pear","sage","straw","yucca","chips","thorn","bunch","offshoot",
			"ocotillo","shale","barrel","column","brush","gold","mane","runner"]: groups[type] = []
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		await w.breathe()
		for type in SKINS:
			var g: PackedFloat32Array = w.data.props[cell].get(type,PackedFloat32Array())
			for i in range(0,g.size(),6):
				var p := Vector2(g[i],g[i+2])
				if w.biome(p.x,p.y)!=DESERT: continue
				var size := g[i+4]
				if type=="rock":
					area._stamp(p,2.94*size,2,0.71)
				else:
					# Saved shrubs share the same root pass as the decorative ones.
					var width := 1.43 if type=="dead" else 1.08 if type=="cactus" else 0.52
					roots.append(Vector3(p.x,p.y,width*size))
					if type=="drybush": shrubs.append(Vector3(p.x,p.y,size))
				if type=="dead" or type=="cactus":
					nurses.append(Vector4(p.x,p.y,size if type=="dead" else -size,g[i+3]))
				else:
					_patch(w,groups,p,3 if type=="drybush" else 8,size)
	for foot in feet:
		await w.breathe()
		var p := Vector2(foot.x,foot.y)
		var wind := rng.randf()*TAU
		for i in 2:
			var q := p+Vector2.from_angle(wind+rng.randf_range(-1.75,1.75))*(foot.z+2.31)
			_patch(w,groups,q,rng.randi_range(6,15),0.97)
	if wash.is_finite():
		for i in 161:
			var p := wash+Vector2(rng.randf_range(-13,13),rng.randf_range(-35,35))
			var edge := _wash_dist(p)
			if edge<1.3 or edge>7.5: continue
			var shelter := area.density.get_noise_2dv(p*3.1)
			if shelter < -0.12: continue
			_put(w,groups,"straw",p,rng.randf_range(0.65,1.16))
			if shelter>0.04 and rng.randf()<0.58:
				_patch(w,groups,p,rng.randi_range(5,10),rng.randf_range(0.75,1.1))
	# Weathering follows the actual asphalt even on a new map.
	for j in range(area.origin.y,area.origin.y+area.size_m.y,6):
		await w.breathe()
		for i in range(area.origin.x,area.origin.x+area.size_m.x,6):
			var p := Vector2(i+rng.randf()*6,j+rng.randf()*6)
			if w.biome(p.x,p.y)!=DESERT: continue
			var road := Extras.road(w.data,p)
			if road<6 or road>14 or area.density.get_noise_2dv(p)<-0.09: continue
			_patch(w,groups,p,rng.randi_range(5,12),rng.randf_range(0.69,1.06))
	# Taller, wind-pruned bushes grow in twos and threes in the lee of a
	# rock. Keep larger gaps between them than between the grasses.
	for foot in feet:
		var p := Vector2(foot.x,foot.y)
		var lee := Vector2.from_angle(rng.randf_range(-0.95,0.46))
		var q := p+lee*(foot.z+1.93)
		_scrub(w,groups,q,lee)
	for xf in trailer:
		var p := Vector2(xf.origin.x,xf.origin.z)
		_scrub(w,groups,p+Vector2(-1.5,0.8),Vector2.LEFT)
		_patch(w,groups,p+Vector2(0.8,-1.5),17,1.12)
	await _long_grass(w,groups)
	for plant in nurses: await w.breathe(); _understorey(w,groups,plant)
	if wash.is_finite(): _banks(w,groups)
	var talus := Talus.new()
	var deposits := await talus.collect(w,feet,lips,roots)
	_rock_gardens(w,groups,talus.pockets)
	await Cover.new().grow(w,area,groups,roots,shrubs)
	await talus.finish(groups,roots)
	for key in deposits: groups[key] = deposits[key]
	return groups

# A sheltered pocket beside a fan gets a dark core of leaf and stem.
# Smaller groups of the same species follow its contour across the gravel.
func _rock_gardens(w: World, groups: Dictionary, pockets: Array[Vector4]) -> void:
	var occupied := {}
	for v in pockets:
		var p := Vector2(v.x,v.y)
		var tile := Vector2i((p/6.4).floor())
		if occupied.has(tile) or not area._free(p,false): continue
		occupied[tile] = true
		var d := Vector2(v.z,v.w)
		var side := d.orthogonal()
		var size := rng.randf_range(0.78,1.23)
		var spring := _wash_dist(p)<16
		var plant := "yucca" if rng.randf()<0.38 else "brush"
		_put(w,groups,plant,p,size)
		_put(w,groups,"bunch",p+d*0.62,size*1.36)
		_put(w,groups,"ocotillo" if spring else "thorn",p+side*0.63,size*0.84)
		for j in 4:
			var q := p+d*(0.81+0.54*j)+side*(sin(j*1.34)*0.57+rng.randf_range(-0.41,0.41))
			var kind := "sage" if j<2 else "straw"
			if j==0 and rng.randf()<0.31: kind = "pear"
			_put(w,groups,kind,q,size*(1.14-0.15*j))

func _scatter(w: World) -> void:
	await _draw_plantings(await _plantings(w))

func _draw_plantings(groups: Dictionary) -> void:
	for type in groups:
		if groups[type].is_empty(): continue
		if type is int:
			await area._scatter(Rock.pebble(type),{0:groups[type]},82.0,false,true,Rock.material())
			continue
		if type in ["sage","yucca"]:
			var ages := [[],[],[]]
			for xf: Transform3D in groups[type]:
				var s := xf.basis.x.length()
				ages[0 if s>=1.01 else 1 if s<0.66 else 2].append(xf)
			for age in ages.size():
				if not ages[age].is_empty():
					await area._scatter(Flora.mesh(type,age),{0:ages[age]},54.0 if age==1 else 84.0,true)
			continue
		var mesh: Mesh
		match type:
			"chips": mesh = _chips()
			"shale": mesh = _shale()
			"column": mesh = Flora.mesh("saguaro",3)
			_: mesh = Flora.mesh(type,0)
		var dist := 84.0 if type in ["pear","thorn","ocotillo","shale","brush"] else 48.0
		if type=="runner": dist = 58.0
		if type in ["offshoot","column"]: dist = 115.0
		if type=="bunch": dist = 42.0
		if type=="mane": dist = 38.0
		var shadows: bool = type in ["column","offshoot","brush","pear","shale","barrel"]
		await area._scatter(mesh,{0:groups[type]},dist,type not in ["chips","shale"],shadows)
	area.texture.update(area.field)

# Low shelves on alternate dry banks. Always measure from the current
# waterline. Keep the outer blade of the rock well back from the ford.
func _banks(w: World, groups: Dictionary) -> void:
	for bar in [Vector3(-26,1,0.97),Vector3(-17,-1,1.21),Vector3(-12,-1,0.78),
			Vector3(-4,1,1.05),Vector3(7,1,1.42),Vector3(13,-1,0.96),Vector3(25,1,0.86)]:
		var z: float = bar.x
		var scale: float = bar.z
		var axis := Vector2(bar.y,0)
		var along := Vector2(0,bar.y)
		var centre := wash+Vector2(3.28*sin(0.145*z)+1.93*sin(0.24*z+0.83),z)
		var p := centre+axis*(3.18-_wash_dist(centre))
		_put(w,groups,"shale",p,scale*1.39)
		_put(w,groups,"brush",p+axis*0.72+along*0.57,scale*1.16)
		_put(w,groups,"ocotillo",p+axis*1.22-along*0.61,scale*1.12)
		_put(w,groups,"yucca",p-along*1.12,scale*1.36)
		_put(w,groups,"gold",p-axis*0.76-along*0.43,scale)
		if scale>1.0:
			_put(w,groups,"shale",p+along*1.51,scale*0.85)
			_put(w,groups,"pear",p+along*1.78+axis*0.58,scale*1.01)
			_put(w,groups,"thorn",p+axis*2.03+along*1.65,scale*1.17)
		for i in 9:
			var t := float(i)/8.0
			var q := p+along*(1.22+1.84*t)+axis*rng.randf_range(-1.39,0.46)
			var tuft := "mane" if i==0 else "bunch" if i<3 else "straw"
			_put(w,groups,tuft,q,scale*(1.03-0.42*t))

# Put the highest secondary growth on a shoulder with room to spread.
# The shorter wing curves back toward the main stem. Expose the other
# side of the trunk, even in the richest stands.
func _understorey(w: World, groups: Dictionary, plant: Vector4) -> void:
	var p := Vector2(plant.x,plant.y)
	var tree := plant.z>0
	var size := clampf(absf(plant.z),0.67,1.49)
	var axis := Vector2.from_angle(plant.w)
	var spread := (1.32 if tree else 1.04)*size
	var mature := size>(1.12 if tree else 1.02)
	var patch := area.density.get_noise_2dv(p*1.73)
	var rich := mature or (tree and patch>0.0)
	var hand := 1.0 if sin(plant.w*3.0)>0.0 else -1.0
	var best := -1
	for i in 5:
		var d := Vector2.from_angle(plant.w+2.4*i)
		var score := 0
		for j in 3:
			var q := p+d.rotated(hand*(0.67*j-0.57))*spread*(1.03+0.64*j)
			if area._free(q,false) and _wash_dist(q)>2.3 and not area._cliff(q): score += 1
		if score>best:
			best = score
			axis = d
		if best==3: break
	if best==0: return
	var side := -axis.orthogonal()*hand
	var ledge := p+(axis-side*0.54)*spread
	var lee := p+(axis*0.81+side*1.04)*spread
	if rich:
		_put(w,groups,"shale",ledge,minf(size*1.12,1.46))
		_put(w,groups,"brush",ledge+axis*0.54+side*0.53,size*1.14)
		_put(w,groups,"thorn",lee+side*0.42,size*0.92)
		_put(w,groups,"pear",ledge-side*1.02,size*1.04)
		if patch>0.0 or tree:
			_put(w,groups,"ocotillo",lee-axis*0.48,size*0.91)
		if tree:
			var shoot := p+(axis*1.64-side*1.39)*spread
			_put(w,groups,"offshoot",shoot,size*0.96)
			_put(w,groups,"yucca",shoot+side*0.91,size*0.94)
			_put(w,groups,"sage",shoot-axis*0.74,size)
		if not tree or patch>0.11:
			# Straight young stems at different ages. Leave some families
			# with a single juvenile, others with two close together.
			var stem := p+(axis*1.13+side*1.73)*spread
			_put(w,groups,"column",stem,minf(1.05,size*0.78))
			if patch>0.0:
				_put(w,groups,"column",stem+axis*0.53+side*0.57,size*0.38)
		# Stagger the low accents, in pairs with an occasional third.
		var lip := ledge-axis*0.78-side*0.58
		if not tree or patch>0.11:
			_put(w,groups,"barrel",lip,size*0.91)
			_put(w,groups,"barrel",lip-axis*0.37-side*0.31,size*0.57)
			if patch>0.19:
				_put(w,groups,"barrel",lip+axis*0.25-side*0.51,size*0.64)
		if tree or patch<0.0:
			_put(w,groups,"gold",lee-axis*0.92,size*1.19)
			_put(w,groups,"gold",lee-axis*1.28+side*0.54,size*0.88)
	elif tree or patch>0.14:
		_put(w,groups,"brush",ledge,size*1.21)
		_put(w,groups,"pear",lee,size*1.16)
	# Narrow tails of short grass tie both groups into the soil.
	for i in (18 if rich else 7):
		var t := float(i)/(18.0 if rich else 7.0)
		var wing := ledge if i%3 else lee
		var q := wing+(side*rng.randf_range(-1.54,1.48)+axis*rng.randf_range(-1.15,0.97))*(0.64+t)
		if q.distance_squared_to(p)<0.51*size*size: continue
		var s := (1.21-0.56*t)*size*rng.randf_range(0.76,1.24)
		var kind := "sage" if i<3 else "bunch" if i<6 and rich else "straw"
		if i==3 and mature and (tree or patch>0.03): kind = "mane"
		_put(w,groups,kind,q,s)
	if tree and rich:
		var fringe := p-axis*1.38*size
		_put(w,groups,"pear",fringe,size*0.89)
		_put(w,groups,"sage",fringe+side*0.54,size*0.92)
		_put(w,groups,"gold",fringe-axis*0.63,size*1.12)
		_put(w,groups,"gold",fringe-axis*0.28+side*0.96,size*0.85)

func _shale() -> Mesh:
	var m := Mk.new()
	Rock._bed(m,rng,Vector2.ZERO,Vector2(0.62,0.41),0.29,0.48,8,0.33,Vector2(0.24,-0.19))
	Rock._bed(m,rng,Vector2(0.43,0.25),Vector2(0.36,0.29),0.17,0.39,7,0.32,Vector2(0.38,0.06))
	Rock._bed(m,rng,Vector2(-0.55,0.13),Vector2(0.24,0.19),0.12,0.33,6,0.27,Vector2(0.16,0.31))
	return m.mesh()

# A narrow swathe can have two or three overlapping crowns with a
# trail of shorter blades. Their roots also seed the continuous grass.
func _long_grass(w: World, groups: Dictionary) -> void:
	var sites := {}
	for xf in trailer:
		var p := Vector2(xf.origin.x,xf.origin.z)
		_colony(w,groups,sites,p+Vector2(1.94,1.14),1.11,-0.76)
		_colony(w,groups,sites,p+Vector2(-1.40,-2.20),0.91,0.19)
	if Geo.map==0:
		# Wind pockets at the two bends into the cut. The openings between
		# them remain bare all the way from the shoulder to the rock shelf.
		for bank in [Vector4(-547.6,-254.2,1.22,0.34), Vector4(-550,-251,1.03,0.82),
				Vector4(-489.5,-243,1.28,0.19), Vector4(-481,-247,1.15,-1.05),
				Vector4(-496,-251,0.92,0.43), Vector4(-498,-247,1.18,-0.23),
				Vector4(-490,-216.1,1.25,0.46),Vector4(-486.7,-214,0.97,0.3)]:
			_colony(w,groups,sites,Vector2(bank.x,bank.y),bank.z,bank.w)
	if wash.is_finite():
		# Offset lobes give the two banks different runs of tall reeds.
		# Leave long, empty entry points where the river changes direction.
		for m in [Vector3(-28,-1,1.23), Vector3(-24,1,1.11), Vector3(-21,1,0.92),
				Vector3(-17,-1,1.31), Vector3(-14,-1,1.09), Vector3(-8,1,1.18),
				Vector3(-4,1,1.39), Vector3(-2,-1,0.85), Vector3(5,-1,1.32),
				Vector3(8,-1,1.08), Vector3(13,1,1.16), Vector3(17,1,1.30),
				Vector3(20,1,0.93), Vector3(22,-1,1.27), Vector3(25,-1,1.16),
				Vector3(29,1,1.21)]:
			var z: float = m.x
			var x := 3.28*sin(0.145*z)+1.93*sin(0.24*z+0.83)
			var axis := Vector2(m.y,0)
			var p := wash+Vector2(x,z)
			var edge := -_wash_dist(p)
			for offset: float in [2.45,3.35,4.36,5.36]:
				if _colony(w,groups,sites,p+axis*(edge+offset),m.z,1.46+0.48*sin(z*0.63)): break
	for foot in feet:
		var p := Vector2(foot.x,foot.y)
		var theta := rng.randf()*TAU
		for i in 3:
			var a := theta+i*2.4
			var q := p+Vector2.from_angle(a)*(foot.z+2.53)
			if _colony(w,groups,sites,q,rng.randf_range(0.78,1.31),a+1.46): break
	for j in range(area.origin.y,area.origin.y+area.size_m.y,11):
		await w.breathe()
		for i in range(area.origin.x,area.origin.x+area.size_m.x,11):
			var p := Vector2(i+rng.randf()*11,j+rng.randf()*11)
			if w.biome(p.x,p.y)!=DESERT: continue
			var road := Extras.road(w.data,p)
			var knot := area.density.get_noise_2dv(p*2.1)
			if knot<(0.01 if road<15.0 else 0.35): continue
			_colony(w,groups,sites,p,rng.randf_range(0.76,1.27),knot+0.24)

func _colony(w: World, groups: Dictionary, sites: Dictionary, p: Vector2, size: float, angle: float) -> bool:
	var cell := Vector2i((p/4.0).floor())
	if sites.has(cell) or not area._free(p,false) or area._cliff(p): return false
	if _wash_dist(p)<1.54 or area.field.get_pixelv(Vector2i(p.floor())-area.origin).b>0.78: return false
	var first: int = groups.bunch.size()
	var tall: int = groups.mane.size()
	var count := 7 if size>1.12 else 5 if size>0.98 else 3
	var dir := Vector2.from_angle(angle)
	var curl := rng.randf_range(-0.62,0.62)
	for i in count+11:
		var t := sqrt(float(i)/(count+11))
		var a := i*2.4+rng.randf_range(-0.34,0.34)
		var u := cos(a)*t*2.25
		var v := sin(a)*t*1.12+curl*u*u*0.31
		var q := p+(dir*u+dir.orthogonal()*v)*size
		var scale := size*rng.randf_range(0.86,1.21)*(1.10-0.52*t*t)
		var kind := "bunch" if i<count else "straw"
		if i==0 or (size>1.12 and i<=2): kind = "mane"
		_put(w,groups,kind,q,scale)
	if groups.bunch.size()==first and groups.mane.size()==tall: return false
	sites[cell] = true
	for i in range(tall,groups.mane.size()):
		var xf: Transform3D = groups.mane[i]
		area._stamp(Vector2(xf.origin.x,xf.origin.z),1.82*size,2,0.91)
	for i in range(first,groups.bunch.size()):
		var xf: Transform3D = groups.bunch[i]
		area._stamp(Vector2(xf.origin.x,xf.origin.z),2.04*size,2,0.90)
	return true

func _scrub(w: World, groups: Dictionary, p: Vector2, axis: Vector2) -> void:
	_put(w,groups,"thorn",p,rng.randf_range(0.84,1.33))
	for i in 4:
		var q := p+axis.rotated(rng.randf_range(-1.73,1.73))*rng.randf_range(0.57,1.86)
		_put(w,groups,"sage" if i<2 else "straw",q,rng.randf_range(0.92,1.57))

# Alpha is read by both blade placement and the soil below it. Keep the
# waterline clear even on the low side of a sloping, triangulated bank.
func _grass_clearings(w: World) -> void:
	for site: Dictionary in [town,area.arena]:
		area._stamp(site.p,site.r*1.25,3)
	if not wash.is_finite(): return
	var rect := Rect2i(Vector2i(wash)-area.origin-Vector2i(17,40),Vector2i(34,80))
	rect = rect.intersection(Rect2i(Vector2i.ZERO,area.size_m))
	for z in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var p := Vector2(area.origin)+Vector2(x+0.5,z+0.5)
			var d := _wash_dist(p)
			if d>5.5: continue
			var edge := minf(d,5.0*(w.ground(p.x,p.y)-water_y))
			var sandbar := smoothstep(-0.26,0.43,area.density.get_noise_2dv(p*4.7))
			edge -= sandbar*2.25*(1.0-smoothstep(1.1,4.7,d))
			var c := area.field.get_pixel(x,z)
			c.a = maxf(c.a,1.0-smoothstep(0.65,1.82,edge))
			area.field.set_pixel(x,z,c)

func _patch(w: World, groups: Dictionary, p: Vector2, count: int, size: float) -> void:
	var angle := rng.randf_range(-0.91,0.91)
	var species := rng.randi_range(0,4)
	for j in count:
		var spread := 0.42+sqrt(float(j)/count)
		var delta := Vector2(rng.randf_range(-3.0,3.0),rng.randf_range(-1.7,1.7))*spread
		var q := p+delta.rotated(angle)
		var t := rng.randf()
		var kind := "straw" if t<0.49 else "chips" if t<0.60 else "sage"
		if j==0 and species<3: kind = "pear" if species==0 else "yucca"
		var tuft := size*rng.randf_range(0.63,1.25)/maxf(spread,0.93)
		if kind=="sage": tuft *= 1.46
		elif kind in ["pear","yucca"]: tuft *= 1.14
		_put(w,groups,kind,q,minf(tuft,1.76))

func _put(w: World, groups: Dictionary, kind: String, p: Vector2, s: float) -> void:
	if not area._free(p,false) or area._cliff(p): return
	var stone := kind in ["chips","shale"]
	var h := w.ground(p.x,p.y)
	var edge := _wash_dist(p)
	if edge<1.05 or (edge<6.0 and h<=water_y+0.09) or (stone and edge<2.4): return
	var a := rng.randf()*TAU
	if kind=="bunch": a = rng.randf_range(-0.93,0.54)
	if kind=="mane": a = rng.randf_range(-0.54,0.39)
	var frame := Basis(Vector3.UP,a).scaled(Vector3.ONE*s)
	# Vary the rise across a patch without changing its footprint. The
	# lower edge follows the grade so the tips trail over the slope.
	if kind=="mane":
		frame.y *= 0.87+0.16*sin(1.72*p.x+0.64*p.y)
	if stone or kind=="mane":
		var up := Vector3(w.ground(p.x-0.5,p.y)-w.ground(p.x+0.5,p.y),1.0,
				w.ground(p.x,p.y-0.5)-w.ground(p.x,p.y+0.5)).normalized()
		if not stone: up = Vector3.UP.slerp(up,0.67)
		frame = Basis(Quaternion(Vector3.UP,up))*frame
	var sink := 0.087 if kind in ["pear","brush","thorn","column","offshoot"] else 0.034
	if kind=="chips": sink = 0.012
	var root := Vector3(p.x,h-sink*s,p.y)
	groups[kind].append(Transform3D(frame,root))
	# Only the selected rosettes will send out roots in the cover pass.
	if not stone and kind not in ["sage","yucca"]: area._stamp(p,1.26*s,2,0.36)

# A few fragments split along the same bedding plane. The broad broken
# ends are half buried and the thin ends taper into the ground.
func _chips() -> Mesh:
	var m := Mk.new()
	for i in 4:
		var s := 0.34/(1.0+0.62*i)
		var tint := Rock.FOOT.lerp(Color("bc844f"),rng.randf_range(0.43,1.0))
		m.at(Vector3(0.18*i,0,0.20*sin(i*1.82)),Vector3(0,rng.randf_range(-0.85,0.85),0))
		var top := [Vector3(-0.87,0.16,-0.15),Vector3(-0.33,0.23,-0.49),
				Vector3(0.89,0.08,-0.17),Vector3(0.41,0.10,0.36),Vector3(-0.67,0.21,0.30)]
		for j in top.size():
			top[j] = top[j]*s+Vector3.UP*0.029
		for j in top.size():
			var a: Vector3 = top[j-1]
			var b: Vector3 = top[j]
			if j>=2: m.tri(top[0],a,b,tint)
			m.quad(a*Vector3(1.1,-1,1.1),b*Vector3(1.1,-1,1.1),b,a,tint.darkened(0.24))
	return m.mesh()
