class_name ZenAlpaca
extends CharacterBody3D
## One skinned surface per animal. Rest-space geometry is shared by coat.
## +Y is up, -Z is forward, and the soles meet the local ground at y=0.

enum { BODY, NECK, NAPE, HEAD, EAR_L, EAR_R, TAIL, LEGS }
const HIP := Vector3(0,0.80,0)
const WITHERS := Vector3(0,1.00,-0.433)
const BEND := Vector3(0,1.348,-0.726)
const POLL := Vector3(0,1.767,-0.802)
const RUMP := Vector3(0,1.01,0.56)
const SEG := 0.37
const SOLE := 0.112
const PERIOD := 0.64
const PHASE := [0.0,0.5,0.25,0.75]
const COATS := [Color("e2d6c4"),Color("c5946c"),Color("e1b88a")]
const HOOF := Color("4a3536")
static var meshes := {}
var rig := Skeleton3D.new()

# A neutral body, never an Enemy or a destructible prop. The player can
# push the flock and the weapon rays can touch it without earning kills.
const LAYER := 16
const GRAVITY := 23.0
const CHEST := Vector3(0,0.9,0)
enum { GRAZING, AIR, RECOVER, RETURN }
var mode := GRAZING
var slot := 0
var home := Transform3D.IDENTITY
var neck := CollisionShape3D.new()
var clock := 0.0
var lock := 0.0
var lift := 0.0
var bounces := 0
var spin_axis := Vector3.RIGHT
var spin := 0.0
var sidestep := 0.0
var detour := Vector3.ZERO
var relayed := false

func center() -> Vector3:
	return global_transform*CHEST

func _colliders() -> void:
	collision_layer = LAYER
	collision_mask = 1 | 8 | LAYER
	# Broad chest, lower legs and a smaller capsule which follows the
	# head all the way down into the grass. Keep the hooves off the floor.
	var chest := CollisionShape3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.43
	body.height = 1.48
	chest.shape = body
	chest.position = CHEST
	chest.rotation.x = PI*0.5
	add_child(chest)
	var legs := CollisionShape3D.new()
	var feet := BoxShape3D.new()
	feet.size = Vector3(0.47,0.57,0.95)
	legs.shape = feet
	legs.position.y = 0.43
	add_child(legs)
	var head := CapsuleShape3D.new()
	head.radius = 0.235
	head.height = 1.28
	neck.shape = head
	add_child(neck)
	set_physics_process(false)

func _align_neck() -> void:
	var muzzle := rig.get_bone_global_pose(HEAD)*Vector3(0,0,-0.10)
	neck.transform = rig.transform*Transform3D(Basis(Quaternion(Vector3.UP,WITHERS.direction_to(muzzle))),WITHERS.lerp(muzzle,0.56))

func graze(target: Transform3D, time: float, alert: float, walk: float) -> void:
	home = target
	if mode!=GRAZING: return
	transform = home
	pose(time,alert,walk)
	_align_neck()

func retire() -> void:
	collision_layer = 0
	collision_mask = 0
	visible = false
	mode = GRAZING
	rig.transform = Transform3D.IDENTITY
	velocity = Vector3.ZERO
	lock = 0.0
	set_physics_process(false)

func bump(incoming: Vector3, normal: Vector3) -> void:
	# Sample the velocity before the player's slide solver removes its
	# inward component. Glancing blows send the animal off at an angle.
	if lock>0.0 or not visible: return
	var flat := Vector3(incoming.x,0,incoming.z)
	var into := -Vector3(normal.x,0,normal.z).normalized()
	var speed := maxf(0.0,flat.dot(into))
	if normal.y>0.5: speed = maxf(speed,-incoming.y*normal.y)
	if speed<0.38: return
	if into.is_zero_approx(): into = -basis.z
	var dir := (into*0.65+flat.normalized()*0.35).normalized()
	var force := minf(speed,16.0)+maxf(speed-16.0,0.0)*0.57
	var upward := force*lerpf(0.39,0.98,smoothstep(3.0,17.0,speed))
	_launch(dir*force*1.04+Vector3.UP*upward)

func strike(dir: Vector3, damage: float, knockback: float) -> void:
	if lock>0.0 or not visible: return
	var strength := clampf(0.86*sqrt(maxf(0,damage))+0.52*absf(knockback),0.0,14.0)
	var horizontal := Vector3(dir.x,0,dir.z).normalized()
	var impulse := horizontal*(9.0+strength)+Vector3.UP*(12.4+strength*0.87+4.0*maxf(0,dir.y))
	if mode==AIR: impulse += velocity*0.29
	_launch(impulse)

func _launch(impulse: Vector3) -> void:
	var kick := impulse.limit_length(38.0)
	if Net.online: Net.send_all("flock",[slot,global_position,kick])
	launch(kick)

func launch(kick: Vector3, remote := false) -> void:
	relayed = remote
	mode = AIR
	lock = 0.13
	clock = 0.0
	bounces = 0
	sidestep = 0.0
	velocity = kick
	lift = maxf(0.1,kick.y)
	var axis := Vector3.UP.cross(kick).normalized()
	if axis.is_zero_approx(): axis = Vector3.RIGHT
	spin_axis = (basis.inverse()*axis).normalized()
	spin = (TAU*(2 if lift>21.0 else 1)) if lift>10.0 else 0.0
	set_physics_process(true)
	if kick.length()>4.0:
		Sfx.at("bounce",center(),-11.0,1.12)
		Fx.sparks(center(),Color("ffeadc"),7,4.2,0.32,0.085,Vector3.UP)

func _physics_process(dt: float) -> void:
	if not Game.playing or not visible: return
	clock += dt
	lock = maxf(0,lock-dt)
	match mode:
		AIR: _fly(dt)
		RECOVER:
			pose(World.I.gt,1.0,0.0)
			tumble(World.I.gt,0.0,sin(PI*minf(1.0,clock/0.28)))
			if clock>=0.42:
				mode = RETURN
				clock = 0.0
		RETURN: _return_to_herd(dt)
	_align_neck()

func _fly(dt: float) -> void:
	var w := World.I
	velocity.y -= GRAVITY*dt
	var contact := move_and_collide(velocity*dt)
	var floor_y := maxf(0.0,w.ground(position.x,position.z))
	var landed := position.y<=floor_y and velocity.y<=0.0
	if contact:
		var n := contact.get_normal()
		var other := contact.get_collider()
		if other is ZenAlpaca and not relayed and velocity.dot(n)<-5.0:
			other.bump(velocity*0.72,n)
		if n.y>0.48 and velocity.y<=0.0:
			landed = true
			floor_y = maxf(floor_y,position.y)
		elif velocity.dot(n)<0.0:
			velocity = velocity.bounce(n)*0.64
	if landed or clock>4.5:
		position.y = floor_y
		rig.transform = Transform3D.IDENTITY
		if -velocity.y>6.0 and bounces<2:
			velocity *= Vector3(0.57,-0.31,0.57)
			bounces += 1
			lift = velocity.y
			clock = 0.0
			spin = 0.0
			Sfx.at("bounce",center(),-18.0,1.27)
		else:
			mode = RECOVER
			velocity = Vector3.ZERO
			clock = 0.0
		return
	var u := clampf(clock*GRAVITY/(2.0*lift),0.0,1.0)
	var air := smoothstep(0.0,0.65,position.y-floor_y)
	# Pivot around the chest. Finish the flip early enough for the hooves
	# to meet a rising hillside. Small hops only rock forwards and back.
	var roll := spin*smoothstep(0.0,0.91,u)+0.48*sin(TAU*u)
	var turn := Basis(spin_axis,roll)
	rig.transform = Transform3D(turn,CHEST-turn*CHEST)
	pose(w.gt,1.0,0.0)
	tumble(w.gt,air,0.0)

static func ground_up(w: World, q: Vector3) -> Vector3:
	var dx := w.ground(q.x-0.4,q.z)-w.ground(q.x+0.4,q.z)
	var dz := w.ground(q.x,q.z-0.4)-w.ground(q.x,q.z+0.4)
	return Vector3(dx,0.8,dz).normalized()

func _return_to_herd(dt: float) -> void:
	var to := home.origin-position
	var distance := Vector2(to.x,to.z).length()
	if distance<0.18:
		mode = GRAZING
		transform = home
		set_physics_process(false)
		return
	var dir := Vector3(to.x,0,to.z).normalized()
	var speed := minf(distance*3.5,4.5)
	if sidestep>0.0:
		dir = detour
		sidestep -= dt
	var dest := position+dir*speed*dt
	dest.y = maxf(0.0,World.I.ground(dest.x,dest.z))
	dest.y = maxf(position.y-dt*9.0,dest.y)
	var hit := move_and_collide(dest-position)
	# The front hooves can catch the height map before the centre has
	# climbed a bank. Use the sampled height for this step, still sweeping
	# against walls, trees and the rest of the herd.
	if hit and hit.get_collider().has_meta("ground"):
		var terrain := hit.get_collider() as StaticBody3D
		add_collision_exception_with(terrain)
		hit = move_and_collide(dest-position)
		remove_collision_exception_with(terrain)
	if hit and hit.get_normal().y>0.53:
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	elif hit:
		# Follow the actual wall tangent. A fixed turn relative to home
		# can still drive the muzzle into the same tree on every step.
		var normal := hit.get_normal()
		var out := Vector3(normal.x,0,normal.z).normalized()
		if not out.is_zero_approx():
			var side := Vector3(-out.z,0,out.x)
			if side.dot(dir)<0.0: side = -side
			detour = (side+out*0.46).normalized()
			sidestep = 0.52
	var up := ground_up(World.I,position) if position.y>0.0 else Vector3.UP
	var facing := Basis(Quaternion(Vector3.UP,up))*Basis.looking_at(dir,Vector3.UP)
	if distance<1.2: facing = facing.slerp(home.basis.orthonormalized(),1.0-distance/1.2)
	basis = basis.orthonormalized().slerp(facing,minf(dt*9,1.0)).scaled(home.basis.get_scale())
	pose(World.I.gt*2.4,1.0,minf(1.0,speed*0.51))

static func _ear(i: int) -> Vector3:
	return POLL+Vector3(-0.098 if i==0 else 0.098,0.112,0.024)

static func _hip(i: int) -> Vector3:
	return HIP+Vector3(-0.17 if i%2==0 else 0.17,0,-0.36 if i<2 else 0.36)

func _joint(label: String, parent: int, offset: Vector3) -> void:
	var id := rig.add_bone(label)
	if parent>=0: rig.set_bone_parent(id,parent)
	rig.set_bone_rest(id,Transform3D(Basis.IDENTITY,offset))

func setup(material: Material, coat: int) -> void:
	_colliders()
	add_child(rig)
	_joint("Body",-1,HIP)
	_joint("Neck",BODY,WITHERS-HIP)
	_joint("Nape",NECK,BEND-WITHERS)
	_joint("Head",NAPE,POLL-BEND)
	for i in 2: _joint("Ear%d"%i,HEAD,_ear(i)-POLL)
	_joint("Tail",BODY,RUMP-HIP)
	for i in 4:
		var leg := LEGS+3*i
		_joint("Leg%d"%i,BODY,_hip(i)-HIP)
		_joint("Shin%d"%i,leg,Vector3.DOWN*SEG)
		_joint("Foot%d"%i,leg+1,Vector3.DOWN*SEG)
	rig.reset_bone_poses()
	coat = posmod(coat,COATS.size())
	if not meshes.has(coat): meshes[coat] = _make(COATS[coat])
	var model := MeshInstance3D.new()
	model.mesh = meshes[coat]
	model.material_override = material
	model.skeleton = NodePath("..")
	model.custom_aabb = AABB(Vector3(-1.0,-0.1,-1.78),Vector3(2.0,2.36,2.71))
	rig.add_child(model)
	pose(0.0,1.0,0.0)

func pose(time: float, alert: float, walk: float) -> void:
	var step := time/PERIOD
	var breath := sin(time*2.32)
	var rise := 0.007*breath+0.012*walk*cos(step*TAU*2.0)
	rig.set_bone_pose_position(BODY,HIP+Vector3.UP*rise)
	rig.set_bone_pose_scale(BODY,Vector3(1.0+0.012*breath,1,1))
	# Two arcs lower the muzzle to the grass. Counter-rotate the head so
	# the ears still point up when the animal reaches out to feed.
	var look := smoothstep(0.0,1.0,maxf(alert,0.70*walk))
	var nibble := 0.5+0.5*sin(time*5.43+0.84*sin(time*2.5))
	var low := lerpf(-1.461+0.065*nibble,0.045*sin(time*1.77),look)
	var high := lerpf(-2.62+0.034*sin(time*1.73),0.064*sin(time*1.29),look)
	var pitch := lerpf(-0.88+0.05*nibble,0.04+0.061*sin(time*2.1),look)
	var yaw := 0.24*sin(time*0.89)+0.10*cos(time*1.97)
	rig.set_bone_pose_rotation(NECK,Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,low))
	rig.set_bone_pose_rotation(NAPE,Quaternion(Vector3.RIGHT,high-low))
	rig.set_bone_pose_rotation(HEAD,Quaternion(Vector3.RIGHT,-high)*Quaternion(Vector3.UP,yaw*0.77)*Quaternion(Vector3.RIGHT,pitch))
	for i in 2:
		var twitch := pow(maxf(0,sin(time*2.48+3.1*i)),12)*sin(time*20.0+i)
		var tilt := (1.0-look)*0.29+0.095+0.23*twitch
		rig.set_bone_pose_rotation(EAR_L+i,Quaternion(Vector3.BACK,tilt if i==0 else -tilt))
	rig.set_bone_pose_rotation(TAIL,Quaternion(Vector3.UP,0.41*sin(time*4.5)*pow(maxf(0,cos(time*1.46)),4)))
	# Four-beat walk, 60% contact. During stance each hoof travels back
	# at walk metres/second, cancelling the parent's forward motion.
	for i in 4:
		var phase := fposmod(step+PHASE[i],1.0)
		var swing := clampf((phase-0.60)/0.40,0.0,1.0)
		var travel := minf(phase,0.60)-0.30-0.60*smoothstep(0.0,1.0,swing)
		var dz := walk*PERIOD*travel+(0.023 if i%2 else -0.023)
		var lift := 0.108*walk*sin(swing*PI)
		var dy := HIP.y+rise-SOLE-lift
		var angle := atan2(-dz,dy)
		var flex := acos(clampf(Vector2(dy,dz).length()/(SEG*2.0),0,1))*(1 if i<2 else -1)
		var leg := LEGS+3*i
		rig.set_bone_pose_rotation(leg,Quaternion(Vector3.RIGHT,angle+flex))
		rig.set_bone_pose_rotation(leg+1,Quaternion(Vector3.RIGHT,-2.0*flex))
		rig.set_bone_pose_rotation(leg+2,Quaternion(Vector3.RIGHT,flex-angle-lift*1.7))

# Layer over the standing pose. The herd controller owns the flight arc and roll.
func tumble(time: float, air: float, squash: float) -> void:
	if air<=0.0 and squash<=0.0: return
	var compression := squash*(1.0-air)
	var hip := rig.get_bone_pose_position(BODY)-Vector3.UP*(0.18*compression)
	rig.set_bone_pose_position(BODY,hip)
	# Opposite knees fold away from the belly. The hooves paddle in
	# staggered beats, then plant at their original stance as the hips sink.
	for i in 4:
		var leg := LEGS+3*i
		var side := 1.0 if i%2 else -1.0
		var direction := 1.0 if i<2 else -1.0
		var phase: float = time*13.6+TAU*PHASE[i]
		var kick := pow(0.5+0.5*sin(phase),2)
		var dy := hip.y-SOLE
		var dz := 0.023*side
		var bend := acos(clampf(Vector2(dy,dz).length()/(2.0*SEG),0,1))
		var flex := direction*lerpf(bend,1.08-0.69*kick,air)
		var reach := direction*(0.11+0.69*kick+0.18*cos(phase))
		var angle := lerpf(atan2(-dz,dy),reach,air)
		var toe := direction*(0.57*kick-0.41)*air
		var spread := Quaternion(Vector3.BACK,side*air*(0.11+0.05*cos(phase)))
		rig.set_bone_pose_rotation(leg,spread*Quaternion(Vector3.RIGHT,angle+flex))
		rig.set_bone_pose_rotation(leg+1,Quaternion(Vector3.RIGHT,-2.0*flex))
		rig.set_bone_pose_rotation(leg+2,Quaternion(Vector3.RIGHT,flex-angle+toe))
	var bob := air*sin(time*10.5)
	var nod := (0.17*air+0.09*bob)-0.34*compression
	rig.set_bone_pose_rotation(NECK,rig.get_bone_pose_rotation(NECK)*Quaternion(Vector3.RIGHT,nod))
	rig.set_bone_pose_rotation(HEAD,rig.get_bone_pose_rotation(HEAD)*Quaternion(Vector3.RIGHT,-0.72*nod-0.13*bob))
	for i in 2:
		var fold := air*(0.53+0.15*sin(time*19.0+i))+0.23*compression
		rig.set_bone_pose_rotation(EAR_L+i,rig.get_bone_pose_rotation(EAR_L+i)*Quaternion(Vector3.RIGHT,fold))
	rig.set_bone_pose_rotation(TAIL,rig.get_bone_pose_rotation(TAIL)*Quaternion(Vector3.RIGHT,-0.53*air+0.19*bob))

class Fleece extends Mk:
	var indices := PackedInt32Array()
	var weights := PackedFloat32Array()

	# Bind all vertices since the previous call, blending the two neck
	# segments across the middle of the fleece.
	func bind_to(bone: int) -> void:
		var start := indices.size()/4
		indices.resize(v.size()*4)
		weights.resize(v.size()*4)
		for i in range(start,v.size()):
			indices[4*i] = bone
			weights[4*i] = 1.0
			if bone==NECK:
				var f := smoothstep(-0.13,0.13,(v[i]-BEND).dot(WITHERS.direction_to(POLL)))
				indices[4*i+1] = NAPE
				weights[4*i] = 1.0-f
				weights[4*i+1] = f

	func skinned() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = indices
		a[Mesh.ARRAY_WEIGHTS] = weights
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return result

	func wool(p: Vector3, size: Vector3, hue: Color, sides := 7, rows := 4) -> void:
		var first := v.size()
		ball(p,size,hue,sides,rows)
		for i in range(first,v.size()):
			var q := (v[i]-p)/size
			var ripple := 0.038*sin(6*q.x+3*q.y)*cos(q.z*8+2*q.y)
			v[i] += q*size*ripple
			n[i] = n[i].lerp(q,0.61).normalized()
			c[i] = hue.darkened(0.086-0.068*q.y-ripple*0.38)

static func _make(coat: Color) -> ArrayMesh:
	var m := Fleece.new()
	var milk := coat.lerp(Color("f8ead7"),0.72)
	m.wool(Vector3(0,0.93,0.016),Vector3(0.368,0.399,0.66),coat,12,7)
	m.wool(WITHERS+Vector3(0,-0.02,0.066),Vector3(0.309,0.336,0.318),coat,8,5)
	for s: int in [-1,1]:
		for i in 5:
			var p := Vector3(s*(0.231+0.027*sin(i*1.62)),0.793+0.044*cos(i*2.4),-0.37+0.19*i)
			m.wool(p,Vector3(0.128,0.172,0.169),coat,5,3)
	m.bind_to(BODY)
	_neck(m,coat,milk)
	_face(m,coat,milk)
	m.wool(RUMP+Vector3(0,0.023,0.122),Vector3(0.104,0.122,0.175),milk,6,3)
	m.bind_to(TAIL)
	for i in 4: _leg(m,i,coat,milk)
	return m.skinned()

static func _neck(m: Fleece, coat: Color, milk: Color) -> void:
	var last := PackedVector3Array()
	for j in 9:
		var t := j/8.0
		var p := WITHERS.lerp(BEND,t*2.0) if t<0.5 else BEND.lerp(POLL,2.0*t-1.0)
		var tilt := lerpf(-0.70,-0.18,smoothstep(0.25,0.75,t))
		var row := PackedVector3Array()
		for i in 10:
			var a := i*TAU/10
			var r := 0.146+0.096*(1-t)*(1-t)+0.009*sin(3.0*a+1.77*j)
			row.append(p+Vector3(cos(a),0,sin(a)).rotated(Vector3.RIGHT,tilt)*r)
		if j>0:
			for i in 10:
				var hue := coat.lerp(milk,0.17*t+0.38*maxf(0,-sin(i*TAU/10)))
				m.quad(last[i-1],last[i],row[i],row[i-1],hue)
		last = row
	m.bind_to(NECK)

static func _face(m: Fleece, coat: Color, milk: Color) -> void:
	m.wool(POLL,Vector3(0.181,0.177,0.195),milk,10,6)
	var snout := POLL+Vector3(0,-0.064,-0.226)
	m.wool(snout,Vector3(0.124,0.101,0.11),milk,9,4)
	m.ball(snout+Vector3(0,0.015,-0.099),Vector3(0.057,0.032,0.022),HOOF,7,3)
	for s: int in [-1,1]:
		var eye := POLL+Vector3(s*0.129,0.019,-0.126)
		m.ball(eye,Vector3(0.036,0.043,0.039),Color("362532"),7,4)
		m.ball(eye+Vector3(s*0.017,0.019,-0.026),Vector3.ONE*0.011,Color("fff6df"),5,2)
		m.at(snout+Vector3(s*0.026,-0.028,-0.103),Vector3(0,0,s*0.26))
		m.box(Vector3.ZERO,Vector3(0.058,0.009,0.011),HOOF)
		m.at()
		m.wool(POLL+Vector3(s*0.127,-0.019,0.044),Vector3(0.079,0.104,0.111),coat,6,3)
	for j in 5:
		var a := j*2.4
		m.wool(POLL+Vector3(0.093*cos(a),0.135+0.034*sin(j*1.63),0.104*sin(a)-0.039),Vector3(0.104,0.077,0.091),coat,6,3)
	m.bind_to(HEAD)
	for i in 2:
		m.at(_ear(i),Vector3(0.14,0,0.13 if i==0 else -0.13))
		m.ball(Vector3(0,0.093,0),Vector3(0.053,0.139,0.044),coat,7,4)
		m.ball(Vector3(0,0.105,-0.029),Vector3(0.032,0.096,0.021),Color("c67f75"),6,3)
		m.at()
		m.bind_to(EAR_L+i)

static func _leg(m: Fleece, i: int, coat: Color, milk: Color) -> void:
	var p := _hip(i)
	var knee := p-Vector3.UP*SEG
	var ankle := knee-Vector3.UP*SEG
	var bone := LEGS+3*i
	m.wool(p-Vector3.UP*0.114,Vector3(0.131,0.215,0.146),coat,7,4)
	m.cyl(p.lerp(knee,0.5),0.064,0.098,SEG,coat,7,false)
	m.bind_to(bone)
	m.ball(knee,Vector3.ONE*0.072,coat,6,3)
	m.cyl(knee.lerp(ankle,0.5),0.047,0.065,SEG,milk,7,false)
	m.bind_to(bone+1)
	m.ball(ankle,Vector3(0.061,0.079,0.063),milk,6,3)
	for s: int in [-1,1]:
		m.box(ankle+Vector3(s*0.032,0.034-SOLE,-0.025),Vector3(0.065,0.068,0.148),HOOF,0.75)
	m.bind_to(bone+2)
