## Low growth around the mineral vents. Only the vents change navigation.
## A fern bends when the player walks through it. The little shale flakes
## stay put and never catch the player's feet.
extends RefCounted

enum { SEDGE, FERN, BELL, SHALE, BUD }
const REACH := [57.0,88.0,73.0,66.0,112.0]
const FLEX := [1.0,0.78,0.9,0.0,0.0]
const WIND := Vector2(0.944,0.330)
const ROOT := Color("285657")
const UP := Vector3.UP
const EAST := Vector3.RIGHT

var rng := RandomNumberGenerator.new()
var batches := {}
var occupied := {}
var town: Vector2
var arena: Vector2

static func build(world: World, colonies: Array) -> void:
	if colonies.is_empty(): return
	var bed = new()
	bed.town = Geo.town(Geo.B.TOXIC).p
	bed.arena = Geo.arena_in(Geo.B.TOXIC).p
	for colony: Vector3 in colonies:
		await world.breathe()
		bed._skirt(world,Vector2(colony.x,colony.z),colony.y)
		if colony.y>=2.1 or colony.y<1.0: bed._runners(world,Vector2(colony.x,colony.z),colony.y)
	await bed._draw(world)

# A broken chain of younger growth follows one or two fissures per
# chimney. Make the outermost buds small enough to disappear in sedge.
func _runners(w: World, p: Vector2, r: float) -> void:
	var a := rng.randf()*TAU
	for i in (3 if r>5.2 else 1):
		a += rng.randf_range(1.12,2.47)
		var dir := Vector2.from_angle(a)
		var tip := p+dir*(r+(rng.randf_range(1.3,3.6) if r>1.0 else 0.46))
		var size := rng.randf_range(0.46,0.84)*minf(1.0,1.21*r)
		for j in rng.randi_range(2,4):
			_root(w,BUD,tip,dir,size,0.5)
			tip += size*(1.29*dir+dir.orthogonal()*rng.randf_range(-0.91,0.91))
			size *= rng.randf_range(0.54,0.81)

# A break in the upwind face exposes the blue shale. On the sheltered
# side the tall clumps overlap and send out shorter, curved runners.
func _skirt(w: World, p: Vector2, radius: float) -> void:
	rng.seed = hash([Geo.map,p,7883])
	var rank := smoothstep(0.74,7.0,radius)
	var angle := WIND.angle()+rng.randf_range(-1.04,1.04)
	var sweep := rng.randf_range(3.4,5.85)
	var lobes := clampi(roundi(radius*0.94+2.0),2,11)
	var hue := rng.randf_range(0.1,0.88)
	var dominant := rng.randi_range(0,lobes-1)
	for i in lobes:
		var a := angle+sweep*((i+rng.randf_range(0.16,0.84))/lobes-0.5)
		var out := Vector2.from_angle(a)
		var start := p+out*(radius*rng.randf_range(1.04,1.22)+0.25)
		var fall := Vector2(w.ground(start.x-1,start.y)-w.ground(start.x+1,start.y),
				w.ground(start.x,start.y-1)-w.ground(start.x,start.y+1))
		var axis := (out+WIND*0.62+fall.limit_length(0.58)).normalized()
		var scale := rng.randf_range(0.75,1.21)*(0.85+0.5*rank)
		if i==dominant: scale *= 1.28
		var reach := (1.28+1.36*rank+maxf(0.0,out.dot(WIND))*1.85)*scale
		var warm := clampf(hue+rng.randf_range(-0.25,0.25),0.0,1.0)
		var hand := 1.0 if rng.randf()<0.5 else -1.0
		var across := axis.orthogonal()*hand
		var tip := start+axis*reach+across*reach*rng.randf_range(-0.34,0.4)
		var side := start.lerp(tip,0.47)+across*reach*rng.randf_range(0.1,0.51)
		var path := start
		var flower := rng.randf()<0.29 or i==dominant
		var stone := i!=dominant and rng.randf()<0.24
		var count := clampi(ceili(reach*1.54),3,13)
		for j in count:
			var t := j/float(count)
			var mass := 1.0-smoothstep(0.08,1.0,t)
			var q := start.lerp(side,t).lerp(side.lerp(tip,t),t)
			var dir := (WIND+(q-path).limit_length(0.42)).normalized()
			path = q
			q += across*rng.randf_range(-0.52,0.52)*scale*(0.31+0.69*mass)
			var size := scale*(0.30+0.73*mass)*rng.randf_range(0.87,1.16)
			if j==0 or (j==1 and count>=5):
				_root(w,SHALE,q-axis*0.174,dir,size*1.37,warm)
			if (j==0 or (j==1 and reach>3.1) or (j==2 and i==dominant)) and not stone:
				_root(w,FERN,q,dir,size*(1.08 if j==0 else 0.74),warm)
			if flower and j in [1,2] and not stone:
				_root(w,BELL,q+across*0.34*size,dir,size,warm)
			_root(w,SEDGE,q-across*0.31*size,dir,size,warm)
			if mass>0.37:
				var spur := q+across*size*rng.randf_range(0.31,0.86)
				_root(w,SHALE if stone else SEDGE,spur,dir,size*0.79,warm)
				if j==0: _root(w,SEDGE,q-axis*size*0.42,dir,size*0.83,warm)
	# A few low steps on the exposed side of a large vent. The short spur
	# follows the lee of a slab and dies back well before the main fans do.
	if radius<2.2 or sweep>5.31: return
	var out := -Vector2.from_angle(angle+rng.randf_range(-0.48,0.48))
	var heel := p+out*(radius*1.07+0.61)
	var wing := out.orthogonal()*(1.0 if rng.randf()<0.5 else -1.0)
	var guide := (WIND+wing*0.39).normalized()
	for j in 6:
		var at := heel+out*0.56*j+wing*(0.56*sin(0.45*j)+rng.randf_range(-0.29,0.29))
		var size := (0.88+0.49*rank)*(1.0-0.127*j)
		if j<3: _root(w,SHALE,at,guide,size*1.42,hue)
		if j==1: _root(w,FERN,at+wing*0.24,guide,size*1.12,hue)
		if j==2 and hue>0.36: _root(w,BELL,at-wing*0.09,guide,size,hue)
		_root(w,SEDGE,at-wing*0.45*size,guide,size,hue)

func _root(w: World, kind: int, p: Vector2, axis: Vector2, size: float, tint: float) -> void:
	var spacing := 0.69 if kind==FERN else 0.38
	var spot := Vector3i(floori(p.x/spacing),kind,floori(p.y/spacing))
	if occupied.has(spot): return
	if p.distance_squared_to(town)<61*61 or p.distance_squared_to(arena)<62*62: return
	if w.biome(p.x,p.y)!=Geo.B.TOXIC or Extras.road(w.data,p)<6.38+0.51*size: return
	var h := w.ground(p.x,p.y)
	if h<0.19 or w.blocked(p.x,p.y): return
	var slope := Vector3(w.ground(p.x-0.42,p.y)-w.ground(p.x+0.42,p.y),0.84,
			w.ground(p.x,p.y-0.42)-w.ground(p.x,p.y+0.42)).normalized()
	if slope.y<0.81: return
	occupied[spot] = true
	var yaw := -axis.angle()+rng.randf_range(-0.51,0.51)
	if kind==SHALE or kind==BUD: yaw += rng.randf_range(-1.18,1.18)
	var frame := Basis(Quaternion(UP,slope))*Basis(UP,yaw)
	frame *= Basis.from_scale(Vector3(1.0,rng.randf_range(0.88,1.15),rng.randf_range(0.81,1.13))*size)
	var xf := Transform3D(frame,Vector3(p.x,h-0.02*size,p.y))
	var limit := float(REACH[kind])*clampf(0.65+0.28*size,0.69,1.0)
	var params := Color(limit,tint+rng.randf_range(-0.16,0.16),rng.randf()*TAU,FLEX[kind])
	var cell := Vector3i(floori(p.x/48.0),kind,floori(p.y/48.0))
	if not batches.has(cell): batches[cell] = []
	batches[cell].append([xf,params])

func _draw(w: World) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/sector_flora.gdshader")
	var forms := [_sedge(),_fern(),_bells(),_shale(),preload("res://world/sector_spire.gd").form("bud",3)]
	for cell: Vector3i in batches:
		await w.breathe()
		var roots: Array = batches[cell]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = forms[cell.y]
		mm.instance_count = roots.size()
		var extent := AABB(roots[0][0].origin,Vector3.ZERO)
		for i in roots.size():
			mm.set_instance_transform(i,roots[i][0])
			# In the WebGL compatibility renderer the instance colour
			# multiplies the paint on the shared mesh.
			mm.set_instance_color(i,Color.WHITE)
			mm.set_instance_custom_data(i,roots[i][1])
			extent = extent.expand(roots[i][0].origin)
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = mm
		patch.material_override = w.sector.mat if cell.y==BUD else material
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.custom_aabb = extent.grow(3.0)
		patch.visibility_range_end = float(REACH[cell.y])+0.5*extent.size.length()+1.0
		w.surface.add_child(patch)

# Index the shared edges in each curved blade. Vertex normals belong to
# the overall fan, so the leaves keep a continuous wash of colour.
class Fan:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var weights := PackedVector2Array()
	var indices := PackedInt32Array()

	func point(p: Vector3, n: Vector3, c: Color, glow := 0.0) -> int:
		vertices.append(p)
		normals.append(n.normalized())
		colours.append(c)
		weights.append(Vector2(glow,clampf(p.y*1.26,0.0,1.0)))
		return vertices.size()-1

	func join(a: int, b: int) -> void:
		indices.append_array([a,a+1,b,b,a+1,b+1])

	func finish() -> ArrayMesh:
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = vertices
		parts[Mesh.ARRAY_NORMAL] = normals
		parts[Mesh.ARRAY_COLOR] = colours
		parts[Mesh.ARRAY_TEX_UV] = weights
		parts[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
		return mesh

static func _ray(a: float) -> Vector3:
	return Vector3(cos(a),0.0,sin(a))

# Drooping at the fringe, upright at the heart. Several combs rise from
# the same base, with one or two long blades curling out over the mud.
static func _sedge() -> ArrayMesh:
	var m := Fan.new()
	for j in 6:
		var out := _ray(j*2.4)
		var root := out*0.143-UP*0.092
		var tone := Color("1b8373").lerp(Color("6abd72"),0.45+0.43*sin(j*3.69))
		var axis := (out*(0.31+0.14*j)+EAST*0.63).normalized()
		var side := axis.cross(UP)
		for i in (4 if j<3 else 3):
			var seed := j*4.17+i*2.46
			var base := root+side*(i-1.5)*0.04+axis*0.036*sin(seed)
			var length := 0.49+0.066*sin(seed*1.72)-0.025*j
			var reach := axis*(0.164+0.07*j+0.046*cos(seed))+side*(i-1.5)*0.125
			var width := (side+axis*0.37*cos(seed*1.39))*0.030
			var normal := UP+out*0.45+side*0.21*sin(seed)
			var light := tone.lerp(Color("a6cc79"),0.14+0.08*cos(seed)+0.13*(1.0-j/5.0))
			var steps := 3 if j<3 else 4
			for k in range(steps+1):
				var t := float(k)/steps
				var centre := base+UP*length*(1.74*t-(0.68+j*0.116)*t*t)+reach*t*t
				var wing := (width+UP*0.016*sin(seed+t*2.6))*(0.85+0.28*sin(t*PI)-0.81*t*t)
				var c := ROOT.lerp(light,smoothstep(0.03,1.0,t))
				var n := normal+axis*(t-0.5)*0.36
				var index := m.point(centre-wing,n-side*0.11,c)
				m.point(centre+wing,n+side*0.11,c.lerp(light,0.09))
				if k>0: m.join(index-2,index)
	return m.finish()

# A curved leaf shifts from cool teal to sage at the outer shoulder.
# Both sides bend towards the same tip, with a slight twist in the blade.
static func _leaf(m: Fan, p: Vector3, tip: Vector3, width: Vector3, n: Vector3, tint: Color) -> void:
	var side := width.normalized()
	var light := tint.lerp(Color("98ce82"),0.36)
	var bend := p.lerp(tip,0.44)+UP*width.length()*0.58
	var lip := p.lerp(tip,0.83)+UP*width.length()*0.38
	var a := m.point(p,n,ROOT.lerp(tint,0.64))
	m.point(bend-width,n-side*0.21,tint)
	m.point(bend+width,n+side*0.21,tint.lerp(light,0.38))
	m.point(lip-width*0.64,n-side*0.09,tint.lerp(light,0.74))
	m.point(lip+width*0.72,n+side*0.14,light)
	m.point(tip,n,light)
	m.indices.append_array([a,a+1,a+2,a+1,a+3,a+2,a+2,a+3,a+4,a+3,a+5,a+4])

# Pinnae get shorter and paler towards the curled end of each frond.
static func _fern() -> ArrayMesh:
	var m := Fan.new()
	for i in 5:
		var d := _ray(i*2.4+0.48)
		var wing := d.cross(UP)
		var reach := d*(0.24+0.106*i)+EAST*(0.14+0.08*sin(i*1.42))
		var h := 0.96-0.064*i
		var root := d*0.104-UP*0.093
		var colour := Color("278571").lerp(Color("4cb187"),0.46+0.29*sin(i*3.83))
		var last := 0
		for k in 8:
			var t := k/7.0
			var p := root+UP*(h*t*(1.78-t*(0.83+i*0.093)))+reach*t*t
			var across := wing*(0.020-0.014*t)
			var rib := ROOT.lerp(Color("79b880"),t)
			var index := m.point(p-across,UP-d*0.3,rib)
			m.point(p+across,UP,rib)
			if k>0: m.join(last,index)
			last = index
			if k<2 or k>=7: continue
			for hand: float in [-1.0,1.0]:
				var tint := ROOT.lerp(colour,smoothstep(0.04,0.74,t+0.075*hand*sin(i+k*1.79)))
				var tip := p+wing*hand*(0.102+0.17*sin(t*3.35))*h
				tip += d*(0.058+0.087*t)+UP*(0.188-0.15*t-0.017*i+0.023*hand)
				var width := (d*(0.048+0.015*t)+UP*(0.061-0.011*i))*(1.13-0.46*t)
				_leaf(m,p,tip,width,UP+d*0.33+wing*0.24*hand,tint)
		var end := m.vertices[last]
		_leaf(m,end,end+d*0.135+UP*(0.085-0.031*i),wing*0.047,UP+d*0.17,colour)
	return m.finish()

# Three stems share one colour family. A bent stalk carries the larger
# bloom above two younger buds. Their curled lips fold around a warm heart.
static func _bells() -> ArrayMesh:
	var m := Fan.new()
	for i in 3:
		var d := _ray(i*2.4+0.36)
		var foot := d*(0.043+0.074*i)-UP*0.094
		var tip := foot+d*(0.136+0.037*sin(2.91*i))+EAST*0.111+UP*(0.77-0.139*i)
		var radius := 0.09-0.013*i
		var axis := (UP+d*(0.74-0.16*i)).normalized()
		var frame := Basis(Quaternion(UP,axis))
		var last := 0
		for k in 5:
			var t := k*0.25
			var p := foot.lerp(tip,t)-(EAST+d*0.42)*0.056*sin(t*PI)
			var tint := ROOT.lerp(Color("7ca571"),smoothstep(0.05,1.0,t))
			var ring := m.vertices.size()
			for j in 3:
				var side := _ray(j*TAU/3.0)
				m.point(p+side*(0.017-0.007*t),UP+side*0.54,tint)
				if k:
					var next := (j+1)%3
					m.indices.append_array([last+j,last+next,ring+j,ring+j,last+next,ring+next])
			last = ring
			if k==1 or k==2:
				var side := d.cross(UP)*(1.0 if k==1 else -1.0)
				var end := p+(side*0.147+UP*0.131+d*0.059)*(1.23-0.17*k)
				_leaf(m,p,end,d*0.05,UP+side*0.46,Color("429b78"))
		var colour := Color("da8490") if i!=2 else Color("d2a169")
		var rim := Color("f5bcad") if i!=2 else Color("f3d398")
		var heart := m.point(tip+axis*radius*0.97,axis,Color("e7aa65"),0.44)
		var lobes := 5-i
		var sides := lobes*4
		for j in sides:
			var a := j*TAU/sides
			var out := frame*_ray(a)
			var petal := sqrt(0.5-0.5*cos(a*lobes))
			var open := 1.0-0.11*i
			var cup := out*open+axis*0.77
			var lip := out*open*(0.81+0.29*petal)+axis*(1.0+0.33*petal+0.081*sin(2*a+i))
			m.point(tip+out*radius*0.23,out+UP*0.27,Color("935e68"))
			m.point(tip+(cup-out*0.085)*radius,out+UP*0.39,colour.lerp(rim,0.23*petal),0.15)
			m.point(tip+lip*radius,out*0.41+axis,rim.lerp(colour,0.37*(1.0-petal)),0.34)
			var a0 := heart+1+j*3
			var a1 := heart+1+((j+1)%sides)*3
			m.join(a0,a1)
			m.join(a0+1,a1+1)
			m.indices.append_array([a0+2,a1+2,heart])
	return m.finish()

# Three overlapping low plates carry a single cool wash under the foliage.
static func _shale() -> ArrayMesh:
	var m := Fan.new()
	for i in 3:
		var d := _ray(i*2.4)
		var p := d*0.137*i-UP*0.125
		var r := 0.212-0.036*i
		var top := p+UP*(0.282-0.047*i)+EAST*0.092+d*0.027
		var colour := Color("35596a").lerp(Color("37726f"),0.43+0.24*sin(i*1.58))
		var centre := m.point(top+UP*0.047,UP,colour.lerp(Color("7d9a87"),0.26))
		for j in 8:
			var a := j*TAU/8.0
			var out := _ray(a)
			var basis := (out+EAST*0.37*out.x)*r*(1.0+0.13*sin(a*3+i))
			var cap := top+UP*(0.034*sin(a+i*1.27))
			var edge := colour.lerp(Color("80a497"),0.29+0.08*cos(2.0*a+i))
			m.point(p+basis,out,ROOT)
			m.point(cap+basis*0.94,out+UP*0.44,colour)
			m.point(cap+basis*0.62+UP*0.034,UP+out*0.29,edge)
			var a0 := centre+1+j*3
			var a1 := centre+1+((j+1)%8)*3
			m.join(a0,a1)
			m.join(a0+1,a1+1)
			m.indices.append_array([a0+2,a1+2,centre])
	return m.finish()
