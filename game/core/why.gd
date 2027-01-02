class_name Why
## Why a power does what it does. The rules engine writes down what it skipped, borrowed, capped and wasted (Power.tell);
## this turns those notes into a verdict and one sentence per module, and splits a change in damage into its causes.
enum { WORKS, PARTLY, NOT }

## The few rules everything else follows from: [id, name, in one or two sentences].
const RULES := [
	["mod", "Modifiers", "A modifier changes every shot to its right in the same cast. What stands to its left stays as it is."],
	["multi", "Multicast", "A group is a shot with the modifiers in front of it and whatever it sets off. A cast plays one group, Double Cast plays two."],
	["cycle", "Recharge", "The row plays once from left to right, recharges and starts over. What has no shot to its right is left out, and costs nothing. Only a Revolving Door lets it go on from the start."],
	["time", "Waits", "Everything in one cast shares one wait: that of the potential, plus or minus that of each module. A Chainsaw cast together with an axe takes its time off the axe. In a cast of its own it does not."],
	["trig", "Triggers", "A trigger shot carries the next group and casts it at everything it hits. That group adds no cast delay. Modifiers in front of the trigger do not reach it. Triggers inside of triggers repeat 24 times a cast at most."],
	["boost", "Damage", "Added damage comes first. Then percentages on modifiers add up: two of +25% make +50%. What depends on the hit multiplies on top, such as crits, speed, closeness and weather. So do perks and drinks."],
	["copy", "Copies", "Copies cost no mana, no time and no charges. Copy-Paste and the like share out the damage: more shots, each a bit weaker, more in all. A copier even reaches modules that never get a turn of their own."],
	["mana", "Mana", "A module and what it leads to are paid together. When mana is short, the power waits until the whole next cast can be paid. Nothing cheaper goes first. Only what costs more than the pool holds is skipped."],
]

## code -> [subject, sentence]. The engine decides which one applies, never the editor.
const SAYS := {
	"ok": ["", "Plays every round."], "passive": ["", "Always on, wherever it sits."], "gate": ["cond", "Marks where a condition stops."], "gate_else": ["cond", "What follows plays when the condition before it fails."], "stray": ["cond", "There is no condition in front of it, so it marks nothing."],
	"some": ["", "{0}% of the time: {1}"], "more": ["mod", "Adds {0} damage a round on one target and {1} on five, with mana to spare."], "ground": ["shot", "Fire and pools on the ground never crit, only the hit does."], "direct": ["shot", "Counts for the direct hit, not for the blast."],
	"own": ["trig", "{0} hits with what it casts, not by itself. Put this behind it instead."], "load_does": ["trig", "Its damage is that of the module it casts."],
	"mana": ["mana", "Costs {1} mana, and {0}% of the time there is not enough."], "mana_group": ["mana", "Its group costs {1} mana, and {0}% of the time there is not enough."], "mana_never_group": ["mana", "Never fires: its group costs {0} mana, and it is always spent before that."], "mana_big_group": ["mana", "Never fires: its group costs {0} mana, the pool only holds {1}."], "mana_never": ["mana", "Never fires: it costs {0} mana, and it is always spent before that."], "mana_big": ["mana", "Never fires: it costs {0} mana, the pool only holds {1}."],
	"short_some": ["mana", "Sometimes plays fewer modules: the next ones cannot be paid."], "short_mana": ["mana", "What follows it cannot be paid. Then it does nothing and costs nothing."], "full": ["mana", "The pool is already full, so the mana it returns is lost."], "full_part": ["mana", "The pool is nearly full, so a part of the mana it returns is lost."],
	"cond": ["cond", "Waits for {0}. Until then it sits out."], "cond_some": ["cond", "Plays {0}% of the time, when {1} allows it."], "else": ["cond", "Plays while the condition fails, and leaves the row when it holds."],
	"cut": ["copy", "{0} starts the row over before its turn comes."], "never": ["cycle", "Its turn never comes."], "spent": ["limit", "No charges left. Beating a boss brings them back."],
	"tail": ["cycle", "No shot stands to its right, so it is left out."],
	"short": ["cycle", "Nothing is left in the row for it to play."], "short_part": ["cycle", "Wants {0} groups, but only {1} to its right."], "short_mixed": ["cycle", "Shuffled: takes {1} groups along on average, {0} at most."], "short_once": ["cycle", "After Refresh the row does not start over again, so it finds nothing."],
	"no_shot": ["mod", "There is no shot in this cast for it to change."], "deaf": ["mod", "Does nothing for {0}: that one does not fly or hit in this way."], "deaf_part": ["mod", "Only part of it works on {0}."], "dup": ["mod", "Another module already does this. Twice changes nothing."],
	"less": ["mod", "Costs {0} damage a round against one target."], "crowd": ["mod", "Nothing extra against one target, but {0} more a round against a group of five."],
	"faster": ["time", "Everything in one cast shares one wait. This cuts that of its cast from {0} to {1} s."], "faster_alone": ["time", "It is cast alone, so it saves only its own wait. Cast together with others it takes time off theirs."], "faster_any": ["time", "Takes time off the whole cast, whatever is in it."],
	"late": ["limit", "There is no wait left for it to shorten."], "late_part": ["limit", "{0}% of the time it takes off is wasted, because no wait is left."],
	"copied_only": ["copy", "{0} plays it as a copy. It gets no turn of its own."], "copied": ["copy", "{0} copies it as well."], "lent_only": ["copy", "{0} in your other power plays it. It gets no turn of its own here."], "lent": ["copy", "{0} in your other power plays it as well."],
	"wrap": ["cycle", "Nothing is left to its right, so it goes on from the start of the row."], "short_round": ["cycle", "Even from the start, the row has less for it to play than it could."], "loops": ["cycle", "The row goes round: at its end, what wants more goes on from the start."], "loops_not": ["cycle", "Nothing at the end of this row wants more, so it changes nothing."],
	"gives_none": ["mod", "No shot of this cast stands to its right, so nobody gets its bonus."],
	"many_plays": ["limit", "One cast stops at {0} modules, copies included."],
	"times": ["copy", "Plays {1} {0} times."], "div_end": ["copy", "There is nothing else in the row to multiply."], "div_mana": ["mana", "What follows it cannot be paid, so there is nothing to multiply."], "div_one": ["copy", "{0} cannot be multiplied and plays once."],
	"copies": ["copy", "Copies {0} modules."], "copies_one": ["copy", "Copies {0}."], "copy_none": ["copy", "Finds nothing to copy."], "again": ["copy", "The row was already put back once in this cast."],
	"trig_none": ["trig", "No shot follows, so there is nothing to set off."], "load_none": ["trig", "Nothing is left for it to set off. It flies as a plain shot."], "load_mana": ["mana", "What it should set off cannot be paid, so it flies as a plain shot."], "loads": ["trig", "What each one takes along:\n{0}"], "loads_empty": ["trig", "Nothing to set off:\n{0}"], "loads_some": ["trig", "{0}% of the time:\n{1}"], "load": ["trig", "Set off by {0}. Modifiers in front of that one do not reach it."],
	"does": ["shot", "Not in the damage numbers: {0}."], "fly": ["shot", "Changes how shots fly, not how hard they hit."],
}
## What a build also does and no damage number counts.
const TAGS := {"stuns": "stuns", "sleeps": "puts monsters to sleep", "roots": "holds monsters in place", "lifts": "lifts monsters off the ground", "hushes": "keeps monsters from attacking", "scares": "makes monsters forget about you", "shrinks": "shrinks monsters", "bleeds": "hurts monsters that move", "links": "links monsters to each other", "weakens": "makes the next hits harder", "ends": "ends monsters outright", "mixed": "has a different effect every time", "bait": "lures monsters away", "helps": "helps you and does no damage itself", "bare": "ignores armour", "coins": "knocks coins loose", "maybe": "does more at the right moment", "hex": "turns monsters into animals", "storm": "calls a thunderstorm", "weather": "takes on the element of the weather", "burn": "burns", "chill": "chills and freezes", "poison": "poisons", "wet": "soaks", "oil": "spreads oil", "bounce": "bounces off walls and ground, never off monsters", "home": "finds its target", "push": "knocks back", "steal": "heals you per hit",
	"move": "moves you", "pull": "pulls them together", "trail": "leaves a trail", "phase": "goes through walls", "pats": "heals friends", "cling": "finds your friends", "critif": "crits when the target is prepared", "sometimes": "pays off on weak or frozen targets", "near": "only reaches what is close", "shield": "blocks shots", "slow": "slows them", "decoy": "makes a copy of you that draws fire", "again": "runs your last two casts again", "light": "lights up the dark", "jumps": "jumps to the next monster", "door": "starts right at a monster", "credit": "hits harder next to your other shots", "parry": "bats shots back", "close": "hits harder within 5 m of you", "stamps": "builds up with every melee hit", "manaback": "gives back mana when it hits", "heal": "heals"}
## What each of several shots with a trigger got, one line for each: Power.loads in words.
const LOADS := {"nth": "{0} no. {1}", "range": "{0} no. {1} to {2}", "gone_one": "nothing, the first one took all that was left", "gone": "nothing, the first {0} took all that was left", "none": "nothing, the row has no more modules",
	"mana": "nothing, not enough mana for the next group", "still": "nothing, modules copied as a group take nothing from the row", "limit": "nothing, this cast is at its limit", "no_shot": "only {0}, and no shot", "bare": "no trigger, only the first one got it"}

static var _kept := {}

static func look(pw: Power) -> Dictionary:
	## slot -> {st, why: [[code, a, b], ...]}, most important first.
	var key := pw._key(); if _kept.has(key): return _kept[key]
	if _kept.size() > 40: _kept.clear()
	pw.sustained(); var real := pw.real      # holding the trigger, on real mana
	var gain := {}; var best := _round(pw, true, gain)      # one round with every condition true and mana to spare; what each module adds is measured here
	var ifs: bool = pw.slots.any(func(s): return s != "" and Mods.get_mod(s).has("cond")); if ifs: _round(pw, false, gain)
	var out := {}
	var lent := {}; if not pw.other_pot.is_empty() and pw.other.any(func(s): return s is String and s != "" and (Mods.get_mod(s).get("copy", "") == "other" or Mods.get_mod(s).has("cross"))):      # what the other power borrows from this one
		var o := Power.new(pw.other_pot, pw.other); o.other = pw.slots; o.grow = pw.grow; o.regen_mult = pw.regen_mult; o.tidy = pw.tidy; o.live = pw.live; o.sustained(); lent = o.real.lends
	for i in pw.slots.size(): if pw.slots[i] != "": out[i] = _borrowed(pw, i, _card(pw, i, real, best, gain.get(i, {})), real, lent)
	_kept[key] = out
	return out

static func _borrowed(pw: Power, i: int, d: Dictionary, real: Power, lent: Dictionary) -> Dictionary:
	## A module does not have to be drawn to be played: copiers reach behind Refresh, past the end of the row and into the other power.
	var s: Dictionary = real.said.get(i, {}); var alone: bool = s.has("drawn") or pw.card(i).type == Mods.T.PASSIVE; var why := []
	if s.has("copied"): why.append(["copied" if alone else "copied_only", s.copied[1]])
	if lent.has(i): why.append(["lent" if alone or not why.is_empty() else "lent_only", lent[i][1]])
	if why.is_empty(): return d
	if alone: return {"st": d.st, "why": d.why + why}
	var dear: bool = d.why[0][0] in UNPAID or d.why[0][0] == "cond"      # its own turn is only waiting for mana, or for a condition
	return {"st": PARTLY if d.why[0][0] in UNPAID else WORKS, "why": why + (d.why if dear else [])}

const PAID := ["mana", "mana_group"]; const UNPAID := ["mana_never", "mana_never_group", "mana_big", "mana_big_group"]
static func kind(d: Dictionary) -> String:
	## What sort of trouble a card is in: "" none, "mana", "after" (something behind it cannot be paid), "wait" for a condition, "idle", or "part".
	if d.st == WORKS: return ""
	var w: Array = d.why[0]; if w[0] == "some": w = w[2]
	if w[0] in PAID or w[0] in UNPAID: return "mana"
	if w[0] in ["short_some", "short_mana", "div_mana", "load_mana"]: return "after"
	if w[0] in ["cond", "cond_some", "else"]: return "wait"
	return "idle" if d.st == NOT else "part"

static func groups(pw: Power) -> Array:
	## Modules with the same trouble for the same reason, together, worst first: [{k, slots, why, and for mana: pct skipped, cost}, ...].
	var l := look(pw); var out := []; var by := {}
	for i in l:
		var k := kind(l[i]); if k == "": continue
		var w: Array = l[i].why[0]; var id := str([k, w])
		if by.has(id): by[id].slots.append(i); continue
		var g := {"k": k, "slots": [i], "why": w}
		if k == "mana": g.pct = float(w[1]) if w[0] in PAID else 100.0; g.cost = float(w[2] if w[0] in PAID else w[1]); if g.pct < 5.0: continue      # hardly ever
		by[id] = g; out.append(g)
	if out.any(func(g): return g.k == "mana"): out = out.filter(func(g): return g.k != "after")      # the same shortage, seen from in front
	else: for g in out: if g.k == "after": g.k = "part"
	const RANK := {"mana": 0, "idle": 1, "part": 2, "wait": 3}
	out.sort_custom(func(a, b): return a.slots[0] < b.slots[0] if a.k == b.k and a.get("pct", 0.0) == b.get("pct", 0.0) else (a.get("pct", 0.0) > b.get("pct", 0.0) if a.k == b.k else RANK[a.k] < RANK[b.k]))
	return out

static func sum(pw: Power) -> Dictionary:
	## The one thing to say about a power first: {k: big, mana, idle, part, wait or fine, n: how many modules, cost}.
	var gs := groups(pw)
	for g in gs: if g.why[0] in ["mana_big", "mana_big_group"]: return {"k": "big", "n": g.slots.size(), "cost": g.cost}
	if purse(pw)[2] > 0: return {"k": "mana", "n": 0}      # no module of its own: the whole row waits
	if gs.is_empty(): return {"k": "fine", "n": 0}
	var k: String = gs[0].k; return {"k": k, "n": gs.reduce(func(n, g): return n + (g.slots.size() if g.k == k else 0), 0)}

static func purse(pw: Power) -> Array:
	## What the mana allows: [used a second while held, coming back a second, 0 fine, 1 short or 2 something is never paid].
	var ss := pw.sustained(); return [maxf(ss.spend + ss.kept, 0.0), pw.pot.regen * pw.regen_mult + ss.kept, 0 if ss.keep >= 0.97 else (2 if ss.big else 1)]

static func casts(pv: Array) -> Array:
	## The slots of every cast, from left to right. What an earlier one has played already stays with that one.
	var had := {}
	return pv.map(func(g):
		var out := []; for t in g.trace: if t[0] >= 0 and not had.has(t[0]): had[t[0]] = true; out.append(t[0])
		out.sort(); return out)

static func _round(pw: Power, on: bool, gain: Dictionary) -> Power:
	var sim := pw._sim(); sim.tell = true; sim.pot = pw.pot.duplicate(); sim.pot.mana = 1000000; sim.pot.shuffle = false; sim.mana = 1000000.0; sim._purse = pw.pot.mana
	if on: for k in sim.cond: sim.cond[k] = true
	sim._fill()
	for _i in 12:
		if on: sim._alt.clear()
		var tree := sim.cast(); _weigh(sim, tree, gain)
		if sim._fresh: break
		sim.tick(sim.wait_cast); sim.mana = 1000000.0
	return sim

static func _weigh(sim: Power, tree: Array, gain: Dictionary) -> void:
	## What every modifier of this cast really changed: the cast once more without it.
	var done := []
	for l in sim._led:
		if l[1] < 0 or done.any(func(q): return q[0] == l[1] and is_same(q[1], l[0])): continue
		done.append([l[1], l[0]]); var shot: Array = l[0]; if not gain.has(l[1]): gain[l[1]] = {"n": 0, "dmg": 0.0, "pack": 0.0, "none": 0, "same": 0, "deaf": 0, "halfdeaf": 0, "on": -1, "tags": {}, "heal": 0.0, "ground": false, "direct": false}
		var g: Dictionary = gain[l[1]]; g.n += 1
		if tree.is_empty() or shot[1].is_empty(): g.none += 1; continue
		# whose modifiers it is a part of: those of the cast, and those that shots in front of a later modifier stay with. [the modifiers, how many of the entries here went into them]
		var here: Array = sim._led.filter(func(q): return is_same(q[0], shot)); var held := [[shot[0], here.size()]]; for f in sim._froze: if is_same(f[0], shot): held.append(f.slice(1))
		var heard := false; var half := false; var same := false; var odd = -1
		for h in held:
			var mods: Dictionary = h[0]; var led: Array = here.slice(0, h[1]); if not led.any(func(q): return q[1] == l[1]): continue
			var shots: Array = shot[1].filter(func(p): return is_same(Power.mods_of(shot, p), mods)); if shots.is_empty(): continue
			var mine := {}; var rest := {}; var before := {}; var upto := {}; var seen := false      # this one, the others, those in front, and those plus this one
			for q in led:
				var own: bool = q[1] == l[1]; seen = seen or own; sim._merge(mine if own else rest, q[2])
				if not seen: sim._merge(before, q[2])
			sim._merge(upto, before); sim._merge(upto, mine)
			var hears := _hears(mine, shots)
			if mine.has("crit") or int(mine.get("fl", 0)) & (Mods.F_CRITX | Mods.F_CRITWET | Mods.F_CRITBURN | Mods.F_CRITOIL | Mods.F_CRITICE | Mods.F_CRITTOX): g.ground = g.ground or shots.any(func(p): var d := Mods.at(p[0]); return d.kind in ["pool", "flare"] or d.has("zone") and d.kind != "zone")
			if int(mine.get("fl", 0)) & (Mods.F_SPEED | Mods.F_FAR): g.direct = g.direct or shots.any(func(p): return Mods.at(p[0]).xd > 0.0)
			if hears[0] == 0: odd = hears[1]; continue
			if hears[2]: half = true; odd = hears[1]
			var now := mods.duplicate(); var alt := Power._settle(rest, shot); var base := now
			if _alike(mine, alt, now):      # the same thing twice: then the ones in front count and the later ones do not
				alt = Power._settle(before, shot); base = Power._settle(upto.duplicate(), shot)
				if _alike(mine, alt, base): same = true; continue
			heard = true; _become(mods, base); var more := sim.est(tree); _become(mods, alt); var less := sim.est(tree); _become(mods, now)
			g.dmg += more.dmg - less.dmg; g.pack += more.pack - less.pack; g.heal += more.heal - less.heal
			for t in more.tags: if not less.tags.has(t): g.tags[t] = true
		if odd is String or odd >= 0: g.on = odd
		if heard: g.halfdeaf += int(half)
		elif same: g.same += 1
		else: g.deaf += 1

static func _become(m: Dictionary, what: Dictionary) -> void: var to := what.duplicate(); m.clear(); m.merge(to)      # every shot that holds it sees the change
static func _alike(keys: Dictionary, a: Dictionary, b: Dictionary) -> bool: return keys.keys().all(func(k): var none := 1.0 if k in Mods.MUL_KEYS else 0.0; return _eq(a.get(k, none), b.get(k, none)))
static func _eq(a, b) -> bool: return absf(float(a) - float(b)) < 0.0001

static func _hears(m: Dictionary, shots: Array) -> Array:
	## [parts of the modifier at least one shot reacts to, a shot that does not, whether some part is lost]
	var used := 0; var parts := 0; var odd = shots[0][0]
	for k in m:
		if k.begins_with("n_"): continue      # how many of a flag, which counts already
		if k == "fl":
			for b in 36: if m.fl & (1 << b): parts += 1; var ok := shots.any(func(p): return not Mods.deaf(Mods.at(p[0]))[1] & (1 << b)); used += int(ok); if not ok: odd = shots[0][0]
		elif k == "blood": continue      # a price, not an effect
		else: parts += 1; var ok := shots.any(func(p): return not k in Mods.deaf(Mods.at(p[0]))[0]); used += int(ok)
	return [used, odd, used < parts]

static func _card(pw: Power, i: int, real: Power, best: Power, g: Dictionary) -> Dictionary:
	var m := pw.card(i); var st := WORKS; var why := []
	if pw.spent(i): return {"st": NOT, "why": [["spent"]]}
	if m.pas.has("loop") if m.has("pas") else false: return {"st": WORKS, "why": [["loops"]]} if real.said.values().any(func(q): return q.has("wrap")) or best.said.values().any(func(q): return q.has("wrap")) else {"st": NOT, "why": [["loops_not"]]}
	if m.type == Mods.T.PASSIVE: return {"st": WORKS, "why": [["passive"]]}
	var s: Dictionary = real.said.get(i, {}); if m.has("gate"): return {"st": WORKS, "why": [["gate" if m.gate == "end" else "gate_else"]]} if s.has("paired") or best.said.get(i, {}).has("paired") else {"st": NOT, "why": [["stray"]]}
	var n: int = s.get("drawn", [0])[0]; var dry: int = s.get("mana", [0])[0]; var idle: int = s.get("cond", [0])[0]
	var often := func(c: String) -> float: return float(s[c][0]) / maxf(n, 1) if s.has(c) else 0.0
	var now := func(c: String, w: Array) -> Array: var p := float(s[c][0]) / maxf(real.rounds, 1.0); return w if p > 0.9 else ["some", clampi(roundi(100.0 * p), 1, 99), w]      # what only happens now and then says so
	if n == 0:
		var b: Dictionary = best.said.get(i, {})
		if s.has("mana") and idle == 0: var g2 := "_group" if s.mana[1] > maxf(m.mana, 0.0) else ""; return {"st": NOT, "why": [["mana_big" + g2, s.mana[1], pw.pot.mana] if s.mana[1] > pw.pot.mana else ["mana_never" + g2, s.mana[1]]]}
		if s.has("cond"): return {"st": PARTLY, "why": [["cond", s.cond[1]]]}
		if s.has("cut"): return {"st": NOT, "why": [["cut", s.cut[1]]]}
		if s.has("tail") or b.has("tail"): return {"st": NOT, "why": [["tail"]]}
		if b.has("drawn"): return {"st": PARTLY, "why": [["never"]]}
		return {"st": NOT, "why": [["never"]]}
	# In a shuffled row chance decides what stands to its right, and no arranging changes that. It is only worth a warning when the row does not even hold enough.
	var mixed: bool = pw.pot.shuffle and not pw.tidy; var mates := range(pw.slots.size()).filter(func(k): return k != i and pw.slots[k] != "" and pw._makes(k)).size(); var luck: bool = mixed and mates >= maxi(m.get("draw", 1), 1)
	# what goes wrong
	if dry > 0: st = PARTLY; why.append(["mana_group" if s.mana[1] > maxf(m.mana, 0.0) else "mana", clampi(roundi(100.0 * dry / (n + dry)), 1, 99), s.mana[1]])
	if s.has("else"): st = PARTLY; why.append(["else"])
	if idle > 0: st = PARTLY; why.append(["cond_some", clampi(roundi(100.0 * n / (n + idle)), 1, 99), s.cond[1]])
	for c in ["div_end", "div_mana", "div_one", "copy_none", "trig_none", "again", "short", "short_mana", "short_once", "dup"]:
		if not s.has(c) or (Mods.is_shot(m) and c.begins_with("short")): continue      # the shot itself still flies
		var lost: bool = often.call(c) >= maxf(m.get("draw", 1), 1) - 0.01; var bad := NOT if lost and not m.has("copy") or c == "copy_none" and often.call(c) > 0.99 else PARTLY; if bad == PARTLY and luck and c in CHANCE: bad = WORKS
		st = maxi(st, bad)
		var q: Array = [c, s[c][2]] if c == "div_one" else (["short_some"] if c == "short_mana" and m.type != Mods.T.MOD else (["short_round"] if c == "short" and s.has("wrap") else [c]))
		if q[0] == "short" and bad != NOT and m.get("draw", 1) > 1: q = ["short_mixed" if luck else "short_part", int(m.draw), snappedf(m.draw - often.call(c), 0.1)]      # it gets some of what it wants
		if bad == NOT: why.push_front(q)      # what makes it useless comes before what makes it rare
		else: why.append(q)
	for q in _loads(real.loads.get(i, {}), n): why.append(q); if q[0] in ["load_none", "load_mana"] or _bare(q[-1]) > 0: st = maxi(st, WORKS if luck and q[0] != "load_mana" else PARTLY)
	for c in ["many_plays"]: if s.has(c): st = maxi(st, PARTLY); why.append([c, s[c][1]])
	# what it adds
	var only_time: bool = m.type == Mods.T.MOD and m.m.is_empty() and not m.has("rnd") and not m.has("burn")
	if m.type == Mods.T.MOD and not only_time and st != NOT and g.get("n", 0) > 0:
		var gn: int = g.n
		if g.none == gn:
			st = NOT
			if not s.has("short"): why.append(["no_shot"])
		elif g.deaf + g.none == gn: st = NOT; why.append(["own" if Mods.at(g.on).kind == "sentry" else "deaf", g.on])
		elif g.same + g.none + g.deaf == gn: st = NOT; why.append(["dup"])
		else:
			if g.halfdeaf == gn: st = maxi(st, PARTLY); why.append(["deaf_part", g.on])
			if g.dmg < -0.05: why.append(["less", g.dmg])
			elif g.dmg < 0.05 and g.pack > 0.05: why.append(["crowd", g.pack])
			if g.ground: why.append(["ground"])
			if g.direct: why.append(["direct"])
			if absf(g.dmg) < 0.05 and g.pack <= 0.05 and g.heal < 0.05: why.append(["does", g.tags.keys()[0]] if not g.tags.is_empty() else ["fly"])
	elif Mods.is_shot(m):
		var e := Power.estimate([{}, [[m.key, 0, 0.0, null]], []])
		if m.has("gives") and g.get("n", 0) > 0 and g.none + g.deaf == g.n and not luck: st = maxi(st, PARTLY); why.append(["gives_none"])
		if m.kind == "sentry": why.append(["load_does"])
		elif e.dmg < 0.5: why.append(["does", "heal" if e.heal > 0.0 else (e.tags.keys()[0] if not e.tags.is_empty() else "move")])
	# time
	var w: Array = real.waste.get(i, [0.0, 0.0]); var lost := w[0] / maxf(w[1], 0.001) as float
	if lost > 0.97: why.append(["late"]); st = maxi(st, NOT) if only_time else st
	elif lost > 0.1: why.append(["late_part", roundi(lost * 100.0)]); st = maxi(st, PARTLY) if only_time and lost > 0.4 and not mixed else st
	var f := _faster(pw, i, m, mixed) if m.cd < 0.0 and lost <= 0.97 and st != NOT else []
	if not f.is_empty(): why.insert(0 if st == WORKS else why.size(), f)
	if s.has("full"): var all: bool = s.full[1] > -0.8 * m.mana; why.append(["full" if all else "full_part"]); st = maxi(st, NOT if often.call("full") > 0.99 and only_time and all else PARTLY if often.call("full") > 0.3 else st)
	# worth knowing
	if s.has("wrap"): why.append(now.call("wrap", ["wrap"]))
	if s.has("times"): why.append(["times", s.times[1], s.times[2]])
	if s.has("copies"): why.append(["copies_one", s.copies[2]] if s.copies[2] >= 0 else ["copies", s.copies[1]])
	if s.has("load") and s.load[1] >= 0: why.append(now.call("load", ["load", s.load[1]]))
	if g.get("dmg", 0.0) > 0.05 and st != NOT: why.append(["more", g.dmg, g.pack])
	if why.is_empty(): why.append(["ok"])
	return {"st": st, "why": why}

const CHANCE := ["div_end", "copy_none", "trig_none", "again", "short", "short_once"]
static func _faster(pw: Power, i: int, m: Dictionary, mixed: bool) -> Array:
	## Whom a module that takes time off a cast speeds up.
	if mixed: return ["faster_any"]
	for g in pw.preview():
		if g.nowait or not g.trace.any(func(t): return t[0] == i): continue
		if Mods.is_shot(m) and g.trace.all(func(t): return t[0] == i): return ["faster_alone"]
		var without := maxf(Power.shorter(pw.pot.delay + g.cd[0], g.cd[1] + m.cd), Power.TICK); return ["faster", without, g.delay] if without - g.delay > 0.005 else []
	return []

static func _bare(l: Array) -> int: return l.filter(func(e): return e[2] != "").size()
static func _loads(all: Dictionary, casts: int) -> Array:
	## What the shots with a trigger usually get, and the worst case when that is another one.
	if all.is_empty(): return []
	var l: Array = all.values(); var usual: Array = l.reduce(func(a, b): return b if b[0] > a[0] else a); var worst: Array = l.reduce(func(a, b): return b if _bare(b[1]) > _bare(a[1]) else a); var out := []
	for q in [usual] if _bare(worst[1]) == _bare(usual[1]) else [usual, worst]:
		var e: Array = q[1]; var first: bool = q == usual
		if e.size() == 1 and e[0][2] != "still":
			if e[0][2] != "": out.append(["load_mana" if e[0][2] == "mana" else "load_none"])
		elif not first: out.append(["loads_some", clampi(roundi(100.0 * q[0] / maxf(casts, 1)), 1, 99), e])
		else: out.append(["loads" if e.any(func(x): return not x[1].is_empty()) else "loads_empty", e])
	return out

# ------------------------------------------------------------------ who does what
static var _bills := {}
static func bill(pw: Power) -> Dictionary:
	## One round with the trigger held and mana to spare, taken apart: {dmg, time, mana, back, rows: slot -> {dmg, adds, time, mana}}. Slot -1 is the potential.
	## dmg, time and mana of the rows add up to those of the round. adds is how much of the damage a modifier is behind: two may be behind the same, so those do not add up.
	var key := pw._key(); if _bills.has(key): return _bills[key]
	if _bills.size() > 10: _bills.clear()
	var ss := pw.sustained(); var sim := pw._sim(); sim.tell = true; sim._map = true; sim._purse = pw.pot.mana; sim.pot = pw.pot.duplicate(); sim.pot.mana = 1000000; sim.mana = 1000000.0
	var rows := {-1: {"dmg": 0.0, "adds": 0.0, "time": 0.0, "mana": 0.0}}; for i in pw.slots.size(): if pw.slots[i] != "": rows[i] = rows[-1].duplicate()
	var t := 0.0; var had := 0; var n := 0; var dmg := 0.0; var gain := {}; var was := {}; var t0 := Time.get_ticks_msec(); var want := 8 if pw.pot.shuffle and not pw.tidy else 2; var on := false      # an Every Other needs two
	for _i in 600:
		on = on or sim._fresh and (had >= 30 or t >= 2.0)      # by then a build has done for itself what it does, such as stamps and fire
		if on and n == 0 and was.is_empty(): was = {"waste": sim.waste.duplicate(true)}
		sim._fade(t); var tree := sim.cast()
		if tree.is_empty() and not sim.has_cards(): break
		if on:
			_weigh(sim, tree, gain)
			for c in sim._clock: if rows.has(c[0]): rows[c[0]].time += c[2] + (0.0 if sim._nowait else c[1])
			for q in sim.trace: if rows.has(q[0]): rows[q[0]].mana += pw.card(q[0]).mana
			if not tree.is_empty(): var all: float = sim.est(tree).dmg; dmg += all; _credit(sim, tree, all, rows)
		sim._leave(tree, t); var dt := maxf(sim.wait_cast, sim.wait_rech); sim.tick(dt); t += dt; sim.mana = 1000000.0
		if not (sim._fresh or sim._refresh): continue
		had += 1; if on: n += 1; if n >= want or Time.get_ticks_msec() - t0 > 40: break
	var each := maxf(n, 1.0); var k: float = ss.round / dmg if dmg > 0.01 else 0.0; var rest: float = ss.time; var mana: float = ss.spend * ss.time; var paid := mana
	for i in rows:
		var q: Dictionary = rows[i]; if i < 0: q.dmg *= k; continue
		var lost: float = sim.waste[i][0] - was.waste.get(i, [0.0])[0] if n > 0 and sim.waste.has(i) else 0.0
		q.dmg *= k; q.adds = gain[i].dmg * k if gain.has(i) else 0.0; q.pack = gain[i].pack * k if gain.has(i) else 0.0; q.time = (q.time + lost) / each; q.mana /= each; rest -= q.time; paid -= q.mana
	rows[-1].time = rest; for i in rows: if i >= 0 and pw.card(i).has("burn"): rows[i].mana += paid; break      # it takes what there is
	_bills[key] = {"dmg": ss.round, "time": ss.time, "mana": mana, "back": pw.pot.regen * pw.regen_mult * ss.time + ss.kept * ss.time, "keep": ss.keep, "rows": rows}
	return _bills[key]

static func _credit(sim: Power, shot: Array, all: float, rows: Dictionary) -> void:
	## Hands what a shot tree does to the modules its shots came out of. What a trigger sets off counts for itself, not for the trigger.
	var l := []; var sum := 0.0; var seen := {}
	for p in shot[1]:
		var id := hash([sim._from(p), p]); if not seen.has(id): var bare: Array = p.duplicate(); bare[3] = null; var one: float = sim.est([shot[0], [bare], shot[2]]).dmg; seen[id] = [one, sim.est([shot[0], [p], shot[2]]).dmg if p[3] != null else one]
		l.append([p] + seen[id]); sum += seen[id][1]
	if sum < 0.001: return
	for q in l:
		var k: float = all / sum; var i := sim._from(q[0]); if rows.has(i): rows[i].dmg += q[1] * k
		if q[0][3] != null: _credit(sim, q[0][3], (q[2] - q[1]) * k, rows)

# ------------------------------------------------------------------ what changed
static var _crowds := {}
static func crowd(pw: Power) -> Dictionary:
	## What holding the trigger does to a packed group of five. Being surrounded is what such a group means, so If: Surrounded holds
	## here, while plain play (sustained) leaves it false.
	var ss := pw.sustained()
	if pw.live.get("mob", false) or not pw.slots.any(func(s): return s != "" and pw.word_of(s).get("cond", "") == "mob"): return ss
	var k := pw._key(); if _crowds.has(k): return _crowds[k]
	var p := Power.new(pw.pot, pw.slots); p.other = pw.other; p.other_pot = pw.other_pot; p.grow = pw.grow; p.regen_mult = pw.regen_mult; p.tidy = pw.tidy; p.boost = pw.boost; p.live = pw.live.merged({"mob": true}, true)
	if _crowds.size() > 20: _crowds.clear()
	_crowds[k] = p.sustained(); return _crowds[k]

static func split(a: Dictionary, b: Dictionary) -> Array:
	## Damage per second is  round / time * keep.  [[factor, before, after, its share of the change], ...]; the shares add up exactly.
	var f := [["round", a.round, b.round, 1.0], ["time", a.time, b.time, -1.0], ["keep", a.keep, b.keep, 1.0]]; var d: float = b.dmg - a.dmg
	if a.dmg < 0.01 or b.dmg < 0.01: return [["round", a.round, b.round, d], ["time", a.time, b.time, 0.0], ["keep", a.keep, b.keep, 0.0]]
	var l: float = d / log(b.dmg / a.dmg) if absf(d) > 0.0001 else a.dmg
	return f.map(func(q): return [q[0], q[1], q[2], l * log(q[2] / q[1]) * q[3]])
