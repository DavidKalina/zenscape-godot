extends Node3D
## Seed 1's river crossing, falls camp and onlookers. Visitors use the
## park's flyby camera and reactions without a list of photo requests.
const Perch = preload("res://scripts/endless/park_perch.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Bridges = preload("res://scripts/endless/isle_bridges.gd")
const PlacedSites = preload("res://scripts/endless/placed_sites.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Ground = preload("res://scripts/endless/ground_native.gd")
const CAMP := Vector2(683,361)
const CROSSING := "east fork"

var game: Node3D
var camp := preload("res://scripts/endless/lake_camp.gd").new()
var span := {}
var people: Array[Person] = []
var audience := preload("res://scripts/endless/park_audience.gd").new()
var visit := preload("res://scripts/endless/park_visit.gd").new()
var window: Node
var _ground: Array[Person] = []
var _perches: Dictionary[Person,Perch] = {}
var _last := Vector3.INF

func setup(host: Node3D, spectators: bool) -> void:
	game = host
	game.isle_bridges = Bridges.new()
	game.add_child(game.isle_bridges)
	span = game.isle_bridges.attach(game,CROSSING,Vector2(1880,-1450),Vector2(2220,-1550),
		14.0,Vector2(2055,-1502),spectators)
	add_child(camp)
	camp.setup_island(game.field,CAMP)
	_camp_ground()
	if not spectators: return
	window = preload("res://scripts/endless/park_portrait.gd").new()
	window.flyby.cover_height = 1.85
	add_child(window)
	var flags := preload("res://scripts/endless/peak_flags.gd").new()
	add_child(flags)
	for s: Dictionary in game.placed.sites:
		if not s.params.has("visitors"): continue
		var frame := PlacedSites.xform_of(s,game.field)
		if s.handle == "nahanni/meadow_gate":
			var bunting := preload("res://scripts/endless/flight_flags.gd").new()
			add_child(bunting)
			var peg := frame*Vector3(-32,0,10)
			bunting.position = Vector3(peg.x,game.field.height(peg.x,peg.z),peg.z)
			bunting.scale = Vector3.ONE*0.44
			bunting.setup("line",game.look.wind_direction if game.look != null else Vector2.RIGHT)
		for pole: Array in s.params.get("poles",[]):
			var foot := frame*Vector3(pole[0],0,pole[1])
			foot.y = game.field.height(foot.x,foot.z)
			flags.add_pole(foot,{"height":10.0,"wear":0.16,"lean":1.5})
		for row: Array in s.params.get("perches",[]):
			var who := _person(row[0],frame*Vector3(row[1],row[4],row[2]),Color(row[3]))
			var perch := Perch.new()
			perch.rise_at = row[5]
			perch.setup(who)
			_perches[who] = perch
		for row: Array in s.params.visitors:
			var at := frame*Vector3(row[1],0,row[2])
			_walker(row[0],Vector2(at.x,at.z),Color(row[3]))
	flags.commit()
	_walker("the camper",CAMP+Vector2(3,4),Color("ffc737"))
	_walker("the hiker",CAMP+Vector2(5,6),Color("249ca9"))
	_walker("the trail runner",CAMP+Vector2(17,3),Color("dc4938"))
	# The bridge poses the keeper and passes their reaction to the crowd.
	if span.has("keeper"):
		people.append(span.keeper)
		window.flyby.bridge_keeper = span.keeper

func _person(label: String, at: Vector3, coat: Color) -> Person:
	var who := Person.new()
	add_child(who)
	who.visitor.shell_color = coat
	who.visitor.trim_color = coat.darkened(0.38)
	who.setup_person(label,at,[])
	who.hide()
	people.append(who)
	return who

func _walker(label: String, at: Vector2, coat: Color) -> void:
	_ground.append(_person(label,Vector3(at.x,game.field.height(at.x,at.y),at.y),coat))
	if game.grass != null:
		game.grass.clear_walk(at-Vector2(1.5,1),at+Vector2(1.5,1),2.7)

func _camp_ground() -> void:
	var wind: Vector2 = game.look.wind_direction if game.look != null else Vector2.RIGHT
	var sun := Vector3(0.6,0.5,-0.2)
	if game.look != null and game.look.sun != null: sun = game.look.sun.global_transform.basis.z
	var smoke := preload("res://scripts/endless/park_signal.gd").smoke(
		Color("dad6cd"),Color("676b78"),60.0,4.0,wind.normalized()*0.66,sun,0.64,54,Color.TRANSPARENT,1.15)
	camp.add_child(smoke)
	smoke.position = Vector3(8,game.field.height(CAMP.x+8,CAMP.y+1)-camp.position.y+1.5,1)
	if game.grass != null:
		game.grass.clear_walk(CAMP+Vector2(1,-1),CAMP+Vector2(19,-1),8.0)
	# Match LakeCamp's bell tent and picnic table at their own ground heights.
	var body := StaticBody3D.new()
	body.collision_layer = game.arches.LAYER
	body.collision_mask = 0
	camp.add_child(body)
	var boxes: Array[AABB] = []
	var bell := Vector3(10,game.field.height(CAMP.x+10,CAMP.y-5)-camp.position.y,-5)
	Boxes.add_block(body,boxes,bell+Vector3.UP*0.6,Vector3(2.85,0.75,2.85))
	Boxes.add_block(body,boxes,bell+Vector3.UP*1.8,Vector3(1.6,0.6,1.6))
	Boxes.add_block(body,boxes,bell+Vector3.UP*3.0,Vector3(0.65,0.85,0.65))
	var table := Vector3(14,game.field.height(CAMP.x+14,CAMP.y+2)-camp.position.y,2)
	Boxes.add_block(body,boxes,table+Vector3.UP*0.5,Vector3(1.8,0.6,1.45))
	game.arches.loose.append({"name":"nahanni/camp","kind":"way","node":camp,"pos":camp.position,
		"cos":1.0,"sin":0.0,"solid":Boxes.build(boxes),"reach":24.0+Boxes.grow_most(),"spec":{},"no_break":true})
	Ground.bump_loose()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and window != null: window.clear()

func reset_flight() -> void:
	_last = Vector3.INF
	if window == null: return
	window.reset_flight()
	visit.reset()
	audience.reset(people)
	for who in people: who.calm()
	for perch in _perches.values(): perch.approach = 0.0

func step(dt: float, events: Dictionary) -> void:
	var p: Vector3 = game.plane.position
	camp.step(p,game.look.celestial.daylight if game.look != null else 1.0,dt)
	if window == null: return
	var flying: bool = game.hand_landing.flying() and not events.has("crash") and not events.has("lost")
	if events.has("crash") or (_last != Vector3.INF and _last.distance_to(p)>30.0): reset_flight()
	if flying:
		var move: Dictionary = events.get("near",{})
		if _last != Vector3.INF and game.isle_bridges.passed(CROSSING,_last,p) and (move.is_empty() or move.kind == "pass"):
			move = {"kind":"thread","band":"near","under":true}
		audience.step(dt,game.plane,move,people)
	elif audience.excitement > 0.0:
		audience.reset(people)
	_last = p if flying else Vector3.INF
	visit.step(dt,game,_ground)
	window.view.seat_weight = 0.0
	for who in people:
		if who.get_parent() != self: continue
		var d := p.distance_to(who.home)
		var perch: Perch = _perches.get(who)
		if perch != null and d > 255.0 and window.subject != who and not who.busy():
			perch.approach = 0.0
		if d < 700.0 or who.busy():
			who.show()
			who.greeting = flying and d < Person.GREET_RANGE
			if flying or who.spring > 0.0: who.check_contact(dt,game)
			else: who.fresh = true
			if perch != null: perch.before_pose(who)
			who.pose(dt,game.camera.global_position,p,game.plane.rolling)
			if perch != null: perch.after_pose(who,window,dt,d)
			if who == visit.person: visit.touch_wing(game.plane_figure)
		elif who.visible:
			who.calm()
			who.hide()
	window.step(dt,game,people,visit)
