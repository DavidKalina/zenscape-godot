extends RefCounted
## Double Flight. Distances are east along the shoulder and south across it.
## Heights here are relative to the Strand's sea, not world Y.
const CREST := Vector2(3800,5040)
const START := CREST - Vector2(150,0)
const CAMP := CREST+Vector2(490,-23)
const LANDING := 16.0

static func surface(bay: Vector2, x: float, z: float, broad: float, fold: float, rough: float) -> Vector2:
	var v := x-CREST.x
	var u := z-CREST.y
	if v < -370 or v > 755 or u < -220 or u > 380: return bay
	# The outer cliff hugs the crest. The inner hillside opens out into
	# low dunes past the last pair of piers.
	var inland := smoothstep(-25.0,70.0,u)
	var coast := 73.0 + 17.0*sin(v*0.031) + 13.0*broad + 7.0*fold
	var wide := smoothstep(85.0,245.0,v)*(1.0-smoothstep(330.0,475.0,v))
	var width := coast + 37.0*wide + inland*92.0
	var edge := absf(u) - width + 1.6*rough
	var toe := v-646.0+0.006*u*u+22.0*broad+10.0*fold
	var back := -v-216.0+0.002*u*u
	var blend := smoothstep(-6.0,53.0+inland*46.0,edge)
	blend = maxf(blend,smoothstep(-8.0,71.0,toe))
	blend = maxf(blend,smoothstep(0.0,128.0,back))
	if blend >= 1.0: return bay
	# A rounded brow leads into a steady descent, easing to a flat
	# landing meadow for the last 150 metres.
	var grade := 72.0 - 0.12*maxf(v,0.0)
	grade -= 0.00021*pow(minf(v,0.0),2.0)
	var side := smoothstep(22.0,95.0,absf(u))
	var rolls := 4.2*broad + 2.0*fold + 0.31*rough
	grade += rolls*(0.23+side) + side*(inland*18.0-3.5)
	var strip := maxf(absf(v-519.0)-74.0,absf(u)-19.0)
	var flat := 1.0-smoothstep(0.0,49.0,strip)
	var y := lerpf(maxf(grade,LANDING+rolls-0.035*maxf(0.0,v-480)),LANDING,flat)
	# Pale sand wraps the end of the spit.
	var beach := smoothstep(-25.0,7.0,toe+fold*6.0)
	y = lerpf(y,1.75+0.28*fold,beach)
	return Vector2(y,1.0-beach).lerp(bay,blend)
