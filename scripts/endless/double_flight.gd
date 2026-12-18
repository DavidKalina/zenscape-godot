extends Node3D
## Double Flight over the crest, then Herringbone down to the headland.
const Kit = preload("res://scripts/isle_kit.gd")
const Hulls = preload("res://scripts/endless/eruptions/isle_boxes.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Ground = preload("res://scripts/endless/ground_native.gd")
const Headland = preload("res://scripts/endless/world/stunt_park/flight_headland.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const FRONT := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const REVERSE := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)

const ART_NAMES := ["A  ·  Weathered", "B  ·  Gouache", "Original", "Blender  ·  Fine stone", "Blender  ·  Aged stone"]
const ART := [preload("res://scripts/endless/flyer_a.gd"), preload("res://scripts/endless/flyer_b.gd")]
var _flyers: Array[Array] = []

var _camp := preload("res://scripts/endless/lake_camp.gd").new()
var _game: Node3D
var _walkers: Array[Person] = []

var _compare: bool
## Local +X follows the headland. Rotate the kit in quarter turns so
## its box hulls stay axis-aligned.
var layout := Transform3D(Basis.IDENTITY,Vector3(Headland.CREST.x,0,Headland.CREST.y))

func setup(game: Node3D, compare := true) -> void:
	_compare = compare
	_game = game
	name = "DoubleFlight"
	_stone(&"flyer_pair_a",0,0,2.0,FRONT)
	_stone(&"flyer_single_a",120,-18,2.35,REVERSE)
	_stone(&"flyer_single_a",212,22,2.04,FRONT)
	_stone(&"flyer_single_a",300,-23,2.13,REVERSE)
	_stone(&"flyer_single_a",390,20,1.9,FRONT)
	# Surviving courses beside the slope frame the turns, with a way out
	# to open water through the gaps between runs.
	_curtain(-21,34,-1,2.45)
	_curtain(21,34,1,2.25)
	_curtain(95,-44,-1,1.85)
	_curtain(145,-44,1,1.7)
	_curtain(191,44,-1,1.8)
	_curtain(234,44,1,1.6)
	_curtain(278,-46,-1,1.6)
	_curtain(322,-46,1,1.75)
	_curtain(370,41,-1,1.5)
	Ground.bump_loose()

	add_child(_camp)
	var camp_offset := Headland.CAMP-Headland.CREST
	var camp_at := layout*Vector3(camp_offset.x,0,camp_offset.y)
	_camp.setup_island(game.field,Vector2(camp_at.x,camp_at.z))
	_walker(500,-20,Color("e44326"))
	_walker(503,-21,Color("ffb532"))

func show_art(index: int) -> void:
	for variants in _flyers:
		for i in variants.size():
			variants[i].visible = i == mini(index,variants.size()-1)
	if _game.flight_hud != null:
		_game.flight_hud.call("say",ART_NAMES[index])

func _site(along: float, across: float) -> Vector3:
	var p := layout*Vector3(along,0,across)
	return Vector3(p.x,_game.field.height(p.x,p.z),p.z)

func _walker(along: float, across: float, coat: Color) -> void:
	var p := Person.new()
	add_child(p)
	p.visitor.shell_color = coat
	p.visitor.trim_color = coat.darkened(0.35)
	p.setup_person("Walker",_site(along,across),[])
	_walkers.append(p)

func _process(dt: float) -> void:
	var plane: Vector3 = _game.plane.position
	_camp.step(plane,_game.look.celestial.daylight,dt)
	for p in _walkers:
		var distance := p.position.distance_to(plane)
		p.visible = distance < 370.0
		if not p.visible: continue
		p.greeting = distance < Person.GREET_RANGE
		p.pose(dt,_game.camera.global_position,plane,_game.plane.rolling)

func _curtain(start: int, across: int, direction: int, size: float) -> void:
	var face := Basis.IDENTITY if direction > 0 else Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD)
	var end := start+roundi(12.5*size)*direction
	_stone(&"gwall_window_a",start,across,size,face,end)
	_stone(&"gwall_edge_t_a",end,across,size,face,end+roundi(10*size)*direction)

func _stone(id: StringName, along: int, across: int, size: float, facing: Basis, end := 0) -> void:
	var root := StaticBody3D.new()
	root.position = _site(along,across)
	# The gorge wall modules have no underground courses. Bed both ends.
	if end != 0:
		root.position.y = minf(root.position.y,_site(end,across).y)-1.2
	root.collision_layer = _game.arches.LAYER
	root.collision_mask = 0
	add_child(root)
	var model := _fine_pair(true) if not _compare and id == &"flyer_pair_a" else Kit.piece(id)
	model.basis = (layout.basis*facing).scaled(Vector3.ONE*size)
	# Share one body and one set of flight queries across all looks.
	if _compare and id in [&"flyer_pair_a",&"flyer_single_a"]:
		var variants: Array[Node3D] = []
		for style in ART:
			var copy := Kit.piece(id)
			style.dress(copy,id)
			copy.basis = model.basis
			copy.name = "%s_%d" % [id,variants.size()]
			copy.visible = false
			root.add_child(copy)
			variants.append(copy)
		variants.append(model)
		if id == &"flyer_pair_a":
			# Preserve the original comparison without changing cached kit materials.
			var original := Kit.stone_material(id).duplicate() as ShaderMaterial
			original.set_shader_parameter("aged_stone",false)
			for part in ["Mesh","Far"]:
				model.get_node(part).material_override = original
			model.visible = false
			for aged in [false,true]:
				var fine := _fine_pair(aged)
				fine.basis = model.basis
				fine.visible = aged
				root.add_child(fine)
				variants.append(fine)
		_flyers.append(variants)
	root.add_child(model)
	# Both the flight solid and the wing rays use the kit's reduced stone
	# hulls, with no collision on the trailing growth.
	var boxes: Array[AABB] = []
	var reach := 0.0
	for box: AABB in Hulls.boxes(id):
		var stone := model.transform*box
		boxes.append(stone)
		reach = maxf(reach,stone.get_center().length()+stone.size.length()*0.5)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = stone.size
		collider.shape = shape
		collider.position = stone.get_center()
		root.add_child(collider)
	_game.arches.loose.append({"name":"flyer/%d"%along,"kind":"way","node":root,
		"pos":root.position,"cos":1.0,"sin":0.0,"solid":Boxes.build(boxes),
		"reach":reach+Boxes.grow_most(),"spec":{},"no_break":true})


# Keep the original near and far ivy, far stone and switch distance.
func _fine_pair(aged: bool) -> Node3D:
	var fine := Kit.piece(&"flyer_pair_a")
	fine.name = "AgedStone" if aged else "FineStone"
	var near := fine.get_node("Mesh") as MeshInstance3D
	var stone := near.material_override.duplicate() as ShaderMaterial
	stone.shader = preload("res://shaders/flyer_aged.gdshader") if aged else preload("res://shaders/ruin_stone.gdshader")
	stone.set_shader_parameter("aged_stone",aged)
	var source := preload("res://assets/models/double_flight/flyer_pair_fine.glb").instantiate()
	near.mesh = source.get_node("Supports").mesh
	near.material_override = stone
	var courses := MeshInstance3D.new()
	courses.name = "Courses"
	if aged:
		var broken := preload("res://assets/models/double_flight/flyer_pair_aged.glb").instantiate()
		courses.mesh = broken.get_node("Courses").mesh
		broken.free()
	else:
		courses.mesh = source.get_node("Courses").mesh
	fine.add_child(courses)
	courses.visibility_range_end = near.visibility_range_end
	# The ribs have modelled joints. A second grid would cut across them.
	var cut := stone.duplicate() as ShaderMaterial
	cut.set_shader_parameter("stone_tile",0.0)
	courses.material_override = cut
	source.free()
	return fine
