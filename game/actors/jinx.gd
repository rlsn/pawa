class_name Jinx
extends Node3D
## What a boss sends out or leaves lying about that does not hurt and is worth avoiding all the same, see Curse. The host says where they begin, everybody
## lets them fly and judges what gets hold of themselves. What flies can be shot down or batted away, a dash goes through all of it.

## boss: what it uses, and from its second phase on also the other: [kind, how it comes]. orb: a few that come after you. ring: all around it, straight
## ahead. trap: on the ground, gone once somebody has stepped in it. pool: a big one on the ground that stays.
static var OF := {
	"hoa": [["root", "trap"], ["mute", "orb"]], "hermit": [["dizzy", "ring"], ["cling", "trap"]], "oldgrowth": [["root", "trap"], ["wilt", "orb"]], "headhunter": [["mute", "orb"], ["lag", "pool"]],
	"gridlock": [["heavy", "trap"], ["dizzy", "ring"]], "innerpeace": [["mute", "ring"], ["dizzy", "orb"]], "meltdown": [["wilt", "pool"], ["blind", "orb"]], "abszero": [["root", "ring"], ["blind", "orb"]],
	"burnrate": [["lag", "orb"], ["wilt", "pool"]], "bluescreen": [["dizzy", "orb"], ["lag", "pool"]], "algorithm": [["hex", "orb"], ["dizzy", "ring"]], "terms": [["mute", "orb"], ["root", "trap"]],
	"legacy": [["lag", "ring"], ["dizzy", "orb"]], "deepfake": [["hex", "orb"], ["blind", "ring"]],
	"ada": [["mute", "ring"], ["lag", "pool"]], "ash": [["cling", "trap"], ["heavy", "orb"]], "bianca": [["cling", "trap"], ["lag", "pool"]], "goldie": [["lag", "orb"], ["wilt", "trap"]], "goldie_early": [["lag", "orb"], ["dizzy", "trap"]],
	"lucia": [["heavy", "orb"], ["lag", "trap"]], "margot": [["root", "trap"], ["mute", "ring"]], "mimi": [["hex", "orb"], ["blind", "ring"]], "mira": [["dizzy", "ring"], ["heavy", "orb"]], "nico": [["cling", "trap"], ["dizzy", "orb"]],
	"noor": [["mute", "pool"], ["lag", "ring"]], "odette": [["mute", "orb"], ["wilt", "pool"]], "petra": [["wilt", "trap"], ["blind", "orb"]], "roxy": [["dizzy", "orb"], ["lag", "trap"]], "sisters": [["dizzy", "ring"], ["mute", "orb"]],
	"valentina": [["hex", "ring"], ["mute", "orb"]], "vera": [["mute", "orb"], ["blind", "trap"]],
}
const WAIT := [19.0, 12.0]     # seconds from one to the next, at home and in the city
const TURN := 1.0              # how fast an orb turns after you, in radians a second
const ORB := 0.75; const TRAP := 2.3; const POOL := 5.5

var kind := "root"; var form := "orb"
var own: Boss; var vel := Vector3.ZERO; var hunts := 0
var r := ORB; var arm := 0.0; var life := 6.0; var age := 0.0; var part := 1.0
var rim: MeshInstance3D; var face: Sprite3D
static var live: Array[Jinx] = []

# ------------------------------------------------------------------ the host
static func tick(b: Boss, dt: float) -> void:
	## Between its attacks. Never during a spell card, where you need your feet, nor while it is open.
	b.jinx_t -= dt
	if b.jinx_t > 0.0 or not OF.has(b.type) or not Ploy.pace or b.shown_only or (Enemies.I.paused and not Game.practice) or b.ploy.on or b.ploy.due or b.ploy.next < 3.0 or b.open_t > 0.0 or b.seal != "" or b.winding or b.mode != "" or not is_instance_valid(b.target): return
	b.jinx_t = lerpf(WAIT[0], WAIT[1], b.heat) * (1.0 if b.phase == 1 else 0.8); var l: Array = OF[b.type]; var q: Array = l[0] if b.phase == 1 else l[randi() % l.size()]; cast(b, q[0], q[1])
static func cast(b: Boss, k: String, how: String) -> void:
	var l := []; var c := b.center(); var to := b.target.global_position; c.y = clampf(c.y, to.y + 1.0, to.y + 6.0)
	match how:
		"orb": var n := 2 + b._many(2.0); for i in n: l.append([c, b._flat(b.position).rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.7) * 6.5])
		"ring": var n := maxi(b._many(11.0), 5); var a := randf() * TAU; for i in n: l.append([c, b._dir(a + i * TAU / n) * 6.0])
		"trap": for i in 3 + b._many(4.0): l.append([b._place(i, 4.0, 12.0), Vector3.ZERO])
		"pool": l.append([b._place(0, 0.0, 0.0), Vector3.ZERO])
	b._act("jinx", [k, how, l, b.target.pid, lerpf(0.7, 1.0, b.heat)])

# ------------------------------------------------------------------ everybody
static func come(b: Boss, a: Array) -> void:
	if not Curse.K.has(a[0]): return
	for q in a[2]: var j := Jinx.new(); b.add_child(j); j._make(b, a[0], a[1], q[0], q[1], a[3], a[4])
	Sfx.at("ecast", b.position, 3.0, 0.7); Fx.shell(b.center(), b.rad * 3.0, Curse.K[a[0]][3], 0.5)
static func wipe(b: Boss = null) -> void: for j in live.duplicate(): if b == null or j.own == b: j.pop(false)
static func bat(from: Vector3, dir: Vector3, far: float, cone: float) -> void: for j in live.duplicate(): if j.vel != Vector3.ZERO and Melee._within(j.position, j.r, from, dir, far, cone): j.pop()

func _make(b: Boss, k: String, how: String, at: Vector3, v: Vector3, pid: int, k_part: float) -> void:
	own = b; kind = k; form = how; vel = v; hunts = pid if how == "orb" else 0; part = k_part; top_level = true; global_position = at; live.append(self)
	r = {"orb": ORB, "ring": ORB, "trap": TRAP, "pool": POOL}[how]; life = {"orb": 7.0, "ring": 5.0, "trap": 12.0, "pool": 12.0}[how]; arm = {"orb": 0.35, "ring": 0.35, "trap": 1.1, "pool": 1.5}[how]
	var c: Color = Curse.K[k][3]; face = Sprite3D.new(); face.texture = Icons.tex(Curse.K[k][2]); face.billboard = BaseMaterial3D.BILLBOARD_ENABLED; face.shaded = false; face.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; face.pixel_size = 0.011; add_child(face)
	if v != Vector3.ZERO:
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = ORB; s.height = ORB * 2.0; s.radial_segments = 20; s.rings = 10; m.mesh = s; var mt := ShaderMaterial.new(); mt.shader = Combat.I.ball_sh; mt.set_shader_parameter("col", Color(c, 0.9)); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	else: face.position.y = 1.5; rim = Combat.I._tele_node(at, r, c)
func _exit_tree() -> void:
	live.erase(self); if is_instance_valid(rim): rim.queue_free()
func pop(loud := true) -> void:
	if is_queued_for_deletion(): return
	live.erase(self); var c: Color = Curse.K[kind][3]; if loud: Fx.shell(global_position, r * 1.5, c, 0.3); Fx.sparks(global_position, c, 8, 7.0); Sfx.at("fizzle", global_position, -6.0, 1.3)
	queue_free()

func _process(dt: float) -> void:
	age += dt; if age > life or not is_instance_valid(own) or own.dead: pop(false); return
	var c: Color = Curse.K[kind][3]; face.scale = Vector3.ONE * (1.0 + 0.1 * sin(age * 6.0)) * minf(age * 4.0, 1.0)
	if vel != Vector3.ZERO:
		if not _fly(dt): return
	elif is_instance_valid(rim):
		rim.visible = age < life - 2.0 or fmod(age, 0.3) < 0.2; face.modulate.a = 1.0 if age > arm else 0.45; if age < arm: rim.scale = Vector3(r, 1, r) * (0.4 + 0.6 * age / arm) if rim.mesh is not SphereMesh else Vector3.ONE * r * (0.4 + 0.6 * age / arm)
		if age > arm and randf() < dt * 8.0: var a := randf() * TAU; Fx.p(global_position + Vector3(cos(a), 0.1, sin(a)) * r * sqrt(randf()), Vector3.UP * 1.6, c, 0.7, 0.2, 0.02)
	if age < arm: return
	var p: Player = Game.player; if p and Game.playing and not p.down and _in(p) and p.curse.take(kind, part) and form != "pool": pop(); return
	if form != "pool": for f in Game.puppets.values(): if not f.down and _in(f) and f.curse.on.has(kind): pop(); return
func _in(p: Node3D) -> bool:
	if vel != Vector3.ZERO: return p.center().distance_to(global_position) < r + 0.45
	return Ploy.flat(p.global_position, global_position) < r and absf(p.global_position.y - global_position.y) < (1.3 if Geo.where(global_position) != 3 else r)
func _fly(dt: float) -> bool:
	var q := global_position; var to: Node3D = Game.peer_node(hunts) if hunts != 0 else null; var high := World.I.height(q.x, q.z, q.y) + 1.0
	if is_instance_valid(to): var o: Vector3 = to.center() - q; high = to.center().y; if age > 0.5: o.y = 0.0; var a := Vector3(vel.x, 0, vel.z).signed_angle_to(o, Vector3.UP); vel = vel.rotated(Vector3.UP, clampf(a, -TURN * dt, TURN * dt))
	q += vel * dt; q.y = move_toward(q.y, maxf(high, World.I.height(q.x, q.z, q.y) + 0.6), 5.0 * dt); global_position = q
	if age > 0.6 and World.I.blocked(q.x, q.z, q.y): pop(); return false
	for s in Combat.I.projs: if s.c.team == 0 and not s.dead and s.pos.distance_squared_to(q) < 1.7: pop(); return false      # somebody shot it down
	return true
