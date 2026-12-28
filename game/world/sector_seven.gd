## Sector 7. The wind bends the upper vents eastward. New growth follows
## the damp cracks at their feet, leaving the old service roads open.
extends RefCounted
const Spire = preload("res://world/sector_spire.gd")
const KINDS := ["dead","shroom","rock"]
const REGION := Geo.B.TOXIC
const STEP := 2
var rng := RandomNumberGenerator.new()
var colonies: Array = [] # X, radius, Z
var stacks: Array[Dictionary] = []
var protected := PackedVector2Array()
var hidden := {}
var mat := ShaderMaterial.new()
var ground_map: ImageTexture
var origin := Vector2i.ZERO
var field: Image
var town: Vector2
var arena: Vector2

func plan(w: World) -> void:
	rng.seed = 72791+Geo.map
	stacks.clear()
	colonies.clear()
	hidden.clear()
	protected.clear()
	town = Geo.town(REGION).p
	arena = Geo.arena_in(REGION).p
	for pin in w.data.poi:
		var pt := Vector2(pin.p.x,pin.p.z)
		if w.biome(pt.x,pt.y)==REGION: protected.append(pt)
	# Preserve the source occupancy map and the identities of breakable props.
	w.blk = w.blk.duplicate()
	var bounds := Rect2i(Vector2i(town),Vector2i.ONE)
	for j in w.data.biome.size():
		if w.data.biome[j]!=REGION: continue
		var q := Vector2i(j%Geo.N,j/Geo.N)*4-Vector2i(1280,1280)
		if q.length_squared()<1150*1150: bounds = bounds.expand(q)
	bounds = bounds.grow(50)
	origin = bounds.position
	field = Image.create_empty(bounds.size.x/STEP+1,bounds.size.y/STEP+1,false,Image.FORMAT_RG8)
	if Geo.map==0:
		# Stepping down to the wet margin from the outer crown. The split
		# in the western ridge frames the stacks above the service road.
		for key in [
			[-94,-533,7.8,0],[-105,-545,3.9,1],[-126,-556,4.5,3],
			[-67,-491,4.9,2],[-57,-499,2.3,3],[-107,-589,9.4,2],
			[-144,-594,6.8,4],[-203,-608,10.7,0],[-216,-618,5.9,3],
			[-238,-596,6.5,1],[-285,-610,10.8,4],[-327,-558,8.3,2],
			[-278,-457,8.2,2],[-238,-427,6.1,1],[-182,-410,7.7,0],
			[-78,-405,9.7,4],[-89,-396,4.1,0],[-51,-364,7.9,2],
			[-126,-334,5.1,5],[-139,-293,6.7,4],[-53,-297,5.7,3],
			[10,-294,8.4,2],[38,-254,4.5,4],[92,-322,6.3,0],
			[-163,-677,7.3,5],[-127,-650,6.6,1],[-56,-658,7.4,2],
			[25,-628,10.7,4],[58,-667,7.8,0],[120,-637,9.2,1],
			[154,-575,7.9,5],[132,-509,6.6,2],[112,-446,5.4,0]]:
			_place(w,Vector2(key[0],key[1]),key[2],key[3])
	# Fill distant gaps on either map. Sample correlated pockets so the
	# groups alternate with broad, empty flats even after a shuffle.
	var gap := 37.0 if Geo.map==0 else 45.0
	var bank := FastNoiseLite.new()
	bank.seed = 9237+Geo.map
	bank.frequency = 0.011
	bank.fractal_octaves = 2
	for i in 580:
		if stacks.size()>=(45 if Geo.map==0 else 52): break
		var p := Vector2(origin)+Vector2(rng.randf(),rng.randf())*Vector2(bounds.size)
		if w.biome(p.x,p.y)!=REGION or bank.get_noise_2dv(p)<-0.13: continue
		if Geo.map==0 and (p.distance_to(Vector2(-88,-512))<69.0 or p.distance_to(Vector2(-67,-637))<36.0): continue
		if Geo.map==0 and Rect2(-80,-616,200,142).has_point(p): continue
		if _gap(p)<gap: continue
		_place(w,p,rng.randf_range(4.0,10.2),rng.randi_range(0,5))
	# Daughters emerge in splintered fans. Leave one face open on each.
	var mature := stacks.size()
	for i in mature:
		var core: Vector3 = colonies[i]
		var p := Vector2(core.x,core.z)
		var a := rng.randf()*TAU
		for j in rng.randi_range(2,5):
			a += rng.randf_range(0.53,1.65)
			var r := core.y*rng.randf_range(0.115,0.47)
			var q := p+Vector2.from_angle(a)*(core.y+0.81*r)*rng.randf_range(0.97,1.65)
			if _gap(q)<0.66*r: continue
			_place(w,q,r,rng.randi_range(0,5))
	# Low flanking vents above the west flats and the two approaches to
	# the runoff basin. Their seedlings can cross the gaps between vents.
	if Geo.map==0:
		for key in [
			[-119.4,-515.7,0.91,1],[-117.6,-514.9,0.45,3],
			[-108.2,-503.6,0.61,1],[-107.4,-505.2,0.34,3],
			[-111.3,-391.7,0.77,0],[-101.6,-381.6,0.54,3],
			[-101.8,-619.3,0.67,3],[-89.4,-625.8,0.48,1]]:
			var at := Vector2(key[0],key[1])
			if _gap(at)>key[2]: _place(w,at,key[2],key[3])
	_thin(w,bank)
	# One shared stain map affects soil, blades and the edge of the wash.
	for c: Vector3 in colonies:
		_stamp(Vector2(c.x,c.z),c.y)
	# The terrain program has no free texture unit on WebGL. The first
	# tile holds the 4 m geology grid. The second stores the finer stains.
	# Leave a gutter wider than the coarsest mip used by the water.
	var atlas := Image.create_empty(ceili((656+field.get_width())/16.0)*16,
			ceili(maxi(656,field.get_height())/16.0)*16,false,Image.FORMAT_RGBA8)
	var strata: Image = w.springs.blend.geology
	if strata: atlas.blit_rect(strata,Rect2i(0,0,Geo.N,Geo.N),Vector2i.ZERO)
	field.convert(Image.FORMAT_RGBA8)
	atlas.blit_rect(field,Rect2i(Vector2i.ZERO,field.get_size()),Vector2i(656,0))
	atlas.generate_mipmaps()
	ground_map = ImageTexture.create_from_image(atlas)
	mat.shader = preload("res://shaders/sector_spire.gdshader")

func _gap(p: Vector2) -> float:
	var best := 1e6
	for c: Vector3 in colonies: best = minf(best,p.distance_to(Vector2(c.x,c.z))-c.y)
	return best

func _place(w: World, p: Vector2, r: float, style: int) -> void:
	if w.biome(p.x,p.y)!=REGION or p.length()>1095.0: return
	if p.distance_to(town)<62.0+1.5*r or p.distance_to(arena)<63.0+1.5*r: return
	if p.distance_to(Geo.CITY)<Geo.CITY_R+24.0+r: return
	if Extras.road(w.data,p)<8.4+1.25*r: return
	var y := w.ground(p.x,p.y)
	if y<0.12 or w.blocked(p.x,p.y): return
	for point in protected:
		if point.distance_to(p)<12.0+1.5*r: return
	for i in 8:
		var q := p+Vector2.from_angle(i*PI/4.0)*r
		if w.blocked(q.x,q.y) or w.biome(q.x,q.y)!=REGION or absf(w.ground(q.x,q.y)-y)>r*0.57: return
	var yaw := rng.randf_range(-1.28,0.62)
	if style==3: yaw = rng.randf()*TAU
	var size := Vector3(r,r*rng.randf_range(0.86,1.15),r*rng.randf_range(0.81,1.10))
	var xf := Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),Vector3(p.x,y,p.y))
	stacks.append({"style":style,"xf":xf})
	colonies.append(Vector3(p.x,r,p.y))
	var extent := 1.03*r+0.59
	for j in range(floori((p.y-extent)/2),ceili((p.y+extent)/2)):
		for i in range(floori((p.x-extent)/2),ceili((p.x+extent)/2)):
			if p.distance_to(Vector2(2*i+1,2*j+1))<extent:
				w.blk[(j+640)*World.BLK+i+640] = 1

func _thin(w: World, bank: FastNoiseLite) -> void:
	for c in w.data.props:
		if Realms.layer(c)!=0: continue
		for kind in KINDS:
			var src: PackedFloat32Array = w.data.props[c].get(kind,PackedFloat32Array())
			for j in range(0,src.size(),6):
				var p := Vector2(src[j],src[j+2])
				if w.biome(p.x,p.y)!=REGION: continue
				var gap := _gap(p)
				var s := src[j+4]
				var score := bank.get_noise_2dv(p)+0.45*src[j+5]
				var sheltered := 1.0-smoothstep(3.0,14.0,gap)
				var threshold := 0.52 if kind=="dead" else 0.32
				if gap<s*0.66 or score+0.63*sheltered<threshold or w.blocked(p.x,p.y):
					if not hidden.has(c): hidden[c] = {}
					if not hidden[c].has(kind): hidden[c][kind] = {}
					hidden[c][kind][j/6] = true
				else:
					_stamp(p,0.85*s)
					if kind=="dead" and gap>9.0: colonies.append(Vector3(p.x,0.85*s,p.y))

func thinned(c: Vector2i, kind: String, i: int) -> bool:
	return hidden.has(c) and hidden[c].has(kind) and hidden[c][kind].has(i)

func _stamp(p: Vector2, r: float) -> void:
	var extent := 2.65*r+4.5
	var at := (p-Vector2(origin))/STEP
	var lo := Vector2i((at-Vector2.ONE*extent/STEP).floor()).max(Vector2i.ZERO)
	var hi := Vector2i((at+Vector2.ONE*extent/STEP).ceil()).min(field.get_size())
	for z in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var gap := (Vector2(x,z)-at)*STEP
			var fall := gap.length()-r*0.8
			var c := field.get_pixel(x,z)
			var d := (gap*Vector2(0.77,1.0)).length()
			field.set_pixel(x,z,Color(maxf(c.r,1.0-smoothstep(0.0,1.75+0.8*r,fall)),
					maxf(c.g,1.0-smoothstep(0.67*r,1.85*r+3.3,d)),0.0))

func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("geology",ground_map)
	material.set_shader_parameter("seep_origin",Vector2(origin))
	material.set_shader_parameter("seep_size",Vector2(field.get_size()*STEP))

func weight(w: World, eye: Vector3) -> float:
	if Geo.where(eye)!=0: return 0.0
	var p := Vector2(eye.x,eye.z)
	if not Rect2i(origin,field.get_size()*STEP).has_point(Vector2i(p)): return 0.0
	# Tent filter over the region boundary to avoid an abrupt change in fog.
	var f := (p+Vector2.ONE*1280.0)*0.25
	var value := 0.0
	for i in 5:
		for j in 5:
			var q := (f+Vector2(i-2,j-2)*3.0).clampf(0.0,Geo.N-1.001)
			var k := int(q.y)*Geo.N+int(q.x)
			var b := w.data.biome
			var a := lerpf(float(b[k]==REGION),float(b[k+1]==REGION),q.x-int(q.x))
			var d := lerpf(float(b[k+Geo.N]==REGION),float(b[k+Geo.N+1]==REGION),q.x-int(q.x))
			value += lerpf(a,d,q.y-int(q.y))*(3-absi(i-2))*(3-absi(j-2))
	return value/81.0

func build(w: World) -> void:
	var body := StaticBody3D.new()
	body.name = "MineralVents"
	body.collision_layer = 1
	body.collision_mask = 0
	w.surface.add_child(body)
	var forms := {}
	for item in stacks:
		await w.breathe()
		var style: int = item.style
		if not forms.has(style): forms[style] = await Spire.spire(w,style)
		var mesh: ArrayMesh = forms[style]
		var xf: Transform3D = item.xf
		var pillar := MeshInstance3D.new()
		pillar.mesh = mesh.get_meta("distant")
		item.node = pillar
		item.fine = mesh
		item.distance = clampf(19.0*xf.basis.x.length(),34.0,166.0)
		pillar.material_override = mat
		pillar.transform = xf
		pillar.visibility_range_end = 415.0
		w.surface.add_child(pillar)
		# Keep the crooked profile at shin height. Ignore the horns and beads
		# so a player sliding along a flange cannot snag on a small decoration.
		var shape := ConvexPolygonShape3D.new()
		var points: PackedVector3Array = mesh.get_meta("hull")
		shape.points = Transform3D(xf.basis,Vector3.ZERO)*points
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = xf.origin
		body.add_child(collision)
	_vapour(w,vapour_sources(w))

# Heavy fumes collect below the steam vents and roll downhill from the
# largest growths. Pick low banks in world space on both kinds of map.
func vapour_sources(w: World) -> Array[Vector4]:
	var banks: Array[Vector4] = []
	for item in stacks:
		var xf: Transform3D = item.xf
		var r := xf.basis.x.length()
		if r<4.4: continue
		var p := Vector2(xf.origin.x,xf.origin.z)
		var low := Vector3(0,INF,0)
		for i in 7:
			var q := p+Vector2.from_angle(i*TAU/7.0+0.18*r)*r*1.42
			if w.biome(q.x,q.y)!=REGION or Extras.road(w.data,q)<7.0: continue
			var y := maxf(0.0,w.ground(q.x,q.y))
			if y<low.y: low = Vector3(q.x,y,q.y)
		if low.is_finite(): banks.append(Vector4(low.x,low.y,low.z,1.73*r))
	var outfall := w.surface.get_node_or_null("Outfall") as Node3D
	if outfall:
		for dx in [-3.72,4.64]:
			var p := outfall.position
			banks.append(Vector4(p.x+dx,p.y,p.z,5.1))
	# The reactor's plinths sit above the yard. Place mist at their feet.
	for pin in w.data.poi:
		if pin.t!="steam" or w.biome(pin.p.x,pin.p.z)!=REGION: continue
		for j in [-1,1]:
			var q := Vector2(pin.p.x+12.0*j,pin.p.z+13.5)
			if w.biome(q.x,q.y)!=REGION: continue
			banks.append(Vector4(q.x,maxf(w.ground(q.x,q.y),0.0),q.y,19.0))
	return banks

func _vapour(w: World, banks: Array[Vector4]) -> void:
	if banks.is_empty(): return
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2,2)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = sheet
	batch.instance_count = banks.size()
	for i in banks.size():
		var b := banks[i]
		var size := Vector3(b.w,b.w*0.178,b.w)
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(size),Vector3(b.x,b.y,b.z)))
	var gas := ShaderMaterial.new()
	gas.shader = preload("res://shaders/sector_vapour.gdshader")
	var clouds := MultiMeshInstance3D.new()
	clouds.name = "SulphurVapour"
	clouds.multimesh = batch
	clouds.material_override = gas
	clouds.extra_cull_margin = 24.0
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.surface.add_child(clouds)

func update_detail(eye: Vector3) -> void:
	for item in stacks:
		if not item.has("node"): continue
		var node: MeshInstance3D = item.node
		var high: ArrayMesh = item.fine
		var d: float = item.distance
		var gap := eye.distance_squared_to(node.position)
		if node.mesh!=high and gap<d*d:
			node.mesh = high
		elif node.mesh==high and gap>(d+10.0)*(d+10.0):
			node.mesh = high.get_meta("distant")
