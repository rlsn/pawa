class_name WorldData
extends Resource
## Baked by tools/bake_world.gd. Everything static about the map.
@export var heights := PackedFloat32Array()      # N x N, 4 m spacing
@export var biome := PackedByteArray()           # N x N dominant biome
@export var block := PackedByteArray()           # 1024 x 1024, 2 m cells covered by buildings
@export var map: Image                           # 1024 x 1024 rgb = ground colour, a = road distance / 24 m
@export var kit := {}                            # cell -> {shape: MultiMesh buffer (20 floats)}
@export var props := {}                          # cell -> {type: PackedFloat32Array [x,y,z,yaw,scale,tint]}
@export var boxes := PackedFloat32Array()        # colliders [cx,cy,cz,sx,sy,sz,yaw]
@export var poi: Array = []                      # {t, p, ...}
