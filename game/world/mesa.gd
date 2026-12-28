## Wind-eroded outcrops. Coordinates and exclusion tests use the resolved map
## so a shuffled badlands keeps the same landmarks without inheriting a layout.
var pillars: Array[Vector4] = []  # x, z, footprint radius, exposed height
var strikes: PackedFloat32Array = []  # fracture direction for each outcrop
var rng := RandomNumberGenerator.new()

func _room(area: Springs, p: Vector2, r: float) -> bool:
	if not area._free(p,false) or Geo.pit(p.x,p.y)<Geo.PIT+r+14.0: return false
	var town := Geo.town(area.region)
	if p.distance_to(town.p)<town.r+12.0+r: return false
	for stop in area.stops:
		if p.distance_to(Vector2(stop.p.x,stop.p.z))<r+(16.0 if stop.t=="camp" else 8.0): return false
	var extent := ceili((r+1.5)*0.5)
	for z in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			var q := p+Vector2(x,z)*2.0
			if p.distance_squared_to(q)>(r+1.5)*(r+1.5): continue
			if not area._free(q,false): return false
	return true

func plan(w: World) -> void:
	pillars.clear()
	strikes.clear()
	rng.seed = 98237+Geo.map
	var area := w.springs.wastes
	var sites: Array[Vector2] = []
	# Widely separated skyline groups. Each group has one dominant mass,
	# eroded terraces at its foot and a few outlying fragments in the lee.
	for attempt in 650:
		var p := Vector2(area.origin)+Vector2(rng.randf()*area.size_m.x,rng.randf()*area.size_m.y)
		p = (p*0.5).floor()*2.0+Vector2.ONE
		if not area._free(p,false): continue
		var room := true
		for site in sites:
			if site.distance_squared_to(p)<83.0*83.0:
				room = false
				break
		if not room: continue
		var radius := rng.randf_range(10.8,19.4)
		if not _room(area,p,radius): continue
		var index := sites.size()
		sites.append(p)
		# A tilted fault runs through the uplands. Broad shelves survive in
		# the hollows. Only the resistant ribs rise clear of those shelves.
		var ridge := 0.20*sin(p.x*0.019)+0.25*cos(p.y*0.026)
		var exposed := smoothstep(6.0,24.0,w.ground(p.x,p.y))
		var hero := exposed+ridge>0.18
		var height := radius*rng.randf_range(3.8,6.86) if hero else minf(8.4,radius*rng.randf_range(0.40,0.73))
		pillars.append(Vector4(p.x,p.y,radius,height))
		var strike := 0.15+ridge+rng.randf_range(-0.19,0.19)
		strikes.append(strike)
		var dir := Vector2.from_angle(strike)
		for i in rng.randi_range(3,6):
			var flank := -1.0 if i%2==1 else 1.0
			var d := dir.rotated(rng.randf_range(-0.23,0.23))
			var q := p+d*(radius*flank*(0.84+0.46*i))
			q = (q*0.5).floor()*2.0+Vector2.ONE
			var r := radius*rng.randf_range(0.51,0.94)/(1.0+0.22*i)
			if not _room(area,q,r): continue
			var high := (i==0 and not hero) or (i<=1 and exposed>0.62 and index%3==0)
			var h := r*rng.randf_range(3.4,5.1) if high else minf(7.6,r*rng.randf_range(0.36,0.98))
			pillars.append(Vector4(q.x,q.y,r,h))
			strikes.append(d.angle())
		if sites.size()>=25: break
	# Rasterise the feet separately from the source building mask. Do not
	# mutate the save's baked collision data or any destructible prop slots.
	w.blk = w.blk.duplicate()
	# Stain the ground beyond the nominal footprint. Keep the path and
	# encounter channels intact, even where two talus fans merge.
	for v in pillars:
		area._stamp(Vector2(v.x,v.y),v.z*1.51+2.3,2,0.94)
		var i := int((v.x+Geo.HALF)*0.5)
		var j := int((v.y+Geo.HALF)*0.5)
		var n := ceili(v.z*0.5)
		for z in range(-n,n+1):
			for x in range(-n,n+1):
				if (x*x+z*z)*4<=v.z*v.z:
					w.blk[(j+z)*World.BLK+i+x] = 1
	area.texture.update(area.field)

func build(w: World) -> void:
	var cells := {}
	for id in pillars.size():
		await w.breathe()
		var v := pillars[id]
		var cell := Vector2i(floori(v.x/128),floori(v.y/128))
		if not cells.has(cell): cells[cell] = Mk.new()
		var m: Mk = cells[cell]
		var foot := Vector3(v.x,w.ground(v.x,v.y),v.y)
		var wide := v.w<v.z*1.9
		# Local seeds prevent a change at one foot from reshaping the valley.
		rng.seed = hash(Vector2i(v.x,v.y))+Geo.map
		var yaw := strikes[id]
		var lean := rng.randf_range(-0.23,0.28)
		_column(m,foot,v.z*0.96,v.w,yaw,wide,lean)
		# An asymmetric comb of fins follows the fault. Leave one flank
		# largely bare so the much taller peak reads as a single silhouette.
		var count := rng.randi_range(2,3) if wide else rng.randi_range(3,5)
		var first := yaw+(PI if rng.randf()<0.5 else 0.0)
		for k in count:
			var a := first+(PI if k%2 else 0.0)+k*0.56+rng.randf_range(-0.25,0.25)
			var radius := v.z*rng.randf_range(0.24,0.39)
			var reach := (v.z-radius)*rng.randf_range(0.81,0.98)
			var p := foot+Vector3(cos(a),0,sin(a))*reach
			p.y = w.ground(p.x,p.z)
			var strength := rng.randf_range(0.58,0.88) if k==0 else rng.randf_range(0.19,0.62)/(0.82+0.24*k)
			var h := v.w*strength
			_column(m,p,radius,h,yaw+rng.randf_range(-0.23,0.23),wide or (h<7.0 and h<1.65*radius),lean*1.62)
		_talus(w,m,foot,v.z,yaw)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mesa.gdshader")
	mat.set_shader_parameter("mineral",preload("res://data/ground_detail.png"))
	# Keep mesh shape owners separate from the kit's raw physics handles.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("mesa",true)
	w.surface.add_child(body)
	for m: Mk in cells.values():
		await w.breathe()
		var node := MeshInstance3D.new()
		node.mesh = m.mesh()
		node.material_override = mat
		w.surface.add_child(node)
		# The walkable caps and chiselled flanks use the actual silhouette.
		var solid := CollisionShape3D.new()
		solid.shape = node.mesh.create_trimesh_shape()
		body.add_child(solid)
	_drifts(w)

# The last ring of every needle ends below a *single* apex. A separate
# profile is reserved for the low, walkable outcrops along the fault.
const NEEDLE := [Vector2(-1.0,1.0),Vector2(0.038,0.94),Vector2(0.14,0.69),
	Vector2(0.24,0.56),Vector2(0.51,0.42),Vector2(0.72,0.30),
	Vector2(0.84,0.18),Vector2(0.963,0.047)]
const SHELF := [Vector2(-1.0,1.0),Vector2(0.16,0.99),Vector2(0.38,0.89),
	Vector2(0.69,0.81),Vector2(0.80,0.77),Vector2(0.93,0.73),Vector2(1.0,0.61)]

func _column(m: Mk, foot: Vector3, r: float, h: float, yaw: float, wide: bool, lean: float) -> void:
	var profile := SHELF if wide else NEEDLE
	var axis := Vector2.from_angle(yaw)
	var fill := rng.randf_range(0.85,1.03)
	var character := rng.randf_range(-1.0,1.0)
	var skew := rng.randf_range(0.62,0.88)
	var spokes := PackedVector2Array()
	var count := 14 if r>=7.0 else 9
	for j in count:
		var a := (j+rng.randf_range(-0.21,0.21))*TAU/count
		# Occasional deep notches split the full face into long ribs.
		var radial := rng.randf_range(0.69,0.79) if j%4==1 else rng.randf_range(0.90,1.035)
		spokes.append(Vector2(cos(a),skew*sin(a)).rotated(yaw)*radial)
	var prev := PackedVector3Array()
	var last := 0.0
	var notch := rng.randi_range(2,4)
	for layer in profile.size():
		var ring := PackedVector3Array()
		var t: Vector2 = profile[layer]
		var u := maxf(t.x,0.0)
		var spine := axis*r*lean*u*(0.18 if wide else 1.0)
		if not wide:
			# Shift the centre of successive beds without widening the summit.
			# The lee face breaks lower down than the exposed crest.
			spine += axis.orthogonal()*r*(0.081*character*sin(PI*u)+0.026*sin(3.0*PI*u))
		for j in spokes.size():
			var ray := spokes[j]
			var side := ray.dot(axis)
			var spread := t.y*r*rng.randf_range(0.97,1.03)
			# Vary the shoulder height and the slope of each exposed blade.
			# Taper the lateral cut to zero as the faces meet at the tip.
			var rise := 0.12*character*side+0.045*sin(j*1.75+foot.z)
			if not wide:
				var wear := sin(j*1.43+foot.x*0.23+layer*1.67)
				spread *= 1.0+smoothstep(0.04,0.30,u)*(0.28*character+0.13*side+0.117*wear)
				rise *= 2.7*u*(1.0-u)
			else:
				rise *= u
			var y := h*(u+rise) if layer>0 else -maxf(4.0,r*0.83)
			var offset := ray*spread+spine
			ring.append(foot+Vector3(offset.x,y,offset.y))
		if not prev.is_empty():
			# A single interrupted undercut at the softer, recessed stratum.
			if layer==notch and r>3.7:
				var toe := PackedVector3Array()
				var lip := PackedVector3Array()
				for j in ring.size():
					var f := 0.54+0.14*sin(1.24*j+foot.z)
					var inset := spokes[j]*r*(0.036+0.027*sin(foot.z+1.34*j))
					toe.append(prev[j].lerp(ring[j],f)-Vector3(inset.x,0,inset.y))
					lip.append(prev[j].lerp(ring[j],f+0.064))
				var bed := lerpf(last,u,0.54)
				_faces(m,prev,toe,fill*0.94,bed,0.36)
				_faces(m,toe,lip,fill*0.83,bed,0.12)
				prev = lip
			_faces(m,prev,ring,fill,u,0.77 if layer==profile.size()-1 else 0.53)
		prev = ring
		last = u
	if wide:
		_cap(m,prev,Color(fill,1,0.93))
	else:
		var tip := foot+Vector3(axis.x*r*lean,h,axis.y*r*lean)
		for j in prev.size():
			m.tri(tip,prev[j-1],prev[j],Color(fill,1,0.89))

# Keep the hard silhouette of the fracture, but light the two triangles
# of each chisel plane together. G is the local height, B the exposed edge.
func _faces(m: Mk, lo: PackedVector3Array, hi: PackedVector3Array, fill: float, level: float, edge: float) -> void:
	for j in hi.size():
		var c := fill*(0.73+0.23*level+0.05*cos(j*4.8))
		var i := m.n.size()
		m.quad(lo[j-1],lo[j],hi[j],hi[j-1],Color(c,level,edge))
		var plane := (m.n[i]+m.n[i+3]).normalized()
		for k in range(i,i+6):
			m.n[k] = m.n[k].lerp(plane,0.88).normalized()

func _cap(m: Mk, ring: PackedVector3Array, col: Color) -> void:
	var centre := Vector3.ZERO
	for v in ring: centre += v
	centre /= float(ring.size())
	for j in ring.size():
		m.tri(centre,ring[j-1],ring[j],col)

# Short fans of tilted capstone break the line where a shaft reaches sand.
# Seat each shard in the final heightfield, within the reserved footprint.
func _talus(w: World, m: Mk, foot: Vector3, radius: float, yaw: float) -> void:
	if radius<4.6: return
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(foot.x,foot.z))
	for group in r.randi_range(2,4):
		var angle := yaw+group*2.4+r.randf_range(-0.6,0.6)
		var size := radius*r.randf_range(0.17,0.28)
		for k in r.randi_range(3,6):
			var d := Vector2.from_angle(angle+k*0.147)
			var span := size/(1.0+k*0.41)
			var centre := Vector2(foot.x,foot.z)+d*(radius-span)*r.randf_range(0.87,1.0)
			var pivot := Vector3(centre.x,w.ground(centre.x,centre.y),centre.y)
			var rise := r.randf_range(0.41,1.49)*span
			var lo := PackedVector3Array()
			var bevel := PackedVector3Array()
			var cap := PackedVector3Array()
			for j in 6:
				var a := (j+r.randf_range(-0.16,0.16))*TAU/6.0
				var ray := (d*cos(a)*0.67+d.orthogonal()*sin(a))*span*r.randf_range(0.82,1.0)
				var v := Vector3(ray.x,0,ray.y)
				var y := rise*(0.94-0.29*cos(a))
				lo.append(pivot+v-Vector3.UP*maxf(1.2,span))
				bevel.append(pivot+v*0.85+Vector3.UP*y*0.79)
				cap.append(pivot+v*0.62+Vector3.UP*y)
			_faces(m,lo,bevel,0.89,0.2,0.43)
			_faces(m,bevel,cap,0.97,0.48,0.73)
			_cap(m,cap,Color(0.91,0.48,0.74))

# One shared, non-colliding strip batch for all windblown sand. Start below
# grade so the wisps never acquire a hard bottom edge where the terrain dips.
var drift_mat := ShaderMaterial.new()
var drift_node: MeshInstance3D

func wind(strength: float) -> void:
	if not drift_node: return
	drift_node.visible = strength>0.005
	if drift_node.visible: drift_mat.set_shader_parameter("strength",strength)

func _drifts(w: World) -> void:
	var m := Mk.new()
	var windward := RandomNumberGenerator.new()
	windward.seed = 5814+Geo.map
	for v in pillars:
		if v.z<8.6: continue
		var p := Vector2(v.x,v.y)
		var dir := Vector2.from_angle(windward.randf_range(-0.20,0.76))
		var span := windward.randf_range(46,83)
		var rise := windward.randf_range(5.5,12.2)
		var salt := windward.randf()
		var start := p+dir.orthogonal()*v.z*(1.0 if salt<0.5 else -1.0)
		var low := Vector3.ZERO
		var high := Vector3.ZERO
		for j in 11:
			var t := 0.1*j
			var q := start+dir*span*t
			var a := Vector3(q.x,w.ground(q.x,q.y)-0.25*rise,q.y)
			var b := a+Vector3.UP*rise
			if j>0:
				var offset := m.v.size()
				m.quad(low,a,b,high,Color(t,0,salt))
				m.c[offset] = Color(t-0.1,0,salt)
				m.c[offset+2] = Color(t,1,salt)
				m.c[offset+3] = m.c[offset]
				m.c[offset+4] = m.c[offset+2]
				m.c[offset+5] = Color(t-0.1,1,salt)
			low = a
			high = b
	drift_mat.shader = preload("res://shaders/sand_drift.gdshader")
	drift_node = MeshInstance3D.new()
	drift_node.mesh = m.mesh()
	drift_node.material_override = drift_mat
	drift_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.surface.add_child(drift_node)
	wind(0.0)
