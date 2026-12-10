extends RefCounted
## A greybox piece of land: a hogback, a small range of tilted slabs standing
## in a row across open meadow, overlapping at their ends. Every slab leans
## the same way: a long grassy back slope down to the north (-z), a steep bare
## face to the south (+z). Each slab's crest rises to a point toward one end,
## so the skyline is a row of uneven teeth. Two ways through: a gap at ground
## level between two slabs, and a notch cut through a saddle half-way up.
##
## The range is broken into four unequal segments by three grass-floored
## gaps at the meadow's level (GAPS): the widest flown level, the narrowest
## (the east one) a tight line between two broken ends.
##
## Centred on its own origin; the range runs along x (west -x, east +x),
## bowed in plan so its ends swing toward the face side. Pure functions of
## local (x, z) and the constants below; studies/piece_hogback.gd builds and
## flies it. Every size is a first guess, to retune here.

## The slabs, west to east, one row each (change a row to change a slab):
## [west end along the range (m), length (m), height at its point (m),
##  where the point sits (0 the west end, 1 the east end), stagger (m out
##  toward the face; neighbours set apart so their ends overlap side by side),
##  shoulder (how full the long side of the crest is: 0 a straight line up to
##  the point, 0.6 a full curve), thickness (the bare face's least height, a
##  share of the crest's; it stands on the bed FACE_BED, and under it the
##  apron runs on down to the meadow), tail (the
##  crest's height at the long side's end, a share of the point's; the slab
##  is broken off there in a steep end, mostly hidden in its neighbour)]
const SLABS := [
	# West segment (-905..-350).
	[-905.0, 320.0, 128.0, 0.72, -20.0, 0.30, 0.60, 0.15],
	[-710.0, 360.0, 192.0, 0.84, 24.0, 0.12, 0.50, 0.40],
	# Middle segment (-130..300), the notch through it.
	[-130.0, 325.0, 150.0, 0.22, -16.0, 0.45, 0.66, 0.45],
	[20.0, 280.0, 200.0, 0.66, 30.0, 0.25, 0.60, 0.50],
	# East segment (430..720).
	[430.0, 215.0, 168.0, 0.42, -22.0, 0.30, 0.56, 0.45],
	[540.0, 180.0, 138.0, 0.72, 16.0, 0.40, 0.62, 0.40],
	# The end butte (820..925).
	[820.0, 105.0, 98.0, 0.48, -6.0, 0.35, 0.70, 0.55],
]
## The plan's wander: how far (m) a slab's crest line swings toward the face
## and back along its length, so the row is not ruled straight.
const WANDER := 16.0
## The crest's slow swell and sag along a slab (share of its height), so the
## skyline steps up and down rather than running level to the point.
const SWELL := 0.1
## How full the short side of every crest is, from the point down to the
## slab's end (below 0 a hollow curve: a sharp point, a long low tail).
const SHORT_FULL := -0.1
## How unevenly (m) a slab's ends break off, bed by bed.
const ENDS := 9.0
## The angle (degrees) of a slab's broken-off end, on its long side.
const END_DEG := 66.0
## The shared lean: the back slope's and the face's angles (degrees).
const BACK_DEG := 32.0
const FACE_DEG := 71.0
## How round the crest's edge is (m), and the fillet where the slabs meet the
## meadow (m).
const CREST_ROUND := 5.0
const FOOT := 5.0
## The crest's raggedness: how far (share of a slab's height) it wanders.
const RAGGED := 0.045
## The joints: cracks straight across the range that every slab shares (water
## runs down them). Each cuts a chute back into the face, nicks the crest and
## runs on as a shallow gully down the back slope. One row each: [u at the
## spine (m), depth (m) the chute is cut back, half width (m), set (0 square
## across the range, 1 slanting at JOINT_SLANT_DEG)].
const JOINTS := [
	[-842.0, 8.0, 13.0, 0], [-751.0, 12.0, 17.0, 1], [-662.0, 7.0, 11.0, 0],
	[-548.0, 15.0, 19.0, 0], [-461.0, 9.0, 13.0, 1], [-372.0, 6.0, 10.0, 0],
	[-121.0, 11.0, 16.0, 0], [-37.0, 14.0, 18.0, 1], [151.0, 8.0, 13.0, 0],
	[241.0, 16.0, 20.0, 0], [297.0, 7.0, 10.0, 1], [376.0, 12.0, 16.0, 0],
	[468.0, 8.0, 12.0, 1], [531.0, 11.0, 15.0, 0], [652.0, 14.0, 19.0, 0],
	[706.0, 6.0, 10.0, 1], [797.0, 10.0, 14.0, 0], [868.0, 7.0, 11.0, 1],
]
const JOINT_SLANT_DEG := 22.0
## How much (share of a chute's depth) a joint nicks the crest, and cuts a
## gully into the back slope.
const CREST_NICK := 0.7
const GULLY := 0.45
## The chutes reach full depth FLUTE_DOWN m below the crest.
const FLUTE_DOWN := 45.0
## The bedding, shared by every slab: one stack of layers dipping with the back
## slope. A bed's level q is its height where v = 0 (q = y - v tan BACK_DEG),
## so the same bed sits higher on a slab set out toward the face. Bed tops (q,
## m), uneven; the study shades alternate beds.
const BEDS := [9.0, 31.0, 44.0, 58.0, 79.0, 96.0, 104.0, 121.0, 140.0, 157.0, 168.0, 186.0, 214.0]
## The bed the faces stand on: under it the softer beds weather back into the
## apron (q, m).
const FACE_BED := 22.0
## The benches: grass shelves stepping every face, flown along under the
## wall above. One row each, low to high: [tread height (m over the meadow,
## at its front edge), front edge (m out from the crest line), the most of
## the crest's height it may reach (share), ramp (its climb along the range
## from a segment's end, a slope; 0 none), where the ramp starts (m in from
## the end)]. The low bench climbs as a grass ramp out of the gaps and the
## range's ends; the higher ones follow the crest, so they climb along a
## slab's long side and break off in steps down its short side. (The low
## ramp at 0.2, 16 degrees in the Nahanni row, was steeper than a plane at
## 10 m follows: the bench line from gap A met its front lip 1.5 m up.)
const BENCHES := [[28.0, 105.0, 0.42, 0.11, 0.0], [75.0, 45.0, 0.55, 0.0, 0.0], [120.0, -10.0, 0.68, 0.0, 0.0]]
## The treads' slope, up toward the wall behind (a slope); how far (m) their
## front edges wander along the range; how far (m) behind the crest line the
## wall above the top bench is cut back (the crest drops a little), and more
## (share) for every metre a crest stands over CREST_TALL m.
const TREAD := 0.12
## Each bench's least tread width (m across, local; the map shrinks across
## to 0.47), low to high: the low one wide enough for a level line 12 m
## from the wall behind it.
const TREAD_MIN := [62.0, 46.0, 40.0]
const BENCH_WOBBLE := 12.0
const CREST_BACK := 45.0
const CREST_BACK_TALL := 0.4
const CREST_TALL := 110.0
## The short side of a crest (down into a gap) breaks in steps about this
## long (m along the range), each a flat END_FLAT of its run, then a riser.
const END_RUN := 30.0
const END_FLAT := 0.62
const END_TOE := 0.6
## The beds' gentle warp along the range (m): the bands are not ruled lines.
const BED_WARP := 5.0
## The apron under the bare face (scree and grass), at APRON_DEG degrees.
const APRON_DEG := 38.0
## The low ridge the slabs stand on (the softer beds): its height (m), the
## same lean but an apron-steep face; none in the ground gap or past the
## ends. BASE_WAVE: how much its height wanders (share).
const BASE_H := 52.0
const BASE_WAVE := 0.3
## The gaps: between each pair of u (m), nothing stands; the floor is the
## meadow. West to east: about 103, 61 and 47 m wide in the Nahanni row.
const GAPS := [Vector2(-350.0,-130.0),Vector2(300.0,430.0),Vector2(720.0,820.0)]
## How far (m) the low ridge, the ribs and the boulders stay out of a gap.
const GAP_EASE := 50.0

## 1 in a gap's floor (with `pad` m more each side), easing to 0 out of it
## over `fade` m.
static func in_gap(u: float, pad := 0.0, fade := 0.0) -> float:
	var g := 0.0
	for a: Vector2 in GAPS:
		if fade <= 0.0:
			if u > a.x-pad and u < a.y+pad: return 1.0
			continue
		g = maxf(g,smoothstep(a.x-pad-fade,a.x-pad,u)*smoothstep(a.y+pad+fade,a.y+pad,u))
	return g
## How far (m) out from the spine the range can reach, toward the back and
## toward the face (the box `rise` is 0 outside).
const REACH_BACK := 370.0
const REACH_FACE := 335.0
## The plan's bow: how far (m) the ends swing toward the face, and the half
## length the bow is measured over.
const BOW := 95.0
const HALF := 900.0
## The notch: a V cut through the saddle along u = NOTCH_U, its floor
## NOTCH_FLOOR m over the meadow at v = NOTCH_V and falling from there as a
## ravine down both sides (NOTCH_DROP_BACK and _FACE m a metre), its rock walls
## at NOTCH_WALL_DEG, the V's bottom rounded over about NOTCH_ROUND m.
const NOTCH_U := 72.0
const NOTCH_V := 10.0
const NOTCH_FLOOR := 26.0
## (At 0.35, 24 degrees in the Nahanni row, a plane at 10 m up it came to
## 1 m over the notch's lip; now about 7 degrees, a long ravine.)
const NOTCH_DROP_BACK := 0.1
## (Face side: nearly level, so the notch lets out onto the low bench.)
const NOTCH_DROP_FACE := 0.06
const NOTCH_WALL_DEG := 53.0
const NOTCH_ROUND := 8.0
## Half the width (m) of the notch's flat grass floor, so a plane passes
## low over it (a V alone left a slot narrower than the wings at skim height).
const NOTCH_FLAT := 28.0
## How far (m) either side of the notch the low ridge is kept away.
const NOTCH_BASE := 110.0
## The notch's width at the plane's height through it, for trees (m).
const NOTCH_W := 120.0
## How far (m) past the notch's walls the land behind it is kept clear of trees.
const NOTCH_CLEAR := 30.0
## The scree under the faces: how far down the apron (share, 0 the face's foot,
## 1 the meadow) it runs, and further under the chutes (talus).
const SCREE_RUN := 0.42
const SCREE_CHUTE := 0.4
## Steeper than this (the normal's y under it) is bare rock.
const ROCK_UP := 0.62
## The study's meadow: how far it runs past the range's ends, out on the face
## side and out on the back side (m), and its gentle roll (m).
const MEADOW_ENDS := 600.0
const MEADOW_FACE := 900.0
const MEADOW_BACK := 1100.0
const ROLL := 2.5
## The trees: on the meadow (face side, back side), on the slabs' backs, and
## their heights (m).
const TREES_FACE := 110
const TREES_BACK := 150
const TREES_SLOPE := 140
const TREE_TALL := Vector2(7.0,22.0)
const TREE_SEED := 41
## How near (m) trees may stand; and the share of the meadow's trees set in
## groves (near another), and of the back slopes' trees outside the gullies.
const TREE_GAP := 11.0
const GROVE := 0.8
const SLOPE_OPEN := 0.12

## The second row: low tilted ribs out in front of the faces, the same lean,
## broken where the joints cross them. One row each: [west end u (m), length
## (m), height (m), v of the crest (m), where the point sits (0..1)].
const RIBS := [
	[-660.0, 130.0, 24.0, 265.0, 0.7], [-520.0, 76.0, 14.0, 292.0, 0.35],
	[-60.0, 110.0, 29.0, 274.0, 0.62], [112.0, 58.0, 11.0, 308.0, 0.3],
	[440.0, 105.0, 30.0, 262.0, 0.62], [560.0, 100.0, 19.0, 298.0, 0.45],
	[180.0, 90.0, 22.0, 262.0, 0.55], [836.0, 58.0, 11.0, 276.0, 0.3],
]
## The bench: a strip of open grass along the faces' foot, between v BENCH.x
## and BENCH.y (m), out of the ribs' and the boulders' way and kept free of
## trees, so a pilot can run the length of the range low under the faces.
const BENCH := Vector2(165.0,230.0)
## The ribs' faces, a share of FACE_DEG's slope.
const RIB_FACE := 0.8
## Talus: under a chute the apron runs out further, a fan (share flatter).
const TALUS := 0.3
## Fallen boulders on the face side: how many, from v BOULDER_V out
## BOULDER_RUN m, thinning out and getting smaller; heights (m).
const BOULDERS := 80
const BOULDER_V := 240.0
const BOULDER_RUN := 100.0
const BOULDER_TALL := Vector2(3.0,15.0)
const BOULDER_SEED := 7
## The study's meadow rises toward the range by this much (m) over about
## RISE_RUN m; and two low outcrops out on it: [x, z, length, height, heading deg].
const RISE_TO := 4.0
const RISE_RUN := 450.0
const OUTCROPS := [[-470.0, 780.0, 70.0, 9.0, 8.0], [640.0, -840.0, 55.0, 7.0, -12.0]]

## The slopes of the angles above (kept, not worked out on every call).
static var _TAN_BACK := tan(deg_to_rad(BACK_DEG))
static var _TAN_FACE := tan(deg_to_rad(FACE_DEG))
static var _TAN_NOTCH := tan(deg_to_rad(NOTCH_WALL_DEG))
static var _TAN_APRON := tan(deg_to_rad(APRON_DEG))
static var _TAN_END := tan(deg_to_rad(END_DEG))
static var _TAN_SLANT := tan(deg_to_rad(JOINT_SLANT_DEG))
## A ledge's run of q over its step back (the face's and the beds' slopes).
static var _LEDGE_RUN := tan(deg_to_rad(FACE_DEG))+tan(deg_to_rad(BACK_DEG))
## The joints near each JOINT_CELL m along u (indices into JOINTS), worked out
## once from the table.
const JOINT_CELL := 50.0
static var _joint_cells: Array = []

static func _joints_near(u: float) -> Array:
	if _joint_cells.is_empty():
		var reach := maxf(REACH_BACK,REACH_FACE)*_TAN_SLANT+25.0
		for k in int(ceil(2.0*(HALF+60.0)/JOINT_CELL))+1:
			var lo := -HALF-60.0+k*JOINT_CELL
			var near: Array[int] = []
			for j in JOINTS.size():
				var row: Array = JOINTS[j]
				var r := (reach if int(row[3]) == 1 else 0.0)+float(row[2])
				if float(row[0])+r >= lo and float(row[0])-r <= lo+JOINT_CELL: near.append(j)
			_joint_cells.append(near)
	var c := int(floor((u+HALF+60.0)/JOINT_CELL))
	if c < 0 or c >= _joint_cells.size(): return []
	return _joint_cells[c]

## The joints at (u, v): how deep (m) the deepest chute cuts there.
static func joint(u: float, v: float) -> float:
	var best := 0.0
	for j: int in _joints_near(u):
		var row: Array = JOINTS[j]
		var a := u-float(row[0])
		if int(row[3]) == 1: a -= v*_TAN_SLANT
		var t := a/float(row[2])
		if t*t >= 1.0: continue
		var p := 1.0-t*t
		best = maxf(best,float(row[1])*p*p)
	return best

## A bed's level at height y (m over the meadow) and (u, v): the shared
## bedding's coordinate, warped gently along the range.
static func bed_level(y: float, u: float, v: float) -> float:
	return y-v*_TAN_BACK+BED_WARP*(sin(u*0.0047+0.8)+0.4*sin(u*0.0131+2.1))

## In a map (land_pieces.gd): the beds' offset (m) at (x, z), the height
## less its bed level (bed_level's y-q), so the shader's thin beds dip with
## the slabs. Smooth in (x, z) (a plane bent by the bow and the warp), so it
## carries between vertices.
static func bed_offset(x: float, z: float) -> float:
	var f := frame(x,z)
	return -bed_level(0.0,f.x,f.y)

## How far (m) u lies inside its segment of the range, from the nearer end
## (a gap's edge or the range's end); 0 in a gap or past the ends.
static func into_segment(u: float) -> float:
	var lo := float(SLABS[0][0])
	var last: Array = SLABS[SLABS.size()-1]
	for k in GAPS.size()+1:
		var hi: float = GAPS[k].x if k < GAPS.size() else float(last[0])+float(last[1])
		if u > lo and u < hi: return minf(u-lo,hi-u)
		if k < GAPS.size(): lo = GAPS[k].y
	return 0.0

## The face side's stairs at d m out from slab i's crest line (crest height
## c, `e` into_segment): the wall under the crest cut back CREST_BACK m, then
## each bench's tread and the wall (or, under the lowest, the scree apron)
## below its front edge. The highest of these at d.
static func stairs(c: float, u: float, d: float, e: float, talus: float) -> float:
	var best := -1000.0
	# Each tread keeps at least its TREAD_MIN width: the bench above (and the
	# crest's wall over the top one) steps back to leave it (where the fronts'
	# wobbles pinch, or a ramp brings a tread down under a tall point).
	var last_front := 1.0e9
	var last_h := 0.0
	var last_min := 0.0
	# Every bench stays in the chain however low its ramp brings it (its
	# tread just flattens out under 6 m), so the walls above keep their
	# setbacks where a ramp runs out. (Dropped under 0.5 m, the mid bench
	# and the crest's wall jumped out across the low one at a gap's edge:
	# a sheet up to 40 m tall once the short side reached the gap tall.)
	for k in BENCHES.size():
		var b: Array = BENCHES[k]
		var h := minf(float(b[0]),float(b[2])*c)
		if float(b[3]) > 0.0: h = minf(h,maxf(e-float(b[4]),0.0)*float(b[3]))
		var front := float(b[1])+BENCH_WOBBLE*(sin(u*0.023+k*2.1)+0.5*sin(u*0.061+k*0.7))
		if k > 0: front += blocks(u,k)
		front = minf(front,last_front-last_min-maxf(h-last_h,0.0)/_TAN_FACE)
		var s := h+(front-d)*TREAD*smoothstep(0.0,6.0,h)
		if d >= front:
			if k == 0: s = h-(d-front)*_TAN_APRON*(1.0-talus)
			else: s = h-ledges((d-front)*_TAN_FACE,u,k)
		best = maxf(best,s)
		last_front = front
		last_h = h
		last_min = float(TREAD_MIN[k])
	var wall := -CREST_BACK-CREST_BACK_TALL*maxf(c-CREST_TALL,0.0)+blocks(u,BENCHES.size())
	wall = minf(wall,last_front-last_min-maxf(c-last_h,0.0)/_TAN_FACE)
	var top := c+(wall-d)*_TAN_FACE
	if d > wall: top = c-ledges((d-wall)*_TAN_FACE,u,BENCHES.size())
	return maxf(best,top)

## The walls' jointed blocks: how far (m) a riser's foot stands out or back
## at u, in blocks BLOCK_W m long (each riser k its own), squared off at the
## joints between, so a wall reads as blocks, not a smooth swell.
const BLOCK_W := 30.0
const BLOCK_OUT := 9.0
static func blocks(u: float, k: int) -> float:
	var w := BLOCK_W*(0.8+0.15*k)
	var x := (u+k*37.0)/w
	var cell := floorf(x)
	var t := smoothstep(1.0-2.5/w,1.0,x-cell)
	return BLOCK_OUT*lerpf(_hash(cell,k),_hash(cell+1.0,k),t)

static func _hash(a: float, k: int) -> float:
	var r := sin(a*12.9898+k*78.233)*43758.5453
	return (r-floorf(r))*2.0-1.0

## The walls' bedding ledges: a riser's drop `fall` (m below its tread) broken
## into LEDGE m steps, each a steep wall then a narrow level ledge (LEDGE_FLAT
## of its run) that catches the light; the ledges' heights wander along the
## range, so their lines dip and rise like the beds, not ruled.
const LEDGE := 20.0
## Within x m (along the range) of a gap's or the notch's edge the back slope
## steps fully, easing to none by y m.
const BACK_STEP_NEAR := Vector2(70.0, 170.0)
const LEDGE_FLAT := 0.42
static func ledges(fall: float, u: float, k: int) -> float:
	var q := fall/LEDGE+0.35*sin(u*0.011+k*1.3)+0.15*sin(u*0.037+k)
	var n := floorf(q)
	return maxf(LEDGE*(n+smoothstep(0.0,1.0-LEDGE_FLAT,q-n)-0.35*sin(u*0.011+k*1.3)-0.15*sin(u*0.037+k)),0.0)

## The spine's z at x (the bow), and its slope dz/dx.
static func spine_z(x: float) -> float:
	var t := clampf(x/HALF,-1.2,1.2)
	return BOW*t*t

static func spine_slope(x: float) -> float:
	var t := clampf(x/HALF,-1.2,1.2)
	return 2.0*BOW*t/HALF

## The along (u) and across (v, + toward the face) coordinates of (x, z).
static func frame(x: float, z: float) -> Vector2:
	var s := spine_slope(x)
	return Vector2(x,(z-spine_z(x))/sqrt(1.0+s*s))

## Slab i's crest line at u: its stagger (v, m) plus the plan's wander.
static func stagger(i: int, u: float) -> float:
	return float(SLABS[i][4])+WANDER*(sin(u*0.0105+i*1.37)+0.45*sin(u*0.027+i*2.9))

## Slab i's crest height at u (0 off its ends); `shift` moves the ends (m).
static func crest(i: int, u: float, shift := 0.0) -> float:
	var row: Array = SLABS[i]
	var s := (u+shift-float(row[0]))/float(row[1])
	if s <= 0.0 or s >= 1.0: return 0.0
	var p := float(row[3])
	var k := float(row[5])
	var t := 0.0
	var long_side := (p >= 0.5) == (s < p)
	if s < p: t = s/p
	else: t = (1.0-s)/(1.0-p)
	# The long side climbs on a curve of fullness k from the tail's height,
	# the slab broken off steeply at its end; the short side drops from the
	# point to the ground, a little hollow (a sharp point).
	var h := 0.0
	if long_side:
		var tail := float(row[7])
		h = float(row[2])*(tail+(1.0-tail)*t*(1.0+k*(1.0-t)))
		# Measured to the long side's own end only. (minf(s, 1-s) also cut it
		# toward the short side's far end: on a slab whose point stands near
		# that end the long side was lopped to below the point just short of
		# it, and the short side stood up past it as a thin blade, a cliff
		# up to 20 m running down both slopes; with the ends' wobble across
		# the range a row of thin spikes on the skyline.)
		var cut := (s if s < p else 1.0-s)*float(row[1])*_TAN_END
		# A smooth min (4 m): the broken edge a little round.
		var g := clampf(0.5+0.5*(cut-h)/4.0,0.0,1.0)
		h = lerpf(cut,h,g)-4.0*g*(1.0-g)
	else:
		# Broken in steps, not one smooth cone: broad flats, steep risers,
		# stepped along the range (a whole number of END_RUN-ish steps from
		# the point to the end, the last riser down to a toe at the ground,
		# END_TOE of a step long, so a gap keeps its width). (Stepped
		# by height, a fall this steep gave flats a few metres wide: from the
		# meadow a comb of thin teeth down the short side.)
		var run := (1.0-p if s >= p else p)*float(row[1])
		var steps := maxf(roundf(run/END_RUN),1.0)
		var x := (1.0-t)*(steps+END_TOE)
		var n := floorf(x)
		t = 1.0-minf((n+smoothstep(END_FLAT,1.0,x-n))/steps,1.0)
		h = float(row[2])*t*(1.0+SHORT_FULL*(1.0-t))
	# Ragged: a little unevenness along the crest, not at the ends.
	h *= 1.0+RAGGED*t*(sin(u*0.043+i*1.7)+0.6*sin(u*0.117+i*2.3)+0.35*sin(u*0.31+i))
	# A slow swell and sag: the crest steps up and down along the slab.
	h *= 1.0+SWELL*minf(t*2.0,1.0)*(sin(u*0.019+i*2.3)+0.5*sin(u*0.0071+i*0.9))
	return h

## Slab i's height over the meadow at (u, v), before the notch and fillet
## (negative off it); `jd` the joints' depth there (joint()).
static func slab(i: int, u: float, v: float, jd := 0.0) -> float:
	var d := v-stagger(i,u)
	# The ends broken unevenly: each bed (by its depth d across the range)
	# reaches a little further or stops a little short.
	# (Slowly: on a short side's steep fall, a 30 m wobble across the range
	# made the end's edge a sawtooth, teeth 10-20 m tall a few metres apart.)
	var c := crest(i,u,ENDS*(sin(d*0.05+i*1.9)+0.3*sin(d*0.11+i)))
	if c <= 0.0: return -1.0
	# A joint nicks the crest and runs on down the back slope as a gully.
	c -= jd*CREST_NICK
	var back := c+d*_TAN_BACK
	# Near a gap or the notch (where a line passes close), the back slope
	# steps down in ledges (ledges(): steep rock, then a flat that carries
	# grass), not one unbroken tilted sheet. Only cut back, never out.
	if d < 0.0:
		var near := maxf(1.0-smoothstep(BACK_STEP_NEAR.x,BACK_STEP_NEAR.y,into_segment(u)),1.0-smoothstep(BACK_STEP_NEAR.x,BACK_STEP_NEAR.y,absf(u-NOTCH_U)-NOTCH_FLAT))
		if near > 0.0:
			var fall := -d*_TAN_BACK
			back = c-lerpf(fall,ledges(fall,u,7),near*smoothstep(4.0,14.0,fall))
	if d < 0.0: back -= jd*GULLY*smoothstep(0.0,20.0,-d*_TAN_BACK)
	# The face side steps down in benches to a scree apron; the joints' chutes
	# cut it back (the walls deeply, the treads barely) below the crest.
	var cut := jd*smoothstep(-CREST_BACK,-CREST_BACK+FLUTE_DOWN/_TAN_FACE,d)
	var face := stairs(c,u,d+cut,into_segment(u),TALUS*minf(jd/12.0,1.0))
	# A smooth min: the crest a little round.
	var g := clampf(0.5+0.5*(face-back)/CREST_ROUND,0.0,1.0)
	return lerpf(face,back,g)-CREST_ROUND*g*(1.0-g)

## The low ridge under the slabs at (u, v): its height (negative off it).
static func base(u: float, v: float) -> float:
	var e := smoothstep(-HALF+10.0,-HALF+150.0,u)*smoothstep(HALF+5.0,HALF-130.0,u)
	e *= 1.0-in_gap(u,0.0,GAP_EASE)
	# None round the notch, so its walls show as rock down to its floor.
	e *= smoothstep(NOTCH_BASE*0.4,NOTCH_BASE,absf(u-NOTCH_U))
	if e <= 0.0: return -1.0
	var b := BASE_H*e*(1.0+BASE_WAVE*sin(u*0.0061+0.5)+0.4*BASE_WAVE*sin(u*0.019+2.0))
	# Behind the slabs' walls only: on the face side the benches are the
	# ground (it stood out as a 38-degree lump on their treads).
	return minf(b+v*_TAN_BACK,b-(v+CREST_BACK)*_TAN_FACE)

## Where slab i's bare face (crest height c) ends and its apron begins: at
## the shared bed FACE_BED where the face meets it, so every slab's face
## stands on the same tilted bed; but at least its thickness share of c.
static func face_top(i: int, u: float, c: float) -> float:
	var vf := (c+stagger(i,u)*_TAN_FACE-FACE_BED)/_LEDGE_RUN
	return minf(FACE_BED+vf*_TAN_BACK,c*(1.0-float(SLABS[i][6])))

## The low ribs in front at (u, v): their height (0 off them).
static func ribs(u: float, v: float) -> float:
	var best := 0.0
	for r: Array in RIBS:
		var s := (u-float(r[0]))/float(r[1])
		if s <= 0.0 or s >= 1.0 or in_gap(u,15.0) > 0.0: continue
		var d := v-float(r[3])
		if d > 20.0 or d < -60.0: continue
		var p := float(r[4])
		var t := s/p if s < p else (1.0-s)/(1.0-p)
		var c := float(r[2])*t*(1.5-0.5*t)*(1.0+0.08*sin(u*0.21+float(r[0])))
		# Broken where a joint crosses.
		c -= 1.4*joint(u,v)
		best = maxf(best,minf(c+d*_TAN_BACK,c-d*_TAN_FACE*RIB_FACE))
	return best

## The fallen boulders near each JOINT_CELL m along u: [u, v, radius, height].
static var _boulder_cells: Array = []

static func boulders(u: float, v: float) -> float:
	if _boulder_cells.is_empty():
		var n := int(ceil(2.0*(HALF+60.0)/JOINT_CELL))+1
		for k in n: _boulder_cells.append([])
		var rng := RandomNumberGenerator.new()
		rng.seed = BOULDER_SEED
		var made := 0
		while made < BOULDERS:
			var bu := rng.randf_range(-HALF+30.0,HALF-10.0)
			if in_gap(bu,25.0) > 0.0: continue
			var k := rng.randf()
			var bv := BOULDER_V+BOULDER_RUN*k*k
			if bv > BENCH.x-10.0 and bv < BENCH.y+10.0: continue
			var h := lerpf(BOULDER_TALL.y,BOULDER_TALL.x,k)*rng.randf_range(0.55,1.0)
			var row := [bu,bv,h*rng.randf_range(0.9,1.5),h]
			var c := int(floor((bu+HALF+60.0)/JOINT_CELL))
			for cc in [c-1,c,c+1]:
				if cc >= 0 and cc < n: _boulder_cells[cc].append(row)
			made += 1
	var c := int(floor((u+HALF+60.0)/JOINT_CELL))
	if c < 0 or c >= _boulder_cells.size(): return 0.0
	var best := 0.0
	for b: Array in _boulder_cells[c]:
		var du := u-float(b[0])
		var dv := v-float(b[1])
		var t := (du*du+dv*dv)/(float(b[2])*float(b[2]))
		if t >= 1.0: continue
		# Blocky: steep sides, a rounded flat-ish top.
		best = maxf(best,float(b[3])*smoothstep(0.0,0.55,1.0-t))
	return best

## The notch's cap at (u, v): the range is cut down to it. A V with a
## rounded bottom, its floor highest at v = NOTCH_V and falling away both ways
## as a ravine down the back slope and the face's apron. Its walls are built
## like the faces' (blocks(), ledges()): set back in jointed blocks along the
## notch, broken into steps that catch the light, and stood back at one or
## two broad ledges that carry grass. (As one V they were two smooth sheets
## from the floor to the sky.) Every term only stands a wall back, so the
## floor keeps its width and a line through it its clearance.
static func notch_cap(u: float, v: float) -> float:
	var nv := v-NOTCH_V
	var bottom := NOTCH_FLOOR-maxf(-nv,0.0)*NOTCH_DROP_BACK-maxf(nv,0.0)*NOTCH_DROP_FACE
	return bottom+notch_wall(u,v).x

## How far (m local u) a notch wall stands back in blocks; the broad ledges:
## [height over the floor, width] (local m); the steps' height and the share
## of each step's run that is its flat.
const NOTCH_SET := 12.0
const NOTCH_LEDGES := [[20.0, 22.0], [50.0, 16.0]]
const NOTCH_STEP := 15.0
const NOTCH_STEP_FLAT := 0.45

## A notch wall's height over the floor at (u, v) (x) and 1 on a broad
## ledge's flat (y).
static func notch_wall(u: float, v: float) -> Vector2:
	var side := 0 if u < NOTCH_U else 1
	var a := maxf(absf(u-NOTCH_U)-NOTCH_FLAT,0.0)
	# Jointed blocks along the notch: each stands back its own amount.
	a = maxf(a-NOTCH_SET*(0.5+0.5*blocks(v,4+side)/BLOCK_OUT),0.0)
	# The broad ledges: the wall above each stands back its width (their
	# heights wander along the notch, a little differently each side).
	var ledge := 0.0
	for l: Array in NOTCH_LEDGES:
		var hl := float(l[0])*(1.0+0.15*sin(v*0.023+side*2.1))
		var al := sqrt(pow(hl/_TAN_NOTCH+NOTCH_ROUND,2.0)-NOTCH_ROUND*NOTCH_ROUND)
		if a > al:
			ledge = maxf(ledge,smoothstep(float(l[1]),float(l[1])-4.0,a-al)*smoothstep(0.5,3.0,a-al))
			a = maxf(a-float(l[1]),al)
	var w := (sqrt(a*a+NOTCH_ROUND*NOTCH_ROUND)-NOTCH_ROUND)*_TAN_NOTCH
	# Steps: a steep riser, then a narrow level ledge; their heights wander.
	var wob := 0.5+0.3*sin(v*0.017+side*1.7)+0.15*sin(v*0.051+side)
	var q := w/NOTCH_STEP+wob
	var n := floorf(q)
	var st := maxf(NOTCH_STEP*(n+smoothstep(NOTCH_STEP_FLAT,1.0,q-n)-wob),0.0)
	return Vector2(lerpf(w,st,smoothstep(3.0,10.0,w)),ledge)

## The range's height over the meadow at (u, v) and the slab that makes it
## (-2 the low ridge under them).
static func _range(u: float, v: float) -> Vector2:
	var best := base(u,v)
	var who := -2 if best > 0.0 else -1
	best = maxf(best,0.0)
	var jd := -1.0
	for i in SLABS.size():
		var row: Array = SLABS[i]
		# (The ends' wobble, ENDS, carries a slab up to 1.3 ENDS past its row's
		# ends: cut there it stood as a sheet a metre thick.)
		if u <= float(row[0])-1.3*ENDS or u >= float(row[0])+float(row[1])+1.3*ENDS: continue
		if jd < 0.0: jd = joint(u,v)
		var h := slab(i,u,v,jd)
		if h > best:
			best = h
			who = i
	if v > 75.0:
		var rb := ribs(u,v)
		if rb > best:
			best = rb
			who = -2
		var bo := boulders(u,v)
		if bo > 0.0:
			best += bo
			if who == -1: who = -2
	if who == -1: return Vector2(0.0,-1.0)
	var cap := notch_cap(u,v)
	if cap < best:
		# Round the cut's lip a little (smooth min, 3 m).
		var g := clampf(0.5+0.5*(cap-best)/3.0,0.0,1.0)
		best = lerpf(cap,best,g)-3.0*g*(1.0-g)
	best = maxf(best,0.0)
	# The fillet into the meadow: no crease at the foot.
	if best < 2.0*FOOT: best = best*best/(4.0*FOOT)
	else: best -= FOOT
	return Vector2(best,maxf(who,-1))

## --- Stamped into a map (scripts/endless/land_pieces.gd) ---------------------

## The range's rise over the ground it stands on at local (x, z); 0 off it,
## its foot eased to 0.
static func rise(x: float, z: float) -> float:
	if x <= -HALF-10.0 or x >= HALF+30.0: return 0.0
	var f := frame(x,z)
	if f.y < -REACH_BACK or f.y > REACH_FACE: return 0.0
	return _range(f.x,f.y).x

## The skim lanes kept free of trees (scripts/endless/tree_plan.gd): [from,
## to, half width], local m. The bench along the faces' foot, the ground gap
## straight through, and the back slopes' foot, each run on past the ends.
const LANE_RUN := 250.0
const LANE_HALF := 110.0
const BACK_LANE := -290.0
## How far (m along the range) each gap's lane bends on its way out past the
## bench on the face side. Gap A's (the first) bends toward the range's west
## end, so its exit clears the cracked chamber the Nahanni row has standing
## straight out from the gap.
const GAP_EXIT_BEND := [-130.0, 0.0, 0.0]

static func tree_keepouts() -> Array:
	var out: Array = []
	for k in GAPS.size():
		var a: Vector2 = GAPS[k]
		var gx := (a.x+a.y)*0.5
		var gh := minf(LANE_HALF,(a.y-a.x)*0.5+30.0)
		var bend := float(GAP_EXIT_BEND[k])
		var v0 := BENCH.x
		out.append([Vector2(gx,spine_z(gx)+BACK_LANE-LANE_RUN),Vector2(gx,spine_z(gx)+v0),gh])
		out.append([Vector2(gx,spine_z(gx)+v0),Vector2(gx+bend,spine_z(gx+bend)+REACH_FACE+LANE_RUN),gh])
	# The notch, the higher line, narrower.
	out.append([Vector2(NOTCH_U,spine_z(NOTCH_U)+BACK_LANE-LANE_RUN),Vector2(NOTCH_U,spine_z(NOTCH_U)+REACH_FACE+LANE_RUN),LANE_HALF*0.7])
	for v: float in [(BENCH.x+BENCH.y)*0.5,BACK_LANE]:
		var x := -HALF-LANE_RUN
		while x < HALF+LANE_RUN:
			var x1 := minf(x+150.0,HALF+LANE_RUN)
			out.append([Vector2(x,spine_z(x)+v),Vector2(x1,spine_z(x1)+v),LANE_HALF])
			x = x1
	return out

## The local box `rise` is 0 outside of.
static func reach() -> Rect2:
	var x0 := -HALF-10.0
	var x1 := HALF+30.0
	var z0 := -REACH_BACK-2.0
	var z1 := BOW*1.1+REACH_FACE*1.1
	return Rect2(x0,z0,x1-x0,z1-z0)

## --- The study's land ---------------------------------------------------------

## The meadow: flat with a gentle roll.
static func floor_height(x: float, z: float) -> float:
	var h := ROLL*(sin(x*0.0041+0.6)*sin(z*0.0053+1.3)+0.5*sin((x-z)*0.0097+2.0))+0.3*sin(x*0.031)*sin(z*0.027)
	# Rising a little toward the range (soil and old debris), less past its ends.
	var v := (z-spine_z(x))/RISE_RUN
	h += RISE_TO*exp(-v*v)*smoothstep(HALF+400.0,HALF-100.0,absf(x))
	for o: Array in OUTCROPS:
		var a := deg_to_rad(float(o[4]))
		var dx := x-float(o[0])
		var dz := z-float(o[1])
		var ou := dx*cos(a)+dz*sin(a)
		var ov := -dx*sin(a)+dz*cos(a)
		var s := ou/float(o[2])+0.5
		if s <= 0.0 or s >= 1.0 or absf(ov) > 40.0: continue
		var c := float(o[3])*sin(s*PI)*(1.0+0.15*sin(ou*0.3))
		h += maxf(minf(c+ov*_TAN_BACK,c-ov*_TAN_FACE*RIB_FACE),0.0)
	return h

## The land's height at local (x, z).
static func height(x: float, z: float) -> float:
	return floor_height(x,z)+rise(x,z)

## The ground's normal at (x, z).
static func normal(x: float, z: float) -> Vector3:
	var e := 0.75
	return Vector3(height(x-e,z)-height(x+e,z),2.0*e,height(x,z-e)-height(x,z+e)).normalized()

## Bare rock at (x, z) (a face, a slab's end, the notch's walls), else grass.
static func is_rock(x: float, z: float) -> bool:
	return normal(x,z).y < ROCK_UP

## The share (0..1) of the surface that is the slabs' own pale stone: their
## faces (the side toward +z, from the apron's top up to the crest).
static func tint(x: float, z: float) -> float:
	var f := frame(x,z)
	if f.y < -REACH_BACK or f.y > REACH_FACE or absf(x) > HALF+30.0: return 0.0
	var r := _range(f.x,f.y)
	if r.x < 1.0: return 0.0
	# The notch's walls: the slabs' stone, cut, down to its floor.
	var cut := notch_cap(f.x,f.y)
	var nw := notch_wall(f.x,f.y)
	# (Not on the floor, nor on a broad ledge: those carry grass.)
	var wall := smoothstep(0.5,2.0,nw.x)*(1.0-nw.y)*smoothstep(cut-1.0,cut-0.2,r.x+FOOT)
	wall *= smoothstep(6.0,14.0,r.x)
	if r.y < 0.0: return wall
	var i := int(r.y)
	var d := f.y-stagger(i,f.x)
	var top := face_top(i,f.x,crest(i,f.x))-FOOT
	return maxf(wall,smoothstep(-3.0,4.0,d)*smoothstep(top-4.0,top+6.0,r.x))

## In a map: soil on the stone at (x, z) (0..1), where grass grows: the
## ledges' treads and the crests' rounded tops, wherever the slabs' surface
## lies flatter than SOIL_UP (the normal's y, from the rise), patchy along
## the range so the grass runs in strips, not a ruled line.
const SOIL_UP := 0.8
static func soil(x: float, z: float) -> float:
	if tint(x,z) <= 0.05: return 0.0
	var e := 1.0
	var n := Vector3(rise(x-e,z)-rise(x+e,z),2.0*e,rise(x,z-e)-rise(x,z+e)).normalized()
	var flat := smoothstep(SOIL_UP-0.06,SOIL_UP+0.06,n.y)
	return flat*smoothstep(-0.6,0.2,sin(x*0.051+1.3)+0.6*sin(x*0.13+z*0.07))

## The shared bed level (q, m; see BEDS) of the surface at (x, z), for the
## study's bands; -1000 off the slabs and the low ridge.
static func bed(x: float, z: float) -> float:
	var f := frame(x,z)
	if f.y < -REACH_BACK or f.y > REACH_FACE or absf(x) > HALF+30.0: return -1000.0
	var r := _range(f.x,f.y)
	if r.y < 0.0: return -1000.0
	return bed_level(r.x+FOOT,f.x,f.y)

## The scree on the face side's aprons at (x, z): 0..1. It runs from the
## face's foot SCREE_RUN of the way down the apron, further as a talus cone
## under each chute, its edge wandering so grass runs up into it in tongues.
static func scree(x: float, z: float) -> float:
	var f := frame(x,z)
	if f.y < 0.0 or f.y > REACH_FACE or absf(x) > HALF+30.0: return 0.0
	var r := _range(f.x,f.y)
	if r.y < 0.0 or r.x < 0.5: return 0.0
	var u := f.x
	# The fallen boulders: the same broken stone.
	if f.y > BOULDER_V-20.0 and boulders(u,f.y) > 1.0: return 1.0
	var top := 0.0
	var i := int(r.y)
	if i >= 0:
		if f.y < stagger(i,u): return 0.0
		top = face_top(i,u,crest(i,u))-FOOT
	else:
		top = BASE_H
	if top <= 1.0: return 0.0
	var down := 1.0-clampf(r.x/top,0.0,1.0)
	var reach := SCREE_RUN+SCREE_CHUTE*minf(joint(u,f.y)/10.0,1.0)
	reach += 0.12*sin(u*0.029+1.3)+0.07*sin(u*0.083+0.4)+0.04*sin(u*0.21)
	if i < 0: reach *= 0.5
	return smoothstep(reach+0.05,reach-0.05,down)

## In a map (land_pieces.gd): the ground at (x, z) as Color(stone, scree,
## soil). Every steep part of the slabs (faces, broken ends, notch walls, the
## crags in the back slopes' gullies) and the fallen blocks are the slabs'
## stone, bedded by `shade`; scree lies only on the aprons at the faces' feet,
## under the stone; soil on the ledges, the crests' rounded tops and the
## grassy backs. (Without it the faces' lower half drew as scree, and the
## ends and crags as the map's talus.)
const STONE_UP := Vector2(0.66,0.78)
const STONE_NEAR := 4.0
static func ground(x: float, z: float) -> Color:
	var r := rise(x,z)
	if r < 0.3: return Color(0,0,0,0)
	var f := frame(x,z)
	if f.y > BOULDER_V-20.0 and boulders(f.x,f.y) > 0.3: return Color(1,0,0,0)
	# The steepest drop or climb within STONE_NEAR m: the map paints on a
	# grid of a few of these metres, so a sheer end standing between flat
	# nodes takes the stone too.
	var g := 0.0
	for e: float in [1.0,STONE_NEAR*0.5,STONE_NEAR]:
		for d: Vector2 in [Vector2(e,0),Vector2(-e,0),Vector2(0,e),Vector2(0,-e)]:
			g = maxf(g,absf(rise(x+d.x,z+d.y)-r)/e)
	var steep := 1.0-smoothstep(STONE_UP.x,STONE_UP.y,1.0/sqrt(1.0+g*g))
	var face := tint(x,z)
	var sc := scree(x,z)*(1.0-smoothstep(0.4,0.9,face))*(1.0-steep)
	var st := maxf(face,steep)*(1.0-sc)
	var so := soil(x,z)*(1.0-steep)
	# The benches' treads (and any ground this gentle on the face side): grass
	# right across, no scree or stone, so a shelf reads as ground to fly on.
	if f.y > -CREST_BACK-60.0:
		var tread := smoothstep(0.86,0.93,1.0/sqrt(1.0+g*g))
		so = maxf(so,tread)
		sc *= 1.0-tread
		st *= 1.0-tread
	return Color(st*(1.0-so),sc*(1.0-so),so,0.0)

## The ground gap's middle (x, z) and the notch's (x, z, floor y), for the
## study's start and checks.
static func gap_middle(k := 0) -> Vector2:
	var a: Vector2 = GAPS[k]
	var x := (a.x+a.y)*0.5
	return Vector2(x,spine_z(x))

static func notch_middle() -> Vector3:
	return Vector3(NOTCH_U,NOTCH_FLOOR,spine_z(NOTCH_U))

## The trees: [{at: Vector3 (base on the ground), tall: m}], the same every
## call. On grass only: the meadow on both sides and the slabs' backs.
static func trees() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array = []
	var want := {"face": TREES_FACE, "back": TREES_BACK, "slope": TREES_SLOPE}
	for where: String in want:
		var placed := 0
		var tries := 0
		var mine: Array[Vector2] = []
		while placed < int(want[where]) and tries < int(want[where])*60:
			tries += 1
			var x := 0.0
			var z := 0.0
			if where != "slope" and not mine.is_empty() and rng.randf() < GROVE:
				# A grove: next to a tree already standing.
				var at := mine[rng.randi()%mine.size()]
				var a := rng.randf()*TAU
				var k := rng.randf_range(TREE_GAP,TREE_GAP*2.6)
				x = at.x+cos(a)*k
				z = at.y+sin(a)*k
			else:
				match where:
					"face":
						x = rng.randf_range(-HALF-MEADOW_ENDS*0.8,HALF+MEADOW_ENDS*0.8)
						z = spine_z(x)+rng.randf_range(200.0,MEADOW_FACE*0.9)
					"back":
						x = rng.randf_range(-HALF-MEADOW_ENDS*0.8,HALF+MEADOW_ENDS*0.8)
						z = spine_z(x)-rng.randf_range(300.0,MEADOW_BACK*0.9)
					"slope":
						x = rng.randf_range(-HALF,HALF)
						z = spine_z(x)-rng.randf_range(10.0,330.0)
			var r := rise(x,z)
			if where == "slope":
				if r < 6.0: continue
				# Stringers down the gullies, where soil and water gather;
				# few on the open back slopes between.
				var f := frame(x,z)
				if joint(f.x,f.y) < 2.5 and rng.randf() > SLOPE_OPEN: continue
			elif r > 0.5: continue
			if is_rock(x,z) or tint(x,z) > 0.05: continue
			# None behind the notch, so it shows as a cut; none in the ground
			# gap's lane.
			if z < spine_z(x) and absf(x-NOTCH_U) < NOTCH_W*0.5+NOTCH_CLEAR: continue
			if in_gap(x,10.0) > 0.0 and absf(z-spine_z(x)) < 450.0: continue
			# None on the skim lanes: the bench and the back slopes' foot.
			var lv := z-spine_z(x)
			if (lv > BENCH.x-20.0 and lv < BENCH.y+20.0) or absf(lv-BACK_LANE) < 40.0: continue
			var p := Vector2(x,z)
			var near := false
			for t: Dictionary in out:
				var at: Vector3 = t.at
				if Vector2(at.x,at.z).distance_squared_to(p) < TREE_GAP*TREE_GAP:
					near = true
					break
			if near: continue
			var tall := rng.randf_range(TREE_TALL.x,TREE_TALL.y)*(0.85 if where == "slope" else 1.0)
			out.append({"at": Vector3(x,height(x,z),z), "tall": tall})
			mine.append(p)
			placed += 1
	return out

## In a map (land_pieces.gd): the slabs' stone colour (sRGB, the study's
## GRANITE), and its shade at (x, z): alternate beds (BEDS) darker, toward the
## study's GRANITE_BAND, so the faces carry the shared bedding.
const STONE := Color(0.796,0.749,0.659)
static func shade(x: float, z: float) -> float:
	var q := bed(x,z)
	if q < -999.0: return 1.0
	var k := 0
	while k < BEDS.size() and q > float(BEDS[k]): k += 1
	var lo := float(BEDS[k-1]) if k > 0 else -20.0
	var hi := float(BEDS[k]) if k < BEDS.size() else lo+20.0
	var edge := smoothstep(-4.0,5.0,q-lo)*smoothstep(-4.0,5.0,hi-q)
	var band := (1.0 if k%2 == 1 else 0.25)*edge
	return lerpf(1.0,0.74,band*0.9)
