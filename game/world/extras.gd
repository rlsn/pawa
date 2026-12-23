class_name Extras
## Places added after the world was baked. Every player builds the same list, so the ids agree.
const FROM := 1000
const ROOFS := [      # a launch pad for each rooftop chest that had no way up: [pad, roof height]
	[Vector2(-109.4, -141.4), 39.1], [Vector2(-145.9, -103.7), 31.8], [Vector2(-132.1, 69.9), 41.1], [Vector2(-145.7, 126.2), 36.8], [Vector2(-92.1, 49.0), 44.1], [Vector2(-95.8, 95.4), 30.9], [Vector2(-0.2, 127.7), 38.8],
	[Vector2(17.6, -177.9), 40.8], [Vector2(51.6, -206.0), 39.8], [Vector2(38.1, -149.9), 30.5], [Vector2(54.8, -149.6), 43.1], [Vector2(74.6, 138.4), 25.9], [Vector2(54.4, 172.1), 27.4], [Vector2(136.8, 114.2), 37.9]]
const SNOW_CAMPS := [Vector2(-204, -448), Vector2(60, -364), Vector2(60, -784), Vector2(-148, -640)]
const SNOW_CHESTS := [[Vector2(-224, -568), 1], [Vector2(272, -480), 0], [Vector2(-136, -304), 0], [Vector2(220, -232), 0], [Vector2(252, -396), 1], [Vector2(-60, -348), 0], [Vector2(-296, -408), 0], [Vector2(196, -456), 0], [Vector2(-212, -712), 1], [Vector2(8, -516), 0]]
const CLIMB := [Vector3(-128, 112, -701), Vector3(-120, 150, -709.5), Vector3(-128, 187, -718.5)]      # ledges between the valley and the top of Mount Overtime
const CLIMB_FOOT := Vector2(-124, -684)
const SUMMIT := 221.0

static func up(rise: float) -> float: return sqrt(48.0 * rise)      # launch speed that peaks this high

static func list(h: Callable) -> Array:
	var out := []
	var at := func(p: Vector2) -> Vector3: return Vector3(p.x, h.call(p.x, p.y), p.y)
	var add := func(t: String, p: Vector3, more: Dictionary) -> void: out.append({"t": t, "p": p, "id": FROM + out.size()}.merged(more))
	for r in ROOFS:
		var p: Vector3 = at.call(r[0])
		add.call("pad", p, {"v": up(r[1] - p.y + 13.0)})
	for c in SNOW_CAMPS:
		add.call("camp", at.call(c), {"b": Geo.B.SNOW}); add.call("spikes", at.call(c), {})
		add.call("chest", at.call(c), {"k": 1, "camp": true}); add.call("chest", at.call(c + Vector2(5, 3)), {"k": 0, "camp": true})
	for c in SNOW_CHESTS: add.call("chest", at.call(c[0]), {"k": c[1]})
	var foot: Vector3 = at.call(CLIMB_FOOT)
	add.call("pad", foot, {"v": up(CLIMB[0].y - foot.y + 18.0), "sign": "TO THE SUMMIT"})
	for i in CLIMB.size():
		var next: float = CLIMB[i + 1].y if i + 1 < CLIMB.size() else SUMMIT
		add.call("ledge", CLIMB[i], {}); add.call("pad", CLIMB[i] + Vector3(0, 0, 2.6), {"v": up(next - CLIMB[i].y + (18.0 if i + 1 < CLIMB.size() else 11.0))})
	return out
