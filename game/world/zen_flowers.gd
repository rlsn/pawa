class_name ZenFlowers
## Small meadow plants share the wind and combat response of SpringArt's herbs.

static func build(m: Mk, kind: String) -> void:
	match kind:
		"iris": _iris(m)
		"cotton": _cotton(m)
		"spirea": _spirea(m)

static func _stem(m: Mk, p: Vector3, q: Vector3, radius: float, hue: Color) -> void:
	m.xf = Transform3D(Basis(Quaternion(Vector3.UP,p.direction_to(q))),p.lerp(q,0.5))
	m.cyl(Vector3.ZERO,radius,radius*0.74,p.distance_to(q),hue,3,false)
	m.at()

static func _leaf(m: Mk, p: Vector3, mid: Vector3, wing: Vector3, end: Vector3, hue: Color) -> void:
	m.quad(mid-wing,end,mid+wing,p,hue)
	m.quad(mid-wing,p,mid+wing,end,hue)

# Sword leaves have a central fold. Three pale standards rise between the
# darker, drooping falls, each with a narrow gold flash at the throat.
static func _iris(m: Mk) -> void:
	for j in 10:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var base := d*0.12
		var tip := base+d*(0.29+0.19*cos(j))+Vector3.UP*(0.75+0.19*sin(j*2.31))
		var mid := base.lerp(tip,0.57)+Vector3.UP*0.13
		var wing := Vector3(-d.z,0,d.x)*0.049
		var tint := Color("247365").lerp(Color("7bb866"),0.49+0.46*cos(j*1.79))
		for s: int in [-1,1]:
			var edge := mid+wing*s
			var ridge := mid-d*0.031
			m.quad(ridge,tip,edge,base,tint)
			m.quad(ridge,base,edge,tip,tint)
	for j in 3:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var p := d*(0.16+0.11*j)+Vector3.UP*(1.12-0.115*j)
		_stem(m,d*0.086,p,0.021,Color("568f52"))
		var facing := (Vector3.UP+d*0.38).normalized()
		var hue := Color("5949bb").lerp(Color("9876ec"),0.37*j)
		m.ball(p+facing*0.037,Vector3(0.048,0.043,0.048),Color("fff5e5"),4,2)
		for i in 3:
			var out := Vector3(-d.z,0,d.x).rotated(facing,i*TAU/3)
			var side := out.cross(facing)
			var arch := p+out*0.111+facing*0.048
			_leaf(m,p,arch,side*0.088,p+out*0.19-facing*0.065,hue)
			var eye := p+facing*0.042
			var end := arch+facing*0.003
			m.tri(eye+side*0.03,eye-side*0.03,end,Color("ffe671"))
			m.tri(eye-side*0.03,eye+side*0.03,end,Color("fff2e9"))
			_leaf(m,p,p-out*0.047+facing*0.088,side*0.045,p-out*0.061+facing*0.161,Color("cbbaff"))

# Each stem bows in the same breeze. The seed heads lean further at the
# tips, with a toasted underside and a cream tuft catching the sun.
static func _cotton(m: Mk) -> void:
	for j in 9:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var root := d*(0.05+0.11*sin(j))
		var tip := d*0.51+Vector3(0.19,0.57+0.21*cos(j*2.17),0)
		var hue := Color("588052").lerp(Color("b5bd68"),0.45+0.42*sin(j*1.75))
		_leaf(m,root,root.lerp(tip,0.51)+Vector3.UP*0.138,Vector3(-d.z,0,d.x)*0.037,tip,hue)
	for j in 5:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var p := d*(0.12+0.092*j)+Vector3(0.24,0.96+0.17*cos(j*1.56),0)
		var bend := p*0.64-Vector3.RIGHT*0.092
		var tint := Color("919d51")
		if j%2==0:
			_stem(m,d*0.09,bend,0.017,tint)
			_stem(m,bend,p,0.013,tint)
		else: _stem(m,d*0.09,p,0.014,tint)
		var first := m.v.size()
		var size := 0.095+0.016*cos(j*1.75)
		m.ball(p,Vector3(1,1.22,1)*size,Color.WHITE,6,3)
		for i in range(first,m.v.size()):
			var q := (m.v[i]-p)/size
			var t := smoothstep(-1.22,1.22,q.y)
			m.v[i] += Vector3(0.74*t*t,0.23*t,0.13*t)*size
			m.n[i] = q.normalized()
			m.c[i] = Color("d7ae85").lerp(Color("fff9ec"),smoothstep(-1.24,0.67,q.y))

# Broad, paired grey-green leaves sit below little sprays of white flowers.
static func _spirea(m: Mk) -> void:
	for j in 3:
		var d := Vector3(cos(j*2.4),0,sin(j*2.4))
		var side := Vector3(-d.z,0,d.x)
		var root := d*0.084
		var bend := d*0.19+Vector3.UP*(0.71-0.083*j)
		var top := d*(0.39+0.11*j)+Vector3.UP*(1.09-0.089*j)
		_stem(m,root,bend,0.027,Color("6a7947"))
		_stem(m,bend,top,0.02,Color("7c9653"))
		for i in 4:
			var base := root.lerp(bend,0.53+i*0.22) if i<3 else bend.lerp(top,0.32)
			var ray := (side*(1 if i%2 else -1)+d*0.52)*(0.33-0.031*i)
			var tip := base+ray+Vector3.UP*(0.108+0.07*cos(i*2.18))
			var hue := Color("397567").lerp(Color("92b680"),0.13+i*0.21+0.13*cos(j))
			_leaf(m,base,base.lerp(tip,0.57)+Vector3.UP*0.061,Vector3(-ray.z,0,ray.x)*0.39,tip,hue)
		for i in 3:
			var centre := top if i==0 else bend.lerp(top,0.81)+side*(0.095 if i==1 else -0.095)
			if i>0: _stem(m,bend.lerp(top,0.68),centre,0.011,Color("94a363"))
			var face := (Vector3.UP+d*0.79+side*sin(i*2.41)).normalized()
			var radius := 0.132-0.018*i
			for k in 5:
				var ray := face.cross(d).normalized().rotated(face,k*TAU/5)*radius
				var wing := face.cross(ray)*0.60
				var rim := centre+ray+face*(0.046+0.013*sin(k*2.4+i))
				m.tri(centre,rim+wing,rim-wing,Color("fffbed"))
				m.tri(centre,rim-wing,rim+wing,Color("f4dcce"))
				m.c[-6] = Color("ecc48a")
				m.c[-3] = Color("e2ba98")
