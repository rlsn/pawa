class_name Power
extends RefCounted
## One power: a potential (the "wand") plus an ordered row of modules.
## The casting rules: deck -> hand -> discard, modifiers draw the next card, triggers open a nested shot that draws its own cards.
## On purpose not like Noita, so that nothing happens that the row does not show:
## - A module and what it leads to are one group (_probe). It is paid together or not at all, and a condition that fails takes all of it out.
## - The row is played once from left to right and never reaches back to its start. What has no shot to its right is left out (_trim).
##   Only a Revolving Door in the row changes that: then a module that asks for more at the end goes on from the start (_ahead).
## - A modifier changes the shots to its right in the same cast. Those that were there before keep what they had (_freeze).
## - Every module's time counts, wherever it stands: its delay after its cast, its recharge at the end of the row (_early), one after the other.
## - A cast waits until there is mana for all of it. Only what the pool cannot hold is left out (_asks).
## - A cast that brings no shot costs neither mana nor time. Copies cost neither, too (_free), and what a trigger carries adds no delay (_time).
## - Logic copies logic, but only one level deep: a copier that is itself a copy leaves logic alone (_nest). So nothing copies without end.
## - Some modules have charges (Mods.left). Being drawn from the row takes one, being copied takes none, and neither does a cast that brings no shot. Without any left a module is as good as not there, for copiers as well.
## - Time taken off is taken off in full, down to nothing. The one limit is TICK, and mana.
##
## A cast returns a shot tree:  shot = [mods:Dictionary, projectiles:Array, formation:Array]
##                              projectile = [module_index, trigger_kind, trigger_delay, shot|null, (share of the damage, for copies), (how many shots it stands for), (mods of its own, when others came after it)]
##
## Nothing a build does is cut off at a number. What keeps it in hand is how things add up: every bonus counts from the plain module
## (see Mods.both), so ten copies of one are worth ten times one, never one to the power of ten.

static var room := DRAWN          # how many of them right now: fewer while very many shots are in the air
const DRAWN := 64                # more shots than this fly as fewer, stronger ones: the damage is all there, see _pack
const MAX_DEPTH := 40
const MAX_PLAYS := 6000          # only so that a row of nothing but copiers cannot hang the game. No sane build gets near it
const REFRESH := 0.42            # seconds Refresh takes off a recharge it could not prevent
const DRIPS := 10                # Breadcrumbs: how often one shot sets its load off,
const DRIP := 0.35               # how hard that hits,
const DRIP_T := 0.2              # and how many seconds lie between two of them
const REST_AFTER := 1.0          # a power left alone for this many seconds...
const REST := 2.0                # ...gets its mana back this many times as fast

var pot: Dictionary
var slots: Array = []            # module ids, "" = empty
var mana := 0.0
var wait_cast := 0.0
var wait_rech := 0.0
var wait_all := 1.0              # how long the last cast keeps you waiting in all, for the arc at the crosshair
var deck: Array[int] = []
var discard: Array[int] = []
var hand: Array[int] = []
var rng := RandomNumberGenerator.new()
var regen_mult := 1.0
var tidy := false                # Filing System: never shuffled, quicker to recharge
var other: Array = []            # the other power's slots, for Cross-Promotion
var other_pot := {}              # and its potential, so that Why can tell what the other one borrows from here
var grow := {}                   # id -> its word, for modules this player has merged something into, see Mods._grown
var cond := {"low": false, "air": false, "mob": false, "swarm": false, "calm": false, "boss": false, "combo": false}
var combo_used := false          # the last cast took the ten hits of a Combo Meter
var live := {}                   # the practice room forecasts with the conditions as they are right now

# per-cast scratch
var _cd := [0.0, 0.0]            # delay the modules of this cast ask for, and what quick ones take off
var _rt := [0.0, 0.0]            # recharge: what the potential and slow modules ask for, and what quick ones take off
var _early := [0.0, 0.0]         # the same for the modules of the earlier casts of this round
var _alt := {}                   # slot of an Every Other -> whether it held the last time it was asked
var _free := false               # playing a copy: no time is counted
var _any := false                # has this round brought a shot yet?
var _refresh := false
var _wrapped := false            # this cast went on from the start of the row
var _ring: Array[int] = []       # the order it goes on in, see _ahead
var _nowait := false             # No Small Talk
var _nest := 0                   # inside a copy of a logic module
var _count := 0
var _depth := 0
var _starved := false
var _purse := 0.0                # previews have endless mana, so All-Nighter counts with the real pool there
var _plays := 0
var _still := false               # copying: play cards without drawing more
var _skipped: Array[int] = []    # ruled out by a condition: not drawable again until the next cast
var _fresh := true
var trace: Array = []            # [slot, nesting level] in play order, used by the editor preview
# Opt-in telemetry only observes decisions already taken by cast and _take.
# A second probe could advance a shuffled deck. Never replay it for a report.
var lab_collect := false
var lab_wait := false
var lab_need := -1.0
var lab_balance := -1.0
var lab_skip: Array[int] = []
var _level := 0
# what the rules did and why, for the editor. Nothing is written down in a fight.
var tell := false
var said := {}                   # slot -> {code: [how often, a value, another]}
var played := {}                 # slot -> how often it was played, copies included
var _by := -1                    # the slot whose doing this is
var _led: Array = []             # [shot, slot, what it added], this cast
var _clock: Array = []           # [slot, cast delay, recharge], this cast
var _naps: Array = []            # [slot, recharge taken off], this round
var waste := {}                  # slot -> [seconds it took off a wait that was already over, seconds it could have taken off]
var lends := {}                  # slot of the other power -> [how often it was played from here, the module that did it]
var _cargo := {}                 # slot -> one [module, slots it took along, why it took none] for each shot with a trigger, this cast
var _map := false                # previews also write down who does something to whom, for the arrows
var _acts: Array = []            # one for each shot tree: [shot, {slot: what flies out of it}, {slot: the modifier it adds}]
var _born: Array = []            # [what flies, the slot it came out of]
var _pulls := {}                 # slot -> the slots it drew
var _loads: Array = []           # [slot of the trigger, its kind, the slots it set off]
var _lanes := {}                 # slot -> where in the trace each of them drew: [first, how many]
var _froze: Array = []           # [shot, the modifiers its first projectiles stay with, how many of its entries in _led those are]
var _turn := 0                   # counts what is played, for the arrows
var _fan: Array = []             # who copied what, this cast: [by, slots, times, whether these are repeats of one module]
var loads := {}                  # slot -> {the same as text: [how often, that part of _cargo]}

func _say(code: String, slot: int, a = 0.0, b = 0.0) -> void:
	if not tell or slot < 0: return
	if not said.has(slot): said[slot] = {}
	var n: int = said[slot][code][0] if said[slot].has(code) else 0; said[slot][code] = [n + 1, a, b]

func _init(p := {}, s: Array = []) -> void:
	pot = p if not p.is_empty() else Mods.starter_potential(Mods.LATENT)
	set_slots(s)
	mana = pot.mana
	rng.randomize()

func word_of(id: String) -> Dictionary: var b := Mods.base(id); return Mods.get_mod(grow.get(b, b))
func card(i: int) -> Dictionary: return word_of(slots[i])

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
	deck.clear(); discard.clear(); hand.clear(); _early = [0.0, 0.0]; _naps.clear(); _alt.clear(); _fresh = true
	_fill()

func _fill() -> void:
	deck.clear()
	discard.clear(); _ring.clear()
	for i in slots.size():
		if slots[i] != "" and not spent(i) and card(i).type != Mods.T.PASSIVE: deck.append(i)
	if pot.shuffle and not tidy:
		_shuffle(deck); var last := range(deck.size()).filter(func(k): return _makes(deck[k]))      # chance never puts a modifier where it has no shot
		if not last.is_empty(): var i := deck[last[-1]]; deck.remove_at(last[-1]); deck.append(i)
	_trim()

func _makes(i: int) -> bool:
	## Can this module bring a shot?
	var m := card(i); return Mods.is_shot(m) or m.has("cross") or m.has("refresh") or not m.get("copy", "mods") in ["mods", "next2"]

func _trim() -> void:
	## What has no shot to its right is left out: it costs nothing and takes no turn.
	if loops(): return
	var last := -1; for k in deck.size(): if _makes(deck[k]): last = k
	if last < 0: return      # nothing here brings a shot, so the row has nothing to say anyway
	var tail := deck.slice(last + 1); var owned := true
	for i in tail:
		owned = owned and not card(i).has("cond"); if owned and card(i).has("gate"): continue      # a mark that belongs to a condition further left
		deck.erase(i); discard.append(i); _say("tail", i)

func loops() -> bool: return slots.any(func(s): return s != "" and Mods.get_mod(s).get("pas", {}).has("loop"))
func _ahead() -> Array[int]:
	## What a module gets to that asks for more than the row has left: nothing, or with a Revolving Door the row from its start, once a cast.
	if _wrapped or _refresh or _still or discard.is_empty() or not loops(): _ring.clear(); return _ring
	if _ring.size() != discard.size():
		_ring = discard.duplicate(); _ring.sort(); if pot.shuffle and not tidy: _shuffle(_ring)
	return _ring

var even := false                # a forecast: the same modules give the same number, wherever they lie
var _bags := {}
func _chance(all: Array, turn: int, from := slots) -> int:
	## One of them by chance. turn: which pick of this module it is. A forecast deals every one of them once before any comes again, and by
	## what they are, not by where they lie. Otherwise two modifiers that change places would seem to change the damage.
	if not even: return all[rng.randi() % all.size()]
	var row := all.duplicate(); row.sort_custom(func(x, y): return from[x] < from[y] or from[x] == from[y] and x < y); var bag: Array = _bags.get_or_add([_by, turn, row], [])
	if bag.is_empty(): bag.append_array(row)
	return bag.pop_at(rng.randi() % bag.size())
func _shuffle(a: Array[int]) -> void:
	if even: a.sort_custom(func(x, y): return slots[x] < slots[y] or slots[x] == slots[y] and x < y)
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t := a[i]; a[i] = a[j]; a[j] = t

func said_no() -> bool: return slots.any(func(s): return s != "" and Mods.get_mod(s).has("cond"))      # an empty cast is most likely a condition that did not hold

var spends := false              # casting takes charges. Only what players carry does that, no forecast and nothing in the practice room
var used := 0                    # how many the last cast took,
var out_of: Array = []           # and the modules that have none left since then
func spent(i: int) -> bool: return Mods.spent(slots[i])
func _put_back() -> void:
	## What was drawn has had its turn. Only now does it pay with a charge, so the last one can still be copied in its own cast.
	for i in hand:
		if spends and Mods.left(slots[i]) > 0: slots[i] = Mods.with_left(slots[i], Mods.left(slots[i]) - 1); used += 1; if spent(i): out_of.append(slots[i])
		if not spent(i): discard.append(i)
	hand.clear()
func _refund(had: Array) -> void:
	## No shot came out of this cast, so whatever it drew keeps its charges.
	if used == 0: return
	for i in had.size(): if slots[i] != had[i]: if spent(i): discard.append(i)
	for i in had.size(): slots[i] = had[i]      # in place, for the other power looks at the same row
	used = 0; out_of.clear()
static func sorts(l: Array) -> Array:
	## The same row for everything that looks ahead: it only matters whether something is used up, not how many times it is still good for.
	return l.map(func(s): return s if Mods.spent(s) else Mods.base(s)) if l.any(func(s): return s is String and "#" in s) else l

var idle := 0.0                  # how long it could have fired and was not asked to
func resting() -> bool: return idle > REST_AFTER
func tick(dt: float) -> void:
	idle += maxf(dt - maxf(wait_cast, wait_rech), 0.0); mana = minf(mana + pot.regen * regen_mult * (dt + (REST - 1.0) * clampf(idle - REST_AFTER, 0.0, dt)), pot.mana)
	wait_cast = maxf(wait_cast - dt, 0.0)
	wait_rech = maxf(wait_rech - dt, 0.0)

func ready() -> bool:
	return wait_cast <= 0.0 and wait_rech <= 0.0

func has_cards() -> bool:
	return not (deck.is_empty() and discard.is_empty())

func cast() -> Array:
	## Fires once. Returns a shot tree, or [] when nothing could be cast.
	idle = 0.0; used = 0; out_of.clear(); combo_used = false
	if lab_collect:
		lab_skip.clear()
		lab_wait = false
		lab_need = -1.0
		lab_balance = mana
	if deck.is_empty(): _fill()
	if deck.is_empty(): return []
	var need := minf(_asks(), pot.mana); waiting = mana < need; lack = maxf(need - mana, 0.0) / maxf(pot.regen * regen_mult, 0.1)
	if lab_collect and waiting:
		lab_wait = true
		lab_need = need
	if waiting: _starved = true; trace.clear(); wait_cast = clampf(lack, TICK, 0.15); wait_rech = 0.0; wait_all = wait_cast; return []      # what is next waits for its mana, and nothing cheaper goes first
	if _fresh: _fresh = false; _any = false
	_cd = [0.0, 0.0]; _rt = [0.0, 0.0]; _refresh = false; _wrapped = false; _nowait = false; _nest = 0; _starved = false; var pool := mana
	_count = 0; _depth = 0; _level = 0; _plays = 0; _still = false; _free = false
	var row0 := slots.duplicate() if spends else []; trace.clear(); _by = -1; _led.clear(); _froze.clear(); _clock.clear(); _cargo.clear(); _lanes.clear(); _fan.clear(); _acts.clear(); _born.clear(); _pulls.clear(); _loads.clear()
	var shot := _new_shot()
	var gifts := Mods.gifts(pot).map(func(a): return word_of(a)); for g in gifts: if not Mods.is_shot(g): _play(shot, g, -1)
	for i in int(pot.casts): _draw(shot, false)
	for g in gifts: if Mods.is_shot(g): _play(shot, g, -1)      # last, so that every modifier of the cast is for it as well
	for k in _cargo: var all: Dictionary = loads.get_or_add(k, {}); var had: Array = all.get_or_add(str(_cargo[k]), [0, _cargo[k].duplicate()]); had[0] += 1
	_put_back(); discard.append_array(_skipped); _skipped.clear()
	if deck.all(func(i): return card(i).has("gate")): discard.append_array(deck); deck.clear()      # a mark at the end is not worth a cast of its own
	var none: bool = shot[1].is_empty(); if none: mana = pool; _rt = [0.0, 0.0]; _clock.clear(); _refund(row0)
	elif mana > pot.mana: _brim()      # within a cast there may be more than the pool holds, not after it
	_any = _any or not none; wait_cast = TICK if none or _nowait else maxf(shorter(pot.delay + _cd[0], _cd[1]), TICK)
	if tell and not none: _wasted(_clock.map(func(c): return [c[0], c[1]]), _cd[1] - (0.0 if _nowait else pot.delay + _cd[0])); _naps.append_array(_clock.map(func(c): return [c[0], c[2]]))
	if deck.is_empty() or _wrapped:
		for k in 2: _rt[k] += _early[k]
		var rest := shorter(_rech() + _rt[0], _rt[1]) if _any else 0.0; wait_rech = wait_cast + rest if rest > 0.0 else 0.0
		if tell: _wasted(_naps, _rt[1] - _rech() - _rt[0]); _naps.clear()
		_early = [0.0, 0.0]; _fill(); _fresh = true
	else: for k in 2: _early[k] += _rt[k]
	if tell: for c in _clock: if c[1] != 0.0: _say("cd", c[0], c[1]); if c[2] != 0.0: _say("rt", c[0], c[2])
	if none and (_starved or not _any): wait_cast = maxf(wait_cast, 0.15)
	wait_all = maxf(maxf(wait_cast, wait_rech), 0.01)
	if shot[1].is_empty():
		return []
	shot.resize(3); _tame(shot)
	if _count > room: _pack(shot, room / float(_count), 1.0)
	return shot

## Time taken off counts in full until nothing is left of the wait. What is taken off beyond that is wasted, and the editor says so.
const TICK := 1.0 / 30.0         # as fast as anything ever casts: friends have to be told about each cast, and somebody has to see it
static func shorter(all: float, off: float) -> float: return maxf(all - off, 0.0)
func _wasted(quick: Array, over: float) -> void:
	## Who took time off a wait that was over already? The last ones of them.
	for k in range(quick.size() - 1, -1, -1):
		var q: Array = quick[k]; if q[1] >= 0.0 or q[0] < 0: continue
		var lost := clampf(over, 0.0, -q[1]); over -= lost; var w: Array = waste.get_or_add(q[0], [0.0, 0.0]); w[0] += lost; w[1] -= q[1]
func _brim() -> void:
	var over: float = mana - pot.mana; mana = pot.mana
	if tell and over > 0.5: for t in trace: if t[0] >= 0 and card(t[0]).mana < 0: _say("full", t[0], over)
static func _slower(to: Array, s: float) -> void: to[int(s < 0.0)] += absf(s)
func _rech() -> float: return pot.rech * (0.7 if tidy else 1.0)

static func volley(shot: Array) -> int: return 0 if shot.is_empty() else roundi(shot[1].reduce(func(n, p): return n + (p[5] if p.size() > 5 else 1.0), 0.0))

static func mods_of(shot: Array, p: Array) -> Dictionary: return p[6] if p.size() > 6 else shot[0]      # what changes this projectile
static func _long(p: Array) -> Array:
	while p.size() < 6: p.append(1.0)
	return p

func _pack(shot: Array, keep: float, each: float) -> void:
	## Hundreds of the same shot fly as a few that hit as hard as all of them together. each: how many of this whole group its trigger stands for.
	var kinds := []; var many := []
	for p in shot[1]:
		var k := kinds.find(p)
		if k < 0: kinds.append(p); many.append(1)
		else: many[k] += 1
	shot[1].clear()
	for k in kinds.size():
		var fly := maxi(roundi(many[k] * keep), 1); var stands: float = float(many[k]) / fly * each
		for _i in fly:
			var p := _long(kinds[k].duplicate(true)); p[5] *= stands; if p.size() > 6: p[6] = kinds[k][6]
			if p[3] != null: _pack(p[3], 1.0, stands)
			shot[1].append(p)

func _tame(shot: Array, seen := []) -> void:      # ready to fly. seen: copies share their loads
	for p in shot[1]:      # a shot that is built into another one gets what works on that one, but nobody gives blood for it twice
		if p[3] != null and p[3][0].has("_in"): var own: Dictionary = p[3][0]._in; p[3][0] = mods_of(shot, p).duplicate(); _merge(p[3][0], own); for k in ["blood", "star", "_trig"]: p[3][0].erase(k)
	shot[0].erase("_trig"); _settle(shot[0], shot); var own := []
	for p in shot[1]: if p.size() > 6 and not own.any(func(q): return is_same(q, p[6])): own.append(p[6]); _settle(p[6], shot)
	for p in shot[1]: if p[3] != null and not seen.any(func(q): return is_same(q, p[3])):
		seen.append(p[3]); _tame(p[3], seen)

static func _settle(m: Dictionary, shot: Array) -> Dictionary:
	## What can only be told once the cast is complete.
	if int(m.get("fl", 0)) & Mods.F_NEWTON: m["dmul"] = Mods.both(m.get("dmul", 1.0), 1.0 + 0.05 * Mods.n(m, "n_newton") * Mods.recoil([m, shot[1]]))
	var n := int(m.get("star", 0)); if n > 1: m["dmul"] = Mods.both(m.dmul, 1.0 + n * (n - 1) * 0.5)      # Main Character: +300%, +400%, +500%...
	return m

func _new_shot() -> Array:
	return [{}, [], []]     # mods, projectiles, formation

func _draw(shot: Array, inner: bool) -> void:
	var had := mana; var n := _count; var dry := _starved; _starved = false; var free := _free; _free = false; var i := _take(inner, shot[0].has("_trig"))
	if i >= 0: _play(shot, card(i), i)
	if _starved and _count == n: mana = maxf(mana, had)      # it brought no shot for want of mana, so it costs nothing
	_starved = _starved or dry; _free = free

func _take(inner: bool, primed := false) -> int:
	## Pay for the next playable card and move it to the hand, skipping any the mana pool cannot afford. A skipped modifier takes its group along.
	## inner: another module asked for it.
	if _still: return -1
	var skipped := false
	if inner and deck.is_empty() and not _ahead().is_empty(): deck = _ring.duplicate(); discard.clear(); _ring.clear(); _wrapped = true; _say("wrap", _by)
	while not deck.is_empty():
		var i: int = deck.pop_front()
		var m := card(i); var all := [i]; var cost: float = m.mana
		if m.has("gate"): hand.append(i); _say("drawn", i); continue      # only a mark: it takes nobody's turn
		var alone: bool = Mods.is_shot(m) and m.tk == 0 and not primed
		if not (m.mana <= mana if alone else _fits(i, primed)):
			if not alone: all = _pc; cost = _pn
			_starved = true; skipped = true
			if lab_collect:
				# Preserve the first unaffordable group's cost and available mana.
				if lab_skip.is_empty():
					lab_need = cost
					lab_balance = mana
				for k in all:
					if lab_skip.size() >= 24: break
					if k not in lab_skip: lab_skip.append(k)
			for k in all: _say("mana", k, cost, mana); if k in deck or k == i: deck.erase(k); discard.append(k)      # with a Revolving Door the group may reach into what has had its turn
			continue
		mana -= m.mana
		if tell: _say("drawn", i); if _level > 0: _say("load", i, _gun)
		hand.append(i)
		trace.append([i, _level])
		if _map and _by >= 0 and not i in _pulls.get_or_add(_by, []): _pulls[_by].append(i)
		return i
	if inner: _say("short_mana" if skipped else ("short_once" if _refresh else "short"), _by)
	return -1

# ---- can this be paid together with what it leads to?
var _pq: Array = []; var _pc: Array = []; var _pm := 0.0; var _pk := 0.0; var _pn := 0.0      # cards ahead, cards used, mana left, mana asked so far, and the most there has to be at once
var _px: Array = []      # what a condition leaves out of it
var _pt := false; var _flat := false      # an added trigger is waiting for its shot, and: only count the cards

func _fits(i: int, primed: bool) -> bool:
	## A modifier without its shot, or a trigger with nothing to set off, would be mana for nothing, so the whole group waits: everything up to the shot and what that one sets off, or up to the last module of a multicast.
	_pq = [i] + deck + _ahead()
	var rich := true; var sum := 0.0
	for k in _pq: var m := card(k); sum += maxf(m.mana, 0.0); rich = rich and not m.has("burn")
	if rich and sum <= mana: return true
	_pc = []; _pm = mana; _pk = 0.0; _pn = 0.0; _pt = primed
	return _probe() != 0

func _group(row: Array) -> Array:
	## The first module of a row and everything it leads to, whatever it costs. Conditions inside keep their own cards.
	var was := [_pq, _pc, _pm, _pk, _pt, _flat, _pn]
	_pq = row.duplicate(); _pc = []; _pm = INF; _pk = 0.0; _pt = false; _flat = true; _probe(); var out := _pc
	_pq = was[0]; _pc = was[1]; _pm = was[2]; _pk = was[3]; _pt = was[4]; _flat = was[5]; _pn = was[6]
	return out

var waiting := false             # the last cast did not happen yet: there was not enough mana for it
var lack := 0.0                  # and for how many seconds there will not be
func _asks() -> float:
	## The mana the next cast takes in all. Conditions that do not hold right now leave out what is theirs.
	var all := 0.0; for s in slots: if s != "": var m := word_of(s); all += maxf(m.mana, 0.0) if not m.has("burn") else INF
	if all * 2.0 <= mana: return 0.0      # enough for anything, even once around a Revolving Door
	var need := 0.0; var l: Array = _coming()[1]; var over := l.find_custom(func(k): return card(k).has("refresh")); if over >= 0: l = l.slice(0, over + 1)      # what comes after a Refresh is thrown away
	l.reverse()      # from the last one back: what each of them has to find
	for k in l: var m := card(k); need = maxf(need / (1.0 - m.burn) + m.mana if m.has("burn") and m.burn < 1.0 else need + m.mana, 0.0)
	return need
func next_cost() -> float: return minf(_asks(), pot.mana) if not deck.is_empty() and (tidy or not pot.shuffle) else 0.0
func upcoming() -> Array:
	## What the next cast will be, as things are right now: [the mana it needs before anything comes out, the slots it draws]. Nothing when nobody can know, because the row is shuffled.
	return [0.0, []] if deck.is_empty() or pot.shuffle and not tidy else _coming()
func _coming() -> Array:
	var was := [_pq, _pc, _pm, _pk, _pt, _flat, _pn]; _wrapped = false; _refresh = false; _still = false
	_pq = deck + _ahead(); _pc = []; _pm = 1e9; _pk = 0.0; _pn = 0.0; _pt = false; _flat = false; _px = []; _probe(); var out := [_pn, _pc]
	for _i in int(pot.casts) - 1: if _probe() < 0: break
	out[1] = _pc.filter(func(k): return not k in _px and not card(k).has("gate"))
	_pq = was[0]; _pc = was[1]; _pm = was[2]; _pk = was[3]; _pt = was[4]; _flat = was[5]; _pn = was[6]
	return out

func _several(n: int, can: bool) -> int:
	## The same for a module that draws several: it can go ahead when at least one of them can be paid, or none is there.
	var got := false; var bad := false; var asked := _pk; var top := _pn; var least := INF; var sum := 0.0
	for _i in n:
		var had := _pm; _pk = asked; _pn = asked; var r := _probe()
		if r < 0: break
		if r > 0: got = true
		else: bad = true; _pm = had
		if _pn < least: least = _pn; sum = _pk
	_pk = sum if least < INF else asked; _pn = maxf(top, least) if least < INF else top
	return int(can and (got or not bad))

func _probe() -> int:
	## Walks one group without playing it. 1: it can be paid, 0: it cannot, -1: there is nothing.
	while not _pq.is_empty() and card(_pq[0]).has("gate"): _pc.append(_pq.pop_front())
	if _pq.is_empty(): return -1
	var i: int = _pq.pop_front(); _pc.append(i); var m := card(i); var can: bool = m.mana <= _pm; _pk += m.mana; _pn = maxf(_pn, _pk)
	if can: _pm -= m.mana
	if Mods.is_shot(m):
		var n: int = m.tn if m.tk != 0 else 0; if _pt and _pq.any(func(k): return Mods.is_shot(card(k))): n += 1      # an added trigger is for the first one
		_pt = false; if n == 0: return int(can)
		var then := _several(n, can); _pt = false; return then
	if not _leads(m, i): return int(can)
	if m.type == Mods.T.MULTI:
		return _several(m.draw if m.draw > 0 else _pq.size(), can)
	if m.has("trig"): _pt = true
	if m.has("burn") and can: _pm -= minf(_pm, _purse if _purse > 0.0 else _pm) * m.burn
	if m.has("cond"):
		var out := _block(_pq) if _flat else _ruled_out(_pq, _holds(m, i))
		for k in out: _pq.erase(k); _pc.append(k); _px.append(k)
		if _flat and not out.is_empty(): return int(can)
	var then := _probe()      # walked in any case: what follows belongs to the group even when this one is too dear
	return int(can and then != 0)

func _leads(m: Dictionary, i: int) -> bool:
	## Does this module do nothing on its own and need the next one?
	if m.type == Mods.T.MOD or m.type == Mods.T.MULTI or m.has("cond") or m.has("gate"): return true
	if m.has("dup"): return not _pq.is_empty()
	if m.has("trig"): return _pq.any(func(k): return Mods.is_shot(card(k)))
	return m.has("copy") and _copy_asks(m, i, _nest > 0)

func _copy_asks(m: Dictionary, i: int, deep: bool) -> bool:
	## Does what this copier copies want a shot of the row? deep: it is a copy itself.
	var shots := func(l: Array) -> bool: return l.any(func(k): return Mods.is_shot(card(k)))
	var all: Array = range(slots.size()).filter(func(k): return _can_copy(k, i, deep))
	var mod := func(k) -> bool:
		var q := card(k); return q.type == Mods.T.MOD or q.has("trig") and _pq.any(func(z): return Mods.is_shot(card(z))) or q.has("copy") and _copy_asks(q, k, true)
	match m.copy:
		"mods": return true
		"still": return not all.any(func(k): return card(k).type == Mods.T.STATIC)
		"hand": return not shots.call(hand + _pc)
		"first": return not all.is_empty() and mod.call(all[0])
		"last": return not all.is_empty() and mod.call(all[-1])
		"next2": return _pq.filter(func(k): return _can_copy(k, i, deep)).slice(0, 2).any(mod)
		"rand", "rand_same", "rand_mix": return all.any(mod)
		"other": return other.any(func(s): return s is String and s != "" and Mods.get_mod(s).type == Mods.T.MOD)
	return false

func _play(shot: Array, m: Dictionary, slot: int) -> void:
	_depth += 1; _plays += 1; var was := _by; if slot >= 0: _by = slot
	if _depth > MAX_DEPTH or _plays > MAX_PLAYS:
		_say("many_plays", _by, MAX_PLAYS)
		_depth -= 1; _by = was
		return
	if tell: played[_by] = played.get(_by, 0) + 1
	_time(m, _by)
	match m.type:
		Mods.T.PROJ, Mods.T.STATIC:
			for _n in int(m.n):
				_count += 1
				var kind: int = m.tk
				var n: int = m.tn
				if shot[0].has("_trig"):
					if _shot_ahead(): kind = shot[0]._trig if m.kind != "sentry" else kind; n += 1      # the added one decides when, and what was built in still counts as a place. Nothing left in the row to cast, nothing to trigger
					else: _say("trig_none", _trig_by)
					shot[0].erase("_trig")
				var sub = null
				if kind != 0 and _n == 0:
					sub = _new_shot()
					var gun := _gun; _gun = _by; _level += 1; var at := trace.size(); var dry := _starved; _starved = false
					for _i in n: _draw(sub, true)
					if tell: _load(m.i, at, sub[1].is_empty())
					if _map and not sub[1].is_empty(): _loads.append([_by, kind, trace.slice(at).map(func(t): return t[0])])
					_level -= 1; _gun = gun; _starved = _starved or dry
					sub.resize(3)
					if sub[1].is_empty(): sub = null
				elif tell and _n == 0 and _cargo.get(_by, []).any(func(q): return q[0] == m.i): _cargo[_by].append([m.i, [], "bare"]); _lanes[_by].append([0, 0])
				if _n == 0 and m.has("cargo"):      # what is built in comes out of its first shot
					if sub == null: sub = [{"_in": m.get("own", {})}, [], []]
					if kind == 0: kind = 1
					for w in m.cargo: _count += 1; sub[1].append([w, 0, 0.0, null, 1.0, Mods.CARGO])
				shot[1].append([m.key, kind if sub != null else 0, m.tt, sub])
				if _map: _turn += 1; _act(shot)[1][_by] = [m.key, _turn]; _born.append([shot[1][-1], _by])
			if m.has("gives"): _mix(shot, m.gives)      # from here on to its right, like any modifier
		Mods.T.MOD:
			_mix(shot, m.m)
			if m.has("wild"): _mix(shot, Mods.get_mod(Mods.wilds()[_chance(range(Mods.wilds().size()), 0, Mods.wilds())]).m)
			if m.has("rnd"): _mix(shot, {"dmg": float(rng.randi_range(m.rnd[0], m.rnd[1]))})
			if m.has("burn"):
				var b: float = minf(mana, _purse if _purse > 0.0 else mana) * m.burn; mana -= b; _mix(shot, {"dmg": b / 3.0})
			if slot >= 0: _draw(shot, true)
		Mods.T.MULTI:
			if m.has("m"): _mix(shot, m.m)
			if m.has("form"): shot[2] = m.form
			for _i in (int(m.draw) if m.draw > 0 else deck.size()): _draw(shot, true)
		Mods.T.META:
			_meta(shot, m, slot)
	_depth -= 1; _by = was

func _time(m: Dictionary, slot: int) -> void:
	## Copies take no time, and what a trigger carries only its recharge, as the cards say.
	if _free: return
	if m.has("nowait"): _nowait = true
	var cd: float = m.cd if _level == 0 else minf(m.cd, 0.0); _slower(_cd, cd); _slower(_rt, m.rt)
	if tell: _clock.append([slot, cd, m.rt])

func _load(what: int, at: int, empty: bool) -> void:
	## Writes down what a shot with a trigger took along, or why it flies without.
	if _by < 0: return
	var took := trace.slice(at).filter(func(t): return t[1] == _level).map(func(t): return t[0]); var why := ""
	if empty: why = "still" if _still else ("limit" if _plays > MAX_PLAYS else ("no_shot" if not took.is_empty() else ("mana" if _starved else "gone")))
	_cargo.get_or_add(_by, []).append([what, took, why]); _lanes.get_or_add(_by, []).append([at, trace.size() - at])

func _mix(shot: Array, add: Dictionary) -> void:
	if add.is_empty(): return
	_freeze(shot); _merge(shot[0], add); if tell: _led.append([shot, _by, add]); if _map: _turn += 1; _act(shot)[2][_by] = [add, _turn]

func _freeze(shot: Array) -> void:
	## A modifier comes in, and the shots that are there already stay as they are.
	if shot[1].all(func(p): return p.size() > 6): return
	var was: Dictionary = shot[0].duplicate(); was.erase("_trig"); if tell: _froze.append([shot, was, _led.reduce(func(n, l): return n + int(is_same(l[0], shot)), 0)])
	for p in shot[1]: if p.size() < 7: _long(p).append(was)

func _act(shot: Array) -> Array:
	for q in _acts: if is_same(q[0], shot): return q
	var out := [shot, {}, {}]; if _acts.size() < 40: _acts.append(out)      # nobody can read more arrows than that
	return out

func _reach(i: int, seen := {}) -> Array:
	## The shots a module leads to, through the modifiers and multicasts in between.
	var out := []; if seen.has(i): return out
	seen[i] = true
	for k in _pulls.get(i, []): out.append_array([k] if Mods.is_shot(card(k)) else _reach(k, seen))
	return out

func _links() -> Array:
	## Who does something to whom in this cast: [from, to, "mod" | "load" | "draw" | "copy"].
	var out := []; var add := func(a: int, b: int, k: String) -> void: if a >= 0 and b >= 0 and a != b and not [a, b, k] in out: out.append([a, b, k])
	for q in _acts: for by in q[2]: for s in q[1]: if q[1][s][1] > q[2][by][1] and Why._hears(q[2][by][0], [[q[1][s][0]]])[0] > 0: add.call(by, s, "mod")
	for q in _fan: if not q[3]: for s in q[1]: add.call(q[0], s, "copy")
	for i in _pulls:
		var m := card(i); if m.type == Mods.T.MOD: continue
		for s in _reach(i): add.call(i, s, "load" if Mods.is_shot(m) else "draw")
	return out

func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if k in Mods.MUL_KEYS: a[k] = Mods.both(a.get(k, 1.0), b[k])
		elif k in Mods.OR_KEYS: a[k] = a.get(k, 0) | b[k]
		else: a[k] = a.get(k, 0) + b[k]

func _meta(shot: Array, m: Dictionary, slot: int) -> void:
	if m.has("dup"): _divide(shot, m)
	elif m.has("copy"): _greek(shot, m.copy, slot)
	elif m.has("cross"):
		var free := _free; _free = true
		for k in other.size():
			var s = other[k]; var cm := word_of(s) if s is String and s != "" else {}
			if cm.is_empty() or cm.has("trig") or Mods.spent(s): continue
			if cm.type == Mods.T.MOD or Mods.is_shot(cm): _lend(k, m.id)
			if cm.type == Mods.T.MOD: _mix(shot, cm.m)
			elif Mods.is_shot(cm): _play(shot, cm, -1)
		_free = free
	elif m.has("trig"):
		if not _still and not _shot_ahead(): _say("trig_none", _by); return
		if shot[0].has("_trig"): _say("dup", _trig_by)      # one shot has room for one added trigger, and the later one is it
		shot[0]["_trig"] = m.trig; _trig_by = _by
		if slot >= 0: _draw(shot, true)
	elif m.has("refresh"):
		if _refresh: _say("again", _by)
		else: for i in deck: _say("cut", i, _by)
		# everything goes back in order, so a multicast around it carries on from the start. A second one finds nothing left.
		if not _refresh or _count > 0: _rt[1] += REFRESH; _put_back(); discard.append_array(deck); deck.clear(); discard.append_array(_skipped); _skipped.clear()
		if not _refresh: _refresh = true; _wrapped = false; _early = [0.0, 0.0]; _naps.clear(); _fill()
		if _count == 0 and slot >= 0: _draw(shot, false)      # a cast that has brought nothing yet goes straight on
	elif m.has("cond"):
		var holds := _holds(m, slot); if m.cond == "alt": _alt[slot] = holds      # asked and answered: only now does it take turns
		if holds:
			_drop_else(); if m.has("m"): _mix(shot, m.m)
			if m.cond == "combo": combo_used = true
		else: _skip(); if deck.is_empty(): return      # its group was the last one, and this is no reason to go round
		_draw(shot, true)
	elif m.has("gate"): _draw(shot, true)

var _trig_by := -1; var _gun := -1      # the module that set a trigger, and the shot whose load is being drawn

func _shot_ahead() -> bool: return (deck + _ahead()).any(func(i): return Mods.is_shot(card(i)))
func _lend(k: int, to: String) -> void: if tell: var l: Array = lends.get_or_add(k, [0, to]); l[0] += 1; l[1] = to
func _holds(m: Dictionary, slot: int) -> bool: return not _alt.get(slot, false) if m.cond == "alt" else cond.get(m.cond, false)

func _skip() -> void:
	for k in _ruled_out(deck, false): _say("cond" if not card(k).has("gate") else "paired", k, _by); deck.erase(k); _skipped.append(k)

func _drop_else() -> void:
	## The condition holds, so its Otherwise branch leaves the row at once. Left in place it would play after all.
	for k in _ruled_out(deck, true): _say("else" if not card(k).has("gate") else "paired", k, _by); deck.erase(k); _skipped.append(k)

func _block(row: Array) -> Array:
	## Both branches of a condition, when it has any.
	var last := -1
	for k in row.size():
		var m := card(row[k])
		if m.has("cond"): break
		if m.get("gate", "") == "end": return row.slice(0, k + 1)
		if m.has("gate"): last = row.size()
	return row.slice(0, maxi(last, 0))

func _ruled_out(row: Array, holds: bool) -> Array:
	## The cards a condition takes out of the row. Failed: up to its Otherwise or End If, or the next module with all it leads to when neither follows. Held: its Otherwise branch and its End If.
	## Another condition starts its own business, and the gates behind it belong to that one.
	var from := -1; var to := row.size() - 1
	for k in row.size():
		var m := card(row[k])
		if m.has("cond"): break
		if not m.has("gate"): continue
		if not holds: return row.slice(0, k + 1)
		if m.gate == "else" and from < 0: from = k
		if m.gate == "end": to = k; return row.slice(from if from >= 0 else k, k + 1)
	if not holds: return _group(row)
	return row.slice(from, to + 1) if from >= 0 else []

func _divide(shot: Array, m: Dictionary) -> void:
	## The next card counts several times, with all it brings. Copiers in a row add up. Copies of a shot share the damage, and there is more to share with each copier.
	var times: int = m.dup; var gain: float = m.gain; var row := [_by]; var dry := _starved; _starved = false; var primed: bool = shot[0].has("_trig"); var i := _take(true, primed); var from: int = shot[1].size()
	while i >= 0 and card(i).has("dup"):
		var d := card(i); row.append(i)
		if tell: played[i] = played.get(i, 0) + 1
		_time(d, i)
		times += int(d.dup); gain += d.gain; i = _take(true, primed)
	if i < 0 and not _still:      # a copied Divide draws nothing, which says nothing about the one in the row
		for k in row: _say("div_mana" if _starved else "div_end", k)
	_starved = _starved or dry; if i < 0: return
	var t := card(i)
	if t.type == Mods.T.META and not _logic(t): times = 1
	for k in row: _say("times" if times > 1 else "div_one", k, times, i)
	if tell and times > 1: _fan.append([row[-1], [i], times, true])
	var free := _free; _free = true
	if t.type == Mods.T.MOD: for _k in times - 1: _play(shot, t, -1)
	_free = free; _play(shot, t, i)
	if t.type != Mods.T.MOD and times > 1: _repeat(shot, from, times, (1.0 + gain) / times)      # the shot behind a copied modifier is no copy itself
	if t.has("gives"): for _k in times - 1: _mix(shot, t.gives)

func _repeat(shot: Array, from: int, times: int, share: float) -> void:
	## What was just added flies several times, each with its share of the damage. Very many fly as fewer that count for all of them.
	var made: Array = shot[1].slice(from); if made.is_empty(): return
	var fly := clampi(DRAWN / made.size(), 1, times); var one := _count_of(made); var seen := []
	for p in made: _part(p, share, float(times) / fly, seen)
	for _k in fly - 1: for p in made: shot[1].append(p.duplicate()); if _map: _born.append([shot[1][-1], _from(p)])
	_count += one * (fly - 1)

func _from(p: Array) -> int:
	## The slot a shot came out of, or -1 when the potential brought it. Those that fly for many are told by what they are.
	for q in _born: if is_same(q[0], p): return q[1]
	for q in _born: if q[0][0] == p[0]: return q[1]
	return -1

static func _count_of(l: Array) -> int: return l.reduce(func(n, p): return n + 1 + (_count_of(p[3][1]) if p[3] != null else 0), 0)
static func _part(p: Array, share: float, stands: float, seen: Array) -> void:
	## seen: copies share their load, and copies of copies still do. It is divided once, not once for each of them.
	_long(p); p[4] *= share; p[5] *= stands
	if p[3] == null or seen.any(func(s): return is_same(s, p[3])): return
	seen.append(p[3]); for q in p[3][1]: _part(q, share, stands, seen)

static func _logic(m: Dictionary) -> bool: return m.has("copy") or m.has("cross") or m.has("trig")      # logic that makes sense a second time. A condition, a Refresh or a Copy-Paste does not
func _can_copy(i: int, by: int, deep := _nest > 0) -> bool:
	if slots[i] == "" or i == by or spent(i): return false
	var m := card(i)
	return m.type != Mods.T.PASSIVE and (m.type != Mods.T.META or _logic(m) and not deep)      # copies of copies of copies would multiply without end

func _copy(shot: Array, i: int) -> bool:
	## Plays a card for free without moving it. True when it was a modifier, which still wants something to modify.
	var m := card(i); if _still and m.has("trig"): return false      # it would want something out of the row
	var free := _free; _free = true; var deep := int(m.type == Mods.T.META); _nest += deep; _say("copied", i, _by)
	if m.has("copy"): _greek(shot, m.copy, i)
	else: _play(shot, m, -1)
	_free = free; _nest -= deep
	return m.type == Mods.T.MOD or m.has("trig") and shot[0].has("_trig")

func _greek(shot: Array, what: String, slot: int) -> void:
	var all: Array = range(slots.size()).filter(func(i): return _can_copy(i, slot)); var pick := []; var wants := false
	match what:
		"first": pick = all.slice(0, 1)
		"last": pick = all.slice(-1)
		"next2":
			pick = deck.filter(func(i): return _can_copy(i, slot)).slice(0, 2)
		"rand": if not all.is_empty(): pick = [_chance(all, 0)]
		"rand_same": if not all.is_empty(): var c := _chance(all, 0); pick = [c, c, c]
		"rand_mix": if not all.is_empty(): for k in 3: pick.append(_chance(all, k))
		"other":
			var from: Array = range(other.size()).filter(func(k): var s = other[k]; return s is String and s != "" and not Mods.spent(s) and Mods.get_mod(s).type in [Mods.T.PROJ, Mods.T.STATIC, Mods.T.MOD, Mods.T.MULTI])
			_say("copies" if not from.is_empty() else "copy_none", _by, 1, -1)
			if not from.is_empty(): var at := _chance(from, 0, other); var m := word_of(other[at]); _lend(at, "zeta"); var free := _free; _free = true; _play(shot, m, -1); _free = free; wants = m.type == Mods.T.MOD
			else: wants = true
		_:
			# these copy a whole group. The copies draw nothing themselves, or the row would be gone at once
			match what:
				"all": pick = all
				"mods": pick = all.filter(func(i): return card(i).type == Mods.T.MOD); wants = true
				"shots": pick = all.filter(func(i): return card(i).type == Mods.T.PROJ)
				"still": pick = all.filter(func(i): return card(i).type == Mods.T.STATIC); wants = true
				"hand": pick = hand.duplicate().filter(func(i): return _can_copy(i, slot)); wants = true
			_say("copies" if not pick.is_empty() else "copy_none", _by, pick.size())
			if tell and not pick.is_empty(): _fan.append([_by, pick.duplicate(), 1, false])
			var was := _still; _still = true
			for i in pick: _copy(shot, i)
			_still = was; pick = []
	if what in ["first", "last", "next2", "rand", "rand_same", "rand_mix"]: _say("copies" if not pick.is_empty() else "copy_none", _by, pick.size(), pick[0] if not pick.is_empty() and (pick.size() == 1 or what == "rand_same") else -1)
	if tell and not pick.is_empty(): _fan.append([_by, pick.duplicate(), 1, false])
	for i in pick: if _copy(shot, i): wants = true
	if wants: _draw(shot, true)

func passives() -> Dictionary:
	var out := {}
	for s in slots:
		if s == "": continue
		var m := word_of(s)
		if m.type == Mods.T.PASSIVE:
			for k in m.pas: out[k] = out.get(k, 0.0) + m.pas[k]
	return out

func _sim() -> Power:
	var sim := Power.new(pot, sorts(slots)); sim.other = sorts(other); sim.other_pot = other_pot; sim.grow = grow; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.boost = boost; sim.rng.seed = 1; sim.even = true; sim.cond.merge(live, true); sim.live = live; sim.reset()
	return sim

var boost := {"dm": 1.0, "crit": 0.0}      # what perks and drinks add to every shot
func _key() -> int: return hash([pot, sorts(slots), sorts(other), other_pot, regen_mult, tidy, boost, live, grow])
var _pv := []; var _pv_key := 0
var _su := {}; var _su_key := 0
var rounds := 0
var real: Power = null           # the simulation behind sustained(), with everything it wrote down

func preview() -> Array:
	## One ideal round: mana to spare, every condition true, no shuffling. Returns [{trace, delay, mana, est, n, rech?}, ...]
	if _pv_key == _key(): return _pv
	_pv = _ideal(false, 1); _pv_key = _key()
	return _pv

var _de := []; var _de_key := []
func deal(n: int) -> Array:
	## The same for a shuffled row: one of the orders it may come in. Another n, another order.
	var k := [_key(), n]; if _de_key != k: _de = _ideal(true, n + 1); _de_key = k
	return _de

func _ideal(mixed: bool, luck: int) -> Array:
	var sim := _sim(); sim.rng.seed = luck
	sim.pot = pot.duplicate(); sim.pot.mana = 1000000; sim.pot.shuffle = mixed; sim.mana = 1000000.0; sim._purse = pot.mana
	for k in sim.cond: sim.cond[k] = true
	sim._fill(); sim.tell = true; sim._map = true
	var out: Array = []
	for _i in 40:
		if sim.deck.is_empty(): break
		sim._alt.clear()
		var before := sim.mana
		var tree := sim.cast()
		out.append({"trace": sim.trace.duplicate(), "delay": sim.wait_cast, "mana": before - sim.mana, "est": est(tree), "n": volley(tree), "fan": sim._fan.duplicate(true), "lanes": sim._lanes.duplicate(true), "cargo": sim._cargo.duplicate(true), "links": sim._links(), "loads": sim._loads.duplicate(true), "wrap": sim._wrapped, "cd": sim._cd.duplicate(), "nowait": sim._nowait})
		if sim._fresh:
			out[-1]["rech"] = maxf(sim.wait_rech - sim.wait_cast, 0.0)
			break
		sim.tick(sim.wait_cast); sim.mana = 1000000.0
	return out

func clock() -> Array:
	## The waits you get while the trigger is held and mana lasts, modules, conditions and shuffling included: [shortest delay after a cast, longest, shortest recharge, longest].
	var w: Array = sustained().waits
	return w if not w.is_empty() else [pot.delay, pot.delay, _rech(), _rech()]

func distant_damage() -> float:
	# Reuse the real cast order and mana costs. Only remove the close-range multiplier.
	var ss := sustained()
	if not ss.has("distant"):
		var sim := _sim()
		sim.boost = sim.boost.merged({"distant": true})
		ss.distant = _run(sim, 20.0, false).dmg
	return ss.distant

func sustained(secs := 20.0) -> Dictionary:
	## What holding the trigger gives per second, from a full pool: real mana, real order, conditions as they are in plain play.
	## The number is always  round / time * keep: damage in one round with mana to spare, how long a round takes, and what is left of that on real mana.
	if _su_key == _key(): return _su
	real = _sim(); real.tell = true; var out := _run(real, secs, false)
	var free := out.duplicate() if out.lasts == INF and not slots.any(func(s): return s != "" and Mods.get_mod(s).has("burn")) else _run(_sim(), secs, true)      # mana that never runs short is as good as endless
	if free.dmg < 0.01 and out.dmg > 0.01: free = out.duplicate()      # with mana to spare the row takes another way
	out["time"] = free.time; out["round"] = free.dmg * free.time; out["keep"] = out.dmg / free.dmg if free.dmg > 0.01 else 1.0; out["tags"] = free.tags; out["waits"] = free.waits
	var drain: float = free.mana - pot.regen * regen_mult; out["spend"] = free.mana; out["kept"] = free.kept; out["big"] = real.said.values().any(func(s): return s.has("mana") and s.mana[1] > pot.mana)
	if out.lasts == INF and drain > 0.01: out.lasts = maxf(pot.mana / drain, secs)
	_su = out; _su_key = _key()
	return out

const SUMS := ["dmg", "pack", "heal", "ctrl"]
static func _run(sim: Power, secs: float, free: bool) -> Dictionary:
	## Holds the trigger. free: mana never runs out. burst is what the first round does, lasts is when mana first falls short.
	var out := {"dmg": 0.0, "pack": 0.0, "heal": 0.0, "ctrl": 0.0, "kept": 0.0, "burst": 0.0, "lasts": INF, "tags": {}, "mana": 0.0, "waits": []}; var t := 0.0; var cast := [INF, 0.0]; var rech := [INF, 0.0]; var work := 0; var rounds := 0; var end := 0.0; var greased := -9.0; var full := {}      # whole rounds only, or the same modules in another order would differ by what the last one cut off
	if free: sim._purse = sim.pot.mana; sim.pot = sim.pot.duplicate(); sim.pot.mana = 1000000; sim.mana = 1000000.0
	while t < secs and work < 2500:
		var before := sim.mana; var tree := sim.cast()
		if sim.waiting: var nap := ceilf(sim.wait_cast * 60.0 - 0.01) / 60.0; out.lasts = minf(out.lasts, t); work += 4; sim.tick(nap); t += nap; continue
		if tree.is_empty() and not sim.has_cards(): break
		work += sim.trace.size() + sim._count + 4; out.mana += before - sim.mana
		if sim._starved and out.lasts == INF: out.lasts = t
		sim._fade(t); var e := {}; if not tree.is_empty(): e = sim.est(tree); out.tags.merge(e.tags); for k in SUMS: out[k] += e[k]
		if not tree.is_empty(): cast = [minf(cast[0], sim.wait_cast), maxf(cast[1], sim.wait_cast)]
		if sim._fresh or sim._refresh: var r := maxf(sim.wait_rech - sim.wait_cast, 0.0) if sim._fresh else 0.0; rech = [minf(rech[0], r), maxf(rech[1], r)]      # Refresh starts over without one
		if rounds == 0: out.burst = out.dmg
		var back := sim._leave(tree, t); if back > 0.0 and t - greased > 0.2: greased = t; out.kept += back; sim.mana = minf(sim.mana + back, sim.pot.mana)
		var dt := ceilf(maxf(sim.wait_cast, sim.wait_rech) * 60.0 - 0.01) / 60.0     # the trigger is read once per physics step
		sim.tick(dt); t += dt; if free: sim.mana = 1000000.0
		if sim._fresh or sim._refresh: rounds += 1; end = t; for k in SUMS + ["mana", "kept"]: full[k] = out[k]
	for k in SUMS + ["mana", "kept"]: out[k] = full[k] / maxf(end, 0.02) if rounds > 0 else out[k] / maxf(t, 0.02)
	sim.rounds = rounds; if rech[0] < INF and cast[0] < INF: out.waits = cast + rech
	out["time"] = end / rounds if rounds > 0 else maxf(t, 0.02)
	return out

func with_pot(p: Dictionary) -> Array:
	## This power on another potential, and the modules that would no longer fit.
	var sim := Power.new(p, slots); sim.other = other; sim.grow = grow; sim.regen_mult = regen_mult; sim.tidy = tidy; sim.boost = boost; sim.reset()
	return [sim, slots.slice(int(p.cap)).filter(func(s): return s != "")]

func est(tree: Array) -> Dictionary: return estimate(tree, boost.merged(mark, true).merged({"pool": _purse if _purse > 0.0 else pot.mana}), pot.affix if pot.get("speed", 1.0) == 1.0 else pot.affix.merged({"fly": pot.speed}))

const THROWS := 4                # of a gnome
const THROWN := 0.5              # and how hard they hit
const WATCHED := 12.0            # a forecast looks this many seconds ahead: what a thing would do long after the fight is no help in it
const RANGE := 13.0              # metres to the targets
## The crowd: x to the side, y further back. The practice room sets up its group of dummies the same way.
const PACK := [Vector2(0, 0), Vector2(-2.4, 1.2), Vector2(2.4, 1.2), Vector2(0, 2.6), Vector2(0, 5.2)]
const FIST := Mods.HAND_KINDS
static func _arc(r: float, cone: float) -> float:
	## How many of the crowd one swing reaches when the first of them stands two metres in front of you.
	return maxf(PACK.filter(func(q): var at := Vector2(q.x, q.y + 2.0); return at.length() - 0.6 <= r and (cone >= 360.0 or absf(at.angle_to(Vector2(0, 1))) < deg_to_rad(cone * 0.5) + asin(0.6 / at.length()))).size(), 1.0)
const SPARK := 0.25              # what each of the eight sparks of Fireworks takes of the added damage
const FLOWN := 0.4               # Momentum: what a direct hit gains for every second of flight
const LINE := 3                  # how many of them one straight shot can go through
static func _away(k: int) -> float: return maxf(Vector2(PACK[k].x, PACK[k].y + 0.8).length() - 0.6, 0.0)      # from where the first one is hit
static func _blast(r: float) -> float:
	## Shares of a blast the whole crowd takes: all of it in the middle, 45% at the rim.
	var n := 0.0
	for k in PACK.size(): if _away(k) < r: n += lerpf(1.0, 0.45, _away(k) / r)
	return n
static func _within(r: float) -> float: return maxf(range(PACK.size()).filter(func(k): return _away(k) < r).size(), 1.0)

static func estimate(shot: Array, b := {}, af := {}, bred := false, copies := [1.0, 1.0], left := [], deep := 0) -> Dictionary:
	## dmg: to one target that every part reaches, crits averaged in. pack: to a crowd of five together. heal in HP, ctrl in seconds.
	## tags: what it also does and no number here counts. Checked against real shots in tools/test_play.gd.
	## copies: how many of this shot there are, for one target and for the crowd. left: how much of SPARE is, for both. deep: how many triggers it comes out of.
	## sets: how often what the triggers carry goes off, for one target and for the crowd. Only told, never counted in the damage.
	if left.is_empty(): left = [SPARE, SPARE]
	var out := {"dmg": 0.0, "pack": 0.0, "heal": 0.0, "ctrl": 0.0, "tags": {}, "sets": [0.0, 0.0]}
	if shot.is_empty(): return out
	var luck: float = b.get("crit", 0.0) + 0.12 * Mods.bonus(af, "crit"); var af_size := 1.0 + 0.25 * Mods.bonus(af, "size"); var af_speed: float = (1.0 + 0.3 * Mods.bonus(af, "speed")) * af.get("fly", 1.0)
	var first_hand := deep == 0 and not bred
	for p in shot[1]:
		var d := Mods.at(p[0]); var m := Mods.with_own(mods_of(shot, p), d); var mul: float = m.get("dmul", 1.0) * b.get("dm", 1.0) * (p[4] * p[5] if p.size() > 5 else 1.0); var add: float = m.get("dmg", 0.0) + Mods.pays(m, b.get("gold", 0)) + (Bets.guess(m, b) if m.has("n_on") else 0.0) + (float(b.get("opinion", 0)) if d.has("learns") else 0.0); var size: float = m.get("size", 1.0); var fl := int(m.get("fl", 0)) | int(d.get("fl", 0)); var life: float = minf(d.l * m.get("lmul", 1.0), maxf(d.l, WATCHED)); var fist: bool = d.kind in FIST
		if d.get("melee", false): mul *= (1.0 + b.get("melee", 0.0)) * (1.0 + (Mods.STAMP * b.get("stamps", 0) if fl & Mods.F_PUNCH else 0.0))
		var hops: int = d.get("hop", 0) + int(m.get("hop", 0)) if d.type == Mods.T.PROJ and not d.kind in ["zap", "laser", "orbital", "meteor", "drone", "blink", "decoy", "again"] and not d.kind in FIST and not d.kind in Mods.HERE else 0; var met := 1.0; var passes := 1.0      # how many of the crowd it touches one after the other, and how often one of them
		var miles: float = minf(m.miles * minf(RANGE, 40.0), add) if m.has("miles") and d.d <= 0.0 else 0.0; var more: float = (add - miles) * d.share; var hit: float = maxf(d.d + more, 1.0) * mul if d.d > 0.0 else 0.0; var el := int(m.get("el", 0)) | int(d.e)
		var xr: float = (d.x + m.get("expl", 0.0) * (1.0 if d.x <= 0.0 else 0.5)) * size * af_size; var boom: float = maxf(d.xd + m.get("xdmg", 0.0) * d.share + (more if d.d <= 0.0 else 0.0), 0.0) * mul if xr > 0.0 else 0.0
		if d.kind == "heal": out.heal += hit * life
		elif d.kind in ["decoy", "again"]: out.tags[d.kind] = true
		elif d.kind in Mods.SOLO: out.tags["helps"] = true; out.ctrl += life if d.kind == "leave" else 0.0
		elif d.kind == "course":
			var s: Array = Bets.SPELLS[b.get("menu", "111")]; var m9 := m.duplicate(); m9["dmul"] = m9.get("dmul", 1.0) * s[2] * (p[4] * p[5] if p.size() > 5 else 1.0); var sub9 := estimate([m9, s[1].map(func(id): return [Mods.idx(id), 0, 0.0, null]), []], b, af, true)
			for k in SUMS: out[k] += sub9[k]
			out.tags.merge(sub9.tags)
		elif d.kind in ["shield", "slow"]: out.ctrl += life; out.tags["shield" if d.kind == "shield" else "slow"] = true
		else:
			var speed: float = d.s * m.get("smul", 1.0) * af_speed; var here: bool = d.type == Mods.T.STATIC; var ray: bool = d.kind in ["zap", "laser"]
			var pierce: int = d.p + int(m.get("pierce", 0)); var far: bool = not here and not ray and not fist
			var cr := maxf(d.cr + m.get("crit", 0.0) + luck, 0.0) + _sure(fl, int(b.get("st", 0))); var big := 1.0 + 2.0 * Mods.n(m, "n_critx") if fl & Mods.F_CRITX else 1.0
			var direct := fist and deep == 0 and not bred and Mods.hand_part(p)
			var primary := direct and first_hand
			if primary:
				first_hand = false
				if m.has("strike3") and b.get("third", 0) == 2: cr = maxf(cr, 1.0)
			if d.kind == "orbital": hit += m.get("xdmg", 0.0) * mul
			if m.has("credit") and d.d > 0.0 and not here and d.kind != "orbital": hit += m.credit * _others(shot, p, b)
			var hit0 := hit; var boom0 := boom; var ticks := func(x: float) -> float: return 2.0 * x      # two seconds on burning or poisoned ground
			var one := hit; var all := hit; var ends := here or ray or fist or pierce == 0; var ends_all := here or ray or fist or pierce < LINE      # does it stop at a target, to split or send out thorns there?
			if ray and pierce > 0: ends = false; ends_all = pierce < LINE
			var fly := func(r: float) -> float: return maxf(minf(life, r * size / maxf(speed, 0.1)), 0.0)
			match d.kind:      # things that keep hitting, for as long as they stay in reach of one target
				"drone": one = hit * life / 0.45; all = one
				"plasma": var n: float = maxf(fly.call(15.0) / 0.33, 1.0); one = hit * (n + 1.0); all = hit * (n + 1.0) * 3.0
				"hole": var n: float = maxf(fly.call(22.0) / 0.25, 1.0); one = hit * (n + 1.0); all = one * PACK.size()
				"nado": var n: float = maxf(fly.call(6.2) / 0.22, 1.0); one = hit * (n + 1.0); all = one * PACK.size()
				"pool": var n: float = ticks.call(maxf(hit0 * 0.55, 3.0)); one = hit + n; all = hit + n * _within(xr * 1.35)      # two seconds in the puddle
				"zone", "boom": one = ticks.call(hit0); all = one * _within(d.r * size)                                      # two seconds in the fire
				"cloud" when d.has("rain"): one = hit * life / 0.5; all = one * _within(d.r * size)
				"cloud": one = hit * life / 0.5 * 1.5; all = one                                                      # it soaks them first
				"well": one = hit * life / 0.25; all = one * _within(d.r * size)
				"nest": one = hit * life / 0.5; all = one
				"swing": met = _arc(d.reach * size * (1.0 + m.get("reach", 0.0)), d.cone); all = hit * met
				"whirl": met = _arc(d.reach * size * (1.0 + m.get("reach", 0.0)), d.cone if d.has("beat") else 360.0); one = hit * d.hits; all = one * met
				"lunge": met = PACK.filter(func(q): return absf(q.x) < d.reach * size * (1.0 + m.get("reach", 0.0)) + 0.6).size(); all = hit * met
				"slam": xr *= 1.0 + m.get("reach", 0.0)
				"flare": var n: float = ticks.call(maxf(hit0 * 0.5, 3.0)); one = hit + n; all = hit + n * _within(1.8)      # two seconds where it burns
				"fworks": var em := Mods.get_mod("ember"); one = hit + 8.0 * (maxf(em.d + more * SPARK, 1.0) + em.xd) * mul; all = one
				"cone": met = _arc(d.far * size, d.wide); one = hit * d.get("hits", 1); all = one * met
				"aura": one = hit * maxf(fly.call(d.far * 2.0) / d.beat, 1.0); all = one * PACK.size()
				"helper": one = hit * floorf((life - 0.25) / d.every); all = one * minf(d.get("most", 1), PACK.size())
				"bones": one = hit * maxf(floorf((life - RANGE / d.s) / d.every), 0.0); all = one
				"stars", "bottle", "domain", "site": one = 0.0; all = 0.0
				"charge": all = hit * PACK.size()
				"flyover": all = hit * (PACK.size() - 1); if d.has("burns"): var n := ticks.call(10.0 * mul) as float; one += n; all = hit * PACK.size() + n * PACK.size()
				"micro": all = hit * LINE
				"crowdfund": one = 0.0; all = 0.0; boom += d.each * 5.0 * mul
				"wall": all = hit * 2.0
				"half": all = hit * PACK.size()
				"forks": one = hit * 2.2; all = one      # the three of them are not far apart yet
				"recall": one = hit * (1.0 + Bets.BACK_K) * 0.5; met = minf(1.0 + pierce, LINE); all = one * met
				"orbital": one = hit; all = hit * _blast(xr)
				_:
					if here: pass
					elif fl & Mods.F_ORBIT and not ray: one = hit * minf(1.0 + pierce, maxf(life / 0.5, 1.0)); all = one
					else: var ways := 2.0 if fl & Mods.F_BOOMER else 1.0; passes = minf(1.0 + pierce, ways); met = minf(1.0 + pierce, LINE * ways); one = hit * passes; all = hit * met      # out and back share what it can go through
			if hops > 0: met = maxf(met, minf(1.0 + hops + pierce, PACK.size())); all = maxf(all, hit * met); ends = false; ends_all = met < PACK.size()
			if d.kind == "domain": boom *= 2.0      # its own blast is the first to be a critical one
			if d.has("catch"): met = 1.0; all = one      # it comes back from the first one it hits
			if d.has("last"): one += d.last * mul; all += d.last * mul * met
			if direct and m.has("broomswing") and d.id != "divineblade":
				if d.kind in ["swing", "whirl"]:
					var cone: float = d.cone if d.has("beat") or d.kind == "swing" else 360.0
					var radius: float = d.reach * size * (1.0 + m.get("reach", 0.0))
					var rim := _arc(radius + (1.5 if cone >= 360.0 else 0.0), minf(cone + 100.0, 360.0))
					all += one * 0.6 * maxf(0.0, rim - met)
				elif d.kind == "slam": all += boom * 0.6 * (_within(xr + 1.5) - _within(xr))
			if primary and m.has("annual") and not d.has("uses") and not b.has("busy"):
				var scale: float = m.get("dmul", 1.0)
				var extra := (boom if d.kind == "slam" else hit) * (Mods.both(scale, 2.6) / maxf(0.001, scale) - 1.0)
				if m.has("shrine"): extra *= 0.1
				one += extra; all += extra
			if d.has("grows"): var g: float = 1.0 + d.grows; var sum: float = (pow(g, hops + 1.0) - 1.0) / d.grows; all = maxf(all, hit * sum)
			if d.has("returns"): one += hit; all += hit * met
			if d.has("mend"): out.heal += d.mend * m.get("dmul", 1.0) * met
			if d.has("pat"): out.heal += d.pat * m.get("dmul", 1.0) * (p[4] * p[5] if p.size() > 5 else 1.0)      # one friend, hit every time
			if d.has("aff"):
				if d.aff.has("scald"): one += hit; all += hit * met
				if d.aff.has("drop"): var fall: float = d.aff.drop * mul; one += fall; all += fall * (met if xr <= 0.0 else _within(xr))
				if d.aff.has("mark"): var pop: float = d.aff.pop * mul / d.aff.mark; one += pop; all += pop * _blast(4.4)
			var echo: float = (boom0 * 0.5) + (boom0 * 0.25) + (boom0 * 0.125) if fl & Mods.F_REACT else 0.0
			if d.kind == "stars": one += boom; all += boom * minf(PACK.size(), d.most)
			elif d.kind == "bottle": pass
			elif d.kind == "popcorn": one += boom * 2.0; all += boom * 6.0
			elif d.kind == "orbital":
				one += echo; all += echo * _blast(xr)
			elif d.kind != "zone":
				one += boom + echo; all += (boom + echo) * _blast(xr)      # at the first target, whether it goes on or not
			if fl & Mods.F_GUST and d.kind in ["swing", "whirl"]: var gust: float = (hit0 * 0.5 * Mods.n(m, "n_gust")) * d.get("hits", 1); one += gust; all += gust * LINE
			if d.has("arc"): all += (boom0 * 0.7) * minf(d.arc, PACK.size() - 1)
			var bursts: bool = not ray and d.kind in ["", "ball", "nade", "roll", "boom", "tele", "fworks", "pool", "mine", "meteor", "flare"] or fist
			var parts := int(m.get("split", 0))
			if parts > 0 and bursts:
				var cut: float = ((hit0 * 0.42) + (boom0 * 0.42)) / maxf(hit + boom, 0.001)
				if ends: one *= 1.0 + parts * cut
				if ends_all: all *= 1.0 + parts * cut
			if fl & Mods.F_ROOT and bursts: var thorn: float = (hit0 + boom0) * 0.45 + 5.0 * b.get("dm", 1.0); one += thorn if ends else 0.0; all += thorn * 4.0 if ends_all else 0.0
			var links: int = d.chain + int(m.get("chain", 0))
			if links > 0 and (not here or d.kind == "cloud"): var jump: float = ((hit0 * 0.6) / hit if hit > 0.0 else 0.6) * minf(links, PACK.size() - 1); all += (all if d.kind != "zap" or boom <= 0.0 else hit) * jump
			if fl & Mods.F_COPY and not here: all += (hit0 * 0.5) * 8.8
			var k2 := 1.0
			if fl & Mods.F_SPEED and not here and not ray and not fist: k2 *= 1.0 + speed * 0.01 * Mods.n(m, "n_mach")
			if fl & Mods.F_FAR and not here and not ray and not fist: k2 *= 1.0 + minf(RANGE / maxf(speed, 1.0), life) * FLOWN * Mods.n(m, "n_accel")
			if fl & Mods.F_NEAR and fist and not b.get("distant", false): k2 *= 1.0 + 0.7 * Mods.n(m, "n_near")
			if fl & Mods.F_PRINT: k2 *= 1.0 + 0.4
			k2 *= Mods.hot(af, el)
			if el & Mods.ZAP and int(b.get("st", 0)) & Mods.WET: k2 *= 1.5
			if not fl & Mods.F_OPEN: k2 *= 1.0 + b.get("open", 0.0)
			k2 *= 1.0 + cr * big
			if m.has("n_on") or m.has("wait") or d.has("gag") or d.has("stretch"): k2 *= Bets.bet(m, d, b)
			out.dmg += one * k2; out.pack += maxf(all, one) * k2
			_tag(out.tags, m, d, el, fl, here, ray)
		if p[3] != null:
			var times: float = THROWS * THROWN if d.kind == "sentry" and not bred else 1.0; var wide := times      # a gnome out of a gnome throws once
			var many := [times, wide]; var weak := 1.0
			if p[1] == Mods.TRIG_HIT and d.kind != "sentry": many = [minf(passes, SETS), minf(met, SETS)]
			elif p[1] == Mods.TRIG_DRIP and d.kind != "sentry": var o := float(drips(d, m, minf(life, RANGE / maxf(d.s * m.get("smul", 1.0) * af_speed, 1.0)) if d.type == Mods.T.PROJ and d.kind != "drone" and not fl & Mods.F_ORBIT else life)); many = [o, o]; weak = DRIP
			if p[1] == Mods.TRIG_HIT and d.kind != "sentry" and hops == 0: many[1] = (many[1] + deep) / (deep + 1.0)      # it starts at one of those in the line, so only the ones behind that are left: of three it is three, then two on average, then 5/3
			if deep > 0 and d.kind != "sentry":
				for i in 2: var again: float = minf(maxf(many[i] - 1.0, 0.0) * copies[i], left[i]); left[i] -= again; many[i] = minf(many[i], 1.0) + again / copies[i]
			var sub := estimate(p[3], b, af, bred or d.kind == "sentry", [copies[0] * maxf(many[0], 0.01), copies[1] * maxf(many[1], 0.01)], left, deep + 1); out.tags.merge(sub.tags); times = many[0] * weak; wide = many[1] * weak
			for k in SUMS: out[k] += sub[k] * (wide if k == "pack" else times)
			for k in 2: out.sets[k] += many[k] * (1.0 + sub.sets[k])
	return out

static func _sure(fl: int, st: int) -> int: return range(5).filter(func(k): return fl & [Mods.F_CRITWET, Mods.F_CRITBURN, Mods.F_CRITOIL, Mods.F_CRITTOX, Mods.F_CRITICE][k] and st & [Mods.WET, Mods.FIRE, Mods.OIL, Mods.TOX, Mods.ICE][k]).size() if fl & SURE else 0      # criticals that are certain on a target in that state
const SURE := Mods.F_CRITWET | Mods.F_CRITBURN | Mods.F_CRITOIL | Mods.F_CRITTOX | Mods.F_CRITICE

# ---- what earlier casts leave behind for the next ones
var mark := {}                   # what the target and you carry right now: {st: its elements, stamps: on the Punch Card, open: what a Letter Opener adds}
var _until := {}                 # element, "stamps" or "open" -> when it is over
const LASTS := {Mods.FIRE: 3.5, Mods.WET: 6.0, Mods.OIL: 7.0, Mods.TOX: 5.0, Mods.ICE: 1.4}      # as in Enemy.hit
func _leave(tree: Array, t: float, root := true) -> float:
	## The target after this cast, as Enemy.hit does it. Returns the mana that Elbow Grease brings back.
	var back := 0.0
	var first_hand := root
	if root and not tree.is_empty(): mark["busy"] = true; _until["busy"] = t + 1.6
	for p in tree[1] if not tree.is_empty() else []:
		var d := Mods.at(p[0]); var m := Mods.with_own(mods_of(tree, p), d); var el := int(m.get("el", 0)) | int(d.e); var fl := int(m.get("fl", 0)) | int(d.get("fl", 0))
		if first_hand and d.kind in FIST and Mods.hand_part(p):
			first_hand = false
			mark["third"] = (int(mark.get("third", 0)) + 1) % 3 if m.has("strike3") else 0
		if el & Mods.WET: for q in [Mods.FIRE, Mods.OIL]: _until.erase(q)
		for q in [Mods.WET, Mods.OIL, Mods.TOX, Mods.ICE]: if el & q: _until[q] = t + LASTS[q]
		if el & Mods.FIRE:
			for q in [Mods.OIL, Mods.ICE]: _until.erase(q)
			if _until.get(Mods.WET, -1.0) > t: _until.erase(Mods.WET)
			else: _until[Mods.FIRE] = t + LASTS[Mods.FIRE]
		if d.get("gag", false):
			for q in [["ramp", 10, 0.75], ["catch", 4, 4.0]]: if d.has(q[0]): _more(q[0] if q[0] != "catch" else "caught", 1, q[1], t, q[2])
			if d.has("aff") and d.aff.has("prick"): _more("prick", 1, 10, t, 6.0)
		if m.has("grudge"): _more("rage", int(d.get("hits", 1)), 10, t, 5.0)
		if m.has("super"): _more("super", 1, 15, t, 60.0)
		for q in [[Mods.FIRE, "f"], [Mods.ICE, "i"], [Mods.ZAP, "z"]]: if el & q[0]: _tasted.append(q[1]); if _tasted.size() > 3: _tasted.pop_front()
		if _tasted.size() == 3: mark["menu"] = "%d%d%d" % [_tasted.count("f"), _tasted.count("i"), _tasted.count("z")]
		if d.has("open"): _until["open"] = t + 3.0; mark["open"] = d.open
		if d.get("melee", false):
			if fl & Mods.F_PUNCH: mark["stamps"] = mini((mark.get("stamps", 0) if _until.get("stamps", -1.0) > t else 0) + Mods.n(m, "n_punch") * int(d.get("hits", 1)), Mods.STAMPS); _until["stamps"] = t + Mods.STAMP_T
			if fl & Mods.F_GREASE: back = maxf(back, Mods.GREASE * Mods.n(m, "n_grease"))
		if p[3] != null: back = maxf(back, _leave(p[3], t, false))
	return back
var _tasted := []                # the last three elements, for a Three-Course Spell
func _more(k: String, n: int, most: int, t: float, secs: float) -> void: mark[k] = mini((mark.get(k, 0) if _until.get(k, -1.0) > t else 0) + n, most); _until[k] = t + secs
func _fade(t: float) -> void:
	## What of it is still there at that time.
	mark["st"] = LASTS.keys().reduce(func(n, q): return n | (q if _until.get(q, -1.0) > t else 0), 0)
	mark["fight"] = t
	for q in ["busy", "stamps", "open", "ramp", "caught", "prick", "rage", "super"]: if _until.get(q, -1.0) <= t: mark.erase(q)

const SETS := 8                  # a load goes off at no more targets than this,
const SPARE := 24.0              # and shots that came out of a trigger share this many repeats in one cast. Without it triggers inside of triggers multiply each other: eight, sixty-four, five hundred
static func drips(d: Dictionary, _m: Dictionary, secs: float) -> int:
	## How often Breadcrumbs goes off in that time. What is over at once leaves one.
	return 1 if d.kind in FIST or d.l < 0.1 or d.s <= 0.0 and d.type == Mods.T.PROJ else clampi(1 + int((secs - 0.1) / DRIP_T), 1, DRIPS)
static func _others(shot: Array, p: Array, b: Dictionary) -> float:
	## Taking Credit: what the ten strongest others of this cast do. Half of it, because some of them have landed by then.
	var l: Array = shot[1].filter(func(q): return not is_same(q, p)).map(func(q):
		var d := Mods.at(q[0]); var m := Mods.with_own(mods_of(shot, q), d); return (maxf(d.d + (m.get("dmg", 0.0) + Mods.pays(m, b.get("gold", 0))) * d.share, 0.0) + d.xd + m.get("xdmg", 0.0) * d.share) * m.get("dmul", 1.0) * b.get("dm", 1.0) * (q[4] * q[5] if q.size() > 5 else 1.0))
	l.sort(); l.reverse(); return l.slice(0, CREDITS).reduce(func(a, v): return a + v, 0.0) * 0.5
const CREDITS := 10
const CREDIT_R := 10.0           # and how close they have to be, in metres

static func _tag(t: Dictionary, m: Dictionary, d: Dictionary, el: int, fl: int, here: bool, ray: bool) -> void:
	for q in [[Mods.FIRE, "burn"], [Mods.ICE, "chill"], [Mods.TOX, "poison"], [Mods.WET, "wet"], [Mods.OIL, "oil"]]: if el & q[0]: t[q[1]] = true
	var fist: bool = d.kind in FIST
	if d.b + int(m.get("bounce", 0)) > 0 and not here and not fist: t["bounce"] = true
	if not here and not ray and not fist and (d.home > 0.0 or m.get("home", 0.0) > 0.0 or fl & Mods.F_AUTOAIM): t["home"] = true
	if m.get("kb", 0.0) > 0.0 or d.k >= 8.0 and (Mods.shoves(d) or not d.get("melee", false) and d.x + m.get("expl", 0.0) > 0.0): t["push"] = true
	if m.get("steal", 0.0) > 0.0: t["steal"] = true
	if d.has("pat"): t["pats"] = true
	if m.has("cling") and not "cling" in Mods.deaf(d)[0]: t["cling"] = true
	if d.kind in ["blink", "tele", "lift", "lunge"]: t["move"] = true
	if d.kind == "flare": t["light"] = true
	if d.get("hop", 0) + int(m.get("hop", 0)) > 0 and not "hop" in Mods.deaf(d)[0]: t["jumps"] = true
	if fl & Mods.F_DOOR and not int(Mods.deaf(d)[1]) & Mods.F_DOOR: t["door"] = true
	if m.has("credit") and not "credit" in Mods.deaf(d)[0]: t["credit"] = true
	if d.get("parry", false): t["parry"] = true
	if fl & Mods.F_NEAR: t["close"] = true
	if fl & Mods.F_PUNCH and d.get("melee", false): t["stamps"] = true
	if fl & Mods.F_GREASE and d.get("melee", false): t["manaback"] = true
	if d.kind == "wxask": t["storm"] = true
	if d.has("aff"): for q in [["stun", "stuns"], ["asleep", "sleeps"], ["rooted", "roots"], ["aloft", "lifts"], ["quiet", "hushes"], ["scared", "scares"], ["lost", "scares"], ["small", "shrinks"], ["yank", "pull"], ["bleed", "bleeds"], ["link", "links"], ["prick", "weakens"], ["doom", "ends"]]: if d.aff.has(q[0]): t[q[1]] = true
	if d.kind == "potion": t["mixed"] = true
	if d.kind == "grapple": t["move"] = true
	if d.kind == "half": t["ends"] = true
	if d.has("bait"): t["bait"] = true
	if d.kind in ["domain", "bottle", "wall"]: t["helps"] = true
	if not Mods.HIT[0] in Mods.deaf(d)[0]:
		if m.has("daze"): t["stuns"] = true
		if m.has("floaty"): t["lifts"] = true
		if m.has("strip") or m.has("plot"): t["bare"] = true
		if m.has("tips"): t["coins"] = true
		for q in ["first", "last", "hurt", "spill", "encore"]: if m.has(q): t["maybe"] = true
	if fl & Mods.F_WX: t["weather"] = true
	if fl & Mods.F_HEX: t["hex"] = true
	if d.kind in ["well", "hole"]: t["pull"] = true
	if m.get("tr", 0) and (d.kind == "lunge" or not here and not ray and not fist): t["trail"] = true
	if fist:
		if m.has("critsip") or m.has("reclaim"): t["steal"] = true
		if m.has("drag"): t["pull"] = true
		if m.has("decline"): t["shield"] = true
		if d.kind in ["swing", "whirl"] and (m.has("roundtrip") or m.has("advance") and d.id != "divineblade"): t["move"] = true
	if fl & Mods.F_PHASE and not here and not ray and not fist: t["phase"] = true
	if fl & (Mods.F_CRITWET | Mods.F_CRITBURN | Mods.F_CRITOIL | Mods.F_CRITICE | Mods.F_CRITTOX): t["critif"] = true
	if fl & (Mods.F_REAP | Mods.F_SHATTER | Mods.F_OPEN): t["sometimes"] = true
	if d.id != "divineblade" and (fist or fl & Mods.F_ORBIT or (not here and not ray and d.type == Mods.T.PROJ and d.s * m.get("smul", 1.0) * d.l * m.get("lmul", 1.0) < 9.0)): t["near"] = true

func rate() -> Array:
	## Damage per second over one full cycle, as in sustained() but without playing it through, and the share of it the mana can sustain.
	var d := 0.0; var m := 0.0; var t := 0.0
	for g in preview(): d += g.est.dmg; m += g.mana; t += g.delay + g.get("rech", 0.0)
	t = maxf(t, 0.02); return [d / t, clampf(pot.regen * t / maxf(m, 0.01), 0.0, 1.0)]

# ------------------------------------------------------------------ what you wake up with
## Two different potentials out of Mods.STARTERS, each hand as likely to get any of them. The quicker of the two shoots light things and always
## reaches far. The slower one has something heavy, which may be for close up. So any two of them are about as strong as any other two.
const FIRST_DPS := [40.0, 52.0]      # light, heavy, as the power editor shows it: everybody starts about as strong
const FIRST_OFF := 0.12
const FIRST_BOTH := [82.0, 98.0]      # the two together: about 90, whatever is drawn
const FIRST_CLOSE := 1.3             # a swing may hit this much harder than a shot: whoever has one stands where it hurts
const FIRST_SHOTS := [["spark", "nail", "card", "ball", "frost", "laser", "flare"], ["nade", "buck", "fire", "bowl", "bees", "slash", "bat", "pan"]]
const FIRST_MODS := ["dmg", "crit"]                                     # good with anything
const FIRST_ELEMS := ["m_fire", "m_ice", "m_tox"]                       # only without an element of its own: water and ice put out a fire
const FIRST_FLY := ["fast", "home", "bounce", "pierce", "big"]          # only with something that flies. Nothing that makes it miss

## How many modifiers and how many shots a new game has, both hands together: something to shoot with and something that
## changes it, so that the very first look at the build page shows what a build is.
const FIRST_HAS := {"mods": [1, 2], "shots": [2, 3]}

static func starters(rng: RandomNumberGenerator) -> Array[Power]:
	## The two powers of a new game. Which one the modifiers go to is luck. The potentials are drawn once and for all, so that none is rarer for being harder to fill.
	var n := Mods.STARTERS.size(); var a := rng.randi() % n; var b := (a + 1 + rng.randi() % (n - 1)) % n; var pots := [a, b]; var out: Array[Power] = []
	for go in 300:
		var m := [0, 0]; for k in rng.randi_range(FIRST_HAS.mods[0], FIRST_HAS.mods[1]): m[rng.randi() % 2] += 1
		var more := rng.randi_range(FIRST_HAS.shots[0], FIRST_HAS.shots[1]) - 2; out.clear()
		for i in 2:
			var heavy: bool = pots[i] > pots[1 - i]; var pair: bool = Mods.STARTERS[pots[i]].casts > 1      # what casts two at once has two shots. Otherwise an extra one is a light one
			var p := starter(pots[i], heavy, 2 if pair else 1 + (more if not heavy and Mods.STARTERS[pots[1 - i]].casts == 1 else 0), m[i], rng, out[0].rate()[0] if i else 0.0); if p == null: break
			out.append(p)
		if out.size() == 2: return out
	out.clear(); for i in 2: out.append(Power.new(Mods.starter_potential(pots[i]), ["nade"] if pots[i] > pots[1 - i] else ["spark", "spark"]))
	return out

static func starter(which: int, heavy: bool, shots: int, mods: int, rng: RandomNumberGenerator, other := 0.0) -> Power:
	## A small power nobody else has: its own potential, one kind of shot, sometimes a light one with it, and what changes them. Null if none is about as strong as it should be
	## next to the other hand, which does this much damage per second. 0: that one comes later.
	var light: Array = FIRST_SHOTS[0]; var main: Array = FIRST_SHOTS[int(heavy)]
	for try in 6:      # not for long: some numbers of modules never fit some potentials
		var s: String = main[rng.randi() % main.size()]; var m := Mods.get_mod(s); var flies: bool = m.kind != "laser" and not Mods.melee(m)
		var more: Array = FIRST_MODS + (FIRST_FLY if flies else []) + (FIRST_ELEMS if m.e == 0 else [])
		var sl := []
		while sl.size() < mods: var x: String = more[rng.randi() % more.size()]; if not sl.has(x): sl.append(x)
		for k in shots: sl.append(s if k == 0 or not heavy and rng.randf() < 0.65 else light[rng.randi() % light.size()])
		var p := Power.new(Mods.roll_starter(rng, which), sl); if first_fair(first_range(heavy, s, other), p.rate()): return p
	return null

static func first_range(heavy: bool, shot: String, other := 0.0) -> Array:
	## The least and the most damage per second a power of a new game may do.
	var x: float = FIRST_DPS[int(heavy)]; var a := x * (1.0 - FIRST_OFF); var b := x * (1.0 + FIRST_OFF) * (FIRST_CLOSE if Mods.melee(Mods.get_mod(shot)) else 1.0)
	return [a, b] if other <= 0.0 else [maxf(a, FIRST_BOTH[0] - other), minf(b, FIRST_BOTH[1] - other)]
static func first_fair(is_: Array, r: Array) -> bool: return r[1] >= 0.9 and r[0] >= is_[0] and r[0] <= is_[1]

static func classic(right: bool) -> Power: return Power.new(Mods.starter_potential(Mods.TEMPER if right else Mods.LATENT), ["nade"] if right else ["spark", "spark"])      # always the same two, for the tests

func to_save() -> Dictionary:
	return {"pot": pot, "slots": slots}

static func from_save(d: Dictionary) -> Power:
	return Power.new(d.pot, d.slots)
