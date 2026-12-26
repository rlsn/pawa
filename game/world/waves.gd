class_name Waves
extends Node3D
## The endless waves of Ascension 10. Every wave picks a region, brings what lives there, and takes everybody to a ring somewhere in it. Every fifth
## is a world boss in its own arena, in order. After a boss there is a break in a town, where the shops are. The host decides and says what is going
## on ("wave"), everybody else follows; whoever becomes the host goes on from what was said last. How hard a wave is: Floors.level.

static var I: Waves
const REST := 60.0             # seconds in town, less if everybody is ready
const PAUSE := 7.0             # between two waves, to pick things up
const AFTER := 11.0            # and after a boss, whose loot takes longer
const HEAD := 2.4              # before the first monster turns up
const LOST := 3.0              # everybody has been down for so long: that was it. There is one life
const R := 40.0                # of a ring for one player
const MARGIN := 7.0            # what a boss arena has around it
const LAST := 4                # so few left: they are marked, and come to you if you cannot find them

## {ph: "rest", "fight" or "break", b: region, boss, c: middle, r: radius, seq: goes up whenever everybody moves, cast: who comes, left: how many are
##  still to come, all: how many there were, t: seconds left (rest and break) or gone (fight), ready: who does not want to wait}. ph "over": the run has ended
var s := {}
var paid := 0                  # the highest wave that has paid its prize. Loading a run plays a wave again, but nobody gets rich that way
var next_t := 0.0              # until the next group
var calm := 0.0                # how long nobody has been left
var stuck := 0.0               # how long the last few have been left alone
var over := 0.0                # how long everybody has been down
var rng := RandomNumberGenerator.new()
var wall: MeshInstance3D
var photo := Aerial.new()      # of the ring we are in

func _init() -> void: I = self
func _ready() -> void:
	rng.randomize(); process_mode = Node.PROCESS_MODE_PAUSABLE
	Net.on("wave", func(f, a): if (f == Net.host_id or f == Net.my_id) and not Game.adrift: _on_wave(a))
	Net.on("fell", func(f, a): if (f == Net.host_id or f == Net.my_id) and not Game.adrift and on() and s.ph != "over": s.ph = "over"; Game.fall(int(a[0]), a[1]))
	Net.on("ready", func(f, _a): if Net.is_host and s.get("ph", "") == "rest": s.ready[f] = true; _tell())
	wall = MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 1.0; m.bottom_radius = 1.0; m.height = 1.0; m.radial_segments = 96; m.rings = 1; m.cap_top = false; m.cap_bottom = false; wall.mesh = m
	var t := ShaderMaterial.new(); t.shader = load("res://shaders/ring.gdshader"); wall.material_override = t; wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wall.visible = false; add_child(wall); add_child(photo)

func on() -> bool: return Floors.endless() and not s.is_empty() and Game.playing and not Game.practice
func fighting() -> bool: return on() and s.ph == "fight"
func resting() -> bool: return on() and s.ph == "rest"
static func inside(p: Vector3) -> bool: return Vector2(p.x - I.s.c.x, p.z - I.s.c.z).length() < I.s.r      # within reach: nobody leaves the ring
static func here(e: Enemy) -> bool: return not e.is_dummy() and not e.dead
func alive() -> int: return Enemies.I.units.reduce(func(k, e): return k + int(here(e)), 0)
func remaining() -> int: return int(s.get("left", 0)) + alive()

# ------------------------------------------------------------------ the host decides
func start() -> void:
	## Called with the world as it was left, or a new one. Starts in a town, so nobody is thrown into a fight.
	if not Floors.endless() or Floors.rules.is_empty(): Floors.put(Floors.deal(Game.room_world(), maxi(Floors.wave, 1)))
	paid = maxi(paid, Floors.first(Floors.wave) - 1); var r := Game.run
	if r.is_empty(): r = Board.begin(Floors.wave); r.ok = false; Game.run = r; Game.toast(Loc.t("One life from now on"), Color("ff5a5f"), "skull", Loc.t("When everybody is down, this run is over. It began before that was so, and does not count for the Pawaboard."))
	if r.get("over", false): _rest(Floors.wave); _fell.call_deferred(); return      # somebody closed the game to get out of it
	if not r.get("fight", 0): _rest(Floors.wave); return
	var hp := clampf(float(r.get("hp", 1.0)), 0.05, 1.0); _fight(Floors.wave + int(r.fight) - 1); Game.player.hp = Game.player.max_hp * hp      # 1: in the middle of it, 2: between it and the next
	Game.toast(Loc.f("Wave {0} starts again", [Floors.wave]) if int(r.fight) == 1 else Loc.f("Wave {0}", [Floors.wave]), Color("ffd23f"), "skull", Loc.t("You left in the middle of it. Your health is what it was."))

func _rest(w: int) -> void:
	if Floors.first(w) != Floors.first(Floors.wave) or Floors.wave == 0: Floors.put(Floors.deal(Game.room_world(), w, Floors.rules))
	else: Floors.put([w, Floors.rules, Floors.gift])
	var b := Geo.arena(Floors.boss_of(w - 1 if w > 1 and w == Floors.first(w) else Floors.first(w) + Floors.BLOCK - 1)).b as int if w > 1 else Geo.TOWNS[0].b as int      # the town of the boss that just fell
	var l := Geo.TOWNS.filter(func(t): return t.b == b); var town: Dictionary = l[0] if not l.is_empty() else Geo.TOWNS[rng.randi() % Geo.TOWNS.size()]
	_move({"ph": "rest", "b": town.b, "boss": "", "c": World.I.stand(town), "r": town.r + 24.0, "cast": [], "left": 0, "all": 0, "t": REST, "ready": {}})
	for id in Game.poi.stock: if Game.poi.stock[id].d.b == town.b: Net.cast_all("stock", [id, rng.randi(), 0.0, 0, 0])      # new goods, once everybody knows how far we are

func _fight(w: int) -> void:
	if Floors.first(w) != Floors.first(Floors.wave): Floors.put(Floors.deal(Game.room_world(), w, Floors.rules))
	Floors.put([w, Floors.rules, Floors.gift]); var boss := Floors.boss_of(w); var k := Game.players().size()
	next_t = HEAD; calm = 0.0; stuck = 0.0; over = 0.0
	if boss != "":
		var a := Geo.arena(boss); _move({"ph": "fight", "b": a.b, "boss": boss, "c": World.I.stand(a), "r": a.r + MARGIN, "cast": [], "left": 1, "all": 1, "t": 0.0, "ready": {}}); return
	var b := rng.randi() % Geo.MAIN; while b == s.get("b", -1): b = rng.randi() % Geo.MAIN
	var r := R + 2.0 * (k - 1); var cast := []; for i in 3: var t := EnemyDB.pick(rng, b); if not t in cast: cast.append(t)
	var n := maxi(roundi((8.0 + Floors.crowd(Floors.level()) * 0.8 + 2.0 * (k - 1)) * Floors.count()), 3)
	_move({"ph": "fight", "b": b, "boss": "", "c": site(b, r), "r": r, "cast": cast, "left": n, "all": n, "t": 0.0, "ready": {}})

func take(a: Array) -> void:
	## The host slept while we came in, so we began a world of our own. Now it says how far the room really is, and we go on from there. Its monsters
	## are gone, so a wave that was on begins again.
	if not _sound(a) or int(a[1][0]) < Floors.wave: return      # we got further than that meanwhile
	if a[0].ph == "over": _on_wave(a); return
	if a.size() > 3 and Board.sane(a[3]): Game.run.merge(a[3], true)
	var q := maxi(int(s.get("seq", 0)), int(a[0].seq)); s = a[0]; s.seq = q; paid = int(a[2]); Floors.put(a[1])
	match s.ph:
		"fight": _fight(Floors.wave)
		"break":
			if s.boss != "": _rest(Floors.wave + 1)
			else: _fight(Floors.wave + 1)
		_: _move(s.duplicate(true))

func let_go() -> void:
	## Another host takes over from us. Should the wave come back to us before we hear from them, everybody who was here comes once more.
	if fighting(): s.left = int(s.left) + (alive() if s.boss == "" else int(Enemies.I.boss != null))

func _won() -> void:
	var w := Floors.wave; var c: Vector3 = s.c + Vector3.UP * 2.0
	for e in Enemies.I.units.duplicate(): if here(e): Enemies.I.despawn(e)      # whoever came to help the boss leaves with it
	s.ph = "break"; s.t = AFTER if s.boss != "" else PAUSE; s.left = 0; _tell()
	if w > paid and s.boss == "": var p := Loot.wave(rng, Floors.level(), Game.players().size()); Net.cast_all("drop", [c, p.gold, p.items, Game.loot_id()])
	paid = maxi(paid, w)

func _fell() -> void:
	if Game.borrowed(): Game.run.ok = false; _rest(Floors.wave); return      # nobody loses a run that the sleeping host may still have. It does not count any more, or this would be a way to live forever
	Net.cast_all("fell", [Floors.wave, Board.shared()])

func _move(d: Dictionary) -> void: d["seq"] = int(s.get("seq", 0)) + 1; s = d; _tell()
func _tell() -> void: Net.cast_all("wave", [s.duplicate(true), Floors.state(), paid, Board.shared()])

func _physics_process(dt: float) -> void:
	if not on(): wall.visible = false; return
	_wall(); photo.follow(s, dt); if s.ph == "over": return
	Game.run["t"] = float(Game.run.get("t", 0.0)) + dt
	if not Net.is_host: s.t += dt if s.ph == "fight" else -dt; return
	var pl := Game.players()
	if pl.all(func(p): return p.down or Game.borrowed() and p.pid == Game._host):      # nothing saves you now, not even the last monster falling over
		over += dt; if over > LOST: over = 0.0; _fell()
		return
	over = 0.0
	match s.ph:
		"rest":
			if Net.online or not Game.ui_open: s.t -= dt      # alone, take all the time you want over your powers
			if s.t <= 0.0 or pl.all(func(p): return s.ready.has(p.pid)): _fight(Floors.wave)
		"break":
			s.t -= dt
			if s.t <= 0.0:
				if s.boss != "": _rest(Floors.wave + 1)
				else: _fight(Floors.wave + 1)
		"fight":
			s.t += dt
			if s.left > 0: _bring(dt, pl.size())
			for e in Enemies.I.units: if here(e) and not e.boss: _keep(e)
			var k := alive(); calm = calm + dt if s.left <= 0 and (k == 0 or s.boss != "" and Enemies.I.boss == null) else 0.0
			if calm > (2.2 if Weather.I.at(s.c).has("restore") and s.boss == "" else 0.5): _won(); return      # some of them come back once
			_fetch(dt, k)

func _bring(dt: float, players: int) -> void:
	next_t -= dt
	if next_t > 0.0: return
	if s.boss != "": s.left = 0; var at: Vector3 = s.c + Vector3(0, 0, 8.0 if s.boss != "gridlock" else 20.0); at.y = World.I.height(at.x, at.z, at.y); Enemies.I.spawn("boss:" + s.boss, at, Floors.level()); return
	next_t = 0.9; var cap := 9 + int(Floors.crowd(Floors.level()) * 0.6) + 3 * players
	if alive() >= cap: return
	var t: String = s.cast[rng.randi() % s.cast.size()]; var c := edge(); var lv := Floors.level(); var wx := Weather.I.at(s.c)
	for i in mini(EnemyDB.group(rng, t), s.left):
		var q := c + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)); if i > 0 and not _free(q): q = c
		q.y = World.I.height(q.x, q.z, c.y) + (6.0 if EnemyDB.E[t].ai == "fly" else 0.0); s.left -= 1
		Enemies.I.spawn(t, q, lv, rng.randi() % 4 if rng.randf() < Floors.elites(lv) * wx.get("elite", 1.0) * Asc.elites() else -1)

func _keep(e: Enemy) -> void:
	## Nobody leaves, and nobody falls out of the world.
	var o := Vector2(e.position.x - s.c.x, e.position.z - s.c.z); var far: float = s.r - 1.0
	if o.length() > far: o = o.normalized() * far; e.position.x = s.c.x + o.x; e.position.z = s.c.z + o.y; e.kbv = Vector3.ZERO
	var g := World.I.height(e.position.x, e.position.z, s.c.y)
	if e.position.y < g - 4.0: e.position.y = g + 1.0; e.vel = Vector3.ZERO

func _fetch(dt: float, k: int) -> void:
	## The last few sometimes hide behind something. After a while they turn up beside somebody.
	stuck = stuck + dt if s.left <= 0 and k <= LAST and s.boss == "" else 0.0
	if stuck < 18.0: return
	stuck = 9.0
	for e in Enemies.I.units:
		if not here(e) or e.shown > 0.0 or e.frozen: continue
		var up := Game.players().filter(func(p): return not p.down); if up.is_empty(): return
		var p: Node3D = up[rng.randi() % up.size()]
		for _i in 12:
			var a := rng.randf() * TAU; var q := p.global_position + Vector3(cos(a), 0, sin(a)) * 13.0; q.y = World.I.height(q.x, q.z, q.y)
			if _free(q) and _flat(q).distance_to(_flat(s.c)) < s.r - 2.0: Net.cast_all("eblink", [e.eid, q + Vector3.UP * (5.0 if e.flying else 0.0)]); break

# ------------------------------------------------------------------ places
static func _flat(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
static func _free(q: Vector3) -> bool: return not World.I.blocked(q.x, q.z, q.y) and not World.I.sea(q.x, q.z, q.y, 0.3)
func edge() -> Vector3:
	## Somewhere out there, not on top of anybody.
	var best: Vector3 = s.c; var bd := -1.0
	for _i in 24:
		var a := rng.randf() * TAU; var q: Vector3 = s.c + Vector3(cos(a), 0, sin(a)) * s.r * rng.randf_range(0.5, 0.9); q.y = World.I.height(q.x, q.z, s.c.y)
		if not _free(q): continue
		var d := 99.0; for p in Game.players(): d = minf(d, p.global_position.distance_to(q))
		if d > 15.0: return q
		if d > bd: bd = d; best = q
	return best

func site(b: int, r: float) -> Vector3:
	## A ring in this region: open, dry, not too steep, away from towns and from the hole in the hills. The first good one of many tries, or else the best.
	var hubs: Array = [Geo.arena_in(b).p] + Geo.TOWNS.filter(func(t): return t.b == b).map(func(t): return t.p); var best := World.I.stand(Geo.arena_in(b)); var least := 0.6; var wide := 190.0 if b == Geo.B.CITY else 340.0
	for _i in 160:
		var p: Vector2 = hubs[rng.randi() % hubs.size()] + Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf()); var bad := _fault(b, p, r, least)
		if bad < least: least = bad; best = Vector3(p.x, World.I.height(p.x, p.y), p.y); if bad < 0.12: break
	return best

func _fault(b: int, p: Vector2, r: float, most: float) -> float:
	## 0: perfect. Gives up as soon as it is worse than what we have.
	var w := World.I
	if p.length() > 1090.0 - r or w.biome(p.x, p.y) != b or Geo.pit(p.x, p.y) < Geo.PIT + r + 12.0 or Geo.deep(p.x, p.y) or Geo.TOWNS.any(func(t): return p.distance_to(t.p) < t.r + r): return 9.0
	var y := w.height(p.x, p.y); if y < 0.2 or w.lava(p.x, p.y): return 9.0
	for i in 9: var q := p + (Vector2.from_angle(i * TAU / 8.0) * 5.0 if i < 8 else Vector2.ZERO); if w.blocked(q.x, q.y): return 9.0      # somewhere to stand for everybody
	var bad := 0.0
	for i in 40:      # a sunflower, so every sample stands for the same area
		var q := p + Vector2.from_angle(i * 2.39996) * r * sqrt((i + 0.5) / 40.0); var h := w.height(q.x, q.y)
		bad += ((0.35 if b == Geo.B.CITY else 1.0) if w.blocked(q.x, q.y) else 0.0) + (1.2 if h < -0.3 else 0.0) + (0.6 if w.lava(q.x, q.y) else 0.0) + (0.5 if w.biome(q.x, q.y) != b else 0.0) + clampf((absf(h - y) - 7.0) / 10.0, 0.0, 1.5)
		if bad / 40.0 >= most: return bad / 40.0
	return bad / 40.0

func _shop() -> Vector3:
	## The middle of the shelves in the town where we are.
	for id in Game.poi.stock: if Game.poi.stock[id].d.b == s.b: var l: Array = Game.poi.stock[id].list; return l.reduce(func(v, e): return v + e.p, Vector3.ZERO) / l.size()
	return s.c
func spot(i: int, k: int) -> Vector3:
	## Where the i-th of k players starts. In town beside the shop, against a boss at the edge, otherwise around the middle.
	var a := TAU * i / maxf(k, 1.0) + 0.4; var at: Vector3 = s.c; var d := 5.0
	if s.boss != "": d = s.r * 0.66; a = PI * 0.5 + (i - (k - 1) * 0.5) * 0.22
	elif s.ph == "rest": at = _shop(); at += (s.c - at).limit_length(8.0) * Vector3(1, 0, 1); d = 1.8
	for t in 40:      # and a little further on if something stands there
		var q := at + Vector3(cos(a + t * 2.4), 0, sin(a + t * 2.4)) * (d + (t / 6) * 1.5); q.y = World.I.height(q.x, q.z, s.c.y)
		if _free(q): return q + Vector3.UP * 0.4
	return at + Vector3.UP * 0.4

# ------------------------------------------------------------------ everybody follows
func _sound(a: Array) -> bool: return Game.playing and not Game.practice and a.size() > 2 and a[0] is Dictionary and a[0].has_all(["ph", "c", "r", "seq", "b", "boss"]) and Floors.fits(a[1])
func _on_wave(a: Array) -> void:
	if not _sound(a): return
	if a[0].ph == "over":      # it ended before we came, or while our line was dead
		if _was.is_empty(): Game.ui.too_late()
		elif s.ph != "over": s.ph = "over"; Game.fall(int(a[1][0]), a[3] if a.size() > 3 else null)
		return
	if a.size() > 3 and Board.sane(a[3]): Game.run.merge(a[3], true)
	s = a[0]; paid = int(a[2]); Floors.put(a[1]); Game.keep_up(Floors.wave)
	var was := _was; var ph: String = was.get("ph", ""); _was = {"seq": int(s.seq), "ph": s.ph, "wave": Floors.wave}
	if was.get("seq", -1) != int(s.seq): _arrive(int(was.get("wave", 0)))
	elif ph == "fight" and s.ph == "break": _cleared()

var _was := {}                 # what we were told before that
func forget() -> void: s = {}; paid = 0; _was = {}; wall.visible = false

func _arrive(from: int) -> void:
	## Everybody goes there, with whatever still lay around. from: the wave before, 0 if there was none.
	var p := Game.player; Game.drops.bank(); Game.marks.clear()
	for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I._remove(e)
	Enemies.I.epoch += 1; Combat.I.clear()
	if Game.boss: Game.boss = null; Game.boss_changed.emit()
	if s.boss != "": Game.bosses_down.erase(s.boss); Game.my_bosses.erase(s.boss)      # the next lap pays again
	var l := Game.players(); l.sort_custom(func(a, b): return a.pid < b.pid); var at := spot(l.find(p), l.size())
	p.land(at, s.ph == "rest"); var to: Vector3 = (_shop() if s.ph == "rest" else s.c) - at; if Vector2(to.x, to.z).length() > (1.0 if s.ph == "rest" else 7.0): p.yaw = atan2(-to.x, -to.z)
	p.pitch = -0.08; Game.drops.gather(s.c if s.ph == "fight" and s.boss == "" else spot(0, 1)); for _i in 9: World.I.stream_props(at)
	Game.recompute(); Game.changed.emit()
	var news: bool = from > 0 and Floors.first(from) < Floors.first(Floors.wave)      # five new waves, with rules of their own
	if news and Floors.pays("core") and Floors.wave > paid: Game.gifted()
	Game.ui.hud.wave_in(s, news); Sfx.play("horn", -4.0)
	if Net.is_host: Net.tell(Game.bosses_down.keys())
	if from == 0: p.hp = p.max_hp      # until now nobody knew which rules are on
	if Net.is_host: Board.I.ask()
	if from == 0 and Game.run.get("ok", false) and (not Net.is_host or Floors.wave == int(Game.run.from)): Game.toast(Loc.t("You have one life"), Color("ff5a5f"), "heart", Loc.t("When everybody is down, the run is over and goes on the public Pawaboard, with your name and build.") if Game.settings.board else Loc.t("When everybody is down, the run is over."))
	Game.save(); Game.offer(2.5)

func _cleared() -> void:
	Game.offer(1.0)
	var p := Game.player; if p.down: p._get_up(0.5)
	if s.boss == "": Game.ui.hud.wave_out()

func ready() -> void:
	if resting() and not s.ready.has(Net.my_id): Sfx.play("ui", -2.0); Net.to_host("ready", [])

func pulse() -> Array: return [int(s.get("left", 0)), float(s.get("t", 0.0))]
func hear(a: Array) -> void: if not s.is_empty() and a.size() == 2: s.left = int(a[0]); s.t = float(a[1])

func hold(p: Player) -> void:
	## The ring is a wall for whoever is in it.
	if not on(): return
	var o := Vector2(p.global_position.x - s.c.x, p.global_position.z - s.c.z); var far: float = s.r - 0.8
	if o.length() <= far: return
	var n := o.normalized(); p.global_position.x = s.c.x + n.x * far; p.global_position.z = s.c.z + n.y * far
	var push := maxf(p.velocity.x * n.x + p.velocity.z * n.y, 0.0); p.velocity.x -= n.x * push; p.velocity.z -= n.y * push
	var g := World.I.height(p.global_position.x, p.global_position.z, p.global_position.y); if p.global_position.y < g: p.global_position.y = g + 0.1

func _wall() -> void:
	wall.visible = true; wall.position = s.c + Vector3.UP * 20.0; wall.scale = Vector3(s.r, 160.0, s.r)
	var c: Color = Kit.MINT if s.ph != "fight" else Geo.BIOME_COLOR[s.b].lerp(Kit.HOT, 0.45); wall.material_override.set_shader_parameter("col", c)
