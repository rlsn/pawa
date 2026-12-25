extends SceneTree
## What representative builds are worth, by the same forecast the editor shows, next to the health of what they meet.
## Three numbers that must not be mixed up: "free" has endless mana, "burst" is the first 12 s out of a full pool, "held" is a minute of
## holding the trigger. Only the last one is what a long fight gives, and even that assumes that every shot lands.
##   ./gd.sh --headless -s tools/builds.gd [-- --mods=1 | --dump=1]      --mods: a line for every module instead
const Q := {"early": [1, 1], "mid": [2, 5], "late": [3, 10]}      # grade of the potential, level of the boss
## A name, the kind of potential it wants, and the row at three stages of a run. The second power is left out.
const KIT := [
	["frequency", 0, ["dmg", "nail", "nail", "spark"], ["dmg", "crit", "x2", "nail", "nail", "spark"], ["dmg2", "crit2", "m_zap", "x3", "nail", "nail", "nail"]],
	["burst", 1, ["dmg", "heavy", "sign"], ["dmg2", "crit", "heavy", "rocket", "sign"], ["glass", "dmg3", "crit2", "dmg2", "meteor", "sedan"]],
	["multicast", 6, ["x3", "pulse", "pulse", "pulse"], ["dmg2", "x4", "pulse", "pulse", "fire", "pulse"], ["dmg2", "crit", "x8", "pulse", "fire", "pulse", "saw", "pulse", "fire", "pulse"]],
	["trigger", 1, ["spark_t", "fire"], ["spark_t", "x2", "boom", "fire"], ["pulse_t", "dmg2", "x3", "boom", "brim", "fire_t", "rocket"]],
	["elemental", 6, ["m_wet", "x2", "water", "nail"], ["x3", "water", "zap", "frost"], ["dmg2", "x4", "water", "zap", "critwet", "zap", "plasma"]],
	["denial", 2, ["oil", "camp"], ["x2", "acid", "molotov", "brim"], ["big", "x3", "venom", "brim", "nado", "hole"]],
	["summon", 2, ["mine", "nest"], ["dmg", "x2", "drone", "nest"], ["dmg2", "x3", "drone", "nest", "cloud", "mine"]],
	["melee", 3, ["jab", "bat", "jab"], ["dmg", "punch", "pan", "jab", "opener"], ["dmg2", "punch", "crit", "axe", "opener", "chair", "near", "hammer"]],
	["sustain", 6, ["steal", "pulse", "nail"], ["steal", "dmg", "x2", "saw", "pulse"], ["steal", "dmg2", "x3", "saw", "plasma", "pulse", "heal"]],
	["mobility", 3, ["rc_up", "nail", "buck"], ["rc_dmg", "rc_up", "buck", "lunge"], ["rc_dmg", "rc_up", "near", "x2", "buck", "buck", "lunge"]],
	["hybrid", 6, ["pulse", "bat", "frost"], ["dmg", "fire_t", "boom", "pan"], ["dmg2", "pulse_t", "short", "crit", "zap", "opener", "nado"]],
]
func arg(k: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return ""
static func on(row: Array, pot: Dictionary, regen := 1.0) -> Dictionary:
	var p := Power.new(pot.merged({"cap": maxi(row.size(), pot.cap)}, true), row); p.regen_mult = regen
	var f := Power._run(p._sim(), 20.0, true); var b := Power._run(p._sim(), 12.0, false); var h := Power._run(p._sim(), 60.0, false)
	return {"free": f.dmg, "burst": b.dmg, "held": h.dmg, "pack": h.pack, "spend": f.mana, "back": pot.regen * regen, "keep": h.dmg / maxf(f.dmg, 0.01), "heal": h.heal}
func _init() -> void:
	await process_frame
	var B = load("res://actors/boss.gd")      # knows the autoloads, which are not there yet when this file is read
	if arg("mods") != "": modules(); quit(); return
	if arg("dump") != "":      # the late rows alone, for the bot scene "duel"
		for k in KIT: var pot := Mods.pot_base(k[1], 3); pot.cap = maxi(pot.cap, k[4].size()); print("BUILD ", JSON.stringify({"skill": k[0], "f": 1, "lv": 10, "dps": on(k[4], pot).held, "mult": 1.0, "hearts": 5, "ps": [[pot, k[4]], [Mods.starter_potential(true), []]], "ups": {}, "own": {}}))
		quit(); return
	print("build       stage   free  burst   held   pack  spend/s back/s keep  boss-s")
	for k in KIT:
		for s in 3:
			var st: String = Q.keys()[s]; var r := on(k[2 + s], Mods.pot_base(k[1], Q[st][0])); var id: String = Geo.ARENAS.filter(func(a): return Geo.LEVEL[a.b] == Q[st][1])[0].boss
			print("%-11s %-6s %6d %6d %6d %6d %7.1f %6.1f %4d%% %7.1f" % [k[0], st, r.free, r.burst, r.held, r.pack, r.spend, r.back, r.keep * 100, B.health(id) / maxf(r.held, 0.01)])
	quit()
func modules() -> void:
	## Shots: alone on a Balanced Calling. Modifiers and the rest: what they add in front of the shot that likes them best, and in front of the middle one.
	var pot := Mods.pot_base(6, 2); var carry := ["spark", "pulse", "fire", "buck", "frost", "hubcap", "zap", "bat", "hammer", "mine", "nade", "plasma"]; var plain := {}
	for c in carry: plain[c] = on([c], pot)
	print("id|name|type|rar|mana|cd|rt|free|held|pack|dmg/mana|best with|gain|typical gain")
	for id in Mods.order:
		var m := Mods.get_mod(id); if m.get("hidden", false): continue
		var l := [id, m.name, Mods.TYPE_NAME[m.type], m.rar, m.mana, m.cd, m.rt]
		if Mods.is_shot(m):
			var r := on([id, "nail"] if m.tk else [id], pot); l.append_array(["%.0f" % r.free, "%.0f" % r.held, "%.0f" % r.pack, "%.2f" % (r.free / maxf(r.spend, 0.1)), "", "", ""])
		elif m.type == Mods.T.PASSIVE: l.append_array(["", "", "", "", "", "", ""])
		else:
			var g := []
			for c in carry:
				var row := [id, c] if m.type != Mods.T.META or not m.has("copy") else [c, id, c]
				if m.type == Mods.T.MULTI: row = [id]; for _k in maxi(m.draw, 3): row.append(c)
				g.append([on(row, pot).held / maxf(plain[c].held, 0.01) - 1.0, c])
			g.sort_custom(func(a, b): return a[0] > b[0]); l.append_array(["", "", "", "", g[0][1], "%+.0f%%" % (g[0][0] * 100), "%+.0f%%" % (g[g.size() / 2][0] * 100)])
		print("|".join(l.map(func(x): return str(x))))
