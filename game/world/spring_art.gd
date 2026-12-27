class_name SpringArt
## Low-poly silhouettes with broad light masses. Vertex alpha follows prop.gdshader.
const WOOD := Color("654639")
const BRASS := Color("c29054")
const LEAF := Color("366d52")
const MINT := Color("758e43")
const HONEY := Color("b58035")
const EMBER := Color("e95332")
const TEAL := Color("268b91")

static func _pole(m: Mk, a: Vector3, b: Vector3, r: float, top: float, c: Color) -> void:
	m.xf = Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))),a.lerp(b,0.5))
	m.cyl(Vector3.ZERO,r,top,a.distance_to(b),c,6)
	m.at()

static func _spray(m: Mk, base: Vector3, d: Vector3, side: Vector3, s: Vector3, color: Color) -> void:
	for j in 3:
		var skew := float(j-1)
		var tip := base+(d*(0.30-0.06*absf(skew))+side*0.19*skew+Vector3.UP*(0.32-0.11*absf(skew)))*s
		var mid := base.lerp(tip,0.52)
		var wing := (side*0.094-d*0.06*skew)*s
		m.quad(base,mid-wing,tip,mid+wing,color)
		m.quad(base,mid+wing,tip,mid-wing,color)

static func _leaves(m: Mk, p: Vector3, s: Vector3, color: Color, distant := false) -> void:
	var start := m.v.size()
	m.ball(p,s,color,6 if distant else 9,3 if distant else 5,0.052)
	# Paired leaves soften the outline. They share the crown's normals so they
	# read as one rounded mass in direct light and when seen from afar.
	if not distant:
		for i in 6:
			var a := i*TAU/6.0 + p.y*1.7
			var d := Vector3(cos(a),0,sin(a))
			var side := Vector3(-d.z,0,d.x)
			var up := 0.18+0.27*sin(i*2.4+p.y)
			var base := p + (d*0.77+Vector3.UP*up)*s
			_spray(m,base,d,side,s,color)
	for i in range(start,m.v.size()):
		var d := (m.v[i] - p) / s
		m.n[i] = (d*0.74 + Vector3.UP*0.68).normalized()
		var top := Color("ffd469") if color.r > color.g else Color("a3ca64")
		var leaf := color.lerp(top,smoothstep(-0.18,1.0,d.y)*0.31)
		m.c[i] = Color(leaf.darkened(maxf(-d.y*0.19,0.0)),0.78-d.y*0.10)

static func _tree(m: Mk, slim: bool, gold: bool, distant: bool) -> void:
	var bark := Color("ae9173") if slim else WOOD
	var r := 0.25 if slim else 0.42
	_pole(m,Vector3.DOWN*0.6,Vector3(0.16,3.1,0),r*1.2,r*0.69,bark)
	_pole(m,Vector3(0.16,3.0,0),Vector3(-0.35,5.2,-0.2),r*0.75,0.12,bark)
	if not distant:
		for i in 5:
			var toe := Vector3(cos(i*2.4),0,sin(i*2.4))*r*(2.5+0.52*cos(i))
			_pole(m,Vector3.UP*r*2.6,toe+Vector3.DOWN*0.21,r*0.64,r*0.26,bark)
	var leaf := HONEY if gold else MINT if slim else LEAF
	var width := 0.69 if slim else 1.0
	for i in 5:
		var dir := Vector3(cos(i*2.4),0,sin(i*2.4))
		var tip := dir * (1.8-0.14*i) * width + Vector3.UP * (3.65+i*0.44)
		if not distant: _pole(m,Vector3(0.1,1.8+i*0.41,0),tip,r*0.45,0.055,bark)
		var c := leaf.lightened(i*0.010)
		_leaves(m,tip+Vector3.UP*0.55,Vector3(1.88*width,1.28,1.82*width)*(1.13 if distant else 1.0),c,distant)
		if not distant:
			_leaves(m,tip+dir*1.16*width+Vector3.UP*0.28,Vector3(1.02*width,0.84,1.15*width),c)
			if i%2 == 0:
				var spray := dir.rotated(Vector3.UP,0.32)
				_leaves(m,tip+spray*1.78*width+Vector3.UP*(0.16+0.5*sin(i*2.0)),Vector3(0.78*width,0.61,0.71*width),c,true)
	_leaves(m,Vector3(-0.3,6.1,0),Vector3(2.14*width,1.83,2.06*width),leaf.lightened(0.075),distant)

static func _stone(m: Mk) -> void:
	# One sloping cap, bevelled shoulders and a broad, cool shadow at the foot.
	var ring := [Vector2(1.31,0.26),Vector2(0.63,1.10),Vector2(-0.77,1.05),Vector2(-1.45,0.33),Vector2(-1.12,-0.84),Vector2(0.13,-1.1),Vector2(1.17,-0.72)]
	var top: Array[Vector3] = []
	var rim: Array[Vector3] = []
	var foot: Array[Vector3] = []
	for q: Vector2 in ring:
		var h := 1.15-0.20*q.x+0.13*q.y
		var v := Vector3(q.x,0,q.y)
		top.append(v*0.61+Vector3(-0.09,h,0.10))
		rim.append(v*0.89+Vector3(0,h*0.65,0))
		foot.append(v+Vector3.DOWN*0.12)
	var start := m.v.size()
	for i in ring.size():
		m.tri(Vector3(-0.09,1.19,0.10),top[i-1],top[i],Color("909894"))
		m.quad(top[i-1],rim[i-1],rim[i],top[i],Color("798994"))
		m.quad(rim[i-1],foot[i-1],foot[i],rim[i],Color("627489"))
		m.quad(foot[i-1],foot[i-1]+Vector3.DOWN*1.5,foot[i]+Vector3.DOWN*1.5,foot[i],Color("586f82"))
	var inv := m.xf.affine_inverse()
	for i in range(start,m.v.size()):
		var local := inv*m.v[i]
		var rounded := (m.xf.basis * (local-Vector3.UP*0.20)).normalized()
		m.n[i] = m.n[i].lerp(rounded,0.54).normalized()
		var tone := Color("4e657d").lerp(Color("959f9f"),smoothstep(-0.23,1.32,local.y))
		m.c[i] = m.c[i].lerp(tone,0.66)

static func _canopy(t: String, distant: bool) -> Mk:
	var m := Mk.new()
	if t == "shrub":
		_shrub(m,distant)
	elif t == "bush":
		for i in 5:
			var p := Vector3(cos(i*2.4)*0.74,0.44+i*0.1,sin(i*2.4)*0.6)
			_leaves(m,p,Vector3(0.87,0.68,0.82),Color("306f50").lightened(0.021*i),distant)
	else:
		_tree(m,t != "oak",t == "gold",distant)
	return m

static func _lod(t: String) -> ArrayMesh:
	# The far index buffer uses just the trunk and the large leaf volumes.
	# Both levels share a MultiMesh, including any destroyed instances.
	var near := _canopy(t,false)
	var far := _canopy(t,true)
	var split := near.v.size()
	near.v.append_array(far.v); near.n.append_array(far.n); near.c.append_array(far.c)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = near.v; a[Mesh.ARRAY_NORMAL] = near.n; a[Mesh.ARRAY_COLOR] = near.c
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(split))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{0.084: PackedInt32Array(range(split,near.v.size()))})
	return mesh

# Folded leaves with a centre ridge. Keep the root anchored in the wind.
static func _rosette(m: Mk, reed: bool, bloom: bool) -> void:
	var start := m.v.size()
	for i in (18 if reed else 12):
		var d := Vector3(cos(i*2.4),0,sin(i*2.4))
		var size := 0.78 + 0.15 * sin(i*9.1)
		var up := Vector3.UP * ((0.92 + 0.24*cos(i*1.5)) if reed else 0.48)
		var root := d*(0.18 if reed else 0.06)
		var mid := root + (d*0.39 + up)*size
		var peak := mid + Vector3.UP*0.075
		var side := Vector3(-d.z,0,d.x)*(0.043 if reed else 0.140)*size
		var tip := root + (d*(0.77 if reed else 0.98) + up*(1.38 if reed else 0.79))*size
		var c := Color("64834f" if reed else "326d50").lightened((i%4)*0.028)
		for sign_x in [-1,1]:
			var edge: Vector3 = mid+side*sign_x
			m.tri(root,peak,edge,c); m.tri(edge,peak,root,c)
			m.tri(peak,tip,edge,c); m.tri(edge,tip,peak,c)
	for i in range(start,m.v.size()):
		var y := m.v[i].y
		m.n[i] = (m.v[i]+Vector3.UP*0.65).normalized()
		m.c[i] = Color(m.c[i].lerp(Color("a8bf62"),minf(y*0.36,0.48)),0.94-minf(y*0.27,0.4))
	if not reed and not bloom: return
	# Bulrushes at the waterline, spires of bell flowers in clearings.
	for i in (5 if reed else 3):
		var d := Vector3(cos(i*2.4),0,sin(i*2.4))
		var tip := d*(0.24+i*0.08) + Vector3.UP*((1.48 if reed else 0.90)-0.104*i)
		var side := Vector3(-d.z,0,d.x)*0.022
		var c := Color("647c41",0.82)
		m.tri(d*0.12-side,d*0.12+side,tip,c)
		m.tri(d*0.12+side,d*0.12-side,tip,c)
		m.at(tip, Vector3(d.z*0.21,0,-d.x*0.21))
		if reed:
			m.ball(Vector3.ZERO,Vector3(0.057,0.23,0.057),Color("cc9954",0.65),5,2)
		else:
			for j in 3:
				var color := Color("887ac3").lerp(Color("f2d8ef"),0.32*j)
				m.cyl(Vector3(0,0.102*j-0.036,0),0.091-0.018*j,0.037-0.016*j,0.136,color,6)
		m.at()

# Shape the low tier as small banks of leaves with a taller end and a low lip.
static func _shrub(m: Mk, distant: bool) -> void:
	_leaves(m,Vector3(-0.24,0.49,0),Vector3(0.96,0.86,0.83),Color("25664e"),distant)
	_leaves(m,Vector3(0.66,0.32,0.07),Vector3(0.84,0.64,0.77),Color("347658"),distant)
	_leaves(m,Vector3(-0.11,0.23,0.53),Vector3(0.81,0.51,0.56),Color("53814d"),true)
	if distant: return
	for i in 10:
		var a := i*TAU*0.1
		var d := Vector3(cos(a),0,sin(a))
		var left := i%2 == 0
		var center := Vector3(-0.24,0.49,0) if left else Vector3(0.66,0.32,0.07)
		var s := Vector3(0.96,0.86,0.83) if left else Vector3(0.84,0.64,0.77)
		var pos := center+(d*0.57+Vector3.UP*0.63)*s
		var first := m.v.size()
		_spray(m,pos,d,Vector3(-d.z,0,d.x),s,Color("50925d",0.72))
		for j in range(first,m.v.size()):
			m.n[j] = (Vector3.UP+d*0.52).normalized()
			m.c[j] = Color(m.c[j].lerp(Color("a6c95f"),smoothstep(0.0,0.35,m.v[j].y-pos.y)*0.36),0.71)
	# Two small, overlapping shoots break up the smooth lower silhouette.
	_leaves(m,Vector3(0.78,0.46,-0.46),Vector3(0.54,0.45,0.44),Color("447e52"),true)
	_leaves(m,Vector3(-0.73,0.63,0.45),Vector3(0.53,0.48,0.46),Color("3b7756"),true)

# A few broad paired leaves around each stem, readable above the short grass.
static func _herb(m: Mk, bloom: bool) -> void:
	for i in (4 if bloom else 7):
		var d := Vector3(cos(i*2.4),0,sin(i*2.4))
		var right := Vector3(-d.z,0,d.x)
		var root := d*0.12*i
		var tip := root+d*0.18+Vector3.UP*((0.63 if bloom else 0.405)+0.14*sin(i*1.97))
		var s := right*0.017
		m.tri(root-s,root+s,tip,Color("5b8b47"))
		m.tri(root+s,root-s,tip,Color("5b8b47"))
		for sign_x: int in [-1,1]:
			var base := root.lerp(tip,0.47 if bloom else 0.85)
			var side := (d*0.38+right*sign_x)*0.23
			var leaf := base + side + Vector3.UP*0.12
			var mid := base.lerp(leaf,0.62)+Vector3.UP*0.043
			var edge := Vector3(-side.z,0,side.x)*0.53
			var color := Color("428353") if sign_x > 0 else Color("699e50")
			m.quad(base,mid-edge,leaf,mid+edge,color)
			m.quad(base,mid+edge,leaf,mid-edge,color)
		if not bloom: continue
		# Cupped cinquefoil and a warm centre, in a single mesh with the foliage.
		for k in 5:
			var a := i+TAU*k/5.0
			var out := Vector3(cos(a),0,sin(a))
			var edge := Vector3(-out.z,0,out.x)*0.054
			var mid := tip + out*0.083 + Vector3.UP*0.037
			var end := tip + out*0.127 + Vector3.UP*0.049
			m.quad(tip,mid-edge,end,mid+edge,Color("fff0bf"))
			m.quad(tip,mid+edge,end,mid-edge,Color("ffe5ab"))
		m.ball(tip+Vector3.UP*0.026,Vector3(0.045,0.037,0.045),Color("e9a63b"),5,2)

static func _oats(m: Mk) -> void:
	# Parallel seed heads catch the light in groups, with just a gentle fan.
	for i in 9:
		var a := 2.4*i
		var d := Vector3(cos(a),0,sin(a))
		var root := d*(0.07*i)
		var tip := root+d*0.09+Vector3(0.16,0.70+0.13*sin(a),0.06)
		var side := Vector3(-d.z,0,d.x)*0.019
		m.tri(root-side,root+side,tip,Color("859948"))
		m.tri(root+side,root-side,tip,Color("859948"))
		m.at(tip,Vector3(d.z*0.15,0,-0.3-d.x*0.15))
		m.ball(Vector3.ZERO,Vector3(0.034,0.145,0.034),Color("c3ad70"),5,3)
		m.at()

static func _ledge(m: Mk) -> void:
	# Low shelves use the same cut planes as the main outcrops.
	m.xf = Transform3D(Basis.from_scale(Vector3(0.82,0.34,0.64)),Vector3(-0.28,0,0))
	_stone(m)
	m.xf = Transform3D(Basis(Vector3.UP,0.47)*Basis.from_scale(Vector3(0.48,0.21,0.44)),Vector3(0.77,0,0.28))
	_stone(m)
	m.at()

static func mesh(t: String) -> ArrayMesh:
	var m := Mk.new()
	match t:
		"oak","birch","gold","bush","shrub": return _lod(t)
		"rock","ledge":
			if t == "rock": _stone(m)
			else: _ledge(m)
			# Reserve a narrow alpha band for rock, separate from bark and foliage.
			for i in m.c.size(): m.c[i] = Color(m.c[i],0.98)
		"fern","reed","bells","clover","daisy","flowers":
			if t == "flowers": _oats(m)
			elif t == "clover" or t == "daisy": _herb(m,t == "daisy")
			else: _rosette(m,t == "reed",t == "bells")
			# Use the same bend on both sides of a joint. Keep roots still and
			# soften the shading across each tiny flower rather than each face.
			for i in m.v.size():
				var y := clampf(m.v[i].y,0.0,1.6)
				m.c[i] = Color(m.c[i].darkened(0.11),0.95-0.18*y)
				m.n[i] = (Vector3.UP + m.n[i]*0.31).normalized()
		"tent":
			for side: int in [-1,1]:
				var rot := Vector3(0,0,side*0.66)
				m.at(Vector3(0.78*side,0.96,0),rot)
				m.box(Vector3.ZERO,Vector3(0.08,2.52,3.5),Color("b85436"))
				for z in [-1.46,1.46]: m.box(Vector3(0.0,0,z),Vector3(0.105,2.52,0.13),Color("deae72"))
				m.at()
				for z in [-1.74,1.74]:
					_pole(m,Vector3(1.72*side,-0.05,z),Vector3(-0.21*side,2.26,z),0.068,0.05,WOOD)
			m.tri(Vector3(-1.5,0,1.6),Vector3(0,1.9,1.6),Vector3(1.5,0,1.6),Color("573f35"))
			m.tri(Vector3(1.5,0,-1.6),Vector3(0,1.9,-1.6),Vector3(-1.5,0,-1.6),Color("744839"))
			m.cyl(Vector3(0,0.6,-1.76),0.04,0.04,1.2,WOOD)
			m.box(Vector3(0,1.28,-1.77),Vector3(0.22,0.32,0.22),Color("ffab52",0))
	return m.mesh()

static func standard(camp: bool, cache: bool) -> ArrayMesh:
	var m := Mk.new()
	var h := 14.5 if camp else 6.0 if cache else 10.0
	var flag := EMBER if camp else BRASS if cache else TEAL
	var glow := Color("ff9e41" if camp else "ffd879" if cache else "56edff",0)
	var post := 0.22 if camp else 0.115
	m.cyl(Vector3.UP*(h*0.5-0.4),post*1.38,post*0.72,h+0.8,WOOD,8)
	for y in [0.5,1.6,h-0.35,h-1.0,h-4.2]:
		m.cyl(Vector3.UP*y,post*1.65,post*1.65,0.24,BRASS)
	if camp:
		for i in 3:
			var a := Vector3(cos(i*TAU/3),0,sin(i*TAU/3))*1.42
			_pole(m,a-Vector3.UP*0.3,Vector3.UP*4.6,0.19,0.12,WOOD)
	# Crossed pennants are legible from across the valley, even edge on.
	for q in 2:
		m.at(Vector3.UP*(h-0.72),Vector3(0,PI*0.5*q,0))
		var width := 2.35 if camp else 1.2
		m.box(Vector3.ZERO,Vector3(2.0*width+0.65,0.16,0.16),WOOD)
		for side: int in [-1,1]:
			var x := (width+0.22)*side
			m.box(Vector3(x,-0.42,0),Vector3(0.26,0.7,0.26),glow)
			# Stitched streamers with a bright inset chevron.
			var u := (width*0.5+0.13)*side
			var length := 4.5 if camp else 2.5
			m.box(Vector3(u,-length*0.5,0),Vector3(width-0.24,length,0.075),Color(flag,0.36),0.82)
			m.box(Vector3(u,-0.36,0),Vector3(width-0.25,0.13,0.095),Color("ffe6af",0.36))
			var at := m.xf
			m.xf = at * Transform3D(Basis(Vector3.FORWARD,PI*0.25),Vector3(u,-length*0.46,0))
			m.box(Vector3.ZERO,Vector3(width*0.41,width*0.41,0.098),Color("ffe8b5",0.36))
			m.xf = at
	m.at()
	var size := 1.0 if camp else 0.74
	for sign_y in [-1,1]:
		m.cyl(Vector3.UP*(h+size*(1.68+0.6*sign_y)),size*(0.55+0.53*sign_y),size*(0.55-0.53*sign_y),size*1.2,glow,5)
	for i in 4:
		m.at(Vector3.UP*(h+size*1.68),Vector3(0,PI*i/2,0))
		for side in [-1,1]:
			var joint := m.xf
			m.xf = joint*Transform3D(Basis(Vector3.BACK,side*0.72),Vector3(size*0.71,size*side*0.77,0))
			m.box(Vector3.ZERO,Vector3(0.16,2.15*size,0.16),BRASS)
			m.xf = joint
	m.at()
	m.cyl(Vector3.UP*h,1.16*size,0.72*size,0.52,flag,8)
	m.cyl(Vector3.UP*(h+0.34),0.86*size,0.86*size,0.19,glow,8)
	return m.mesh()
