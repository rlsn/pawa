class_name BiomeBlend
## Visual weights only. Keep the world's exact biome IDs for encounters and saves.
## R = grassland, G = woodland, B = coast, A = badlands.
const REGIONS := [Geo.B.PLAINS, Geo.B.FOREST, Geo.B.ISLAND, Geo.B.ZEN]
const SURFACES := REGIONS + [Geo.B.GRAVE]
# Both temperate grasslands use the same four blade layers. Their local
# maps distinguish the two palettes, even when the regions are shuffled.
const CHANNEL := {Geo.B.PLAINS: 0, Geo.B.FOREST: 1, Geo.B.ISLAND: 2, Geo.B.GRAVE: 3, Geo.B.ZEN: 0}
const CELL := 16
const N := 2560 / CELL
var image := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
var texture: ImageTexture
var geology: Image
var bounds := {}
var zen_field: Image

func build(world: World) -> void:
	var raw := PackedVector4Array()
	raw.resize(N*N)
	for b in SURFACES + [Geo.B.DESERT]: bounds[b] = Rect2i(Vector2i(Geo.town(b).p),Vector2i.ONE)
	for z in N:
		for x in N:
			var q := Vector2i(x,z)*CELL - Vector2i(1280,1280)
			# Four samples per cell retain bays and irregular forest margins.
			for dz in [4,12]:
				for dx in [4,12]:
					var p := q + Vector2i(dx,dz)
					var b := world.biome(p.x,p.y)
					# The highway has its own local mask, independent of the four
					# shared foliage channels. Its bounds also follow a shuffle.
					if b == Geo.B.DESERT and p.length_squared() <= 1152*1152:
						bounds[b] = bounds[b].expand(p)
					var index: int = CHANNEL.get(b,-1)
					if index < 0: continue
					var v := raw[z*N+x]
					v[index] += 0.25
					raw[z*N+x] = v
					if p.length_squared() <= 1152*1152:
						bounds[b] = bounds[b].expand(p)
	# Two separable 5-tap tent filters. A straight border spans about 96 m,
	# including the soft tails. Terrain, light, water and grass read the same map.
	var temp := PackedVector4Array()
	temp.resize(N*N)
	for z in N:
		for x in N: temp[z*N+x] = _filter(raw,z*N,x,1)
	for z in N:
		for x in N:
			var c := _filter(temp,x,z,N)
			image.set_pixel(x,z,Color(c.x,c.y,c.z,c.w))
	texture = ImageTexture.create_from_image(image)
	# Rock and mineral surfaces follow the actual biome field on shuffled
	# maps too. Retain its 4 m resolution for narrow volcanic channels.
	var strata := Image.create_empty(Geo.N,Geo.N,false,Image.FORMAT_RGBA8)
	var channels := {Geo.B.SNOW: Color(1,0,0,0),Geo.B.TOXIC: Color(0,1,0,0),
			Geo.B.LAVA: Color(0,0,1,0),Geo.B.VOID: Color(0,0,0,1)}
	var biomes := world.data.biome
	for i in biomes.size():
		var b := biomes[i]
		if channels.has(b): strata.set_pixel(i%Geo.N,i/Geo.N,channels[b])
	geology = strata
	for b in bounds:
		var rect: Rect2i = bounds[b].grow(48)
		rect.size = (rect.size+Vector2i.ONE)/2*2
		bounds[b] = rect

static func _filter(a: PackedVector4Array, start: int, i: int, stride: int) -> Vector4:
	var sum := a[start+i*stride]*3.0
	for j in [1,2]:
		sum += (a[start+maxi(0,i-j)*stride]+a[start+mini(N-1,i+j)*stride])*(3-j)
	return sum/9.0

func _weights(p: Vector3) -> Color:
	if Geo.where(p) != 0: return Color.TRANSPARENT
	var uv := ((Vector2(p.x,p.z) + Vector2.ONE*1280.0)/CELL - Vector2.ONE*0.5).clampf(0,N-1.001)
	var i := Vector2i(uv)
	var f := uv-Vector2(i)
	var a := image.get_pixelv(i).lerp(image.get_pixelv(i+Vector2i.RIGHT),f.x)
	var b := image.get_pixelv(i+Vector2i.DOWN).lerp(image.get_pixelv(i+Vector2i.ONE),f.x)
	return a.lerp(b,f.y)

func sample_wastes(p: Vector3) -> float:
	return _weights(p).a

func sample_zen(p: Vector3) -> float:
	var rect: Rect2i = bounds[Geo.B.ZEN]
	var q := Vector2i(floori(p.x),floori(p.z))
	if not rect.has_point(q) or Geo.where(p)!=0: return 0.0
	return zen_field.get_pixelv(q-rect.position).r

func sample(p: Vector3) -> Vector3:
	var c := _weights(p)
	return Vector3(c.r,c.g,c.b)

# The leading edge of the mid-distance layer can be 34 m ahead of the
# camera. Enable the batch before any root enters the soft boundary.
func near_field(p: Vector3) -> bool:
	if Geo.where(p) != 0: return false
	var pos := Vector2i(floori(p.x),floori(p.z))
	for b in SURFACES:
		if bounds[b].grow(40).has_point(pos): return true
	return bounds[Geo.B.DESERT].grow(40).has_point(pos)
