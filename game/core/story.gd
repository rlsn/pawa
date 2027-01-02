class_name Story
## Who the people behind the bosses are, told in pieces. Every run is a page of somebody's book: in each place where somebody may speak, one scene is
## played a run, one that most people in the room have not heard yet. What you have heard belongs to you and not to a world (it is kept next to your
## look), so it takes several runs to put a story together, and people remember you. The Margins (ui/margins.gd, in the museum) keeps the pieces.
##
## Everybody has a file in core/tales, see Tale. A scene:
##   at    where it is played, "<who>.<place>". Nobody speaks out of nowhere. Everything is for somebody who walks up and talks to them (chat): "door" and "dare" before they are beaten, "bow" afterwards, and
##         "talk" at any time. LADY CLAUDE is the exception: she writes in the margin and talks through her audience, whether you ask her or not.
##   say   [who, line] one after the other. Short.
##   need  what you have to have heard before
##   mood  "away" until their story has come home, "home" from then on, "any" for both
##   echo  what it is about. A run goes on with what it began with
##   first before anything else, as soon as it can be

const TALES := ["street", "sisters", "ash", "odette", "petra", "bianca", "goldie", "roxy", "valentina", "lucia", "nico", "vera", "ada", "mimi", "claude"]
static var tales: Array[Tale] = []
static var WHO := {}           # id -> who they are, see Tale
static var SCENES := {}        # id -> scene
static var ARC := {}           # scene -> the tale it is from
static var ENDS := {}          # tale -> the scene that brings it home
static var PLACE := {}         # place -> what it is called
static var BARKS := {}         # who -> {when: [line, ...]}
static var WEAR := {}          # who -> [[slot, which one, bark], ...]
static var CAST := {}          # boss type -> the file in actors/cast
static var AT := {}            # place -> the scenes that can be played there
static var KEYS := {}          # what has to be heard before somebody's END

static func wake() -> void:
	## Reads all the tales, once.
	if not tales.is_empty(): return
	for f in TALES:
		var path := "res://core/tales/%s.gd" % f; if not ResourceLoader.exists(path): continue
		var scr: GDScript = load(path); var t: Tale = scr.new() if scr and scr.can_instantiate() else null; if t == null: push_error("No tale: " + f); continue
		t.id = f; tales.append(t); var c := scr.get_script_constant_map()
		WHO.merge(c.get("WHO", {})); PLACE.merge(c.get("PLACE", {})); WEAR.merge(c.get("WEAR", {})); if c.has("END"): ENDS[f] = c.END
		for k in c.get("SCENES", {}): SCENES[k] = c.SCENES[k]; ARC[k] = f; AT.get_or_add(c.SCENES[k].at, []).append(k)
		for k in c.get("BARKS", {}): BARKS[k] = c.BARKS[k].merged(BARKS.get(k, {}))
		for k in c.get("BOSS", {}): _table(k, c.BOSS[k])
	for f in ENDS: _key(ENDS[f])
	_order = WHO.keys().filter(func(w): return WHO[w].has("hint") and SCENES.keys().any(func(k): return SCENES[k].say[0][0] == w))
static func _key(id: String) -> void:
	for k in SCENES.get(id, {}).get("need", []): if not KEYS.has(k): KEYS[k] = true; _key(k)
static func _table(t: String, b: Dictionary) -> void:
	## What a boss is and does, for the tables of Boss. A guest is no world boss: it has no place of its own, no perk, and does not count.
	if b.has("file"): CAST[t] = b.file
	if b.get("guest", false):
		Geo.GUEST[t] = {"boss": t, "p": Vector2.ZERO, "y": 0.0, "b": 0, "r": b.get("r", 44.0)}
		for q in [[Boss.INFO, {"r": 1.6, "h": 2.4, "sp": 15.0}], [Boss.INK, [Barrage.PEARL, 0, 2]], [Boss.AMMO, ["card", 0]], [Boss.COUNTER, {}], [Boss.SHARED, []], [Boss.CREW, [[], [], []]]]: q[0][t] = q[1]
	for q in [["acts", Boss.ACTS], ["ink", Boss.INK], ["ammo", Boss.AMMO], ["info", Boss.INFO], ["counter", Boss.COUNTER], ["crew", Boss.CREW], ["tune", Boss.TUNE], ["anger", Boss.ANGER]]: if b.has(q[0]): q[1][t] = b[q[0]]
	var lent: Array = b.get("shared", []).filter(func(a): return _base("_a_" + a)); if not lent.is_empty(): Boss.SHARED[t] = lent      # a partner can only borrow what every boss knows how to do
static func tale(f: String) -> Tale:
	for t in tales: if t.id == f: return t
	return null
static var _order := []
static func order() -> Array: return _order      # who has a page in The Margins

static var got := {}           # scene -> how often you have heard it
static var n := {}             # what else they remember of you: "margot" fights, "margot_lost", "lost" runs
static var page := {}          # this run, the host's for everybody: {after: {tale: true}, now: {tale: true}, said: {place: scene}, x: what a tale keeps, near: who stands where}
static var theirs := {}        # player -> what they have heard
static var quiet := 0.0        # seconds since somebody last said something
static var _tick := 0.0
static var _votes := {}        # who has heard enough
static var _turn := 0          # what was still to be said before that is not said any more
static var here := {}          # who stands around: id -> Visitor
static var _due := ""          # a scene that has been called for and has not begun
static var _dared := ""        # host: who has just been challenged
static var _cut := false       # whoever has beaten you need not go on

# ------------------------------------------------------------------ what is kept
static func pack() -> Dictionary: return {"got": got, "n": n}
static func recall(d) -> void:
	wake(); got = {}; n = {}; if not d is Dictionary: return
	for q in [["got", got], ["n", n]]:
		var from = d.get(q[0]); if not from is Dictionary: continue
		for k in from: if k is String and k.length() < 32 and (from[k] is float or from[k] is int) and is_finite(from[k]) and from[k] > 0 and (q[0] == "n" or SCENES.has(k)): q[1][k] = int(from[k])
static func note(k: String) -> void: if not Game.practice: n[k] = n.get(k, 0) + 1

static func begin() -> void:
	## A new page.
	wake(); _wipe(); page = {"after": {}, "now": {}, "said": {}, "x": {}, "near": {}}; quiet = 0.0; _votes.clear(); _due = ""; _dared = ""; _cut = false
	for f in ENDS:
		if not got.has(ENDS[f]): continue
		var left := SCENES.keys().any(func(k): return ARC[k] == f and mood_of(k) == "away" and not got.has(k)) or tales.any(func(t): return t.waits(f)); if not left or randi() % 2 == 0: page.after[f] = true
static func open(d) -> void:
	## From the save, or from the host.
	if not d is Dictionary or not d.get("said") is Dictionary: return
	begin(); page.after = {}
	for q in ["after", "now"]: if d.get(q) is Dictionary: for f in d[q]: if ENDS.has(f): page[q][f] = true
	for k in d.said: if k is String and SCENES.has(d.said[k]) and SCENES[d.said[k]].at == k: page.said[k] = d.said[k]
	if d.get("x") is Dictionary: for k in d.x: if k is String and k.length() < 32 and _fair(d.x[k]): page.x[k] = d.x[k]
	if d.get("near") is Dictionary: for w in d.near: if WHO.has(w) and d.near[w] is Array and d.near[w].size() == 4 and _fair(d.near[w]) and (str(d.near[w][3]) == "" or Geo.GUEST.has(str(d.near[w][3]))): page.near[w] = d.near[w]
static func _fair(v) -> bool: return v is bool or (v is float or v is int) and is_finite(v) or v is String and v.length() < 64 or v is Array and v.size() <= 12 and v.all(func(q): return not q is Array and _fair(q))
static func _wipe() -> void:
	for t in tales: t.clear()
	for w in here.keys(): if is_instance_valid(here[w]): here[w].queue_free()
	here.clear()
static func clear_all() -> void: _wipe()

## What a tale remembers for the rest of this run: numbers, words, or a list of up to twelve of them. The host writes it, everybody can read it.
static func x(k: String, d = 0): return page.get("x", {}).get(k, d)
static func put(k: String, v) -> void: if Net.is_host: Net.cast_all("tell", ["", "x", [k, v]])

# ------------------------------------------------------------------ which one
static func mood_of(k: String) -> String: return SCENES[k].get("mood", "away")
static func home(f: String) -> bool: return page.get("now", {}).has(f) or page.get("after", {}).has(f)
static func on() -> bool: return Game.playing and not Game.practice and not Floors.endless()
static func said(at: String) -> bool: return page.get("said", {}).has(at)
static func knows(k: String) -> bool: return got.has(k)
static func _room() -> Array:
	## What everybody in the room has heard.
	var l := [got]; if Net.online: for id in Net.peers: l.append(theirs.get(id, {}))
	return l
static func pick(at: String, all := _room()) -> String: return _best(AT.get(at, []), all)      # the scene for this place, or "" when there is none
static func _best(l: Array, all: Array) -> String:
	## It has to make sense to half of the room at least.
	var best := []; var most := -1.0; var themes: Array = page.get("said", {}).values().map(func(k): return [ARC[k], SCENES[k].get("echo", "")])
	var push := 5.0 if randf() < 0.7 else 0.0      # mostly what leads to the end of their story, but not always, or it would be the same way every time
	for k in l:
		var s: Dictionary = SCENES[k]; if mood_of(k) != "any" and (mood_of(k) == "home") != home(ARC[k]): continue
		var able := all.filter(func(h): return s.get("need", []).all(func(q): return h.has(q))).size(); if able * 2 < all.size() or not tale(ARC[k]).can(k): continue
		var fresh := all.filter(func(h): return not h.has(k) and s.get("need", []).all(func(q): return h.has(q))).size()      # to whom it is new, and makes sense
		if fresh == 0 and ENDS.get(ARC[k], "") == k: continue      # that happens once
		var worth := fresh * 10.0 + (3.0 if fresh > 0 and s.has("echo") and [ARC[k], s.echo] in themes else 0.0) + (push if fresh > 0 and KEYS.has(k) else 0.0) + (1000.0 if s.get("first", false) and fresh > 0 else 0.0)
		if worth > most: most = worth; best = [k]
		elif worth == most: best.append(k)
	return best.pick_random() if not best.is_empty() else ""

static func cue(at: String, wait := 0.0) -> String:
	## Host only: a scene for this place, once a run. Everybody hears the same one, after so many seconds.
	if not Net.is_host or not on() or said(at): return ""
	var id := pick(at); if id != "": Net.cast_all("talk", [id, wait])
	return id
static func calm(secs := 45.0) -> bool:
	## Host: nothing is going on, and nobody has said anything for a while. The moment for something on the road.
	return on() and quiet > secs and not is_instance_valid(Game.boss) and not Game.player.down and Game.player.fire_t > 5.0 and Game.player.hurt_t > 5.0 and not Game.ui_open and not Game.ui.talk.busy()
static func in_biome(b: int) -> bool: var p := Game.player.global_position; return World.I.biome(p.x, p.z, p.y) == b

static func heard(from: int, a: Array) -> void:
	if a.is_empty() or not a[0] is String or not SCENES.has(a[0]) or not (from == Net.host_id or from == Net.my_id) or not Game.playing: return
	var id: String = a[0]; page.get_or_add("said", {})[SCENES[id].at] = id; quiet = 0.0; _due = id; if SCENES[id].at.ends_with(".lost"): _votes.clear(); _cut = false
	var f: String = ARC[id]; if ENDS.get(f, "") == id: page.get_or_add("now", {})[f] = true
	var wait := clampf(a[1], 0.0, 10.0) if a.size() > 1 and a[1] is float else 0.0; var turn := _turn; Game.later(wait, func(): if turn == _turn and Game.playing: play(id))
	tale(f).heard(id)

static func play(id: String) -> void:
	## Says it here, and keeps it.
	var fresh := not got.has(id); quiet = 0.0; if _due == id: _due = ""
	_keep(id); Game.ui.talk.scene(SCENES[id].say, fresh and got.has(id))
static func _keep(id: String) -> void:
	## A friend may be further than you. What you could not have understood is not yours yet.
	if Game.practice or not SCENES[id].get("need", []).all(func(q): return got.has(q)): return
	got[id] = got.get(id, 0) + 1; Game.save_me(); Net.send_all("tale", [got.keys()])
static func hear_tale(from: int, a: Array) -> void:
	if a.is_empty() or not a[0] is Array: return
	theirs[from] = {}; for k in a[0].slice(0, 900): if k is String and SCENES.has(k): theirs[from][k] = 1
static func tell(id: int) -> void: if not Game.practice: Net.send_to(id, "tale", [got.keys()])

static func secs(id: String) -> float: return SCENES[id].say.reduce(func(t, l): return t + time_of(Loc.t(l[1])), 0.0) if SCENES.has(id) else 0.0
static func time_of(s: String) -> float: return 1.5 + s.length() * (0.055 if Loc.lang == "en" else 0.12)      # to read it, and not to wait for it
static func bark(who: String, k: String) -> bool:
	## Something short, if nobody is talking. Everybody hears what is meant for them.
	var t := tale_of(who); if t and home(t.id) and BARKS.get(who, {}).has("h_" + k): k = "h_" + k      # as they are now
	var l: Array = BARKS.get(who, {}).get(k, []); if l.is_empty() or Game.ui.talk.busy(): return false
	Game.ui.talk.scene([[who, l.pick_random()]], false); quiet = 0.0; return true
static func remark(who: String) -> String:
	## What there is to say about you.
	for q in WEAR.get(who, []): if Game.look[q[0]] == q[1]: return q[2]
	if Game.puppets.size() > 0: return "many"
	return "plain" if Game.look.slice(0, 5).all(func(i): return i == 0) else ""

# ------------------------------------------------------------------ messages of their own
static func ask(f: String, op: String, a := []) -> void: Net.to_host("ask", [f, op, a])      # -> Tale.ask on the host
static func tell_all(f: String, op: String, a := []) -> void: if Net.is_host: Net.cast_all("tell", [f, op, a])      # -> Tale.tell on every screen
static func on_ask(from: int, a: Array) -> void:
	if not Net.is_host or not _sound(a) or not Game.playing: return
	if a[0] == "":
		if a[1] != "end": _dare(a[1], from, a[2][0] if a[2].size() == 1 else null)
		elif a[2].size() == 1 and a[2][0] is String and ENDS.values().has(a[2][0]) and not said(SCENES[a[2][0]].at): Net.cast_all("talk", [a[2][0], 0.0])
		return
	var t := tale(a[0]); if t: t.ask(from, a[1], a[2])
static func on_tell(_from: int, a: Array) -> void:
	if not _sound(a) or not Game.playing: return
	var t := tale(a[0]) if a[0] != "" else null
	if t: t.tell(a[1], a[2])
	elif a[0] != "": return
	elif a[1] == "x" and a[2].size() == 2 and a[2][0] is String and _fair(a[2][1]): page.get_or_add("x", {})[a[2][0]] = a[2][1]
	elif a[1] == "waits" and a[2].size() == 1 and WHO.has(a[2][0]): Game.toast(Loc.f("{0} is waiting in the arena", [Loc.t(WHO[a[2][0]].n)]), WHO[a[2][0]].c, "", Loc.t("Talk to her if you want a fight. Nobody has to."))
	elif a[1] == "near" and a[2].size() == 2 and WHO.has(a[2][0]):
		if a[2][1] is Array and a[2][1].size() == 4: page.get_or_add("near", {})[a[2][0]] = a[2][1]
		else: page.get_or_add("near", {}).erase(a[2][0])
static func _sound(a: Array) -> bool: return a.size() == 3 and a[0] is String and a[1] is String and a[2] is Array

# ------------------------------------------------------------------ people who stand around
static var _known := {}
static func _base(m: String) -> bool:
	if _known.is_empty(): for q in (Boss as Script).get_script_method_list(): _known[q.name] = true
	return _known.has(m)
static func visit(who: String, at: Vector3, boss := "") -> void:
	## Host: somebody waits at this place and can be talked to. With a boss type they can be challenged as well.
	at = _free(who, at); Net.cast_all("tell", ["", "near", [who, [at.x, at.y, at.z, boss]]])
static func _free(who: String, at: Vector3) -> Vector3:
	## Nobody stands inside somebody else: a step or two aside if the place is taken.
	var l: Dictionary = page.get("near", {}); var q := at
	for i in 17:
		if not l.keys().any(func(w): return w != who and Vector3(l[w][0], l[w][1], l[w][2]).distance_to(q) < 1.8): return q
		var a := i * TAU / 8.0; var d := 2.4 + 2.4 * float(i >= 8); var x := at.x + cos(a) * d; var z := at.z + sin(a) * d; var h := World.I.height(x, z, at.y)
		if absf(h - at.y) < 3.0 and not World.I.blocked(x, z, at.y): q = Vector3(x, h, z)
	return q
static func by(p: Vector3, r0 := 6.0, r1 := 16.0) -> Vector3:
	var q := Enemies.I._spot(p, r0, r1); if not q.is_finite(): q = Enemies.I._spot(p, r1, r1 * 2.5)
	return q if q.is_finite() else p      # somewhere to stand near a place
static func leave(who: String) -> void: if Net.is_host and page.get("near", {}).has(who): Net.cast_all("tell", ["", "near", [who, 0]])
static func _people() -> void:
	var l: Dictionary = page.get("near", {}) if on() else {}
	for w in here.keys():
		if l.has(w) and is_instance_valid(here[w]) and here[w].spot == l[w] and Game.player.global_position.distance_to(here[w].global_position) < 320.0: continue      # or they have gone somewhere else
		if is_instance_valid(here[w]): here[w].go()
		here.erase(w)
	var me := Game.player.global_position
	for w in l: if not here.has(w) and me.distance_to(Vector3(l[w][0], l[w][1], l[w][2])) < 280.0: var v := Visitor.new(); v.who = w; v.spot = l[w]; v.duel = str(l[w][3]); v.position = Vector3(l[w][0], l[w][1], l[w][2]); World.I.get_parent().add_child(v); here[w] = v
static func chat(who: String) -> void:
	## Between you and them: nobody else in the room has to listen. Nobody in this story speaks unless somebody talks to them (or between two halves of a fight).
	var had: Array = page.get_or_add("chat_" + who, []); var id := topic(who, had); page["met_" + who] = true
	if id == "": _small(who); return
	had.append(id); if ENDS.get(ARC[id], "") == id: ask("", "end", [id])      # that is for everybody
	else: play(id)
static func topic(who: String, had: Array) -> String:
	## What they tell you next, or "" when that was enough for a run. What builds on something they have only just told you has to wait for the next one.
	var t := tale_of(who); var won: bool = beaten(who); var just := had.duplicate(); for w in WHO: just.append_array(page.get("chat_" + w, []))      # two sisters are one story
	var l: Array = AT.get(who + ".talk", []).duplicate(); for at in (["bow"] if won else ["door", "dare"]): l.append_array(AT.get(t.place(who, at), []))
	if who in ["mira", "noor"] and here.has(who) and here[who].duel == "sisters": l = AT.get("mira.dare", []).duplicate()
	elif who in ["mira", "noor"] and int(x("beat_sisters")): l.append_array(AT.get("sisters.bow", []))
	var id := _best(l.filter(func(q): return not q in had and not SCENES[q].get("need", []).any(func(k): return k in just) and (had.size() < CHATS or not got.has(q))), [got]) if had.size() < CHATS * 2 else ""
	return "" if id == "" or had.size() >= CHATS and got.has(id) else id
const CHATS := 3               # so many things somebody has to tell a run, and as many again if they are new to you
static func beaten(who: String) -> bool:
	## Have you been through a fight with them in this run?
	return int(x("beat_" + who)) > 0
static func _small(who: String) -> void:
	## Nothing new. So they remark on something, each thing once a run.
	var all: Dictionary = BARKS.get(who, {}); var had: Array = page.get_or_add("small_" + who, []); var l := [remark(who)]
	for b in Game.bosses_down: l.append("fell_" + b)
	for w in SEAT: if int(x("beat_" + w)) > 0: l.append("fell_" + SEAT[w])
	if n.get(who + "_lost", 0) > 0: l.append("grave")
	var next := Game.next_boss(); if next.has("boss"): l.append("tip_" + next.boss)
	l = l.filter(func(q): return q != "" and all.has(q) and not q in had); var k: String = l.pick_random() if not l.is_empty() and randf() < 0.6 else "busy"; had.append(k); bark(who, k)

## Whoever lives in the region of a boss: they walk about there, and fight if you ask them to, at the level you have come to (Floors.front). No perk, and nobody has to.
const SEAT := {"ash": "oldgrowth", "odette": "headhunter", "petra": "meltdown", "bianca": "abszero", "roxy": "bluescreen", "vera": "terms", "ada": "legacy"}
## Whoever was a part of a boss. Once it has fallen they wait where it stood, for anybody who wants to fight them. Nobody has to.
const BEHIND := {"margot": "hoa", "mira": "hermit", "noor": "innerpeace", "goldie": "burnrate", "valentina": "algorithm", "mimi": "deepfake"}
const SETTLES := 4.0           # seconds until they come out of what is left of it
static var _dust := 0.0
const AWAY := 62.0             # so far from the circle of that boss, at least
static func _settle() -> void:
	## Host: everybody is where they belong. Whoever you ran away from, or who has beaten you, is back at their place and waits.
	if is_instance_valid(Game.boss) or _dared != "": return
	var near: Dictionary = page.get("near", {}); var d = x("duel")
	if d is Array and d.size() == 5:
		put("duel", 0); if not SEAT.has(d[4]) and not BEHIND.has(d[4]) and not near.has(d[0]): visit(d[0], Vector3(d[1], d[2], d[3]), str(d[4])); if str(d[4]) == "sisters": visit("noor", Vector3(d[1] + 2.4, d[2], d[3] + 0.6)); return
	for w in SEAT:
		if near.has(w) or not WHO.has(w): continue
		var h = x("seat_" + w); var q := Vector3(h[0], h[1], h[2]) if h is Array else _seat(Geo.arena(SEAT[w]))
		if not h is Array: put("seat_" + w, [q.x, q.y, q.z])
		visit(w, q, "" if beaten(w) else w); return      # one at a time
	if _dust > 0.0: return
	for w in BEHIND:
		if near.has(w) or not WHO.has(w) or not Game.bosses_down.has(BEHIND[w]) or tale_of(w).busy(w): continue
		var h = x("seat_" + w); if h is Array: visit(w, Vector3(h[0], h[1], h[2]), "" if beaten(w) else w); return
		var q := _beside(World.I.stand(Geo.arena(BEHIND[w]))); put("seat_" + w, [q.x, q.y, q.z]); visit(w, q, "" if beaten(w) else w); if not beaten(w): Net.cast_all("tell", ["", "waits", [w]])
		return
static func _beside(mid: Vector3) -> Vector3:
	## In a circle on free ground, and so far from the sign in its middle that they never walk up to it: it would speak first.
	for i in 24:
		var g := i * 2.4; var d := Visitor.WIDE + 6.0 + i * 0.25; var q := Vector3(mid.x + cos(g) * d, mid.y, mid.z + sin(g) * d); q.y = World.I.height(q.x, q.z, mid.y)
		if absf(q.y - mid.y) < 3.0 and not World.I.blocked(q.x, q.z, q.y) and not World.I.sea(q.x, q.z, q.y): return q
	return mid
static func _seat(a: Dictionary) -> Vector3:
	## Somewhere in the same region, on ground that is flat enough to fight on, and away from its boss.
	var mid := World.I.stand(a); var best := mid; var most := -1.0
	for i in 60:
		var g := randf() * TAU; var r: float = a.r + AWAY + 110.0 * randf(); var v := Vector3(mid.x + cos(g) * r, mid.y, mid.z + sin(g) * r); v.y = World.I.height(v.x, v.z, mid.y)
		if Geo.where(v + Vector3.UP) != Geo.where(mid + Vector3.UP) or World.I.biome(v.x, v.z, v.y) != a.b or World.I.sea(v.x, v.z, v.y) or World.I.blocked(v.x, v.z, v.y) or Enemies.I.in_town(v): continue
		var ok := 0; for d in [6.0, 14.0, 24.0]: for k in 8: var x0: float = v.x + cos(k * TAU / 8.0) * d; var z0: float = v.z + sin(k * TAU / 8.0) * d; ok += int(absf(World.I.height(x0, z0, v.y) - v.y) < d * 0.35 + 0.5 and not World.I.blocked(x0, z0, v.y) and not World.I.sea(x0, z0, v.y))
		var worth := ok - r * 0.02; if worth > most: most = worth; best = v
		if ok >= 23: break
	return best
static func _dare(who: String, from := 0, at = null) -> void:
	var q = page.get("near", {}).get(who); if not q is Array or str(q[3]) == "" or is_instance_valid(Game.boss) or _dared == who: return
	var p := Vector3(q[0], q[1], q[2]); var by_whom := Game.peer_node(from) if from != 0 else null; if from != 0 and (not is_instance_valid(by_whom) or by_whom.down or by_whom.global_position.distance_to(p) > 26.0): return
	if at is Vector3 and at.is_finite() and at.distance_to(p) < 16.0: p = at      # they walk about
	_dared = who; var turn := page; put("duel", [who, q[0], q[1], q[2], q[3]])
	Game.later(0.5, func():
		_dared = ""; if page != turn or not on() or is_instance_valid(Game.boss): return
		leave(who); if str(q[3]) == "sisters": leave("noor")
		Enemies.I.spawn("boss:" + str(q[3]), p, float(Floors.front())))

# ------------------------------------------------------------------ enough
static func skippable() -> bool:
	if _votes.has(Net.my_id) or not (Game.ui.talk.busy() or _due != ""): return false
	return is_instance_valid(Game.boss) and Game.boss is Persona and Game.boss.safe() or Game.playing and Game.all_down() and lament() > 0.0
static func skip() -> bool:
	## Everybody on their feet has to want it.
	if not skippable(): return false
	_turn += 1; if _due != "": _keep(_due); _due = ""      # it counts, you just did not want to hear it now
	Game.ui.talk.hush(); Net.cast_all("skip", []); return true
static func vote(from: int) -> void:
	_votes[from] = 1; if Game.playing and Game.all_down(): _cut = Game.players().all(func(p): return _votes.has(p.pid)); return
	var b := Game.boss; if not Net.is_host or not b is Persona: return
	if Game.players().all(func(p): return p.down or _votes.has(p.pid)): b.hurry()
static func recount() -> void: _votes.clear()

# ------------------------------------------------------------------ now and then
static func step(dt: float) -> void:
	quiet += dt; for t in tales: t.step(dt)
	_tick -= dt; if _tick > 0.0: return
	_tick = 0.5; _dust -= 0.5; _people(); if not on() or Game.ended: return
	if Net.is_host: _settle()
	for t in tales: t.tick()
static func lament() -> float:
	## Seconds LADY CLAUDE takes to say that she has beaten you. The run is not over before that.
	return minf(2.0 + secs(page.said["claude.lost"]), 11.5) if not _cut and is_instance_valid(Game.boss) and Game.boss is Lady and said("claude.lost") else 0.0
static func fell(b: Boss) -> void:
	## Host: somebody has beaten it.
	_dust = SETTLES; if not on(): return
	if Geo.GUEST.has(b.type):
		put("duel", 0); put("beat_" + b.type, int(x("beat_" + b.type)) + 1)
		if SEAT.has(b.type): put("seat_" + b.type, [b.arena.x, b.arena.y, b.arena.z])      # and there they stay
		elif BEHIND.has(b.type): pass      # they have a place already
		elif b is Persona and b.type != "sisters": stay(b, b.who)
	for t in tales: t.fell(b)
static func stay(b: Boss, who: String) -> void: var at := b.arena; var run := page; Game.later(3.0, func(): if page == run and on(): visit(who, by(at, 5.0, 11.0)))      # whoever is beaten can be talked to afterwards
static func lost() -> void:
	## The run is over.
	note("lost"); var b: Boss = Game.boss if is_instance_valid(Game.boss) else null; if b is Persona and b.human(): note(b.who + "_lost")
	for t in tales: t.lost(b)

static func offer(p: Player, d: float, near: Dictionary) -> Dictionary:
	if p.down or not on(): return near
	for w in here:
		if not is_instance_valid(here[w]): continue
		var q: float = here[w].global_position.distance_to(p.global_position)
		if q < minf(d, 3.6) and not is_instance_valid(Game.boss): d = q; near = {"talk": w, "text": Loc.t("Answer the radio") if w == "thea" else Loc.f("Challenge {0}" if here[w].duel != "" and page.has("met_" + w) else "Talk to {0}", [Loc.t(here[w].title())])}
		else: continue
		if here[w].duel != "" and page.has("met_" + w): near["sub"] = Boss.advice(here[w].duel)
	for t in tales: near = t.offer(p, d, near)
	return near
static func use(near: Dictionary) -> bool:
	for t in tales: if t.use(near): return true
	if not near.has("talk") or not here.has(near.talk): return false
	var ready: bool = here[near.talk].duel != "" and page.has("met_" + near.talk)
	if not ready: tale_of(near.talk).talk(near.talk)
	elif not Game.ui.talk.busy(): Net.to_host("ask", ["", near.talk, [here[near.talk].global_position]])
	return true
static func tale_of(who: String) -> Tale:
	## The one whose file they are in.
	for t in tales: if (t.get_script() as GDScript).get_script_constant_map().get("WHO", {}).has(who): return t
	return null
