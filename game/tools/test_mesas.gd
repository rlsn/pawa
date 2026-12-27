extends SceneTree
## godot --headless --path game -s tools/test_mesas.gd
const GRID := (Geo.N - 1) * 2
const GROVE_RADIUS := 27.0
const TRUNK_GAP := 3.8

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var failures := 0
	var shuffled := 0
	for id in 11:
		var d: WorldData
		if id == 0:
			d = load("res://data/world.res")
		else:
			var g := WorldGen.new(id)
			if not await g.land():
				print("Map ",id," skipped by world generator (disconnected ground)")
				continue
			d = await g.finish()
			shuffled += 1
		var w = load("res://world/world.gd").new()
		w.data = d
		w.H = d.heights
		w.blk = d.block
		var buildings := d.block.duplicate()
		w.springs.build(w)
		var maples := _maples(d)
		w.refine_ground()
		if buildings != d.block:
			print("Map ",id," changed the original building grid")
			failures += 1
		failures += _check(w,buildings)
		failures += _standing(w)
		var issue := _groves(w,maples)
		if not issue.is_empty():
			print("Map ",id," maple groves: ",issue)
			failures += 1
		w.surface.free()
		w.free()
	if shuffled == 0:
		print("No shuffled map tested")
		failures += 1
	print(failures," failures")
	quit(failures)

func _standing(w) -> int:
	var failures := 0
	var target := 0
	var live := 0
	var with_wind := 0
	var layers = load("res://world/realms.gd")
	for kind in ["maple","dead"]:
		var total := 0
		var standing := 0
		for cell in w.data.props:
			if not w.data.props[cell].has(kind): continue
			var src: PackedFloat32Array = w.data.props[cell][kind]
			for i in src.size()/6:
				var cut: bool = w.badlands.thinned(cell,kind,i)
				if layers.layer(cell)!=0 or w.biome(src[6*i],src[6*i+2])!=Geo.B.GRAVE:
					if cut: failures += 1
					continue
				total += 1
				if cut: continue
				standing += 1
				var p := Vector2(src[6*i],src[6*i+2])
				if not w.badlands.root_size.has(p): failures += 1
				elif not is_equal_approx(src[6*i+4],w.badlands.root_size[p]*w.badlands.TREE_SCALE): failures += 1
				if absf(angle_difference(src[6*i+3],-w.badlands._wind(p)))<0.35: with_wind += 1
		print("Map ",Geo.map," ",kind," standing ",standing," of ",total)
		target += roundi(total/3.0)
		live += standing
	# Leaders recruit across both species. The budget belongs to the biome.
	print("Map ",Geo.map," stems following wind ",with_wind," / ",live)
	if live!=roundi(target*0.5) or live!=w.badlands.root_size.size(): failures += 1
	if with_wind<live*0.72 or with_wind==live: failures += 1
	return failures

func _maples(d: WorldData) -> Dictionary:
	var trees := {}
	for cell in d.props:
		if d.props[cell].has("maple"): trees[cell] = d.props[cell].maple.duplicate()
	return trees

func _groves(w, before: Dictionary) -> String:
	var after := _maples(w.data)
	if before.keys()!=after.keys(): return "changed save cells"
	var mature := PackedVector2Array()
	var young := PackedVector2Array()
	var area = w.springs.wastes
	for cell in before:
		var old: PackedFloat32Array = before[cell]
		var row: PackedFloat32Array = after[cell]
		if row.size()<old.size() or row.size()%6: return "invalid buffer in %s" % cell
		for i in range(0,row.size(),6):
			var p := Vector2(row[i],row[i+2])
			if i<old.size():
				# Refining terrain may change Y, but the saved prop ID must still identify the same tree.
				for j in [0,2,5]:
					if old[i+j]!=row[i+j]: return "changed original tree %s/%d" % [cell,i/6]
				if w.badlands.root_size.has(p):
					if w.badlands.root_size[p]!=old[i+4] or w.badlands.root_yaw[p]!=old[i+3]: return "lost original size or angle"
				elif row[i+3]!=old[i+3] or row[i+4]!=old[i+4]: return "changed an unselected tree"
				if w.biome(p.x,p.y)==Geo.B.GRAVE: mature.append(p)
				continue
			if not p.is_finite() or Vector2i((p/Geo.CELL).floor())!=cell: return "wrong cell at %s" % p
			if not area._free(p,true) or area._cliff(p): return "obstructed planting at %s" % p
			if not Vector3(row[i+3],row[i+4],row[i+5]).is_finite() or row[i+4]<=0: return "invalid sapling at %s" % p
			if not is_equal_approx(row[i+1],w.ground(p.x,p.y)): return "unseated tree at %s" % p
			for q in young:
				if p.distance_to(q)<TRUNK_GAP: return "crowded saplings at %s" % p
			young.append(p)
	# Compare gains per original tree, independent of how much woodland the map has.
	var dense := 0
	var dense_gain := 0
	var sparse_gain := 0
	for p in mature:
		var neighbours := -1 # exclude the tree itself
		for q in mature:
			if p.distance_to(q)<GROVE_RADIUS: neighbours += 1
		# A neighbouring grove can extend up to 8.4 m towards a lone tree.
		var gap := 18.0 if neighbours==0 else TRUNK_GAP
		var gain := 0
		for q in young:
			var d := p.distance_to(q)
			if d<gap: return "lost trunk clearance at %s" % p
			if d<GROVE_RADIUS: gain += 1
		if neighbours>=6:
			dense += 1
			dense_gain += gain
		else: sparse_gain += gain
	print("Map ",Geo.map," original maples ",mature.size(),", saplings ",young.size())
	if young.is_empty(): return "missing saplings"
	var sparse := mature.size()-dense
	if dense>0 and sparse>0 and float(dense_gain)/dense<=float(sparse_gain)/sparse:
		return "no preference for dense groves"
	return ""

func _check(w, buildings: PackedByteArray) -> int:
	var failures := 0
	var peaks: Array[Vector4] = []
	var strike_id := 0
	for pillar: Vector4 in w.mesas.pillars:
		var yaw: float = w.mesas.strikes[strike_id]
		strike_id += 1
		var p := Vector2(pillar.x,pillar.y)
		if not pillar.is_finite() or pillar.z <= 0.0 or pillar.w <= 0.0:
			print("Map ",Geo.map," invalid pillar ",pillar)
			failures += 1
			continue
		var conflict := _footprint(w,buildings,p,pillar.z)
		if not conflict.is_empty():
			print("Map ",Geo.map," pillar ",pillar," ",conflict)
			failures += 1
		# Count distinct tall outcrops, even when one has several spires.
		if pillar.w < 10.0: continue
		if not _pointed(w.mesas,pillar,yaw):
			print("Map ",Geo.map," invalid taper or blunt tip at ",p)
			failures += 1
		var separate := true
		for other in peaks:
			if p.distance_to(Vector2(other.x,other.y)) <= pillar.z + other.z:
				separate = false
				break
		if separate: peaks.append(pillar)
	print("Map ",Geo.map," pillars ",w.mesas.pillars.size(),", distinct peaks ",peaks.size())
	if peaks.size() < 4:
		print("Expected at least four separate peaks of 10 m or more")
		failures += 1
	# Player._camp() drops the player three metres south of a station.
	for stop in w.data.poi:
		if stop.t not in ["spawn","station"]: continue
		var q := Vector2(stop.p.x,stop.p.z + (3.0 if stop.t == "station" else 0.0))
		if w.blocked(q.x,q.y) and not buildings[_index(q)]:
			print("Map ",Geo.map," blocked ",stop.t," arrival at ",q)
			failures += 1
	return failures

# Check the rendered geometry, including the real seeded cut and lean.
func _pointed(mesas, pillar: Vector4, yaw: float) -> bool:
	var m := Mk.new()
	mesas.rng.seed = hash(Vector2i(pillar.x,pillar.y))+Geo.map
	var tilt: float = mesas.rng.randf_range(-0.23,0.28)
	var r := pillar.z*0.96
	var h := pillar.w
	mesas._column(m,Vector3(pillar.x,0.0,pillar.y),r,h,yaw,h<pillar.z*1.9,tilt)
	var tip := Vector2(pillar.x,pillar.y)+Vector2.from_angle(yaw)*r*tilt
	var apex := false
	for v in m.v:
		if not v.is_finite() or v.y>h+0.001: return false
		var distance := Vector2(v.x,v.z).distance_to(tip)
		if v.y>0.94*h and distance>r*0.18: return false
		if v.y>h-0.001:
			if distance>0.001: return false
			apex = true
	return apex

func _index(p: Vector2) -> int:
	return floori((p.y + Geo.HALF) * 0.5) * GRID + floori((p.x + Geo.HALF) * 0.5)

# Sample every 1 m trail texel inside the footprint. The 2 m runtime
# occupancy grid includes the pillars, so use the original for buildings.
func _footprint(w, buildings: PackedByteArray, p: Vector2, radius: float) -> String:
	if w.biome(p.x,p.y) != Geo.B.GRAVE: return "outside the badlands"
	if not w.blocked(p.x,p.y): return "missing from the runtime occupancy grid"
	var area = w.springs.wastes
	var bounds := Rect2i(area.origin,area.size_m)
	for z in range(floori(p.y-radius),ceili(p.y+radius)):
		for x in range(floori(p.x-radius),ceili(p.x+radius)):
			var q := Vector2(x+0.5,z+0.5)
			if p.distance_squared_to(q) > radius*radius: continue
			if not bounds.has_point(Vector2i(x,z)): return "outside the trail map at %s" % q
			if w.ground(q.x,q.y) <= 0.0: return "in water at %s" % q
			if buildings[_index(q)]: return "over a building at %s" % q
			if Extras.road(w.data,q) <= 4.5: return "on a road at %s" % q
			var c: Color = area.field.get_pixelv(Vector2i(x,z)-area.origin)
			if c.g > 0.02: return "on a trail at %s" % q
			if c.a > 0.02: return "over a point of interest at %s" % q
	return ""
