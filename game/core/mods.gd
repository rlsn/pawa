class_name Mods
## Module database. Everything a power can contain lives here as plain data.
## Player powers, enemy powers and boss powers all draw from this one table.

enum T { PROJ, STATIC, MOD, MULTI, META, PASSIVE }
const TYPE_NAME := ["PROJECTILE", "STATIC", "MODIFIER", "MULTICAST", "LOGIC", "PASSIVE"]
const TYPE_COLOR := [Color("ff5a5f"), Color("2fd6c3"), Color("4d9dff"), Color("39d98a"), Color("c77dff"), Color("ffb84d")]
const RARITY_NAME := ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "SIGNATURE"]
const RARITY_COLOR := [Color("c9d1e0"), Color("4ade80"), Color("38bdf8"), Color("c084fc"), Color("fbbf24"), Color("ff4fa0")]
const RARITY_PRICE := [30, 60, 120, 240, 450, 600]
const POT_PRICE := [40, 80, 160, 300, 550]      # of a potential

# element bits
const FIRE := 1
const ICE := 2
const ZAP := 4
const TOX := 8
const WET := 16
const OIL := 32
const ELEM_COLOR := {0: Color("ffe9a8"), 1: Color("ff7a2f"), 2: Color("7fe3ff"), 4: Color("b7a0ff"), 8: Color("8dff4a"), 16: Color("4aa8ff"), 32: Color("5a4632")}
const ELEM_NAME := {1: "Fire", 2: "Ice", 4: "Shock", 8: "Toxic", 16: "Water", 32: "Oil"}

# behaviour flags
const F_PHASE := 1
const F_ACCEL := 2
const F_BOOMER := 4
const F_SPIRAL := 8
const F_ORBIT := 16
const F_SINE := 32
const F_FAR := 64
const F_CRITWET := 128
const F_CRITBURN := 256
const F_AUTOAIM := 512
const F_DROP := 1024
const F_CHAOS := 2048
const F_BLOOD := 4096
const F_ROOT := 16384          # boss signatures
const F_SHATTER := 32768
const F_REACT := 65536
const F_REV := 131072          # recoil
const F_NEWTON := 262144
const F_CRITOIL := 524288
const F_CRITICE := 1048576
const F_CRITTOX := 2097152
const F_CRITX := 4194304
const F_DECEL := 8388608
const F_SPEED := 16777216
const F_REAP := 33554432       # more boss signatures
const F_COPY := 67108864
const F_WX := 134217728        # takes on the weather
const F_NEAR := 1 << 28        # close combat, see Melee
const F_OPEN := 1 << 29
const F_PUNCH := 1 << 30
const F_GREASE := 1 << 31
const F_GUST := 1 << 32
const F_PRINT := 1 << 33       # fine print, see Sigs
const F_FREEZE := 1 << 34      # freezes at once, bosses excepted
const F_HEX := 1 << 36         # turns monsters into animals, bosses excepted, see Enemy.hex
const F_DOOR := 1 << 35        # starts at a monster, see Combat._doorstep

## Flags say whether, not how much. What a second copy adds is counted next to them: "n_critx" and the like. Everything that reads one asks here.
static func n(m: Dictionary, k: String) -> int: return maxi(int(m.get(k, 0)), 1)

const PAY_DMG := 7.0             # Pay to Win: added damage for every PAY_PER coins in the purse, which nobody spends. Late in a run people carry about 1000, and then it is worth as much as a Personal Trainer
const PAY_PER := 100
const PURSE := 1000             # for those who have none: monsters get half of it, and in practice everybody carries this much
static func pays(m: Dictionary, coins: int) -> float: return int(m.get("pay", 0)) * PAY_DMG * floorf(maxf(coins, 0.0) / PAY_PER)

const TRIG_HIT := 1
const TRIG_TIMER := 2
const TRIG_DEATH := 3
const TRIG_DRIP := 4           # again and again while it flies, see Power.DRIPS

const MUL_KEYS := ["dmul", "smul", "size", "lmul", "xmul"]
const OR_KEYS := ["el", "tr", "fl"]

## How hard one cast of each projectile pushes you back, in m/s. Statics have none.
const RECOIL := {"spark": 0.6, "getwell": 0.3, "pulse": 1.5, "nail": 0.8, "buck": 5.0, "card": 0.3, "ball": 0.6, "fire": 2.5, "frost": 0.8, "zap": 1.5, "laser": 0.3, "rocket": 6.0, "nade": 2.0, "saw": 1.5, "sign": 4.0, "bees": 0.5,
	"cat": 0.5, "acid": 1.2, "oil": 0.8, "water": 2.5, "molotov": 1.2, "slash": 1.5, "hubcap": 1.0, "bowl": 7.0, "plasma": 2.0, "hole": 4.0, "nado": 3.0, "fworks": 2.5, "meteor": 2.0, "sedan": 14.0, "orbital": 1.0,
	"nuke": 20.0, "gossip": 1.2, "stapler": 0.3, "marker": 0.2, "drone": 1.0, "saw0": 0.2, "tele": 0.8, "rushhour": 14.0, "interview": 2.5, "yesterday": 5.0, "flare": 1.0, "missile": 3.0, "tnt": 2.0, "cannon": 9.0, "hex": 1.0,
	"cease": 0.8, "levit": 0.8, "ooo": 0.6, "mum": 3, "potion": 1.6, "forkspear": 1.6, "filler": 0.8, "imp": 0.8, "frogs": 0.8, "webs": 0.6, "palm": 1.2, "stare": 0.1, "rubber": 0.8, "clip": 0.8, "coffee": 1.5, "potato": 2, "dodge": 1.5, "traffic": 1.5, "duck": 1.2, "confetti": 4, "shuriken": 0.6, "blower": 4, "toaster": 1.5, "pigeon": 0.6, "restrain": 2, "broom": 1.5, "hook": 2, "bleed": 1.5, "invoice": 1, "plan": 1.2, "shield": 1.5, "grapple": 0.5, "downsized": 1.2, "vending": 1, "micro": 1, "disco": 0.5, "stag": 1.5, "snowball": 2, "wish": 0.5, "crew": 0.5, "inhale": 6, "army": 1, "swords": 0.5, "recall": 3, "takeover": 1, "opinion": 0.5, "piano": 1, "train": 1, "final": 6, "dragon": 2, "crowdfund": 10, "moon": 1, "course": 2}
## Neither swings nor shots push monsters away, or the next swing would miss. Blasts do, and so does what has flings: that is what this one is for,
## and its text says so.
static func shoves(d: Dictionary) -> bool: return d.type != T.PROJ or d.get("flings", false)
const MEL := {"melee": true, "kind": "swing", "v": "none", "s": 0.0, "l": 0.2, "p": 99, "r": 1.0}      # what all swings share
const HAND_MODS := ["reclaim", "broomswing", "decline", "cosign", "annual", "roundtrip", "critsip", "strike3", "shrine"]
const HAND_KINDS := ["swing", "whirl", "lunge", "slam"]
static func hand_part(part: Array) -> bool:
	return part.size() < 6 or (part.size() > 6 and part[4] == 1.0 and part[5] == 1.0)

static func melee(m: Dictionary) -> bool: return m.get("melee", false) or m.id in HAND_MODS or m.id in ["reach", "grease", "punch", "follow", "p_melee", "p_guard"]
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	for k in b:
		if k in MUL_KEYS: a[k] = both(a.get(k, 1.0), b[k])
		elif k in OR_KEYS: a[k] = a.get(k, 0) | b[k]
		else: a[k] = a.get(k, 0) + b[k]
	return a
static func is_shot(m: Dictionary) -> bool: return m.type == T.PROJ or m.type == T.STATIC
static func both(a: float, b: float) -> float:
	## Two factors together. What makes something bigger adds up (x3 and x3 is +200% twice, so x5), what makes it smaller adds up the same
	## way, and the two sides cancel out. The order does not matter, and the result stays above nothing.
	var s := (a - 1.0 if a >= 1.0 else 1.0 - 1.0 / maxf(a, 0.001)) + (b - 1.0 if b >= 1.0 else 1.0 - 1.0 / maxf(b, 0.001))
	return 1.0 + s if s >= 0.0 else 1.0 / (1.0 - s)
static func recoil(shot: Array) -> float:
	## What a whole cast adds up to, before Reverse Gear.
	var r: float = shot[0].get("rec", 0.0)
	for p in shot[1]: var d := at(p[0]); r += d.rc / maxf(d.n, 1.0) * (p[5] if p.size() > 5 else 1.0)
	return maxf(r, 0.0)
static func spread(d: Dictionary, m: Dictionary, base: float) -> float:
	## The cone a projectile leaves in, in degrees from edge to edge. base: what the potential and the weather add.
	return clampf(d.sp + m.get("spread", 0.0) + d.get("own", {}).get("spread", 0.0) + base, 0.0, 90.0)
static func widest(shot: Array, base: float) -> float:
	## The widest cone in a whole cast. What is put down or swung is not aimed through one.
	var w := 0.0
	for p in shot[1]: var d := at(p[0]); if d.type == T.PROJ and not d.has("reach"): w = maxf(w, spread(d, Power.mods_of(shot, p), base))
	return w

static var db: Dictionary = {}
static var order: Array[String] = []
static var index: Dictionary = {}
static var by_rarity: Array = [[], [], [], [], [], []]

static func get_mod(id: String) -> Dictionary:
	if db.is_empty(): _build()
	var m = db.get(id); if m != null: return m
	if "#" in id: return get_mod(base(id))
	return _grown(id) if "~" in id else {}

# ---- modules that can be used up
## Some modules have charges ("uses"): the strongest ones, and some early ones that are far better than anything else of their rarity. Each one of them has its own, so how many are left is written behind its id wherever it goes,
## into the bag, a slot, a save or a friend's hands: "nuke#3". A plain "nuke" has all of them. Only being drawn from the row takes one, see Power._put_back.
## With the perk All You Can Eat nothing is ever used up, see Game.endless.
static func base(id: String) -> String: return id.get_slice("#", 0) if "#" in id else id
static func left(id: String) -> int:
	## How many charges it has, or -1 when it needs none.
	var u: int = get_mod(id).get("uses", -1); return clampi(int(id.get_slice("#", 1)), 0, u) if u >= 0 and "#" in id else u
static func with_left(id: String, k: int) -> String: return "%s#%d" % [base(id), maxi(k, 0)] if k < int(get_mod(id).get("uses", -1)) else base(id)
static func proper(id: String) -> String: return with_left(id, left(id)) if "#" in id else id      # as an older or newer version of the game may have saved it
static func spent(id: String) -> bool: return "#" in id and left(id) == 0

# ---- modules that somebody has made their own (see Floors)
## They are written as one word: the id and what was merged into it, "fire~chain~home".
## The bag and the slots only hold ids. The word is what casts and friends' screens go by, so everybody works out the same shot.
const SCALED := ["dmg", "xdmg", "crit", "credit"]                        # of a modifier: what makes a shot hit harder
const COUNTED := ["chain", "split", "pierce", "bounce", "hop"]        # and what it does so many times
const OWN_MANA := 0.5            # what is built in costs half its mana, and no time
const CARGO := 0.3               # and a whole shot in there hits for less than it would on its own
static var _words := {}
static func word(id: String, own: Array) -> String: return id + "".join(own.map(func(k): return "~" + k))

static func _grown(w: String) -> Dictionary:
	if _words.has(w): return _words[w]
	if _words.size() > 4000: _words.clear()
	var own := w.split("~"); var id := own[0]; own.remove_at(0)
	var m := {}; if db.has(id) and Array(own).all(func(k): return can_merge(id, k)): m = _grow(db[id], Array(own)); m["key"] = w
	_words[w] = m; return m

static func can_merge(id: String, k: String) -> bool:
	## Whether module k can become a part of module id. What it adds has to be something id can use.
	id = base(id); k = base(k); if not db.has(id) or not db.has(k): return false
	var a: Dictionary = db[id]; var b: Dictionary = db[k]
	if b.has("trig"): return a.type == T.PROJ and a.tk == 0 and not a.kind in ["wxask", "again", "drone"]
	if is_shot(b): return id != k and a.type == T.PROJ and not a.kind in ["wxask", "again", "drone"] and not melee(b) and not b.get("hidden", false) and not b.kind in ["wxask", "again", "decoy", "blink", "tele"]
	if b.has("uses"): return false      # in there it would never run out
	if a.get("kind", "") in SOLO or b.get("kind", "") in KINDS and b.kind not in FLIES or b.has("wild"): return false
	if b.type != T.MOD or b.m.is_empty() or b.m.has("star") or b.m.has("pay") or b.m.has("rec") and b.m.size() == 1 or int(b.m.get("fl", 0)) & (F_NEWTON | F_REV): return false
	if a.type == T.MOD: return id != k
	if not is_shot(a) or a.kind in ["wxask", "again", "decoy", "sentry", "blink"]: return false
	if melee(b) != melee(a) and melee(b): return false
	var no := deaf(a); return b.m.keys().any(func(q): return not q in no[0] and not q.begins_with("n_") if q != "fl" else int(b.m.fl) & ~int(no[1]) != 0)

static func astray(m: Dictionary) -> bool:
	## A modifier that makes a shot harder to land. Good in a slot, where it can come out again, but nothing to be stuck with for good.
	return int(m.get("fl", 0)) & (F_BOOMER | F_SPIRAL | F_ORBIT | F_SINE | F_DECEL) != 0 or m.get("smul", 1.0) < 1.0 or m.get("lmul", 1.0) < 1.0 or m.has("grav") or m.get("spread", 0.0) > 10.0

static func _grow(b: Dictionary, own: Array) -> Dictionary:
	var m := b.duplicate(); m["own_ids"] = own; var more := {}
	for o in own:
		var q: Dictionary = db[o]; m.mana += int(q.mana * OWN_MANA)
		if q.has("trig"):
			m.tn += 1
			if m.tk == 0: m.tk = q.trig
		elif is_shot(q): m["cargo"] = m.get("cargo", []) + [o]      # flies along inside and comes out where this one hits
		elif b.type == T.MOD: m.m = merge(m.m.duplicate(), q.m)
		else: more = merge(more, q.m)
	if not more.is_empty(): m["own"] = more
	return m

static func stronger(m: Dictionary) -> bool: return m.keys().any(func(q): return q in COUNTED or q in OWN or q in HIT or q in ["miles", "hot", "mini", "wait"] or q in SCALED and m[q] > 0.0 or q == "dmul" and m[q] > 1.0)      # whether a second one of these adds anything

static func with_own(m: Dictionary, d: Dictionary) -> Dictionary:
	## The modifiers of a shot together with what is built into one module of it.
	return merge(m.duplicate(), d.own) if d.has("own") else m

## What a modifier cannot change, by the kind of shot: numbers it has no use for, and ways of flying it never takes. Follows Combat._settle, _instant and _hitscan.
## The kinds of the big batch, and the modifiers that look something up. See Gags for what they do.
const FLIES := ["potion", "forks", "hook", "grapple", "runner", "recall"]                                                  # like any shot, and something on top
const HERE := ["cone", "aura", "helper", "site", "stars", "bones", "charge", "flyover", "micro", "crowdfund", "course", "wall", "half", "bottle", "domain"]      # does its work without flying anywhere by itself
const SOLO := ["totem", "veil", "portal", "cheer", "leave"]                                                                  # hits nobody, so no modifier means anything to it
const KINDS := FLIES + HERE + SOLO
const OWN := ["fed", "brain", "interest", "rush", "pals", "super", "shout"]                                               # modifiers that only change how hard the shot leaves
const HIT := ["grudge", "first", "last", "hurt", "lucky", "linger", "echo", "daze", "floaty", "strip", "tips", "glitter", "infect", "spill", "encore", "night", "otp", "plot"]      # asked at every hit
const FLY := ["miles", "hot", "shark", "drag", "wait", "mini", "trophy", "late", "waltz", "abreast", "halo", "cling"]             # and only of use to what flies
const GAGS := ["aff", "washes", "hover", "ramp", "catch", "queue", "learns", "bait"]      # fields that Gags has to look at
const NOBODY := ["dmg", "dmul", "crit", "smul", "size", "home", "grav", "bounce", "pierce", "chain", "split", "expl", "xdmg", "steal", "kb", "tr", "el", "spread", "hop", "credit"]      # means nothing to what hits nobody
const FLYING := F_PHASE | F_ACCEL | F_BOOMER | F_SPIRAL | F_ORBIT | F_SINE | F_AUTOAIM | F_DECEL | F_SPEED
const STAMPS := 10             # on a Punch Card,
const STAMP := 0.08            # what each is worth in melee damage,
const STAMP_T := 3.0           # and how long they last
const GREASE := 8.0            # mana Elbow Grease brings back
const CLOSE := F_PUNCH | F_GREASE | F_GUST
static func deaf(d: Dictionary) -> Array:
	var k: String = d.kind; var out := _deaf(d, k); if k == "again": return [[], 0]
	if k in ["drone", "blink", "tele", "decoy"] or d.has("reach"): out[1] |= F_DOOR
	if k not in HAND_KINDS: out[0].append_array(HAND_MODS)
	if k not in ["swing", "whirl"] or d.id == "divineblade": out[0].append("advance")
	if k in ["lunge", "slam"]: out[0].append("roundtrip")
	if k == "lunge" or d.id == "divineblade": out[0].append("broomswing")
	if k in HAND_KINDS and d.has("uses"): out[0].append("annual")
	if not d.get("melee", false): out[0].append("reach"); out[1] |= CLOSE
	elif not k in ["swing", "whirl"]: out[1] |= F_GUST
	if d.type != T.PROJ or k in HERE or k in SOLO or k in ["zap", "laser", "orbital", "drone", "blink", "decoy", "wxask", "swing", "whirl", "lunge", "slam"]: out[0].append_array(FLY)
	if k in HAND_KINDS: out[0].erase("drag")
	if k == "swing": out[0].erase("mini")
	if k == "lunge": out[0].erase("tr")
	if d.id == "divineblade": out[0].append("reach")
	if k in SOLO or k in ["blink", "decoy", "wxask", "heal", "shield", "slow", "sentry"]: out[0].append_array(HIT + OWN)
	elif k == "zone": out[0].append_array(HIT)
	return out
static func _deaf(d: Dictionary, k: String) -> Array:
	if k in ["swing", "whirl", "lunge", "slam"]: return [["smul", "home", "grav", "bounce", "pierce", "tr", "lmul", "hop"], (FLYING & ~F_SPEED) | F_FAR]
	if k == "decoy": return [["dmg", "dmul", "crit", "smul", "size", "home", "grav", "bounce", "pierce", "chain", "split", "expl", "xdmg", "steal", "kb", "tr", "el", "lmul", "spread", "hop", "credit"], ~0]
	if k == "blink": return [["dmg", "dmul", "crit", "smul", "size", "home", "grav", "bounce", "pierce", "chain", "split", "expl", "xdmg", "steal", "kb", "tr", "el", "hop", "credit"], FLYING | F_FAR | F_ROOT | F_REACT | F_COPY | F_SHATTER | F_CRITX]
	if k in SOLO: return [NOBODY.duplicate(), ~0]
	if k in HERE:
		var out := ["smul", "home", "grav", "bounce", "pierce", "tr", "hop", "split", "credit", "spread"]; var fl := FLYING | F_FAR | F_ROOT | F_COPY
		if k in ["cone", "site", "stars", "charge", "flyover", "micro", "half", "course", "crowdfund"]: out.append("lmul")
		if k in ["site", "stars", "domain", "bottle", "wall"]: out.append("chain")
		if k == "half": out.append_array(["size", "expl", "xdmg", "el", "kb"])
		if k == "crowdfund": out.erase("smul")
		if k == "flyover": out.erase("smul")
		return [out, fl]
	if d.type == T.STATIC:
		var out := ["smul", "home", "grav", "bounce", "pierce", "tr", "spread", "hop"]; var fl := FLYING | F_COPY
		if k != "cloud": out.append("credit")
		if k != "cloud": out.append("chain"); fl |= F_SHATTER
		if k == "sentry": out.append_array(["dmg", "dmul", "crit", "split", "steal", "kb"]); fl |= F_ROOT | F_CRITX | F_CRITWET | F_CRITBURN | F_CRITOIL | F_CRITICE | F_CRITTOX | F_NEAR | F_PRINT | F_CHAOS | F_WX
		if k in ["boom", "lift", "popcorn"]: out.append("lmul"); fl |= F_FAR
		if k in ["heal", "shield", "slow"]: out.append_array(["crit", "expl", "xdmg", "steal", "kb", "el"]); fl |= F_FAR | F_CRITX | F_SHATTER
		if k in ["shield", "slow"]: out.append_array(["dmg", "dmul"])
		if k in ["heal", "shield", "slow", "zone", "lift", "popcorn"]: out.append("split"); fl |= F_ROOT | (F_REACT if k != "lift" else 0)
		if k == "zone": out.append_array(["crit", "expl", "xdmg"]); fl |= F_CRITX
		return [out, fl]
	if k in ["zap", "laser"]: return [["smul", "home", "grav", "tr", "split", "hop"], FLYING | F_FAR | F_ROOT]
	if k == "orbital": return [["smul", "home", "grav", "bounce", "pierce", "chain", "tr", "lmul", "split", "hop", "credit"], FLYING | F_FAR | F_ROOT | F_COPY]
	if k == "drone": return [["smul", "home", "grav", "bounce", "pierce", "tr", "spread", "hop"], FLYING]
	if k == "meteor": return [["smul", "lmul", "hop"], 0]
	return [[], 0]

static func idx(id: String) -> int:
	if db.is_empty(): _build()
	return index.get(id, -1)

static func at(i) -> Dictionary:
	## By number, as casts carry them, or by word for those that have grown.
	if db.is_empty(): _build()
	if i is String: var m := get_mod(i); return m if not m.is_empty() else db.spark
	return db[order[clampi(int(i), 0, order.size() - 1)]]

static var _wilds: Array = []
static func wilds() -> Array:
	## What a Wild Card may turn into: any common modifier that does not run out and does not make you miss.
	if _wilds.is_empty(): _wilds = by_rarity[0].filter(func(id): var m: Dictionary = db[id]; return m.type == T.MOD and not m.has("uses") and not m.m.is_empty() and not astray(m.m) and not m.m.has("rec") and not m.has("rnd") and not m.has("burn"))
	return _wilds

static func roll(rng: RandomNumberGenerator, tier: float, type := -1) -> String:
	## Tier (0..6+) shifts rarity weights towards the rarer modules.
	if db.is_empty(): _build()
	var w := [maxf(1.0 - tier * 0.10, 0.28), 0.34 + tier * 0.04, 0.07 + tier * 0.028, 0.009 + tier * 0.012, 0.0008 + tier * 0.0018]
	for attempt in 24:
		var r := pick_weighted(rng, w)
		var pool: Array = by_rarity[r]
		var id: String = pool[rng.randi() % pool.size()]
		if type < 0 or db[id].type == type: return id
	return "spark"

static func pick_weighted(rng: RandomNumberGenerator, w: Array) -> int:
	var total := 0.0
	for x in w: total += x
	var v := rng.randf() * total
	for i in w.size():
		v -= w[i]
		if v <= 0.0: return i
	return w.size() - 1

static func _add(id: String, name: String, type: int, rar: int, mana: int, desc: String, d := {}) -> void:
	var m := {"id": id, "name": name, "type": type, "rar": rar, "mana": mana, "desc": desc, "cd": 0.0, "rt": 0.0}
	m.merge(d, true)
	if type == T.PROJ or type == T.STATIC:
		var base := {"d": 0.0, "s": 50.0, "l": 1.5, "r": 0.25, "g": 0.0, "v": "bolt", "c": Color("ffe066"), "e": 0, "x": 0.0, "xd": 0.0,
			# share: how much of the added damage each hit of something that hits again and again takes.
			"b": 0, "p": 0, "k": 2.0, "cr": 0.05, "sp": 0.0, "n": 1, "kind": "", "tk": 0, "tn": 0, "tt": 0.35, "home": 0.0, "chain": 0, "share": 1.0}
		base.merge(m, true)
		m = base; if m.s == 0.0 and not d.has("v"): m.v = "none"      # what does not fly is no bolt, or one would hang in the air where you stand
		m["rc"] = RECOIL.get(id.trim_suffix("_t").trim_suffix("_tm").trim_suffix("_2t"), 0.0) if type == T.PROJ else 0.0
		if m.kind in KINDS or GAGS.any(func(k): return m.has(k)): m["gag"] = true
	m["i"] = order.size(); m["key"] = order.size()
	index[id] = order.size()
	db[id] = m
	order.append(id)
	if not m.get("hidden", false) and not m.get("sig", false): by_rarity[rar].append(id)

static func _build() -> void:
	var P := T.PROJ
	# ---------------------------------------------------------------- projectiles
	var spark := {"d": 10.0, "s": 62.0, "l": 1.1, "c": Color("ffe066"), "cd": 0.05, "sp": 1.0}
	_add("spark", "Spark Bolt", P, 0, 5, "A quick, honest bolt of light. Many people's first power.", spark)
	_add("spark_t", "Spark Bolt + Trigger", P, 1, 7, "Casts the next group at everything it hits, or where it runs out. That group adds no cast delay.", _x(spark, {"tk": 1, "tn": 1}))
	_add("spark_tm", "Spark Bolt + Timer", P, 1, 7, "Casts the next group mid-flight, after 0.3 s. That group adds no cast delay.", _x(spark, {"tk": 2, "tn": 1, "tt": 0.3}))
	_add("spark_2t", "Spark Bolt + Twin Trigger", P, 2, 10, "Casts the next TWO groups at everything it hits, or where it runs out. They add no cast delay.", _x(spark, {"tk": 1, "tn": 2}))
	var pulse := {"d": 24.0, "s": 54.0, "l": 1.6, "r": 0.35, "v": "orb", "c": Color("ff6ad5"), "cd": 0.08}
	_add("pulse", "Pulse Shot", P, 1, 16, "A dense orb of intent. Hits hard, flies straight.", pulse)
	_add("pulse_t", "Pulse Shot + Trigger", P, 2, 19, "Pulse Shot that casts the next group at everything it hits, or where it runs out. That group adds no cast delay.", _x(pulse, {"tk": 1, "tn": 1}))
	_add("nail", "Nine Mil", P, 0, 4, "Just a bullet. Fast, cheap, slightly embarrassing next to a wizard.", {"d": 9.0, "s": 120.0, "l": 0.8, "g": 0.1, "c": Color("fff3c4"), "sp": 2.0, "cr": 0.1})
	_add("buck", "Buckshot", P, 0, 14, "Six pellets. Persuasive up close.", {"d": 7.0, "s": 78.0, "l": 0.4, "n": 6, "share": 0.6, "sp": 9.0, "cd": 0.22, "c": Color("ffc46b"), "k": 4.0})
	_add("getwell", "Get Well Soon", P, 0, 3, "Heals a friend it hits for 1 HP. Whatever multiplies damage multiplies that, too. Stings monsters a little.", {"d": 4.0, "s": 60.0, "l": 1.6, "r": 0.3, "pat": 1.0, "v": "card", "c": Color("7dffb0"), "cd": 0.02})
	_add("card", "Business Card", P, 0, 3, "Networking, weaponised. Reduces cast delay.", {"d": 7.5, "s": 84.0, "l": 0.7, "v": "card", "c": Color("f4f7ff"), "cd": -0.05, "p": 1})
	_add("ball", "Superball", P, 0, 6, "Bounces up to eight times and gets angrier each time.", {"d": 11.0, "s": 34.0, "l": 4.0, "g": 0.7, "b": 8, "v": "ball", "c": Color("66ffb3"), "kind": "ball"})
	_add("fire", "Fireball", P, 1, 24, "Classic. Explodes and sets things alight.", {"d": 18.0, "s": 40.0, "l": 2.0, "r": 0.4, "g": 0.15, "e": FIRE, "x": 3.6, "xd": 24.0, "v": "orb", "c": Color("ff7a2f"), "cd": 0.18})
	_add("fire_t", "Fireball + Trigger", P, 2, 28, "Fireball that casts the next group in the blast. That group adds no cast delay.", {"d": 18.0, "s": 40.0, "l": 2.0, "r": 0.4, "g": 0.15, "e": FIRE, "x": 3.6, "xd": 24.0, "v": "orb", "c": Color("ff7a2f"), "cd": 0.18, "tk": 1, "tn": 1})
	_add("frost", "Frost Shard", P, 0, 9, "Pierces once and chills. Enough chill freezes solid.", {"d": 13.0, "s": 58.0, "l": 1.2, "e": ICE, "p": 1, "v": "shard", "c": Color("8fe8ff"), "cd": 0.06})
	_add("zap", "Lightning", P, 2, 24, "Instant strike that jumps to two more targets. Loves wet ones.", {"d": 54.0, "s": 0.0, "l": 38.0, "e": ZAP, "kind": "zap", "chain": 2, "c": Color("b7a0ff"), "cd": 0.2})
	_add("laser", "Laser Pointer", P, 1, 11, "Hitscan. Pierces everyone in the meeting.", {"d": 17.0, "s": 0.0, "l": 70.0, "p": 99, "kind": "laser", "c": Color("ff3b5c"), "cd": 0.03})
	_add("rocket", "Rocket", P, 2, 38, "Starts slow. Does not stay slow.", {"d": 25.0, "s": 24.0, "l": 3.0, "r": 0.4, "x": 5.5, "xd": 60.0, "v": "rocket", "c": Color("ffb35c"), "fl": F_ACCEL, "rt": 0.4, "k": 10.0})
	_add("nade", "Pocket Grenade", P, 0, 20, "Bounces, thinks about it, explodes. Also launches you.", {"d": 5.0, "s": 27.0, "l": 1.4, "g": 1.0, "b": 9, "x": 4.8, "xd": 42.0, "v": "ball", "c": Color("7bd15a"), "cd": 0.3, "k": 9.0, "kind": "nade"})
	_add("missile", "Follow-Up", P, 1, 22, "A guided missile. It finds the nearest monster by itself, and it always follows up.", {"d": 20.0, "s": 30.0, "l": 4.0, "r": 0.4, "home": 8.0, "x": 4.2, "xd": 60.0, "v": "rocket", "c": Color("ff6fc8"), "fl": F_ACCEL, "uses": 25, "cd": 0.15, "k": 8.0})
	_add("tnt", "Short Fuse", P, 0, 26, "A bundle of TNT. Goes off after two seconds or at the first monster it touches, and the blast is huge. Also launches you.", {"d": 6.0, "s": 24.0, "l": 2.0, "r": 0.35, "g": 1.0, "b": 9, "x": 6.8, "xd": 90.0, "v": "tnt", "c": Color("ff4242"), "kind": "nade", "uses": 15, "cd": 0.35, "k": 15.0})
	_add("cannon", "Blunt Feedback", P, 0, 14, "A cannonball. Goes through the first one it hits, and nobody asks for more detail.", {"d": 75.0, "s": 66.0, "l": 2.0, "r": 0.5, "g": 0.5, "p": 1, "v": "bigball", "c": Color("8a93a5"), "uses": 30, "cd": 0.3, "k": 18.0})
	_add("hex", "Spirit Animal", P, 1, 20, "A hex. Turns the monster it hits into an animal of its own size for 3 s, and animals do not attack. Bosses are too full of themselves.", {"d": 10.0, "s": 46.0, "l": 1.6, "r": 0.45, "home": 2.0, "v": "orb", "c": Color("ff8af0"), "fl": F_HEX, "uses": 10, "cd": 0.2})
	_add("saw", "Buzzsaw", P, 1, 20, "Chews through a crowd and ricochets back for seconds.", {"d": 22.0, "s": 34.0, "l": 2.4, "r": 0.6, "p": 14, "b": 3, "v": "disc", "c": Color("d7deea"), "cd": 0.12, "cr": 0.12})
	_add("sign", "Street Sign Javelin", P, 1, 22, "STOP. Slow to throw, very final.", {"d": 58.0, "s": 72.0, "l": 2.0, "r": 0.4, "g": 0.35, "v": "sign", "c": Color("ff4242"), "cd": 0.35, "k": 14.0, "cr": 0.15, "p": 1})
	_add("bees", "Angry Bees", P, 1, 18, "Four bees with one grievance.", {"d": 5.0, "s": 24.0, "l": 2.8, "n": 4, "share": 0.5, "sp": 26.0, "home": 9.0, "e": TOX, "v": "bee", "c": Color("ffcf33"), "cd": 0.1})
	_add("cat", "Ghost Cat", P, 2, 24, "Pads through walls. Finds someone to dislike.", {"d": 40.0, "s": 17.0, "l": 5.0, "r": 0.5, "home": 6.0, "fl": F_PHASE, "v": "cat", "c": Color("c9b6ff"), "cd": 0.15, "p": 2})
	_add("acid", "Acid Flask", P, 1, 24, "Shatters into a corrosive pool.", {"d": 14.0, "s": 30.0, "l": 3.0, "g": 0.9, "e": TOX, "x": 2.5, "xd": 10.0, "v": "ball", "c": Color("8dff4a"), "kind": "pool", "cd": 0.2})
	_add("oil", "Olive Oil", P, 0, 12, "A slippery pool. Extra virgin, extra flammable.", {"d": 4.0, "s": 30.0, "l": 3.0, "g": 0.9, "e": OIL, "x": 2.5, "xd": 2.0, "v": "ball", "c": Color("a3913b"), "kind": "pool", "cd": 0.1})
	_add("water", "Fire Hydrant", P, 0, 6, "A gush that soaks and shoves. Wet things conduct.", {"d": 4.0, "s": 40.0, "l": 0.8, "g": 0.4, "n": 3, "sp": 7.0, "e": WET, "v": "orb", "c": Color("4aa8ff"), "k": 8.0, "flings": true})
	_add("flare", "Emergency Flare", P, 1, 14, "Burns where it lands, and lights up the dark around it for 14 s.", {"d": 16.0, "s": 42.0, "l": 2.4, "g": 0.55, "e": FIRE, "v": "orb", "c": Color("ff6a4a"), "kind": "flare", "rt": 0.15})
	_add("molotov", "Molotov", P, 0, 18, "A bottle, a rag, a bad evening.", {"d": 8.0, "s": 28.0, "l": 3.0, "g": 1.0, "e": FIRE, "x": 3.0, "xd": 14.0, "v": "ball", "c": Color("ff9a3d"), "kind": "pool", "cd": 0.25})
	_add("slash", "Crescent Slash", P, 1, 12, "A wide wave, short range. Cuts through everything.", {"d": 32.0, "s": 42.0, "l": 0.3, "r": 1.6, "p": 99, "v": "wave", "c": Color("7dffea"), "cd": 0.1, "k": 6.0, "melee": true})
	_add("hubcap", "Hubcap Boomerang", P, 0, 9, "Comes back. Hits both ways.", {"d": 18.0, "s": 44.0, "l": 1.8, "r": 0.5, "p": 99, "fl": F_BOOMER, "v": "disc", "c": Color("a8c0d8"), "cd": 0.12})
	_add("bowl", "Bowling Ball", P, 1, 26, "Rolls along the ground. Heavier than your problems.", {"d": 44.0, "s": 30.0, "l": 3.0, "r": 0.7, "g": 1.4, "p": 8, "b": 99, "v": "bigball", "c": Color("3a3f8f"), "kind": "roll", "k": 16.0, "cd": 0.3})
	_add("plasma", "Plasma Globe", P, 2, 30, "Drifts slowly, arcing into everything nearby.", {"d": 11.0, "s": 11.0, "l": 4.0, "r": 0.7, "p": 99, "e": ZAP, "v": "bigorb", "c": Color("a48bff"), "kind": "plasma", "share": 0.65, "cd": 0.25})
	_add("hole", "Black Hole", P, 3, 70, "Eats projectiles, monsters and frame rate.", {"d": 11.0, "s": 9.0, "l": 4.5, "r": 1.0, "p": 99, "fl": F_PHASE, "v": "hole", "c": Color("7a3cff"), "kind": "hole", "uses": 10, "rt": 0.75, "share": 0.55})
	_add("nado", "Tornado", P, 2, 36, "Wanders forward, lifting and shredding.", {"d": 20.0, "s": 13.0, "l": 5.0, "r": 1.8, "p": 99, "v": "nado", "c": Color("c8e6e0"), "kind": "nado", "share": 0.85, "cd": 0.35})
	_add("fworks", "Fireworks", P, 1, 26, "Bursts into eight sparks where it ends. Each takes a quarter of the added damage.", {"d": 12.0, "s": 38.0, "l": 0.8, "x": 2.5, "xd": 16.0, "v": "rocket", "c": Color("ff5ce1"), "kind": "fworks", "cd": 0.2})
	_add("meteor", "Meteor", P, 3, 64, "Calls something large down onto the point you aim at.", {"d": 40.0, "s": 60.0, "l": 3.0, "r": 1.3, "e": FIRE, "x": 7.5, "xd": 120.0, "v": "bigorb", "c": Color("ff5a1f"), "kind": "meteor", "uses": 15, "rt": 0.55, "k": 14.0})
	_add("sedan", "Yeet a Sedan", P, 3, 58, "You throw a car. It explodes. Insurance declined.", {"d": 95.0, "s": 32.0, "l": 4.0, "r": 1.7, "g": 0.8, "x": 6.5, "xd": 85.0, "e": FIRE, "v": "car", "c": Color("ff4d4d"), "uses": 15, "rt": 0.7, "k": 22.0})
	_add("orbital", "Orbital Strike", P, 3, 78, "Paints a target. One second later, a satellite agrees.", {"d": 210.0, "s": 0.0, "l": 90.0, "x": 5.0, "e": 0, "kind": "orbital", "c": Color("5cf2ff"), "uses": 12, "rt": 1.0})
	_add("nuke", "Tactical Nuke", P, 4, 150, "Please consider where you are standing.", {"d": 50.0, "s": 26.0, "l": 5.0, "r": 0.7, "g": 0.35, "x": 17.0, "xd": 860.0, "e": FIRE, "v": "rocket", "c": Color("fff200"), "uses": 5, "rt": 4.2, "k": 40.0})
	_add("drone", "Desk Drone", P, 2, 48, "Deploys a hovering drone that zaps for 10 s.", {"d": 7.0, "s": 14.0, "l": 10.0, "p": 99, "e": ZAP, "v": "drone", "c": Color("5cf2ff"), "kind": "drone", "rt": 0.5, "share": 0.35})
	_add("saw0", "Chainsaw", P, 2, 1, "Point blank. 0.6 s less delay for everything cast with it, and 0.17 s less recharge.", {"d": 9.0, "s": 30.0, "l": 0.09, "r": 0.9, "p": 99, "v": "wave", "c": Color("ffa94d"), "cd": -0.6, "rt": -0.17, "melee": true})
	_add("stapler", "Stapler", P, 0, 2, "Short range. 0.15 s less recharge.", {"d": 7.0, "s": 70.0, "l": 0.13, "c": Color("dfe6f2"), "rt": -0.15, "k": 1.0})
	_add("marker", "Highlighter", P, 1, 3, "Weak on its own, but every shot to its right in the same cast gets +8% critical chance.", {"d": 4.0, "s": 70.0, "l": 1.0, "c": Color("d8ff5a"), "gives": {"crit": 0.08}})
	_add("gossip", "Office Gossip", P, 1, 16, "It gets around: jumps from monster to monster, up to six times.", {"d": 18.0, "s": 56.0, "l": 1.4, "r": 0.35, "v": "orb", "c": Color("ff9ed8"), "cd": 0.1, "hop": 6})
	# close combat: no recoil, no flight. Melee does the work
	_add("jab", "Knuckle Sandwich", P, 0, 2, "A quick jab. Hardly any delay before the next one.", _x(MEL, {"d": 20.0, "reach": 4.2, "cone": 55.0, "cd": -0.07, "k": 1.5, "c": Color("ff5a5f"), "cr": 0.1}))
	_add("bat", "Baseball Bat", P, 0, 5, "A wide swing that sends whatever it hits flying.", _x(MEL, {"d": 36.0, "reach": 5.2, "cone": 130.0, "cd": 0.12, "k": 13.0, "flings": true, "c": Color("ffa62e")}))
	_add("pan", "Frying Pan", P, 1, 10, "A solid swing that bats enemy shots back at whoever fired them.", _x(MEL, {"d": 46.0, "reach": 4.8, "cone": 100.0, "cd": 0.14, "k": 8.0, "parry": true, "c": Color("7d8cff")}))
	_add("chair", "Office Chair", P, 1, 18, "Spins you around with it. Hits everybody near you four times.", _x(MEL, {"d": 16.0, "reach": 5.0, "cone": 360.0, "cd": 0.25, "k": 4.0, "kind": "whirl", "hits": 4, "c": Color("2fc8f0")}))
	_add("lunge", "Closing Argument", P, 1, 14, "Rush nine metres forward and hit everybody on the way.", _x(MEL, {"d": 56.0, "reach": 1.6, "cone": 0.0, "p": 999, "rt": 0.2, "k": 9.0, "kind": "lunge", "c": Color("ffb84d")}))
	_add("opener", "Letter Opener", P, 2, 13, "A long, thin blade. Cuts an opening: for 3 s, everything else you do to that monster does 40% more damage. Always crits at full health.", _x(MEL, {"d": 68.0, "reach": 6.4, "cone": 60.0, "cd": 0.13, "k": 2.0, "cr": 0.15, "fl": F_OPEN, "open": 0.4, "c": Color("e8ecff")}))
	_add("hammer", "Sledgehammer", P, 2, 26, "Slams the ground. In the air you drop with it, and the longer the fall, the bigger the blast.", _x(MEL, {"reach": 5.0, "cone": 0.0, "x": 5.6, "xd": 100.0, "rt": 0.2, "k": 5.0, "kind": "slam", "c": Color("ffc46b")}))
	_add("axe", "In Case of Fire", P, 3, 30, "A fire axe. Sets everything it hits alight, and always crits what is burning.", _x(MEL, {"d": 72.0, "reach": 5.8, "cone": 140.0, "e": FIRE, "cd": 0.35, "k": 9.0, "fl": F_CRITBURN, "c": Color("ff5a24")}))
	# ---------------------------------------------------------------- the big batch: what most of these do is in Gags, and what they do to a monster (aff) in Enemy.afflict
	_add("cease", "Cease and Desist", P, 0, 6, "A legal bolt. Whoever it hits may not attack for 2 s. Bosses have better lawyers.", {"d": 12.0, "s": 64.0, "l": 1.2, "aff": {"quiet": 2.0}, "cd": 0.06, "c": Color("ff4d5e")})
	_add("levit", "Levitating Expense", P, 0, 10, "Lifts a monster off the ground. It comes back down by itself, and that hurts it once more. Bosses stay seated.", {"d": 16.0, "s": 46.0, "l": 1.5, "r": 0.35, "aff": {"aloft": 1.1, "drop": 22.0}, "v": "orb", "cd": 0.1, "c": Color("bfe0ff")})
	_add("ooo", "Out of Office", P, 0, 9, "Puts a monster to sleep for 4 s. The hit that wakes it always crits. Bosses never sleep.", {"d": 9.0, "s": 50.0, "l": 1.4, "r": 0.4, "aff": {"asleep": 4.0}, "v": "orb", "c": Color("a9a4ff")})
	_add("mum", "Voicemail from Mum", P, 0, 15, "A very loud letter. Whoever stands in front of you runs away for 2 s. Bosses pretend they did not hear it.", {"d": 15.0, "s": 0.0, "l": 0.3, "p": 99, "kind": "cone", "far": 9.0, "wide": 80.0, "aff": {"scared": 2.0}, "k": 5.0, "cd": 0.2, "c": Color("ff7a8a")})
	_add("potion", "Unstable Potion", P, 0, 17, "Nobody labelled it. Goes off as fire, ice, shock, acid or a sleeping draught, new every time.", {"d": 8.0, "s": 29.0, "l": 3.0, "g": 0.45, "x": 3.8, "xd": 27.0, "v": "flask", "kind": "potion", "cd": 0.2, "c": Color("e07cff")})
	_add("forkspear", "Split Decision", P, 0, 10, "A spear that cannot make up its mind: a little way out it becomes three.", {"d": 14.0, "s": 56.0, "l": 1.2, "v": "spear", "kind": "forks", "cd": 0.08, "c": Color("9be8c8")})
	_add("filler", "Filler Content", P, 0, 9, "Five little darts, one after the other. All of them find somebody.", {"d": 4.0, "s": 40.0, "l": 2.2, "n": 5, "share": 0.35, "home": 9.0, "queue": 0.08, "cd": 0.08, "c": Color("c9a4ff")})
	_add("imp", "Tiny Intern", P, 0, 26, "An imp that walks beside you for 6 s and throws small balls of fire. Unpaid, but keen.", {"d": 8.0, "s": 10.0, "l": 6.0, "p": 99, "e": FIRE, "kind": "helper", "every": 1.0, "ball": "impfire", "far": 30.0, "beside": true, "share": 0.4, "v": "imp", "rt": 1.2, "c": Color("ff7a4a")})
	_add("frogs", "Frog Season", P, 0, 16, "Three frogs hop at the nearest monster. A frog that finishes one off comes back as two.", {"d": 11.0, "s": 11.0, "l": 5.0, "r": 0.5, "n": 3, "share": 0.5, "sp": 40.0, "home": 8.0, "kind": "runner", "bob": 1.5, "tall": 0.3, "v": "frog", "cd": 0.25, "c": Color("7bdc4a")})
	_add("longarm", "Long Arm of HR", P, 0, 7, "Your fist, but twelve metres long.", _x(MEL, {"d": 24.0, "reach": 12.0, "cone": 16.0, "stays": true, "cd": 0.05, "k": 7.0, "c": Color("ff9a4a")}))
	_add("webs", "Sticky Note", P, 0, 7, "Sticks a monster to the spot for 2.5 s. It can still shout and shoot. Bosses walk it off.", {"d": 12.0, "s": 58.0, "l": 1.2, "r": 0.35, "aff": {"rooted": 2.5}, "v": "note", "cd": 0.05, "c": Color("ffe95c")})
	_add("palm", "High-Tech Palm", P, 0, 8, "A short burst of energy from your open hand. It also holds you up for a moment in the air.", {"d": 13.0, "s": 0.0, "l": 16.0, "x": 2.2, "xd": 9.0, "kind": "laser", "hover": 3.4, "cd": 0.06, "c": Color("8ff0ff")})
	_add("stare", "Angry Stare", P, 0, 5, "A look that gets hotter the longer you hold it: +12% with every cast in a row, up to +120%.", {"d": 8.0, "s": 0.0, "l": 45.0, "kind": "laser", "ramp": 0.12, "c": Color("ff3030")})
	_add("rubber", "Rubber Band", P, 0, 6, "Half the damage right in front of you, and up to two and a half times as much at 30 m. Stretch it.", {"d": 12.0, "s": 80.0, "l": 1.0, "stretch": true, "v": "ring", "cd": 0.04, "c": Color("ff9db0")})
	_add("clip", "Paperclip Chain", P, 0, 11, "Links the monster it hits to the one next to it for 5 s. What you do to one, the other feels at half strength.", {"d": 16.0, "s": 58.0, "l": 1.3, "r": 0.3, "aff": {"link": 5.0}, "v": "ring", "cd": 0.08, "c": Color("c9d8ea")})
	_add("coffee", "Scalding Coffee", P, 0, 11, "A short splash. Soaks whoever is in it, and goes on scalding them for 2 s.", {"d": 10.0, "s": 0.0, "l": 0.3, "p": 99, "e": WET, "kind": "cone", "far": 7.0, "wide": 60.0, "aff": {"scald": 1.0}, "k": 3.0, "cd": 0.12, "c": Color("b5763f")})
	_add("potato", "Potato", P, 0, 8, "It is a potato. Surprisingly good.", {"d": 34.0, "s": 38.0, "l": 2.5, "r": 0.4, "g": 0.6, "v": "potato", "cd": 0.12, "k": 6.0, "c": Color("d8b070")})
	_add("dodge", "Dodgeball", P, 0, 8, "Comes back to you. Every one you catch makes the next throw 25% harder, up to twice as hard. Drop one for 4 s and you start over.", {"d": 10.5, "s": 42.0, "l": 1.7, "r": 0.45, "p": 99, "fl": F_BOOMER, "catch": 0.25, "v": "ball", "cd": 0.14, "k": 6.0, "c": Color("ff5a4a")})
	_add("traffic", "Traffic Cone", P, 0, 10, "Lands on somebody's head. They wander about for 3 s and cannot see you. Bosses have it taken off.", {"d": 14.0, "s": 36.0, "l": 2.0, "r": 0.4, "g": 0.4, "aff": {"lost": 3.0, "hat": 3.0}, "v": "cone", "cd": 0.1, "c": Color("ff8a2a")})
	_add("duck", "Rubber Duck", P, 0, 18, "Squeaks. Monsters go for it instead of you, and after three seconds, or as soon as they touch it, it explodes.", {"d": 6.0, "s": 22.0, "l": 3.0, "r": 0.4, "g": 1.0, "b": 9, "x": 4.4, "xd": 40.0, "v": "duck", "kind": "nade", "bait": true, "cd": 0.3, "k": 8.0, "c": Color("ffd83d")})
	_add("confetti", "Confetti Cannon", P, 0, 12, "Twenty tiny hits on everybody in front of you. Loves anything that counts hits.", {"d": 1.4, "s": 0.0, "l": 0.5, "p": 99, "share": 0.06, "kind": "cone", "far": 9.0, "wide": 50.0, "hits": 20, "k": 0.4, "cd": 0.25, "c": Color("ff7ae0")})
	_add("shuriken", "Shuriken Coaster", P, 0, 6, "Three at a time, fast and flat. Protects the table as well.", {"d": 5.0, "s": 96.0, "l": 0.8, "r": 0.25, "n": 3, "share": 0.5, "sp": 5.0, "cr": 0.12, "v": "disc", "cd": 0.05, "c": Color("a9c4d8")})
	_add("blower", "Leaf Blower", P, 0, 8, "Pushes everybody in front of you away, and blows their shots back at them.", {"d": 9.0, "s": 0.0, "l": 0.3, "p": 99, "kind": "cone", "far": 9.0, "wide": 60.0, "blows": true, "k": 15.0, "flings": true, "cd": 0.12, "c": Color("bfe8b0")})
	_add("toaster", "Toaster", P, 0, 10, "Ejects two burning slices, one after the other.", {"d": 12.0, "s": 44.0, "l": 1.6, "r": 0.35, "g": 0.35, "n": 2, "share": 0.7, "e": FIRE, "queue": 0.14, "v": "toast", "cd": 0.08, "c": Color("ffb05a")})
	_add("pigeon", "Pigeon", P, 0, 12, "Takes the scenic route. Always arrives.", {"d": 30.0, "s": 26.0, "l": 7.0, "r": 0.45, "home": 2.0, "fl": F_SPIRAL, "sure": true, "v": "pigeon", "cd": 0.12, "c": Color("b8c0d0")})
	_add("restrain", "Restraining Order", P, 1, 20, "Chains down everybody around the place it hits, for 3 s. Bosses appeal.", {"d": 22.0, "s": 50.0, "l": 1.8, "r": 0.4, "x": 4.6, "xd": 26.0, "aff": {"rooted": 3.0}, "v": "orb", "cd": 0.15, "c": Color("7de0a0")})
	_add("broom", "Haunted Broom", P, 1, 24, "Drifts ahead and sweeps in circles. Knocks everything over.", {"d": 15.0, "s": 8.0, "l": 4.0, "r": 0.5, "p": 99, "kind": "aura", "beat": 0.3, "far": 3.2, "share": 0.4, "k": 9.0, "flings": true, "v": "broom", "cd": 0.2, "c": Color("e0b070")})
	_add("hook", "Talent Acquisition", P, 1, 15, "A hook on a chain. Brings the first monster it hits right to you, or, out of a trigger, to where that went off. Bosses are happy where they are.", {"d": 46.0, "s": 70.0, "l": 0.7, "r": 0.5, "kind": "hook", "aff": {"yank": 1.0}, "k": 0.0, "v": "hook", "cd": 0.2, "c": Color("b0c0d0")})
	_add("bleed", "Stay in Your Lane", P, 1, 14, "The wound opens with every step: a monster it hits is hurt for each metre it walks, for 6 s.", {"d": 36.0, "s": 66.0, "l": 1.2, "aff": {"bleed": 4.0}, "v": "shard", "cd": 0.12, "c": Color("ff4a5a")})
	_add("invoice", "Overdue Invoice", P, 1, 12, "First reminder. Second reminder. The third one goes off in a blast.", {"d": 22.0, "s": 62.0, "l": 1.4, "r": 0.3, "aff": {"mark": 3.0, "pop": 80.0}, "v": "card", "cd": 0.08, "c": Color("ffc04a")})
	_add("plan", "Group Health Plan", P, 1, 18, "A bolt that jumps between monsters, up to five times. Every hit heals you and the friends beside you a little.", {"d": 17.0, "s": 54.0, "l": 1.4, "r": 0.35, "hop": 5, "mend": 1.5, "v": "orb", "cd": 0.12, "c": Color("8dffb0")})
	_add("bite", "Handheld Storm", P, 1, 16, "A spinning ball of wind and lightning, held in your palm and pressed into whoever is in front of you.", _x(MEL, {"d": 40.0, "reach": 4.4, "cone": 70.0, "x": 3.0, "xd": 30.0, "e": ZAP, "cd": 0.16, "k": 12.0, "c": Color("9fd0ff")}))
	_add("shake40", "Firm Handshake ×40", P, 1, 18, "Forty of them in one second, at whoever stands in front of you. The last one sends them off.", _x(MEL, {"d": 1.5, "share": 0.06, "reach": 4.6, "cone": 80.0, "hits": 40, "dur": 1.0, "beat": 0.025, "last": 14.0, "kind": "whirl", "cd": 0.25, "k": 0.3, "c": Color("ffd98a")}))
	_add("cutfirst", "Cut First, Explain Later", P, 1, 16, "Rush nine metres through everybody. Nothing happens. A second later, all of it does.", _x(MEL, {"d": 72.0, "reach": 1.7, "cone": 0.0, "p": 999, "rt": 0.2, "k": 0.0, "kind": "lunge", "aff": {"owed": 1.0}, "c": Color("e8f0ff")}))
	_add("shield", "Employee Shield", P, 1, 17, "Jumps between up to four monsters, then comes back through everybody and into your hand.", {"d": 22.0, "s": 58.0, "l": 1.5, "r": 0.5, "hop": 3, "returns": true, "v": "disc", "cd": 0.14, "k": 5.0, "c": Color("5a8aff")})
	_add("grapple", "Networking Event", P, 1, 10, "A line that pulls you to whatever it hits.", {"d": 30.0, "s": 90.0, "l": 0.6, "r": 0.4, "kind": "grapple", "v": "hook", "cd": 0.1, "rt": 0.1, "c": Color("8a94ff")})
	_add("downsized", "Downsized", P, 1, 16, "Shrinks a monster for 6 s. Half the size, half the damage. Bosses only feel smaller.", {"d": 30.0, "s": 56.0, "l": 1.3, "r": 0.4, "aff": {"small": 6.0}, "v": "orb", "cd": 0.12, "c": Color("6ae0ff")})
	_add("vending", "Vending Machine Tip-Over", P, 1, 30, "One falls on them. Whoever it finishes off sometimes leaves a drink.", {"d": 0.0, "s": 0.0, "l": 0.55, "x": 3.4, "xd": 84.0, "k": 6.0, "kind": "site", "wait": 0.55, "aff": {"stun": 0.6}, "v": "vending", "rt": 0.25, "c": Color("ff5a5f")})
	_add("micro", "Microwave", P, 1, 28, "Hums for two seconds, then cooks everybody in a line. Do not put forks in it.", {"d": 104.0, "s": 0.0, "l": 2.3, "p": 99, "e": FIRE, "kind": "micro", "far": 40.0, "v": "micro", "rt": 0.45, "c": Color("ffd98a")})
	_add("trolley", "Shopping Trolley", P, 1, 18, "Get in. Rolls you a long way through everybody, and hits harder downhill.", _x(MEL, {"d": 62.0, "reach": 1.9, "cone": 0.0, "p": 999, "rt": 0.35, "k": 14.0, "kind": "lunge", "dur": 0.55, "ride": true, "c": Color("c9d1e0")}))
	_add("disco", "Disco Ball", P, 1, 34, "Hangs over the place you cast it for 5 s, and shines at up to four monsters at once.", {"d": 6.0, "s": 0.0, "l": 5.0, "p": 99, "kind": "helper", "every": 0.4, "most": 4, "far": 15.0, "up": 3.4, "share": 0.25, "v": "disco", "rt": 0.4, "c": Color("ff9ef0")})
	_add("stag", "Support Animal", P, 2, 30, "A silver stag. Charges through everybody, and washes off whatever burns, chills or poisons you.", {"d": 68.0, "s": 26.0, "l": 2.4, "r": 1.0, "p": 99, "kind": "runner", "tall": 0.9, "washes": true, "v": "stag", "k": 12.0, "rt": 0.3, "c": Color("cfe6ff")})
	_add("snowball", "Snowball Effect", P, 2, 28, "Bounces between monsters up to ten times, back and forth if it must, and hits 15% harder every time.", {"d": 27.0, "s": 40.0, "l": 1.8, "r": 0.5, "e": ICE, "hop": 10, "grows": 0.15, "v": "bigorb", "uses": 15, "cd": 0.2, "c": Color("bff0ff")})
	_add("wish", "Wishing on Everything", P, 2, 36, "Stars fall on every monster around you.", {"d": 0.0, "s": 0.0, "l": 0.0, "x": 1.6, "xd": 72.0, "kind": "stars", "far": 16.0, "most": 14, "rt": 0.35, "c": Color("ffe27a")})
	_add("crew", "Bare Bones", P, 2, 46, "Raises a skeleton that fights for you for 12 s. Monsters that fall near it get up and join, up to five.", {"d": 20.0, "s": 9.0, "l": 12.0, "p": 99, "kind": "bones", "every": 0.8, "far": 16.0, "share": 0.45, "v": "bones", "rt": 0.9, "c": Color("e8e4d0")})
	_add("inhale", "Inhale for Effect", P, 2, 40, "Hold the button to breathe in. The longer, the wider the beam and the harder it hits. Up to 1.6 s.", {"d": 190.0, "s": 0.0, "l": 4.0, "p": 99, "kind": "charge", "far": 60.0, "k": 10.0, "rt": 1.8, "c": Color("7fd8ff")})
	_add("army", "Army of Me", P, 2, 34, "Four copies of you run at the nearest monsters and burst.", {"d": 10.0, "s": 17.0, "l": 3.5, "r": 0.6, "n": 4, "share": 0.4, "sp": 60.0, "home": 7.0, "x": 3.2, "xd": 40.0, "kind": "runner", "tall": 0.8, "v": "runner", "uses": 12, "rt": 0.3, "c": Color("ff9a3d")})
	_add("swords", "Sword Subscription", P, 2, 46, "Golden doors open behind you and keep throwing swords for 6 s. Cancel any time.", {"d": 12.5, "s": 0.0, "l": 6.0, "p": 99, "kind": "helper", "every": 0.3, "ball": "sword", "far": 45.0, "behind": true, "share": 0.3, "v": "gate", "rt": 0.7, "c": Color("ffd23f")})
	_add("recall", "HR-Approved Hammer", P, 2, 22, "Stays where it lands. Cast it again and it flies back to you, 60% harder, through everybody on the way.", {"d": 62.0, "s": 54.0, "l": 1.4, "r": 0.6, "p": 2, "g": 0.2, "kind": "recall", "v": "mallet", "cd": 0.2, "k": 10.0, "c": Color("9ab8ff")})
	_add("takeover", "Hostile Takeover", P, 3, 58, "Tentacles break through the floor where you aim and throw everybody into the air.", {"d": 0.0, "s": 0.0, "l": 0.7, "x": 8.0, "xd": 170.0, "k": 6.0, "e": WET, "kind": "site", "wait": 0.7, "aff": {"aloft": 1.6, "drop": 60.0}, "v": "arms", "uses": 10, "rt": 0.6, "c": Color("b05cff")})
	_add("opinion", "Strong Personal Opinion", P, 3, 20, "A ray that goes through everybody. Every monster it finishes off makes it do 1 more damage, for the whole run.", {"d": 62.0, "s": 0.0, "l": 60.0, "p": 99, "kind": "laser", "learns": true, "cd": 0.1, "c": Color("c05cff")})
	_add("piano", "Grand Piano", P, 3, 62, "From very high up.", {"d": 0.0, "s": 0.0, "l": 1.1, "x": 6.4, "xd": 330.0, "k": 14.0, "kind": "site", "wait": 1.1, "aff": {"stun": 1.0}, "v": "piano", "uses": 10, "rt": 0.7, "c": Color("f4f7ff")})
	_add("train", "Commuter Train", P, 3, 66, "The 8:14 comes through right where you aim, from one side to the other. It does not stop here.", {"d": 280.0, "s": 46.0, "l": 1.9, "r": 2.6, "p": 99, "kind": "flyover", "across": true, "k": 26.0, "v": "train", "uses": 10, "rt": 0.7, "c": Color("ffc93d")})
	_add("final", "Final Notice", P, 4, 90, "A slow green bolt. Ends any monster outright, and takes a big piece out of a boss.", {"d": 780.0, "s": 22.0, "l": 5.0, "r": 0.6, "home": 1.6, "aff": {"doom": 1.0}, "v": "bigorb", "uses": 3, "rt": 1.6, "c": Color("3dff6a")})
	_add("dragon", "Dragon on Retainer", P, 4, 130, "Flies in from behind you and burns down everything in a long line ahead.", {"d": 620.0, "s": 34.0, "l": 2.6, "r": 5.5, "p": 99, "e": FIRE, "kind": "flyover", "k": 10.0, "burns": true, "v": "dragon", "uses": 4, "rt": 1.2, "c": Color("ff5a2a")})
	_add("crowdfund", "Crowdfunding", P, 4, 120, "An orb grows over your head for 4 s, with every cast anybody makes. Then it is thrown.", {"d": 0.0, "s": 44.0, "l": 4.0, "r": 1.4, "x": 11.0, "xd": 520.0, "k": 24.0, "kind": "crowdfund", "each": 45.0, "v": "bigorb", "uses": 4, "rt": 0.6, "c": Color("7fd0ff")})
	_add("once", "Once", P, 4, 60, "One punch. You get one.", _x(MEL, {"d": 4000.0, "reach": 7.0, "cone": 100.0, "k": 40.0, "uses": 1, "rt": 1.0, "c": Color("ffd23f")}))
	_add("moon", "Moon", P, 4, 150, "Pulls it down, briefly.", {"d": 0.0, "s": 0.0, "l": 2.2, "x": 26.0, "xd": 1500.0, "k": 30.0, "kind": "site", "wait": 2.2, "v": "moon", "uses": 2, "rt": 2.0, "c": Color("e8ecff")})
	_add("course", "Three-Course Spell", P, 4, 46, "Remembers the last three of fire, ice and shock you cast. The mix decides which of ten spells comes out.", {"d": 0.0, "s": 0.0, "l": 0.0, "kind": "course", "v": "none", "rt": 0.35, "c": Color("ffb0ff")})
	# ---------------------------------------------------------------- statics: they stay where they are cast, and push nobody
	var Z := T.STATIC
	_add("boom", "Detonate", Z, 1, 26, "Explodes exactly where it is cast. Made for triggers.", {"d": 0.0, "s": 0.0, "l": 0.0, "x": 5.0, "xd": 55.0, "kind": "boom", "c": Color("ffb35c"), "cd": 0.2, "k": 14.0})
	_add("cryo", "Cryo Burst", Z, 1, 22, "Flash-freezes everything around the cast point. Bosses only get cold.", {"s": 0.0, "l": 0.0, "x": 6.0, "xd": 30.0, "e": ICE, "fl": F_FREEZE, "kind": "boom", "c": Color("8fe8ff"), "cd": 0.2})
	_add("heal", "Healing Circle", Z, 2, 30, "A warm ring that mends anyone standing in it.", {"s": 0.0, "l": 6.0, "r": 4.5, "d": 6.0, "kind": "heal", "c": Color("7dff9a"), "uses": 20, "rt": 0.15})
	_add("patch", "Quick Fix", Z, 0, 18, "A small ring that mends anyone standing in it, for 3 s.", {"s": 0.0, "l": 3.0, "r": 3.0, "d": 8.0, "kind": "heal", "c": Color("a8ffb8"), "uses": 15, "rt": 0.1})
	_add("bubble", "Personal Space", Z, 2, 38, "A bubble that stops enemy shots for 6 s, lasers and lightning too. Blasts and fire on the ground get through.", {"s": 0.0, "l": 6.0, "r": 4.2, "kind": "shield", "c": Color("6ab8ff"), "uses": 20, "rt": 0.25})
	_add("stasis", "Buffering Zone", Z, 2, 30, "Everything hostile inside loads at 25% speed.", {"s": 0.0, "l": 6.0, "r": 6.0, "kind": "slow", "c": Color("c7a6ff"), "rt": 0.2})
	_add("tele", "Teleport Bolt", P, 1, 20, "You end up where it ends up. Of several, where the last one does.", {"d": 5.0, "s": 58.0, "l": 0.9, "g": 0.25, "v": "orb", "c": Color("4dffd2"), "kind": "tele", "cd": 0.1})
	_add("blink", "Blink", P, 1, 14, "Skip twelve metres of your life.", {"s": 0.0, "l": 12.0, "kind": "blink", "c": Color("4dffd2"), "rt": 0.3})
	_add("lift", "Updraft", Z, 0, 25, "Throws you and the friends beside you skyward, and scatters whoever else is near. Until you land, each further one is weaker, and after three they do nothing for you. In a trigger it only throws the others.", {"s": 0.0, "l": 0.0, "x": 4.0, "xd": 8.0, "k": 14.0, "kind": "lift", "c": Color("d6fff4"), "rt": 0.5})
	_add("brim", "Hot Take", Z, 1, 30, "A fiery blast that leaves the ground burning.", {"d": 10.0, "s": 0.0, "l": 0.0, "r": 3.6, "x": 4.5, "xd": 42.0, "e": FIRE, "kind": "boom", "zone": "fire", "c": Color("ff7a2f"), "cd": 0.2, "k": 8.0})
	_add("venom", "Gas Leak", Z, 1, 28, "A toxic burst that leaves a pool of acid.", {"d": 11.0, "s": 0.0, "l": 0.0, "r": 4.0, "x": 4.2, "xd": 16.0, "e": TOX, "kind": "boom", "zone": "tox", "c": Color("8dff4a"), "cd": 0.2, "k": 4.0})
	_add("short", "Short Circuit", Z, 2, 32, "A shock blast that arcs on to four more monsters.", {"s": 0.0, "l": 0.0, "x": 5.0, "xd": 60.0, "e": ZAP, "kind": "boom", "arc": 4, "c": Color("b7a0ff"), "cd": 0.2, "k": 5.0})
	_add("camp", "Campfire", Z, 0, 22, "A circle of fire that burns for 6 s.", {"d": 16.0, "s": 0.0, "l": 6.0, "r": 4.0, "e": FIRE, "kind": "zone", "zone": "fire", "c": Color("ff9a3d"), "rt": 0.25})
	_add("popcorn", "Popcorn", Z, 1, 30, "Ten small pops, all over the place.", {"s": 0.0, "l": 0.0, "r": 6.0, "x": 2.6, "xd": 20.0, "kind": "popcorn", "c": Color("fff0b8"), "cd": 0.25, "k": 4.0})
	_add("dance", "Rain Dance", Z, 3, 80, "Calls a thunderstorm over the biome you are in for 45 s. It strikes everybody.", {"kind": "wxask", "v": "cloud", "c": Color("b7a0ff"), "uses": 5, "rt": 1.6})
	_add("cloud", "Personal Raincloud", Z, 2, 48, "Soaks what is below for 8 s and strikes it with lightning.", {"d": 7.0, "s": 0.0, "l": 8.0, "r": 7.0, "p": 99, "e": ZAP, "kind": "cloud", "v": "cloud", "c": Color("8fa8d8"), "rt": 0.45, "share": 0.3, "uses": 15})
	# the same cloud with other weather in it. These hit everybody below at once, see Combat._shed
	_add("snowcloud", "Cold Front", Z, 2, 48, "A blizzard of your own, for 8 s. Everything below takes ice damage and freezes before long.", {"d": 5.0, "s": 0.0, "l": 8.0, "r": 7.0, "p": 99, "e": ICE, "kind": "cloud", "rain": true, "v": "cloud", "c": Color("bfeaff"), "rt": 0.45, "share": 0.25, "uses": 15})
	_add("firecloud", "Heat Dome", Z, 2, 48, "Rains embers for 8 s. Everything below takes fire damage and burns.", {"d": 5.0, "s": 0.0, "l": 8.0, "r": 7.0, "p": 99, "e": FIRE, "kind": "cloud", "rain": true, "v": "cloud", "c": Color("ff7a2f"), "rt": 0.45, "share": 0.25, "uses": 15})
	_add("toxcloud", "Smog Alert", Z, 2, 48, "Rains acid for 8 s. Everything below takes toxic damage and is poisoned.", {"d": 5.0, "s": 0.0, "l": 8.0, "r": 7.0, "p": 99, "e": TOX, "kind": "cloud", "rain": true, "v": "cloud", "c": Color("8dff4a"), "rt": 0.45, "share": 0.25, "uses": 15})
	_add("well", "Crowd Control", Z, 2, 45, "Drags every monster nearby into one spot for 4 s.", {"d": 3.0, "s": 0.0, "l": 4.0, "r": 10.0, "p": 99, "kind": "well", "v": "well", "c": Color("c77dff"), "rt": 0.45, "share": 0.35})
	_add("nest", "Beehive", Z, 2, 50, "Lets out an angry bee twice a second, for 6 s.", {"d": 6.0, "s": 0.0, "l": 6.0, "e": TOX, "p": 99, "kind": "nest", "v": "nest", "c": Color("ffcf33"), "rt": 0.45, "share": 0.4, "uses": 30})
	_add("mine", "Passive Aggression", Z, 1, 26, "A mine. Says nothing until somebody comes close.", {"s": 0.0, "l": 25.0, "x": 4.8, "xd": 72.0, "p": 99, "kind": "mine", "v": "mine", "c": Color("ff5a5f"), "cd": 0.2, "k": 12.0})
	_add("quills", "Prickly Personality", Z, 0, 15, "Quills all around you. A monster they hit again within 6 s takes 25% more every time, up to ten times.", {"s": 0.0, "l": 0.0, "x": 5.4, "xd": 11.0, "aff": {"prick": 0.25}, "kind": "boom", "cd": 0.12, "k": 2.0, "c": Color("d8b48a")})
	_add("banana", "Banana Peel", Z, 0, 12, "Lies in front of you for 20 s. Whoever steps on it slides off, into whoever is behind.", {"s": 0.0, "l": 20.0, "x": 3.4, "xd": 38.0, "p": 99, "kind": "mine", "near": 1.6, "ahead": 4.0, "aff": {"stun": 0.8}, "v": "banana", "cd": 0.12, "k": 20.0, "c": Color("ffe14a")})
	_add("desk", "Standing Desk", Z, 0, 28, "Stands there for 10 s. Whoever is near it does 25% more damage, friends too. Good posture included.", {"s": 0.0, "l": 10.0, "r": 7.0, "p": 99, "kind": "totem", "v": "desk", "rt": 0.3, "c": Color("ffb84d")})
	_add("veil", "Dress Code: Invisible", Z, 1, 24, "Monsters lose sight of you for 4 s. The next cast does triple damage and ends it. Bosses remember where you were.", {"s": 0.0, "l": 4.0, "kind": "veil", "v": "none", "uses": 10, "rt": 0.2, "c": Color("9ab0ff")})
	_add("wall", "Drawing the Line", Z, 1, 26, "A wall of rock rises in front of you for 6 s. Monsters go around it, and no shot gets through, not even yours. You can stand on it.", {"d": 45.0, "s": 0.0, "l": 6.0, "p": 99, "k": 12.0, "kind": "wall", "v": "none", "rt": 0.3, "c": Color("a08a70")})
	_add("bottle", "Bottled Up", Z, 1, 24, "For 5 s, you only take half of every hit and keep the rest inside. Then all of it comes out, three times as hard.", {"s": 0.0, "l": 5.0, "x": 8.0, "xd": 50.0, "k": 12.0, "kind": "bottle", "v": "none", "rt": 0.4, "c": Color("ff8a5a")})
	_add("sidedoor", "Side Door", Z, 2, 38, "Two doors for 10 s: one in front of you, one where you aim. Shots that go in come out over there, 50% harder. Rays do not fit through.", {"s": 0.0, "l": 10.0, "kind": "portal", "v": "none", "rt": 0.3, "c": Color("ffa04a")})
	_add("frenzy", "All-Hands Frenzy", Z, 3, 60, "You and every friend near you cast 40% faster for 12 s.", {"s": 0.0, "l": 12.0, "kind": "cheer", "v": "none", "uses": 6, "rt": 0.3, "c": Color("ff5a5f")})
	_add("paid", "Paid Leave", Z, 3, 40, "For 3 s nothing can hurt you, and you cannot attack. Also ends burning, poison and cold.", {"s": 0.0, "l": 3.0, "kind": "leave", "v": "none", "uses": 8, "rt": 0.2, "c": Color("ffd98a")})
	_add("nobody", "Nobody Move", Z, 3, 75, "A dome of stopped time for 4 s. Only you and your friends can move in it. Bosses are merely slow.", {"s": 0.0, "l": 4.0, "r": 9.0, "kind": "slow", "hard": true, "uses": 8, "rt": 0.4, "c": Color("9a8aff")})
	_add("domain", "My Office, My Rules", Z, 4, 120, "A dome for 8 s. Every hit on a monster inside is a critical one, whoever lands it.", {"s": 0.0, "l": 8.0, "r": 11.0, "x": 11.0, "xd": 100.0, "kind": "domain", "v": "none", "uses": 4, "rt": 0.6, "c": Color("ff3d6a")})
	_add("half", "Perfectly Balanced Budget", Z, 4, 140, "Half of the monsters around you turn to dust. Bosses take a cut.", {"d": 900.0, "s": 0.0, "l": 0.0, "far": 32.0, "kind": "half", "v": "none", "uses": 3, "rt": 1.6, "c": Color("d8a0ff")})
	# hidden projectiles used as sub-munitions and by monsters
	_add("impfire", "Small Fire", P, 0, 0, "", {"d": 8.0, "s": 34.0, "l": 1.4, "r": 0.3, "e": FIRE, "v": "orb", "c": Color("ff7a4a"), "hidden": true})
	_add("sword", "Sword", P, 0, 0, "", {"d": 12.5, "s": 78.0, "l": 1.0, "r": 0.35, "v": "blade", "c": Color("ffd23f"), "hidden": true})
	_add("prong", "Prong", P, 0, 0, "", {"d": 8.0, "s": 56.0, "l": 0.9, "v": "spear", "c": Color("9be8c8"), "hidden": true})
	_add("release", "All of It", Z, 0, 0, "", {"s": 0.0, "l": 0.0, "x": 8.0, "xd": 50.0, "k": 12.0, "kind": "boom", "c": Color("ff8a5a"), "hidden": true})
	_add("ember", "Ember", P, 0, 0, "", {"d": 4.0, "s": 24.0, "l": 0.9, "g": 0.5, "e": 0, "c": Color("ff8ae8"), "x": 1.6, "xd": 3.0, "hidden": true})
	_add("tire", "Tire", P, 0, 0, "", {"d": 16.0, "s": 26.0, "l": 5.0, "r": 0.8, "g": 1.0, "b": 9, "v": "bigball", "c": Color("2b2b33"), "kind": "roll", "hidden": true, "k": 12.0})
	_add("icicle", "Icicle", P, 0, 0, "", {"d": 14.0, "s": 40.0, "l": 3.0, "r": 0.4, "e": ICE, "v": "shard", "c": Color("9ff0ff"), "hidden": true})
	_add("spit", "Spit", P, 0, 0, "", {"d": 12.0, "s": 26.0, "l": 3.0, "r": 0.4, "g": 0.8, "e": TOX, "v": "ball", "c": Color("a6ff4d"), "hidden": true})
	_add("gust", "Blade of Air", P, 0, 0, "", {"d": 1.0, "s": 38.0, "l": 0.4, "r": 1.5, "p": 99, "v": "wave", "c": Color("ffffff"), "hidden": true, "k": 3.0})
	_add("claw", "Claw", P, 0, 0, "", {"d": 14.0, "s": 26.0, "l": 0.14, "r": 1.3, "p": 99, "v": "wave", "c": Color("ffd0d0"), "hidden": true, "k": 8.0})
	_add("lifeboat", "Lifeboat", P, 0, 0, "", {"d": 22.0, "s": 30.0, "l": 6.0, "r": 1.1, "g": 0.9, "x": 5.0, "xd": 24.0, "e": WET, "v": "car", "c": Color("ff9040"), "hidden": true, "k": 14.0})
	_add("ad", "Pop-up Ad", P, 0, 0, "", {"d": 15.0, "s": 15.0, "l": 6.0, "r": 0.9, "home": 1.4, "v": "card", "c": Color("ff4fd8"), "hidden": true})

	# ---------------------------------------------------------------- modifiers
	var M := T.MOD
	_add("dmg", "Protein Shake", M, 0, 5, "+10 damage.", {"m": {"dmg": 10.0}, "cd": 0.05})
	_add("crunch", "Crunch Time", M, 0, 8, "+150% damage.", {"m": {"dmul": 2.5}, "uses": 30, "cd": 0.05})
	_add("heavy", "Dead Weight", M, 1, 8, "+28 damage, half speed, more knockback and recoil.", {"m": {"dmg": 28.0, "smul": 0.5, "kb": 6.0, "rec": 3.0}, "cd": 0.15})
	_add("dmg2", "Creatine", M, 2, 14, "+30 damage.", {"m": {"dmg": 30.0}, "cd": 0.08})
	_add("dmg3", "Personal Trainer", M, 3, 30, "+75 damage.", {"m": {"dmg": 75.0}, "cd": 0.15})
	_add("dmgr", "Performance Review", M, 0, 8, "Between -10 and +40 damage, new every cast.", {"m": {}, "rnd": [-10, 40], "cd": 0.05})
	_add("dmgm", "All-Nighter", M, 2, 0, "Burns half of your remaining mana. +1 damage for every 3 of it.", {"m": {}, "burn": 0.5, "cd": 0.12})
	_add("rage_m", "Road Rage", M, 1, 6, "+20 damage, 6 degrees more spread, +3 m/s recoil.", {"m": {"dmg": 20.0, "spread": 6.0, "rec": 3.0}, "cd": 0.08})
	_add("light", "Skip Leg Day", M, 1, 4, "3x speed, tighter aim, less recoil. -6 damage.", {"m": {"dmg": -6.0, "smul": 3.0, "spread": -6.0, "rec": -2.0}, "cd": -0.05})
	_add("crit", "Sharp Eye", M, 1, 5, "+18% critical chance. Beyond 100%, crits hit harder still.", {"m": {"crit": 0.18}})
	_add("fast", "Tailwind", M, 0, 3, "Projectiles fly 80% faster. Hold forward to step up to 3 m into a swing or spin.", {"m": {"smul": 1.8, "dmg": 2.0, "advance": 1}})
	_add("crit2", "Tunnel Vision", M, 2, 14, "+40% critical chance. Beyond 100%, crits hit harder still.", {"m": {"crit": 0.4}})
	_add("sure", "Sure Thing", M, 1, 8, "+100% critical chance. Beyond 100%, crits hit harder still.", {"m": {"crit": 1.0}, "uses": 30})
	_add("critx", "Overkill", M, 3, 20, "Critical hits deal 4x damage instead of 2x. Every further one adds 2x more.", {"m": {"fl": F_CRITX, "n_critx": 1}})
	_add("fast2", "Express Delivery", M, 1, 5, "Projectiles fly 3x as fast.", {"m": {"smul": 3.0}})
	_add("decel", "Second Thoughts", M, 1, 8, "Leaves fast, then slows to a crawl. +8 damage, +60% lifetime.", {"m": {"fl": F_DECEL, "smul": 1.7, "dmg": 8.0, "lmul": 1.6}, "cd": -0.05})
	_add("mach", "Speeding Ticket", M, 2, 16, "Direct hits do +1% damage for every m/s of speed. Blasts do not.", {"m": {"fl": F_SPEED, "n_mach": 1}})
	_add("lag", "Lag", M, 1, 6, "35% speed, double lifetime, +50% damage.", {"m": {"smul": 0.35, "lmul": 2.0, "dmul": 1.5}})
	_add("home", "Homing Instinct", M, 1, 10, "Projectiles curve toward enemies.", {"m": {"home": 7.0}})
	_add("friendreq", "Friend Request", M, 1, 6, "Projectiles curve toward the nearest friend and stay around them. Without one they fly as usual.", {"m": {"cling": 8.0}})
	_add("aim", "Aim Assist", M, 2, 12, "Snaps to the nearest enemy once, mid-flight, and curves toward it a little.", {"m": {"fl": F_AUTOAIM, "home": 2.0}})
	_add("bounce", "Rubber Coating", M, 0, 2, "+4 bounces.", {"m": {"bounce": 4, "lmul": 1.3}})
	_add("pierce", "Needlepoint", M, 1, 10, "Pierces 3 more enemies.", {"m": {"pierce": 3}})
	_add("big", "Growth Spurt", M, 1, 12, "Projectiles and blasts 60% larger.", {"m": {"size": 1.6, "dmg": 4.0}, "cd": 0.05})
	_add("long", "Overtime", M, 0, 4, "+75% lifetime.", {"m": {"lmul": 1.75}, "cd": 0.03})
	_add("nolla", "Instant Regret", M, 1, 1, "Lifetime of almost nothing. Pairs with Last Words.", {"m": {"lmul": 0.04}, "cd": -0.1})
	_add("grav", "Gravity", M, 0, 1, "Projectiles fall. +6 damage for the drama.", {"m": {"grav": 0.9, "dmg": 6.0}})
	_add("float", "Anti-Gravity", M, 0, 1, "Projectiles fall upward.", {"m": {"grav": -0.7}})
	_add("focus", "Deep Focus", M, 0, 2, "Removes 15 degrees of spread.", {"m": {"spread": -15.0, "crit": 0.04}})
	_add("m_fire", "Ignite", M, 0, 7, "Adds fire. Burns oil. Thaws what is frozen, and frozen targets take 60% more.", {"m": {"el": FIRE, "dmg": 4.0}})
	_add("m_ice", "Cold Shoulder", M, 0, 7, "Adds ice. Chills, then freezes.", {"m": {"el": ICE, "dmg": 3.0}})
	_add("m_zap", "Static Cling", M, 1, 9, "Adds shock. From a wet target it jumps on to another, and on again from every wet one.", {"m": {"el": ZAP, "dmg": 5.0}})
	_add("m_tox", "Expired Milk", M, 0, 7, "Adds toxic. Poison ignores armour.", {"m": {"el": TOX, "dmg": 3.0}})
	_add("m_wet", "Humidity", M, 0, 2, "+2 damage. Soaks targets. Sets up shock and freeze.", {"m": {"el": WET, "dmg": 2.0}})
	_add("m_boom", "Explosive Temper", M, 2, 20, "Impacts explode.", {"m": {"expl": 3.2, "xdmg": 20.0}, "cd": 0.12})
	_add("opening", "Grand Opening", M, 1, 16, "Impacts go off in a big blast.", {"m": {"expl": 5.0, "xdmg": 55.0}, "uses": 20, "cd": 0.1})
	_add("chain", "Chain Letter", M, 2, 14, "Hits forward themselves to two more victims.", {"m": {"chain": 2}})
	_add("hop", "Word of Mouth", M, 2, 12, "A shot flies on from whoever it hits to the next monster, up to 3 times, and hits just as hard. Rays, swings and statics stay where they are.", {"m": {"hop": 3}})
	_add("credit", "Taking Credit", M, 3, 16, "A direct hit adds 20% of the damage of each of your other shots within 10 m, of up to ten of them. They keep theirs.", {"m": {"credit": 0.2}})
	_add("call", "House Call", M, 2, 12, "Shots start right in front of the monster nearest to your aim, up to 40 m away. Out of a trigger, it is the one nearest to that.", {"m": {"fl": F_DOOR, "crit": 0.05}})
	_add("split", "Mitosis", M, 2, 20, "Splits into three weaker copies on impact.", {"m": {"split": 3}})
	_add("steal", "Blood Drive", M, 2, 16, "+35% damage. Heals you for 6% of damage dealt, up to 10% of your max HP a second.", {"m": {"steal": 0.06, "dmul": 1.35}})
	_add("orbit", "Orbit", M, 1, 6, "Projectiles circle you instead. +60% lifetime.", {"m": {"fl": F_ORBIT, "lmul": 1.6, "pierce": 1}})
	_add("spiral", "Corkscrew", M, 0, 2, "Spiral path. +5 damage.", {"m": {"fl": F_SPIRAL, "dmg": 5.0}})
	_add("sine", "Zigzag", M, 0, 1, "Weaves side to side. +4 damage.", {"m": {"fl": F_SINE, "dmg": 4.0}, "cd": -0.02})
	_add("boomr", "Return to Sender", M, 1, 6, "Projectiles come back to you.", {"m": {"fl": F_BOOMER, "pierce": 1, "lmul": 1.4}})
	_add("accel", "Momentum", M, 0, 5, "Accelerates forever. Direct hits do 40% more for every second the shot has flown.", {"m": {"fl": F_ACCEL | F_FAR, "n_accel": 1}})
	_add("phase", "Noclip", M, 2, 12, "Passes through walls and terrain. +25% lifetime.", {"m": {"fl": F_PHASE, "lmul": 1.25}})
	_add("t_fire", "Burnout", M, 1, 10, "Shots and lunges leave a trail of fire. Stacking boosts trail damage.", {"m": {"tr": FIRE, "n_trail": 1}})
	_add("t_tox", "Slug Trail", M, 1, 8, "Shots and lunges leave a trail of acid. Stacking boosts trail damage.", {"m": {"tr": TOX, "n_trail": 1}})
	_add("t_oil", "Leaky Tank", M, 0, 4, "Shots and lunges leave a trail of oil. Stacking boosts trail damage.", {"m": {"tr": OIL, "n_trail": 1}})
	_add("kb", "Rejection", M, 0, 3, "Huge knockback.", {"m": {"kb": 16.0, "dmg": 3.0}})
	_add("quick", "Quick Hands", M, 0, 4, "0.12 s less cast delay.", {"cd": -0.12, "m": {}})
	_add("rech", "Power Nap", M, 1, 8, "0.35 s less recharge.", {"rt": -0.35, "m": {}})
	_add("nowait", "No Small Talk", M, 2, 10, "This cast has no cast delay at all, whatever is in it.", {"nowait": true, "m": {}})
	_add("rech2", "Cancelled Meeting", M, 2, 14, "0.9 s less recharge.", {"rt": -0.9, "m": {}})
	_add("jitter", "Fifth Coffee", M, 1, 4, "0.06 s less cast delay and 0.2 s less recharge. 20 degrees more spread.", {"cd": -0.06, "rt": -0.2, "m": {"spread": 20.0}})
	_add("mana", "Second Wind", M, 1, -30, "Adds 30 mana before the rest of the cast is paid for. What does not fit is lost after the cast.", {"m": {}, "cd": 0.1})
	_add("fund", "Rainy Day Fund", M, 1, -120, "Adds 120 mana before the rest of the cast is paid for. What does not fit is lost after the cast.", {"m": {}, "uses": 10})
	_add("critwet", "Dry Humour", M, 1, 6, "Always crits targets that were already wet. +10% critical chance.", {"m": {"fl": F_CRITWET, "crit": 0.1}})
	_add("critburn", "Kick Them While They're Hot", M, 1, 6, "Always crits targets that were already burning. +10% critical chance.", {"m": {"fl": F_CRITBURN, "crit": 0.1}})
	_add("critoil", "Grease Trap", M, 1, 6, "Always crits targets that were already oiled. +10% critical chance.", {"m": {"fl": F_CRITOIL, "crit": 0.1}})
	_add("critice", "Cold Case", M, 1, 6, "Always crits targets that were already chilled or frozen. +10% critical chance.", {"m": {"fl": F_CRITICE, "crit": 0.1}})
	_add("crittox", "Food Critic", M, 1, 6, "Always crits targets that were already poisoned. +10% critical chance.", {"m": {"fl": F_CRITTOX, "crit": 0.1}})
	_add("blood", "Donate Plasma", M, 2, 0, "Costs 3 HP per cast. +70% damage.", {"m": {"dmul": 1.7, "fl": F_BLOOD, "blood": 1}})
	_add("gold", "Pay to Win", M, 2, 4, "+7 damage for every 100 coins you have. You keep the coins.", {"m": {"pay": 1}})
	_add("chaos", "Mystery Flavour", M, 0, 3, "Random element each cast. +7 damage.", {"m": {"dmg": 7.0, "fl": F_CHAOS}})
	_add("wxrep", "Weather Report", M, 1, 6, "+8 damage. Takes on the element of the weather around you: shock in a thunderstorm, ice in a blizzard.", {"m": {"dmg": 8.0, "fl": F_WX}})
	_add("glass", "Unhinged", M, 3, 18, "+120% damage, spread +14.", {"m": {"dmul": 2.2, "spread": 14.0}, "cd": 0.08})
	_add("omg", "Main Character", M, 4, 30, "+300% damage, 50% larger, homing. Every further one in the same shot adds 100% more than the one before.", {"m": {"dmul": 4.0, "size": 1.5, "home": 5.0, "star": 1}, "cd": 0.1})
	_add("near", "In Your Face", M, 1, 6, "+70% damage to monsters within 5 m of you.", {"m": {"fl": F_NEAR, "n_near": 1}, "cd": 0.03})
	_add("reach", "Selfie Stick", M, 1, 4, "Melee reaches 50% further.", {"m": {"reach": 0.5}})
	_add("grease", "Elbow Grease", M, 1, 0, "Melee hits give back 8 mana, up to five times a second.", {"m": {"fl": F_GREASE, "n_grease": 1}})
	_add("punch", "Punch Card", M, 2, 8, "Every melee hit stamps the card: +8% melee damage per stamp for 3 s, up to 10 stamps.", {"m": {"fl": F_PUNCH, "n_punch": 1}})
	_add("follow", "Follow-Through", M, 2, 12, "Swings also send out a blade of air that does half the damage.", {"m": {"fl": F_GUST, "n_gust": 1}, "cd": 0.05})
	_add("rc_up", "Kickback", M, 0, 6, "+9 m/s recoil. Aim down to fly.", {"m": {"rec": 9.0}})
	_add("rc_off", "Shock Absorber", M, 0, 2, "-9 m/s recoil and 4 degrees less spread.", {"m": {"rec": -9.0, "spread": -4.0}})
	_add("rc_rev", "Reverse Gear", M, 1, 4, "Recoil pulls you toward your aim instead. +3 m/s of it.", {"m": {"fl": F_REV, "rec": 3.0}})
	_add("rc_dmg", "Newton's Third Law", M, 2, 14, "+5% damage for every m/s of recoil.", {"m": {"fl": F_NEWTON, "n_newton": 1}})

	# what these do is looked up when they hit, see Gags
	_add("grudge", "Grudge", M, 0, 6, "+10% damage for every hit in a row on the same monster, up to ten.", {"m": {"grudge": 0.1, "n_on": 1}})
	_add("miles", "Commuter Miles", M, 0, 5, "+1 damage for every metre the shot has come, up to 40. Not for blasts.", {"m": {"miles": 1.0, "n_on": 1}})
	_add("first", "First Impressions Count", M, 0, 6, "+80% damage to monsters at full health.", {"m": {"first": 0.8, "n_on": 1}})
	_add("exit", "Exit Strategy", M, 0, 6, "+60% damage to monsters below a third of their health.", {"m": {"last": 0.6, "n_on": 1}})
	_add("flash", "Flashback Episode", M, 0, 5, "+100% damage while you are below half health. It all comes back to you.", {"m": {"hurt": 1.0, "n_on": 1}})
	_add("breakfast", "Second Breakfast", M, 0, 6, "+15 damage while you have at least 90% of your health.", {"m": {"fed": 15.0, "n_on": 1}})
	_add("shout", "Name Your Attack", M, 0, 6, "+15 damage, because you shout its name first. That takes a moment.", {"m": {"dmg": 15.0, "shout": 1, "n_on": 1}, "cd": 0.12})
	_add("penny", "Lucky Penny", M, 0, 5, "One hit in ten does triple damage.", {"m": {"lucky": 0.1, "n_on": 1}})
	_add("smalltalk", "Small Talk", M, 0, 3, "Shots and blasts half the size, +25% damage.", {"m": {"size": 0.5, "dmul": 1.25}})
	_add("attention", "Short Attention Span", M, 0, 6, "+20 damage, but it only lasts 40% as long.", {"m": {"dmg": 20.0, "lmul": 0.4}})
	_add("hotpotato", "Hot Potato", M, 0, 4, "+2 bounces, and +8 damage after every one of them.", {"m": {"bounce": 2, "hot": 8.0, "n_on": 1}})
	_add("trophy", "Participation Trophy", M, 0, 3, "A shot that hits nobody gives its mana back.", {"m": {"trophy": 1, "dmg": 2.0, "n_on": 1}})
	_add("strip", "Constructive Dismissal", M, 0, 5, "+4 damage. For 4 s, armour does not help whoever it hits.", {"m": {"strip": 4.0, "dmg": 4.0, "n_on": 1}})
	_add("memo", "Blunt Memo", M, 0, 7, "+3 damage, and a 15% chance to stun for 0.7 s. Bosses do not read memos.", {"m": {"daze": 0.15, "dmg": 3.0, "n_on": 1}})
	_add("slowburn", "Slow Burn", M, 0, 7, "Everything it does, it does again: another 60% of the damage, over 4 s.", {"m": {"linger": 0.6, "n_on": 1}})
	_add("zerog", "Zero-G Meeting", M, 0, 6, "+3 damage. Whoever is hit floats for a moment. Bosses are too heavy.", {"m": {"floaty": 0.7, "dmg": 3.0, "n_on": 1}})
	_add("tips", "Tip Jar", M, 0, 3, "+3 damage. Hits on monsters sometimes knock a coin loose.", {"m": {"tips": 0.06, "dmg": 3.0, "n_on": 1}})
	_add("sidekick", "Sidekick", M, 0, 8, "A small shot follows for 35% damage. A hand swing leaves a 35% afterimage after 0.22 s. Neither carries a payload.", {"m": {"mini": 0.35, "n_on": 1}})
	_add("later", "Procrastination", M, 0, 5, "The shot hangs in the air for a second first. Then it does 80% more damage.", {"m": {"wait": 1.0, "n_on": 1}})
	_add("glitter", "Glitter", M, 0, 2, "+5 damage. It never comes off.", {"m": {"dmg": 5.0, "glitter": 1, "n_on": 1}})
	_add("passon", "Pass It On", M, 1, 12, "Three seconds later the victim bursts, for 40% of what it took from you until then, and everybody next to it catches it as well.", {"m": {"infect": 0.4, "n_on": 1}})
	_add("domino", "Domino", M, 1, 8, "Damage that a monster did not need to fall goes on to the next one.", {"m": {"spill": 1, "dmg": 4.0, "n_on": 1}})
	_add("echoes", "Echo Chamber", M, 1, 10, "Every hit repeats a moment later, at 30% of its damage.", {"m": {"echo": 0.3, "n_on": 1}})
	_add("shark", "Pool Shark", M, 1, 6, "+3 bounces, and every one of them goes for a monster.", {"m": {"bounce": 3, "shark": 1, "n_on": 1}})
	_add("magnet", "Magnetised", M, 1, 8, "+6 damage. Shots drag foes along. Hand strikes pull them in once per 0.6 s. Bosses resist.", {"m": {"drag": 1.0, "dmg": 6.0, "n_on": 1}})
	_add("brain", "Big Brain", M, 1, 8, "+1 damage for every 12 points of mana your potential holds, up to +40.", {"m": {"brain": 1.0, "n_on": 1}})
	_add("rush", "Rush Order", M, 1, 6, "+3% damage for every m/s you are moving at when you cast.", {"m": {"rush": 0.03, "n_on": 1}})
	_add("pals", "Friendship Is Damage", M, 1, 8, "+10% damage, and +20% for every teammate within 25 m.", {"m": {"pals": 0.2, "dmul": 1.1, "n_on": 1}})
	_add("wildcard", "Wild Card", M, 1, 6, "+4 damage, and one common modifier drawn by chance with every cast.", {"m": {"dmg": 4.0}, "wild": true})
	_add("vamp", "Vampire Hours", M, 1, 12, "+15% damage. Heals you for 3% of the damage dealt, and for 9% at night. Up to 10% of your max HP a second, or 20% with melee hits.", {"m": {"steal": 0.03, "dmul": 1.15, "night": 2.0, "n_on": 1}})
	_add("overpaid", "Overtime Pay", M, 2, 12, "+4% damage for every second a fight goes on, up to +120%. Five quiet seconds end it.", {"m": {"otp": 0.04, "n_on": 1}})
	_add("encore", "Encore", M, 2, 20, "A kill plays the whole cast again, from where the monster fell, at the next one. Copies do not ask for another.", {"m": {"encore": 1, "dmg": 6.0, "n_on": 1}})
	_add("super", "This Isn't My Final Form", M, 3, 22, "+10% damage with every cast of it, up to +150%, until something hits you. You will notice when it is ready.", {"m": {"super": 0.1, "n_on": 1}})
	_add("interest", "Compound Interest", M, 3, 16, "+6 damage, and 0.05 more for every monster it finishes off, for the whole run.", {"m": {"dmg": 6.0, "interest": 1, "n_on": 1}})
	_add("plot", "Plot Armour", M, 3, 24, "+110% damage. No armour, shell or cover makes it any smaller.", {"m": {"dmul": 2.1, "plot": 1, "n_on": 1}, "uses": 25})
	_add("finale", "Season Finale", M, 4, 60, "Ten times the damage. Then a very long break.", {"m": {"dmul": 10.0}, "uses": 4, "rt": 3.5})

	# ---------------------------------------------------------------- multicasts
	var X := T.MULTI
	_add("x2", "Double Cast", X, 0, 0, "Casts 2 groups at once. A modifier in the first one reaches the second as well.", {"draw": 2})
	_add("x3", "Triple Cast", X, 1, 2, "Casts 3 groups at once.", {"draw": 3})
	_add("x4", "Quad Cast", X, 2, 5, "Casts 4 groups at once.", {"draw": 4})
	_add("x8", "Group Project", X, 3, 16, "Casts 8 groups at once. One of them does the work.", {"draw": 8})
	_add("s2", "Double Scatter", X, 0, 0, "Casts 2 groups with +10 spread.", {"draw": 2, "m": {"spread": 10.0}})
	_add("s3", "Triple Scatter", X, 0, 1, "Casts 3 groups with +20 spread.", {"draw": 3, "m": {"spread": 20.0}})
	_add("fork", "Fork", X, 0, 1, "Casts 2 groups in a V.", {"draw": 2, "form": [-12.0, 12.0]})
	_add("trident", "Trident", X, 1, 3, "Casts 3 groups in a fan.", {"draw": 3, "form": [-18.0, 0.0, 18.0]})
	_add("back", "Watch Your Six", X, 0, 0, "Casts 2 groups: one ahead, one behind.", {"draw": 2, "form": [0.0, 180.0]})
	_add("penta", "Pentagram", X, 2, 5, "Casts 5 groups in every direction.", {"draw": 5, "form": [0.0, 72.0, 144.0, 216.0, 288.0]})
	_add("myriad", "Everyone, Now", X, 3, 14, "Casts everything left in the row at once.", {"draw": -1, "cd": 0.1})

	_add("buddy", "Buddy System", X, 0, 1, "Casts 2 groups that circle each other.", {"draw": 2, "m": {"waltz": 1}})
	_add("row3", "Domino Row", X, 0, 1, "Casts 3 groups, one right after the other.", {"draw": 3, "m": {"late": 0.1}})
	_add("text5", "Wall of Text", X, 1, 6, "Casts 5 groups side by side.", {"draw": 5, "m": {"abreast": 1.0}})
	_add("halo6", "Round Table", X, 1, 8, "Casts 6 groups in a ring around you that closes in on the point you aim at.", {"draw": 6, "m": {"halo": 1}})

	# ---------------------------------------------------------------- logic
	var L := T.META
	_add("dup2", "Copy-Paste", L, 2, 14, "Plays the next module twice, for the mana and time of one. A shot does 160% damage in all, a modifier counts in full each time. Several in a row add up. Repeats triggers and copiers too.", {"dup": 2, "gain": 0.6})
	_add("dup3", "Reply All", L, 2, 24, "Plays the next module 3 times, for the mana and time of one. A shot does 220% damage in all, a modifier counts in full each time. Several in a row add up. Repeats triggers and copiers too.", {"dup": 3, "gain": 1.2})
	_add("div4", "Mailing List", L, 3, 38, "Plays the next module 4 times, for the mana and time of one. A shot does 280% damage in all, a modifier counts in full each time. Several in a row add up. Repeats triggers and copiers too.", {"dup": 4, "gain": 1.8})
	_add("div10", "Gone Viral", L, 4, 100, "Plays the next module 10 times, for the mana and time of one. A shot does 500% damage in all, a modifier counts in full each time. Several in a row add up. Repeats triggers and copiers too.", {"dup": 10, "gain": 4.0, "uses": 5})
	_add("add_t", "Add Trigger", L, 2, 7, "The next shot casts the group after it at everything it hits, or where it runs out. Of several at once only the first does. One with a trigger of its own goes by this one instead and carries one group more. That group adds no cast delay.", {"trig": TRIG_HIT})
	_add("add_tm", "Add Timer", L, 2, 8, "The next shot casts the group after it in 0.35 s. Of several at once only the first does. One with a trigger of its own goes by this one instead and carries one group more. That group adds no cast delay.", {"trig": TRIG_TIMER})
	_add("add_d", "Last Words", L, 2, 8, "The next shot casts the group after it when it is gone. Of several at once only the first does. One with a trigger of its own goes by this one instead and carries one group more. That group adds no cast delay.", {"trig": TRIG_DEATH})
	_add("add_drip", "Breadcrumbs", L, 3, 24, "The next shot casts the group after it again and again while it flies: every 0.2 s, up to 10 times, at 35% damage. Of several at once only the first does. One with a trigger of its own goes by this one instead and carries one group more. That group adds no cast delay.", {"trig": TRIG_DRIP})
	_add("alpha", "First Impression", L, 2, 14, "Copies the first module in this power. Copies logic too, but not what that logic copies.", {"copy": "first"})
	_add("gamma", "Last Laugh", L, 2, 14, "Copies the last module in this power. Copies logic too, but not what that logic copies.", {"copy": "last"})
	_add("tau", "Sneak Preview", L, 3, 30, "Copies the next two modules, which still play afterwards. Copies logic too, but not what that logic copies.", {"copy": "next2", "cd": 0.1})
	_add("zeta", "Neighbour's Wi-Fi", L, 1, 8, "Copies a random module from your other power. Copies logic too, but not what that logic copies.", {"copy": "other"})
	_add("mu", "The Works", L, 3, 40, "Copies every modifier in this power onto the next group.", {"copy": "mods", "cd": 0.15})
	_add("phi", "Class Reunion", L, 3, 42, "Copies every shot in this power, all at once.", {"copy": "shots", "cd": 0.15})
	_add("sigma", "Block Party", L, 2, 34, "Copies every static in this power, then casts the next group.", {"copy": "still", "cd": 0.15})
	_add("omega", "Everything Everywhere", L, 4, 95, "Copies every module in this power, all at once. Copies logic too, but not what that logic copies.", {"copy": "all", "cd": 0.4})
	_add("echo", "Echo", L, 3, 45, "Repeats everything this cast has played so far, then casts the next group. Copies logic too, but not what that logic copies.", {"copy": "hand", "rt": 0.25})
	_add("rand", "Random Pick", L, 1, 10, "Copies a random module from this power. Copies logic too, but not what that logic copies.", {"copy": "rand"})
	_add("rand3", "Same Again", L, 2, 22, "Copies one random module from this power 3 times. Copies logic too, but not what that logic copies.", {"copy": "rand_same"})
	_add("randx", "Lucky Dip", L, 2, 18, "Copies 3 random modules from this power. Copies logic too, but not what that logic copies.", {"copy": "rand_mix"})
	_add("refresh", "Refresh", L, 3, 20, "Puts every module back and starts the row over, without the recharge. What stands behind it only plays when something copies it. Works once per cast.", {"refresh": true})
	_add("if_low", "If: Low HP", L, 1, 0, "The next group only fires below 50% HP.", {"cond": "low"})
	_add("if_air", "If: Airborne", L, 1, 0, "The next group only fires while you are in the air.", {"cond": "air"})
	_add("if_mob", "If: Surrounded", L, 1, 0, "The next group only fires with 3 or more monsters within 18 m.", {"cond": "mob"})
	_add("if_alt", "If: Every Other", L, 1, 0, "The next group only fires every second time its turn comes.", {"cond": "alt"})
	_add("if_shots", "If: Crowded Sky", L, 1, 0, "The next group only fires with 12 or more of your shots in the air.", {"cond": "swarm"})
	_add("if_calm", "If: Dramatic Pause", L, 1, 0, "The next group only fires when you have not cast anything for 2 s.", {"cond": "calm"})
	_add("if_boss", "If: Boss", L, 1, 0, "The next group only fires with a boss within 80 m.", {"cond": "boss"})
	_add("if_combo", "Combo Meter", L, 2, 0, "The next group waits until you have landed ten hits. Then it does 150% more damage, and you start counting again.", {"cond": "combo", "m": {"dmul": 2.5}})
	_add("if_else", "Otherwise", L, 1, 0, "What follows only plays when the condition before it failed.", {"gate": "else"})
	_add("if_end", "End If", L, 1, 0, "Ends a condition, so it can rule over several modules instead of one.", {"gate": "end"})

	# ---------------------------------------------------------------- boss signatures: never rolled, only taken
	_add("heartwood", "Heartwood", M, 5, 18, "Impacts send thorns marching through the ground.", {"sig": true, "m": {"fl": F_ROOT, "dmg": 6.0}, "cd": 0.05})
	_add("sixteen", "Sixteen Degrees", M, 5, 16, "Adds ice. A direct hit on anything chilled bursts it into icicles.", {"sig": true, "m": {"fl": F_SHATTER, "el": ICE, "dmg": 5.0}})
	_add("rushhour", "Rush Hour", P, 5, 70, "Five cars, one lane, no brakes.", {"sig": true, "d": 26.0, "s": 24.0, "l": 3.2, "r": 1.2, "g": 1.4, "p": 99, "b": 99, "n": 5, "stag": 0.16, "x": 3.6, "xd": 26.0, "v": "car", "c": Color("ffdf5c"), "kind": "roll", "k": 18.0, "rt": 0.5})
	_add("halflife", "Half-Life", M, 5, 30, "Every blast repeats three more times, each half as strong.", {"sig": true, "m": {"fl": F_REACT, "el": TOX, "expl": 3.2, "xdmg": 22.0}, "cd": 0.12})
	_add("dnd", "Do Not Disturb", Z, 5, 45, "A shell that sends hostile shots back to whoever fired them.", {"sig": true, "s": 0.0, "l": 2.6, "r": 3.8, "kind": "shield", "mirror": true, "c": Color("ffe27a"), "rt": 0.2})
	_add("bylaw", "Lawn Enforcement", Z, 5, 40, "Plants a gnome that casts the next group at whoever comes near, up to four times in four seconds, at half damage. That group adds no cast delay.", {"sig": true, "s": 0.0, "l": 4.4, "r": 24.0, "p": 99, "kind": "sentry", "tk": 3, "tn": 1, "v": "gnome", "c": Color("ff4d4d"), "rt": 0.25})
	_add("interview", "Exit Interview", P, 5, 42, "A scythe that comes back. Ends anything below a third of its health, and cuts bosses deeper the weaker they are.", {"sig": true, "d": 40.0, "s": 44.0, "l": 1.5, "r": 1.0, "p": 99, "fl": F_BOOMER | F_REAP, "v": "scythe", "c": Color("a58bff"), "cd": 0.2, "k": 5.0, "cr": 0.1})
	_add("breath", "Deep Breath", Z, 5, 60, "Breathe in: everything nearby is pulled close. Breathe out: it all goes off at once.", {"sig": true, "d": 3.0, "s": 0.0, "l": 1.7, "r": 13.0, "x": 9.0, "xd": 130.0, "k": 16.0, "kind": "well", "v": "lotus", "c": Color("ff9ec4"), "rt": 0.35, "share": 0.35})
	_add("yesterday", "Due Yesterday", P, 5, 95, "Three meteors that are already late. They drag fire behind them.", {"sig": true, "d": 40.0, "s": 60.0, "l": 3.0, "r": 1.1, "e": FIRE, "x": 6.0, "xd": 85.0, "n": 3, "sp": 16.0, "tr": FIRE, "v": "bigorb", "c": Color("ff6a1f"), "kind": "meteor", "rt": 0.6, "k": 12.0})
	_add("overflow", "Stack Overflow", M, 5, 34, "Every hit copies the shot at two more enemies. The copies copy too, until something gives.", {"sig": true, "m": {"fl": F_COPY, "dmg": 3.0}, "cd": 0.08})
	_add("crosspromo", "Cross-Promotion", L, 5, 65, "Plays every shot and modifier from your other power inside this one.", {"sig": true, "cross": true, "cd": 0.25})
	_add("fineprint", "Fine Print", M, 5, 26, "Whatever it hits has signed something. Three seconds later it is charged another 40% of all the damage you did to it in that time.", {"sig": true, "m": {"fl": F_PRINT, "dmg": 4.0}, "cd": 0.05})
	_add("legacycode", "Legacy Code", P, 5, 50, "Runs your last two casts again, at 70% damage and with no extra mana. Nobody knows how it works, so nobody touches it.", {"sig": true, "s": 0.0, "kind": "again", "v": "none", "c": Color("7dff9a"), "rt": 0.7})
	_add("decoy", "Deepfake", Z, 5, 45, "A copy of you, for 7 s. Monsters and bosses go for it instead, and it repeats your shots at half damage. Takes a moment to render the next one.", {"sig": true, "s": 0.0, "l": 0.0, "kind": "decoy", "v": "none", "c": Color("ff3df2"), "rt": 0.35})
	# ---------------------------------------------------------------- passives
	var S := T.PASSIVE
	_add("p_shoes", "Limited Sneakers", S, 0, 0, "+15% movement speed while equipped.", {"pas": {"speed": 0.15}})
	_add("p_jump", "Trampoline Soles", S, 1, 0, "+1 jump while equipped.", {"pas": {"jumps": 1}})
	_add("p_batt", "Power Bank", S, 1, 0, "+35% mana regen on both powers.", {"pas": {"regen": 0.35}})
	_add("p_hard", "Hard Hat", S, 1, 0, "-15% damage taken.", {"pas": {"armor": 0.15}})
	_add("p_heal", "Chicken Soup", S, 1, 0, "Regenerate 2.5 HP per second.", {"pas": {"hps": 2.5}})
	_add("p_gold", "Side Hustle", S, 1, 0, "+30% coins.", {"pas": {"gold": 0.3}})
	_add("p_layer", "Layered Clothing", S, 1, 0, "35% less damage from fire, ice, shock and toxic.", {"pas": {"eres": 0.35}})
	_add("p_melee", "Gym Membership", S, 1, 0, "+35% melee damage.", {"pas": {"melee": 0.35}})
	_add("p_guard", "Mouthguard", S, 2, 0, "Every melee hit cuts the damage you take by 30% for 2 s.", {"pas": {"guard": 0.3}})
	_add("p_glow", "Glow Stick", S, 1, 0, "You light up the dark around you, much further than usual.", {"pas": {"glow": 1.0}})
	_add("p_fins", "Office Flippers", S, 1, 0, "Swim 60% faster.", {"pas": {"fins": 0.6}})
	_add("p_dash", "Espresso", S, 2, 0, "Dash recharges 40% faster.", {"pas": {"dash": 0.4}})
	_add("p_loop", "Revolving Door", S, 2, 0, "The row goes round: a module that wants more than is left to its right goes on from the start, once per cast. The recharge follows right after.", {"pas": {"loop": 1.0}})
	_add("p_tray", "Lunch Tray", S, 0, 0, "+15% mana regen on both powers.", {"pas": {"regen": 0.15}})
	_add("p_socks", "Lucky Socks", S, 0, 0, "+4% crit on everything.", {"pas": {"crit": 0.04}})
	_add("p_comfy", "Comfortable Shoes", S, 0, 0, "+6% movement speed. The recoil of your own shots is halved.", {"pas": {"speed": 0.06, "steady": 0.5}})
	_add("p_wrap", "Bubble Wrap", S, 0, 0, "The first hit you take after 8 quiet seconds only does half. Pop.", {"pas": {"wrap": 1.0}})
	_add("p_rock", "Pet Rock", S, 1, 0, "Circles around you and catches one hit for you every 14 s. Very loyal. Is a rock.", {"pas": {"rock": 1.0}})
	_add("p_theme", "Theme Music", S, 2, 0, "+20% damage while a boss is after you. It is your music now.", {"pas": {"theme": 0.2}})
	_add("p_crit", "Horoscope", S, 2, 0, "+10% crit on everything. The stars insist.", {"pas": {"crit": 0.1}})

	# Append only. Earlier module numbers also travel over the network.
	_add("divineblade", "Divine Spear", P, 2, 24, "An 80 m instant sword thrust. Zabuza's weapon among the Seven Ninja Swordsmen.", _x(MEL, {"d": 96.0, "reach": 80.0, "cone": 0.0, "stays": true, "cd": 0.26, "k": 2.0, "c": Color("97eaff")}))
	_add("reclaim", "Workers' Comp", M, 0, 4, "Recover 35% of recent wounds with close melee hits for 2.5 s. Up to 2.5% max HP per half second.", {"m": {"reclaim": 1}})
	_add("broomswing", "Clean Sweep", M, 0, 4, "Swings gain 50 degrees on each side, spins and slams gain a 1.5 m rim. Added area deals 60% damage.", {"m": {"broomswing": 1}})
	_add("decline", "Refused Delivery", M, 1, 8, "Melee guards for 0.4 s every 2.2 s. Block 55% of one frontal hit and its push. Next melee hit within 2 s gains 50%.", {"m": {"decline": 1}})
	_add("cosign", "Countersign", M, 1, 8, "Melee marks one foe for 3 s. Hit it with the other hand in melee for a 40% elemental shockwave. Once per 0.6 s.", {"m": {"cosign": 1}})
	_add("annual", "Year-End Bonus", M, 2, 14, "Rest this hand 1.6 s for +160% on the first direct melee hit. One charge across both hands. No limited-use weapons.", {"m": {"annual": 1}})
	_add("roundtrip", "Round Trip Pass", M, 2, 14, "Tap to blink to a visible foe within 12 m and swing. Tap again in 1.2 s to cut for 35% and return. Recharges in 2.4 s.", {"m": {"roundtrip": 1}})
	_add("critsip", "Instant Crit Rebate", M, 1, 8, "Each direct melee critical hit heals for 3% of damage dealt. Shares the life steal limit.", {"m": {"critsip": 1}})
	_add("strike3", "Three Strikes", M, 1, 6, "On the same enemy, every third consecutive melee attack is a guaranteed critical. One count per cast.", {"m": {"strike3": 1}})
	_add("shrine", "Malevolent Kitchen", M, 2, 12, "Ten melee strikes in the normal interval, each at 10% damage. No extra mana, movement or trigger casts.", {"m": {"shrine": 1}})

static func _x(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := a.duplicate()
	d.merge(b, true)
	return d

# -------------------------------------------------------------------- potentials
## A type is a kind and a grade ("Patient Talent"). Its base attributes are fixed; every drop then
## rolls its own offsets around them, so two of the same type are rarely the same. room: its share of the slots of its grade, see SLOTS.
const POT_KINDS := [
	{"n": "Rapid", "d": "Hardly any cast delay. Shots spray, and the pool is small.", "delay": 0.3, "rech": 1.0, "mana": 0.75, "regen": 1.2, "room": 0.85, "spread": 6.0, "speed": 1.1},
	{"n": "Patient", "d": "Slow to act, with plenty of mana for heavy modules.", "delay": 1.9, "rech": 1.2, "mana": 2.0, "regen": 1.3, "room": 1.15, "spread": -3.0, "speed": 0.85},
	{"n": "Deep", "d": "An enormous pool of mana that takes ages to refill.", "delay": 1.0, "rech": 1.0, "mana": 3.4, "regen": 0.45, "room": 1.1, "spread": 0.0},
	{"n": "Restless", "d": "Barely recharges. A tiny pool that refills in no time.", "delay": 0.8, "rech": 0.2, "mana": 0.55, "regen": 2.2, "room": 0.85, "spread": 2.0},
	{"n": "Vast", "d": "Room for far more modules, at the price of a long recharge.", "delay": 1.2, "rech": 2.2, "mana": 1.4, "regen": 1.4, "room": 1.5, "spread": 1.0},
	{"n": "Precise", "d": "Fast shots in a tight line.", "delay": 1.05, "rech": 0.95, "mana": 1.0, "regen": 1.15, "room": 1.0, "spread": -12.0, "speed": 1.6},
	{"n": "Balanced", "d": "A little better than average at everything.", "delay": 0.9, "rech": 0.9, "mana": 1.1, "regen": 1.25, "room": 1.1, "spread": 0.0},
	{"n": "Chaotic", "d": "Every number is a gamble, and some of them are wild.", "q": 1.05, "delay": 0.95, "rech": 0.95, "mana": 1.05, "regen": 1.05, "room": 1.0, "spread": 0.0},
	{"n": "Crowded", "d": "Casts several modules at once, then takes its time.", "casts": [2, 2, 3, 3, 4], "delay": 1.1, "rech": 1.15, "mana": 1.4, "regen": 1.35, "room": 1.1, "spread": 3.0},
	{"n": "Gifted", "d": "Always casts a module of its own, free of mana and without a slot.", "delay": 1.0, "rech": 1.0, "mana": 0.95, "regen": 1.05, "room": 0.9, "spread": 0.0},
]
const CHAOTIC := 7
const CROWDED := 8
const GIFTED := 9
const LONGER := 0.5            # more cast delay for every module more per cast
## Slots in the middle of each grade, before the type has its say. With what a drop strays that is 6 to 10 for an uncommon one, 9 to 15, 12 to 20, and 15 to 25 for a legendary one.
## Nothing common drops any more: that grade is for the starters, which have slots of their own, and for what older worlds still have in the bag.
const SLOTS := [4, 8, 12, 16, 20]
## How far a drop strays from its type: the lowest and the highest share of it, and for spread what is taken off and added.
const POT_ROLL := {"delay": [0.7, 1.3], "rech": [0.7, 1.3], "mana": [0.75, 1.25], "regen": [0.75, 1.25], "speed": [0.85, 1.15], "cap": [0.75, 1.25], "spread": [-3.0, 3.0]}
const POT_WILD := {"delay": [0.3, 1.6], "rech": [0.2, 1.8], "mana": [0.4, 2.2], "regen": [0.4, 2.0], "speed": [0.5, 2.0], "cap": [0.5, 1.6], "spread": [-12.0, 10.0]}      # a Chaotic one
const POT_FIRST := {"delay": [0.8, 1.2], "rech": [0.8, 1.2], "mana": [0.85, 1.15], "regen": [0.85, 1.15], "speed": [1.0, 1.0], "cap": [1.0, 1.0], "spread": [-2.0, 2.0]}      # the ones you may wake up with
## What a potential can be born with: a few mild modifiers, the same for every rarity. No shots, nothing that makes a build much stronger by itself, and
## nothing that saves time or gives mana, for it would do so for free, for ever.
const POT_ALWAYS := ["m_fire", "m_ice", "m_zap", "m_tox", "m_wet", "bounce", "home", "fast", "big", "kb", "crit", "accel", "spiral", "long"]
const POT_NOUN := ["Hunch", "Talent", "Calling", "Obsession", "Destiny"]
const AFFIX := [
	{"k": "fire", "t": "+30% fire damage"}, {"k": "ice", "t": "+30% ice damage"}, {"k": "zap", "t": "+30% shock damage"},
	{"k": "tox", "t": "+30% toxic damage"}, {"k": "crit", "t": "+12% crit chance"}, {"k": "size", "t": "+25% blast radius"},
	{"k": "speed", "t": "+30% projectile speed"}, {"k": "save", "t": "15% chance to refund mana"},
]

static func pot_base(kind: int, rar: int, shuffle := false, casts := 0) -> Dictionary:
	## The attributes every potential of this type starts from. One that shuffles is stronger for it, and one that casts more at once takes longer.
	var k: Dictionary = POT_KINDS[kind]; var q: float = (1.125 + rar * 0.42) * k.get("q", 1.0) * (1.3 if shuffle else 1.0); var own: int = k.casts[rar] if k.has("casts") else 1
	if casts == 0: casts = own
	return {"name": "%s %s" % [k.n, POT_NOUN[rar]], "rar": rar, "shuffle": shuffle, "casts": casts,
		"delay": snappedf(clampf(0.145 * k.delay / sqrt(q) * (1.0 + LONGER * (casts - 1)), 0.02, 2.0), 0.01), "rech": snappedf(clampf(0.34 * k.rech / sqrt(q), 0.05, 3.0), 0.01),
		"mana": int(snappedf(120.0 * k.mana * q, 5.0)), "regen": roundi(40.0 * k.regen * q * (1.0 + 0.08 * rar)),
		"cap": roundi(SLOTS[rar] * k.room) + (2 if shuffle else 0), "spread": k.spread + 1.0, "speed": k.get("speed", 1.0), "always": "", "affix": {}, "v": 2}

static func pot_range(b: Dictionary, a: String) -> Array:
	## Lowest and highest value a drop of this type can have.
	var r: Array = (POT_WILD if str(b.name).begins_with("Chaotic ") else (POT_ROLL if str(b.name).get_slice(" ", 1) in POT_NOUN else POT_FIRST))[a]
	if a == "spread": return [b.spread + r[0], b.spread + r[1]]
	var lo: float = b[a] * r[0]; var hi: float = b[a] * r[1]
	return [roundi(lo), roundi(hi)] if b[a] is int else [maxf(snappedf(lo, 0.01), 0.01), snappedf(hi, 0.01)]

static func pot_odds(kind: int, rar: int) -> Dictionary:
	## How often a drop shuffles, casts more at once than its type, always casts something, has a bonus, and has shots at about half or twice the speed.
	return {"shuffle": 1.0 if kind == CHAOTIC else 0.36 - rar * 0.05, "casts": 0.35 if kind == CROWDED else 0.18 + rar * 0.05, "always": 1.0 if kind == GIFTED else 0.04, "affix": 0.2 + rar * 0.18, "speed": 0.1}

static func roll_type(rng: RandomNumberGenerator, kind: int, rar: int) -> Dictionary:
	var odds := pot_odds(kind, rar); var shuffle: bool = rng.randf() < odds.shuffle; var casts := pot_base(kind, rar).casts as int
	if rng.randf() < odds.casts: casts += 1 if kind == CROWDED else [1, 1, 1, 1, 1, 1, 2, 2, 2, 3][rng.randi() % 10]
	var p := pot_base(kind, rar, shuffle, casts)
	for a in ["delay", "rech", "mana", "regen", "cap", "spread", "speed"]: _stray(rng, p, a)
	if rng.randf() < odds.speed: p.speed = snappedf(rng.randf_range(0.45, 0.6) if rng.randf() < 0.5 else rng.randf_range(1.7, 2.2), 0.05)
	if rng.randf() < odds.always: p.always = roll_always(rng)
	if kind == GIFTED and rar >= 3:
		var two: String = p.always; while two == p.always: two = roll_always(rng)
		p["also"] = [two]
	if rng.randf() < odds.affix: p.affix = AFFIX[rng.randi() % AFFIX.size()]
	return p
static func roll_always(rng: RandomNumberGenerator) -> String: return POT_ALWAYS[rng.randi() % POT_ALWAYS.size()]

static func roll_potential(rng: RandomNumberGenerator, tier: float) -> Dictionary:
	var rar := pick_weighted(rng, [0.0, 0.6, 0.22 + tier * 0.08, 0.05 + tier * 0.06, 0.005 + tier * 0.025])
	return roll_type(rng, rng.randi() % POT_KINDS.size(), rar)

const CHARGE := 0.25            # of its first mana and regeneration, for every time it was made stronger
static func charge(p: Dictionary) -> void:
	## A boss made this potential stronger. It keeps its slots and its nature.
	var n: int = p.get("up", 0); var k := (1.0 + CHARGE * (n + 1)) / (1.0 + CHARGE * n); var q := (1.0 + 0.08 * n) / (1.0 + 0.08 * (n + 1))
	p.mana = ceili(p.mana * k); p.regen = ceili(p.regen * k); p.delay = maxf(p.delay * q, 0.01); p.rech = maxf(p.rech * q, 0.02); p["up"] = n + 1

## Other ways for a potential to grow, all of them things some potentials are born with. They change how a row plays, not how hard it hits.
##    slot  one more slot            cast  one more module with every cast
##    always:<id>  one more module that comes free with every cast            affix:<key>  one more bonus
static func learn(p: Dictionary, what: String) -> void:
	var a := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"slot": p.cap += 1
		"cast": p.casts += 1
		"always":
			if p.always == "": p.always = a
			else: p["also"] = p.get("also", []) + [a]
		"affix":
			if p.affix.is_empty(): p.affix = AFFIX.filter(func(q): return q.k == a)[0].duplicate()
			else: p.affix = p.affix.duplicate(); p.affix["more"] = p.affix.get("more", []) + [a]
		_: charge(p); return
	p["knows"] = p.get("knows", 0) + 1
static func can_learn(what: String) -> bool:
	var a := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"slot", "cast", "mana": return true
		"always": return db.has(a) and not db[a].get("hidden", false) and (db[a].type == T.MOD or is_shot(db[a]))
		"affix": return AFFIX.any(func(q): return q.k == a)
	return false
static func gifts(p: Dictionary) -> Array: return ([] if p.always == "" else [p.always]) + p.get("also", [])      # what comes free with every cast
static func bonus(af: Dictionary, k: String) -> int: return 0 if af.is_empty() else int(af.get("k", "") == k) + af.get("more", []).count(k)      # how many of these a potential has
static func bonuses(af: Dictionary) -> Array:
	## All of them in words: [text, how many].
	return AFFIX.filter(func(q): return bonus(af, q.k) > 0).map(func(q): return [q.t, bonus(af, q.k)])
static func hot(af: Dictionary, el: int) -> float:
	## What its elemental bonuses do to damage of these elements. They add up.
	if af.is_empty(): return 1.0
	return 1.0 + 0.3 * (int(el & 1 != 0) * bonus(af, "fire") + int(el & 2 != 0) * bonus(af, "ice") + int(el & 4 != 0) * bonus(af, "zap") + int(el & 8 != 0) * bonus(af, "tox"))

static func tally(ids: Array) -> Array:
	## The same things put together: [id, how many], in the order they came.
	var n := {}; for k in ids: n[k] = n.get(k, 0) + 1
	return n.keys().map(func(k): return [k, n[k]])

static func pot_type(p: Dictionary) -> Dictionary:
	## The base attributes behind a potential, read from its name.
	if starter_of(p) >= 0: return starter_potential(starter_of(p))
	for k in POT_KINDS.size(): if p.name == "%s %s" % [POT_KINDS[k].n, POT_NOUN[p.rar]]: return pot_base(k, p.rar)
	return {}

static func roll_starter(rng: RandomNumberGenerator, which: int) -> Dictionary:
	## The potential somebody wakes up with: as far from its base as a drop from its type, but always with the same slots.
	var p := starter_potential(which)
	for a in ["delay", "rech", "mana", "regen", "spread"]: _stray(rng, p, a)
	return p

static func _stray(rng: RandomNumberGenerator, p: Dictionary, a: String) -> void:
	var r := pot_range(p, a)
	if a == "spread": p[a] = snappedf(rng.randf_range(r[0], r[1]), 0.5)
	elif a == "speed": p[a] = clampf(snappedf(rng.randf_range(r[0], r[1]), 0.05), r[0], r[1])
	elif p[a] is int: p[a] = rng.randi_range(r[0], r[1])
	else: p[a] = clampf(snappedf(rng.randf_range(r[0], r[1]), 0.01), r[0], r[1])

## What a new game can begin with: two of these, see Power.starters. From the quickest to the slowest, and about equally good at what they do. d: what each is like.
const STARTERS := [
	{"name": "Latent Spark", "d": "Quick, with room for a few ideas.", "casts": 1, "delay": 0.08, "rech": 0.22, "mana": 110, "regen": 42, "cap": 5, "spread": 1.0, "speed": 1.0},
	{"name": "One-Track Mind", "d": "Straight ahead. Its shots are fast and never stray far.", "casts": 1, "delay": 0.15, "rech": 0.28, "mana": 80, "regen": 38, "cap": 4, "spread": -8.0, "speed": 1.5},
	{"name": "Mixed Feelings", "d": "Cannot decide, so it casts two modules at once.", "casts": 2, "delay": 0.28, "rech": 0.5, "mana": 130, "regen": 36, "cap": 4, "spread": 3.0, "speed": 1.0},
	{"name": "Bad Temper", "d": "Takes its time. Best with something that hurts.", "casts": 1, "delay": 0.18, "rech": 0.45, "mana": 90, "regen": 26, "cap": 3, "spread": 0.0, "speed": 1.0},
]
const LATENT := 0
const TEMPER := 3
static func starter_potential(which: int) -> Dictionary:
	## The base of a starter.
	var p := {"rar": 0, "shuffle": false, "always": "", "affix": {}, "v": 2}.merged(STARTERS[which]); p.erase("d"); return p
static func starter_of(p: Dictionary) -> int: return STARTERS.find_custom(func(s): return s.name == p.get("name", ""))      # which of them this is, or -1
