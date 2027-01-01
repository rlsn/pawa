extends SceneTree
## Holds what an AI teammate carries (actors/mate_kit.gd) to its promises: legal builds without a dead module, as strong as their level asks, the same everywhere.
##   ./gd.sh --headless -s tools/test_mate_kit.gd
##   ./gd.sh --headless -s tools/test_mate_kit.gd -- --sweep=50 [--levels=0,1,2] [--roles=damage] [--world=map|plus|waves]
## --sweep takes that many teammates of every role at every level and prints how strong they are, whether their mana lasts and how long each took to make.
const EARLIEST := [0, 0, 2, 3, 7, 5]      # the level from where on modules of each rarity turn up in builds
var K; var fails := 0; var parts := 0      # parts: how many of the six got to their end. A script that breaks off fails nothing by itself
func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n); fails += 0 if ok else 1
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d
func row(q: Dictionary) -> Array: return q.slots.filter(func(s): return s != "")
func fresh(level: int, role: String, sd: int) -> Dictionary: K._jobs.clear(); return K.make(level, role, sd)

func held(kit: Dictionary) -> Dictionary:
	## Both hands by Power.sustained(), which knows nothing of all this. A hand that waits for its own effect to end counts one round in that time.
	var ps: Array = K.arm(kit); var out := {"dmg": 0.0, "pack": 0.0, "keep": 1.0, "lasts": INF, "heal": 0.0, "shots": 0.0}
	for i in 2:
		var s: Dictionary = ps[i].sustained(); var again: float = kit.powers[i].use.again; var part: float = minf(s.time / again, 1.0) if again > 0.0 else 1.0
		if not K.hits(kit.powers[i]): out.heal += s.heal; continue
		out.dmg += (s.dmg if again <= 0.0 else s.round / maxf(again, s.time)); out.pack += s.pack * part; out.shots += ps[i].preview().reduce(func(n, g): return n + g.n, 0) / maxf(s.time, 0.02) * part
		if again <= 0.0: out.keep = minf(out.keep, s.keep); out.lasts = minf(out.lasts, s.lasts)
	out.dmg *= kit.real; return out

func _init() -> void:
	await process_frame
	K = load("res://actors/mate_kit.gd"); Mods.get_mod("spark")
	if arg("sweep", "") != "": sweep(int(arg("sweep", "50"))); quit(); return
	rows(); same(); strong(); worlds(); missing(); follows()
	check("every part got to its end", parts == 6); print("%d failures" % fails); quit(1 if fails else 0)

func rows() -> void:
	print("builds")
	check("every banned module exists", K.NEVER.keys().all(func(k): return not Mods.get_mod(k).is_empty())); var pg = root.get_node("Game").PERKS
	var mine: Array = K.PERKS.values().reduce(func(n, l): return n + l, [])
	for r in K.THEMES: for t in K.THEMES[r]: mine.append_array(K.THEMES[r][t].get("perks", []))
	check("and every perk works for a teammate", mine.all(func(k): return pg.has(k) and k in load("res://actors/mate.gd").PERKS))
	var bad := []; var idle := []; var early := []; var tight := []; var none := []
	for role in K.THEMES: for name in K.THEMES[role]:
		var t: Dictionary = K.THEMES[role][name]
		for h in ["a", "b"]: for lv in t[h][3]: for shot in t[h][2].split("|"):
			var l := Array(t[h][3][lv].split(" ")).map(func(w): return shot if w == "*" else w); var at := "%s %d%s %s" % [name, lv, h, " ".join(l)]; var perks: Array = K._perks(role, t, lv, 1)
			for id in l:
				var no: String = K.why_not(id, perks); if no != "": bad.append("%s: %s %s" % [at, id, no])
				if lv < EARLIEST[Mods.get_mod(id).rar]: early.append("%s: %s" % [at, id])
			var b := Mods.pot_base(t[h][1], K.GRADE[mini(lv, 10)]) if lv > 0 else Mods.starter_potential(t[h][0]); if l.size() > Mods.pot_range(b, "cap")[1]: tight.append(at)
			for i in l.size():      # without it there has to be less of something
				var p := Power.new(b.merged({"cap": maxi(b.cap, l.size())}, true), l); var less := l.duplicate(); less.remove_at(i); var q := Power.new(p.pot, less); var x := p.sustained(); var y := q.sustained(); var use: Dictionary = K.use(p); var wos: Dictionary = K.use(q)
				if not (x.dmg > y.dmg * 1.02 or x.pack > y.pack * 1.02 or x.heal > y.heal * 1.02 or x.tags.keys().any(func(k): return not y.tags.has(k)) or use.near > wos.near * 1.02 or use.again > wos.again * 1.02 or use.far > wos.far * 1.02 or use.for == "friend" and p.preview()[0].n > q.preview()[0].n): idle.append("%s: %s" % [at, l[i]])
			if not Power.new(b, l).slots.any(func(s): return s != "" and Mods.is_shot(Mods.get_mod(s))): none.append(at)
	check("nothing in them that a teammate should not carry %s" % str(bad), bad.is_empty()); check("nothing that nobody has yet at that level %s" % str(early), early.is_empty())
	check("every row fits a potential that can drop %s" % str(tight), tight.is_empty()); check("every module does something %s" % str(idle), idle.is_empty()); check("every hand has a shot %s" % str(none), none.is_empty())
	for id in ["nade", "rocket", "boom", "tnt", "tele", "blink", "lift", "nuke", "bat", "if_low", "grudge", "rc_up", "kb", "desk"]: if K.why_not(id) == "": check("%s stays out" % id, false)
	parts += 1

func same() -> void:
	print("the same everywhere")
	var off := []; var bites := []; var worst := 0
	for i in 12:
		var lv: int = [0, 3, 7, 10][i % 4]; var role: String = K.ROLES[i % 3]; var a := fresh(lv, role, i); var b := fresh(lv, role, i); K._jobs.clear(); var n := 1
		var t := Time.get_ticks_usec(); while not K.ahead(lv, role, i, 0): worst = maxi(worst, Time.get_ticks_usec() - t); n += 1; t = Time.get_ticks_usec()
		t = Time.get_ticks_usec(); var c: Dictionary = K.make(lv, role, i); t = Time.get_ticks_usec() - t; bites.append(n)
		if var_to_str(a) != var_to_str(b) or var_to_str(a) != var_to_str(c): off.append([lv, role, i])
		if var_to_str(K.grow(K.make(0, role, i), lv, "auto", i)) != var_to_str(a): off.append(["grow", lv, role, i])
	check("the same level, role and seed give the same kit, in one go, in bites and grown %s" % str(off), off.is_empty()); print("    %d to %d bites, the longest %.2f ms" % [bites.min(), bites.max(), worst / 1000.0])
	for role in K.ROLES:
		var kinds := {}; for sd in 50: kinds[str(fresh(6, role, sd).powers.map(row))] = true
		check("%s: %d builds among 50 teammates of one level" % [role, kinds.size()], kinds.size() >= 9)
	var g: Dictionary = K.make(2, "guard", 5); var up: Dictionary = K.grow(g, 8, "guard", 5); check("it keeps its idea and its perks when it grows (%s)" % g.theme, up.theme == g.theme and g.perks == up.perks.slice(0, g.perks.size()))
	g.powers[0].slots[0] = "nuke"; check("whoever changes a kit does not change the next one", K.make(2, "guard", 5).powers[0].slots[0] != "nuke")
	parts += 1

func strong() -> void:
	print("strength")
	var off := []; var dry := []; var bonus := []; var odd := []; var hp := []
	for lv in 11: for role in K.ROLES: for sd in 8:
		var kit := fresh(lv, role, sd); var s := held(kit); var k: float = s.dmg / K.target(lv, role); bonus.append(1.0 + kit.stats.dmg); if bonus[-1] < 0.7 * K.SHARE * K.WORK[role] or bonus[-1] > 3.33 * K.SHARE: odd.append([lv, role, kit.theme, snappedf(bonus[-1], 0.01)])
		if absf(k - 1.0) > (0.03 if lv > 0 else 0.06): off.append([lv, role, kit.theme, snappedf(k, 0.01)])
		if s.keep < 0.85: dry.append([lv, role, kit.theme, snappedf(s.keep, 0.01)])
		if kit.max_hp < 100.0 * Floors.vigor(lv) - 1.0: hp.append([lv, role])
	check("both triggers held do what the level asks for %s" % str(off), off.is_empty()); check("and the mana lasts %s" % str(dry), dry.is_empty())
	check("the build does it and not the bonus (x%.2f to x%.2f) %s" % [bonus.min(), bonus.max(), str(odd)], odd.is_empty()); check("nobody is weaker than a player of that level", hp.is_empty())
	var mend := []
	for lv in [2, 6, 10]: for sd in 6:
		var kit := fresh(lv, "support", sd); var q: Dictionary = kit.powers[1]; var p: Power = K.arm(kit)[1]; mend.append(p.est(p._sim().cast()).heal / q.use.again / (100.0 * Floors.vigor(lv)))
	check("a healing hand gives back %.1f%% to %.1f%% of your health a second" % [mend.min() * 100, mend.max() * 100], mend.all(func(v): return absf(v / K.MEND - 1.0) < 0.05))
	parts += 1

func worlds() -> void:
	print("beyond the map")
	var ok := func(lv: int, what: String) -> void:
		for role in K.ROLES: var kit := fresh(lv, role, 3); var k: float = held(kit).dmg / K.target(lv, role); check("%s, level %d, %s: x%.2f of what it should, bonus x%s, %s" % [what, lv, role, k, String.num_scientific(1.0 + kit.stats.dmg), kit.powers.map(func(q): return q.grow.values())], absf(k - 1.0) < 0.03 and is_finite(kit.max_hp))
	Floors.plus = 1; ok.call(10, "NG+1"); ok.call(24, "NG+1"); Floors.plus = 9; ok.call(100, "NG+9"); Floors.plus = 0
	Floors.put([8, [], ""]); ok.call(int(Floors.level()), "wave 8"); Floors.put([120, [], ""]); ok.call(int(Floors.level()), "wave 120"); Floors.put([600, [], ""]); ok.call(int(Floors.level()), "wave 600"); Floors.clear()
	var a := fresh(12, "damage", 1); Floors.plus = 1; var b: Dictionary = K.make(12, "damage", 1); Floors.plus = 0; check("the same level in another kind of world is another kit", a.stats.dmg != b.stats.dmg)
	parts += 1

func missing() -> void:
	print("what a team is missing")
	var pot := Mods.pot_base(6, 2); var one := func(a: Array, b: Array, perks := []) -> String: return K.auto([[[Power.new(pot, a), Power.new(pot, b)], perks]])
	var tough := ["vits", "thick", "block"]
	for q in [      # left hand, right hand, perks, who comes
		[["laser", "laser"], ["frost", "slash"], [], "support heal"], [["zap"], ["m_zap", "laser"], [], "support wet"], [["fire", "fire"], ["laser"], [], "support oil"], [["laser", "plan"], ["laser"], [], "support heal"], [["laser"], ["fire"], tough, "support oil"],      # nothing is badly missing
		[["nail", "nail"], ["pulse"], [], "guard ctrl"], [["bat", "pan"], ["jab"], [], "guard ctrl"], [["nail", "nail"], ["pulse"], ["vits", "thick"], "guard ctrl"],                     # no way to stop a crowd, and nothing to take it with
		[["nail", "nail"], ["webs"], [], "support heal"], [["bat", "pan"], ["jab", "webs"], [], "support heal"],                                                                                        # they can stop one
		[["nail", "nail"], ["pulse"], tough, "damage pack"], [["bat", "pan"], ["jab"], ["vamp"], "damage far"], [["steal", "nail"], ["nail"], [], "damage pack"], [["bat", "pan"], ["jab"], ["potluck"], "damage far"]]:      # they look after themselves
		var r: String = one.call(q[0], q[1], q[2]); var kit := fresh(4, r, 1); check("%s and %s %s: %s, so %s" % [q[0], q[1], q[2], r, kit.theme], r.begins_with(q[3]) and q[3].get_slice(" ", 1) in K.THEMES[kit.role][kit.theme].good)
	var shy := [[Power.new(pot, ["nail", "nail"]), Power.new(pot, ["pulse"])], []]; var hardy := [shy[0], tough]; check("one of two who cannot look after themselves is enough", K.auto([shy, hardy]).begins_with("guard") and K.auto([hardy, hardy]).begins_with("damage"))
	# what real runs put together, see mate_lab.gd. With the perks people have by then, and once more with some that heal
	var bank := FileAccess.get_file_as_string("res://tools/mate_lab_builds.txt").split("\n", false); var G = root.get_node("Game"); var all := ["vits", "crit", "thick", "dash", "cardio", "legday", "bogo", "commis"]
	for more in [[], ["vamp"]]:
		var n := {"damage": 0, "guard": 0, "support": 0}; for i in 50:
			var q: Dictionary = JSON.parse_string(bank[int(i * bank.size() / 50.0)]); var ps: Array = q.ps.map(func(x): var w: Dictionary = G.fair_power({"pot": x[0], "slots": x[1]}); return Power.new(w.pot, w.slots)); n[K.auto([[ps, all.slice(0, int(q.lv)) + more]]).get_slice(" ", 0)] += 1
		print("    50 builds of real runs%s: %s" % [", with Night Shift" if more else "", n]); check("  most of them get a supporter", n.support >= 30)
		check("  some who are swamped a guard, and nobody one who only shoots" if more.is_empty() else "  and those who heal themselves and lack something one who shoots", n.guard in range(1, 15) and n.damage == 0 if more.is_empty() else n.damage > 0 and n.guard == 0)
	var lame := []; for lv in [0, 1, 4]: for sd in 12:      # whoever is called in for something does it from the first level on
		for q in [["support heal", "heal"], ["damage zap", "zap"], ["guard ctrl", "ctrl"], ["support wet", "wet"], ["damage pack", "pack"]]:
			var kit := fresh(lv, q[0], sd); var got: Array = K.arm(kit).map(func(p): return p.sustained()); var ids: Array = row(kit.powers[0]) + row(kit.powers[1]); var ok := false
			match q[1]:
				"heal": ok = got.any(func(s): return s.heal > 0.0)
				"zap": ok = ids.any(func(id): return Floors._wets(Mods.get_mod(id), Mods.ZAP))
				"wet": ok = got.any(func(s): return s.tags.has("wet"))
				"ctrl": ok = got.any(func(s): return K.HOLDS.any(func(k): return s.tags.has(k)))
				"pack": ok = lv < 2 or got.any(func(s): return s.pack > s.dmg * 1.3)
			if not ok: lame.append([lv, q[0], kit.theme])
	check("and does what it came for from the first level on %s" % str(lame), lame.is_empty())
	var hot := Mods.pot_base(6, 2); hot.always = "m_fire"; check("a team counts as burning when its potential does it", "-water" in K.auto([[[Power.new(hot, ["nail"]), Power.new(pot, ["laser"])], []]]))
	Floors.put([8, [], ""]); var free := fresh(2, "damage", 2); Floors.put([8, ["dry"], ""]); var dry := fresh(2, "damage", 2); Floors.clear(); check("rules that are hard for everybody do not make it any stronger", free.stats.dmg == dry.stats.dmg)
	var wet := 0; for sd in 40: wet += int(K.THEMES.damage[fresh(4, "damage pack -water -ice", sd).theme].el & (Mods.WET | Mods.ICE) != 0)
	check("nobody puts out a friend's fire", wet == 0); check("an empty team gets a supporter", K.auto([[[Power.new(pot, []), Power.new(pot, [])], []]]).begins_with("support")); check("whoever is asked for something odd still comes", fresh(1, "chef", 1).role == "damage")
	parts += 1

class Who extends Node3D:
	var pid := 7
var people := []
func human(id: int, l: Array) -> Who: var w := Who.new(); people.append(w); w.pid = id; wears(id, l); return w
func wears(id: int, l: Array) -> void: root.get_node("Game").peer_powers[id] = l.map(func(p): return {"pot": p.pot, "slots": p.slots.duplicate(), "grow": {}})
func does(l: Array) -> float: return l.reduce(func(n, p): return n + Power.new(p.pot, p.slots).sustained().dmg, 0.0)
func run(pace, kit: Dictionary, who, lv: int, secs: float) -> Array:
	## Plays that many seconds: [the least, the most, the biggest step up, the biggest step down], steps as a factor.
	var out := [INF, 0.0, 1.0, 1.0]
	for i in int(secs * 60.0):
		var was: float = kit.get("force", 0.0); pace.step(kit, who, lv, 1.0 / 60.0, 1000000); var now: float = kit.force; out[0] = minf(out[0], now); out[1] = maxf(out[1], now); if was > 0.0: out[2] = maxf(out[2], now / was); out[3] = minf(out[3], now / was)
	return out

func follows() -> void:
	print("as strong as the human it goes with asks for")
	var G = root.get_node("Game"); var lv := 5; var line: float = K.line(lv); var one := func(row: Array) -> Power: return Power.new(Mods.pot_base(6, 2).merged({"cap": 12}, true), row)
	# somebody in the middle, somebody weak, somebody far too strong
	var mid := [one.call(["dmg3", "crit2", "critx", "x2", "nail", "nail"]), one.call(["dmg3", "crit2", "x3", "nail", "nail", "nail"])]; var weak := [one.call(["spark"]), one.call(["nail"])]; var wild := [one.call(["omg", "dmg3", "dmg3", "crit2", "critx", "x3", "nail", "nail", "nail"]), one.call(["omg", "dmg3", "x2", "fire", "fire"])]; var none := [one.call([]), one.call([])]
	check("the builds of this test are what they are meant to be (%.2f, %.2f, %.2f)" % [does(weak) / line, does(mid) / line, does(wild) / line], K.FOLLOW * does(weak) < K.LEAST * line and K.FOLLOW * does(wild) > K.MOST * line and K.FOLLOW * does(mid) > K.LEAST * line * 1.1 and K.FOLLOW * does(mid) < K.MOST * line * 0.95)
	for role in K.ROLES:
		var work: float = K.WORK[role]; var got := []
		for l in [weak, mid, wild, none]: var kit := fresh(lv, role, 2); run(K.Pace.new(), kit, human(7, l), lv, 0.5); got.append(kit.force / line / work)
		check("%s: with somebody weak %.3f of the line, in the middle %.3f, strong %.3f, with nothing in their hands %.3f" % [role, got[0], got[1], got[2], got[3]], absf(got[0] - K.LEAST) < 0.001 and absf(got[1] * line / does(mid) - K.FOLLOW) < 0.005 and absf(got[2] - K.MOST) < 0.001 and absf(got[3] - K.LEAST) < 0.001)
	# its measure is the one of the editor
	var W = load("res://tools/weaker.gd"); var rng := RandomNumberGenerator.new(); rng.seed = 5; var off := []; var worst := 0
	for i in 40:
		var l := [W.build(rng), W.build(rng)]; var pace = K.Pace.new(); var who := human(8, l); var t := 0
		while not pace._known.has(8): t = Time.get_ticks_usec(); pace._look(who, 1.0, K.Pace.BITE); worst = maxi(worst, Time.get_ticks_usec() - t)
		var is_: float = pace._known[8][1]; var want: float = G.strength(G.peer_powers[8], [], 0); if absf(is_ / maxf(want, 0.01) - 1.0) > 0.01: off.append([snappedf(is_ / want, 0.001), l.map(row)])
	check("what it takes a build for is what the editor says, for 40 of them %s" % str(off.slice(0, 2)), off.is_empty()); print("    the longest step %.2f ms" % (worst / 1000.0))
	# somebody works on their build
	var kit := fresh(lv, "support heal", 1); var was: String = var_to_str(kit.powers); var pace = K.Pace.new(); var who := human(7, mid); run(pace, kit, who, lv, 1.0); var f: float = kit.force; var heal: float = K.arm(kit)[1].boost.dm
	wears(7, [mid[0], none[0]]); var r := run(pace, kit, who, lv, 15.0); wears(7, mid); run(pace, kit, who, lv, 5.0); check("a hand that is empty for 15 s changes nothing", is_equal_approx(r[0], f) and is_equal_approx(kit.force, f))
	wears(7, none); r = run(pace, kit, who, lv, 40.0); check("weaker for good: after 40 s %.2f of it is left, and never a jump" % (kit.force / f), kit.force < f * 0.9 and kit.force > f * 0.75 and r[3] > 0.999); run(pace, kit, who, lv, 90.0); check("  and in the end as little as anybody gets", is_equal_approx(kit.force, K.LEAST * line * K.WORK.support))
	wears(7, wild); r = run(pace, kit, who, lv, 6.0); check("stronger: it is there within seconds, without a jump", is_equal_approx(kit.force, K.MOST * line * K.WORK.support) and r[2] < 1.01)
	check("nothing but the strength of its guns has changed", var_to_str(kit.powers) == was and is_equal_approx(K.arm(kit)[1].boost.dm, heal))
	# another human, one nobody knows yet, another host, a save
	r = run(pace, kit, human(9, mid), lv, 60.0); check("it goes over to another human smoothly", absf(kit.force / (K.FOLLOW * does(mid) * K.WORK.support) - 1.0) < 0.005 and r[3] > 0.999)
	f = kit.force; var odd := human(55, []); G.peer_powers.erase(55); r = run(pace, kit, odd, lv, 30.0); run(pace, kit, null, lv, 1.0); check("with one whose build has not come yet it stays as it is", r[0] == f and r[1] == f and kit.force == f)
	var d := {"pid": -101, "name": "Bot", "color": 1, "look": [], "role": "support", "luck": 1, "level": lv, "kit": kit, "hp": 10.0, "down": false, "orders": {}, "leader": 9, "at": Vector3.ZERO}; var there: Dictionary = bytes_to_var(var_to_bytes(load("res://actors/mates.gd").sane(d))); var next: Dictionary = there.kit
	check("a save and another host know how strong it was", next.force == f and next.does == kit.does); r = run(K.Pace.new(), next, human(9, mid), lv, 10.0); check("  and go on from there", is_equal_approx(next.force, f) and r[2] < 1.01 and r[3] > 0.99)
	# harder and harder worlds
	var bad := []
	for q in [[1, 0, 10], [1, 0, 21], [9, 0, 100], [0, 8, -1], [0, 120, -1], [0, 600, -1]]:
		Floors.plus = q[0]; Floors.put([q[1], [], ""]) if q[1] > 0 else Floors.clear(); var l2: int = q[2] if q[2] >= 0 else int(Floors.level()); var far := fresh(l2, "damage", 3); run(K.Pace.new(), far, human(7, weak), l2, 1.0); var low: float = held(far).dmg / K.line(l2)
		var hard := one.call(["nail"]) as Power; hard.pot.mana = 100000; hard.pot.regen = 100000; far.erase("force"); G.peer_powers[7] = [{"pot": hard.pot, "slots": hard.slots, "grow": {}}]; run(K.Pace.new(), far, human(7, wild), l2, 1.0); if absf(low - K.LEAST) > 0.01 or not is_finite(far.force) or far.force < K.LEAST * K.line(l2) * 0.999: bad.append([q, low, far.force])
	Floors.clear(); Floors.plus = 0; check("the same in NG+ and in the endless waves %s" % str(bad), bad.is_empty())
	Floors.put([8, ["dry"], ""]); var dry := fresh(2, "damage", 3); var p2 = K.Pace.new(); p2._look(human(7, mid), 1.0, 1000000); var x: float = p2._known[7][1]; Floors.clear(); check("no free refills are as hard for both, so they do not count twice (x%.2f)" % (x / does(mid)), absf(x / does(mid) - 1.0) < 0.01)
	# what leaves its hands. At the very first level a puddle of oil does its least, which is four a second more than it should
	off = []
	for l2 in [0, 2, 6, 10]: for role in K.ROLES: for sd in 6:
		var k2 := fresh(l2, role, sd); k2["force"] = k2.does * K.LEAST / K.MOST; var v: float = held(k2).dmg / k2.force; if absf(v - 1.0) > (0.04 if l2 > 0 else 0.3): off.append([l2, role, k2.theme, snappedf(v, 0.01)])
	check("at its weakest its hands do what it says as well %s" % str(off), off.is_empty())
	K.fixed = 0.6; var still := fresh(lv, "guard", 2); run(K.Pace.new(), still, human(7, weak), lv, 0.1); K.fixed = 0.0; check("the lab can hold it at a share of its own", is_equal_approx(still.force, 0.6 * line * K.WORK.guard)); G.peer_powers.clear()
	for w in people: w.free()
	parts += 1

func sweep(n: int) -> void:
	var kind := arg("world", "map"); var steps := range(15) if kind == "map" else ([10, 15, 20, 24, 30, 40, 60, 100] if kind == "plus" else [5, 20, 40, 80, 150, 300, 600]); if arg("levels", "") != "": steps = Array(arg("levels", "").split(",")).map(func(x): return int(x))
	var mid := func(l: Array, p: float) -> float: l.sort(); return l[clampi(int(l.size() * p), 0, l.size() - 1)]
	print("%s: %d seeds. dps against the target, bonus: what the damage is multiplied with, keep: share of the damage real mana allows, ms: one kit in one go" % [kind, n])
	print("lv role      target   dps/target min mid max   bonus min mid max   pack/dmg mid max  keep min mid  dry%  shots/s max  kinds  max HP   ms mid max")
	for st in steps:
		var lv: int = st; Floors.clear(); Floors.plus = 0
		if kind == "plus": Floors.plus = maxi(st / 10, 1)
		elif kind == "waves": Floors.put([st, [], ""]); lv = int(Floors.level())
		for role in Array(arg("roles", ",".join(K.ROLES)).split(",")):
			var k := []; var bo := []; var pk := []; var ke := []; var ms := []; var sh := []; var hp := []; var kinds := {}; var dry := 0
			for sd in n:
				K._jobs.clear(); var t := Time.get_ticks_usec(); var kit: Dictionary = K.make(lv, role, sd); ms.append((Time.get_ticks_usec() - t) / 1000.0); var s := held(kit)
				k.append(s.dmg / K.target(lv, role)); bo.append(1.0 + kit.stats.dmg); pk.append(s.pack / s.dmg); ke.append(s.keep); sh.append(s.shots); hp.append(kit.max_hp); dry += int(s.keep < 0.9); kinds[str(kit.powers.map(row))] = true
			var big := func(x: float) -> String: return "%.2f" % x if x < 1e5 else String.num_scientific(x)
			print("%2d %-8s %9s   %.3f %.3f %.3f   %s %s %s   %.1f %.1f   %.2f %.2f  %3d%%  %4.0f  %3d  %6.0f   %.0f %.0f" % [lv, role, big.call(K.target(lv, role)), mid.call(k, 0.0), mid.call(k, 0.5), mid.call(k, 1.0), big.call(mid.call(bo, 0.0)), big.call(mid.call(bo, 0.5)), big.call(mid.call(bo, 1.0)), mid.call(pk, 0.5), mid.call(pk, 1.0), mid.call(ke, 0.0), mid.call(ke, 0.5), 100 * dry / n, mid.call(sh, 1.0), kinds.size(), mid.call(hp, 0.5), mid.call(ms, 0.5), mid.call(ms, 1.0)])
	Floors.clear(); Floors.plus = 0
