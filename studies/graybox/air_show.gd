extends Node3D
## The spectators watch the whole stretch of water. The two stacks off
## their left give a pilot who wants a closer shave a slot to roll in.

const NearMiss = preload("res://scripts/endless/near_miss.gd")
const WorldScale = preload("res://scripts/world_scale.gd")
const WATCH := 145.0
const ROCK := Color("879699")
const CHALK := Color("d8d3bb")
const TURF := Color("99b382")
const CORAL := Color("eb633d")
var _crowd: Vector3
var _loops := -1
var _roll: Trick
var _loop: Trick

class Trick:
	var seen := false
	var gap := INF
	var fast := false
	var difficulty := 0.0

	func observe(game, distance: float, move: Dictionary, kind: String) -> void:
		if distance > WATCH: return
		seen = true
		gap = minf(gap,minf(game.near.ground_clear,game.near.stone_clear))
		if move.get("kind") == kind:
			difficulty = float(move.get("diff",0.0))
			fast = "FAST" in move.get("tags",[])

func setup(game, origin: Vector3) -> void:
	_crowd = origin+Vector3(13,13,0)
	game.request(self,"Air Show","roll",origin+Vector3(0,20,220),1)
	# Tiered headland, crest set back from the spectators.
	game.block(self,origin+Vector3(41,1,-4),Vector3(71,6,84),ROCK,-0.05)
	game.block(self,origin+Vector3(41,5,-3),Vector3(68,7,64),CHALK,0.07)
	game.block(self,origin+Vector3(41,10,0),Vector3(60,4,38),ROCK)
	game.block(self,origin+Vector3(41,12.5,0),Vector3(60,1,38),TURF)
	game.block(self,origin+Vector3(48,15,-6),Vector3(44,5,32),CHALK,-0.10)
	game.block(self,origin+Vector3(48,18,-6),Vector3(44,1,32),TURF,-0.10)
	# Signal flags frame the crowd from either approach.
	for z in [-13,13]:
		_flag(game,origin+Vector3(16,13,z),CORAL)
	_flag(game,origin+Vector3(34,18.5,4),CHALK)
	for side in [-1,1]:
		var base := origin+Vector3(-38+side*10,0,0)
		game.block(self,base+Vector3(0,6,0),Vector3(13,16,17),ROCK)
		game.block(self,base+Vector3(0,15,0),Vector3(13,2,17),CHALK)
		game.block(self,base+Vector3(0,16.5,0),Vector3(13,1,17),CORAL)
	game.person(self,"Kit",_crowd)
	game.person(self,"Lou",_crowd+Vector3(0.7,0,-3))
	game.person(self,"Ivy",_crowd+Vector3(0.4,0,3))
	game.person(self,"Pip",_crowd+Vector3(2,0,5))

func _flag(game, foot: Vector3, tint: Color) -> void:
	game.block(self,foot+Vector3.UP*4,Vector3(0.23,8,0.23),CHALK)
	game.block(self,foot+Vector3(1.8,6.8,0),Vector3(3.6,2,0.14),tint)

func relaunch() -> void:
	_loops = -1
	_roll = null
	_loop = null

func reset() -> void:
	relaunch()

func step(game, _dt: float, move: Dictionary) -> void:
	var plane = game.plane
	var distance := _crowd.distance_to(plane.position)
	if distance > WATCH*2.0 or not game.hand_landing.flying():
		relaunch()
		return
	# The score's barrel roll has a speed minimum. Watch the plane for
	# completion so a slower roll still answers the request.
	if plane.rolling and _roll == null: _roll = Trick.new()
	if _roll != null:
		_roll.observe(game,distance,move,"barrel roll")
		if not plane.rolling:
			_finish(game,_roll,"Barrel roll",1)
			_roll = null
	# Both free pitch and assisted loops count revolutions on the plane.
	var completed: bool = _loops >= 0 and plane.loops_flown > _loops
	_loops = plane.loops_flown
	if plane.pitch > PI/4 or completed:
		if _loop == null: _loop = Trick.new()
		_loop.observe(game,distance,move,"loop")
		if completed:
			_finish(game,_loop,"Loop",2)
			_loop = null
	else:
		_loop = null

func _finish(game, trick: Trick, title: String, intensity: int) -> void:
	if not trick.seen: return
	if trick.gap > 0 and trick.gap < NearMiss.CLOSE*WorldScale.span:
		title += "  ·  %.1f m to spare" % trick.gap
		intensity = 3
	elif trick.gap > 0 and trick.gap < NearMiss.REACH*WorldScale.span:
		title += "  ·  Skimming"
		intensity += 1
	if trick.fast:
		title += "  ·  Fast"
		intensity += 1
	if trick.difficulty >= 1.0: intensity = 3
	elif trick.difficulty >= 0.56: intensity = maxi(intensity,2)
	game.reward(self,1,title,mini(3,intensity))
