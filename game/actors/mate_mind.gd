class_name MateMind
extends RefCounted
## What an AI teammate wants, ten times a second at most: where to go, whom to shoot, when to dodge and whom to help. Placeholder: it follows and shoots.

func think(m: Mate, _dt: float) -> Dictionary:
	var out := {"go": Vector3.INF, "near": 3.5, "run": false, "look": Vector3.INF, "fire": [false, false], "dash": Vector3.ZERO, "jump": false, "help": false, "why": "idle"}
	if not is_instance_valid(m.leader): return out
	var far := m.leader.global_position.distance_to(m.global_position); if far > 5.0: out.go = m.leader.global_position; out.run = far > 14.0; out.why = "follow"
	if m.leader.down: out.go = m.leader.global_position; out.near = 1.5; out.run = true; out.help = far < 2.5; out.why = "help"; return out
	var e := Combat.I.nearest(m.center(), 32.0, 0, {}); if e == null or e.is_dummy(): out.look = m.center() + (out.go - m.global_position if out.go.is_finite() else m.aim_flat()) * Vector3(10, 0, 10); return out
	out.look = e.center(); if Combat.I._ray(m.center() + Vector3.UP * 0.4, e.center(), 1).is_empty(): out.fire = [true, false]; out.why = "shoot"
	return out