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
var visitor := Visitor.new()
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
	legs.shader = Shader.new()
	legs.shader.code = visitor.material.shader.code + """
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
