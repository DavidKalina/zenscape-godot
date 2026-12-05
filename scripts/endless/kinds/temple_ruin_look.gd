extends RefCounted
## The look of the temple-kit ruin lines (kind `temple_ruin`, temple_ruin.gd):
## the archived aqueduct isle's (studies/aqueduct_isle.tscn at the tag
## archive/before-the-cut, built from the code ruin kit, scripts/ruin_kit.gd).
## Its stone was a weathered charcoal gritstone, a little warm (RuinKit
## STONE 59534d, faces lit as the folk are); its overgrowth was ivy: vine
## curtains hanging from the arches' soffits and the deck's underside, and
## strands draped down the faces from the wall heads (scripts/ruin_growth.gd,
## swaying in shaders/ruin_growth.gdshader), with a little moss on the tops.
##
## Here the Blender kit's pieces keep their shapes; only what is drawn changes:
##   - the stone: the kit's material copied with `isle` on
##     (shaders/temple_stone.gdshader: its pale limestone turned to the
##     isle's charcoal, the moss on its tops the isle's), set as the line's
##     MultiMeshes' material_override, so every other site keeps the kit's
##     own stone;
##   - the ivy: RuinGrowth's own strands (its curtains' and fringes' rule)
##     grown once per piece and variant on the piece's boxes (TempleKit.boxes,
##     the solids the plane hits), in a copy of the growth's material, drawn
##     as MultiMeshes beside the stone's, near only. Never collided.
##
## `--ruin-look=plain`: the previous round's look (the kit's stone, no ivy).
## `--ruin-ivy=0`: the isle's stone without the ivy (to compare cost).

const TempleKit = preload("res://scripts/temple_kit.gd")
const RuinGrowth = preload("res://scripts/ruin_growth.gd")
const LaunchArgs = preload("res://scripts/launch_args.gd")

## The isle's stone (sRGB) for the kit's mean limestone, how much of the
## pieces' own light and dark is kept (temple_stone.gdshader `isle_spread`),
## and the isle's moss on the tops (RuinKit MOSS_LIGHT, a little fresher).
## (Nearly neutral and a little darker than the isle's: Nahanni's low sun
## warms and lifts it as much as the isle's stone was warm.)
const STONE := Color("403e3d")
const SPREAD := 0.7
## The sky's fill on it (temple_stone.gdshader `fill`, the kit's 3.3): the
## isle's stone read in shade at about two thirds of its sunlit tone (its rig
## lit the folk and the ruins softly); under Nahanni's sun a dark stone with
## the kit's fill goes black out of the sun, so it takes much more.
## --isle-fill= and --isle-stone=HEX try others.
const FILL := 44.0
## How far that fill is turned grey (temple_stone.gdshader `isle_fill_grey`):
## so much of a dark stone's light is the fill that out of the sun it takes the
## sky's blue; the isle's shade was a warm grey.
const FILL_GREY := 0.7
## The ivy's sky fill (shaders/ruin_growth.gdshader `fill`, its own 1.25).
const GROWTH_FILL := 8.0
const MOSS := Color(0.31, 0.38, 0.19)
const MOSS_TOP := 0.25
## The kit's weathering, toned to the isle's: its ochre lichen less (the isle
## had almost none), its rain streaks less.
const LICHEN := 0.15
const STREAKS := 0.45

## The ivy's leaves and node spacing as a share over the isle's
## (RuinGrowth `strand` coarse): these pieces are some six times the isle's.
const COARSE := 5.0
## How many variants each piece's ivy has (instances pick by place).
const VARIANTS := 3
## Where the ivy is drawn to (m past the chunk's own radius).
const IVY_REACH := 220.0
## Boxes grown out this far (m, across only) for a strand hugging a face:
## the drawn stone stands a little proud of its boxes (mouldings, worn faces).
const SKIN := 0.45
## A curtain: strands at most (RuinGrowth STRANDS), their spacing (m).
const CURTAIN_STRANDS := 14
const CURTAIN_SPACING := Vector2(0.4,0.6)
## The fringes down the faces from a top edge: strands a row, their spacing.
const FRINGE_STRANDS := Vector2i(6,11)
const FRINGE_SPACING := Vector2(0.35,0.55)

## Each piece's ivy: curtains (how many, longest strand m) under its soffits
## and fringes (how many rows, longest m) down its faces. The curtains stay
## short of the flown openings' middles (the lower viaduct's spans are 38 m
## tall, the upper's 22, the water arches' 34, the street's beams 22 m over
## the way).
const IVY := {
	&"viaduct_arch": {"curtains":6,"curtain_long":9.0,"fringes":7,"fringe_long":16.0},
	&"viaduct_arch_b": {"curtains":5,"curtain_long":8.0,"fringes":6,"fringe_long":14.0},
	&"viaduct_arch_broken": {"curtains":3,"curtain_long":6.0,"fringes":5,"fringe_long":12.0},
	&"viaduct_pier": {"fringes":4,"fringe_long":18.0},
	&"viaduct_pier_stump": {"fringes":3,"fringe_long":10.0},
	&"viaduct_top_arch": {"curtains":4,"curtain_long":5.0,"fringes":5,"fringe_long":10.0},
	&"viaduct_top_arch_b": {"curtains":3,"curtain_long":4.5,"fringes":4,"fringe_long":9.0},
	&"viaduct_top_arch_broken": {"curtains":2,"curtain_long":4.0,"fringes":3,"fringe_long":8.0},
	&"viaduct_top_pier": {"fringes":3,"fringe_long":12.0},
	&"viaduct_top_stump": {"fringes":2,"fringe_long":6.0},
	&"aqueduct_arch": {"curtains":3,"curtain_long":6.0,"fringes":3,"fringe_long":9.0},
	&"aqueduct_arch_b": {"curtains":3,"curtain_long":5.0,"fringes":3,"fringe_long":8.0},
	&"aqueduct_arch_broken": {"curtains":2,"curtain_long":4.0,"fringes":2,"fringe_long":6.0},
	&"aqueduct_pier": {"fringes":3,"fringe_long":12.0},
	&"aqueduct_pier_broken": {"fringes":2,"fringe_long":6.0},
	&"street_arch": {"curtains":3,"curtain_long":4.5,"fringes":4,"fringe_long":9.0},
	&"street_lintel_cross": {"curtains":3,"curtain_long":4.5,"fringes":3,"fringe_long":3.0},
	&"lintel": {"fringes":4,"fringe_long":7.0},
	&"column": {"fringes":3,"fringe_long":14.0},
	&"column_broken": {"fringes":2,"fringe_long":7.0},
	&"tholos_lintel": {"fringes":4,"fringe_long":6.0},
	&"tholos_lintel_l": {"fringes":3,"fringe_long":6.0},
	&"tholos_lintel_r": {"fringes":3,"fringe_long":6.0},
	&"tholos_base": {"fringes":5,"fringe_long":12.0},
}

static var _stone: ShaderMaterial
static var _growth: ShaderMaterial
static var _arrays := {}
static var _meshes := {}
static var _lock := Mutex.new()

## Whether the line takes the isle's look (else the kit's own, as it was).
static func isle() -> bool:
	return not "--ruin-look=plain" in LaunchArgs.user_args()

## Whether it grows the ivy.
static func ivy() -> bool:
	return isle() and not "--ruin-ivy=0" in LaunchArgs.user_args()

## The isle's stone: the kit's material copied, `isle` on. Main thread.
static func stone() -> ShaderMaterial:
	if _stone == null:
		_stone = TempleKit.material().duplicate() as ShaderMaterial
		var tone := STONE
		var fill := FILL
		for a: String in LaunchArgs.user_args():
			if a.begins_with("--isle-fill="): fill = a.get_slice("=",1).to_float()
			elif a.begins_with("--isle-stone="): tone = Color(a.get_slice("=",1))
		_stone.set_shader_parameter("isle",1.0)
		_stone.set_shader_parameter("isle_stone",tone)
		_stone.set_shader_parameter("fill",fill)
		_stone.set_shader_parameter("isle_fill_grey",FILL_GREY)
		_stone.set_shader_parameter("isle_spread",SPREAD)
		_stone.set_shader_parameter("moss_colour",MOSS)
		_stone.set_shader_parameter("moss_top",MOSS_TOP)
		_stone.set_shader_parameter("lichen",LICHEN)
		_stone.set_shader_parameter("streaks",STREAKS)
		growth()
	return _stone

## The ivy's material: the ruins' growth material copied, with the sky's fill
## raised as the stone's (GROWTH_FILL), or a strand out of the sun is black.
static func growth() -> ShaderMaterial:
	if _growth == null:
		_growth = RuinGrowth.material().duplicate() as ShaderMaterial
		var fill := GROWTH_FILL
		for a: String in LaunchArgs.user_args():
			if a.begins_with("--ivy-fill="): fill = a.get_slice("=",1).to_float()
		_growth.set_shader_parameter("fill",fill)
	return _growth

## Which of a piece's ivy variants an instance at `at` (world) wears.
static func variant(at: Vector3) -> int:
	return posmod(hash(Vector3i(at.snapped(Vector3.ONE))),VARIANTS)

## Whether the piece grows ivy.
static func grows(id: StringName) -> bool:
	return IVY.has(id)

## A piece's ivy (RuinGrowth surface arrays in its own frame), [] if none.
## Worker-safe (the kit's boxes are read under its lock), kept once made.
static func arrays(id: StringName, v: int) -> Array:
	var key := "%s/%d" % [id,v]
	_lock.lock()
	var got: Variant = _arrays.get(key)
	_lock.unlock()
	if got != null: return got
	var made := _grow(id,v)
	_lock.lock()
	_arrays[key] = made
	_lock.unlock()
	return made

## The ivy's mesh for `arrays(id, v)`, null if none. Main thread (a mesh made
## on a worker broke RIDs: temple_kit.gd `fill`).
static func mesh(id: StringName, v: int) -> Mesh:
	var key := "%s/%d" % [id,v]
	if _meshes.has(key): return _meshes[key]
	var s := arrays(id,v)
	var m: ArrayMesh = null
	if not s.is_empty():
		m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,s,[],{},RuinGrowth.FORMAT)
		m.surface_set_material(0,growth())
	_meshes[key] = m
	return m

## The ivy's AABB for a piece (its arrays' bounds), for a set's culling box.
static func bounds(id: StringName, v: int) -> AABB:
	var s := arrays(id,v)
	if s.is_empty(): return AABB()
	var vs: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
	var box := AABB(vs[0],Vector3.ZERO)
	for p in vs: box = box.expand(p)
	return box.grow(1.0)

# --- Growing -----------------------------------------------------------------------

## RuinGrowth's strands ask a Build for these: the stone (here the piece's
## boxes), the floor, the random stream and where each growth face goes.
class Grower extends RefCounted:
	var rng := RandomNumberGenerator.new()
	var lean := false
	var level := 1.0
	var weathered := 1.0
	var grow := PackedFloat32Array()
	var boxes: Array[AABB] = []
	var skin: Array[AABB] = []
	var low := -INF
	var hugging := false
	var f := RuinGrowth.Faces.new()

	func kept_clear(_p: Vector3) -> bool:
		return false

	## Inside the stone: the boxes, grown out by SKIN for a strand on a face.
	func _inside(p: Vector3) -> bool:
		for b: AABB in (skin if hugging else boxes):
			if b.has_point(p): return true
		return false

	## How far from `p` along `dir` the stone is, at most `most`.
	func _gap(p: Vector3, dir: Vector3, most: float) -> float:
		var d := 0.0
		while d < most:
			if _inside(p+dir*d): return d
			d += 0.05
		return most

	func floor_at(_x: float, _z: float) -> float:
		return low

	func growth_face(corners: PackedVector3Array, normal: Vector3, colour: Color) -> void:
		RuinGrowth.emit(f,corners,normal,colour,grow)

static func _grow(id: StringName, v: int) -> Array:
	var spec: Dictionary = IVY.get(id,{})
	if spec.is_empty(): return []
	var g := Grower.new()
	g.rng.seed = hash([String(id),v,"isle ivy"])
	g.boxes = TempleKit.boxes(id)
	if g.boxes.is_empty(): return []
	var all := g.boxes[0]
	for b: AABB in g.boxes:
		all = all.merge(b)
		g.skin.append(AABB(b.position-Vector3(SKIN,0.0,SKIN),b.size+Vector3(SKIN*2.0,0.0,SKIN*2.0)))
	# The floor: the piece's foot, or its origin (on the ground) for one that
	# stands over it (a beam, a lintel).
	g.low = minf(all.position.y,0.0)
	_curtains(g,all,int(spec.get("curtains",0)),float(spec.get("curtain_long",0.0)))
	_fringes(g,int(spec.get("fringes",0)),float(spec.get("fringe_long",0.0)))
	if g.f.is_empty(): return []
	return g.f.arrays()

## The undersides: a box's bottom with open air under it (2.5 m at least),
## not the piece's own foot.
static func _undersides(g: Grower, all: AABB) -> Array:
	var out: Array = []
	for b: AABB in g.boxes:
		var y := b.position.y
		# The piece's own foot (a pier, a column on the ground) hangs nothing.
		if y < all.position.y+1.0 and all.position.y < 0.5: continue
		var c := b.get_center()
		var under := Vector3(c.x,y-0.1,c.z)
		if g._inside(under) or g._inside(under+Vector3.DOWN*2.5): continue
		out.append(b)
	return out

## Curtains under the soffits: a row of strands under a box's bottom along
## its longer side (the way an arch's soffit runs through the arch, a beam's
## underside along the beam), longest in the row's middle, hanging free.
static func _curtains(g: Grower, all: AABB, count: int, longest: float) -> void:
	if count <= 0: return
	var under := _undersides(g,all)
	if under.is_empty(): return
	g.hugging = false
	for i in range(count):
		var b: AABB = under[g.rng.randi()%under.size()]
		var y := b.position.y-0.03
		var along_x := b.size.x >= b.size.z
		var way := Vector3.RIGHT if along_x else Vector3.BACK
		var run := b.size.x if along_x else b.size.z
		var c := b.get_center()
		var at := Vector3(c.x,y,c.z)
		if along_x: at.z += g.rng.randf_range(-0.3,0.3)*b.size.z
		else: at.x += g.rng.randf_range(-0.3,0.3)*b.size.x
		var spacing := g.rng.randf_range(CURTAIN_SPACING.x,CURTAIN_SPACING.y)
		var n := clampi(int(run*0.8/spacing),2,CURTAIN_STRANDS)
		var facing := Vector3(-way.z,0.0,way.x)
		for k in range(n):
			var t := (k+0.5)/n
			var p := at+way*((t-0.5)*n*spacing+g.rng.randf_range(-0.08,0.08))
			# Under stone still (a strand off the soffit's end is dropped).
			if not g._inside(p+Vector3.UP*0.15): continue
			var l := longest*(0.45+0.55*sin(PI*t))*g.rng.randf_range(0.55,1.0)
			RuinGrowth.strand(g,p,l,facing,true,COARSE)

## Fringes down the faces: rows of strands from a top's edge whose face falls
## away under it, hugging the face (out round what stands proud), each row
## longest in its middle.
static func _fringes(g: Grower, count: int, longest: float) -> void:
	if count <= 0: return
	# The open tops: a box's top with nothing over it.
	var tops: Array = []
	g.hugging = false
	for b: AABB in g.boxes:
		var c := b.get_center()
		if g._inside(Vector3(c.x,b.end.y+0.2,c.z)): continue
		tops.append(b)
	if tops.is_empty(): return
	for i in range(count):
		for attempt in range(8):
			var b: AABB = tops[g.rng.randi()%tops.size()]
			# One of its four edges, its outward way.
			var out: Vector3 = [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD][g.rng.randi()%4]
			var along := Vector3(out.z,0.0,-out.x).abs()
			var c := b.get_center()
			var edge := Vector3(c.x,b.end.y,c.z)+out*(b.size.x*0.5 if out.x != 0.0 else b.size.z*0.5)
			# The face under the edge must be open air (an outer face, not a joint).
			if g._inside(edge+out*(SKIN+0.15)+Vector3.DOWN*0.5): continue
			var spacing := g.rng.randf_range(FRINGE_SPACING.x,FRINGE_SPACING.y)
			var n := g.rng.randi_range(FRINGE_STRANDS.x,FRINGE_STRANDS.y)
			var long := longest*g.rng.randf_range(0.6,1.0)
			var made := 0
			for k in range(n):
				var t := (k+0.5)/n
				# Along the edge, past this box onto its neighbours (an arch's
				# spandrel is many narrow boxes): each strand from the stone's
				# top over it, the face under it open.
				var at := edge+along*((t-0.5)*n*spacing+g.rng.randf_range(-0.1,0.1))
				g.hugging = false
				var top := _top_at(g,at-out*0.3,b.end.y+0.5,b.end.y-3.0)
				if is_nan(top): continue
				if g._inside(Vector3(at.x,top-0.5,at.z)+out*(SKIN+0.15)): continue
				var l := minf(long*(0.4+0.6*sin(PI*t))*g.rng.randf_range(0.7,1.1),top-g.low-0.5)
				if l < 0.8: continue
				g.hugging = true
				RuinGrowth.strand(g,Vector3(at.x,top+0.02,at.z)+out*(SKIN+0.05),l,out,false,COARSE)
				made += 1
			if made >= 2: break
	g.hugging = false

## The stone's top over `p` (x, z), looking down from `high` to `low`; NAN if none.
static func _top_at(g: Grower, p: Vector3, high: float, low: float) -> float:
	var y := high
	while y > low:
		if g._inside(Vector3(p.x,y,p.z)): return y
		y -= 0.2
	return NAN
