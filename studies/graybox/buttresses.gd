extends "res://studies/graybox/flyby.gd"
## Double Flight. Pass between the ribs or follow the curve of the beam.
const Ruins = preload("res://scripts/endless/double_flight.gd")
const Headland = Ruins.Headland
const CREST := Vector2(540,1200)
var window_start: Vector3
var window: Person
var _lean := 1.0

# Turn the park's eastbound headland north to match the other approaches.
static func reach() -> Rect2:
	return Rect2(-220,-755,600,1125)

static func terrace(x: float, z: float) -> Vector2:
	var p := Headland.CREST+Vector2(-z,x)
	var h := Headland.surface(Vector2(-60,0),p.x,p.y,0.0,0.0,0.0).x
	return Vector2(smoothstep(-60.0,-5.0,h),h)

func setup(game, origin: Vector3) -> void:
	var ruins := Ruins.new()
	add_child(ruins)
	ruins.layout = Transform3D(Ruins.REVERSE,origin)
	ruins.setup(game,false)
	var base := Vector3(origin.x,game.field.height(origin.x,origin.z),origin.z)
	game.request(self,"Double Flight","flyby",base+Vector3(-3,56,223),1)
	# Heights sampled on the aged coping. The seated hips are 1.06 m
	# ahead of the standing origins, just over the two different lips.
	crowd.append(game.seated_person(self,"Paz",base+Vector3(16,46.28,0.98),83.0))
	crowd.append(game.seated_person(self,"Rowan",base+Vector3(8,24.91,1.18),96.0))
	window_start = base+Vector3(-170,38,11)
	window = game.person(self,"Finn",base+Vector3(32.23,26.11,5.35))
	crowd.append(window)

func _lean_on_jamb(dt: float) -> void:
	if not window.visible: return
	var turn := angle_difference(-PI/2,window.facing)
	var resting := not window.reacting() and window.cheer < 0.0 and window.ovation < 0.0
	_lean = move_toward(_lean,1.0 if resting else 0.0,dt*4.0)
	var weight := _lean*(1.0-smoothstep(0.8,1.55,absf(turn)))
	if window.camera != null: weight *= 1.0-smoothstep(0.0,0.35,window.camera.lift)
	if weight <= 0.0 or window.reacting(): return
	# Plant the boots facing out. Follow the plane with the head until
	# it's time to let go of the stone and turn through the opening.
	var v := window.visitor
	v.rotation.y -= turn*weight
	v.torso.rotation.z += 0.39*weight
	v.head.rotation.z -= 0.26*weight
	v.head.rotation.y += turn*weight
	var wrist := window.home+Vector3(-0.19,1.86,-0.80)
	var palm := v.torso.global_basis.orthonormalized().get_rotation_quaternion().inverse()*Quaternion(Vector3.RIGHT,PI)
	Person.FieldCamera.place_hand(v.free_arm,window.other_elbow,window.other_wrist,-1.0,
		v.torso.to_local(wrist),palm,weight)

func step(game, dt: float, move: Dictionary) -> void:
	super.step(game,dt,move)
	# Keep the flyby lens out of the central pier on either approach.
	window.avoid = window.home+Vector3(4.0*signf(game.plane.velocity.x),2.0,-3.65)
	_lean_on_jamb(dt)
	var who := crowd[0]
	var weight := 1.0-smoothstep(0.6,1.1,game.perches[who].approach)
	if not who.visible or weight <= 0.0: return
	# Rest one hand on the sloped cap, leaving the other free to wave.
	var v := who.visitor
	v.torso.rotation.z += weight*0.20
	var wrist := who.home+Vector3(-0.51,0.04,0.73)
	var palm := v.torso.global_basis.orthonormalized().get_rotation_quaternion().inverse()*Quaternion(Vector3.RIGHT,-PI/2)
	Person.FieldCamera.place_hand(v.free_arm,who.other_elbow,who.other_wrist,-1.0,
		v.torso.to_local(wrist),palm,weight)
