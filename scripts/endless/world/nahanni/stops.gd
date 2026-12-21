extends Node3D
## Seed 1's river crossing, falls camp and photographers.
const Hair = preload("res://scripts/endless/bridge_visitor.gd").Hair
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
const Challenges = preload("res://scripts/endless/world/nahanni/challenges.gd")
## A challenge's first finish: its Challenges id.
signal finished(id: String)
const West = preload("res://scripts/endless/world/nahanni/west_play.gd")
const East = preload("res://scripts/endless/world/nahanni/east_play.gd")
const South = preload("res://scripts/endless/world/nahanni/south_play.gd")
const TreeRun = preload("res://scripts/endless/world/nahanni/tree_run.gd")
## A finished stop's people hail the plane once a visit, from HAIL m.
const HAIL := 230.0
var _hailed: Dictionary[Person,bool] = {}
var _lines: Dictionary[String,Node3D] = {}
var _completed := ""
var _since_finish := INF
var window: Portrait
const Callout = preload("res://scripts/endless/world/nahanni/spectator_call.gd")
const Print = preload("res://scripts/endless/photo_handover.gd")
var _call: Callout
var _print: Print
var _skim := preload("res://scripts/endless/skim_pass.gd").new()
const CampLife = preload("res://scripts/endless/world/nahanni/camp_life.gd")
var _camp_life: CampLife
var _guests := preload("res://scripts/endless/world/nahanni/camp_guests.gd").new()
const Evening = preload("res://scripts/endless/world/nahanni/camp_evening.gd")
var _evening: Evening
var _gestures := preload("res://scripts/endless/world/nahanni/visitor_reactions.gd").new()
const Cathedral = preload("res://scripts/endless/world/nahanni/cathedral_lens.gd")
var _cathedral: Cathedral
var _highlight := preload("res://scripts/endless/world/nahanni/pass_highlight.gd").new()
var _watching: Person
var _won := false
var _shot: FlybyPrint
var _wait := -1.0
var _ground: Array[Person] = []
var _perches: Dictionary[Person,Perch] = {}
var _casters: Dictionary[Person,Array] = {}
var _shadow_off: Dictionary[Person,bool] = {}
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
	_lines["drift"] = South.new()
	_lines["avenue"] = TreeRun.new(TreeRun.AVENUE)
	_lines["weave"] = TreeRun.new(TreeRun.WEAVE)
	if "--east-rock=0" not in preload("res://scripts/launch_args.gd").user_args():
		_lines["wings"] = East.new()
	for site: Dictionary in game.placed.sites:
		if site.handle == West.HANDLE: _lines["crooked"] = West.new()
	for line in _lines.values():
		add_child(line)
		line.setup(game)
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
		if s.handle == "nahanni/gorge_bridge4":
			var fan := preload("res://scripts/endless/world/nahanni/gorge_fan.gd").new()
			add_child(fan)
			var daredevil := Person.new()
			add_child(daredevil)
			fan.setup(game,daredevil)
			people.append(daredevil)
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
			"nahanni/ridge_cathedral": request = "low_arch"
			"nahanni/fin_falls": request = "near"
			"nahanni/lake_falls": request = "water"
		for row: Array in s.params.get("perches",[]):
			var who := _person(row[0],frame*Vector3(row[1],row[4],row[2]),Color(row[3]),request)
			var perch := Perch.new()
			perch.rise_at = row[5]
			perch.setup(who)
			_perches[who] = perch
		var first := people.size()
		for row: Array in s.params.visitors:
			var at := frame*Vector3(row[1],0,row[2])
			_walker(row[0],Vector2(at.x,at.z),Color(row[3]),request)
		if request == "low_arch":
			_cathedral = Cathedral.new()
			add_child(_cathedral)
			_cathedral.setup(game,people.slice(first))
	flags.commit()
	var campers := people.size()
	_walker("the camper",CAMP+Vector2(3,4),Color("ffc737"))
	_walker("the hiker",CAMP+Vector2(5,6),Color("249ca9"))
	_walker("the trail runner",CAMP+Vector2(17,3),Color("dc4938"))
	_camp_life = CampLife.new()
	add_child(_camp_life)
	_camp_life.setup(game,people.slice(campers))
	# The bridge poses the keeper and passes their reaction to the crowd.
	if span.has("keeper"):
		span.keeper.ask.assign(["bridge"])
		people.append(span.keeper)
		window.flyby.bridge_keeper = span.keeper
	_person("the seed collector",_lines.drift.spot,Color("d15247"),"drift").skim_gap = South.HEIGHT
	# A pair watches each tree run from the end of it.
	var avenue := Vector2(_lines.avenue.spot.x,_lines.avenue.spot.z)
	_walker("the painter",avenue,Color("f3ad31"),"avenue")
	_walker("the botanist",avenue+Vector2(3,2.5),Color("dd504f"),"avenue")
	var weave := Vector2(_lines.weave.spot.x,_lines.weave.spot.z)
	_walker("the ferryman",weave,Color("eebd37"),"weave")
	_walker("the fisher",weave+Vector2(3,-2),Color("379aba"),"weave")
	if _lines.has("wings"):
		_person("the kayaker",_lines.wings.spot,Color("20868b"),"wings")
	if _lines.has("crooked"):
		_person("the acrobat",_lines.crooked.spot,Color("6557b9"),"crooked")
	preload("res://scripts/endless/world/nahanni/visitor_outfits.gd").dress(people)
	_gestures.setup(people)
	refresh()
	_guests.setup(self,people.slice(campers,campers+3))
	_evening = Evening.new()
	add_child(_evening)
	_evening.setup(self,_guests)
	for who in people:
		var meshes: Array[MeshInstance3D] = []
		for mesh: MeshInstance3D in who.visitor.find_children("*","MeshInstance3D",true,false):
			if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				meshes.append(mesh)
		_casters[who] = meshes

## Everyone's `done` from the pilot's book. A finished stop stops asking.
func refresh() -> void:
	for who in people:
		var id := Challenges.of(who.label)
		if id != "" and Challenges.done(game.book,id): who.done = maxi(1,who.ask.size())

func _finish_challenge(who: Person) -> void:
	var id := Challenges.of(who.label)
	if id == "" or not Challenges.finish(game.book,id): return
	refresh()
	var item: Dictionary = Challenges.ITEMS[Challenges.index(id)]
	if game.flight_hud != null:
		game.flight_hud.say("%s   ·   %d of %d" % [item.where,Challenges.finished(game.book).size(),Challenges.ITEMS.size()])
	finished.emit(id)

func _person(label: String, at: Vector3, coat: Color, request: String) -> Person:
	var who := Person.new()
	add_child(who)
	who.visitor.shell_color = coat
	who.visitor.trim_color = coat.darkened(0.38)
	# Keep faces recognisable between visits, including when a hat flies off.
	match label:
		"the trail guide","the scrambler","the painter","the hiker","the climber","the kayaker":
			who.visitor.skin_color = Color("c67c50")
		"the ranger","the rambler","the surveyor","the fisher","the trail runner","the acrobat":
			who.visitor.skin_color = Color("784334")
		"the gatekeeper","the birder","the naturalist","the ferryman","the camper","the seed collector":
			who.visitor.skin_color = Color("de9c73")
	match label:
		"the ranger","the gatekeeper","the ferryman","the botanist","the seed collector":
			who.visitor.hair_color = Color("b1a695")
		"the scrambler","the hiker","the painter","the guide","the kayaker":
			who.visitor.hair_color = Color("87402a")
		"the backpacker","the climber","the lookout":
			who.visitor.hair_color = Color("bf894e")
	match label:
		"the gatekeeper","the lookout","the painter": who.visitor.hairstyle = Hair.MOUSTACHE
		"the ferryman","the backpacker","the ranger": who.visitor.hairstyle = Hair.BEARD
		"the guide","the photographer","the naturalist","the acrobat": who.visitor.hairstyle = Hair.BOB
		"the rambler","the birder","the botanist","the seed collector": who.visitor.hairstyle = Hair.BRAIDS
	who.setup_person(label,at,[request])
	if request.is_empty(): who.ask.clear()
	if request == "low_arch": who.skim_gap = Cathedral.HEIGHT
	if request == "water": who.skim_gap = 1.5
	who.hide()
	people.append(who)
	return who

func _walker(label: String, at: Vector2, coat: Color, request := "") -> void:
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
	_reset_lines()
	if window == null: return
	_finish()
	_watching = null
	_call.hide()
	window.reset_flight()
	visit.reset()
	_gestures.reset()
	audience.reset(people)
	_evening.stop()
	for who in people: who.calm()
	for perch in _perches.values(): perch.approach = 0.0

func _reset_lines() -> void:
	_completed = ""
	_since_finish = INF
	for line in _lines.values(): line.reset()

func step(dt: float, events: Dictionary) -> void:
	var p: Vector3 = game.plane.position
	camp.step(p,game.look.celestial.daylight if game.look != null else 1.0,dt)
	var flying: bool = game.hand_landing.flying() and not events.has("crash") and not events.has("lost")
	if events.has("crash") or (_last != Vector3.INF and _last.distance_to(p)>30.0): reset_flight()
	var previous := _last
	_last = p if flying else Vector3.INF
	# A line can start before its photographer comes into view.
	if flying:
		_since_finish += dt
		for key in _lines:
			if _lines[key].step(dt,previous,p,events):
				_completed = key
				_since_finish = 0.0
	elif previous.is_finite():
		_reset_lines()
	if window == null: return
	var move: Dictionary = events.get("near",{})
	var under: bool = flying and previous.is_finite() and game.isle_bridges.passed(CROSSING,previous,p)
	if flying:
		if under and (move.is_empty() or move.kind == "pass"):
			move = {"kind":"thread","band":"near","under":true}
		audience.step(dt,game.plane,move,people)
	elif audience.excitement > 0.0:
		audience.reset(people)
	_guests.step(dt,p)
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
			if d > HAIL+60.0: _hailed.erase(who)
			elif flying and d < HAIL-_guests.shy(who) and who.done > 0 and not _hailed.has(who):
				_hailed[who] = true
				who.wave_back()
			if perch != null: perch.before_pose(who)
			who.pose(dt,game.camera.global_position,_guests.gaze(who,p,flying),game.plane.rolling)
			if perch != null: perch.after_pose(who,window,dt,d)
			if who == visit.person: visit.touch_wing(game.plane_figure)
		elif who.visible:
			who.calm()
			who.hide()
	_camp_life.step(dt,flying)
	_evening.step(dt,flying)
	_gestures.step(dt,game,flying)
	if flying:
		window.step(dt,game,people,visit)
	else:
		if window.subject != null: window.reset_flight()
		window.flyby.source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_update_shadows(p)
	if _watching != window.subject:
		_finish()
		_watching = window.subject
		_won = false
		_skim.reset()
		_highlight.reset()
	if _watching != null:
		var beats := _highlight.count
		_highlight.watch(dt,move,_watching.home)
		if beats == 1 and _highlight.count == 2 and _watching.ask == ["freestyle"]:
			_watching.play_flourish()
		_score(dt,events,move,under,p,previous)
		if _wait >= 0.0:
			_wait -= dt
			if _wait <= 0.0: _finish()
	if not flying and not _evening.handing(): _print.hide()
	var speaker := window.subject
	if speaker == null:
		var best := 320.0 if flying else 55.0
		for who in people:
			if not who.visible or _settled(who) or game.camera.is_position_behind(who.position): continue
			var d := p.distance_to(who.position)
			if d >= best: continue
			if not window.in_sight(game,who.position+Vector3.UP*1.65,p): continue
			speaker = who
			best = d
	if game.overlay != null or game.stage != null or game.binoculars_active(): speaker = null
	if speaker != null and _settled(speaker): speaker = null
	_call.follow(dt,game,speaker)

## Nothing (more) to ask for: no "!" over them.
func _settled(who: Person) -> bool:
	return who.ask.is_empty() or who.done >= who.ask.size()

# Individual visitors are only a few pixels high at the last shadow split.
# Keep their silhouettes and animations intact, including in portrait shots.
func _update_shadows(plane: Vector3) -> void:
	var eye: Vector3 = game.camera.global_position
	# A narrow lens magnifies a distant visitor.
	var zoom := minf(1.0,tan(deg_to_rad(game.camera.fov)*0.5)/tan(deg_to_rad(35.0)))
	for who in _casters:
		if not who.visible: continue
		var distance := minf(eye.distance_to(who.global_position)*zoom,plane.distance_to(who.home))
		if window.subject != null:
			distance = minf(distance,window.subject.global_position.distance_to(who.global_position))
		# Leave a 30 m gap to avoid toggling while circling a stop.
		var off: bool = _shadow_off.get(who,false)
		var hide_shadow := distance >= (310.0 if off else 340.0)
		if off == hide_shadow: continue
		_shadow_off[who] = hide_shadow
		for mesh: MeshInstance3D in _casters[who]:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if hide_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _score(dt: float, events: Dictionary, move: Dictionary, under: bool, p: Vector3, previous: Vector3) -> void:
	if _won or _watching.ask.is_empty(): return
	var home := _watching.home
	var kind: String = move.get("of",move.get("kind",""))
	var at: Vector3 = move.get("at",p)
	match _watching.ask[0]:
		"arch": _won = kind == "thread" and move.get("under",false) and at.distance_to(home) < 85.0
		# Through the middle of the passage is too clear of the rock to be a
		# near miss. It counts all the same.
		"near": _won = _behind_falls(previous,p) or (kind in ["graze","thread","pull-out"] and at.distance_to(home) < 90.0)
		"bridge": _won = under
		"water": _won = _skim.step(game,dt,events,"water",_watching.skim_gap,p.distance_to(home)<90.0)
		"low_arch": _won = previous.is_finite() and _cathedral.crossed(p,previous)
		"freestyle": _won = _highlight.count > 0
		"crooked","wings","drift","avenue","weave": _won = _since_finish < 1.5 and _completed == _watching.ask[0]
	if _won: _finish_challenge(_watching)
	if _won and _wait >= 0.0:
		_watching.celebrate(false)
		# When the opening comes after the photographer, keep the frame
		# from the actual thread instead of the approach to the arch.
		if _watching.ask[0] in ["arch","low_arch"] and _shot != null:
			# The cathedral is photographed from the side. Leave a
			# plane length in front of the jamb before it hides the nose.
			var delay := (6.5 if _watching.ask[0] == "low_arch" else p.distance_to(at))/maxf(game.plane.speed,1.0)
			var frame := window.flyby.delayed(maxf(0.05,delay))
			if frame != null: _capture(frame)

## Through the passage behind Fin Falls, either way. The fin is solid rock
## to its lip on both sides of it.
func _behind_falls(previous: Vector3, p: Vector3) -> bool:
	for s: Dictionary in game.placed.sites:
		if s.handle != "nahanni/fin_falls": continue
		var frame := PlacedSites.xform_of(s,game.field).affine_inverse()
		var a := frame*previous
		var b := frame*p
		if not previous.is_finite() or a.z*b.z > 0.0 or a.z == b.z: return false
		var hit := previous.lerp(p,a.z/(a.z-b.z))
		return absf((frame*hit).x) < 30.0 and hit.y < float(s.params.lip)-6.0
	return false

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
	# From the acrobat's angle the near pillar lines up with the plane
	# after it exits. Keep the crossing framed inside the arch.
	var frame := film.delayed(_since_finish if _won and who.ask == ["crooked"] else 0.10)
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
	var caption := _caption()
	var label := _watching.label.capitalize()
	Album.open().add(shot.image,label,caption,shot.png,Challenges.of(_watching.label) if _won else "")
	_print.show_photo(shot.image,label,caption)

func _caption() -> String:
	if _watching.ask.is_empty(): return _camp_life.caption()
	var request := _watching.ask[0]
	if _won and request != "freestyle": return Challenges.ITEMS[Challenges.index(Challenges.of(_watching.label))].photo
	if _highlight.title != "": return _highlight.caption()
	return "Flyby"
