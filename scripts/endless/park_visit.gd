extends RefCounted
## One visitor per stop. Keep the course marker at home and retrace the
## checked ground on departure, including when the pilot leaves mid-run.
const Person = preload("res://scripts/endless/park_person.gd")
const PlaneFigure = preload("res://scripts/plane_figure.gd")
const CameraRig = preload("res://scripts/endless/park_camera.gd")
const RANGE := 32.0
const PUSH := 0.68
const STEP_AWAY := 2.55
var person: Person
var arrived := -1.0
var _stopped := false
var _returning := false
var _route: Array[Vector3] = []
var _next := 0
var _wing := 0
var _plane := Vector3.ZERO
var _out := Vector3.ZERO
var _side := Vector3.ZERO
var _shutter := false
var _speed := 0.0
var _age := 0.0
var _pace := 0.0
var _hand := 1.0
var _tip := 1.0
var _pushed := false

func reset() -> void:
	if person != null:
		person.position = person.home
		person.running = 0.0
		person.inspect = 0.0
	person = null
	_stopped = false
	_returning = false
	_pushed = false
	_route.clear()

func _path(game: Node3D, start: Vector3, goal: Vector3, who: Person) -> Array[Vector3]:
	var steps: Array[Vector3] = []
	var previous := start
	var count := maxi(1,ceili(start.distance_to(goal)/0.6))
	for i in range(1,count+1):
		var p := start.lerp(goal,float(i)/count)
		p.y = game.floor_at(Vector2(p.x,p.z))
		if not is_finite(p.y) or absf(p.y-previous.y)>0.38 or game.water_at(p,p.y)>p.y: return []
		if game._blocked(p+Vector3.UP) or p.distance_to(who.avoid)<2.7: return []
		steps.append(p)
		previous = p
	return steps

func _invite(game: Node3D, people: Array[Person]) -> void:
	_plane = game.plane_figure.global_position
	var across: Vector3 = game.plane_figure.global_basis.x.slide(Vector3.UP).normalized()
	var radius: float = PlaneFigure.SPAN*0.5*game.ground_scale.ground_size()+0.94
	var best := RANGE
	for who in people:
		var delta := who.home-_plane
		delta.y = 0.0
		if delta.length()>=best or delta.length()<radius or who.reacting(): continue
		var floor_y: float = game.floor_at(Vector2(who.home.x,who.home.z))
		if not is_finite(floor_y) or absf(floor_y-who.home.y)>0.25: continue
		var tip := 1.0 if delta.dot(across)>=0.0 else -1.0
		var out := across*tip
		var foot := _plane+out*radius
		# When coming from ahead or astern, get outside the wing first.
		var start := who.home
		var steps: Array[Vector3] = []
		if delta.dot(out) < radius:
			var corner := foot+delta.slide(out).limit_length(radius)
			steps = _path(game,start,corner,who)
			if steps.is_empty(): continue
			start = steps.back()
		var approach := _path(game,start,foot,who)
		if approach.is_empty(): continue
		steps.append_array(approach)
		person = who
		_tip = tip
		best = delta.length()
		_out = out
		_route.assign([who.home])
		_route.append_array(steps)
		_wing = _route.size()-1
		# Take a couple of steps around the wing for another look.
		_side = out.cross(Vector3.UP)
		_hand = 1.0
		# See their face when they run in from ahead or astern.
		var first := -_side if delta.dot(_side)>1.0 else _side
		for side: Vector3 in [first,-first]:
			var corner := _plane+(out*0.80+side*0.60)*(radius+0.55)
			var extra := _path(game,_route.back(),corner,who)
			if extra.is_empty(): continue
			_route.append_array(extra)
			_hand = signf(_side.dot(side))
			_side = side
			break
	if person == null: return
	_next = 1
	_speed = 0.0
	_age = 0.0
	arrived = -1.0
	_shutter = false
	_pace = 4.6+0.3*posmod(person.label.hash(),5)
	person.wave_back()

func showing() -> bool:
	return person != null and not _returning and arrived < STEP_AWAY+3.6

func step(dt: float, game: Node3D, people: Array[Person]) -> void:
	var stopped: bool = game.hand_landing.can_exit()
	if person == null:
		if stopped and not _stopped: _invite(game,people)
		_stopped = stopped
		if person == null: return
	if not stopped and not _returning:
		_returning = true
		_next = maxi(0,_next-1)
		person.inspect = 0.0
		if person.camera != null: person.camera.reset()
	_age += dt
	var speed := 0.0
	if _returning:
		speed = 5.0
	elif arrived < 0.0:
		if _age > 0.55:
			speed = clampf(person.position.distance_to(_route[_wing])*2.0,1.6,_pace)
	else:
		arrived += dt
		person.inspect = smoothstep(0.05,0.55,arrived)*(1.0-smoothstep(PUSH+0.12,PUSH+0.36,arrived))
		if arrived > STEP_AWAY and _next < _route.size():
			speed = 1.75
		elif arrived > STEP_AWAY+1.55 and not _shutter:
			_shutter = true
			person.ready_camera().snap()
	_speed = move_toward(_speed,speed,dt*16.0) if speed>0.0 else 0.0
	person.running = move_toward(person.running,minf(_speed/3.1,1.0),dt*7.0)
	if _speed <= 0.0: return
	var goal := _route[_next]
	var step := person.position.move_toward(goal,dt*_speed)-person.position
	person.position += step
	person.stride += step.length()*(2.65 if _speed>3.0 else 4.4)
	person.travel = atan2(step.x,step.z)
	if person.position.distance_to(goal)>0.002: return
	if _returning:
		_next -= 1
		if _next < 0: reset()
	else:
		if _next == _wing: arrived = 0.0
		_next += 1

# After both rigs have their pose for this frame, keep the near glove on
# the rocking wing until the visitor snatches it back.
func touch_wing(figure: Node3D) -> void:
	if _returning or arrived < 0.0 or arrived >= STEP_AWAY or person.reacting(): return
	var t := arrived-PUSH
	var v := person.visitor
	var spring = figure.suspension
	if person.inspect > 0.0:
		var arm := v.shoulder if _hand > 0 else v.free_arm
		var elbow := v.elbow if _hand > 0 else person.other_elbow
		var wrist := v.wrist if _hand > 0 else person.other_wrist
		# Match the upper surface and the outboard bend in hero_surface.
		var x := PlaneFigure.SPAN*0.5-0.025
		var flex := float(spring.tips) if spring != null else 0.0
		var y := PlaneFigure.UPPER_Y+0.018+0.35*flex*(x-0.16)*(x-0.16)
		var target := figure.to_global(Vector3(_tip*x,y,0.01))
		var aim := v.torso.to_local(target)
		var palm := Quaternion(Vector3.DOWN,(aim-arm.position).normalized())
		var glove := Vector3.DOWN*13.0
		CameraRig.place_hand(arm,elbow,wrist,_hand,aim-palm*glove,palm,person.inspect)
		if not _pushed and t>=0.0 and t<0.12 and spring != null and wrist.to_global(glove).distance_to(target)<0.08:
			spring.nudge_wing(_tip)
			_pushed = true
	if not _pushed: return
	# Hesitate for a beat, then jump back, land bent-kneed and peek again.
	var shock := smoothstep(0.13,0.32,t)*(1.0-smoothstep(0.68,1.24,t))
	var hop := clampf((t-0.23)/0.42,0.0,1.0)
	var air := 4.0*hop*(1.0-hop)
	var peek := smoothstep(0.96,1.32,t)*(1.0-smoothstep(1.48,1.82,t))
	var dip := 23.0*(1.0-smoothstep(0.0,0.16,absf(t-0.69)))
	v.position.y += 0.32*air
	v.torso.position += Vector3(0,-dip,-0.42*dip)
	if dip>0.0: person.legs.set_shader_parameter("dip",dip)
	v.torso.rotation.x += -0.4*shock+0.32*peek+0.013*dip
	v.head.rotation.x += 0.24*shock-0.19*peek
	v.head.rotation.z += _hand*(0.18*shock-0.26*peek)
	for arm: Node3D in [v.shoulder,v.free_arm]:
		var side := 1.0 if arm == v.shoulder else -1.0
		var raised := Vector3(-0.54,0,side*(1.68+0.48*air))
		arm.quaternion = arm.quaternion.slerp(Quaternion.from_euler(raised),shock)
		var joint := v.elbow if side > 0 else person.other_elbow
		joint.quaternion = joint.quaternion.slerp(Quaternion.from_euler(Vector3(-0.65,0,side*0.68)),shock)

func surprise_age() -> float:
	return arrived-PUSH-0.19 if _pushed else -1.0

# Track the runner, widening into a two-shot as the wing enters frame.
func frame(lens: Camera3D) -> void:
	var distance := person.position.distance_to(_plane)
	var together := 1.0-smoothstep(3.5,9.0,distance)
	var target := person.position.lerp(_plane,0.46*together)
	target.y = person.position.y+1.35
	lens.global_position = target+_side*5.4-_out*lerpf(4.0,2.0,together)+Vector3.UP*lerpf(2.85,2.05,together)
	lens.look_at(target)
	lens.fov = lerpf(32.0,44.0,together)
