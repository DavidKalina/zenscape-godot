extends RefCounted

# Bridge visitor only. The legs share a mesh, with rings at the knees and
# ankles. Rotate about those rings in model centimetres until both feet land.
var seated := ShaderMaterial.new()
var mesh: MeshInstance3D
var clock := 0.0
var approach := 0.0
var upright := false

func setup(actor) -> void:
	mesh = actor.visitor.get_child(0)
	mesh.custom_aabb = AABB(Vector3(-45,-100,-200),Vector3(90,310,465))
	seated.shader = Shader.new()
	seated.shader.code = actor.visitor.material.shader.code + """
uniform vec2 hip;
uniform float edge_light;
uniform vec3 left_leg;
uniform vec3 right_leg;
vec2 turn(vec2 p, float a) {
	return vec2(p.x*cos(a)-p.y*sin(a),p.x*sin(a)+p.y*cos(a));
}
void vertex() {
	bool left = VERTEX.x < (VERTEX.y > 100. ? 0. : -5.);
	vec3 angles = left ? left_leg : right_leg;
	float stride = left ? -11. : 11.;
	vec2 knee = vec2(83.,stride*0.7+3.);
	vec2 ankle = vec2(9.,stride);
	// Separate the dangling trousers from the unlit bridge face.
	if (VERTEX.y > 13.) {
		COLOR.rgb += vec3(0.072,0.109,0.152)*edge_light;
	}
	vec2 p = VERTEX.yz;
	float bend = angles.x;
	if (VERTEX.y < 80.) {
		bend = angles.y;
		if (VERTEX.y < 20.) {
			p = ankle + turn(p-ankle,angles.z-angles.y);
			bend = angles.z;
		}
		p = knee + turn(p-knee,angles.y-angles.x);
	}
	VERTEX = vec3(VERTEX.x,hip+turn(p-vec2(147.,0.),angles.x));
	NORMAL = vec3(NORMAL.x,turn(NORMAL.yz,bend));
}
"""

func reset(actor) -> void:
	clock = 0.0
	approach = 0.0
	upright = false
	mesh.material_override = seated
	pose(actor,0.0)

func pose(actor, dt: float) -> void:
	if upright: return
	clock += dt
	# An early roll can beat the greeting. Finish getting up before the cheer.
	if not actor.wanted.is_empty():
		var speed := 1.0
		if actor.answered:
			speed = maxf(speed,(1.82-approach)/maxf(dt,4.77-actor.celebration))
		approach += dt*speed
	var t := approach
	if t >= 1.82 or actor.dodging or actor.spring > 0.0 or actor.hat.time >= 0.0:
		mesh.material_override = actor.legs
		actor.portrait.seat_weight = 0.0
		upright = true
		return

	actor.portrait.seat_weight = 1.0-smoothstep(1.04,1.61,t)
	_seated_pose(actor,t)

## A seated spectator with no flyby camera or stand-up sequence.
func idle(actor, dt: float) -> void:
	clock += dt
	mesh.material_override = seated
	_seated_pose(actor,0.0)

func _seated_pose(actor, t: float) -> void:
	var look := smoothstep(0.69,0.91,t)
	var brace := smoothstep(0.89,1.08,t)
	var push := smoothstep(1.08,1.41,t)
	var tuck := smoothstep(1.29,1.52,t)
	var rise := smoothstep(1.56,1.78,t)
	var release := smoothstep(1.49,1.82,t)
	var weight := 1.0-release
	var v = actor.visitor

	# Kick the heels clear of the lip before sliding back. Once planted,
	# straighten the knees with equal and opposite shin and thigh travel.
	var bend := (0.63+0.20*smoothstep(1.49,1.57,t))*(1.0-rise)
	var shin := asin(64.0/74.0*sin(bend))
	var planted := 9.0+64.0*cos(bend)+74.0*cos(shin)
	var hip := Vector2(lerpf(9.0+116.0*push,planted,tuck),106.0*(1.0-smoothstep(1.21,1.55,t)))
	seated.set_shader_parameter("hip",hip)
	seated.set_shader_parameter("edge_light",1.0-push)
	for side in [-1.0,1.0]:
		var stride: float = 11.0*side
		var knee := stride*0.7+3.0
		var swing: float = -0.31+0.34*side*sin(5.7*clock+0.87)
		var kick := smoothstep(0.94,1.19,t+side*0.045)
		var thigh := lerpf(-PI*0.5-0.20*kick,-bend,tuck)+atan2(knee,64.0)*(1.0-rise)
		var lower := lerpf(lerpf(swing,-0.88,kick),shin,smoothstep(1.29,1.52,t+side*0.032))+atan2(stride-knee,74.0)*(1.0-rise)
		var foot := (swing+0.27)*(1.0-tuck)
		seated.set_shader_parameter("left_leg" if side < 0 else "right_leg",Vector3(thigh,lower,foot))

	v.position.y *= release
	v.rotation.y = lerp_angle(0.0,actor.facing,release)
	v.torso.position = Vector3(0,hip.x,hip.y)
	var lean := -0.11-0.14*look+0.58*brace-0.46*push+0.52*tuck-0.64*rise
	v.torso.rotation = v.torso.rotation.lerp(Vector3(lean,0,0.04*sin(4.8*clock)),weight)
	if actor.salute_time < 0.0:
		var glance := lerp_angle(-0.49,clampf(actor.facing,-1.2,1.2),look)
		v.head.rotation = v.head.rotation.lerp(Vector3(0.19-0.44*look-lean*0.65,glance,0.14*look),weight)
	var spread := 0.28+1.04*push-0.65*tuck
	var prop := 0.55-lean-0.92*push-0.48*tuck
	if actor.salute_time < 0.0:
		v.shoulder.rotation = v.shoulder.rotation.lerp(Vector3(prop,0,spread),weight)
		v.elbow.rotation = v.elbow.rotation.lerp(Vector3(-0.63+0.37*push,0,0),weight)
		v.wrist.rotation = v.wrist.rotation.lerp(Vector3(-1.55*(1.0-push),0,0),weight)
	v.free_arm.rotation = v.free_arm.rotation.lerp(Vector3(prop,0,-spread),weight)
	actor.other_elbow.rotation = actor.other_elbow.rotation.lerp(Vector3(-0.63+0.37*push,0,0),weight)
	actor.other_wrist.rotation = actor.other_wrist.rotation.lerp(Vector3(-1.55*(1.0-push),0,0),weight)
