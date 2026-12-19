extends RefCounted
## Overlay the friends' greetings on the normal wave. Camera work, physical
## contact and clapping still use the shared spectator rig.
const Person = preload("res://scripts/endless/park_person.gd")
const Hands = preload("res://scripts/endless/park_camera.gd")
enum { PUMP, SHADE, SIGNAL, FRAME, BRACE }
const GESTURES := {
	"the acrobat": PUMP, "the kayaker": SIGNAL, "the seed collector": SHADE,
	"the daredevil": PUMP, "the climber": PUMP, "the rambler": PUMP,
	"the gatekeeper": SIGNAL, "the ranger": SIGNAL, "the trail guide": SIGNAL,
	"the guide": SHADE, "the lookout": SHADE, "the birder": SHADE,
	"the photographer": FRAME, "the painter": FRAME, "the surveyor": FRAME,
	"the naturalist": BRACE, "the botanist": BRACE, "the backpacker": BRACE,
	"the ferryman": BRACE,
}

class Friend:
	var who: Person
	var gesture: int
	var phase: float
	var weight := 0.0
	var passing := false
	var wake := INF

var _friends: Array[Friend] = []
var _clock := 0.0

func setup(people: Array) -> void:
	_friends.clear()
	for who: Person in people:
		# Leave the seated perches and camp's own comedy alone.
		if not GESTURES.has(who.label): continue
		var friend := Friend.new()
		friend.who = who
		friend.gesture = GESTURES[who.label]
		friend.phase = TAU*posmod(who.label.hash(),23)/23.0
		_friends.append(friend)
	reset()

func reset() -> void:
	_clock = 0.0
	for f in _friends:
		f.weight = 0.0
		f.passing = false
		f.wake = INF

func step(dt: float, game: Node3D, flying: bool) -> void:
	if not flying:
		if _clock > 0.0: reset()
		return
	_clock += dt
	var p: Vector3 = game.plane.position
	var velocity: Vector3 = game.plane.velocity
	for f in _friends:
		var who := f.who
		var offset := p-who.home
		if not who.visible or offset.length_squared() > 360.0*360.0:
			f.weight = 0.0
			f.passing = false
			f.wake = INF
			continue
		var arriving := offset.dot(velocity) < 0.0
		f.wake += dt
		if f.passing and not arriving and velocity.length_squared() > 20.0*20.0:
			f.wake = 0.0
		f.passing = arriving and offset.length_squared() < 45.0*45.0
		if who.reacting() or who.running > 0.0 or who.inspect > 0.0 or (who.camera != null and who.camera.visible):
			f.weight = 0.0
			continue
		var cheer := maxf(who.cheer,who.ovation)
		var approach := arriving and (who.greeting or who.audible)
		var excited := cheer >= 0.0 or who.excitement > 0
		var active := approach or f.wake < 1.4 or excited
		f.weight = move_toward(f.weight,1.0 if active else 0.0,dt*5.5)
		if f.weight > 0.0:
			_pose(f,cheer,excited)

func _pose(f: Friend, cheer: float, excited: bool) -> void:
	var actor := f.who
	var v := actor.visitor
	var t := _clock+f.phase
	var w := f.weight
	# The gloves meet at 5.4. Keep the body language through the applause.
	var arms := w*(1.0-smoothstep(5.12,5.40,cheer))
	if cheer > 7.0: w *= 1.0-smoothstep(7.0,7.6,cheer)
	var gust := (1.0-smoothstep(0.22,1.15,f.wake))*smoothstep(0.0,0.13,f.wake)
	match f.gesture:
		PUMP:
			# Punch the sky with alternate fists, then rock with the applause.
			var beat := sin(t*(13.0 if excited else 8.5))
			v.torso.rotation.z += w*0.32*beat
			v.head.rotation.x -= w*0.24*absf(beat)
			_arm(v.shoulder,v.elbow,1.8+0.78*beat,0.90-0.57*beat,arms)
			_arm(v.free_arm,actor.other_elbow,-1.8+0.78*beat,-0.90-0.57*beat,arms)
		SIGNAL:
			# Broad, mirrored sweeps to guide the pilot down.
			var sweep := sin(6.8*t)
			var angle := (2.30 if excited else 1.48)+0.57*sweep
			_arm(v.shoulder,v.elbow,angle,0.15,arms)
			_arm(v.free_arm,actor.other_elbow,-angle,-0.15,arms)
			v.torso.rotation.x += w*(0.16-0.14*sweep-0.50*gust)
		SHADE:
			# Shade the eyes with one hand and wave with the other.
			v.torso.rotation.z += w*0.26*sin(t*4.0)
			v.head.rotation.x += w*(0.30*gust+0.16*sin(t*10.0))
			_hand(actor,1.0,Vector3(13,15,24),arms,Quaternion(Vector3.FORWARD,PI*0.5))
			_arm(v.free_arm,actor.other_elbow,-2.3,-0.5*sin(11.0*t),arms)
		FRAME:
			# Frame the picture between two palms and try both orientations.
			v.torso.rotation.z += w*0.40*sin(t*3.8)
			v.head.rotation.z -= w*0.18*sin(t*3.8)
			_hand(actor,1.0,Vector3(34,14,34),arms)
			_hand(actor,-1.0,Vector3(-34,-9,34),arms)
		BRACE:
			# Flinch into the slipstream, then peek up again.
			var recoil := maxf(gust,0.48 if excited else 0.0)
			v.torso.rotation.x += w*(0.76*recoil-0.18)
			v.head.rotation.x += w*(0.28*recoil-0.13)
			_hand(actor,1.0,Vector3(20,-2,4),arms)
			_hand(actor,-1.0,Vector3(-20,-2,4),arms*recoil)
			if gust > 0.0:
				v.torso.position += Vector3(0,-33,-14)*w*gust
				actor.legs.set_shader_parameter("dip",147.0-v.torso.position.y)

func _arm(arm: Node3D, elbow: Node3D, lift: float, bend: float, weight: float) -> void:
	arm.rotation = arm.rotation.lerp(Vector3(0,0,lift),weight)
	elbow.rotation = elbow.rotation.lerp(Vector3(0,0,bend),weight)

func _hand(actor: Person, side: float, at: Vector3, weight: float, palm := Quaternion(Vector3.RIGHT,PI)) -> void:
	if weight <= 0.0: return
	var v := actor.visitor
	var arm := v.shoulder if side > 0 else v.free_arm
	var elbow := v.elbow if side > 0 else actor.other_elbow
	var wrist := v.wrist if side > 0 else actor.other_wrist
	Hands.place_hand(arm,elbow,wrist,side,v.head.transform*at,palm,weight)
