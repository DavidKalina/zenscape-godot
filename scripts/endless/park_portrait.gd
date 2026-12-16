extends Node
## The little round camera window for the park's people (park_people.gd), the
## bridge study's: them waving as the plane comes in, the plane going by from
## beside them a moment late, then their arm up, cheer or goodbye, live.
## One person at a time; a shot in progress finishes before the next.
const SignalView = preload("res://scripts/endless/spectator_view.gd")
const Flyby = preload("res://scripts/endless/park_flyby.gd")
const Person = preload("res://scripts/endless/park_person.gd")

## The hello starts when the plane comes within this, and can again past AGAIN.
const HELLO := 254.0
const AGAIN := 340.0
const HELLO_TIME := 2.9
## A pass this close, at its nearest, is shown from beside them.
const PASS := 55.0

var view := SignalView.new()
var flyby := Flyby.new()
var subject: Person = null
var _age := 100.0
var _hello := 100.0
var _greeted := {}
var _inbound := false
var _was_busy := false
var _was_cheering := false
var _last_film: Texture2D = null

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
	_last_film = null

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
	# Who it's on: whoever is doing something, else the nearest in reach.
	var want: Person = null
	var best := AGAIN
	for who in people:
		var d := p.distance_to(who.home)
		if d > AGAIN: _greeted.erase(who)
		if who.visible and who.busy() and d < 900.0: d = minf(d,AGAIN)*0.01
		if d < best:
			best = d
			want = who
	if want != subject and (not view.visible or subject == null):
		flyby.clear()
		_last_film = null
		subject = want
		flyby.avoid = want.avoid if want != null else Vector3.INF
		_hello = 100.0
		_age = 100.0
		_inbound = false
		_was_busy = false
		_was_cheering = false
	if subject == null: return
	var who := subject
	var leaving := want != who
	var offset := p-who.home
	var distance := offset.length()
	var inbound := offset.dot(v) < 0.0
	_age += dt
	_hello += dt
	if not leaving and flying and inbound and distance < HELLO and not _greeted.has(who):
		_greeted[who] = true
		_hello = 0.0
		_age = 0.0
		# Who asks for nothing still says hello.
		if who.ask.is_empty(): who.wave_back()
	var cheering := who.cheer >= 0.0
	var busy := who.busy()
	if busy and not _was_busy: _age = 0.0
	if cheering and not _was_cheering:
		flyby.request(true,who.position)
	elif _inbound and not inbound and flying and distance < PASS and not cheering and v.length() > 10.0:
		flyby.request(false,who.position)
	_inbound = inbound
	_was_busy = busy
	_was_cheering = cheering
	var film: Texture2D = flyby.step(dt,p,v,who.home,game.field.height) if flying else null
	if not flying: flyby.clear()
	var live := not leaving and (busy or _hello < HELLO_TIME)
	var t := who.cheer if cheering else 0.0
	if film != null and not (flyby.fading and live):
		_last_film = film
		view.follow(dt,who.position,who.face,t,not flyby.fading,0.0,true,who.visitor.head,_age,false,film)
		return
	# The wide film keeps its shape while it fades out.
	if view.visible and view.wide and not live and _last_film != null:
		view.follow(dt,who.position,who.face,t,false,0.0,true,who.visitor.head,_age,false,_last_film)
		return
	_last_film = null
	view.follow(dt,who.position,who.face,t,live,0.0,false,who.visitor.head,_age,false)
