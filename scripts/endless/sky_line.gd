extends Node3D
## Fly west across the basin. The balloonist has a springy crown. The
## second basket gives a clear side view of the plane under the rock.
const Fleet = preload("res://scripts/endless/endless_balloons.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Span = preload("res://scripts/endless/world/stunt_park/southern_arch.gd")
const Fish = preload("res://scripts/endless/windfish.gd")

const START := Vector3(3960,2,3095)
const BOUNCE := Vector3(3730,0,3095)
const FISH := Vector3(3450,12,3095)
const ARCH := Vector3(2950,-20,3095)
const MARK := "sky_line"

var rider: Person
var spotter: Person
var game: Node
var _fleet: Fleet
var _rigs: Array[Fleet.Balloon] = []
var _people: Array[Person] = []
var _sock := Fish.new()
var _inside := false
var _springs := {}
var struck := Vector3.INF

func add_spring(move: Dictionary, who: String) -> Person:
	_springs[_rigs.size()] = move
	return _board(who,move.at-Vector3.UP*8.5,1.65,move.cloth,move.cloth)

func setup(host: Node) -> void:
	name = "SkyLine"
	game = host
	_fleet = host.balloons
	add_child(_sock)
	_sock.setup_gate(FISH,PI/2)
	rider = _board("the balloonist",BOUNCE-Vector3.UP*8.5,1.65,0,2)
	rider.ask.assign(["bounce","koi","arch"])
	spotter = _board("the spotter",ARCH+Vector3(105,39,65),1.5,1,3)
	_board("the navigator",Vector3(2270,42,5710),1.5,4,0)
	_board("the lookout",Vector3(1340,116,1895),1.5,3,4)

func _board(label: String, at: Vector3, size: float, cloth: int, pattern: int) -> Person:
	var b := _fleet.anchored(at,size,cloth,pattern)
	var who := Person.new()
	add_child(who)
	who.visitor.shell_color = Fleet.FESTIVAL[cloth][0]
	who.visitor.trim_color = Fleet.FESTIVAL[cloth][2]
	who.setup_person(label,_floor(b),[])
	# Keep even the waving hand below the burner frame.
	who.scale = Vector3.ONE*0.90
	who.hide()
	_rigs.append(b)
	_people.append(who)
	return who

func _floor(b: Fleet.Balloon) -> Vector3:
	return b.gondola.to_global(Vector3(0,Fleet.FLOOR_Y-Fleet.MOUTH_Y+0.04,0.19))

## The camera leans out over the west rail so the rim stays out of frame.
func basket_eye() -> Vector3:
	return _floor(_rigs[1])+Vector3(-1.3,1.65,-0.55)

func step(dt: float, prev: Vector3, events: Dictionary) -> void:
	struck = Vector3.INF
	var flying: bool = game.hand_landing.flying() and not events.has("crash")
	var eye: Vector3 = game.camera.global_position
	for i in _rigs.size():
		var b := _rigs[i]
		var who := _people[i]
		var westbound: bool = i == 0 and game.plane.path_now().x < -0.65
		var crown := false
		if _springs.has(i):
			var f := Vector3.FORWARD.rotated(Vector3.UP,-deg_to_rad(_springs[i].way))
			crown = game.plane.path_now().dot(f) > 0.65 and game.plane.position.y > b.at.y+2.5
		if _fleet.step_anchored(b,game,dt,westbound or crown) and flying:
			if crown: struck = _springs[i].at
			who.wave_back()
			if i == 0: events[MARK] = "bounce"
		who.home = _floor(b)
		who.position = who.home
		var near := who.home.distance_to(game.plane.position) < 480.0
		who.visible = near
		if near or who.busy():
			who.greeting = flying and who.home.distance_to(game.plane.position) < Person.GREET_RANGE
			who.pose(dt,eye,game.plane.position,game.plane.rolling)
	if not flying:
		_inside = false
		return
	_through(prev,game.plane.position,events)

# A pass through the fabric wall doesn't count. Enter at the mouth, stay
# inside as it tapers, then emerge from the tail. The rims move slightly
# in the breeze, so score the centre line with a little play at the edge.
func _through(prev: Vector3, p: Vector3, events: Dictionary) -> void:
	if p.x >= prev.x or prev.distance_squared_to(p) > 400.0:
		_inside = false
		return
	var mouth: Vector3 = _sock.get_child(0).global_position
	var along := mouth.x-p.x
	var side := Vector2(p.z-mouth.z,p.y-mouth.y)
	if prev.x >= mouth.x and along >= 0.0:
		_inside = (side/Vector2(Fish.MOUTH,16)).length() <= 1.0
	if _inside and prev.x <= mouth.x-Fish.LENGTH: _inside = false
	if _inside:
		var t := smoothstep(0.0,Fish.LENGTH,along)
		if side.length() > lerpf(25.0,14.0,t): _inside = false
		elif along >= Fish.LENGTH:
			events[MARK] = "fish"
			_inside = false
	if prev.x >= ARCH.x and p.x < ARCH.x:
		var at := prev.lerp(p,inverse_lerp(prev.x,p.x,ARCH.x))
		var x := ARCH.z-at.z
		var ceiling := Span.soffit(x)
		if at.y > -40.0 and at.y < ceiling-40.0:
			events[MARK] = "arch"
			_people[1].raise_arm()
