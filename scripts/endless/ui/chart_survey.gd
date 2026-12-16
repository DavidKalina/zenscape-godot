extends Node
## World X,Z at texel centres. Linear RGBA = height over sea (m), surface
## water, forest floor weight, water coverage for the thin stream brush.

signal updated

const Field = preload("res://scripts/endless/land_field.gd")
const Solid = preload("res://scripts/endless/box_solid.gd")

var image: Image
var texture: Texture2D
var complete := false

var _field_id := 0
var _bounds: Rect2
var _worker: Survey
var _thread := Thread.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func start(game: Node, bounds: Rect2) -> void:
	var field: RefCounted = game.get("field")
	if field == null or not bounds.has_area(): return
	if field.get_instance_id() == _field_id and bounds == _bounds: return
	_stop()
	_field_id = field.get_instance_id()
	_bounds = bounds
	image = null
	texture = null
	complete = false
	_worker = Survey.new(game,bounds)
	# Leave the terrain streamer's worker pool available while flying.
	if _thread.start(_worker.run,Thread.PRIORITY_LOW) == OK:
		set_process(true)
	else:
		_field_id = 0
		push_error("Could not start chart survey")

func _process(_delta: float) -> void:
	var next := _worker.take()
	if next == null: return
	image = next
	texture = ImageTexture.create_from_image(image)
	complete = image.get_size() == _worker.final_size
	if complete:
		_thread.wait_to_finish()
		_worker = null
		set_process(false)
	updated.emit()

func _exit_tree() -> void:
	_stop()

func _stop() -> void:
	set_process(false)
	if _thread.is_started():
		_worker.cancel.post(2)
		_thread.wait_to_finish()
	_worker = null
	_field_id = 0

# A private field and fresh tree plans: sample(), shape() and mask() all
# carry mutable state. The only shared inputs are the immutable profile and
# collision data. Only whole, finished images cross back to the page.
class Survey:
	var seed: int
	var world: RefCounted
	var bounds: Rect2
	var plans_by_worker: Array[Array] = []
	var roof: Dictionary
	var centre: Vector3
	var final_size: Vector2i
	var cancel := Semaphore.new()
	var _lock := Mutex.new()
	var _latest: Image

	func _init(game: Node, rect: Rect2) -> void:
		bounds = rect
		seed = game.field.seed
		world = game.field.world
		# Give each worker its own mutable plan per region, with the tree
		# settings the game actually launched.
		var trees: Node = game.get("trees")
		for k in (2 if OS.get_processor_count() >= 6 else 1):
			var plans: Array[RefCounted] = []
			if trees != null and trees.enabled:
				if trees.regional.is_empty():
					plans.append(trees._plan_for())
				else:
					for r in trees.regional.size():
						plans.append(trees._plan_for(r))
			plans_by_worker.append(plans)
		# The Skylight is placed over water. Include its landable surface
		# with the opening intact, as in tools/harness/site_dump.
		if world.id == "stunt_park" and game.get("placed") != null:
			var node: Node3D = game.placed.node_of("park/skylight")
			if node != null and node.has_meta("solid"):
				roof = node.get_meta("solid")
				centre = node.position

	func take() -> Image:
		_lock.lock()
		var next := _latest
		_latest = null
		_lock.unlock()
		return next

	func run() -> void:
		var field := Field.new(seed,world)
		var helper := Field.new(seed,world) if plans_by_worker.size() == 2 else null
		# Keep work bounded even on very large charts. The islands' simple
		# seabed is cheap to sample. Blends and GDScript cost more per point.
		var sides := [80,224,608]
		if not field.native_on(): sides = [64,160,384]
		if world.id == "stunt_park":
			# The two coasts span 19.8 km. Keep the last samples
			# 15 m apart with native terrain and 25 m in GDScript.
			sides = [176,440,1320] if field.native_on() else [110,264,792]
		final_size = _size(sides.back())
		for side: int in sides:
			var chart := _survey(field,helper,_size(side))
			if chart == null or cancel.try_wait(): return
			chart.generate_mipmaps()
			_lock.lock()
			_latest = chart
			_lock.unlock()

	func _size(side: int) -> Vector2i:
		var scale := side / maxf(bounds.size.x,bounds.size.y)
		return Vector2i((bounds.size*scale).round()).maxi(1)

	# For each new pass both halves sample simultaneously. Join and build
	# mipmaps off the main thread. No worker ever edits a published image.
	func _survey(field: RefCounted, helper: RefCounted, size: Vector2i) -> Image:
		var thread := Thread.new()
		var split := size.y/2
		if helper != null and split > 0:
			thread.start(_rows.bind(helper,plans_by_worker[1],size,split,size.y),Thread.PRIORITY_LOW)
		if not thread.is_started(): return _rows(field,plans_by_worker[0],size,0,size.y)
		var top := _rows(field,plans_by_worker[0],size,0,split)
		var bottom: Image = thread.wait_to_finish()
		if top == null or bottom == null: return null
		top.blit_rect(bottom,Rect2i(Vector2i.ZERO,bottom.get_size()),Vector2i(0,split))
		return top

	# Keep three rows for central differences, as in TreePlan.floor_grid.
	func _row(field: RefCounted, width: int, dx: float, z: float) -> Array[Dictionary]:
		var row: Array[Dictionary] = []
		for i in range(-1,width+1):
			if i%32 == 0 and cancel.try_wait(): return []
			var x := bounds.position.x+(i+0.5)*dx
			row.append(field.shape(x,z))
		return row

	func _rows(field: RefCounted, plans: Array[RefCounted], size: Vector2i, start: int, end: int) -> Image:
		var result := Image.create_empty(size.x,size.y-start,false,Image.FORMAT_RGBAH)
		var step := bounds.size/Vector2(size)
		var radius := 0.8*step.x
		var above := _row(field,size.x,step.x,bounds.position.y+(start-0.5)*step.y)
		if above.is_empty(): return null
		var row := _row(field,size.x,step.x,bounds.position.y+(start+0.5)*step.y)
		if row.is_empty(): return null
		for j in range(start,end):
			var z := bounds.position.y+(j+0.5)*step.y
			var below := _row(field,size.x,step.x,z+step.y)
			if below.is_empty(): return null
			for i in size.x:
				if i%32 == 0 and cancel.try_wait(): return null
				var x := bounds.position.x+(i+0.5)*step.x
				var s := row[i+1]
				var h := float(s.height)
				if not roof.is_empty() and absf(z-centre.z) <= float(roof.reach) and absf(x-centre.x) <= float(roof.reach):
					var intervals := []
					Solid.stretches(roof.g,x-centre.x,z-centre.z,0.0,centre.y,intervals)
					for span: Vector2 in intervals: h = maxf(h,span.y)
				var bank := float(s.river)
				var half_width := float(s.river_w)
				var wet := h <= Field.SEA_Y or (bank < 0.0 and half_width > 0.0 and float(s.river_y) > h)
				var coverage := float(wet)
				# Integrate a soft footprint between the banks. Even a dry
				# sample can catch a stream narrower than the sample spacing.
				if half_width > 0.0 and half_width < step.x and bank < radius and h > Field.SEA_Y and (wet or bank >= 0.0):
					var overlap := smoothstep(-radius,radius,bank+2.0*half_width)-smoothstep(-radius,radius,bank)
					# Two coats make thin streams legible without a wide halo.
					coverage = overlap*(2.0-overlap)
				var forest := 0.0
				if not wet and not plans.is_empty() and h == float(s.height):
					var gx := (float(row[i+2].height)-float(row[i].height))/(2.0*step.x)
					var gz := (float(below[i+1].height)-float(above[i+1].height))/(2.0*step.y)
					var up := 1.0/sqrt(1.0+gx*gx+gz*gz)
					forest = _trees(field,plans,x,z,s,up)
				result.set_pixel(i,j-start,Color(h-Field.SEA_Y,float(wet),forest,coverage))
			above = row
			row = below
			for plan in plans: plan._forget()
		return result

	func _trees(field: RefCounted, plans: Array[RefCounted], x: float, z: float, s: Dictionary, up: float) -> float:
		if plans.size() == 1:
			return plans[0].floor_weight(plans[0].mask(field,x,z,s,up),plans[0].clump(x,z))
		var weights: PackedFloat32Array = field.region_weights(x,z)
		var weight := 0.0
		for r in weights.size():
			if weights[r] <= 0.0: continue
			var plan := plans[r]
			weight += weights[r]*float(plan.floor_weight(plan.mask(field,x,z,s,up),plan.clump(x,z)))
		return clampf(weight,0.0,1.0)
