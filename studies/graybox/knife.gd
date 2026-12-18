extends Node3D
## Either lancet, either wing down. The rose is a way out for a late roll.
const Gothic = preload("res://scripts/ruin_kit_gothic.gd")
const Build = preload("res://scripts/endless/arch_build.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Moves = preload("res://scripts/endless/line_moves.gd")
const Scale = preload("res://scripts/world_scale.gd")
var _origin: Vector3
var _slot: Vector3
var _grow := 1.0
var _last := Vector3.INF
var _entry := 0.0
var _angle := 0.0
var _clear := INF

func setup(game, origin: Vector3) -> void:
	build_gate(game,origin)
	game.request(self,"The Lancets","knife",origin+Vector3(_slot.x,16,213),1)
	# Seat on the step of the right buttress.
	game.seated_person(self,"Noa",origin+Vector3(15.4,10,4.2),74.0)

func build_gate(game, origin: Vector3, grow := 1.0) -> void:
	_origin = origin
	_grow = grow
	var spec := {"kind":"rose_gate","set":true,"pos":origin,"yaw":0.0,"grow":grow,"seed":81,"weathered":0.22}
	var gate := Build.build(spec,game.field)
	var node: Node3D = gate.node
	node.position = origin
	game.arches._sunlit(node,false,true,origin)
	Build.add_shapes(node)
	add_child(node)
	game.arches.loose.append({"name":"graybox/rose%d"%game.arches.loose.size(),"kind":"way","node":node,"pos":origin,
		"cos":1.0,"sin":0.0,"solid":Boxes.build(gate.boxes),"reach":45.0*grow,"spec":spec,"no_break":true})
	for opening in Gothic.openings(spec.kind,spec.seed,spec.weathered):
		if opening.knife: _slot = opening.frame.origin*grow

func reset() -> void:
	relaunch()

func relaunch() -> void:
	_last = Vector3.INF
	_entry = 0.0

func step(game, _dt: float, _move: Dictionary) -> void:
	if game.requests[self].done > 0: return
	if crossed(game):
		var fast: bool = game.plane.speed > 1.35*game.plane.cruise()
		game.reward(self,1,"Knife edge  ·  %.2f m" % _clear,3 if _clear < 0.15 or fast else 2)

func crossed(game) -> bool:
	var plane = game.plane
	if not game.hand_landing.flying() or not plane.contact.is_empty() or game._events.has("scrape") or game._events.has("crash"):
		relaunch()
		return false
	var p: Vector3 = plane.position-_origin
	var last := _last
	_last = p
	var depth := Gothic.GATE.w*_grow+0.75*Scale.plane
	if not last.is_finite(): return false
	if _entry == 0.0:
		if absf(last.z) < depth or signf(last.z)*p.z >= depth: return false
		_entry = signf(last.z)
		_angle = 0.0
		_clear = INF
	var roll := absf(Moves.roll_of(plane))
	var gap := Gothic.KNIFE*_grow*0.5-absf(absf(p.x)-_slot.x)-Scale.reach_rolled(roll)
	if gap <= 0.0 or p.y <= Gothic.GATE_SLOT.x*_grow or p.y >= Gothic.GATE_SLOT.y*_grow or p.z*_entry >= depth:
		_entry = 0.0
		return false
	if (last.z < 0) != (p.z < 0): _angle = roll
	_clear = minf(_clear,gap)
	if p.z*_entry > -depth: return false
	_entry = 0.0
	return _angle > Moves.KNIFE and _angle <= Moves.INVERTED
