## WorldGen's 4 m layout also controls camp, loot and destructible IDs.
## Keep it intact for saves. Only the valley floor reaches the renderer,
## the distant tiles and the physics heightfield. All relief above it is
## built from the same rock models at every viewing distance.
const DESERT := Geo.B.DESERT
const START := 12.25
const DEPTH := 1.10

static func valley(src: PackedFloat32Array, data: WorldData) -> PackedFloat32Array:
	var h := src.duplicate()
	var edge := PackedInt32Array()
	var rim := PackedInt32Array()
	var biome := data.biome
	var n := Geo.N
	for k in range(n+1,src.size()-n-1):
		if biome[k]!=DESERT or src[k]<=START or k%n==0 or k%n==n-1: continue
		var excess := src[k]-START
		h[k] = START+DEPTH*excess/(DEPTH+excess)
		if biome[k-1]!=DESERT or biome[k+1]!=DESERT or biome[k-n]!=DESERT or biome[k+n]!=DESERT:
			edge.append(k)
	# Only the boundary with other biomes needs a sloped join. Relax it
	# inward from the neighbours' unchanged elevations, never growing a
	# new summit or re-elevating the interior to the original table top.
	var seen := PackedByteArray()
	seen.resize(src.size())
	for k in edge: seen[k] = 1
	for i in 7:
		var next := PackedInt32Array()
		for k in edge:
			rim.append(k)
			for q: int in [k-1,k+1,k-n,k+n]:
				if seen[q] or biome[q]!=DESERT or src[q]<=START: continue
				if q<n or q>=src.size()-n or q%n==0 or q%n==n-1: continue
				seen[q] = 1
				next.append(q)
		edge = next
	var blend := PackedFloat32Array()
	blend.resize(rim.size())
	for pass_index in 28:
		for i in rim.size():
			var k := rim[i]
			var mean := (h[k+1]+h[k-1]+h[k-n]+h[k+n])*0.25
			blend[i] = minf(src[k],maxf(h[k],mean))
		for i in rim.size(): h[rim[i]] = blend[i]
	return h

# At the origin of a roadside assembly move the entire object, including
# all its colliders, by one offset. Its supports must stay joined to the sign.
static func seat(w: World, src: PackedFloat32Array, floor_grid: PackedFloat32Array) -> void:
	for poi: Dictionary in w.data.poi:
		var p: Vector3 = poi.p
		if Geo.where(p)!=0: continue
		if poi.t=="ad":
			var post := p-Vector3(0,8.4,0.25).rotated(Vector3.UP,poi.yaw)
			var drop := _drop(src,floor_grid,post)
			if drop>0.0:
				_assembly(w.data,post,drop,false)
				poi.save_p = p
				poi.p.y -= drop
		elif poi.t in ["pad","chest","camp","station","arcade","blood"]:
			var drop := _drop(src,floor_grid,p)
			if drop>0.0:
				var ground := w.ground(p.x,p.z)
				var old := GroundGrid.sample(src,p.x,p.z)
				poi.save_p = p
				poi.p.y = ground if absf(p.y-old)<1.1 else p.y-drop
	# The Route 99 landmark has a single 14 m post and a ring of spheres.
	var boxes := w.data.boxes
	for k in range(0,boxes.size(),7):
		if not is_equal_approx(boxes[k+3],1.4) or boxes[k+4]!=14.0 or not is_equal_approx(boxes[k+5],1.4): continue
		var post := Vector3(boxes[k],boxes[k+1]-6.0,boxes[k+2])
		if Vector2(post.x,post.z).distance_to(Geo.town(DESERT).p)>155.0: continue
		var drop := _drop(src,floor_grid,post)
		if drop>0.0: _assembly(w.data,post,drop,true)

static func _drop(src: PackedFloat32Array, floor_grid: PackedFloat32Array, p: Vector3) -> float:
	return GroundGrid.sample(src,p.x,p.z)-GroundGrid.sample(floor_grid,p.x,p.z)

static func _assembly(data: WorldData, root: Vector3, drop: float, ring: bool) -> void:
	var c := Realms.cell(0,root.x,root.z)
	var kit: Dictionary = data.kit.get(c,{})
	for shape in ["cyl","sphere" if ring else "box"]:
		var parts: PackedFloat32Array = kit.get(shape,PackedFloat32Array())
		for i in range(0,parts.size(),20):
			var p := Vector3(parts[i+3],parts[i+7],parts[i+11])
			if _part(p-root,ring): parts[i+7] -= drop
	var boxes := data.boxes
	for i in range(0,boxes.size(),7):
		var p := Vector3(boxes[i],boxes[i+1],boxes[i+2])
		if _part(p-root,ring): boxes[i+1] -= drop

static func _part(local: Vector3, ring: bool) -> bool:
	var d := Vector2(local.x,local.z).length()
	if ring:
		return (d<0.03 and absf(local.y-6.0)<0.03) or (d<7.2 and absf(local.y-20.0)<7.1)
	return (d<0.03 and absf(local.y-8.4)<0.03) or (absf(d-3.0)<0.03 and absf(local.y-3.0)<0.03)
