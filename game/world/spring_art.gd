class_name SpringArt
## Low-poly silhouettes with broad light masses. Vertex alpha follows prop.gdshader.
const WOOD := Color("654639")
const BRASS := Color("c29054")
const LEAF := Color("366d52")
const MINT := Color("758e43")
const HONEY := Color("b58035")
const EMBER := Color("e95332")
const TEAL := Color("268b91")

# Sprigs cut into the rim of a solid crown. Their UVs live in the same
# surface, so the whole tree still changes LOD and despawns as one prop.
class Crown extends Mk:
	var cards := PackedInt32Array()

	func sprig(p: Vector3, axis: Vector3, wing: Vector3, hue: Color, normal: Vector3) -> void:
		var first := v.size()
		cards.append(first)
		var col := Color(hue,0.42)
		quad(p-wing,p+wing,p+axis+wing,p+axis-wing,col)
		quad(p+wing,p-wing,p+axis-wing,p+axis+wing,col)
		for j in range(first,v.size()): n[j] = normal

	func texcoords() -> PackedVector2Array:
		var uv := PackedVector2Array()
		if cards.is_empty(): return uv
		uv.resize(v.size())
		var corners := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
		for first in cards:
			var i: int = first
			for j in [0,1,2,0,2,3,1,0,3,1,3,2]:
				uv[i] = corners[j]
				i += 1
		return uv

# Draw a tapered stroke into a two-channel mask. G is covered luminance,
# so minification doesn't introduce a dark outline along a sunlit edge.
static func _stroke(img: Image, start: Vector2, end: Vector2, width: float, value: float) -> void:
	var axis := end-start
	var k := 1.0/axis.length_squared()
	var side := axis.orthogonal().normalized()/width
	var lo := (start.min(end)-Vector2.ONE*width).floor().max(Vector2.ONE)
	var hi := (start.max(end)+Vector2.ONE*width).ceil().min(Vector2.ONE*255)
	for y in range(int(lo.y),int(hi.y)):
		for x in range(int(lo.x),int(hi.x)):
			var p := Vector2(x,y)-start
			var t := p.dot(axis)*k
			if t<=0.0 or t>=1.0: continue
			var d := p.dot(side)
			if absf(d) < 4.0*t*(1.0-t):
				img.set_pixel(x,y,Color(1.0,value*(0.82+0.14*t+0.04*signf(d)),0.0))

static func sprig_mask() -> ImageTexture:
	var img := Image.create_empty(256,256,false,Image.FORMAT_RG8)
	for i in 7:
		var a := (i-3)*0.32
		var d := Vector2(sin(a),cos(a))
		var start := Vector2(128,2)+Vector2(0,absf(a)*42)
		var length := 208-132*absf(a)+13*sin(i*5.1)
		var end := start+d*length
		_stroke(img,start,end,3.6,0.57)
		for j in 10:
			var h := j*0.093+0.08
			var root := start.lerp(end,h)
			var ray := d.rotated((1 if j%2 else -1)*(0.94-h*0.42+0.26*sin(i+j)))
			var tip := root+ray*(47+12*sin(i*2.7+j*1.6)-10*h)
			_stroke(img,root,tip,8.3+2.4*sin(j*3.6+i),0.74+0.15*h+0.11*cos(i+3.5*j))
		_stroke(img,end-d*4,end+d*34,7.5,0.93)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _fringe(m: Crown, p: Vector3, size: Vector3, tint: Color, fir := false) -> void:
	var count := 10 if fir else 13
	for j in count:
		var a := j*2.4+p.y*2.12
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var rise := (0.11 if fir else 0.47)+0.46*sin(a*1.8+j)
		if p.y>6.0 and not fir and j%3==0: rise = -0.48-0.22*sin(j*1.59)
		var base := p+size*(d*0.51+Vector3.UP*rise*0.67)
		var axis := (d*(0.81+0.13*sin(a*3.0))+Vector3.UP*(rise*0.88+0.12))*size
		var wing := (side*0.54+Vector3.UP*0.35*sin(j*3.79))*size
		var normal := (d*0.57+Vector3.UP*(0.51+rise*0.48)).normalized()
		var hue := tint.lerp(Color("8acb64"),clampf(rise*0.27,0.0,0.33))
		hue = hue.darkened(maxf(-rise*0.10,0.0))
		m.sprig(base,axis,wing,hue,normal)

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
	if not distant and not m is Crown:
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
	if not distant and m is Crown: _fringe(m,p,s,color)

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

# A common high bole keeps the lower storey open. Only the foot flares;
# the central shaft gets a smooth normal and a warmer sunlit side.
static func _trunk(m: Mk, r: float, fork: Vector3, top: Vector3, bark: Color, distant: bool) -> void:
	# Continue the same longitudinal ridges from the buttress roots to the
	# first fork. The collar flares on five ribs and stays narrow in between.
	var bend := Vector3(-0.10,1.56,0.07)
	var centres := [Vector3.DOWN*0.64,Vector3.ZERO,Vector3.UP*0.44,bend,
		bend.lerp(fork,0.47)+Vector3(-0.066,0,0.093),fork,top]
	var radii := [1.62,1.38,1.21,1.03,0.90,0.80,0.24]
	var flares := [1.78,1.32,0.65,0.10,0.03,0.0,0.0]
	var count := 8 if distant else 20
	var prev := PackedVector3Array()
	for i in range(-1,count):
		var a := (i+count)%count*TAU/count
		var dir := Vector3(cos(a),0,sin(a))
		var rib := pow(0.5+0.5*cos(5.0*a),2)*(0.83+0.17*cos(3.0*a))
		var row := PackedVector3Array()
		for j: int in ([0,3,5,6] if distant else [0,1,2,3,4,5,6]):
			var radius: float = r*(radii[j]+flares[j]*rib)*(1.0+0.052*sin(7*a+0.42*j))
			row.append(centres[j]+dir*radius)
		if i>=0:
			for j in row.size()-1:
				var first := m.v.size()
				m.quad(prev[j],row[j],row[j+1],prev[j+1],bark)
				for k in range(first,m.v.size()):
					var q := m.v[k]
					var centre := bend.lerp(fork,clampf((q.y-bend.y)/(fork.y-bend.y),0,1))
					var radial := Vector3(q.x-centre.x,0,q.z-centre.z).normalized()
					m.n[k] = m.n[k].lerp(radial,0.68).normalized()
					var moss := 1.0-smoothstep(0.04,1.58+0.63*sin(radial.x*8.0),q.y)
					m.c[k] = bark.lerp(Color("384938"),moss*0.88)
		prev = row

# Horizontal sprays of needles on the ends of branches. The edge varies in
# depth and height, but both LODs keep the same overall crown and clear stem.
static func _bough(m: Mk, p: Vector3, r: float, c: Color, distant: bool) -> void:
	var first := m.v.size()
	var count := 9 if distant else 24
	var last: Vector3
	var hub := p+Vector3.UP*r*0.41
	var base := p-Vector3.UP*r*0.31
	for i in count+1:
		var a := TAU*(i%count)/count+p.y
		var d := Vector3(cos(a),0,sin(a))
		var lobe := 0.94+0.12*sin(3*a+p.x)+0.08*sin(7*a)
		var rim := p+(d*(lobe-0.14*(i%2))+Vector3.UP*(0.11*sin(4*a)+0.09*(i%2)))*r
		if i:
			m.tri(hub,last,rim,c)
			m.tri(base,rim,last,c)
		last = rim
	for i in range(first,m.v.size()):
		var d := (m.v[i]-p)/r
		m.n[i] = (d*0.62+Vector3.UP*0.59).normalized()
		m.c[i] = Color(c.lerp(Color("5e9b70"),smoothstep(-0.20,0.42,d.y)*0.32),0.81)
	if not distant: _fringe(m,p,Vector3(r,0.72*r,r),c,true)

# Lighter, forked side shoots catch the sun underneath the main canopy.
# Keep this lowest layer far enough above players on uphill approaches.
static func _laterals(m: Crown, fork: Vector3, wood: Color, leaves: Color, spread: float) -> void:
	var first := m.v.size()
	for j in 3:
		var a := j*2.40+fork.y*1.7
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var start := fork+Vector3.UP*(0.23+j*0.47)
		var elbow := start+d*(1.27*spread)+Vector3.UP*(0.11+j*0.16)
		var end := elbow+(d*1.41-side*0.44)*spread+Vector3.UP*(0.20+0.14*cos(a))
		_pole(m,start,elbow,0.12,0.064,wood)
		_pole(m,elbow,end,0.068,0.026,wood)
		for i in 4:
			var base := elbow.lerp(end,0.235*i)
			var reach := (d*0.68+side*(0.71 if i%2 else -0.72)).normalized()
			var twig := base+reach*spread*(0.84-0.065*i)+Vector3.UP*0.14*sin(a+i)
			_pole(m,base,twig,0.039,0.018,wood)
			for k in 3:
				var out := reach.rotated(Vector3.UP,(k-1)*0.73)
				var axis := (out*1.23+Vector3.UP*(0.18+0.44*cos(k*2.6+i)))*spread
				var wing := (Vector3(-out.z,0,out.x)*0.62+Vector3.UP*sin(i+k)*0.31)*spread
				var tint := leaves.lerp(Color("68af5c"),0.16+0.14*cos(k+i))
				m.sprig(base.lerp(twig,0.41),axis,wing,tint,(out*0.44+Vector3.UP).normalized())
	for i in range(first,m.v.size()): m.v[i].y = maxf(m.v[i].y,5.22)

static func _fir(m: Mk, distant: bool) -> void:
	var bark := Color("865737")
	var fork := Vector3(0.17,6.57,-0.23)
	var leader := Vector3(-0.08,12.85,0.16)
	_trunk(m,0.39,fork,leader,bark,distant)
	if not distant: _laterals(m,fork,bark,Color("175149"),1.12)
	for j in 11:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var start := fork.lerp(leader,j*0.082)
		var elbow := start+d*(1.36-j*0.066)+Vector3.UP*0.58
		var tip := elbow+d*(1.01-j*0.036)+Vector3.UP*(0.11+0.35*sin(j*1.74))
		if distant: _pole(m,start,tip,0.15,0.07,bark)
		else:
			_pole(m,start,elbow,0.18,0.11,bark)
			_pole(m,elbow,tip,0.115,0.05,bark)
		var c := Color("154641").lerp(Color("317660"),0.068*j)
		_bough(m,tip,1.86-0.047*j,c,distant)
		if not distant and j%2 == 0:
			_bough(m,elbow+Vector3(-d.z,0.31,d.x),1.04,c,true)
	_bough(m,leader,1.78,Color("30715c"),distant)

# Tall trunks arch over the beach. The foot stays almost vertical so the
# obstacle at ground level still follows the base of the palm.
static func _palm(m: Mk, distant: bool, leaning: bool) -> void:
	var base := Vector3.DOWN*0.48
	var segments := 7 if distant else 23
	var count := 6 if distant else 9
	var prev_ring := PackedVector3Array()
	var tangent := Vector3.UP
	for j in range(segments+1):
		var t := float(j)/segments
		var x := 4.22*smoothstep(0.0,1.06,t) if leaning else 0.83*sin(t*2.91)
		var centre := Vector3(x,lerpf(-0.43,6.93 if leaning else 8.72,t),0.34*sin(4.6*t))
		var radius := 0.303-0.132*t+0.163*pow(1.0-t,8)+0.083*pow(t,14)
		var tint := Color("806051").lerp(Color("c6ab8d"),smoothstep(0.0,0.67,t))
		tangent = base.direction_to(centre) if j>0 else Vector3.UP
		var basis := Basis(Quaternion(Vector3.UP,tangent))
		var ring := PackedVector3Array()
		for i in count:
			var a := i*TAU/count
			var dir := basis*Vector3(cos(a),0,sin(a))
			ring.append(centre+dir*radius+tangent*(0.025*sin(3*a+j*1.71)))
		if j>0:
			var first := m.v.size()
			for i in count:
				var l := prev_ring[i-1]
				var r := prev_ring[i]
				var hi := ring[i]
				var lo := ring[i-1]
				if not distant:
					var lip_l := l.lerp(lo,0.10)+(l-base)*0.038
					var lip_r := r.lerp(hi,0.10)+(r-base)*0.038
					m.quad(l,r,lip_r,lip_l,tint.darkened(0.17+0.067*sin(i*1.7+j)))
					l = lip_l; r = lip_r
				m.quad(l,r,hi,lo,tint)
			for k in range(first,m.v.size()):
				var q := m.v[k]-base
				m.n[k] = (q-tangent*q.dot(tangent)).normalized().lerp(m.n[k],0.24).normalized()
		prev_ring = ring
		base = centre
	# Reuse the lowest fronds for a loose skirt of ageing leaves. Their
	# ribs bend close to the stem and keep the same arc in both LODs.
	for i in 16:
		var a := i*2.4+0.19*sin(i*1.81)+(0.83 if leaning else 0.0)
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var up := i/15.0
		var old := i<2 or i==(3 if leaning else 4)
		var age := 0.5+0.5*cos(a*2.71)
		var drop := (2.86 if leaning else 3.80)-0.73*age
		var length := 1.43+1.09*age if old else 4.72-2.31*up+0.40*sin(a)
		var col := Color("1b573e").lerp(Color("92b642"),up*0.93)
		var n := 6 if distant else 13 if old else 17
		var first := m.v.size()
		var prev := base
		for j in range(1,n+1):
			var t := float(j)/n
			var rib := base+d*length*t+Vector3.UP*((3.22+up*4.08)*t-(5.84-0.42*sin(a))*t*t)
			if old:
				rib = base+d*length*t*(1.92-0.92*t)+Vector3.UP*(0.38*sin(t*PI)-drop*t*t*(1.64-0.64*t))
			rib += side*sin(t*PI)*0.27*cos(a*2)
			var w := pow(maxf(sin(t*PI),0.0),0.65)*(0.81-up*0.17)
			if old: w *= 0.54-0.22*t
			for sign_x: int in [-1,1]:
				var wing := side*sign_x+d*(0.35+t*0.51)+Vector3.DOWN*(0.38+t*0.51)
				if old:
					wing = side*sign_x*(0.92+0.19*sin(j*2.35+sign_x+a))+d*0.19+Vector3.DOWN*(1.21+t)
				if distant: wing *= 0.83
				var outer := rib+wing*w
				var inner := prev+wing*w
				if not distant:
					var jitter := sin(j*3.16+a*1.6+sign_x*2.1)
					var tip := prev.lerp(rib,0.65)+wing*w*(1.0+0.10*jitter)-Vector3.UP*(0.19+0.10*jitter)*w
					inner = prev.lerp(tip,0.62)+Vector3.UP*0.09*w
					outer = rib.lerp(tip,0.59)+Vector3.UP*0.10*w
					m.tri(inner,outer,tip,col)
					m.tri(outer,inner,tip,col)
				m.quad(prev,rib,outer,inner,col)
				m.quad(prev,inner,outer,rib,col)
			prev = rib
		for j in range(first,m.v.size()):
			var t := clampf(d.dot(m.v[j]-base)/length,0.0,1.0)
			var across := side.dot(m.v[j]-base)
			m.n[j] = (Vector3.UP*0.77+d*(t-0.32)+side*across).normalized()
			var lit := col.lerp(Color("b9d453"),0.31*t).darkened(0.29*(1.0-smoothstep(0.0,0.47,t)))
			lit = lit.lerp(Color("cede73"),0.14*(1.0-smoothstep(0.0,0.19,absf(across))))
			if old:
				t = clampf((base.y-m.v[j].y)/drop,0.0,1.0)
				lit = Color("5f602b").lerp(Color("b38a42"),0.22*age+0.78*smoothstep(0.0,0.83,t))
				lit = lit.lerp(Color("dfb45d"),0.45*smoothstep(0.73,1.0,t))
			elif i<7:
				lit = lit.lerp(Color("d1a34a"),smoothstep(0.60+0.19*age,1.0,t)*(0.75-0.06*i))
			m.c[j] = Color(lit,0.93-0.4*t)
	if not distant:
		for i in 6:
			var p := base+Vector3(cos(i*2.4),-0.75+0.32*sin(i*1.5),sin(i*2.4))*0.38
			m.ball(p,Vector3(0.21,0.28,0.22),Color("84602e").lerp(Color("b68b37"),i*0.15),6,4)

static func _mushrooms(m: Mk) -> void:
	for i in 4:
		var p := Vector3(cos(i*2.4),0,sin(i*2.4))*(0.13*i)
		var s := 1.0-i*0.145
		var cap := p+Vector3(0.08*i,0.68,0.03)*s
		_pole(m,p,cap,0.087*s,0.056*s,Color("e3ceb3"))
		m.cyl(cap,0.31*s,0.11*s,0.21*s,Color("b9673e"),8)
		m.cyl(cap-Vector3.UP*0.11*s,0.19*s,0.31*s,0.07*s,Color("efba76"),8)

static func buoy() -> ArrayMesh:
	var m := Mk.new()
	m.cyl(Vector3.UP*0.18,0.62,0.45,0.8,Color("dc6340"),8)
	m.cyl(Vector3.UP*0.39,0.54,0.5,0.13,Color("fff1cb"),8)
	m.cyl(Vector3.UP*0.89,0.065,0.065,1.24,WOOD,6)
	m.ball(Vector3.UP*1.57,Vector3.ONE*0.215,Color("ffd779",0),6,3)
	return m.mesh()

# The stable tint seed belongs to the original prop, so the same tree is
# rendered on every client and after restoring a save.
static func species(t: String, b: int, scale: float, seed_value: float) -> String:
	if b == Geo.B.ZEN:
		if t == "cherry": return "weeping" if seed_value < 0.29 else "sakura"
		if t == "bush": return "shrub"
	if b == Geo.B.FOREST:
		if t == "pine":
			if scale >= 2.65: return "elder"
			if seed_value < 0.36: return "maple"
			if seed_value < 0.61: return "alder"
		if t == "oak": return "forest_oak"
		if t == "bush": return "salal"
	elif b == Geo.B.ISLAND:
		if t == "rock": return "stack" if scale>1.94 else "coquina"
		if t == "palm" and seed_value<0.44: return "lean_palm"
		if t == "bush": return "seagrape"
	return t

# Height and silhouettes follow the wet mixed forest: a spreading maple
# with moss on its forks, a pale upright alder, and a few veteran trees.
static func _hardwood(m: Mk, kind: String, distant: bool) -> void:
	var pale := kind == "alder"
	var old := kind == "elder"
	var oak := kind == "forest_oak"
	var wood := Color("908572") if pale else Color("775238") if oak else Color("684536")
	var leaf := Color("397659") if pale else Color("285843") if oak else Color("256451") if not old else Color("688641")
	var radius := 0.28 if pale else 0.61 if old else 0.41
	var fork := Vector3(0.24,7.12 if pale else 5.86 if oak else 6.42,0.18)
	var leader := Vector3(-0.26,11.45,0.12)
	_trunk(m,radius,fork,leader,wood,distant)
	var broad := 0.70 if pale else 1.25 if old else 1.04 if oak else 0.96
	if not distant: _laterals(m,fork,wood,leaf,broad)
	for j in 6:
		var a := j*2.4+0.35
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var start := fork.lerp(leader,j*0.128)
		var tip := d*(2.64-0.17*j)*broad+Vector3.UP*(fork.y+1.92+j*0.54+0.42*cos(a))
		var elbow := start.lerp(tip,0.59)+side*0.31-Vector3.UP*0.17
		if distant: _pole(m,start,tip,0.17,0.08,wood)
		else:
			_pole(m,start,elbow,radius*0.51,0.13,wood)
			_pole(m,elbow,tip,0.14,0.063,wood)
			if old:
				_pole(m,start+Vector3.UP*0.15,elbow+Vector3.UP*0.098,0.102,0.075,Color("577442"))
				for k in 5:
					var root := elbow.lerp(tip,k*0.135)
					var r := side*(0.074+0.037*cos(k))
					var end := root-Vector3.UP*(0.71+0.48*sin(1.51*k+a))
					var moss := Color("708543",0.74)
					m.tri(root-r,root+r,end,moss); m.tri(root+r,root-r,end,moss)
		var tint := leaf.lightened(j*0.012)
		var size := Vector3(2.19*broad,1.52 if pale else 1.03,1.89*broad)
		_leaves(m,tip,size*(1.10 if distant else 1.0),tint,distant)
		if not distant:
			_bough(m,tip+side*1.25*broad+d*0.91-Vector3.UP*0.36,1.26*broad,tint,false)
	_leaves(m,leader,Vector3(2.51*broad,1.46,2.35*broad),leaf.lightened(0.07),distant)

# Arched sword ferns emerge above the floor in fans. Each pair of
# pinnae shares a midrib, so the distant silhouette stays coherent.
static func _sword_fern(m: Mk) -> void:
	for j in 9:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var side := Vector3(-d.z,0,d.x)
		var s := 0.88+0.20*sin(j*1.85)
		var prev := d*0.05
		for k in range(1,6):
			var t := k*0.20
			var tip := (d*t*1.02+Vector3.UP*(t*1.85-t*t*(0.91+0.24*sin(j))))*s
			var c := Color("225844").lerp(Color("80ab41"),t*0.84)
			var width := 0.155*(1.0-t*0.54)*s
			for sign_x: int in [-1,1]:
				var wing := d*0.112+side*width*sign_x
				m.quad(prev,prev+wing,tip+wing*0.42,tip,c)
				m.quad(prev,tip,tip+wing*0.42,prev+wing,c)
			prev = tip

# Loose, tiered sprays on woody stems distinguish the middle storey
# from the low, more rounded shrubs of Mellow Springs.
static func _salal(m: Mk, distant: bool) -> void:
	for j in 5:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var tip := d*(0.96-0.17*j)+Vector3.UP*(0.51+j*0.25)
		var tint := Color("154638").lerp(Color("3b834f"),j*0.18)
		if not distant: _pole(m,Vector3.ZERO,tip,0.046,0.019,WOOD)
		_leaves(m,tip,Vector3(0.91,0.58,0.81),tint,true)
		if not distant: _fringe(m,tip,Vector3(0.96,0.72,0.88),tint)

# Offset beds with a split shoulder and a vegetated cap. The tallest bed
# sets the height used by the collision cylinder. Avoid stacked round rings.
const STACK_HEIGHT := 4.65

static func _stack(m: Crown, variant: int) -> void:
	var sea := Geo.B.ISLAND
	var handed := 1.0 if variant==0 else -1.0
	var cut := StoneArt.Cut.DIP if variant==0 else StoneArt.Cut.SHELF
	StoneArt.mass(m,sea,StoneArt.Cut.RIDGE,Vector3.ZERO,Vector3(1.47,2.14,1.35),-0.25)
	StoneArt.mass(m,sea,cut,Vector3(-0.12,1.47,0.07),Vector3(1.19,2.34,1.19),0.19)
	StoneArt.mass(m,sea,StoneArt.Cut.SHELF,Vector3(-0.21,3.61,0.12),Vector3(1.09,1.04,1.07),0.11)
	var low := Vector3(0.75*handed,0,0.77)
	var height := 2.46 if variant==0 else 3.22
	StoneArt.mass(m,sea,StoneArt.Cut.DIP,low+Vector3.UP*0.76,Vector3(0.72,height-0.71,0.63),0.89)
	StoneArt.mass(m,sea,StoneArt.Cut.RIDGE,Vector3(-0.91*handed,0.29,-0.66),Vector3(0.71,1.46,0.71),2.17)
	StoneArt.mass(m,sea,StoneArt.Cut.SHELF,Vector3(0.14,0.0,-1.03),Vector3(0.92,0.79,0.76),-0.24)
	# Lopsided stands of scrub catch in the top and secondary fracture.
	for j in 8:
		var a := j*2.4+variant*0.91
		var dir := Vector3(cos(a),0,sin(a))
		var side := Vector3(-dir.z,0,dir.x)
		var crest := Vector3(-0.21,STACK_HEIGHT-0.13,0.12) if j<5 else low+Vector3.UP*(height-0.12)
		var p := crest+dir*(0.48 if j<5 else 0.31)
		var tint := Color("385f43").lerp(Color("92aa37"),0.49+0.33*cos(j*1.29))
		var s := Vector3(0.64,0.28,0.66)*(1.0+0.23*sin(j*2.19))*(1.0 if j<5 else 0.71)
		_leaves(m,p,s,tint,true)
		_fringe(m,p,s*1.28,tint)
		if j%2: continue
		for k in 3:
			var tip := p+dir*(0.36 if j<5 else 0.24)+side*0.19*(k-1)
			var length := 0.34+0.12*cos(j+k*2)
			for layer in 4:
				var axis := Vector3.DOWN*length+dir*(0.15-0.05*layer)+side*0.076*cos(layer+j)
				m.sprig(tip,axis*1.47,side*(0.28-0.047*layer),tint.darkened(layer*0.063),dir)
				tip += axis*0.83

# Arching paddle leaves gather in the shelter of rocks and palms.
static func _fan(m: Mk) -> void:
	for j in 10:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var side := Vector3(-d.z,0,d.x)
		var length := 1.36-0.083*j
		var tint := Color("657337").lerp(Color("cba22f"),j*0.084)
		var last := Vector3.ZERO
		var start := Vector3.ZERO
		for k in range(1,6):
			var t := k/5.0
			var mid := d*(t*t*length)+Vector3.UP*((2.46+0.081*j)*t-(1.86-0.041*j)*t*t)
			var lip := side*(0.265*sin(t*PI))+Vector3.DOWN*0.085
			var col := tint.lerp(Color("dfbb4a"),t*0.28)
			for s in [-1.0,1.0]:
				var v: Vector3 = mid+Vector3(lip.x*s,lip.y,lip.z*s)
				var b: Vector3 = last+Vector3(start.x*s,start.y,start.z*s)
				m.quad(last,mid,v,b,col)
				m.quad(last,b,v,mid,col)
			last = mid
			start = lip

# Beach vines hug bare sand. Paired, heart-shaped leaves and a few
# pink funnels break up the yellow-green from the dune grasses.
static func _runner(m: Mk) -> void:
	for j in 9:
		var x := (j-4)*0.29
		var p := Vector3(x,0.0,0.21*sin(3.5*x))
		var size := 0.86+0.23*sin(j*2.1)
		for k in 5:
			var a := j*1.77+k*2.4
			var dir := Vector3(cos(a),0,sin(a))
			var width := Vector3(dir.z,0,-dir.x)*0.083*size
			var tip := p+(dir*0.27+Vector3.UP*(0.26+0.095*cos(a)))*size
			var mid := p.lerp(tip,0.62)+Vector3.UP*0.042
			var c := Color("777333").lerp(Color("c6a53e"),0.48+0.38*cos(a))
			m.quad(p,mid-width,tip,mid+width,c)
			m.quad(p,mid+width,tip,mid-width,c)

# Salt-tolerant grasses form compact golden heads between the trailing vines.
static func _spinifex(m: Mk) -> void:
	for j in 3:
		var p: Vector3 = [Vector3.ZERO,Vector3(0.66,0,0.18),Vector3(-0.54,0,0.31)][j]
		var s := 1.0-0.23*j
		for i in (34-8*j):
			var a := i*2.4+j*0.85
			var dir := Vector3(cos(a),0,sin(a))
			var radius := sqrt((i+0.5)/(34.0-8.0*j))
			var base := p+dir*0.30*radius*s-Vector3.UP*0.097
			var tip := base+s*(dir*radius*0.36+Vector3(0.16,0.86-0.31*radius*radius+0.086*sin(a*3),0.04))
			var edge := Vector3(dir.z,0,-dir.x)*0.064*s
			var bend := base.lerp(tip,0.44)+Vector3.UP*0.077*s
			var c := Color("858b2c").lerp(Color("deb336"),0.56+0.38*cos(a))
			m.quad(base,bend-edge,tip,bend+edge,c)
			m.quad(base,bend+edge,tip,bend-edge,c)

static func _sea_oats(m: Mk) -> void:
	for i in 14:
		var a := 2.4*i
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var root := d*(0.05*i)
		var tip := root + d*0.48+Vector3(0.31,0.48+0.22*sin(a),0.02)
		var bend := root.lerp(tip,0.45)+Vector3.UP*0.19
		var edge := side*0.047
		var c := Color("9d963f").lerp(Color("d7b860"),0.47+0.45*cos(i))
		m.quad(root-edge,bend-edge,tip,bend+edge,c)
		m.quad(root-edge,bend+edge,tip,bend-edge,c)
		if i%3 != 0: continue
		var head := root+Vector3(0.34,1.16+0.24*cos(i*2.19),0)
		m.tri(root-edge*0.46,root+edge*0.46,head,c)
		m.tri(root+edge*0.46,root-edge*0.46,head,c)
		for j in 4:
			var seed_pos := head+Vector3(0.045*j,0.072*j,0.02*cos(j*PI))
			m.ball(seed_pos,Vector3(0.043,0.072,0.039),Color("cf9945"),4,2)

static func _seagrape(m: Mk, distant: bool) -> void:
	var start := m.v.size()
	for i in 5:
		var d := Vector3(cos(i*2.4),0,sin(i*2.4))
		var p := d*(0.75-i*0.14)+Vector3.UP*(0.29+i*0.129)
		# Olive lower leaves and sunlit gold on both LODs.
		var c := Color("60602d").lerp(Color("b09835"),i*0.21)
		_leaves(m,p,Vector3(0.73,0.45,0.61),c,true)
		if distant: continue
		_fringe(m,p,Vector3(0.79,0.46,0.71),c)
		for j in 4:
			var a := 0.90*j+i
			var side := Vector3(-sin(a),0,cos(a))
			var ray := Vector3(cos(a),0,sin(a))
			var base := p+ray*0.5+Vector3.UP*0.21
			var up := ray*0.24+Vector3.UP*0.22
			var tint := Color("b9743f",0.79) if (i+j*2)%9 == 0 else Color(c.lightened(0.085),0.79)
			for k in 7:
				var v := base+up
				var a0 := k*TAU/7
				var a1 := (k+1)*TAU/7
				var l := v+side*0.226*sin(a0)+up*0.79*cos(a0)+Vector3.UP*0.029
				var r := v+side*0.226*sin(a1)+up*0.79*cos(a1)+Vector3.UP*0.029
				m.tri(v,l,r,tint); m.tri(v,r,l,tint)
	for i in range(start,m.v.size()):
		m.c[i] = m.c[i].darkened(0.41*(1.0-smoothstep(0.03,0.80,m.v[i].y)))

static func _canopy(t: String, distant: bool) -> Mk:
	if t in ["sakura","weeping","bamboo"]:
		var crown := Crown.new()
		ZenCanopy.build(crown,t,distant)
		return crown
	var m := Crown.new() if t in ["maple","elder","forest_oak","alder","pine","salal","seagrape","shrub"] else Mk.new()
	if t == "pine": _fir(m,distant)
	elif t in ["palm","lean_palm"]: _palm(m,distant,t == "lean_palm")
	elif t in ["maple","alder","elder","forest_oak"]: _hardwood(m,t,distant)
	elif t == "salal": _salal(m,distant)
	elif t == "seagrape": _seagrape(m,distant)
	elif t == "shrub":
		_shrub(m,distant)
	elif t == "bush":
		for i in 5:
			var p := Vector3(cos(i*2.4)*0.74,0.44+i*0.1,sin(i*2.4)*0.6)
			_leaves(m,p,Vector3(0.87,0.68,0.82),Color("306f50").lightened(0.021*i),distant)
	else:
		_tree(m,t != "oak",t == "gold",distant)
	return m

static func _lod(t: String) -> ArrayMesh:
	# Both silhouettes coexist only in the transition band. The proxy is
	# identical to the second half and can be used once the whole cell is far.
	var near := _canopy(t,false)
	var far := _canopy(t,true)
	var split := near.v.size()
	near.v.append_array(far.v); near.n.append_array(far.n); near.c.append_array(far.c)
	var end := 36.0 if t in ["bush","shrub","salal","seagrape"] else 69.0
	var mesh := _surface(near,split,end)
	mesh.set_meta("proxy",far.mesh())
	mesh.set_meta("blend_end",end)
	return mesh

static func _surface(near: Mk, split := 0, end := 0.0) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = near.v; a[Mesh.ARRAY_NORMAL] = near.n; a[Mesh.ARRAY_COLOR] = near.c
	if near is Crown:
		var uv: PackedVector2Array = near.texcoords()
		if not uv.is_empty(): a[Mesh.ARRAY_TEX_UV] = uv
	if split>0:
		var tiers := PackedVector2Array()
		tiers.resize(near.v.size())
		for i in tiers.size(): tiers[i] = Vector2(1.0 if i<split else 2.0,end)
		a[Mesh.ARRAY_TEX_UV2] = tiers
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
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
		for sign_x: int in [-1,1]:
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

# A downed branch nestled in the leaf litter. Pale heartwood on the
# broken end, a damp upper face and three groups of bracket fungi.
static func _deadfall(m: Mk) -> void:
	var bark := Color("523d35")
	var prev := PackedVector3Array()
	for i in range(6):
		var t := i*0.2
		var centre := Vector3(-1.52+3.1*t,0.14+0.16*sin(t*PI),0.18*sin(4.75*t))
		var row := PackedVector3Array()
		for j in 11:
			var a := j*TAU/11.0
			var dir := Vector3(0,cos(a),sin(a))
			row.append(centre+dir*(0.25-t*0.11+0.015*sin(j*4.2))+
				Vector3.RIGHT*(0.081*sin(a*4.0+i)))
		for j in 11:
			if i==0 or i==5:
				var col := Color("bf9057")
				var a := centre.lerp(row[j],0.78)
				var b := centre.lerp(row[j-1],0.78)
				if i==0:
					m.quad(b,a,row[j],row[j-1],bark)
					m.tri(centre,a,b,col)
				else:
					m.quad(a,b,row[j-1],row[j],bark)
					m.tri(centre,b,a,col)
			if i==0: continue
			var green := smoothstep(0.05,0.19,row[j].y-centre.y)
			var c := bark.lerp(Color("638745"),green*(0.68+0.28*sin(0.8*j+i)))
			m.quad(prev[j-1],row[j-1],row[j],prev[j],c)
		prev = row
	_pole(m,Vector3(-0.52,0.25,0.14),Vector3(-0.72,0.62,0.33),0.13,0.054,bark)
	for i in 3:
		var base := Vector3(-1.13+0.69*i,0.36,0.32-0.08*i)
		for j in 3:
			var p := base+Vector3(0.12*j,-0.035*j,0.053*sin(j))
			m.ball(p,Vector3(0.11,0.041,0.091),Color("bc723c").lightened(0.085*j),6,3)

# One arching basal rosette. Paired folded leaves lead into a loose cluster
# of five-petalled wood anemones or beach morning glories with coloured throats.
static func _wildflowers(m: Mk, coast: bool, cool: bool) -> void:
	var leaf := Color("75912e") if coast else Color("288855")
	var bud := Color("fc6998") if coast else Color("ac9cf4") if cool else Color("fffbd2")
	for i in 14:
		var a := i*2.4
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var reach := 0.66+0.29*sin(3.7*i)
		var stem := Vector3.UP*0.05+d*0.056
		var arch := Vector3.UP*(0.32+0.21*i/14.0)+d*reach*0.42
		var tip := d*reach+Vector3.UP*(0.15+0.036*i)+side*0.11
		var wing := side*(0.14 if coast else 0.078) - Vector3.UP*0.055
		var first := m.v.size()
		for sign_x: int in [-1,1]:
			var edge := arch+wing*sign_x
			edge.y = arch.y-0.05
			m.quad(stem,edge,tip,arch,leaf)
			m.quad(stem,arch,tip,edge,leaf)
		for j in range(first,m.v.size()):
			var t := m.v[j].dot(d)/reach
			m.c[j] = leaf.lerp(Color("bfd84c" if coast else "87cb6b"),t*0.79).darkened(0.49*(1.0-t))
	for j in 4:
		var a := 2.4*j
		var d := Vector3(cos(a),0,sin(a))
		var p := d*(0.29+0.15*cos(a))+Vector3.UP*(0.72+0.23*sin(a*1.28))
		if coast: p.y *= 0.74
		var side := Vector3(-d.z,0,d.x)*0.014
		var stem := d*0.09
		var centre := Color("ffe56a") if not coast else Color("fff1c9")
		m.quad(stem-side,stem+side,p+side,p-side,leaf)
		m.quad(stem+side,stem-side,p-side,p+side,leaf)
		var facing := (Vector3.UP+d*0.78).normalized()
		var cross := side.normalized().cross(facing)
		var radius := (0.141 if coast else 0.094)*(0.93+0.22*cos(j))
		for i in 5:
			var out := cross.rotated(facing,i*TAU/5)*radius
			var wing := facing.cross(out)*0.42
			var mid := p+out*0.67+facing*radius*0.21
			var tip := p+out+facing*radius*(0.16 if not coast else 0.42)
			m.quad(p,mid-wing,tip,mid+wing,bud)
			m.quad(p,mid+wing,tip,mid-wing,bud)
			var eye := p+facing*radius*0.26
			var rim := p+out*0.39+facing*radius*0.19
			m.tri(eye,rim+wing*0.69,rim-wing*0.69,centre)
			m.tri(eye,rim-wing*0.69,rim+wing*0.69,centre)

static func mesh(t: String, region := Geo.B.PLAINS, variant := 0) -> ArrayMesh:
	var m := Mk.new()
	match t:
		"sakura","weeping","bamboo": return _lod(t)
		"oak","birch","gold","bush","shrub","pine","palm","lean_palm","maple","alder","elder","forest_oak","salal","seagrape": return _lod(t)
		"coquina": StoneArt.boulder(m,Geo.B.ISLAND,variant)
		"stack":
			var stack := Crown.new()
			_stack(stack,variant)
			return _surface(stack)
		"shelf": StoneArt.ledge(m,Geo.B.ISLAND)
		"ledge": StoneArt.ledge(m,region)
		"gravel": StoneArt.gravel(m,region)
		"rock": StoneArt.boulder(m,region,variant)
		"deadfall": _deadfall(m)
		"caps": _mushrooms(m)
		"shroom":
			_pole(m,Vector3.DOWN*0.24,Vector3(0.1,1.65,0),0.42,0.27,Color("cdb999"))
			m.cyl(Vector3(0.1,1.47,0),0.34,0.99,0.21,Color("dcad78"),10)
			m.cyl(Vector3(0.1,1.79,0),1.0,0.79,0.47,Color("ae6043"),10)
			m.cyl(Vector3(0.1,2.19,0),0.79,0.38,0.33,Color("c47b50"),10)
			for j in 6:
				var a := j*TAU/6
				m.ball(Vector3(cos(a)*0.72+0.1,2.09,sin(a)*0.72),Vector3(0.11,0.07,0.11),Color("efc38a"),5,2)
		"fern","reed","bells","clover","daisy","flowers","fan","sword","oats","runner","spinifex","violet","anemone","bindweed","iris","cotton","spirea":
			if t in ["iris","cotton","spirea"]: ZenFlowers.build(m,t)
			elif t in ["violet","anemone","bindweed"]: _wildflowers(m,t == "bindweed",t == "violet")
			elif t == "flowers": _oats(m)
			elif t == "sword": _sword_fern(m)
			elif t == "oats": _sea_oats(m)
			elif t == "runner": _runner(m)
			elif t == "spinifex": _spinifex(m)
			elif t == "fan": _fan(m)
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

static func standard(camp: bool, cache: bool, region := Geo.B.PLAINS) -> ArrayMesh:
	var m := Mk.new()
	var h := (17.0 if region == Geo.B.FOREST else 14.5) if camp else 6.0 if cache else 10.0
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
		var width := (2.85 if region == Geo.B.ISLAND else 2.35) if camp else 1.2
		m.box(Vector3.ZERO,Vector3(2.0*width+0.65,0.16,0.16),WOOD)
		for side: int in [-1,1]:
			var x := (width+0.22)*side
			m.box(Vector3(x,-0.42,0),Vector3(0.26,0.7,0.26),glow)
			# Stitched streamers with a bright inset chevron.
			var u := (width*0.5+0.13)*side
			var length := (5.6 if region == Geo.B.FOREST else 4.5) if camp else 2.5
			m.box(Vector3(u,-length*0.5,0),Vector3(width-0.24,length,0.075),Color(flag,0.36),0.26 if region == Geo.B.ISLAND else 0.82)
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
