extends SceneTree
## godot --headless --path game -s tools/test_springs.gd
func _init() -> void:
	run.call_deferred()

func run() -> void:
	var failures := _leaf_mask()
	for id in 11:
		var d: WorldData
		if id == 0: d = load("res://data/world.res")
		else:
			var g := WorldGen.new(id)
			if not await g.land(): continue
			d = await g.finish()
		var w = load("res://world/world.gd").new()
		w.data = d; w.H = d.heights; w.blk = d.block
		var keys := d.props.keys().map(func(k): return d.props[k].keys())
		var start := Time.get_ticks_msec()
		w.springs.build(w)
		w.refine_ground()
		print("map ",id,": ",w.springs.paths.size()," of ",w.springs.stops.size()," routes (",Time.get_ticks_msec()-start," ms)")
		if w.springs.neighbours.size() != w.springs.blend.REGIONS.size()-1: failures += 1
		failures += _forest(w)
		for area in [w.springs,w.springs.wastes]+w.springs.neighbours:
			failures += _region(w,area,id == 0)
		if id == 0:
			failures += _silhouettes(w)
			failures += _boundary(w.springs.blend,Vector3(-1,0,0),Vector3(-150,0,366),1)
			failures += _boundary(w.springs.blend,Vector3(0,0,1),Vector3(46,0,630),2)
		if keys != d.props.keys().map(func(k): return d.props[k].keys()):
			print("Map stamp would invalidate saved POI numbers")
			failures += 1
		if id == 0 and w.springs.stops.filter(func(e): return e.t == "camp").size() != 9:
			failures += 1
		w.surface.free()
		w.free()
	print(failures, " failures")
	quit(failures)

func _region(w, area, classic: bool) -> int:
	var failures := 0
	var town: Vector2 = Geo.town(area.region).p
	var index: int = area.blend.CHANNEL.get(area.region,-1)
	var centre: Vector3 = area.blend.sample(Vector3(town.x,0,town.y))
	if area.region == Geo.B.GRAVE:
		if area.blend.sample_wastes(Vector3(town.x,0,town.y)) < 0.89: failures += 1
	elif index < 0 or centre[index] < 0.89: failures += 1
	if area.region == Geo.B.ZEN:
		var art = load("res://world/zen_landmarks.gd")
		if not art.gate(w).is_finite() or not art._frame(w,true).origin.is_finite():
			print("Missing meadow landmark on map ",Geo.map)
			failures += 1
		if area.blend.sample_zen(Vector3(town.x,0,town.y)) < 0.89: failures += 1
		var middle: Vector2 = area.arena.p
		if area.field.get_pixelv(Vector2i(middle)-area.origin).a<0.97: failures += 1
		failures += _pasture(w,area,classic)
	elif area.blend.sample_zen(Vector3(town.x,0,town.y))>0.02: failures += 1
	print("  ",Geo.BIOME_NAME[area.region]," ",area.paths.size(),"/",area.stops.size()," routes, ",area.buoys.size()," buoys")
	var required: Array = {
		Geo.B.GRAVE: [],
		Geo.B.PLAINS: ["fern","reed","bells","ledge","flowers","shrub","clover","daisy"],
		Geo.B.FOREST: ["fern","sword","shrub","salal","ledge","caps","anemone","violet"],
		Geo.B.ISLAND: ["fan","oats","runner","seagrape","shelf","bindweed"],
		Geo.B.ZEN: ["fern","reed","shrub","iris","cotton","spirea"],
	}[area.region]
	for kind in area.details:
		var count := 0
		for group in area.details[kind].values():
			count += group.size()
			for xf: Transform3D in group:
				var p := Vector2(xf.origin.x,xf.origin.z)
				if area.region == Geo.B.ZEN:
					var root_height: float = w.ground(p.x,p.y)
					if absf(xf.origin.y+0.08-root_height)>0.01 or p.distance_to(area.arena.p)<area.arena.r+6.0:
						print("Invalid meadow root ",kind," at ",p)
						failures += 1
				var pixel: Color = area.field.get_pixelv(Vector2i(p-Vector2(area.origin)))
				if pixel.g > 0.02 or pixel.a > 0.02 or w.blocked(p.x,p.y) or w.biome(p.x,p.y) != area.region:
					print("Misplaced ",kind," at ",p)
					failures += 1
		if classic:
			print("  ",kind," placements: ",count)
			if count > 0: required.erase(kind)
	if classic:
		if not required.is_empty():
			print("Missing ",required," in ",Geo.BIOME_NAME[area.region])
			failures += required.size()
		if area.region != Geo.B.GRAVE: failures += _shrub_groups(area.details.seagrape if area.region == Geo.B.ISLAND else area.details.shrub)
		if area.region == Geo.B.ISLAND and area.buoys.is_empty(): failures += 1
	if area.region == Geo.B.ISLAND: failures += _headlands(w,area,classic)
	for p: Vector2 in area.buoys.values():
		if w.ground(p.x,p.y) >= 0 or Geo.deep(p.x,p.y): failures += 1
	failures += area.stops.size()-area.paths.size()
	for line in area.paths:
		if line[-1].distance_to(town) > 2.0: failures += 1
		for i in range(1,line.size()):
			var p: Vector2 = line[i-1].lerp(line[i],0.5)
			if area.region == Geo.B.ISLAND and w.ground(p.x,p.y) < 0.1:
				if Geo.deep(p.x,p.y): failures += 1
				continue
			var dirt: bool = area.field.get_pixelv(Vector2i(p - Vector2(area.origin))).g > 0.38
			if w.ground(p.x,p.y) < 0.1 or w.blocked(p.x,p.y) or (not dirt and Extras.road(w.data,p) > 5.0):
				print("bad segment ",line[0], " at ",p)
				failures += 1
	return failures

func _pasture(w,area,classic: bool) -> int:
	if not area.pads or area.pads.get_size()!=Vector2(area.size_m): return 1
	if not area.details.ledge.is_empty() or not area.gravel.is_empty(): return 1
	# On every layout there should be open banks of both colours, as well
	# as a substantial area in the middle of the gradient.
	var wash: Image = area.texture.get_image()
	if wash:
		var swatches := Vector3i.ZERO
		for y in range(0,wash.get_height(),6):
			for x in range(0,wash.get_width(),6):
				var pixel := wash.get_pixel(x,y)
				if pixel.r<0.95: continue
				if pixel.b<0.16: swatches.x += 1
				elif pixel.b>0.84: swatches.z += 1
				else: swatches.y += 1
		print("  green, mixed, pink samples ",swatches)
		if swatches.x==0 or swatches.y==0 or swatches.z==0: return 1
	w.pasture.plan(area)
	var herd: Array = w.pasture.herd
	print("  grazing animals ",herd.size())
	if herd.size() < (12 if classic else 1): return 1
	for i in herd.size():
		var a = herd[i]
		for j in i:
			if a.centre.distance_to(herd[j].centre)<6.49: return 1
		for k in 24:
			var q: Vector2 = a.centre+Vector2.from_angle(k*TAU/24.0)*a.radius
			if not area._free(q,false,true) or area._spacing(q)<3.9:
				print("Invalid grazing loop at ",q)
				return 1
	return 0

# Inspect the whole collision footprint, including the gaps between the
# placement probes. The general road map and painted trail are independent.
func _headlands(w, area, classic: bool) -> int:
	var crests := 0
	var realms = load("res://world/realms.gd")
	for cell in w.data.props:
		if realms.layer(cell)!=0: continue
		var rocks: PackedFloat32Array = w.data.props[cell].get("rock",PackedFloat32Array())
		for i in range(0,rocks.size(),6):
			var scale := rocks[i+4]
			var p := Vector2(rocks[i],rocks[i+2])
			if scale<=3.7 or w.biome(p.x,p.y)!=area.region: continue
			crests += 1
			var radius := 1.24*scale # World uses a cylinder for sea stacks.
			var r := ceili(radius)
			for z in range(-r,r+1):
				for x in range(-r,r+1):
					var q := p.floor()+Vector2(x+0.5,z+0.5)
					if p.distance_squared_to(q)>radius*radius: continue
					var pixel: Color = area.field.get_pixelv(Vector2i(q-Vector2(area.origin)))
					if pixel.g>0.02 or pixel.a>0.02 or Extras.road(w.data,q)<=5.0 or w.blocked(q.x,q.y):
						print("Headland ",p," blocks a road, POI or building at ",q)
						return 1
	print("  headland crests ",crests)
	return int(classic and crests==0)

# Match the coverage and luma channels sampled by grove.gdshader.
func _leaf_mask() -> int:
	var mask := SpringArt.sprig_mask().get_image()
	if mask == null or not mask.has_mipmaps(): return 1
	var covered := 0
	for y in mask.get_height():
		for x in mask.get_width():
			var c := mask.get_pixel(x,y)
			if c.r<0.43: continue
			covered += 1
			if c.g<=0.0 or c.g>c.r: return 1
	print("leaf mask coverage ",covered," / ",mask.get_width()*mask.get_height())
	return int(covered==0 or covered==mask.get_width()*mask.get_height())

# A missing UV array or collapsed UV triangle silently discards whole branches.
func _leaf_cards(arrays: Array) -> bool:
	if arrays[Mesh.ARRAY_TEX_UV]==null: return false
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var found := false
	for i in range(0,colours.size(),3):
		if absf(colours[i].a-0.42)>=0.012: continue
		if is_zero_approx((uv[i+1]-uv[i]).cross(uv[i+2]-uv[i])): return false
		found = true
	return found

# Check the actual vertex colours that distinguish moving foliage from bark.
# The smallest trees must still leave a clear view above a standing player.
# When a batch swaps to the lightweight mesh, the near layer must already
# be invisible and the remaining vertices must be exactly the proxy.
func _handoff(kind: String) -> bool:
	var mesh := SpringArt.mesh(kind)
	var proxy: Mesh = mesh.get_meta("proxy")
	var limit: float = mesh.get_meta("blend_end")
	var arrays := mesh.surface_get_arrays(0)
	var tier: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var far: PackedVector3Array = proxy.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var cut := v.size()-far.size()
	if cut<=0 or far.is_empty() or tier.size()!=v.size() or v.slice(cut)!=far: return false
	for i in tier.size():
		if tier[i]!=Vector2(1.0 if i<cut else 2.0,limit): return false
	var cell = load("res://world/world.gd").LodCell.new()
	cell.full = mesh
	cell.batch = MultiMesh.new()
	cell.batch.mesh = mesh
	cell.end = limit
	cell.bounds = AABB(Vector3(-31,0,-17),Vector3(64,8,32))
	var edge: Vector3 = cell.bounds.end
	cell.update(edge+Vector3.RIGHT*(limit+15.0))
	if cell.batch.mesh!=proxy: return false
	cell.update(edge+Vector3.RIGHT*(limit+10.0))
	if cell.batch.mesh!=proxy: return false
	cell.update(edge+Vector3.RIGHT*(limit+5.0))
	if cell.batch.mesh!=mesh: return false
	cell.update(edge+Vector3.RIGHT*(limit+10.0))
	return cell.batch.mesh==mesh

func _silhouettes(w) -> int:
	for kind in ["sakura","weeping","bamboo"]:
		if not _leaf_cards(SpringArt.mesh(kind).surface_get_arrays(0)): return 1
	for kind in ["pine","maple","palm","lean_palm","forest_oak","elder","salal","seagrape","shrub","sakura","weeping","bamboo"]:
		if not _handoff(kind):
			print("LOD handoff failed on ",kind)
			return 1
	for kind in ["pine","maple","alder","forest_oak","elder"]:
		var mesh := SpringArt.mesh(kind)
		var arrays := mesh.surface_get_arrays(0)
		if not _leaf_cards(arrays):
			print("Missing or collapsed sprig UVs on ",kind)
			return 1
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var low := INF
		for i in vertices.size():
			if colours[i].a<0.96: low = minf(low,vertices[i].y)
		print("  ",kind," lowest canopy ",snappedf(low,0.01))
		if low<5.0 or low==INF: return 1
	var shore := {}
	for cell in w.data.props:
		for t in ["palm","rock"]:
			var src: PackedFloat32Array = w.data.props[cell].get(t,PackedFloat32Array())
			for i in range(0,src.size(),6):
				if w.biome(src[i],src[i+2])!=Geo.B.ISLAND: continue
				var kind := SpringArt.species(t,Geo.B.ISLAND,src[i+4],src[i+5])
				shore[kind] = shore.get(kind,0)+1
	print("  shore ",shore)
	return int(not shore.has_all(["palm","lean_palm","stack","coquina"]))

# Test the generated trees before any LOD or camera culling.
func _forest(w) -> int:
	var counts := {}
	var tall := 0
	var young := 0
	var anchors := PackedVector2Array()
	for cell in w.data.props:
		var src: PackedFloat32Array = w.data.props[cell].get("pine",PackedFloat32Array())
		for i in range(0,src.size(),6):
			var p := Vector2(src[i],src[i+2])
			if w.biome(p.x,p.y) != Geo.B.FOREST: continue
			var kind := SpringArt.species("pine",Geo.B.FOREST,src[i+4],src[i+5])
			counts[kind] = counts.get(kind,0)+1
			if src[i+4]<1.0: young += 1
			if src[i+4]>1.65: tall += 1
			if kind == "elder":
				var area = w.springs.neighbours[0]
				var f: Color = area.field.get_pixelv(Vector2i((p-Vector2(area.origin)).floor()))
				if f.g>0.02 or f.a>0.02 or w.blocked(p.x,p.y): return 1
				anchors.append(p)
	print("  canopy ",counts," young ",young," tall ",tall)
	if counts.size()!=4 or young==0 or tall==0: return 1
	if Geo.map == 0:
		for stop in w.springs.neighbours[0].stops:
			if stop.t != "camp": continue
			var at := Vector2(stop.p.x,stop.p.z)
			var near := false
			for tree in anchors:
				if at.distance_to(tree)<31.0: near = true
			if not near:
				print("Missing landmark at ",at)
				return 1
	return 0

# Cross a straight stretch of each boundary in one-metre steps. Coverage
# must remain continuous, including in the middle of a three-way blend.
func _boundary(blend, dir: Vector3, start: Vector3, index: int) -> int:
	var last := 0.0
	var span := 0
	for i in 190:
		var w: Vector3 = blend.sample(start+dir*i)
		if absf(w.dot(Vector3.ONE)-1.0)>0.01 or absf(w[index]-last)>0.03: return 1
		if w[index]>0.03 and w[index]<0.97: span += 1
		last = w[index]
	print("  transition ",index," spans ",span," m")
	return int(span<50 or last<0.95)

# Count neighbours even across the boundary between two rendering batches.
func _shrub_groups(batches: Dictionary) -> int:
	var plants: Array[Transform3D] = []
	for batch in batches.values(): plants.append_array(batch)
	var grouped := 0
	var stepped := 0
	for a in plants:
		var nearby := false
		for b in plants:
			if a == b or a.origin.distance_squared_to(b.origin) > 3.6*3.6: continue
			nearby = true
			if absf(a.basis.y.length()-b.basis.y.length()) > 0.16:
				stepped += 1
				break
		if nearby: grouped += 1
	print("  shrubs with neighbours: ",grouped," / ",plants.size(),", with different heights: ",stepped)
	return int(grouped*2 <= plants.size() or stepped == 0)
