extends RefCounted
## All distances for the arm and beanie are in the visitor's centimetres.
const REST := Vector3(0,18,0)
const CATCH := 0.82
const REPLACE := 1.43
const FINISH := 2.42
var time := -1.0
var launch := Transform3D.IDENTITY
var turn := 0.0
var departing := 0.0

func reset(visitor: Node3D) -> void:
	time = -1.0
	visitor.hat.transform = Transform3D(Basis.IDENTITY,REST)

func lift(actor, velocity: Vector3) -> void:
	time = 0.0
	launch = actor.visitor.hat.global_transform
	turn = actor.facing
	departing = atan2(velocity.x,velocity.z)

func _beat(at: float, radius: float) -> float:
	return 1.0-smoothstep(0.0,radius,absf(time-at))

func pose(actor, dt: float) -> void:
	var v = actor.visitor
	var t := time
	var flinch := _beat(0.13,0.13)
	var jump := clampf((t-0.49)/0.47,0.0,1.0)
	var settle := _beat(1.02,0.12)
	var press := _beat(1.48,0.12)
	var wave := smoothstep(1.58,1.84,t)
	var hold := smoothstep(0.20,0.60,t)*(1.0-smoothstep(1.51,1.74,t))
	actor.facing = lerp_angle(turn,departing,smoothstep(0.0,0.48,t))
	v.rotation.y = actor.facing
	var dip := 29.0*flinch+17.0*_beat(0.46,0.11)+23.0*settle+10.0*press
	actor.legs.set_shader_parameter("dip",dip)
	actor.legs.set_shader_parameter("kick",sin(jump*PI))
	v.position.y = 0.30*4.0*jump*(1.0-jump)
	v.torso.position = Vector3(0,147.0-dip,-0.42*dip)
	v.torso.rotation.x = 0.33*flinch-0.12*sin(jump*PI)+0.15*settle+0.08*press
	v.torso.rotation.z = -0.13*hold+0.09*settle-0.08*wave
	v.head.rotation = Vector3(-0.12-0.74*_beat(0.48,0.49)+0.25*press,0.54*hold,0.14*wave)
	v.free_arm.rotation = Vector3(0,0,-0.26-1.36*flinch-0.98*hold)
	actor.other_elbow.rotation = Vector3(-0.2,0,-0.34*hold)
	v.shoulder.rotation = Vector3(0,0,0.28+1.8*flinch+wave*(2.06+0.19*sin(t*17.0)))
	v.elbow.rotation = Vector3(0,0,0.4*flinch+wave*(0.53+0.51*sin(t*17.0-0.4)))
	v.wrist.rotation = Vector3.ZERO

	# Reach outward for the rim. Bend the elbow to bring it back over the crown.
	var replace := smoothstep(1.05,REPLACE,t)
	var palm := Vector3(62,124-14*_beat(0.94,0.12),0)
	palm = palm.lerp(v.head.transform*(REST+Vector3.RIGHT*13),replace)
	palm.y += 8.0*sin(replace*PI)
	var arm: Vector3 = palm-v.shoulder.position
	var bend := acos(clampf((arm.x*arm.x+arm.y*arm.y-36*36-47*47)/(2.0*36*47),-1.0,1.0))
	var reach := atan2(arm.x,-arm.y)-atan2(47*sin(bend),36+47*cos(bend))
	v.shoulder.rotation.z = lerpf(v.shoulder.rotation.z,reach,hold)
	v.elbow.rotation.z = lerpf(v.elbow.rotation.z,bend,hold*(1.0-smoothstep(1.49,1.61,t)))

	if t<REPLACE:
		var grip: Vector3 = v.wrist.to_global(Vector3(0,-10,0))-v.global_basis.x*13.0
		var held := Transform3D(v.global_basis.rotated(v.global_basis.z.normalized(),-0.18),grip)
		var seated: Transform3D = v.head.global_transform*Transform3D(Basis.IDENTITY,REST)
		held = held.interpolate_with(seated,smoothstep(1.22,REPLACE,t))
		if t<CATCH:
			var u := t/CATCH
			# The hat takes off from the previous head pose. Only steer it
			# into the moving glove during the last part of its descent.
			var landing: Vector3 = actor.global_position+Vector3.UP*2.87+Vector3.RIGHT.rotated(Vector3.UP,departing)*0.60
			var end := landing.lerp(grip,smoothstep(0.55,1.0,u))
			held = launch.interpolate_with(held,u)
			held.origin = launch.origin.lerp(end,u)+Vector3.UP*(4.0*u*(1.0-u)*1.21)
			held.basis = held.basis*Basis(Vector3.RIGHT,TAU*u)
		v.hat.global_transform = held
	else:
		v.hat.transform = Transform3D(Basis.IDENTITY,REST)
	time += dt
	if time>=FINISH: reset(v)
