class_name MateLegs
extends RefCounted
## How an AI teammate gets where it wants to be. Placeholder: straight ahead, and a jump when something is in the way.

var stuck := 0.0

func step(m: Mate, go: Vector3, near: float, run: bool, dt: float) -> Dictionary:
	var o := go - m.global_position; o.y = 0.0; var far := o.length(); if far <= near: stuck = 0.0; return {"wish": Vector3.ZERO, "jump": false, "dash": false, "run": false, "lost": false}
	stuck = stuck + dt if m.get_real_velocity().length() < 1.0 else maxf(stuck - dt, 0.0)
	return {"wish": o / far, "jump": m.is_on_wall() or stuck > 0.6, "dash": false, "run": run, "lost": stuck > 4.0 or far > 70.0}

static func beside(leader: Node3D, rng: RandomNumberGenerator) -> Vector3:
	var o := leader.global_position; var a := rng.randf() * TAU
	for i in 24:
		var r := 2.0 + (i / 8) * 1.2; var x := o.x + cos(a + i * 0.785) * r; var z := o.z + sin(a + i * 0.785) * r; var y := World.I.height(x, z, o.y)
		if not World.I.blocked(x, z, o.y) and not World.I.sea(x, z, o.y, 0.3) and absf(y - o.y) < 2.5: return Vector3(x, y + 0.2, z)
	return o + Vector3.UP * 0.2