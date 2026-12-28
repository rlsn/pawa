extends SpringArt.Crown
## Broad-leaved sprays for the orange basin. The shared grove shader uses
## the second UV tile for these leaves; ordinary ferns retain their own mask.

var folds := PackedInt32Array()
var loose := PackedInt32Array()
var tuft_uv := PackedVector2Array()

func texcoords() -> PackedVector2Array:
	if not tuft_uv.is_empty(): return tuft_uv
	var uv := super.texcoords()
	for start in cards:
		for i in range(start,start+12): uv[i].x += 2.0
	for start in folds:
		for i in range(start,start+12):
			uv[i].y *= 0.5
			uv[i+12].y = uv[i+12].y*0.5+0.5
	for start in loose:
		for i in range(start,start+36):
			uv[i] = Vector2(4.0,-2.0)+Vector2(v[i].x-v[start].x,v[i].z-v[start].z)
	return uv

# A detached, folded leaf starts at a live branch tip. Its offset from
# the midrib goes in an unused UV tile to let the wind turn it in flight.
func falling_leaf(p: Vector3, warmth: float) -> void:
	var start := v.size()
	loose.append(start)
	var tint := Color("e65b11").lerp(Color("ffcd56"),warmth)
	var axis := Vector3(0.093+0.024*cos(p.x*3.73),0,0)
	var width := Vector3(0,0,axis.x*0.41)
	for s: int in [-1,1]:
		var edge := p+width*s
		var shade := tint if s>0 else tint.darkened(0.21)
		quad(p,p-axis,edge-axis*0.18,edge+axis*0.38,shade)
		quad(p,edge+axis*0.38,edge-axis*0.18,p-axis,shade)
		tri(p,edge+axis*0.38,p+axis,shade)
		tri(p,p+axis,edge+axis*0.38,shade)
	for i in range(start,v.size()):
		n[i] = Vector3.UP
		c[i].a = 0.73

# Paint a bent, round-ended leaf from its midrib out. R is coverage, G is
# leaf light, B is a warm shoulder and A the thin folded vein. Premultiplied
# channels prevent the mip chain pulling dark colours into the outer edge.
static func _leaf(img: Image, root: Vector2, axis: Vector2, width: float, tone: float, bend: float) -> void:
	if axis.length_squared()<0.001: return
	var unit := axis/axis.length_squared()
	var side := axis.orthogonal().normalized()/width
	var margin := Vector2.ONE*(width*1.5+2.0)
	var low := Vector2i((root.min(root+axis)-margin).floor().max(Vector2.ONE))
	var high := Vector2i((root.max(root+axis)+margin).ceil().min(Vector2.ONE*(img.get_width()-1)))
	for y in range(low.y,high.y):
		for x in range(low.x,high.x):
			var q := Vector2(x,y)-root
			var t := q.dot(unit)
			if t<0.0 or t>1.0: continue
			var arch := 4.0*t*(1.0-t)
			var d := q.dot(side)-bend*arch
			var across := d/(0.69+0.53*t)
			var cover := arch-across*across
			if cover<=0.0: continue
			var rim := 1.0-smoothstep(0.08,0.34,cover)
			var fold := smoothstep(-0.11,0.05,d)
			var lum := tone+0.20*t+0.105*fold+0.095*rim
			var vein := (1.0-smoothstep(0.012,0.093,absf(d)))*(1.0-t)
			var veinlet := absf(fposmod((t-0.22*absf(d))*4.0,1.0)-0.5)
			vein += (1.0-smoothstep(0.01,0.12,veinlet))*0.28*cover
			img.set_pixel(x,y,Color(1.0,lum,t*0.69+rim*0.27,vein))

static func mask(w: World) -> ImageTexture:
	var img := Image.create_empty(320,320,false,Image.FORMAT_RGBA8)
	# Different lengths and unequal side shoots break up the perimeter.
	for i: int in [0,4,1,3,2]:
		var a := (i-2)*0.42+0.043*sin(i*2.13)
		var d := Vector2(sin(a),cos(a))
		var base := Vector2(160+(i-2)*6.0,5.0+absf(a)*45.0)
		var stem := d*(246.0-131.0*absf(a)+10.0*sin(i*3.7))
		_leaf(img,base,stem,4.3,0.19,0)
		for j in 7:
			await w.breathe()
			var t := 0.086+j*0.123
			var sign_side := -1.0 if j%2 else 1.0
			var dir := d.rotated(sign_side*(1.05-t*0.44+0.17*sin(i*1.1+j)))
			var length := 64.0-10.0*t+9.0*sin(i*7.3+j*2.4)
			var start := base+stem*t
			var tip := (start+dir*length).clamp(Vector2(23,3),Vector2(297,299))
			_leaf(img,start,tip-start,20.1+3.2*cos(j*2.31+i*3.1),0.34+t*0.24+0.09*sin(j*2.1+i*1.73),0.21*sign_side)
		_leaf(img,base+stem-d*13.0,d.rotated(0.24*cos(i))*63.0,21.2,0.61,0.12)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# A spray bends over a ridge, then droops towards the ground. Both halves
# share a continuous UV and smooth normals. There is no solid shell to show
# through the leaves when the player walks inside the bush.
func plume(p: Vector3, r: float, phase: float, hue: float, far: bool) -> void:
	var shadow := Color("632b1d")
	var core := Color("932b21").lerp(Color("d9601b"),clampf(hue,0,1))
	var light := Color("c63522").lerp(Color("ffa735"),clampf(hue,0,1))
	var scale := Vector3(1.18,0.49,0.92)*r
	if far:
		# Cross the fans through the centre, leaving no hard facets at the
		# hand-off. A single large imprint still reads at mip distance.
		for j in 3:
			var a := phase+j*2.0944
			var d := Vector3(cos(a),0,sin(a))
			var side := Vector3(-d.z,0,d.x)
			var origin := p-(d*0.44+Vector3.UP*0.49)*scale
			var axis := (d*1.52+Vector3.UP*(0.82+0.17*cos(a)))*scale
			var wing := (side*1.06+Vector3.UP*0.39*sin(a*1.57))*scale
			var first := v.size()
			sprig(origin,axis,wing,core,(d*0.36+Vector3.UP).normalized())
			for k in range(first,v.size()):
				var h := smoothstep(-0.49,0.42,(v[k].y-p.y)/scale.y)
				c[k] = Color(shadow.lerp(light,h),0.42)
		return
	# The lower skirt curls down around the stem. Short upper boughs
	# alternate tilt so the light meets a broken, convex top.
	for j in 12:
		var a := phase+j*2.39996
		var d := Vector3(cos(a),0,sin(a))
		var side := Vector3(-d.z,0,d.x)
		var rise := 0.59-1.17*j/11.0+0.075*sin(a*2.64)
		var extent := 0.84+0.08*cos(a*3.0)-0.15*absf(rise)
		var origin := p+(d*(-0.18 if j<5 else 0.04)+Vector3.UP*(rise*0.24-0.09))*scale
		var axis := (d*extent+Vector3.UP*(rise*0.80+0.06)+Vector3.RIGHT*0.085)*scale
		var wing := (side*(0.65+0.092*cos(a*1.72))+Vector3.UP*(0.23*cos(a*4.3)))*scale
		var tint := core.lerp(light,smoothstep(-0.07,0.59,rise)).lerp(shadow,0.76*smoothstep(0.01,0.62,-rise))
		tint = tint.darkened(0.046+0.08*cos(a*2.17))
		var normal := (Vector3.UP*(0.76+0.56*rise)+d*0.68).normalized()
		var first := v.size()
		if j%3==1:
			sprig(origin,axis,wing,tint,normal)
		else:
			var bend := axis*0.5+Vector3.UP*r*(0.13+0.031*sin(a*2.63))+side*r*0.056*cos(a)
			folds.append(first)
			sprig(origin,bend,wing,tint,normal)
			sprig(origin+bend,axis-bend,wing,tint,normal)
		for k in range(first,v.size()):
			var along := clampf((v[k]-origin).dot(axis)/axis.length_squared(),0.0,1.0)
			n[k] = (normal+(v[k]-origin-axis*0.35)/r*0.56-d*0.19*(1.0-along)).normalized()
			var sun := clampf(0.08*along+0.024*rise,0.0,0.11)
			c[k] = Color(tint.lerp(Color("ffac41"),sun).lerp(shadow,0.38*(1.0-along)),0.42)

# Each stipple is a spoon-shaped petal. Its softly curled rim catches
# light, with a subtle crease and a slightly darker side where it folds.
static func _petal(img: Image, p: Vector2, axis: Vector2, radius: float, tint: float) -> void:
	var along := axis/axis.length_squared()
	var side := axis.orthogonal().normalized()/radius
	var pad := Vector2.ONE*(radius+1.0)
	var lo := Vector2i((p.min(p+axis)-pad).floor().max(Vector2.ONE))
	var hi := Vector2i((p.max(p+axis)+pad).ceil().min(Vector2.ONE*(img.get_width()-1)))
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var q := Vector2(x,y)-p
			var t := q.dot(along)
			var d := q.dot(side)/(0.71+0.40*clampf(t,0,1))
			var soft := 4.0*t*(1.0-t)-d*d
			if soft<=0.0: continue
			var rim := 1.0-smoothstep(0.0,0.32,soft)
			var lum := tint+0.32*t+0.11*sqrt(soft)+0.09*d+0.075*rim
			var fold := (1.0-smoothstep(0.03,0.31,absf(d)))*(1.0-t)
			img.set_pixel(x,y,Color(1.0,lum,0.66*t+0.34*rim,fold))

# Offset rosettes overlap densely at the centre of a tuft, breaking into
# individual petals at its edge. The shrub material owns this whole tile.
static func petal_mask(w: World) -> ImageTexture:
	var img := Image.create_empty(352,352,false,Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47129
	for i in range(68,-1,-1):
		await w.breathe()
		var a := i*2.39996+rng.randf_range(-0.085,0.085)
		var r := 139.0*pow((i+0.5)/69.0,0.67)*(1.0+0.084*sin(5*a)+0.06*cos(9*a))
		var root := Vector2(176,176)+Vector2.from_angle(a)*r
		var tint := rng.randf_range(0.03,0.44)
		var tilt := a+rng.randf_range(-1.23,1.23)
		for j in 5:
			var axis := Vector2.from_angle(tilt+j*2.4)
			var size := rng.randf_range(18.0,27.0)*(1.0-0.065*j)
			_petal(img,root-axis*1.4,axis*size,size*rng.randf_range(0.29,0.44),tint+j*0.013)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# Rounded volumes sit at the ends of the branches. Map the tiny petals
# continuously over a shoulder, down the sides and around the underside.
# Even the far mesh has depth when seen edge on.
func _tuft(p: Vector3, r: float, a: float, tilt: float, tone: Color, sides: int, full: bool) -> void:
	var d := Vector3(cos(a),0,sin(a))
	var z := Vector3(-d.z,0,d.x)
	var x := d*cos(tilt)-Vector3.UP*sin(tilt)
	var up := d*sin(tilt)+Vector3.UP*cos(tilt)
	# The smaller tufts cup upwards, breaking the outline of the cushion.
	var tip := p+up*r*(0.42 if full else -0.21)
	var verts := PackedVector3Array([tip,p-up*r*(0.54 if full else 0.27)])
	var tex := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
	var faces := PackedInt32Array()
	for j in sides:
		var angle := TAU*j/sides+0.24*a
		var axis := Vector2.from_angle(angle)
		var normal := x*axis.x+z*axis.y*0.91
		var drift := (0.09 if full else 0.24)*sin(a*2.67+j*5.32)
		verts.append(p+r*(normal*(1.0+drift)+up*(drift+(-0.13 if full else 0.28))))
		tex.append(axis)
		var b := 2+j
		var c := 2+(j+1)%sides
		faces.append_array([1,c,b])
		if full:
			faces.append_array([0,b+sides,c+sides, b+sides,b,c, b+sides,c,c+sides])
		else:
			faces.append_array([0,b,c])
	if full:
		for j in sides:
			var axis := tex[2+j].rotated(0.13)
			verts.append(p+r*((x*axis.x+z*axis.y*0.88)*0.68+up*(0.24+0.08*cos(a+3.57*j))))
			tex.append(axis*0.55)
	tuft_uv.resize(v.size())
	for k in faces:
		var offset := (verts[k]-p)/r
		var sky := smoothstep(-0.48,0.53,offset.y)
		var shade := Color("4e1e10").lerp(tone,0.20+0.80*sky)
		v.append(verts[k])
		tuft_uv.append(Vector2(2.5,0.5)+tex[k]*0.493)
		n.append((Vector3.UP*0.81+offset*0.69+up*0.18).normalized())
		c.append(Color(shade,0.42))

static func autumn(hue: float) -> Color:
	var copper := Color("ac3523").lerp(Color("e8621e"),smoothstep(-0.15,0.51,hue))
	return copper.lerp(Color("ffa632"),smoothstep(0.43,1.07,hue))

func cluster(p: Vector3, r: float, phase: float, hue: float, far: bool) -> void:
	var tone := autumn(hue)
	_tuft(p,r*(1.39 if far else 0.91),phase,0.23,tone,5 if far else 7,true)
	if far: return
	# Smaller lobes face outwards at unequal angles. From below they
	# interrupt the rim of the main tuft, from above they soften its edge.
	for j in 11:
		var a := phase+j*2.39996+0.12*sin(phase+2.76*j)
		var side := Vector3(cos(a),0,sin(a))
		var level := 1.0-1.81*j/10.0+0.13*sin(j*3.72+phase*1.64)
		var reach := 0.72-0.57*maxf(0.0,level*level)+0.11*cos(a*3.86)
		var origin := p+r*(side*reach+Vector3.UP*(level*0.54))
		var colour := tone.darkened(0.035-0.17*level+0.045*sin(a))
		_tuft(origin,r*(0.65+0.095*sin(j*2.37+phase)),a,0.54-0.31*level,colour,5,false)
