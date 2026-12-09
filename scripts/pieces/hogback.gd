extends RefCounted
## A greybox piece of land: a hogback, a small range of tilted slabs standing
## in a row across open meadow, overlapping at their ends. Every slab leans
## the same way: a long grassy back slope down to the north (-z), a steep bare
## face to the south (+z). Each slab's crest rises to a point toward one end,
## so the skyline is a row of uneven teeth. Two ways through: a gap at ground
## level between two slabs, and a notch cut through a saddle half-way up.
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
##  the point, 0.6 a full curve), thickness (the bare face's height, a share
##  of the point's; under it the apron runs on down to the meadow), tail (the
##  crest's height at the long side's end, a share of the point's; the slab
##  is broken off there in a steep end, mostly hidden in its neighbour)]
const SLABS := [
	[-905.0, 320.0, 128.0, 0.72, -20.0, 0.30, 0.60, 0.15],
	[-710.0, 395.0, 192.0, 0.84, 24.0, 0.12, 0.50, 0.40],
	[-165.0, 360.0, 150.0, 0.22, -16.0, 0.45, 0.66, 0.45],
	[20.0, 300.0, 200.0, 0.64, 30.0, 0.25, 0.60, 0.50],
	[160.0, 385.0, 170.0, 0.56, -28.0, 0.30, 0.56, 0.60],
	[440.0, 300.0, 145.0, 0.66, 14.0, 0.40, 0.62, 0.40],
	[610.0, 310.0, 122.0, 0.42, -4.0, 0.15, 0.72, 0.18],
]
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
const RAGGED := 0.05
## The face's flutes: chutes cut back into it and ribs standing out, up to
## FLUTE m deep (none at the crest, full FLUTE_DOWN m below it).
const FLUTE := 11.0
const FLUTE_DOWN := 45.0
## The apron under the bare face (scree and grass), at APRON_DEG degrees.
const APRON_DEG := 38.0
## The low ridge the slabs stand on (the softer beds): its height (m), the
## same lean but an apron-steep face; none in the ground gap or past the
## ends. BASE_WAVE: how much its height wanders (share).
const BASE_H := 52.0
const BASE_WAVE := 0.3
## The ground gap: between these two u (m), nothing stands.
const GAP := Vector2(-315.0,-165.0)
## How far (m) out from the spine the range can reach, toward the back and
## toward the face (the box `rise` is 0 outside).
const REACH_BACK := 370.0
const REACH_FACE := 225.0
## The plan's bow: how far (m) the ends swing toward the face, and the half
## length the bow is measured over.
const BOW := 95.0
const HALF := 900.0
## The notch: along the range (m), its width at the floor (m), its floor's
## height over the meadow (m) and its walls' angle (degrees).
const NOTCH_U := 72.0
const NOTCH_W := 60.0
const NOTCH_FLOOR := 56.0
const NOTCH_WALL_DEG := 74.0
## How far (m) past the notch's walls the land behind it is kept clear of trees.
const NOTCH_CLEAR := 30.0
## The bedding: the slabs' layers, a band every BED m deep (the study darkens
## every other band on the faces).
const BED := 26.0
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
const TREE_TALL := Vector2(11.0,20.0)
const TREE_SEED := 41

## The slopes of the angles above (kept, not worked out on every call).
static var _TAN_BACK := tan(deg_to_rad(BACK_DEG))
static var _TAN_FACE := tan(deg_to_rad(FACE_DEG))
static var _TAN_NOTCH := tan(deg_to_rad(NOTCH_WALL_DEG))
static var _TAN_APRON := tan(deg_to_rad(APRON_DEG))
static var _TAN_END := tan(deg_to_rad(END_DEG))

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
		var cut := minf(s,1.0-s)*float(row[1])*_TAN_END
		# A smooth min (4 m): the broken edge a little round.
		var g := clampf(0.5+0.5*(cut-h)/4.0,0.0,1.0)
		h = lerpf(cut,h,g)-4.0*g*(1.0-g)
	else:
		h = float(row[2])*t*(1.0+SHORT_FULL*(1.0-t))
	# Ragged: a little unevenness along the crest, not at the ends.
	h *= 1.0+RAGGED*t*(sin(u*0.043+i*1.7)+0.6*sin(u*0.117+i*2.3)+0.35*sin(u*0.31+i))
	return h

## The face's flutes at u (m pushed back; below 0 a rib standing out).
static func flute(i: int, u: float) -> float:
	var a := pow(0.5+0.5*sin(u*0.071+i*2.1),4.0)
	var b := pow(0.5+0.5*sin(u*0.163+i*0.9),6.0)
	var rib := pow(0.5+0.5*sin(u*0.047+i*1.3+1.0),8.0)
	return FLUTE*(a+0.7*b-0.5*rib)

## Slab i's height over the meadow at (u, v), before the notch and fillet
## (negative off it).
static func slab(i: int, u: float, v: float) -> float:
	var d := v-float(SLABS[i][4])
	# The ends broken unevenly: each bed (by its depth d across the range)
	# reaches a little further or stops a little short.
	var c := crest(i,u,ENDS*(sin(d*0.083+i*1.9)+0.5*sin(d*0.21+i)))
	if c <= 0.0: return -1.0
	var back := c+d*_TAN_BACK
	var face := c-d*_TAN_FACE
	if d > 0.0:
		# Fluted below the crest; an apron of scree at the foot.
		face -= flute(i,u)*_TAN_FACE*smoothstep(0.0,FLUTE_DOWN,d*_TAN_FACE)
		var top := c-float(SLABS[i][6])*float(SLABS[i][2])
		var foot := (c-top)/_TAN_FACE
		face = maxf(face,top-(d-foot)*_TAN_APRON)
	# A smooth min: the crest a little round.
	var g := clampf(0.5+0.5*(face-back)/CREST_ROUND,0.0,1.0)
	return lerpf(face,back,g)-CREST_ROUND*g*(1.0-g)

## The low ridge under the slabs at (u, v): its height (negative off it).
static func base(u: float, v: float) -> float:
	var e := smoothstep(-HALF+10.0,-HALF+150.0,u)*smoothstep(HALF+5.0,HALF-130.0,u)
	e *= 1.0-smoothstep(GAP.x-50.0,GAP.x,u)*smoothstep(GAP.y+50.0,GAP.y,u)
	if e <= 0.0: return -1.0
	var b := BASE_H*e*(1.0+BASE_WAVE*sin(u*0.0061+0.5)+0.4*BASE_WAVE*sin(u*0.019+2.0))
	return minf(b+v*_TAN_BACK,b-v*_TAN_APRON)

## The range's height over the meadow at (u, v) and the slab that makes it
## (-2 the low ridge under them).
static func _range(u: float, v: float) -> Vector2:
	var best := base(u,v)
	var who := -2 if best > 0.0 else -1
	best = maxf(best,0.0)
	for i in SLABS.size():
		var row: Array = SLABS[i]
		if u <= float(row[0]) or u >= float(row[0])+float(row[1]): continue
		var h := slab(i,u,v)
		if h > best:
			best = h
			who = i
	if who == -1: return Vector2(0.0,-1.0)
	# The notch: a slot through the range, flat-floored, steep-walled.
	var off := absf(u-NOTCH_U)-NOTCH_W*0.5
	var cap := NOTCH_FLOOR+maxf(off,0.0)*_TAN_NOTCH
	if cap < best:
		# Round the floor's edges a little (smooth min, 3 m).
		var g := clampf(0.5+0.5*(cap-best)/3.0,0.0,1.0)
		best = lerpf(cap,best,g)-3.0*g*(1.0-g)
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
	return ROLL*(sin(x*0.0041+0.6)*sin(z*0.0053+1.3)+0.5*sin((x-z)*0.0097+2.0))+0.3*sin(x*0.031)*sin(z*0.027)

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
	if r.y < 0.0 or r.x < 1.0: return 0.0
	var i := int(r.y)
	var d := f.y-float(SLABS[i][4])
	var top := crest(i,f.x)-float(SLABS[i][6])*float(SLABS[i][2])-FOOT
	return smoothstep(-3.0,4.0,d)*smoothstep(top-4.0,top+6.0,r.x)

## How deep (m) under its slab's top bed the surface at (x, z) lies, for the
## layers (0 on the back slope; deeper down the face). -1 off the slabs.
static func bed_depth(x: float, z: float) -> float:
	var f := frame(x,z)
	if f.y < -REACH_BACK or f.y > REACH_FACE or absf(x) > HALF+30.0: return -1.0
	var r := _range(f.x,f.y)
	if r.y < 0.0: return -1.0
	var i := int(r.y)
	var d := f.y-float(SLABS[i][4])
	# The top bed: the back slope's plane through the slab's highest point.
	var top := float(SLABS[i][2])+d*_TAN_BACK
	return maxf(top-r.x,0.0)

## The ground gap's middle (x, z) and the notch's (x, z, floor y), for the
## study's start and checks.
static func gap_middle() -> Vector2:
	var a: Array = SLABS[1]
	var b: Array = SLABS[2]
	var x := (float(a[0])+float(a[1])+float(b[0]))*0.5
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
		while placed < int(want[where]) and tries < int(want[where])*40:
			tries += 1
			var x := 0.0
			var z := 0.0
			match where:
				"face":
					x = rng.randf_range(-HALF-MEADOW_ENDS*0.8,HALF+MEADOW_ENDS*0.8)
					z = spine_z(x)+rng.randf_range(160.0,MEADOW_FACE*0.9)
				"back":
					x = rng.randf_range(-HALF-MEADOW_ENDS*0.8,HALF+MEADOW_ENDS*0.8)
					z = spine_z(x)-rng.randf_range(380.0,MEADOW_BACK*0.9)
				"slope":
					x = rng.randf_range(-HALF,HALF)
					z = spine_z(x)-rng.randf_range(10.0,330.0)
			var r := rise(x,z)
			if where == "slope" and r < 6.0: continue
			if where != "slope" and r > 0.5: continue
			if is_rock(x,z) or tint(x,z) > 0.05: continue
			# None behind the notch, so it shows from the start as a slot of sky.
			if z < spine_z(x) and absf(x-NOTCH_U) < NOTCH_W*0.5+NOTCH_CLEAR: continue
			# Clumped: the meadow's trees thin out near the start's line of
			# sight to the two ways through.
			var p := Vector2(x,z)
			var near := false
			for t: Dictionary in out:
				var at: Vector3 = t.at
				if Vector2(at.x,at.z).distance_squared_to(p) < 22.0*22.0:
					near = true
					break
			if near: continue
			var tall := rng.randf_range(TREE_TALL.x,TREE_TALL.y)*(0.8 if where == "slope" else 1.0)
			out.append({"at": Vector3(x,height(x,z),z), "tall": tall})
			placed += 1
	return out
