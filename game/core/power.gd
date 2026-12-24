class_name Power
extends RefCounted
## One power: a potential (the "wand") plus an ordered row of modules.
## The casting rules: deck -> hand -> discard, modifiers draw the next card,
## triggers open a nested shot that draws its own cards, and drawing past the end wraps.
## On purpose not like Noita: a module and what it leads to are one group (_probe). It is paid together or not at all, and a
## condition that fails takes all of it out. Every module's recharge counts from anywhere in the row (_early), whatever
## stands last goes on at the start of the row, and Everyone, Now stays inside it (_sealed).
##
## A cast returns a shot tree:  shot = [mods:Dictionary, projectiles:Array, formation:Array]
##                              projectile = [module_index, trigger_kind, trigger_delay, shot|null, (less damage, for copies)]
##
## The plain rules (plain = true) are a trial for the practice room: still from left to right, but with one cooldown, no
## way back to the start of the row, modifiers that only reach the shots to their right, and copies that cost a share of
## the damage and no time. There every projectile carries modifiers of its own:
##                              projectile = [module_index, trigger_kind, trigger_delay, shot|null, 0.0, mods, share of the damage]

const MAX_PROJ := 64
const MAX_DEPTH := 40
const MAX_PLAYS := 400           # modules one cast may play, copies included
const MAX_REC := 2               # how deep copies may copy copies
const CAPS := {"dmul": 60.0, "size": 4.0, "smul": 8.0, "lmul": 12.0, "expl": 14.0, "split": 9, "chain": 12, "steal": 0.4, "bounce": 60, "crit": 3.0, "rec": 60.0}
const REFRESH := 0.42            # seconds Refresh takes off a recharge it could not prevent
const MIN_LOOP := 0.08           # the shortest a whole sequence can take, however hard it is refreshed
const PLAIN_RECH := 0.15         # plain rules: how much of a core's recharge goes into the one cooldown after every cast. Chosen so that an average build is as strong as before
const PLAIN_MOD := 0.4           # and how much of a module's
const PLAIN_SAW := -0.12         # what "no cast delay" is worth there
const SHARE := {2: 0.75, 3: 0.65, 4: 0.55, 10: 0.35}      # and what each of so many copies keeps of the damage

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
var plain := false               # the plain rules, see above
var tidy := false                # Filing System: never shuffled, quicker to recharge
var other: Array = []            # the other power's slots, for Cross-Promotion
var cond := {"low": false, "air": false, "mob": false, "swarm": false}
var live := {}                   # the practice room forecasts with the conditions as they are right now

# per-cast scratch
var _rt := 0.0
var _cut := 0.0                  # what the modules of this cast do to the recharge
var _early := 0.0                # and those of the earlier casts of this round
var _alt := {}                   # slot of an Every Other -> whether it held the last time it was asked
var _sealed := false             # inside Everyone, Now: nothing comes from the start of the row
var _wrapped := false
var _cd0 := false
var _refresh := false
var _redo := -1                  # plain rules: whose doing it is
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
var _soon: Array = []            # the same for the earlier casts of this round, which only count at the end of the row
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
	deck.clear(); discard.clear(); hand.clear(); _early = 0.0; _soon.clear(); _alt.clear(); _fresh = true
	_fill()

func _fill() -> void:
	deck.clear()
	discard.clear()
	for i in slots.size():
		if slots[i] != "" and Mods.get_mod(slots[i]).type != Mods.T.PASSIVE: deck.append(i)
	if pot.shuffle and not tidy: _shuffle(deck)

var even := false                # a forecast: the same modules give the same number, wherever they lie
func _shuffle(a: Array[int]) -> void:
	if even: a.sort_custom(func(x, y): return slots[x] < slots[y] or slots[x] == slots[y] and x < y)
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t := a[i]; a[i] = a[j]; a[j] = t

func said_no() -> bool: return slots.any(func(s): return s != "" and Mods.get_mod(s).has("cond"))      # an empty cast is most likely a condition that did not hold

func tick(dt: float) -> void:
	mana = minf(mana + pot.regen * regen_mult * dt, pot.mana)
	wait_cast = maxf(wait_cast - dt, 0.0)
	wait_rech = maxf(wait_rech - dt, 0.0)
	_since += dt

func ready() -> bool:
	return wait_cast <= 0.0 and wait_rech <= 0.0

func has_cards() -> bool:
	return not (deck.is_empty() and discard.is_empty())

static func cool(cd: float, rt: float) -> float: return cd + PLAIN_RECH * rt      # the one cooldown of a core
static func mod_cool(m: Dictionary) -> float: return m.cd + PLAIN_MOD * m.rt + (PLAIN_SAW if m.get("cd0", false) else 0.0)
static func mods_of(shot: Array, e: Array) -> Dictionary: return e[5] if e.size() > 5 else shot[0]      # what changes this projectile

func cast() -> Array:
	## Fires once. Returns a shot tree, or [] when nothing could be cast.
	if deck.is_empty(): _fill()
	if deck.is_empty(): return []
	if _fresh: _since = 0.0; _fresh = false
	_rt = pot.rech * (0.7 if tidy else 1.0); _cut = 0.0; _next.clear()
	_wrapped = false; _cd0 = false; _refresh = false; _starved = false
	_count = 0; _depth = 0; _level = 0; _plays = 0; _rec = 0; _still = false; _sealed = plain; var pool := mana
	if plain: _rt = cool(pot.delay, _rt)
	trace.clear(); _by = -1; _led.clear(); _clock.clear(); _cargo.clear(); _lanes.clear(); _fan.clear()
	var shot := _new_shot()
	if pot.always != "": _play(shot, Mods.get_mod(pot.always), -1)
	for i in int(pot.casts): _draw(shot, false)
	for k in _cargo: var all: Dictionary = loads.get_or_add(k, {}); var had: Array = all.get_or_add(str(_cargo[k]), [0, _cargo[k].duplicate()]); had[0] += 1
	discard.append_array(hand); discard.append_array(_skipped)
	hand.clear(); _skipped.clear()
	if deck.all(func(i): return Mods.get_mod(slots[i]).has("gate")): discard.append_array(deck); deck.clear()      # a mark at the end is not worth a cast of its own
	if plain: return _finish(shot, pool)
	var cd: float = 0.0 if _cd0 else maxf(pot.delay + shot[3], 0.0)
	wait_cast = maxf(cd, FASTEST)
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
	return _done(shot)

func _done(shot: Array) -> Array:
	shot.resize(3); _slim = pow(_count / crowd[0], -crowd[1]) if _count > crowd[0] else 1.0; _tame(shot)
	if _slim < 1.0: _say("thin", _full, _count, 100.0 * _slim)
	return shot

func _finish(shot: Array, pool: float) -> Array:
	## Plain rules: one cooldown after every cast, wherever in the row it stopped. A cast that brings nothing costs nothing.
	_trim(); _loose(shot); var none: bool = shot[1].is_empty()
	if none: mana = pool
	wait_cast = FASTEST; wait_rech = 0.15 if none else maxf(_rt, MIN_LOOP); rech_total = maxf(wait_rech, 0.01)
	if tell and not none:
		var sum := {}; for c in _clock: sum[c[0]] = sum.get(c[0], 0.0) + c[1]
		for i in sum:
			if absf(maxf(_rt - sum[i], MIN_LOOP) - wait_rech) > 0.001: _say("cd", i, sum[i])
			elif sum[i] < 0.0: _say("cool_min", i, MIN_LOOP)
	if _refresh: for i in deck: _say("cut", i, _redo); discard.append(i)
	if deck.is_empty() or _refresh: _fill(); _fresh = true
	return [] if none else _done(shot)

func _loose(shot: Array) -> void:
	## Plain rules: what still waits for a shot when the cast is over has found none.
	for k in shot[0].get("_dup", [0, 0.0, []])[2]: _say("div_mana" if _starved else "div_end", k)
	shot[0].erase("_dup"); shot[0].erase("_trig")

func _makes(i: int) -> bool:
	## Can this module bring a shot?
	var m := Mods.get_mod(slots[i]); return Mods.is_shot(m) or m.has("cross") or m.get("copy", "mods") != "mods"

func _trim() -> void:
	## Plain rules: what has no shot to its right is left out. It costs nothing and takes no turn.
	var last := -1; for k in deck.size(): if _makes(deck[k]): last = k
	for k in range(deck.size() - 1, last, -1):
		var i := deck[k]; if last >= 0 and Mods.get_mod(slots[i]).has("gate"): continue      # it may belong to a condition further left
		deck.remove_at(k); discard.append(i); _say("tail", i)

## Diminishing returns. Copies of copies multiply each other, and without these the best builds end up a thousand times
## stronger than good ones.
const FASTEST := 0.0499              # twenty casts a second. A hair under 0.05, or rounding makes it wait one step longer
static var crowd := [10.0, 0.7]      # beyond this many shots in one cast, pellets included, each is a little weaker
static var _slim := 1.0               # what that leaves of each, for the cast made last
var _full := -1                      # whose shot was the first beyond it
static var heavy := [500.0, 0.4]     # beyond this much damage in one hit, only this power of the excess counts
## What is heavy by nature may go to five times its own damage first.
static func soft(d: float, own := 0.0) -> float: var h := maxf(heavy[0], own * 5.0); return d if d <= h else h * pow(d / h, heavy[1])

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
			if not last: _soon.append([i, 0.0, rt])      # settled when the row ends
			elif absf(wait.call(delay, _rt - rt) - now) > 0.001: _say("rt", i, rt)
			else: _say("rt_free" if rt > 0.0 else "rt_lost", i, rt, maxf(delay, 0.0))

static func cap(m: Dictionary) -> void:
	for k in CAPS: if m.has(k): m[k] = minf(m[k], CAPS[k]) if CAPS[k] is float else mini(int(m[k]), CAPS[k])
func _tame(shot: Array) -> void:
	shot[0] = _limit(shot[0], shot)
	for p in shot[1]:
		if p.size() == 8: continue      # a copy of one that was here already
		if p.size() > 5: p[5]["dmul"] = p[5].get("dmul", 1.0) * p[6]; p[5] = _limit(p[5], shot); p.append(true)
		if p[3] != null: _tame(p[3])

static func _limit(m: Dictionary, shot: Array) -> Dictionary:
	## Copies multiply quickly. These limits keep one cast from filling the world.
	if int(m.get("fl", 0)) & Mods.F_NEWTON: m["dmul"] = m.get("dmul", 1.0) * (1.0 + 0.05 * minf(Mods.recoil([m, shot[1]]), 60.0))
	cap(m)
	if m.has("smul"): m.smul = maxf(m.smul, 0.03)
	if _slim < 1.0: m["dmul"] = m.get("dmul", 1.0) * _slim
	return m

func _new_shot() -> Array:
	return [{}, [], [], 0.0]     # mods, projectiles, formation, cast delay

func _draw(shot: Array, can_wrap: bool) -> void:
	if plain:
		if _still: return
		_trim()
		if deck.is_empty():
			if can_wrap and _by >= 0 and Mods.get_mod(slots[_by]).get("draw", 1) > 0: _say("short", _by)
			return
	var rt := _rt; var had := mana; var n := _count; var dry := _starved; _starved = false; var i := _take(can_wrap, shot[0].has("_trig"))
	if i >= 0 and plain: var c := mod_cool(Mods.get_mod(slots[i])); _rt += c; if tell: _clock.append([i, c, 0.0])      # copies take no time, so it is counted here
	if i >= 0: _play(shot, Mods.get_mod(slots[i]), i)
	if plain and _starved and _count == n: _rt = rt
	if _starved and _count == n: mana = maxf(mana, had)      # it brought no shot for want of mana, so it costs nothing
	_starved = _starved or dry

func _take(can_wrap: bool, primed := false) -> int:
	## Pay for the next playable card and move it to the hand, skipping any the mana pool cannot afford. A skipped modifier takes its group along.
	## Only a draw that finds the row already empty may wrap, never one that ran out of mana on the last card.
	if _still: return -1
	var skipped := false; var inside := can_wrap and _sealed; can_wrap = can_wrap and not _sealed
	while true:
		if deck.is_empty():
			if skipped or not can_wrap or _refresh or discard.is_empty():      # after a Refresh the row plays once more, and no further
				if can_wrap or (inside and skipped): _say("short_mana" if skipped else ("short_once" if _refresh else "short"), _by)
				return -1
			deck.assign(_again()); discard.clear(); _next.clear(); _wrapped = true
		var i: int = deck.pop_front()
		var m := Mods.get_mod(slots[i]); var all := [i]; var cost: float = m.mana
		if m.has("gate"): hand.append(i); _say("drawn", i); continue      # only a mark: it takes nobody's turn
		var alone: bool = Mods.is_shot(m) and m.tk == 0 and not primed
		if not (m.mana <= mana if alone else _fits(i, primed)):
			if not alone: all = _pc; cost = _pk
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
var _pt := false; var _pn := 1; var _flat := false      # an added trigger is waiting for its shot, how often the next card is copied, and: only count the cards

func _again() -> Array:
	## Shuffled once and remembered, so that what was looked at is what comes.
	var mixed: bool = pot.shuffle and not tidy
	if not mixed or _next.size() != discard.size() or discard.any(func(k): return not _next.has(k)):
		_next = discard.duplicate()
		if mixed: _shuffle(_next)
		else: _next.sort()
	return _next

func _fits(i: int, primed: bool) -> bool:
	## A modifier without its shot, or a trigger with nothing to set off, would be mana for nothing, so the whole group waits: everything up to the shot and what that one sets off, or up to the last module of a multicast.
	_pq = [i] + deck; _edge = _pq.size(); if not _refresh and not _sealed and not discard.is_empty(): _pq.append_array(_again())
	var rich := true; var sum := 0.0
	for k in _pq: var m := Mods.get_mod(slots[k]); sum += maxf(m.mana, 0.0); rich = rich and not m.has("burn")
	if rich and sum <= mana: return true
	_pc = []; _pm = mana; _pk = 0.0; _pt = primed; _pn = 1
	return _probe() != 0

func _group(row: Array) -> Array:
	## The first module of a row and everything it leads to, whatever it costs. Conditions inside keep their own cards.
	var was := [_pq, _pc, _pm, _pk, _edge, _pt, _pn, _flat]
	_pq = row.duplicate(); _pc = []; _pm = INF; _pk = 0.0; _edge = row.size(); _pt = false; _pn = 1; _flat = true; _probe(); var out := _pc
	_pq = was[0]; _pc = was[1]; _pm = was[2]; _pk = was[3]; _edge = was[4]; _pt = was[5]; _pn = was[6]; _flat = was[7]
	return out

func next_cost() -> float:
	## The mana the next cast needs before anything comes out. Zero when nobody can know, because the row is shuffled.
	if deck.is_empty() or pot.shuffle and not tidy: return 0.0
	var was := [_pq, _pc, _pm, _pk, _edge, _pt, _pn, _flat]; var back: Array = discard.duplicate(); back.sort()
	_pq = deck.duplicate(); _edge = _pq.size(); if not plain: _pq.append_array(back)
	_pc = []; _pm = 1e9; _pk = 0.0; _pt = false; _pn = 1; _flat = false; _probe(); var out := _pk
	_pq = was[0]; _pc = was[1]; _pm = was[2]; _pk = was[3]; _edge = was[4]; _pt = was[5]; _pn = was[6]; _flat = was[7]
	return out

func _several(n: int, can: bool) -> int:
	## The same for a module that draws several: it can go ahead when at least one of them can be paid, or none is there.
	var got := false; var bad := false; var asked := _pk; var least := INF
	for _i in n:
		var had := _pm; _pk = 0.0; var r := _probe()
		if r < 0: break
		if r > 0: got = true
		else: bad = true; _pm = had
		least = minf(least, _pk)
	_pk = asked + (least if least < INF else 0.0)
	return int(can and (got or not bad))

func _probe() -> int:
	## Walks one group without playing it. 1: it can be paid, 0: it cannot, -1: there is nothing.
	while not _pq.is_empty() and Mods.get_mod(slots[_pq[0]]).has("gate"): _pc.append(_pq.pop_front()); _edge -= 1
	if _pq.is_empty(): return -1
	var times := _pn; _pn = 1
	var i: int = _pq.pop_front(); _pc.append(i); _edge -= 1; var m := Mods.get_mod(slots[i]); var can: bool = m.mana <= _pm; _pk += maxf(m.mana, 0.0)
	if can: _pm = minf(_pm - m.mana, pot.mana)
	if Mods.is_shot(m):
		var n: int = m.tn * times if m.tk != 0 else 0; if _pt and _pq.any(func(k): return Mods.is_shot(Mods.get_mod(slots[k]))): n += 1      # an added trigger is for the first one
		_pt = false; if n == 0: return int(can)
		var then := _several(n, can); _pt = false; return then
	if not _leads(m, i): return int(can)
	if m.type == Mods.T.MULTI:
		if m.draw > 0: return _several(m.draw * times, can)
		var tail := _pq.slice(maxi(_edge, 0)); _pq = _pq.slice(0, maxi(_edge, 0)); var then := _several(_pq.size(), can); _pq.append_array(tail); return then
	if m.has("dup") and not plain: _pn = mini(times * int(m.dup), 100)
	if m.has("trig"): _pt = true
	if m.has("burn") and can: _pm -= minf(_pm, _purse if _purse > 0.0 else _pm) * m.burn
	if m.has("cond"):
		var row := _pq.slice(0, maxi(_edge, 0)); var out := _block(row) if _flat else _ruled_out(row, _holds(m, i))
		for k in out: _pq.erase(k); _pc.append(k); _edge -= 1
		if _flat and not out.is_empty(): return int(can)
	var then := _probe()      # walked in any case: what follows belongs to the group even when this one is too dear
	return int(can and then != 0)

func _leads(m: Dictionary, i: int) -> bool:
	## Does this module do nothing on its own and need the next one?
	if m.type == Mods.T.MOD or m.type == Mods.T.MULTI or m.has("cond") or m.has("gate"): return true
	if m.has("dup"): return not _pq.is_empty()
	if m.has("trig"): return _pq.any(func(k): return Mods.is_shot(Mods.get_mod(slots[k])))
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
	if tell: played[_by] = played.get(_by, 0) + 1; if not plain: _clock.append([_by, m.cd, m.rt])
	if not plain: shot[3] += m.cd; _rt += m.rt; _cut += m.rt
	match m.type:
		Mods.T.PROJ, Mods.T.STATIC:
			if m.get("cd0", false): _cd0 = true
			var many: Array = shot[0].get("_dup", []); shot[0].erase("_dup"); var from: int = shot[1].size()
			for _n in int(m.n):
				if _count >= MAX_PROJ: _say("many_shots", _by, MAX_PROJ); break
				_count += 1; if _count == int(crowd[0]) + 1: _full = _by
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
					if plain: _loose(sub)
					if sub[1].is_empty(): sub = null
				elif tell and _n == 0 and _cargo.get(_by, []).any(func(q): return q[0] == m.i): _cargo[_by].append([m.i, [], false, "bare"]); _lanes[_by].append([0, 0])
				shot[1].append([m.i, kind if sub != null else 0, m.tt, sub])
				if plain: shot[1][-1].append_array([0.0, shot[0].duplicate(), 1.0])      # only what stands to its left
			if not many.is_empty(): _repeat(shot, from, many)
		Mods.T.MOD:
			_mix(shot, m.m)
			if m.has("rnd"): _mix(shot, {"dmg": float(rng.randi_range(m.rnd[0], m.rnd[1]))})
			if m.has("burn"):
				var b: float = minf(mana, _purse if _purse > 0.0 else mana) * m.burn; mana -= b; _mix(shot, {"dmg": minf(b / 3.0, 150.0)})
			if slot >= 0: _draw(shot, true)
		Mods.T.MULTI:
			if m.has("m"): _mix(shot, m.m)
			if m.has("form"): shot[2] = m.form
			var was_in := _sealed; if m.draw <= 0: _sealed = true
			for _i in (int(m.draw) if m.draw > 0 else deck.size()): _draw(shot, true)
			_sealed = was_in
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
	_merge(shot[0], add); if tell and not add.is_empty(): _led.append([shot, _by, add, shot[1].size()])

func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if k in Mods.MUL_KEYS: a[k] = a.get(k, 1.0) * b[k]
		elif k in Mods.OR_KEYS: a[k] = a.get(k, 0) | b[k]
		else: a[k] = a.get(k, 0) + b[k]

func _meta(shot: Array, m: Dictionary, slot: int) -> void:
	if m.has("dup") and plain:
		if not _still: _trim(); if deck.is_empty(): _say("div_end", _by); return
		var d: Array = shot[0].get_or_add("_dup", [1, 1.0, []]); d[0] = mini(d[0] * int(m.dup), MAX_PROJ); d[1] *= SHARE[int(m.dup)]; d[2].append(_by)
		if slot >= 0: _draw(shot, true)
	elif m.has("dup"): _divide(shot, m)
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
	elif m.has("refresh") and plain:
		# quicker, and after this cast the row starts over
		if _refresh: _say("again", _by)
		else: _refresh = true; _redo = _by; _rt -= REFRESH; if tell: _clock.append([_by, -REFRESH, 0.0])
		if slot >= 0: _draw(shot, true)
	elif m.has("refresh"):
		if _refresh: _say("again", _by)
		else: for i in deck: _say("cut", i, _by)
		# everything goes back in order, so a multicast around it carries on from the start. A second one finds nothing left.
		if not _refresh or _count > 0: _rt -= REFRESH; discard.append_array(hand); discard.append_array(deck); hand.clear(); deck.clear(); discard.append_array(_skipped); _skipped.clear()
		if not _refresh: _refresh = true; _early = 0.0; _soon.clear(); _fill()
		if _count == 0 and slot >= 0: _draw(shot, false)      # a cast that has brought nothing yet goes straight on
	elif m.has("cond"):
		var holds := _holds(m, slot); if m.cond == "alt": _alt[slot] = holds      # asked and answered: only now does it take turns
		if holds: _drop_else()
		else: _skip()
		_draw(shot, true)
	elif m.has("gate"): _draw(shot, true)

var _trig_by := -1; var _gun := -1      # the module that set a trigger, and the shot whose load is being drawn

func _shot_ahead() -> bool: return (deck + (discard if not _refresh and not _sealed else [])).any(func(i): return Mods.is_shot(Mods.get_mod(slots[i])))
func _holds(m: Dictionary, slot: int) -> bool: return not _alt.get(slot, false) if m.cond == "alt" else cond.get(m.cond, false)

func _skip() -> void:
	for k in _ruled_out(deck, false): _say("cond" if not Mods.get_mod(slots[k]).has("gate") else "paired", k, _by); deck.erase(k); _skipped.append(k)

func _drop_else() -> void:
	## The condition holds, so its Otherwise branch leaves the row at once. Left in place it would cost an extra wrap.
	for k in _ruled_out(deck, true): _say("else" if not Mods.get_mod(slots[k]).has("gate") else "paired", k, _by); deck.erase(k); _skipped.append(k)

func _block(row: Array) -> Array:
	## Both branches of a condition, when it has any.
	var last := -1
	for k in row.size():
		var m := Mods.get_mod(slots[row[k]])
		if m.has("cond"): break
		if m.get("gate", "") == "end": return row.slice(0, k + 1)
		if m.has("gate"): last = row.size()
	return row.slice(0, maxi(last, 0))

func _ruled_out(row: Array, holds: bool) -> Array:
	## The cards a condition takes out of the row. Failed: up to its Otherwise or End If, or the next module with all it leads to when neither follows. Held: its Otherwise branch and its End If.
	## Another condition starts its own business, and the gates behind it belong to that one.
	var from := -1; var to := row.size() - 1
	for k in row.size():
		var m := Mods.get_mod(slots[row[k]])
		if m.has("cond"): break
		if not m.has("gate"): continue
		if not holds: return row.slice(0, k + 1)
		if m.gate == "else" and from < 0: from = k
		if m.gate == "end": to = k; return row.slice(from if from >= 0 else k, k + 1)
	if not holds: return _group(row)
	return row.slice(from, to + 1) if from >= 0 else []

func _divide(shot: Array, m: Dictionary) -> void:
	## Plays the next card several times. Divides in a row multiply, and each costs some damage.
	var times: int = m.dup; var less: float = m.less; var row := [_by]; var dry := _starved; _starved = false; var primed: bool = shot[0].has("_trig"); var i := _take(true, primed); var from: int = shot[1].size()
	while i >= 0 and Mods.get_mod(slots[i]).has("dup"):
		var d := Mods.get_mod(slots[i]); row.append(i); if times * int(d.dup) > 100: _say("div_cap", i, 100)
		if tell: played[i] = played.get(i, 0) + 1; _clock.append([i, d.cd, d.rt])
		times = mini(times * int(d.dup), 100); less += d.less; shot[3] += d.cd; _rt += d.rt; _cut += d.rt; i = _take(true, primed)
	if i < 0 and not _still:      # a copied Divide draws nothing, which says nothing about the one in the row
		for k in row: _say("div_mana" if _starved else "div_end", k)
	_starved = _starved or dry; if i < 0: return
	var t := Mods.get_mod(slots[i])
	if t.has("cond") or t.has("gate") or t.has("refresh") or t.has("trig"): times = 1
	for k in row: _say("times" if times > 1 else "div_one", k, times, i)
	if tell and times > 1: _fan.append([row[-1], [i], times, true])
	if t.type == Mods.T.MOD: for _k in times - 1: _play(shot, t, -1)
	elif t.type == Mods.T.META: for _k in times - 1: _copy(shot, i)
	else: for _k in times - 1: _play(shot, t, i)
	_play(shot, t, i)
	for q in shot[1].slice(from):      # only what was copied pays for it
		if q.size() > 4: q[4] += less
		else: q.append(less)

func _repeat(shot: Array, from: int, many: Array) -> void:
	## Plain rules: the shot that was just added comes out several times, with everything it carries, each at a share of its damage.
	var made: Array = shot[1].slice(from); if made.is_empty(): return
	for q in made: _keep_share(q, many[1])
	for k in many[2]: _say("times", k, many[0], _by)
	if tell and _rec == 0 and _by >= 0: _fan.append([many[2][-1], [_by], many[0], true])
	for _k in many[0] - 1: for q in made:
		var n := _weight(q); if _count + n > MAX_PROJ: _say("many_shots", many[2][-1], MAX_PROJ); return
		if _count <= int(crowd[0]) and _count + n > int(crowd[0]): _full = _by
		_count += n; shot[1].append(q)

static func _weight(q: Array) -> int: return 1 + (q[3][1].reduce(func(n, e): return n + _weight(e), 0) if q[3] != null else 0)
static func _keep_share(q: Array, k: float) -> void:
	q[6] *= k; if q[3] != null: for e in q[3][1]: if not e.is_empty(): _keep_share(e, k)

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
	var sim := Power.new(pot, slots); sim.other = other; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.plain = plain; sim.boost = boost; sim.rng.seed = 1; sim.even = true; sim.cond.merge(live, true); sim.live = live; sim.reset()
	return sim

var boost := {"dm": 1.0, "crit": 0.0}      # what perks and drinks add to every shot
func _key() -> int: return hash([pot, slots, other, regen_mult, tidy, boost, live, plain])
var _pv := []; var _pv_key := 0
var _su := {}; var _su_key := 0
var rounds := 0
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
		sim._alt.clear()
		var before := sim.mana
		var tree := sim.cast()
		out.append({"trace": sim.trace.duplicate(), "delay": maxf(sim.wait_cast, sim.wait_rech) if plain else sim.wait_cast, "mana": before - sim.mana, "est": est(tree), "plain": _plain(tree), "n": tree[1].size() if not tree.is_empty() else 0, "fan": sim._fan.duplicate(true), "lanes": sim._lanes.duplicate(true), "cargo": sim._cargo.duplicate(true)})
		if sim._fresh:
			if not plain: out[-1]["rech"] = sim.wait_rech
			break
		sim.tick(out[-1].delay); sim.mana = 1000000.0
	_pv = out; _pv_key = _key()
	return out

func sustained(secs := 20.0) -> Dictionary:
	## What holding the trigger gives per second, from a full pool: real mana, real order, conditions as they are in plain play.
	## The number is always  round / time * keep: damage in one round with mana to spare, how long a round takes, and what is left of that on real mana.
	if _su_key == _key(): return _su
	real = _sim(); real.tell = true; var out := _run(real, secs, false)
	var free := out.duplicate() if out.lasts == INF and not slots.any(func(s): return s != "" and Mods.get_mod(s).has("burn")) else _run(_sim(), secs, true)      # mana that never runs short is as good as endless
	if free.dmg < 0.01 and out.dmg > 0.01: free = out.duplicate()      # with mana to spare the row takes another way
	out["time"] = free.time; out["round"] = free.dmg * free.time; out["keep"] = out.dmg / free.dmg if free.dmg > 0.01 else 1.0; out["tags"] = free.tags
	var drain: float = free.mana - pot.regen * regen_mult; out["spend"] = free.mana; out["big"] = real.said.values().any(func(s): return s.has("mana") and s.mana[1] > pot.mana)
	if out.lasts == INF and drain > 0.01: out.lasts = maxf(pot.mana / drain, secs)
	_su = out; _su_key = _key()
	return out

const SUMS := ["dmg", "pack", "heal", "ctrl"]
static func _run(sim: Power, secs: float, free: bool) -> Dictionary:
	## Holds the trigger. free: mana never runs out. burst is what the first round does, lasts is when mana first falls short.
	var out := {"dmg": 0.0, "pack": 0.0, "heal": 0.0, "ctrl": 0.0, "burst": 0.0, "lasts": INF, "tags": {}, "mana": 0.0}; var t := 0.0; var work := 0; var rounds := 0; var end := 0.0; var full := {}      # whole rounds only, or the same modules in another order would differ by what the last one cut off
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
		if sim._fresh or (sim._refresh and not sim.plain): rounds += 1; end = t; for k in SUMS + ["mana"]: full[k] = out[k]
	for k in SUMS + ["mana"]: out[k] = full[k] / maxf(end, 0.02) if rounds > 0 else out[k] / maxf(t, 0.02)
	sim.rounds = rounds
	out["time"] = end / rounds if rounds > 0 else maxf(t, 0.02)
	return out

func with_pot(p: Dictionary) -> Array:
	## This power on another potential, and the modules that would no longer fit.
	var sim := Power.new(p, slots); sim.other = other; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.plain = plain; sim.boost = boost; sim.reset()
	return [sim, slots.slice(int(p.cap)).filter(func(s): return s != "")]

func est(tree: Array) -> Dictionary: return estimate(tree, boost, pot.affix)

const RANGE := 13.0              # metres to the targets
## The crowd: x to the side, y further back. The practice room sets up its group of dummies the same way.
const PACK := [Vector2(0, 0), Vector2(-2.4, 1.2), Vector2(2.4, 1.2), Vector2(0, 2.6), Vector2(0, 5.2)]
const FIST := ["swing", "whirl", "lunge", "slam"]
static func _arc(r: float, cone: float) -> float:
	## How many of the crowd one swing reaches when the first of them stands two metres in front of you.
	return maxf(PACK.filter(func(q): var at := Vector2(q.x, q.y + 2.0); return at.length() - 0.6 <= r and (cone >= 360.0 or absf(at.angle_to(Vector2(0, 1))) < deg_to_rad(cone * 0.5) + asin(0.6 / at.length()))).size(), 1.0)
const SPARK := 0.25              # what each of the eight sparks of Fireworks takes of the added damage
const LINE := 3                  # how many of them one straight shot can go through
static func _away(k: int) -> float: return maxf(Vector2(PACK[k].x, PACK[k].y + 0.8).length() - 0.6, 0.0)      # from where the first one is hit
static func _blast(r: float) -> float:
	## Shares of a blast the whole crowd takes: all of it in the middle, 45% at the rim.
	var n := 0.0
	for k in PACK.size(): if _away(k) < r: n += lerpf(1.0, 0.45, _away(k) / r)
	return n
static func _within(r: float) -> float: return maxf(range(PACK.size()).filter(func(k): return _away(k) < r).size(), 1.0)

static func _worth(x: float, own: float, k: float, cr: float, big: float) -> float:
	## What is left of a hit after soft(), which the game applies last: k and the criticals come on top of this number later.
	return (soft(x * k, own) * (1.0 - cr) + soft(x * k * big, own) * cr) / (k * (1.0 + cr * (big - 1.0))) if x > 0.0 else 0.0

static func estimate(shot: Array, b := {}, af := {}) -> Dictionary:
	## dmg: to one target that every part reaches, crits averaged in. pack: to a crowd of five together. heal in HP, ctrl in seconds.
	## tags: what it also does and no number here counts. Checked against real shots in tools/test_play.gd.
	var out := {"dmg": 0.0, "pack": 0.0, "heal": 0.0, "ctrl": 0.0, "tags": {}}
	if shot.is_empty(): return out
	var m: Dictionary = shot[0]; var mul: float = m.get("dmul", 1.0) * b.get("dm", 1.0); var add: float = m.get("dmg", 0.0) + int(m.get("pay", 0)) * Mods.PAY_DMG; var size: float = m.get("size", 1.0)
	var ak: String = af.get("k", ""); var luck: float = b.get("crit", 0.0) + (0.12 if ak == "crit" else 0.0)
	for p in shot[1]:
		if p.size() > 5: m = p[5]; add = m.get("dmg", 0.0) + int(m.get("pay", 0)) * Mods.PAY_DMG; size = m.get("size", 1.0)
		mul = m.get("dmul", 1.0) * b.get("dm", 1.0)
		var d := Mods.at(p[0]); var fl := int(m.get("fl", 0)) | int(d.get("fl", 0)); var life: float = d.l * m.get("lmul", 1.0); var fist: bool = d.kind in FIST
		if d.get("melee", false): mul *= 1.0 + b.get("melee", 0.0)
		var more: float = add - (p[4] if p.size() > 4 else 0.0); var hit: float = maxf(d.d + more, 1.0) * mul if d.d > 0.0 else 0.0; var el := int(m.get("el", 0)) | int(d.e)
		var xr: float = (d.x + m.get("expl", 0.0) * (1.0 if d.x <= 0.0 else 0.5)) * size * (1.25 if ak == "size" else 1.0); var boom: float = maxf(d.xd + m.get("xdmg", 0.0) + (more if d.d <= 0.0 else 0.0), 0.0) * mul if xr > 0.0 else 0.0
		if d.kind == "heal": out.heal += hit * life
		elif d.kind in ["decoy", "again"]: out.tags[d.kind] = true
		elif d.kind in ["shield", "slow"]: out.ctrl += life; out.tags["shield" if d.kind == "shield" else "slow"] = true
		else:
			var speed: float = d.s * m.get("smul", 1.0) * (1.3 if ak == "speed" else 1.0); var here: bool = d.type == Mods.T.STATIC; var ray: bool = d.kind in ["zap", "laser"]
			var pierce: int = d.p + int(m.get("pierce", 0)); var far: bool = not here and not ray and not fist
			var kk := (1.0 + minf(speed, 200.0) * 0.01 if fl & Mods.F_SPEED and far else 1.0) * (1.0 + minf(RANGE / maxf(speed, 1.0) * 1.1, 1.8) if fl & Mods.F_FAR and far else 1.0) * (1.7 if fl & Mods.F_NEAR and fist else 1.0); var cr := clampf(d.cr + m.get("crit", 0.0) + luck, 0.0, 1.0); var big := 4.0 if fl & Mods.F_CRITX else 2.0
			hit = _worth(hit, d.d, kk, cr, big); boom = _worth(boom, d.xd, kk, cr, big)
			var one := hit; var all := hit; var ends := here or ray or fist or pierce == 0; var ends_all := here or ray or fist or pierce < LINE      # does it stop at a target, to split or send out thorns there?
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
				"fworks": one = hit + 8.0 * (_worth(maxf(8.0 + more * SPARK, 1.0) * mul, 8.0, kk, cr, big) + _worth(8.0 * mul, 8.0, kk, cr, big)); all = one
				"orbital": hit += m.get("xdmg", 0.0) * mul; one = hit; all = hit * _blast(xr)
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
			if d.has("arc"): all += boom * 0.7 * minf(d.arc, PACK.size() - 1)
			var bursts: bool = not ray and d.kind in ["", "ball", "nade", "roll", "boom", "tele", "fworks", "pool", "mine", "meteor", "flare"] or fist
			var parts := int(m.get("split", 0))
			if parts > 0 and bursts:
				if ends: one *= 1.0 + parts * 0.42
				if ends_all: all *= 1.0 + parts * 0.42
			if fl & Mods.F_ROOT and bursts: var thorn: float = _worth((hit + boom) * 0.45 + 5.0 * b.get("dm", 1.0), maxf(d.d, d.xd), kk, 0.0, big); one += thorn if ends else 0.0; all += thorn * 4.0 if ends_all else 0.0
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

static func _plain(shot: Array) -> float:
	## Every hit once, nothing extra: the yardstick for starting powers, where a round trip or a fire on the floor is luck.
	if shot.is_empty(): return 0.0
	var t := 0.0; var m: Dictionary = shot[0]
	for p in shot[1]: m = mods_of(shot, p); var d := Mods.at(p[0]); t += ((maxf(d.d + m.get("dmg", 0.0), 1.0) * d.get("hits", 1) if d.d > 0.0 else 0.0) + maxf(d.xd + m.get("xdmg", 0.0), 0.0)) * m.get("dmul", 1.0) + (_plain(p[3]) if p[3] != null else 0.0)
	return t

func rate() -> Array:
	## Damage per second over one full cycle, and the share of it the mana can sustain.
	var d := 0.0; var m := 0.0; var t := 0.0
	for g in preview(): d += g.plain; m += g.mana; t += maxf(g.delay, g.get("rech", 0.0))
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
