extends SceneTree
## godot --headless --path game -s tools/test_route99.gd
const GRID := (Geo.N-1)*2
var failures := 0

func _init() -> void:
	run.call_deferred()

func _fail(reason: String) -> void:
	print("Map ",Geo.map,": ",reason)
	failures += 1

func run() -> void:
	var shuffled := 0
	for id in 11:
		var d: WorldData
		if id==0:
			d = load("res://data/world.res")
		else:
			var g := WorldGen.new(id)
			if not await g.land(): continue
			d = await g.finish()
			shuffled += 1
		var w = load("res://world/world.gd").new()
		w.data = d
		w.H = d.heights
		w.blk = d.block
		var buildings := d.block.duplicate()
		var saved := d.heights.duplicate()
		var places := d.poi.map(func(p): return [p.t,p.p])
		w.springs.build(w)
		var original := _trunks(w)
		# Compare to the other regions' normal refinement, not the coarse
		# authored samples. The coast, badlands and meadows all sculpt terrain.
		var grid = load("res://world/ground_grid.gd")
		var valley: PackedFloat32Array = w.RouteFloor.valley(saved,d)
		_valley(d,saved,valley)
		var before: PackedFloat32Array = grid.refine(valley,d)
		for area in w.springs.neighbours:
			if area.region==Geo.B.ISLAND: grid.shoulders(before,d,area)
		grid.dunes(before,d,w.springs.wastes)
		load("res://world/zen_meadow.gd").sculpt(w.springs.zen,before)
		w.refine_ground()
		_groves(w,original)
		if buildings!=d.block: _fail("modified the saved building grid")
		if saved!=d.heights: _fail("modified the saved heights")
		await _check(w,buildings,before)
		_check_save_stamp(d,places)
		w.surface.free()
		w.free()
		if shuffled>=3: break
	if shuffled<3: _fail("not enough valid shuffled maps")
	print("Route 99: ",shuffled," shuffled maps, ",failures," failures")
	quit(mini(failures,1))

func _check_save_stamp(d: WorldData, places: Array) -> void:
	# Reconstruct the old save's coordinates independently of the terrain
	# adjustments, including the rotation of the undersea map.
	var baked: RealmData = load("res://data/realms.res")
	for p in baked.poi:
		var r := int(p.b)-Geo.MAIN+1
		var at := Vector2(p.p.x,p.p.z)
		if r==3: at = Geo.turn(at)
		var origin: Vector2 = Geo.REALMS[r].c
		places.append([p.t,Vector3(origin.x,Geo.REALMS[r].y,origin.y)+Vector3(at.x,p.p.y,at.y)])
	places.append(["hatch",Geo.REALMS[2].gate])
	var realms = load("res://world/realms.gd").new()
	realms.setup(d)
	var camps := d.poi.filter(func(p): return p.t=="camp")
	var old := hash([places,d.props.keys().map(func(k): return d.props[k].keys()),camps.size()])
	camps.append({"id":Extras.CAMPS})
	if root.get_node("Game")._map_stamp(d,camps)!=old:
		_fail("moving landmarks invalidated existing saves")
	realms.free()

func _valley(data: WorldData, src: PackedFloat32Array, surface: PackedFloat32Array) -> void:
	var stripped := 0
	for k in src.size():
		if src[k]==surface[k]: continue
		if data.biome[k]!=Geo.B.DESERT or not is_finite(surface[k]) or surface[k]>src[k] or surface[k]<12.24:
			_fail("invalid valley vertex %d" % k)
			break
		if src[k]-surface[k]>10.0: stripped += 1
	if stripped==0: _fail("no terrain mesas replaced")
	print("Route 99 suppressed high terrain samples: ",stripped)

func _trunks(w) -> Dictionary:
	var original := {}
	for cell in w.data.props:
		for kind in ["dead","cactus"]:
			var src: PackedFloat32Array = w.data.props[cell].get(kind,PackedFloat32Array())
			if src.is_empty(): continue
			if not original.has(cell): original[cell] = {}
			original[cell][kind] = src.duplicate()
	return original

func _groves(w, original: Dictionary) -> void:
	var mature := 0
	var pairs := 0
	var columns := 0
	for cell in original:
		for kind in original[cell]:
			var before: PackedFloat32Array = original[cell][kind]
			var now: PackedFloat32Array = w.data.props[cell][kind]
			if now.size()!=before.size():
				_fail("changed the number of %s in %s" % [kind,cell])
				continue
			for i in range(0,before.size(),6):
				var p := Vector2(before[i],before[i+2])
				if w.biome(p.x,p.y)!=Geo.B.DESERT: continue
				var q := Vector2(now[i],now[i+2])
				if now[i+3]!=before[i+3] or now[i+5]!=before[i+5]:
					_fail("changed persistent %s slot at %s" % [kind,p])
				if w.biome(q.x,q.y)!=Geo.B.DESERT or Vector2i((q/Geo.CELL).floor())!=cell:
					_fail("relocated %s outside its region or cell at %s" % [kind,q])
				if not q.is_finite() or now[i+4]<0.45 or now[i+4]>1.88:
					_fail("invalid %s transform at %s" % [kind,q])
				if kind=="dead" and now[i+4]>1.2*before[i+4]: mature += 1
				if kind=="cactus" and now[i+4]>1.1*before[i+4]: columns += 1
				if p==q: continue
				if w.highway._wash_dist(q)<1.8 or w.blocked(q.x,q.y) or Extras.road(w.data,q)<7.2:
					_fail("relocated %s to blocked ground at %s" % [kind,q])
				if absf(now[i+1]-w.ground(q.x,q.y))>0.16:
					_fail("unseated %s at %s" % [kind,q])
				for j in range(0,i,6):
					if q.distance_to(Vector2(now[j],now[j+2]))<8.0 and now[i+4]<now[j+4]*0.76:
						pairs += 1
						break
	if Geo.map==0 and (mature==0 or columns==0 or pairs==0): _fail("missing mature or grouped plants")
	print("Route 99: ",mature," taller dragons, ",columns," tall cacti, ",pairs," smaller neighbours")

func _check(w, buildings: PackedByteArray, before: PackedFloat32Array) -> void:
	var route = w.highway
	var area = w.springs.highway
	if area.paths.size()!=area.stops.size():
		_fail("only %d trails to %d stops" % [area.paths.size(),area.stops.size()])
	var arches := 0
	for item in route.outcrops:
		var xf: Transform3D = item.xf
		if not xf.is_finite() or xf.basis.determinant()<=0.0:
			_fail("invalid %s transform" % item.kind)
			continue
		if item.kind=="arch":
			arches += 1
			_passage(w,xf,item.v)
	if Geo.map==0 and arches==0: _fail("missing the classic highway arch")
	if Geo.map==0 and route.signs.is_empty(): _fail("missing the classic roadside signs")
	if Geo.map==0 and route.trailer.size()!=1: _fail("missing trailer on approach")
	for cart: Transform3D in route.trailer:
		var p := Vector2(cart.origin.x,cart.origin.z)
		if not cart.is_finite() or not _clear(w,p,buildings) or not w.blocked(p.x,p.y):
			_fail("trailer misplaced at %s" % p)
	for sign_xf: Transform3D in route.signs:
		var p := Vector2(sign_xf.origin.x,sign_xf.origin.z)
		if not sign_xf.is_finite() or not _clear(w,p,buildings) or w.blocked(p.x,p.y):
			_fail("sign obstructed or off site at %s" % p)
	for foot: Vector3 in route.feet:
		if not foot.is_finite() or foot.z<=0.0 or not _footprint(w,foot,buildings):
			_fail("invalid or obstructing rock footprint %s" % foot)
	# Include the actual approaches, even where a path joins the paved road.
	for path in area.paths:
		for q: Vector2 in path:
			if not buildings[_index(q)] and w.blocked(q.x,q.y):
				_fail("blocked the path from %s at %s" % [path[0],q])
				break
	var changed := _terrain(w,before,w.H,buildings)
	if route.wash.is_finite():
		if changed==0 or w.ground(route.wash.x,route.wash.y)>=route.water_y:
			_fail("dry watercourse at %s" % route.wash)
	if route.outcrops.size()<10: _fail("missing model mountains")
	for poi in w.data.poi:
		if poi.t not in ["camp","station","pad","chest","blood","arcade"]: continue
		var p: Vector3 = poi.p
		if Geo.where(p)!=0 or w.biome(p.x,p.z)!=Geo.B.DESERT: continue
		if absf(p.y-w.ground(p.x,p.z))>0.45:
			_fail("unseated %s at %s" % [poi.t,p])
	# Scatter paints additional exclusions into the interaction channel.
	# Check the earlier building and trail masks before that happens.
	# Match build order: scree changes shade and advances the scatter RNG.
	var body := StaticBody3D.new()
	w.surface.add_child(body)
	await route._scree(w,body)
	if Geo.map==0: await _ground_cover(w)
	else: _roots(w,await route._plantings(w))
	print("Map ",Geo.map," outcrops ",route.outcrops.size(),", arches ",arches,
			", feet ",route.feet.size(),", signs ",route.signs.size(),", trails ",area.paths.size(),
			", wash ",route.wash,", changed heights ",changed,", trailers ",route.trailer.size())

func _ground_cover(w) -> void:
	var route = w.highway
	var area = w.springs.highway
	if not route.wash.is_finite():
		_fail("no classic shallows to check")
		return
	# Test placement before the grass mask itself could reject these sites.
	# Read the groups directly, independent of headless MultiMesh support.
	var groups := {"chips":[],"straw":[],"mane":[]}
	var wet_cells: Array[Vector2i] = []
	var bank := PackedVector2Array()
	for z in range(-40,40):
		for x in range(-16,16):
			var texel := Vector2i(route.wash)+Vector2i(x,z)
			var p := Vector2(texel)+Vector2(0.5,0.5)
			var edge: float = route._wash_dist(p)
			if edge>8.0: continue
			var low: bool = w.ground(p.x,p.y)<=route.water_y+0.09
			if edge<0.6 or (edge<1.5 and low): wet_cells.append(texel)
			if edge<1.05 or (edge<6.0 and low):
				route._put(w,groups,"straw",p,1.0)
				route._put(w,groups,"mane",p,1.0)
				route._put(w,groups,"chips",p,1.0)
			elif edge<2.4: route._put(w,groups,"chips",p,1.0)
			elif not low: bank.append(p)
	for kind in groups:
		if not groups[kind].is_empty():
			_fail("%s in the shallows at %s" % [kind,groups[kind][0].origin])
	var plants: Dictionary = await route._plantings(w)
	_roots(w,plants)
	_roadside(w,plants)
	await route._draw_plantings(plants)
	var tall: Mesh = route.Flora.mesh("mane",0)
	var short: Mesh = route.Flora.mesh("bunch",0)
	if tall.get_aabb().end.y<short.get_aabb().end.y*1.25:
		_fail("long grass lost its height above the undergrowth")
	var tufts := 0
	for node in w.surface.get_children():
		if not node is MultiMeshInstance3D: continue
		var mm: MultiMesh = node.multimesh
		if mm.mesh.get_surface_count()==0 or mm.instance_count==0:
			_fail("empty ground cover batch")
			break
		if mm.mesh.get_aabb()==tall.get_aabb(): tufts += mm.instance_count
	if tufts==0: _fail("no long grass in the classic desert")
	print("Route 99 long grass clumps: ",tufts)
	# Both draw distances must contain real geometry. In particular, a
	# missing juvenile must not silently fall back to a full-size cactus.
	var young: Mesh = route.Flora.mesh("saguaro",3)
	if young.get_surface_count()==0 or not young.has_meta("proxy") or young.get_aabb().end.y>3.1:
		_fail("missing or oversized juvenile cactus")
	elif young.get_meta("proxy").get_aabb().end.y<2.0:
		_fail("missing juvenile silhouette in the distance")
	var field: Image = area.field
	var origin: Vector2i = area.origin
	for centre: Vector2 in [route.town.p,area.arena.p]:
		if field.get_pixelv(Vector2i(centre.floor())-origin).a<0.98:
			_fail("grass not suppressed at %s" % centre)
	for texel in wet_cells:
		if field.get_pixelv(texel-origin).a<0.99:
			_fail("grass in the shallows at %s" % texel)
			break
	# Blocking all placement should not make this test pass.
	for p in bank:
		route._put(w,groups,"chips",p,1.0)
		if not groups.chips.is_empty(): break
	if wet_cells.is_empty() or groups.chips.is_empty(): _fail("missing wet or dry control sites")
	print("Route 99 clear shallows: ",wet_cells.size()," grass texels")

# A change in the rockfall RNG used to erase the entire foreground at the
# rest stop. Check both the size hierarchy and the open sand between beds.
func _roadside(w, plants: Dictionary) -> void:
	var front := Vector2(-427.04,-166.27)
	var back := Vector2(-442.61,-159.69)
	var main := 0
	var small := 0
	var far := 0
	var stages := [0,0,0]
	for xf: Transform3D in plants.sage:
		var p := Vector2(xf.origin.x,xf.origin.z)
		var s := xf.basis.x.length()
		stages[0 if s>=1.01 else 1 if s<0.66 else 2] += 1
		if p.distance_to(front)<2.1:
			if s>1.4: main += 1
			elif s<1.0: small += 1
		if p.distance_to(back)<2.1: far += 1
		if s>1.1 and p.distance_to(front.lerp(back,0.74))<1.65: _fail("closed the rest-stop gap")
	if main!=1 or small<1 or far<2: _fail("missing grouped roadside sage")
	if stages.min()==0: _fail("missing a sage growth stage")
	print("Roadside sage: ",main," leader, ",small," shoots, ",far," at second bend. Map stages ",stages)
	# Headless rendering cannot read back ImageTexture. Check the actual
	# stamp against the stone channel on the same-sized CPU image.
	var talus = w.highway.Talus.new()
	talus.area = w.springs.highway
	talus.soil = Image.create_empty(16,16,false,Image.FORMAT_RG8)
	talus.soil.fill(Color(0.4,0,0))
	talus._litter(Vector2(talus.area.origin)+Vector2(4.25,4.25),0.98)
	var core: Color = talus.soil.get_pixel(8,8)
	var edge: Color = talus.soil.get_pixel(10,8)
	if absf(core.r-0.4)>0.01 or core.g<0.95 or edge.g<=0 or edge.g>=core.g or talus.soil.get_pixel(12,8).g>0:
		_fail("invalid soil falloff or stone channel overwritten")

# Inspect the final transforms, not the input seeds. A parent can be planted
# from either a saved slot or a decorative clump on a shuffled bank.
func _roots(w, plants: Dictionary) -> void:
	var pebble_count := 0
	var large := 0
	var tiny := 0
	for key in plants:
		if not key is int: continue
		for xf: Transform3D in plants[key]:
			var q := Vector2(xf.origin.x,xf.origin.z)
			var s := xf.basis.x.length()
			if not xf.is_finite() or absf(w.ground(q.x,q.y)-xf.origin.y-0.019*s)>0.002 or w.highway._wash_dist(q)<2.45 or Extras.road(w.data,q)<7.39 or w.blocked(q.x,q.y):
				_fail("invalid talus stone at %s" % q)
				break
			if s>0.88: large += 1
			if s<0.18: tiny += 1
			pebble_count += 1
	if large==0 or tiny==0 or pebble_count<w.highway.feet.size()*10: _fail("missing varied talus")
	print("Route 99 loose stones ",pebble_count," (large ",large,", fine ",tiny,")")
	var roots := PackedVector2Array()
	var realms = load("res://world/realms.gd")
	for cell in w.data.props:
		if realms.layer(cell)!=0: continue
		for kind in ["dead","cactus","drybush"]:
			var g: PackedFloat32Array = w.data.props[cell].get(kind,PackedFloat32Array())
			for i in range(0,g.size(),6):
				if w.biome(g[i],g[i+2])==Geo.B.DESERT: roots.append(Vector2(g[i],g[i+2]))
	var saved := roots.size()
	for kind in ["column","offshoot","brush","ocotillo","thorn","pear","yucca","barrel","sage"]:
		for xf: Transform3D in plants[kind]:
			roots.append(Vector2(xf.origin.x,xf.origin.z))
	if saved==0 or roots.size()==saved: _fail("missing plants to verify")
	for kind in ["runner","straw"]:
		var cells := {}
		for xf: Transform3D in plants[kind]:
			var p := Vector2(xf.origin.x,xf.origin.z)
			var tile := Vector2i((p/1.5).floor())
			if not cells.has(tile): cells[tile] = []
			cells[tile].append(p)
			if not xf.is_finite() or w.highway._wash_dist(p)<1.05 or Extras.road(w.data,p)<6.5:
				_fail("invalid ground plant %s at %s" % [kind,p])
				break
		var missing := 0
		for p in roots:
			var tile := Vector2i((p/1.5).floor())
			var found := false
			for i in range(-1,2):
				for j in range(-1,2):
					for q: Vector2 in cells.get(tile+Vector2i(i,j),[]):
						if p.distance_squared_to(q)<1.5*1.5:
							found = true
							break
					if found: break
				if found: break
			if not found:
				missing += 1
				if missing<=3: print("uncovered ",kind," ",p," ",w.springs.highway.field.get_pixelv(Vector2i(p.floor())-w.springs.highway.origin))
		if missing: _fail("missing %s at %d roots" % [kind,missing])
		print("Route 99 ",kind," coverage ",roots.size()-missing,"/",roots.size()," (",saved," saved), ",plants[kind].size()," clumps")

func _index(p: Vector2) -> int:
	return floori((p.y+Geo.HALF)*0.5)*GRID+floori((p.x+Geo.HALF)*0.5)

func _clear(w, p: Vector2, buildings: PackedByteArray) -> bool:
	var a = w.springs.highway
	if w.biome(p.x,p.y)!=Geo.B.DESERT or buildings[_index(p)]: return false
	if p.distance_to(a.arena.p)<=a.arena.r or p.distance_to(w.highway.town.p)<=w.highway.town.r: return false
	if Extras.road(w.data,p)<=5.1: return false
	var uv := Vector2i(p.floor())-Vector2i(a.origin)
	if not Rect2i(Vector2i.ZERO,a.size_m).has_point(uv): return false
	var mask: Color = a.field.get_pixelv(uv)
	# The trail and interaction masks include a soft fringe outside the lane.
	return mask.g<0.40 and mask.a<0.40

func _footprint(w, foot: Vector3, buildings: PackedByteArray) -> bool:
	var p := Vector2(foot.x,foot.y)
	if not _clear(w,p,buildings): return false
	# Visit all occupied 2 m cells, including off-centre rock lobes.
	for z in range(floori((p.y-foot.z)/2),ceili((p.y+foot.z)/2)):
		for x in range(floori((p.x-foot.z)/2),ceili((p.x+foot.z)/2)):
			var q := Vector2(x*2+1,z*2+1)
			if q.distance_squared_to(p)>foot.z*foot.z: continue
			if not _clear(w,q,buildings) or not w.blocked(q.x,q.y): return false
	return true

func _terrain(w, before: PackedFloat32Array, after: PackedFloat32Array, buildings: PackedByteArray) -> int:
	var grid = load("res://world/ground_grid.gd")
	var count := 0
	for k in before.size():
		if before[k]==after[k]: continue
		var p: Vector2 = Vector2(k%grid.N,k/grid.N)*grid.STEP-Vector2.ONE*Geo.HALF
		if not is_finite(after[k]) or not _clear(w,p,buildings):
			_fail("changed protected ground at %s" % p)
			break
		if w.highway._wash_dist(p)>10.0:
			_fail("rock displaced the ground outside the wash at %s" % p)
			break
		count += 1
	return count

# Test both the navigation grid and the triangles used by the physical
# collider. A solid lintel could block the road even with two clear feet.
func _passage(w, xf: Transform3D, variant: int) -> void:
	var p := Vector2(xf.origin.x,xf.origin.z)
	if Extras.road(w.data,p)>4.5: _fail("arch missed the road at %s" % p)
	var rock = load("res://world/route_rock.gd")
	var faces: PackedVector3Array = xf*rock.mesh("arch",variant).get_faces()
	for z in range(-6,7,2):
		for x in [-2,0,2]:
			var q := xf*Vector3(x,0,z)
			q.y = w.ground(q.x,q.z)+0.05
			if w.blocked(q.x,q.z):
				_fail("blocked under the arch at %s" % q)
				return
			var top := q+Vector3.UP*3.0
			for i in range(0,faces.size(),3):
				if Geometry3D.segment_intersects_triangle(q,top,faces[i],faces[i+1],faces[i+2])!=null:
					_fail("low arch clearance at %s" % q)
					return
