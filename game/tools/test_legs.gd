extends Node
## Does the AI teammate get where it wants to go? Real ones, but without a mind, walk the real maps, all props standing.
##   ./gd.sh --headless --audio-driver Dummy --fixed-fps 60 -- --play=test_legs [--scene=rules,walk,follow] [--maps=0,11,12,13] [--n=240] [--seed=7] [--show=8]
## rules: single situations, one after the other. walk: from anywhere to anywhere, 20 to 110 m apart. follow: behind somebody who runs about, in every region.
## Prints how many arrive on foot, how long they take, how often one stands still for 3 s, how often it has to be moved, and what a frame costs.
var fails := 0
var rng := RandomNumberGenerator.new()
var W: World
func check(t: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", t); if not ok: fails += 1
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

class Timed extends MateLegs:
	var usec := 0; var told := {}      # told: what to do instead of thinking
	static var searching := 0
	func _work(slice: int) -> void: var t := Time.get_ticks_usec(); super(slice); searching += Time.get_ticks_usec() - t
	func step(m: Mate, to: Vector3, near: float, run: bool, dt: float) -> Dictionary:
		if not told.is_empty(): return told
		var t := Time.get_ticks_usec(); var out := super(m, to, near, run, dt); usec = Time.get_ticks_usec() - t; return out

class Body extends Mate:
	## The real body, told where to go. It says when it wants to be carried over, but nobody does it.
	var go := Vector3.INF; var near := 2.0; var run := true; var carried := 0
	var usec: int:
		get: return legs.usec
	var out: Dictionary:
		get: return step
	func _physics_process(_dt: float) -> void: pass
	func _process(_dt: float) -> void: pass
	func _ready() -> void: super(); collision_layer = 0; legs = Timed.new()
	func put(p: Vector3) -> void: global_position = p; velocity = Vector3.ZERO; swim = false; dive = false; dash_t = 0.0; lost_t = 0.0; legs = Timed.new()
	func catch_up() -> void: carried += 1; lost_t = 0.0
	func tick(dt: float) -> void: plan = {"go": go, "near": near, "run": run}; _clocks(dt); wx = Weather.I.at(global_position); _move(dt)
	func move(wish: Vector3, jump: bool, to: bool, fast: bool, dt: float) -> void:
		legs.told = {"wish": wish, "jump": jump, "dash": to, "run": fast, "lost": false}; plan = {"go": Vector3.ZERO}; _clocks(dt); wx = Weather.I.at(global_position); _move(dt); legs.told = {}

func _ready() -> void:
	rng.seed = int(arg("seed", "7")); Game.world = ""; var scenes := arg("scene", "rules,walk,follow").split(",")
	for a in arg("maps", "0").split(","):
		await _map(int(a)); print("map ", Geo.map, "  (asked for ", a, ")")
		for s in scenes: rng.seed = hash([arg("seed", "7"), Geo.map, s]); await call("s_" + s)      # the same trips every time, so that two versions can be compared
	print(fails, " failures"); print("BOT DONE scene=%s fails=%d" % [arg("scene", ""), fails]); get_tree().quit(fails)      # what tools/play.js looks for

func _map(sd: int) -> void:
	if sd > 0: await get_parent()._ground(Worlds.on_map(sd, OS.get_entropy(4)), false)
	W = World.I; for n in [W, W.realms, Game.poi, Weather.I, Combat.I, Enemies.I, Fx.I]: n.set_process(false)
	for r in [1, 2, 3]: W.realms.ensure(r)
	for k in W.data.props: if not W.prop_body.has(k): W._build_prop_body(k)
	for i in 3: await get_tree().physics_frame
	MateLegs._look(W)

# ------------------------------------------------------------------ places
func seat(x: float, z: float) -> Vector3:
	## Ordinary ground: dry, not on fire, flat enough to stand on, nothing on it. Otherwise INF.
	var h := W.ground(x, z); if h < 0.3 or W.lava(x, z, h) or Geo.pit(x, z) < 24.0 or Vector2(x, z).length() > 1120.0 or MateLegs._steep(0, x, z, h): return Vector3.INF
	var p := Vector3(x, h + 0.05, z); return p if MateLegs._fits(p) and MateLegs._under(x, h + 30.0, z, 29.0).is_empty() else Vector3.INF

func anywhere(b := -1) -> Vector3:
	while true:
		var p := seat(rng.randf_range(-1100, 1100), rng.randf_range(-1100, 1100)); if p != Vector3.INF and (b < 0 or W.biome(p.x, p.z) == b): return p
	return Vector3.INF
func around(a: Vector3, lo: float, hi: float) -> Vector3:
	for i in 60: var u := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(lo, hi); var p := seat(a.x + u.x, a.z + u.y); if p != Vector3.INF: return p
	return Vector3.INF

func ideal(d: float) -> float:
	## Seconds for a straight sprint over level ground, with the same run-up.
	var t := 0.0; var f := 0.0; while d > 0.0: f = minf(f + 0.4 / 60.0, 1.0); d -= lerpf(12.0, 16.0, smoothstep(0.35, 1.0, f)) / 60.0; t += 1.0 / 60.0
	return t

# ------------------------------------------------------------------ from anywhere to anywhere
func s_walk() -> void:
	var n := int(arg("n", "240")); var jobs := []; var stats := {}; var bad := []; var burnt := []; var costs := PackedInt32Array(); var only := int(arg("biome", "-1"))
	while jobs.size() < n:
		var a := anywhere(jobs.size() % Geo.MAIN if only < 0 else only); var b := around(a, 20.0, 110.0); if b != Vector3.INF: jobs.append([a, b])
	if arg("from", "") != "": var q := Array(arg("from", "").split(",")).map(func(v): return float(v)); jobs = [[seat(q[0], q[1]), seat(q[2], q[3])]]
	var live := []; var next := 0; var searches := 0; var squares := 0
	while next < jobs.size() or not live.is_empty():
		while live.size() < 24 and next < jobs.size():
			var b := Body.new(); add_child(b); b.put(jobs[next][0]); b.go = jobs[next][1]; b.near = 1.8; next += 1
			live.append({"b": b, "a": jobs[next - 1][0], "t": 0.0, "d": jobs[next - 1][0].distance_to(b.go), "mark": b.global_position, "mt": 0.0, "stuck": 0, "hot": 0.0, "n": next - 1})
		await get_tree().physics_frame
		for i in range(live.size() - 1, -1, -1):
			var j: Dictionary = live[i]; var b: Body = j.b; b.tick(1.0 / 60.0); j.t += 1.0 / 60.0; costs.append(b.usec); var p := b.global_position
			if arg("trace", "") != "" and fmod(j.t, float(arg("trace", "0.25"))) < 1.0 / 60.0: print("    %.2f  %s  v %s  %s  wish %s %s" % [j.t, p.snappedf(0.1), b.velocity.snappedf(0.1), b.legs.why, b.out.wish.snappedf(0.01), "JUMP" if b.out.jump else ""]); if arg("touch", "") != "": for c in b.get_slide_collision_count(): var h := b.get_slide_collision(c); print("          on ", h.get_collider(), " ", h.get_collider().get_parent().name if h.get_collider().get_parent() else "", " ", h.get_collider().get_meta_list(), " shape ", h.get_collider_shape_index(), " n ", h.get_normal().snappedf(0.01), " at ", (h.get_position() - p).snappedf(0.01), " depth ", snappedf(h.get_depth(), 0.001))
			if p.distance_to(j.mark) > 1.0: j.mark = p; j.mt = 0.0
			else: j.mt += 1.0 / 60.0; if j.mt > 3.0: j.mt = 0.0; j.stuck += 1; if arg("stuck", "") != "": print("    still: ", p.snappedf(0.1), " to ", b.go.snappedf(0.1), "  ", b.legs.why, "  busy ", b.legs._busy, " seen ", b.legs._seen, " size ", b.legs._size, " from %.1f,%.1f,%.1f,%.1f" % [j.a.x, j.a.z, b.go.x, b.go.z])
			if W.lava(p.x, p.z, p.y) and b.is_on_floor(): j.hot += 1.0 / 60.0
			var there: bool = b.legs._there; if not there and not b.legs.lost and j.t < 25.0 + j.d * 0.6: continue
			var name: String = Geo.BIOME_NAME[W.biome(j.a.x, j.a.z)]; if not stats.has(name): stats[name] = {"n": 0, "ok": 0, "x": [], "stuck": 0, "hot": 0.0}
			var s: Dictionary = stats[name]; s.n += 1; s.stuck += j.stuck; s.hot += j.hot
			if there: s.ok += 1; s.x.append(j.t / ideal(j.d - 1.8))
			else: bad.append([name, j.a.snappedf(0.1), b.go.snappedf(0.1), "stopped at", p.snappedf(0.1), b.legs.why, "%.0f s" % j.t])
			if j.hot > 0.5: burnt.append([name, "%.1f s" % j.hot, "%.1f,%.1f,%.1f,%.1f" % [j.a.x, j.a.z, b.go.x, b.go.z]])
			searches += b.legs.plans; squares += b.legs.looked; b.queue_free(); live.remove_at(i)
	var all := {"n": 0, "ok": 0, "x": [], "stuck": 0, "hot": 0.0}
	for k in stats: var s: Dictionary = stats[k]; print("  %-24s %4d of %4d  x%.2f  stuck %d  lava %.1f s" % [k, s.ok, s.n, mean(s.x), s.stuck, s.hot]); all.n += s.n; all.ok += s.ok; all.x += s.x; all.stuck += s.stuck; all.hot += s.hot
	all.x.sort(); print("  ALL  %d of %d on foot (%.1f%%)  time x%.2f (median %.2f, worst %.1f)  stuck for 3 s: %d  lava %.1f s  searches %.1f a trip, %.0f squares each, %.0f squares a millisecond" % [all.ok, all.n, 100.0 * all.ok / all.n, mean(all.x), all.x[all.x.size() / 2] if all.x else 0.0, all.x[-1] if all.x else 0.0, all.stuck, all.hot, float(searches) / all.n, float(squares) / maxi(searches, 1), squares * 1000.0 / maxi(Timed.searching, 1)]); Timed.searching = 0; _cost(costs)
	for q in bad.slice(0, int(arg("show", "12"))): print("    lost: ", q)
	for q in burnt.slice(0, 6): print("    burnt: ", q)
	check("98%% get there on foot (%.1f%%)" % (100.0 * all.ok / all.n), all.ok >= all.n * 0.98)

static func mean(l: Array) -> float: return l.reduce(func(a, b): return a + b, 0.0) / maxi(l.size(), 1)
func _cost(c: PackedInt32Array) -> void:
	c.sort(); var sum := 0; for v in c: sum += v
	print("  a frame costs %.3f ms on average, %.3f in the worst 1%%, %.3f at most" % [sum / 1000.0 / c.size(), c[int(c.size() * 0.99)] / 1000.0, c[-1] / 1000.0]); check("less than 0.5 ms a frame", sum / 1000.0 / c.size() < 0.5)

# ------------------------------------------------------------------ behind somebody
func s_follow() -> void:
	## Whoever leads runs from place to place in one region as a player would: mostly sprinting, now and then a dash, a hop or a stop.
	var each := int(arg("each", "4")); var secs := float(arg("secs", "60")); var pairs := []; var costs := PackedInt32Array(); var stats := {}; var bad := []; var drops := []
	for b in Geo.MAIN: for k in each:
		var p := anywhere(b); var l := Body.new(); add_child(l); l.put(p); l.go = p; l.yaw = 0.0
		var m := Body.new(); add_child(m); m.leader = l; m.put(around(p, 3.0, 8.0)); m.near = 4.0
		pairs.append({"l": l, "m": m, "b": Geo.BIOME_NAME[b], "wait": 0.0, "mark": p, "mt": 0.0, "lost": 0.0})
	for f in int(secs * 60.0):
		await get_tree().physics_frame
		for j in pairs:
			var l: Body = j.l; var m: Body = j.m; j.wait -= 1.0 / 60.0
			if (l.legs._there or l.legs.lost) and j.wait <= 0.0: var q := around(l.global_position, 25.0, 90.0); l.go = q if q != Vector3.INF else anywhere(); l.run = rng.randf() < 0.8; j.wait = rng.randf_range(0.0, 3.0) if l.legs._there else 0.0; l.legs.reset()
			if j.wait <= 0.0:
				l.tick(1.0 / 60.0); if rng.randf() < 0.004: l.jbuf = 0.14
				if rng.randf() < 0.002 and l.dashes >= 1.0 and l.is_on_floor() and l.legs._free_way: l.dash(l.velocity)
			else: l.move(Vector3.ZERO, false, false, false, 1.0 / 60.0)
			if l.velocity.length() > 1.0: l.yaw = atan2(-l.velocity.x, -l.velocity.z)
			var d := m.global_position.distance_to(l.global_position); m.go = l.global_position; m.run = d > 8.0 or l.velocity.length() > 9.0; m.tick(1.0 / 60.0); costs.append(m.usec); d = m.global_position.distance_to(l.global_position)
			if not stats.has(j.b): stats[j.b] = {"n": 0, "near": 0, "mid": 0, "lost": 0, "stuck": 0, "hot": 0, "d": 0.0, "v": 0.0, "air": 0, "hops": 0}
			var s: Dictionary = stats[j.b]; s.n += 1; s.d += d; s.v += Vector2(l.velocity.x, l.velocity.z).length(); if d < 12.0: s.near += 1
			if d < 30.0: s.mid += 1
			s.air += int(not m.is_on_floor() and not m.swim)
			s.hops += int(m.out.get("jump", false))
			if W.lava(m.global_position.x, m.global_position.z, m.global_position.y) and m.is_on_floor(): s.hot += 1
			if m.global_position.distance_to(j.mark) > 1.0 or m.legs._there or m.legs.why == "waits on the shore": j.mark = m.global_position; j.mt = 0.0
			else: j.mt += 1.0 / 60.0; if j.mt > 3.0: j.mt = 0.0; s.stuck += 1; if arg("stuck", "") != "": print("    still: ", j.b, " ", m.global_position.snappedf(0.1), " leader ", l.global_position.snappedf(0.1), " ", m.legs.why, " idle %.1f tries %d snag %d near_t %.1f | leader: %s" % [m.legs._idle, m.legs._tries, m.legs._snag, m.legs._near_t, l.legs.why])
			j.lost = j.lost + 1.0 / 60.0 if m.legs.lost else 0.0
			if j.lost > 0.8:
				s.lost += 1; bad.append([j.b, "from", m.global_position.snappedf(0.1), "to", l.global_position.snappedf(0.1), m.legs.why]); var q := MateLegs.beside(l, rng); drops.append(_drop(l, q)); m.put(q); j.lost = 0.0
	var all := {"n": 0, "near": 0, "mid": 0, "lost": 0, "stuck": 0, "hot": 0, "d": 0.0, "v": 0.0, "air": 0, "hops": 0}
	for k in stats: var s: Dictionary = stats[k]; print("  %-24s within 12 m %3d%%  30 m %3d%%  on average %4.1f m  behind somebody at %4.1f m/s  carried over %d  stuck %d  lava %.1f s" % [k, 100 * s.near / s.n, 100 * s.mid / s.n, s.d / s.n, s.v / s.n, s.lost, s.stuck, s.hot / 60.0]); for q in all: all[q] += s[q]
	print("  ALL  %.0f minutes  within 12 m %.1f%%  30 m %.1f%%  on average %.1f m  carried over %.2f times a minute  stuck for 3 s: %d  lava %.1f s" % [all.n / 3600.0, 100.0 * all.near / all.n, 100.0 * all.mid / all.n, all.d / all.n, all.lost * 3600.0 / all.n, all.stuck, all.hot / 60.0]); _cost(costs)
	for q in bad.slice(0, int(arg("show", "12"))): print("    carried: ", q)
	if drops: print("  where it was put: safe %d of %d, out of sight %d, on average %.1f m away" % [drops.filter(func(q): return q[0]).size(), drops.size(), drops.filter(func(q): return q[1]).size(), mean(drops.map(func(q): return q[2]))])
	print("  in the air %.1f%% of the time, %.1f jumps a minute" % [100.0 * all.air / all.n, all.hops * 3600.0 / all.n]); check("it keeps its feet on the ground", all.air < all.n * 0.12)
	check("whoever leads really runs (%.1f m/s)" % (all.v / all.n), all.v / all.n > 7.0)
	check("it is there most of the time", all.mid > all.n * 0.95); check("every place it was put at is safe", drops.all(func(q): return q[0]))
	for j in pairs: j.l.queue_free(); j.m.queue_free()

func _drop(l: Node3D, p: Vector3) -> Array:
	## [on firm ground, clear of walls and lava, unseen, how far]
	var h := MateLegs._under(p.x, p.y + 0.5, p.z, 3.0); var y: float = h.position.y if h else W.height(p.x, p.z, p.y); var wet := l.global_position.y < -0.4
	return [MateLegs._fits(p) and (p.y - y < 1.0 or wet) and (wet or p.y > -0.6) and not W.lava(p.x, p.z, p.y), not MateLegs._sees(l, p), p.distance_to(l.global_position)]

# ------------------------------------------------------------------ one thing at a time
var L: Body; var M: Body; var built: Array = []
func box(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = size; c.shape = x; b.add_child(c); W.add_child(b); b.global_position = at; built.append(b)
func tidy() -> void:
	for b in built: b.queue_free()
	built.clear(); L.velocity = Vector3.ZERO; L.yaw = 0.0; M.near = 2.0; M.go = Vector3.INF
func go(to: Vector3, secs: float, until := Callable()) -> float:
	## How long it takes, or INF.
	M.go = to
	for i in int(secs * 60.0):
		await get_tree().physics_frame; M.tick(1.0 / 60.0); if arg("trace", "") != "" and i % 15 == 0: print("      ", M.global_position.snappedf(0.1), " ", M.legs.why, " ", M.out.wish.snappedf(0.01), " tries %d idle %.1f busy %s size %.1f seen %d" % [M.legs._tries, M.legs._idle, M.legs._busy, M.legs._size, M.legs._seen])
		if until.call() if until.is_valid() else M.legs._there: return i / 60.0
	return INF
func meadow() -> Vector3:
	## Forty metres of level grass with nothing on it.
	while true:
		var p := anywhere(); var ok := true
		for x in range(-20, 21, 5): for z in range(-20, 21, 5): ok = ok and absf(W.ground(p.x + x, p.z + z) - p.y) < 1.2 and seat(p.x + x, p.z + z) != Vector3.INF
		if ok and MateLegs._space.intersect_shape(_hall(p), 1).is_empty(): return p
	return Vector3.INF
func _hall(p: Vector3) -> PhysicsShapeQueryParameters3D: var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(40, 6, 40); q.shape = b; q.collision_mask = 9; q.exclude = MateLegs._rock; q.transform.origin = p + Vector3.UP * 2.0; return q

func s_rules() -> void:
	L = Body.new(); add_child(L); M = Body.new(); add_child(M); M.leader = L
	var gone := func() -> bool: return M.legs.lost
	var o := meadow(); var E := Vector3(12, 0, 0); var at := func(v: Vector3) -> Vector3: return Vector3(v.x, W.ground(v.x, v.z) + 0.05, v.z)
	var start := func(p: Vector3) -> void: await get_tree().physics_frame; M.put(p); for i in 5: await get_tree().physics_frame; M.move(Vector3.ZERO, false, false, false, 1.0 / 60.0)
	# things in the way
	for q in [["a wall is walked around", [[Vector3(0, 3, 0), Vector3(1, 8, 16)]], 8.0, false], ["a fence is jumped over", [[Vector3(0, 0.5, 0), Vector3(0.3, 2.2, 60)]], 5.0, true], ["a high kerb is no obstacle", [[Vector3(6, 0.0, 0), Vector3(12, 0.9, 40)]], 5.0, true], ["out of a dead end", [[Vector3(4, 3, 0), Vector3(1, 8, 14)], [Vector3(-1, 3, 7), Vector3(11, 8, 1)], [Vector3(-1, 3, -7), Vector3(11, 8, 1)]], 14.0, false]]:
		for b in q[1]: box(o + b[0], b[1])
		L.put(at.call(o + E)); await start.call(at.call(o)if q[0] == "out of a dead end" else at.call(o - E)); var t: float = await go(at.call(o + E), q[2]); check("%s (%.1f s)" % [q[0], t], t < INF); tidy()
	box(o + Vector3(8, 1.6, 0), Vector3(8, 5.0, 8)); L.put(o + Vector3(8, 4.2, 0)); await start.call(at.call(o - E)); var t := await go(o + Vector3(8, 4.1, 0), 8.0); check("onto a platform of 4 m with two jumps (%.1f s)" % t, t < INF and M.global_position.y > o.y + 3.5); tidy()
	box(o + Vector3(8, 5.0, 0), Vector3(8, 14.0, 8)); L.put(o + Vector3(8, 12.1, 0)); await start.call(at.call(o - E)); t = await go(L.global_position, 20.0, gone); check("nobody jumps 12 m: it says so (%.1f s, %s)" % [t, M.legs.why], t < 14.0)
	var p := MateLegs.beside(L, rng); check("  and is put up there with them", absf(p.y - L.global_position.y) < 1.0 and p.distance_to(L.global_position) > 1.0); tidy()
	# where nobody can follow on foot
	L.put(anywhere()); await start.call(at.call(o)); t = await go(L.global_position, 10.0, gone); check("the metro has taken them away (%.1f s)" % t, t < 3.0)
	for r in [1, 2, 3]:
		var e := Realms.entry(r) + Vector3.UP * 0.3; if r == 3: e = Vector3(Geo.REALMS[3].c.x, -20.0, Geo.REALMS[3].c.y)
		else: e.y = W.height(e.x, e.z, e.y) + 0.1
		L.put(e); L.swim = r == 3; await start.call(at.call(o)); t = await go(e, 6.0, gone); var name: String = Geo.BIOME_NAME[Geo.REALMS[r].b]; var ok := 0; var n := 60; var far := 0.0; var on := 0
		for i in n: var q := MateLegs.beside(L, rng); far += q.distance_to(e) / n; ok += int(Geo.where(q) == r and MateLegs._fits(q) and not W.lava(q.x, q.z, q.y) and (r == 3 or q.y - W.height(q.x, q.z, q.y) < 1.5)); on += int(q.distance_to(e) > 1.0)
		check("they are in %s (%.1f s), and there is room beside them (%d of %d safe, %.1f m away)" % [name, t, ok, n, far], t < 3.0 and ok == n and on > n * 0.9)
		if r < 3:
			# and in there it walks like anywhere else
			var been := 0; var tries := 0
			for i in 16:
				var g := Vector3.INF; for k in 80: var u := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(12, 40); var h := W.height(e.x + u.x, e.z + u.y, e.y); if W.realms.open(r, e.x + u.x, e.z + u.y) == 1 and absf(h - e.y) < 12.0 and not W.lava(e.x + u.x, e.z + u.y, h) and MateLegs._fits(Vector3(e.x + u.x, h, e.z + u.y)): g = Vector3(e.x + u.x, h, e.z + u.y); break
				if g == Vector3.INF: continue
				tries += 1; L.put(g); await start.call(MateLegs.beside(L, rng) if i == 0 else e); if await go(g, 20.0) < INF: been += 1
			check("  %d of %d walks around the entrance" % [been, tries], been >= tries * 0.9 and tries > 8)
		L.swim = false
	# under water
	var c := Vector3(Geo.REALMS[3].c.x, -30.0, Geo.REALMS[3].c.y); var swum := 0
	for i in 12:
		var a := c + Vector3(rng.randf_range(-60, 60), rng.randf_range(-10, 15), rng.randf_range(-60, 60)); var b := c + Vector3(rng.randf_range(-60, 60), rng.randf_range(-10, 15), rng.randf_range(-60, 60))
		if a.y < W.height(a.x, a.z, a.y) + 3.0 or b.y < W.height(b.x, b.z, b.y) + 3.0: swum += 1; continue
		M.near = 3.0; L.put(b); await start.call(a); M.swim = true; M.dive = true; if await go(b, a.distance_to(b) / 5.0 + 5.0) < INF: swum += 1
	check("it dives after them (%d of 12)" % swum, swum >= 11); tidy()
	# in the air
	L.put(at.call(o + E) + Vector3.UP * 18.0); await start.call(at.call(o - E)); t = await go(L.global_position, 6.0, func() -> bool: return Vector2(M.global_position.x - L.global_position.x, M.global_position.z - L.global_position.z).length() < 3.0); for i in 180: await get_tree().physics_frame; M.tick(1.0 / 60.0)
	check("whoever glides is waited for below (%.1f s, %s)" % [t, M.legs.why], t < INF and not M.legs.lost); tidy()
	# manners
	L.put(at.call(o)); await start.call(at.call(o - Vector3(0, 0, 6))); M.near = 8.0; M.go = L.global_position; for i in 60: await get_tree().physics_frame; M.go = L.global_position; M.tick(1.0 / 60.0)
	check("it steps out of their line of fire (%.1f m beside it)" % absf(M.global_position.x - o.x), absf(M.global_position.x - o.x) > 0.8); var rest := M.global_position; for i in 120: await get_tree().physics_frame; M.tick(1.0 / 60.0)
	check("  and then stands still", M.global_position.distance_to(rest) < 0.7)
	for narrow in [false, true]:
		if narrow: for s in [-1.4, 1.4]: box(o + Vector3(s, 2, -4), Vector3(0.6, 6, 26))
		L.put(at.call(o + Vector3(0, 0, 6))); await start.call(at.call(o - Vector3(0, 0, 2))); M.near = 14.0; var least := 9.0; var through := 0.0
		for i in 130:
			await get_tree().physics_frame; L.move(Vector3(0, 0, -1), false, false, false, 1.0 / 60.0); L.yaw = 0.0; M.go = L.global_position; M.tick(1.0 / 60.0); var v := M.global_position - L.global_position; least = minf(least, Vector2(v.x, v.z).length()); if v.length() < 1.0: through += 1.0 / 60.0
		check("somebody comes running%s: it makes way (never closer than %.1f m, %.2f s in each other)" % [" down a narrow passage" if narrow else "", least, through], least > 0.7 if not narrow else through < 0.35); tidy()
	# a fight: another place to be every few moments, all over the grass
	await start.call(at.call(o)); L.put(at.call(o + E)); M.near = 0.6; var air := 0; var way := 0.0; var spot := o
	for i in 900:
		if i % 18 == 0: spot = at.call(o + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
		await get_tree().physics_frame; var p0 := M.global_position; M.go = spot; M.tick(1.0 / 60.0); air += int(M.out.jump); way += p0.distance_to(M.global_position)
	check("dodging about, it stays on its feet (%d jumps in 15 s, %.1f m/s)" % [air, way / 15.0], air < 4 and way > 60.0); tidy()
	# somebody who never stands still, with a wall in between
	for q in [["up and down behind a long wall", 0], ["round and round a big block", 1], ["in a yard with one gate", 2]]:
		match q[1]:
			0: box(o + Vector3(0, 3, 0), Vector3(34, 9, 1))
			1: box(o + Vector3(0, 3, 0), Vector3(16, 9, 16))
			2:
				for b in [[Vector3(0, 3, 10), Vector3(21, 9, 1)], [Vector3(10, 3, 0), Vector3(1, 9, 21)], [Vector3(-10, 3, 0), Vector3(1, 9, 21)], [Vector3(-6.5, 3, -10), Vector3(8, 9, 1)], [Vector3(6.5, 3, -10), Vector3(8, 9, 1)]]: box(o + b[0], b[1])
		var lap := func(u: float) -> Vector3: return at.call(o + ([Vector3(sin(u * 0.9) * 13.0, 0, -4), Vector3(cos(u) * 13.0, 0, sin(u) * 13.0), Vector3(cos(u * 1.6) * 6.0, 0, sin(u * 1.6) * 6.0)][q[1]]))
		L.put(lap.call(0.0)); await start.call(at.call(o + [Vector3(0, 0, 5), Vector3(-12, 0, 0), Vector3(0, 0, 15)][q[1]])); M.near = 3.5; var near := 0; var first := INF; var still := 0.0; var worst := 0.0; var mark := M.global_position; air = 0; var sent := false
		for i in 1800:
			await get_tree().physics_frame; var was := L.global_position; L.global_position = lap.call(i / 60.0); L.velocity = (L.global_position - was) * 60.0; M.go = L.global_position; M.tick(1.0 / 60.0); air += int(not M.is_on_floor()); sent = sent or M.legs.lost
			if M.global_position.distance_to(L.global_position) < 9.0 and MateLegs._clear(M.global_position, L.global_position - M.global_position): near += 1; first = minf(first, i / 60.0)
			if M.global_position.distance_to(mark) > 1.0 or M.legs._there: mark = M.global_position; still = 0.0
			else: still += 1.0 / 60.0; worst = maxf(worst, still)
		check("%s: with them after %.1f s and %d%% of the time, never stuck for more than %.1f s, %.0f%% in the air%s" % [q[0], first, near / 18, worst, air / 18.0, ", asked to be carried" if sent else ""], (first < 12.0 or sent) and worst < 3.0 and air < 180); L.velocity = Vector3.ZERO; tidy()
	# a long sprint with nothing in the way: as fast as it can run itself, so whatever it is behind at first it stays behind
	box(Vector3(0, 254, 0), Vector3(1260, 1, 40))
	for gap in [3.0, 13.0, 30.0]:
		var from := Vector3(-560, 254.6, 0); L.put(from); await start.call(from - Vector3(gap, 0, 0)); M.near = 4.0; var asked := 0; var far := 0.0; air = 0
		for i in 4320:
			await get_tree().physics_frame; L.global_position.x += 16.0 / 60.0; L.velocity = Vector3(16, 0, 0); M.go = L.global_position; M.tick(1.0 / 60.0); asked += int(M.legs.lost); far = maxf(far, L.global_position.distance_to(M.global_position)); air += int(M.out.jump)
		check("72 s of sprinting, %.0f m behind at the start: %.0f m behind at the end, %.0f m at most, %d jumps, asked to be carried in %d frames" % [gap, L.global_position.distance_to(M.global_position), far, air, asked], asked == 0 and M.global_position.y > 250.0 and air < 4 and L.global_position.distance_to(M.global_position) < 8.0)
	tidy()
	# held fast while the goal jumps about: it has to notice
	for b in [[Vector3(1.2, 3, 0), Vector3(0.6, 9, 3.2)], [Vector3(-0.2, 3, 1.4), Vector3(3.4, 9, 0.6)], [Vector3(-0.2, 3, -1.4), Vector3(3.4, 9, 0.6)]]: box(o + b[0], b[1])
	L.put(at.call(o + Vector3(7, 0, 0))); await start.call(at.call(o)); M.near = 0.8; var out_at := INF
	for i in 900:
		await get_tree().physics_frame; M.go = at.call(o + Vector3(7, 0, sin(i * 0.35) * 2.0)); M.tick(1.0 / 60.0)
		if arg("trace", "") != "" and i % 20 == 0: print("      corner ", (M.global_position - o).snappedf(0.1), " ", M.legs.why, " ", M.out.wish.snappedf(0.01), " tries ", M.legs._tries, " snag ", M.legs._snag)
		if M.global_position.distance_to(M.go) < 3.0: out_at = i / 60.0; break
	check("in a corner, with a goal that never keeps still: it finds its way out (%.1f s)" % out_at, out_at < 8.0); tidy()
	# fire on the ground
	await start.call(at.call(o)); M.near = 6.0; L.put(at.call(o + Vector3(3, 0, 0))); Combat.I.add_zone("fire", at.call(o), 3.5, 20.0, 5.0, 0, {"team": 1, "auth": false, "src": null, "dm": 1.0, "by": ["", ""]}); t = await go(L.global_position, 3.0, func() -> bool: return M.global_position.distance_to(o) > 3.6); check("it does not stand in the fire (%.1f s)" % t, t < 2.0)
	await start.call(at.call(o - E)); M.near = 2.0; L.put(at.call(o + E)); var hot := 0; M.go = L.global_position
	for i in 400: await get_tree().physics_frame; M.tick(1.0 / 60.0); hot += int(M.global_position.distance_to(o) < 3.5); if M.legs._there: break
	check("and walks around it (%.2f s in the flames)" % (hot / 60.0), M.legs._there and hot < 12); Combat.I.clear(); tidy()
	# somebody who does not mind lava
	var dry := 0; var kept := 0; var lava := 0.0; var moved := 0; M.carried = 0
	for k in 10:
		var pool := Vector3.INF; while pool == Vector3.INF:
			var q := Vector3(rng.randf_range(-1100, 1100), 0, rng.randf_range(-1100, 1100)); q.y = W.ground(q.x, q.z); if q.y > 0.0 and W.lava(q.x, q.z, q.y) and MateLegs._fits(q): pool = q
		L.put(pool); for i in 10: var q := MateLegs.beside(L, rng); dry += int(not W.lava(q.x, q.z, q.y))
		var from := MateLegs.beside(L, rng); await start.call(from); M.near = 3.0; hot = 0; M.go = pool
		for i in 600:
			await get_tree().physics_frame; M.tick(1.0 / 60.0); hot += int(M.is_on_floor() and W.lava(M.global_position.x, M.global_position.z, M.global_position.y))
			if M.carried > 0: M.carried = 0; M.put(MateLegs.beside(L, rng)); moved += 1
			if arg("trace", "") != "" and i % 15 == 0: print("      %d %s  %s  %s %s" % [k, pool.snappedf(0.1), M.global_position.snappedf(0.1), M.legs.why, M.legs._way.slice(M.legs._i, M.legs._i + 3)])
		lava = maxf(lava, hot / 60.0); kept += int(hot < 30)
	check("somebody stands in lava: it turns up on firm ground (%d of 100)" % dry, dry == 100)
	check("  and waits on the shore (%d of 10, %.1f s in it at worst, carried over %d times in 100 s)" % [kept, lava, moved], kept >= 9 and lava < 3.0); tidy()
	_places(); L.queue_free(); M.queue_free()

func _places() -> void:
	## Where MateLegs.beside() puts it: anywhere on the map and in the narrow streets of the city, with monsters about.
	var n := 400; var safe := 0; var unseen := 0; var close := 0; var foes := 0; var usec := 0; var most := 0; var odd := []; var pack := []
	for i in n:
		var a := anywhere(-1 if i % 2 else Geo.B.CITY); L.global_position = a; L.yaw = rng.randf() * TAU; L.swim = false
		if i % 4 == 0: for k in 5: var q := around(a, 3.0, 10.0); if q != Vector3.INF: pack.append(Enemies.I.spawn("thug", q, 0.0))
		var t := Time.get_ticks_usec(); var p := MateLegs.beside(L, rng); t = Time.get_ticks_usec() - t; usec += t; most = maxi(most, t); var d := _drop(L, p); safe += int(d[0]); unseen += int(d[1]); close += int(d[2] < 1.2); if not d[0]: odd.append([a.snappedf(0.1), p.snappedf(0.1)])
		foes += int(pack.any(func(e): return e.global_position.distance_to(p) < e.rad + 2.0)); for e in pack: Enemies.I._remove(e)
		pack.clear()
	print("  beside(): %d of %d safe, %d out of sight, %d in their face, %d among monsters, %.2f ms on average, %.2f at most" % [safe, n, unseen, close, foes, usec / 1000.0 / n, most / 1000.0]); for q in odd.slice(0, 5): print("    odd: ", q)
	check("every place is safe, and nearly all of them out of sight", safe == n and unseen > n * 0.9 and close < n * 0.02 and foes < n * 0.02)
