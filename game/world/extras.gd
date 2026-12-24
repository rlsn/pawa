class_name Extras
## Places added after the world was baked. Every player builds the same list, so the ids agree.
const FROM := 1000
const ROOFS := [[Vector2(377.9, -1.0), 31.1], [Vector2(424.1, 6.2), 38.9], [Vector2(414.7, 344.2), 35.2]]      # a launch pad for each rooftop chest that had no way up: [pad, roof height]
const CLIMB := [Vector3(434, 137, -765), Vector3(432, 174, -774)]      # ledges between the shoulder and the top of Mount Overtime
const CLIMB_FOOT := Vector2(434, -748)
const SUMMIT := Vector3(434, 207.3, -784.6)      # the top is a knife edge, so there is a platform to land on beside the chest
const BOWL := Vector2(437, -711)      # a camp in a hollow: easy to drop into, too steep to walk out of
const RIM := 98.0

static func up(rise: float) -> float: return sqrt(48.0 * rise)      # launch speed that peaks this high

static func list(h: Callable) -> Array:
	var out := []
	var at := func(p: Vector2) -> Vector3: return Vector3(p.x, h.call(p.x, p.y), p.y)
	var add := func(t: String, p: Vector3, more: Dictionary) -> void: out.append({"t": t, "p": p, "id": FROM + out.size()}.merged(more))
	for r in ROOFS:
		var p: Vector3 = at.call(r[0])
		add.call("pad", p, {"v": up(r[1] - p.y + 13.0)})
	var low: Vector3 = at.call(BOWL); add.call("pad", low, {"v": up(RIM - low.y + 12.0)})
	var foot: Vector3 = at.call(CLIMB_FOOT)
	add.call("pad", foot, {"v": up(CLIMB[0].y - foot.y + 18.0), "sign": "TO THE SUMMIT"})
	for i in CLIMB.size():
		var next: float = CLIMB[i + 1].y if i + 1 < CLIMB.size() else SUMMIT.y
		add.call("ledge", CLIMB[i], {}); add.call("pad", CLIMB[i] + Vector3(0, 0, 2.6), {"v": up(next - CLIMB[i].y + (18.0 if i + 1 < CLIMB.size() else 24.0))})
	add.call("ledge", SUMMIT, {})
	return out
