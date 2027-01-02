extends RefCounted
## One body/RID and one enemy id. A piercing shot can cross any number of the
## house's panels, but pays for just one hit. Coordinates below are metres
## in the imported rest model (+Y up, face at -Z). Convert through the bind
## transform, not through assumptions about the Blender bone axes.

const BLADE_RADIUS := 2.6512
# The folded hubs run 5.869–5.891 m either side of the centreline. Allow
# part of the player's 0.38 m radius, and never extend past the warning.
const MOW_HALF_WIDTH := 8.75
const CONTACT_RADIUS := BLADE_RADIUS + 0.21

class HitPanel:
	var bone: int
	var bind: Transform3D
	var shape: CollisionShape3D
	var bounds: AABB
	var inverse: Transform3D
	var solid := false
	var leg := false
	var prev: Vector3
	var cutter := false

var sk: Skeleton3D
var body: AnimatableBody3D
var panels: Array[HitPanel] = []
var cutters: Array[HitPanel] = []
var last_at := {}              # pid -> where they were a step ago. One screen can judge more than one of the crew
var swept := {}                # pid -> this run has been checked against them before
var extent := 6.0

func _init(s: Skeleton3D, b: AnimatableBody3D) -> void:
	sk = s
	body = b
	# The four corner posts are 5.963 m apart in both horizontal axes.
	_box("house", Vector3(0, 2.04, 0), Vector3(5.96, 3.76, 5.96), true)
	_box("house", Vector3(0, 0.12, 0), Vector3(6.16, 0.29, 6.16), true)
	_box("house", Vector3(3.22, 1.33, 0.44), Vector3(0.55, 1.96, 2.95), true)
	for side in [-1, 1]:
		_box("house", Vector3(0, 4.65, side * 1.57), Vector3(6.36, 0.24, 3.54), true, Basis(Vector3.RIGHT, side * 0.45))
	_box("house", Vector3(0, 4.14, 0), Vector3(5.94, 0.57, 4.43), true)
	_box("house", Vector3(0, 4.68, 0), Vector3(5.94, 0.56, 2.16), true)
	_box("house", Vector3(0.05, 4.84, -2.12), Vector3(1.0, 1.04, 0.96))
	_box("chimney", Vector3.UP * 0.35, Vector3(0.31, 1.20, 0.34))
	_box("chimney", Vector3(-0.38, 1.33, 0), Vector3(0.31, 1.02, 0.34), false, Basis(Vector3.BACK, 0.80))
	_box("chimney", Vector3(-1.28, 1.64, 0), Vector3(1.19, 0.33, 0.34))
	_box("chassis", Vector3(0, -0.18, 0), Vector3(2.62, 1.58, 2.46), true)
	for id in ["FL", "FR", "BL", "BR"]:
		_link("thigh_" + id, "shin_" + id, 1.15, true)
		_link("shin_" + id, "foot_" + id, 0.85)
		var foot := sk.get_bone_global_rest(sk.find_bone("foot_" + id)).origin
		var radial := Vector3(foot.x, 0, foot.z).normalized()
		_box("foot_" + id, radial * 0.06 + Vector3.DOWN * 0.14, Vector3(0.91, 0.47, 1.40), false, Basis.looking_at(radial))
	for id in ["fan", "port"]:
		# The sleeve slides 1 m during the wind-up. Both halves retain
		# their true lengths, as does the exposed lower piston.
		var side := 1.0 if id == "fan" else -1.0
		_box("arm_" + id, Vector3(0.81 * side, -0.09, 0), Vector3(1.59, 0.22, 0.22))
		_box("sleeve_" + id, Vector3(-0.10 * side, 0, 0), Vector3(1.72, 0.26, 0.26))
		_box("head_" + id, Vector3.ZERO, Vector3(1.46, 1.48, 1.42), true)
		_link("rod_" + id, "blade_" + id, 0.27)
		_box("rod_" + id, Vector3(side * 0.35, -2.79, 0), Vector3(1.49, 1.03, 1.41))
		# The long bar itself can catch shots or melee attacks. The
		# swept circle below belongs only to the telegraphed charge.
		_box("blade_" + id, Vector3.ZERO, Vector3(BLADE_RADIUS * 2, 0.15, 0.47), false, Basis(Vector3.UP, deg_to_rad(9.0 if id == "fan" else -6.0)))
		cutters.append(panels.back())
		cutters.back().cutter = true
	_box("head_port", Vector3(0, 0.04, -0.87), Vector3(0.98, 0.96, 0.44))
	_box("head_fan", Vector3(0.98, 0.08, 0), Vector3(0.68, 0.72, 0.72))
	sync()

func _link(id: String, child: String, width: float, solid := false) -> void:
	var diff := sk.get_bone_global_rest(sk.find_bone(child)).origin - sk.get_bone_global_rest(sk.find_bone(id)).origin
	_box(id, diff * 0.5, Vector3(width, diff.length() + 0.12, width * 0.95), solid, Basis(Quaternion(Vector3.DOWN, diff.normalized())))

func _box(id: String, offset: Vector3, size: Vector3, solid := false, axes := Basis.IDENTITY) -> void:
	var p := HitPanel.new()
	p.bone = sk.find_bone(id)
	var rest := sk.get_bone_global_rest(p.bone)
	p.bind = rest.affine_inverse() * Transform3D(axes, rest.origin + offset)
	p.solid = solid
	p.leg = id.begins_with("shin") or id.begins_with("foot") or id.begins_with("rod")
	p.bounds = AABB(-size * 0.5, size)
	var box := BoxShape3D.new()
	box.size = size
	p.shape = CollisionShape3D.new()
	p.shape.name = "HURT_%s_%02d" % [id, panels.size()]
	p.shape.shape = box
	body.add_child(p.shape)
	panels.append(p)

func sync() -> void:
	var root := body.global_transform.affine_inverse() * sk.global_transform
	extent = 0.0
	for p in panels:
		var pose := root * sk.get_bone_global_pose(p.bone) * p.bind
		if p.cutter:
			p.prev = p.shape.position
		p.shape.transform = pose
		p.inverse = pose.affine_inverse()
		extent = maxf(extent, Vector2(pose.origin.x, pose.origin.z).length() + 0.5 * p.bounds.size.length() * pose.basis.x.length())

func reset_run(crew: Array) -> void:
	last_at.clear()
	swept.clear()
	for p in crew: last_at[p.pid] = p.global_position

## During a charge the lane is fixed in the telegraphed direction. Sweep the
## front and both cutters against the player's relative motion, once per run.
func ram(was: Vector3, now: Vector3, yaw: float, width: float, feet: Vector3, pid: int) -> bool:
	var inv := Basis(Vector3.UP, -yaw)
	var a: Vector3 = inv * (last_at.get(pid, feet) - was)
	var b := inv * (feet - now)
	last_at[pid] = feet
	var first := not swept.has(pid)
	swept[pid] = true
	var front := AABB(Vector3(-3.22, -1.6, -3.10), Vector3(6.44, 9.6, 3.10))
	if front.intersects_segment(a, b) != null: return true
	for part in cutters:
		var start := a - inv * (part.shape.position if first else part.prev)
		var end := b - inv * part.shape.position
		# Limit time of contact to the visible lane and the disc's height.
		# The centre stays on the bone, including when the arm moves sideways.
		var enter := 0.0
		var leave := 1.0
		for axis in [Vector4(a.x, b.x, -width, width), Vector4(start.y, end.y, -1.85, 0.13)]:
			var d: float = axis.y - axis.x
			if absf(d) < 0.00001:
				if axis.x < axis.z or axis.x > axis.w: leave = -1.0
			else:
				var t0: float = (axis.z - axis.x) / d
				var t1: float = (axis.w - axis.x) / d
				enter = maxf(enter, minf(t0, t1))
				leave = minf(leave, maxf(t0, t1))
		if enter > leave: continue
		start.y = 0
		end.y = 0
		var q := Geometry3D.get_closest_point_to_segment(Vector3.ZERO, start.lerp(end, enter), start.lerp(end, leave))
		if q.length_squared() <= CONTACT_RADIUS * CONTACT_RADIUS: return true
	return false

## A segment swept with a radius. Unlike the old capsule, the empty space
## under the chassis stays open. Ray weapons query the same boxes in Jolt.
func cast(a: Vector3, b: Vector3, radius: float, camera := false) -> Vector3:
	var inv := body.global_transform.affine_inverse()
	var start := inv * a
	var finish := inv * b
	var best := INF
	var point := Vector3.INF
	for p in panels:
		if camera and not p.solid: continue
		var at := p.inverse * start
		var bounds := p.bounds.grow(radius * p.inverse.basis.x.length())
		if bounds.has_point(at): return a
		var h = bounds.intersects_segment(at, p.inverse * finish)
		if h == null: continue
		var q: Vector3 = p.shape.transform * h
		var dist := q.distance_squared_to(start)
		if dist < best:
			best = dist
			point = q
	return body.global_transform * point if point.is_finite() else Vector3.INF

## Nearest surface in reach. A sword can catch a leg without the house
## centre being in its arc. Test the axis as well for narrow swings.
func nearest(at: Vector3, dir := Vector3.ZERO, reach := INF, cone := 360.0) -> Vector3:
	var origin := body.global_transform.affine_inverse() * at
	var best := INF
	var point := Vector3.INF
	for p in panels:
		var v := (p.inverse * origin).clamp(p.bounds.position, p.bounds.end)
		var q := p.shape.transform * v
		var o := q - origin
		if dir != Vector3.ZERO:
			o.y *= 0.6
			if o.length() > reach: continue
			if cone < 360.0 and o.length() > 0.7 and o.angle_to(dir * Vector3(1, 0.6, 1)) > deg_to_rad(cone * 0.5): continue
		var dist := o.length_squared()
		if dist < best:
			best = dist
			point = q
	if point.is_finite(): return body.global_transform * point
	return cast(at, at + dir * reach, 0.0) if dir != Vector3.ZERO and is_finite(reach) else Vector3.INF

## Soft horizontal separation only. No kinematic platform impulses when a
## 30 m/s charge passes, and no invisible wall in the space between feet.
func separate(feet: Vector3, dt: float) -> Vector3:
	var point := body.global_transform.affine_inverse() * (feet + Vector3.UP * 0.85)
	var move := Vector3.ZERO
	for p in panels:
		if not p.leg and not p.solid: continue
		var center := p.shape.position
		var local := p.inverse * point
		var nearest_pt := p.shape.transform * local.clamp(p.bounds.position, p.bounds.end)
		if absf(nearest_pt.y - point.y) > 0.79: continue
		var off := point - nearest_pt
		off.y = 0
		var gap := off.length()
		if gap >= 0.36: continue
		if gap < 0.001:
			off = point - center
			off.y = 0.0
			if off.length_squared() < 0.0001: off = Vector3.FORWARD
		move += off.normalized() * (0.36 - gap)
	return (body.global_basis * move).limit_length(8.0 * dt)
