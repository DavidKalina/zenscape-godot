extends RefCounted
## A greybox piece of land: a granite dome standing alone in a meadow. A
## smooth rounded mass, longer (north-south, along z) than wide, its high
## point off-centre toward the east, where one side is sheared off into a
## single near-vertical face (slightly concave in plan) with a talus apron at
## its foot. The other sides are smooth slabs that steepen toward the ground,
## ringed by a few faint exfoliation shells (low steps). A bald top to land
## on. A smaller shoulder dome to the west, joined by a grassy saddle.
##
## Pure functions of local (x, z) and the constants below: `height`, `rise`,
## `reach`, `is_rock`, `tint` and `trees` read no scene state, so a later
## round can stamp the piece into a map. studies/piece_dome.gd builds and
## flies it. Every size is a first guess, to retune here.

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
## The bald top: flat out to this radius (m) from the high point.
const TOP_FLAT := 42.0
const TOE := 10.0
## How much the slabs' run wanders round the dome (share of the run).
const SLAB_WOBBLE := 0.025
## The shells: at these shares of the run out from the high point, a low
## step STEP_H m high: a bench SHELL_BENCH m wide rising to a lip, then a
## drop over SHELL_DROP m. SHELL_WANDER: how far each wanders (share).
const SHELLS := [0.47, 0.66, 0.83]
const SHELL_H := 4.0
const SHELL_BENCH := 26.0
const SHELL_DROP := 4.0
const SHELL_WANDER := 0.025
## How much of the way round each shell runs: -1 all of it, 0 half.
const SHELL_ARC := -0.45
## The face: its line's x east of the high point at its ends, bowed in
## (toward the dome) FACE_BOW m at its middle over FACE_HALF m north and
## south of it, wandering FLUTE m. It falls sheer, FACE_RUN m out per m of
## height (0.075: about 86 degrees), its lip and foot rounded by LIP (0..1).
const FACE_OFF := 90.0
const FACE_BOW := 22.0
const FACE_HALF := 380.0
const FLUTE := 5.0
const FACE_RUN := 0.075
const LIP := 0.35
## The talus apron at the face's foot: its height there as a share of the
## face's top, and how far out it runs (m, where the face is tallest).
const TALUS_SHARE := 0.16
const TALUS_RUN := 95.0
## The shoulder dome: its middle, height and run (round), its profile.
const SHOULDER := Vector2(-430.0,70.0)
const SHOULDER_H := 108.0
const SHOULDER_RUN := 175.0
const SHOULDER_POW := 2.2
## The saddle between them: its height (m), half-width (m), and the share of
## the line between the two highs it runs along (from the shoulder's end).
const SADDLE_H := 52.0
const SADDLE_W := 95.0
const SADDLE_SPAN := Vector2(0.15,0.75)
## Where the parts meet, the seam is rounded over this many m.
const BLEND := 18.0
## Bare granite from this height (m) up the domes (grass below it, eased in
## over GRANITE_EASE m), and on the saddle from SADDLE_ROCK m over it.
const GRANITE_FROM := 14.0
const GRANITE_EASE := 10.0
## Bare scree on the talus from this height (m) up; grass below.
const TALUS_ROCK := 9.0
## The meadow: its roll (m), and its rim: from MEADOW_R m out it rises
## RIM_RISE m over RIM_RUN m (a shallow bowl that hides the land's edge).
const MEADOW_ROLL := 1.6
const MEADOW_R := 1500.0
const RIM_RUN := 500.0
const RIM_RISE := 70.0
## Trees: scattered over the meadow in groves, on the saddle, on the lowest
## slopes and on the talus; their heights (m).
const TREES_MEADOW := 420
const TREES_SADDLE := 26
const TREES_FOOT := 30
const TREE_TALL := Vector2(11.0,20.0)
const TREE_SEED := 31

## --- The parts -----------------------------------------------------------

## The main dome's slabs (shells and all) at (x, z), as if the face were not
## there.
static func _slabs(x: float, z: float) -> float:
	var dx := x-TOP.x
	var dz := z-TOP.y
	var ex := dx/(BACK_RUN if dx < 0.0 else FRONT_RUN)
	var ez := dz/(NORTH_RUN if dz < 0.0 else SOUTH_RUN)
	var r2 := ex*ex+ez*ez
	if r2 >= 1.3: return 0.0
	var r := sqrt(r2)
	# Each side's profile, blended round by direction.
	var p := POW_FRONT
	if r > 0.0:
		var wx := ex*ex/r2
		p = (POW_BACK if ex < 0.0 else POW_FRONT)*wx+(POW_NORTH if ez < 0.0 else POW_SOUTH)*(1.0-wx)
	r *= 1.0+SLAB_WOBBLE*sin(x*0.0137+0.6)*sin(z*0.0109+1.7)
	# The bald top: flat out to TOP_FLAT.
	var flat := TOP_FLAT/(BACK_RUN+SOUTH_RUN)*2.0
	var rr := maxf(r-flat,0.0)/(1.0-flat)
	var h := DOME_H*(1.0-pow(rr,p))
	# The shells: a bench rising to a lip, then a drop.
	var run := (BACK_RUN+SOUTH_RUN)*0.5
	var bench := SHELL_BENCH/run
	var drop := SHELL_DROP/run
	for i in SHELLS.size():
		var s: float = SHELLS[i]+SHELL_WANDER*sin(x*0.009+i*2.1)*sin(z*0.0071+i*1.3)
		if r > s-bench and r < s+drop:
			# Each shell runs only part of the way round, fading out at its
			# ends.
			var round_share := smoothstep(SHELL_ARC,SHELL_ARC+0.5,sin(atan2(z-TOP.y,x-TOP.x)+i*2.4+0.8))
			if round_share <= 0.0: continue
			var up := (r-s+bench)/bench
			if r <= s: h += SHELL_H*round_share*up*up
			else:
				var k := (r-s)/drop
				h += SHELL_H*round_share*(1.0-k*k*(3.0-2.0*k))
	return _soft_floor(h,TOE)

## The face line's x at z.
static func face_x(z: float) -> float:
	var t := clampf((z-TOP.y)/FACE_HALF,-1.0,1.0)
	return TOP.x+FACE_OFF-FACE_BOW*(1.0-t*t)+FLUTE*(sin(z*0.021+1.1)+0.45*sin(z*0.057+0.3))

## The face's top over the ground at z (0 past its ends), and the talus's
## height at its foot.
static func face_top(z: float) -> float:
	return _slabs(face_x(z),z)

static func face_foot(z: float) -> float:
	return face_top(z)*TALUS_SHARE

## The main dome at (x, z): the slabs, sheared east of the face line, and
## the talus at its foot. Vector2(rock, talus): the dome's own height and
## the talus's (one of them 0).
static func _main(x: float, z: float) -> Vector2:
	var fx := face_x(z)
	var u := x-fx
	if u <= 0.0: return Vector2(_slabs(x,z),0.0)
	var top := _slabs(fx,z)
	if top <= 0.0: return Vector2.ZERO
	var full := top/DOME_H
	var foot := top*TALUS_SHARE
	var face := maxf(top*FACE_RUN,1.5)
	if u <= face:
		var k := u/face
		# Sheer, the lip rounded over and the foot eased into the talus.
		var s := lerpf(k,k*k*(3.0-2.0*k),LIP)
		return Vector2(lerpf(top,foot,s),0.0)
	var run := TALUS_RUN*sqrt(full)
	var v := clampf((u-face)/run,0.0,1.0)
	var lump := 1.0+0.12*sin(z*0.061+0.4)*sin(u*0.09)
	return Vector2(0.0,foot*pow(1.0-v,1.7)*lump)

## The shoulder dome at (x, z).
static func _shoulder(x: float, z: float) -> float:
	var dx := x-SHOULDER.x
	var dz := z-SHOULDER.y
	var r := sqrt(dx*dx+dz*dz)/SHOULDER_RUN
	if r >= 1.15: return 0.0
	r *= 1.0+SLAB_WOBBLE*sin(x*0.021+2.0)*sin(z*0.017)
	return _soft_floor(SHOULDER_H*(1.0-pow(r,SHOULDER_POW)),TOE)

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

## The parts at (x, z): Vector4(main dome, shoulder, saddle, talus).
static func parts(x: float, z: float) -> Vector4:
	var m := _main(x,z)
	return Vector4(m.x,_shoulder(x,z),_saddle(x,z),m.y)

## Their union: the piece's rise, seams rounded.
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

## --- The study's land ----------------------------------------------------

## The meadow: a faint roll, rising into a rim far out.
static func floor_height(x: float, z: float) -> float:
	var h := MEADOW_ROLL*(sin(x*0.0061+0.7)*sin(z*0.0053+1.9)+0.4*sin((x-z)*0.017))
	var r := sqrt(x*x+z*z)
	if r > MEADOW_R: h += RIM_RISE*smoothstep(MEADOW_R,MEADOW_R+RIM_RUN,r)
	return h

## The land's height at local (x, z).
static func height(x: float, z: float) -> float:
	return floor_height(x,z)+rise(x,z)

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

## Bare rock (granite, or the talus's scree) at (x, z), else grass.
static func is_rock(x: float, z: float) -> bool:
	var p := parts(x,z)
	return tint_of(p) > 0.5 or p.w > TALUS_ROCK

## --- Stamped into a map (scripts/endless/land_pieces.gd) ---------------------

## The piece's rise over the ground it stands on at local (x, z); 0 off it,
## its foot eased to 0 (no step where it meets).
static func rise(x: float, z: float) -> float:
	if x < SHOULDER.x-SHOULDER_RUN*1.1 or x > TOP.x+FACE_OFF+TALUS_RUN+30.0: return 0.0
	if z < TOP.y-NORTH_RUN*1.1 or z > TOP.y+SOUTH_RUN*1.1: return 0.0
	return join(parts(x,z))

## The local box `rise` is 0 outside of.
static func reach() -> Rect2:
	var x0 := SHOULDER.x-SHOULDER_RUN*1.1
	var x1 := TOP.x+FACE_OFF+TALUS_RUN+30.0
	var z0 := TOP.y-NORTH_RUN*1.1
	var z1 := TOP.y+SOUTH_RUN*1.1
	return Rect2(x0,z0,x1-x0,z1-z0)

## --- Trees ---------------------------------------------------------------

## The trees: [{at: Vector3 (base on the ground), tall: m, where: "meadow",
## "saddle" or "foot"}], the same every call. None on rock.
static func trees() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var out: Array = []
	var box := reach().grow(30.0)
	var want := {"meadow": TREES_MEADOW, "saddle": TREES_SADDLE, "foot": TREES_FOOT}
	for where: String in want:
		var placed := 0
		var tries := 0
		while placed < int(want[where]) and tries < int(want[where])*80:
			tries += 1
			var p := Vector2.ZERO
			match where:
				"meadow":
					var a := rng.randf()*TAU
					p = Vector2(cos(a),sin(a))*lerpf(250.0,MEADOW_R+120.0,sqrt(rng.randf()))
					if box.has_point(p) and rise(p.x,p.y) <= 0.0 and rng.randf() < 0.7: continue
					# Groves: thin where the grove field is low.
					var grove := sin(p.x*0.008+0.3)*sin(p.y*0.0095+1.2)+0.5*sin(p.x*0.021-p.y*0.017)
					if grove < 0.1 and rng.randf() < 0.85: continue
				"saddle":
					var t := rng.randf_range(SADDLE_SPAN.x,SADDLE_SPAN.y)
					var ab := TOP-SHOULDER
					var side := Vector2(-ab.y,ab.x).normalized()
					p = SHOULDER+ab*t+side*rng.randf_range(-1.0,1.0)*SADDLE_W*0.8
				"foot":
					p = Vector2(rng.randf_range(box.position.x,box.end.x),rng.randf_range(box.position.y,box.end.y))
					var q := parts(p.x,p.y)
					if maxf(maxf(q.x,q.y),q.w) < 1.0: continue
			var parts_here := parts(p.x,p.y)
			if is_rock(p.x,p.y): continue
			if normal(p.x,p.y).y < 0.8: continue
			if where == "foot" and parts_here.z > 1.0: continue
			var tall := rng.randf_range(TREE_TALL.x,TREE_TALL.y)
			out.append({"at": Vector3(p.x,height(p.x,p.y),p.y), "tall": tall, "where": where})
			placed += 1
	return out
