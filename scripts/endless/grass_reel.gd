extends RefCounted
## Western Isles landscape shots (--grass-shot=N, one-based). Left/right
## change views, Space holds, I labels, T moves the sun, Enter saves a still.
const DURATION := 12.0
const FADE := 0.7
# Ground XZ, height above ground, bearing clockwise from north, pitch, vertical FOV, dolly travel.
const SHOTS := [
	[1672,1246, 1.68, -84, 7, 39, 1.25, "Broken Crown"],
	[2082,6223, 2.75, -110, -3, 39, -1.1, "Last Meadow"],
	[2476,5258, 1.65, -29, 27, 53, 1.4, "South Elbow gable"],
	[2465,2549, 2.3, 17, 13, 46, -1.0, "The Fold"],
	[3410,4302, 2.3, 34, 1, 42, 1.4, "The Strand"],
	[1839.8,4140.7, 2.55, 107, -8, 38, 0.65, "Bridge over the channel"],
	[2553,5239, 1.85, 32, 19, 42, 1.2, "South Elbow ribs"],
	[1108,2440, 2.2, 68, 2, 36, -1.5, "West Ridge"],
	[2064,716, 2.25, 93, 1, 36, 1.0, "North Tip"],
	[3446,1038, 2.95, -37, -10, 36, -0.55, "East Bluff"],
	[1764,1240, 2.85, -86, 5, 35, 0.85, "Broken Crown · east breach"],
	[2852,1707, 2.2, 191, 10, 41, -1.25, "Saddle Bridge"],
	[2496,2700, 2.65, 4, 10, 42, 1.2, "The Fold · south approach"],
	[2388,3439, 1.8, 4, -4, 28, -0.9, "Summit · looking north"],
	[2226,4149, 2.65, -85, -6, 37, 1.1, "Split · east bank"],
	[3390,4221, 2.4, 8, 3, 34, -1.15, "The Strand · meadow"],
	[3200,4900, 2.15, -41, -6, 40, 1.0, "South Weave"],
	[2104,5997, 2.6, 4, -5, 31, -0.85, "Last Meadow · north shore"],
	[2473,6666, 2.45, 157, 5, 28, 1.0, "Tidal Abbey · across the bay"],
	[2512,6955, 2.2, 86, 19, 51, -1.0, "Tidal Abbey · west arch"],
]

var index := 0
var elapsed := 0.0
var held := false
var _cut := 0
var _settling := true
var _fade := ColorRect.new()
var _caption := Label.new()

func start() -> Vector2:
	for arg: String in preload("res://scripts/launch_args.gd").user_args():
		if arg.begins_with("--grass-shot="):
			index = clampi(arg.get_slice("=",1).to_int()-1,0,SHOTS.size()-1)
	return Vector2(SHOTS[index][0],SHOTS[index][1])

func begin(game: Node) -> void:
	game.plane_figure.hide()
	for layer: CanvasLayer in game.find_children("*","CanvasLayer",true,false):
		if layer.name != "LookGrade": layer.hide()
	var curtain := CanvasLayer.new()
	curtain.layer = 120
	game.add_child(curtain)
	curtain.add_child(_caption)
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_caption.offset_left = 26
	_caption.offset_top = -56
	_caption.add_theme_font_size_override("font_size",19)
	_caption.add_theme_constant_override("outline_size",6)
	_caption.add_theme_color_override("font_outline_color",Color(0,0,0,0.65))
	_caption.hide()
	curtain.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = 4.0
	lens.dof_blur_near_transition = 3.0
	lens.dof_blur_amount = 0.22
	game.camera.attributes = lens
	game.camera.near = 0.04
	_title()
	_place(game)

func _title() -> void:
	_caption.text = "%02d  /  %02d     %s" % [index+1,SHOTS.size(),SHOTS[index][7]]

func handle(game: Node,event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_ESCAPE: game.get_tree().quit()
		KEY_SPACE: held = not held
		KEY_I: _caption.visible = not _caption.visible
		KEY_T:
			if game.look != null: game.look.next_hour()
		KEY_RIGHT: _cut = 1
		KEY_LEFT: _cut = -1
		KEY_ENTER, KEY_KP_ENTER:
			if _fade.color.a > 0.0: return
			var captioned := _caption.visible
			if captioned:
				_caption.hide()
				await RenderingServer.frame_post_draw
			game.photo.save_frame()
			_caption.visible = captioned
			if game.photo.last_error.is_empty():
				print("Saved ",ProjectSettings.globalize_path(game.photo.last_path))
			else: push_warning(game.photo.last_error)

func step(game: Node,delta: float) -> void:
	if _cut != 0:
		if _fade.color.a < 1.0:
			_fade.color.a = minf(1.0,_fade.color.a+delta/FADE)
			return
		index = posmod(index+_cut,SHOTS.size())
		_title()
		elapsed = 0.0
		_cut = 0
		_settling = true
		_place(game)
		var eye: Vector3 = game.camera.global_position
		game.placed.prime(eye)
		if game.grass != null and game.grass.enabled:
			game.grass.prime(eye,-game.camera.global_basis.z)
		return
	if _settling:
		if not game.land.settled(): return
		# Wait for nearby kit pieces in the shot before fading in.
		for handle in ["park/south_elbow","park/tidal_keep","park/strand_remnants"]:
			var ruin: Node3D = game.placed.node_of(handle)
			if ruin == null or ruin.has_meta("solid"): continue
			var focus := ruin.global_position+Vector3.UP*24.0
			if game.camera.global_position.distance_to(focus)<200.0 or game.camera.is_position_in_frustum(focus):
				return
		_settling = false
	_fade.color.a = maxf(0.0,_fade.color.a-delta/FADE)
	if held: return
	elapsed += delta
	_place(game)
	if elapsed >= DURATION: _cut = 1

func _place(game: Node) -> void:
	var shot: Array = SHOTS[index]
	var t := smoothstep(0.0,DURATION,elapsed)-0.5
	var yaw := deg_to_rad(float(shot[3]))
	var side := Vector2(cos(yaw),sin(yaw))
	var p := Vector2(shot[0],shot[1])+side*float(shot[6])*t
	var camera: Camera3D = game.camera
	camera.global_position = Vector3(p.x,game.field.height(shot[0],shot[1])+shot[2],p.y)
	camera.rotation = Vector3(deg_to_rad(float(shot[4])),-yaw+deg_to_rad(3.0)*t,0)
	camera.fov = shot[5]
