extends Node3D
## A folding camera on the visitor rig. Positions below are centimetres in
## torso space. The gloves follow the two grips through the whole lift.
const INK := Color("252639")
const CREAM := Color("ffedbc")
const BRASS := Color("ffad32")
var lift := 0.0
var _hold := 0.0
var _pending := false
var _since := 10.0
var _flash := MeshInstance3D.new()

func build(v: Node3D) -> void:
	v.torso.add_child(self)
	name = "FieldCamera"
	# Leather case, metal top plate, shutter and flash housing.
	v._shape(INK,[[-13,23,10,0,0],[-10,25,12,0,0],[9,25,12,0,0]],4)
	v._shape(CREAM,[[9,25,12,0,0],[14,25,12,0,0]],4)
	v._shape(BRASS,[[14,3,3,12,0],[17,3,3,12,0]])
	v._shape(INK,[[14,8,5,-6,0],[23,8,5,-6,0]],4)
	v._shape(CREAM,[[16,6,2,-6,4],[21,6,2,-6,4]],4)
	v._finish(self)
	var lens := Node3D.new()
	add_child(lens)
	lens.rotation.x = PI*0.5
	v._shape(INK,[[8,13,13,0,0],[17,13,13,0,0]],16)
	v._shape(BRASS,[[17,12,12,0,0],[21,12,12,0,0]],16)
	v._shape(INK,[[21,9,9,0,0],[22,9,9,0,0]],16)
	v._shape(Color("33758c"),[[22,6,6,0,0],[23,6,6,0,0]],12)
	v._shape(Color.WHITE,[[23,2.6,2.6,2,-3],[24,2.6,2.6,2,-3]])
	v._finish(lens)
	var star := SurfaceTool.new()
	star.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		star.add_vertex(Vector3.ZERO)
		for j in [i,i+1]:
			star.add_vertex(Vector3(cos(j*PI/8),sin(j*PI/8),0)*[1.0,0.22,0.54,0.22][j%4])
	_flash.mesh = star.commit()
	var light := StandardMaterial3D.new()
	light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	light.billboard_keep_scale = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.albedo_color = Color("fffad4")
	_flash.material_override = light
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)
	_flash.position = Vector3(-6,20,8)
	reset()

func reset() -> void:
	hide()
	_flash.hide()
	lift = 0.0
	_hold = 0.0
	_pending = false
	_since = 10.0

func aim() -> void:
	_hold = 0.16

func snap() -> void:
	if _since > 0.85: _pending = true

func pose(dt: float, actor: Node3D, pitch: float, celebrating: bool) -> void:
	_since += dt
	_hold = maxf(0.0,_hold-dt)
	var shooting := _pending or _since < 0.17 or (_hold > 0.0 and not celebrating)
	var review := not celebrating and _since < 2.75
	var goal := 1.0 if shooting else (0.55 if review else 0.0)
	lift = move_toward(lift,goal,dt*(4.8 if celebrating else 2.0))
	visible = lift > 0.0
	if not visible: return
	if _pending and lift >= 0.96:
		_pending = false
		_since = 0.0
	_flash.visible = _since < 0.15
	if _flash.visible:
		_flash.scale = Vector3.ONE*(12.0+46.0*(1.0-smoothstep(0.04,0.15,_since)))
	var v = actor.visitor
	var grip := smoothstep(0.0,0.38,lift)
	var sight := smoothstep(0.52,1.0,lift)
	var check := (1.0-sight)*grip
	var dip := 14.0*sight if not celebrating else 0.0
	if dip > 0.0:
		v.torso.position += Vector3(0,-dip,-dip*0.42)
		actor.legs.set_shader_parameter("dip",dip)
	v.torso.rotation = v.torso.rotation.lerp(Vector3(0.14*check,0,-0.07*sight),grip)
	v.head.rotation = v.head.rotation.lerp(Vector3(pitch*sight+0.48*check,0,0.07*sight),grip)
	position = Vector3(18,12,22).lerp(Vector3(0,49,50),grip)
	position = position.lerp(v.head.position+v.head.basis*Vector3(0,12,28),sight)
	rotation = Vector3(lerpf(0.48,pitch,sight),0,0)
	var size := 0.1+0.9*grip
	scale = Vector3.ONE*size
	_grip(v.shoulder,v.elbow,v.wrist,1.0,grip)
	_grip(v.free_arm,actor.other_elbow,actor.other_wrist,-1.0,grip)

func _grip(arm: Node3D, elbow: Node3D, wrist: Node3D, side: float, weight: float) -> void:
	place_hand(arm,elbow,wrist,side,transform*Vector3(side*19,-10,-2),quaternion*Quaternion(Vector3.RIGHT,PI),weight)

static func place_hand(arm: Node3D, elbow: Node3D, wrist: Node3D, side: float, goal: Vector3, palm: Quaternion, weight: float) -> void:
	# Solve the two sleeve lengths with elbows pointing down and out.
	var reach := goal-arm.position
	var axis := reach.normalized()
	var pole := Vector3(side,-1,0.25).slide(axis).normalized()
	var along := (reach.length_squared()+36.0*36.0-37.0*37.0)/(2.0*reach.length())
	var bend := axis*along+pole*sqrt(maxf(0.0,36.0*36.0-along*along))
	var upper := Quaternion(Vector3.DOWN,bend.normalized())
	var lower := Quaternion(Vector3.DOWN,(reach-bend).normalized())
	arm.quaternion = arm.quaternion.slerp(upper,weight)
	elbow.quaternion = elbow.quaternion.slerp(upper.inverse()*lower,weight)
	wrist.quaternion = wrist.quaternion.slerp(lower.inverse()*palm,weight)
