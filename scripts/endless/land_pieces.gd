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
## each placed piece is sampled once to a grid on the world's own whole metres
## (BAKE_CELL, bilinear between) and `rise` reads the grid. Every chunk vertex
## (whole metres at every level) is a grid node, so the drawn land and its
## collision take the piece's own rise there exactly; the grass and the trees
## read the same grid. The bake runs on the worker pool while the first frames
## run; until it is done `rise` asks the piece itself (the same values, slower).
## Its ground (the paint grid, PAINT_CELL m) from the optional, static:
##   ground(x, z) -> Color  r its own stone (0..1), g scree, b soil (grass
##                         grows), a unused; else from these where it has them:
##   tint(x, z) -> float    its own stone's share (0..1),
##   scree(x, z) -> float   scree (0..1),
##   soil(x, z) -> float    soil on the stone (0..1), or grassy(x, z) -> bool;
##   shade(x, z) -> float   optional: the stone colour's brightness there (1
##                         plain; a piece's beds as bands), 0..2.
## The stone's colour (sRGB): the row's "stone", else the script's STONE
## constant, else STONE (pale granite). The baked grids are kept for the run
## (shared by every LandField) and on disk under BAKE_DIR, named by the
## piece's file, the hash of its text and of the files it preloads, and its
## placement, so an edited or moved piece rebakes.
## The map draws it (land_pieces `apply_chunk` into the chunk's arrays, read by
## shaders/endless_ground.gdshader `piece_paint`): a lifted vertex carries the
## river's distance PAINT_MARK (no river there), CUSTOM0.z the stone, .w the
## scree, and its colour the stone's; the shader makes those rock in the map's
## own rock paint and light, coloured as the stone.
## Levelling the map's own ground (optional, static, for ground the piece does
## not lift: a craggy toe under its line, mounds in its water):
##   level(x, z) -> Vector2 (weight 0..1, a world height in m) at local
##                         (x, z): the finished ground (the map's with every
##                         rise on it) is drawn toward that height by that
##                         weight, h + w*(y - h), so the map's own bumps go
##                         wherever the weight is 1 and blend out with it;
##   level_reach() -> Array of Rect2  the local boxes outside which the
##                         weight is 0.
## The height is the map's own (it does not scale with the row), so a levelled
## piece fits its row only. It is sampled once to grids (LEVEL_CELL m, kept on
## disk with the bake) and read wherever the rise is: the drawn land, its
## collision, the grass and `rise`'s callers through `apply`. A levelled vertex
## counts as the piece's (its mark, no river), painted the map's way where the
## piece paints no stone or scree.
## Its trees: the optional static trees() -> Array of {at: Vector3 (local; y
## unused), tall: m (0 the map's own size)}, given to the map's forest
## (tree_plan.gd `area`, the trees' plan near the eye), which keeps its own
## off the piece's stone and scree (`bare`).

## Lifted less than this (m), the land is the map's own (river, trees).
const LIFTED := 0.5
## The paint's cells (world m, even); the rise's are the world's whole metres.
const PAINT_CELL := 2
## The levelling grids' cells (world m).
const LEVEL_CELL := 4.0
const BAKE_VERSION := 4
const BAKE_DIR := "user://piece_bake"
## Pale granite (sRGB).
const STONE := Color(0.79,0.78,0.75)
## The river distance a painted vertex carries (the shader's mark: no river
## is ever this far).
const PAINT_MARK := 2000.0
## Stone or scree at least this (0..1): the forest keeps off.
const BARE := 0.4

## One placed piece's bake: its rise on the world's whole metres from (ox, oz)
## (nx by nz, m), and its paint on the same nodes (stone, scree, soil, shade
## bytes; shade 128 is 1), made every PAINT_CELL m and filled between. Made on
## the worker pool; `ready` once both are whole.
class Bake extends RefCounted:
	var key := ""
	var ox := 0
	var oz := 0
	var nx := 0
	var nz := 0
	var pnx := 0
	var pnz := 0
	var h := PackedFloat32Array()
	var p := PackedByteArray()
	var ready := false
	var task := -1
	var waited := true
	var left := 0
	var hrows: Array = []
	var prows: Array = []
	var started := 0
	var ms := 0.0
	var lock := Mutex.new()

## The bakes, by key (shared by every LandField in the run).
static var _bakes := {}
static var _bake_lock := Mutex.new()
## The last bake's time (ms, on the pool; 0 when every grid came from memory
## or disk), and the last load's own time spent on the bakes (ms).
static var bake_ms := 0.0
static var load_ms := 0.0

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
## The rise's world metres per piece unit of `rise` (tall times scale).
var _k := PackedFloat64Array()
## The local reach, and the world box round it (x0, z0, x1, z1 a row).
var _local: Array[Rect2] = []
var _box := PackedFloat64Array()
## Each piece's bake, and, once it is ready, its grids taken here (1 in _got).
var _bk: Array[Bake] = []
var _got := PackedByteArray()
var _wh: Array[PackedFloat32Array] = []
var _wp: Array[PackedByteArray] = []
## Per piece: ox, oz, nx, nz, pnx, pnz.
var _wn := PackedInt32Array()
var _lock := Mutex.new()
var _stone: Array[Color] = []
## The levelling grids (`level`): per grid its world origin, cell count and
## its weights and heights; and the world box round them all (none: _lany off).
var _lg: Array[Dictionary] = []
## The same flattened for `_level`, read per height call: per grid
## [ox, oz, nx, nz, x1, z1] in _lgh, its weights and heights in _lgw, _lgy.
var _lgh := PackedFloat32Array()
var _lgw: Array[PackedFloat32Array] = []
var _lgy: Array[PackedFloat32Array] = []
var _lbox := PackedFloat64Array([INF,INF,-INF,-INF])
var _lany := false

## What the last `apply` or `lift` moved: its rise over the ground (m).
var last_lift := 0.0
## The box round every piece's box (x0, z0, x1, z1): a caller's one test
## before `lift` (outside it nothing moves).
var box_all := PackedFloat64Array([INF,INF,-INF,-INF])
## How many pieces, and whether every bake is taken (`lift`'s fast path).
var _n := 0
var _all := false

## The world's pieces, or null where it lists none (every other world pays
## nothing).
static func make(world: RefCounted) -> RefCounted:
	if world == null: return null
	var rows: Variant = world.get("pieces")
	if rows == null or (rows as Array).is_empty(): return null
	if "--pieces=0" in preload("res://scripts/launch_args.gd").user_args(): return null
	return new(rows as Array)

func _init(rows: Array) -> void:
	var t0 := Time.get_ticks_usec()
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
		_k.append(_tall[_tall.size()-1]*sc)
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
		var b := _bake_for(_script.size()-1)
		_bk.append(b)
		_got.append(0)
		_wh.append(PackedFloat32Array())
		_wp.append(PackedByteArray())
		_wn.append_array([b.ox,b.oz,b.nx,b.nz,b.pnx,b.pnz])
		var consts: Dictionary = s.get_script_constant_map()
		_stone.append(row.get("stone",consts.get("STONE",STONE)))
		# Its levelling: its grids, and the piece's box grown round them (the
		# bake keeps to the rise's box, made above).
		if s.has_method("level") and s.has_method("level_reach"):
			var i := _script.size()-1
			for g: Dictionary in _level_for(i,b.key):
				_lg.append(g)
				_lgh.append_array([float(g.ox),float(g.oz),float(g.nx),float(g.nz),float(g.ox)+(int(g.nx)-1)*LEVEL_CELL,float(g.oz)+(int(g.nz)-1)*LEVEL_CELL])
				_lgw.append(g.w)
				_lgy.append(g.y)
				var gb := [float(g.ox),float(g.oz),float(g.ox)+(int(g.nx)-1)*LEVEL_CELL,float(g.oz)+(int(g.nz)-1)*LEVEL_CELL]
				for q in 2:
					_lbox[q] = minf(_lbox[q],gb[q])
					_lbox[q+2] = maxf(_lbox[q+2],gb[q+2])
					_box[i*4+q] = minf(_box[i*4+q],gb[q])
					_box[i*4+q+2] = maxf(_box[i*4+q+2],gb[q+2])
				_lany = true
	_n = _script.size()
	for i in _n:
		for q in 2:
			box_all[q] = minf(box_all[q],_box[i*4+q])
			box_all[q+2] = maxf(box_all[q+2],_box[i*4+q+2])
	load_ms = (Time.get_ticks_usec()-t0)/1000.0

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
	if _all:
		# Every bake taken: `_grid` inlined (as in `lift`).
		for i in _n:
			var b := i*4
			if x < _box[b] or x > _box[b+2] or z < _box[b+1] or z > _box[b+3]: continue
			var o := i*6
			var fx := x-_wn[o]
			var fz := z-_wn[o+1]
			var nx := _wn[o+2]
			var nz := _wn[o+3]
			if fx < 0.0 or fz < 0.0 or fx > nx-1 or fz > nz-1: continue
			var gi := mini(int(fx),nx-2)
			var gj := mini(int(fz),nz-2)
			var tx := fx-gi
			var tz := fz-gj
			var hs := _wh[i]
			var k := gj*nx+gi
			var a := hs[k]+(hs[k+1]-hs[k])*tx
			var c := hs[k+nx]+(hs[k+nx+1]-hs[k+nx])*tx
			up += a+(c-a)*tz
		return up
	for i in _script.size():
		var b := i*4
		if x < _box[b] or x > _box[b+2] or z < _box[b+1] or z > _box[b+3]: continue
		up += _grid(i,x,z) if _have(i) else _rise_own(i,x,z)
	return up

## Vector2(world height, meadow) `got` with the pieces on it at (x, z).
func apply(got: Vector2, x: float, z: float) -> Vector2:
	last_lift = rise(x,z)
	if _lany: last_lift += _level(x,z,got.x+last_lift)
	got.x += last_lift
	return got

## What the pieces add to the ground `h` at world (x, z) (m; also in
## last_lift): `apply`'s sum, the same operations in the same order, in one
## call (the height query's path; `rise`, `_grid` and `_level` inlined, read
## off the baked grids once every bake is taken).
func lift(h: float, x: float, z: float) -> float:
	if not _all:
		last_lift = rise(x,z)
		if _lany: last_lift += _level(x,z,h+last_lift)
		_all = true
		for i in _n:
			if _got[i] == 0:
				_all = false
				break
		return last_lift
	var up := 0.0
	for i in _n:
		var b := i*4
		if x < _box[b] or x > _box[b+2] or z < _box[b+1] or z > _box[b+3]: continue
		var o := i*6
		var fx := x-_wn[o]
		var fz := z-_wn[o+1]
		var nx := _wn[o+2]
		var nz := _wn[o+3]
		if fx < 0.0 or fz < 0.0 or fx > nx-1 or fz > nz-1: continue
		var gi := mini(int(fx),nx-2)
		var gj := mini(int(fz),nz-2)
		var tx := fx-gi
		var tz := fz-gj
		var hs := _wh[i]
		var k := gj*nx+gi
		var a := hs[k]+(hs[k+1]-hs[k])*tx
		var c := hs[k+nx]+(hs[k+nx+1]-hs[k+nx])*tx
		up += a+(c-a)*tz
	if _lany and x >= _lbox[0] and x <= _lbox[2] and z >= _lbox[1] and z <= _lbox[3]:
		var hh := h+up
		var c := 0.0
		for q in _lgw.size():
			var o := q*6
			if x < _lgh[o] or z < _lgh[o+1] or x > _lgh[o+4] or z > _lgh[o+5]: continue
			var fx := (x-_lgh[o])/LEVEL_CELL
			var fz := (z-_lgh[o+1])/LEVEL_CELL
			var nx := int(_lgh[o+2])
			var gi := mini(int(fx),nx-2)
			var gj := mini(int(fz),int(_lgh[o+3])-2)
			var tx := fx-gi
			var tz := fz-gj
			var k := gj*nx+gi
			var ws := _lgw[q]
			var w := lerpf(lerpf(ws[k],ws[k+1],tx),lerpf(ws[k+nx],ws[k+nx+1],tx),tz)
			if w <= 0.0: continue
			var ys := _lgy[q]
			var y := lerpf(lerpf(ys[k],ys[k+1],tx),lerpf(ys[k+nx],ys[k+nx+1],tx),tz)
			c += w*(y-(hh+c))
		up += c
	last_lift = up
	return up

## What the levelling adds to the finished ground `h` at world (x, z) (m).
func _level(x: float, z: float, h: float) -> float:
	if x < _lbox[0] or x > _lbox[2] or z < _lbox[1] or z > _lbox[3]: return 0.0
	var c := 0.0
	for q in _lgw.size():
		var o := q*6
		if x < _lgh[o] or z < _lgh[o+1] or x > _lgh[o+4] or z > _lgh[o+5]: continue
		var fx := (x-_lgh[o])/LEVEL_CELL
		var fz := (z-_lgh[o+1])/LEVEL_CELL
		var nx := int(_lgh[o+2])
		var gi := mini(int(fx),nx-2)
		var gj := mini(int(fz),int(_lgh[o+3])-2)
		var tx := fx-gi
		var tz := fz-gj
		var k := gj*nx+gi
		var ws := _lgw[q]
		var w := lerpf(lerpf(ws[k],ws[k+1],tx),lerpf(ws[k+nx],ws[k+nx+1],tx),tz)
		if w <= 0.0: continue
		var ys := _lgy[q]
		var y := lerpf(lerpf(ys[k],ys[k+1],tx),lerpf(ys[k+nx],ys[k+nx+1],tx),tz)
		c += w*(y-(h+c))
	return c

## Whether the box (x0, z0)..(x1, z1) meets the levelling.
func _level_meets(x0: float, z0: float, x1: float, z1: float) -> bool:
	return _lany and x1 >= _lbox[0] and x0 <= _lbox[2] and z1 >= _lbox[1] and z0 <= _lbox[3]

## The levelling over the lattice x0 + i*step, z0 + j*step (nx by nz) added
## to `up`, on the ground `base` gives at a node (index, x, z).
func _level_ups(up: PackedFloat32Array, x0: float, z0: float, step: float, nx: int, nz: int, base: Callable) -> void:
	var i0 := maxi(0,ceili((_lbox[0]-x0)/step))
	var i1 := mini(nx-1,floori((_lbox[2]-x0)/step))
	var j0 := maxi(0,ceili((_lbox[1]-z0)/step))
	var j1 := mini(nz-1,floori((_lbox[3]-z0)/step))
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var k := j*nx+i
			var x := x0+i*step
			var z := z0+j*step
			var c := _level(x,z,float(base.call(k,x,z))+up[k])
			if c != 0.0: up[k] += c

# --- The land's arrays ------------------------------------------------------------

## The pieces' rise over the lattice x0 + i*step, z0 + j*step (nx by nz):
## read off the grids' nodes where the lattice lies on them, else per point.
func _ups(x0: float, z0: float, step: float, nx: int, nz: int) -> PackedFloat32Array:
	var up := PackedFloat32Array()
	up.resize(nx*nz)
	var x1 := x0+(nx-1)*step
	var z1 := z0+(nz-1)*step
	for p in _script.size():
		var b := p*4
		if x1 < _box[b] or x0 > _box[b+2] or z1 < _box[b+1] or z0 > _box[b+3]: continue
		var whole := step == floorf(step) and x0 == floorf(x0) and z0 == floorf(z0)
		if _have(p) and whole:
			var h := _wh[p]
			var gnx := _wn[p*6+2]
			var gnz := _wn[p*6+3]
			var st := int(step)
			var gx0 := int(x0)-_wn[p*6]
			var gz0 := int(z0)-_wn[p*6+1]
			# The lattice's i whose node lies on the grid.
			var i0 := maxi(0,ceili(-gx0/step))
			var i1 := mini(nx-1,floori((gnx-1-gx0)/step))
			var j0 := maxi(0,ceili(-gz0/step))
			var j1 := mini(nz-1,floori((gnz-1-gz0)/step))
			for j in range(j0,j1+1):
				var g := (gz0+j*st)*gnx+gx0
				var k := j*nx
				for i in range(i0,i1+1):
					var v := h[g+i*st]
					if v != 0.0: up[k+i] += v
		else:
			var ax := maxi(0,ceili((_box[b]-x0)/step))
			var bx := mini(nx-1,floori((_box[b+2]-x0)/step))
			var az := maxi(0,ceili((_box[b+1]-z0)/step))
			var bz := mini(nz-1,floori((_box[b+3]-z0)/step))
			var have := _have(p)
			for j in range(az,bz+1):
				for i in range(ax,bx+1):
					var x := x0+i*step
					var z := z0+j*step
					up[j*nx+i] += _grid(p,x,z) if have else _rise_own(p,x,z)
	return up

## The pieces' pass over a chunk's arrays (LandField.build_chunk's): heights,
## then the normals and colours round what moved, the skirt's copies.
func apply_chunk(field: Object, impl: Object, made: Dictionary, x0: float, z0: float, step: float, cells: int, skirt_drop: float) -> void:
	var n := cells+1
	var w := n+2
	# The rise over the chunk and its rim (one sample out).
	var up := _ups(x0-step,z0-step,step,w,w)
	# The levelling, on the chunk's own ground (the rim's off the field).
	if _level_meets(x0-step,z0-step,x0+n*step,z0+n*step):
		var base0: PackedFloat32Array = made.heights
		_level_ups(up,x0-step,z0-step,step,w,w,func(k: int, x: float, z: float) -> float:
			var i := k%w-1
			var j := k/w-1
			if i >= 0 and j >= 0 and i < n and j < n: return base0[j*n+i]
			return float(impl.height(x,z)))
	var any := false
	for j in n:
		var k := (j+1)*w+1
		for i in n:
			if up[k+i] != 0.0:
				any = true
				break
		if any: break
	if not any: return
	var heights: PackedFloat32Array = made.heights
	var hs := PackedFloat32Array()
	hs.resize(w*w)
	for j in n:
		var k := (j+1)*w+1
		var v := j*n
		for i in n: hs[k+i] = heights[v+i]+up[k+i]
	# The vertices redrawn: those that moved or touch one that did.
	var touch := PackedByteArray()
	touch.resize(w*w)
	for j in range(1,n+1):
		for i in range(1,n+1):
			var k := j*w+i
			if up[k] != 0.0 or up[k-1] != 0.0 or up[k+1] != 0.0 or up[k-w] != 0.0 or up[k+w] != 0.0: touch[k] = 1
	# The rim's heights where a redrawn vertex reads them: the field's own
	# ground under the pieces' rise.
	for e in 4:
		for t in range(1,n+1):
			var k: int = t if e == 0 else (t*w+w-1 if e == 1 else ((w-1)*w+t if e == 2 else t*w))
			var d: int = k+w if e == 0 else (k-1 if e == 1 else (k-w if e == 2 else k+1))
			if touch[d] == 0: continue
			hs[k] = float(impl.height(x0+(k%w-1)*step,z0+(k/w-1)*step))+up[k]
	var verts: PackedVector3Array = made.verts
	var normals: PackedVector3Array = made.normals
	var colours: PackedColorArray = made.colours
	var carved: PackedByteArray = made.carved
	var river: PackedFloat32Array = made.river
	# The pieces' ground on what they lifted: off the one piece's paint grid
	# where only one meets the chunk (its nodes are the vertices), else per
	# vertex.
	var one := -1
	for p in _script.size():
		var b4 := p*4
		if x0+cells*step < _box[b4] or x0 > _box[b4+2] or z0+cells*step < _box[b4+1] or z0 > _box[b4+3]: continue
		one = p if one == -1 else -2
	var whole := step == floorf(step) and x0 == floorf(x0) and z0 == floorf(z0)
	if one >= 0 and not (whole and _have(one)): one = -2
	var g := _wp[one] if one >= 0 else PackedByteArray()
	var gox := _wn[one*6] if one >= 0 else 0
	var goz := _wn[one*6+1] if one >= 0 else 0
	var gnx := _wn[one*6+2] if one >= 0 else 0
	var gnz := _wn[one*6+3] if one >= 0 else 0
	var sti := int(step)
	# A piece whose beds dip gives the shader their offset (`bed_offset`).
	var bedded: bool = one >= 0 and _script[one].has_method("bed_offset")
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var ys := PackedFloat32Array()
	var ups := PackedFloat32Array()
	var mds := PackedFloat32Array()
	var ids := PackedInt32Array()
	var two := 2.0*step
	for j in n:
		var gz := int(z0)+j*sti-goz
		var grow := gz*gnx
		for i in n:
			var k := (j+1)*w+i+1
			if touch[k] == 0: continue
			var v := j*n+i
			var y := hs[k]
			var nrm := Vector3(hs[k-1]-hs[k+1],two,hs[k-w]-hs[k+w]).normalized()
			normals[v] = nrm
			heights[v] = y
			verts[v] = Vector3(i*step,y,j*step)
			var md := colours[v].a
			if up[k] != 0.0:
				# No river on the piece; its mark for the shader's paint. Its
				# stone and scree in CUSTOM0.zw (no river's flow there), the
				# stone's colour in the vertex colour where it shows (the map's
				# grass keeps its own).
				river[v*3] = PAINT_MARK
				river[v*3+1] = 0.0
				if bedded:
					var lp := to_local(one,x0+i*step,z0+j*step)
					river[v*3+1] = float(_script[one].bed_offset(lp.x,lp.y))*_k[one]
				var st := 0
				var sc := 0
				var sh := 128
				var pc := one
				if one >= 0:
					var gx := int(x0)+i*sti-gox
					if gx >= 0 and gx < gnx and gz >= 0 and gz < gnz:
						var q := (grow+gx)*4
						st = g[q]
						sc = g[q+1]
						sh = g[q+3]
				else:
					var gr := ground(x0+i*step,z0+j*step)
					if gr.a >= 0.0:
						st = roundi(gr.r*255.0)
						sc = roundi(gr.g*255.0)
						pc = int(gr.a)
				carved[v*4+2] = st
				carved[v*4+3] = sc
				if st+sc > 0:
					var col := _stone[pc]
					if sh != 128:
						var f := sh/128.0
						col = Color(col.r*f,col.g*f,col.b*f)
					col.a = md
					colours[v] = col
					continue
			xs.append(x0+i*step)
			zs.append(z0+j*step)
			ys.append(y)
			ups.append(nrm.y)
			mds.append(md)
			ids.append(v)
	if not ids.is_empty():
		var cs: PackedColorArray = field.colours(xs,zs,ys,ups,mds)
		for q in ids.size():
			var c := cs[q]
			c.a = mds[q]
			colours[ids[q]] = c
	for e in 4:
		for t in n:
			var from: int = t if e == 0 else (t*n+cells if e == 1 else (cells*n+t if e == 2 else t*n))
			if touch[((from/n)+1)*w+(from%n)+1] == 0: continue
			var sv := n*n+e*n+t
			verts[sv] = verts[from]-Vector3(0.0,skirt_drop,0.0)
			normals[sv] = normals[from]
			colours[sv] = colours[from]
			for q in 4: carved[sv*4+q] = carved[from*4+q]
			river[sv*3] = river[from*3]
			river[sv*3+1] = river[from*3+1] if river[from*3] == PAINT_MARK else -river[from*3+1]
			river[sv*3+2] = river[from*3+2]
	made.heights = heights
	made.verts = verts
	made.normals = normals
	made.colours = colours
	made.carved = carved
	made.river = river

## The pieces' pass over LandField.grid's arrays (the grass's, the horizon's):
## the heights lifted, and the river's distance on what they lifted 1000 (no
## river), or -1 on their bare stone and scree (the grass reads it as a
## river's bank stones and keeps off).
func apply_grid(got: Dictionary, x0: float, z0: float, step: float, nx: int, nz: int, pad: int) -> void:
	var hs: PackedFloat32Array = got.heights
	var rs: PackedFloat32Array = got.get("river",PackedFloat32Array())
	var gx0 := x0-pad*step
	var gz0 := z0-pad*step
	var up := _ups(gx0,gz0,step,nx,nz)
	if _level_meets(gx0,gz0,gx0+(nx-1)*step,gz0+(nz-1)*step):
		_level_ups(up,gx0,gz0,step,nx,nz,func(k: int, _x: float, _z: float) -> float: return hs[k])
	var ra := not rs.is_empty()
	for k in nx*nz:
		var u := up[k]
		if u == 0.0: continue
		hs[k] += u
		if ra and u > LIFTED:
			var x := gx0+(k%nx)*step
			var z := gz0+(k/nx)*step
			rs[k] = -1.0 if bare(x,z) else 1000.0
	got.heights = hs
	if ra: got.river = rs

# --- The bake -----------------------------------------------------------------

## Whether piece `i`'s bake is ready (its grids then taken into this one).
func _have(i: int) -> bool:
	if _got[i] == 1: return true
	var b := _bk[i]
	b.lock.lock()
	var r := b.ready
	var wait := r and not b.waited
	if wait: b.waited = true
	b.lock.unlock()
	if not r: return false
	if wait: WorkerThreadPool.wait_for_group_task_completion(b.task)
	_lock.lock()
	if _got[i] == 0:
		_wh[i] = b.h
		_wp[i] = b.p
		_got[i] = 1
	_lock.unlock()
	return true

## Piece `i`'s rise at world (x, z) off its own script (before its bake).
func _rise_own(i: int, x: float, z: float) -> float:
	var p := to_local(i,x,z)
	if not _local[i].has_point(p): return 0.0
	return float(_script[i].rise(p.x,p.y))*_k[i]

## Piece `i`'s ground at world (x, z) off its own script (before its bake).
func _ground_one(i: int, x: float, z: float) -> Color:
	if _have(i): return _ground_grid(i,x,z)
	if absf(_rise_own(i,x,z)) < 0.05: return Color(0,0,0,0)
	var p := to_local(i,x,z)
	return ground_of(_script[i],p.x,p.y)

## Piece `i`'s baked rise at world (x, z) (bilinear; 0 off its grid).
func _grid(i: int, x: float, z: float) -> float:
	var fx := x-_wn[i*6]
	var fz := z-_wn[i*6+1]
	var nx := _wn[i*6+2]
	var nz := _wn[i*6+3]
	if fx < 0.0 or fz < 0.0 or fx > nx-1 or fz > nz-1: return 0.0
	var gi := mini(int(fx),nx-2)
	var gj := mini(int(fz),nz-2)
	var tx := fx-gi
	var tz := fz-gj
	var h := _wh[i]
	var k := gj*nx+gi
	var a := h[k]+(h[k+1]-h[k])*tx
	var b := h[k+nx]+(h[k+nx+1]-h[k+nx])*tx
	return a+(b-a)*tz

## Piece `i`'s baked ground at world (x, z): Color(stone, scree, soil) (0..1,
## bilinear; 0 off its grid).
func _ground_grid(i: int, x: float, z: float) -> Color:
	var fx := x-_wn[i*6]
	var fz := z-_wn[i*6+1]
	var nx := _wn[i*6+2]
	var nz := _wn[i*6+3]
	if fx < 0.0 or fz < 0.0 or fx > nx-1 or fz > nz-1: return Color(0,0,0,0)
	var gi := mini(int(fx),nx-2)
	var gj := mini(int(fz),nz-2)
	var tx := fx-gi
	var tz := fz-gj
	var p := _wp[i]
	var out := Color(0,0,0,0)
	for ch in 3:
		var k := (gj*nx+gi)*4+ch
		var k2 := k+nx*4
		var a := lerpf(p[k],p[k+4],tx)
		var b := lerpf(p[k2],p[k2+4],tx)
		out[ch] = lerpf(a,b,tz)/255.0
	return out

## The pieces' ground at world (x, z): Color(stone, scree, soil, the piece's
## index, or -1 where no piece paints).
func ground(x: float, z: float) -> Color:
	var best := Color(0,0,0,-1)
	for i in _script.size():
		var b := i*4
		if x < _box[b] or x > _box[b+2] or z < _box[b+1] or z > _box[b+3]: continue
		var g := _ground_one(i,x,z)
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

## Whether every bake is ready.
static func baked() -> bool:
	_bake_lock.lock()
	var all := _bakes.values()
	_bake_lock.unlock()
	for b: Bake in all:
		b.lock.lock()
		var r := b.ready
		b.lock.unlock()
		if not r: return false
	return true

## Waits for every bake still on the pool (the main thread; for checks).
static func wait_bakes() -> void:
	_bake_lock.lock()
	var all := _bakes.values()
	_bake_lock.unlock()
	for b: Bake in all:
		b.lock.lock()
		var wait := not b.waited
		b.waited = true
		b.lock.unlock()
		if wait: WorkerThreadPool.wait_for_group_task_completion(b.task)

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

## A piece's trees (its `trees()`) kept: those tagged "where" other than
## TREES_NOT_OWN (or "own": true), and the rest where it lifts the land over
## TREES_LIFT m; none within its `tree_keepouts()` lanes' half width and
## TREES_LANE m (world), nor on its bare stone or scree.
const TREES_NOT_OWN := ["meadow","lone"]
const TREES_LIFT := 1.0
const TREES_LANE := 4.0

## Whether world point `l` lies within a lane of `lanes` ([from, to, half
## width] each, world) and `pad` m.
static func _on_lane(lanes: Array, l: Vector2, pad: float) -> bool:
	for lane: Array in lanes:
		if Geometry2D.get_closest_point_to_segment(l,lane[0],lane[1]).distance_to(l) < float(lane[2])+pad: return true
	return false

## Piece `i`'s trees in the world (Vector3(x, z, size)), kept for the run.
static var _trees := {}
func trees_of(i: int) -> PackedVector3Array:
	var s: Script = _script[i]
	var key := "%s|%f|%f|%f|%f|%f|%f|%f" % [s.resource_path,_cx[i],_cz[i],_ca[i],_sa[i],_sx[i],_sz[i],_scale[i]]
	_bake_lock.lock()
	var got: Variant = _trees.get(key)
	_bake_lock.unlock()
	if got != null: return got
	var out := PackedVector3Array()
	if s.has_method("trees"):
		var lanes: Array = []
		if s.has_method("tree_keepouts"):
			for lane: Array in s.tree_keepouts(): lanes.append([to_world(i,lane[0]),to_world(i,lane[1]),float(lane[2])*_scale[i]])
		for t: Variant in s.trees():
			var l := Vector2.ZERO
			var size := 0.0
			var own := false
			if t is Vector3:
				l = Vector2(t.x,t.y)
				size = t.z
			elif t is Vector2: l = t
			elif t is Dictionary:
				var at: Variant = t.get("at",Vector2.ZERO)
				l = Vector2(at.x,at.z) if at is Vector3 else at
				size = float(t.get("tall",t.get("size",0.0)))
				own = bool(t.get("own",false)) or (t.has("where") and not String(t.where) in TREES_NOT_OWN)
			else: continue
			var w := to_world(i,l)
			# Only where the piece lifts the land or marks the tree its own: its
			# study's meadow would stand on top of the map's forest.
			if not own and _rise_own(i,w.x,w.y) < TREES_LIFT: continue
			if _on_lane(lanes,w,TREES_LANE) or bare(w.x,w.y): continue
			out.append(Vector3(w.x,w.y,size*_scale[i]))
	_bake_lock.lock()
	_trees[key] = out
	_bake_lock.unlock()
	return out

## Piece `i`'s levelling grids (`level` over each box of `level_reach`, world
## aligned, LEVEL_CELL m): this run's, else from disk, else made here (on the
## main thread: a few tens of thousands of calls).
static var _levels := {}
func _level_for(i: int, key: String) -> Array:
	_bake_lock.lock()
	var got: Variant = _levels.get(key)
	_bake_lock.unlock()
	if got != null: return got
	var path := "%s/%s_level.bin" % [BAKE_DIR,key]
	var out: Array = []
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path,FileAccess.READ)
		if f != null:
			var v: Variant = f.get_var()
			if v is Array: out = v
	if out.is_empty():
		var s: Script = _script[i]
		for r: Rect2 in s.level_reach():
			var lo := Vector2(INF,INF)
			var hi := -lo
			for c: Vector2 in [r.position,r.position+Vector2(r.size.x,0.0),r.end,r.position+Vector2(0.0,r.size.y)]:
				var wpt := to_world(i,c)
				lo = lo.min(wpt)
				hi = hi.max(wpt)
			var ox := floorf(lo.x/LEVEL_CELL)*LEVEL_CELL
			var oz := floorf(lo.y/LEVEL_CELL)*LEVEL_CELL
			var nx := int(ceilf((hi.x-ox)/LEVEL_CELL))+1
			var nz := int(ceilf((hi.y-oz)/LEVEL_CELL))+1
			var ws := PackedFloat32Array()
			var ys := PackedFloat32Array()
			ws.resize(nx*nz)
			ys.resize(nx*nz)
			for j in nz:
				for q in nx:
					var l := to_local(i,ox+q*LEVEL_CELL,oz+j*LEVEL_CELL)
					if not r.has_point(l): continue
					var v: Vector2 = s.level(l.x,l.y)
					ws[j*nx+q] = clampf(v.x,0.0,1.0)
					ys[j*nx+q] = v.y
			out.append({"ox": ox, "oz": oz, "nx": nx, "nz": nz, "w": ws, "y": ys})
		DirAccess.make_dir_recursive_absolute(BAKE_DIR)
		var f := FileAccess.open(path,FileAccess.WRITE)
		if f != null: f.store_var(out)
	_bake_lock.lock()
	_levels[key] = out
	_bake_lock.unlock()
	return out

## Piece `i`'s bake: this run's, else from disk, else started on the pool.
func _bake_for(i: int) -> Bake:
	var s: Script = _script[i]
	var b4 := i*4
	var ox := floori(_box[b4]/PAINT_CELL)*PAINT_CELL
	var oz := floori(_box[b4+1]/PAINT_CELL)*PAINT_CELL
	var ex := ceili(_box[b4+2]/PAINT_CELL)*PAINT_CELL
	var ez := ceili(_box[b4+3]/PAINT_CELL)*PAINT_CELL
	var place := "%.3f,%.3f,%.6f,%.6f,%.5f,%.5f,%.5f" % [_cx[i],_cz[i],_ca[i],_sa[i],_sx[i],_sz[i],_k[i]]
	var key := "%s_%s_%s_v%d" % [s.resource_path.get_file().get_basename(),source_hash(s.resource_path).substr(0,12),place.md5_text().substr(0,10),BAKE_VERSION]
	_bake_lock.lock()
	var b: Bake = _bakes.get(key)
	if b == null:
		b = Bake.new()
		b.key = key
		b.ox = ox
		b.oz = oz
		b.nx = ex-ox+1
		b.nz = ez-oz+1
		b.pnx = (ex-ox)/PAINT_CELL+1
		b.pnz = (ez-oz)/PAINT_CELL+1
		var got: Variant = _load_bake(key)
		if got != null and (got as Dictionary).h.size() == b.nx*b.nz and (got as Dictionary).p.size() == b.nx*b.nz*4:
			b.h = got.h
			b.p = got.p
			b.ready = true
		else:
			_start(b,s,_cx[i],_cz[i],_ca[i],_sa[i],_sx[i],_sz[i],_k[i],_local[i])
		_bakes[key] = b
	_bake_lock.unlock()
	return b

## The bake made on the pool (its rows at once, the paint on the even rows),
## joined by the last row to finish.
static func _start(b: Bake, s: Script, cx: float, cz: float, ca: float, sa: float, sx: float, sz: float, k: float, r: Rect2) -> void:
	# The piece's lazy caches made here, before any worker reads them.
	var mid := r.get_center()
	s.rise(mid.x,mid.y)
	ground_of(s,mid.x,mid.y)
	b.hrows.resize(b.nz)
	b.prows.resize(b.pnz)
	b.left = b.nz
	b.waited = false
	b.started = Time.get_ticks_usec()
	var ox := b.ox
	var oz := b.oz
	var nx := b.nx
	var pnx := b.pnx
	var lx0 := r.position.x
	var lz0 := r.position.y
	var lx1 := r.end.x
	var lz1 := r.end.y
	var shaded := s.has_method("shade")
	var job := func(j: int) -> void:
		var row := PackedFloat32Array()
		row.resize(nx)
		var even := j%PAINT_CELL == 0
		var prow := PackedByteArray()
		if even:
			prow.resize(pnx*4)
			for q in pnx: prow[q*4+3] = 128
		var dz := float(oz+j)-cz
		for i in nx:
			var dx := float(ox+i)-cx
			var lx := (dx*ca+dz*sa)/sx
			var lz := (dz*ca-dx*sa)/sz
			if lx < lx0 or lx > lx1 or lz < lz0 or lz > lz1: continue
			var v := float(s.rise(lx,lz))*k
			row[i] = v
			if even and i%PAINT_CELL == 0 and absf(v) >= 0.05:
				var g := ground_of(s,lx,lz)
				var q := (i/PAINT_CELL)*4
				prow[q] = roundi(clampf(g.r,0.0,1.0)*255.0)
				prow[q+1] = roundi(clampf(g.g,0.0,1.0)*255.0)
				prow[q+2] = roundi(clampf(g.b,0.0,1.0)*255.0)
				if shaded and g.r+g.g > 0.0: prow[q+3] = clampi(roundi(float(s.shade(lx,lz))*128.0),0,255)
		b.lock.lock()
		b.hrows[j] = row
		if even: b.prows[j/PAINT_CELL] = prow
		b.left -= 1
		var last := b.left == 0
		b.lock.unlock()
		if last: _finish(b)
	b.task = WorkerThreadPool.add_group_task(job,b.nz,-1,true,"piece bake")

static func _finish(b: Bake) -> void:
	var p := _paint_fine(b)
	var h := PackedFloat32Array()
	for row: PackedFloat32Array in b.hrows: h.append_array(row)
	_save_bake(b.key,{"h": h, "p": p})
	b.lock.lock()
	b.h = h
	b.p = p
	b.hrows = []
	b.prows = []
	b.ms = (Time.get_ticks_usec()-b.started)/1000.0
	b.ready = true
	b.lock.unlock()
	bake_ms = b.ms

## The paint (made every PAINT_CELL m) on the rise's whole metres, the
## nodes between the mean of the made ones round them, where the rise lifts.
static func _paint_fine(b: Bake) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(b.nx*b.nz*4)
	var row3 := b.pnx*4
	for j in b.nz:
		var jz := j/PAINT_CELL
		var dz := row3 if j%PAINT_CELL != 0 and jz < b.pnz-1 else 0
		var coarse: PackedByteArray = b.prows[jz]
		var below: PackedByteArray = b.prows[jz+1] if dz != 0 else coarse
		var hrow: PackedFloat32Array = b.hrows[j]
		var o := j*b.nx*4
		for i in b.nx:
			if hrow[i] == 0.0: continue
			var ix := i/PAINT_CELL
			var a := ix*4
			if i%PAINT_CELL != 0 and ix < b.pnx-1:
				for ch in 4: p[o+i*4+ch] = (coarse[a+ch]+coarse[a+4+ch]+below[a+ch]+below[a+4+ch]+2)/4
			elif dz != 0:
				for ch in 4: p[o+i*4+ch] = (coarse[a+ch]+below[a+ch]+1)/2
			else:
				for ch in 4: p[o+i*4+ch] = coarse[a+ch]
	return p

## A hash of a script's text and of the scripts it preloads (to two levels),
## so a piece's edited helpers rebake it too. Where the text is gone (an
## exported build), the project's version stands in.
static func source_hash(path: String, depth := 2) -> String:
	var src := FileAccess.get_file_as_string(path)
	if src == "": return str(ProjectSettings.get_setting("application/config/version","0")).md5_text()
	var all := src
	if depth > 0:
		var re := RegEx.create_from_string("preload\\(\\s*\"(res://[^\"]+\\.gd)\"\\s*\\)")
		for m in re.search_all(src): all += source_hash(m.get_string(1),depth-1)
	return all.md5_text()

static func _load_bake(key: String) -> Variant:
	var path := "%s/%s.bin" % [BAKE_DIR,key]
	if not FileAccess.file_exists(path): return null
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null: return null
	var got: Variant = f.get_var()
	if not (got is Dictionary) or not (got as Dictionary).has("h") or not (got as Dictionary).has("p"): return null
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
