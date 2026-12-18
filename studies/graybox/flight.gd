extends "res://studies/endless_flight.gd"
## Each location watches the same uninterrupted flight. Number keys move
## the plane, while only an explicit retry clears a request.
const Args = preload("res://scripts/launch_args.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Person = preload("res://scripts/endless/park_person.gd")
class Perch extends "res://scripts/endless/bridge_perch.gd":
	var rise_at := Person.GREET_RANGE

const Buttresses = preload("res://studies/graybox/buttresses.gd")
const Meadow = preload("res://studies/graybox/meadow.gd")
const WaterSkim = preload("res://studies/graybox/water_skim.gd")
const RuinWeave = preload("res://studies/graybox/ruin_weave.gd")
const STATIONS := {
	KEY_1:[preload("res://studies/graybox/arches.gd"),Vector2.ZERO],
	KEY_2:[preload("res://studies/graybox/flyby.gd"),Vector2(780,-200)],
	KEY_3:[preload("res://studies/graybox/air_show.gd"),Vector2(-720,130)],
	KEY_4:[Buttresses,Buttresses.CREST],
	KEY_6:[Meadow,Meadow.CENTER],
	KEY_7:[WaterSkim,WaterSkim.CENTER],
	KEY_8:[preload("res://studies/graybox/knife.gd"),Vector2(1360,-590)],
	KEY_9:[preload("res://studies/graybox/gallery.gd"),Vector2(-445,-1370)],
	KEY_0:[preload("res://studies/graybox/weave.gd"),Vector2(-1580,-1050)],
	KEY_QUOTELEFT:[RuinWeave,RuinWeave.CENTER],
	KEY_SEMICOLON:[RuinWeave,RuinWeave.OFFSET_CENTER],
}

var _previous_args: Variant
var requests := {}
var active_site: Node3D
var _ruins: Buttresses
var _shortcuts := {}
var _ribbon_opacity := 1.0
var _window_run := false
var people: Array[Person] = []
var perches: Dictionary[Person, Perch] = {}
var audience := preload("res://scripts/endless/park_audience.gd").new()
var portrait := preload("res://studies/graybox/portrait.gd").new()
var visit := preload("res://scripts/endless/park_visit.gd").new()

func _enter_tree() -> void:
	_previous_args = Args.override
	Args.set_override(PackedStringArray(["--no-title","--world=res://studies/graybox/profile.gd",
		"--no-ship","--bridge=0","--shops=0","--balloons=0","--no-trees","--wind-forest=0","--weather=fair",
		"--cloud-cover=0.45","--loops","--pilot=fresh","--hud-hints=off"])+Args.own_args())

func _exit_tree() -> void:
	super._exit_tree()
	Args.set_override(_previous_args)

func _ready() -> void:
	await super._ready()
	get_window().title = world.title
	for wall in smash.walls.SITES: smash.walls.sites.erase(wall.name)
	add_child(portrait)
	if eddies != null: _ribbon_opacity = eddies.ribbons.opacity_scale
	for key in STATIONS:
		var site: Node3D = STATIONS[key][0].new()
		if site is Buttresses: _ruins = site
		_shortcuts[key] = site
		add_child(site)
		var center: Vector2 = STATIONS[key][1]
		site.setup(self,Vector3(center.x,Field.SEA_Y,center.y))
		requests[site].center = center
	GroundNative.bump_loose()
	active_site = requests.keys()[0]
	if not _has_arg("--at="): _approach(active_site)

func request(site: Node3D, title: String, glyph: String, start: Vector3, total: int) -> void:
	requests[site] = {"title":title,"glyph":glyph,"start":start,"total":total,"done":0,"people":[]}

func person(site: Node3D, label: String, at: Vector3) -> Person:
	var who := Person.new()
	site.add_child(who)
	who.visitor.shell_color = [Color("eb5329"),Color("eaa521"),Color("3293a0")][requests[site].people.size()%3]
	who.visitor.trim_color = who.visitor.shell_color.darkened(0.32)
	who.setup_person(label,at,[])
	requests[site].people.append(who)
	people.append(who)
	return who

func seated_person(site: Node3D, label: String, at: Vector3, rise_at := Person.GREET_RANGE) -> Person:
	var who := person(site,label,at)
	var perch := Perch.new()
	perch.rise_at = rise_at
	perch.setup(who)
	perches[who] = perch
	return who

# The camera follows the spectator up from the ledge as they stand.
func _pose_seated(who: Person, perch: Perch, dt: float, distance: float) -> void:
	if perch.approach >= 1.82: return
	if who.reacting() or who.cheer >= 0.0:
		perch.approach = 1.82
	elif (who.greeting and distance < perch.rise_at) or perch.approach > 0.0:
		perch.approach += dt
	if perch.approach >= 1.82:
		perch.mesh.material_override = who.legs
	else:
		perch.mesh.material_override = perch.seated
		perch.clock += dt
		perch._seated_pose(who,perch.approach)
		if portrait.subject == who:
			portrait.view.seat_weight = 1.0-smoothstep(1.04,1.61,perch.approach)

## The plane samples BoxSolid, and the near-miss probes raycast the same shape.
func block(site: Node3D, center: Vector3, size: Vector3, tint: Color, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = arches.LAYER
	body.collision_mask = 0
	body.position = center
	body.rotation.y = yaw
	site.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.94
	# The world lights its own stone in a shader. Give greybox faces a
	# little reflected sky light too, especially down inside the slots.
	mat.emission_enabled = true
	mat.emission = tint*Color("bdd9ff")
	mat.emission_energy_multiplier = 0.35
	mesh.material = mat
	var view := MeshInstance3D.new()
	view.mesh = mesh
	body.add_child(view)
	arches.loose.append({"name":"graybox/%d"%arches.loose.size(),"kind":"way","node":body,
		"pos":center,"cos":cos(yaw),"sin":sin(yaw),"solid":Boxes.build([AABB(-size*0.5,size)]),
		"reach":size.length()*0.5+Boxes.grow_most()+10.0,"spec":{},"no_break":true})

func reward(site: Node3D, done: int, style: String, level: int, witness: Person = null) -> void:
	var info: Dictionary = requests[site]
	var first: bool = info.done < info.total and done == info.total
	info.done = done
	portrait.reward(info,style,level,witness)
	var lead: Person = portrait.subject if portrait.subject in info.people else info.people[0]
	for who: Person in info.people:
		if level == 3 or (first and who == lead):
			who.celebrate(first and who == lead)
		elif level == 2: who.wave_back()
		else: who.raise_arm()

func _approach(site: Node3D, through_window := false) -> void:
	active_site = site
	_window_run = through_window
	_fly_look = Vector2.ZERO
	_roll_asked = 0.0
	_fade_left = 0.0
	if through_window: _launch(_ruins.window_start,-PI/2)
	else: _launch(requests[site].start,0.0)

func _launch(at: Vector3, heading: float, parked := false) -> void:
	super._launch(at,heading,parked)
	if requests.is_empty(): return
	portrait.reset_flight()
	audience.reset(people)
	for who in people: who.calm()
	for perch: Perch in perches.values(): perch.approach = 0.0
	for site in requests: site.relaunch()

func _unhandled_input(event: InputEvent) -> void:
	if walk_ready and overlay == null and not photo.active and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in _shortcuts:
			_approach(_shortcuts[event.keycode])
		elif event.keycode == KEY_5:
			_approach(_ruins,true)
		elif event.keycode == KEY_R:
			active_site.reset()
			requests[active_site].done = 0
			_approach(active_site,_window_run)
		else:
			super._unhandled_input(event)
			return
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func tick(dt: float) -> void:
	super.tick(dt)
	var p: Vector3 = plane.position
	var here := Vector2(p.x,p.z)
	# Shelter precision approaches from the ribbons' upward kick.
	if eddies != null:
		var distance := INF
		for key in [KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_QUOTELEFT,KEY_SEMICOLON]:
			distance = minf(distance,here.distance_to(STATIONS[key][1]))
		eddies.ribbons.opacity_scale = _ribbon_opacity*smoothstep(260.0,340.0,distance)
	var move: Dictionary = _events.get("near",{})
	var flying: bool = hand_landing.flying()
	if flying: audience.step(dt,plane,move,people)
	else: audience.reset(people)
	portrait.view.seat_weight = 0.0
	for who in people:
		var d := who.home.distance_to(p)
		# Take the seat again between visits, once the camera has left.
		if who in perches and d > 255.0 and portrait.subject != who and not who.busy():
			perches[who].approach = 0.0
		if d > 620.0 and not who.busy():
			who.hide()
			who.fresh = true
			continue
		who.show()
		who.greeting = flying and d < Person.GREET_RANGE
		if flying or who.spring > 0.0: who.check_contact(dt,self)
		else: who.fresh = true
		# Keep the camera packed while both hands support the climb up.
		if who.camera != null and who in perches and perches[who].approach < 1.65:
			who.camera.reset()
		who.pose(dt,camera.global_position,p,plane.rolling)
		if who in perches: _pose_seated(who,perches[who],dt,d)
		if who.cheer > 4.95 and d < 400.0: sound.hear_applause()
	for site in requests:
		if here.distance_to(requests[site].center)+35.0 < here.distance_to(requests[active_site].center):
			active_site = site
			_window_run = false
		site.step(self,dt,move)
	portrait.step(dt,self,people,visit)
