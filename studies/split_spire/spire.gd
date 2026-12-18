extends RefCounted
## Metres above the sea. The two halves share a fault along Z, open at
## both ends. Terrain, wheels and grass all sample this same surface.
const SUMMIT := Vector2(-226,-202)
const CREST := 419.0

static func reach() -> Rect2:
	return Rect2(-1510,-712,2440,1400)

static func terrace(x: float,z: float) -> Vector2:
	var west := x < 0
	var d := absf(x)
	var fold := 0.63*sin(0.028*z+0.008*x)+0.37*sin(0.056*z-0.009*x)
	var fault := d-38.0-0.00019*(z+66)*(z+66)+6.0*fold
	var shore: float
	var front: float
	if west:
		# A long low tail to the west. The wall steps back near the south
		# entrance, leaving the ends of the three tilted fins exposed.
		fault -= 0.0019*pow(maxf(0.0,z-113.0),2)
		front = 510.0-z-0.00062*(d-622)*(d-622)
		shore = minf(front,minf(1390.0-d-0.0019*(z-110)*(z-110),z+580.0-0.00040*(d-260)*(d-260)))
	else:
		front = 366.0-z-0.00096*(d-185)*(d-185)
		shore = minf(front,minf(794.0-d-0.0015*(z+108)*(z+108),z+505.0-0.00069*(d-158)*(d-158)))
	shore += 19.0*sin(x*0.023+z*0.017)+10.0*fold+7.0*sin(x*0.068-z*0.053)
	var joint := 2.6*sin(0.27*x+0.13*z)+2.0*cos(0.17*x-0.25*z)
	var edge := minf(shore,fault)+joint
	if edge < -86.0: return Vector2.ZERO
	if edge < 0.0: return Vector2(smoothstep(-86.0,-34.0,edge),-2.6+0.195*edge)
	var cap: float
	if west:
		# The climb eases out into a level strip beside the arcade.
		var run := (d-222.0)*0.274+(z+202.0)*0.17
		cap = CREST-run-0.31*maxf(0.0,-z-276.0)
		cap += 5.0*sin(x*0.011+z*0.021)+3.0*fold
		cap -= 18.0*smoothstep(48.0,190.0,z+0.17*(d-354))
		cap -= 21.0*smoothstep(257.0,385.0,z+0.17*(d-355))
		cap = maxf(cap,19.0+6.0*fold)
		var strip := maxf(absf(x-SUMMIT.x)-66.0,absf(z-SUMMIT.y)-123.0)
		cap = lerpf(CREST,cap,smoothstep(0.0,227.0,strip))
		cap += 26.0*(1.0-smoothstep(48.0,159.0,d))
	else:
		cap = 349.0-0.395*(d-57.0)-0.156*(z+210.0)
		cap -= 0.30*maxf(0.0,-z-272.0)
		cap += 3.0*fold+4.0*sin(x*0.012-z*0.027)
		cap = maxf(18.0,cap)
	# Narrow fluted walls in the channel, broad broken buttresses outside.
	var width := 23.0+6.0*fold if fault<shore else 56.0+18.0*fold+8.0*sin(x*0.125)
	var t := clampf(edge/width,0.0,1.0)
	var stair := fposmod((t+0.035*fold)*5.0,1.0)
	t += (smoothstep(0.25,0.72,stair)-stair)*0.14*smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.85,1.0,t))
	return Vector2(1.0,lerpf(-2.6,cap,t))
