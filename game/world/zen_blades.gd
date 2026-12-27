class_name ZenBlades
## One indexed ribbon per leaf. The tips turn away from the root and
## flatten as they curl, with a short round shoulder instead of a spike.
static func build(tier: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = [5,6,3][tier]
	var length: float = [0.285,0.562,0.520][tier]
	var width: float = [0.021,0.024,0.031][tier]
	var lean: float = [0.118,0.193,0.178][tier]
	var rows := [0.0,0.43,0.78,1.0] if tier==1 else [0.0,0.62,1.0]
	for k in count:
		var axis := Vector3(cos(k*2.4),0,sin(k*2.4))
		var outwards := axis.rotated(Vector3.UP,1.34)
		var root := outwards*(0.045+0.235*k/count)+Vector3.DOWN*0.045
		var height := length*(0.84+0.32*fmod(k*0.618+0.36,1.0))
		var reach := lean*(0.66+0.54*k/count)
		var start := k*rows.size()*2
		for j in rows.size():
			var u: float = rows[j]
			var arc := u*(1.42-0.42*u)
			var center := root+Vector3.UP*(height*arc)+outwards*(reach*u*u)
			center += axis*(0.026*sin(k*4.8)*u)
			var side := axis.rotated(Vector3.UP,u*0.48)*width*(1.0-0.84*u*u)
			for sign_x in [-1.0,1.0]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(k)/count,u))
				st.add_vertex(center+side*sign_x)
			if j>0:
				var i := start+(j-1)*2
				for index in [i,i+1,i+2,i+2,i+1,i+3]: st.add_index(index)
	return st.commit()

# One indexed quad carries a whole tussock beyond the individual curved
# blades. Reuse the far patch's static seeds. No shadow pass or CPU streaming.
static func distant(roots: PackedFloat32Array, springs: Springs) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = roots.size()/16
	mm.buffer = roots
	var side := 96 if mm.instance_count>=9600 else 72
	mm.visible_instance_count = side*side
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/zen_distant.gdshader")
	mat.set_shader_parameter("grid",float(side))
	mat.set_shader_parameter("zen_origin",Vector2(springs.zen.origin))
	mat.set_shader_parameter("zen_field",springs.zen.texture)
	mat.set_shader_parameter("zen_pads",springs.zen.pads)
	mat.set_shader_parameter("tuft_mask",_tussocks())
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = mm
	patch.material_override = mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.custom_aabb = AABB(Vector3(-1280,-32,-1280),Vector3(2560,320,2560))
	patch.visible = false
	return patch

# Two uneven fans. The second channel stores the value of each blade
# premultiplied by coverage so mip filtering keeps the fine tips bright.
static var _fans: ImageTexture
static func _tussocks() -> ImageTexture:
	if _fans: return _fans
	var img := Image.create_empty(256,128,false,Image.FORMAT_RG8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8203
	for fan in 2:
		for i in 51:
			var j := rng.randf_range(-1.0,1.0)
			var root := 64.0+44.0*j
			var reach := 15.0*j+7.0*sin(j*7.0+fan)+rng.randf_range(-8.0,8.0)
			var height := (1.0-0.61*j*j)*(0.88+0.12*cos(11*j+3*fan))*rng.randf_range(77,127)
			var width := rng.randf_range(1.12,2.36)
			var tone := rng.randf_range(0.20,0.94)
			for y in int(height):
				var t := y/height
				var x := root+reach*t*t
				var r := width*(1.0-0.87*t*t)
				for k in range(maxi(1,floori(x-r)),mini(127,ceili(x+r))):
					img.set_pixel(k+fan*128,y,Color(1.0,tone,0.0))
	img.generate_mipmaps()
	_fans = ImageTexture.create_from_image(img)
	return _fans

# Skip the entire draw away from roads and trails. Allow for the camera's
# forward offset, the patch diagonal and three metres between checks.
static func near_verge(area: Springs, eye: Vector2) -> bool:
	for dz in [0,-18,18]:
		for dx in [0,-18,18]:
			if Extras.road(area.world.data,eye+Vector2(dx,dz))<23.9: return true
	var grid := Vector2i(eye.floor())-area.origin
	for y in range(maxi(0,grid.y-27),mini(area.size_m.y,grid.y+28),3):
		for x in range(maxi(0,grid.x-27),mini(area.size_m.x,grid.x+28),3):
			if area.field.get_pixel(x,y).g>0.0: return true
	return false

# The edge has its own short-range patch so none of these small leaves
# run through the full grass shader. Share the short layer's jittered grid.
static func verge(roots: PackedFloat32Array, springs: Springs) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _ground_cover()
	mm.instance_count = roots.size()/16
	mm.buffer = roots
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/zen_ground_cover.gdshader")
	mat.set_shader_parameter("zen_origin",Vector2(springs.zen.origin))
	mat.set_shader_parameter("zen_field",springs.zen.texture)
	mat.set_shader_parameter("zen_pads",springs.zen.pads)
	mat.set_shader_parameter("zen_town",Geo.town(Geo.B.ZEN).p)
	mat.set_shader_parameter("track_map",springs.track_map)
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = mm
	patch.material_override = mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.custom_aabb = AABB(Vector3(-1280,-32,-1280),Vector3(2560,320,2560))
	patch.visible = false
	return patch

# Fine blades, arching lance-shaped leaves and a low trifoliate rosette.
# UV.x selects a growth curve and tint for each leaf family.
static func _ground_cover() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for i in 3:
		var axis := Vector3(cos(i*2.4),0,sin(i*2.4))
		var side := axis.rotated(Vector3.UP,1.24+0.16*i)
		var root := axis*(0.022+0.017*i)-Vector3.UP*0.015
		var tip := root+axis*(0.068+0.014*i)+Vector3.UP*(0.245-0.024*i)
		var bow := root.lerp(tip,0.62)-axis*0.036
		var width := side*(0.013-0.001*i)
		for q in [[root-width,0.0],[root+width,0.0],[bow-width*0.65,0.62],[bow+width*0.65,0.62],[tip,1.0]]:
			st.set_uv(Vector2(i*0.24,q[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
		for k in [0,1,2,2,1,3,2,3,4]: st.add_index(index+k)
		index += 5
	# Two different arcs carry the grazing-height grass down to the clover.
	for i in 2:
		var axis := Vector3(cos(1.0+2.63*i),0,sin(1.0+2.63*i))
		var side := Vector3(axis.z,0,-axis.x)
		var root := axis*0.04-Vector3.UP*0.016
		var reach := axis*(0.23+0.052*i)
		var up := Vector3.UP*(0.33-0.083*i)
		for row in [[root,0.008,0.0],[root+reach*0.26+up*0.64,0.034,0.48],
				[root+reach*0.61+up*1.04+side*0.019,0.025,0.81]]:
			for sign_x in [-1.0,1.0]:
				st.set_uv(Vector2(1.2+0.4*i,row[2]))
				st.set_normal(Vector3.UP)
				st.add_vertex(row[0]+side*(row[1]*sign_x))
		st.set_uv(Vector2(1.2+0.4*i,1.0))
		st.set_normal(Vector3.UP)
		st.add_vertex(root+reach+up*(0.99-0.18*i)+side*0.046)
		for k in [0,1,2,2,1,3,2,3,4,4,3,5,4,5,6]: st.add_index(index+k)
		index += 7
	for i in 3:
		var axis := Vector3(cos(i*2.12),0,sin(i*2.12))
		var side := Vector3(axis.z,0,-axis.x)
		var foot := Vector3(0.036,-0.008,0.055)
		var stem := foot+axis*0.021+Vector3.UP*(0.076-0.012*i)
		# Slim petiole, broad shoulder and gently drooping round end.
		var blade := axis*(0.090-0.008*i)+Vector3.UP*(0.024+0.009*i)
		for row in [[foot,0.004,0.0],[stem,0.008,0.51],[stem+blade*0.45,0.043,0.76],
				[stem+blade*0.86,0.031,0.92],[stem+blade-Vector3.UP*0.009,0.011,1.0]]:
			for sign_x in [-1.0,1.0]:
				st.set_uv(Vector2(-0.22-i*0.36,row[2]))
				st.set_normal(Vector3.UP)
				st.add_vertex(row[0]+side*(row[1]*sign_x))
		for j in 4:
			for k in [0,1,2,2,1,3]: st.add_index(index+j*2+k)
		index += 10
	return st.commit()
