extends RefCounted
## Only active after an opt-in room relay has advertised this protocol.
## Numeric events, no names, positions, text input, save contents or network identifiers.
var enabled := false
var active := false
var _start := 0
var _due := 0
var _last_sample := 0
var _privacy := 0
var _seq := 0
var _lost := 0
var _prev := []
var _queue := []
var _last := []
var _totals := {}
var _reasons := {}
var _attacker := ""
var _attacker_boss := false
var _permitted := false
var _start_damage := 0.0
var _start_kills := 0
var _fight := 0
var _last_action := -1
var _engaged := 0
var _hits := 0
var _blocked := 0
var _casts := 0
var _schema := 0
var _run := ""
var _rev := 0


func connect_room(available: bool) -> void:
	enabled = available
	active = false
	_privacy = 0
	_seq = 0
	_rev = 0

func allowed() -> bool:
	if OS.has_feature("web"):
		return Count.on() and not bool(JavaScriptBridge.eval("navigator.globalPrivacyControl===true || navigator.doNotTrack==='1'", true))
	return OS.get_environment("PAWA_PLAYTEST") == "1" or OS.get_cmdline_user_args().has("--playtest")

func clock() -> int: return maxi(0, Time.get_ticks_msec() - _start)

func event(code: int, args: Array, ms := -1) -> void:
	if not active: return
	if _queue.size() >= 160:
		_lost += 1
		return
	_queue.append([code, clock() if ms < 0 else ms] + args)

func _begin() -> void:
	active = true
	_start = Time.get_ticks_msec()
	_due = 0
	_run = Game.world
	_rev += 1
	_sent = 0
	_last_sample = 0
	_start_damage = Game.stats.dmg
	_start_kills = Game.stats.kills
	_fight = 0
	_last_action = -1
	_engaged = 0
	_hits = 0
	_casts = 0
	_blocked = 0
	_prev = []
	_last = []

	_totals = {}
	_reasons = {}
	_attacker = ""
	_attacker_boss = false
	_lost = 0
	_queue = []
	_schema = Mods.order.size()
	Game.toast(Loc.t("Playtest recording on. Disable Play counts in Settings."), Color("99d9ff"))
	_sample(true)
	_flush(false)

func step() -> void:
	if not enabled or not Net.online: return
	var now := Time.get_ticks_msec()
	if now >= _privacy:
		_privacy = now + 1000
		_permitted = allowed()
		if not _permitted:
			if active: stop(false)
			return
	if not Game.playing or Game.practice or not is_instance_valid(Game.player) or Game.powers.size() < 2 or (Game.run.get("cheat", false) and not Game.test_mode):
		if active: stop(true)
		return
	if active and _run != Game.world:
		stop(true)
	if not active:
		if not _permitted: return
		_begin()
		return
	if now >= _due:
		_sample(false)
		if _queue.size() >= 36 or clock() - _sent >= 5000: _flush(false)

func mark(code: int) -> void:
	if not active or not Game.playing: return
	event(9,[code])
	Game.toast([Loc.t("Marked a highlight"),Loc.t("Marked a setback"),Loc.t("Build ready"),Loc.t("Marked teamwork"),Loc.t("Wanted a change"),Loc.t("Found a combo")][code],Color("a3efff"))
	_flush(false)

func _mod(id: String) -> int: return int(Mods.index.get(Mods.base(id), -1))

func _hand(p: Power) -> Array:
	var row := []
	for id in p.slots:
		if id != "": row.append([_mod(id), Mods.left(id) if p.spends else -1])
	return row

func _gear() -> void:
	if not active or Game.powers.size() < 2: return
	var a: Power = Game.powers[0]
	var b: Power = Game.powers[1]
	a.lab_collect = true
	b.lab_collect = true
	var state := [a.pot.mana,b.pot.mana,_hand(a),_hand(b)]
	if _prev != state:
		# Resolve accumulated attempts against the previous loadout.
		_drain()
		_prev = state
		event(2,state)

func _sample(force: bool) -> void:
	if not is_instance_valid(Game.player) or Game.powers.size() < 2: return
	_due = Time.get_ticks_msec() + 1000
	var pl = Game.player
	var a: Power = Game.powers[0]
	var b: Power = Game.powers[1]
	var area := 0
	if World.I:
		var at: Vector3 = pl.global_position
		area = World.I.biome(at.x,at.z,at.y)
	var hp := clampi(roundi(pl.hp * 100.0 / maxf(pl.max_hp,1.0)),0,100)
	var snap := [hp,roundi(a.mana),roundi(b.mana),Game.gold,area,roundi(Game.stats.dmg - _start_damage),int(Game.stats.kills) - _start_kills,_casts,_hits,_fight,_engaged,_blocked]
	_last.append([clock(),hp,roundi(a.mana+b.mana),_hits,_casts])
	if _last.size() > 16: _last.pop_front()
	_gear()
	# A mark, boss or down can trigger a network flush at any time.
	# Keep the sampling interval independent of those flushes.
	if force or clock() - _last_sample >= 5000:
		_last_sample = clock()
		event(1,snap,_last_sample)

func _action() -> void:
	var s := clock() / 1000
	if s == _last_action: return
	_fight += mini(s - _last_action, 3)
	_engaged += 1
	_last_action = s

func cast(i: int,p: Power, success: bool) -> Array:
	if not active: return []
	if p.lab_wait:
		# The same pressed trigger automatically polls until mana recovers.
		_reason(i,p,1,[])
		return []
	_action()
	var skipped := []
	for k in p.lab_skip:
		if k >= 0 and k < p.slots.size() and p.slots[k] != "": skipped.append(_mod(p.slots[k]))
	if not success:
		_blocked += 1
		var spent := p.slots.any(Mods.spent) and not p.slots.any(func(s): return s != "" and not Mods.spent(s) and Mods.is_shot(Mods.get_mod(s)))
		var reason := 1 if not skipped.is_empty() else (2 if spent else (3 if p.said_no() else 4))
		_reason(i,p,2 if reason==1 else (4 if spent else 5),skipped)
		_accum([i,reason,skipped],0,0)
		return []
	if not skipped.is_empty(): _reason(i,p,3,skipped)
	_casts += 1
	var ids := []
	for trace in p.trace:
		var k: int = trace[0]
		if k >= 0 and k < p.slots.size() and p.slots[k] != "" and ids.size()<24: ids.append(_mod(p.slots[k]))
	var tag := [i,0,ids]
	_accum(tag,1,0)
	return tag

func _reason(i: int,p: Power,status: int,skipped: Array) -> void:
	# Group repeated polls with the same requirement. Retain the first
	# timestamp and balance, even when the poll repeats after regeneration.
	var needed := roundi(p.lab_need)
	var tag := [i,status,needed,skipped]
	if not _reasons.has(tag):
		if _reasons.size() >= 32:
			_lost += 1
			return
		_reasons[tag] = [clock(),roundi(p.lab_balance),0]
	var record: Array = _reasons[tag]
	record[2] += 1

func _accum(tag: Array,n: int,damage: int) -> void:
	if not _totals.has(tag):
		if _totals.size() >= 48:
			_lost += 1
			return
		_totals[tag] = [0,0,0,clock()]
	var stats: Array = _totals[tag]
	stats[0] += n
	stats[1] += damage
	stats[2] += 1

func strike(tag: Array,dmg: float) -> void:
	if active and not tag.is_empty() and dmg > 0.0: _accum(tag,0,clampi(roundi(dmg),0,1000000000))

func received(src = null) -> void:
	if active:
		_hits += 1
		_attacker = ""
		_attacker_boss = false
		if is_instance_valid(src) and src is Enemy:
			_attacker = src.type
			_attacker_boss = src.boss
		_action()

func down() -> void:
	if not active: return
	var enemy_index := EnemyDB.E.keys().find(_attacker) if not _attacker_boss and _attacker != "" else -1
	var boss_index := Geo.BOSS_NAME.keys().find(_attacker) if _attacker_boss else -1
	event(4,[_last.duplicate(),_hits,_casts,enemy_index,boss_index])
	_attacker = ""
	_attacker_boss = false
	_flush(false)

func boss(b, won: bool) -> void:
	if not active: return
	var which := Geo.BOSS_NAME.keys().find(b.type)
	var own: Array = b.shares.get(Net.my_id, b.my_part)
	if own.size() >= 2: event(12,[which,Net.my_id,roundi(own[0]),roundi(own[1])])
	if Net.is_host: event(6,[which,int(won),roundi(b.maxhp),roundi(maxf(b.hp,0.0)),roundi(b.bt)])
	_flush(false)

func pickup(it, id: int) -> void:
	if active and it is String and it.begins_with("m:"):
		event(7,[_mod(it.substr(2)),id,Mods.left(it.substr(2))])

func roll(it, id: int, price: int, level: int) -> void:
	if active and it is String and it.begins_with("m:"):
		event(10,[_mod(it.substr(2)),id,price,level])

func give(it, id: int) -> void:
	if active and it is String and it.begins_with("m:"): event(11,[_mod(it.substr(2)),id])

var _sent := 0
func _drain() -> void:
	for key in _totals:
		var stats: Array = _totals[key]
		event(3,key+stats.slice(0,3),stats[3])
	_totals.clear()
	for key in _reasons:
		var row: Array = _reasons[key]
		event(13,[key[0],key[1],key[2],row[1],key[3],row[2]],row[0])
	_reasons.clear()

func _flush(last: bool) -> void:
	if not active or not Net.ws or Net.ws.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	_drain()
	if not last and _queue.is_empty(): return
	if Net.ws.get_current_outbound_buffered_amount() > 65536: return
	var batch := _queue.slice(0,96)
	var msg := JSON.stringify({"t":"lab1","seq":_seq+1,"age":clock(),"rev":_rev,"size":_schema,"lost":_lost,"end":last,"events":batch})
	if msg.length() > 30000:
		_lost += batch.size()
		_queue = _queue.slice(batch.size())
		return
	if Net.ws.send_text(msg) == OK:
		_seq += 1
		_queue = _queue.slice(batch.size())
		_sent = clock()

func stop(send: bool) -> void:
	if active and send and allowed():
		_sample(true)
		if _queue.size()+_totals.size()+_reasons.size()>96: _flush(false)
		_flush(true)
	if active:
		for p in Game.powers:
			if p is Power: p.lab_collect = false
	active = false
	_queue = []
	_totals = {}
	_reasons = {}
