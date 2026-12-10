extends RefCounted
## A greybox piece of land: a granite dome standing alone in a meadow. A
## rounded mass, longer (north-south, along z) than wide, its high point
## off-centre toward the east, where one side is sheared off into a single
## near-vertical face (its line following the rock's joints in plan) with
## talus at its foot. The other sides are slabs that steepen toward the
## ground, a subsidiary bulge on the south-west so the outline is not one
## curve, and loose exfoliation shells lying on them. A gently rounded bald
## top to land on. A smaller shoulder dome to the west, a grass valley
## between them crossed by a low saddle.
##
## A low line runs round it (SKIM_LINE): along the south foot, up the valley
## behind over the saddle, down the north side and back along the face's foot
## just out from the talus; trees keep off it (`tree_keepouts`).
##
## Its weathering is a few named features, each with a cause, not noise:
## - shells: curved slabs 5 to 15 m thick, each running part of the way
##   round, with broken edges, two of them with an arch-shaped scar where a
##   piece of shell fell away (fresh rock in it);
## - the gully: a long diagonal cut down the south-west slab, along the
##   joint set the face follows, soil and trees in its floor, a talus cone
##   at its mouth;
## - the face: its line breaks at uneven corners (the joints); a diagonal
##   ledge system (three ledges rising northward, parallel) and one large
##   arch where the upper wall broke away over a remnant flake; water
##   streaks under the lip and the ledges;
## - the foot: talus cones under the broken parts of the face, fallen
##   boulders thinning with distance, grass running up into the scree;
## - the top: rounded bare rock with a few boulders and a soil pocket.
##
## Pure functions of local (x, z) and the constants below: `height`, `rise`,
## `reach`, `is_rock`, `tint`, `paint` and `trees` read no scene state (the
## boulders are worked out once from the table's seed into a static cache),
## so a later round can stamp the piece into a map. studies/piece_dome.gd
## builds and flies it. Every size is a first guess, to retune here.

## The main dome: its high point (x, z), its height over the ground, and how
## far its slabs run out from the high point toward the west (back), east
## (front: where they would run were the face not there), north (-z) and
## south (+z). The profile is 1 - r^POW (2 a paraboloid). TOE: the fillet
## where the slabs meet the meadow (m).
const TOP := Vector2(150.0,-110.0)
const DOME_H := 320.0
const BACK_RUN := 430.0
const FRONT_RUN := 380.0
const NORTH_RUN := 300.0
const SOUTH_RUN := 510.0
## The profile toward each side: higher, a fuller shoulder and a steeper
## foot (the north end bluff, the south a long whaleback ramp).
const POW_BACK := 2.4
const POW_FRONT := 2.6
const POW_NORTH := 3.0
const POW_SOUTH := 1.9
## The top: flat out to this radius (m) from the high point, then rounding
## off along the profile.
const TOP_FLAT := 18.0
const TOE := 10.0
## The slabs' run wanders round the dome at two scales (share of the run).
const SLAB_WOBBLE := 0.03
const SLAB_WOBBLE_FINE := 0.008
## A mean run (m), to turn metres on the slabs into shares of the run.
const RUN_MEAN := 470.0
## The subsidiary bulge on the south-west flank: its middle, height, run
## (stretched along BULGE_LONG), profile.
const BULGE := Vector2(-95.0,75.0)
const BULGE_H := 205.0
const BULGE_RUN := 200.0
const BULGE_LONG := Vector2(0.55,0.83)
const BULGE_STRETCH := 1.35
const BULGE_POW := 2.3
## The exfoliation shells, a row each: [share of the run out from the high
## point to its lower edge, thickness (m), the bearing of its middle round
## the high point (rad, atan2(dz, dx): pi west, pi/2 south), its half-arc
## (rad), the scar's bearing (0: none), the scar's half-arc (rad), how far
## the scar bites up the slab (share of the run)].
const SHELLS := [
	[0.40,7.0,2.95,0.85,0.0,0.0,0.0],
	[0.585,13.0,-2.55,1.0,-2.3,0.2,0.11],
	[0.79,10.0,2.25,0.72,2.05,0.17,0.09],
	[0.905,5.5,-1.95,0.5,0.0,0.0,0.0],
]
## A shell's broken lower edge: the drop (m across), and how far the edge
## wanders at three scales (share of the run).
const SHELL_EDGE := 3.0
const SHELL_WANDER := Vector3(0.022,0.009,0.004)
## How far up the slab (share of the run) a shell thins out into it.
const SHELL_LAP := 0.2
## The gully: from GULLY_A to GULLY_B (m), its half-width (m) and depth (m)
## at its middle, the wander of its line (m).
const GULLY_A := Vector2(70.0,0.0)
const GULLY_B := Vector2(-175.0,395.0)
const GULLY_W := 26.0
const GULLY_D := 16.0
const GULLY_WANDER := 22.0
## The face: its line's x east of the high point at its ends, bowed in
## (toward the dome) FACE_BOW m at its middle over FACE_HALF m north and
## south of it, broken at the joints in FACE_KNOTS ([z, m east]; uneven, so
## no run of it is straight for long). It falls sheer, FACE_RUN m out per m
## of height (0.075: about 86 degrees), its lip rounded over LIP_W m.
const FACE_OFF := 90.0
const FACE_BOW := 22.0
const FACE_HALF := 380.0
const FACE_KNOTS := [[-560.0,0.0],[-430.0,7.0],[-352.0,-2.0],[-300.0,5.0],[-188.0,-7.0],[-131.0,-1.5],
	[-12.0,-9.0],[48.0,3.5],[96.0,-1.0],[212.0,6.0],[262.0,1.0],[420.0,4.0]]
const FACE_RUN := 0.075
const LIP_W := 4.0
## The ledges across the face, a row each: [z north end, z south end, depth
## under the lip as a share of the face's height at the north end, at the
## south end, width (m)]. Parallel, rising to the north (the joint set).
const LEDGES := [
	[-370.0,-115.0,0.27,0.47,9.0],
	[-215.0,55.0,0.5,0.71,11.0],
	[10.0,225.0,0.29,0.5,7.0],
]
## The share of the ledges' width the face's line stands back, so the foot
## stays about where an unbroken face would put it.
const LEDGE_BACK := 0.6
## How much a ledge's bench falls outward (m down per m out).
const BENCH_FALL := 0.18
## The arch: where the upper wall broke away over a remnant flake. Its
## middle z, half-width (m), the crown's depth under the lip (share of the
## face's height) and how far the upper wall stands back (m).
const ARCH_Z := -45.0
const ARCH_HALF := 78.0
const ARCH_CROWN := 0.33
const ARCH_BACK := 17.0
## The talus at the face's foot: its height there as a share of the face's
## top, and how far out it runs (m, where the face is tallest); then the
## cones under the broken parts, a row each: [z, half-width (m), added
## share]. Short and steep, so the water (or the shore's flat) comes in close
## under the face and the low line along it runs clear of the scree.
const TALUS_SHARE := 0.1
const TALUS_RUN := 62.0
const CONES := [[-318.0,38.0,0.3],[-122.0,55.0,0.3],[-40.0,48.0,0.25],[66.0,30.0,0.2],[214.0,42.0,0.3]]
## The talus cone at the gully's mouth: where along it (share), its height
## (m) and run (m).
const MOUTH_AT := 0.93
const MOUTH_H := 13.0
const MOUTH_RUN := 70.0
## The shoulder dome: its middle, height and run (round), its profile. Far
## enough west that a grass valley about 100 m wide runs between its foot and
## the main dome's.
const SHOULDER := Vector2(-560.0,70.0)
const SHOULDER_H := 108.0
const SHOULDER_RUN := 175.0
const SHOULDER_POW := 2.2
## Its run squashed (x, z: >1 shorter that way), and its one shell: [share
## of its run to the lower edge, thickness (m), bearing (rad)].
const SHOULDER_SQUASH := Vector2(1.18,0.86)
const SHOULDER_SHELL := Vector3(0.72,6.0,2.6)
## The saddle between them: its height (m), half-width (m), and the share of
## the line between the two highs it runs along (from the shoulder's end).
## Low: a grass hump on the floor of the valley the low line runs up.
const SADDLE_H := 12.0
const SADDLE_W := 95.0
const SADDLE_SPAN := Vector2(0.15,0.75)
## Where the parts meet, the seam is rounded over this many m.
const BLEND := 18.0
## Bare granite from this height (m) up the domes (grass below it, eased in
## over GRANITE_EASE m), and on the saddle from SADDLE_ROCK m over it.
const GRANITE_FROM := 14.0
const GRANITE_EASE := 10.0
## Bare scree on the talus from this height (m) up; grass below, running up
## into it in tongues TONGUE m tall.
const TALUS_ROCK := 9.0
const TONGUE := 9.0
## The fallen boulders: how many round the foot, how far out they lie
## (thinning, m), their heights (m); a few small ones on the top.
const BOULDERS := 65
const BOULDER_OUT := 45.0
const BOULDER_TALL := Vector2(3.0,15.0)
const TOP_BOULDERS := 6
const BOULDER_SEED := 7
## No boulders where the talus stands lower than this (m): its outer apron and
## the shore under the face are kept clear for the low line.
const TALUS_LOW := 10.0
## The top's soil pocket (its middle and radius, m), where a few trees grow.
const POCKET := Vector2(88.0,-162.0)
const POCKET_R := 26.0
## The meadow: its roll (m) at two scales, its rise toward the piece (m,
## fading out by MEADOW_NEAR m from its middle), and its rim: from MEADOW_R
## m out it rises RIM_RISE m over RIM_RUN m (a shallow bowl that hides the
## land's edge).
const MEADOW_ROLL := Vector2(3.5,1.2)
const MEADOW_LIFT := 7.0
const MEADOW_MID := Vector2(-80.0,0.0)
const MEADOW_NEAR := 1000.0
const MEADOW_R := 1500.0
const RIM_RUN := 500.0
const RIM_RISE := 70.0
## The low rock outcrops out in the meadow, a row each: [x, z, height (m),
## run along, run across (m), bearing of its long axis (rad)].
const OUTCROPS := [[860.0,470.0,14.0,85.0,38.0,1.15],[-880.0,-340.0,22.0,120.0,55.0,0.35]]
## Trees: groves out in the meadow, the saddle's (off the low line), the foot, the gully,
## the ledges, the top's pocket; their heights (m).
const GROVES := 60
## Groves placed by hand (in sight of the start and the face pass), a row
## each: [middle, trees, spread (m), stretch, bearing (rad)]; the rest random.
const GROVES_SET := [[Vector2(610.0,560.0),22,30.0,2.6,0.9],[Vector2(330.0,700.0),9,20.0,1.4,0.2],
	[Vector2(720.0,180.0),16,26.0,1.8,2.0],[Vector2(-330.0,620.0),18,35.0,2.2,1.2]]
const GROVE_TREES := Vector2i(3,18)
const TREES_LONE := 60
const TREES_SADDLE := 45
const TREES_FOOT := 45
const TREES_GULLY := 42
const TREES_LEDGE := 14
const TREES_TOP := 5
const TREE_TALL := Vector2(6.0,24.0)
const TREE_SEED := 31

## The low line round the piece (local m): from the south-east along the south
## foot, up the valley between the dome and the shoulder, over the saddle, down
## the north side to the face's north end; then back south along the face
## SKIM_OUT m out from its line (`skim_line`). Trees keep SKIM_KEEP m off it.
const SKIM_LINE := [Vector2(420.0,400.0),Vector2(230.0,370.0),Vector2(0.0,410.0),Vector2(-170.0,370.0),
	Vector2(-270.0,230.0),Vector2(-335.0,60.0),Vector2(-330.0,-70.0),Vector2(-300.0,-170.0),
	Vector2(-250.0,-270.0),Vector2(-135.0,-355.0),Vector2(20.0,-425.0),Vector2(235.0,-515.0)]
const SKIM_OUT := 68.0
const SKIM_KEEP := 40.0

## --- The parts -----------------------------------------------------------

## The main dome's base profile at (x, z), its normalised radius r and
## bearing a round the high point: Vector3(height, r, a).
static func _profile(x: float, z: float) -> Vector3:
	var dx := x-TOP.x
	var dz := z-TOP.y
	var ex := dx/(BACK_RUN if dx < 0.0 else FRONT_RUN)
	var ez := dz/(NORTH_RUN if dz < 0.0 else SOUTH_RUN)
	var r2 := ex*ex+ez*ez
	var a := atan2(dz,dx)
	if r2 >= 1.4: return Vector3(-DOME_H,sqrt(r2),a)
	var r := sqrt(r2)
	# Each side's profile, blended round by direction.
	var p := POW_FRONT
	if r > 0.0:
		var wx := ex*ex/r2
		p = (POW_BACK if ex < 0.0 else POW_FRONT)*wx+(POW_NORTH if ez < 0.0 else POW_SOUTH)*(1.0-wx)
	r *= 1.0+SLAB_WOBBLE*sin(a*2.0+0.6)*sin(a*1.3+1.7+r)+SLAB_WOBBLE_FINE*sin(a*7.0+1.1)
	var flat := TOP_FLAT/RUN_MEAN
	var rr := maxf(r-flat,0.0)/(1.0-flat)
	return Vector3(DOME_H*(1.0-pow(rr,p)),r,a)

## The bulge's height at (x, z).
static func _bulge(x: float, z: float) -> float:
	var dx := x-BULGE.x
	var dz := z-BULGE.y
	var along := dx*BULGE_LONG.x+dz*BULGE_LONG.y
	var across := -dx*BULGE_LONG.y+dz*BULGE_LONG.x
	var r := sqrt(along*along/(BULGE_STRETCH*BULGE_STRETCH)+across*across)/BULGE_RUN
	# Below 0 past its run, so the max with the slabs leaves the meadow be.
	if r >= 1.3: return -BULGE_H
	return BULGE_H*(1.0-pow(r,BULGE_POW))

## The shells' added thickness at radius r, bearing a: Vector2(thickness,
## fresh: 1 in a scar, where the shell fell away).
static func _shells(r: float, a: float) -> Vector2:
	var add := 0.0
	var fresh := 0.0
	var edge := SHELL_EDGE/RUN_MEAN
	for row: Array in SHELLS:
		var s: float = row[0]
		if r > s+0.06 or r < s-SHELL_LAP-0.06: continue
		var off := wrapf(a-float(row[2]),-PI,PI)
		var half: float = row[3]
		if absf(off) > half: continue
		var i := s*13.0
		# The broken edge: wandering at three scales; the small one in
		# angular bites.
		var lo := s+SHELL_WANDER.x*sin(a*3.0+i)+SHELL_WANDER.y*sin(a*11.0+i*2.0)+SHELL_WANDER.z*absf(sin(a*37.0+i))
		var scar_at: float = row[4]
		var bite := 0.0
		if scar_at != 0.0:
			var t := wrapf(a-scar_at,-PI,PI)/float(row[5])
			if absf(t) < 1.0: bite = float(row[6])*sqrt(1.0-t*t)
		# Thickness along the arc: one end breaks off short, the other thins.
		var u := off/half
		var along := smoothstep(-1.0,-0.85,u)*smoothstep(1.0,0.45,u)*(0.75+0.25*sin(a*5.0+i))
		var inner := smoothstep(s-SHELL_LAP,s-SHELL_LAP*0.45,r)
		var cut := lo-bite
		var keep := 1.0-smoothstep(cut-edge,cut,r)
		add += float(row[1])*along*inner*keep
		if bite > 0.0 and r > cut-edge and r < lo: fresh = maxf(fresh,along*inner)
	return Vector2(add,fresh)

## The gully's line at share t (0 at its head, 1 at its mouth).
static func _gully_at(t: float) -> Vector2:
	var p := GULLY_A.lerp(GULLY_B,t)
	var side := Vector2(-(GULLY_B-GULLY_A).y,(GULLY_B-GULLY_A).x).normalized()
	return p+side*GULLY_WANDER*(sin(t*5.1+0.4)*1.4+sin(t*13.0+2.0)*0.45+sin(t*31.0)*0.15)*sin(t*PI)

## The gully at (x, z): Vector2(depth cut (m), share across from its middle
## line (0 on it, 1 at its edge)).
static func _gully(x: float, z: float) -> Vector2:
	var ab := GULLY_B-GULLY_A
	var t := clampf(((x-GULLY_A.x)*ab.x+(z-GULLY_A.y)*ab.y)/ab.length_squared(),0.0,1.0)
	var c := _gully_at(t)
	var w := GULLY_W*(0.7+0.5*t)
	var d2 := ((x-c.x)*(x-c.x)+(z-c.y)*(z-c.y))/(w*w)
	if d2 >= 1.0: return Vector2(0.0,1.0)
	var deep := GULLY_D*smoothstep(0.0,0.18,t)*smoothstep(1.05,0.75,t)
	return Vector2(deep*(1.0-d2)*(1.0-d2),sqrt(d2))

## The main dome's slabs (bulge, shells, gully) at (x, z), as if the face
## were not there: Vector2(height, fresh rock 0..1).
static func _slabs_f(x: float, z: float) -> Vector2:
	var pr := _profile(x,z)
	var h := pr.x
	var fresh := 0.0
	if pr.y < 1.25:
		var sh := _shells(pr.y,pr.z)
		h += sh.x
		fresh = sh.y
	h = _smax(h,_bulge(x,z),40.0)
	if x < GULLY_A.x+40.0 and z > GULLY_A.y-40.0: h -= _gully(x,z).x
	return Vector2(_soft_floor(h,TOE),fresh)

static func _slabs(x: float, z: float) -> float:
	return _slabs_f(x,z).x

## Linear along the knots' rows [z, v].
static func _knots(z: float) -> float:
	if z <= FACE_KNOTS[0][0]: return FACE_KNOTS[0][1]
	for i in range(1,FACE_KNOTS.size()):
		var b: Array = FACE_KNOTS[i]
		if z <= b[0]:
			var a: Array = FACE_KNOTS[i-1]
			return lerpf(a[1],b[1],(z-a[0])/(b[0]-a[0]))
	return FACE_KNOTS[FACE_KNOTS.size()-1][1]

## How far the arch's upper wall stands back at z (m), and the crown line's
## depth under the lip (share of the face's height): Vector2(back, depth).
static func _arch(z: float) -> Vector2:
	var t := (z-ARCH_Z)/ARCH_HALF
	if absf(t) >= 1.0: return Vector2(0.0,1.0)
	var s := sqrt(1.0-t*t)
	return Vector2(ARCH_BACK*pow(s,0.35),1.0-(1.0-ARCH_CROWN)*s)

## The face line's x at z: the bow, the joints' corners, and the arch's
## upper wall standing back.
static func face_x(z: float) -> float:
	var t := clampf((z-TOP.y)/FACE_HALF,-1.0,1.0)
	var ledges := 0.0
	for row: Array in LEDGES: ledges += _ledge_w(row,z)
	return TOP.x+FACE_OFF-FACE_BOW*(1.0-t*t)+_knots(z)+0.9*sin(z*0.093+1.1)*sin(z*0.031)-_arch(z).x-LEDGE_BACK*ledges

## The face's relief: m out from the face line, u, taken to where the face's
## shape is read (_face_drop), so the sheer wall is not a ruled plane between
## the knots: flutes about 30 m and 12 m apart that lean as they climb (their
## phase moves with u, the depth into the wall), and a slow 75 m sway. Eased
## in over FACE_FLUTE_IN m so the lip stays on the line; |d/du| stays under 1
## so the wall still falls one way.
const FACE_FLUTES := [[1.5,0.21,0.18,1.3],[0.6,0.53,-0.25,0.7]]
const FACE_SWAY := 1.0
const FACE_FLUTE_IN := 16.0
static func _face_u(u: float, z: float) -> float:
	if u <= 0.0: return u
	var r := FACE_SWAY*sin(z*0.083+2.0)
	for f: Array in FACE_FLUTES:
		r += float(f[0])*sin(z*float(f[1])+u*float(f[2])+float(f[3]))
	return maxf(u+r*smoothstep(0.0,FACE_FLUTE_IN,u),0.0)

## The face's top over the ground at z (0 past its ends), and the talus's
## height at its foot.
static func face_top(z: float) -> float:
	return _slabs(face_x(z),z)

## The talus cones' added share at z.
static func _cones(z: float) -> float:
	var c := 0.0
	for row: Array in CONES:
		var t := (z-float(row[0]))/float(row[1])
		if absf(t) < 1.0: c += float(row[2])*(1.0-t*t)*(1.0-t*t)
	return c

static func face_foot(z: float) -> float:
	return face_top(z)*TALUS_SHARE*(1.0+_cones(z))

## A ledge's (a LEDGES row) width at z (m): easing in and out at its ends.
static func _ledge_w(row: Array, z: float) -> float:
	var z0: float = row[0]
	var z1: float = row[1]
	if z < z0 or z > z1: return 0.0
	var k := (z-z0)/(z1-z0)
	return float(row[4])*smoothstep(0.0,0.12,k)*smoothstep(1.0,0.85,k)*(0.75+0.25*sin(z*0.05+z0))

## The face at z, u m out from its line, for a face of height `tall` (lip to
## foot): Vector3(m down from the lip, 1 on a ledge's bench, the total width
## of the face in m). Sheer walls between benches; the arch's flake is a
## bench that hands the lower wall back out to the face's line.
static func _face_drop(u: float, z: float, tall: float) -> Vector3:
	var deps: Array[float] = []
	var wids: Array[float] = []
	for row: Array in LEDGES:
		var z0: float = row[0]
		var z1: float = row[1]
		if z < z0 or z > z1: continue
		var k := (z-z0)/(z1-z0)
		var w := _ledge_w(row,z)
		deps.append(lerpf(row[2],row[3],k)*tall)
		wids.append(w)
	var arch := _arch(z)
	if arch.x > 0.0:
		deps.append(arch.y*tall)
		wids.append(arch.x)
	# In order down the face.
	for i in deps.size():
		for j in range(i+1,deps.size()):
			if deps[j] < deps[i]:
				var td := deps[i]; deps[i] = deps[j]; deps[j] = td
				var tw := wids[i]; wids[i] = wids[j]; wids[j] = tw
	var width := tall*FACE_RUN
	for w in wids: width += w
	var drop := 0.0
	var rem := u
	var bench := 0.0
	for i in deps.size():
		var d := minf(deps[i],tall)
		var wall := maxf(d-drop,0.0)*FACE_RUN
		if rem <= wall:
			drop += rem/FACE_RUN
			rem = 0.0
			break
		drop = maxf(drop,d)
		rem -= wall
		if rem <= wids[i]:
			drop += rem*BENCH_FALL
			bench = 1.0 if wids[i] > 4.0 and rem > 1.5 and rem < wids[i]-1.0 else 0.0
			rem = 0.0
			break
		drop += wids[i]*BENCH_FALL
		rem -= wids[i]
	drop += rem/FACE_RUN
	# The lip rounded over.
	if u < LIP_W: drop *= u/LIP_W
	return Vector3(drop,bench,width)

## The main dome at (x, z): the slabs, sheared east of the face line, and
## the talus at its foot. Vector2(rock, talus): the dome's own height and
## the talus's (one of them 0).
static func _main(x: float, z: float) -> Vector2:
	var fx := face_x(z)
	var u := _face_u(x-fx,z)
	if u <= 0.0: return Vector2(_slabs(x,z),0.0)
	var top := _slabs(fx,z)
	if top <= 0.0: return Vector2.ZERO
	var full := top/DOME_H
	var cone := _cones(z)
	var foot := top*TALUS_SHARE*(1.0+cone)
	var f := _face_drop(u,z,top-foot)
	if f.x < top-foot: return Vector2(top-f.x,0.0)
	var face := f.z
	var run := TALUS_RUN*sqrt(full)*(1.0+0.3*cone)
	var v := clampf((u-face)/run,0.0,1.0)
	var lump := 1.0+0.08*sin(z*0.061+0.4)*sin(u*0.09)
	return Vector2(0.0,foot*pow(1.0-v,1.7)*lump)

## The shoulder dome at (x, z).
static func _shoulder(x: float, z: float) -> float:
	var dx := x-SHOULDER.x
	var dz := z-SHOULDER.y
	var r := sqrt(dx*dx*SHOULDER_SQUASH.x+dz*dz*SHOULDER_SQUASH.y)/SHOULDER_RUN
	if r >= 1.15: return 0.0
	var a := atan2(dz,dx)
	r *= 1.0+SLAB_WOBBLE*1.6*sin(a*2.0+2.0)*sin(a*3.0)+SLAB_WOBBLE_FINE*sin(a*9.0)
	# Its high point leans toward the main dome; one shell on its west.
	var lean := 1.0+0.12*(dx*0.8-dz*0.2)/SHOULDER_RUN
	var h := SHOULDER_H*lean*(1.0-pow(r,SHOULDER_POW))
	var off := wrapf(a-SHOULDER_SHELL.z,-PI,PI)
	if absf(off) < 1.0:
		var lo := SHOULDER_SHELL.x+0.03*sin(a*4.0+1.0)+0.008*absf(sin(a*29.0))
		var along := smoothstep(-1.0,-0.8,off)*smoothstep(1.0,0.3,off)
		h += SHOULDER_SHELL.y*along*smoothstep(lo-0.3,lo-0.15,r)*(1.0-smoothstep(lo-0.02,lo,r))
	return _soft_floor(h,TOE)

## The saddle's ridge at (x, z): along the line from the shoulder's high
## point to the main dome's.
static func _saddle(x: float, z: float) -> float:
	var a := SHOULDER
	var ab := TOP-SHOULDER
	var len2 := ab.length_squared()
	var t := ((x-a.x)*ab.x+(z-a.y)*ab.y)/len2
	if t < SADDLE_SPAN.x-0.1 or t > SADDLE_SPAN.y+0.1: return 0.0
	var px := a.x+ab.x*t-x
	var pz := a.y+ab.y*t-z
	var d2 := (px*px+pz*pz)/(SADDLE_W*SADDLE_W)
	if d2 >= 1.0: return 0.0
	var across := (1.0-d2)*(1.0-d2)
	var along := smoothstep(SADDLE_SPAN.x-0.1,SADDLE_SPAN.x+0.05,t)*smoothstep(SADDLE_SPAN.y+0.1,SADDLE_SPAN.y-0.05,t)
	return SADDLE_H*across*along

## The talus cone at the gully's mouth.
static func _mouth(x: float, z: float) -> float:
	var c := _gully_at(MOUTH_AT)
	var d := Vector2(x-c.x,z-c.y).length()/MOUTH_RUN
	if d >= 1.0: return 0.0
	return MOUTH_H*pow(1.0-d,1.6)

## The parts at (x, z): Vector4(main dome, shoulder, saddle, talus).
static func parts(x: float, z: float) -> Vector4:
	var m := _main(x,z)
	return Vector4(m.x,_shoulder(x,z),_saddle(x,z),maxf(m.y,_mouth(x,z)))

## Their union: the piece's rise, seams rounded, without the boulders.
static func join(p: Vector4) -> float:
	return _smax(_smax(_smax(p.x,p.y,BLEND),p.z,BLEND),p.w,BLEND*0.5)

## Max of a and b, rounded where they meet within k (no bump where both
## are 0).
static func _smax(a: float, b: float, k: float) -> float:
	k = clampf(minf(a,b),0.0,k)
	if k <= 0.0: return maxf(a,b)
	var h := clampf(0.5+0.5*(a-b)/k,0.0,1.0)
	return lerpf(b,a,h)+k*h*(1.0-h)

## `h` eased onto 0 over k m (exactly 0 below -k).
static func _soft_floor(h: float, k: float) -> float:
	if h >= k: return h
	if h <= -k: return 0.0
	var s := 0.5+0.5*h/k
	return h*s+k*s*(1.0-s)

## --- The boulders --------------------------------------------------------

const _CELL := 40.0
## Per boulder: x, z, run along, run across, bearing, height.
static var _bs := PackedFloat32Array()
static var _grid := {}

static func _cell_key(i: int, j: int) -> int:
	return (i+4096)*8192+(j+4096)

## Worked out once from BOULDER_SEED: round the foot (on the talus, the
## lowest slabs and the meadow just out from them, thinning outward), and a
## few on the top away from its middle.
## Made once under a lock (the bake and the trees call it from worker
## threads); _bs_ready is set last, after both caches are whole.
static var _bs_ready := false
static var _bs_lock := Mutex.new()
static func _boulders_ready() -> void:
	if _bs_ready: return
	_bs_lock.lock()
	if not _bs_ready: _boulders_make()
	_bs_lock.unlock()

static func _boulders_make() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = BOULDER_SEED
	var box := Rect2(SHOULDER.x-SHOULDER_RUN-20.0,TOP.y-NORTH_RUN-60.0,TOP.x-SHOULDER.x+SHOULDER_RUN+FACE_OFF+TALUS_RUN*1.6+20.0,NORTH_RUN+SOUTH_RUN+120.0)
	var out := PackedFloat32Array()
	var placed := 0
	var tries := 0
	while placed < BOULDERS and tries < BOULDERS*400:
		tries += 1
		var x := rng.randf_range(box.position.x,box.end.x)
		var z := rng.randf_range(box.position.y,box.end.y)
		var p := parts(x,z)
		var rock := maxf(p.x,p.w)
		var near := 0.0
		# Off the face's side of the meadow and the talus's outer, lower part:
		# the low line runs there.
		var front := x > face_x(z)
		if front and p.w < TALUS_LOW: continue
		if rock > 0.5 and rock < 22.0: near = 1.0 if p.w > 0.5 else 0.5
		elif rock <= 0.5:
			# Out on the meadow: thinning with distance from the foot.
			var d := 1e9
			for k in 6:
				var a := k*TAU/6.0+0.3
				for s: float in [15.0,40.0,80.0]:
					if s >= d: break
					var q := parts(x+cos(a)*s,z+sin(a)*s)
					if maxf(q.x,q.w) > 1.0: d = s
			if d > 1e8: continue
			near = 0.6*exp(-d/BOULDER_OUT)
		if p.y > 1.0 or p.z > 1.0: near *= 0.4
		if rng.randf() > near: continue
		# Bigger under the face.
		var big := rng.randf()
		big = big*big*big*(0.5+0.5*near)
		# The big ones only on the talus.
		var tall := lerpf(BOULDER_TALL.x,BOULDER_TALL.y*(1.0 if near >= 1.0 else 0.45),big)
		out.append_array([x,z,tall*rng.randf_range(1.2,1.9),tall*rng.randf_range(0.9,1.3),rng.randf()*PI,tall])
		placed += 1
	var tops := 0
	while tops < TOP_BOULDERS:
		var a := rng.randf()*TAU
		var d := rng.randf_range(55.0,110.0)
		var x := TOP.x+cos(a)*d*0.9
		var z := TOP.y+sin(a)*d
		if x > face_x(z)-12.0: continue
		var tall := rng.randf_range(2.5,5.0)
		out.append_array([x,z,tall*1.6,tall*1.2,rng.randf()*PI,tall])
		tops += 1
	var grid := {}
	for b in out.size()/6:
		var bx := out[b*6]
		var bz := out[b*6+1]
		var br := out[b*6+2]
		for i in range(floori((bx-br)/_CELL),floori((bx+br)/_CELL)+1):
			for j in range(floori((bz-br)/_CELL),floori((bz+br)/_CELL)+1):
				var key := _cell_key(i,j)
				if not grid.has(key): grid[key] = PackedInt32Array()
				var l: PackedInt32Array = grid[key]
				l.append(b)
				grid[key] = l
	_grid = grid
	_bs = out
	_bs_ready = true

## The boulders' height over the land at (x, z) (m).
static func boulder(x: float, z: float) -> float:
	_boulders_ready()
	var key := _cell_key(floori(x/_CELL),floori(z/_CELL))
	if not _grid.has(key): return 0.0
	var h := 0.0
	for b: int in _grid[key]:
		var k := b*6
		var dx := x-_bs[k]
		var dz := z-_bs[k+1]
		var c := cos(_bs[k+4])
		var s := sin(_bs[k+4])
		var al := (dx*c+dz*s)/_bs[k+2]
		var ac := (-dx*s+dz*c)/_bs[k+3]
		var a2 := al*al
		var c2 := ac*ac
		var d4 := a2*a2+c2*c2
		if d4 >= 1.0: continue
		# A block: square-cornered in plan, steep sides, its top a tilted
		# facet (one end higher, as it landed).
		var e := 1.0-d4*d4
		h = maxf(h,_bs[k+5]*pow(e,0.3)*(0.8+0.2*al+0.08*ac))
	return h

## --- The study's land ----------------------------------------------------

## A low outcrop's height at (x, z).
static func outcrop(x: float, z: float) -> float:
	var h := 0.0
	for row: Array in OUTCROPS:
		var dx := x-float(row[0])
		var dz := z-float(row[1])
		var c := cos(float(row[5]))
		var s := sin(float(row[5]))
		var al := (dx*c+dz*s)/float(row[3])
		var ac := (-dx*s+dz*c)/float(row[4])
		# A ragged outline: joints cutting its ends square, bays between.
		var an := atan2(ac,al)
		var d2 := (al*al*al*al+ac*ac)*(1.0+0.3*sin(an*3.0+float(row[0]))+0.15*sin(an*7.0))
		if d2 >= 1.0: continue
		# A stepped back: two shelves along its long axis.
		var step := 0.75+0.25*smoothstep(-0.15,0.05,al)
		h = maxf(h,float(row[2])*step*pow(1.0-d2,0.6))
	return h

## The meadow: a gentle roll at two scales, rising toward the piece, then
## into a rim far out; the outcrops on it.
static func floor_height(x: float, z: float) -> float:
	var h := MEADOW_ROLL.x*sin(x*0.0047+0.7)*sin(z*0.0039+1.9)+MEADOW_ROLL.y*sin((x-0.6*z)*0.0131+0.5)
	var dm := Vector2(x-MEADOW_MID.x,z-MEADOW_MID.y).length()
	h += MEADOW_LIFT*(1.0-smoothstep(250.0,MEADOW_NEAR,dm))
	var r := sqrt(x*x+z*z)
	if r > MEADOW_R: h += RIM_RISE*smoothstep(MEADOW_R,MEADOW_R+RIM_RUN,r)
	return h+outcrop(x,z)

## The land's height at local (x, z).
static func height(x: float, z: float) -> float:
	return floor_height(x,z)+lift(x,z)

## The ground's normal at (x, z).
static func normal(x: float, z: float) -> Vector3:
	var e := 0.75
	return Vector3(height(x-e,z)-height(x+e,z),2.0*e,height(x,z-e)-height(x,z+e)).normalized()

## How much of the surface at (x, z) is the dome's own pale granite (0..1):
## the domes from GRANITE_FROM m up, not the saddle or the talus.
static func tint_of(p: Vector4) -> float:
	var dome := maxf(p.x,p.y)
	var g := smoothstep(GRANITE_FROM-GRANITE_EASE*0.5,GRANITE_FROM+GRANITE_EASE*0.5,dome)
	# The saddle's grass where it stands over the domes.
	if p.z > 0.0: g *= smoothstep(4.0,-8.0,p.z-dome)
	return g

static func tint(x: float, z: float) -> float:
	return tint_of(parts(x,z))

## Soil on the rock at (x, z) (0..1): the gully's floor, the face's ledges,
## the top's pocket. Grass and trees grow there.
static func soil(x: float, z: float) -> float:
	var s := 0.0
	if x < GULLY_A.x+40.0 and z > GULLY_A.y-40.0:
		var g := _gully(x,z)
		# Patchy along its floor: soil where it has gathered.
		if g.x > 3.0: s = smoothstep(0.55,0.2,g.y)*smoothstep(-0.2,0.3,sin(x*0.045+z*0.031)+0.5*sin(z*0.11))
	var fx := face_x(z)
	if x > fx:
		var top := _slabs(fx,z)
		if top > 0.0:
			var foot := top*TALUS_SHARE*(1.0+_cones(z))
			var patch := smoothstep(0.35,0.7,sin(z*0.037+1.0)*sin(z*0.013+0.4)+0.3)
			s = maxf(s,_face_drop(_face_u(x-fx,z),z,top-foot).y*patch)
	var dp := Vector2(x-POCKET.x,z-POCKET.y).length()/POCKET_R
	s = maxf(s,smoothstep(1.0,0.6,dp+0.15*sin(x*0.3)*sin(z*0.27)))
	return s

## The surface's paint at (x, z) for the study, as pure numbers:
## Color(granite share, scree share, fresh rock, wet streak), each 0..1.
static func paint(x: float, z: float, p: Vector4) -> Color:
	var g := tint_of(p)
	var b := boulder(x,z)
	var so := soil(x,z)
	g *= 1.0-so
	var fresh := 0.0
	var wet := 0.0
	var fx := face_x(z)
	if p.x > 0.0 and x <= fx: fresh = _slabs_f(x,z).y
	var scree := smoothstep(TALUS_ROCK-4.0,TALUS_ROCK+4.0,p.w-TONGUE*_tongue(x,z))
	if x > fx and p.x > 0.0:
		var top := _slabs(fx,z)
		var below := top-p.x
		# The arch's upper wall is fresh where it broke away.
		var arch := _arch(z)
		if arch.x > 0.0:
			var foot := top*TALUS_SHARE*(1.0+_cones(z))
			fresh = maxf(fresh,smoothstep(arch.y*(top-foot)+2.0,arch.y*(top-foot)-6.0,below)*smoothstep(0.0,6.0,below)*smoothstep(4.0,10.0,arch.x))
		wet = _streaks(z)*exp(-below/140.0)*smoothstep(0.0,8.0,below)
	if b > 1.5:
		g = maxf(g,smoothstep(1.5,3.0,b))
		scree = 0.0
	return Color(g,scree,fresh,wet)

## Where the grass runs up into the scree (0..1, tongues along the foot).
static func _tongue(x: float, z: float) -> float:
	var t := absf(sin(z*0.043+sin(z*0.011)*2.0+x*0.004))
	return smoothstep(0.55,0.95,t)

## The water streaks down the face at z (0..1): a few dark lines from where
## water leaves the lip, not evenly spaced; the arch's crown gathers one.
static func _streaks(z: float) -> float:
	var s := 0.0
	for row: Array in [[-342.0,9.0,0.7],[-261.0,5.0,0.5],[-160.0,14.0,0.8],[-104.0,4.0,0.45],[-45.0,20.0,1.0],
			[22.0,6.0,0.6],[118.0,11.0,0.75],[175.0,5.0,0.4],[238.0,8.0,0.6]]:
		var t := (z-float(row[0]))/float(row[1])
		if absf(t) < 1.0: s = maxf(s,float(row[2])*(1.0-t*t))
	return s

## Bare rock (granite, or the talus's scree, or a boulder) at (x, z), else
## grass.
static func is_rock(x: float, z: float) -> bool:
	var p := parts(x,z)
	if boulder(x,z) > 1.0: return true
	if soil(x,z) > 0.5: return false
	return tint_of(p) > 0.5 or p.w-TONGUE*_tongue(x,z) > TALUS_ROCK

## --- Stamped into a map (scripts/endless/land_pieces.gd) ---------------------

## The granite's colour in a map (sRGB): grey-white, a little cool, so it
## does not read as warm sandstone in the sun.
const STONE := Color(0.64,0.68,0.73)
## Grass on the gentler top: soil patches where the bare top is flatter than
## this (the normal's y), within TOP_SOIL m of the high point.
const TOP_GENTLE := 0.94
const TOP_SOIL := 150.0

## Soil patches on the gentle top (0..1): where the rock is nearly flat, in
## drifts, never a ring.
static func _top_soil(x: float, z: float) -> float:
	var d := Vector2(x-TOP.x,(z-TOP.y)*0.8).length()
	if d > TOP_SOIL or x > face_x(z)-6.0: return 0.0
	var e := 2.0
	var nx := _slabs(x-e,z)-_slabs(x+e,z)
	var nz := _slabs(x,z-e)-_slabs(x,z+e)
	var ny := 2.0*e/sqrt(nx*nx+nz*nz+4.0*e*e)
	var drift := sin(x*0.031+1.3)*sin(z*0.027+0.4)+0.45*sin((x+z)*0.083)
	return smoothstep(TOP_GENTLE-0.02,TOP_GENTLE+0.03,ny)*smoothstep(0.05,0.45,drift)*smoothstep(TOP_SOIL,TOP_SOIL*0.6,d)

## The talus's scree (0..1): bare under the face and on the cones, breaking
## up downhill into grass in tongues and patches, so it grades into the shore
## and the meadow instead of ending on a line.
static func _scree(x: float, z: float, talus: float) -> float:
	if talus <= 0.3: return 0.0
	var patch := 0.5*sin(x*0.13+z*0.07)*sin(z*0.11-x*0.05)+0.3*sin(x*0.37+1.0)*sin(z*0.29)
	return smoothstep(1.0,TALUS_ROCK,talus-TONGUE*0.7*_tongue(x,z)+4.0*patch)

## The slope (the ground's normal y) soil eases out between: none below
## x, full from y.
const SOIL_STEEP := Vector2(0.8,0.88)

## The piece's ground in a map: Color(granite, scree, soil, 0). Bare granite
## on the domes, scree on the talus and the gully's cone, soil (grass) on
## the ledges, the gully's floor, the top's pocket and its gentle drifts; the
## saddle and the valley floor below the granite stay the map's grass.
static func ground(x: float, z: float) -> Color:
	var p := parts(x,z)
	var st := tint_of(p)
	var sc := _scree(x,z,p.w)
	var so := maxf(soil(x,z),_top_soil(x,z))
	# Soil only where the rock is gentle enough to hold it: on the gully's
	# steep floor and the face's walls it drew as grass paint smeared down
	# the slope (the ground's paint is projected from above), half bare at
	# the shader's steepness cut.
	if so > 0.0: so *= smoothstep(SOIL_STEEP.x,SOIL_STEEP.y,normal(x,z).y)
	var b := boulder(x,z)
	if b > 1.0:
		st = maxf(st,smoothstep(1.0,2.5,b))
		sc = 0.0
		so = 0.0
	# Scree only where the dome's rock is not (the talus against the face).
	sc *= 1.0-st
	return Color(st*(1.0-so),sc*(1.0-so),so,0.0)

## The piece's rise over the ground it stands on at local (x, z); 0 off it,
## its foot eased to 0 (no step where it meets). In a map the shore under
## the face's south half is dug below the lake (`dig`); the study has no
## lake and keeps its meadow (`height` reads `lift`).
static func rise(x: float, z: float) -> float:
	var r := reach()
	if not r.has_point(Vector2(x,z)): return 0.0
	return lift(x,z)-dig(x,z)

## What the domes, the saddle and the talus raise at (x, z), without the dig.
static func lift(x: float, z: float) -> float:
	return join(parts(x,z))+boulder(x,z)

## The bay dug under the face's south half (m down), so the water runs along
## the whole face: from the talus's outer foot (DIG_U from the face's line,
## eased in) out to DIG_EAST, over the face's south half
## (DIG_Z: eased in, full, full, eased out, local z). The Lake aqueduct's
## land end (AQUEDUCT_KEEP: local x, z, kept radius, eased over) keeps its
## ground, a low islet. DIG_D is deep enough to take the map's shore meadow
## there (-14 to -35 m) under the lake's -40.
const DIG_D := 44.0
const DIG_U := Vector2(35.0,120.0)
const DIG_Z := Vector4(-150.0,-60.0,250.0,340.0)
const AQUEDUCT_KEEP := Vector4(432.0,131.0,22.0,60.0)
## The islet's top dug this far (m): a low islet a few metres over the water
## (the map's ground there is -18), with banks the grass holds, not a knob.
const AQUEDUCT_ISLET_DIG := 13.0
## The bay's east end (local x): full to DIG_EAST.x, eased out by DIG_EAST.y
## (wandering by DIG_EAST_WANDER), so it meets the map's lake and south shore
## in a slope, not a wall on the reach's edge; it takes the map's shoal by
## the aqueduct's arch under the water.
const DIG_EAST := Vector2(560.0,680.0)
const DIG_EAST_WANDER := 22.0
static func dig(x: float, z: float) -> float:
	if z <= DIG_Z.x or z >= DIG_Z.w: return 0.0
	var xe := x+DIG_EAST_WANDER*sin(z*0.027+0.6)*sin(z*0.011+1.9)
	if xe >= DIG_EAST.y: return 0.0
	var u := x-face_x(clampf(z,-480.0,300.0))
	if u <= DIG_U.x: return 0.0
	var w := smoothstep(DIG_U.x,DIG_U.y,u)*smoothstep(DIG_Z.x,DIG_Z.y,z)*smoothstep(DIG_Z.w,DIG_Z.z,z)
	# The shore line wanders, not ruled along the face.
	w *= 1.0-0.25*smoothstep(0.3,1.0,sin(z*0.041+1.2)*sin(z*0.017))*(1.0-smoothstep(DIG_U.y,DIG_U.y+40.0,u))
	# The islet's outline wanders (not a ruled circle), tucked in on the side
	# toward the arch the branch flies through.
	var o := Vector2(x-AQUEDUCT_KEEP.x,z-AQUEDUCT_KEEP.y)
	var a := o.angle()
	var d := o.length()/(1.0+0.12*sin(a*3.0+1.0)+0.07*sin(a*5.0+2.3))
	w *= lerpf(AQUEDUCT_ISLET_DIG/DIG_D,1.0,smoothstep(AQUEDUCT_KEEP.z,AQUEDUCT_KEEP.z+AQUEDUCT_KEEP.w,d))
	w *= smoothstep(DIG_EAST.y,DIG_EAST.x,xe)
	return DIG_D*w

## --- The map's ground levelled (land_pieces.gd `level`; the Nahanni row only) ---

## The low line from the back valley over the crest and down the north leg,
## where it runs in the trough between the map's craggy hill toe and the
## dome's north foot to the lake: the finished ground drawn to a smooth
## profile along it (climbing at most 0.3, falling at most 0.45: turf). Knots: local
## x, z and the world height there (from the ground's own fall, crags taken
## out); full weight LEVEL_HALF local m either side, eased out over
## LEVEL_BLEND (wandering), and in and out over LEVEL_ENDS at the ends.
const LEVEL_LINE := [Vector3(-335.3,59.6,106.0),Vector3(-333.7,23.0,106.9),Vector3(-332.1,-13.6,106.3),
	Vector3(-330.5,-50.3,103.4),Vector3(-324.7,-86.1,102.7),Vector3(-314.2,-121.0,107.1),Vector3(-303.7,-155.9,112.9),
	Vector3(-289.8,-189.4,121.9),Vector3(-273.6,-221.9,131.0),Vector3(-257.4,-254.5,135.2),Vector3(-234.8,-280.8,127.6),
	Vector3(-206.5,-301.8,114.0),Vector3(-178.2,-322.7,100.4),Vector3(-149.9,-343.7,86.8),Vector3(-120.2,-361.4,73.2),
	Vector3(-88.7,-375.6,59.7),Vector3(-57.2,-389.7,46.2),Vector3(-25.7,-403.8,32.7),Vector3(5.8,-418.0,19.1),
	Vector3(37.5,-431.7,5.6),Vector3(69.4,-445.2,-6.3),Vector3(101.3,-458.6,-12.2),Vector3(133.2,-472.0,-16.7),
	Vector3(165.1,-485.4,-20.9),Vector3(197.0,-498.9,-25.8)]
const LEVEL_HALF := 18.0
const LEVEL_BLEND := 48.0
const LEVEL_ENDS := 40.0
## Low swells on the banks (m), none on the flown middle.
const LEVEL_SWELL := 2.0
## The map's mounds in the lake by the aqueduct branch (its shallows' bar
## and boulders), taken under the water: local x, z, full radius, eased
## over, the world height.
## None now: the bay's dig reaches them (DIG_EAST).
const LEVEL_SPOTS := []

## The strand under the face leg: the leg runs over the talus's outer toe
## (the bay's dig eases in there), so a strip of shallow water is drawn under
## it to STRAND_Y, the talus rising out of it on the face's side. Knots: local
## x, z (the leg's line); full STRAND_HALF local m either side, eased out over
## STRAND_BLEND (narrow, so the talus still stands beside), and in and out
## over STRAND_ENDS at the ends, where it meets the beach and the bay.
const STRAND := [Vector2(284.0,-290.0),Vector2(275.0,-210.0),Vector2(266.0,-130.0),Vector2(258.0,-50.0),
	Vector2(270.0,15.0),Vector2(288.0,80.0),Vector2(298.0,150.0),Vector2(305.0,215.0),Vector2(308.0,260.0)]
const STRAND_Y := -41.2
const STRAND_HALF := 13.0
const STRAND_BLEND := 22.0
const STRAND_ENDS := 50.0

## The nearest point of a polyline (Vector2 or Vector3 knots, xz in x, y) to
## p: Vector4(distance, run along it to there, its whole run, share along that
## segment) and the segment's index in `seg`.
static func _near(line: Array, p: Vector2, seg: Array) -> Vector4:
	var d := INF
	var at := 0.0
	var run := 0.0
	var share := 0.0
	for k in line.size()-1:
		var a2 := Vector2(line[k].x,line[k].y)
		var ab := Vector2(line[k+1].x,line[k+1].y)-a2
		var l := ab.length()
		var t := clampf((p-a2).dot(ab)/(l*l),0.0,1.0)
		var dd := p.distance_to(a2+ab*t)
		if dd < d:
			d = dd
			at = run+t*l
			share = t
			seg[0] = k
		run += l
	return Vector4(d,at,run,share)

static func level(x: float, z: float) -> Vector2:
	var p := Vector2(x,z)
	var best := Vector2.ZERO
	for s: Array in LEVEL_SPOTS:
		var w := 1.0-smoothstep(float(s[2]),float(s[2])+float(s[3]),p.distance_to(Vector2(s[0],s[1])))
		if w > best.x: best = Vector2(w,float(s[4]))
	var seg := [0]
	var n := _near(LEVEL_LINE,p,seg)
	var a: Vector3 = LEVEL_LINE[seg[0]]
	var b: Vector3 = LEVEL_LINE[seg[0]+1]
	var tgt := lerpf(a.z,b.z,n.w)
	var blend := LEVEL_BLEND*(1.0+0.35*sin(n.y*0.019+1.1)*sin(n.y*0.051+1.3))
	var w := (1.0-smoothstep(LEVEL_HALF,LEVEL_HALF+blend,n.x))*smoothstep(0.0,LEVEL_ENDS,n.y)*smoothstep(0.0,LEVEL_ENDS,n.z-n.y)
	if w > best.x:
		tgt += LEVEL_SWELL*4.0*w*(1.0-w)*sin(x*0.047+2.0*sin(z*0.031))*sin(z*0.053+1.7*sin(x*0.029))
		best = Vector2(w,tgt)
	n = _near(STRAND,p,seg)
	var sb := STRAND_BLEND*(1.0+0.3*sin(n.y*0.043+0.7))
	w = (1.0-smoothstep(STRAND_HALF,STRAND_HALF+sb,n.x))*smoothstep(0.0,STRAND_ENDS,n.y)*smoothstep(0.0,STRAND_ENDS,n.z-n.y)
	if w > best.x: best = Vector2(w,STRAND_Y)
	return best

static func level_reach() -> Array:
	var lo := Vector2(INF,INF)
	var hi := -lo
	for v: Vector3 in LEVEL_LINE:
		lo = lo.min(Vector2(v.x,v.y))
		hi = hi.max(Vector2(v.x,v.y))
	var m := LEVEL_HALF+LEVEL_BLEND*1.35
	var box := Rect2(lo-Vector2(m,m),hi-lo+Vector2(m,m)*2.0)
	# The strand in the same grid (two grids over one point would both pull).
	m = STRAND_HALF+STRAND_BLEND*1.3
	for v: Vector2 in STRAND: box = box.merge(Rect2(v-Vector2(m,m),Vector2(m,m)*2.0))
	var out: Array = [box]
	lo = Vector2(INF,INF)
	hi = -lo
	for s: Array in LEVEL_SPOTS:
		var r := float(s[2])+float(s[3])
		lo = lo.min(Vector2(s[0],s[1])-Vector2(r,r))
		hi = hi.max(Vector2(s[0],s[1])+Vector2(r,r))
	if not LEVEL_SPOTS.is_empty(): out.append(Rect2(lo,hi-lo))
	return out

## The local box `rise` is 0 outside of (east far enough for the dig).
static func reach() -> Rect2:
	var x0 := SHOULDER.x-SHOULDER_RUN*1.1
	var x1 := maxf(TOP.x+FACE_OFF+260.0,DIG_EAST.y+DIG_EAST_WANDER)
	var z0 := TOP.y-NORTH_RUN*1.15-40.0
	var z1 := TOP.y+SOUTH_RUN*1.1+60.0
	return Rect2(x0,z0,x1-x0,z1-z0)

## --- Trees ---------------------------------------------------------------

## The low line as one closed run of local points: SKIM_LINE, then south
## along the face SKIM_OUT m out from it, back to the start.
## Made once under a lock: the tree builders call it from worker threads,
## and two of them writing the cache at once crashed the run.
static var _skim: Array = []
static var _skim_lock := Mutex.new()
static func skim_line() -> Array:
	_skim_lock.lock()
	if _skim.is_empty():
		var out: Array = SKIM_LINE.duplicate()
		var z := -420.0
		while z <= 330.0:
			out.append(Vector2(face_x(z)+SKIM_OUT,z))
			z += 125.0
		out.append(SKIM_LINE[0])
		_skim = out
	var got := _skim
	_skim_lock.unlock()
	return got

## The low line's lanes for the map's trees (tree_plan.gd): [from, to, half
## width (m)] each, local.
static func tree_keepouts() -> Array:
	var out: Array = []
	var line := skim_line()
	for k in line.size()-1:
		out.append([line[k],line[k+1],SKIM_KEEP])
	return out

## Whether local (x, z) lies within SKIM_KEEP m of the low line.
static func on_skim(p: Vector2) -> bool:
	var line := skim_line()
	for k in line.size()-1:
		var a: Vector2 = line[k]
		var b: Vector2 = line[k+1]
		if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p) < SKIM_KEEP: return true
	return false

## The trees: [{at: Vector3 (base on the ground), tall: m, where: "meadow",
## "saddle", "foot", "gully", "ledge" or "top"}], the same every call. None
## on rock.
static func trees() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array = []
	var box := reach().grow(30.0)
	# The meadow: groves (some drawn out into stringers) with open meadow
	# between, and a few lone trees.
	var groves: Array = GROVES_SET.duplicate()
	while groves.size() < GROVES:
		var a := rng.randf()*TAU
		var c := Vector2(cos(a),sin(a))*lerpf(300.0,MEADOW_R+100.0,sqrt(rng.randf()))
		if box.has_point(c) and rise(c.x,c.y) > 0.0: continue
		groves.append([c,rng.randi_range(GROVE_TREES.x,GROVE_TREES.y),rng.randf_range(18.0,60.0),rng.randf_range(1.0,3.0),rng.randf()*PI])
	var want := {"meadow": 0, "lone": TREES_LONE, "saddle": TREES_SADDLE, "foot": TREES_FOOT, "gully": TREES_GULLY,
		"ledge": TREES_LEDGE, "top": TREES_TOP}
	for g: Array in groves: want["meadow"] += int(g[1])
	var gi := 0
	var in_grove := 0
	for where: String in want:
		var placed := 0
		var tries := 0
		while placed < int(want[where]) and tries < int(want[where])*120:
			tries += 1
			var p := Vector2.ZERO
			var size := 1.0
			match where:
				"meadow":
					var g: Array = groves[gi]
					var c: Vector2 = g[0]
					var d := Vector2(rng.randfn(0.0,1.0)*float(g[2])*float(g[3]),rng.randfn(0.0,1.0)*float(g[2]))
					p = c+d.rotated(float(g[4]))
					# Taller in the grove's heart.
					size = 1.0-0.4*minf(d.length()/(float(g[2])*2.0),1.0)
				"lone":
					var a := rng.randf()*TAU
					p = Vector2(cos(a),sin(a))*lerpf(250.0,MEADOW_R+120.0,sqrt(rng.randf()))
				"saddle":
					var t := rng.randf_range(SADDLE_SPAN.x-0.05,SADDLE_SPAN.y+0.05)
					var ab := TOP-SHOULDER
					var side := Vector2(-ab.y,ab.x).normalized()
					p = SHOULDER+ab*t+side*rng.randfn(0.0,0.45)*SADDLE_W
				"foot":
					p = Vector2(rng.randf_range(box.position.x,box.end.x),rng.randf_range(box.position.y,box.end.y))
					var q := parts(p.x,p.y)
					if maxf(maxf(q.x,q.y),q.w) < 1.0: continue
					# Where soil gathers: the gully's mouth, the bulge's
					# foot, the north end; thin elsewhere.
					var m := _gully_at(MOUTH_AT)
					var gather := maxf(exp(-p.distance_to(m)/90.0),0.25)
					if rng.randf() > gather: continue
				"gully":
					var t := rng.randf_range(0.12,1.0)
					var c := _gully_at(t)
					var side := (GULLY_B-GULLY_A).orthogonal().normalized()
					p = c+side*rng.randfn(0.0,0.3)*GULLY_W*(0.7+0.5*t)
				"ledge":
					var row: Array = LEDGES[rng.randi_range(0,LEDGES.size()-1)]
					var z := rng.randf_range(row[0],row[1])
					p = Vector2(face_x(z)+rng.randf_range(0.0,40.0),z)
				"top":
					var a := rng.randf()*TAU
					p = POCKET+Vector2(cos(a),sin(a))*POCKET_R*0.6*sqrt(rng.randf())
			if is_rock(p.x,p.y): continue
			# None on the low line (the face's ledges and the top stand high over
			# it) nor in the bay dug under the face.
			if where != "ledge" and where != "top" and on_skim(p): continue
			if dig(p.x,p.y) > 1.0: continue
			if where != "ledge" and normal(p.x,p.y).y < 0.8: continue
			if where == "ledge" and soil(p.x,p.y) < 0.5: continue
			if where == "foot" and parts(p.x,p.y).z > 1.0: continue
			var tall := lerpf(TREE_TALL.x,TREE_TALL.y,pow(rng.randf(),1.3))*size
			if where == "ledge" or where == "top": tall *= 0.6
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": maxf(tall,TREE_TALL.x*0.7), "where": where})
			placed += 1
			if where == "meadow":
				in_grove += 1
				if in_grove >= int(groves[gi][1]) and gi < groves.size()-1:
					gi += 1
					in_grove = 0
	return out
