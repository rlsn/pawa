class_name Worlds
extends RefCounted
## The worlds this player has been in, one small file each. Up to KEEP of them are saves: they stay until somebody picks
## them to be replaced. Any others are visits, for coming back to the same room within a day.
##   {id, name, asc, t: last played, kept, code: its last room, pals: names met there, bosses: beaten here, p: your things, w: the state of the world}
const KEEP := 3
const VISITS := 6
const VISIT_KEEP := 86400.0
const WORTH := 60.0            # seconds played before a world is worth a save

static var stale := false       # a newer tab has the saves now, see Game._tabs
var dir := "user://worlds/"
var all := {}                  # id -> world

static func new_id(random := false) -> String:
	## The name of a new world. On a random map it also says which one: an x, then the number the map is made of. So whoever
	## has the id has the map: a save, a friend who joins, and the room server, which only passes it on.
	return on_map(OS.get_entropy(4).decode_u32(0), OS.get_entropy(4)) if random else OS.get_entropy(8).hex_encode()
static func on_map(sd: int, rest: PackedByteArray) -> String: return "x%08x%s" % [maxi(sd & 0x3fffffff, 1), rest.hex_encode()]
static func map_of(id: String) -> int: return maxi(id.substr(1, 8).hex_to_int() & 0x3fffffff, 1) if id.length() >= 17 and id[0] == "x" and id.substr(1, 8).is_valid_hex_number() else 0
## The lift leads from a world to the next one (NG+). That goes on with the name of the one before and says at the end how many there were: p1, p2 and so on.
## So a save, a friend who comes later and whoever lost the line on the way all know which world it follows, and how hard it is, without being told.
const MOST := 99
static func _mark(id: String) -> int: return id.find("p", 8)      # the rest is hexadecimal
static func plus_of(id: String) -> int: return clampi(id.substr(_mark(id) + 1).get_slice("a", 0).to_int(), 0, MOST) if _mark(id) > 0 else 0
static func _line(id: String) -> String: var s := id.left(_mark(id)) if _mark(id) > 0 else id; return "x" + s.substr(9, 8) if map_of(s) > 0 else s.left(16)      # what all of them share. A random map is another one every time
static func after(id: String) -> String: return (new_id(true).left(9) + _line(id).substr(1) if map_of(id) > 0 else _line(id)) + "p%d" % mini(plus_of(id) + 1, MOST)
static func follows(id: String, was: String) -> bool: return was != "" and plus_of(id) > plus_of(was) and _line(id) == _line(was) and (map_of(id) > 0) == (map_of(was) > 0)
func before(id: String) -> String:
	## The world of ours that this one goes on from, or nothing.
	var l := all.keys().filter(func(k): return follows(id, k) and int(all[k].asc) < Asc.TOP); l.sort_custom(func(a, b): return plus_of(a) > plus_of(b) or plus_of(a) == plus_of(b) and all[a].t > all[b].t); return "" if l.is_empty() else l[0]
static func now() -> float: return Time.get_unix_time_from_system()
static func read(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary else {}
static func write(path: String, d: Dictionary) -> void:
	if stale: return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
static func played(d: Dictionary) -> float: return float(d.p.get("stats", {}).get("time", 0.0))

func open(at := dir) -> void:
	dir = at; all = {}; DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"): continue
		var d := read(dir + f); var id := f.trim_suffix(".json")
		if id.is_valid_filename() and d.get("p") is Dictionary and d.p.has("powers"): _modern(d); all[id] = {"id": id, "name": str(d.get("name", "")), "asc": int(d.get("asc", 0)), "t": float(d.get("t", 0)), "kept": d.get("kept") == true, "code": str(d.get("code", "")), "pals": d.pals if d.get("pals") is Array else [], "bosses": d.bosses if d.get("bosses") is Array else [], "p": d.p, "w": str(d.get("w", ""))}

static func _modern(d: Dictionary) -> void:
	## Before 0.9.0 there was a lift to more floors of the same map, and Ascension 10 was a run across the map like the others. Whoever had gone up
	## goes on in the endless waves, where the monsters are as strong as they were up there. An unfinished run at 10 goes on at 9.
	var p: Dictionary = d.p; if p.has("wave"): return
	var f: int = int(p.floor[0]) if Floors.fits(p.get("floor")) else 1; p["wave"] = [0, [], ""]; p["top"] = 0; d["asc"] = int(d.get("asc", 0)) if d.has("asc") else int(p.get("asc", 0))
	if f > 1: var w := Floors.wave_far(Floors.FIRST + Floors.STEP * (f - 2)); p.wave[0] = w; p.top = w - 1; p["bosses"] = {}; d.asc = 10; d["bosses"] = []; p["moved"] = "floors"
	elif d.asc >= 10: d.asc = 9; p["moved"] = "ten"
	p["asc"] = d.asc

func saves() -> Array:
	## The kept ones, latest first.
	var l := all.values().filter(func(d): return d.kept); l.sort_custom(func(a, b): return a.t > b.t); return l
func full() -> bool: return saves().size() >= KEEP

func put(id: String, d: Dictionary) -> void:
	## Writes one world. It becomes a save by itself once it is worth it and there is room.
	var o: Dictionary = all.get(id, {"id": id, "name": "", "asc": 0, "t": 0.0, "kept": false, "code": "", "pals": [], "bosses": [], "p": {}, "w": ""}); o.merge(d, true); all[id] = o
	if not o.kept and played(o) > WORTH and not full(): o.kept = true
	write(dir + id + ".json", o); _tidy(id)

func erase(id: String) -> void:
	if all.erase(id) and not stale: DirAccess.remove_absolute(dir + id + ".json")

func _tidy(but: String) -> void:
	var l := all.values().filter(func(d): return not d.kept and d.id != but); l.sort_custom(func(a, b): return a.t > b.t)
	for i in l.size(): if i >= VISITS - 1 or now() - l[i].t > VISIT_KEEP: erase(l[i].id)

func import(solo: Dictionary, rooms: Dictionary) -> void:
	## From before there were worlds: one solo game, and the rooms of the last day.
	if solo.has("powers") and played({"p": solo}) > WORTH: _modern({"p": solo}); put(new_id(), {"asc": int(solo.get("asc", 0)), "t": now(), "bosses": solo.get("bosses", {}).keys(), "p": solo})
	var l := rooms.keys().filter(func(k): return rooms[k] is Dictionary and rooms[k].get("p") is Dictionary and rooms[k].p.has("powers")); l.sort_custom(func(a, b): return float(rooms[a].get("t", 0)) > float(rooms[b].get("t", 0)))
	for k in l: if played(rooms[k]) > WORTH and not full(): _modern(rooms[k]); put(new_id(), {"name": str(k), "asc": int(rooms[k].p.get("asc", 0)), "t": float(rooms[k].get("t", 0)), "code": str(k), "bosses": rooms[k].p.get("bosses", {}).keys(), "p": rooms[k].p})
