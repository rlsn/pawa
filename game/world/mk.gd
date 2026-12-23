class_name Mk
## Tiny kitbash mesh builder: flat-shaded, vertex-coloured, merged into one surface.
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var xf := Transform3D()

func at(p := Vector3.ZERO, rot := Vector3.ZERO) -> Mk:
	xf = Transform3D(Basis.from_euler(rot), p)
	return self

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
	a = xf * a; b = xf * b; d = xf * d
	var nn := (d - a).cross(b - a).normalized()
	v.append(a); v.append(b); v.append(d)
	for _i in 3: n.append(nn); c.append(col)

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	tri(a, b, d, col); tri(a, d, e, col)

func box(p: Vector3, s: Vector3, col: Color, taper := 1.0) -> Mk:
	var h := s * 0.5
	var t := taper
	var a := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z),
		Vector3(-h.x * t, h.y, -h.z * t), Vector3(h.x * t, h.y, -h.z * t), Vector3(h.x * t, h.y, h.z * t), Vector3(-h.x * t, h.y, h.z * t)]
	for i in 8: a[i] += p
	quad(a[4], a[5], a[6], a[7], col); quad(a[3], a[2], a[1], a[0], col)
	quad(a[0], a[1], a[5], a[4], col); quad(a[2], a[3], a[7], a[6], col)
	quad(a[1], a[2], a[6], a[5], col); quad(a[3], a[0], a[4], a[7], col)
	return self

func cyl(p: Vector3, r0: float, r1: float, h: float, col: Color, seg := 8, caps := true) -> Mk:
	## r0 = bottom radius, r1 = top radius, centred on p
	for i in seg:
		var a := i * TAU / seg; var b := (i + 1) * TAU / seg
		var u := Vector3(cos(a), 0, sin(a)); var w := Vector3(cos(b), 0, sin(b))
		var lo := p - Vector3(0, h * 0.5, 0); var hi := p + Vector3(0, h * 0.5, 0)
		if r0 > 0.001: tri(lo + u * r0, lo + w * r0, hi + w * r1, col)
		if r1 > 0.001: tri(lo + u * r0, hi + w * r1, hi + u * r1, col)
		if caps:
			if r1 > 0.001: tri(hi, hi + u * r1, hi + w * r1, col)
			if r0 > 0.001: tri(lo, lo + w * r0, lo + u * r0, col)
	return self

func ball(p: Vector3, r: Vector3, col: Color, seg := 8, rings := 5, jitter := 0.0) -> Mk:
	var pt := func(i: int, j: int) -> Vector3:
		var t := j * PI / rings; var a := (i % seg) * TAU / seg
		var k := 1.0 + jitter * sin((i % seg) * 12.9 + j * 78.2)
		return p + Vector3(sin(t) * cos(a) * r.x, cos(t) * r.y, sin(t) * sin(a) * r.z) * k
	for j in rings:
		for i in seg:
			var a: Vector3 = pt.call(i, j); var b: Vector3 = pt.call(i + 1, j); var d: Vector3 = pt.call(i + 1, j + 1); var e: Vector3 = pt.call(i, j + 1)
			if j > 0: tri(a, d, b, col)
			if j < rings - 1: tri(a, e, d, col)
	return self

func torus(p: Vector3, R: float, r: float, col: Color, seg := 12, sides := 5) -> Mk:
	for i in seg:
		for j in sides:
			var q := []
			for o in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var a: float = (i + o[0]) * TAU / seg; var b: float = (j + o[1]) * TAU / sides
				q.append(p + Vector3(cos(a) * (R + r * cos(b)), r * sin(b), sin(a) * (R + r * cos(b))))
			quad(q[0], q[1], q[2], q[3], col)
	return self

func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
