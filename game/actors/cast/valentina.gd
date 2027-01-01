extends Persona
## THE ALGORITHM, and who everybody sees in it. The first half is the eye. Then it shuts, its screens fly out and become an audience, and VALENTINA steps
## onto the stage: she wants you in the light, she wants you to look, and she knows what you will do next. Her story is in core/tales/valentina.gd.

const LIGHT_R := 5.6
const SEATS := 36.0            # how far away the audience sits
const PINK := Color("ff5fb0"); const GOLD := Color("ffd98a")

var mic: MeshInstance3D
var was_at := Vector3.ZERO     # where the eye shut
var cheer := 0.0
var shine: Array = []          # the spotlight: [three places it goes to, seconds so far, seconds in all]
var shine_node: MeshInstance3D; var blinked_t := 0.0
var twins := {}                # player -> {rig, from, to, t, secs}: a copy of them that already knows
var glance := {}               # host: who was looking at her
var stare := 0.0; var ending := false; var dark := 0; var plain := false      # plain: she has taken all of it off

func _init() -> void:
	who = "valentina"; near_r = [9.0, 15.0]
	cards = {"valentina_spot": "In the Spotlight", "valentina_next": "You'd Do This Next", "valentina_encore": "Encore!", "valentina_duet": "Duet", "valentina_mail": "Fan Mail", "valentina_eyes": "Eyes on Me", "valentina_last": "One Last Song"}
func _v(d: Dictionary) -> void: super({"c": 6, "c2": 2}.merged(d, true) if phase == 2 else d)
func _model() -> void: super(); if Story.home("valentina"): big = 2.0; if doll: doll.scale = Vector3.ONE * big      # without the lights she is not that tall

func _dress() -> void:
	## What she sings into. All the rest of her is in actors/guise/valentina.gd.
	var m := Mk.new(); m.cyl(Vector3(0, 0.02, 0), 0.035, 0.052, 0.28, Color("74389a"), 8); m.cyl(Vector3(0, -0.13, 0), 0.042, 0.038, 0.04, Color("ffc533"), 8); m.cyl(Vector3(0, 0.1, 0), 0.056, 0.058, 0.03, Color("f03a80"), 8); m.cyl(Vector3(0, 0.185, 0), 0.07, 0.08, 0.045, Color(1, 1, 1, 0), 8)
	m.ball(Vector3(0, 0.29, 0), Vector3.ONE * 0.1, Color("c9d0e2"), 8, 6); m.cyl(Vector3(0, 0.285, 0), 0.105, 0.105, 0.025, Color("ffc533"), 8); for s in [-1.0, 1.0]: Guise.star(m, Vector3(0, 0.0, s * 0.055), 0.05, Color("ffc533"), Vector3.ZERO, 0.02)
	mic = _held(m)
func _come() -> void:
	was_at = position; cheer = 1.0; Sfx.at("roar_algorithm", position, 0.0, 1.3); _later(0.9, func(): _confetti(position, 40); Sfx.at("pickup_rare", position, 4.0))
	for k in 6: _later(0.2 * k, func(): Fx.beam(_gnd(position) + _dir(k * TAU / 6.0) * 7.0, position + _dir(k * TAU / 6.0) * 3.0 + Vector3.UP * 26.0, PINK if k % 2 else GOLD, 1.1, 2.4); Sfx.at("slot", position, 0.0, 0.9 + 0.1 * k))
func _go() -> void:
	_unlit(); _send_off(); stare = 0.0; ending = Story.page.get("said", {}).get("valentina.bow", "") == "va_end"; dark = 0
func host_tick(dt: float) -> void:
	super(dt); if dead or not ending or bow_t < 4.2: return
	## Once the lights are out she comes over, so that somebody can look at her for once.
	var near: Node3D = null; for p in Game.players(): if near == null or p.global_position.distance_to(position) < near.global_position.distance_to(position): near = p
	var o := near.global_position - position; o.y = 0.0; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 6.0)); if o.length() > 2.8: position = _gnd(position + o.normalized() * 4.6 * dt)
func _exit_tree() -> void: super(); _unlit()
func _confetti(q: Vector3, n: int) -> void:
	for i in n: Fx.p(q + Fx.rv() * 3.0 + Vector3.UP * 3.0, Fx.rv() * 8.0 + Vector3.UP * 9.0, [PINK, GOLD, Color("5cf2ff"), Color.WHITE][i % 4], 2.6, 0.2, 0.16, 6.0, 1.4, 0.0, 0.0, 2.0, 6.0)

# ------------------------------------------------------------------ the eye. It was the last thing in everybody's way before she came out of it, so each of its six asks for two things at once
func _wheel(n: int, s: float, a: float, o := {}) -> void: super(n, s, a, {"life": 4.7}.merged(o, true) if phase == 1 else o)      # as far as anybody stands from it, and no further: there is enough in the air already
func _hops(l: Array) -> void: for t in l: _then(t, func(): _act("roar"); _ring(_gnd(position), 60.0, 20.0, 9.0))
func _a_feed() -> float: _hops([2.9]); return super()      # go along with the gap, and hop
func _a_ads() -> float: _hops([2.3, 4.7]); _beat(1.2, 5.0, func(i): var q := _place(i, 3.0, 7.0); _tele(q, 3.4, 1.2, 11.0, 4); if i % 2: _volley(5, 0.7, 12.0), 0.8); return super()      # chosen for you
func _a_grid() -> float: _hops([2.0, 4.6]); _beat(1.3, 5.2, func(i): _volley(3 + i % 2, 0.9, 12.0, {"c": 5}), 1.0); return super()
func _a_predict() -> float: _hops([3.0]); _beat(1.6, 5.0, func(i): _ring_in(26, 8.5, i * 2.1), 1.1); return super()
func _a_recommend() -> float: _beat(1.4, 4.8, func(i): _bomb(_place(i, 3.0, 7.0), 4.2, 1.15, 9, 11.0), 0.9); return super()
func _a_trending() -> float: _hops([3.2]); _beat(1.2, 4.6, func(i): _bomb(_place(i, 2.0, 5.0), 4.6, 1.0, 10, 12.0), 1.0); return super()

# ------------------------------------------------------------------ her show
func _hold(secs: float) -> void: leap = [position, position, 0.0, secs, 0.0]; vel = Vector3.ZERO
func _lit(t: float) -> Vector3:
	var l: Array = shine[0]; return _gnd((l[0] as Vector3).lerp(l[1], smoothstep(1.3, 3.1, t)).lerp(l[2], smoothstep(3.9, 5.7, t)))
func _a_valentina_spot() -> float:       # stand in the light, go where it goes. It is not the only thing that wants to be there
	_named("valentina_spot"); _then(3.6, func(): _act("beat"); _ring(_gnd(position), 46.0, 18.0, 14.0))
	return _spotlight(6.6)
func _spotlight(secs: float) -> float:
	var q := _place(1, 4.0, 6.5); var u := arena - q; u.y = 0.0; u = (u.normalized() if u.length() > 4.0 else _way()).rotated(Vector3.UP, 0.6 * _side()); var r := _gnd(q + u * 9.0); _act("shine", [[q, r, _gnd(r + u.rotated(Vector3.UP, 1.7 * _side()) * 9.0)], secs])
	_beat(0.2, secs - 0.5, func(_i):
		if shine.is_empty() or shine[1] < 1.3: return
		var l := []; for k in _many(28): l.append(_lit(shine[1] + 0.9) + _way() * (LIGHT_R + 1.7 + 20.0 * randf()) + Vector3.UP * 13.0)
		_let_go(l, func(_p, _k): return Vector3.DOWN, 11.0, {"life": 1.3}), 0.2)
	_beat(1.1, secs - 2.4, func(_i): if not shine.is_empty(): _tele(_gnd(_lit(shine[1] + 1.1) + _way() * randf_range(1.2, 3.4)), 3.0, 1.05, 20.0), 1.3)
	_beat(1.25, secs - 1.0, func(i): _volley(6 + i % 2, 0.9, 10.0), 1.4); return secs + 0.2
func _a_valentina_next() -> float:       # she has already seen it: straight on, or right back again. So do something else
	_named("valentina_next"); var t := lerpf(1.35, 1.1, rush); _beat(1.05, 5.3, func(_i): for p in _alive(): _foretell(p, t), 0.5)
	_then(3.3, func(): _act("beat"); _ring(_gnd(position), 46.0, 18.0, 14.0)); _beat(0.95, 5.6, func(i): _wheel(18, 8.0, i * 0.33)); return 6.4
func _foretell(p: Node3D, t: float) -> void:
	var v: Vector3 = p.velocity; v.y = 0.0; v = v.limit_length(13.0); var q: Vector3 = p.global_position; _act("foretell", [p.pid, q, q + v * t, t])
	_tele(_gnd(q + v * t), 3.7, t, 11.0); _v({"wait": t, "f": "ring", "at": _gnd(q + v * t) + Vector3.UP, "u": _dir(q.x), "n": _many(12), "s": 7.5 * _pace(), "r0": 1.0, "life": 2.8})
	if v.length() > 3.0 and heat > 0.3: _tele(_gnd(q - v * t * 0.45), 2.8, t + 0.15, 11.0)
func _a_valentina_encore() -> float:     # the same song twice. The first time you find the gaps. The second time you had better know them
	_named("valentina_encore"); var slow := 0.95 * lerpf(1.35, 1.0, rush); var quick := slow * 0.66; _hold(slow * 4.0 + quick * 4.0 + 2.2); var d := _flat(position); var c := _mouth(); var off := 0.0; var song := []; var open := lerpf(1.25, 0.78, heat)
	for k in 4: off = clampf(off + randf_range(0.3, 0.62) * (_side() if k < 3 else -signf(off)), -1.0, 1.0); song.append(d.rotated(Vector3.UP, off))
	var play := func(u: Vector3, s: float) -> void: _act("beat"); _v({"f": "ring", "at": c, "u": -u, "arc": TAU - open, "n": _many(48), "s": s * _pace(), "r0": 1.2, "size": 0.66, "life": 38.0 / s, "c": 6, "c2": 5})
	for k in 4: _then(0.7 + slow * k, func(): play.call(song[k], 9.0))
	_beat(1.5, slow * 4.0, func(i): _volley(3 + i % 2, 0.5, 12.0), 1.2); _then(0.9 + slow * 4.0, func(): _act("encore")); var t := 1.9 + slow * 4.0
	for k in 4: _then(t + quick * k, func(): play.call(song[k], 11.0); _volley(3, 0.5, 12.0, {"c": 1}))
	_then(t + quick * 4.0, func(): _act("beat"); _ring(_gnd(position), 46.0, 19.0, 16.0)); return t + quick * 4.0 + 0.8
func _a_valentina_duet() -> float:       # she sings with somebody who does everything you like to do. Do not stand between them
	_named("valentina_duet"); var al := _alive(); var p: Node3D = al[randi() % al.size()]; var d: Vector3 = p.global_position - position; d.y = 0.0; var q := _gnd(p.global_position + d.normalized() * 13.0); var secs := 6.0
	_act("duet", [p.pid, q, secs]); var here := q + Vector3.UP * 1.6
	_beat(0.95, secs - 1.2, func(i):
		if i % 2 == 0: _act("beat"); _volley(7, 1.4, 8.5)
		else: _v({"f": "ring", "at": Vector3(here.x, target.center().y, here.z), "u": _aim(target, here) * Vector3(1, 0, 1), "arc": 1.4, "n": _many(7), "s": 8.5 * _pace(), "r0": 1.0, "life": 5.0, "c": 5, "c2": 2}), 0.9)
	_then(3.2, func(): _ring(q, 44.0, 17.0, 14.0))
	var s := _hand_of(p); if s.is_empty(): return secs + 0.3
	for k in 2: _then(1.6 + 1.7 * k, func():
		if not is_instance_valid(p) or p.down: return
		power.pot.cap = maxi(s.size(), 1); power.set_slots(s); power.mana = 99999; var tree := power.cast()
		if not tree.is_empty(): Net.cast_all("ecast", [eid, tree, here + _aim(p, here) * 1.2, _aim(p, here), randi(), minf(1.0, MIRROR[0] * might / maxf(peak(tree) * dm, 1.0))]))
	return secs + 0.3
func _hand_of(p: Node3D) -> Array:
	## What they shoot with, as far as it can be sung.
	var b: Array = Game.build_of(p.pid); if b.is_empty(): return []
	return b.pick_random().filter(func(x): return x != "" and (Mods.get_mod(x).type != Mods.T.STATIC or x in ["boom", "cryo", "short"]) and not x in ["blink", "tele", "nuke", "p_heal", "drone", "dnd", "crosspromo"]).map(func(x): return "slash" if Melee.swings(Mods.get_mod(x)) else Gags.plain(x))
func _a_valentina_mail() -> float:       # it gathers around you, and waits until you have read it. Go out between two letters before they come
	_named("valentina_mail"); var hang := 1.3; _beat(1.35, 5.0, func(i):
		var c: Vector3 = target.center(); var n := maxi(_many(18), 8); var l := []; for k in n: l.append(c + _dir(i * 0.4 + k * TAU / n) * (12.0 + 1.5 * (k % 2)))
		_act("post", [_gnd(c)]); _let_go(l, func(x, _k): return (c - x).normalized(), 0.4, {"life": hang + 0.05, "look": Barrage.PAGE if i % 2 else Barrage.HEART}); _then(hang, func(): _let_go(l, func(x, _k): return _aim(target, x), 8.0 * _pace(), {"life": 2.8, "look": Barrage.PAGE if i % 2 else Barrage.HEART})), 0.4)
	_beat(1.8, 4.6, func(i): _bomb(_place(i, 5.0, 9.0), 3.8, 1.15, 10, 20.0), 0.9); return 6.8
func _a_valentina_eyes() -> float:       # look at her when she says so. That is all she ever wanted
	_named("valentina_eyes"); var t := 1.7; _act("hint")
	for w in 3: _then(0.3 + 2.15 * w, func():
		glance.clear(); _act("eyes", [t]); var u := _flat(position).cross(Vector3.UP) * (1.0 if w % 2 else -1.0); _sheet(u, 19, 1.95, 9.0, _doors(19), {"size": 0.6}); if heat > 0.4: _then(0.8, func(): _sheet(-u, 19, 1.95, 9.0, _doors(19), {"size": 0.6, "c": 5}))
		_then(0.5, func(): for p in _alive(): _foretell(p, 1.35))      # and she would not stand still if she were you
		_then(t, func(): _act("check"); _then(0.4, func():
			var al := _alive(); var not_you := al.filter(func(p): return not glance.get(p.pid, true)); _act("say", ["unseen" if not not_you.is_empty() else "seen"])
			for p in not_you: _tele(_gnd(p.global_position), 3.6, 1.1, 26.0); _let_go(range(3).map(func(_i): return center()), func(x, i): return _aim(p, x).rotated(Vector3.UP, (i - 1) * 0.14), 12.0, {"size": 0.9})
			if not_you.is_empty(): _wheel(22, 8.0, w * 0.4)
			if w == 1: _ring(_gnd(position), 46.0, 18.0, 14.0))))
	_beat(1.4, 6.0, func(i): _wheel(12, 7.0, i * 0.33)); return 7.0
func looked(from: int, yes: bool) -> void: if Net.is_host: glance[from] = yes
func _last() -> float:                   # everything the audience knows by heart
	_named("valentina_last"); var s := _spotlight(7.4); for k in 4: _then(1.9 + 1.35 * k, func(): _act("beat"); _ring(_gnd(position), 46.0, 18.0, 14.0))
	_beat(0.62, s, func(i): _wheel(20, 8.0, i * 0.31, {"star": 5.0, "amp": 0.3})); return s + 0.4

# ------------------------------------------------------------------ what everybody sees
func on_act(k: String, a: Array) -> void:
	match k:
		"hint": if close_by(): Game.toast(Loc.t("Look at her when she says so"), me().c)
		"shine": _unlit(); shine = [a[0], 0.0, a[1]]; shine_node = Combat.I._tele_node(a[0][0], LIGHT_R, Color("ffd23f")); Game.ui.talk.lamp = [a[0][0], LIGHT_R]; Sfx.at("heavy", a[0][0], 0.0, 1.4)
		"foretell": _twin(a[0], a[1], a[2], a[3]); Sfx.at("ping", a[2], -8.0, 1.3)
		"beat": cheer = 1.0; doll.arm.l = 1.0; Fx.shell(position + Vector3.UP * 0.6, 7.0, PINK, 0.4, true); Sfx.at("thud", position, 2.0, 1.3)
		"encore": cheer = 1.0; _confetti(position, 30); Fx.word(center() + Vector3.UP * 3.4, Loc.t("Encore!"), GOLD, true, 1.6); Sfx.at("chime", position, 4.0, 0.9); Sfx.at("birds", position, 4.0, 1.4)
		"duet": var o: Vector3 = position - a[1]; o.y = 0.0; _twin(a[0], a[1], a[1] + o.normalized() * 0.1, a[2]); Fx.shell(a[1] + Vector3.UP, 5.0, Color("5cf2ff"), 0.6, true); if a[0] == Net.my_id: bark("sync")
		"post": Sfx.at("lady_page", a[0], 0.0, 1.2)
		"eyes": stare = a[0]; Fx.shell(center(), 12.0, GOLD, a[0]); Sfx.at("wind", position, 2.0, 1.3); Fx.word(center() + Vector3.UP * 3.4, Loc.t("Look at me!"), GOLD, true, a[0])
		"check":
			cheer = 1.0; var p := Game.player; var sees := p.look_dir().dot((center() - p.center()).normalized()) > 0.6; Fx.light(center(), Color.WHITE, 7.0, 30.0, 0.3); Sfx.at("slot", position, 4.0, 1.6)
			if close_by() and not p.down: Fx.word(p.center() + Vector3.UP * 1.6, Loc.t("Seen") if sees else Loc.t("Looked away"), Color("8dffb0") if sees else Color("ff7a7a"), true, 1.3)
			Story.ask("valentina", "eyes", [sees or p.down])
		"say": bark(a[0])
		_: super(k, a)
func _unlit() -> void:
	shine.clear(); if Game.ui: Game.ui.talk.lamp = []
	if is_instance_valid(shine_node): shine_node.queue_free()
	shine_node = null
func _twin(pid: int, from: Vector3, to: Vector3, secs: float) -> void:
	## A copy of somebody, made of light. It has already done what they are about to do.
	var p := Game.peer_node(pid); if p == null: return
	if not twins.has(pid): var r := Look.of(p); r.top_level = true; add_child(r); twins[pid] = {"rig": r}
	twins[pid].merge({"from": from, "to": to, "t": 0.0, "secs": secs}, true)
func _send_off() -> void: for q in twins.values(): q.rig.visible = false; q.secs = 0.0

func _aside(dt: float) -> void:
	var up := position.y - World.I.height(position.x, position.z, position.y); cheer = move_toward(cheer, 0.0, dt * 1.6); stare = maxf(stare - dt, 0.0)
	if stare > 0.0: doll.rot("arml", Vector3(2.7, 0, -0.7)); doll.rot("armr", Vector3(1.3, 0, -0.3)); doll.rot("forer", Vector3(1.7, 0, 0)); doll.rot("head", Vector3(0.1, 0, 0.18))
	elif up < 0.6 and doll.act < 0 and doll.arm.r < 0.1:
		doll.rot("armr", Vector3(1.15, 0, -0.35)); doll.rot("forer", Vector3(1.75, 0, 0)); if spd < 4.0: doll.rot("arml", Vector3(0.9 + 0.5 * sin(bt * 3.1), 0, -0.9 - 0.4 * sin(bt * 2.3)))      # singing
	for q in twins.values():
		if q.secs <= 0.0: continue
		q.t += dt; var u := clampf(q.t / q.secs, 0.0, 1.0); var r: Rig = q.rig; r.visible = u < 1.0; if u >= 1.0: q.secs = 0.0; _pop(r)
		else:
			var d: Vector3 = q.to - q.from; d.y = 0.0; r.global_position = _gnd((q.from as Vector3).lerp(q.to, u)); var o: Vector3 = d if d.length() > 0.5 else (target_of() - r.global_position); r.rotation.y = atan2(-o.x, -o.z); if d.length() <= 0.5 and fmod(q.t, 1.05) < dt: r.arm.r = 1.0
			r.animate(dt, d.length() / q.secs); r.fx(0.15, Color(PINK, 0.9), Color(1.2, 0.75, 1.1))
	if not shine.is_empty():
		shine[1] += dt; var q := _lit(shine[1]); if shine_node: shine_node.position = q + Vector3.UP * 0.1; shine_node.material_override.set_shader_parameter("prog", clampf(shine[1] / 1.3, 0.0, 1.0))
		Game.ui.talk.lamp = [q, LIGHT_R]; blinked_t -= dt; if blinked_t <= 0.0: blinked_t = 0.16; Fx.beam(q, q + Vector3(6.0, 24.0, 4.0), GOLD, 1.5, 0.3); Fx.light(q + Vector3.UP * 3.0, GOLD, 4.0, 13.0, 0.3)
		if shine[1] >= shine[2]: _unlit()
	if bow_t >= 0.0: _lights_out()
func target_of() -> Vector3: return Game.player.global_position
func _pop(r: Rig) -> void: Fx.sparks(r.global_position + Vector3.UP, PINK, 8, 6.0)
func _lights_out() -> void:
	## The screens go dark, one after the other, and then there is only a small light, and she is in it.
	if dark < 10 and bow_t > 0.7 + dark * 0.24: Sfx.at("fizzle", nodes["scr%d" % dark].global_position, 2.0, 0.8 + dark * 0.04); dark += 1
	if dark >= 10: Game.ui.talk.lamp = [position, 8.0]; if fmod(bt, 0.3) < get_process_delta_time(): Fx.light(position + Vector3.UP * 4.0, GOLD, 4.0, 14.0, 0.45)
	if ending: if bow_t > 3.5 and not plain: _off_air()
	if ending: doll.scale = Vector3.ONE * lerpf(big, 0.94, smoothstep(3.0, 4.2, bow_t))
func _off_air() -> void:
	## And once it is dark: no ring, no screens, no soles. Somebody in a hoodie.
	plain = true; var r := Guise.of(who, "home"); r.visible = doll.visible; r.rotation = doll.rotation; rig.add_child(r); doll.queue_free(); doll = r; Fx.sparks(center(), PINK, 18, 7.0); Sfx.at("fizzle", position, 0.0, 1.5)
func _shell(_dt: float) -> void:
	## The eye shuts for good. What it was made of takes a seat.
	var c := Vector3(arena.x, World.I.height(arena.x, arena.z, arena.y), arena.z); root.top_level = true; root.global_transform = Transform3D(Basis.IDENTITY, c); var k := smoothstep(0.6, 1.4, out_t)
	nodes.body.visible = k < 1.0; nodes.body.position = was_at - c + Vector3.UP * 9.0; nodes.body.scale = Vector3(1.0 + k, 1.0 - 0.98 * k, 1.0 + k) * lerpf(1.0, 0.4, k); nodes.body.rotation = Vector3(0, yaw, 0)
	for i in 10:
		var n: Node3D = nodes["scr%d" % i]; var a := i * TAU / 10.0 + bt * 0.03; var up := 9.0 + 2.0 * (i % 2) + sin(bt * 1.3 + i) * 0.4 + absf(sin(bt * 9.0 + i * 0.7)) * cheer * 1.6; var seat := _dir(a) * SEATS + Vector3.UP * up; var u := smoothstep(0.8 + i * 0.07, 2.0 + i * 0.07, out_t)
		n.position = (was_at - c + _dir(a) * 6.0 + Vector3.UP * 9.0).lerp(seat, u) + Vector3.UP * sin(u * PI) * 7.0; n.rotation = Vector3(0, a, sin(bt * 4.5 + i) * 0.12 * cheer); n.scale = Vector3(1, 1, 1) * lerpf(1.0, 4.2, u) * (1.0 + 0.1 * cheer)
		if bow_t >= 0.0: var off := clampf((bow_t - 0.7 - i * 0.24) * 6.0, 0.0, 1.0); n.scale.y *= 1.0 - 0.97 * off; n.scale.x *= 1.0 - smoothstep(0.5, 1.0, off); n.visible = off < 1.0
