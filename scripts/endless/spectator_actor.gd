extends Node3D
## Shared poses for the close-up study and the flight encounter.
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const FlightSound = preload("res://scripts/endless/flight_sound.gd")
const CLAPS := [5.81, 6.14, 6.49]
const SOUNDS: Array[AudioStreamWAV] = [
	preload("res://assets/audio/spectator/clap-1.wav"),
	preload("res://assets/audio/spectator/clap-2.wav"),
	preload("res://assets/audio/spectator/clap-3.wav"),
]
const FLIGHT_CLAPS := [5.81, 6.14, 6.49, 6.77, 7.13]
const RESPONSE := 3.1
const PERIOD := 7.0
var attention := 0.0
var salute_time := -1.0
var visitor := Visitor.new()
# Share the program. Each actor still sets its own pose on its material.
static var _leg_shader: Shader
var legs := ShaderMaterial.new()
var other_elbow: Node3D
var other_wrist: Node3D
var applause: AudioStreamPlayer
var flourish: AudioStreamPlayer

var beats := CLAPS
var finish := PERIOD

func build_actor(model_scale: float, in_flight := false) -> void:
	if in_flight:
		beats = FLIGHT_CLAPS
		finish = 7.64
	add_child(visitor)
	visitor.scale = Vector3.ONE*model_scale
	visitor.build()
	other_elbow = visitor.free_arm.get_child(1)
	other_wrist = other_elbow.get_child(1)
	if FlightSound.wanted():
		applause = AudioStreamPlayer.new()
		applause.bus = FlightSound.applause_bus() if in_flight else FlightSound.SFX
		applause.volume_db = 4.0 if in_flight else -1.5
		add_child(applause)
	# The original visitor's two legs are a single static mesh. Bend its
	# existing knee rings forward as the hip drops, keeping both soles planted.
	if _leg_shader == null:
		_leg_shader = Shader.new()
		_leg_shader.code = visitor.material.shader.code + """
uniform float dip;
uniform float kick;
uniform float stride;
uniform float running;
void vertex() {
	float t = clamp((VERTEX.y - 10.0) / 137.0, 0., 1.);
	float knee = sin(3.14159 * t);
	VERTEX.y -= dip*t;
	VERTEX.z += knee*sqrt(max(0.,dip)*54.) - dip*t*0.42;
	float lift = kick * (VERTEX.x < -5. ? 1.0 : 0.55);
	VERTEX.z -= lift * (1.-smoothstep(0.,0.54,t))*46.;
	VERTEX.y += lift * (1.-smoothstep(0.,0.54,t))*20.;
	float side = VERTEX.x < -5. ? -1. : 1.;
	float phase = sin(stride)*side;
	float ankle = 1.-smoothstep(0.,0.85,t);
	VERTEX.z += running*((phase*44.-side*11.)*ankle + knee*14.);
	VERTEX.y += running*max(0.,side*cos(stride))*ankle*25.;
}
"""
	legs.shader = _leg_shader
	visitor.get_child(0).material_override = legs

# Only the lead spectator plays the accent, once when the request is answered.
func play_flourish() -> void:
	if applause == null: return
	if flourish == null:
		flourish = AudioStreamPlayer.new()
		flourish.stream = preload("res://assets/audio/spectator/rainbow.wav")
		flourish.bus = applause.bus
		flourish.volume_db = -17.5
		add_child(flourish)
	flourish.play()

func stop_celebration() -> void:
	if applause: applause.stop()
	if flourish: flourish.stop()

func play_claps(previous: float, current: float) -> void:
	if applause:
		for i in beats.size():
			if previous < beats[i] and current >= beats[i]:
				applause.stream = SOUNDS[i % SOUNDS.size()]
				applause.play()
				break

func pose_actor(t: float, request: int, running := 0.0, stride := 0.0) -> void:
	var beat := t*10.5
	var wave := smoothstep(0.18,0.58,t)*(1.0-smoothstep(2.78,3.26,t))
	var fly := smoothstep(2.95,3.35,t)*(1.0-smoothstep(4.52,4.89,t))
	var bank: float = [sin((t-3.25)*5.0)*0.52,0.83,-0.39,sin(t*11.0)*0.13][request]
	var cheer := smoothstep(4.77,5.02,t)*(1.0-smoothstep(5.89,6.53,t))
	var hop := clampf((t-4.92)/0.62,0,1)
	var lift := 4.0*hop*(1.0-hop)
	var dip := 22.0*_pulse(t,4.8,0.19)+16.0*_pulse(t,5.62,0.135)+3.0*_pulse(t,5.91,0.11)
	var contact := 0.0
	for hit in beats:
		contact = maxf(contact, 1.0-smoothstep(0.025,0.155,absf(t-hit)))
	dip += 2.0*contact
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
	visitor.elbow.rotation = Vector3(0,0,wave*(0.60+0.49*sin(beat-0.35))+cheer*0.22)
	visitor.wrist.rotation = Vector3(0,0,0.44*wave*sin(beat-0.87)-0.14*fly)
	visitor.free_arm.rotation = Vector3(0.13*wave,0,-0.24-0.22*wave-1.33*fly-cheer*(2.14-0.13*bounce))
	other_elbow.rotation = Vector3(-0.21*(1.0-fly),0,-0.21*cheer)
	other_wrist.rotation = Vector3.ZERO
	var clap := smoothstep(5.40,5.69,t)*(1.0-smoothstep(finish-0.39,finish-0.02,t))
	if clap > 0.0:
		visitor.head.rotation.x += 0.06*contact
		_clap_arm(visitor.shoulder,visitor.elbow,visitor.wrist,1.0,clap,contact)
		_clap_arm(visitor.free_arm,other_elbow,other_wrist,-1.0,clap,contact)
	legs.set_shader_parameter("running",running)
	legs.set_shader_parameter("stride",stride)
	if running > 0.0:
		var pump := sin(stride)*0.85
		visitor.position.y += running*0.09*absf(sin(stride))
		visitor.torso.rotation = visitor.torso.rotation.lerp(Vector3(0.28,0.12*pump,-0.07*pump),running)
		visitor.shoulder.rotation = visitor.shoulder.rotation.lerp(Vector3(pump,0,0.24),running)
		visitor.free_arm.rotation = visitor.free_arm.rotation.lerp(Vector3(-pump,0,-0.24),running)
		for joint: Node3D in [visitor.elbow,other_elbow]:
			joint.rotation = joint.rotation.lerp(Vector3(-1.25,0,0),running)

# Watch the centre of the lens for a beat. A sustained look earns one wave.
func reset_attention() -> void:
	attention = 0.0
	salute_time = -1.0

func notice_pilot(dt: float, game: Node, available: bool, delay := 0.0) -> void:
	if not available:
		reset_attention()
		return
	var looking := false
	if game.binoculars_active():
		var lens: Camera3D = game.camera
		var chest := global_position+Vector3.UP*1.65
		if not lens.is_position_behind(chest):
			var rect := lens.get_viewport().get_visible_rect()
			var radius := minf(rect.size.x,rect.size.y)*0.18
			looking = lens.unproject_position(chest).distance_to(rect.get_center()) < radius
	if salute_time >= 0.0:
		salute_time += dt
		if salute_time >= 1.7: salute_time = -1.0
	var wait := 0.55+delay
	if not looking:
		attention = 0.0
	elif attention < wait:
		attention += dt
		if attention >= wait and salute_time < 0.0: salute_time = 0.0

# The head turns first, then a two-handed wave with a small hop.
func salute(eye: Vector3) -> void:
	var t := salute_time
	if t < 0.0: return
	var face := smoothstep(0.0,0.26,t)*(1.0-smoothstep(1.38,1.70,t))
	var wave := smoothstep(0.15,0.41,t)*(1.0-smoothstep(1.17,1.55,t))
	var swing := sin((t-0.26)*14.0)
	var offset := eye-global_position
	visitor.rotation.y = lerp_angle(visitor.rotation.y,atan2(offset.x,offset.z),face)
	visitor.head.rotation.y *= 1.0-face
	visitor.head.rotation.x -= 0.17*face
	visitor.torso.rotation.z += 0.16*swing*wave
	visitor.position.y += 0.22*sin(PI*clampf((t-0.20)/0.36,0.0,1.0))
	visitor.shoulder.rotation.z = lerpf(visitor.shoulder.rotation.z,2.32+0.28*swing,wave)
	visitor.free_arm.rotation.z = lerpf(visitor.free_arm.rotation.z,-2.32+0.28*swing,wave)
	visitor.elbow.rotation.z = lerpf(visitor.elbow.rotation.z,0.39+0.47*sin(t*14.0),wave)
	other_elbow.rotation.z = lerpf(other_elbow.rotation.z,-0.39+0.47*sin(t*14.0),wave)

# A quick wind-up, a jumping first stride, then a skid with the feet in
# front of the hips. Only pose the rig so contact probes keep their timing.
func scatter_pose(t: float, duration: float, stride: float, haste := 1.0) -> void:
	var start := t*haste
	var stop := t-duration
	if start < -0.14 or stop > 0.38: return
	var wind := _pulse(start,-0.042,0.098)
	var leap := clampf(start/0.29,0.0,1.0)
	var air := 4.0*leap*(1.0-leap)
	var land := _pulse(start,0.315,0.085)
	var skid := _pulse(stop,0.015,0.16)
	var spring := _pulse(stop,0.18,0.12)
	var run := smoothstep(0.18,0.35,start)*(1.0-smoothstep(-0.22,-0.08,stop))
	var crouch := 36.0*wind+23.0*land+29.0*skid+7.0*_pulse(stop,0.31,0.07)
	visitor.torso.position += Vector3(0,-crouch,-0.42*crouch)
	legs.set_shader_parameter("dip",crouch)
	legs.set_shader_parameter("kick",air)
	visitor.position.y += 0.44*air+0.095*run*absf(sin(stride))+0.10*spring
	visitor.torso.rotation.x += 0.44*wind-0.29*air+0.17*run-0.59*skid+0.26*spring
	visitor.head.rotation.x += -0.31*wind-0.23*run+0.30*skid
	visitor.head.rotation.z += 0.24*air+0.15*run*sin(stride-0.4)
	var arms := maxf(air,skid)
	visitor.shoulder.rotation.z += 2.2*arms+0.50*run
	visitor.free_arm.rotation.z -= 2.0*arms+0.50*run
	visitor.elbow.rotation.x += 0.98*arms
	other_elbow.rotation.x += 0.98*arms

func _pulse(t: float, centre: float, width: float) -> float:
	return 1.0-smoothstep(0.0,width,absf(t-centre))

# Aim both sleeves in torso space. The palms finish upright, one glove
# thickness apart, so the contact holds even when the torso tips forward.
func _clap_arm(arm: Node3D, elbow: Node3D, wrist: Node3D, side: float, weight: float, contact: float) -> void:
	var upper := Quaternion(Vector3.DOWN, Vector3(side*11,-25,23.45).normalized())
	var reach := lerpf(0.18,0.708,contact)
	var lower := Quaternion(Vector3.DOWN, Vector3(-side*reach,0.65,sqrt(1.0-0.65*0.65-reach*reach)))
	var palm := Quaternion(Vector3.UP,side*PI*0.5)*Quaternion(Vector3.RIGHT,-PI)
	arm.quaternion = arm.quaternion.slerp(upper,weight)
	elbow.quaternion = elbow.quaternion.slerp(upper.inverse()*lower,weight)
	wrist.quaternion = wrist.quaternion.slerp(lower.inverse()*palm,weight)

func spring_pose(age: float, wing: bool, spin: float, facing: float, model_scale: float) -> void:
	var arms := 1.0-smoothstep(0.53,0.97,age)
	var hop := sin(PI*clampf((age-0.16)/0.42,0.0,1.0))
	var squash := 0.67*smoothstep(0.0,0.055,age)*(1.0-smoothstep(0.115,0.23,age))
	squash += -0.22*_pulse(age,0.24,0.12)+0.18*_pulse(age,0.60,0.10)-0.06*_pulse(age,0.74,0.10)
	if wing: squash *= 0.26
	pose_actor(0,0)
	visitor.scale = Vector3(1+0.6*squash,1-squash,1+0.6*squash)*model_scale
	visitor.position.y = hop*(0.18 if wing else 0.57)
	visitor.rotation.y = facing
	if wing:
		visitor.rotation.y += spin*TAU*2.0*(1.0-pow(1.0-minf(age/0.83,1.0),2))
		visitor.torso.rotation.z += spin*0.24*arms
	visitor.shoulder.rotation.z += (1.40 if wing else 2.26)*arms
	visitor.free_arm.rotation.z -= (1.40 if wing else 2.26)*arms
	visitor.head.rotation.z += sin(age*22.0)*0.36*arms
