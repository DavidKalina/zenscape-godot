extends "res://scripts/endless/flyby_camera.gd"
## Cut in recording time so the slow crossing and the cuts stay together
## when the pilot changes speed. All three views use the same delay buffer.
var avoid := Vector3.INF
## Lift low cameras over tall meadow cover. The deck keeper can also
## film from the river below, even on a flight with no request.
var cover_height := 0.0
var bridge_keeper: Node3D

const GROUND_LEAD := 0.78
const DEPART := 0.33
const FOLLOW := 1.45
const REACTION := 3.6
const SEATED_HEIGHT := 1.1
var placed := false
var close_pass := false
var contact := false
var last_frame: Texture2D
var _ground := false
var _tight := false
var _eye := Vector3.ZERO
var _approach_eye := Vector3.ZERO
var _foreground := false
var _lens := CameraAttributesPractical.new()
var _side := Vector3.ZERO
var _way := Vector3.ZERO
var _end := 0.0

func _init() -> void:
	_lens.dof_blur_near_enabled = true
	_lens.dof_blur_near_distance = 8.0
	_lens.dof_blur_near_transition = 5.0
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_far_transition = 16.0
	_lens.dof_blur_amount = 0.18

func clear() -> void:
	super.clear()
	camera.attributes = null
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
	var opening := not placed
	if opening:
		if not approach: return null
		var perch := home
		# Film the single bridge underpass looking up from the channel.
		if (who == bridge_keeper or who.ask == ["bridge"]) and p.y < home.y:
			perch.y = float(floor_at.call(home))
		_place(velocity,perch,p,lead,floor_at)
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
			camera.attributes = null
			# Choose the lens once. If they won't fit together at the
			# crossing, use the ground position for a tight underside shot.
			var pass_by := p+velocity*maxf(0.0,lead)-_eye
			_tight = pass_by.normalized().y > 0.63 or pass_by.length() > 30.0
		if not _ground:
			_approach(p)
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
		# The copy viewport reads the previous draw. Prime it first so
		# the cut never opens on black or on the last visitor's flight.
		if opening:
			source.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			record()
	var frame := delayed(delay)
	if frame != null: last_frame = frame
	return last_frame

# Hold the eye still and pan up as the plane arrives. For low passes the
# long lens would look through the grass, so keep the tight near clip.
func _approach(p: Vector3) -> void:
	camera.global_position = _approach_eye
	var offset := p-_approach_eye
	var distance := offset.length()
	# Keep the wings sharp against a hillside as the plane comes closer.
	_lens.dof_blur_far_distance = distance+4.0
	_aim(p+_way*0.8-Vector3.UP*0.5,4.1+0.025*distance)
	if not _foreground: return
	# Reveal the foreground gradually as the sightline clears the grass.
	var past_blades := (0.45+cover_height)*distance/maxf(0.01,offset.y)
	camera.near = minf(camera.near,maxf(4.1,past_blades))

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
		var ground := float(floor_at.call(eye))
		eye.y = maxf(home.y,ground+cover_height)+1.78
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
	# Keep inside the spectator's detailed grass patch, on the approach
	# side of their perch. Stay near the deck for bridges and airships.
	_approach_eye = home-_way*9.3-_side*6.0
	var floor_y := float(floor_at.call(_approach_eye))
	_approach_eye.y = maxf(floor_y+cover_height,home.y-6.0)+SEATED_HEIGHT
	# On a rising bank the flowers can fill the entire long-lens shot.
	# Check the sightline once per pass, while choosing the camera.
	_foreground = true
	var sight := _approach_eye.direction_to(p)
	for metres in [8.0,16.0,32.0]:
		var point: Vector3 = _approach_eye+sight*metres
		if point.y < float(floor_at.call(point))+1.8+cover_height:
			_foreground = false
			break
	camera.attributes = _lens
