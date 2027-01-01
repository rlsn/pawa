extends Node
## Can a monster end up where nobody can hit it?  ./gd.sh --headless --audio-driver Dummy --fixed-fps 60 -- --play=test_rocks [--scene=knock,survey] [--maps=0,11,12] [--n=200]
## survey: looks at every metre of the map for ground that counts as free although something solid stands on it. knock: real monsters are knocked into real rocks.
var W: World; var rng := RandomNumberGenerator.new(); var fails := 0; var space: PhysicsDirectSpaceState3D; var ray := PhysicsRayQueryParameters3D.new()
func check(t: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", t); if not ok: fails += 1
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

func _ready() -> void:
	Game.world = ""
	for a in arg("maps", "0").split(","):
		if int(a) > 0: await get_parent()._ground(Worlds.on_map(int(a), OS.get_entropy(4)), false)
		W = World.I; for n in [W, W.realms, Game.poi, Weather.I, Combat.I, Fx.I]: n.set_process(false)
		for i in 3: await get_tree().physics_frame
		space = W.get_world_3d().direct_space_state; ray.collision_mask = 1; var no: Array[RID] = []
		for n in W.get_children() + W.realms.get_children(): if n is StaticBody3D and n.has_meta("ground"): no.append(n.get_rid())
		ray.exclude = no; print("map ", Geo.map, "  (asked for ", a, ")")
		for s in arg("scene", "knock,survey").split(","): rng.seed = hash([arg("seed", "5"), Geo.map, s]); await call("s_" + s)
	print(fails, " failures"); print("BOT DONE scene=%s fails=%d" % [arg("scene", ""), fails]); get_tree().quit(fails)

func hit(a: Vector3, b: Vector3) -> Dictionary: ray.from = a; ray.to = b; return space.intersect_ray(ray)
func inside(c: Vector3) -> Dictionary:
	## What c is in the middle of. The shapes only have an outer side: every top between the sky and c is one more to be in, every underside above c is one that is only overhead.
	var top := c + Vector3.UP * 90.0; var n := 0; var last := {}; var at := top
	for i in 24:
		var h := hit(at, c); if h.is_empty(): break
		n += 1; last = h; at = h.position + Vector3.DOWN * 0.002
	at = c
	for i in 24:
		if n <= 0: break
		var h := hit(at, top); if h.is_empty(): break
		n -= 1; at = h.position + Vector3.UP * 0.002
	return last if n > 0 else {}
func hidden(c: Vector3, half := 0.55) -> bool:
	## No shot from anywhere around gets there. With half = 0 it has to get to the very middle, which is what most of them are aimed at.
	for r: float in [3.0, 6.0, 10.0, 16.0]:
		for k in 16:
			var a := k * TAU / 16.0 + r; var p := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r)
			for up: float in [1.4, 4.0]:
				p.y = W.height(p.x, p.z, c.y) + up; if not inside(p).is_empty(): continue
				var side := (c - p).cross(Vector3.UP).normalized() * half      # not only its middle: a small one is that wide, with its hitbox
				for q: Vector3 in [c, c + side, c - side]: if hit(p, q).is_empty(): return false
	return true

func source(h: Dictionary) -> String:
	var b: Object = h.collider; if b == W.walls: return "buildings"
	if b.has_meta("mesa"): return "mesas"
	if b.name == &"MineralVents": return "vents"
	if b.get_parent() == Game.poi or Game.poi.is_ancestor_of(b): return "things to use"
	var n := W.highway.outcrops.size()
	if b.get_parent() == W.surface and b.get_child_count() >= n and b.get_child(0).shape is ConcavePolygonShape3D: return "route " + str(W.highway.outcrops[h.shape].kind) if h.shape < n else "route ledges and scree"
	return "plant" if b.get_parent() == W.surface else "other"

func s_survey() -> void:
	var t0 := Time.get_ticks_msec(); var seen := {}; var by := {}; var all := 0; var n := 0
	for z in range(-1150, 1150): for x in range(-1150, 1150):
		if x * x + z * z > 1322500: continue
		var g := W.ground(x + 0.5, z + 0.5); if g < -0.6 or W.blocked(x + 0.5, z + 0.5): continue
		all += 1; var c := Vector3(x + 0.5, g + 1.0, z + 0.5); var h := inside(c); if h.is_empty(): continue
		n += 1; var s := source(h); seen[Vector2i(x, z)] = s
	var hid := {}; for q in seen: var c := Vector3(q.x + 0.5, W.ground(q.x + 0.5, q.y + 0.5) + 1.0, q.y + 0.5); if hidden(c): hid[q] = true
	# the ring around them: free, but shut in?
	var shut := 0; var tried := {}
	for q in seen: for dx in range(-2, 3): for dz in range(-2, 3):
		var p := Vector2i(q.x + dx, q.y + dz); if seen.has(p) or tried.has(p) or W.blocked(p.x + 0.5, p.y + 0.5): continue
		tried[p] = true; if hidden(Vector3(p.x + 0.5, W.ground(p.x + 0.5, p.y + 0.5) + 1.0, p.y + 0.5)) and not (W.has_method("solid") and W.solid(p.x + 0.5, p.y + 0.5, W.ground(p.x + 0.5, p.y + 0.5))): shut += 1
	# neighbouring squares are one place
	var left := seen.duplicate()
	for q in seen:
		if not left.has(q): continue
		var s: String = seen[q]; if not by.has(s): by[s] = [0, 0, 0, 0]
		var todo := [q]; left.erase(q); var size := 0; var deep := 0
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back(); size += 1; deep += int(hid.has(p))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if left.has(p + d) and left[p + d] == s: left.erase(p + d); todo.append(p + d)
		by[s][0] += 1; by[s][1] += size; by[s][2] += int(deep > 0); by[s][3] += deep
	var tot := [0, 0, 0, 0]
	for s in by: print("  %-24s %4d places, %5d m2;  out of reach: %4d places, %5d m2" % ([s] + by[s])); for i in 4: tot[i] += by[s][i]
	print("  ALL %d places, %d m2 of %d;  out of reach: %d places, %d m2;  free but shut in: %d m2   (%d s)" % [tot[0], tot[1], all, tot[2], tot[3], shut, (Time.get_ticks_msec() - t0) / 1000])
	if W.has_method("solid"):
		var tight := []; var room := 0.0
		for c in Enemies.I.camps:
			var free := 0; for dx in range(-8, 9): for dz in range(-8, 9): var q: Vector3 = c.p + Vector3(dx, 0, dz); free += int(not W.solid(q.x, q.z, c.p.y) and not W.blocked(q.x, q.z, c.p.y))
			room += free / 289.0; if free < 145: tight.append([c.p.round(), free])
		check("camps still have room: %d%% of their ground is free, %d of %d have less than half %s" % [100.0 * room / Enemies.I.camps.size(), tight.size(), Enemies.I.camps.size(), tight], tight.is_empty())
		var miss := 0; for q in hid: if not W.solid(q.x + 0.5, q.y + 0.5, W.ground(q.x + 0.5, q.y + 0.5)): miss += 1
		check("every place out of reach is known to monsters (%d of %d are not)" % [miss, hid.size()], miss == 0)
		var poke := []; var n_edge := 0      # a monster can stand anywhere in a free square, not only in the middle of it
		for p: Vector2i in tried:
			if W.solid(p.x + 0.5, p.y + 0.5, W.ground(p.x + 0.5, p.y + 0.5)): continue
			for o: Vector2 in [Vector2(0.01, 0.01), Vector2(0.99, 0.01), Vector2(0.01, 0.99), Vector2(0.99, 0.99), Vector2(rng.randf(), 0.01), Vector2(rng.randf(), 0.99), Vector2(0.01, rng.randf()), Vector2(0.99, rng.randf())]:
				var q := Vector3(p.x + o.x, 0, p.y + o.y); q.y = W.ground(q.x, q.z) + 1.0; n_edge += 1; if not W.blocked(q.x, q.z) and not inside(q).is_empty() and hidden(q, 0.0): poke.append([q.snappedf(0.01), source(inside(q))])
		check("no edge of a free square is out of reach (%d of %d are) %s" % [poke.size(), n_edge, poke.slice(0, 6)], poke.is_empty())

func s_knock() -> void:
	## The two from the report first, then any rock there is.
	Enemies.I.paused = true; for e in Enemies.I.units.duplicate(): Enemies.I._remove(e)
	var spots := []; if Geo.map == 0: spots.append_array([[Vector3(-341, 0, -41), Vector3(-343, 0, -49)], [Vector3(-349, 0, -75), Vector3(-353, 0, -73)]])
	var n := int(arg("n", "200")); var tries := 0
	while spots.size() < n and tries < 400000:
		tries += 1; var x := rng.randf_range(-1100, 1100); var z := rng.randf_range(-1100, 1100); var g := W.ground(x, z); if g < 0.3 or W.blocked(x, z) or inside(Vector3(x, g + 1.0, z)).is_empty(): continue
		for k in 12: var a := rng.randf() * TAU; var p := Vector3(x + cos(a) * 7.0, 0, z + sin(a) * 7.0); p.y = W.ground(p.x, p.z); if p.y > 0.3 and absf(p.y - g) < 3.0 and not W.blocked(p.x, p.z) and inside(p + Vector3.UP).is_empty() and not hidden(p + Vector3.UP): spots.append([p, Vector3(x, 0, z)]); break
	var lost := 0; var least := INF; var stuck := []
	for i in spots.size():
		var a: Vector3 = spots[i][0]; var b: Vector3 = spots[i][1]; a.y = W.ground(a.x, a.z); var e := Enemies.I.spawn("cactus", a, 4.0, -1, [""]); var near := INF
		for f in 240:
			if f < 150 and f % 15 == 0: var d := b - e.position; d.y = 0.0; if d.length() > 1.0: e.kbv = d.normalized() * minf(d.length() * 5.0, 14.0)      # what a shotgun does
			e._physics(Vector3.ZERO, 1.0 / 60.0); near = minf(near, Vector2(e.position.x - b.x, e.position.z - b.z).length())
		least = minf(least, near); if hidden(e.center(), 0.0): lost += 1; stuck.append(e.position.snappedf(0.1))
		if i < 2 and Geo.map == 0: print("  a cactus from the report ends at ", e.position.snappedf(0.1), ", out of reach: ", hidden(e.center(), 0.0))
		Enemies.I._remove(e); if i % 20 == 0: await get_tree().physics_frame
	if W.has_method("solid"): _rescue(spots); _others(); _speed()
	check("knocked into %d rocks, nobody is out of reach afterwards (%d are) %s" % [spots.size(), lost, stuck.slice(0, 5)], lost == 0 and spots.size() > n * 0.5)

func _rescue(spots: Array) -> void:
	## Already in there, whatever did it: a pull, a fall, or the place where it began. Each kind that walks or stands, and nobody may end up in another rock, in the sea or far away.
	var out := 0; var n := 0; var far := 0.0; var odd := []
	for i in mini(spots.size(), 120):
		var b: Vector3 = spots[i][1]; b.y = W.ground(b.x, b.z); var t: String = ["cactus", "thug", "scorp", "rat"][i % 4]; if inside(b + Vector3.UP).is_empty(): continue
		n += 1; var e := Enemies.I.spawn(t, b, 4.0, -1, [""]); for f in 60: e._physics(Vector3.ZERO, 1.0 / 60.0)
		var ok := not hidden(e.center(), 0.0) and absf(e.position.y - W.height(e.position.x, e.position.z)) < 0.3 and not W.sea(e.position.x, e.position.z); out += int(ok); far = maxf(far, e.position.distance_to(b)); if not ok: odd.append([t, b.snappedf(0.1), e.position.snappedf(0.1)])
		Enemies.I._remove(e)
	check("buried in a rock: a second later %d of %d can be hit, at most %.1f m away %s" % [out, n, far, odd.slice(0, 4)], out == n and n > 20)

func _others() -> void:
	## Whoever flies, swims or stands in the open is left alone.
	var rock := Vector3.INF
	while rock == Vector3.INF: var x := rng.randf_range(-1100, 1100); var z := rng.randf_range(-1100, 1100); var g := W.ground(x, z); if g > 0.3 and not W.blocked(x, z) and not inside(Vector3(x, g + 1.0, z)).is_empty(): rock = Vector3(x, g, z)
	var e := Enemies.I.spawn("wasp", rock + Vector3(-12, 9, 0), 4.0, -1, [""]); for f in 180: e._physics(Vector3(8, 0, 0), 1.0 / 60.0)
	check("who flies still flies over it", e.position.x > rock.x + 4.0); Enemies.I._remove(e)
	W.realms.ensure(3); var c: Vector2 = Geo.REALMS[3].c; e = Enemies.I.spawn("shark", Vector3(c.x - 20.0, -25.0, c.y), 4.0, -1, [""]); var was := e.position; for f in 60: e._physics(Vector3(6, 0, 0), 1.0 / 60.0)
	check("who swims still swims", e.position.x > was.x + 3.0); Enemies.I._remove(e)
	var moved := 0; var all := 0
	for i in 200:
		var x := rng.randf_range(-1000, 1000); var z := rng.randf_range(-1000, 1000); var g := W.ground(x, z); if g < 0.5 or W.blocked(x, z) or not inside(Vector3(x, g + 0.5, z)).is_empty() or not inside(Vector3(x, g + 1.1, z)).is_empty() or W.solid(x, z, g): continue
		all += 1; e = Enemies.I.spawn("cactus", Vector3(x, g, z), 4.0, -1, [""]); for f in 60: e._physics(Vector3.ZERO, 1.0 / 60.0)
		moved += int(Vector2(e.position.x - x, e.position.z - z).length() > 0.1); Enemies.I._remove(e)
	check("who stands in the open stays there (%d of %d moved)" % [moved, all], moved == 0 and all > 50)

func _speed() -> void:
	var at := PackedVector3Array(); for i in 4000: var x := rng.randf_range(-1000, 1000); var z := rng.randf_range(-1000, 1000); at.append(Vector3(x, W.ground(x, z), z))
	W.forget_rocks(); var t := Time.get_ticks_usec(); for p in at: W.solid(p.x, p.z, p.y)
	var first := (Time.get_ticks_usec() - t) / 4000.0; t = Time.get_ticks_usec(); for p in at: W.solid(p.x, p.z, p.y)
	var again := (Time.get_ticks_usec() - t) / 4000.0; t = Time.get_ticks_usec(); for p in at: W.blocked(p.x, p.z, p.y)
	var grid := (Time.get_ticks_usec() - t) / 4000.0
	print("  asking costs %.1f us the first time and %.2f us after that; blocked() %.2f us" % [first, again, grid]); check("and that is next to nothing", first < grid * 40.0 and again < grid * 4.0)