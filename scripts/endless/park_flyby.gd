extends "res://scripts/endless/flyby_camera.gd"
## Cut in recording time so the slow crossing and the cuts stay together
## when the pilot changes speed. All three views use the same delay buffer.
var avoid := Vector3.INF

const GROUND_LEAD := 0.78
const DEPART := 0.33
const FOLLOW := 1.45
const REACTION := 3.6
var placed := false
var close_pass := false
var contact := false
var last_frame: Texture2D
var _ground := false
var _tight := false
var _eye := Vector3.ZERO
var _side := Vector3.ZERO
var _way := Vector3.ZERO
var _end := 0.0

func clear() -> void:
	super.clear()
	placed = false
	close_pass = false
	contact = false
	_ground = false
	last_frame = null

func step(dt: float, p: Vector3, velocity: Vector3, who, floor_at: Callable, approach: bool) -> Texture2D:
	clock += dt
	var home: Vector3 = who.home
	var offset := p-home
	var lead := -offset.dot(velocity)/maxf(1.0,velocity.length_squared())
	if not placed:
		if not approach: return null
		_place(velocity,home,p,lead,floor_at)
		placed = true
	if event < 0.0 and (who.reacting() or lead <= 0.0 or velocity.length()<10.0 or offset.length()>320.0):
		event = clock
		close_pass = offset.length() < 16.0 or who.reacting()
		_end = event+FOLLOW
	var elapsed := clock-event if event>=0.0 else 0.0
	var delay := 0.36+(minf(0.46,elapsed*0.5) if close_pass else 0.0)
	if who.cheer > 5.90 and not who.reacting() and not contact:
		clear()
		return null
	if event>=0.0:
		if who.reacting() and elapsed < DEPART:
			contact = true
			_end = event+REACTION
		if contact and who.busy(): _end = maxf(_end,clock+0.15)
		# A successful request gets a live reaction. Let the delayed plane
		# cross first, leaving time for the applause and pickup cue.
		var cheering: bool = who.cheer >= 0.0 and not contact
		if clock-delay > _end or (cheering and elapsed-delay > 0.14):
			clear()
			return null
	# The last buffered frames still play after the camera stops.
	# Contact can extend the shot while the person is busy.
	if clock >= next and (event < 0.0 or contact or clock <= _end):
		if not _ground and (lead <= GROUND_LEAD or event >= 0.0):
			_ground = true
			# Choose the lens once. If they won't fit together at the
			# crossing, use the ground position for a tight underside shot.
			var pass_by := p+velocity*maxf(0.0,lead)-_eye
			_tight = pass_by.normalized().y > 0.63 or pass_by.length() > 30.0
		if not _ground:
			# Front quarter, leaving space on the side the nose points to.
			_track(p,_way*10.0+_side*7.5+Vector3.UP*3.6,4.6)
		elif contact:
			# Keep the catch or rebound in shot instead of leaving with the plane.
			camera.global_position = _eye+Vector3.UP*1.7
			_aim(home+Vector3.UP*1.85,5.2)
		elif elapsed < DEPART:
			_from_grass(p,home)
		else:
			# Pull away behind the wing, keeping the same direction across frame.
			var pull := smoothstep(DEPART,FOLLOW,elapsed)
			_track(p,_side*8.0-_way*(5.0+8.0*pull)+Vector3.UP*(4.0+4.0*pull),4.2+3.0*pull)
		record()
	var frame := delayed(delay)
	if frame != null: last_frame = frame
	return last_frame

func _track(p: Vector3, offset: Vector3, height: float) -> void:
	camera.global_position = p+offset
	_aim(p+_way*0.75,height)

func _aim(target: Vector3, height: float, up := Vector3.UP) -> void:
	var distance := camera.global_position.distance_to(target)
	camera.look_at(target,up)
	camera.fov = minf(85.0,rad_to_deg(2.0*atan(height*0.5/distance)))
	camera.near = maxf(0.2,distance-4.0)

func _from_grass(p: Vector3, home: Vector3) -> void:
	camera.global_position = _eye
	var aim := p-_eye
	var distance := maxf(aim.length(),0.1)
	if _tight and distance > 5.0:
		# Tilt the up axis towards the camera side so an overhead pass
		# keeps travelling across the frame even through the zenith.
		_aim(p+_way*0.55,6.5+0.04*distance,Vector3.UP+_side)
		return
	# Let the plane travel across the sky above the spectator. On a wide
	# pass tighten on the plane; on a high one let the horizon fall away.
	var near := 1.0-smoothstep(18.0,55.0,distance)
	var witness := home+Vector3.UP*1.7-_eye
	var direction := aim.normalized()
	var angle := direction.angle_to(witness)
	var fov := lerpf(16.0,47.0,near)
	fov = maxf(fov,rad_to_deg(2.0*atan(2.8/distance)))
	camera.fov = minf(85.0,fov)
	var weight := minf(0.52,deg_to_rad(camera.fov)*0.33/maxf(0.01,angle))*near
	var target := direction.lerp(witness.normalized(),weight).normalized()
	if absf(target.y)>0.99 or target.is_zero_approx():
		target = (target-_side*0.2).normalized()
	camera.look_at(_eye+target)
	camera.near = minf(distance*0.35,2.3)

func _place(velocity: Vector3, home: Vector3, p: Vector3, lead: float, floor_at: Callable) -> void:
	_way = Vector3(velocity.x,0,velocity.z).normalized()
	if _way.is_zero_approx(): _way = Vector3.FORWARD
	var crossing := p+velocity*lead
	var best := -INF
	for sign_x: float in [1.0,-1.0]:
		var side := Vector3(_way.z,0,-_way.x)*sign_x
		var eye := home+side*3.8+_way*6.5
		# A bridge, balloon or raft has no meadow at the spectator's feet.
		var ground := float(floor_at.call(eye.x,eye.z))
		eye.y = maxf(home.y,ground)+1.78
		var score := clampf((home-crossing).dot(side),-6.0,6.0)
		if avoid != Vector3.INF:
			var clearance := minf(
				Geometry3D.get_closest_point_to_segment(avoid,eye,p).distance_to(avoid),
				Geometry3D.get_closest_point_to_segment(avoid,eye,home).distance_to(avoid))
			score -= 6.0*maxf(0.0,3.0-clearance)
		if score > best:
			best = score
			_eye = eye
			_side = side
