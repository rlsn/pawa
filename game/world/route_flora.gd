## Roadside plants share the same anchors at both viewing distances.
## No world RNG is consumed when building a skin or swapping a proxy.
const UP := Vector3.UP
const WOOD := Color("886448")
const OLIVE := Color("667349")
const THATCH := Color("b58b54")
const ROOT := Color("61483a")
const SHADE := Color("344a44")
const SAGE := Color("849070")
const STRAW_LIGHT := Color("e0b872")
# The understory material cools and darkens ground level. The lit result
# here should meet the grey olive litter under the rosettes.
const LITTER := Color("796242")

static func mesh(kind: String, variant: int) -> ArrayMesh:
	var m := SpringArt.Crown.new()
	match kind:
		"dragon", "saguaro":
			var far := Mk.new()
			var end := 63.0 if kind=="dragon" else 45.0
			if kind=="dragon":
				_dragon(m,variant,false)
				_dragon(far,variant,true)
			else:
				_saguaro(m,variant,false)
				_saguaro(far,variant,true)
			var split := m.v.size()
			m.v.append_array(far.v)
			m.n.append_array(far.n)
			m.c.append_array(far.c)
			var plant := SpringArt._surface(m,split,end)
			plant.set_meta("proxy",far.mesh())
			plant.set_meta("blend_end",end)
			return plant
		"pear": _pear(m,variant)
		"yucca": _yucca(m,variant)
		"sage": _sage(m,variant)
		"runner": _runner(m,variant)
		"thorn": _thorn(m)
		"straw": _straw(m,variant)
		"bunch": _bunch(m)
		"mane": _mane(m)
		"brush": _brush(m)
		"gold": _gold(m)
		"offshoot": _offshoot(m)
		"ocotillo": _ocotillo(m)
		"barrel": _barrel(m)
	return SpringArt._surface(m)

static func _ray(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

# A rib keeps its colour and direction all the way around the crook.
# The same sweep without fluting forms continuous forks beneath the canopy.
static func _stem(m: Mk, path: Array[Vector3], radii: Array[float], sides: int, tint: Color, ribs := false, bark := false) -> void:
	var prev := PackedVector3Array()
	var last := path.size()-1
	var exposed := clampf(path[last].y,0.45,1.48)
	for j in path.size():
		var p := path[j]
		var axis := path[maxi(0,j-1)].direction_to(path[mini(last,j+1)])
		var frame := Basis(Quaternion(UP,axis))
		var ring := PackedVector3Array()
		for i in sides:
			var a := i*TAU/sides
			var r := radii[j]*(0.883 if ribs and i%2 else 1.0)
			if bark:
				r *= 1.0+0.081*sin(4.0*a+j*0.58)+0.035*sin(j*2.3+i)
				a += 0.074*sin(j*1.43)
			ring.append(p+frame*_ray(a)*r)
		if j:
			for i in sides:
				var col := tint.darkened(0.058+0.041*sin(4.7*i))
				var first := m.v.size()
				m.tri(prev[i-1],prev[i],ring[i],col)
				if radii[j]>0: m.tri(prev[i-1],ring[i],ring[i-1],col)
				for k in range(first,m.v.size()):
					var lift := smoothstep(-0.15,exposed,m.v[k].y)
					var c := ROOT.darkened(0.105).lerp(col,lift)
					if ribs:
						# Both triangles must share the same crest and valley.
						var ridge := i%2 if k-first in [1,2,4] else (i+1)%2
						var top := path[last].y
						var tip := smoothstep(top*0.63,top,m.v[k].y)
						c = Color("554f3a").lerp(col,smoothstep(-0.12,minf(0.92,top*0.52),m.v[k].y))
						c = c.lerp(SHADE,0.34) if ridge else c.lerp(Color("b4ad67"),0.128+0.209*tip)
						var root := path[j-1] if k-first in [0,1,3] else p
						m.n[k] = (m.n[k]*0.23+root.direction_to(m.v[k])+UP*(0.118+tip*0.16)).normalized()
					elif bark or radii[0]>0.083:
						# Keep the original woody facets but soften their joins.
						# Light wraps a little farther onto the shaded forks.
						var pivot := path[j-1] if k-first in [0,1,3] else p
						m.n[k] = (m.n[k]+pivot.direction_to(m.v[k])*0.68+UP*0.155).normalized()
						if bark: c = c.lerp(Color("bda783"),(0.13+0.08*sin(i*2.4+j*1.7))*lift)
					m.c[k] = c
				if bark and j<last and (i+2*j)%3!=0:
					# A broken line of old leaf scars follows the actual bark
					# face, including its changing slant on the flared foot.
					var t := 0.44+0.27*sin(i*1.79+j*3.18)
					var out := (ring[i]-prev[i-1]).cross(prev[i]-prev[i-1]).normalized()
					var a := prev[i-1].lerp(ring[i-1],t)+out*0.005
					var b := prev[i].lerp(ring[i],t+0.12*cos(i*3.1))+out*0.005
					var lip := a.lerp(b,0.43)+out*0.017-axis*0.031
					m.tri(a,lip,b,col.lerp(ROOT,0.48))
					m.tri(a,lip-axis*0.021,b,col.lerp(Color("c0a080"),0.42))
					for k in range(m.v.size()-6,m.v.size()): m.n[k] = out
				if ribs and i%2==0:
					# Pale areoles on the ridges follow the taper and bend.
					var count := floori(prev[i].distance_to(ring[i])/0.223)
					var across := frame*_ray(i*TAU/sides+PI*0.5)*0.015
					for k in count:
						var t := (k+0.5+0.21*sin(i*4.3))/count
						var point := prev[i].lerp(ring[i],t)
						var out := path[j-1].lerp(p,t).direction_to(point)
						var foot := point+out*0.005
						m.tri(foot-across,foot+across,point+out*0.026+axis*0.03,Color("c5a967"))
		prev = ring

static func _flower(m: Mk, p: Vector3, r: float, phase: float) -> void:
	for i in 6:
		var d := _ray(i*TAU/6.0+phase)
		var wing := d.cross(UP)*0.35*r
		var tip := p+(d+UP*(0.58+0.17*sin(i*2.6)))*r
		var mid := p.lerp(tip,0.61)
		m.quad(p,mid-wing,tip,mid+wing,Color("f2d9a8"))
		m.quad(p,mid+wing,tip,mid-wing,Color("cd9f65"))
	m.ball(p+UP*r*0.42,Vector3.ONE*r*0.39,Color("a26429"),5,2)

static func _buds(m: Mk, head: Vector3, r: float, phase: float, bloom: bool) -> void:
	for i in 7:
		var d := _ray(i*2.4+phase)
		var p := head+d*r*(0.34+0.17*sin(i*2.3))-UP*r*0.11
		var h := r*(0.27+0.14*sin(phase+2.64*i))
		var q := p+d*r*0.14+UP*h
		_stem(m,[p-UP*r*0.13,p.lerp(q,0.69),q],[r*0.064,r*0.131,0.0],4,Color("baaa64"))
		if i==2 and bloom: _flower(m,q-UP*r*0.10,r*0.38,phase)

# Old flower-bearing columns split at different heights. The arms
# initially grow out sideways, then turn upwards toward the light.
static func _saguaro(m: Mk, v: int, far: bool) -> void:
	var young := v==3
	var tint := Color("365345").lerp(Color("656834"),0.43+0.41*cos(v*3.9))
	var height := 2.54 if young else 4.26+0.22*cos(v*3.78)
	var head := Vector3(0.123*sin(v*3.8),height,0.091)
	var root := -UP*(0.31 if young else 0.54)
	var r := 0.198 if young else 0.326
	var lean := _ray(2.7*v)*r*0.247
	var waist := UP*height*0.37+lean
	if far:
		_stem(m,[root,waist,head-UP*r,head],[r*0.86,r,r*0.82,0.0],8,tint)
	else:
		_stem(m,[root,UP*0.26,waist,head-UP*r*2.96,head-UP*r,head-UP*r*0.39,head-UP*r*0.11,head],
				[r*0.78,r*0.82,r*1.035,r*0.96,r*0.88,r*0.69,r*0.398,0.0],20 if young else 28,tint,true)
		_buds(m,head,r,v*1.9,v==1)
	if young: return
	var angles := [0.13,3.15,1.39] if v==0 else [0.92,3.20,5.12,2.13] if v==1 else [1.78,4.93]
	var rises := [1.84,1.28,0.68] if v==0 else [1.71,2.09,1.37,0.97] if v==1 else [1.52,0.99]
	for i in angles.size():
		var d := _ray(angles[i])
		var foot := UP*(1.11+0.354*i+0.21*sin(1.9*i+v))+lean*0.65
		var reach := 0.728+0.098*cos(i*1.76+v)
		var h: float = rises[i]
		var elbow := foot+d*reach+UP*h*0.38
		var top := foot+d*(reach+0.087+0.124*cos(v+i*1.7))+UP*h+d.cross(UP)*0.101*sin(i*2.73+v)
		var color := tint.lerp(Color("698054"),i*0.065)
		var width := clampf(0.123+h*0.047,0.152,0.222)
		if far:
			_stem(m,[foot,elbow,top-UP*0.14,top],[width*0.78,width,width*0.86,0.0],6,color)
		else:
			var knee := foot+d*(reach*0.56)+UP*h*0.072
			var bend := knee.lerp(elbow,0.49)+d*0.049-UP*0.043
			var crown := top-UP*width
			_stem(m,[foot,knee,bend,elbow,elbow.lerp(crown,0.54)+d*0.03,crown,top-UP*width*0.37,top-UP*width*0.11,top],
					[width*0.68,width*0.79,width*0.89,width,width*1.04,width*0.98,width*0.77,width*0.43,0.0],20,color,true)
			if i%2==0: _buds(m,top,width,0.84*i+v,i==0 and v==2)

# Interlocking heads form a broad roof from a distance. At eye level
# the shaded lower skirts give way to finer, upturned golden blades.
static func _rosette(m: Mk, p: Vector3, radius: float, phase: float, far: bool) -> void:
	# Light changes across an entire lobe before varying between leaves.
	# Keep the shaded lower canopy cool and the upper rosettes olive.
	var exposure := smoothstep(3.54,5.12,p.y) if p.y>2.0 else smoothstep(0.84,1.57,p.y)
	var hue := Color("36584a").lerp(Color("687438"),0.27+0.37*exposure+0.21*cos(phase))
	var crown := hue.lerp(Color("a5a858"),0.23+0.18*exposure)
	var root := p-UP*0.107*radius
	var first := m.v.size()
	var heart := p+UP*0.172*radius
	var core := Vector3(0.70,0.35,0.67) if far else Vector3(0.56,0.285,0.54)
	m.ball(heart,core*radius,hue,6 if far else 7,3,0.075)
	for k in range(first,m.v.size()):
		var off := (m.v[k]-heart)/radius
		var sky := smoothstep(-0.26,0.29,off.y)
		m.n[k] = (off+UP*0.66).normalized()
		var col := SHADE.lerp(crown,sky)
		m.c[k] = Color(col,0.93-0.071*sky)
	# Leaves leave the crown in little fans. Each lower fan shares a
	# rounded shoulder, but its tips turn down at different distances.
	var blades := 6 if far else 16 if radius<0.88 else 32
	for j in blades:
		var fan := j if far else j/2
		var split := 0.0 if far else (j%2-0.5)
		var a := phase+2.4*fan+0.128*sin(fan*1.84+phase)+split*0.217
		var d := _ray(a)
		var t := (j+0.4)/blades
		var side := d.cross(UP)
		var lift := -0.247+1.292*t-0.357*t*t+0.068*sin(3.1*a)+0.077*split
		var reach := 0.942-0.587*t*t+0.078*cos(5.4*a)-0.108*split
		var bend := p+(d*reach*0.48+UP*(0.245+lift*0.36))*radius
		var tip := p+(d*reach+UP*lift+side*0.098*sin(2.38*a))*radius
		var twist := 0.45*sin(a*1.89+phase)
		var wing := (side+UP*twist)*(0.188 if far else 0.067+0.013*cos(j*2.82))*radius
		first = m.v.size()
		var warm := clampf(0.74*t+0.104*exposure+0.14*cos(fan*4.28+phase),0.0,1.0)
		var tint := hue.lerp(crown,warm)
		var low := Color(SHADE.lerp(hue,0.21),0.94)
		var mid := Color(tint,0.88)
		var sun := Color(tint.lerp(Color("dbca72"),0.078+0.36*warm),0.78)
		var edge := mid.lerp(sun,0.47)
		var curved := not far and t<0.53
		var shoulder := bend.lerp(tip,0.56)+UP*(0.086-0.046*t)*radius
		var rim := wing*0.644-UP*twist*0.021*radius
		for sign_side: float in [-1.0,1.0]:
			var left := bend-wing*sign_side
			var right := bend+wing*sign_side
			m.tri(root,left,right,mid)
			m.c[-3] = low
			if curved:
				var end_l := shoulder-rim*sign_side
				var end_r := shoulder+rim*sign_side
				m.quad(left,end_l,end_r,right,mid)
				m.c[-5] = edge
				m.c[-4] = edge
				m.c[-2] = edge
				m.tri(end_l,tip,end_r,edge)
			else:
				m.tri(left,tip,right,mid)
			m.c[-2] = sun
		var normal := (UP*(lift+0.76)+d*0.525).normalized()
		for k in range(first,m.v.size()): m.n[k] = normal
		if far: continue
		if j%8==0:
			_blade(m,bend+wing*0.23,tip+side*0.114*radius+UP*0.088,wing*0.58,tint)
		# Drooping, dried leaf tips form a broken skirt beneath the new
		# growth, including the lower side visible from the road.
		if j%4==1:
			var elbow := p+(d*0.41-UP*0.056)*radius
			var end := p+(d*(0.71+0.087*cos(phase+j))-UP*(0.24+0.093*sin(j*1.87))+side*0.113)*radius
			var dry := hue.lerp(Color("9e7343"),0.32+0.13*cos(j*2.14))
			_ribbon(m,root,elbow,end,side*0.055*radius,dry,true)
		if j%4==2 and m is SpringArt.Crown:
			var spray := (d*(0.864-0.33*t)+UP*(0.228+0.509*t))*radius
			m.sprig(root,spray,(side+UP*0.42)*0.287*radius,tint,normal)
	if not far and radius>1.03 and sin(phase*6.12)>0.71:
		var d := _ray(phase)
		var end := p+d*radius*0.72+UP*radius*0.46
		_blade(m,root,end,d.cross(UP)*0.029,hue)
		for k in 5:
			var q := end+_ray(k*2.4)*0.057+UP*k*0.04
			m.ball(q,Vector3(0.067,0.081,0.058),Color("ecdc9a"),4,2)

# The oldest limbs leave at a low angle, turn upwards at their elbows,
# then split again at the rim. The roof is off-centre over the root.
static func _dragon(m: Mk, v: int, far: bool) -> void:
	var wind := _ray(0.82+v*2.19)
	var fork := UP*(2.38-0.20*v)+wind*(0.167+0.064*v)
	var apex := fork+UP*(2.56+0.092*v)+wind*(0.26+v*0.118)
	var base := -UP*0.62
	var bark := Color("a48164").lerp(Color("c5aa85"),0.18*v)
	var knee := UP*0.51-wind*0.085
	if far:
		_stem(m,[base,knee,fork,apex],[0.53,0.34,0.314,0.08],6,bark)
	else:
		var waist := knee.lerp(fork,0.42)-wind.cross(UP)*0.127
		var shoulder := waist.lerp(fork,0.68)
		var leader := fork.lerp(apex,0.53)+wind.cross(UP)*0.14
		_stem(m,[base,Vector3.ZERO,knee,waist,shoulder,fork,leader,apex],
				[0.58,0.47,0.34,0.296,0.313,0.371,0.172,0.065],11,bark,false,true)
		for i in 5:
			var d := _ray(i*1.257+0.31*cos(v+i*2.8))
			var foot := d*(0.56+0.11*cos(i+v))
			_stem(m,[knee+UP*0.18,foot*0.61+UP*0.21,foot-UP*0.32],[0.14,0.19,0.12],5,bark)
	_rosette(m,apex-UP*0.14 if far else apex,1.67 if far else 1.11,v,far)
	# The long and short limbs meet in separate groups at the lip. Keep
	# the same fork positions on the proxy, including the lee-side dip.
	var limbs := 7 if v==1 else 8
	for i in limbs:
		var a := i*TAU/limbs+v*0.57+0.161*cos(i*3.31+v)
		var d := _ray(a)
		var side := d.cross(UP)
		var lee := d.dot(wind)
		var lobe := sin(v+4.3*i)
		var reach := 2.84+0.265*lobe+0.21*lee
		var joint := fork+UP*(0.13+0.38*sin(i*2.19+v))
		var tip := apex+d*reach-UP*(0.82+0.17*lobe+0.195*lee+0.063*cos(i*2.27))
		var elbow := joint.lerp(tip,0.49)+side*(0.125+0.18*cos(a*2.3))-UP*(0.152+0.117*sin(i*1.76))
		var wrist := elbow.lerp(tip,0.64)-UP*(0.165+0.095*cos(3.9*i))-side*0.16
		if far:
			_stem(m,[joint,elbow,tip],[0.194,0.145,0.065],4,bark)
			_rosette(m,tip.lerp(apex,0.115),1.39,i*1.41+v,true)
			_rosette(m,tip.lerp(apex,0.52)-side*0.3+UP*0.052,1.24,i*3.2+v,true)
			continue
		var tone := bark.darkened(0.076+0.06*cos(i*2.8))
		_stem(m,[joint,elbow,wrist,tip],[0.198,0.153,0.098,0.062],7,tone)
		var inner := apex+d*(1.42+0.12*lobe)-side*0.37-UP*(0.198+0.129*sin(i*3.72))
		var spur := joint.lerp(elbow,0.66+0.18*sin(1.72*i))
		_stem(m,[spur,spur.lerp(inner,0.57)-side*0.19,inner],[0.123,0.089,0.051],6,bark)
		var split := tip+side*(1.09+0.18*cos(i*3.1))-d*(0.352+0.142*lobe)+UP*(0.17+0.13*sin(a))
		var branch := elbow.lerp(wrist,0.33+0.22*sin(1.46*i))
		_stem(m,[branch,branch.lerp(split,0.65)-UP*0.152,split],[0.092,0.071,0.044],5,tone)
		_rosette(m,tip,1.17+0.13*cos(a*2.4),i*1.41+v,false)
		_rosette(m,split,1.139+0.113*sin(i*2.43),i+v,false)
		_rosette(m,inner,1.23+0.103*cos(i*1.94+v),4.2*i+v,false)

# Low, multi-stemmed offshoots can still bend underfoot like the other
# shrubs. Keep the paths between the mature, destructible trees open.
static func _offshoot(m: Mk) -> void:
	var base := -UP*0.14
	var joint := Vector3(0.064,0.51,-0.025)
	_stem(m,[base,joint,UP*1.33],[0.16,0.102,0.046],7,WOOD)
	_rosette(m,UP*1.33,0.68,2.2,false)
	for i in 5:
		var d := _ray(i*1.257+0.146*sin(i*2.21))
		var elbow := joint+d*0.39+UP*0.23
		var tip := d*(0.68+0.124*cos(i*1.73))+UP*(1.08+0.117*sin(i*2.72))
		var spur := tip+d.cross(UP)*0.37-d*0.134+UP*0.07
		_stem(m,[joint,elbow,tip],[0.082,0.062,0.043],5,WOOD)
		_stem(m,[elbow,spur],[0.047,0.024],4,WOOD)
		_rosette(m,tip,0.56+0.06*sin(i),1.7*i,false)
		_rosette(m,spur,0.42,2.1*i,false)

# Double-sided pointed leaves use a common sky-facing normal to keep
# windblown tips from flickering between light and shade.
static func _blade(m: Mk, root: Vector3, tip: Vector3, wing: Vector3, tint: Color) -> void:
	var start := m.v.size()
	var normal := (root.direction_to(tip)+UP*0.93).normalized()
	var base := LITTER if root.y<0.0 else Color(tint.darkened(0.32),0.89)
	m.tri(root-wing,root+wing,tip,base)
	m.tri(root+wing,root-wing,tip,base)
	for k in range(start,start+6):
		m.n[k] = normal
		if k%3==2: m.c[k] = Color(tint.lerp(THATCH,0.18),0.75)

# A pad is broad across the shoulder and tapers to its joint. Neighbouring
# pads turn a little, exposing both the broad face and the narrow edge.
static func _pad(m: Mk, p: Vector3, tip: Vector3, angle: float, tint: Color) -> void:
	var centre := p.lerp(tip,0.53)
	var frame := Basis(Quaternion(UP,p.direction_to(tip)))*Basis(UP,angle)
	var length := p.distance_to(tip)*0.62
	var breadth := clampf(length*0.654,0.078,0.144)
	var face := frame.z*breadth*0.407
	var prev: Vector3
	for k in 9:
		var a := (k%8)*TAU/8.0
		var edge := centre+frame.x*breadth*(1.0+0.25*sin(a))*cos(a)+frame.y*length*sin(a)
		if k>0:
			var c := tint.lerp(Color("c4b46e"),0.14+0.105*sin(a-0.39))
			var start := m.v.size()
			m.tri(centre+face,edge,prev,c)
			m.tri(centre-face,prev,edge,c)
			# The waxy pads have a broad soft face and a narrow gold edge.
			for j in range(start,m.v.size()):
				var normal := frame.z if j-start<3 else -frame.z
				var off := (m.v[j]-centre)/length
				m.n[j] = (normal+off*0.77+UP*0.26).normalized()
				m.c[j] = tint.lerp(c,clampf(off.dot(frame.y)+0.42,0.0,1.0))
			if k in [1,3,5,8]:
				var tooth := centre.direction_to(edge)*0.021
				m.tri(edge-face*0.12,edge+face*0.12,edge+tooth,Color("d3b06e"))
				m.tri(edge+face*0.12,edge-face*0.12,edge+tooth,Color("d3b06e"))
		prev = edge

# Small, globular stems with golden spines concentrated on the shoulders.
static func _barrel(m: Mk) -> void:
	var head := UP*0.456
	_stem(m,[-UP*0.13,UP*0.046,UP*0.19,UP*0.307,UP*0.392,UP*0.44,head],
			[0.148,0.244,0.283,0.251,0.19,0.108,0.0],28,Color("586746"),true)
	for i in 14:
		var ray := _ray(TAU*i/14.0)
		var wing := ray.cross(UP)*0.012
		for j in 3:
			var root := ray*(0.283 if j==0 else 0.251 if j==1 else 0.19)+UP*(0.19 if j==0 else 0.307 if j==1 else 0.392)
			var tip := root+UP*(0.026+j*0.008)+ray*0.032
			_blade(m,root,tip,wing,Color("d6aa63"))
		if i%2: continue
		var bud := head+ray*0.082
		m.ball(bud,Vector3(0.021,0.032+0.009*sin(i*1.6),0.021),Color("dd9b52"),4,2)

# A few narrow flowering canes stand above the rounded grey-green scrub.
static func _ocotillo(m: Mk) -> void:
	for i in 7:
		var d := _ray(i*2.4)
		var foot := d*0.075-UP*0.124
		var knee := d*0.156+UP*(0.43+0.084*sin(i*2.16))
		var top := d*(0.416+0.172*sin(i*2.33))+UP*(1.17+0.4*cos(i*2.74))
		var wood := Color("887053")
		_stem(m,[foot,knee,top],[0.033,0.024,0.01],4,wood)
		for j in 7:
			var p := knee.lerp(top,0.064+0.128*j)
			var dir := _ray(2.4*j+i)
			_blade(m,p,p+dir*0.081+UP*0.063,dir.cross(UP)*0.026,OLIVE)
		if i%3==1: continue
		var spike := top+(top-knee).normalized()*0.164
		_stem(m,[top-UP*0.043,top,spike],[0.031,0.057,0.0],5,Color("983b32"))
		for j in 3:
			var dir := _ray(2.094*j+i)
			_blade(m,top,spike+dir*0.067-UP*0.041,dir.cross(UP)*0.041,Color("de7650"))

static func _pear(m: Mk, v: int) -> void:
	for i in 3:
		var d := _ray(i*2.4+v+0.2*sin(i))
		var p := d*0.042-UP*0.105
		for j in (2 if (i+v)%3==1 else 3):
			var rise := 0.243+0.044*cos(i*2.2+v)+0.023*sin(3.9*j+v)
			var tip := p+UP*rise+d*(0.12+0.083*sin(3.9*j+v))+d.cross(UP)*0.047*cos(j+i)
			var tint := Color("3a5044").lerp(Color("7d8951"),0.27*j+0.12*i)
			_pad(m,p,tip,i*1.7+j*0.54+v,tint)
			if j==1 and i!=1:
				var spur := d.cross(UP)*(0.154 if i==0 else -0.176)
				var foot := p.lerp(tip,0.78)
				_pad(m,foot,foot+spur+d*0.07+UP*0.112,i*1.7+v+0.86,tint.lerp(OLIVE,0.36))
			p = tip
		if i!=v and i!=2: continue
		for k in (1 if v==1 else 2):
			var q := p+UP*(0.043+k*0.021)+d.cross(UP)*(k*0.057-0.027)
			m.ball(q,Vector3(0.048,0.07,0.048),Color("ac4141") if k else Color("7c353b"),5,3)
			if k and i==v:
				var heart := q+UP*0.063
				for j in 7:
					var ray := _ray(j*TAU/7.0+v)
					var petal := heart+ray*0.102+UP*(0.077+0.022*sin(j*2.71))
					var wing := ray.cross(UP)*0.053
					var mid := heart.lerp(petal,0.61)-UP*0.014
					var pink := Color("ad3b43").lerp(Color("e17650"),0.53+0.33*sin(j*2.47))
					m.quad(heart,mid-wing,petal,mid+wing,pink)
					m.quad(heart,mid+wing,petal,mid-wing,pink.darkened(0.16))
					for k2 in range(m.v.size()-12,m.v.size()):
						m.n[k2] = (UP+ray*0.52).normalized()
						if m.v[k2]==petal: m.c[k2] = pink.lerp(Color("ffc990"),0.47)
				m.ball(heart+UP*0.044,Vector3(0.039,0.039,0.039),Color("f9c96c"),5,2)

# Fold a tapered ribbon at the knee. Its two faces share a lighting normal
# and bend together, with anchored roots and progressively softer tips.
static func _ribbon(m: Mk, p: Vector3, knee: Vector3, tip: Vector3, wing: Vector3, tint: Color, rigid := false) -> void:
	var start := m.v.size()
	var heel := wing*(0.53 if rigid else 1.17)
	var heel_tint := ROOT if p.y>0.65 else LITTER
	var dark := Color(heel_tint.lerp(tint,0.19),1.0)
	var middle := Color(tint.darkened(0.058),0.94 if rigid else 0.90)
	var light := Color(tint.lerp(Color("b2aa66"),0.38) if rigid else tint.lerp(STRAW_LIGHT,0.34),0.88 if rigid else 0.74)
	for sign_side: float in [1.0,-1.0]:
		m.quad(p-heel*sign_side,p+heel*sign_side,knee+wing*sign_side,knee-wing*sign_side,dark)
		m.tri(knee-wing*sign_side,knee+wing*sign_side,tip,middle)
		m.c[-7] = middle
		m.c[-5] = middle
		m.c[-4] = middle
		m.c[-1] = light
	var normal := (UP*0.74+p.direction_to(tip)).normalized()
	for k in range(start,m.v.size()): m.n[k] = normal

static func _yucca(m: Mk, v: int) -> void:
	var count := 18 if v==0 else 10 if v==1 else 14
	var spread := 0.54 if v==0 else 0.304 if v==1 else 0.433
	var height := 0.665 if v==0 else 0.404 if v==1 else 0.523
	for i in count:
		var d := _ray(2.4*i+v+0.212*cos(3.21*i))
		var t := (i+0.5)/count
		var root := d*(0.082-0.055*t)-UP*0.086
		var run := spread*(1.0-0.864*t)*(1.0+0.177*d.x)
		var rise := height*(0.176+0.82*t+0.084*cos(i*4.39+v)-0.081*d.x)
		var tip := d*run+UP*rise+Vector3.RIGHT*(0.064-0.117*t)
		var wing := d.cross(UP)*(0.071-0.031*t)*(0.73+0.56*spread)
		var tint := Color("887443").lerp(Color("526957"),smoothstep(0.0,0.42,t))
		tint = tint.lerp(Color("819177"),smoothstep(0.39,1.0,t))
		var mid := root.lerp(tip,0.44)+UP*run*0.347+wing*0.58
		_ribbon(m,root,mid,tip,wing,tint,true)

# Two prostrate sage shoots run downwind from one root. Give the outer
# pair less height, fewer leaves and a little more exposed dry wood.
static func _runner(m: SpringArt.Crown, v: int) -> void:
	for i in 5:
		var t := i*0.25
		var hand := -1.0 if i%2 else 1.0
		var reach := -0.125+0.52*t
		var root := Vector3(reach,-0.072,0.075*hand+0.062*sin(t*4.6))
		var rise := 0.29-0.128*t+0.042*cos(1.75*i+v)
		var leaf := Color("687853").lerp(Color("b09a61"),0.19+0.41*t+0.135*sin(3.7*i+v))
		for j in 2:
			var d := _ray(0.42*v+hand*(1.17-0.82*t+j*1.03))
			var axis := d*(0.185-0.066*t)+UP*(rise-j*0.062)
			var wing := (d.cross(UP)+UP*(0.18-0.31*j))*(0.124-0.057*t)
			var start := m.v.size()
			m.sprig(root,axis,wing,leaf,(d*0.46+UP).normalized())
			for k in range(start,m.v.size()):
				var sky := smoothstep(root.y,root.y+axis.y,m.v[k].y)
				m.c[k] = Color(LITTER.lerp(leaf,0.12+0.88*sky),0.42)
		var stem := root+Vector3(0.116,rise*0.81,0.122*hand)
		_blade(m,root,stem,Vector3(0.008,0,0.011),THATCH)

# A cupped leaf gives each spray a solid centre from the side and above.
# Keep the waxy blue on its blade. The curled edge catches warmer light.
static func _sage_leaf(m: Mk, base: Vector3, axis: Vector3, wing: Vector3, tint: Color, normal: Vector3) -> void:
	var throat := base+axis*0.42+UP*0.028
	var shoulder := base+axis*0.801+wing*0.19
	var tip := base+axis
	var low := Color(tint.lerp(LITTER,0.23),0.923)
	var high := Color(tint.lerp(SAGE,0.33),0.853)
	var rim := Color(tint.lerp(Color("caba77"),0.39),0.79)
	var first := m.v.size()
	for hand: float in [-1.0,1.0]:
		var l := throat-wing*hand
		var r := throat+wing*hand
		var a := shoulder-wing*hand*0.79
		var b := shoulder+wing*hand*0.79
		m.tri(base,l,r,low)
		m.c[-3] = LITTER
		m.quad(l,a,b,r,low)
		m.c[-5] = high
		m.c[-4] = high
		m.c[-2] = high
		m.tri(a,tip,b,high)
		m.c[-2] = rim
	for k in range(first,m.v.size()): m.n[k] = normal

# A sheltered crown rises at the upwind heel. The shorter side fans
# lean along +X and one edge stays open. Small plants have no daughter fan.
static func _sage(m: SpringArt.Crown, v: int) -> void:
	var young := v==1
	var spread := 0.38 if v==0 else 0.229 if young else 0.302
	var height := 0.629 if v==0 else 0.383 if young else 0.519
	var main := 7 if v==0 else 5 if young else 6
	var tips := main+(0 if young else 3)
	# Close the hollow at ground level when seen from across the slope.
	var core := UP*height*0.605+Vector3(0.05,0,-0.027)
	_sage_leaf(m,-UP*0.043,core,Vector3(0.077,0,-0.075),OLIVE,UP)
	for j in tips:
		var outer := j>=main
		var rank := (j-main+0.5)/3.0 if outer else (j+0.5)/main
		var azimuth := (j-main-1)*1.096+0.28 if outer else j*2.4+v*0.88+0.176*sin(j*4.1)
		var d := _ray(azimuth)
		var side := d.cross(UP)
		var heel := Vector3(0.278,0,-0.143) if outer else Vector3(-0.19,0,0.064)
		var base := heel*spread+d*0.042-UP*0.058
		var rise := height*(0.515+0.413*rank+0.093*sin(j*2.49)-0.12*d.x)
		var reach := spread*(0.986-0.661*rank+0.035*cos(3.1*j))
		var axis := d*reach+UP*rise+Vector3.RIGHT*(0.061-0.12*rank)
		if outer: axis = axis*Vector3(0.774,0.702,0.79)+Vector3.RIGHT*0.081
		var wing := (side+UP*0.149*sin(j*2.1))*(0.148+0.14*spread)*(0.78 if outer else 1.0)
		var warm := 0.56 if outer else 0.39 if young else 0.136+0.099*cos(j*1.74)
		var tint := Color("586f65").lerp(Color("93925f"),warm)
		var normal := (UP+d*0.557).normalized()
		var start := m.v.size()
		m.sprig(base,axis,wing,tint,normal)
		var sun := tint.lerp(Color("aaac7b"),0.146+0.211*rank)
		for i in range(start,m.v.size()):
			var top := smoothstep(base.y,base.y+axis.y,m.v[i].y)
			m.c[i] = Color(LITTER.lerp(sun,0.17+0.83*top),0.42)
		if outer or j%3!=1:
			var blade := axis*0.925+side*0.065+UP*0.048
			_sage_leaf(m,base,blade,(side+d*0.36)*wing.length()*0.306,tint,normal)
		if j<4:
			var skirt := d*spread*0.708+Vector3.RIGHT*0.053
			_blade(m,base,base+skirt+UP*0.178,side*0.049,OLIVE.lerp(THATCH,j*0.25))

# Broad sprays in the shade and a second tier of pale, upright tips.
# Leave a small notch to one side of the bush so it reads as two lobes.
static func _brush(m: SpringArt.Crown) -> void:
	for i in 18:
		var d := _ray(i*2.4)
		var side := d.cross(UP)
		var reach := sqrt((i+0.5)/18.0)
		var p := d*0.11-UP*0.113
		var elbow := d*(0.31*reach)+UP*0.28
		var h := 0.965-0.49*reach*reach+0.061*cos(i*3.61)
		var tip := d*(0.703*reach)+UP*h+Vector3.RIGHT*(0.084+0.124*reach)
		if d.z>0.34 and d.x<0.18: tip.y *= 0.58
		_blade(m,p,elbow+UP*0.12,side*0.041,WOOD)
		for j in 3:
			var origin := elbow.lerp(p,0.44 if j else 0.86)
			var end := tip+side*0.166*(j-1)+UP*(0.129 if j==1 else -0.035)
			var wing := (side+d*(j-1))*0.218
			var tint := SHADE.lerp(SAGE,0.35+0.173*j+0.117*sin(i*1.51))
			var start := m.v.size()
			m.sprig(origin,end-origin,wing,tint,(UP+d*reach).normalized())
			for k in range(start,m.v.size()):
				var light := smoothstep(origin.y,end.y,m.v[k].y)
				m.c[k] = Color(LITTER.lerp(tint,0.21+0.79*light),0.42)
		if i%4==0:
			# Last year's thin, dry seed stalks stand clear of the foliage.
			var peak := tip+UP*(0.27+0.087*sin(i*2.51))+d*0.14
			_blade(m,elbow,peak,side*0.012,WOOD)
			for j in 3:
				var base := peak-UP*(0.052*j)
				_blade(m,base,base+UP*0.068+d*0.032+side*(0.058-0.048*j),side*0.021,Color("b89759"))

# Flowering ground cover grows along the outside of the shrubs.
static func _gold(m: SpringArt.Crown) -> void:
	for i in 14:
		var d := _ray(i*2.4)
		var side := d.cross(UP)
		var p := d*sqrt(i/14.0)*0.37-UP*0.046
		var tip := p+d*0.12+UP*(0.26+0.089*sin(i*1.46))
		m.sprig(p,tip-p,side*0.16,Color("818252"),UP)
		m.sprig(p,tip-p+d*0.08-UP*0.05,d*0.127,Color("666a48"),UP)
		if i%3: continue
		var centre := tip+UP*0.02
		_blade(m,p,centre,side*0.012,OLIVE)
		for j in 6:
			var ray := _ray(j*TAU/6+i)
			var wing := ray.cross(UP)*0.033
			var end := centre+ray*0.074+UP*(0.032+0.009*sin(i+j))
			_blade(m,centre+ray*0.012,end,wing,Color("f8df9e"))
		m.ball(centre,Vector3(0.016,0.014,0.016),Color("b97324"),4,2)

# Exposed forks stay bare on the windward side. The smaller shoots turn
# back toward the sun above the silver leaves, with just two blooms.
static func _thorn(m: SpringArt.Crown) -> void:
	var tips: Array[Vector3] = [
		Vector3(-0.65,0.47,0.13),Vector3(-0.25,0.69,-0.43),
		Vector3(0.19,0.45,-0.67),Vector3(0.81,0.66,-0.25),
		Vector3(0.62,0.39,0.38),Vector3(0.09,0.63,0.64),
		Vector3(0.31,0.95,0.035)]
	var wind := Vector3(0.14,0,0.042)
	for i in tips.size():
		var tip := tips[i]
		var d := Vector3(tip.x,0,tip.z).normalized()
		var side := d.cross(UP)
		var foot := d*0.076-UP*0.128
		var heel := tip*0.37-wind*0.79+side*0.047
		var fork := heel.lerp(tip,0.48)+side*(0.106*cos(i*3.0))-UP*0.049
		var bark := Color("897664").lerp(Color("b8aa90"),0.41+0.33*sin(i*2.61))
		_stem(m,[foot,heel,fork,tip],[0.059,0.038,0.023,0.0],4,bark)
		var crotch := fork+side*0.118+UP*0.082
		var shoot := crotch+wind+UP*(0.159+0.053*sin(i*3.42))
		_stem(m,[fork,crotch,shoot],[0.022,0.013,0.0],3,bark)
		_stem(m,[heel,heel-side*0.162+UP*0.19],[0.018,0.0],3,bark)
		for j in 3:
			var p := heel if j==0 else fork if j==1 else crotch
			var axis := (fork-heel)*0.92 if j==0 else (tip-fork)*0.91 if j==1 else shoot-crotch
			var wing := (side+d*(j-1)*0.81)*(0.142-0.010*j)
			var hue := Color("4d5442").lerp(Color("988b5f"),0.35+0.17*j+0.13*cos(1.78*i))
			m.sprig(p,axis+UP*0.045,wing,hue,(d*0.44+UP).normalized())
		if i==1 or i==6: _flower(m,tip,0.054,i)

# A reed twists as it bends. Give both sides the same light and wind so
# the fine edges keep their colour when a tuft is seen against the sun.
static func _reed(m: Mk, root: Vector3, a: Vector3, b: Vector3, tip: Vector3,
		width: float, phase: float, segments: int, tint: Color) -> void:
	var prev := root
	var wing := _ray(phase)*width
	var paint := LITTER
	var normal := (UP+root.direction_to(a)*0.47+_ray(phase)*0.19).normalized()
	for j in range(1,segments+1):
		var t := float(j)/segments
		# Put the extra samples near the turn of the blade.
		t += 0.042*sin(t*TAU)
		var p := root.bezier_interpolate(a,b,tip,t)
		var side := _ray(phase+0.57*t*sin(phase*2.1))
		var next := side*width*(1.0-0.69*t*t)
		var sun := tint.lerp(STRAW_LIGHT,0.255*smoothstep(0.31,0.84,t))
		sun = sun.lerp(Color("947041"),0.28*smoothstep(0.0,0.45,b.y-tip.y)*smoothstep(0.71,1.0,t))
		var col := Color(LITTER.lerp(sun,smoothstep(0.0,0.74,t)),1.0-0.32*t)
		var first := m.v.size()
		for sign_side: float in [1.0,-1.0]:
			var left := prev-wing*sign_side
			var right := prev+wing*sign_side
			if j==segments:
				m.tri(left,right,tip,paint)
				m.c[-1] = col
			else:
				m.quad(left,right,p+next*sign_side,p-next*sign_side,paint)
				m.c[-4] = col
				m.c[-2] = col
				m.c[-1] = col
		for k in range(first,m.v.size()): m.n[k] = normal
		prev = p
		wing = next
		paint = col

# A mature tuft has a shoulder and a low trailing edge. Within one comb
# the leaves trace the same arch, while adjacent combs overlap at the tips.
# Use a few long, fine awns to soften the line against the bare soil.
static func _mane(m: Mk) -> void:
	var wind := Vector3(0.96,0,0.28)
	for i in 9:
		var angle := i*2.4
		var fan := _ray(angle)
		var spread := sqrt((i+0.3)/9.0)
		var heel := fan*spread*0.317-UP*0.095
		var lean := (wind*0.91+fan*(0.41+0.71*spread)).normalized()
		var side := lean.cross(UP)
		var rise := 1.24-0.43*spread+0.124*sin(3.44*i)
		var length := 0.65+0.41*spread+0.097*cos(1.82*i)
		# Spend the same triangle budget on fewer, smoother strands.
		var hue := Color("656241").lerp(Color("bb9152"),0.49+0.42*sin(2.75*i))
		for j in 9:
			var u := (j-4)*0.25
			var phase := i*1.98+2.45*j
			var root := heel+side*u*0.094+lean*0.063*cos(phase)
			var h := rise*(1.0+0.079*sin(phase*1.38)-0.052*absf(u))
			var run := lean*length*(1.0+0.091*cos(phase))+side*(u*0.237+0.043*sin(phase))
			var lift := h*(0.77-0.576*spread+0.089*cos(phase*1.45))
			var a := root+UP*h*0.86+lean*0.046+wind*0.079
			var b := root+UP*h*1.124+run*0.73+wind*0.285+side*0.04*sin(phase*0.56)
			var tip := root+run+UP*lift+wind*0.353+side*0.059*sin(phase*1.3)
			var tone := hue.lerp(Color("79603a"),0.18+0.136*cos(phase))
			var width := 0.0192+0.0034*sin(phase)
			if j==2 or (j==7 and i%2):
				tip += UP*0.179+wind*0.056
				width *= 0.69
				tone = tone.lerp(STRAW_LIGHT,0.44)
			_reed(m,root,a,b,tip,width,atan2(side.z,side.x)+0.45*sin(phase*1.17),7,tone)

static func _bunch(m: Mk) -> void:
	# Tufts grow from several offset crowns. Outer leaves follow their
	# neighbours in small combs and trail over the ground to leeward.
	var wind := Vector3(1.0,0,0.16)
	var combs := [0.31,1.33,-1.17,2.62,-2.48,-0.36]
	for j in 6:
		var axis := _ray(combs[j])
		var clump := axis*0.174+Vector3(0.04*sin(j*3.41),-0.088,0.047*cos(j*2.11))
		for k in 3:
			var phase := 1.89*j+2.4*k
			var d := _ray(combs[j]+(k-1)*0.22+0.047*sin(phase))
			var p := clump+d.cross(UP)*(k-1)*0.044
			var reach := d*(0.394+0.075*sin(phase))+wind*(0.21+0.041*cos(j))
			var rise := 0.56+0.084*sin(phase+1.61)
			var a := p+d*0.088+UP*rise
			var b := p+reach*0.64+UP*(rise-0.051+0.13*cos(phase))
			var tip := p+reach+UP*(0.19+0.091*sin(1.71*phase))
			var tint := Color("715e3e").lerp(Color("ad874d"),0.54+0.31*cos(j*1.96+k))
			_reed(m,p,a,b,tip,0.013+0.003*sin(phase),phase+0.6,4,tint)
	# Younger blades rise through the fallen thatch. Save the extra curve
	# segments for the outside of the silhouette and the few seed stalks.
	for i in 34:
		var d := _ray(i*2.4+0.31*sin(1.86*i))
		var ripe := i<3
		var arch := i>=3 and i<11
		var p := d*(0.074+0.056*cos(2.9*i))+Vector3(0.09*sin(i*1.22),-0.081,0.087*cos(i*2.5))
		var reach := wind*(0.16+0.067*sin(1.52*i))+d*(0.267 if arch else 0.115)
		var height := 0.54+0.115*cos(i*1.85)
		if ripe: height = 0.733-0.043*i
		if arch: height -= 0.22
		var a := p+d*0.049+UP*(0.42 if arch else 0.33)
		var b := p+reach*0.51+UP*(0.61 if arch else height*0.96)
		var tip := p+reach+UP*height
		var tint := Color("716a43").lerp(Color("b18f55"),0.53+0.29*cos(i*1.43))
		var width := 0.0054 if ripe else 0.0135+0.0036*cos(i*3.87)
		_reed(m,p,a,b,tip,width,1.74*i,3 if arch else 2,tint)
		if ripe:
			var first := m.v.size()
			var head := tip+(tip-b).normalized()*0.071+UP*0.056
			for j in 3:
				var fan := _ray(2.4*j+i)
				_blade(m,tip-UP*0.019,head+fan*0.024-UP*0.018*j,fan.cross(UP)*0.013,Color("c9aa71"))
			for k in range(first,m.v.size()): m.c[k] = Color(m.c[k],0.68)

static func _straw(m: Mk, v: int) -> void:
	var wind := _ray(v*0.76+0.32)
	var hue := Color("776642") if v==0 else Color("986c38") if v==1 else Color("74653f")
	# Lay the oldest stems over the ground. Occasional ripe stems stand
	# above two off-centre tufts.
	for i in 12:
		var a := 2.4*i+0.52*sin(2.19*i+v)
		var d := _ray(a)
		var across := d.cross(UP)
		var ripe := i==0 or (i==8 and v==1)
		var spread := 0.13 if ripe else 0.29+0.27*cos(i*1.68+v)
		var centre := wind*(0.088 if i%3 else -0.102)
		var p := centre+d*spread*0.17-UP*0.063
		var h := 0.48+0.062*sin(i) if ripe else 0.34-0.37*spread+0.061*sin(i*3.12+a)
		var knee := centre+d*(0.223*spread+0.028)+UP*(h*0.62+0.184*spread)
		var tip := centre+d*(0.60*spread+0.04)+UP*h+wind*(0.101+0.046*sin(a))
		var width := 0.0068 if ripe else 0.012+0.004*sin(i*3.7)
		_ribbon(m,p,knee,tip,across*width,hue.lerp(THATCH,0.38+0.31*cos(i*1.94)))
		if ripe:
			var first := m.v.size()
			var end := tip+(tip-knee).normalized()*0.094
			_blade(m,tip-UP*0.026,end,across*0.015,THATCH)
			_blade(m,tip-UP*0.032,end+d*0.026,d*0.014,Color("936c3d"))
			# A grain head shares the wind weight of its stem tip.
			for j in range(first,m.v.size()): m.c[j] = Color(m.c[j],0.74)
