class_name Persona
extends Boss
## A boss that is somebody. They walk about in the world, or wait where something has fallen that they were a part of, until somebody challenges them
## (Story.SEAT, Story.BEHIND). Nobody has to. Whoever does gets a fight like one against a world boss of that level: as much health, blows as hard, as
## little time between two attacks, six of them in each half, and three powers on top. They are fast, have names for what they do, say one short thing
## between the two halves of a fight and nothing else, and do not fall: whoever is beaten takes a bow and leaves.
## Some files also say what the thing does that they were a part of: GOLDIE sits on BURN RATE, for one. Then there is nobody to see yet, see human().
## Who they are is in core/tales, how they fight in actors/cast. Until they have models of their own they wear a player's (Look), see Tale.WHO.

const LAST := 0.12             # health at which they say their last word
var who := ""                  # in Tale.WHO
var brings := ""               # a boss whose body comes along, small, see _shell()
var cards := {}                # attack -> its name
var fast := 15.0               # metres a second
var near_r := [7.0, 13.0]      # how close they like to be
var alone := true              # nobody comes to help them

var doll: Rig; var big := 2.5  # so much taller than a player
var out := false; var out_t := 0.0      # there they are, and for how long. Never, if this is the thing
var rest_t := 0.0              # nobody can hurt them while they come out
var bow_t := -1.0; var bow_len := 5.0      # nor while they say goodbye
var leap: Array = []           # host: [from, to, how far along, seconds, how high]
var turn_t := 0.0
var last_word := false; var met := false
const LET_GO := 80.0           # metres outside of their circle. Once everybody is further away than that they let it be
const PATIENT := 2.5           # seconds

# ------------------------------------------------------------------ what each of them says for themselves
func _dress() -> void: pass                          # what they hold and wear, on the doll
func _come() -> void: pass                           # everybody: the moment the fight begins
func _go() -> void: pass                             # everybody: they are beaten and begin to say goodbye
func _aside(_dt: float) -> void: pass                # everybody: every frame, after the doll has moved
func _shell(_dt: float) -> void: pass                # everybody: what they have brought along
func _last() -> float: return 0.0                    # host: one last thing below LAST. Seconds, or 0 for nothing
func spoils(rng: RandomNumberGenerator, lv: int, b: int) -> Dictionary: return Loot.boss(rng, "", lv, false, b)      # guests only

func safe() -> bool: return rest_t > 0.0 or bow_t >= 0.0
func human() -> bool: return guest()
func me() -> Dictionary: return Story.WHO[who]
func guest() -> bool: return Geo.GUEST.has(type)
func title() -> String: return Daily.title(Loc.t(me().title)) + ("" if mate == "" else " × " + Daily.title(Loc.t(Geo.BOSS_NAME[mate]))) if human() and not shown_only else super()
func sub() -> String: return Loc.t(me().sub) if mate == "" else Loc.t("They signed something together. It fights like both.")
func close_by() -> bool: return Game.player != null and Game.player.global_position.distance_to(arena) < arena_r + 60.0      # what they do to a screen is not for a friend on the other side of the map
func _fit(q: Vector3, edge := 3.0) -> Vector3:
	## Never out of their circle, wherever you run to. Guests fight where they are met, so for them not into the sea or a house either.
	var up := q.y - _gnd(q).y; var f := Vector2(q.x - arena.x, q.z - arena.z).limit_length(arena_r - edge); var c := _gnd(Vector3(arena.x + f.x, q.y, arena.z + f.y))
	if guest():
		for i in 8:
			if not World.I.sea(c.x, c.z, arena.y) and not World.I.blocked(c.x, c.z, c.y): break
			c = _gnd(c.lerp(arena, 0.2))
	return c + Vector3.UP * up
func armor_at(p: Vector3) -> float: return 0.0 if safe() else super(p)
func bark(k: String) -> void: if k in SAID: Story.bark(who, k)
const SAID := ["turn", "talk"]      # between two halves. And what you must not interrupt, see cast/odette.gd
func _reach() -> float: return LET_GO if guest() else super()
func leash(p: Node3D) -> float: return arena_r + LET_GO - p.global_position.distance_to(arena) if guest() and not safe() else INF      # metres until they let go of this one
func _patience() -> float: return PATIENT if guest() else super()

func setup(id: int, t: String, p: Vector3, lv: float, el: int, dk: Array) -> void:
	var ring := Geo.arena(Story.BEHIND[t]) if Story.BEHIND.has(t) else {}; if not ring.is_empty(): Geo.GUEST[t].r = ring.r      # there is a place for it, and they stay inside of that
	if Geo.GUEST.has(t): Geo.GUEST[t].p = Vector2(p.x, p.z); Geo.GUEST[t].y = p.y; Geo.GUEST[t].b = World.I.biome(p.x, p.z, p.y)
	super(id, t, p, lv, el, dk); if not ring.is_empty() and World.I.stand(ring).distance_to(p) < ring.r: arena = World.I.stand(ring); home = arena
	if human(): out = true; if alone: wave = WAVES

func exhibit(t: String) -> void: super(t); if doll: doll.visible = human(); doll.scale = Vector3.ONE * big; if human(): root.visible = false
func _model() -> void:
	big = me().get("big", 2.5)
	if human():
		rig = Rig.new(); rig.mat = ShaderMaterial.new(); rig.mat.shader = load("res://shaders/actor.gdshader"); rig.plan = "boss"; rig.glow = me().c; add_child(rig); rig.add_child(root); nodes.body = root; if brings != "": call("_mk_" + brings); rig.glow = me().c
		rig.mat.set_shader_parameter("glow_col", rig.glow)
	else: super()
	if shown_only and not human(): return
	doll = Guise.of(who); doll.scale = Vector3.ONE * big; doll.visible = false; rig.add_child(doll); _dress()
func _held(m: Mk, turn := -PI * 0.5) -> MeshInstance3D:
	## Something in their right hand.
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = doll.mat; n.position = Vector3(0, -0.34, 0); n.rotation.x = turn; doll.parts.forer.add_child(n); return n

# ------------------------------------------------------------------ the beginning, and the end
func _left(h: float) -> float:
	## They take a bow instead of falling.
	if safe(): return hp
	var r := super(h); if shown_only or not human(): return r
	if r <= maxhp * 0.0005: hp = maxhp * 0.0005; _farewell(); return hp
	return r

func _stop() -> void: queue.clear(); todo.clear(); leap.clear(); winding = false; vel = Vector3.ZERO; _act("mode", [""])
func _appear() -> void:
	## A duel: nobody comes to help them.
	met = true; act_cd = 0.7; trick_t = maxf(trick_t, 6.0); _act("out", [1.8])
func _farewell() -> void:
	met = true; _stop(); position = _gnd(position); _act("bow", [3.2])
func hurry() -> void: if safe(): _act("hurry")

func host_tick(dt: float) -> void:
	if human() and not met and intro <= 0.0: _appear()
	if not safe():
		if out and not last_word and hpf < LAST and leap.is_empty() and not mode in ["brace", "charge"]:
			last_word = true; _act("lastword"); if is_instance_valid(target): _stop(); act_cd = 1e9; var s := _last(); act_cd = s + _rest() if s > 0.0 else 0.6
		super(dt); return
	for n in ["burn", "tox", "wet", "oil", "frz", "bleed_t"]: set(n, 0.0)
	chill = 0.0; st = 0; frozen = false; hpf = clampf(hp / maxhp, 0.0, 1.0); position = _gnd(position); vel = Vector3.ZERO; kbv = Vector3.ZERO
	var al := _alive(); if not al.is_empty(): var w: Vector3 = al[0].global_position - position; yaw = lerp_angle(yaw, atan2(-w.x, -w.z), 1.0 - exp(-dt * 6.0))      # whoever talks to you looks at you
	if bow_t >= bow_len: hp = 0.0; Enemies.I.kill(self, top_hand())

func state() -> Dictionary: var d := super(); d["last"] = last_word; d["met"] = met; return d
func take_over() -> void:
	super(); leap.clear(); last_word = saved.get("last", false); met = saved.get("met", true)
	if hpf <= 0.001 and bow_t < 0.0: _farewell()

# ------------------------------------------------------------------ how they move
func _move(dt: float) -> void:
	if not out or mode in ["brace", "charge"]: super(dt); return
	var o := target.global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 7.0)); kbv = Vector3.ZERO
	if not leap.is_empty():
		leap[2] = minf(leap[2] + dt / leap[3], 1.0); var u: float = leap[2]; position = (leap[0] as Vector3).lerp(leap[1], u) + Vector3.UP * sin(u * PI) * float(leap[4]); if u >= 1.0: leap.clear()
		return
	turn_t -= dt; var flat := Vector3(position.x, 0, position.z); var to := Vector3(target.global_position.x, 0, target.global_position.z)
	var mid := Vector3(arena.x, 0, arena.z); var close := mid + (to - mid).limit_length(arena_r - 6.0)      # you may stand further out than they go
	if turn_t <= 0.0 or close.distance_to(goal) > near_r[1] + 11.0:      # never where you just looked, and never far
		turn_t = randf_range(0.9, 1.9) * lerpf(1.5, 1.0, rush); var a := atan2(flat.x - to.x, flat.z - to.z) + randf_range(0.5, 1.3) * _side(); goal = to + _dir(a) * randf_range(near_r[0], near_r[1]); goal.y = position.y; goal = _fit(goal, 6.0); goal.y = 0.0
	var w := goal - flat; vel = vel.lerp(w.limit_length(1.0) * fast * lerpf(0.75, 1.0, rush) * clampf(w.length() / 4.0, 0.0, 1.0), 1.0 - exp(-dt * 5.0)); position = _gnd(position + vel * dt)
func _leap(q: Vector3, secs: float, high := 6.5) -> void: q = _fit(q); leap = [position, q, 0.0, secs, high]; vel = Vector3.ZERO; goal = Vector3(q.x, 0, q.z); turn_t = 1.0
func _hip(q: Vector3) -> Vector3: return _gnd(q) + Vector3.UP * 1.1      # the height most of it flies at
func _linger(l: Array, secs: float, o := {}) -> void: _let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": secs}.merged(o, true))      # stays where it is
func _stroke(a: Vector3, b: Vector3, w: float, t: float, dmg: float) -> void: _line(_gnd(a), b - a, a.distance_to(b) + w * 0.5, w, t, dmg)
func _named(k: String) -> void: _act("card", [k])

func on_act(k: String, a: Array) -> void:
	match k:
		"out":
			if alone: wave = WAVES
			out = true; out_t = 0.0; rest_t = a[0]; Story.recount(); Story.note(who); _hush()
			Fx.shell(center(), 12.0, me().c, 0.9); Fx.I.add_shake(0.3)
			_come(); if brings != "": _later(1.2, func(): _greet())      # you have asked for it
			_later(0.2, func(): Game.ui.hud.ban = {}; Game.ui.talk.sign(title(), sub(), me().c))
		"bow":
			bow_t = 0.0; bow_len = a[0]; rest_t = 0.0; Story.recount(); _hush()
			Fx.shell(center(), 30.0, me().c.lightened(0.5), 1.4, true); Sfx.play("lady_wipe", -6.0); _go()
		"word": Fx.word(a[0], Loc.t(a[1]), me().c.lightened(0.35), true, a[2] if a.size() > 2 else 1.0)
		"safe": for q in a[0]: Combat.I._tele_visual(q, a[1], a[2], Color("ffd23f")); Fx.beam(q, q + Vector3.UP * 12.0, Color("ffd23f"), 0.4, a[2])      # stand here
		"puff": Fx.shell(a[0] + Vector3.UP, 4.5, me().c, 0.35, true); Fx.sparks(a[0] + Vector3.UP, me().c, 10, 8.0); Sfx.at("burst", a[0], -3.0, 1.1); doll.arm.r = 1.0
		"hurry": rest_t = minf(rest_t, 0.3); if bow_t >= 0.0: bow_len = minf(bow_len, bow_t + 0.4)
		"lastword": last_word = true
		"card":
			if close_by(): Game.ui.talk.card(Loc.t(cards.get(a[0], a[0])))
			doll.arm.r = 1.0; Fx.shell(center(), 7.0, me().c, 0.5, true); Sfx.at("wind", position, -2.0)
		"phase": super(k, a); if human(): Combat.I.forget(self); bark("turn")
		_: super(k, a)
func _hush() -> void: Combat.I.forget(self); if Barrage.I: Barrage.I.leave(self)      # whatever is still in the air or marked on the ground
func _greet() -> void: Story.bark(who, "grave" if Story.n.get(who + "_lost", 0) > 0 and randf() < 0.5 and Story.BARKS.get(who, {}).has("grave") else "door")
func _later(t: float, f: Callable) -> void: Game.later(t, func(): if is_instance_valid(self) and is_inside_tree(): f.call())

# ------------------------------------------------------------------ what everybody sees
func _pose(dt: float, mv: Vector3) -> void: if not human(): super(dt, mv)
func visuals(dt: float) -> void:
	super(dt); if shown_only: if human(): doll.animate(dt, 0.0)
	if shown_only: return
	if not out: return
	out_t += dt; rest_t = maxf(rest_t - dt, 0.0); if bow_t >= 0.0: bow_t += dt
	var up := position.y - World.I.height(position.x, position.z, position.y); doll.visible = true; _walk(dt, up)
	doll.fx(flash * 0.3, Color(0.4, 1.0, 0.6, 0.5) if safe() else Color(1, 0.2, 0.25, 0.8) if mode in ["brace", "charge"] else Color(me().c, 0.2 + 0.4 * rig.atk), Color(0.6, 0.85, 1.1) if frozen else Color.WHITE)
	if bow_t >= 0.0 and doll.act < 0 and bow_t > bow_len - 1.8: doll.act = 7; doll.act_t = 0.0
	if brings != "": _shell(dt)
	_aside(dt)
func _walk(dt: float, up: float) -> void: doll.animate(dt, spd if up < 0.6 else 0.0, up < 0.6, vel.y if up < 0.6 else 6.0, 0.0)
