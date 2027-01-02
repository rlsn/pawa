class_name Reticle
## The crosshairs to choose from in the settings. Each says with its own shape where you aim and how wide you shoot. Hits, criticals and waits look the same around all of them, see Hud.
## Every one has an edge of the opposite brightness, so that it shows on snow as well as at night.
const ALL := [                 # [id, name, colour, how far from the middle its corners reach: that is where the mark of a hit begins]
	["needles", "Needles", Color.WHITE, 11.5],
	["dot", "Red dot", Color("ff4b3e"), 9.0],
	["ring", "Ring", Color.WHITE, 15.0],
	["cross", "Cross", Color("5dff9b"), 9.5],
	["frame", "Viewfinder", Color("7fe3ff"), 22.0],
	["arrow", "Arrowhead", Color("ff8a3c"), 14.0],
	["claws", "Three claws", Color("c99bff"), 20.0],
	["scope", "Scope", Kit.INK, 9.5],
	["paw", "Paw", Color("ffb3d1"), 15.0],
	["mouse", "Cursor", Color.WHITE, 13.0]]

static func row(id: Variant) -> Array:
	## The one with this id, and the first for an id nobody knows.
	for q in ALL: if q[0] is String and id is String and q[0] == id: return q
	return ALL[0]

static func draw(ci: CanvasItem, c: Vector2, id: Variant, open := 0.0, beat := 0.0, crit := 0.0) -> void:
	## open: pixels it is thrown apart. beat: 1 when something is hit, and fading. crit: how golden it is.
	var q := row(id); var col: Color = q[2].lerp(Kit.SUN, crit); open = maxf(open, -1.5)
	match q[0]:
		"needles":
			for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]: blade(ci, c, d, 9.0 + open, 15.5 + open, 2.0, col, 0.35, 2.3)      # heaviest at the inner end, where you look
			Kit.diamond(ci, c, 5.6 + 1.2 * beat, Color(Kit.INK, 0.9)); Kit.diamond(ci, c, 2.8 + 1.2 * beat, col)
		"dot": _dot(ci, c, 3.4 + 1.4 * beat, col)
		"ring":
			var r := 10.0 + open; ci.draw_arc(c, r, 0, TAU, 40, Color(Kit.INK, 0.9), 5.6, true); ci.draw_arc(c, r, 0, TAU, 40, col, 2.0, true); _dot(ci, c, 1.9 + 1.2 * beat, col)
		"cross": _lines(ci, [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP].map(func(d): return [c + d * (4.5 + open), c + d * (12.0 + open + beat)]), 2.8, col)
		"frame":
			var r := 11.0 + open; var l := []
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]: var p := c + d * r; l.append([p - Vector2(d.x * 5.5, 0), p, p - Vector2(0, d.y * 5.5)])
			_lines(ci, l, 2.0, col); _dot(ci, c, 1.7 + 1.2 * beat, col)
		"arrow":      # its tip is where you aim, and what stands there stays free
			_lines(ci, [[c + Vector2(-8.5, 9.5), c + Vector2(0, 1), c + Vector2(8.5, 9.5)], [c + Vector2(-5, 15 + open), c + Vector2(0, 10 + open), c + Vector2(5, 15 + open)]], 2.6 + 0.8 * beat, col)
		"claws":      # they turn as they open
			for i in 3: blade(ci, c, Vector2.from_angle(-PI * 0.5 + i * TAU / 3.0 + open * 0.05), 6.0 + open, 17.0 + open, 2.7, col, 0.3, 2.2)
			_dot(ci, c, 1.5 + 1.2 * beat, col)
		"scope":      # dark with a light edge, the other way round than the others. Only the dot turns golden, or snow would swallow the rest
			var l := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP].map(func(d): return [c + d * (6.0 + open), c + d * (21.0 + open)]); l.append([c + Vector2(0, 6.0 + open), c + Vector2(0, 30.0 + open)])
			for i in 3: var y := 13.0 + open + i * 6.0; var w := 5.0 - i; l.append([c + Vector2(-w, y), c + Vector2(w, y)])
			_lines(ci, l, 1.4, q[2], Color(1, 1, 1, 0.9), 1.3); _dot(ci, c, 1.6 + 1.0 * beat, Kit.RED.lerp(Kit.SUN, crit))
		"paw":
			var l := [[Vector2(0, -0.6), 3.7], [Vector2(-3.1, 1.8), 2.7], [Vector2(3.1, 1.8), 2.7]]
			for i in 4: l.append([Vector2.from_angle(-PI * 0.5 + (i - 1.5) * 0.72) * (11.0 + open), 2.7 + 0.8 * beat])
			for k in [2.0, 0.0]: for t in l: ci.draw_circle(c + t[0], t[1] + k, Color(Kit.INK, 0.9) if k > 0.0 else col, true, -1, true)
		"mouse":      # it clicks
			var l := PackedVector2Array([Vector2(0, 0), Vector2(0, 16.5), Vector2(3.9, 12.9), Vector2(6.6, 19.0), Vector2(9.5, 17.7), Vector2(6.8, 11.7), Vector2(12.0, 11.7)]); for i in l.size(): l[i] += c
			if open > 1.0: _lines(ci, [PI, PI * 1.25, PI * 1.5].map(func(a): var d := Vector2.from_angle(a); return [c + d * (3.0 + open), c + d * (7.0 + open)]), 1.8, col)
			ci.draw_colored_polygon(l, col); l.append(l[0]); l.append(l[1]); ci.draw_polyline(l, Kit.INK, 2.0, true)

static func blade(ci: CanvasItem, c: Vector2, d: Vector2, r0: float, r1: float, w: float, col: Color, fat := 0.7, ink := 2.0) -> void:
	## A splinter from r0 to r1 away from c, widest at `fat` of its length.
	var n := d.orthogonal(); var m := lerpf(r0, r1, fat)
	for k in [ink, 0.0] if ink > 0.0 else [0.0]:
		var q := PackedVector2Array([c + d * (r0 - k * 1.5), c + d * m + n * (w + k), c + d * (r1 + k * 1.3), c + d * m - n * (w + k)]); var a := Color(Kit.INK, 0.9 * col.a) if k > 0.0 else col
		ci.draw_primitive(q, PackedColorArray([a]), PackedVector2Array()); q.append(q[0]); ci.draw_polyline(q, a, 1.0, true)

static func _dot(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void: ci.draw_circle(c, r + 1.9, Color(Kit.INK, 0.9), true, -1, true); ci.draw_circle(c, r, col, true, -1, true)

static func _lines(ci: CanvasItem, l: Array, w: float, col: Color, edge := Color(Kit.INK, 0.9), rim := 1.8) -> void:
	## First the edge of all of them, then what is inside, so that they join where they meet.
	for q: Array in l:
		var p := PackedVector2Array(q); var n := p.size(); p[0] += (p[0] - p[1]).normalized() * rim; p[n - 1] += (p[n - 1] - p[n - 2]).normalized() * rim; ci.draw_polyline(p, edge, w + rim * 2.0, true)
	for q: Array in l: ci.draw_polyline(PackedVector2Array(q), col, w, true)
