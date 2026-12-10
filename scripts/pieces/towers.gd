extends RefCounted
## A greybox piece of land: a cluster of weathered granite towers standing in
## open meadow, with lanes to fly between them. Centred on its own origin. The
## wide main lane (MAIN_LANE) enters from the south (+z) up x = -20, then bends
## once at the middle to run north-north-east past the tallest tower; medium
## lanes branch off west, a tight slot runs north-south between two tall towers
## east of the lane's southern leg, and two towers on the west are joined by a
## low rock wall to fly over.
##
## The rock breaks along two joint sets shared by the whole piece (JOINTS):
## every tower's plan is cut by faces along them, its bold cracks are the
## joints that cross it, and its top is broken into blocks between them that
## stand at different heights. Towers rise in uneven tiers (benches where a
## slab fell away, the part above sometimes off-centre); some are bundles of
## fused columns; one has fallen and lies as a boulder pile. Fallen boulders,
## talus cones under the cracks and low rock ribs gather at the feet, kept out
## of the lanes.
##
## Pure functions of local (x, z) and the constants below; no scene state
## (the shapes are worked out from the tables once and kept). Every size is a
## first guess. studies/piece_towers.gd builds and flies it.

## The towers, one row each, to move or retune one by hand:
##  0 x, 1 z: the foot's centre.
##  2 base: m across the short way; 3 height (m) of the top's rim.
##  4 taper: the top's width over the base's (tiers and walls between).
##  5 crown: m the summit stands over its rim.
##  6 kind: 0 a top broken into joint blocks, 1 the spire (one at most),
##    2 a butte (a broad top, its blocks barely broken).
##  7 stretch: long way over short; 8 turn: deg, the long axis from +x.
##  9 benches: 0..2 ledges where the wall steps in, at uneven heights.
##  10 lean: m the part above the benches stands off-centre (one face runs
##     sheer past them).
##  11 bundle: 0..2 more columns fused to it, lower and narrower.
##  12 away: deg, which way the lean and the fused columns go (kept off the
##     lanes).
##  13 split: m deep a cleft cuts the summit across its long axis.
##  14 scree: m tall the apron at its foot (0: the wall meets the meadow).
##  15 grass: 1 a grassy top with trees, 0 bare rock.
##  16 jag: how unevenly far out its faces stand (share of the radius).
##  17 face (optional): deg, the outward normal of one more pair of faces,
##     unturned (a fin's long faces kept along a line).
const TOWERS := [
	[112.0, 4.0, 50.0, 222.0, 0.42, 5.0, 0, 1.3, 30.0, 2, 7.0, 1, 40.0, 28.0, 6.0, 0, 0.16],        # A: the tallest, a fused tower narrowing in tiers, inside the bend
	[-78.0, -178.0, 90.0, 112.0, 0.90, 4.0, 2, 1.55, 70.0, 1, 0.0, 0, 200.0, 0.0, 7.0, 1, 0.20],   # B: broad butte, the bend's outside
	[-140.0, 360.0, 80.0, 96.0, 0.88, 3.0, 2, 1.6, 100.0, 1, 0.0, 0, 180.0, 0.0, 7.0, 1, 0.22],    # C: broad butte, south-west by the lane
	[53.0, 290.0, 41.0, 198.0, 0.60, 8.0, 0, 1.45, 95.0, 1, 4.0, 0, 200.0, 50.0, 0.0, 0, 0.10],    # D: slender, split summit; the slot's west wall
	[140.0, 276.0, 55.0, 182.0, 0.46, 6.0, 0, 1.3, 85.0, 2, 9.0, 2, 10.0, 0.0, 0.0, 0, 0.12],      # E: tall, fused columns behind; the slot's east wall
	[-178.0, 174.0, 42.0, 176.0, 0.58, 10.0, 0, 1.2, 20.0, 2, 5.0, 0, 200.0, 0.0, 5.0, 0, 0.14],   # F: slender, stepped; the low wall's east end
	[-290.0, 34.0, 88.0, 88.0, 0.90, 3.0, 2, 1.25, 40.0, 0, 0.0, 0, 180.0, 0.0, 7.0, 1, 0.22],     # G: broad low butte; the low wall's west end
	[-190.0, -76.0, 66.0, 166.0, 0.58, 5.0, 0, 1.3, 10.0, 2, 10.0, 2, 215.0, 0.0, 6.0, 0, 0.16],   # H: a bundle of fused columns, leaning
	[200.0, -350.0, 37.0, 158.0, 0.50, 6.0, 0, 1.15, 120.0, 1, 3.0, 0, 250.0, 0.0, 5.0, 0, 0.18],  # J: slender, broken top, past the river from the south leg
	[200.0, -214.0, 60.0, 134.0, 0.80, 10.0, 2, 1.35, -20.0, 1, 0.0, 1, 330.0, 0.0, 7.0, 1, 0.22], # K: rounded, grassy, a column fused on; past the river from the bend
	[-120.0, -480.0, 56.0, 34.0, 0.80, 2.0, 0, 1.2, 60.0, 0, 0.0, 0, 0.0, 0.0, 8.0, 0, 0.24],        # M: the fallen tower's stump (FALLEN), out by the south way in
	[-170.0, 640.0, 46.0, 128.0, 0.55, 12.0, 0, 1.25, 150.0, 1, 6.0, 0, 20.0, 26.0, 5.0, 0, 0.18], # N: outlier by the main lane's south mouth, a split pillar (the Nahanni row turned round: kept off the river side)
	# The close leg's wall, west of it about 15 m off: fins in line with
	# A's east face, two north of A and three south, stepping down toward
	# the start, split apart by CUTS (Q2 and Q3 stay fused); each face
	# turned a few degrees its own way.
	[101.0, 104.0, 40.0, 104.0, 0.64, 5.0, 0, 1.25, 90.0, 1, 5.0, 0, 0.0, 0.0, 1.5, 0, 0.12, 177.0],    # P1
	[102.0, 72.0, 44.0, 122.0, 0.60, 6.0, 0, 1.6, 88.0, 1, 6.0, 0, 0.0, 0.0, 1.5, 0, 0.14, 184.0],    # P2
	[99.0, -70.0, 42.0, 118.0, 0.62, 5.0, 0, 1.6, 92.0, 2, 6.0, 0, 0.0, 0.0, 1.5, 0, 0.12, 182.0],    # Q1
	[102.0, -125.0, 46.0, 104.0, 0.66, 6.0, 0, 1.6, 90.0, 1, 6.0, 0, 0.0, 0.0, 1.5, 0, 0.14, 176.0],   # Q2
	[100.0, -170.0, 40.0, 86.0, 0.66, 4.0, 0, 1.7, 94.0, 1, 5.0, 0, 0.0, 0.0, 1.5, 0, 0.12, 183.0],   # Q3
]
## The main lane's middle line (south to north) with its one bend; the start
## looks up it, and no meadow trees stand near it.
const MAIN_LANE := [Vector2(-20.0,700.0),Vector2(-20.0,20.0),Vector2(105.0,-460.0)]
## The other ways through, kept clear of boulders, ribs and foot trees: pairs
## of TOWERS rows (the medium lanes, the main lane's walls, the slot).
const LANES := [[2,5],[1,7],[6,7],[3,4],[2,3],[0,9],[1,8],[0,1],[0,3]]
## The slot's flown line (x) and its run (z), kept clear.
const SLOT_X := 91.0
const SLOT_Z := Vector2(80.0,600.0)
## The main lane's half-width kept free of boulders and foot trees (m).
const LANE_KEEP := 62.0
## In a map: the slot's half-width kept free of the map's forest (m), and how
## far past the main lane's and the slot's ends the forest stays off (m).
const SLOT_KEEP := 30.0
const TREE_RUN_IN := 200.0
## Flown ways past the ends of the main lane and the slot, kept clear of
## trees by WAYS_KEEP m (narrower than the lanes): the way in from the start
## (round and up the river bank onto the main lane's south end), the main
## lane run on north and the slot run on north.
const WAYS := [
	[Vector2(150.0,-610.0),Vector2(110.0,-690.0),Vector2(105.0,-460.0)],
	[Vector2(-20.0,880.0),Vector2(-20.0,1240.0)],
	[Vector2(91.0,780.0),Vector2(91.0,1020.0)],
]
const WAYS_KEEP := 24.0

## The two joint sets: the strike (deg from +x) of each set's vertical planes,
## and the spread (m) between neighbouring planes, uneven.
const JOINTS := [24.0, 107.0]
const JOINT_GAP := Vector2(14.0,52.0)
## Share of the planes that open into bold cracks on the walls, and how deep
## (m, at the boldest) and wide (m at the wall) a crack is, V-shaped.
const CRACK_SHARE := 0.5
const CRACK_DEEP := 9.0
const CRACK_WIDE := 10.0
## The outline's small wander (m) and its middle wander (share of the radius).
const WANDER := 1.6
const WANDER_MID := 0.05
## Bins round each column's outline.
const BINS := 96
## The plan's lobes (share of the radius the outline bulges and pinches,
## over two to four lobes round it) and its bays: how many bite into each
## column, their half-width (deg) and depth (share of the radius). The upper
## tier's own lobes (share), so the plan changes with height.
const LOBE := 0.16
const BAYS := Vector2i(1,3)
const BAY_WIDE := Vector2(9.0,20.0)
const BAY_DEEP := Vector2(0.14,0.32)
const UP_LOBE := 0.12
## A top leans: its slope (rise over run) at least and at most, so the top
## tier stands taller on one side.
const TILT := Vector2(0.05,0.2)
## The splits: grass-floored gaps cut through rock that read as one slab,
## each [x0, z0, x1, z1 (local, the gap's middle line), half (m, the floor's
## half-width), phase]. The walls climb in columns and ledges (_wall_cap) out from the
## floor's edge; the floor's half-width wanders by CUT_WANDER of itself along
## the gap.
const CUTS := [
	[55.0, 92.0, 150.0, 84.0, 8.0, 0.3],          # P1 | P2: tight, a bank
	[48.0, 41.0, 165.0, 33.0, 10.0, 1.7],         # P2 | A
	[48.0, -33.0, 165.0, -42.0, 9.0, 2.9],       # A | Q1
	[48.0, -94.0, 150.0, -104.0, 14.0, 4.1],       # Q1 | Q2: level
	[100.0, 232.0, 205.0, 330.0, 8.0, 0.9],       # E split, leaving the slot north-west: a bank
	[-144.4, -141.0, -3.4, -192.4, 14.0, 5.3],    # B in two across its long way
	[-205.8, 330.1, -67.9, 354.5, 13.0, 2.2],     # C in two across its long way
]
const CUT_WANDER := 0.45
## The shelves: grass benches on a tower's flank at several heights, each run
## reached by a grass ramp from the meadow or the bench below, flown along
## under the wall above and off the far end. Each [points (local, the line
## flown), heights (m over the meadow at each point, eased over TER_EASE m
## either way), inner half (m toward the rock: the bench cuts back into the
## tower this far, so the wall above stands back), outer half (m), rock side
## (+1 the rock on the line's left, -1 on its right), shave (optional, m: rock
## on the open side within this far of the edge is cut down to the bench's
## face, so a bench carved into a face leaves no lip)]. Past its edges a bench
## drops in columns and ledges (_wall_cap); each edge steps in and out by up to TER_JAG m
## joint block by joint block, so the wall above and the face below break
## along the joints like the towers' own faces.
const TERRACES := [
	# G: round its south and west flanks from the G-H lane: a ramp to a bench
	# at 15 m, a second ramp to one at 40 m, off its north end toward F.
	[[Vector2(-208.0,-16.0),Vector2(-264.3,-36.5),Vector2(-283.5,-40.7),Vector2(-303.0,-39.9),Vector2(-321.7,-34.0),Vector2(-338.2,-23.5),Vector2(-351.4,-9.0),Vector2(-360.5,8.3),Vector2(-364.7,27.5),Vector2(-363.9,47.0),Vector2(-358.0,65.7),Vector2(-347.5,82.2),Vector2(-333.0,95.4),Vector2(-315.7,104.5),Vector2(-296.5,108.7),Vector2(-277.0,107.9),Vector2(-258.3,102.0)],
	 [0.0,12.0,15.0,15.0,15.0,15.0,17.7,21.8,25.8,29.9,34.0,38.1,40.0,40.0,40.0,40.0,40.0],35.0,15.0,-1.0],
	# The fin wall's face toward the close leg, south to north: a ramp from the
	# meadow south of Q3, a bench at 18 m along Q3 and Q2, then rising rock to
	# rock across the splits (each gap a hop): Q1 at 24, A at 31, then a
	# step down to P2 and P1 at 18 (a held line sinks ~13 m crossing P2|A,
	# so a climb onto P2 ran it into P2's wall), off P1's north end over the
	# close leg's bend.
	[[Vector2(80.0,-310.0),Vector2(90.0,-250.0),Vector2(96.0,-200.0),Vector2(96.0,-120.0),Vector2(96.0,-85.0),Vector2(96.0,-50.0),Vector2(96.0,-15.0),Vector2(96.0,20.0),Vector2(96.0,60.0),Vector2(96.0,95.0),Vector2(96.0,125.0)],
	 [0.0,8.0,18.0,18.0,20.0,24.0,28.0,31.0,18.0,18.0,18.0],9.0,8.0,-1.0,14.0],
	# B's face toward the main lane's south leg, south to north: a ramp from
	# the meadow to a bench at 24 m on B's south half, across B's split (a
	# hop) to 28 m on its north half, off the north end (short of the Q1|Q2
	# line, which passes north of B).
	[[Vector2(2.0,-310.0),Vector2(-12.0,-270.0),Vector2(-24.0,-235.0),Vector2(-30.0,-205.0),Vector2(-30.0,-160.0),Vector2(-31.0,-125.0)],
	 [0.0,9.0,17.0,24.0,26.0,28.0],10.0,10.0,1.0,14.0],
]
const TER_JAG := 8.0
const TER_EASE := 14.0
## The faces stand in by this share of the footprint's reach (a plan cut by
## faces stands out past the footprint at its corners).
const FIT := 0.85
## A broken top's blocks drop up to this share of the top tier's height (a
## butte's up to BUTTE_DROP m); TOP_WHOLE of the blocks stay whole.
const DROP_SHARE := 0.3
const BUTTE_DROP := 4.0
const TOP_WHOLE := 0.4
## Water streaks per column (besides one down every bold crack) and their
## width (m, uneven).
const STREAKS := Vector2i(2,5)
const STREAK_WIDE := 9.0
## Scars where a slab broke off the upper wall: how many per stepped column,
## how far in (m) and over how many bins.
const SCARS := 2
const SCAR_DEEP := Vector2(3.0,7.0)
const SCAR_BINS := Vector2i(4,9)

## The fallen tower: its stump's row, the way it fell (deg from +x), the run
## of its pile (m) and how many blocks.
const FALLEN_ROW := 10
const FALLEN_DIR := 300.0
const FALLEN_RUN := 190.0
const FALLEN_BLOCKS := 12
## Fallen boulders round every foot: one per BOULDER_EVERY m of a tower's
## height (plus two), 3 to 15 m tall, fewer and smaller farther out.
const BOULDER_EVERY := 18.0
const BOULDER_H := Vector2(3.0,15.0)
## A block's sides fall over 1/BOULDER_EDGE of its half-width.
const BOULDER_EDGE := 6.0
## Low rock ribs out from some feet, away from the lanes: x0, z0 (at a foot),
## x1, z1 (the far end), height at the foot (m), width (m).
const RIBS := [
	[-325.0, 50.0, -385.0, 80.0, 10.0, 30.0],   # out west from G
	[-112.0, -222.0, -170.0, -305.0, 9.0, 26.0],  # north-west from B
	[-176.0, 394.0, -252.0, 452.0, 8.0, 24.0],   # south-west from C
]

## A rib's joint blocks past this share of the drop are gone (gaps).
const RIB_GAP := 0.7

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
## apron runs SCREE_RUN m out per metre of its height; under a bold crack it
## builds a cone CONE times taller.
const TALUS_H := 7.0
const SCREE_RUN := 2.8
const CONE := 1.6
## The rim of a top rounds over this many metres in from its edge.
const LIP := 3.0
## The lowest tier's wall flares out toward the foot by this power on the
## height (1 straight); the tiers above are straight.
const FLARE := 1.35
## A split summit's cleft walls climb this many metres per metre out.
const SPLIT_STEEP := 3.0
## The study's meadow: flat out to MEADOW_R (the map's ground under the row),
## then rising RIM_RISE m over RIM_RUN m.
const MEADOW_R := 1400.0
const RIM_RUN := 500.0
const RIM_RISE := 60.0
## Low rock outcrops in the meadow, away from the cluster: x, z, long and
## short half-widths, height (m), turn (deg).
const OUTCROPS := [
	[-640.0, 520.0, 75.0, 40.0, 11.0, 24.0],
	[660.0, -430.0, 95.0, 50.0, 14.0, 107.0],
]
## Steeper than this (the normal's y under it) is bare rock, not grass.
const ROCK_UP := 0.7
## Trees: groves in the meadow outside the cluster (none in its lanes), a few
## on each grassy top, groves at the feet under the gullies, some on ledges
## and along the low wall; their heights (m).
const TREES_MEADOW := 240
const TREES_PER_TOP := 6
const GROVES := 20
const FOOT_GROVES := 14
const TREE_TALL := Vector2(9.0,24.0)
const TREE_SEED := 31

## The ground it stands on in its map (towers_site.gd, a grid in the piece's
## frame): the lanes are graded against it, and the study draws it.
const Site = preload("res://scripts/pieces/towers_site.gd")
## The skim lines besides the main lane and the slot, low ways between the
## towers on grass: [points (local), half width (m) kept clear and graded].
## The west cross runs from the slot's loop (its west end turns north on the
## meadow short of the river) through the gap between A and D/E, over the slot
## and the main lane; the east loop leaves the main lane through
## the gap between C and F, runs along the slope's foot on its flat step past
## C and N and comes back down into the main lane by its north mouth (out on
## the slope itself the ground climbs 50 in 100).
const SKIM := [
	[[Vector2(171.0,140.0),Vector2(91.0,140.0),Vector2(-20.0,150.0)],40.0,0.3,90.0],
	[[Vector2(-20.0,230.0),Vector2(-160.0,262.0),Vector2(-320.0,330.0),Vector2(-320.0,700.0),Vector2(-160.0,850.0),Vector2(-20.0,960.0)],32.0,0.6,140.0],
	# The slot's loop: on past E's south foot, round one even turn (80 m
	# radius) through the west cross's west end and north up the meadow
	# west of E (the river 80 m or more off), round again (80 m) short of
	# the megalith avenue's south end and back into the slot at world
	# (539,620).
	[[Vector2(91.0,310.0),Vector2(91.0,220.0),Vector2(93.7,199.3),Vector2(101.7,180.0),Vector2(114.4,163.4),Vector2(131.0,150.7),Vector2(150.3,142.7),Vector2(171.0,140.0),Vector2(191.7,142.7),Vector2(211.0,150.7),Vector2(227.6,163.4),Vector2(240.3,180.0),Vector2(248.3,199.3),Vector2(251.0,220.0),Vector2(251.0,390.0),Vector2(248.3,410.7),Vector2(240.3,430.0),Vector2(227.6,446.6),Vector2(211.0,459.3),Vector2(191.7,467.3),Vector2(171.0,470.0),Vector2(150.3,467.3),Vector2(131.0,459.3),Vector2(114.4,446.6),Vector2(101.7,430.0),Vector2(93.7,410.7),Vector2(91.0,390.0),Vector2(91.0,330.0)],28.0,0.3,90.0],
	# The close leg: out of the slot's mouth, eased over 25 m, then straight
	# down the wall of P1, P2, A and Q1 to Q3 (about 270 m) 14 to 20 m off
	# it, on to the main lane's south leg.
	[[Vector2(91.0,250.0),Vector2(91.0,220.0),Vector2(87.1,197.5),Vector2(78.5,175.0),Vector2(69.9,152.5),Vector2(66.0,130.0),Vector2(66.0,-290.0),Vector2(74.0,-340.0)],16.0,0.3,60.0],
]
## The floors graded along their line: the main lane (run on to the north and
## to the river at the south), the slot and the skim lines: [points, half (m),
## cross (the share of the ground's slope across the line kept: 0 level
## across, so a line on a slope is a shelf with a cut bank), blend (m)]. Each
## blends to the map's ground over its blend (FLOOR_BLEND if none, uneven
## along the line by BLEND_WANDER) past its half and over FLOOR_END m at its
## ends, and keeps off the river (WATER_KEEP).
const MAIN_FLOOR := [[Vector2(105.0,-460.0),Vector2(-20.0,20.0),Vector2(-20.0,700.0),Vector2(-20.0,1020.0)],56.0,0.15,90.0]
const SLOT_FLOOR := [[Vector2(91.0,20.0),Vector2(91.0,760.0)],18.0]
const FLOOR_BLEND := 70.0
const BLEND_WANDER := 0.35
## Low swells (m) left on a floor's blend, so its edge is not a drawn line.
const FLOOR_SWELL := 0.9
## Blocks fallen at the foot of a cut bank (where a line's uphill side stands
## BANK_RISE m over its line BANK_LOOK m out): one tried every BANK_EVERY m.
const BANK_RISE := 8.0
const BANK_LOOK := 60.0
const BANK_EVERY := 26.0
const FLOOR_END := 140.0
## A floor's level along its line: the ground along it averaged FLOOR_SMOOTH m
## either way (a knoll on the line is cut, a dip filled).
const FLOOR_SMOOTH := 160.0
## No grade within WATER_KEEP.x m of the river, the full grade past .y.
const WATER_KEEP := Vector2(30.0,80.0)
## A tower stands level: what it rises over LEVEL_H m is measured from the
## graded ground at its middle, so its top is level and its foot meets the
## slope.
const LEVEL_H := 14.0

## The worked-out shapes: columns (one Dictionary each), boulders (rows of
## 8 floats), the joint planes, the lookup grid and the cluster's box.
static var _cols: Array = []
static var _bould := PackedFloat32Array()
static var _planes: Array = []
static var _bold: Array = []
static var _normals: Array = []
static var _grid: Array = []
static var _gw := 0
static var _gh := 0
static var _box := Rect2()
## The shelves worked out: {pts, hs, cum (m along at each point), len, box}.
static var _ter: Array = []
## The graded floors: {line, half, box, level (every FLOOR_STEP m)}.
static var _floors: Array = []
const FLOOR_STEP := 10.0
## The grade baked on a GRADE_CELL m grid over the floors' box (bilinear
## between), and the site's tables as packed arrays.
const GRADE_CELL := 6.0
static var _gg := PackedFloat32Array()
static var _gbox := Rect2()
static var _gnx := 0
static var _gnz := 0
static var _site_g := PackedFloat32Array(Site.GROUND)
static var _site_w := PackedFloat32Array(Site.WATER)
const CELL := 32.0
const BSTRIDE := 8

## --- Joints ------------------------------------------------------------------

static func _hash(a: int, b: int, c: int) -> float:
	var h := (a*73856093) ^ (b*19349663) ^ (c*83492791)
	h = ((h ^ (h >> 13))*1274126177) & 0x7fffffff
	return float(h & 0xffff)/65535.0

## The joint planes: per set, sorted offsets along its normal, and how bold
## each is as a crack (0 most of them).
static func _make_joints() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4127
	for k in JOINTS.size():
		var a := deg_to_rad(float(JOINTS[k])+90.0)
		_normals.append(Vector2(cos(a),sin(a)))
		var offs := PackedFloat32Array()
		var bold := PackedFloat32Array()
		var u := -1200.0+rng.randf()*40.0
		while u < 1200.0:
			offs.append(u)
			bold.append(rng.randf_range(0.5,1.0) if rng.randf() < CRACK_SHARE else 0.0)
			u += rng.randf_range(JOINT_GAP.x,JOINT_GAP.y)
		_planes.append(offs)
		_bold.append(bold)

## 0..1: how far the joint block at (x, z) has dropped (0 for TOP_WHOLE of them).
static func block(x: float, z: float, id: int) -> float:
	var n0: Vector2 = _normals[0]
	var n1: Vector2 = _normals[1]
	var p0: PackedFloat32Array = _planes[0]
	var p1: PackedFloat32Array = _planes[1]
	var h := _hash(p0.bsearch(x*n0.x+z*n0.y),p1.bsearch(x*n1.x+z*n1.y),id)
	return 0.0 if h < TOP_WHOLE else (h-TOP_WHOLE)/(1.0-TOP_WHOLE)

## --- Columns -----------------------------------------------------------------

## A column: its outline table round centre c, its tiers and top.
static func _column(c: Vector2, base: float, h: float, taper: float, crown: float, kind: int,
		stretch: float, turn_deg: float, benches: int, lean: float, away_deg: float, split: float,
		scree: float, grass: int, jag: float, id: int, face_deg: float = NAN) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919*(id+3)
	var r := base*0.5
	var turn := deg_to_rad(turn_deg)
	var ax := Vector2(cos(turn),sin(turn))
	var bx := Vector2(-ax.y,ax.x)
	# The plan: faces cut along the joints (both ways of both sets) and one or
	# two odd ones, each standing out unevenly from the stretched footprint.
	var faces: Array = []
	var dirs: Array = []
	for n: Vector2 in _normals:
		dirs.append(n)
		dirs.append(-n)
	for k in rng.randi_range(1,3):
		var a := rng.randf()*TAU
		dirs.append(Vector2(cos(a),sin(a)))
	for n0: Vector2 in dirs:
		var n := n0.rotated(deg_to_rad(rng.randf_range(-9.0,9.0)))
		var sup := sqrt(pow(r*stretch*n.dot(ax),2.0)+pow(r*n.dot(bx),2.0))
		faces.append([n,FIT*sup*(1.0+jag*rng.randf_range(-1.0,0.7))])
	if not is_nan(face_deg):
		for sg: float in [1.0,-1.0]:
			var n := Vector2.from_angle(deg_to_rad(face_deg))*sg
			var sup := sqrt(pow(r*stretch*n.dot(ax),2.0)+pow(r*n.dot(bx),2.0))
			faces.append([n,FIT*sup*(1.0+jag*rng.randf_range(-0.4,0.4))])
	var tab := PackedFloat32Array()
	tab.resize(BINS+1)
	for b in BINS:
		var a := -PI+TAU*float(b)/BINS
		var u := Vector2(cos(a),sin(a))
		var best := INF
		for f: Array in faces:
			var n: Vector2 = f[0]
			var dn := u.dot(n)
			if dn > 0.05: best = minf(best,float(f[1])/dn)
		tab[b] = minf(best,r*stretch*1.6)
	# Corners rounded off, then lobes and bays (their own seed, so the rest
	# of the column's draws stay as they were), then the middle and small
	# wanders.
	tab = _smooth(tab,2)
	var lr := RandomNumberGenerator.new()
	lr.seed = 5381*(id+7)
	var lp := [lr.randf()*TAU,lr.randf()*TAU,lr.randf()*TAU,lr.randf()*TAU]
	var bays: Array = []
	for k in lr.randi_range(BAYS.x,BAYS.y):
		bays.append([lr.randf()*TAU-PI,deg_to_rad(lr.randf_range(BAY_WIDE.x,BAY_WIDE.y)),lr.randf_range(BAY_DEEP.x,BAY_DEEP.y)])
	var ta := lr.randf()*TAU
	var tilt := Vector2(cos(ta),sin(ta))*(lr.randf_range(TILT.x,TILT.y) if kind != 1 else 0.0)
	var up_lobe := PackedFloat32Array()
	up_lobe.resize(BINS+1)
	for b in BINS:
		var a := -PI+TAU*float(b)/BINS
		var m := 1.0+LOBE*(0.5*sin(2.0*a+lp[0])+0.35*sin(3.0*a+lp[1])+0.15*sin(4.0*a+lp[2]))
		for by: Array in bays:
			var da := wrapf(a-float(by[0]),-PI,PI)/float(by[1])
			m -= float(by[2])*exp(-da*da)
		tab[b] *= maxf(m,0.45)
		up_lobe[b] = 1.0+UP_LOBE*sin(3.0*a+lp[3])
	var ph := rng.randf()*TAU
	var ph2 := rng.randf()*TAU
	var small := PackedFloat32Array()
	small.resize(BINS+1)
	for b in BINS: small[b] = rng.randf_range(-1.0,1.0)*WANDER
	small = _smooth(small,1)
	for b in BINS:
		var a := -PI+TAU*float(b)/BINS
		tab[b] *= 1.0+WANDER_MID*(0.6*sin(2.0*a+ph)+0.4*sin(5.0*a+ph2))
		tab[b] += small[b]
	# Bold cracks: where a bold joint plane cuts across the wall.
	var notch := PackedFloat32Array()
	notch.resize(BINS+1)
	for b in BINS:
		var a := -PI+TAU*float(b)/BINS
		var u := Vector2(cos(a),sin(a))
		var p := c+u*tab[b]
		for k in _normals.size():
			var n: Vector2 = _normals[k]
			if absf(u.dot(n)) > 0.6: continue
			var offs: PackedFloat32Array = _planes[k]
			var bold: PackedFloat32Array = _bold[k]
			var w := p.dot(n)
			var i := offs.bsearch(w)
			for j in [i-1,i]:
				if j < 0 or j >= offs.size() or bold[j] <= 0.0: continue
				var off := absf(w-offs[j])
				if off < CRACK_WIDE*0.5:
					notch[b] = maxf(notch[b],bold[j]*(1.0-off/(CRACK_WIDE*0.5)))
	var deep := CRACK_DEEP*clampf(base/70.0,0.45,1.0)
	for b in BINS:
		tab[b] = maxf(tab[b]-deep*notch[b],r*0.4)
	tab[BINS] = tab[0]
	# Scree: uneven round the foot, a cone under every bold crack.
	var scr := PackedFloat32Array()
	scr.resize(BINS+1)
	var cone := _smooth(notch,3)
	var ph3 := rng.randf()*TAU
	for b in BINS:
		var a := -PI+TAU*float(b)/BINS
		scr[b] = scree*(0.65+0.35*sin(3.0*a+ph3)+CONE*minf(cone[b]*2.0,1.0))
	scr[BINS] = scr[0]
	# Water streaks: down the cracks and in a few other runs.
	var streak := PackedFloat32Array()
	streak.resize(BINS+1)
	var nk := _smooth(notch,2)
	for b in BINS: streak[b] = minf(nk[b]*1.5,1.0)
	var arc := r*TAU/BINS
	for k in rng.randi_range(STREAKS.x,STREAKS.y):
		var b0 := rng.randi()%BINS
		var span := clampi(int(STREAK_WIDE/arc*rng.randf_range(0.5,1.5)),2,14)
		var v := rng.randf_range(0.5,1.0)
		for j in span:
			var b := (b0+j)%BINS
			streak[b] = maxf(streak[b],v*sin(PI*(float(j)+0.5)/span))
	streak = _smooth(streak,1)
	# Tiers: benches at uneven heights; the wall's shrink shared unevenly
	# between the tiers (one battered, one near sheer) and the benches.
	var ys: Array = [-1.0]
	var fr := [rng.randf_range(0.2,0.42),rng.randf_range(0.52,0.74)]
	if benches == 1: fr = [rng.randf_range(0.3,0.62)]
	for k in benches: ys.append(h*float(fr[k]))
	ys.append(h)
	var shrink := 1.0-taper
	var insets: Array = []
	var ins_sum := 0.0
	for k in benches:
		var v := rng.randf_range(0.07,0.15)
		insets.append(v)
		ins_sum += v
	var walls := maxf(shrink-ins_sum,0.05)
	var weights: Array = []
	var w_sum := 0.0
	for k in benches+1:
		var y_lo := maxf(float(ys[k]),0.0)
		var wgt := (float(ys[k+1])-y_lo)*rng.randf_range(0.25,1.2)
		weights.append(wgt)
		w_sum += wgt
	var away := Vector2(cos(deg_to_rad(away_deg)),sin(deg_to_rad(away_deg)))
	var tiers := PackedFloat32Array()
	var sf := 1.0
	for k in benches+1:
		if k > 0: sf -= float(insets[k-1])
		var st := maxf(sf-walls*float(weights[k])/w_sum,0.12)
		var o := away*lean*float(k)/maxf(float(benches),1.0)*rng.randf_range(0.7,1.0)
		tiers.append_array([o.x,o.y,sf,st,float(ys[k]),float(ys[k+1])])
		sf = st
	# Scars on the upper tier of a stepped column: recessed, fresh rock.
	var up := tab.duplicate()
	var fresh := PackedFloat32Array()
	fresh.resize(BINS+1)
	if benches > 0:
		for s in SCARS:
			var b0 := rng.randi()%BINS
			var span := rng.randi_range(SCAR_BINS.x,SCAR_BINS.y)
			var dp := rng.randf_range(SCAR_DEEP.x,SCAR_DEEP.y)
			for j in span:
				var b := (b0+j)%BINS
				var wgt := sin(PI*(float(j)+0.5)/span)
				up[b] = maxf(up[b]-dp*minf(wgt*1.6,1.0),r*0.35)
				fresh[b] = maxf(fresh[b],minf(wgt*1.6,1.0))
	for b in BINS: up[b] *= up_lobe[b]
	up[BINS] = up[0]
	fresh[BINS] = fresh[0]
	var far := 0.0
	for b in BINS: far = maxf(far,tab[b]+scr[b]*SCREE_RUN)
	return {
		"c": c, "tab": tab, "up": up, "scr": scr, "streak": streak, "fresh": fresh,
		"tiers": tiers, "nt": benches+1, "h": h, "crown": crown, "kind": kind,
		"split": split, "ax": ax, "grass": grass, "id": id, "r": r,
		"drop": BUTTE_DROP if kind == 2 else (0.0 if kind == 1 else (h-float(ys[benches]))*DROP_SHARE*(1.0 if benches > 0 else 0.6)),
		"reach": far+lean+4.0, "tone": rng.randf(), "tilt": tilt,
	}

## A wrapped table smoothed `n` times with [1, 2, 1].
static func _smooth(t: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var a := t.duplicate()
	for pass_ in n:
		var b := a.duplicate()
		for i in BINS:
			b[i] = 0.25*a[(i+BINS-1)%BINS]+0.5*a[i]+0.25*a[(i+1)%BINS]
		b[BINS] = b[0]
		a = b
	return a

## The shapes, worked out once.
static func shapes() -> Array:
	if not _cols.is_empty(): return _cols
	_make_joints()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2203
	for i in TOWERS.size():
		var row: Array = TOWERS[i]
		var c := Vector2(row[0],row[1])
		_cols.append(_column(c,row[2],row[3],row[4],row[5],row[6],row[7],row[8],row[9],row[10],row[12],row[13],row[14],row[15],row[16],i,
			float(row[17]) if row.size() > 17 else NAN))
	# The fused columns: lower, narrower, standing off the main one's side.
	for i in TOWERS.size():
		var row: Array = TOWERS[i]
		var n: int = row[11]
		for j in n:
			var main: Dictionary = _cols[i]
			var a := deg_to_rad(float(row[12])+(-1.0 if j == 0 else 1.0)*rng.randf_range(22.0,48.0))
			var base := float(row[2])*rng.randf_range(0.5,0.66)
			var c := Vector2(row[0],row[1])+Vector2(cos(a),sin(a))*(float(main.r)*rng.randf_range(0.6,0.85)+base*0.25)
			var hh := float(row[3])*(rng.randf_range(0.48,0.6) if j == 0 else rng.randf_range(0.66,0.8))
			_cols.append(_column(c,base,hh,rng.randf_range(0.6,0.8),rng.randf_range(3.0,8.0),0,rng.randf_range(1.1,1.4),
				float(row[8])+rng.randf_range(-30.0,30.0),rng.randi_range(0,1),3.0,float(row[12]),0.0,row[14],0,0.16,100+i*4+j))
	_make_boulders(rng)
	# The box and the lookup grid.
	var box := Rect2()
	var first := true
	for s: Dictionary in _cols:
		var e: float = s.reach
		var c: Vector2 = s.c
		var b := Rect2(c-Vector2(e,e),Vector2(e,e)*2.0)
		box = b if first else box.merge(b)
		first = false
	for k in _bould.size()/BSTRIDE:
		var e := maxf(_bould[k*BSTRIDE+2],_bould[k*BSTRIDE+3])
		box = box.merge(Rect2(Vector2(_bould[k*BSTRIDE],_bould[k*BSTRIDE+1])-Vector2(e,e),Vector2(e,e)*2.0))
	for rb: Array in RIBS:
		var w: float = float(rb[5])
		box = box.merge(Rect2(Vector2(rb[0],rb[1]),Vector2.ZERO).expand(Vector2(rb[2],rb[3])).grow(w))
	_make_terraces()
	for tr: Dictionary in _ter: box = box.merge(tr.box)
	_make_floors()
	_bake_grade()
	for f: Dictionary in _floors: box = box.merge(f.box)
	_box = box.grow(4.0)
	for s: Dictionary in _cols:
		var c: Vector2 = s.c
		s["lev"] = site_ground(c.x,c.y)+grade(c.x,c.y)
	_gw = int(ceil(_box.size.x/CELL))
	_gh = int(ceil(_box.size.y/CELL))
	_grid.resize(_gw*_gh)
	for k in _grid.size(): _grid[k] = PackedInt32Array()
	for k in _cols.size():
		var s: Dictionary = _cols[k]
		_grid_add(k,s.c,s.reach)
	for k in _bould.size()/BSTRIDE:
		_grid_add(_cols.size()+k,Vector2(_bould[k*BSTRIDE],_bould[k*BSTRIDE+1]),maxf(_bould[k*BSTRIDE+2],_bould[k*BSTRIDE+3]))
	return _cols

static func _grid_add(id: int, c: Vector2, e: float) -> void:
	var i0 := clampi(int((c.x-e-_box.position.x)/CELL),0,_gw-1)
	var i1 := clampi(int((c.x+e-_box.position.x)/CELL),0,_gw-1)
	var j0 := clampi(int((c.y-e-_box.position.y)/CELL),0,_gh-1)
	var j1 := clampi(int((c.y+e-_box.position.y)/CELL),0,_gh-1)
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var cell: PackedInt32Array = _grid[j*_gw+i]
			cell.append(id)
			_grid[j*_gw+i] = cell

## Whether a boulder or tree of half-width `margin` at p would stand in a lane.
static func in_lane(p: Vector2, margin: float) -> bool:
	if off_lane(p) < LANE_KEEP+margin: return true
	if absf(p.x-SLOT_X) < 26.0+margin and p.y > SLOT_Z.x and p.y < SLOT_Z.y: return true
	for sk: Array in SKIM:
		if _off(sk[0],p) < float(sk[1])+margin: return true
	for pr: Array in LANES:
		var ra: Array = TOWERS[int(pr[0])]
		var rb: Array = TOWERS[int(pr[1])]
		var a := Vector2(ra[0],ra[1])
		var b := Vector2(rb[0],rb[1])
		var ab := b-a
		var t := (p-a).dot(ab)/ab.length_squared()
		if t < 0.0 or t > 1.0: continue
		if p.distance_to(a+ab*t) < 22.0+margin: return true
	for ct: Array in CUTS:
		var a := Vector2(ct[0],ct[1])
		var b := Vector2(ct[2],ct[3])
		var ab := b-a
		var t := clampf((p-a).dot(ab)/ab.length_squared(),0.0,1.0)
		if p.distance_to(a+ab*t) < float(ct[4])*1.3+margin: return true
	# A shelf's way in from the meadow.
	for tr: Array in TERRACES:
		var sp: Array = tr[0]
		if _off([sp[0],sp[1]],p) < float(tr[3])+margin: return true
	return false

## The boulders: the fallen tower's pile and the scatter round every foot.
static func _make_boulders(rng: RandomNumberGenerator) -> void:
	var rows := PackedFloat32Array()
	# The fallen tower: big blocks in a line from its stump, smaller and
	# more scattered toward the far end, turned near the way it fell.
	var st: Array = TOWERS[FALLEN_ROW]
	var dir := deg_to_rad(FALLEN_DIR)
	var fd := Vector2(cos(dir),sin(dir))
	var side := Vector2(-fd.y,fd.x)
	var c0 := Vector2(st[0],st[1])+fd*float(st[2])*0.45
	for k in FALLEN_BLOCKS:
		var t := (float(k)+rng.randf_range(0.0,0.8))/FALLEN_BLOCKS
		var p := c0+fd*t*FALLEN_RUN+side*rng.randf_range(-1.0,1.0)*(4.0+t*26.0)
		var hh := lerpf(20.0,5.0,t)*rng.randf_range(0.55,1.1)
		var b := hh*rng.randf_range(0.7,1.0)
		var turn := dir+deg_to_rad(rng.randf_range(-40.0,40.0))
		rows.append_array([p.x,p.y,b*rng.randf_range(1.0,1.7),b,cos(turn),sin(turn),hh,rng.randf_range(-0.35,0.35)])
	# The scatter: thinning and shrinking with distance from each foot.
	for i in _cols.size():
		var s: Dictionary = _cols[i]
		if i == FALLEN_ROW: continue
		var hh0: float = s.h
		var n := int(hh0/BOULDER_EVERY)+2
		var placed := 0
		var tries := 0
		while placed < n and tries < n*12:
			tries += 1
			var a := rng.randf()*TAU
			var u := Vector2(cos(a),sin(a))
			var c: Vector2 = s.c
			var tab: PackedFloat32Array = s.tab
			var bi := int((a+PI)/TAU*BINS)%BINS
			var out := -log(maxf(rng.randf(),0.02))*22.0
			var p := c+u*(tab[bi]+out)
			var k := clampf(out/90.0,0.0,1.0)
			var bh := clampf(lerpf(BOULDER_H.y,BOULDER_H.x,k)*rng.randf_range(0.45,1.0),BOULDER_H.x,minf(BOULDER_H.y,hh0*0.12))
			var ba := bh*rng.randf_range(0.9,1.5)
			if in_lane(p,ba+4.0): continue
			var n0: Vector2 = _normals[rng.randi()%2]
			var turn := n0.angle()+deg_to_rad(rng.randf_range(-15.0,15.0))
			rows.append_array([p.x,p.y,ba,ba*rng.randf_range(0.55,0.9),cos(turn),sin(turn),bh,rng.randf_range(-0.2,0.2)])
			placed += 1
	# A few blocks at the foot of each cut bank, off the line's uphill side.
	for sk: Array in SKIM:
		var pts: Array = sk[0]
		var half: float = sk[1]
		for k in pts.size()-1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k+1]
			var n := (b-a).normalized().orthogonal()
			var steps := int(a.distance_to(b)/BANK_EVERY)
			for i in steps:
				var p := a.lerp(b,(float(i)+rng.randf())/steps)
				for sd: float in [-1.0,1.0]:
					var up := site_ground(p.x+n.x*sd*BANK_LOOK,p.y+n.y*sd*BANK_LOOK)-site_ground(p.x,p.y)
					if up < BANK_RISE or rng.randf() < 0.45: continue
					for m in rng.randi_range(1,3):
						var q := p+n*sd*(half+rng.randf_range(16.0,40.0))+(b-a).normalized()*rng.randf_range(-8.0,8.0)
						var bh := rng.randf_range(2.0,5.5)
						var ba := bh*rng.randf_range(1.0,1.6)
						if in_lane(q,ba+4.0): continue
						var turn := (_normals[rng.randi()%2] as Vector2).angle()+deg_to_rad(rng.randf_range(-20.0,20.0))
						rows.append_array([q.x,q.y,ba,ba*rng.randf_range(0.55,0.9),cos(turn),sin(turn),bh,rng.randf_range(-0.3,0.3)])
	_bould = rows

## One boulder's rise at (x, z): an angular block (an octagon in plan) with
## steep sides and a tilted, broken top.
static func _boulder(k: int, x: float, z: float) -> float:
	var o := k*BSTRIDE
	var dx := x-_bould[o]
	var dz := z-_bould[o+1]
	var cs := _bould[o+4]
	var sn := _bould[o+5]
	var u := (dx*cs+dz*sn)/_bould[o+2]
	var v := (-dx*sn+dz*cs)/_bould[o+3]
	var au := absf(u)
	var av := absf(v)
	var e := maxf(maxf(au,av),(au+av)*0.74)
	if e >= 1.0: return 0.0
	var t := _bould[o+7]
	return _bould[o+6]*minf((1.0-e)*BOULDER_EDGE,1.0)*(1.0+t*u-0.6*t*v)

## A table's value at angle bin f (0..BINS).
static func _at(t: PackedFloat32Array, f: float) -> float:
	var i := mini(int(f),BINS-1)
	return t[i]+(t[i+1]-t[i])*(f-float(i))

## One column's rise over the ground at (x, z), and which part of it is there:
## (height, part) with part 0 off it, 1 scree, 2 wall, 3 bench, 4 top.
static func _col(s: Dictionary, x: float, z: float) -> Vector2:
	var c: Vector2 = s.c
	var dx := x-c.x
	var dz := z-c.y
	var e: float = s.reach
	var d2 := dx*dx+dz*dz
	if d2 > e*e: return Vector2.ZERO
	var d := maxf(sqrt(d2),0.01)
	var tab: PackedFloat32Array = s.tab
	var f := (atan2(dz,dx)+PI)*(BINS/TAU)
	var r0 := _at(tab,f)
	var q := d/r0
	var scr: PackedFloat32Array = s.scr
	var sc := _at(scr,f)
	if q >= 1.0:
		var y := _scree(q,r0,sc)
		return Vector2(y,1.0 if y > 0.0 else 0.0)
	var tiers: PackedFloat32Array = s.tiers
	var nt: int = s.nt
	var y := 0.0
	var part := 2.0
	for k in nt:
		var o := k*6
		var sf := tiers[o+2]
		var st := tiers[o+3]
		var y0 := sc if k == 0 else tiers[o+4]
		var y1 := tiers[o+5]
		var qk := q
		var rk := r0
		var ux := dx
		var uz := dz
		if k > 0:
			ux = dx-tiers[o]
			uz = dz-tiers[o+1]
			var dk := maxf(sqrt(ux*ux+uz*uz),0.01)
			var fk := (atan2(uz,ux)+PI)*(BINS/TAU)
			rk = _at(s.up if k == nt-1 else tab,fk)
			qk = dk/rk
		if qk >= sf: continue
		if k == nt-1:
			# The top tier leans: taller on one side, never below half its height.
			var tl: Vector2 = s.tilt
			y1 = maxf(y1+tl.x*ux+tl.y*uz,y0+0.5*(y1-y0))
		var v: float
		var pk := 2.0
		if qk > st:
			v = y0+(y1-y0)*((sf-qk)/(sf-st) if k > 0 else pow((sf-qk)/(sf-st),FLARE))
		elif k < nt-1:
			v = y1
			pk = 3.0
		else:
			v = _summit(s,x,z,ux,uz,qk,st,rk,y1,tiers[o+4])
			pk = 4.0
		if v > y:
			y = v
			part = pk
	return Vector2(y,part)

## The top of a column's last tier: a rounded rim, the summit's crown (a cone
## for the spire), broken into joint blocks at different heights, the cleft
## of a split top.
static func _summit(s: Dictionary, x: float, z: float, ux: float, uz: float, qk: float, st: float, rk: float, y1: float, y0: float) -> float:
	var lip := LIP/rk
	var v: float
	if qk > st-lip:
		var k := (qk-(st-lip))/lip
		v = y1-1.5*k*k
	else:
		var k := qk/(st-lip)
		var crown: float = s.crown
		v = y1+crown*((1.0-k) if int(s.kind) == 1 else (1.0-k*k))
	var drop: float = s.drop
	if drop > 0.0: v -= drop*block(x,z,int(s.id))*(0.3 if float(s.split) > 0.0 else 1.0)
	var split: float = s.split
	if split > 0.0:
		var ax: Vector2 = s.ax
		var cleft := y1+float(s.crown)-split+SPLIT_STEEP*absf(ax.x*ux+ax.y*uz)
		v = minf(v,maxf(cleft,y1-split))
	return maxf(v,y0)

## The scree apron just outside the foot (q over 1).
static func _scree(q: float, r: float, scree: float) -> float:
	if scree <= 0.0: return 0.0
	var k := 1.0-(q-1.0)*r/(scree*SCREE_RUN)
	return scree*k*k if k > 0.0 else 0.0

## The low wall's rise over the ground at (x, z): a sagging crest broken into
## joint blocks.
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
	var top := minf(float(p[3]),float(q[3]))*WALL_SHARE*(1.0-WALL_SAG*sin(PI*t))*(1.0-0.14*block(x,z,97))
	if s <= half: return top
	var k := (s-half)/WALL_SIDE
	return top*(1.0-k*k*(3.0-2.0*k))

## A rib's rise at (x, z): a low ridge falling from the foot to its far end,
## its crest stepped where joints cross it.
static func rib_rise(rb: Array, x: float, z: float) -> float:
	var a := Vector2(rb[0],rb[1])
	var b := Vector2(rb[2],rb[3])
	var ab := b-a
	var p := Vector2(x,z)
	var t := clampf((p-a).dot(ab)/ab.length_squared(),0.0,1.0)
	var half := float(rb[5])*0.5*(1.0-0.45*t)
	var s := p.distance_to(a+ab*t)
	if s >= half: return 0.0
	# Broken where joints cross it: some blocks gone (gaps), the rest stepped.
	var bk := block(x,z,91)
	if bk > RIB_GAP: return 0.0
	var crest := float(rb[4])*pow(1.0-t,0.7)*(1.0-0.5*bk)
	var k := s/half
	return crest*minf((1.0-k)*3.0,1.0)

## --- The stamper's contract (scripts/endless/land_pieces.gd) ----------------

## The cluster's rise over the ground it stands on at local (x, z); 0 off it,
## its feet eased to 0.
static func rise(x: float, z: float) -> float:
	var t := _top(x,z)
	var g := grade(x,z)
	var r := t.y
	if r > 0.0 and t.x >= 0.0 and int(t.x) < _cols.size():
		# Its top level: measured from the graded ground at its middle.
		var lev: float = _cols[int(t.x)].lev
		r = maxf(r+smoothstep(0.0,LEVEL_H,r)*(lev-site_ground(x,z)-g),0.0)
	return g+r

## --- The site and the graded floors -------------------------------------------

## The map's bare ground at local (x, z) (towers_site.gd), over its origin's.
static func site_ground(x: float, z: float) -> float:
	return _site(_site_g,x,z)

## Metres to the map's river at local (x, z) (100 where farther).
static func site_water(x: float, z: float) -> float:
	return _site(_site_w,x,z)

static func _site(a: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x-Site.X0)/Site.STEP,0.0,Site.NX-1.001)
	var fz := clampf((z-Site.Z0)/Site.STEP,0.0,Site.NZ-1.001)
	var i := int(fx)
	var j := int(fz)
	var k := j*Site.NX+i
	var u := fx-i
	return lerpf(lerpf(a[k],a[k+1],u),lerpf(a[k+Site.NX],a[k+Site.NX+1],u),fz-j)

## The floors: each line's level along it, the ground averaged (the river's
## channel left out).
static func _make_floors() -> void:
	var rows: Array = [MAIN_FLOOR,SLOT_FLOOR]
	rows.append_array(SKIM)
	for row: Array in rows:
		var pts := PackedVector2Array(row[0])
		var half: float = row[1]
		var raw := PackedFloat32Array()
		var wet := PackedFloat32Array()
		for k in pts.size()-1:
			var a := pts[k]
			var b := pts[k+1]
			var n := maxi(1,int(a.distance_to(b)/FLOOR_STEP))
			for i in n:
				var p := a.lerp(b,float(i)/n)
				raw.append(site_ground(p.x,p.y))
				wet.append(smoothstep(WATER_KEEP.x,WATER_KEEP.y,site_water(p.x,p.y)))
		var e := pts[pts.size()-1]
		raw.append(site_ground(e.x,e.y))
		wet.append(smoothstep(WATER_KEEP.x,WATER_KEEP.y,site_water(e.x,e.y)))
		var lev := PackedFloat32Array()
		var span := int(FLOOR_SMOOTH/FLOOR_STEP)
		for i in raw.size():
			var sum := 0.0
			var ws := 0.0
			for j in range(maxi(i-span,0),mini(i+span+1,raw.size())):
				var w := wet[j]+0.001
				sum += raw[j]*w
				ws += w
			lev.append(sum/ws)
		var bb := Rect2(pts[0],Vector2.ZERO)
		for p in pts: bb = bb.expand(p)
		var cross: float = row[2] if row.size() > 2 else 0.0
		var blend: float = row[3] if row.size() > 3 else FLOOR_BLEND
		_floors.append({"line": pts, "half": half, "box": bb.grow(half+blend*(1.0+BLEND_WANDER)), "level": lev,
			"cross": cross, "blend": blend})

## The grade at local (x, z): the floors' level over the map's ground, blended
## to 0 off them (m; 0 off every floor and by the river). Read off the baked
## grid.
static func grade(x: float, z: float) -> float:
	if _gg.is_empty(): shapes()
	var fx := (x-_gbox.position.x)/GRADE_CELL
	var fz := (z-_gbox.position.y)/GRADE_CELL
	if fx < 0.0 or fz < 0.0 or fx >= _gnx-1 or fz >= _gnz-1: return 0.0
	var i := int(fx)
	var j := int(fz)
	var k := j*_gnx+i
	var u := fx-i
	return lerpf(lerpf(_gg[k],_gg[k+1],u),lerpf(_gg[k+_gnx],_gg[k+_gnx+1],u),fz-j)

## The grade worked out on the grid once.
static func _bake_grade() -> void:
	var bb := _floors[0].box as Rect2
	for f: Dictionary in _floors: bb = bb.merge(f.box)
	_gbox = bb
	_gnx = int(ceil(bb.size.x/GRADE_CELL))+2
	_gnz = int(ceil(bb.size.y/GRADE_CELL))+2
	var gg := PackedFloat32Array()
	gg.resize(_gnx*_gnz)
	for j in _gnz:
		for i in _gnx:
			gg[j*_gnx+i] = _grade_exact(bb.position.x+i*GRADE_CELL,bb.position.y+j*GRADE_CELL)
	_gg = gg

static func _grade_exact(x: float, z: float) -> float:
	var p := Vector2(x,z)
	var ws := 0.0
	var ts := 0.0
	for f: Dictionary in _floors:
		var bb: Rect2 = f.box
		if not bb.has_point(p): continue
		var pts: PackedVector2Array = f.line
		var best := INF
		var at := 0.0
		var run := 0.0
		var near := p
		for k in pts.size()-1:
			var a := pts[k]
			var ab := pts[k+1]-a
			var l := ab.length()
			var t := clampf((p-a).dot(ab)/(l*l),0.0,1.0)
			var d := p.distance_to(a+ab*t)
			if d < best:
				best = d
				at = run+t*l
				near = a+ab*t
			run += l
		var half: float = f.half
		# The blend runs wider and narrower along the line.
		var blend: float = f.blend*(1.0+BLEND_WANDER*sin(at*0.019+half)*sin(at*0.051+1.3))
		var w := (1.0-smoothstep(half,half+blend,best))*smoothstep(0.0,FLOOR_END,at)*smoothstep(0.0,FLOOR_END,run-at)
		if w <= 0.0: continue
		var lev: PackedFloat32Array = f.level
		var fi := clampf(at/FLOOR_STEP,0.0,lev.size()-1.001)
		var i := int(fi)
		var tgt := lerpf(lev[i],lev[i+1],fi-i)
		# Keep a share of the ground's own slope across the line.
		tgt += float(f.cross)*(site_ground(x,z)-site_ground(near.x,near.y))
		# Low swells on the blend, none on the flown middle.
		tgt += FLOOR_SWELL*4.0*w*(1.0-w)*sin(x*0.047+2.0*sin(z*0.031))*sin(z*0.053+1.7*sin(x*0.029))
		ts += w*tgt
		ws += w
	if ws <= 0.0: return 0.0
	var keep := smoothstep(WATER_KEEP.x,WATER_KEEP.y,site_water(x,z))
	if keep <= 0.0: return 0.0
	return minf(ws,1.0)*keep*(ts/ws-site_ground(x,z))

## The highest thing at (x, z): (item, height, part); item -1 off every one,
## -2 the low wall or a rib, a column's index, or a boulder (columns' count
## and up). Part as _col, 5 for a boulder, wall or rib.
## A shelf's bench is item -3, part 3 (its edge's drop part 2, 1 where low).
static func _top(x: float, z: float) -> Vector3:
	var best := _top_rock(x,z)
	var bench := -1.0
	var drop := Vector2(-1.0,0.0)
	var cap := INF
	for k in _ter.size():
		var v := _terrace(k,x,z)
		cap = minf(cap,v.z)
		if v.x < 0.0: continue
		if v.y == 3.0: bench = maxf(bench,v.x)
		elif v.x > drop.x: drop = Vector2(v.x,v.y)
	# The bench cuts back whatever rock stood there, and the wall over it
	# stands back in columns and ledges.
	if best.y > cap: best.y = cap
	if bench >= 0.0: best = Vector3(-3.0,bench,3.0)
	elif drop.x > best.y: best = Vector3(-3.0,drop.x,drop.y)
	if best.y > 0.0: best.y = minf(best.y,cut_cap(x,z))
	return best

## A wall cut fresh through the rock (a split's, a shelf's) breaks like the
## towers' own faces: how high rock may stand u m in from the wall's foot
## line, `along` m along it. Columns WALL_COL m wide (wandering), parted by
## flat-backed slots WALL_SLOT m wide and WALL_GROOVE m deep (square, so a
## rim breaks in blocks; a V groove's point drew as a thin tooth in the rim),
## each column standing back its own way by up to WALL_STAND m (most far
## back, a few forward); sheer
## WALL_SHEER m per m for WALL_LEDGE m, then a ledge WALL_SHELF m deep.
const WALL_COL := 7.0
const WALL_GROOVE := 3.2
const WALL_SLOT := 3.0
## The slot's sides: m along over which it reaches its depth.
const WALL_SLOT_EDGE := 0.6
const WALL_STAND := 4.0
const WALL_SHEER := 9.0
const WALL_LEDGE := 18.0
const WALL_SHELF := 3.5
## The least it climbs per metre in, on average (for a quick reject).
const WALL_MEAN := WALL_LEDGE/(WALL_LEDGE/WALL_SHEER+WALL_SHELF+WALL_GROOVE+WALL_STAND)

static func _wall_cap(u: float, along: float, sd: float) -> float:
	var f := along/WALL_COL+0.35*sin(along*0.09+sd)
	var col := floorf(f+0.5)
	# Metres along to the nearest slot (column edge); the slot is centred there.
	var off := absf(f-col)*WALL_COL
	var slot := WALL_GROOVE*clampf((WALL_SLOT*0.5+WALL_SLOT_EDGE-off)/WALL_SLOT_EDGE,0.0,1.0)
	var c := floorf(f)
	# Most columns stand well back; the few that stand forward read as large
	# blocks.
	var hb := 1.0-_hash(int(c),int(sd*13.0),17)
	u -= slot+WALL_STAND*(1.0-hb*hb)
	if u <= 0.0: return 0.0
	var per := WALL_LEDGE/WALL_SHEER+WALL_SHELF
	var k := floorf(u/per)
	return k*WALL_LEDGE+minf((u-k*per)*WALL_SHEER,WALL_LEDGE)

static func _make_terraces() -> void:
	_ter.clear()
	for row: Array in TERRACES:
		var pts: Array = row[0]
		var cum := PackedFloat32Array([0.0])
		var box := Rect2(pts[0],Vector2.ZERO)
		for k in range(1,pts.size()):
			cum.append(cum[k-1]+(pts[k] as Vector2).distance_to(pts[k-1]))
			box = box.expand(pts[k])
		var grow: float = maxf(float(row[2]),float(row[3]))+TER_JAG+(row[1] as Array).max()/WALL_MEAN+WALL_GROOVE+WALL_STAND+2.0
		_ter.append({"pts": pts, "hs": row[1], "cum": cum, "len": cum[cum.size()-1], "box": box.grow(grow),
			"inner": float(row[2]), "outer": float(row[3]), "side": float(row[4]),
			"shave": float(row[5]) if row.size() > 5 else 0.0})

## A shelf's bench height (m over the meadow) at s m along it, eased.
static func _ter_h(tr: Dictionary, s: float) -> float:
	return (_ter_lin(tr,s-TER_EASE)+_ter_lin(tr,s)+_ter_lin(tr,s+TER_EASE))/3.0

static func _ter_lin(tr: Dictionary, s: float) -> float:
	var cum: PackedFloat32Array = tr.cum
	var hs: Array = tr.hs
	if s <= 0.0: return float(hs[0])
	if s >= cum[cum.size()-1]: return float(hs[hs.size()-1])
	var k := cum.bsearch(s)-1
	return lerpf(float(hs[k]),float(hs[k+1]),(s-cum[k])/(cum[k+1]-cum[k]))

## 0..1, the same over a joint block (every block its own draw).
static func _jcell(x: float, z: float, id: int) -> float:
	var n0: Vector2 = _normals[0]
	var n1: Vector2 = _normals[1]
	var p0: PackedFloat32Array = _planes[0]
	var p1: PackedFloat32Array = _planes[1]
	return _hash(p0.bsearch(x*n0.x+z*n0.y),p1.bsearch(x*n1.x+z*n1.y),id)

## Shelf k at (x, z): (height, part, cap): part 3 on the bench, 2 down its
## edge, 1 where that is low; height -1 off it; cap, how high the tower may
## stand there (the wall over the bench; INF elsewhere).
static func _terrace(k: int, x: float, z: float) -> Vector3:
	var tr: Dictionary = _ter[k]
	var p := Vector2(x,z)
	if not (tr.box as Rect2).has_point(p): return Vector3(-1.0,0.0,INF)
	var pts: Array = tr.pts
	var cum: PackedFloat32Array = tr.cum
	var best := INF
	var s := 0.0
	var side := 0.0
	var ds := PackedFloat32Array()
	var ss := PackedFloat32Array()
	var n := pts.size()-1
	for i in n:
		var a: Vector2 = pts[i]
		var ab: Vector2 = (pts[i+1] as Vector2)-a
		var l2 := ab.length_squared()
		var t := (p-a).dot(ab)/l2
		# Past the line's ends it runs on straight; between, the bends' ends.
		var tc := clampf(t,0.0 if i > 0 else -INF,1.0 if i < n-1 else INF)
		var d := p.distance_to(a+ab*clampf(t,0.0,1.0))
		ds.append(d)
		ss.append(cum[i]+tc*sqrt(l2))
		if d < best:
			best = d
			side = signf(ab.x*(p.y-a.y)-ab.y*(p.x-a.x))
	# How far along: the near segments' blended, so the bench has no seam where
	# the nearest segment changes on a bend's inside.
	var wsum := 0.0
	for i in n:
		var w := exp((best-ds[i])/3.0)
		if w < 0.01: continue
		s += w*ss[i]
		wsum += w
	s /= wsum
	var h := _ter_h(tr,clampf(s,0.0,float(tr.len)))
	var inner := side == float(tr.side) and s > 0.0 and s < float(tr.len)
	var hw: float = (float(tr.inner) if inner else float(tr.outer))+(_jcell(x,z,40+k)-0.5)*TER_JAG
	if best <= hw: return Vector3(h,3.0,INF)
	var u := best-hw
	# Toward the rock: the wall over the bench; away: the bench's own face.
	var cap := h+_wall_cap(u,s,7.0+k) if inner else INF
	var v := h-_wall_cap(u,s,3.0+k)
	# The open side of a bench carved into a face: no rock stands over its face.
	if not inner and u < float(tr.shave): cap = maxf(v,0.0)
	if v >= h: return Vector3(h,3.0,cap)
	if v <= 0.0: return Vector3(-1.0,0.0,cap)
	return Vector3(v,1.0 if v < TALUS_H else 2.0,cap)

static func _top_rock(x: float, z: float) -> Vector3:
	var cols := shapes()
	if not _box.has_point(Vector2(x,z)): return Vector3(-1.0,0.0,0.0)
	var best := Vector3(-1.0,0.0,0.0)
	var w := wall_rise(x,z)
	if w > 0.0: best = Vector3(-2.0,w,5.0)
	for rb: Array in RIBS:
		var v := rib_rise(rb,x,z)
		if v > best.y: best = Vector3(-2.0,v,5.0)
	var i := int((x-_box.position.x)/CELL)
	var j := int((z-_box.position.y)/CELL)
	if i < 0 or j < 0 or i >= _gw or j >= _gh: return best
	var nc := cols.size()
	var cell: PackedInt32Array = _grid[j*_gw+i]
	for id in cell:
		if id < nc:
			var v := _col(cols[id],x,z)
			if v.x > best.y: best = Vector3(id,v.x,v.y)
		else:
			var v := _boulder(id-nc,x,z)
			if v > best.y: best = Vector3(id,v,5.0)
	return best

## How high rock may stand at (x, z) under the splits (INF away from them):
## 0 on a gap's floor, climbing its walls in columns and ledges.
static func cut_cap(x: float, z: float) -> float:
	var cap := INF
	var p := Vector2(x,z)
	for ct: Array in CUTS:
		var a := Vector2(ct[0],ct[1])
		var b := Vector2(ct[2],ct[3])
		var ab := b-a
		var ln := ab.length()
		var t := clampf((p-a).dot(ab)/(ln*ln),0.0,1.0)
		var d := p.distance_to(a+ab*t)
		var half := float(ct[4])
		if d > half*(1.0+CUT_WANDER)+cap/WALL_MEAN+WALL_GROOVE+WALL_STAND: continue
		# Each wall wanders on its own, so the gap is never a straight slot.
		var ph := float(ct[5])
		var side := signf(ab.x*(p.y-a.y)-ab.y*(p.x-a.x))
		var al := t*ln
		var hw := half*(1.0+CUT_WANDER*(0.6*sin(al*0.07+ph+side*1.9)+0.4*sin(al*0.19+ph*2.3+side)))
		cap = minf(cap,_wall_cap(d-hw,al,ph*7.0+side*3.0+20.0))
	return cap

## Where a map's own forest keeps off (tree_plan.gd): the main lane, run on
## past both ends so its ways in stay open, and the slot; [from, to, half
## width (m)] each, local.
static func tree_keepouts() -> Array:
	var out: Array = []
	var pts: Array = MAIN_LANE
	var first: Vector2 = pts[0]
	var last: Vector2 = pts[pts.size()-1]
	var run_in := first+(first-(pts[1] as Vector2)).normalized()*TREE_RUN_IN
	var run_out := last+(last-(pts[pts.size()-2] as Vector2)).normalized()*TREE_RUN_IN
	var line: Array = [run_in]+pts+[run_out]
	for k in line.size()-1:
		out.append([line[k],line[k+1],LANE_KEEP])
	out.append([Vector2(SLOT_X,SLOT_Z.y+TREE_RUN_IN),Vector2(SLOT_X,SLOT_Z.x),SLOT_KEEP])
	for way: Array in WAYS:
		for k in way.size()-1:
			out.append([way[k],way[k+1],WAYS_KEEP])
	# The skim lines, run on past their ends.
	for sk: Array in SKIM:
		var sp: Array = sk[0]
		var a: Vector2 = sp[0]
		var b: Vector2 = sp[sp.size()-1]
		var l: Array = [a+(a-(sp[1] as Vector2)).normalized()*TREE_RUN_IN*0.5]+sp+[b+(b-(sp[sp.size()-2] as Vector2)).normalized()*TREE_RUN_IN*0.5]
		for k in l.size()-1:
			out.append([l[k],l[k+1],float(sk[1])+6.0])
	# The shelves' lines, run on past both ends (benches and the way off).
	for row: Array in TERRACES:
		var sp: Array = row[0]
		var a: Vector2 = sp[0]
		var b: Vector2 = sp[sp.size()-1]
		var l: Array = [a+(a-(sp[1] as Vector2)).normalized()*60.0]+sp+[b+(b-(sp[sp.size()-2] as Vector2)).normalized()*120.0]
		for k in l.size()-1:
			out.append([l[k],l[k+1],float(row[3])+10.0])
	# The splits' floors, run on a little past both ends.
	for ct: Array in CUTS:
		var a := Vector2(ct[0],ct[1])
		var b := Vector2(ct[2],ct[3])
		var u := (b-a).normalized()*30.0
		out.append([a-u,b+u,float(ct[4])+4.0])
	return out

## The local box `rise` is 0 outside of.
static func reach() -> Rect2:
	shapes()
	return _box

## --- The study's land --------------------------------------------------------

## The meadow: the map's own ground under the row (towers_site.gd), two low
## outcrops, the rim's low hills far out.
static func floor_height(x: float, z: float) -> float:
	var h := site_ground(x,z)
	var r := Vector2(x,z).length()
	if r > MEADOW_R:
		h += RIM_RISE*smoothstep(MEADOW_R,MEADOW_R+RIM_RUN,r)*(0.8+0.2*sin(atan2(z,x)*5.0))
	for oc: Array in OUTCROPS:
		h += outcrop(oc,x,z)
	return h

## A low outcrop's rise: a jointed knob, its sides stepped in ledges.
static func outcrop(oc: Array, x: float, z: float) -> float:
	var dx := x-float(oc[0])
	var dz := z-float(oc[1])
	var a := float(oc[2])
	if dx*dx+dz*dz > a*a: return 0.0
	var t := deg_to_rad(float(oc[5]))
	var u := (dx*cos(t)+dz*sin(t))/a
	var v := (-dx*sin(t)+dz*cos(t))/float(oc[3])
	var e := 0.5*(u*u+v*v)+0.5*maxf(u*u,v*v)
	if e >= 1.0: return 0.0
	var y := float(oc[4])*sqrt(1.0-e)*(1.0+0.3*u)
	return y-fmod(y,3.0)*0.3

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

## Whether the highest thing at (x, z) holds soil: a grassy top, a ledge, the
## low wall (false off every tower and on bare rock).
static func grassy(x: float, z: float) -> bool:
	var t := _top(x,z)
	if t.y < 0.5: return false
	if t.x == -3.0: return t.z == 3.0
	if t.x == -2.0: return wall_rise(x,z) >= t.y
	if t.x < 0.0 or int(t.x) >= _cols.size(): return false
	if t.z == 3.0: return true
	return t.z == 4.0 and int(_cols[int(t.x)].grass) == 1

## A top's or ledge's rim is where the land RIM_LOOK m further out lies
## RIM_DROP m or more below it.
const RIM_LOOK := 3.0
const RIM_DROP := 6.0

## The surface's look at (x, z), for the study's colours: x a second granite
## tone (0..1, by column and joint block), y a dark water streak (0..1,
## strongest under the rim and ledges), z fresh pale rock where a slab broke
## away (0..1).
static func surface(x: float, z: float) -> Vector3:
	var t := _top(x,z)
	if t.x < 0.0 or int(t.x) >= _cols.size(): return Vector3(0.5*block(x,z,7),0.0,0.0)
	var s: Dictionary = _cols[int(t.x)]
	var c: Vector2 = s.c
	var f := (atan2(z-c.y,x-c.x)+PI)*(BINS/TAU)
	var tone := clampf(float(s.tone)*0.7+0.3*block(x,z,5),0.0,1.0)
	if t.z < 2.0: return Vector3(tone,0.0,0.0)
	if t.z > 2.0:
		# On a top or a ledge only at its rim, where the wall below takes the
		# colour down from it (the walls are near sheer on the grid).
		var d := maxf(Vector2(x-c.x,z-c.y).length(),0.01)
		var out := Vector2(x-c.x,z-c.y)/d*RIM_LOOK
		if rise(x+out.x,z+out.y) > t.y-RIM_DROP: return Vector3(tone,0.0,0.0)
	var h: float = s.h
	var k := clampf(t.y/h,0.0,1.0)
	var streak := _at(s.streak,f)*(0.35+0.65*k)*smoothstep(0.02,0.2,k)
	var tiers: PackedFloat32Array = s.tiers
	var nt: int = s.nt
	var fresh := 0.0
	if nt > 1 and t.y > tiers[(nt-1)*6+4]:
		var o := (nt-1)*6
		fresh = _at(s.fresh,(atan2(z-c.y-tiers[o+1],x-c.x-tiers[o])+PI)*(BINS/TAU))
	return Vector3(tone,streak,fresh)

## 0..1: how much of the surface at (x, z) is the towers' pale granite (their
## walls, bare tops, boulders, ribs and the low wall; not grassy tops or
## ledges, not the meadow).
static func tint(x: float, z: float) -> float:
	var r := rise(x,z)
	if r < 0.5: return 0.0
	if r > TALUS_H+1.0 and not grassy(x,z): return 1.0
	return smoothstep(ROCK_UP+0.08,ROCK_UP-0.08,normal(x,z).y)*smoothstep(0.5,TALUS_H,r)

## 0..1: where grass runs up into the scree in tongues (1 grass wins).
static func tongue(x: float, z: float) -> float:
	return clampf(0.5+0.5*sin(x*0.11+2.0*sin(z*0.043))*sin(z*0.097+1.7*sin(x*0.051)),0.0,1.0)

## The tallest tower's row.
static func tallest() -> int:
	var best := 0
	for i in TOWERS.size():
		if float(TOWERS[i][3]) > float(TOWERS[best][3]): best = i
	return best

## How far (x, z) is from the main lane's middle line.
static func off_lane(p: Vector2) -> float:
	return _off(MAIN_LANE,p)

## How far (x, z) is from a polyline.
static func _off(pts: Array, p: Vector2) -> float:
	var best := INF
	for k in pts.size()-1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k+1]
		var ab := b-a
		var t := clampf((p-a).dot(ab)/ab.length_squared(),0.0,1.0)
		best = minf(best,p.distance_to(a+ab*t))
	return best

## The trees: [{at: Vector3 (base on the ground), tall: m, where: "meadow",
## "top", "ledge", "foot" or "wall"}], the same every call. None on rock or
## in the cluster's lanes.
static func trees() -> Array:
	var cols := shapes()
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array = []
	# A few on every grassy top, well in from its rim.
	for i in TOWERS.size():
		var row: Array = TOWERS[i]
		if int(row[15]) != 1: continue
		var s: Dictionary = cols[i]
		var tiers: PackedFloat32Array = s.tiers
		var o := (int(s.nt)-1)*6
		var top_r: float = float(s.r)*tiers[o+3]
		var placed := 0
		var tries := 0
		while placed < TREES_PER_TOP and tries < 80:
			tries += 1
			var a := rng.randf()*TAU
			var p := Vector2(row[0],row[1])+Vector2(tiers[o],tiers[o+1])+Vector2(cos(a)*float(row[7]),sin(a))*sqrt(rng.randf())*top_r*0.8
			if not grassy(p.x,p.y) or is_rock(p.x,p.y) or _top(p.x,p.y).x != float(i): continue
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*rng.randf_range(0.5,0.85), "where": "top"})
			placed += 1
	# On the ledges, where soil gathers: a few small ones.
	for i in cols.size():
		var s: Dictionary = cols[i]
		if int(s.nt) < 2: continue
		var c: Vector2 = s.c
		var tab: PackedFloat32Array = s.tab
		var placed := 0
		for tries in 60:
			if placed >= 3: break
			var a := rng.randf()*TAU
			var bi := int((a+PI)/TAU*BINS)%BINS
			var p := c+Vector2(cos(a),sin(a))*tab[bi]*rng.randf_range(0.35,0.95)
			var t := _top(p.x,p.y)
			if t.z != 3.0 or normal(p.x,p.y).y < 0.9: continue
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*0.5, "where": "ledge"})
			placed += 1
	# Along the low wall's crest (the saddle).
	var wa: Array = TOWERS[WALL_FROM]
	var wb: Array = TOWERS[WALL_TO]
	for k in 7:
		var t := rng.randf_range(0.25,0.75)
		var p := Vector2(wa[0],wa[1]).lerp(Vector2(wb[0],wb[1]),t)
		if not grassy(p.x,p.y) or normal(p.x,p.y).y < 0.85: continue
		out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*0.6, "where": "wall"})
	# Groves at the feet, below the gullies where soil and water gather.
	for g in FOOT_GROVES:
		var i := rng.randi()%TOWERS.size()
		if i == FALLEN_ROW and g%2 == 0: continue
		var s: Dictionary = cols[i]
		var c: Vector2 = s.c
		var tab: PackedFloat32Array = s.tab
		var scr: PackedFloat32Array = s.scr
		# The tallest scree bin of a few tried: under a crack.
		var best := 0
		for tries in 8:
			var b := rng.randi()%BINS
			if scr[b] > scr[best]: best = b
		var a := -PI+TAU*float(best)/BINS
		var u := Vector2(cos(a),sin(a))
		var g0 := c+u*(tab[best]+scr[best]*SCREE_RUN+rng.randf_range(4.0,16.0))
		var n := rng.randi_range(4,9)
		for k in n:
			var p := g0+Vector2(rng.randf_range(-1.0,1.0),rng.randf_range(-1.0,1.0))*rng.randf_range(4.0,22.0)
			if in_lane(p,8.0) or rise(p.x,p.y) > 0.3: continue
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*rng.randf_range(0.6,1.0), "where": "foot"})
	# The meadow: groves of mixed sizes and a few stringers, open between.
	var groves: Array = []
	for k in GROVES:
		var a := rng.randf()*TAU
		groves.append([Vector2(cos(a),sin(a))*rng.randf_range(520.0,MEADOW_R+200.0),rng.randf_range(30.0,90.0),rng.randf()*TAU,rng.randf() < 0.3])
	var placed := 0
	var tries := 0
	var keep_clear := reach().grow(60.0)
	while placed < TREES_MEADOW and tries < TREES_MEADOW*40:
		tries += 1
		var gr: Array = groves[rng.randi()%groves.size()]
		var c: Vector2 = gr[0]
		var rr: float = gr[1]
		var p: Vector2
		if bool(gr[3]):
			# A stringer: a long thin line, as along a swale.
			var ang: float = gr[2]
			p = c+Vector2(cos(ang),sin(ang))*rng.randf_range(-2.5,2.5)*rr+Vector2(-sin(ang),cos(ang))*rng.randf_range(-12.0,12.0)
		else:
			var a := rng.randf()*TAU
			p = c+Vector2(cos(a),sin(a))*sqrt(rng.randf())*rr
		if keep_clear.has_point(p): continue
		# The start's approach up the main lane kept open.
		if off_lane(p) < 120.0: continue
		if outcrop_at(p) > 1.0: continue
		out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": rng.randf_range(TREE_TALL.x,TREE_TALL.y)*rng.randf_range(0.6,1.0), "where": "meadow"})
		placed += 1
	return out

## The outcrops' height at p (0 off them).
static func outcrop_at(p: Vector2) -> float:
	var h := 0.0
	for oc: Array in OUTCROPS: h = maxf(h,outcrop(oc,p.x,p.y))
	return h

## In a map (land_pieces.gd): the towers' stone colour (sRGB, a grey-white
## granite), its shade (each column's own tone, dark water streaks, paler
## fresh scars), and its ground: Color(stone, scree, soil).
const STONE := Color(0.73,0.72,0.69)
## A bare top's joint blocks with soil on them (share), and how flat a bench,
## top or crest must be (the normal's y) for grass.
const TOP_SOIL := 0.35
const SOIL_FLAT := Vector2(0.74,0.9)

static func shade(x: float, z: float) -> float:
	var s := surface(x,z)
	return lerpf(0.8,1.1,s.x)*(1.0-0.32*s.y)*(1.0+0.12*s.z)

## Bare stone on walls, boulders, ribs and the low wall's sides; grass on
## benches, grassy tops, some of a bare top's blocks and flat crests; scree on
## the aprons and round the boulders' feet, broken by grass tongues as it
## thins into the meadow; the graded floors and the meadow the map's own.
static func ground(x: float, z: float) -> Color:
	var t := _top(x,z)
	if t.x == -1.0 or t.y < 0.3: return Color(0.0,0.0,0.0)
	var part := int(t.z)
	if part == 1:
		# The apron: scree, thinning to grass tongues at its outer edge.
		var sc := smoothstep(0.2,1.5,t.y)
		var so := smoothstep(0.5,0.8,tongue(x,z))*(1.0-smoothstep(0.6,3.5,t.y))
		# A low face cut steep (a shelf's or ramp's edge, an apron the splits
		# cut) is stone: scree on a wall draws as a pale cobbled block.
		var lie := smoothstep(0.6,0.72,normal(x,z).y)
		return Color(1.0-lie,sc*(1.0-so)*lie,so*lie)
	var flat := smoothstep(SOIL_FLAT.x,SOIL_FLAT.y,normal(x,z).y)
	if t.x == -3.0:
		# A shelf: grass on its bench and ramp, stone down its edge.
		var so := flat if part == 3 else 0.0
		return Color(1.0-so,0.0,so)
	if t.x == -2.0 or t.x >= _cols.size():
		# A block, a rib or the low wall: stone, scree round its foot, grass
		# on the low wall's flat crest.
		if t.y < 1.5: return Color(0.3,0.7,0.0)
		var so := flat if (t.x == -2.0 and wall_rise(x,z) >= t.y) else 0.0
		return Color(1.0-so,0.0,so)
	var so := 0.0
	if part == 3: so = flat
	elif part == 4:
		var grass := int(_cols[int(t.x)].grass) == 1
		so = flat if grass or block(x,z,13) < TOP_SOIL else 0.0
	return Color(1.0-so,0.0,so)
