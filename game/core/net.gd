extends Node
## Room-based co-op over one WebSocket. The server only relays; one player's client is the
## authority for monsters and loot. If that player leaves or stalls, the server promotes another.
## Offline, this node is its own host, so solo and co-op run the same code.

signal joined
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
var peers := {}                    # id -> {name, color}
var ping_ms := 0
signal ponged
var bytes_out := 0
var bytes_in := 0
var _h := {}
var _hello := {}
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

func join(url: String, code: String, pname: String, color: int) -> void:
	leave()
	_hello = {"t": "join", "room": code, "name": pname, "color": color, "v": 1}
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	ws.max_queued_packets = 8192
	connecting = true
	if ws.connect_to_url(url + "?room=" + code.uri_encode()) != OK:      # the code is in the address so a router can find the room
		_drop("Could not reach the server")

func ping() -> void:      # answers with ponged
	if ws and online: _ping_t = 2.0; ws.send_text(JSON.stringify({"t": "ping", "c": Time.get_ticks_msec()}))

func leave() -> void:
	if ws: ws.close()
	ws = null
	online = false; connecting = false; is_host = true; my_id = 1; host_id = 1; room = ""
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
			my_id = int(m.id); host_id = int(m.host); is_host = my_id == host_id; room = str(m.room)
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
		"error":
			var r := str(m.get("msg", "Refused"))
			_drop(r)
