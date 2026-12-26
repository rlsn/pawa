extends SceneTree
## What monsters carry, by the numbers: builds that grow with the level and not with the kind, never a much harder hit, never more shots than allowed.
##   ./gd.sh --headless -s tools/test_forge.gd        -- --show=1 also prints a few
var fails := 0
func check(what: String, ok: bool) -> void: print("  ok   " if ok else "  FAIL ", what); fails += 0 if ok else 1

func real(deck: Array) -> Array:
	## The same as Forge.look, but asks the engine.
	var p := Power.new({"name": "", "rar": 0, "shuffle": false, "casts": 1, "delay": 0.1, "rech": 0.1, "mana": 99999, "regen": 9999, "cap": deck.size(), "spread": 0.0, "always": "", "affix": {}}, deck); var out := [0, 0.0]
	for i in deck.size():
		p.mana = 99999.0; var t := p.cast(); if t.is_empty(): break
		out[0] = maxi(out[0], count(t)); out[1] = maxf(out[1], hard(t))
		if p.deck.is_empty(): break
	return out
func count(t: Array) -> int: return t[1].reduce(func(n, e): return n + 1 + int(Power.mods_of(t, e).get("split", 0)) + (count(e[3]) if e[3] != null else 0), 0)
func hard(t: Array) -> float:
	var v := 0.0
	for e in t[1]:
		var d := Mods.at(e[0]); var m := Power.mods_of(t, e); var k: float = m.get("dmul", 1.0); var plus: float = m.get("dmg", 0.0)
		v = maxf(v, maxf((d.d + plus) * k if d.d > 0.0 else 0.0, (d.xd + m.get("xdmg", 0.0) + (plus if d.d <= 0.0 else 0.0)) * k if d.x + m.get("expl", 0.0) > 0.0 else 0.0))
		if e[3] != null: v = maxf(v, hard(e[3]))
	return v

func _init() -> void:
	await process_frame
	var F = load("res://actors/forge.gd"); var DB = load("res://actors/enemy_db.gd"); Mods.get_mod("spark"); var rng := RandomNumberGenerator.new(); rng.seed = 4; var kinds: Array = DB.E.keys().filter(func(k): return k != "dummy")
	if "--show=1" in OS.get_cmdline_user_args(): for lv in [0.0, 5.0, 9.5, 14.0]: for k in ["thug", "rat", "roomba", "glitch", "cam"]: for i in 2: var d: Array = DB.build_deck(rng, k, lv, -1); print("%4.1f %-7s worth %4.1f of %4.1f %s  %s" % [lv, k, F.worth(d), F.budget(lv), str(F.look(d)), " ".join(d)])
	var last := {"n": 0.0, "w": 0.0}; var grow := true; var off := []; var many := []; var hurt := []; var born := []; var odd := []; var hits := []; var low := []; var slow := 0.0
	for lv: float in [0.0, 3.0, 6.0, 9.5, 14.0]:
		var n := 0; var s := 0.0; var h := 0.0; var by := {}
		for k in kinds: for i in 12:
			var el := i % 4 if i > 9 else -1; var t0 := Time.get_ticks_usec(); var d: Array = DB.build_deck(rng, k, lv, el); slow += Time.get_ticks_usec() - t0
			var plain: Array = d.slice(1) if el >= 0 else d; var l: Array = F.look(plain); n += 1; s += l[0]; h += l[1]; by[k] = by.get(k, 0.0) + F.worth(plain) / 12.0
			if i < 3: var q := real(plain); if q[0] != l[0] or absf(q[1] - l[1]) > 0.5: off.append([plain, l, q])
			var had: Array = DB.E[k].decks.map(func(x): return F.look(x)); var top0: int = had.map(func(x): return x[0]).max(); var top1: float = had.map(func(x): return x[1]).max()
			if l[0] > maxi(F.shots(lv) + (2 if el >= 0 else 0), top0): many.append([k, lv, l])
			if l[1] > maxf(top1 * F.HARDER, F.MILD) + 0.01: hurt.append([k, lv, l])
			if not DB.E[k].decks.any(func(x): return x.all(func(id): return id in plain)): born.append([k, plain])
			if d.size() > F.SLOTS + 1 or d.any(func(id): return Mods.get_mod(id).is_empty()): odd.append([k, d])
		var v := by.values(); v.sort(); grow = grow and s / n > last.n and v[v.size() / 2] > last.w; last = {"n": s / n, "w": v[v.size() / 2]}; hits.append(h / n)
		if lv >= 5.0: for k in by: if by[k] < last.w * 0.6: low.append([k, lv, snappedf(by[k], 0.1)])
		print("  level %4.1f: %.1f shots, worth %.1f (kinds %.1f to %.1f), hardest hit %.0f" % [lv, s / n, last.w, v[0], v[-1], h / n])
	check("more with every level", grow); check("the short count agrees with the engine %s" % str(off.slice(0, 3)), off.is_empty()); check("no cast has too many shots %s" % str(many.slice(0, 3)), many.is_empty())
	check("no hit is much harder than what they are born with %s" % str(hurt.slice(0, 3)), hurt.is_empty()); check("and on average it stays the same (%.0f, then %.0f)" % [hits[0], hits[-1]], hits[-1] < hits[0] * 1.35)
	check("everybody keeps an attack of their own %s" % str(born.slice(0, 3)), born.is_empty()); check("only modules there are, and no row too long %s" % str(odd.slice(0, 3)), odd.is_empty())
	check("deep down no kind is left far behind %s" % str(low), low.is_empty()); check("quick enough for a pack (%.2f ms each)" % (slow / 1000.0 / (kinds.size() * 60)), slow / 1000.0 / (kinds.size() * 60) < 2.0)
	_bosses(F, rng); print("failures: %d" % fails); quit(1 if fails else 0)

func _bosses(F, rng: RandomNumberGenerator) -> void:
	## The level says how much a boss brings, and not which one it is.
	var DB = load("res://actors/boss_db.gd"); var last := 0.0; var grow := true; var many := []; var hurt := []; var odd := []; var apart := []; var show := "--show=1" in OS.get_cmdline_user_args()
	for lv: float in [0.0, 1.0, 3.0, 6.0, 10.0, 12.0]:
		var sum := 0.0; var shots := 0.0; var n := 0; var by := {}
		for id in DB.B:
			var sig: String = DB.B[id].sig; var born := [0, 0.0]      # the most its own rows do before anything is added
			for q in DB.B[id].frames + DB.PLAIN: for s in DB.B[id].shots: var l0: Array = F.look(q.map(func(x): return {"S": sig, "A": s, "B": s}.get(x, x))); born = [maxi(born[0], l0[0]), maxf(born[1], l0[1])]
			for i in 30:
				var out: Array = DB.roll(rng, id, lv); if not sig in out[0] or out.size() != 3: odd.append([id, out])
				if show and i < 2: print("%4.1f %-11s %s" % [lv, id, "  |  ".join(out.map(func(d): return " ".join(d)))])
				for d in out:
					var w: float = DB.worth(d, sig); var l: Array = F.look(d); sum += w; shots += l[0]; n += 1; by[id] = by.get(id, 0.0) + w / 90.0
					if l[0] > maxi(DB.shots(lv), born[0]): many.append([id, lv, l, d])
					if d.size() > F.SLOTS or d.any(func(q): return Mods.get_mod(q).is_empty()) or d.count(sig) > 2: odd.append([id, d])
					if l[1] > maxf(born[1] * F.HARDER, F.MILD) + 0.01: hurt.append([id, lv, l, d])
		var v := by.values(); v.sort(); print("  bosses at %4.1f: worth %.1f of %.1f (%.1f to %.1f), %.1f shots" % [lv, sum / n, DB.budget(lv), v[0], v[-1], shots / n]); grow = grow and sum / n > last; last = sum / n
		if v[-1] > v[0] * 1.6: apart.append([lv, v])
	check("a boss brings more with every level", grow); check("whoever it is %s" % str(apart), apart.is_empty()); check("no cast has too many shots %s" % str(many.slice(0, 3)), many.is_empty())
	check("no hit is much harder than what they are born with, for bosses too %s" % str(hurt.slice(0, 3)), hurt.is_empty()); check("the first power is always about its signature, and only modules there are %s" % str(odd.slice(0, 3)), odd.is_empty())
