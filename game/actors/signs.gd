class_name Signs
## The signature of every kind of monster: one attack that nobody else has, with shots that look like nobody else's. You should know who is firing before
## you see them. It is on top of what they carry (EnemyDB.E), they learn it in the second region, and the deeper they live the denser it is (Tricks.dense).
## Host only, at the end of the wind-up. The shots themselves are a volley for the Barrage.

const P := Barrage.PEARL; const L := Barrage.PETAL; const G := Barrage.PAGE; const S := Barrage.STAR; const O := Barrage.SUN; const T := Barrage.TIRE; const D := Barrage.DART
const X := Barrage.PIXEL; const C := Barrage.CROSS; const H := Barrage.HEART; const M := Barrage.MOON; const F := Barrage.FLAME; const U := Barrage.HOUSE
## What they fire: its look, its two colours (Barrage.TINT) and its size.
const INK := {
	"thug": [D, 3, 0, 0.6], "rat": [D, 11, 2, 0.5], "roomba": [P, 11, 3, 0.6], "suit": [G, 2, 11, 0.55], "riot": [X, 9, 11, 0.7], "drone": [U, 12, 1, 0.6], "wolf": [M, 13, 8, 0.6], "wasp": [D, 1, 15, 0.5],
	"treant": [L, 12, 8, 0.65], "yeti": [O, 10, 5, 0.5], "wisp": [T, 5, 10, 0.55], "skier": [D, 9, 2, 0.6], "raider": [X, 3, 1, 0.6], "scorp": [D, 15, 12, 0.6], "slime": [F, 8, 15, 0.7], "hazmat": [P, 15, 8, 0.5],
	"spore": [O, 15, 4, 0.45], "crab": [M, 0, 2, 0.7], "gull": [F, 2, 11, 0.55], "tourist": [S, 6, 13, 0.55], "goose": [L, 2, 0, 0.6], "gnome": [U, 3, 9, 0.5], "bear": [M, 3, 12, 0.75], "owl": [P, 1, 2, 0.5],
	"jelly": [P, 6, 4, 0.55], "pirate": [P, 11, 1, 1.0], "vulture": [D, 12, 3, 0.6], "tumble": [C, 12, 1, 0.5], "cactus": [D, 8, 6, 0.5], "roach": [P, 12, 15, 0.42], "barrel": [T, 1, 8, 0.7], "snowman": [P, 10, 0, 0.8],
	"penguin": [L, 9, 2, 0.6], "cam": [X, 3, 11, 0.5], "mimic": [T, 1, 3, 0.5], "zombie": [M, 8, 12, 0.6], "skel": [C, 2, 11, 0.7], "ghost": [F, 4, 2, 0.65], "jacko": [F, 0, 1, 0.6], "bat": [M, 4, 3, 0.5],
	"monk": [L, 0, 1, 0.6], "koi": [F, 9, 0, 0.6], "lantern": [O, 0, 1, 0.45], "statue": [X, 11, 2, 0.8], "cat": [H, 1, 3, 0.6], "imp": [D, 3, 1, 0.55], "hottake": [F, 0, 3, 0.7], "rock": [X, 12, 0, 0.75],
	"clock": [D, 11, 3, 0.55], "salam": [F, 0, 15, 0.6], "glitch": [X, 14, 5, 0.55], "cursor": [D, 2, 9, 0.55], "captcha": [X, 9, 2, 0.6], "bug": [C, 14, 15, 0.45], "cube": [X, 5, 9, 0.6], "plane": [G, 10, 2, 0.5],
	"angel": [T, 1, 2, 0.6], "cumulus": [F, 9, 10, 0.5], "balloon": [H, 6, 5, 0.5], "mole": [X, 12, 1, 0.5], "canary": [F, 1, 2, 0.5], "geode": [D, 4, 14, 0.65], "gaslight": [F, 1, 12, 0.6], "shark": [M, 9, 2, 0.75],
	"phish": [H, 13, 3, 0.55], "squid": [P, 4, 7, 0.6], "urchin": [D, 7, 6, 0.55], "fake": [H, 14, 5, 0.55],
}
static func ink(e: Enemy) -> Dictionary: var k: Array = INK.get(e.type, [P, 3, 1, 0.56]); return {"look": k[0], "c": k[1], "c2": k[2], "size": k[3]}

# ------------------------------------------------------------------ what they are made of
static func _heat(e: Enemy) -> float: return minf(e.edge, 1.0) + 0.12 * maxf(e.rank - 1, 0.0)
static func _n(e: Enemy, x: float) -> int: return maxi(roundi(x * lerpf(0.5, 1.0, _heat(e))), 1)
static func _v(e: Enemy) -> float: return lerpf(0.86, 1.0, minf(_heat(e), 1.0))
static func _beat(e: Enemy, step: float, times: float, f: Callable) -> void:
	## f again and again, and more often deeper down. It is told how often it has been called.
	var gap := step * lerpf(1.4, 1.0, minf(_heat(e), 1.0)); for i in _n(e, times): e.later(gap * i, func(): if is_instance_valid(e.target) and not e.dead: f.call(i))
static func _at(e: Enemy) -> Vector3:
	## Where it fires from, at the height of whoever it is for.
	var c := e.center(); var y: float = e.target.center().y; return Vector3(c.x, y if e.flying else clampf(y, c.y - 1.0, c.y + 3.0), c.z)
static func _dir(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))
static func _to(e: Enemy, q: Vector3, lead := 0.15) -> Vector3: var u: Vector3 = e.target.center() + e.target.velocity * lead - q; return u.normalized() if u.length() > 0.1 else Vector3.FORWARD
static func _flat(e: Enemy, q: Vector3) -> Vector3: var u := _to(e, q); u.y = 0.0; return u.normalized() if u.length() > 0.05 else Vector3.FORWARD
static func _gnd(q: Vector3) -> Vector3: return Tricks._low(q)
static func _spray(e: Enemy, d: Dictionary) -> void: Tricks.spray(e, ink(e).merged(d, true))
static func _ring(e: Enemy, n: int, s: float, a: float, o := {}) -> void: _spray(e, {"f": "ring", "at": _at(e), "u": _dir(a), "n": n, "s": s if o.has("a") else s * _v(e), "r0": e.rad}.merged(o, true))
static func _fan(e: Enemy, n: int, arc: float, s: float, o := {}) -> void: var c := e.muzzle(); Tricks.fire(e, s * _v(e), 40.0, Tricks.fan(c, _to(e, c), n, arc, 0.5 if n == 1 else 0.0), ink(e).merged(o, true))
static func _wall(e: Enemy, n: int, step: float, s: float, o := {}) -> void: var c := _at(e); _spray(e, {"f": "wall", "at": c, "u": _flat(e, c), "n": n, "step": step, "s": s * _v(e), "r0": e.rad}.merged(o, true))
static func _all(e: Enemy, l: Array, u, s: float, o := {}) -> void:
	## From all these places: this way, or each its own way.
	if l.is_empty(): return
	var p := PackedVector3Array(); var q := PackedVector3Array(); for k in l.size(): p.append(l[k]); q.append(u if u is Vector3 else u.call(l[k], k))
	_spray(e, {"f": "list", "at": l[0], "p": p, "q": q, "s": s if o.has("a") else s * _v(e), "r0": 0.0, "life": 40.0 / maxf(s, 1.0)}.merged(o, true))
static func _round(c: Vector3, r: float, n: int, a := 0.0) -> Array: return range(n).map(func(k): return c + _dir(a + k * TAU / n) * r)
static func _burst(e: Enemy, q: Vector3, r: float, t: float, n: int, s := 8.0) -> void: e.mark(q, r, t, 12.0); _spray(e, {"wait": t, "f": "ring", "at": q + Vector3.UP * 0.95, "u": _dir(q.x), "n": n, "s": s * _v(e), "r0": 0.4, "life": 2.6})
static func _lane(e: Enemy, from: Vector3, u: Vector3, l: float, w: float, t := 1.0) -> void: Net.cast_all("line", [e.eid, _gnd(from), u, l, w, t, 13.0, e.ammo[1]])

static func play(e: Enemy) -> void:
	var a := randf() * TAU; var way := 1.0 if randf() < 0.5 else -1.0; var deep := _heat(e) > 0.6; var c := _at(e); var f := _flat(e, c); var s := f.cross(Vector3.UP); var ahead := func(t: float) -> Vector3: return Tricks.ahead(e.target, t)
	match e.type:
		# --- everywhere, suburbs, city
		"thug": _beat(e, 0.32, 5, func(i): _fan(e, 3, 0.22, 12.0 + 2.0 * (i % 3)))                       # one, two, and the third one hurries
		"rat": _beat(e, 0.5, 3, func(_i): for q in [-1.0, 1.0]: _spray(e, {"f": "ring", "at": _at(e), "u": _flat(e, _at(e)).rotated(Vector3.UP, 0.8 * q), "n": _n(e, 7), "arc": 0.6, "s": 11.0, "w": -1.3 * q, "r0": e.rad}))      # two rows of teeth close
		"roomba": _beat(e, 0.13, 16, func(i): _ring(e, 3, 1.6, a + i * 0.9, {"life": 4.5}))               # what it did not pick up
		"suit": _beat(e, 0.07, 22, func(i): var u := _to(e, e.muzzle()).rotated(Vector3.UP, way * lerpf(-0.8, 0.8, fmod(i / 11.0, 1.0))); _all(e, [e.muzzle()], u, 13.0))      # deals from one side to the other
		"riot": _beat(e, 0.8, 3, func(i): _wall(e, 9 + i % 2, 1.25, 7.5, {"h": 2, "up": 1.3})); if deep: _beat(e, 0.4, 5, func(_i): _fan(e, 2, 0.5, 14.0, {"look": P}))      # a line of shields
		"drone": var q0 := e.center(); _beat(e, 0.2, 8, func(i): _burst(e, _gnd(q0.lerp(e.target.global_position, (i + 1) / 6.0)), 2.3, 0.9, _n(e, 5)))      # parcels, all along the way to you
		"cam": _beat(e, 0.42, 5, func(i): var m := e.center(); var u := _to(e, m).rotated(Vector3.UP, way * 0.3 * (i - 2)); Net.cast_all("line", [e.eid, m, u, 60.0, 0.7, 0.95, 13.0, e.ammo[1], true]); if deep: _all(e, [m], u, 9.0))      # a beam that searches
		"mimic": _beat(e, 0.3, 6, func(i): _ring(e, _n(e, 13), 8.0 + 2.5 * (i % 3), a + i * 0.24, {"look": T if i % 2 else X}))      # the jackpot: coins and cans
		# --- forest
		"wolf": _beat(e, 0.85, 2, func(_i): for r in 4: e.later(0.13 * r, func(): if is_instance_valid(e.target): _fan(e, 3 + 2 * r, 0.3 + 0.2 * r, 13.0)))      # full signal: one bar after the other
		"wasp": _beat(e, 0.13, 14, func(i): _fan(e, 1, 0.0, 15.0, {"w": 1.5 if i % 2 else -1.5}))         # they never fly straight
		"treant": _beat(e, 0.8, 3, func(i): _ring(e, _n(e, 25), 8.0, a + i * 0.3, {"star": 5.0, "amp": 0.35}); var u := _flat(e, e.global_position).rotated(Vector3.UP, 0.4 * (i - 1)); _lane(e, e.global_position, u, 20.0, 1.2))      # its rings, and a root
		"bear": _beat(e, 0.6, 3, func(i):      # three claws, side by side
				var m := _at(e); var u := _flat(e, m); var w := u.cross(Vector3.UP); var l := []; for q in 3: for k in _n(e, 6): l.append(m + w * ((q - 1) * 1.5 + (0.75 if i % 2 else 0.0)) - u * k * 0.8 + u * 2.0)
				_all(e, l, u, 14.0))
		"owl": _beat(e, 1.0, 2, func(_i):      # two eyes, wide open, and they come closer
				var m := e.center(); var u := _to(e, m); var w := u.cross(Vector3.UP).normalized(); var n := _n(e, 11)
				for q in [-1.0, 1.0]: _all(e, range(n).map(func(k): return m + w * (2.6 * q + cos(k * TAU / n) * 1.7) + Vector3.UP * sin(k * TAU / n) * 1.7), u, 9.0)
				_all(e, [m + w * 2.6, m - w * 2.6], u, 9.0, {"look": O, "size": 0.7}))
		# --- snow
		"yeti": _beat(e, 1.0, 2, func(_i): var g: Vector3 = ahead.call(0.8); var m := e.center() + Vector3.UP * 2.0; _all(e, [m], (g + Vector3.UP - m).normalized(), m.distance_to(g) / _v(e), {"size": 1.8, "life": 1.0}); _burst(e, g, 3.2, 1.0, _n(e, 20), 9.0))      # a snowball the size of a car
		"wisp": _beat(e, 0.9, 3, func(i): for q in 2: e.later(0.16 * q, func(): _ring(e, _n(e, 13), 10.0, a + i * 0.3)))      # ring ring. Ring ring
		"skier": _beat(e, 0.12, 15, func(i): var m := _at(e); _all(e, [m + s * (2.4 * sin(i * 0.7) + 1.4), m + s * (2.4 * sin(i * 0.7) - 1.4)], f, 14.0))      # a slalom. Stay between the tracks
		"snowman": _beat(e, 0.4, 5, func(_i): var m := _at(e) - Vector3.UP * 0.4; var u := _flat(e, m); for q in [-0.35, 0.0, 0.35]: _all(e, [m, m + Vector3.UP * 1.1, m + Vector3.UP * 2.0], u.rotated(Vector3.UP, q), 11.0))      # three balls on top of each other
		"penguin": var u0 := _to(e, e.muzzle()); _beat(e, 0.1, 9, func(i): _all(e, [e.muzzle()], u0, 13.0); if i % 4 == 3: _fan(e, _n(e, 7), 1.1, 9.0))      # one after the other, in a very orderly line
		# --- desert
		"raider": _beat(e, 0.9, 3, func(i): var g: int = 4 + i % 4; _wall(e, 13, 1.5, 9.0, {"gaps": [g, g + 1], "h": 2}); var m := _at(e); var u := _flat(e, m); e.mark(_gnd(m + u.cross(Vector3.UP) * (g + 0.5 - 6.0) * 1.5 + u * 9.0), 2.0, 1.15, 12.0))      # the barrier is open. It costs extra
		"scorp": _beat(e, 0.95, 2, func(_i):      # left, right, and the tail comes from above
				for q in [-1.0, 1.0]: _spray(e, {"f": "ring", "at": _at(e), "u": _flat(e, _at(e)).rotated(Vector3.UP, 0.55 * q), "n": _n(e, 6), "arc": 0.4, "s": 11.0, "r0": e.rad})
				_burst(e, ahead.call(0.8), 2.4, 0.95, _n(e, 8)))
		"vulture": _beat(e, 1.3, 2, func(i): var g: Vector3 = e.target.center(); var n := _n(e, 15); _spray(e, {"f": "ring", "at": g, "u": _dir(a), "arc": TAU * 0.82, "n": n, "s": 0.4, "w": 2.6 * way, "r0": 8.0, "life": 1.05}); e.later(1.0, func(): _spray(e, {"f": "ring", "at": g, "u": _dir(a + 2.6 * way * (1.0 - exp(-0.9))), "arc": TAU * 0.82, "n": n, "s": -8.0, "r0": 8.4, "life": 1.0})))      # it circles, and then it does not
		"tumble": _beat(e, 0.65, 3, func(i): var m := _at(e) + Vector3.UP * 0.4; var u := _flat(e, m); _all(e, range(_n(e, 12)).map(func(k): var g: float = k * TAU / _n(e, 12) + i; return m + u.cross(Vector3.UP) * cos(g) * 1.5 + Vector3.UP * sin(g) * 1.2), u, 12.0))      # rolls right at you. There is nothing in the middle
		"cactus": _beat(e, 0.55, 4, func(i): _spray(e, {"f": "ball", "at": e.center(), "turn": a + i, "n": _n(e, 38), "s": 13.0, "r0": e.rad, "life": 2.8}))      # a hug
		# --- toxic
		"slime": _beat(e, 0.7, 3, func(i): _ring(e, _n(e, 17), 11.0, a + i * 0.2, {"a": -3.6, "life": 3.0, "size": 0.7 + 0.12 * (i % 2)}))      # splashes, and lies there for a while
		"hazmat": _beat(e, 0.07, 26, func(i): var m := e.muzzle(); _all(e, [m], _to(e, m).rotated(Vector3.UP, 0.45 * sin(i * 0.55) + randf_range(-0.12, 0.12)), randf_range(9.0, 14.0)))      # sprays, and does not aim
		"spore": _beat(e, 0.6, 4, func(i): _spray(e, {"f": "ball", "at": e.center() + Vector3.UP, "turn": a + i, "n": _n(e, 30), "s": 3.6, "life": 6.0}))      # hangs in the air for a long time
		"roach": _beat(e, 0.16, 9, func(_i): _all(e, range(_n(e, 5)).map(func(_k): return _at(e)), func(_x, _k): return _dir(randf() * TAU), randf_range(6.0, 13.0)))      # somebody turned on the light
		"barrel": _beat(e, 0.6, 3, func(i): for q in _n(e, 4): var u := _dir(a + q * TAU / _n(e, 4) + i * 0.4); _spray(e, {"f": "wall", "at": _at(e), "u": u, "n": 3, "step": 1.3, "s": 9.0, "r0": e.rad}))      # boom, tish, boom boom tish
		# --- islands
		"crab": _beat(e, 0.75, 3, func(_i): for q in [-1.0, 1.0]: _spray(e, {"f": "ring", "at": _at(e) + _flat(e, _at(e)).cross(Vector3.UP) * 2.5 * q, "u": _flat(e, _at(e)).rotated(Vector3.UP, -0.75 * q), "n": _n(e, 8), "arc": 0.5, "s": 11.0, "w": 1.6 * q, "r0": 0.6}))      # a claw from the left and a claw from the right
		"gull": _beat(e, 0.16, 11, func(i): var q := e.center().lerp(e.target.center(), minf((i + 1) / 7.0, 1.1)); _spray(e, {"f": "rain", "at": Vector3(q.x, e.target.global_position.y + 9.0, q.z), "u": Vector3(0.05, -1, 0), "n": _n(e, 4), "r": 1.8, "deep": 1.0, "sd": randi(), "s": 10.0, "life": 1.3}))      # you know what this is
		"tourist": _beat(e, 0.5, 5, func(i): var q: Vector3 = e.target.center() + _dir(a + i * 2.4) * randf_range(6.0, 9.0) + Vector3.UP * 0.6; var m := e.muzzle(); _all(e, [m], (q - m).normalized(), m.distance_to(q) / 0.8 / _v(e), {"life": 0.8, "look": P}); _spray(e, {"wait": 0.8, "f": "ring", "at": q, "u": _dir(i), "n": _n(e, 13), "s": 7.0, "r0": 0.3, "life": 3.0, "c": [6, 13, 1, 4][i % 4]}))      # fireworks, on your side of the beach
		"jelly": _beat(e, 0.75, 4, func(i): _ring(e, _n(e, 24), 6.0, a, {"star": 6.0, "amp": 0.5, "w": 0.9 * way, "life": 5.0, "size": 0.45 + 0.06 * (i % 3)}))      # pulses, with tentacles
		"pirate": _beat(e, 1.1, 2, func(_i): for q in 5: e.later(0.11 * q, func(): if is_instance_valid(e.target): var m := _at(e); var u := _flat(e, m); _all(e, [m + u.cross(Vector3.UP) * (q - 2) * 2.0 * way], u, 15.0)))      # a broadside from somebody without a ship
		# --- more suburbs
		"goose": _beat(e, 0.75, 3, func(_i):      # in formation
				var m := _at(e); var u := _flat(e, m); var w := u.cross(Vector3.UP); var l := [m]; for k in range(1, 2 + _n(e, 4)): l.append(m + w * k * 1.2 - u * k * 0.9); l.append(m - w * k * 1.2 - u * k * 0.9)
				_all(e, l, u, 12.0))
		"gnome": _beat(e, 0.6, 4, func(i): var q := _gnd(e.target.global_position + _dir(a + i * 2.1) * randf_range(5.0, 7.5)); _burst(e, q, 1.5, 0.95, 5, 6.0); _spray(e, {"wait": 1.35, "f": "ring", "at": q + Vector3.UP * 0.95, "u": _dir(q.x + 0.63), "n": 5, "s": 6.0, "r0": 0.4, "life": 3.0}))      # there is always one more in the flower bed
		# --- graveyard
		"zombie": _beat(e, 0.9, 2, func(i): var g: Vector3 = e.target.center(); _spray(e, {"f": "ring", "at": g, "u": _dir(a + i), "arc": TAU * 0.75, "n": _n(e, 14), "s": -3.4 * _v(e), "r0": 8.0, "life": 2.3 / _v(e)}))      # slowly, from everywhere, and it wants a hug as well
		"skel": _beat(e, 0.5, 4, func(i): var m := _at(e); _spray(e, {"f": "ring", "at": m, "u": _flat(e, m), "n": _n(e, 7) + i % 2, "arc": 1.1, "s": 18.0, "a": -13.5, "r0": 0.5, "life": 2.6}))      # bones, out and back again
		"ghost": _beat(e, 0.8, 3, func(i): var g: Vector3 = e.target.center(); var u := _dir(a + i * 1.1); for q in [-1.0, 1.0]: _spray(e, {"f": "wall", "at": g - u * q * 12.0, "u": u * q, "n": _n(e, 7), "step": 1.9, "s": 7.0, "life": 3.4, "gaps": [_n(e, 7) / 2 + int(q > 0.0)]}))      # out of nowhere, from both sides
		"jacko": _beat(e, 0.55, 3, func(_i): var m := _at(e); _spray(e, {"f": "ring", "at": m, "u": _flat(e, m), "n": _n(e, 22), "arc": 1.7, "star": 11.0, "amp": 0.14, "s": 10.0, "r0": e.rad}))      # a grin
		"bat": _beat(e, 0.11, 16, func(i): _fan(e, 2, 0.5, 11.0, {"w": 2.4 * sin(i * 0.9)}))              # flutters
		# --- meadows
		"monk": _beat(e, 0.32, 8, func(i): _ring(e, 8, 7.0, a + way * i * PI / 24.0, {"life": 5.0}))       # eight ways, and he turns the wheel a little further
		"koi": _beat(e, 0.38, 6, func(i): _wall(e, _n(e, 9), 1.4, 9.0, {"bow": -4.0 if i % 2 else 4.0}))    # wave after wave
		"lantern": _beat(e, 0.8, 3, func(i): _ring(e, _n(e, 20), 3.2, a + i * 0.16, {"life": 5.0}))        # a warm glow. Keep away from it
		"statue": _beat(e, 0.75, 3, func(i): for q in 4: var u := _dir(a + i * PI * 0.25 + q * PI * 0.5); _lane(e, e.global_position, u, 22.0, 1.3); if deep: _spray(e, {"wait": 1.0, "f": "wall", "at": _at(e), "u": u, "n": 2, "step": 2.6, "s": 10.0, "r0": e.rad}))      # the ground cracks in a cross
		"cat": _beat(e, 0.2, 12, func(i): for q in 4: for r in 2: _spray(e, {"f": "ring", "at": _at(e), "u": _dir(a + int(i / 3) * 0.4 * way + q * PI * 0.5), "n": 1, "arc": 0.0, "s": 8.0 + 2.5 * r, "r0": e.rad}))      # the paw goes up, the paw goes down
		# --- the crunch
		"imp": _beat(e, 0.5, 4, func(_i):      # a pitchfork
				var m := _at(e); var u := _flat(e, m); var w := u.cross(Vector3.UP); var l := []; for q in [-1.0, 0.0, 1.0]: for k in 2 + _n(e, 2): l.append(m + w * q * 1.0 + u * k * 0.8)
				l.append(m - u * 0.8); l.append(m - u * 1.6); _all(e, l, u, 14.0))
		"hottake": _beat(e, 0.32, 6, func(i): _fan(e, 1 + 2 * mini(i, 4), 0.25 * mini(i, 4), 11.0 - 0.6 * i))      # it starts small, and then everybody has an opinion
		"rock": _beat(e, 0.16, 8, func(i): var q: Vector3 = e.global_position + f * (4.0 + i * 3.2) + s * (1.4 if i % 2 else -1.4); _burst(e, _gnd(q), 2.4, 0.95, _n(e, 7)))      # a landslide
		"clock": _beat(e, 0.18, 16, func(i): _spray(e, {"f": "ring", "at": _at(e), "u": _dir(a - i * TAU / 24.0), "n": 1, "arc": 0.0, "s": 12.0, "r0": e.rad}); if i % 2 == 0: _spray(e, {"f": "wall", "at": _at(e), "u": _dir(a - i * TAU / 96.0), "n": 2, "step": 0.9, "s": 8.0, "r0": e.rad, "c": 3}))      # a long hand and a short one
		"salam": _beat(e, 0.06, 30, func(i): _spray(e, {"f": "ring", "at": _at(e), "u": _dir(a + way * i * 0.27), "n": 1 + int(deep), "s": 9.0, "w": 1.2 * way, "r0": e.rad}))      # chases its own tail
		# --- page not found
		"glitch": _beat(e, 0.75, 3, func(i): for q in 3: _spray(e, {"f": "ring", "at": _at(e) + _dir(randf() * TAU) * 2.5 * q, "u": _dir(a + i), "n": _n(e, 11), "s": 9.0 + 0.8 * q, "r0": 0.5, "c": [14, 5, 2][q], "c2": [14, 5, 2][q]}))      # the same circle three times, and none of them where it belongs
		"cursor": _beat(e, 1.15, 2, func(_i):      # selects you, and deletes the selection
				var g: Vector3 = e.target.center() + e.target.velocity * 0.3; var l := []; var n := _n(e, 7); for k in n: var x := lerpf(-7.0, 7.0, k / float(maxi(n - 1, 1))); l.append(g + Vector3(x, 0, 6.0)); l.append(g + Vector3(x, 0, -6.0)); if absf(x) < 5.8: l.append(g + Vector3(8.0, 0, x * 0.8)); l.append(g + Vector3(-8.0, 0, x * 0.8))
				_all(e, l, func(x, _k): return (g - x).normalized(), 0.3, {"a": 7.0, "life": 1.35}))
		"captcha": _beat(e, 1.4, 2, func(_i): var g := _gnd(e.target.global_position); var free := Floors._mix(Enemies.I.rng, range(9)).slice(0, 3); for k in 9: if not k in free: _burst(e, _gnd(g + Vector3((k % 3 - 1) * 5.0, 0, (k / 3 - 1) * 5.0)), 2.7, 1.2, 4 if deep else 0))      # select every square without a fire hydrant
		"bug": _beat(e, 0.24, 7, func(i): for q in 4: var m := _at(e); var u := _dir(q * PI * 0.5); _all(e, [m + u * e.rad], u, 11.0, {"life": 0.5}); e.later(0.46, func(): _all(e, [m + u * (e.rad + 11.0 * 0.46 * _v(e))], u.rotated(Vector3.UP, PI * 0.5 * (1.0 if i % 2 else -1.0)), 11.0)))      # only knows right angles
		"cube": _beat(e, 0.3, 8, func(i): _ring(e, _n(e, 17), 8.0, a + i * PI * 0.25, {"arc": TAU * 0.7}))      # still loading
		# --- the cloud
		"plane": _beat(e, 0.42, 5, func(i): _fan(e, _n(e, 6), 0.9, 12.0, {"w": 3.0 if i % 2 else -3.0}))       # every one of them flies a loop
		"angel": _beat(e, 0.8, 3, func(i): var g: Vector3 = ahead.call(0.7); var m := g + Vector3.UP * 10.0; _all(e, _round(m, 3.4 + 1.5 * (i % 2), _n(e, 15), a), Vector3.DOWN, 10.0, {"life": 1.6}); _all(e, _round(m, 3.4 + 1.5 * (i % 2), _n(e, 15), a), func(x, _k): return Vector3(x.x - m.x, -16.0, x.z - m.z).normalized(), 9.0, {"life": 1.7}))      # a halo, for you. Stay in the middle
		"cumulus": var spot := [e.target.global_position]; _beat(e, 0.13, 18, func(_i): spot[0] = (spot[0] as Vector3).move_toward(e.target.global_position, 1.1); _spray(e, {"f": "rain", "at": spot[0] + Vector3.UP * 11.0, "u": Vector3.DOWN, "n": _n(e, 6), "r": 3.2, "deep": 2.0, "sd": randi(), "s": 13.0, "life": 1.2}))      # your own little cloud. It follows you
		"balloon": _beat(e, 0.4, 5, func(i): _spray(e, {"f": "rain", "at": e.target.global_position + Vector3.UP * 11.0, "u": Vector3(0.5 * sin(i), -1, 0.5 * cos(i)), "n": _n(e, 14), "r": 10.0, "deep": 3.0, "sd": randi(), "s": 6.0, "life": 2.6, "c": [6, 5, 1][i % 3]}))      # a surprise party
		# --- the backlog
		"mole": _beat(e, 0.2, 9, func(i): var q := e.global_position.lerp(e.target.global_position, (i + 1) / 7.0) + s * 1.6 * sin(i * 1.4); _burst(e, _gnd(q), 1.8, 0.8, 4, 7.0))      # it digs, all the way to you
		"canary": var u0 := _to(e, e.muzzle()); _beat(e, 0.15, 12, func(i): var m := e.muzzle(); var g: float = 0.22 * ([0, 1, 2, 3, 2, 1][i % 6] - 1.5); _all(e, [m, m + Vector3.UP * 0.9], u0.rotated(Vector3.UP, g * way), 11.0))      # up the scale and down again
		"geode": _beat(e, 0.95, 2, func(i): for q in 6: var u := _dir(a + i * PI / 6.0 + q * PI / 3.0); for r in _n(e, 4): _all(e, [_at(e) + u * e.rad], u, 6.0 + 2.6 * r, {"size": 0.5 + 0.1 * r}))      # crystals, longer and longer
		"gaslight": _beat(e, 1.0, 3, func(i): for q in 2: _ring(e, _n(e, 14), 9.0, a + i * 0.2 + q * PI / _n(e, 14), {"wait": 0.38 * q, "c": 1 if q == 0 else 12}))      # there was only one ring. You must be tired
		# --- the deep end
		"shark": _beat(e, 0.4, 5, func(i): var m := e.center(); var u := _to(e, m); for q in [-1.0, 1.0]: _all(e, range(_n(e, 4)).map(func(k): return m + u * k * 1.1), u.rotated(Vector3.UP, q * (0.12 + 0.13 * i)), 12.0))      # a fin, and the wake opens behind it
		"phish": _beat(e, 0.5, 3, func(_i): for q in [-1.0, 1.0]: _fan(e, _n(e, 3), 0.25, 11.0, {"w": 2.2 * q}); _fan(e, 1, 0.0, 6.0, {"size": 0.9, "c": 1}))      # a bait in the middle, and hooks around it
		"squid": _beat(e, 0.2, 14, func(i): _ring(e, 8 if deep else 5, 8.0, a, {"w": 1.7 * sin(i * 0.5)}))      # eight arms, and all of them wave
		"urchin": _beat(e, 1.05, 2, func(i): var n := _n(e, 20); var m := _at(e); _spray(e, {"f": "ring", "at": m, "u": _dir(a + i * 0.2), "n": n, "s": 13.0, "a": -16.0, "r0": e.rad, "life": 0.85}); e.later(1.0, func(): _all(e, _round(m, e.rad + 5.2, n, a + i * 0.2), func(x, _k): return (x - m).normalized(), 17.0)))      # the spikes come out. And then they come off
		"fake": _beat(e, 0.55, 4, func(_i): var g: Vector3 = e.target.center(); var m := e.muzzle(); var n := _n(e, 7); for q in 2: var x := m if q == 0 else g * 2.0 - m; _all(e, range(n).map(func(_k): return x), func(y, k): return _to(e, y, 0.0).rotated(Vector3.UP, 0.18 * (k - (n - 1) * 0.5)), 10.0, {"c": 14 if q == 0 else 5}))      # and somebody who does the same from behind you
