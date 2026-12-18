extends RefCounted
## Local -Z faces the sheer end. Keep the crown and the long approach
## down the spine smooth enough to set the wheels down in either direction.
static func reach() -> Rect2:
	return Rect2(-380,-240,650,1160)

static func terrace(x: float, z: float) -> Vector2:
	var rib := sin(0.031*z+0.008*x)+0.48*sin(0.079*z-0.014*x)
	var fault := 175.0-x+4.0*sin(z*0.025)+2.0*sin(z*0.097)
	var shoulder := x+266.0+35.0*rib-0.00048*(z-291.0)*(z-291.0)
	var nose := z+159.0+0.18*x-0.00069*x*x+7.0*sin(x*0.048)
	var tail := 815.0-z-0.003*x*x+29.0*sin(0.039*x)
	var edge := minf(minf(fault,shoulder),minf(nose,tail))
	edge += 2.3*sin(0.19*x+0.071*z)+1.8*sin(0.17*z-0.15*x)
	if edge <= -71.0: return Vector2.ZERO
	# A submerged shelf keeps the cliff foot out of the deep-ocean LOD.
	if edge < 0.0: return Vector2(smoothstep(-71.0,-16.0,edge),-7.0+0.52*edge)
	var run := maxf(0.0,z-66.0)
	var side := smoothstep(49.0,201.0,absf(x))
	var top := 190.0-0.262*run*smoothstep(0.0,130.0,run)
	var fold := 8.0*sin(x*0.041+z*0.018)*cos(z*0.024-x*0.015)+5.0*rib+0.17*x
	top += side*fold+minf(run*0.025,1.0)*3.0*sin(0.026*z+0.014*x)
	# Ease the windward brow without breaking the landing surface.
	top -= 0.0028*pow(maxf(0.0,-z-68.0),2)
	var wall := 16.0+smoothstep(28.0,205.0,-x)*(22.0+8.0*rib)
	var t := clampf(edge/wall,0.0,1.0)
	var h := lerpf(-7.0,top,t)
	var ledge := (h+rib*3.0)/12.0
	h += 6.5*(smoothstep(0.2,0.8,fposmod(ledge,1.0))-fposmod(ledge,1.0))*(1.0-t)
	return Vector2(1.0,h)
