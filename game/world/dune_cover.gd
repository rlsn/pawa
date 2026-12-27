class_name DuneCover
## Establish colonies under real shrubs, around windbreaks and in the lee
## of low ridges. A colony has a broad head and a thinning bank of runners.
## The paint pass never consumes the world generator's random sequence.
var extent: Vector2i
var offset: Vector2i
var bed := PackedByteArray()
var rng := RandomNumberGenerator.new()
var shape := RandomNumberGenerator.new()

func paint(area: Springs) -> ImageTexture:
	extent = area.size_m
	offset = area.origin
	bed.resize(extent.x*extent.y)
	rng.seed = 62639+Geo.map
	shape.seed = 18783+Geo.map
	var w := area.world
	var town: Vector2 = Geo.town(Geo.B.ISLAND).p
	var limit: float = Geo.town(Geo.B.ISLAND).r
	var pockets: Array[Vector2] = []
	# Stay on the landward side of the sand spit. Short, linked banks grow
	# where litter collects around the actual vegetation and sheltering rocks.
	for cell in w.data.props:
		if Realms.layer(cell)!=0: continue
		for t in ["palm","bush","rock"]:
			var src: PackedFloat32Array = w.data.props[cell].get(t,PackedFloat32Array())
			for i in range(0,src.size(),6):
				var p := Vector2(src[i],src[i+2])
				if w.biome(p.x,p.y)!=Geo.B.ISLAND or src[i+1]<1.1: continue
				var s := clampf(src[i+4],0.7,1.45)
				var a := _axis(w,p)
				var length := (7.4 if t=="palm" else 5.4)*s
				if t=="rock": length *= 0.83
				_bank(p+a*length*0.18,a,length,0.49*length,1.0)
				if t=="palm" and s>=0.91:
					_bank(p+a*length*0.77+a.orthogonal()*s,a.rotated(0.26),length*0.73,1.98*s,0.84)
					pockets.append(p+a*(2.36*s))
	# Tie low mats to the same shrubs and fans that break up the skyline.
	# Inside a village keep these on planted plots, leaving the open square bare.
	var edges := RandomNumberGenerator.new()
	edges.seed = 4372+Geo.map
	for species in ["seagrape","fan","spinifex"]:
		for patch: Array in area.details.get(species,{}).values():
			for xf: Transform3D in patch:
				var p := Vector2(xf.origin.x,xf.origin.z)
				if edges.randf()>0.40 and p.distance_to(town)>limit+12.0: continue
				if xf.origin.y<1.65 or Extras.road(w.data,p)<5.4: continue
				var a := Vector2.from_angle(edges.randf_range(-0.24,0.86))
				var r := edges.randf_range(2.7,4.6)
				_bank(p+a*r*0.31,a,r,r*0.5,0.87)
	# Isolated beach grass spreads along the contours. Do not seed empty
	# streets, building pads or the exposed face of a headland.
	for z in range(offset.y,offset.y+extent.y,15):
		for x in range(offset.x,offset.x+extent.x,15):
			var p := Vector2(x+rng.randf()*15.0,z+rng.randf()*15.0)
			if p.distance_to(town)<limit+12.0 or w.biome(p.x,p.y)!=Geo.B.ISLAND: continue
			if w.ground(p.x,p.y)<2.1 or w.blocked(p.x,p.y) or Extras.road(w.data,p)<6.0: continue
			var q := Vector2i(p-Vector2(offset))
			if not Rect2i(Vector2i.ZERO,extent).has_point(q): continue
			var c := area.field.get_pixelv(q)
			if c.a>0.2 or c.g>0.25 or c.b>0.28: continue
			var tilt := _fall(w,p)
			if tilt.length()>3.6: continue
			# Reduce cover on the high, dry crests instead of tinting bare sand.
			var crest := w.ground(p.x,p.y)-0.25*(w.ground(p.x-6,p.y)+w.ground(p.x+6,p.y)+w.ground(p.x,p.y-6)+w.ground(p.x,p.y+6))
			var lee := clampf(tilt.dot(Vector2(0.93,0.37))*0.17,-0.3,0.26)
			if rng.randf()>0.65+lee: continue
			var soil := 1.0-0.37*smoothstep(0.38,1.6,crest)
			var a := _axis(w,p)
			var length := rng.randf_range(7.1,13.7)
			var width := rng.randf_range(2.95,4.95)
			_bank(p,a,length,width*soil,(0.88+0.12*rng.randf())*soil)
			_bank(p+a*length*0.55+a.orthogonal()*width*0.79,a.rotated(-0.27),length*0.68,width*0.56,0.83*soil)
	# Sand and seeds accumulate at the sheltered foot of a bank. Let a
	# broken tongue creep across the flat, skipping wind-scoured convex slopes.
	for z in range(offset.y+3,offset.y+extent.y-3,8):
		for x in range(offset.x+3,offset.x+extent.x-3,8):
			var p := Vector2(x+rng.randf_range(-2.4,2.4),z+rng.randf_range(-2.4,2.4))
			if w.biome(p.x,p.y)!=Geo.B.ISLAND or p.distance_to(town)<limit*0.86: continue
			var h := w.ground(p.x,p.y)
			if h<2.35 or w.blocked(p.x,p.y) or Extras.road(w.data,p)<4.6: continue
			var slope := _fall(w,p)
			if slope.length()<0.65 or slope.length()>3.0: continue
			var down := slope.normalized()
			var base := p+down*4.5
			var top := p-down*6.0
			var shelter := w.ground(top.x,top.y)-h-1.33*(h-w.ground(base.x,base.y))
			if shelter<0.46 or rng.randf()>0.69: continue
			var a := down.orthogonal().rotated(rng.randf_range(-0.4,0.4))
			_bank(p+down*1.6,a,rng.randf_range(5.1,8.9),3.45,0.88)
			_bank(p+down*2.3+a*2.8,a.rotated(0.73),4.4,1.83,0.75)
			pockets.append(p+down*1.6)
	# Thin shelves of hardy plants on the untrampled side of a rising pass.
	var seeded := {}
	for route in area.paths:
		for i in range(2,route.size()-2,3):
			var p: Vector2 = route[i]
			if seeded.has(p): continue
			seeded[p] = true
			var h := w.ground(p.x,p.y)
			if h<3.0: continue
			var tangent: Vector2 = (route[i+2]-route[i-2]).normalized()
			var normal := tangent.orthogonal()
			var a := p+normal*8.0
			var b := p-normal*8.0
			if h-maxf(w.ground(a.x,a.y),w.ground(b.x,b.y))<1.7: continue
			_bank(p+normal*rng.randf_range(2.3,3.6)*(-1 if rng.randf()<0.5 else 1),tangent,6.8,2.12,0.90)
	# A taller heart of seed heads with a lower fringe. Only populate
	# established beds; short windblown runners keep their open silhouette.
	for p in pockets:
		if edges.randf()>0.56 or not area._free(p,false): continue
		var axis := _axis(w,p)
		for j in edges.randi_range(3,6):
			var d := j*0.77
			var q := p+axis*d+axis.orthogonal()*edges.randf_range(-0.78,0.78)
			if not area._free(q,false): continue
			var uv := Vector2i((q-Vector2(offset)).floor())
			if bed[uv.y*extent.x+uv.x]<115: continue
			var kind := "oats" if j==1 else "seagrape" if j==0 and edges.randf()<0.26 else "spinifex"
			var scale := edges.randf_range(0.74,1.14)*(1.0-0.116*d)
			area._detail(kind,q,scale,edges.randf_range(-0.72,0.24))
	# The eastern gateway on the classic map sits inside the tree-free
	# arena margin. Keep the entrance open and only use low, soft plants.
	if Geo.map == 0: _gate_dunes(area)
	# Reuse the region-ID channel of the GPU copy. Gameplay keeps the original
	# field, including the unmodified ID, trail, shelter and encounter masks.
	var pixels := area.field.get_data()
	for i in bed.size(): pixels[4*i] = bed[i]
	return ImageTexture.create_from_image(Image.create_from_data(extent.x,extent.y,false,Image.FORMAT_RGBA8,pixels))

func _gate_dunes(area: Springs) -> void:
	# A few hand-set runners curl around the timber posts. The detached
	# crescent has a sand channel on either side, even from overhead.
	var origin := Vector2(offset)+Vector2(0.5,0.5)
	for bank in [
		[Vector2(-396.1,818.3),-0.64,3.45,1.86],
		[Vector2(-395.9,820.4),-1.07,2.55,0.88],
		[Vector2(-394.0,811.8),0.90,1.82,0.96],
		[Vector2(-392.2,806.3),0.24,2.10,1.93],
		[Vector2(-394.2,806.1),-0.86,1.32,0.86],
		[Vector2(-391.3,808.2),-0.44,1.60,0.75],
		[Vector2(-395.6,802.9),-0.64,2.45,1.14],
		[Vector2(-394.0,803.6),0.25,1.96,1.02],
		[Vector2(-391.1,812.2),1.11,1.96,1.06],
		[Vector2(-401.3,820.1),-1.18,2.53,1.40],
		[Vector2(-397.6,821.2),-0.31,2.04,1.10],
		[Vector2(-401.3,804.2),0.46,2.91,1.56],
		[Vector2(-405.4,806.1),-0.50,2.82,1.13],
	]:
		_patch(bank[0]-origin,Vector2.from_angle(bank[1]),bank[2],bank[3],0.91)
	for root in [Vector2(-395.1,816.6),Vector2(-401.0,803.3)]:
		var dir := Vector2.from_angle(0.74 if root.y>810.0 else 2.03)
		area._detail("spinifex",root,1.52,dir.angle())
		area._detail("oats",root+dir*0.34,0.88,0.21)
		area._detail("spinifex",root-dir*0.88,0.78,1.16)
		area._detail("runner",root+dir*0.94,1.03,0.36)

func _fall(w: World,p: Vector2) -> Vector2:
	return Vector2(w.ground(p.x-3,p.y)-w.ground(p.x+3,p.y),w.ground(p.x,p.y-3)-w.ground(p.x,p.y+3))

func _axis(w: World,p: Vector2) -> Vector2:
	var slope := _fall(w,p)
	var along := slope.orthogonal().normalized()
	if along.x<0: along = -along
	var wind := Vector2(0.93,0.37)
	return wind.lerp(along,smoothstep(0.37,3.3,slope.length())*0.83).rotated(rng.randf_range(-0.44,0.44)).normalized()

func _bank(p: Vector2, axis: Vector2, length: float, width: float, strength: float) -> void:
	# Each colony starts at its shelter. Offset the two ends independently
	# so sand can reach the heart on one flank while the other branches out.
	var bend := rng.randf_range(-0.85,0.85)
	var normal := axis.orthogonal()
	var center := p-Vector2(offset)-Vector2(0.5,0.5)
	_patch(center,axis,length*0.61,width*0.93,strength)
	for side in [-1.0,1.0]:
		var reach: float = shape.randf_range(0.49,0.76)*side
		var shift := bend*reach*reach+shape.randf_range(-0.47,0.47)
		var root := center+axis*(length*reach)+normal*(width*shift)
		var dir := axis.rotated(-bend*reach*0.62+shape.randf_range(-0.33,0.33))
		_patch(root,dir,length*shape.randf_range(0.32,0.52),width*shape.randf_range(0.46,0.81),strength*0.94)
	# Smaller runners emerge in families. Leave occasional gaps between
	# their tips and the parent, especially on the open sand.
	for j in shape.randi_range(1,3):
		var side := -1.0 if shape.randf()<0.5 else 1.0
		var along := shape.randf_range(-0.73,0.73)
		var across := side*shape.randf_range(0.52,1.07)+bend*along*along
		var root := center+axis*(length*along)+normal*(width*across)
		var dir := axis.rotated(-side*shape.randf_range(0.12,0.98))
		var r := maxf(1.32,width*shape.randf_range(0.54,0.97))
		_patch(root,dir,r,r*0.48,strength*0.84)
		if r>1.7:
			var tip := root+dir*(r*shape.randf_range(0.86,1.32))+normal*(r*shape.randf_range(-0.39,0.39))
			_patch(tip,dir,r*0.43,0.81,strength*0.71)

func _patch(center: Vector2, axis: Vector2, length: float, width: float, strength: float) -> void:
	# Rasterise only the oriented bounds, in metre texels. All grass LODs
	# sample the same footprint, including the small outlying tufts.
	var bounds := axis.abs()*length+axis.orthogonal().abs()*width
	var start := Vector2i((center-bounds).ceil()).max(Vector2i.ZERO)
	var end := Vector2i((center+bounds).floor()).min(extent-Vector2i.ONE)
	for z in range(start.y,end.y+1):
		for x in range(start.x,end.x+1):
			var rel := Vector2(x,z)-center
			var u := rel.dot(axis)/length
			var v := rel.cross(axis)/width
			var d := u*u+v*v
			if d>=1.0: continue
			var i := z*extent.x+x
			var mask := strength*(1.0-smoothstep(0.045,1.0,d))
			bed[i] = maxi(bed[i],roundi(255.0*mask))
