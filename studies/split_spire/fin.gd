extends RefCounted
## Broken blades of the same tilted stratum. The local origin is the
## high tip. Back towards +Z the turf widens, falls and runs into the sea.
static func reach() -> Rect2:
	return Rect2(-192,-84,384,744)

static func terrace(x: float,z: float) -> Vector2:
	var flutes := 4.0*sin(0.129*x+0.055*z)+2.5*sin(0.19*z-0.23*x)
	var rib := 7.5*cos(z*0.053)+4.0*sin(z*0.082+0.013*x)
	var width := 76.0+0.11*z-0.00048*(z-102.0)*(z-102.0)
	var nose := z+21.0-0.35*x-0.003*x*x
	var edge := minf(nose,minf(565-z,width-absf(x+rib)))+flutes
	if edge <= -50.0: return Vector2.ZERO
	if edge < 0.0: return Vector2(smoothstep(-50.0,-17.0,edge),-2.2+edge*0.33)
	var top := 258.0-0.45*z-0.16*x+0.62*rib+4.5*sin(x*0.05-z*0.021)
	var lip := clampf(edge/(25.0+rib*0.5),0.0,1.0)
	return Vector2(1.0,lerpf(-2.2,maxf(2.0,top),lip))
