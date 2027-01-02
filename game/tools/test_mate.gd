extends "res://tools/test_play.gd"
## The AI teammate, checked in the running world: its body, its shots, its wounds and what it does to a run.
##   node tools/play.js --play=test_mate mate_basics
var M: Mate

func is_so(n: String, ok: bool, saw = null) -> void: check(n if ok or saw == null else "%s   %s" % [n, saw], ok)

func mate(role := "auto") -> Mate:
	Mates.I.clear(); Mates.I.rest = 0.0; Mates.I.call_in(role); Mates.I.hurry(); M = Mates.I.list[0]; return M

func s_mate_basics() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); calm()
	is_so("it can be called", Mates.I.can_call() == ""); Mates.I.call_in(); is_so("it is on its way, and nobody else is", Mates.I.can_call() != "" and not Mates.I.coming.is_empty() and Mates.I.list.is_empty()); for i in 40: if Mates.I.list.is_empty(): await wait(0.1)
	M = Mates.I.list[0]; _armed(["spark"]); await wait(0.5); for i in 30: if not M.is_on_floor(): await wait(0.1)      # it comes down from above
	is_so("it stands beside you", M.global_position.distance_to(P.global_position) < 9.0 and M.is_on_floor(), M.global_position - P.global_position)
	is_so("and there is only one of them", Mates.I.can_call() != "" and Game.players().size() == 1 and Game.crew().size() == 2)
	P.global_position += Vector3(12, 0.3, 0); await wait(3.0)
	is_so("it follows you", M.global_position.distance_to(P.global_position) < 7.0, M.global_position.distance_to(P.global_position))
	var e := still("thug", o + Vector3(0, 0, -14)); var had: float = Game.stats.dmg; Mates.I.order(M, "attack", e.center(), e.eid); await wait(4.0)
	is_so("it shoots a monster, and the damage is not yours", e.hp < e.maxhp and Game.stats.dmg == had and Combat.I.hits.is_empty() and Game.combo == 0, [e.hp, e.maxhp])
	Mates.I.dismiss(M); await wait(0.2); is_so("it leaves, and out of a fight it does not come right back", Mates.I.list.is_empty() and Mates.here.is_empty() and Mates.I.can_call() != ""); Mates.I.rest = 0.0; is_so("but later it does", Mates.I.can_call() == "")
# ------------------------------------------------------------------ the body
func _alone(at: Vector3) -> void:
	## Both of them side by side, steered by hand. Straight legs, for whatever MateLegs makes of it is not the question here.
	M.bot = {"go": Vector3.INF}; put(at + Vector3(3, 0.3, 0)); P.global_position = at + Vector3(0, 0.3, 0); P.velocity = Vector3.ZERO; M.iframe = 0.0; P.yaw = 0.0; M.yaw = 0.0
func bare() -> void: M.kit.stats = {}; M.kit.max_hp = 100.0; M.perks = []; M.powers = []; M.recompute(); M.hp = M.max_hp; M.cans = 0.0      # and nothing to drink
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
	var ctx := M._ctx([0, [], Vector3.ZERO, Vector3.ZERO, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true); Mates.I.hits.clear(); Combat.I.raw_damage(e, 0.1, 0, Vector3.ZERO, e.center(), ctx)
	is_so("even a tiny hit without a weapon is credited to it", Mates.I.hits.get(M.pid, []).size() == 1 and Combat.I.hits.is_empty()); Mates.I.hits.clear()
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
	# Team Lead makes monsters go for a human who has it, and never for one of these
	calm(); fresh.call(); e = still("thug", o + Vector3(0, 0, -12), ["spark"]); var near := func(mine: float, its: float) -> Node3D: P.global_position = e.global_position + Vector3(0, 0, mine); M.global_position = e.global_position + Vector3(0, 0, its); e.target = null; e._retarget(); return e.target
	var had: Array = Game.perks.duplicate(); var armor := M.stat("armor"); M.perks = ["lead"]; M.recompute(); is_so("with Team Lead it does not draw monsters away from you", near.call(8.0, 11.0) == P and near.call(11.0, 8.0) == M and is_equal_approx(M.stat("armor") - armor, 0.25), [near.call(8.0, 11.0), near.call(11.0, 8.0), M.stat("armor") - armor])
	Game.perks = ["lead"]; var you = near.call(11.0, 8.0); Game.perks = had; is_so("but you still draw them away from it", you == P, you); M.perks = []; M.recompute(); put(o + Vector3(3, 0.3, 0)); P.global_position = o + Vector3(-9, 0.3, 0)
	calm(); fresh.call(); var b := Enemies.I.spawn("boss:hoa", o + Vector3(3, 0, -20), 0) as Boss; b.intro = 0.0; b.act_cd = 999.0; b.trick_t = 999.0; put(o + Vector3(3, 0.3, 0)); await wait(0.6); is_so("so does a boss", b.target == M, b.target)
	fresh.call(); b.mode = "charge"; b.on_act("mode", ["charge"]); b.ram_t = 0.3; b.rammed = {}; var was := M.global_position + Vector3(0, 0, -6); b.position = M.global_position + Vector3(0, 0, 3); b._contact(0.016, was); is_so("and its charge runs it over, once", lost.call() > 0.0 and b.rammed.has(M.pid) and P.hp == 5000.0, [lost.call(), b.rammed]); calm()

# ------------------------------------------------------------------ what it does to a run
func s_mate_run() -> void:
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); Game.run = Board.begin(0); Game.stats.time = 200.0
	is_so("nothing is noted before there is one", not Game.run.has("mate") and not Board.shared().has("mate") and not Game._state(true).has("mates"))
	mate(); is_so("a run with one does not count for the Pawaboard", Board.shared().get("mate", false)); bare(); _alone(o); await wait(0.3)
	# monsters
	Mates.weight = 0.5; var e := Enemies.I.spawn("thug", o + Vector3(0, 0, -30), 2.0); var both := e.maxhp; Mates.weight = 0.0; var f := Enemies.I.spawn("thug", o + Vector3(0, 0, -30), 2.0); is_so("a monster is tougher by its weight, and pays for one human", is_equal_approx(both / f.maxhp, 1.3) and e.party == 1 and e.aid == 0.5 and f.aid == 0.0, [both / f.maxhp, e.party, e.aid]); Mates.weight = 0.5
	var ids := Enemies.I.participants(e); is_so("and only humans get loot", ids == [Net.my_id], ids); var had: int = Game.stats.kills; e.take(1e12, 0, Vector3.ZERO, M.pid); await ticks(2); is_so("its kills are not yours", not is_instance_valid(e) and Game.stats.kills == had and M.kills == 1, [Game.stats.kills, had, M.kills]); calm(); Game.drops.clear()
	calm(); var b := Enemies.I.spawn("boss:hoa", o + Vector3(0, 0, -30), 2.0) as Boss; var alone := b.maxhp / (1.0 + b.aid); is_so("a boss has a weight of its own", is_equal_approx(b.aid, Mates.boss_weight) and b.party == 1, [b.aid, b.party])
	b.arena = o; b._crew(); is_so("and keeps it in the fight", is_equal_approx(b.aid, Mates.boss_weight) and is_equal_approx(b.maxhp, alone * (1.0 + Mates.boss_weight)), [b.aid, b.maxhp / alone]); calm(); Game.boss = null; await wait(0.2)
	# you help it
	M.iframe = 0.0; M.fall(); is_so("it goes down", M.down and M.hp == 0.0 and not Game.all_down()); P.global_position = M.global_position + Vector3(1.2, 0, 0); P.bot = {Game.KEYS["use"][0]: true}; await wait(0.6); is_so("you dance for it", Rescue.helper(M) == P, Rescue.helper(M)); await wait(1.6); is_so("and it is back on its feet", not M.down and M.hp > 0.0 and M.hp < M.max_hp, [M.down, M.hp]); P.bot = {"x": 1}
	# it helps you
	P.max_hp = 100.0; P.hp = 100.0; P.iframe = 0.0; P.god = false; P.hurt(1e9, 0, Vector3.ZERO, null, true); await ticks(2); is_so("you are down, and the run goes on because it stands", P.down and not Game.all_down() and Mates.hope() and not Game.run.get("over", false)); await wait(4.0); is_so("even after a while", Game.world != "" and not Game.ended)
	M.bot = {"go": P.global_position, "near": 1.0, "run": true, "help": true, "look": P.center()}; M.legs = MateLegs.new(); var lab = Net.lab; lab.active = true; lab._queue = []; await wait(4.0); var told: Array = lab._queue.filter(func(q): return q[0] == 5); lab.active = false; lab._queue = []; is_so("it gets you up", not P.down and P.hp > 0.0, [P.down, M.help_t, M.global_position.distance_to(P.global_position)]); is_so("which is nothing for the playtest log: the server would drop all that comes with it", told.is_empty(), told); M.bot = {"go": Vector3.INF}
	# a save
	Mates.I.order(M, "hold", o); var name := M.pname; var kit := M.kit.duplicate(true); Game.save(); var d: Dictionary = Marshalls.base64_to_variant(Game.worlds.all[Game.world].w); is_so("the save knows it", d.get("mates", []).size() == 1); var id := Game.world; var m := get_parent(); m.to_title(); is_so("it is gone at the title", Mates.I.list.is_empty() and Mates.here.is_empty()); Game.open_world(id); await m.start("solo", ""); P = Game.player; P.bot = {"x": 1}; Enemies.I.paused = true; await wait(0.5)
	is_so("and it is back when you load it, once, as it was", Mates.I.list.size() == 1 and Mates.I.list[0].pname == name and Mates.I.list[0].kit.powers.map(func(q): return [q.slots, q.pot.name, q.pot.mana]) == kit.powers.map(func(q): return [q.slots, q.pot.name, q.pot.mana]) and Mates.I.list[0].leader == P and Game.run.get("mate", false), Mates.I.list.map(func(q): return [q.pname, q.kit.powers.size()])); M = Mates.I.list[0]
	# the lift
	Game.bosses_down[Geo.DAIS.boss] = true; Game.take_lift(); while get_parent()._busy or not Game.playing: await wait(0.2)
	await wait(1.0); for i in 40: if not Mates.I.list.is_empty() and Mates.I.list[0].level < Floors.STRIDE: await wait(0.25)
	P = Game.player; P.bot = {"x": 1}; Enemies.I.paused = true; M = Mates.I.list[0] if not Mates.I.list.is_empty() else null; is_so("it takes the lift with you, and its build is made for up there", Floors.plus == 1 and M != null and M.global_position.distance_to(P.global_position) < 8.0 and M.level >= Floors.STRIDE, [Floors.plus, Mates.I.list.size(), M.level if M else -1])
	# both down
	P.god = false; P.iframe = 0.0; M.iframe = 0.0; M.fall(); P.max_hp = 100.0; P.hurt(1e9, 0, Vector3.ZERO, null, true); await ticks(3); is_so("when both are down it is over", P.down and Game.all_down()); await wait(3.6); is_so("and so is the run", Game.ended and Game.world == ""); await get_tree().create_timer(0.2, true).timeout

func s_mate_cola() -> void:
	## It has something to drink, but never more than its share.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); Game.run = Board.begin(0); var asc := Game.asc; Game.asc = 0; mate(); bare(); _alone(o); await wait(0.3); var yours := Game.drinks.duplicate(); var gold := Game.gold
	var low := func(f: float) -> void: M.hp = M.max_hp * f; M.down = false
	M.cans = 2.0; low.call(0.5); await wait(0.3); is_so("half of its health is no reason to drink", M.hp == 50.0 and M.cans == 2.0, [M.hp, M.cans])
	low.call(0.4); await wait(0.3); is_so("badly hurt it drinks one of its own, not of yours", is_equal_approx(M.hp, 90.0) and int(M.cans) == 1 and Game.drinks == yours and Game.gold == gold, [M.hp, M.cans, Game.drinks])
	low.call(0.4); await wait(0.5); is_so("not two at once", M.hp == 40.0 and int(M.cans) == 1, [M.hp, M.cans]); M.sip_t = 0.1; await wait(0.4); is_so("but the next one a little later", is_equal_approx(M.hp, 90.0) and int(M.cans) == 0, [M.hp, M.cans])
	M.sip_t = 0.0; low.call(0.4); await wait(0.4); is_so("and then there is none", M.hp == 40.0, M.hp); M.cans = 0.0; M.restock(Mate.CAN_T * 0.98); is_so("the next one takes its time", int(M.cans) == 0, M.cans); M.restock(Mate.CAN_T * 9.0); is_so("and it never has more than two", M.cans == 2.0, M.cans)
	M.sip_t = 0.0; Mate.cola = false; low.call(0.4); await wait(0.3); is_so("the lab can take them away", M.hp == 40.0 and M.cans == 2.0, M.hp); Mate.cola = true; M.sip_t = 9.0; await wait(0.1); Game.asc = 3; M.sip_t = 0.0; low.call(0.4); await wait(0.3); is_so("from Ascension 3 on it helps less, like yours", is_equal_approx(M.hp, 40.0 + 50.0 * Asc.heal()) and Asc.heal() < 1.0, M.hp); Game.asc = 0
	M.cans = 2.0; M.sip_t = 9.0; M.fall(); M.sip_t = 0.0; await wait(0.3); is_so("not while it is down", M.down and M.hp == 0.0 and M.cans == 2.0, [M.hp, M.cans]); M.get_up(1.0); M.iframe = 0.0
	P.max_hp = 100.0; P.iframe = 0.0; P.god = false; P.hurt(1e9, 0, Vector3.ZERO, null, true); M.sip_t = 9.0; put(P.global_position + Vector3(1.5, 0.2, 0)); M.bot = {"go": Vector3.INF, "help": true}; await wait(0.4); low.call(0.4); M.sip_t = 0.0; await wait(0.4); is_so("nor while it gets you up", M.help_t > 0.0 and M.hp == 40.0, [M.help_t, M.hp])
	await wait(1.5); is_so("only after that", not P.down and is_equal_approx(M.hp, 90.0), [P.down, M.hp]); P.god = true
	# nothing fills them up but time
	var few := func() -> bool: return M.cans < 0.5 and M.cans > 0.2
	M.cans = 0.25; Mates.I.dismiss(M); await wait(0.1); Mates.I.rest = 0.0; Mates.I.call_in(); Mates.I.hurry(); M = Mates.I.list[0]; is_so("sent home and called back it has no more than before", few.call(), M.cans)
	var id := Game.world; var m := get_parent(); var again := func() -> void: Game.save(); m.to_title(); Game.open_world(id); await m.start("solo", ""); P = Game.player; P.bot = {"x": 1}; P.god = true; Enemies.I.paused = true; await wait(0.3)
	await again.call(); M = Mates.I.list[0]; is_so("nor after loading", few.call(), M.cans)
	Mates.I.dismiss(M); await wait(0.1); await again.call(); is_so("sent home before you saved: nobody is here", Mates.I.list.is_empty()); Mates.I.rest = 0.0; Mates.I.call_in(); Mates.I.hurry(); M = Mates.I.list[0]; is_so("and the next one has no more either", few.call(), M.cans)
	Game.bosses_down[Geo.DAIS.boss] = true; Game.take_lift(); while m._busy or not Game.playing: await wait(0.2)
	M = Mates.I.list[0]; is_so("nor in the next world", Floors.plus == 1 and few.call(), [Floors.plus, M.cans]); Game.run = Board.begin(0); mate(); is_so("a new run begins with two", M.cans == 2.0, M.cans); Game.asc = asc

func s_mate_line() -> void:
	## Drawing the Line, yours, is as solid for it as for you, and in nobody's way for long.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); mate(); bare(); _alone(o); M.god = true; P.global_position = o + Vector3(-8, 0.3, 6); await wait(0.4); var G := Gags.I
	mine(["wall"], M.center() + Vector3(0, 0, 4.0), Vector3.FORWARD); await wait(0.5); is_so("it rises under its feet and takes it up", G.walls.size() == 1 and absf(M.global_position.y - G._base(G.walls[0], M.global_position) - Gags.TALL) < 0.2 and P.global_position.y - o.y < 1.0, [G.walls.size(), M.global_position.y - o.y, P.global_position.y - o.y])
	G.walls[0].t = 0.5; await wait(1.5); is_so("and down again", G.walls.is_empty() and M.is_on_floor() and M.global_position.y - o.y < 1.0, M.global_position.y - o.y)
	P.global_position = o + Vector3(0, 0.3, 0); put(o + Vector3(0, 0.3, -9)); mine(["wall"], P.center(), Vector3.FORWARD); G.walls[0].t = 30.0; G.walls[0].life = 31.0; await wait(0.5); M.legs = MateLegs.new(); M.bot = {"go": P.global_position, "near": 2.0, "run": true}; var t := 0.0
	while t < 8.0 and M.global_position.distance_to(P.global_position) > 2.6: await wait(0.1); t += 0.1
	is_so("it finds its way around one that stands between you (%.1f s)" % t, t < 8.0 and G.walls.size() == 1 and absf(M.global_position.y - P.global_position.y) < 1.0, [t, M.global_position - P.global_position])
	var q: Vector3 = G.walls[0].at; World.I.forget_rocks(); var then := World.I.solid(q.x, q.z, q.y); G.walls[0].t = 0.1; await wait(0.5); is_so("and where it stood nobody takes the ground for a rock", not then and not World.I.solid(q.x, q.z, q.y) and G.walls.is_empty(), [then, G.walls.size()])

func _in_rock(c: Vector3) -> bool:
	## Counts from the sky, for the shapes only have an outer side: every top is one more to be in, every underside above is one that is only overhead.
	var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1; var top := c + Vector3.UP * 90.0; var n := 0
	for down: bool in [true, false]:
		q.from = top if down else c; q.to = c if down else top
		for i in 24:
			var d := get_viewport().world_3d.direct_space_state.intersect_ray(q); if d.is_empty(): break
			q.from = d.position + (Vector3.DOWN if down else Vector3.UP) * 0.002; if not d.collider.has_meta("ground"): n += 1 if down else -1
	return n > 0
func s_mate_rocks() -> void:
	## Nobody turns up inside a rock: at the foot of a cliff along Route 99, where there is little else to choose from.
	Enemies.I.paused = true; P.god = true; var rng := RandomNumberGenerator.new(); rng.seed = 5; var bad := []; var n := 0
	for k in 12:
		var x := -739.4 + k % 4 * 0.5; var z := -9.4 + k / 4 * 0.5; var y := World.I.height(x, z); if World.I.solid(x, z, y): continue
		P.global_position = Vector3(x, y + 0.2, z); P.velocity = Vector3.ZERO; await ticks(1)
		for i in 60: var q := MateLegs.beside(P, rng); n += 1; if q.distance_to(P.global_position) > 1.0 and _in_rock(q + Vector3.UP * 0.9): bad.append(q)
	is_so("%d landings below a cliff, none of them inside it" % n, n > 200 and bad.is_empty(), [n, bad.size()])

func s_mate_camp() -> void:
	## Those who gave up and go home are left alone, and it is no way to shoot a camp empty from far away.
	var E := Enemies.I; E.paused = true; Weather.I.set_all("clear"); calm(); P.god = true; var ci := -1; var u := Vector3.ZERO
	for i in E.camps.size():      # as in s_camps
		var q: Vector3 = E.camps[i].p; if ci >= 0 or Geo.where(q + Vector3.UP) != 0: continue
		for k in 16:
			var v := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0); var h := q.y; var ok := true
			for m in range(0, 112, 2): var w := q + v * m; var gr := World.I.height(w.x, w.z, h); ok = ok and absf(gr - h) < 1.6 and not World.I.blocked(w.x, w.z, gr) and not World.I.sea(w.x, w.z, gr, 0.3) and not E.in_town(w); h = gr
			if ok: ci = i; u = v; break
	if ci < 0: is_so("there is a camp", false); return
	var c: Dictionary = E.camps[ci]; c.live = true; c.left = 2; var at := func(m: float) -> Vector3: var q: Vector3 = c.p + u * m; q.y = World.I.height(q.x, q.z, c.p.y) + 0.3; return q
	var gang := func(f: Callable) -> bool: return E.units.filter(func(e): return e.camp == ci).all(f)
	go(at.call(30.0).x, at.call(30.0).z); await wait(0.3); mate("damage"); M.god = true; for t in ["thug", "wasp"]: var e := E.spawn(t, c.p + Vector3.UP * (5.0 if t == "wasp" else 0.0), 0.0, -1, ["spark"], ci); e.maxhp = 1e6; e.hp = 1e6
	await wait(1.0); for e in E.units: if e.camp == ci: e.take(1.0, 0, Vector3.ZERO, Net.my_id)
	var had := M.casts; await wait(4.0); is_so("it fights a camp with you", M.casts > had, M.casts - had)
	for m in [50.0, 70.0, 90.0, 108.0]: P.global_position = at.call(m); P.velocity = Vector3.ZERO; await wait(2.0)
	var s := 0.0
	while s < 25.0 and not gang.call(func(e): return e.target == null): await wait(0.5); s += 0.5
	is_so("you get away, it comes along, and they give up (%.1f s)" % s, s < 25.0 and M.global_position.distance_to(P.global_position) < 30.0, [s, M.global_position.distance_to(P.global_position), M.global_position.distance_to(c.p)]); had = M.casts; await wait(6.0)
	is_so("nor does it bring them back", M.casts == had and gang.call(func(e): return e.target == null), [M.casts - had, E.units.map(func(e): return e.target)])
	M.bot = {"go": Vector3.INF}; put(at.call(85.0)); P.global_position = at.call(108.0); var one: Enemy = E.units.filter(func(e): return e.camp == ci)[0]; one.take(1.0, 0, Vector3.ZERO, M.pid); await wait(1.0); is_so("if it hits one from out there, that one comes for it", one.target == M, one.target)
	await wait(6.0); is_so("for a while", one.target == null, one.target); calm(); c.left = 0; P.god = false

func s_mate_hope() -> void:
	## It has its time, but not forever: a run must end when nobody gets to you.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); Game.run = Board.begin(0); mate(); bare(); _alone(o); await wait(0.3); P.max_hp = 100.0; P.hp = 100.0; P.iframe = 0.0; P.hurt(1e9, 0, Vector3.ZERO, null, true)
	# nothing throws it about while it gets you up
	var e := still("thug", o + Vector3(3, 0, -14), ["spark"]); var c := Combat.I.hostile_ctx(e, 1.0, 1.0); var hit := func() -> float:
		M.hp = M.max_hp; M.iframe = 0.0; M.grace = 0.0; M.shaken = 0.0; Combat.I.telegraph(M.global_position, 3.0, 0.2, 20.0, 0, c); var from := M.global_position; var far := 0.0
		for i in 40: await ticks(1); far = maxf(far, from.distance_to(M.global_position))
		return far
	put(P.global_position + Vector3(1.5, 0.2, 0)); M.bot = {"go": Vector3.INF}; await wait(0.5); var thrown: float = await hit.call(); is_so("a mark throws it", thrown > 1.0 and M.hp < M.max_hp, [thrown, M.hp])
	put(P.global_position + Vector3(1.5, 0.2, 0)); M.velocity = Vector3.ZERO; await wait(0.5); M.bot = {"go": Vector3.INF, "help": true}; await wait(0.3); var began := M.help_t > 0.0; thrown = await hit.call(); is_so("but not while it gets you up, and it hurts all the same", began and thrown < 0.4 and M.hp < M.max_hp, [began, thrown, M.hp])
	var v := M.velocity; Combat.I.explode(M.center() + Vector3(1, 0, 0), 5.0, 0.0, 0, Combat.world({"team": 0, "auth": true}), 20.0); M.bump([0.0, Vector3(9, 9, 0), e.eid]); is_so("no blast and no monster does either", M.help_t > 0.0 and M.velocity == v, [M.help_t, v, M.velocity]); await wait(1.2); is_so("so you are up again", not P.down)
	calm(); _alone(o); P.iframe = 0.0; P.hurt(1e9, 0, Vector3.ZERO, null, true)
	await wait(1.0); is_so("the clock runs", Mates.I.alone > 0.5 and Mates.last_hope() == M.pname); Mates.I.alone = Mates.HOPE - 0.5; await wait(1.0); is_so("and when it is out nobody is coming", Game.all_down()); await wait(3.4); is_so("so the run is over", Game.ended)

func s_mate_waves() -> void:
	## In the endless waves it goes where everybody goes, and is as good as new in town.
	var m := get_parent(); m.to_title(); Game.new_game(Asc.TOP, Worlds.new_id()); await m.start("solo", ""); P = Game.player; P.bot = {"x": 1}; P.god = true; await wait(0.5); is_so("in town", Waves.I.resting()); mate(); await wait(0.3); M.god = true
	Waves.I.ready(); await wait(0.5); is_so("only humans have to be ready", Waves.I.fighting(), Waves.I.s.ph); is_so("it lands beside you", M.global_position.distance_to(P.global_position) < 8.0, M.global_position.distance_to(P.global_position)); M.god = false; M.iframe = 0.0; M.fall(); await ticks(2)
	Waves.I.s.left = 0; for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I._remove(e)
	Waves.I._won(); await wait(0.2); is_so("the end of a wave gets it up", not M.down); M.bot = {"go": Waves.I.s.c + Vector3(500, 0, 0), "run": true}; M.legs = Straight.new(); await wait(5.0); is_so("the ring holds it as well", Vector2(M.global_position.x - Waves.I.s.c.x, M.global_position.z - Waves.I.s.c.z).length() < Waves.I.s.r + 0.5); M.bot = {}
	M.hp = 1.0; Waves.I._rest(Floors.wave); await ticks(3); is_so("in town it is as good as new", M.hp == M.max_hp, [M.hp, M.max_hp])

func s_mate_cost() -> void:
	## What it costs every step, with a crowd around it: 0.5 ms is what a browser can spare.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); P.god = true; mate(); M.god = true; await wait(1.0)
	for i in 14: Enemies.I.spawn(["thug", "rat", "drone", "goose"][i % 4], o + Vector3(cos(i * 0.45), 0, sin(i * 0.45)) * 18.0 + Vector3(0, 1, 0), 3.0)
	for part in ["in a fight", "running after you across the map", "through a town"]:
		if part != "in a fight": for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I._remove(e)
		if part == "through a town": var t: Dictionary = Geo.TOWNS[3]; go(t.p.x + t.r, t.p.y); M.catch_up(); await wait(1.0)
		if part != "in a fight": keys(["fwd", "dash"]); P.run = true
		Mate.prof = 0; Mate.prof_mind = 0; var n := Engine.get_physics_frames(); var worst := []; var was := 0; var far := 0.0
		for i in 900:
			await ticks(1); worst.append(Mate.prof - was); was = Mate.prof; far = maxf(far, M.global_position.distance_to(P.global_position))
			if part != "in a fight": P.run = true; P.run_t = 0.5; P.yaw += 0.004 if i % 300 < 200 else -0.01; if P.is_on_wall(): P.yaw += 0.05; P.jbuf = 0.14
		keys([]); worst.sort(); var ms := Mate.prof / 1000.0 / (Engine.get_physics_frames() - n); is_so("%s it takes %.3f ms a step (%.3f of that thinking), %.1f in the worst of a hundred, %.1f at worst (%.0f m behind at most)" % [part, ms, Mate.prof_mind / 1000.0 / (Engine.get_physics_frames() - n), worst[-9] / 1000.0, worst[-1] / 1000.0, far], ms < 0.5)

# ------------------------------------------------------------------ with what the others made
func s_mate_kits() -> void:
	## The builds of MateKit in this body: nothing that does not work here, and what the kit says is what leaves its hands.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); mate(); var bad := []; var n := 0
	for lv in [0, 2, 5, 9, 12, 24]: for role in ["damage", "guard", "support"]: for sd in 4:
		var k := MateKit.make(lv, role, sd * 77 + 5); n += 1; M.wear(k); var back: Dictionary = Mates.sane(Mates.I.state()[0]); if back.is_empty() or back.kit.perks != k.perks or [0, 1].any(func(i): var a: Dictionary = k.powers[i]; var b: Dictionary = back.kit.powers[i]; return a.slots != b.slots or a.grow != b.grow or a.dm != b.dm or a.use != b.use or a.pot.keys().any(func(q): return q != "v" and a.pot[q] != b.pot.get(q))): bad.append([lv, role, sd, "does not travel", back.get("kit", {}).get("powers"), k.powers])
		for q in k.perks: if not q in Mate.PERKS: bad.append([lv, role, sd, q])
		for i in 2:
			for id in k.powers[i].slots: if id in Mate.NOT_FOR: bad.append([lv, role, sd, id])
			if M.powers[i].grow != k.powers[i].grow or not is_equal_approx(M.dmg_mult(i), k.powers[i].dm * (2.0 if "allin" in k.perks else 1.0)): bad.append([lv, role, sd, "hand %d" % i, M.dmg_mult(i), k.powers[i].dm])
	is_so("%d builds work in its hands and travel unharmed" % n, bad.is_empty(), bad.slice(0, 3))
	# whoever stands in what a supporter puts down, on the map and far beyond it
	for lv in [3, 12, 24]:
		var k := {}; var hand := -1; for sd in 30: k = MateKit.make(lv, "support heal", sd); hand = [0, 1].filter(func(i): return k.powers[i].use.for == "friend").front() if k.powers.any(func(q): return q.use.for == "friend") else -1; if hand >= 0: break
		if hand < 0: is_so("a supporter of level %d can heal" % lv, false, k.powers.map(func(q): return q.use)); continue
		put(o + Vector3(3, 0.3, 0)); P.global_position = o + Vector3(3, 0.3, -1.5); P.max_hp = 100.0 * Floors.vigor(lv); P.hp = 1.0; M.wear(k); var t := 0.0; var fire := [hand == 0, hand == 1]; M.bot = {"go": Vector3.INF, "look": P.global_position, "fire": fire}
		while t < 12.0 and P.hp < P.max_hp * 0.95: await ticks(1); t += 1.0 / 60.0; P.velocity = Vector3.ZERO
		M.bot = {"go": Vector3.INF}; var part := (P.hp - 1.0) / P.max_hp / t; is_so("level %d: standing in it heals %.1f%% of your health a second" % [lv, part * 100.0], part > 0.005 and part < 0.09, [P.hp, P.max_hp, t]); Combat.I.clear(); await wait(0.3)
	# it can be sent home with its shots still in the air, and with more to come out of them. Nobody may ask a freed one anything
	calm(); P.god = true; go(o.x, o.z)
	for q in 16:
		if not is_instance_valid(M) or not M in Mates.I.list: mate()
		M.wear(MateKit.make([5, 12, 24, 30][q % 4], ["damage", "guard", "support"][q % 3], q * 31 + 7)); put(o + Vector3(3, 0.3, 0)); var e := Enemies.I.spawn("thug", o + Vector3(0, 0, -14), 24.0); e.maxhp = 1e9; e.hp = 1e9; e.stun = 99.0
		M.bot = {"go": Vector3.INF, "look": e.center(), "fire": [true, true]}; await wait(0.3 + 0.1 * (q % 5)); Mates.I.dismiss(M); await wait(1.4); e.take(1e12, 0, Vector3.ZERO, 0); calm()
	is_so("nothing of it is left behind", Mates.I.list.is_empty() and Mates.here.is_empty())

func s_mate_force() -> void:
	## It is as strong as your build asks for: what it says, what the card says and what a monster feels.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); P.god = true
	for a in Geo.ARENAS: if Geo.LEVEL[a.b] < 5: Game.bosses_down[a.boss] = true
	var line := MateKit.line(Mates.level()); var hold := func(l: Array) -> void:
		for i in 2: Game.powers[i] = Power.new(Mods.pot_base(6, 2).merged({"cap": 12}, true), l[i])
		Game.touch()
	var card := func() -> float:
		var u: BuildUi = Game.ui.build; u._packed(M); var n := 0.0
		for i in 2: n += MateKit.shown(M, i, u._sums[i][1], u._sums[i][0]).dmg
		return n
	var mid := [["dmg3", "crit2", "critx", "x2", "nail", "nail"], ["dmg3", "crit2", "x3", "nail", "nail", "nail"]]; hold.call(mid); var yours: float = Game.powers.reduce(func(n, p): return n + p.sustained().dmg, 0.0)
	mate("damage"); await wait(3.0); var f: float = M.kit.force; is_so("level %d: it does %.0f a second next to your %.0f, %.2f of the line" % [M.level, f, yours, f / line], absf(f / yours - MateKit.FOLLOW) < 0.01 and M.level == Mates.level(), [M.level, Mates.level()])
	is_so("its card says the same (%.0f)" % card.call(), absf(card.call() / f - 1.0) < 0.02)
	put(o + Vector3(3, 0.3, 0)); for q in [mid, [["spark"], [""]]]:
		if q != mid: hold.call(q); await wait(2.0); M.kit.force = 0.0; await wait(0.5)      # straight down to the least, not in its own time
		var e := still("thug", o + Vector3(3, 0, -9)); e.maxhp = 1e9; e.hp = 1e9; M.bot = {"go": Vector3.INF, "look": e.center(), "fire": [true, true]}; await wait(1.0); var h := e.hp; await wait(10.0); var did := (h - e.hp) / 10.0; M.bot = {"go": Vector3.INF}
		is_so("a monster that stands still feels %.0f a second, it says %.0f and the card %.0f" % [did, M.kit.force, card.call()], absf(did / M.kit.force - 1.0) < 0.35 and absf(card.call() / M.kit.force - 1.0) < 0.02); await wait(1.0); calm()
	is_so("next to a weak build it does the least there is", absf(M.kit.force / line - MateKit.LEAST) < 0.001, M.kit.force / line)
	# you take a build apart and put it together again
	hold.call(mid); await wait(6.0); f = M.kit.force; var rows := M.powers.map(func(p): return p.slots.duplicate()); var hands := M.powers.duplicate(); hold.call([mid[0], []]); await wait(6.0); is_so("an empty hand for a moment makes no difference", is_equal_approx(M.kit.force, f), [M.kit.force, f]); hold.call(mid); await wait(1.0)
	Game.buff.rage = 5.0; Game.recompute(); await wait(2.0); is_so("neither does a drink", is_equal_approx(M.kit.force, f), [M.kit.force, f]); Game.buff.rage = 0.0; Game.recompute()
	is_so("its build is the very same", M.powers.map(func(p): return p.slots) == rows and M.powers == hands)
	# a boss falls
	for a in Geo.ARENAS: if Geo.LEVEL[a.b] == 5: Game.bosses_down[a.boss] = true
	var lv := M.level; await wait(5.0); is_so("a level higher it wears another build and is no weaker for it", M.level == lv + 1 and M.kit.force >= f * 0.999 and M.kit.force <= MateKit.MOST * MateKit.line(lv + 1) * 1.001, [M.level, M.kit.force, f])
	# a save
	f = M.kit.force; Game.save(); var id := Game.world; var m := get_parent(); m.to_title(); Game.open_world(id); await m.start("solo", ""); P = Game.player; P.bot = {"x": 1}; Enemies.I.paused = true; await wait(3.0); M = Mates.I.list[0]; is_so("loaded again it is as strong as it was", absf(M.kit.force / f - 1.0) < 0.01, [M.kit.force, f])
	var regen: float = M.powers[0].regen_mult; Floors.rules = ["dry"]; await ticks(2); is_so("no free refills go for it as well, from the moment they are the rule", is_equal_approx(M.powers[0].regen_mult, regen * 0.5)); Floors.rules = []; await ticks(2); is_so("and no longer", is_equal_approx(M.powers[0].regen_mult, regen))
	var worst := 0; hold.call([["dmg", "x3", "nail", "nail", "nail"], mid[1]]); for i in 90: var t := Time.get_ticks_usec(); Mates.I._force(1.0 / 60.0); worst = maxi(worst, Time.get_ticks_usec() - t); await ticks(1)
	print("  the longest step %.2f ms" % (worst / 1000.0))

func s_mate_live() -> void:
	## Everything at once: its own mind, legs, build, words and the wheel of commands. Nobody steers it here.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); P.god = true; mate("damage"); var heard := []; Net.on("matesay", func(_f, a): var m := Mates.I.by_id(a[0]); if m: heard.append(a[1]); MateTalk.show(m, a[1], a[2]))
	var told := func(k: String) -> bool: return heard.any(func(q): return q == k or q.begins_with(k + "_"))
	var until := func(f: Callable, secs: float) -> bool:
		var t := 0.0
		while t < secs and not f.call(): await wait(0.1); t += 0.1
		return f.call()
	var tough := func(at: Vector3) -> Enemy: var e := Enemies.I.spawn("thug", at, 1.0, -1, ["spark"]); e.maxhp *= 40.0; e.hp = e.maxhp; return e
	await wait(2.5)
	# it fights on its own account
	var e: Enemy = tough.call(o + Vector3(0, 0.3, -13)); is_so("it finds the monster", await until.call(func(): return e.hp < e.maxhp, 8.0)); var a := e.hp; await wait(10.0); var dps := (a - e.hp) / 10.0; is_so("and does %d damage a second, %d%% of what it is to do" % [dps, roundi(dps / M.kit.force * 100.0)], dps > M.kit.force * 0.4); is_so("none of it is yours", Game.combo == 0 and not e.credit.has(Net.my_id), e.credit)
	# commands
	var f: Enemy = tough.call(o + Vector3(12, 0.3, 4)); await wait(0.5); heard.clear(); f.hp = f.maxhp; Comm.send("attack", f.global_position, f.eid); is_so("told to attack the other one, it says so", await until.call(func(): return told.call("ack_attack"), 1.5), heard)
	is_so("and does", await until.call(func(): return f.hp < f.maxhp * 0.998, 15.0), [f.hp / f.maxhp, M.orders]); f.take(1e12, 0, Vector3.ZERO, Net.my_id); is_so("when it falls it reports that, and is back to following", await until.call(func(): return told.call("done_attack") and M.orders.k == "follow", 6.0), [heard, M.orders.k])
	if is_instance_valid(e): Enemies.I.despawn(e)
	await wait(1.0); heard.clear(); var post := M.global_position; Comm.send("hold", P.global_position); post = P.global_position; await wait(2.5); go(o.x + 26.0, o.z); await wait(5.0); is_so("told to hold, it stays when you go", told.call("ack_hold") and M.global_position.distance_to(post) < 9.0, [heard, M.global_position.distance_to(post)])
	heard.clear(); Comm.send("follow"); is_so("told to follow, it comes", await until.call(func(): return M.global_position.distance_to(P.global_position) < 8.0, 14.0) and told.call("ack_follow"), [heard, M.global_position.distance_to(P.global_position)])
	await wait(1.0); heard.clear(); Comm.send("goto", o + Vector3(8, 0, 8)); is_so("sent somewhere, it goes there and says when it has arrived", await until.call(func(): return told.call("done_goto"), 16.0), [heard, M.global_position - o])
	Comm.send("follow"); await wait(3.0)
	# you are down, with somebody shooting
	go(o.x, o.z); await wait(3.0); e = Enemies.I.spawn("thug", o + Vector3(0, 0.3, -16), 0.0, -1, ["spark"]); P.god = false; P.max_hp = 100.0; P.hp = 100.0; P.iframe = 0.0; P.hurt(1e9, 0, Vector3.ZERO, null, true); await ticks(2); heard.clear(); is_so("you are down", P.down); Comm.send("rescue", P.global_position)
	is_so("it gets to you and gets you up, monster or not", await until.call(func(): return not P.down, 30.0), [heard, M.down, M.plan.get("why", ""), M.global_position.distance_to(P.global_position)]); P.god = true
	# a boss, for a while: nothing may break, and it has to do something
	calm(); P.god = true; Mates.I.order(M, "free"); M.hp = M.max_hp; var b := Enemies.I.spawn("boss:hoa", o + Vector3(0, 0, -24), 0) as Boss; b.intro = 0.0; var from := b.maxhp * b.hpf; var downs := 0; var was := false
	for i in 400:
		await wait(0.1); if M.down and not was: downs += 1
		was = M.down; if not is_instance_valid(b) or b.dead: break
	is_so("40 s against a boss: it did %d%% of its health and went down %d times" % [roundi((from - (b.hp if is_instance_valid(b) else 0.0)) / from * 100.0), downs], not is_instance_valid(b) or b.hp < from); calm()

func s_mate_trip() -> void:
	## Three minutes behind somebody who runs all over the map, through towns, water and places nobody is meant to be. It has to be there in the end.
	Enemies.I.paused = false; P.god = true; mate(); M.god = true; var lost := 0; var ups := 0; var at := M.global_position; await wait(1.0)
	for t in Geo.TOWNS.slice(1, 7):
		var q := World.I.stand(t) + Vector3(t.r + 25.0, 0, 0); q.y = World.I.height(q.x, q.z) + 0.5; P.global_position = q; P.velocity = Vector3.ZERO; World.I.stream_props(q); await wait(2.0)
		if M.global_position.distance_to(P.global_position) > 25.0: lost += 1
		keys(["fwd", "dash"]); P.yaw = PI * 0.5
		for i in 1200:
			await ticks(1); P.run = true; P.run_t = 0.5; if P.is_on_wall(): P.yaw += 0.06; P.jbuf = 0.14
			if M.global_position.distance_to(at) > 5.0: ups += 1
			at = M.global_position
		keys([]); var gap := M.global_position.distance_to(P.global_position); var secs := 0.0
		while secs < 15.0 and M.global_position.distance_to(P.global_position) > 12.0: await wait(0.25); secs += 0.25
		print("    %s: %.0f m behind when you stop, there %.1f s later (%s)" % [t.n, gap, secs, M.plan.get("why", "")]); if secs > 8.0: lost += 1
	is_so("it kept up through six towns (turned up beside you %d times)" % ups, lost == 0, lost)
