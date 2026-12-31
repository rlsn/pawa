extends Node
## Does the AI teammate get where it wants to go? Bodies with the physics of Player and the legs of MateLegs walk the real maps, all props standing.
##   ./gd.sh --headless --audio-driver Dummy --fixed-fps 60 -- --play=test_legs [--scene=rules,walk,follow] [--maps=0,11,12,13] [--n=240] [--show=8]
## rules: single situations, one after the other. walk: from anywhere to anywhere, 20 to 110 m apart. follow: behind somebody who runs about, in every region.
## Prints how many arrive on foot, how long they take, how often one stands still for 3 s, how often it has to be moved, and what a frame costs.
var fails := 0
var rng := RandomNumberGenerator.new()
var W: World
func check(t: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", t); if not ok: fails += 1
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

class Body extends CharacterBody3D:
	## As much of Player as concerns its feet.
	var legs := MateLegs.new(); var leader: Node3D; var pid := 0; var down := false; var yaw = null
	var swim := false; var dive := false; var dashes := 2.0; var dash_t := 0.0; var dash_dir := Vector3.ZERO; var flow := 0.0; var jumps := 0; var jbuf := 0.0; var coyote := 0.0; var hop := 0.0; var under := 0.0
	var go := Vector3.INF; var near := 2.0; var run := true
	var usec := 0; var out := {}
	func _init() -> void:
		collision_layer = 0; collision_mask = 1 | 8; floor_max_angle = deg_to_rad(52); floor_snap_length = 0.5; safe_margin = 0.02
		var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.38; c.height = 1.75; cs.shape = c; cs.position.y = 0.875; add_child(cs)
	func put(p: Vector3) -> void: global_position = p; velocity = Vector3.ZERO; swim = false; dive = false; reset_physics_interpolation(); legs.reset()
	func tick(dt: float) -> void:
		var t := Time.get_ticks_usec(); out = legs.step(self, go, near, run, dt); usec = Time.get_ticks_usec() - t
		move(out.wish, out.jump, out.dash, out.run, dt)
	func move(wish: Vector3, jump: bool, dash: bool, fast: bool, dt: float) -> void:
		dashes = minf(dashes + dt * Player.DASH_BACK, 2.0); under -= dt
		var g0 := global_position; var bowl := g0.y < 2.0 and Geo.deep(g0.x, g0.z)
		if bowl and swim and wish.y < -0.3: under = 0.4
		dive = bowl and (g0.y < (-1.7 if dive else -2.6) or under > 0.0 and g0.y < -0.5); swim = dive or g0.y < (-0.55 if swim else -0.8) and World.I.swims(g0.x, g0.z, g0.y, 1.15)
		var flat := Vector3(wish.x, 0, wish.z)
		if dash and dash_t <= 0.0 and dashes >= 1.0: dashes -= 1.0; dash_t = 0.17; dash_dir = (wish if dive else flat).normalized()
		if jump: jbuf = 0.14
		var sprint := fast and not swim and flat.length() > 0.25; flow = move_toward(flow, 1.0 if sprint else 0.0, dt * (0.4 if sprint else 3.0))
		var sp := (Player.SWIM if swim else Player.WALK) if not sprint else lerpf(Player.SPRINT, Player.FLOW, smoothstep(0.35, 1.0, flow))
		var h := Vector3(velocity.x, 0, velocity.z); var on := is_on_floor()
		if on: coyote = 0.12; jumps = 1; h = h.move_toward(flat * sp, (95.0 if flat.length() > 0.1 else 75.0) * dt * (1.0 if h.length() < sp + 6.0 else 0.35))
		else: coyote -= dt; h = h.move_toward(flat * maxf(sp, minf(h.length(), 34.0)), 42.0 * dt) if flat.length() > 0.1 else h.move_toward(Vector3.ZERO, 7.0 * dt)
		velocity.x = h.x; velocity.z = h.z; jbuf -= dt
		if dive:
			var v := velocity; var s := 0.95 * sp; v = v.move_toward(wish * maxf(s, minf(v.length(), 40.0)), 34.0 * dt) if wish.length() > 0.1 else v.move_toward(Vector3(0, -0.5, 0), 9.0 * dt)
			if v.length() > s: v *= exp(-dt * 0.9)
			velocity = v; jumps = 1
		elif swim:
			hop -= dt; if hop <= 0.0: velocity.y = lerpf(velocity.y, (-1.12 - global_position.y) * 5.0, 1.0 - exp(-dt * 5.0))
			velocity.x *= exp(-dt * 0.8); velocity.z *= exp(-dt * 0.8); if jbuf > 0.0: velocity.y = Player.JUMP; jbuf = 0.0; jumps = 1; hop = 0.3
		else:
			velocity.y = maxf(velocity.y - Player.GRAV * (0.72 if velocity.y > 0.0 and jbuf > -0.4 else 1.0) * dt, -58.0)
			if jbuf > 0.0:
				if coyote > 0.0: velocity.y = Player.JUMP; jbuf = 0.0; coyote = 0.0
				elif jumps > 0: jumps -= 1; velocity.y = Player.JUMP * 0.98; jbuf = 0.0; if flat.length() > 0.1: var k := maxf(h.length(), sp); velocity.x = flat.x * k; velocity.z = flat.z * k
		if dash_t > 0.0: dash_t -= dt; velocity = dash_dir * 33.0; if not dive: velocity.y = maxf(velocity.y, 0.5); if dash_t <= 0.0: velocity = dash_dir * maxf(sp, 14.0)
		move_and_slide()
		var p := global_position; var low := World.I.height(p.x, p.z, p.y); if p.y < low - 3.0: global_position.y = low + 0.5; velocity.y = 0.0

func _ready() -> void:
	rng.seed = 7; Game.world = ""; var scenes := arg("scene", "rules,walk,follow").split(",")
	for a in arg("maps", "0").split(","):
		await _map(int(a)); print("map ", Geo.map, "  (asked for ", a, ")")
		for s in scenes: await call("s_" + s)
	print(fails, " failures"); get_tree().quit(fails)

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
			else: j.mt += 1.0 / 60.0; if j.mt > 3.0: j.mt = 0.0; j.stuck += 1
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
	all.x.sort(); print("  ALL  %d of %d on foot (%.1f%%)  time x%.2f (median %.2f, worst %.1f)  stuck for 3 s: %d  lava %.1f s  searches %.1f a trip, %.0f squares each" % [all.ok, all.n, 100.0 * all.ok / all.n, mean(all.x), all.x[all.x.size() / 2] if all.x else 0.0, all.x[-1] if all.x else 0.0, all.stuck, all.hot, float(searches) / all.n, float(squares) / maxi(searches, 1)]); _cost(costs)
	for q in bad.slice(0, int(arg("show", "12"))): print("    lost: ", q)
	for q in burnt.slice(0, 6): print("    burnt: ", q)
	check("98%% get there on foot (%.1f%%)" % (100.0 * all.ok / all.n), all.ok >= all.n * 0.98)

static func mean(l: Array) -> float: return l.reduce(func(a, b): return a + b, 0.0) / maxi(l.size(), 1)
func _cost(c: PackedInt32Array) -> void:
	c.sort(); var sum := 0; for v in c: sum += v
	print("  a frame costs %.3f ms on average, %.3f in the worst 1%%, %.3f at most" % [sum / 1000.0 / c.size(), c[int(c.size() * 0.99)] / 1000.0, c[-1] / 1000.0]); check("less than 0.5 ms a frame", sum / 1000.0 / c.size() < 0.5)
