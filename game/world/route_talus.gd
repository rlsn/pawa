## Rockfall starts at exposed ledges, breaks into small colonies and
## eventually runs out. All transforms are seated on the final 1 m grid.
const VARIANTS := 4
var w: World
var area: Springs
var rng := RandomNumberGenerator.new()
var deposits := {}
var starts := {}
var stones := {}
var pockets: Array[Vector4] = []
var soil: Image

func collect(world: World, feet: Array[Vector3], lips: Array[Vector4], roots: Array[Vector3]) -> Dictionary:
	w = world
	area = w.springs.highway
	rng.seed = 66211+Geo.map
	for i in VARIANTS: deposits[i] = []
	for lip in lips:
		await w.breathe()
		# The lower shelf has priority over the buried side of a wall.
		var p := Vector2(lip.x,lip.y)
		var axis := Vector2(lip.z,lip.w)
		_fan(p,axis,rng.randf_range(3.8,8.7),rng.randf_range(0.83,1.32))
	for foot in feet:
		await w.breathe()
		var p := Vector2(foot.x,foot.y)
		var phase := rng.randf_range(0,TAU)
		var n := clampi(ceili(foot.z*1.25),4,12)
		for i in n:
			var d := Vector2.from_angle(phase+TAU*(i+rng.randf_range(-0.39,0.39))/n)
			_fan(p+d*(foot.z*1.13+0.46),d,clampf(foot.z,2.6,6.5)*rng.randf_range(1.0,1.86),rng.randf_range(0.82,1.26))
	# The same stone and straw vocabulary at a smaller scale, on just
	# one flank of mature trees and cacti. Leave space between families.
	for root in roots:
		await w.breathe()
		if root.z<0.89: continue
		var p := Vector2(root.x,root.y)
		var a := 1.43*area.density.get_noise_2dv(p*0.82)+0.39
		var d := Vector2.from_angle(a+rng.randf_range(-1.93,1.93))
		var width := minf(root.z,2.18)
		_fan(p+d*width*0.74,d,width*1.77,width*0.33,true)
	# Hand-paint a soft oxide shadow centred on the actual rocks. Even
	# small clusters without a shadow texel still read as a single patch.
	soil = Image.create_empty(area.size_m.x*2,area.size_m.y*2,false,Image.FORMAT_RG8)
	for group: Array in deposits.values():
		for xf: Transform3D in group:
			await w.breathe()
			var span := xf.basis.x.length()
			var p := Vector2(xf.origin.x,xf.origin.z)
			if span>0.15: _shade(soil,p,span)
			if span>0.29:
				area._stamp(p,0.34+span*0.74,3,minf(0.76,0.61*span))
	return deposits

# The red channel follows fallen stones. Paint green only after all plants
# have rooted, so blades in a gap between stones keep their own soil colour.
const TUFT := {"runner":0.47, "straw":0.55, "bunch":0.86, "mane":1.24, "gold":0.42}
func finish(plants: Dictionary, roots: Array[Vector3]) -> void:
	for root in roots:
		await w.breathe()
		_litter(Vector2(root.x,root.y),root.z*0.93)
	for kind in TUFT:
		for xf: Transform3D in plants[kind]:
			await w.breathe()
			var size := xf.basis.x.length()
			var p := Vector2(xf.origin.x,xf.origin.z)
			_litter(p,size*TUFT[kind])
	w.highway.rubble_shade.update(soil)

func _litter(p: Vector2, width: float) -> void:
	var c := (p-Vector2(area.origin))*2.0-Vector2(0.5,0.5)
	var r := 0.93+2.24*width
	var fade := smoothstep(0.12,0.73,width)*0.83+0.17
	var inv := 1.0/(r*r)
	for j in range(maxi(0,ceili(c.y-r)),mini(soil.get_height(),ceili(c.y+r))):
		for i in range(maxi(0,ceili(c.x-r)),mini(soil.get_width(),ceili(c.x+r))):
			var v := 1.0-c.distance_squared_to(Vector2(i,j))*inv
			if v<=0.0: continue
			var color := soil.get_pixel(i,j)
			color.g += v*v*fade*(1.0-color.g)
			soil.set_pixel(i,j,color)

func _shade(field: Image, p: Vector2, span: float) -> void:
	var c := (p-Vector2(area.origin))*2.0-Vector2(0.5,0.5)
	var r := 0.89+span*1.66
	var fade := minf(span*1.29,1.0)
	for j in range(maxi(0,ceili(c.y-r)),mini(field.get_height(),ceili(c.y+r))):
		for i in range(maxi(0,ceili(c.x-r)),mini(field.get_width(),ceili(c.x+r))):
			var weight := 1.0-c.distance_squared_to(Vector2(i,j))/(r*r)
			if weight<0.0: continue
			var shade := field.get_pixel(i,j).r
			var v := fade*weight*weight
			field.set_pixel(i,j,Color(shade+v*(1.0-shade),0,0))

func _fan(p: Vector2, d: Vector2, reach: float, size: float, tree := false) -> void:
	# Ledges can cross one another. Walk out of blocked cells, instead
	# of piling invisible pebbles under the neighbouring cliff. Include
	# the footprint of the lower steps, not just the navigation raster.
	for i in (2 if tree else 8):
		if _open(p): break
		p += d*0.49
	if not _open(p): return
	var cell := Vector2i((p/1.87).floor())
	if starts.has(cell): return
	starts[cell] = true
	var slope := Vector2(w.ground(p.x-1,p.y)-w.ground(p.x+1,p.y),
			w.ground(p.x,p.y-1)-w.ground(p.x,p.y+1))
	var hand := -1.0 if rng.randf()<0.5 else 1.0
	var axis := (d+slope.limit_length(0.62)).normalized().rotated(hand*rng.randf_range(0.11,0.79))
	var side := axis.orthogonal()
	var cross := side*hand*rng.randf_range(-0.23,0.53)
	var knots := rng.randi_range(4,8) if not tree else 3
	var base := rng.randf_range(-0.32,0.32)+side.angle()
	if not tree and area.density.get_noise_2dv(p*2.72)>0.16 and knots>=6:
		var pocket := p+axis*reach*0.34-side*size*hand*1.35
		pockets.append(Vector4(pocket.x,pocket.y,axis.x,axis.y))
	for i in knots:
		var t := 0.0 if i==0 else (i+rng.randf_range(-0.39,0.33))/knots
		var strength := 1.0-smoothstep(0.0,1.0,t)
		var center := p+(axis+cross*t)*reach*t+side*rng.randf_range(-1.0,1.0)*size*(0.51+0.67*t)
		var scale := size*(0.19+0.81*strength)*rng.randf_range(0.79,1.18)
		var r := scale*rng.randf_range(0.44,1.23)
		if i==0: r = scale*rng.randf_range(1.02,1.53)
		_place(center,base+rng.randf_range(-0.74,0.74),r)
		# A broken rim and a short fork on the downhill side.
		var count := ceili(rng.randf_range(5,12)*strength) if not tree else 4
		for j in count:
			var b := rng.randf_range(-2.6,2.6)
			var dir := axis.rotated(b)
			var s := scale*rng.randf_range(0.08,0.51)
			if s<0.065: continue
			var q := center+dir*(0.36*r+rng.randf_range(0.18,1.52)*size)
			_place(q,base+0.65*b+rng.randf_range(-0.52,0.52),s)
			if j<3 and s>0.23:
				_place(q+dir.rotated(hand*0.89)*s*0.74,base-b,s*0.42)

func _open(p: Vector2) -> bool:
	var uv := Vector2i(p.floor())-area.origin
	if not Rect2i(Vector2i.ZERO,area.size_m).has_point(uv): return false
	var c := area.field.get_pixelv(uv)
	if c.r<0.58 or c.g>0.06 or c.a>0.04: return false
	if w.blocked(p.x,p.y) or Extras.road(w.data,p)<7.4 or w.highway._wash_dist(p)<2.46: return false
	return w.biome(p.x,p.y)==Geo.B.DESERT and w.ground(p.x,p.y)>0.65

func _place(p: Vector2, yaw: float, size: float) -> void:
	var cell := Vector2i((p*4.0).floor())
	if stones.has(cell) or not _open(p): return
	var span := minf(1.94,size)
	var up := Vector3(w.ground(p.x-0.5,p.y)-w.ground(p.x+0.5,p.y),1.0,
			w.ground(p.x,p.y-0.5)-w.ground(p.x,p.y+0.5))
	if up.length_squared()>1.56: return
	stones[cell] = true
	var roll := rng.randf_range(-0.13,0.13)
	var basis := Basis(Quaternion(Vector3.UP,up.normalized()))*Basis(Vector3.UP,-yaw)*Basis(Vector3.RIGHT,roll)
	# Even the largest loose flakes are below step height. The larger
	# slumped shelves are collidable meshes built by Route99._scree.
	basis.x *= span
	basis.y *= minf(1.03,span*rng.randf_range(0.56,1.21))
	basis.z *= span*rng.randf_range(0.69,1.09)
	var y := w.ground(p.x,p.y)-0.019*span
	var index := rng.randi_range(0,VARIANTS-1)
	deposits[index].append(Transform3D(basis,Vector3(p.x,y,p.y)))
