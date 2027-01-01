class_name Persona
extends Boss
## A boss that is somebody. Some of them are what the wish made of them first, for both of its halves, and step out of it for a third one. The others
## are themselves from the first second, and walk about in the world until somebody challenges them (Story.SEAT). They are fast, have names for what they
## do, say one short thing between two halves of a fight and nothing else, and do not fall: whoever is beaten takes a bow and leaves.
## Who they are is in core/tales, how they fight in actors/cast. Until they have models of their own they wear a player's (Look), see Tale.WHO.

const LAST := 0.12             # health at which they say their last word
var who := ""                  # in Tale.WHO
var split := 1.0 / 3.0         # the share of health at which they step out. 1: they never were anything else
var cards := {}                # attack -> its name
var fast := 15.0               # metres a second
var near_r := [7.0, 13.0]      # how close they like to be
var alone := true              # nobody comes to help them

var doll: Rig; var big := 2.5  # so much taller than a player
var out := false; var out_t := 0.0      # there they are, and for how long
var rest_t := 0.0              # nobody can hurt them while they come out
var bow_t := -1.0; var bow_len := 5.0      # nor while they say goodbye
var leap: Array = []           # host: [from, to, how far along, seconds, how high]
var turn_t := 0.0
var last_word := false; var met := false
const LET_GO := 80.0           # metres outside of their circle. Once everybody is further away than that they let it be
const PATIENT := 2.5           # seconds

# ------------------------------------------------------------------ what each of them says for themselves
func _dress() -> void: pass                          # what they hold and wear, on the doll
func _come() -> void: pass                           # everybody: the moment they step out (or appear)
func _go() -> void: pass                             # everybody: they are beaten and begin to say goodbye
func _aside(_dt: float) -> void: pass                # everybody: every frame once they are out, after the doll has moved
func _shell(_dt: float) -> void: _fade_shell()       # everybody: what is left of what they were
func _last() -> float: return 0.0                    # host: one last thing below LAST. Seconds, or 0 for nothing
static func share(t: String) -> float:
	## Of a world boss's health. Three halves are a little more than two. Known before they are there, because it says what to bring, see Boss.wants. STURDY in their file is another one.
	Story.wake(); if not Story.CAST.has(t): return 1.0
	var c: Dictionary = (load("res://actors/cast/%s.gd" % Story.CAST[t]) as GDScript).get_script_constant_map(); var s: float = c.get("STURDY", 0.7 if Geo.GUEST.has(t) else 1.2)
	if c.has("STURDIER"): s += c.STURDIER * Story.tale(t).rank()
	return s
func bars() -> Array: return [1.0, 0.5] if human() else [1.0, 1.0 - (1.0 - split) * 0.5, split]
func spoils(rng: RandomNumberGenerator, lv: int, b: int) -> Dictionary: return Loot.boss(rng, "", lv, false, b)      # guests only

func safe() -> bool: return rest_t > 0.0 or bow_t >= 0.0
func human() -> bool: return split >= 1.0
func me() -> Dictionary: return Story.WHO[who]
func guest() -> bool: return Geo.GUEST.has(type)
func title() -> String: return Daily.title(Loc.t(me().title)) + ("" if mate == "" else " × " + Daily.title(Loc.t(Geo.BOSS_NAME[mate]))) if (out or human()) and not shown_only else super()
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
	if Geo.GUEST.has(t): Geo.GUEST[t].p = Vector2(p.x, p.z); Geo.GUEST[t].y = p.y; Geo.GUEST[t].b = World.I.biome(p.x, p.z, p.y)
	super(id, t, p, lv, el, dk); maxhp *= share(t); hp = maxhp
	if human(): out = true; if alone: wave = WAVES

func exhibit(t: String) -> void: super(t); if doll: doll.visible = human(); doll.scale = Vector3.ONE * big
func _model() -> void:
	big = me().get("big", 2.5)
	if human():
		rig = Rig.new(); rig.mat = ShaderMaterial.new(); rig.mat.shader = load("res://shaders/actor.gdshader"); rig.plan = "boss"; rig.glow = me().c; add_child(rig); rig.add_child(root); nodes.body = root; rig.mat.set_shader_parameter("glow_col", rig.glow)
	else: super()
	if shown_only and not human(): return
	doll = Guise.of(who); doll.scale = Vector3.ONE * big; doll.visible = false; rig.add_child(doll); _dress()
func _held(m: Mk, turn := -PI * 0.5) -> MeshInstance3D:
	## Something in their right hand.
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = doll.mat; n.position = Vector3(0, -0.34, 0); n.rotation.x = turn; doll.parts.forer.add_child(n); return n

# ------------------------------------------------------------------ between the halves, and the end
func _left(h: float) -> float:
	## However hard the blow was: first what they were, then they themselves. And they take a bow instead of falling.
	if safe(): return hp
	var r := super(h); if shown_only: return r
	if not human() and phase == 2:
		if r > maxhp * split: return r
		hp = maxhp * split; if not sealed(): _come_out()
		return maxhp * split
	if r <= maxhp * 0.0005: hp = maxhp * 0.0005; _farewell(); return hp
	return r

func _stop() -> void: queue.clear(); todo.clear(); leap.clear(); winding = false; vel = Vector3.ZERO; _act("mode", [""])
func _come_out() -> void:
	## A duel: nobody comes to help them.
	_stop(); if alone: wave = WAVES
	act_cd = 0.7; trick_t = maxf(trick_t, 6.0); var id := Story.cue(who + ".door", 2.5); _act("out", [2.7 + (Story.secs(id) if id != "" else 2.2), id == ""])
func _appear() -> void:
	## They were never anything else.
	met = true; act_cd = 0.7; trick_t = maxf(trick_t, 6.0); _act("out", [1.8, false])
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
func _named(k: String) -> void: _act("card", [k])

func on_act(k: String, a: Array) -> void:
	match k:
		"out":
			if not human(): phase = 3
			if alone: wave = WAVES
			out = true; out_t = 0.0; rest_t = a[0]; Story.recount(); Story.note(who); _hush()
			Fx.shell(center(), 24.0 if not human() else 12.0, me().c, 0.9); Fx.I.add_shake(1.0 if not human() else 0.3)
			_outside(); _come(); if a[1]: _later(2.5 if not human() else 1.2, func(): _greet())
			_later(0.9 if not human() else 0.2, func(): Game.ui.hud.ban = {}; Game.ui.talk.sign(title(), sub(), me().c))
		"bow":
			bow_t = 0.0; bow_len = a[0]; rest_t = 0.0; Story.recount(); _hush()
			Fx.shell(center(), 30.0, me().c.lightened(0.5), 1.4, true); Sfx.play("lady_wipe", -6.0); _go()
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
func _outside() -> void: out = true; if rad != 1.6: rad = 1.6; half = 2.4; body.queue_free(); _hitbox(rad, half); Combat.I.strangers()

# ------------------------------------------------------------------ what everybody sees
func _pose(dt: float, mv: Vector3) -> void: if not human(): super(dt, mv)
func visuals(dt: float) -> void:
	super(dt); if shown_only: if human(): doll.animate(dt, 0.0)
	if shown_only: return
	if phase == 3 and not out: _outside(); out_t = 9.0      # joined in the middle of it
	if not out: return
	out_t += dt; rest_t = maxf(rest_t - dt, 0.0); if bow_t >= 0.0: bow_t += dt
	var up := position.y - World.I.height(position.x, position.z, position.y); doll.visible = out_t > 0.9 or human(); _walk(dt, up)
	doll.fx(flash * 0.3, Color(0.4, 1.0, 0.6, 0.5) if safe() else Color(1, 0.2, 0.25, 0.8) if mode in ["brace", "charge"] else Color(me().c, 0.2 + 0.4 * rig.atk), Color(0.6, 0.85, 1.1) if frozen else Color.WHITE)
	if bow_t >= 0.0 and doll.act < 0 and bow_t > bow_len - 1.8: doll.act = 7; doll.act_t = 0.0
	if not human(): _shell(dt)
	_aside(dt)
func _walk(dt: float, up: float) -> void: doll.animate(dt, spd if up < 0.6 else 0.0, up < 0.6, vel.y if up < 0.6 else 6.0, 0.0)
func _fade_shell() -> void:
	if out_t < 1.4: root.scale = Vector3.ONE * lerpf(1.0, 0.02, smoothstep(0.7, 1.4, out_t))
	elif root.visible: root.visible = false; for i in 12: Fx.smoke(position + Fx.rv() * 3.0 + Vector3.UP * 2.0, Color(0.85, 0.8, 0.72), 2, 2.4)
