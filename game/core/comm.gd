class_name Comm
## Commands from the ring: everybody in the room hears them, and an AI teammate does them. Placeholder: they only reach the AI teammate.

static func listen() -> void: Net.on("comm", _hear)
static func send(k: String, at := Vector3.INF, eid := 0) -> void: Net.cast_all("comm", [k, at, eid])
static func _hear(f: int, a: Array) -> void:
	if not Net.is_host or a.size() != 3 or not a[0] is String or not a[1] is Vector3 or not a[2] is int: return
	for m in Mates.I.list: Mates.I.order(m, a[0], a[1], a[2], f)
static func answer(_m: Mate, _key: String, _args: Array) -> void: pass      # what an AI teammate says to an order, see MateTalk.show
