## Reskin the old lookout on both the baked map and shuffled maps. Its
## original colliders and the settlement grid still define playable space.
const BRICK := Color("984e43")
const SAND := Color("d78d63")
const SLATE := Color("48303a")
const BRONZE := Color("ca8045")
const PATINA := Color("326061")
const LIGHT := Color(1.0,0.70,0.30,0.0)

var frame := Transform3D()
var found := false
var village := Mk.new()
var stone := ShaderMaterial.new()

func locate(w: World) -> void:
	# The old dial is a single 26 x 5 m drum, sideways on its plinth.
	var town: Vector2 = Geo.town(Geo.B.GRAVE).p
	for cell in w.data.kit:
		if Realms.layer(cell)!=0: continue
		var src: PackedFloat32Array = w.data.kit[cell].get("cyl",PackedFloat32Array())
		for i in range(0,src.size(),20):
			var p := Vector3(src[i+3],src[i+7],src[i+11])
			if Vector2(p.x,p.z).distance_to(town)>175.0: continue
			var x := Vector3(src[i],src[i+4],src[i+8])
			if not is_equal_approx(x.length(),26.0) or not is_equal_approx(absf(src[i+6]),26.0): continue
			frame = Transform3D(Basis(x.normalized(),Vector3.UP,x.normalized().cross(Vector3.UP)),p-Vector3.UP*19)
			found = true
			return

func dress(w: World, shape: String, src: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var town: Vector2 = Geo.town(Geo.B.GRAVE).p
	for i in range(0,src.size(),20):
		var p := Vector3(src[i+3],src[i+7],src[i+11])
		var q := Vector2(p.x,p.z)
		if found and q.distance_squared_to(Vector2(frame.origin.x,frame.origin.z))<14.0*14.0:
			var local := frame.inverse()*p
			if absf(local.x)<11.0 and absf(local.z)<3.4 and local.y>=1.0 and local.y<=36.0: continue
		var part := src.slice(i,i+20)
		if q.distance_squared_to(town)<82.0*82.0:
			var tint := Color(part[12],part[13],part[14])
			var x := Vector3(part[0],part[4],part[8])
			var z := Vector3(part[2],part[6],part[10])
			var height := part[5]
			if shape=="box" and int(part[16])==1 and x.length()<11.1 and z.length()<9.1:
				var house := Transform3D(Basis(x.normalized(),Vector3.UP,z.normalized()),p-Vector3.UP*height*0.5)
				_dwelling(house,x.length(),height,z.length(),part[17])
				continue
			if shape=="prism":
				# Match the original roof collider, 60% of the gable height.
				var roof := Transform3D(Basis(x.normalized(),Vector3.UP,z.normalized()),p-Vector3.UP*height*0.5)
				_roof(roof,x.length()-1.2,height,z.length()-1.4)
				continue
			if shape=="box" and absf(x.length()-0.9)<0.02 and absf(height-2.4)<0.02: continue
			if tint.is_equal_approx(Color("8f8c88")): tint = Color("7c4542")
			elif tint.is_equal_approx(Color("7a3f2a")) or tint.is_equal_approx(Color("3a2f4a")): tint = PATINA
			part[12] = tint.r
			part[13] = tint.g
			part[14] = tint.b
		out.append_array(part)
	return out

# The roof is a stepped windbreak over the old, walkable central slab.
# Low side ledges leave the same gap for a jump from the street.
func _roof(base: Transform3D, width: float, height: float, depth: float) -> void:
	village.xf = base
	village.box(Vector3(0,0.09,0),Vector3(width+0.38,0.28,depth+0.43),SLATE)
	village.box(Vector3(0,0.28,0),Vector3(width+0.53,0.16,depth+0.6),SAND)
	var top := height*0.6
	village.box(Vector3(0,top*0.5,0),Vector3(width*0.64,top,depth),BRICK,0.91)
	village.box(Vector3(0,top-0.21,0),Vector3(width*0.62,0.23,depth+0.25),SLATE)
	village.box(Vector3(0,top-0.025,0),Vector3(width*0.64,0.16,depth+0.38),SAND)
	for side in [-1,1]:
		for end in [-1,1]:
			village.box(Vector3(side*width*0.46,0.49,end*depth*0.44),Vector3(0.65,0.68,0.65),BRICK,0.7)
		for j in 4:
			village.box(Vector3((j-1.5)*0.79,top*0.48,side*depth*0.5),Vector3(0.38,0.49,0.13),SLATE)

func _dwelling(base: Transform3D, width: float, h: float, depth: float, seed_hue: float) -> void:
	village.xf = base
	var clay := Color("a36250").lerp(Color("dfaa7d"),seed_hue)
	village.box(Vector3(0,h*0.5,0),Vector3(width,h,depth),clay)
	village.box(Vector3(0,0.36,0),Vector3(width+0.26,0.43,depth+0.26),BRICK)
	for i in 4:
		var face := base*Transform3D(Basis(Vector3.UP,i*PI*0.5),Vector3.ZERO)
		var extent := (width if i%2==0 else depth)*0.5
		var wall := (depth if i%2==0 else width)*0.5
		village.xf = face
		village.box(Vector3(-extent+0.17,h*0.5,wall-0.08),Vector3(0.58,h,0.44),BRICK,0.66)
		for level in roundi(h/3.4):
			var y := 1.84+3.4*level
			village.box(Vector3(0,y+1.17,wall),Vector3(extent*2,0.16,0.18),BRICK)
			for side in [-1,1]:
				var x: float = side*extent*0.57
				village.box(Vector3(x,y,wall+0.03),Vector3(1.13,1.41,0.12),SLATE,0.84)
				village.box(Vector3(x,y-0.04,wall+0.09),Vector3(0.68,1.17,0.07),Color("27363e"))
				village.box(Vector3(x,y+0.76,wall+0.18),Vector3(1.58,0.18,0.49),SAND)
				village.box(Vector3(x,y-0.71,wall+0.14),Vector3(1.35,0.14,0.43),BRICK)
				village.box(Vector3(x,y,wall+0.14),Vector3(0.08,1.37,0.08),BRONZE)
	if seed_hue<0.48:
		village.xf = base
		village.box(Vector3(0,2.59,depth*0.5+1.74),Vector3(2.68,0.33,0.18),PATINA)

func _place(w: World, m: Mk, pose: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = m.mesh()
	node.transform = pose
	node.material_override = stone
	w.surface.add_child(node)

func build(w: World) -> void:
	stone.shader = preload("res://shaders/ruin.gdshader")
	stone.set_shader_parameter("mineral",preload("res://data/ground_detail.png"))
	if not village.v.is_empty():
		_place(w,village,Transform3D.IDENTITY)
		village = Mk.new()
	if not found: return
	var m := Mk.new()
	# A buried shrine with a high lantern. The smaller drum sits between
	# buttresses, with a breach in the crown on the windward side.
	m.box(Vector3(0,0.6,0),Vector3(16.4,7.0,8.3),BRICK,0.94)
	# Descending buttresses continue into the foundation instead of
	# leaving the whole upper storey balanced on a narrow stone stand.
	for s in [-1,1]:
		m.box(Vector3(6.29*s,1.77,0),Vector3(4.23,9.5,8.76),SLATE,0.89)
		m.box(Vector3(6.32*s,1.39,0),Vector3(3.35,9.01,8.91),BRICK,0.78)
		m.box(Vector3(6.29*s,2.62,0),Vector3(4.03,0.49,9.09),BRONZE)
		m.box(Vector3(0,1.04,4.15*s),Vector3(5.72,5.71,0.16),SLATE,0.83)
		m.box(Vector3(0,1.24,4.25*s),Vector3(3.05,4.60,0.14),PATINA,0.71)
		for j in 3:
			m.box(Vector3(0,2.28+j*0.54,4.32*s),Vector3(1.94+j*1.1,0.23,0.32),BRONZE)
	for j in 2:
		m.box(Vector3(0,0.1+j*0.55,0),Vector3(17.18-j*0.33,0.47,9.05-j*0.25),SLATE if j==0 else SAND)
	for i in 4:
		m.box(Vector3(0,4.1+i*0.23,0),Vector3(16.65-i*0.57,0.26,8.5-i*0.7),SAND if i%2==0 else SLATE)
	m.box(Vector3(0,17.37,0),Vector3(16.81,26.1,5.14),BRICK,0.82)
	for i in 5:
		m.box(Vector3(0,5.8+i*0.64,0),Vector3(17.34+i*0.53,0.68,6.5+i*0.4),[BRICK,SLATE,SAND,BRICK,BRONZE][i])
	for side in [-1,1]:
		# One collapsed pier, one standing with its copper finial.
		for j in 2:
			var offset := 7.38+1.59*j
			var height := (31.46 if side==1 else 23.1)-j*9.6
			var width := 3.61-j*1.01
			m.box(Vector3(side*offset,6.0+height*0.5,0),Vector3(width,height,6.87-j*0.47),SLATE,0.74)
			m.box(Vector3(side*offset,5.98+height*0.5,0),Vector3(width*0.76,height,7.15-j*0.47),BRICK,0.70)
			for f in [0.1,0.68,0.94,0.98]:
				if f<0.5 and j>0: continue
				m.box(Vector3(side*offset,6.0+height*f,0),Vector3(width+0.19,0.55,7.29-0.52*j),SAND if f>0.92 else BRONZE)
			if side==1 or j==1:
				m.box(Vector3(side*offset,height+7.85,0),Vector3(width*0.62,3.7,4.4),PATINA,0.08)
		for j in 7:
			var x := (j-3)*1.79
			m.box(Vector3(x,10.48,side*2.73),Vector3(1.1,3.17,0.88),SLATE,0.76)
			m.box(Vector3(x,10.43,side*3.23),Vector3(0.42,3.15,0.22),PATINA,0.69)
		m.box(Vector3(0,12.02,side*2.98),Vector3(14.38,0.46,1.77),SAND)
		# Irregular sections of a broken sandstone aureole surround the iris.
		m.at(Vector3(0,20.15,2.6*side),Vector3(side*PI*0.5,0,0))
		m.cyl(Vector3.ZERO,7.78,7.60,0.89,SLATE,36)
		m.cyl(Vector3(0,0.44,0),6.83,6.69,0.34,PATINA,36)
		for r in [6.81,4.25]:
			m.torus(Vector3(0,0.8,0),r,0.145,BRONZE,36,5)
		m.cyl(Vector3(0,0.72,0),3.97,3.81,0.56,SLATE,24)
		m.cyl(Vector3(0,1.1,0),2.36,2.18,0.43,BRONZE,24)
		m.cyl(Vector3(0,1.36,0),1.95,1.82,0.26,LIGHT,24)
		for j in 20:
			var a := j*TAU/20.0
			var ray := Vector3(sin(a),cos(a),0)
			m.at(Vector3(0,20.15,3.61*side),Vector3(0,0,-a))
			m.box(Vector3(0,3.17,0),Vector3(0.52,1.45 if j%2==0 else 0.81,0.35),BRONZE,0.07)
			if j in [3,4,12,16,17]: continue
			m.at(Vector3(0,20.15,3.32*side)+ray*7.64,Vector3(0,0,-a))
			m.box(Vector3.ZERO,Vector3(2.17,1.42,0.85),SAND if j%5==0 else BRICK,1.08)
		# Gilded wings flank the sun, with a turquoise keystone below.
		for direction in [-1.0,1.0]:
			for j in 3:
				m.at(Vector3(direction*(6.34-0.39*j),20.65-j*0.96,3.56*side),Vector3(0,0,0.19*direction))
				m.box(Vector3.ZERO,Vector3(5.27-j*0.83,0.71,0.43),BRONZE,0.9)
				m.box(Vector3(0,0.18,side*0.22),Vector3(4.91-j*0.83,0.16,0.05),SAND)
		m.at(Vector3(0,14.42,3.87*side),Vector3(0,0,PI*0.25))
		m.box(Vector3.ZERO,Vector3(2.44,2.44,0.55),BRONZE)
		m.box(Vector3(0,0,side*0.36),Vector3(1.69,1.69,0.23),PATINA)
		m.box(Vector3(0,0,side*0.5),Vector3(0.76,0.76,0.11),LIGHT)
		m.at()
	# Stepped lintel and aged, fluted copper cap.
	for j in 4:
		m.box(Vector3(0,29.2+j*0.86,0),Vector3(15.8-1.3*j,0.89,6.12-0.29*j),[SLATE,SAND,BRICK,BRONZE][j])
	m.cyl(Vector3(0,32.41,0),5.6,5.4,0.62,SLATE,12)
	m.cyl(Vector3(0,34.1,0),5.26,4.79,3.1,BRICK,12)
	for j in 12:
		var a := j*TAU/12
		m.cyl(Vector3(4.98*cos(a),33.97,4.98*sin(a)),0.39,0.26,3.53,SAND,6)
	for j in 5:
		var r := 5.68-0.20*j*j
		m.cyl(Vector3(0,35.99+j*0.95,0),r,r-0.56,0.97,BRONZE if j==0 else PATINA,16)
	m.cyl(Vector3(0,41.83,0),1.19,0.07,4.8,BRONZE,8)
	_place(w,m,frame)
