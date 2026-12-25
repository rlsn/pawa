extends SceneTree
## Does one more module ever make a build weaker, and which rule is to blame? Takes random builds, puts one more module in, and splits
## every loss into what one round does, how long it takes and what the mana allows, by the same forecast the editor shows.
##   ./gd.sh --headless -s tools/weaker.gd [-- --builds=400 --seed=1 --show=8]
const TESTS := [["pulse", "end"], ["fire", "end"], ["spark", "end"], ["dmg", "front"], ["dmg", "end"], ["crit", "end"], ["quick", "front"], ["x2", "front"], ["dup2", "front"], ["div10", "front"], ["add_t", "front"], ["*", "any"]]
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d
static func build(rng: RandomNumberGenerator) -> Power:
	## What somebody has at some point of a run: a potential and four to eight modules of about the same worth, half of them shots.
	while true:
		var tier := rng.randf() * 6.0; var pot := Mods.roll_potential(rng, tier); var n := rng.randi_range(4, 8); var row := []
		for _k in n: row.append(Mods.roll(rng, tier, [Mods.T.PROJ, Mods.T.PROJ, -1, -1][rng.randi() % 4]))
		row = row.filter(func(s): return Mods.get_mod(s).type != Mods.T.PASSIVE)
		pot.cap = maxi(pot.cap, n + 1); pot.shuffle = false; var p := Power.new(pot, row); p.even = true
		if p.sustained().dmg > 5.0: return p
	return null
static func more(p: Power, id: String, at: int) -> Power:
	var row: Array = p.slots.filter(func(s): return s != ""); row.insert(at, id); return Power.new(p.pot, row)
func _init() -> void:
	await process_frame
	var rng := RandomNumberGenerator.new(); rng.seed = int(arg("seed", "1")); var n := int(arg("builds", "400")); var show := int(arg("show", "0")); var ps := []; var was := []
	for _i in n: var p := build(rng); ps.append(p); was.append(p.sustained())
	if arg("save", "") != "":      # the builds and how strong they are, to compare two versions of the rules
		var out := []; for i in n: out.append([ps[i].pot, ps[i].slots.filter(func(x): return x != ""), was[i].dmg, was[i].pack, was[i].time, was[i].keep])
		FileAccess.open(arg("save", ""), FileAccess.WRITE).store_string(JSON.stringify(out)); quit(); return
	print("module  where  weaker  >5%  >20%  no-gain | what costs the most in the weaker ones: less in a round, slower rounds, short of mana")
	for t in TESTS:
		var bad := 0; var some := 0; var much := 0; var none := 0; var why := {"round": 0, "time": 0, "keep": 0}; var shown := 0
		for i in n:
			var p: Power = ps[i]; var len: int = p.slots.filter(func(s): return s != "").size(); var id: String = t[0] if t[0] != "*" else Mods.roll(rng, 3.0)
			if Mods.get_mod(id).type == Mods.T.PASSIVE: id = "spark"
			var at: int = {"end": len, "front": 0, "any": rng.randi() % (len + 1)}[t[1]]; var q := more(p, id, at); var a: Dictionary = was[i]; var b := q.sustained(); var k: float = b.dmg / a.dmg
			none += int(absf(k - 1.0) <= 0.005); if k > 0.995: continue
			bad += 1; some += int(k < 0.95); much += int(k < 0.8); var s := Why.split(a, b); s.sort_custom(func(x, y): return x[3] < y[3]); why[s[0][0]] += 1
			if shown < show: shown += 1; print("   %.0f -> %.0f  %s  + %s at %d  %s" % [a.dmg, b.dmg, q.slots.filter(func(x): return x != ""), id, at, s.map(func(x): return "%s %.2f>%.2f" % [x[0], x[1], x[2]])])
		print("%-6s %-6s %5.1f%% %5.1f%% %5.1f%% %5.1f%%  | round %d  time %d  mana %d" % [t[0], t[1], 100.0 * bad / n, 100.0 * some / n, 100.0 * much / n, 100.0 * none / n, why.round, why.time, why.keep])
	quit()
