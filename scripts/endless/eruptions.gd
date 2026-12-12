extends Node3D
## Erupting ruins (--eruptions, docs/design/endless-flight/spec-erupting-ruins.md):
## the land cut into CELL m cells, each hashed with the world seed to at most
## one gate site and its variant, so a spot always grows the same gate. A gate
## is built from the temple kit's baked pieces (scripts/temple_kit.gd), each
## piece in its own holder (so it can move on its own), with a box body on the
## arches' layer for the clearance rays and a loose record in `game.arches`
## for the flight's solid.

const TempleKit = preload("res://scripts/temple_kit.gd")
const BoxSolid = preload("res://scripts/endless/box_solid.gd")
const PlacedList = preload("res://scripts/endless/placed_list.gd")

## A site cell's side, m.
const CELL := 1200.0
## Share of cells that hold a site.
const SITE_CHANCE := 0.7
## Spots tried in a cell before it holds none.
const TRIES := 8
## Most the ground may rise across a gate's footprint, m.
const STEEP := 6.0
## Keep-out from a placed site's clear, m past the gate's own reach.
const PLACED_PAD := 80.0
## Gates stand within STAND_AT m of the plane and go past FREE_AT.
const STAND_AT := 1800.0
const FREE_AT := 2400.0
## Most gates standing at once.
const MOST := 4
## Seconds between scans for sites.
const SCAN_EVERY := 0.25
## Trees in a gate's footprint are knocked out of the way within this, m.
const CLEAR_TREES_AT := 900.0
## How deep a base sinks under the lowest ground under it, m.
const SINK := 0.4

## The pieces a gate may use, loaded ahead of need (one per frame).
const IDS: Array[StringName] = [&"street_arch",&"column",&"lintel",&"column_broken"]

var game: Node3D
var world_seed := 1
## Cell -> its site ({} when it has none).
var _sites := {}
## Gates standing: {cell, site, root, pieces: [{holder, record}]}.
var gates: Array = []
var _scan := 0.0
## Why spots were refused: {placed, wet, steep} -> count (a tuning read).
var refused := {}
var _warm := 0

static func wanted() -> bool:
	return "--eruptions" in preload("res://scripts/launch_args.gd").user_args()

func setup(g: Node3D, s: int) -> void:
	game = g
	world_seed = s

func step(_delta: float) -> void:
	if _warm < IDS.size():
		TempleKit.lod(IDS[_warm],TempleKit.NEAR)
		TempleKit.lod(IDS[_warm],TempleKit.MID)
		TempleKit.lod(IDS[_warm],TempleKit.FAR)
		TempleKit.boxes(IDS[_warm])
		_warm += 1
		return
	_scan -= _delta
	if _scan > 0.0: return
	_scan = SCAN_EVERY
	var at: Vector3 = game.plane.position
	for i in range(gates.size()-1,-1,-1):
		var gate: Dictionary = gates[i]
		var d := _flat(at,(gate.site as Dictionary).pos)
		if d > FREE_AT:
			_free(gate)
			gates.remove_at(i)
		elif d < CLEAR_TREES_AT and not gate.cleared:
			gate.cleared = _clear_trees(gate.site)
	var c := Vector2i(floori(at.x/CELL),floori(at.z/CELL))
	var near: Array = []
	for dz in range(-2,3):
		for dx in range(-2,3):
			var cell := c+Vector2i(dx,dz)
			var site := site_of(cell)
			if site.is_empty(): continue
			var d := _flat(at,site.pos)
			if d < STAND_AT and not _standing(cell): near.append([d,cell,site])
	near.sort_custom(func(a: Array,b: Array) -> bool: return float(a[0]) < float(b[0]))
	# One build per scan keeps a frame's work to one gate.
	if not near.is_empty() and gates.size() < MOST:
		gates.append(_build(near[0][1],near[0][2]))

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _standing(cell: Vector2i) -> bool:
	for gate: Dictionary in gates:
		if gate.cell == cell: return true
	return false

# --- Sites ------------------------------------------------------------------

## The site in `cell`, or {}: {pos (base on the ground), yaw, plan}.
func site_of(cell: Vector2i) -> Dictionary:
	if _sites.has(cell): return _sites[cell]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed,cell.x,cell.y,"erupt"])
	var out := {}
	if rng.randf() < SITE_CHANCE:
		var plan := _plan(rng)
		var yaw := rng.randf()*TAU
		for t in TRIES:
			var x := (cell.x+rng.randf_range(0.1,0.9))*CELL
			var z := (cell.y+rng.randf_range(0.1,0.9))*CELL
			var base: Variant = _fits(x,z,yaw,plan)
			if base == null: continue
			out = {"pos":Vector3(x,float(base),z),"yaw":yaw,"plan":plan}
			break
	_sites[cell] = out
	return out

## A gate's pieces in its own frame (the opening across x, flown along z):
## {pieces: [{id, xf (piece frame in the gate's), ground (own base)}], box
## (the main pieces' footprint), reach}.
static func _plan(rng: RandomNumberGenerator) -> Dictionary:
	var pieces: Array = []
	var variant := rng.randi_range(0,2)
	var s := 1.0
	match variant:
		0:
			s = rng.randf_range(1.0,1.2)
			pieces.append({"id":&"street_arch","xf":Transform3D(Basis.from_scale(Vector3.ONE*s),Vector3.ZERO)})
		1:
			s = rng.randf_range(1.0,1.15)
			for side: float in [-1.0,1.0]:
				pieces.append({"id":&"street_arch","xf":Transform3D(Basis.from_scale(Vector3.ONE*s),Vector3(side*11.8*s,0.0,0.0))})
		2:
			s = rng.randf_range(0.9,1.0)
			var b := Basis.from_scale(Vector3.ONE*s)
			for side: float in [-1.0,1.0]:
				pieces.append({"id":&"column","xf":Transform3D(b,Vector3(side*9.25*s,0.0,0.0))})
			pieces.append({"id":&"lintel","xf":Transform3D(b,Vector3.ZERO)})
	var box := _box_of(pieces)
	var half := maxf(absf(box.position.x),absf(box.end.x))
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	if rng.randf() < 0.5:
		# A broken column standing beside it.
		var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s)
		pieces.append({"id":&"column_broken","xf":Transform3D(b,Vector3(side*(half+rng.randf_range(5.0,9.0)),0.0,rng.randf_range(-6.0,6.0))),"ground":true})
	if rng.randf() < 0.5:
		# A fallen one lying beside it, the other way: on its side along z, a little turned.
		var b := Basis(Vector3.UP,rng.randf_range(-0.5,0.5))*Basis(Vector3.RIGHT,PI*0.5)
		b = b.scaled(Vector3.ONE*s)
		pieces.append({"id":&"column_broken","xf":Transform3D(b,Vector3(-side*(half+rng.randf_range(5.0,8.0)),1.9*s,rng.randf_range(-14.0,0.0))),"ground":true})
	var all := _box_of(pieces,true)
	var reach := 0.0
	for k in 8: reach = maxf(reach,Vector2(all.get_endpoint(k).x,all.get_endpoint(k).z).length())
	return {"pieces":pieces,"box":box,"reach":reach,"variant":variant}

## The pieces' solids merged in the gate's frame (the main ones only unless `extras`).
static func _box_of(pieces: Array, extras := false) -> AABB:
	var out := AABB()
	var first := true
	for p: Dictionary in pieces:
		if p.get("ground",false) and not extras: continue
		for b: AABB in TempleKit.boxes(p.id):
			var w: AABB = (p.xf as Transform3D)*b
			out = w if first else out.merge(w)
			first = false
	return out

## The base height for a gate at (x, z), or null when the spot won't do:
## steep, wet, or near a placed site.
func _fits(x: float, z: float, yaw: float, plan: Dictionary) -> Variant:
	if not PlacedList.clear_of(game.world,x,z,float(plan.reach)+PLACED_PAD): return _refuse(&"placed")
	var box: AABB = plan.box
	var lo := INF
	var hi := -INF
	for p: Vector3 in _footprint(Vector3(x,0.0,z),yaw,box,4.0):
		var h: float = game.field.height(p.x,p.z)
		if game.water_at(Vector3(p.x,h,p.z),h) > h-0.5: return _refuse(&"wet")
		lo = minf(lo,h)
		hi = maxf(hi,h)
	if hi-lo > STEEP: return _refuse(&"steep")
	return lo-SINK

func _refuse(why: StringName) -> Variant:
	refused[why] = int(refused.get(why,0))+1
	return null

## World points over `box` (the gate's frame) grown `pad` m, a 5 x 3 grid.
static func _footprint(at: Vector3, yaw: float, box: AABB, pad: float) -> Array:
	var out: Array = []
	var c := cos(yaw)
	var s := sin(yaw)
	for i in 5:
		for j in 3:
			var lx := lerpf(box.position.x-pad,box.end.x+pad,i/4.0)
			var lz := lerpf(box.position.z-pad,box.end.z+pad,j/2.0)
			out.append(Vector3(at.x+lx*c+lz*s,0.0,at.z-lx*s+lz*c))
	return out

# --- Gates ------------------------------------------------------------------

func _build(cell: Vector2i, site: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "Gate%d_%d" % [cell.x,cell.y]
	var yaw: float = site.yaw
	var gate_xf := Transform3D(Basis(Vector3.UP,yaw),site.pos)
	add_child(root)
	root.transform = gate_xf
	var gate := {"cell":cell,"site":site,"root":root,"pieces":[],"cleared":false}
	var plan: Dictionary = site.plan
	var n := 0
	for p: Dictionary in plan.pieces:
		var xf: Transform3D = p.xf
		var at := xf.origin
		if p.get("ground",false):
			# Its own base: the lowest ground under it.
			var lo := INF
			for b: AABB in TempleKit.boxes(p.id):
				for q: Vector3 in _footprint(gate_xf*at,yaw,Transform3D(xf.basis,Vector3.ZERO)*b,0.0):
					lo = minf(lo,game.field.height(q.x,q.z))
			at.y += lo-SINK-float(site.pos.y)
		var holder := Node3D.new()
		holder.name = "%s%d" % [p.id,n]
		holder.position = at
		root.add_child(holder)
		var model := TempleKit.piece(p.id)
		model.transform = Transform3D(xf.basis,Vector3.ZERO)
		holder.add_child(model)
		var boxes: Array = []
		var reach := 0.0
		for b: AABB in TempleKit.boxes(p.id):
			var w: AABB = Transform3D(xf.basis,Vector3.ZERO)*b
			boxes.append(w)
			for k in 8: reach = maxf(reach,Vector2(w.get_endpoint(k).x,w.get_endpoint(k).z).length())
		var body := StaticBody3D.new()
		body.name = "Body"
		body.collision_layer = game.arches.LAYER
		body.collision_mask = 0
		for w: AABB in boxes:
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = w.size
			cs.shape = shape
			cs.position = w.get_center()
			body.add_child(cs)
		holder.add_child(body)
		var record := {"name":"erupt/%d,%d/%d" % [cell.x,cell.y,n],"kind":"way","node":holder,
			"pos":gate_xf*at,"cos":cos(yaw),"sin":sin(yaw),"solid":BoxSolid.build(boxes),
			"reach":reach+BoxSolid.grow_most()+10.0,"spec":{},"no_break":true}
		game.arches.loose.append(record)
		(gate.pieces as Array).append({"holder":holder,"record":record})
		n += 1
	GroundNative.bump_loose()
	return gate

func _free(gate: Dictionary) -> void:
	for p: Dictionary in gate.pieces: game.arches.loose.erase(p.record)
	GroundNative.bump_loose()
	if is_instance_valid(gate.root): (gate.root as Node).queue_free()

## Knocks the trees standing in a gate's footprint; true once the trees
## there are loaded (a footprint with none counts).
func _clear_trees(site: Dictionary) -> bool:
	var trees: Node3D = game.trees
	if trees == null: return true
	var plan: Dictionary = site.plan
	var all := _box_of(plan.pieces,true)
	for q: Vector3 in _footprint(site.pos,site.yaw,all,6.0):
		var h: float = game.field.height(q.x,q.z)
		var t: Dictionary = trees.tree_in(Vector3(q.x,h+3.0,q.z),true)
		if not t.is_empty(): trees.knock(t)
	return _flat(game.plane.position,site.pos) < CLEAR_TREES_AT*0.5
