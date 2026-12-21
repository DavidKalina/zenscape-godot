extends RefCounted
## The 3D world's render resolution: drawn at no more than the chosen height
## and scaled up to the window,
## the HUD and menus staying sharp at the window's own size. A Retina window
## of 1440×900 is 2880×1800 pixels, four times a 1080p screen's worth of
## cloud sea (shaders/sky_sea.gdshader) and peaks to shade; capped, it costs
## what a 1080p one does. Upscaled by MetalFX on Metal, else FSR, both spatial
## so the drifting cloud and the wind in the grass never ghost. A discrete
## GPU draws at the window's own resolution and anything else (integrated,
## Apple's) at 1080 lines (`default_cap`); the player's own choice is
## Settings > 3D resolution (`scale_override`). (look.cfg [display] max_lines,
## the cut Settings dialog's, is no longer read: nothing on screen could
## change it, and it held the Full preset down.)
## Every scene draws at the cap from boot: the RenderCap autoload
## (scripts/render_resolution_boot.gd) attaches the root window.

const DEFAULT_CAP := 1080

## The most lines high: none on a discrete GPU, full fidelity for the cards
## that can carry it; 1080 lines on anything else.
static func default_cap(device_type := RenderingServer.get_video_adapter_type()) -> int:
	return 0 if device_type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else DEFAULT_CAP

## Draws `viewport`'s 3D at the cap now and whenever it is resized.
static func attach(viewport: Viewport) -> void:
	var update := func() -> void: apply(viewport,default_cap())
	viewport.size_changed.connect(update)
	update.call()

## A scale that wins over the cap while above 0: --render-scale=X (0.5..1),
## or set at run time (endless flight's F2). --render-upscale=fsr2 (temporal)
## or bilinear in place of FSR.
static var scale_override := -1.0
## The scale a Native draw (cap 0) takes, upscaled by FSR: a scene that wants
## its 3D drawn under the window's resolution even at the player's Native
## sets it while it runs (endless flight, NATIVE_3D) and puts it back.
static var native_scale := 1.0
## A graphics preset's height (scripts/graphics_preset.gd) in place of the
## cap: 0 draws Native (Full), under 0 no preset is in force. A scale (F2,
## --render-scale) still wins over it.
static var preset_lines := -1
## The scale `apply` last gave the root window: the player's own, which
## dynamic resolution (scripts/endless/dynamic_resolution.gd) draws under.
static var applied := 1.0

static func apply(viewport: Viewport, cap: int) -> void:
	# In pixels: a Retina window's visible rect is in points, half its pixels.
	var height := float((viewport as Window).size.y if viewport is Window else (viewport as SubViewport).size.y)
	if preset_lines >= 0: cap = preset_lines
	var scale := native_scale if cap <= 0 else (1.0 if height <= cap else cap/height)
	var mode := Viewport.SCALING_3D_MODE_METALFX_SPATIAL if RenderingServer.get_current_rendering_driver_name() == "metal" else Viewport.SCALING_3D_MODE_FSR
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--render-scale=") and scale_override < 0.0: scale_override = clampf(float(a.get_slice("=",1)),0.5,1.0)
		elif a == "--render-upscale=fsr2": mode = Viewport.SCALING_3D_MODE_FSR2
		elif a == "--render-upscale=bilinear": mode = Viewport.SCALING_3D_MODE_BILINEAR
	if scale_override > 0.0: scale = scale_override
	viewport.scaling_3d_mode = mode
	viewport.scaling_3d_scale = scale
	if viewport is Window: applied = scale
