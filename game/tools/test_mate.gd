extends "res://tools/test_play.gd"
## The AI teammate, checked in the running world: its body, its shots, its wounds and what it does to a run.
##   node tools/play.js --play=test_mate mate_basics
var M: Mate

func is_so(n: String, ok: bool, saw = null) -> void: check(n if ok or saw == null else "%s   %s" % [n, saw], ok)

func mate(role := "auto") -> Mate:
	Mates.I.clear(); Mates.I.rest = 0.0; Mates.I.call_in(role); M = Mates.I.list[0]; return M

func s_mate_basics() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); calm()
	is_so("it can be called", Mates.I.can_call() == ""); mate(); await wait(0.5)
	is_so("it stands beside you", M.global_position.distance_to(P.global_position) < 6.0 and M.is_on_floor(), M.global_position - P.global_position)
	is_so("and there is only one of them", Mates.I.can_call() != "" and Game.players().size() == 1 and Game.crew().size() == 2)
	P.global_position += Vector3(12, 0.3, 0); await wait(3.0)
	is_so("it follows you", M.global_position.distance_to(P.global_position) < 7.0, M.global_position.distance_to(P.global_position))
	var e := still("thug", o + Vector3(0, 0, -14)); var had: float = Game.stats.dmg; await wait(3.0)
	is_so("it shoots a monster, and the damage is not yours", e.hp < e.maxhp and Game.stats.dmg == had and Combat.I.hits.is_empty() and Game.combo == 0, [e.hp, e.maxhp])
	Mates.I.dismiss(M); await wait(0.2); is_so("it leaves, and out of a fight it does not come right back", Mates.I.list.is_empty() and Mates.here.is_empty() and Mates.I.can_call() != ""); Mates.I.rest = 0.0; is_so("but later it does", Mates.I.can_call() == "")
# ------------------------------------------------------------------ the body
func _alone(at: Vector3) -> void:
	## Both of them side by side, steered by hand. Straight legs, for whatever MateLegs makes of it is not the question here.
	M.bot = {"go": Vector3.INF}; put(at + Vector3(3, 0.3, 0)); P.global_position = at + Vector3(0, 0.3, 0); P.velocity = Vector3.ZERO; M.iframe = 0.0; P.yaw = 0.0; M.yaw = 0.0
func bare() -> void: M.kit.stats = {}; M.kit.max_hp = 100.0; M.perks = []; M.powers = []; M.recompute(); M.hp = M.max_hp
class Straight extends MateLegs:
	func step(m: Mate, go: Vector3, _near: float, run: bool, _dt: float) -> Dictionary: var o := go - m.global_position; return {"wish": Vector3(o.x, o.y if m.dive else 0.0, o.z).normalized(), "jump": false, "dash": false, "run": run, "lost": false}
func put(p: Vector3) -> void: M.put(p); M.legs = Straight.new()
func keys(l: Array) -> void: P.bot = {"x": 1}; for k in l: P.bot[Game.KEYS[k][0]] = true

func s_mate_body() -> void:
	## Whatever a player's feet can do, its feet do by the same numbers.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); mate(); bare(); _alone(o); await wait(0.5)
	var far := Vector3(0, 0, -400)
	for q in [["walks", false, 1.2], ["sprints", true, 2.6]]:
		_alone(o); await ticks(20); var a := P.global_position; var b := M.global_position; P.run = q[1]; P.run_t = 0.6 if q[1] else 0.0; keys(["fwd"] + (["dash"] if q[1] else [])); if q[1]: P.dash_t = 0.0
		M.bot = {"go": b + far, "run": q[1], "look": b + far}; await wait(q[2]); var u := a.distance_to(P.global_position); var v := b.distance_to(M.global_position)
		is_so("it %s as fast as you" % q[0], absf(u - v) < u * 0.06, [u, v]); keys([]); M.bot = {"go": Vector3.INF}; await wait(0.8)
	_alone(o); await ticks(30); var top := [0.0, 0.0]; var y := [P.global_position.y, M.global_position.y]; P.jbuf = 0.14; keys(["jump"]); M.bot = {"go": Vector3.INF, "jump": true}; await ticks(1); M.bot = {"go": Vector3.INF}
	for i in 26: await ticks(1); top = [maxf(top[0], P.global_position.y - y[0]), maxf(top[1], M.global_position.y - y[1])]
	P.jbuf = 0.14; M.jbuf = 0.14; for i in 70: await ticks(1); top = [maxf(top[0], P.global_position.y - y[0]), maxf(top[1], M.global_position.y - y[1])]
	keys([]); is_so("it jumps twice, and as high", absf(top[0] - top[1]) < 0.25 and top[0] > 3.5, top)
	_alone(o); await ticks(30); var a := P.global_position; var b := M.global_position; P.dashes = 2.0; P._dash(); M.dashes = 2.0; M.dash(Vector3(0, 0, 1)); var safe := not M.can_be_hit(); M.hurt(50.0, 0, Vector3.ZERO, null); var hp := M.hp == M.max_hp; await wait(0.6)
	is_so("its dash goes as far", absf(a.distance_to(P.global_position) - b.distance_to(M.global_position)) < 0.6, [a.distance_to(P.global_position), b.distance_to(M.global_position)]); is_so("nothing touches it meanwhile, and it costs a charge", safe and hp and M.dashes < 1.5, [safe, hp, M.dashes])
	# in the water
	var w := Vector3.INF
	for i in 4000: var x := randf_range(-900, 900); var z := randf_range(-900, 900); if World.I.swims(x, z, 0.0, 3.0) and World.I.swims(x, z - 12.0, 0.0, 3.0) and not Geo.deep(x, z): w = Vector3(x, 0.5, z); break
	is_so("there is a lake", w.is_finite()); put(w); P.global_position = w + Vector3(3, 0, 0); await wait(2.0); is_so("it floats", M.swim and absf(M.global_position.y - P.global_position.y) < 0.3, [M.swim, M.global_position.y, P.global_position.y])
	a = P.global_position; b = M.global_position; P.yaw = 0.0; keys(["fwd"]); M.bot = {"go": b + far}; await wait(1.0); is_so("and swims as fast", absf(a.distance_to(P.global_position) - b.distance_to(M.global_position)) < 0.6 and M.swim, [a.distance_to(P.global_position), b.distance_to(M.global_position)]); M.bot = {"go": Vector3.INF}; keys([])
	Realms.I.ensure(3); var deep := Realms.entry(3); put(deep); P.global_position = deep + Vector3(2, 0, 0); await wait(0.8); b = M.global_position; M.bot = {"go": b + Vector3(0, 30, -30)}; await wait(1.0)
	is_so("it dives where it is told", M.dive and M.global_position.y > b.y + 3.0 and M.global_position.z < b.z - 3.0, [M.dive, M.global_position - b]); M.bot = {"go": Vector3.INF}
	# out of the world
	put(o + Vector3(0, -40, 0)); await ticks(3); is_so("it does not fall out of the world", M.global_position.y > World.I.height(o.x, o.z) - 1.0, M.global_position.y)
	var out := Vector3(Geo.REALMS[3].c.x, 0, Geo.REALMS[3].c.y).normalized() * -1.0; put(out * 1185.0 + Vector3.UP * 60.0); M.bot = {"go": out * 4000.0, "run": true}; await wait(3.0); is_so("nor leaves it", Vector2(M.global_position.x, M.global_position.z).length() < Player.EDGE + 1.0, M.global_position); M.bot = {"go": Vector3.INF}
	for r in [1, 2]: Realms.I.ensure(r); P.global_position = Realms.entry(r); await wait(0.3); M.catch_up(); await wait(1.0); is_so("it comes along to hidden place %d and stands there" % r, Geo.where(M.global_position) == r and M.is_on_floor(), [Geo.where(M.global_position), M.global_position - P.global_position])
	go(o.x, o.z); M.legs = MateLegs.new(); M.bot = {}; M.put(o + Vector3(0, 0.3, 0)); await wait(0.5); go(o.x + 300.0, o.z); await wait(4.0); is_so("left behind, it turns up beside you", M.global_position.distance_to(P.global_position) < 12.0, M.global_position.distance_to(P.global_position))
# ------------------------------------------------------------------ its shots
func _armed(slots: Array) -> void:
	bare(); var p := Mods.starter_potential(Mods.LATENT).duplicate(); p.merge({"mana": 600.0, "regen": 200.0, "cap": 10}, true); M.powers = [Power.new(p, slots)]; M.recompute()
func _cast1(slots: Array, at: Vector3, secs := 0.8) -> void:
	## One cast of its, straight at something.
	_armed(slots); M.aim = at; M.yaw = atan2(M.global_position.x - at.x, M.global_position.z - at.z); M.pitch = 0.0; M.bot = {"go": Vector3.INF, "look": at, "fire": [true, false]}; await ticks(3); M.bot = {"go": Vector3.INF, "look": at}; await wait(secs)

func s_mate_shots() -> void:
	## What it casts is its own: nothing of it may reach the player who happens to run it.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); mate(); bare(); _alone(o); Game.run["mate"] = true
	var e := still("thug", o + Vector3(3, 0, -7)); await wait(0.3)
	var from: float = Game.stats.dmg; Game.perks = ["spf", "vamp", "crit", "allin", "chem"]; Game.recompute(); Game.combo = 0; P.max_hp = 5000.0; P.hp = 3000.0; var at := P.global_position
	await _cast1(["spark"], e.center()); is_so("it hits", e.hp < e.maxhp, e.maxhp - e.hp); var plain := e.maxhp - e.hp
	is_so("your perks do nothing for it", plain < 30.0, plain); is_so("and it does nothing for you", P.hp == 3000.0 and Game.combo == 0 and Game.stats.dmg == from and e.credit.keys() == [M.pid], [P.hp, Game.combo, Game.stats.dmg, e.credit])
	for k in ["swing", "lunge", "slam", "whirl"]:
		var id: String = Mods.order.filter(func(i): return Mods.db[i].get("kind", "") == k and not Mods.db[i].get("hidden", false))[0]; e.position = M.global_position + Vector3(0, 0, -2.2); e.hp = e.maxhp; P.dash_t = 0.0; P.brace_t = 0.0; P.stamps = 0; P.jar = Vector3.ZERO; var was := M.global_position; at = P.global_position
		await _cast1([id], e.center(), 1.0); is_so("its %s (%s) hits, and your body stays out of it" % [k, id], e.hp < e.maxhp and P.global_position.distance_to(at) < 0.3 and P.brace_t == 0.0 and P.dash_t == 0.0, [e.maxhp - e.hp, P.global_position - at, P.brace_t])
		put(was); await wait(0.2)
	e.position = o + Vector3(3, 0, -12); P.global_position = o + Vector3(-14, 0.3, 0); await wait(0.2); at = P.global_position
	for id in ["blink", "lift", "tele", "grapple"]:
		if Mods.get_mod(id).is_empty(): continue
		put(o + Vector3(3, 0.3, 0)); await wait(0.3); var was := M.global_position; await _cast1([id], e.center(), 0.4 if id != "tele" else 1.0); is_so("%s moves it and not you" % id, M.global_position.distance_to(was) > 1.0 and P.global_position.distance_to(at) < 0.3, [M.global_position - was, P.global_position - at])
	put(o + Vector3(3, 0.3, 0)); await wait(1.0); P.hp = 3000.0; Combat.I.clear(); Combat.I.add_zone("heal", P.global_position, 5.0, 2.0, 10.0, 0, M._ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true)); await wait(1.0); is_so("but its healing is for everybody who stands in it", P.hp > 3000.0, P.hp); Combat.I.clear()
	# every module once: none may touch the player, their purse or their books
	P.global_position = o + Vector3(-40, 0.5, 0); P.global_position.y = World.I.height(P.global_position.x, P.global_position.z) + 0.3; await wait(0.5); Game.perks = []; Game.recompute(); P.max_hp = 5000.0; P.hp = 3000.0; P.bot = {"x": 1}; var bad := []; var n := 0; Game.gold = 500; var grown := Game.grown.duplicate(); var kills: int = Game.stats.kills
	for id in Mods.order:
		var m: Dictionary = Mods.db[id]; if m.get("hidden", false) or m.type == Mods.T.PASSIVE: continue
		n += 1; if not is_instance_valid(e) or e.dead: e = still("thug", o + Vector3(3, 0, -7))
		e.position = o + Vector3(3, 0, -7); e.hp = e.maxhp; put(o + Vector3(3, 0.3, 0)); at = P.global_position; P.velocity = Vector3.ZERO; var mana: Array = Game.powers.map(func(p): return p.mana); _armed([id, "spark"] if not Mods.is_shot(m) else [id, "spark"])
		var t := Power.new(M.powers[0].pot, M.powers[0].slots).cast(); if t.is_empty(): continue
		M.aim = e.center(); M.send([0, t, M.center() + Vector3(0, 0.4, -0.6), Vector3(0, 0, -1), 7, 1.0, 1.0, 1.0, 0.0, 0.0]); await ticks(12)
		var saw := []
		if P.global_position.distance_to(at) > 0.2: saw.append("moved")
		if P.hp != 3000.0: saw.append("hp")
		if P.veil_t + P.leave_t + P.bottle_t + P.dash_t + P.brace_t + P.iframe > 0.0 or P.launched: saw.append("mood")
		if Game.combo != 0 or Game.stats.dmg != from or Game.grown != grown or not Combat.I.hits.is_empty() or Game.stats.kills != kills or Game.gold != 500: saw.append("books")
		if not saw.is_empty(): bad.append([id, saw]); P.hp = 3000.0; Game.combo = 0; P.veil_t = 0.0; P.leave_t = 0.0; P.bottle_t = 0.0; P.dash_t = 0.0; P.brace_t = 0.0; P.iframe = 0.0; P.launched = false; from = Game.stats.dmg; grown = Game.grown.duplicate(); P.global_position = at
		Combat.I.clear(); Combat.I.hits.clear(); if Weather.I.here != "clear": Weather.I.set_all("clear"); Weather.I.falling.clear()      # one of them calls a storm, and that is for everybody
	is_so("%d modules in its hands leave you alone" % n, bad.is_empty(), bad)

# ------------------------------------------------------------------ its wounds
func s_mate_hurt() -> void:
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); mate(); bare(); _alone(o); await wait(0.4)
	var fresh := func() -> void: M.hp = M.max_hp; M.down = false; M.iframe = 0.0; M.grace = 0.0; M.shaken = 0.0; M.burn = 0.0; M.tox = 0.0; M.chill = 0.0; M.velocity = Vector3.ZERO; P.hp = 5000.0; P.iframe = 0.0; P.grace = 0.0; P.shaken = 0.0; P.burn = 0.0; P.tox = 0.0
	var lost := func() -> float: return M.max_hp - M.hp
	P.global_position = o + Vector3(-9, 0.3, 0); await wait(0.2); var e := still("thug", o + Vector3(3, 0, -10), ["spark"]); var c := func() -> Dictionary: return Combat.I.hostile_ctx(e, 1.0, 1.0)
	fresh.call(); Combat.I.cast(c.call(), tree(["spark"]), M.center() + Vector3(0, 0, -6), Vector3(0, 0, 1)); await wait(0.6); is_so("a monster's shot hurts it and stops there", lost.call() > 0.0 and P.hp == 5000.0 and Combat.I.projs.is_empty(), [lost.call(), P.hp, Combat.I.projs.size()])
	fresh.call(); Combat.I.cast(c.call(), tree(["zap"]), M.center() + Vector3(0, 0, -6), Vector3(0, 0, 1)); await wait(0.1); is_so("so does what hits at once", lost.call() > 0.0, lost.call())
	fresh.call(); Combat.I.telegraph(M.global_position, 3.0, 0.2, 20.0, 0, c.call()); await wait(0.5); is_so("a mark on the ground", lost.call() > 5.0 and P.hp == 5000.0, lost.call())
	fresh.call(); Combat.I.line(M.global_position + Vector3(0, 0, -5), Vector3(0, 0, 1), 12.0, 2.0, 0.2, 20.0, 0, c.call()); await wait(0.5); is_so("a red lane", lost.call() == 20.0, lost.call())
	fresh.call(); Combat.I.ring(M.global_position + Vector3(0, 0, -4), 9.0, 14.0, 12.0, 0, c.call()); await wait(0.8); is_so("a shock ring", lost.call() == 12.0, lost.call())
	put(o + Vector3(3, 0.3, 0)); await wait(0.4); fresh.call(); Combat.I.add_zone("fire", M.global_position, 2.0, 1.5, 20.0, 0, c.call()); await wait(1.0); is_so("and burning ground", lost.call() > 5.0, lost.call()); Combat.I.clear()
	fresh.call(); Barrage.of(e, {"f": "ring", "at": M.center() + Vector3(0, 0, -5), "u": Vector3(0, 0, 1), "n": 12, "s": 9.0, "life": 2.0, "dmg": 12.0}); await wait(1.2); is_so("a volley", lost.call() > 0.0, lost.call()); Barrage.I.wipe()
	fresh.call(); Net.send_to(M.pid, "bump", [15.0, Vector3(9, 5, 0), e.eid]); await ticks(2); is_so("being run over hurts and shoves it", lost.call() == 15.0 and M.velocity.x > 4.0, [lost.call(), M.velocity])
	fresh.call(); Combat.I.explode(M.center(), 4.0, 20.0, 0, c.call(), 12.0); is_so("a blast", lost.call() > 10.0, lost.call()); fresh.call()
	# the same rules as for you
	fresh.call(); M.hurt(1e6, 0, Vector3.ZERO, e); is_so("one blow never takes more than %d%%" % roundi(Player.MOST * 100), is_equal_approx(lost.call(), M.max_hp * Player.MOST), lost.call()); var left := M.hp; M.grace = 0.0; M.hurt(20.0, 0, Vector3.ZERO, e); is_so("and then it has a moment to breathe", M.hp == left, [left, M.hp])
	fresh.call(); P.max_hp = 100.0; P.hp = 100.0; for q in [[14.0, 0], [9.0, 1], [22.0, 0], [5.0, 8]]: M.hurt(q[0], q[1], Vector3.ZERO, e); P.hurt(q[0], q[1], Vector3.ZERO, e)
	is_so("a volley costs it what it costs you", is_equal_approx(100.0 - P.hp, lost.call()) and M.burn == P.burn and M.tox == P.tox, [100.0 - P.hp, lost.call(), M.burn, P.burn]); P.max_hp = 5000.0
	fresh.call(); M.dashes = 2.0; M.dash(Vector3.RIGHT); Combat.I.telegraph(M.global_position, 8.0, 0.05, 20.0, 0, c.call()); await wait(0.15); is_so("it dodges with a dash", lost.call() == 0.0, lost.call()); await wait(0.5)
	fresh.call(); put(o + Vector3(3, 0.3, 0)); M.iframe = 0.0; Weather.I._on_event(1, ["rock", M.global_position, 0, 0.0, -1]); await wait(1.7); is_so("what falls from the sky", lost.call() > 5.0, lost.call())
	# monsters go for it
	fresh.call(); Enemies.I._remove(e); P.global_position = o + Vector3(-40, 0.3, 0); P.global_position.y = World.I.height(P.global_position.x, P.global_position.z) + 0.3; e = Enemies.I.spawn("thug", o + Vector3(3, 0.2, -12), 1.0, -1, ["claw"]); for i in 20: await wait(0.5); if lost.call() > 0.0 or M.down: break
	is_so("a monster picks the nearest of you, which is it, and hits", e.target == M and (lost.call() > 0.0 or M.down), [e.target, lost.call()])
	calm(); fresh.call(); var b := Enemies.I.spawn("boss:hoa", o + Vector3(3, 0, -20), 0) as Boss; b.intro = 0.0; b.act_cd = 999.0; b.trick_t = 999.0; put(o + Vector3(3, 0.3, 0)); await wait(0.6); is_so("so does a boss", b.target == M, b.target)
	fresh.call(); b.mode = "charge"; b.on_act("mode", ["charge"]); b.ram_t = 0.3; b.rammed = {}; var was := M.global_position + Vector3(0, 0, -6); b.position = M.global_position + Vector3(0, 0, 3); b._contact(0.016, was); is_so("and its charge runs it over, once", lost.call() > 0.0 and b.rammed.has(M.pid) and P.hp == 5000.0, [lost.call(), b.rammed]); calm()
