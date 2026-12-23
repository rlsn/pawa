class_name Power
extends RefCounted
## One power: a potential (the "wand") plus an ordered row of modules.
## The casting rules follow Noita: deck -> hand -> discard, modifiers draw the next card,
## triggers open a nested shot that draws its own cards, and drawing past the end wraps.
##
## A cast returns a shot tree:  shot = [mods:Dictionary, projectiles:Array, formation:Array]
##                              projectile = [module_index, trigger_kind, trigger_delay, shot|null]

const MAX_PROJ := 48
const MAX_DEPTH := 24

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
var other: Array = []            # the other power's slots, for Cross-Promotion
var cond := {"low": false, "air": false, "mob": false, "alt": false}

# per-cast scratch
var _rt := 0.0
var _wrapped := false
var _cd0 := false
var _refresh := false
var _count := 0
var _depth := 0
var _starved := false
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
	if pot.shuffle: _shuffle(deck)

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
	_rt = pot.rech
	_wrapped = false; _cd0 = false; _refresh = false; _starved = false
	_count = 0; _depth = 0; _level = 0
	trace.clear()
	cond.alt = not cond.alt
	var shot := _new_shot()
	if pot.always != "": _play(shot, Mods.get_mod(pot.always), -1)
	for i in int(pot.casts): _draw(shot, false)
	discard.append_array(hand)
	hand.clear()
	var cd: float = 0.0 if _cd0 else maxf(pot.delay + shot[3], 0.0)
	wait_cast = maxf(cd, 0.016)
	if _refresh:
		_fill()
		wait_rech = 0.0
	elif deck.is_empty() or _wrapped:
		wait_rech = maxf(_rt, 0.0)
		rech_total = maxf(wait_rech, 0.01)
		_fill()
	if shot[1].is_empty():
		if _starved: wait_cast = maxf(wait_cast, 0.15)
		return []
	shot.resize(3)
	return shot

func _new_shot() -> Array:
	return [{}, [], [], 0.0]     # mods, projectiles, formation, cast delay

func _draw(shot: Array, can_wrap: bool) -> void:
	## Draw one playable card, skipping any the mana pool cannot afford.
	while true:
		if deck.is_empty():
			if not can_wrap or discard.is_empty(): return
			deck = discard.duplicate()
			discard.clear()
			if pot.shuffle: _shuffle(deck)
			else: deck.sort()
			_wrapped = true
		var i: int = deck.pop_front()
		var m := Mods.get_mod(slots[i])
		if m.mana > mana:
			_starved = true
			discard.append(i)
			if _wrapped and deck.is_empty(): return
			continue
		mana = minf(mana - m.mana, pot.mana)
		hand.append(i)
		trace.append([i, _level])
		_play(shot, m, i)
		return

func _play(shot: Array, m: Dictionary, slot: int) -> void:
	_depth += 1
	if _depth > MAX_DEPTH or _count >= MAX_PROJ:
		_depth -= 1
		return
	shot[3] += m.cd
	_rt += m.rt
	match m.type:
		Mods.T.PROJ:
			if m.get("cd0", false): _cd0 = true
			for _n in int(m.n):
				if _count >= MAX_PROJ: break
				_count += 1
				var kind: int = m.tk
				var n: int = m.tn
				if shot[0].has("_trig"):
					if kind == 0: kind = shot[0]._trig
					n += 1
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
			if m.has("trig"): shot[0]["_trig"] = m.trig
			if slot >= 0: _draw(shot, true)
		Mods.T.MULTI:
			if m.has("m"): _merge(shot[0], m.m)
			if m.has("form"): shot[2] = m.form
			for _i in int(m.draw): _draw(shot, true)
		Mods.T.META:
			_meta(shot, m, slot)
	_depth -= 1

func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if k in Mods.MUL_KEYS: a[k] = a.get(k, 1.0) * b[k]
		elif k in Mods.OR_KEYS: a[k] = a.get(k, 0) | b[k]
		else: a[k] = a.get(k, 0) + b[k]

func _meta(shot: Array, m: Dictionary, slot: int) -> void:
	if m.has("dup"):
		_draw(shot, true)
		if hand.is_empty(): return
		var last: int = trace[-1][0] if not trace.is_empty() else -1
		# replay the card drawn right after this one
		for t in trace.size():
			if trace[t][0] == slot and t + 1 < trace.size(): last = trace[t + 1][0]
		if last < 0 or last == slot: return
		var lm := Mods.get_mod(slots[last])
		if lm.type == Mods.T.META: return
		for _i in int(m.dup) - 1: _play(shot, lm, last if lm.type == Mods.T.PROJ or lm.type == Mods.T.MULTI else -1)
	elif m.has("copy"):
		var cards: Array[int] = []
		for i in slots.size():
			if slots[i] == "" or i == slot: continue
			var ty: int = Mods.get_mod(slots[i]).type
			if ty != Mods.T.META and ty != Mods.T.PASSIVE: cards.append(i)
		if cards.is_empty(): return
		match m.copy:
			"first": cards = [cards[0]]
			"last": cards = [cards[-1]]
		for i in cards:
			var cm := Mods.get_mod(slots[i])
			_play(shot, cm, -1)
			if m.copy != "all" and cm.type == Mods.T.MOD: _draw(shot, true)
	elif m.has("cross"):
		for s in other:
			var cm := Mods.get_mod(s) if s is String and s != "" else {}
			if cm.is_empty() or cm.has("trig"): continue
			if cm.type == Mods.T.MOD: _merge(shot[0], cm.m)
			elif cm.type == Mods.T.PROJ: _play(shot, cm, -1)
	elif m.has("refresh"):
		_refresh = true
	elif m.has("cond"):
		if cond.get(m.cond, false):
			_draw(shot, true)
		elif not deck.is_empty():
			# skip the gated card, then carry on drawing
			discard.append(deck.pop_front())
			_draw(shot, true)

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
	sim.other = other
	sim.pot = pot.duplicate()
	sim.pot.mana = 1000000
	sim.pot.shuffle = false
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
	var m: Dictionary = shot[0]
	for p in shot[1]:
		var d := Mods.at(p[0])
		t += ((d.d + m.get("dmg", 0.0)) if d.d > 0.0 else 0.0) * m.get("dmul", 1.0) + (d.xd + m.get("xdmg", 0.0)) * m.get("dmul", 1.0)
		if p[3] != null: t += est_damage(p[3])
	return t

func to_save() -> Dictionary:
	return {"pot": pot, "slots": slots}

static func from_save(d: Dictionary) -> Power:
	return Power.new(d.pot, d.slots)
