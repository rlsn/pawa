class_name Spellcard
## What a boss does while nothing can hurt it: one long pattern that gets denser until it is over, see Ploy. There is nothing to break and nobody to
## answer, only a way through. Each world boss has one of its own. Whoever is somebody strings their own attacks together without a pause instead.
## They are written like the other attacks in Boss: for the city, and thinner closer to home.

## boss: what it is called
const NAME := {
	"hoa": "The Whole Rulebook", "hermit": "All Hands on Deck", "oldgrowth": "A Thousand Autumns", "headhunter": "Round of Layoffs", "gridlock": "Sixteen Lanes of Traffic", "innerpeace": "One Hundred and Eight Desires",
	"meltdown": "Runaway Reaction", "abszero": "Perfect Crystal", "burnrate": "Eleven Weeks of Runway", "bluescreen": "Fatal Exception", "algorithm": "Infinite Scroll", "terms": "Paragraph Ninety-Eight",
	"legacy": "Buffer Overflow", "deepfake": "Nobody You Know",
}
const OWN := "No Interruptions, Please"      # of everybody else
static func title(t: String) -> String: return NAME.get(t, OWN)

static func play(b: Boss, secs: float) -> void:
	var s := secs - 1.2      # the last of it has time to fly past
	if not NAME.has(b.type): _string(b, secs); return
	var way := b._side(); var a := randf() * TAU; var far := func(i: int, step: float) -> float: return clampf(i * step * b._slack() / s, 0.0, 1.0)      # how much of it is over
	match b.type:
		"hoa":      # rules from every side, each with its loophole, and the sprinkler never stops
			b._beat(1.5, s, func(i): var u := b._dir(a + way * i * PI * 0.5); b._sheet(u, 19, 2.0, 8.5, b._doors(19), {"c": 1 + 2 * (i % 2)}))
			b._beat(0.16, s, func(i): b._wheel(3, 8.5, a + way * i * 0.13, {"look": Barrage.PEARL, "c": 5})); b._beat(1.3, s, func(i): b._wheel(14 + int(12.0 * far.call(i, 1.3)), 7.0, i * 0.3))
		"hermit":      # two storeys of it, one turning each way
			b._beat(0.17, s, func(i): for q in [0, 1]: b._wheel(4, 9.0, a + (way if q else -way) * i * 0.12, {"at": Vector3(b.position.x, b._gnd(b.position).y + (0.8 if q else 2.8), b.position.z), "c": 5 if q else 9}))
			b._beat(1.5, s, func(i): b._wheel(18 + int(14.0 * far.call(i, 1.5)), 7.0, i * 0.37, {"size": 0.9, "c": 2})); b._beat(2.4, s, func(i): b._volley(5 + i % 2, 0.7, 12.0), 1.4)
		"oldgrowth":      # flower after flower, and the leaves come down
			b._beat(1.25, s, func(i): b._wheel(30, 7.5, i * PI / 5.0, {"star": 5.0, "amp": 0.34})); b._beat(0.5, s, func(i): b._wheel(9, 6.5, i * 0.31, {"w": 1.3 if i % 2 else -1.3, "c": 1}))
			b._beat(0.5, s, func(i): b._shower(4 + int(8.0 * far.call(i, 0.5)), 16.0, 7.0, Vector3(sin(i * 0.3) * 0.5, -1.0, cos(i * 0.3) * 0.5), {"c": 3}))
		"headhunter":      # everything it throws comes back
			b._beat(1.25, s, func(i): b._wheel(24 + int(14.0 * far.call(i, 1.25)), 17.0, a + i * 0.21, {"a": -9.5, "life": 3.5, "size": 0.72})); b._beat(0.2, s, func(i): b._wheel(3, 8.0, a + way * i * 0.17, {"w": 0.9 * way, "c": 7, "look": Barrage.STAR}))
			b._beat(1.8, s, func(i): b._volley(6 + i % 2, 0.9, 11.0), 1.2)
		"gridlock":      # it honks all along itself, and the roundabout in the middle is full
			var c := b.arena; b._beat(0.45, s, func(i): var q: Vector3 = b._car(i * 3); b._v({"f": "ring", "at": q, "u": b._dir(i * 0.6), "n": b._many(6 + 6.0 * far.call(i, 0.45)), "s": 8.0, "r0": 1.6, "life": 5.0}))
			b._beat(0.22, s, func(i): b._wheel(4, 9.0, a + way * i * 0.15, {"at": Vector3(c.x, b._gnd(c).y + 1.1, c.z), "w": 0.7 * way, "c": 3})); b._beat(1.7, s, func(_i): var u := b._way(); b._sheet(u, 17, 2.1, 10.0, b._doors(17)), 1.5)
		"innerpeace":      # two flowers, and every breath stops them for a moment
			b._beat(0.24, s, func(i): for q in [-1.0, 1.0]: b._wheel(4, 8.5, a + q * i * 0.13, {"w": 0.8 * q, "c": 6 if q > 0.0 else 1}))
			b._beat(2.2, s - 1.5, func(i): b._pause(18 + 10.0 * far.call(i, 2.2), 13.0, 1.1, i * 0.3, func(l): var m := b._heart(l); b._let_go(l, func(x, k): return (x - m).rotated(Vector3.UP, 0.9 if k % 2 else -0.9), 7.5, {"look": Barrage.PEARL, "c": 2})))
		"meltdown":      # it splits, and it splits, and in between it spits
			b._beat(0.14, s, func(_i): b._wheel(4, randf_range(6.0, 11.0), randf() * TAU, {"size": randf_range(0.45, 0.75), "look": [0, 3][randi() % 2]})); b._beat(1.4, s, func(i): b._wheel(16 + int(16.0 * far.call(i, 1.4)), 7.0, i * 0.3))
			b._beat(3.4, s - 2.5, func(i):
				var m := b._mouth(); var l := []; var k0 := b._many(4); for k in k0: var u := b._dir(i * 0.5 + k * TAU / k0); l.append([m + u * b.rad, u])
				b._fission(l, 0), 1.2)
		"abszero":      # thrown about in every direction, frozen in the air, and then each of them falls its own way
			b._beat(2.8, s - 2.0, func(i): for g in 2: b._pause(11 + 7.0 * far.call(i, 2.8), 10.0 + 7.0 * g, 1.2, a + i * 0.4 + g * 0.15, func(l): b._linger_at(l, 0.5); b._then(0.45, func(): b._let_go(l, func(_x, k): return b._dir(k * 2.4 + i + g), 6.5, {"c": 2}))))
			b._beat(0.34, s, func(i): b._wheel(5, 8.5, a + way * i * 0.1, {"look": Barrage.STAR, "size": 0.5})); b._beat(2.2, s, func(i): b._volley(5 + i % 2, 0.8, 11.0), 1.6)
		"burnrate":      # slow at first. And it rains burning desks
			b._beat(0.18, s, func(i): b._wheel(5, 4.0, a + way * i * 0.19, {"a": 4.5, "life": 4.8})); b._beat(1.2, s - 1.2, func(i): b._bomb(b._place(i, 5.0, 14.0), 3.2 + 1.6 * far.call(i, 1.2), 1.1, 12, 14.0)); b._beat(1.5, s, func(i): b._wheel(16 + int(14.0 * far.call(i, 1.5)), 7.5, i * 0.3, {"c": 1}))
		"bluescreen":      # it draws itself anew, line by line, from all four sides
			b._beat(1.25, s, func(i): var u := b._dir(i * PI * 0.5); b._sheet(u, 21, 1.9, 9.0, b._doors(21), {"c": 9 if i % 2 else 5})); b._beat(0.4, s, func(i): b._wheel(7, 8.0, snappedf(a + i * 0.4, PI / 8.0), {"c": 2}))
			b._beat(1.6, s, func(i): b._wheel(16 + int(16.0 * far.call(i, 1.6)), 7.0, i * 0.3))
		"algorithm":      # you have reached the end of nothing
			var u := b._way(); var g := [8]; b._beat(0.8, s, func(_i): b._sheet(u, 19, 1.95, 10.0, [g[0], g[0] + 1] + ([g[0] + 2] if b.heat < 0.6 else [])); g[0] = clampi(g[0] + [-1, 1, 1, -1][randi() % 4], 4, 12))
			b._beat(1.4, s, func(i): b._wheel(18 + int(12.0 * far.call(i, 1.4)), 7.5, i * 0.31, {"star": 4.0, "amp": 0.3})); b._beat(1.9, s, func(i): b._volley(5 + i % 2, 0.8, 12.0), 1.3)
		"terms":      # two columns of small print, and every page of it has something to add
			b._beat(0.95, s, func(i): b._sheet(b._dir(a + PI * 0.5 * (i % 2)), 27, 1.4, 8.0, b._holes(27), {"size": 0.42})); b._beat(0.4, s, func(i): var q: Vector3 = b.segs[(i * 3) % b.segs.size()].global_position + Vector3.UP; b._v({"f": "ring", "at": q, "u": b._dir(i * 0.7), "n": b._many(7 + 7.0 * far.call(i, 0.4)), "s": 8.0, "r0": 1.0, "life": 5.0}))
		"legacy":      # one arm, two arms, three arms. Nobody has thought of what comes after nine
			b._beat(0.2, s, func(i): b._wheel(2 + int(6.0 * far.call(i, 0.2)), 8.5, a + way * i * 0.14, {"all": b.heat > 0.5})); b._beat(1.3, s, func(i): b._volley(8 + i % 2, 1.3, 10.0, {"c": 2})); b._beat(1.8, s, func(i): b._wheel(22, 7.0, i * 0.3, {"look": Barrage.PEARL}), 1.1)
		"deepfake":      # they all look at you, from everywhere
			b._beat(1.25, s, func(i): b._ball(34 + int(26.0 * far.call(i, 1.25)), 7.5)); b._beat(0.4, s, func(i): b._wheel(3, 8.5, a + way * i * 0.17, {"h": 3, "up": 2.4, "at": b._mouth() - Vector3.UP * 2.4, "c": 5}))
			b._beat(2.4, s - 2.0, func(i):
				var c: Vector3 = b.target.center(); var k0 := b._many(14); var l := []; for k in k0: var y := 1.0 - 2.0 * (k + 0.5) / k0; var w: float = k * 2.4 + i; l.append(c + Vector3(cos(w) * sqrt(1.0 - y * y), y * 0.8, sin(w) * sqrt(1.0 - y * y)) * 14.0)
				b._linger_at(l, 1.2, {"look": Barrage.STAR}); b._then(1.15, func(): b._let_go(l, func(x, _k): return b._aim(b.target, x), 7.5)), 1.0)

static func _string(b: Boss, secs: float) -> void:
	## One of their attacks after the other, for so long, and something between them that does not wait.
	var l := b.acts(); l.shuffle(); _next(b, l, b.bt + secs - 3.5, b.ploy.serial); b._beat(1.7, secs - 2.0, func(i): b._wheel(14, 7.0, i * 0.41), 1.5)
static func _next(b: Boss, l: Array, until: float, no: int) -> void:
	if b.bt > until or not b.ploy.on or b.ploy.serial != no or not is_instance_valid(b.target): return
	var k: String = l.pop_back(); l.push_front(k); var span: float = b.call("_a_" + k); b.sched(span + 0.15, _next.bind(b, l, until, no))
