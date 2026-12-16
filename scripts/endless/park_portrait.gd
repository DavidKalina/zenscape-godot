extends Node
## A single encounter on entry, with a short return for a local reaction.
## Crossing back out of the neighbourhood arms the next visit.
const SignalView = preload("res://scripts/endless/spectator_view.gd")
const Flyby = preload("res://scripts/endless/park_flyby.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Cue = preload("res://scripts/endless/park_people_cue.gd")
const Hud = preload("res://scripts/endless/ui/flight_hud.gd")
const EXIT := 185.0
const REARM := 205.0
const PICKUP: Array[String] = ["land","camera"]

var view := SignalView.new()
var flyby := Flyby.new()
var cue := Cue.new()
var hearts := preload("res://scripts/endless/park_hearts.gd").new()
var subject: Person
var _visited := {}
var _age := 0.0
var _hold := 0.0
var _reacting := false
var _pickup := false

func _ready() -> void:
	add_child(flyby)
	add_child(view)
	view.setup()
	view.add_child(cue)
	view.add_child(hearts)
	view.lens.far = 900.0
	view.eye_height = 2.75
	view.lens.near = 3.6

func clear() -> void:
	flyby.clear()
	view.dismiss()
	hearts.step(0.0,view.circle,0)
	if subject != null: subject.audible = false
	cue.hide()
	subject = null

func reset_flight() -> void:
	clear()
	_visited.clear()

func _meet(game: Node3D, people: Array[Person], p: Vector3) -> void:
	var flying: bool = game.hand_landing.flying()
	var best := Person.GREET_RANGE
	for who in people:
		var d := p.distance_to(who.home)
		if d > REARM:
			_visited.erase(who)
			continue
		if not who.visible or d > best: continue
		# Reopen only for a stronger reaction or an actual completion.
		# Keep the request to a single showing per approach.
		if _visited.has(who) and (4 if who.cheer >= 0.0 else who.excitement) <= _visited[who]: continue
		if not flying and not who.photo: continue
		if not who.photo and who.cheer < 0.0 and who.excitement == 0:
			if who.ask.is_empty() or who.done > 0: continue
		if not _in_sight(game,who.home+Vector3.UP*1.65,p): continue
		best = d
		subject = who
	if subject == null: return
	var again := _visited.has(subject)
	_visited[subject] = 0
	subject.audible = true
	flyby.avoid = subject.avoid
	_age = 0.0
	_hold = Cue.DURATION+0.24
	_reacting = false
	_pickup = subject.photo and subject.cheer < 0.0
	var words: Array[String] = []
	if _pickup: words = PICKUP
	elif not again: words = subject.ask
	cue.speak(words)

# A nearby person behind an island is still hidden. Check the terrain on
# entry only, leaving the photographer's own stricter sight test intact.
func _in_sight(game: Node3D, eye: Vector3, p: Vector3) -> bool:
	for i in range(1,9):
		var q := eye.lerp(p,float(i)/9.0)
		if game.field.height(q.x,q.z) > q.y+0.4: return false
	return true

func step(dt: float, game: Node3D, people: Array[Person]) -> void:
	if view.get_parent() == self and game.get("pause_menu") != null:
		var menu: Control = game.pause_menu
		view.reparent(menu.get_parent(),false)
		view.get_parent().move_child(view,menu.get_index())
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if game.get("overlay") != null or game.get("stage") != null or game.binoculars_active():
		clear()
		return
	var p: Vector3 = game.plane.position
	if subject == null:
		_meet(game,people,p)
		if subject == null: return
	var who := subject
	var offset := p-who.home
	var distance := offset.length()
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
		_hold = _age+2.45
		flyby.clear()
		cue.hide()
	# Ground photographers keep the print. Mime the pickup once, then
	# let the pilot circle around without an arrow pinned to the screen.
	if who.photo and not _pickup and (not _reacting or who.cheer >= 5.65):
		_pickup = true
		cue.speak(PICKUP)
		_hold = _age+Cue.DURATION
	if _pickup and not who.photo:
		cue.hide()
		_hold = minf(_hold,_age+0.55)
	var film: Texture2D
	if not _reacting and not _pickup and who.ovation < 0.0:
		var v: Vector3 = game.plane.velocity
		var approach := _age >= Cue.DURATION and _age < _hold and distance < 70.0 and offset.dot(v) < 0.0
		if approach and not flyby.placed: _hold = _age+1.85
		film = flyby.step(dt,p,v,who,game.field.height,approach)
	var active := _age < _hold and distance < EXIT-22.0
	view.follow(dt,who.position,who.facing,maxf(0.0,who.cheer),active,0.0,film!=null,who.visitor.head,_age,false,film)
	if not view.visible:
		clear()
		return
	hearts.step(dt,view.circle,0 if _pickup or film != null else who.excitement)
	var speaking := who.photo if _pickup else not _reacting
	if speaking and Hud.hints_on():
		cue.step(dt,view.circle)
	else:
		cue.hide()
