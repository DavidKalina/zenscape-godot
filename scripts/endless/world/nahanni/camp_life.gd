extends Node3D
## Waterfall camp. The three friends share the visitor's camera, hat catch,
## contact and wing visit. Add their own gestures after the visitor poses.
const Person = preload("res://scripts/endless/park_person.gd")
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const CREAM := Color("fff1c9")
const RED := Color("ca382880")
const LEATHER := Color("653b2d80")
var game: Node3D
var camper: Person
var hiker: Person
var runner: Person
var _armed := true
var _wake := -1.0
var _bank := 0.0
var _clock := 0.0
var _welcomed := false
var _toss_age := 10.0

func caption() -> String:
	return "Hat trick" if _toss_age < 2.0 else "Camp flyby"

func setup(host: Node3D, people: Array) -> void:
	game = host
	camper = people[0]
	hiker = people[1]
	runner = people[2]
	_knit(camper.visitor)
	_pack(hiker.visitor)
	_goggles(runner.visitor)

# Local centimetres about the hat pivot. Keep the original pivot for
# BridgeHat, including when a wing actually brushes someone's head.
func _knit(v: Visitor) -> void:
	v.hat.get_child(0).hide()
	v._shape(RED,[[-3,17,17,0,0],[9,16,16,0,0],[18,10,10,0,-4],[21,5,5,0,-6]])
	v._shape(CREAM,[[-3,18,18,0,0],[3,18,18,0,0]])
	v._shape(CREAM,[[9,16.5,16.5,0,0],[12,15,15,0,-1]])
	v._shape(CREAM,[[18,5,5,0,-6],[24,10,10,0,-7],[30,7,7,0,-7],[33,3,3,0,-7]])
	v._finish(v.hat)
	v._shape(RED,[[62,18,17,0,0],[68,22,21,0,0],[76,19,19,0,0]])
	v._shape(RED,[[23,8,3,-12,18],[49,9,4,-10,15],[70,8,4,-7,17]])
	v._shape(CREAM,[[28,8.5,3.5,-12,18],[32,8.5,3.5,-12,18]])
	v._finish(v.torso)

func _pack(v: Visitor) -> void:
	v.hat.get_child(0).hide()
	var straw := Color("dca15180")
	v._shape(straw,[[-3,33,34,0,0],[0,33,34,0,0],[3,17,17,0,0],[14,14,15,0,-1]],12)
	v._shape(LEATHER,[[2,18,18,0,0],[7,17,17,0,0]],12)
	v._finish(v.hat)
	v._shape(LEATHER,[[-4,21,16,0,-31],[9,29,20,0,-32],[70,30,19,0,-33],[82,24,16,0,-33]])
	for s in [-1,1]:
		v._shape(straw,[[10,3,2,s*12,16],[58,4,3,s*14,10],[67,4,5,s*14,0]])
		v._shape(straw,[[8,7,13,s*27,-31],[38,8,14,s*27,-31]])
	v._finish(v.torso)
	var roll := Node3D.new()
	v.torso.add_child(roll)
	roll.position = Vector3(0,85,-36)
	roll.rotation.z = PI*0.5
	v._shape(Color("d7603380"),[[-42,13,13,0,0],[42,13,13,0,0]],12)
	for x in [-23,23]:
		v._shape(LEATHER,[[x-3,14,14,0,0],[x+3,14,14,0,0]],12)
	v._finish(roll)

func _goggles(v: Visitor) -> void:
	v.hat.get_child(0).hide()
	v._shape(RED,[[-1,14,15,0,0],[6,14,15,0,0],[11,7,8,0,-1]])
	v._shape(CREAM,[[-2,17,12,0,11],[0,17,12,0,11]])
	v._finish(v.hat)
	for x in [-6,6]:
		v._shape(CREAM,[[7,7,4,x,11],[16,7,4,x,11]])
		v._shape(Color("17485d00"),[[8,6,4,x,12],[15,6,4,x,12]])
	v._finish(v.head)

func step(dt: float, flying: bool) -> void:
	_toss_age += dt
	var offset: Vector3 = game.plane.position-camper.home
	var distance := offset.length()
	if distance > 90.0: _armed = true
	if distance > 350.0:
		_bank = 0.0
		_wake = -1.0
		_welcomed = false
		return
	_clock += dt
	if flying:
		_welcomed = false
		# Wait until the plane passes, leaving time for the shutter.
		if _armed and distance < 22.0 and game.plane.speed > 30.0 and offset.dot(game.plane.velocity) >= 0.0:
			_armed = false
			_wake = 0.0
	elif not _welcomed and distance < 30.0 and game.plane.speed < 3.0:
		_welcomed = true
		runner.wave_back()
		hiker.raise_arm()
	if _wake >= 0.0:
		# Start inside the flyby camera’s departure window so it stays for the catch.
		if _wake < 0.16 and _wake+dt >= 0.16 and flying and camper.spring <= 0.0:
			if camper.hat.time < 0.0: camper.hat.lift(camper,game.plane.velocity)
			_toss_age = 0.0
		_wake += dt
		if _wake > 1.8: _wake = -1.0
		elif flying and not hiker.reacting(): _stagger()
	# The runner banks on the approach, then frees both hands for the camera.
	var spread := flying and distance < 215.0 and not runner.busy() and runner.ovation < 0.0
	if runner.camera != null and runner.camera.visible: spread = false
	_bank = move_toward(_bank,1.0 if spread else 0.0,dt*4.0)
	if _bank > 0.0 and not runner.reacting() and runner.running == 0.0 and runner.inspect == 0.0:
		_wings()

func _stagger() -> void:
	var t := _wake
	var duck := smoothstep(0.0,0.18,t)*(1.0-smoothstep(0.18,0.52,t))
	var sway := smoothstep(0.20,0.54,t)*(1.0-smoothstep(0.55,1.8,t))*cos(7.0*(t-0.54))
	var v := hiker.visitor
	v.torso.position += Vector3(0,-30,-12)*duck
	hiker.legs.set_shader_parameter("dip",147.0-v.torso.position.y)
	v.torso.rotation.x += 0.57*duck
	v.torso.rotation.z += 0.49*sway
	v.head.rotation.z -= 0.22*sway

func _wings() -> void:
	var v := runner.visitor
	v.torso.rotation.z += 0.65*sin(_clock*3.9)*_bank
	v.shoulder.rotation = v.shoulder.rotation.lerp(Vector3(0,0,1.57),_bank)
	v.free_arm.rotation = v.free_arm.rotation.lerp(Vector3(0,0,-1.57),_bank)
	v.elbow.rotation *= 1.0-_bank
	runner.other_elbow.rotation *= 1.0-_bank
