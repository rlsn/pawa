class_name Power
extends RefCounted
## One power: a potential (the "wand") plus an ordered row of modules.
## The casting rules follow Noita: deck -> hand -> discard, modifiers draw the next card,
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
const MIN_LOOP := 0.08           # the shortest a whole sequence can take, however hard it is refreshed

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
var _skipped: Array[int] = []    # ruled out by a condition: not drawable again until the next cast
var _since := 0.0                # time since this run through the sequence began
var _fresh := true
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
	_since += dt

func ready() -> bool:
	return wait_cast <= 0.0 and wait_rech <= 0.0

func has_cards() -> bool:
	return not (deck.is_empty() and discard.is_empty())

func cast() -> Array:
	## Fires once. Returns a shot tree, or [] when nothing could be cast.
	if deck.is_empty(): _fill()
	if deck.is_empty(): return []
	if _fresh: _since = 0.0; _fresh = false
	_rt = pot.rech * (0.7 if tidy else 1.0)
	_wrapped = false; _cd0 = false; _refresh = false; _starved = false
	_count = 0; _depth = 0; _level = 0; _plays = 0; _rec = 0; _still = false
	trace.clear()
	cond.alt = not cond.alt
	var shot := _new_shot()
	if pot.always != "": _play(shot, Mods.get_mod(pot.always), -1)
	for i in int(pot.casts): _draw(shot, false)
	discard.append_array(hand); discard.append_array(_skipped)
	hand.clear(); _skipped.clear()
	var cd: float = 0.0 if _cd0 else maxf(pot.delay + shot[3], 0.0)
	wait_cast = maxf(cd, 0.016)
	if deck.is_empty() or _wrapped:
		wait_rech = maxf(_rt, 0.0)
		rech_total = maxf(wait_rech, 0.01)
		if wait_rech < MIN_LOOP - _since: wait_cast = maxf(wait_cast, MIN_LOOP - _since)
		_fill(); _fresh = true
	if shot[1].is_empty():
		if _starved: wait_cast = maxf(wait_cast, 0.15)
		return []
	shot.resize(3); _tame(shot)
	return shot

func _tame(shot: Array) -> void:
	## Copies multiply quickly. These limits keep one cast from filling the world.
	if int(shot[0].get("fl", 0)) & Mods.F_NEWTON: shot[0]["dmul"] = shot[0].get("dmul", 1.0) * (1.0 + 0.05 * minf(Mods.recoil(shot), 60.0))
	for k in CAPS: if shot[0].has(k): shot[0][k] = minf(shot[0][k], CAPS[k]) if CAPS[k] is float else mini(int(shot[0][k]), CAPS[k])
	if shot[0].has("smul"): shot[0].smul = maxf(shot[0].smul, 0.03)
	for p in shot[1]: if p[3] != null: _tame(p[3])

func _new_shot() -> Array:
	return [{}, [], [], 0.0]     # mods, projectiles, formation, cast delay

func _draw(shot: Array, can_wrap: bool) -> void:
	var i := _take(can_wrap)
	if i >= 0: _play(shot, Mods.get_mod(slots[i]), i)

func _take(can_wrap: bool) -> int:
	## Pay for the next playable card and move it to the hand, skipping any the mana pool cannot afford.
	## As in Noita: only a draw that finds the row already empty may wrap, never one that ran out of mana on the last card.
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
		# as in Noita: everything goes back in order, so a multicast around it carries on from the start. A second one finds nothing left.
		_rt -= REFRESH; discard.append_array(hand); discard.append_array(deck); hand.clear(); deck.clear(); discard.append_array(_skipped); _skipped.clear()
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
	for _k in mini(n, deck.size()): _skipped.append(deck.pop_front())

func _drop_else() -> void:
	## The condition holds, so its Otherwise branch leaves the row at once. Left in place it would cost an extra wrap.
	var from := -1; var to := deck.size() - 1
	for k in deck.size():
		var m := Mods.get_mod(slots[deck[k]])
		if m.has("cond"): break
		if m.get("gate", "") == "else" and from < 0: from = k
		if m.get("gate", "") == "end": to = k; break
	if from >= 0: for _k in to - from + 1: _skipped.append(deck.pop_at(from))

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

func _sim() -> Power:
	var sim := Power.new(pot, slots); sim.other = other; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.rng.seed = 1; sim.reset()
	return sim

func _key() -> int: return hash([pot, slots, other, regen_mult, tidy])
var _pv := []; var _pv_key := 0
var _su := {}; var _su_key := 0

func preview() -> Array:
	## One ideal round: mana to spare, every condition true, no shuffling. Returns [{trace, delay, mana, est, n, rech?}, ...]
	if _pv_key == _key(): return _pv
	var sim := _sim()
	sim.pot = pot.duplicate(); sim.pot.mana = 1000000; sim.pot.shuffle = false; sim.mana = 1000000.0; sim._purse = pot.mana
	for k in sim.cond: sim.cond[k] = true
	sim._fill()
	var out: Array = []
	for _i in 12:
		if sim.deck.is_empty(): break
		sim.cond.alt = false     # flipped to true by the cast
		var before := sim.mana
		var tree := sim.cast()
		out.append({"trace": sim.trace.duplicate(), "delay": sim.wait_cast, "mana": before - sim.mana, "est": estimate(tree), "n": tree[1].size() if not tree.is_empty() else 0})
		if sim._fresh:
			out[-1]["rech"] = sim.wait_rech
			break
		sim.tick(sim.wait_cast); sim.mana = 1000000.0
	_pv = out; _pv_key = _key()
	return out

func sustained(secs := 20.0) -> Dictionary:
	## What holding the trigger gives per second, from a full pool: real mana, real order, conditions as they are in plain play.
	if _su_key == _key(): return _su
	var sim := _sim(); var t := 0.0; var out := {"dmg": 0.0, "heal": 0.0, "ctrl": 0.0}; var work := 0
	while t < secs and work < 2500:
		var tree := sim.cast()
		if tree.is_empty() and not sim.has_cards(): break
		work += sim.trace.size() + sim._count + 4
		if not tree.is_empty(): var e := estimate(tree); for k in out: out[k] += e[k]
		var dt := ceilf(maxf(sim.wait_cast, sim.wait_rech) * 60.0 - 0.01) / 60.0     # the trigger is read once per physics step
		sim.tick(dt); t += dt
	for k in out: out[k] /= maxf(t, 0.02)
	_su = out; _su_key = _key()
	return out

func with_pot(p: Dictionary) -> Array:
	## This power on another potential, and the modules that would no longer fit.
	var sim := Power.new(p, slots); sim.other = other; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.reset()
	return [sim, slots.slice(int(p.cap)).filter(func(s): return s != "")]

static func estimate(shot: Array) -> Dictionary:
	## Damage to one target that every part reaches, crits averaged in; healing in HP; control in seconds.
	var out := {"dmg": 0.0, "heal": 0.0, "ctrl": 0.0}
	if shot.is_empty(): return out
	var m: Dictionary = shot[0]; var mul: float = m.get("dmul", 1.0); var add: float = m.get("dmg", 0.0) + int(m.get("pay", 0)) * Mods.PAY_DMG; var size: float = m.get("size", 1.0); var fl := int(m.get("fl", 0))
	for p in shot[1]:
		var d := Mods.at(p[0]); var life: float = d.l * m.get("lmul", 1.0); var hit: float = maxf(d.d + add, 1.0) * mul if d.d > 0.0 else 0.0; var hits := 1.0; var blasts := 1.0
		if d.kind == "heal": out.heal += hit * life
		elif d.kind in ["shield", "slow"]: out.ctrl += life
		else:
			var near := life; var speed: float = d.s * m.get("smul", 1.0)
			match d.kind:      # things that keep hitting, for as long as they stay in reach of one target
				"drone": hits = life / 0.45
				"plasma": hits = maxf(minf(near, 15.0 * size / speed) / 0.33, 1.0)
				"hole": hits = maxf(minf(near, 22.0 * size / speed) / 0.25, 1.0)
				"nado": hits = maxf(minf(near, 6.2 * size / speed) / 0.22, 1.0)
				"pool": hit += maxf(hit * 0.55, 3.0) * 2.0      # two seconds in the puddle
				"zone", "boom": hits = 2.0                      # two seconds in the fire
				"cloud": hits = life / 0.5
				"well": hits = life / 0.25
				"nest": hits = life / 0.5
				"popcorn": blasts = 2.0
				"fworks": hit += 2.0 * 16.0 * mul               # two of the eight sparks
			hit *= hits
			if d.x > 0.0 or m.get("expl", 0.0) > 0.0: hit += maxf(d.xd + m.get("xdmg", 0.0) + (add if d.d <= 0.0 else 0.0), 0.0) * mul * blasts * (1.875 if fl & Mods.F_REACT else 1.0)
			if fl & Mods.F_SPEED: hit *= 1.0 + minf(speed, 200.0) * 0.01
			out.dmg += hit * (1.0 + clampf(d.cr + m.get("crit", 0.0), 0.0, 1.0) * (3.0 if fl & Mods.F_CRITX else 1.0))
		if p[3] != null: var sub := estimate(p[3]); for k in out: out[k] += sub[k] * (6.0 if d.kind == "sentry" else 1.0)
	return out

func to_save() -> Dictionary:
	return {"pot": pot, "slots": slots}

static func from_save(d: Dictionary) -> Power:
	return Power.new(d.pot, d.slots)
