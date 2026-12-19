extends Node
## The window opens for anyone the plane is about to pass: their wave, the
## flyby from beside them, then their goodbye. Timed by how soon the plane
## gets there, so a Boost pass plays like a slow one. Flying off and turning
## back arms the next pass; the request itself shows once a visit.
const SignalView = preload("res://scripts/endless/spectator_view.gd")
const Flyby = preload("res://scripts/endless/park_flyby.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Visit = preload("res://scripts/endless/park_visit.gd")
const Cue = preload("res://scripts/endless/park_people_cue.gd")
const Hud = preload("res://scripts/endless/ui/flight_hud.gd")
## Past this the window drops whatever it is showing (nobody is posed there).
const EXIT := 600.0
## Past this the next meeting is a new visit, with the request shown again.
const REARM := 205.0
## A pass is a course within MISS m of them. It opens the window MEET_LEAD s
## ahead (never farther than MEET_FAR m) and starts the film FILM_LEAD s ahead.
const MISS := 60.0
const MEET_LEAD := 4.5
const MEET_FAR := 300.0
const FILM_LEAD := 1.9
## The wave stays up this long before the film, unless the plane is nearly there.
const MIN_WAVE := 1.4
const LATE_LEAD := 1.2
## Return to the live face after the departing wing.
const GOODBYE := 2.2
const PICKUP: Array[String] = ["land","camera"]

signal shutter(who: Person)
var souvenirs := false
var pace_portrait := false
var _until_portrait := 0.0
var meet_lead := MEET_LEAD
var view := SignalView.new()
var flyby := Flyby.new()
var cue := Cue.new()
var hearts := preload("res://scripts/endless/park_hearts.gd").new()
var subject: Person
var _visited := {}
## Those already met whom the plane has since flown away from.
var _left := {}
var _age := 0.0
var _hold := 0.0
var _reacting := false
var _pickup := false
var _visiting := false

func _ready() -> void:
	add_child(flyby)
	add_child(view)
	view.setup()
	view.portrait_fov = 29.0 if souvenirs else 40.0
	view.add_child(cue)
	view.add_child(hearts)
	view.lens.far = 900.0
	view.eye_height = 2.75
	view.lens.near = 3.6

func clear() -> void:
	_visiting = false
	flyby.clear()
	view.dismiss()
	hearts.step(0.0,view,0)
	if subject != null: subject.audible = false
	cue.hide()
	subject = null

func reset_flight() -> void:
	clear()
	_visited.clear()
	_left.clear()

func _reach(who: Person) -> float:
	if not souvenirs: return MISS
	return 135.0 if who == flyby.bridge_keeper else 90.0

## Seconds until the plane passes `who` on its course now, or -1 when it
## isn't coming their way.
func _lead(game: Node3D, who: Person) -> float:
	var v: Vector3 = game.plane.velocity
	if not game.hand_landing.flying() or v.length_squared() < 100.0: return -1.0
	var offset: Vector3 = game.plane.position-who.home
	var lead := -offset.dot(v)/v.length_squared()
	return lead if lead > 0.0 and (offset+v*lead).length() < _reach(who) else -1.0

func _meet(game: Node3D, people: Array[Person], p: Vector3) -> void:
	var flying: bool = game.hand_landing.flying()
	var best := INF
	for who in people:
		var d := p.distance_to(who.home)
		if d > REARM:
			_visited.erase(who)
			_left.erase(who)
		if not who.visible or d > best or d > MEET_FAR: continue
		if not flying and not who.photo: continue
		var lead := _lead(game,who)
		var met := _visited.has(who)
		if met and lead < 0.0: _left[who] = true
		var coming := lead >= 0.0 and (d < Person.GREET_RANGE or lead < meet_lead) and (not met or _left.has(who))
		# Otherwise open for a stronger reaction than the last one shown, or
		# once a visit for a request or a photo to collect close by.
		var news := who.cheer >= 0.0 or (d < Person.GREET_RANGE and who.excitement > 0)
		if met: news = news and (4 if who.cheer >= 0.0 else who.excitement) > _visited[who]
		elif d < Person.GREET_RANGE:
			news = news or who.photo or (not who.ask.is_empty() and who.done == 0)
		if not coming and (souvenirs or not news): continue
		if not in_sight(game,who.home+Vector3.UP*1.65,p): continue
		best = d
		subject = who
	if subject == null: return
	var again := _visited.has(subject)
	_visited[subject] = 0
	_left.erase(subject)
	if flying: subject.wave_back()
	subject.audible = true
	flyby.avoid = subject.avoid
	_age = 0.0
	_hold = Cue.DURATION+0.24
	_reacting = false
	_pickup = subject.photo and subject.cheer < 0.0
	var words: Array[String] = []
	if souvenirs or not again:
		if _pickup: words = PICKUP
		elif subject.done == 0: words = subject.ask
	cue.gap = subject.skim_gap
	cue.speak(words)

# A nearby person behind an island is still hidden. Check the terrain on
# entry only, leaving the photographer's own stricter sight test intact.
func in_sight(game: Node3D, eye: Vector3, p: Vector3) -> bool:
	for i in range(1,9):
		var q := eye.lerp(p,float(i)/9.0)
		if game.field.height(q.x,q.z) > q.y+0.4: return false
	return true

# Only the inset's 3D texture needs a new render. Keep the lens, cue, flash
# and fade on the flight clock, and leave the flyby recording untouched.
func _portrait_mode(dt: float, recording: bool) -> SubViewport.UpdateMode:
	if not pace_portrait:
		# The original lead-in alternates the portrait with the recorder.
		if recording and dt <= 1.0/40.0 and view.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			return SubViewport.UPDATE_DISABLED
		return SubViewport.UPDATE_ALWAYS
	const INTERVAL := 1.0/Flyby.RATE
	if not view.visible or view.wide:
		# Opening, or cutting back from a film. Never show an old subject.
		_until_portrait = INTERVAL
		return SubViewport.UPDATE_ONCE
	_until_portrait -= dt
	if _until_portrait > 0.00001: return SubViewport.UPDATE_DISABLED
	# Defer a due portrait by at most one tick to avoid two world draws.
	if recording and dt <= 1.0/40.0 and _until_portrait > -dt+0.00001:
		return SubViewport.UPDATE_DISABLED
	# Carry fractional time across frames without catching up after a hitch.
	_until_portrait = maxf(_until_portrait+INTERVAL,INTERVAL*0.5)
	return SubViewport.UPDATE_ONCE

func step(dt: float, game: Node3D, people: Array[Person], visit: Visit) -> void:
	if view.get_parent() == self and game.get("pause_menu") != null:
		var menu: Control = game.pause_menu
		view.reparent(menu.get_parent(),false)
		view.get_parent().move_child(view,menu.get_index())
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if game.get("overlay") != null or game.get("stage") != null or game.binoculars_active():
		clear()
		return
	if not souvenirs and (visit.showing() or _visiting):
		if not _visiting:
			clear()
			_visiting = true
			subject = visit.person
			_age = 0.0
		if subject != visit.person:
			clear()
			return
		_age += dt
		view.compose_pass(dt,true,0)
		view.follow(dt,subject.position,subject.facing,0.0,visit.showing(),0.0,true,subject.visitor.head,_age,false)
		visit.frame(view.lens)
		# Project their greeting and double take through the visit lens.
		var head := view.lens.unproject_position(subject.visitor.head.global_position)
		var point := view.circle.position+head*(view.circle.size.y/view.view.size.y)
		var accent := visit.surprise_age()
		view.joy.shout(point,view.circle.size.y*0.085,accent if accent>=0.0 else _age-0.36)
		if not view.visible: clear()
		return
	var p: Vector3 = game.plane.position
	if subject == null:
		_meet(game,people,p)
		if subject == null: return
	var who := subject
	var offset := p-who.home
	var distance := offset.length()
	# A fast departure can reach the next group before the goodbye ends.
	if souvenirs and not flyby.placed and distance > REARM and offset.dot(game.plane.velocity) > 0.0:
		clear()
		return
	if distance > EXIT or not who.visible:
		clear()
		return
	_age += dt
	if who.excitement > _visited[who]:
		_visited[who] = who.excitement
		_hold = maxf(_hold,_age+2.1)
	if who.ovation > 5.4: game.sound.hear_applause()
	if who.cheer >= 0.0 and not _reacting:
		_visited[who] = 4
		_reacting = true
		cue.hide()
	# Ground photographers keep the print. Mime the pickup once, then
	# let the pilot circle around without an arrow pinned to the screen.
	if who.photo and not _pickup and (not _reacting or who.cheer >= 6.25):
		_pickup = true
		cue.speak(PICKUP)
		_hold = maxf(_hold,_age+Cue.DURATION)
	if _pickup and not who.photo:
		cue.hide()
		_hold = minf(_hold,_age+0.55)
	# Stay for the whole cheer, down to the last clap.
	if who.cheer >= 0.0 or who.ovation >= 0.0: _hold = maxf(_hold,_age+0.4)
	var film: Texture2D
	var previous_slot := flyby.cursor
	if not _reacting or flyby.placed:
		var lead := _lead(game,who)
		if lead >= 0.0 and lead < 3.5 and (_age > who.wave_length or lead < FILM_LEAD) and not who.reacting():
			who.ready_camera().aim()
		if lead >= 0.0 and lead < meet_lead: _hold = maxf(_hold,_age+0.4)
		var approach := lead >= 0.0 and lead < FILM_LEAD and (souvenirs or who.ovation < 0.0) and (_age >= MIN_WAVE or lead < LATE_LEAD)
		var ahead := flyby.event < 0.0
		var contact := flyby.contact
		var rolling := flyby.placed
		film = flyby.step(dt,p,game.plane.velocity,who,game.eye_floor,approach)
		# Even a pass without a scored stunt gets a souvenir gesture.
		if flyby.placed and ahead and flyby.event >= 0.0:
			if souvenirs and distance < _reach(who)+3.0:
				who.ready_camera().snap()
				view.flash()
				shutter.emit(who)
			elif not who.reacting() and distance < MISS:
				who.ready_camera().snap()
			else:
				who.wave_back()
		if rolling and not flyby.placed and not contact and not _reacting:
			_hold = maxf(_hold,_age+GOODBYE)
			who.wave_back()
		# Met at the last moment: let the first delayed frame open the window.
		if not souvenirs and film == null and flyby.placed and not view.visible: return
	var active := _age < _hold or flyby.placed
	# A catch ends on the person. Fade on its last frame.
	if film == null and not active and view.wide and view.visible: film = view.circle.texture
	var speaking := who.photo if _pickup else not _reacting
	if speaking and Hud.hints_on():
		# A late Nahanni approach may already be recording when we meet.
		# Give the request a beat on screen before cutting to the film.
		if souvenirs and _age < 1.1: film = null
		cue.step(dt,flyby.placed and (not souvenirs or _age >= 0.8))
	else:
		cue.hide()
	view.compose_pass(dt,flyby.placed or film != null,cue.words.size() if cue.visible else 0)
	var recording := flyby.requested_this_frame() if pace_portrait else flyby.cursor != previous_slot
	var mode := SubViewport.UPDATE_DISABLED if film else _portrait_mode(dt,recording)
	view.follow(dt,who.position,who.facing,maxf(0.0,who.cheer),active,0.0,film!=null,who.visitor.head,_age,false,film,false,mode)
	if not view.visible:
		clear()
		return
	if cue.visible: cue.layout(view.circle)
	var gold := who.cheer >= 4.93 and who.cheer < 6.43 and film == null and not cue.visible
	var level := 0 if _pickup or cue.visible else who.excitement
	hearts.step(dt,view,1 if gold else level,gold)
