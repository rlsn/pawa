extends SceneTree
## Where growth comes from in the endless waves, taken apart: what mergers and stronger potentials do to the forecast on their
## own and together, and whether the three tickets of a boss are a choice at all.
##   ./gd.sh --headless -s tools/economy.gd -- --do=laws [--kits=frequency,burst]
##       n steps on the potential of a kit, and the power of the mana it gets that comes out
##   ./gd.sh --headless -s tools/economy.gd -- --do=share --from=<file> [--lines=0,1,2]
##       builds dumped by tools/climb.gd --dump=1: how much of their growth is which source (every order of adding them, averaged), and what is next
const STEPS := [0, 1, 2, 5, 10, 20, 50, 100, 200, 400]
var F; var rng := RandomNumberGenerator.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d
func held(p: Power) -> float:
	p.cond.merge({"near": true}, true); return maxf(Power._run(p._sim(), 24.0, false).dmg, 0.01)
func grown(ps: Array, own: Dictionary) -> float:
	var g := {}; for id in own: g[id] = Mods.word(id, own[id])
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
	var out := []; var last := 0.0
	for i in STEPS.size():
		var n: int = STEPS[i]; var pot := Mods.pot_base(k[1], 3); pot.cap = maxi(pot.cap, k[4].size()); for _j in n: Mods.charge(pot)
		var v := grown([Power.new(pot, k[4])], {})
		if i > 0: out.append("%d:%.2f" % [n, log(v / last) / log((1.0 + Mods.CHARGE * n) / (1.0 + Mods.CHARGE * STEPS[i - 1]))])
		last = v
	print("LAW|%s|%s" % [k[0], "|".join(out)])

func _share(q: Dictionary, line: int) -> void:
	## Two sources, four ways to have some of them. What one adds is averaged over both orders in which they can come, so the two make up the whole.
	if q.own.is_empty(): return
	var full: Array = q.ps.map(func(z): return z[0]); var bare: Array = full.map(func(p): var b: Dictionary = p.duplicate(); _uncharge(b); return b); var v := []
	for m in 4:
		var ps := []; for i in q.ps.size(): ps.append(Power.new((full if m & 2 else bare)[i], q.ps[i][1]))
		v.append(log(grown(ps, q.own if m & 1 else {})))
	var part := [(v[1] - v[0] + v[3] - v[2]) / 2.0, (v[2] - v[0] + v[3] - v[1]) / 2.0]
	# what is next: three offers of a boss, best first
	var ps := []; for i in q.ps.size(): ps.append(Power.new(full[i].duplicate(), q.ps[i][1]))
	F.put([maxi(int(q.f), F.wave_far(F.FIRST)), [], ""]); rng.seed = hash([line, q.f]); var now := grown(ps, q.own); var gain := {"merge": [], "core": []}
	for _t in 6:
		grown(ps, q.own)
		for o in F.tickets(rng, ps, ps[0].grow, ["x"]):
			var a: PackedStringArray = o.split(":")
			if a[0] == "merge": var w: Dictionary = q.own.duplicate(true); w[a[1]] = w.get(a[1], []) + [a[2]]; gain.merge.append([grown(ps, w) / now - 1.0, o])
			elif a[0] == "core": var p: Power = ps[int(a[1]) % ps.size()]; var keep: Dictionary = p.pot; p.pot = keep.duplicate(); Mods.learn(p.pot, o.substr(7)); gain.core.append([grown(ps, q.own) / now - 1.0, o]); p.pot = keep
	if arg("names", "") != "": for g in gain.merge + gain.core: print("OFFER|%s|%d|%.3f|%s" % [q.skill, q.f, g[0], g[1]])
	print("SHARE|%s|%d|%.2f|%.2f|%.2f|%s|%s" % [q.skill, q.f, (v[3] - v[0]) / log(10.0), part[0] / log(10.0), part[1] / log(10.0),
		",".join(gain.merge.map(func(g): return "%.3f" % g[0])), ",".join(gain.core.map(func(g): return "%.3f" % g[0]))])

func _uncharge(p: Dictionary) -> void:
	var n := int(p.get("up", 0)); var k := 1.0 + Mods.CHARGE * n; var q := 1.0 + 0.08 * n
	p.mana = p.mana / k; p.regen = p.regen / k; p.delay = p.delay * q; p.rech = p.rech * q; p.up = 0
