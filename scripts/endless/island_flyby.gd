extends Node
## A delayed island camera. Each slot copies just the small view on the GPU,
## so the replay includes the actual plane, people and water at the same instant.
const SIZE := Vector2i(512,256)
const RATE := 30
const DELAY := 0.86
const SLOTS := 30
var enabled := true
var camera := Camera3D.new()
var source := SubViewport.new()
var frames: Array[SubViewport] = []
var stamps := PackedFloat64Array()
var clock := 0.0
var next := 0.0
var cursor := 0
var event := -10.0
var is_roll := false
var placed := false
var fading := false
var landing := Vector3.ZERO

func _ready() -> void:
	stamps.resize(SLOTS)
	# Only the source has a 3D camera. The other targets are frozen between writes.
	for i in SLOTS:
		var slot := SubViewport.new()
		slot.disable_3d = true
		slot.size = SIZE
		slot.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(slot)
		frames.append(slot)
	source.size = SIZE
	source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(source)
	source.add_child(camera)
	camera.far = 450.0
	camera.current = true
	for slot in frames:
		var copy := TextureRect.new()
		copy.size = SIZE
		copy.texture = source.get_texture()
		slot.add_child(copy)
	clear()

func clear() -> void:
	event = -10.0
	stamps.fill(-10.0)
	next = clock
	placed = false
	fading = false

func request(roll: bool, subject: Vector3) -> void:
	if not enabled or clock-event < DELAY: return
	event = clock
	is_roll = roll
	landing = subject+Vector3.UP*1.55

func step(dt: float, p: Vector3, velocity: Vector3, home: Vector3, floor_at: Callable) -> Texture2D:
	if not enabled: return null
	clock += dt
	var elapsed := clock-event
	# Cut to the live group as applause starts. For a pass, let the final
	# reaction keep moving through the portrait's fade instead of cutting away.
	var tail := 0.42 if is_roll else 1.05
	fading = not is_roll and elapsed > DELAY+tail
	var end := tail if is_roll else tail+0.34
	var to_camp := home-p
	var inbound := velocity.length_squared()>100.0 and to_camp.length_squared()<205.0*205.0 and to_camp.dot(velocity)>0.0
	if elapsed<=end or inbound:
		if clock >= next:
			_frame(p,velocity,home,floor_at,elapsed)
			source.render_target_update_mode = SubViewport.UPDATE_ONCE
			frames[cursor].render_target_update_mode = SubViewport.UPDATE_ONCE
			stamps[cursor] = clock
			cursor = (cursor+1)%SLOTS
			next = maxf(next+1.0/RATE,clock+0.5/RATE)
	elif elapsed > DELAY+end:
		placed = false
	if elapsed > DELAY+end: return null
	# Select by time, including when a slow frame skips a sample.
	var target := clock-DELAY
	var best := -1
	for i in SLOTS:
		if stamps[i]<=target and stamps[i]>target-0.20 and (best<0 or stamps[i]>stamps[best]):
			best = i
	return frames[best].get_texture() if best>=0 else null

func _frame(p: Vector3, velocity: Vector3, home: Vector3, floor_at: Callable, elapsed: float) -> void:
	if not placed:
		var way := Vector3(velocity.x,0,velocity.z).normalized()
		if way.is_zero_approx(): way = Vector3.FORWARD
		var eye := home+Vector3(way.z,0,-way.x)*9.5+way*3.0
		eye.y = maxf(home.y,float(floor_at.call(eye.x,eye.z)))+2.15
		camera.global_position = eye
		placed = true
	# Frame a distant roll with a long lens. At island level follow the
	# plane in, then let it cross the shot as we settle on the startled camper.
	var height := 4.6+smoothstep(28.0,140.0,p.distance_to(home))
	var target := p
	if not is_roll and elapsed<1.5:
		var settle := smoothstep(0.0,0.19,elapsed)
		target = p.lerp(landing,lerpf(0.55,1.0,settle))
		height = 6.3
	else:
		var near := 1.0-smoothstep(3.0,15.0,p.distance_to(home))
		target = p.lerp(home+Vector3.UP*1.65,0.55*near)
		height += 1.7*near
	var offset := target-camera.global_position
	if offset.length_squared()<0.01: return
	camera.look_at(target,Vector3.BACK if absf(offset.normalized().y)>0.995 else Vector3.UP)
	camera.fov = clampf(rad_to_deg(2.0*atan(height*0.5/offset.length())),1.0,73.0)
