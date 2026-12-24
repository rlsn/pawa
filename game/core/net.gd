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

func default_url() -> String:
	if OS.has_feature("web"):
		var u = JavaScriptBridge.eval("(window.PAWA_WS||((location.protocol==='https:'?'wss://':'ws://')+location.host+'/ws'))", true)
		return str(u)
	return "ws://localhost:8090/ws"

static func version() -> String: return str(ProjectSettings.get_setting("application/config/version", "dev"))

func join(url: String, code: String, pname: String, color: int, opts := {}) -> void:
	## opts: {"pass": password} to join, {"new": {"name", "pass", "asc", "world"}} to make a room.
	leave()
	_hello = {"t": "join", "room": code, "name": pname, "color": color, "v": 1, "ver": version()}; _hello.merge(opts)
	pass_word = opts.new.get("pass", "") if opts.has("new") else opts.get("pass", "")
	_mine = opts.new.world if opts.has("new") else ""; ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	ws.max_queued_packets = 8192
	connecting = true
	if ws.connect_to_url(url + "?room=" + code.uri_encode()) != OK:      # the code is in the address so a router can find the room
		_drop("Could not reach the server")

func tell(bosses: Array) -> void:
	## For the room list. Only the host is listened to.
	if ws and online and is_host: ws.send_text(JSON.stringify({"t": "info", "bosses": bosses}))

func ping() -> void:      # answers with ponged
	if ws and online: _ping_t = 2.0; ws.send_text(JSON.stringify({"t": "ping", "c": Time.get_ticks_msec()}))

func leave() -> void:
	if ws: ws.close()
	ws = null
	online = false; connecting = false; is_host = true; my_id = 1; host_id = 1; room = ""; title = ""; world = ""; asc = 0
	peers.clear()

func _drop(reason: String) -> void:
	var gone := peers.keys()
	leave()
	for id in gone: peer_out.emit(id)
	host_changed.emit()
	lost.emit(reason)

func _process(dt: float) -> void:
	if ws == null: return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _hello.is_empty():
			ws.send_text(JSON.stringify(_hello)); _hello = {}
		while ws and ws.get_available_packet_count() > 0:
			var p := ws.get_packet()
			bytes_in += p.size()
			if ws.was_string_packet(): _ctl(p.get_string_from_utf8())
			elif p.size() > 5:
				var m = bytes_to_var(p.slice(1))
				if m is Array and m.size() == 2 and m[0] is String and m[1] is Array: _run(p[0], m[0], m[1])
		_ping_t -= dt
		if ws and online and _ping_t <= 0.0:
			_ping_t = 2.0
			ws.send_text(JSON.stringify({"t": "ping", "c": Time.get_ticks_msec()}))
	elif st == WebSocketPeer.STATE_CLOSED:
		_drop("Connection lost" if online else "Could not reach the server")

func _ctl(s: String) -> void:
	var m = JSON.parse_string(s)
	if not m is Dictionary: return
	match m.get("t", ""):
		"welcome":
			if not m.has("asc"): _drop("The room server is being updated. Try again in a few minutes"); return      # it would lose the password and the ascension level
			my_id = int(m.id); host_id = int(m.host); is_host = my_id == host_id; room = str(m.room); title = str(m.get("name", "")); asc = clampi(int(m.get("asc", 0)), 0, 10); world = str(m.get("world", ""))
			if world == "": world = _mine if _mine != "" else "room" + room.to_lower()      # an older server
			online = true; connecting = false
			for p in m.peers: peers[int(p.id)] = {"name": str(p.name), "color": int(p.color)}
			joined.emit()
		"in":
			peers[int(m.id)] = {"name": str(m.name), "color": int(m.color)}
			peer_in.emit(int(m.id))
		"out":
			peers.erase(int(m.id)); peer_out.emit(int(m.id))
		"host":
			host_id = int(m.id); is_host = host_id == my_id
			host_changed.emit()
		"pong": ping_ms = Time.get_ticks_msec() - int(m.c); ponged.emit()
		"locked": var c := str(m.get("room", "")); leave(); locked.emit(c)
		"error":
			var r := str(m.get("msg", "Refused"))
			_drop(r)
