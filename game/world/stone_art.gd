class_name StoneArt
## A sloping bed, a fracture and a few clipped shoulders make each stone.
## The same cuts can be used at the scale of an outcrop or a chip of scree.

# Cool foot, local body colour, weathered upper face.
const PAINT := {
	Geo.B.PLAINS: ["52647b","818e9c","afb8b3"],
	Geo.B.FOREST: ["374e63","637a83","849b80"],
	Geo.B.ISLAND: ["766c69","a49482","d0bf9f"],
	Geo.B.SNOW: ["495c79","768caa","dae8ef"],
	Geo.B.DESERT: ["805647","b57d59","d8ac7c"],
	Geo.B.TOXIC: ["444450","706f70","979668"],
	Geo.B.CITY: ["4b5468","777f91","a6a9b0"],
	# Keep a trace of basin dust on the facets to balance the blue skylight.
	Geo.B.GRAVE: ["252326","3c3937","565450"],
	Geo.B.ZEN: ["51536c","807f8b","aca99c"],
	Geo.B.LAVA: ["542f34","4e4550","756773"],
	Geo.B.VOID: ["292d4a","505176","797da6"],
	Geo.B.CLOUD: ["858aae","b4bddd","e6e5ef"],
	Geo.B.CAVE: ["423949","796375","9a8994"],
	Geo.B.DEEP: ["26465a","437381","7faaa9"],
}

# Clip an oversized clockwise quad against every other face. Shared edges
# then follow the actual intersection of the slanted rock planes.
static func _face(cut: Plane, cuts: Array[Plane]) -> PackedVector3Array:
	var n := cut.normal
	var p := n*cut.d
	var u := n.cross(Vector3.UP if absf(n.y)<0.9 else Vector3.RIGHT).normalized()*4.0
	var v := u.cross(n)
	var poly := PackedVector3Array([p-u-v,p+u-v,p+u+v,p-u+v])
	for plane in cuts:
		if plane == cut: continue
		var clipped := PackedVector3Array()
		var last := poly[-1]
		var start := plane.distance_to(last)
		for point in poly:
			var end := plane.distance_to(point)
			if start*end<0.0: clipped.append(last.lerp(point,start/(start-end)))
			if end<=0.0: clipped.append(point)
			last = point
			start = end
		poly = clipped
		if poly.size()<3: break
	return poly

# Different primary slopes keep silhouettes distinct from every direction.
# Tiny scree only needs the broad planes. Basalt columns have tighter lips.
enum Cut { DIP, RIDGE, SHELF, CHIP, COLUMN, SPIRE }
const BED := [
	Plane(0.26,1.0,-0.09,0.93), Plane(-0.11,1.0,0.38,0.99),
	Plane(-0.19,1.0,-0.11,0.94), Plane(0.29,1.0,0.15,0.91),
	Plane(0.09,1.0,-0.055,0.98), Plane(-0.11,1.0,0.03,0.99)
]

static func _cuts(shape: int) -> Array[Plane]:
	var roof: Plane = BED[shape]
	var cuts: Array[Plane] = [Plane(Vector3.DOWN,0.30 if shape==Cut.SPIRE else 1.14),roof.normalized()]
	var prism := shape==Cut.COLUMN
	var count := 6 if prism or shape==Cut.CHIP else 7
	for i in count:
		var a := TAU*i/count+0.19*shape
		var wave := sin(3.71*i+2.27*shape)
		if not prism: a += wave*0.13
		var width := 0.87 if prism else 0.89+wave*0.065
		var slope := 0.02 if prism else 0.089+0.14*cos(i*2.76+shape)
		if shape==Cut.SPIRE: slope = width-0.11+0.12*cos(a)
		var wall := Vector3(cos(a),slope,sin(a))
		cuts.append(Plane(wall,width).normalized())
		if shape==Cut.CHIP: continue
		if shape==Cut.SPIRE:
			cuts.append(Plane(Vector3(wall.x,slope-0.38,wall.z),width-0.19).normalized())
			continue
		var bevel := 0.072 if prism else 0.21+0.10*sin(i*2.41+shape)
		var rise := 1.8 if prism else 0.91+0.25*wave
		cuts.append(Plane(wall+roof.normal*rise,width+roof.d*rise-bevel).normalized())
	match shape:
		Cut.DIP: cuts.append(Plane(-0.83,1.0,0.31,1.24).normalized())
		Cut.RIDGE: cuts.append(Plane(0.32,1.0,-0.87,0.98).normalized())
		Cut.SHELF: cuts.append(Plane(0.72,1.0,0.46,1.38).normalized())
		Cut.CHIP: cuts.append(Plane(-0.85,1.0,-0.61,1.06).normalized())
		Cut.COLUMN: cuts.append(Plane(-1.0,1.72,-0.43,2.42).normalized())
	return cuts

static func mass(m: Mk, biome: int, shape: int, at: Vector3, size: Vector3, yaw: float) -> void:
	var parent := m.xf
	m.xf = parent*Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),at)
	var palette: Array = PAINT.get(biome,PAINT[Geo.B.PLAINS])
	var foot := Color(palette[0])
	var body := Color(palette[1])
	var cap := Color(palette[2])
	var cuts := _cuts(shape)
	var normal_basis := m.xf.basis.inverse().transposed()
	for cut in cuts:
		var face := _face(cut,cuts)
		# A little shared light at the bevels keeps the planar silhouettes
		# crisp without drawing a hard outline around every triangle.
		var n := (normal_basis*cut.normal).normalized()
		var exposure := smoothstep(0.13,0.95,n.y)
		var top := body.lerp(cap,exposure)
		for j in range(2,face.size()):
			# Exactly aligned bevels can leave a duplicate corner.
			if (face[j]-face[0]).cross(face[j-1]-face[0]).length_squared()<1e-10: continue
			var first := m.v.size()
			m.tri(face[0],face[j-1],face[j],body)
			for k in 3:
				var q := face[0 if k==0 else j+k-2]
				var radial := (normal_basis*Vector3(q.x,q.y-0.25,q.z)).normalized()
				m.n[first+k] = n.lerp(radial,0.22).normalized()
				var tint := foot.lerp(top,smoothstep(-0.41,0.86,q.y)+0.10*(1.0-exposure))
				m.c[first+k] = Color(tint,0.98)
	m.xf = parent

# The three arrangements share the 1.35 m collision radius. A short split
# runs only partway through the rock, leaving one dominant mass.
static func boulder(m: Mk, biome: int, variant: int) -> void:
	var base := m.xf
	if biome==Geo.B.ISLAND or biome==Geo.B.DESERT:
		m.xf = base*Transform3D(Basis.from_scale(Vector3(1.04,0.91,1.0)),Vector3.ZERO)
	match variant:
		0:
			mass(m,biome,Cut.DIP,Vector3(-0.09,0,0),Vector3(1.38,1.55,1.27),0.10)
			mass(m,biome,Cut.CHIP,Vector3(0.94,0,0.52),Vector3(0.65,0.57,0.56),-0.38)
			mass(m,biome,Cut.CHIP,Vector3(1.43,-0.06,-0.17),Vector3(0.36,0.32,0.38),0.27)
		1:
			mass(m,biome,Cut.RIDGE,Vector3(0.04,0,-0.18),Vector3(1.35,1.74,1.20),0.04)
			mass(m,biome,Cut.DIP,Vector3(-0.32,0,0.74),Vector3(1.10,0.81,0.64),0.21)
		_:
			mass(m,biome,Cut.SHELF,Vector3(0.39,0,-0.03),Vector3(1.05,1.58,1.31),-0.16)
			mass(m,biome,Cut.RIDGE,Vector3(-0.87,0,0.12),Vector3(0.64,1.06,1.17),-0.27)
			mass(m,biome,Cut.CHIP,Vector3(-0.42,0.0,-1.18),Vector3(0.63,0.46,0.42),0.16)
	m.xf = base

static func ledge(m: Mk, biome: int) -> void:
	mass(m,biome,Cut.SHELF,Vector3(-0.33,0,0),Vector3(1.01,0.43,0.68),0.09)
	mass(m,biome,Cut.CHIP,Vector3(0.72,0,0.16),Vector3(0.61,0.28,0.48),0.28)
	mass(m,biome,Cut.CHIP,Vector3(1.21,0,-0.19),Vector3(0.24,0.18,0.25),-0.32)

static func gravel(m: Mk, biome: int) -> void:
	mass(m,biome,Cut.CHIP,Vector3.ZERO,Vector3(1.14,0.79,0.88),0.0)

static func basalt(m: Mk) -> void:
	mass(m,Geo.B.LAVA,Cut.COLUMN,Vector3(-0.22,0,-0.18),Vector3(0.86,3.62,0.84),0.02)
	mass(m,Geo.B.LAVA,Cut.COLUMN,Vector3(0.86,0,-0.39),Vector3(0.63,2.68,0.74),0.16)
	mass(m,Geo.B.LAVA,Cut.COLUMN,Vector3(-0.97,0,0.49),Vector3(0.56,2.27,0.71),0.04)
	mass(m,Geo.B.LAVA,Cut.COLUMN,Vector3(0.37,0,0.77),Vector3(0.83,1.64,0.69),-0.05)
	mass(m,Geo.B.LAVA,Cut.RIDGE,Vector3(-0.72,0,-0.85),Vector3(0.74,0.94,0.57),0.21)

static func stalag(m: Mk) -> void:
	mass(m,Geo.B.CAVE,Cut.SPIRE,Vector3.ZERO,Vector3(0.79,3.01,0.70),0.18)
	mass(m,Geo.B.CAVE,Cut.SPIRE,Vector3(0.55,0,0.26),Vector3(0.43,1.48,0.49),2.85)
	mass(m,Geo.B.CAVE,Cut.SPIRE,Vector3(-0.49,0,-0.36),Vector3(0.42,0.93,0.46),-0.67)
