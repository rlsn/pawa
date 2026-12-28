extends SceneTree
## godot --headless --path game -s tools/test_sector_seven.gd
## Check the classic resource and three seeded regions without writing saves.
var failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error("Sector 7 map %d: %s" % [Geo.map,label])
		failures += 1

func _pins(d: WorldData) -> Array:
	# Other regions lower their props onto the reshaped road. Check every
	# saved id and location, and include elevation within Sector 7.
	var out := []
	for pin in d.poi:
		var p: Vector3 = pin.p
		var x := clampi(roundi((p.x+Geo.HALF)/Geo.STEP),0,Geo.N-1)
		var z := clampi(roundi((p.z+Geo.HALF)/Geo.STEP),0,Geo.N-1)
		if d.biome[z*Geo.N+x]!=Geo.B.TOXIC: p.y = 0.0
		out.append([pin.t,pin.id,p])
	return out

func _run() -> void:
	for seed_id in [0,1,2,3]:
		var d: WorldData
		if seed_id==0:
			d = ResourceLoader.load("res://data/world.res","",ResourceLoader.CACHE_MODE_IGNORE)
		else:
			var g := WorldGen.new(seed_id)
			await g.land()
			d = await g.finish()
		var w = load("res://world/world.gd").new()
		w.data = d
		w.H = d.heights
		w.blk = d.block
		var heights := d.heights.duplicate()
		var occupied := d.block.duplicate()
		var pins := _pins(d)
		var sizes := {}
		for c in d.props:
			sizes[c] = {}
			for t in d.props[c]:
				sizes[c][t] = d.props[c][t].size()
		w.springs.build(w)
		w.refine_ground()
		var sector = w.sector
		_check(sector.stacks.size()>=20,"insufficient vents")
		_check(sector.ground_map.get_width()>=656+sector.field.get_width(),"truncated stain map")
		_check(sector.ground_map.get_image().has_mipmaps(),"missing geography mip levels")
		for stack in sector.stacks:
			var p: Vector3 = stack.xf.origin
			var q := Vector2(p.x,p.z)
			var r: float = stack.xf.basis.x.length()
			_check(stack.xf.is_finite() and r>0.0 and is_equal_approx(p.y,w.ground(p.x,p.z)),"detached vent")
			_check(w.biome(p.x,p.z)==Geo.B.TOXIC,"outside sector")
			_check(Extras.road(d,q)>7.0+r,"road closed")
			_check(q.distance_to(Geo.town(Geo.B.TOXIC).p)>60+r,"town blocked")
			_check(q.distance_to(Geo.arena("meltdown").p)>60+r,"arena blocked")
			for poi in d.poi:
				if poi.t in ["camp","chest","arcade","pad","gacha","station","beacon","steam"]:
					var point := Vector2(poi.p.x,poi.p.z)
					_check(q.distance_to(point)>r+3.0,"buried %s" % poi.t)
		for c in sizes:
			for t in sizes[c]:
				_check(d.props[c][t].size()>=sizes[c][t],"lost prop id")
		for c in sector.hidden:
			for kind in sector.hidden[c]:
				for i in sector.hidden[c][kind]:
					var src: PackedFloat32Array = d.props[c][kind]
					_check(w.biome(src[i*6],src[i*6+2])==Geo.B.TOXIC and kind in sector.KINDS,"wrong biome thinned")
		var plant = load("res://world/sector_plant.gd")
		plant.build(w)
		var refinery: Node = w.surface.get_node_or_null("Refinery")
		_check(refinery!=null and refinery.get_child_count()>3,"missing cooling towers")
		for c in d.kit:
			_check(not d.kit[c].has("tower"),"duplicate original cooling tower")
		_check(heights==d.heights and occupied==d.block,"changed original save grid")
		_check(_pins(d)==pins,"changed POI list")
		await sector.build(w)
		var mist := w.surface.get_node_or_null("SulphurVapour") as MultiMeshInstance3D
		# The headless renderer does not store per-instance transforms.
		var sources: Array[Vector4] = sector.vapour_sources(w)
		_check(mist!=null and not sources.is_empty() and mist.multimesh.instance_count==sources.size(),"missing low vapour")
		for bank in sources:
			_check(bank.is_finite() and bank.w>0.0,"invalid gas bank")
			_check(w.biome(bank.x,bank.z)==Geo.B.TOXIC,"gas source outside sector")
		var body: Node = w.surface.get_node("MineralVents")
		_check(body.get_child_count()==sector.stacks.size(),"vent collider count")
		for child: CollisionShape3D in body.get_children():
			var hull := child.shape as ConvexPolygonShape3D
			_check(hull!=null and hull.points.size()>=72 and child.position.is_finite(),"invalid vent collider")
		var variants := {}
		for item in sector.stacks:
			if variants.has(item.style): continue
			variants[item.style] = true
			var high: ArrayMesh = item.fine
			var far: ArrayMesh = high.get_meta("distant")
			var count := high.surface_get_array_index_len(0)/3
			var reduced := far.surface_get_array_index_len(0)/3
			_check(reduced>0 and reduced<count/3,"bad distant surface")
			_check(high.get_aabb().size.distance_to(far.get_aabb().size)<0.35,"silhouette differs between details")
			var centre: Vector3 = item.node.position
			sector.update_detail(centre)
			_check(item.node.mesh==high,"missing close surface")
			sector.update_detail(centre+Vector3.RIGHT*(item.distance+4.0))
			_check(item.node.mesh==high,"unstable detail near threshold")
			sector.update_detail(centre+Vector3.RIGHT*(item.distance+16.0))
			_check(item.node.mesh==far,"missing distant surface")
			if seed_id==0: print("Surface ",item.style,": ",count," close, ",reduced," distant triangles")
		await load("res://world/sector_flora.gd").build(w,sector.colonies)
		print("Map ",seed_id,": ",sector.stacks.size()," vents, ",sector.colonies.size()," colonies, ",refinery.get_child_count() if refinery else 0," plant colliders")
		w.surface.free()
		w.free()
	print("Sector 7: ",failures," failures")
	quit(mini(failures,1))
