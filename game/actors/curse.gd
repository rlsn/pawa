class_name Curse
extends RefCounted
## What a boss can put on a player that takes no health: feet that stick, a power that says nothing, controls that are the wrong way round. What brings it
## is a Jinx. Every player keeps their own and tells the others, who only have to show it. Each of them has an answer, and after one that takes something
## out of your hands there is always a pause, so nobody is ever passed from one to the next.

## kind: [name, what to do about it, icon, colour, seconds, does it take something out of your hands]
const K := {
	"root": ["Rooted", "Dash to tear yourself loose", "webs", Color("9be04a"), 2.5, true],
	"mute": ["Silenced", "Your other power still works", "cease", Color("c77dff"), 4.0, true],
	"lag": ["Slow recharge", "Make every cast count until it wears off", "lag", Color("5a9cff"), 7.0, false],
	"hex": ["Hexed", "No powers, but quick legs. Run", "hex", Color("ff8af0"), 2.5, true],
	"wilt": ["No healing", "Any drink ends it", "crittox", Color("e0527a"), 9.0, false],
	"dizzy": ["Disoriented", "Left is right, and forward is back", "traffic", Color("ffb43a"), 3.5, true],
	"heavy": ["Weighed down", "No jumps and no dashes. Keep walking", "heavy", Color("d0b08a"), 4.0, true],
	"cling": ["Grounded", "No jumping. Your dash still works", "grav", Color("7fd0c0"), 5.0, true],
	"blind": ["Short-sighted", "You only see what is close. It lifts by itself", "stare", Color("aeb6ea"), 5.0, true],
}
const REST := 3.0              # seconds after one that took something out of your hands until the next one can
const AGAIN := 7.0             # and until the same one can
const SPAM := 20.0; const CROSS := 6.0; const CROSS_K := 1.4      # Spam Filter and Hard Feelings
const SIGHT := 13.0            # metres
const BODIES := ["goose", "penguin", "crab", "rat", "mole"]

var who: Node3D                # a Player or a Puppet
var on := {}                   # kind -> seconds left
var full := {}                 # kind -> of how many
var rest := {}                 # kind -> seconds until it can come back
var calm := 0.0
var sly := 0.0                 # Spam Filter: seconds until it catches the next one
var cross := 0.0               # Hard Feelings: seconds of more damage
var sky := -1.0                # how much of the sky the fog took before
var murk := 0.0                # how much of the view is gone, for the eye
var hand := 0                  # which power is silent
var beast: Rig = null
var web: MeshInstance3D = null
var t := 0.0

func _init(p: Node3D) -> void: who = p
func has(k: String) -> bool: return on.has(k)
func stops(i: int) -> String: return "hex" if on.has("hex") else ("mute" if on.has("mute") and i == hand else "")      # this hand does nothing, and why
func still() -> bool: return on.has("root")

func can(k: String) -> bool: return not who.down and rest.get(k, 0.0) <= 0.0 and not on.has(k) and not (K[k][5] and calm > 0.0)
func take(k: String, part := 1.0) -> bool:
	## You yourself. part: how long, close to home it is shorter.
	if not can(k) or who.iframe > 0.0 or Barrage.here()._safe(who.center()): return false
	if Game.has("spam") and sly <= 0.0: sly = SPAM; rest[k] = 2.0; Fx.shell(who.center(), 2.4, K[k][3], 0.4); Fx.word(who.center() + Vector3.UP * 1.5, Loc.t("Filtered"), Color("8dffb0"), true); Sfx.play("bounce", -6.0, 1.5); return true
	var s: float = K[k][4] * part * (0.5 if Game.has("sick") else 1.0); hand = who.last_hand; _put(k, s); rest[k] = s + AGAIN; if K[k][5]: calm = s + REST
	if k == "root": who.velocity = Vector3(0, minf(who.velocity.y, 0.0), 0)
	Sfx.play("deny", -4.0, 0.7); Fx.I.add_shake(0.2); Net.send_all("pcurse", [k, s])
	if Game.has("comp"): who.heal(who.max_hp * 0.08, true); who.dashes += 1.0
	return true
func heard(k: String, s: float) -> void:
	if not K.has(k): return
	if s > 0.0: _put(k, minf(s, 12.0))
	else: _drop(k)
func _put(k: String, s: float) -> void:
	on[k] = s; full[k] = s; var c: Color = K[k][3]; Fx.shell(who.center(), 2.2, c, 0.4); Fx.word(who.center() + Vector3.UP * 1.5, Loc.t(K[k][0]), c, true, 1.2); Sfx.at("fizzle", who.center(), -2.0, 0.8)
	if k == "hex": _shape(true)
	if k == "root": if is_instance_valid(web): web.queue_free()
	if k == "root": web = Combat.I._tele_node(who.global_position, 1.3, c)
func lift(k: String) -> void:
	## Your own doing: it is over early.
	if on.has(k): _drop(k); Net.send_all("pcurse", [k, 0.0])
func _drop(k: String) -> void:
	if not on.has(k): return
	on.erase(k); if who is Player and not who.down and Game.has("grudge"): cross = CROSS; Fx.word(who.center() + Vector3.UP * 1.5, Loc.t("Hard Feelings"), Color("ff6a5a"), true)
	Fx.sparks(who.center(), K[k][3], 10, 7.0)
	if k == "hex": _shape(false)
	if k == "root" and is_instance_valid(web): web.queue_free()
func clear() -> void:
	for k in on.keys(): lift(k)
	cross = 0.0; murk = 0.0

func step(dt: float) -> void:
	t += dt; calm = maxf(calm - dt, 0.0); sly = maxf(sly - dt, 0.0); cross = maxf(cross - dt, 0.0); murk = move_toward(murk, float(on.has("blind")), dt * 2.5); for k in rest: rest[k] = maxf(rest[k] - dt, 0.0)
	for k in on.keys(): on[k] -= dt; if on[k] <= 0.0: _drop(k)

func fog(E: Environment) -> void:
	## World, once the picture is painted: what is far away is gone. What is about to hit you from there still glows.
	if murk <= 0.0:
		if sky >= 0.0: E.fog_sky_affect = sky; sky = -1.0
		return
	if sky < 0.0: sky = E.fog_sky_affect
	var i := smoothstep(0.0, 1.0, murk); E.fog_depth_end = lerpf(minf(E.fog_depth_end, 200.0), SIGHT, i); E.fog_depth_begin = lerpf(minf(E.fog_depth_begin, 60.0), 4.0, i); E.fog_light_color = E.fog_light_color.lerp(Color("4a5070"), i * 0.8); E.fog_sky_affect = lerpf(sky, 0.94, i)

func _shape(go: bool) -> void:
	if is_instance_valid(beast): beast.queue_free()
	beast = null; Fx.smoke(who.center(), Color("ffd0f8"), 7, 0.9); Sfx.at("blink", who.center(), -6.0, 1.3); if not go: return
	var r: Array = EnemyDB.E[BODIES[posmod(who.pid, BODIES.size())]].rig; beast = Rig.new().build(r[0], Color(r[1]), Color(r[2]), Color(r[3]), K.hex[3]); beast.scale = Vector3.ONE * clampf(who.rig.bulk() / maxf(beast.bulk(), 0.1), 0.3, 3.0) * 0.8; who.add_child(beast)
func show(dt: float, sp: float, ground: bool, vy: float) -> void:
	## After the body has been put where it belongs.
	if is_instance_valid(beast): beast.visible = who.rig.visible; who.rig.visible = false; beast.position = who.rig.position; beast.rotation.y = who.rig.rotation.y; beast.animate(dt, sp, ground, vy)
	if on.has("root") and is_instance_valid(web): web.position = who.global_position + Vector3.UP * 0.12
	if on.is_empty() or fmod(t, 0.12) >= dt: return
	for k in on:
		var c: Color = K[k][3]; var o: Vector3 = who.center()
		match k:
			"dizzy": for i in 3: var a := t * 5.0 + i * TAU / 3.0; Fx.p(o + Vector3(cos(a) * 0.6, 1.2, sin(a) * 0.6), Vector3.ZERO, c, 0.25, 0.22, 0.05)
			"wilt", "lag": Fx.p(o + Fx.rv() * 0.6, Vector3.DOWN * 1.2, c, 0.6, 0.16, 0.02)
			"heavy", "root", "cling": Fx.p(who.global_position + Fx.rv() * Vector3(0.9, 0.1, 0.9), Vector3.UP * 0.4, c, 0.4, 0.2, 0.02)
			"mute", "blind": Fx.p(o + Vector3.UP * 0.5 + Fx.rv() * 0.35, Vector3.ZERO, c, 0.3, 0.2, 0.02)
