extends "res://scripts/endless/island_flyby.gd"
## The island camera for any of the park's people: it stands on whichever
## side of them looks past `avoid` (the camper's tent) at the plane.
var avoid := Vector3.INF

func _frame(p: Vector3, velocity: Vector3, home: Vector3, floor_at: Callable, elapsed: float) -> void:
	if not placed:
		var way := Vector3(velocity.x,0,velocity.z).normalized()
		if way.is_zero_approx(): way = Vector3.FORWARD
		var best := -INF
		for side: float in [1.0,-1.0]:
			var eye := home+Vector3(way.z,0,-way.x)*9.5*side+way*3.0
			eye.y = maxf(home.y,float(floor_at.call(eye.x,eye.z)))+2.4
			var clear_by := 100.0
			if avoid != Vector3.INF:
				clear_by = minf(
					Geometry3D.get_closest_point_to_segment(avoid,eye,p).distance_to(avoid),
					Geometry3D.get_closest_point_to_segment(avoid,eye,home).distance_to(avoid))
			if clear_by > best:
				best = clear_by
				camera.global_position = eye
		placed = true
	super._frame(p,velocity,home,floor_at,elapsed)
	# A long lens on a far plane looks past grass and tent at its own feet.
	camera.near = clampf(camera.global_position.distance_to(p)-30.0,0.05,16.0)
