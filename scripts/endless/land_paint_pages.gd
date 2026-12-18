extends RefCounted
## Render-thread storage for dry land paint. A layer belongs to one chunk
## until it leaves the stream. No viewport readback or per-tile allocation.
const EDGE := 128
# Fixed 85 MiB including mips. Leave room for both generations in a
# quadtree swap at the longer draw distance.
const CAPACITY := 512
const MIPS := 4
const COLUMNS := 4
const BATCH := COLUMNS*COLUMNS
# TEXTURE_SLICE_2D_ARRAY, as for the sea FFT.
const ARRAY_SLICE := 3 as RenderingDevice.TextureSliceType

signal submitted(ok: bool)
var texture := Texture2DArrayRD.new()
var _rd := RenderingServer.get_rendering_device()
var _shader := RID()
var _pipeline := RID()
var _sampler := RID()
var _array := RID()
var _views: Array[RID] = []
var _set := RID()
var _source := RID()

func _allocate() -> bool:
	var file: RDShaderFile = load("res://shaders/land_paint_pages.glsl")
	if file == null or not file.get_spirv().compile_error_compute.is_empty(): return false
	_shader = _rd.shader_create_from_spirv(file.get_spirv())
	if not _shader.is_valid(): return false
	_pipeline = _rd.compute_pipeline_create(_shader)
	_sampler = _rd.sampler_create(RDSamplerState.new())
	if not _pipeline.is_valid() or not _sampler.is_valid(): return false
	var fmt := RDTextureFormat.new()
	fmt.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	fmt.width = EDGE
	fmt.height = EDGE
	fmt.array_layers = CAPACITY
	fmt.mipmaps = MIPS
	fmt.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	fmt.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	if not _rd.texture_is_format_supported_for_usage(fmt.format,fmt.usage_bits): return false
	_array = _rd.texture_create(fmt,RDTextureView.new())
	if not _array.is_valid(): return false
	for m in MIPS:
		var view := _rd.texture_create_shared_from_slice(RDTextureView.new(),_array,0,m,1,ARRAY_SLICE)
		if not view.is_valid(): return false
		_views.append(view)
	texture.texture_rd_rid = _array
	return true

func _bind(source: RID) -> void:
	if _set.is_valid() and _rd.uniform_set_is_valid(_set):
		if _source == source: return
		_rd.free_rid(_set)
	_source = source
	var input := RDUniform.new()
	input.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	input.binding = 0
	input.add_id(_sampler)
	input.add_id(source)
	var bindings: Array[RDUniform] = [input]
	for m in MIPS:
		var image := RDUniform.new()
		image.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		image.binding = m+1
		image.add_id(_views[m])
		bindings.append(image)
	_set = _rd.uniform_set_create(bindings,_shader,0)

func write(view: RID, layers: PackedInt32Array) -> void:
	RenderingServer.call_on_render_thread(_submit.bind(view,layers))

func _submit(view: RID, layers: PackedInt32Array) -> void:
	var source := RenderingServer.texture_get_rd_texture(view)
	if not source.is_valid() or (not _array.is_valid() and not _allocate()):
		submitted.emit.call_deferred(false)
		return
	_bind(source)
	if not _set.is_valid():
		submitted.emit.call_deferred(false)
		return
	var count := layers.size()
	layers.resize(BATCH)
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list,_pipeline)
	_rd.compute_list_bind_uniform_set(list,_set,0)
	_rd.compute_list_set_push_constant(list,layers.to_byte_array(),BATCH*4)
	_rd.compute_list_dispatch(list,EDGE/8,EDGE/8,count)
	_rd.compute_list_end()
	# The next draw on this device is ordered after the write. No GPU wait.
	submitted.emit.call_deferred(true)

func release() -> void:
	RenderingServer.call_on_render_thread(_free)

func _free() -> void:
	texture.texture_rd_rid = RID()
	if _set.is_valid() and _rd.uniform_set_is_valid(_set): _rd.free_rid(_set)
	for view in _views: _rd.free_rid(view)
	for rid: RID in [_array,_sampler,_pipeline,_shader]:
		if rid.is_valid(): _rd.free_rid(rid)
