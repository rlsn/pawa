class_name ZenPasture
## Neutral families in clearings. The herd is independent of the enemy
## director, pickups, destructible props and save IDs.
const RANGE := [55.0,85.0,119.0]
const CLEARING := 2.75
const CLASSIC := [Vector2(-791,-460),Vector2(-478,-725),Vector2(-314,-774),
		Vector2(-681,-757),Vector2(-824,-660),Vector2(-175,-944)]

class Grazer:
	var centre: Vector2
	var radius: float
	var phase: float
	var heading: float
	var size: float
	var coat: int
	var animal: ZenAlpaca
	var last := -100.0
	var alert := 0.0

var herd: Array[Grazer] = []
var active := false
var wool: ShaderMaterial

func nearby(origin: Vector3, radius: float) -> Array[ZenAlpaca]:
	var result: Array[ZenAlpaca] = []
	if not active: return result
	for g in herd:
		if g.animal and g.animal.visible and g.animal.center().distance_squared_to(origin)<=radius*radius:
			result.append(g.animal)
	return result

func blast(pos: Vector3, radius: float, damage: float, knockback: float) -> void:
	if not active or radius<=0.0: return
	for animal in nearby(pos,radius+0.75):
		var offset := animal.center()-pos
		var falloff := 1.0-smoothstep(0.0,radius,maxf(0.0,offset.length()-0.75))
		if falloff<=0.0: continue
		if not Combat.I._ray(pos,animal.center(),1 | 8).is_empty(): continue
		animal.strike(offset.normalized(),damage*falloff,knockback*falloff)

func remote_launch(_peer: int, args: Array) -> void:
	if not active or args.size()!=3 or not args[0] is int or not args[1] is Vector3 or not args[2] is Vector3: return
	if args[0]<0 or args[0]>=herd.size(): return
	var g := herd[args[0]]
	if not g.animal or not g.animal.visible: return
	var pos: Vector3 = args[1]
	var kick: Vector3 = args[2]
	if not pos.is_finite() or not kick.is_finite() or kick.length()>38.01 or kick.y<0.0: return
	if pos.distance_to(g.animal.home.origin)>125.0: return
	g.animal.position = pos
	g.animal.launch(kick,true)

func plan(a: Springs) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 221841+Geo.map
	var town := Geo.town(a.region)
	var spots: Array[Vector2] = []
	for i in 6:
		var centre := Vector2.INF
		var best := -INF
		for j in 180:
			var p := Vector2(a.origin)+Vector2(rng.randf(),rng.randf())*Vector2(a.size_m)
			if Geo.map==0 and j<140:
				p = CLASSIC[i]+Vector2.from_angle(j*2.4)*sqrt(j)*2.4
			if p.distance_to(town.p)<town.r+21 or p.distance_to(a.arena.p)<a.arena.r+28: continue
			var gap := 280.0
			for other in spots: gap = minf(gap,p.distance_to(other))
			if gap<126.0 or not _open(a,p): continue
			var h := a.world.ground(p.x,p.y)
			var rank := 0.42*gap-1.45*h if i%2==0 else 0.39*gap+minf(12,h)
			if Geo.map==0: rank -= p.distance_to(CLASSIC[i])*2.2
			if rank>best:
				best = rank
				centre = p
		if not centre.is_finite(): continue
		spots.append(centre)
		var count: int = [5,3,4,2,3,2][i]
		var axis := rng.randf()*TAU
		var n := 0
		for j in 110:
			var off := Vector2.from_angle(j*2.4)*sqrt(j)*1.86
			var p := centre+(off*Vector2(1.45,0.8)).rotated(axis)
			if j!=0 and not _open(a,p): continue
			var crowded := false
			for g in herd:
				if p.distance_squared_to(g.centre)<42.25:
					crowded = true
					break
			if crowded: continue
			var grazer := Grazer.new()
			grazer.centre = p
			grazer.phase = rng.randf()*30.0
			grazer.radius = rng.randf_range(0.75,1.21)
			if not _dry_loop(a,p,grazer.radius): continue
			grazer.heading = rng.randf()*TAU
			grazer.coat = 0 if n%2==0 else rng.randi_range(1,2)
			grazer.size = rng.randf_range(0.91,1.1) if n!=2 else 0.74
			herd.append(grazer)
			n += 1
			if n==count: break

# Test the full sweep of the muzzle beyond the walking loop. Avoid the
# wet creases and steep rims so the hooves can follow one local plane.
func _open(a: Springs, p: Vector2) -> bool:
	if not a._free(p,false,true) or a._spacing(p)<5.2: return false
	var h := a.world.ground(p.x,p.y)
	if h<0.40: return false
	for k in 8:
		var q := p+Vector2.from_angle(k*TAU/8.0)*CLEARING
		if not a._free(q,false,true): return false
		var y := a.world.ground(q.x,q.y)
		if y<0.17 or absf(h-y)>0.70: return false
	return true

# The rim can be dry even when a thin channel crosses the centre.
func _dry_loop(a: Springs, p: Vector2, radius: float) -> bool:
	for k in 48:
		var q := p+Vector2.from_angle(k*TAU/48.0)*radius
		if a.world.ground(q.x,q.y)<0.16 or not a._free(q,false,true): return false
	return true

func update(w: World, hero: Vector3, dt: float) -> void:
	var eye := w.cam_pos
	var bounds: Rect2i = w.springs.blend.bounds[Geo.B.ZEN]
	var here := Geo.where(eye)==0 and bounds.grow(128).has_point(Vector2i(eye.x,eye.z))
	if not here and not active: return
	active = here
	var limit: float = RANGE[clampi(w.tufts,0,2)]
	for i in herd.size():
		var g := herd[i]
		var moved := g.animal and g.animal.mode!=ZenAlpaca.GRAZING
		var d := g.centre.distance_to(Vector2(eye.x,eye.z))
		# Let a long shot finish beyond the far fade if its clearing is still
		# in sight. Retiring it there would pop it back in front of the hero.
		if moved: d = minf(d,g.animal.position.distance_to(eye))
		if not here or d>limit+4.0:
			if g.animal and g.animal.visible: g.animal.retire()
			continue
		if not moved and g.animal and g.animal.visible and d>28 and w.gt-g.last<(0.07 if d<62 else 0.18): continue
		if not g.animal:
			if not wool:
				wool = ShaderMaterial.new()
				wool.shader = preload("res://shaders/zen_wool.gdshader")
			g.animal = ZenAlpaca.new()
			g.animal.slot = i
			w.surface.add_child(g.animal)
			g.animal.setup(wool,g.coat)
		if not g.animal.visible:
			g.animal.visible = true
			g.animal.collision_layer = ZenAlpaca.LAYER
			g.animal.collision_mask = 1 | 8 | ZenAlpaca.LAYER
		_pose(w,g,hero,maxf(dt,minf(w.gt-g.last,0.3)))
		g.last = w.gt
	if wool and wool.get_shader_parameter("sight")!=limit: wool.set_shader_parameter("sight",limit)

func _pose(w: World, g: Grazer, hero: Vector3, dt: float) -> void:
	# Four short walks per thirty seconds, with unequal feeding and lookout
	# times. Match the analytical arc speed to the length of the stride.
	var time := fmod(w.gt+g.phase,30.0)
	var cycle := time/7.5
	var t := clampf((fmod(time,7.5)-5.0)/2.5,0,1)
	var angle := g.heading+(floorf(cycle)+smoothstep(0.0,1.0,t))*PI*0.5
	var radial := Vector2.from_angle(angle)
	var q := g.centre+radial*g.radius
	var f := Vector2(-radial.y,radial.x)
	var centre := Vector3(q.x,w.ground(q.x,q.y),q.y)
	var near := 1.0-smoothstep(3.5,9.0,hero.distance_to(centre))
	g.alert = move_toward(g.alert,near,dt*1.9)
	var watch := smoothstep(0.18,0.72,sin((cycle+0.12)*TAU))
	var alert := maxf(g.alert,watch)
	var walk := minf(1.0,6.0*t*(1.0-t)*PI*g.radius/(5.0*g.size))
	var up := ZenAlpaca.ground_up(w,centre)
	var basis := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,atan2(-f.x,-f.y))
	g.animal.graze(Transform3D(basis.scaled(Vector3.ONE*g.size),centre),w.gt+g.phase,alert,walk)
