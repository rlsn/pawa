extends SceneTree
## Where growth comes from in the endless waves, taken apart: what upgrades, mergers and stronger potentials do to the forecast on their
## own and together, what the next step costs, and whether the three tickets of a boss are a choice at all.
##   ./gd.sh --headless -s tools/economy.gd -- --do=laws [--kits=frequency,burst]
##       every module of a kit upgraded n times, without and with n steps on the potential, and the power of (1 + 0.2n) that comes out
##   ./gd.sh --headless -s tools/economy.gd -- --do=share --from=<file> [--lines=0,1,2]
##       builds dumped by tools/climb.gd --dump=1: how much of their growth is which source (every order of adding them, averaged), and what is next
const STEPS := [0, 1, 2, 5, 10, 20, 50, 100, 200, 400]
var F; var rng := RandomNumberGenerator.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d
func held(p: Power) -> float:
	p.cond.merge({"near": true}, true); return maxf(Power._run(p._sim(), 24.0, false).dmg, 0.01)
func grown(ps: Array, ups: Dictionary, own: Dictionary) -> float:
	var g := {}; for id in ups.keys() + own.keys(): g[id] = Mods.word(id, int(ups.get(id, 0)), own.get(id, []))
	var sum := 0.0
	for p in ps: p.grow = g; sum += held(p)
	return sum

func _init() -> void:
	await process_frame
	F = load("res://core/floors.gd"); var K: Array = load("res://tools/builds.gd").KIT; var kits := arg("kits", ",".join(K.map(func(k): return k[0]))).split(",")
	if arg("do", "laws") == "laws":
		for k in K: if k[0] in kits: _laws(k)
	else:
		var l := FileAccess.get_file_as_string(arg("from", "")).split("\n", false); var want := arg("lines", "").split(",", false)
		for i in l.size(): if want.is_empty() or str(i) in want: _share(JSON.parse_string(l[i].trim_prefix("BUILD ")), i)
	quit()

func _laws(k: Array) -> void:
	for core in [false, true]:
		var out := []; var last := 0.0
		for i in STEPS.size():
			var n: int = STEPS[i]; var pot := Mods.pot_base(k[1], 3); pot.cap = maxi(pot.cap, k[4].size())
			if core: for _j in n: Mods.charge(pot)
			var ups := {}; for s in k[4]: if s != "": ups[s] = n
			var v := grown([Power.new(pot, k[4])], ups, {})
			if i > 0: out.append("%d:%.2f" % [n, log(v / last) / log((1.0 + Mods.UP * n) / (1.0 + Mods.UP * STEPS[i - 1]))])
			last = v
		print("LAW|%s|%s|%s" % [k[0], "core" if core else "bare", "|".join(out)])

func _share(q: Dictionary, line: int) -> void:
	## Three sources, eight ways to have some of them. What one adds is averaged over every order in which they can come, as a power, so the three make up the whole.
	if q.own.is_empty() and q.ups.is_empty(): return
	var full: Array = q.ps.map(func(z): return z[0]); var bare: Array = full.map(func(p): var b: Dictionary = p.duplicate(); _uncharge(b); return b); var v := []
	for m in 8:
		var ps := []; for i in q.ps.size(): ps.append(Power.new((full if m & 4 else bare)[i], q.ps[i][1]))
		v.append(log(grown(ps, q.ups if m & 1 else {}, q.own if m & 2 else {})))
	var part := [0.0, 0.0, 0.0]
	for o in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
		var m := 0
		for s in o: part[s] += (v[m | 1 << s] - v[m]) / 6.0; m |= 1 << s
	# what is next: the best upgrade for the coins, and three offers of a boss, best first
	var ps := []; for i in q.ps.size(): ps.append(Power.new(full[i].duplicate(), q.ps[i][1]))
	F.put([maxi(int(q.f), F.wave_at(F.FIRST)), [], ""]); rng.seed = hash([line, q.f]); var now := grown(ps, q.ups, q.own); var best := [0.0, 0]; var use := {}
	for p in ps: for s in p.slots: if s != "": use[s] = true
	for id in use:
		var u: Dictionary = q.ups.duplicate(); u[id] = int(u.get(id, 0)) + 1; var g := grown(ps, u, q.own) / now - 1.0; var c: int = F.cost(id, u[id] - 1, q.own.get(id, []))
		if g / c > best[0]: best = [g / c, c]
	var gain := {"merge": [], "core": []}
	for _t in 6:
		grown(ps, q.ups, q.own)
		for o in F.tickets(rng, ps, ps[0].grow, ["x"]):
			var a: PackedStringArray = o.split(":")
			if a[0] == "merge": var w: Dictionary = q.own.duplicate(true); w[a[1]] = w.get(a[1], []) + [a[2]]; gain.merge.append([grown(ps, q.ups, w) / now - 1.0, o])
			elif a[0] == "core": var p: Power = ps[int(a[1]) % ps.size()]; var keep: Dictionary = p.pot; p.pot = keep.duplicate(); Mods.learn(p.pot, o.substr(7)); gain.core.append([grown(ps, q.ups, q.own) / now - 1.0, o]); p.pot = keep
	if arg("names", "") != "": for g in gain.merge + gain.core: print("OFFER|%s|%d|%.3f|%s" % [q.skill, q.f, g[0], g[1]])
	print("SHARE|%s|%d|%.2f|%.2f|%.2f|%.2f|%.4f|%d|%s|%s" % [q.skill, q.f, (v[7] - v[0]) / log(10.0), part[0] / log(10.0), part[1] / log(10.0), part[2] / log(10.0), best[0] * best[1], best[1],
		",".join(gain.merge.map(func(g): return "%.3f" % g[0])), ",".join(gain.core.map(func(g): return "%.3f" % g[0]))])

func _uncharge(p: Dictionary) -> void:
	var n := int(p.get("up", 0)); var k := 1.0 + Mods.CHARGE * n; var q := 1.0 + 0.08 * n
	p.mana = p.mana / k; p.regen = p.regen / k; p.delay = p.delay * q; p.rech = p.rech * q; p.up = 0
