class_name Weather
extends Node3D
## What the sky is up to, country by country. Every biome turns through its own weather: a few kinds that can
## happen almost anywhere, and one that only happens there. All of it counts for players and monsters alike.
##
## The host picks and everybody counts down along with it, so a new host can take over in the middle of a storm.
## K holds everything there is to know about a kind; the fights, the sky, the map and the museum all read it from here.

static var I: Weather

## el: damage of that element is multiplied, whoever deals it.   ev: [what falls or blows, seconds between, spread]
## wind, grav, rate (time for casting), speed, mana, spread, gold, elite: what they say.   see: how far monsters notice you
## as: the element the Weather Report module takes on.   v: what it looks like
const K := {
	"clear": {"n": "Clear Skies", "d": "Nothing falls, nothing blows. Enjoy it while it lasts.", "c": Color("ffd23f")},
	"rain": {"n": "Rain", "s": "Soaked, fire -30%", "d": "Everybody in the open is soaked. Shock hits soaked monsters harder, ice freezes them faster, and fire is weak and goes out.", "c": Color("4aa8ff"), "el": {1: 0.7}, "wet": true, "as": 16, "v": {"rain": 0.8, "far": 520.0, "top": Color("58657a"), "hor": Color("8b98a8"), "t": 0.6}},
	"storm": {"n": "Thunderstorm", "s": "Shock +50%, lightning", "d": "Shock deals 50% more damage, yours and theirs. Lightning strikes where the ground crackles, and everybody is soaked.", "c": Color("b7a0ff"), "el": {4: 1.5, 1: 0.7}, "wet": true, "as": 4, "ev": ["bolt", 2.1, 0.9], "v": {"rain": 1.0, "far": 380.0, "top": Color("2b2f4a"), "hor": Color("5a6078"), "t": 0.82, "wind": 0.35}},
	"fog": {"n": "Thick Fog", "s": "Nobody sees far", "d": "You can't see far, and neither can they. Monsters notice you at less than half the distance.", "c": Color("c9d6e4"), "see": 0.4, "as": 16, "v": {"far": 74.0, "near": 5.0, "top": Color("b6c2cf"), "hor": Color("c5d0da"), "t": 0.85}},
	"gale": {"n": "Gale", "s": "Wind bends shots", "d": "The wind bends every shot and carries whoever jumps. Running with it is faster, against it slower.", "c": Color("8fe0c8"), "wind": 1.0, "as": 2, "v": {"wind": 1.0, "far": 640.0, "top": Color("6f8fae"), "hor": Color("c8d6d8"), "t": 0.4, "cover": 0.7}},
	"heat": {"n": "Heat Wave", "s": "Fire +40%, ice -30%", "d": "Fire deals 40% more damage and burns twice as long. Ice is weak, and nothing stays wet.", "c": Color("ff8a3d"), "el": {1: 1.4, 2: 0.7}, "burn": 0.5, "dry": true, "as": 1, "v": {"far": 420.0, "top": Color("e0904a"), "hor": Color("ffcf8a"), "t": 0.6, "sun": 1.22, "cover": 0.2}},
	"stars": {"n": "Star Shower", "s": "Falling stars hurt", "d": "Stars fall out of the sky. They hurt whoever is underneath, and leave coins.", "c": Color("ffe9a8"), "ev": ["star", 2.6, 1.0], "as": 4, "v": {"far": 700.0, "top": Color("0d1240"), "hor": Color("3a3f86"), "t": 0.75, "sun": 0.55, "stars": 1.0, "cover": 0.25}},
	# one for every biome, in the order of Geo.B
	"rainbow": {"n": "Double Rainbow", "s": "Coins x2, slow healing", "d": "Monsters drop twice the coins, and you slowly heal. Nobody knows what it means.", "c": Color("ff8ac0"), "gold": 2.0, "heal": 0.015, "as": 15, "v": {"rain": 0.12, "far": 800.0, "top": Color("5fa8f0"), "hor": Color("ffe6f0"), "t": 0.4, "sun": 1.1, "bow": 1.0, "cover": 0.35}},
	"spores": {"n": "Pollen Season", "s": "Toxic +50%, poison clouds", "d": "Toxic deals 50% more damage. Puffballs burst into clouds that poison everybody inside.", "c": Color("a6e04a"), "el": {8: 1.5}, "ev": ["spore", 2.8, 1.0], "as": 8, "v": {"far": 240.0, "near": 20.0, "top": Color("8fae4a"), "hor": Color("d8e08a"), "t": 0.6}},
	"blizzard": {"n": "Blizzard", "s": "Ice +50%, keep moving", "d": "Ice deals 50% more damage. Stand still in the open and you freeze, so keep moving or find a fire or a roof.", "c": Color("bfeeff"), "el": {2: 1.5}, "wind": 0.6, "cold": true, "as": 2, "v": {"snow": 1.0, "wind": 0.9, "far": 120.0, "near": 8.0, "top": Color("a8bccf"), "hor": Color("dfeaf4"), "t": 0.85}},
	"devils": {"n": "Dust Devils", "s": "Whirlwinds throw you", "d": "Whirlwinds wander the desert and throw everybody they touch into the air. Good view up there.", "c": Color("e0b070"), "ev": ["devil", 4.5, 1.5], "as": 2, "v": {"wind": 0.6, "dust": 1.0, "far": 260.0, "near": 25.0, "top": Color("c89a5c"), "hor": Color("eec890"), "t": 0.7}},
	"acid": {"n": "Acid Rain", "s": "Damage taken +30% outside", "d": "Armour melts: everybody in the open takes 30% more damage from everything. A roof keeps you dry.", "c": Color("b8f03a"), "all": 1.3, "wet": true, "as": 8, "v": {"rain": 0.9, "drop": Color(0.72, 1.0, 0.25, 0.7), "far": 300.0, "top": Color("5a6a2a"), "hor": Color("a8b84a"), "t": 0.75}},
	"happy": {"n": "Happy Hour", "s": "Mana x2, shots spread", "d": "Your mana refills twice as fast. Nobody can shoot straight.", "c": Color("ff9ed8"), "mana": 1.0, "spread": 11.0, "as": 16, "v": {"bubbles": 1.0, "far": 700.0, "top": Color("ff7fb0"), "hor": Color("ffd08a"), "t": 0.6, "cover": 0.5}},
	"clock": {"n": "Overclocked", "s": "Casting +30%, all faster", "d": "The whole city runs hot: everybody moves faster and fires 30% faster.", "c": Color("3df2ff"), "rate": 1.3, "speed": 0.15, "as": 4, "v": {"data": 1.0, "far": 520.0, "top": Color("1a1a5e"), "hor": Color("c05ae0"), "t": 0.6, "cover": 0.3}},
	"blood": {"n": "Blood Moon", "s": "Hits heal, both ways", "d": "You heal 4% of the damage you deal, up to 10% of your max HP a second. A monster heals whenever it hurts you, the stronger ones more, so don't get hit. They come in greater numbers and carry more coins.", "c": Color("ff3b4e"), "bite": 0.04, "gold": 1.5, "elite": 2.0, "more": 3, "as": 1, "v": {"far": 260.0, "near": 25.0, "top": Color("2a0512"), "hor": Color("86182a"), "t": 0.9, "sun": 0.7, "suncol": Color("ff6a5a"), "moon": 1.0, "cover": 0.3, "motes": 1.0}},
	"float": {"n": "Letting Go", "s": "Low gravity", "d": "Gravity takes a break. Everybody jumps far higher, falls slowly, and lobbed shots fly on and on.", "c": Color("ffb8d8"), "grav": 0.4, "as": 15, "v": {"up": 1.0, "far": 640.0, "top": Color("a890e8"), "hor": Color("ffd6ea"), "t": 0.65}},
	"ash": {"n": "Eruption", "s": "Fire +40%, lava bombs", "d": "Fire deals 40% more damage. Lava bombs rain down and leave the ground burning.", "c": Color("ff5a24"), "el": {1: 1.4}, "ev": ["bomb", 2.4, 1.0], "as": 1, "v": {"ash": 1.0, "far": 220.0, "near": 18.0, "top": Color("2e1a1a"), "hor": Color("a8482a"), "t": 0.8, "sun": 0.7}},
	"packet": {"n": "Packet Loss", "s": "Shots vanish or double", "d": "Every shot may get lost on the way, or arrive twice. Yours and theirs.", "c": Color("3dd8f5"), "lossy": true, "as": 15, "v": {"glitch": 1.0, "far": 420.0, "top": Color("10204a"), "hor": Color("4a6ae0"), "t": 0.5, "cover": 0.4}},
	# the hidden places have two each: one that nature would do, and one that it would not
	"jet": {"n": "Jet Stream", "s": "Strong wind, low gravity", "d": "A river of wind runs through the islands and everybody weighs less. Jump with it and you cross any gap.", "c": Color("9fd8ff"), "wind": 1.5, "grav": 0.55, "as": 2, "v": {"wind": 1.0, "far": 640.0, "top": Color("5f9fe8"), "hor": Color("eaf6ff"), "t": 0.4, "cover": 0.55}},
	"backup": {"n": "Automatic Backup", "s": "Monsters may come back", "d": "Everything is saved. Half of the monsters that die are restored a moment later, and what they drop the second time is worth double.", "c": Color("7fa8ff"), "restore": 0.5, "as": 15, "v": {"data": 1.0, "glitch": 0.35, "far": 560.0, "top": Color("3d4fa8"), "hor": Color("c9d4ff"), "t": 0.55, "cover": 0.4}},
	"tremor": {"n": "Tremors", "s": "Falling rocks", "d": "The mountain turns over in its sleep. Rocks come down where the dust trickles, on you and on them.", "c": Color("d8a070"), "ev": ["rock", 2.0, 0.8], "as": 16, "v": {"ash": 0.5, "far": 200.0, "top": Color("000000"), "hor": Color("4a3626"), "t": 0.5}},
	"lights": {"n": "Somebody Found the Switch", "s": "Monsters see you from afar", "d": "Every lamp in the caves comes on at once. You see everything. Everything sees you, from much further away.", "c": Color("ffe9a0"), "see": 1.8, "lit": 1.0, "as": 4, "v": {"lit": 1.0, "far": 330.0, "top": Color("6a6050"), "hor": Color("8a7c64"), "t": 0.6}},
	"undertow": {"n": "Undertow", "s": "The current drags you", "d": "The water is going somewhere and takes you along. Swim with it, or hold on to something.", "c": Color("4ab0d8"), "wind": 1.0, "as": 16, "v": {"wind": 0.2, "dust": 0.0, "far": 120.0, "top": Color("0a3a5a"), "hor": Color("1f6a8a"), "t": 0.5}},
	"fizz": {"n": "Sparkling Water", "s": "Air everywhere, blasts +30%", "d": "Somebody opened the sea. There is air to breathe everywhere, mana refills faster, and explosions reach 30% further.", "c": Color("c8f8ff"), "air": true, "mana": 0.6, "blast": 1.3, "as": 1, "v": {"bubbles": 1.0, "lit": 0.6, "far": 170.0, "top": Color("5ad0e0"), "hor": Color("7fe0ea"), "t": 0.6}},
}
const SHARED := {"clear": 7.0, "rain": 2.0, "storm": 2.4, "fog": 1.4, "gale": 1.6, "heat": 1.6, "stars": 1.2}
const OWN := ["rainbow", "spores", "blizzard", "devils", "acid", "happy", "clock", "blood", "float", "ash", "packet", "jet", "tremor", "undertow"]
const ALSO := {Geo.B.CLOUD: "backup", Geo.B.CAVE: "lights", Geo.B.DEEP: "fizz"}      # the second one of a hidden place
static func home(id: String) -> int: return ALSO.find_key(id) if id in ALSO.values() else OWN.find(id)
const OWN_WEIGHT := 5.0
const COUNTER := {"rain": ["umbrella"], "storm": ["soles", "rod", "umbrella"], "heat": ["spf"], "stars": ["umbrella"], "spores": ["shots"], "blizzard": ["umbrella", "frost"], "acid": ["umbrella"], "ash": ["spf", "umbrella"], "devils": ["chute", "landing"], "float": ["chute"]}      # perks that turn it around
const SECS := [80.0, 150.0]
const NEVER := {Geo.B.PLAINS: ["stars"], Geo.B.FOREST: ["heat"], Geo.B.SNOW: ["rain", "heat"], Geo.B.DESERT: ["rain"], Geo.B.TOXIC: ["rain", "fog"], Geo.B.GRAVE: ["heat"], Geo.B.LAVA: ["rain", "fog", "heat"], Geo.B.VOID: ["heat"]}

var kind: Array = []            # by biome
var next: Array = []
var left: Array = []            # seconds
var ang: Array = []             # which way the wind blows
var here := "clear"             # around the local player
var ev_t := {}                  # host: player id -> seconds until something falls near them
var falling: Array = []         # on their way down: {t, dur, ev, pos, by}
var clouds: Array = []          # host: [pos, r, until, damage per second, element], for monsters. Players are hurt by the zone itself
var devils: Array = []          # {p, d, t, ph}
var devil_cd := 0.0
var told := {}                  # how often each kind has explained itself
var at_biome := -1; var said := ""; var said_at := -99.0
var clock := 0.0
var flash := 0.0
var rng := RandomNumberGenerator.new()
# what the sky eases toward
var look := {"rain": 0.0, "far": 860.0, "near": 60.0, "t": 0.0, "sun": 1.0, "cover": 0.46, "wind": 0.0, "stars": 0.0, "bow": 0.0, "moon": 0.0, "glitch": 0.0, "snow": 0.0, "dust": 0.0, "bubbles": 0.0, "data": 0.0, "up": 0.0, "ash": 0.0, "motes": 0.0, "lit": 0.0}
var top := Color.WHITE; var hor := Color.WHITE; var drop := Color(0.75, 0.87, 1.0, 0.6); var suncol := Color.WHITE; var sunk := 0.0
var inside := false             # a roof overhead. Sfx plays the rain and the wind

func _init() -> void:
	I = self; rng.randomize()
	for b in OWN.size(): kind.append("clear"); next.append("clear"); left.append(60.0); ang.append(b * 2.4)

func _ready() -> void:
	Net.on("weather", _on_weather); Net.on("wx", _on_event)
	Net.on("wxask", _on_ask)
	Net.on("bite", func(_f, a): var e = Enemies.I.by_id.get(a[0]); if Net.is_host and e and not e.dead: var had: float = e.hp; e.hp = minf(e.hp + clampf(a[1], 0.0, 200.0) * e.tough / maxf(e.dm, 1.0), e.maxhp); if e.hp - had >= 1.0: Net.cast_all("bitten", [a[0], e.hp - had]))
	Net.on("bitten", func(_f, a): var e = Enemies.I.by_id.get(a[0]); if e: Fx.shell(e.center(), e.rad * 1.6, K.blood.c, 0.25); e.shown = 4.0; Fx.number(e.center() + Vector3.UP * e.half, a[1], K.blood.c, true, Kit.plus(roundf(a[1]))))

# ------------------------------------------------------------------ asking about it
func at(p: Vector3) -> Dictionary: return K[kind[World.I.biome(p.x, p.z, p.y)]]
func name_at(p: Vector3) -> String: return kind[World.I.biome(p.x, p.z, p.y)]
func wind(p: Vector3) -> Vector3:
	var b := World.I.biome(p.x, p.z, p.y); var k: float = K[kind[b]].get("wind", 0.0)
	return Vector3(cos(ang[b]), 0, sin(ang[b])) * k if k > 0.0 else Vector3.ZERO
static func roof(p: Vector3) -> bool: return not Combat.I._ray(p, p + Vector3.UP * 30.0, 1).is_empty()

func boost(el: int, p: Vector3, dry := false) -> float:
	## What the weather does to damage of this element at this place.
	var k := at(p); var m := 1.0
	if k.has("el"):
		for b in k.el: if el & b and absf(k.el[b] - 1.0) > absf(m - 1.0): m = k.el[b]
	if k.has("all") and not dry and not roof(p + Vector3.UP): m *= k.all      # from the knees: the ground is no roof
	return m

static func odds(b: int) -> Dictionary:
	## Every kind that happens in a biome, and how likely.
	if ALSO.has(b): return {OWN[b]: OWN_WEIGHT, ALSO[b]: OWN_WEIGHT, "clear": 4.0}
	var o := {OWN[b]: OWN_WEIGHT}
	for k in SHARED: if not k in NEVER.get(b, []): o[k] = SHARED[k]
	return o

# ------------------------------------------------------------------ turning
func _pick(b: int, after: String) -> String:
	var o := odds(b); o.erase(after); if Asc.on(9): o.erase("clear")
	var sum := 0.0
	for k in o: sum += o[k]
	var r := rng.randf() * sum
	for k in o:
		r -= o[k]
		if r <= 0.0: return k
	return "clear"

func reset() -> void:
	## A new day everywhere. It always starts fine at home.
	falling.clear(); clouds.clear(); devils.clear(); ev_t.clear(); told.clear(); at_biome = -1
	for b in kind.size():
		kind[b] = "clear" if b == Geo.B.PLAINS and not Asc.on(9) or Game.practice else _pick(b, ""); next[b] = _pick(b, kind[b]); left[b] = 1e6 if Game.practice else 100.0 if b == Geo.B.PLAINS else rng.randf_range(30.0, 150.0); ang[b] = rng.randf() * TAU

func change(b: int, k: String, secs := 0.0) -> void:
	## Host only.
	Net.cast_all("weather", [b, k, secs if secs > 0.0 else rng.randf_range(SECS[0], SECS[1]), _pick(b, k), rng.randf() * TAU])

const CALLED := 45.0
func _on_ask(_f: int, a: Array) -> void:
	## Somebody calls for weather. If it is here already, it stays longer.
	if not Net.is_host or not K.has(a[1]) or a[0] < 0 or a[0] >= kind.size() or kind[a[0]] == a[1] and left[a[0]] > CALLED - 3.0: return
	if not Game.practice: change(a[0], a[1], CALLED); return
	var back: String = next[0] if left[0] <= CALLED else kind[0]      # in the practice room it covers everything, and then what you chose returns
	set_all(a[1]); left.fill(CALLED); next.fill(back)

func set_all(k: String) -> void:      # practice room and tests
	here = k      # the game stands still behind the pause menu
	for b in kind.size(): _on_weather(0, [b, k, 1e6, k, ang[b]])

func _on_weather(_f: int, a: Array) -> void:
	if not K.has(a[1]) or not K.has(a[3]): return
	var news: bool = kind[a[0]] != a[1]; kind[a[0]] = a[1]; left[a[0]] = a[2]; next[a[0]] = a[3]; ang[a[0]] = a[4]
	if news and Game.player and a[0] == at_biome: _tell(a[0])

func sync() -> Array: return [kind, next, left, ang]
func apply(a: Array) -> void:
	if a.size() < 4 or a[0].size() != kind.size() or not a[0].all(func(k): return K.has(k)): return
	if [1, 2, 3].any(func(i): return not a[i] is Array or a[i].size() != kind.size()) or not a[1].all(func(k): return K.has(k)): return
	if kind != a[0]: at_biome = -1      # news. The host repeats itself now and then, and that is none
	kind = a[0].duplicate(); next = a[1].duplicate(); left = a[2].duplicate(); ang = a[3].duplicate()

func _tell(b: int) -> void:
	var k: String = kind[b]; if k == said and clock - said_at < 6.0: return
	said = k; said_at = clock; var d: Dictionary = K[k]; var n: int = told.get(k, 0)
	if k == "clear" and n == 0 and told.is_empty(): return
	told[k] = n + 1; Game.toast(Loc.t(d.n), d.c, "w_" + k, Loc.t(d.d) if n < 2 and k != "clear" else "")
	if k in ["storm", "blood", "ash"]: Sfx.play("thunder", -8.0, 0.8)
	elif k != "clear": Sfx.play("chime", -18.0, 0.8)

func _physics_process(dt: float) -> void:
	if not Game.playing or Game.player == null: return
	clock += dt
	if not Game.practice:
		for b in kind.size():
			left[b] -= dt
			if left[b] <= 0.0 and Net.is_host: change(b, next[b])
	elif left[0] <= CALLED:
		for b in kind.size(): left[b] -= dt
		if left[0] <= 0.0: set_all(next[0])
	var p := Game.player; var bi := World.I.biome(p.global_position.x, p.global_position.z, p.global_position.y); here = kind[bi]
	if bi != at_biome: at_biome = bi; if here != "clear" and not Game.practice: _tell(bi)
	_fall(dt); _devils(dt)
	if not Net.is_host: return
	_make(dt)
	for i in range(clouds.size() - 1, -1, -1):
		var c: Array = clouds[i]
		if clock > c[2]: clouds.remove_at(i); continue
		if fmod(clock, 0.5) >= dt: continue
		for e in Enemies.I.units: if not e.dead and not e.flying and e.position.distance_to(c[0]) < c[1] + e.rad * 0.5: e.take(c[3] * 0.5 * e.tough * boost(c[4], e.position), c[4], Vector3.ZERO, 0)

# ------------------------------------------------------------------ things that fall
const FALL := {"bolt": [3.4, 1.15, 4], "star": [3.2, 1.35, 0], "spore": [4.2, 1.5, 8], "bomb": [3.8, 1.6, 1], "rock": [3.0, 1.3, 0]}      # radius, warning, element
const FALL_COL := {"bolt": Color("b7a0ff"), "star": Color("ffe9a8"), "spore": Color("a6e04a"), "bomb": Color("ff7a2f"), "rock": Color("d8a070")}

func _calm(p: Vector3) -> bool: return Enemies.I.in_town(p) and not Game.practice      # nothing falls on towns, except the one you practise in
func _make(dt: float) -> void:
	var all := Game.players().filter(func(p): return not p.down)
	for i in all.size():
		var p: Node3D = all[i]; var pos: Vector3 = p.global_position; var k := at(pos)
		if not k.has("ev") or _calm(pos) or all.slice(0, i).any(func(q): return q.global_position.distance_to(pos) < 30.0): continue      # friends share their bad weather
		var t: float = ev_t.get(p.pid, 1.5) - dt; ev_t[p.pid] = t
		if t > 0.0: continue
		ev_t[p.pid] = k.ev[1] + rng.randf_range(-k.ev[2], k.ev[2]); _aim(k.ev[0], p)

func _aim(ev: String, p: Node3D) -> void:
	var pos: Vector3 = p.global_position; var by := 0; var at_id := -1; var y := NAN
	if ev == "bolt":      # friends nearby share this weather, so any of them may hold the rod
		var rods := Game.players().filter(func(q): return not q.down and Game.has_perk(q.pid, "rod") and q.global_position.distance_to(p.global_position) < 30.0)
		if not rods.is_empty():
			var q: Node3D = rods[rng.randi() % rods.size()]; var e := Combat.I.nearest(q.center(), 45.0, 0, {})
			if e: by = q.pid; pos = e.global_position; at_id = e.eid
	if by == 0:
		var near := rng.randf() < 0.36
		for k in 6:
			var a := rng.randf() * TAU; var d := rng.randf_range(0.0, 5.0) if near else rng.randf_range(9.0, 42.0)
			pos = p.global_position + Vector3(cos(a), 0, sin(a)) * d + ((p.velocity * rng.randf_range(0.0, 1.0)) if near else Vector3.ZERO) * Vector3(1, 0, 1)
			if ev == "devil": break
			y = _surface(pos.x, pos.z, FALL[ev][0], pos.y); if not is_nan(y): break
		if ev != "devil" and is_nan(y): return
	var g := World.I.height(pos.x, pos.z, pos.y)
	if _calm(pos) or World.I.sea(pos.x, pos.z, pos.y, 20.0): return
	if Geo.where(pos) > 0 and World.I.blocked(pos.x, pos.z, pos.y): return
	pos.y = y if not is_nan(y) else World.I.float_y(pos.x, pos.z, pos.y)
	Net.cast_all("wx", [ev, pos, by, rng.randf() * TAU, at_id])

func _surface(x: float, z: float, r: float, at: float) -> float:
	## Where something falling here lands: on the ground, on the water, or on a roof that is wide enough. NAN on the tip of a
	## pole or over an edge or a cliff, where the circle would hang in the air.
	var hid := Geo.realm_at(x, z, at) > 0; if not hid and Geo.pit(x, z) < Geo.PIT + r + 6.0: return NAN
	var g := World.I.height(x, z, at); var y := g if hid else maxf(World.I.ground_ray(Vector3(x, g, z), 60.0, 62.0), 0.0); var high := y - maxf(g, 0.0) > 1.0
	for k in 24:
		var qx := x + cos(k * TAU / 24.0) * r * 0.85; var qz := z + sin(k * TAU / 24.0) * r * 0.85
		if hid:
			if World.I.blocked(qx, qz, at) or World.I.height(qx, qz, at) < y - 2.0: return NAN
		elif not high:
			if maxf(World.I.height(qx, qz), 0.0) < y - 2.0: return NAN      # a cliff. Uphill the circle follows the ground
		else:
			var h := World.I.height(qx, qz); if absf(maxf(World.I.ground_ray(Vector3(qx, h, qz), 60.0, 62.0), 0.0) - y) > 1.2: return NAN
	return y

func _on_event(_f: int, a: Array) -> void:
	if a[0] == "devil":
		if devils.size() < 7: devils.append({"p": a[1], "d": Vector3(cos(a[3]), 0, sin(a[3])), "t": 0.0, "ph": a[3]})
		return
	if not FALL.has(a[0]) or falling.size() > 40: return
	var f: Array = FALL[a[0]]; var mark: Dictionary = Combat.I._tele_visual(a[1], f[0], f[1], FALL_COL[a[0]] if a[2] == 0 else Color("5cf2ff"))
	falling.append({"mark": mark, "t": 0.0, "dur": f[1], "ev": a[0], "pos": a[1], "by": a[2], "a": a[3], "id": a[4] if a.size() > 4 else -1})

func _fall(dt: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var f: Dictionary = falling[i]; f.t += dt; var q: Vector3 = f.pos; var near := World.I.cam_pos.distance_to(q) < 130.0
		match f.ev:
			"bolt": if near and randf() < 0.35: var u := Fx.rv() * Vector3(2.6, 0.4, 2.6); Fx.beam(q + u, q + u + Vector3(randf_range(-0.4, 0.4), randf_range(0.6, 1.9), randf_range(-0.4, 0.4)), FALL_COL.bolt, 0.08, 0.12)
			"spore": if near and randf() < 0.5: Fx.p(q + Fx.rv() * 1.2 * (1.0 + f.t), Vector3(0, 1.0 + f.t, 0), FALL_COL.spore, 0.7, 0.22, 0.05)
			_:
				var from := q + Vector3(cos(f.a) * 22.0, 62.0, sin(f.a) * 22.0) if f.ev != "rock" else Vector3(q.x, minf(World.I.roof(q.x, q.z, q.y), q.y + 60.0), q.z); if f.ev == "rock" and near and randf() < 0.6: Fx.p(from + Fx.rv() * 1.5, Vector3(0, -6, 0), Color(0.6, 0.5, 0.42, 0.8), 0.9, 0.12, 0.08, 14.0)
				var k: float = clampf((f.t - (f.dur - 0.75)) / 0.75, 0.0, 1.0); var k0: float = clampf(k - dt * 2.2, 0.0, 1.0)
				if k > 0.0 and near:
					var c: Color = FALL_COL[f.ev]; Fx.beam(from.lerp(q, k0), from.lerp(q, k), c, 0.7, 0.35); Fx.p(from.lerp(q, k), Vector3.ZERO, c, 0.4, 0.9 if f.ev == "bomb" else 0.6, 0.05)
					if f.ev == "bomb": Fx.p(from.lerp(q, k) + Fx.rv() * 0.4, Vector3.UP, Color(0.25, 0.2, 0.2, 0.6), 0.9, 0.5, 1.2, 0.0, 1.0, 0.0, 0.0, 2.0)
		var aim = _prey(f); if aim and is_instance_valid(f.mark.node): f.mark.node.position = Combat.I._floor(aim.center()) + Vector3.UP * 0.1      # the mark goes with whom it is meant for
		elif f.id >= 0 and is_instance_valid(f.mark.node): f.mark.node.position = f.pos + Vector3.UP * 0.1
		if f.t >= f.dur: falling.remove_at(i); _land(f)

func _prey(f: Dictionary) -> Node3D:
	## The monster a lightning rod has chosen, as long as it stays near.
	var e = Enemies.I.by_id.get(f.id) if f.id >= 0 else null; return e if e and not e.dead and e.center().distance_to(f.pos) < 24.0 else null

func _land(f: Dictionary) -> void:
	var aim = _prey(f); if aim: f.pos = aim.center()      # a rod does not miss what flies or runs
	var q: Vector3 = f.pos; var r: float = FALL[f.ev][0]; var el: int = FALL[f.ev][2]; var lv: float = Pois.lvl(q); var c: Color = FALL_COL[f.ev]
	match f.ev:
		"bolt":
			for k in 3: var s := q + Vector3(randf_range(-7, 7), 58.0, randf_range(-7, 7)); Fx.bolt(s, q, c.lerp(Color.WHITE, 0.4), 0.95 - k * 0.3)
			Fx.sparks(q, c, 22, 14.0); Fx.shell(q, r, c, 0.3); Fx.light(q + Vector3.UP * 2.0, c, 7.0, 26.0, 0.3)
			var d := World.I.cam_pos.distance_to(q); flash = maxf(flash, clampf(1.1 - d / 120.0, 0.25, 0.8)); Sfx.play("thunder", clampf(-2.0 - d * 0.12, -20.0, -2.0), randf_range(0.85, 1.15)); Fx.I.add_shake(0.35 / (1.0 + d * 0.08))
		"star": Fx.boom(q, r, 0, c); Sfx.at("boom", q, -4.0, 1.3); Sfx.at("coin", q, 0.0); if Net.is_host: Game.host_drop(q + Vector3.UP, [], int(5 + lv * 3))
		"rock": Fx.boom(q, r, 0, c); Sfx.at("break", q, 2.0, 0.7); Fx.debris(q, Color("5a4c5e"), 14, 10.0); Fx.I.add_shake(0.25 / (1.0 + World.I.cam_pos.distance_to(q) * 0.08))
		"bomb": Fx.boom(q, r, 1, c); Sfx.at("boom", q, 0.0); Fx.debris(q, Color("3a2420"), 10, 10.0); Combat.I.add_zone("fire", q, r * 0.7, 4.0, (9.0 + lv) * Asc.weather(), 0, Combat.I.hostile_ctx(null, 1.0)); clouds.append([q, r * 0.7, clock + 4.0, 10.0, 1])
		"spore": Fx.shell(q, r, c, 0.5); Fx.smoke(q + Vector3.UP, c, 10, 2.6, 0.8); Sfx.at("splash", q, -8.0, 0.7); Combat.I.add_zone("tox", q, r, 6.0, (7.0 + lv) * Asc.weather(), 0, Combat.I.hostile_ctx(null, 1.0)); clouds.append([q, r, clock + 6.0, 9.0, 8]); return
	var p := Game.player; var o := p.center() - q
	if o.length() < r + 0.4 and f.by == 0:
		if f.ev == "bolt": p.fx.shocked()
		if not Game.has("umbrella"): if p.can_be_hit(): p.hurt((17.0 if f.ev != "star" else 14.0) * (1.0 + lv * 0.18) * Asc.weather(), el, (o.normalized() + Vector3.UP * 0.6) * 9.0, null)
		else: Fx.shell(p.center() + Vector3.UP * 0.6, 1.6, Color("6ab8ff"), 0.3); Sfx.play("bounce", -8.0); Fx.word(p.center() + Vector3.UP * 1.3, Loc.t("Blocked. Now get off the fire") if f.ev == "bomb" else Loc.t("Blocked"), Color("6ab8ff"), true)
	for e in Enemies.I.units.duplicate():
		if e.dead or e.center().distance_to(q) > r + e.rad: continue
		var dmg: float = 34.0 * e.tough * (2.0 if f.by != 0 else 1.0) * boost(el, e.position)
		Fx.number(e.center() + Vector3.UP, dmg, c, f.by != 0); e.flash = 1.0; e.shown = 4.0
		if Net.is_host: e.take(dmg, el, (e.center() - q).normalized() * 7.0 + Vector3.UP * 5.0, f.by)

# ------------------------------------------------------------------ whirlwinds
const DEVIL_LIFE := 16.0
func _devils(dt: float) -> void:
	devil_cd -= dt; var p := Game.player
	for i in range(devils.size() - 1, -1, -1):
		var d: Dictionary = devils[i]; d.t += dt
		if d.t > DEVIL_LIFE: devils.remove_at(i); continue
		var q: Vector3 = d.p + d.d * d.t * 4.6 + d.d.cross(Vector3.UP) * sin(d.t * 0.7 + d.ph) * 7.0; q.y = World.I.float_y(q.x, q.z, q.y); var k := smoothstep(0.0, 1.0, d.t) * smoothstep(DEVIL_LIFE, DEVIL_LIFE - 1.0, d.t); d.at = q
		if World.I.cam_pos.distance_to(q) < 170.0:
			for n in int(4.0 * Fx.I.detail + randf()):
				var h := randf(); var a := randf() * TAU; var w := (0.6 + h * 3.6) * k; var side := Vector3(-sin(a), 0, cos(a))
				Fx.p(q + Vector3(cos(a) * w, h * 13.0, sin(a) * w), side * (9.0 + h * 6.0) + Vector3.UP * 4.0 + d.d * 4.6, Color(0.86, 0.68, 0.44, 0.5 * k), 0.4, 0.5 + h * 0.5, 0.9 + h * 0.8, 0.0, 0.0, 0.0, 0.0, 2.0)
		if k < 0.5: continue
		var o := p.global_position - q
		if devil_cd <= 0.0 and not p.down and Vector2(o.x, o.z).length() < 3.2 and o.y < 9.0: devil_cd = 1.3; p.launch(25.0); Sfx.play("pad", -6.0, 0.7); Fx.I.add_shake(0.2)
		if Net.is_host: for e in Enemies.I.units: if not e.boss and not e.flying and e.grounded and Vector2(e.position.x - q.x, e.position.z - q.z).length() < 3.0 and e.def.sp > 0.0: e.vel.y = 15.0; e.grounded = false; e.stun = maxf(e.stun, 0.6)

# ------------------------------------------------------------------ what it looks like
const BASE := {"rain": 0.0, "far": 860.0, "near": 60.0, "t": 0.0, "sun": 1.0, "cover": -1.0}
func shade(dt: float) -> void:
	## Called by World before it paints the sky. Eases toward the weather around the camera.
	var c := World.I.cam_pos; var v: Dictionary = K[kind[World.I.biome(c.x, c.z, c.y)] if Game.playing else "clear"].get("v", {}); var e := 1.0 - exp(-dt * 0.9)
	for k in look:
		var to: float = v.get(k, BASE.get(k, 0.0))
		if k == "cover" and to < 0.0: to = lerpf(0.46, 0.85, v.get("rain", 0.0))
		look[k] = lerpf(look[k], to, e)
	if v.has("top"): top = top.lerp(v.top, e if look.t > 0.08 else 1.0); hor = hor.lerp(v.hor, e if look.t > 0.08 else 1.0)
	drop = drop.lerp(v.get("drop", Color(0.75, 0.87, 1.0, 0.6)), e); sunk = lerpf(sunk, 1.0 if v.has("suncol") else 0.0, e); if v.has("suncol"): suncol = v.suncol
	if here == "storm" and Game.playing and randf() < minf(dt, 0.1) * 0.16: flash = maxf(flash, randf_range(0.25, 0.5)); Sfx.play("thunder", randf_range(-22.0, -15.0), randf_range(0.6, 0.8))      # somewhere far off
	flash = maxf(flash - dt * 2.6, 0.0)
	inside = Weather.roof(c) if Game.playing and maxf(look.rain, maxf(look.wind, look.snow)) > 0.05 and Combat.I and Combat.I.space else false

var _due := 0.0
func air(c: Vector3, dt: float) -> void:
	## Whatever is in the air, spawned around the camera. So much a second, whatever the frame rate.
	_due = minf(_due + dt * 60.0, 4.0)
	while _due >= 1.0: _due -= 1.0; _puff(c)

func _puff(c: Vector3) -> void:
	var k := Fx.I.detail; var w := wind(c) * 16.0
	if look.rain > 0.1:
		for i in int(9 * look.rain * k + 0.5): Fx.air(c + Vector3(randf_range(-22, 22), randf_range(8, 16), randf_range(-22, 22)), Vector3(1.5 + look.wind * 9.0, -38, 0), drop, 0.55, 0.045, 0.045, 0.7, 7.0)
	if look.snow > 0.1:
		for i in int(11 * look.snow * k + randf()): var o := Vector3(randf_range(-24, 24), randf_range(-3, 12), randf_range(-24, 24)); Fx.air(c + o - w * 0.7, w * randf_range(1.3, 2.1) + Vector3(0, randf_range(-5, -1), 0), Color(1, 1, 1, 0.9), 1.3, 0.09, 0.06, 0.4, 1.2)
	elif look.wind > 0.5 and randf() < 0.9 * k:      # streaks you can read the direction from
		var u := wind(c).normalized() if w != Vector3.ZERO else Vector3.RIGHT; Fx.air(c + Vector3(randf_range(-26, 26), randf_range(-3, 7), randf_range(-26, 26)) - u * 14.0, u * randf_range(26, 40), Color(1, 1, 1, 0.35), 0.8, 0.04, 0.03, 0.6, 5.0)
		if randf() < 0.4: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(-2, 6), randf_range(-20, 20)) - u * 10.0, u * randf_range(11, 18) + Vector3(0, randf_range(-2, 2), 0), Color("8fbf5a"), 1.8, 0.13, 0.1, 0.0, 0.0, 1.0, randf_range(-9, 9))
	if look.dust > 0.2: for i in int(2.4 * look.dust * k + randf()): Fx.air(c + Vector3(randf_range(-26, 14), randf_range(-3, 5), randf_range(-24, 24)), Vector3(17, 0.4, 5), Color(0.95, 0.78, 0.5, 0.28), 1.6, 0.5, 1.8, 0.0, 0.0, 2.0)
	if look.bubbles > 0.2 and randf() < 0.8 * k: Fx.air(c + Vector3(randf_range(-18, 18), randf_range(-4, 2), randf_range(-18, 18)), Vector3(randf_range(-0.5, 0.5), randf_range(1.2, 2.6), randf_range(-0.5, 0.5)), [Color("ffd08a"), Color("ff9ed8"), Color("fff6d8")][randi() % 3], 3.6, randf_range(0.08, 0.2), 0.05)
	if look.data > 0.2 and randf() < 1.2 * k: Fx.air(c + Vector3(randf_range(-24, 24), randf_range(-5, 2), randf_range(-24, 24)), Vector3(0, randf_range(14, 30), 0), [Color("3df2ff"), Color("ff3d9a"), Color("ffe05c")][randi() % 3], 0.9, 0.05, 0.04, 1.0, 5.0)
	if look.motes > 0.2 and randf() < 0.9 * k: Fx.air(c + Vector3(randf_range(-18, 18), randf_range(-4, 3), randf_range(-18, 18)), Vector3(randf_range(-0.4, 0.4), randf_range(0.5, 1.4), randf_range(-0.4, 0.4)), Color("ff3b4e"), 3.2, 0.1, 0.02)
	if look.up > 0.2 and randf() < 1.1 * k: Fx.air(c + Vector3(randf_range(-20, 20), randf_range(-5, 4), randf_range(-20, 20)), Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 2.0), randf_range(-0.3, 0.3)), Color(1.0, 0.72, 0.86, 0.95) if randf() < 0.7 else Color("b8a0ff"), 4.5, 0.12, 0.06, 0.5)
	if look.ash > 0.2: for i in int(3.0 * look.ash * k + randf()): Fx.air(c + Vector3(randf_range(-22, 22), randf_range(1, 11), randf_range(-22, 22)), Vector3(randf_range(-1.4, 0.6), -1.7, randf_range(-0.8, 0.8)), Color(0.55, 0.5, 0.5, 0.85), 4.0, 0.08, 0.07, 0.0)
	if look.glitch > 0.2 and randf() < 1.4 * k: var s := randf_range(0.1, 0.5); Fx.air((c + Vector3(randf_range(-20, 20), randf_range(-3, 6), randf_range(-20, 20))).snapped(Vector3.ONE), Vector3.ZERO, [Color("3dd8f5"), Color("ff3d9a"), Color("ffffff")][randi() % 3], randf_range(0.06, 0.25), s, s, 0.8, 0.0, 1.0)
	if look.stars > 0.3 and randf() < 0.04 * k: var a := randf() * TAU; var q := c + Vector3(cos(a) * 160.0, randf_range(70, 130), sin(a) * 160.0); Fx.beam(q, q + Vector3(randf_range(-40, 40), -26, randf_range(-40, 40)), Color("fff3c8"), 0.6, 0.7)
