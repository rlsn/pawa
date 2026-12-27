## Three levels of bunchgrass share the existing camera-centred MultiMeshes.
## UV.x tints individual leaves. UV.y measures distance along the bent stem.
static func build(tier: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99107+tier
	var count := 13 if tier==0 else 17 if tier==1 else 8
	var fan_tone := 0.5
	for i in count:
		# Paired stems leave one heel. Their tips part as they turn over,
		# so small exposed tufts read as brush strokes, not radial spikes.
		var fan := i if tier==2 else i/2
		var angle := 2.4*fan+rng.randf_range(-0.093,0.093)+0.225*(i%2)
		var d := Vector3(cos(angle),0,sin(angle))
		var side := d.rotated(Vector3.UP,rng.randf_range(0.71,2.21))
		var outer := sqrt((i+0.5)/count)
		# Keep a small continuous foot under each pair, even after the
		# outer blades are shortened by the grass density mask.
		var root := d*(0.015+0.092*outer*outer)+Vector3.DOWN*0.042
		var height := (0.285 if tier==0 else 0.686)*(1.16-outer*0.635)*rng.randf_range(0.86,1.14)
		var run := d*(0.066+0.225*outer*outer)+Vector3.RIGHT*(0.074+0.048*outer)
		var tip := root+Vector3.UP*height+run
		var half_width := (0.0116 if tier==0 else 0.016 if tier==1 else 0.024)*rng.randf_range(0.83,1.14)
		var width := side*half_width*(1.08 if tier!=2 else 1.0)
		# Adjacent blades belong to one colour mass. Reserve the pale
		# tips for the slightly taller centre of each bunch.
		var variation := rng.randf()
		if i%2==0 or tier==2: fan_tone = 0.19+variation*0.57
		var tone := fan_tone+0.155*(0.66-outer)+0.107*(variation-0.5)
		if (tier==1 and i>=5) or (tier==0 and i>=11):
			var mid := root+Vector3.UP*height*(0.654+0.332*outer*outer)+run*0.38+side*rng.randf_range(-0.013,0.013)
			var neck := width*0.574
			tip.y -= height*0.103*outer
			for pt in [[root-width,0.0],[root+width,0.0],[mid-neck,0.59],
					[mid-neck,0.59],[root+width,0.0],[mid+neck,0.59],
					[mid-neck,0.59],[mid+neck,0.59],[tip,1.0]]:
				st.set_uv(Vector2(tone,pt[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(pt[0])
		else:
			for pt in [root-width,root+width,tip]:
				st.set_uv(Vector2(tone,1.0 if pt==tip else 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(pt)
	st.index()
	return st.commit()
