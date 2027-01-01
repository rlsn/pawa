extends Node3D
## What comes after LADY CLAUDE when Nico, Lucia and Vera have given you their pieces: the other half of your sentence, her answer, and everybody you have
## met on her terrace. It is played and not watched: you can walk about, and the lift works all the time. The host tells what happens next (Story.put, so that
## a save and whoever joins know it as well), every player stages it for themselves. The words are in core/tales/claude.gd.
##   Story.x("end")   1 Nico is on his way with a parcel   2 it is open, Lucia brings a pencil, and you choose an end   3 you have written one   4 everybody is here
##   "pick"  the ends you may choose from   "half"  the one you chose   "cast", "gone"  who may come, and who has made room for others, as bits of Tale.CROWD
##   "bye"   whose last word has been said

const ROOM := 8                # people at once. Browsers draw them, too
const SPOTS := {"claude": Vector3(3.2, 0, 1.0), "nico": Vector3(-6.4, 0, 2.6), "nico0": Vector3(-3.6, 0, 5.0), "lucia": Vector3(6.0, 0, 4.2)}
const PLACES := [Vector3(-2.6, 0, 8.2), Vector3(2.4, 0, 8.6), Vector3(7.0, 0, 5.8), Vector3(8.8, 0, 0.8), Vector3(-8.6, 0, -2.0), Vector3(6.6, 0, -4.8)]
const STAND := Vector3(-3.4, 0, -1.4)      # where the book can be closed
const INK := Color("3a2418")
const GATE := Vector3(0, 0, 46)      # where they come from, and where they go

var tale: Tale
var st := 0.0; var at := -1    # how long the story has been at this point
var people := {}               # id -> Guest
var taken := {}                # id -> index in PLACES
var sheets := {}               # half -> the page it is on
var words: Label3D             # over the book
var stand: Node3D
var asked_t := 0.0; var quiet_t := 0.0; var fun := 6.0; var closing := -1.0; var loaded := false; var said_no := 0.0

class Guest extends Node3D:
	## Somebody of the cast on their own feet.
	var who := ""; var rig: Rig; var goal: Vector3; var leaves := false; var waved := false; var speed := 11.0; var dance_t := 0.0; var held: MeshInstance3D; var body: Node3D; var lady := {}; var t := 0.0
	func _ready() -> void:
		var w: Dictionary = Story.WHO[who]
		if who == "claude": body = Node3D.new(); add_child(body); lady = Lady.doll(body); body.scale = Vector3.ONE * 1.35      # no player model, and for once hardly taller than you
		else: rig = Guise.of(who); body = rig; add_child(rig)
		var l := Label3D.new(); l.font = Kit.font("bold"); l.text = Loc.t(w.n); l.font_size = 60; l.outline_size = 16; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 2.75 if rig == null else rig.get_meta("high", 2.4); l.modulate = (w.c as Color).lightened(0.3); l.visibility_range_end = 40.0; add_child(l)
	func here() -> bool: return Vector2(position.x - goal.x, position.z - goal.z).length() < 0.4
	func hold(m: Mk) -> void: held = MeshInstance3D.new(); held.mesh = m.mesh(); held.material_override = MuseumUi.mat_of(Kit.SUN); held.position = Vector3(0, 1.18, -0.52); body.add_child(held)
	func _process(dt: float) -> void:
		var p := Game.player; if p == null: return
		var to := goal - position; to.y = 0.0; var far := to.length(); var go := 0.0
		if far > 0.05: go = minf(speed, far * 4.0 + 0.6); position += to / far * minf(go * dt, far)
		position.y = Terrace.Y + 0.05; var o := p.global_position - global_position; var d := o.length(); visible = d < 260.0; if d > 110.0: return
		if far > 0.6: body.rotation.y = lerp_angle(body.rotation.y, atan2(-to.x, -to.z), dt * 10.0)
		elif d < 16.0: body.rotation.y = lerp_angle(body.rotation.y, atan2(-o.x, -o.z), dt * 4.0)
		if leaves and far < 1.0: Fx.shell(global_position + Vector3.UP, 4.0, Story.WHO[who].c, 0.4, true); queue_free(); return
		if rig == null: t += dt; body.position.y = 0.06 + 0.05 * sin(t * 1.5); lady.head.rotation = Vector3(0.04 * sin(t * 0.9), 0.12 * sin(t * 0.5), 0.03 * sin(t * 0.7)); lady.hair.rotation = lady.head.rotation * 0.5; return
		if far < 0.6 and d < 12.0 and not waved: waved = true; rig.act = 6; rig.act_t = 0.0; dance_t = 2.4
		dance_t -= dt; if dance_t <= 0.0: rig.act = -1
		if far > 0.6: rig.act = -1
		rig.animate(dt, go if far > 0.3 else 0.0)
		if held: rig.parts.arml.rotation = Vector3(0.95, 0, 0.25); rig.parts.armr.rotation = Vector3(0.95, 0, -0.25)

func _ready() -> void:
	position = Vector3.ZERO; loaded = int(Story.x("end")) > 1; words = _label(5.7, 120, Color("fff0d2")); words.outline_size = 26; words.visible = false; words.visibility_range_begin = 4.5
	if loaded and int(Story.x("end")) == 4 and Net.is_host: Game.later(2.5, func(): Story.cue("hand.open"))
func _label(y: float, size: int, col: Color) -> Label3D:
	var l := Label3D.new(); l.font = Kit.font("bold"); l.font_size = size; l.outline_size = 18; l.pixel_size = 0.0055; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = Terrace.Y + y; l.modulate = col; l.visibility_range_end = 60.0; add_child(l); return l

# ------------------------------------------------------------------ who is here
func _come(w: String, to: Vector3, from: Vector3) -> Guest:
	if people.has(w) and is_instance_valid(people[w]): return people[w]
	var g := Guest.new(); g.who = w; g.goal = to; g.position = Vector3(from.x, Terrace.Y, from.z); add_child(g); people[w] = g; return g
func _bit(k: String, w: String) -> bool: return int(Story.x(k)) & (1 << _no(w)) != 0
func _no(w: String) -> int: return tale.CROWD.map(func(c): return c[0]).find(w)
func _add(k: String, w: String) -> void: Story.put(k, int(Story.x(k)) | (1 << _no(w)))
func _invited() -> Array: return tale.CROWD.map(func(c): return c[0]).filter(func(w): return _bit("cast", w))
func _present() -> Array: return _invited().filter(func(w): return not _bit("gone", w)).slice(0, ROOM)

static func guests(t: Tale) -> int:
	## Everybody you have met, as bits. Whoever is still stuck in the traffic cannot come.
	var n := 0; for i in t.CROWD.size(): var w: String = t.CROWD[i][0]; if Story.WHO.has(w) and (w in ["claude", "nico"] or t.knows(w) and (w != "thea" or t.home_now("street"))): n |= 1 << i
	return n

func _crowd() -> void:
	var now := _present()
	for w in people.keys():
		if w in now: continue
		if is_instance_valid(people[w]): people[w].leaves = true; people[w].goal = GATE + Vector3(randf_range(-3, 3), 0, 0)
		people.erase(w); taken.erase(w)
	var late := 0
	for w in now:
		if people.has(w): if w == "lucia" and not taken.has(w): taken[w] = 2; people[w].goal = PLACES[2]
		if people.has(w): continue
		if w in ["claude", "nico"]: _come(w, SPOTS[w], SPOTS[w]); continue
		var free := range(PLACES.size()).filter(func(i): return not i in taken.values()); if free.is_empty(): break
		taken[w] = free[0]; var to: Vector3 = PLACES[free[0]]; var g := _come(w, to, to if loaded else GATE + Vector3(randf_range(-3, 3), 0, late * 5.0)); g.speed = randf_range(9.5, 12.5); late += 1

# ------------------------------------------------------------------ what happens
func _process(dt: float) -> void:
	if not Game.playing: queue_free(); return
	var e := int(Story.x("end")); if e != at: at = e; st = 0.0; _begin(e)
	st += dt; asked_t -= dt; if Game.ui.talk.busy(): quiet_t = 0.0
	else: quiet_t += dt
	if Terrace.I: Terrace.I.set_act(4); Terrace.I.after = 45.0      # it stays the morning after
	_show(dt); if e == 4: _crowd(); _fun(dt)
	if closing >= 0.0: closing -= dt; if closing < 0.0: _shut()
	loaded = false; if Net.is_host: _host(e)

func _begin(e: int) -> void:
	## Everybody: something new begins.
	if e == 1:
		var g := _come("nico", SPOTS.nico0, GATE); g.speed = 13.0; Story.leave("nico"); var m := Mk.new(); m.box(Vector3.ZERO, Vector3(0.44, 0.3, 0.34), Color("c99a62")); m.box(Vector3.ZERO, Vector3(0.46, 0.31, 0.06), Color("f3e6c8")); m.box(Vector3(0, 0.155, -0.02), Vector3(0.2, 0.01, 0.12), Color.WHITE); g.hold(m)
		Sfx.play("lady_page", -8.0)
	if e >= 2:
		var g := _come("nico", SPOTS.nico, SPOTS.nico0 if e < 4 else SPOTS.nico); if g.held: g.held.queue_free(); g.held = null
		g.goal = SPOTS.nico; g.speed = 4.0
	if e == 2: words.visible = true; words.text = tale.half("open")[3]; if Story.WHO.has("lucia"): _come("lucia", SPOTS.lucia, GATE).speed = 9.0      # she ran
	if e == 3:
		var k := str(Story.x("half", "")); var l: Array = tale.halves(); for i in l.size(): if l[i][0] == k: Story.n["halves"] = int(Story.n.get("halves", 0)) | (1 << i)
		Sfx.play("lady_page", -2.0)
	if e >= 3: words.visible = true; words.text = _line()
	if e == 4: words.text = _line() + "\n" + tale.half(str(Story.x("half", "")))[2]; _place_stand(); if not loaded: Game.toast(Loc.t("Somebody is coming up the stairs"), Kit.SUN, "door", Loc.t("Everybody you have met. Talk to them, the book can wait."))
static func _mine() -> String: return Loc.t("I wish I could")
func _line() -> String: var h: Array = tale.half(str(Story.x("half", ""))); return h[3] if not h.is_empty() else tale.half("open")[3]

func _host(e: int) -> void:
	match e:
		1: if people.has("nico") and people.nico.here(): Story.cue("nico.terrace", 0.2)
		2:
			if st > 0.6: Story.cue("nico.parcel")
			if st > 4.0 and quiet_t > 0.5 and people.has("lucia") and people.lucia.here(): Story.cue("lucia.pencil")
		3:
			if st > 3.0: Story.cue("claude.no")
			if Story.said("claude.no") and st > 4.5 and quiet_t > 2.6:
				if Story.said("claude.after") or Story.cue("claude.after") == "": Story.put("cast", guests(tale)); Story.put("end", 4)
				quiet_t = 0.0
		4:
			if st > 4.6 and quiet_t > 0.8 and people.has("ada"): Story.cue("ada.no")
			var wait: int = _invited().size() - _present().size() - tale.CROWD.filter(func(c): return _bit("gone", c[0])).size()      # who is still at the bottom of the stairs
			if wait > 0 and quiet_t > 1.2: for w in _present(): if not w in ["claude", "nico"] and _bit("bye", w): _add("gone", w); break
	if fmod(st, 1.0) < 0.02: for u in Enemies.I.units.duplicate(): if not u.boss and not u.is_dummy() and Vector2(u.position.x, u.position.z).length() < Terrace.R: Enemies.I.despawn(u)      # nobody spoils this

func asked(op: String, a: Array) -> void:
	## Host: what somebody did.
	var e := int(Story.x("end"))
	match op:
		"take": if e == 1 and st > 2.0: Story.put("pick", _choice()); Story.put("end", 2)
		"write": if e == 2 and not a.is_empty() and a[0] is String and a[0] in Story.x("pick", []): Story.put("half", a[0]); Story.put("end", 3)
		"bye":
			if e != 4 or a.is_empty() or not a[0] is String or not a[0] in _present() or _bit("bye", a[0]): return
			_add("bye", a[0]); Story.cue(a[0] + ".end")
func _choice() -> Array:
	## Three ends you have not written before, and the one that stays open.
	var l: Array = tale.halves(); var had := int(Story.n.get("halves", 0)); var i := range(l.size() - 1); var new := i.filter(func(k): return had & (1 << k) == 0); if new.size() < 3: new = i
	new.shuffle(); return new.slice(0, 3).map(func(k): return l[k][0]) + ["open"]

func _show(dt: float) -> void:
	## Pages in the air, and the one that lands in the book.
	var e := at; var i := 0; var t := Fx.I.now
	if e == 2 and sheets.is_empty() and (Story.said("lucia.pencil") and st > 1.0 or st > 14.0): _unfold()      # not before you have something to write with
	for k in sheets.keys():
		if not is_instance_valid(sheets[k]): sheets.erase(k); continue
		var n: Node3D = sheets[k]
		var home := Vector3((i - 1.5) * 3.1, Terrace.Y + 1.75 + 0.12 * sin(t * 1.4 + i * 1.9), 7.6 - 1.1 * absf(i - 1.5)); i += 1
		if e == 2: n.position = n.position.lerp(home, 1.0 - exp(-dt * 3.0)); n.scale = n.scale.lerp(Vector3.ONE, 1.0 - exp(-dt * 4.0))
		elif k == str(Story.x("half", "")): n.position = n.position.lerp(Vector3(0, Terrace.Y + 2.2, 0.1), 1.0 - exp(-dt * 2.6)); n.scale = n.scale.lerp(Vector3.ONE * (0.6 if st < 1.6 else 0.02), 1.0 - exp(-dt * 3.0))
		else: n.position += Vector3(2.5 + i, 3.0 + st * 6.0, -4.0) * dt; n.rotation.z += dt * 2.0      # the wind has the others
		if e != 2 and st > 2.6: n.queue_free()
		if e == 2: var c := World.I.cam_pos - n.position; n.rotation = Vector3(0, atan2(c.x, c.z), 0.05 * sin(t + i))
	if e == 3:
		if st > 1.6 and not people.has("claude"):
			var c: Vector3 = SPOTS.claude + Vector3(0, Terrace.Y, 0); _come("claude", SPOTS.claude, SPOTS.claude); Sfx.play("lady_bloom", -7.0, 1.2); Fx.shell(c + Vector3.UP, 7.0, Color("ffd890"), 0.9, true); for q in 26: Fx.p(c + Vector3.UP, Fx.rv() * randf_range(2, 6) + Vector3(0, 2, 0), [Color("ff8a3c"), Color("ffc27a"), Color("fff0d0")][q % 3], randf_range(1.0, 2.0), 0.18, 0.10, 2.0, 1.0, 0.2, 0.0, 1.0, randf_range(-4, 4))
		var L: Array = Game.ui.talk.line; if said_no == 0.0 and not L.is_empty() and L[0] == "claude" and str(L[1]).begins_with("...No"): said_no = 0.01
		if said_no > 0.0 and said_no < 9.0:
			var was := said_no; said_no += dt
			if was < 0.1 and said_no >= 0.1: Sfx.play("lady_bell", 0.0, 0.8); Fx.shell(Vector3(0, Terrace.Y + 2, 0), 60.0, Color("fff0d0"), 2.0, true); Fx.I.add_shake(0.4); if Terrace.I: Terrace.I.flash(0.6); Terrace.I.pulse(3.0)
			if was < 7.0 and said_no >= 7.0: words.text = _line() + "\n" + tale.half(str(Story.x("half", "")))[2]; Sfx.play("lady_page", -6.0)
	words.position.y = Terrace.Y + 5.7 + 0.05 * sin(t * 1.1)

func _unfold() -> void:
	## One page for every end there is.
	var M := Mk.new(); var paper := Color(1, 1, 1, 0); var edge := Color("e6cfa6"); var hang := func(x: float) -> float: return 0.05 * sin(x * 2.4 + 0.4)      # a sheet is never quite flat
	for i in 8: var a := -1.05 + i * 2.1 / 8.0; var b := a + 2.1 / 8.0; var za: float = hang.call(a); var zb: float = hang.call(b); for q in [[-0.75, 0.70, paper], [0.70, 0.75, edge]]: M.quad(Vector3(a, q[0], za), Vector3(a, q[1], za), Vector3(b, q[1], zb), Vector3(b, q[0], zb), q[2]); M.quad(Vector3(b, q[0], zb - 0.01), Vector3(b, q[1], zb - 0.01), Vector3(a, q[1], za - 0.01), Vector3(a, q[0], za - 0.01), edge)
	var mesh := M.mesh(); var skin := MuseumUi.mat_of(Color("cbbd9d"));      # it glows a little, the sun is behind it
	var l: Array = Story.x("pick", [])
	for k in l:
		var h: Array = tale.half(k); if h.is_empty(): continue
		var n := Node3D.new(); add_child(n); n.position = Vector3(0, Terrace.Y + 2.2, 0.1); n.scale = Vector3.ONE * 0.05; sheets[k] = n
		var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = skin; n.add_child(m)
		for q in [[_mine(), 0.44, 40, Color(INK, 0.6)], [h[1], -0.08, 62, INK]]: var t := Label3D.new(); t.font = Kit.font("bold"); t.text = q[0]; t.font_size = q[2]; t.outline_size = 0; t.pixel_size = 0.0048; t.modulate = q[3]; t.width = 380; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.position = Vector3(0, q[1], 0.12); t.shaded = false; n.add_child(t)
func _place_stand() -> void:
	if is_instance_valid(stand): return
	stand = Node3D.new(); add_child(stand); stand.position = STAND + Vector3(0, Terrace.Y + 0.05, 0); var m := Mk.new(); m.cyl(Vector3(0, 0.06, 0), 0.62, 0.55, 0.12, Terrace.STONE, 14); m.cyl(Vector3(0, 0.5, 0), 0.16, 0.12, 0.8, Terrace.STONE, 10); m.at(Vector3(0, 0.98, 0), Vector3(0.35, 0, 0)); m.box(Vector3.ZERO, Vector3(0.9, 0.08, 0.6), Terrace.INLAY)
	m.at(Vector3(0, 1.07, 0.02), Vector3(0.35, 0.5, 0)); m.box(Vector3.ZERO, Vector3(0.52, 0.045, 0.045), Color("f2b53c")); m.box(Vector3(0.29, 0, 0), Vector3(0.07, 0.03, 0.03), INK); m.box(Vector3(-0.29, 0, 0), Vector3(0.07, 0.048, 0.048), Color("ff8a9a")); m.at()      # the pencil
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = MuseumUi.mat_of(Kit.SUN); stand.add_child(n)
	var l := Label3D.new(); l.font = Kit.font("bold"); l.text = Loc.t("THE END"); l.font_size = 60; l.outline_size = 14; l.pixel_size = 0.005; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 1.75; l.modulate = Color("ffce8a"); l.visibility_range_end = 50.0; stand.add_child(l)

func _fun(dt: float) -> void:
	## Nobody only stands around at a party.
	fun -= dt; if fun > 0.0 or people.is_empty(): return
	fun = randf_range(3.0, 7.0); var g = people.values().pick_random(); if is_instance_valid(g) and g.rig and g.here() and g.rig.act < 0: g.rig.act = [0, 1, 2, 3, 5, 6].pick_random(); g.rig.act_t = 0.0; g.dance_t = randf_range(3.0, 6.0)

# ------------------------------------------------------------------ what you can do
func offer(p: Player, d: float, near: Dictionary) -> Dictionary:
	if is_instance_valid(Game.boss) or closing >= 0.0: return near
	var l := []; var y := Vector3(0, Terrace.Y, 0)
	if at == 1 and people.has("nico") and people.nico.here(): l.append([people.nico.position, {"end": "take", "text": Loc.t("Take the parcel")}])
	if at == 2: for k in sheets: if is_instance_valid(sheets[k]) and sheets[k].scale.x > 0.9: l.append([sheets[k].position * Vector3(1, 0, 1) + y, {"end": "write", "v": k, "text": Loc.f("Write: {0}", [tale.half(k)[3]]) if k != "open" else Loc.t("Leave it open")}])
	if at == 4:
		for w in people: if is_instance_valid(people[w]) and people[w].here(): l.append([people[w].position, {"end": "bye", "v": w, "text": Loc.t("Say thank you") if w == "claude" else Loc.f("Talk to {0}", [Loc.t(Story.WHO[w].n)])}])
		l.append([STAND + y, {"end": "close", "text": Loc.t("Close the book")}])
	for q in l: var r: float = (q[0] as Vector3).distance_to(p.global_position); if r < minf(d, 3.4): d = r; near = q[1]
	return near
func use(near: Dictionary) -> bool:
	if not near.has("end"): return false
	if asked_t > 0.0: return true
	asked_t = 0.4
	match near.end:
		"take": Story.ask("claude", "take")
		"write": Story.ask("claude", "write", [near.v]); Sfx.play("slot", -8.0)
		"bye":
			if _bit("bye", near.v): Story.bark(near.v, "busy")
			else: Story.ask("claude", "bye", [near.v])
			var g = people.get(near.v); if is_instance_valid(g) and g.rig: g.rig.act = 6; g.rig.act_t = 0.0; g.dance_t = 2.4
		"close": _good_night()
	return true

func _good_night() -> void:
	## Only for you: the others in the room may stay as long as they like.
	var id := Story.pick("claude.close", [Story.got]); closing = 1.0
	if id != "": Story.play(id); closing = Story.secs(id) + 0.7
	for w in people: var g = people[w]; if is_instance_valid(g) and g.rig: g.rig.act = 6; g.rig.act_t = 0.0; g.dance_t = 9.0
func _shut() -> void:
	if Game.ui_open and not Game.ui.over.visible: Game.ui.close_all(false)
	Story.note("closed"); Game.ui.close_all(false); Game.ui_open = true; Game.ui.over.book(leaves()); Game.ui._hold(Game.ui.pointer.size * Vector2(0.5, 0.92)); Sfx.play("lady_page", 0.0)
func leaves() -> Array:
	## Everybody you have met and what became of them, and you: [who, name, line].
	var f: Dictionary = tale.fates(); var l := []
	for c in tale.CROWD: if tale.knows(c[0]) and f.has(c[0]) and c[0] != "claude": l.append([c[0], Loc.t(Story.WHO[c[0]].n), f[c[0]][0 if tale.home_now(c[1]) else 1]])
	l.append(["claude", Loc.t(Story.WHO.claude.n), f.claude[0]]); if l.size() % 2 == 1: l.append(["flower", "", Loc.t("Keep the flower.")])
	l.append(["", Game.pname, _line() + "\n" + tale.half(str(Story.x("half", "")))[2]]); l.append(["end", Loc.t("THE END"), Loc.t("It stays where you leave it.")]); return l
