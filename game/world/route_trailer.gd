## Half-buried service trailer. Drawbar points down -Z, axle along X.
const IRON := Color("462b2b")
const RUST := Color("803e2c")
const OXIDE := Color("ae5534")
const RUBBER := Color("292126")
const ASH := Color("ad794c")
const OAK := Color("72432e")
const PINE := Color("90603f")
const TEAL := Color("4d7473")
const BONE := Color("ecd5a3")

static func _beam(m: Mk, a: Vector3, b: Vector3, w: float, h: float, tint: Color) -> void:
	var base := m.xf
	m.xf = base*Transform3D(Basis.looking_at(a-b,Vector3.UP),a.lerp(b,0.5))
	m.box(Vector3.ZERO,Vector3(w,h,a.distance_to(b)+0.008),tint)
	m.xf = base

# Turn a strip between two (radius, height) pairs. Both the folded rim
# and the drum hoops share vertices with the surfaces on either side.
static func _ring(m: Mk, a: Vector2, b: Vector2, tint: Color, sides: int) -> void:
	for i in sides:
		var u := Vector3(cos(i*TAU/sides),0,sin(i*TAU/sides))
		var v := Vector3(cos((i+1)*TAU/sides),0,sin((i+1)*TAU/sides))
		var p := Vector3.UP*a.y
		var q := Vector3.UP*b.y
		if a.x>0: m.tri(p+u*a.x,p+v*a.x,q+v*b.x,tint)
		if b.x>0: m.tri(p+u*a.x,q+v*b.x,q+u*b.x,tint)

static func _wheel(m: Mk, side: float) -> void:
	m.at(Vector3(side*0.85,0.374,0.47),Vector3(0,0,-side*PI*0.5))
	var rim := [
		Vector2(0.238,-0.071), Vector2(0.309,-0.085), Vector2(0.441,-0.105),
		Vector2(0.49,-0.067), Vector2(0.49,0.068), Vector2(0.443,0.109),
		Vector2(0.329,0.104), Vector2(0.308,0.080), Vector2(0.298,0.108),
		Vector2(0.258,0.108), Vector2(0.238,0.066)
	]
	var paint := [IRON,RUST,RUBBER,Color("403237"),RUBBER,Color("473638"),RUBBER,IRON,RUST,BONE,OXIDE]
	for i in rim.size():
		_ring(m,rim[i-1],rim[i],paint[i],16)
	var hub := m.xf
	for i in 8:
		m.xf = hub.rotated_local(Vector3.UP,i*PI*0.25+0.16*side)
		m.box(Vector3(0.16,0.024,0),Vector3(0.201,0.076,0.053),ASH if i==2 else OXIDE,0.86)
	m.xf = hub
	m.cyl(Vector3.ZERO,0.096,0.115,0.19,IRON,8)
	m.cyl(Vector3(0,0.11,0),0.093,0.078,0.058,RUST,8)
	m.cyl(Vector3(0,0.137,0),0.046,0.040,0.022,ASH,6)

# A jagged paint line leaves the actual timber exposed along the grain.
static func _board(m: Mk, w: float, y: float, wood: Color, paint: Color, phase: float) -> void:
	var top := Vector3(-w,y+0.098,0.03)
	var foot := Vector3(-w,y-0.098,0.03)
	var seam := Vector3(-w,y-0.07,0.03)
	var back := Vector3.FORWARD*0.06
	m.quad(top,foot,foot+back,top+back,wood)
	for i in 8:
		var x := w*(float(i+1)*0.25-1.0)
		var a := Vector3(x,y+0.097+0.012*sin(i*2.5+phase),0.03)
		var b := Vector3(x,y-0.098,0.03)
		var c := Vector3(x,y-0.042+0.037*sin(i*3.49+phase),0.03)
		if i==3 and phase>3.0:
			a.y -= 0.071
			c.y -= 0.014
		m.quad(top,a,c,seam,paint)
		m.quad(seam,c,b,foot,wood)
		m.quad(top+back,a+back,a,top,wood.lightened(0.12))
		m.quad(a+back,top+back,foot+back,b+back,wood)
		top = a
		seam = c
		foot = b
	m.quad(top,top+back,foot+back,foot,wood)
	m.quad(foot,foot+back,Vector3(-w,foot.y,-0.03),Vector3(-w,foot.y,foot.z),wood)

static func _stake(m: Mk, x: float) -> void:
	m.box(Vector3(x,0.737,0.026),Vector3(0.098,0.589,0.084),RUST)
	m.box(Vector3(x,0.998,0.026),Vector3(0.117,0.064,0.103),IRON)
	for y: float in [0.61,0.886]:
		var p := Vector3(x,y,0.068)
		for j in 6:
			var a := Vector2.from_angle(-TAU*j/6)*0.028
			var b := Vector2.from_angle(-TAU*(j+1)/6)*0.028
			m.tri(p+Vector3.BACK*0.022,p+Vector3(a.x,a.y,0),p+Vector3(b.x,b.y,0),ASH)

static func _bed(m: Mk) -> void:
	m.at(Vector3(0,0.374,0.47),Vector3(0,0,PI*0.5))
	m.cyl(Vector3.ZERO,0.058,0.058,1.68,IRON)
	m.at()
	for i in 6:
		m.box(Vector3((i-2.5)*0.21,0.474,0.36),Vector3(0.203,0.092,2.31),PINE if i%2 else OAK)
	for s: float in [-1.0,1.0]:
		m.at()
		m.box(Vector3(s*0.56,0.399,0.36),Vector3(0.165,0.137,2.41),IRON)
		_beam(m,Vector3(s*0.53,0.39,-0.69),Vector3(s*0.038,0.055,-1.546),0.091,0.106,RUST)
		m.at(Vector3(s*0.625,0,0.36),Vector3.UP*s*PI*0.5)
		_board(m,1.15,0.624,OAK,PINE,s)
		_board(m,1.15,0.844,PINE,TEAL,3.4+s)
		for x: float in [-1.092,-0.101,1.092]: _stake(m,x)
		m.at(Vector3(0,0,0.36+s*1.178),Vector3.UP*(PI if s<0 else 0.0))
		_board(m,0.65,0.624,OAK,OXIDE,s+2.0)
		_board(m,0.65,0.844,PINE,OAK,s+4.0)
		m.box(Vector3(0,0.432,0),Vector3(1.376,0.142,0.135),RUST)
		for x: float in [-0.48,0.48]:
			m.box(Vector3(x,0.69,0.037),Vector3(0.071,0.518,0.056),IRON)
			if s>0:
				m.box(Vector3(x,0.451,0.073),Vector3(0.211,0.135,0.062),RUBBER)
				m.box(Vector3(x,0.451,0.117),Vector3(0.155,0.082,0.04),Color("d33a26"))
	m.at()
	m.box(Vector3(0,0.053,-1.533),Vector3(0.182,0.117,0.278),IRON,0.76)
	m.torus(Vector3(0,0.025,-1.727),0.081,0.032,OXIDE,10,4)

static func _drum(m: Mk) -> void:
	# The big tank lies on its side between two webbing straps.
	m.at(Vector3(-0.029,0.9,-0.236),Vector3(0,0,-PI*0.5))
	var red := Color("a53722")
	for s: float in [-1.0,1.0]:
		var profile := [
			Vector2(0,0.451), Vector2(0.357,0.451), Vector2(0.36,0.473),
			Vector2(0.39,0.473), Vector2(0.39,0.439), Vector2(0.38,0.431),
			Vector2(0.38,0.21), Vector2(0.398,0.197), Vector2(0.398,0.163),
			Vector2(0.38,0.154), Vector2(0.38,0.088), Vector2(0.38,0)
		]
		var paint := [RUST,IRON,OXIDE,IRON,RUST,red,OXIDE,IRON,RUST,red,BONE]
		for i in paint.size():
			var a: Vector2 = profile[i]*Vector2(1,s)
			var b: Vector2 = profile[i+1]*Vector2(1,s)
			_ring(m,b if s>0 else a,a if s>0 else b,paint[i],12)
	m.cyl(Vector3(-0.242,0.471,0.068),0.071,0.065,0.052,IRON,6)
	m.at()
	for x: float in [-0.369,0.274]:
		var last := Vector3(x,0.52,-0.682)
		for i in 7:
			var a := PI*i/6
			var p := Vector3(x,0.9+0.398*sin(a),-0.236-0.398*cos(a))
			_beam(m,last,p,0.062,0.029,ASH)
			last = p
		_beam(m,last,Vector3(x,0.52,0.24),0.062,0.029,ASH)
		m.box(Vector3(x,1.302,-0.236),Vector3(0.10,0.042,0.092),IRON)

static func _cargo(m: Mk) -> void:
	m.at(Vector3(0.167,0.52,0.876),Vector3.UP*0.121)
	m.box(Vector3(0,0.314,0),Vector3(0.696,0.628,0.761),OAK)
	for i in 4:
		m.box(Vector3(0,0.646,(i-1.5)*0.187),Vector3(0.692,0.05,0.18),TEAL if i!=1 else PINE)
	for s: float in [-1.0,1.0]:
		m.box(Vector3(s*0.285,0.69,0),Vector3(0.087,0.041,0.813),ASH)
		m.box(Vector3(0,0.566,s*0.396),Vector3(0.765,0.102,0.047),TEAL)
		for t: float in [-1.0,1.0]:
			m.box(Vector3(s*0.338,0.33,t*0.371),Vector3(0.085,0.656,0.081),PINE)
	# A short-handled hammer left on the slatted lid.
	_beam(m,Vector3(-0.17,0.693,0.285),Vector3(0.15,0.716,-0.247),0.052,0.045,ASH)
	_beam(m,Vector3(0.026,0.723,-0.291),Vector3(0.214,0.723,-0.178),0.085,0.093,IRON)
	m.at(Vector3(-0.435,0.51,0.686),Vector3(0,-0.128,-0.051))
	m.box(Vector3(0,0.297,0),Vector3(0.261,0.595,0.496),TEAL)
	m.box(Vector3(0,0.639,0),Vector3(0.264,0.095,0.50),TEAL,0.78)
	m.box(Vector3(0,0.752,0.055),Vector3(0.061,0.047,0.284),IRON)
	for z: float in [-0.063,0.176]:
		m.box(Vector3(0,0.71,z),Vector3(0.054,0.101,0.046),IRON)
	m.cyl(Vector3(0,0.699,-0.145),0.065,0.057,0.042,OXIDE,7)

static func mesh() -> ArrayMesh:
	var m := Mk.new()
	_bed(m)
	_wheel(m,-1.0)
	_wheel(m,1.0)
	_drum(m)
	_cargo(m)
	var model := m.mesh()
	var salvage := ShaderMaterial.new()
	salvage.shader = preload("res://shaders/route_salvage.gdshader")
	salvage.set_shader_parameter("patina",preload("res://data/ground_detail.png"))
	model.surface_set_material(0,salvage)
	return model
