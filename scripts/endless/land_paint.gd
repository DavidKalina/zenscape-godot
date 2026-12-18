extends Node
## One paint page per dry mesh in LandStream, at the mesh's own level.
## Terrain generation owns the mesh. The painter borrows it for one draw,
## and hands its layer back when the stream retires that mesh.
const Pages = preload("res://scripts/endless/land_paint_pages.gd")
const Stream = preload("res://scripts/endless/land_stream.gd")
const PER_FRAME := 4

signal coverage_changed

var enabled := true
var painted := 0
var recycled := 0
var _pages := Pages.new()
var _view := SubViewport.new()
var _tiles: Array[MeshInstance3D] = []
var _material: ShaderMaterial
var _free: Array[int] = []
var _ready_pages := {} # chunk key -> {node, layer}
var _waiting := {} # key -> node, including the batch being drawn
var _busy := false
var _failed := false

func _variant(source: ShaderMaterial, mode: String) -> ShaderMaterial:
	var shader := Shader.new()
	var code := source.shader.code
	var start := code.find("\n") + 1
	shader.code = code.left(start) + "#define ZS_DRY_LAND\n#define " + mode + "\n" + code.substr(start)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for u: Dictionary in shader.get_shader_uniform_list():
		var value: Variant = source.get_shader_parameter(u.name)
		if value != null: mat.set_shader_parameter(u.name,value)
	return mat

func _ready() -> void:
	set_process(false)

func prepare(ground: ShaderMaterial) -> void:
	var began := Time.get_ticks_msec()
	_material = _variant(ground,"ZS_ISLES_CACHED")
	var painter := _variant(ground,"ZS_ISLES_BAKE")
	painter.set_shader_parameter("high_paint",0.0)
	painter.set_shader_parameter("paint_follow",0.0)
	painter.set_shader_parameter("wind_sheen",0.0)
	_view.size = Vector2i.ONE * Pages.COLUMNS * Pages.EDGE
	_view.own_world_3d = true
	_view.world_3d = World3D.new()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = Pages.COLUMNS
	camera.far = 2400.0
	camera.position = Vector3(Pages.COLUMNS*0.5,1000.0,Pages.COLUMNS*0.5)
	camera.rotation.x = -PI * 0.5
	_view.add_child(camera)
	for i in Pages.BATCH:
		var tile := MeshInstance3D.new()
		tile.material_override = painter
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_view.add_child(tile)
		_tiles.append(tile)
	add_child(_view)
	for i in Pages.CAPACITY: _free.append(i)
	# The scene doesn't process under the loading screen. Prime the
	# standing tiles here, then the regular queue feeds the same viewport.
	while not _waiting.is_empty() and not _free.is_empty():
		await _batch(Pages.BATCH)
	if _failed: return
	await RenderingServer.frame_post_draw
	print("Land paint: ",painted," tiles in ",Time.get_ticks_msec()-began," ms")
	set_process(true)

func offer(key: Vector3i, node: MeshInstance3D) -> void:
	if not _failed: _waiting[key] = node

func retire(key: Vector3i) -> void:
	_waiting.erase(key)
	if _ready_pages.has(key):
		_free.append(_ready_pages[key].layer)
		_ready_pages.erase(key)
		recycled += 1

func pending(key: Vector3i) -> bool:
	# On exhaustion the original material still covers the world.
	return enabled and _waiting.has(key) and not _free.is_empty()

func pending_count() -> int:
	return _waiting.size()

func switch(on: bool) -> void:
	if _failed: return
	enabled = on
	for key: Vector3i in _ready_pages:
		var page: Dictionary = _ready_pages[key]
		_apply(key,page.node,page.layer)
	coverage_changed.emit()

func _apply(key: Vector3i, node: MeshInstance3D, layer: int) -> void:
	node.material_override = _material if enabled else null
	if enabled:
		var s := Stream.size_of(key.x)
		node.set_instance_shader_parameter(&"paint_page",Vector4(key.y*s,key.z*s,1.0/s,layer))

func _process(_delta: float) -> void:
	if _busy or _waiting.is_empty() or _free.is_empty(): return
	await _batch(PER_FRAME)
	# A complete set of children can now replace their parent, even
	# if the plane stopped moving while the pages were being drawn.
	if enabled: coverage_changed.emit()

func _batch(limit: int) -> void:
	_busy = true
	var keys: Array[Vector3i] = []
	var nodes: Array[MeshInstance3D] = []
	var layers := PackedInt32Array()
	for key: Vector3i in _waiting:
		var node: MeshInstance3D = _waiting[key]
		var i := keys.size()
		var tile := _tiles[i]
		var s := Stream.size_of(key.x)
		# The centres of the outer texels sit just inside the mesh.
		var inset := 0.49 / Pages.EDGE
		var scale_xz := (1.0 - 2.0*inset)/s
		tile.position = Vector3(i%Pages.COLUMNS+inset,0.0,floorf(float(i)/Pages.COLUMNS)+inset)
		tile.scale = Vector3(scale_xz,1.0,scale_xz)
		tile.mesh = node.mesh
		tile.set_instance_shader_parameter(&"paint_origin",Vector2(key.y*s,key.z*s))
		keys.append(key)
		nodes.append(node)
		layers.append(_free.pop_back())
		if keys.size() >= limit or _free.is_empty(): break
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_pages.write(_view.get_texture().get_rid(),layers)
	var ok: bool = await _pages.submitted
	for i in keys.size(): _tiles[i].mesh = null
	_busy = false
	if not ok:
		push_warning("Land paint unavailable, falling back to live terrain.")
		_waiting.clear()
		switch(false)
		_failed = true
		return
	if painted == 0: _material.set_shader_parameter("land_pages",_pages.texture)
	for i in keys.size():
		var key := keys[i]
		# A jump or a fast reversal can retire and re-request a key
		# while the GPU is painting the previous mesh.
		if not is_instance_valid(nodes[i]) or _waiting.get(key) != nodes[i]:
			_free.append(layers[i])
			continue
		_waiting.erase(key)
		_ready_pages[key] = {"node":nodes[i],"layer":layers[i]}
		_apply(key,nodes[i],layers[i])
		painted += 1

func _exit_tree() -> void:
	_pages.release()
