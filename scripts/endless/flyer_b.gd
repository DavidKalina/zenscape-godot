extends RefCounted
## Gouache study. The original leaves show through between broader sprays.
const Growth = preload("res://scripts/ruin_growth.gd")
const Paint = preload("res://shaders/flyer_b.gdshader")

static func dress(model: Node3D, id: StringName) -> void:
	var stone := ShaderMaterial.new()
	stone.shader = Paint
	var source: ShaderMaterial = model.get_node("Mesh").material_override
	for key in ["baked_colour", "baked_normal","stone_tile_mask","stone_tile_normal"]:
		stone.set_shader_parameter(key,source.get_shader_parameter(key))
	stone.set_shader_parameter("stone_tile",1.0)
	stone.set_shader_parameter("stone_tile_size",3.4)
	stone.set_shader_parameter("stone_tile_bump",0.48)
	stone.set_shader_parameter("stone_tile_tone",0.22)
	for part in ["Mesh","Far"]:
		model.get_node(part).material_override = stone
	var ivy: MeshInstance3D = model.get_node("Ivy")
	var leaves: ShaderMaterial = ivy.material_override.duplicate()
	leaves.set_shader_parameter("root_shade",Vector3(0.64,0.84,1.15))
	leaves.set_shader_parameter("tip_lift",Vector3(1.48,1.25,0.76))
	leaves.set_shader_parameter("fill",7.5)
	ivy.material_override = leaves
	var faces := Growth.Faces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 191
	var pair := id == &"flyer_pair_a"
	_rib(faces,rng,17.0 if pair else 11.0,3.2,8.3 if pair else 7.8)
	if pair: _rib(faces,rng,17.0,9.5,12.5)
	var spray := MeshInstance3D.new()
	spray.name = "Sprays"
	var mesh := ArrayMesh.new()
	Growth.add_surface(mesh,faces)
	spray.mesh = mesh
	spray.material_override = leaves
	spray.visibility_range_end = ivy.visibility_range_end
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(spray)

# Trace the outer edge of the flyer's elliptical coping.
static func _rib(f: Growth.Faces, rng: RandomNumberGenerator, half: float, spring: float, rise: float) -> void:
	var span := 2.0*half-1.0
	var count := int(span*6)
	for i in count:
		var t := lerpf(0.27,1.50,i/float(count))
		var ray := Vector2(-cos(t),sin(t))
		var up := (ray*Vector2(rise,span)).normalized()
		var p := Vector2(half,spring)+ray*Vector2(span,rise)+up*1.64
		var drift := Vector3(up.y,-up.x,0.0)
		for side: int in [-1,1]:
			var edge := Vector3(p.x,p.y,side*1.1)
			var lush := sin(0.85*p.x+side+spring)*0.38+sin(1.9*p.x)*0.19+0.54
			# Thin sweeps of straw with intermittent golden seed heads.
			var at := edge-Vector3.BACK*side*rng.randf_range(0.1,1.9)
			var wind := Growth.attrs(at.y,0.6,Vector3.ZERO,1.0,0.32,rng.randf(),true)
			for j in 4:
				var base := at+Vector3.BACK*rng.randf_range(-0.15,0.15)-Vector3.UP*0.04
				var end := base+Vector3.UP*rng.randf_range(0.3,0.71)+drift*rng.randf_range(0.31,0.7)
				var w := drift*0.06
				var gold := Color("c49c38") if j == 0 else Color("79812b")
				Growth.emit(f,[base-w,base+w,end],Vector3.UP,gold.srgb_to_linear(),wind)
			if lush < rng.randf_range(0.37,0.78): continue
			var depth := rng.randf_range(0.42,1.72)*lush
			if rng.randf() < 0.11: depth += 1.65
			_trail(f,rng,edge,side,depth)

static func _trail(f: Growth.Faces, rng: RandomNumberGenerator, edge: Vector3, side: int, depth: float) -> void:
	var out := Vector3.BACK*side
	var wind := Growth.attrs(edge.y+0.14,depth,out,0.26,0.35,rng.randf())
	var turn := rng.randf_range(-0.24,0.24)
	var d := 0.0
	while d < depth:
		var r := rng.randf_range(0.25,0.48)*lerpf(1.0,0.32,d/depth)
		var offset := turn*d+sin(d*7.0)*0.10
		var base := edge+Vector3.UP*(0.14-d)+Vector3.RIGHT*offset+out*(0.12+turn*0.4)
		var axis := (Vector3.DOWN+Vector3.RIGHT*rng.randf_range(-0.76,0.76)+out*0.36).normalized()*r
		var w := axis.cross(out)*0.56
		var nose := base+axis
		var keel := base+axis*0.44+out*r*0.14
		var top := base-axis*0.12
		var pigment := Color("275438").lerp(Color("889626"),rng.randf()).srgb_to_linear()
		if d < 0.25: pigment = Color("3c6226").lerp(Color("87942f"),rng.randf()).srgb_to_linear()
		for s: int in [-1,1]:
			var tip := base+w*s*0.67-axis*0.09
			var rim := base+w*s+axis*0.36
			var normal := (out+Vector3.UP*0.65+w*s).normalized()
			var colour := pigment*(1.0 if s > 0 else 0.7)
			Growth.emit(f,[top,tip,rim,keel],normal,colour,wind)
			Growth.emit(f,[keel,rim,nose],normal,colour,wind)
		d += r*0.64
