class_name WorldGen
extends RefCounted
## Makes the open world out of a number. 0 is the map everybody knows, which ships as data/world.res (tools/bake_world.gd
## writes it). Any other number is a map of its own: Geo.shuffle() deals the regions out in another order, and the land,
## the roads and the camps are new as well. Only the city always stands the way it does.
## Whoever plays together builds the same world from the same number, so nothing in here may depend on anything else:
## no randf(), no clocks, no settings, nothing the graphics card has computed.
const N := Geo.N
const S := Geo.STEP
const M := 1280
const CITY_SEED := 4242
enum K { PLAIN, WINDOWS, NEON, STRIPE, SHUTTER }

var sd := 0
var classic := true
var rng := RandomNumberGenerator.new()
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var warp := FastNoiseLite.new()
var H := PackedFloat32Array()
var W := PackedByteArray()
var data := WorldData.new()
var road_d := PackedFloat32Array()     # M x M distance to road centre
var road_k := PackedInt32Array()       # which of them are near a road at all
var kit := {}
var props := {}
var boxes := PackedFloat32Array()
var blk := PackedByteArray()
var poi: Array = []
var frame := Transform3D()
var cone := Vector2(452, -372)         # the volcano
var peak := Vector2(493, -800)         # the middle of Mount Overtime
var pad_at := Vector2.INF              # the foot of the way up Mount Overtime, there as well
var hole := Vector2.INF                # the way down to The Backlog, on a map that is not the classic one
var ok := PackedByteArray()            # ground that can be walked to without crossing a harder region
var share := {}                        # region -> how much of it that is
var dice := PackedInt32Array()         # seeds for everything
var tick := Callable()                 # called with 0..1 now and then, so a loading screen can move

func _init(number := 0) -> void:
	sd = number; classic = sd == 0; Geo.shuffle(sd)
	dice = PackedInt32Array([CITY_SEED, 11, 23, 51, 99, 958914])      # the last one deals out the lootboxes: some in every region, none on a roof without a way up
	if not classic:
		rng.seed = sd * 7919 + 17
		for i in dice.size(): dice[i] = rng.randi() & 0x3fffffff
		cone = _roomy(Geo.B.LAVA); peak = _roomy(Geo.B.SNOW)
	rng.seed = dice[0]; thin.seed = dice[5]
	for a in [[n1, dice[1], 0.0042], [n2, dice[2], 0.012], [warp, dice[3], 0.006]]:
		a[0].seed = a[1]; a[0].frequency = a[2]; a[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		a[0].fractal_octaves = 3
	H.resize(N * N); W.resize(N * N); road_d.resize(M * M); road_d.fill(999.0); blk.resize(M * M)

func _tell(f: float) -> void: if tick.is_valid(): await tick.call(f)

func land() -> bool:
	## Ground and roads. False when somebody could not get everywhere: try the next number.
	await _heights()
	_flats()
	_roads()
	_flats_final()
	await _tell(0.55)
	return classic or _walkable()

func finish() -> WorldData:
	## Everything that stands on it.
	if not classic: rng.seed = CITY_SEED; for i in 22: rng.randf()      # the city is dealt with the cards it always had
	_city()
	if not classic: rng.seed = dice[4]
	await _tell(0.62)
	_towns()
	_arenas()
	_landmarks()
	await _tell(0.7)
	_wild()
	await _tell(0.85)
	_sea()
	_map_image()
	data.heights = H; data.biome = W; data.block = blk; data.boxes = boxes; data.poi = poi; data.kit = kit; data.props = props
	await _tell(1.0)
	return data

func mark() -> int:
	## The same for everybody who has the same world.
	return hash([H.to_byte_array(), W, blk, boxes.to_byte_array(), kit, props, poi.map(func(p): return [p.t, p.p, p.id]), Geo.REALMS[3].c, Geo.turns])

func _roomy(b: int) -> Vector2:
	## The spot in a region with the most space around it, for a mountain.
	var lines := _edges(); var q := Geo.sector(b); var best := Vector2.ZERO; var bd := -1e9; var t: Vector2 = Geo.town(b).p; var a: Vector2 = Geo.arena_in(b).p
	for i in range(1, 24):
		for j in range(1, 8):
			var an := deg_to_rad(lerpf(q[0], q[1], i / 24.0)); var r := lerpf(q[2], q[3], j / 8.0); var p := Vector2(cos(an), sin(an)) * r
			var d := minf(minf(p.distance_to(t), p.distance_to(a)), minf(minf(i, 24 - i) / 24.0 * deg_to_rad(q[1] - q[0]) * r, minf(r - q[2], q[3] - r) + 70.0) * 1.5); d = minf(d, p.distance_to(Geo.CITY) - Geo.CITY_R)
			for e in lines: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])))
			if d > bd: bd = d; best = p
	return best

# ---------------------------------------------------------------- terrain
func _heights() -> void:
	var cut := Vector2.from_angle(deg_to_rad(Geo.STRAIT))
	var w := PackedFloat64Array(); w.resize(Geo.MAIN); var on := PackedInt32Array()
	var sides := [Geo.INNER, Geo.OUTER]
	for j in N:
		if j % 64 == 63: await _tell(0.45 * j / N)
		var z := j * S - Geo.HALF
		for i in N:
			var x := i * S - Geo.HALF
			var r := sqrt(x * x + z * z)
			var wob := warp.get_noise_2d(x * 1.7, z * 1.7)
			var land := smoothstep(1150.0, 1030.0, r + wob * 85.0) * smoothstep(140.0, 205.0, r + wob * 45.0)
			if land > 0.0 and x * cut.x + z * cut.y > 0.0: land *= smoothstep(48.0, 112.0, absf(x * cut.y - z * cut.x) + wob * 35.0)
			# which regions: the same as Geo.weights, without making lists
			var wx := x; var wz := z
			if land > 0.0: wx += warp.get_noise_2d(x, z) * 60.0; wz += warp.get_noise_2d(x + 900, z - 700) * 60.0
			var wr := sqrt(wx * wx + wz * wz); var a := fposmod(rad_to_deg(atan2(wz, wx)) - Geo.STRAIT, 360.0); var arc := maxf(wr, 60.0) * PI / 180.0
			var sea := smoothstep(Geo.RING - 55.0, Geo.RING + 55.0, wr)
			on.clear()
			for k in 2:
				var part_of := sea if k == 1 else 1.0 - sea
				if part_of <= 0.0: continue
				var before := 1.0
				for s in sides[k]:
					var past := smoothstep(-50.0, 50.0, (a - s[0]) * arc) if s[0] < 360.0 else 0.0
					if before > past: w[s[1]] = (before - past) * part_of; on.append(s[1])
					before = past
					if past <= 0.0: break
			var best := 0
			if on.size() == 1: best = on[0]
			else:
				on.sort(); var top := 0.0
				for b in on: if w[b] > top: top = w[b]; best = b
			W[j * N + i] = best
			if land <= 0.0: H[j * N + i] = -26.0; continue
			var h := 0.0
			for b in on: h += w[b] * _bh(b, x, z)
			H[j * N + i] = lerpf(-26.0, h, land)

func _bh(b: int, x: float, z: float) -> float:
	match b:
		Geo.B.PLAINS: return 9.0 + n1.get_noise_2d(x, z) * 12.0 + n2.get_noise_2d(x, z) * 2.5
		Geo.B.FOREST:
			var v := 15.0 + n1.get_noise_2d(x, z) * 24.0 + n2.get_noise_2d(x, z) * 7.0
			return v if v > 1.0 else lerpf(v, -5.0, 0.6)
		Geo.B.SNOW:
			var rg := 1.0 - absf(n1.get_noise_2d(x * 1.15 + 300, z * 1.15))
			var pk := smoothstep(330.0, 60.0, Vector2(x, z).distance_to(peak))
			return 24.0 + pk * 34.0 + pow(rg, 3.0) * (34.0 + 116.0 * pk) + n2.get_noise_2d(x, z) * 8.0
		Geo.B.DESERT:
			# Legacy placement field only. Changing it reshuffles every
			# later loot slot. RouteFloor.valley removes these steps before
			# building the terrain, collision and distant meshes.
			var m := n1.get_noise_2d(x * 1.3 - 500, z * 1.3)
			var mesa := smoothstep(0.16, 0.22, m) * 20.0 + smoothstep(0.32, 0.37, m) * 18.0
			return 9.0 + mesa + absf(n2.get_noise_2d(x * 0.7, z * 1.6)) * 7.0
		Geo.B.TOXIC: return 4.6 + n1.get_noise_2d(x, z) * 7.0 + n2.get_noise_2d(x, z) * 5.0
		Geo.B.ISLAND:
			var isl := n1.get_noise_2d(x * 1.5 + 80, z * 1.5 - 60)
			return -9.0 + 26.0 * smoothstep(0.0, 0.42, isl + 0.08) + n2.get_noise_2d(x, z) * 1.5
		Geo.B.GRAVE: return 14.0 + n1.get_noise_2d(x, z) * 15.0 + n2.get_noise_2d(x, z) * 5.0
		Geo.B.ZEN:            # terraced gardens with ponds between them
			var t := (13.0 + n1.get_noise_2d(x, z) * 24.0 + n2.get_noise_2d(x, z) * 3.0) / 5.0; var f := t - floorf(t)
			return 5.0 * (floorf(t) + smoothstep(0.5, 0.95, f)) + 0.8
		Geo.B.LAVA:
			var rg := 1.0 - absf(n1.get_noise_2d(x * 1.5 + 90, z * 1.5 + 400))
			var v := maxf(10.0 + pow(rg, 4.0) * 26.0 + n2.get_noise_2d(x, z) * 6.0, 9.0); var d := Vector2(x, z).distance_to(cone)
			v = lerpf(v, 5.2, smoothstep(-0.16, -0.26, n1.get_noise_2d(x * 1.9 + 700, z * 1.9)))
			return v if d > 150.0 else maxf(v, 112.0 * pow(maxf(1.0 - d / 150.0, 0.0), 1.35) + 9.0) - 26.0 * smoothstep(26.0, 10.0, d)
		Geo.B.VOID: return 8.0 + 3.6 * floorf(clampf(n1.get_noise_2d(x, z) * 0.62 + 0.5, 0.0, 0.99) * 6.0)
	return 12.0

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
	_flat(Geo.CITY, Geo.CITY_R, 50.0, 12.0, Geo.B.CITY)
	for t in Geo.TOWNS:
		flat_h[t.n] = t.h
		_flat(t.p, t.r, 60.0, t.h, t.b)
	for a in Geo.ARENAS:
		flat_h[a.boss] = a.h
		if a.boss == "algorithm": continue
		if a.boss == "burnrate": _rim(a.p, a.r + 24.0, 26.0, a.h + 22.0)
		_flat(a.p, a.r, 60.0 if a.boss != "burnrate" else 26.0, a.h, a.b)
	_flat(Vector2(0, 330), 34.0, 40.0, hat(0, 330))        # the village green

func _rim(p: Vector2, r: float, w: float, h: float) -> void:
	## A crater wall around an arena.
	for j in N:
		for i in N:
			var d := absf(Vector2(i * S - Geo.HALF, j * S - Geo.HALF).distance_to(p) - r)
			if d < w: H[j * N + i] = maxf(H[j * N + i], lerpf(H[j * N + i], h, smoothstep(w, 0.0, d)))

func _flats_final() -> void:
	_flat(Geo.CITY, Geo.CITY_R - 6, 30.0, 12.0)
	for t in Geo.TOWNS: _flat(t.p, t.r * 0.8, 24.0, flat_h[t.n])
	for a in Geo.ARENAS:
		if a.boss != "algorithm": _flat(a.p, a.r, 14.0, flat_h[a.boss])
		if classic or a.boss == "algorithm": continue
		var s := _stop_at(a); if hat(s.x, s.y) < 2.0: _flat(s, 9.0, 14.0, 2.4)      # its station may lie past the beach of a small island

func _stop_at(a: Dictionary) -> Vector2:      # the station of an arena
	return crater_stop(a, func(p): return rd_at(p.x, p.y) > 12.0) if a.boss == "burnrate" else a.p + (Geo.CITY - a.p).normalized() * (a.r + 18)
static func crater_stop(a: Dictionary, free := Callable()) -> Vector2:
	## Outside this arena there is only the wall of its crater, too steep to walk. So the station stands inside, at the edge of the floor:
	## between two of the 14 rocks around it (see _arenas), as close to the side of the city as the road leaves room for.
	var to: float = (Geo.CITY - a.p).angle(); var l := range(14).map(func(k): return (k + 0.5) * TAU / 14 + 0.2)
	l.sort_custom(func(x, y): return absf(angle_difference(x, to)) < absf(angle_difference(y, to)))
	var at := l.map(func(an): return a.p + Vector2.from_angle(an) * (a.r - 2))
	if free.is_valid(): for p in at: if free.call(p): return p
	return at[0]

static func _edges() -> Array:
	## From where to where the roads run.
	var T := Geo.TOWNS
	var A := Geo.ARENAS
	var c := Geo.CITY
	var R := Geo.CITY_R - 4
	var gate := func(q: Vector2) -> Vector2: return c + (Vector2(signf(q.x) * R, 0) if absf(q.x) > absf(q.y) else Vector2(0, signf(q.y) * R))
	var edges := []
	for k in T.size() - 1: edges.append([T[k].p, T[k + 1].p])          # the high road, one level at a time
	edges.append([T[0].p, T[2].p]); edges.append([T[-1].p, gate.call(T[-1].p - c)]); edges.append([A[-2].p, gate.call(A[-2].p - c)])
	for a in A: if a.boss != "algorithm": edges.append([Geo.town(a.b).p, a.p])
	return edges

func _roads() -> void:
	var edges := _edges()
	var rh := PackedFloat32Array(); rh.resize(N * N)
	var rdist := PackedFloat32Array(); rdist.resize(N * N); rdist.fill(999.0)
	for e in edges:
		var p: Vector2 = e[0]; var q: Vector2 = e[1]
		var L := p.distance_to(q)
		var cnt := int(L / 8.0) + 2
		var side := (q - p).orthogonal().normalized()
		var pts := PackedVector2Array(); var hs := PackedFloat32Array(); var low := PackedFloat32Array()
		var sd := rng.randf() * 1000.0
		for k in cnt:
			var t := k / float(cnt - 1)
			var o := p.lerp(q, t) + side * n1.get_noise_1d(sd + t * L * 1.2) * 95.0 * sin(t * PI)
			pts.append(o); low.append(8.5 if biome_at(o.x, o.y) == Geo.B.LAVA else 2.6); hs.append(maxf(hat(o.x, o.y), low[k]))
		for _it in 500:
			for k in range(1, cnt - 1): hs[k] = maxf((hs[k - 1] + hs[k] * 2 + hs[k + 1]) * 0.25, low[k])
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
			var k := j * M + i
			if d < road_d[k]:
				if road_d[k] > 24.0 and d <= 24.0: road_k.append(k)
				road_d[k] = d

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

const LOOSE := 0.108     # share of the unguarded lootbox spots that hold one
const GUARDED := 0.3     # and of those in a camp
var thin := RandomNumberGenerator.new()      # its own dice, so changing these moves nothing else on the map
func add_poi(t: String, p: Vector3, extra := {}) -> void:
	if t == "chest" and not extra.has("sure") and thin.randf() > (GUARDED if extra.has("camp") else LOOSE): return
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
	var top := h1 + 0.6; var up_there := []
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
		if rng.randf() < 0.55: up_there = [frame * Vector3(-w * 0.2, top, d * 0.2), {"k": 1 if rng.randf() < 0.3 else 0, "roof": true}]
		if classic and not up_there.is_empty(): add_poi("chest", up_there[0], up_there[1].merged({"sure": true}) if Extras.ROOFS.any(func(q): return absf(up_there[0].y - q[1]) < 0.1 and Vector2(up_there[0].x, up_there[0].z).distance_to(q[0]) < 30.0) else up_there[1])      # a pad without a prize is a sad thing
	# vertical neon sign and street-level awning
	if rng.randf() < 0.6:
		var nc: Color = pick(NEON); var sh := minf(h1 * 0.4, 14.0)
		part("box", Vector3(w * 0.5 + 1.0, 6 + sh * 0.5, d * 0.3), Vector3(1.6, sh, 0.5), nc, K.NEON, 1)
		part("box", Vector3(w * 0.5 + 1.0, 6 + sh * 0.5, d * 0.3), Vector3(1.9, sh + 0.4, 0.4), Color("22222e"))
	if rng.randf() < 0.7: part("box", Vector3(0, 3.6, d * 0.5 + 1.6), Vector3(w * 0.7, 0.25, 1.8), pick(NEON), K.STRIPE, 0, Vector3(0.18, 0, 0))
	if rng.randf() < 0.5:
		add_poi("pad", frame * Vector3(-w * 0.5 - 2.6, 0, d * 0.25), {"v": sqrt(2.0 * 24.0 * (h1 + 5.0))})
		if not classic and not up_there.is_empty(): add_poi("chest", up_there[0], up_there[1])      # only where there is a way up. The classic map has three more pads, see Extras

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
		7: wall = pick([Color("6b6478"), Color("7d7486"), Color("5a5468")]); roof = pick([Color("3a2f4a"), Color("7a3f2a")])
		8: wall = pick([Color("f6efe2"), Color("efe3d0"), Color("e4d2c0")]); roof = pick([Color("b8433a"), Color("3d5a66")])
		9: wall = pick([Color("5a4a48"), Color("4a3f42"), Color("6e5048")]); roof = pick([Color("2b2426"), Color("a83a20")])
		10: wall = pick([Color("2a2f5c"), Color("1f2448"), Color("3a3478")]); roof = pick([Color("3dd8f5"), Color("ff3d9a")])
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

func shop(x: float, y: float, z: float, yaw: float, name: String, b: int) -> void:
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
	add_poi("shop", Vector3(x, y + 0.1, z), {"yaw": yaw, "n": name, "b": b})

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
	var mart := c + Vector2(-3.0, -3.0 * PITCH - 7.5)      # the shop is at North Terminal: nobody should have to go shopping beside a boss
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
					if i == 0 and j == -3 and q[0] == 1 and q[1] == -1:      # the shop stands here. The tower is still dealt, or every card after it would be another one
						var was := [kit, boxes, blk, poi]; kit = {}; boxes = PackedFloat32Array(); blk = blk.duplicate(); poi = poi.duplicate()
						if rng.randf() < 0.88: skyscraper(p.x + q[0] * 8.2, p.y + q[1] * 8.2, rng.randf_range(10, 13), rng.randf_range(10, 13), rng.randf_range(9, 24) + 40 * fall * rng.randf())
						kit = was[0]; boxes = was[1]; blk = was[2]; poi = was[3]
					elif rng.randf() < 0.88: skyscraper(p.x + q[0] * 8.2, p.y + q[1] * 8.2, rng.randf_range(10, 13), rng.randf_range(10, 13), rng.randf_range(9, 24) + 40 * fall * rng.randf())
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
	shop(mart.x, 12.1, mart.y, PI, "PAWA-MART FLAGSHIP", Geo.B.CITY)
	poi[-1].save_p = Vector3(c.x, 12.1, c.y + 68.0)      # where it was, beside the arena: saves know the map by where its places are
	add_poi("station", Vector3(c.x + 23 + 5, 12.2, c.y + 64), {"n": "City Plaza"})
	add_poi("station", Vector3(c.x - 24, 12.2, c.y - 161), {"n": "North Terminal"})
	add_poi("gacha", Vector3(mart.x + 16.5, 12.15, mart.y - 5.0), {"save_p": Vector3(c.x - 26, 12.1, c.y + 58)})      # beside it, as in every town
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
		if not classic:      # the corner that the roads out of town leave free
			var bd := -1.0; var way := sd
			for q in 4:
				var e := way.rotated(q * PI * 0.5); var w := e.orthogonal() * 8.0; var d := [e * 22.0, e * 22.0 + w, e * 22.0 - w, e * 27.0].map(func(o): return rd_at(c.x + o.x, c.y + o.y)).min() as float
				if d > bd: bd = d; sd = e
		var sp: Vector2 = c + sd * 22.0
		shop(sp.x, h, sp.y, atan2(-sd.x, -sd.y), t.shop, t.b)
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
		var st := _stop_at(a)
		add_poi("station", Vector3(st.x, hat(st.x, st.y), st.y), {"n": Geo.BOSS_NAME[a.boss] + " Outskirts"})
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
				"hoa":
					part("box", Vector3(0, 0.8, 0), Vector3(1.0, 2.0, 12.0), Color("f7f9ff"), 0, 0, Vector3.ZERO, true)
					part("box", Vector3(0, 2.0, 0), Vector3(1.3, 0.3, 12.4), Color("dfe6f2"))
					for i in 6: part("prism", Vector3(0, 2.4, -5.0 + i * 2.0), Vector3(0.5, 0.9, 1.2), Color("f7f9ff"))
				"headhunter": part("box", Vector3(0, hh * 0.3, 0), Vector3(3.0, hh * 0.9, 0.9), Color("77707f"), 0, 0, Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)), true); part("cyl", Vector3(0, hh * 0.75, 0), Vector3(3.0, 0.9, 3.0), Color("77707f"), 0, 0, Vector3(PI / 2, 0, 0))
				"innerpeace": part("cyl", Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 2.6), Color("a8a49a"), 0, 0, Vector3.ZERO, true); part("sphere", Vector3(0, 1.0 + hh * 0.18, 0), Vector3(2.4, hh * 0.4, 2.4), Color("8f8b82"))
				"burnrate": part("cone", Vector3(0, hh * 0.5, 0), Vector3(4.2, hh * 1.4, 4.2), Color("2e2628"), 0, 0, Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)), true); part("cone", Vector3(0, hh * 0.95, 0), Vector3(1.4, hh * 0.5, 1.4), Color("ff6a1f"), K.NEON, 1)
				"bluescreen": part("box", Vector3(0, hh * 0.5, 0), Vector3(2.2, hh, 2.2), Color("141834"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, hh + 0.15, 0), Vector3(2.4, 0.3, 2.4), pick([Color("3dd8f5"), Color("ff3d9a")]), K.NEON, 1)
				"hermit": part("box", Vector3(0, hh * 0.4, 0), Vector3(1.0, hh, 1.0), Color("a8845c"), 0, 0, Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)), true)

func _aside(c: Vector2, off: Vector2, r: float, around := [Vector2.ZERO]) -> Vector2:
	## Landmarks were placed by hand beside their town or arena on the classic map. Elsewhere the roads leave in other directions, so
	## they walk around it until nothing is in the way. Returns how far they had to move. around: other parts that need room too.
	if classic: return Vector2.ZERO
	for k in 36:
		var o := off.rotated((k + 1) / 2 * (1 if k % 2 else -1) * TAU / 36.0)
		if around.all(func(q): return _spare(c + o + q, r)): return o - off
	return Vector2.ZERO
func _spare(p: Vector2, r: float) -> bool:
	if rd_at(p.x, p.y) < r + 9.0 or hat(p.x, p.y) < 1.2 or p.distance_to(Geo.CITY) < Geo.CITY_R + r: return false
	if blk[clampi(int((p.y + Geo.HALF) / 2), 0, M - 1) * M + clampi(int((p.x + Geo.HALF) / 2), 0, M - 1)]: return false
	return Geo.TOWNS.all(func(t): return p.distance_to(t.p) > t.r + 2.0) and Geo.ARENAS.all(func(a): return p.distance_to(a.p) > a.r + r)

func _landmarks() -> void:
	# --- forest: the hollow giant, visible from anywhere in the biome
	var p: Vector2 = Geo.arena("oldgrowth").p + Vector2(-96, 40); p += _aside(Geo.arena("oldgrowth").p, Vector2(-96, 40), 12.0)
	at(p.x, hat(p.x, p.y) - 2, p.y)
	part("cyl", Vector3(0, 32, 0), Vector3(15, 68, 15), Color("5f4433"), 0, 0, Vector3.ZERO, true)
	for k in 7:
		var a := k * TAU / 7
		part("cyl", Vector3(cos(a) * 9, 4, sin(a) * 9), Vector3(5, 18, 5), Color("523a2c"), 0, 0, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7))
		part("sphere", Vector3(cos(a) * 21, 60 + (k % 3) * 9, sin(a) * 21), Vector3(33, 21, 33), Color("2f7a4a").lightened(0.05 * (k % 3)))
	part("sphere", Vector3(0, 82, 0), Vector3(42, 26, 42), Color("47a05c"))
	# --- toxic: cooling towers and a stack
	var by := _aside(Geo.arena("meltdown").p, Vector2(-10, -92), 14.0, [Vector2(-48, -8), Vector2(0, 8), Vector2(48, -8)])
	for k in 3:
		var q: Vector2 = Geo.arena("meltdown").p + Vector2(-58 + k * 48, -100 + (k % 2) * 16) + by
		at(q.x, hat(q.x, q.y) - 2, q.y)
		part("tower", Vector3(0, 24, 0), Vector3(34, 50, 34), Color("b9b6a8"))
		collide(Vector3(0, 24, 0), Vector3(26, 50, 26))
		part("cyl", Vector3(0, 46, 0), Vector3(23, 0.6, 23), Color("a6ff4d"), K.NEON, 0.8)
		add_poi("steam", Vector3(q.x, hat(q.x, q.y) + 47, q.y), {})
	# --- snow: crashed satellite dish and a radio mast on a peak
	p = Geo.arena("abszero").p + Vector2(84, 30); p += _aside(Geo.arena("abszero").p, Vector2(84, 30), 14.0)
	at(p.x, hat(p.x, p.y), p.y, 0.6)
	part("cone", Vector3(0, 15, 0), Vector3(44, 12, 44), Color("e6ecf5"), 0, 0, Vector3(2.4, 0, 0.3))
	part("cyl", Vector3(0, 6, 6), Vector3(4, 16, 4), Color("8a93a5"), 0, 0, Vector3(0.4, 0, 0), true)
	var pk := Vector2.ZERO; var ph := 0.0
	for k in 4000:
		var q := Vector2(peak.x + rng.randf_range(-220, 220), peak.y + rng.randf_range(-200, 200))
		if hat(q.x, q.y) > ph: ph = hat(q.x, q.y); pk = q
	at(pk.x, ph - 1, pk.y)
	part("box", Vector3(0, 22, 0), Vector3(1.6, 46, 1.6), Color("d9483b"), K.STRIPE, 0, Vector3.ZERO, true)
	part("sphere", Vector3(0, 46, 0), Vector3.ONE * 2.2, Color("ff2d2d"), K.NEON, 1)
	if classic: add_poi("chest", Vector3(pk.x + 3, hat(pk.x + 3, pk.y), pk.y), {"k": 2, "sure": true})
	else: _summit(pk, ph)
	# --- desert: world's largest donut
	p = Geo.town(Geo.B.DESERT).p + Vector2(40, 72); p += _aside(Geo.town(Geo.B.DESERT).p, Vector2(40, 72), 6.0)
	at(p.x, hat(p.x, p.y), p.y, 0.5)
	part("cyl", Vector3(0, 6, 0), Vector3(1.4, 14, 1.4), Color("d8d8d8"), 0, 0, Vector3.ZERO, true)
	for k in 18:
		var a := k * TAU / 18
		part("sphere", Vector3(cos(a) * 7, 20 + sin(a) * 7, 0), Vector3(5.4, 5.4, 5.0), Color("c98a4b"))
		part("sphere", Vector3(cos(a) * 7, 20 + sin(a) * 7, 0.9), Vector3(4.9, 4.9, 4.4), Color("ff7ab8"), K.NEON, 0.35)
	# --- island: lighthouse and ferris wheel
	p = Geo.town(Geo.B.ISLAND).p + Vector2(62, 34); p += _aside(Geo.town(Geo.B.ISLAND).p, Vector2(62, 34), 5.0)
	var ly := maxf(hat(p.x, p.y), 1.0)
	_flat(p, 9, 14, ly)
	at(p.x, ly - 1, p.y)
	for k in 5: part("cyl", Vector3(0, 3 + k * 5.4, 0), Vector3(8 - k * 0.8, 5.5, 8 - k * 0.8), Color("ffffff") if k % 2 else Color("e8463a"), 0, 0, Vector3.ZERO, true)
	part("cyl", Vector3(0, 29, 0), Vector3(3.4, 3, 3.4), Color("ffe9a0"), K.NEON, 1)
	part("cone", Vector3(0, 31.5, 0), Vector3(5, 2.4, 5), Color("e8463a"))
	add_poi("lighthouse", Vector3(p.x, ly + 28, p.y), {})
	p = Geo.town(Geo.B.ISLAND).p + Vector2(-58, 44); p += _aside(Geo.town(Geo.B.ISLAND).p, Vector2(-58, 44), 8.0)
	var fy := maxf(hat(p.x, p.y), 1.0)
	_flat(p, 10, 14, fy)
	add_poi("ferris", Vector3(p.x, fy + 17, p.y), {})
	at(p.x, fy, p.y)
	for s in [-1, 1]:
		for q in [-1, 1]: part("box", Vector3(q * 4.5, 8, s * 2.4), Vector3(0.6, 19, 0.6), Color("f2f2f2"), 0, 0, Vector3(0, 0, q * 0.5))
	# --- plains: wind turbines
	for q: Vector2 in [Vector2(-130, 330), Vector2(-165, 390), Vector2(120, 380), Vector2(150, 440), Vector2(110, 640), Vector2(135, 530)]:
		q += _aside(Geo.TOWNS[0].p, q - Geo.TOWNS[0].p, 4.0)
		at(q.x, hat(q.x, q.y), q.y)
		part("cyl", Vector3(0, 17, 0), Vector3(1.8, 36, 1.8), Color("f3f6fa"), 0, 0, Vector3.ZERO, true)
		add_poi("turbine", Vector3(q.x, hat(q.x, q.y) + 35, q.y), {"yaw": 0.4})
	# --- graveyard: the gold watch you get for forty years of service
	p = Geo.town(Geo.B.GRAVE).p + Vector2(-96, -60); p += _aside(Geo.town(Geo.B.GRAVE).p, Vector2(-96, -60), 12.0)
	at(p.x, hat(p.x, p.y), p.y, 0.7)
	part("box", Vector3(0, 2, 0), Vector3(16, 6, 8), Color("8a8494"), 0, 0, Vector3.ZERO, true); part("cyl", Vector3(0, 19, 0), Vector3(26, 5, 26), Color("d9a83a"), 0, 0, Vector3(PI / 2, 0, 0)); part("cyl", Vector3(0, 19, 0.4), Vector3(22, 5, 22), Color("fff6dc"), K.NEON, 0.35, Vector3(PI / 2, 0, 0))
	part("cyl", Vector3(0, 34.5, 0), Vector3(3, 5, 3), Color("d9a83a")); collide(Vector3(0, 19, 0), Vector3(18, 24, 5))
	for k in 12: var a := k * TAU / 12; part("box", Vector3(cos(a) * 9.2, 19 + sin(a) * 9.2, 2.9), Vector3(0.7, 1.8 if k % 3 == 0 else 1.0, 0.3), Color("2a2238"), 0, 0, Vector3(0, 0, a + PI / 2))
	part("box", Vector3(1.6, 21.6, 3.0), Vector3(0.6, 7, 0.3), Color("2a2238"), 0, 0, Vector3(0, 0, -0.55)); part("box", Vector3(-2.4, 20.6, 3.0), Vector3(0.7, 5.4, 0.3), Color("2a2238"), 0, 0, Vector3(0, 0, 0.95))
	# --- meadows: a gate you could fly through, and a pagoda
	p = Geo.town(Geo.B.ZEN).p + Vector2(74, 74); p += _aside(Geo.town(Geo.B.ZEN).p, Vector2(74, 74), 4.0, [Vector2(-7.8, 7.8), Vector2.ZERO, Vector2(7.8, -7.8)])
	at(p.x, hat(p.x, p.y) - 1, p.y, PI * 0.25)
	for s in [-1, 1]: part("cyl", Vector3(s * 11, 13, 0), Vector3(2.4, 28, 2.4), Color("d8402e"), 0, 0, Vector3.ZERO, true); part("cyl", Vector3(s * 11, 0.8, 0), Vector3(3.4, 2.6, 3.4), Color("2a2a33"))
	part("box", Vector3(0, 27.5, 0), Vector3(33, 2.0, 3.0), Color("d8402e"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, 29.2, 0), Vector3(37, 1.4, 3.8), Color("2a2a33"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, 21.5, 0), Vector3(25, 1.6, 1.8), Color("d8402e"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, 24.4, 0), Vector3(3.0, 4.0, 0.8), Color("ffd23f"), K.NEON, 0.4)
	p = Geo.arena("innerpeace").p + Vector2(20, 104); p += _aside(Geo.arena("innerpeace").p, Vector2(20, 104), 8.0)
	at(p.x, hat(p.x, p.y) - 1, p.y, 0.3)
	for k in 5:
		var w := 17.0 - k * 2.5; part("box", Vector3(0, 3.0 + k * 6.6, 0), Vector3(w * 0.7, 6.6, w * 0.7), Color("f6efe2"), K.WINDOWS, 0.7, Vector3.ZERO, true); part("cone", Vector3(0, 7.4 + k * 6.6, 0), Vector3(w * 1.5, 3.2, w * 1.5), Color("b8433a"))
	part("cyl", Vector3(0, 41, 0), Vector3(0.5, 9, 0.5), Color("ffd23f"), K.NEON, 0.6)
	# --- the crunch: a mouthful of fire, smoke, and a deadline
	at(cone.x, hat(cone.x, cone.y), cone.y); part("cyl", Vector3(0, 2.0, 0), Vector3(44, 1.0, 44), Color("ff6a1f"), K.NEON, 1)
	add_poi("steam", Vector3(cone.x, hat(cone.x, cone.y) + 20, cone.y), {})
	p = Geo.town(Geo.B.LAVA).p + Vector2(-84, 30); p += _aside(Geo.town(Geo.B.LAVA).p, Vector2(-84, 30), 7.0)
	at(p.x, hat(p.x, p.y) - 1, p.y, 1.9)
	part("box", Vector3(0, 17, 0), Vector3(9, 36, 9), Color("3a2f30"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, 36.4, 0), Vector3(11, 2.0, 11), Color("2b2426"), 0, 0, Vector3.ZERO, true)
	for s in [0.0, PI / 2, PI, -PI / 2]: at(p.x, hat(p.x, p.y) - 1, p.y, 1.9 + s); part("cyl", Vector3(0, 29, 4.4), Vector3(7, 0.6, 7), Color("ff8a3d"), K.NEON, 1, Vector3(PI / 2, 0, 0)); part("box", Vector3(0, 30.4, 4.9), Vector3(0.5, 3.0, 0.2), Color("1b1416")); part("box", Vector3(-0.7, 29.6, 4.9), Vector3(0.5, 2.0, 0.2), Color("1b1416"), 0, 0, Vector3(0, 0, 0.9))
	# --- the flats: what you came for is not here, in letters twenty metres high
	p = Geo.town(Geo.B.VOID).p + Vector2(96, 20); p += _aside(Geo.town(Geo.B.VOID).p, Vector2(96, 20), 6.0, range(-2, 3).map(func(k): return Vector2(0, k * 11.0).rotated(-0.2)))
	at(p.x, hat(p.x, p.y), p.y, -PI * 0.5 + 0.2)
	for g in 3:
		var o := (g - 1) * 17.0
		for b in ([[-4.5, 14, 2.6, 13], [4.5, 10, 2.6, 21], [0, 8.8, 11.6, 2.6]] if g != 1 else [[-4.5, 10, 2.6, 21], [4.5, 10, 2.6, 21], [0, 1.0, 11.6, 2.6], [0, 19.2, 11.6, 2.6]]):
			part("box", Vector3(o + b[0], b[1] + 2, 0), Vector3(b[2], b[3], 2.6), Color("3dd8f5") if g != 1 else Color("ff3d9a"), K.NEON, 0.8, Vector3.ZERO, true)
	var away := [-28.0, 56.0, 745.0, 1090.0] if classic else Geo.sector(Geo.B.VOID)
	for k in 46:          # pieces of floor that never finished loading
		var q := Vector2.from_angle(deg_to_rad(rng.randf_range(away[0], away[1]))) * rng.randf_range(away[2], away[3]); var u := rng.randf_range(3, 9)
		if biome_at(q.x, q.y) != Geo.B.VOID or q.distance_to(Geo.arena("bluescreen").p) < 80.0: continue
		at(q.x, hat(q.x, q.y) + rng.randf_range(12, 34), q.y); part("box", Vector3.ZERO, Vector3(u, u * 0.3, u), Color("1c2148"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, u * 0.16, 0), Vector3(u * 0.94, 0.15, u * 0.94), pick([Color("3dd8f5"), Color("ff3d9a"), Color("7a5cff")]), K.NEON, 0.7)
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
		if v < 0.10 and not classic and rd_at(o.x + n.x * 15 * side, o.y + n.y * 15 * side) < 12.0: pass      # another road runs there
		elif v < 0.10: billboard(o.x + n.x * 15 * side, o.y + n.y * 15 * side, atan2(-n.x * side, -n.y * side) + 0.5)
		elif v < 0.5: lamp(o.x + n.x * 6.6 * side, o.y + n.y * 6.6 * side, atan2(-n.x * side, -n.y * side))
		elif v < 0.72: prop("car", o.x + n.x * 2.4 * side, o.y + n.y * 2.4 * side, fposmod(atan2(d.x, d.y) + rng.randf_range(-0.5, 0.5), TAU))
		elif v < 0.78: 
			for k in 3: prop("barrel", o.x + n.x * (8 + k * 1.3) * side, o.y + n.y * (8 + k * 1.3) * side)
		if rng.randf() < 0.09: add_poi("chest", _g(o + n * 10.5 * side), {"k": 0})

func _summit(pk: Vector2, top: float) -> void:
	## A platform on the highest point with something worth the way, and a launch pad down where people walk.
	var foot := Vector2.INF; var bd := 1e9
	for k in 3000:
		var q := pk + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(16.0, 80.0); var h := hat(q.x, q.y)
		if not walks(q) or slope(q) > 4.0 or top - h > 150.0 or rd_at(q.x, q.y) < 6.0: continue
		var d := q.distance_to(pk) + (top - h) * 0.25
		if d < bd: bd = d; foot = q
	if foot == Vector2.INF: return
	pad_at = foot
	var up := Vector3(pk.x + 5.0, top + 3.0, pk.y); add_poi("ledge", up, {}); add_poi("chest", up + Vector3(2.0, 0, 0), {"k": 2, "sure": true})
	add_poi("pad", _g(foot), {"v": sqrt(48.0 * (up.y - hat(foot.x, foot.y) + 20.0)), "sign": "TO THE SUMMIT"})

func _dig() -> void:
	## Finds a quiet corner of The Crunch for the pit with the old lift. All of it is in there, and none of it on a road.
	var q := Geo.sector(Geo.B.LAVA); var t: Vector2 = Geo.town(Geo.B.LAVA).p; var a: Vector2 = Geo.arena_in(Geo.B.LAVA).p
	for k in 6000:
		var far := 110.0 - k * 0.012; var p := Vector2.from_angle(deg_to_rad(rng.randf_range(q[0], q[1]))) * rng.randf_range(q[2], q[3])
		if biome_at(p.x, p.y) != Geo.B.LAVA or not _open(p, 24.0 if k < 4000 else 16.0) or not walks(p) or slope(p) > 2.0 + k * 0.001 or hat(p.x, p.y) < Geo.LAVA_Y + 2.0: continue
		if not range(8).all(func(i): var u := p + Vector2.from_angle(i * TAU / 8) * (Geo.PIT + 14.0); return biome_at(u.x, u.y) == Geo.B.LAVA and hat(u.x, u.y) > Geo.LAVA_Y + 1.0 and absf(hat(u.x, u.y) - hat(p.x, p.y)) < 6.0 + k * 0.003): continue
		if p.distance_to(t) < far + 20.0 or p.distance_to(a) < far or p.distance_to(cone) < far: continue
		hole = p; break
	if hole == Vector2.INF: hole = t + (a - t).normalized() * (Geo.town(Geo.B.LAVA).r + 48.0)
	hole = hole.round(); var h := hat(hole.x, hole.y); _flat(hole, Geo.PIT + 8.0, 14.0, h); Geo.move_gate(Vector3(hole.x, h + 0.05, hole.y))

func _sea(look := not classic) -> float:
	## Puts The Deep End into the sea, so that its whirlpool is as near to the beach of Costa Nada as it can be. Nothing on land has to make room for it.
	## Returns how far the whirlpool is from the beach.
	if not look: return 0.0
	var land := PackedVector2Array(); var beach := PackedVector2Array(); var t: Vector2 = Geo.town(Geo.B.ISLAND).p; var cave: Vector2 = Geo.REALMS[2].c
	for j in range(0, N, 3): for i in range(0, N, 3):
		if H[j * N + i] < -1.0: continue
		var p := Vector2(i * S - Geo.HALF, j * S - Geo.HALF); if p.length() > 940.0: land.append(p)
		if W[j * N + i] == Geo.B.ISLAND: beach.append(p)
	for o in range(0, boxes.size(), 7): var p := Vector2(boxes[o], boxes[o + 2]); if p.length() > 940.0: land.append(p)
	for q in poi: var p := Vector2(q.p.x, q.p.z); if p.length() > 940.0: land.append(p)
	for spare in [0.0, 40.0, 80.0]:      # a rock or two may stick out of the rim if nothing else will do
		var bd := 1e9; var best := Vector2.ZERO; var bq := 0
		for k in 120:
			var u := Vector2.from_angle(k * TAU / 120.0); var q := 0
			for i in 4: if Geo.turn(Geo.MOUTH, i).dot(u) < Geo.turn(Geo.MOUTH, q).dot(u): q = i
			for r in range(1240, 1460, 10):
				var c := (u * r).round(); var g := c + Geo.turn(Geo.MOUTH, q); if g.length() > 1185.0 or maxf(absf(c.x - cave.x), absf(c.y - cave.y)) < Geo.RHALF + Geo.DEEP_R - 40.0: continue
				var d := 1e9; for p in beach: d = minf(d, p.distance_squared_to(g))
				d = sqrt(d) + g.distance_to(t) * 0.1; if d >= bd: continue      # as near as that, and rather off the town than off the far end
				var free := true
				for p in land: if p.distance_squared_to(c) < pow(212.0 - spare, 2.0) or p.distance_squared_to(g) < pow(44.0 - spare * 0.1, 2.0): free = false; break
				if free: bd = d; best = c; bq = q
		if bd < 1e9: Geo.move_sea(best, bq); var g := Vector2(Geo.REALMS[3].gate.x, Geo.REALMS[3].gate.z); return bd - g.distance_to(t) * 0.1
	Geo.move_sea(Vector2(-640.0 if cave.x >= 0.0 else 640.0, -1190.0), 0); return INF

func walks(p: Vector2) -> bool: return classic or ok[clampi(roundi((p.y + Geo.HALF) / S), 0, N - 1) * N + clampi(roundi((p.x + Geo.HALF) / S), 0, N - 1)] == 1

func _walkable() -> bool:
	## Floods the dry ground from the first town, letting in one level at a time (tools/test_world.gd does it once more, with the houses).
	ok.resize(N * N); ok.fill(0); var lv := PackedByteArray(); for b in Geo.MAIN: lv.append(Geo.LEVEL[b])
	var next := []; for k in Geo.MAIN: next.append(PackedInt32Array())
	var seen := PackedByteArray(); seen.resize(N * N); var got := PackedInt32Array(); got.resize(Geo.MAIN); var all := PackedInt32Array(); all.resize(Geo.MAIN)
	var s := Geo.TOWNS[0].p as Vector2; var st := roundi((s.y + Geo.HALF) / S) * N + roundi((s.x + Geo.HALF) / S); seen[st] = 1; next[0].append(st)
	for top in Geo.MAIN:
		var todo: PackedInt32Array = next[top]
		while not todo.is_empty():
			var k := todo[-1]; todo.resize(todo.size() - 1); var h := H[k]
			if lv[W[k]] == top: ok[k] = 1; got[W[k]] += 1
			for q: int in [k + 1, k - 1, k + N, k - N]:
				if seen[q]: continue
				var g := H[q]
				if g < 0.6 or absf(g - h) > 4.4 or (g < Geo.LAVA_Y and W[q] == Geo.B.LAVA): continue
				seen[q] = 1
				if lv[W[q]] > top: next[lv[W[q]]].append(q)
				else: todo.append(q)
	for k in N * N: if H[k] > 0.6: all[W[k]] += 1
	for b in Geo.MAIN:
		share[b] = float(got[b]) / maxi(all[b], 1)
		if share[b] < 0.6: return false
	for l in [Geo.TOWNS, Geo.ARENAS]: for q in l: if not walks(q.p): return false
	return true

func _g(p: Vector2) -> Vector3: return Vector3(p.x, hat(p.x, p.y), p.y)

func _open(p: Vector2, margin := 0.0) -> bool:
	if p.distance_to(hole) < Geo.PIT + 13.0 or p.distance_to(pad_at) < 5.0: return false
	if hat(p.x, p.y) < 1.2 or rd_at(p.x, p.y) < 9 + margin: return false
	if biome_at(p.x, p.y) == Geo.B.LAVA and hat(p.x, p.y) < Geo.LAVA_Y + 1.0: return false
	if p.distance_to(Geo.CITY) < Geo.CITY_R + 6 + margin: return false
	for t in Geo.TOWNS: if p.distance_to(t.p) < t.r + 16 + margin: return false
	for a in Geo.ARENAS: if p.distance_to(a.p) < a.r + 6 + margin: return false
	return blk[clampi(int((p.y + Geo.HALF) / 2), 0, M - 1) * M + clampi(int((p.x + Geo.HALF) / 2), 0, M - 1)] == 0

func slope(p: Vector2) -> float:
	return absf(hat(p.x + 4, p.y) - hat(p.x - 4, p.y)) + absf(hat(p.x, p.y + 4) - hat(p.x, p.y - 4))

func _wild() -> void:
	if not classic: _dig()
	# monster camps with guaranteed loot
	var camps: Array[Vector2] = []
	var tries := 0
	var have := {}
	var poor := func() -> bool: return range(Geo.MAIN).any(func(b): return b != Geo.B.CITY and have.get(b, 0) < 3)
	while camps.size() < 86 and tries < 60000 or not classic and tries < 110000 and poor.call():
		tries += 1; var last := camps.size() >= 86 or tries >= 60000      # at the end only for the regions that have hardly any, and those are not picky
		var p := Vector2(rng.randf_range(-1090, 1090), rng.randf_range(-1090, 1090))
		if p.length() > 1090 or not _open(p, 4 if last else 22 if tries < 30000 else 10) or slope(p) > (8.0 if last else 3.5 if tries < 30000 else 6.0) or have.get(biome_at(p.x, p.y), 0) >= (3 if last else 9) or not walks(p): continue
		var room := p.distance_to(hole) > 70.0 and p.distance_to(pad_at) > 32.0
		for c in camps: if c.distance_to(p) < (62 if last else 105 if tries < 30000 else 84): room = false; break
		if not room: continue
		camps.append(p)
		var b := biome_at(p.x, p.y); have[b] = have.get(b, 0) + 1
		var h := hat(p.x, p.y)
		_flat(p, 11, 12, h)
		add_poi("camp", Vector3(p.x, h, p.y), {"b": b})
		add_poi("chest", Vector3(p.x, h, p.y), {"k": 1 if rng.randf() < 0.55 else 0, "camp": true})
		if rng.randf() < 0.35 and rng.randf() < 0.25: add_poi("chest", Vector3(p.x + 5, h, p.y + 3), {"k": 2, "camp": true})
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
			7:
				for k in 6:
					var a := k * 1.05; prop("grave", p.x + cos(a) * 9, p.y + sin(a) * 9, fposmod(-a + PI / 2, TAU), rng.randf_range(0.9, 1.3), h)
				for k in 2: prop("jacko", p.x + 4 - k * 8, p.y - 3, -1, 1.2, h)
			8:
				for k in 4:
					var a := k * PI / 2; prop("toro", p.x + cos(a) * 8, p.y + sin(a) * 8, -1, 1.2, h)
				prop("cherry", p.x + 10, p.y - 6, -1, 1.2, h); prop("cherry", p.x - 10, p.y + 5, -1, 1.0, h)
			9:
				for k in 5:
					var a := k * 1.26; prop("basalt", p.x + cos(a) * 9, p.y + sin(a) * 9, -1, rng.randf_range(0.8, 1.3), h - 0.2)
				for k in 3: prop("barrel", p.x + rng.randf_range(-6, 6), p.y + rng.randf_range(4, 7), -1, 1, h)
			10:
				for k in 4:
					var a := k * PI / 2 + 0.4; prop("server", p.x + cos(a) * 8, p.y + sin(a) * 8, fposmod(-a, TAU), 1.0, h)
				prop("window", p.x + 5, p.y - 5, -1, 1.2, h)
	# loose chests
	var got := 0; tries = 0
	while got < 116 and tries < 20000:
		tries += 1
		var p := Vector2(rng.randf_range(-1110, 1110), rng.randf_range(-1110, 1110))
		if p.length() > 1110 or not _open(p) or slope(p) > 5.0 or not walks(p): continue
		got += 1
		add_poi("chest", _g(p), {"k": 0 if rng.randf() < 0.72 else (1 if rng.randf() < 0.75 else 2)})
	# launch pads at the foot of cliffs
	got = 0; tries = 0
	while got < 50 and tries < 30000:
		tries += 1
		var p := Vector2(rng.randf_range(-1090, 1090), rng.randf_range(-1090, 1090))
		if p.length() > 1090 or not _open(p) or slope(p) > 3.0 or not walks(p): continue
		var bh := 0.0
		for k in 8:
			var q := p + Vector2.from_angle(k * TAU / 8) * 22.0
			bh = maxf(bh, hat(q.x, q.y) - hat(p.x, p.y))
		if bh < 16: continue
		got += 1
		add_poi("pad", _g(p), {"v": sqrt(2 * 24.0 * (bh + 8))})
	# vegetation by jittered grid
	var dens := FastNoiseLite.new(); dens.seed = 99 if classic else dice[4]; dens.frequency = 0.015
	for j in range(-150, 150):
		for i in range(-150, 150):
			var p := Vector2(i * 7.6 + rng.randf_range(-3, 3), j * 7.6 + rng.randf_range(-3, 3))
			if p.length() > 1130: continue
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
				7: type = "maple" if v < 0.12 + dn * 0.3 else ("grave" if v < 0.24 else ("dead" if v < 0.27 else ("jacko" if v < 0.29 else ("rock" if v < 0.3 else ""))))
				8: type = "cherry" if v < 0.13 + dn * 0.3 else ("bamboo" if v < 0.25 and dn > 0.0 else ("bush" if v < 0.3 else ("toro" if v < 0.312 else ("rock" if v < 0.33 else ""))))
				9: type = "basalt" if v < 0.07 + dn * 0.14 else ("dead" if v < 0.13 else ("ember" if v < 0.17 else ("rock" if v < 0.2 else "")))
				10: type = "glitch" if v < 0.075 + dn * 0.16 else ("window" if v < 0.115 else ("server" if v < 0.135 else ""))
				5: type = "palm" if v < 0.14 + dn * 0.15 else ("bush" if v < 0.22 else ("rock" if v < 0.24 else ""))
			if type == "" or (sl > 7.0 and type != "rock") or not _open(p): continue
			var near := false
			for c in camps: if c.distance_to(p) < 14: near = true; break
			if not near: prop(type, p.x, p.y, -1, sc * (1.5 if type == "rock" and rng.randf() < 0.2 else 1.0), h - 0.15)

const PAL := [Color("7cbf52"), Color("4c8f4a"), Color("eef5ff"), Color("e3ad68"), Color("7f8a45"), Color("8fcf62"), Color("9a9ca6"), Color("8f8a4c"), Color("a3cf7a"), Color("3a2f30"), Color("161a38")]
const ALT := [Color("9ccf5c"), Color("5f9d47"), Color("d5e6f7"), Color("d1915a"), Color("9c8f4a"), Color("b0d66a"), Color("8f919c"), Color("b07a3e"), Color("dd8fac"), Color("4a3a36"), Color("231f4a")]
func _map_image() -> void:
	## Ground colours, and in the fourth channel how far the nearest road is.
	var px := PackedByteArray(); px.resize(N * N * 3); var o := 0
	for j in N:
		for i in N:
			var k := j * N + i; var b := W[k]; var h := H[k]; var c: Color
			if h < -20.0: c = Color("5f8f7a") if b != 4 else Color("4d5a22")      # nobody sees the bottom of the sea
			else:
				c = PAL[b].lerp(ALT[b], clampf(n2.get_noise_2d(i * S, j * S) + 0.5, 0, 1))
				if b == 5:
					if h < 9.0: c = c.lerp(Color("f0dba0"), smoothstep(9.0, 4.0, h))
				elif h < 3.2 and b != 2 and b != 3 and b != 9 and b != 10: c = c.lerp(Color("f0dba0") if b != 4 else Color("6f7a3a"), smoothstep(3.2, 1.8, h))
				if b == Geo.B.LAVA and h < Geo.LAVA_Y: c = Color("ff5a10")
				elif h < 0.0: c = c.lerp(Color("5f8f7a") if b != 4 else Color("4d5a22"), clampf(-h / 8.0, 0, 1))
			px[o] = c.r8; px[o + 1] = c.g8; px[o + 2] = c.b8; o += 3
	# down and up again, so the borders between two colours are soft
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RGB8, px); img.resize(N / 2, N / 2, Image.INTERPOLATE_BILINEAR); img.resize(M, M, Image.INTERPOLATE_CUBIC); img.convert(Image.FORMAT_RGBA8)
	var by := img.get_data()
	for k in road_k: by[k * 4 + 3] = clampi(int(road_d[k] / 24.0 * 255.0 + 0.5), 0, 255)
	data.map = Image.create_from_data(M, M, false, Image.FORMAT_RGBA8, by)
