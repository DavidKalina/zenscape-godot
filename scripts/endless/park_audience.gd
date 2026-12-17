extends RefCounted
## The last few seconds of flying, shared by the people along the flight.
## Transient only. Reactions never advance a request or claim a photograph.
const Person = preload("res://scripts/endless/park_person.gd")
const HOLD := 4.5
const COOL := 0.55
const MAXIMUM := 4.2

var excitement := 0.0
var level := 0
var _quiet := INF
var _last_gain := 0.0
var _passing := false

func reset(people: Array[Person]) -> void:
	excitement = 0.0
	level = 0
	_quiet = INF
	_last_gain = 0.0
	_passing = false
	for who in people: who.respond(0)

func step(dt: float, plane, move: Dictionary, people: Array[Person]) -> void:
	_quiet += dt
	if _quiet > HOLD: excitement = maxf(0.0,excitement-COOL*dt)
	var p: Vector3 = plane.position
	var closest := INF
	for who in people: closest = minf(closest,p.distance_to(who.home))
	# A low, fast pass right by a person may skim completely open water
	# and never come close to the ground. Count that flyby only once.
	if closest > 55.0: _passing = false
	if not _passing and closest < 18.0 and plane.speed > 23.0:
		_passing = true
		_add(1.3)
	if not move.is_empty() and move.kind != "pass":
		# NearMiss already grades clearance, pace, attitude, opening and
		# repeats. The park's own slow completed roll has no diff field.
		var gain := 0.82+float(move.get("diff",0.3))
		if move.band == "razor":
			gain = maxf(gain,2.15)
		elif move.band == "close" or move.get("under",false):
			gain = maxf(gain,1.65)
		_add(minf(gain,2.5)*sqrt(float(move.get("farm",1.0))))
	if excitement >= 3.2: level = 3
	elif excitement >= 1.8: level = 2
	elif excitement >= 0.55: level = 1
	else: level = 0
	for who in people:
		# Let applause finish after a fast pass has flown on.
		var reach := 400.0 if who.excitement > 0 else Person.GREET_RANGE
		who.respond(level if p.distance_squared_to(who.home) < reach*reach else 0)

func _add(gain: float) -> void:
	# A single opening can report a brush with the wall followed by
	# the passage under it. Keep the stronger moment of that burst.
	var extra := gain
	if _quiet < 0.45: extra -= _last_gain
	if extra <= 0.0: return
	excitement = minf(excitement+extra,MAXIMUM)
	_last_gain = gain
	_quiet = 0.0
