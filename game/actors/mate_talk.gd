class_name MateTalk
extends RefCounted
## What an AI teammate says and how it moves while it says it. The host decides that something is said, and everybody reads it in their own
## language: say() runs on the host, show() on every screen. Placeholder: nothing is heard yet.

const NAMES := ["Biscotti"]
const COLOR := 4
const LOOK := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

static func say(m: Mate, key: String, args := []) -> void: if Net.is_host: Net.cast_all("matesay", [m.pid, key, args])
static func show(_m: Mate, _key: String, _args: Array) -> void: pass