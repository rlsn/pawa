class_name Work
extends Enemy
## Something a boss has put up for one of its set pieces, see Ploy. It belongs to the boss like the cars of THE GRIDLOCK do: it can be hit, but it is no
## monster. So nobody counts it, it drops nothing, and no wave waits for it. Everybody makes the same ones from the same message. The host alone knows how
## much is left of each and tells the others.

const SIZE := {      # how wide and how high from the middle
	"toolbox": [1.3, 1.1], "booth": [1.5, 2.2], "valve": [1.1, 1.4], "ball": [1.3, 1.3], "stone": [1.3, 1.9], "calm": [1.3, 2.3], "worry": [1.3, 2.3], "cart": [1.2, 1.1], "heater": [1.0, 1.7],
	"sad": [1.9, 1.7], "glad": [1.9, 1.7], "pad": [3.0, 0.3], "wax": [1.5, 1.2], "drive": [1.5, 2.0], "disk": [0.8, 0.8], "clam": [1.7, 1.2], "word": [2.3, 1.5], "memory": [1.1, 1.8],
}
const DEAF := ["booth", "valve", "stone", "heater", "pad", "drive", "disk", "memory"]      # shots go through these: they are there to be used
const PADS := [Color("ff4d5e"), Color("ffc93d"), Color("3fd98a"), Color("4aa8ff")]

var own: Boss
var no := 0
var kind := ""
var share := 0.0               # of the boss's own health
var fly: Array = []            # [from, to, seconds, how high]: on its way through the air
var went := 0.0                # and for how long
var back := false              # somebody has sent it back
var down := false              # broken, but it may get up again
var spent := false              # has done what it is for
var by_pid := 0                # who carries it
var gaping := true               # a clam
var age := 0.0
var rim: MeshInstance3D       # where it comes down, or the edge of a place to stand in
var lid: Node3D; var turn: Node3D

func make(b: Boss, id: int, i: int, k: String, at: Vector3, part: float) -> void:
	own = b; eid = id; no = i; kind = k; type = b.type; share = part; level = b.level; tough = b.tough; party = b.party; dm = b.dm
	rad = SIZE[k][0]; half = SIZE[k][1]; flying = k in ["ball", "clam", "wax"]; grounded = not flying
	def = {"n": b.def.n, "ai": "none", "sp": 0.0, "rng": [0, 99], "gold": 0, "rig": ["", "8a8f9c"], "split": false}
	maxhp = maxf(b.maxhp * part, 1.0); hp = maxhp; top_level = true
	rig = Rig.new(); rig.plan = "boss"; rig.mat = ShaderMaterial.new(); rig.mat.shader = load("res://shaders/actor.gdshader"); add_child(rig); _shape_up(); rig.mat.set_shader_parameter("glow_col", rig.glow)
	put(at); rig.scale = Vector3.ONE * 0.02
	if not k in DEAF: _hitbox(rad, half); able(true)
	if k in ["valve", "heater", "drive", "pad", "memory"]: rim = Combat.I._tele_node(at, {"valve": Ploy.NEAR, "heater": Ploy.WARM, "drive": Ploy.NEAR, "pad": rad, "memory": Opus.TOUCH}[k], rig.glow)
	if rim: rim.material_override.set_shader_parameter("prog", 1.0 if not k in ["valve", "memory"] else 0.0)

func put(at: Vector3) -> void: global_position = at; net_pos = at; last_pos = at
func able(yes: bool) -> void:
	## Whether shots find it.
	if kind in DEAF or Enemies.I == null: return
	if yes and not self in Enemies.I.list: Enemies.I.list.append(self); Enemies.I.by_id[eid] = self
	elif not yes: Enemies.I.list.erase(self); if Enemies.I.by_id.get(eid) == self: Enemies.I.by_id.erase(eid)
	if body: body.collision_layer = 4 if yes else 0
	if is_instance_valid(Combat.I): Combat.I.strangers()
func _exit_tree() -> void:
	dead = true; able(false); if is_instance_valid(rim): rim.queue_free()

func send(from: Vector3, to: Vector3, secs: float, high: float) -> void:
	fly = [from, to, maxf(secs, 0.05), high]; went = 0.0
	if not back: rim = Combat.I._tele_node(to, Ploy.BLAST, Color("ff3048"))
	elif is_instance_valid(rim): rim.queue_free(); rim = null

# ------------------------------------------------------------------ being hit
func title() -> String: return own.title()
func armor_at(_p: Vector3) -> float: return 0.05 if kind == "clam" and not gaping else 1.0
func sealed() -> bool: return own.seal != ""
func guard_word() -> String: return own.guard_word()
func stagger() -> void: pass
func freeze() -> void: pass
func hex() -> void: pass
func afflict(_d: Dictionary, _from: int) -> void: pass
func host_tick(_dt: float) -> void: pass
func take(dmg: float, el: int, _kb: Vector3, from: int) -> void:
	## Host only. Nothing burns here for long, so fire and poison count at once.
	if dead or down or spent or dmg <= 0.0: return
	var was := hp; hp = maxf(hp - dmg * (1.25 if el & (Mods.FIRE | Mods.TOX) else 1.0), 0.0); hpf = hp / maxhp; _count(was, from)
	if from > 0: own.credit[from] = own.credit.get(from, 0.0) + was - hp      # whoever only does this has fought as well
	own.ploy.hit(self)

# ------------------------------------------------------------------ what everybody sees
func _process(dt: float) -> void:
	age += dt; flash = move_toward(flash, 0.0, dt * 9.0); shown = 1.0 if body and not down and kind != "ball" else 0.0; Feel.straighten(self)
	if not fly.is_empty():
		went += dt; var u := minf(went / fly[2], 1.0); global_position = (fly[0] as Vector3).lerp(fly[1], u) + Vector3.UP * sin(u * PI) * float(fly[3]); rig.rotation += Vector3(3.0, 1.3, 0.0) * dt
		if is_instance_valid(rim): rim.material_override.set_shader_parameter("prog", u)
		if randf() < 0.6: Fx.p(center(), Vector3.ZERO, Color("ffe27a") if back else Color(0.3, 0.28, 0.33, 0.7), 0.5, 0.5, 0.1)
	var big := (1.0 - pow(1.0 - minf(age * 2.5, 1.0), 3.0)) * (0.55 if down else 1.0); rig.scale = Vector3.ONE * maxf(big, 0.02); size0 = Vector3.ZERO
	match kind:
		"valve": if turn: turn.rotation.z = hpf * TAU * 2.0
		"heater": if not spent and randf() < 0.3: Fx.p(center() + Fx.rv() * 0.6, Vector3(0, 2.4, 0), Color("ff9a3d"), 0.8, 0.35, 0.05, -1.0)
		"clam": if lid: lid.rotation.x = lerp_angle(lid.rotation.x, -1.1 if gaping else 0.0, 1.0 - exp(-dt * 12.0)); rig.position.y = sin(age * 1.3 + no) * 0.3
		"disk": rig.rotation.y = age * 2.0; rig.position.y = 0.3 + sin(age * 2.4) * 0.2
		"memory": rig.position.y = 0.25 + sin(age * 1.6 + no) * 0.15; rig.rotation.y = age * 0.5; if spent and randf() < 0.4: Fx.p(center() + Fx.rv() * 0.5, Vector3(0, 2.0, 0), Color("ffe2a0"), 1.0, 0.22, 0.04, -0.6)
		"sad", "glad", "word": var c := World.I.cam_pos - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-c.x, -c.z), 1.0 - exp(-dt * 8.0)); rig.position.y = 0.3 + sin(age * 1.7 + no) * 0.15
		"cart": var c := own.global_position - global_position; rig.rotation.y = atan2(-c.x, -c.z); rig.rotation.z = sin(age * 9.0) * 0.06
		"wax": rig.rotation.y = age * 0.8
	var a := Color(rig.glow, 0.35 + 0.2 * sin(age * 4.0)); if down or spent: a = Color(0.2, 0.2, 0.25, 0.5)
	elif kind == "clam": a = Color(1.0, 0.55, 0.9, 0.9) if gaping else Color(0.2, 0.25, 0.4, 0.6)
	rig.fx(flash, a, Color(0.5, 0.5, 0.55) if down or spent else Color.WHITE); Feel.bend(self, dt)

func fall(loud := true) -> void:
	## It is gone, for everybody.
	if loud: Fx.debris(center(), rig.glow, 16, 9.0); Fx.shell(center(), rad * 2.6, rig.glow, 0.35); Fx.smoke(center(), Color(0.35, 0.32, 0.36), 4, rad); Sfx.at("break", center(), -2.0)
	else: Fx.shell(center(), rad * 1.6, rig.glow, 0.3)
	dead = true; able(false); queue_free()

func say(s: String) -> void:
	## What is written on it.
	var l := Label3D.new(); l.font = Kit.font("bold"); l.text = s; l.font_size = 110; l.outline_size = 0; l.pixel_size = minf(0.0075, 3.9 / maxf(l.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 110).x, 1.0)); l.modulate = Color("3a1c2c"); l.position = Vector3(0, half, -0.26); l.rotation.y = PI; rig.add_child(l)
func _part(m: Mk, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = rig.mat; n.position = at; rig.add_child(n); return n
func _shape_up() -> void:
	## Low-poly like everything else, feet at 0. What has an alpha of 0 glows.
	var G := Color(1, 1, 1, 0); var steel := Color("9aa3b5"); var dark := Color("2b2f3d"); var m := Mk.new(); rig.glow = own.rig.glow
	match kind:
		"toolbox":
			rig.glow = Color("7dff9a"); m.box(Vector3(0, 0.75, 0), Vector3(2.4, 1.2, 1.3), Color("d8342e")); m.box(Vector3(0, 1.42, 0), Vector3(2.5, 0.24, 1.4), Color("b02822")); m.box(Vector3(0, 1.95, 0), Vector3(1.4, 0.16, 0.2), dark); for s in [-0.65, 0.65]: m.box(Vector3(s, 1.72, 0), Vector3(0.16, 0.5, 0.2), dark)
			m.box(Vector3(0, 0.8, -0.68), Vector3(0.9, 0.26, 0.06), G); m.box(Vector3(0, 0.8, -0.68), Vector3(0.26, 0.9, 0.06), G); m.at(Vector3(0.9, 2.0, 0), Vector3(0, 0, -0.5)); m.cyl(Vector3.ZERO, 0.09, 0.09, 1.3, steel, 6); m.box(Vector3(0, 0.7, 0), Vector3(0.5, 0.3, 0.16), steel)
		"booth":
			rig.glow = Color("ffdf5c"); m.box(Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 3.0), Color("c9ccd6")); m.box(Vector3(0, 2.3, 0), Vector3(2.3, 2.6, 2.3), Color("f2f2f2")); m.box(Vector3(0, 2.6, 0), Vector3(2.36, 1.1, 2.36), dark); m.box(Vector3(0, 3.8, 0), Vector3(3.2, 0.4, 3.2), Color("d8342e")); m.box(Vector3(0, 4.3, 0), Vector3(1.8, 0.6, 0.3), G)
			for s in [-1, 1]: for k in 4: m.box(Vector3(s * (1.9 + k * 0.75), 1.3, 0), Vector3(0.75, 0.24, 0.16), Color("d8342e") if k % 2 else Color.WHITE)
		"valve":
			rig.glow = Color("5cf2ff"); m.cyl(Vector3(0, 0.8, 0), 0.42, 0.42, 1.6, steel, 9); m.cyl(Vector3(0, 0.14, 0), 0.9, 0.8, 0.28, dark, 9); m.cyl(Vector3(0, 1.75, 0), 0.6, 0.6, 0.3, dark, 9); var w := Mk.new(); w.torus(Vector3.ZERO, 0.95, 0.13, Color("d8342e"), 18, 5); for k in 3: w.at(Vector3.ZERO, Vector3(0, k * PI / 3.0, 0)); w.box(Vector3.ZERO, Vector3(1.8, 0.14, 0.14), Color("b02822"))
			w.at(); w.ball(Vector3.ZERO, Vector3.ONE * 0.24, G, 7, 5); turn = _part(w, Vector3(0, 2.15, -0.4)); turn.rotation.x = PI / 2
		"ball": rig.glow = Color("ff7a2e"); m.ball(Vector3(0, half, 0), Vector3.ONE * 1.15, dark, 10, 7); m.torus(Vector3(0, half, 0), 1.16, 0.1, G, 16, 4)
		"stone":
			rig.glow = Color("a58bff"); var c := Color("8d8a9e"); m.box(Vector3(0, 0.2, 0), Vector3(3.2, 0.4, 1.5), c.darkened(0.2)); m.box(Vector3(0, 1.7, 0), Vector3(2.6, 2.8, 0.7), c); m.at(Vector3(0, 3.1, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 1.3, 1.3, 0.7, c, 14); m.at(); for k in 3: m.box(Vector3(0, 2.7 - k * 0.5, -0.37), Vector3(1.6 - k * 0.3, 0.14, 0.04), G)
		"calm", "worry":
			var calm := kind == "calm"; rig.glow = Color("7fe8ff") if calm else Color("ff6a4a"); var c := Color("dfe8f2") if calm else Color("4a3a4a"); m.cyl(Vector3(0, 0.3, 0), 1.5, 1.3, 0.6, c.darkened(0.25), 11); m.ball(Vector3(0, 1.2, 0), Vector3(1.3, 0.7, 1.1), c, 10, 6); m.cyl(Vector3(0, 2.2, 0), 0.9, 0.65, 1.8, c, 10); m.ball(Vector3(0, 3.7, 0), Vector3.ONE * 0.78, c.lightened(0.08), 11, 8); m.ball(Vector3(0, 4.5, 0), Vector3.ONE * 0.3, c.darkened(0.3), 7, 5)
			for s in [-1, 1]: m.at(Vector3(s * 0.3, 3.8, -0.7), Vector3(0, 0, s * (0.0 if calm else 0.5))); m.box(Vector3.ZERO, Vector3(0.36, 0.09, 0.12), G)
			m.at(); m.box(Vector3(0, 2.2, -0.82), Vector3(0.6, 0.6, 0.1), G, 1.0 if calm else 0.4)
		"cart":
			rig.glow = Color("ffd23f"); m.box(Vector3(0, 0.75, 0), Vector3(1.9, 0.3, 2.4), Color("8a5f3c")); for q in [[-1, -0.8], [1, -0.8], [-1, 0.8], [1, 0.8]]: m.at(Vector3(q[0], 0.42, q[1]), Vector3(0, 0, PI / 2)); m.cyl(Vector3.ZERO, 0.42, 0.42, 0.2, dark, 9)
			m.at(); m.ball(Vector3(0, 1.6, 0.1), Vector3(0.9, 0.85, 0.9), Color("c9a86a"), 9, 7, 0.04); m.cyl(Vector3(0, 2.45, 0.1), 0.35, 0.5, 0.4, Color("a8874e"), 8); m.box(Vector3(0, 1.6, -0.82), Vector3(0.5, 0.6, 0.06), G)
		"heater":
			rig.glow = Color("ff8a2f"); m.cyl(Vector3(0, 0.2, 0), 1.0, 0.85, 0.4, dark, 10); m.cyl(Vector3(0, 1.4, 0), 0.12, 0.12, 2.2, steel, 7); m.cyl(Vector3(0, 2.6, 0), 0.5, 0.5, 0.9, G, 10); m.cyl(Vector3(0, 3.25, 0), 1.3, 0.25, 0.5, steel, 12)
		"sad", "glad":
			var ok := kind == "glad"; rig.glow = Color("e8f4ff"); m.box(Vector3(0, half, 0), Vector3(3.8, 2.9, 0.3), Color("141834")); m.box(Vector3(0, half - 0.15, -0.17), Vector3(3.5, 2.3, 0.06), Color("1f5cff")); m.box(Vector3(0, half + 1.2, -0.17), Vector3(3.5, 0.3, 0.06), Color("dfe6f2")); m.box(Vector3(1.5, half + 1.2, -0.22), Vector3(0.3, 0.2, 0.05), Color("d8342e"))
			for s in [-1, 1]: m.box(Vector3(s * 0.55, half + 0.4, -0.23), Vector3(0.28, 0.42, 0.06), G)
			for k in 5: m.box(Vector3((k - 2) * 0.36, half - 0.6 + (absi(k - 2) * 0.17 if ok else -absi(k - 2) * 0.17), -0.23), Vector3(0.38, 0.2, 0.06), G)
		"word":      # a page of hers, as large as a door
			rig.glow = Color("ffb45a"); m.box(Vector3(0, half, 0), Vector3(4.6, 2.9, 0.18), Color("fff4de")); m.box(Vector3(0, half, 0.03), Vector3(4.9, 3.2, 0.14), Color("d9a24a")); for s in [-1, 1]: m.ball(Vector3(s * 2.4, half + 1.55, 0), Vector3.ONE * 0.26, G, 7, 5); m.box(Vector3(0, half + s * 1.15, -0.1), Vector3(3.9, 0.07, 0.06), Color("e8c48a"))
		"memory":      # a lantern with something in it that you have done together
			rig.glow = Color("7a8cff"); m.cyl(Vector3(0, 0.3, 0), 0.9, 0.7, 0.3, dark, 8); m.cyl(Vector3(0, 2.9, 0), 0.75, 0.2, 0.6, dark, 8); m.ball(Vector3(0, 1.6, 0), Vector3(0.62, 0.8, 0.62), G, 10, 8); m.torus(Vector3(0, 3.35, 0), 0.24, 0.06, steel, 10, 4)
			for q in 4: m.at(Vector3.ZERO, Vector3(0, q * PI * 0.5 + 0.4, 0)); m.box(Vector3(0.78, 1.6, 0), Vector3(0.12, 2.3, 0.12), Color("d9a24a"))
			m.at()
		"pad": rig.glow = PADS[no % 4]; m.cyl(Vector3(0, 0.1, 0), 2.7, 2.5, 0.2, rig.glow.darkened(0.45), 20); m.torus(Vector3(0, 0.22, 0), 2.1, 0.1, G, 22, 4)
		"wax": rig.glow = Color("ff4d5e"); m.at(Vector3(0, half, 0)); m.cyl(Vector3.ZERO, 1.5, 1.5, 0.5, Color("c8283c"), 13); m.cyl(Vector3(0, 0.3, 0), 1.0, 1.0, 0.2, G, 11); m.box(Vector3(0, 0.1, 1.9), Vector3(0.7, 0.1, 1.8), Color("e84a5a"))
		"drive":
			rig.glow = Color("7dff9a"); m.box(Vector3(0, 1.9, 0), Vector3(2.6, 3.8, 1.7), Color("cfc3a2")); m.box(Vector3(0, 2.9, -0.88), Vector3(1.9, 1.2, 0.08), Color("10261a")); m.box(Vector3(0, 2.9, -0.94), Vector3(1.3, 0.16, 0.04), G); for k in 3: m.box(Vector3(0, 1.9 - k * 0.45, -0.88), Vector3(1.7, 0.2, 0.08), dark)
			m.box(Vector3(0.9, 3.95, 0), Vector3(0.3, 0.3, 0.3), G)
		"disk": rig.glow = Color("7dff9a"); m.box(Vector3(0, half, 0), Vector3(1.5, 1.5, 0.16), Color("2b3a6a")); m.box(Vector3(0, half + 0.25, -0.1), Vector3(1.0, 0.7, 0.05), Color("f4f1ea")); m.box(Vector3(0, half - 0.5, -0.1), Vector3(0.7, 0.4, 0.05), G)
		"clam":
			rig.glow = Color("ff8af4"); var c := Color("5a4a8a"); m.ball(Vector3(0, half - 0.3, 0), Vector3(1.8, 0.55, 1.5), c, 11, 5); m.ball(Vector3(0, half + 0.15, 0), Vector3.ONE * 0.62, G, 9, 7); var l := Mk.new(); l.ball(Vector3(0, 0.2, -1.4), Vector3(1.8, 0.55, 1.5), c.lightened(0.12), 11, 5); for k in 5: l.at(Vector3((k - 2) * 0.6, 0.6, -1.3), Vector3(0, 0, 0)); l.box(Vector3.ZERO, Vector3(0.14, 0.2, 1.8), c.lightened(0.3))
			lid = _part(l, Vector3(0, half + 0.1, 1.4))
	_part(m)
