class_name ZenLandmarks
## Decorative timber and metalwork only. The kit owns the walls, colliders
## and lit windows on both the baked and shuffled maps.
const INK := Color("302939")
const TILE := Color("443848")
const BEAM := Color("842f32")
const LACQUER := Color("bb4336")
const GOLD := Color("efbd68")
const BRONZE := Color("bc793d")

# WorldGen._aside may move either building around its origin. The long
# lintel and lowest roof each identify a unique frame in the local kit.
static func _frame(world: World, tower: bool) -> Transform3D:
	var centre: Vector2 = Geo.arena_in(Geo.B.ZEN).p if tower else Geo.town(Geo.B.ZEN).p
	var size := Vector3(25.5,3.2,25.5) if tower else Vector3(37,1.4,3.8)
	var shape := "cone" if tower else "box"
	for cell in world.data.kit:
		if Realms.layer(cell)!=0 or (Realms.corner(cell)+Vector2(64,64)).distance_to(centre)>210: continue
		var src: PackedFloat32Array = world.data.kit[cell].get(shape,PackedFloat32Array())
		for i in range(0,src.size(),20):
			if not is_equal_approx(src[i+5],size.y): continue
			var x := Vector3(src[i],src[i+4],src[i+8])
			var z := Vector3(src[i+2],src[i+6],src[i+10])
			if not is_equal_approx(x.length(),size.x) or not is_equal_approx(z.length(),size.z): continue
			var p := Vector3(src[i+3],src[i+7],src[i+11])
			return Transform3D(Basis(x.normalized(),Vector3.UP,z.normalized()),p-Vector3.UP*(7.4 if tower else 29.2))
	return Transform3D(Basis.IDENTITY,Vector3.INF)

static func gate(world: World) -> Vector2:
	var p := _frame(world,false).origin
	return Vector2(p.x,p.z)

static func build(world: World) -> void:
	for tower: bool in [false,true]:
		var frame := _frame(world,tower)
		if not frame.origin.is_finite(): continue
		var m := Mk.new()
		if tower: _pagoda(m)
		else: _torii(m)
		var node := MeshInstance3D.new()
		node.name = "Pagoda" if tower else "Torii"
		node.transform = frame
		node.mesh = m.mesh()
		node.material_override = world.prop_mat
		world.surface.add_child(node)

# Sweep a shallow ridge over the old flat beam, turning up at both ends.
static func _cap(m: Mk) -> void:
	var last := PackedVector3Array()
	for i in range(-8,9):
		var u := i/8.0
		var x := u*20.4
		var y := 28.12+0.82*pow(u,12)
		var h := 30.12+1.69*pow(u,6)
		var row := PackedVector3Array([Vector3(x,y,-2.07),Vector3(x,y,2.07),
				Vector3(x,h-0.37,2.12),Vector3(x,h-0.20,2.12),Vector3(x,h+0.53,0),
				Vector3(x,h-0.20,-2.12),Vector3(x,h-0.37,-2.12)])
		for j in row.size():
			if i>-8:
				var tint := GOLD if j==3 or j==6 else TILE if j==4 or j==5 else INK
				m.quad(last[j-1],last[j],row[j],row[j-1],tint)
			if absi(i)==8:
				var p := Vector3(x,h-0.81,0)
				if i<0: m.tri(p,row[j],row[j-1],TILE)
				else: m.tri(p,row[j-1],row[j],TILE)
		last = row

static func _cord(x: float) -> Vector3:
	return Vector3(x,18.54+0.0174*x*x,0)

static func _torii(m: Mk) -> void:
	_cap(m)
	# A single gilt blossom on each face of the lintel tablet.
	m.box(Vector3(0,24.4,0),Vector3(3.56,4.44,1.08),GOLD)
	m.box(Vector3(0,24.4,0),Vector3(3.22,4.08,1.24),INK)
	for s: int in [-1,1]:
		for i in 5:
			var a := i*TAU/5
			m.at(Vector3(0,24.4,s*0.64),Vector3(0,0,a))
			m.ball(Vector3(0,0.69,0),Vector3(0.39,0.50,0.12),GOLD,6,2)
		m.at()
		m.ball(Vector3(0,24.4,s*0.65),Vector3(0.21,0.21,0.14),BRONZE,6,2)
		for y in [2.22,20.45,26.23]:
			m.cyl(Vector3(s*11,y,0),1.43,1.52,0.46,INK,14)
			m.cyl(Vector3(s*11,y+0.12,0),1.53,1.53,0.13,GOLD,14)
		m.at(Vector3(14.59*s,24.46,0))
		m.cyl(Vector3(0,1.36,0),0.071,0.071,1.42,BRONZE)
		m.ball(Vector3.ZERO,Vector3(0.73,1.04,0.73),Color("ff9853",0),10,5)
		for j: int in [-1,1]:
			m.cyl(Vector3(0,j*0.84,0),0.52,0.52,0.28,INK)
		m.cyl(Vector3(0,-1.25,0),0.21,0.081,0.65,LACQUER)
		m.at()
	for i in range(-12,12):
		var a := _cord(i*0.88)
		var b := _cord((i+1)*0.88)
		m.xf = Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))),a.lerp(b,0.5))
		m.cyl(Vector3.ZERO,0.193,0.193,a.distance_to(b)+0.04,Color("c79350") if i%2 else Color("dba961"),7,false)
	m.at()
	# Folded shide hang below the rope, well above the clear path.
	for j in range(-2,3):
		var p := _cord(j*3.62)
		var half := Vector3(0.32,0,0)
		for i in 4:
			var q := p+Vector3(0.46 if i%2 else -0.46,-0.58+absi(j)*0.043,0.24 if i%2 else -0.24)
			var tint := Color("fff9e9") if i%2 else Color("e6dfdf")
			m.quad(p-half,p+half,q+half,q-half,tint)
			m.quad(p+half,p-half,q-half,q+half,tint)
			p = q

# World._unit uses a nine-sided cone. Interpolate on those same chords,
# not a circle, to tuck the tiles into the original roof on every face.
static func _eaves(m: Mk, y: float, r: float) -> void:
	var last := PackedVector3Array()
	var paint := [INK,LACQUER,TILE,GOLD,BEAM]
	for i in 28:
		var a := (i/3)*TAU/9.0
		var b := a+TAU/9.0
		var d := Vector3(cos(a),0,sin(a)).lerp(Vector3(cos(b),0,sin(b)),(i%3)/3.0)
		var lift := 0.39 if i%3==0 else 0.0
		var lip := d*(r+0.37+lift)+Vector3.UP*y
		var row := PackedVector3Array([d*(r*0.74)+Vector3.UP*(y+0.54),
				lip+Vector3.UP*(0.14+lift),lip+Vector3.UP*(-0.18+lift),
				lip+Vector3.UP*(-0.31+lift*0.68),d*(r*0.74)+Vector3.UP*(y-0.19)])
		if i>0:
			for j in row.size(): m.quad(last[j-1],last[j],row[j],row[j-1],paint[j])
		last = row

static func _pagoda(m: Mk) -> void:
	for k in 5:
		var w := 17.0-k*2.5
		var r := 0.35*w
		var y := k*6.6
		_eaves(m,y+5.8,w*0.75)
		# Horizontal bands fall between the two window rows. The narrow
		# posts align with the kit shader's 2.6 m window spacing.
		m.box(Vector3(0,y+2.98,0),Vector3(2*r+0.51,0.38,2*r+0.51),BEAM)
		m.box(Vector3(0,y+3.23,0),Vector3(2*r+0.72,0.16,2*r+0.72),INK)
		m.box(Vector3(0,y+5.62,0),Vector3(2*r+1.16,0.43,2*r+1.16),BEAM)
		for i in 4:
			m.at(Vector3(0,y,0),Vector3(0,i*PI*0.5,0))
			m.box(Vector3(r,2.69,r),Vector3(0.52,5.78,0.52),BEAM)
			m.box(Vector3(r,5.25,r),Vector3(0.81,0.35,0.81),BRONZE)
			for s: int in [-1,1]:
				m.box(Vector3(1.30*s,2.74,r+0.04),Vector3(0.23,5.61,0.26),LACQUER)
				m.box(Vector3(r*0.83*s,5.56,r*1.33),Vector3(0.44,0.44,r*0.78),BEAM)
			m.at()
	# The baked mast starts above the roof. A bronze lotus base spans the
	# gap and thin rings taper toward its gold tip.
	m.cyl(Vector3(0,35.34,0),1.23,0.75,1.64,INK,12)
	m.cyl(Vector3(0,36.36,0),0.71,1.14,0.76,BRONZE,12)
	m.cyl(Vector3(0,40.51,0),0.44,0.31,8.02,TILE,10)
	for i in 9:
		var r := 1.17-i*0.083
		m.cyl(Vector3(0,37.15+i*0.76,0),r,r*0.87,0.22,GOLD,10)
	m.ball(Vector3(0,44.72,0),Vector3(0.53,0.71,0.53),GOLD,9,4)
	m.cyl(Vector3(0,45.67,0),0.38,0.0,1.38,BRONZE,9)
