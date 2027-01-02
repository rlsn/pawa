class_name Player
extends CharacterBody3D
## The local player. Tuned for quick control: instant ground response, strong air
## control, double jump, i-frame dash, and a camera that never fights you.

# Walking is for fights, sprinting for getting out of one, flow for the next hill, and the metro for the next biome. Whoever wants to
# be faster than that builds for it: sneakers, Cardio, recoil, a dash that comes back sooner.
const WALK := 8.0
const SPRINT := 12.0
const FLOW := 16.0
const SWIM := 8.6              # currents and whirlpools were made for this one
const FIRING := 9.4            # as fast as it gets while you shoot
const JUMP := 13.0
const GRAV := 29.0

var pid := 1
var pname := ""
var hp := 100.0
var max_hp := 100.0
var down := false
var rig: Rig
var cam: Camera3D
var yaw := 0.0
var pitch := -0.12
var face := 0.0
var jumps := 0
var coyote := 0.0
var lifts := 0                 # Updrafts since you last stood on something
var jbuf := 0.0
const DASH_BACK := 0.225       # dashes you get back in a second, before anything that makes it faster
var dash_t := 0.0
var dash_dir := Vector3.ZERO
var dashes := 2.0
var iframe := 0.0              # nothing can touch you: dash, revive, blink
var grace := 0.0; var worst := 0.0; var more := 0      # one blow often lands as several hits: see hurt()
var run := false; var run_t := 0.0; var tap := 9.0      # sprinting without spending a dash
var stuck_cd := 0.0
var guard_t := 0.0             # Mouthguard
var stamps := 0; var stamp_t := 0.0; var grease_at := -9.0
var launched := false
var hurt_t := 99.0
var fire_t := 99.0
var flow := 0.0
var sprinting := false
var burn := 0.0; var tox := 0.0; var chill := 0.0; var wet_t := 0.0
var swim := false
var dive := false              # under water in every direction, see _swim
var hop := 0.0                 # just jumped out of the water, so let go
var hurt_dirs: Array = []      # [world dir, age] for the HUD
const EDGE := 1200.0
var help_t := 0.0              # how long you have been getting somebody up, set by Pois
var dead_t := 0.0; var dead_max := 4.0
var insure_cd := 0.0
var kick := 0.0
var bloom := 0.0               # how far the last cast has thrown the crosshair open, in pixels, see _open()
var jar := Vector3.ZERO; var shove := 0.0      # the knock the camera has taken, as angles and as metres back. The aim stays where it is, see Feel
var stick := 0.0               # a swing has landed: your feet stop with it for so long
var blade := BladeSkills.new()
var brace_t := 0.0             # a swing has landed: what hits you now hurts less
var cam_dist := 5.4
var sight := Basis()           # where the camera would look without a knock: that is where you aim
var fov_now := 78.0
var smooth := Smooth.new(); var seen_at := Vector3.ZERO      # where the body appears to be this frame
var was_floor := true
var fall_v := 0.0
var under := 0.0               # seconds during which nothing keeps you at the surface
var step_acc := 0.0
var send_t := 0.0
var alt_wanted := false
var god := false               # tests
var curse := Curse.new(self)   # what a boss has put on you
var last_hand := 0
var fx: PerkFx
# what the big batch of modules does to you, see Gags
var veil_t := 0.0              # monsters do not see you, and the next cast hits three times as hard
var hurry_t := 0.0             # everything you cast comes sooner
var leave_t := 0.0             # nothing can touch you, and you cannot fire
var bottle_t := 0.0; var bottled := 0.0; var bottle_m := {}      # half of what hits you stays in there until it is over
var super_n := 0               # casts since something hit you
var rock_t := 0.0; var rock: MeshInstance3D = null
var holding := [false, false]  # the triggers, as they are right now
var gliding := false
var bot := {}                  # scripted input for automated playtests
var spawn_point := Vector3.ZERO

func _ready() -> void:
	pid = Net.my_id; pname = Game.pname
	collision_layer = 2; collision_mask = 1 | 8 | ZenAlpaca.LAYER
	floor_max_angle = deg_to_rad(52); floor_snap_length = 0.5; safe_margin = 0.02
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.38; c.height = 1.75; cs.shape = c; cs.position.y = 0.875
	add_child(cs)
	fx = PerkFx.new(self); add_child(fx)
	rig = Look.hero(Game.color, Game.look); add_child(rig)
	cam = Camera3D.new(); cam.far = 1500; cam.near = 0.08; cam.top_level = true; add_child(cam); cam.make_current()
	max_hp = Game.max_hp(); hp = max_hp
	Net.on("bump", func(_f, a):
		var by = Enemies.I.by_id.get(a[2]) if a.size() > 2 else Enemies.I.boss
		if not can_be_hit(): _dodged()
		elif a[0] > 0.0: hurt(a[0], 0, a[1], by)
		else:      # a pull or a push and nothing else
			velocity += a[1]; ail("pull"); for i in 3: Fx.p(center() - a[1].normalized() * randf_range(1.0, 3.0) + Fx.rv() * 0.8, a[1].normalized() * 14.0, Color(1, 1, 1, 0.6), 0.25, 0.1, 0.03, 0.0, 6.0))
	Net.on("revive", func(f, _a):
		if down:
			if Net.lab.active: Net.lab.event(5,[f])
			_get_up(1.0 if Game.has_perk(f, "aid") else 0.3)
			Game.toast(Loc.f("{0} picked you up", [Game.name_of(f)]), Color("8dffb0")))

func restyle() -> void:
	## New clothes, same pose.
	var old := rig; rig = Look.hero(Game.color, Game.look); rig.rotation = old.rotation; rig.position = old.position; rig.visible = old.visible; add_child(rig); old.queue_free(); rig.animate(0.0, 0.0)

func center() -> Vector3: return global_position + Vector3.UP * 0.95
func can_be_hit() -> bool: return not down and iframe <= 0.0
func aim_flat() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func look_dir() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func has_control() -> bool: return not down and can_move()
func can_move() -> bool: return Game.playing and not Game.ui.writing() and (not Game.ui_open or Game.ui.build.visible)      # you can walk while you build, and roll about while you are down
func turn(rel: Vector2) -> void:
	var s: float = 0.0023 * Game.settings.sens
	yaw -= rel.x * s
	pitch = clampf(pitch - rel.y * s * (-1.0 if Game.settings.invert else 1.0), -1.45, 1.4)

var emote_face := 0.0          # where you look while you do it
var emote_at := -9.0
func emote(id: int) -> bool:
	## Dances turn to a friend, or to you behind the camera. The rest is meant for whoever you aim at.
	if not has_control() or swim or help_t > 0.0 or Fx.I.now - emote_at < 0.4 and Fx.I.now >= emote_at: return false
	emote_at = Fx.I.now; emote_face = yaw
	if Emote.dances(id):
		emote_face = yaw + PI; var best := 12.0
		for p in Game.puppets.values(): var to: Vector3 = p.global_position - global_position; if to.length() < best: best = to.length(); emote_face = atan2(-to.x, -to.z)
	Net.cast_all("emote", [id, randi() % 12]); Game.did("emote"); return true

func _emoting(dt: float) -> void:
	## Walking, jumping or shooting ends a dance. A gesture can be done on the run, but not with a power in your hand.
	if rig.act >= 0 and (fire_t < 0.35 or swim or help_t > 0.0 or Emote.dances(rig.act) and rig.act_t > 0.35 and (_wish().length() > 0.1 or dash_t > 0.0 or not is_on_floor())): Net.cast_all("emote", [-1, 0])
	Emote.step(self, dt)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Game.ui.looking() and not Game.ui_open: turn(e.relative)
	if down and not Game.ui_open and not Game.typing and e is InputEventKey and e.pressed and not e.echo and Game.act_of(e) == "use": Story.skip(); return      # enough gloating
	if not has_control(): return
	if e is InputEventKey and e.pressed and not e.echo:
		var a := Game.act_of(e)
		match a:
			"jump": jbuf = 0.14
			"dash": _dash()
			"run": run = not run; run_t = 0.6
			"fwd":
				if tap < 0.28: run = true; run_t = 0.6
				tap = 0.0
			"d0", "d1", "d2", "d3": Game.drink(Game.DRINK_KEYS[int(a[1])])
			"use": Game.poi.use()

const STEER := ["fwd", "back", "left", "right"]      # all that is left to you when you are down
func _key(id: String) -> bool: return bot.get(Game.KEYS[id][0], false) or ((has_control() or down and id in STEER and can_move()) and bot.is_empty() and Input.is_physical_key_pressed(Game.key(id) as Key))

var no_dash := 9.0             # seconds since a dash was refused
var dodge_t := 0.0             # the untouchable part of a dash
func _dodged() -> void: if dodge_t > 0.0 and Fx.I.now - _dodge_at > 0.35: _dodge_at = Fx.I.now; Awards.note("dodge"); Fx.word(center() + Vector3.UP * 1.3, Loc.t("Dodged"), Color("bfe4ff"))
var _dodge_at := -9.0
func _dash() -> void:
	if dash_t > 0.0 or down: return
	if curse.has("heavy"): Sfx.play("deny", -14.0); return
	if dashes < 1.0:
		if no_dash > 0.4: Sfx.play("deny", -14.0)
		no_dash = 0.0; return
	curse.lift("root"); dashes -= 1.0; dodge_t = 0.26; Awards.note("dash")
	var d := _dive_wish().normalized() if dive else _wish()
	dash_dir = d.normalized() if d.length() > 0.1 else (look_dir() if dive else -aim_flat())
	fx.dash_start()
	var to := fx.blink_to(dash_dir) if Game.has("skip") else Vector3.INF
	if to != Vector3.INF:
		var a := center(); var v := maxf(Vector2(velocity.x, velocity.z).length(), 14.0); iframe = maxf(iframe, 0.3); global_position = to; velocity = Vector3(dash_dir.x * v, maxf(velocity.y, 0.5), dash_dir.z * v); fx.dashed(a, center())
		Fx.beam(a, center(), Color("4dffd2"), 0.7, 0.25); Fx.shell(a, 1.4, Color("4dffd2"), 0.25); Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); Sfx.play("blink", -6.0); return
	dash_t = 0.17; iframe = maxf(iframe, 0.26)
	Sfx.play("dash", -6.0)
	for i in 10: Fx.p(center() + Fx.rv() * 0.5, -dash_dir * 6.0, Game.HERO_COLORS[Game.color], 0.35, 0.3, 0.02, 0.0, 2.0)

const ROLL := 1.8               # m/s while you are down, whatever makes you fast otherwise
func can_roll() -> bool: return (is_on_floor() or swim) and Rescue.helper(self) == null      # hold still while somebody helps
func _wish() -> Vector3:
	var s := _steer(); return aim_flat() * s.y + aim_flat().cross(Vector3.UP) * s.x
func _steer() -> Vector2:
	## Where you want to go, right and forward. Only a stick knows anything between standing and walking.
	var k := Vector2((1.0 if _key("right") else 0.0) - (1.0 if _key("left") else 0.0), (1.0 if _key("fwd") else 0.0) - (1.0 if _key("back") else 0.0)).normalized()
	if curse.still(): return Vector2.ZERO
	k = k if k != Vector2.ZERO or not bot.is_empty() or not Pad.live() or not can_move() else Vector2(Pad.I.move.x, -Pad.I.move.y); return -k if curse.has("dizzy") else k

func _physics_process(dt: float) -> void:
	if not Game.playing: return
	no_dash += dt; dodge_t = maxf(dodge_t - dt, 0.0); iframe = maxf(iframe - dt, 0.0); grace = maxf(grace - dt, 0.0); shaken = maxf(shaken - dt, 0.0); guard_t = maxf(guard_t - dt, 0.0); brace_t = maxf(brace_t - dt, 0.0); stamp_t = maxf(stamp_t - dt, 0.0); stuck_cd = maxf(stuck_cd - dt, 0.0); tap += dt; hurt_t += dt; fire_t += dt; insure_cd = maxf(insure_cd - dt, 0.0)
	dashes = minf(dashes + dt * DASH_BACK * Asc.legs() * (1.0 + Game.stat("dash")), 2.0 + Game.stat("dashes"))
	_moods(dt); _status(dt); curse.step(dt); if curse.still() or curse.has("heavy") or curse.has("cling"): jbuf = 0.0
	var wx: Dictionary = Weather.K[Weather.I.here]; var gale := Weather.I.wind(global_position)
	var wish := _wish() if not down or can_roll() else Vector3.ZERO
	var firing := fire_t < 0.35
	var fwd := wish.dot(aim_flat()) > 0.25
	run_t = 0.35 if fwd and run_t <= 0.35 else run_t - dt
	if run_t <= 0.0 or down: run = false      # letting go of forward ends it
	sprinting = (run or _key("dash")) and fwd and not swim and not down
	# uninterrupted sprinting builds into a fast travel-friendly "flow"
	flow = move_toward(flow, 1.0 if sprinting and fire_t > 1.2 and hurt_t > 2.0 else 0.0, dt * (0.4 if sprinting and fire_t > 1.2 else 3.0))
	var sp := ((SWIM if swim else WALK) if not sprinting else lerpf(SPRINT, FLOW, smoothstep(0.35, 1.0, flow))) * (1.0 + Game.stat("speed")) * (1.0 - (0.0 if Game.has("frost") else chill) * 0.45)
	if firing: sp = minf(sp, FIRING * (1.0 + Game.stat("speed")))
	sp *= (1.0 + wx.get("speed", 0.0)) * (1.15 if Game.chasing() else 1.0) * (1.25 if Opus.has("haste") else 1.0) * (1.0 + 0.2 * wish.dot(gale))
	if curse.has("hex"): sp *= 1.25
	if down: sp = ROLL
	# deep enough to float; a little slack so bobbing never flickers between swimming and falling
	var wet_in := swim; var g0 := global_position; var bowl := g0.y < 2.0 and Geo.deep(g0.x, g0.z); under = maxf(under - dt, 0.0)
	if bowl and swim and not down and pitch < -0.45 and _steer().y > 0.5: under = 0.4      # over The Deep End, look down and swim
	dive = bowl and (g0.y < (-1.7 if dive else -2.6) or under > 0.0 and g0.y < -0.5); swim = dive or g0.y < (-0.55 if swim else -0.8) and World.I.swims(g0.x, g0.z, g0.y, 1.15)
	if swim and not wet_in and fall_v < -4.0: rig.splash(clampf(-fall_v / 20.0, 0.3, 1.0)); Sfx.play("splash", clampf(-20.0 - fall_v * 0.7, -16.0, -4.0))
	elif swim or global_position.y < -0.4 and World.I.swims(g0.x, g0.z, g0.y, 0.4): wet_t = maxf(wet_t, 2.0); burn = 0.0
	var h := Vector3(velocity.x, 0, velocity.z)
	var on := is_on_floor()
	if dive: coyote = 0.0
	elif on:
		coyote = 0.12; jumps = 1 + int(Game.stat("jumps")); launched = false; if velocity.y < 1.0: lifts = 0      # not in the moment of leaving
		if not was_floor:
			rig.land = clampf(-fall_v / 26.0, 0.0, 1.0); fx.landed(fall_v)
			if fall_v < -9.0: Sfx.play("land", clampf(-20.0 - fall_v * 0.5, -18.0, -4.0)); Fx.smoke(global_position, Color(0.8, 0.77, 0.7), 5, 0.9, 0.5)
			if jbuf <= 0.0: Fx.I.add_shake(clampf(-fall_v * 0.004, 0, 0.12))
		h = h.move_toward(wish * sp, (95.0 if wish.length() > 0.1 else 75.0) * dt * (1.0 if h.length() < sp + 6.0 else 0.35))
	else:
		coyote -= dt
		if wish.length() > 0.1: h = h.move_toward(wish * maxf(sp, minf(h.length(), 34.0)), 42.0 * dt)
		else: h = h.move_toward(Vector3.ZERO, 7.0 * dt)
		h += gale * 13.0 * dt
	if curse.still(): h = Vector3.ZERO
	was_floor = on; fall_v = velocity.y
	velocity.x = h.x; velocity.z = h.z
	jbuf -= dt; gliding = false
	if dive: _swim(dt, sp, gale)
	elif swim:
		wet_t = 4.0; burn = 0.0; lifts = 0
		hop -= dt
		if hop <= 0.0: velocity.y = lerpf(velocity.y, (-1.12 + sin(Fx.I.now * 1.9) * 0.05 - global_position.y) * 5.0, 1.0 - exp(-dt * 5.0))      # chest deep
		velocity.x *= exp(-dt * 0.8); velocity.z *= exp(-dt * 0.8)
		if jbuf > 0.0: velocity.y = JUMP; jbuf = 0.0; jumps = 1 + int(Game.stat("jumps")); Sfx.play("splash", -10.0); rig.splash(0.4); hop = 0.3
	else:
		var g := 24.0 if launched and velocity.y > 0.0 else (GRAV * (0.72 if velocity.y > 0.0 and _key("jump") else 1.0))
		g *= Daily.grav(wx.get("grav", 1.0)); velocity.y = maxf(velocity.y - g * dt, -58.0)
		if velocity.y < -2.0 and not on and not down and Game.has("chute") and _key("jump"): gliding = true; velocity.y = minf(lerpf(velocity.y, 0.2, 1.0 - exp(-dt * 9.0)), -2.0)      # settles at 3 m/s
		if jbuf > 0.0 and not down:
			if coyote > 0.0: _jump(JUMP); coyote = 0.0
			elif jumps > 0 or Game.flies():
				jumps = maxi(jumps - 1, 0); _jump(JUMP * 0.98)
				Fx.shell(global_position, 1.3, Color.WHITE, 0.25, true); for i in 6: Fx.p(global_position, Vector3(randf_range(-3, 3), -2, randf_range(-3, 3)), Color(1, 1, 1, 0.7), 0.35, 0.22, 0.02)
				if wish.length() > 0.1: var k := maxf(h.length(), sp); velocity.x = wish.x * k; velocity.z = wish.z * k
	var dashing := dash_t > 0.0
	if dashing:
		dash_t -= dt
		velocity = dash_dir * 33.0; if not dive: velocity.y = maxf(velocity.y, 0.5)
		if dash_t <= 0.0: velocity = dash_dir * maxf(sp, 14.0)
	elif stick > 0.0: stick -= dt; if on: velocity.x *= 0.25; velocity.z *= 0.25
	var from := center()
	var incoming := velocity
	move_and_slide()
	var foe := Game.boss
	if is_instance_valid(foe) and foe.hoa_hit and not dashing and not down and foe.mode != "charge" and foe.intro <= 0.0 and global_position.distance_squared_to(foe.global_position) < 144.0:
		var push := foe.hoa_hit.separate(global_position, dt)
		if push.length_squared() > 0.000001: move_and_collide(push)
	if World.I.pasture.active:
		for i in get_slide_collision_count():
			var contact := get_slide_collision(i)
			var animal := contact.get_collider() as ZenAlpaca
			if animal: animal.bump(incoming,contact.get_normal())
	if dashing: fx.dashed(from, center())
	if global_position.y < World.I.height(global_position.x, global_position.z, global_position.y) - 3.0: global_position.y = World.I.height(global_position.x, global_position.z, global_position.y) + 0.5; velocity.y = 0
	var lim := Vector2(global_position.x, global_position.z); var far := lim.length(); var mid: Vector2 = Geo.REALMS[3].c; var rim := mid + (lim - mid).limit_length(Geo.DEEP_R - 2.0)      # part of The Deep End lies past the edge of the map
	if dive: global_position.x = rim.x; global_position.z = rim.y
	elif far > EDGE - 50.0 and rim != lim and Geo.where(global_position) == 0:      # the last stretch slows you down instead of stopping you dead
		var o := lim / far; var push := maxf(velocity.x * o.x + velocity.z * o.y, 0.0) * smoothstep(EDGE - 50.0, EDGE, far); velocity.x -= o.x * push; velocity.z -= o.y * push
		if far > EDGE:
			var to := o * EDGE; if rim.distance_to(lim) < to.distance_to(lim): to = rim
			global_position.x = to.x; global_position.z = to.y
	Waves.I.hold(self); Game.poi.toys.hold(self)
	fx.step(dt); Feats.step(self, dt)
	_powers(dt)
	Awards.watch(self, dt)
	_net(dt)

func _swim(dt: float, sp: float, gale: Vector3) -> void:
	## Under water you go where you look. Recoil and dashes carry you further than your legs do.
	wet_t = 4.0; burn = 0.0; jbuf = 0.0; jumps = 1 + int(Game.stat("jumps")); launched = false; fall_v = 0.0
	var d := _dive_wish() if not down else Vector3.ZERO; var s := 0.95 * sp * (1.0 + Game.stat("fins")) * (1.35 if _key("dash") and fire_t > 0.35 else 1.0); var v := velocity
	if d.length() > 0.1: v = v.move_toward(d * maxf(s, minf(v.length(), 40.0)), 34.0 * dt)
	else: v = v.move_toward(Vector3(0, -0.5, 0) if not down else (_wish() * ROLL if can_roll() else Vector3.ZERO) + Vector3.UP, 9.0 * dt)
	if v.length() > s: v *= exp(-dt * 0.9)
	velocity = v + gale * 11.0 * dt

func _dive_wish() -> Vector3:
	var s := _steer()
	return (look_dir() * s.y + aim_flat().cross(Vector3.UP) * s.x + Vector3.UP * (1.0 if _key("jump") else 0.0)).limit_length(1.0)

func _jump(v: float) -> void:
	velocity.y = v; jbuf = 0.0; launched = false; Sfx.play("jump", -12.0); Awards.note("jump")

func launch(v: float) -> void:
	velocity.y = maxf(velocity.y, v); launched = true; coyote = 0.0; jumps = maxi(jumps, 1)

func updraft() -> void:
	## Up 7.5 m from the ground, and less each time before you land: it is for getting onto a roof, not for flying.
	if lifts < 3: launch(19.0 * pow(0.6, lifts)); lifts += 1

func lunge(d: Vector3, t: float) -> void:
	## A dash that comes with an attack. It costs no charge, and nothing can touch you at the start of it.
	var f := Vector3(d.x, 0.0, d.z)
	if down or f.length() < 0.05 or curse.still() or curse.has("heavy"): return
	dash_dir = f.normalized(); dash_t = maxf(dash_t, t); iframe = maxf(iframe, 0.2)
	if d.y > 0.25: velocity.y = maxf(velocity.y, d.y * 16.0)
	Sfx.play("dash", -8.0)

func teleport(p: Vector3, quiet := false) -> void:
	var from := global_position; var ok := func(q: Vector3) -> bool: return Realms.inside(q) and not (Realms.walled(from, q) and q.y < World.I.ground(q.x, q.z))      # out of the pit's mouth and over the hill is fine
	if not ok.call(p):      # through a ceiling: as far as it goes
		var step := (from - p).limit_length(0.4); var n := mini(int(from.distance_to(p) / 0.4), 40)
		while n > 0 and not ok.call(p): p += step; n -= 1
		if not ok.call(p): p = from
	p.y = maxf(p.y, World.I.height(p.x, p.z, p.y) + 0.05)
	curse.lift("root"); if not quiet: Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); Sfx.play("blink", -5.0)
	global_position = p; velocity *= 0.4; iframe = maxf(iframe, 0.2)

# ------------------------------------------------------------------ casting
func attack_point(from: Vector3, hand := -1) -> Vector3:
	## Only hand attacks and their sustained effects use the controller target. Pings use the crosshair.
	if Pad.live() and Pad.aim_mode() == Pad.Aim.AUTO and bot.is_empty() and not down and not Game.ui_open and (hand < 0 or Pad.I.fires(hand)):
		var enemy := Pad.I.attack_target(self, from)
		if enemy: return enemy.center()
	return aim_point()

func aim_point() -> Vector3:
	var o := cam.global_position; var d := -sight.z
	var skip := maxf((center() - o).dot(d), 0.0)
	var a := o + d * (skip + 0.3)
	var h := Combat.I._ray(a, a + d * 260.0, 1 | 4 | 8 | ZenAlpaca.LAYER)
	return h.position if h else a + d * 260.0

func _moods(dt: float) -> void:
	veil_t = maxf(veil_t - dt, 0.0); hurry_t = maxf(hurry_t - dt, 0.0); leave_t = maxf(leave_t - dt, 0.0); rock_t = maxf(rock_t - dt, 0.0); if leave_t > 0.0: iframe = maxf(iframe, 0.1)
	if bottle_t <= 0.0: return
	bottle_t -= dt; if randf() < 0.2 + bottled * 0.01: Fx.p(center() + Fx.rv() * 0.8, Vector3.UP, Color("ff8a5a"), 0.5, 0.16, 0.02)
	if bottle_t > 0.0 or down: return
	var m := bottle_m.duplicate(); m["xdmg"] = m.get("xdmg", 0.0) + bottled * Gags.BOTTLE_K; bottled = 0.0
	send([2, [m, [[Mods.idx("release"), 0, 0.0, null]], []], center(), aim_flat(), randi(), Game.dmg_mult(), 1.0, 1.0, 0.0, Game.stat("crit")], {})

func _powers(dt: float) -> void:
	var hurry := 2 if Game.has("deadline") and hp < max_hp * 0.35 else 1
	var wx: Dictionary = Weather.K[Weather.I.here]; if Opus.has("health"): heal(max_hp * 0.01 * dt, false, false)
	for p in Game.powers:
		p.tick(dt * wx.get("rate", 1.0) * (1.4 if Opus.has("rush") else 1.0) * (0.5 if curse.has("lag") else 1.0))
		if wx.has("mana"): p.mana = minf(p.mana + p.pot.regen * p.regen_mult * wx.mana * dt, p.pot.mana)
		if hurry_t > 0.0: p.wait_cast = maxf(p.wait_cast - dt * Gags.HURRY, 0.0); p.wait_rech = maxf(p.wait_rech - dt * Gags.HURRY, 0.0)
		if hurry > 1: p.wait_cast = maxf(p.wait_cast - dt, 0.0); p.wait_rech = maxf(p.wait_rech - dt, 0.0)
	var previous := holding
	holding = [false, false]; if down or Game.ui_open or leave_t > 0.0 or not (has_control() or not bot.is_empty()): return
	var near := 0
	for e in Enemies.I.units: if e.global_position.distance_to(global_position) < 18.0: near += 1
	for i in 2:
		var held: bool = bot.get("fire%d" % i, false) if not bot.is_empty() else (Game.ui.looking() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT if i == 0 else MOUSE_BUTTON_RIGHT) or Pad.I.fires(i))
		var pw: Power = Game.powers[i]; holding[i] = held
		var no := curse.stops(i); if no != "":
			blade.pressed[i] = false; if held and not previous[i]: trouble[i] = {"k": no, "t": 0.0}; Sfx.play("fizzle", -14.0)
			elif held: trouble[i].t += dt
			continue
		blade.pressed[i] = held and not previous[i]
		if blade.pressed[i] and blade.back(self, i): continue
		if held and pw.ready(): _fire(i, pw, near)
		elif held and trouble[i].t < 9.0: trouble[i].t += dt

var trouble := [{"k": "", "t": 9.0}, {"k": "", "t": 9.0}]      # for each hand: why the last pull of the trigger brought nothing, and how long ago
func _fire(i: int, pw: Power, near: int) -> void:
	pw.cond.low = hp < max_hp * 0.5; pw.cond.air = not is_on_floor(); pw.cond.mob = near >= 3; pw.cond.swarm = Combat.I.projs.reduce(func(n, p): return n + int(p.c.team == 0 and p.c.auth), 0) >= 12
	pw.cond.calm = fire_t > 2.0; pw.cond.boss = is_instance_valid(Game.boss) and Game.boss.position.distance_to(global_position) < 80.0; pw.cond.combo = Game.combo >= 10
	var before := pw.mana
	if Net.lab.active: Net.lab._gear()
	var tree := pw.cast()
	var evidence: Array = Net.lab.cast(i,pw,not tree.is_empty() and not pw.waiting) if Net.lab.active else []
	Game.used_charges(pw); if Game.practice: Game.lab_cast(i, pw)
	if pw.waiting:      # it goes on by itself as soon as it can be paid. Only a long wait is worth a word
		if pw.lack > 0.4: if trouble[i].k != "mana" or trouble[i].t > 0.7: Sfx.play("fizzle", -14.0); Awards.note("fizzle")
		if pw.lack > 0.4: trouble[i] = {"k": "mana", "t": 0.0}
		return
	fire_t = 0.0; last_hand = i
	if tree.is_empty():
		var k := "mana" if pw._starved else ("spent" if pw.slots.any(Mods.spent) and not pw.slots.any(func(s): return s != "" and not Mods.spent(s) and Mods.is_shot(Mods.get_mod(s))) else ("cond" if pw.said_no() else "none"))
		if pw.has_cards() or pw._starved or k == "spent": if trouble[i].k != k or trouble[i].t > 0.7: Sfx.play("fizzle", -14.0)
		trouble[i] = {"k": k, "t": 0.0}; return
	trouble[i] = {"k": "", "t": 9.0}; if pw.combo_used: Game.combo = 0; Fx.shell(center(), 1.8, Color("c77dff"), 0.25)
	var sly: float = Gags.VEIL_K if veil_t > 0.0 else 1.0; veil_t = 0.0
	var af: Dictionary = pw.pot.affix; if not af.is_empty() and randf() > pow(0.85, Mods.bonus(af, "save")): if before > pw.mana: pw.mana = before; Fx.word(center() + Vector3.UP * 1.4, Loc.t("Free cast"), Color("6fb4ff"))
	var toll := _bloody(tree); if toll > 0: hp = maxf(hp - 3.0 * toll, 1.0)
	var ticket := blade.prepare(self, tree, i, pw.wait_all)
	var side := aim_flat().cross(Vector3.UP) * (0.42 if i == 1 else -0.42)
	var mz := center() + Vector3.UP * 0.42 + side + look_dir() * 0.55
	var ap := attack_point(mz, i)
	if not ticket.is_empty(): ticket.aim = ap
	var dir := (ap - mz).normalized()
	if dir.dot(look_dir()) < 0.3: dir = look_dir()
	var pr := [i, tree, mz, dir, randi(), Game.dmg_mult() * sly, (1.0 + 0.3 * Mods.bonus(af, "speed")) * pw.pot.get("speed", 1.0), 1.0 + 0.25 * Mods.bonus(af, "size"), pw.pot.spread + Weather.K[Weather.I.here].get("spread", 0.0), Game.stat("crit") + 0.12 * Mods.bonus(af, "crit")]
	rig.arm["l" if i == 0 else "r"] = 1.0; Melee.wield(rig, i, tree)
	if _asks(tree, "super"): super_n += 1; if super_n == 15: Fx.shell(center(), 3.5, Color("ffd23f"), 0.5); Fx.word(center() + Vector3.UP * 1.6, Loc.t("Final form"), Color("ffd23f"), true); Sfx.play("pickup_rare", -4.0)
	send(pr, af, false, ticket, evidence); fx.shot(tree, pr, af); _recoil(tree, dir); bloom = maxf(bloom, _open(Mods.widest(tree, pr[8]), Mods.recoil(tree)))
	var el = tree[1][0][0]
	var d := Mods.at(el)
	var heavy: float = clampf((d.d + d.xd) / 60.0, 0.1, 1.2)
	kick += 0.006 + heavy * 0.018; if not Melee.swings(d): Feel.I.shot(heavy, mz, dir, d.c)
	Fx.light(mz, d.c, 1.2, 6.0, 0.08); Fx.p(mz, Vector3.ZERO, d.c, 0.09, 0.5 + heavy * 0.4, 0.1)
	Sfx.at(_snd(d), mz, -7.0 + heavy * 3.0, randf_range(0.92, 1.08))

static func _asks(shot: Array, k: String) -> bool: return shot[0].has(k) or shot[1].any(func(p): return p.size() > 6 and p[6].has(k) or p[3] != null and _asks(p[3], k))
const OPEN_TOP := 60.0          # the crosshair never opens further than this
static func _open(spread: float, recoil: float) -> float:
	## How far a cast opens the crosshair: by its spread in degrees and its recoil in m/s. Wild ones are squeezed, so that it stays in sight.
	return OPEN_TOP * (1.0 - exp(-(3.0 + 2.0 * spread + 1.6 * recoil) / OPEN_TOP))

const RECOIL_TOP := 24.0        # recoil alone never makes you faster than this
func _recoil(tree: Array, dir: Vector3) -> void:
	## Every cast pushes you away from your aim. On the ground your feet hold; in the air it can carry you.
	var r := Mods.recoil(tree) * maxf(1.0 - Game.stat("steady"), 0.0); if r <= 0.0 or down: return
	var v := dir * (r if int(tree[0].get("fl", 0)) & Mods.F_REV else -r)
	if is_on_floor() and v.y < 5.0: v.y = 0.0
	var most := maxf(velocity.length(), RECOIL_TOP); velocity = (velocity + v).limit_length(most); kick += r * 0.0012
	if v.y > 5.0: coyote = 0.0

static func _bloody(shot: Array) -> int:      # how often this cast asks for blood. A trigger's load is part of it
	return int(shot[0].get("blood", 0)) + shot[1].reduce(func(n, p): return n + (_bloody(p[3]) if p[3] != null else 0), 0)

func send(pr: Array, af: Dictionary, perk := false, ticket := {}, evidence := []) -> void:
	## Fire here and on every other screen.
	pr = pr.slice(0, 10); var add := Game.shot_add(); if not add.is_empty(): pr.append(add)
	var c := ctx(pr, true, self, af)
	if not evidence.is_empty(): c.lab_trace = evidence
	if not ticket.is_empty(): c.blade = ticket
	Combat.I.cast(Combat.world(c) if perk else c, pr[1], pr[2], pr[3]); Net.send_all("pcast", pr)

static func _snd(d: Dictionary) -> String:
	if Melee.swings(d): return "swing"
	if d.kind in ["zap", "plasma"]: return "zap"
	if d.kind == "laser": return "laser"
	if d.e & 1 or d.x > 3.0: return "fire"
	if d.e & 2: return "ice"
	if d.kind in ["heal", "shield", "slow", "blink", "tele", "lift", "zone", "well", "cloud", "nest", "mine"]: return "magic"
	return "heavy" if d.d >= 30.0 else "shoot"

static func ctx(pr: Array, auth: bool, src: Node3D, affix := {}) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = pr[4]
	return {"team": 0, "auth": auth, "src": src, "dm": pr[5], "sp": pr[6], "xr": pr[7], "spread": pr[8], "crit": pr[9], "rng": r, "i": pr[0], "affix": affix, "add": pr[10] if pr.size() > 10 else {}}

# ------------------------------------------------------------------ damage
const BRACE := 0.3              # how much of a hit you shrug off for BRACE_T seconds after a swing has landed
const BRACE_T := 0.6
const MOST := 0.55              # of your max HP in one hit, everything that lands with it included. Nobody dies of a single mistake, but the second one may do it
var shaken := 0.0; var volley := 0.0
var ails := {}                 # what is eating at you without hitting you -> seconds since the last time
func ail(k: String) -> void: ails[k] = 0.0
var hurt_by := ""          # the last monster that hit you
var cause := ["", ""]      # what took health from you last: how, and the name of whoever did it. See last_words()
var burn_by := ["", ""]; var tox_by := ["", ""]      # who set you on fire, and who poisoned you
func hurt(dmg: float, el: int, kb: Vector3, src, dot := false, by := "", from := []) -> void:
	## by: how it hurts, when it is no hit. from: whose doing it is, as [how, name], see Combat.hostile_ctx. The one who shot may be gone by the time it lands.
	if down or god or not Game.playing or (el != 0 and fx.immune(el, dmg, dot)): return
	if is_instance_valid(src) and src is Enemy: hurt_by = src.type      # what shot may be gone by the time it lands
	if not dot and iframe > 0.0:
		if dmg > 0.0: _dodged()
		return
	if not dot and dmg > 0.0 and shaken > 0.0 and grace <= 0.0: return      # a moment to breathe after a hit, longer after a big one
	if not dot and dmg > 0.0 and (fx.blocks() or _rocky()): return
	if not dot and dmg > 0.0 and Game.stat("wrap") > 0.0 and hurt_t > 8.0: dmg *= pow(0.5, Game.stat("wrap")); Fx.word(center() + Vector3.UP * 1.3, Loc.t("Pop"), Color("bfe4ff")); Sfx.play("bounce", -8.0, 1.8)
	if dot and by != "": ail(by)
	if not dot and Game.has("space"): dmg *= 1.3
	dmg *= Weather.I.boost(el, global_position, Game.has("umbrella")); if not dot: dmg = minf(dmg, max_hp * MOST)
	dmg *= (1.0 - Game.stat("eres") if el & 15 else 1.0)
	dmg *= (1.0 - Game.stat("armor")) * (1.0 - BRACE if brace_t > 0.0 else 1.0) * (0.5 if Game.buff.soup > 0.0 else 1.0) * (1.0 - Game.stat("guard") if guard_t > 0.0 else 1.0)
	if dmg <= 0.0: velocity += kb; return
	if not dot and blade.block(self, src, kb): dmg *= 0.45; kb = Vector3.ZERO
	if not dot:
		# A direct hit and its own blast, or a volley, land within a moment. The hardest part counts in full and the
		# rest adds a little, in whichever order they arrive, so a direct hit is never milder than a near miss.
		if grace > 0.0:
			if more >= 4: return
			more += 1; kb = Vector3.ZERO; var d := maxf(dmg - worst, 0.0) + 0.2 * minf(dmg, worst); worst = maxf(worst, dmg); dmg = d
		else: grace = 0.12; worst = dmg; more = 0; volley = 0.0
		shaken = maxf(shaken, grace + 0.8 * worst / max_hp); dmg = clampf(max_hp * MOST - volley, 0.0, dmg); volley += dmg; if dmg <= 0.0: return
		dmg = fx.pays(dmg)
	if bottle_t > 0.0 and by != "cold": dmg *= 0.5; bottled += dmg
	if from.is_empty(): cause = ["hit", src.title()] if by == "" and is_instance_valid(src) and src is Enemy else [by, ""]
	else: cause = [by if by != "" and from[0] == "hit" else from[0], from[1]]
	hp -= dmg
	if Net.lab.active and dmg > 0: Net.lab.received(src if not dot and cause[0] == "hit" else null)
	if not dot and is_instance_valid(src) and src is Enemy: blade.wound(self, dmg)
	if not dot:
		Awards.note("hit"); if by == "bolt": Awards.note("bolt")
		velocity += kb; hurt_t = 0.0; flow = 0.0; super_n = 0
		rig.fx(1.0, Color(0, 0, 0, 0)); Sfx.play("hurt", -6.0); Fx.I.add_shake(clampf(dmg * 0.018, 0.1, 0.6)); Pad.I.struck(dmg / max_hp)
		if is_instance_valid(src): hurt_dirs.append([(src.global_position - global_position).normalized(), 0.0])
		if el & Mods.FIRE and wet_t <= 0.0 and not Game.has("hotshoe"): burn_by = cause; burn = 2.5 / Weather.K[Weather.I.here].get("burn", 1.0)
		if el & Mods.TOX: tox_by = cause; tox = 4.0
		if el & Mods.ICE: chill = minf(chill + 0.45, 1.0)
		if el & Mods.WET: wet_t = 4.0; burn = 0.0
	else: hurt_t = minf(hurt_t, 3.0)
	if Weather.I.here == "blood" and not dot and is_instance_valid(src) and src is Enemy: Net.to_host("bite", [src.eid, dmg])
	if hp <= 0.0: _die()
	elif not dot: fx.was_hit()

const ROCK_T := 14.0            # seconds until the Pet Rock is back
func _rocky() -> bool:
	if Game.stat("rock") <= 0.0 or rock_t > 0.0: return false
	rock_t = ROCK_T / Game.stat("rock"); iframe = maxf(iframe, 0.3); var at := rock.global_position if rock else center(); Fx.debris(at, Color("8f8a80"), 8, 7.0); Sfx.play("clang", -6.0, 0.7); Fx.word(center() + Vector3.UP * 1.3, Loc.t("Good rock"), Color("c9c4b8"), true); return true
static func _rock() -> Mesh:
	var m := Mk.new(); m.ball(Vector3.ZERO, Vector3(0.24, 0.19, 0.22), Color("8f8a80"), 7, 5, 0.09); for s in [-0.07, 0.07]: m.ball(Vector3(s, 0.06, -0.19), Vector3.ONE * 0.05, Color.WHITE, 6, 4); m.ball(Vector3(s, 0.06, -0.235), Vector3.ONE * 0.025, Color("1a1420"), 5, 3)
	return m.mesh()
func _pet(_dt: float) -> void:
	var on := Game.stat("rock") > 0.0 and not down
	if on and rock == null: rock = MeshInstance3D.new(); rock.mesh = _rock();
	if on and rock.get_parent() == null: rock.material_override = Props.paint(); add_child(rock)
	if rock == null: return
	var a := Fx.I.now * 1.7; rock.visible = on and rock_t <= 0.0 and rig.visible; rock.position = rig.position + Vector3(cos(a) * 1.25, 1.35 + sin(Fx.I.now * 2.6) * 0.12, sin(a) * 1.25); rock.rotation.y = -a

const LEECH := 0.1              # damage can heal you by this part of your max HP every second, no matter how much you deal
var leech_left := 0.0; var leech_more := 0.0      # and as much again for Vampire Hours on a swing
var _sipped := 0.0; var _sip_at := -9.0
func sip(v: float, more := false) -> void:
	## Healing that comes in with the damage: many drops, one number.
	var full := minf(v, leech_left + (leech_more if more else 0.0)); v = minf(full, max_hp - hp)
	if Game.has("potluck") and full > 0.0: fx.meal(full); _leech(full - v)      # there is still somebody to feed when you have had enough
	if v <= 0.0: return
	_leech(v); var was := hp; heal(v, false, false); _sipped += hp - was
	if _sipped >= 1.0 and Fx.I.now - _sip_at > 0.6: _sip_at = Fx.I.now; Fx.number(center() + Vector3.UP, _sipped, Color("7dff9a"), false, Kit.plus(roundf(_sipped))); _sipped = 0.0
func _leech(v: float) -> void: var k := minf(v, leech_left); leech_left -= k; leech_more = maxf(leech_more - (v - k), 0.0)
func heal(v: float, show: bool, share := true) -> void:
	if down or curse.has("wilt"): return
	if share: fx.meal(v)
	var was := hp
	hp = minf(hp + v * Asc.heal(), max_hp)
	if blade.gray > 0.0: blade.recovered(hp - was)
	if show and hp - was >= 1.0: Fx.number(center() + Vector3.UP, hp - was, Color("7dff9a"), false, Kit.plus(roundf(hp - was))); for i in 4: Fx.p(center() + Fx.rv() * 0.6, Vector3(0, 2.2, 0), Color("7dff9a"), 0.6, 0.2, 0.02)

func _status(dt: float) -> void:
	if down:
		if Waves.I.on() or not Game.unlimited(): return      # until a friend helps, or the wave is over
		if dead_t > 4.0 and Game.all_down(): dead_t = 4.0; dead_max = 4.0      # nobody left to pick you up
		dead_t -= dt
		if dead_t <= 0.0: respawn()
		return
	leech_left = minf(leech_left + max_hp * LEECH * dt, max_hp * LEECH); leech_more = minf(leech_more + max_hp * LEECH * dt, max_hp * LEECH)
	for k in ails: ails[k] += dt
	wet_t = maxf(wet_t - dt, 0.0); chill = maxf(chill - dt * 0.35, 0.0)
	_exposed(dt)
	if is_on_floor() and World.I.lava(global_position.x, global_position.z, global_position.y) and not Game.has("hotshoe") and not god: Awards.note("lava", dt); burn = 2.0; burn_by = ["lava", ""]; hurt(16.0 * dt, 1, Vector3.ZERO, null, true, "lava")
	if burn > 0.0: burn -= dt; hurt(4.5 * dt, 1, Vector3.ZERO, null, true, "burn", burn_by)
	if tox > 0.0: tox -= dt; hurt(2.6 * dt, 8, Vector3.ZERO, null, true, "poison", tox_by)
	var r: float = Game.stat("hps") + max_hp * Weather.K[Weather.I.here].get("heal", 0.0)
	if r > 0.0 and hp > 0 and not curse.has("wilt"): hp = minf(hp + r * dt * Asc.heal(), max_hp); fx.meal(r * dt)

var roof_t := 0.0; var roofed := false; var cold := 0.0
func _exposed(dt: float) -> void:
	## Being out in it.
	var w: Dictionary = Weather.K[Weather.I.here]
	if w.get("dry", false): wet_t = 0.0
	if not w.has("wet") and not w.has("cold"): cold = maxf(cold - dt, 0.0); return
	roof_t -= dt
	if roof_t <= 0.0: roof_t = 0.3; roofed = Weather.roof(center() + Vector3.UP)
	if roofed or Game.has("umbrella") or Enemies.I.in_town(global_position) and w.has("cold"): cold = maxf(cold - dt * 2.0, 0.0); return
	if w.has("wet"): wet_t = maxf(wet_t, 0.5); burn = 0.0
	if not w.has("cold"): return
	var warm := burn > 0.0 or Combat.I.zones.any(func(z): return z.kind == "fire" and z.pos.distance_to(global_position) < z.r + 4.0)
	cold = clampf(cold + dt * (-1.5 if warm else (1.0 if Vector2(velocity.x, velocity.z).length() < 5.0 else -0.6)), 0.0, 5.0)
	if cold > 1.0 and not Game.has("frost"): chill = maxf(chill, minf((cold - 1.0) / 2.5, 1.0))
	if cold > 3.5 and not god: hurt(4.0 * Asc.weather() * dt, 2, Vector3.ZERO, null, true, "cold")

func last_words() -> String:
	## How you went down, for the screen. Empty when nobody knows.
	var who: String = cause[1]
	match cause[0]:
		"hit": return Loc.f("Killed by {0}", [who]) if who != "" else ""
		"burn": return Loc.f("Burned to death by {0}", [who]) if who != "" else Loc.t("Burned to death")
		"poison": return Loc.f("Poisoned by {0}", [who]) if who != "" else Loc.t("Died of poison")
		"ground": return Loc.f("Stood too long in what {0} left behind", [who]) if who != "" else Loc.t("Stood in it too long")
		"lava": return Loc.t("Killed by lava")
		"cold": return Loc.t("Frozen to death")
		"bolt": return Loc.t("Struck by lightning")
		"rock": return Loc.t("Hit by a falling rock")
		"bomb": return Loc.t("Killed by a lava bomb")
		"spore": return Loc.t("Poisoned by a puffball")
		"prop": return Loc.t("Caught in an explosion")
		"tile": return Loc.t("Hit by a piece of the ceiling")
	return ""

func _die() -> void:
	if Game.stat("insure") > 0.0 and insure_cd <= 0.0:
		insure_cd = 180.0; hp = max_hp * 0.5; iframe = 2.0; Awards.note("insure")
		Game.toast(Loc.t("Life Insurance paid out"), Color("ffd23f"), "perk"); Fx.shell(center(), 5.0, Color("ffd23f"), 0.6); return
	if not Game.practice: Game.count_fall(global_position)
	curse.clear(); hp = 0.0; down = true; fell_in = Geo.where(global_position); Game.stats.deaths += 1; Game.jot("death", [hurt_by, Game.boss.type if is_instance_valid(Game.boss) else ""]); burn = 0.0; tox = 0.0
	if Net.lab.active: Net.lab.down()
	Feats.fell(self); dead_t = 14.0 if not Game.puppets.is_empty() else 4.0; dead_max = dead_t
	var lost := int(Game.gold * 0.3) if not Floors.endless() and (Game.unlimited() or not Game.all_down()) else 0      # losing the wave or the run is enough
	Game.gold -= lost
	if lost > 0: Game.drops.spill(center(), lost); Game.toast(Loc.f("You dropped {0} coins", [Kit.num(lost)]), Color("ffd23f"), "", Loc.t("They come back by themselves within 90 seconds, or at once if you walk over them"))
	Fx.boom(center(), 3.0, 0, Game.HERO_COLORS[Game.color]); Sfx.play("down", 0.0)
	Net.send_all("pdown", [])
	Game.last_stand(0.0); Game.save()      # at once, see Game.lying

func lie(at: Array) -> void:
	## You were down when you left, so you are down when you come back, in the same place. With nobody there the run is over, as if they had left you.
	var p := Vector3(at[0], at[1], at[2]); fell_in = Geo.where(p); if fell_in > 0: Realms.I.ensure(fell_in)
	p.y = maxf(p.y, World.I.height(p.x, p.z, p.y) + 0.05); global_position = p; velocity = Vector3.ZERO
	hp = 0.0; down = true; dead_t = 14.0 if not Net.peers.is_empty() else 4.0; dead_max = dead_t

func _get_up(f: float) -> void:
	down = false; Game.run.erase("over"); hp = max_hp * f; iframe = 2.5; velocity = Vector3.ZERO
	Rescue.up(self); Sfx.play("pickup_rare", -2.0); Game.lying = {}; Game.save()

func unstuck() -> void:
	## Out of whatever you are wedged in, a few steps away. It is not a heal and not a way to travel.
	if down: return
	if stuck_cd > 0.0: Game.toast(Loc.f("Unstuck again in {0} s", [ceili(stuck_cd)]), Color("ff8a9a")); Sfx.play("deny", -8.0); return
	stuck_cd = 5.0; var o := global_position; var to := Vector3.INF
	for i in 88:
		var a := i * 2.4; var r := 2.0 + i / 8 * 1.0; var x := o.x + cos(a) * r; var z := o.z + sin(a) * r; var y := World.I.height(x, z, o.y)
		if World.I.sea(x, z, o.y, 0.0) or Vector2(x, z).length() > EDGE - 5.0 and Geo.where(o) == 0 or World.I.blocked(x, z, o.y) or absf(y - o.y) > 40.0 or not Combat.I._ray(Vector3(x, y + 0.3, z), Vector3(x, y + 6.0, z), 1 | 8).is_empty(): continue
		to = Vector3(x, y + 0.2, z); break
	if to == Vector3.INF:
		to = _camp(); var near := {}
		for p in World.I.data.poi: if p.t == "station" and (near.is_empty() or p.p.distance_to(to) < near.p.distance_to(to)): near = p
		Game.toast(Loc.f("No open ground nearby. You are back at {0}", [Pois.place(near.n)]), Color("4dffd2"))
	global_position = to; velocity = Vector3.ZERO; dash_t = 0.0; Fx.shell(center(), 1.8, Color("4dffd2"), 0.3); Sfx.play("blink", -8.0)

var fell_in := 0               # which of the hidden places you went down in. The body may drift out of it
func respawn() -> void:
	var hid := fell_in      # getting in was hard enough, so you wake up at the way in
	global_position = Realms.entry(hid) if hid > 0 else _camp()
	_get_up(1.0); iframe = 3.0; bottle_t = 0.0; bottled = 0.0; veil_t = 0.0; leave_t = 0.0
	for p in Game.powers: p.mana = p.pot.mana

func land(at: Vector3, whole: bool, still := false) -> void:
	## At the place of the next wave. In town you are as good as new. still: you are back in the wave you went down in, and stay down.
	fell_in = 0; global_position = at; velocity = Vector3.ZERO; dash_t = 0.0; if down and not still: _get_up(0.5)
	if whole: hp = max_hp; burn = 0.0; tox = 0.0; for p in Game.powers: p.mana = p.pot.mana
	iframe = 2.5; Fx.shell(center(), 2.4, Color("4dffd2"), 0.5); Fx.shell(global_position + Vector3.UP * 0.2, 4.0, Color("4dffd2"), 0.5, true); Sfx.play("blink", -5.0)

func _camp() -> Vector3:      # the nearest station you know
	var best := spawn_point; var bd := 1e9
	for p in World.I.data.poi:
		if p.t == "station" and Game.stations.has(p.n):
			var d: float = p.p.distance_to(global_position)
			if d < bd: bd = d; best = p.p + Vector3(0, 0.3, 3.0)
	return best

func _cam_ray(a: Vector3, b: Vector3) -> Dictionary:
	## The camera stops at walls and at things big enough to fill the screen, not at every trunk and lamp post.
	if Combat.I == null: return {}
	var h: Dictionary = Combat.I._ray(a, b, 1); var to: Vector3 = h.position if h else b; var from := a
	var foe := Game.boss
	if is_instance_valid(foe) and foe.hoa_hit and a.distance_squared_to(foe.global_position) < 625.0:
		var stop := foe.hoa_hit.cast(a, to, 0.09, true)
		if stop.is_finite():
			to = stop
			h = {"position": stop, "normal": b.direction_to(a)}
			if a.is_equal_approx(stop): return h
	for i in 4:
		var p: Dictionary = Combat.I._ray(from, to, 8)
		if p.is_empty(): return h
		if World.I.bulky(p.collider, p.shape): return p
		from = p.position + (to - a).normalized() * 0.05
	return h

# ------------------------------------------------------------------ camera and looks
func _process(dt: float) -> void:
	if cam == null: return
	if Game.ui.soft and not Pad.live() and has_control() and not Game.ui_open:
		var v := get_viewport().get_visible_rect().size; var m := get_viewport().get_mouse_position() / v - Vector2(0.5, 0.5)
		if absf(m.x) > 0.36: yaw -= signf(m.x) * (absf(m.x) - 0.36) * 16.0 * dt
		if absf(m.y) > 0.40: pitch = clampf(pitch - signf(m.y) * (absf(m.y) - 0.40) * 9.0 * dt, -1.45, 1.4)
	var aimp := pitch + kick * 0.6
	kick = lerpf(kick, 0.0, 1.0 - exp(-dt * 14.0)); bloom *= exp(-dt * 9.0); jar *= exp(-dt * 13.0); shove *= exp(-dt * 16.0)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, aimp)
	seen_at = smooth.at(global_position)
	var focus := seen_at + Vector3.UP * 1.75 + b.x * 0.95
	var want := 5.2 + flow * 0.9 + (3.0 if Game.boss and Game.boss.position.distance_to(global_position) < 110.0 else 0.0)
	var h := _cam_ray(seen_at + Vector3.UP * 1.6, focus)
	if h: focus = h.position + h.normal * 0.1
	h = _cam_ray(focus, focus + b.z * (want + 0.3))
	var d: float = (focus.distance_to(h.position) - 0.3) if h else want
	cam_dist = minf(lerpf(cam_dist, want, 1.0 - exp(-dt * 6.0)), maxf(d, 0.4))
	# with the editor docked on the right, slide over so you stay in the open part of the screen
	var sh := 1.9 if Game.ui_open and Game.ui.build.visible else 0.0
	if sh > 0.0 and Combat.I: var from := focus + b.z * cam_dist; h = Combat.I._ray(from, from + b.x * 2.2, 1); sh = minf(sh, maxf(from.distance_to(h.position) - 0.4, 0.0)) if h else sh
	cam.h_offset = lerpf(cam.h_offset, sh, 1.0 - exp(-dt * 12.0)) if cam.h_offset > 0.01 or sh > 0.0 else 0.0
	var pos: Vector3 = focus + b.z * (cam_dist + (minf(shove, maxf(d - cam_dist, 0.0)) if h else shove) * Game.settings.shake)
	var low := World.I.height(pos.x, pos.z, pos.y); if pos.y > low - 4.0: pos.y = maxf(pos.y, low + 0.25)
	if swim and not dive: pos.y = maxf(pos.y, 0.3)          # keep the lens dry
	var s: float = Fx.I.shake * Game.settings.shake
	sight = b; cam.global_transform = Transform3D(b * Basis.from_euler(jar * Game.settings.shake) * Basis.from_euler(Vector3(sin(Fx.I.now * 57.0), cos(Fx.I.now * 49.0), sin(Fx.I.now * 43.0)) * s * s * 0.045), pos + Fx.rv() * s * s * 0.12)
	var sp := Vector2(velocity.x, velocity.z).length()
	fov_now = lerpf(fov_now, Game.settings.fov + clampf((sp - 9.0) * 0.95, 0.0, 15.0) + (8.0 if dash_t > 0.0 else 0.0), 1.0 - exp(-dt * 7.0)); cam.fov = fov_now
	if cam.current: World.I.cam_pos = cam.global_position      # on the metro another one looks around
	RenderingServer.global_shader_parameter_set("hero_pos", seen_at)
	# body faces the crosshair while fighting, the run direction otherwise
	var fl := Vector3(velocity.x, 0, velocity.z)
	var tgt := yaw if fire_t < 1.0 or fl.length() < 1.0 else atan2(-fl.x, -fl.z)
	if help_t > 0.0 and fire_t >= 1.0: var pal := Rescue.target(self); if pal: var to := pal.global_position - global_position; tgt = atan2(-to.x, -to.z)
	if rig.act >= 0 and fl.length() < 1.5: tgt = emote_face
	if down and fl.length() < 1.0: tgt = face      # looking around does not turn you over
	tgt = Game.poi.toys.facing(tgt)
	face = lerp_angle(face, tgt, 1.0 - exp(-dt * 14.0)); rig.rotation.y = face
	var side := fl.dot(Basis(Vector3.UP, face).x) / 13.0
	rig.position = seen_at - global_position; Daily.wear(rig, true)
	if down: rig.swim = swim; rig.under = dive; Rescue.lie(self, dt)
	else:
		rig.rotation.x = 0.0; rig.rotation.z = 0.0; if help_t > 0.0 and not rig.helping: rig.dance = (rig.dance + randi_range(1, Rig.DANCES - 1)) % Rig.DANCES      # never the same one twice in a row
		rig.helping = help_t > 0.0
		rig.swim = swim; rig.under = dive; rig.tilt = atan2(velocity.y, maxf(sp, 1.0)) if dive else 0.0; if dive: sp = velocity.length()
		rig.busy = fire_t < 1.0; _emoting(dt)
		rig.animate(dt, sp, is_on_floor() or swim, velocity.y, pitch if fire_t < 1.0 else 0.0, side)
	rig.visible = cam.current and cam_dist > 1.0 and not (iframe > 0.35 and rig.rise <= 0.0 and fmod(Fx.I.now, 0.14) < 0.06); curse.show(dt, sp, is_on_floor() or swim, velocity.y)
	var au := Color(0, 0, 0, 0)
	if burn > 0: au = Color(1, 0.45, 0.1, 0.8)
	elif tox > 0: au = Color(0.5, 0.95, 0.2, 0.6)
	elif rig.helped > 0.0: au = Color(Rescue.C, 0.75 * rig.helped)
	elif chill > 0.2: au = Color(0.5, 0.9, 1, 0.7)
	elif super_n >= 5: au = Color(1.0, 0.85, 0.25, clampf(super_n / 15.0, 0.3, 1.0))
	elif Game.buff.five > 0: au = Color(Team.C, 0.75)
	elif Game.buff.rage > 0: au = Color(1, 0.7, 0.1, 0.7)
	if super_n >= 5 and randf() < super_n * 0.03: Fx.p(center() + Fx.rv() * 0.8 - Vector3.UP * 0.5, Vector3.UP * randf_range(3.0, 7.0), Color("ffd23f"), 0.35, 0.16, 0.02)
	rig.fx(clampf(1.0 - hurt_t * 6.0, 0, 1), au); _pet(dt)
	if flow > 0.5 and randf() < flow * 0.5: Fx.p(center() + Fx.rv() * 2.5 + fl * 0.5, -fl * 0.4, Color(1, 1, 1, 0.35), 0.25, 0.05, 0.02, 0.0, 0.0, 1.0, 3.0)
	step_acc += sp * dt
	if is_on_floor() and not down and step_acc > 2.6: step_acc = 0.0; Sfx.play("step", -22.0, randf_range(0.85, 1.15))
	var i := hurt_dirs.size() - 1
	while i >= 0:
		hurt_dirs[i][1] += dt
		if hurt_dirs[i][1] > 1.0: hurt_dirs.remove_at(i)
		i -= 1

func _net(dt: float) -> void:
	send_t -= dt
	if send_t > 0.0 or not Net.online or Net.peers.is_empty(): return
	send_t = 0.066
	var b := PackedByteArray(); b.resize(24)
	b.encode_float(0, global_position.x); b.encode_float(4, global_position.y); b.encode_float(8, global_position.z)
	b.encode_half(12, velocity.x); b.encode_half(14, velocity.y); b.encode_half(16, velocity.z)
	b.encode_u8(18, int(fposmod(face, TAU) / TAU * 255)); b.encode_s8(19, int(pitch * 80)); b.encode_u8(20, (1 if is_on_floor() else 0) | (2 if down else 0) | (4 if fire_t < 1.0 else 0) | (8 if swim else 0) | (16 if gliding else 0) | (32 if help_t > 0.0 else 0) | rig.dance << 6); b.encode_u16(21, int(maxf(hp, 0))); b.encode_u8(23, int(clampf(max_hp / 5.0, 0, 255)))
	Net.send_all("ps", [b])
