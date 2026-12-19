extends Node3D
## Seed 1's river crossing, falls camp and photographers.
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
const Portrait = preload("res://scripts/endless/park_portrait.gd")
const Album = preload("res://scripts/endless/scrapbook.gd")
const FlybyPrint = preload("res://scripts/endless/world/nahanni/flyby_print.gd")
const CAPTIONS := {"arch":"Arch pass","near":"Near miss","flyby":"Overhead pass",
		"bridge":"Under the bridge","water":"Water skim"}
var window: Portrait
const Callout = preload("res://scripts/endless/world/nahanni/spectator_call.gd")
const Print = preload("res://scripts/endless/photo_handover.gd")
var _call: Callout
var _print: Print
var _skim := preload("res://scripts/endless/skim_pass.gd").new()
var _watching: Person
var _won := false
var _shot: FlybyPrint
var _wait := -1.0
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
	window = Portrait.new()
	window.souvenirs = true
	window.pace_portrait = "--full-rate-portraits" not in preload("res://scripts/launch_args.gd").user_args()
	window.meet_lead = 5.5
	window.shutter.connect(_snap)
	var hud: Node = game.pause_menu.get_parent() if game.pause_menu != null else self
	_call = Callout.new()
	_print = Print.new()
	hud.add_child(_call)
	hud.add_child(_print)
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
		var request := "arch"
		match s.handle:
			"nahanni/fin_falls": request = "near"
			"nahanni/lake_falls": request = "water"
		for row: Array in s.params.get("perches",[]):
			var who := _person(row[0],frame*Vector3(row[1],row[4],row[2]),Color(row[3]),request)
			var perch := Perch.new()
			perch.rise_at = row[5]
			perch.setup(who)
			_perches[who] = perch
		for row: Array in s.params.visitors:
			var at := frame*Vector3(row[1],0,row[2])
			_walker(row[0],Vector2(at.x,at.z),Color(row[3]),request)
	flags.commit()
	_walker("the camper",CAMP+Vector2(3,4),Color("ffc737"))
	_walker("the hiker",CAMP+Vector2(5,6),Color("249ca9"))
	_walker("the trail runner",CAMP+Vector2(17,3),Color("dc4938"))
	# The bridge poses the keeper and passes their reaction to the crowd.
	if span.has("keeper"):
		span.keeper.ask.assign(["bridge"])
		people.append(span.keeper)
		window.flyby.bridge_keeper = span.keeper

func _person(label: String, at: Vector3, coat: Color, request: String) -> Person:
	var who := Person.new()
	add_child(who)
	who.visitor.shell_color = coat
	who.visitor.trim_color = coat.darkened(0.38)
	who.setup_person(label,at,[request])
	if request == "water": who.skim_gap = 1.5
	who.hide()
	people.append(who)
	return who

func _walker(label: String, at: Vector2, coat: Color, request := "flyby") -> void:
	_ground.append(_person(label,Vector3(at.x,game.field.height(at.x,at.y),at.y),coat,request))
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

func _exit_tree() -> void:
	if _shot != null: _shot.finish(false)

func reset_flight() -> void:
	_last = Vector3.INF
	if window == null: return
	_finish()
	_watching = null
	_call.hide()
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
	var move: Dictionary = events.get("near",{})
	var under: bool = flying and _last != Vector3.INF and game.isle_bridges.passed(CROSSING,_last,p)
	if flying:
		if under and (move.is_empty() or move.kind == "pass"):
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
	if flying:
		window.step(dt,game,people,visit)
	else:
		if window.subject != null: window.reset_flight()
		window.flyby.source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _watching != window.subject:
		_finish()
		_watching = window.subject
		_won = false
		_skim.reset()
	if _watching != null:
		_score(dt,events,move,under,p)
		if _wait >= 0.0:
			_wait -= dt
			if _wait <= 0.0: _finish()
	if not flying: _print.hide()
	var speaker := window.subject
	if speaker == null:
		var best := 320.0 if flying else 55.0
		for who in people:
			if not who.visible or game.camera.is_position_behind(who.position): continue
			var d := p.distance_to(who.position)
			if d >= best: continue
			if not window.in_sight(game,who.position+Vector3.UP*1.65,p): continue
			speaker = who
			best = d
	if game.overlay != null or game.stage != null or game.binoculars_active(): speaker = null
	_call.follow(dt,game,speaker)

func _score(dt: float, events: Dictionary, move: Dictionary, under: bool, p: Vector3) -> void:
	if _won: return
	var home := _watching.home
	var kind: String = move.get("of",move.get("kind",""))
	var at: Vector3 = move.get("at",p)
	match _watching.ask[0]:
		"arch": _won = kind == "thread" and move.get("under",false) and at.distance_to(home) < 85.0
		"near": _won = kind in ["graze","thread","pull-out"] and at.distance_to(home) < 90.0
		"bridge": _won = under
		"water": _won = _skim.step(game,dt,events,"water",_watching.skim_gap,p.distance_to(home)<90.0)
		"flyby": _won = p.y > home.y and p.distance_to(home) < 22.0
	if _won and _wait >= 0.0:
		_watching.celebrate(false)
		# When the opening comes after the photographer, keep the frame
		# from the actual thread instead of the approach to the arch.
		if _watching.ask[0] == "arch" and _shot != null:
			var delay := p.distance_to(at)/maxf(game.plane.speed,1.0)
			var frame := window.flyby.delayed(maxf(0.05,delay))
			if frame != null: _capture(frame)

func _capture(frame: Texture2D) -> void:
	if _shot != null: _shot.finish(false)
	_shot = FlybyPrint.new(frame)

func _snap(who: Person) -> void:
	_call.flash = 0.25
	# Leave time for NearMiss to report the exit from an opening.
	_wait = 1.15
	if _won: who.celebrate(false)
	if DisplayServer.get_name() == "headless": return
	var film := window.flyby
	# Prefer the approach just before the crossing, while the wings still
	# fit. A last-second turn may only have the live source available.
	var frame := film.delayed(0.10)
	if frame == null:
		film.request_source()
		await RenderingServer.frame_post_draw
		if _watching != who or _wait < 0.0: return
		frame = film.source.get_texture()
	_capture(frame)

func _finish() -> void:
	_wait = -1.0
	if _shot == null: return
	var shot := _shot
	_shot = null
	shot.finish(true)
	if shot.image == null or shot.image.is_empty(): return
	var caption: String = CAPTIONS[_watching.ask[0]] if _won else "Flyby"
	var label := _watching.label.capitalize()
	Album.open().add(shot.image,label,caption,shot.png)
	_print.show_photo(shot.image,label,caption)
