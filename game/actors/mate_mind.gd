class_name MateMind
extends RefCounted
## What an AI teammate wants to do right now: where to go, what to aim at, which hand to use, whether to get out of the way and whom to pick up. It only
## decides. Mate moves and fires, MateLegs finds the way. Runs on the host, so it may ask monsters what they are up to, but it only acts on what
## somebody at the screen could see, and a moment later than it happened.
##   every frame       orders, the aim, shock rings
##   10 times a second what is about to hurt, and the way out of it. Spread over a few frames, see _dodge
##   5 times a second  who is there, who is down, whom to shoot at
##   3 times a second  where to stand for it
## Attacks are not known by name. Whatever a boss does ends up as marks, lanes, rings, pools and shots (Combat, Barrage), and those are what it reads.

## How good it is. Everything here may be changed on a mind that is running.
var skill := {
	"react": 0.24,      # seconds from seeing somebody new to the first shot
	"see": 0.17,        # and from a mark on the ground, or a shot in the air, to thinking about it
	"err": 1.35,        # degrees the hand is off, most of the time. More just after it has turned to somebody else, and when they run past
	"lead": 0.13,       # how far off its guess is of where somebody is going, as a share
	"turn": 10.0,       # radians a second it can turn
	"care": 1.0,        # how much it minds being hit, against getting where it wants to be
}

const WALK := 8.0              # as Player
const RUN := 11.5
const DASH := 5.6              # metres a dash takes you
const DASH_T := 0.26           # and for how long nothing can touch you
const TALL := 0.62             # as Barrage: how much of you above and below the middle a shot can meet
const PAD := 0.14              # how much wider than it is a shot counts
const GRAZE := 0.35            # and how much further it is still a little uncomfortable
const DARE := 0.42             # what it has to cost before one of two dashes is worth it
const OFF := 26.0              # how far it stays from a boss, if its hands reach that far. At 10 m it loses three times as much health as at 25
const APART := 9.0             # and from whoever it goes with meanwhile, so that one attack does not get both
const SPARE := 0.06            # getting somebody up it takes every hit that leaves it more than this share of its health
const ENTER := 0.14            # and it does not begin with it when less than this would be left
const SOON := 0.13             # seconds before it lands that something is dashed through
const H := 1.1                 # seconds that shots are followed ahead
const DIRS := 8                # ways out that are looked at
const FAR := [0.9, 2.3, 7.0]   # and how far along each of them. Between shots half a step is worth more than a long run
const FADE := 0.7              # what is still far off counts for less: by then it will have thought again
const STEPS := 9               # how many of them in one frame
const LEASH := {"": 17.0, "follow": 8.0, "hold": 4.5, "attack": 45.0, "goto": 6.0, "rescue": 5.0, "retreat": 4.0, "free": 32.0, "boss": 9.0}      # how far from its place it fights
const LONG := 160.0            # nobody is sent further than this
const COVER_T := 20.0          # how long it stays right beside somebody who asked for help and was not down

## Why an order cannot be carried out. The English text is the key, as everywhere, and whoever says it translates it.
const WHY := {
	"none": "nobody there", "wall": "no way to get at it", "away": "it got away", "far": "too far away", "spot": "nowhere to stand there", "way": "no way through",
	"mob": "too dangerous right now", "gone": "you moved on", "beacon": "no boss to wake nearby", "waves": "bosses come by themselves here", "point": "nowhere to go", "lone": "nobody to go to"}

var why := "idle"
var tgt: Enemy = null          # whom it fights
var pal: Node3D = null         # who is down and gets help
var lead: Node3D = null        # whom it goes with
var rng := RandomNumberGenerator.new()

var _t := 0.0
var _m: Mate
var _me := Vector3.ZERO; var _was := Vector3.INF
var _look_t := 0.0; var _pick_t := 0.05; var _place_t := 0.1      # until the next time each of them is thought about
var _humans: Array = []; var _others: Array = []      # people, and teammates like this one
var _boss: Boss = null
var _goal := {}
var _low := false              # hurt enough to be careful, until it is better
var _foes: Array = []          # monsters that are after us

func _init(sd := 0) -> void:
	if sd != 0: rng.seed = sd
	else: rng.randomize()

func think(m: Mate, dt: float) -> Dictionary:
	_t += dt; _m = m; _me = m.global_position; _deep = m.dive
	if _was.is_finite() and _was.distance_to(_me) > 9.0: _moved()
	_was = _me; _out = {"go": Vector3.INF, "near": 0.6, "run": false, "look": _me + _dir * 20.0, "fire": [false, false], "dash": Vector3.ZERO, "jump": false, "help": false, "why": "down"}
	if m.down: _hear(m); pal = null; tgt = null; _esc = []; why = "down"; return _out
	_forget()
	if lead and is_instance_valid(lead):
		var v := (lead.global_position - _lead_at) / maxf(dt, 0.001) if _lead_at.is_finite() else Vector3.ZERO; _lead_at = lead.global_position; v.y = 0.0; _stride = _stride.lerp(v.limit_length(20.0), 1.0 - exp(-dt / 0.9))
		_away = _stride.length() > (7.0 if _away else 8.8) and not lead.down
		var gap := _flat(_me, lead.global_position); if gap > 30.0 and _stride.length() > 3.0: _behind = true
		elif gap < 12.0 or lead.down: _behind = false
	else: _away = false; _behind = false; _lead_at = Vector3.INF
	_look_t -= dt; if _look_t <= 0.0: _look_t = 0.19; _notice(m)
	_hear(m)
	_pick_t -= dt; if _pick_t <= 0.0: _pick_t = 0.21; _choose(m)
	_place_t -= dt; if _place_t <= 0.0: _place_t = 0.33; _place(m)
	_manners(m)
	_intent(m, dt)
	_dodge(m, dt)
	_aim(m, dt)
	_out.why = why
	return _out
var _out := {}
var _stride := Vector3.ZERO; var _lead_at := Vector3.INF; var _away := false; var _behind := false      # _behind: far behind them, until it has caught up. _away: whoever it goes with is on the way to somewhere else, and does not stop for anybody

func _forget() -> void:
	## Whoever has died or left since the last frame.
	if tgt != null and not _alive(tgt) or not is_instance_valid(tgt): tgt = null; _pick_t = minf(_pick_t, 0.04)
	if not is_instance_valid(_boss) or _boss.dead: _boss = null
	if not is_instance_valid(lead): lead = null
	if not is_instance_valid(pal): pal = null
	if not is_instance_valid(_ways_for): _ways_for = null
	var i := _foes.size() - 1
	while i >= 0:
		if not _alive(_foes[i]): _foes.remove_at(i)
		i -= 1

func _moved() -> void:
	## Somebody put it somewhere else: what it knew about its surroundings is worth nothing.
	_spot = Vector3.INF; _loiter = Vector3.INF; _esc = []; _phase = 0; _settled = false; _look_t = 0.0; _pick_t = 0.0

# ------------------------------------------------------------------ who is there
static func _alive(e) -> bool: return is_instance_valid(e) and not e.dead
static func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
static func facing(p: Node3D) -> Vector3:
	## Where somebody looks. A friend on another computer only tells where their body points.
	var y: float = p.yaw if "yaw" in p else (p.rig.rotation.y if "rig" in p and p.rig else 0.0); var x: float = p.pitch if "pitch" in p else 0.0
	return Vector3(-sin(y) * cos(x), sin(x), -cos(y) * cos(x))
static func shooting(p: Node3D) -> bool: return p.fire_t < 0.4 if "fire_t" in p else ("firing" in p and p.firing)
static func _pace(p: Node3D) -> Vector3: var v: Vector3 = p.velocity if "velocity" in p else Vector3.ZERO; v.y = 0.0; return v

func _notice(m: Mate) -> void:
	_humans.clear(); _others.clear()
	for p in Game.crew():
		if p == m or p is Puppet and not p.got: continue
		if p is Mate: _others.append(p)
		else: _humans.append(p)
	lead = null; var by := int(m.orders.get("by", 0)); if by != 0: for p in _humans: if p.pid == by: lead = p
	if lead == null and is_instance_valid(m.leader) and m.leader != m: lead = m.leader
	if lead == null: for p in _humans: if lead == null or p.global_position.distance_to(_me) < lead.global_position.distance_to(_me): lead = p
	_boss = Game.boss if is_instance_valid(Game.boss) and not Game.boss.dead and Game.boss.arena.distance_to(_me) < Game.boss.arena_r + 80.0 else null
	_goal = {}; if Goals.I: for g in Goals.I.live().values(): if g.p.distance_to(_me) < 70.0 or lead and g.p.distance_to(lead.global_position) < 50.0: _goal = g; break
	var hp: float = m.hp / maxf(m.max_hp, 1.0); _low = hp < (0.52 if _low else 0.3)
	_fallen(m)
	for k in _roused.keys(): if _t - _roused[k] > 20.0: _roused.erase(k)

func _tether() -> Array:
	## [where its place is, how far from there it may fight].
	var k: String = _ord.get("k", ""); var r: float = LEASH.get(k, 17.0); if _boss and k in ["", "free"]: r = maxf(r, 28.0)      # there is room enough in an arena, and it is better not to be where everybody is
	if pal != null: return [pal.global_position, 12.0]
	if k == "boss" and _eid != 0: r = LEASH.attack
	elif k in ["hold", "goto", "boss"] and _at.is_finite(): return [_at, r]
	if k in ["retreat", "rescue", "follow"] and lead: return [lead.global_position, r]
	if _eid != 0 and lead: return [lead.global_position, r]
	if _boss and _boss.seal == "visit" and _boss.spot.is_finite() and not _covered(_boss.spot, Boss.SPOT_R): return [_boss.spot, Boss.SPOT_R - 1.5]
	match _goal.get("k", ""):
		"hold": return [_goal.p, Goals.wide(_goal) - 2.0]
		"guard": return [_goal.p, 12.0]
		"hunt": var e := Goals.runner(_goal); if _alive(e): return [e.position, 16.0]
	return [lead.global_position, r] if lead else [_me, 12.0]
func _posted() -> bool: return _ord.get("k", "") in ["hold", "goto", "boss"] and _eid == 0      # it has a place to be, and only fights who comes close to it
func _covered(p: Vector3, r: float) -> bool: return _humans.any(func(q): return not q.down and _flat(q.global_position, p) < r)      # somebody stands there already

# ------------------------------------------------------------------ whom to fight
var _roused := {}              # camp -> when one of us people last hit somebody in it
var _tied: Array = []; var _calm_ones: Array = []      # who has nothing to do with it yet
func _choose(m: Mate) -> void:
	_foes.clear(); _calm_ones.clear(); var top := []; var tie := _tether(); var k: String = _ord.get("k", ""); var L: Vector3 = lead.global_position if lead else _me; var Lc := L + Vector3.UP * 0.95
	var aim := facing(lead) if lead else Vector3.ZERO; var hot := lead != null and shooting(lead); var reach: float = tie[1] + (maxf(_far, 8.0) if not _posted() else clampf(_far, 6.0, 12.0)); var sheltered := lead != null and Enemies.I.sheltered(L); var hurt: bool = lead != null and not lead.down and lead.hp < lead.max_hp * 0.4
	var trek := _travels(); var runner := Goals.runner(_goal) if _goal.get("k", "") == "hunt" else null; _tied = _boss.ties if _boss and _boss.seal == "staff" else []
	for e: Enemy in Enemies.I.units:
		if e.dead: continue
		var p := e.position; var d := _me.distance_to(p); var ours := _eid != 0 and e.eid == _eid
		if d > 95.0 and not ours: continue
		var ago := 99.0; for q in _humans: ago = minf(ago, World.I.gt - e.last_hit.get(q.pid, -99.0))
		var t = e.target if is_instance_valid(e.target) else null
		if e.camp >= 0 and (ago < 3.0 or t != null and _roused.has(e.camp) and d < 60.0): _roused[e.camp] = _t      # once it has begun it goes on until they give up
		if t != null and not e.is_dummy() and (d < 45.0 or L.distance_to(p) < 45.0): _foes.append(e)
		if not ours and not _fair(e, t, ago, sheltered):
			if d < 60.0 and not e.is_dummy() and not Enemies.I.in_town(e.position): _calm_ones.append(e)
			continue
		if not ours and trek and not (t in _humans and p.distance_to(t.global_position) < 13.0 or d < 9.0 and t == m): continue      # that would hold it up
		if not ours and tie[0].distance_to(p) > reach + e.rad and not (t != null and e.winding and d < _far): continue
		var s := 0.0
		if ours: s += 50.0
		if e == runner: s += 6.0
		elif runner != null: s -= 1.5
		if t != null:
			if t is Goals.Relic: s += 2.6
			elif t == m: s += 0.9 + (0.8 if d < 9.0 else 0.0)
			elif t in _humans:
				var near: float = p.distance_to(t.global_position); s += 1.6 + clampf(1.0 - near / 12.0, 0.0, 1.0) * 1.6 + (0.5 if e.winding else 0.0)
				if t == lead and hurt: s += 1.2
				if k == "rescue": s += 1.5
			if pal != null: s += clampf(1.5 - p.distance_to(pal.global_position) / 10.0, 0.0, 1.5) * 1.6
		s += (1.0 - e.hpf) * 1.5
		if lead: var a: float = World.I.gt - e.last_hit.get(lead.pid, -99.0); s += 2.0 if a < 2.5 else (0.8 if a < 6.0 else 0.0)
		if hot and aim.dot((e.center() - Lc).normalized()) > 0.985: s += 1.2
		if e.def.has("ward"): s += 1.2
		if e.def.ai == "bomb" and t != null and d > 5.0: s += 0.9
		if e.elite >= 0: s += 0.4
		if e.boss: s += 0.6 + (-4.0 if e.sealed() and _boss.seal in ["staff", "visit"] or e.shell_t > 0.5 or _talks(e) else 0.0)
		if e.eid in _tied: s += 5.0
		if e.asleep and ago > 2.0: s -= 3.0      # let it sleep
		if e.hexed: s -= 0.8
		if e.frozen: s += 0.6
		if (e.def.has("guard") or e.def.has("shy")) and e.armor_at(_me) < 0.6: s -= 1.1
		s -= maxf(d - _best, 0.0) / maxf(_far, 10.0) * 1.6 + d * 0.01
		if e == tgt: s += 1.1 + (0.9 if _t - _seen < 1.2 else 0.0)      # stay with somebody once you have begun
		top.append([s, e])
	top.sort_custom(func(a, b): return a[0] > b[0]); var best: Enemy = null; var bs := -INF
	for q in top.slice(0, 3):      # a ray is dear, so only for those who may win
		if q[0] <= bs: break
		var s: float = q[0]; var e: Enemy = q[1]; var see := _sees(e)
		if not see and not _through: s -= 2.4
		if s > bs: bs = s; best = e; _open = see
	if best != tgt: tgt = best; _seen = _t; _tv = Vector3.ZERO; _tp = Vector3.INF; _place_t = minf(_place_t, 0.05); _hand_off()

func _fair(e: Enemy, t, ago: float, sheltered: bool) -> bool:
	## Whom one may shoot at without asking. Nobody who has been left alone so far, nobody in a town, and no camp that people have not begun with.
	if e.is_dummy(): return ago < 3.0
	if e.homeward or lead and e._lets_go(lead): return ago < 1.0      # it goes home, or is about to. Every shot would keep it coming, and nobody would ever get away from a camp
	if ago < 8.0 or e.boss: return true
	if Floors.endless() or e.def.ai != "none" and Game.poi and Game.poi.called(e.eid): return true
	if sheltered or Enemies.I.in_town(e.position) or lead and Enemies.I.in_town(lead.global_position): return false
	if e.camp >= 0 and _roused.has(e.camp): return true
	if t == null: return false
	var d: float = e.position.distance_to(t.global_position)
	if e.camp >= 0: return e.winding and d < float(e.def.rng[1]) + 4.0 or d < minf(float(e.def.rng[1]) + 2.0, 13.0)      # it began
	return d < 30.0 or e.winding

var _piece: Node3D = null
func _part(e: Enemy) -> Vector3:
	## What to aim at. Of something long the nearest piece that is not under the ground, and then that one for as long as it will do: with every
	## other piece it would have to begin again.
	if not e.boss or not e.type in Boss.SNAKES: return e.center()
	var best := e.center(); var bd := INF; var new: Node3D = null
	for q in e.parts_e:
		var p: Vector3 = q.global_position; var d := p.distance_to(_me) + (0.0 if p.y > World.I.height(p.x, p.z, p.y) - 0.3 else 1e3) - (9.0 if is_instance_valid(_piece) and q == _piece else 0.0)
		if d < bd: bd = d; best = p + Vector3.UP * 0.6; new = q
	_piece = new; return best
func _sees(e: Enemy) -> bool: return Combat.I._ray(_me + Vector3.UP * 1.45, _part(e), 1).is_empty()

# ------------------------------------------------------------------ where to stand
var _spot := Vector3.INF; var _spot_t := 0.0; var _spot_for: Enemy = null
var _deep := false             # in the water all the way: it goes up and down as well
func _level(x: float, z: float, y: float) -> float: var h := World.I.height(x, z, y); return h if not _deep else clampf(y, h + 1.2, Geo.DIVE_Y - 1.5)      # how high to stand there, for somebody who is that high now
static func stands(p: Vector3) -> bool: return not World.I.blocked(p.x, p.z, p.y) and not World.I.sea(p.x, p.z, p.y, 0.5) and not World.I.lava(p.x, p.z, p.y)
func _bounds(p: Vector3) -> Vector3:
	## Inside the ring of a wave, and inside the arena.
	var c := Vector3.INF; var r := 0.0
	if Waves.I.on(): c = Waves.I.s.c; r = Waves.I.s.r - 3.0
	elif _boss: c = _boss.arena; r = _boss.arena_r - 3.0
	if not c.is_finite(): return p
	var o := Vector2(p.x - c.x, p.z - c.z).limit_length(r); return Vector3(c.x + o.x, p.y, c.z + o.y)

func _place(m: Mate) -> void:
	if tgt == null: _spot = Vector3.INF; return
	var tie := _tether(); var at := _part(tgt); var R := _best; var lo := minf(tgt.rad + 1.6, R); var hi := _far * 0.92 + tgt.rad
	if _low and _far > 10.0: R = minf(maxf(R * 1.35, 14.0), hi)
	if tgt.boss and _far > 10.0: R = clampf(maxf(R, tgt.rad + OFF + (4.0 if _low else 0.0)), lo, maxf(hi, lo))
	if not _low and not tgt.boss: for i in mini(m.powers.size(), 2):      # what works all around it only works from close by. So in, once, and out again
		var h: Dictionary = _hands[i]; if h.get("use", "") == "here" and _uses[i].get("for", "") == "pack" and m.powers[i].mana >= h.need and _pays(i): R = maxf(h.far * 0.6, tgt.rad + 1.2); lo = minf(lo, R)
	var L: Vector3 = lead.global_position if lead else Vector3.INF; var lane := (at - L) if L.is_finite() else Vector3.ZERO; lane.y = 0.0; var ll := lane.length(); if ll > 0.1: lane /= ll
	var a0 := atan2(_me.x - at.x, _me.z - at.z); var stale := _spot_for != tgt or _t - _spot_t > 2.6; var best := Vector3.INF; var bs := -INF; var l := []
	for i in 11:
		var c := _spot if i == 0 else _me
		if i > 1: var a := a0 + (i - 6) * 0.36 + rng.randf_range(-0.15, 0.15); var r := R * rng.randf_range(0.85, 1.15); c = Vector3(at.x + sin(a) * r, _me.y, at.z + cos(a) * r)
		if not c.is_finite(): continue
		var o := Vector3(c.x - tie[0].x, 0.0, c.z - tie[0].z); if i > 1 and o.length() > tie[1]: o = o.limit_length(tie[1] * rng.randf_range(0.6, 0.95)); c = Vector3(tie[0].x + o.x, c.y, tie[0].z + o.z)
		c = _bounds(c); c.y = _level(c.x, c.z, _me.y if not _deep else lerpf(at.y, _me.y, 0.4) + rng.randf_range(-3.0, 3.0)); if not stands(c) or absf(c.y - _me.y) > 7.0: continue
		var d := _flat(c, at); var s := -absf(d - R) / maxf(R, 3.0) * 1.3 - _me.distance_to(c) * 0.045
		if d > hi: s -= 2.5
		if d < lo: s -= 1.5
		if i == 0: s += 0.35 if stale else 1.1
		s -= maxf(o.length() - tie[1], 0.0) * 0.4
		if L.is_finite():
			var q := Vector3(c.x - L.x, 0.0, c.z - L.z); var al := q.dot(lane); if al > 0.5 and al < ll and (q - lane * al).length() < 1.7: s -= 2.2      # never between somebody and what they shoot at
			if q.length() < 2.2: s -= 1.2
			if tgt.boss: s -= maxf(APART - q.length(), 0.0) / APART * 1.2      # one attack should not get both
			if _low: s -= maxf(q.length() - 7.0, 0.0) * 0.1
		for e in _foes: if e != tgt or _far > 7.0: var n: float = _flat(c, e.position) - e.rad; if n < 6.0: s -= (6.0 - n) / 6.0 * (1.3 if _low else 0.8)
		for z in Combat.I.zones: if z.c.get("team", 0) == 1 and z.kind in ["fire", "tox", "ice"] and _flat(c, z.pos) < z.r + 0.5: s -= 3.0
		for e in _calm_ones:
			if not _alive(e): continue
			var u := Vector2(at.x - c.x, at.z - c.z).normalized(); var w := Vector2(e.position.x - c.x, e.position.z - c.z); var al := w.dot(u); if al > 0.0 and al < _far * 1.3 + 6.0 and absf(w.x * u.y - w.y * u.x) < 2.2 + al * 0.13: s -= 2.0      # they sleep in the line of fire
			if w.length() < 13.0: s -= 1.0
		l.append([s, c])
	l.sort_custom(func(a, b): return a[0] > b[0])
	for q in l.slice(0, 3):
		if q[0] <= bs: break
		var s: float = q[0]; if not _through and not Combat.I._ray(q[1] + Vector3.UP * 1.45, at, 1).is_empty(): s -= 2.0
		if s > bs: bs = s; best = q[1]
	if best.is_finite() and (not _spot.is_finite() or best.distance_to(_spot) > 0.5): _spot = best; _spot_t = _t; _settled = false
	elif not best.is_finite(): _spot = Vector3.INF
	_spot_for = tgt

# ------------------------------------------------------------------ what it is about
var _want := Vector3.INF; var _near := 0.6; var _run := false; var _settled := false; var _quiet := false      # _quiet: does not shoot unless it has to
var _loiter := Vector3.INF; var _loiter_t := 0.0; var _side := 1.0; var _wayside := 0.0
func _go(p: Vector3, near: float, run: bool, what: String) -> void:
	if _want.is_finite() and p.is_finite() and _want.distance_to(p) > 1.5: _settled = false
	_want = p; _near = near; _run = run; why = what

func _travels() -> bool: return (_away or _behind) and _boss == null and _goal.is_empty() and not Waves.I.on() and _ord.get("k", "") in ["", "follow", "free"] and _eid == 0
func _intent(m: Mate, dt: float) -> void:
	var k: String = _ord.get("k", ""); var home: Vector3 = lead.global_position if lead else _me; var gap := _me.distance_to(home); _quiet = false; var on := tgt.type if tgt else ""
	if pal != null and (_brave or m.help_t > 0.0) and _chore != "carry it away": _rescue(m); return
	if m.rig and Emote.dances(m.rig.act) and tgt == null and pal == null and _foes.is_empty() and _heard_t < 0.0 and gap < 9.0 and (_ord.is_empty() or _t - _ord_t > m.rig.act_t and k in ["follow", "hold", "free"]): _go(Vector3.INF, 0.6, false, "dance"); return      # the first step would end it
	if _low and pal == null and k != "goto" and not _foes.is_empty() and not (gap > 14.0 and _travels()): if _flee(home): return
	if _errand.is_finite(): _go(_errand, 1.0, true, _chore); return
	if _medic(m, k): return
	if _travels() and gap > 5.0: _quiet = gap > 14.0; _go(_beside(), 1.4, true, "keep up"); return      # it shoots on the way, unless it has fallen behind: nobody sprints and shoots
	if not k in ["retreat", "goto"] and _kite(): return
	match k:
		"retreat": _quiet = true; _go(_beside(), 1.2, gap > 5.0, "retreat"); return
		"goto": _go(_at, 1.4, _me.distance_to(_at) > 7.0, "go there"); return
		"boss": if _at.is_finite() and (_me.distance_to(_at) > 3.0 and tgt == null or _me.distance_to(_at) > LEASH.boss): _go(_at, 1.4, _me.distance_to(_at) > 9.0, "to the beacon"); return
		"attack": if _spot.is_finite(): _go(_spot, 0.9, _me.distance_to(_spot) > 12.0, "attack " + on); return
	var tie := _tether(); var off := _me.distance_to(tie[0])
	if tgt != null and _spot.is_finite():
		var far: float = tie[1] + (9.0 if k in ["", "free"] else 4.0)
		if off > far: _go(tie[0], maxf(tie[1] * 0.5, 2.0), true, "back to my place" if k != "" else "keep up")
		else: _go(_spot, 0.9, _me.distance_to(_spot) > 13.0, ("wait for help: " if pal != null else "fight ") + on)
		return
	if pal != null: _go(pal.global_position, 7.0, off > 10.0, "wait for a chance"); return
	if k == "hold": _go(_at, 1.0, off > 8.0, "hold"); return
	if k == "boss" and _at.is_finite(): _go(_at, 1.4, false, "wait for the boss"); return
	if k == "rescue": _go(_beside(), 0.9, gap > 7.0, "cover"); return
	if not _goal.is_empty() or _boss and _boss.seal == "visit": _go(tie[0], maxf(tie[1] * 0.45, 1.5), off > 9.0, "goal " + _goal.get("k", "seal")); return
	_stroll(dt, gap)

func _medic(m: Mate, k: String) -> bool:
	## What mends lies where it stood when it was cast. So it has to go to whoever needs it.
	if lead == null or lead.down or k in ["goto", "hold", "attack"] or _peril > 0.6: return false
	for i in mini(m.powers.size(), 2):
		var u := _uses[i]; if u.is_empty() or u.for != "friend" or not u.heals or _rest[i] or _wait(i) or lead.hp > lead.max_hp * 0.6: continue
		_go(lead.global_position, maxf(u.near * 0.6, 1.4), true, "mend " + str(lead.pname)); return true
	return false

var _off_t := 0.0; var _off_to := Vector3.INF; var _off_way := Vector3.ZERO
func _flee(home: Vector3) -> bool:
	## Hurt: away from whoever is close, towards the others. Not when nobody is close.
	var l := []; for e in _foes: if _flat(e.position, _me) - e.rad < (13.0 if not e.boss else OFF): l.append(e)
	if l.is_empty() or not _back_off(l, home, 60.0): return false
	_go(_off_to, 0.8, true, "hurt, get away"); return true

var _kite_t := 0.0
func _kite() -> bool:
	## Somebody with claws comes closer, and it would rather shoot: backwards, in time.
	if _far < 8.0 or tgt == null: return false
	if _t < _kite_t: return false
	if _off_to.is_finite() and _t - _off_t < 0.25 and why.contains("keep off") and _flat(_off_to, _me) > 1.0: _go(_off_to, 0.6, true, "keep off " + tgt.type); return true
	var l := []; var near := false
	for e in _foes:
		if e.target != _m or e.frozen or e.stun > 0.4 or not e.def.ai in ["leap", "bomb", "tank"] or float(e.def.rng[0]) > 1.0: continue
		var d: float = _flat(e.position, _me) - e.rad; if d < 10.0: l.append(e); near = near or d < (6.5 if e.def.ai != "tank" else 4.5)
	if not near and (l.is_empty() or _t - _off_t > 0.7): _kite_t = _t + 0.1; return false
	var tie := _tether(); if not _back_off(l, tie[0], tie[1] + 3.0): return false
	_go(_off_to, 0.6, true, "keep off " + tgt.type); return true

func _back_off(l: Array, home: Vector3, r: float) -> bool:
	## The way on which none of them gets close. It looks again three times a second.
	if _off_to.is_finite() and _t - _off_t < 0.3 and _flat(_off_to, _me) > 1.0: return true
	var best := INF; var to := Vector3.INF; var way := Vector3.ZERO
	for i in 12:
		var u := Vector3(sin(i * TAU / 12.0), 0.0, cos(i * TAU / 12.0)); var p := _bounds(_me + u * 6.5); p.y = _level(p.x, p.z, _me.y); if absf(p.y - _me.y) > 3.5: continue
		var s := _ground(p.x, p.z) * 1.5 + _ground(_me.x + u.x * 3.0, _me.z + u.z * 3.0) + maxf(_flat(p, home) - minf(r, 9.0), 0.0) * 0.07 + maxf(_flat(p, home) - r, 0.0) * 0.5 - u.dot(_off_way) * 0.45
		for e in l:
			var o: Vector3 = e.position - _me; o.y = 0.0; var near: float = (o - u * clampf(o.dot(u), 0.0, 6.5)).length() - e.rad; s += maxf((10.0 if not e.boss else OFF + 6.0) - (_flat(p, e.position) - e.rad), 0.0) * 0.14 + maxf(4.0 - near, 0.0) * 0.3
		if s < best: best = s; to = p; way = u
	if not to.is_finite(): return false
	_off_to = to; _off_way = way; _off_t = _t; return true

var _by_o := Vector3.ZERO; var _by_t := -1.0
func _beside() -> Vector3:
	if lead == null: return _me
	if _t - _by_t > 0.15 or _t < _by_t: _by_t = _t; _by_o = _beside_now() - lead.global_position
	return lead.global_position + _by_o
func _beside_now() -> Vector3:
	## A place right next to whoever it goes with: a little behind, on the side where it is already.
	if lead == null: return _me
	var f := facing(lead); f.y = 0.0; f = f.normalized(); var r := f.cross(Vector3.UP); var L := lead.global_position; var o: Vector3 = _me - L; if absf(o.dot(r)) > 0.8: _side = signf(o.dot(r))
	for s in [_side, -_side, 0.0]:
		var p: Vector3 = L + r * s * 2.5 - f * (1.4 if s != 0.0 else 2.8) + _pace(lead) * 0.3; p.y = _level(p.x, p.z, L.y)
		if stands(p) and absf(p.y - L.y) < 3.0: return p
	return L - f * 1.6

func _stroll(dt: float, gap: float) -> void:
	## Nothing to do: keep up with whoever it goes with, and otherwise potter around near them. Never in their face, never in their view.
	if lead == null: _go(Vector3.INF, 0.6, false, "alone"); return
	var L := lead.global_position; var v := _pace(lead); var o := _me - L; o.y = 0.0; var f := facing(lead); f.y = 0.0; f = f.normalized()
	if v.length() > 2.5 or gap > (7.5 if _ord.get("k", "") != "free" else 11.0):
		_loiter = Vector3.INF
		if gap < 4.5 and v.length() > 2.5 and o.dot(f) < 1.0 and v.length() < 6.0: _go(_beside(), 1.6, false, "walk along"); return
		_go(_beside(), 1.4, gap > 7.0 or v.length() > 9.0, "keep up"); return
	var inway := o.length() < 10.0 and o.dot(f) > 0.6 and (o - f * o.dot(f)).length() < 1.5 + o.dot(f) * 0.12; _wayside = _wayside + dt if inway or o.length() < 1.4 else 0.0
	_loiter_t -= dt
	if not _loiter.is_finite() or _loiter_t <= 0.0 or _wayside > 0.45 or _loiter.distance_to(L) > 7.0:
		_wayside = 0.0; _loiter_t = rng.randf_range(4.5, 10.0); _loiter = _beside()
		for _i in 6:
			var a := atan2(f.x, f.z) + rng.randf_range(0.9, TAU - 0.9); var p := L + Vector3(sin(a), 0.0, cos(a)) * rng.randf_range(2.4, 5.2); p.y = _level(p.x, p.z, L.y)
			if stands(p) and absf(p.y - L.y) < 2.0: _loiter = p; break
	_go(_loiter, 0.8, false, "look around")

# ------------------------------------------------------------------ picking somebody up
var _brave := false; var _wait_t := 0.0; var _pal_at := 0.0
func _fallen(m: Mate) -> void:
	## Who is down, and is it wise to go there now?
	var best: Node3D = null; var bd := INF; var k: String = _ord.get("k", "")
	for p in _humans + _others:
		if not p.down: continue
		var d: float = p.global_position.distance_to(_ord.at if k == "rescue" and _ord.at.is_finite() else _me) - (12.0 if p in _humans else 0.0) - (6.0 if p == pal else 0.0)
		if d > (90.0 if k != "hold" else 24.0) or not Geo.together(p.global_position, _me): continue
		if d < bd: bd = d; best = p
	if best != pal: pal = best; _wait_t = 0.0; _brave = false; _pal_at = _t
	if pal == null: _wait_t = 0.0; _brave = false; return
	if _t - _pal_at < 0.35: return      # it takes a moment to see it
	_wait_t += 0.19; var hp: float = m.hp / maxf(m.max_hp, 1.0)
	var dare := 0.2 + hp * 0.75 + (0.3 if k == "rescue" else 0.0) + minf(_wait_t * 0.03, 0.45) + (0.35 if m.help_t > 0.3 else 0.0); var r := risk(pal.global_position)
	_brave = r < dare + (0.15 if _brave else 0.0) or hp > 0.55 or hp > 0.3 and (k == "rescue" or _boss != null)

func risk(p: Vector3) -> float:
	## What it would mean to stand there for two seconds: 0 is a quiet place, from 1 on it is likely the end.
	var r := 0.0
	for e in _foes:
		var d: float = _flat(e.position, p) - e.rad
		if e.boss: r += 0.3 if d < 16.0 else 0.12
		elif d < 12.0: r += (0.13 + 0.09 * e.rank + (0.12 if e.def.ai == "bomb" else 0.0)) * (1.0 if d < 7.0 else 0.6)
	for t in Combat.I.teles: if t.has("dmg") and t.has("r") and t.c.team == 1 and _flat(t.pos, p) < t.r + 1.0 and t.dur - t.t < 1.8: r += 0.3
	for z in Combat.I.zones: if z.c.get("team", 0) == 1 and z.kind in ["fire", "tox", "ice"] and _flat(z.pos, p) < z.r: r += 0.3
	return r

var _hold_t := 0.0
func _rescue(m: Mate) -> void:
	var p := pal.global_position; var r := Team.aid_r(m); var d := _me.distance_to(p)
	if m.help_t <= 0.0 and d < 7.0 and d > r - 0.4 and _busy() and _toll < ENTER and _t - _hold_t < (3.0 if _toll > 0.0 else 7.0): _go(p, 5.0, false, "wait for a chance"); return      # not into this one. The next moment is better
	elif d >= 7.0 or _toll >= ENTER: _hold_t = _t
	_go(p, 0.9, d > 6.0, "pick up " + str(pal.pname))      # right beside them: a blow pushes it away, and not out of reach
	if d < r - 0.25: _out.help = true; why = "help " + str(pal.pname)
	elif (_boss or _foes.size() > 1) and d > 6.5 and d < 30.0 and m.dashes >= 1.0 and _dash_cd <= 0.0 and m.is_on_floor() and not _hush() and absf(p.y - _me.y) < 3.0:      # nothing can touch it on the way
		var w := p - _me; w.y = 0.0; w = w.normalized(); if _ground(_me.x + w.x * DASH, _me.z + w.z * DASH) < 0.5 and Combat.I._ray(_me + Vector3.UP * 0.9, _me + Vector3.UP * 0.9 + w * (DASH - 1.0), 1).is_empty(): _out.dash = w; _dash_cd = 0.6; why = "dash, " + why

# ------------------------------------------------------------------ orders
var _ord := {}                 # what it was told, once it has understood it
var _at := Vector3.INF; var _eid := 0
var _heard := {}; var _heard_t := -1.0; var _ord_t := 0.0; var _best_d := INF; var _slow := 0.0; var _blind := 0.0; var _last := Vector3.INF; var _said := false; var _arrived := false; var _saved := false; var _calm := 0.0; var _tick := 0.0

func _plain(o: Dictionary) -> bool: return o.get("k", "") in ["", "follow"] and int(o.get("by", 0)) == 0      # nobody has told it anything
func _hear(m: Mate) -> void:
	var o := m.orders
	if not is_same(o, _heard) and (o != _heard or not _plain(o)):      # the same words once more are an order once more
		_heard = o; _heard_t = _t if not _plain(o) else -1.0; _ord = {}; _at = Vector3.INF; _eid = 0; _loiter = Vector3.INF; _spot = Vector3.INF; _settled = false
		if _heard_t < 0.0: return
	if _heard_t >= 0.0 and _t - _heard_t > 0.22:      # nobody answers before the other one has finished
		_heard_t = -1.0; _ord = o; _ord_t = _t; _best_d = INF; _slow = 0.0; _blind = 0.0; _last = Vector3.INF; _said = false; _arrived = false; _saved = false; _calm = 0.0; m.say("ack_" + str(o.k)); _begin(m)
	if _ord.is_empty(): return
	var dt := _t - _tick if _t - _tick < 0.5 else 0.0; _tick = _t
	if not m.down: _follow_up(m, dt)

func _cant(m: Mate, k: String) -> void: m.say("cant_" + str(_ord.k), [WHY[k]]); _default(m)
func _did(m: Mate) -> void: m.say("done_" + str(_ord.k)); _default(m)
func _default(m: Mate) -> void:
	## Back to what it does by itself: go along and help.
	_ord = {}; _at = Vector3.INF; _eid = 0; _spot = Vector3.INF; _settled = false; _now(m, {"k": "follow", "at": Vector3.INF, "eid": 0, "by": 0})
func _now(m: Mate, o: Dictionary) -> void: m.orders = o; _heard = o; if Mates.I: Mates.I.tell()      # it is written over its head, for everybody

func _begin(m: Mate) -> void:
	_look_t = 0.0; _notice(m); _pick_t = 0.0; var at: Vector3 = _ord.get("at", Vector3.INF); var e: Enemy = Enemies.I.by_id.get(int(_ord.get("eid", 0)))
	match _ord.k:
		"hold", "goto":
			if not at.is_finite() and _ord.k == "goto": _cant(m, "point"); return
			if not at.is_finite(): _at = _me; return
			if at.distance_to(_me) > LONG or not Geo.together(at + Vector3.UP, _me + Vector3.UP): _cant(m, "far"); return
			_at = _room(at, 5.0); if not _at.is_finite(): _cant(m, "spot")
		"attack":
			if not _alive(e) and at.is_finite():
				var bd := 14.0; e = null
				for q in Enemies.I.units: if not q.dead: var d: float = q.center().distance_to(at) - q.rad; if d < bd and (not q.is_dummy() or d < 3.0): bd = d; e = q
			if not _alive(e): _cant(m, "none"); return
			if e.position.distance_to(_me) > LONG: _cant(m, "far"); return
			_eid = e.eid; _last = e.position
		"retreat": if lead == null: _cant(m, "lone")
		"rescue": if lead == null and pal == null: _cant(m, "lone")
		"boss":
			if _alive(e) and e.boss or _boss: _eid = e.eid if _alive(e) else _boss.eid; _last = Enemies.I.by_id[_eid].position      # it is here already, so everything at it
			else: _to_beacon(m, at)

func _room(at: Vector3, r: float) -> Vector3:
	## The nearest place to stand around there.
	for i in 22:
		var a := i * 2.4; var q := at + Vector3(cos(a), 0.0, sin(a)) * r * sqrt(i / 21.0); q.y = _level(q.x, q.z, at.y + 0.5); if stands(q) and absf(q.y - at.y) < 5.0: return q
	return Vector3.INF

func _to_beacon(m: Mate, at: Vector3) -> void:
	if Floors.endless(): _cant(m, "waves"); return
	var L: Vector3 = at if at.is_finite() else (lead.global_position if lead else _me); var best := {}; var bd := LONG if not at.is_finite() else 20.0
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; if d.t != "beacon" or Game.boss_locked(d.boss) or Game.bosses_down.has(d.boss) or not Geo.together(d.p + Vector3.UP, _me + Vector3.UP): continue
		var q: float = d.p.distance_to(L); if q < bd: bd = q; best = d
	if best.is_empty(): _cant(m, "beacon"); return
	if best.p.distance_to(_me) > LONG: _cant(m, "far"); return
	var o := (lead.global_position if lead else _me) - best.p as Vector3; o.y = 0.0; o = o.normalized() if o.length() > 1.0 else Vector3.BACK
	for a in [0.6, -0.6, 1.2, -1.2, 2.0, -2.0, 3.0]: _at = _room(best.p + o.rotated(Vector3.UP, a) * 6.5, 2.5); if _at.is_finite(): return      # beside it, not in the way of whoever wants to press the button
	_cant(m, "spot")

func _follow_up(m: Mate, dt: float) -> void:
	## Is it done, or will it never be? Either way it says so and goes back to its own ways.
	var L: Vector3 = lead.global_position if lead else _me
	match _ord.k:
		"goto":
			var d := _me.distance_to(_at)
			if _flat(_me, _at) < 2.2 and absf(_me.y - _at.y) < 3.0: m.say("done_goto"); _now(m, {"k": "hold", "at": _at, "eid": 0, "by": _ord.get("by", 0), "who": _ord.get("who", "")}); _ord = m.orders; _ord_t = _t; _best_d = INF; _slow = 0.0; return      # and there it stays
			if d < _best_d - 0.6: _best_d = d; _slow = 0.0
			else: _slow += dt
			if _slow > 5.0 or d > _best_d + 14.0: _cant(m, "way")
		"hold":
			if _at.distance_to(L) > 110.0 or not Geo.together(_at, L) or Waves.I.on() and not Waves.inside(_at): _cant(m, "gone"); return
			var d := _me.distance_to(_at); if d < maxf(_best_d - 0.6, 3.0) or pal != null: _best_d = d; _slow = 0.0
			else: _slow += dt
			if _slow > 6.0: _cant(m, "way")
		"attack":
			var e: Enemy = Enemies.I.by_id.get(_eid)
			if not _alive(e):
				if _near_us(_last): _did(m)
				else: _cant(m, "away")
				return
			_last = e.position
			if e.position.distance_to(L) > LONG: _cant(m, "away"); return
			_blind = 0.0 if tgt == e and _open or _through else _blind + dt; if _blind > 9.0: _cant(m, "wall")
		"rescue":
			if pal != null:
				_saved = true; _calm = 0.0
				if not _brave and _wait_t > 5.0 and not _said: _said = true; m.say("cant_rescue", [WHY.mob])      # it still looks for a chance
			elif _saved: _did(m)
			else:
				_calm = 0.0 if not _foes.is_empty() else _calm + dt; if _t - _ord_t > COVER_T or _calm > 8.0: _did(m)
		"retreat":
			if lead == null: _cant(m, "lone"); return
			if not _arrived:
				var d := _me.distance_to(L)
				if d < 5.5: _arrived = true; _ord_t = _t; m.say("done_retreat")
				elif d < _best_d - 0.6: _best_d = d; _slow = 0.0
				else: _slow += dt; if _slow > 9.0: _cant(m, "way")
			elif _t - _ord_t > 7.0: _default(m)
		"boss":
			if _eid != 0:
				if Enemies.I.by_id.has(_eid): _last = Enemies.I.by_id[_eid].position
				elif _near_us(_last): _did(m)
				else: _cant(m, "away")
				return
			if _boss: _default(m); return      # it begins
			var d := _me.distance_to(_at)
			if not _arrived:
				if d < 3.2: _arrived = true; m.say("done_boss")
				elif d < _best_d - 0.6: _best_d = d; _slow = 0.0
				else: _slow += dt; if _slow > 8.0: _cant(m, "way")
			if _at.is_finite() and _at.distance_to(L) > LONG + 40.0: _cant(m, "gone")
func _near_us(p: Vector3) -> bool: return p.is_finite() and (_me.distance_to(p) < 130.0 or lead and lead.global_position.distance_to(p) < 130.0)      # monsters only leave when everybody is further away than that

# ------------------------------------------------------------------ hands
## What each hand would fire next: how it flies, from where it is any good, and what it needs.
var _hands := [{}, {}]; var _keys := [0, 0]; var _rest := [false, false]; var _best := 11.0; var _far := 24.0; var _through := false; var _main := 0; var _main_t := 0.0
const AIDS := ["heal", "shield", "slow", "veil", "bottle", "leave", "cheer", "totem"]
const NEVER := ["blink", "tele", "wxask", "lift", "wall", "portal", "grapple", "decoy"]      # what moves it around, or needs a plan
const HERE := ["boom", "popcorn", "zone", "mine", "well", "cloud", "stars", "half", "domain", "aura"]
const SET := ["helper", "nest", "sentry", "drone", "bones", "again", "crowdfund", "course"]
const CALL := {"orbital": 1.0, "meteor": 0.8, "site": 0.7, "micro": 0.5, "flyover": 0.6}      # comes down where you point, so many seconds later

static func profile(d: Dictionary, m: Dictionary, pot: Dictionary, up := 1.0) -> Dictionary:
	## How one shot behaves. use: "fly", "ray", "arm", "call", "here", "set", "aid" or "no".
	var k: String = d.kind; var fl := int(m.get("fl", 0)) | int(d.get("fl", 0)); var s: float = d.s * m.get("smul", 1.0) * pot.get("speed", 1.0); var life: float = maxf(d.l * m.get("lmul", 1.0), 0.02); var xr: float = d.x + m.get("expl", 0.0)
	var p := {"id": d.id, "kind": k, "use": "fly", "s": s, "g": (d.g + m.get("grav", 0.0)) * 24.0 * up, "life": life, "xr": xr, "acc": fl & Mods.F_ACCEL != 0, "dec": fl & Mods.F_DECEL != 0, "phase": fl & Mods.F_PHASE != 0, "home": d.home + m.get("home", 0.0), "wait": 0.0,
		"tol": deg_to_rad(clampf(d.sp + m.get("spread", 0.0) + pot.get("spread", 0.0), 0.0, 40.0)) * 0.35, "far": 30.0, "best": 11.0}
	if d.has("reach"): p.use = "arm"; p.far = d.reach * (1.0 + m.get("reach", 0.0)) if k != "lunge" else 9.0
	elif k in NEVER: p.use = "no"
	elif k in AIDS: p.use = "aid"; p.far = maxf(d.get("r", 3.0), 3.0)
	elif k in ["laser", "zap", "charge"]: p.use = "ray"; p.far = life if k != "charge" else float(d.far)
	elif k == "cone": p.use = "ray"; p.far = float(d.far)
	elif CALL.has(k): p.use = "call"; p.far = 45.0 if k != "micro" else 36.0; p.wait = float(d.get("wait", CALL[k]))
	elif k in HERE or fl & Mods.F_ORBIT: p.use = "here"; p.far = maxf(maxf(xr, d.r if k != "aura" else 7.0), float(d.get("far", 0.0))) * 0.8 if fl & Mods.F_ORBIT == 0 else 3.6
	elif k in SET: p.use = "set"; p.far = minf(float(d.get("far", 24.0)), 28.0)
	else:
		if p.dec: p.far = s / 3.2 + 4.0 * life
		elif p.acc: p.far = s / 1.6 * (exp(1.6 * minf(life, 2.0)) - 1.0)
		else: p.far = s * life
		if fl & Mods.F_BOOMER: p.far *= 0.42
		if k == "roll": p.g = 0.0; p.far = 26.0
		elif p.g > 2.0: p.far = minf(p.far, s * s / p.g * 0.9)
		if p.home > 5.0: p.far *= 0.75
		p.far = minf(p.far, 48.0)
	p.best = clampf(p.far * 0.55, 2.2, 15.0) if p.use != "arm" else maxf(p.far * 0.55, 1.6)
	if xr > 4.0 and p.use == "fly": p.best = maxf(p.best, minf(8.0, p.far * 0.8))
	if d.has("stretch"): p.best = minf(24.0, p.far * 0.8)
	if fl & Mods.F_NEAR: p.best = minf(p.best, 4.3)
	return p

func _read(pw: Power) -> Dictionary:
	var up := pw.upcoming(); var l: Array = up[1]; if l.is_empty(): l = range(pw.slots.size()).filter(func(i): return pw.slots[i] != "" and not pw.spent(i))
	var m := {}; for g in Mods.gifts(pw.pot): Mods.merge(m, Mods.get_mod(g).get("m", {}))
	var best := {}; var bw := -1.0; var bm := {}      # several leave at once: aim for the one that does the most
	for i in l:
		var c := pw.card(i)
		if Mods.is_shot(c): var w: float = float(c.get("d", 0.0)) + float(c.get("xd", 0.0)) * 0.7 + (0.0 if c.get("kind", "") in NEVER + AIDS else 1.0); if w > bw: bw = w; best = c; bm = m.duplicate()
		elif c.get("m", {}) is Dictionary and not c.get("m", {}).is_empty(): Mods.merge(m, c.m)
	if best.is_empty(): return {}
	var p := profile(best, bm, pw.pot, Daily.grav(Weather.I.at(_me).get("grav", 1.0))); p["need"] = minf(float(up[0]) if up[0] > 0.0 else best.mana + 2.0, pw.pot.mana); return p

var _uses: Array[Dictionary] = [{}, {}]; var _use_key := [0, 0]; var _cast_at := [-99.0, -99.0]; var _pool := [0.0, 0.0]
func _purpose(m: Mate, i: int) -> Dictionary:
	## What this hand is for, as MateKit wrote it down ("for", "again", "near"), or as far as it can be told from its modules.
	var pw: Power = m.powers[i]; var u := {"for": "foe", "again": 0.0, "near": 0.0, "wide": 0.0, "heals": false}; var big := 1.0; var long := 1.0
	for s in pw.slots:
		if s == "": continue
		var d := pw.word_of(s); if not Mods.is_shot(d): big *= d.get("m", {}).get("size", 1.0); long *= d.get("m", {}).get("lmul", 1.0); continue
		var stays := 0.0; var kind: String = d.kind; u.wide = maxf(u.wide, d.x * big); u.heals = u.heals or kind == "heal"
		if kind in ["heal", "totem", "cheer"]: u.for = "friend"; u.near = d.get("r", 7.0) * big * 0.8; stays = d.l * long
		elif kind == "shield": u.for = "ward"; u.near = d.r * big * 0.8; stays = d.l * long
		elif kind in ["well", "slow"]: stays = d.l * long
		elif int(d.get("fl", 0)) & Mods.F_FREEZE: stays = 4.4      # half of the time: they are there to be fought, not to stand still
		elif d.x > 0.0 and d.get("aff", {}).has("rooted"): stays = d.aff.rooted * 1.5
		if stays > 0.0 and u.for == "foe": u.for = "pack"
		u.again = maxf(u.again, stays)
	var l = m.kit.get("powers", []); if l is Array and i < l.size() and l[i] is Dictionary and l[i].get("use") is Dictionary: for k in ["for", "again", "near", "wide"]: if typeof(l[i].use.get(k)) == typeof(u[k]): u[k] = l[i].use[k]
	return u
func _wait(i: int) -> bool: return _m.again[i] > 0.0 or _t - _cast_at[i] < maxf(_uses[i].again, 0.3)
func _pays(i: int) -> bool:
	## Is it the moment for something that lasts, or that is meant for several?
	var u := _uses[i]; if u.again <= 0.0: return true
	if _wait(i): return false      # what it left is still there. More of it would keep them frozen for ever
	if u.for != "pack" or tgt == null or tgt.boss or tgt.elite >= 0: return true
	var n := 0; for e in _foes: if _alive(e) and _part(e).distance_to(_part(tgt)) < u.wide + 1.5: n += 1
	return n >= 2 or tgt.target != null and is_instance_valid(tgt.target) and tgt.position.distance_to(tgt.target.global_position) < 7.0

func _look_at_hands(m: Mate) -> void:
	## Only when something has changed: after a cast the next one may be of another kind.
	var new := false
	for i in mini(m.powers.size(), 2):
		var was: float = _pool[i]; var mana: float = m.powers[i].mana; _pool[i] = mana; if mana < was - 0.5: _cast_at[i] = _t
		var id := hash([m.powers[i].get_instance_id(), m.powers[i].slots]) if mana < was - 0.5 or _uses[i].is_empty() or _pick_t <= 0.0 else _use_key[i] as int; if id != _use_key[i] or _uses[i].is_empty(): _use_key[i] = id; _uses[i] = _purpose(m, i); _keys[i] = 0
	for i in mini(m.powers.size(), 2):
		var pw: Power = m.powers[i]; var key := hash([pw.deck.size(), pw.slots.size(), pw.discard.size(), pw.pot.mana]); if key == _keys[i] and not _hands[i].is_empty(): continue
		_keys[i] = key; _hands[i] = _read(pw); new = true
	if not new: return
	var best := 0.0; var far := 0.0; var w := 0.0; _through = false
	for i in 2:
		var h: Dictionary = _hands[i]; if h.is_empty() or h.use in ["no", "aid"] or _uses[i].for in ["friend", "ward"]: continue
		var k := 0.35 if _rest[i] or h.use in ["set", "here"] and w > 0.0 else 1.0; _soft[i] = lerpf(_soft[i], h.best, 0.3) if _soft[i] > 0.0 else h.best; _reach[i] = lerpf(_reach[i], h.far, 0.3) if _reach[i] > 0.0 else h.far
		best += _soft[i] * k; far = maxf(far, _reach[i]); w += k; _through = _through or h.phase
	if w > 0.0: _best = best / w; _far = maxf(far, 2.5)
var _soft := [0.0, 0.0]; var _reach := [0.0, 0.0]      # averages over the row, or it would walk to and fro between two kinds of shots

# ------------------------------------------------------------------ aim
var _dir := Vector3.FORWARD; var _seen := 0.0; var _tv := Vector3.ZERO; var _tp := Vector3.INF; var _open := false; var _open_t := 0.0; var _ex := 0.0; var _ey := 0.0; var _guess := 1.0; var _glance := 0.0; var _glance_t := 5.0
func _hand_off() -> void: _guess = 1.0 + rng.randf_range(-1.0, 0.6) * skill.lead; _open_t = 0.0

static func flight(p: Dictionary, d: float) -> float:
	## Seconds until it has come that far, or INF.
	if p.s < 1.0: return INF
	if p.acc: return log(1.0 + 1.6 * d / p.s) / 1.6
	if p.dec: var q: float = p.s / 3.2; return -log(1.0 - d / q) / 3.2 if d < q * 0.92 else 0.8 + (d - q * 0.92) / 4.0
	return d / p.s

static func solve(p: Dictionary, from: Vector3, at: Vector3, v: Vector3) -> Array:
	## [which way to throw it, how long it takes] so that it meets somebody who is at a place and going on at that speed. Nothing when it cannot get there.
	if p.use == "ray" or p.use == "arm" or p.use == "here" or p.use == "set": return [(at - from).normalized(), 0.0]
	if p.use == "call": return [(at + v * p.wait - from).normalized(), p.wait]
	var q := at; var t := 0.0
	for _i in 3:
		t = flight(p, from.distance_to(q)); if t == INF: return []
		q = at + v * minf(t, 1.6)
	if t > p.life * 1.05: return []
	var o := q - from; if absf(p.g) < 0.5: return [o.normalized(), t]
	var x := Vector2(o.x, o.z).length(); if x < 0.3: return [o.normalized(), t]
	var vv: float = p.s * p.s; var g: float = p.g; var disc := vv * vv - g * (g * x * x + 2.0 * o.y * vv); if disc < 0.0: return []
	var a := atan2(vv - sqrt(disc), g * x); return [(Vector3(o.x, 0.0, o.z) / x * cos(a) + Vector3.UP * sin(a)).normalized(), x / maxf(p.s * cos(a), 0.1)]

var _half := false; var _ways := [[], []]; var _ways_for: Enemy = null; var _shy := false
func _aim(m: Mate, dt: float) -> void:
	_half = not _half or tgt != _ways_for; if _half: _look_at_hands(m)      # the sums are done every other frame, the hand moves in each
	var eye := _me + Vector3.UP * 1.37; var want := Vector3.ZERO; var dist := 20.0; var fast: float = skill.turn; var fire := [false, false]
	if tgt != null and _alive(tgt):
		var at := _part(tgt)
		if _tp.is_finite():
			var v := (at - _tp) / maxf(dt, 0.001)
			if (at - _tp).length() > 2.5: _tv = Vector3.ZERO; _seen = _t - skill.react * 0.5      # it is suddenly somewhere else
			else: _tv = _tv.lerp(v, 1.0 - exp(-dt / 0.16))
		_tp = at; _open_t -= dt; if _open_t <= 0.0: _open_t = 0.17; _open = _sees(tgt)
		var hold: bool = _out.help or _mute or _quiet and (_flat(_me, at) > 7.5 or lead != null and _me.distance_to(lead.global_position) > 6.0) or tgt.boss and (tgt.shell_t > 0.0 or tgt.intro > 0.0 or _talks(tgt)) or _turned_back(tgt); if _half: _ways = [[], []]; _ways_for = tgt
		var ways := _ways; dist = maxf(eye.distance_to(at), 1.0); var tv := _tv * _guess; tv.y *= 0.6 if not tgt.flying else 1.0
		for i in mini(m.powers.size(), 2) if _half else 0:
			var h: Dictionary = _hands[i]; if h.is_empty(): continue
			var pw: Power = m.powers[i]
			if _rest[i]: _rest[i] = pw.mana < minf(h.need * 3.0, pw.pot.mana * 0.7)
			elif pw.mana < h.need and pw.pot.regen < h.need * 3.0: _rest[i] = true      # rather a pause than one shot every other second: a rested pool fills twice as fast
			if h.use in ["no", "aid"] or _uses[i].for in ["friend", "ward"] or _gap(h, at) > h.far or not _pays(i): continue
			var low: Vector3 = at if h.xr < 1.5 or tgt.flying or tgt.half < 0.6 else at - Vector3.UP * tgt.half * 0.45; ways[i] = solve(h, eye, low, tv)
		_main_t -= dt
		if _main_t <= 0.0 or ways[_main].is_empty() or _rest[_main]:
			var was := _main; var s := [_worth(m, 0, ways[0]), _worth(m, 1, ways[1])]; _main = 1 if s[1] > s[0] else 0; if was != _main: _main_t = 0.35
		want = ways[_main][0] if not ways[_main].is_empty() else (at - eye).normalized()
		var on: bool = _t - _seen > skill.react and not hold and (_open or _through) and m.look_dir().dot(_dir) > 0.8      # the body turns as well, and it fires where it looks
		if on:
			if _half: _shy = _risky(eye, dist)
			on = not _shy
		for i in 2 if on else 0:
			if ways[i].is_empty() or _rest[i]: continue
			var tol: float = atan((tgt.rad * 0.8 + 0.35 + (_hands[i].xr * 0.4 if _hands[i].use == "fly" else 0.0)) / dist) + _hands[i].tol + (0.1 if _hands[i].home > 4.0 else 0.0); if _hands[i].use in ["arm", "here", "set"]: tol = 0.6
			fire[i] = _dir.angle_to(ways[i][0]) < tol
	else: _tp = Vector3.INF; _ways_for = null
	_aids(m, fire); if _mute: fire = [false, false]
	if want == Vector3.ZERO:
		fast *= 0.42; if pal != null and _out.help: want = (pal.global_position + Vector3.UP * 0.4 - eye).normalized()
		elif lead: want = _gaze(dt, eye)
		else: want = Vector3(_dir.x, 0.0, _dir.z).normalized()
	# the hand follows, and shakes a little
	var off := _dir.angle_to(want)
	if off > 0.0005:
		var ax := _dir.cross(want); if ax.length() < 0.001: ax = Vector3.UP
		_dir = _dir.rotated(ax.normalized(), minf(off * (1.0 - exp(-dt * (17.0 if tgt else 7.0))), fast * dt)).normalized()
	var fresh := 1.0 + 1.9 * exp(-(_t - _seen) / 0.6); var sg: float = deg_to_rad(skill.err) * (fresh + _tv.length() / dist * 1.1 if tgt else 0.4); var f := exp(-dt * 2.6); var g := sqrt(1.0 - f * f) * sg
	_ex = _ex * f + rng.randfn() * g; _ey = _ey * f + rng.randfn() * g * 0.7
	var side := _dir.cross(Vector3.UP); side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	_out.look = eye + _dir.rotated(Vector3.UP, _ex).rotated(side, _ey) * dist; _out.fire = fire

func _risky(eye: Vector3, dist: float) -> bool:
	## Is somebody in front of it, or right behind them, who should not be woken?
	if tgt.boss or _calm_ones.is_empty(): return false
	var h: Dictionary = _hands[_main]; var loose: float = 0.03 + (h.get("tol", 0.0) / 0.35 * 0.8 if h.get("use", "") == "fly" else 0.0) + deg_to_rad(skill.err) * 2.5 * exp(-(_t - _seen) / 0.6); var wide: float = h.get("xr", 0.0)
	for e in _calm_ones:
		if not _alive(e): continue
		var o: Vector3 = e.center() - eye; var d := o.length(); if d > _far * 1.3 + 6.0: continue
		if o.normalized().angle_to(_dir) < atan((e.rad + 0.8) / maxf(d, 1.0)) + loose or e.center().distance_to(_part(tgt)) < wide + e.rad + 1.0:
			_blocked += 1; if _blocked % 6 == 0: _place_t = 0.0      # so it goes a few steps to the side
			return true
	return false
var _blocked := 0
func _gap(h: Dictionary, at: Vector3) -> float: return maxf((_me + Vector3.UP * 0.95).distance_to(at) - (tgt.rad if h.use in ["arm", "here", "ray"] else 0.0), 0.0)
func _worth(m: Mate, i: int, way: Array) -> float:
	## Which hand the aim should be for: one that can fire, soon, and does something from here.
	if way.is_empty() or i >= m.powers.size(): return -1.0
	var pw: Power = m.powers[i]; var h: Dictionary = _hands[i]; var s := 1.0 - (0.9 if _rest[i] else 0.0) - minf(maxf(pw.wait_cast, pw.wait_rech), 1.0) * 0.6 + (0.25 if i == _main else 0.0)
	if h.use in ["set", "here", "arm"]: s -= 0.3
	if _uses[i].again > 0.0: s += 0.5      # it only gets here when its moment has come
	if _boss and tgt == _boss and _boss.seal == "turns" and i == _main: s -= 0.6
	if h.g > 8.0 and tgt.flying: s -= 0.35
	return s
static func _talks(e: Enemy) -> bool: return (e is Persona or e is Lady) and e.safe()      # somebody of the cast says something, and nothing can hurt them meanwhile
func _turned_back(e: Enemy) -> bool:
	## A shell around it that sends everything back to whoever fired.
	if not Combat.I._mirrors: return false
	return Combat.I.zones.any(func(z): return z.mirror and z.c.team == 1 and z.pos.distance_to(e.center()) < z.r + 2.0)

func _aids(m: Mate, fire: Array) -> void:
	## What helps instead of hurting.
	var hp: float = m.hp / maxf(m.max_hp, 1.0); var busy := tgt != null and _open
	for i in mini(m.powers.size(), 2):
		var h: Dictionary = _hands[i]; var u := _uses[i]; if h.is_empty() or h.use != "aid" and not u.for in ["friend", "ward"]: continue
		fire[i] = false; if m.powers[i].mana < h.need or _wait(i): continue
		var near := func(p) -> bool: return is_instance_valid(p) and not p.down and _flat(p.global_position, _me) < maxf(u.near, 2.0)
		if u.for == "friend": fire[i] = (hp < 0.7 or _humans.any(func(p): return near.call(p) and p.hp < p.max_hp * 0.75) or _out.help and hp < 0.95) if u.heals else busy and (_flat(_me, tgt.position) < 18.0 or near.call(lead))
		elif u.for == "ward": fire[i] = _peril > 0.3 or _out.help and not _foes.is_empty() or near.call(lead) and _sh.size() >= 8 * 6 or _low and not _foes.is_empty()
		else:
			match h.kind:
				"veil", "leave", "bottle": fire[i] = _low and not _foes.is_empty()
				"slow", "cheer", "totem": fire[i] = busy and _flat(_me, tgt.position) < 16.0

func _gaze(dt: float, eye: Vector3) -> Vector3:
	## Mostly where the other one is looking, now and then at them.
	_glance_t -= dt; if _glance_t <= 0.0: _glance = 1.3; _glance_t = rng.randf_range(6.0, 13.0)
	_glance -= dt; var c := lead.global_position + Vector3.UP * 1.4
	if _glance > 0.0 and c.distance_to(eye) > 1.0: return (c - eye).normalized()
	if _want.is_finite() and not _settled and _flat(_want, _me) > 4.0: var o := _want - _me; o.y = 0.0; return o.normalized()      # it looks where it walks
	return (c + facing(lead) * 32.0 - eye).normalized()

# ------------------------------------------------------------------ what is about to hurt
## All of it as numbers in rows, for there can be hundreds of them. Costs are in quarters of its health.
##   _mk   circles that go off once: x, z, radius, when, cost
##   _bm   lanes: x, z, direction x and z, length, half width, from when, until when, cost
##   _sh   shots: x, z, speed x and z, from when and until when they are at its height, radius, cost
##   _pl   places not to be in: x, z, radius, cost
var _mk := PackedFloat32Array(); var _bm := PackedFloat32Array(); var _sh := PackedFloat32Array(); var _pl := PackedFloat32Array()
var _phase := 0; var _pause := 0.0; var _cands: Array = []; var _done := 0; var _esc: Array = []; var _esc_t := 0.0; var _peril := 0.0; var _soon := INF; var _from := Vector3.ZERO; var _v0 := Vector3.ZERO; var _grip := 95.0; var _lag := 0.05; var _quick := WALK; var _last_way := Vector2.ZERO; var _hop_t := 0.0; var _dash_cd := 0.0
var _swift := false; var _rim := 0.0; var _worst := 0.0; var _heat := 0.0; var _flung := INF; var _stay := false; var _toll := 0.0      # _stay: it gets somebody up and can take what comes. _toll: what is left of it afterwards, as a share of its health
var _lim := INF                # whatever costs more than this is no way out, so it need not be known how much more

var _mute := false; var _still := false; var _told := ""; var _told_t := 0.0; var _music := false; var _stop_t := -9.0; var _errand := Vector3.INF; var _chore := ""; var _keep := false; var _bomb_at := Vector3.INF
func _manners(m: Mate) -> void:
	## A few attacks are no matter of getting out of the way: they ask for something. What they ask is there to be seen, over somebody's head, on the
	## floor or as a word on the screen.
	_mute = false; _still = false; _keep = false; _chore = ""; _errand = Vector3.INF; _bomb_at = Vector3.INF; if not _boss is Persona or m.down: _told = ""; return
	var b := _boss
	match b.last_act:
		"bia_argue":      # it grows for as long as somebody shoots, and then it comes down. So not a word
			var o: Dictionary = b.over; _mute = o.has(m.pid) and not o[m.pid][2].is_finite()
		"bia_conga":      # not at the guests. Only while one of them is in the way
			for w: float in [0.0, 0.25, 0.5]:      # a hand stays on the trigger for a moment longer, so it looks ahead
				for f in b.near_us:
					var o: Vector3 = f[0] + f[1] * f[2] * maxf(b.bt + w - f[3], 0.0) - _me; o.y = 0.0; var far := o.length(); if far > 27.0: continue
					var a := atan2(o.x, o.z); for turned: float in [atan2(_dir.x, _dir.z), m.rig.rotation.y + PI]: if far < 3.0 or absf(wrapf(a - turned, -PI, PI)) < atan(1.5 / far) + 0.08: _mute = true
		"bia_jury":
			if b.asked != _told: _told = b.asked; _told_t = _t
			var q := _t - _told_t; if _told == "freeze": _still = q > 0.45 and q < 1.7
			elif _told == "jump" and q > 0.55 and q < 1.5 and m.is_on_floor() and _hop_t <= 0.0: _out.jump = true; _hop_t = 0.5
			elif _told == "glide" and q > 0.3 and q < 1.7: _chore = "glide"; var o := _me - b.position; o.y = 0.0; _errand = _bounds(_me + o.normalized().cross(Vector3.UP) * 9.0 * (1.0 if fmod(_told_t, 2.0) < 1.0 else -1.0))
		"duo_statues":      # when the music stops
			var on: bool = b._rig(0).act == 2; if _music and not on: _stop_t = _t
			_music = on; _still = not on and _t - _stop_t > 0.45 and _t - _stop_t < 1.55
		"nico_hold":
			if b.ticking.size() > 1 and b.ticking[0] == m.pid:      # as far away from everybody as it can get
				var o := Vector3.ZERO; for p in _humans + _others: var d: Vector3 = _me - p.global_position; d.y = 0.0; if d.length() < 24.0: o += d.normalized() * (24.0 - d.length())
				if o.length() > 0.5: _chore = "carry it away"; _errand = _bounds(_me + o.normalized() * 10.0)
			elif b.ticking.size() > 1: var p: Node3D = Game.peer_node(b.ticking[0]); if p: _bomb_at = p.global_position
		"nico_sign": if b.pad.size() > 1: _do(b.pad[0], "sign for it", 3.2); _keep = _errand.is_finite() and b.pad[1] < 1.1
		"roxy_plug": if b.plug.size() > 1: _do(b.plug[0], "pull the plug", 0.0)
		"bia_door": if b.gate_at.is_finite(): _do(b.gate_at, "close the door", 0.0)
		"mira_candles":
			var bd := INF; for q in b.candles: if q[1] and not _humans.any(func(p): return _flat(p.global_position, q[0]) < 5.0) and _flat(q[0], _me) < bd: bd = _flat(q[0], _me); _do(q[0], "blow out the candle", 0.0)
func _do(p: Vector3, what: String, taken: float) -> void:
	## Something that anybody can do, and that ends it for everybody. Not when it is hurt, was told to do something else, or a human is there already.
	if _low or not _ord.get("k", "") in ["", "follow", "free"] or taken > 0.0 and _humans.any(func(q): return not q.down and _flat(q.global_position, p) < taken): return
	_errand = p; _chore = what

func _hush() -> bool:
	## The Gridlock's red light: whoever moves pays. It gives a second to stop.
	return _boss != null and _boss.type == "gridlock" and _boss.last_act == "redlight" and _boss.winding or _still
func _any() -> bool:
	var C := Combat.I; return C.foes > 0 or not C.teles.is_empty() or not C.zones.is_empty() or Barrage.I != null and not Barrage.I.live.is_empty() or _boss != null or not _foes.is_empty()

func _dodge(m: Mate, dt: float) -> void:
	## Fills in the way to go: the one it wants, unless something is in the way.
	_dash_cd -= dt; _hop_t -= dt; var ready: bool = m.dashes >= 1.0 and _dash_cd <= 0.0
	if _deep: _dodge_deep(m, dt, ready); return
	_way = Vector3.INF
	if _hush(): _out.go = Vector3.INF; why = "red light"; _esc = []; _phase = 0; return
	_ring(m, ready); if _boss: _listen(m)
	if ready and _out.dash == Vector3.ZERO and m.iframe <= 0.0 and m.grace <= 0.0 and _busy(): _brace(m)
	match _phase:
		0:
			_pause -= dt
			if _pause <= 0.0:
				if _any(): _sense(m, dt * 3.0)
				else: _mk.clear(); _bm.clear(); _sh.clear(); _pl.clear()      # or it would go on waiting for a fire that is out
				if _any() and _busy(): _phase = 1
				else: _peril = 0.0; _esc = []; _pause = 0.07
		1:
			var n := mini(_done + STEPS, _cands.size())
			while _done < n:
				_weigh(_cands[_done]); _done += 1
				if _done == 2 and _plan()[3] < 0.05: _done = _cands.size()      # nothing in the way, so the other ways do not matter
			if _done >= _cands.size(): _decide(m, ready); _phase = 0; _pause = 0.0
	if _out.dash != Vector3.ZERO: _esc = []
	if not _esc.is_empty() and _t - _esc_t < 0.4:
		var q := Vector3(_esc[0], _me.y, _esc[1]); _out.near = 0.25; _out.run = _esc[2] and _swift
		if _flat(q, _me) > 0.3: _out.go = q
		why = "dodge, " + why if not why.begins_with("dodge") else why; return
	_on_course()
	if _out.go.is_finite() or _deep: _step = Vector3.INF
	elif _hot() and not _still: _sway(dt)

var _step := Vector3.INF; var _step_t := 0.0; var _step_side := 1.0; var _turn_t := 0.0
var _hot_t := 0.0; var _was_hot := false
func _hot() -> bool:
	## Somebody is after it who does not need to come close.
	if tgt == null or _out.help or why.begins_with("hold still"): return false
	if _t < _hot_t: return _was_hot
	_hot_t = _t + 0.05; var hot := false
	for e in _foes:
		if e.target != _m or not e.boss and float(e.def.rng[1]) <= 6.0 or _flat(e.position, _me) > 34.0: continue
		hot = true; if e.winding and e.wind < 0.2 and e.wind > 0.02 and _t - _turn_t > 0.5: _turn_t = _t; if rng.randf() < 0.8: _step_t = 0.0      # it is about to let go, at where it thinks we are going
	_was_hot = hot; return hot
func _sway(dt: float) -> void:
	## Whoever stands still is hit by everything that is aimed well. So it goes a few steps to one side and then, at no fixed time, to the other.
	_step_t -= dt
	if _step_t <= 0.0 or not _step.is_finite() or _flat(_step, _me) < 0.5:
		_step_t = rng.randf_range(0.7, 1.5); _step = Vector3.INF; var o := tgt.position - _me; o.y = 0.0; if o.length() < 1.0: return
		var c := _spot if _spot.is_finite() and _flat(_spot, _me) < 6.0 else _me; var u := o.normalized().cross(Vector3.UP); var off := (_me - c).dot(u); _step_side = -signf(off) if absf(off) > 1.2 else (-_step_side if rng.randf() < 0.75 else _step_side)
		for s in [_step_side, -_step_side]:
			var p := _bounds(c + u * s * rng.randf_range(2.0, 3.6) + o.normalized() * rng.randf_range(-0.7, 0.7)); p.y = _level(p.x, p.z, _me.y)
			if stands(p) and absf(p.y - _me.y) < 1.5 and _ground(p.x, p.z) < 0.5: _step = p; _step_side = s; break
	if _step.is_finite(): _out.go = _step; _out.near = 0.3; _out.run = false

var _then := 0.0               # the moment the rows are about
var _cast_was := 0.0; var _shot_at := INF; var _shot_gap := 0.5; var _heard_at := -9.0; var _ghosts: Array = []      # _ghosts: shots that must be on their way: from, direction, when, how far it is
func _listen(m: Mate) -> void:
	## A boss lights up before it uses its own weapons, and then they go off in time, each at where somebody is running to. Whoever has heard one knows
	## when the next one comes, and is not where they were going any more.
	var b := _boss; if b.cast_t > _cast_was + 0.2: _shot_at = _t + 0.8 + rng.randfn() * 0.05; _shot_gap = 0.5
	_cast_was = b.cast_t; if b.cast_t <= 0.0 and _shot_at < INF: _shot_at = INF
	if _shot_at == INF: return
	if _t - _heard_at > 0.2: for p in Combat.I.projs:
		if p.age < 0.05 and p.c.team == 1 and is_same(p.c.src, b):
			if _t - _heard_at < 1.2: _shot_gap = clampf(_t - _heard_at, 0.25, 0.9)
			_heard_at = _t; break
	if _t < _shot_at: return
	_shot_at += _shot_gap + rng.randfn() * 0.04; if b.target != m: return
	var from := b.center(); var to := m.center(); var d := from.distance_to(to); var u := to + m.velocity * clampf(d / 60.0, 0.0, 0.5) - from
	_ghosts.append([from, Vector2(u.x, u.z).normalized(), _t, d]); _phase = 0; _pause = 0.0

func _brace(m: Mate) -> void:
	## The last moment: whatever is going to land on it in a tenth of a second is dashed through.
	var u := _t - _then; var x := _me.x; var z := _me.z; var vx := m.velocity.x; var vz := m.velocity.z; var all := 0.0; var i := 0; var n := _sh.size()
	while i < n:
		if _sh[i + 5] > u and _sh[i + 4] < u + SOON:
			var px := _sh[i] + _sh[i + 2] * u - x; var pz := _sh[i + 1] + _sh[i + 3] * u - z; var wx := _sh[i + 2] - vx; var wz := _sh[i + 3] - vz; var ww := wx * wx + wz * wz; var k := clampf(-(px * wx + pz * wz) / ww, 0.0, SOON) if ww > 0.01 else 0.0
			px += wx * k; pz += wz * k; var q := _sh[i + 6] - PAD * 0.5; if px * px + pz * pz < q * q: all += _sh[i + 7]
		i += 8
	i = 0; n = _mk.size()
	while i < n:
		var k := _mk[i + 3] - u
		if k > -0.03 and k < SOON: var px := x + vx * k - _mk[i]; var pz := z + vz * k - _mk[i + 1]; var q := _mk[i + 2] - 0.2; if px * px + pz * pz < q * q: all += _mk[i + 4]
		i += 5
	i = 0; n = _bm.size()
	while i < n:
		if _bm[i + 6] - u < SOON and _bm[i + 7] - u > -0.03:
			var px := x + vx * SOON * 0.5 - _bm[i]; var pz := z + vz * SOON * 0.5 - _bm[i + 1]; var al := px * _bm[i + 2] + pz * _bm[i + 3]
			if al > 0.0 and al < _bm[i + 4] and absf(px * _bm[i + 3] - pz * _bm[i + 2]) < _bm[i + 5] - 0.25: all += _bm[i + 8]
		i += 9
	if all < (0.14 if m.dashes >= 2.0 else 0.4): return
	if _keep and m.hp / m.max_hp - all * 0.25 > 0.35: return
	if m.help_t > 0.0 and _mine(m) > Team.aid_t(m) - m.help_t and m.hp / m.max_hp - all * 0.25 / (1.5 if _low else 1.0) > SPARE: return      # half a dance is worth nothing, so it takes what does not fell it
	if m.help_t > 0.0 and Team.aid_t(m) - m.help_t < 0.25 and all * 0.25 * m.max_hp < m.hp * 0.7: return      # they are nearly up, that is worth it
	_blink(m, u + DASH_T)

func _blink(m: Mate, t0: float) -> void:
	## Where to.
	_lim = INF; var best := INF; var way := Vector2.ZERO; var hold: bool = pal != null and _me.distance_to(pal.global_position) < 3.4; var to: Vector3 = pal.global_position - _me if hold else Vector3.ZERO
	for i in 10:
		var a := i * TAU / 9.0 + 0.2; var u := Vector2(sin(a), cos(a)); if i == 9 and not hold: break
		if i == 9: u = Vector2(to.x, to.z).normalized()      # right across whoever lies there, and still beside them
		var x := _me.x + u.x * DASH; var z := _me.z + u.y * DASH; var g := _ground(x, z); if g > 1.0: continue
		var s := _pay(x, z, t0, u.x, u.y, 1.5, _quick) + g - (0.6 * u.dot(Vector2(lead.global_position.x - _me.x, lead.global_position.z - _me.z).normalized()) if lead and _ord.get("k", "") == "retreat" else 0.0) - 0.15 * _last_way.dot(u) - (0.9 * _nerve(m) * u.dot(Vector2(pal.global_position.x - _me.x, pal.global_position.z - _me.z).normalized()) if pal != null and _brave and not hold else 0.0) + (0.6 * float(_flat(Vector3(x, 0.0, z), pal.global_position) > 3.0) if hold else 0.0); if s < best: best = s; way = u
	if way == Vector2.ZERO: return
	var w := Vector3(way.x, 0.0, way.y); if not Combat.I._ray(_me + Vector3.UP * 0.9, _me + Vector3.UP * 0.9 + w * (DASH - 1.0), 1).is_empty(): return
	_out.dash = w; _dash_cd = 0.32; why = "dash, " + why

func _on_course() -> void:
	## Nothing in the way.
	if not _want.is_finite(): return
	var d := _flat(_want, _me) if absf(_want.y - _me.y) < 2.5 else _want.distance_to(_me)
	if _settled and d < _near + (1.3 if not _step.is_finite() else 3.4): return      # it has arrived, and does not fuss about centimetres
	_settled = d < _near; if not _settled: _out.go = _want; _out.near = _near; _out.run = _run

func _busy() -> bool: return not (_mk.is_empty() and _bm.is_empty() and _sh.is_empty() and _pl.is_empty())
func _cost(dmg: float) -> float: return clampf(dmg / maxf(_m.max_hp, 1.0), 0.03, 0.55) * 4.0 * (1.5 if _low else 1.0)

func _sense(m: Mate, lag: float) -> void:
	## lag: when what is worked out here will be acted on. All of it is about that moment, not about now.
	_rim = Vector2(_me.x - _boss.arena.x, _me.z - _boss.arena.z).length() - 1.0 if _boss else 0.0
	_mk.clear(); _bm.clear(); _sh.clear(); _pl.clear(); _then = _t + lag; var C := Combat.I; var see: float = skill.see; _v0 = Vector3(m.velocity.x, 0.0, m.velocity.z); _from = _me + _v0.limit_length(12.0) * lag; _grip = 95.0 if m.is_on_floor() else 42.0; _lag = lag; var c := _from + Vector3.UP * 0.95; _swift = _run or m.fire_t > 0.45; _quick = (RUN if _swift else WALK) * (1.0 + m.stat("speed"))
	var x := _from.x; var z := _from.z; var room := _quick * 1.3 + 1.0
	for t in C.teles:
		if t.t < minf(see, t.dur * 0.6): continue
		var left: float = maxf(t.dur - t.t - lag, 0.0); var p: Vector3 = t.pos
		if t.has("dir"):
			if t.c.team != 1: continue
			var charge: bool = t.fx == "none"; var w: float = t.w + 0.35; var u: Vector3 = t.dir; var cost := _cost(t.dmg if not charge else 18.0 * t.c.dm)
			if t.free:
				if absf(u.y) > 0.8:
					if absf(p.x - x) < room + w and absf(p.z - z) < room + w: _mk.append_array([p.x, p.z, w + 0.6, left, cost])
					continue
				var near := Geometry3D.get_closest_point_to_segment(c, p, p + u * t.len); if absf(near.y - c.y) > w + 1.1 or _flat(near, _from) > room + w: continue
				w += 0.5
			else:
				if _me.y - maxf(World.I.height(x, z, _me.y), p.y - 3.0) > 4.0: continue
				var o := Vector2(x - p.x, z - p.z); var al := clampf(o.dot(Vector2(u.x, u.z)), 0.0, t.len); if (o - Vector2(u.x, u.z) * al).length() > room + w: continue
			var f := Vector2(u.x, u.z).normalized(); _bm.append_array([p.x, p.z, f.x, f.y, t.len * Vector2(u.x, u.z).length(), w, left, left + (0.75 if charge else 0.0), cost]); continue
		var r := 0.0; var cost := 0.0
		if t.has("c"):
			if t.c.team != 1 or not t.has("r"): continue
			r = t.r; cost = _cost(t.dmg)
		else:      # only a picture. Something red that nobody explained is still nowhere to stand
			if not is_instance_valid(t.node): continue
			var col: Color = t.node.material_override.get_shader_parameter("col"); if col.r < 0.8 or col.g > 0.5: continue
			r = t.node.scale.x; cost = 0.9 if r > 3.0 else 0.35
		var dy := absf(p.y - c.y) if t.has("c") and p.y > _me.y + 1.6 else minf(absf(p.y - c.y), 0.95); if dy >= r: continue
		r = sqrt(r * r - dy * dy); if absf(p.x - x) > room + r or absf(p.z - z) > room + r: continue
		_mk.append_array([p.x, p.z, r + 0.25, left, cost])
	for q in C.zones:
		if q.c.get("team", 0) == 1 and q.kind in ["fire", "tox", "ice"] and absf(q.pos.y - _me.y) < 2.4 and _flat(q.pos, _from) < q.r + room: _pl.append_array([q.pos.x, q.pos.z, q.r + 0.3, _cost(q.dmg * 1.6) + 0.15])
	if C.foes > 0: _incoming(C, c, see)
	while not _ghosts.is_empty() and _t - _ghosts[0][2] > _ghosts[0][3] / 38.0: _ghosts.pop_front()
	for g in _ghosts: var ago: float = _t + lag - g[2]; _bm.append_array([g[0].x, g[0].z, g[1].x, g[1].y, 60.0, 1.25, maxf(g[3] / 75.0 - ago, 0.0), maxf(g[3] / 38.0 - ago, 0.05), 1.1])
	if Barrage.I and not Barrage.I.live.is_empty(): _volleys(Barrage.I, c, see)
	_bodies(c); if _bomb_at.is_finite(): _pl.append_array([_bomb_at.x, _bomb_at.z, 8.0, 0.6])
	if _mk.is_empty() and _bm.is_empty() and _sh.is_empty() and _pl.is_empty(): return
	# where one could go
	_cands.clear(); _done = 0; _lim = INF; _cands.append([0.0, 0.0, 0.0, INF, INF])
	var to := _want - _from if _want.is_finite() else Vector3.ZERO; var wl := Vector2(to.x, to.z).length(); var a0 := atan2(to.x, to.z) if wl > 0.5 else rng.randf() * TAU
	if wl > 0.5: _cands.append([to.x / wl, to.z / wl, minf(wl, 7.0), INF, INF])
	for i in DIRS: var a := a0 + i * TAU / DIRS; for f in FAR: _cands.append([sin(a), cos(a), f, INF, INF])
	if _mk.size() > 5 * 6: for i in DIRS: var a := a0 + (i + 0.5) * TAU / DIRS; for f: float in [5.0, 10.0]: _cands.append([sin(a), cos(a), f, INF, INF])      # the whole floor is marked, and somewhere there is the one place that is not

func _incoming(C: Combat, c: Vector3, see: float) -> void:
	for p in C.projs:
		if p.c.team != 1 or p.dead or p.age < see * 0.6: continue
		var o := p.pos + p.vel * _lag - c; if absf(o.x) > 34.0 or absf(o.z) > 34.0: continue
		if p.acts or p.d.type == Mods.T.STATIC:      # it stays around and does something
			var r: float = {"mine": 2.6, "hole": 7.5, "nado": 4.0, "plasma": 7.0, "well": p.r * 0.8, "cloud": p.r}.get(p.d.kind, 0.0)
			if r > 0.0 and Vector2(o.x, o.z).length() < r + 9.0: _pl.append_array([p.pos.x, p.pos.z, r, _cost(maxf(p.dmg, p.xd)) * 0.8])
			continue
		var r := p.r + 0.42 + 0.12 + (minf(p.xr, 2.4) * 0.4 if p.xr > 0.0 else 0.0); _shot(o, p.vel, p.g * 14.4, r, minf(p.life - p.age - _lag, H), _cost(maxf(p.dmg, p.xd)))

func _shot(o: Vector3, v: Vector3, g: float, r: float, life: float, cost: float, since := 0.0) -> void:
	## One shot, from where it is next to our middle. Only if it can get to where we could be. since: this way of flying begins only then.
	var sp := Vector2(v.x, v.z).length(); var far := Vector2(o.x, o.z).length(); var ta := since; var tb := life
	if absf(v.y) > 0.6 or g > 0.5:      # when is it at our height?
		var hi := TALL + r + 0.2
		if g > 0.5:
			var q := v.y * v.y + 2.0 * g * (o.y + hi); if q < 0.0: return
			tb = minf((v.y + sqrt(q)) / g, life); if o.y > hi: ta = (v.y + sqrt(maxf(v.y * v.y + 2.0 * g * (o.y - hi), 0.0))) / g
		else: var a := (-hi - o.y) / v.y; var b := (hi - o.y) / v.y; ta = maxf(minf(a, b), since); tb = minf(maxf(a, b), life)
		if ta >= tb: return
	elif absf(o.y) > TALL + r: return
	if sp > 0.1:
		var t := clampf(-(o.x * v.x + o.z * v.z) / (sp * sp), ta, tb); var qx := o.x + v.x * t; var qz := o.z + v.z * t; if qx * qx + qz * qz > pow(r + 0.6 + _quick * minf(t + 0.12, 1.1), 2.0): return
	elif far > r + _quick * tb: return
	if _sh.size() < 8 * 48: _sh.append_array([_from.x + o.x, _from.z + o.z, v.x, v.z, ta, tb, r, cost])

func _volleys(B: Barrage, c: Vector3, see: float) -> void:
	var now := B.now; var budget := 900; var speed := B.rate
	for v in B.live:
		var age: float = now - v.t0 + _lag * speed; if age < see * 0.5 or age > v.life - 0.1: continue
		var r0: float = v.far(age); var r1: float = v.far(minf(age + H, v.life)); var o := c - v.at; var turns: bool = v.w != 0.0; var reach: float = v.size + Barrage.BODY + PAD
		if v.row == Vector3.ZERO:
			if v.flat: o.y = 0.0
			var d := o.length(); var lo := minf(r0 * v.k0, r1 * v.k0) - reach - 6.0; var hi := maxf(r0 * v.k1, r1 * v.k1) + reach + 6.0; if d < lo or d > hi: continue
		elif v.row.is_finite():
			var d := o.dot(v.row); if d < minf(r0, r1) + v.b0 - 6.0 or d > maxf(r0, r1) + v.b1 + 6.0: continue
		var cost := _cost(v.dmg * v.dm); var n: int = v.dirs.size(); budget -= n; if budget < 0: return
		var life: float = v.life - 0.1 - age; var dt := minf(0.45, life); if dt < 0.03: continue
		var ends: bool = not v.ends.is_empty(); var straight: bool = not turns and v.row == Vector3.ZERO; var flat: float = o.length(); var wide := 9.0
		for i in n:
			if ends and age > v.ends[i]: continue
			if straight:      # those that fly past somewhere else
				var u: Vector3 = v.dirs[i]; var side := u.x * o.z - u.z * o.x; if side > wide or side < -wide: continue
				if (u.x * o.x + u.z * o.z) * signf(r1) < -2.0 and flat > 3.0: continue
			var a: Vector3 = v.spot(i, age); var q := a - c; if q.x > 17.0 or q.x < -17.0 or q.z > 17.0 or q.z < -17.0: continue
			var b: Vector3 = v.spot(i, age + dt); var left := minf(life, H); if ends: left = minf(left, v.ends[i] - age)
			var pace := maxf(speed, 0.2)
			if (v.a != 0.0 or turns) and left > dt + 0.15:      # it does not go on as it began, so the second half is another line
				var w: Vector3 = (v.spot(i, age + left) - b) / (left - dt) * speed; _shot(b - c - w * (dt / pace), w, 0.0, reach, left / pace, cost, dt / pace); left = dt
			_shot(q, (b - a) / dt * speed, 0.0, reach, left / pace, cost)
	return

func _bodies(c: Vector3) -> void:
	## Monsters themselves: who jumps at us, who is about to blow up, who runs us over.
	for e in _foes:
		if not _alive(e): continue
		var o: Vector3 = e.position - _me; var d := Vector2(o.x, o.z).length(); if d > 26.0: continue
		if e.boss: _giant(e, c); continue
		var ai: String = e.def.ai
		if ai == "bomb":
			if d < 11.0: var fuse: float = e.wind if e.winding else maxf((d - 3.0) / 9.0, 0.0) + 0.5; _mk.append_array([e.position.x, e.position.z, 5.6 * (1.15 if e.elite >= 0 else 1.0), fuse, _cost(26.0 * e.bites()) * (1.0 if e.winding else 0.5)])
		elif e.pounce and d < 12.0: _shot(o + Vector3.UP * (e.half - 0.95), Vector3(e.vel.x, 0.0, e.vel.z), 0.0, e.rad + 1.45, 0.5, _cost(14.0 * e.bites()))
		elif ai in ["leap", "tank"] and float(e.def.rng[0]) < 1.0 and d < 7.0 and _far > 7.0 and absf(o.y) < 3.0: _pl.append_array([e.position.x, e.position.z, e.rad + (3.4 if ai == "leap" else 2.8), 0.3])
		if e.winding and e.plan == "" and ai == "leap" and e.wind < 0.32 and d < 8.0 and d > 0.3: _bm.append_array([e.position.x, e.position.z, -o.x / d, -o.z / d, 7.5, 1.5, e.wind, e.wind + 0.2, _cost(14.0 * e.bites())])
		if e.winding and e.wind < 0.3 and (e.plan == "" and ("laser" in e.deck or "zap" in e.deck)):      # it draws a bead on somebody
			var u: Vector3 = e.aim_dir; var f := Vector2(u.x, u.z); if f.length() > 0.2 and absf((e.center() + u * d).y - c.y) < 1.6: f = f.normalized(); _bm.append_array([e.position.x, e.position.z, f.x, f.y, 46.0, 1.0, e.wind, e.wind + 0.05, _cost(16.0 * e.bites())])

func _giant(e: Boss, c: Vector3) -> void:
	if e.type in Boss.SNAKES:
		var sp: float = e.def.sp; var l: Array = e.parts_e
		for i in l.size():
			var p: Vector3 = l[i].global_position + Vector3.UP; var o := p - c; if absf(o.x) > 15.0 or absf(o.z) > 15.0 or o.y < -7.0 or o.y > 8.0: continue
			var u: Vector3 = e.vel.normalized() if i == 0 else (l[i - 1].global_position - l[i].global_position).normalized(); _shot(o, u * sp, 0.0, 2.95, 0.7, _cost(14.0 * e.dm))
		return
	var d := _flat(e.position, _me)
	if e.mode == "charge": _shot(e.position - _me, Vector3(e.goal.x, 0.0, e.goal.z).normalized() * 31.0, 0.0, e.ram_w() + 0.5, clampf(e.mode_t, 0.1, 1.0), _cost(30.0 * e.dm))
	elif d < e.rad + 9.0: _pl.append_array([e.position.x, e.position.z, e.rad + 2.5, 0.35])

func _ring(m: Mate, ready: bool) -> void:
	## A shock ring along the ground: jump over it.
	if Combat.I.rings.is_empty(): return
	var floor_ := m.is_on_floor()
	for g in Combat.I.rings:
		if g.hit.has(m.pid) or g.c.team != 1: continue
		var o: Vector3 = _me - g.pos; if o.y > 5.0 or o.y < -4.5: continue
		var d := Vector2(o.x, o.z).length(); if d > g.max + 1.0: continue
		var t: float = (d - 0.7 - g.r) / g.sp; if t < -0.12: continue
		if t < 0.24 and t > 0.06 and floor_ and _hop_t <= 0.0 and not m.swim: _out.jump = true; _hop_t = 0.55; why = "jump over the ring"
		elif t < 0.07 and o.y < 0.9 and ready and _out.dash == Vector3.ZERO: _out.dash = -Vector3(o.x, 0.0, o.z).normalized() if d > 1.0 else _dir; _dash_cd = 0.3; why = "dash through the ring"      # too late to jump, or only just down from the one before

func _ground(x: float, z: float) -> float:
	## What is wrong with a place.
	var y := _me.y; if World.I.blocked(x, z, y): return 4.0
	var h := World.I.height(x, z, y); var bad := 0.0; if h < y - 5.0: bad += 1.1
	elif h > y + 3.5: bad += 1.0
	if h < 0.0 and not _m.swim and World.I.sea(x, z, y, 0.9): bad += 0.9
	if World.I.lava(x, z, y): bad += 3.0
	if _boss and Vector2(x - _boss.arena.x, z - _boss.arena.z).length() > maxf(_boss.arena_r - 2.0, _rim): bad += 1.3      # with nobody there the boss goes home
	if Waves.I.on() and Vector2(x - Waves.I.s.c.x, z - Waves.I.s.c.z).length() > Waves.I.s.r - 1.6: bad += 1.2
	return bad

func _weigh(q: Array) -> void:
	## Feet do not turn at once: on the way to another speed they have slid on a little.
	var sp := _quick if q[2] > 0.0 else 0.0; var ax: float = _v0.x - q[0] * sp; var az: float = _v0.z - q[1] * sp; var k := sqrt(ax * ax + az * az) * 0.5 / _grip
	var c := _pay(_from.x + ax * k, _from.z + az * k, 0.0, q[0], q[1], q[2], _quick); var soon := _soon
	if q[2] > 1.0 and c < _lim: c += _ground(_from.x + q[0] * q[2], _from.z + q[1] * q[2]); if q[2] > 4.0: c += _ground(_from.x + q[0] * 3.0, _from.z + q[1] * 3.0) * 0.7
	q[3] = c; q[4] = soon; _lim = minf(_lim, c + 0.4 / maxf(skill.care, 0.2))

func _pay(sx: float, sz: float, t0: float, dx: float, dz: float, far: float, sp: float) -> float:
	## What it would cost to start at s at the time t0, go that way so far, and stay there. Until t0 nothing can touch us.
	var all := 0.0; _soon = INF; _worst = 0.0; _heat = 0.0; _flung = INF; var t1 := t0 + far / sp; var ex := sx + dx * far; var ez := sz + dz * far; var i := 0; var n := _mk.size()
	while i < n:
		var t := _mk[i + 3]
		if t >= t0:
			var k := minf((t - t0) * sp, far); var ox := sx + dx * k - _mk[i]; var oz := sz + dz * k - _mk[i + 1]; var r := _mk[i + 2]; var d := sqrt(ox * ox + oz * oz)
			if d < r:
				var late := t - (r - d) / sp; all += _mk[i + 4] * (0.22 if late > 1.0 and t > 1.1 else 1.0); _worst = maxf(_worst, _mk[i + 4]); _flung = minf(_flung, t); if t < _soon: _soon = t      # there will still be time to leave
			elif d < r + 0.8: all += _mk[i + 4] * (0.3 if t < 0.6 else 0.12)      # not back in again before it is over
		i += 5
	i = 0; n = _bm.size()
	while i < n:
		var a := _bm[i + 6]; var b := _bm[i + 7]
		if b >= t0:
			for s in (1 if b - a < 0.1 else 3):
				var t := maxf(a + (b - a) * s * 0.5, t0); var k := minf((t - t0) * sp, far); var ox := sx + dx * k - _bm[i]; var oz := sz + dz * k - _bm[i + 1]; var al := ox * _bm[i + 2] + oz * _bm[i + 3]
				if al < -0.5 or al > _bm[i + 4] + 0.5: continue
				var w := absf(ox * _bm[i + 3] - oz * _bm[i + 2]); if w >= _bm[i + 5] + 0.6: continue
				if w >= _bm[i + 5]: all += _bm[i + 8] * 0.12; continue
				all += _bm[i + 8]; _worst = maxf(_worst, _bm[i + 8]); _soon = minf(_soon, t); break
		i += 9
	if all > _lim: return all
	i = 0; n = _sh.size(); var bx := sx - dx * sp * t0; var bz := sz - dz * sp * t0
	while i < n:
		var a := maxf(_sh[i + 4], t0); var e := _sh[i + 5]; var r := _sh[i + 6]; var best := INF; var at := 0.0
		if e > a:
			var px := _sh[i]; var pz := _sh[i + 1]; var vx := _sh[i + 2]; var vz := _sh[i + 3]
			if a < t1:      # on the way
				var b := minf(e, t1); var ux := vx - dx * sp; var uz := vz - dz * sp; var ox := px - bx; var oz := pz - bz; var uu := ux * ux + uz * uz; var t := clampf(-(ox * ux + oz * uz) / uu, a, b) if uu > 0.01 else a
				ox += ux * t; oz += uz * t; best = ox * ox + oz * oz; at = t
			if e > t1:      # and once there
				var ox := px - ex; var oz := pz - ez; var uu := vx * vx + vz * vz; var t := clampf(-(ox * vx + oz * vz) / uu, maxf(a, t1), e) if uu > 0.01 else maxf(a, t1)
				ox += vx * t; oz += vz * t; var d := ox * ox + oz * oz; if d < best: best = d; at = t
			if best < r * r:
				all += _sh[i + 7] * exp(-FADE * at); _worst = maxf(_worst, _sh[i + 7]); _soon = minf(_soon, at)
				if all > _lim: return all
			elif best < (r + GRAZE) * (r + GRAZE): all += _sh[i + 7] * exp(-FADE * at) * 0.2
		i += 8
	i = 0; n = _pl.size()
	while i < n:
		var ox := ex - _pl[i]; var oz := ez - _pl[i + 1]; var r := _pl[i + 2]; var d := sqrt(ox * ox + oz * oz); if d < r: all += _pl[i + 3] * (1.3 - 0.5 * d / r); _heat += _pl[i + 3]
		elif far > 1.0: ox = sx + dx * far * 0.5 - _pl[i]; oz = sz + dz * far * 0.5 - _pl[i + 1]; if ox * ox + oz * oz < r * r * 0.7: all += _pl[i + 3] * 0.35
		i += 4
	return all

func _plan() -> Array:
	## The candidate that is what it wants to do anyway.
	var moving := _want.is_finite() and Vector2(_from.x - _want.x, _from.z - _want.z).length() > _near and not _settled
	return _cands[1] if moving and _cands.size() % DIRS == 2 else _cands[0]

func _left(m: Mate, p: Vector3, all := -1.0, worst := 0.0) -> float:
	## How much of its health it would still have after a second at a place. What lands together is one blow, so not everything counts in full.
	if all < 0.0: _lim = INF; all = _pay(p.x, p.z, 0.0, 0.0, 0.0, 0.0, _quick); worst = _worst + _heat      # what burns goes on burning
	return m.hp / maxf(m.max_hp, 1.0) - (worst + 0.35 * maxf(all - worst, 0.0)) * 0.25 / (1.5 if _low else 1.0)
func _mine(m: Mate) -> float:
	## When the first mark that it stands in goes off.
	var t := INF; var i := 0
	while i < _mk.size():
		if Vector2(m.global_position.x - _mk[i], m.global_position.z - _mk[i + 1]).length() < _mk[i + 2]: t = minf(t, _mk[i + 3])
		i += 5
	return t
func _nerve(m: Mate) -> float:
	## 0: nobody to get up, or it cannot afford to be hit. 1: whatever it costs, short of going down as well.
	return clampf((m.hp / maxf(m.max_hp, 1.0) - 0.25) / 0.45, 0.0, 1.0) if pal != null and _brave else 0.0
func _decide(m: Mate, ready: bool) -> void:
	var nerve := _nerve(m); var back: bool = lead != null and (_ord.get("k", "") == "retreat" or _travels()) and _me.distance_to(lead.global_position) > 6.0      # it was called, so on the whole it goes there
	var here := Vector2(_from.x, _from.z); var to := Vector2(_want.x, _want.z) if _want.is_finite() else here; var wl := here.distance_to(to); var care: float = skill.care * (1.0 - 0.55 * nerve); var moving := wl > _near and not _settled
	var plan := _plan(); _peril = _cands[0][3]
	var held := 0.0; if pal != null and m.help_t > 0.0 and _mine(m) > Team.aid_t(m) - m.help_t: held = 0.3 + 0.6 * nerve + 0.9 * m.help_t / Team.aid_t(m)      # half a dance is worth nothing
	var near_: bool = _boss != null and pal == null; var best: Array = []; var bs := INF
	for q in _cands:
		var end: Vector2 = here + Vector2(q[0], q[1]) * q[2]; var s: float = q[3] * care + clampf((end.distance_to(to) - wl) / 7.0, -1.0, 1.0) * (0.22 + 0.9 * nerve + (0.6 if back else 0.0) if moving else 0.12) + rng.randf() * 0.02
		if q[2] == 0.0: s -= 0.02
		if near_: s += maxf(24.0 - (Vector2(end.x - _boss.position.x, end.y - _boss.position.z).length() - _boss.rad), 0.0) / 24.0 * 0.8      # from further away everything is easier to get out of
		if _keep and Vector2(end.x - _errand.x, end.y - _errand.z).length() > 2.7: s += 1.2
		if held > 0.0 and Vector2(end.x - pal.global_position.x, end.y - pal.global_position.z).length() > 2.9: s += held
		elif _last_way != Vector2.ZERO: s -= (0.05 if _esc.is_empty() else 0.14) * _last_way.dot(Vector2(q[0], q[1]))      # not to and fro
		if s < bs: bs = s; best = q
	if plan[3] < 0.05 or is_same(plan, best): _esc = []; _last_way = Vector2.ZERO
	else: var end: Vector2 = here + Vector2(best[0], best[1]) * best[2]; _esc = [end.x, end.y, best[2] > 4.0]; _esc_t = _t; _last_way = Vector2(best[0], best[1])
	if pal != null and _brave:
		_flung = INF; _toll = _left(m, pal.global_position) if _flat(_me, pal.global_position) < 9.0 else 1.0; _stay = m.help_t > 0.0 and _toll > SPARE and _flung > Team.aid_t(m) - m.help_t      # what blows up under it throws it out of reach, and then it was all for nothing
		if _stay: _esc = []; _last_way = Vector2.ZERO; return      # it takes what comes, or it would begin again and again
	else: _stay = false; _toll = 1.0
	var c: float = best[3]; var soon: float = best[4]
	if not ready or c < (DARE if m.dashes >= 2.0 else 0.75) or soon > 0.3: return
	var top := c - (0.3 if m.dashes >= 2.0 else 0.5); var way := Vector2.ZERO
	for i in 9:
		var a := i * TAU / 9.0 + 0.2; var u := Vector2(sin(a), cos(a)) if i > 0 or _last_way == Vector2.ZERO else _last_way; var p := here + u * DASH; var g := _ground(p.x, p.y); if g > 1.0: continue
		var s := _pay(p.x, p.y, DASH_T, u.x, u.y, 1.5, _quick) + g; if s < top: top = s; way = u
	if way == Vector2.ZERO: return
	var w := Vector3(way.x, 0.0, way.y); if not Combat.I._ray(_me + Vector3.UP * 0.9, _me + Vector3.UP * 0.9 + w * (DASH - 1.0), 1).is_empty(): return
	_out.dash = w; _dash_cd = 0.32; why = "dash, " + why

# ------------------------------------------------------------------ under water
## The same with up and down in it. Shots are met by a body that is taller than wide, so heights count for less than half (LOW).
const LOW := 0.45
var _s3 := PackedFloat32Array(); var _c3: Array = []; var _way := Vector3.INF; var _way_t := 0.0; var _far3 := 0.0
func _dodge_deep(m: Mate, dt: float, ready: bool) -> void:
	_pause -= dt
	if _phase == 0 and _pause <= 0.0:
		if _any(): _sense_deep(m, dt * 3.0)
		else: _s3.clear()
		if _s3.is_empty(): _way = Vector3.INF; _pause = 0.07; _peril = 0.0
		else:
			_phase = 1; _done = 0; _c3 = [[Vector3.ZERO, 0.0, INF, INF]]; var to := _want - _me if _want.is_finite() else Vector3.ZERO; if to.length() > 0.6: _c3.append([to.normalized(), minf(to.length(), 6.0), INF, INF])
			var turn := rng.randf() * TAU
			for i in 20: var y := 1.0 - 2.0 * (i + 0.5) / 20.0; var a := i * 2.4 + turn; var u := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)); for f in [1.3, 4.5]: _c3.append([u, f, INF, INF])
	elif _phase > 0:
		var n := mini(_done + STEPS + 2, _c3.size())
		while _done < n: var q: Array = _c3[_done]; q[2] = _pay_deep(_from + (_v0 - q[0] * (_quick if q[1] > 0.0 else 0.0)) * 0.1, 0.0, q[0], q[1]) + _wall_deep(q[0] * q[1]); q[3] = _soon; _done += 1
		if _done >= _c3.size(): _phase = 0; _pause = 0.0; _decide_deep(m, ready)
	if _way.is_finite() and _t - _way_t < 0.4: _out.go = _way; _out.near = 0.3; _out.run = true; why = "dodge, " + why
	else: _on_course()

func _wall_deep(o: Vector3) -> float:
	var p := _from + o; if o == Vector3.ZERO: return 0.0
	if p.y > Geo.DIVE_Y - 1.0 or not Geo.deep(p.x, p.z) or World.I.blocked(p.x, p.z, p.y): return 1.6
	return 1.6 if p.y < World.I.height(p.x, p.z, p.y) + 0.8 else 0.0

func _ball_at(o: Vector3, v: Vector3, r: float, ta: float, tb: float, cost: float, flat := 1.0) -> void: if _s3.size() < 11 * 60: _s3.append_array([_from.x + o.x, _from.y + o.y, _from.z + o.z, v.x, v.y, v.z, r, ta, tb, cost, flat])
func _sense_deep(m: Mate, lag: float) -> void:
	_s3.clear(); _v0 = m.velocity; _from = _me + _v0.limit_length(12.0) * lag; _lag = lag; _quick = 8.4 * (1.0 + m.stat("speed")) * (1.0 + m.stat("fins")); var c := _from + Vector3.UP * 0.95; var C := Combat.I; var room := _quick * 1.2
	for t in C.teles:
		if t.t < minf(skill.see, t.dur * 0.6): continue
		var left: float = maxf(t.dur - t.t - lag, 0.0)
		if t.has("dir"):
			if t.c.team != 1: continue
			var o: Vector3 = Geometry3D.get_closest_point_to_segment(c, t.pos, t.pos + t.dir * t.len) - c; if o.length() < t.w + 0.9 + room: _ball_at(o, Vector3.ZERO, t.w + 0.9, left, left + (1.1 if t.fx == "none" else 0.02), _cost(t.dmg if t.dmg > 0.0 else 24.0 * t.c.dm))
		elif t.has("c") and t.has("r") and t.c.team == 1: var o: Vector3 = t.pos - c; if o.length() < t.r + 0.3 + room: _ball_at(o, Vector3.ZERO, t.r + 0.3, left, left + 0.02, _cost(t.dmg))
	if C.foes > 0: for p in C.projs: if p.c.team == 1 and not p.dead: _aimed_deep(p.pos + p.vel * lag - c, p.vel, p.r + 0.52, minf(p.life - p.age, H), _cost(maxf(p.dmg, p.xd)))
	if Barrage.I:
		var B := Barrage.I; var budget := 700
		for v in B.live:
			var age: float = B.now - v.t0 + lag; if age < skill.see * 0.5 or age > v.life - 0.1: continue
			var o := c - v.at; var reach: float = v.size + Barrage.BODY + PAD; var r1: float = v.far(age + H)
			if v.row == Vector3.ZERO: var d := Vector3(o.x, 0.0, o.z).length() if v.flat else o.length(); if d < minf(v.far(age), r1) * v.k0 - 7.0 or d > maxf(v.far(age), r1) * v.k1 + 7.0: continue
			budget -= v.dirs.size(); if budget < 0: break
			var step := minf(0.45, v.life - age); if step < 0.03: continue
			for i in v.dirs.size():
				if not v.ends.is_empty() and age > v.ends[i]: continue
				var a: Vector3 = v.spot(i, age) - c; if a.length_squared() > 260.0: continue
				_aimed_deep(a, (v.spot(i, age + step) - c - a) / step, reach, minf(v.life - age, H), _cost(v.dmg * v.dm))
	if _boss:
		var o := _boss.center() - c; var d := o.length()
		if _boss.mode == "charge": _ball_at(o, _boss.goal * 36.0, _boss.rad + 1.9, 0.0, clampf(_boss.mode_t, 0.1, 1.2), _cost(32.0 * _boss.dm))
		elif d < _boss.rad + 9.0: _ball_at(o, Vector3.ZERO, _boss.rad + 2.6, 0.0, 1.0, 0.5)
	for e in _foes: if _alive(e) and not e.boss: var o: Vector3 = e.center() - c; if o.length() < 9.0: _ball_at(o, e.vel, e.rad + 1.6, 0.0, 0.7, 0.3)

func _aimed_deep(o: Vector3, v: Vector3, r: float, life: float, cost: float) -> void:
	var a := Vector3(o.x, o.y * LOW, o.z); var u := Vector3(v.x, v.y * LOW, v.z); var uu := u.length_squared(); var t := clampf(-a.dot(u) / uu, 0.0, life) if uu > 0.01 else 0.0
	if (a + u * t).length() < r + 0.6 + _quick * minf(t + 0.1, 1.0): _ball_at(o, v, r, 0.0, life, cost, LOW)

func _pay_deep(s: Vector3, t0: float, u: Vector3, far: float) -> float:
	var all := 0.0; _soon = INF; var t1 := t0 + far / _quick; var end := s + u * far; var i := 0; var n := _s3.size()
	while i < n:
		var a := maxf(_s3[i + 7], t0); var b := _s3[i + 8]
		if b >= a:
			var k := _s3[i + 10]; var p := Vector3(_s3[i], _s3[i + 1], _s3[i + 2]); var v := Vector3(_s3[i + 3], _s3[i + 4] * k, _s3[i + 5]); var r := _s3[i + 6]; var best := INF; var at := a
			if a < t1:
				var w := Vector3(u.x, u.y * k, u.z) * _quick; var o := p - s; o.y *= k; o += w * t0; var d := v - w; var dd := d.length_squared(); var t := clampf(-o.dot(d) / dd, a, minf(b, t1)) if dd > 0.01 else a; best = (o + d * t).length(); at = t
			if b > t1:
				var o := p - end; o.y *= k; var vv := v.length_squared(); var t := clampf(-o.dot(v) / vv, maxf(a, t1), b) if vv > 0.01 else maxf(a, t1); var q := (o + v * t).length(); if q < best: best = q; at = t
			if best < r: all += _s3[i + 9] * exp(-FADE * at); _soon = minf(_soon, at)
			elif best < r + 0.35: all += _s3[i + 9] * exp(-FADE * at) * 0.2
		i += 11
	return all

func _decide_deep(m: Mate, ready: bool) -> void:
	var to := _want if _want.is_finite() else _from; var gap := _from.distance_to(to); var best: Array = []; var bs := INF; _peril = _c3[0][2]; var plan: Array = _c3[1] if _c3.size() % 2 == 0 and not _settled else _c3[0]
	for q in _c3:
		var v: float = q[2] * skill.care + clampf(((_from + q[0] * q[1]).distance_to(to) - gap) / 7.0, -1.0, 1.0) * 0.14 + rng.randf() * 0.02 - (0.05 * _far_way.dot(q[0]) if q[1] > 0.0 else 0.0); if v < bs: bs = v; best = q
	if plan[2] < 0.05 or is_same(plan, best): _way = Vector3.INF; _far_way = Vector3.ZERO
	else: _way = _from + best[0] * best[1]; _way_t = _t; _far_way = best[0]
	if not ready or best[2] < (0.42 if m.dashes >= 2.0 else 0.75) or best[3] > 0.3: return
	var top: float = best[2] - 0.3; var way := Vector3.ZERO
	for i in range(1, _c3.size(), 4): var u: Vector3 = _c3[i][0]; var v := _pay_deep(_from + u * DASH, DASH_T, u, 1.0) + _wall_deep(u * DASH); if v < top: top = v; way = u
	if way != Vector3.ZERO: _out.dash = way; _dash_cd = 0.32; _way = Vector3.INF; why = "dash, " + why
var _far_way := Vector3.ZERO
