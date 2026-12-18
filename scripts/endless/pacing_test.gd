extends CanvasLayer
## --pacing-test only. Same flight and rendering settings in all three modes.
## Positive IDs in the frame log are usable stretches. Negative IDs mark
## loading, a menu, lost focus or the two seconds after a switch.
const Loading = preload("res://scripts/endless/ui/loading_screen.gd")
const MODES := ["A   V-Sync", "B   V-Sync + 60", "C   60 cap, V-Sync off"]
const SETTLE_US := 2000000
var mode := 0
var _saved_cap: int
var _saved_sync: DisplayServer.VSyncMode
var _label := Label.new()
var _last := 0
var _start := 0
var _settling := true
var _waiting_for_focus := false
var _frames: Array[float] = []

func _ready() -> void:
	_saved_cap = Engine.max_fps
	_saved_sync = DisplayServer.window_get_vsync_mode()
	layer = 61
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size",16)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.025,0.044,0.065,0.85)
	bg.set_corner_radius_all(6)
	bg.set_content_margin_all(9.0)
	_label.add_theme_stylebox_override("normal",bg)
	add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.position.y = 12
	_apply()

func _exit_tree() -> void:
	Engine.max_fps = _saved_cap
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(_saved_sync)

func cycle() -> void:
	mode = (mode+1)%MODES.size()
	_apply()

func _apply() -> void:
	Engine.max_fps = 0 if mode == 0 else 60
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if mode == 2 else DisplayServer.VSYNC_ENABLED)
	_last = 0
	_waiting_for_focus = false
	_settle(Time.get_ticks_usec())
	print("Frame pacing ",MODES[mode],"  V-Sync mode ",DisplayServer.window_get_vsync_mode(),"  cap ",Engine.max_fps)

func _set_text(stats: String) -> void:
	_label.text = "F6   %s     •     %s" % [MODES[mode],stats]

func _settle(now: int) -> void:
	_frames.clear()
	_settling = true
	_start = now + SETTLE_US
	_set_text("Settling…")

func suspend() -> void:
	_last = 0
	visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED: suspend()

func sample(in_flight: bool) -> int:
	if not in_flight or Loading.current != null:
		suspend()
		return -(mode+1)
	visible = true
	if not get_window().has_focus():
		if not _waiting_for_focus: _set_text("Paused   •   Click the game to measure")
		_waiting_for_focus = true
		_last = 0
		return -(mode+1)
	_waiting_for_focus = false
	var now := Time.get_ticks_usec()
	if not _last: _settle(now)
	var ms := (now-_last)*0.001
	_last = now
	if now < _start: return -(mode+1)
	if _settling:
		_settling = false
		_set_text("Measuring…")
		_start = now
		return -(mode+1)
	_frames.append(ms)
	if now-_start >= 2000000:
		_frames.sort()
		var n := _frames.size()
		var slow := 0
		for v in _frames:
			if v > 25.0: slow += 1
		_set_text("%.0f FPS     p99 %.1f ms     >25 ms   %d" % [
			n*1000000.0/(now-_start),_frames[int(n*0.99)],slow])
		_frames.clear()
		_start = now
	return mode+1
