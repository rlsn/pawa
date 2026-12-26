class_name Fog extends Node
## What nobody in this world has been near yet. Everybody clears it for everybody: each game marks where you and your friends
## are, whoever joins gets what the others know and adds their own, and it is saved with your things.
## One page for the open world and one for each hidden place, as squares that somebody has been near or not.
const SIDE := [128, 64, 64, 64]      # squares along a page: 20 m each, 8 m in the hidden places
const SIGHT := [150.0, 80.0, 80.0, 80.0]      # how far you see. The radar shows almost twice as much of the open world, paler where nobody has been
var old := false               # from a save that knows nothing of this. What was found there tells where somebody has been
var _bits: Array[PackedByteArray] = []; var _img: Array[Image] = []; var _tex: Array = []; var _view: Array = []; var _new := [true, true, true, true]
var _t := 0.0; var _at := {}      # by player: where they were when we last looked

func _init() -> void:
	for n in SIDE: _bits.append(PackedByteArray()); _img.append(null); _tex.append(null); _view.append(null)
	clear()

func clear() -> void:
	old = false; _at = {}
	for r in 4: _bits[r] = PackedByteArray(); _bits[r].resize(SIDE[r] * SIDE[r] / 8); _img[r] = Image.create(SIDE[r], SIDE[r], false, Image.FORMAT_L8); _new[r] = true

static func _cell(r: int, x: float, z: float) -> Vector2:
	var c: Vector2 = Geo.REALMS[r].c if r > 0 else Vector2.ZERO; var half := Geo.RHALF if r > 0 else Geo.HALF
	return (Vector2(x, z) - c + Vector2.ONE * half) / (half * 2.0) * SIDE[r]

func known(r: int, x: float, z: float) -> bool:
	if Game.practice: return true
	var q := _cell(r, x, z); var k := clampi(int(q.y), 0, SIDE[r] - 1) * int(SIDE[r]) + clampi(int(q.x), 0, SIDE[r] - 1); return _bits[r][k >> 3] >> (k & 7) & 1 == 1
func knows(p: Vector3) -> bool: return known(Geo.where(p + Vector3.UP), p.x, p.z)

func reveal(r: int, x: float, z: float, by: float) -> void:
	var n: int = SIDE[r]; var q := _cell(r, x, z); var w := by * n / (2.0 * (Geo.RHALF if r > 0 else Geo.HALF)); var b := _bits[r]; var im := _img[r]; var fresh := false
	for j in range(maxi(ceili(q.y - w - 0.5), 0), mini(floori(q.y + w - 0.5), n - 1) + 1):
		var dy := j + 0.5 - q.y; var dx := sqrt(maxf(w * w - dy * dy, 0.0))
		for i in range(maxi(ceili(q.x - dx - 0.5), 0), mini(floori(q.x + dx - 0.5), n - 1) + 1):
			var k := j * n + i; if b[k >> 3] >> (k & 7) & 1: continue
			b[k >> 3] |= 1 << (k & 7); im.set_pixel(i, j, Color.WHITE); fresh = true
	if fresh: _bits[r] = b; _new[r] = true

func step(dt: float) -> void:
	## Called by Game while a world is being played.
	_t -= dt
	if _t > 0.0 or Game.practice: return
	_t = 0.25; _settle()
	for p in Game.players():
		if p is Puppet and not p.got: continue
		var o: Vector3 = p.global_position; var was = _at.get(p.pid); if was != null and was.distance_to(o) < 5.0 or not o.is_finite(): continue
		_at[p.pid] = o; var r := Geo.where(o); reveal(r, o.x, o.z, SIGHT[r] + (clampf(o.y - 60.0, 0.0, 200.0) * 0.75 if r == 0 else 0.0))      # from high up you see further

func _settle() -> void:
	if not old or Game.poi == null: return
	old = false
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; if Game.found.has(str(id)) or d.t == "station" and Game.stations.has(d.n) or d.t == "beacon" and Game.bosses_down.has(d.boss): var r := Geo.where(d.p + Vector3.UP); reveal(r, d.p.x, d.p.z, SIGHT[r])
	for c in Enemies.I.camps: if Game.found.has(str(c.id)): var r := Geo.where(c.p + Vector3.UP); reveal(r, c.p.x, c.p.z, SIGHT[r])

# ------------------------------------------------------------------ to friends and into the save
func pages() -> Array: _settle(); return _bits.duplicate()
func merge(a) -> void:
	## From another player, perhaps a stranger: what does not fit is left out.
	if not a is Array or a.size() != 4: return
	for r in 4:
		if not a[r] is PackedByteArray or a[r].size() != _bits[r].size(): continue
		var b := _bits[r]; var n: int = SIDE[r]; var fresh := false; var from: PackedByteArray = a[r]
		for i in b.size():
			var add := from[i] & ~b[i]; if add == 0: continue
			b[i] |= add; fresh = true; for k in 8: if add >> k & 1: _img[r].set_pixel((i * 8 + k) % n, (i * 8 + k) / n, Color.WHITE)
		if fresh: _bits[r] = b; _new[r] = true
func pack() -> Array: return _bits.map(func(b: PackedByteArray): return "" if b.count(0) == b.size() else Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE)))
func unpack(a) -> void:
	clear(); if not a is Array or a.size() != 4: old = true; return
	merge(range(4).map(func(r): return Marshalls.base64_to_raw(a[r]).decompress(_bits[r].size(), FileAccess.COMPRESSION_DEFLATE) if a[r] is String and a[r] != "" else null))

# ------------------------------------------------------------------ the picture
func tex(r: int) -> Texture2D:
	## Clouds over what is unknown, to be laid over the map of that page. Drawn again only when there is news.
	if _view[r] == null:
		var v := SubViewport.new(); v.size = Vector2i.ONE * (512 if r == 0 else 256); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(v)
		_tex[r] = ImageTexture.create_from_image(_img[r]); var m := ShaderMaterial.new(); m.shader = load("res://shaders/fog.gdshader"); m.set_shader_parameter("seen", _tex[r]); m.set_shader_parameter("side", float(SIDE[r]))
		var q := ColorRect.new(); q.size = v.size; q.material = m; v.add_child(q); _view[r] = v
	if _new[r]: _new[r] = false; _tex[r].update(_img[r]); _view[r].render_target_update_mode = SubViewport.UPDATE_ONCE
	return _view[r].get_texture()
