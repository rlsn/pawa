class_name WorldData
extends Resource
## Baked by tools/bake_world.gd. Everything static about the map.
@export var heights := PackedFloat32Array()      # N x N, 4 m spacing
@export var biome := PackedByteArray()           # N x N dominant biome
@export var block := PackedByteArray()           # 1280 x 1280, 2 m cells covered by buildings
@export var map: Image                           # 1280 x 1280 rgb = ground colour, a = road distance / 24 m
@export var kit := {}                            # cell -> {shape: MultiMesh buffer (20 floats)}
@export var props := {}                          # cell -> {type: PackedFloat32Array [x,y,z,yaw,scale,tint]}
@export var boxes := PackedFloat32Array()        # colliders [cx,cy,cz,sx,sy,sz,yaw]
@export var poi: Array = []                      # {t, p, ...}

# The distance to a road is asked for hundreds of thousands of times while the world is planted, so it is read from the bare bytes of the map.
static var _near := _shares()
static func _shares() -> PackedFloat32Array:
	var l := PackedFloat32Array(); for i in 256: l.append(i / 255.0)
	return l
var _bytes: PackedByteArray; var _wide := 0; var _tall := 0
func road(x: float, z: float) -> float:
	## In metres, up to 24.
	if _wide == 0: _bytes = map.get_data(); _wide = map.get_width(); _tall = map.get_height()
	return _near[_bytes[(clampi(int((z + Geo.HALF) * 0.5), 0, _tall - 1) * _wide + clampi(int((x + Geo.HALF) * 0.5), 0, _wide - 1)) * 4 + 3]] * 24.0
