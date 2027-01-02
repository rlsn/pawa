extends SceneTree
## Can everyone get everywhere?  godot --headless --path game -s tools/test_world.gd [-- first last]
## With numbers: on the random maps from the first to the last, instead of the classic one.
## Floods dry, walkable ground from the first town, letting in one level at a time: every biome,
## its town, its boss and its camps must be reachable without setting foot in a harder place.
var fails := 0
func check(t: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", t); if not ok: fails += 1

func _init() -> void:
	var a := OS.get_cmdline_user_args(); if a.is_empty(): var w: WorldData = load("res://data/world.res"); _map(w, true); _stack(w); _cans(w); _stands(w); _slots(); await _same(); print(fails, " failures"); quit(fails); return
	var turned := []; var marks := {}
	for sd in range(int(a[0]), int(a[1]) + 1):
		var g := WorldGen.new(sd); if not await g.land(): turned.append(sd); continue
		var d := await g.finish(); print("map ", sd, ": ", " > ".join(Geo.ARENAS.map(func(q): return Geo.B.keys()[q.b]))); _map(d, false); _stack(d); _cans(d); _stands(d)
		check("a way down to The Backlog, on dry land in The Crunch, away from everything", _gate(d, g)); _clear_roads(g); check("no two maps are the same", not marks.has(g.mark())); marks[g.mark()] = true
	print("turned down before anybody saw them: ", turned); check("most numbers give a good map", turned.size() * 2 <= int(a[1]) - int(a[0]) + 1); Geo.shuffle(0); print(fails, " failures"); quit(fails)

func _slots() -> void:
	## In a browser the 2D renderer keeps the texture slots from 8 up for itself, and slot 0. What a 2D shader puts there is lost without an error.
	var over := []; var seen := 0
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader"): continue
		var s: Shader = load("res://shaders/" + f); if s.get_mode() != Shader.MODE_CANVAS_ITEM: continue
		var n := s.get_shader_uniform_list().filter(func(u): return u.type == TYPE_OBJECT).size(); seen += n; if n > 7: over.append("%s: %d" % [f, n])
	check("no 2D shader has more textures than a browser has room for %s" % [over], over.is_empty() and seen > 0)

func _same() -> void:
	## The generator still makes the map that ships, and the same number always makes the same map.
	var o: WorldData = load("res://data/world.res"); var g := WorldGen.new(0); await g.land(); var d := await g.finish()
	if OS.get_name() == "Windows": check("the classic map comes out as it was", o.heights == d.heights and o.block == d.block and o.boxes == d.boxes and o.props.hash() == d.props.hash() and o.kit.hash() == d.kit.hash())
	else:      # it was baked on Windows, and other processors round the last digit another way. Whoever plays runs the same build in a browser
		var off := 0; for i in o.heights.size(): if absf(o.heights[i] - d.heights[i]) > 0.1: off += 1
		check("the classic map comes out nearly as it was (%d of %d heights differ)" % [off, o.heights.size()], off * 200 < o.heights.size() and absi(o.boxes.size() - d.boxes.size()) * 20 < o.boxes.size())
	var marks := []; for sd in [5, 6, 5]: g = WorldGen.new(sd); await g.land(); await g.finish(); marks.append(g.mark())
	check("the same number, the same map; another number, another one", marks[0] == marks[2] and marks[0] != marks[1]); Geo.shuffle(0); check("and the classic order is back", Geo.ARENAS[1].boss == "hermit" and Geo.REALMS[2].gate.x == 532.0)

func _stack(d: WorldData) -> void:
	## The hidden places share the world with everything else, so there must be room above, below and beside the map.
	var c1: Vector2 = Geo.REALMS[1].c; var c2: Vector2 = Geo.REALMS[2].c; var c3: Vector2 = Geo.REALMS[3].c; var g: Vector3 = Geo.REALMS[2].gate; var rd: RealmData = load("res://data/realms.res"); var N := Geo.N; var H := d.heights; var top := 0.0; var low := 0.0; var land := 0
	for j in N: for i in N:
		var p := Vector2(i * 4.0 - Geo.HALF, j * 4.0 - Geo.HALF); var h := H[j * N + i]
		if maxf(absf(p.x - c1.x), absf(p.y - c1.y)) < 240.0: top = maxf(top, h)
		if maxf(absf(p.x - c2.x), absf(p.y - c2.y)) < Geo.RHALF: low = minf(low, h)
		if h > -1.0 and p.distance_to(c3) < 200.0: land += 1      # the sea bed makes room, see Realms.carve
	var b := d.boxes; for o in range(0, b.size(), 7): if maxf(absf(b[o] - c1.x), absf(b[o + 2] - c1.y)) < 240.0: top = maxf(top, b[o + 1] + b[o + 4] * 0.5)
	var under: float = Array(rd.tops[0]).min() + Geo.REALMS[1].y; var roof: float = Array(rd.tops[1]).max() + Geo.REALMS[2].y; check("the islands hang free (%d m, the highest thing below is %d m)" % [under, top], top < under and under > 250.0)
	check("the caves lie under everything (%d m, the ground above them comes down to %d m)" % [roof, low], roof < Geo.CAVE_Y and Geo.CAVE_Y < low); check("the hole in the sea is in the sea (%d points of land), and beside the caves" % land, land < 12 and maxf(absf(c2.x - c3.x), absf(c2.y - c3.y)) > Geo.RHALF + Geo.DEEP_R - 41.0 and Geo.REALMS[3].gate.length() < 1200.0)
	var w := Vector2(Geo.REALMS[3].gate.x, Geo.REALMS[3].gate.z); var beach := 1e9; var dry := 1e9
	for j in N: for i in N: if H[j * N + i] > 0.0: var q := w.distance_to(Vector2(i * 4.0 - Geo.HALF, j * 4.0 - Geo.HALF)); dry = minf(dry, q); beach = minf(beach, q) if d.biome[j * N + i] == Geo.B.ISLAND else beach
	if Geo.beach_at_sea(): check("the whirlpool is right beside the beach (%d m), and all of it in the water (%d m)" % [beach, dry], beach < 90.0 and dry > 34.0)
	else: print("  a map from before, with the beach at the lake: %d m from there to the whirlpool" % beach); check("  which is in the water all the same (%d m)" % dry, dry > 30.0)
	var at := func(p: Vector2) -> int: return clampi(roundi((p.y + Geo.HALF) / 4.0), 0, N - 1) * N + clampi(roundi((p.x + Geo.HALF) / 4.0), 0, N - 1)
	check("all of the pit is in The Crunch", range(24).all(func(k): var u := Vector2(g.x, g.z) + Vector2.from_angle(k * TAU / 24) * (Geo.PIT + 6.0); return d.biome[at.call(u)] == Geo.B.LAVA and H[at.call(u)] > Geo.LAVA_Y) and c2.distance_to(Vector2(g.x, g.z - 200.0)) < 0.1)

func _cans(d: WorldData) -> void:
	## The drink machine beside every shop has room, and so has whoever stands in front of it. The map does not know about it, see Geo.CANS.
	var bad := []; var b := d.boxes; var H := d.heights
	var flat := func(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
	var shops := d.poi.filter(func(p): return p.t == "shop"); var stops := d.poi.filter(func(p): return p.t == "station")
	var risky: Array = shops.filter(func(p): return Geo.ARENAS.any(func(a): return a.p.distance_to(flat.call(p.p)) < a.r + 25.0)).map(func(p): return p.n); check("no shop is beside a boss %s" % [risky], risky.is_empty())
	var far: Array = shops.filter(func(p): return stops.all(func(q): return flat.call(q.p).distance_to(flat.call(p.p)) > 45.0)).map(func(p): return p.n); check("and every shop is beside a station %s" % [far], far.is_empty() and shops.size() == Geo.TOWNS.size() + 1)
	var lone: Array = shops.filter(func(p): return not d.poi.any(func(q): return q.t == "gacha" and flat.call(q.p).distance_to(flat.call(p.p)) < 32.0)).map(func(p): return p.n); check("and has a gacha machine near it %s" % [lone], lone.is_empty())
	for s in d.poi.filter(func(p): return p.t == "shop"):
		var o := Transform3D(Basis(Vector3.UP, s.yaw), s.p) * Transform3D(Basis(), Geo.CANS); var back := o.affine_inverse()
		for c in d.props: for t in d.props[c]:
			var l: PackedFloat32Array = d.props[c][t]
			for i in range(0, l.size(), 6): var q := back * Vector3(l[i], l[i + 1], l[i + 2]); var r: float = PropLib.INFO[t].r * l[i + 4]; if absf(q.x) < 2.15 + r and q.z > -0.5 - r and q.z < 1.6 + r: bad.append([s.n, t, q.snappedf(0.1)])
		for i in range(0, b.size(), 7):
			if Vector2(b[i] - o.origin.x, b[i + 2] - o.origin.z).length() > 40.0: continue
			var w := (Transform3D(Basis(Vector3.UP, b[i + 6]), Vector3(b[i], b[i + 1], b[i + 2]))).affine_inverse() * o; var hit := false
			for x in range(-4, 5): for z in range(-1, 4): var q := w * Vector3(x * 0.53, 1.0, z * 0.5); hit = hit or absf(q.x) < b[i + 3] * 0.5 and absf(q.y) < b[i + 4] * 0.5 and absf(q.z) < b[i + 5] * 0.5
			if hit: bad.append([s.n, "wall", back * Vector3(b[i], b[i + 1], b[i + 2])])
		for x in [-2.1, 2.1]: for z in [0.0, 1.5]:
			var q := o * Vector3(x, 0, z); var h := H[clampi(roundi((q.z + Geo.HALF) / 4.0), 0, Geo.N - 1) * Geo.N + clampi(roundi((q.x + Geo.HALF) / 4.0), 0, Geo.N - 1)]
			if absf(h - q.y) > 0.4: bad.append([s.n, "ground", snappedf(h - q.y, 0.1)])
	check("room for a drink machine beside every shop %s" % [bad if bad else ""], bad.is_empty())

func _crater(d: WorldData, classic: bool) -> void:
	## The station of Burn Rate stands on the floor of the crater, with nothing in the way of whoever steps out of the train.
	var a := Geo.arena("burnrate"); var c: Vector2 = a.p; var all := d.poi.filter(func(p): return p.t == "station" and p.n == Geo.BOSS_NAME.burnrate + " Outskirts"); var s := Vector2(all[0].p.x, all[0].p.z)
	if classic: s = WorldGen.crater_stop(a)      # the file still has the old place, see World.setup
	var bad := []; if all.size() != 1 or s.distance_to(c) > a.r + 0.1: bad.append("not in the crater")
	for x in range(-3, 4): for z in range(-3, 6):
		var h: float = d.heights[clampi(roundi((s.y + z + Geo.HALF) / 4.0), 0, Geo.N - 1) * Geo.N + clampi(roundi((s.x + x + Geo.HALF) / 4.0), 0, Geo.N - 1)]
		if absf(h - a.h) > 1.5: bad.append("ground %.1f" % (h - a.h))
	for p in d.poi: if p != all[0] and Vector2(p.p.x, p.p.z).distance_to(s) < 7.0: bad.append(p.t)
	for q in d.props: for t in d.props[q]:
		var l: PackedFloat32Array = d.props[q][t]
		for i in range(0, l.size(), 6): if Vector2(l[i], l[i + 2]).distance_to(s) < 4.0: bad.append(t)
	var b := d.boxes
	for i in range(0, b.size(), 7): if Vector2(b[i], b[i + 2]).distance_to(s) < 4.0 + maxf(b[i + 3], b[i + 5]) * 0.5: bad.append("wall")
	check("the station of Burn Rate is in the crater, on level ground and with room around it %s" % [bad if bad else ""], bad.is_empty())

func _stands(d: WorldData) -> void:
	## Every town has training dummies: on the ground, in nothing and nobody's way.
	var bad := []; var l := Extras.stands(d); var b := d.boxes
	for i in Geo.TOWNS.size():
		var t: Dictionary = Geo.TOWNS[i]; var at: Array = l[i] if t.b else d.poi.filter(func(p): return p.t == "dummy").map(func(p): return p.p)
		if at.size() != Extras.STANDS: bad.append([t.n, "how many", at.size()]); continue
		if t.b == 0: continue
		for q: Vector3 in at:
			if Vector2(q.x, q.z).distance_to(t.p) > t.r: bad.append([t.n, "out of town"])
			if Extras.road(d, Vector2(q.x, q.z)) < 5.0: bad.append([t.n, "road"])
			if absf(d.heights[clampi(roundi((q.z + Geo.HALF) / 4.0), 0, Geo.N - 1) * Geo.N + clampi(roundi((q.x + Geo.HALF) / 4.0), 0, Geo.N - 1)] - q.y) > 0.4: bad.append([t.n, "ground"])
			for o in range(0, b.size(), 7):
				var w := Transform3D(Basis(Vector3.UP, b[o + 6]), Vector3(b[o], b[o + 1], b[o + 2])).affine_inverse() * (q + Vector3.UP); if absf(w.x) < b[o + 3] * 0.5 + 0.6 and absf(w.y) < b[o + 4] * 0.5 and absf(w.z) < b[o + 5] * 0.5 + 0.6: bad.append([t.n, "wall"])
			for c in d.props: for k in d.props[c]:
				var p: PackedFloat32Array = d.props[c][k]
				for j in range(0, p.size(), 6): if Vector2(p[j] - q.x, p[j + 2] - q.z).length() < PropLib.INFO[k].r * p[j + 4] + 0.6: bad.append([t.n, k])
			for p in d.poi: if p.p.distance_to(q) < 4.0: bad.append([t.n, p.t])
	check("training dummies in every town %s" % [bad if bad else ""], bad.is_empty())
	bad = []; var toys := Extras.toys(d)
	for i in toys.size():
		var t: Dictionary = toys[i].town
		for k in ["ball", "bench", "bell"]:
			var q: Vector3 = toys[i][k]; if Vector2(q.x, q.z).distance_to(t.p) > t.r: bad.append([t.n, k, "out of town"])
			for s in l[i]: if s.distance_to(q) < 5.0: bad.append([t.n, k, "dummy"])
			for o in range(0, b.size(), 7):
				var v := Transform3D(Basis(Vector3.UP, b[o + 6]), Vector3(b[o], b[o + 1], b[o + 2])).affine_inverse() * (q + Vector3.UP); if absf(v.x) < b[o + 3] * 0.5 + 1.0 and absf(v.y) < b[o + 4] * 0.5 and absf(v.z) < b[o + 5] * 0.5 + 1.0: bad.append([t.n, k, "wall"])
	check("a ball, a bell and a bench in every town %s" % [bad if bad else ""], bad.is_empty() and toys.size() == Geo.TOWNS.size())

func _clear_roads(g: WorldGen) -> void:
	## Nothing tall and solid on a road, away from the city and the edge of an arena, and no mountain either.
	var bad := 0; var shops := 0      # a road out of town may graze the shop, on the classic map as well
	for i in g.boxes.size() / 7:
		var o := i * 7; var p := Vector2(g.boxes[o], g.boxes[o + 2]); if g.boxes[o + 4] < 4.0 or g.boxes[o + 1] - g.boxes[o + 4] * 0.5 > g.hat(p.x, p.y) + 3.0 or p.distance_to(Geo.CITY) < Geo.CITY_R + 20.0: continue
		if g.rd_at(p.x, p.y) < 4.0 + minf(g.boxes[o + 3], g.boxes[o + 5]) * 0.4 and not Geo.ARENAS.any(func(a): return p.distance_to(a.p) < a.r + 1.0):
			if Geo.TOWNS.any(func(t): return p.distance_to(t.p) < t.r): shops += 1; continue
			bad += 1; print("     in the way:  ", p.round(), " size ", Vector3(g.boxes[o + 3], g.boxes[o + 4], g.boxes[o + 5]).snappedf(0.1), " road ", snappedf(g.rd_at(p.x, p.y), 0.1), " town ", Geo.TOWNS.map(func(t): return int(t.p.distance_to(p) - t.r)).min(), " arena ", Geo.ARENAS.map(func(t): return int(t.p.distance_to(p) - t.r)).min())
	check("no landmark stands on a road (%d walls of shops do), the volcano %d m and the peak %d m away from the next one" % [shops, mini(int(g.rd_at(g.cone.x, g.cone.y)), 99), mini(int(g.rd_at(g.peak.x, g.peak.y)), 99)], bad == 0 and g.rd_at(g.cone.x, g.cone.y) > 24.0)

func _gate(d: WorldData, g: WorldGen) -> bool:
	var q: Vector3 = Geo.REALMS[2].gate; var p := Vector2(q.x, q.z)
	return g.biome_at(p.x, p.y) == Geo.B.LAVA and q.y > Geo.LAVA_Y and absf(g.hat(p.x, p.y) - q.y) < 0.5 and Geo.TOWNS.all(func(t): return t.p.distance_to(p) > t.r + 8.0) and Geo.ARENAS.all(func(t): return t.p.distance_to(p) > t.r + 4.0) and g.rd_at(p.x, p.y) > Geo.PIT + 8.0 and d.poi.all(func(o): return Vector2(o.p.x, o.p.z).distance_to(p) > Geo.PIT + 8.0) and g.walks(p)

func _map(d: WorldData, all: bool) -> void:
	var N := Geo.N; var H := d.heights; var M := (N - 1) * 2
	var ix := func(p: Vector2) -> int: return clampi(roundi((p.y + Geo.HALF) / 4.0), 0, N - 1) * N + clampi(roundi((p.x + Geo.HALF) / 4.0), 0, N - 1)
	var lv := func(k: int) -> int: return Geo.LEVEL[d.biome[k]]
	var order := range(Geo.MAIN); order.sort_custom(func(a, b): return Geo.LEVEL[a] < Geo.LEVEL[b])
	check("eleven biomes on eleven different levels", order.map(func(b): return Geo.LEVEL[b]) == range(11))
	# who touches whom, in metres of shared border on dry land
	var touch := {}
	for j in N - 1: for i in N - 1:
		var k := j * N + i; if H[k] < 0.6: continue
		for q in [k + 1, k + N]:
			if d.biome[q] == d.biome[k] or H[q] < 0.6: continue
			var a: int = lv.call(k); var b: int = lv.call(q); var key := Vector2i(mini(a, b), maxi(a, b)); touch[key] = touch.get(key, 0) + 4
	for k in range(1, 11): check("level %d borders level %d (%d m)" % [k + 1, k, touch.get(Vector2i(k - 1, k), 0)], touch.get(Vector2i(k - 1, k), 0) > (60 if all else 20))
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
	var low: float = d.poi.filter(func(p): return p.t in ["station", "beacon"]).map(func(p): return p.p.y).min(); check("no station and no boss stands in the water (the lowest at %.1f m)" % low, low > 0.6)
	check("station names are unique (%d)" % names.size(), names.values().all(func(n): return n == 1))
	_crater(d, all)
	if not all: return
	# the hidden places
	var rd: RealmData = load("res://data/realms.res"); var R := Geo.RN
	for r in [1, 2, 3]:
		var c := Vector2.ZERO; var F: PackedFloat32Array = rd.floors[r - 1]; var O: PackedByteArray = rd.open[r - 1]; var L: PackedByteArray = (rd.lit[r - 1] as Image).get_data(); var here := rd.poi.filter(func(p): return p.b == Geo.REALMS[r].b)
		var at := func(p: Vector2) -> int: return clampi(roundi((p.y - c.y + Geo.RHALF) / 4.0), 0, R - 1) * R + clampi(roundi((p.x - c.x + Geo.RHALF) / 4.0), 0, R - 1)
		var land := func(k: int) -> bool: var i := k % R; var j := k / R; return i > 0 and j > 0 and i < R - 1 and j < R - 1 and (O[j * (R - 1) + i] == 1 or r == 3 and O[j * (R - 1) + i] > 0)
		var light := func(k: int) -> float: return (L[k * 3] * 0.3 + L[k * 3 + 1] * 0.59 + L[k * 3 + 2] * 0.11) / 127.5
		check("%s has a way out, a boss, chests and camps, all on solid ground" % Geo.BIOME_NAME[Geo.REALMS[r].b], ["exit", "beacon", "chest", "camp"].all(func(t): return here.any(func(p): return p.t == t)) and here.all(func(p): return p.t in ["pad", "vent"] or land.call(at.call(Vector2(p.p.x, p.p.z))) or r == 3))
		if r == 1: continue
		# on foot in the cave, along the bottom in the sea
		var been := {}; var todo := [at.call(c + Vector2(Geo.REALMS[r].in.x, Geo.REALMS[r].in.z))]; been[todo[0]] = true
		while not todo.is_empty():
			var k: int = todo.pop_back()
			for q in [k + 1, k - 1, k + R, k - R]: if not been.has(q) and land.call(q) and (r == 3 or absf(F[q] - F[k]) < 4.4 and F[q] > Geo.LAVA_Y): been[q] = true; todo.append(q)
		var lost := here.filter(func(p): var k: int = at.call(Vector2(p.p.x, p.p.z)); return not [k, k + 1, k - 1, k + R, k - R].any(func(q): return been.has(q))); check("  everything in it can be reached (%d places)" % here.size(), lost.is_empty())
		var arena := []; var rest := []; for k in been: (arena if Vector2(k % R * 4.0 - Geo.RHALF, k / R * 4.0 - Geo.RHALF).distance_to(Geo.hidden(r).at) < Geo.hidden(r).r - 4.0 else rest).append(light.call(k))
		print("  light in the arena %.2f to %.2f, elsewhere %d%% is dark" % [arena.min(), arena.max(), 100 * rest.filter(func(v): return v < 0.22).size() / rest.size()])
		check("  the boss is never in the dark", arena.min() > 0.3); check("  other parts are", rest.filter(func(v): return v < 0.22).size() > rest.size() / 5)
