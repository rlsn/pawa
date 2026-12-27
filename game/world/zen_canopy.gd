class_name ZenCanopy
## Both levels of detail grow from the same forks and flowering pads. Only
## the near mesh adds fine sprays, so the proxy needs no cutout texture.

static func build(m: SpringArt.Crown, kind: String, distant: bool) -> void:
	if kind == "bamboo": _bamboo(m,distant)
	else: _cherry(m,kind=="weeping",distant)

# One reusable cutout per family of trees. Arrange large, open flowers
# above a layer of small, darker blooms, leaving sky between the sprays.
static func blossom_mask() -> ImageTexture:
	var img := Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
	var tips := [Vector2(33,124),Vector2(77,182),Vector2(144,216),
			Vector2(210,169),Vector2(217,93),Vector2(133,136),Vector2(96,76),
			Vector2(154,54)]
	for tip: Vector2 in tips:
		# Fork above a single stem so the sprays don't form dark spokes
		# when seen against the light from directly underneath a tree.
		var fork := Vector2(137,34)
		for j in 94:
			var u := j/93.0
			var q := Vector2(128,1).lerp(fork,u*5.0) if u<0.2 else fork.lerp(tip,(u-0.2)*1.25)
			q.x += 5.0*sin(TAU*u)
			img.fill_rect(Rect2i(Vector2i(q),Vector2i(2,3)),Color(1,0.27,0,0.72))
	for layer in 2:
		for tip: Vector2 in tips:
			var a := tip.x*0.18
			for k in (5 if layer==0 else 4):
				var d := Vector2.from_angle(a+2.4*k+1.13*layer)
				var p := tip+d*sqrt(k)*14.5
				var radius := 17.0+4.8*layer+3.7*cos(a*1.4+k)
				p = p.clamp(Vector2.ONE*(radius+2.0),Vector2.ONE*(253.0-radius))
				_flower(img,p,radius,a+k*2.31,0.66+0.26*layer+0.08*d.y)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _flower(img: Image, p: Vector2, r: float, angle: float, value: float) -> void:
	for y in range(floori(p.y-r),ceili(p.y+r)):
		for x in range(floori(p.x-r),ceili(p.x+r)):
			var q := (Vector2(x,y)-p)/r
			var s := q.length()
			if s>1.0: continue
			var petal := cos(5.0*q.angle()+angle)
			# A short notch divides the rounded end of each petal.
			var edge := 0.80+0.20*petal-0.089*smoothstep(0.92,1.0,petal)
			if s>edge: continue
			var light := value*(0.22+0.63*smoothstep(0.09,0.78,s)+0.09*petal+0.06*q.y)
			var pollen := 1.0-smoothstep(0.06,0.13,s)
			if petal>0.68: pollen = maxf(pollen,1.0-smoothstep(0.023,0.074,absf(s-0.219)))
			img.set_pixel(x,y,Color(1.0,light,pollen,0.0))

# Sweep a ridged tube through the forks. Transport its cross section around
# each bend so the bark grain runs all the way from the roots to the tips.
static func _wood(m: Mk, path: Array[Vector3], radii: Array[float], sides: int) -> void:
	var previous := PackedVector3Array()
	var last := path[0]
	var tangent := Vector3.UP
	var frame := Basis.IDENTITY
	var steps := 2 if sides>=5 else 1
	for k in (path.size()-1)*steps+1:
		var j := mini(k/steps,path.size()-2)
		var f := k/float(steps)-j
		var a := path[maxi(0,j-1)]
		var b := path[mini(path.size()-1,j+2)]
		var p := path[j].cubic_interpolate(path[j+1],a,b,f)
		var axis := path[j].direction_to(path[j+1])
		if f==0.0: axis = a.direction_to(path[j+1])
		frame = Basis(Quaternion(tangent,axis))*frame
		tangent = axis
		var ring := PackedVector3Array()
		for i in sides:
			var u := TAU*i/sides
			var foot := (1.0-smoothstep(0.0,0.83,p.y))*(0.24+0.24*cos(5*u))
			var r := lerpf(radii[j],radii[j+1],f)*(1.0+foot+0.073*sin(3*u+0.41*k))
			ring.append(p+frame*Vector3(cos(u),0,sin(u))*r)
		if k>0:
			for i in sides:
				var start := m.v.size()
				m.quad(previous[i-1],previous[i],ring[i],ring[i-1],Color("673f47"))
				for t in 6:
					var v := m.v[start+t]
					var radial := (v-(last if t==0 or t==1 or t==3 else p)).normalized()
					m.n[start+t] = m.n[start+t].lerp(radial,0.67).normalized()
					var light := smoothstep(-0.81,0.93,radial.dot(Vector3(-0.47,0.94,0.21)))
					var bark := Color("4b343f").lerp(Color("89544e"),light)
					var moss := 1.0-smoothstep(0.09,0.83+0.39*sin(radial.x*5),v.y)
					m.c[start+t] = bark.lerp(Color("495348"),moss)
		previous = ring
		last = p

static func _cherry(m: SpringArt.Crown, hanging: bool, distant: bool) -> void:
	var root := Vector3.DOWN*0.76
	var fork := Vector3(-0.36,1.99,0.14)
	var crook := Vector3(0.26,3.02,-0.18)
	var heart := Vector3(0.61,4.06,0.14)
	var summit := Vector3(-0.49,5.63,0.32)
	if hanging:
		fork = Vector3(0.25,2.13,0.12)
		crook = Vector3(-0.38,3.15,0.14)
		heart = Vector3(-0.65,4.29,-0.18)
		summit = Vector3(0.52,5.57,-0.22)
	var arch := heart.lerp(summit,0.56)+Vector3(-0.14,0.08,0.23)
	if distant:
		_wood(m,[root,fork,crook,heart,arch,summit],[0.44,0.34,0.24,0.17,0.097,0.05],4)
	else:
		var waist := Vector3(0.11,0.84,-0.10) if not hanging else Vector3(-0.18,0.77,-0.12)
		_wood(m,[root,Vector3.ZERO,waist,fork,crook,heart,arch,summit],
				[0.58,0.46,0.36,0.302,0.227,0.171,0.088,0.025],10)
	# A low sweeping arm, a gap, then a succession of shorter branches.
	# Each turn carries a smaller fan off to one side of the main spray.
	var lift := 0.67 if hanging else 0.0
	var left := Vector3(-2.76,3.34+lift,-0.42)
	var front := Vector3(-1.78,3.28+lift,1.18)
	_arm(m,fork,Vector3(-1.01,2.78+lift*0.4,0.34),Vector3(-2.01,2.88+lift,0.10),
			left,front,1.04,Color("ec86a6"),distant)
	_arm(m,crook,Vector3(1.16,3.28,0.06),Vector3(1.84,3.40+lift*0.31,0.64),
			Vector3(2.69,3.90+lift*0.40,0.66),Vector3(2.17,3.49,-0.66),0.92,Color("ec92b2"),distant)
	_arm(m,crook,Vector3(-0.43,3.74,-0.78),Vector3(-0.51,3.89,-1.57),
			Vector3(-1.25,4.36,-2.03),Vector3(0.59,4.29,-2.08),0.85,Color("e682a4"),distant)
	_arm(m,heart,Vector3(0.06,4.22,0.83),Vector3(0.24,4.38,1.34),
			Vector3(0.94,4.64,1.95),Vector3(-0.67,4.41,1.85),0.84,Color("f5a3b6"),distant)
	_arm(m,heart,Vector3(1.24,4.64,-0.29),Vector3(1.18,4.88,-0.96),
			Vector3(1.88,5.17,-1.14),Vector3(1.09,4.98,0.41),0.80,Color("f7adbd"),distant)
	_arm(m,arch,Vector3(-0.85,5.17,0.02),Vector3(-1.31,5.05,-0.19),
			Vector3(-2.12,5.12,0.14),Vector3(-1.75,4.88,-1.19),0.81,Color("f2a4bb"),distant)
	_bloom(m,summit,1.11,Color("ffbdca"),true,distant)
	# Concentrate the pendants on the sheltered flank, leaving open sky
	# beneath the arch opposite. The weeping form has a longer second tier.
	_cascade(m,left,hanging,distant)
	if hanging:
		_cascade(m,front,false,distant)
		_cascade(m,Vector3(-2.12,5.12,0.14),true,distant)

static func _arm(m: SpringArt.Crown, root: Vector3, elbow: Vector3, fork: Vector3,
		tip: Vector3, spur: Vector3, scale: float, hue: Color, distant: bool) -> void:
	if distant:
		_wood(m,[root,fork,tip],[0.16,0.094,0.032],3)
		_wood(m,[fork,spur],[0.080,0.027],3)
	else:
		_wood(m,[root,elbow,fork,tip],[0.176*scale,0.129*scale,0.086*scale,0.019],5)
		var joint := fork.lerp(spur,0.49)+Vector3(0.094,0.14,-0.097)
		_wood(m,[fork,joint,spur],[0.078*scale,0.048,0.013],4)
	_bloom(m,tip,scale,hue,true,distant)
	_bloom(m,spur,scale*0.73,hue.darkened(0.052),false,distant)

# Layer fans across, above and underneath each twig. There is no solid
# crown at eye level: light comes through the spaces between flower heads.
static func _bloom(m: SpringArt.Crown, p: Vector3, scale: float, hue: Color, large: bool, distant: bool) -> void:
	var seed := p.dot(Vector3(2.14,3.48,4.26))
	if distant:
		_outline(m,p,scale,hue,seed,large)
		return
	var count := 5 if large else 3
	for i in count:
		var a := seed+TAU*i/count+0.21*sin(seed+3.4*i)
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var h := sin(2.41*i+seed)
		var b := cos(3.17*i-seed)
		var reach := scale*(0.53+0.13*h)
		var twig := p+d*reach+Vector3.UP*scale*(0.19+0.16*b)
		_wood(m,[p,twig],[0.022*scale,0.007],3)
		var size := scale*(1.0+0.13*b)
		var warm := hue.lerp(Color("ffdae0"),0.42+0.19*h)
		var cool := hue.lerp(Color("ca658f"),0.51+0.18*b)
		var n := (Vector3.UP+d*0.59).normalized()
		# Broad edge lit by the sky, then a steeper fan crossing its back.
		m.sprig(p.lerp(twig,0.63),(d*1.26+Vector3.UP*(0.34+0.43*h))*size,
				(side*0.94+Vector3.UP*0.36*b)*size,hue,n)
		m.sprig(p.lerp(twig,0.21),(d*0.51+Vector3.UP*(1.18+0.17*b)+side*0.28*h)*size,
				(side*0.92-d*0.39*h)*size,warm,n)
		# Smaller, darker flowers beneath the branch are visible from below.
		m.sprig(twig,(d*0.76+side*0.54-Vector3.UP*(0.34+0.34*b))*size,
				(side*0.56-d*0.39+Vector3.UP*0.17*h)*size,cool,(d+Vector3.UP*0.45).normalized())
		if i%2==0:
			# A few tight clusters fold back over the fork, breaking up
			# the silhouette and shading the underside of the canopy.
			m.sprig(p.lerp(twig,0.50),(-d*0.67+side*0.24-Vector3.UP*(0.26+0.18*h))*size,
					(side*0.51+Vector3.UP*0.19*b)*size,cool.lerp(hue,0.41),n)
		if large:
			m.sprig(twig,(d*0.48-side*0.81+Vector3.UP*(0.56+0.28*h))*size,
					(side*0.39+d*0.68+Vector3.UP*0.25*b)*size,warm,n)

static func _cascade(m: SpringArt.Crown, p: Vector3, trailing: bool, distant: bool) -> void:
	for i in (6 if trailing else 3):
		var a := 2.16+0.41*i
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var tip := p+d*(0.81+0.25*sin(3.68*i))+Vector3.UP*0.12
		var drop := (1.29 if trailing else 0.74)+0.27*sin(i*1.81+0.45)
		var hue := Color("e787ab").lerp(Color("ffcad3"),0.42+0.29*cos(i*1.33))
		if distant:
			var mid := tip+d*0.31-Vector3.UP*drop*0.38
			var end := tip+d*0.37-Vector3.UP*drop
			m.quad(tip,mid-side*0.31,end,mid+side*0.31,Color(hue,0.82))
			m.quad(tip,mid+side*0.31,end,mid-side*0.31,Color(hue,0.82))
			continue
		_wood(m,[p,p.lerp(tip,0.55)+Vector3.UP*0.17,tip],[0.032,0.022,0.007],3)
		var axis := (d*0.39-Vector3.UP*drop)
		var n := (d+Vector3.UP*0.54).normalized()
		m.sprig(tip,axis*0.77,side*0.48,hue,n)
		m.sprig(tip+axis*0.46,(axis+side*0.22)*0.63,(side+d*0.52)*0.32,hue.lightened(0.10),n)

# Proxy meshes have no UVs. Carry the irregular outline of each fan into
# the distance with a scalloped perimeter and a higher, off-centre crest.
static func _outline(m: Mk, p: Vector3, scale: float, hue: Color, seed: float, large: bool) -> void:
	var count := 6 if large else 7
	var top := p+Vector3(0.33*sin(seed),1.27,0.23*cos(seed))*scale
	var bottom := p+Vector3(0.19,-0.42,-0.11)*scale
	var last: Vector3
	var shoulder: Vector3
	var first := m.v.size()
	for i in count+1:
		var a := seed+(i%count)*TAU/count
		var d := Vector3(cos(a),0,sin(a))
		var r := 1.51+0.17*cos(a*3.0)+0.14*sin(a*5.0)
		var v := p+(d*r+Vector3.UP*(0.32+0.25*sin(a*3+seed)))*scale
		var upper := p+(d.rotated(Vector3.UP,-0.38)*r*0.64+Vector3.UP*(0.95+0.13*cos(a*2.0)))*scale
		if i>0:
			if large:
				m.tri(top,shoulder,upper,hue)
				m.quad(shoulder,last,v,upper,hue)
			else: m.tri(top,last,v,hue)
			m.tri(bottom,v,last,hue)
		last = v
		shoulder = upper
	for i in range(first,m.v.size()):
		var q := (m.v[i]-p)/scale
		m.n[i] = (q*0.49+Vector3.UP*0.72).normalized()
		var tint := hue.lerp(Color("ffdfdf"),smoothstep(0.24,1.23,q.y)*0.61)
		m.c[i] = Color(tint.lerp(Color("cb7298"),0.53*(1.0-smoothstep(-0.41,0.49,q.y))),0.81)

static func _bamboo(m: SpringArt.Crown, distant: bool) -> void:
	for j in 6:
		var a := j*2.4
		var d := Vector3(cos(a),0,sin(a))
		var base := d*(0.18+0.114*j)-Vector3.UP*0.63
		var top := base+Vector3.UP*(7.85+1.24*cos(j*1.78))+d*(0.28+0.11*j)
		var height := top.distance_to(base)
		var tint := Color("3c8063").lerp(Color("97b963"),0.48+0.41*sin(4.6*j))
		m.xf = Transform3D(Basis(Quaternion(Vector3.UP,base.direction_to(top))),base)
		m.cyl(Vector3.UP*height*0.5,0.106,0.049,height,Color(tint,0.95),3 if distant else 6,false)
		if not distant:
			for i in range(1,9):
				var r := lerpf(0.106,0.049,i/9.0)
				var p := Vector3.UP*height*(i/9.0)
				m.cyl(p,r*1.08,r*1.2,0.066,Color(tint.darkened(0.27),0.95),6,false)
				m.cyl(p+Vector3.UP*0.05,r*1.2,r,0.034,Color(tint.lightened(0.16),0.95),6,false)
		m.at()
		for i in 3:
			var root := base.lerp(top,(5.0+i*2.0)/9.0)
			var out := d.rotated(Vector3.UP,i*2.4+j*0.44)
			var hue := Color("287262").lerp(Color("8bb94d"),0.15+0.31*i+0.15*cos(a))
			_spray(m,root,out,hue,distant)

static func _spray(m: SpringArt.Crown, p: Vector3, d: Vector3, tint: Color, distant: bool) -> void:
	var side := Vector3(-d.z,0,d.x)
	var normal := (Vector3.UP+d*0.48).normalized()
	var stem := p+d*0.56+Vector3.UP*0.36
	if not distant:
		m.xf = Transform3D(Basis(Quaternion(Vector3.UP,p.direction_to(stem))),p.lerp(stem,0.5))
		m.cyl(Vector3.ZERO,0.025,0.011,p.distance_to(stem),Color(tint,0.95),3,false)
		m.at()
	var start := m.v.size()
	# Folded lanceolate leaves keep each spray visible edge-on.
	for j in (2 if distant else 6):
		var skew := (j-0.5)*1.14 if distant else sin(j*2.4+0.64)
		var base := p if distant else p.lerp(stem,j/6.0)
		var tip := stem+d*(0.66-0.28*absf(skew))+side*skew*0.66-Vector3.UP*0.29*absf(skew)
		var mid := base.lerp(tip,0.57)+Vector3.UP*0.17
		var wing := (side-d*skew+Vector3.UP*skew)*(0.18 if distant else 0.077)
		var hue := Color(tint.lightened(0.064*cos(j*1.9)),0.79)
		m.quad(base,mid-wing,tip,mid+wing,hue)
		m.quad(base,mid+wing,tip,mid-wing,hue)
	for i in range(start,m.v.size()): m.n[i] = normal
	if distant: return
	for j in 3:
		var axis := d*1.02+side*(j-1)*0.79+Vector3.UP*cos(j*2.47+p.y)*0.36
		m.sprig(p.lerp(stem,0.61),axis,(side+d*(1-j))*0.47,tint,normal)
