class_name Enemy
extends Node3D
## One monster. The host runs think(); other clients interpolate snapshots of it.

var eid := 0
var type := ""
var def: Dictionary
var level := 0.0
var spawn_biome := -1          # keep the same health across region borders, including for late joiners
var elite := -1                # what is wrong with it, see EnemyDB.ELITE
var rank := 0                  # and how much: the tier of an elite, 1 to 3. 0 for everybody else
var deck: Array = []
var hp := 1.0
var maxhp := 1.0
var tough := 1.0               # see ramp()
var hpf := 1.0                 # replicated fraction
var rad := 0.6
var half := 1.0
var flying := false
var dead := false
var boss := false
var st := 0                    # replicated status bits
var pals := {}                 # which of the others has hit it with what, and when, see Team
var team_t := -9.0; var zap_t := -9.0; var burst_t := -9.0; var burst := 0.0
var frozen := false
var hexed := false             # an animal for a moment, see hex()
var open_until := 0.0; var open_by := 0.0      # a Letter Opener was here: how long, and what it adds. Everybody has their own
var winding := false
var rooted := false; var asleep := false; var aloft := false; var small := false; var quiet := false; var lost := false      # what the woes look like, for everybody, see afflict()
var blade_pull_at := -1.0
var bare_until := -9.0; var hat_until := -9.0; var glitters := false; var notes := {}; var last := {}      # everybody has their own, see Gags
var flash := 0.0
var shown := 0.0               # seconds the health bar stays visible
var rig: Rig
var smooth := Smooth.new()
var body: AnimatableBody3D
const HoaCollision = preload("res://actors/hoa_collision.gd")
var hoa_skeleton: Skeleton3D
var hoa_hit: HoaCollision
var power: Power
var aura := Color(0, 0, 0, 0)
var dm := 0.5
var rush := 0.0                # how soon it attacks again, see Floors.rush
# replication
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var yaw := 0.0
var last_pos := Vector3.ZERO
var spd := 0.0
# host state
var target: Node3D
var vel := Vector3.ZERO
var kbv := Vector3.ZERO
var grounded := true
var ai_t := 0.0
var wind := 0.0
var strafe := 1.0
var burn := 0.0; var burn_dps := 0.0; var burn_by := 0
var tox := 0.0; var tox_dps := 0.0; var tox_by := 0
var wet := 0.0; var oil := 0.0; var chill := 0.0; var frz := 0.0; var stun := 0.0
var aim_dir := Vector3.FORWARD
var idle_t := 0.0
var camp := -1
var credit := {}               # peer id -> damage, for kill credit
var shares := {}               # of a boss: peer id -> [what it really lost to them, seconds since their first hit]
var last_hit := {}             # peer id -> game time of the last hit that cost health
var home := Vector3.ZERO
var mate_hit := -99.0           # the same for an AI teammate. It earns nobody anything, see _lets_go()
var post := Vector3.INF         # the middle of the camp it belongs to, see _lets_go()
var homeward := false          # gave up and is on its way back there
var sep := Vector3.ZERO
var lead_skill := 0.7            # 1 = perfect prediction, rolled per attack so dodging stays possible
var shot_speed := 30.0
var sep_t := 0
var fx_key := -1
var spring_contrast := false; var worn := ""
# Repaint the primary fabric, fur or enamel only. Keep the rig's original trim.
const SPRING_COATS := {
	"roomba": Color("d7392e"), "drone": Color("ed7c29"),
	"rat": Color("c7693e"), "thug": Color("713997"),
	"gnome": Color("2251cc"), "goose": Color("fff1c5"),
}
var anim_skip := 0
var lazy := 0.0
var pounce := false; var pounce_t := 0.0
var party := 1                 # how many players its health was made for
var aid := 0.0                 # and how much more for the AI teammates, see Mates.weight
var miss := 0                  # snapshots in a row that did not mention it
var hr := 0.6; var hs := 0.0   # shots hit a capsule: this radius, this far up and down from the middle
# traits, see EnemyDB.TRAIT
var blink_t := 2.0
var ward_t := 1.0
var dash_t := 2.0              # until the next charge
var dash_w := 0.0              # lining up
var dash_go := 0.0             # charging
var dash_dir := Vector3.ZERO
var dash_hit := {}
var woken := false
var dared := -1               # who has taunted it, and until when, see Emote
var dared_t := 0.0
var provoked := false          # a player has hit it. It forgets when it has nobody left to go for
var watched := false
var tricks: Array = []         # what it has learned, see Tricks
var edge := 0.0                # how good it is at them
var ammo: Array = []           # what its patterns are made of
var trick_t := 3.0; var plan := ""; var last_trick := ""; var dodge_t := 1.0
var cue: Array = []            # [seconds left, Callable]: the rest of a pattern
var bare := false; var gnawed := -9.0; var runs := Vector3.INF; var run_to := Vector3.INF; var run_t := 0.0      # see Goals: carries nothing, when it last hit the machine, and the middle of where it runs about
var restored := false          # has died once already, see Weather "backup"
var poise_t := 0.0             # an elite or something big that was staggered up close stands firm for so long
# how the last hit looks, see Feel: which way and how hard, since when, standing still for, and what is bent for it
var blow := Vector3.ZERO; var blow_t := 9.0; var held := 0.0; var calm_t := 0.0; var stand := Vector3.ZERO; var off := Vector3.ZERO; var size0 := Vector3.ZERO; var bent := false

## How much more health things have, by level counted from 0, see Floors. Whatever hurts monsters but is not somebody's own shot (perks,
## barrels, burning oil, the weather) is multiplied by it as well, so it is worth the same everywhere.
static func ramp(lv: float) -> float: return Floors.ramp(lv)

func code() -> int: return EnemyDB.coded(elite, rank) if elite >= 0 else -1      # both of them in one number, for the others and for Loot
func setup(id: int, t: String, p: Vector3, lv: float, el: int, dk: Array) -> void:
	rank = EnemyDB.rank(el); el = EnemyDB.wrong(el); var up: Dictionary = EnemyDB.TIER[rank]
	eid = id; type = t; level = lv; elite = el; deck = dk; home = p
	def = Floors.dress(EnemyDB.E[t]) if t != "dummy" else EnemyDB.E[t]
	var bit := lv < -1.7; if bit: lv = -1.6 - lv      # what splits further up leaves pieces of its own level
	var sc: float = up.size * (0.7 if bit else 1.0)
	rad = def.r * sc; half = maxf(def.h, 0.05) * sc; flying = def.ai == "fly"
	party = Enemies.I.party_in; aid = Enemies.I.aid_in
	if spawn_biome < 0: spawn_biome = World.I.biome(p.x, p.z, p.y)
	tough = ramp(Floors.place(lv) if t != "dummy" else lv)
	var base_hp := Floors.monster_hp(spawn_biome) * EnemyDB.part(t, lv, p) if t != "dummy" else float(def.hp)
	maxhp = base_hp * tough * up.hp * crowd(party + aid) * Asc.hp(false) * Floors.hp() * (0.3 if bit else 1.0); hp = maxhp
	dm = Floors.bite(lv) * up.dmg * Asc.dmg() * Floors.dmg() * (0.6 if bit else 1.0)
	rush = Tricks.rush(lv)
	if not bit and t != "dummy":
		tricks = Tricks.learn(id, t, def, lv, rank, Geo.where(p) == 3); edge = Tricks.dense(lv); ammo = Tricks.ammo(dk, 0); trick_t = randf_range(1.2, 4.0)
		for k in tricks: if k in ["dash", "blink"]: def = def.duplicate(); def[k] = 5.5
	position = p; net_pos = p; last_pos = p
	var r: Array = def.rig
	if type == "fake": rig = Look.of(_who()); rig.scale *= sc; rig.swim = Geo.where(p) == 3; rig.under = rig.swim
	else: rig = Rig.new().build(r[0], Color(r[1]), Color(r[2]), Color(r[3]), Color(r[4]) if el < 0 else EnemyDB.ELITE[el].c, sc * def.get("k", 1.0))
	add_child(rig)
	if el >= 0: aura = Color(EnemyDB.ELITE[el].c, 0.9)
	power = Power.new({"name": "", "rar": 0, "shuffle": false, "casts": 1, "delay": def.get("delay", 0.5), "rech": maxf(def.get("rech", 1.5) * lerpf(0.66, 0.46, rush) * up.rest - def.get("delay", 0.5), 0.1), "mana": 9999, "regen": 999, "cap": dk.size(), "spread": 3.0, "always": "", "affix": {}}, dk); power.grow = Floors.arm(dk, id, el >= 0, Floors.force_of(Floors.place(lv)))
	for m in dk:
		var md := Mods.get_mod(m)
		if not md.is_empty() and Mods.is_shot(md): shot_speed = maxf(md.s * 0.75, 12.0) if md.s > 0.0 else 400.0; break
	_hitbox(rad + 0.18, half)
	ai_t = randf() * 0.4; idle_t = randf_range(0.4, 1.2)
	Fx.shell(center(), rad * 2.4, Color("ff4060") if el < 0 else EnemyDB.ELITE[el].c, 0.35)

const MORE := 0.6              # of its health, for every player after the first. What it pays goes by Loot.crowd
func crowd(n: float) -> float: return n if boss else 1.0 + MORE * (n - 1.0)      # every player more brings a boss as much again as one alone

func rescale(n: int, a := 0.0) -> void:
	## Players joined or left the fight: same share of health left, different total.
	maxhp *= crowd(n + a) / crowd(party + aid); party = n; aid = a; hp = hpf * maxhp

func _who() -> Node3D:
	## The same friend on every screen.
	var l := Game.players(); l.sort_custom(func(a, b): return a.pid < b.pid); return l[eid % l.size()] if not l.is_empty() else null

func _hitbox(r: float, hh: float) -> void:
	hr = r if hh > r else maxf(r, hh); hs = maxf(hh + 0.15 - r, 0.0) if hh > r else 0.0
	body = AnimatableBody3D.new(); body.sync_to_physics = false
	body.collision_layer = 4; body.collision_mask = 0; body.set_meta("enemy", self)
	if hoa_skeleton:
		add_child(body)
		hoa_hit = HoaCollision.new(hoa_skeleton, body)
		return
	var cs := CollisionShape3D.new()
	if hh > r: var c := CapsuleShape3D.new(); c.radius = r; c.height = hh * 2.0 + 0.3; cs.shape = c
	else: var s := SphereShape3D.new(); s.radius = maxf(r, hh); cs.shape = s
	cs.position.y = half
	body.add_child(cs); add_child(body)

func center() -> Vector3: return global_position + Vector3.UP * half
func title() -> String: var n := Daily.title(Loc.t(def.n)); return Loc.f("{0} {1}", [Loc.t(EnemyDB.ELITE[elite].n), n]) if elite >= 0 else n
func armor_at(p: Vector3) -> float:
	## Asked on the shooter's own machine, so it only uses what everybody can see.
	if winding or frozen or hexed or asleep: return 1.0      # no shield, no shell
	if def.has("guard"): var o := p - center(); return def.guard if Vector3(o.x, 0, o.z).normalized().dot(Vector3(-sin(yaw), 0, -cos(yaw))) > 0.25 else 1.0
	if def.has("shy") and spd < 0.6: return 0.3
	return 1.0
func reflects(_p, _at: Vector3) -> bool: return false
func sealed() -> bool: return false      # nothing gets through, see Boss
func _left(h: float) -> float: return h      # what is left of its health after a hit
func ruled(at: Vector3, c: Dictionary, by: String) -> float:
	## What the rules of a floor make of a hit. Asked on the shooter's own machine, like armor_at().
	if boss or is_dummy(): return 1.0
	var k := 1.0
	if Floors.on("cover") and covered(): k *= 0.15
	if Floors.on("close") and is_instance_valid(c.get("src")): var d: float = c.src.global_position.distance_to(at); k *= 0.5 if d > 22.0 else (1.4 if d < 9.0 else 1.0)
	if by != "" and Floors.on("habit"):      # what lies around or comes from a perk is nobody's habit
		if used != "": k *= 0.65 if by == used else 1.6
		used = by
	return k
var used := ""                 # the module that hit it last
var cover_t := 0.0; var cover := false
func covered() -> bool:
	## An elite nearby. Looked up a few times a second, not for every hit.
	if elite >= 0: return false
	if Fx.I.now >= cover_t: cover_t = Fx.I.now + 0.3; cover = Enemies.I.units.any(func(e): return e.elite >= 0 and not e.dead and e.position.distance_squared_to(position) < 144.0)
	return cover
func is_dummy() -> bool: return type == "dummy"

func _process(dt: float) -> void:
	if dead: return
	flash = move_toward(flash, 0.0, dt * 9.0)
	shown = maxf(shown - dt, 0.0)
	if not Net.is_host:
		position = position.lerp(net_pos, 1.0 - exp(-dt * 11.0)); yaw = lerp_angle(yaw, net_yaw, 1.0 - exp(-dt * 12.0))
	visuals(dt)

func _spring_palette() -> void:
	var active := not is_dummy() and beast == null and type != "fake" and (woken or not def.has("ambush")) \
			and World.I.biome(position.x,position.z,position.y) in BiomeBlend.SURFACES
	if active == spring_contrast: return
	spring_contrast = active
	rig.mat.set_shader_parameter("spring_contrast",active)
	if active and SPRING_COATS.has(type):
		rig.mat.set_shader_parameter("base_coat",Color(def.rig[1]))
		rig.mat.set_shader_parameter("spring_coat",SPRING_COATS[type])

func visuals(dt: float) -> void:
	var far := World.I.cam_pos.distance_to(global_position); Feel.straighten(self); if hexed != (beast != null): _shape()
	if small != _shrunk: _shrink()
	rig.visible = far < 190.0
	if not rig.visible: return
	var mv := position - last_pos; last_pos = position
	spd = lerpf(spd, Vector2(mv.x, mv.z).length() / maxf(dt, 0.001), 1.0 - exp(-dt * 10.0))
	if far > 65.0:                 # distant monsters animate at a third of the rate
		anim_skip += 1; lazy += dt
		if anim_skip % 3 != 0: return
		dt = lazy; lazy = 0.0
	_spring_palette()
	rig.rotation.y = yaw
	if Net.is_host and (target != null or homeward): rig.position = smooth.at(position) - position
	if frozen: fx_key = -1; rig.fx(maxf(flash, 0.0), Color(0.5, 0.9, 1.0, 0.8), Color(0.6, 0.85, 1.1)); Feel.bend(self, dt); return
	Daily.wear(rig); rig.animate(dt if held <= 0.0 else 0.0, spd, grounded or flying, vel.y, 0.0, 0.0)
	if winding: rig.atk = maxf(rig.atk, 0.55)
	var a := aura
	if winding: a = Color(rig.glow, 1.0 if fmod(Fx.I.now, 0.12) < 0.06 else 0.4)
	elif Floors.on("cover") and far < 65.0 and covered(): a = Color(0.6, 0.72, 0.95, 0.8)
	elif st & Mods.FIRE: a = Color(1.0, 0.45, 0.1, 0.8)
	elif st & Mods.TOX: a = Color(0.5, 0.95, 0.2, 0.6)
	elif st & Mods.WET: a = Color(0.2, 0.5, 1.0, 0.5)
	var key := int(flash * 8.0) | (int(a.a * 15.0) << 4) | (int(a.r * 7.0) << 8) | (st << 12)
	if key != fx_key or worn != Daily.now: fx_key = key; worn = Daily.now; rig.fx(flash, a, Color(0.45, 0.4, 0.35) if st & Mods.OIL else Color.WHITE)
	if Daily.now != "" and not is_dummy(): Daily.pose(rig, dt if held <= 0.0 else 0.0, half, spd > 0.6, winding, eid)
	if far <= Feel.FAR: Feel.bend(self, dt)
	if st & Mods.FIRE and randf() < 0.3: Fx.p(center() + Fx.rv() * rad * 0.7, Vector3(0, 2.5, 0), Color("ff9a3d"), 0.45, 0.3, 0.02, -2.0)
	if far < 65.0:
		if asleep and randf() < dt * 2.5: Fx.p(center() + Vector3(0.2, half * 0.9, 0), Vector3(0.5, 1.2, 0), Color("c9c4ff"), 1.3, 0.1, 0.34, 0.0, 0.5)
		if rooted and randf() < dt * 14.0: var w := randf() * TAU; Fx.p(global_position + Vector3(cos(w), 0.15, sin(w)) * (rad + 0.35), Vector3(0, 0.8, 0), Color("7de0a0"), 0.5, 0.2, 0.05)
		if quiet and randf() < dt * 6.0: Fx.p(center() + Vector3(0, half + 0.2, 0) + Fx.rv() * 0.2, Vector3(0, 0.3, 0), Color("ff4d5e"), 0.4, 0.22, 0.05)
		if aloft and randf() < dt * 16.0: Fx.p(global_position + Fx.rv() * rad, Vector3(0, 2.0, 0), Color("bfe0ff"), 0.5, 0.16, 0.02)
		if glitters and randf() < dt * 9.0: Fx.p(center() + Fx.rv() * maxf(rad, half), Vector3(0, -0.4, 0), [Color("ffd23f"), Color("ff7ae0"), Color("7fe3ff")][randi() % 3], 0.5, 0.14, 0.02, 1.0)
		_wear_hat()
	if st & Mods.TOX and randf() < 0.12: Fx.p(center() + Fx.rv() * rad * 0.7, Vector3(0, 1.4, 0), Color("a6ff4d"), 0.6, 0.12, 0.2, 0.0, 0.0, 0.3, 0.0, 2.0)

var _shrunk := false; var _hat: MeshInstance3D = null
func _shrink() -> void:
	_shrunk = small; for r in [rig, _own]: if r != null: r.scale *= 0.5 if small else 2.0
	size0 = Vector3.ZERO; Fx.shell(center(), maxf(rad, half) * 1.8, Color("6ae0ff"), 0.3); Sfx.at("blink", center(), -10.0, 1.6 if small else 0.8)
func _wear_hat() -> void:
	## A traffic cone, for as long as somebody has put one on it.
	var on := hat_until > Fx.I.now
	if on and _hat == null: _hat = MeshInstance3D.new(); _hat.mesh = Props.shape("cone"); _hat.material_override = Props.paint(); add_child(_hat)
	if _hat == null: return
	if not on: _hat.queue_free(); _hat = null; return
	_hat.position = Vector3.UP * half * (2.0 if not small else 1.0); _hat.rotation = Vector3(sin(Fx.I.now * 5.0) * 0.12, yaw, cos(Fx.I.now * 4.0) * 0.12); _hat.scale = Vector3.ONE * clampf(rad * 1.7, 0.7, 2.6)

# ------------------------------------------------------------------ host only

func take(dmg: float, el: int, kb: Vector3, from: int) -> void:
	if dead: return
	if is_dummy(): hp = maxhp; rig.atk = 1.0
	var was := hp; hp = _left(hp - dmg); woken = true; sleep_t = 0.0 if dmg >= 0.5 else sleep_t; provoked = provoked or from > 0 or from <= Mates.PID; _count(was, from)
	if hp < was: credit[from] = credit.get(from, 0.0) + dmg
	var heavy := 0.12 if boss else (0.45 if def.get("ai", "") == "tank" or elite >= 0 else 1.0)
	kbv = (kbv + kb * heavy * Daily.push()).limit_length(30.0 * minf(Daily.push(), 2.0))
	if el & Mods.WET: wet = 6.0; burn = 0.0; oil = 0.0
	if el & Mods.OIL: oil = 7.0
	if el & Mods.FIRE:
		var mult := 1.0
		if oil > 0.0: mult = 3.0; oil = 0.0
		if wet > 0.0: wet = 0.0
		else: burn = 3.5; burn_by = from; burn_dps = maxf(burn_dps, dmg * 0.22 * mult + 2.0 * sqrt(tough))
		chill = 0.0; frz = 0.0
	if el & Mods.TOX: tox = 5.0; tox_by = from; tox_dps += dmg * 0.09 + 0.8 * sqrt(tough)
	if el & Mods.ICE:
		chill += (0.22 + dmg / maxhp * 1.5) * (2.0 if wet > 0.0 else 1.0) * (0.12 if boss else (0.5 if elite >= 0 else 1.0))
		if chill >= 1.0: chill = 0.0; frz = 0.8 if boss else 2.2; wind = 0.0
	if el & Mods.ZAP and not boss: stun = maxf(stun, 0.18 if wet <= 0.0 else 0.5)
	if target == null:
		var attacker := Game.peer_node(from)
		if attacker and not Gags.I.hidden(from) and (boss or not Enemies.I.sheltered(attacker.global_position)): target = attacker
	if hp <= 0.0: Enemies.I.kill(self, from)

const STAGGER := 0.34          # seconds
func stagger() -> void:
	## A hit up close breaks off whatever it was about to do. The big ones shrug off the next few, and a boss does not care.
	if boss or dead or is_dummy(): return
	if elite >= 0 or def.ai == "tank":
		if poise_t > 0.0: return
		poise_t = 1.6
	stun = maxf(stun, STAGGER); idle_t = maxf(idle_t, 0.4); wind = 0.0; winding = false; plan = ""; pounce = false; dash_w = 0.0; dash_go = 0.0; cue.clear()

func freeze() -> void: if not boss and not dead: chill = 0.0; frz = 2.2; wind = 0.0; burn = 0.0

## What a hit can leave on a monster, and the most of it anybody can ask for: seconds, except for drop (damage when it lands) and
## bleed (damage per metre). Bosses only bleed. The host decides, and nobody can be kept in the same state for good, see WEARY.
const WOES := {"stun": 2.0, "quiet": 5.0, "aloft": 3.0, "drop": 1e200, "asleep": 6.0, "scared": 4.0, "lost": 5.0, "rooted": 5.0, "yank": 1.0, "small": 10.0, "bleed": 1e200}
const WEARY := 2.2             # times as long as it lasted, before the same thing works again
const BLEED := 6.0             # seconds
const LIFT := 2.4              # metres up
var quiet_t := 0.0; var aloft_t := 0.0; var drop := 0.0; var drop_by := 0; var falls := false; var sleep_t := 0.0; var scared_t := 0.0; var scarer: Node3D = null; var lost_t := 0.0; var root_t := 0.0; var small_t := 0.0
var yank_t := 0.0; var yanker: Node3D = null; var bleed_t := 0.0; var bleed_d := 0.0; var bleed_by := 0; var trod := Vector3.ZERO; var weary := {}

func afflict(d: Dictionary, from: int) -> void:
	## On the host, along with the damage of a hit. What it is made of comes from somebody else's machine.
	if dead: return
	var k := 0.6 if elite >= 0 else 1.0; var t := Fx.I.now; var who := Game.peer_node(from)
	for w in d:
		if not WOES.has(w) or not (d[w] is float or d[w] is int) or not is_finite(d[w]) or d[w] <= 0.0 or boss and w != "bleed": continue
		var v: float = minf(d[w], WOES[w])
		if w == "bleed": bleed_d = maxf(bleed_d if bleed_t > 0.0 else 0.0, v); bleed_t = BLEED; bleed_by = from; trod = position; continue
		if w == "small": small_t = maxf(small_t, v); continue
		if w == "drop": drop = maxf(drop, v) if aloft_t > 0.0 or t >= weary.get("aloft", -9.0) else drop; drop_by = from; continue
		if t < weary.get(w, -9.0): continue
		v *= k; weary[w] = t + v * WEARY
		match w:
			"stun": stun = maxf(stun, v); _hush()
			"quiet": quiet_t = v; _hush()
			"aloft": aloft_t = v; falls = false; _hush()
			"asleep": sleep_t = v; _hush()
			"scared": scared_t = v; scarer = who
			"lost": lost_t = v; target = null
			"rooted": root_t = v; pounce = false; dash_w = 0.0; dash_go = 0.0
			"yank": yank_t = 0.7; yanker = who; _hush()
	if aloft_t <= 0.0 and not falls: drop = 0.0
func _hush() -> void: cue.clear(); plan = ""; winding = false; wind = 0.0; pounce = false; dash_w = 0.0; dash_go = 0.0
func bites() -> float: return dm * (0.5 if small else 1.0)

func _suffer(dt: float) -> bool:
	## Works through all of it. True: it cannot do anything else right now.
	quiet_t = maxf(quiet_t - dt, 0.0); sleep_t = maxf(sleep_t - dt, 0.0); scared_t = maxf(scared_t - dt, 0.0); lost_t = maxf(lost_t - dt, 0.0); root_t = maxf(root_t - dt, 0.0); small_t = maxf(small_t - dt, 0.0); bleed_t = maxf(bleed_t - dt, 0.0)
	asleep = sleep_t > 0.0; aloft = aloft_t > 0.0 or falls; rooted = root_t > 0.0; small = small_t > 0.0; quiet = quiet_t > 0.0; lost = lost_t > 0.0 or scared_t > 0.0
	_bleed(dt)
	if aloft_t > 0.0 or falls: _hang(dt); return true
	if yank_t > 0.0:
		yank_t -= dt; if not is_instance_valid(yanker): yank_t = 0.0; return false
		var o: Vector3 = yanker.global_position - position; var gap := o.length() - rad - 1.8; if gap <= 0.2: yank_t = 0.0; return false
		position += o.normalized() * minf(gap, 48.0 * dt); position.y = maxf(position.y, World.I.height(position.x, position.z, position.y + 1.0)); vel = Vector3.ZERO; kbv = Vector3.ZERO; grounded = false; return true
	if asleep: _physics(Vector3.ZERO, dt); return true
	if scared_t > 0.0 and is_instance_valid(scarer) and not is_dummy():
		_hush(); var o: Vector3 = position - scarer.global_position; o.y = 0.0; o = o.normalized() * def.get("sp", 3.0) * 1.25; if o.length() > 0.1: yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 9.0))
		_physics(o, dt); return true
	if lost_t > 0.0 and not is_dummy(): _roam(dt); return true
	if quiet: _hush(); idle_t = maxf(idle_t, 0.25); trick_t = maxf(trick_t, 0.25); dash_t = maxf(dash_t, 0.25)
	return false

func _bleed(dt: float) -> void:
	if bleed_t <= 0.0: return
	var o := position - trod; o.y = 0.0; trod = position; if o.length() > 0.01: _drain(bleed_d * minf(o.length(), 16.0 * dt), bleed_by, 0)

func _hang(dt: float) -> void:
	## Up it goes, hangs there, and comes down hard.
	var g: float = World.I.height(position.x, position.z, position.y) if not flying else home_y
	if aloft_t > 0.0:
		if grounded or home_y == INF: home_y = position.y
		aloft_t -= dt; grounded = false; vel = Vector3.ZERO; position.y = lerpf(position.y, (g if not flying else home_y) + LIFT, 1.0 - exp(-dt * 5.0)); position += Vector3(kbv.x, 0.0, kbv.z) * dt * 0.4; kbv *= exp(-dt * 5.0)
		if aloft_t <= 0.0: falls = true; vel = Vector3.DOWN * 8.0
		return
	vel.y -= 46.0 * dt; position.y += vel.y * dt
	if position.y > g: return
	position.y = g; falls = false; grounded = not flying; vel = Vector3.ZERO; home_y = INF
	if drop > 0.0: var d := drop; drop = 0.0; _drain(d, drop_by, 0); provoked = true; Net.cast_all("thump", [eid])
var home_y := INF

const HEX := 3.0               # seconds
var hex_t := 0.0; var stray := Vector3.ZERO; var stray_t := 0.0
func hex() -> void: if not boss and not dead: hex_t = HEX
func _roam(dt: float) -> void:
	## It has forgotten what it was about to do, and potters around.
	cue.clear(); plan = ""; winding = false; wind = 0.0; pounce = false; dash_w = 0.0; dash_go = 0.0; stray_t -= dt
	if stray_t <= 0.0: stray_t = randf_range(0.5, 1.1); stray = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * (minf(def.sp, 2.6) if randf() < 0.75 else 0.0)
	if stray != Vector3.ZERO: yaw = lerp_angle(yaw, atan2(-stray.x, -stray.z), 1.0 - exp(-dt * 7.0))
	_physics(stray, dt)

## What they turn into: nothing with a temper. The same one on every screen.
const BEASTS := {"walk": ["goose", "penguin", "rat", "mole", "crab"], "fly": ["canary", "owl", "gull"], "swim": ["koi"]}
var beast: Rig = null          # the animal, while it is one. It stands in for the rig, so it is hit, bent and falls like any other
var _own: Rig = null
func own_rig() -> Rig: return _own if _own != null else rig
func _shape() -> void:
	## Into the animal, or back.
	Fx.shell(center(), maxf(rad, half) * 2.2, Color("ff8af0"), 0.35); Fx.smoke(center(), Color("ffd0f8"), 7, maxf(rad, half) * 0.9); Sfx.at("blink", center(), -8.0, 1.3)
	if hexed:
		var l: Array = BEASTS.walk if not flying else (BEASTS.swim if Geo.where(position) == 3 else BEASTS.fly); var kind: String = l[eid % l.size()]
		if kind == type: kind = l[(eid + 1) % l.size()]      # a goose that turns into a goose would be no hex. The only fish has to live with it
		var r: Array = EnemyDB.E[kind].rig; _own = rig; beast = Rig.new().build(r[0], Color(r[1]), Color(r[2]), Color(r[3]), rig.glow); beast.k = rig.bulk() / maxf(beast.bulk(), 0.1); beast.scale = Vector3.ONE * beast.k * (0.5 if _shrunk else 1.0)
		beast.position = rig.position; rig.visible = false; rig = beast; add_child(beast)
	else: _own.position = rig.position; rig.queue_free(); rig = _own; _own = null; beast = null
	size0 = Vector3.ZERO; fx_key = -1; spring_contrast = false; rig.mat.set_shader_parameter("spring_contrast", false)

func _smoulder(dt: float) -> void:
	## Fire and poison keep working for whoever applied them last.
	dot_t += dt; if dot_t >= 1.0: dot_t = 0.0; _tell_dots()
	if burn > 0.0: _drain(burn_dps * dt, burn_by, 1)
	else: burn_dps = 0.0
	if tox > 0.0: _drain(tox_dps * dt, tox_by, 8); tox_dps *= exp(-dt / 5.0)      # every dose adds up and wears off, so there is no limit to it, and no snowball either
	else: tox_dps = 0.0

var dot_t := 0.0; var dots := {}      # who -> [damage since they were last told, its element]
func _tell_dots() -> void:
	for by in dots: if dots[by][0] >= 1.0: Net.send_to(by, "edot", [eid, dots[by][0], dots[by][1]])
	dots.clear()

func _drain(d: float, by: int, el: int) -> void:
	var was := hp; hp = _left(hp - d); _count(was, by); if by != 0 and not sealed(): var q: Array = dots.get_or_add(by, [0.0, 0]); q[0] += d; q[1] |= el
	if by != 0 and hp < was: credit[by] = credit.get(by, 0.0) + d      # fire without an owner never takes the kill

func _count(was: float, by: int) -> void:
	## What it really lost, for the numbers of whoever did it: not what a blow had left over, nor what a seal kept out.
	if by > 0 and hp < was: last_hit[by] = World.I.gt
	elif by <= Mates.PID and hp < was: mate_hit = World.I.gt
	if by > 0 and not is_dummy() and not Game.practice: Enemies.I.dealt[by] = Enemies.I.dealt.get(by, 0.0) + maxf(was - maxf(hp, 0.0), 0.0)
	if boss and by > 0 and hp < was: shares.get_or_add(by, [0.0, 0.0])[0] += was - maxf(hp, 0.0)
func _clock(dt: float) -> void: for by in shares: shares[by][1] += dt

func top_hand() -> int: return credit.keys().reduce(func(a, b): return a if credit[a] >= credit[b] else b) if not credit.is_empty() else 0

func _soak(wx: Dictionary, dt: float) -> void:
	## The weather does not care how big you are.
	if wx.has("wet") or Geo.where(position) == 3: wet = maxf(wet, 0.6); burn = maxf(burn - dt, 0.0)
	elif wx.has("dry"): wet = 0.0; if burn > 0.0: burn += dt * 0.5

func host_tick(dt: float) -> void:
	# Stop even a queued volley before its next callback, without waiting for a retarget.
	if not boss and is_instance_valid(target) and Enemies.I.sheltered(target.global_position):
		_drop_target()
		provoked = false
		vel.x = 0.0; vel.z = 0.0
	burn = maxf(burn - dt, 0.0); tox = maxf(tox - dt, 0.0); wet = maxf(wet - dt, 0.0); oil = maxf(oil - dt, 0.0); frz = maxf(frz - dt, 0.0); stun = maxf(stun - dt, 0.0); hex_t = maxf(hex_t - dt, 0.0); poise_t = maxf(poise_t - dt, 0.0)
	chill = maxf(chill - dt * 0.12, 0.0); var wx := Weather.I.at(position)
	_soak(wx, dt)
	_smoulder(dt)
	if is_dummy(): hp = maxf(hp, 1.0)
	st = (1 if burn > 0 else 0) | (2 if chill > 0.05 else 0) | (8 if tox > 0 else 0) | (16 if wet > 0 else 0) | (32 if oil > 0 else 0)
	frozen = frz > 0.0; hexed = hex_t > 0.0
	hpf = clampf(hp / maxhp, 0, 1)
	if hp <= 0.0: Enemies.I.kill(self, top_hand()); return      # burnt or poisoned: whoever did the most
	var slow: float = Combat.I.slow_at(global_position, boss) * (1.0 - chill * 0.55) * wx.get("rate", 1.0)
	if frozen: cue.clear(); plan = ""      # ice breaks off what it was doing
	if _suffer(dt): winding = false; return
	if frozen or stun > 0.0: _physics(Vector3.ZERO, dt); winding = false; return
	if hexed: _roam(dt * slow); return
	if not cue.is_empty(): _go_on(dt * slow)
	if def.has("ward"): _ward(dt)
	if Floors.on("late"): fought = fought + dt if target != null else 0.0; slow *= overtime(fought)
	power.tick(dt * slow)
	think(dt * slow)

func later(s: float, f: Callable) -> void:
	if s <= 0.0: f.call()
	else: cue.append([s, f])
func _go_on(dt: float) -> void:
	var i := 0
	while i < cue.size():
		cue[i][0] -= dt
		if cue[i][0] > 0.0: i += 1; continue
		var f: Callable = cue[i][1]; cue.remove_at(i); f.call()
func mark(q: Vector3, r: float, d: float, dmg: float) -> void: Net.cast_all("tele", [eid, q, r, d, dmg, ammo[1]])

var fought := 0.0               # seconds since it found somebody to fight
static func overtime(t: float) -> float: return 1.0 + 0.9 * (1.0 - exp(-maxf(t - 6.0, 0.0) / 12.0))

func _drop_target() -> void:
	target = null; winding = false; wind = 0.0; pounce = false; cue.clear(); plan = ""

func think(dt: float) -> void:
	if def.ai == "none": return
	if runs.is_finite(): _bolt(dt); return
	ai_t -= dt
	if ai_t <= 0.0:
		ai_t = 0.35 + randf() * 0.2
		_retarget()
		if randf() < 0.22: strafe = -strafe
	if not is_instance_valid(target) or target.down:
		_drop_target()
		var back := home - position; homeward = homeward and back.length() > 6.0
		if homeward: yaw = lerp_angle(yaw, atan2(-back.x, -back.z), 1.0 - exp(-dt * 7.0))
		_physics(back.limit_length(1.0) * def.sp * (0.8 if homeward else 0.3) if back.length() > 6.0 else Vector3.ZERO, dt); return
	var to: Vector3 = target.center() - center()
	var flat := Vector3(to.x, 0, to.z); var dist := flat.length()
	var dir := flat / maxf(dist, 0.01)
	var want := Vector3.ZERO
	var lo: float = def.rng[0]; var hi: float = def.rng[1]
	if def.has("ambush") and not woken:
		if dist < def.ambush: woken = true; Sfx.at("roar", position, -6.0)
		_physics(Vector3.ZERO, dt); return
	if def.has("dash") and _charge(dt, to, dist): return
	if def.has("blink"): _blink(dt, dist)
	if def.has("shy"):
		watched = Game.crew().any(func(p): return not p.down and _looks(p))
		if watched and wind <= 0.0: winding = false; _physics(Vector3.ZERO, dt); return
	if wind > 0.0:
		wind -= dt; winding = true
		aim_dir = aim_dir.slerp(_lead(to), clampf(dt * 5.0, 0, 1)) if aim_dir.dot(to.normalized()) > -0.95 else to.normalized()
		yaw = lerp_angle(yaw, atan2(-aim_dir.x, -aim_dir.z), clampf(dt * 12.0, 0, 1))
		if def.ai == "bomb": want = dir * def.sp * 0.8
		if wind <= 0.0:
			winding = false
			if target is Goals.Relic: Goals.I.harm(target, self)
			if plan != "": idle_t = maxf(idle_t, 0.35); Tricks.play(self, plan); last_trick = plan; plan = ""
			else: _fire(dist)
		_physics(want, dt); return
	winding = false
	if pounce:
		pounce_t -= dt; aim_dir = to.normalized(); yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), clampf(dt * 12.0, 0, 1))
		if grounded or pounce_t <= 0.0 or to.length() < rad + 1.7: _fire(dist)
		_physics(Vector3.ZERO, dt); return
	match def.ai:
		"strafe":
			var side := dir.cross(Vector3.UP) * strafe
			if dist > hi: want = dir
			elif dist < lo: want = -dir * 0.8 + side * 0.5
			else: want = side * 0.75 + dir * 0.15
			want *= def.sp
		"leap", "bomb": want = dir * def.sp + dir.cross(Vector3.UP) * strafe * (1.6 if dist > 7.0 else 0.0)
		"tank": want = dir * def.sp if dist > maxf(lo, 3.0) else Vector3.ZERO
		"fly":
			var alt: float = target.global_position.y + def.alt + sin(Fx.I.now * 1.3 + eid) * 1.4
			var side := dir.cross(Vector3.UP) * strafe
			want = (dir if dist > hi * 0.7 else (-dir if dist < maxf(lo, 5.0) else side)) * def.sp
			want.y = clampf((alt - position.y) * 1.6, -def.sp, def.sp)
	yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), clampf(dt * 7.0, 0, 1))
	idle_t -= dt; trick_t -= dt; dodge_t -= dt
	if dodge_t <= 0.0 and "dodge" in tricks and grounded and dist < 30.0 and _looks(target):      # not where you aimed any more
		dodge_t = lerpf(3.4, 1.6, minf(edge, 1.0)) * randf_range(0.8, 1.3); strafe = -strafe; kbv += dir.cross(Vector3.UP) * strafe * 17.0
	if trick_t <= 0.0 and not tricks.is_empty() and dist < Tricks.FAR and Tricks.ready(self) and _sees():
		plan = Tricks.choose(self); trick_t = Tricks.pause(self)
		if plan != "": wind = maxf(def.get("wind", 0.4), 0.6); aim_dir = to.normalized(); lead_skill = randf_range(0.6, 1.0); Net.cast_all("wind", [eid, wind])
	elif power.ready() and Combat.I.foes < Combat.FOES and idle_t <= 0.0 and dist <= hi and dist >= 0.0 and _sees():
		wind = def.get("wind", 0.4); aim_dir = to.normalized(); lead_skill = randf_range(0.45 + 0.25 * minf(edge, 1.0), 1.05); plan = ""
		Net.cast_all("wind", [eid, wind])
	_physics(want, dt)

const RUN_R := 30.0           # how far from the middle
func _bolt(dt: float) -> void:
	## Always to the place that is furthest from everybody, and never through them. It has no time to fight.
	run_t -= dt; winding = false; var pl := Game.crew().filter(func(p): return not p.down)
	if run_t <= 0.0 or run_to.distance_to(Vector3(position.x, run_to.y, position.z)) < 2.5:
		run_t = 2.2; var best := -INF; var r := minf(RUN_R, Waves.I.s.r * 0.85) if Waves.I.on() else RUN_R
		for i in 14:
			var a := randf() * TAU; var q := runs + Vector3(cos(a), 0, sin(a)) * r * sqrt(randf_range(0.1, 1.0)); q.y = World.I.height(q.x, q.z, runs.y)
			if not Waves._free(q) or absf(q.y - runs.y) > 14.0 or q.distance_to(position) < 6.0: continue
			var v := 40.0; for p in pl: v = minf(v, minf(q.distance_to(p.global_position), Geometry3D.get_closest_point_to_segment(p.global_position, position, q).distance_to(p.global_position) * 2.0))
			if v > best: best = v; run_to = q
	var o := run_to - position if run_to.is_finite() else Vector3.ZERO; o.y = 0.0; var u := o.normalized()
	if u != Vector3.ZERO: yaw = lerp_angle(yaw, atan2(-u.x, -u.z), 1.0 - exp(-dt * 9.0)); aim_dir = u
	_physics(u * clampf(def.sp * 1.2, 5.5, 7.5), dt)      # you walk 8

func _looks(p: Node3D) -> bool:
	if p is Goals.Relic or p is Gags.Bait: return false      # a machine and a rubber duck face nowhere
	var a: float = p.yaw if "yaw" in p else p.rig.rotation.y
	var o: Vector3 = center() - p.center(); return o.length() < 60.0 and Vector3(o.x, 0, o.z).normalized().dot(Vector3(-sin(a), 0, -cos(a))) > 0.62

func ram_w() -> float: return HoaCollision.MOW_HALF_WIDTH if hoa_hit else rad + 1.0      # what the red lane shows is what hits

func _charge(dt: float, to: Vector3, dist: float) -> bool:
	## Lines up in a red lane, then runs down it. True while it is busy with that.
	if dash_w > 0.0:
		dash_w -= dt; winding = true; yaw = lerp_angle(yaw, atan2(-dash_dir.x, -dash_dir.z), clampf(dt * 14.0, 0, 1))
		if dash_w <= 0.0: dash_go = 0.62; dash_hit.clear(); winding = false
		_physics(Vector3.ZERO, dt); return true
	if dash_go > 0.0:
		dash_go -= dt; vel = dash_dir * 27.0 + (Vector3.ZERO if flying else Vector3(0, vel.y, 0)); _physics(dash_dir * 27.0, dt)
		for p in Game.crew():
			if p.down or dash_hit.has(p.pid) or p.center().distance_to(center()) > ram_w(): continue
			dash_hit[p.pid] = true; Net.send_to(p.pid, "bump", [15.0 * bites(), dash_dir * 12.0 + Vector3.UP * 6.0, eid])
		if dash_go <= 0.0: idle_t = 0.5; vel *= 0.25
		return true
	dash_t -= dt
	if dash_t > 0.0 or wind > 0.0 or rooted or not grounded and not flying or dist < 4.0 or dist > 19.0 or not _sees(): return false
	if target is Goals.Relic: Goals.I.harm(target, self)
	dash_t = def.dash * randf_range(0.8, 1.3); dash_w = 0.7; dash_dir = to.normalized() if flying else Vector3(to.x, 0, to.z).normalized()
	Net.cast_all("wind", [eid, 0.7]); var up := flying and Geo.where(position) > 0; Net.cast_all("line", [eid, center() if up else Vector3(position.x, World.I.height(position.x, position.z, position.y) + 0.1, position.z), dash_dir if up else Vector3(to.x, 0, to.z).normalized(), 17.0, ram_w() if not up else rad * 1.1, 0.7, 0.0, 0])
	return true

func _blink(dt: float, dist: float) -> void:
	blink_t -= dt
	if blink_t > 0.0 or wind > 0.0 or rooted or dist > 45.0 or not Geo.together(position, target.global_position): return      # nobody blinks through the ground
	blink_t = def.blink * randf_range(0.7, 1.3)
	for i in 8:
		var a := randf() * TAU; var q: Vector3 = target.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(maxf(def.rng[0], 5.0), def.rng[1] * 0.8); q.y = World.I.height(q.x, q.z, q.y)
		if World.I.sea(q.x, q.z, target.global_position.y, 0.5) or World.I.blocked(q.x, q.z, q.y) or World.I.solid(q.x, q.z, q.y) or Enemies.I.in_town(q) or Enemies.I.sheltered(q) or absf(q.y - target.global_position.y) > 12.0 or Geo.where(q) != Geo.where(position): continue
		if flying: q.y = World.I.float_y(q.x, q.z, q.y) + def.alt
		Net.cast_all("eblink", [eid, q]); return

func blinked(q: Vector3) -> void:
	var c := center(); Fx.shell(c, rad * 2.2, rig.glow, 0.3); position = q; net_pos = q; last_pos = q; vel = Vector3.ZERO; Fx.shell(center(), rad * 2.6, rig.glow, 0.35); Fx.beam(c, center(), rig.glow, 0.25, 0.2); Sfx.at("blink", q, -8.0)

func _ward(dt: float) -> void:
	ward_t -= dt
	if ward_t > 0.0: return
	ward_t = 0.8; var best: Enemy = null
	for o: Enemy in Enemies.I.units: if o != self and not o.boss and not o.dead and o.hpf < 0.97 and not o.def.has("ward") and o.position.distance_to(position) < def.ward and (best == null or o.hpf < best.hpf): best = o
	if best: best.hp = minf(best.hp + best.maxhp * 0.07, best.maxhp); Net.cast_all("emend", [eid, best.eid])

func _lead(to: Vector3) -> Vector3:
	var v: Vector3 = target.velocity if "velocity" in target else Vector3.ZERO
	v.y *= 0.3
	return (to + v * clampf(to.length() / shot_speed, 0.0, 0.9) * lead_skill).normalized()

func _sees() -> bool:
	var a := center() + Vector3.UP * 0.4; var b: Vector3 = target.center()
	return Combat.I._ray(a, b + (a - b).limit_length(1.5) if target is Goals.Relic else b, 1).is_empty()      # a machine does not hide itself

const LEAD := 0.4             # whoever leads the team seems this much closer
func _retarget() -> void:
	var far: float = 1e6 if Floors.endless() else (62.0 if target == null else 85.0) * (Weather.I.at(position).get("see", 1.0) if not boss else 1.0); var best := far; var b: Node3D = null; var brat := Emote.dared(self)
	for p in Sigs.I.prey():
		if p.down or not boss and (p.pid >= 0 or p.pid <= Mates.PID) and Gags.I.hidden(p.pid): continue
		var d: float = p.global_position.distance_to(global_position) * (0.75 if p == target else 1.0); if d >= far: continue
		if p is Gags.Bait:
			if boss or d > 18.0: continue
			d *= 0.05
		if p is Goals.Relic:
			if boss or World.I.gt - last_hit.values().reduce(func(a, b): return maxf(a, b), -99.0) < Goals.SULK: continue
			d *= 0.3
		if not boss and Enemies.I.sheltered(p.global_position): continue
		if p.pid != brat and _lets_go(p): continue
		if tame() and Enemies.I.in_town(p.global_position): continue
		if Game.has_perk(p.pid, "lead"): d *= LEAD if not p is Mate else Mates.LEAD
		if p.pid == brat: d *= 0.05
		if d < best: best = d; b = p
	target = b; if b == null: provoked = false
	homeward = b == null and post.is_finite() and (homeward or position.distance_to(home) > 12.0)

const LEASH := 75.0           # metres from its camp: whoever gets further away than that has got away
const NEAR_CAMP := 45.0       # and has to come this close again before those who turned round care, so that nobody dithers at the edge
const GRUDGE := 5.0           # seconds a hit keeps it going all the same, or camps could be shot empty from out there
func _lets_go(p: Node3D) -> bool:
	if not post.is_finite() or World.I.gt - (last_hit.get(p.pid, -99.0) if not p is Mate else mate_hit) < GRUDGE: return false
	return p.global_position.distance_to(post) > (NEAR_CAMP if homeward else LEASH)

func tame() -> bool:
	## Stays out of towns, and leaves whoever is in one alone. Not when somebody hit it first, or asked for the fight.
	return not (provoked or boss or Game.practice or Floors.endless() or Game.poi.called(eid))
func _off_limits(p: Vector3) -> bool:
	# Whoever is in there already may walk out.
	if not boss and Enemies.I.sheltered(p) and not Enemies.I.sheltered(position): return true
	return tame() and Enemies.I.in_town(p) and not Enemies.I.in_town(position)

func _fire(dist: float) -> void:
	idle_t = randf_range(0.1, 0.5) * lerpf(1.0, 0.5, rush)
	if def.ai == "leap" and not pounce and "claw" in deck:
		var d := aim_dir; d.y = 0
		vel = d.normalized() * minf(6.0 + dist * 1.9, 17.0) + Vector3.UP * clampf(5.0 + maxf(target.global_position.y - position.y, 0.0) * 1.5, 5.0, 15.0); grounded = false
		pounce = true; pounce_t = 1.4; return      # the claws come out on contact, not on take-off
	elif def.ai == "leap" and not pounce:
		var d := aim_dir; d.y = 0
		vel = d.normalized() * minf(6.0 + dist * 1.9, 17.0) + Vector3.UP * 5.0; grounded = false
	pounce = false
	var tree := power.cast(); power.wait_cast = minf(power.wait_cast, power.pot.delay + 0.15); power.wait_rech = minf(power.wait_rech, power.pot.delay + power.pot.rech + 0.3)      # what it has built never costs it its rhythm
	if tree.is_empty(): return
	var dir := aim_dir
	if _arc(tree): dir = _lob(tree)
	var k := Floors.hit(Boss.peak(tree)); Net.cast_all("ecast", [eid, tree, muzzle(), dir, randi()] + ([k, true] if k != 1.0 else []))
	if def.ai == "bomb": hp = 0.0; Enemies.I.kill(self, 0)

func _arc(tree: Array) -> bool:
	if tree[1].is_empty(): return false
	var d := Mods.at(tree[1][0][0])
	return d.g + Power.mods_of(tree, tree[1][0]).get("grav", 0.0) > 0.4 and d.kind != "roll"

func _lob(tree: Array) -> Vector3:
	## Ballistic launch direction for gravity-bound shots, from the very numbers Combat will fly them with.
	var d := Mods.at(tree[1][0][0]); var m := Power.mods_of(tree, tree[1][0])
	var to: Vector3 = target.center() - muzzle(); var x := Vector2(to.x, to.z).length()
	var v: float = maxf(d.s * m.get("smul", 1.0) * 0.75, 1.0); var g: float = (d.g + m.get("grav", 0.0)) * 24.0 * 0.6 * Daily.grav(Weather.I.at(position).get("grav", 1.0))
	if int(m.get("fl", 0)) & Mods.F_ACCEL: v *= 1.0 + 0.8 * minf(x / v, 1.0)      # average speed on the way there
	var disc := v * v * v * v - g * (g * x * x + 2.0 * to.y * v * v)
	var ang := PI / 4 if disc < 0.0 else atan2(v * v - sqrt(disc), g * maxf(x, 0.1))
	return (Vector3(to.x, 0, to.z).normalized() * cos(ang) + Vector3.UP * sin(ang)).normalized()

func muzzle() -> Vector3: return center() + aim_dir * (rad + 0.35) + Vector3.UP * (0.25 if not flying else -0.2)

func _dry(p: Vector3) -> bool: return not Geo.deep(p.x, p.z) or World.I.height(p.x, p.z, Geo.DIVE_Y - 1.0) > -5.5      # no place for a fish
func _physics(want: Vector3, dt: float) -> void:
	kbv = kbv.lerp(Vector3.ZERO, 1.0 - exp(-dt * 5.0))
	if rooted: want = Vector3.ZERO; kbv = Vector3.ZERO; vel.x = 0.0; vel.z = 0.0
	if flying:
		vel = vel.lerp(want, 1.0 - exp(-dt * 2.6))
		if frozen: vel.y -= 20.0 * dt
		var was := position; var to := was + (vel + kbv) * dt
		if _off_limits(to): vel.x = 0.0; vel.z = 0.0; to = Vector3(was.x, to.y, was.z)
		position = to
		var r := Geo.where(was); if r == 0 and Geo.deep(was.x, was.z) and Geo.where(home) == 3: r = 3
		# the hidden places have walls and a ceiling, and whoever lives there stays there
		if r == 1: position.y = maxf(position.y, Geo.SKY_Y + 4.0)
		elif r == 3:
			if _dry(position):
				position.x = was.x; position.z = was.z
				if _dry(was): var c: Vector2 = Geo.REALMS[3].c; position = position.move_toward(Vector3(c.x, position.y, c.y), 4.0 * dt)
			position.y = minf(position.y, Geo.DIVE_Y - 0.7)
		elif r > 1 and Geo.pit(was.x, was.z) > Geo.PIT:
			position.y = minf(position.y, World.I.roof(position.x, position.z, was.y) - 1.2)
			if r == 2 and World.I.blocked(position.x, position.z, position.y) and not World.I.blocked(was.x, was.z, was.y): position.x = was.x; position.z = was.z
		position.y = maxf(position.y, World.I.float_y(position.x, position.z, position.y) + 1.4)
		if World.I.blocked(position.x, position.z, position.y) and position.y < World.I.height(position.x, position.z, position.y) + 12.0: position.y += 9.0 * dt
		return
	if grounded and not boss: _dig_out(dt)
	if grounded:
		var h := Vector3(vel.x, 0, vel.z).lerp(Vector3(want.x, 0, want.z), 1.0 - exp(-dt * 9.0)); vel = Vector3(h.x, 0, h.z)
	else: vel.y -= 26.0 * dt * Daily.grav(Weather.I.at(position).get("grav", 1.0))
	if Daily.on("hop") and grounded and not boss and wind <= 0.0 and Vector2(want.x, want.z).length() > 1.0: vel.y = 7.5; grounded = false; Sfx.at("bounce", position, -20.0, 1.5)
	if kbv.y > 5.0 and grounded and not boss: vel.y = kbv.y * 0.8; grounded = false
	var step := Vector3(vel.x + kbv.x, 0, vel.z + kbv.z)
	sep_t -= 1
	if sep_t <= 0:                 # soft separation, a few times a second is plenty
		sep_t = 6; sep = Vector3.ZERO
		var me := position
		for o: Enemy in Enemies.I.units:
			if absf(o.position.x - me.x) > 3.0 or o == self or o.flying: continue
			var d := me - o.position; d.y = 0
			var l := d.length_squared(); var rr := rad + o.rad
			if l < rr * rr and l > 0.0001: sep += d / sqrt(l) * 3.5
	step += sep
	step *= dt
	var np := position + step
	if _bad(np):
		var ok := false
		for a in [0.8, -0.8, 1.6, -1.6]:
			var q := position + step.rotated(Vector3.UP, a * strafe)
			if not _bad(q): np = q; ok = true; break
		if not ok: np = position if not _bad(position) else np
	var gy := World.I.height(np.x, np.z, np.y)
	if boss or World.I.biome(np.x, np.z, np.y) == Geo.B.CITY: gy += 0.12
	if grounded: position = Vector3(np.x, gy if absf(gy - position.y) < 3.0 else lerpf(position.y, gy, 0.3), np.z)
	else:
		position = Vector3(np.x, position.y + vel.y * dt, np.z)
		if position.y <= gy: position.y = gy; grounded = true; vel.y = 0

const BURIED := 0.5            # seconds
var buried := 0.0
func _dig_out(dt: float) -> void:
	## Whatever put it into a rock, a pull or a fall or where it began: nobody can hit it in there, and some cannot walk. So it comes out at the nearest place.
	buried = buried + dt if World.I.solid(position.x, position.z, position.y) else 0.0
	if buried < BURIED: return
	buried = 0.0; var wet := World.I.sea(position.x, position.z, position.y)
	for r in range(1, 25):
		for i in 8 + 2 * r:
			var a := (i + 0.5 * (r % 2)) * TAU / (8 + 2 * r); var q := (position + Vector3(cos(a), 0, sin(a)) * r).floor() + Vector3(0.5, 0, 0.5); q.y = World.I.height(q.x, q.z, q.y)
			if World.I.solid(q.x, q.z, q.y) or World.I.blocked(q.x, q.z, q.y) or World.I.sea(q.x, q.z, q.y) and not wet or _off_limits(q) or absf(q.y - position.y) > 4.0 + r or Geo.where(q) != Geo.where(position): continue
			if Waves.I.on() and Waves._flat(q).distance_to(Waves._flat(Waves.I.s.c)) > Waves.I.s.r - 1.5: continue
			position = q; vel = Vector3.ZERO; kbv = Vector3.ZERO; return

func _bad(p: Vector3) -> bool:
	return World.I.blocked(p.x, p.z, p.y) or not flying and World.I.solid(p.x, p.z, p.y) or World.I.sea(p.x, p.z, p.y) and not World.I.sea(position.x, position.z, position.y) or _off_limits(p) or not boss and not Gags.I.walls.is_empty() and Gags.I.walled(position, p)

func rig_wind(t: float) -> void:
	winding = true
	Sfx.at("wind", center(), -16.0); Daily.attacks(self)
	if not Net.is_host: get_tree().create_timer(t + 0.1).timeout.connect(func(): if is_instance_valid(self): winding = false)

func rig_fire() -> void: rig.atk = 1.0
