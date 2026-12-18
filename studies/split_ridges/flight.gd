extends "res://studies/endless_flight.gd"
## Keep this study's launch and terrain choices out of the normal flight.
const StudyArgs = preload("res://scripts/launch_args.gd")
const SiteList = preload("res://scripts/endless/placed_list.gd")
const SURFACE := ["--no-title",
	"--cliff-geometry","--cliff-material","--crag-d","--crag-cut","--rock-light-a",
	"--rock-light-b","--no-ship","--bridge=0","--shops=0","--balloons=0","--no-trees",
	"--wind-forest=0","--cloud-cover=0.57","--weather=fair"]

class Resident extends "res://scripts/endless/spectator_flyby_actor.gd":
	var perch := preload("res://scripts/endless/bridge_perch.gd").new()

var _previous_args: Variant
var _ships: Array[Node3D] = []
var _residents: Array[Resident] = []

func _enter_tree() -> void:
	_previous_args = StudyArgs.override
	var own := StudyArgs.own_args()
	var flags := _study_flags(own)
	if GraphicsPreset.chosen_grass(GraphicsPreset.chosen()) == "ultra":
		flags.append("--mini-grass")
	StudyArgs.set_override(flags+own)

func _study_flags(own: PackedStringArray) -> PackedStringArray:
	var flags := PackedStringArray(SURFACE)
	flags.append("--world=res://studies/split_ridges/profile.gd")
	if not Array(own).any(func(a: String) -> bool: return a.begins_with("--at=")):
		var start: Vector2 = preload("res://studies/split_ridges/profile.gd").START
		flags.append_array(PackedStringArray(["--at=%d,%d"%[start.x,start.y],"--start-parked"]))
	return flags

func _exit_tree() -> void:
	super._exit_tree()
	StudyArgs.set_override(_previous_args)

func _ready() -> void:
	await super._ready()
	get_window().title = world.title
	_set_painted_turf(true)
	# The exploration chambers are seeded before the first streaming tick.
	for room in smash.walls.SITES: smash.walls.sites.erase(room.name)
	isle_bridges = preload("res://scripts/endless/isle_bridges.gd").new()
	add_child(isle_bridges)
	_compose()

func _compose() -> void:
	_bridge("high",Vector2(680,-940),Vector2(1170,-940),17.0)
	_bridge("north",Vector2(-1390,-3560),Vector2(-1090,-3560),4.0)
	_site("sea","southern_arch","wide",Vector2(909,-135),{"y":Field.SEA_Y})
	_site("broch","hill_fort","",Vector2(625,-940),{})
	_seat(Vector3(529,field.height(625,-940)+28.1,-936),0.0,Color("dc512d"))
	_arcade("summit",Vector2(-79,-46),0.0)
	_gables("beach",Vector2(-612,-1025))
	_arcade("head",Vector2(-1390,-3560),90.0)
	_gables("west",Vector2(-2160,-2750))
	_gables("north",Vector2(-860,-4560))
	_arcade("drums",Vector2(890,-4120),-64.0)
	_gables("east",Vector2(2160,-4080))
	_gables("watch",Vector2(2110,-2920))
	placed.prime(plane.position)
	_passage(Vector2(1380,-940),Vector2(455,820),-0.16,0.54)
	_passage(Vector2(-116,-1990),Vector2(920,352),1.63,0.54)

func _passage(centre: Vector2,radii: Vector2,phase: float,size: float) -> void:
	var vessel := preload("res://studies/split_ridges/passage.gd").new()
	add_child(vessel)
	vessel.setup(self,centre,radii,phase,size)
	_ships.append(vessel)

func _seat(at: Vector3, yaw: float, coat: Color) -> void:
	var actor := Resident.new()
	add_child(actor)
	actor.position = at
	actor.rotation.y = yaw
	actor.visitor.shell_color = coat
	actor.visitor.trim_color = coat.darkened(0.35)
	actor.build_flyby_actor()
	actor.perch.setup(actor)
	actor.pose_actor(0.0,0)
	actor.perch.idle(actor,0.0)
	_residents.append(actor)

func tick(delta: float) -> void:
	super.tick(delta)
	for vessel in _ships: vessel.step(self,delta)
	for actor in _residents:
		actor.visible = actor.position.distance_squared_to(camera.position) < 640.0*640.0
		if actor.visible: actor.perch.idle(actor,delta)

func _bridge(key: String,a: Vector2,b: Vector2,sag: float) -> void:
	var span: Dictionary = isle_bridges.attach(self,key,a,b,sag)
	if span.is_empty(): push_error("Could not fit the "+key+" crossing")

func _site(key: String,kind: String,skin: String,p: Vector2,params: Dictionary) -> void:
	placed.sites.append(SiteList.site_of(["ridges/"+key,kind,skin,p.x,p.y,0.0,params],world.id))

func _arcade(key: String,at: Vector2,heading: float,seat_inset := 0.0) -> void:
	var items := []
	for i in 3:
		var p := at+Vector2.RIGHT.rotated(deg_to_rad(heading))*float(i-1)*23.4
		items.append(["arcade_low_a" if i==0 else "arcade_low_r_a",p.x,field.height(p.x,p.y)-0.5,p.y,-heading,0.0,1.3])
	_site(key,"gorge_ruin","",at,{"y":0.0,"items":items})
	var lip := Vector2(items[2][1],items[2][3])+Vector2(7.5,4.1-seat_inset).rotated(deg_to_rad(heading))
	_seat(Vector3(lip.x,items[2][2]+39.0,lip.y),-deg_to_rad(heading),Color("ffb319"))

func _gables(key: String,at: Vector2) -> void:
	var items := []
	for i in 2:
		var p := at+Vector2(30,16)*i
		items.append(["gothic_rose_gable_a",p.x,field.height(p.x,p.y)-0.5,p.y,21.0+7.0*i,0.0,1.1])
	_site(key,"gorge_ruin","",at,{"y":0.0,"items":items})
	_seat(Vector3(at.x+0.3,items[0][2]+36.43,at.y+0.79),deg_to_rad(21.0),Color("2495b4"))
