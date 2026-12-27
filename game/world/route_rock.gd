## Route 99. A wind-cut window and the broken fins that once held up its roof.
## All roots are at grade. Only the legs and talus extend below the root.
const FOOT := Color("6a403a")
const WALL := Color("b97234")
const DUST := Color("eab363")

static var sandstone: ShaderMaterial

static func material() -> ShaderMaterial:
	if sandstone == null:
		sandstone = ShaderMaterial.new()
		sandstone.shader = preload("res://shaders/route_rock.gdshader")
		sandstone.set_shader_parameter("mineral",preload("res://data/ground_detail.png"))
	return sandstone

# One metre along X before instance scaling. Two offset loops and a high
# point give each scatter batch a light, worn face and a buried dark foot.
const GRAVEL := [Color("995e32"),Color("bf823f"),Color("916044"),Color("ce9953")]
# Half width, rise, width of the harder upper plate and slope of its cut.
const CHIPS := [Vector4(0.39,0.39,0.69,0.24),Vector4(0.31,0.22,0.84,0.14),
		Vector4(0.34,0.30,0.75,0.32),Vector4(0.42,0.18,0.86,0.18)]

static func pebble(variant: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19037+variant*421
	var shape: Vector4 = CHIPS[variant%4]
	var half_z := shape.x
	var h := shape.y
	var turn := rng.randf_range(-0.25,0.25)
	var split := Vector2.from_angle(turn+variant*1.84+0.72)
	var shift := split*0.067
	var tilt := Vector3(-split.x*h*shape.w/0.42,1.0,-split.y*h*shape.w/half_z).normalized()
	var tint: Color = GRAVEL[variant%4]
	var pts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for j in 8:
		var dir := Vector2.from_angle(turn+j*TAU/8.0+0.13*sin(j*3.14+variant*1.92))
		dir = Vector2(signf(dir.x)*pow(absf(dir.x),0.71),signf(dir.y)*pow(absf(dir.y),0.71))
		var broken := smoothstep(0.51,0.99,dir.dot(split.orthogonal()))
		var r := dir*Vector2(0.51,half_z)*(rng.randf_range(0.91,1.09)-broken*0.16)
		var shoulder := r*(shape.z+0.067*dir.dot(split)-0.18*broken)+shift*0.62
		var rise := h*(0.82+dir.dot(split)*shape.w-0.18*broken+rng.randf_range(-0.054,0.054))
		var side := Vector3(dir.x,0,dir.y*0.51/half_z).normalized()
		pts.append(Vector3(r.x,-0.16,r.y))
		var rim := r.lerp(shoulder,0.61)
		pts.append(Vector3(rim.x,rise*0.82,rim.y))
		pts.append(Vector3(shoulder.x,rise,shoulder.y))
		normals.append((side-Vector3.UP*0.18).normalized())
		normals.append((side+Vector3.UP*(0.47-0.18*dir.dot(split))).normalized())
		normals.append((tilt+side*(0.54+broken*0.24)).normalized())
		colors.append(FOOT.lerp(tint,0.11).darkened(0.26))
		colors.append(tint.darkened(0.16+0.15*broken))
		colors.append(tint.darkened(0.11*broken))
		var a := j*3
		var b := (a+3)%24
		index.append_array(PackedInt32Array([a,b,b+1,a,b+1,a+1,a+1,b+1,b+2,a+1,b+2,a+2,24,a+2,b+2]))
	pts.append(Vector3(shift.x,h,shift.y))
	normals.append(tilt)
	colors.append(tint.lerp(Color("f5cf86"),0.23))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = pts
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	out.surface_set_material(0,material())
	return out

static func mesh(kind: String, variant: int) -> Mesh:
	var m := Mk.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 91271+variant*379
	var side := 1.0 if variant%2 else -1.0
	match kind:
		"arch":
			_window(m,rng)
			# The upthrown side carries most of the surviving cliff. The
			# other buttress breaks down into broad steps beside the road.
			_bed(m,rng,Vector2(-12.58,0),Vector2(4.29,4.57),14.66,7.0,19,0.14,Vector2(0.064,0.026))
			_bed(m,rng,Vector2(-15.39,-0.63),Vector2(2.06,3.75),13.25,7.0,12,0.25,Vector2(0.12,-0.05))
			_bed(m,rng,Vector2(-11.95,3.21),Vector2(2.87,1.68),8.65,7.0,11,0.40,Vector2(-0.22,-0.11))
			_bed(m,rng,Vector2(-14.13,3.31),Vector2(1.60,1.42),11.62,7.0,9,0.43,Vector2(0.08,-0.12))
			_bed(m,rng,Vector2(-12.79,4.04),Vector2(3.18,1.12),2.17,7.0,11,0.20,Vector2(0.03,-0.18))
			_bed(m,rng,Vector2(12.67,0),Vector2(4.43,4.28),8.38,7.0,18,0.21,Vector2(-0.16,-0.057))
			_bed(m,rng,Vector2(14.45,1.25),Vector2(3.02,3.58),4.72,7.0,12,0.27,Vector2(-0.23,-0.13))
			_bed(m,rng,Vector2(11.90,-3.27),Vector2(2.87,1.74),3.24,7.0,10,0.28,Vector2(0.26,0.05))
			_bed(m,rng,Vector2(11.68,3.11),Vector2(1.57,1.32),6.78,7.0,9,0.42,Vector2(-0.14,-0.19))
			_bed(m,rng,Vector2(13.31,3.94),Vector2(3.86,1.06),1.79,7.0,12,0.15,Vector2(0.08,-0.16))
		"fin":
			_ridge(m,rng,variant,side)
		"spire":
			# Remnants left on the flanks of a mesa. Keep a low plinth
			# below a single raised corner and a sloping secondary break.
			var h: float = [4.4,5.54,2.85,3.35,6.87][variant%5]
			var dip := Vector2(side*0.105,rng.randf_range(-0.11,0.11))
			_bed(m,rng,Vector2.ZERO,Vector2(2.22,2.09),h*0.39,3.0,14,0.10,dip*0.72)
			_bed(m,rng,Vector2(0.34*side,-0.23),Vector2(1.89,1.73),h,3.0,13,0.19,dip)
			_bed(m,rng,Vector2(-0.75*side,0.53),Vector2(1.51,1.58),h*0.62,3.0,10,0.18,dip*1.52)
			_bed(m,rng,Vector2(-0.11,-1.13),Vector2(1.64,1.01),h*0.23,3.0,9,0.22,dip*1.41)
			_bed(m,rng,Vector2(0.41*side,1.29),Vector2(1.24,0.89),h*0.26,3.0,8,0.14,Vector2(-0.05,-0.16))
		"slab":
			var dip := Vector2(side*0.32,0.16*cos(variant*1.7))
			_bed(m,rng,Vector2(0.11*side,-0.14),Vector2(1.44,1.04),1.24,1.3,9,0.22,dip)
			_bed(m,rng,Vector2(-0.57*side,0.65),Vector2(0.94,0.56),0.63,1.3,7,0.28,dip*0.76)
			_bed(m,rng,Vector2(0.60*side,0.85),Vector2(0.55,0.34),0.34,1.3,6,0.18,-dip*0.89)
		_:
			push_error("Unknown Route 99 stone: "+kind)
			return null
	var out := m.mesh()
	out.surface_set_material(0,material())
	return out

# Different stages of dissection of a single dipping bed. Masses share
# a fracture direction, but relief, depth and the exposed side vary.
static func _ridge(m: Mk, rng: RandomNumberGenerator, variant: int, side: float) -> void:
	var h := rng.randf_range(9.5,11.7)
	var dip := Vector2(side,0.36*sin(variant*2.17+0.43))
	match variant%5:
		0: # Long, unbroken dip slope over a thin apron of fallen slabs.
			_bed(m,rng,Vector2.ZERO,Vector2(7.57,3.85),h*0.77,6.0,21,0.23,dip*0.32)
			_bed(m,rng,Vector2(-2.2,2.78),Vector2(4.11,1.51),h*0.32,6.0,12,0.29,dip*0.28)
			_bed(m,rng,Vector2(5.26,-0.49),Vector2(2.71,3.1),h*0.24,6.0,10,0.22,dip*0.18)
			_bed(m,rng,Vector2(-3.54,-2.45),Vector2(2.28,1.51),h*0.68,6.0,11,0.38,dip*0.21)
		1: # Broad table under the isolated end of a wall.
			_bed(m,rng,Vector2.ZERO,Vector2(7.76,4.04),h*0.34,6.0,18,0.17,dip*0.18)
			_bed(m,rng,Vector2(2.66,-0.39),Vector2(4.75,3.37),h*1.02,6.0,19,0.25,dip*0.154)
			_bed(m,rng,Vector2(-2.01,0.61),Vector2(3.44,2.86),h*0.70,6.0,13,0.30,dip*0.17)
			_bed(m,rng,Vector2(3.64,2.17),Vector2(1.65,1.51),h*0.72,6.0,10,0.36,dip*0.22)
			_bed(m,rng,Vector2(-0.54,2.52),Vector2(2.82,1.42),h*0.49,6.0,11,0.39,Vector2(0.14,-0.28))
			_bed(m,rng,Vector2(-2.93,-2.30),Vector2(2.14,1.53),h*0.56,6.0,9,0.36,dip*0.22)
		2: # Three overlapping plates exposed at successively lower levels.
			_bed(m,rng,Vector2(-3.78,-0.53),Vector2(3.92,3.19),h*0.84,6.0,14,0.19,dip*0.14)
			_bed(m,rng,Vector2(0.13,0.31),Vector2(4.73,3.80),h*0.55,6.0,15,0.17,dip*0.11)
			_bed(m,rng,Vector2(4.62,0.27),Vector2(3.28,3.18),h*0.30,6.0,11,0.21,dip*0.17)
			_bed(m,rng,Vector2(-4.04,2.45),Vector2(2.58,1.71),h*0.31,6.0,10,0.38,dip*0.26)
		3: # A narrow slot between two teeth of a receding escarpment.
			_bed(m,rng,Vector2(-2.94,-0.52),Vector2(4.13,3.16),h*1.04,6.0,16,0.28,dip*0.076)
			_bed(m,rng,Vector2(3.58,-0.88),Vector2(3.31,2.79),h*0.83,6.0,14,0.31,-dip*0.145)
			_bed(m,rng,Vector2(0.47,0.77),Vector2(4.5,2.27),h*0.51,6.0,15,0.27,dip*0.29)
			_bed(m,rng,Vector2(3.48,1.86),Vector2(4.12,1.92),h*0.23,6.0,13,0.22,dip*0.36)
			_bed(m,rng,Vector2(-4.28,2.09),Vector2(2.51,1.56),h*0.41,6.0,10,0.28,Vector2(0.32,-0.23))
			_bed(m,rng,Vector2(-1.05,2.11),Vector2(1.77,1.46),h*0.694,6.0,12,0.28,Vector2(0.115,-0.027))
			_bed(m,rng,Vector2(-1.53,3.03),Vector2(2.85,1.33),h*0.191,6.0,12,0.21,-dip*0.29)
			_bed(m,rng,Vector2(4.25,1.75),Vector2(1.63,1.58),h*0.48,6.0,11,0.28,Vector2(-0.21,-0.077))
			_bed(m,rng,Vector2(0.48,3.11),Vector2(2.19,1.12),h*0.114,6.0,10,0.24,Vector2(0.36,-0.34))
			_bed(m,rng,Vector2(1.77,2.81),Vector2(2.73,1.12),h*0.268,6.0,12,0.28,Vector2(-0.28,-0.10))
			_bed(m,rng,Vector2(-3.68,1.92),Vector2(1.27,1.29),h*0.76,6.0,10,0.32,Vector2(0.27,-0.15))
		_: # A low, eroded saddle leaves one sheer face against the sky.
			_bed(m,rng,Vector2(-2.68,-0.21),Vector2(5.15,3.89),h*0.62,6.0,17,0.34,dip*0.28)
			_bed(m,rng,Vector2(3.5,0.18),Vector2(4.27,3.70),h*0.22,6.0,13,0.21,dip*0.15)
			_bed(m,rng,Vector2(-1.23,2.9),Vector2(3.23,1.35),h*0.24,6.0,11,0.28,dip*0.31)

# Build the footprint from four intersecting fault directions. A long
# plane survives between each pair of clipped corners. Fractures are
# re-entrant cuts in that plane, with a narrow bevel on exposed arrises.
static func _bed(m: Mk, rng: RandomNumberGenerator, at: Vector2, extent: Vector2,
		h: float, sink: float, sides: int, taper: float, dip := Vector2.ZERO) -> void:
	var phase := rng.randf()*TAU
	var tilt := Vector2.from_angle(phase)*rng.randf_range(0.18,0.39)
	if dip!=Vector2.ZERO: tilt = dip
	var wall := h>3.0
	if wall: tilt *= 0.73
	var shear := rng.randf_range(-0.245,0.245)
	var offsets := PackedVector2Array()
	# Keep two samples per original survey station. The apron shares
	# its random stream with the roadside vegetation.
	for j in sides:
		offsets.append(Vector2(rng.randf(),rng.randf()))
	var contour := PackedVector2Array()
	var depth := PackedFloat32Array()
	var bend := PackedFloat32Array()
	for j in 4:
		var axis := Vector2.from_angle(j*PI*0.5)
		# Increasing angle in XZ gives the positive, clockwise top rim.
		var cross := Vector2(-axis.y,axis.x)
		var a := offsets[(j*2)%sides]
		var b := offsets[(j*2+1)%sides]
		var u := axis*(0.827+0.196*a.y)-cross*(0.23+0.54*a.x)
		var v := axis*(0.832+0.183*b.y)+cross*(0.23+0.54*b.x)
		var lead := 0.20+0.48*offsets[(j+3)%sides].y
		var span := u.distance_to(v)
		var notch := wall and (span>1.10 or (span>0.92 and cos(phase+3.0*j)>0.13))
		contour.append(u)
		depth.append(0.0)
		bend.append(0.0)
		if notch:
			var cut := (0.056+0.076*a.x)/span
			var peak := 0.115+0.12*b.x
			var offset := 0.093*sin(phase+2.28*j)
			# The two sides break at different depths. End or open the
			# joint at the crown according to the direction of the shear.
			for notch_point in [Vector2(lead-cut,0),Vector2(lead-0.12*cut,peak),
					Vector2(lead+0.24*cut,peak*0.81),Vector2(lead+cut,0.021)]:
				contour.append(u.lerp(v,notch_point.x))
				depth.append(notch_point.y)
				bend.append(offset)
		contour.append(v)
		depth.append(0.0)
		bend.append(0.0)
	var spokes := PackedVector2Array()
	var cracks := PackedFloat32Array()
	var slip := PackedFloat32Array()
	for j in contour.size():
		var b := contour[j]
		var a := contour[j-1]
		var c := contour[(j+1)%contour.size()]
		if (wall or extent.x>1.15) and depth[j]==0 and bend[j]==0:
			var width := minf(minf(b.distance_to(a),b.distance_to(c))*0.17,0.024+0.039*absf(sin(phase+j*2.13)))
			spokes.append(b+b.direction_to(a)*width)
			cracks.append(0.0)
			slip.append(0.0)
			b += b.direction_to(c)*width
		spokes.append(b)
		cracks.append(depth[j])
		slip.append(bend[j])
	# A shoulder at the foot, a cantilever part-way up, then a thin
	# resistant cap. Only the exposed side of a seam erodes deeply.
	# Column values are height, cut into the side, and cavity light.
	var courses := [Vector3(0,0,0.56),Vector3(0.075,0,0.83)]
	if h>2.0:
		var low := rng.randf_range(0.185,0.35)
		# Leave room for the upper ledge below the bevel of a low slab.
		var high := rng.randf_range(0.515,0.81 if wall else 0.764)
		courses.append_array([Vector3(low-0.032,0.048,1),Vector3(low,-0.005,1),
				Vector3(low+0.012,-0.115,0.79),Vector3(low+0.036,-0.116,0.86),
				Vector3(high-0.046,-0.048,0.97),Vector3(high-0.016,-0.086,0.75),
				Vector3(high,0.009,0.94),Vector3(high+0.019,0.021,1),
				Vector3(high+0.066,-0.003,1)])
	else:
		courses.append(Vector3(0.51+0.12*cos(phase),0.041,0.94))
		courses.append(Vector3(0.72,-0.003,1))
	courses.append(Vector3(0.935 if wall else 0.857,0,1))
	courses.append(Vector3(0.978 if wall else 0.937,-0.035,1))
	courses.append(Vector3(1,-0.12 if wall else -0.21,1))
	var drift := (tilt.normalized()*0.52+Vector2.from_angle(phase+0.87)*0.31)*extent*taper
	var rows: Array[PackedVector3Array] = []
	var shadows: Array[PackedFloat32Array] = []
	for k in courses.size():
		var station: Vector3 = courses[k]
		var t := station.x
		var ring := PackedVector3Array()
		var shade := PackedFloat32Array()
		var rise := 0.29*minf(t*3.87,1.0)+0.71*t
		var centre := at+drift*rise
		for j in spokes.size():
			var ray := spokes[j]
			var angle := ray.angle()
			# Restrict the overhang to a few exposed panels. It dies
			# against the vertical breaks rather than encircling the rock.
			var erosion := sin(phase+angle*2.0+t*2.4)+0.38*cos(angle*5.0+phase)
			var strength := smoothstep(-0.37,0.93,erosion)
			if k>=6 and k<=10 and h>2.0:
				strength *= smoothstep(-0.62,0.76,cos(phase*4.35+angle))
			var bite := station.y*strength
			var chip := smoothstep(0.14,0.98,cos(3.0*angle+phase)+0.39*sin(7.0*angle-phase))
			if k>=courses.size()-2: bite = station.y*(0.4+chip*1.14)
			var split := cracks[j]*(0.61+0.37*cos(phase+angle*3.0+t*3.7))
			var chisel := 0.071*cos(3.0*angle+phase*2.0)*(t-0.4)+0.037*sin(angle*5.0-phase)*sin(PI*t)
			var radial := (1.0-taper*rise)*(1.0+bite-split+chisel)
			var line := ray.rotated(shear+slip[j]*(t-0.44))
			var pos := centre+line*extent*radial
			var plane := ray.dot(tilt)
			var seam := 0.016*sin(phase+angle*2.0)+0.009*cos(phase+angle*5.0)
			var scar := smoothstep(0.74,1.0,t)*(chip*(0.051 if wall else 0.080)+0.106*split)
			var y := h*(t+plane*t+seam-scar)
			if k==0: y = -sink
			ring.append(Vector3(pos.x,y,pos.y))
			shade.append(lerpf(1.0,station.z,strength)*(1.0-minf(split*2.38,0.74)))
		rows.append(ring)
		shadows.append(shade)
	var top := at+drift
	_skin(m,rows,h,shadows,Vector3(top.x,h,top.y))

# Sections of a slumped bed, left to right: station, undercut, ridge, half
# depth. The high point of the soffit is offset from the crest above it.
# The two ends disappear into their respective abutments below the lip.
const SPAN := [
	Vector4(-15.4,7.1,14.23,2.04), Vector4(-13.3,6.7,15.64,3.35),
	Vector4(-11.7,6.3,16.15,3.93), Vector4(-10.0,6.1,16.21,3.86),
	Vector4(-9.2,7.7,16.04,3.73), Vector4(-8.6,9.33,15.90,3.66),
	Vector4(-7.54,10.75,15.77,3.45), Vector4(-6.13,11.54,15.62,3.24),
	Vector4(-4.32,11.97,14.72,2.98), Vector4(-2.85,12.14,14.62,2.89),
	Vector4(-1.23,12.01,14.45,2.50), Vector4(0.66,11.87,13.85,2.29),
	Vector4(2.70,11.39,13.69,2.45), Vector4(4.30,10.91,13.64,2.61),
	Vector4(5.81,10.33,13.45,2.84), Vector4(7.64,9.51,12.39,3.21),
	Vector4(8.88,8.37,11.74,3.37), Vector4(9.77,6.67,11.04,3.56),
	Vector4(10.95,4.84,10.20,3.84), Vector4(12.80,4.40,9.41,3.21),
	Vector4(15.39,4.10,7.41,2.21)
]

# Long, flat faces on both banks of the arch, with broken returns along
# the lintel and wide diagonal cuts where the roof has fallen away.
const ARCH_SECTION := [
	Vector2(1,0), Vector2(0.99,0.66), Vector2(0.94,0.91), Vector2(0.87,1.0),
	Vector2(0.55,0.98), Vector2(0.52,0.91), Vector2(0.42,0.92),
	Vector2(0.23,0.98), Vector2(0.14,0.94), Vector2(0.03,0.68), Vector2(0,0.15),
	Vector2(0.016,-0.54), Vector2(0.093,-0.81), Vector2(0.18,-0.93),
	Vector2(0.28,-0.98), Vector2(0.48,-0.90), Vector2(0.53,-0.91),
	Vector2(0.56,-1.015), Vector2(0.84,-1), Vector2(0.93,-0.93), Vector2(0.978,-0.78)
]

static func _window(m: Mk, rng: RandomNumberGenerator) -> void:
	var rows: Array[PackedVector3Array] = []
	var shadows: Array[PackedFloat32Array] = []
	var phase := rng.randf()*TAU
	for i in SPAN.size():
		var section: Vector4 = SPAN[i]
		var joint := i in [4,9,14]
		for k in (3 if joint else 1):
			var inset := 1.0 if joint and k==1 else 0.0
			var x := section.x+((k-1)*0.124 if joint else 0.0)
			var bend := 0.41*sin(x*0.26+phase)+0.12*sin(x*0.61)
			var chip := 0.11*sin(phase+x*1.17)
			var ring := PackedVector3Array()
			var shade := PackedFloat32Array()
			for pt: Vector2 in ARCH_SECTION:
				var t := pt.x
				var s := pt.y
				# Only the unsupported ends of the upper bed project past
				# the wall. Pinch out the joint before the next deep split.
				var shelf := smoothstep(0.06,0.87,cos(x*0.54+s*1.44)+0.26*cos(x*1.16))
				if t>0.39 and t<0.62:
					s = lerpf(signf(s)*0.954,s,shelf*0.77)
				var cut := inset*smoothstep(-0.14,0.89,sin(phase+i*1.31)+t*0.98-0.22*s)
				var rise := 0.044*s+0.064*sin(x*0.46+phase+s*1.17)*t
				var y := lerpf(section.y,section.z,t)+chip+rise+cut*(0.13-0.39*t)
				var z := bend-s*section.w*(1.0-0.141*cut+0.04*cos(x*1.12+t*1.67))
				var offset := 0.33*(1.0-t)*sin(phase+i*1.58)+0.13*s*t
				ring.append(Vector3(x+offset,y,z))
				var groove := 1.0-0.23*shelf if t>0.51 and t<0.54 else 1.0
				shade.append((1.0-0.49*cut)*groove)
			rows.append(ring)
			shadows.append(shade)
	_skin(m,rows,15.8,shadows)
	for index in [0,-1]:
		var cap := rows[index].duplicate()
		if index==0: cap.reverse()
		var centre := Vector3.ZERO
		for p in cap: centre += p
		centre /= float(cap.size())
		for j in cap.size(): m.tri(centre,cap[j-1],cap[j],Color(FOOT,0.98))

# Use a single fitted plane for each pair of triangles. Blend slightly
# towards neighbouring planes along the strike, never across an undercut.
# A strongly twisted corner retains the true normal of its own triangle.
static func _project(face: Vector3, plane: Vector3) -> Vector3:
	var dot := face.dot(plane)
	if dot>=0.88: return plane
	if dot<=0.05: return face
	return face.lerp(plane,smoothstep(0.05,0.88,dot)).normalized()

static func _skin(m: Mk, rows: Array[PackedVector3Array], h: float,
		shadows: Array[PackedFloat32Array], summit := Vector3.INF) -> void:
	var n := rows[0].size()
	for k in range(1,rows.size()):
		var lo := rows[k-1]
		var hi := rows[k]
		var planes := PackedVector3Array()
		for j in n:
			var normal := (hi[j]-lo[j-1]).cross(lo[j]-hi[j-1]).normalized()
			planes.append(m.xf.basis*normal)
		for j in n:
			var normal := planes[j]
			var exposure := smoothstep(-0.74,-0.082,normal.y)
			var face := WALL.lerp(DUST,0.84*smoothstep(0.25,0.88,normal.y))
			var start := m.v.size()
			m.quad(lo[j-1],lo[j],hi[j],hi[j-1],WALL)
			var left := planes[j-1]
			var right := planes[(j+1)%n]
			left = normal.lerp(left,0.24*smoothstep(0.78,0.99,normal.dot(left))).normalized()
			right = normal.lerp(right,0.24*smoothstep(0.78,0.99,normal.dot(right))).normalized()
			for a in 6:
				var v := start+a
				var next := a==1 or a==2 or a==4
				var upper := a==2 or a>=4
				var cavity := shadows[k if upper else k-1][j if next else j-1]
				var height := (m.v[v].y-m.xf.origin.y)/h
				var light := (0.49+0.51*smoothstep(-0.035,0.64,height))*(0.23+0.77*exposure)
				m.n[v] = _project(m.n[v],right if next else left)
				m.c[v] = Color(FOOT.lerp(face,light)*cavity,0.98)
	if not summit.is_finite(): return
	var rim := rows[-1]
	var up := Vector3.ZERO
	for j in n: up += (rim[j]-summit).cross(rim[j-1]-summit)
	up = m.xf.basis*up.normalized()
	for j in n:
		m.tri(summit,rim[j-1],rim[j],Color(DUST,0.98))
		var normal := _project(m.n[-1],up)
		for a in 3: m.n[-1-a] = normal
