extends "res://tools/harness/drive.gd"
## Both checkouts use this driver. Holding plane physics through beats
## leaves the normal game, spectators and streaming running.

const PlacedList = preload("res://scripts/endless/placed_list.gd")
const Layout = preload("res://scripts/layout_overrides.gd")
const HZ := 60.0 # Interpolation knots per second, independent of render rate.

class Route extends Node:
	var times := PackedFloat64Array()
	var poses: Array[Transform3D] = []
	var lenses := PackedFloat32Array()
	var record := false
	var seconds := -1.0
	var cursor := 0
	var steps := 0
	var valid := true
	var motion := Vector3.ZERO

	func _process(_delta: float) -> void:
		# A near-miss hit stop must not slow the recorded route.
		Engine.time_scale = 1.0

	func holding() -> bool:
		return true

	func apply_motion(plane: RefCounted) -> void:
		plane.speed = motion.x
		plane.heading = motion.y
		plane.pitch = motion.z
		plane.velocity = plane.forward()*plane.speed

	func step(_delta: float, game: Node) -> void:
		# Contacts can change speed even when flight physics is held.
		apply_motion(game.plane)
		if seconds < 0.0: return
		var camera: Camera3D = game.camera
		if record:
			times.append(seconds)
			poses.append(camera.global_transform)
			lenses.append(camera.fov)
		else:
			while cursor+2 < times.size() and times[cursor+1] < seconds:
				cursor += 1
			var t := inverse_lerp(times[cursor],times[cursor+1],seconds)
			camera.global_transform = poses[cursor].interpolate_with(poses[cursor+1],t)
			camera.fov = lerpf(lenses[cursor],lenses[cursor+1],t)
		valid = valid and camera.is_current()
		steps += 1


# Probe the same world points on each pass, independent of the worker's
# prefetch horizon. Check committed cells, not submitted or completed tasks.
func _scenery(point: Vector3, heading: float) -> Dictionary:
	var land = study.land
	var grass = study.grass
	var trees = study.trees
	var centre := Vector2(point.x,point.z)
	var ahead := Vector2(-sin(heading),-cos(heading))
	var terrain := ""
	var gaps := {"land":0,"trees":0,"near":0,"far":0,"bloom":0,"sites":0}
	var checked := {"near":0,"far":0,"bloom":0}
	var layers := {"near":grass.near_layer,"far":grass.far_layer,"bloom":grass.bloom_layer}
	for distance: float in [0.0,32.0,80.0,160.0,320.0,640.0]:
		for side: float in ([0.0] if distance == 0.0 else [-0.5,0.0,0.5]):
			var p := centre+(ahead+ahead.orthogonal()*side)*distance
			var level := -1
			for lod in land.TOP_LEVEL+1:
				var width: float = land.size_of(lod)
				if land._shown.has(Vector3i(lod,floori(p.x/width),floori(p.y/width))):
					level = lod
					break
			terrain += str(level) if level >= 0 else "x"
			if level < 0: gaps.land += 1
			if not trees._blocks.has(trees._block_of(p.x,p.y)): gaps.trees += 1
			if distance > 160.0: continue
			var key := Vector2i(floori(p.x/grass.CELL),floori(p.y/grass.CELL))
			for name: String in layers:
				var layer = layers[name]
				if name == "near" and grass.rise >= grass.lod.y: continue
				var disc: Vector3 = grass._disc(layer.reach)
				if disc.z <= 0.0 or p.distance_to(Vector2(disc.x,disc.y)) > disc.z: continue
				checked[name] += 1
				if not layer.cells.has(key): gaps[name] += 1
	for site: Dictionary in study.placed.sites:
		if study.placed.node_of(site.handle) != null: continue
		var reach := float(site.params.get("reach",study.placed.REACH))
		if centre.distance_to(PlacedList.spot(site)) > minf(1200.0,reach*0.9): continue
		if not Layout.deleted(site.handle) and not study.placed._unbuilt.has(site.handle): gaps.sites += 1
	return {"lod":terrain,"missing":gaps,"checks":checked,"land":land._shown.size(),
		"near":grass.near_layer.cells.size(),"far":grass.far_layer.cells.size(),
		"trees":trees._blocks.size(),"sites":study.placed._built.size()}


func drive() -> void:
	var screen := Vector2i(arg_int("width"),arg_int("height"))
	if not _headless():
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
	var duration := (positions.size()-1)/HZ
	var route := Route.new()
	route.process_priority = 10000
	root.add_child(route)
	route.record = flag("record-camera")
	var path := str(arg("poses"))
	if not route.record:
		var file := FileAccess.open(path,FileAccess.READ)
		route.times = file.get_var()
		route.poses.assign(file.get_var())
		route.lenses = file.get_var()
		file.close()
		var n := route.times.size()
		if not check(n >= 2 and route.poses.size() == n and route.lenses.size() == n
				and route.times[0] == 0.0 and route.times[-1] == duration,"full timed camera track"): return
	if await open("studies/endless_flight.tscn") < 0: return
	if not check(ClassDB.class_exists("ZenScapeTerrainKernels"),"native kernels loaded"): return
	if not check(study.stage == null and study.replay == null and study.beats == null,"normal flight"): return
	study.beats = route
	study._launch(positions[0],motion[0].y)
	route.motion = motion[0]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not await drawing("flight replay",10000): return
	var scale := arg_float("render-scale")
	if not _headless():
		note("%s, %s, %s" % [RenderingServer.get_video_adapter_name(),root.size,root.get_visible_rect().size])
		if not check(root.size == screen and Vector2i(root.get_visible_rect().size) == screen,"requested output size"): return
		if not check(Engine.max_fps == 0 and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,"uncapped"): return
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	# Settle before starting the clock. Never wait for scenery during flight.
	var deadline := Time.get_ticks_msec()+30000
	while true:
		await frames(6)
		var initial := _scenery(positions[0],motion[0].y)
		if study.land.settled() and initial.missing.values().max() == 0: break
		if Time.get_ticks_msec() > deadline:
			check(false,"starting scenery ready",str(initial))
			return

	var output := str(arg("output"))
	var logs := PackedStringArray(["--frame-log="+output])
	var samples: Array[Dictionary] = []
	var probe := start+15
	var began := Time.get_ticks_usec()
	var ticks := 0
	while route.seconds < duration:
		var elapsed := (Time.get_ticks_usec()-began)/1000000.0
		route.seconds = 0.0 if ticks == 0 else minf(elapsed,duration)
		var at := route.seconds*HZ
		var i := mini(floori(at),positions.size()-2)
		var u := at-i
		var pos := positions[i].lerp(positions[i+1],u)
		study.plane.position = pos
		route.motion = motion[i].lerp(motion[i+1],u)
		route.motion.y = lerp_angle(motion[i].y,motion[i+1].y,u)
		route.apply_motion(study.plane)
		if at >= start and not FrameLog.on:
			FrameLog.begin(logs)
			StreamLog.begin(logs)
			if not check(FrameLog.on and StreamLog.on,"frame and streaming logs open"): return
		elif FrameLog.on:
			# The first tick only starts the log's time origin.
			FrameLog.add(&"q_route_ms",route.seconds*1000.0)
		await frames(1)
		ticks += 1
		if not is_equal_approx(root.scaling_3d_scale,scale) or study.plane.position.distance_to(pos) > 0.01:
			check(false,"scale or position changed","frame %d, scale %s, position %s" % [ticks,root.scaling_3d_scale,study.plane.position])
			return
		if not _headless() and (root.size != screen or not DisplayServer.window_can_draw()):
			check(false,"window resized or hidden","frame %d" % ticks)
			return
		if at >= probe:
			var sample := _scenery(positions[probe],motion[probe].y)
			sample["knot"] = probe
			sample["seconds"] = route.seconds
			samples.append(sample)
			probe += 30
	var wall := (Time.get_ticks_usec()-began)/1000000.0
	FrameLog.stop()
	StreamLog.stop()
	if not check(route.valid and route.steps == ticks,"one camera update per tick"): return
	if not check(absf(wall-duration) < 0.5,"real-time route",str(wall)): return
	if route.record:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_var(route.times)
		file.store_var(route.poses)
		file.store_var(route.lenses)
		file.close()
	var coverage := FileAccess.open(output+".coverage.json",FileAccess.WRITE)
	coverage.store_string(JSON.stringify(samples))
	coverage.close()
	result("samples",FrameLog._rows)
	result("elapsed",wall)
