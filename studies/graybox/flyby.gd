extends Node3D
## A lookout on one lip of a cleft. Skim over the crowd or drop into the
## cleft for a thread. Both routes work from either end.
const Moves = preload("res://scripts/endless/line_moves.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const RANGE := 18.0
const REARM := 55.0
const ROCK := Color("d8d3bb")
const SLATE := Color("879699")
const TOP := Color("99b382")

var crowd: Array[Person] = []
var _last := Vector3.INF
var _best := INF
var _difficulty := 0.0
var _description := ""
var _move := {}
var _closest: Person
var _passed := false
var _contact := false

func setup(game, origin: Vector3) -> void:
	game.request(self,"The Flyby","flyby",origin+Vector3(0,55,230),1)
	# Two straight inner faces leave 5.4 m between them at wing level.
	# Step all other stone out of the approach and the exit.
	game.block(self,origin+Vector3(-11.7,13,0),Vector3(18,31,13),ROCK)
	game.block(self,origin+Vector3(-11.7,29.25,0),Vector3(18,1.5,13),TOP)
	game.block(self,origin+Vector3(-24,11,-2),Vector3(21,27,23),SLATE,-0.22)
	game.block(self,origin+Vector3(-16,7,9),Vector3(14,19,12),SLATE,0.35)
	game.block(self,origin+Vector3(-42,5,-8),Vector3(24,15,19),ROCK,0.46)
	game.block(self,origin+Vector3(6.7,13,0),Vector3(8,32,10),SLATE)
	game.block(self,origin+Vector3(14,8,-4),Vector3(12,21,15),ROCK,0.24)
	game.block(self,origin+Vector3(22,2,2),Vector3(10,10,12),SLATE,-0.42)
	# A bright wind flag marks the inhabited side at a distance.
	game.block(self,origin+Vector3(-15,34,0),Vector3(0.3,8,0.3),SLATE)
	game.block(self,origin+Vector3(-17,37,0),Vector3(4,2,0.2),Color("eb633d"))
	game.block(self,origin+Vector3(-19.5,37,0),Vector3(1,2,0.2),Color("ffedc9"))
	crowd.append(game.person(self,"The lookout",origin+Vector3(-3.5,30,0)))
	crowd.append(game.person(self,"The climber",origin+Vector3(-5.5,30,3.5)))
	crowd.append(game.person(self,"The hiker",origin+Vector3(-6,30,-3.5)))

func reset() -> void:
	relaunch()

func relaunch() -> void:
	_last = Vector3.INF
	_best = INF
	_difficulty = 0.0
	_description = ""
	_move = {}
	_closest = null
	_passed = false
	_contact = false

func step(game, _dt: float, move: Dictionary) -> void:
	var p: Vector3 = game.plane.position
	var distance := INF
	for who in crowd: distance = minf(distance,p.distance_to(who.home+Vector3.UP*1.65))
	if distance > REARM or not game.hand_landing.flying():
		if _last != Vector3.INF: relaunch()
		return
	if _passed: return
	var was := _last
	_last = p
	if was == Vector3.INF: return
	for who in crowd:
		var eye := who.home+Vector3.UP*1.65
		if who.spring > 0.0: _contact = true
		var at := Geometry3D.get_closest_point_to_segment(eye,was,p)
		var d := at.distance_to(eye)
		if d >= minf(RANGE,_best): continue
		# Don't count a pass hidden behind the other side of the rock.
		var ray := PhysicsRayQueryParameters3D.create(eye,at,1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		_best = d
		_closest = who
		_grade(game.plane,d)
	if _best == INF: return
	# NearMiss reports the tightest clearance on the way out. Wait for
	# the wings to clear the cleft before choosing the strongest reaction.
	if float(move.get("diff",0.0)) > float(_move.get("diff",0.0)) and move.at.distance_to(_closest.home) < RANGE:
		_move = move
	if distance < _best+10.0: return
	_passed = true
	if float(_move.get("diff",0.0)) > _difficulty:
		_difficulty = _move.diff
		_description = str(_move.kind).capitalize()
		if is_finite(_move.clear) and _move.clear > 0.0: _description += "  ·  %.1f m clear" % _move.clear
	var level := 3 if _difficulty >= 1.0 else (2 if _difficulty >= 0.56 else 1)
	game.reward(self,1,"Flyby" if _contact else _description,1 if _contact else level,_closest)

func _grade(plane, d: float) -> void:
	var roll := absf(Moves.roll_of(plane))
	var attitude := "inverted" if roll > Moves.INVERTED else ("knife" if roll > Moves.KNIFE else "")
	var pace: float = plane.speed/plane.cruise()
	_difficulty = Moves.difficulty({"k":1.0-d/RANGE,"pace":pace,"attitude":attitude})
	var title := "Flyby"
	if attitude == "inverted": title = "Inverted flyby"
	elif attitude == "knife": title = "Knife-edge flyby"
	elif d < 5.0: title = "Close flyby"
	elif pace > 1.35: title = "Fast flyby"
	_description = "%s  ·  %.1f m" % [title,d]
