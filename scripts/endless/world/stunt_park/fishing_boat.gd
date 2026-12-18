extends Node3D
## One inshore boat in the Sound. Bow is -Z. The hull and its solid follow
## the waterline together, with the small pitch and roll on the model.
const Hull = preload("res://scripts/endless/world/stunt_park/fishing_hull.gd")
const Angler = preload("res://scripts/endless/world/stunt_park/angler.gd")
const WakeFish = preload("res://scripts/endless/wake_fish.gd")
const CENTRE := Vector3(1507,-40,4125)
const ACROSS := 25.0
const ALONG := 78.0
const BOXES := [
	[-2.32,-1.0,-3.8,2.32,1.5,5.5],[-1.6,-0.8,-5.2,1.6,1.86,-3.8],
	[-0.78,-0.4,-6.25,0.78,2.05,-5.2],[-1.65,1.5,-3.85,1.65,3.98,-0.44],
	[-0.12,3.98,-1.94,0.12,6.18,-1.7],
]

const Person = preload("res://scripts/endless/park_person.gd")
var skipper: Person
var _hull := MeshInstance3D.new()
var _crew: Array[Angler] = []
var _fish: WakeFish
var _time := 0.0
var _angle := 0.38
var _wash := 0.0

func build(game: Node, paint: Material) -> void:
	name = "FishingBoat"
	add_child(_hull)
	_hull.mesh = Hull.new().build()
	_hull.material_override = Hull.paint()
	if WakeFish.wanted():
		_fish = WakeFish.new()
		# The leap and its splash stay where they began as the boat passes.
		_fish.top_level = true
		add_child(_fish)
		_fish.setup_leaps()
		if game.look != null: _fish.sea = game.look.water
	for side: float in [-1.0,1.0]:
		var fisher := Angler.new()
		_hull.add_child(fisher)
		fisher.position = Vector3(side*1.68,Hull.DECK,1.45 if side < 0 else 3.97)
		fisher.rotation.y = side*(1.23 if side < 0 else 0.91)
		fisher.build(paint,side < 0)
		_crew.append(fisher)
	step(game,0.0)

# Anchored launches share the fishing boat's swell and deck, without a wake.
func moor(park, at: Vector3, yaw: float, open: bool) -> Array:
	position = at
	rotation.y = deg_to_rad(yaw)
	add_child(_hull)
	_hull.mesh = Hull.new().build(open)
	_hull.material_override = Hull.paint()
	var who := "the oarswoman" if open else "the skipper"
	var ask: Array[String] = ["water"]
	var coat := Color("218f90") if open else Color("d6892a")
	skipper = park._person_at(who,to_global(Vector3(0,Hull.DECK,2.3)),ask,coat)
	park.dares.add(park,skipper,"sound skim" if open else "wake skim",0.5 if open else 5.0)
	if not open: skipper.avoid = to_global(Vector3(0,3,-2))
	return BOXES.slice(0,3) if open else BOXES

func step(game: Node, dt: float) -> void:
	if skipper != null:
		visible = game.camera.global_position.distance_squared_to(position) < 1650.0*1650.0
		if visible:
			position.y = CENTRE.y
			_swell(game,dt)
			skipper.home = _hull.to_global(Vector3(0,Hull.DECK,2.3))
			skipper.position = skipper.home
		return
	_time += dt
	# Alternate which line gets a bite. Ease off the throttle while they
	# play it, keeping just enough way on to steer.
	var t := fmod(_time,Angler.INTERVAL)
	var drift := smoothstep(0.5,2.0,t)*(1.0-smoothstep(6.0,9.5,t))
	var rate := lerpf(0.085,0.012,drift)
	_angle = fmod(_angle+rate*dt,TAU)
	position = CENTRE-Vector3(ACROSS*sin(_angle),0,-ALONG*cos(_angle))
	var aft := Vector3(ACROSS*cos(_angle),0,ALONG*sin(_angle))
	rotation.y = atan2(aft.x,aft.z)
	if _fish != null: _fish.step_leaps(dt,game.camera.global_position)
	var distance: float = game.camera.global_position.distance_squared_to(position)
	visible = distance < 1650.0*1650.0
	if not visible: return
	_swell(game,dt)
	var speed := aft.length()*rate
	for i in _crew.size():
		_crew[i].visible = distance < 480.0*480.0
		if _crew[i].visible:
			_crew[i].fish(game,_time+i*Angler.INTERVAL,speed,dt,_fish)
	if game.water != null and distance < 550.0*550.0:
		_wash += speed*dt
		if _wash >= 1.12:
			_wash -= 1.12
			var force := smoothstep(0.3,3.6,speed)
			game.water.mark(position+basis.z*5.6,false,force,1.8,5.8,4.5)
			for side: float in [-1.0,1.0]:
				game.water.mark(position+basis.x*side*2.1-basis.z*2.2,false,force*0.78,1.3,3.0,2.8,basis.x*side*1.65)

func _swell(game: Node, dt: float) -> void:
	var sea = game.look.water if game.look != null else null
	if sea != null:
		var bow := position-basis.z*4.0
		var stern := position+basis.z*4.0
		var port := position-basis.x*1.9
		var starboard := position+basis.x*1.9
		var fore: float = sea.height_at(bow.x,bow.z)
		var back: float = sea.height_at(stern.x,stern.z)
		var left: float = sea.height_at(port.x,port.z)
		var right: float = sea.height_at(starboard.x,starboard.z)
		# Give the full midsection more weight when a short crest passes
		# between the four points that set the tilt.
		var middle: float = sea.height_at(position.x,position.z)
		position.y += (fore+back+left+right+3.0*middle)/7.0
		var slope := Vector3(atan((fore-back)/8.0),0,atan((right-left)/3.8))
		_hull.rotation = _hull.rotation.lerp(slope,1.0-exp(-dt*4.5))
