class_name Metro
extends Node3D
## The train of a metro ride, on a viaduct in the real world. It runs past the station you leave and past the one you
## arrive at, so the country, the hour and the weather outside are the ones you were in and the ones you will step out into.
## Along a line x is the way it goes, and -z the side the windows look out on: that is where the station is.
const GAP := 15.0                  # between two pillars
const B := Geo.B
const LOCALS := ["thug", "suit", "raider", "skier", "tourist", "hazmat", "pirate", "skel", "zombie", "monk", "imp", "glitch"]      # monsters who can sit on a bench
# what people wear in a country, and in some weathers wherever they are: [outfit, hat, face], see Look
const WEAR := {B.PLAINS: [0, 2, 0], B.FOREST: [3, 4, 7], B.SNOW: [1, 3, 0], B.DESERT: [5, 4, 2], B.TOXIC: [8, 1, 5], B.ISLAND: [4, 4, 2], B.CITY: [2, 1, 1], B.GRAVE: [6, 5, 9], B.ZEN: [5, 13, 0], B.LAVA: [7, 11, 0], B.VOID: [8, 0, 3]}
const WET := [9, 1, 0]; const COLD := [1, 3, 5]; const HOT := [4, 4, 2]
const WEATHER_WEAR := {"rain": WET, "storm": WET, "acid": WET, "rainbow": WET, "blizzard": COLD, "heat": HOT}
const DUSTY := ["spores", "devils", "ash", "fog"]      # what you put a mask on for

var train := Node3D.new(); var near: MeshInstance3D; var track: MeshInstance3D; var pane: ShaderMaterial; var lamps: Array = []
var hero: Rig; var folk: Array = []

func _init() -> void:
	add_child(train)
	for i in 3: _mesh(train, _car(i), Vector3((1 - i) * 13.6, 0, 0))
	near = _mesh(train, _side(Mk.new(), 1.5), Vector3.ZERO)
	pane = ShaderMaterial.new(); pane.shader = load("res://shaders/pane.gdshader"); var q := QuadMesh.new(); q.size = Vector2(1.85, 1.35)
	for i in 6: var g := MeshInstance3D.new(); g.mesh = q; g.material_override = pane; g.position = Vector3(-5.375 + i * 2.15, 1.62, -1.42); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; train.add_child(g)
	for x in [-13.6, -3.2, 3.2, 13.6]: var l := OmniLight3D.new(); l.position = Vector3(x, 2.4, 0.5); l.omni_range = 7.5; l.light_color = Color("ffe2b0"); train.add_child(l); lamps.append(l)

func _mesh(p: Node3D, m: Mk, at: Vector3) -> MeshInstance3D: var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = MuseumUi.mat_of(Color("fff3b0")); mi.position = at; p.add_child(mi); return mi

# ------------------------------------------------------------------ the train
func _side(m: Mk, z: float) -> Mk:
	## One long wall with windows: yellow below, ink above, a pink line between.
	m.box(Vector3(0, 0.42, z), Vector3(13.2, 0.95, 0.12), Kit.SUN); m.box(Vector3(0, 0.82, z), Vector3(13.24, 0.16, 0.15), Kit.HOT); m.box(Vector3(0, 2.55, z), Vector3(13.2, 0.55, 0.12), Kit.SUN)
	for i in 7: m.box(Vector3(-6.45 + i * 2.15, 1.6, z), Vector3(0.32, 1.5, 0.12), Kit.SUN)
	for i in 6: m.box(Vector3(-5.375 + i * 2.15, 0.93, z), Vector3(1.85, 0.08, 0.16), Color("e8e4f4"))
	return m

func _car(i: int) -> Mk:
	var m := Mk.new(); _side(m, -1.5)
	if i != 1: _side(m, 1.5)
	m.box(Vector3(0, -0.1, 0), Vector3(13.2, 0.2, 3.1), Color("4a4468")); m.box(Vector3(0, 2.9, 0), Vector3(13.3, 0.2, 3.2), Kit.INK); m.box(Vector3(0, 3.08, 0), Vector3(9.0, 0.24, 1.8), Color("3a3163")); m.box(Vector3(0, 2.76, 0), Vector3(12.0, 0.05, 0.5), Color(1, 1, 1, 0))
	for s in [-1, 1]:
		m.box(Vector3(s * 6.6, 1.4, 0), Vector3(0.16, 3.0, 3.1), Color("e0a020")); m.box(Vector3(s * 4.3, -0.55, 0), Vector3(2.6, 0.6, 2.0), Color("1d1836")); m.box(Vector3(s * 3.4, 0.45, -1.1), Vector3(4.6, 0.12, 0.7), Color("3f7cc2")); m.box(Vector3(s * 3.4, 0.85, -1.38), Vector3(4.6, 0.6, 0.1), Color("3f7cc2"))
		m.cyl(Vector3(s * 1.15, 1.4, -0.75), 0.035, 0.035, 2.8, Color("d8dcea"), 6)
	m.at(Vector3(0, 2.32, -0.35), Vector3(0, 0, PI / 2)); m.cyl(Vector3.ZERO, 0.03, 0.03, 12.6, Color("d8dcea"), 6); m.at()
	for q in 9: m.box(Vector3(-5.6 + q * 1.4, 2.17, -0.35), Vector3(0.04, 0.28, 0.04), Color("ece8f8")); m.box(Vector3(-5.6 + q * 1.4, 2.0, -0.35), Vector3(0.17, 0.06, 0.06), Color("ece8f8"))
	if i == 0: m.box(Vector3(7.3, 0.75, 0), Vector3(1.4, 1.6, 3.0), Kit.SUN, 0.9); m.box(Vector3(7.15, 2.05, 0), Vector3(1.0, 1.3, 2.8), Kit.INK, 0.8); m.box(Vector3(8.02, 0.95, 0.95), Vector3(0.1, 0.3, 0.45), Color(1, 1, 1, 0)); m.box(Vector3(8.02, 0.95, -0.95), Vector3(0.1, 0.3, 0.45), Color(1, 1, 1, 0)); m.box(Vector3(7.98, 0.45, 0), Vector3(0.12, 0.18, 2.6), Kit.HOT)
	return m

# ------------------------------------------------------------------ who is on it
func board(from: Vector3, to: Vector3) -> void:
	## You, as you look right now, two people from where you were and two who live where you are going.
	hero = Look.hero(Game.color, Game.look); train.add_child(hero); hero.position = Vector3(-0.75, 0, -0.35); hero.rotation.y = PI - 0.35
	for q in [[from, -3.35, -2.35], [to, 3.3, 2.15]]: _sit(_local(World.I.biome(q[0].x, q[0].z, q[0].y)), q[1]); _sit(Look.hero(randi() % Game.HERO_COLORS.size(), dressed(q[0])), q[2])

func _sit(r: Rig, x: float) -> void: train.add_child(r); r.position = Vector3(x, -0.22, -1.0); r.rotation.y = PI + randf_range(-0.3, 0.3); folk.append(r)

static func _local(b: int) -> Rig:
	var ids := EnemyDB.E.keys().filter(func(k): return EnemyDB.E[k].b.has(b) and EnemyDB.E[k].rig[0] in LOCALS)
	var r: Array = EnemyDB.E[ids[randi() % ids.size()] if not ids.is_empty() else "suit"].rig; return Rig.new().build(r[0], Color(r[1]), Color(r[2]), Color(r[3]), Color(r[4]))

static func dressed(p: Vector3) -> Array:
	## Somebody who knows what the weather is like there.
	var l := Look.random(); var k := Weather.I.name_at(p); var w: Array = WEATHER_WEAR.get(k, WEAR.get(World.I.biome(p.x, p.z, p.y), WEAR[B.PLAINS]))
	l[Look.OUTFIT] = w[0]; l[Look.HAT] = w[1]; l[Look.FACE] = 5 if k in DUSTY else w[2]; l[Look.BACK] = 1; return l      # nobody leans back on a backpack

func live(dt: float, t: float, speed: float) -> void:
	## Everybody holds on, the lamps make up for the daylight, and the windows show the weather.
	for r in [hero] + folk: r.animate(dt, 0.0)
	var sway := sin(t * 2.6) * 0.05; hero.rot("armr", Vector3(2.86, 0, -0.10 + sway)); hero.rot("forer", Vector3(0.12, 0, 0)); hero.parts.body.rotation.z = sway
	for i in folk.size():
		var r: Rig = folk[i]; var nap := World.I.night if i % 2 == 0 else 0.0      # at night half of them doze off
		for s in ["l", "r"]: r.rot("leg" + s, Vector3(1.5, 0, 0)); r.rot("shin" + s, Vector3(-1.45, 0, 0)); r.rot("arm" + s, Vector3(0.75, 0, 0)); r.rot("fore" + s, Vector3(0.7, 0, 0))
		r.parts.head.rotation = Vector3(-0.2 - 0.35 * nap + 0.08 * sin(t * 1.4 + i), 0.25 * sin(t * 0.9 + i * 2.0) * (1.0 - nap), 0); r.parts.body.rotation.z = sway * 0.6
	var L := Weather.I.look; for l in lamps: l.light_energy = lerpf(0.35, 1.5, maxf(World.I.night, L.t * 0.5))
	pane.set_shader_parameter("rain", L.rain); pane.set_shader_parameter("drop", Weather.I.drop); pane.set_shader_parameter("frost", L.snow); pane.set_shader_parameter("speed", speed)

# ------------------------------------------------------------------ where it runs
static func _top(x: float, z: float) -> float:
	## The highest thing that stands here, or the water.
	return maxf(World.I.ground_ray(Vector3(x, 0, z), Geo.SKY_Y - 2.0, 60.0), 0.0)

static func _trees(at: Vector3, r: float) -> Dictionary:
	## How high the trees and lamps reach, by squares of 4 m.
	var out := {}; var P: Dictionary = World.I.data.props
	for k in P:
		if Realms.layer(k) != 0: continue
		var c := Realms.corner(k) + Vector2.ONE * Geo.CELL * 0.5; if maxf(absf(c.x - at.x), absf(c.y - at.z)) > r + Geo.CELL * 0.5: continue
		for n in P[k]:
			var h: float = PropLib.INFO[n].h; if h < 2.0: continue
			var a: PackedFloat32Array = P[k][n]
			for i in range(0, a.size(), 6):
				var y := a[i + 1] + h * a[i + 4]
				for u in [-2.2, 2.2]: for w in [-2.2, 2.2]: var q := Vector2i(floori((a[i] + u) * 0.25), floori((a[i + 2] + w) * 0.25)); out[q] = maxf(out.get(q, -99.0), y)
	return out

static func _hits(w: Transform3D, lo: float, hi: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(hi - lo, 3.6, 20.0); q.shape = b; q.collision_mask = 1; q.transform = w * Transform3D(Basis(), Vector3((lo + hi) * 0.5, 2.2, 7.6))
	return not World.I.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

static func way(at: Vector3, lo: float, hi: float) -> Transform3D:
	## A straight, level line past this station, free from lo to hi along it: as low as it can be, over everything in its way,
	## with room for the camera beside it and this country, not the next one, in the windows.
	var best := Transform3D(Basis(), at + Vector3.UP * 14.0); var most := -1e9; var trees := _trees(at, maxf(-lo, hi) + 20.0); var home := World.I.biome(at.x, at.z, at.y); var n := ceili((hi - lo) / 6.0)
	for k in 16:
		var d := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 16.0); var side := d.cross(Vector3.UP)
		for off in [13.0, 24.0]:
			var o: Vector3 = at + side * off; var y := at.y + 5.5
			for i in n + 1:
				for z in [-2.4, 2.4, 7.0, 12.0, 17.0]:
					var p: Vector3 = o + d * lerpf(lo, hi, float(i) / n) + side * z; y = maxf(y, maxf(_top(p.x, p.z), trees.get(Vector2i(floori(p.x * 0.25), floori(p.z * 0.25)), -99.0)) + (1.8 if z < 7.0 else 0.2))
				if at.y - y < most: break
			var sc := at.y - y; if sc < most: continue
			for i in 6:
				var x := lerpf(lo, hi, (i + 0.5) / 6.0)
				for z in [-14.0, -40.0, -80.0, -140.0]:
					var p: Vector3 = o + d * x + side * z; var up := _top(p.x, p.z) - y
					if World.I.biome(p.x, p.z) != home: sc -= 1.7
					if up > 3.0: sc += [-9.0, -5.0, 0.7, 0.7][[-14.0, -40.0, -80.0, -140.0].find(z)]      # a wall close by hides everything, a skyline far off is what you look at
			if sc > most and _hits(Transform3D(Basis(d, Vector3.UP, side), Vector3(o.x, y, o.z)), lo, hi): sc -= 15.0      # something thin between the places looked at
			if sc > most: most = sc; best = Transform3D(Basis(d, Vector3.UP, side), Vector3(o.x, y, o.z))
	return best

func lay(w: Transform3D, lo: float, hi: float) -> void:
	## Puts the train on this line, with rails and pillars under it.
	transform = w; if track: track.queue_free()
	var m := Mk.new(); var mid := (lo + hi) * 0.5; var l := hi - lo
	m.box(Vector3(mid, -1.35, 0), Vector3(l, 0.5, 4.6), Color("8f97a8"))
	for s in [-1, 1]: m.box(Vector3(mid, -1.02, s * 0.75), Vector3(l, 0.16, 0.12), Color("d8dcea")); m.box(Vector3(mid, -0.95, s * 2.25), Vector3(l, 0.5, 0.12), Color("b8bfcc"))
	for i in int(l / GAP):
		var x := lo + (i + 0.5) * GAP; var p := w * Vector3(x, 0, 0); var h := w.origin.y - 1.6 - World.I.ground(p.x, p.z) + 1.0      # a metre into the ground
		if h > 1.0: m.box(Vector3(x, -1.6 - h * 0.5, 0), Vector3(1.4, h, 1.8), Color("a0a8b8"), 0.85)
		m.box(Vector3(x + GAP * 0.5, 1.0, -2.6), Vector3(0.16, 4.8, 0.16), Color("5a6078"))
	track = _mesh(self, m, Vector3.ZERO)
