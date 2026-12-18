extends RefCounted
## A shallow crescent facing the sound, deepening beyond the breakers.
static func reach() -> Rect2:
	return Rect2(-336,-638,705,1280)

static func terrace(x: float,z: float) -> Vector2:
	var bend := 0.5*sin(z*0.027)+0.3*sin(z*0.089+x*0.061)+0.2*cos(x*0.17-z*0.123)
	var beach := Vector2(x+358,z*0.85).length()-435.0+6.0*bend
	var outside := 460.0-Vector2(x+172,z*0.83).length()+32.0*bend
	var end := x+200.0+23.0*sin(z*0.19)+28.0*bend
	var edge := minf(beach,minf(outside,end))
	if edge < -211.0: return Vector2.ZERO
	var bluff := smoothstep(260.0,357.0,absf(z)+28.0*bend)
	if edge < 0.0:
		var depth := -edge*(0.024+0.38*bluff)
		return Vector2(smoothstep(-211.0,-166.0,edge)*smoothstep(-73.0,-51.0,minf(outside,end)),-depth)
	var grass := 33.0+15.0*sin(z*0.021+x*0.008)+8.0*bend+bluff*(65.0-0.16*absf(x))
	var high := grass*smoothstep(0.0,27.0,minf(outside,end))
	var sand := minf(3.0,beach*0.052)
	return Vector2(1.0,lerpf(sand,high,maxf(bluff,smoothstep(56.0,126.0,beach+6.0*bend))))
