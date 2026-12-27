class_name ZenDrifts
## Sweeps of flowering grass, painted along the shelves on the classic map.
## Each knot is (east, south, half width) in metres. Leave the upper woods,
## the centre of the village and the long far banks mostly green.
const SWEEPS := [
	# West pasture and the little channels around the herd.
	[Vector3(-1008,-351,34), Vector3(-923,-388,48), Vector3(-854,-465,24)],
	[Vector3(-897,-497,10), Vector3(-834,-482,17), Vector3(-785,-467,30), Vector3(-715,-492,19), Vector3(-707,-538,8)],
	[Vector3(-794,-381,19), Vector3(-784,-413,10)],
	[Vector3(-956,-575,23), Vector3(-857,-589,36), Vector3(-809,-628,15)],
	[Vector3(-889,-660,24), Vector3(-817,-685,38), Vector3(-734,-668,13)],
	# Inland approaches. Two staggered drifts across the road.
	[Vector3(-772,-569,12), Vector3(-720,-591,30), Vector3(-657,-606,14)],
	[Vector3(-655,-490,15), Vector3(-598,-494,27), Vector3(-564,-563,14)],
	[Vector3(-611,-647,13), Vector3(-572,-678,30), Vector3(-571,-722,18)],
	[Vector3(-766,-787,18), Vector3(-664,-755,31), Vector3(-624,-785,10)],
	# The long diagonal beneath the flowering cherries, split by a green glade.
	[Vector3(-490,-632,11), Vector3(-504,-697,27), Vector3(-480,-757,29), Vector3(-395,-780,12)],
	[Vector3(-451,-681,9), Vector3(-409,-706,21), Vector3(-343,-678,16)],
	[Vector3(-701,-864,30), Vector3(-596,-845,37), Vector3(-559,-787,9)],
	[Vector3(-498,-957,46), Vector3(-510,-873,21), Vector3(-449,-832,19)],
	# The pagoda meadow opens towards the arena and the eastern strand.
	[Vector3(-361,-751,16), Vector3(-309,-777,27), Vector3(-285,-837,17)],
	[Vector3(-413,-856,9), Vector3(-368,-892,22), Vector3(-300,-910,12)],
	[Vector3(-412,-1018,24), Vector3(-307,-985,38), Vector3(-243,-1001,18)],
	[Vector3(-247,-719,23), Vector3(-196,-777,37), Vector3(-195,-828,14)],
	[Vector3(-236,-865,10), Vector3(-171,-924,25), Vector3(-91,-912,32)],
	[Vector3(-112,-782,8), Vector3(-64,-757,19), Vector3(16,-797,29)],
	[Vector3(-164,-1043,15), Vector3(-85,-1010,26), Vector3(0,-1026,30)]
]
const STEP := 4

static func bake(area: Springs) -> ImageTexture:
	# Anchor the brush to the same pair of landmarks on shuffled maps.
	var town: Vector2 = Geo.town(area.region).p
	var axis: Vector2 = area.arena.p-town
	var scale := axis.length()/Vector2(335,-344).length()
	var angle := Vector2(335,-344).angle_to(axis)
	var size := (area.size_m+Vector2i.ONE*(STEP-1))/STEP
	var wash := Image.create_empty(size.x,size.y,false,Image.FORMAT_L8)
	for line: Array in SWEEPS:
		var last := Vector2.ZERO
		var width := 0.0
		for knot: Vector3 in line:
			var offset := Vector2(knot.x+632,knot.y+569).rotated(angle)*scale
			var p := (town+offset-Vector2(area.origin))/STEP
			var radius := knot.z*sqrt(scale)/STEP
			if width>0.0: _stroke(wash,last,p,width,radius)
			last = p
			width = radius
	wash.resize(area.size_m.x,area.size_m.y,Image.INTERPOLATE_BILINEAR)
	# Only the GPU copy packs canopy clearance into the existing mowing
	# channel. B is now the wash, shared by terrain, blades and the radar.
	var src := area.field.get_data()
	var ink := wash.get_data()
	for i in ink.size():
		var k := i*4
		src[k+3] += int((255-src[k+3])*src[k+2]*0.54/255.0)
		src[k+2] = ink[i]
		# Extend the low end of the path mask beyond the last trail
		# stamp. Only the render copy changes. 40/255 is below the
		# minimap threshold, and no extended pixel can seed another.
		if src[k+1]>40 and src[k+1]<175:
			_feather(src,area.size_m,i,src[k+1])
	# Let the taller blades dip beneath the white flower heads. Apply the
	# clearance to the render copy only, leaving paths and terrain intact.
	for kind in ["cotton","spirea","iris"]:
		for group: Array in area.details.get(kind,{}).values():
			for xf: Transform3D in group:
				var p := Vector2(xf.origin.x,xf.origin.z)-Vector2(area.origin)
				var strength := clampf(1.0-0.54*xf.basis.y.length(),0.32,0.65)
				for y in range(maxi(0,int(p.y)-1),mini(area.size_m.y,int(p.y)+2)):
					for x in range(maxi(0,int(p.x)-1),mini(area.size_m.x,int(p.x)+2)):
						var gap := p.distance_squared_to(Vector2(x+0.5,y+0.5))
						var alpha := (y*area.size_m.x+x)*4+3
						src[alpha] = maxi(src[alpha],roundi(255.0*strength*(1.0-smoothstep(0.2,2.25,gap))))
	return ImageTexture.create_from_image(Image.create_from_data(area.size_m.x,area.size_m.y,false,Image.FORMAT_RGBA8,src))

static func _feather(src: PackedByteArray, size: Vector2i, i: int, profile: int) -> void:
	var x := i%size.x
	var y := i/size.x
	# Invert the 3.45 m trail parabola, then fall by 12 levels per
	# metre in the outer grass. See zen_verge for the inverse.
	var end := 40.0-12.0*3.45*(sqrt(1.0-40.0/255.0)-sqrt(1.0-profile/255.0))
	for z in range(maxi(0,y-3),mini(size.y,y+4)):
		for u in range(maxi(0,x-3),mini(size.x,x+4)):
			var k := (z*size.x+u)*4+1
			if src[k]>=40: continue
			var v := roundi(end-12.0*sqrt((x-u)*(x-u)+(y-z)*(y-z)))
			if v>src[k]: src[k] = v

static func _stroke(wash: Image, a: Vector2, b: Vector2, ra: float, rb: float) -> void:
	var extent := ceili(maxf(ra,rb))+5
	var rect := Rect2i(Vector2i(a),Vector2i.ONE).expand(Vector2i(b)).grow(extent)
	rect = rect.intersection(Rect2i(Vector2i.ZERO,wash.get_size()))
	var d := b-a
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var v := Vector2(x+0.5,y+0.5)-a
			var t := clampf(v.dot(d)/d.length_squared(),0.0,1.0)
			var margin := lerpf(ra,rb,t)-(v-t*d).length()
			var value := smoothstep(-4.3,3.6,margin)
			if value>wash.get_pixel(x,y).r: wash.set_pixel(x,y,Color(value,value,value))
