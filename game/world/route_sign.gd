## Double-sided enamel shield. Local +Z faces approaching traffic.
const INK := Color("103747")
const CREAM := Color("fff0c8")
const VERMILION := Color("ed512c")
const STEEL := Color("667579")
const FACE := 0.075

# Right edge, from the crown down to the clipped tip. The paint boundaries
# are part of the profile so the stripe and rim share edges with the field.
const EDGE := [
	Vector2(0.36,0.98), Vector2(0.84,0.94), Vector2(0.95,0.83),
	Vector2(0.94,0.68), Vector2(0.935,0.62), Vector2(0.92,-0.24),
	Vector2(0.86,-0.46), Vector2(0.73,-0.64), Vector2(0.55,-0.78),
	Vector2(0.29,-0.90), Vector2(0.055,-1.03)
]

static func _shield(m: Mk) -> void:
	var rim := PackedVector3Array()
	var prev := Vector3.ZERO
	for p: Vector2 in EDGE:
		var edge := Vector3(p.x,p.y,0)
		rim.append(edge)
		var q := edge*0.88+Vector3.BACK*FACE
		if prev.x>0:
			var paint := VERMILION if p.y>=0.68 else CREAM if p.y>=0.62 else INK
			m.quad(Vector3(-prev.x,prev.y,FACE),prev,q,Vector3(-q.x,q.y,FACE),paint)
		prev = q
	for i in range(EDGE.size()-1,-1,-1):
		rim.append(Vector3(-EDGE[i].x,EDGE[i].y,0))
	var lip := Vector3.BACK*0.047
	var front := Vector3.BACK*FACE
	for i in rim.size():
		var a := rim[i-1]
		var b := rim[i]
		m.quad(a,b,b+lip,a+lip,STEEL)
		m.quad(a+lip,b+lip,b*0.96+front,a*0.96+front,INK)
		m.quad(a*0.96+front,b*0.96+front,b*0.88+front,a*0.88+front,CREAM)
	for y: float in [0.70,-0.72]:
		m.ball(Vector3(0,y,FACE),Vector3(0.052,0.052,0.038),STEEL,6,3)

# A round counter, a straight right stem and a shorter open hook. Join
# the strokes at the same vertices so the embossed figures cast cleanly.
static func _nine(m: Mk, x: float) -> void:
	var origin := Vector3(x,-0.036,FACE+0.032)
	var depth := Vector3.FORWARD*0.032
	var outside := PackedVector3Array()
	var inside := PackedVector3Array()
	for i in 17:
		var a := -TAU*(i%16)/16
		var p := Vector3(0.30*cos(a),0.19+0.315*sin(a),0)
		if i==1: p.x = 0.30
		if i==2: p = Vector3(0.30,-0.10,0)
		if i==3: p = Vector3(0.116,-0.10,0)
		outside.append(origin+p)
		inside.append(origin+Vector3(0.116*cos(a),0.19+0.142*sin(a),0))
	for i in 16:
		m.quad(outside[i],outside[i+1],inside[i+1],inside[i],CREAM)
		m.quad(inside[i],inside[i+1],inside[i+1]+depth,inside[i]+depth,CREAM)
		if i!=2:
			m.quad(outside[i]+depth,outside[i+1]+depth,outside[i+1],outside[i],CREAM)
	var right := outside[2]
	var left := outside[3]
	for i in 9:
		var angle := -PI*i/8
		var a := origin+Vector3(0.30*cos(angle),-0.225+0.28*sin(angle),0)
		var b := origin+Vector3(0.116*cos(angle),-0.225+0.11*sin(angle),0)
		m.quad(right,a,b,left,CREAM)
		m.quad(right+depth,a+depth,a,right,CREAM)
		m.quad(left,b,b+depth,left+depth,CREAM)
		right = a
		left = b
	m.quad(right+depth,left+depth,left,right,CREAM)

# A forked streamer on the high side of the pass picks up the colours
# of the road shield. Two ribbons share the wind but break at different lengths.
static func pennant() -> Mesh:
	var m := Mk.new()
	var wood := Color("50343a")
	var brass := Color("efad53")
	for i in 2:
		var origin := Vector3(0.0,0,0) if i==0 else Vector3(-1.55,0.32,0.36)
		var s := 1.0 if i==0 else 0.56
		m.at(origin,Vector3(0.0,-0.22 if i==0 else 0.18,0.074 if i==0 else 0.21))
		var h := 4.06*s
		m.cyl(Vector3.UP*(h-1.21)*0.5,0.12*s,0.068*s,h+1.21,wood)
		for k: float in [0.18,0.61,0.916,0.98]:
			m.cyl(Vector3.UP*h*k,0.119*s,0.119*s,0.124*s,brass)
		m.ball(Vector3.UP*h,Vector3(0.134,0.226,0.134)*s,brass,6,3)
		_streamer(m,h-0.31*s,4.12*s,1.01*s,VERMILION if i==0 else Color("179e9a"))
		if i==0: _streamer(m,h-1.58,2.01,0.33,Color("14978e"))
	return m.mesh()

static func _streamer(m: Mk, y: float, reach: float, drop: float, dye: Color) -> void:
	var prev: Array[Vector3] = []
	for i in 17:
		var t := i/16.0
		var q := Vector3(reach*t,y-drop*(0.32*sin(t*4.3)+0.19*t),0.085*reach*sin(t*7.5))
		var row: Array[Vector3] = []
		for v: float in [0.0,0.103,0.52,0.893,1.0]:
			var notch := (1.0-absf(2.0*v-1.0))*smoothstep(0.68,1.0,t)
			row.append(q-Vector3(reach*notch*0.19,v*drop*(1.0-0.43*t),0.082*v*sin(t*5.9)))
		if i>0:
			for j in 4:
				var paint := CREAM if i==3 or i==5 or j==0 or j==3 else INK if i==4 else dye
				var first := m.v.size()
				m.quad(prev[j],row[j],row[j+1],prev[j+1],paint)
				m.quad(prev[j+1],row[j+1],row[j],prev[j],paint)
				for k in range(first,m.v.size()):
					# Prop wind strength is per vertex, so the hoist stays fixed.
					var u := t if (k-first)%6 in [1,2,4] else t-0.0625
					m.c[k].a = 1.0-0.91*u
					m.n[k] = (m.n[k]+Vector3.UP*1.18).normalized()
		prev = row

static func mesh() -> Mesh:
	var m := Mk.new()
	m.box(Vector3(0,0.71,0),Vector3(0.145,1.77,0.10),STEEL)
	m.box(Vector3(0,0.16,0),Vector3(0.19,0.43,0.145),Color("8b523a"),0.88)
	m.box(Vector3(0,0.42,0),Vector3(0.17,0.095,0.13),Color("bd7751"))
	for side in 2:
		m.at(Vector3(0,2.42,0),Vector3.UP*PI*side)
		_shield(m)
		_nine(m,-0.345)
		_nine(m,0.345)
	m.at()
	StoneArt.mass(m,Geo.B.DESERT,StoneArt.Cut.CHIP,Vector3(-0.20,0.04,0.02),Vector3(0.17,0.15,0.19),0.24)
	StoneArt.mass(m,Geo.B.DESERT,StoneArt.Cut.CHIP,Vector3(0.14,0.03,0.11),Vector3(0.13,0.10,0.11),1.1)
	StoneArt.mass(m,Geo.B.DESERT,StoneArt.Cut.CHIP,Vector3(0.31,0,-0.08),Vector3(0.09,0.08,0.07),-0.56)
	return m.mesh()
