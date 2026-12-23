extends SceneTree
## Can everyone get everywhere?  godot --headless --path game -s tools/test_world.gd
## Floods dry, walkable ground from the first town, letting in one level at a time: every biome,
## its town, its boss and its camps must be reachable without setting foot in a harder place.
var fails := 0
func check(t: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", t); if not ok: fails += 1

func _init() -> void:
	var d: WorldData = load("res://data/world.res"); var N := Geo.N; var H := d.heights; var M := (N - 1) * 2
	var ix := func(p: Vector2) -> int: return clampi(roundi((p.y + Geo.HALF) / 4.0), 0, N - 1) * N + clampi(roundi((p.x + Geo.HALF) / 4.0), 0, N - 1)
	var lv := func(k: int) -> int: return Geo.LEVEL[d.biome[k]]
	var order := range(Geo.LEVEL.size()); order.sort_custom(func(a, b): return Geo.LEVEL[a] < Geo.LEVEL[b])
	check("eleven biomes on eleven different levels", order.map(func(b): return Geo.LEVEL[b]) == range(11))
	# who touches whom, in metres of shared border on dry land
	var touch := {}
	for j in N - 1: for i in N - 1:
		var k := j * N + i; if H[k] < 0.6: continue
		for q in [k + 1, k + N]:
			if d.biome[q] == d.biome[k] or H[q] < 0.6: continue
			var a: int = lv.call(k); var b: int = lv.call(q); var key := Vector2i(mini(a, b), maxi(a, b)); touch[key] = touch.get(key, 0) + 4
	for k in range(1, 11): check("level %d borders level %d (%d m)" % [k + 1, k, touch.get(Vector2i(k - 1, k), 0)], touch.get(Vector2i(k - 1, k), 0) > 60)
	print("  steepest step across any border: ", touch.keys().filter(func(q): return touch[q] > 12).map(func(q): return q.y - q.x).max(), " levels")
	# the flood
	var seen := PackedByteArray(); seen.resize(N * N); var start: int = ix.call(Geo.TOWNS[0].p); var edge := {}; var open := [start]; seen[start] = 1
	for top in 11:
		for k in edge.keys(): if lv.call(k) <= top and not seen[k]: seen[k] = 1; open.append(k)
		while not open.is_empty():
			var k: int = open.pop_back(); var i := k % N; var j := k / N
			for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var x: int = i + o[0]; var y: int = j + o[1]; if x < 1 or y < 1 or x > N - 2 or y > N - 2: continue
				var q := y * N + x
				if seen[q] or H[q] < 0.6 or absf(H[q] - H[k]) > 4.4 or d.block[y * 2 * M + x * 2] or (d.biome[q] == Geo.B.LAVA and H[q] < Geo.LAVA_Y): continue
				if lv.call(q) > top: edge[q] = true; continue
				seen[q] = 1; open.append(q)
		var b: int = order[top]; var tot := 0; var got := 0
		for q in N * N: if d.biome[q] == b and H[q] > 0.6: tot += 1; got += seen[q]
		var goals := []
		for t in Geo.TOWNS: if t.b == b: goals.append(["town", t.p])
		for a in Geo.ARENAS: if a.b == b: goals.append(["boss", a.p])
		var camps := d.poi.filter(func(p): return p.t == "camp" and p.b == b); var near := func(p: Vector2) -> bool:
			for dx in range(-3, 4): for dz in range(-3, 4): if seen[ix.call(p + Vector2(dx, dz) * 4.0)]: return true
			return false
		var miss := goals.filter(func(g): return not near.call(g[1])).map(func(g): return g[0]); var lost := camps.filter(func(c): return not near.call(Vector2(c.p.x, c.p.z))).size()
		check("level %d, %s: on foot without anything harder (%d%% of it, %d camps, %d cut off)" % [top + 1, Geo.BIOME_NAME[b], 100 * got / maxi(tot, 1), camps.size(), lost], miss.is_empty() and got > tot * 0.4 and (camps.size() > 1 or top == 10) and (lost * 4 <= camps.size() or b == Geo.B.ISLAND))      # the resort's camps may take a short swim
	var names := {}; for p in d.poi: if p.t == "station": names[p.n] = names.get(p.n, 0) + 1
	check("station names are unique (%d)" % names.size(), names.values().all(func(n): return n == 1))
	print(fails, " failures"); quit(fails)
