class_name Comm
## Commands from the wheel (CommUi): an AI teammate does them, and people read who wants what and see where.
## Everybody hears a command from whoever gives it, and the host passes it on to the AI teammates. What they say to it comes back through answer().
## id, name on the wheel, colour
const LIST := [
	["follow", "Follow me", Color("8dffb0")], ["attack", "Attack this", Color("ff7a70")], ["goto", "Go there", Color("7fe8ff")], ["hold", "Hold here", Color("9db8ff")],
	["rescue", "Help me", Color("ff8fd0")], ["retreat", "Fall back", Color("ffb84d")], ["free", "Your own call", Color("cdb4ff")], ["boss", "Ready for boss", Color("ff9a5c")]]
const RESCUE := 4
const FAR := 120.0             # how far away you can send somebody
const CONE := 0.35             # and how far beside the crosshair a monster still is the one you mean, in radians
const LIFE := 25.0             # of a mark
const GAP := 0.35              # seconds between two commands. A few may come faster, see _may
const BURST := 3.0; const REFILL := 0.8
const TELL := 0.9              # and between two that you read about from the same person

static var now := {}           # the last command that an AI teammate heard: k, by, at, eid, st ("sent", "ack", "done", "cant"), t since that, who, why
static var last := ""          # what a short press repeats
static var purse := {}         # peer id -> [what is left, when that was, when the last one came]
static var read := {}          # peer id -> [command, monster, when], so nobody reads the same thing over and over
static var _hint_t := -9999; static var _with := 0.0

static func listen() -> void: Net.on("comm", hear)
static func clear() -> void: now = {}; purse = {}; read = {}; last = ""; _with = 0.0

static func row(k: String) -> Array:
	for q in LIST: if q[0] == k: return q
	return []

static func mates() -> Array: return Mates.I.list if Mates.I != null else []
static func company() -> bool: return not mates().is_empty() or not Game.puppets.is_empty()      # is there anybody to hear it?

static func nobody() -> void:
	## The key, with nobody there: say what it is for, and what to do about it.
	if Time.get_ticks_msec() - _hint_t < 4000: return
	_hint_t = Time.get_ticks_msec(); var why := Mates.I.can_call() if Mates.I != null else ""; Sfx.play("deny", -14.0)
	Game.toast(Loc.t("Nobody is here to take commands"), Color("ffd23f"), "c_follow", Loc.t(why) if why != "" else Loc.t("Call an AI teammate from the pause menu, or play with friends."))
	if not Game.tut.has("runkey") and Game.key("comm") == KEY_C and Game.key("run") != KEY_C: Game.did("runkey"); Game.toast(Loc.t("Sprint on / off") + ": " + Game.key_name("run"), Color("9fe8ff"))      # C was that for a long time

# ------------------------------------------------------------------ what you mean
static func look() -> Dictionary:
	## What the crosshair is on: {"eid", "at"}. eid is the monster under it or next to it, 0 for none, and at is where somebody could go.
	var p := Game.player; var o := p.cam.global_position; var d := -p.sight.z; var a := o + d * (maxf((p.center() - o).dot(d), 0.0) + 0.3)
	var h := Combat.I._ray(a, a + d * 260.0, 1 | 4 | 8 | ZenAlpaca.LAYER); var e: Enemy = h.collider.get_meta("enemy") if h and h.collider.has_meta("enemy") else null
	if e == null or e.dead: e = _beside(o, d)
	return {"eid": e.eid if e else 0, "at": _spot(p, h, d)}

static func _beside(o: Vector3, d: Vector3) -> Enemy:
	var l := []
	for e in Enemies.I.units:
		if e.dead or e.is_dummy() or e.def.has("ambush") and not e.woken: continue      # what still hides is not given away
		var to: Vector3 = e.center() - o; var far := to.length(); if far < 1.0 or far > FAR: continue
		var off := maxf(d.angle_to(to) - atan(e.hr / far), 0.0); if off < CONE: l.append([off + far * 0.0008, e])
	l.sort_custom(func(p, q): return p[0] < q[0])
	for q in l.slice(0, 6): if Combat.I._ray(o + d * Game.player.cam_dist, q[1].center(), 1).is_empty(): return q[1]
	return null

static func _spot(p: Player, h: Dictionary, d: Vector3) -> Vector3:
	## The ground there: in front of a wall, below what flies, and not in the sky.
	var me := p.global_position; var at := me + Vector3(d.x, 0.0, d.z).normalized() * 30.0
	if h: at = h.collider.get_meta("enemy").global_position if h.collider.has_meta("enemy") else h.position + (h.normal * 0.9 if h.normal.y < 0.6 else Vector3.ZERO)
	at = me + (at - me).limit_length(FAR); at.y = World.I.ground_ray(at, 1.0, 120.0)
	if World.I.sea(at.x, at.z, at.y): at.y = 0.0
	return at

static func boss_spot() -> Array:
	## [where, monster, name] of the boss that is meant: the one being fought, the marker you point at or stand at, else the closest that can be fought.
	if is_instance_valid(Game.boss) and not Game.boss.dead: return [Game.boss.global_position, Game.boss.eid, Game.boss.title()]
	if Floors.endless(): return [Vector3.INF, 0, ""]      # there they come to you
	var me := Game.player.global_position; var aim := Game.player.aim_point(); var best := [Vector3.INF, 0, ""]; var bd := INF
	for n in Game.poi.nodes.values():
		var d: Dictionary = n.d; if d.t != "beacon" or Game.boss_locked(d.boss) or Game.bosses_down.has(d.boss) or not Geo.together(d.p, me): continue
		var far: float = d.p.distance_to(me); if d.p.distance_to(aim) < 14.0: far = 0.0
		if far < bd: bd = far; best = [d.p, 0, Loc.t(Geo.BOSS_NAME.get(d.boss, ""))]
	return best

static func fallen() -> Node3D:
	## Who needs help: you, else the closest of the others.
	var p := Game.player; if p.down: return p
	var best: Node3D = null; var bd := INF
	for q in Game.crew(): var d: float = q.global_position.distance_to(p.global_position); if q.down and d < bd: bd = d; best = q
	return best

static func aim(k: String, seen := {}) -> Array:
	## [at, eid] for a command. seen: from look(), taken when the wheel opened, as nobody holds the crosshair still while they push the mouse.
	var me := Game.player.global_position
	match k:
		"attack":
			var e: Enemy = Enemies.I.by_id.get(seen.get("eid", 0)); if e == null or e.dead: seen = look(); e = Enemies.I.by_id.get(seen.eid)
			return [e.global_position, e.eid] if e else [seen.at, 0]
		"goto": return [seen.at if seen.has("at") else look().at, 0]
		"hold": return [me, 0]
		"rescue": var q := fallen(); return [q.global_position if q else me, 0]
		"boss": return boss_spot().slice(0, 2)
	return [Vector3.INF, 0]

static func order(k: String, seen := {}) -> bool:
	## From the wheel, or once more with a short press.
	last = k; var a := aim(k, seen); return send(k, a[0], a[1])

# ------------------------------------------------------------------ sending and hearing
static func _may(f: int, burst: float, gap: float) -> bool:
	## A few at once are fine, but not a hail of them.
	var t := Time.get_ticks_msec() * 0.001; var q: Array = purse.get(f, [burst, t, -9.0]); var have := minf(q[0] + (t - q[1]) * REFILL, burst); var ok: bool = have >= 1.0 and t - q[2] >= gap
	purse[f] = [have - 1.0 if ok else have, t, t if ok else q[2]]; return ok

static func send(k: String, at := Vector3.INF, eid := 0) -> bool:
	if row(k).is_empty() or not Game.playing or Game.player == null: return false
	if not _may(Net.my_id, BURST, GAP): Sfx.play("deny", -16.0); return false
	Net.send_all("comm", [k, at, eid]); _heed(Net.my_id, k, at, eid); return true

static func hear(f: int, a: Array) -> void:
	## From somebody else, perhaps with a game of another version: what makes no sense is dropped.
	if f == Net.my_id or not Game.playing or a.size() < 3 or not a[0] is String or not a[1] is Vector3 or not a[2] is int or row(a[0]).is_empty(): return
	if not a[1].is_finite() and a[1] != Vector3.INF or not Game.puppets.has(f) or not _may(f, BURST + 3.0, 0.0): return      # they count for themselves, but the net bunches things up
	_heed(f, a[0], a[1], a[2])

static func _heed(f: int, k: String, at: Vector3, eid: int) -> void:
	var l := mates()
	if not l.is_empty(): now = {"k": k, "by": f, "at": at, "eid": eid, "st": "sent", "t": 0.0, "who": l[0].pname, "why": ""}      # before they answer
	if Net.is_host: for m in l.duplicate(): Mates.I.order(m, k, at, eid, f)
	_show(f, k, at, eid)

static func _show(f: int, k: String, at: Vector3, eid: int) -> void:
	var mine := f == Net.my_id; var who := Game.peer_node(f); var col := color_of(f); var e: Enemy = Enemies.I.by_id.get(eid)
	if k in ["attack", "goto", "hold", "rescue", "boss"] and at != Vector3.INF:
		Game.marks[f] = {"p": at + Vector3.UP * 1.2, "k": "help" if k == "rescue" else k, "b": "", "t": LIFE, "o": k, "eid": eid if e else 0, "at": at, "st": "", "who": name_of(f)}; if mine: Awards.note("mark")
		Fx.shell(at + Vector3.UP * 0.15, 2.5, row(k)[2], 0.5, true)
	elif Game.marks.get(f, {}).has("o"): Game.marks.erase(f)      # it is not about that place any more
	Sfx.play("ui", -4.0, 1.4) if mine or k != "rescue" else Sfx.play("ping", -5.0)
	var t := Time.get_ticks_msec() * 0.001; var was: Array = read.get(f, ["", 0, -9.0])
	if t - was[2] < (4.0 if was[0] == k and was[1] == eid else TELL): return
	read[f] = [k, eid, t]; if who and not (mine and not mates().is_empty()): Fx.word(who.center() + Vector3.UP * 1.5, Loc.t(row(k)[1]), col.lightened(0.3), false, 1.8)
	if not mine: Game.toast(words(f, k, at, e), Color("ff7a7a") if k == "rescue" else row(k)[2], "c_" + k)

static func name_of(f: int, then := "") -> String: return Game.name_of(f) if f == Net.my_id or Net.peers.has(f) else then      # then: what they were called, when they are gone
static func color_of(f: int) -> Color: return Game.HERO_COLORS[posmod(Game.color if f == Net.my_id else Net.peers.get(f, {}).get("color", 0), Game.HERO_COLORS.size())]

static func words(f: int, k: String, at: Vector3, e: Enemy) -> String:
	## What somebody wants, for people.
	var n := Game.name_of(f); var who := Game.peer_node(f)
	match k:
		"attack": return Loc.f("{0}: attack {1}", [n, e.title()]) if e else Loc.f("{0}: attack over there", [n])
		"goto": return Loc.f("{0}: go over there", [n])
		"hold": return Loc.f("{0}: hold this spot", [n])
		"rescue":
			if who and who.down: return Loc.f("{0} needs a hand", [n])
			for q in Game.crew(): if q != who and q.down and q.global_position.distance_to(at) < 6.0: return Loc.f("{0}: help {1} up", [n, q.pname if q != Game.player else Game.pname])
			return Loc.f("{0}: cover me", [n])
		"retreat": return Loc.f("{0}: fall back to me", [n])
		"free": return Loc.f("{0}: do what you think is best", [n])
		"boss":
			if e: return Loc.f("{0} is ready for {1}", [n, e.title()])
			for q in Game.poi.nodes.values(): if q.d.t == "beacon" and q.d.p.distance_to(at) < 2.0: return Loc.f("{0} is ready for {1}", [n, Loc.t(Geo.BOSS_NAME.get(q.d.boss, ""))])
			return Loc.f("{0} is ready for a boss", [n])
	return Loc.f("{0}: follow me", [n])

# ------------------------------------------------------------------ what they say to it
static func answer(m: Node3D, key: String, args := []) -> void:
	## An AI teammate said ack_, done_ or cant_ and the command. MateTalk calls this on every screen, so that the mark and the plate of CommUi show it
	## even when it stands behind you.
	var st := key.get_slice("_", 0); var k := key.trim_prefix(st + "_"); if not st in ["ack", "done", "cant"] or now.get("k", "") != k: return
	now.st = st; now.t = 0.0; now.who = m.pname; now.why = str(args[0]) if st == "cant" and not args.is_empty() else ""
	var q: Dictionary = Game.marks.get(now.by, {}); if q.get("o", "") == k: q.st = st; if st != "ack": q.t = minf(q.t, 2.5)

static func tick(dt: float) -> void:
	## Once a frame, next to the marks.
	if not now.is_empty(): now.t += dt
	for f in Game.marks.keys():
		var q: Dictionary = Game.marks[f]; if q.get("eid", 0) == 0: continue
		var e: Enemy = Enemies.I.by_id.get(q.eid)
		if e != null and not e.dead: q.at = e.global_position; q.p = e.center() + Vector3.UP * (e.half + 0.7)
		elif q.st in ["", "ack"]: q.t = minf(q.t, 1.0); q.eid = 0      # it fell
	if Game.tut.has("comm") or not company() or Game.player.down or Game.ui_open: return
	_with += dt; if _with < 9.0: return      # not together with everything else there is to read when somebody comes
	Game.did("comm"); Game.toast(Loc.f("Hold {0} to give commands", [Game.key_name("comm")]), Color("ffd23f"), "c_follow", Loc.t("A short press repeats the last one.") if not Pad.live() else "")
