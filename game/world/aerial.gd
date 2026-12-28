class_name Aerial
extends Node3D
## A photo from above of the ring where a wave takes place, for the radar and the map page: the picture of the whole world is far too coarse for that.
## Taken once a wave, after everybody has arrived and before the monsters do, so it costs one small picture and nothing after that.

const PX := 640
const UP := 95.0               # how high the camera hangs. Things further off than they are ever drawn would be missing
const LATER := 1.3             # seconds until houses and trees are there
var seq := -1                  # of the wave it was taken for, or is waiting for
var t := 0.0
var done := false
var c := Vector2.ZERO; var half := 1.0      # what is on it: the middle, and from there to the edge
var view: SubViewport; var cam: Camera3D; var env := Environment.new()

func _ready() -> void:
	view = SubViewport.new(); view.size = Vector2i(PX, PX); view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.positional_shadow_atlas_size = 0; add_child(view)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("1c4f8a"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("dfe6f5"); env.ambient_light_energy = 0.6
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 5000.0; env.fog_depth_end = 6000.0; env.glow_intensity = 0.0      # neither can be seen, see follow()
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.rotation.x = -PI * 0.5; cam.near = 1.0; cam.far = 400.0; cam.environment = env; view.add_child(cam); cam.current = true

func follow(s: Dictionary, dt: float) -> void:
	if s.is_empty(): return
	if s.seq != seq: seq = s.seq; t = 0.0; done = false; c = Vector2(s.c.x, s.c.z); half = s.r * 1.3 + 4.0
	if done: return
	t += dt; if t < LATER: return
	env.glow_enabled = World.I.env.glow_enabled; view.scaling_3d_scale = get_viewport().scaling_3d_scale      # what decides between shaders is the same as in the game. Otherwise nearly all of them are compiled once more for this one picture, and a browser stood still for seven seconds
	done = true; cam.size = half * 2.0; cam.position = Vector3(s.c.x, s.c.y + UP, s.c.z); view.render_target_update_mode = SubViewport.UPDATE_ONCE

func sheet() -> Array:
	## [picture, which part of it]. Until the photo is there, that piece of the map of the world.
	if done: return [view.get_texture(), Rect2(0, 0, 1, 1)]
	var k := Geo.HALF * 2.0; return [World.I.picture, Rect2((c - Vector2.ONE * half + Vector2.ONE * Geo.HALF) / k, Vector2.ONE * half * 2.0 / k)]
