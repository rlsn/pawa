## Wind-pruned trees, scrub and broken stone in the red basin.
const Amber = preload("res://world/amber_foliage.gd")
const BARK := Color("32212a")
const RUST := Color("691419")
const AMBER := Color("d8460f")
const REGION := Geo.B.GRAVE

# Cells and prop indices are part of a save. Append young trees only to
# existing maple lists, and keep the old scatter pass on its original seeds.
var original_size := {}
var thinnings := {}
const GROVE := 27.0
const TREE_SCALE := 1.5
var root_size := {}
var root_yaw := {}
var planted_on: WorldData

# Trunks, the tails of shrub groups and ripples in the topsoil all turn
# gradually with the same prevailing wind. A few exposed stems grow across it.
static func _wind(p: Vector2) -> float:
	return 0.62+0.24*sin(0.023*p.x+0.013*p.y)+0.13*cos(0.034*p.y-0.011*p.x)

static func _lean_yaw(p: Vector2) -> float:
	var seed := float(hash(p+Vector2(31.0,17.0))&65535)/65535.0
	var twist := 0.52*(float(hash(p.x)&65535)/65535.0-0.5)
	if seed<0.12: twist += 1.7 if seed<0.06 else -2.28
	return -_wind(p)+twist

static func _index(grid: Dictionary, p: Vector2, radius: float, size: float) -> void:
	var lo := Vector2i(((p-Vector2.ONE*radius)/size).floor())
	var hi := Vector2i(((p+Vector2.ONE*radius)/size).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key := Vector2i(x,z)
			if not grid.has(key): grid[key] = []
			grid[key].append(Vector3(p.x,p.y,radius*radius))

static func _clear(grid: Dictionary, p: Vector2, size: float) -> bool:
	for disk: Vector3 in grid.get(Vector2i((p/size).floor()),[]):
		if p.distance_squared_to(Vector2(disk.x,disk.y))<disk.z: return false
	return true

func plan(w: World) -> void:
	# A fresh map has fresh rows. A re-plan of this one must start before
	# both the companion pass and the enlargement of the surviving trees.
	if planted_on==w.data:
		for cell in original_size:
			w.data.props[cell].maple.resize(original_size[cell])
		for cell in thinnings:
			for kind in thinnings[cell]:
				var row: PackedFloat32Array = w.data.props[cell][kind]
				for o in range(0,row.size(),6):
					var p := Vector2(row[o],row[o+2])
					if root_size.has(p):
						row[o+4] = root_size[p]
						row[o+3] = root_yaw[p]
	planted_on = w.data
	root_size.clear()
	original_size.clear()
	root_yaw.clear()
	var area := w.springs.wastes
	var bounds := Rect2(area.origin,area.size_m).grow(18.0)
	var trees: Array[Vector2] = []
	var groves := {}
	var space := {}
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		if not bounds.intersects(Rect2(Realms.corner(cell),Vector2.ONE*Geo.CELL)): continue
		for kind in w.data.props[cell]:
			var src: PackedFloat32Array = w.data.props[cell][kind]
			var info: Dictionary = PropLib.INFO[kind]
			if info.r<=0.0: continue
			if kind=="maple": original_size[cell] = src.size()
			for i in range(0,src.size(),6):
				var p := Vector2(src[i],src[i+2])
				var reach: float = 1.48 if kind=="rock" else 2.4 if kind=="car" else info.r
				var gap := maxf(3.9 if info.h>3.0 else 2.1,reach*src[i+4]+1.64)
				_index(space,p,gap,8.0)
				if kind=="maple" and w.biome(p.x,p.y)==REGION:
					trees.append(p)
					_index(groves,p,GROVE,GROVE)
	var town := Geo.town(REGION)
	var rng := RandomNumberGenerator.new()
	rng.seed = 93241+Geo.map
	# Grow inwards towards other established trees. Young trees never
	# seed a second generation, so the stand can't creep across the flats.
	for p in trees:
		var count := 0
		var pull := Vector2.ZERO
		for disk: Vector3 in groves[Vector2i((p/GROVE).floor())]:
			var delta := Vector2(disk.x,disk.y)-p
			var d := delta.length()
			if d<0.01 or d>GROVE: continue
			count += 1
			pull += delta*(1.0/d-1.0/GROVE)
		if count<3 or rng.randf()>smoothstep(2.0,7.0,count)*0.94: continue
		var angle := pull.angle()+rng.randf_range(-0.82,0.82)
		var family := rng.randf()
		var companions := 2 if count>=6 and rng.randf()<0.63 else 1
		for rank in companions:
			for attempt in 8:
				var axis := Vector2.from_angle(angle+rank*1.41+rng.randf_range(-0.92,0.92))
				var q := p+axis*rng.randf_range(4.1,8.4)
				var key := Realms.cell(0,q.x,q.y)
				if not original_size.has(key) or not _clear(space,q,8.0): continue
				if q.distance_to(town.p)<town.r+5.0 or Geo.pit(q.x,q.y)<Geo.PIT+8.0: continue
				if not area._free(q,true) or area._cliff(q) or not area._free(p.lerp(q,0.5),false): continue
				var s := rng.randf_range(0.73,1.04) if rank==0 else rng.randf_range(0.51,0.73)
				var yaw := -angle+rng.randf_range(-1.1,1.1)
				var variety := family if rank==0 else rng.randf_range(0.68,0.99)
				var row: PackedFloat32Array = w.data.props[key].maple
				row.append_array([q.x,w.ground(q.x,q.y),q.y,yaw,s,variety])
				w.data.props[key].maple = row
				_index(space,q,3.9,8.0)
				break
	_thin(w)

# Keep the slots for saves. Only surviving trees shelter young plants.
func thinned(cell: Vector2i, kind: String, i: int) -> bool:
	return thinnings.has(cell) and thinnings[cell].has(kind) and thinnings[cell][kind].has(i)

func _thin(w: World) -> void:
	thinnings.clear()
	var standing := {}
	var noise := FastNoiseLite.new()
	noise.seed = 50416+Geo.map
	noise.frequency = 0.011
	noise.fractal_octaves = 2
	var area := w.springs.wastes
	var sites: Array[Dictionary] = []
	var count := 0
	# The classic map's exposed shoulders frame the open passes. Give
	# these groups first choice of the existing roots on the two flanks.
	var shoulders: Array[Vector2] = []
	if Geo.map==0:
		shoulders.assign([Vector2(-774,-151),Vector2(-784,577),
			Vector2(-788,-1),Vector2(-890,298)])
	for kind in ["maple","dead"]:
		var total := 0
		for cell in w.data.props:
			if Realms.layer(cell)!=0 or not w.data.props[cell].has(kind): continue
			var src: PackedFloat32Array = w.data.props[cell][kind]
			for o in range(0,src.size(),6):
				var p := Vector2(src[o],src[o+2])
				if w.biome(p.x,p.y)!=REGION: continue
				if not thinnings.has(cell): thinnings[cell] = {}
				if not thinnings[cell].has(kind): thinnings[cell][kind] = {}
				thinnings[cell][kind][o/6] = true
				total += 1
				if not area._free(p,true) or area._cliff(p): continue
				var draw := float(hash(p)&65535)/65535.0
				var form := mini(2,int(src[o+5]*3))
				var height := (9.0 if kind=="dead" else 18.0 if form==0 else 15.0 if form==1 else 9.5)*src[o+4]
				var rank := draw+0.89*noise.get_noise_2dv(p)+0.035*height
				for centre in shoulders:
					if p.distance_squared_to(centre)<1.0: rank += 5.0
				sites.append({"rank":rank,"p":p,"cell":cell,"kind":kind,"i":o/6,"h":height})
		count += roundi(total/3.0)
	# Half as many as the previous one-in-three pass. Select a leader,
	# then a shorter neighbour or two with different crown heights. Only
	# the leader can recruit neighbours, so a copse cannot form a chain.
	var remaining := roundi(count*0.5)
	sites.sort_custom(func(a,b): return a.rank>b.rank)
	for gap: float in [34.0,22.0,10.0]:
		standing.clear()
		for p: Vector2 in root_size: _index(standing,p,gap,32.0)
		for leader in sites:
			if remaining<=0: return
			var p: Vector2 = leader.p
			if not _clear(standing,p,32.0): continue
			var group := [leader]
			var spread := float(hash(p.y)&65535)/65535.0
			var target := 1 if spread<0.11 else 2 if spread<0.52 else 3
			if leader.rank>4.0: target = 2
			while group.size()<mini(remaining,target):
				var best := {}
				var score := INF
				for site in sites:
					var q: Vector2 = site.p
					var d := p.distance_squared_to(q)
					if d<53.0 or d>288.0 or not _clear(standing,q,32.0): continue
					if group.size()>1 and q.distance_squared_to(group[1].p)<83.0: continue
					var cost := absf(sqrt(d)-10.5)+0.54*absf(site.h-0.62*leader.h)
					if cost<score:
						score = cost
						best = site
				if best.is_empty(): break
				group.append(best)
			for tree in group:
				# One scale drives batching, collision shapes and regrowth.
				var row: PackedFloat32Array = w.data.props[tree.cell][tree.kind]
				var i: int = tree.i
				root_size[tree.p] = row[i*6+4]
				root_yaw[tree.p] = row[i*6+3]
				row[i*6+3] = _lean_yaw(tree.p)
				row[i*6+4] *= TREE_SCALE
				thinnings[tree.cell][tree.kind].erase(i)
				_index(standing,tree.p,gap,32.0)
				remaining -= 1

static func _ray(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

# Sweep a fluted stem through the actual points where its branches split.
# Thin shoots keep their angular tips. The main bole has a root flare.
static func _stem(m: Mk, path: Array[Vector3], width: float, sides := 5, steps := 1, break_width := 0.0) -> void:
	var spine := PackedVector3Array()
	var last := path.size()-1
	for j in last:
		for k in steps:
			var p := path[j].cubic_interpolate(path[j+1],path[maxi(0,j-1)],path[mini(last,j+2)],float(k)/steps)
			spine.append(p)
	spine.append(path[last])
	last = spine.size()-1
	var prev := PackedVector3Array()
	var axis := Vector3.RIGHT
	for j in spine.size():
		var p := spine[j]
		var tangent := spine[maxi(0,j-1)].direction_to(spine[mini(j+1,last)])
		axis = axis.slide(tangent).normalized()
		if axis.is_zero_approx(): axis = Vector3.UP.slide(tangent).normalized()
		var cross_axis := axis.cross(tangent)
		var t := float(j)/last
		var r := width*(1.0-t)*(1.0+0.32*t)
		# The stem carries its weight into the fork. The smaller limbs neck
		# down quickly at the collar, then taper slowly to the final shoots.
		if steps>1:
			r = lerpf(break_width,width,(1.0-t)*(1.0+0.57*t))
			r *= 1.0+0.11*pow(absf(cos(PI*float(j)/steps)),4.0)
		if width>=0.17: r *= 1.0+0.59*(1.0-smoothstep(0.0,1.24,p.y))
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU*i/sides+0.61*t
			if width>=0.17: a += 0.16*sin(7.2*t)
			var ridge := 1.0+0.084*sin(3*a+2.7*t)
			ring.append(p+(axis*cos(a)+cross_axis*sin(a))*r*ridge)
		if j>0:
			for i in sides:
				var c := BARK.lerp(Color("874532"),0.15+0.14*sin(i*4.2+2*t)+0.12*t)
				if steps>1:
					var stripe := sin(2.64*i+0.83*cos(t*5.0)+width*4.0)
					c = Color("302921").lerp(Color("85664a"),0.29+0.078*stripe+0.15*t)
				var first := m.v.size()
				m.tri(prev[i-1],prev[i],ring[i],c)
				if j<last or break_width>0.0: m.tri(prev[i-1],ring[i],ring[i-1],c)
				if steps==1: continue
				for k in range(first,m.v.size()):
					var q := m.v[k]
					# Each shared ring keeps the same radial normal through a
					# crook, even when adjacent spans have different tangents.
					var local := k-first
					var foot := spine[j-1] if local<2 or local==3 else p
					var radial := (q-foot).normalized()
					m.n[k] = (m.n[k]*0.12+radial).normalized()
					if width>=0.17:
						# Shade the flared foot and taper each streak with the grain.
						var grain := cos(4.0*atan2(radial.x,radial.z)+q.y*0.93+3.8*width)
						var ash := 1.0-smoothstep(0.0,1.97+0.34*grain,q.y)
						m.c[k] = c.lerp(Color("b8956c"),0.13*maxf(0.0,grain)).lerp(Color("302720"),ash*0.80)
				if j==last and break_width>0.0:
					m.tri(p,ring[i-1],ring[i],Color("cf9063"))
		prev = ring

static func _fan(m: Amber, p: Vector3, r: float, warmth: float, far: bool) -> void:
	m.plume(p,r,p.dot(Vector3(3.1,1.69,3.7)),warmth,far)

static func _roots(m: Mk, knee: Vector3) -> void:
	for i in 5:
		var d := _ray(i*2.4+knee.z*2.4)
		var side := Vector3(-d.z,0,d.x)
		var heel := d*(0.29+0.06*cos(i))+Vector3.UP*(0.37+0.11*cos(i*2.0))
		var out := d*(0.77+0.27*cos(i*2.43))+Vector3.UP*0.075+side*0.16*sin(i)
		_stem(m,[knee,heel,out,out+d*0.66-Vector3.UP*0.50],0.16,5,2)
		if i%2==0: _stem(m,[out,out+side*0.27,out+side*0.48+d*0.15-Vector3.UP*0.37],0.056,3)

# Drought leaves a pale break in the bark. A few small copper leaves
# survive at its base on the sheltered side, clear of the broken tip.
static func _spur(m: Mk, p: Vector3, angle: float, size: float, far: bool) -> void:
	var d := _ray(angle)
	var side := Vector3(-d.z,0,d.x)
	var crook := p+(d*0.42+Vector3.UP*0.39)*size
	var end := crook+(d*0.53+Vector3.UP*0.18+side*0.24)*size
	_stem(m,[p,crook,end],0.105*size,3 if far else 5,2,0.043*size)
	if far: return
	var twig := crook+(d*0.21+Vector3.UP*0.48-side*0.26)*size
	_stem(m,[crook,twig-d*0.16-Vector3.UP*0.21,twig],0.039*size,3,2)
	if m is Amber:
		for j in 4:
			var ray := _ray(angle+j*1.91)
			var wing := Vector3(-ray.z,0,ray.x)
			m.sprig(twig,(ray*0.36+Vector3.UP*(0.12+0.24*cos(j*2.43)))*size,
					(wing*0.23+Vector3.UP*0.06)*size,RUST.lerp(AMBER,0.5+0.36*cos(j)),(Vector3.UP+ray*0.62).normalized())

# Each branch bends back towards the light before opening into a short
# fan. The woody forks and leaf pads keep their positions in both LODs.
static func _bough(m: Amber, origin: Vector3, tip: Vector3, size: float, hue: float, far: bool) -> void:
	var d := Vector3(tip.x-origin.x,0,tip.z-origin.z).normalized()
	var across := Vector3(-d.z,0,d.x)
	var curl := sin(tip.y*1.72+tip.x)
	var reach := clampf((tip.y-origin.y)*0.22,0.28,0.97)
	var crook := origin.lerp(tip,0.34)+across*(0.34*curl)+d*reach*0.61-Vector3.UP*reach*0.27
	var fork := origin.lerp(tip,0.73)-d*0.18-across*(0.21*curl)-Vector3.UP*0.23
	_stem(m,[origin,crook,fork,tip],0.066+0.042*size,3 if far else 5,2)
	var bare := size<=0.0
	if not bare: _fan(m,tip,size,hue,far)
	if not far and size>0.82: m.falling_leaf(tip,hue)
	for i in 2:
		var side := across*(1.0 if i==0 else -1.0)
		var span := 0.50+0.61*size+0.26*curl if not bare else 0.42
		var end := tip+(side*(0.87+0.21*curl)+d*(0.34 if i else -0.52))*span
		end.y += (-0.28 if i==0 else 0.09)+0.24*curl
		var start := crook if i==0 else fork
		var elbow := start.lerp(end,0.54)+side*0.14-Vector3.UP*(0.26 if i==0 else 0.12)
		if bare: end.y -= 0.14 if i else 0.76
		if far:
			if bare or (i==1 and size<=1.16): continue
			_stem(m,[start,elbow,end],0.061,3)
		else:
			_stem(m,[start,elbow,end],0.049 if i==0 else 0.036,4,2)
		if not bare and (i==0 or size>1.16):
			_fan(m,end,size*(0.79 if i==0 else 0.65),hue-0.18+0.22*i,far)
		if far: continue
		var twig := end+side*0.44+Vector3.UP*0.17
		_stem(m,[elbow,end.lerp(elbow,0.27)+side*0.13,twig],0.026,3,2)
		if not bare:
			# Tip sprays grow out from the last joint. Drooping beneath the
			# twig keeps an edge-on card from reading as a leaf in mid-air.
			var base := end.lerp(elbow,0.27)+side*0.13
			var run := twig-base
			var wing := run.cross(Vector3.UP).normalized()
			m.sprig(base,run*1.25,wing*0.31+Vector3.UP*0.12,RUST.lerp(AMBER,hue),Vector3.UP)
			m.sprig(base,run*0.74+wing*0.37-Vector3.UP*0.31,wing*0.28-Vector3.UP*0.16,
					RUST.lerp(AMBER,hue*0.64),(side+Vector3.UP).normalized())
		elif i==1:
			_stem(m,[fork,fork+across*0.25+Vector3.UP*0.53,tip+across*0.69],0.029,3,2)

static func _tree(v: int, far: bool) -> Amber:
	var m := Amber.new()
	var root := Vector3(0,-0.74,0)
	var knee := Vector3(-0.13,1.34,0.10) if v==0 else Vector3(0.11,1.13,-0.11)
	# Keep the curved centreline coincident during the dithered handoff.
	# Only reduce the cross section, since a straight chord between bends
	# can fall several trunk widths away from the near silhouette.
	var steps := 4
	var sides := 4 if far else 11
	# Wind runs along local +X. The leader bends into a long flag above
	# a bare windward shoulder while its roots stay centred on the collider.
	if v==0:
		var split := Vector3(0.86,4.05,0.22)
		var elbow := Vector3(1.56,8.45,-0.38)
		var neck := Vector3(4.03,11.93,0.42)
		var head := Vector3(5.47,15.21,0.59)
		var top := Vector3(8.69,18.22,-0.34)
		_stem(m,[root,knee,split,elbow,neck,head,top],0.248,sides,steps)
		var fork := Vector3(0.41,8.93,0.76)
		var apex := Vector3(2.21,12.12,0.97)
		_stem(m,[split,Vector3(0.31,6.27,0.93),fork,apex],0.136,3 if far else 6,steps)
		_bough(m,fork,Vector3(-0.13,11.28,-0.43),0.0,0.0,far)
		_fan(m,apex,1.11,0.64,far)
		_bough(m,neck,Vector3(7.92,14.49,1.54),0.92,0.65,far)
		_bough(m,head,Vector3(5.76,17.23,-1.29),0.97,0.71,far)
		_bough(m,head,Vector3(10.52,18.11,0.35),1.44,0.81,far)
		_bough(m,split,Vector3(-0.90,5.31,-0.97),0.0,0.0,far)
		_fan(m,top,1.54,0.80,far)
		_spur(m,knee,0.37,0.70,far)
	elif v==1:
		# An exposed fork reaches above the shallow, tilted crown. Leave a
		# narrow opening in the lower stem and a much wider one at the top.
		var split := Vector3(1.74,4.82,0.25)
		var bridge := Vector3(1.51,8.29,0.58)
		var high := Vector3(3.02,11.65,-0.57)
		var crown := Vector3(4.56,14.34,-0.85)
		var spur := Vector3(4.37,9.78,-0.58)
		var lower := Vector3(0.53,3.09,0.09)
		_stem(m,[root,knee,lower,split,Vector3(1.23,6.79,0.12),bridge,high,crown],0.231,sides,steps)
		_stem(m,[split,Vector3(3.54,7.12,-0.41),spur,Vector3(6.27,12.64,0.18),
			Vector3(7.06,15.58,0.7)],0.151,3 if far else 6,steps)
		_spur(m,lower,2.94,1.05,far)
		_bough(m,high,Vector3(2.50,13.67,-0.28),0.96,0.59,far)
		_bough(m,bridge,Vector3(0.37,10.21,1.82),0.74,0.39,far)
		_bough(m,high,Vector3(6.18,14.18,-1.60),1.23,0.75,far)
		_bough(m,spur,Vector3(8.68,14.96,-0.78),0.0,0.0,far)
		_bough(m,split,Vector3(4.91,7.43,1.83),0.94,0.48,far)
		_fan(m,crown,1.27,0.76,far)
	else:
		# A second storey below the tall crowns. The strongest lateral
		# rises off the outside of the bend and turns back into the wind.
		var split := Vector3(0.34,2.96,0.33)
		var crook := Vector3(1.95,5.04,0.51)
		var head := Vector3(2.66,7.38,-0.44)
		var top := Vector3(4.13,9.11,-0.76)
		_stem(m,[root,knee,split,crook,head,top],0.28,sides,steps)
		var arm := Vector3(-0.74,4.03,-0.40)
		_stem(m,[split,arm,Vector3(-1.92,4.24,-0.68)],0.146,3 if far else 5,steps,0.044)
		_bough(m,arm,Vector3(-0.23,5.49,0.19),0.78,0.51,far)
		_spur(m,crook,1.92,0.92,far)
		_bough(m,crook,Vector3(4.58,6.31,2.12),1.15,0.64,far)
		_bough(m,crook,Vector3(1.56,8.48,-1.07),1.09,0.49,far)
		_bough(m,head,Vector3(6.08,8.97,-1.13),1.26,0.76,far)
		_bough(m,head,Vector3(3.87,8.45,1.32),0.88,0.66,far)
		_fan(m,top,1.44,0.87,far)
	if not far: _roots(m,knee)
	return m

# The exposed timber branches at the actual bends in the stem. Retain
# one small crown near the last live fork and exposed wood above it.
static func _thorn(m: Mk, v: int, far := false) -> void:
	var knee := Vector3(-0.12+0.11*v,1.22,0.11)
	var fork := Vector3(0.76-0.37*v,2.75,0.24)
	var bend := Vector3(0.67+0.51*v,5.14-0.54*v,-0.56)
	var neck := Vector3(2.46,7.33,0.03)
	var peak := Vector3(3.40,10.14,-0.31)
	if v==1:
		neck = Vector3(1.16,6.24,-0.96)
		peak = Vector3(2.47,8.12,-0.48)
	elif v==2:
		neck = Vector3(2.04,5.03,0.24)
		peak = Vector3(3.72,7.41,0.97)
	_stem(m,[Vector3.DOWN*0.64,knee,fork,bend,neck,peak],0.263 if v==1 else 0.223,
			4 if far else 10,4,0.093 if v==1 else 0.032)
	if not far: _roots(m,knee)
	_spur(m,knee,0.23+v*1.79,0.89,far)
	for i in 3:
		var d := _ray(2.4*i+v*1.21)
		var side := Vector3(-d.z,0,d.x)
		var origin := fork if i==0 else bend if i==1 else neck
		var rise := 1.47+0.71*sin(i*2.63+v)+(1.54 if i==v else 0.12)
		var elbow := origin+d*(0.71+0.27*cos(i))+Vector3.UP*rise*0.36
		var joint := origin+d*1.49+Vector3.UP*rise*0.58+side*0.38
		var tip := origin+d*(1.73+0.58*sin(i))+Vector3.UP*rise+side*0.21
		_stem(m,[origin,elbow,joint,tip],0.13-0.022*i,3 if far else 5,2,0.026 if i==1 else 0.0)
		var prong := joint+side*0.51+Vector3.UP*0.34
		var end := prong+d*0.45+Vector3.UP*0.34
		_stem(m,[joint,prong,end],0.055,3,1 if far else 2)
		if m is Amber:
			if i==v:
				_fan(m,end,0.76,0.34,far)
				_fan(m,tip,1.03,0.53,far)
				_fan(m,joint,0.68,0.26,far)
			elif i==0:
				_fan(m,end,0.62,0.31,far)
				_fan(m,tip,0.78,0.61,far)
		if not far:
			_stem(m,[elbow,elbow+d*0.23+Vector3.UP*0.65,elbow+d*0.19+Vector3.UP*1.07-side*0.24],0.041,3,2)
			_stem(m,[joint,joint-side*0.39+Vector3.UP*0.21,joint-side*0.81+d*0.15+Vector3.UP*0.37],0.038,3,2)

static func _snag(v: int, far: bool) -> Amber:
	var m := Amber.new()
	_thorn(m,v,far)
	return m

static func _shard(m: Mk, base: Vector3, tip: Vector3, width: float) -> void:
	var hot := Color("ef3208",0)
	var core := Color("ff8a19",0)
	var prev := PackedVector3Array()
	for j in 3:
		var ring := PackedVector3Array()
		for i in 5:
			var d := _ray(i*TAU/5+tip.x)
			var t := 0.0 if j==0 else 0.47+0.14*d.x if j==1 else 0.81+0.11*d.z
			var r := width*(0.98 if j==0 else 1.0 if j==1 else 0.69)
			ring.append(base.lerp(tip,t)+d*r*(0.95+0.15*sin(i*3.4+tip.y)))
		for i in 5:
			if j==1: m.quad(prev[i-1],prev[i],ring[i],ring[i-1],Color("48202a"))
			if j==2:
				var first := m.v.size()
				m.quad(prev[i-1],prev[i],ring[i],ring[i-1],hot if i%2 else Color("921308",0))
				for k in [0,1,3]: m.c[first+k] = Color("48101a",0)
				m.tri(ring[i-1],ring[i],tip,core if i%2 else hot)
				m.c[-1] = Color("ffb832",0)
		prev = ring

# A partially buried, fractured foot keeps the flank crystals and sloping
# stone fins rooted even where the grade runs across the obstacle.
static func _talus(m: Mk, v: int, scale: float) -> void:
	for i in 5:
		var d := _ray(i*2.4+v)
		var r := scale*(0.19+0.055*sin(i*3.7+v))
		var pos := d*scale*(0.53+0.13*cos(i*1.83+v))
		StoneArt.mass(m,REGION,StoneArt.Cut.CHIP,pos,Vector3(1.47,0.94,0.81)*r,0.6+i)

static func mesh(kind: String, variant: int) -> Mesh:
	var m := Mk.new()
	match kind:
		"maple":
			return _lod(_tree(variant,false),_tree(variant,true),74.0)
		"dead": return _lod(_snag(variant,false),_snag(variant,true),57.0)
		"grave":
			# Split slate fins have a different silhouette from the skyline
			# needles. Tilted splinters grow out of one embedded shoulder.
			var height := [1.24,1.73,1.52]
			for k in 3:
				var side := -1.0 if k==1 else 1.0
				var h: float = height[variant]*(1.0 if k==0 else 0.66+0.18*cos(variant+k*2.79))
				var tilt := 0.27*sin(variant*2.31+0.86)+side*k*0.095
				m.at(Vector3(0.21*side*minf(1,k),-0.04,0.11*(k-1)),Vector3(0.08*side,0.18*variant,tilt))
				var first := m.v.size()
				StoneArt.mass(m,REGION,StoneArt.Cut.DIP if k!=1 else StoneArt.Cut.RIDGE,Vector3.ZERO,
						Vector3(0.42-0.085*k,h,0.23+0.045*k),-0.36+0.19*k)
				for i in range(first,m.v.size()):
					var local := m.xf.affine_inverse()*m.v[i]
					var t := smoothstep(0.03,h*1.04,local.y)
					local.x *= 1.0-0.72*t
					local.z *= 1.0-0.59*t
					local.y += t*local.z*1.55
					m.v[i] = m.xf*local
			m.at()
			StoneArt.mass(m,REGION,StoneArt.Cut.CHIP,Vector3(0.037,-0.09,0.06),Vector3(0.68,0.50,0.53),0.56*variant)
			_talus(m,variant,0.97)
		"jacko":
			StoneArt.mass(m,REGION,StoneArt.Cut.RIDGE,Vector3.ZERO,Vector3(0.61,0.41,0.55),0.3)
			_talus(m,variant,0.94)
			_shard(m,Vector3.ZERO,Vector3(0.23-0.21*variant,1.22,0.07),0.28)
			for i in 6:
				var d := _ray(2.4*i+variant)
				var tip := d*(0.48+0.11*sin(i*1.81))+Vector3.UP*(0.67+0.24*sin(i*4.3+variant))
				_shard(m,d*0.19,tip,0.162+0.042*cos(i*2.1))
	return m.mesh()

# Both distances share roots, canopy centres and a feathered outer edge.
static func _scrub(v: int) -> Mesh:
	return _lod(_bush(v,false),_bush(v,true),18.0)

static func tall_scrub(v: int) -> Mesh:
	return _lod(_elder(v,false),_elder(v,true),31.0)

# The knee remains visible above the surrounding heath. Two old leaders
# frame a gap, then separate into staggered fans and shorter side shoots.
static func _elder(v: int, far: bool) -> Amber:
	var m := Amber.new()
	var hue := 0.07+0.43*v
	var root := Vector3(-0.035,-0.26,0.01)
	var knee := Vector3(-0.07,0.51,0.04)
	var fork := Vector3(0.09,0.91,0.045*v-0.05)
	var crown := Vector3(0.36+0.13*cos(v*2.4),1.94-0.15*v,0.14*sin(v*3.7))
	var elbow := Vector3(0.07,1.41-0.08*v,-0.12)
	_stem(m,[root,knee,fork,elbow,crown],0.086,4 if far else 7,1 if far else 2)
	for i in 5:
		var a := 2.68+2.39996*i+0.41*v
		var ray := _ray(a)
		var side := Vector3(-ray.z,0,ray.x)
		var base := knee if i==0 else elbow if i==4 else fork
		var level := 1.19+0.13*i+0.14*cos(v*2.18+3.52*i)
		var tip := ray*(0.62-0.056*i)+Vector3(0.14+0.045*i,level,0.0)
		var bend := base.lerp(tip,0.48)+side*0.098-Vector3.UP*0.08
		_stem(m,[base,bend,tip],0.047-0.004*i,3 if far else 5,1 if far else 2)
		if not far:
			var end := tip+side*(0.28+0.066*cos(a))+ray*0.046-Vector3.UP*0.13
			_stem(m,[bend,bend.lerp(end,0.53)+ray*0.073,end],0.024,3)
			m._tuft(end,0.289,a-0.28,0.49,Amber.autumn(hue-0.12),6,true)
		m.cluster(tip,0.348+0.057*cos(3.17*i+v),a,hue-0.14+0.058*i,far)
	m.cluster(crown,0.456,0.83+v,hue+0.11,far)
	return m

static func _lod(m: Amber, far: Amber, end: float) -> Mesh:
	var split := m.v.size()
	m.v.append_array(far.v)
	m.n.append_array(far.n)
	m.c.append_array(far.c)
	m.tuft_uv.append_array(far.tuft_uv)
	for index in far.cards: m.cards.append(index+split)
	var mesh := SpringArt._surface(m,split,end)
	mesh.set_meta("proxy",SpringArt._surface(far))
	mesh.set_meta("blend_end",end)
	return mesh

# Build one asymmetric crown carried on bent, forked woody stems. Low limbs
# sweep out from the knee and drop over the ground. Upper limbs catch light.
static func _bush(v: int, far: bool) -> Amber:
	var m := Amber.new()
	var h := 0.63 if v==0 else 1.14 if v==1 else 0.87
	var hue := 0.068+0.43*v
	var knee := Vector3(-0.05,0.18*h,0.09)
	var high := Vector3(0.17,h,0.01)
	var root := Vector3.DOWN*0.28
	_stem(m,[root,knee,high],0.072,3 if far else 6)
	m.cluster(high,0.57,1.53+v,hue+0.18,far)
	for i in 6:
		var a := v*1.74+TAU*i/6.0+0.17*cos(i*3.2)
		var d := _ray(a)
		var across := Vector3(-d.z,0,d.x)
		var tall := 0.5+0.5*sin(i*2.6+v*1.4)
		var height := h*(0.31+0.63*tall)
		var radius := 0.48+0.098*cos(3.74*i+v)+0.036*tall
		var tip := d*(0.77-0.29*tall+0.115*sin(v+1.73*i))+Vector3(0.09,height,0)
		var fork := knee.lerp(tip,0.42)+across*0.086-Vector3.UP*0.054
		if far:
			if i%2==0: _stem(m,[root,tip],0.066,3)
		else:
			var elbow := tip.lerp(fork,0.45)-across*0.07
			_stem(m,[root,fork,elbow,tip],0.038,5)
			var side := fork+d*0.29+across*0.25+Vector3.UP*0.14
			_stem(m,[fork,fork.lerp(side,0.58)+d*0.08,side],0.029,3)
			m._tuft(side,0.40,a+0.92,0.71,Amber.autumn(hue-0.22),6,true)
		m.cluster(tip,radius,a+0.31*tall,hue+0.37*tall-0.23,far)
	# Blend the smaller fans into one height gradient, including the
	# distant mesh. Keep some light on the folded, downward-facing tips.
	for i in m.v.size():
		var sky := smoothstep(-0.04,h+0.22,m.v[i].y)
		if m.c[i].a>0.96:
			m.c[i] = m.c[i].lerp(Color("572408"),0.68)
		else:
			var wash := Color("642819").lerp(Amber.autumn(hue).darkened(0.039),sky)
			m.c[i] = m.c[i].lerp(Color(wash,0.42),0.42)
			m.n[i] = (m.n[i]+Vector3.UP*0.46).normalized()
	return m

# A cushion is a spray of soft-ended ribbons. Keep the roots apart, but
# curl the outer leaves down to give each crown a soft shoulder. Heights
# and UVs follow the source meshes so the same roots blend at the border.
static func moss_mesh(tier: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = [14,11,5][tier]
	var height: float = [0.29,0.54,0.48][tier]
	var width: float = [0.014,0.017,0.027][tier]
	var radius: float = [0.171,0.242,0.204][tier]
	var rng := RandomNumberGenerator.new()
	rng.seed = 13287+tier
	for i in count:
		var ray := _ray(i*2.39996+rng.randf_range(-0.16,0.16))
		var rim := sqrt((i+0.46)/count)
		var tone := rng.randf()
		var side := ray.rotated(Vector3.UP,1.5+rng.randf_range(-0.63,0.63))*width
		var foot := ray*(radius*rim)+Vector3.DOWN*(height*0.112)
		var h := height*(1.22-0.32*rim*rim)*rng.randf_range(0.86,1.12)
		var head := foot+Vector3.UP*h+ray*(radius*0.49*rim)+side*(tone-0.5)
		var cap := side*(0.12+tone*0.16)
		var curl := Vector3.UP*(0.031*h)*sin(i*2.43)
		var pts := [foot-side,foot+side,head-cap+curl,head+cap-curl]
		for j in 4:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(tone,0.0 if j<2 else 1.0))
			st.add_vertex(pts[j])
		for k in [0,1,2,2,1,3]: st.add_index(i*4+k)
	return st.commit()

# Measure shelter over a whole clump, rather than reacting to tiny bumps.
# Runoff collects at the base of slopes. Exposed crests dry out first.
static func _shelter(w: World, p: Vector2) -> float:
	var dx := Vector2(7.2,0.0)
	var dz := Vector2(0.0,7.2)
	var left := w.ground(p.x-dx.x,p.y)
	var right := w.ground(p.x+dx.x,p.y)
	var rear := w.ground(p.x,p.y-dz.y)
	var front := w.ground(p.x,p.y+dz.y)
	var hollow := (left+right+rear+front)*0.25-w.ground(p.x,p.y)
	var lee := Vector2(left-right,rear-front).dot(Vector2.from_angle(_wind(p)))
	return smoothstep(-0.68,0.72,hollow+0.093*lee)

# Open-ground colonies start only where the hollow catches water. Shade
# behind surviving trunks and at the foot of rocks gets first choice.
static func _hollows(w: World, shrubs: Array, grass: Array) -> void:
	var area := w.springs.wastes
	var rng := RandomNumberGenerator.new()
	rng.seed = 43759+Geo.map
	for z in range(0,area.size_m.y,21):
		await w.breathe()
		for x in range(0,area.size_m.x,21):
			var p := Vector2(area.origin)+Vector2(x+rng.randf()*21,z+rng.randf()*21)
			if not area._free(p,false) or area._cliff(p): continue
			var wet := _shelter(w,p)
			if wet<0.58 or rng.randf()>wet: continue
			var root := Vector3(p.x,w.ground(p.x,p.y),p.y)
			shrubs.append(Transform3D(Basis.IDENTITY,root))
			var q := p+_drift(w,p,_wind(p))*rng.randf_range(3.1,7.3)
			if area._free(q,false) and not area._cliff(q):
				grass.append(Transform3D(Basis.IDENTITY,Vector3(q.x,w.ground(q.x,q.y),q.y)))

# Each established pocket can join one downwind neighbour. The forward
# half-plane keeps the banks from closing rings around the open flats.
# Prefer neighbours on the same contour to ones up or down the slope.
func _moisture_channels(w: World, shrubs: Array, rng: RandomNumberGenerator) -> void:
	var area := w.springs.wastes
	var town := Geo.town(REGION)
	var roots := {}
	var spacing := {}
	var neighbours := {}
	var anchors: Array[Vector2] = []
	for xf: Transform3D in shrubs:
		var p := Vector2(xf.origin.x,xf.origin.z)
		_index(roots,p,maxf(1.04,xf.basis.x.length()*0.94),2.0)
		if not _clear(spacing,p,10.0): continue
		_index(spacing,p,9.7,10.0)
		_index(neighbours,p,24.0,24.0)
		anchors.append(p)
	for p in anchors:
		await w.breathe()
		var dest := p
		var best := INF
		var level := w.ground(p.x,p.y)
		for disk: Vector3 in neighbours[Vector2i((p/24.0).floor())]:
			var q := Vector2(disk.x,disk.y)
			var d := q-p
			if d.x+d.y*0.23<=0.0 or d.length_squared()>disk.z: continue
			var climb := absf(w.ground(q.x,q.y)-level)
			var cost := d.length()+3.8*absf(d.y-0.23*d.x)/d.length()+climb*1.6
			if cost<best:
				best = cost
				dest = q
		if dest==p or best>29.0: continue
		var span := p.distance_to(dest)
		var across := (dest-p).orthogonal()/span
		var bend := span*rng.randf_range(-0.21,0.21)
		var phase := rng.randf()*TAU
		var count := ceili(span/1.87)
		var vigour := rng.randf_range(0.88,1.14)
		# Stagger the low shoulders along the curved spine. The two sides
		# swell and recede out of phase, leaving an uneven, scalloped edge.
		for j in count:
			for side: int in [0,-1,1]:
				var t := (j+0.5+rng.randf_range(-0.36,0.36))/count
				var wave := TAU*t+phase
				var breadth := sin(1.35*wave+side*1.63)
				if side and rng.randf()>0.76+0.29*breadth: continue
				var sweep := sin(t*PI)*(bend+0.84*sin(wave))
				var offset := side*(1.65+0.33*breadth)+rng.randf_range(-0.32,0.32)
				var q := p.lerp(dest,t)+across*(sweep+offset)
				if not _clear(roots,q,2.0) or q.distance_to(town.p)<town.r+2.0: continue
				if not area._free(q,false) or area._cliff(q): continue
				var s := vigour*(1.34+0.14*cos(wave))*rng.randf_range(0.87,1.12)
				if side: s *= 0.77+0.12*breadth
				var size := Vector3(1.34*s,s*(0.69 if side else 0.92),s)
				var yaw := -p.angle_to_point(dest)+rng.randf_range(-0.89,0.89)
				var pos := Vector3(q.x,w.ground(q.x,q.y)-0.05*s,q.y)
				shrubs.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),pos))
				_index(roots,q,maxf(1.06,0.98*s),2.0)

# Read the slope over several metres so neighbouring patches follow the
# same contour. On the flats, the prevailing wind gives them a common lean.
static func _drift(w: World, p: Vector2, wind: float) -> Vector2:
	var slope := Vector2(w.ground(p.x+5,p.y)-w.ground(p.x-5,p.y),
			w.ground(p.x,p.y+5)-w.ground(p.x,p.y-5))
	var axis := Vector2.from_angle(wind)
	var contour := slope.orthogonal().normalized()
	if contour.dot(axis)<0.0: contour = -contour
	return axis.lerp(contour,0.78*smoothstep(0.36,2.7,slope.length())).normalized()

# A broad, sheltered head breaks into smaller crescents along the hillside.
# Reserve a whole group before growing another. The breaks are wide enough
# to see from the player camera, even with overlapping leaf tips.
static func _islands(w: World, sites: Array, banks: Array) -> Dictionary:
	var area := w.springs.wastes
	var town := Geo.town(REGION)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14833+Geo.map
	var cover := FastNoiseLite.new()
	cover.seed = 27351+Geo.map
	cover.frequency = 0.016
	cover.fractal_octaves = 2
	var spacing := {}
	var roots := {}
	var margins := {}
	var blooms: Array[Transform3D] = []
	var fringe: Array[Transform3D] = []
	var elders := [[],[],[]]
	var old_growth := RandomNumberGenerator.new()
	old_growth.seed = 55623+Geo.map
	var flowers := RandomNumberGenerator.new()
	flowers.seed = 90311+Geo.map
	var centres := PackedVector2Array()
	# Frame the open saddles with unequal shoulders and a view through
	# the middle. Each entry is a root position, heading and vigour.
	var saddles: Array[Vector4] = []
	if Geo.map==0:
		saddles = [
			Vector4(-776.7,-140.8,0.46,0.91),Vector4(-780.9,-152.8,-0.42,0.68),
			Vector4(-770.8,596.6,2.76,0.83),Vector4(-774,584.5,-2.84,0.68),
			Vector4(-811.7,15.7,0.79,0.87),Vector4(-804,2.8,0.26,0.60),
			Vector4(-878.4,284.6,1.09,0.77),Vector4(-896,189.3,-1.17,0.73),
			Vector4(-716,508,2.39,0.83)]
		for seat in saddles: centres.append(Vector2(seat.x,seat.y))
	for xf: Transform3D in sites:
		centres.append(Vector2(xf.origin.x,xf.origin.z))
	for index in centres.size():
		await w.breathe()
		var p := centres[index]
		var feature := index<saddles.size()
		if not feature and not _clear(spacing,p,20.0): continue
		var growth := smoothstep(-0.56,0.56,cover.get_noise_2dv(p))
		var vigour := 0.43*growth+0.44*_shelter(w,p)+0.13*rng.randf()
		var breeze := _wind(p)+0.38*cover.get_noise_2dv(p*0.68+Vector2(17,91))
		var axis := _drift(w,p,breeze).rotated(rng.randf_range(-0.16,0.16))
		if rng.randf()<0.5: axis = -axis
		if feature:
			vigour = saddles[index].w
			axis = Vector2.from_angle(saddles[index].z)
		_index(spacing,p,rng.randf_range(15.0,19.0)+6.0*vigour,20.0)
		if vigour<0.23: continue
		var bend := rng.randf_range(0.14,0.39)*(-1 if rng.randf()<0.5 else 1)
		var hue := 0.58*cover.get_noise_2d(187+p.x*1.35,p.y*1.35)
		var count := roundi(12+79*vigour)
		var groups := 1 if vigour<0.34 else 2 if vigour<0.68 else 3
		var centre := p
		var previous := 0.0
		var direction := axis
		for pod in groups:
			var fraction := 1.0 if pod==0 else rng.randf_range(0.31,0.57) if pod==1 else rng.randf_range(0.12,0.24)
			var population := roundi(count*fraction)
			var reach := sqrt(float(population))*rng.randf_range(0.65,0.77)
			var width := 0.319*population/reach
			if pod>0:
				var gap := rng.randf_range(3.1,5.3)
				var forward := previous+gap+reach
				var turn := bend*rng.randf_range(0.9,1.7)
				direction = direction.rotated(turn)
				centre += direction*forward+direction.orthogonal()*rng.randf_range(-2.1,2.1)
			previous = reach
			var side := direction.orthogonal()
			var phase := rng.randf()*TAU
			var warmth := hue+rng.randf_range(-0.085,0.085)
			# A high, off-centre crown, a smaller shoulder across the hollow,
			# then young plants downwind. Work in the curved bed's own axes.
			var head := Vector2(-0.24+0.13*cos(phase),0.24*sin(phase))
			var arm := Vector2(0.48+0.07*sin(phase),-0.96*head.y)
			var habit := (0.95+0.11*vigour)*(1.0-0.13*pod)
			var planted: Array[Vector3] = []
			var edges: Array[Vector4] = []
			# Use real accepted roots to raise a few branched shrubs above
			# the low canopy, mostly on the upwind shoulder of a large bed.
			var older: Array[Vector2] = []
			for j in population:
				var t := sqrt((j+rng.randf())/population)
				var a := phase+j*2.39996+rng.randf_range(-0.13,0.13)
				var u := t*cos(a)
				var v := t*sin(a)
				var shoulder := 1.0-0.30*u+0.15*sin(phase+5.8*u)
				var sweep := reach*bend*(u*u-0.21)+0.16*width*sin(phase+3.8*u)
				var q := centre+direction*(reach*u)+side*(sweep+v*width*shoulder)
				# Pull a few small groups away from the continuous canopy.
				# Leave the intervening hollows to the shorter ground cover.
				var outward := (direction*(u*width/reach)+side*v).normalized()
				var finger := smoothstep(0.52,0.93,t)*smoothstep(0.04,0.88,cos(3*a+phase))
				q += outward*minf(1.67,0.46*reach)*finger
				if not _clear(roots,q,1.0) or not _clear(margins,q,3.0): continue
				if q.distance_squared_to(town.p)<(town.r+2.0)*(town.r+2.0): continue
				if not area._free(q,false) or area._cliff(q): continue
				var uv := Vector2(u,v)
				var leader := 1.0-smoothstep(0.07,0.71,((uv-head)*Vector2(1.27,0.91)).length())
				var flank := 1.0-smoothstep(0.02,0.51,((uv-arm)*Vector2(1.34,0.86)).length())
				var swell := maxf(leader,0.59*flank)
				var edge := smoothstep(0.53,1.06,t+0.078*cos(3.0*a+phase))
				var strength := habit*(0.97+0.52*swell-0.34*edge)
				var tone := warmth+0.17*v-0.13*u+0.09*sin(phase+4*u)-0.17*edge+0.12*swell+rng.randf_range(-0.11,0.11)
				# Golden heads, amber shoulders and cooler copper hollows.
				# Sample a continuous field so neighbours turn together.
				var variant := 0 if tone< -0.296 else 1 if tone< -0.109 else 2
				var spread := strength*rng.randf_range(0.91,1.12)
				var height := strength*rng.randf_range(0.88,1.13)*(0.98+0.21*swell-0.13*edge)
				var scale := Vector3(0.65*spread,0.415*height,0.54*spread)
				var pos := Vector3(q.x,w.ground(q.x,q.y)-0.024*spread,q.y)
				var yaw := -direction.angle()+rng.randf_range(-0.81,0.81)
				var basis := Basis(Vector3.UP,yaw).scaled_local(scale)
				_index(roots,q,0.55*spread,1.0)
				banks[variant].append(Transform3D(basis,pos))
				planted.append(Vector3(q.x,q.y,2.17+0.72*spread))
				if pod==0 and t>0.38 and t<0.85 and u<0.33 and v*sin(phase)>-0.15:
					older.append(q)
				# Linger on exposed shoulders, leaving some edges quite bare.
				if t>0.70 and sin(phase+u*5.3+v*1.8)+0.47*v> -0.34:
					edges.append(Vector4(q.x,q.y,outward.x,outward.y))
			if planted.size()>=22 and older.size()>=3 and (feature or old_growth.randf()<0.70):
				var main := older[old_growth.randi_range(0,older.size()-1)]
				var rank := 0
				var count_high := 3 if vigour>0.75 else 2 if vigour>0.48 else 1
				var chosen: Array[Vector2] = []
				for q in [main]+older:
					if rank>=count_high: break
					var root: Vector2 = q
					if main.distance_squared_to(root)>11.5: continue
					var near := false
					for last in chosen:
						if last.distance_squared_to(root)<2.0: near = true
					if near: continue
					var s := old_growth.randf_range(0.90,1.15)*(1.0-0.16*rank)
					var turn := -_wind(root)+old_growth.randf_range(-0.75,0.75)
					var pose := Basis(Vector3.UP,turn).scaled_local(Vector3(s,s*(0.95+0.15*vigour),s))
					var crown := Vector3(root.x,w.ground(root.x,root.y)-0.04*s,root.y)
					var shade := warmth+old_growth.randf_range(-0.16,0.16)
					elders[0 if shade< -0.24 else 1 if shade< -0.06 else 2].append(Transform3D(pose,crown))
					chosen.append(root)
					rank += 1
			for site in planted: _index(margins,Vector2(site.x,site.y),site.z,3.0)
			if edges.is_empty(): continue
			if planted.size()>22 and (feature or flowers.randf()<0.55):
				var seat := edges[flowers.randi_range(0,edges.size()-1)]
				_bloom_patch(w,Vector2(seat.x,seat.y)+Vector2(seat.z,seat.w),flowers,blooms,roots)
			_verge(w,edges,roots,flowers,fringe)
	for v in elders.size(): await area._scatter(tall_scrub(v),{0:elders[v]},132.0,true)
	await area._scatter(_sedge(),{0:fringe},46.0,true)
	await area._scatter(_yarrow(),{0:blooms},46.0,true)
	return roots

# Start at real outer stems, not at an idealised ellipse. Short fans
# grow in little drifts, falling from knee-high scrub to ankle-high turf.
static func _verge(w: World, edges: Array[Vector4], roots: Dictionary, rng: RandomNumberGenerator, fringe: Array[Transform3D]) -> void:
	var area := w.springs.wastes
	var used := {}
	var spacing := {}
	for seat in edges:
		var p := Vector2(seat.x,seat.y)
		if not _clear(spacing,p,1.5): continue
		var d := Vector2(seat.z,seat.w)
		var size := rng.randf_range(0.89,1.11)
		var along := d.orthogonal().rotated(rng.randf_range(-0.54,0.54))
		var centre := p+d*rng.randf_range(0.68,1.07)
		var stand: Array[Transform3D] = []
		var count := rng.randi_range(6,10)
		var phase := rng.randf()*TAU
		var wind := _wind(centre)+0.26*cos(phase)
		for j in count:
			var t := sqrt(float(j)/count)
			var a := phase+2.39996*j
			var lateral := t*cos(a)
			var step := t*sin(a)
			var q := centre+along*(1.05*lateral)+d*(0.54*step+0.28*lateral*lateral)
			if not _clear(roots,q,1.0) or not _clear(used,q,0.5): continue
			if not area._free(q,false) or area._cliff(q): continue
			var pos := Vector3(q.x,w.ground(q.x,q.y)-0.016,q.y)
			var mass := size*(1.09-0.38*t-0.09*step)
			var scale := Vector3(0.53*mass,0.365*mass,0.48*mass)
			var yaw := -wind+0.43*lateral+rng.randf_range(-0.38,0.38)
			stand.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale),pos))
			_index(used,q,0.29*mass,0.5)
		if stand.size()>=3:
			fringe.append_array(stand)
			_index(spacing,p,rng.randf_range(1.63,2.34),1.5)

# A short, broad-leaved rosette below the shrubs and finer straw in the
# open. Each blade twists along its curve, catching a narrow rim of light.
static func _sedge() -> Mesh:
	return _leaf_fan(true)

static func _leaf_fan(broad: bool) -> Mesh:
	var m := Mk.new()
	var count := 12 if broad else 14
	var widths := [0.31,0.81,1.0,0.57,0.14] if broad else [0.54,1.0,0.85,0.43,0.10]
	var base := Color("71231d") if broad else Color("662419")
	for i in count:
		var angle := 2.39996*i+0.26*cos(2.47*i)
		var d := _ray(angle)
		var rim := sqrt((i+0.5)/count)
		var gold := 0.46+0.42*sin(i*3.68)
		var height := (1.03-0.45*rim*rim)*(0.97+0.16*cos(i*1.97))
		var width := (0.046+0.024*gold) if broad else (0.016+0.009*gold)
		var spread := 0.51 if broad else 0.31
		var gust := Vector3(0.12+0.077*gold,0,0.04)
		var tint := Color("cf753b").lerp(Color("ffc276"),gold) if broad else Color("ad4d21").lerp(Color("e4a354"),gold)
		if not broad: height *= 0.62
		var start := d*(spread*0.19*rim)-Vector3.UP*0.16
		var knee := d*(spread*0.31*rim)+Vector3.UP*height*0.61
		var crest := d*(spread*0.73*rim)+Vector3.UP*height*(1.52-0.16*rim)+0.34*gust
		var end := d*(spread*1.17*rim)+Vector3.UP*(height-0.24*rim*rim)+gust
		var twist := 0.73*sin(2.16*i+0.7)
		var last := start
		var wing := _ray(angle+PI*0.5)*width*float(widths[0])
		for step in range(1,5):
			var u := step*0.25
			var tip := start.bezier_interpolate(knee,crest,end,u)
			var edge := _ray(angle+PI*0.5+twist*u)*width*float(widths[step])
			edge.y = edge.x*0.32*sin(3.0*u+i)
			var first := m.v.size()
			m.quad(last-wing,last+wing,tip+edge,tip-edge,tint)
			m.quad(last+wing,last-wing,tip-edge,tip+edge,tint)
			for k in range(first,m.v.size()):
				var at_top := (k-first)%6 in [2,4,5]
				var centre := tip if at_top else last
				var t := u if at_top else u-0.25
				var side := (m.v[k]-centre).normalized()
				var tone := base.lerp(tint,smoothstep(0.13,0.90,t))
				if side.z>0.0: tone = tone.lerp(Color("ffe2a7"),0.14*t)
				m.c[k] = Color(tone,0.95-0.24*t)
				m.n[k] = (Vector3.UP+side*0.46+d*(0.52-0.33*t)).normalized()
			last = tip
			wing = edge
	return m.mesh()

# Keep flowers in one compact family at a real, open shoulder. Reject a
# footprint cut down to one or two seedlings by a road, bush or cliff.
static func _bloom_patch(w: World, p: Vector2, rng: RandomNumberGenerator, blooms: Array[Transform3D], roots := {}) -> void:
	var area := w.springs.wastes
	var count := rng.randi_range(4,7)
	var height := rng.randf_range(0.88,1.18)
	var wind := _wind(p)
	var axis := Vector2.from_angle(wind+rng.randf_range(-0.66,0.66))
	var stand: Array[Transform3D] = []
	var phase := rng.randf()*TAU
	for i in count:
		var t := sqrt(float(i)/count)
		var a := phase+i*2.39996+rng.randf_range(-0.19,0.19)
		var q := p+axis*(cos(a)*t*1.07)+axis.orthogonal()*(sin(a)*t*0.66)
		if not _clear(roots,q,1.0) or not area._free(q,false) or area._cliff(q): continue
		var s := height*rng.randf_range(0.87,1.13)*(1.14-0.38*t)
		var action := Basis(Vector3.UP,-wind+rng.randf_range(-0.92,0.92))
		var scale := Vector3(s,s*rng.randf_range(0.84,1.12),s)
		stand.append(Transform3D(action.scaled_local(scale),Vector3(q.x,w.ground(q.x,q.y)-0.014,q.y)))
	if stand.size()>=3: blooms.append_array(stand)

# The terminal spike is a soft, rounded brush. Use the same wind weight
# on the entire head as on its attachment to the slender stalk.
static func _catkin(m: Mk, head: Vector3, tangent: Vector3) -> void:
	var axis := tangent.normalized()
	var x := axis.cross(Vector3.FORWARD).normalized()
	var z := x.cross(axis)
	var prev := PackedVector3Array()
	var radii := [0.007,0.020,0.027,0.030,0.026,0.018,0.007]
	var lift := [-0.011,0.001,0.018,0.062,0.103,0.12,0.126]
	for layer in radii.size():
		var ring := PackedVector3Array()
		var centre := head+axis*float(lift[layer])+Vector3.RIGHT*0.00055*layer*layer
		for j in 6:
			var a := j*TAU/6+0.17*layer
			var ray := x*cos(a)+z*sin(a)
			ring.append(centre+ray*float(radii[layer])*(1.0+0.085*sin(9.1*j+layer)))
		if layer:
			for j in 6:
				var next := (j+1)%6
				m.quad(prev[j],prev[next],ring[next],ring[j],Color.WHITE)
		prev = ring
	for j in range(1,5): m.tri(prev[0],prev[j],prev[j+1],Color.WHITE)

# A few long, bowed stems emerge between sprays of low coral flowers.
# Upper leaves alternate up the stem and pick up light on their cupped rims.
static func _yarrow() -> Mesh:
	var m := Mk.new()
	for i in 5:
		var d := _ray(2.4*i)
		var right := Vector3(-d.z,0,d.x)
		var start := m.v.size()
		var base := d*0.098-Vector3.UP*0.123
		var joint := d*(0.13+0.05*cos(i))+Vector3.UP*(0.19+0.04*sin(i))
		var head := d*(0.21+0.061*sin(3.72*i))+Vector3(0.107,0.47+0.124*cos(i*2.2),0.034)
		if i==0: head = Vector3(0.231,0.72,0.081)
		var stalk := Color("663327")
		for stem in [[base,joint,0.011,0.008],[joint,head,0.008,0.005]]:
			var a: Vector3 = stem[0]
			var b: Vector3 = stem[1]
			for side: Vector3 in [right,d]:
				var l: Vector3 = side*stem[2]
				var r: Vector3 = side*stem[3]
				m.quad(a-l,a+l,b+r,b-r,stalk)
				m.quad(a+l,a-l,b-r,b+r,stalk)
		for j in 3:
			var origin := base.lerp(joint,0.68) if j==0 else joint.lerp(head,0.33*j-0.12)
			var blade := (right*(1 if j%2 else -1)+d*0.58).normalized()
			var elbow := origin+blade*0.068+Vector3.UP*0.055
			var end := elbow+blade*0.057+Vector3.UP*0.024
			var ribbon := Vector3(-blade.z,0.36,blade.x)*0.031
			var shade := Color("9d3822").lerp(Color("f58d50"),0.36*j)
			for s: int in [-1,1]:
				var wing := ribbon*s
				m.tri(origin,elbow-wing,elbow+wing,shade.darkened(0.18))
				m.quad(elbow+wing,elbow-wing,end-wing*0.26,end+wing*0.26,shade)
		var bloom := m.v.size()
		if i==0:
			_catkin(m,head,head-joint)
		else:
			var radius := 0.069+0.014*cos(i*2.68)
			var rim := Color("f6b478").lerp(Color("e86547"),0.56+0.36*sin(i*1.78))
			for j in 5:
				var axis := _ray(j*TAU/5+i)
				var tangent := Vector3(axis.z,0.36,-axis.x)*radius*0.36
				var mid := head+(axis*0.67+Vector3.UP*0.43)*radius
				var end := mid+(axis*0.31+Vector3.UP*(0.22+0.36*cos(i*3.1+j)))*radius
				for s: int in [-1,1]:
					var wing := tangent*s
					m.tri(head,mid-wing,mid+wing,Color("eb582a"))
					m.quad(mid+wing,mid-wing,end-wing*0.56,end+wing*0.56,rim)
			m.ball(head+Vector3.UP*0.018,Vector3(0.021,0.017,0.021),Color("ffc450"),5,3)
		for j in range(start,m.v.size()):
			var t := clampf(m.v[j].y/head.y,0.0,1.0) if j<bloom else 1.0
			m.n[j] = (Vector3.UP+d*0.37).normalized()
			if i==0 and j>=bloom:
				var u := smoothstep(-0.021,0.107,m.v[j].y-head.y)
				var fibre := 0.042*cos(j*1.83+head.x)
				m.c[j] = Color("a24923").lerp(Color("e69d58"),u+fibre)
				m.n[j] = (Vector3.UP+(m.v[j]-head-Vector3.UP*0.074)*10.3).normalized()
			m.c[j] = Color(m.c[j],0.95-0.23*t)
	return m.mesh()

# The old straw sites mark sheltered ground around rocks and trunks.
# Pick a few as anchors for small stands. Smaller trailing clumps lean
# with their neighbours, but bend across the slope as the contour turns.
static func _grass_stands(w: World, sites: Array, roots: Dictionary) -> Array[Transform3D]:
	var area := w.springs.wastes
	var rng := RandomNumberGenerator.new()
	rng.seed = 63311+Geo.map
	var room := {}
	var result: Array[Transform3D] = []
	var exposure := FastNoiseLite.new()
	exposure.seed = 8797+Geo.map
	exposure.frequency = 0.028
	exposure.fractal_octaves = 2
	for xf: Transform3D in sites:
		await w.breathe()
		var p := Vector2(xf.origin.x,xf.origin.z)
		if not _clear(room,p,9.0) or not _clear(roots,p,1.0): continue
		var growth := smoothstep(-0.61,0.59,exposure.get_noise_2dv(p))
		var vigour := 0.62*growth+0.38*rng.randf()
		_index(room,p,6.3+3.7*vigour+rng.randf_range(-1.1,1.1),9.0)
		if vigour<0.21: continue
		var wind := _wind(p)+0.26*exposure.get_noise_2dv(p+Vector2(61,0))
		var axis := _drift(w,p,wind).rotated(rng.randf_range(-0.23,0.23))
		var bend := rng.randf_range(-0.59,0.59)
		var used := {}
		var groups := 3 if vigour>0.72 else 2 if vigour>0.41 else 1
		var centre := p
		for rank in groups:
			var size := (0.75+0.49*vigour)*(1.0-0.19*rank)
			var count := roundi(4.0+8*vigour-2.7*rank)
			var span := sqrt(float(count))*0.237
			if rank:
				axis = axis.rotated(bend)
				centre += axis*(2.0*span+rng.randf_range(0.35,0.92))+axis.orthogonal()*bend
			var phase := rng.randf()*TAU
			var stand: Array[Transform3D] = []
			for j in count:
				var t := sqrt(float(j)/count)
				var a := 2.39996*j+phase+rng.randf_range(-0.24,0.24)
				var u := t*cos(a)
				var v := t*sin(a)
				var q := centre+span*(axis*(1.42*u)+axis.orthogonal()*(0.76*v+bend*u*u))
				if not _clear(used,q,0.5) or not _clear(roots,q,1.0): continue
				if not area._free(q,false) or area._cliff(q): continue
				var rise := size*(0.95-0.47*t-0.13*u)
				var spread := size*(0.99-0.29*t)*rng.randf_range(0.87,1.15)
				var scale := Vector3(spread,rise*rng.randf_range(0.82,1.08),spread)
				var basis := Basis(Vector3.UP,-wind+rng.randf_range(-0.48,0.48)).scaled_local(scale)
				var pos := Vector3(q.x,w.ground(q.x,q.y)-0.024*rise,q.y)
				stand.append(Transform3D(basis,pos))
				_index(used,q,0.26*spread,0.5)
			if stand.size()>=3:
				result.append_array(stand)
			elif rank==0:
				break
	return result

static func _grass() -> Mesh:
	return _leaf_fan(false)

func build(w: World) -> void:
	var area := w.springs.wastes
	if w.grove_mat and w.brush_mat:
		w.brush_mat.set_shader_parameter("amber_spray",await Amber.petal_mask(w))
		w.grove_mat.set_shader_parameter("amber_spray",await Amber.mask(w))
	await _shale(w,area)
	var rng := RandomNumberGenerator.new()
	rng.seed = 84131+Geo.map
	var groups := [[],[],[]]
	# Use existing obstacles as seed points. The sheltered side supports
	# larger plants, trailing off to a few grass blades and scattered chips.
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		await w.breathe()
		for kind in ["maple","dead","grave","rock"]:
			var src: PackedFloat32Array = w.data.props[cell].get(kind,PackedFloat32Array())
			for i in range(0,src.size(),6):
				if thinned(cell,kind,i/6): continue
				var p := Vector2(src[i],src[i+2])
				if w.biome(p.x,p.y)!=REGION: continue
				if rng.randf()>(0.47 if kind=="grave" else 0.87): continue
				var dir := Vector2.from_angle(_wind(p)+rng.randf_range(-0.48,0.48))
				var gap := (1.43 if kind=="rock" else 0.61)*float(root_size.get(p,src[i+4]))
				var count := rng.randi_range(9,26)
				var rich := rng.randf()
				for j in count:
					var t := rng.randf()
					var q := p+dir*(gap+t*count*0.34)+dir.orthogonal()*rng.randf_range(-1.8,1.8)
					if not area._free(q,false) or area._cliff(q): continue
					var k := 0 if rng.randf()<rich*0.87*(1.0-t*0.64) else 1 if rng.randf()<0.57 else 2
					var s := rng.randf_range(0.78,1.63)*(1.0-t*0.45)
					if k==2: s *= rng.randf_range(0.08,0.36)
					var yaw := rng.randf_range(-0.56,0.16) if k==1 else rng.randf()*TAU
					var basis := Basis(Vector3.UP,yaw).scaled_local(Vector3(s,s*(0.6 if k==2 else 1.0),s))
					var pos := Vector3(q.x,w.ground(q.x,q.y)-0.04*s,q.y)
					groups[k].append(Transform3D(basis,pos))
	# Clumps wrap the sheltered flank of a mesa. Keep gaps between banks
	# and let the outer, wind-exposed rim grade into shorter straw.
	for rock: Vector4 in w.mesas.pillars:
		await w.breathe()
		var centre := Vector2(rock.x,rock.y)
		var side := _wind(centre)+rng.randf_range(-0.55,0.55)
		for j in ceili(rock.z*3.0):
			var a := rng.randf_range(-1.26,1.26)
			if sin(a*6.7+side)<-0.61: continue
			var spread := rng.randf()
			var q := centre+Vector2.from_angle(side+a)*(rock.z+0.8+spread*3.4)
			if not area._free(q,false) or area._cliff(q): continue
			var k := 0 if spread<0.66 else 1
			var s := rng.randf_range(1.06,1.86)*(1.0-0.38*spread)
			var yaw := rng.randf()*TAU if k==0 else rng.randf_range(-0.51,0.18)
			var pos := Vector3(q.x,w.ground(q.x,q.y)-0.03,q.y)
			groups[k].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s),pos))
	await _hollows(w,groups[0],groups[1])
	var banks := [[],[],[]]
	var roots := await _islands(w,groups[0],banks)
	# Derive the damp soil and moss from the plants that actually grew.
	var damp: Array = banks[0]+banks[1]+banks[2]
	await _moisture_channels(w,damp,rng)
	area.texture.update(await moss_image(area,damp))
	var straw := await _grass_stands(w,groups[1],roots)
	for v in banks.size(): await area._scatter(_scrub(v),{0:banks[v]},123.0,true)
	await area._scatter(_grass(),{0:straw},59.0,true)
	await area._scatter(SpringArt.mesh("gravel",REGION),{0:groups[2]},76.0)

# Use the red channel of the GPU copy for a single, untiled moisture map.
# The planning image retains its region mask. Sheltered scrub clumps hold
# moisture longer, even where a long dry ridge cuts across the valley.
static func moss_image(area: Springs, shrubs: Array) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = 27463+Geo.map
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.042
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.48
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 6.4
	noise.domain_warp_frequency = 0.067
	var size := area.size_m
	var moisture := noise.get_image(size.x,size.y)
	moisture.convert(Image.FORMAT_L8)
	var mask := moisture.get_data()
	for bush: Transform3D in shrubs:
		await area.world.breathe()
		var p := Vector2(bush.origin.x,bush.origin.z)-Vector2(area.origin)-Vector2(0.5,0.5)
		var r := clampf(bush.basis.x.length()*3.4,1.9,4.7)
		for y in range(maxi(0,ceili(p.y-r)),mini(size.y,floori(p.y+r)+1)):
			for x in range(maxi(0,ceili(p.x-r)),mini(size.x,floori(p.x+r)+1)):
				var t := 1.0-p.distance_squared_to(Vector2(x,y))/(r*r)
				var k := y*size.x+x
				if t>0.0: mask[k] = maxi(mask[k],int(211.0*t))
	var pixels := area.field.get_data()
	for i in mask.size():
		if i & 0x7fff == 0: await area.world.breathe()
		pixels[4*i] = mask[i]
	return Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,pixels)

# Flat pieces weather off the red beds in narrow fans. A few tilted flakes
# catch the light while the smaller ones spill down the same loose face.
static func _shale(w: World, area: Springs) -> void:
	var stone := Mk.new()
	StoneArt.mass(stone,REGION,StoneArt.Cut.CHIP,Vector3.ZERO,Vector3(1.0,0.32,0.71),0.3)
	for i in stone.c.size():
		stone.c[i] = Color(stone.c[i].darkened(0.27),0.98)
	var random := RandomNumberGenerator.new()
	random.seed = 95387+Geo.map
	var chips: Array[Transform3D] = []
	# Prefer the break in slope below each exposed crest. Keep open sand,
	# town approaches and the flat arena free of evenly scattered pebbles.
	for j in range(0,area.size_m.y,16):
		await w.breathe()
		for i in range(0,area.size_m.x,16):
			var p := Vector2(area.origin)+Vector2(i+random.randf()*16.0,j+random.randf()*16.0)
			if not area._free(p,false): continue
			var tilt := Vector2(w.ground(p.x-3,p.y)-w.ground(p.x+3,p.y),w.ground(p.x,p.y-3)-w.ground(p.x,p.y+3))
			var weight := smoothstep(0.34,1.55,tilt.length())
			var bedrock := area.field.get_pixelv(Vector2i(p.floor())-area.origin).b
			if random.randf()>maxf(bedrock,weight*(0.93-0.54*_shelter(w,p))): continue
			var axis := Vector2.from_angle(tilt.angle()+random.randf_range(-0.77,0.77))
			var span := random.randf_range(3.4,9.4)
			var size := random.randf_range(0.31,0.89)
			for k in random.randi_range(11,24):
				var u := random.randf()
				var side := random.randf_range(-1.0,1.0)
				var q := p+axis*span*u+axis.orthogonal()*(1.86*side*(1.29-u)+0.52*sin(u*5.0))
				if not area._free(q,false): continue
				var scale := size*(1.0-0.75*u)*random.randf_range(0.28,1.03)*(1.0-0.5*absf(side))
				var up := Vector3(w.ground(q.x-0.5,q.y)-w.ground(q.x+0.5,q.y),1.0,w.ground(q.x,q.y-0.5)-w.ground(q.x,q.y+0.5)).normalized()
				if up.y<0.79: continue
				var yaw := -axis.angle()+random.randf_range(-1.4,1.4)
				var basis := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,yaw)
				basis = basis.scaled_local(Vector3(scale,scale*random.randf_range(0.64,1.14),scale))
				chips.append(Transform3D(basis,Vector3(q.x,w.ground(q.x,q.y)-0.046*scale,q.y)))
	await area._scatter(stone.mesh(),{0:chips},78.0)
