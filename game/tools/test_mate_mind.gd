extends "res://tools/bot.gd"
## The mind of an AI teammate (actors/mate_mind.gd) in the running world. It sits in a real Mate here, so the game itself says what
## hits, what misses and who gets up again. The one it goes with is the player, whom the scene moves about.
##   ./gd.sh --headless --audio-driver Dummy --fixed-fps 60 -- --play=test_mate_mind --scene=mind
##   --scene=mindrules                     attacks that ask for something: to hold its fire, to stand still, to carry something away
##   --scene=mindacts [--boss=hoa,terms] [--act=mow] [--rounds=6]    every attack of every boss, against somebody who just stands there: how much of it still lands
##   --scene=mindaim                        how many of its shots hit
##   --scene=mindfights                     whole fights with ordinary monsters, what they cost and how long a frame takes

class Body extends Mate:
	## The real one, and it takes notes.
	var said := []; var idle := false; var us := 0; var n := 0; var worst_us := 0; var took := 0.0; var hits := 0; var dashed := 0; var hopped := 0; var forgiving := false; var _fly := false; var air := 0; var _was_on := true; static var ups := {}; var whys := {}; var pains := {}; var does := {}
	func heard(k: String) -> bool: return said.any(func(q): return q[0] == k)
	func say(k: String, a := []) -> void: said.append([k, a])
	func _decide(dt: float) -> Dictionary:
		if down or idle: return {}
		var t := Time.get_ticks_usec(); var out := mind.think(self, dt); t = Time.get_ticks_usec() - t; us += t; n += 1; worst_us = maxi(worst_us, t); whys[out.why.get_slice(" ", 0)] = true; var w: String = out.why.trim_prefix("dodge, ").trim_prefix("dash, ").get_slice(" ", 0); does[w] = does.get(w, 0) + 1
		air += int(not is_on_floor()); if not is_on_floor() and _was_on: ups[("jump " if velocity.y > 5.0 else "slip ") + legs.why.get_slice(" ", 0)] = ups.get(("jump " if velocity.y > 5.0 else "slip ") + legs.why.get_slice(" ", 0), 0) + 1
		_was_on = is_on_floor(); dashed += int(out.dash != Vector3.ZERO and dashes >= 1.0); hopped += int(out.jump); return out
	static var tally := {}
	func diag(_by: String, _d: float) -> void:
		## What had it thought when it was hit?
		if idle: return
		var h := Barrage.I.touch(center(), Barrage.I.now) if Barrage.I else []; var k := "other " + (_by if _by != "" else "?"); var q := mind; var pb := INF; for p in Combat.I.projs: if p.c.team == 1 and p.pos.distance_to(center()) < pb: pb = p.pos.distance_to(center()); if pb < 2.5: k = "proj %s v%d age %.1f" % [p.d.id, snappedf(p.vel.length(), 5), snappedf(p.age, 0.2)]
		if not h.is_empty() and h[0] <= 0.0: var v: Barrage.Volley = h[1]; k = "shot " + ("curve " if v.w != 0.0 else "") + ("speeds " if v.a != 0.0 else "") + ("row" if v.row.is_finite() and v.row != Vector3.ZERO else ("list" if not v.row.is_finite() else ("ring" if v.flat else "ball"))) + (" young" if Barrage.I.now - v.t0 < 0.5 else "")
		var best := INF; for c in q._cands: best = minf(best, c[3])
		k += " | best " + ("low" if best < 0.12 else ("mid" if best < 0.4 else "high")) + (" full" if q._sh.size() >= 8 * 48 else "") + (" dodging" if not q._esc.is_empty() else " " + q.why.left(12)) + (" air" if _fly else ""); tally[k] = tally.get(k, 0) + 1
	func hurt(dmg: float, el: int, kb: Vector3, src, dot := false, by := "", from := []) -> void:
		if not is_instance_valid(src): src = null
		var was := hp; _fly = not is_on_floor(); var first := not dot and grace <= 0.0; super(dmg, el, kb, src, dot, by, from); if was - hp <= 0.0: return
		if first and "--diag" in OS.get_cmdline_user_args(): diag(by, dmg)
		by = ("%s %s%s %.0fm" % [src.type if src is Enemy else "?", by, " (dot)" if dot else "", snappedf(global_position.distance_to(src.position), 5.0) if src is Enemy else -1.0]) if not src is Dictionary else by; pains[by] = pains.get(by, 0.0) + (was - hp) / max_hp; took += (was - hp) / max_hp; hits += int(first); if forgiving: hp = max_hp; down = false

var L: Player                  # whom it goes with: you
var F: Puppet                  # and a friend, who is far away until somebody has to be down
var B: Body
func _become() -> void:
	L = P; P.god = true; P.bot = {"x": 1}; Mates.I.clear(); B = Body.new(); B.pid = Mates.PID; B.pname = "Waffles"; B.look = Look.fix([]); Mates.I.add_child(B); B.wear({"max_hp": 100.0, "powers": []}); Mates.I.list.append(B); Mates.I._sort_out(); B.leader = P; B.powers = [Power.new(), Power.new()]
	F = Puppet.new(); F.pid = 77; F.pname = "Mochi"; F.look = Look.fix([]); get_parent().add_child(F); Game.puppets[77] = F; F.got = true; F.visible = true
func put(p: Vector3, yaw := 0.0, v := Vector3.ZERO) -> void: L.global_position = p + Vector3.UP * 0.05; L.yaw = yaw; L.pitch = 0.0; L.velocity = v
func friend(p: Vector3, down := false) -> void: F.age = 0.0; F.tp = p; F.position = p; F.velocity = Vector3.ZERO; F.down = down; F.raised = 0.0; F.hp = 100.0
func arm(i: int, slots: Array, pot := {}) -> void:
	var p := Mods.starter_potential(Mods.LATENT).duplicate(); p.cap = 10; p.mana = 600; p.regen = 200; p.merge(pot, true); B.powers[i] = Power.new(p, slots)
func free_again() -> bool: return B.orders.k == "follow" and B.orders.by == 0
func ticks(k: int) -> void: for i in k: F.age = 0.0; await get_tree().physics_frame
func secs(s: float) -> void: await ticks(int(s * 60.0))
func until(f: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if f.call(): return true
		await ticks(1)
	return f.call()
func ground(p: Vector3) -> Vector3: p.y = World.I.height(p.x, p.z, p.y); return p
func fresh(at: Vector3, gap := Vector3(3, 0, 2)) -> void:
	## Nobody around, nothing in the air, nothing remembered.
	for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I._remove(e)
	if Game.boss: Game.boss = null
	Combat.I.clear(); Combat.I.hits.clear(); if Barrage.I: Barrage.I.wipe()
	Game.poi.arcs.clear(); B.down = false; B.max_hp = 100.0; B.hp = 100.0; B.dashes = 2.0; B.iframe = 0.0; B.grace = 0.0; B.shaken = 0.0; B.burn = 0.0; B.tox = 0.0; B.chill = 0.0; B.velocity = Vector3.ZERO; B.idle = false; B.forgiving = false; B.dash_t = 0.0; B.help_t = 0.0
	B.orders = {"k": "follow", "at": Vector3.INF, "eid": 0, "by": 0}; B.said = []; B.plan = {}; B.mind = MateMind.new(7); B.legs = MateLegs.new(); B.took = 0.0; B.hits = 0; B.us = 0; B.n = 0; B.worst_us = 0; B.dashed = 0; B.hopped = 0; B.whys = {}; B.pains = {}; B.air = 0; B.does = {}; World.I.stream_props(at); World.I.cam_pos = at; B.global_position = ground(at) + Vector3.UP * 0.05; put(ground(at + gap)); friend(at + Vector3(900, 0, 0))
	for p in B.powers: p.mana = p.pot.mana; p.reset(); p.wait_cast = 0.0; p.wait_rech = 0.0
	seed(11); Enemies.I.rng.seed = 11
func foe(t: String, at: Vector3, still_ := false, hp := 1e5) -> Enemy:
	var e := Enemies.I.spawn(t, ground(at), 0.0, -1, ["nail"] if still_ else []); e.maxhp = hp; e.hp = hp; if still_: e.def = e.def.duplicate(); e.def.ai = "none"
	return e
func order(k: String, at := Vector3.INF, eid := 0) -> void: B.said = []; B.orders = {"k": k, "at": at, "eid": eid, "by": 1}

func open_ground() -> Vector3:      # level, empty grass far from towns and camps
	for i in 900:
		var a := i * 2.4; var r := 60.0 + i * 0.9; var c := Vector3(20 + cos(a) * r, 0, 330 + sin(a) * r); var h := World.I.height(c.x, c.z); var ok := h > 1.0 and not Enemies.I.in_town(c) and not Enemies.I.camps.any(func(q): return q.p.distance_to(Vector3(c.x, h, c.z)) < 95.0)
		if ok: for k in 40: var u := k * 2.4; var q := Vector3(c.x + cos(u) * k * 0.7, h, c.z + sin(u) * k * 0.7); if absf(World.I.height(q.x, q.z) - h) > 2.4 or World.I.blocked(q.x, q.z) or Enemies.I.in_town(q): ok = false; break
		if ok: return Vector3(c.x, h, c.z)
	print("  no open ground found"); return Vector3(120, World.I.height(120, 330), 330)

func _setup() -> Vector3:
	Enemies.I.paused = true; Floors.sealing = false; var o := open_ground(); go(o.x, o.z); _become(); arm(0, ["spark"], {"spread": 0.0, "delay": 0.2, "rech": 0.2}); arm(1, []); await secs(0.5); print("  on open ground at ", o.snapped(Vector3.ONE)); return o

# ------------------------------------------------------------------ what it has to be able to do
func s_mind() -> void:
	var o := await _setup()
	await _idles(o); await _picks(o); await _manners(o); await _shoots(o); await _marks(o); await _orders(o); await _helps(o); await _goals(o); await _dances(o); await _gifts(o)

func _idles(o: Vector3) -> void:
	print(" with nothing to do"); fresh(o); put(o + Vector3(0, 0, -4)); await secs(2.0)
	var way := 0.0; var was := B.global_position; var near := INF; var turns := 0; var dir := Vector3.ZERO; var front := 0
	for i in 60 * 20:
		await ticks(1); var v := B.global_position - was; was = B.global_position; v.y = 0.0; way += v.length(); near = minf(near, B.global_position.distance_to(L.global_position))
		if v.length() > 0.03: turns += int(dir.dot(v.normalized()) < -0.5); dir = v.normalized()
		var q := B.global_position - L.global_position; if q.length() < 9.0 and MateMind.facing(L).dot(q.normalized()) > 0.92: front += 1
	check("it wanders about a little (%.1f m in 20 s)" % way, way > 2.0 and way < 60.0); check("  and does not tremble (%d turns)" % turns, turns <= 6); check("  nor stand in your face (%.1f m)" % near, near > 1.3); check("  nor in your view (%.1f s of 20)" % (front / 60.0), front < 150)
	check("  it looks where you look", MateMind.facing(B).dot(MateMind.facing(L)) > 0.6)
	var far := 0.0; for i in 60 * 6: L.bot = {Game.KEYS.fwd[0]: true}; await ticks(1); if i > 120: far = maxf(far, B.global_position.distance_to(L.global_position))
	L.bot = {"x": 1}; check("it keeps up with somebody who walks off (%.1f m behind at most)" % far, far < 12.0)

func _picks(o: Vector3) -> void:
	print(" whom it fights"); fresh(o); var a := foe("thug", o + Vector3(0, 0, -14), true); var b := foe("thug", o + Vector3(8, 0, -12), true); a.provoked = true; b.provoked = true; a.target = L; b.target = B
	a.last_hit[1] = World.I.gt; await secs(0.8); check("the one you fight comes first", B.mind.tgt == a)
	var swaps := 0; var last := B.mind.tgt
	for i in 240: a.last_hit[1] = World.I.gt if i % 60 < 30 else a.last_hit[1]; b.last_hit[1] = World.I.gt if i % 60 >= 30 else -99.0; await ticks(1); if B.mind.tgt != last: swaps += 1; last = B.mind.tgt
	check("it does not jump between two of them (%d times in 4 s)" % swaps, swaps <= 3)
	fresh(o); a = foe("thug", o + Vector3(0, 0, -14), true); b = foe("thug", o + Vector3(6, 0, -14), true); for e in [a, b]: e.provoked = true; e.target = B; e.last_hit[1] = World.I.gt
	b.hp = b.maxhp * 0.05; b.hpf = 0.05; await secs(0.6); check("of two equal ones it finishes off the one that is nearly down", B.mind.tgt == b)

func _manners(o: Vector3) -> void:
	print(" whom it leaves alone"); fresh(o); var e := foe("thug", o + Vector3(0, 0, -15), true); await secs(1.5); check("nobody who has done nothing", B.mind.tgt == null and not B.plan.fire[0])
	e.last_hit[1] = World.I.gt; e.provoked = true; await secs(0.6); check("until you begin", B.mind.tgt == e)
	fresh(o); e = foe("thug", o + Vector3(0, 0, -30), true); e.camp = 0; e.target = L; var f := foe("rat", o + Vector3(5, 0, -30), true); f.camp = 0; await secs(1.5); check("no camp that has only noticed you", B.mind.tgt == null)
	f.last_hit[1] = World.I.gt; await secs(0.7); check("the whole camp once you have begun with it", B.mind.tgt != null)
	var t: Dictionary = Geo.TOWNS[0]; var c := ground(Vector3(t.p.x, 0, t.p.y)); fresh(c); e = foe("thug", c + Vector3(10, 0, 0), true); e.target = L; await secs(1.2); check("nobody in a town", B.mind.tgt == null)
	e.last_hit[1] = World.I.gt; await secs(0.6); check("unless you do", B.mind.tgt == e)

func _shoots(o: Vector3) -> void:
	print(" how it shoots"); fresh(o); var e := foe("thug", o + Vector3(0, 0, -14), true); e.provoked = true; e.target = B; e.last_hit[1] = World.I.gt
	var t := 0; while not B.plan.get("fire", [false])[0] and t < 120: await ticks(1); t += 1
	check("it takes a moment before the first shot (%.2f s)" % (t / 60.0), t > 11 and t < 60); check("and then hits what stands still (%d%%)" % (100 * await _rate(4.0)), _last_rate > 0.75)
	var wall := StaticBody3D.new(); var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(60, 12, 0.6); cs.shape = box; wall.add_child(cs); add_child(wall); wall.global_position = o + Vector3(0, 4, -7); B.global_position = o + Vector3(0, 0.1, 0); order("hold", o); await secs(1.2)
	var fired := 0; for i in 60: fired += int(B.plan.fire[0]); await ticks(1)
	check("it does not shoot at a wall (%d of 60 frames)" % fired, fired < 6); wall.queue_free(); await ticks(2)
	fresh(o); arm(0, ["nade"], {"delay": 0.5, "mana": 60.0, "regen": 10.0}); e = foe("thug", o + Vector3(0, 0, -14), true); e.last_hit[1] = World.I.gt; e.target = B; var held := 0; var low := 0
	for i in 60 * 10: await ticks(1); if B.powers[0].mana < 20.0: low += 1; held += int(B.plan.fire[0])
	check("without mana it lets go (%d of %d frames)" % [held, low], low > 60 and held < low * 0.15); arm(0, ["spark"], {"spread": 0.0, "delay": 0.2, "rech": 0.2})
	var pr := MateMind.profile(Mods.get_mod("nade"), {}, {}); var r := MateMind.solve(pr, Vector3.ZERO, Vector3(0, 0, -15), Vector3.ZERO); var q := Vector3.ZERO; var v: Vector3 = r[0] * pr.s; var gap := INF
	for i in 200: v.y -= pr.g / 60.0; q += v / 60.0; gap = minf(gap, q.distance_to(Vector3(0, 0, -15)))
	check("what falls is thrown in an arc (%.1f m off)" % gap, gap < 0.7)
	pr = MateMind.profile(Mods.get_mod("spark"), {}, {}); r = MateMind.solve(pr, Vector3.ZERO, Vector3(0, 0, -20), Vector3(8, 0, 0)); check("and somebody who runs is led", r[0].x > 0.08 and r[0].x < 0.2)
	check("what is out of reach is not shot at", MateMind.solve(pr, Vector3.ZERO, Vector3(0, 0, -200), Vector3.ZERO).is_empty()); check("a fist is for close up", MateMind.profile(Mods.get_mod("jab"), {}, {}).best < 3.0)

var _last_rate := 0.0
func _rate(s: float) -> float:
	## Which part of its shots hit, over so many seconds.
	var seen_ := {}; var hit := 0; var all := 0
	for i in int(s * 60.0):
		await ticks(1); for p in Combat.I.projs: if p.c.team == 0 and p.depth == 0: seen_[p] = true
		for p in seen_.keys(): if p.dead: all += 1; hit += int(p.did); seen_.erase(p)
	_last_rate = hit / maxf(all, 1.0); return _last_rate

var _src: Enemy; var _ctx := {}      # who fires
func _marks(o: Vector3) -> void:
	print(" what it gets out of"); var C := Combat.I
	var again := func(name_: String, f: Callable, secs_: float, most := 0.25) -> void:
		## Five times, from another side each time.
		var hit := 0
		for k in 5:
			fresh(o); _src = foe("thug", o + Vector3(sin(k * 1.3), 0, cos(k * 1.3)) * 24.0, true); _src.dm = 1.0; _ctx = C.hostile_ctx(_src, 1.0, 1.0, k); await secs(0.3); f.call(B.global_position, k); await secs(secs_); hit += int(B.hits > 0)
		check("%s (hit %d times of 5)" % [name_, hit], hit <= 5.0 * most)
	await again.call("a mark on the ground", func(p, _k): C.telegraph(p, 5.0, 1.0, 20.0, 0, _ctx), 1.4)
	await again.call("a big one with little time", func(p, _k): C.telegraph(p, 7.5, 0.95, 25.0, 0, _ctx), 1.4)
	await again.call("a lane", func(p, k): var u := Vector3(sin(k), 0, cos(k)); C.line(p - u * 15.0, u, 30.0, 2.4, 1.0, 20.0, 0, _ctx), 1.4)
	await again.call("a beam in the air", func(p, k): var u := Vector3(sin(k), 0, cos(k)); C.line(p - u * 20.0 + Vector3.UP, u, 40.0, 1.5, 1.0, 20.0, 0, _ctx, true), 1.4)
	await again.call("a shock ring", func(p, k): C.ring(p + Vector3(sin(k), 0, cos(k)) * 14.0, 40.0, 19.0, 20.0, 0, _ctx), 2.4)
	await again.call("fire on the ground", func(p, _k): C.add_zone("fire", p, 4.0, 5.0, 10.0, 0, _ctx), 2.0)
	check("  and it is out of it", C.zones.all(func(z): return z.pos.distance_to(B.global_position) > z.r))
	var shot := func(id: String, p: Vector3, k: int) -> void: var from := _src.center(); C.cast(_ctx, Power.new(Mods.starter_potential(0), [id]).cast(), from + (p - from).normalized(), (p + Vector3.UP * 0.9 - from).normalized())
	await again.call("a slow ball", func(p, k): shot.call("pulse", p, k), 2.0); await again.call("a javelin", func(p, k): shot.call("sign", p, k), 1.5, 0.45)
	await again.call("a wall of shots with a gap", func(p, k): var u := Vector3(sin(k), 0, cos(k)); Barrage.of(_src, {"f": "wall", "at": p - u * 20.0 + Vector3.UP * 0.95, "u": u, "n": 17, "step": 1.6, "gaps": [6 + k % 4, 7 + k % 4], "s": 11.0, "life": 4.0}), 3.0, 0.45)
	await again.call("a ring of shots", func(p, k): Barrage.of(_src, {"f": "ring", "at": p + Vector3(sin(k) * 12.0, 0.95, cos(k) * 12.0), "u": Vector3(1, 0, 0.1 * k), "n": 30, "s": 10.0, "r0": 1.0}), 3.0)
	fresh(o); B.forgiving = true; var b := Enemies.I.spawn("roomba", o + Vector3(0, 0, -16), 0.0); b.provoked = true; b.target = B; b.maxhp = 1e5; b.hp = 1e5; await secs(6.0); check("somebody who blows up beside it (%d hits)" % B.hits, B.hits <= 1)
	fresh(o); B.dashes = 0.0; B.set_meta("x", 1); _src = foe("thug", o + Vector3(0, 0, -24), true); _ctx = C.hostile_ctx(_src, 1.0); C.telegraph(o, 4.0, 1.0, 20.0, 0, _ctx); await secs(1.3); check("it gets out on foot when it has no dash left", B.hits == 0 and B.dashed == 0)
	fresh(o); for i in 40: C.telegraph(o + Vector3(30 + i, 0, 0), 2.0, 5.0, 10.0, 0, C.hostile_ctx(null, 1.0))
	await secs(1.5); check("marks far away do not bother it", not "dodge," in B.whys and B.dashed == 0)

# ------------------------------------------------------------------ orders
func _orders(o: Vector3) -> void:
	print(" orders"); fresh(o); var p := func() -> Vector3: return B.global_position
	order("goto", ground(o + Vector3(18, 0, -10))); await secs(0.35); check("it says that it has heard you", B.heard("ack_goto")); var there := await until(func(): return B.heard("done_goto"), 6.0); await secs(0.6); check("goto: it goes there and says so (%.1f m off)" % p.call().distance_to(ground(o + Vector3(18, 0, -10))), there and p.call().distance_to(ground(o + Vector3(18, 0, -10))) < 3.0)
	check("  and holds that place from then on", B.orders.get("k") == "hold"); put(ground(o + Vector3(-12, 0, 6))); await secs(3.0); check("  also when you walk off", p.call().distance_to(o + Vector3(18, 0, -10)) < 6.0)
	var wet := Vector3.INF; for i in 3000: var a := i * 2.4; var q := o + Vector3(cos(a), 0, sin(a)) * i * 0.05; if World.I.blocked(q.x, q.z) and range(22).all(func(j): var c := q + Vector3(cos(j * 2.4), 0, sin(j * 2.4)) * 5.0 * sqrt(j / 21.0); return not MateMind.stands(ground(c))): wet = ground(q); break
	fresh(o); order("goto", o + Vector3(400, 0, 0)); await secs(0.4); check("goto: too far, and it says why", B.said.any(func(q): return q[0] == "cant_goto" and q[1] == [MateMind.WHY.far]) and free_again())
	if wet.is_finite(): fresh(o); order("goto", wet); await secs(0.4); check("goto: into a rock, and it says why", B.said.any(func(q): return q[0] == "cant_goto" and q[1] == [MateMind.WHY.spot]))
	var pen := []; fresh(o); for k in 4: var w := StaticBody3D.new(); var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(5, 8, 0.4); cs.shape = box; w.add_child(cs); add_child(w); var u := Vector3(0, 0, 1).rotated(Vector3.UP, k * PI * 0.5); w.global_position = o + u * 2.4 + Vector3.UP * 3.0; w.rotation.y = k * PI * 0.5; pen.append(w)
	order("goto", ground(o + Vector3(15, 0, 0))); check("goto: no way through, and it says why", await until(func(): return B.said.any(func(q): return q[0] == "cant_goto" and q[1] == [MateMind.WHY.way]), 12.0)); for w in pen: w.queue_free()
	await ticks(2); fresh(o); order("hold", o); put(ground(o + Vector3(24, 0, 0))); var e := foe("thug", o + Vector3(0, 0, -44), true); e.last_hit[1] = World.I.gt; e.target = L; 
	await secs(4.0); check("hold: it stays (%.1f m off)" % p.call().distance_to(o), p.call().distance_to(o) < 5.5); check("  and lets those far away be", B.mind.tgt == null)
	var near := foe("thug", o + Vector3(0, 0, -11), true); near.target = B; near.last_hit[1] = World.I.gt; await secs(1.2); check("  but not those who come close", B.mind.tgt == near and p.call().distance_to(o) < 5.5)
	fresh(o); order("hold", o); await secs(0.4); put(ground(o + Vector3(130, 0, 0))); await secs(0.5); check("hold: over when you are long gone", B.heard("cant_hold") and free_again())
	fresh(o); var a1 := foe("thug", o + Vector3(-9, 0, -10), true); a1.last_hit[1] = World.I.gt; a1.target = B; var a2 := foe("rat", o + Vector3(12, 0, -14), true, 60.0); order("attack", Vector3.INF, a2.eid); await secs(1.0); check("attack: that one and nobody else, even if it did nothing", B.mind.tgt == a2 and B.heard("ack_attack"))
	check("  until it is down, and it says so", await until(func(): return B.heard("done_attack"), 9.0)); check("  and then it comes along again", free_again())
	fresh(o); a2 = foe("rat", o + Vector3(12, 0, -14), true); order("attack", a2.center() + Vector3(2, 0, 0)); await secs(1.0); check("attack: whoever is next to where you point", B.mind.tgt == a2); Enemies.I.despawn(a2); fresh(o); order("attack", o + Vector3(20, 0, 0)); await secs(0.5); check("attack: nobody there, and it says so", B.said.any(func(q): return q[0] == "cant_attack" and q[1] == [MateMind.WHY.none]))
	fresh(o, Vector3(30, 0, 0)); e = foe("thug", o + Vector3(0, 0, -9), true); e.last_hit[1] = World.I.gt; e.target = B; await secs(0.8); order("retreat"); var shots := 0; var back := false
	for i in 60 * 6: await ticks(1); if i > 15 and not back: shots += int(B.plan.fire[0]); back = back or B.heard("done_retreat")
	check("retreat: back to you (%.1f m), and it says so" % p.call().distance_to(L.global_position), back and p.call().distance_to(L.global_position) < 8.0); check("  without stopping to fight (%d frames)" % shots, shots < 12); await secs(3.0); check("  and then it is over", free_again())
	fresh(o, Vector3(12, 0, 0)); order("follow"); await secs(2.5); check("follow: right beside you (%.1f m)" % p.call().distance_to(L.global_position), p.call().distance_to(L.global_position) < 6.0); e = foe("thug", L.global_position + Vector3(0, 0, -40), true); e.last_hit[1] = World.I.gt; e.target = L; await secs(2.5); check("  and it does not run off after somebody (%.1f m)" % p.call().distance_to(L.global_position), p.call().distance_to(L.global_position) < 12.0)
	order("free"); await secs(0.4); check("free: it does what it thinks best", B.heard("ack_free")); await secs(1.5); check("  and goes further for it", B.mind.tgt == e)
	fresh(o); order("rescue"); await secs(2.0); check("rescue: with nobody down it stays right beside you (%.1f m)" % p.call().distance_to(L.global_position), p.call().distance_to(L.global_position) < 4.5); check("  until it has been quiet for a while", await until(func(): return B.heard("done_rescue"), 11.0) and free_again())
	fresh(o); order("boss"); await secs(0.5); var near_b: bool = Game.poi.nodes.values().any(func(q): return q.d.t == "beacon" and q.d.p.distance_to(L.global_position) < 160.0); check("boss: no beacon nearby, and it says so", near_b or B.said.any(func(q): return q[0] == "cant_boss" and q[1] == [MateMind.WHY.beacon]))
	var bc := Vector3.INF; for q in Game.poi.nodes.values(): if q.d.t == "beacon" and q.d.boss == "hoa": bc = q.d.p
	fresh(bc + Vector3(24, 0, 20)); order("boss"); var got := await until(func(): return B.heard("done_boss"), 8.0); check("boss: it waits beside the beacon (%.1f m) and calls nobody" % p.call().distance_to(bc), got and p.call().distance_to(bc) < 10.0 and p.call().distance_to(bc) > 3.5 and Enemies.I.boss == null)
	var b := Enemies.I.spawn("boss:hoa", bc + Vector3(0, 0, 8), 0.0); b.intro = 0.0; await secs(1.0); check("  and fights when it begins", B.mind.tgt == b and free_again()); fresh(o)

# ------------------------------------------------------------------ friends
func _spit(e: Enemy) -> void: var from := e.center(); var d := (B.center() - from).normalized(); Combat.I.cast(Combat.I.hostile_ctx(e, 1.0), Power.new(Mods.starter_potential(0), ["pulse"]).cast(), from + d, d)
func _helps(o: Vector3) -> void:
	print(" somebody is down"); fresh(o); friend(ground(o + Vector3(14, 0, 0)), true); check("it picks them up", await until(func(): return not F.down, 6.0))
	fresh(o); friend(ground(o + Vector3(16, 0, 0)), true); var pack := []; for i in 7: var e := foe("thug", F.position + Vector3(cos(i), 0, sin(i)) * 4.0, true); e.target = B; e.provoked = true; e.last_hit[1] = World.I.gt; pack.append(e)
	B.hp = 45.0; await secs(3.0); check("not into the middle of seven of them while it is hurt", F.down and B.help_t == 0.0 and not B.mind._brave); check("  it shoots at those around them instead", B.mind.tgt != null); for e in pack: Enemies.I._remove(e)
	check("  and comes as soon as it can", await until(func(): return not F.down, 6.0))
	fresh(o); friend(ground(o + Vector3(14, 0, 0)), true); order("rescue", F.position); await secs(0.4); check("rescue: heard", B.heard("ack_rescue")); check("  done, and it says so", await until(func(): return B.heard("done_rescue"), 7.0) and not F.down)
	fresh(o); friend(ground(o + Vector3(1.5, 0, 0)), true); await until(func(): return B.help_t > 0.3, 3.0); var src := foe("thug", o + Vector3(0, 0, -24), true); Combat.I.telegraph(B.global_position, 5.0, 1.0, 30.0, 0, Combat.I.hostile_ctx(src, 1.0)); await secs(1.2); var h := B.hits; check("it gets out of a mark even then, for that would throw it out of reach, and comes back", h == 0 and await until(func(): return not F.down, 6.0))
	fresh(o); B.hp = 40.0; var bed := ground(o + Vector3(9, 0, 0)); friend(bed, true); Combat.I.add_zone("fire", bed, 5.0, 3.0, 40.0, 0, Combat.I.hostile_ctx(null, 1.0)); var least := 99.0; var t0 := 0.0
	while t0 < 9.0 and F.down: await ticks(1); t0 += 1.0 / 60.0; least = minf(least, B.hp)
	check("it waits until the fire around them is out (%.1f s, %.0f health left)" % [t0, least], not F.down and least > 30.0)
	for hp in [90.0, 14.0]:
		fresh(o); friend(ground(o + Vector3(1.5, 0, 0)), true); await until(func(): return B.help_t > 0.2, 3.0); B.hp = hp; src = foe("thug", o + Vector3(0, 0, -18), true); src.dm = 1.0; _spit(src); var broke := false; var t := 0.0
		while t < 6.0 and F.down: await ticks(1); t += 1.0 / 60.0; broke = broke or B.help_t <= 0.0 and F.down
		if hp > 50.0: check("a shot it can take does not stop it (%d hits, %.1f s)" % [B.hits, t], not F.down and not broke)
		else: check("one that would fell it does (%d hits, %.1f s)" % [B.hits, t], not F.down and not B.down)
	fresh(o, Vector3(20, 0, 0)); B.hp = 22.0; for i in 2: var e := foe("thug", o + Vector3(i * 3 - 1, 0, -6), true); e.target = B; e.provoked = true
	var was := B.global_position.distance_to(L.global_position); await secs(2.0); check("nearly down it backs off towards you (%.0f m, was %.0f)" % [B.global_position.distance_to(L.global_position), was], B.global_position.distance_to(L.global_position) < was and Enemies.I.units.all(func(e): return e.position.distance_to(B.global_position) > 8.0))

# ------------------------------------------------------------------ what else there is to win
func _goals(o: Vector3) -> void:
	print(" goals"); var id = Game.poi.nodes.keys().filter(func(k): return Game.poi.nodes[k].d.t == "arcade")[0]
	var start := func(k: String) -> Dictionary: var g := Goals.make(k, ground(o + Vector3(12, 0, 0)), 6, 0.0); Game.poi.arcs[id] = {"left": 1, "t": 999.0, "ids": [], "lv": 0.0, "fail": false, "tier": 1, "at": PackedVector3Array(), "goal": g}; return g
	fresh(o); var g: Dictionary = start.call("hold"); Game.poi.arcs[id].left = 0; await secs(4.0); check("hold the circle: it stands in it (%.1f m)" % B.global_position.distance_to(g.p), Goals.within(g, B.global_position))
	fresh(o); g = start.call("hunt"); var r := foe("thug", o + Vector3(8, 0, -22), true); var x := foe("rat", o + Vector3(-6, 0, -9), true); for e in [r, x]: e.target = B; e.provoked = true; e.last_hit[1] = World.I.gt; Game.poi.arcs[id].ids.append(e.eid)
	g.eid = r.eid; await secs(1.0); check("catch the runner: it goes for that one", B.mind.tgt == r)
	fresh(o); g = start.call("guard"); await ticks(3); var relic = Goals.I.relics(); x = foe("rat", o + Vector3(-4, 0, -10), true); r = foe("thug", g.p + Vector3(3, 0, -2), true); for e in [r, x]: e.provoked = true; Game.poi.arcs[id].ids.append(e.eid)
	x.target = B; r.target = relic[0] if not relic.is_empty() else L; await secs(1.0); check("protect the machine: it goes for whoever is at it", not relic.is_empty() and B.mind.tgt == r); fresh(o)
	await _wave2()

func _wave2() -> void:
	Game.asc = Asc.TOP; Floors.put([1, [], ""]); var c := open_ground(); Waves.I.s = {"ph": "fight", "b": 0, "boss": "", "c": c, "r": 40.0, "cast": ["thug"], "left": 0, "all": 6, "t": 0.0, "ready": {}, "seq": 1}; Waves.I.set_physics_process(false); fresh(c)
	var e := foe("thug", c + Vector3(20, 0, 0), true); e.target = L; await secs(1.0); check("the endless waves: everybody there is fair game", B.mind.tgt == e); order("boss"); await secs(0.5); check("  and nobody waits at a beacon", B.said.any(func(q): return q[0] == "cant_boss" and q[1] == [MateMind.WHY.waves]))
	fresh(c + Vector3(34, 0, 0), Vector3(2, 0, 0)); for i in 5: e = foe("thug", c + Vector3(16, 0, i * 3 - 6), true); e.target = B
	var out_ := 0; for i in 240: await ticks(1); out_ += int(not Waves.inside(B.global_position)); 
	check("  it stays inside the ring", out_ == 0); Waves.I.set_physics_process(true); Waves.I.forget(); Floors.clear(); Game.asc = 0

# ------------------------------------------------------------------ measuring
func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

func s_mindacts() -> void:
	## Every attack of every boss for itself, at the strength it has on the map. Once with somebody who just stands there, and then with the mind in charge.
	var home := await _setup(); Story.wake(); var only := _arg("boss").split(",", false); var some := _arg("act").split(",", false); var rounds := int(_arg("rounds", "1")); var sum := [0.0, 0.0, 0, 0, 0]; var rows := []; var us := 0; var n := 0; var worst := 0
	for t in Boss.ACTS:
		if not only.is_empty() and not t in only: continue
		var a := Geo.arena(t); var r := {"terms": 1, "legacy": 2, "deepfake": 3}.get(t, 0) as int; if r > 0: Realms.I.ensure(r)
		var c := World.I.stand(a) if not Geo.GUEST.has(t) else home; var of := [0.0, 0.0]; var line := []
		if t == "deepfake": c.y = maxf(c.y + 8.0, -40.0)
		for ph in Boss.ACTS[t].size(): for act in Boss.ACTS[t][ph]:
			if not some.is_empty() and not act in some: continue
			var got := []
			for way in 2:
				var res := {"took": 0.0, "hits": 0}; for k in rounds: seed(11 + k * 7); _seed = k; var one := await _act(t, a, c, ph + 1, act, way == 1); res.took += one.took / rounds; res.hits += one.hits
				got.append(res); of[way] += res.took; sum[way] += res.took; sum[2 + way] += res.hits
				if way == 1: us += B.us; n += B.n; worst = maxi(worst, B.worst_us)
			line.append("%s %d>%d%%" % [act, roundi(got[0].took * 100), roundi(got[1].took * 100)]); rows.append([t + " " + act, got[0].took, got[1].took, got[1].hits]); sum[4] += 1
		print("  %-11s still %4d%%  mind %4d%%  avoids %3d%%   %s" % [t, roundi(of[0] * 100), roundi(of[1] * 100), roundi(100.0 * (1.0 - of[1] / maxf(of[0], 0.01))), "  ".join(line)])
	rows.sort_custom(func(p, q): return p[2] > q[2]); print("  worst: ", rows.slice(0, 30).map(func(q): return "%s %d>%d%% (%d)" % [q[0], q[1] * 100, q[2] * 100, q[3]]))
	print("  all %d attacks: still %d%% of its health (%d hits), mind %d%% (%d hits), avoids %d%%, clean %d" % [sum[4], sum[0] * 100 / sum[4], sum[2], sum[1] * 100 / sum[4], sum[3], 100 * (1.0 - sum[1] / sum[0]), rows.filter(func(q): return q[2] < 0.005).size()])
	var idle_ := rows.filter(func(q): return q[1] < 0.005); var real := rows.filter(func(q): return q[1] >= 0.005); print("  %d never hit who stands still: %s" % [idle_.size(), ", ".join(idle_.map(func(q): return q[0].get_slice(" ", 1) + (" (but it was hit %d%%)" % (q[2] * 100) if q[2] > 0.005 else "")))]); print("  of the other %d it gets through %d unhurt" % [real.size(), real.filter(func(q): return q[2] < 0.005).size()])
	print("  thinking: %.0f us a frame, %d at most" % [us / maxf(n, 1.0), worst]); var ks := Body.tally.keys(); ks.sort_custom(func(a, b): return Body.tally[a] > Body.tally[b]); for k in ks: print("   %4d %s" % [Body.tally[k], k])

var _seed := 0
func _stage(t: String, c: Vector3, ph: int, act: String, mind: bool) -> Boss:
	## A boss in its arena with nothing else to do.
	var deep := t == "deepfake"; fresh(c + Vector3(0, 0, 18), Vector3(4, 0, 6)); if deep: B.global_position = c + Vector3(0, 0, 18); put(c + Vector3(4, 0, 24))
	var b := Enemies.I.spawn("boss:" + t, c + (Vector3(0, 0, -20) if t in Boss.SNAKES else Vector3.ZERO), float(Geo.boss_level(t))); var k := Floors.vigor(float(Geo.boss_level(t)))
	b.maxhp = 1e30; b.hp = 1e30; b.intro = 0.0; b.phase = ph; b.wave = 9; b.act_cd = 1e9; b.trick_t = 1e9; b.eye = B; b.eyed = 1e9; b.answered = 1e9; b.target = B
	if b is Persona:
		b.met = true; b.last_word = true
		if not b.human() and act in Boss.ACTS[t][-1]: b.phase = 3; b.out = true; b._outside()
	B.max_hp = 100.0 * k; B.hp = B.max_hp; B.forgiving = true; B.idle = not mind; await secs(0.6)
	if b is Persona: b.rest_t = 0.0; b.leap.clear()
	b.queue.clear(); b.winding = false; b.hop = 0.0; b.goal = Vector3.ZERO; b.target = B; seed(11 + _seed * 7); Enemies.I.rng.seed = 11 + _seed; B.mind.rng.seed = 7 + _seed; B.took = 0.0; B.hits = 0; b.last_act = act; return b
func _act(t: String, _a: Dictionary, c: Vector3, ph: int, act: String, mind: bool) -> Dictionary:
	var b := await _stage(t, c, ph, act, mind); var len_: float = b.call("_a_" + act); await secs(len_ + 1.6); return {"took": B.took, "hits": B.hits}

func s_mindrules() -> void:
	## Attacks that ask for something, and whether it does that. Three times each, or as often as it takes to tell.
	await _setup(); Story.wake(); var place := func(t: String) -> Vector3: return World.I.stand(Geo.arena(t)) if not Geo.GUEST.has(t) else open_ground()
	var times := func(act: String, f: Callable, often := 3) -> Array:
		var out := []; var t := ""; var ph := 1      # whoever does it these days
		for w in Boss.ACTS: for i in Boss.ACTS[w].size(): if act in Boss.ACTS[w][i]: t = w; ph = i + 1
		if t == "": check("somebody does " + act, false); return out
		for k in often: seed(20 + k); var b := await _stage(t, place.call(t), ph, act, true); seed(30 + k); var n := {"t": 0.0}; var len_: float = b.call("_a_" + act); while n.t < len_ + 0.5: f.call(b, n); await ticks(1); n.t += 1.0 / 60.0
		return out
	var hang := [0, 0]; var see := func(b, _n) -> void:
		if b.over.has(B.pid) and not b.over[B.pid][2].is_finite(): hang[0] += 1; hang[1] += int(B.firing)
	await times.call("bia_argue", see); check("argue: it stops shooting while something hangs over its head (%d of %d frames)" % [hang[1], hang[0]], hang[0] > 30 and hang[1] < hang[0] * 0.7)
	var cross := [0]; see = func(b, n) -> void:
		if b.cross_t > n.get("was", 0.0) + 0.1: n.was = b.cross_t; cross[0] += 1
	await times.call("bia_conga", see, 8); check("conga: it hardly ever shoots at the guests (%d times in 8)" % cross[0], cross[0] <= 5)
	var good := [0, 0]; see = func(b, n) -> void:
		if b.asked == "" and n.get("k", "") != "": good[1] += 1; good[0] += int(n.did >= {"jump": 1, "glide": 5, "freeze": 6}[n.k])
		n.k = b.asked; n.did = b.did.get(B.pid, 0)
	await times.call("bia_jury", see); check("jury: it does as it is told (%d of %d)" % good, good[1] >= 8 and good[0] >= good[1] - 2)
	var caught := [0, 0]; see = func(b, n) -> void:
		var on: bool = b._rig(0).act == 2
		if n.get("on", false) and not on: n.off = n.t; caught[1] += 1
		n.on = on
		if n.has("off") and n.t - n.off > 0.92 and n.t - n.off < 1.46 and Vector2(B.velocity.x, B.velocity.z).length() > 3.5: caught[0] += 1; n.erase("off")
	await times.call("duo_statues", see); check("statues: it stands still when the music stops (caught %d of %d times)" % caught, caught[1] >= 5 and caught[0] <= 1)
	var gap := [99.0, 0]; see = func(b, n) -> void:
		var on: bool = b.ticking.size() > 1 and b.ticking[0] == B.pid
		if n.get("on", false) and not on: gap[0] = minf(gap[0], B.global_position.distance_to(L.global_position)); gap[1] += 1
		n.on = on
	await times.call("nico_hold", see); check("hold this: it carries it away from you (%.0f m, %d times)" % gap, gap[1] >= 3 and gap[0] > 9.0)
	var done := [0, 0]; see = func(b, n) -> void:
		var on: bool = b.pad.size() > 1
		if on: n.q = b.pad[0]
		elif n.get("on", false): done[1] += 1; done[0] += int(B.global_position.distance_to(n.q) < 3.9)
		n.on = on
	await times.call("nico_sign", see); print("  sign here: %d of %d signed" % done)
	done = [0, 3]; see = func(b, n) -> void:
		if b.pulled >= 0.5 and not n.has("x"): n.x = true; done[0] += 1
	await times.call("roxy_plug", see); print("  the plug: pulled %d of %d" % done)
	done = [0, 3]; see = func(b, n) -> void:
		if b.gate_at.is_finite(): n.on = true; n.d = B.global_position.distance_to(b.gate_at)
		elif n.get("on", false): n.on = false; done[0] += int(n.d < 5.5)
	await times.call("bia_door", see); print("  the door: closed %d of %d" % done)
	done = [0, 0]; see = func(b, n) -> void:
		if not b.candles.is_empty(): n.l = b.candles.filter(func(q): return q[1]).size(); n.all = b.candles.size()
		elif n.has("l"): done[0] += n.all - n.l; done[1] += n.all; n.erase("l")
	await times.call("mira_candles", see); print("  candles: %d of %d blown out" % done)

func s_mindaim() -> void:
	var o := await _setup()
	for w in [["spark"], ["nail"], ["buck"], ["pulse"], ["fire"], ["nade"], ["rocket"], ["laser"], ["frost"], ["card"], ["slash"], ["bat"], ["potato"], ["saw"], ["fast2", "pulse"]]:
		arm(0, w, {"spread": 0.0, "delay": 0.2, "rech": 0.25}); var l := []
		for kind in ["still", "walk", "zigzag", "wasp"]:
			fresh(o); B.forgiving = true; var e := foe("thug" if kind != "wasp" else "wasp", o + Vector3(0, 0, -13), kind != "wasp"); e.provoked = true; e.last_hit[1] = World.I.gt; e.maxhp = 1e9; e.hp = 1e9; var hp := e.hp; var side := 1.0; var t := 0.0; order("attack", Vector3.INF, e.eid); await secs(0.7)
			var seen_ := {}; var hit := 0; var all := 0
			for i in 60 * 10:
				t += 1.0 / 60.0; e.last_hit[1] = World.I.gt
				if kind in ["walk", "zigzag"]:
					if fmod(t, 2.4 if kind == "walk" else 0.9) < 1.0 / 60.0: side = -side
					e.vel = Vector3(side * 5.2, 0, 0); e.position += e.vel / 60.0; e.position.y = World.I.height(e.position.x, e.position.z, e.position.y)
				await ticks(1); for p in Combat.I.projs: if p.c.team == 0 and p.depth == 0: seen_[p] = true
				for p in seen_.keys(): if p.dead: all += 1; hit += int(p.did); seen_.erase(p)
			l.append("%s %s" % [kind, "%3d%%" % (100.0 * hit / all) if all > 0 else "%d dmg" % (hp - e.hp)])
		print("  %-14s %s" % ["+".join(w), "   ".join(l)])

func s_mindfights() -> void:
	## Packs of what lives in each region, as strong as they are there, against a teammate with the build it would have. All alone, which it hardly ever is.
	var o := await _setup(); var us := 0; var n := 0; var worst := 0; var all := 0.0; var falls := 0; var aloft := 0; var beats := 0; var woke := 0; var role := _arg("role", "damage")
	for lv in [0, 2, 5, 8]:
		for t in [["thug", "thug", "gnome"], ["wolf", "wolf", "wolf"], ["raider", "scorp"], ["wasp", "wasp", "treant"], ["roomba", "roomba", "thug", "drone"], ["zombie", "zombie", "zombie", "skel"], ["monk", "koi"], ["imp", "imp", "rock"], ["thug!", "gnome"]]:
			fresh(o); var kit := MateKit.make(lv, role, 5 + beats); B.wear(kit); B.powers = MateKit.arm(kit); B.hp = B.max_hp; var l := []; var level: float = lv * 0.85 + 0.2; var i := 0; put(L.global_position)
			for q in t: var e := Enemies.I.spawn(q.trim_suffix("!"), ground(o + Vector3(i * 4 - 6, 0, -24)), level, EnemyDB.elite(Enemies.I.rng, 1) if q.ends_with("!") else -1); i += 1; e.last_hit[1] = World.I.gt; e.provoked = true; e.camp = 1; l.append(e.eid)
			var first_ := ""; var quiet := foe("thug", o + Vector3(0, 0, -46), true); quiet.camp = 2; var s := 0.0
			while s < 90.0 and not B.down and l.any(func(k): return Enemies.I.by_id.has(k)):
				for u in 15:
					await ticks(2); if is_instance_valid(quiet) and quiet.credit.has(B.pid) and first_ == "": var ti := B.mind.tgt; var eye := B.global_position + Vector3.UP * 1.37; first_ = "stray at %.1f s: after %s, %.1f deg from the aim, %.0f m away, aimed at %.0f m, target %s hit %s" % [s, "IT" if ti == quiet else (ti.type if ti else "nobody"), rad_to_deg((quiet.center() - eye).angle_to(B.mind._dir)), quiet.center().distance_to(eye), ti.position.distance_to(eye) if ti else 0.0, quiet.target, quiet.last_hit]
				s += 0.5
			var won := not B.down; falls += int(not won); beats += 1; all += B.took; us += B.us; n += B.n; aloft += B.air; worst = maxi(worst, B.worst_us); woke += int(first_ != "")
			print("  level %d %-34s %s in %4.1f s, lost %3d%% of its health, %d dashes, %s" % [lv, "+".join(t), "won " if won else "FELL", s, B.took * 100, B.dashed, kit.get("theme", "")])
			if first_ != "": print("      ", first_)
			if "--diag" in OS.get_cmdline_user_args(): var by := B.pains.keys(); by.sort_custom(func(a, b): return B.pains[a] > B.pains[b]); print("      ", ", ".join(by.slice(0, 6).map(func(k): return "%s %d%%" % [k, B.pains[k] * 100])), " | ", ", ".join(B.does.keys().map(func(k): return "%s %.0f" % [k, B.does[k] / 60.0])), " | hands ", kit.powers.map(func(p): return "/".join(p.slots.filter(func(x): return x != ""))), " left ", l.filter(func(k): return Enemies.I.by_id.has(k)).map(func(k): return "%s %d%%" % [Enemies.I.by_id[k].type, Enemies.I.by_id[k].hpf * 100]))
	print("  %d fights, %d lost, %d%% of its health each, camps woken by mistake: %d" % [beats, falls, 100 * all / beats, woke]); print("  thinking: %.0f us a frame, %d at most. In the air %d%% of the time" % [us / maxf(n, 1.0), worst, 100 * aloft / maxi(n, 1)])
	print("  left the ground: ", Body.ups); if "--diag" in OS.get_cmdline_user_args(): var ks := Body.tally.keys(); ks.sort_custom(func(a, b): return Body.tally[a] > Body.tally[b]); for k in ks.slice(0, 25): print("  %3d  %s" % [Body.tally[k], k])

func _dances(o: Vector3) -> void:
	print(" when it dances"); var id := Emote.LIST.find_custom(func(q): return q[0] == "robot"); var start := func() -> void: B.rig.act = id; B.rig.act_t = 0.0
	fresh(o); await secs(1.5); await until(func(): return B.velocity.length() < 0.2, 6.0); start.call(); var p := B.global_position; await secs(6.0); check("it stays where it is (%.2f m) and goes on" % B.global_position.distance_to(p), B.global_position.distance_to(p) < 0.4 and B.rig.act == id)
	var e := foe("thug", B.global_position + Vector3(0, 0, -12), true); e.provoked = true; e.target = L; e.last_hit[1] = World.I.gt; check("  until there is something to fight", await until(func(): return B.mind.tgt == e and B.mind.why != "dance", 1.0))
	fresh(o); await secs(1.0); start.call(); await secs(1.0); Combat.I.telegraph(B.global_position, 3.0, 1.2, 20.0, 0, Combat.I.hostile_ctx(null, 1.0)); check("  or a mark under its feet", await until(func(): return B.mind.why.contains("dodge"), 1.0))
	fresh(o); await secs(1.0); start.call(); await secs(1.0); friend(ground(o + Vector3(8, 0, 8)), true); check("  or somebody goes down", await until(func(): return B.mind.why.begins_with("pick up"), 2.0))
	fresh(o); await secs(1.0); start.call(); await secs(1.0); order("goto", ground(o + Vector3(12, 0, 0))); check("  or somebody wants something", await until(func(): return B.mind.why == "go there", 1.0)); B.rig.act = -1

func _gifts(o: Vector3) -> void:
	print(" hands that do not shoot"); fresh(o); arm(0, ["heal"]); arm(1, ["spark"]); await secs(1.0); check("one that mends rests while nobody is hurt", not B.mind._hands[0].is_empty() and B.powers[0].mana >= B.powers[0].pot.mana - 0.5)
	put(ground(o + Vector3(14, 0, 4))); L.hp = L.max_hp * 0.3; var casts := 0; var was: float = B.powers[0].mana; var far := INF; var t := 0.0; var gap := INF; var last := -99.0
	while t < 14.0:
		L.hp = L.max_hp * 0.3; await ticks(1); t += 1.0 / 60.0; var now: float = B.powers[0].mana; if now < was - 5.0: casts += 1; far = minf(far, B.global_position.distance_to(L.global_position)); gap = minf(gap, t - last); last = t
		was = now
	L.hp = L.max_hp; check("it goes to whoever is hurt and mends them (%d times, from %.1f m)" % [casts, far], casts >= 1 and far < 4.5); check("  and not on top of what is there already (%.1f s apart)" % gap, casts < 2 or gap > 5.5)
	fresh(o); arm(0, ["cryo"]); arm(1, ["spark"]); var l := range(4).map(func(i): return foe("thug", B.global_position + Vector3(i - 1.5, 0, -3.5), true)); for e in l: e.provoked = true; e.target = L; e.last_hit[1] = World.I.gt
	casts = 0; var other := 0; was = B.powers[0].mana; var w2: float = B.powers[1].mana; t = 0.0
	while t < 9.0: await ticks(1); t += 1.0 / 60.0; casts += int(B.powers[0].mana < was - 5.0); other += int(B.powers[1].mana < w2 - 1.0); was = B.powers[0].mana; w2 = B.powers[1].mana; for e in l: e.last_hit[1] = World.I.gt
	check("it freezes them now and then, not for good (%d times in 9 s)" % casts, casts >= 1 and casts <= 3); check("  and shoots with the other hand meanwhile (%d)" % other, other > 5)
	fresh(o); arm(0, ["spark"], {"spread": 0.0, "delay": 0.2, "rech": 0.2}); arm(1, []); var b := Enemies.I.spawn("boss:hoa", o + Vector3(0, 0, -20), 0.0); b.intro = 0.0; await secs(0.6); B.level = 99; order("boss", b.position, b.eid); await secs(0.8); var on: bool = B.mind.tgt == b and B.orders.k == "boss"; b.take(b.hp * 3.0 + 1e6, 0, Vector3.ZERO, 1); await secs(1.0); check("boss: everything at the one that is here", on and B.mind.tgt == b and b.phase == 2); b.take(b.hp * 3.0 + 1e6, 0, Vector3.ZERO, 1); await secs(0.5); check("  and it is not over while she only steps out of what she wished for", b.out and B.orders.k == "boss" and not B.heard("done_boss"))
	for i in 20: if is_instance_valid(b) and not b.dead and b.bow_t < 0.0: b.rest_t = 0.0; await secs(0.1); b.take(b.hp * 3.0 + 1e6, 0, Vector3.ZERO, 1)
	check("  it says so when it is", await until(func(): return B.heard("done_boss"), 14.0)); fresh(o)

func s_mindguns() -> void:
	## Every build of MateKit against one monster that walks to and fro: what it does in 20 s, next to what the same powers do on paper.
	var o := await _setup()
	for lv in [0, 5]:
		for role in ["damage", "guard", "support"]:
			for sd in 8 if role == "damage" else 3:
				var l := []; var kit := MateKit.make(lv, role, sd * 3 + 5)
				for at in [12.0, 22.0]:
					fresh(o); B.wear(kit); B.powers = MateKit.arm(kit); B.hp = B.max_hp; B.forgiving = true; var e := foe("thug", o + Vector3(0, 0, -at), true, 1e7); e.provoked = true; order("attack", Vector3.INF, e.eid); await secs(0.7); var hp := e.hp; var side := 1.0; var t := 0.0
					var seen_ := {}; var hit := 0; var all := 0
					while t < 20.0:
						t += 1.0 / 60.0; e.last_hit[1] = World.I.gt; if fmod(t, 2.4) < 1.0 / 60.0: side = -side
						e.vel = Vector3(side * 4.0, 0, 0); e.position += e.vel / 60.0; e.position.y = World.I.height(e.position.x, e.position.z, e.position.y); await ticks(1)
						for p in Combat.I.projs: if p.c.team == 0 and p.depth == 0: seen_[p] = true
						for p in seen_.keys(): if p.dead: all += 1; hit += int(p.did); seen_.erase(p)
					l.append("from %2.0f m %5.1f a second, %3d%% of %3d hit" % [at, (hp - e.hp) / 20.0, 100.0 * hit / maxi(all, 1), all])
				print("  level %d %-8s %-13s %s   on paper %.0f   %s %s" % [lv, role, kit.get("theme", ""), "   ".join(l), B.powers.reduce(func(n, p): return n + p.sustained().dmg, 0.0), kit.powers.map(func(p): return "/".join(p.slots.filter(func(x): return x != ""))), B.powers.map(func(p): return "sp %.0f r %.0f/%.0f" % [rad_to_deg(p.pot.get("spread", 0.0)) if false else p.pot.get("spread", 0.0), p.pot.regen, p.pot.mana])])
