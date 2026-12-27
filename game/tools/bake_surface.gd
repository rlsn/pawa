extends SceneTree
## Bake once with godot --headless --path game -s tools/bake_surface.gd
## Four seamless linear masks share a tile. R sand, G trail, B strata, A heath.
const N := 1024
var rng := RandomNumberGenerator.new()

func _field(freq: float, octaves: int) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.fractal_octaves = octaves
	noise.fractal_gain = 0.46
	var img := noise.get_seamless_image(N,N,false,false,0.15)
	img.convert(Image.FORMAT_L8)
	return img.get_data()

# Scatter small groups of worn flecks. Each chip has a light face and a
# darker lip. Stamps wrap so there is no border in the tiled material.
func _chips(tile: Image, layer: int, groups: int, width: float, aspect: float) -> void:
	for i in groups:
		var center := Vector2(rng.randf()*N,rng.randf()*N)
		var angle := rng.randf_range(-0.54,0.54)
		var size := rng.randf_range(0.42,1.1)*width
		for j in rng.randi_range(3,11):
			var a := angle+rng.randf_range(-0.49,0.49)
			var pos := center+Vector2(rng.randfn()*4.5,rng.randfn()*2.2)*size
			var r := maxf(1.0,size*pow(0.82,j))
			var dir := Vector2.from_angle(a)
			var extent := ceili(r+1.0)
			var value := rng.randf_range(0.20,0.42)
			for y in range(-extent,extent+1):
				for x in range(-extent,extent+1):
					var p := Vector2(x,y)
					var u := p.dot(dir)/r
					var v := p.cross(dir)/maxf(0.82,r*aspect)
					var d := u*u+v*v+absf(u+0.26*v)*0.21
					if d>1.06: continue
					var q := Vector2i(pos)+Vector2i(x,y)
					q = Vector2i(posmod(q.x,N),posmod(q.y,N))
					var c := tile.get_pixelv(q)
					var tint := 0.5+value*(1.0 if v> -0.34+0.23*u else -0.83)
					c[layer] = lerpf(c[layer],tint,1.0-smoothstep(0.58,1.06,d))
					tile.set_pixelv(q,c)

func _init() -> void:
	rng.seed = 18041
	var swell := _field(0.006,3)
	var fine := _field(0.042,3)
	var grit := _field(0.18,2)
	var tile := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var i := y*N+x
			var broad := swell[i]/255.0-0.5
			var cut := fine[i]/255.0-0.5
			var dust := grit[i]/255.0-0.5
			var fleck := rng.randf()-0.5
			# Keep wind direction out of the shared material. Repeated parallel
			# furrows in this channel used to show through every sandy surface.
			var sand := 0.50+0.16*broad+0.18*cut+0.26*dust+0.14*fleck
			var grain := smoothstep(-0.13,0.07,cut+0.45*dust+0.28*broad)-0.5
			var trail := 0.49+0.17*broad+0.17*grain+0.19*dust+0.083*fleck
			var band := fposmod((y*7-x)*1.0/N+broad*1.2+0.11*cut,1.0)
			var lip := smoothstep(0.65,0.96,band)-smoothstep(0.02,0.19,band)
			var shale := 0.56+0.17*lip+0.36*broad+0.18*cut+0.069*dust
			var grass := 0.5+0.52*broad+0.29*cut+0.083*dust
			tile.set_pixel(x,y,Color(sand,trail,shale,grass).clamp())
	_chips(tile,0,189,5.3,0.52)
	_chips(tile,1,424,7.0,0.62)
	_chips(tile,1,330,2.2,0.77)
	_chips(tile,2,90,12.0,0.29)
	_chips(tile,3,216,6.2,0.38)
	_chips(tile,1,63,13.8,0.47)
	quit(tile.save_png("res://data/ground_detail.png"))
