class_name Power
extends RefCounted
## One power: a potential (the "wand") plus an ordered row of modules.
## The casting rules: deck -> hand -> discard, modifiers draw the next card,
## triggers open a nested shot that draws its own cards, and drawing past the end wraps.
## On purpose not like Noita: a modifier and what it leads to are paid together or not at all (_fits), and a module that
## shortens the recharge does so from anywhere in the row (_early).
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
var _cut := 0.0                  # what this cast takes off the recharge
var _early := 0.0                # what the earlier casts of this round took off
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
# what the rules did and why, for the editor. Nothing is written down in a fight.
var tell := false
var said := {}                   # slot -> {code: [how often, a value, another]}
var played := {}                 # slot -> how often it was played, copies included
var _by := -1                    # the slot whose doing this is
var _led: Array = []             # [shot, slot, what it added], this cast
var _clock: Array = []           # [slot, cast delay, recharge], this cast
var _soon: Array = []            # the same for recharge saved by the earlier casts of this round
var _cargo := {}                 # slot -> one [module, slots it took along, whether from the start of the row, why it took none] for each shot with a trigger, this cast
var _lanes := {}                 # slot -> where in the trace each of them drew: [first, how many]
var _fan: Array = []             # who copied what, this cast: [by, slots, times, whether these are repeats of one module]
var loads := {}                  # slot -> {the same as text: [how often, that part of _cargo]}

func _say(code: String, slot: int, a = 0.0, b = 0.0) -> void:
	if not tell or slot < 0: return
	if not said.has(slot): said[slot] = {}
	var n: int = said[slot][code][0] if said[slot].has(code) else 0; said[slot][code] = [n + 1, a, b]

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
	deck.clear(); discard.clear(); hand.clear(); _early = 0.0; _soon.clear(); _fresh = true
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
	_rt = pot.rech * (0.7 if tidy else 1.0); _cut = 0.0; _next.clear()
	_wrapped = false; _cd0 = false; _refresh = false; _starved = false
	_count = 0; _depth = 0; _level = 0; _plays = 0; _rec = 0; _still = false
	trace.clear(); _by = -1; _led.clear(); _clock.clear(); _cargo.clear(); _lanes.clear(); _fan.clear()
	cond.alt = not cond.alt
	var shot := _new_shot()
	if pot.always != "": _play(shot, Mods.get_mod(pot.always), -1)
	for i in int(pot.casts): _draw(shot, false)
	for k in _cargo: var all: Dictionary = loads.get_or_add(k, {}); var had: Array = all.get_or_add(str(_cargo[k]), [0, _cargo[k].duplicate()]); had[0] += 1
	discard.append_array(hand); discard.append_array(_skipped)
	hand.clear(); _skipped.clear()
	var cd: float = 0.0 if _cd0 else maxf(pot.delay + shot[3], 0.0)
	wait_cast = maxf(cd, 0.016)
	if deck.is_empty() or _wrapped:
		_rt += _early; _early = 0.0; wait_rech = maxf(_rt, 0.0)
		rech_total = maxf(wait_rech, 0.01)
		if wait_rech < MIN_LOOP - _since:
			if tell and wait_cast < MIN_LOOP - _since: for c in _clock: if c[1] < 0.0 or c[2] < 0.0 or (c[0] >= 0 and Mods.get_mod(slots[c[0]]).has("refresh")): _say("floor", c[0], MIN_LOOP)
			wait_cast = maxf(wait_cast, MIN_LOOP - _since)
		if tell: _timing(pot.delay + shot[3], true)
		_fill(); _fresh = true
	else:
		if _refresh: wait_cast = maxf(wait_cast, MIN_LOOP); if tell: for c in _clock: if c[0] >= 0 and Mods.get_mod(slots[c[0]]).has("refresh"): _say("floor", c[0], MIN_LOOP)      # starting over is no way around the shortest round
		_early += _cut
		if tell: _timing(pot.delay + shot[3], false)
	if shot[1].is_empty():
		if _starved: wait_cast = maxf(wait_cast, 0.15)
		return []
	shot.resize(3); _tame(shot)
	return shot

func _timing(delay: float, last: bool) -> void:
	## Whose delay or recharge did not change how long you wait. Both run at once after the last cast, so the shorter one is free.
	var wait := func(cd: float, rt: float) -> float: return maxf(0.0 if _cd0 else maxf(cd, 0.0), maxf(rt, 0.0) if last else 0.0)
	var now: float = wait.call(delay, _rt); var sum := {}
	for c in _clock + (_soon if last else []): var s: Array = sum.get(c[0], [0.0, 0.0]); s[0] += c[1]; s[1] += c[2]; sum[c[0]] = s
	if last: _soon.clear()
	for i in sum:
		var cd: float = sum[i][0]; var rt: float = sum[i][1]
		if absf(cd) > 0.001:
			if absf(wait.call(delay - cd, _rt) - now) > 0.001: _say("cd", i, cd)
			elif last and _rt >= maxf(delay, delay - cd) - 0.001 and _rt > 0.0: _say("cd_free" if cd > 0.0 else "cd_lost", i, cd, _rt)
			else: _say("cd_zero", i, cd)
		if absf(rt) > 0.001:
			if not last and rt < 0.0: _soon.append([i, 0.0, rt])      # settled when the row ends
			elif not last: _say("rt_skip", i, rt)
			elif absf(wait.call(delay, _rt - rt) - now) > 0.001: _say("rt", i, rt)
			else: _say("rt_free" if rt > 0.0 else "rt_lost", i, rt, maxf(delay, 0.0))

static func cap(m: Dictionary) -> void:
	for k in CAPS: if m.has(k): m[k] = minf(m[k], CAPS[k]) if CAPS[k] is float else mini(int(m[k]), CAPS[k])
func _tame(shot: Array) -> void:
	shot[0] = _limit(shot[0], shot)
	for p in shot[1]: if p[3] != null: _tame(p[3])

static func _limit(m: Dictionary, shot: Array) -> Dictionary:
	## Copies multiply quickly. These limits keep one cast from filling the world.
	if int(m.get("fl", 0)) & Mods.F_NEWTON: m["dmul"] = m.get("dmul", 1.0) * (1.0 + 0.05 * minf(Mods.recoil([m, shot[1]]), 60.0))
	cap(m)
	if m.has("smul"): m.smul = maxf(m.smul, 0.03)
	return m

func _new_shot() -> Array:
	return [{}, [], [], 0.0]     # mods, projectiles, formation, cast delay

func _draw(shot: Array, can_wrap: bool) -> void:
	var had := mana; var n := _count; var dry := _starved; _starved = false; var i := _take(can_wrap)
	if i >= 0: _play(shot, Mods.get_mod(slots[i]), i)
	if _starved and _count == n: mana = maxf(mana, had)      # it brought no shot for want of mana, so it costs nothing
	_starved = _starved or dry

func _take(can_wrap: bool) -> int:
	## Pay for the next playable card and move it to the hand, skipping any the mana pool cannot afford. A skipped modifier takes its group along.
	## Only a draw that finds the row already empty may wrap, never one that ran out of mana on the last card.
	if _still: return -1
	var skipped := false
	while true:
		if deck.is_empty():
			if skipped or not can_wrap or _refresh or discard.is_empty():      # after a Refresh the row plays once more, and no further
				if can_wrap: _say("short_mana" if skipped else ("short_once" if _refresh else "short"), _by)
				return -1
			deck.assign(_again()); discard.clear(); _next.clear(); _wrapped = true
		var i: int = deck.pop_front()
		var m := Mods.get_mod(slots[i]); var all := [i]; var cost: float = m.mana
		if not (m.mana <= mana if Mods.is_shot(m) else _fits(i)):
			if not Mods.is_shot(m): all = _pc; cost = _pk
			_starved = true; skipped = true
			for k in all:      # those from beyond the end of the row lie in the discard already
				_say("mana", k, cost, mana)
				if k == i or deck.has(k): deck.erase(k); discard.append(k)
			continue
		if m.mana < 0 and mana - m.mana > pot.mana + 0.5: _say("full", i, -m.mana, pot.mana - mana)
		mana = minf(mana - m.mana, pot.mana)
		if tell: _say("drawn", i); if _level > 0: _say("load", i, _gun)
		if _wrapped: _say("borrow", _by, i); _say("lent", i, _by)
		hand.append(i)
		trace.append([i, _level])
		return i
	return -1

# ---- can this be paid together with what it leads to?
var _next: Array[int] = []       # the order in which the row will start over
var _pq: Array = []; var _pc: Array = []; var _pm := 0.0; var _pk := 0.0; var _edge := 0      # cards ahead, cards used, mana left, mana asked, cards before the end of the row

func _again() -> Array:
	## Shuffled once and remembered, so that what was looked at is what comes.
	var mixed: bool = pot.shuffle and not tidy
	if not mixed or _next.size() != discard.size() or discard.any(func(k): return not _next.has(k)):
		_next = discard.duplicate()
		if mixed: _shuffle(_next)
		else: _next.sort()
	return _next

func _fits(i: int) -> bool:
	## A modifier without its shot would be mana for nothing, so the whole group waits: everything up to the shot, or up to the last module of a multicast.
	_pq = [i] + deck; _edge = _pq.size(); if not _refresh and not discard.is_empty(): _pq.append_array(_again())
	var rich := true; var sum := 0.0
	for k in _pq: var m := Mods.get_mod(slots[k]); sum += maxf(m.mana, 0.0); rich = rich and not m.has("burn")
	if rich and sum <= mana: return true
	_pc = []; _pm = mana; _pk = 0.0
	return _probe() != 0

func _probe() -> int:
	## Walks one group without playing it. 1: it can be paid, 0: it cannot, -1: there is nothing.
	if _pq.is_empty(): return -1
	var i: int = _pq.pop_front(); _pc.append(i); _edge -= 1; var m := Mods.get_mod(slots[i]); var can: bool = m.mana <= _pm; _pk += maxf(m.mana, 0.0)
	if can: _pm = minf(_pm - m.mana, pot.mana)
	if Mods.is_shot(m) or not _leads(m, i): return int(can)
	if m.type == Mods.T.MULTI:
		var got := false; var bad := false; var asked := _pk; var least := INF; var n: int = m.draw if m.draw > 0 else _edge
		for _i in n:
			var had := _pm; _pk = 0.0; var r := _probe()
			if r < 0: break
			if r > 0: got = true
			else: bad = true; _pm = had
			least = minf(least, _pk)
		_pk = asked + (least if least < INF else 0.0)
		return int(can and (got or not bad))
	if m.has("burn") and can: _pm -= minf(_pm, _purse if _purse > 0.0 else _pm) * m.burn
	if m.has("cond"):
		for k in _ruled_out(_pq.slice(0, maxi(_edge, 0)), cond.get(m.cond, false)): _pq.erase(k); _pc.append(k); _edge -= 1
	var then := _probe()      # walked in any case: what follows belongs to the group even when this one is too dear
	return int(can and then != 0)

func _leads(m: Dictionary, i: int) -> bool:
	## Does this module do nothing on its own and need the next one?
	if m.type == Mods.T.MOD or m.type == Mods.T.MULTI or m.has("cond") or m.has("gate"): return true
	if m.has("dup"): return _edge > 0
	if m.has("trig"): return _pq.slice(0, maxi(_edge, 0)).any(func(k): return Mods.is_shot(Mods.get_mod(slots[k])))
	if not m.has("copy"): return false
	var shots := func(l: Array) -> bool: return l.any(func(k): return Mods.is_shot(Mods.get_mod(slots[k])))
	var all: Array = range(slots.size()).filter(func(k): return _can_copy(k, i)); var mod := func(k) -> bool: return Mods.get_mod(slots[k]).type == Mods.T.MOD
	match m.copy:
		"mods": return true
		"still": return not all.any(func(k): return Mods.get_mod(slots[k]).type == Mods.T.STATIC)
		"hand": return not shots.call(hand + _pc)
		"first": return not all.is_empty() and mod.call(all[0])
		"last": return not all.is_empty() and mod.call(all[-1])
		"next2": return _pq.slice(0, maxi(_edge, 0)).filter(func(k): return _can_copy(k, i)).slice(0, 2).any(mod)
		"rand", "rand_same", "rand_mix": return all.any(mod)
		"other": return other.any(func(s): return s is String and s != "" and Mods.get_mod(s).type == Mods.T.MOD)
	return false

func _play(shot: Array, m: Dictionary, slot: int) -> void:
	_depth += 1; _plays += 1; var was := _by; if slot >= 0: _by = slot
	if _depth > MAX_DEPTH or _count >= MAX_PROJ or _plays > MAX_PLAYS:
		_say("many_shots" if _count >= MAX_PROJ else "many_plays", _by, MAX_PROJ if _count >= MAX_PROJ else MAX_PLAYS)
		_depth -= 1; _by = was
		return
	if tell: played[_by] = played.get(_by, 0) + 1; _clock.append([_by, m.cd, m.rt])
	shot[3] += m.cd
	_rt += m.rt; _cut += minf(m.rt, 0.0)
	match m.type:
		Mods.T.PROJ, Mods.T.STATIC:
			if m.get("cd0", false): _cd0 = true
			for _n in int(m.n):
				if _count >= MAX_PROJ: _say("many_shots", _by, MAX_PROJ); break
				_count += 1
				var kind: int = m.tk
				var n: int = m.tn
				if shot[0].has("_trig"):
					if _shot_ahead(): kind = shot[0]._trig if kind == 0 else kind; n += 1      # nothing left in the row to cast, nothing to trigger
					else: _say("trig_none", _trig_by)
					shot[0].erase("_trig")
				var sub = null
				if kind != 0 and _n == 0:
					sub = _new_shot()
					var gun := _gun; _gun = _by; _level += 1; var at := trace.size(); var dry := _starved; _starved = false; var again := _wrapped or deck.is_empty()
					for _i in n: _draw(sub, true)
					if tell: _load(m.i, at, again, sub[1].is_empty())
					_level -= 1; _gun = gun; _starved = _starved or dry
					sub.resize(3)
					if sub[1].is_empty(): sub = null
				elif tell and _n == 0 and _cargo.get(_by, []).any(func(q): return q[0] == m.i): _cargo[_by].append([m.i, [], false, "bare"]); _lanes[_by].append([0, 0])
				shot[1].append([m.i, kind if sub != null else 0, m.tt, sub])
		Mods.T.MOD:
			_mix(shot, m.m)
			if m.has("rnd"): _mix(shot, {"dmg": float(rng.randi_range(m.rnd[0], m.rnd[1]))})
			if m.has("burn"):
				var b: float = minf(mana, _purse if _purse > 0.0 else mana) * m.burn; mana -= b; _mix(shot, {"dmg": minf(b / 3.0, 150.0)})
			if slot >= 0: _draw(shot, true)
		Mods.T.MULTI:
			if m.has("m"): _mix(shot, m.m)
			if m.has("form"): shot[2] = m.form
			for _i in (int(m.draw) if m.draw > 0 else deck.size()): _draw(shot, true)
		Mods.T.META:
			_meta(shot, m, slot)
	_depth -= 1; _by = was

func _load(what: int, at: int, again: bool, empty: bool) -> void:
	## Writes down what a shot with a trigger took along, or why it flies without.
	if _by < 0: return
	var took := trace.slice(at).filter(func(t): return t[1] == _level).map(func(t): return t[0]); var why := ""
	if empty: why = "still" if _still else ("limit" if _count >= MAX_PROJ or _plays > MAX_PLAYS else ("no_shot" if not took.is_empty() else ("mana" if _starved else "gone")))
	_cargo.get_or_add(_by, []).append([what, took, again and not took.is_empty(), why]); _lanes.get_or_add(_by, []).append([at, trace.size() - at])

func _mix(shot: Array, add: Dictionary) -> void:
	_merge(shot[0], add); if tell and not add.is_empty(): _led.append([shot, _by, add])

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
			if cm.type == Mods.T.MOD: _mix(shot, cm.m)
			elif Mods.is_shot(cm): _play(shot, cm, -1)
	elif m.has("trig"):
		if not _still and not _shot_ahead(): _say("trig_none", _by); return
		shot[0]["_trig"] = m.trig; _trig_by = _by
		if slot >= 0: _draw(shot, true)
	elif m.has("refresh"):
		if _refresh: _say("again", _by)
		else: for i in deck: _say("cut", i, _by)
		# everything goes back in order, so a multicast around it carries on from the start. A second one finds nothing left.
		_rt -= REFRESH; discard.append_array(hand); discard.append_array(deck); hand.clear(); deck.clear(); discard.append_array(_skipped); _skipped.clear()
		if not _refresh: _refresh = true; _fill()
	elif m.has("cond"):
		if cond.get(m.cond, false): _drop_else()
		else: _skip()
		_draw(shot, true)
	elif m.has("gate"): _draw(shot, true)

var _trig_by := -1; var _gun := -1      # the module that set a trigger, and the shot whose load is being drawn

func _shot_ahead() -> bool: return deck.any(func(i): return Mods.is_shot(Mods.get_mod(slots[i])))

func _skip() -> void:
	for k in _ruled_out(deck, false): _say("cond", k, _by); deck.erase(k); _skipped.append(k)

func _drop_else() -> void:
	## The condition holds, so its Otherwise branch leaves the row at once. Left in place it would cost an extra wrap.
	for k in _ruled_out(deck, true): _say("else", k, _by); deck.erase(k); _skipped.append(k)

func _ruled_out(row: Array, holds: bool) -> Array:
	## The cards a condition takes out of the row. Failed: up to its Otherwise or End If, or just one when neither follows. Held: its Otherwise branch.
	## Another condition starts its own business, and the gates behind it belong to that one.
	var from := -1; var to := row.size() - 1
	for k in row.size():
		var m := Mods.get_mod(slots[row[k]])
		if m.has("cond"): break
		if not m.has("gate"): continue
		if not holds: return row.slice(0, k + 1)
		if m.gate == "else" and from < 0: from = k
		if m.gate == "end": to = k; break
	if not holds: return row.slice(0, 1)
	return row.slice(from, to + 1) if from >= 0 else []

func _divide(shot: Array, m: Dictionary) -> void:
	## Plays the next card several times. Divides in a row multiply, and each costs some damage.
	var times: int = m.dup; var less: float = m.less; var row := [_by]; var dry := _starved; _starved = false; var i := _take(false)      # a Divide at the end of the row finds nothing
	while i >= 0 and Mods.get_mod(slots[i]).has("dup"):
		var d := Mods.get_mod(slots[i]); row.append(i); if times * int(d.dup) > 100: _say("div_cap", i, 100)
		if tell: played[i] = played.get(i, 0) + 1; _clock.append([i, d.cd, d.rt])
		times = mini(times * int(d.dup), 100); less += d.less; shot[3] += d.cd; _rt += d.rt; _cut += minf(d.rt, 0.0); i = _take(false)
	if i < 0 and not _still:      # a copied Divide draws nothing, which says nothing about the one in the row
		for k in row: _say("div_mana" if _starved else "div_end", k)
	_starved = _starved or dry; if i < 0: return
	var t := Mods.get_mod(slots[i])
	_mix(shot, {"dmg": -less})
	if t.has("cond") or t.has("gate") or t.has("refresh") or t.has("trig"): times = 1
	for k in row: _say("times" if times > 1 else "div_one", k, times, i)
	if tell and times > 1: _fan.append([row[-1], [i], times, true])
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
		if _rec >= MAX_REC: _say("deep", _by, MAX_REC); return false
		_rec += 1; _play(shot, m, i); _rec -= 1; return false
	_play(shot, m, -1)
	return m.type == Mods.T.MOD

func _greek(shot: Array, what: String, slot: int) -> void:
	var all: Array = range(slots.size()).filter(func(i): return _can_copy(i, slot)); var pick := []; var wants := false
	if tell and _rec >= MAX_REC and slots.any(func(s): return s != "" and Mods.get_mod(s).has("copy")) and what in ["all", "first", "last", "next2", "rand", "rand_same", "rand_mix", "hand"]: _say("deep", _by, MAX_REC)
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
			_say("copies" if not from.is_empty() else "copy_none", _by, 1, -1)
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
			_say("copies" if not pick.is_empty() else "copy_none", _by, pick.size())
			if tell and _rec == 0 and not pick.is_empty(): _fan.append([_by, pick.duplicate(), 1, false])
			var was := _still; _still = true
			for i in pick: _copy(shot, i)
			_still = was; pick = []
	if what in ["first", "last", "next2", "rand", "rand_same", "rand_mix"]: _say("copies" if not pick.is_empty() else "copy_none", _by, pick.size(), pick[0] if not pick.is_empty() and (pick.size() == 1 or what == "rand_same") else -1)
	if tell and _rec == 0 and not pick.is_empty(): _fan.append([_by, pick.duplicate(), 1, false])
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
	var sim := Power.new(pot, slots); sim.other = other; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.boost = boost; sim.rng.seed = 1; sim.reset()
	return sim

var boost := {"dm": 1.0, "crit": 0.0}      # what perks and drinks add to every shot
func _key() -> int: return hash([pot, slots, other, regen_mult, tidy, boost])
var _pv := []; var _pv_key := 0
var _su := {}; var _su_key := 0
var real: Power = null           # the simulation behind sustained(), with everything it wrote down

func preview() -> Array:
	## One ideal round: mana to spare, every condition true, no shuffling. Returns [{trace, delay, mana, est, n, rech?}, ...]
	if _pv_key == _key(): return _pv
	var sim := _sim()
	sim.pot = pot.duplicate(); sim.pot.mana = 1000000; sim.pot.shuffle = false; sim.mana = 1000000.0; sim._purse = pot.mana
	for k in sim.cond: sim.cond[k] = true
	sim._fill(); sim.tell = true
	var out: Array = []
	for _i in 12:
		if sim.deck.is_empty(): break
		sim.cond.alt = false     # flipped to true by the cast
		var before := sim.mana
		var tree := sim.cast()
		out.append({"trace": sim.trace.duplicate(), "delay": sim.wait_cast, "mana": before - sim.mana, "est": est(tree), "n": tree[1].size() if not tree.is_empty() else 0, "fan": sim._fan.duplicate(true), "lanes": sim._lanes.duplicate(true), "cargo": sim._cargo.duplicate(true)})
		if sim._fresh:
			out[-1]["rech"] = sim.wait_rech
			break
		sim.tick(sim.wait_cast); sim.mana = 1000000.0
	_pv = out; _pv_key = _key()
	return out

func sustained(secs := 20.0) -> Dictionary:
	## What holding the trigger gives per second, from a full pool: real mana, real order, conditions as they are in plain play.
	## The number is always  round / time * keep: damage in one round with mana to spare, how long a round takes, and what is left of that on real mana.
	if _su_key == _key(): return _su
	real = _sim(); real.tell = true; var out := _run(real, secs, false)
	var free := out.duplicate() if out.lasts == INF and not slots.any(func(s): return s != "" and Mods.get_mod(s).has("burn")) else _run(_sim(), secs, true)      # mana that never runs short is as good as endless
	out["time"] = free.time; out["round"] = free.dmg * free.time; out["keep"] = out.dmg / free.dmg if free.dmg > 0.01 else 1.0; out["tags"] = free.tags
	var drain: float = free.mana - pot.regen * regen_mult
	if out.lasts == INF and drain > 0.01: out.lasts = maxf(pot.mana / drain, secs)
	_su = out; _su_key = _key()
	return out

const SUMS := ["dmg", "pack", "heal", "ctrl"]
static func _run(sim: Power, secs: float, free: bool) -> Dictionary:
	## Holds the trigger. free: mana never runs out. burst is what the first round does, lasts is when mana first falls short.
	var out := {"dmg": 0.0, "pack": 0.0, "heal": 0.0, "ctrl": 0.0, "burst": 0.0, "lasts": INF, "tags": {}, "mana": 0.0}; var t := 0.0; var work := 0; var rounds := 0; var end := 0.0
	if free: sim._purse = sim.pot.mana; sim.pot = sim.pot.duplicate(); sim.pot.mana = 1000000; sim.mana = 1000000.0
	while t < secs and work < 2500:
		var before := sim.mana; var tree := sim.cast()
		if tree.is_empty() and not sim.has_cards(): break
		work += sim.trace.size() + sim._count + 4; out.mana += before - sim.mana
		if sim._starved and out.lasts == INF: out.lasts = t
		if not tree.is_empty(): var e := sim.est(tree); out.tags.merge(e.tags); for k in SUMS: out[k] += e[k]
		if rounds == 0: out.burst = out.dmg
		var dt := ceilf(maxf(sim.wait_cast, sim.wait_rech) * 60.0 - 0.01) / 60.0     # the trigger is read once per physics step
		sim.tick(dt); t += dt; if free: sim.mana = 1000000.0
		if sim._fresh: rounds += 1; end = t
	for k in SUMS + ["mana"]: out[k] /= maxf(t, 0.02)
	out["time"] = end / rounds if rounds > 0 else maxf(t, 0.02)
	return out

func with_pot(p: Dictionary) -> Array:
	## This power on another potential, and the modules that would no longer fit.
	var sim := Power.new(p, slots); sim.other = other; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.boost = boost; sim.reset()
	return [sim, slots.slice(int(p.cap)).filter(func(s): return s != "")]

func est(tree: Array) -> Dictionary: return estimate(tree, boost, pot.affix)

const RANGE := 13.0              # metres to the targets
## The crowd: x to the side, y further back. The practice room sets up its group of dummies the same way.
const PACK := [Vector2(0, 0), Vector2(-2.4, 1.2), Vector2(2.4, 1.2), Vector2(0, 2.6), Vector2(0, 5.2)]
const FIST := ["swing", "whirl", "lunge", "slam"]
static func _arc(r: float, cone: float) -> float:
	## How many of the crowd one swing reaches when the first of them stands two metres in front of you.
	return maxf(PACK.filter(func(q): var at := Vector2(q.x, q.y + 2.0); return at.length() - 0.6 <= r and (cone >= 360.0 or absf(at.angle_to(Vector2(0, 1))) < deg_to_rad(cone * 0.5) + asin(0.6 / at.length()))).size(), 1.0)
const LINE := 3                  # how many of them one straight shot can go through
static func _away(k: int) -> float: return maxf(Vector2(PACK[k].x, PACK[k].y + 0.8).length() - 0.6, 0.0)      # from where the first one is hit
static func _blast(r: float) -> float:
	## Shares of a blast the whole crowd takes: all of it in the middle, 45% at the rim.
	var n := 0.0
	for k in PACK.size(): if _away(k) < r: n += lerpf(1.0, 0.45, _away(k) / r)
	return n
static func _within(r: float) -> float: return maxf(range(PACK.size()).filter(func(k): return _away(k) < r).size(), 1.0)

static func estimate(shot: Array, b := {}, af := {}) -> Dictionary:
	## dmg: to one target that every part reaches, crits averaged in. pack: to a crowd of five together. heal in HP, ctrl in seconds.
	## tags: what it also does and no number here counts. Checked against real shots in tools/test_play.gd.
	var out := {"dmg": 0.0, "pack": 0.0, "heal": 0.0, "ctrl": 0.0, "tags": {}}
	if shot.is_empty(): return out
	var m: Dictionary = shot[0]; var mul: float = m.get("dmul", 1.0) * b.get("dm", 1.0); var add: float = m.get("dmg", 0.0) + int(m.get("pay", 0)) * Mods.PAY_DMG; var size: float = m.get("size", 1.0)
	var ak: String = af.get("k", ""); var luck: float = b.get("crit", 0.0) + (0.12 if ak == "crit" else 0.0)
	for p in shot[1]:
		mul = m.get("dmul", 1.0) * b.get("dm", 1.0)
		var d := Mods.at(p[0]); var fl := int(m.get("fl", 0)) | int(d.get("fl", 0)); var life: float = d.l * m.get("lmul", 1.0); var fist: bool = d.kind in FIST
		if d.get("melee", false): mul *= 1.0 + b.get("melee", 0.0)
		var hit: float = maxf(d.d + add, 1.0) * mul if d.d > 0.0 else 0.0; var el := int(m.get("el", 0)) | int(d.e)
		var xr: float = (d.x + m.get("expl", 0.0) * (1.0 if d.x <= 0.0 else 0.5)) * size * (1.25 if ak == "size" else 1.0); var boom: float = maxf(d.xd + m.get("xdmg", 0.0) + (add if d.d <= 0.0 else 0.0), 0.0) * mul if xr > 0.0 else 0.0
		if d.kind == "heal": out.heal += hit * life
		elif d.kind in ["decoy", "again"]: out.tags[d.kind] = true
		elif d.kind in ["shield", "slow"]: out.ctrl += life; out.tags["shield" if d.kind == "shield" else "slow"] = true
		else:
			var speed: float = d.s * m.get("smul", 1.0) * (1.3 if ak == "speed" else 1.0); var here: bool = d.type == Mods.T.STATIC; var ray: bool = d.kind in ["zap", "laser"]
			var pierce: int = d.p + int(m.get("pierce", 0)); var one := hit; var all := hit; var ends := here or ray or fist or pierce == 0; var ends_all := here or ray or fist or pierce < LINE      # does it stop at a target, to split or send out thorns there?
			if ray and pierce > 0: ends = false; ends_all = pierce < LINE
			var fly := func(r: float) -> float: return maxf(minf(life, r * size / maxf(speed, 0.1)), 0.0)
			match d.kind:      # things that keep hitting, for as long as they stay in reach of one target
				"drone": one = hit * life / 0.45; all = one
				"plasma": var n: float = maxf(fly.call(15.0) / 0.33, 1.0); one = hit * (n + 1.0); all = hit * (n + 1.0) * 3.0
				"hole": var n: float = maxf(fly.call(22.0) / 0.25, 1.0); one = hit * (n + 1.0); all = one * PACK.size()
				"nado": var n: float = maxf(fly.call(6.2) / 0.22, 1.0); one = hit * (n + 1.0); all = one * PACK.size()
				"pool": var n := maxf(hit * 0.55, 3.0) * 2.0; one = hit + n; all = hit + n * _within(xr * 1.35)      # two seconds in the puddle
				"zone", "boom": one = hit * 2.0; all = one * _within(d.r * size)                                      # two seconds in the fire
				"cloud": one = hit * life / 0.5 * 1.5; all = one                                                      # it soaks them first
				"well": one = hit * life / 0.25; all = one * _within(d.r * size)
				"nest": one = hit * life / 0.5; all = one
				"swing": all = hit * _arc(d.reach * size * (1.0 + m.get("reach", 0.0)), d.cone)
				"whirl": one = hit * d.hits; all = one * _arc(d.reach * size * (1.0 + m.get("reach", 0.0)), 360.0)
				"lunge": all = hit * PACK.filter(func(q): return absf(q.x) < d.reach * size * (1.0 + m.get("reach", 0.0)) + 0.6).size()
				"slam": xr *= 1.0 + m.get("reach", 0.0)
				"flare": one = hit + maxf(hit * 0.5, 3.0) * 2.0; all = hit + maxf(hit * 0.5, 3.0) * 2.0 * _within(1.8)      # two seconds where it burns
				"fworks": one = hit + 8.0 * 16.0 * mul; all = one
				"orbital": all = hit * _blast(xr)
				_:
					if here: pass
					elif fl & Mods.F_ORBIT: one = hit * minf(1.0 + pierce, maxf(life / 0.5, 1.0)); all = one
					else: var ways := 2.0 if fl & Mods.F_BOOMER else 1.0; one = hit * minf(1.0 + pierce, ways); all = hit * minf(1.0 + pierce, LINE * ways)      # out and back share what it can go through
			if d.kind == "popcorn": one += boom * 2.0; all += boom * 6.0
			elif d.kind == "orbital":
				if fl & Mods.F_REACT: one += boom * 0.875; all += boom * 0.875 * _blast(xr)
			elif d.kind != "zone":
				var k := 1.875 if fl & Mods.F_REACT else 1.0
				one += boom * k; all += boom * k * _blast(xr)      # at the first target, whether it goes on or not
			if fl & Mods.F_GUST and d.kind in ["swing", "whirl"]: one += hit * 0.5 * d.get("hits", 1); all += hit * 0.5 * d.get("hits", 1) * LINE
			if d.has("arc"): one += boom * 0.7; all += boom * 0.7 * minf(d.arc, PACK.size())
			var bursts: bool = not ray and d.kind in ["", "ball", "nade", "roll", "boom", "tele", "fworks", "pool", "mine", "meteor", "flare"] or fist
			var parts := int(m.get("split", 0))
			if parts > 0 and bursts:
				if ends: one *= 1.0 + parts * 0.42
				if ends_all: all *= 1.0 + parts * 0.42
			if fl & Mods.F_ROOT and bursts: var thorn: float = (hit + boom) * 0.45 + 5.0 * b.get("dm", 1.0); one += thorn if ends else 0.0; all += thorn * 4.0 if ends_all else 0.0
			var links: int = d.chain + int(m.get("chain", 0))
			if links > 0 and (not here or d.kind == "cloud"): all += all * minf(links, PACK.size() - 1) * 0.6 if d.kind != "zap" or boom <= 0.0 else hit * minf(links, PACK.size() - 1) * 0.6
			if fl & Mods.F_COPY and not here: all += hit * 4.4
			var k2 := 1.0
			if fl & Mods.F_SPEED and not here and not ray and not fist: k2 *= 1.0 + minf(speed, 200.0) * 0.01
			if fl & Mods.F_FAR and not here and not ray and not fist: k2 *= 1.0 + minf(RANGE / maxf(speed, 1.0) * 1.1, 1.8)
			if fl & Mods.F_NEAR and fist: k2 *= 1.7
			if fl & Mods.F_PRINT: k2 *= 1.0 + 0.4
			if (ak == "fire" and el & 1) or (ak == "ice" and el & 2) or (ak == "zap" and el & 4) or (ak == "tox" and el & 8): k2 *= 1.3
			k2 *= 1.0 + clampf(d.cr + m.get("crit", 0.0) + luck, 0.0, 1.0) * (3.0 if fl & Mods.F_CRITX else 1.0)
			out.dmg += one * k2; out.pack += maxf(all, one) * k2
			_tag(out.tags, m, d, el, fl, here, ray)
		if p[3] != null:
			var sub := estimate(p[3], b, af); out.tags.merge(sub.tags)
			for k in SUMS: out[k] += sub[k] * (6.0 if d.kind == "sentry" else 1.0)
	return out

static func _tag(t: Dictionary, m: Dictionary, d: Dictionary, el: int, fl: int, here: bool, ray: bool) -> void:
	for q in [[Mods.FIRE, "burn"], [Mods.ICE, "chill"], [Mods.TOX, "poison"], [Mods.WET, "wet"], [Mods.OIL, "oil"]]: if el & q[0]: t[q[1]] = true
	var fist: bool = d.kind in FIST
	if d.b + int(m.get("bounce", 0)) > 0 and not here and not fist: t["bounce"] = true
	if not here and not ray and not fist and (d.home > 0.0 or m.get("home", 0.0) > 0.0 or fl & Mods.F_AUTOAIM): t["home"] = true
	if m.get("kb", 0.0) > 0.0 or d.k >= 8.0: t["push"] = true
	if m.get("steal", 0.0) > 0.0: t["steal"] = true
	if d.kind in ["blink", "tele", "lift", "lunge"]: t["move"] = true
	if d.kind == "flare": t["light"] = true
	if d.get("parry", false): t["parry"] = true
	if fl & Mods.F_NEAR and not fist: t["close"] = true
	if fl & Mods.F_PUNCH and d.get("melee", false): t["stamps"] = true
	if fl & Mods.F_GREASE and d.get("melee", false): t["manaback"] = true
	if d.kind == "wxask": t["storm"] = true
	if fl & Mods.F_WX: t["weather"] = true
	if d.kind in ["well", "hole"]: t["pull"] = true
	if m.get("tr", 0) and not here and not ray and not fist: t["trail"] = true
	if fl & Mods.F_PHASE and not here and not ray and not fist: t["phase"] = true
	if fl & (Mods.F_CRITWET | Mods.F_CRITBURN | Mods.F_CRITOIL | Mods.F_CRITICE | Mods.F_CRITTOX): t["critif"] = true
	if fl & (Mods.F_REAP | Mods.F_SHATTER | Mods.F_OPEN): t["sometimes"] = true
	if fist or fl & Mods.F_ORBIT or (not here and not ray and d.type == Mods.T.PROJ and d.s * m.get("smul", 1.0) * d.l * m.get("lmul", 1.0) < 9.0): t["near"] = true

func to_save() -> Dictionary:
	return {"pot": pot, "slots": slots}

static func from_save(d: Dictionary) -> Power:
	return Power.new(d.pot, d.slots)
