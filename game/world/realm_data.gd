class_name RealmData
extends Resource
## Baked by tools/bake_realms.gd: the three hidden places. Every array holds one entry per realm, in the order of Geo.REALMS,
## with positions counted from the middle of that realm.
@export var floors: Array = []      # PackedFloat32Array, N x N, 4 m apart
@export var tops: Array = []        # the ceiling of a cave, or the underside of an island
@export var open: Array = []        # PackedByteArray, one per square: 1 is ground, 2 has something solid on it
@export var col: Array = []         # Image N x N: ground colour
@export var lit: Array = []         # Image N x N: light of lamps, lava and crystals, half as bright as it is
@export var map: Array = []         # Image 256 x 256, for the map page
@export var kit: Array = []         # cell -> shape -> transforms, colours
@export var props: Array = []       # cell -> type -> x, y, z, turn, size, dice
@export var boxes: Array = []
@export var poi: Array = []
