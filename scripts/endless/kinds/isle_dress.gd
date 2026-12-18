extends RefCounted
## Local coordinates shared by the ruin kit, the flight collision grid and planting.
const Kit = preload("res://scripts/ruin_kit.gd")
const BoxSolid = preload("res://scripts/endless/box_solid.gd")

static func finish(b: Kit.Build, reach: float) -> Node3D:
	var root := b.finish()
	var boxes := []
	for hull: PackedVector3Array in b.hulls:
		var box := AABB(hull[0],Vector3.ZERO)
		for v in hull: box = box.expand(v)
		boxes.append(box)
	root.set_meta("solid",{"g":BoxSolid.build(boxes),"reach":reach})
	root.get_node("Mesh").visibility_range_end = 4200.0
	return root

static func foot(site: Dictionary,offset: Vector2) -> Vector3:
	var p := Vector3(offset.x,0,offset.y)
	var t: Transform3D = site.xform
	var w := t*p
	p.y = site.field.height(w.x,w.z)-t.origin.y
	return p

const Flower = preload("res://scripts/meadow_flower_mesh.gd")
## kind -> its two flower materials (near, far), made by `warm_flowers`.
static var _flowers := {}

## Flowers of `kind` made on the main thread, so a build on a worker only
## reads them (the meshes' caches and the materials): flight_ruins.gd
## `prepare`.
static func warm_flowers(kind: String) -> void:
	if _flowers.has(kind): return
	Flower.mesh(kind)
	Flower.far_mesh(kind)
	_flowers[kind] = _flower_materials(kind)

static func _flower_materials(kind: String) -> Array:
	var materials: Array = []
	for lod in 2:
		var flowers := Flower.material(kind)
		flowers.set_shader_parameter("flower_head_grow",1.16)
		flowers.set_shader_parameter("flower_far",Vector4(65.0,300.0,0.65,0.42))
		flowers.set_shader_parameter("flower_swap",Vector3(48.0,16.0,1.0 if lod==0 else -1.0))
		materials.append(flowers)
	return materials

# Each patch is local X, Z and half-width along the bank.
static func flowers(root: Node3D,site: Dictionary,groups: Array,kind: String,seed_value: int,clear_z := 0.0) -> void:
	var args := preload("res://scripts/launch_args.gd").user_args()
	if "--no-flowers" in args or "--no-grass" in args: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var meshes := [Flower.mesh(kind), Flower.far_mesh(kind)]
	var materials: Array = _flowers.get(kind,[])
	if materials.is_empty(): materials = _flower_materials(kind)
	for group: Vector3 in groups:
		var transforms: Array[Transform3D] = []
		for i in 21:
			var c := Vector2(group.x+group.z*rng.randf_range(-1,1),group.y+rng.randfn()*2.6)
			var height := rng.randf_range(1.44,2.09)
			for j in rng.randi_range(4,13):
				var p := c+Vector2(rng.randfn()*1.14,rng.randfn()*0.86)
				if absf(p.y)<clear_z: continue
				var h := height*rng.randf_range(0.77,1.19)
				var turn := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-0.16,0.16))
				turn = turn.scaled(Vector3(2.15,h,2.15))
				transforms.append(Transform3D(turn,foot(site,p)-Vector3.UP*0.06))
		for lod in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[lod]
			mm.instance_count = transforms.size()
			for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
			var spikes := MultiMeshInstance3D.new()
			spikes.multimesh = mm
			spikes.material_override = materials[lod]
			spikes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if lod == 0:
				spikes.visibility_range_end = 105.0
			else:
				spikes.visibility_range_end = 680.0
				spikes.visibility_range_end_margin = 120.0
				spikes.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			root.add_child(spikes)
