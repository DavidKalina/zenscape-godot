extends CanvasLayer
## Optional comparison over the streaming painter. Switch only the material,
## keeping the cache warm in both modes for the same terrain workload.
var _paint: Node
var _label: Label
var baked: bool:
	get: return _paint.enabled
var held := false

func prepare(painter: Node) -> void:
	_paint = painter
	layer = 60
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size",16)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.025,0.044,0.065,0.82)
	bg.set_corner_radius_all(6)
	bg.set_content_margin_all(10.0)
	_label.add_theme_stylebox_override("normal",bg)
	add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.position.y = 14
	_reset()
	set_process(true)

func toggle() -> void:
	_paint.switch(not baked)
	_reset()

func hold_view() -> void:
	held = not held
	_reset(true)

# Whole viewport, median of the last batch in each mode. Discard the first
# frames after a switch (pipeline creation and delayed GPU timestamps).
var _readings := ["—","—"]
var _times := Vector2.ZERO
var _resolution: Vector2
var _frames: Array[float] = []
var _gpu: Array[float] = []
var _skip := 0
var _last := 0

func _reset(clear_pair := false) -> void:
	var size := get_viewport().get_visible_rect().size * get_viewport().scaling_3d_scale
	if size != _resolution or clear_pair:
		_resolution = size
		_times = Vector2.ZERO
		_readings = ["—","—"]
	_frames.clear()
	_gpu.clear()
	_skip = 12
	_last = Time.get_ticks_usec()
	_display()

func _process(_dt: float) -> void:
	if get_viewport().get_visible_rect().size * get_viewport().scaling_3d_scale != _resolution:
		_reset()
		return
	var now := Time.get_ticks_usec()
	var wall := (now-_last)*0.001
	_last = now
	if _skip > 0:
		_skip -= 1
		return
	_frames.append(wall)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if gpu > 0.0: _gpu.append(gpu)
	if _frames.size() < 30: return
	_frames.sort()
	_gpu.sort()
	var ms := _frames[_frames.size()/2]
	var reading := "%.1f ms" % ms
	if _gpu.size() >= 15: reading += "  GPU %.1f ms" % _gpu[_gpu.size()/2]
	_readings[int(baked)] = reading
	_times[int(baked)] = ms
	_frames.clear()
	_gpu.clear()
	_display()

func _display() -> void:
	var waiting: int = _paint.pending_count()
	var delta := ""
	if held and _times.x > 0 and _times.y > 0:
		delta = "     •     %+.1f ms" % (_times.y - _times.x)
	_label.text = "F4   %s     •     F5   %s     •     %d%% 3D%s\nFrame     Live   %s     |     Baked   %s%s" % [
		"BAKED" if baked else "LIVE","Resume" if held else "Hold view",
		roundi(get_viewport().scaling_3d_scale*100.0),"     Painting %d" % waiting if waiting > 0 else "",
		_readings[0],_readings[1],delta]
