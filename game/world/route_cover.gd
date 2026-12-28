## Regroup the small rosettes before growing two low layers beneath every
## parent. Low shoots and blades do not seed new parents.
const WIDTH := {
	"column": 0.92, "offshoot": 1.07, "brush": 0.75, "ocotillo": 0.69,
	"thorn": 0.71, "pear": 0.57, "yucca": 0.46, "barrel": 0.41, "sage": 0.44,
}

var world: World
var area: Springs
var rng := RandomNumberGenerator.new()
var groups: Dictionary
var tips := {}

func grow(w: World, region: Springs, plants: Dictionary, anchors: Array[Vector3], shrubs: Array[Vector3]) -> void:
	world = w
	area = region
	groups = plants
	rng.seed = 35891+Geo.map
	await _rosettes(shrubs)
	rng.seed = 64327+Geo.map
	for key in WIDTH:
		for xf: Transform3D in groups[key]:
			anchors.append(Vector3(xf.origin.x,xf.origin.z,xf.basis.x.length()*WIDTH[key]))
	for root in anchors:
		await w.breathe()
		_drift(Vector2(root.x,root.y),clampf(root.z,0.31,2.24))

# The old scatter supplies potential centres. Give saved plants first
# choice of shelter, then leave a stretch of sand between adjoining groups.
func _rosettes(shrubs: Array[Vector3]) -> void:
	var occupied := {}
	var candidates := {"sage":groups.sage, "yucca":groups.yucca}
	groups.sage = []
	groups.yucca = []
	for root in shrubs:
		var p := Vector2(root.x,root.y)
		_reserve(occupied,p,3.6)
		_family(p,"sage",clampf(root.z,0.81,1.47),true)
	if Geo.map==0:
		# Keep the rest-stop bend composed even if the number of rock
		# shelves upstream changes. The two hooks frame a patch of sand.
		for knot in [Vector4(-427.04,-166.27,1.68,2.40),Vector4(-431.47,-164.69,1.26,2.93),
				Vector4(-434.85,-162.05,0.92,1.86),Vector4(-442.61,-159.69,1.54,2.61),
				Vector4(-439.35,-155.83,0.99,0.19),Vector4(-432.35,-156.83,1.38,3.06)]:
			var p := Vector2(knot.x,knot.y)
			if _soil(p) and _reserve(occupied,p,2.65):
				_family(p,"sage",knot.z,false,Vector2.from_angle(knot.w))
	for kind in candidates:
		for xf: Transform3D in candidates[kind]:
			await world.breathe()
			var p := Vector2(xf.origin.x,xf.origin.z)
			var strength := area.density.get_noise_2dv(p*1.5)
			var roadside := Extras.road(world.data,p)<15.0
			var gap := (6.4 if roadside else 4.6)+rng.randf_range(-0.75,1.68)-strength*1.74
			if not _soil(p) or not _reserve(occupied,p,gap): continue
			var scale := clampf(0.46*xf.basis.x.length()+0.72+0.37*strength,0.86,1.68)
			_family(p,kind,scale,false)

func _reserve(occupied: Dictionary, p: Vector2, gap: float) -> bool:
	var cell := Vector2i((p/10.0).floor())
	for z in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			for other: Vector2 in occupied.get(Vector2i(x,z),[]):
				if p.distance_squared_to(other)<gap*gap: return false
	if not occupied.has(cell): occupied[cell] = []
	occupied[cell].append(p)
	return true

# Follow the verge where it curves. Away from the asphalt the same wind
# and grade guide both the young rosettes and their trailing ground grass.
func _family(p: Vector2, kind: String, size: float, saved: bool, guide := Vector2.ZERO) -> void:
	var axis := guide if guide!=Vector2.ZERO else _flow(p)
	if guide==Vector2.ZERO and Extras.road(world.data,p)<16.0:
		var across := Vector2(Extras.road(world.data,p+Vector2(3,0))-Extras.road(world.data,p-Vector2(3,0)),
				Extras.road(world.data,p+Vector2(0,3))-Extras.road(world.data,p-Vector2(0,3)))
		if across.length()>1.0:
			var tangent := across.normalized().orthogonal()
			if tangent.dot(axis)<0.0: tangent = -tangent
			axis = tangent.slerp(axis,0.26).rotated(rng.randf_range(-0.24,0.24))
	var wing := axis.orthogonal()*(1.0 if rng.randf()<0.5 else -1.0)
	var curl := rng.randf_range(-0.52,0.36)
	var full := size>1.47 or (size>1.17 and rng.randf()<0.64)
	# One asymmetrical shoulder, a close pair, and an occasional isolated
	# shoot beyond a gap. Each successive tier sits below the previous one.
	var family := [Vector3(0,0,1),Vector3(0.52,0.26,0.71),Vector3(0.96,0.10,0.47)]
	if full:
		family.append(Vector3(-0.28,0.45,0.52))
		family.append(Vector3(1.53,0.21,0.38))
	elif rng.randf()<0.36: family.pop_back()
	for i in range(1 if saved else 0,family.size()):
		var f: Vector3 = family[i]
		var q := p
		if i>0:
			var offset := axis*f.x+wing*(f.y+curl*f.x*f.x+rng.randf_range(-0.11,0.11))
			q += offset*size*rng.randf_range(0.89,1.11)
			if not _soil(q): continue
		var s := size*f.z*(rng.randf_range(0.88,1.08) if i>0 else 1.0)
		var frame := Basis(Vector3.UP,-axis.angle()+rng.randf_range(-0.54,0.54)).scaled(Vector3.ONE*s)
		groups[kind].append(Transform3D(frame,Vector3(q.x,world.ground(q.x,q.y)-0.034*s,q.y)))

# Let neighbouring clumps lean together, and deflect the tail downslope.
# Close to the wash the streaks turn to run along the sinuous bank.
func _flow(p: Vector2) -> Vector2:
	var a := 0.37+1.37*area.density.get_noise_2dv(p*0.82)
	var fall := Vector2(world.ground(p.x-1,p.y)-world.ground(p.x+1,p.y),
			world.ground(p.x,p.y-1)-world.ground(p.x,p.y+1))
	var wind := Vector2.from_angle(a)+fall.limit_length(0.61)
	var stream: float = world.highway._wash_dist(p)
	if stream<10.0:
		var z: float = p.y-world.highway.wash.y
		var tangent := Vector2(0.4756*cos(0.145*z)+0.4632*cos(0.24*z+0.83),1.0)
		wind = tangent.lerp(wind,smoothstep(3.5,10.0,stream))
	return wind.normalized().rotated(rng.randf_range(-0.36,0.36))

func _soil(p: Vector2, at_root := false) -> bool:
	var uv := Vector2i(p.floor())-area.origin
	if not Rect2i(Vector2i.ZERO,area.size_m).has_point(uv): return false
	var c := area.field.get_pixelv(uv)
	# The blue channel is accumulated shade, never an exclusion for seedlings.
	if not at_root and (c.g>0.18 or c.a>0.14): return false
	if world.blocked(p.x,p.y): return false
	if Extras.road(world.data,p)<6.58 or world.biome(p.x,p.y)!=Geo.B.DESERT: return false
	var d: float = world.highway._wash_dist(p)
	var h := world.ground(p.x,p.y)
	return h>0.36 and d>1.05 and (d>6.0 or h>world.highway.water_y+0.09) and (at_root or not area._cliff(p))

func _sprig(kind: String, p: Vector2, axis: Vector2, s: float) -> void:
	var scale := s*rng.randf_range(0.81,1.16)
	var turn := -axis.angle()+rng.randf_range(-0.55,0.55)
	var frame := Basis(Vector3.UP,turn).scaled(Vector3.ONE*scale)
	var h := world.ground(p.x,p.y)-0.022*scale
	groups[kind].append(Transform3D(frame,Vector3(p.x,h,p.y)))

func _drift(p: Vector2, width: float) -> void:
	var axis := _flow(p)
	var hand := -1.0 if rng.randf()<0.5 else 1.0
	var rank := smoothstep(0.34,1.55,width)
	var scale := lerpf(0.68,1.38,rank)
	var radius := 0.18+0.24*width
	# Put both species at the actual foot even in a large overlapping group.
	# Try a different shoulder if the first one is on a trail or in the water.
	var start := p
	var found := false
	for i in 9:
		var d := axis.rotated(hand*(0.81+2.4*i))
		var q := p+d*radius*(1.0 if i<4 else 1.8)
		if not _soil(q): continue
		start = q
		var second := p+axis*radius-d*radius*0.45
		_sprig("runner",q,axis,scale*1.12)
		_sprig("straw",second if _soil(second) else q,d,scale)
		found = true
		break
	if not found:
		# A saved plant may predate an interaction clearing or stand on
		# the edge of a footpath. Keep its low skirt inside the trunk's
		# footprint; the full exclusion still applies to both outer wings.
		if not _soil(p,true): return
		_sprig("runner",p,axis,scale*0.86)
		_sprig("straw",p,-axis,scale*0.91)
	area._stamp(start,1.12+width*0.89,2,0.74+0.18*rank)
	if width>0.74:
		# Broken crescents leave one side of the bole exposed. Little
		# colonies of green catch the light below the taller dry blades.
		var side := axis.orthogonal()*hand
		var lip := p+side*width*0.71-axis*width*0.19
		for j in 5:
			var t := j*0.25
			var q := lip+axis*width*t+side*(0.27*sin(t*4.6)+rng.randf_range(-0.18,0.18))
			if not _soil(q): continue
			var shape := "bunch" if j==1 else "gold" if j==2 and rank>0.53 else "runner"
			_sprig(shape,q,axis,scale*(1.07-0.42*t))
	# Overlapping plants can share an outer fringe. A tall parent gets a
	# shorter upwind lobe, often separated by an exposed notch of sand.
	var reach := (1.26+2.92*width)*rng.randf_range(0.77,1.24)
	_wing(start,axis,hand,reach,scale,rank)
	if width>0.76:
		var branch := axis.rotated(-hand*rng.randf_range(1.77,2.92))
		_wing(p,branch,-hand,reach*rng.randf_range(0.38,0.62),scale*0.94,rank*0.58)

func _wing(p: Vector2, axis: Vector2, hand: float, reach: float, scale: float, rank: float) -> void:
	var cross := axis.orthogonal()*hand
	var curl := rng.randf_range(-0.17,0.26)
	var count := ceili(reach*(1.24+0.47*rank))
	var width := scale*rng.randf_range(0.42,0.89)
	for i in count:
		var t := (i+rng.randf_range(0.47,0.96))/count
		var weight := 1.0-smoothstep(0.09,1.0,t)
		var arc := (curl*t+0.18*sin(t*4.75))*reach*t
		var q := p+axis*reach*t+cross*(arc+width*rng.randf_range(-1.0,1.0)*(0.32+0.68*weight))
		var cell := Vector2i((q*2.1).floor())
		if tips.has(cell) or not _soil(q): continue
		tips[cell] = true
		var s := scale*(0.28+0.81*weight)
		var kind := "runner" if rng.randf()<0.53*weight else "straw"
		if rank>0.34 and i==0: kind = "bunch"
		_sprig(kind,q,axis,s)
		# Both the rooted grass shader and the soil below it sample this
		# footprint. End it in broken, increasingly short individual blades.
		if weight>0.11:
			area._stamp(q,(1.12+width)*sqrt(weight),2,weight*rng.randf_range(0.55,0.87))
