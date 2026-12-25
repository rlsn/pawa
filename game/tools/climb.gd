extends SceneTree
## What the floors after the first one do to builds. Takes the eleven representative builds as they are when THE ALGORITHM falls for the first
## time and climbs with them: real loot, real prices, the real tickets of the bosses, the same forecast the editor shows. Then it sets what comes
## out against the health of what they meet, always relative to the end of the first floor, because the forecast is only good for comparing.
##   ./gd.sh --headless -s tools/climb.gd -- [--floors=10] [--seeds=2] [--kits=frequency,burst] [--how=smart,average,careless,focus,wide,odd]
## --from=<file> --lines=0,1,2 climbs with whole builds instead, printed by tools/balance.gd --show=1.
## --express=1 takes the express whenever the last floor was twice as easy as the first.
## --dump=1,8,16 also prints the builds themselves, for the bot scene "ramp", which takes them into the real fight.
## --deals=1 prints what every ticket would have added.
## --ledger=1 also prints what came in, what it was spent on and which levels were free: |coins so far|paid for upgrades|left|hearts|bought|found|tickets taken
## How somebody plays:  smart    buys whatever adds the most per coin and takes the ticket that adds the most
##                      average  spreads coins over what is in use, and picks the best of what looks good at a glance (a third of the time wrong)
##                      focus    puts every coin into the one module that gains the most from it, and takes mergers for it
##                      wide     upgrades everything evenly and takes what potentials learn: more slots, more modules
##                      odd      upgrades everything evenly and takes shots inside of shots and its own ideas
##                      careless buys at random, for the bag as well, and takes any ticket
const LIKES := {"focus": ["merge", "cargo", "idea"], "wide": ["slot", "cast", "always", "affix", "mana"], "odd": ["cargo", "idea", "always", "cast"]}
const KILLS := 45              # in each of the five regions a floor asks for, counting a camp
const HEARTS := 0.25           # of the coins go into staying alive
var L; var F; var E; var B; var K
var rng := RandomNumberGenerator.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

var secs := 24.0      # shorter while somebody weighs up what to do
func held(p: Power, mult: float) -> float:
	p.boost = {"dm": mult, "crit": 0.0}; p.cond.merge({"near": true}, true); return maxf(Power._run(p._sim(), secs, false).dmg, 0.01)
func both(st: Dictionary) -> float:
	var n := 0.0
	for p in st.ps: n += held(p, st.mult)
	return n

func hands(st: Dictionary) -> Array:      # both of them, for the real fight
	var l: Array = st.ps.map(func(p): return [p.pot, p.slots]); if l.size() < 2: l.append([Mods.starter_potential(true), []])
	return l
func price(st: Dictionary, id: String, up: int) -> int: return F.cost(id, up, st.own.get(id, []))
func word(st: Dictionary, id: String) -> void:
	for p in st.ps: p.grow[id] = Mods.word(id, st.ups.get(id, 0), st.own.get(id, []))

func spend(st: Dictionary, how: String) -> void:
	## Hearts first, then upgrades until the coins run out.
	var purse: float = st.gold * HEARTS
	while purse >= 120 + 60 * st.hearts: purse -= 120 + 60 * st.hearts; st.gold -= 120 + 60 * st.hearts; st.hearts += 1
	var use := {}
	for p in st.ps: for s in p.slots: if s != "": use[s] = true
	for _n in 60:
		var can: Array = use.keys().filter(func(id): return price(st, id, st.ups.get(id, 0)) <= st.gold)
		if can.is_empty(): return
		var id: String = can[rng.randi() % can.size()]
		if how == "careless" and rng.randf() < 0.5: st.gold -= price(st, id, st.ups.get(id, 0)); continue      # something else in the bag
		if how == "focus":
			if not st.has("main") or not use.has(st.main):      # the one that gains the most from ten upgrades
				var now := both(st); var best := 0.0; st.main = id
				for q in use: st.ups[q] = st.ups.get(q, 0) + 10; word(st, q); var g := both(st) / now; st.ups[q] -= 10; word(st, q); if g > best: best = g; st.main = q
			if not st.main in can: return
			id = st.main
		if how in ["average", "wide", "odd"]: can.sort_custom(func(a, b): return price(st, a, st.ups.get(a, 0)) < price(st, b, st.ups.get(b, 0))); id = can[0]
		if how == "smart":
			var now := both(st); var best := 0.0
			for q in can:
				st.ups[q] = st.ups.get(q, 0) + 1; word(st, q); var g: float = (both(st) / now - 1.0) / price(st, q, st.ups[q] - 1); st.ups[q] -= 1; word(st, q)
				if g > best: best = g; id = q
			if best <= 0.0: return
		st.gold -= price(st, id, st.ups.get(id, 0)); st.ups[id] = st.ups.get(id, 0) + 1; word(st, id); st.bought += 1; st.paid += price(st, id, st.ups[id] - 1)

func take(st: Dictionary, k: String) -> void:
	if k.begins_with("merge:"): var a := k.split(":"); st.own[a[1]] = st.own.get(a[1], []) + [a[2]]; word(st, a[1])
	elif k.begins_with("core:"):
		var p: Power = st.ps[int(k.get_slice(":", 1)) % st.ps.size()]; for i in 2 if F.pays("core") else 1: Mods.learn(p.pot, k.substr(7))
		p.set_slots(p.slots)
		if "slot" in k: _fill(st, p)
	else: st.perks.erase(k); st.mult *= {"glass": 1.5, "crit": 1.15}.get(k, 1.0)

func _fill(st: Dictionary, p: Power) -> void:
	## A new slot: the best of eight modules out of the bag, in front or at the end.
	var ids: Array = st.bag.keys(); if ids.is_empty(): return
	var row: Array = p.slots.slice(0, p.slots.find("")) if "" in p.slots else p.slots; var best := held(p, st.mult); var out: Array = p.slots.duplicate()
	for _i in 8:
		var id: String = ids[rng.randi() % ids.size()]
		for l in [[id] + row, row + [id]]:
			if l.size() > p.pot.cap: continue
			p.set_slots(l); var v := held(p, st.mult); if v > best: best = v; out = p.slots.duplicate()
	p.set_slots(out)

func idea(st: Dictionary) -> String:
	## The best of a dozen things to do with what is in the bag.
	var hosts := []; for p in st.ps: for s in p.slots: if s != "" and not s in hosts and Mods.is_shot(Mods.get_mod(s)): hosts.append(s)
	var best := 0.0; var out := ""
	if hosts.is_empty(): return ""
	for _i in 40:
		var h: String = hosts[rng.randi() % hosts.size()]; var id: String = st.bag.keys()[rng.randi() % st.bag.size()]
		if not Mods.can_merge(h, id) or Mods.astray(Mods.get_mod(id).get("m", {})): continue
		var g := gain(st, "merge:%s:%s" % [h, id]); if g > best: best = g; out = "merge:%s:%s" % [h, id]
	return out

func gain(st: Dictionary, k: String) -> float:
	if k == "idea":
		var own_i := idea(st); return gain(st, own_i) if own_i != "" else 1.0
	if not ":" in k: return 1.02
	var own: Dictionary = st.own.duplicate(true); var pots: Array = st.ps.map(func(p): return p.pot.duplicate(true)); var rows: Array = st.ps.map(func(p): return p.slots.duplicate()); var g: Dictionary = st.ps[0].grow.duplicate(); take(st, k)
	var v := both(st); st.own = own
	for i in st.ps.size(): st.ps[i].pot = pots[i]; st.ps[i].grow = g.duplicate(); st.ps[i].set_slots(rows[i])
	return v / st.now

func _kind(k: String) -> String:
	if k.begins_with("core:"): return k.get_slice(":", 2)
	if k.begins_with("merge:"): return "cargo" if Mods.is_shot(Mods.db[k.get_slice(":", 2)]) else "merge"
	return k if k == "idea" else "perk"

func deal(st: Dictionary, how: String) -> void:
	var l: Array = F.tickets(rng, st.ps, st.ps[0].grow, st.perks, false, st.bag.keys(), 42 - st.perks.size()); if l.is_empty(): return
	var k: String = l[rng.randi() % l.size()]
	if LIKES.has(how):      # the first thing on the list that does not hurt
		st.now = both(st); var best := 0.0
		for q in l: var g := gain(st, q) + (100.0 if _kind(q) in LIKES[how] and gain(st, q) > 0.97 else 0.0); if g > best: best = g; k = q
	if how == "smart" or how == "average" and rng.randf() < 0.67:
		st.now = both(st); var best := 0.0
		for q in l: var g := gain(st, q); if g > best: best = g; k = q
	if arg("deals", "") != "": st.now = both(st); print("DEAL|%s|%d|%s" % [how, F.n, "|".join(l.map(func(q): return "%s=%.3f" % [_kind(q), gain(st, q)]))])
	st.why = k
	if k == "idea":
		k = idea(st)
		if k == "": return
	if k.begins_with("merge:") and (k.get_slice(":", 2) in F.SIGNED or k.get_slice(":", 2).begins_with("add_")): st.rare += 1
	take(st, k); var kind := "idea" if st.why == "idea" else _kind(k); st.took[kind] = st.took.get(kind, 0) + 1

func _init() -> void:
	await process_frame
	L = load("res://core/loot.gd"); F = load("res://core/floors.gd"); E = load("res://actors/enemy.gd"); B = load("res://actors/boss.gd"); K = load("res://tools/builds.gd").KIT; var DB = load("res://actors/enemy_db.gd")
	var top := int(arg("floors", "10")); var kits := arg("kits", ",".join(K.map(func(k): return k[0]))).split(","); var hows := arg("how", "smart,average,careless").split(",")
	var runs := []
	for k in K: if k[0] in kits: for how in hows: runs.append([k[0], how, k])
	if arg("from", "") != "":      # whole builds, both hands, out of tools/balance.gd --show=1
		runs = []; var l := FileAccess.get_file_as_string(arg("from", "")).split("\n", false)
		for i in arg("lines", "0").split(","): for how in hows: var q: Dictionary = JSON.parse_string(l[int(i)].trim_prefix("BUILD ")); runs.append(["%s%s" % [q.skill, i], how, q])
	for k in runs: for sd in int(arg("seeds", "2")):
		var how: String = k[1]; rng.seed = hash([k[0], how, sd, arg("salt", "")]); F.clear(); var ps := []; var q: Dictionary = {} if k[2] is Array else k[2]
		if not q.is_empty(): for z in q.ps: ps.append(Power.new(z[0], z[1]))
		else: var pot := Mods.pot_base(k[2][1], 3); pot.cap = maxi(pot.cap, k[2][4].size()); ps.append(Power.new(pot, k[2][4]))
		var st := {"ps": ps, "ups": {}, "own": {}, "gold": 600.0, "hearts": int(q.get("hearts", 5)), "perks": range(36).map(func(i): return "x%d" % i) + ["glass", "crit"], "mult": q.get("mult", float(arg("mult", "1"))), "bought": 0, "free": 0, "paid": 0, "took": {}, "bag": {}, "rare": 0, "now": 0.0, "easy": false}
		var d0 := both(st); var h0: float = B.health("algorithm", 10.0); var w0 := 1.0 + 0.24 * 10.0; var f := 1
		if arg("dump", "") != "": print("BUILD ", JSON.stringify({"skill": "%s-%s" % [k[0], how], "f": 1, "lv": 10, "dps": d0, "ref": d0, "mult": st.mult, "hearts": st.hearts, "ps": hands(st), "ups": {}, "own": {}}))
		while f < top:
			var doors: Array = F.doors("%s%s%d" % [k[0], how, sd], f); var fast: bool = arg("express", "") != "" and st.easy; F.put([doors[2].f if fast else doors[0].f, [], doors[2 if fast else rng.randi() % 2].gift]); f = F.n; var got := 0.0; var shut := []
			for r in 5:
				var b: int = [rng.randi() % 10, 10][int(r == 4)]; var bi := Geo.LEVEL.find(b); var lv: float = F.lv(bi) + r * 0.12 + 0.2
				for i in KILLS:
					var ty: String = DB.pick(rng, bi); var el := rng.randi() % 4 if rng.randf() < F.elites(lv) else -1; var d: Dictionary = L.enemy(rng, DB.E[ty], lv, el, DB.build_deck(rng, ty, lv, el), 8.0); got += d.gold
					for it in d.items: _find(st, it)
				var w: Dictionary = L.boss(rng, "hoa", F.lv(bi), false); got += w.gold; for it in w.items: _find(st, it)
				for i in 4: for it in L.chest(rng, 1, lv): _find(st, it); got -= 70 * (1.0 + 0.22 * lv) * 0.5      # half of them are free, once their camp is beaten
				got *= 2.0 if F.pays("cash") else 1.0; secs = 8.0; st.gold += maxf(got, 0.0); st.all = st.get("all", 0.0) + maxf(got, 0.0); got = 0.0; deal(st, how); spend(st, how)
			secs = 24.0
			var v := both(st); var hp: float = B.health("algorithm", F.end(f)); var dm: float = (1.0 + 0.24 * F.end(f)) / w0; var body: float = (100.0 + 25.0 * st.hearts) / 225.0
			st.easy = v / d0 > 2.0 * hp / h0
			var top_up: int = st.ups.values().max() if not st.ups.is_empty() else 0
			print("CLIMB|%s|%s|%d|%d|%.2f|%.2f|%.3f|%.2f|%d|%d|%d|%d|%d" % [k[0], how, sd, f, v / d0, hp / h0, (hp / h0) / (v / d0), dm / body, top_up, st.own.values().reduce(func(a, q): return a + q.size(), 0), st.ps.reduce(func(a, p): return a + p.pot.get("up", 0), 0), st.rare, st.bought])
			if arg("ledger", "") != "": print("LEDGER|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%s" % [k[0], how, sd, f, st.get("all", 0.0), st.paid, st.gold, st.hearts, st.bought, st.free, JSON.stringify(st.took)])
			if arg("dump", "") != "" and (str(f) in arg("dump", "").split(",")): print("BUILD ", JSON.stringify({"skill": "%s-%s" % [k[0], how], "f": f, "lv": 10, "dps": v, "ref": d0, "mult": st.mult, "hearts": st.hearts, "ps": hands(st), "ups": st.ups, "own": st.own}))
	F.clear(); quit()

func _find(st: Dictionary, it) -> void:
	if it is String and it.begins_with("m:"):
		var id: String = it.substr(2); st.bag[id] = true; if st.ps.any(func(p): return id in p.slots) and st.ups.get(id, 0) < F.n - 1: st.free += F.n - 1 - st.ups.get(id, 0); st.ups[id] = F.n - 1; word(st, id)
	elif it is String and it == "heart": st.hearts += 1
