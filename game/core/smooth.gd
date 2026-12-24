class_name Smooth
## Bodies move 60 times a second, screens refresh more often. This gives the place in between.
var a := Vector3.INF
var b := Vector3.INF
var tick := -1

func at(p: Vector3, now := Engine.get_physics_frames(), f := Engine.get_physics_interpolation_fraction()) -> Vector3:
	var n := now - tick
	if n > 0: a = p.lerp(b, 1.0 / n) if b.is_finite() else p; b = p; tick = now
	elif not p.is_equal_approx(b): a = p; b = p      # moved outside the physics step: a teleport
	if a.distance_squared_to(b) > 9.0: a = b
	return a.lerp(b, f)
