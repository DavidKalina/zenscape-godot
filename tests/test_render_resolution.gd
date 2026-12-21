extends SceneTree
## The 3D render resolution cap (scripts/render_resolution.gd): a tall window
## is drawn at the cap's lines and scaled up, a short one at its own; Native
## never scales; a discrete GPU draws at full resolution and anything else at
## 1080 lines, whatever cap an old look.cfg still holds.
const RenderResolution = preload("res://scripts/render_resolution.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(2880,1800)
	root.add_child(view)
	await process_frame
	RenderResolution.apply(view,1080)
	check(is_equal_approx(view.scaling_3d_scale,0.6), "A Retina 1800-line window draws its 3D at 1080 lines (%s)" % view.scaling_3d_scale)
	check(view.scaling_3d_mode in [Viewport.SCALING_3D_MODE_FSR,Viewport.SCALING_3D_MODE_METALFX_SPATIAL], "It scales up spatially, never temporally")
	RenderResolution.apply(view,0)
	check(view.scaling_3d_scale == 1.0, "Native draws at the window's own resolution")
	view.size = Vector2i(1280,720)
	RenderResolution.apply(view,1080)
	check(view.scaling_3d_scale == 1.0, "A window under the cap is never scaled")
	view.size = Vector2i(2880,1800)
	RenderResolution.preset_lines = 900
	RenderResolution.apply(view,1080)
	check(is_equal_approx(view.scaling_3d_scale,0.5), "A preset's lines win over the cap (%s)" % view.scaling_3d_scale)
	RenderResolution.preset_lines = 0
	RenderResolution.apply(view,1080)
	check(view.scaling_3d_scale == 1.0, "Full (0 lines) has no cap (%s)" % view.scaling_3d_scale)
	RenderResolution.preset_lines = -1
	check(RenderResolution.default_cap(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU) == 0, "A discrete GPU draws at full resolution")
	check(RenderResolution.default_cap(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU) == 1080, "An integrated GPU (Apple's too) draws at 1080 lines")
	view.queue_free()
	await process_frame
	print("PASS: render resolution" if failures == 0 else "FAIL: render resolution (%d)" % failures)
	quit(1 if failures else 0)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
