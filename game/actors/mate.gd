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

const STEADY := true           # nothing throws it about while it gets somebody up. It takes the damage all the same. A mark on the ground would throw it five metres, and it would begin again

# It has drinks of its own, and nothing else to heal itself with. They do what yours do, see Game.drink.
static var cola := true        # the lab turns it off to compare
const CANS := 2                # so many it can carry
const CAN_T := 75.0            # seconds until it has another one
const THIRST := 0.45           # with less of its health than this it drinks
const SWIG := 0.5              # what one gives back, as a share of its health
const SIP_T := 8.0             # seconds between two of them

## What works in its hands. MateKit only builds with these, and test_mate checks that.
## Perks: the ones that are numbers, and those that this file knows. The rest lives in PerkFx, which belongs to the player's own screen.
const PERKS := ["cardio", "legday", "vits", "fiber", "thick", "vamp", "insure", "dash", "crit", "ads", "rubber", "bogo", "buffet", "filing", "commis", "deadline", "allin", "space", "block", "soles", "shots", "spf", "umbrella", "chaser", "aid", "lead"]
## Modules that would do nothing for it or go wrong: they need a purse, a run, a grudge or a blade of its own (BladeSkills), or carry it off without asking its legs.
## They never reach the player instead, see Combat.doer.
const NOT_FOR := ["gold", "interest", "tips", "vending", "opinion", "super", "overpaid", "grudge", "passon", "encore", "fineprint", "decoy", "bottle", "desk", "dance", "blink", "tele", "grapple", "p_gold", "p_rock", "p_glow",
	"reclaim", "broomswing", "decline", "cosign", "annual", "roundtrip", "critsip", "strike3", "shrine"]

# who it is
var pid := 0                   # below zero, see Mates.PID: it is nobody in the room, so loot, credit and messages pass it by
var pname := ""
var called := ""               # the same in English, for saves and for the others in the room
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
var cans := float(CANS)        # what it has left to drink. The part after the point is how far along the next one is
var sip_t := 0.0
var gliding := false
var rig: Rig

# what it is up to
var mind := MateMind.new()
var legs := MateLegs.new()
var pace := MateKit.Pace.new()      # how strong it is next to its leader
var plan := {}                 # what the mind said last
var step := {}                 # and the legs
var aim := Vector3.ZERO        # where it wants to look
var bot := {}                  # tests: what to do instead of asking the mind, see MateMind.think
var god := false               # tests

static var prof := 0           # microseconds spent on them so far, for tests
static var prof_mind := 0      # and how many of those thinking

# the body, as in Player
var jumps := 0; var coyote := 0.0; var jbuf := 0.0; var lifts := 0; var launched := false; var held := false; var hop := 0.0; var under := 0.0; var pad_t := 0.0
var dash_t := 0.0; var dash_dir := Vector3.ZERO; var dodge_t := 0.0
var iframe := 0.0; var grace := 0.0; var worst := 0.0; var more := 0; var shaken := 0.0; var volley := 0.0
var hurt_t := 99.0; var fire_t := 99.0; var flow := 0.0; var sprinting := false
var burn := 0.0; var tox := 0.0; var chill := 0.0; var wet_t := 0.0; var cold := 0.0; var roof_t := 0.0; var roofed := false
# what hitting somebody up close gives it, see Melee.landed
var brace_t := 0.0; var guard_t := 0.0; var stamps := 0; var stamp_t := 0.0; var grease_at := -9.0; var combo := 0; var casts := 0; var kills := 0
# and what its own modules and perks do to it, see Gags
var veil_t := 0.0; var hurry_t := 0.0; var leave_t := 0.0; var block_t := 0.0; var insure_t := 0.0
var wx := {}                   # the weather where it stands, see Weather.K
var hurt_by := 0               # the monster that hit it last
var cause := ["", ""]          # what took its health last: how, and whose doing it was, as in Player
var was_floor := true; var fall_v := 0.0; var lost_t := 0.0; var down_t := 0.0; var send_t := 0.0; var leech_left := 0.0
var holding := [false, false]; var again := [0.0, 0.0]      # the triggers, and how long each hand still has to wait for what it left behind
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
	for q in k.get("powers", []): var p := Power.new(q.pot, q.slots); p.grow = q.get("grow", {}); p.reset(); powers.append(p)
	recompute(); if whole: hp = max_hp
	hp = minf(hp, max_hp)

func recompute() -> void:
	## Game.recompute() for one who is not the player.
	_pas = {}; var s: Dictionary = kit.get("stats", {})
	for k in s: _wear(k, s[k])
	for p in powers: var d := p.passives(); for k in d: _wear(k, d[k])
	for k in perks: if Game.PERKS.has(k): for q in Game.PERKS[k][2]: _wear(q, Game.PERKS[k][2][q])
	if powers.size() == 2: powers[0].other = powers[1].slots; powers[1].other = powers[0].slots; powers[0].other_pot = powers[1].pot; powers[1].other_pot = powers[0].pot
	for i in powers.size():
		var p := powers[i]; if p.tidy != has("filing"): p.tidy = has("filing"); p.reset()
		p.regen_mult = (1.0 + stat("regen")) * (0.5 if Floors.on("dry") else 1.0); p.boost = {"dm": dmg_mult(i), "crit": stat("crit"), "melee": stat("melee"), "gold": 0, "opinion": 0, "interest": 0}
	max_hp = maxf((float(kit.get("max_hp", 100.0)) + stat("hp")) * (0.5 if has("allin") else 1.0) * Asc.body(), 1.0)
func _wear(k: String, v: float) -> void: _pas[k] = 1.0 - (1.0 - _pas.get(k, 0.0)) * (1.0 - v) if k in ["armor", "eres", "guard"] else _pas.get(k, 0.0) + v
func use(i: int) -> Dictionary: var l: Array = kit.get("powers", []); return l[i].get("use", {}) if i < l.size() else {}      # what a hand is for, see MateKit.use
func dmg_mult(i := -1) -> float:
	## i: which hand. One that heals grows by another measure than one that shoots, see MateKit.
	var hand: Dictionary = kit.powers[i] if i >= 0 and i < kit.get("powers", []).size() else {}; return float(hand.get("dm", 1.0 + stat("dmg"))) * (MateKit.pull(kit) if MateKit.hits(hand) else 1.0) * (2.0 if has("allin") else 1.0) * (1.25 if _chasing() else 1.0) * (1.0 + (stat("theme") if is_instance_valid(Game.boss) and Game.boss.position.distance_to(global_position) < 140.0 else 0.0))

# ------------------------------------------------------------------ every step
func _physics_process(dt: float) -> void:
	if remote or not Game.playing: return
	var t0 := Time.get_ticks_usec(); _clocks(dt); wx = Weather.I.at(global_position)
	plan = _decide(dt); var to: Vector3 = plan.get("look", Vector3.INF); if to.is_finite(): aim = to
	_status(dt); _turn(dt); _move(dt); _powers(dt); _help(dt); _drink(); _net(dt); prof += Time.get_ticks_usec() - t0

func _decide(dt: float) -> Dictionary:
	if down: return {}
	if not bot.is_empty(): return bot
	var t0 := Time.get_ticks_usec(); var out := mind.think(self, dt); prof_mind += Time.get_ticks_usec() - t0; return out

func _clocks(dt: float) -> void:
	dodge_t = maxf(dodge_t - dt, 0.0); iframe = maxf(iframe - dt, 0.0); grace = maxf(grace - dt, 0.0); shaken = maxf(shaken - dt, 0.0); hurt_t += dt; fire_t += dt; firing = fire_t < 0.35; brace_t = maxf(brace_t - dt, 0.0); guard_t = maxf(guard_t - dt, 0.0); stamp_t = maxf(stamp_t - dt, 0.0)
	veil_t = maxf(veil_t - dt, 0.0); hurry_t = maxf(hurry_t - dt, 0.0); leave_t = maxf(leave_t - dt, 0.0); if leave_t > 0.0: iframe = maxf(iframe, 0.1)
	block_t = maxf(block_t - dt, 0.0); pad_t = maxf(pad_t - dt, 0.0); under = maxf(under - dt, 0.0); insure_t = maxf(insure_t - dt, 0.0)
	dashes = minf(dashes + dt * Player.DASH_BACK * Asc.legs() * (1.0 + stat("dash")), 2.0 + stat("dashes"))

func _turn(dt: float) -> void:
	var o := aim - (center() + Vector3.UP * 0.42); if o.length() < 0.3 or down: return
	var k := 1.0 - exp(-dt * TURN); yaw = lerp_angle(yaw, atan2(-o.x, -o.z), k); pitch = lerpf(pitch, clampf(atan2(o.y, Vector2(o.x, o.z).length()), -1.45, 1.4), k)

func _chasing() -> bool: return has("chaser") and Weather.I.name_at(global_position) != "clear"
func _move(dt: float) -> void:
	## The same feet as Player._physics_process, steered by MateLegs instead of keys. Whoever changes how a player moves changes it here as well: test_mate compares the two.
	var go: Vector3 = plan.get("go", Vector3.INF); step = legs.step(self, go, float(plan.get("near", 1.0)), plan.get("run", false), dt) if go.is_finite() and not down else {}
	var wish: Vector3 = (step.get("wish", Vector3.ZERO) as Vector3).limit_length(1.0); var flat := Vector3(wish.x, 0.0, wish.z)
	if step.get("jump", false) or plan.get("jump", false): jbuf = 0.14
	var to: Vector3 = plan.get("dash", Vector3.ZERO); if to == Vector3.ZERO and step.get("dash", false): to = wish
	if to != Vector3.ZERO: dash(to)
	lost_t = lost_t + dt if step.get("lost", false) else 0.0; if lost_t > LOST_T: catch_up(); return
	var gale := Weather.I.wind(global_position) if wx.has("wind") else Vector3.ZERO
	sprinting = (plan.get("run", false) or step.get("run", false)) and flat.length() > 0.5 and not swim and fire_t > 0.35 and not down
	flow = move_toward(flow, 1.0 if sprinting and fire_t > 1.2 and hurt_t > 2.0 else 0.0, dt * (0.4 if sprinting and fire_t > 1.2 else 3.0))
	var sp := ((Player.SWIM if swim else Player.WALK) if not sprinting else lerpf(Player.SPRINT, Player.FLOW, smoothstep(0.35, 1.0, flow))) * (1.0 + stat("speed")) * (1.0 - (0.0 if has("frost") else chill) * 0.45)
	if fire_t < 0.35: sp = minf(sp, Player.FIRING * (1.0 + stat("speed")))
	sp *= (1.0 + wx.get("speed", 0.0)) * (1.15 if _chasing() else 1.0) * (1.0 + 0.2 * flat.dot(gale))
	_wade(wish)
	var h := Vector3(velocity.x, 0, velocity.z); var on := is_on_floor()
	if dive: coyote = 0.0
	elif on:
		coyote = 0.12; jumps = 1 + int(stat("jumps")); launched = false; held = false; if velocity.y < 1.0: lifts = 0
		if not was_floor:
			rig.land = clampf(-fall_v / 26.0, 0.0, 1.0)
			if fall_v < -9.0: Sfx.at("land", global_position, clampf(-24.0 - fall_v * 0.5, -22.0, -8.0)); Fx.smoke(global_position, Color(0.8, 0.77, 0.7), 5, 0.9, 0.5)
		h = h.move_toward(flat * sp, (95.0 if flat.length() > 0.1 else 75.0) * dt * (1.0 if h.length() < sp + 6.0 else 0.35))
	else:
		coyote -= dt; h = h.move_toward(flat * maxf(sp, minf(h.length(), 34.0)), 42.0 * dt) if flat.length() > 0.1 else h.move_toward(Vector3.ZERO, 7.0 * dt)
		h += gale * 13.0 * dt
	was_floor = on; fall_v = velocity.y; velocity.x = h.x; velocity.z = h.z; jbuf -= dt
	if dive: _swim(dt, wish, sp, gale)
	elif swim:
		wet_t = 4.0; burn = 0.0; lifts = 0; hop -= dt
		if hop <= 0.0: velocity.y = lerpf(velocity.y, (-1.12 + sin(Fx.I.now * 1.9) * 0.05 - global_position.y) * 5.0, 1.0 - exp(-dt * 5.0))
		velocity.x *= exp(-dt * 0.8); velocity.z *= exp(-dt * 0.8)
		if jbuf > 0.0 and not down: velocity.y = Player.JUMP; jbuf = 0.0; jumps = 1 + int(stat("jumps")); Sfx.at("splash", global_position, -12.0); rig.splash(0.4); hop = 0.3
	else:
		var g := 24.0 if launched and velocity.y > 0.0 else Player.GRAV * (0.72 if velocity.y > 0.0 and held else 1.0)      # it never lets go of the key
		velocity.y = maxf(velocity.y - g * Daily.grav(wx.get("grav", 1.0)) * dt, -58.0)
		if jbuf > 0.0 and not down:
			if coyote > 0.0: _jump(Player.JUMP); coyote = 0.0
			elif jumps > 0:
				jumps -= 1; _jump(Player.JUMP * 0.98); Fx.shell(global_position, 1.3, Color.WHITE, 0.25, true)
				if flat.length() > 0.1: var k := maxf(h.length(), sp); velocity.x = flat.x * k; velocity.z = flat.z * k
	if dash_t > 0.0:
		dash_t -= dt; velocity = dash_dir * 33.0; if not dive: velocity.y = maxf(velocity.y, 0.5)
		if dash_t <= 0.0: velocity = dash_dir * maxf(sp, 14.0)
	move_and_slide(); var foe := Game.boss
	if is_instance_valid(foe) and foe.hoa_hit and dash_t <= 0.0 and not down and foe.mode != "charge" and foe.intro <= 0.0 and global_position.distance_squared_to(foe.global_position) < 144.0:      # not through its legs, see Player
		var push := foe.hoa_hit.separate(global_position, dt); if push.length_squared() > 0.000001: move_and_collide(push)
	_bounds(); Waves.I.hold(self)
	if pad_t <= 0.0 and not down and Engine.get_physics_frames() % 4 == 0: for q in Game.poi.pads: if Vector2(q.p.x - global_position.x, q.p.z - global_position.z).length() < 1.6 and absf(global_position.y - q.p.y) < 1.2: pad_t = 0.8; launch(q.v); Sfx.at("pad", q.p, -6.0)

func _wade(wish: Vector3) -> void:
	## Deep enough to float, or to dive. Under water it goes in every direction, as it is told.
	var was := swim; var g0 := global_position; var bowl := g0.y < 2.0 and Geo.deep(g0.x, g0.z); if bowl and swim and not down and wish.y < -0.3: under = 0.4
	dive = bowl and (g0.y < (-1.7 if dive else -2.6) or under > 0.0 and g0.y < -0.5); swim = dive or g0.y < (-0.55 if swim else -0.8) and World.I.swims(g0.x, g0.z, g0.y, 1.15)
	if swim and not was and fall_v < -4.0: rig.splash(clampf(-fall_v / 20.0, 0.3, 1.0)); Sfx.at("splash", g0, clampf(-22.0 - fall_v * 0.7, -18.0, -6.0))
	elif swim or g0.y < -0.4 and World.I.swims(g0.x, g0.z, g0.y, 0.4): wet_t = maxf(wet_t, 2.0); burn = 0.0
func _swim(dt: float, d: Vector3, sp: float, gale: Vector3) -> void:
	wet_t = 4.0; burn = 0.0; jbuf = 0.0; jumps = 1 + int(stat("jumps")); launched = false; fall_v = 0.0
	var s := 0.95 * sp * (1.0 + stat("fins")) * (1.35 if plan.get("run", false) and fire_t > 0.35 else 1.0); var v := velocity
	if d.length() > 0.1: v = v.move_toward(d * maxf(s, minf(v.length(), 40.0)), 34.0 * dt)
	else: v = v.move_toward(Vector3(0, -0.5, 0) if not down else Vector3.UP, 9.0 * dt)
	if v.length() > s: v *= exp(-dt * 0.9)
	velocity = v + gale * 11.0 * dt
func _bounds() -> void:
	## Nobody falls out of the world or leaves it.
	var p := global_position; var g := World.I.height(p.x, p.z, p.y); if p.y < g - 3.0: p.y = g + 0.5; velocity.y = 0.0
	var lim := Vector2(p.x, p.z); var far := lim.length(); var mid: Vector2 = Geo.REALMS[3].c; var rim := mid + (lim - mid).limit_length(Geo.DEEP_R - 2.0)
	if dive: p.x = rim.x; p.z = rim.y
	elif far > Player.EDGE - 50.0 and rim != lim and Geo.where(p) == 0:
		var o := lim / far; var push := maxf(velocity.x * o.x + velocity.z * o.y, 0.0) * smoothstep(Player.EDGE - 50.0, Player.EDGE, far); velocity.x -= o.x * push; velocity.z -= o.y * push
		if far > Player.EDGE:
			var to := o * Player.EDGE; if rim.distance_to(lim) < to.distance_to(lim): to = rim
			p.x = to.x; p.z = to.y
	if p != global_position: global_position = p

func _jump(v: float) -> void: velocity.y = v; jbuf = 0.0; launched = false; held = true; Sfx.at("jump", global_position, -16.0)
func dash(d: Vector3) -> bool:
	if dash_t > 0.0 or down or dashes < 1.0: return false
	dashes -= 1.0; dodge_t = 0.26; if not dive: d.y = 0.0
	dash_dir = d.normalized() if d.length() > 0.05 else -aim_flat(); dash_t = 0.17; iframe = maxf(iframe, 0.26); Sfx.at("dash", global_position, -10.0)
	for i in 10: Fx.p(center() + Fx.rv() * 0.5, -dash_dir * 6.0, Game.HERO_COLORS[color], 0.35, 0.3, 0.02, 0.0, 2.0)
	return true
func lunge(d: Vector3, t: float) -> void:
	var f := Vector3(d.x, 0.0, d.z); if down or f.length() < 0.05: return
	dash_dir = f.normalized(); dash_t = maxf(dash_t, t); iframe = maxf(iframe, 0.2); if d.y > 0.25: velocity.y = maxf(velocity.y, d.y * 16.0)
func launch(v: float) -> void: velocity.y = maxf(velocity.y, v); launched = true; coyote = 0.0; jumps = maxi(jumps, 1)
func updraft() -> void: if lifts < 3: launch(19.0 * pow(0.6, lifts)); lifts += 1
func teleport(p: Vector3, _quiet := false) -> void: Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); global_position = Realms.reach(global_position, p); velocity *= 0.4; iframe = maxf(iframe, 0.2)

func put(p: Vector3) -> void:
	## Somewhere else at once, and nothing of what it was doing comes along.
	Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); global_position = p; velocity = Vector3.ZERO; dash_t = 0.0; lost_t = 0.0; fall_v = 0.0; iframe = maxf(iframe, 1.0); smooth = Smooth.new(); legs = MateLegs.new(); aim = center() + aim_flat() * 10.0
	Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); Sfx.at("blink", p, -8.0)
func catch_up() -> void:
	## There is no way to walk to its leader, so it turns up beside them.
	lost_t = 0.0; if is_instance_valid(leader): var r := Geo.where(leader.global_position); if r > 0: Realms.I.ensure(r)
	if is_instance_valid(leader): put(MateLegs.beside(leader, Mates.I.rng))

# ------------------------------------------------------------------ shooting
func _powers(dt: float) -> void:
	for p in powers:
		p.tick(dt * wx.get("rate", 1.0)); if wx.has("mana"): p.mana = minf(p.mana + p.pot.regen * p.regen_mult * wx.mana * dt, p.pot.mana)
		var more := (Gags.HURRY if hurry_t > 0.0 else 0.0) + (1.0 if has("deadline") and hp < max_hp * 0.35 else 0.0)
		if more > 0.0: p.wait_cast = maxf(p.wait_cast - dt * more, 0.0); p.wait_rech = maxf(p.wait_rech - dt * more, 0.0)
	var fire: Array = plan.get("fire", [false, false]); holding = [false, false]; if down or leave_t > 0.0: return
	for i in mini(powers.size(), 2):
		again[i] = maxf(again[i] - dt, 0.0); holding[i] = fire[i]
		if fire[i] and again[i] <= 0.0 and powers[i].ready(): _fire(i, powers[i])

func _fire(i: int, pw: Power) -> void:
	var near := 0; for e in Enemies.I.units: if e.global_position.distance_squared_to(global_position) < 324.0: near += 1
	pw.cond.low = hp < max_hp * 0.5; pw.cond.air = not is_on_floor(); pw.cond.mob = near >= 3; pw.cond.swarm = Combat.I.projs.reduce(func(n, p): return n + int(p.c.get("mate", 0) == pid), 0) >= 12
	pw.cond.calm = fire_t > 2.0; pw.cond.boss = is_instance_valid(Game.boss) and Game.boss.position.distance_to(global_position) < 80.0; pw.cond.combo = combo >= 10
	var before := pw.mana; var tree := pw.cast(); if pw.waiting: return
	fire_t = 0.0; if tree.is_empty(): return
	if pw.combo_used: combo = 0
	again[i] = float(use(i).get("again", 0.0))      # what it leaves is still there: circles that heal would add up
	var af: Dictionary = pw.pot.affix; if not af.is_empty() and randf() > pow(0.85, Mods.bonus(af, "save")): pw.mana = maxf(pw.mana, before)
	var toll := Player._bloody(tree); if toll > 0: hp = maxf(hp - 3.0 * toll, 1.0)
	var sly: float = Gags.VEIL_K if veil_t > 0.0 else 1.0; veil_t = 0.0
	var side := aim_flat().cross(Vector3.UP) * (0.42 if i == 1 else -0.42); var mz := center() + Vector3.UP * 0.42 + side + look_dir() * 0.55
	var dir := (aim_point() - mz).normalized(); if dir.dot(look_dir()) < 0.3: dir = look_dir()
	var pr := [i, tree, mz, dir, randi(), dmg_mult(i) * sly, (1.0 + 0.3 * Mods.bonus(af, "speed")) * pw.pot.get("speed", 1.0), 1.0 + 0.25 * Mods.bonus(af, "size"), pw.pot.spread + wx.get("spread", 0.0), stat("crit") + 0.12 * Mods.bonus(af, "crit")]
	send(pr, af); casts += 1; if has("bogo") and casts % 3 == 0: var two := pr.duplicate(); two[3] = dir.rotated(Vector3.UP, deg_to_rad(4.0)); two[4] = randi(); send(two, af)
	_recoil(tree, dir)

func _recoil(tree: Array, dir: Vector3) -> void:
	var r := Mods.recoil(tree) * maxf(1.0 - stat("steady"), 0.0); if r <= 0.0 or down: return
	var v := dir * (r if int(tree[0].get("fl", 0)) & Mods.F_REV else -r); if is_on_floor() and v.y < 5.0: v.y = 0.0
	velocity = (velocity + v).limit_length(maxf(velocity.length(), Player.RECOIL_TOP)); if v.y > 5.0: coyote = 0.0

func send(pr: Array, af := {}) -> void:
	## Fire here and on every other screen.
	var add := {}; if has("ads"): add.home = 5.5
	if has("rubber"): add.bounce = 2
	pr = pr.slice(0, 10); if not add.is_empty(): pr.append(add)
	Combat.I.cast(_ctx(pr, true, af), pr[1], pr[2], pr[3]); _show_cast(pr); Net.send_all("matecast", [pid] + pr)
func _ctx(pr: Array, auth: bool, af := {}) -> Dictionary: var c := Player.ctx(pr, auth, self, af); c["mate"] = pid; return c      # see Combat.doer
func _show_cast(pr: Array) -> void:
	if pr[0] < 2: rig.arm["l" if pr[0] == 0 else "r"] = 1.0      # 2: not from a hand
	Melee.wield(rig, pr[0], pr[1]); Sfx.at(Player._snd(Mods.at(pr[1][1][0][0])), pr[2], -10.0)
func heard_cast(pr: Array) -> void: casts += 1; Combat.I.cast(_ctx(pr, false), pr[1], pr[2], pr[3]); _show_cast(pr)

func killed(_e: Enemy) -> void:
	## One of its shots has finished a monster.
	kills += 1
	for p in powers:
		if Floors.on("dry"): p.mana = minf(p.mana + p.pot.mana * 0.25, p.pot.mana)
		if has("commis"): p.mana = minf(p.mana + p.pot.mana * 0.25, p.pot.mana); p.wait_rech = 0.0

# ------------------------------------------------------------------ getting hurt
func hurt(dmg: float, el: int, kb: Vector3, src, dot := false, by := "", from := []) -> void:
	## Player.hurt() for somebody without a screen: the same rules, in the same order. Only the host decides about it.
	if remote or down or god or not Game.playing or el != 0 and _immune(el, dmg, dot): return
	if not dot and iframe > 0.0: return
	if not dot and dmg > 0.0 and shaken > 0.0 and grace <= 0.0: return
	if not dot and dmg > 0.0 and has("block") and block_t <= 0.0: block_t = PerkFx.SHIELD_CD; iframe = 0.35; Fx.shell(center(), 2.2, Color("6ab8ff"), 0.4); Sfx.at("bounce", center(), -4.0); return
	if not dot and dmg > 0.0 and stat("wrap") > 0.0 and hurt_t > 8.0: dmg *= pow(0.5, stat("wrap"))
	if not dot and has("space"): dmg *= 1.3
	dmg *= Weather.I.boost(el, global_position, has("umbrella")); if not dot: dmg = minf(dmg, max_hp * Player.MOST)
	dmg *= (1.0 - stat("eres") if el & 15 else 1.0) * (1.0 - stat("armor")) * (1.0 - Player.BRACE if brace_t > 0.0 else 1.0) * (1.0 - stat("guard") if guard_t > 0.0 else 1.0)
	if dmg <= 0.0: shove(kb); return
	if not dot:      # a volley is one hit, see Player.hurt
		if grace > 0.0:
			if more >= 4: return
			more += 1; kb = Vector3.ZERO; var d := maxf(dmg - worst, 0.0) + 0.2 * minf(dmg, worst); worst = maxf(worst, dmg); dmg = d
		else: grace = 0.12; worst = dmg; more = 0; volley = 0.0
		shaken = maxf(shaken, grace + 0.8 * worst / max_hp); dmg = clampf(max_hp * Player.MOST - volley, 0.0, dmg); volley += dmg; if dmg <= 0.0: return
	var foe: Enemy = src if is_instance_valid(src) and src is Enemy else null
	cause = from if not from.is_empty() else ["hit" if by == "" else by, foe.title() if foe else ""]
	hp -= dmg
	if dot: hurt_t = minf(hurt_t, 3.0)
	else:
		shove(kb); hurt_t = 0.0; flow = 0.0; hurt_by = foe.eid if foe else 0; rig.fx(1.0, Color(0, 0, 0, 0)); Sfx.at("hurt", center(), -12.0)
		if el & Mods.FIRE and wet_t <= 0.0 and not has("hotshoe"): burn = 2.5 / wx.get("burn", 1.0)
		if el & Mods.TOX: tox = 4.0
		if el & Mods.ICE: chill = minf(chill + 0.45, 1.0)
		if el & Mods.WET: wet_t = 4.0; burn = 0.0
		if foe and Weather.I.name_at(global_position) == "blood": Net.to_host("bite", [foe.eid, dmg])
	if hp > 0.0: return
	if stat("insure") > 0.0 and insure_t <= 0.0: insure_t = 180.0; hp = max_hp * 0.5; iframe = 2.0; Fx.shell(center(), 5.0, Color("ffd23f"), 0.6); return
	fall()

func steady() -> bool: return STEADY and help_t > 0.0
func shove(v: Vector3) -> void: if not steady(): velocity += v

func _immune(el: int, dmg: float, dot: bool) -> bool:
	if el & Mods.ZAP and has("soles"):
		if dmg > 0.0 and not dot: for p in powers: p.mana = minf(p.mana + p.pot.mana * 0.4, p.pot.mana)
		return true
	if el & Mods.TOX and has("shots"): tox = 0.0; heal(maxf(dmg, 0.0) * 0.5); return true
	if el & Mods.FIRE and has("spf"): burn = 0.0; return true
	return false

func _status(dt: float) -> void:
	if down: down_t += dt; if down_t > BACK_UP and is_instance_valid(leader) and not leader.down: catch_up(); get_up(0.3)
	if down: return
	leech_left = minf(leech_left + max_hp * Player.LEECH * dt, max_hp * Player.LEECH); wet_t = maxf(wet_t - dt, 0.0); chill = maxf(chill - dt * 0.35, 0.0); _exposed(dt)
	if is_on_floor() and World.I.lava(global_position.x, global_position.z, global_position.y) and not has("hotshoe"): burn = 2.0; hurt(16.0 * dt, 1, Vector3.ZERO, null, true, "lava")
	if burn > 0.0: burn -= dt; hurt(4.5 * dt, 1, Vector3.ZERO, null, true, "burn")
	if tox > 0.0: tox -= dt; hurt(2.6 * dt, 8, Vector3.ZERO, null, true, "poison")
	var r: float = stat("hps") + max_hp * wx.get("heal", 0.0); if r > 0.0: heal(r * dt)

func _exposed(dt: float) -> void:
	## Out in the weather, see Player._exposed.
	if wx.get("dry", false): wet_t = 0.0
	if not wx.has("wet") and not wx.has("cold"): cold = maxf(cold - dt, 0.0); return
	roof_t -= dt; if roof_t <= 0.0: roof_t = 0.3; roofed = Weather.roof(center() + Vector3.UP)
	if roofed or has("umbrella") or wx.has("cold") and Enemies.I.in_town(global_position): cold = maxf(cold - dt * 2.0, 0.0); return
	if wx.has("wet"): wet_t = maxf(wet_t, 0.5); burn = 0.0
	if not wx.has("cold"): return
	var warm := burn > 0.0 or Combat.I.zones.any(func(z): return z.kind == "fire" and z.pos.distance_to(global_position) < z.r + 4.0)
	cold = clampf(cold + dt * (-1.5 if warm else (1.0 if Vector2(velocity.x, velocity.z).length() < 5.0 else -0.6)), 0.0, 5.0)
	if cold > 1.0 and not has("frost"): chill = maxf(chill, minf((cold - 1.0) / 2.5, 1.0))
	if cold > 3.5: hurt(4.0 * Asc.weather() * dt, 2, Vector3.ZERO, null, true, "cold")

func bump(a: Array) -> void:
	## A monster that runs somebody over tells them, see Player._ready.
	var by = Enemies.I.by_id.get(a[2]) if a.size() > 2 else Enemies.I.boss; if not can_be_hit(): return
	if a[0] > 0.0: hurt(a[0], 0, a[1], by)
	else: shove(a[1])

func heal(v: float, show := false, _share := true) -> void:
	if down: return
	var was := hp; hp = minf(hp + v * Asc.heal(), max_hp); if show and hp - was >= 1.0: Fx.number(center() + Vector3.UP, hp - was, Color("7dff9a"), false, Kit.plus(roundf(hp - was)))
func sip(v: float) -> void: v = minf(v, minf(leech_left, max_hp - hp)); if v > 0.0 and not down: leech_left -= v; heal(v)

func _drink() -> void:
	if not cola or down or help_t > 0.0 or sip_t > 0.0 or cans < 1.0 or hp >= max_hp * THIRST: return
	cans -= 1.0; heal(max_hp * SWIG, true); Net.cast_all("matesip", [pid, cans])
func sipped(left) -> void: cans = fair_cans(left); sip_t = SIP_T; Sfx.at("drink", center(), -4.0); Fx.shell(center(), 2.4, Game.DRINKS.cola[2], 0.4)      # everybody sees it
func restock(dt: float) -> void: sip_t = maxf(sip_t - dt, 0.0); cans = more_cans(cans, dt)
static func more_cans(n: float, dt: float) -> float: return minf(n + dt / CAN_T, CANS)
static func fair_cans(n) -> float: return clampf(n, 0.0, CANS) if n is float and is_finite(n) else float(CANS)

# ------------------------------------------------------------------ down and up again
func fall() -> void: hp = 0.0; down = true; down_t = 0.0; burn = 0.0; tox = 0.0; help_t = 0.0; veil_t = 0.0; leave_t = 0.0; Net.cast_all("matedown", [pid]); say("down")
func get_up(f: float) -> void:
	## Back on its feet with a part of its health.
	if not down: return
	down = false; hp = max_hp * f; iframe = 2.5; velocity = Vector3.ZERO; Rescue.up(self)
func raise() -> void:
	## Somebody here got it up. It stands on this screen at once, but the host has the last word, see Mates.post.
	if down and remote: down = false; raised = 1.5; Rescue.up(self)

func _help(dt: float) -> void:
	## Getting somebody up: as long as it wants to and somebody is there.
	var pal: Node3D = Rescue.target(self) if plan.get("help", false) and not down else null
	if pal == null or pal.global_position.distance_to(global_position) > Team.aid_r(self): help_t = 0.0; return
	help_t += dt; if help_t < Team.aid_t(self): return
	help_t = 0.0; if pal is Mate: pal.get_up(1.0 if has("aid") else 0.3); Mates.I.tell(); return
	Net.send_to(pal.pid, "revive", [pid]); if pal.has_method("raise"): pal.raise()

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
	if rig.act >= 0 and (busy and firing or fire_t < 0.35 or Emote.dances(rig.act) and rig.act_t > 0.35 and fl.length() > 1.5): rig.act = -1
	rig.rotation.x = 0.0; rig.rotation.z = 0.0; rig.tilt = atan2(velocity.y, maxf(fl.length(), 1.0)) if rig.under else 0.0; Emote.step(self, dt)
	rig.animate(dt, velocity.length() if rig.under else fl.length(), (ground if remote else is_on_floor()) or swim, velocity.y, pitch if busy else 0.0, fl.dot(Basis(Vector3.UP, face).x) / 13.0)
	rig.visible = not (iframe > 0.35 and rig.rise <= 0.0 and fmod(Fx.I.now, 0.14) < 0.06)
	var au := Color(0, 0, 0, 0)
	if burn > 0.0: au = Color(1, 0.45, 0.1, 0.8)
	elif tox > 0.0: au = Color(0.5, 0.95, 0.2, 0.6)
	elif chill > 0.2: au = Color(0.5, 0.9, 1, 0.7)
	rig.fx(clampf(1.0 - hurt_t * 6.0, 0.0, 1.0), au)

func _follow(dt: float) -> void:
	## Between two messages from the host.
	age += dt; if age < 0.6: tp += velocity * dt * 0.8
	position = position.lerp(tp, 1.0 - exp(-dt * 14.0)); face = lerp_angle(face, ty, 1.0 - exp(-dt * 14.0)); help_t = help_t + dt if rig.helping and not down and age < 1.0 else 0.0