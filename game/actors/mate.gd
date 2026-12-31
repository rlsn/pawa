class_name Mate
extends CharacterBody3D
## An AI teammate. The host's game runs all of it: MateMind says what it wants, MateLegs how to get there, and this is the body that
## walks, shoots, gets hurt and goes down by the same numbers as a Player. On every other screen it is only drawn, like a Puppet
## (remote). It never reads what the player on this machine has: its own numbers are in stat() and has().

const TURN := 13.0             # how fast it turns to what it looks at, as in 1 - exp(-TURN dt). Nobody snaps around in one frame
const SEND := 0.066            # seconds between two messages about where it is, as for a player
const LOST_T := 0.8            # its legs have to say for so long that there is no way before it is carried over
const BACK_UP := 60.0          # seconds after which it gets up by itself when everybody has walked away. It is no reason to turn round
const FLAGS := {"ground": 1, "down": 2, "firing": 4, "swim": 8, "gliding": 16, "helping": 32}

# who it is
var pid := 0                   # below zero, see Mates.PID: it is nobody in the room, so loot, credit and messages pass it by
var pname := ""
var color := 0
var look: Array = []
var role := "auto"
var level := 0                 # what its build is made for
var luck := 0                  # the seed of that build
var remote := false            # somebody else's machine runs it, and we only draw it

# how it is
var hp := 100.0
var max_hp := 100.0
var down := false
var powers: Array[Power] = []
var perks: Array = []
var kit := {}
var leader: Node3D             # the human it goes with
var orders := {"k": "follow", "at": Vector3.INF, "eid": 0, "by": 0}
var yaw := 0.0
var pitch := 0.0
var face := 0.0
var dashes := 2.0
var swim := false
var dive := false
var help_t := 0.0              # how long it has been getting somebody up, see Rescue
var gliding := false
var rig: Rig

# what it is up to
var mind := MateMind.new()
var legs := MateLegs.new()
var plan := {}                 # what the mind said last
var step := {}                 # and the legs
var aim := Vector3.ZERO        # where it wants to look
var bot := {}                  # tests: what to do instead of asking the mind, see MateMind.think
var god := false               # tests

# the body, as in Player
var jumps := 0; var coyote := 0.0; var jbuf := 0.0; var lifts := 0; var launched := false; var hop := 0.0
var dash_t := 0.0; var dash_dir := Vector3.ZERO; var dodge_t := 0.0
var iframe := 0.0; var grace := 0.0; var worst := 0.0; var more := 0; var shaken := 0.0; var volley := 0.0
var hurt_t := 99.0; var fire_t := 99.0; var flow := 0.0; var sprinting := false
var burn := 0.0; var tox := 0.0; var chill := 0.0; var wet_t := 0.0; var cold := 0.0; var roof_t := 0.0; var roofed := false
# what hitting somebody up close gives it, see Melee.landed
var brace_t := 0.0; var guard_t := 0.0; var stamps := 0; var stamp_t := 0.0; var grease_at := -9.0
var was_floor := true; var fall_v := 0.0; var lost_t := 0.0; var down_t := 0.0; var send_t := 0.0; var leech_left := 0.0
var holding := [false, false]
var smooth := Smooth.new(); var seen_at := Vector3.ZERO
var _pas := {}
# as somebody else tells it
var tp := Vector3.ZERO; var ty := 0.0; var ground := true; var firing := false; var got := false; var age := 0.0; var raised := 0.0

func _ready() -> void:
	collision_layer = 0 if remote else 2; collision_mask = 0 if remote else 1 | 8 | ZenAlpaca.LAYER
	floor_max_angle = deg_to_rad(52); floor_snap_length = 0.5; safe_margin = 0.02
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.38; c.height = 1.75; cs.shape = c; cs.position.y = 0.875; add_child(cs)
	rig = Look.hero(color, look); add_child(rig); aim = global_position + Vector3.FORWARD * 10.0

# ------------------------------------------------------------------ what others ask
func center() -> Vector3: return global_position + Vector3.UP * 0.95
func can_be_hit() -> bool: return not down and iframe <= 0.0
func aim_flat() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func look_dir() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func aim_point() -> Vector3: return aim if (aim - center()).dot(look_dir()) > 0.0 else center() + look_dir() * 60.0
func stat(k: String) -> float: return _pas.get(k, 0.0)
func has(k: String) -> bool: return k in perks
func say(key: String, args := []) -> void: MateTalk.say(self, key, args)

func wear(k: Dictionary, whole := true) -> void:
	## A build from MateKit: the powers it holds, its perks and its numbers.
	kit = k; perks = k.get("perks", []).duplicate(); powers = []
	for q in k.get("powers", []): powers.append(Power.new(q.pot, q.slots))
	recompute(); if whole: hp = max_hp
	hp = minf(hp, max_hp)

func recompute() -> void:
	## Game.recompute() for one who is not the player.
	_pas = {}; var s: Dictionary = kit.get("stats", {})
	for k in s: _wear(k, s[k])
	for p in powers: var d := p.passives(); for k in d: _wear(k, d[k])
	for k in perks: if Game.PERKS.has(k): for q in Game.PERKS[k][2]: _wear(q, Game.PERKS[k][2][q])
	if powers.size() == 2: powers[0].other = powers[1].slots; powers[1].other = powers[0].slots; powers[0].other_pot = powers[1].pot; powers[1].other_pot = powers[0].pot
	for p in powers:
		if p.tidy != has("filing"): p.tidy = has("filing"); p.reset()
		p.regen_mult = (1.0 + stat("regen")) * (0.5 if Floors.on("dry") else 1.0); p.boost = {"dm": dmg_mult(), "crit": stat("crit"), "melee": stat("melee"), "gold": 0, "opinion": 0, "interest": 0}
	max_hp = maxf(float(kit.get("max_hp", 100.0)) * Asc.body(), 1.0)
func _wear(k: String, v: float) -> void: _pas[k] = 1.0 - (1.0 - _pas.get(k, 0.0)) * (1.0 - v) if k in ["armor", "eres", "guard"] else _pas.get(k, 0.0) + v
func dmg_mult() -> float: return (1.0 + stat("dmg")) * (2.0 if has("allin") else 1.0)

# ------------------------------------------------------------------ every step
func _physics_process(dt: float) -> void:
	if remote or not Game.playing: return
	_clocks(dt)
	plan = _decide(dt)
	if plan.get("look", Vector3.INF).is_finite(): aim = plan.look
	_turn(dt); _move(dt); _powers(dt); _help(dt); _net(dt)

func _decide(dt: float) -> Dictionary:
	if down: return {}
	return bot if not bot.is_empty() else mind.think(self, dt)

func _clocks(dt: float) -> void:
	dodge_t = maxf(dodge_t - dt, 0.0); iframe = maxf(iframe - dt, 0.0); grace = maxf(grace - dt, 0.0); shaken = maxf(shaken - dt, 0.0); hurt_t += dt; fire_t += dt; brace_t = maxf(brace_t - dt, 0.0); guard_t = maxf(guard_t - dt, 0.0); stamp_t = maxf(stamp_t - dt, 0.0); leech_left = minf(leech_left + max_hp * Player.LEECH * dt, max_hp * Player.LEECH)
	dashes = minf(dashes + dt * Player.DASH_BACK * Asc.legs() * (1.0 + stat("dash")), 2.0 + stat("dashes"))

func _turn(dt: float) -> void:
	var o := aim - (center() + Vector3.UP * 0.42); if o.length() < 0.3 or down: return
	var k := 1.0 - exp(-dt * TURN); yaw = lerp_angle(yaw, atan2(-o.x, -o.z), k); pitch = lerpf(pitch, clampf(atan2(o.y, Vector2(o.x, o.z).length()), -1.45, 1.4), k)

func _move(dt: float) -> void:
	## The same feet as Player._physics_process, steered by MateLegs instead of keys.
	var go: Vector3 = plan.get("go", Vector3.INF); step = legs.step(self, go, float(plan.get("near", 1.0)), plan.get("run", false), dt) if go.is_finite() and not down else {}
	var wish: Vector3 = step.get("wish", Vector3.ZERO) if not down else Vector3.ZERO; wish = wish.limit_length(1.0); var flat := Vector3(wish.x, 0.0, wish.z)
	if step.get("jump", false) or plan.get("jump", false): jbuf = 0.14
	var to: Vector3 = plan.get("dash", Vector3.ZERO); if to == Vector3.ZERO and step.get("dash", false): to = wish
	if to != Vector3.ZERO: dash(to)
	if step.get("lost", false): lost_t += dt
	else: lost_t = 0.0
	if lost_t > LOST_T: lost_t = 0.0; catch_up(); return
	sprinting = (plan.get("run", false) or step.get("run", false)) and flat.length() > 0.5 and not swim and fire_t > 0.35
	flow = move_toward(flow, 1.0 if sprinting and fire_t > 1.2 and hurt_t > 2.0 else 0.0, dt * (0.4 if sprinting and fire_t > 1.2 else 3.0))
	var sp := ((Player.SWIM if swim else Player.WALK) if not sprinting else lerpf(Player.SPRINT, Player.FLOW, smoothstep(0.35, 1.0, flow))) * (1.0 + stat("speed")) * (1.0 - (0.0 if has("frost") else chill) * 0.45)
	if fire_t < 0.35: sp = minf(sp, Player.FIRING * (1.0 + stat("speed")))
	var h := Vector3(velocity.x, 0, velocity.z); var on := is_on_floor()
	if on:
		coyote = 0.12; jumps = 1 + int(stat("jumps")); launched = false; if not was_floor: rig.land = clampf(-fall_v / 26.0, 0.0, 1.0)
		h = h.move_toward(flat * sp, (95.0 if flat.length() > 0.1 else 75.0) * dt * (1.0 if h.length() < sp + 6.0 else 0.35))
	else: coyote -= dt; h = h.move_toward(flat * maxf(sp, minf(h.length(), 34.0)), 42.0 * dt) if flat.length() > 0.1 else h.move_toward(Vector3.ZERO, 7.0 * dt)
	was_floor = on; fall_v = velocity.y; velocity.x = h.x; velocity.z = h.z; jbuf -= dt
	velocity.y = maxf(velocity.y - Player.GRAV * (0.72 if velocity.y > 0.0 and jbuf > -0.4 else 1.0) * dt, -58.0)
	if jbuf > 0.0 and not down:
		if coyote > 0.0: _jump(Player.JUMP); coyote = 0.0
		elif jumps > 0: jumps -= 1; _jump(Player.JUMP * 0.98)
	if dash_t > 0.0:
		dash_t -= dt; velocity = dash_dir * 33.0; velocity.y = maxf(velocity.y, 0.5); if dash_t <= 0.0: velocity = dash_dir * maxf(sp, 14.0)
	move_and_slide()
	var g := World.I.height(global_position.x, global_position.z, global_position.y); if global_position.y < g - 3.0: global_position.y = g + 0.5; velocity.y = 0.0

func _jump(v: float) -> void: velocity.y = v; jbuf = 0.0; launched = false; Sfx.at("jump", global_position, -16.0)
func dash(d: Vector3) -> bool:
	if dash_t > 0.0 or down or dashes < 1.0: return false
	dashes -= 1.0; dodge_t = 0.26; dash_dir = d.normalized(); dash_t = 0.17; iframe = maxf(iframe, 0.26); Sfx.at("dash", global_position, -10.0)
	for i in 10: Fx.p(center() + Fx.rv() * 0.5, -dash_dir * 6.0, Game.HERO_COLORS[color], 0.35, 0.3, 0.02, 0.0, 2.0)
	return true

func lunge(d: Vector3, t: float) -> void:
	var f := Vector3(d.x, 0.0, d.z); if down or f.length() < 0.05: return
	dash_dir = f.normalized(); dash_t = maxf(dash_t, t); iframe = maxf(iframe, 0.2); if d.y > 0.25: velocity.y = maxf(velocity.y, d.y * 16.0)
func launch(v: float) -> void: velocity.y = maxf(velocity.y, v); launched = true; coyote = 0.0; jumps = maxi(jumps, 1)
func updraft() -> void: if lifts < 3: launch(19.0 * pow(0.6, lifts)); lifts += 1
func teleport(p: Vector3) -> void: global_position = Realms.reach(global_position, p); velocity *= 0.4; iframe = maxf(iframe, 0.2)

func put(p: Vector3) -> void:
	## Somewhere else at once, and nothing of what it was doing comes along.
	Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); global_position = p; velocity = Vector3.ZERO; dash_t = 0.0; lost_t = 0.0; iframe = maxf(iframe, 1.0); smooth = Smooth.new(); legs = MateLegs.new(); Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); Sfx.at("blink", p, -8.0)
func catch_up() -> void:
	## There is no way to walk to its leader, so it turns up beside them.
	if is_instance_valid(leader): put(MateLegs.beside(leader, Mates.I.rng))

# ------------------------------------------------------------------ shooting
func _powers(dt: float) -> void:
	for p in powers: p.tick(dt)
	var fire: Array = plan.get("fire", [false, false]); holding = [false, false]; if down: return
	for i in mini(powers.size(), 2): holding[i] = fire[i]; if fire[i] and powers[i].ready(): _fire(i, powers[i])

func _fire(i: int, pw: Power) -> void:
	pw.cond.low = hp < max_hp * 0.5; pw.cond.air = not is_on_floor(); pw.cond.calm = fire_t > 2.0
	var tree := pw.cast(); if pw.waiting: return
	fire_t = 0.0; if tree.is_empty(): return
	var side := aim_flat().cross(Vector3.UP) * (0.42 if i == 1 else -0.42); var mz := center() + Vector3.UP * 0.42 + side + look_dir() * 0.55
	var dir := (aim - mz).normalized(); if dir.dot(look_dir()) < 0.3: dir = look_dir()
	var af: Dictionary = pw.pot.affix
	send([i, tree, mz, dir, randi(), dmg_mult(), (1.0 + 0.3 * Mods.bonus(af, "speed")) * pw.pot.get("speed", 1.0), 1.0 + 0.25 * Mods.bonus(af, "size"), pw.pot.spread, stat("crit") + 0.12 * Mods.bonus(af, "crit")], af)

func send(pr: Array, af := {}) -> void:
	## Fire here and on every other screen.
	Combat.I.cast(_ctx(pr, true, af), pr[1], pr[2], pr[3]); _show_cast(pr); Net.send_all("matecast", [pid] + pr)
func _ctx(pr: Array, auth: bool, af := {}) -> Dictionary: var c := Player.ctx(pr, auth, self, af); c["mate"] = pid; return c      # see Combat.doer
func _show_cast(pr: Array) -> void:
	if pr[0] < 2: rig.arm["l" if pr[0] == 0 else "r"] = 1.0      # 2: not from a hand
	Melee.wield(rig, pr[0], pr[1]); Sfx.at(Player._snd(Mods.at(pr[1][1][0][0])), pr[2], -10.0)
func heard_cast(pr: Array) -> void: Combat.I.cast(_ctx(pr, false), pr[1], pr[2], pr[3]); _show_cast(pr)

# ------------------------------------------------------------------ getting hurt
func hurt(dmg: float, el: int, kb: Vector3, _src, dot := false, _by := "", _from := []) -> void:
	## Same arguments as Player.hurt. Only the host decides about it.
	if remote or down or god or not Game.playing or not dot and (iframe > 0.0 or shaken > 0.0 and grace <= 0.0): return
	if not dot: dmg = minf(dmg, max_hp * Player.MOST)
	dmg *= (1.0 - stat("armor")) * (1.0 - stat("eres") if el & 15 else 1.0); if not dot: velocity += kb; hurt_t = 0.0; grace = 0.12; shaken = maxf(shaken, grace + 0.8 * dmg / max_hp); rig.fx(1.0, Color(0, 0, 0, 0))
	hp -= dmg; if hp <= 0.0: fall()

func bump(a: Array) -> void:
	## A monster that runs somebody over tells them, see Player._ready.
	var by = Enemies.I.by_id.get(a[2]) if a.size() > 2 else Enemies.I.boss
	if a[0] > 0.0: hurt(a[0], 0, a[1], by)
	elif can_be_hit(): velocity += a[1]

func fall() -> void: hp = 0.0; down = true; down_t = 0.0; burn = 0.0; tox = 0.0; help_t = 0.0; Net.cast_all("matedown", [pid])
func get_up(f: float) -> void:
	## Back on its feet with a part of its health.
	if not down: return
	down = false; hp = max_hp * f; iframe = 2.5; velocity = Vector3.ZERO; raised = 1.5; Rescue.up(self)
func raise() -> void:
	## Somebody here got it up. The host has the last word, see Mates.
	if not down: return
	if remote: down = false; raised = 1.5; Rescue.up(self)
func heal(v: float, show := false, _share := true) -> void:
	if down: return
	var was := hp; hp = minf(hp + v * Asc.heal(), max_hp); if show and hp - was >= 1.0: Fx.number(center() + Vector3.UP, hp - was, Color("7dff9a"), false, Kit.plus(roundf(hp - was)))

func sip(v: float) -> void: v = minf(v, minf(leech_left, max_hp - hp)); if v > 0.0 and not down: leech_left -= v; heal(v)

func _help(dt: float) -> void:
	## Getting somebody up: as long as it wants to and somebody is there.
	var pal: Node3D = Rescue.target(self) if plan.get("help", false) and not down else null
	if pal == null or pal.global_position.distance_to(global_position) > Team.aid_r(self): help_t = 0.0; return
	help_t += dt; if help_t < Team.aid_t(self): return
	help_t = 0.0; if pal is Mate: pal.get_up(0.3)
	else: Net.send_to(pal.pid, "revive", []); if pal.has_method("raise"): pal.raise()

# ------------------------------------------------------------------ for the others in the room
func _net(dt: float) -> void:
	send_t -= dt; if send_t > 0.0 or not Net.online or Net.peers.is_empty(): return
	send_t = SEND; Net.send_all("matepos", [pid, pack()])
func pack() -> PackedByteArray:
	## The same bytes as Player._net sends.
	var b := PackedByteArray(); b.resize(24); var p := global_position
	b.encode_float(0, p.x); b.encode_float(4, p.y); b.encode_float(8, p.z); b.encode_half(12, velocity.x); b.encode_half(14, velocity.y); b.encode_half(16, velocity.z)
	b.encode_u8(18, int(fposmod(face, TAU) / TAU * 255)); b.encode_s8(19, int(pitch * 80)); b.encode_u8(20, int(is_on_floor()) | int(down) << 1 | int(fire_t < 1.0) << 2 | int(swim) << 3 | int(gliding) << 4 | int(help_t > 0.0) << 5 | rig.dance << 6); b.encode_u16(21, int(clampf(hp, 0.0, 65535.0))); b.encode_u8(23, int(clampf(max_hp / 5.0, 0, 255)))
	return b
func unpack(b: PackedByteArray) -> void:
	if b.size() < 24: return
	tp = Vector3(b.decode_float(0), b.decode_float(4), b.decode_float(8)); velocity = Vector3(b.decode_half(12), b.decode_half(14), b.decode_half(16)); ty = b.decode_u8(18) / 255.0 * TAU; pitch = b.decode_s8(19) / 80.0; yaw = ty
	var f := b.decode_u8(20); age = 0.0; ground = f & 1 != 0; var was := down; down = f & 2 != 0 and raised <= 0.0; firing = f & 4 != 0; swim = f & 8 != 0; gliding = f & 16 != 0; rig.helping = f & 32 != 0; rig.dance = f >> 6; hp = b.decode_u16(21); max_hp = b.decode_u8(23) * 5.0
	if was and not down and raised <= 0.0: Rescue.up(self)
	if not got or position.distance_to(tp) > 25.0: position = tp; got = true; visible = true

# ------------------------------------------------------------------ what you see
func _process(dt: float) -> void:
	raised = maxf(raised - dt, 0.0)
	if remote: _follow(dt)
	else: seen_at = smooth.at(global_position); rig.position = seen_at - global_position
	var fl := Vector3(velocity.x, 0, velocity.z); var busy := firing if remote else fire_t < 1.0
	if not remote:
		var to := yaw if busy or fl.length() < 1.0 else atan2(-fl.x, -fl.z); var pal: Node3D = Rescue.target(self) if help_t > 0.0 else null
		if pal: var o := pal.global_position - global_position; to = atan2(-o.x, -o.z)
		if not down: face = lerp_angle(face, to, 1.0 - exp(-dt * 14.0))
		rig.helping = help_t > 0.0
	rig.rotation.y = face; Daily.wear(rig, true); rig.swim = swim; rig.under = dive or remote and Geo.where(position) == 3; rig.busy = busy
	if down: Rescue.lie(self, dt); return
	rig.rotation.x = 0.0; rig.rotation.z = 0.0; rig.tilt = atan2(velocity.y, maxf(fl.length(), 1.0)) if rig.under else 0.0; Emote.step(self, dt)
	rig.animate(dt, velocity.length() if rig.under else fl.length(), (ground if remote else is_on_floor()) or swim, velocity.y, pitch if busy else 0.0, 0.0); rig.fx(clampf(1.0 - hurt_t * 6.0, 0.0, 1.0), Color(0, 0, 0, 0))

func _follow(dt: float) -> void:
	## Between two messages from the host.
	age += dt; if age < 0.6: tp += velocity * dt * 0.8
	position = position.lerp(tp, 1.0 - exp(-dt * 14.0)); face = lerp_angle(face, ty, 1.0 - exp(-dt * 14.0)); help_t = help_t + dt if rig.helping and not down and age < 1.0 else 0.0