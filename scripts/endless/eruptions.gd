extends Node3D
## Erupting ruins (--eruptions, docs/design/endless-flight/spec-erupting-ruins.md):
## the land cut into CELL m cells, each hashed with the world seed to at most
## one ruin site and its recipe (scripts/endless/eruptions/recipes.gd), so a
## spot always grows the same ruin. A ruin (called a gate here) is built from the temple kit's baked pieces (scripts/temple_kit.gd), each
## piece in its own holder (so it can move on its own), with a box body on the
## arches' layer for the clearance rays and a loose record in `game.arches`
## for the flight's solid.
##
## A gate is built asleep (hidden, no solid) once the plane is near, and wakes
## when the plane comes in low and heading at it, far enough out that the
## rise ends LEAD s before it arrives: the opening turned to the approach, a
## tremble and dust, then the pieces rising one after another out of the
## ground in the recipe's order (a long ruin as a wave from its near end),
## a little over and settling, each solid and seen from when its top breaks the ground.

const TempleKit = preload("res://scripts/temple_kit.gd")
const BoxSolid = preload("res://scripts/endless/box_solid.gd")
const PlacedList = preload("res://scripts/endless/placed_list.gd")
const Recipes = preload("res://scripts/endless/eruptions/recipes.gd")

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

var game: Node3D
var world_seed := 1
## Cell -> its site ({} when it has none).
var _sites := {}
## Gates standing: {cell, site, root, pieces: [{holder, record}]}.
var gates: Array = []
var _scan := 0.0
## Why spots were refused: {placed, wet, steep} -> count (a tuning read).
var refused := {}
## The kit loaded ahead of need (TempleKit.warm, a few pieces a frame).
var _warm := false

static func wanted() -> bool:
	return "--eruptions" in preload("res://scripts/launch_args.gd").user_args()

func setup(g: Node3D, s: int) -> void:
	game = g
	world_seed = s

func step(_delta: float) -> void:
	if not _warm:
		_warm = TempleKit.warm(2000)
		return
	_wake_step(_delta)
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

## A ruin's plan from the recipe table (scripts/endless/eruptions/recipes.gd
## has the interface), with the shared fields added: box (the main pieces'
## footprint), reach, recipe.
static func _plan(rng: RandomNumberGenerator) -> Dictionary:
	var r: Array = Recipes.pick(rng)
	var plan: Dictionary = (r[1] as Script).call(&"plan",rng)
	var pieces: Array = plan.pieces
	var all := _box_of(pieces,true)
	var reach := 0.0
	for k in 8: reach = maxf(reach,Vector2(all.get_endpoint(k).x,all.get_endpoint(k).z).length())
	plan.box = _box_of(pieces)
	plan.reach = reach
	plan.recipe = r[0]
	return plan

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

## A gate built asleep: its pieces made (hidden, bodies off, no records) so
## the wake costs no loading; it is placed and turned when it wakes.
func _build(cell: Vector2i, site: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "Gate%d_%d" % [cell.x,cell.y]
	add_child(root)
	root.transform = Transform3D(Basis(Vector3.UP,float(site.yaw)),site.pos)
	var gate := {"cell":cell,"site":site,"root":root,"pieces":[],"cleared":false,"state":&"asleep","t":0.0,"grit":[]}
	var plan: Dictionary = site.plan
	var n := 0
	for p: Dictionary in plan.pieces:
		var xf: Transform3D = p.xf
		var holder := Node3D.new()
		holder.name = "%s%d" % [p.id,n]
		holder.visible = false
		root.add_child(holder)
		var model := TempleKit.piece(p.id)
		model.transform = Transform3D(xf.basis,Vector3.ZERO)
		holder.add_child(model)
		var boxes: Array = []
		var reach := 0.0
		var top := 0.0
		var foot := AABB()
		for b: AABB in TempleKit.boxes(p.id):
			var w: AABB = Transform3D(xf.basis,Vector3.ZERO)*b
			foot = w if boxes.is_empty() else foot.merge(w)
			boxes.append(w)
			top = maxf(top,w.end.y)
			for k in 8: reach = maxf(reach,Vector2(w.get_endpoint(k).x,w.get_endpoint(k).z).length())
		var body := StaticBody3D.new()
		body.name = "Body"
		body.collision_layer = 0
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
			"pos":Vector3.ZERO,"cos":1.0,"sin":0.0,"solid":BoxSolid.build(boxes),
			"reach":reach+BoxSolid.grow_most()+10.0,"spec":{},"no_break":true}
		(gate.pieces as Array).append({"holder":holder,"body":body,"record":record,"plan":p,
			"top":top,"foot":foot,"rest":xf.origin,"depth":top+1.0,"start":0.0,"phase":0,"puff":0.0})
		n += 1
	return gate

func _free(gate: Dictionary) -> void:
	for g: Dictionary in gate.grit: (g.node as Node).queue_free()
	for p: Dictionary in gate.pieces: game.arches.loose.erase(p.record)
	GroundNative.bump_loose()
	if is_instance_valid(gate.root): (gate.root as Node).queue_free()

# --- The wake -----------------------------------------------------------------

## The ground's tremble before the first stone, s.
const TREMBLE := 0.6
## Between one piece's start and the next's, s.
const STAGGER := 0.35
## A piece's rise from under the ground to a little over its rest, s.
const RISE := 1.4
## Its settle back down onto its rest, s.
const SETTLE := 0.35
## How far over its rest a piece rises before it settles, m.
const OVER := 0.6
## Wakes only below this over the ground, m, and no higher than this over the site's base.
const WAKE_AGL := 70.0
const WAKE_OVER_SITE := 90.0
## The heading must point within this of the site, rad, and pass within LANE m of it.
const WAKE_CONE := deg_to_rad(22.0)
const LANE := 30.0
## The rise ends at least LEAD s before the plane arrives; it wakes no
## earlier than WINDOW s past that.
const LEAD := 2.0
const WINDOW := 1.5
## The slowest flight that wakes a gate, m/s.
const WAKE_SPEED := 15.0
## The opening's skew left after turning to the approach, rad.
const SKEW := deg_to_rad(10.0)
## The tremble's camera shake (rad) at the plane, gone by SHAKE_FAR m.
const SHAKE := 0.006
const SHAKE_FAR := 700.0

## Seconds from the wake until a piece of `order` has settled (orders count from the plan's first).
static func done_at(plan: Dictionary, order: float) -> float:
	return TREMBLE+(order-first_order(plan))*STAGGER+RISE+SETTLE

static func first_order(plan: Dictionary) -> float:
	var lo := INF
	for p: Dictionary in plan.pieces: lo = minf(lo,float(p.get("order",0.0)))
	return lo

## Seconds a ruin's whole eruption takes.
static func span(gate: Dictionary) -> float:
	var hi := -INF
	for p: Dictionary in (gate.site as Dictionary).plan.pieces: hi = maxf(hi,float(p.get("order",0.0)))
	return done_at((gate.site as Dictionary).plan,hi)

## The least time the plane would have at any piece after it settles, s, if
## the ruin woke now: each piece reached at (d + its z)/speed, the ruin's -z
## toward the plane.
static func slack(plan: Dictionary, d: float, speed: float) -> float:
	var out := INF
	for p: Dictionary in plan.pieces:
		var z := (p.xf as Transform3D).origin.z
		out = minf(out,(d+z)/speed-done_at(plan,float(p.get("order",0.0))))
	return out

## The wake test and the risings, every frame.
func _wake_step(delta: float) -> void:
	var p: Vector3 = game.plane.position
	for gate: Dictionary in gates:
		match gate.state:
			&"asleep":
				if _wants_wake(gate,p): _wake(gate)
			&"rising":
				_rise(gate,delta)
		_grit_step(gate,delta)

func _wants_wake(gate: Dictionary, p: Vector3) -> bool:
	var site: Dictionary = gate.site
	var v: Vector3 = game.plane.velocity
	var vh := Vector2(v.x,v.z)
	var speed := vh.length()
	if speed < WAKE_SPEED: return false
	if game.hand_landing != null and game.hand_landing.on_ground(): return false
	var sp: Vector3 = site.pos
	if p.y-maxf(game.field.height(p.x,p.z),sp.y) > WAKE_AGL or p.y-sp.y > WAKE_OVER_SITE: return false
	var to := Vector2(sp.x-p.x,sp.z-p.z)
	var d := to.length()
	var spare := slack(site.plan,d,speed)-LEAD
	if spare < 0.0 or spare > WINDOW: return false
	if absf(vh.angle_to(to)) > WAKE_CONE: return false
	if absf(vh.normalized().cross(to)) > LANE: return false
	return true

## Turns the gate to the approach, sets each piece's rest on the ground, and starts the tremble.
func _wake(gate: Dictionary) -> void:
	var site: Dictionary = gate.site
	var v: Vector3 = game.plane.velocity
	var face := atan2(v.x,v.z)
	var s := float(site.yaw)
	if absf(wrapf(s-face,-PI,PI)) > PI*0.5: s += PI
	var yaw := face+clampf(wrapf(s-face,-PI,PI),-SKEW,SKEW)
	var plan: Dictionary = site.plan
	# The main pieces share the lowest ground under the turned footprint.
	var lo := INF
	for q: Vector3 in _footprint(site.pos,yaw,plan.box,4.0): lo = minf(lo,game.field.height(q.x,q.z))
	var base := lo-SINK
	var root: Node3D = gate.root
	root.transform = Transform3D(Basis(Vector3.UP,yaw),Vector3(site.pos.x,base,site.pos.z))
	for piece: Dictionary in gate.pieces:
		var rest: Vector3 = (piece.plan as Dictionary).xf.origin
		if piece.plan.get("ground",false):
			var plo := INF
			for q: Vector3 in _footprint(root.transform*rest,yaw,piece.foot,0.0): plo = minf(plo,game.field.height(q.x,q.z))
			rest.y += plo-SINK-base
		piece.rest = rest
		piece.start = done_at(plan,float(piece.plan.get("order",0.0)))-RISE-SETTLE
		piece.phase = 0
		var rec: Dictionary = piece.record
		rec.cos = cos(yaw)
		rec.sin = sin(yaw)
		_set_off(gate,piece,-float(piece.depth))
		game.arches.loose.append(rec)
	GroundNative.bump_loose()
	gate.state = &"rising"
	gate.t = 0.0
	gate.yaw = yaw
	var d := _flat(game.plane.position,site.pos)
	game.feel_hit(SHAKE*clampf(1.0-d/SHAKE_FAR,0.0,1.0),0.0)
	# First dust round the footprint.
	for q: Vector3 in _footprint(site.pos,yaw,plan.box,2.0).slice(0,15,3):
		BodyDust.plume(self,Vector3(q.x,game.field.height(q.x,q.z)+0.5,q.z),3.0)


## A piece `off` m from its rest, its record and body with it.
func _set_off(gate: Dictionary, piece: Dictionary, off: float) -> void:
	var holder: Node3D = piece.holder
	holder.position = (piece.rest as Vector3)+Vector3(0.0,off,0.0)
	piece.record.pos = (gate.root as Node3D).transform*holder.position

func _rise(gate: Dictionary, delta: float) -> void:
	gate.t = float(gate.t)+delta
	var t: float = gate.t
	var root: Node3D = gate.root
	var moved := false
	var done := true
	for piece: Dictionary in gate.pieces:
		var u := (t-float(piece.start))/RISE
		if u < 0.0:
			done = false
			continue
		var holder: Node3D = piece.holder
		var off := 0.0
		if u < 1.0:
			done = false
			var e := 1.0-pow(1.0-u,3.0)
			off = lerpf(-float(piece.depth),OVER,e)
		elif u < 1.0+SETTLE/RISE:
			done = false
			var w := (u-1.0)*RISE/SETTLE
			off = OVER*(1.0-smoothstep(0.0,1.0,w))
		if int(piece.phase) == 2: continue
		_set_off(gate,piece,off)
		moved = true
		var base_y := float(piece.rest.y)
		var at: Vector3 = root.transform*Vector3(piece.rest.x,base_y,piece.rest.z)
		if int(piece.phase) == 0 and off+float(piece.top) > -0.5:
			# Its top breaks the ground: seen and solid from here, a burst of dust and grit.
			piece.phase = 1
			holder.visible = true
			(piece.body as StaticBody3D).collision_layer = game.arches.LAYER
			_burst(gate,piece,at,1.0)
		if int(piece.phase) == 1:
			piece.puff = float(piece.puff)-delta
			if piece.puff <= 0.0 and u < 1.0:
				piece.puff = 0.18
				_burst(gate,piece,at,0.5)
			if u >= 1.0+SETTLE/RISE:
				piece.phase = 2
				_set_off(gate,piece,0.0)
				BodyDust.plume(self,at+Vector3(0.0,0.3,0.0),_size(piece)*0.8)
	if moved: GroundNative.bump_loose()
	if done:
		gate.state = &"standing"

## Dust round a piece's foot (`k` 1 a breach, less a trail).
func _burst(gate: Dictionary, piece: Dictionary, at: Vector3, k: float) -> void:
	var size := _size(piece)
	var n := 3 if k >= 1.0 else 1
	for j in n:
		var a := randf()*TAU
		var r := size*0.5
		var q := at+Vector3(cos(a)*r,0.0,sin(a)*r)
		q.y = game.field.height(q.x,q.z)+0.4
		BodyDust.plume(self,q,size*(0.55+0.35*k))
	if k >= 1.0: _throw_grit(gate,at,size,10)

## A piece's footprint size across, m.
static func _size(piece: Dictionary) -> float:
	var f: AABB = piece.foot
	return clampf(maxf(f.size.x,f.size.z),3.0,12.0)

# --- Grit ---------------------------------------------------------------------

const GritMesh = preload("res://scripts/burrower/grit_mesh.gd")
const BodyDust = preload("res://scripts/breaks/body_dust.gd")
const GRIT_G := 18.0
static var _grit_mesh: Mesh = null

## `n` clods thrown up and out from `at`, falling back into the ground.
func _throw_grit(gate: Dictionary, at: Vector3, size: float, n: int) -> void:
	if _grit_mesh == null:
		_grit_mesh = GritMesh.lump(7,0.45,1)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36,0.30,0.22)
		m.roughness = 1.0
		m.emission_enabled = true
		m.emission = Color(0.16,0.13,0.10)
		_grit_mesh.surface_set_material(0,m)
	for j in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _grit_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := randf()*TAU
		var out := Vector3(cos(a),0.0,sin(a))
		var s := randf_range(0.25,0.7)
		add_child(mi)
		mi.global_transform = Transform3D(Basis.from_euler(Vector3(randf()*TAU,randf()*TAU,0.0)).scaled(Vector3.ONE*s),at+out*size*0.4+Vector3(0.0,0.5,0.0))
		(gate.grit as Array).append({"node":mi,"v":out*randf_range(2.0,6.0)+Vector3(0.0,randf_range(7.0,14.0),0.0),"spin":Vector3(randf()-0.5,randf()-0.5,randf()-0.5)*8.0})

func _grit_step(gate: Dictionary, delta: float) -> void:
	var grit: Array = gate.grit
	for i in range(grit.size()-1,-1,-1):
		var g: Dictionary = grit[i]
		var mi: MeshInstance3D = g.node
		g.v = (g.v as Vector3)+Vector3(0.0,-GRIT_G*delta,0.0)
		var p := mi.global_position+(g.v as Vector3)*delta
		mi.global_position = p
		mi.rotate((g.spin as Vector3).normalized(),(g.spin as Vector3).length()*delta)
		if (g.v as Vector3).y < 0.0 and p.y < game.field.height(p.x,p.z)-0.5:
			mi.queue_free()
			grit.remove_at(i)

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
