extends Node3D
## Close-up of the bridge visitor reacting to a passing pilot.
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const SignalView = preload("res://studies/spectator_overlay.gd")
const REQUESTS := ["roll","knife","inverted","skip"]
const RESPONSE := 3.1
const PERIOD := 7.0
var visitor := Visitor.new()
var camera := Camera3D.new()
var overlay := SignalView.new()
var elapsed := 0.0
var request := 0
var held := false
var wide := false
var distance := 5.3
var legs := ShaderMaterial.new()
var other_elbow: Node3D

func _ready() -> void:
	add_child(preload("res://studies/spectator_coast.gd").new())
	add_child(visitor)
	visitor.scale = Vector3.ONE*0.0075
	visitor.build()
	other_elbow = visitor.free_arm.get_child(1)
	# The original visitor's two legs are a single static mesh. Bend its
	# existing knee rings forward as the hip drops, keeping both soles planted.
	legs.shader = Shader.new()
	legs.shader.code = visitor.material.shader.code + """
uniform float dip;
uniform float kick;
void vertex() {
	float t = clamp((VERTEX.y - 10.0) / 137.0, 0., 1.);
	float knee = sin(3.14159 * t);
	VERTEX.y -= dip*t;
	VERTEX.z += knee*sqrt(max(0.,dip)*54.) - dip*t*0.42;
	float lift = kick * (VERTEX.x < -5. ? 1.0 : 0.55);
	VERTEX.z -= lift * (1.-smoothstep(0.,0.54,t))*46.;
	VERTEX.y += lift * (1.-smoothstep(0.,0.54,t))*20.;
}
"""
	visitor.get_child(0).material_override = legs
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
		elapsed = fmod(elapsed+dt,PERIOD)
	_pose(dt)

func _pose(dt: float) -> void:
	var t := elapsed
	var beat := t*10.5
	var wave := smoothstep(0.18,0.58,t)*(1.0-smoothstep(2.78,3.26,t))
	var fly := smoothstep(2.95,3.35,t)*(1.0-smoothstep(4.52,4.89,t))
	var bank: float = [sin((t-3.25)*5.0)*0.52,0.83,-0.39,sin(t*11.0)*0.13][request]
	var cheer := smoothstep(4.77,5.02,t)*(1.0-smoothstep(5.89,6.53,t))
	var hop := clampf((t-4.92)/0.62,0,1)
	var lift := 4.0*hop*(1.0-hop)
	var dip := 22.0*_pulse(t,4.8,0.19)+16.0*_pulse(t,5.62,0.135)+3.0*_pulse(t,5.91,0.11)
	var breathe := sin(t*TAU/3.5)
	visitor.position.y = 0.42*lift
	visitor.torso.position = Vector3(0,147.0-dip,-0.42*dip)
	legs.set_shader_parameter("dip",dip)
	legs.set_shader_parameter("kick",lift)
	visitor.rotation.y = 0.12+0.18*sin((t-2.0)*TAU/PERIOD)
	visitor.torso.rotation = Vector3(-0.05*wave+0.009*dip-0.14*cheer+0.02*breathe,0,
			-0.035-0.075*wave+bank*fly+0.10*cheer)
	visitor.head.rotation = Vector3(-0.12-0.14*wave-0.26*fly-0.17*cheer,0.25*breathe,0.12*wave-0.45*bank*fly)
	var bounce := sin((t-4.95)*12.0)
	visitor.shoulder.rotation = Vector3(-0.16*wave,0,0.19+wave*(2.12+0.16*sin(beat))+fly*1.38+cheer*(2.27+0.12*bounce))
	visitor.elbow.rotation.z = wave*(0.60+0.49*sin(beat-0.35))+cheer*0.22
	visitor.wrist.rotation.z = 0.44*wave*sin(beat-0.87)-0.14*fly
	visitor.free_arm.rotation = Vector3(0.13*wave,0,-0.24-0.22*wave-1.33*fly-cheer*(2.14-0.13*bounce))
	other_elbow.rotation = Vector3(-0.21*(1.0-fly),0,-0.21*cheer)
	distance = lerpf(distance,13.0 if wide else 5.3,1.0-exp(-7.0*dt))
	camera.position = Vector3(0.33*distance,1.28+distance*0.095,distance)
	camera.look_at(Vector3(0,1.34,0))
	var top := camera.unproject_position(visitor.head.to_global(Vector3(0,39,0)))
	overlay.update_view(top,REQUESTS[request],t,held,wide)

func _pulse(t: float, centre: float, width: float) -> float:
	return 1.0-smoothstep(0.0,width,absf(t-centre))
