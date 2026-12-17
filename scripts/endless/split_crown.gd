extends RefCounted
## Southern Western Isles, facing west across the ridge. Mesh and flight solid share each fragment's placement.
const Kit = preload("res://scripts/isle_kit.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")

const SITE := Vector2(2430,5190)
const FRONT := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)

static func place(game: Node3D) -> void:
	var crest := Vector3(SITE.x,game.field.height(SITE.x,SITE.y),SITE.y)
	var body := StaticBody3D.new()
	body.name = "SplitCrown"
	body.position = crest
	body.collision_layer = game.arches.LAYER
	body.collision_mask = 0
	game.add_child(body)
	var stone := Kit.stone_material(&"flyer_pair_a").duplicate() as ShaderMaterial
	stone.shader = preload("res://shaders/flyer_aged.gdshader")
	stone.set_shader_parameter("aged_stone",true)
	stone.set_shader_parameter("stone_tile",0.0)
	var model := preload("res://assets/models/split_crown/split_crown.glb").instantiate()
	body.add_child(model)
	var tilt := Basis(Vector3.BACK,deg_to_rad(20.0))
	var anchor := Vector3(0,7.5,0) - tilt*Vector3(8,0,0)
	var boxes: Array = []
	var reach := 0.0
	for piece: MeshInstance3D in model.get_children():
		piece.material_override = stone
		if piece.name.begins_with("CrownShard"):
			var i := int(piece.name.right(1))
			piece.position = Vector3(-25-i*5,0.4,6-i*4)
			piece.rotation = Vector3(i*0.5,i*2.1,0.4)
			piece.transform = Transform3D(FRONT,Vector3.ZERO)*piece.transform
			var at := crest+piece.position
			piece.position.y += game.field.height(at.x,at.z)-crest.y
		else:
			piece.transform = Transform3D(FRONT*tilt,FRONT*anchor)*piece.transform
		var shape := CollisionShape3D.new()
		shape.shape = piece.mesh.create_trimesh_shape()
		shape.transform = piece.transform
		body.add_child(shape)
		var faces: PackedVector3Array = piece.transform*piece.mesh.get_faces()
		boxes.append_array(Boxes.from_faces(faces))
		for v in faces:
			reach = maxf(reach,v.length())
	game.arches.loose.append({"name":"split_crown","kind":"way","node":body,
		"pos":crest,"cos":1.0,"sin":0.0,"solid":Boxes.build(boxes),
		"reach":reach+Boxes.grow_most(),"spec":{},"no_break":true})
	GroundNative.bump_loose()
