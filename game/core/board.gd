class_name Board
extends Node
## The Pawaboard: how far people got in the endless waves of Ascension 10. The room server keeps it (server.js).
## A run gets a ticket when it begins. When it is over, everybody who was there hands it in with the names and final builds of all, and the server
## makes one entry of that. What could not be sent waits in me.json and goes out the next time somebody sees the title.

const LATEST := 26             # the wave where the lift arrives. Later the server gives no tickets
static var I: Board
static var mine := {"due": [], "runs": []}      # results still to be sent, and the runs you were in. Kept in me.json
static var loud := not Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--play="))      # playtests are not runs

var last := {}                 # the run that just ended: {wave, run, cards: {peer: card}}
var state := ""                # what became of it: sending | done | off | old | cheat | none | later | no
var rank := 0                  # its place, 0 when it did not make it
var asking := false
var busy := {}                 # tickets on their way

func _init() -> void: I = self
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Net.on("card", func(f, a): if not last.is_empty() and not a.is_empty() and a[0] is Dictionary and last.cards.size() < 8: last.cards[f] = a[0]; _note())

# ------------------------------------------------------------------ a run
static func begin(wave: int) -> Dictionary: return {"tok": "", "from": wave, "t": 0.0, "ok": true, "cheat": false, "lives": false, "fly": false}      # its ticket, the first wave (0 on the map), seconds in the waves, whether it counts, whether a cheat was ever used in it, and whether it has unlimited lives and unlimited jumps now
static func sane(r) -> bool: return r is Dictionary and r.get("tok") is String and r.tok.length() < 80 and r.get("from") is int and r.get("t") is float and is_finite(r.t) and ["ok", "cheat", "lives", "fly"].all(func(k): return r.get(k) is bool)
static func shared() -> Dictionary:
	## What everybody in the room has in common.
	var r := Game.run; return {"tok": str(r.get("tok", "")), "from": int(r.get("from", 1)), "t": float(r.get("t", 0.0)), "ok": r.get("ok", true) == true, "cheat": r.get("cheat", false) == true, "lives": r.get("lives", false) == true, "fly": r.get("fly", false) == true}.merged({"mate": true} if r.get("mate", false) else {}).merged({"cans": Mate.fair_cans(r.cans)} if r.has("cans") else {})      # cans: what an AI teammate that was sent home had left
static func kept() -> Dictionary:
	## And what a save has on top: whether it was in the middle of a wave, and how you were doing.
	if Game.run.is_empty(): return {}
	var r := shared(); var p := Game.player; if Game.run.get("over", false): r["over"] = true
	if Waves.I and Waves.I.on() and p:
		if Waves.I.s.ph == "fight" or Waves.I.s.ph == "break" and Waves.I.s.boss == "": r["fight"] = 1 if Waves.I.s.ph == "fight" else 2; r["hp"] = 0.0 if p.down else clampf(p.hp / p.max_hp, 0.0, 1.0)
	elif Game.run.has("fight"): r["fight"] = Game.run.fight; r["hp"] = Game.run.get("hp", 1.0)
	return r
static func card() -> Dictionary:
	## You, as the others will see you. Without a name if you would rather not be on it.
	var use := {}; for p in Game.powers: for s in p.slots: s = Mods.base(s); if Game.own.has(s): use[s] = Game.own[s].duplicate()
	var c := {"name": Game.pname if Game.settings.board else "", "color": Game.color, "powers": Game.powers.map(func(p): return p.to_save().duplicate(true)), "perks": Game.perks.duplicate(), "own": use, "hearts": roundi(Game.hearts), "kills": int(Game.stats.kills), "best": clampf(Game.stats.best, 0.0, 1e300)}
	for p in c.powers: p.slots = p.slots.map(Mods.base)      # what you built, not how much of it is left
	if JSON.stringify(c).length() > 11000: c.own = {}      # the server takes no more
	return c

func ask() -> void:
	## A ticket for this run, as early as the server answers.
	var r := Game.run
	if asking or not loud or not r.get("ok", false) or r.get("mate", false) or r.get("tok", "") != "" or Floors.wave > LATEST or not Net.online and not Game.settings.board: return
	asking = true; _call("/run", {"wave": Floors.wave}, func(d):
		asking = false; if not d.get("run") is String or not is_same(r, Game.run) or r.tok != "": return
		r.tok = d.run; Game.save(); if Net.is_host and Waves.I.on(): Waves.I._tell())

func fallen(w: int, c: Dictionary) -> void:
	last = {"wave": w, "run": shared(), "cards": {Net.my_id: c}}; rank = 0; var tok: String = last.run.tok
	state = "cheat" if last.run.cheat else "mate" if last.run.get("mate", false) else "old" if not last.run.ok else ("off" if not Game.settings.board else ("none" if tok == "" else "sending"))
	if tok != "": mine.runs.push_front(id_of(tok)); mine.runs = mine.runs.slice(0, 60)
	if state != "sending": return
	_note(); busy[tok] = true; await get_tree().create_timer(1.5 if Net.is_host else 3.0, true, false, true).timeout; busy.erase(tok); _send(tok)      # by then the others have shown their builds

func _note() -> void:
	## Written down before it is sent, so that nothing is lost when the game is closed or the line is dead.
	if state != "sending": return
	var tok: String = last.run.tok; mine.due = mine.due.filter(func(d): return d.run != tok).slice(-9)
	mine.due.append({"run": tok, "wave": last.wave, "from": last.run.from, "time": int(last.run.t), "v": Net.version(), "players": last.cards.values(), "to": Lobby.address()}); Game.save_me()

func _send(tok: String) -> void:
	var l: Array = mine.due.filter(func(d): return d.run == tok); if l.is_empty() or busy.has(tok) or not loud: return
	var card: Dictionary = l[0].duplicate(); card.erase("to"); busy[tok] = true; _call("", card, func(d):
		busy.erase(tok); var now: bool = last.get("run", {}).get("tok", "") == tok; var failed: bool = d.get("error", "") in ["net", "busy"]
		if not failed: mine.due = mine.due.filter(func(q): return q.run != tok); Game.save_me()
		if now: state = "later" if failed else ("no" if d.has("error") else "done"); rank = int(d.get("rank", 0)))

func retry() -> void:
	if not Game.settings.board: mine.due = []; return
	for d in mine.due.duplicate(): if d.get("to", Lobby.address() if Net.custom() == "" else "") == Lobby.address(): _send(d.run)      # only the server that signed its ticket takes it: the others wait until you are back there

static func id_of(tok: String) -> String: return tok.get_slice(".", 0)
static func remember(d) -> void:
	if not d is Dictionary: return
	if d.get("runs") is Array: mine.runs = d.runs.filter(func(k): return k is String).slice(0, 60)
	if d.get("due") is Array: mine.due = d.due.filter(func(q): return q is Dictionary and q.get("run") is String).slice(0, 10)

# ------------------------------------------------------------------ the server
func list(cb: Callable) -> void: _call("", null, cb)
func entry(id: String, cb: Callable) -> void: _call("/" + id.uri_encode(), null, cb)

func _call(path: String, body, cb: Callable) -> void:
	## Calls back with what the server said, or {"error": "net"}. Sent as plain text, so browsers do not ask for leave first.
	var h := HTTPRequest.new(); h.timeout = 8.0; h.accept_gzip = false; h.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(h)
	h.request_completed.connect(func(res, _code, _hd, b):
		h.queue_free(); var j := JSON.new(); var good: bool = res == HTTPRequest.RESULT_SUCCESS and j.parse(b.get_string_from_utf8()) == OK and j.data is Dictionary; cb.call(j.data if good else {"error": "net"}))
	if h.request(Lobby.address().trim_suffix("/rooms") + "/board" + path, [], HTTPClient.METHOD_GET if body == null else HTTPClient.METHOD_POST, "" if body == null else JSON.stringify(body)) != OK: h.queue_free(); cb.call_deferred({"error": "net"})

static func num(d: Dictionary, k: String) -> float: var v = d.get(k, 0); return float(v) if (v is float or v is int) and is_finite(v) else 0.0
static func player(p) -> Dictionary:
	## One player of an entry, with only what this version of the game knows. Entries stay for a long time, and modules come and go.
	if not p is Dictionary: p = {}
	var out := {"name": str(p.get("name", "")), "color": posmod(int(num(p, "color")), Game.HERO_COLORS.size()), "hearts": int(num(p, "hearts")), "kills": int(num(p, "kills")), "best": num(p, "best"), "perks": [], "powers": []}
	if p.get("perks") is Array: out.perks = p.perks.filter(func(k): return k is String and Game.PERKS.has(k))
	var own: Dictionary = p.own if p.get("own") is Dictionary else {}; var has_filing: bool = "filing" in out.perks
	if p.get("powers") is Array: for q in p.powers.slice(0, 2):
		var w := Game.fair_power(q); if w.is_empty(): continue
		w["grow"] = {}; for s in w.slots: if own.get(s) is Array: w.grow[s] = Mods.word(s, own[s].filter(func(k): return k is String and Mods.can_merge(s, k)))
		out.powers.append(w)
	for i in out.powers.size(): var f := Power.new(out.powers[i].pot, out.powers[i].slots); f.tidy = has_filing; if out.powers.size() == 2: f.other = out.powers[1 - i].slots; out.powers[i]["rech"] = BuildUi._span(f.clock().slice(2))
	return out
