extends Node3D
## Three independent bays on a descending right turn. Coordinates relative
## to sea level, with the first approach facing -Z.
const Arcade = preload("res://scripts/ruin_kit_gorge_arcade.gd")
const Kit = preload("res://scripts/isle_kit.gd")
const Hulls = preload("res://scripts/endless/eruptions/isle_boxes.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Near = preload("res://scripts/endless/near_miss.gd")
const Moves = preload("res://scripts/endless/line_moves.gd")
const Scale = preload("res://scripts/world_scale.gd")

class Bay:
	var tier: String
	var local: Transform3D
	var size: Vector3
	var stone: Array[AABB] = []
	var done := false
	var entry := 0.0
	var least := INF
	var attitude := ""
	var pace := 0.0
	var rolling := false

var bays: Array[Bay] = []
var progress := 0
var _last := Vector3.INF

func setup(game, origin: Vector3) -> void:
	game.request(self,"The Arches","arch",origin+Vector3(0,14,250),3)
	_bay(game,origin+Vector3(0,0,85),0,Vector3(2.1,1.2,1.6))
	_bay(game,origin+Vector3(36,0,-37),-32,Vector3(1.6,0.91,1.3))
	_bay(game,origin+Vector3(135,0,-128),-55,Vector3(1.19,0.61,1.1))
	var first := bays[0]
	game.seated_person(self,"Mara",first.local.inverse()*(Vector3(-4.8,Arcade.TIER.low,2.8)*first.size))

func _bay(game, at: Vector3, degrees: float, size: Vector3, tier := "low", broken := false) -> void:
	var piece := StringName("arcade_"+tier+("_broken_r_a" if broken else "_a"))
	var bay := Bay.new()
	bay.tier = tier
	bay.size = size
	var root := _stone(game,piece,at,degrees,size*Arcade.G,bay.stone)
	bay.local = root.transform.inverse()
	if not broken: bays.append(bay)

func _stone(game, piece: StringName, at: Vector3, degrees: float, scale_by: Vector3, stone: Array[AABB]) -> StaticBody3D:
	var root := StaticBody3D.new()
	root.collision_layer = game.arches.LAYER
	root.collision_mask = 0
	root.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(degrees)),at)
	add_child(root)
	var model := Kit.piece(piece)
	model.scale = scale_by
	root.add_child(model)
	# The game's flight contact, near-miss rays and this request all see
	# the same stone. Keep the body's scale at one for physics queries.
	for box in Hulls.boxes(piece):
		var b: AABB = model.transform*box
		stone.append(b)
		var shape := BoxShape3D.new()
		shape.size = b.size
		var collider := CollisionShape3D.new()
		collider.position = b.get_center()
		collider.shape = shape
		root.add_child(collider)
	game.arches.loose.append({"name":"graybox/arch%d"%game.arches.loose.size(),"node":root,
		"kind":"way","pos":at,"cos":cos(root.rotation.y),"sin":sin(root.rotation.y),
		"reach":scale_by.x/Arcade.G*Arcade.BAY+Boxes.grow_most(),"solid":Boxes.build(stone),
		"spec":{},"no_break":true})
	return root

func reset() -> void:
	relaunch()
	progress = 0
	for bay in bays:
		bay.done = false

func relaunch() -> void:
	_last = Vector3.INF
	for bay in bays: bay.entry = 0.0

func step(game, _dt: float, _move: Dictionary) -> void:
	var plane = game.plane
	for bay in bays:
		if _last.is_finite() and game.hand_landing.flying():
			_pass(game,bay,bay.local*_last,bay.local*plane.position)
		else:
			bay.entry = 0.0
	_last = plane.position

func _pass(game, bay: Bay, a: Vector3, b: Vector3) -> void:
	# Arm at either face and wait for the tail to leave the opposite
	# face. Turning back inside the bay or going over it earns nothing.
	var depth: float = bay.size.z*Arcade.PIER[bay.tier].y*0.5+Scale.plane*0.75
	if bay.entry == 0.0:
		if absf(a.z) < depth or signf(a.z)*b.z >= depth: return
		bay.entry = signf(a.z)
		bay.least = INF
	# Test within the slab, independent of how far the final tick carries
	# the plane past its exit. The intrados returns -INF beyond the piers.
	var q := b.lerp(a,(b.z+bay.entry*depth)/(b.z-a.z)) if b.z*bay.entry < -depth else b
	q /= bay.size
	if q.y <= 0.0 or q.y > Arcade.intrados(bay.tier,q.x) or b.z*bay.entry >= depth:
		bay.entry = 0.0
		return
	var plane = game.plane
	if (a.z < 0.0) != (b.z < 0.0):
		var roll := absf(Moves.roll_of(plane))
		bay.attitude = "inverted" if roll > Moves.INVERTED else ("knife" if roll > Moves.KNIFE else "")
		bay.pace = plane.speed/plane.cruise()
		bay.rolling = plane.rolling
	var pose := Basis.from_euler(Vector3(plane.pitch,plane.heading,-(plane.bank+plane.spin)))
	var frame := Transform3D(bay.local.basis*pose,b)
	# Measure the actual banked plane past the arch's shoulders. A plane
	# threading the high curve can be close even on the centreline.
	for p: Vector3 in Near.BODY:
		_measure(bay,frame*(p*Scale.plane))
	_measure(bay,frame*(Vector3.UP*Near.ROOF*Scale.plane))
	if b.z*bay.entry > -depth: return
	bay.entry = 0.0
	_crossed(game,bay)

func _crossed(game, bay: Bay) -> void:
	if not bay.done:
		bay.done = true
		progress += 1
	_reward(game,bay)

func _reward(game, bay: Bay) -> void:
	var style := "Through the arch!"
	if bay.least <= 0.0:
		game.reward(self,progress,style,1)
		return
	var band := "near"
	if bay.least < Near.CLOSE*Scale.span:
		band = "razor" if bay.least < Near.RAZOR*Scale.span else "close"
	var difficulty := Moves.difficulty({"band":band,"pace":bay.pace,"attitude":bay.attitude,
		"k":1.0-clampf(bay.least/(Near.STONE_REACH*Scale.span),0.0,1.0)})
	if bay.rolling: style = "Rolling pass"
	elif bay.attitude == "inverted": style = "Inverted pass"
	elif bay.attitude == "knife": style = "Knife-edge pass"
	elif band != "near": style = "Close shave"
	elif bay.pace > 1.35: style = "Fast pass"
	if band != "near": style += "  ·  %.1f m"%bay.least
	var level := 3 if difficulty >= 1.0 else (2 if difficulty >= 0.56 or bay.rolling else 1)
	game.reward(self,progress,style,level)

func _measure(bay: Bay, p: Vector3) -> void:
	for box in bay.stone:
		bay.least = minf(bay.least,p.distance_to(p.clamp(box.position,box.end)))
