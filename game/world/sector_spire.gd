## A mineral chimney built from overlapping, wind-swept lobes. Each ring
## shares vertices with the next. Buds grow from the actual folded skin.
extends RefCounted
var v := PackedVector3Array()
var n := PackedVector3Array()
var marks := PackedVector2Array()
var grain := PackedVector2Array()
var indices := PackedInt32Array()
var hull := PackedVector3Array()
var rng := RandomNumberGenerator.new()
var large := false
var world: World

var proxy
var sockets := PackedVector4Array()
var profiles: Array[PackedVector4Array] = []
var buds: Array[Dictionary] = []

const TRUNK := 80
const SHOOT := 32
const SCALE_BUD := 24

static func form(kind: String, style: int) -> ArrayMesh:
	var art = _start(kind,style)
	art._grow(kind,style)
	return art._done()

## A chimney in several sittings, for World.finish().
static func spire(w: World, style: int) -> ArrayMesh:
	var art = _start("spire",style)
	art.world = w
	await art._grow("spire",style)
	return art._done()

static func _start(kind: String, style: int):
	var art = new()
	art.rng.seed = 1073 + 521*style + 139*kind.length()
	art.large = kind=="spire"
	if art.large: art.proxy = new()
	return art

func _done() -> ArrayMesh:
	var m := _mesh()
	if large:
		m.set_meta("hull",hull)
		m.set_meta("distant",proxy._mesh())
	return m

func _mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_TEX_UV2] = grain
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m

func _grow(kind: String, style: int) -> void:
	var scale := 1.0
	var height := 5.4
	var boughs := 8
	var flares := 4
	var tip := Vector3(0.58,0,0.11)
	match kind:
		"spire":
			height = [5.25,4.22,6.52,3.64,5.74,6.0][style]
			tip.x = [0.52,0.86,0.34,0.05,0.79,0.18][style]
			tip.z = 0.37*cos(2.7*style+1.0)
		"dead":
			height = 4.2+0.52*style
			scale = 0.62
			tip.x = 0.47
			boughs = 2
			flares = 3
		"shroom":
			height = 1.93+0.19*style
			scale = 0.56
			tip.x = 0.35
			boughs = 2
			flares = 3
		"bud":
			height = 1.31
			scale = 0.95
			tip.x = 0.36
			boughs = 3
			flares = 4
		"rock":
			height = 1.3+0.23*style
			scale = 1.14
			tip.x = 0.21
			boughs = 3
			flares = 0
	var dark := kind=="rock"
	var origin := Vector3.DOWN*scale*0.69
	if large:
		await _spire(style,origin,tip,height)
		return
	var fruit := 0 if dark else (6 if kind=="bud" else 1)
	_lobe(origin,tip,height+0.69*scale,scale*0.81,0.06 if dark else 0.73,fruit,flares,true)
	var a := rng.randf_range(0.0,TAU)
	# Deep vertical clefts, asymmetrical buttresses and broken peaks.
	for i in boughs:
		a += rng.randf_range(2.03,2.69)
		var axis := Vector3(cos(a),0,sin(a))
		var t := (0.74 if style%3!=0 else 0.91) if i==0 else (0.48 if i==1 else rng.randf_range(0.12,0.41))
		var p := origin+axis*scale*rng.randf_range(0.42,0.82)
		var reach := scale*rng.randf_range(0.18,0.50)
		var r := scale*rng.randf_range(0.25,0.43)
		var hue := rng.randf_range(0.42,0.83) if not dark else rng.randf_range(0.04,0.24)
		var crown := 0 if dark else 1
		_lobe(p,tip*t+axis*reach,height*t+0.76*scale,r,hue,0,crown,false)

# The inner ribs carry fruit. Long and short outer forks leave one open
# face, with a second generation of fleshy buds growing around each joint.
func _spire(style: int, origin: Vector3, tip: Vector3, height: float) -> void:
	var front: float = [2.34,2.81,1.57,4.87,1.18,5.41][style]
	var hand := -1.0 if style in [1,2,4] else 1.0
	_lobe(origin,tip,height-origin.y,0.81,0.69,0,3+style%3,true)
	var reach: float = [0.64,0.47,0.86,0.68,0.58,0.89][style]
	var forks := [1.63,-1.42,2.91,-2.26,0.89,-0.77,2.16,-0.27]
	var lengths := [reach,0.41,0.53,0.25,0.239,0.146,0.17,0.078]
	for i in forks.size():
		if world: await world.breathe()
		var a: float = front+hand*forks[i]+rng.randf_range(-0.16,0.16)
		var axis := Vector3(cos(a),0,sin(a))
		var t: float = lengths[i]*rng.randf_range(0.8,1.14)
		var r := rng.randf_range(0.32,0.436) if i<5 else rng.randf_range(0.2,0.32)
		var base := origin+axis*(0.57 if i<4 else 0.76)
		var lean := tip*t+axis*rng.randf_range(0.24,0.46)+axis.cross(Vector3.UP)*hand*0.14
		var h := height*t-origin.y
		var start := v.size()
		_lobe(base,lean,h,r,rng.randf_range(0.39,0.74),0,rng.randi_range(1,3),false)
		var facing := a+0.63*wrapf(front-a,-PI,PI)
		_raceme(start,SHOOT,facing,0.55 if i<5 else 0.71,h,r*0.219,3 if i<5 else 2,i%4==1)
		# A shorter string follows the fork around to its outer face.
		if i<4:
			_raceme(start,SHOOT,a-0.87,0.69,h,r*0.172,2,false)
			_sprout(start,SHOOT,a,0.55,r*0.55,3.07,0.52,hand,2)
	# Nested fans at three scales. Angles here are in the local, untwisted
	# frame. Each root is picked from the finished mesh including its bend.
	for i in 6:
		if world: await world.breathe()
		var theta := front+hand*(1.03+2.39996*i)
		var level: float = [0.48,0.73,0.32,0.62,0.26,0.7][i]
		var size := rng.randf_range(0.185,0.265)
		_sprout(0,TRUNK,theta,level,size,3.54,0.43,hand,2 if i%2==0 else 0)
		_sprout(0,TRUNK,theta+0.36*hand,level-0.036,size*0.75,2.86,0.63,-hand,1)
		if i%2==0:
			_sprout(0,TRUNK,theta-0.21*hand,level+0.076,size*0.56,2.4,0.73,-hand,1)
	for i in 8:
		if world: await world.breathe()
		var a := front+TAU*i/8.0+rng.randf_range(-0.23,0.23)
		var axis := Vector3(cos(a),0,sin(a))
		var r := rng.randf_range(0.142,0.239)
		var base := axis*0.81-Vector3.UP*(r*1.65)
		var start := v.size()
		var h := r*rng.randf_range(2.9,4.76)
		_lobe(base,r*(axis*1.91+axis.cross(Vector3.UP)*hand*0.6),h,r,0.74,0,2,false,true)
		_raceme(start,SCALE_BUD,a,0.57,h,r*0.288,2,i%3==0)
	var h := height-origin.y
	# Offset the two sides of the open seam so the larger sacs sit in
	# scalloped pairs instead of continuing into a single vertical row.
	if style==0 or style==4:
		_socket(0,TRUNK,front+hand*0.35,0.316,0.121,0.94)
		_socket(0,TRUNK,front+hand*0.157,0.357,0.079,0.89)
		_socket(0,TRUNK,front+hand*0.39,0.424,0.111,0.99)
		_socket(0,TRUNK,front+hand*0.50,0.465,0.067,0.92)
	_raceme(0,TRUNK,front+hand*0.076,0.253,h,0.133,3,false)
	_raceme(0,TRUNK,front-hand*0.37,0.367,h,0.128,3,false)
	_raceme(0,TRUNK,front-hand*0.46,0.255,h,0.074,3,true)
	for i in 7:
		_raceme(0,TRUNK,front+0.93*i+0.29*cos(2.6*i+style),0.608 if i%2==0 else 0.455,h,
				rng.randf_range(0.089,0.131),3 if i%3==0 else 4,i==5)
	# Check all the shoulders before committing to a socket. Main racemes
	# have priority over the smaller ones on the surrounding growth.
	for tier in [true,false]:
		for bud in buds:
			if bud.main==tier and _exposed(bud):
				var p: Vector3 = bud.p
				sockets.append(Vector4(p.x,p.y,p.z,bud.r))
				_pearl(p,bud.normal,bud.r,bud.tone,bud.r>0.085)

# Landmark lobes have as many rings as sides at every scale.
func _anchor(start: int, sides: int, theta: float, level: float) -> int:
	var row := start+clampi(roundi(level*sides),1,sides-2)*sides
	var axis := Vector3(cos(theta),0,sin(theta))
	var centre := 0.5*(v[row]+v[row+sides/2])
	var at := row
	var best := -2.0
	for k in sides:
		var score := (v[row+k]-centre).normalized().dot(axis)
		if score>best:
			best = score
			at = row+k
	return at

func _sprout(parent: int, sides: int, theta: float, level: float, r: float, ratio: float, hue: float, hand: float, spikes: int) -> void:
	var at := _anchor(parent,sides,theta,level)
	var side := Vector3(cos(theta),0,sin(theta))
	var out := ((side+n[at])*Vector3(1,0,1)).normalized()
	var p := v[at]-out*r*0.76
	var lean := r*(out*1.39+hand*out.cross(Vector3.UP)*0.68)
	var start := v.size()
	ratio *= 1.24
	_lobe(p,lean,r*ratio,r,0.69 if spikes>1 else hue,0,spikes,false,true)
	if spikes>1:
		_raceme(start,SCALE_BUD,theta+0.32,0.46,r*ratio,r*0.247,2,hue<0.46)
	# Swept bracts overlap the seam where a side shoot meets the trunk.
	if spikes!=1:
		var foot := _anchor(start,SCALE_BUD,theta+0.61*hand,0.32)
		var face := (out+out.cross(Vector3.UP)*0.66*hand).normalized()
		_leaf(v[foot]-n[foot]*r*0.34+Vector3.UP*r*0.18,face,r*1.39,theta,1.59)

func _raceme(start: int, sides: int, theta: float, level: float, h: float, r: float, count: int, violet: bool) -> void:
	var sizes := [1.0,0.72,0.48,0.59]
	var sweep := rng.randf_range(-0.41,0.41)
	for i in count:
		if level>0.864: break
		var radius: float = r*sizes[i]*rng.randf_range(0.9,1.13)
		var a := theta+sweep*sin(1.05*i)+(0.133 if start==0 else 0.053)*cos(i*PI)
		var tone := rng.randf_range(0.03,0.29) if violet else rng.randf_range(0.86,1.0)
		# Leave parts of the silhouette bare. A few basal shoots carry
		# young violet fruit, others stay entirely vegetative.
		var bearing := start==0 or (sin(theta*2.0+profiles.size()*1.8)>-0.41 and (i<2 or violet))
		if bearing:
			_socket(start,sides,a,level,radius,tone)
		level += 2.18*radius/h

func _socket(start: int, sides: int, a: float, level: float, radius: float, tone: float) -> void:
	var at := _anchor(start,sides,a,level)
	var normal := n[at].lerp(Vector3(cos(a),0,sin(a)),0.21).normalized()
	var p := v[at]-normal*radius*0.079
	buds.append({"p":p,"normal":normal,"tone":tone,"r":radius,"main":start==0,
			"owner":0 if start==0 else profiles.size()-1})

func _exposed(bud: Dictionary) -> bool:
	var p: Vector3 = bud.p
	var r: float = bud.r
	if p.y<0.32*r: return false
	for q in sockets:
		if p.distance_squared_to(Vector3(q.x,q.y,q.z)) < pow(1.148*(q.w+r),2): return false
	var test: Vector3 = p+bud.normal*r*0.42
	for i in profiles.size():
		if i==bud.owner: continue
		var rows := profiles[i]
		if test.y<rows[0].y or test.y>rows[-1].y+r*0.35: continue
		var row := clampi(roundi((test.y-rows[0].y)/(rows[-1].y-rows[0].y)*(rows.size()-1)),0,rows.size()-2)
		var c := rows[row]
		if Vector2(test.x-c.x,test.z-c.z).length() < c.w+r*0.52: return false
	return true

# Each patch has a periodic circular seam. Decimate the same rings for
# distance so the petals, fruit sockets and stalks keep their exact anchors.
func _connect(start: int, sides: int, rings: int) -> void:
	var dst := indices.size()
	indices.resize(dst+6*rings*sides)
	for j in rings:
		var offset := start+j*sides
		for k in sides:
			var a := offset+k
			var b := offset+(k+1)%sides
			indices[dst] = a
			indices[dst+1] = b
			indices[dst+2] = a+sides
			indices[dst+3] = b
			indices[dst+4] = b+sides
			indices[dst+5] = a+sides
			dst += 6

func _patch(start: int, sides: int, rings: int, step: int, shoulder := -1) -> void:
	_connect(start,sides,rings)
	grain.resize(v.size())
	if not large or step==0: return
	var first: int = proxy.v.size()
	var rows := 0
	for j in range(rings+1):
		if j%step!=0 and j!=shoulder: continue
		rows += 1
		for k in range(0,sides,step):
			var i := start+j*sides+k
			proxy.v.append(v[i])
			proxy.n.append(n[i])
			proxy.marks.append(marks[i])
			proxy.grain.append(grain[i])
	proxy._connect(first,sides/step,rows-1)

# The trunk is fluted like a succulent. The long ribs lean together and
# turn out at the shoulder. A shallow dome closes the tip of each lobe.
func _lobe(base: Vector3, lean: Vector3, height: float, r: float, hue: float, fruit: int, horns: int, trunk: bool, small := false) -> void:
	var seed := rng.randf()*TAU
	var bend := Vector3(sin(seed),0.0,cos(seed))*r
	var sides := (TRUNK if trunk else (SCALE_BUD if small else SHOOT)) if large else (20 if trunk else 12)
	var rings := sides if large else (18 if trunk else 10)
	var profile := PackedVector4Array()
	var start := v.size()
	var dome := clampf((0.86+0.29*cos(seed))*r/height,0.088,0.41) if large else clampf(1.30*r/height,0.115,0.41)
	for j in range(rings+1):
		var t := float(j)/rings
		var cap := maxf(0.0,(t-1.0+dome)/dome)
		var rise := t+dome*(sin(PI*0.5*cap)-cap)
		var centre := base+Vector3.UP*rise*height+lean*rise*(0.5+0.5*rise)
		centre += bend*(sin(rise*5.2)*0.18+0.061*sin(10.1*rise+seed))
		var neck := 1.0-0.34*rise+0.112*sin(seed+9.6*rise)+0.039*sin(19.8*rise)
		if not trunk: neck *= 0.58+0.58*sin(rise*2.72)
		if large:
			# A second shoulder and a pinched waist, strongest on the tall stems.
			# Short scales first curl away from their host, then turn to the light.
			if small:
				centre += lean*0.19*sin(PI*rise)
				neck = 0.48+0.52*sin(3.05*rise)+0.066*sin(7.4*rise+seed)
			else:
				centre += bend*(0.095*sin(11.0*rise)+0.061*sin(16.1*rise+seed))
				neck += 0.071*sin(21.2*rise+seed)+0.035*sin(31.4*rise)
		neck *= cos(PI*0.5*cap)
		if large: profile.append(Vector4(centre.x,centre.y,centre.z,r*neck))
		var twist := 0.57*rise+sin(7.3*rise+seed)*0.129
		for k in sides:
			var a := TAU*k/sides+twist
			var out := Vector3(cos(a),0,sin(a))
			var w := a*5.0+1.6*rise+0.67*sin(a*2.0+seed+6.7*rise)
			var rib := sin(w)
			var wave := 0.09*rib+0.035*sin(a*8.0-seed-rise*4.6)+0.032*sin(3.0*a+1.24*rise)
			var ledge := 0.073*sin(12.0*rise+3.0*a+seed)+0.017*sin(24*rise+sin(5.0*a))
			if large:
				var fold := sin(3.0*a+seed-18.9*rise+0.95*sin(4.0*a+5.2*rise))
				ledge += (0.092*fold+0.034*sin(7.0*a+16.7*rise))*(0.28 if small else 1.0)
				wave += 0.058*sin(2.0*a-3.6*rise+seed)
			if small:
				wave *= 0.77
				ledge *= 0.51
			var p := centre+out*(r*neck*(1.0+wave+ledge))
			p.y += r*neck*(0.074*sin(a*3.0+rise*7.0)+0.088*sin(a+seed))
			if large: p.y += r*neck*0.078*sin(2.0*a-4.9*rise+seed)
			v.append(p)
			if large and ((trunk and j%8==0 and k%8==0) or
					(not trunk and not small and j in [6,12] and k%8==0 and p.y<0.9)):
				hull.append(p)
			n.append(out)
			var growth := 0.105*rib+0.117*sin(a*2.0+seed+2.0*rise)+0.055*sin(3.0*a-5.3*rise+seed)
			marks.append(Vector2(clampf(hue+growth,0.0,1.0),rise))
			# Encode the orientation on the unit circle. Unlike a linear U
			# coordinate, this also interpolates across the closing triangle.
			grain.append(Vector2.from_angle(a+0.31*seed-0.45*rise)*(0.49 if small else 1.0))
	if large: profiles.append(profile)
	# The normal follows the swept profile, with skylight carried around
	# the fine ridges. Sample from both sides of the circular seam.
	for j in rings:
		for k in sides:
			var at := start+j*sides
			var i := at+k
			var across := v[at+(k+1)%sides]-v[at+(k+sides-1)%sides]
			var up := v[i+sides]-v[i-sides if j>0 else i]
			var face := up.cross(across).normalized()
			var weight := 0.29*(1.0-smoothstep(1.0-dome,1.0,float(j)/rings))
			n[i] = face.lerp(n[i],weight).normalized()
	for k in sides: n[start+rings*sides+k] = Vector3.UP
	# Keep the shoulder row and the column of each emerging thorn in
	# both meshes, even when the dome is shorter than one distant step.
	var ring := roundi(rings*(1.0-dome*0.46))
	var stride := 2 if trunk else 4
	_patch(start,sides,rings,stride,ring if horns else -1)
	if large and not small:
		# Thin folded leaves rise in pairs around the root. Share the local
		# frame of the attachment point and vary the spacing on each rib.
		var count := 6 if trunk else 2
		for i in count:
			var phase := seed+2.4*i
			var angle := TAU*i/count+0.29*sin(phase)
			var foot := clampf((-base.y+0.14*r)/height,0.03,0.72)
			var at := start+roundi(foot*rings)*sides+posmod(roundi(angle/TAU*sides),sides)
			var facing := (n[at]*Vector3(1,0,1)).normalized()
			_leaf(v[at]-facing*r*0.17,facing,r*1.11,phase)
	for k in horns:
		var column := int(sides*(k+rng.randf_range(0.15,0.86))/horns)
		if large: column = posmod(roundi(float(column)/stride)*stride,sides)
		var at := start+ring*sides+column
		var flare := (v[at]-v[start+rings*sides])*Vector3(1,0,1)
		var h := r*rng.randf_range(0.91,1.59)
		var width := r*rng.randf_range(0.064,0.109)
		if large:
			h *= 1.28 if k==0 else 0.85
			if small:
				h *= 1.28
				width *= 1.12
		var anchor := v[at]-n[at]*1.17*width
		_tendril(anchor,flare.normalized(),h,width)
	# Each string follows a rib. Seat fruit on a smooth patch and reject
	# overlapping sockets rather than letting two silhouettes cut each other.
	if large or fruit==0: return
	var col := rng.randf()
	var level := 0.0
	for i in fruit:
		if i%3==0:
			col = fposmod(col+0.38+rng.randf_range(0.0,0.073),1.0)
			level = rng.randf_range(0.29,0.73)
		else:
			col = fposmod(col+rng.randf_range(-0.042,0.042),1.0)
			level += clampf(0.34*r/height,0.041,0.136)
		var at := start+roundi(minf(level,0.89)*rings)*sides+roundi(col*sides)%sides
		var radius := r*rng.randf_range(0.101,0.173)*1.37
		var p := v[at]+n[at]*radius*0.28
		var clear := true
		for q in sockets:
			if p.distance_to(Vector3(q.x,q.y,q.z)) < 1.05*(q.w+radius):
				clear = false
				break
		if not clear: continue
		sockets.append(Vector4(p.x,p.y,p.z,radius))
		_pearl(p,n[at],radius,1.0,false)

func _leaf(p: Vector3, out: Vector3, r: float, phase: float, length_factor := 1.0) -> void:
	var across := out.cross(Vector3.UP)
	var start := v.size()
	var h := length_factor*(0.78+0.32*cos(phase))
	for j in 17:
		var t := j/16.0
		var centre := p+r*(Vector3.UP*(h*t-0.14)+out*(0.55*t+0.22*sin(PI*t)))
		centre += across*(r*t*t*0.28*sin(phase))
		var width := r*(0.347+0.087*sin(phase))*pow(sin(0.06+3.0815*t),0.72)*(1.0-t*0.63)
		if j==16: width = 0.0
		for k in 12:
			var a := TAU*k/12.0
			var x := sin(a)
			var depth := cos(a)*0.20+0.15*(1.0-absf(x))-0.34*x*x
			v.append(centre+width*(x*across+depth*out))
			var slope := 0.55+0.69*cos(PI*t)
			n.append(((out*h-Vector3.UP*slope)*cos(a)+0.70*across*x).normalized())
			marks.append(Vector2(8.0+x,t))
	_patch(start,12,16,2)

func _tendril(p: Vector3, side: Vector3, h: float, r: float) -> void:
	var curve := side.cross(Vector3.UP)*rng.randf_range(-0.26,0.26)
	var sides := 12 if large else 8
	var rings := 12 if large else 8
	var start := v.size()
	var colour := rng.randf_range(0.24,1.0)
	for j in range(rings+1):
		var t := float(j)/rings
		var reach := 0.47*t+0.099*sin(5.4*t)
		var q := p+h*(Vector3.UP*t+side*reach+curve*t*t)
		var along := (Vector3.UP+side*(0.47+0.535*cos(5.4*t))+2.0*t*curve).normalized()
		var across := along.cross(side).normalized()
		var front := across.cross(along)
		for k in sides:
			var a := k*TAU/sides
			var out := front*cos(a)-across*sin(a)
			v.append(q+r*out*(1.0-t)*(1.0-0.15*t))
			n.append((out+0.082*along).normalized())
			marks.append(Vector2(2.0+colour,t))
	_patch(start,sides,rings,3)

func _fruit_bulge(a: float, height: float) -> float:
	return 1.0+0.033*sin(3.0*a+0.9*height)+0.044*sin(a)

func _pearl(p: Vector3, normal: Vector3, r: float, vitality: float, hero: bool) -> void:
	var axis := Vector3.UP.cross(normal).normalized()
	var down := axis.cross(normal)
	var start := v.size()
	var sides := (32 if hero else 18) if large else 14
	var rings := (16 if hero else 12) if large else 8
	for j in range(rings+1):
		var t := float(j)/rings
		var polar := lerpf(-1.32,PI*0.5,t)
		var mouth := cos(polar)
		var height := sin(polar)
		for k in sides:
			var a := k*TAU/sides
			var edge := axis*cos(a)+down*sin(a)
			var bulge := _fruit_bulge(a,height)
			v.append(p+r*(normal*0.87*height+edge*(mouth*bulge)))
			n.append((normal*(height/0.87)+edge*mouth).normalized())
			marks.append(Vector2(4.0+vitality,t))
			grain.append(Vector2.from_angle(a)*mouth)
	_patch(start,sides,rings,4 if hero else 3)
	if not large: return
	# The collar flares from beneath the skin, then folds inward over the
	# lower edge of the sac. Three unequal lips leave its sunward face open.
	start = v.size()
	sides = 32 if hero else 18
	for j in 9:
		var t := j/8.0
		var turn := t*2.7-1.13
		for k in sides:
			var a := k*TAU/sides
			var edge := axis*cos(a)+down*sin(a)
			var lip := 0.48+0.28*sin(a)+0.19*sin(3.0*a-PI)+0.05*sin(2.0*a)
			var depth := -0.57+0.59*t+lip*0.356*t*t
			var polar := depth/0.87
			var fruit_width := sqrt(1.0-polar*polar)*_fruit_bulge(a,polar)
			var width := lerpf(0.78+0.307*cos(turn)+lip*0.092,fruit_width-0.052,smoothstep(0.66,1.0,t))
			v.append(p+r*(edge*width+normal*depth))
			n.append((edge*cos(turn*0.73)+normal*0.87*sin(turn)).normalized())
			marks.append(Vector2(5.72+0.58*lip,t))
	_patch(start,sides,8,4 if hero else 0)
