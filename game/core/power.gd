class_name Power
extends RefCounted
## One power: a potential (the "wand") plus an ordered row of modules.
## The casting rules: deck -> hand -> discard, modifiers draw the next card,
## triggers open a nested shot that draws its own cards, and drawing past the end wraps.
##
## A cast returns a shot tree:  shot = [mods:Dictionary, projectiles:Array, formation:Array]
##                              projectile = [module_index, trigger_kind, trigger_delay, shot|null]

const MAX_PROJ := 64
const MAX_DEPTH := 40
const MAX_PLAYS := 400           # modules one cast may play, copies included
const MAX_REC := 2               # how deep copies may copy copies
const CAPS := {"dmul": 60.0, "size": 4.0, "smul": 8.0, "lmul": 12.0, "expl": 14.0, "split": 9, "chain": 12, "steal": 0.4, "bounce": 60, "crit": 3.0, "rec": 60.0}
const REFRESH := 0.42            # seconds Refresh takes off a recharge it could not prevent

var pot: Dictionary
var slots: Array = []            # module ids, "" = empty
var mana := 0.0
var wait_cast := 0.0
var wait_rech := 0.0
var rech_total := 1.0
var deck: Array[int] = []
var discard: Array[int] = []
var hand: Array[int] = []
var rng := RandomNumberGenerator.new()
var regen_mult := 1.0
var tidy := false                # Filing System: never shuffled, quicker to recharge
var other: Array = []            # the other power's slots, for Cross-Promotion
var cond := {"low": false, "air": false, "mob": false, "alt": false, "swarm": false}

# per-cast scratch
var _rt := 0.0
var _wrapped := false
var _cd0 := false
var _refresh := false
var _count := 0
var _depth := 0
var _starved := false
var _purse := 0.0                # previews have endless mana, so All-Nighter counts with the real pool there
var _plays := 0
var _rec := 0
var _still := false               # copying: play cards without drawing more
var trace: Array = []            # [slot, nesting level] in play order, used by the editor preview
var _level := 0

func _init(p := {}, s: Array = []) -> void:
	pot = p if not p.is_empty() else Mods.starter_potential(false)
	set_slots(s)
	mana = pot.mana
	rng.randomize()

func set_slots(s: Array) -> void:
	slots = s.duplicate()
	slots.resize(pot.cap)
	for i in slots.size():
		if slots[i] == null: slots[i] = ""
	reset()

func set_pot(p: Dictionary) -> Array:
	## Swap the potential. Returns modules that no longer fit.
	var spill: Array = []
	var keep := slots.duplicate()
	pot = p
	for i in range(int(p.cap), keep.size()):
		if keep[i] != "": spill.append(keep[i])
	set_slots(keep)
	mana = minf(mana, p.mana)
	return spill

func reset() -> void:
	deck.clear(); discard.clear(); hand.clear()
	_fill()

func _fill() -> void:
	deck.clear()
	discard.clear()
	for i in slots.size():
		if slots[i] != "" and Mods.get_mod(slots[i]).type != Mods.T.PASSIVE: deck.append(i)
	if pot.shuffle and not tidy: _shuffle(deck)

func _shuffle(a: Array[int]) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t := a[i]; a[i] = a[j]; a[j] = t

func tick(dt: float) -> void:
	mana = minf(mana + pot.regen * regen_mult * dt, pot.mana)
	wait_cast = maxf(wait_cast - dt, 0.0)
	wait_rech = maxf(wait_rech - dt, 0.0)

func ready() -> bool:
	return wait_cast <= 0.0 and wait_rech <= 0.0

func has_cards() -> bool:
	return not (deck.is_empty() and discard.is_empty())

func cast() -> Array:
	## Fires once. Returns a shot tree, or [] when nothing could be cast.
	if deck.is_empty(): _fill()
	if deck.is_empty(): return []
	_rt = pot.rech * (0.7 if tidy else 1.0)
	_wrapped = false; _cd0 = false; _refresh = false; _starved = false
	_count = 0; _depth = 0; _level = 0; _plays = 0; _rec = 0; _still = false
	trace.clear()
	cond.alt = not cond.alt
	var shot := _new_shot()
	if pot.always != "": _play(shot, Mods.get_mod(pot.always), -1)
	for i in int(pot.casts): _draw(shot, false)
	discard.append_array(hand)
	hand.clear()
	var cd: float = 0.0 if _cd0 else maxf(pot.delay + shot[3], 0.0)
	wait_cast = maxf(cd, FASTEST)
	if deck.is_empty() or _wrapped:
		wait_rech = maxf(_rt, 0.0)
		rech_total = maxf(wait_rech, 0.01)
		_fill()
	if shot[1].is_empty():
		if _starved: wait_cast = maxf(wait_cast, 0.15)
		return []
	shot.resize(3); _tame(shot); if _count > crowd[0]: _thin(shot, pow(_count / crowd[0], -crowd[1]))
	return shot

static func _thin(shot: Array, k: float) -> void:
	shot[0]["dmul"] = shot[0].get("dmul", 1.0) * k
	for p in shot[1]: if p[3] != null: _thin(p[3], k)

## Diminishing returns. Copies of copies multiply each other, and without these the best builds end up a thousand times
## stronger than good ones.
const FASTEST := 0.0499              # twenty casts a second. A hair under 0.05, or rounding makes it wait one step longer
static var crowd := [10.0, 0.7]      # beyond this many shots in one cast, pellets included, each is a little weaker
static var heavy := [500.0, 0.4]     # beyond this much damage in one hit, only this power of the excess counts
## What is heavy by nature may go to five times its own damage first.
static func hit(d: float, own := 0.0) -> float: var h := maxf(heavy[0], own * 5.0); return d if d <= h else h * pow(d / h, heavy[1])

static func cap(m: Dictionary) -> void:
	for k in CAPS: if m.has(k): m[k] = minf(m[k], CAPS[k]) if CAPS[k] is float else mini(int(m[k]), CAPS[k])
func _tame(shot: Array) -> void:
	## Copies multiply quickly. These limits keep one cast from filling the world.
	if int(shot[0].get("fl", 0)) & Mods.F_NEWTON: shot[0]["dmul"] = shot[0].get("dmul", 1.0) * (1.0 + 0.05 * minf(Mods.recoil(shot), 60.0))
	cap(shot[0])
	if shot[0].has("smul"): shot[0].smul = maxf(shot[0].smul, 0.03)
	for p in shot[1]: if p[3] != null: _tame(p[3])

func _new_shot() -> Array:
	return [{}, [], [], 0.0]     # mods, projectiles, formation, cast delay

func _draw(shot: Array, can_wrap: bool) -> void:
	var i := _take(can_wrap)
	if i >= 0: _play(shot, Mods.get_mod(slots[i]), i)

func _take(can_wrap: bool) -> int:
	## Pay for the next playable card and move it to the hand, skipping any the mana pool cannot afford.
	## Only a draw that finds the row already empty may wrap, never one that ran out of mana on the last card.
	if _still: return -1
	var skipped := false
	while true:
		if deck.is_empty():
			if skipped or not can_wrap or _refresh or discard.is_empty(): return -1      # after a Refresh the row plays once more, and no further
			deck = discard.duplicate()
			discard.clear()
			if pot.shuffle and not tidy: _shuffle(deck)
			else: deck.sort()
			_wrapped = true
		var i: int = deck.pop_front()
		var m := Mods.get_mod(slots[i])
		if m.mana > mana:
			_starved = true
			discard.append(i); skipped = true
			continue
		mana = minf(mana - m.mana, pot.mana)
		hand.append(i)
		trace.append([i, _level])
		return i
	return -1

func _play(shot: Array, m: Dictionary, slot: int) -> void:
	_depth += 1; _plays += 1
	if _depth > MAX_DEPTH or _count >= MAX_PROJ or _plays > MAX_PLAYS:
		_depth -= 1
		return
	shot[3] += m.cd
	_rt += m.rt
	match m.type:
		Mods.T.PROJ, Mods.T.STATIC:
			if m.get("cd0", false): _cd0 = true
			for _n in int(m.n):
				if _count >= MAX_PROJ: break
				_count += 1
				var kind: int = m.tk
				var n: int = m.tn
				if shot[0].has("_trig"):
					if _shot_ahead(): kind = shot[0]._trig if kind == 0 else kind; n += 1      # nothing left in the row to cast, nothing to trigger
					shot[0].erase("_trig")
				var sub = null
				if kind != 0 and _n == 0:
					sub = _new_shot()
					_level += 1
					for _i in n: _draw(sub, true)
					_level -= 1
					sub.resize(3)
					if sub[1].is_empty(): sub = null
				shot[1].append([m.i, kind if sub != null else 0, m.tt, sub])
		Mods.T.MOD:
			_merge(shot[0], m.m)
			if m.has("rnd"): _merge(shot[0], {"dmg": float(rng.randi_range(m.rnd[0], m.rnd[1]))})
			if m.has("burn"):
				var b: float = minf(mana, _purse if _purse > 0.0 else mana) * m.burn; mana -= b; _merge(shot[0], {"dmg": minf(b / 3.0, 150.0)})
			if slot >= 0: _draw(shot, true)
		Mods.T.MULTI:
			if m.has("m"): _merge(shot[0], m.m)
			if m.has("form"): shot[2] = m.form
			for _i in (int(m.draw) if m.draw > 0 else deck.size()): _draw(shot, true)
		Mods.T.META:
			_meta(shot, m, slot)
	_depth -= 1

func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if k in Mods.MUL_KEYS: a[k] = a.get(k, 1.0) * b[k]
		elif k in Mods.OR_KEYS: a[k] = a.get(k, 0) | b[k]
		else: a[k] = a.get(k, 0) + b[k]

func _meta(shot: Array, m: Dictionary, slot: int) -> void:
	if m.has("dup"): _divide(shot, m)
	elif m.has("copy"): _greek(shot, m.copy, slot)
	elif m.has("cross"):
		for s in other:
			var cm := Mods.get_mod(s) if s is String and s != "" else {}
			if cm.is_empty() or cm.has("trig"): continue
			if cm.type == Mods.T.MOD: _merge(shot[0], cm.m)
			elif Mods.is_shot(cm): _play(shot, cm, -1)
	elif m.has("trig"):
		if _still or _shot_ahead(): shot[0]["_trig"] = m.trig; if slot >= 0: _draw(shot, true)
	elif m.has("refresh"):
		# everything goes back in order, so a multicast around it carries on from the start. A second one finds nothing left.
		_rt -= REFRESH; discard.append_array(hand); discard.append_array(deck); hand.clear(); deck.clear()
		if not _refresh: _refresh = true; _fill()
	elif m.has("cond"):
		if cond.get(m.cond, false): _drop_else()
		else: _skip()
		_draw(shot, true)
	elif m.has("gate"): _draw(shot, true)

func _shot_ahead() -> bool: return deck.any(func(i): return Mods.is_shot(Mods.get_mod(slots[i])))

func _skip() -> void:
	## Drops the cards a failed condition rules out: up to Otherwise or End If, or just one when neither follows.
	var n := 1
	for k in deck.size(): if Mods.get_mod(slots[deck[k]]).has("gate"): n = k + 1; break
	for _k in mini(n, deck.size()): discard.append(deck.pop_front())

func _drop_else() -> void:
	## The condition holds, so its Otherwise branch leaves the row at once. Left in place it would cost an extra wrap.
	var from := -1; var to := deck.size() - 1
	for k in deck.size():
		var m := Mods.get_mod(slots[deck[k]])
		if m.has("cond"): break
		if m.get("gate", "") == "else" and from < 0: from = k
		if m.get("gate", "") == "end": to = k; break
	if from >= 0: for _k in to - from + 1: discard.append(deck.pop_at(from))

func _divide(shot: Array, m: Dictionary) -> void:
	## Plays the next card several times. Divides in a row multiply, and each costs some damage.
	var times: int = m.dup; var less: float = m.less; var i := _take(false)      # a Divide at the end of the row finds nothing
	while i >= 0 and Mods.get_mod(slots[i]).has("dup"):
		var d := Mods.get_mod(slots[i]); times = mini(times * int(d.dup), 100); less += d.less; shot[3] += d.cd; _rt += d.rt; i = _take(false)
	if i < 0: return
	var t := Mods.get_mod(slots[i])
	_merge(shot[0], {"dmg": -less})
	if t.has("cond") or t.has("gate") or t.has("refresh") or t.has("trig"): times = 1
	if t.type == Mods.T.MOD: for _k in times - 1: _play(shot, t, -1)
	elif t.type == Mods.T.META: for _k in times - 1: _copy(shot, i)
	else: for _k in times - 1: _play(shot, t, i)
	_play(shot, t, i)

func _can_copy(i: int, by: int) -> bool:
	if slots[i] == "" or i == by: return false
	var m := Mods.get_mod(slots[i])
	return m.type != Mods.T.PASSIVE and not m.has("cond") and not m.has("gate") and not m.has("refresh") and (m.type != Mods.T.META or _rec < MAX_REC)

func _copy(shot: Array, i: int) -> bool:
	## Plays a card for free without moving it. True when it was a modifier, which still wants something to modify.
	var m := Mods.get_mod(slots[i])
	if m.type == Mods.T.META:
		if _rec >= MAX_REC: return false
		_rec += 1; _play(shot, m, i); _rec -= 1; return false
	_play(shot, m, -1)
	return m.type == Mods.T.MOD

func _greek(shot: Array, what: String, slot: int) -> void:
	var all: Array = range(slots.size()).filter(func(i): return _can_copy(i, slot)); var pick := []; var wants := false
	match what:
		"first": pick = all.slice(0, 1)
		"last": pick = all.slice(-1)
		"next2":
			pick = deck.filter(func(i): return _can_copy(i, slot)).slice(0, 2)
		"rand": if not all.is_empty(): pick = [all[rng.randi() % all.size()]]
		"rand_same": if not all.is_empty(): var c: int = all[rng.randi() % all.size()]; pick = [c, c, c]
		"rand_mix": if not all.is_empty(): for _k in 3: pick.append(all[rng.randi() % all.size()])
		"other":
			var from := other.filter(func(s): return s is String and s != "" and Mods.get_mod(s).type in [Mods.T.PROJ, Mods.T.STATIC, Mods.T.MOD, Mods.T.MULTI])
			if not from.is_empty(): var m := Mods.get_mod(from[rng.randi() % from.size()]); _play(shot, m, -1); wants = m.type == Mods.T.MOD
			else: wants = true
		_:
			# these copy a whole group. The copies draw nothing themselves, or the row would be gone at once
			match what:
				"all": pick = all
				"mods": pick = all.filter(func(i): return Mods.get_mod(slots[i]).type == Mods.T.MOD); wants = true
				"shots": pick = all.filter(func(i): return Mods.get_mod(slots[i]).type == Mods.T.PROJ)
				"still": pick = all.filter(func(i): return Mods.get_mod(slots[i]).type == Mods.T.STATIC); wants = true
				"hand": pick = hand.duplicate().filter(func(i): return _can_copy(i, slot)); wants = true
			var was := _still; _still = true
			for i in pick: _copy(shot, i)
			_still = was; pick = []
	for i in pick: if _copy(shot, i): wants = true
	if wants: _draw(shot, true)

func passives() -> Dictionary:
	var out := {}
	for s in slots:
		if s == "": continue
		var m := Mods.get_mod(s)
		if m.type == Mods.T.PASSIVE:
			for k in m.pas: out[k] = out.get(k, 0.0) + m.pas[k]
	return out

func preview() -> Array:
	## Simulates one full cycle with unlimited mana. Returns [{trace, delay, projs}, ...]
	var sim := Power.new(pot, slots)
	sim.other = other; sim.rng.seed = 5
	sim.pot = pot.duplicate(); sim._purse = pot.mana
	sim.pot.mana = 1000000
	sim.pot.shuffle = false; sim.tidy = tidy
	sim.mana = 1000000.0
	for k in sim.cond: sim.cond[k] = true
	sim._fill()
	var out: Array = []
	for _i in 12:
		if sim.deck.is_empty(): break
		var before := sim.mana
		var tree := sim.cast()
		out.append({"trace": sim.trace.duplicate(), "delay": sim.wait_cast, "mana": before - sim.mana, "dmg": Power.est_damage(tree) if not tree.is_empty() else 0.0})
		sim.mana = 1000000.0
		if sim.wait_rech > 0.0 or sim._refresh:
			out[-1]["rech"] = sim.wait_rech
			break
	return out

static func est_damage(shot: Array) -> float:
	var t := 0.0
	var m: Dictionary = shot[0]; var k: float = m.get("dmul", 1.0)
	for p in shot[1]:
		var d := Mods.at(p[0]); var one := hit(maxf(d.d + m.get("dmg", 0.0), 1.0) * k, d.d) if d.d > 0.0 else 0.0
		t += one * d.get("hits", 1) + hit(maxf(d.xd + m.get("xdmg", 0.0), 0.0) * k, d.xd)
		if p[3] != null: t += est_damage(p[3])
	return t

func rate() -> Array:
	## Damage per second over one full cycle, and the share of it the mana can sustain.
	var d := 0.0; var m := 0.0; var t := 0.0
	for g in preview(): d += g.dmg; m += g.mana; t += maxf(g.delay, g.get("rech", 0.0))
	t = maxf(t, 0.02); return [d / t, clampf(pot.regen * t / maxf(m, 0.01), 0.0, 1.0)]

# ------------------------------------------------------------------ what you wake up with
const FIRST_DPS := [40.0, 52.0]      # left, right: everybody starts about as strong
const FIRST_OFF := 0.12
## The left one always reaches far. The right one is slower and heavier, and may be for close up.
const FIRST_SHOTS := [["spark", "nail", "card", "ball", "frost", "laser", "hubcap", "flare"], ["nade", "buck", "fire", "sign", "bowl", "bees", "slash", "bat", "pan", "chair", "lunge"]]
const FIRST_MODS := ["dmg", "crit"]                                     # good with anything
const FIRST_ELEMS := ["m_fire", "m_ice", "m_tox"]                       # only without an element of its own: water and ice put out a fire
const FIRST_FLY := ["fast", "home", "bounce", "pierce", "big"]          # only with something that flies. Nothing that makes it miss

static func starter(right: bool, rng: RandomNumberGenerator) -> Power:
	## A small power nobody else has: its own potential, one kind of shot and perhaps something that changes it.
	var i := int(right); var most := 2 if right else 3
	for shot_try in 12:
		var s: String = FIRST_SHOTS[i][rng.randi() % FIRST_SHOTS[i].size()]; var m := Mods.get_mod(s); var flies: bool = m.kind != "laser" and not Mods.melee(m)
		for fill in 24:
			var sl := []; var more: Array = FIRST_MODS + (FIRST_FLY if flies else []) + (FIRST_ELEMS if m.e == 0 else [])
			if rng.randf() < 0.5: sl.append(more[rng.randi() % more.size()])
			for k in rng.randi_range(1, most - sl.size()): sl.append(s if k == 0 or right or rng.randf() < 0.65 else FIRST_SHOTS[0][rng.randi() % FIRST_SHOTS[0].size()])
			var p := Power.new(Mods.roll_starter(rng, right), sl); var r := p.rate()
			if absf(r[0] / FIRST_DPS[i] - 1.0) <= FIRST_OFF and r[1] >= 0.9: return p
	return classic(right)

static func classic(right: bool) -> Power: return Power.new(Mods.starter_potential(right), ["nade"] if right else ["spark", "spark"])

func to_save() -> Dictionary:
	return {"pot": pot, "slots": slots}

static func from_save(d: Dictionary) -> Power:
	return Power.new(d.pot, d.slots)
