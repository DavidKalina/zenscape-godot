extends RefCounted
## A greybox piece of land: a cluster of granite towers of different kinds
## standing in open meadow, with lanes to fly between them. Centred on its
## own origin. The wide main lane (MAIN_LANE) enters from the south (+z) up
## x = -20, then bends once at the middle to run north-north-east past the
## tallest tower; medium lanes branch off west, a tight slot runs north-south
## between two tall towers east of the lane's southern leg, and two towers on
## the west are joined by a low rock wall to fly over.
##
## Pure functions of local (x, z) and the constants below; no scene state
## (the shapes are worked out from the table once and kept). Every size is a
## first guess. studies/piece_towers.gd builds and flies it.

## The towers, one row each, to move or retune one by hand:
##  0 x, 1 z: the foot's centre.
##  2 base: m across the short way; 3 height (m) of the top's rim.
##  4 taper: the top's width over the base's (straight sides between).
##  5 crown: m the summit stands over its rim; 6 point: 0 a dome, 1 a cone.
##  7 stretch: long way over short; 8 turn: deg, the long axis from +x.
##  9 corners: how many angles the outline has; 10 jag: how unevenly far
##    out they stand (share of the radius), so the plan is angular or lobed.
##  11 step: 0, or the share of the height a shoulder ledge stands at;
##  12 inset: the upper part's width at the ledge (share of the base);
##  13 shift: m the upper part stands off-centre along the long axis (one
##    face runs sheer past the ledge, so it reads as leaning).
##  14 split: m deep a cleft cuts the summit across its long axis (2 horns).
##  15 scree: m tall the apron at its foot (0: the wall meets the meadow).
##  16 grass: 1 a grassy top with trees, 0 bare rock.
const TOWERS := [
	[112.0, 4.0, 50.0, 222.0, 0.48, 22.0, 0.85, 1.3, 30.0, 6, 0.20, 0.0, 0.0, 0.0, 0.0, 6.0, 0],       # A: the tallest, a spire inside the bend
	[-78.0, -178.0, 90.0, 112.0, 0.92, 4.0, 0.0, 1.55, 70.0, 7, 0.24, 0.0, 0.0, 0.0, 0.0, 7.0, 1],     # B: broad butte, the bend's outside
	[-140.0, 318.0, 80.0, 96.0, 0.90, 3.0, 0.0, 1.6, 100.0, 5, 0.26, 0.0, 0.0, 0.0, 0.0, 7.0, 1],      # C: broad butte, south-west by the lane
	[60.0, 290.0, 44.0, 198.0, 0.62, 8.0, 0.5, 1.45, 95.0, 5, 0.10, 0.0, 0.0, 0.0, 62.0, 0.0, 0],      # D: slender, split summit; the slot's west wall
	[133.0, 276.0, 60.0, 182.0, 0.40, 6.0, 0.3, 1.3, 85.0, 6, 0.14, 0.55, 0.52, 8.0, 0.0, 0.0, 0],     # E: tall, stepped; the slot's east wall
	[-178.0, 174.0, 42.0, 176.0, 0.60, 14.0, 0.2, 1.2, 20.0, 6, 0.16, 0.0, 0.0, 0.0, 0.0, 5.0, 0],     # F: slender, rounded bare top; the low wall's east end
	[-290.0, 34.0, 88.0, 88.0, 0.90, 3.0, 0.0, 1.25, 40.0, 6, 0.26, 0.0, 0.0, 0.0, 0.0, 7.0, 1],       # G: broad low butte; the low wall's west end
	[-190.0, -76.0, 70.0, 166.0, 0.62, 5.0, 0.4, 1.3, 10.0, 6, 0.18, 0.50, 0.55, -18.0, 0.0, 6.0, 0],  # H: stepped, leaning look (a shoulder on one side)
	[46.0, -292.0, 40.0, 166.0, 0.42, 24.0, 1.0, 1.15, 120.0, 5, 0.22, 0.0, 0.0, 0.0, 0.0, 5.0, 0],    # J: slender spire, west wall of the north leg
	[200.0, -214.0, 66.0, 134.0, 0.80, 12.0, 0.0, 1.35, -20.0, 7, 0.26, 0.0, 0.0, 0.0, 0.0, 7.0, 1],   # K: rounded, grassy; east wall of the north leg
	[340.0, 150.0, 56.0, 92.0, 0.70, 10.0, 0.6, 1.2, 60.0, 5, 0.22, 0.0, 0.0, 0.0, 0.0, 6.0, 1],       # M: outlier east, a squat stump
	[-300.0, -400.0, 46.0, 128.0, 0.55, 16.0, 0.5, 1.25, 150.0, 5, 0.18, 0.0, 0.0, 30.0, 0.0, 5.0, 0], # N: outlier north-west, a split pillar
]
## The main lane's middle line (south to north) with its one bend; the start
## looks up it, and no meadow trees stand near it.
const MAIN_LANE := [Vector2(-20.0,700.0),Vector2(-20.0,20.0),Vector2(200.0,-460.0)]
## The low wall: the two towers it joins (rows of TOWERS), its height as a
## share of the lower one's, its width on top and the run of its steep
## sides (m), and how far its middle sags (share of its height).
const WALL_FROM := 5
const WALL_TO := 6
const WALL_SHARE := 0.34
const WALL_TOP := 10.0
const WALL_SIDE := 9.0
const WALL_SAG := 0.15
## The tallest scree apron (m); each tower's own is its `scree` column. The
## apron runs SCREE_RUN m out per metre of its height.
const TALUS_H := 7.0
const SCREE_RUN := 1.7
## The rim of a top rounds over this many metres in from its edge.
const LIP := 3.0
## The walls flare out toward the foot by this power on the height (1 straight).
const FLARE := 1.2
## Vertical cracks: CRACKS per tower at uneven angles, CRACK_DEEP m deep,
## CRACK_WIDE m across at the wall, V-shaped.
const CRACKS := 4
const CRACK_DEEP := 4.0
const CRACK_WIDE := 7.0
## A split summit's cleft walls climb this many metres per metre out.
const SPLIT_STEEP := 3.0
## The meadow: a faint roll, flat out to MEADOW_R, then rising RIM_RISE m
## over RIM_RUN m (low hills to frame it).
const MEADOW_R := 1400.0
const RIM_RUN := 500.0
const RIM_RISE := 60.0
## Steeper than this (the normal's y under it) is bare rock, not grass.
const ROCK_UP := 0.7
## Trees: scattered in the meadow outside the cluster (none in its lanes),
## a few on each grassy top; their heights (m).
const TREES_MEADOW := 260
const TREES_PER_TOP := 5
const TREE_TALL := Vector2(12.0,22.0)
const TREE_SEED := 31

## The worked-out shapes (one Dictionary per row) and the cluster's box.
static var _shapes: Array = []
static var _box := Rect2()

## One tower's outline and cracks, from its row (the same every call).
static func _make(row: Array, i: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919*(i+3)
	var r: float = float(row[2])*0.5
	var n: int = row[9]
	var jag: float = row[10]
	var turn := deg_to_rad(float(row[8]))
	var ax := Vector2(cos(turn),sin(turn))
	var bx := Vector2(-ax.y,ax.x)
	var stretch: float = row[7]
	var pts := PackedVector2Array()
	var far := 0.0
	var a0 := rng.randf()*TAU
	for k in n:
		var a := a0+TAU*(float(k)+rng.randf_range(-0.28,0.28))/float(n)
		var rr := r*(1.0+jag*rng.randf_range(-1.0,1.0))
		var local := Vector2(cos(a)*rr*stretch,sin(a)*rr)
		var p := ax*local.x+bx*local.y
		pts.append(p)
		far = maxf(far,p.length())
	# Counter-clockwise in (x, z) about the centre, so a point's edge is found
	# by the sign of two cross products.
	var order := range(n)
	order.sort_custom(func(p: int, q: int) -> bool: return atan2(pts[p].y,pts[p].x) < atan2(pts[q].y,pts[q].x))
	var sorted := PackedVector2Array()
	for k in order: sorted.append(pts[k])
	var cracks := PackedVector2Array()
	var ca := rng.randf()*TAU
	for k in CRACKS:
		ca += TAU/float(CRACKS)*rng.randf_range(0.45,1.5)
		cracks.append(Vector2(cos(ca),sin(ca)))
	var shift: float = row[13]
	var scree: float = row[15]
	return {
		"pts": sorted, "cracks": cracks, "ax": ax,
		"reach": far+absf(shift)+scree*SCREE_RUN+2.0,
		"up": ax*shift,
	}

## The shapes, worked out once.
static func shapes() -> Array:
	if _shapes.is_empty():
		var box := Rect2()
		for i in TOWERS.size():
			var row: Array = TOWERS[i]
			var s := _make(row,i)
			_shapes.append(s)
			var c := Vector2(row[0],row[1])
			var e: float = s.reach
			var b := Rect2(c-Vector2(e,e),Vector2(e,e)*2.0)
			box = b if i == 0 else box.merge(b)
		_box = box.grow(4.0)
	return _shapes

## The outline's distance from the centre toward (dx, dz) (d its length), a
## crack notched in where one runs.
static func _edge(s: Dictionary, dx: float, dz: float, d: float) -> float:
	var pts: PackedVector2Array = s.pts
	var n := pts.size()
	var a := pts[n-1]
	var b := pts[0]
	var before := dx*a.y-dz*a.x > 0.0
	for k in n:
		# The edge whose start lies clockwise of (dx, dz) and whose end lies
		# anticlockwise of it.
		var q := pts[k]
		var after := dx*q.y-dz*q.x > 0.0
		if after and not before:
			a = pts[k-1] if k > 0 else pts[n-1]
			b = q
			break
		before = after
	var ex := b.x-a.x
	var ez := b.y-a.y
	var r := (a.x*ez-a.y*ex)/maxf((dx*ez-dz*ex)/d,1e-4)
	var cracks: PackedVector2Array = s.cracks
	for c in cracks:
		if c.x*dx+c.y*dz <= 0.0: continue
		var off := absf(c.x*dz-c.y*dx)/d*r
		if off < CRACK_WIDE*0.5:
			r -= CRACK_DEEP*(1.0-off/(CRACK_WIDE*0.5))
	return r

## Height over the ground of one straight-sided part of a tower: q is the
## point's distance over the outline's (1 at the foot), the part running
## from scale `lo` at y0 up to scale `hi` at y1. 0 outside it.
static func _part(q: float, lo: float, y0: float, hi: float, y1: float) -> float:
	if q >= lo: return 0.0
	if q <= hi: return y1
	return y0+(y1-y0)*pow((lo-q)/(lo-hi),FLARE)

## One tower's rise over the ground at (x, z) (0 off its foot).
static func tower_rise(row: Array, s: Dictionary, x: float, z: float) -> float:
	var dx: float = x-float(row[0])
	var dz: float = z-float(row[1])
	var e: float = s.reach
	if dx*dx+dz*dz > e*e: return 0.0
	var d := maxf(sqrt(dx*dx+dz*dz),0.01)
	var r := _edge(s,dx,dz,d)
	var q := d/r
	var h: float = row[3]
	var taper: float = row[4]
	var step: float = row[11]
	var scree: float = row[15]
	var top_q := taper
	var top_y := h
	var y := 0.0
	var tq := q
	if step > 0.0:
		# The lower part to the ledge, then the upper part off-centre on it.
		var y1 := h*step
		var s1 := 1.0-(1.0-taper)*step
		y = _part(q,1.0,scree,s1,y1)
		var up: Vector2 = s.up
		var ux := dx-up.x
		var uz := dz-up.y
		var ud := maxf(sqrt(ux*ux+uz*uz),0.01)
		tq = ud/_edge(s,ux,uz,ud)
		var inset: float = row[12]
		if tq >= inset: return maxf(y,_scree(q,r,scree))
		y = maxf(y,_part(tq,inset,y1,taper,h))
	else:
		y = _part(q,1.0,scree,taper,h)
		if q >= 1.0: return _scree(q,r,scree)
	if tq < top_q:
		var lip := LIP/r
		if tq > top_q-lip:
			var k := (tq-(top_q-lip))/lip
			y = top_y-1.5*k*k
		else:
			var k := tq/(top_q-lip)
			var dome := 1.0-k*k
			y = top_y+float(row[5])*lerpf(dome,1.0-k,float(row[6]))
	var split: float = row[14]
	if split > 0.0:
		var ax: Vector2 = s.ax
		var cleft := top_y+float(row[5])-split+SPLIT_STEEP*absf(ax.x*dx+ax.y*dz)
		y = minf(y,maxf(cleft,top_y-split))
	return y

## The scree apron just outside the foot (q over 1).
static func _scree(q: float, r: float, scree: float) -> float:
	if scree <= 0.0: return 0.0
	var k := 1.0-(q-1.0)*r/(scree*SCREE_RUN)
	return scree*k*k if k > 0.0 else 0.0

## The low wall's rise over the ground at (x, z).
static func wall_rise(x: float, z: float) -> float:
	var p: Array = TOWERS[WALL_FROM]
	var q: Array = TOWERS[WALL_TO]
	var a := Vector2(p[0],p[1])
	var b := Vector2(q[0],q[1])
	var ab := b-a
	var t := clampf((Vector2(x,z)-a).dot(ab)/ab.length_squared(),0.0,1.0)
	var s := Vector2(x,z).distance_to(a+ab*t)
	var half := WALL_TOP*0.5
	if s >= half+WALL_SIDE: return 0.0
	var top := minf(float(p[3]),float(q[3]))*WALL_SHARE*(1.0-WALL_SAG*sin(PI*t))
	if s <= half: return top
	var k := (s-half)/WALL_SIDE
	return top*(1.0-k*k*(3.0-2.0*k))

## --- The stamper's contract (scripts/endless/land_pieces.gd) ----------------

## The cluster's rise over the ground it stands on at local (x, z); 0 off it,
## its feet eased to 0.
static func rise(x: float, z: float) -> float:
	var sh := shapes()
	if not _box.has_point(Vector2(x,z)): return 0.0
	var h := wall_rise(x,z)
	for i in TOWERS.size():
		h = maxf(h,tower_rise(TOWERS[i],sh[i],x,z))
	return h

## The local box `rise` is 0 outside of.
static func reach() -> Rect2:
	shapes()
	return _box

## --- The study's land --------------------------------------------------------

## The meadow: a faint roll, the rim's low hills far out.
static func floor_height(x: float, z: float) -> float:
	var h := 0.6*sin(x*0.009+0.7)*sin(z*0.011+1.9)+0.3*sin((x+z)*0.027)
	var r := Vector2(x,z).length()
	if r > MEADOW_R:
		h += RIM_RISE*smoothstep(MEADOW_R,MEADOW_R+RIM_RUN,r)*(0.8+0.2*sin(atan2(z,x)*5.0))
	return h

## The land's height at local (x, z).
static func height(x: float, z: float) -> float:
	return floor_height(x,z)+rise(x,z)

## The ground's normal at (x, z).
static func normal(x: float, z: float) -> Vector3:
	var e := 0.75
	return Vector3(height(x-e,z)-height(x+e,z),2.0*e,height(x,z-e)-height(x,z+e)).normalized()

## Bare rock (a wall, a bare top or scree) at (x, z), else grass.
static func is_rock(x: float, z: float) -> bool:
	return normal(x,z).y < ROCK_UP or (rise(x,z) > TALUS_H+1.0 and not grassy(x,z))

## Whether the tower standing highest at (x, z) has a grassy top (false off
## every tower).
static func grassy(x: float, z: float) -> bool:
	var sh := shapes()
	var best := 0.5
	var g := false
	for i in TOWERS.size():
		var h := tower_rise(TOWERS[i],sh[i],x,z)
		if h > best:
			best = h
			g = int(TOWERS[i][16]) == 1
	if wall_rise(x,z) >= best: return true
	return g

## 0..1: how much of the surface at (x, z) is the towers' pale granite (their
## walls, bare tops and the low wall; not grassy tops, not the meadow).
static func tint(x: float, z: float) -> float:
	var r := rise(x,z)
	if r < 0.5: return 0.0
	if r > TALUS_H+1.0 and not grassy(x,z): return 1.0
	return smoothstep(ROCK_UP+0.08,ROCK_UP-0.08,normal(x,z).y)*smoothstep(0.5,TALUS_H,r)

## The tallest tower's row.
static func tallest() -> int:
	var best := 0
	for i in TOWERS.size():
		if float(TOWERS[i][3]) > float(TOWERS[best][3]): best = i
	return best

## How far (x, z) is from the main lane's middle line.
static func off_lane(p: Vector2) -> float:
	var best := INF
	for k in MAIN_LANE.size()-1:
		var a: Vector2 = MAIN_LANE[k]
		var b: Vector2 = MAIN_LANE[k+1]
		var ab := b-a
		var t := clampf((p-a).dot(ab)/ab.length_squared(),0.0,1.0)
		best = minf(best,p.distance_to(a+ab*t))
	return best

## The trees: [{at: Vector3 (base on the ground), tall: m, where: "meadow" or
## "top"}], the same every call. None on rock or in the cluster's lanes.
static func trees() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array = []
	# A few on every grassy top, well in from its rim.
	for i in TOWERS.size():
		var row: Array = TOWERS[i]
		if int(row[16]) != 1: continue
		var top_r: float = float(row[2])*0.5*float(row[4])
		var placed := 0
		var tries := 0
		while placed < TREES_PER_TOP and tries < 80:
			tries += 1
			var a := rng.randf()*TAU
			var p := Vector2(row[0],row[1])+Vector2(cos(a)*float(row[7]),sin(a))*sqrt(rng.randf())*top_r*0.7
			if rise(p.x,p.y) < float(row[3])-2.0 or is_rock(p.x,p.y): continue
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*0.7, "where": "top"})
			placed += 1
	# The meadow: in loose clumps round the cluster, none in it.
	var clumps: Array = []
	for k in 24:
		var a := rng.randf()*TAU
		clumps.append(Vector2(cos(a),sin(a))*rng.randf_range(560.0,MEADOW_R+200.0))
	var placed := 0
	var tries := 0
	var keep_clear := reach().grow(60.0)
	while placed < TREES_MEADOW and tries < TREES_MEADOW*40:
		tries += 1
		var p: Vector2
		if rng.randf() < 0.7:
			var c: Vector2 = clumps[rng.randi()%clumps.size()]
			var a := rng.randf()*TAU
			p = c+Vector2(cos(a),sin(a))*sqrt(rng.randf())*70.0
		else:
			var a := rng.randf()*TAU
			p = Vector2(cos(a),sin(a))*rng.randf_range(460.0,MEADOW_R+300.0)
		if keep_clear.has_point(p): continue
		# The start's approach up the main lane kept open.
		if off_lane(p) < 120.0: continue
		out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y), "where": "meadow"})
		placed += 1
	return out
