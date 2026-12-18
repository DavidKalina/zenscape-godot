extends "res://studies/graybox/arches.gd"
## A single pass down either flank of the buttress. Coming from the
## window end reverses the order of the three pictures.
const Lancets = preload("res://studies/graybox/knife.gd")
const CENTER := Vector2(1400,-1670)
const OFFSET_CENTER := Vector2(-1200,-1900)
const END := 82.0

var _origin: Vector3
var _gate := Lancets.new()
var _graze := INF
var backwards := false

func setup(game, origin: Vector3) -> void:
	_origin = origin
	var offset := Vector2(origin.x,origin.z) == OFFSET_CENTER
	add_child(_gate)
	if offset:
		# Both windows sit inside the broken arm's tips. Bank out of
		# the narrow bay, then turn back in as the wing clears the stone.
		_bay(game,origin+Vector3(-3.5,0,END),0,Vector3(1.12,1.03,1.6))
		_stone(game,&"gothic_buttress_a",origin,-90,Vector3(4.6,4.8,8.6),[])
		_gate.build_gate(game,origin+Vector3(-0.9,0,-END),1.15)
		game.request(self,"The Offset Weave","ruin_weave",origin+Vector3(-3.5,22,234),1)
	else:
		_bay(game,origin+Vector3.BACK*END,0,Vector3(2.0,1.16,1.6))
		_stone(game,&"gothic_buttress_a",origin,-90,Vector3(4.6,4.8,4.55),[])
		_gate.build_gate(game,origin+Vector3.FORWARD*END)
		game.request(self,"The Ruin Weave","ruin_weave",origin+Vector3(_gate._slot.x,27,234),1)
	game.seated_person(self,"Pip" if offset else "Juno",origin+Vector3(0,15.36,5.5),76.0)

func relaunch() -> void:
	super.relaunch()
	_gate.relaunch()
	progress = 0
	_graze = INF

func step(game, dt: float, move: Dictionary) -> void:
	if game.requests[self].done > 0: return
	var plane = game.plane
	var p: Vector3 = plane.position-_origin
	if not game.hand_landing.flying() or not plane.contact.is_empty() or game._events.has("crash") or game._events.has("scrape"):
		relaunch()
		return
	if progress > 0 and (absf(p.z)>END+15 or absf(p.x)>27 or (plane.velocity.z>0.0) != backwards):
		relaunch()
	if progress == 0: backwards = plane.velocity.z > 0.0
	super.step(game,dt,move)
	if _gate.crossed(game):
		if plane.velocity.z > 0.0:
			backwards = true
			progress = 1
		elif progress == 2 and not backwards:
			_finish(game)
	if progress != 1 or move.is_empty() or move.get("of",move.kind) != "graze": return
	var at: Vector3 = move.at-_origin
	if absf(at.z) < 15.0 and absf(at.x) < 21.0 and move.clear > 0.0:
		_graze = move.clear
		progress = 2

func _crossed(game, bay: Bay) -> void:
	if bay.least <= 0.0:
		relaunch()
	elif game.plane.velocity.z < 0.0:
		backwards = false
		progress = 1
	elif progress == 2 and backwards:
		_finish(game)

func _finish(game) -> void:
	progress = 3
	var bold: bool = _graze < Near.RAZOR*Scale.span or _gate._clear < 0.15 or game.plane.speed > 1.35*game.plane.cruise()
	game.reward(self,1,"Ruin weave  ·  %.2f m" % _graze,3 if bold else 2)
