extends RefCounted
## A greybox piece of land: a cluster of granite towers standing in open
## meadow, with lanes to fly between them. Centred on its own origin; the
## wide main lane runs straight along z down x = 0 (enter at +z, the south,
## flying north to -z), medium lanes bend off it, one tight gap squeezes
## between two towers on the west, and two towers on the west are joined by
## a low rock wall to fly over.
##
## Pure functions of local (x, z) and the constants below; no scene state.
## studies/piece_towers.gd builds and flies it. Every size is a first guess.

## The towers, one row each, to move or retune one by hand:
## [x, z, base (m across), height (m), taper (the top's width over the
## base's), crown (m the top bulges over its rim: ~3 flat, 15+ rounded),
## stretch (long axis over short), turn (deg, the long axis from +x)].
## Main-lane walls: the towers either side of x = 0 have their inner faces
## at x = -60 and x = +60 (120 m apart).
const TOWERS := [
	[-100.0, 330.0, 80.0, 112.0, 0.84, 3.0, 1.3, 90.0],    # A: south-west, flat; the tight gap's south wall
	[-98.0, 239.0, 76.0, 150.0, 0.80, 22.0, 1.0, 0.0],     # C: rounded; the tight gap's north wall
	[-110.0, 66.0, 90.0, 220.0, 0.86, 8.0, 1.35, 90.0],    # B: the tallest, on the main lane by the middle
	[-102.0, -122.0, 84.0, 138.0, 0.90, 3.0, 1.3, 85.0],   # D: west of the lane, north of B, flat
	[-98.0, -332.0, 76.0, 96.0, 0.82, 16.0, 1.45, 95.0],   # N: the north-west end, rounded
	[-255.0, 50.0, 84.0, 165.0, 0.84, 3.0, 1.1, 20.0],     # G: joined to B by the low wall
	[-265.0, 200.0, 78.0, 88.0, 0.80, 24.0, 1.15, 40.0],   # H: low, rounded; turns the west lane
	[118.0, 300.0, 90.0, 126.0, 0.82, 18.0, 1.3, 100.0],   # I: south-east, rounded
	[104.0, 90.0, 86.0, 186.0, 0.88, 4.0, 1.25, 80.0],     # J: east of the middle, flat
	[104.0, -86.0, 88.0, 158.0, 0.85, 5.0, 1.4, 92.0],     # K: east, north of J, flat
	[128.0, -335.0, 80.0, 108.0, 0.90, 3.0, 1.2, 70.0],    # P: the north-east end, flat
	[234.0, -8.0, 80.0, 132.0, 0.81, 20.0, 1.0, 0.0],      # M: the east edge, rounded; turns the east lane
]
## The low wall: the two towers it joins (rows of TOWERS), its height as a
## share of the lower one's, its width on top and the run of its steep
## sides (m), and how far its middle sags (share of its height).
const WALL_FROM := 2
const WALL_TO := 5
const WALL_SHARE := 0.34
const WALL_TOP := 10.0
const WALL_SIDE := 9.0
const WALL_SAG := 0.15
## The foot of every tower: a scree apron TALUS_H m tall running TALUS_RUN m
## out from the wall's base to the meadow (the rise eased to 0 there).
const TALUS_H := 7.0
const TALUS_RUN := 12.0
## The rim of a top rounds over this many metres in from its edge.
const LIP := 4.0
## Vertical jointing: shallow grooves GROOVE_DEEP m deep every GROOVE_EVERY
## m round each wall.
const GROOVE_EVERY := 9.0
const GROOVE_DEEP := 1.6
## How far each tower's outline wanders from its ellipse (share of radius).
const WOBBLE := 0.07
## The meadow: a faint roll, flat out to MEADOW_R, then rising RIM_RISE m
## over RIM_RUN m (low hills to frame it).
const MEADOW_R := 1400.0
const RIM_RUN := 500.0
const RIM_RISE := 60.0
## Steeper than this (the normal's y under it) is bare rock, not grass.
const ROCK_UP := 0.7
## Trees: scattered in the meadow outside the cluster (none in its lanes),
## a few on each tower's top; their heights (m).
const TREES_MEADOW := 260
const TREES_PER_TOP := 4
const TREE_TALL := Vector2(12.0,22.0)
const TREE_SEED := 31
## The cluster's box (x0, z0, x1, z1): no meadow trees in it; rise is 0
## outside it.
const CLUSTER := Rect2(-340.0,-420.0,680.0,840.0)

## One tower's rise over the ground at (x, z) (0 off its foot).
static func tower_rise(row: Array, i: int, x: float, z: float) -> float:
	var dx: float = x-float(row[0])
	var dz: float = z-float(row[1])
	var r: float = float(row[2])*0.5
	var stretch: float = row[6]
	var reach_r := r*stretch*(1.0+WOBBLE*1.6)+TALUS_RUN+GROOVE_DEEP
	if dx*dx+dz*dz > reach_r*reach_r: return 0.0
	var turn := deg_to_rad(float(row[7]))
	var c := cos(turn)
	var s := sin(turn)
	var u := (dx*c+dz*s)/stretch
	var v := -dx*s+dz*c
	var d := sqrt(u*u+v*v)
	var a := atan2(v,u)
	var seed := float(i)*1.7+0.3
	var wob := 1.0+WOBBLE*(sin(3.0*a+seed)+0.6*sin(5.0*a+seed*2.3)+0.3*sin(9.0*a+seed*3.1))/1.9
	d /= wob
	var top_r: float = r*float(row[4])
	var h: float = row[3]
	# The jointing: grooves unevenly spaced (the angle warped), deeper on
	# some faces than others, fading out toward the foot.
	var every := GROOVE_EVERY*(0.8+0.4*fposmod(seed*0.37,1.0))
	var n := roundf(TAU*r/every)
	var g := 0.5+0.5*cos(n*(a+0.06*sin(2.0*a+seed))+seed*5.0)
	var deep := GROOVE_DEEP*(0.35+0.65*(0.5+0.5*sin(4.0*a+seed*1.3)))
	var foot := clampf((d-top_r)/(r-top_r),0.0,1.0)
	d += deep*g*g*(1.0-foot*foot)
	if d <= top_r-LIP:
		var k := d/(top_r-LIP)
		return h+float(row[5])*(1.0-k*k)
	if d <= top_r:
		# The rim rounds off into the wall.
		var k := (d-(top_r-LIP))/LIP
		return h-2.0*k*k
	if d <= r:
		# Near sheer, flaring a little into the scree at the foot.
		var k := (d-top_r)/(r-top_r)
		return TALUS_H+(h-2.0-TALUS_H)*pow(1.0-k,1.8)
	if d <= r+TALUS_RUN:
		var k := 1.0-(d-r)/TALUS_RUN
		return TALUS_H*k*k
	return 0.0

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
	if not CLUSTER.has_point(Vector2(x,z)): return 0.0
	var h := wall_rise(x,z)
	for i in TOWERS.size():
		h = maxf(h,tower_rise(TOWERS[i],i,x,z))
	return h

## The local box `rise` is 0 outside of.
static func reach() -> Rect2:
	return CLUSTER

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

## Bare rock (a wall or its scree) at (x, z), else grass.
static func is_rock(x: float, z: float) -> bool:
	return normal(x,z).y < ROCK_UP

## 0..1: how much of the surface at (x, z) is the towers' pale granite (their
## walls and the low wall; not their grassy tops, not the meadow).
static func tint(x: float, z: float) -> float:
	var r := rise(x,z)
	if r < 0.5: return 0.0
	return smoothstep(ROCK_UP+0.08,ROCK_UP-0.08,normal(x,z).y)*smoothstep(0.5,TALUS_H,r)

## The tallest tower's row.
static func tallest() -> int:
	var best := 0
	for i in TOWERS.size():
		if float(TOWERS[i][3]) > float(TOWERS[best][3]): best = i
	return best

## The trees: [{at: Vector3 (base on the ground), tall: m, where: "meadow" or
## "top"}], the same every call. None on rock or in the cluster's lanes.
static func trees() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array = []
	# A few on every top, well in from its rim.
	for i in TOWERS.size():
		var row: Array = TOWERS[i]
		var top_r: float = float(row[2])*0.5*float(row[4])
		var placed := 0
		var tries := 0
		while placed < TREES_PER_TOP and tries < 60:
			tries += 1
			var a := rng.randf()*TAU
			var p := Vector2(row[0],row[1])+Vector2(cos(a),sin(a))*sqrt(rng.randf())*top_r*0.6
			if is_rock(p.x,p.y): continue
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*0.7, "where": "top"})
			placed += 1
	# The meadow: in loose clumps round the cluster, none in it.
	var clumps: Array = []
	for k in 24:
		var a := rng.randf()*TAU
		clumps.append(Vector2(cos(a),sin(a))*rng.randf_range(520.0,MEADOW_R+200.0))
	var placed := 0
	var tries := 0
	var keep_clear := CLUSTER.grow(60.0)
	while placed < TREES_MEADOW and tries < TREES_MEADOW*40:
		tries += 1
		var p: Vector2
		if rng.randf() < 0.7:
			var c: Vector2 = clumps[rng.randi()%clumps.size()]
			var a := rng.randf()*TAU
			p = c+Vector2(cos(a),sin(a))*sqrt(rng.randf())*70.0
		else:
			var a := rng.randf()*TAU
			p = Vector2(cos(a),sin(a))*rng.randf_range(420.0,MEADOW_R+300.0)
		if keep_clear.has_point(p): continue
		# The start's approach down the main lane kept open.
		if absf(p.x) < 120.0 and p.y > 0.0: continue
		out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y), "where": "meadow"})
		placed += 1
	return out
