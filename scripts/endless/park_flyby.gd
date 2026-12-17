extends "res://scripts/endless/flyby_camera.gd"
## The flyby camera for any of the park's people: it stands on whichever
## side of them looks past `avoid` (the camper's tent) at the plane.
var avoid := Vector3.INF

const MIN_SHOT := 3.5
## How long the take runs on after the crossing: settled on the person after
## a close one, following the plane out after a wide one.
const REACTION := 3.6
const FOLLOW := 2.4
var placed := false
var hold_until := 0.0
var close_pass := false
var last_frame: Texture2D

func clear() -> void:
	super.clear()
	placed = false
	close_pass = false
	last_frame = null

# One continuous take. Track the dive even if the pilot adjusts course.
# Slow the crossing like the bridge, then stay for the entire catch or spin.
func step(dt: float, p: Vector3, velocity: Vector3, who, floor_at: Callable, approach: bool) -> Texture2D:
	clock += dt
	if not placed:
		if not approach: return null
		hold_until = clock+MIN_SHOT
		_place(velocity,who.home,p,floor_at)
	var home: Vector3 = who.home
	var offset := p-home
	if event < 0.0 and (who.reacting() or offset.dot(velocity)>=0.0 or velocity.length()<10.0 or offset.length()>320.0):
		event = clock
		# At a distance the two subjects won't fit together. Finish
		# following the plane, then return to the live portrait.
		close_pass = offset.length() < 16.0 or who.reacting()
		hold_until = maxf(hold_until,clock+(REACTION if close_pass else FOLLOW))
	var elapsed := clock-event if event>=0.0 else 0.0
	var delay := 0.36+(minf(0.46,elapsed*0.5) if close_pass else 0.0)
	if event>=0.0:
		if close_pass and who.busy(): hold_until = maxf(hold_until,clock+0.15)
		if clock-delay > hold_until:
			clear()
			return null
	if clock >= next:
		# Widen before the crossing and ease onto the person without
		# whipping the lens around to follow the departing plane.
		var near := 1.0-smoothstep(3.0,19.0,offset.length())
		var settle := smoothstep(0.0,0.31,elapsed) if close_pass else 0.0
		var focus := maxf(0.58*near,settle)
		var target := p.lerp(home+Vector3.UP*1.85,focus)
		var height := lerpf(5.5+near*2.0,5.2,settle)
		var aim := target-camera.global_position
		if aim.length_squared()>0.01:
			camera.look_at(target,Vector3.BACK if absf(aim.normalized().y)>0.995 else Vector3.UP)
			camera.fov = clampf(rad_to_deg(2.0*atan(height*0.5/aim.length())),1.0,80.0)
			camera.near = minf(aim.length()*0.35,clampf(aim.length()-20.0,3.5,16.0))
		record()
	var frame := delayed(delay)
	if frame != null: last_frame = frame
	return last_frame

func _place(velocity: Vector3, home: Vector3, p: Vector3, floor_at: Callable) -> void:
	var way := Vector3(velocity.x,0,velocity.z).normalized()
	if way.is_zero_approx(): way = Vector3.FORWARD
	var best := -INF
	for side: float in [1.0,-1.0]:
		var eye := home+Vector3(way.z,0,-way.x)*9.5*side+way*3.0
		eye.y = maxf(home.y,float(floor_at.call(eye.x,eye.z)))+3.3
		var clear_by := 100.0
		if avoid != Vector3.INF:
			clear_by = minf(
				Geometry3D.get_closest_point_to_segment(avoid,eye,p).distance_to(avoid),
				Geometry3D.get_closest_point_to_segment(avoid,eye,home).distance_to(avoid))
		if clear_by > best:
			best = clear_by
			camera.global_position = eye
	placed = true
