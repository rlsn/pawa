class_name Camps
## Monster camps that were added after the maps were made. Every player finds the same ones, so their numbers agree. Apart from Extras, because this asks the
## world itself, which the tests of the map do without.
const MORE := 0.5              # and there is one of them for every two that were there
static var _made := []          # [the map it was for, what came out]. It takes a moment, and it is asked for twice
static func more(old: Array) -> Array:
	## More monster camps for every region above the ground, on any map. Each is a walk away from one that was there before: without water, walls or cliffs in between.
	if not _made.is_empty() and _made[0] == World.I.data: return _made[1]
	var w := World.I; var rng := RandomNumberGenerator.new(); rng.seed = hash(["camps", Geo.map]); var out := []; var by := {}; var all := []; var near := []
	for c in old: if Geo.where(c.p + Vector3.UP) == 0: by.get_or_add(c.b, []).append(c.p); all.append(Vector2(c.p.x, c.p.z))
	for p in w.data.poi: if p.t != "camp" and p.t != "chest": near.append(Vector2(p.p.x, p.p.z))
	var fits := func(p: Vector2, b: int, rough: float) -> bool:
		if w.biome(p.x, p.y) != b or p.length() > 1100.0 or w.ground(p.x, p.y) < 0.8 or w.lava(p.x, p.y) or Geo.deep(p.x, p.y) or Geo.pit(p.x, p.y) < Geo.PIT + 25.0: return false
		if Geo.TOWNS.any(func(t): return p.distance_to(t.p) < t.r + 32.0) or Geo.ARENAS.any(func(a): return p.distance_to(a.p) < a.r + 32.0) or near.any(func(q): return p.distance_to(q) < 16.0): return false
		var lo := 1e9; var hi := -1e9
		for k in 9:
			var q := p + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 8.0) * 8.0); if w.blocked(q.x, q.y): return false
			var h := w.ground(q.x, q.y); lo = minf(lo, h); hi = maxf(hi, h)
		return hi - lo < 5.0 + 3.0 * rough and Extras.road(w.data, p) > 7.0
	for b in by:
		var want := ceili(by[b].size() * MORE); var tries := 0
		while want > 0 and tries < 3000:
			tries += 1; var rough := float(tries > 1000); var from: Vector3 = by[b][rng.randi() % by[b].size()]; var o := Vector2(from.x, from.z); var p := o + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(82.0, 170.0 if tries < 700 else 300.0)
			if all.any(func(q): return q.distance_to(p) < 82.0) or not fits.call(p, b, rough) or not _walk(o, p, 2.6 + rough): continue
			want -= 1; all.append(p); by[b].append(Vector3(p.x, w.ground(p.x, p.y), p.y)); out.append({"p": by[b][-1], "b": b, "id": Extras.CAMPS + out.size()})
	_made = [w.data, out]; return out
static func _walk(a: Vector2, b: Vector2, step: float) -> bool:
	var n := ceili(a.distance_to(b) / 3.0); var h := World.I.ground(a.x, a.y)
	for i in range(1, n + 1):
		var p := a.lerp(b, i / float(n)); var g := World.I.ground(p.x, p.y); if g < 0.0 or absf(g - h) > step or i > 3 and World.I.blocked(p.x, p.y): return false
		h = g
	return true
