extends "res://scripts/cloud_volume_effect.gd"
## The endless flight's clouds on the camera's compositor: the isles'
## cloud volume passes (scripts/cloud_volume_effect.gd: weather, ceiling,
## shade, march, then the temporal resolve) with the endless field's march
## (shaders/endless_cloud_march.glsl) compiled in place of the isles'. The
## bindings and parameter block are the same, so nothing else changes.

const MARCH := preload("res://shaders/cloud_volume_march.glsl")
const ENDLESS_MARCH := preload("res://shaders/endless_cloud_march.glsl")

const RESOLVE := preload("res://shaders/cloud_volume_resolve.glsl")
const ENDLESS_RESOLVE := preload("res://shaders/endless_cloud_resolve.glsl")

## GPU target for weather, shade, march and resolve, excluding the transparent
## composite. A zero budget or a fixed resolution skips the timing feedback.
var budget_ms := 2.0
var timing := false
var _preferred := 0
var _missing := 0
var _samples := 0
var _total := 0.0
var _march := 0.0

## Keep the half-size allocation and full-size history through changes. Only
## the dispatch and the region the resolve reads shrink. With no GPU timer,
## keep at least 450 lines of cloud samples before using the coarser grid.
func prepare_march(render_size: Vector2i, requested: int) -> int:
	resize(render_size,requested)
	if budget_ms <= 0.0 or requested != 2: return requested
	var stride := _preferred
	if stride == 0: stride = 3 if full_size.y >= 1350 else 2
	if full_size.y < 1080: stride = 2
	size = Vector2i(ceili(full_size.x/float(stride)),ceili(full_size.y/float(stride)))
	return stride

func _render_callback(kind: int, data: RenderData) -> void:
	# Read completed frames only. Every third frame samples both phases of
	# the shadow update and all eight weather slices.
	var adaptive := budget_ms > 0.0 and scale == 2 and full_size.y >= 1080
	if (timing or adaptive) and runs%3 == 0 and runs > 0:
		_read_budget()
	super(kind,data)

func _read_budget() -> void:
	var start := -1
	var shade := -1
	var march := -1
	for i in _rd.get_captured_timestamps_count():
		match _rd.get_captured_timestamp_name(i):
			"Cloud volume": start = _rd.get_captured_timestamp_gpu_time(i)
			"Cloud shade done": shade = _rd.get_captured_timestamp_gpu_time(i)
			"Cloud march done": march = _rd.get_captured_timestamp_gpu_time(i)
			"Cloud volume done":
				var end := _rd.get_captured_timestamp_gpu_time(i)
				if start >= 0 and shade >= start and march > shade and end >= march:
					_missing = 0
					_record_cost((end-start)/1e6,(march-shade)/1e6)
					return
				break
	_missing += 1
	if _missing == 16:
		_preferred = 0
		_clear_costs()
		if timing: print("Cloud GPU timestamps unavailable. Using resolution fallback.")

func _record_cost(total_ms: float, march_ms: float) -> void:
	_total += total_ms
	_march += march_ms
	_samples += 1
	if _samples < 16: return
	# Going from 3x3 back to 2x2 costs up to 9/4 as many marches. Require
	# headroom for that increase so a steady view doesn't keep switching.
	var limit := budget_ms*_samples
	if timing:
		print("Cloud GPU volume %.2f ms, march %.2f ms, grid %s, render %s" % [
			_total/_samples,_march/_samples,size,full_size])
	if limit > 0.0 and scale == 2 and full_size.y >= 1080:
		if _total > limit:
			_preferred = 3
		elif _total+1.25*_march < limit*0.9:
			_preferred = 2
	_clear_costs()

func _clear_costs() -> void:
	_samples = 0
	_total = 0.0
	_march = 0.0

func _init() -> void:
	super()
	# Each layer sampled at its own field's points (LAYER_PHASE).
	layer_phase = true

func _compile(file: RDShaderFile) -> RID:
	if file == RESOLVE: return super._compile(ENDLESS_RESOLVE)
	return super._compile(ENDLESS_MARCH if file == MARCH else file)
