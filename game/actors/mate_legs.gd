class_name MateLegs
extends RefCounted
## The legs of the AI teammate: from where it wants to be to what it does with its feet this very frame.
##
## The body reads the answer of step() like keys. "wish" is what WASD would say and "run" the sprint key; "jump" and "dash" are one press of
## theirs, true for a single frame. "lost" is true as long as there is no way: the body waits a moment and puts itself somewhere else, see beside().
##
## Open ground is most of the world, so the first question is always whether it can simply walk there. Only when it cannot does it look
## for a way around: A* over squares that are asked about on the fly, a slice per frame, against the very shapes the body bumps into. So
## whatever stands on the map, was put there later or has been blown up needs no list of its own, and there is nothing to bake.

const R := 0.42                # how much room it wants around it: a little more than the body needs, or it gets wedged between rocks
const THIN := 0.33             # less for the first step, though: the body sinks into a wall it leans on by a hair, and then every way would seem blocked, even the one back
const CELL := 1.5
const FINE := 0.75             # for the second try, when gaps are too narrow for the first
const WIDE := 3.0              # and when it is a long way round, along a cliff or a river
const COST_HOP := 5.0          # metres it would rather walk than jump once, or twice
const COST_LEAP := 9.0
const HOP := 3.3               # up to here one jump is enough: the body never lets go of the key, and gets 4.0 m high
const LEAP := 6.8              # and up to here two are, which get it to 7.9 m
const DROP := 45.0             # falling costs nothing in this game, so any drop is a way down
const GRADE := 1.2             # the steepest climb on foot: a bit less than the 52 degrees the body can do
const STEP := 0.35             # anything lower is no obstacle: a small hop at most, see _press()
const FLOAT := -1.12           # where somebody swimming has their feet
const SLICE := 200             # microseconds of searching per frame while there is something to do meanwhile
const HURRY := 700             # and while it stands there waiting for the answer
const MOST := 7000             # squares looked at before it makes do with the best one so far,
const STALE := 2500            # and how many without getting any closer
const PATIENCE := 7.0          # seconds it may stand or pace about without knowing the way. A slow computer searches slowly, and nobody should have to watch that
const FAR := 85.0              # further behind than this nobody catches up on foot
enum { WALK, SWIM, DOWN, HOPS, LEAPS, OVER }

var why := ""                  # what it is doing, for the debug label and the tests
var lost := false
var plans := 0                 # how many searches so far, and how many squares they looked at
var looked := 0

# ------------------------------------------------------------------ asking the physics
static var _of: World          # the shapes below belong to this world
static var _jobs := -1
static var _space: PhysicsDirectSpaceState3D
static var _body: PhysicsShapeQueryParameters3D      # somebody walking, from their shins to their hair
static var _wide: CapsuleShape3D; static var _slim: CapsuleShape3D
static var _room := {}         # size of a square -> everything that could be in the way on it
static var _ray: PhysicsRayQueryParameters3D
static var _rock: Array[RID] = []      # the ground. Its height is known without asking, and a slope is no wall

static func _look(w: World) -> void:
	## New chunks of the hidden places are ground as well.
	_space = w.get_world_3d().direct_space_state
	if _of == w and _jobs == w.realms.jobs.size(): return
	_of = w; _jobs = w.realms.jobs.size(); _rock = []
	for n in w.get_children() + w.realms.get_children(): if n is StaticBody3D and n.has_meta("ground"): _rock.append(n.get_rid())
	_wide = CapsuleShape3D.new(); _wide.radius = R; _wide.height = 1.36; _slim = CapsuleShape3D.new(); _slim.radius = THIN; _slim.height = 1.36
	_body = PhysicsShapeQueryParameters3D.new(); _body.shape = _wide; _body.collision_mask = 1 | 8; _body.exclude = _rock
	for s: float in [CELL, FINE, WIDE]:
		var b := BoxShape3D.new(); b.size = Vector3(s + 2.0 * R + 0.08, 3.2, s + 2.0 * R + 0.08)
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = b; q.collision_mask = 1 | 8; q.exclude = _rock; _room[s] = q
	_ray = PhysicsRayQueryParameters3D.new(); _ray.collision_mask = 1 | 8

static func _clear(a: Vector3, way: Vector3) -> bool:
	## Can somebody whose feet are at a be moved like this without touching anything but the ground?
	_body.transform.origin = a + Vector3(0.0, 1.03, 0.0); _body.motion = way
	return _space.cast_motion(_body)[0] >= 1.0

static func _fits(a: Vector3) -> bool:
	_body.transform.origin = a + Vector3(0.0, 1.03, 0.0); _body.motion = Vector3.ZERO
	return _space.intersect_shape(_body, 1).is_empty()

static func _firm(x: float, y: float, z: float) -> bool:
	## Room for both feet, and not only the crest of a rock.
	var n := 0
	for o: Vector2 in [Vector2(0.32, 0), Vector2(-0.32, 0), Vector2(0, 0.32), Vector2(0, -0.32)]: if not _under(x + o.x, y + 0.5, z + o.y, 1.0).is_empty(): n += 1
	return n >= 3

static func _under(x: float, y: float, z: float, down: float) -> Dictionary:
	_ray.from = Vector3(x, y, z); _ray.to = Vector3(x, y - down, z); return _space.intersect_ray(_ray)

const NONE := -1e6             # no ground here, or none that anybody should set foot on
static func _earth(r: int, x: float, z: float) -> float:
	## The bare ground of a place, or the water on it.
	var w := _of
	match r:
		0:
			var g := w._gate; var dx := x - g.x; var dz := z - g.z
			if dx * dx + dz * dz < 210.0 and dx * dx + dz * dz < (Geo.PIT + 2.0) * (Geo.PIT + 2.0): return NONE
			if x * x + z * z > 1410000.0: return NONE
			return maxf(w.ground(x, z), FLOAT)
		1: return w.realms.height(1, x, z) if w.realms.open(1, x, z) == 1 else NONE
		2:
			if w.realms.open(2, x, z) != 1: return NONE
			var h := w.realms.height(2, x, z); return h if w.realms.lid(2, x, z) - h > 2.1 or Geo.pit(x, z) < Geo.PIT else NONE
	return w.realms.height(3, x, z)

static func _steep(r: int, x: float, z: float, h: float) -> bool:
	## Too steep to stand on: the body slides down.
	if h <= FLOAT + 0.01: return false
	var a := _earth(r, x + 0.8, z) - h; var b := _earth(r, x, z + 0.8) - h
	return a * a + b * b > 0.98      # 1.24 to 1

const SHORE := 0.45            # so much higher than the lava it stays, or one step too many ends in it
static func _hot(r: int, x: float, z: float, h: float, shore := 0.0) -> bool:
	if r == 0: return h < Geo.LAVA_Y + shore and h > FLOAT + 0.01 and _of.biome(x, z) == Geo.B.LAVA
	return r == 2 and h - Geo.REALMS[2].y < Geo.LAVA_Y + shore

# ------------------------------------------------------------------ one step from here to there
var _r := 0                    # which of the places it is in, see Geo.REALMS
var _size := CELL
var _y := 0.0                  # what _edge() has found: how high the other side is, and how to get there
var _k := WALK
var _open := {}                # square -> its number in the three lists below
var _high: PackedFloat32Array; var _sort: PackedByteArray; var _toll: PackedFloat32Array      # how high it is, what it is like, and what a metre on it costs extra
enum { BARE = 1, STEEP = 2, WET = 4, VOID = 8 }
var _open_t := 0.0
var _heat: Array = []          # what burns or poisons whoever stands in it: Vector4(x, y, z, r)
var _ban := {}                 # squares where it got stuck -> how often

func _square(cx: int, cz: int) -> int:
	## Everything there is to know about a square, asked for once.
	var key := cx * 8192 + cz; var n: int = _open.get(key, -1); if n >= 0: return n
	n = _high.size(); _open[key] = n; var x := cx * _size; var z := cz * _size; var h := _earth(_r, x, z); var f := 0; var t := 0.0
	if h <= NONE: f = VOID
	else:
		var q: PhysicsShapeQueryParameters3D = _room[_size]; q.transform.origin = Vector3(x, h + 0.8, z)
		if _space.intersect_shape(q, 1).is_empty(): f = BARE
		if h <= FLOAT + 0.01: f |= WET
		elif _steep(_r, x, z, h): f |= STEEP
		if _hot(_r, x, z, h, SHORE): t = 60.0
		elif f & WET == 0: t = _brink(x, z, h)
		for v: Vector4 in _heat: if absf(v.y - h) < 2.4 and (v.x - x) * (v.x - x) + (v.z - z) * (v.z - z) < v.w * v.w: t += 6.0
	if not _ban.is_empty(): t += 10.0 * _ban.get(Vector2i(roundi(x / CELL), roundi(z / CELL)), 0)
	_high.append(h); _sort.append(f); _toll.append(t); return n

func _brink(x: float, z: float, h: float) -> float:
	## Right beside a cliff it would rather not run, least of all with lava below.
	var a := _earth(_r, x + 0.8, z) - h; var b := _earth(_r, x, z + 0.8) - h; if a * a + b * b < 0.02: return 0.0
	var low := minf(minf(_earth(_r, x + 1.7, z), _earth(_r, x - 1.7, z)), minf(_earth(_r, x, z + 1.7), _earth(_r, x, z - 1.7)))
	if low > h - 2.6 or low <= NONE: return 0.0
	return 3.0 if _r == 2 or _of.biome(x, z) == Geo.B.LAVA else 0.7

func _forget() -> void: _open.clear(); _open_t = 0.0; _high = PackedFloat32Array(); _sort = PackedByteArray(); _toll = PackedFloat32Array()
func _bare(x: float, z: float) -> bool: return _sort[_square(roundi(x / _size), roundi(z / _size))] & BARE != 0

func _open_edge(dy: float, flat: float, f: int) -> float:
	## Over bare earth. f is what the square on the other side is like.
	if f & WET: _k = SWIM; return flat * 1.5
	if dy > GRADE * flat:
		if dy > LEAP or f & STEEP: return -1.0
		_k = HOPS if dy < HOP else LEAPS; return flat + (COST_HOP if dy < HOP else COST_LEAP)
	if dy < -GRADE * flat - 0.2: _k = DOWN; return flat + 1.0 - dy * 0.15
	if f & STEEP and dy > -0.7 * flat: return -1.0      # along a wall of earth it would only slide down
	_k = WALK; return flat + maxf(dy, 0.0) * 0.6

func _edge(a: Vector3, x: float, z: float) -> float:
	## What it costs to get from a to a place about a square away, in metres on level ground. Below zero: it does not go.
	if _r == 3: return -1.0
	var h := _earth(_r, x, z); var dx := x - a.x; var dz := z - a.z; var flat := sqrt(dx * dx + dz * dz)
	var own := _earth(_r, a.x, a.z); var n := _square(roundi(x / _size), roundi(z / _size)); var cost: float
	if absf(own - a.y) < 0.6 and h > NONE and _sort[n] & BARE and _bare(a.x, a.z): _y = h; cost = _open_edge(h - a.y, flat, (WET if h <= FLOAT + 0.01 else (STEEP if _steep(_r, x, z, h) else 0)))
	else:
		cost = _climb(a, x, z, h, own, flat)
		if cost >= 0.0 and not _fits(Vector3(x, _y, z)): return -1.0      # the inside of a rock is hollow, and somebody who starts in there gets everywhere
	return cost if cost < 0.0 else cost + (_toll[n] * flat if _y < h + 1.0 else 0.0)

func _leave(me: Vector3, x: float, z: float) -> float: _body.shape = _slim; var c := _edge(me, x, z); _body.shape = _wide; return c      # from where the body is now

func _climb(a: Vector3, x: float, z: float, h: float, own: float, flat: float) -> float:
	## The same with something in the way, or on top of something: a kerb, a roof, a fence.
	const EYES := 1.9
	var y1 := NONE; var stand := true
	if h > a.y + EYES: y1 = h; stand = not _steep(_r, x, z, h)
	else:
		var u := _under(x, a.y + EYES, z, EYES + DROP)
		if u: y1 = maxf(u.position.y, h); stand = u.normal.y > 0.62
		elif h > NONE and _r != 1: y1 = h      # the water, or a chunk that is not built yet
	if y1 <= NONE: return -1.0
	var dy := y1 - a.y; var b := Vector3(x, y1, z)
	if dy <= EYES and stand:
		_y = y1
		if absf(dy) < STEP or absf(y1 - h) < 0.12 and absf(own - a.y) < 0.6 and absf(dy) <= GRADE * flat:
			if _clear(a, b - a): _k = WALK if y1 > FLOAT + 0.01 else SWIM; return flat * (1.0 if _k == WALK else 1.5) + maxf(dy, 0.0) * 0.6
		elif dy < 0.0:
			if _clear(a, Vector3(x - a.x, 0.0, z - a.z)) and _clear(Vector3(x, a.y, z), Vector3(0.0, dy, 0.0)): _k = DOWN; return flat + 1.0 - dy * 0.15
		elif _clear(a, Vector3(0.0, dy, 0.0)) and _clear(Vector3(a.x, y1, a.z), Vector3(x - a.x, 0.0, z - a.z)) and _firm(x, y1, z): _k = HOPS; return flat + COST_HOP - 1.0 + dy
	# onto it
	var top := Vector3(x, y1, z); var found := dy > EYES and dy <= LEAP and stand
	if not found:
		var t := _under(x, a.y + LEAP, z, LEAP - EYES); if t and t.normal.y > 0.62: top.y = t.position.y; found = true
	if found:
		var up := top.y - a.y
		if _clear(a, Vector3(0.0, up + 0.1, 0.0)) and _clear(Vector3(a.x, top.y + 0.1, a.z), Vector3(x - a.x, 0.0, z - a.z)) and _firm(x, top.y, z):
			_y = top.y; _k = HOPS if up < HOP else LEAPS; return flat + (COST_HOP if up < HOP else COST_LEAP) + up * 0.5
	# over it
	if dy > 0.6 or not stand: return -1.0
	const HIGH := 2.2
	if _clear(a, Vector3(0.0, HIGH, 0.0)) and _clear(a + Vector3(0.0, HIGH, 0.0), Vector3(x - a.x, 0.0, z - a.z)) and _clear(Vector3(x, a.y + HIGH, z), Vector3(0.0, dy - HIGH, 0.0)):
		_y = y1; _k = OVER; return flat + COST_HOP
	return -1.0

func _straight(a: Vector3, b: Vector3, most := 45.0) -> bool:
	## Can it walk there without a thought? A small drop is fine, a jump is not.
	var way := Vector2(b.x - a.x, b.z - a.z); var d := way.length(); if d > most: return false
	var n := maxi(ceili(d / minf(_size, CELL)), 1); var p := a
	for i in n:
		var t := float(i + 1) / n; if i == 0: _body.shape = _slim
		var c := _edge(p, a.x + way.x * t, a.z + way.y * t); _body.shape = _wide
		if c < 0.0 or _k >= HOPS or c > d / n + 3.0: return false
		p = Vector3(a.x + way.x * t, _y, a.z + way.y * t)
	return absf(p.y - b.y) < 1.7

# ------------------------------------------------------------------ looking for a way
var _pos: PackedVector3Array; var _from: PackedInt32Array; var _cost: PackedFloat32Array; var _how: PackedByteArray; var _shut: PackedByteArray
var _at := {}                  # square and storey -> its number in the lists above
var _col := {}                 # square -> the first one that was found there
var _bins: Array = []          # what is still to be looked at, by what the way through it would cost
var _low := 0; var _base := 0.0
var _goal := Vector3.ZERO; var _best := 0; var _best_d := 0.0
var _spare := []               # how far the first search got: [way, kind, how much is missing]
var _busy := false; var _seen := 0; var _fresh := 0; var _start := Vector3.ZERO; var _begun := 0.0; var _draft := false; var _wait := false      # where and when the search began, whether _way is only the best it had after a while, and whether to stay there until it is through
var _tries := 0
const STEP_X: Array[int] = [1, -1, 0, 0, 1, -1, 1, -1, 0]      # the squares around one, the slanting ones last. And itself, for where it all begins
const STEP_Z: Array[int] = [0, 0, 1, -1, 1, 1, -1, -1, 0]
const STEPS: Array[int] = [8192, -8192, 1, -1, 8193, -8191, 8191, -8193, 0]
const PULL := 1.12             # a little greedy: it finds a good way much sooner than the best one

func _guess(p: Vector3) -> float:
	var x := absf(p.x - _goal.x); var z := absf(p.z - _goal.z)
	return (maxf(x, z) + 0.414 * minf(x, z) + maxf(absf(p.y - _goal.y) - 1.0, 0.0) * 0.5) * PULL

func _search(from: Vector3, to: Vector3, again := false) -> void:
	## again: the same question with squares of another size.
	if not again: _begun = _t; _draft = false; _spare = []
	_pos = PackedVector3Array([from]); _from = PackedInt32Array([-1]); _cost = PackedFloat32Array([0.0]); _how = PackedByteArray([WALK]); _shut = PackedByteArray([0])
	_goal = to; _at.clear(); _col.clear(); _bins = []; _forget(); _start = from; _low = 0; _base = _guess(from); _best = 0; _best_d = _base; _seen = 0; _fresh = 0
	_put(0, 0.0); _busy = true; plans += 1

func _put(i: int, f: float) -> void:
	var k := maxi(int((f - _base) * 2.0), 0)
	while _bins.size() <= k: _bins.append(PackedInt32Array())
	_bins[k].append(i); _low = mini(_low, k)

func _work(slice: int) -> void:
	## Goes on for a moment. When it is through, the way is in _way.
	var end := Time.get_ticks_usec() + slice
	while true:
		while _low < _bins.size() and _bins[_low].is_empty(): _low += 1
		if _low >= _bins.size() or _seen >= MOST or _seen - _fresh > (MOST if _tries > 0 and _size == WIDE else STALE): _done(_best, false); return
		var bin: PackedInt32Array = _bins[_low]; var i := bin[-1]; bin.resize(bin.size() - 1); _bins[_low] = bin
		if _shut[i]: continue
		_shut[i] = 1; _seen += 1; looked += 1
		var p := _pos[i]; var g := _cost[i]
		if absf(p.x - _goal.x) <= _size and absf(p.z - _goal.z) <= _size and absf(p.y - _goal.y) < 1.8: _done(i, true); return
		var cx := roundi(p.x / _size); var cz := roundi(p.z / _size)
		var own := -1 if i == 0 else _square(cx, cz); var bare := own >= 0 and _sort[own] & BARE != 0 and absf(_high[own] - p.y) < 0.6; var c0 := cx * 8192 + cz; var py := p.y
		for s in 9 if i == 0 else 8:
			var c := c0 + STEPS[s]; var o: int = _col.get(c, -1)
			if o >= 0 and _shut[o] and absf(_pos[o].y - py) < 2.6: continue
			var x := cx + STEP_X[s]; var z := cz + STEP_Z[s]; var m: int = _open.get(c, -1); if m < 0: m = _square(x, z)
			var w := -1.0; var f := _sort[m]
			if bare and f & BARE:
				_y = _high[m]; var l := _size if s < 4 else _size * 1.4142; var dy := _y - py
				if f == BARE and absf(dy) < 0.5 * l and _size < 2.0: _k = WALK; w = l + (dy * 0.6 if dy > 0.0 else 0.0) + _toll[m] * l      # nearly all of them
				elif _size > 2.0 and f & WET == 0 and dy > -2.0:
					# there may be a step halfway
					var half := _earth(_r, (p.x + x * _size) * 0.5, (p.z + z * _size) * 0.5); var rise := maxf(half - py, _y - half)
					w = _open_edge(rise if rise > GRADE * 0.5 * l else dy, l * (0.5 if rise > GRADE * 0.5 * l else 1.0), f)
					if w > 0.0: w += _toll[m] * l
				else:
					w = _open_edge(dy, l, f)
					if w > 0.0: w += _toll[m] * l
			elif f & VOID and bare: continue
			else: _body.shape = _wide if i > 0 else _slim; w = _edge(p, x * _size, z * _size); _body.shape = _wide
			if w < 0.0: continue
			var cost := g + w; var n := o
			if o < 0 or absf(_pos[o].y - _y) > 0.5: n = _at.get(c * 64 + roundi(_y * 0.4), -1)
			if n >= 0 and (_shut[n] or _cost[n] <= cost): continue
			var q := Vector3(x * _size, _y, z * _size)
			if n < 0:
				n = _pos.size(); _at[c * 64 + roundi(_y * 0.4)] = n; if o < 0: _col[c] = n
				_pos.append(q); _from.append(i); _cost.append(cost); _how.append(_k); _shut.append(0)
			else: _pos[n] = q; _from[n] = i; _cost[n] = cost; _how[n] = _k
			var ex := absf(q.x - _goal.x); var ez := absf(q.z - _goal.z); var up := absf(_y - _goal.y) - 1.0      # _guess(), without the call
			var e := ((ex + 0.414 * ez if ex > ez else ez + 0.414 * ex) + (up * 0.5 if up > 0.0 else 0.0)) * PULL
			if e < _best_d - 0.3: _best_d = e; _best = n; _fresh = _seen
			_put(n, cost + e)
		if Time.get_ticks_usec() > end: return

func _sketch() -> void:
	## It takes a while: off towards the best place so far, as long as it is on foot and it could come back.
	var way := PackedVector3Array(); var i := _best; while i > 0: way.append(_pos[i]); i = _from[i]
	way.reverse(); var kind := PackedByteArray(); i = _best; while i > 0: kind.append(_how[i]); i = _from[i]
	kind.reverse(); var n := 0; while n < way.size() and kind[n] == WALK and (n == 0 or way[n - 1].y - way[n].y < 1.4) and not _burns(way[n]): n += 1
	if n < 4: return
	_way = way.slice(0, n); _kind = kind.slice(0, n); _i = 0; _draft = true; _whole = true; _rest = INF

var _way: PackedVector3Array; var _kind: PackedByteArray      # the way it found, and how to get to each point of it
var _i := 0                    # where on it we are going
var _whole := false            # it leads all the way
var _end := Vector3.INF        # what it was meant to lead to
func _done(i: int, whole: bool) -> void:
	if not whole and _size == CELL and _low >= _bins.size() and _seen < 900: _size = FINE; _search(_start, _goal, true); return      # walled in, as it seems: once more with a finer comb
	_busy = false; var way := PackedVector3Array(); var kind := PackedByteArray()
	if whole: way.append(Vector3(_goal.x, _pos[i].y, _goal.z)); kind.append(WALK)
	while i > 0: way.append(_pos[i]); kind.append(_how[i]); i = _from[i]
	way.reverse(); kind.reverse()
	if not whole and _size == CELL: var d := _best_d; _size = WIDE; _search(_start, _goal, true); _spare = [way, kind, d]; return
	if not whole and _spare and _best_d > _spare[2] - 6.0: way = _spare[0]; kind = _spare[1]
	# never into lava, whoever may be standing there: it waits on the shore
	var shore := SHORE if _lava(_goal) else 0.0
	if not _lava(_start): for n in way.size(): if _lava(way[n], shore):
		while n > 0 and _steep(_r, way[n - 1].x, way[n - 1].z, way[n - 1].y): n -= 1      # nor stop on a bank it would slide down
		way.resize(n); kind.resize(n); whole = false; break
	_spare = []; if _size != CELL: _size = CELL; _forget()
	# it has walked on meanwhile: where does it get onto this way from here?
	var k := 0
	if _last.distance_to(_start) > 0.9:
		var near := 0; var best := INF; for n in mini(way.size(), 40): var d := way[n].distance_to(_last); if d < best: best = d; near = n
		k = -1
		for n: int in [near + 3, near + 1, near, near - 1, near - 3, 0]: if n >= 0 and n < way.size() and way[n].distance_to(_last) < 20.0 and _straight(_last, way[n]): k = n; break
		if k < 0 and _draft and _i < _way.size():      # back the way it came
			k = 0; for n in _i: way.insert(0, _way[n]); kind.insert(0, WALK)
		if k < 0: _wait = true; _plan_t = 0.0; _ask = 0.0; return      # nowhere. Once more, and this time it stays put
	if way.is_empty(): _tries += 1; _plan_t = 0.4      # not one step from here
	_draft = false; _wait = false; _shots = 0; _vain = 0.0; _whole = whole; _end = _goal; _way = way; _kind = kind; _i = k; _rest = INF

# ------------------------------------------------------------------ the feet
var _t := 0.0
var _ask := 0.0                # until it asks again whether it can go straight
var _free_way := false
var _last := Vector3.INF       # where the body was in the last frame
var _pressed := false; var _press_t := 0.0; var _jumps := 0; var _air := 0.0
var _slow := 0.0; var _mark := Vector3.INF      # how long it has been in one spot, and where
var _vain := 0.0; var _rest := INF; var _snag := 0      # how long it has not come any closer to the next point, how far that is, and how often it had to free itself
var _slip := 0.0; var _slip_to := Vector3.ZERO; var _off := Vector3.ZERO; var _shots := 0      # where it left the ground, and how often it has tried this jump
var _near_d := INF; var _near_t := 0.0      # the closest it has been to the goal, and for how long it has not got closer
var _idle := 0.0; var _apart := 0.0; var _left := 0.0; var _scald := 0.0; var _chase := 0.0; var _trek := Vector3.INF; var _trek_t := 0.0
var _goal_was := Vector3.INF; var _there := false
var _dash_cd := 0.0; var _plan_t := 0.0
var _side := Vector3.ZERO; var _side_t := 0.0

func reset() -> void:
	## Somebody has put the body somewhere else.
	lost = false; _busy = false; _way = PackedVector3Array(); _end = Vector3.INF; _i = 0; _ask = 0.0; _free_way = false; _snag = 0; _slow = 0.0; _vain = 0.0; _mark = Vector3.INF; _rest = INF; _slip = 0.0; _wait = false; _near_d = INF; _near_t = 0.0; _idle = 0.0; _apart = 0.0; _left = 0.0; _scald = 0.0; _chase = 0.0; _there = false; _tries = 0; _size = CELL; _ban.clear(); _forget()

func step(m: Mate, go: Vector3, near: float, run: bool, dt: float) -> Dictionary:
	var w := World.I; var me := m.global_position; _t += dt; _look(w)
	if _last != Vector3.INF and me.distance_to(_last) > 6.0: reset()
	_last = me; _r = Geo.where(me); _open_t += dt; if _open_t > 1.5 and not _busy: _forget()
	_dash_cd -= dt; _side_t -= dt; _ask -= dt; _plan_t -= dt
	var on := m.is_on_floor() or m.swim; _air = 0.0 if on else _air + dt; if on and _press_t <= 0.0: _jumps = 0
	var out := {"wish": Vector3.ZERO, "jump": false, "dash": false, "run": false, "lost": false}
	if _t <= dt or fmod(_t, 0.25) < dt: _feel_heat(me)
	if go == Vector3.INF: why = "stay"; _there = true; _stand(m, me, out); _hold(out, dt); return out
	if _r == 3 or Geo.where(go) == 3: _swim(me, go, near, run, out)
	else: _walk(m, me, go, near, run, on, out, dt)
	_give_up(m, me, go, near, out, dt)
	_hold(out, dt)
	return out

func _walk(m: Mate, me: Vector3, go: Vector3, near: float, run: bool, on: bool, out: Dictionary, dt: float) -> void:
	var goal := _seat(go); var to := goal - me; var d := Vector2(to.x, to.z).length()
	if _goal_was == Vector3.INF or goal.distance_to(_goal_was) > 3.0: _goal_was = goal; _near_d = INF; _near_t = 0.0; _tries = 0
	# a little slack, or it would shuffle after every step of whoever it follows
	if d <= near + (0.8 if _there else 0.0) and absf(to.y) < 2.6: _there = true; _tries = 0; _idle = 0.0; _snag = 0; _slow = 0.0; _near_t = 0.0; _busy = false; why = "there"; _stand(m, me, out); return
	_there = false
	if d < 12.0 and on and _lava(goal) and not _burns(me): _busy = false; _way = PackedVector3Array(); _end = Vector3.INF; _idle = 0.0; _slow = 0.0; why = "waits on the shore"; _stand(m, me, out); return
	if _ask <= 0.0 and (on or _air > 0.6):
		_ask = 0.2 + minf(d, 40.0) * 0.004
		_free_way = _straight(me, goal)
		if _free_way: _busy = false; _way = PackedVector3Array(); _end = Vector3.INF; _tries = 0
		else:
			var off := _end.distance_to(goal) if _end != Vector3.INF else INF
			if not _busy and on and _plan_t <= 0.0 and (_way.is_empty() or off > 2.0 + d * 0.12 or _i >= _way.size()): _plan_t = 0.3; _size = CELL if _tries < 1 or d < 12.0 else WIDE; _search(me, goal)
	if _busy: _work(HURRY if _way.size() <= _i or _wait or _draft else SLICE)
	if _busy and not _draft and _way.size() <= _i and _t - _begun > 0.35 and me.distance_to(_start) < 1.5: _sketch()
	var aim := goal; var kind := WALK; var last := d
	if not _free_way:
		if _way.size() > _i: aim = _follow(me, on); kind = _kind[_i]; last = me.distance_to(aim) + _way[-1].distance_to(aim)
		elif _wait or not on: aim = me
		else: aim = me + _grope(me, to) * 3.0
	if on and (aim == me and _burns(me) or _lava(me) and _lava(goal)): _flee(me, out); return      # not here
	_idle = _idle + dt if on and not _free_way and _way.size() <= _i else maxf(_idle - dt * 0.5, 0.0)
	why = "straight" if _free_way else ("path %d/%d %s" % [_i, _way.size(), "" if _whole else "(as far as it goes)"] if _way.size() > _i else "groping")
	_drive(m, me, aim, kind, on, out, dt)
	out.run = (run or d > near + 12.0) and kind < HOPS and last > 3.0 and _slip <= 0.0
	_manners(m, me, out)
	# out of reach of the others and with a free way ahead: catch up. One dash always stays for dodging
	# Nobody runs faster than somebody at full speed, so behind one of those it is the only way to close up
	if d > near + (2.5 if m.flow > 0.9 else 7.0) and _free_way and on and _dash_cd <= 0.0 and m.dashes >= 2.0: out.dash = true; _dash_cd = 1.2

func _seat(go: Vector3) -> Vector3:
	## The spot on the ground that was meant: whoever it follows may be in the air, and a place beside them inside a wall.
	var h := _earth(_r, go.x, go.z); var g := go
	var u := _under(go.x, go.y + 0.6, go.z, 60.0)
	if u: g.y = maxf(u.position.y, h)
	elif h > NONE: g.y = h
	return g

func _follow(me: Vector3, on: bool) -> Vector3:
	## The next point of the way. Corners are cut wherever it is safe.
	while _i < _way.size() - 1:
		var p := _way[_i]; var flat := Vector2(p.x - me.x, p.z - me.z).length(); var tight := _kind[_i + 1] >= HOPS or _kind[_i] >= HOPS
		if flat > (0.45 if tight else 0.8) or absf(p.y - me.y) > 1.3 or tight and not on: break
		_i += 1; _rest = INF; _vain = 0.0; _shots = 0
	if on and _ask > 0.0 and fmod(_t, 0.133) < 0.017 and _kind[_i] < HOPS:
		var k := _i
		while k < _way.size() - 1 and k < _i + 8 and _kind[k + 1] < HOPS: k += 1
		while k > _i:
			if _straight(me, _way[k], 16.0): _i = k; _rest = INF; _vain = 0.0; break
			k = _i + (k - _i) / 2
	return _way[_i]

func _grope(me: Vector3, to: Vector3) -> Vector3:
	## Until it knows the way: roughly there, along whatever is in between.
	## Never far, and never down a drop or into the water: the answer has to be of use from where it is by then.
	if _side_t > 0.0: return _side
	var d := Vector3(to.x, 0.0, to.z).normalized(); _side_t = 0.12; _side = Vector3.ZERO
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var q := d.rotated(Vector3.UP, a); var p := me + q * 2.0
		if p.distance_to(_start) > 6.0 or _leave(me, p.x, p.z) < 0.0 or _k != WALK or absf(_y - me.y) > 1.5: continue
		var n := _square(roundi(p.x / _size), roundi(p.z / _size)); if _sort[n] & STEEP == 0 and _toll[n] < 3.0: _side = q; break
	return _side

func _drive(m: Mate, me: Vector3, aim: Vector3, kind: int, on: bool, out: Dictionary, dt: float) -> void:
	if _slip > 0.0: _slip -= dt; out.wish = _slip_to; return
	var v := Vector3(m.velocity.x, 0.0, m.velocity.z); var rise := aim.y - me.y; var tall := kind == LEAPS or kind == HOPS and aim.y - _off.y > 1.6
	var to := Vector3(aim.x - me.x, 0.0, aim.z - me.z); var d := to.length(); var ahead := to / d if d > 0.05 else Vector3.ZERO
	# Not getting anywhere? How far the goal is says nothing about that: whoever it follows runs as fast as it does, and in a fight it is somewhere
	# else every few moments. So what counts is whether the body moves at all, and on a way, whether it comes closer to the next point, which stands still.
	if Vector2(me.x - _mark.x, me.z - _mark.z).length() > 0.6: _mark = me; _slow = 0.0
	elif aim != me: _slow += dt
	if _way.size() > _i and not _free_way:
		var rest := d + maxf(rise, 0.0)
		if rest < _rest - 0.4: _rest = rest; _vain = 0.0
		else: _vain += dt
	else: _vain = 0.0
	var most := 2.2 if kind >= HOPS or not on else 0.5
	if _slow > most or _vain > maxf(most, 1.0): _rest = INF; _vain = 0.0; _unstick(me, ahead, aim); return
	if on: out.wish = ahead
	# up first and across afterwards: that is what _climb() has looked at. Pressed against the rock it would slide off to the side
	elif tall and _jumps > 0 and rise > -0.05: out.wish = _brake(Vector3(_off.x - me.x, 0.0, _off.z - me.z), v)
	elif kind >= HOPS or d < 2.5: out.wish = _brake(to, v)
	else: out.wish = ahead
	if on:
		_off = me
		if kind <= DOWN and rise > 2.0 + d * 1.3 and _way.size() > _i and not _free_way and _slip <= 0.0: _way = PackedVector3Array(); _end = Vector3.INF; _plan_t = 0.0; _ask = 0.0; out.wish = Vector3.ZERO; return      # it has fallen off: from here there is another way
		# round a corner on a ledge, not over it
		if kind == WALK and rise > -1.5 and v.length() > 6.0:
			var h := _earth(_r, me.x + v.x * 0.3, me.z + v.z * 0.3); if h < me.y - 2.6 and h < aim.y - 2.0 and me.y < _earth(_r, me.x, me.z) + 0.6: out.wish *= 0.5
		if kind >= HOPS and (rise > STEP or kind == OVER):
			# only from where the jump was worked out for. Next to it there may be a rock overhead, or nothing to land on
			var src := _way[_i - 1] if _i > 0 else _start; var back := Vector3(src.x - me.x, 0.0, src.z - me.z); var b := back.length()
			if absf(src.y - me.y) > 1.5 or b > 6.0 or _shots >= 3: _shots = 0; _rest = INF; _unstick(me, ahead, aim); return
			if b > (0.6 if rise > 1.6 else 1.1): out.wish = back / b * clampf(b * 0.5, 0.35, 1.0)
			elif rise > 1.6 and v.length() > 4.0: out.wish = -v / v.length() * 0.5
			elif _press_t <= 0.0: _press(0.3); _off = src; _shots += 1
		elif m.is_on_wall() and m.get_wall_normal().dot(out.wish) < -0.45 and v.length() < 3.0: _press(0.12)      # a kerb, a step, the edge of a pavement
	elif _jumps == 1 and m.velocity.y < 1.5 and _press_t <= 0.0 and (rise > 0.15 and (kind >= HOPS or m.is_on_wall()) or kind == OVER and m.is_on_wall()): _press(0.3)

static func _brake(to: Vector3, v: Vector3) -> Vector3:
	## In the air it has to come to a stop by itself.
	var w := (to * 6.0 - v).limit_length(8.0) / 8.0; return w if w.length() > 0.12 else to.normalized() * 0.12

func _unstick(me: Vector3, d: Vector3, aim: Vector3) -> void:
	## First a hop, then a step aside, then another way.
	_slow = 0.0; _snag += 1; _ask = minf(_ask, 0.05)
	if _snag >= 3: _body.shape = _slim; if not _fits(me): _snag = 99
	_body.shape = _wide      # inside a rock: nobody gets out of there on foot
	if _snag % 3 == 1: _press(0.3); return
	var c := Vector2i(roundi(aim.x / CELL), roundi(aim.z / CELL)); _ban[c] = _ban.get(c, 0) + 1
	var s := 1.0 if _snag % 2 else -1.0; _slip = 0.35
	_slip_to = d.rotated(Vector3.UP, s * (1.3 if _snag < 6 else 2.4)); _press(0.3)
	_way = PackedVector3Array(); _end = Vector3.INF; _busy = false; _free_way = false; _plan_t = 0.0; _ask = 0.36

func _press(t: float) -> void:
	## Not again before t seconds are over: until then the last one is still at work.
	if _press_t > 0.0: return
	_press_t = t; _pressed = true; _jumps += 1

func _hold(out: Dictionary, dt: float) -> void:
	out.jump = _pressed; _pressed = false; _press_t -= dt

# ------------------------------------------------------------------ under water
func _swim(me: Vector3, go: Vector3, near: float, run: bool, out: Dictionary) -> void:
	## Down there every direction is open, so it goes where the goal is and bends around what is in between. "wish" has a y here: down at the
	## surface asks the body to dive, up lets it come back.
	var to := go - me; var d := to.length(); why = "dive"; if _goal_was.distance_to(go) > 3.0: _goal_was = go; _near_d = INF; _near_t = 0.0
	if d <= near: _there = true; _near_t = 0.0; return
	_there = false; var dir := to / d; out.run = run or d > near + 12.0
	if _side_t > 0.0: out.wish = _side; return
	_side_t = 0.15; var reach := minf(d, 5.0); var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT; var up := side.cross(dir)
	for a: float in [0.0, 0.5, 0.95, 1.4]:
		for q: Vector3 in ([dir] if a == 0.0 else [dir * cos(a) + up * sin(a), dir * cos(a) + side * sin(a), dir * cos(a) - side * sin(a), dir * cos(a) - up * sin(a)]):
			var p := me + q * reach; if p.y < _of.height(p.x, p.z, me.y) + 0.8 and go.y + 0.5 > p.y or not _clear(me - Vector3.UP * 0.1, q * reach): continue
			_side = q; out.wish = q; return
	_side = Vector3.UP; out.wish = _side

# ------------------------------------------------------------------ standing about
func _feel_heat(me: Vector3) -> void:
	var was := _heat.size(); _heat = []
	if Combat.I: for z in Combat.I.zones: if z.c.get("team", 0) == 1 and z.kind in ["fire", "tox", "ice", "wet", "oil"] and z.pos.distance_to(me) < 60.0: _heat.append(Vector4(z.pos.x, z.pos.y, z.pos.z, z.r + 0.7))
	if _heat.size() <= was: return
	# something new burns: is it on the way?
	if not _busy: _forget()
	_ask = 0.0; for i in range(_i, mini(_i + 30, _way.size())): if _burns(_way[i]): _end = Vector3.INF; _plan_t = 0.0; break

func _lava(p: Vector3, shore := 0.0) -> bool: var h := _earth(_r, p.x, p.z); return p.y < h + 1.0 and _hot(_r, p.x, p.z, h, shore)
func _burns(p: Vector3) -> bool:
	if _lava(p): return true
	for q: Vector4 in _heat: if absf(q.y - p.y) < 2.4 and Vector2(q.x - p.x, q.z - p.z).length() < q.w: return true
	return false

func _stand(m: Mate, me: Vector3, out: Dictionary) -> void:
	## Nowhere to go, but not in the fire, and not in anybody's way.
	if (not _heat.is_empty() or _r in [0, 2]) and _burns(me): _flee(me, out); return
	_manners(m, me, out)

var _exit := Vector3.ZERO; var _exit_t := 0.0
func _flee(me: Vector3, out: Dictionary) -> void:
	## The nearest place where nothing burns.
	if _t >= _exit_t:
		_exit_t = _t + 0.3; _exit = Vector3.ZERO
		for r: float in [1.5, 3.0, 4.5, 7.0, 11.0, 16.0]:
			for k in 8:
				var q := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 8.0); var p := me + q * r; p.y = _earth(_r, p.x, p.z)
				if p.y > NONE and not _burns(p) and _leave(me, me.x + q.x * 1.5, me.z + q.z * 1.5) >= 0.0: _exit = q; break
			if _exit != Vector3.ZERO: break
		if _exit == Vector3.ZERO:      # a steep bank all around: up it as well as it can, where it is not far
			for r: float in [2.0, 4.0, 6.0, 9.0, 13.0]:
				for k in 12:
					var q := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 12.0); var p := me + q * r; p.y = _earth(_r, p.x, p.z)
					if p.y > NONE and p.y < me.y + LEAP and not _burns(p): _exit = q; _press(0.3); break
				if _exit != Vector3.ZERO: break
	out.wish = _exit; why = "out of the fire"

const SHY := 1.7               # closer than this feels like being pushed
func _manners(m: Mate, me: Vector3, out: Dictionary) -> void:
	## Out of the way of people, and out of the line they aim along. Nobody is ever pushed: it is always the mate that gives way.
	var push := Vector3.ZERO; var face := Vector3.ZERO
	for p: Node3D in _people(m):
		if bool(p.get("down")): continue
		var o := me - p.global_position; if absf(o.y) > 2.5: continue
		o.y = 0.0; var d := o.length(); if d > 18.0: continue
		if d < SHY: push += (o / d if d > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, m.get_instance_id() % 7)) * (1.0 - d / SHY) * 1.4
		var v := Vector3(p.velocity.x, 0.0, p.velocity.z); var s := v.length()
		if s > 2.0: push += _aside(o, v / s, 2.5 + s * 0.35, 1.1) * (1.0 if m.velocity.dot(v / s) < s * 0.8 else 0.0)
		var yaw = p.get("yaw"); if yaw == null: continue
		face = Vector3(-sin(yaw), 0.0, -cos(yaw)); push += _aside(o, face, 16.0, 0.95) * 0.9
	if push.length() < 0.1: return
	var moving: bool = out.wish.length() > 0.2; var q := push.limit_length(1.0)
	if moving: out.wish = (out.wish + q * 0.55).limit_length(1.0); return
	if _side_t <= 0.0:
		# where there is no room on this side, on the other one, and in a narrow passage past them
		_side_t = 0.2; _side = Vector3.ZERO
		for u: Vector3 in [q, -q, q.rotated(Vector3.UP, PI * 0.5), q.rotated(Vector3.UP, -PI * 0.5)]:
			var n := u.normalized(); if _leave(me, me.x + n.x * 1.3, me.z + n.z * 1.3) >= 0.0 and _k == WALK and not _burns(me + n * 1.3): _side = u; break
	out.wish = _side if _side.length() > 0.35 or _side == Vector3.ZERO else _side.normalized() * 0.35

static func _aside(o: Vector3, d: Vector3, far: float, wide: float) -> Vector3:
	## Away from the line d, for somebody at o seen from where it begins.
	var along := o.dot(d); if along < 0.4 or along > far: return Vector3.ZERO
	var off := o - d * along; var l := off.length(); if l >= wide: return Vector3.ZERO
	return (off / l if l > 0.03 else d.cross(Vector3.UP)) * (1.0 - l / wide)

static func _people(m: Mate) -> Array:
	if Game.playing: return Game.players()
	var l = m.leader; return [l] if is_instance_valid(l) else []

# ------------------------------------------------------------------ when it is no use
func _give_up(m: Mate, me: Vector3, go: Vector3, near: float, out: Dictionary, dt: float) -> void:
	## Another place, too far behind, or no way there: the body has to be put beside its leader.
	var l = m.leader; var pal: Vector3 = l.global_position if is_instance_valid(l) else go
	var gap := pal - me; var flat := Vector2(gap.x, gap.z).length()
	_apart = _apart + dt if Geo.where(pal) != _r and not (_r + Geo.where(pal) == 3 and absf(gap.y) < 25.0) else 0.0
	_left = _left + dt * (3.0 if flat > FAR * 1.6 else 1.0) if flat > FAR and is_instance_valid(l) else 0.0
	var d := me.distance_to(go)
	if d < _near_d - 1.0: _near_d = d; _near_t = 0.0; _snag = 0; _ban.clear()
	elif not _there: _near_t += dt
	# at the end of a way that does not lead there: once more with a finer comb, then it is no use
	if not _there and not _busy and not _whole and not _free_way and not _way.is_empty() and _i >= _way.size() - 1 and me.distance_to(_way[-1]) < 1.2:
		_way = PackedVector3Array(); _end = Vector3.INF; _tries += 1; _plan_t = 0.4; _ask = 0.0
	if _r != 3 and _lava(Vector3(go.x, minf(go.y, _earth(_r, go.x, go.z)), go.z)): _tries = 0; _near_t = 0.0      # nobody goes there
	var close := is_instance_valid(l) and flat < 7.0 and absf(gap.y) < 3.0      # beside them already: moving it there would change nothing
	# going to and fro without ever getting to them. Somebody who sprints ahead stays as far ahead, and that is no reason: then it covers ground as well
	_trek_t += dt; if _trek_t > 4.0: _trek_t = 0.0; _chase = 0.0 if Vector2(me.x - _trek.x, me.z - _trek.z).length() > 24.0 else _chase; _trek = me
	if not is_instance_valid(l) or flat <= near + 9.0 or go.distance_to(pal) > 12.0: _chase = maxf(_chase - dt * 3.0, 0.0)
	elif not _free_way: _chase += dt
	var no := ""
	_scald = _scald + dt if m.is_on_floor() and _lava(me) else maxf(_scald - dt * 0.5, 0.0)
	if _apart > 1.2: no = "another place"
	elif _scald > 2.0: no = "standing in lava"      # and dead before it has found a way out
	elif _left > 2.5 or _chase > 20.0: no = "left behind"
	elif close and _scald < 2.0: no = ""
	elif _tries >= 2 or _idle > PATIENCE: no = "no way there"
	elif _snag >= 9: no = "stuck"
	elif _near_t > 14.0 + d * 0.25: no = "getting nowhere"
	# it was put there a moment ago and they have not moved: once more would not bring it any closer
	if no in ["no way there", "getting nowhere"] and is_instance_valid(l) and flat < 30.0 and pal.distance_to(_put_by.get(l.get_instance_id(), Vector3.INF)) < 4.0: no = ""; why = "as close as it gets"
	lost = no != ""; out.lost = lost; if lost: why = "lost: " + no

static var _put_by := {}       # leader -> where they were when something was put beside them
static func beside(leader: Node3D, rng: RandomNumberGenerator) -> Vector3:
	## A safe place to turn up at: on firm ground they could walk to, clear of walls and monsters, and if possible where they are not looking.
	var w := World.I; _look(w); var at := leader.global_position; var r := Geo.where(at); var yaw: float = leader.get("yaw") if leader.get("yaw") != null else (leader.get("ty") if leader.get("ty") != null else 0.0)
	if r == 1: at = w.realms.ashore(at)
	var wet := bool(leader.get("swim")) or at.y < -0.4; var deep := r == 3; var back := Vector3(sin(yaw), 0.0, cos(yaw))
	if not deep: var u := _under(at.x, at.y + 0.6, at.z, 80.0); if u: at.y = u.position.y      # they may be flying
	var best := Vector3.INF; var score := -INF
	for k in 110:
		if k in [44, 66] and best != Vector3.INF: break
		var d := rng.randf_range(5.8, 7.6) if k < 16 else (rng.randf_range(3.5, 8.0) if k < 32 else (rng.randf_range(1.8, 4.0) if k < 44 else (rng.randf_range(4.0, 24.0) if k < 66 else rng.randf_range(20.0, 70.0))))      # far away only when they stand in lava, or on a post
		var a := rng.randf_range(-0.6, 0.6) if k < 12 else rng.randf_range(-PI, PI) * (0.7 if k < 32 else 1.0)
		var f := back.rotated(Vector3.UP, a); var p := at + f * d
		if deep:
			if p.y < w.realms.height(3, p.x, p.z) + 1.0: continue
		else:
			if Geo.where(p) != r: continue
			var h := _earth(r, p.x, p.z); if h <= NONE: continue
			var u := _under(p.x, at.y + 2.6, p.z, 7.0); if u: h = maxf(h, u.position.y) if h < at.y + 2.6 else h; if u.normal.y < 0.7: continue
			if absf(h - at.y) > (3.0 if k < 44 else (9.0 if k < 66 else 25.0)) or not wet and h < -0.55 or _hot(r, p.x, p.z, _earth(r, p.x, p.z), SHORE) or h < _earth(r, p.x, p.z) + 0.3 and _steep(r, p.x, p.z, h): continue
			p.y = h + 0.05
		if not _fits(p) or not deep and p.y < _earth(r, p.x, p.z) + 0.3 and w.solid(p.x, p.z, p.y): continue      # big rocks are hollow, and nothing touches you in there
		var eye := at + Vector3.UP * 1.3; _ray.from = eye; _ray.to = p + Vector3.UP * 1.3; if k < 44 and not _space.intersect_ray(_ray).is_empty(): continue
		var s := 0.0
		if Enemies.I: for e in Enemies.I.list: var q: float = e.global_position.distance_to(p) - e.rad; if q < 6.0: s -= 3.0 if q < 2.5 else 1.0
		if Combat.I: for z in Combat.I.zones: if z.c.get("team", 0) == 1 and z.pos.distance_to(p) < z.r + 1.0: s -= 3.0
		for o: Node3D in (Game.players() if Game.playing else [leader]):
			var q := o.global_position.distance_to(p); if q < 2.0: s -= 4.0
			if _sees(o, p): s -= 2.0 if o == leader else 0.7
		s -= absf(p.y - at.y) * 0.2
		if s > score: score = s; best = p
		if s > -0.7: break
	if _put_by.size() > 20: _put_by.clear()
	_put_by[leader.get_instance_id()] = leader.global_position
	return best if best != Vector3.INF else at + Vector3.UP * 0.05      # right where they are is safe as well, and nobody bumps into anybody

static func _sees(o: Node3D, p: Vector3) -> bool:
	## Whether it would pop up in their picture. The camera is behind them, so a bit behind their back is not enough.
	var c = o.get("cam")
	if c is Camera3D: return c.is_position_in_frustum(p + Vector3.UP) if c.is_inside_tree() else false
	var yaw = o.get("yaw"); if yaw == null: yaw = o.get("ty")
	if yaw == null: return false
	var f := Vector3(-sin(yaw), 0.0, -cos(yaw)); var q := p - (o.global_position - f * 5.4); q.y = 0.0
	return q.length() > 0.1 and q.normalized().dot(f) > 0.5
