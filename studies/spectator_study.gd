extends "res://scripts/endless/spectator_actor.gd"
## Close-up of the bridge visitor reacting to a passing pilot.
const SignalView = preload("res://studies/spectator_overlay.gd")
const REQUESTS := ["roll","knife","inverted","skip"]
var camera := Camera3D.new()
var overlay := SignalView.new()
var elapsed := 0.0
var request := 0
var held := false
var wide := false
var distance := 5.3

func _ready() -> void:
	add_child(preload("res://studies/spectator_coast.gd").new())
	if FlightSound.wanted():
		var settings := FlightSound.load_settings()
		FlightSound.Audio.apply_settings(settings)
		FlightSound.apply_settings(settings)
	build_actor(0.0075)
	add_child(camera)
	camera.fov = 35
	camera.far = 1200
	camera.current = true
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pose(0.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo: return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			request = event.keycode-KEY_1
			elapsed = 0.0
		KEY_SPACE:
			elapsed = RESPONSE if elapsed < RESPONSE else 0.0
			held = false
		KEY_R: elapsed = 0.0
		KEY_V: wide = not wide
		KEY_H: overlay.controls = not overlay.controls
		KEY_P: held = not held
		KEY_ESCAPE: get_tree().quit()
		_: return
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not held:
		var previous := elapsed
		elapsed = fmod(elapsed+dt,PERIOD)
		play_claps(previous,elapsed)
	_pose(dt)

func _pose(dt: float) -> void:
	pose_actor(elapsed,request)
	distance = lerpf(distance,13.0 if wide else 5.3,1.0-exp(-7.0*dt))
	camera.position = Vector3(0.33*distance,1.28+distance*0.095,distance)
	camera.look_at(Vector3(0,1.34,0))
	var top := camera.unproject_position(visitor.head.to_global(Vector3(0,39,0)))
	overlay.update_view(top,REQUESTS[request],elapsed,held,wide)
