class_name Feel
extends Node3D
## What a hit feels like. Nothing in here decides who is hit or how hard. A monster that is struck stands still for a moment on your
## screen, is knocked back and swings up again; the camera takes a knock, the sound has weight, and whoever dies flies off the way you hit them.
## Everybody in a room lives by the clock of the host, so time itself only slows down where everybody sees why, when a boss
## breaks open or falls, or when nobody else is here.
static var I: Feel

const HOLD := [0.02, 0.085]    # seconds a monster stands still, after a light hit and after the heaviest
const REST := 3.0              # and this many times as long until it can be held again, or a hail of hits would freeze it on your screen
const FAR := 65.0              # further away nobody sees any of it
const BLOW := {"divineblade": "slice", "jab": "smack", "bat": "smash", "chair": "smash", "lunge": "smash", "hammer": "smash", "pan": "clang", "opener": "slice", "axe": "slice", "slash": "slice", "saw0": "slice", "longarm": "smack", "bite": "smack", "shake40": "smack", "once": "smash", "cutfirst": "slice", "trolley": "clang"}      # what a melee module sounds like when it lands
const BODIES := 14             # that many fly at once, the rest fall apart where they stand
const STREAK := 1.8            # seconds between two kills that belong together

var heft := 0.0                # the heaviest of your hits since the last picture: a hundred at once are one knock, not a hundred
var tired := 0.0               # and how many knocks there were lately. The more, the smaller the next one
var loud := {}                 # what that hit sounds like
var stars := 0
var bodies: Array = []         # {rig, mat, at, rel, from, v, axis, spin, ang, t, life, hold, c}
var streak := 0; var streak_at := -9.0

func _init() -> void: I = self; process_mode = Node.PROCESS_MODE_ALWAYS

static func weight(e: Node3D, dmg: float, crit: bool, fist: bool) -> float:
	## 0 to 1. How much of its health the hit takes is what counts. A boss has a lot of it, so it takes less to be a heavy one there.
	if e is Boss.Part: e = e.own
	var share: float = dmg / maxf(e.maxhp, 1.0) * (40.0 if e.boss else 1.7) if not e.is_dummy() else dmg / 90.0
	return clampf(share + (0.18 if crit else 0.0) + (0.22 if fist else 0.0), 0.05, 1.0)

func struck(e: Node3D, dmg: float, kb: Vector3, at: Vector3, c: Dictionary, crit: bool, by: String) -> void:
	## A hit of yours, or one that a friend lands: theirs move the monster too, but not your camera.
	var it: Node3D = e.own if e is Boss.Part else e; var fist: bool = by != "" and Mods.get_mod(by).get("melee", false)
	var w := weight(it, dmg, crit, fist) * (0.5 if c.has("world") else 1.0); var d := kb
	if d.length() < 0.5: d = at - it.center() if not is_instance_valid(c.get("src")) else it.center() - c.src.center()
	d = d.normalized(); push(it, d, w); e.flash = maxf(e.flash, 0.65 + 0.85 * w)
	if not c.auth or World.I.cam_pos.distance_to(at) > FAR * 1.6: return
	heft = maxf(heft, w); if loud.is_empty() or w > loud.w: loud = {"w": w, "at": at, "by": by if fist else "", "crit": crit, "d": d}
	if w < 0.14 or stars >= 8: return
	stars += 1; Fx.p(at, Vector3.ZERO, Color.WHITE, 0.07 + 0.04 * w, 0.35 + 1.3 * w, 0.1); Fx.sparks(at, Color("ffe9a8") if crit else Color.WHITE, int(2 + 9 * w), 8.0 + 12.0 * w, 0.28, 0.1 + 0.05 * w, d * 1.6)      # out of the back, the way the hit goes
	if w > 0.6: Fx.shell(at, 0.9 + 1.5 * w, Color("ffd23f") if crit else Color.WHITE, 0.16, true)

static func push(e: Node3D, d: Vector3, w: float) -> void:
	if w < e.blow.length() * exp(-e.blow_t * 8.0) * 0.75: return      # a scratch does not end the reaction to a real blow
	e.blow = d * w; e.blow_t = 0.0
	if e.calm_t <= 0.0 and e.rig: e.held = lerpf(HOLD[0], HOLD[1], w) * (0.6 if e.boss else 1.0); e.calm_t = e.held * (1.0 + REST); e.stand = e.global_position + e.rig.position

static func straighten(e: Node3D) -> void:
	## Before it is drawn: take back what the last picture bent.
	if not e.bent: return
	e.bent = false; e.rig.scale = e.size0; e.rig.position -= e.off; e.rig.rotation = Vector3(0.0, e.rig.rotation.y, 0.0)

static func bend(e: Node3D, dt: float) -> void:
	## After it is drawn: hold it, then let it swing.
	e.calm_t -= dt; var now := 1.0
	if e.held > 0.0: e.held -= dt; e.off = (e.stand - e.global_position).limit_length(0.8 if not e.boss else 0.3) + Fx.rv() * 0.05 * e.blow.length()
	else: e.blow_t += dt; e.off *= exp(-dt * 20.0); now = exp(-e.blow_t * 8.0) * cos(e.blow_t * 17.0)
	if e.blow_t > 0.6 and e.off.length_squared() < 0.0004: e.off = Vector3.ZERO; return
	if e.size0 == Vector3.ZERO: e.size0 = e.rig.scale
	var k: float = e.blow.length() * now * (0.12 if e.boss else (0.55 if e.elite >= 0 or e.rad > 0.95 else 1.0)); var a := Vector3.UP.cross(Vector3(e.blow.x, 0.0, e.blow.z))
	e.bent = true; e.rig.position += e.off; var b: Basis = e.rig.basis.scaled_local(Vector3(1.0 + 0.2 * k, 1.0 - 0.24 * k, 1.0 + 0.2 * k)); e.rig.basis = Basis(a.normalized(), 0.6 * k) * b if a.length() > 0.02 else b

# ------------------------------------------------------------------ your own side of it
func shot(heavy: float, from: Vector3, dir: Vector3, col: Color) -> void:
	## Pulling the trigger: fire out of the muzzle, and the camera is pushed back, more by the big ones.
	var pl := Game.player; pl.shove = maxf(pl.shove, 0.03 + 0.15 * heavy); pl.jar.z += randf_range(-1.0, 1.0) * 0.006 * heavy
	Fx.p(from + dir * 0.3, Vector3.ZERO, Color.WHITE, 0.05 + 0.03 * heavy, 0.28 + 0.6 * heavy, 0.05); Fx.sparks(from + dir * 0.3, col.lightened(0.45), int(2 + 6 * heavy), 9.0 + 9.0 * heavy, 0.15, 0.09, dir * 2.6)
	if heavy > 0.45: Fx.smoke(from + dir * 0.6, Color(0.75, 0.73, 0.78), 2, 0.5 + 0.5 * heavy, 0.8)
	if heavy > 0.45: Fx.I.shake = maxf(Fx.I.shake, 0.12 + 0.2 * heavy); Sfx.at("thud", pl.center(), -13.0 + 6.0 * heavy, 0.8)

func swung(p: Combat.Proj, side: float) -> void:
	## Your swing hit something: the arm stops where it landed, and so do you, for a moment.
	## Not with a Firm Handshake: forty stops in a second are one long one.
	var pl := Game.player; var w: float = loud.get("w", 0.3); var many: bool = p.d.has("beat"); if not many: pl.stick = maxf(pl.stick, lerpf(HOLD[0], HOLD[1], w) * 1.2) if p.d.kind != "lunge" else 0.0
	if not many or p.burst <= 1: pl.rig.hold = maxf(pl.rig.hold, lerpf(HOLD[0], HOLD[1], w))
	pl.jar += Vector3(-0.012 - 0.02 * w, side * 0.012, side * (0.01 + 0.025 * w)) / (1.0 + tired)

func killed(e: Enemy) -> void:
	## One of yours. Kills in a row climb the scale.
	streak = streak + 1 if Fx.I.now - streak_at < STREAK else 0; streak_at = Fx.I.now; var big := 1.0 if e.boss else (0.75 if e.elite >= 0 else 0.45)
	heft = maxf(heft, big); Sfx.play("kill", -8.0 + 4.0 * big, 1.0 + 0.06 * mini(streak, 9)); Sfx.at("burst", e.center(), -7.0 + 6.0 * big, 1.15 - 0.35 * big); Game.killmark.emit(e.elite >= 0 or e.boss)
	if e.elite >= 0 and Game.puppets.is_empty(): slow(55, 90, 0.06)

func _process(dt: float) -> void:
	_clock(); if get_tree().paused: return
	stars = 0; tired = maxf(tired - dt * 2.5, 0.0); _bodies(dt)
	if heft <= 0.0: return
	var pl := Game.player; var w := heft / (1.0 + tired); heft = 0.0; tired = minf(tired + w * 0.6, 4.0)
	if pl and w > 0.1: Fx.I.shake = maxf(Fx.I.shake, 0.08 + 0.36 * w); pl.fov_now -= 2.6 * w * w * Game.settings.shake; pl.jar.x += randf_range(-0.004, 0.006) * w
	if loud.is_empty(): return
	var q := loud; loud = {}
	if q.by != "": Sfx.at(BLOW.get(q.by, "smash"), q.at, -9.0 + 7.0 * q.w, 1.18 - 0.3 * q.w)
	if q.w > 0.16: Sfx.at("thud", q.at, -17.0 + 13.0 * q.w, 1.3 - 0.5 * q.w)
	if q.crit and tired < 2.5:      # a critical one always bites, however small it is: the view snaps in and a golden shell bursts off the monster
		if pl: pl.fov_now -= 2.2 / (1.0 + tired) * Game.settings.shake; Fx.I.shake = maxf(Fx.I.shake, 0.24 / (1.0 + tired))
		Fx.shell(q.at, 1.5 + 1.6 * q.w, Color("ffd23f"), 0.2, true)
	if q.crit and q.w > 0.2: Sfx.at("crunch", q.at, -12.0 + 7.0 * q.w)

# ------------------------------------------------------------------ whoever falls
func fell(e: Enemy) -> bool:
	## The body flies, spins and comes apart. False: there are too many already, or nobody would see it.
	if bodies.size() >= BODIES or e.rig == null or not e.rig.visible or e.boss or World.I.cam_pos.distance_to(e.global_position) > FAR: return false
	straighten(e); var r := e.rig; var g := r.global_transform; e.remove_child(r); add_child(r); r.global_transform = g
	var u: Vector3 = e.blow if e.blow_t < 0.35 else Vector3.ZERO; var w := u.length(); var d := Vector3(u.x, 0.0, u.z).normalized(); var light := 1.0 if e.elite < 0 and e.rad < 0.95 else 0.6      # nobody hit it just now: it burnt, or something fell on it
	var axis := Vector3.UP.cross(d) if d.length() > 0.1 else Fx.rv(); r.fx(1.0, Color(r.glow, 0.8))
	bodies.append({"rig": r, "at": e.center(), "rel": g.origin - e.center(), "from": g.basis, "v": (d * (5.0 + 15.0 * w) + Vector3.UP * (3.5 + 5.5 * w)) * light * (0.35 if Daily.on("gas") else 1.0 + 0.4 * (Daily.push() - 1.0)), "axis": axis.normalized(), "spin": (5.0 + 11.0 * w) * light, "ang": 0.0, "t": 0.0, "life": 0.32 + 0.4 * w + (1.5 if Daily.on("gas") else 0.7 if Daily.on("kick") else 0.0), "hold": 0.03 + 0.05 * w, "c": Color(e.def.rig[1]) if e.def.has("rig") else r.glow, "rad": e.rad})
	return true

const FALL := 1.15             # seconds a boss takes to go
func toppled(e: Boss) -> void:
	## A boss does not just vanish. It stands there, bursting, and everybody who is near sees it go in slow motion.
	if e is Lady or e is Persona and e.human() or e.rig == null or World.I.cam_pos.distance_to(e.global_position) > 130.0: return      # they do not fall
	straighten(e); var r := e.rig; var g := r.global_transform; e.remove_child(r); add_child(r); r.global_transform = g; r.fx(1.0, Color(r.glow, 1.0))
	bodies.append({"rig": r, "at": e.center(), "rel": g.origin - e.center(), "t": 0.0, "life": FALL, "hold": 0.0, "next": 0.0, "boss": true, "c": r.glow, "rad": e.rad}); slow(130, 700, 0.05); Fx.I.shake = maxf(Fx.I.shake, 0.7)

static func opened(e: Boss) -> void:
	## Its seal breaks: a breath for everybody who is near, and it reels.
	if I == null or World.I.cam_pos.distance_to(e.global_position) > 130.0: return
	slow(80, 380, 0.05); e.held = 0.12; if e.rig: e.stand = e.global_position + e.rig.position
	e.flash = 1.0; Fx.sparks(e.center(), Color("fff2c8"), 50, 24.0, 0.7, 0.2); Fx.light(e.center(), Color("ffd86a"), 5.0, e.rad * 10.0, 0.5); Sfx.at("crunch", e.position, 2.0, 0.6)

func _topple(b: Dictionary, dt: float) -> bool:
	b.t += dt; b.next -= dt; var u: float = b.t / b.life; b.rig.global_position = b.at + b.rel + Fx.rv() * 0.3 * u; b.rig.fx(0.5 + 0.5 * sin(b.t * (20.0 + 40.0 * u)), Color(b.c, 1.0))
	if b.next <= 0.0 and u < 0.85: b.next = 0.13; var q: Vector3 = b.at + Fx.rv() * b.rad * 0.9; Fx.boom(q, b.rad * 0.45, 0, b.c); Sfx.at("boom", q, -5.0, 1.2 - 0.4 * u)
	if u < 1.0: return false
	Fx.boom(b.at, b.rad * 2.4, 0, b.c); Fx.shell(b.at, b.rad * 6.0, b.c, 0.8, true); Fx.debris(b.at, b.c, 90, 13.0); Fx.sparks(b.at, Color.WHITE, 40, 22.0, 0.7, 0.2); Fx.I.shake = maxf(Fx.I.shake, 0.9); Sfx.at("boom_big", b.at, 2.0, 0.85); return true

func _bodies(dt: float) -> void:
	for i in range(bodies.size() - 1, -1, -1):
		var b: Dictionary = bodies[i]; if not is_instance_valid(b.rig): bodies.remove_at(i); continue
		if b.has("boss"):
			if _topple(b, dt): b.rig.queue_free(); bodies.remove_at(i)
			continue
		if b.hold > 0.0: b.hold -= dt; b.rig.global_position = b.at + b.rel + Fx.rv() * 0.06; continue
		b.t += dt; var u: float = b.t / b.life
		if u >= 1.0: Fx.debris(b.at, b.c, 9, 6.0); Fx.sparks(b.at, b.rig.glow, 5, 7.0); b.rig.queue_free(); bodies.remove_at(i); continue
		b.v.y += dt * (9.0 if Daily.on("gas") else -26.0 * Daily.grav(1.0)); b.at += b.v * dt; b.ang += b.spin * dt; var low: float = World.I.height(b.at.x, b.at.z, b.at.y) + b.rad * 0.7
		if b.at.y < low and b.v.y < 0.0: b.at.y = low; b.v = Vector3(b.v.x * 0.6, -b.v.y * 0.45, b.v.z * 0.6); b.spin *= 0.6
		var q := Basis(b.axis, b.ang); b.rig.global_transform = Transform3D(q * b.from, b.at + q * b.rel)
		b.rig.fx(maxf(1.0 - u * 3.0, 0.0), Color(b.rig.glow, 0.8 * (1.0 - u))); b.rig.mat.set_shader_parameter("dissolve", smoothstep(0.45, 1.0, u))

# ------------------------------------------------------------------ time
var slowed := 0; var _hold := 0; var _back := 0; var _k := 1.0; var _set := 1.0
static func slow(hold: int, back: int, k: float) -> void:
	## Milliseconds of real time: that long nearly nothing moves, and that long until it is back to normal.
	if I == null or (Engine.time_scale != 1.0 and I.slowed == 0): return      # somebody else has set the clock
	I.slowed = Time.get_ticks_msec(); I._hold = hold; I._back = maxi(back, 1); I._k = k; I._set = k; Engine.time_scale = k

func _clock() -> void:
	if slowed == 0: return
	if not is_equal_approx(Engine.time_scale, _set): slowed = 0; return
	var t := Time.get_ticks_msec() - slowed; var u := clampf(float(t - _hold) / _back, 0.0, 1.0); if get_tree().paused or not Game.playing: u = 1.0
	_set = lerpf(_k, 1.0, u * u) if t > _hold or u >= 1.0 else _k; Engine.time_scale = _set
	if u >= 1.0: slowed = 0; Engine.time_scale = 1.0

func clear() -> void:
	for b in bodies: if is_instance_valid(b.rig): b.rig.queue_free()
	bodies.clear(); heft = 0.0; loud = {}
