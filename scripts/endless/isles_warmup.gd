extends Node3D
## One draw under the loading screen. Use the actual meshes and materials
## so the renderer sees the same vertex layouts, shaders and target as in flight.

func prepare(game: Node3D, pacing_test := false) -> void:
	position.z = -4.0
	if pacing_test:
		_spruce(game.trees.sprites)
		# Traffic uses a different plane mesh and material from the player.
		if game.traffic != null and not game.traffic.planes.is_empty():
			_sample(game.traffic.planes[0].body)
	_sample(game.coast._sock)
	_sample(game.coast.get_node_or_null("MeadowFall"))
	_sample(game.placed.node_of("park/fold_piers"))
	_arch_plants(game.placed.node_of("park/fold_arch"))
	if game.isle_bridges != null and game.isle_bridges.spans.has("fold"):
		var keeper = game.isle_bridges.spans.fold.keeper
		keeper.ready_camera()
		_sample(keeper.visitor)
	if game.park_people != null:
		# Draw the patch without starting a recording or changing the HUD.
		var circle: TextureRect = game.park_people.window.view.circle
		var patch := TextureRect.new()
		patch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		patch.size = Vector2(16,8)
		patch.texture = circle.texture
		patch.material = circle.material
		patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(patch)
	if game.water != null:
		# A disposable emitter keeps the real plume, wake and sounds idle.
		var spray: GPUParticles3D = game.water._emitter(2,0.5,0,false)
		spray.reparent(self,false)
		spray.process_mode = Node.PROCESS_MODE_ALWAYS
		spray.process_material.set_shader_parameter("rate",1.0)
		spray.process_material.set_shader_parameter("water_y",-10000.0)
		spray.draw_pass_1.material.set_shader_parameter("opacity",0.0)
		spray.emitting = true

# LandTrees draws the distant crowns on coloured, instanced quads. All
# variants use the same shader. Place one inside the distant tree band.
func _spruce(sprites: Node) -> void:
	if sprites == null or sprites.materials.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sprites.quad
	mm.instance_count = 1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	mm.set_instance_color(0,Color.WHITE)
	var proxy := MultiMeshInstance3D.new()
	proxy.multimesh = mm
	proxy.material_override = sprites.materials[0]
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	proxy.position.z = -300.0
	add_child(proxy)

# The real objects can be hidden, distant or outside the camera. Tiny
# stand-ins use the same geometry without moving anything in the world.
func _sample(source: Node) -> void:
	if source == null: return
	for part: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		if part.mesh == null or part.mesh.get_surface_count() == 0: continue
		var proxy := MeshInstance3D.new()
		proxy.mesh = part.mesh
		proxy.material_override = part.material_override
		for i in part.get_surface_override_material_count():
			var mat := part.get_surface_override_material(i)
			if mat != null: proxy.set_surface_override_material(i,mat)
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box := part.mesh.get_aabb()
		proxy.scale = Vector3.ONE*0.1/maxf(0.1,box.get_longest_axis_size())
		proxy.position = -box.get_center()*proxy.scale
		add_child(proxy)

# The arch has its own instanced flowers, ferns and grass. Sample one
# instance per mesh, including the transparent pass at the edge of its range.
func _arch_plants(arch: Node3D) -> void:
	if arch == null: return
	var seen := {}
	for batch in arch.get_children():
		if not batch is MultiMeshInstance3D: continue
		var mesh: Mesh = batch.multimesh.mesh
		if seen.has(mesh): continue
		seen[mesh] = true
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 1
		mm.set_instance_transform(0,Transform3D.IDENTITY)
		var proxy := MultiMeshInstance3D.new()
		proxy.multimesh = mm
		proxy.material_override = batch.material_override
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		proxy.scale = Vector3.ONE*0.05
		if batch.visibility_range_end_margin > 0.0:
			proxy.visibility_range_fade_mode = batch.visibility_range_fade_mode
			proxy.visibility_range_end = 4.5
			proxy.visibility_range_end_margin = 1.5
		add_child(proxy)
