class_name Why
## Why a power does what it does. The rules engine writes down what it skipped, borrowed, capped and wasted (Power.tell);
## this turns those notes into a verdict and one sentence per module, and splits a change in damage into its causes.
enum { WORKS, PARTLY, NOT }

## The four rules everything else follows from: [id, name, in one or two sentences].
const RULES := [
	["mod", "Modifiers", "A modifier changes the module behind it and every shot of the same cast, nothing later."],
	["multi", "Multicast", "Double, Triple and the like put that many modules into one cast."],
	["cycle", "Recharge", "At the end the row recharges and starts over. A modifier that stands last takes the first module along."],
	["mana", "Mana", "A module and what it leads to are paid together. When mana is short, the whole group is skipped."],
]

## The same for the plain rules of the practice room.
const PLAIN_RULES := [
	["mod", "Modifiers", "A modifier changes every shot to its right in the same cast. Shots to its left stay as they are."],
	["multi", "Multicast", "Double, Triple and the like put that many modules into one cast."],
	["cycle", "Cooldown", "Every cast is followed by one cooldown: that of the core plus that of each module played. At the end the row starts over from the left."],
	["copy", "Copies", "Copies take no extra time. The next shot comes out several times, each with part of its damage."],
	["mana", "Mana", "A module and what it leads to are paid together. When mana is short, the whole group is skipped."],
]

## code -> [subject, sentence]. The engine decides which one applies, never the editor.
const SAYS := {
	"ok": ["", "Plays every round."], "passive": ["", "Always on, wherever it sits."], "gate": ["cond", "Marks where a condition stops."], "gate_else": ["cond", "What follows plays when the condition before it fails."], "stray": ["cond", "There is no condition in front of it, so it marks nothing."],
	"some": ["", "{0}% of the time: {1}"], "more": ["mod", "Adds {0} damage a round on one target and {1} on five, with mana to spare."], "ground": ["shot", "Fire and pools on the ground never crit, only the hit does."], "direct": ["shot", "Counts for the direct hit, not for the blast."],
	"own": ["trig", "{0} hits with what it casts, not by itself. Put this behind it instead."], "load_does": ["trig", "Its damage is that of the module it casts."],
	"mana": ["mana", "Costs {1} mana, and {0}% of the time there is not enough."], "mana_group": ["mana", "Its group costs {1} mana, and {0}% of the time there is not enough."], "mana_never_group": ["mana", "Never fires: its group costs {0} mana, and it is always spent before that."], "mana_big_group": ["mana", "Never fires: its group costs {0} mana, the pool only holds {1}."], "mana_never": ["mana", "Never fires: it costs {0} mana, and it is always spent before that."], "mana_big": ["mana", "Never fires: it costs {0} mana, the pool only holds {1}."],
	"short_some": ["mana", "Sometimes plays fewer modules: the next ones cannot be paid."], "short_mana": ["mana", "What follows it cannot be paid. Then it does nothing and costs nothing."], "full": ["mana", "The pool is already full, so the mana it returns is lost."],
	"cond": ["cond", "Waits for {0}. Until then it sits out."], "cond_some": ["cond", "Plays {0}% of the time, when {1} allows it."], "else": ["cond", "Plays while the condition fails, and leaves the row when it holds."],
	"cut": ["copy", "{0} starts the row over before its turn comes."], "never": ["cycle", "Its turn never comes."],
	"borrow": ["cycle", "Last in the row, so it starts over and plays {0} once more."], "lent": ["cycle", "Plays once more at the end, for {0}."],
	"cd_free": ["cycle", "Its {0} s of delay cost nothing here: the recharge of {1} s takes longer."], "cd_lost": ["cycle", "Being {0} s faster does nothing here: the recharge of {1} s takes longer."], "cd_zero": ["limit", "The delay is already at zero."],
	"rt_free": ["cycle", "Its {0} s of recharge cost nothing here: the last delay of {1} s takes longer."], "rt_lost": ["cycle", "{0} s less recharge do nothing here: the last delay of {1} s takes longer."],
	"tail": ["cycle", "No shot stands to its right, so it is left out."], "cool_min": ["limit", "The cooldown never gets shorter than {0} s."],
	"short": ["cycle", "Nothing is left in the row for it to play."], "short_once": ["cycle", "After Refresh the row does not start over again, so it finds nothing."],
	"no_shot": ["mod", "There is no shot in this cast for it to change."], "deaf": ["mod", "Does nothing for {0}: that one does not fly or hit in this way."], "deaf_part": ["mod", "Only part of it works on {0}."], "dup": ["mod", "Another module already does this. Twice changes nothing."],
	"less": ["mod", "Costs {0} damage a round against one target."], "crowd": ["mod", "Nothing extra against one target, but {0} more a round against a group of five."],
	"cap": ["limit", "{0} is already at its limit of {1}."], "cap_part": ["limit", "Only part of it counts: {0} stops at {1}."], "crit_full": ["limit", "Critical chance is already at 100%."], "floor": ["limit", "A round never gets shorter than {0} s."],
	"many_shots": ["limit", "One cast stops at {0} shots. The rest is dropped."], "thin": ["limit", "This cast has {0} shots. With more than 10, every one of them gets weaker: {1}% here."], "many_plays": ["limit", "One cast stops at {0} modules, copies included."], "deep": ["limit", "Copies of copies stop after {0} levels."], "div_cap": ["limit", "Multiplying stops at {0} times."],
	"times": ["copy", "Plays {1} {0} times."], "div_end": ["copy", "There is nothing else in the row to multiply."], "div_mana": ["mana", "What follows it cannot be paid, so there is nothing to multiply."], "div_one": ["copy", "{0} cannot be multiplied and plays once."],
	"copies": ["copy", "Copies {0} modules."], "copies_one": ["copy", "Copies {0}."], "copy_none": ["copy", "Finds nothing to copy."], "again": ["copy", "The row was already put back once in this cast."],
	"trig_none": ["trig", "No shot follows, so there is nothing to set off."], "load_none": ["trig", "Nothing is left for it to set off. It flies as a plain shot."], "load_mana": ["mana", "What it should set off cannot be paid, so it flies as a plain shot."], "loads": ["trig", "Each one takes its own from the row:\n{0}"], "loads_empty": ["trig", "Nothing to set off:\n{0}"], "loads_some": ["trig", "{0}% of the time:\n{1}"], "load": ["trig", "Set off by {0}. Modifiers in front of that one do not reach it."],
	"does": ["shot", "Not in the damage numbers: {0}."], "fly": ["shot", "Changes how shots fly, not how hard they hit."],
}
## What a build also does and no damage number counts.
const TAGS := {"storm": "calls a thunderstorm", "weather": "takes on the element of the weather", "burn": "burns", "chill": "chills and freezes", "poison": "poisons", "wet": "soaks", "oil": "spreads oil", "bounce": "bounces off walls and ground, never off monsters", "home": "finds its target", "push": "knocks back", "steal": "heals you per hit",
	"move": "moves you", "pull": "pulls them together", "trail": "leaves a trail", "phase": "goes through walls", "critif": "crits when the target is prepared", "sometimes": "pays off on weak or frozen targets", "near": "only reaches what is close", "shield": "blocks shots", "slow": "slows them", "decoy": "makes a copy of you that draws fire", "again": "runs your last two casts again", "light": "lights up the dark", "parry": "bats shots back", "close": "hits harder within 5 m of you", "stamps": "builds up with every melee hit", "manaback": "gives back mana when it hits", "heal": "heals"}
## What each of several shots with a trigger got, one line for each: Power.loads in words.
const LOADS := {"nth": "{0} no. {1}", "range": "{0} no. {1} to {2}", "again": "{0} (from the start of the row)", "gone_one": "nothing, the first one took all that was left", "gone": "nothing, the first {0} took all that was left", "none": "nothing, the row has no more modules",
	"mana": "nothing, not enough mana for the next module", "still": "nothing, modules copied as a group take nothing from the row", "limit": "nothing, this cast is at its limit", "no_shot": "only {0}, and no shot", "bare": "no trigger, only the first one got it"}
const CAP_NAME := {"dmul": "Damage", "size": "Size", "smul": "Speed", "lmul": "Lifetime", "expl": "Blast", "split": "Splitting", "chain": "Chaining", "steal": "Healing per hit", "bounce": "Bounces", "crit": "Crit chance", "rec": "Recoil"}

static var _kept := {}

static func look(pw: Power) -> Dictionary:
	## slot -> {st, why: [[code, a, b], ...]}, most important first.
	var key := pw._key(); if _kept.has(key): return _kept[key]
	if _kept.size() > 40: _kept.clear()
	pw.sustained(); var real := pw.real      # holding the trigger, on real mana
	var gain := {}; var best := _round(pw, true, gain)      # one round with every condition true and mana to spare; what each module adds is measured here
	var ifs: bool = pw.slots.any(func(s): return s != "" and Mods.get_mod(s).has("cond")); if ifs: _round(pw, false, gain)
	var out := {}
	for i in pw.slots.size(): if pw.slots[i] != "": out[i] = _card(pw, i, real, best, gain.get(i, {}))
	_kept[key] = out
	return out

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
	var gs := groups(pw); if gs.is_empty(): return {"k": "fine", "n": 0}
	for g in gs: if g.why[0] in ["mana_big", "mana_big_group"]: return {"k": "big", "n": g.slots.size(), "cost": g.cost}
	var k: String = gs[0].k; return {"k": k, "n": gs.reduce(func(n, g): return n + (g.slots.size() if g.k == k else 0), 0)}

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
	var full := {} if tree.is_empty() else sim.est(tree); var done := []
	for l in sim._led:
		if l[1] < 0 or done.any(func(q): return q[0] == l[1] and is_same(q[1], l[0])): continue
		done.append([l[1], l[0]]); var shot: Array = l[0]; if not gain.has(l[1]): gain[l[1]] = {"n": 0, "dmg": 0.0, "pack": 0.0, "none": 0, "same": 0, "cap": [], "part": [], "deaf": 0, "halfdeaf": 0, "on": -1, "tags": {}, "full": 0, "heal": 0.0, "ground": false, "direct": false}
		var g: Dictionary = gain[l[1]]; g.n += 1
		# whose modifiers they are: [holder, key, how many shots were there before it]. Usually the cast has one set for all, with the plain rules every shot has its own
		var shots: Array = shot[1]; var parts := [[shot, 0, 1 << 30]]
		if sim.plain: shots = shots.slice(l[3]); parts = []; for k in range(l[3], shot[1].size()): if not parts.any(func(q): return is_same(q[0], shot[1][k])): parts.append([shot[1][k], 5, k])
		if tree.is_empty() or shots.is_empty(): g.none += 1; continue
		var mine := {}; var rest := {}; var all := {}; var before := {}; var upto := {}; var seen := false      # with the others, with all, with those in front, and those plus this one
		for q in sim._led:
			if not is_same(q[0], shot): continue
			var own: bool = q[1] == l[1]; seen = seen or own; sim._merge(all, q[2]); sim._merge(mine if own else rest, q[2])
			if not seen: sim._merge(before, q[2])
		sim._merge(upto, before); sim._merge(upto, mine)
		var hears := _hears(mine, shots)
		if mine.has("crit") or int(mine.get("fl", 0)) & (Mods.F_CRITX | Mods.F_CRITWET | Mods.F_CRITBURN | Mods.F_CRITOIL | Mods.F_CRITICE | Mods.F_CRITTOX): g.ground = g.ground or shots.any(func(p): var d := Mods.at(p[0]); return d.kind in ["pool", "flare"] or d.has("zone") and d.kind != "zone")
		if int(mine.get("fl", 0)) & (Mods.F_SPEED | Mods.F_FAR): g.direct = g.direct or shots.any(func(p): return Mods.at(p[0]).xd > 0.0)
		if hears[0] == 0: g.deaf += 1; g.on = hears[1]; continue
		if hears[2]: g.halfdeaf += 1; g.on = hears[1]
		var now: Dictionary = parts[-1][0][parts[-1][1]]; var share: float = parts[-1][0][6] if sim.plain else 1.0; if share < 1.0: for q in [rest, before, upto]: q["dmul"] = q.get("dmul", 1.0) * share
		var alt: Dictionary = Power._limit(rest, shot)
		var over := ""; var by := 0.0      # past a limit, or the same thing twice: then the ones in front count and the later ones do not
		for k in mine: if Power.CAPS.has(k) and k != "crit" and all.get(k, 0) > Power.CAPS[k] * maxf(by, 1.0): over = k; by = all[k] / float(Power.CAPS[k])
		var base := now
		if over != "" or _alike(mine, alt, now):
			var before_raw: float = before.get(over, 0); alt = Power._limit(before, shot); base = Power._limit(upto.duplicate(), shot)
			if _alike(mine, alt, base): g.same += 1; g.cap = [over, Power.CAPS[over]] if over != "" else []; continue
			if over != "" and before_raw >= Power.CAPS[over]: g.cap = [over, Power.CAPS[over]]
			elif over != "" and upto.get(over, 0) > Power.CAPS[over]: g.part = [over, Power.CAPS[over]]
		if mine.has("crit"):
			var least: float = shots.map(func(p): return Mods.at(p[0]).cr).min() + sim.boost.crit
			if least + alt.get("crit", 0.0) >= 1.0: g.full += 1
			elif least + base.get("crit", 0.0) > 1.001: g.part = ["crit", 1.0]
		var more := full; var less := {}
		if sim.plain: var r := _apart(sim, tree, shot, l[1], parts, base != now); less = r[0]; more = r[1]
		else: shot[0] = base; more = sim.est(tree) if base != now else full; shot[0] = alt; less = sim.est(tree); shot[0] = now
		var d: float = more.dmg - less.dmg; g.dmg += d; g.pack += more.pack - less.pack; g.heal += more.heal - less.heal
		for t in more.tags: if not less.tags.has(t): g.tags[t] = true

static func _apart(sim: Power, tree: Array, shot: Array, slot: int, parts: Array, over: bool) -> Array:
	## Plain rules: the cast without the modifier in this slot, and with it. over: something is past its limit, so the later ones do not count.
	var was := parts.map(func(q): return q[0][5]); var out := []
	for with in 2:
		for q in parts:
			var m := {"dmul": q[0][6]}; var seen := false
			for u in sim._led:
				if not is_same(u[0], shot) or u[3] > q[2]: continue
				var own: bool = u[1] == slot; seen = seen or own
				if own and with == 0 or not own and seen and over: continue
				sim._merge(m, u[2])
			q[0][5] = Power._limit(m, shot)
		out.append(sim.est(tree))
	for k in parts.size(): parts[k][0][5] = was[k]
	return out

static func _alike(keys: Dictionary, a: Dictionary, b: Dictionary) -> bool: return keys.keys().all(func(k): var none := 1.0 if k in Mods.MUL_KEYS else 0.0; return _eq(a.get(k, none), b.get(k, none)))
static func _eq(a, b) -> bool: return absf(float(a) - float(b)) < 0.0001

static func _hears(m: Dictionary, shots: Array) -> Array:
	## [parts of the modifier at least one shot reacts to, a shot that does not, whether some part is lost]
	var used := 0; var parts := 0; var odd: int = shots[0][0]
	for k in m:
		if k == "fl":
			for b in 34: if m.fl & (1 << b): parts += 1; var ok := shots.any(func(p): return not Mods.deaf(Mods.at(p[0]))[1] & (1 << b)); used += int(ok); if not ok: odd = shots[0][0]
		elif k == "blood": continue      # a price, not an effect
		else: parts += 1; var ok := shots.any(func(p): return not k in Mods.deaf(Mods.at(p[0]))[0]); used += int(ok)
	return [used, odd, used < parts]

static func _card(pw: Power, i: int, real: Power, best: Power, g: Dictionary) -> Dictionary:
	var m := Mods.get_mod(pw.slots[i]); var st := WORKS; var why := []
	if m.type == Mods.T.PASSIVE: return {"st": WORKS, "why": [["passive"]]}
	var s: Dictionary = real.said.get(i, {}); if m.has("gate"): return {"st": WORKS, "why": [["gate" if m.gate == "end" else "gate_else"]]} if s.has("paired") or best.said.get(i, {}).has("paired") else {"st": NOT, "why": [["stray"]]}
	var n: int = s.get("drawn", [0])[0]; var dry: int = s.get("mana", [0])[0]; var idle: int = s.get("cond", [0])[0]
	var often := func(c: String) -> float: return float(s[c][0]) / maxf(n, 1) if s.has(c) else 0.0
	var now := func(c: String, w: Array) -> Array: var p := float(s[c][0]) / maxf(real.rounds, 1.0); return w if p > 0.9 else ["some", clampi(roundi(100.0 * p), 1, 99), w]      # what only happens now and then says so
	if n == 0:
		var b: Dictionary = best.said.get(i, {})
		if s.has("mana") and idle == 0: var g2 := "_group" if s.mana[1] > maxf(m.mana, 0.0) else ""; return {"st": NOT, "why": [["mana_big" + g2, s.mana[1], pw.pot.mana] if s.mana[1] > pw.pot.mana else ["mana_never" + g2, s.mana[1]]]}
		if s.has("cond"): return {"st": PARTLY, "why": [["cond", s.cond[1]]]}
		if s.has("tail"): return {"st": NOT, "why": [["tail"]]}
		if s.has("cut"): return {"st": NOT, "why": [["cut", s.cut[1]]]}
		if b.has("drawn"): return {"st": PARTLY, "why": [["never"]]}
		return {"st": NOT, "why": [["never"]]}
	# what goes wrong
	if dry > 0: st = PARTLY; why.append(["mana_group" if s.mana[1] > maxf(m.mana, 0.0) else "mana", clampi(roundi(100.0 * dry / (n + dry)), 1, 99), s.mana[1]])
	if s.has("else"): st = PARTLY; why.append(["else"])
	if idle > 0: st = PARTLY; why.append(["cond_some", clampi(roundi(100.0 * n / (n + idle)), 1, 99), s.cond[1]])
	for c in ["div_end", "div_mana", "div_one", "copy_none", "trig_none", "again", "short", "short_mana", "short_once"]:
		if not s.has(c) or (Mods.is_shot(m) and c.begins_with("short")): continue      # the shot itself still flies
		var lost: bool = often.call(c) >= maxf(m.get("draw", 1), 1) - 0.01; var bad := NOT if lost and not m.has("copy") or c == "copy_none" and often.call(c) > 0.99 else PARTLY; st = maxi(st, bad)
		var q: Array = [c, s[c][2]] if c == "div_one" else (["short_some"] if c == "short_mana" and m.type != Mods.T.MOD else [c])
		if bad == NOT: why.push_front(q)      # what makes it useless comes before what makes it rare
		else: why.append(q)
	for q in _loads(real.loads.get(i, {}), n): why.append(q); if q[0] in ["load_none", "load_mana"] or _bare(q[-1]) > 0: st = maxi(st, PARTLY)
	for c in ["many_shots", "many_plays", "deep", "div_cap"]: if s.has(c): st = maxi(st, PARTLY); why.append([c, s[c][1]])
	# what it adds
	var only_time: bool = m.type == Mods.T.MOD and m.m.is_empty() and not m.has("rnd") and not m.has("burn")
	if m.type == Mods.T.MOD and not only_time and st != NOT and g.get("n", 0) > 0:
		var gn: int = g.n
		if g.none == gn:
			st = NOT
			if not s.has("short"): why.append(["no_shot"])
		elif g.deaf + g.none == gn: st = NOT; why.append(["own" if Mods.at(g.on).kind == "sentry" else "deaf", g.on])
		elif g.same + g.none + g.deaf == gn: st = NOT; why.append(["cap", g.cap[0], g.cap[1]] if not g.cap.is_empty() else ["dup"])
		elif not g.cap.is_empty() and absf(g.dmg) < 0.05 and absf(g.pack) < 0.05 and absf(g.heal) < 0.05: st = NOT; why.append(["cap", g.cap[0], g.cap[1]])
		elif g.full == gn and absf(g.dmg) < 0.05 and absf(g.pack) < 0.05: st = NOT; why.append(["crit_full"])
		else:
			if not g.part.is_empty(): st = maxi(st, PARTLY); why.append(["cap_part", g.part[0], g.part[1]])
			if g.halfdeaf == gn: st = maxi(st, PARTLY); why.append(["deaf_part", g.on])
			if g.dmg < -0.05: why.append(["less", g.dmg])
			elif g.dmg < 0.05 and g.pack > 0.05: why.append(["crowd", g.pack])
			if g.ground: why.append(["ground"])
			if g.direct: why.append(["direct"])
			if absf(g.dmg) < 0.05 and g.pack <= 0.05 and g.heal < 0.05: why.append(["does", g.tags.keys()[0]] if not g.tags.is_empty() else ["fly"])
	elif Mods.is_shot(m):
		var e := Power.estimate([{}, [[m.i, 0, 0.0, null]], []])
		if m.kind == "sentry": why.append(["load_does"])
		elif e.dmg < 0.5: why.append(["does", "heal" if e.heal > 0.0 else (e.tags.keys()[0] if not e.tags.is_empty() else "move")])
	# time
	for c in ["cd_lost", "cd_zero", "rt_lost", "floor", "cool_min"]: if often.call(c) > 0.99 and (c != "cd_zero" or m.cd < 0.0): why.append([c, absf(s[c][1]), s[c][2]])
	if only_time and m.mana >= 0 and st != NOT:
		var used: bool = s.has("cd") or s.has("rt"); if not used: st = NOT
		elif why.size() > 0 and (pw.plain or m.cd == 0.0 or m.rt == 0.0 or not (s.has("cd") and s.has("rt"))): st = maxi(st, PARTLY)
	if s.has("full"): why.append(["full"]); st = maxi(st, NOT if often.call("full") > 0.99 and only_time else PARTLY if often.call("full") > 0.3 else st)
	# worth knowing
	if s.has("borrow") and s.borrow[1] >= 0: why.append(now.call("borrow", ["borrow", s.borrow[1]]))
	for c in ["cd_free", "rt_free"]: if often.call(c) > 0.99: why.append([c, s[c][1], s[c][2]])
	if s.has("thin"): why.append(["thin", s.thin[1], s.thin[2]])
	if s.has("times"): why.append(["times", s.times[1], s.times[2]])
	if s.has("copies"): why.append(["copies_one", s.copies[2]] if s.copies[2] >= 0 else ["copies", s.copies[1]])
	if s.has("lent") and s.lent[1] >= 0: why.append(now.call("lent", ["lent", s.lent[1]]))
	if s.has("load") and s.load[1] >= 0: why.append(now.call("load", ["load", s.load[1]]))
	if g.get("dmg", 0.0) > 0.05 and st != NOT: why.append(["more", g.dmg, g.pack])
	if why.is_empty(): why.append(["ok"])
	return {"st": st, "why": why}

static func _bare(l: Array) -> int: return l.filter(func(e): return e[3] != "").size()
static func _loads(all: Dictionary, casts: int) -> Array:
	## What the shots with a trigger usually get, and the worst case when that is another one.
	if all.is_empty(): return []
	var l: Array = all.values(); var usual: Array = l.reduce(func(a, b): return b if b[0] > a[0] else a); var worst: Array = l.reduce(func(a, b): return b if _bare(b[1]) > _bare(a[1]) else a); var out := []
	for q in [usual] if _bare(worst[1]) == _bare(usual[1]) else [usual, worst]:
		var e: Array = q[1]; var first: bool = q == usual
		if e.size() == 1 and e[0][3] != "still":
			if e[0][3] != "": out.append(["load_mana" if e[0][3] == "mana" else "load_none"])
		elif not first: out.append(["loads_some", clampi(roundi(100.0 * q[0] / maxf(casts, 1)), 1, 99), e])
		else: out.append(["loads" if e.any(func(x): return not x[1].is_empty()) else "loads_empty", e])
	return out

# ------------------------------------------------------------------ what changed
static func split(a: Dictionary, b: Dictionary) -> Array:
	## Damage per second is  round / time * keep.  [[factor, before, after, its share of the change], ...]; the shares add up exactly.
	var f := [["round", a.round, b.round, 1.0], ["time", a.time, b.time, -1.0], ["keep", a.keep, b.keep, 1.0]]; var d: float = b.dmg - a.dmg
	if a.dmg < 0.01 or b.dmg < 0.01: return [["round", a.round, b.round, d], ["time", a.time, b.time, 0.0], ["keep", a.keep, b.keep, 0.0]]
	var l: float = d / log(b.dmg / a.dmg) if absf(d) > 0.0001 else a.dmg
	return f.map(func(q): return [q[0], q[1], q[2], l * log(q[2] / q[1]) * q[3]])
