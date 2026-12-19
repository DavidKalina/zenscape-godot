extends "res://tools/harness/drive.gd"
## Driven by tools/flight_scale.py in both checkouts. Hold flight physics,
## not the game loop. Setting study.replay would suppress spectators.

class Route extends Node:
	var poses: Array[Transform3D] = []
	var lenses := PackedFloat32Array()
	var record := false
	var index := -1
	var steps := 0
	var valid := true
	var motion := Vector3.ZERO

	func _process(_delta: float) -> void:
		# Near-miss hit stops last real milliseconds. Keep the next
		# simulation step identical even when frames cost different amounts.
		Engine.time_scale = 1.0

	func holding() -> bool:
		return true

	func apply_motion(plane: RefCounted) -> void:
		plane.speed = motion.x
		plane.heading = motion.y
		plane.pitch = motion.z
		plane.velocity = plane.forward()*plane.speed

	func step(delta: float, game: Node) -> void:
		if index < 0: return
		# Contacts and near misses can still change speed while flight
		# physics is held. Feed identical velocity to predictive streaming.
		apply_motion(game.plane)
		var camera: Camera3D = game.camera
		# Use the first pass's actual chase camera, including its terrain
		# avoidance, on every pass. The flight CSV didn't record a camera.
		if record:
			poses.append(camera.global_transform)
			lenses.append(camera.fov)
		else:
			camera.global_transform = poses[index]
			camera.fov = lenses[index]
		valid = valid and steps == index and is_equal_approx(delta,1.0/60.0) and camera.is_current()
		steps += 1


func drive() -> void:
	var screen := Vector2i(arg_int("width"),arg_int("height"))
	if not _headless():
		# A decorated 1440p window can lose rows to the taskbar on Windows.
		root.borderless = true
		root.position = Vector2i.ZERO
		root.size = screen
	var track := FileAccess.open(str(arg("track")),FileAccess.READ)
	var positions := PackedVector3Array()
	var motion := PackedVector3Array()
	while not track.eof_reached():
		var r := track.get_csv_line()
		if r.size() != 6: continue
		positions.append(Vector3(float(r[0]),float(r[1]),float(r[2])))
		motion.append(Vector3(float(r[3]),float(r[4]),float(r[5])))
	track.close()
	var start := arg_int("measure")
	if not check(start > 0 and positions.size() == arg_int("count"),"route loaded"): return
	var route := Route.new()
	route.process_priority = 10000
	root.add_child(route)
	route.record = flag("record-camera")
	var path := str(arg("poses"))
	if not route.record:
		var file := FileAccess.open(path,FileAccess.READ)
		route.poses.assign(file.get_var())
		route.lenses = file.get_var()
		file.close()
		if not check(route.poses.size() == positions.size() and route.lenses.size() == positions.size(),"camera loaded"): return
	if await open("studies/endless_flight.tscn") < 0: return
	if not check(ClassDB.class_exists("ZenScapeTerrainKernels"),"native kernels loaded"): return
	if not check(study.stage == null and study.replay == null and study.beats == null,"normal flight"): return
	study.beats = route
	study._launch(positions[0],motion[0].y)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not await drawing("flight replay",10000): return
	var scale := arg_float("render-scale")
	if not _headless():
		note("%s, %s, %s" % [RenderingServer.get_video_adapter_name(),root.size,root.get_visible_rect().size])
		if not check(root.size == screen and Vector2i(root.get_visible_rect().size) == screen,"requested output size"): return
		if not check(Engine.max_fps == 0 and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,"uncapped"): return
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var drawn := 0
	for i in positions.size():
		# FrameLog's first tick establishes its origin. Start one tick
		# early so the first CSV row is the first measured pose.
		if i == start-1:
			FrameLog.begin(PackedStringArray(["--frame-log="+str(arg("output"))]))
			if not check(FrameLog.on,"frame log open"): return
		if i == start: drawn = Engine.get_frames_drawn()
		route.index = i
		study.plane.position = positions[i]
		route.motion = motion[i]
		route.apply_motion(study.plane)
		await frames(1)
		if not is_equal_approx(root.scaling_3d_scale,scale) or study.plane.position.distance_to(positions[i]) > 0.01:
			check(false,"scale or position changed","frame %d, scale %s, position %s" % [i,root.scaling_3d_scale,study.plane.position])
			return
		if not _headless() and (root.size != screen or not DisplayServer.window_can_draw()):
			check(false,"window resized or hidden","frame %d" % i)
			return
	FrameLog.stop()
	if not check(route.valid and route.steps == positions.size(),"one camera pose per fixed simulation tick"): return
	if not _headless():
		check(Engine.get_frames_drawn()-drawn >= positions.size()-start-1,"renderer kept drawing")
	if route.record:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_var(route.poses)
		file.store_var(route.lenses)
		file.close()
	result("samples",positions.size()-start)
