extends Node
## The little round camera window for the park's people (park_people.gd), the
## bridge study's: them waving as the plane comes in, the plane going by from
## beside them a moment late, then their arm up, cheer or goodbye, live.
## One person at a time; a shot in progress finishes before the next.
const SignalView = preload("res://scripts/endless/spectator_view.gd")
const Flyby = preload("res://scripts/endless/park_flyby.gd")
const Person = preload("res://scripts/endless/park_person.gd")

## Stay in view through a turn at the edge of the circle.
const ENTER := 300.0
const EXIT := 355.0
const MIN_PORTRAIT := 2.0
const APPROACH := 185.0

var view := SignalView.new()
var flyby := Flyby.new()
var subject: Person
var _age := 0.0
var _near := false
var _was_busy := false
var _portrait_time := 0.0

func _ready() -> void:
	add_child(flyby)
	add_child(view)
	view.setup()
	# The land behind them, not just the deck round them.
	view.lens.far = 900.0
	# Over the tall grass, and past the blades right at the lens.
	view.eye_height = 2.75
	view.lens.near = 3.6

func clear() -> void:
	flyby.clear()
	view.dismiss()
	subject = null
	_near = false
	_was_busy = false
	_portrait_time = 0.0

func step(dt: float, game: Node3D, people: Array[Person]) -> void:
	# On the HUD's layer, over the landing card and under the menus.
	if view.get_parent() == self and game.get("pause_menu") != null:
		var menu: Control = game.pause_menu
		view.reparent(menu.get_parent(),false)
		view.get_parent().move_child(view,menu.get_index())
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if game.get("overlay") != null or game.get("stage") != null or game.binoculars_active():
		clear()
		return
	var p: Vector3 = game.plane.position
	var v: Vector3 = game.plane.velocity
	var flying: bool = game.hand_landing.flying()
	if subject == null:
		var best := INF
		for person in people:
			var d := p.distance_to(person.home)
			if person.visible and d < best and ((flying and d <= ENTER) or (person.busy() and d < 900.0)):
				subject = person
				best = d
		if subject == null: return
		flyby.avoid = subject.avoid
		_age = 0.0
	var who := subject
	var offset := p-who.home
	var distance := offset.length()
	var nearby := (flying or (_near and v.length()>10.0)) and distance <= (EXIT if _near else ENTER)
	if nearby and not _near and who.ask.is_empty(): who.wave_back()
	_near = nearby
	_age += dt
	if who.busy() and not _was_busy: _age = 0.0
	_was_busy = who.busy()
	var incoming := flying and _near and offset.dot(v)<0.0 and v.length()>10.0
	var approach: bool = incoming and (distance<APPROACH or game.plane.rolling)
	# Skip a token greeting if the view opens already on final approach.
	if view.visible and not view.wide and _portrait_time < MIN_PORTRAIT:
		approach = false
	var film := flyby.step(dt,p,v,who,game.field.height,approach)
	# If we started close, let the first delayed frame open the window.
	if film == null and flyby.placed and not view.visible: return
	if film != null:
		_portrait_time = 0.0
	elif not flyby.placed:
		_portrait_time += dt
	# Keep a wide exit wide through the fade. Never insert a short
	# portrait between the end of the take and leaving the area.
	var active := _near or who.busy() or flyby.placed
	if film == null and not active and view.wide and view.visible:
		film = view.circle.texture
	elif film == null and _portrait_time < MIN_PORTRAIT:
		active = true
	var t := maxf(0.0,who.cheer)
	view.follow(dt,who.position,who.facing,t,active,0.0,film!=null,who.visitor.head,_age,false,film)
	if not view.visible: clear()
