extends Node3D
## The same visitor as on the pier. The rod and reel are in centimetres
## in the visitor's torso frame. Only the line crosses to the water.
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const Hands = preload("res://scripts/endless/park_camera.gd")
const WakeFish = preload("res://scripts/endless/wake_fish.gd")
const Parts = preload("res://scripts/showcase_builds.gd")
const INTERVAL := 13.0
const INK := Color("182a3e")
const RED := Color("ff4320")
const GOLD := Color("ffb524")
const WHITE := Color("fff8ce")
const SECTIONS := 7
const LENGTH := 68.0

var _v := Visitor.new()
var _elbow: Node3D
var _wrist: Node3D
var _grip := Node3D.new()
var _crank := Node3D.new()
var _rod: Array[MeshInstance3D] = []
var _float: MeshInstance3D
var _line: MeshInstance3D
var _leap: WakeFish.Leap
var _wind := 0.0
var _ring := 0.0

func build(paint: Material, port: bool) -> void:
	add_child(_v)
	_v.scale = Vector3.ONE*(0.0102 if port else 0.0095)
	_v.shell_color = Color("f84220") if port else Color("10bcb7")
	_v.trim_color = _v.shell_color.darkened(0.35)
	_v.movable_hat = not port
	_v.build()
	if not port:
		_v.hat.hide()
		_v._shape(GOLD,[[16,26,28,0,-3],[20,16,17,0,0],[31,12,13,0,0],[34,5,6,0,0]],12)
		_v._shape(INK,[[21,16,17,0,0],[24,15,16,0,0]],12)
		_v._finish(_v.head)
	_elbow = _v.free_arm.get_child(1)
	_wrist = _elbow.get_child(1)
	_v.torso.add_child(_grip)
	# Cork handle, brass spool and crank. The pole grows forward along +Z.
	var handle := Parts._begin()
	Parts.prism_axis(handle,8,3.8,3.5,-39,11,Color("c68747"),0)
	Parts.prism_axis(handle,8,4.1,4.1,-41,-36,INK,0)
	Parts.prism_axis(handle,8,4.0,4.0,9,13,RED,0)
	Parts.box(handle,Vector3(0,-5,-12),Basis.IDENTITY,Vector3(2,5,3),INK)
	var spool := Vector3(0,-11,-12)
	for x: float in [-5,0,5]:
		var r := 6.5 if x == 0 else 8.0
		Parts._cylinder(handle,12,r,r,8 if x == 0 else 2,
			Transform3D(Basis(Vector3.BACK,PI/2),spool+Vector3.RIGHT*x),GOLD if x == 0 else INK)
	_mesh(_grip,handle,paint)
	_grip.add_child(_crank)
	_crank.position = spool
	var crank := Parts._begin()
	Parts.box(crank,Vector3(-7,0,4),Basis.IDENTITY,Vector3(1.3,1.3,5),GOLD)
	Parts.box(crank,Vector3(-12,0,8),Basis.IDENTITY,Vector3(5,2.6,2.6),INK)
	_mesh(_crank,crank,paint)
	for i in SECTIONS:
		var st := Parts._begin()
		var r := 3.55-i*0.26
		Parts.prism_axis(st,7,r,r-0.26,0,LENGTH,Color("9d572a"),0)
		Parts.prism_axis(st,7,r+0.3,r+0.3,LENGTH-8,LENGTH+0.4,GOLD if i < SECTIONS-1 else RED,0)
		_rod.append(_mesh(_grip,st,paint))
	var bobber := Parts._begin()
	Parts.prism(bobber,10,0.07,0.17,-0.16,0.06,WHITE,0)
	Parts.prism(bobber,10,0.17,0.1,0.06,0.23,RED,0)
	Parts.prism(bobber,8,0.037,0.037,0.22,0.48,GOLD,0)
	_float = _mesh(self,bobber,paint)
	var thread := Parts._begin()
	Parts.prism(thread,5,0.014,0.014,0,1,WHITE,0)
	_line = _mesh(self,thread,paint)
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mesh(parent: Node3D, st: SurfaceTool, paint: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = Parts._end(st)
	part.material_override = paint
	parent.add_child(part)
	return part

func fish(game: Node, clock: float, speed: float, dt: float, fish_pool: WakeFish) -> void:
	var t := fmod(clock,2.0*INTERVAL)
	var bite := smoothstep(1.2,1.65,t)*(1.0-smoothstep(2.0,2.38,t))
	var pull := smoothstep(1.96,2.46,t)*(1.0-smoothstep(4.9,7.2,t))
	var pump := pull*(0.75+0.25*cos(5.0*(t-2.46)))
	var sway := sin(clock*1.63)
	_v.torso.rotation = Vector3(0.12+0.04*sway+0.17*bite-0.31*pump,0.045*sin(clock),-0.055*pump)
	_v.head.rotation = Vector3(0.18-0.08*bite+0.24*pump,0.13*sin(1.4*clock),0.05*sway)
	_grip.position = Vector3(6,34+18*pump,55-7*pump)
	_grip.rotation.x = -0.54+0.18*bite-0.51*pump+0.06*sway
	_wind += dt*(1.2+10.0*pull+1.1*sin(clock*1.7))
	_crank.rotation.x = _wind
	_hand(_v.shoulder,_v.elbow,_v.wrist,1,_grip.position)
	_hand(_v.free_arm,_elbow,_wrist,-1,_grip.transform*_crank.transform*Vector3(-14,0,8))

	# The top sections take most of the bend. Use their actual endpoint
	# for the line, even as the player passes and the boat rolls.
	var tip := Vector3.ZERO
	var bend := 0.26+0.66*bite+0.94*pump
	for i in SECTIONS:
		var part := _rod[i]
		part.position = tip
		part.rotation.x = bend*pow(float(i)/(SECTIONS-1),1.65)
		tip += part.basis.z*LENGTH
	var end := _grip.to_global(tip)
	var at := global_position+global_basis.z*(7.8-1.7*pull+0.25*sway)
	at += get_parent().global_basis.z*speed*0.97
	at.y = game.water_at(at)
	if fish_pool != null and t >= 1.94 and t-dt < 1.94:
		_leap = fish_pool.leap_from(at,-global_basis.z,1.23,1.75,2.15)
	at.y += 0.04-0.36*bite+0.07*sin(clock*5)
	# A jumping fish lifts the float with it. Follow the actual bent spine
	# until the mouth goes under again, then leave the float on the swell.
	var lift := 0.0
	if _leap != null and _leap.clock > 0.0 and (_leap.went_in or not _leap.node.visible):
		_leap = null
	if _leap != null and _leap.out:
		lift = smoothstep(0.0,0.45,_leap.mouth.y-_leap.level)
		at = at.lerp(_leap.mouth,lift)
	var line := Basis(Quaternion(Vector3.UP,at.direction_to(end)))
	_float.global_transform = Transform3D(line,at+line.y*(0.72*lift))
	_line.global_transform = Transform3D(line.scaled_local(Vector3(1,at.distance_to(end),1)),at)
	_ring -= dt
	if _ring <= 0.0 and game.water != null and lift == 0.0:
		_ring = 0.87-0.62*maxf(bite,pull)
		game.water.mark(at,true,0.46+0.52*maxf(bite,pull),0.25,2.1+1.7*pull,1.3)

func _hand(arm: Node3D, elbow: Node3D, wrist: Node3D, side: float, target: Vector3) -> void:
	var palm := Quaternion(Vector3.DOWN,arm.position.direction_to(target))
	Hands.place_hand(arm,elbow,wrist,side,target-palm*(Vector3.DOWN*10.0),palm,1.0)
