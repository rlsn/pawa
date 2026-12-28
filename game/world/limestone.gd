class_name Limestone
## Thin rock faces fitted to steep coastal slopes. The terrain underneath
## remains authoritative for movement, ground queries and the waterline.
const LEVEL := 6.4
const TILE := 80
const SURF := Color("626e79")
const BED := Color("8d8982")
const CAP := Color("afa58c")

static func build(area: Springs) -> void:
	var w := area.world
	var patches := {}
	var tufts := {}
	var stone_mat := w.terrain_material(true)
	var foot := Mk.new()
	StoneArt.mass(foot,Geo.B.ISLAND,StoneArt.Cut.DIP,Vector3.ZERO,Vector3.ONE,0.0)
	for site: Array in w.once("cliffs",_sites.bind(area)):
		var mid: Vector2 = site[0]
		var cell := Vector2i((mid/TILE).floor())
		if not patches.has(cell):
			patches[cell] = Mk.new()
			tufts[cell] = SpringArt.Crown.new()
		_face(w,patches[cell],tufts[cell],mid,site[1],site[2],foot)
	_draw(w,patches,stone_mat)
	_draw(w,tufts,w.grove_mat)

static func _sites(area: Springs) -> Array:
	var w := area.world
	var sites := []
	var centres := {}
	# Each grid edge crosses the height contour at most once, independently
	# of the coastline's orientation. Do not decorate beaches or access paths.
	var start := Vector2i((Vector2(area.origin)/Geo.STEP).ceil())
	var end := Vector2i((Vector2(area.origin+area.size_m)/Geo.STEP).floor())
	for z in range(start.y,end.y):
		for x in range(start.x,end.x):
			var p := Vector2(x,z)*Geo.STEP
			var h := w.ground(p.x,p.y)
			for d in [Vector2.RIGHT,Vector2.DOWN]:
				var q: Vector2 = p+d*Geo.STEP
				var other := w.ground(q.x,q.y)
				if (h<LEVEL)==(other<LEVEL) or absf(other-h)<2.4: continue
				var mid := p.lerp(q,(LEVEL-h)/(other-h))
				if w.biome(mid.x,mid.y)!=Geo.B.ISLAND: continue
				var out := Vector2(w.ground(mid.x-3,mid.y)-w.ground(mid.x+3,mid.y),
						w.ground(mid.x,mid.y-3)-w.ground(mid.x,mid.y+3))
				if out.length_squared()<66.0: continue
				out = out.normalized()
				var toe := mid+out*6.5
				var rim := mid-out*7.0
				if w.ground(toe.x,toe.y)>0.32 or w.ground(rim.x,rim.y)<11.2: continue
				if not _clear(area,mid) or not _clear(area,rim) or not _clear(area,toe): continue
				var id := Vector2i((mid/6.0).floor())
				var size := 2.75+2.86*(0.5+0.5*sin(mid.dot(Vector2(0.48,0.37))))
				var overlap := false
				for dx in range(-1,2):
					for dz in range(-1,2):
						var key := id+Vector2i(dx,dz)
						if not centres.has(key): continue
						var c: Vector3 = centres[key]
						if mid.distance_to(Vector2(c.x,c.y))<maxf(3.4,0.57*(c.z+size)): overlap = true
				if overlap: continue
				centres[id] = Vector3(mid.x,mid.y,size)
				sites.append([mid,out,size])
	return sites

static func _draw(w: World, patches: Dictionary, material: ShaderMaterial) -> void:
	for k in patches:
		var m: Mk = patches[k]
		if m.v.is_empty(): continue
		var node := MeshInstance3D.new()
		node.mesh = SpringArt._surface(m)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.surface.add_child(node)

static func _clear(area: Springs, p: Vector2) -> bool:
	var uv := Vector2i((p-Vector2(area.origin)).floor())
	if not Rect2i(Vector2i.ZERO,area.size_m).has_point(uv): return false
	var c := area.field.get_pixelv(uv)
	return c.r>0.68 and c.g<0.04 and c.a<0.03 and not area.world.blocked(p.x,p.y) and Extras.road(area.world.data,p)>7.0

# Solve along the outward normal for the waterline, waist and shoulder.
# Interpolating between these gives large planes despite the terrain grid.
static func _section(w: World,p: Vector2,d: Vector2,y: float) -> Vector2:
	var lo := -8.0
	var hi := 7.0
	for i in 7:
		var t := 0.5*(lo+hi)
		var test := p+d*t
		if w.ground(test.x,test.y)>y: lo = t
		else: hi = t
	return p+d*((lo+hi)*0.5)

static func _face(w: World, m: Mk, plants: SpringArt.Crown, p: Vector2, out: Vector2, width: float, foot: Mk) -> void:
	var seed_value := p.dot(Vector2(0.71,-0.52))
	var side := Vector2(-out.y,out.x)
	var tilt := sin(seed_value*2.47)*0.72
	var crest := w.ground(p.x-out.x*7.0,p.y-out.y*7.0)
	var crown := crest-0.22-1.08*(0.5+0.5*cos(seed_value*1.3))
	var ledge := 0.44+0.17*sin(seed_value*1.19)
	var cleft := smoothstep(-0.17,0.68,cos(seed_value*2.6))
	var prev := PackedVector3Array()
	var exposure := 0.83+0.33*cos(seed_value)
	# Build the full section before emitting triangles. An unsuitable last
	# sample must not leave half a slab with an open vertical side.
	var profile: Array[PackedVector3Array] = []
	var sprout := Vector3.ZERO
	for u: float in [-1.06,-0.73,-0.21+0.27*cos(seed_value),0.66,1.06]:
		var base := p+side*u*width
		var top := minf(w.ground(base.x-out.x*7.5,base.y-out.y*7.5)-0.14,
				crown+u*tilt+0.68*sin(3.2*u+seed_value)-0.72*u*u)
		if top<8.8 or w.ground(base.x+out.x*7.0,base.y+out.y*7.0)>1.2: return
		var a := _section(w,base,out,-0.55)
		var b := _section(w,base,out,top*ledge)
		var c := _section(w,base,out,top)
		var row := PackedVector3Array()
		# A recessed seam and one displaced upper bed. Bury the outer edges.
		var lip := 1.0-smoothstep(0.72,1.0,absf(u))
		var relief := exposure*(0.91+0.16*sin(4.0*u+seed_value))
		var split := ledge+(0.021+0.11*sin(seed_value*0.93))*u
		var heights := [-0.09,0.055,split-0.049,split,split+0.035,0.79+0.047*u,0.918,0.982,1.0]
		var offsets := [-0.35,0.48,1.0,0.94-0.38*cleft,0.97+0.23*cleft,1.12,0.91,0.43,-0.68]
		for j in heights.size():
			var t: float = heights[j]
			var q := a.lerp(b,(t+0.55/top)/(ledge+0.55/top)) if t<ledge else b.lerp(c,(t-ledge)/(1.0-ledge))
			q += side*(tilt*(t-0.48)+0.27*u*sin(t*PI))
			q += out*(float(offsets[j])*lip*relief-0.71*(1.0-lip))
			var y := t*top
			if j>=5:
				# Follow the real shelf instead of intersecting the bank with
				# a straight chord. Round the lip, then tuck it below the soil.
				var anchor := _section(w,base,out,y)
				q = anchor + side*(tilt*0.38) + out*(float(offsets[j])*lip*relief-0.74*(1.0-lip))
			if j==heights.size()-1 or lip<0.01: y = minf(y,w.ground(q.x,q.y)-0.26)
			row.append(Vector3(q.x,y,q.y))
		profile.append(row)
	for column in profile.size():
		var row := profile[column]
		var top := row[7].y
		if column==2: sprout = row[7]
		if column>0:
			var facet := 0.06*sin(column*2.0+seed_value)
			for j in row.size()-1:
				var first := m.v.size()
				m.quad(prev[j],row[j],row[j+1],prev[j+1],BED)
				for i in range(first,m.v.size()):
					var v := m.v[i]
					var tint := SURF.lerp(BED,smoothstep(-0.24,4.3,v.y))
					tint = tint.lerp(CAP,0.54*smoothstep(0.34,1.0,v.y/top))
					if j==3: tint = tint.darkened(0.084*cleft)
					elif j==6 or j==2: tint = tint.lightened(0.058 if j==6 else 0.049*cleft)
					var edge := 0.105 if column==1 or column==4 else 0.0
					m.c[i] = Color(tint.darkened(edge+facet),0.98)
					m.n[i] = m.n[i].lerp(Vector3(out.x,0.32,out.y).normalized(),0.81-0.24*cleft if j==3 else 0.34).normalized()
		prev = row
	var front := Vector3(out.x,0.0,out.y)
	var along := Vector3(side.x,0.0,side.y)
	# Embed asymmetric, shore-worn blocks in the foot of the steepest banks.
	# Use the same chipped silhouette as the island boulders, sheared back
	# into the slope so that the playable beach stays clear.
	var point := 0.5+0.5*sin(p.x*0.16+p.y*0.083)
	# A broken bed projects through some faces below the rim. Lean it
	# back into the same slope, leaving the crest and path walkable.
	if sin(seed_value*1.61)>-0.26:
		var y := crest*(0.44+0.205*cos(seed_value))
		var lip := _section(w,p,out,y)
		var joint := Vector3(lip.x,y,lip.y)-front*0.06
		var side_extent := width*(0.66+0.27*point)
		var plane := Basis(-along*side_extent,(Vector3.UP-0.54*front+0.23*along)*(1.3+1.46*point),front*1.76)
		m.xf = Transform3D(plane,joint)
		StoneArt.mass(m,Geo.B.ISLAND,StoneArt.Cut.SHELF,Vector3.ZERO,Vector3.ONE,0.22*sin(seed_value))
		StoneArt.mass(m,Geo.B.ISLAND,StoneArt.Cut.DIP,Vector3(0.87,-0.45,0.14),Vector3(0.48,0.62,0.76),-0.36)
		m.xf = Transform3D.IDENTITY
	if point+0.33*sin(seed_value*1.95)>0.37:
		var toe := _section(w,p,out,0.0)
		var h := 1.03+point*(2.78+1.97*sin(seed_value*1.17))
		for j in 2:
			var scale := 1.0 if j==0 else 0.49+0.19*cos(seed_value)
			var centre := Vector3(toe.x,-0.21,toe.y)+along*(j*0.81-0.19)*width
			var basis := Basis(-along*(width*(0.91+0.35*sin(seed_value))*scale),
					(Vector3.UP-front*0.38+along*0.36*cos(seed_value))*h*scale,
					front*(0.93+1.01*scale))
			var normals := basis.inverse().transposed()
			for i in foot.v.size():
				var v := centre+basis*foot.v[i]
				m.v.append(v)
				m.n.append((normals*foot.n[i]).normalized())
				m.c.append(Color(SURF.lerp(foot.c[i].darkened(0.12),smoothstep(-0.24,3.98,v.y)),0.98))
	if cos(seed_value*1.53)<-0.15: return
	var foliage := Color("637137").lerp(Color("ac963d"),0.48+0.35*cos(seed_value))
	for j in 3:
		var size := 1.51+0.60*cos(j*2.31+seed_value)
		var root := sprout+along*(j-1)*width*0.29-front*0.31
		root.y = maxf(root.y,w.ground(root.x,root.z))-0.03
		var s := Vector3(size,0.38*size,size*0.92)
		SpringArt._leaves(plants,root,s,foliage,true)
		for k in 4:
			var v := (front+along*(k-1.5)*0.79).normalized()
			plants.sprig(root+v*size*0.31,v*size*1.02+Vector3.UP*0.69,along*size*0.68,foliage,Vector3.UP)
		if j==1 or cos(seed_value+j)<0.07: continue
		var vine := root+front*(size*0.65)
		for k in 3:
			var length := (1.56-0.26*k)*(0.97+0.32*sin(seed_value+j))
			var d := (front*0.52+Vector3.DOWN+along*0.17*sin(k+j))*length
			plants.sprig(vine,d,along*(1.22-0.27*k),foliage.darkened(0.08*k),front)
			vine += d*0.69
