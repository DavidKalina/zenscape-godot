extends Node3D
## Thread either split, brush the lone stack and thread the far split.
## The game's two-sided and one-sided near misses decide each beat.
const END := 61.0
const ROCK := Color("919499")
const STONE := Color("bdb6a2")
const JADE := Color("178e8c")
const CORAL := Color("e55a30")
var _origin: Vector3
var _first := 0.0
var _best := 0.0
var progress := 0

func setup(game, origin: Vector3) -> void:
	_origin = origin
	game.request(self,"The Weave","weave",origin+Vector3(4.1,25,223),1)
	_split(game,END,6.75,36)
	_split(game,-END,9.1,31)
	_stack(game,0,0,10.4,24,CORAL)
	game.seated_person(self,"Bea",origin+Vector3(4,24,2.8),88.0)

func _split(game, z: float, offset: float, height: float) -> void:
	var half := 3.1
	_stack(game,0,z,2.0*(offset-half),height,JADE)
	for side in [-1,1]:
		_stack(game,side*(offset+half+3.5),z,7.0,height-5.0,JADE)

func _stack(game, x: float, z: float, width: float, height: float, color: Color) -> void:
	var at := _origin+Vector3(x,0,z)
	game.block(self,at+Vector3.UP*(height*0.5-5),Vector3(width,height,8),ROCK)
	game.block(self,at+Vector3.UP*(height-3.5),Vector3(width,3,8),color)
	game.block(self,at+Vector3.UP*(height-1.75),Vector3(width,0.5,8),ROCK)
	game.block(self,at+Vector3.UP*(height-0.75),Vector3(width,1.5,8.3),STONE)
	game.block(self,at,Vector3(width+1.6,7,10),STONE)

func reset() -> void:
	relaunch()

func relaunch() -> void:
	progress = 0
	_best = 0.0

func step(game, _dt: float, move: Dictionary) -> void:
	if game.requests[self].done > 0: return
	if not game.hand_landing.flying() or not game.plane.contact.is_empty() or game._events.has("scrape") or game._events.has("crash"):
		relaunch()
		return
	if progress > 0:
		var p: Vector3 = game.plane.position-_origin
		if absf(p.z) > END+18 or absf(p.x)>26 or game.plane.velocity.z*_first > 0.0:
			relaunch()
	if move.is_empty(): return
	var at: Vector3 = move.at-_origin
	if absf(at.x)>22 or absf(at.z)>END+10 or move.clear <= 0.0: return
	var kind: String = move.get("of",move.kind)
	if kind == "thread" and absf(absf(at.z)-END)<9.0:
		if progress == 2 and signf(at.z) != _first:
			progress = 3
			_best = maxf(_best,move.diff)
			game.reward(self,1,"The Weave",3 if _best >= 1.0 else 2)
			return
		_first = signf(at.z)
		progress = 1
		_best = move.diff
	elif progress == 1 and kind == "graze" and absf(at.z)<9.0:
		progress = 2
		_best = maxf(_best,move.diff)
