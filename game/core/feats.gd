class_name Feats
## Absurd things to do, and what you get to wear or dance for each. They belong to you and not to a world, so they are kept
## next to your look. The practice room and runs with a cheat in them do not count.
const DANCE := -1
const LIST := [      # id, name, what to do, how much of it, its unit, what you get: [slot or DANCE, which one]
	["fan", "Regular customer", "Get knocked out by the same boss 10 times", 10, "", [Look.HAT, 14]],
	["goose", "Reported to the neighbours", "Get knocked out by a goose", 1, "", [Look.HAT, 15]],
	["lava", "The floor is lava", "Get knocked out by lava 3 times", 3, "", [Look.HAT, 16]],
	["bolt", "Good reception", "Get struck by lightning 5 times", 5, "", [Look.HAT, 17]],
	["mix", "Do not mix", "Drink all four drinks within 10 seconds", 4, "", [Look.HAT, 18]],
	["still", "Part of the landscape", "Stand still for 3 minutes", 180, "s", [Look.HAT, 19]],
	["trash", "One man's trash", "Scrap a legendary module", 1, "", [Look.HAT, 20]],
	["air", "Gravity is a suggestion", "Stay in the air for 15 seconds", 15, "s", [Look.HAT, 21]],
	["scratch", "Just a scratch", "Beat a boss with less than 5% of your HP left", 1, "", [Look.FACE, 10]],
	["swim", "Metro? No, thanks", "Swim 2,000 m", 2000, "m", [Look.BACK, 9]],
	["mouth", "All talk", "Taunt a boss and get knocked out within 10 seconds", 1, "", [Look.BACK, 10]],
	["rich", "You can't take it with you", "Get knocked out with 1,000 coins on you", 1, "", [Look.BACK, 11]],
	["stage", "Wrong place, right moves", "Dance for 8 seconds next to a living boss", 8, "s", [DANCE, 8]],
	["roll", "Rolling stone", "Roll 150 m while you are down", 150, "m", [DANCE, 9]],
	["fever", "Dance fever", "Dance for 5 minutes in all", 300, "s", [DANCE, 10]]]
const MIX_T := 10.0
const TALK_T := 10.0
const STAGE_R := 30.0
const RICH := 1000

static var n := {}             # id -> how far you are. "fan:<boss>" counts each boss
static var now := {}           # what has to happen in one go: id -> seconds so far
static var sips := {}          # drink -> when you last had one
static var taunt_at := -99.0

static func row(id: String) -> Array:
	for f in LIST: if f[0] == id: return f
	return []
static func of(slot: int, i: int) -> Array:
	## What this piece of clothing or dance is for, or nothing when everybody has it.
	for f in LIST: if f[5][0] == slot and f[5][1] == i: return f
	return []
static func done(id: String) -> bool: return n.get(id, 0.0) >= row(id)[3]
static func locked(slot: int, i: int) -> bool: var f := of(slot, i); return not f.is_empty() and not done(f[0])
static func prize(f: Array) -> String: return Loc.t(Emote.LIST[f[5][1]][1] if f[5][0] == DANCE else Look.NAMES[f[5][0]][f[5][1]])
static func icon(f: Array) -> String: return "e_" + Emote.LIST[f[5][1]][0] if f[5][0] == DANCE else "hat"
static func so_far(f: Array) -> String:
	var u: String = " " + f[4] if f[4] != "" else ""; return "%s / %s%s" % [Kit.num(floorf(n.get(f[0], 0.0))), Kit.num(f[3]), u]

static func recall(d) -> void:
	## From the save.
	n = {}; if not d is Dictionary: return
	for k in d: if k is String and (d[k] is float or d[k] is int) and is_finite(d[k]) and d[k] > 0 and (not row(k).is_empty() or k.begins_with("fan:")): n[k] = float(d[k])

# ------------------------------------------------------------------ counting
static func counts() -> bool: return Game.playing and not Game.practice and not Game.run.get("cheat", false)
static func add(id: String, v := 1.0) -> void: if not done(id): reach(id, n.get(id, 0.0) + v)
static func reach(id: String, v: float) -> void:
	if done(id) or v <= n.get(id, 0.0) or not counts(): return
	n[id] = minf(v, row(id)[3]); if done(id): _won(id)

static func _won(id: String) -> void:
	var f := row(id); Game.save_me(); Game.toast(Loc.f("Unlocked: {0}", [prize(f)]), Color("ffd23f"), icon(f), Loc.f("{0}. {1}", [Loc.t(f[1]), Loc.f("It is on the wheel now. Hold {0}.", [Game.key_name("emote")]) if f[5][0] == DANCE else Loc.t("You find it under Your look in the menu.")]))
	Sfx.play("pickup_rare", 0.0); Net.send_all("feat", [id]); var p := Game.player; if p == null: return
	for i in 40: Fx.p(p.center() + Vector3.UP * 0.8, Vector3(randf_range(-4, 4), randf_range(3, 8), randf_range(-4, 4)), Color.from_hsv(randf(), 0.7, 1.0), 1.4, 0.16, 0.1, 9.0, 1.5)

static func heard(from: int, a: Array) -> void:
	## Somebody else in the room has done one.
	if a.size() != 1 or not a[0] is String or row(a[0]).is_empty(): return
	var f := row(a[0]); Game.event(Loc.f("{0} unlocked {1}: {2}", [Game.name_of(from), prize(f), Loc.t(f[2])]), Color("ffd23f"))

static func fell(p: Player) -> void:
	## You went down, and still have your coins.
	var how: String = p.cause[0]; var b := Game.boss
	if is_instance_valid(b) and counts(): var k := "fan:" + b.type; n[k] = n.get(k, 0.0) + 1.0; reach("fan", n[k])
	if is_instance_valid(b) and Fx.I.now - taunt_at < TALK_T and Fx.I.now >= taunt_at: add("mouth")
	if how == "hit" and p.hurt_by == "goose": add("goose")
	if how in ["lava", "bomb"]: add("lava")
	if Game.gold >= RICH: add("rich")

static func drank(k: String) -> void:
	sips[k] = Fx.I.now; reach("mix", sips.values().filter(func(t): return Fx.I.now >= t and Fx.I.now - t <= MIX_T).size())

static func scrapped(id: String) -> void: if id != "" and Mods.get_mod(id).rar == 4: add("trash")
static func beat_boss(p: Player) -> void: if not p.down and p.hp < p.max_hp * 0.05: add("scratch")

static func step(p: Player, dt: float) -> void:
	## Once per physics tick.
	if Game.ui.ride.visible: now.clear(); return
	var flat := Vector2(p.velocity.x, p.velocity.z).length(); var dances := Emote.dancing(p); var b := Game.boss
	if p.down: add("roll", flat * dt)
	elif p.swim: add("swim", flat * dt)
	if dances: add("fever", dt)
	_hold("still", dt, not p.down and p.is_on_floor() and p.velocity.length() < 0.3 and p.fire_t > 0.5 and p.rig.act < 0)
	_hold("air", dt, not p.down and not p.swim and not p.is_on_floor())
	_hold("stage", dt, dances and is_instance_valid(b) and not b.dead and b.global_position.distance_to(p.global_position) < STAGE_R)
static func _hold(id: String, dt: float, on: bool) -> void:
	if not on: now.erase(id); return
	now[id] = now.get(id, 0.0) + dt; reach(id, now[id])
