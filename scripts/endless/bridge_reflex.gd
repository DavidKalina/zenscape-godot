extends RefCounted
## A single reaction per approach. Time runs from anticipation through recovery.
enum Kind { WATCH, FLINCH, DUCK, PRONE, DASH }
const LEAD := 0.56
const DURATION := [0.0, 1.01, 1.56, 2.18, 1.46]
var kind := Kind.WATCH
var time := 0.0
var step_x := 0.0
var top := 2.23

func remaining() -> float:
	return DURATION[kind]-time

func clear(actor) -> void:
	kind = Kind.WATCH
	time = 0.0
	top = 2.23
	actor.running = 0.0
	if actor.perch.upright: actor.perch.mesh.material_override = actor.legs

func _choose(offset: Vector3, velocity: Vector3) -> Kind:
	# Solve in the deck plane so a descent doesn't disguise the height at crossing.
	var flat := Vector3(velocity.x,0,velocity.z)
	var speed := flat.length()
	if speed < 22.0: return Kind.WATCH
	var lead := -offset.dot(flat)/(speed*speed)
	if lead <= 0.0 or lead > LEAD: return Kind.WATCH
	var miss := offset+velocity*lead
	var side := Vector2(miss.x,miss.z).length()
	if side > 3.8 or miss.y < 0.3 or miss.y > 5.2: return Kind.WATCH
	# Only jump aside if a fast wing is bearing down and a step along
	# the bridge can clear it. Freeze on a direct hit or a hat skim.
	if miss.y < 2.65 and side < 1.65:
		if speed >= 48.0 and side > 0.56 and absf(miss.x) > 0.8*side and lead > 0.30:
			step_x = -signf(miss.x)*1.95
			return Kind.DASH
		return Kind.WATCH
	if side > 1.65 and side < 2.45 and miss.y < 3.25: return Kind.WATCH
	if speed < 29.0 or side > 2.25 or miss.y > 4.55: return Kind.FLINCH
	if speed >= 48.0 or miss.y < 3.45: return Kind.PRONE
	return Kind.DUCK

func step(actor, dt: float, p: Vector3, velocity: Vector3) -> void:
	if kind == Kind.WATCH and actor.game.hand_landing.flying():
		kind = _choose(p-actor.position,velocity)
	if kind != Kind.WATCH:
		time += dt
		if remaining() <= 0.0: clear(actor)
	var x: float = actor.HOME.x
	if kind == Kind.DASH:
		x += step_x*(smoothstep(0.10,0.48,time)-smoothstep(0.80,1.40,time))
	var travel := move_toward(actor.position.x,x,dt*10.0)-float(actor.position.x)
	var moving := absf(travel)>0.0001
	var aim := signf(travel)*PI*0.5 if moving else atan2(p.x-actor.position.x,p.z-actor.position.z)
	# Stay planted while low. Look over a shoulder first, then turn to follow.
	var planted := (kind == Kind.PRONE and time < 1.90) or (kind == Kind.DUCK and time < 1.04)
	if not planted:
		actor.facing = lerp_angle(actor.facing,aim,1.0-exp(-dt*(15.0 if moving else 6.0)))
	actor.position.x += travel
	actor.running = move_toward(actor.running,1.0 if moving else 0.0,dt*7.5)
	actor.stride += absf(travel)*2.6

func pose(actor) -> void:
	var v = actor.visitor
	var t := time
	if kind == Kind.WATCH: return
	if kind == Kind.DASH:
		actor.scatter_pose(t-0.10,0.38,actor.stride)
		return
	if kind == Kind.FLINCH:
		var startle := smoothstep(0.27,0.48,t)*(1.0-smoothstep(0.61,1.01,t))
		v.torso.rotation.x -= startle*0.30
		v.head.rotation.z -= startle*0.39
		v.shoulder.rotation = v.shoulder.rotation.lerp(Vector3(-0.9,0,1.32),startle)
		v.free_arm.rotation = v.free_arm.rotation.lerp(Vector3(-0.7,0,-1.35),startle)
		return

	var dive := kind == Kind.PRONE
	var brace := smoothstep(0.0,0.19,t)*(1.0-smoothstep(0.98,1.56,t))
	var fold := smoothstep(0.06,0.37,t)*(1.0-smoothstep(0.97,1.47,t))
	var peek := smoothstep(0.70,0.94,t)
	var flat := 0.0
	var kick := 0.0
	if dive:
		brace = smoothstep(0.0,0.16,t)*(1.0-smoothstep(1.71,2.18,t))
		fold = smoothstep(0.01,0.21,t)*(1.0-smoothstep(1.69,2.13,t))
		flat = smoothstep(0.19,0.50,t)*(1.0-smoothstep(1.35,1.78,t))
		kick = sin(PI*clampf((t-0.40)/0.39,0.0,1.0))
		peek = smoothstep(0.83,1.17,t)

	# Reuse the seated rig's hip, knee and ankle pivots. Bend with both
	# soles planted, then extend the legs behind the sliding jacket.
	var bend := 1.21*fold
	var shin := asin(64.0/74.0*sin(bend))
	var hip := Vector2(9.0+64.0*cos(bend)+74.0*cos(shin),-19.0*fold)
	# Sweep the heels back before lowering the knees. The hip must
	# clear both the knee and the rotating toe throughout the transition.
	var thigh := lerpf(-bend,1.58,flat)
	shin = lerpf(shin,1.67,smoothstep(0.0,0.48,flat))
	var foot := lerpf(0.0,1.72,flat)
	hip = hip.lerp(Vector2(21.0+9.0*peek,-33.0),flat)
	var toe := 9.0*cos(foot)+18.0*sin(foot)
	hip.x = maxf(hip.x,64.0*cos(thigh)+maxf(8.0,74.0*cos(shin)+toe))
	var rig = actor.perch.seated
	actor.perch.mesh.material_override = rig
	rig.set_shader_parameter("hip",hip)
	rig.set_shader_parameter("edge_light",0.0)
	for side in [-1.0,1.0]:
		var heel: float = kick*(0.39+side*0.15)
		var leg := Vector3(thigh,shin+heel,foot+heel)
		rig.set_shader_parameter("left_leg" if side<0 else "right_leg",leg)

	v.position.y *= 1.0-brace
	v.torso.position = Vector3(0,hip.x,hip.y)
	var lean := lerpf(0.94*fold,1.54-0.31*peek,flat)
	v.torso.rotation = v.torso.rotation.lerp(Vector3(lean,0,-0.09*(1.0-flat)),brace)
	v.head.rotation = v.head.rotation.lerp(Vector3(-0.23-0.55*peek,peek*1.10,0.15),brace)
	top = minf(2.23, float(v.head.global_position.y-actor.position.y))

	# Elbows out, gloves around the beanie. Reach for the deck before landing.
	var reach := smoothstep(0.16,0.39,t)*(1.0-smoothstep(1.47,1.84,t)) if dive else 0.0
	_guard(v.shoulder,v.elbow,v.wrist,1.0,brace,reach,peek)
	_guard(v.free_arm,actor.other_elbow,actor.other_wrist,-1.0,brace,reach,peek)

func _guard(arm: Node3D, elbow: Node3D, hand: Node3D, side: float, weight: float, reach: float, peek: float) -> void:
	var upper := Vector3(side*21,12,26).lerp(Vector3(side*16,27,12+17*peek),reach)
	var lower := Vector3(-side*22,30,-16).lerp(Vector3(side*4,36,-8*peek),reach)
	var a := Quaternion(Vector3.DOWN,upper.normalized())
	var b := Quaternion(Vector3.DOWN,lower.normalized())
	arm.quaternion = arm.quaternion.slerp(a,weight)
	elbow.quaternion = elbow.quaternion.slerp(a.inverse()*b,weight)
	hand.rotation = hand.rotation.lerp(Vector3.ZERO,weight)
