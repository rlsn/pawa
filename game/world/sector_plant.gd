## The original cooling towers are baked into the classic map, but move with
## the reactor on shuffled maps. Find their three steam mouths and retain the
## solid 26 m square foundations, occupancy and point-of-interest identities.
extends RefCounted
const STEEL := Color("577f90")
const IRON := Color("385c73")
const ZINC := Color("b4c8c7")
const TILE := Color("519694")
const RUST := Color("ca7958")
const RED := Color("d66a4e")
const IVORY := Color("efe2c8")
const BRASS := Color("e5aa58")
const CAUTION := Color(0.95,0.72,0.34,0.23)
const PANEL := Color(0.46,0.635,0.67,0.78)
const LAMP := Color(1.0,0.70,0.31,0.0)
const GLASS := Color(0.27,0.84,0.71,0.0)
const BEACON := Color(1.0,0.17,0.09,0.06)
const Y := Vector3.UP

var mat := ShaderMaterial.new()
var body := StaticBody3D.new()
var m := Mk.new()
var vents := PackedVector4Array()
var anchors := PackedVector3Array()
var spare := PackedVector2Array()
var objects := PackedVector2Array()

static func build(w: World) -> void:
	var plant = new()
	plant._assemble(w)

func _assemble(w: World) -> void:
	var towers := PackedVector3Array()
	for pin in w.data.poi:
		if pin.t!="steam": continue
		var p: Vector3 = pin.p
		var cell := Vector2i(floori(p.x/Geo.CELL),floori(p.z/Geo.CELL))
		var parts: Dictionary = w.data.kit.get(cell,{})
		var shells: PackedFloat32Array = parts.get("tower",PackedFloat32Array())
		var found := false
		for i in range(0,shells.size(),20):
			if shells[i+3]==p.x and shells[i+11]==p.z and shells[i+5]==50.0:
				parts.tower = shells.slice(0,i)+shells.slice(i+20)
				if parts.tower.is_empty(): parts.erase("tower")
				found = true
				break
		if not found: continue # volcano
		var caps: PackedFloat32Array = parts.get("cyl",PackedFloat32Array())
		for i in range(0,caps.size(),20):
			if caps[i+3]==p.x and caps[i+11]==p.z and caps[i]==23.0:
				parts.cyl = caps.slice(0,i)+caps.slice(i+20)
				if parts.cyl.is_empty(): parts.erase("cyl")
				break
		towers.append(p-Y*47.0)
	if towers.is_empty():
		body.free()
		return
	body.name = "Refinery"
	body.collision_layer = 1
	body.collision_mask = 0
	w.surface.add_child(body)
	mat.shader = preload("res://shaders/sector_plant.gdshader")
	mat.set_shader_parameter("grain",preload("res://data/ground_detail.png"))
	for i in towers.size():
		_cooling_tower(i)
		_tower_collider(w,towers[i])
		_flush(w,towers[i])
		var p := towers[i]+Y*47.0
		vents.append(Vector4(p.x,p.y,p.z,0))
		anchors.append(towers[i])
	if towers.size()==3: _works(w,towers[1])
	_pressure_vessels(w)
	_outfall(w,towers[0])
	_flush(w,Vector3.ZERO)
	_exhaust(w)

func _outfall(w: World, base: Vector3) -> void:
	# The south apron of the west tower has a shallow natural hollow.
	# Only pour into a basin with a raised rim, never over a road.
	var pool := base+Vector3.BACK*17.0
	pool.y = w.ground(pool.x,pool.z)+0.26
	if pool.y<0.4 or base.y-pool.y<0.52 or base.y-pool.y>3.0: return
	for dx in range(-15,16):
		if w.ground(pool.x+dx,pool.z+8)<pool.y: return
	for dz in range(-4,9):
		if w.ground(pool.x-15,pool.z+dz)<pool.y or w.ground(pool.x+15,pool.z+dz)<pool.y: return
	if Extras.road(w.data,Vector2(pool.x,pool.z))<17.0: return
	var fluid := Mk.new()
	fluid.quad(Vector3(-15,0,-4),Vector3(15,0,-4),Vector3(15,0,8),Vector3(-15,0,8),Color.BLACK)
	for i in 2:
		var r := 1.24 if i==1 else 0.87
		var dx := 4.64 if i==1 else -3.72
		var lip := base+Vector3(dx,2.8 if i==1 else 2.29,14.63)
		m.at(lip,Vector3(PI*0.5,0,0))
		_round(-Y*0.84,r,r,1.68,TILE,40)
		_round(-Y*1.21,r*1.27,r*1.27,0.34,STEEL,40)
		_round(-Y*0.93,r*1.24,r*1.06,0.24,ZINC,40)
		_round(-Y*0.53,r*1.04,r*1.04,0.09,BRASS,40)
		_round(-Y*0.15,r*1.19,r*1.19,0.33,STEEL,40)
		_round(Y*0.04,r*1.19,r*1.11,0.12,BRASS,40)
		_round(Y*0.11,r*0.987,r*0.929,0.06,ZINC,40)
		_round(Y*0.145,r*0.90,r*0.90,0.034,IRON,40)
		m.torus(Y*0.158,r*0.856,0.033,Color(0.40,0.82,0.58,0.0),32,5)
		for j in 12:
			var angle := j*TAU/12.0
			m.cyl(Vector3(cos(angle)*r*1.055,0.12,sin(angle)*r*1.055),0.065,0.065,0.09,IVORY,6)
		var pipe := CylinderShape3D.new()
		pipe.height = 1.81
		pipe.radius = r
		var nozzle := _shape(lip-Vector3.BACK*0.78,pipe)
		nozzle.rotation.x = PI*0.5
		var mouth := lip-pool-Y*r*0.40
		var prev := PackedVector3Array()
		for k in 19:
			var t := k/18.0
			var section := Vector3(0,-mouth.z,2.0*(mouth.y+0.48)*t).normalized()
			var axis := Vector3(dx,mouth.y-(mouth.y+0.48)*t*t,mouth.z*(1.0-t))
			var ring := PackedVector3Array()
			for j in 21:
				var a := j*TAU/20.0
				var spread := r*(0.84-0.25*t+0.062*sin(a*3.0+t*4.3))
				ring.append(axis+spread*(Vector3.RIGHT*cos(a)+section*0.58*sin(a)))
				if j>0 and k>0: fluid.quad(prev[j-1],ring[j-1],ring[j],prev[j],Color(0.5,0.0,0.0))
			prev = ring
		for j in 22:
			var ph := j/22.0
			var u := Vector3.RIGHT.rotated(Y,ph*TAU)
			var center := Vector3(dx,-0.07,0)+u*0.42*r
			fluid.ball(center,Vector3(0.093,0.13,0.093)*(0.51+0.23*(j%4)),Color(1,ph,fposmod(j*0.627+i*0.32,1.0)),5,3)
	var effluent := ShaderMaterial.new()
	effluent.shader = preload("res://shaders/sector_plant_outfall.gdshader")
	effluent.set_shader_parameter("grain",preload("res://data/ground_detail.png"))
	var flow := MeshInstance3D.new()
	flow.name = "Outfall"
	flow.mesh = fluid.mesh()
	flow.material_override = effluent
	flow.position = pool
	flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.surface.add_child(flow)

func _pressure_vessels(w: World) -> void:
	# Keep every piece of cover in the boss arena in place. Their yellow
	# cylinders become a ring of pressure vessels fed by the refinery.
	var arena := Geo.arena("meltdown")
	for c in w.data.kit:
		if Realms.layer(c)!=0 or (Realms.corner(c)+Vector2.ONE*64.0).distance_to(arena.p)>155.0: continue
		var parts: Dictionary = w.data.kit[c]
		var src: PackedFloat32Array = parts.get("cyl",PackedFloat32Array())
		for i in range(src.size()-20,-1,-20):
			if not is_equal_approx(src[i+5],2.8) or src[i+16]!=3.0: continue
			var p := Vector3(src[i+3],src[i+7],src[i+11])
			var offset := Vector2(p.x,p.z)-Vector2(arena.p)
			if absf(offset.length()-(arena.r-3.0))>0.1: continue
			src = src.slice(0,i)+src.slice(i+20)
			m.at(p,Y*(-offset.angle()))
			m.cyl(Y*(-0.07),1.16,1.16,2.50,BRASS,12)
			m.cyl(Y*(-0.24),1.18,1.18,0.58,CAUTION,12,false)
			m.cyl(Y*1.18,1.19,0.86,0.28,ZINC,12)
			m.cyl(Y*1.34,0.58,0.58,0.12,STEEL,12)
			for y in [-1.28,1.01]:
				m.cyl(Y*y,1.23,1.23,0.24,IRON,12)
			for side in [-1.0,1.0]:
				m.box(Vector3(1.17*side,0.55,0),Vector3(0.17,0.66,0.48),STEEL)
				m.box(Vector3(1.26*side,0.55,0),Vector3(0.05,0.35,0.21),GLASS)
		if src.is_empty(): parts.erase("cyl")
		else: parts.cyl = src

func _flush(w: World, at: Vector3) -> void:
	if m.v.is_empty(): return
	var node := MeshInstance3D.new()
	node.mesh = m.mesh()
	node.material_override = mat
	node.position = at
	w.surface.add_child(node)
	m = Mk.new()

func _beam(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var xf := m.xf
	m.xf = xf*Transform3D(Basis(Quaternion(Y,a.direction_to(b))),(a+b)*0.5)
	m.box(Vector3.ZERO,Vector3(r,a.distance_to(b),r),col)
	m.xf = xf

func _radius(t: float) -> float:
	return 9.13*sqrt(1.0+2.57*(t-0.713)*(t-0.713))

func _round(p: Vector3, a: float, b: float, h: float, paint: Color, sides: int, caps := true) -> void:
	# Replace only the side normals of the lathe. Flat end plates retain
	# a hard crease at their edge, the sides light continuously.
	var idx := m.n.size()
	m.cyl(p,a,b,h,paint,sides,caps)
	var lean := (a-b)/h
	var u := m.xf.basis*Vector3(1,lean,0).normalized()
	for j in sides:
		var phi := TAU*(j+1)/sides
		var v := m.xf.basis*Vector3(cos(phi),lean,sin(phi)).normalized()
		m.n[idx] = u
		m.n[idx+1] = v
		m.n[idx+2] = v
		m.n[idx+3] = u
		m.n[idx+4] = v
		m.n[idx+5] = u
		u = v
		idx += 12 if caps else 6

func _cooling_tower(index: int) -> void:
	# Intake galleries, reinforced throat and obstruction lights.
	m.box(Vector3(0,-1.3,0),Vector3(26,12.6,26),PANEL)
	m.box(Y*4.94,Vector3(26.35,0.43,26.35),STEEL)
	for i in 4:
		m.at(Vector3.ZERO,Y*(PI*0.5*i))
		m.box(Vector3(0,2.96,13),Vector3(20.8,2.74,0.27),IRON)
		for j in 5:
			m.box(Vector3(0,1.93+j*0.5,13.2),Vector3(20.75,0.19,0.27),STEEL)
		for j in 7:
			m.box(Vector3(3.77*(j-3),-0.99,13.1),Vector3(0.29,11.76,0.48),ZINC)
		m.box(Vector3(-9.6,4.98,13.2),Vector3(6.7,0.49,0.17),CAUTION)
		m.box(Vector3(9.63,4.51,13.3),Vector3(2.91,0.15,0.19),GLASS)
	m.at()
	_round(Y*6.93,12,12,4.0,IRON,48,false)
	_round(Y*5.16,14.17,14.17,0.42,STEEL,48)
	for k in 24:
		var u := Vector3(cos(k*TAU/24),0,sin(k*TAU/24))
		var v := u.rotated(Y,TAU/24)
		_beam(u*13.66+Y*5.32,v*13.02+Y*8.77,0.39,ZINC)
		_beam(v*13.66+Y*5.32,u*13.02+Y*8.77,0.31,STEEL)
	_round(Y*8.69,14.18,14.18,0.49,STEEL,64)
	_round(Y*9.0,14.14,13.79,0.23,ZINC,64,false)
	var tint := Color(0.83,0.82,0.70,0.40) if index!=2 else Color(0.71,0.75,0.71,0.46)
	var prev := _radius(0.0)
	for k in 12:
		var t := (k+1.0)/12.0
		var radius := _radius(t)
		_round(Y*(8.82+3.12*(k+0.5)),prev,radius,3.12,tint,64,false)
		prev = radius
	# Match the subdivisions of the shell and clear its flared rim.
	_round(Y*45.12,9.93,10.23,1.78,RUST if index!=1 else TILE,64,false)
	_round(Y*46.38,10.41,10.41,0.84,STEEL,64)
	m.cyl(Y*46.83,10.24,10.24,0.16,IRON,32)
	m.cyl(Y*46.96,9.48,9.48,0.13,Color(0.16,0.58,0.42,0),32)
	for i in 8:
		m.at(Vector3.ZERO,Y*(TAU*i/8.0))
		m.box(Vector3(0,46.87,10.08),Vector3(0.31,1.74,0.31),IRON)
		if i%2==0: m.box(Vector3(0,47.91,10.08),Vector3(0.44,0.53,0.44),BEACON)

func _works(w: World, hub: Vector3) -> void:
	# Equipment sites in metres from the central cooling tower. Check them
	# again after terrain refinement, including roads and camps on new maps.
	var origin := Vector2(hub.x,hub.z)
	for pin in w.data.poi:
		var p := Vector2(pin.p.x,pin.p.z)
		if p.distance_to(origin)<155.0: spare.append(p)
	for c in w.data.props:
		if Realms.layer(c)!=0 or (Realms.corner(c)+Vector2.ONE*64.0).distance_to(origin)>240.0: continue
		for kind in w.data.props[c]:
			var src: PackedFloat32Array = w.data.props[c][kind]
			for k in range(0,src.size(),6):
				if not w.sector.thinned(c,kind,k/6): objects.append(Vector2(src[k],src[k+2]))
	w.blk = w.blk.duplicate()
	_rack(anchors[0],anchors[1])
	_rack(anchors[1],anchors[2])
	for spec in [
			["stack",-64,-45,4.2,64],["stack",-14,-73,4.6,84],
			["stack",79,-42,4.0,72],["stack",19,-43,3.4,55],
			["tank",-85,-9,9.5,10.4],["tank",40,-54,8.5,16],
			["tank",-62,14,6.1,11],["tank",-35,-92,6.8,15],
			["column",-27,11,4.8,32],["column",-21,-39,5.9,41],
			["column",61,-76,6.0,37],["column",77,-20,4.8,26]]:
		var p := origin+Vector2(spec[1],spec[2])
		var r: float = spec[3]
		var h: float = spec[4]
		if not _free(w,p,r): continue
		var base := Vector3(p.x,w.ground(p.x,p.y),p.y)
		m.at(base)
		match spec[0]:
			"stack": _stack(base,r,h)
			"tank": _tank(r,h)
			"column": _column(r,h)
		_foundation(w,base,r,h,spec[0])
		var nearest := anchors[0]
		for other in anchors:
			if base.distance_squared_to(other)<base.distance_squared_to(nearest): nearest=other
		if base.distance_to(nearest)<62.0: _rack(base,nearest)
		anchors.append(base)

func _free(w: World, p: Vector2, r: float) -> bool:
	if w.biome(p.x,p.y)!=Geo.B.TOXIC or Extras.road(w.data,p)<r+8.0: return false
	if p.distance_to(Geo.arena("meltdown").p)<63.0+r or p.distance_to(Geo.town(Geo.B.TOXIC).p)<63.0+r: return false
	for pin in spare:
		if p.distance_to(pin)<r+10.0: return false
	for item in objects:
		if p.distance_to(item)<r+1.9: return false
	var h := w.ground(p.x,p.y)
	for x in range(-ceili(r),ceili(r)+2,2):
		for z in range(-ceili(r),ceili(r)+2,2):
			var q := p+Vector2(x,z)
			var floor_y := w.ground(q.x,q.y)
			if floor_y<0.18 or absf(floor_y-h)>3.4 or w.blocked(q.x,q.y): return false
	return true

func _shape(pos: Vector3, shape: Shape3D, yaw := 0.0) -> CollisionShape3D:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = pos
	collider.rotation.y = yaw
	body.add_child(collider)
	return collider

func _drum(base: Vector3, r: float, lo: float, hi: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = hi-lo
	_shape(base+Y*((lo+hi)*0.5),shape)

func _taper(base: Vector3, r0: float, r1: float, lo: float, hi: float) -> void:
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for j in 16:
		var v := Vector3.RIGHT.rotated(Y,TAU*j/16)
		pts.append(v*r0+Y*lo)
		pts.append(v*r1+Y*hi)
	shape.points = pts
	_shape(base,shape)

func _tower_collider(w: World, p: Vector3) -> void:
	# Trim just the three old boxes down to the plinth. A single tall box
	# would stop shots several metres outside the neck of the cooling tower.
	var boxes := w.data.boxes
	for i in range(0,boxes.size(),7):
		if boxes[i]!=p.x or boxes[i+2]!=p.z: continue
		if boxes[i+3]!=26.0 or boxes[i+4]!=50.0 or boxes[i+5]!=26.0: continue
		boxes[i+1] = p.y-1.3
		boxes[i+4] = 12.6
		break
	_drum(p,13.66,5.0,8.82)
	for k in 4:
		_taper(p,_radius(k*0.25),_radius((k+1)*0.25),8.82+9.36*k,8.82+9.36*(k+1))
	_drum(p,10.41,46.26,47.0)

func _foundation(w: World, base: Vector3, r: float, h: float, kind: String) -> void:
	match kind:
		"stack":
			_drum(base,r,-5.0,11.82)
			_taper(base,r*0.59,r*0.31,11.82,h+0.35)
		"tank":
			_drum(base,r,-5.0,h)
			_taper(base,r,0.21*r,h,h+1.77)
		"column":
			_drum(base,r,-5.0,8.64)
			_drum(base,r*0.68,8.64,h+0.75)
			for i in range(1,4):
				var deck := 8.64+(h-9.0)*i/3.0
				_drum(base,r,deck-0.15,deck+0.15)
	var p := Vector2(base.x,base.z)
	for j in range(floori((p.y-r-1)*0.5),ceili((p.y+r+1)*0.5)):
		for i in range(floori((p.x-r-1)*0.5),ceili((p.x+r+1)*0.5)):
			if p.distance_to(Vector2(2*i+1,2*j+1))<r+0.8: w.blk[(j+640)*World.BLK+i+640] = 1

func _rack(a: Vector3, b: Vector3) -> void:
	# A clear span. The elevated deck and the pipe bank share a collider,
	# leaving the space beneath open for players, vehicles and enemies.
	var mid := (a+b)*0.5
	mid.y = maxf(a.y,b.y)+9.3
	var yaw := atan2(a.z-b.z,b.x-a.x)
	var span := Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))
	var shape := BoxShape3D.new()
	shape.size = Vector3(span,2.27,2.85)
	_shape(mid+Y*0.83,shape,yaw)
	m.at(mid,Y*yaw)
	var xf := m.xf
	m.box(Vector3.ZERO,Vector3(span,0.36,2.85),STEEL)
	var count := ceili(span/4.0)
	for s in [-1.0,1.0]:
		m.box(Vector3(0,1.8,1.35*s),Vector3(span,0.24,0.24),RUST)
		for j in count:
			var x := span*(j*1.0/count-0.5)
			_beam(Vector3(x,0.1+1.64*(j%2),1.35*s),Vector3(x+span/count,1.74-1.64*(j%2),1.35*s),0.17,ZINC)
	for j in 2:
		m.xf = xf*Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(0,0.98,j*1.13-0.56))
		m.cyl(Vector3.ZERO,0.49,0.49,span,BRASS if j==0 else TILE,8,false)
		for t in range(1,count,2):
			m.cyl(Y*(span*(t*1.0/count-0.5)),0.57,0.57,0.22,IRON,8)
	m.at()

func _stack(base: Vector3, r: float, h: float) -> void:
	_round(Y*3.0,r,r,16.0,PANEL,40)
	_round(Y*7.4,r+0.08,r+0.08,0.94,CAUTION,32,false)
	_round(Y*11.42,r,r*0.59,0.89,STEEL,24)
	var start := r*0.59
	for i in 8:
		var end := r*(0.59-0.035*(i+1))
		var segment := (h-11.82)/8.0
		_round(Y*(11.82+segment*(i+0.5)),start,end,segment,IVORY if i%2==0 else RED,32,false)
		if i in [1,4,6]: _gallery(11.82+segment*(i+1),end+0.76)
		start = end
	_round(Y*h,start+0.18,start+0.18,0.69,IRON,32)
	m.box(Vector3(0,h+0.66,start),Vector3(0.44,0.74,0.44),BEACON)
	vents.append(Vector4(base.x,base.y+h,base.z,1.0))

func _gallery(y: float, r: float) -> void:
	_round(Y*y,r,r,0.31,STEEL,24)
	_round(Y*(y+1.07),r,r,0.12,BRASS,32,false)
	for k in 8:
		var a := TAU*k/8.0
		m.box(Vector3(r*cos(a),y+0.55,r*sin(a)),Vector3(0.12,1.15,0.12),IRON)

func _tank(r: float, h: float) -> void:
	_round(Y*((h-5)*0.5),r,r,h+5,Color(0.72,0.79,0.76,0.59),48)
	_round(Y*(h-3),r+0.06,r+0.06,2.64,RUST,48,false)
	for y in [1.5,h-4.7,h-1.23]:
		_round(Y*y,r+0.18,r+0.18,0.31,STEEL,48)
	_round(Y*(h+0.6),r,0.65*r,1.22,ZINC,48)
	_round(Y*(h+1.48),0.65*r,0.21*r,0.58,STEEL,48)
	_round(Y*(h+2.0),1.18,1.18,0.6,BRASS,12)
	for s in [-1.0,1.0]:
		_round(Vector3(-r-0.09,h*0.5,s*0.96),0.21,0.21,h,TILE,8)
		m.box(Vector3(s*0.69,h*0.5,r+0.28),Vector3(0.13,h+1.45,0.16),BRASS)
	for i in ceili(h/0.65):
		m.box(Vector3(0,i*0.65,r+0.28),Vector3(1.38,0.09,0.11),IRON)

func _column(r: float, h: float) -> void:
	_round(Y*1.8,r,r,13.6,STEEL,24)
	_round(Y*6.96,r+0.04,r+0.04,0.68,CAUTION,32,false)
	_round(Y*((h+8.45)*0.5),r*0.68,r*0.68,h-8.45,Color(0.49,0.66,0.68,0.60),32)
	_round(Y*(h+0.48),r*0.68,0.96,1.04,IVORY,32)
	_round(Y*(h+1.35),0.97,0.97,0.73,RUST,12)
	for i in 4: _gallery(8.64+(h-9.0)*i/3.0,r)
	for i in 4:
		var a := PI*0.5*i
		var pos := Vector3(r*cos(a),0,r*sin(a))*0.81
		_round(pos+Y*(h*0.5+2.5),0.31,0.31,h-4.0,BRASS if i%2==0 else IRON,8)
		m.box(pos+Y*(h+0.83),Vector3(0.35,0.45,0.35),LAMP)

func _exhaust(w: World) -> void:
	# All moving plumes in one transparent batch. Large steam and darker,
	# faster-drifting furnace exhaust share a wind direction.
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var ind := PackedInt32Array()
	for i in vents.size():
		var vent := vents[i]
		for j in 15:
			var k := v.size()
			for c in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
				v.append(Vector3(vent.x,vent.y,vent.z))
				uv.append(c)
				col.append(Color(fposmod((j+0.37*i)/15.0,1.0),vent.w,fposmod(j*0.617+i*0.238,1.0)))
			ind.append_array([k,k+1,k+2,k,k+2,k+3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = ind
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://shaders/sector_plant_plume.gdshader")
	smoke.set_shader_parameter("grain",preload("res://data/ground_detail.png"))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = smoke
	node.custom_aabb = mesh.get_aabb().grow(85.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.surface.add_child(node)
