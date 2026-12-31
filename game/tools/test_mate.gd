extends "res://tools/test_play.gd"
## The AI teammate, checked in the running world: its body, its shots, its wounds and what it does to a run.
##   node tools/play.js --play=test_mate mate_basics
var M: Mate

func is_so(n: String, ok: bool, saw = null) -> void: check(n if ok or saw == null else "%s   %s" % [n, saw], ok)

func mate(role := "auto") -> Mate:
	Mates.I.clear(); Mates.I.call_in(role); M = Mates.I.list[0]; return M

func s_mate_basics() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); calm()
	is_so("it can be called", Mates.I.can_call() == ""); mate(); await wait(0.5)
	is_so("it stands beside you", M.global_position.distance_to(P.global_position) < 6.0 and M.is_on_floor(), M.global_position - P.global_position)
	is_so("and there is only one of them", Mates.I.can_call() != "" and Game.players().size() == 1 and Game.crew().size() == 2)
	P.global_position += Vector3(12, 0.3, 0); await wait(3.0)
	is_so("it follows you", M.global_position.distance_to(P.global_position) < 7.0, M.global_position.distance_to(P.global_position))
	var e := still("thug", o + Vector3(0, 0, -14)); var had: float = Game.stats.dmg; await wait(3.0)
	is_so("it shoots a monster, and the damage is not yours", e.hp < e.maxhp and Game.stats.dmg == had and Combat.I.hits.is_empty() and Game.combo == 0, [e.hp, e.maxhp])
	Mates.I.dismiss(M); await wait(0.2); is_so("it leaves", Mates.I.list.is_empty() and Mates.here.is_empty() and Mates.I.can_call() == "")