class_name GroundGrid
## The authored heights stay on a 4 m grid and navigation on a 2 m grid.
## Only the runtime surface (physics, rendering and roots) uses 1 m samples.
const SUBDIV := 4
const N := (Geo.N-1)*SUBDIV+1
const STEP := Geo.STEP/SUBDIV
const CHUNK := int(Geo.CELL/STEP)
const BLOCKS := (Geo.N-1)*2
const BLOCK_STRIDE := (N-1)/BLOCKS

static func refine(src: PackedFloat32Array, data: WorldData = null) -> PackedFloat32Array:
	var mid := double_grid(src,Geo.N)
	if data: _contours(mid,data)
	return double_grid(mid,BLOCKS+1)

static func double_grid(src: PackedFloat32Array, side: int) -> PackedFloat32Array:
	assert(src.size()==side*side)
	var n := 2*side-1
	var h := PackedFloat32Array()
	h.resize(n*n)
	# Fill even rows first. The vertical pass only writes into the gaps.
	for row in side: _double_row(src,h,side,row)
	for col in n: _double_column(h,side,col)
	return h

# Adjacent Hermite segments share a tangent. Carry it at full precision,
# even across a nearly flat segment whose own midpoint uses the mean.
static func _double_row(src: PackedFloat32Array, h: PackedFloat32Array, side: int, row: int) -> void:
	var start := row*side
	var dst := row*2*(2*side-1)
	var last := start+side-1
	var b := src[start]
	var c := src[start+1]
	var slope := c-b
	var tangent := 0.0
	for k in range(start+1,last+1):
		var d := src[k+1] if k<last else c
		var right := d-c
		h[dst] = b
		if slope==0.0: # Level ground, most of it the sea.
			h[dst+1] = b
			tangent = 0.0
		else:
			# Zero tangents at extrema and endpoints prevent overshoot.
			var next := 2.0*right*slope/(right+slope) if right*slope>0.0 else 0.0
			h[dst+1] = (b+c)*0.5 if absf(slope)<0.0001 else (b+c)*0.5+0.125*(tangent-next)
			tangent = next
		dst += 2
		b = c
		c = d
		slope = right
	h[dst] = b

static func _double_column(h: PackedFloat32Array, side: int, col: int) -> void:
	var n := 2*side-1
	var last := col+(side-1)*2*n
	var gap := col+n
	var b := h[col]
	var c := h[col+2*n]
	var slope := c-b
	var tangent := 0.0
	for k in range(col+2*n,last+1,2*n):
		var d := h[k+2*n] if k<last else c
		var right := d-c
		if slope==0.0:
			h[gap] = b
			tangent = 0.0
		else:
			var next := 2.0*right*slope/(right+slope) if right*slope>0.0 else 0.0
			h[gap] = (b+c)*0.5 if absf(slope)<0.0001 else (b+c)*0.5+0.125*(tangent-next)
			tangent = next
		gap += 2*n
		b = c
		c = d
		slope = right

# Work at the old 2 m spacing before fitting the final curves. A symmetric
# nine-point stencil measures bends across the diagonals as well as the axes.
# Planes have zero curvature, so they retain their grade and elevation.
static func _contours(h: PackedFloat32Array, data: WorldData) -> void:
	const S := BLOCKS+1
	var src := h.duplicate()
	var cells := data.block
	var paint := data.map.get_data()
	var biomes := data.biome
	for j in range(1,S-1):
		var row := j*S
		var z := 2*j-int(Geo.HALF)
		for i in range(1,S-1):
			var k := row+i
			var y := src[k]
			if y < -3.0: continue
			var b := biomes[((j+1)/2)*Geo.N+(i+1)/2]
			if b==Geo.B.CITY: continue
			var u := j*BLOCKS+i
			if cells[u] or cells[u-1] or cells[u-BLOCKS] or cells[u-BLOCKS-1]: continue
			# The nearest of the four adjacent road texels protects both verges.
			var a := 4*u+3
			var road := mini(mini(paint[a],paint[a-4]),mini(paint[a-4*BLOCKS],paint[a-4*BLOCKS-4]))
			if road<80: continue
			var cross_sum := src[k-1]+src[k+1]+src[k-S]+src[k+S]
			var corner_sum := src[k-S-1]+src[k-S+1]+src[k+S-1]+src[k+S+1]
			var bend := (4.0*cross_sum+corner_sum)*0.05-y
			if absf(bend)<0.0001: continue
			var amount := smoothstep(80.0,158.0,road)*smoothstep(-3.0,-0.5,y)
			var change: float
			match b:
				Geo.B.PLAINS: # Long, rounded downs.
					change = clampf(bend*0.85,-0.16,0.16)
				Geo.B.FOREST: # Settle exposed knuckles, retain damp gullies.
					change = clampf(bend*0.74,-0.26,0.13)
				Geo.B.ISLAND: # Round sandy coves more than the limestone rim.
					change = clampf(bend*lerpf(0.87,0.48,smoothstep(1.0,9.0,y)),-0.36,0.28)
				Geo.B.SNOW: # Fill pockets of snow but leave the high spine sharp.
					change = clampf(bend*(0.86 if bend>0.0 else 0.56),-0.46,0.76)
				Geo.B.DESERT,Geo.B.GRAVE: # Talus collects below steep scarps.
					change = clampf(bend*0.61,-0.21,0.44)
				Geo.B.ZEN: # Preserve the flat treads and low pond beds.
					change = clampf(bend*0.64,-0.25,0.25)*smoothstep(0.28,1.36,y)
				Geo.B.TOXIC: # Scoured, shallow drainage basins.
					change = clampf(bend*0.78,-0.26,0.10)
				Geo.B.LAVA:
					var x := 2*i-int(Geo.HALF)
					if Geo.pit(x,z)<Geo.PIT+18.0: continue
					change = clampf(bend*0.56,-0.36,0.27)*smoothstep(Geo.LAVA_Y+0.5,Geo.LAVA_Y+3.0,y)
				Geo.B.VOID: # Bevel the edges of the intentional stepped grid.
					change = clampf(bend*0.42,-0.18,0.18)
				_: continue
			# Keep the shore and the swimming threshold on their original sides.
			var margin := minf(absf(y),absf(y+0.6))
			var delta := change*amount*smoothstep(0.0,0.54,margin)
			h[k] += clampf(delta,-0.9*margin,0.9*margin)

# Round the windward faces, steepen the slip faces and expose short
# terraces. Fade to the original heights at every route, pad and shore.
static func dunes(h: PackedFloat32Array, data: WorldData, area: Springs) -> void:
	var town := Geo.town(area.region)
	var town_at: Vector2 = town.p
	var town_r: float = town.r
	var arena_at: Vector2 = area.arena.p
	var arena_r: float = area.arena.r
	var pit := World.pit_at()
	var field := area.field
	var rock := FastNoiseLite.new()
	rock.seed = 5237+Geo.map
	rock.frequency = 0.013
	rock.fractal_octaves = 2
	# Read only the original slopes during the first pass. Reading already
	# displaced neighbours turns smooth lee slopes into sawtooth ridges.
	var step_m := int(STEP)
	var stride := ceili(float(area.size_m.x)/step_m)
	var rows := ceili(float(area.size_m.y)/step_m)
	var influence := PackedFloat32Array()
	var shift := PackedFloat32Array()
	influence.resize(rows*stride)
	shift.resize(rows*stride)
	var start := Vector2i((Vector2(area.origin)+Vector2.ONE*Geo.HALF)/STEP)
	for j in range(1,rows-1):
		var row := start.y+j
		if row<=0 or row>=N-1: continue
		var z := row*step_m-int(Geo.HALF)
		for i in range(1,stride-1):
			var col := start.x+i
			if col<=0 or col>=N-1: continue
			var k := row*N+col
			var y := h[k]
			if y<2.0 or data.block[(row/BLOCK_STRIDE)*BLOCKS+col/BLOCK_STRIDE]!=0: continue
			var x := col*step_m-int(Geo.HALF)
			var pixel := field.get_pixel(x-area.origin.x,z-area.origin.y)
			if pixel.r<0.84 or pixel.g>0.0 or pixel.a>0.0: continue
			var p := Vector2(x,z)
			var road := data.road(x,z)
			if road<=7.0: continue
			var room := minf(p.distance_to(town_at)-town_r,p.distance_to(arena_at)-arena_r)
			if room<6.0 or Vector2(x-pit.x,z-pit.y).length()<Geo.PIT+14.0: continue
			var margin := smoothstep(7.0,19.0,road)*smoothstep(6.0,27.0,room)
			if margin<=0.0: continue
			var grade := Vector2(h[k-1]-h[k+1],h[k-N]-h[k+N]).length()/(2.0*STEP)
			margin *= smoothstep(0.84,1.0,pixel.r)*smoothstep(2.0,7.0,y)*(1.0-smoothstep(0.375,0.875,grade))
			var drift := rock.get_noise_2d(x,z)
			var wave := 0.092*x+0.039*z+drift*2.26
			var crest := sin(wave)-0.24*sin(2.0*wave+0.21)
			var sand := (0.63+crest)*(1.46+0.81*drift)+0.52*sin(0.161*x+0.10*z+drift)
			var plane := fposmod(y+drift*1.7,6.0)
			var ledge := (6.0*smoothstep(0.97,5.03,plane)-plane)*0.76
			var idx := j*stride+i
			influence[idx] = margin
			shift[idx] = lerpf(sand,ledge,smoothstep(10.5,23.0,y+drift*7.0))
	# A constant 8 m shoulder regardless of grid resolution.
	const FALL := STEP/8.0
	for k in range(stride+1,influence.size()-stride-1):
		influence[k] = minf(influence[k],FALL+minf(influence[k-1],influence[k-stride]))
	for j in range(rows-2,0,-1):
		for i in range(stride-2,0,-1):
			var k := j*stride+i
			if influence[k]<=0.0: continue
			influence[k] = minf(influence[k],FALL+minf(influence[k+1],influence[k+stride]))
			h[(start.y+j)*N+start.x+i] += smoothstep(0.0,1.0,influence[k])*shift[k]

static func height_image(h: PackedFloat32Array) -> Image:
	return Image.create_from_data(N,N,false,Image.FORMAT_RF,h.to_byte_array())

static func collider(h: PackedFloat32Array) -> HeightMapShape3D:
	var shape := HeightMapShape3D.new()
	shape.map_width = N
	shape.map_depth = N
	var q := h.duplicate()
	if STEP!=1.0:
		for i in q.size(): q[i] /= STEP
	# Only physics uses holes. The material clips the pit to a clean circle.
	var g: Vector3 = Geo.REALMS[2].gate
	var x := roundi((g.x+Geo.HALF)/STEP)
	var z := roundi((g.z+Geo.HALF)/STEP)
	var r := ceili((Geo.PIT+0.6)/STEP)+1
	for j in range(maxi(z-r,0),mini(z+r+1,N)):
		for i in range(maxi(x-r,0),mini(x+r+1,N)):
			if Geo.pit(i*STEP-Geo.HALF,j*STEP-Geo.HALF)<Geo.PIT+0.6: q[j*N+i] = NAN
	shape.map_data = q
	return shape

static func sample(h: PackedFloat32Array,x: float,z: float) -> float:
	var original := h.size()==Geo.N*Geo.N
	var n := Geo.N if original else N
	var spacing := Geo.STEP if original else STEP
	var fx := (x+Geo.HALF)/spacing
	var fz := (z+Geo.HALF)/spacing
	if fx<0.0 or fz<0.0 or fx>=n-1 or fz>=n-1: return -26.0
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j*n+i
	if fx+fz<=1.0: return h[k]+(h[k+1]-h[k])*fx+(h[k+n]-h[k])*fz
	return h[k+n+1]+(h[k+n]-h[k+n+1])*(1.0-fx)+(h[k+1]-h[k+n+1])*(1.0-fz)

# The coast's footpaths are distinct from the paved road map. Where both
# sides fall away, extend the ridge across the path, keeping the longitudinal
# grade. Take the maximum over overlapping routes, never sum the same lift.
static func shoulders(h: PackedFloat32Array, data: WorldData, area: Springs) -> void:
	const RADIUS := ceili(10.0/STEP)
	var lift := {}
	var seen := {}
	for route in area.paths:
		for i in range(1,route.size()-1):
			var p: Vector2 = route[i]
			if seen.has(p): continue
			seen[p] = true
			var peak := sample(h,p.x,p.y)
			if peak<2.2: continue
			var tangent: Vector2 = route[mini(i+3,route.size()-1)]-route[maxi(i-3,0)]
			var across := tangent.orthogonal().normalized()
			var a := p+across*8.0
			var b := p-across*8.0
			var drop := peak-maxf(sample(h,a.x,a.y),sample(h,b.x,b.y))
			if drop<1.5: continue
			var weight := smoothstep(1.5,3.7,drop)
			# Paths can meander a metre or two either side of the actual crest.
			a = p+across*4.0
			b = p-across*4.0
			var left := sample(h,a.x,a.y)
			var right := sample(h,b.x,b.y)
			var shift := clampf(2.0*(left-right)/maxf(0.5,2.0*peak-left-right),-2.0,2.0)
			p += across*shift
			var cell := Vector2i(((p+Vector2.ONE*Geo.HALF)/STEP).round())
			for z in range(maxi(1,cell.y-RADIUS),mini(N-1,cell.y+RADIUS+1)):
				for x in range(maxi(1,cell.x-RADIUS),mini(N-1,cell.x+RADIUS+1)):
					var k := z*N+x
					if h[k]<-1.6 or data.block[(z/BLOCK_STRIDE)*BLOCKS+x/BLOCK_STRIDE]!=0: continue
					if data.biome[(z/SUBDIV)*Geo.N+x/SUBDIV]!=Geo.B.ISLAND: continue
					var q := Vector2(x,z)*STEP-Vector2.ONE*Geo.HALF
					var d := (q-p).dot(across)
					var along := absf((q-p).cross(across))
					if absf(d)>10.0 or along>4.5: continue
					var inset := minf(3.25,absf(d)*0.87)
					var src := q-across*signf(d)*inset
					var delta := sample(h,src.x,src.y)-h[k]-0.068*inset
					if delta<=0.0: continue
					var edge := (1.0-smoothstep(6.0,10.0,absf(d)))*smoothstep(-1.6,1.6,h[k])
					var gain := weight*edge*(1.0-smoothstep(1.6,4.5,along))
					lift[k] = maxf(lift.get(k,0.0),gain*minf(4.3,delta))
	# Filter the displacement alone so flat ground and building pads stay put.
	for k: int in lift:
		var total: float = 6.0*lift[k]
		for step in [-1,1,-N,N]: total += lift.get(k+step,0.0)
		h[k] += total*0.1
