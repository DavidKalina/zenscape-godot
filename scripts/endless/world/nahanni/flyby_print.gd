extends RefCounted
## Start reading the selected slot before the recorder reuses it. The result
## and encoder belong to this shot, even if an arch replaces the approach.
var image: Image
var png := PackedByteArray()
var _frame: Texture2D
var _task := -1

func _init(frame: Texture2D) -> void:
	_frame = frame
	RenderingServer.call_on_render_thread(_read.bind(frame.get_rid()))

func _read(texture: RID) -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd != null:
		var rid := RenderingServer.texture_get_rd_texture(texture)
		if rid.is_valid():
			var fmt := rd.texture_get_format(rid)
			if fmt.format in [RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB]:
				var callback := _pixels.bind(fmt.width,fmt.height)
				if rd.texture_get_data_async(rid,0,callback) == OK: return
	_prepare.call_deferred(null)

func _pixels(bytes: PackedByteArray, width: int, height: int) -> void:
	var result: Image
	if bytes.size() == width*height*4:
		result = Image.create_from_data(width,height,false,Image.FORMAT_RGBA8,bytes)
	_prepare.call_deferred(result)

func _prepare(result: Image) -> void:
	if _frame == null: return
	image = result if result != null else _frame.get_image()
	_frame = null
	if image != null and not image.is_empty():
		_task = WorkerThreadPool.add_task(_encode,false,"Flyby photo PNG")

func _encode() -> void:
	png = image.save_png_to_buffer()

# Normally the photo has 1.15 seconds to finish. Only an early handover
# needs to read the frame synchronously. Discarding a shot skips that read.
func finish(keep: bool) -> void:
	if keep and _frame != null: image = _frame.get_image()
	_frame = null
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
