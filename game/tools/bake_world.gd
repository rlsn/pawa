extends SceneTree
## Bakes the open world:  godot --headless --path game -s tools/bake_world.gd
const N := Geo.N
const S := Geo.STEP
const M := 1024
enum K { PLAIN, WINDOWS, NEON, STRIPE, SHUTTER }

var rng := RandomNumberGenerator.new()
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var n3 := FastNoiseLite.new()
var warp := FastNoiseLite.new()
var H := PackedFloat32Array()
var W := PackedByteArray()
var data := WorldData.new()
var road_d := PackedFloat32Array()     # M x M distance to road centre
var kit := {}
var props := {}
var boxes := PackedFloat32Array()
var blk := PackedByteArray()
var poi: Array = []
var frame := Transform3D()
var anchors := [
	[0, 0, 470], [0, -170, 420], [0, 190, 250], [0, -200, 190], [0, 220, 480], [0, 0, 250], [0, -230, 620], [0, 200, 640],
	[1, -430, 250], [1, -660, 430], [1, -480, 480], [1, -700, 200],
	[2, -90, -520], [2, 130, -740], [2, -280, -680], [2, 330, -680], [2, -60, -800], [2, 130, -480],
	[3, 480, -260], [3, 740, -410], [3, 640, -160], [3, 400, -80], [3, 600, -560],
	[4, -480, -230], [4, -740, -330], [4, -620, -80], [4, -500, -480],
	[5, 450, 330], [5, 700, 570], [5, 720, 260], [5, 450, 620],
]

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 4242
	for a in [[n1, 11, 0.0042], [n2, 23, 0.012], [n3, 37, 0.03], [warp, 51, 0.006]]:
		a[0].seed = a[1]; a[0].frequency = a[2]; a[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		a[0].fractal_octaves = 3
	H.resize(N * N); W.resize(N * N); road_d.resize(M * M); road_d.fill(999.0); blk.resize(M * M)
	_heights()
	_flats()
	_roads()
	_flats_final()
	print("terrain ", Time.get_ticks_msec() - t0)
	_city()
	_towns()
	_arenas()
	_landmarks()
	_wild()
	_map_image()
	data.heights = H; data.biome = W; data.block = blk; data.boxes = boxes; data.poi = poi
	for c in kit:
		data.kit[c] = kit[c]
	data.props = props
	var err := ResourceSaver.save(data, "res://data/world.res", ResourceSaver.FLAG_COMPRESS)
	var ni := 0; var np := 0
	for c in kit: for s in kit[c]: ni += kit[c][s].size() / 20
	for c in props: for s in props[c]: np += props[c][s].size() / 6
	print("saved ", err, "  kit parts ", ni, "  props ", np, "  colliders ", boxes.size() / 7, "  poi ", poi.size(), "  ms ", Time.get_ticks_msec() - t0)
	quit()

# ---------------------------------------------------------------- terrain
func _heights() -> void:
	for j in N:
		for i in N:
			var x := i * S - Geo.HALF
			var z := j * S - Geo.HALF
			var wx := x + warp.get_noise_2d(x, z) * 90.0
			var wz := z + warp.get_noise_2d(x + 900, z - 700) * 90.0
			var w := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			var tot := 0.0
			for a in anchors:
				var dx: float = wx - a[1]
				var dz: float = wz - a[2]
				var d2 := (dx * dx + dz * dz) * 0.0001 + 0.02
				var v := 1.0 / (d2 * d2 * d2)
				if v > w[a[0]]:
					tot += v - w[a[0]]
					w[a[0]] = v
			var h := 0.0
			var best := 0
			for b in 6:
				w[b] /= tot
				if w[b] > w[best]: best = b
				if w[b] > 0.004: h += w[b] * _bh(b, x, z)
			var r := sqrt(x * x + z * z) + warp.get_noise_2d(x * 1.7, z * 1.7) * 90.0
			h = lerpf(-26.0, h, smoothstep(985.0, 850.0, r))
			H[j * N + i] = h
			W[j * N + i] = best

func _bh(b: int, x: float, z: float) -> float:
	var a := n1.get_noise_2d(x, z)
	var c := n2.get_noise_2d(x, z)
	match b:
		0: return 9.0 + a * 12.0 + c * 2.5
		1:
			var v := 15.0 + a * 24.0 + c * 7.0
			return v if v > 1.0 else lerpf(v, -5.0, 0.6)
		2:
			var rg := 1.0 - absf(n1.get_noise_2d(x * 1.15 + 300, z * 1.15))
			var pk := smoothstep(-380.0, -720.0, z)
			return 26.0 + pk * 30.0 + pow(rg, 3.0) * (40.0 + 120.0 * pk) + c * 8.0
		3:
			var m := n1.get_noise_2d(x * 1.3 - 500, z * 1.3)
			var mesa := smoothstep(0.16, 0.22, m) * 20.0 + smoothstep(0.32, 0.37, m) * 18.0
			return 9.0 + mesa + absf(n2.get_noise_2d(x * 0.7, z * 1.6)) * 7.0
		4: return 4.6 + a * 7.0 + c * 5.0
		5:
			var isl := n1.get_noise_2d(x * 1.5 + 80, z * 1.5 - 60)
			return -9.0 + 26.0 * smoothstep(0.0, 0.42, isl + 0.08) + c * 1.5
	return 8.0

func hat(x: float, z: float) -> float:
	var fx := clampf((x + Geo.HALF) / S, 0, N - 1.001)
	var fz := clampf((z + Geo.HALF) / S, 0, N - 1.001)
	var i := int(fx); var j := int(fz)
	fx -= i; fz -= j
	return lerpf(lerpf(H[j * N + i], H[j * N + i + 1], fx), lerpf(H[(j + 1) * N + i], H[(j + 1) * N + i + 1], fx), fz)

func biome_at(x: float, z: float) -> int:
	return W[clampi(roundi((z + Geo.HALF) / S), 0, N - 1) * N + clampi(roundi((x + Geo.HALF) / S), 0, N - 1)]

func _flat(p: Vector2, r: float, blend: float, h: float, b := -1) -> void:
	var i0 := maxi(int((p.x - r - blend + Geo.HALF) / S), 0)
	var j0 := maxi(int((p.y - r - blend + Geo.HALF) / S), 0)
	var c := int((r + blend) * 2 / S) + 2
	for j in range(j0, mini(j0 + c, N)):
		for i in range(i0, mini(i0 + c, N)):
			var q := Vector2(i * S - Geo.HALF, j * S - Geo.HALF)
			var d := q.distance_to(p) + warp.get_noise_2d(q.x * 3, q.y * 3) * 8.0
			H[j * N + i] = lerpf(h, H[j * N + i], smoothstep(r, r + blend, d))
			if b >= 0 and d < r + 14: W[j * N + i] = b

var flat_h := {}
func _flats() -> void:
	flat_h["city"] = 12.0
	_flat(Geo.CITY, Geo.CITY_R, 90.0, 12.0, 6)
	var th := [9.0, 14.0, 52.0, 10.0, 5.0, 4.5]
	for t in Geo.TOWNS:
		flat_h[t.n] = th[t.b]
		_flat(t.p, t.r, 60.0, th[t.b])
	var ah := {"oldgrowth": 20.0, "abszero": 92.0, "gridlock": 12.0, "meltdown": 5.0, "hermit": 4.0}
	for a in Geo.ARENAS:
		if a.boss == "algorithm": continue
		flat_h[a.boss] = ah[a.boss]
		_flat(a.p, a.r, 60.0, ah[a.boss], a.b)

func _flats_final() -> void:
	_flat(Geo.CITY, Geo.CITY_R - 6, 40.0, 12.0)
	for t in Geo.TOWNS: _flat(t.p, t.r * 0.8, 24.0, flat_h[t.n])
	for a in Geo.ARENAS:
		if a.boss != "algorithm": _flat(a.p, a.r, 14.0, flat_h[a.boss])

func _roads() -> void:
	var T := Geo.TOWNS
	var A := Geo.ARENAS
	var c := Geo.CITY
	var R := Geo.CITY_R - 4
	var gate := func(q: Vector2) -> Vector2: return c + (Vector2(signf(q.x) * R, 0) if absf(q.x) > absf(q.y) else Vector2(0, signf(q.y) * R))
	var edges := []
	for t in T: edges.append([gate.call(t.p - c), t.p])
	for e in [[1, 0], [2, 1], [3, 2], [4, 3], [5, 4]]: edges.append([T[e[0]].p, A[e[1]].p])
	for e in [[0, 1], [1, 4], [4, 2], [2, 3], [3, 5], [5, 0]]: edges.append([T[e[0]].p, T[e[1]].p])
	var rh := PackedFloat32Array(); rh.resize(N * N)
	var rdist := PackedFloat32Array(); rdist.resize(N * N); rdist.fill(999.0)
	for e in edges:
		var p: Vector2 = e[0]; var q: Vector2 = e[1]
		var L := p.distance_to(q)
		var cnt := int(L / 8.0) + 2
		var side := (q - p).orthogonal().normalized()
		var pts := PackedVector2Array(); var hs := PackedFloat32Array()
		var sd := rng.randf() * 1000.0
		for k in cnt:
			var t := k / float(cnt - 1)
			var o := p.lerp(q, t) + side * n1.get_noise_1d(sd + t * L * 1.2) * 95.0 * sin(t * PI)
			pts.append(o); hs.append(maxf(hat(o.x, o.y), 2.6))
		for _it in 500:
			for k in range(1, cnt - 1): hs[k] = maxf((hs[k - 1] + hs[k] * 2 + hs[k + 1]) * 0.25, 2.6)
		for k in cnt - 1:
			_raster(pts[k], pts[k + 1], hs[k], hs[k + 1], rdist, rh)
			_raster_map(pts[k], pts[k + 1])
			if k % 5 == 2:
				var dir := (pts[k + 1] - pts[k]).normalized()
				roadside.append([pts[k], dir, hs[k], p.distance_to(pts[k]), q.distance_to(pts[k])])
	for i in N * N:
		if rdist[i] < 40.0: H[i] = lerpf(rh[i], H[i], smoothstep(7.0, 40.0, rdist[i]))

var roadside := []
func _raster(a: Vector2, b: Vector2, ha: float, hb: float, rd: PackedFloat32Array, rh: PackedFloat32Array) -> void:
	var i0 := maxi(int((minf(a.x, b.x) - 44 + Geo.HALF) / S), 0); var i1 := mini(int((maxf(a.x, b.x) + 44 + Geo.HALF) / S), N - 1)
	var j0 := maxi(int((minf(a.y, b.y) - 44 + Geo.HALF) / S), 0); var j1 := mini(int((maxf(a.y, b.y) + 44 + Geo.HALF) / S), N - 1)
	var ab := b - a; var l2 := ab.length_squared()
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := Vector2(i * S - Geo.HALF, j * S - Geo.HALF)
			var t := clampf((p - a).dot(ab) / l2, 0, 1)
			var d := p.distance_to(a + ab * t)
			if d < rd[j * N + i]:
				rd[j * N + i] = d; rh[j * N + i] = lerpf(ha, hb, t)

func _raster_map(a: Vector2, b: Vector2) -> void:
	var i0 := maxi(int((minf(a.x, b.x) - 26 + Geo.HALF) / 2), 0); var i1 := mini(int((maxf(a.x, b.x) + 26 + Geo.HALF) / 2), M - 1)
	var j0 := maxi(int((minf(a.y, b.y) - 26 + Geo.HALF) / 2), 0); var j1 := mini(int((maxf(a.y, b.y) + 26 + Geo.HALF) / 2), M - 1)
	var ab := b - a; var l2 := maxf(ab.length_squared(), 0.001)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := Vector2(i * 2.0 + 1.0 - Geo.HALF, j * 2.0 + 1.0 - Geo.HALF)
			var d := p.distance_to(a + ab * clampf((p - a).dot(ab) / l2, 0, 1))
			if d < road_d[j * M + i]: road_d[j * M + i] = d

func _clear_marks(c: Vector2, r: float) -> void:
	## Keeps lane paint from smearing where several roads meet.
	for j in range(int((c.y - r + Geo.HALF) / 2), int((c.y + r + Geo.HALF) / 2) + 1):
		for i in range(int((c.x - r + Geo.HALF) / 2), int((c.x + r + Geo.HALF) / 2) + 1):
			if Vector2(i * 2.0 + 1 - Geo.HALF, j * 2.0 + 1 - Geo.HALF).distance_to(c) < r and road_d[j * M + i] < 4.0: road_d[j * M + i] = maxf(road_d[j * M + i], 1.6)

func rd_at(x: float, z: float) -> float:
	return road_d[clampi(int((z + Geo.HALF) / 2), 0, M - 1) * M + clampi(int((x + Geo.HALF) / 2), 0, M - 1)]

# ---------------------------------------------------------------- kitbash
func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / Geo.CELL), floori(p.z / Geo.CELL))

func at(x: float, y: float, z: float, yaw := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))

func part(shape: String, pos: Vector3, size: Vector3, col: Color, kind := 0, lit := 0.4, rot := Vector3.ZERO, solid := false) -> void:
	var b := Basis.from_euler(rot) if rot != Vector3.ZERO else Basis()
	var t := frame * Transform3D(b * Basis.from_scale(size), pos)
	var c := cell(frame.origin)
	if not kit.has(c): kit[c] = {}
	if not kit[c].has(shape): kit[c][shape] = PackedFloat32Array()
	var bf: PackedFloat32Array = kit[c][shape]
	var o := t.origin; var B := t.basis
	bf.append_array([B.x.x, B.y.x, B.z.x, o.x, B.x.y, B.y.y, B.z.y, o.y, B.x.z, B.y.z, B.z.z, o.z, col.r, col.g, col.b, 1.0, float(kind), rng.randf(), lit, 0.0])
	kit[c][shape] = bf
	if solid: collide(pos, size)

func collide(pos: Vector3, size: Vector3) -> void:
	var o := frame * pos
	var yaw := frame.basis.get_euler().y
	boxes.append_array([o.x, o.y, o.z, size.x, size.y, size.z, yaw])
	# occupancy grid keeps monsters and spawns out of buildings
	if size.y < 2.0 or pos.y - size.y * 0.5 > 3.0: return
	var ext := maxf(size.x, size.z) * 0.75 + 2.0
	var inv := frame.affine_inverse()
	for j in range(int((o.z - ext + Geo.HALF) / 2), int((o.z + ext + Geo.HALF) / 2) + 1):
		for i in range(int((o.x - ext + Geo.HALF) / 2), int((o.x + ext + Geo.HALF) / 2) + 1):
			if i < 0 or j < 0 or i >= M or j >= M: continue
			var l := inv * Vector3(i * 2.0 + 1 - Geo.HALF, frame.origin.y, j * 2.0 + 1 - Geo.HALF) - pos
			if absf(l.x) < size.x * 0.5 + 0.8 and absf(l.z) < size.z * 0.5 + 0.8: blk[j * M + i] = 1

func prop(type: String, x: float, z: float, yaw := -1.0, sc := 1.0, y := INF) -> void:
	if y == INF: y = hat(x, z)
	var c := cell(Vector3(x, 0, z))
	if not props.has(c): props[c] = {}
	if not props[c].has(type): props[c][type] = PackedFloat32Array()
	var bf: PackedFloat32Array = props[c][type]
	bf.append_array([x, y, z, rng.randf() * TAU if yaw < 0.0 else yaw, sc, rng.randf()])
	props[c][type] = bf

func add_poi(t: String, p: Vector3, extra := {}) -> void:
	var d := {"t": t, "p": p, "id": poi.size()}
	d.merge(extra)
	poi.append(d)

func pick(a: Array): return a[rng.randi() % a.size()]

const NEON := [Color("ff3d81"), Color("3df2ff"), Color("ffd23f"), Color("8dff4a"), Color("b06bff"), Color("ff7a2f")]

# ---------------------------------------------------------------- buildings
func skyscraper(x: float, z: float, w: float, d: float, h: float) -> void:
	var y := 12.0
	at(x, y, z)
	var col: Color = pick([Color("5a6b8c"), Color("7a7f94"), Color("40506e"), Color("93806f"), Color("6b5b7b"), Color("4d7280"), Color("a39a8e")])
	var g: Color = col.darkened(0.35)
	part("box", Vector3(0, 2.2, 0), Vector3(w + 1.6, 4.4, d + 1.6), g, K.WINDOWS, 0.9, Vector3.ZERO, true)
	var h1 := h if h < 34 else h * rng.randf_range(0.55, 0.75)
	part("box", Vector3(0, h1 * 0.5, 0), Vector3(w, h1, d), col, K.WINDOWS, rng.randf_range(0.2, 0.6), Vector3.ZERO, true)
	part("box", Vector3(0, h1 + 0.3, 0), Vector3(w + 0.5, 0.6, d + 0.5), g, 0, 0, Vector3.ZERO, true)
	var top := h1 + 0.6
	if h1 < h:
		var w2 := w * 0.68; var d2 := d * 0.68
		part("box", Vector3(0, (h + h1) * 0.5, 0), Vector3(w2, h - h1, d2), col.lightened(0.08), K.WINDOWS, 0.4, Vector3.ZERO, true)
		part("box", Vector3(0, h + 0.3, 0), Vector3(w2 + 0.5, 0.6, d2 + 0.5), g, 0, 0, Vector3.ZERO, true)
		top = h + 0.6
		if h > 62: 
			part("cyl", Vector3(0, top + 7, 0), Vector3(0.5, 14, 0.5), Color("b8bcc8"))
			part("sphere", Vector3(0, top + 14, 0), Vector3.ONE * 1.1, Color("ff2d2d"), K.NEON, 1)
	else:
		for k in 2 + rng.randi() % 3:
			var s := rng.randf_range(1.4, 3.0)
			part("box", Vector3(rng.randf_range(-w, w) * 0.33, top + s * 0.35, rng.randf_range(-d, d) * 0.33), Vector3(s, s * 0.7, s), Color("a8adb8"), 0, 0, Vector3.ZERO, true)
		if rng.randf() < 0.35:
			part("cyl", Vector3(w * 0.25, top + 4.5, -d * 0.25), Vector3(3.4, 3.6, 3.4), Color("8a5a3c"))
			part("cone", Vector3(w * 0.25, top + 7.0, -d * 0.25), Vector3(3.8, 1.5, 3.8), Color("5e3d2a"))
			for q in [[-1, -1], [1, 1], [-1, 1], [1, -1]]: part("box", Vector3(w * 0.25 + q[0], top + 1.4, -d * 0.25 + q[1]), Vector3(0.25, 2.8, 0.25), Color("444a55"))
		if rng.randf() < 0.55: add_poi("chest", frame * Vector3(-w * 0.2, top, d * 0.2), {"k": 1 if rng.randf() < 0.3 else 0, "roof": true})
	# vertical neon sign and street-level awning
	if rng.randf() < 0.6:
		var nc: Color = pick(NEON); var sh := minf(h1 * 0.4, 14.0)
		part("box", Vector3(w * 0.5 + 1.0, 6 + sh * 0.5, d * 0.3), Vector3(1.6, sh, 0.5), nc, K.NEON, 1)
		part("box", Vector3(w * 0.5 + 1.0, 6 + sh * 0.5, d * 0.3), Vector3(1.9, sh + 0.4, 0.4), Color("22222e"))
	if rng.randf() < 0.7: part("box", Vector3(0, 3.6, d * 0.5 + 1.6), Vector3(w * 0.7, 0.25, 1.8), pick(NEON), K.STRIPE, 0, Vector3(0.18, 0, 0))
	if rng.randf() < 0.5: add_poi("pad", frame * Vector3(-w * 0.5 - 2.6, 0, d * 0.25), {"v": sqrt(2.0 * 24.0 * (h1 + 5.0))})

func house(x: float, y: float, z: float, yaw: float, b: int) -> void:
	at(x, y, z, yaw)
	var w := rng.randf_range(8, 11); var d := rng.randf_range(7, 9)
	var fl := 1 + int(rng.randf() < 0.4)
	var wall: Color; var roof: Color
	match b:
		1: wall = pick([Color("8a5a3c"), Color("7a4f35"), Color("9a6a45")]); roof = pick([Color("2f5d46"), Color("4a3b30")])
		2: wall = pick([Color("7a4a35"), Color("8d5b45"), Color("5f4336")]); roof = Color("f2f7ff")
		3: wall = pick([Color("e2b88a"), Color("d69d6c"), Color("eccfa4")]); roof = Color("b5653c")
		4: wall = pick([Color("8b8d7a"), Color("7b7466"), Color("93886a")]); roof = Color("5a5f55")
		5: wall = pick([Color("ffffff"), Color("a8e6e0"), Color("ffc9c0"), Color("fff0b8")]); roof = pick([Color("ff8a5c"), Color("3fa7a0")])
		_: wall = pick([Color("f3e2c7"), Color("c9dbe8"), Color("efc3b4"), Color("d5e3c0"), Color("e8d2ee")]); roof = pick([Color("a8483e"), Color("4a5a78"), Color("70493a"), Color("3f6b62")])
	var h := 3.4 * fl
	part("box", Vector3(0, -2, 0), Vector3(w + 0.6, 4.4, d + 0.6), Color("8f8c88"))
	part("box", Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall, K.WINDOWS, 0.6, Vector3.ZERO, true)
	if b == 3:
		part("box", Vector3(0, h + 0.3, 0), Vector3(w + 0.6, 0.7, d + 0.6), roof, 0, 0, Vector3.ZERO, true)
		part("box", Vector3(0, h + 0.4, 0), Vector3(w - 0.2, 0.7, d - 0.2), wall.darkened(0.2))
	else:
		var rhh := rng.randf_range(2.4, 3.4)
		part("prism", Vector3(0, h + rhh * 0.5, 0), Vector3(w + 1.2, rhh, d + 1.4), roof)
		collide(Vector3(0, h + rhh * 0.3, 0), Vector3(w * 0.6, rhh * 0.6, d))
		part("box", Vector3(w * 0.28, h + rhh * 0.8, d * 0.2), Vector3(0.9, 2.4, 0.9), Color("9b5a4a"))
	part("box", Vector3(0, 1.15, d * 0.5 + 0.08), Vector3(1.3, 2.3, 0.2), roof.darkened(0.3))
	part("box", Vector3(0, 2.7, d * 0.5 + 0.9), Vector3(2.6, 0.2, 1.9), roof)
	part("box", Vector3(0, 0.1, d * 0.5 + 1.2), Vector3(2.6, 0.3, 2.4), Color("b5aea4"))

func shop(x: float, y: float, z: float, yaw: float, name: String) -> void:
	## Open-front convenience store. Pedestals are spawned at runtime.
	at(x, y, z, yaw)
	var c1: Color = pick([Color("ff7a2f"), Color("2fb8ff"), Color("35d07f"), Color("ff3d81")])
	part("box", Vector3(0, -1.9, 0), Vector3(19, 4, 11), Color("c9c4bc"), 0, 0, Vector3.ZERO, true)
	part("box", Vector3(0, 2.4, -4.8), Vector3(18, 4.8, 0.6), Color("f4f1ea"), 0, 0, Vector3.ZERO, true)
	for s in [-1, 1]: part("box", Vector3(8.8 * s, 2.4, -1.2), Vector3(0.5, 4.8, 7.6), Color("f4f1ea"), 0, 0, Vector3.ZERO, true)
	part("box", Vector3(0, 5.0, -0.6), Vector3(18.6, 0.5, 9.4), Color("e4dfd6"), 0, 0, Vector3.ZERO, true)
	part("box", Vector3(0, 5.5, 4.0), Vector3(18.8, 1.7, 0.4), c1, K.NEON, 1)
	part("box", Vector3(0, 5.05, 4.05), Vector3(18.8, 0.35, 0.4), Color.WHITE, K.NEON, 1)
	part("box", Vector3(0, 5.95, 4.05), Vector3(18.8, 0.35, 0.4), Color.WHITE, K.NEON, 1)
	for k in 4: part("box", Vector3(-6 + k * 4, 1.4, -4.2), Vector3(3.2, 2.8, 0.7), pick(NEON), K.SHUTTER, 1)
	part("box", Vector3(0, 4.6, 0), Vector3(14, 0.1, 0.5), Color("fff8e0"), K.NEON, 1)
	add_poi("shop", Vector3(x, y + 0.1, z), {"yaw": yaw, "n": name})

func gas_station(x: float, y: float, z: float, yaw: float) -> void:
	at(x, y, z, yaw)
	part("box", Vector3(0, 5.6, 0), Vector3(16, 0.9, 10), Color("e8463a"), K.NEON, 0.5, Vector3.ZERO, true)
	part("box", Vector3(0, 5.6, 0), Vector3(16.2, 0.5, 10.2), Color.WHITE)
	for s in [-5, 5]:
		part("box", Vector3(s, 2.6, 0), Vector3(0.6, 5.2, 0.6), Color("d8d8d8"), 0, 0, Vector3.ZERO, true)
		part("box", Vector3(s + 1.6, 0.9, 0), Vector3(0.9, 1.8, 0.7), Color("e8463a"), 0, 0, Vector3.ZERO, true)
	var o := frame
	for s in [-1, 1]:
		var p := o * Vector3(8.8 * s, 0, 3)
		prop("barrel", p.x, p.z)

func container_stack(x: float, y: float, z: float, yaw: float) -> void:
	at(x, y, z, yaw)
	for k in 1 + rng.randi() % 3:
		part("box", Vector3(rng.randf_range(-0.6, 0.6), 1.35 + k * 2.7, 0), Vector3(2.6, 2.7, 7.2), pick([Color("c2513f"), Color("3f7cc2"), Color("d19b3a"), Color("4b9b6a"), Color("77808c")]), K.STRIPE, 0, Vector3.ZERO, true)

func billboard(x: float, z: float, yaw: float) -> void:
	at(x, hat(x, z), z, yaw)
	for s in [-3, 3]: part("cyl", Vector3(s, 3, 0), Vector3(0.4, 8, 0.4), Color("5b6270"), 0, 0, Vector3.ZERO, true)
	part("box", Vector3(0, 8.4, 0), Vector3(11, 5.2, 0.4), Color("2a2c38"), 0, 0, Vector3.ZERO, true)
	add_poi("ad", frame * Vector3(0, 8.4, 0.25), {"yaw": yaw})

func lamp(x: float, z: float, yaw: float) -> void:
	prop("lamp", x, z, fposmod(yaw, TAU))

# ---------------------------------------------------------------- places
func _city() -> void:
	var c := Geo.CITY
	const PITCH := 46.0
	for i in range(-5, 6):
		var a := i * PITCH + PITCH * 0.5
		if absf(a) > Geo.CITY_R: continue
		var ext := sqrt(maxf(Geo.CITY_R * Geo.CITY_R - a * a, 0.0))
		_raster_map(c + Vector2(a, -ext), c + Vector2(a, ext))
		_raster_map(c + Vector2(-ext, a), c + Vector2(ext, a))
	for i in range(-4, 5):
		for j in range(-4, 5):
			var p := c + Vector2(i, j) * PITCH
			var r := p.distance_to(c)
			if r > Geo.CITY_R - 24: continue
			if absi(i) <= 1 and absi(j) <= 1: continue
			var fall := 1.0 - r / Geo.CITY_R
			# sidewalk slab
			at(p.x, 12.0, p.y)
			part("box", Vector3(0, -0.35, 0), Vector3(33, 1.0, 33), Color("a9abb3"), 0, 0, Vector3.ZERO, true)
			var kind := rng.randf()
			if kind < 0.1:
				# pocket park
				for q in 7: prop("oak", p.x + rng.randf_range(-13, 13), p.y + rng.randf_range(-13, 13), -1, rng.randf_range(0.7, 1.0), 12.1)
				for q in 4: prop("bench", p.x + rng.randf_range(-12, 12), p.y + rng.randf_range(-12, 12), -1, 1, 12.1)
				add_poi("chest", Vector3(p.x, 12.15, p.y), {"k": 1})
			elif kind < 0.45 or fall > 0.45:
				skyscraper(p.x, p.y, rng.randf_range(20, 27), rng.randf_range(20, 27), 18 + 95 * pow(fall, 1.2) * rng.randf_range(0.7, 1.25))
			else:
				for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
					if rng.randf() < 0.88: skyscraper(p.x + q[0] * 8.2, p.y + q[1] * 8.2, rng.randf_range(10, 13), rng.randf_range(10, 13), rng.randf_range(9, 24) + 40 * fall * rng.randf())
			for q in [[-15.4, -8, 0.5], [15.4, 8, 1.5], [-8, 15.4, 1.0], [8, -15.4, 0.0]]: lamp(p.x + q[0], p.y + q[1], q[2] * PI)
			if rng.randf() < 0.6: prop(pick(["vending", "hydrant", "trash", "bench"]), p.x + 14.6, p.y + rng.randf_range(-12, 12), PI * 0.5, 1, 12.12)
			for q in 3:
				if rng.randf() < 0.7:
					var along := rng.randf_range(-14, 14)
					if rng.randf() < 0.5: prop("car", p.x + 19.6, p.y + along, 0.0 if rng.randf() < 0.5 else PI)
					else: prop("car", p.x + along, p.y + 19.6, PI * 0.5 if rng.randf() < 0.5 else PI * 1.5)
	for i in range(-5, 5):
		for j in range(-5, 5): _clear_marks(c + Vector2(i + 0.5, j + 0.5) * PITCH, 8.0)
	# plaza: The Algorithm's arena, ringed by planters
	at(c.x, 12.0, c.y)
	part("cyl", Vector3(0, -0.45, 0), Vector3(118, 1.0, 118), Color("5c6178"))
	part("cyl", Vector3(0, -0.40, 0), Vector3(96, 1.0, 96), Color("454a60"))
	part("cyl", Vector3(0, -0.36, 0), Vector3(40, 1.0, 40), Color("3df2ff"), K.NEON, 0.5)
	part("cyl", Vector3(0, -0.33, 0), Vector3(38.6, 1.0, 38.6), Color("343849"))
	for k in 12:
		var a := k * TAU / 12
		at(c.x + cos(a) * 55, 12, c.y + sin(a) * 55, -a)
		part("box", Vector3(0, 0.8, 0), Vector3(3, 1.6, 6), Color("8d92a6"), 0, 0, Vector3.ZERO, true)
		prop("oak", c.x + cos(a) * 55, c.y + sin(a) * 55, -1, 0.75, 13.5)
	shop(c.x + 0, 12.0, c.y + 74.0 - 6, PI, "PAWA-MART FLAGSHIP")
	add_poi("station", Vector3(c.x + 23 + 5, 12.2, c.y + 64), {"n": "City Plaza"})
	add_poi("station", Vector3(c.x - 24, 12.2, c.y - 161), {"n": "North Terminal"})
	add_poi("gacha", Vector3(c.x - 26, 12.1, c.y + 58), {})
	add_poi("arcade", Vector3(c.x - 140, 12.2, c.y + 24), {})
	add_poi("arcade", Vector3(c.x + 161, 12.2, c.y - 23), {})

func _towns() -> void:
	for t in Geo.TOWNS:
		var h: float = flat_h[t.n]
		var c: Vector2 = t.p
		# a small street cross inside the town
		var a0 := rng.randf() * PI
		for q in 2:
			var d: Vector2 = Vector2.from_angle(a0 + q * PI * 0.5) * (t.r - 6)
			_raster_map(c - d, c + d)
		_clear_marks(c, 17.0)
		var placed: Array[Vector2] = []
		var free := func(p: Vector2, r: float) -> bool:
			for o in placed: if o.distance_to(p) < r: return false
			return true
		# shop on the main crossing
		var sd := Vector2.from_angle(a0 + PI * 0.25)
		var sp: Vector2 = c + sd * 22.0
		shop(sp.x, h, sp.y, atan2(-sd.x, -sd.y), ["Konbini 24/8", "Bait & Ballistics", "Lodge Gift Shop", "Last Chance Fuel", "Surplus Store", "Duty Free-ish"][t.b])
		placed.append(sp); placed.append(sp + sd.orthogonal() * 8); placed.append(sp - sd.orthogonal() * 8)
		var st: Vector2 = c - sd * 15.0
		add_poi("station", Vector3(st.x, h, st.y), {"n": t.n})
		placed.append(st)
		var gp: Vector2 = c + sd.orthogonal() * 16.0
		add_poi("gacha", Vector3(gp.x, h, gp.y), {}); placed.append(gp)
		if t.b == 0:
			add_poi("spawn", Vector3(c.x, h, c.y), {})
			for k in 3: 
				var dp: Vector2 = c - sd.orthogonal() * 17.0 + sd * (k * 4.0 - 4.0)
				add_poi("dummy", Vector3(dp.x, h, dp.y), {}); placed.append(dp)
		var tries := 0; var made := 0
		while tries < 900 and made < 17:
			tries += 1
			var p: Vector2 = c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (t.r + 14)
			var rd := rd_at(p.x, p.y)
			if rd < 11 or rd > 21 or not free.call(p, 15.0) or absf(hat(p.x, p.y) - h) > 2.0: continue
			placed.append(p); made += 1
			# face the nearest road
			var g := Vector2(rd_at(p.x + 3, p.y) - rd_at(p.x - 3, p.y), rd_at(p.x, p.y + 3) - rd_at(p.x, p.y - 3))
			var yaw := atan2(-g.x, -g.y)
			var y := hat(p.x, p.y)
			if t.b == 3 and made == 1: gas_station(p.x, y, p.y, yaw)
			elif t.b == 4 and rng.randf() < 0.5: container_stack(p.x, y - 2.7, p.y, yaw)
			else: house(p.x, y, p.y, yaw, t.b)
			if t.b == 0 or t.b == 5:
				for q in 2:
					var o := p + Vector2.from_angle(rng.randf() * TAU) * 9.0
					if rd_at(o.x, o.y) > 8 and free.call(o, 8.0): prop("bush", o.x, o.y)
		for k in 26:
			var p: Vector2 = c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8, t.r + 10)
			var rd := rd_at(p.x, p.y)
			if rd > 5.6 and rd < 8.0 and free.call(p, 6.0): lamp(p.x, p.y, rng.randf() * TAU); placed.append(p)
			elif rd > 8.0 and free.call(p, 6.0):
				placed.append(p)
				prop(pick(["bench", "trash", "vending", "hydrant", "barrel"]), p.x, p.y)
			elif rd > 2.0 and rd < 3.4 and free.call(p, 9.0): prop("car", p.x, p.y); placed.append(p)

func _arenas() -> void:
	for a in Geo.ARENAS:
		var h: float = 12.0 if a.boss == "algorithm" else flat_h[a.boss]
		var p: Vector2 = a.p
		add_poi("beacon", Vector3(p.x, h, p.y), {"boss": a.boss, "r": a.r})
		if a.boss == "algorithm": continue
		var d := (Geo.CITY - p).normalized()
		add_poi("station", Vector3(p.x + d.x * (a.r + 18), hat(p.x + d.x * (a.r + 18), p.y + d.y * (a.r + 18)), p.y + d.y * (a.r + 18)), {"n": Geo.BOSS_NAME[a.boss] + " Outskirts"})
		for k in 14:
			var an := k * TAU / 14 + 0.2
			var q: Vector2 = p + Vector2.from_angle(an) * (a.r - 3)
			at(q.x, h, q.y, -an)
			var hh := rng.randf_range(4, 9)
			match a.boss:
				"oldgrowth": part("cyl", Vector3(0, hh * 0.4, 0), Vector3(2.6, hh, 2.6), Color("5c4030"), 0, 0, Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)), true)
				"abszero": part("cone", Vector3(0, hh * 0.5 - 0.5, 0), Vector3(3.4, hh * 1.5, 3.4), Color("a8e6ff"), K.NEON, 0.25, Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25)), true)
				"gridlock":
					for s in 1 + rng.randi() % 3: part("box", Vector3(0, 0.7 + s * 1.4, 0), Vector3(2.2, 1.3, 4.6), pick([Color("c2513f"), Color("3f7cc2"), Color("d19b3a"), Color("8a8f99")]), 0, 0, Vector3(0, rng.randf_range(-0.4, 0.4), 0), true)
				"meltdown": part("cyl", Vector3(0, 1.4, 0), Vector3(2.4, 2.8, 2.4), Color("e8c93a"), K.STRIPE, 0, Vector3.ZERO, true)
				"hermit": part("box", Vector3(0, hh * 0.4, 0), Vector3(1.0, hh, 1.0), Color("a8845c"), 0, 0, Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)), true)

func _landmarks() -> void:
	# --- forest: the hollow giant, visible from anywhere in the biome
	var p: Vector2 = Geo.ARENAS[0].p + Vector2(-88, 34)
	at(p.x, hat(p.x, p.y) - 2, p.y)
	part("cyl", Vector3(0, 32, 0), Vector3(15, 68, 15), Color("5f4433"), 0, 0, Vector3.ZERO, true)
	for k in 7:
		var a := k * TAU / 7
		part("cyl", Vector3(cos(a) * 9, 4, sin(a) * 9), Vector3(5, 18, 5), Color("523a2c"), 0, 0, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7))
		part("sphere", Vector3(cos(a) * 21, 60 + (k % 3) * 9, sin(a) * 21), Vector3(33, 21, 33), Color("2f7a4a").lightened(0.05 * (k % 3)))
	part("sphere", Vector3(0, 82, 0), Vector3(42, 26, 42), Color("47a05c"))
	# --- toxic: cooling towers and a stack
	for k in 3:
		var q: Vector2 = Geo.ARENAS[3].p + Vector2(-20 + k * 48, -98 + (k % 2) * 16)
		at(q.x, hat(q.x, q.y) - 2, q.y)
		part("tower", Vector3(0, 24, 0), Vector3(34, 50, 34), Color("b9b6a8"))
		collide(Vector3(0, 24, 0), Vector3(26, 50, 26))
		part("cyl", Vector3(0, 46, 0), Vector3(23, 0.6, 23), Color("a6ff4d"), K.NEON, 0.8)
		add_poi("steam", Vector3(q.x, hat(q.x, q.y) + 47, q.y), {})
	# --- snow: crashed satellite dish and a radio mast on a peak
	p = Geo.ARENAS[1].p + Vector2(84, -30)
	at(p.x, hat(p.x, p.y), p.y, 0.6)
	part("cone", Vector3(0, 15, 0), Vector3(44, 12, 44), Color("e6ecf5"), 0, 0, Vector3(2.4, 0, 0.3))
	part("cyl", Vector3(0, 6, 6), Vector3(4, 16, 4), Color("8a93a5"), 0, 0, Vector3(0.4, 0, 0), true)
	var pk := Vector2.ZERO; var ph := 0.0
	for k in 4000:
		var q := Vector2(rng.randf_range(-350, 420), rng.randf_range(-820, -560))
		if hat(q.x, q.y) > ph: ph = hat(q.x, q.y); pk = q
	at(pk.x, ph - 1, pk.y)
	part("box", Vector3(0, 22, 0), Vector3(1.6, 46, 1.6), Color("d9483b"), K.STRIPE, 0, Vector3.ZERO, true)
	part("sphere", Vector3(0, 46, 0), Vector3.ONE * 2.2, Color("ff2d2d"), K.NEON, 1)
	add_poi("chest", Vector3(pk.x + 3, hat(pk.x + 3, pk.y), pk.y), {"k": 2})
	# --- desert: world's largest donut
	p = Geo.TOWNS[3].p + Vector2(40, 72)
	at(p.x, hat(p.x, p.y), p.y, 0.5)
	part("cyl", Vector3(0, 6, 0), Vector3(1.4, 14, 1.4), Color("d8d8d8"), 0, 0, Vector3.ZERO, true)
	for k in 18:
		var a := k * TAU / 18
		part("sphere", Vector3(cos(a) * 7, 20 + sin(a) * 7, 0), Vector3(5.4, 5.4, 5.0), Color("c98a4b"))
		part("sphere", Vector3(cos(a) * 7, 20 + sin(a) * 7, 0.9), Vector3(4.9, 4.9, 4.4), Color("ff7ab8"), K.NEON, 0.35)
	# --- island: lighthouse and ferris wheel
	p = Geo.TOWNS[5].p + Vector2(62, 34)
	var ly := maxf(hat(p.x, p.y), 1.0)
	_flat(p, 9, 14, ly)
	at(p.x, ly - 1, p.y)
	for k in 5: part("cyl", Vector3(0, 3 + k * 5.4, 0), Vector3(8 - k * 0.8, 5.5, 8 - k * 0.8), Color("ffffff") if k % 2 else Color("e8463a"), 0, 0, Vector3.ZERO, true)
	part("cyl", Vector3(0, 29, 0), Vector3(3.4, 3, 3.4), Color("ffe9a0"), K.NEON, 1)
	part("cone", Vector3(0, 31.5, 0), Vector3(5, 2.4, 5), Color("e8463a"))
	add_poi("lighthouse", Vector3(p.x, ly + 28, p.y), {})
	p = Geo.TOWNS[5].p + Vector2(-58, 44)
	var fy := maxf(hat(p.x, p.y), 1.0)
	_flat(p, 10, 14, fy)
	add_poi("ferris", Vector3(p.x, fy + 17, p.y), {})
	at(p.x, fy, p.y)
	for s in [-1, 1]:
		for q in [-1, 1]: part("box", Vector3(q * 4.5, 8, s * 2.4), Vector3(0.6, 19, 0.6), Color("f2f2f2"), 0, 0, Vector3(0, 0, q * 0.5))
	# --- plains: wind turbines
	for q: Vector2 in [Vector2(-150, 330), Vector2(-205, 380), Vector2(150, 350), Vector2(210, 400), Vector2(245, 330), Vector2(-250, 310)]:
		at(q.x, hat(q.x, q.y), q.y)
		part("cyl", Vector3(0, 17, 0), Vector3(1.8, 36, 1.8), Color("f3f6fa"), 0, 0, Vector3.ZERO, true)
		add_poi("turbine", Vector3(q.x, hat(q.x, q.y) + 35, q.y), {"yaw": 0.4})
	# --- the broadcast tower looming over the city plaza
	at(Geo.CITY.x, 12, Geo.CITY.y - 92)
	part("box", Vector3(0, 70, 0), Vector3(15, 140, 15), Color("1d2033"), K.WINDOWS, 0.15, Vector3.ZERO, true)
	for k in 5: part("box", Vector3(0, 30 + k * 24, 0), Vector3(16, 1.2, 16), Color("ff3d81"), K.NEON, 1)
	part("cyl", Vector3(0, 160, 0), Vector3(1.6, 42, 1.6), Color("c9cede"))
	part("sphere", Vector3(0, 182, 0), Vector3.ONE * 4, Color("ff3d81"), K.NEON, 1)
	# --- roadside dressing
	for r in roadside:
		var o: Vector2 = r[0]; var d: Vector2 = r[1]
		var n := d.orthogonal()
		if o.distance_to(Geo.CITY) < Geo.CITY_R + 12 or r[3] < 75 or r[4] < 75: continue
		var v := rng.randf()
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		if v < 0.10: billboard(o.x + n.x * 15 * side, o.y + n.y * 15 * side, atan2(-n.x * side, -n.y * side) + 0.5)
		elif v < 0.5: lamp(o.x + n.x * 6.6 * side, o.y + n.y * 6.6 * side, atan2(-n.x * side, -n.y * side))
		elif v < 0.72: prop("car", o.x + n.x * 2.4 * side, o.y + n.y * 2.4 * side, fposmod(atan2(d.x, d.y) + rng.randf_range(-0.5, 0.5), TAU))
		elif v < 0.78: 
			for k in 3: prop("barrel", o.x + n.x * (8 + k * 1.3) * side, o.y + n.y * (8 + k * 1.3) * side)
		if rng.randf() < 0.09: add_poi("chest", _g(o + n * 10.5 * side), {"k": 0})

func _g(p: Vector2) -> Vector3: return Vector3(p.x, hat(p.x, p.y), p.y)

func _open(p: Vector2, margin := 0.0) -> bool:
	if hat(p.x, p.y) < 1.2 or rd_at(p.x, p.y) < 9 + margin: return false
	if p.distance_to(Geo.CITY) < Geo.CITY_R + 6 + margin: return false
	for t in Geo.TOWNS: if p.distance_to(t.p) < t.r + 16 + margin: return false
	for a in Geo.ARENAS: if p.distance_to(a.p) < a.r + 6 + margin: return false
	return blk[clampi(int((p.y + Geo.HALF) / 2), 0, M - 1) * M + clampi(int((p.x + Geo.HALF) / 2), 0, M - 1)] == 0

func slope(p: Vector2) -> float:
	return absf(hat(p.x + 4, p.y) - hat(p.x - 4, p.y)) + absf(hat(p.x, p.y + 4) - hat(p.x, p.y - 4))

func _wild() -> void:
	# monster camps with guaranteed loot
	var camps: Array[Vector2] = []
	var tries := 0
	while camps.size() < 52 and tries < 20000:
		tries += 1
		var p := Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900))
		if p.length() > 900 or not _open(p, 22) or slope(p) > 3.5: continue
		var ok := true
		for c in camps: if c.distance_to(p) < 105: ok = false; break
		if not ok: continue
		camps.append(p)
		var b := biome_at(p.x, p.y)
		var h := hat(p.x, p.y)
		_flat(p, 11, 12, h)
		add_poi("camp", Vector3(p.x, h, p.y), {"b": b})
		add_poi("chest", Vector3(p.x, h, p.y), {"k": 1 if rng.randf() < 0.55 else 0, "camp": true})
		if rng.randf() < 0.35: add_poi("chest", Vector3(p.x + 5, h, p.y + 3), {"k": 2 if rng.randf() < 0.25 else 0, "camp": true})
		if rng.randf() < 0.22: add_poi("arcade", Vector3(p.x - 7, h, p.y - 4), {})
		if rng.randf() < 0.22: add_poi("blood", Vector3(p.x - 6, h, p.y + 6), {})
		at(p.x, h, p.y, rng.randf() * TAU)
		match b:
			0, 1:
				for k in 3:
					var a := k * 2.1; prop("tent", p.x + cos(a) * 8, p.y + sin(a) * 8, fposmod(-a, TAU), 1, h)
			2:
				for k in 5:
					var a := k * 1.26; prop("crystal", p.x + cos(a) * 9, p.y + sin(a) * 9, -1, rng.randf_range(0.8, 1.6), h - 0.2)
			3:
				for k in 3:
					var a := k * 2.1; prop("car", p.x + cos(a) * 8, p.y + sin(a) * 8, -1, 1, h)
				prop("barrel", p.x + 3, p.y - 3, -1, 1, h)
			4:
				container_stack(p.x + 8, h - 2.7, p.y, 0.4); container_stack(p.x - 8, h - 2.7, p.y + 2, 1.2)
				for k in 4: prop("barrel", p.x + rng.randf_range(-6, 6), p.y + rng.randf_range(4, 7), -1, 1, h)
			5:
				for k in 5:
					var a := k * 1.26; prop("palm", p.x + cos(a) * 9, p.y + sin(a) * 9, -1, 1, h)
	# loose chests
	var got := 0; tries = 0
	while got < 75 and tries < 20000:
		tries += 1
		var p := Vector2(rng.randf_range(-930, 930), rng.randf_range(-930, 930))
		if p.length() > 920 or not _open(p) or slope(p) > 5.0: continue
		got += 1
		add_poi("chest", _g(p), {"k": 0 if rng.randf() < 0.72 else (1 if rng.randf() < 0.75 else 2)})
	# launch pads at the foot of cliffs
	got = 0; tries = 0
	while got < 34 and tries < 30000:
		tries += 1
		var p := Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900))
		if p.length() > 900 or not _open(p) or slope(p) > 3.0: continue
		var bh := 0.0
		for k in 8:
			var q := p + Vector2.from_angle(k * TAU / 8) * 22.0
			bh = maxf(bh, hat(q.x, q.y) - hat(p.x, p.y))
		if bh < 16: continue
		got += 1
		add_poi("pad", _g(p), {"v": sqrt(2 * 24.0 * (bh + 8))})
	# vegetation by jittered grid
	var dens := FastNoiseLite.new(); dens.seed = 99; dens.frequency = 0.015
	for j in range(-125, 125):
		for i in range(-125, 125):
			var p := Vector2(i * 7.6 + rng.randf_range(-3, 3), j * 7.6 + rng.randf_range(-3, 3))
			if p.length() > 960: continue
			var h := hat(p.x, p.y)
			if h < 1.4: continue
			var b := biome_at(p.x, p.y)
			var v := rng.randf(); var dn := dens.get_noise_2d(p.x, p.y)
			var type := ""; var sc := rng.randf_range(0.8, 1.35)
			var sl := slope(p)
			match b:
				0: type = "oak" if v < 0.05 + dn * 0.16 else ("bush" if v < 0.14 else ("rock" if v < 0.155 else ("birch" if v < 0.18 else "")))
				1: type = "pine" if v < 0.42 + dn * 0.5 else ("oak" if v < 0.5 else ("bush" if v < 0.6 else ("rock" if v < 0.63 else ("shroom" if v < 0.65 else ""))))
				2: type = "snowpine" if v < 0.16 + dn * 0.4 and h < 110 else ("rock" if v < 0.22 else ("crystal" if v < 0.235 else ""))
				3: type = "cactus" if v < 0.045 else ("rock" if v < 0.085 else ("dead" if v < 0.1 else ("drybush" if v < 0.16 else "")))
				4: type = "dead" if v < 0.11 + dn * 0.12 else ("shroom" if v < 0.17 else ("rock" if v < 0.2 else ("barrel" if v < 0.212 else "")))
				5: type = "palm" if v < 0.14 + dn * 0.15 else ("bush" if v < 0.22 else ("rock" if v < 0.24 else ""))
			if type == "" or (sl > 7.0 and type != "rock") or not _open(p): continue
			var near := false
			for c in camps: if c.distance_to(p) < 14: near = true; break
			if not near: prop(type, p.x, p.y, -1, sc * (1.5 if type == "rock" and rng.randf() < 0.2 else 1.0), h - 0.15)

func _map_image() -> void:
	var img := Image.create(M, M, false, Image.FORMAT_RGBA8)
	var pal := [Color("7cbf52"), Color("4c8f4a"), Color("eef5ff"), Color("e3ad68"), Color("7f8a45"), Color("8fcf62"), Color("9a9ca6")]
	var alt := [Color("9ccf5c"), Color("5f9d47"), Color("d5e6f7"), Color("d1915a"), Color("9c8f4a"), Color("b0d66a"), Color("8f919c")]
	var cols := PackedColorArray(); cols.resize(N * N)
	for j in N:
		for i in N:
			var b := W[j * N + i]
			var x := i * S; var z := j * S
			var c: Color = pal[b].lerp(alt[b], clampf(n2.get_noise_2d(x, z) + 0.5, 0, 1))
			var h := H[j * N + i]
			var sand := Color("f0dba0") if b != 4 else Color("6f7a3a")
			if b == 5: c = c.lerp(sand, smoothstep(9.0, 4.0, h))
			elif b != 2 and b != 3: c = c.lerp(sand, smoothstep(3.2, 1.8, h))
			if h < 0: c = c.lerp(Color("5f8f7a") if b != 4 else Color("4d5a22"), clampf(-h / 8.0, 0, 1))
			cols[j * N + i] = c
	# blur biome colours so borders feather
	for _k in 3:
		var o := cols.duplicate()
		for j in range(1, N - 1):
			for i in range(1, N - 1):
				var q := j * N + i
				cols[q] = (o[q] * 2.0 + o[q - 1] + o[q + 1] + o[q - N] + o[q + N]) / 6.0
	for j in M:
		for i in M:
			var fx := i * 0.5; var fz := j * 0.5
			var a := int(fx); var b := int(fz)
			fx -= a; fz -= b
			var q := b * N + a
			var c: Color = cols[q].lerp(cols[q + 1], fx).lerp(cols[q + N].lerp(cols[q + N + 1], fx), fz)
			c.a = clampf(road_d[j * M + i] / 24.0, 0, 1)
			img.set_pixel(i, j, c)
	data.map = img
	# human-readable preview with roads and points of interest
	var pv := img.duplicate() as Image
	for j in M:
		for i in M:
			var c := pv.get_pixel(i, j)
			var x := i * 2.0 - Geo.HALF; var z := j * 2.0 - Geo.HALF
			var h := hat(x, z)
			var sh := clampf(1.0 + (hat(x - 4, z - 4) - h) * -0.06, 0.5, 1.4)
			if h < 0: c = Color("2f78b8").lerp(Color("1c4f8a"), clampf(-h / 20, 0, 1)); sh = 1.0
			if c.a * 24 < 5.0 and h > 0: c = Color("4a4d57")
			if blk[j * M + i]: c = Color("22242c")
			pv.set_pixel(i, j, Color(c.r * sh, c.g * sh, c.b * sh))
	pv.save_webp("res://data/map_ui.webp", true, 0.86)
	for p in poi:
		var col: Color = {"chest": Color.GOLD, "station": Color.CYAN, "beacon": Color.RED, "camp": Color.ORANGE, "shop": Color.MAGENTA, "pad": Color.WHITE}.get(p.t, Color.BLACK)
		pv.fill_rect(Rect2i(int((p.p.x + 1024) / 2) - 2, int((p.p.z + 1024) / 2) - 2, 5, 5), col)
	pv.save_png(ProjectSettings.globalize_path("res://").path_join("../shots/map.png"))
