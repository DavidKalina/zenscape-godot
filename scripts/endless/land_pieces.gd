extends RefCounted
## Greybox pieces of land (scripts/pieces/) stamped into a world's generated
## ground: a stamp like the coast's isles (coast_isles.gd). The world profile
## lists them (`pieces`, world_profile.gd); each row places one piece script
## at a world point and heading, and the piece's own `rise(x, z)` (its height
## over the ground it stands on, in its own frame) is added to the map's
## ground inside the piece's `reach()` box. The piece file stays the single
## source of its shape: retuning the study retunes the map.
##
## LandField reads it wherever it reads the isles: `sample`, `height`, `shape`,
## `river_y`, `build_chunk` (every level of detail; the level-0 collision is
## that chunk's heights), `grid` / `peak_grid` (the grass, the horizon's
## shadow, the wind) and the native fast paths' gates (`native_impl_in`,
## `native_band_in`: a box a piece reaches is sampled through LandField).
##
## A piece script has, static:
##   rise(x, z) -> float   its height over the ground at local (x, z), 0 off it
##                         (its edges eased to 0, so the foot meets the ground
##                         with no seam); local -z is the piece's north.
##   reach() -> Rect2      the local box outside which `rise` is 0.
##   dressing() -> Array   optional: [{kind: "waterfall", lip: Vector3 (y over
##                         the ground), out: Vector3, pool: Vector2, pool_y,
##                         pool_r}] for piece_dress.gd.
##
## A row: {"piece": preload(script), "at": Vector2(x, z), "heading": degrees
## clockwise from -z (the flight's --heading), "scale": horizontal and
## vertical (1), "tall": vertical on top of that (1), and optional "across"
## and "along": local x and z on top of `scale` (1 each), to fit a piece to a
## valley narrower than it was built for without changing its height}.
##
## A piece that changes the land's level (scarp.gd: low ground in front, high
## behind) keeps the same contract: its `rise` takes the level change back off
## with a smooth ramp over its reach, so it is 0 at both ends and gathers the
## climb the map's ground already has there into its cliff. Place it where the
## ground climbs about as much as its cliff is tall over its reach.

##
## The bake: a piece's `rise` costs microseconds a call, and the map asks it
## for every vertex of every chunk (and from every chunk's own LandField), so
## each piece is sampled once to a grid in its own frame (BAKE_CELL m a side
## in the world, bilinear between) and `rise` reads the grid: collision, the
## drawn land, the grass and the trees all read the same grid. Its ground (the
## paint grid, PAINT_CELL m) from the optional, static:
##   ground(x, z) -> Color  r its own stone (0..1), g scree, b soil (grass
##                         grows), a unused; else from these where it has them:
##   tint(x, z) -> float    its own stone's share (0..1),
##   scree(x, z) -> float   scree (0..1),
##   soil(x, z) -> float    soil on the stone (0..1), or grassy(x, z) -> bool.
## The stone's colour (sRGB): the row's "stone", else the script's STONE
## constant, else STONE (pale granite). The baked grids are kept for the run
## (shared by every LandField) and on disk under BAKE_DIR, named by the
## piece's file (its text's hash) and the cells, so an edited piece rebakes.
## The map draws it (land_pieces `apply_chunk` into the chunk's arrays, read by
## shaders/endless_ground.gdshader `piece_paint`): a lifted vertex carries the
## river's distance PAINT_MARK (no river there), CUSTOM0.z the stone, .w the
## scree, and its colour the stone's; the shader makes those rock in the map's
## own rock paint and light, coloured as the stone.
## Its trees: the optional static trees() -> Array of {at: Vector3 (local; y
## unused), tall: m (0 the map's own size)}, given to the map's forest
## (tree_plan.gd `area`, the trees' plan near the eye), which keeps its own
## off the piece's stone and scree (`bare`).

## Lifted less than this (m), the land is the map's own (river, trees).
const LIFTED := 0.5
## The bake's cells (world m): the rise's (level 0 draws and collides at 1 m),
## and the paint's.
const BAKE_CELL := 1.0
const PAINT_CELL := 2.0
const BAKE_VERSION := 2
const BAKE_DIR := "user://piece_bake"
## Pale granite (sRGB).
const STONE := Color(0.80,0.77,0.71)
## The river distance a painted vertex carries (the shader's mark: no river
## is ever this far).
const PAINT_MARK := 2000.0
## Stone or scree at least this (0..1): the forest keeps off.
const BARE := 0.4

## The bakes, by key (shared by every LandField in the run).
static var _bakes := {}
static var _bake_lock := Mutex.new()
## The last load's bake time (ms, 0 when every grid came from memory or disk).
static var bake_ms := 0.0

var _script: Array = []
var _cx := PackedFloat64Array()
var _cz := PackedFloat64Array()
var _ca := PackedFloat64Array()
var _sa := PackedFloat64Array()
var _scale := PackedFloat64Array()
## The horizontal scale across (local x) and along (local z).
var _sx := PackedFloat64Array()
var _sz := PackedFloat64Array()
var _tall := PackedFloat64Array()
## The local reach, and the world box round it (x0, z0, x1, z1 a row).
var _local: Array[Rect2] = []
var _box := PackedFloat64Array()
## Each piece's baked rise (local grid: origin, cell, size) and paint
## (stone, scree, soil bytes), and its stone's colour.
var _bh: Array[PackedFloat32Array] = []
var _bp: Array[PackedByteArray] = []
var _bo: Array[Vector2] = []
var _bc := PackedFloat64Array()
var _bn: Array[Vector2i] = []
var _pc := PackedFloat64Array()
var _pn: Array[Vector2i] = []
var _stone: Array[Color] = []

## What the last `apply` moved: its rise over the ground (m).
var last_lift := 0.0

## The world's pieces, or null where it lists none (every other world pays
## nothing).
static func make(world: RefCounted) -> RefCounted:
	if world == null: return null
	var rows: Variant = world.get("pieces")
	if rows == null or (rows as Array).is_empty(): return null
	if "--pieces=0" in preload("res://scripts/launch_args.gd").user_args(): return null
	return new(rows as Array)

func _init(rows: Array) -> void:
	bake_ms = 0.0
	for row: Dictionary in rows:
		var s: Script = row.piece
		var at: Vector2 = row.get("at",Vector2.ZERO)
		var h := deg_to_rad(float(row.get("heading",0.0)))
		var sc := maxf(float(row.get("scale",1.0)),0.01)
		_script.append(s)
		_cx.append(at.x)
		_cz.append(at.y)
		_ca.append(cos(h))
		_sa.append(sin(h))
		_scale.append(sc)
		_sx.append(sc*maxf(float(row.get("across",1.0)),0.01))
		_sz.append(sc*maxf(float(row.get("along",1.0)),0.01))
		_tall.append(float(row.get("tall",1.0)))
		var r: Rect2 = s.reach()
		_local.append(r)
		# The world box: the local box's corners turned and scaled.
		var lo := Vector2(INF,INF)
		var hi := -lo
		for c: Vector2 in [r.position,r.position+Vector2(r.size.x,0.0),r.end,r.position+Vector2(0.0,r.size.y)]:
			var w := to_world(_cx.size()-1,c)
			lo = lo.min(w)
			hi = hi.max(w)
		_box.append_array([lo.x,lo.y,hi.x,hi.y])
		# The bake, its cells in local units (the finer scale's).
		var most := maxf(_sx[_sx.size()-1],_sz[_sz.size()-1])
		var b := bake_of(s,BAKE_CELL/most,PAINT_CELL/most)
		_bh.append(b.h)
		_bp.append(b.p)
		_bo.append(r.position)
		_bc.append(float(b.cell))
		_bn.append(Vector2i(int(b.nx),int(b.nz)))
		_pc.append(float(b.pcell))
		_pn.append(Vector2i(int(b.pnx),int(b.pnz)))
		var consts: Dictionary = s.get_script_constant_map()
		_stone.append(row.get("stone",consts.get("STONE",STONE)))

## How many pieces.
func count() -> int:
	return _script.size()

## Piece `i`'s local point (x, z) in world XZ.
func to_world(i: int, p: Vector2) -> Vector2:
	var q := Vector2(p.x*_sx[i],p.y*_sz[i])
	return Vector2(_cx[i]+q.x*_ca[i]-q.y*_sa[i],_cz[i]+q.x*_sa[i]+q.y*_ca[i])

## World XZ (x, z) in piece `i`'s local frame.
func to_local(i: int, x: float, z: float) -> Vector2:
	var dx := x-_cx[i]
	var dz := z-_cz[i]
	return Vector2((dx*_ca[i]+dz*_sa[i])/_sx[i],(dz*_ca[i]-dx*_sa[i])/_sz[i])

## Piece `i`'s script, its vertical and horizontal scale and its heading's
## (cos, sin) (for the dressing).
func script_of(i: int) -> Script:
	return _script[i]

func tall_of(i: int) -> float:
	return _tall[i]

func scale_of(i: int) -> float:
	return _scale[i]

## A local direction of piece `i` (x, z) in world XZ.
func dir_to_world(i: int, d: Vector2) -> Vector2:
	return Vector2(d.x*_ca[i]-d.y*_sa[i],d.x*_sa[i]+d.y*_ca[i])

## Whether (x, z) lies in any piece's box.
func reaches(x: float, z: float) -> bool:
	for i in _script.size():
		var b := i*4
		if x >= _box[b] and x <= _box[b+2] and z >= _box[b+1] and z <= _box[b+3]: return true
	return false

## Whether a site of reach `r` at (x, z) keeps clear of every piece's box.
func clear(x: float, z: float, r := 0.0) -> bool:
	for i in _script.size():
		var b := i*4
		if x+r >= _box[b] and x-r <= _box[b+2] and z+r >= _box[b+1] and z-r <= _box[b+3]: return false
	return true

## Whether the box (x0, z0)..(x1, z1) meets any piece's box.
func meets(x0: float, z0: float, x1: float, z1: float) -> bool:
	for i in _script.size():
		var b := i*4
		if x1 >= _box[b] and x0 <= _box[b+2] and z1 >= _box[b+1] and z0 <= _box[b+3]: return true
	return false

## The pieces' rise at world (x, z) (m, summed).
func rise(x: float, z: float) -> float:
	var up := 0.0
	for i in _script.size():
		var b := i*4
		if x < _box[b] or x > _box[b+2] or z < _box[b+1] or z > _box[b+3]: continue
		var p := to_local(i,x,z)
		up += _baked(i,p.x,p.y)*_tall[i]*_scale[i]
	return up

## Vector2(world height, meadow) `got` with the pieces on it at (x, z).
func apply(got: Vector2, x: float, z: float) -> Vector2:
	last_lift = rise(x,z)
	got.x += last_lift
	return got

# --- The land's arrays ------------------------------------------------------------

## The pieces' pass over a chunk's arrays (LandField.build_chunk's): heights,
## then the normals and colours round what moved, the skirt's copies.
func apply_chunk(field: Object, impl: Object, made: Dictionary, x0: float, z0: float, step: float, cells: int, skirt_drop: float) -> void:
	var n := cells+1
	var w := n+2
	var heights: PackedFloat32Array = made.heights
	var hs := PackedFloat32Array()
	var mv := PackedByteArray()
	hs.resize(w*w)
	mv.resize(w*w)
	var any := false
	for j in w:
		for i in w:
			var x := x0+(i-1)*step
			var z := z0+(j-1)*step
			var k := j*w+i
			var inner := i >= 1 and i <= n and j >= 1 and j <= n
			var up := rise(x,z) if reaches(x,z) else 0.0
			if not inner:
				# The rim (one sample out): read through the field, below, only
				# where a redrawn vertex's normal needs it.
				hs[k] = NAN
				if up != 0.0: mv[k] = 1
				continue
			hs[k] = heights[(j-1)*n+i-1]+up
			if up != 0.0:
				mv[k] = 1
				any = true
	if not any: return
	for j in w:
		for i in w:
			var k := j*w+i
			if not is_nan(hs[k]): continue
			var near := false
			for d: int in [k-1,k+1,k-w,k+w]:
				if d < 0 or d >= w*w: continue
				var di := d%w
				var dj := d/w
				if di < 1 or di > n or dj < 1 or dj > n: continue
				if mv[d]+mv[d-1]+mv[d+1]+mv[d-w]+mv[d+w] > 0: near = true
			hs[k] = float(field.height(x0+(i-1)*step,z0+(j-1)*step)) if near else 0.0
	var verts: PackedVector3Array = made.verts
	var normals: PackedVector3Array = made.normals
	var colours: PackedColorArray = made.colours
	var carved: PackedByteArray = made.carved
	var river: PackedFloat32Array = made.river
	var ms: PackedColorArray = colours
	# The vertices the paint is asked for: all that moved or touch one that did.
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var ys := PackedFloat32Array()
	var ups := PackedFloat32Array()
	var mds := PackedFloat32Array()
	var ids := PackedInt32Array()
	var lifted := PackedInt32Array()
	for j in n:
		for i in n:
			var k := (j+1)*w+i+1
			if mv[k]+mv[k-1]+mv[k+1]+mv[k-w]+mv[k+w] == 0: continue
			var v := j*n+i
			var y := hs[k]
			var nrm := Vector3(hs[k-1]-hs[k+1],2.0*step,hs[k-w]-hs[k+w]).normalized()
			normals[v] = nrm
			heights[v] = y
			verts[v] = Vector3(i*step,y,j*step)
			xs.append(x0+i*step)
			zs.append(z0+j*step)
			ys.append(y)
			ups.append(nrm.y)
			mds.append(ms[v].a)
			ids.append(v)
			if mv[k] == 0: continue
			# No river on the piece; its mark for the shader's paint.
			river[v*3] = PAINT_MARK
			river[v*3+1] = 0.0
			lifted.append(ids.size()-1)
	if not ids.is_empty():
		var cs: PackedColorArray = field.colours(xs,zs,ys,ups,mds)
		for q in ids.size():
			var c := cs[q]
			c.a = mds[q]
			colours[ids[q]] = c
		# The piece's ground on what it lifted: its stone and scree in
		# CUSTOM0.zw (no river's flow there), the stone's colour in the
		# vertex colour where it shows (the map's grass keeps its own).
		for q: int in lifted:
			var v := ids[q]
			var g := ground(xs[q],zs[q])
			var st := g.r if g.a >= 0.0 else 0.0
			var sc := g.g if g.a >= 0.0 else 0.0
			carved[v*4+2] = roundi(st*255.0)
			carved[v*4+3] = roundi(sc*255.0)
			if st+sc > 0.004:
				var col := stone_of(int(g.a))
				col.a = mds[q]
				colours[v] = col
	for e in 4:
		for t in n:
			var from: int = t if e == 0 else (t*n+cells if e == 1 else (cells*n+t if e == 2 else t*n))
			var k := ((from/n)+1)*w+(from%n)+1
			if mv[k]+mv[k-1]+mv[k+1]+mv[k-w]+mv[k+w] == 0: continue
			var sv := n*n+e*n+t
			verts[sv] = verts[from]-Vector3(0.0,skirt_drop,0.0)
			normals[sv] = normals[from]
			colours[sv] = colours[from]
			for q in 4: carved[sv*4+q] = carved[from*4+q]
			river[sv*3] = river[from*3]
			river[sv*3+1] = -river[from*3+1]
			river[sv*3+2] = river[from*3+2]
	made.heights = heights
	made.verts = verts
	made.normals = normals
	made.colours = colours
	made.carved = carved
	made.river = river

## The pieces' pass over LandField.grid's arrays (the grass's, the horizon's).
func apply_grid(got: Dictionary, x0: float, z0: float, step: float, nx: int, nz: int, pad: int) -> void:
	var hs: PackedFloat32Array = got.heights
	var rs: PackedFloat32Array = got.get("river",PackedFloat32Array())
	for j in nz:
		for i in nx:
			var x := x0+(i-pad)*step
			var z := z0+(j-pad)*step
			if not reaches(x,z): continue
			var up := rise(x,z)
			if up == 0.0: continue
			var k := j*nx+i
			hs[k] += up
			if not rs.is_empty() and up > LIFTED: rs[k] = 1000.0
	got.heights = hs
	if not rs.is_empty(): got.river = rs

# --- The bake -----------------------------------------------------------------

## Piece `i`'s baked rise at local (x, z) (bilinear; 0 off its grid).
func _baked(i: int, x: float, z: float) -> float:
	var o := _bo[i]
	var c := _bc[i]
	var n := _bn[i]
	var fx := (x-o.x)/c
	var fz := (z-o.y)/c
	if fx < 0.0 or fz < 0.0 or fx > n.x-1 or fz > n.y-1: return 0.0
	var gi := mini(int(fx),n.x-2)
	var gj := mini(int(fz),n.y-2)
	var tx := fx-gi
	var tz := fz-gj
	var h := _bh[i]
	var k := gj*n.x+gi
	var a := h[k]+(h[k+1]-h[k])*tx
	var b := h[k+n.x]+(h[k+n.x+1]-h[k+n.x])*tx
	return a+(b-a)*tz

## Piece `i`'s baked ground at local (x, z): Color(stone, scree, soil) (0..1,
## bilinear; 0 off its grid).
func _ground_baked(i: int, x: float, z: float) -> Color:
	var o := _bo[i]
	var c := _pc[i]
	var n := _pn[i]
	var fx := (x-o.x)/c
	var fz := (z-o.y)/c
	if fx < 0.0 or fz < 0.0 or fx > n.x-1 or fz > n.y-1: return Color(0,0,0,0)
	var gi := mini(int(fx),n.x-2)
	var gj := mini(int(fz),n.y-2)
	var tx := fx-gi
	var tz := fz-gj
	var p := _bp[i]
	var out := Color(0,0,0,0)
	for ch in 3:
		var k := (gj*n.x+gi)*3+ch
		var k2 := k+n.x*3
		var a := lerpf(p[k],p[k+3],tx)
		var b := lerpf(p[k2],p[k2+3],tx)
		out[ch] = lerpf(a,b,tz)/255.0
	return out

## The pieces' ground at world (x, z): Color(stone, scree, soil, the piece's
## index, or -1 where no piece paints).
func ground(x: float, z: float) -> Color:
	var best := Color(0,0,0,-1)
	for i in _script.size():
		var b := i*4
		if x < _box[b] or x > _box[b+2] or z < _box[b+1] or z > _box[b+3]: continue
		var p := to_local(i,x,z)
		var g := _ground_baked(i,p.x,p.y)
		if maxf(g.r,g.g)+g.b > maxf(best.r,best.g)+best.b:
			best = g
			best.a = i
	return best

## Piece `i`'s stone colour (sRGB).
func stone_of(i: int) -> Color:
	return _stone[i]

## Whether (x, z) is a piece's bare stone or scree (the forest keeps off).
func bare(x: float, z: float) -> bool:
	if not reaches(x,z): return false
	var g := ground(x,z)
	return g.a >= 0.0 and maxf(g.r,g.g) > BARE

## The pieces' own trees in the world box (x0, z0)..(x1, z1): Vector3(x, z,
## size, 0 the map's own).
func trees_in(x0: float, z0: float, x1: float, z1: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in _script.size():
		var b := i*4
		if x1 < _box[b] or x0 > _box[b+2] or z1 < _box[b+1] or z0 > _box[b+3]: continue
		for t: Vector3 in trees_of(i):
			if t.x >= x0 and t.x < x1 and t.y >= z0 and t.y < z1: out.append(t)
	return out

## Piece `i`'s trees in the world (Vector3(x, z, size)), kept for the run.
static var _trees := {}
func trees_of(i: int) -> PackedVector3Array:
	var s: Script = _script[i]
	var key := "%s|%f|%f|%f|%f|%f" % [s.resource_path,_cx[i],_cz[i],_ca[i],_sx[i],_sz[i]]
	_bake_lock.lock()
	var got: Variant = _trees.get(key)
	_bake_lock.unlock()
	if got != null: return got
	var out := PackedVector3Array()
	if s.has_method("trees"):
		for t: Variant in s.trees():
			var l := Vector2.ZERO
			var size := 0.0
			if t is Vector3:
				l = Vector2(t.x,t.y)
				size = t.z
			elif t is Vector2: l = t
			elif t is Dictionary:
				var at: Variant = t.get("at",Vector2.ZERO)
				l = Vector2(at.x,at.z) if at is Vector3 else at
				size = float(t.get("tall",t.get("size",0.0)))
			else: continue
			var w := to_world(i,l)
			out.append(Vector3(w.x,w.y,size*_scale[i]))
	_bake_lock.lock()
	_trees[key] = out
	_bake_lock.unlock()
	return out

## The bake of piece script `s` at cells `cell` (rise) and `pcell` (paint),
## local units: from this run's, else from disk, else made (threaded on the
## main thread) and kept. Keyed by the file's text, so an edited piece
## rebakes (a piece's preloaded helpers are not in the key).
static func bake_of(s: Script, cell: float, pcell: float) -> Dictionary:
	var path := s.resource_path
	var src := FileAccess.get_file_as_string(path)
	var key := "%s_%s_%d_%d_v%d" % [path.get_file().get_basename(),src.md5_text().substr(0,12),roundi(cell*1000.0),roundi(pcell*1000.0),BAKE_VERSION]
	_bake_lock.lock()
	var got: Variant = _bakes.get(key)
	if got == null:
		got = _load_bake(key)
		if got == null:
			var t := Time.get_ticks_usec()
			got = _make_bake(s,cell,pcell)
			bake_ms += (Time.get_ticks_usec()-t)/1000.0
			if src != "": _save_bake(key,got)
		_bakes[key] = got
	_bake_lock.unlock()
	return got

static func _load_bake(key: String) -> Variant:
	var path := "%s/%s.bin" % [BAKE_DIR,key]
	if not FileAccess.file_exists(path): return null
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null: return null
	var got: Variant = f.get_var()
	if not (got is Dictionary) or not (got as Dictionary).has("h"): return null
	return got

static func _save_bake(key: String, b: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(BAKE_DIR)
	var f := FileAccess.open("%s/%s.bin" % [BAKE_DIR,key],FileAccess.WRITE)
	if f != null: f.store_var(b)

## The piece's ground at local (x, z): its `ground`, else from tint, scree
## and soil (or grassy).
static func ground_of(s: Script, x: float, z: float) -> Color:
	if s.has_method("ground"): return s.ground(x,z)
	var st := clampf(float(s.tint(x,z)),0.0,1.0) if s.has_method("tint") else 0.0
	var sc := clampf(float(s.scree(x,z)),0.0,1.0) if s.has_method("scree") else 0.0
	var so := 0.0
	if s.has_method("soil"): so = clampf(float(s.soil(x,z)),0.0,1.0)
	elif s.has_method("grassy"): so = 1.0 if s.grassy(x,z) else 0.0
	return Color(st*(1.0-so),sc*(1.0-so),so,0.0)

static func _make_bake(s: Script, cell: float, pcell: float) -> Dictionary:
	var r: Rect2 = s.reach()
	var nx := int(ceil(r.size.x/cell))+1
	var nz := int(ceil(r.size.y/cell))+1
	var pnx := int(ceil(r.size.x/pcell))+1
	var pnz := int(ceil(r.size.y/pcell))+1
	# The piece's lazy caches made here, before any worker reads them.
	var mid := r.get_center()
	s.rise(mid.x,mid.y)
	ground_of(s,mid.x,mid.y)
	var hrows: Array = []
	hrows.resize(nz)
	var prows: Array = []
	prows.resize(pnz)
	var hjob := func(j: int) -> void:
		var row := PackedFloat32Array()
		row.resize(nx)
		var z := r.position.y+j*cell
		for i in nx: row[i] = float(s.rise(r.position.x+i*cell,z))
		hrows[j] = row
	# The paint's cells a whole number of the rise's: its rise read from them.
	var every := maxi(roundi(pcell/cell),1)
	pcell = cell*every
	pnx = int(ceil(r.size.x/pcell))+1
	pnz = int(ceil(r.size.y/pcell))+1
	var pjob := func(j: int) -> void:
		var row := PackedByteArray()
		row.resize(pnx*3)
		var z := r.position.y+j*pcell
		var hrow: PackedFloat32Array = hrows[mini(j*every,nz-1)]
		for i in pnx:
			var x := r.position.x+i*pcell
			if absf(hrow[mini(i*every,nx-1)]) < 0.05: continue
			var g := ground_of(s,x,z)
			row[i*3] = roundi(clampf(g.r,0.0,1.0)*255.0)
			row[i*3+1] = roundi(clampf(g.g,0.0,1.0)*255.0)
			row[i*3+2] = roundi(clampf(g.b,0.0,1.0)*255.0)
		prows[j] = row
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		var a := WorkerThreadPool.add_group_task(hjob,nz,-1,true,"piece bake")
		WorkerThreadPool.wait_for_group_task_completion(a)
		var b := WorkerThreadPool.add_group_task(pjob,pnz,-1,true,"piece paint bake")
		WorkerThreadPool.wait_for_group_task_completion(b)
	else:
		for j in nz: hjob.call(j)
		for j in pnz: pjob.call(j)
	var h := PackedFloat32Array()
	for row: PackedFloat32Array in hrows: h.append_array(row)
	var p := PackedByteArray()
	for row: PackedByteArray in prows: p.append_array(row)
	return {"h": h, "p": p, "cell": cell, "nx": nx, "nz": nz, "pcell": pcell, "pnx": pnx, "pnz": pnz}
