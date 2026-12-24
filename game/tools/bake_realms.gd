extends SceneTree
## Bakes the three hidden places:  godot --headless --path game -s tools/bake_realms.gd
## Each is a 512 m square with (0, 0, 0) in its middle. Realms.setup() moves it to where Geo.REALMS says it belongs in the world.
const N := Geo.RN
const S := 4.0
const H := Geo.RHALF
enum K { PLAIN, WINDOWS, NEON, STRIPE, SHUTTER }

var rng := RandomNumberGenerator.new()
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var F := PackedFloat32Array(); var C := PackedFloat32Array(); var O := PackedByteArray()
var col := PackedColorArray(); var lamps := []      # [Vector2, colour, range, strength]
var r := 0                     # which realm is being made
var data := RealmData.new(); var walls := PackedFloat32Array()
var frame := Transform3D()

func _init() -> void:
	rng.seed = 777
	for a in [[n1, 5, 0.012], [n2, 9, 0.035]]: a[0].seed = a[1]; a[0].frequency = a[2]; a[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; a[0].fractal_octaves = 3
	for f in [_cloud, _cave, _deep]:
		r += 1; F.resize(N * N); C.resize(N * N); O.resize((N - 1) * (N - 1)); col.resize(N * N); F.fill(0.0); C.fill(0.0); O.fill(0); lamps = []; walls.clear(); data.props.append({}); data.kit.append({})
		f.call(); _store()
	print("saved ", ResourceSaver.save(data, "res://data/realms.res", ResourceSaver.FLAG_COMPRESS), "  colliders ", data.boxes.map(func(b): return b.size() / 7), "  poi ", data.poi.size())
	quit()

# ------------------------------------------------------------------ helpers
func _xz(k: int) -> Vector2: return Vector2((k % N) * S - H, (k / N) * S - H)
func _at(p: Vector2, a: PackedFloat32Array) -> float:
	var x := clampf((p.x + H) / S, 0, N - 1.001); var z := clampf((p.y + H) / S, 0, N - 1.001); var i := int(x); var j := int(z); x -= i; z -= j
	return lerpf(lerpf(a[j * N + i], a[j * N + i + 1], x), lerpf(a[(j + 1) * N + i], a[(j + 1) * N + i + 1], x), z)
func _free(p: Vector2) -> bool: var i := int((p.x + H) / S); var j := int((p.y + H) / S); return i >= 0 and j >= 0 and i < N - 1 and j < N - 1 and O[j * (N - 1) + i] == 1
func _wide(p: Vector2, m: float) -> bool: return range(8).all(func(k): return _free(p + Vector2.from_angle(k * TAU / 8) * m)) and _free(p)
func _world(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
func _cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / Geo.CELL), floori(p.z / Geo.CELL))
func _squares(ok: Callable) -> void:      # a square is ground when all four corners are
	for j in N - 1: for i in N - 1: var k := j * N + i; O[j * (N - 1) + i] = 1 if ok.call(k) and ok.call(k + 1) and ok.call(k + N) and ok.call(k + N + 1) else 0
func _rim(k: int) -> bool:      # a corner that also belongs to a square that is not ground
	var i := k % N; var j := k / N
	for q in [[0, 0], [-1, 0], [0, -1], [-1, -1]]: var x: int = i + q[0]; var y: int = j + q[1]; if x < 0 or y < 0 or x >= N - 1 or y >= N - 1 or O[y * (N - 1) + x] == 0: return true
	return false

func prop(t: String, p: Vector2, sc := 1.0, sink := 0.0) -> void:
	var w := _world(p, _at(p, F) - sink); var c := _cell(w)
	var P: Dictionary = data.props[r - 1]; if not P.has(c): P[c] = {}
	if not P[c].has(t): P[c][t] = PackedFloat32Array()
	var bf: PackedFloat32Array = P[c][t]; bf.append_array([w.x, w.y, w.z, rng.randf() * TAU, sc, rng.randf()]); P[c][t] = bf

func poi(t: String, p: Vector2, extra := {}, up := 0.0) -> void: var d := {"t": t, "p": _world(p, _at(p, F) + up), "b": Geo.REALMS[r].b}; d.merge(extra); data.poi.append(d)
func at(p: Vector2, yaw := 0.0, y := INF) -> void: frame = Transform3D(Basis(Vector3.UP, yaw), _world(p, _at(p, F) if y == INF else y))
func part(shape: String, pos: Vector3, size: Vector3, c: Color, kind := 0, lit := 0.4, rot := Vector3.ZERO, solid := false) -> void:
	var t := frame * Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), pos); var q := _cell(frame.origin)
	var P: Dictionary = data.kit[r - 1]; if not P.has(q): P[q] = {}
	if not P[q].has(shape): P[q][shape] = PackedFloat32Array()
	var bf: PackedFloat32Array = P[q][shape]; var o := t.origin; var B := t.basis
	bf.append_array([B.x.x, B.y.x, B.z.x, o.x, B.x.y, B.y.y, B.z.y, o.y, B.x.z, B.y.z, B.z.z, o.z, c.r, c.g, c.b, 1.0, float(kind), rng.randf(), lit, 0.0]); P[q][shape] = bf
	if not solid: return
	var w := frame * pos; walls.append_array([w.x, w.y, w.z, size.x, size.y, size.z, frame.basis.get_euler().y])
	if size.y < 2.0 or pos.y - size.y * 0.5 > 3.0: return
	var m := Vector2(w.x, w.z); var i := int((m.x + H) / S); var j := int((m.y + H) / S)
	if i >= 0 and j >= 0 and i < N - 1 and j < N - 1 and O[j * (N - 1) + i] == 1: O[j * (N - 1) + i] = 2

func scatter(t: String, n: int, margin: float, sc: Vector2, ok := Callable()) -> void:
	for _i in n * 6:
		if n <= 0: return
		var p := Vector2(rng.randf_range(-H, H), rng.randf_range(-H, H))
		if not _wide(p, margin) or p.distance_to(Vector2(0, Geo.REALMS[r].in.z + 6.0)) < 15.0 or p.distance_to(Geo.hidden(r).at) < Geo.hidden(r).r - 2.0 or (ok.is_valid() and not ok.call(p)): continue
		prop(t, p, rng.randf_range(sc.x, sc.y), 0.1); n -= 1

func _light(p: Vector2) -> Color:
	var c := Color(0, 0, 0)
	for l in lamps: var k: float = l[3] * exp(-pow(p.distance_to(l[0]) / l[2], 1.6)); c += Color(l[1].r * k, l[1].g * k, l[1].b * k)
	return c

func _store() -> void:
	var ci := Image.create(N, N, false, Image.FORMAT_RGB8); var li := Image.create(N, N, false, Image.FORMAT_RGB8); var mp := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for k in N * N:
		F[k] = snappedf(F[k], 0.0625); C[k] = snappedf(C[k], 0.0625); ci.set_pixel(k % N, k / N, col[k]); var l := _light(_xz(k)) * 0.5; li.set_pixel(k % N, k / N, Color(minf(l.r, 1), minf(l.g, 1), minf(l.b, 1)))
	var bg: Color = [Color("cfe4f7"), Color("171220"), Color("0d2a44")][r - 1]
	for y in 256: for x in 256:
		var p := Vector2(x * 2.0 - H + 1.0, y * 2.0 - H + 1.0); var i := clampi(int((p.x + H) / S), 0, N - 2); var j := clampi(int((p.y + H) / S), 0, N - 2)
		if O[j * (N - 1) + i] == 0: mp.set_pixel(x, y, bg.lightened(0.10 if r == 1 and n1.get_noise_2d(x * 2.0, y * 2.0) > 0.12 else 0.0)); continue
		var c := ci.get_pixel(roundi((p.x + H) / S), roundi((p.y + H) / S)); var sh := clampf(1.0 + (_at(p + Vector2(4, 4), F) - _at(p - Vector2(4, 4), F)) * -0.05, 0.6, 1.4)
		if r == 2: var l := _light(p); c = Color(c.r * (0.55 + l.r), c.g * (0.55 + l.g), c.b * (0.55 + l.b)).lerp(Color("6a5d78"), 0.25)
		if r == 3: c = c.lerp(Color("0f4a72"), clampf(1.0 - _at(p, F) / 60.0, 0.0, 0.8))
		mp.set_pixel(x, y, Color(c.r * sh, c.g * sh, c.b * sh))
	data.floors.append(F.duplicate()); data.tops.append(C.duplicate()); data.open.append(O.duplicate()); data.col.append(ci); data.lit.append(li); data.map.append(mp); data.boxes.append(walls.duplicate())
	mp.save_png("res://../shots/realm%d.png" % r); var a := 0; for q in O: a += int(q > 0)
	print(Geo.BIOME_NAME[Geo.REALMS[r].b], ": ", a * 16, " m2 of ground, heights ", snappedf(Array(F).min(), 0.1), " to ", snappedf(Array(F).max(), 0.1))

# ------------------------------------------------------------------ The Cloud: islands high over the lake. Next to them there is nothing but air
const ISLES := [[0, 196, 28, 44], [0, -66, 73, 52], [-60, 142, 20, 52], [58, 140, 23, 41], [-122, 88, 32, 47], [118, 90, 30, 57], [-168, 6, 27, 60], [164, 6, 32, 45], [-150, -88, 25, 50], [152, -96, 27, 62], [-112, -172, 30, 45], [104, -180, 26, 53], [0, -196, 32, 66], [-26, 74, 17, 58], [40, 44, 15, 47]]
func _cloud() -> void:
	var d := PackedFloat32Array(); d.resize(N * N)
	for k in N * N:
		var p := _xz(k); var best := 9.0; var h := 0.0; var w := n2.get_noise_2d(p.x, p.y)
		for q in ISLES: var u: float = p.distance_to(Vector2(q[0], q[1])) / q[2] + w * 0.22; if u < best: best = u; h = q[3] + (w * 3.0 if q[2] != 73 else 0.0); C[k] = q[2]
		d[k] = best; F[k] = h
	_squares(func(k): return d[k] < 1.0)
	for k in N * N:
		var deep: float = 0.0 if _rim(k) else C[k] * 0.62 * pow(maxf(1.0 - d[k], 0.0), 0.62) * (1.0 + 0.35 * n2.get_noise_2d(_xz(k).x * 2.0, _xz(k).y * 2.0)); C[k] = F[k] - maxf(deep, 0.0)
		var t := clampf(n1.get_noise_2d(_xz(k).x * 1.7, _xz(k).y * 1.7) + 0.5, 0, 1); col[k] = Color("66b892").lerp(Color("93d0a4"), t).lerp(Color("cfd8f0"), smoothstep(0.74, 0.97, d[k]))
	var A: Vector2 = Geo.hidden(1).at
	for k in N * N: var q := _xz(k).distance_to(A); if q < 60.0: col[k] = col[k].lerp(Color("a9b6e2") if int(q / 7.5) % 2 else Color("8f9dd4"), smoothstep(60.0, 55.0, q))
	poi("exit", Vector2(0, 212)); poi("beacon", A, {"boss": Geo.hidden(1).boss, "r": 60.0})
	for k in 12:      # columns of the archive, each a stack of drawers
		var a := k * TAU / 12; var p := A + Vector2.from_angle(a) * 63.0; at(p, -a); var h := rng.randf_range(7, 14)
		part("box", Vector3(0, h * 0.5, 0), Vector3(2.6, h, 2.6), Color("eef1fb"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, h + 0.3, 0), Vector3(3.2, 0.6, 3.2), Color("c5cff0")); for q in int(h / 1.4): part("box", Vector3(-1.34, 0.9 + q * 1.4, 0), Vector3(0.08, 0.9, 1.9), Color("5cc8ff") if q % 3 else Color("ff8ac0"), K.NEON, 0.7)
	for q in [[-122, 88, 1], [118, 90, 1], [-168, 6, 2], [152, -96, 2], [0, -196, 2], [104, -180, 1], [164, 6, 1]]: poi("chest", Vector2(q[0], q[1]) + Vector2(5, 3), {"k": q[2]})
	for q in [[-122, 88], [118, 90], [164, 6], [-112, -172], [0, -196], [152, -96]]: poi("camp", Vector2(q[0], q[1]))
	poi("gacha", Vector2(-168, 14)); poi("pad", Vector2(0, 178), {"v": 40.0}); poi("pad", Vector2(-26, 66), {"v": 34.0}); poi("pad", Vector2(-150, -74), {"v": 38.0}); poi("pad", Vector2(-168, -8), {"v": 34.0})
	for q in ISLES:
		if q[2] == 73: continue
		var p := Vector2(q[0], q[1]); at(p + Vector2(-q[2] * 0.45, -q[2] * 0.35), rng.randf() * TAU)      # what people keep up here: folders, big ones
		if int(q[0]) % 4 == 0: var c: Color = [Color("ffd23f"), Color("5cc8ff"), Color("ff8ac0")][rng.randi() % 3]; part("box", Vector3(0, 2.2, 0), Vector3(5.6, 4.2, 0.5), c, 0, 0, Vector3(-0.08, 0, 0), true); part("box", Vector3(-1.6, 4.5, 0.1), Vector3(2.0, 0.7, 0.5), c, 0, 0, Vector3(-0.08, 0, 0)); part("box", Vector3(0.1, 2.5, 0.35), Vector3(5.0, 3.8, 0.12), Color("ffffff"), 0, 0, Vector3(-0.03, 0, 0))
		else: part("box", Vector3(0, 3.0, 0), Vector3(1.4, 4.0, 1.4), Color("5cc8ff"), K.NEON, 0.6); part("cone", Vector3(0, 6.2, 0), Vector3(4.4, 3.0, 4.4), Color("5cc8ff"), K.NEON, 0.6)      # an upload arrow
	scatter("puff", 46, 3.0, Vector2(0.8, 1.7)); scatter("cherry", 26, 5.0, Vector2(0.8, 1.2)); scatter("server", 16, 4.0, Vector2(0.9, 1.3)); scatter("crystal", 12, 4.0, Vector2(0.6, 1.1)); scatter("birch", 16, 5.0, Vector2(0.8, 1.2))

# ------------------------------------------------------------------ The Backlog: halls and tunnels under the volcano. Some are lit
const HALLS := [[0, 200, 30, 30, 20], [-16, 112, 36, 22, 24], [-124, 66, 42, 26, 30], [114, 74, 40, 18, 27], [-156, -56, 34, 34, 22], [156, -40, 36, 28, 24], [0, -84, 78, 8.8, 50], [-96, -198, 32, 22, 20], [112, -186, 36, 30, 27]]
const WAYS := [[0, 1], [1, 2], [1, 3], [2, 4], [3, 5], [4, 6], [5, 6], [4, 7], [5, 8], [7, 6], [8, 6]]
func _cave() -> void:
	var u := PackedFloat32Array(); u.resize(N * N); var A: Vector2 = Geo.hidden(2).at; var gap := PackedFloat32Array(); gap.resize(N * N)
	for k in N * N:
		var p := _xz(k); var wob := n2.get_noise_2d(p.x, p.y); var ws := 0.0; var f := 0.0; var g := 0.0; var best := 9.0; var nf := 0.0
		for q in HALLS:
			var d: float = p.distance_to(Vector2(q[0], q[1])) / q[2] + wob * 0.16; var w := pow(maxf(1.12 - d, 0.0), 2.0) * 3.0; ws += w; f += w * q[3]; g = maxf(g, q[4] * (1.0 - pow(clampf(d, 0, 1), 3.0))); if d < best: best = d; nf = q[3]
		for e in WAYS:
			var a := Vector2(HALLS[e[0]][0], HALLS[e[0]][1]); var b := Vector2(HALLS[e[1]][0], HALLS[e[1]][1]); var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0, 1); var bend := (b - a).orthogonal().normalized() * sin(t * PI) * 13.0 * (1 if (e[0] + e[1]) % 2 else -1)
			var d := p.distance_to(a.lerp(b, t) + bend) / 11.0 + wob * 0.2; var y := lerpf(HALLS[e[0]][3], HALLS[e[1]][3], smoothstep(0.12, 0.88, t)); var w := pow(maxf(1.15 - d, 0.0), 2.0) * 0.8; ws += w; f += w * y; g = maxf(g, 12.0 * (1.0 - pow(clampf(d, 0, 1), 3.0))); if d < best: best = d; nf = y
		u[k] = best; F[k] = (f / ws if ws > 0.0001 else nf) + n2.get_noise_2d(p.x * 2.0 + 40.0, p.y * 2.0) * 1.6 * smoothstep(20.0, 70.0, p.distance_to(A)); gap[k] = g
	for q in 6:      # pools of lava around the arena, and one in the far corner
		var c := A + Vector2.from_angle(q * TAU / 6 + 0.3) * 53.0
		for k in N * N: var d := _xz(k).distance_to(c) + n2.get_noise_2d(_xz(k).x * 2.0, _xz(k).y * 2.0) * 3.0; F[k] = lerpf(5.2, F[k], smoothstep(5.5, 10.5, d))
		lamps.append([c, Color(1.0, 0.60, 0.32), 20.0, 1.0])
	lamps.append([A, Color(1.0, 0.86, 0.72), 64.0, 0.85])
	_squares(func(k): return u[k] < 1.0)
	for k in N * N:
		var p := _xz(k); var rim := _rim(k); if not rim: F[k] += pow(u[k], 6.0) * 2.0
		C[k] = F[k] if rim else F[k] + maxf(gap[k] * (1.0 + 0.16 * n2.get_noise_2d(p.x * 1.5 - 90.0, p.y * 1.5)), 3.4)
		var t := clampf(n1.get_noise_2d(p.x * 2.0, p.y * 2.0) + 0.5, 0, 1); col[k] = Color("5a4c5e").lerp(Color("7a665c"), t); if p.distance_to(Vector2(114, 74)) < 50.0: col[k] = col[k].lerp(Color("4c6a4a"), 0.6)
		if p.distance_to(A) < 80.0: col[k] = col[k].lerp(Color("5c5150"), 0.6); if F[k] < Geo.LAVA_Y: col[k] = Color("ff5a10")
	lamps.append_array([[Vector2(0, 200), Color(1.0, 0.82, 0.55), 30.0, 0.95], [Vector2(-124, 66), Color(0.45, 0.78, 1.0), 42.0, 1.25], [Vector2(156, -40), Color(1.0, 0.8, 0.5), 32.0, 0.8], [Vector2(112, -186), Color(0.8, 0.5, 1.0), 30.0, 0.7]])
	poi("exit", Vector2(0, 208)); poi("beacon", A, {"boss": Geo.hidden(2).boss, "r": 60.0})
	for k in 14:      # shelves of the backlog: what nobody got round to
		var a := k * TAU / 14 + 0.12; var p := A + Vector2.from_angle(a) * 66.0; if not _free(p): continue
		at(p, -a); var h := rng.randf_range(6, 12); part("box", Vector3(0, h * 0.5, 0), Vector3(1.6, h, 5.0), Color("4a4152"), 0, 0, Vector3.ZERO, true)
		for q in int(h / 1.3): part("box", Vector3(-0.85, 0.9 + q * 1.3, 0), Vector3(0.12, 0.95, 4.5), [Color("d8c08a"), Color("b89a6a"), Color("ffb84a")][q % 3], K.NEON if q % 3 == 2 else 0, 0.6)
	for q in [[0, 200], [156, -40]]: for k in 6: var a := k * TAU / 6 + 0.5; at(Vector2(q[0], q[1]) + Vector2.from_angle(a) * 21.0, -a); part("box", Vector3(0, 2.4, 0), Vector3(0.4, 4.8, 0.4), Color("6b4a33"), 0, 0, Vector3.ZERO, false); part("box", Vector3(-0.9, 4.5, 0), Vector3(2.0, 0.3, 0.3), Color("6b4a33")); part("box", Vector3(-1.7, 3.9, 0), Vector3(0.5, 0.7, 0.5), Color("ffd98a"), K.NEON, 1.0)
	for q in [[-124, 66, 1], [114, 74, 2], [-156, -56, 1], [156, -40, 1], [-96, -198, 2], [-104, -190, 2], [112, -186, 2], [-16, 112, 1]]: poi("chest", Vector2(q[0], q[1]) + Vector2(9, 5), {"k": q[2]})
	for q in [[-16, 112], [-124, 66], [114, 74], [-156, -56], [156, -40], [112, -186], [-96, -198]]: poi("camp", Vector2(q[0], q[1]))
	poi("blood", Vector2(17, 189)); poi("gacha", Vector2(150, -52))
	scatter("stalag", 90, 3.0, Vector2(0.7, 1.7)); scatter("rock", 40, 3.0, Vector2(0.7, 1.4)); scatter("barrel", 12, 3.0, Vector2(0.9, 1.1)); scatter("basalt", 14, 4.0, Vector2(0.6, 1.0), func(p): return p.distance_to(A) < 95.0)
	scatter("shroom", 34, 3.0, Vector2(0.8, 1.8), func(p): return p.distance_to(Vector2(114, 74)) < 46.0); scatter("gem", 16, 3.0, Vector2(0.8, 1.6), func(p): return p.distance_to(Vector2(112, -186)) < 40.0); scatter("crystal", 18, 3.0, Vector2(0.7, 1.4), func(p): return p.distance_to(Vector2(-124, 66)) < 46.0); scatter("gem", 12, 3.0, Vector2(0.4, 0.8))
	scatter("shroom", 10, 3.0, Vector2(0.5, 0.9), func(p): return p.distance_to(Vector2(-16, 112)) < 40.0)

# ------------------------------------------------------------------ The Deep End: a bowl of sea with a drowned office at the bottom
const VENTS := [[0, 176], [-92, 104], [104, 84], [-152, -36], [150, -72], [-44, -52], [44, -52], [-44, -128], [44, -128], [-96, -182], [92, -190], [6, 40]]
func _deep() -> void:
	var A: Vector2 = Geo.hidden(3).at
	for k in N * N:
		var p := _xz(k); var a := n1.get_noise_2d(p.x, p.y); var ridge := 1.0 - absf(n1.get_noise_2d(p.x * 1.2 + 300.0, p.y * 1.2)); var h := 24.0 + a * 22.0 + pow(ridge, 5.0) * 20.0 + n2.get_noise_2d(p.x, p.y) * 3.0
		h = lerpf(10.0, h, smoothstep(10.0, 34.0, absf(p.x * 0.6 + p.y * 0.35 + sin(p.y * 0.02) * 60.0 - 40.0)))      # a trench, the darkest part
		h = lerpf(12.0, h, smoothstep(62.0, 92.0, p.distance_to(A))); h = lerpf(46.0, h, smoothstep(20.0, 60.0, p.distance_to(Vector2(0, 190)))); h = maxf(h, 7.0); F[k] = lerpf(h, 84.0, smoothstep(202.0, 238.0, p.length() + a * 6.0)); C[k] = F[k]
		var t := clampf(n2.get_noise_2d(p.x * 0.8, p.y * 0.8) + 0.5, 0, 1); col[k] = Color("b9a67e").lerp(Color("8fa08a"), t).lerp(Color("4f6470"), smoothstep(40.0, 70.0, F[k])).lerp(Color("37485e"), smoothstep(16.0, 8.0, F[k]) * smoothstep(70.0, 90.0, p.distance_to(A)))
	_squares(func(k): return _xz(k).length() < 250.0)      # the rim stops just under the surface
	for v in VENTS: poi("vent", Vector2(v[0], v[1])); lamps.append([Vector2(v[0], v[1]), Color(0.45, 0.95, 1.0), 20.0, 0.6])
	lamps.append([A, Color(0.5, 0.8, 1.0), 62.0, 0.85])
	poi("exit", Vector2(26, 172)); poi("beacon", A, {"boss": Geo.hidden(3).boss, "r": 60.0})
	for k in 16:      # the columns of whatever stood here before the water came
		var a := k * TAU / 16; var p := A + Vector2.from_angle(a) * 64.0; at(p, -a); var h := rng.randf_range(4, 13)
		part("cyl", Vector3(0, h * 0.5, 0), Vector3(2.4, h, 2.4), Color("a9b8b4"), 0, 0, Vector3.ZERO, true); part("cyl", Vector3(0, 0.4, 0), Vector3(3.6, 0.8, 3.6), Color("8fa09c")); if h > 9.0: part("box", Vector3(0, h + 0.4, 0), Vector3(3.4, 0.8, 3.4), Color("c0cdc8"))
	for q in [[-60, 40], [70, 20], [-120, -110], [130, 20], [60, 130], [-60, 170]]:      # cubicles, still occupied by paperwork
		var c := Vector2(q[0], q[1])
		for i in 2: for j in 2:
			at(c + Vector2(i * 6.5, j * 6.5), 0.0); part("box", Vector3(-2.6, 1.1, 0), Vector3(0.25, 2.6, 5.4), Color("7f95a8"), 0, 0, Vector3.ZERO, true); part("box", Vector3(0, 1.1, -2.6), Vector3(5.4, 2.6, 0.25), Color("8fa5b6"), 0, 0, Vector3.ZERO, true)
			part("box", Vector3(-1.2, 0.9, -1.4), Vector3(2.2, 0.16, 1.2), Color("c9b48a")); part("box", Vector3(-1.2, 1.5, -1.6), Vector3(1.0, 0.8, 0.12), Color("5cf2ff") if (i + j) % 2 else Color("2a3a4a"), K.NEON if (i + j) % 2 else 0, 0.8)
		lamps.append([c, Color(0.5, 0.9, 0.9), 14.0, 0.4])
	for q in [[-92, 104, 1], [104, 84, 1], [-152, -36, 2], [150, -72, 2], [-96, -182, 2], [92, -190, 1], [66, 24, 1], [-56, 44, 1]]: poi("chest", Vector2(q[0], q[1]) + Vector2(7, 7), {"k": q[2]})
	for q in [[-92, 104], [104, 84], [-152, -36], [150, -72], [-96, -182], [92, -190], [-60, 40]]: poi("camp", Vector2(q[0], q[1]))
	poi("gacha", Vector2(130, 32))
	scatter("coral", 90, 3.0, Vector2(0.7, 1.8), func(p): return VENTS.any(func(v): return p.distance_to(Vector2(v[0], v[1])) < 30.0) or rng.randf() < 0.25); scatter("kelp", 130, 3.0, Vector2(0.8, 1.7), func(p): return p.length() < 205.0); scatter("rock", 50, 3.0, Vector2(0.8, 1.8)); scatter("car", 12, 5.0, Vector2(1, 1)); scatter("server", 8, 4.0, Vector2(1, 1.2)); scatter("gem", 14, 3.0, Vector2(0.5, 1.0))
	at(Vector2(-6, 118), 0.7, _at(Vector2(-6, 118), F) + 1.0); part("box", Vector3(0, 1.8, 0), Vector3(6.0, 5.0, 22.0), Color("5a4a3c"), 0, 0, Vector3(0, 0, 0.32), true); part("box", Vector3(-1.2, 5.4, 5.0), Vector3(4.4, 3.0, 6.0), Color("8a7a68"), 0, 0, Vector3(0, 0, 0.32)); part("cyl", Vector3(-2.4, 9.0, -3.0), Vector3(0.5, 12.0, 0.5), Color("5a4a3c"), 0, 0, Vector3(0, 0, 0.32))      # the ferry that took the short cut
