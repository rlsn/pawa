class_name Daily
## One silly rule a day, the same for everybody in the world. They change how things look, sound and move, not how much health or damage
## anything has. The day begins at midnight UTC. A world gets its rule when it is opened and keeps it until it is opened again, so nothing
## changes under your feet at midnight. In a room it is the host's. How monsters and players wear it is in here, the rest of the game only asks on().

const DAY := 86400
## key: [name, what it means, icon]
const RULES := {
	"heads": ["Big Head Day", "Every head is huge. Yours too.", "big"],
	"moon": ["Moon Gravity", "Half the gravity. Everybody jumps higher and falls slower, monsters too.", "float"],
	"flip": ["Upside Down Day", "Monsters walk on their heads.", "k_skip"],
	"party": ["Birthday Party", "Every monster wears a party hat and bursts into confetti.", "w_happy"],
	"names": ["Everyone Is Kevin", "Every monster is called Kevin. Bosses too.", "marker"],
	"paper": ["Paper Day", "Monsters are as flat as paper and flutter about.", "card"],
	"kick": ["Slapstick", "Your hits send monsters flying much farther.", "kb"],
	"disco": ["Disco Day", "Monsters change colour and bounce to the beat.", "sine"],
	"polite": ["Good Manners Day", "Monsters say sorry before they attack.", "gossip"],
	"hop": ["Hopping Day", "Monsters hop wherever they go.", "bounce"],
	"spin": ["Ballet Day", "Monsters pirouette wherever they go, arms up.", "spiral"],
	"gas": ["Balloon Day", "Beaten monsters float off into the sky, and every sound is squeaky.", "w_float"],
}
const SORRY := ["Excuse me!", "Sorry about this!", "After you!", "Nothing personal!", "May I?", "Pardon me!"]
const BYE := ["Thank you!", "Well played!", "Have a nice day!"]

static var now := ""           # the rule of the world we are in
static var told := ""          # and the last one we have announced in it

static func on(k: String) -> bool: return now == k
static func day() -> int: return int(Time.get_unix_time_from_system()) / DAY
static func hours() -> int: return ceili((DAY - int(Time.get_unix_time_from_system()) % DAY) / 3600.0)      # until the next one
static func of(d: int) -> String:
	## All of them take a turn, in an order that is new every round, and never the same one two days in a row.
	var n := RULES.size(); var l := _round(floori(d / float(n))); var last: String = _round(floori(d / float(n)) - 1)[-1]
	if l[0] == last: l[0] = l[1]; l[1] = last
	return l[posmod(d, n)]
static func _round(k: int) -> Array: var r := RandomNumberGenerator.new(); r.seed = hash("daily %d" % k); return Floors._mix(r, RULES.keys())

static func today() -> String:
	## What a world opened now gets. Scripted games are played without one, unless they ask: --daily=heads.
	var tool := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--daily="): return clean(a.trim_prefix("--daily="))
		tool = tool or a.begins_with("--play=") or a.begins_with("--sh")
	return "" if tool or not Game.settings.daily else of(day())
static func clean(k) -> String: return k if k is String and RULES.has(k) else ""

static func begin() -> void: now = "" if Game.practice else today(); told = ""
static func hear(k) -> void: now = clean(k); say()
static func say() -> void:
	if now == told: return
	told = now; if now != "": Game.toast(Loc.f("Today: {0}", [Loc.t(RULES[now][0])]), Color("ff9ed8"), RULES[now][2], Loc.t(RULES[now][1]))
static func turn(yes: bool) -> void:
	## From the settings. In a room only the host's counts.
	Game.settings.daily = yes
	if Game.playing and not Game.practice and Net.is_host: Net.cast_all("daily", [today()])

static func grav(k: float) -> float: return minf(k, 0.5) if on("moon") else k      # not on top of weather that is as light already
static func pitch() -> float: return 1.6 if on("gas") else 1.0
static func push() -> float: return 3.0 if on("kick") else 1.0
static func title(n: String) -> String: return Loc.t("Kevin") if on("names") else n

# ------------------------------------------------------------------ how it is worn
static func wear(r: Rig, hero := false) -> void:
	## Puts on what today asks for, and takes off what it does not. Costs nothing when that is done.
	if r.worn == now: return
	r.worn = now; var head: Node3D = r.parts.get("head")
	if r.hat: r.hat.queue_free(); r.hat = null
	if r.stage: r.stage.transform = Transform3D.IDENTITY
	if head: head.scale = Vector3.ONE * (1.0 if not on("heads") else 1.55 if hero else 2.1)
	if hero: return
	if on("heads") and head == null: _stage(r).scale = Vector3.ONE * 1.4      # what is nothing but a head
	if on("party") and (head or r.parts.has("body")):
		var on_it: MeshInstance3D = head if head else r.parts.body; var b := on_it.mesh.get_aabb(); var w := clampf(minf(b.size.x, b.size.z) * 0.9, 0.35, 0.9)
		r.hat = MeshInstance3D.new(); r.hat.mesh = _cone(); r.hat.material_override = r.mat; on_it.add_child(r.hat)
		r.hat.position = Vector3(b.get_center().x, b.end.y - 0.04, b.get_center().z); r.hat.rotation.z = 0.16; r.hat.scale = Vector3.ONE * w

static func pose(r: Rig, dt: float, half: float, moving: bool, busy: bool, id: int) -> void:
	## Every picture, after the monster has moved its limbs. busy: it is about to attack, which has to be easy to see.
	var t := Fx.I.now
	match now:
		"flip": var s := _stage(r); s.rotation.z = PI; s.position.y = 2.0 * half / r.k
		"paper": _stage(r).basis = Basis(Vector3.UP, (0.25 if busy else 1.05) * sin(t * 2.6 + id)) * Basis.from_scale(Vector3(1.0, 1.0, 0.06))
		"spin":
			var s := _stage(r); var a := fposmod(s.rotation.y, TAU); s.rotation.y = a + dt * 7.5 if moving and not busy else lerp_angle(a, 0.0, 1.0 - exp(-dt * 12.0))
			if r.plan == "biped" and moving and not busy: for q in [["l", -1.0], ["r", 1.0]]: r.rot("arm" + q[0], Vector3(0, 0, q[1] * 2.75)); r.rot("fore" + q[0], Vector3(0, 0, -q[1] * 0.5))
		"disco":
			var b := absf(sin(t * TAU)); _stage(r).basis = Basis(Vector3.BACK, 0.14 * sin(t * TAU)) * Basis.from_scale(Vector3(1.09 - 0.12 * b, 0.86 + 0.2 * b, 1.09 - 0.12 * b))
			r.mat.set_shader_parameter("tint", Color.from_hsv(fposmod(t * 0.4 + id * 0.13, 1.0), 0.55, 1.35))

static func _stage(r: Rig) -> Node3D:
	## Everything a monster is made of, on one node that can be turned as a whole without anybody else noticing.
	if r.stage: return r.stage
	var s := Node3D.new(); for c in r.get_children(): c.reparent(s, false)
	r.add_child(s); r.stage = s; return s

static var cone: ArrayMesh
static func _cone() -> ArrayMesh:
	if cone: return cone
	var m := Mk.new(); var l := [Color("ff5a9e"), Color("ffd23f"), Color("3dd8f5"), Color("ff5a9e")]
	for i in 4: m.cyl(Vector3(0, 0.15 + i * 0.3, 0), 0.5 - i * 0.12, 0.5 - (i + 1) * 0.12, 0.3, l[i], 9)
	m.ball(Vector3(0, 1.24, 0), Vector3.ONE * 0.17, Color.WHITE, 7, 5); cone = m.mesh(); return cone

# ------------------------------------------------------------------ what happens
static var hush := 0.0
static func attacks(e: Enemy) -> void:
	if on("polite") and not e.boss: _word(e, SORRY)
static func falls(e: Enemy) -> void:
	if on("polite") and not e.boss: _word(e, BYE)
	if on("party"): confetti(e.center(), 26 if not e.boss else 120, e.rad); Sfx.at("bounce", e.center(), -8.0, 1.7)
	if on("kick"): Sfx.at("bounce", e.center(), -7.0, 0.7)
static func _word(e: Enemy, l: Array) -> void:
	## One at a time, or nobody could read any of it.
	if Fx.I.now < hush and hush - Fx.I.now < 1.0 or World.I.cam_pos.distance_to(e.global_position) > 32.0: return
	hush = Fx.I.now + 0.8; Fx.word(e.center() + Vector3.UP * (e.half + 0.5), Loc.t(l.pick_random()), Color("fff2c8"))
static func confetti(at: Vector3, n: int, r: float) -> void:
	for i in Fx.many(n): Fx.p(at + Fx.rv() * r * 0.5, (Fx.rv() + Vector3.UP * 1.1) * randf_range(3.0, 9.0), Color.from_hsv(randf(), 0.7, 1.0), randf_range(1.0, 2.2), randf_range(0.12, 0.24), 0.08, 5.0, 2.2, 0.0, 0.0, 1.0, randf_range(-12, 12))
