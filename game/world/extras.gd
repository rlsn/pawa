class_name Extras
## Places added after the world was baked. Every player builds the same list, so the ids agree.
const FROM := 1000
const ROOFS := [[Vector2(377.9, -1.0), 31.1], [Vector2(424.1, 6.2), 38.9], [Vector2(414.7, 344.2), 35.2]]      # a launch pad for each rooftop chest that had no way up: [pad, roof height]
const CLIMB := [Vector3(434, 137, -765), Vector3(432, 174, -774)]      # ledges between the shoulder and the top of Mount Overtime
const CLIMB_FOOT := Vector2(434, -748)
const SUMMIT := Vector3(434, 207.3, -784.6)      # the top is a knife edge, so there is a platform to land on beside the chest
const BOWL := Vector2(437, -711)      # a camp in a hollow: easy to drop into, too steep to walk out of
const RIM := 98.0

const STANDS := 3                # training dummies in a town
static func road(d: WorldData, p: Vector2) -> float: return d.map.get_pixel(clampi(int((p.x + Geo.HALF) * 0.5), 0, d.map.get_width() - 1), clampi(int((p.y + Geo.HALF) * 0.5), 0, d.map.get_height() - 1)).a * 24.0      # how far away it is
static func stands(d: WorldData) -> Array:
	## Where the training dummies of each town stand, in the order of Geo.TOWNS: three beside each other, near the middle and off the road, with room in front of them.
	## The first town has its own on the map. The others are worked out from what is there, so no place on the map gets another number.
	var out := []; var N := Geo.N; var H := d.heights; var near := Geo.TOWNS.map(func(_t): return [[], [], []])      # for each town: walls, things, places
	var who := func(x: float, z: float) -> int:
		for l in Geo.TOWNS.size(): if absf(Geo.TOWNS[l].p.x - x) < 80.0 and absf(Geo.TOWNS[l].p.y - z) < 80.0: return l
		return -1
	var b := d.boxes
	for i in range(0, b.size(), 7): var l: int = who.call(b[i], b[i + 2]); if l > 0: near[l][0].append([Vector2(b[i], b[i + 2]), Vector2(b[i + 3], b[i + 5]) * 0.5, b[i + 6]])
	for c in d.props: for t in d.props[c]:
		var q: PackedFloat32Array = d.props[c][t]
		for i in range(0, q.size(), 6): var l: int = who.call(q[i], q[i + 2]); if l > 0: near[l][1].append([Vector2(q[i], q[i + 2]), PropLib.INFO[t].r * q[i + 4]])
	for p in d.poi: var l: int = who.call(p.p.x, p.p.z); if l > 0: near[l][2].append([Vector2(p.p.x, p.p.z), 17.0 if p.t == "shop" else 6.0])
	for l in Geo.TOWNS.size():
		var t: Dictionary = Geo.TOWNS[l]; var spots := []; out.append(spots); if t.b == 0: continue
		var free := func(p: Vector2, r: float) -> bool:
			var h := H[clampi(roundi((p.y + Geo.HALF) / 4.0), 0, N - 1) * N + clampi(roundi((p.x + Geo.HALF) / 4.0), 0, N - 1)]
			if absf(h - t.h) > 0.3: return false
			for w in near[l][0]: var q: Vector2 = (p - w[0]).rotated(w[2]).abs() - w[1]; if q.x < r and q.y < r: return false
			for o in near[l][1]: if p.distance_to(o[0]) < r + o[1]: return false
			return near[l][2].all(func(o): return p.distance_to(o[0]) > o[1])
		for k in 15 * 24:
			var u := Vector2.from_angle(k % 24 * TAU / 24.0); var m: Vector2 = t.p + u * (12.0 + int(k / 24.0) * 2.5); var s := u.orthogonal() * 4.0
			if range(-1, 2).all(func(i): return free.call(m + s * i, 1.4) and road(d, m + s * i) > 6.0) and range(1, 4).all(func(i): return free.call(m - u * i * 2.5, 1.0)):
				for i in range(-1, 2): spots.append(Vector3(m.x + s.x * i, t.h, m.y + s.y * i))
				break
	return out

const CAMPS := 5000            # their numbers begin here, so no place on the map gets another one See Camps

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
