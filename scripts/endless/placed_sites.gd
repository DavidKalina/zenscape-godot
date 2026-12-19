extends Node3D
## The placed sites: each region's hand list (scripts/endless/world/<id>/
## placed.gd, its SITES; docs/design/endless-flight/wilderness-kit.md, "How a
## region is made") built when the eye comes within a site's reach and
## freed past it, as the land's generated sites are streamed. A site is
## placed only where its own region holds the land (the world profile's
## `at(x, z)`), so a region with no list places nothing, and a world without
## the region (--world=amberlands) places none of its sites.
##
## The lists and their clear footprints are read by scripts/endless/
## placed_list.gd (the land's planners ask it which spots to keep clear).
## Each site's piece is built by its kind (scripts/endless/kinds/kinds.gd),
## stands on the land under (x, z) unless its params say otherwise, and is
## placed through scripts/layout_overrides.gd under its handle: a move in the
## layout file (layouts/endless_flight.json, or --layout=) wins, a deleted
## handle is dropped. No file: the coded spots.
##
## A kind's piece may stand in the flight's way: its node sets meta `solid`
## ({g: a BoxSolid of its own frame, reach: m from its origin that holds
## it}), at build or later (a piece built off-thread), and `ground` and
## `inside` answer the flight with it (plane_ground, _blocked, _solid), the
## way the coast's lighthouse does. Its colliders (layer 1, for the near
## misses' wing rays) are its own.
##
## A kind in kinds.gd THREADED is built on a worker in flight, its shapes
## put back a few a frame ("Worker builds", below).
##
## --no-placed: none built.

const BoxSolid = preload("res://scripts/endless/box_solid.gd")
const LandHalls = preload("res://scripts/endless/land_halls.gd")
const LayoutOverrides = preload("res://scripts/layout_overrides.gd")
const PlacedList = preload("res://scripts/endless/placed_list.gd")
const LaunchArgs = preload("res://scripts/launch_args.gd")
const FallsCrossings = preload("res://scripts/endless/world/wilderness/falls_crossings.gd")
const Kinds = preload("res://scripts/endless/kinds/kinds.gd")
const GorgeRuin = preload("res://scripts/endless/kinds/gorge_ruin.gd")
const LandField = preload("res://scripts/endless/land_field.gd")

## Built within REACH m of the eye (XZ) unless a site's params.reach says
## otherwise; freed past its reach and SLACK.
const REACH := 2600.0
const SLACK := 300.0
## At 60 m/s even a straight approach gives the loader four seconds.
## Only the files come in early. Build and unload at the usual distances.
const RUIN_LEAD := 240.0
## Sites built in one frame, at most (a lane's piece can be heavy).
const BUILDS_PER_FRAME := 1

var field: RefCounted
var world: RefCounted
## The sites in play: every listed one in its own region (placed_list.gd
## `site_of`).
var sites: Array = []
## handle -> the built node.
var _built := {}
## The handles whose kind built nothing (an unknown kind): not asked again.
var _unbuilt := {}
var stats := {"listed":0,"built":0,"freed":0}
## The land's ground material (endless_look.gd `ground`), handed to the
## kinds as site.ground (null: a kind's own plain one).
var ground_material: Material
var wind_direction := Vector2.RIGHT
## The built pieces' solids: handle -> {inv, oy, g, x, z, reach2}.
var _solids := {}

## Whether the placed sites run (--no-placed: off, their clears too).
static func wanted() -> bool:
	return PlacedList.wanted()

func setup(land_field: RefCounted, profile: RefCounted) -> void:
	field = land_field
	world = profile
	sites = PlacedList.in_play(world)
	if "--falls-crossings" in LaunchArgs.user_args():
		sites.append_array(FallsCrossings.crossings(sites))
	stats.listed = sites.size()
	# A/B with the old first-use warmup, keeping the same sites and geometry.
	var full_kit := "--ruin-stream=0" in LaunchArgs.user_args()
	for s: Dictionary in sites:
		if s.kind != "gorge_ruin": continue
		if full_kit: s.full_ruin_kit = true
		else:
			GorgeRuin.prepare_shader()
			break
	# The windfish's shared meshes (~50 ms) made at boot, not at its first
	# build in flight.
	for s: Dictionary in sites:
		if str(s.kind) == "windfish":
			Kinds.KINDS.windfish.warm()
			break

## Where site `s` stands with no layout file: on the land under its spot
## (params.y, else the land's height plus params.lift), turned to its heading.
static func coded_xform(s: Dictionary, land: RefCounted) -> Transform3D:
	var p: Dictionary = s.params
	var x := float(s.x)
	var z := float(s.z)
	var y: float = float(p.y) if p.has("y") else float(land.height(x,z))+float(p.get("lift",0.0))
	return Transform3D(Basis(Vector3.UP,deg_to_rad(float(s.heading))),Vector3(x,y,z))

## Where site `s` stands: its coded spot, unless the layout file moved it.
static func xform_of(s: Dictionary, land: RefCounted) -> Transform3D:
	return LayoutOverrides.xform(str(s.handle),coded_xform(s,land))

func prime(at: Vector3) -> void:
	_stream(at,1 << 20,false)

func step(at: Vector3, budget: StreamBudget = null) -> void:
	_land()
	var deadline := StreamBudget.deadline(budget,Time.get_ticks_usec(),SLICE_USEC/1000.0,StreamBudget.SITES)
	if Time.get_ticks_usec() < deadline: _warm()
	_stream(at,BUILDS_PER_FRAME if Time.get_ticks_usec() < deadline else 0,true,deadline)
	_slice(deadline)
	_take_solids()

func _stream(at: Vector3, most: int, threaded: bool, deadline := 0) -> void:
	if not wanted(): return
	var builds := 0
	for s: Dictionary in sites:
		var handle: String = s.handle
		var reach := float((s.params as Dictionary).get("reach",REACH))
		# Where it stands, or will (the layout file's move, else its coded XZ).
		var spot: Vector2 = Vector2((_built[handle] as Node3D).position.x,(_built[handle] as Node3D).position.z) if _built.has(handle) else PlacedList.spot(s)
		var building: bool = _job.get("handle") == handle
		# A handle listed twice is judged by where its build stands.
		if building: spot = Vector2((_job.site.xform as Transform3D).origin.x,(_job.site.xform as Transform3D).origin.z)
		var d := Vector2(spot.x-at.x,spot.y-at.z).length()
		if _built.has(handle):
			if d > reach+SLACK: _free(handle)
		elif s.kind == "gorge_ruin" and d <= reach+RUIN_LEAD and not s.get("full_ruin_kit",false):
			if LayoutOverrides.deleted(handle): continue
			if threaded and Time.get_ticks_usec() >= deadline: continue
			var ready := GorgeRuin.prepare(s)
			if threaded and (not ready or Time.get_ticks_usec() >= deadline): continue
			if d <= reach and builds < most and _build(s): builds += 1
		elif building:
			# Building on the worker: dropped when it lands if out of reach by
			# then, kept if it came back.
			_job.drop = d > reach+SLACK
		elif d <= reach and builds < most and not _unbuilt.has(handle) and not LayoutOverrides.deleted(handle):
			if threaded and (Kinds.threaded(s) or Kinds.bake_only(s)):
				# One worker build at a time; the next waits its turn.
				if _job.is_empty() and not _quit and _start(s): builds += 1
			elif _build(s): builds += 1

## The site handed to its kind's build: `s` with its frame, the land and the
## look.
func _site_of(s: Dictionary, coded: Transform3D) -> Dictionary:
	var site := s.duplicate()
	site["y"] = coded.origin.y
	site["xform"] = LayoutOverrides.xform(str(s.handle),coded)
	site["field"] = field
	site["ground"] = ground_material
	site["wind"] = wind_direction
	return site

func _build(s: Dictionary) -> bool:
	var handle: String = s.handle
	var coded := coded_xform(s,field)
	var site := _site_of(s,coded)
	var node := Kinds.build(site)
	if node == null:
		# An unknown kind: never asked again this run.
		_unbuilt[handle] = true
		return false
	_add(handle,node,site,coded)
	return true

## `node`, built for `site`, placed in the tree under `handle`.
func _add(handle: String, node: Node3D, site: Dictionary, coded: Transform3D) -> void:
	node.name = handle.validate_node_name()
	node.set_meta("placed_handle",handle)
	add_child(node)
	node.transform = site.xform
	LayoutOverrides.track(handle,node,"piece",coded)
	_built[handle] = node
	stats.built += 1
	_take_solids()

func _free(handle: String) -> void:
	var node: Node3D = _built[handle]
	_built.erase(handle)
	_solids.erase(handle)
	LayoutOverrides.entries.erase(handle)
	for i in range(_slices.size()-1,-1,-1):
		if _slices[i].handle == handle:
			_drop_shapes(_slices[i])
			_slices.remove_at(i)
	node.queue_free()
	stats.freed += 1

# --- Worker builds ---------------------------------------------------------------
# A kind that opts in (kinds.gd `threaded`) is built on a WorkerThreadPool
# task in flight, one site at a time: its `prepare` first makes on the main
# thread what the build shares (materials duplicated, caches warmed), the
# build reads its own copy of the land (`_worker_field`; the main field's
# `sample` isn't thread-safe), and the main thread only polls. The built
# node lands without its bodies' shapes, which are put back a few a frame
# (`_slice`): a few hundred shapes entering the tree at once cost a 20 ms
# frame. The flight's solid (meta `solid`) is taken as it lands. `prime`, at
# boot, builds them all at once.

## The main thread's share of putting shapes back, a frame (usec).
const SLICE_USEC := 2000
## The longest the quit waits on a running build (ms).
const QUIT_WAIT_MS := 3000

## The running build: {handle, site, coded, drop, quit, node, shapes}, or {}.
var _job := {}
var _task := -1
var _quit := false
## Shapes waiting to go back: [{handle, items: [[body, shape, index]], at}].
var _slices: Array = []
## The land, for the worker builds (made once; one build at a time).
var _worker_field: RefCounted
## Builds the quit could not wait out: kept so their jobs outlive us.
static var _orphans: Array = []

## The kits the threaded kinds read, made a little a frame before any is
## asked for (their own `warm`, budgeted).
func _warm() -> void:
	if _warmed or _quit: return
	_warmed = Kinds.warm(sites)
var _warmed := false

## A worker build of `s` begun: false while its kind is still warming.
func _start(s: Dictionary) -> bool:
	var handle: String = s.handle
	var coded := coded_xform(s,field)
	var site := _site_of(s,coded)
	if not Kinds.bake_only(site) and not Kinds.prepare(site): return false
	if _worker_field == null: _worker_field = LandField.new(int(field.get("seed")),field.get("world"))
	site["field"] = _worker_field
	_job ={"handle":handle,"site":site,"coded":coded,"drop":false,"quit":false,"node":null,"shapes":[],"baked":null}
	_task = WorkerThreadPool.add_task(Callable(get_script(),"_make").bind(_job),false,"PlacedSite")
	return true

## On a worker: the kind's build, its bodies' shapes taken off.
static func _make(job: Dictionary) -> void:
	if Kinds.bake_only(job.site):
		job.baked = (Kinds.KINDS[job.site.kind] as GDScript).bake(job.site)
		return
	var node := Kinds.build(job.site)
	job.node = node
	if node == null: return
	var items: Array = []
	for body: Node in node.find_children("*","StaticBody3D",true,false):
		var mine: Array = []
		for i in range(body.get_child_count()-1,-1,-1):
			var c := body.get_child(i)
			if c is CollisionShape3D:
				mine.append([body,c,i])
				body.remove_child(c)
		mine.reverse()
		items.append_array(mine)
	job.shapes = items

## The running build, if it finished: placed (or freed, if it left reach).
func _land() -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task): return
	WorkerThreadPool.wait_for_task_completion(_task)
	var job := _job
	_task = -1
	_job = {}
	var handle: String = job.handle
	if job.drop or _quit:
		_free_job(job)
		return
	var node: Node3D = job.node
	if job.baked != null:
		job.site["baked"] = job.baked
		job.site.field = field
		node = Kinds.build(job.site)
	if node == null:
		_unbuilt[handle] = true
		return
	_add(handle,node,job.site,job.coded)
	if not (job.shapes as Array).is_empty():
		_slices.append({"handle":handle,"items":job.shapes,"at":0})

## Shapes put back, in order, under SLICE_USEC a frame (one at least).
func _slice(deadline: int) -> void:
	while not _slices.is_empty():
		var q: Dictionary = _slices[0]
		var items: Array = q.items
		while int(q.at) < items.size():
			var it: Array = items[q.at]
			var body: Node = it[0]
			var shape: Node = it[1]
			body.add_child(shape)
			body.move_child(shape,mini(int(it[2]),body.get_child_count()-1))
			q.at = int(q.at)+1
			if Time.get_ticks_usec() >= deadline: return
		_slices.pop_front()

## The shapes of `q` not yet put back, freed.
static func _drop_shapes(q: Dictionary) -> void:
	var items: Array = q.items
	for i in range(int(q.at),items.size()): (items[i][1] as Node).free()
	q.at = items.size()

## A landed build never placed: its node and shapes freed.
static func _free_job(job: Dictionary) -> void:
	_drop_shapes({"items":job.get("shapes",[]),"at":0})
	if job.get("node") != null: (job.node as Node).free()

static func _reap() -> void:
	for i in range(_orphans.size()-1,-1,-1):
		var o: Array = _orphans[i]
		if not WorkerThreadPool.is_task_completed(int(o[0])): continue
		WorkerThreadPool.wait_for_task_completion(int(o[0]))
		_free_job(o[1])
		_orphans.remove_at(i)

func _exit_tree() -> void:
	_quit = true
	for q: Dictionary in _slices: _drop_shapes(q)
	_slices.clear()
	_reap()
	if _task < 0: return
	_job.quit = true
	var t0 := Time.get_ticks_msec()
	while not WorkerThreadPool.is_task_completed(_task) and Time.get_ticks_msec()-t0 < QUIT_WAIT_MS:
		OS.delay_msec(2)
	if WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_free_job(_job)
	else:
		push_warning("placed site %s: still building at quit" % _job.handle)
		_orphans.append([_task,_job])
	_task = -1
	_job = {}

## The built pieces' solids not yet taken (meta `solid`), each at where its
## node stands.
func _take_solids() -> void:
	for handle: String in _built:
		if _solids.has(handle): continue
		var node: Node3D = _built[handle]
		if not node.has_meta("solid"): continue
		var s: Dictionary = node.get_meta("solid")
		var t := node.transform
		var far := float(s.reach)+BoxSolid.grow_most()+1.0
		_solids[handle] = {"inv":t.affine_inverse(),"oy":t.origin.y,"g":s.g,"x":t.origin.x,"z":t.origin.z,"reach2":far*far}

## SkyGlide's `ground` at `p` over the land `h` (as CoastSites `ground`): a
## piece raises it, a span over it is an underside.
func ground(p: Vector3, h: Variant, pad := 0.4) -> Variant:
	if _solids.is_empty() or not h is float: return h
	var list: Array = []
	for s: Dictionary in _solids.values():
		if Vector2(p.x-float(s.x),p.z-float(s.z)).length_squared() > float(s.reach2): continue
		var l: Vector3 = (s.inv as Transform3D)*p
		BoxSolid.stretches(s.g,l.x,l.z,pad,float(s.oy),list)
	if list.is_empty(): return h
	return LandHalls.over(p,h,BoxSolid.joined(list))

## True inside a piece's solid, grown by `pad`.
func inside(p: Vector3, pad := 0.4) -> bool:
	for s: Dictionary in _solids.values():
		if Vector2(p.x-float(s.x),p.z-float(s.z)).length_squared() > float(s.reach2): continue
		if BoxSolid.inside(s.g,(s.inv as Transform3D)*p,pad): return true
	return false

## The sites built now: [{handle, kind, region, node, xform}].
func standing() -> Array:
	var out: Array = []
	for s: Dictionary in sites:
		if not _built.has(s.handle): continue
		var node: Node3D = _built[s.handle]
		out.append({"handle":s.handle,"kind":s.kind,"region":s.region,"node":node,"xform":node.global_transform})
	return out

## The node built for `handle`, or null.
func node_of(handle: String) -> Node3D:
	return _built.get(handle)
