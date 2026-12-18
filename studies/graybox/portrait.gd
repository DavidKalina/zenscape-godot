extends "res://scripts/endless/park_portrait.gd"
## Keep the request in the camera. A flyby can interrupt the symbols,
## so wait for the return to the spectator before showing their response.
const Buttresses = preload("res://studies/graybox/buttresses.gd")
var symbols := preload("res://studies/graybox/glyphs.gd").new()
var response_hearts := preload("res://scripts/endless/park_hearts.gd").new()
var _pending := false
var _level := 0
var _response := 0.0
var style := ""

func _ready() -> void:
	super._ready()
	view.add_child(symbols)
	view.add_child(response_hearts)
	response_hearts.hide()

func clear() -> void:
	super.clear()
	_pending = false
	_response = 0.0
	response_hearts.step(0.0,view,0)
	symbols.words.clear()
	symbols.hide()

func _frame_person(who: Person) -> void:
	subject = who
	flyby.avoid = subject.avoid
	subject.audible = true
	_visited[subject] = 0
	_left.erase(subject)
	_age = 0.0
	_hold = Cue.DURATION+0.24
	_reacting = false

# When people sit on different levels, use the one the plane is aiming at.
func _on_course(game: Node3D, group: Array, p: Vector3) -> Person:
	var ahead: Vector3 = p+game.plane.velocity.normalized()*300.0
	var best := INF
	var target: Person
	for who: Person in group:
		var eye := who.home+Vector3.UP*1.65
		var gap := eye.distance_squared_to(Geometry3D.get_closest_point_to_segment(eye,p,ahead))
		if gap < best:
			target = who
			best = gap
	return target

func _meet(game: Node3D, people: Array[Person], p: Vector3) -> void:
	var info: Dictionary = game.requests[game.active_site]
	# An angled approach should see the request before committing to a line.
	var lead := _on_course(game,info.people,p)
	if info.done < info.total and not _visited.has(lead) and p.distance_to(lead.home) < 245.0 \
			and game.hand_landing.flying() and (lead.home-p).dot(game.plane.velocity) > 0.0:
		_frame_person(lead)
		lead.wave_back()
	else:
		super._meet(game,people,p)
	if subject in info.people and info.done < info.total:
		symbols.prompt(info)

func reward(info: Dictionary, description: String, level: int, witness: Person = null) -> void:
	style = description
	if subject not in info.people or (witness != null and subject.home.distance_to(witness.home) > 12.0):
		clear()
		_frame_person(witness if witness != null else info.people[0])
	_hold = maxf(_hold,_age+3.1)
	_pending = true
	_level = level
	symbols.words.clear()
	symbols.hide()

func step(dt: float, game: Node3D, people: Array[Person], visit: Visit) -> void:
	var info: Dictionary = game.requests[game.active_site]
	# Keep the dare legible through the shot. A dive can start on
	# either side of the spectator.
	var line: bool = info.glyph in ["weave","ruin_weave"]
	var live: bool = (line or info.glyph in ["grass","water"]) and info.done == 0 and game.hand_landing.flying()
	if live and subject in info.people and subject.home.distance_to(game.plane.position) < 245.0:
		_hold = maxf(_hold,_age+0.45)
	# A pilot can dive between the beams after the initial wave. Choose
	# the filming ledge before the cut and keep it for the whole shot.
	if subject in info.people and game.active_site is Buttresses and not flyby.placed and not _reacting:
		var lead := _lead(game,subject)
		if lead > 0.0 and lead < FILM_LEAD:
			var next := _on_course(game,info.people,game.plane.position)
			if next != subject:
				subject.audible = false
				subject = next
				subject.audible = true
				_visited[subject] = 0
		flyby.avoid = subject.avoid
	super.step(dt,game,people,visit)
	if subject == null or not view.visible: return
	if _pending and not flyby.placed:
		_pending = false
		_response = 2.1
		if subject in info.people and info.total > 1 and info.done < info.total:
			symbols.prompt(info)
	if not symbols.words.is_empty():
		if live and subject in info.people:
			if line:
				symbols.count = game.active_site.progress
				symbols.backwards = info.glyph == "ruin_weave" and game.active_site.backwards
				symbols.age = minf(symbols.age,1.0)
				symbols.step(dt,false)
			else:
				symbols.swoop(dt,game.active_site.closest < INF)
		else:
			if info.glyph == "gallery": symbols.upper_done = game.active_site.bays[1].done
			symbols.step(dt,flyby.placed)
		if symbols.visible:
			symbols.layout(view.circle)
			hearts.hide()
	if _response > 0.0:
		_response -= dt
		hearts.hide()
		response_hearts.step(dt,view,_level,info.done == info.total)
		if symbols.visible: response_hearts.hide()
	else:
		response_hearts.step(dt,view,0)
