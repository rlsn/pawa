extends Node
## Room-based co-op over one WebSocket. The server only relays; one player's client is the
## authority for monsters and loot. If that player leaves or stalls, the server promotes another.
## Offline, this node is its own host, so solo and co-op run the same code.

signal joined
signal locked(code: String)      # that room wants a password
signal lost(reason: String)
signal peer_in(id: int)
signal peer_out(id: int)
signal host_changed
signal woke                        # we were asleep (a hidden tab) and are awake again
signal gave_up(reason: String)     # could not get back into the room

var ws: WebSocketPeer
var online := false
var connecting := false
var is_host := true
var my_id := 1
var host_id := 1
var room := ""
var title := ""                    # what the room is called
var world := ""                    # which world is played there, see Game.world
var asc := 0                       # its ascension level, fixed when it was made
var pass_word := ""                # what we got in with, for the invite link. Never saved
var peers := {}                    # id -> {name, color}
var ping_ms := 0
signal ponged
var bytes_out := 0
var bytes_in := 0
var _h := {}
var _hello := {}
var _mine := ""                    # the world we want to open
var _ping_t := 0.0

var quiet := 0.0                # seconds since anything arrived from the server
const SILENCE := 12.0          # a line can die without telling anyone: after this long it counts as cut
const RETRY := [2.0, 4.0, 9.0]
var last := {}                 # the room we were in, so a cut line can be picked up again
var tries := -1                # which attempt to get back this is, or -1
var by_hand := false           # the player asked for this attempt
var retry_t := 0.0
var _key := "%08x%08x" % [randi(), randi()]     # tells the server that a returning player and a dead line are the same person
var _seen := 0
# only the host may say these: a host that slept through being replaced must not talk over the new one
# "world" is not among them: a host that slept while you came in has been replaced by the time it speaks, see Game._host
const HOST_OPS := ["espawn", "esnap", "edie", "egone", "escale", "wind", "ecast", "espray", "arcon", "arcoff", "tele", "thump", "line", "ring", "ezone", "edot", "dealt", "bitten", "espeak", "emend", "eblink", "bact", "espl", "camp", "opened", "haul", "taken", "stock", "nodeal", "wsync", "weather", "wx", "wave", "fell", "lives", "again", "renew"]

var held := false              # somebody is still building the world: what the others say waits in line
var _hold_t := 0.0

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS

func on(op: String, cb: Callable) -> void: _h[op] = cb

func _run(from: int, op: String, args: Array) -> void:
	if _h.has(op): _h[op].call(from, args)

func cast_all(op: String, args: Array) -> void:
	## Everyone, including us, right now.
	send_all(op, args)
	_run(my_id, op, args)

func send_all(op: String, args: Array) -> void:
	if online and not peers.is_empty(): _tx(0, op, args)

func send_to(id: int, op: String, args: Array) -> void:
	if id < 0: return      # a copy of somebody
	if id == my_id: _run(my_id, op, args)
	elif online: _tx(id, op, args)

func to_host(op: String, args: Array) -> void:
	if is_host: _run(my_id, op, args)
	else: _tx(host_id, op, args)

func _tx(target: int, op: String, args: Array) -> void:
	if ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	var b := PackedByteArray([target])
	b.append_array(var_to_bytes([op, args]))
	bytes_out += b.size()
	ws.send(b, WebSocketPeer.WRITE_MODE_BINARY)

func retrying() -> bool: return tries >= 0
func shaky() -> bool: return online and quiet > 5.0
func default_url() -> String:
	var u := _chosen(); if u != "": return u
	if page != "": return page
	return ROOMS if OS.has_feature("template") else "ws://localhost:%d/ws" % PORT      # a build for players, or one started from the project
var page := str(JavaScriptBridge.eval("(window.PAWA_WS||((location.protocol==='https:'?'wss://':'ws://')+location.host+'/ws'))", true)) if OS.has_feature("web") else ""      # the server a web page brings along
var secure := OS.has_feature("web") and bool(JavaScriptBridge.eval("location.protocol==='https:'", true))

const ROOMS := "wss://rooms.pawa.dev/ws"
const PORT := 8090               # what server.js listens on unless told otherwise
var told := _told()              # the server from the command line, or in a browser the one of an invite link. It goes before the one in the settings, and is not kept
func _told() -> String:
	## PAWA.exe --server 192.168.1.20, also with a = and also behind the -- that Godot wants for a game's own arguments. --ws is its older name.
	var l := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for i in l.size(): for k in ["--server", "--ws"]:
		if l[i].begins_with(k + "="): return where(l[i].trim_prefix(k + "="))
		if l[i] == k and i + 1 < l.size() and not l[i + 1].begins_with("-"): return where(l[i + 1])
	return ""
func _chosen() -> String: return told if told != "" else where(str(Game.settings.server))
func custom() -> String:
	## The server somebody chose instead of the usual one, the way people write it, or "".
	var u := _chosen(); return "" if u == (page if page != "" else ROOMS) else u.get_slice("://", 1).trim_suffix("/ws")
func home() -> String: return "pawa.dev" if page in ["", ROOMS] else page.get_slice("://", 1).trim_suffix("/ws")      # what the usual server is called
func barred() -> String:
	## Why the chosen server may be out of reach, or "". Not refused here: Firefox does not even try, Edge does when it is on the same network.
	return Loc.t("From this page, some browsers only reach servers with https:// in front of their address.") if secure and plain(default_url()) else ""
static func plain(u: String) -> bool:
	## Not encrypted, and not on this very computer: browsers are strict about pages that came over https and go there.
	if not u.begins_with("ws://"): return false
	var h := u.trim_prefix("ws://").get_slice("/", 0); h = h.get_slice("]", 0) + "]" if h.begins_with("[") else h.get_slice(":", 0)
	return not (h == "localhost" or h.ends_with(".localhost") or h.begins_with("127.") and h.is_valid_ip_address() or h == "[::1]")

static func where(s: String) -> String:
	## The address of a room server from whatever somebody types: 192.168.1.20, my.place:9000, https://my.place. Without a scheme it is a bare server.js, with one it is what stands there.
	s = s.replace(" ", "").get_slice("?", 0).get_slice("#", 0); var way := ""
	for k in ["wss://", "https://", "ws://", "http://"]: if s.to_lower().begins_with(k): way = "wss://" if k in ["wss://", "https://"] else "ws://"; s = s.substr(k.length()); break
	var host := s.get_slice("/", 0).to_lower(); var path := s.substr(host.length()).trim_suffix("/").trim_suffix("/ws")
	if host == "": return ""
	if host in ["pawa.dev", "rooms.pawa.dev"]: return ROOMS
	if host.count(":") > 1 and not host.begins_with("["): host = "[%s]" % host      # IPv6
	if way == "": way = "ws://"; if not host.get_slice("]", 1 if host.begins_with("[") else 0).contains(":"): host += ":%d" % PORT
	return way + host + path + "/ws"

const SITE := "https://pawa.dev/"
static func newer(v: String) -> bool:
	## Whether that version came after ours. A page is always the latest, but a downloaded game stays what it is.
	var a := v.split("."); var b := version().split("."); for i in mini(a.size(), b.size()): if int(a[i]) != int(b[i]): return int(a[i]) > int(b[i])
	return false

static func version() -> String: return str(ProjectSettings.get_setting("application/config/version", "dev"))

func join(url: String, code: String, pname: String, color: int, opts := {}, back := false) -> void:
	## opts: {"pass": password} to join, {"new": {"name", "pass", "asc", "world"}} to make a room.
	leave()
	if not back: forget()
	pass_word = opts.new.get("pass", "") if opts.has("new") else opts.get("pass", "")
	_join = {"url": url, "name": pname, "color": color, "pass": pass_word}
	_hello = {"t": "join", "room": code, "name": pname, "color": color, "v": 1, "ver": version(), "key": _key, "back": back}; _hello.merge(opts)
	_mine = opts.new.world if opts.has("new") else ""; ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	ws.max_queued_packets = 8192
	connecting = true
	if ws.connect_to_url(url + "?room=" + code.uri_encode()) != OK:      # the code is in the address so a router can find the room
		_drop("Could not reach the server")

var _join := {}
func rejoin() -> void:
	## Back into the last room, asked for from the pause menu.
	if last.is_empty() or online: return
	tries = RETRY.size() - 1; by_hand = true; _retry()
func _retry() -> void:
	## With what the room was like: when everybody lost the line at once, the first one back opens it again.
	join(last.url, last.room, last.name, last.color, {"pass": last.pass, "new": {"name": last.title, "pass": last.pass, "asc": last.asc, "world": last.world}}, true)
func forget() -> void: last = {}; tries = -1; by_hand = false

func tell(bosses: Array) -> void:
	## For the room list. Only the host is listened to.
	if ws and online and is_host: asc = Game.asc; last["asc"] = asc; ws.send_text(JSON.stringify({"t": "info", "bosses": bosses, "asc": asc, "wave": Floors.wave, "world": world}))

func move_on(id: String, level: int) -> void:
	## The room plays another world now, see Game.go_back.
	if online: world = id; asc = level; last["world"] = id; last["asc"] = level

func ping() -> void:      # answers with ponged
	if ws and online: _ping_t = 2.0; ws.send_text(JSON.stringify({"t": "ping", "c": Time.get_ticks_msec()}))

func leave() -> void:
	if ws: ws.close()
	ws = null
	held = false; online = false; connecting = false; is_host = true; my_id = 1; host_id = 1; room = ""; title = ""; world = ""; asc = 0; quiet = 0.0; _hello = {}
	peers.clear()

func _drop(reason: String, refused := false) -> void:
	if held: forget()      # still building the world: there is nothing to come back to
	var gone := peers.keys(); var was := online
	leave()
	if was and not last.is_empty(): tries = 0; retry_t = RETRY[0]; by_hand = false
	elif tries >= 0:                  # an attempt to get back failed; the world has been running solo all along
		tries += 1
		if refused or tries >= RETRY.size(): tries = -1; by_hand = false; gave_up.emit(reason)
		else: retry_t = RETRY[tries]
		return
	for id in gone: peer_out.emit(id)
	host_changed.emit()
	lost.emit(reason)

func _process(dt: float) -> void:
	var now := Time.get_ticks_msec(); var slept := now - _seen > 2500 and _seen > 0; _seen = now
	if ws == null:
		if tries >= 0:
			retry_t -= dt
			if retry_t <= 0.0: _retry()
		return
	ws.poll(); quiet += minf(dt, 0.5) if not held else 0.0      # one long frame is us being asleep, not the server
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _hello.is_empty():
			ws.send_text(JSON.stringify(_hello)); _hello = {}
		while ws and not held and ws.get_available_packet_count() > 0:
			quiet = 0.0
			var p := ws.get_packet()
			bytes_in += p.size()
			if ws.was_string_packet(): _ctl(p.get_string_from_utf8())
			elif p.size() > 5:
				var m = bytes_to_var(p.slice(1))
				if m is Array and m.size() == 2 and m[0] is String and m[1] is Array and (p[0] == host_id or not m[0] in HOST_OPS): _run(p[0], m[0], m[1])
		_hold_t -= dt
		if held and online and is_host and _hold_t <= 0.0: _hold_t = 0.5; send_all("hold", [])      # nobody listens to it, but the server sees that the host is awake
		_ping_t -= dt
		if ws and online and _ping_t <= 0.0:
			_ping_t = 2.0
			ws.send_text(JSON.stringify({"t": "ping", "c": Time.get_ticks_msec()}))
		if ws and online and slept: woke.emit()
	elif st == WebSocketPeer.STATE_CLOSED:
		_drop("Connection lost" if online else "Could not reach the server"); return
	if ws and quiet > (SILENCE if online else 10.0): _drop("Connection lost" if online else "Could not reach the server")

func _ctl(s: String) -> void:
	var m = JSON.parse_string(s)
	if not m is Dictionary: return
	match m.get("t", ""):
		"welcome":
			if not m.has("asc"): _drop("The room server is being updated. Try again in a few minutes"); return      # it would lose the password and the ascension level
			my_id = int(m.id); host_id = int(m.host); is_host = my_id == host_id; room = str(m.room); title = str(m.get("name", "")); asc = clampi(int(m.get("asc", 0)), 0, 10); world = str(m.get("world", ""))
			if world == "": world = _mine if _mine != "" else "room" + room.to_lower()      # an older server
			online = true; connecting = false; last = _join.duplicate(); last.merge({"room": room, "title": title, "asc": asc, "world": world})
			for p in m.peers: peers[int(p.id)] = {"name": str(p.name), "color": int(p.color)}
			joined.emit(); tries = -1; by_hand = false
		"in":
			peers[int(m.id)] = {"name": str(m.name), "color": int(m.color)}
			peer_in.emit(int(m.id))
		"out":
			peers.erase(int(m.id)); peer_out.emit(int(m.id))
		"host":
			host_id = int(m.id); is_host = host_id == my_id
			host_changed.emit()
		"pong": ping_ms = Time.get_ticks_msec() - int(m.c); ponged.emit()
		"locked":
			if tries >= 0: _drop("That room has a password.", true); return      # somebody else has opened that code since
			var c := str(m.get("room", "")); leave(); locked.emit(c)
		"error":
			var r := str(m.get("msg", "Refused"))
			_drop(r, true)
