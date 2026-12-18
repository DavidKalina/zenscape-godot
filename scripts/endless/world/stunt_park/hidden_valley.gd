extends RefCounted
## North of the Strand. X follows the brook east to the hanging lip.
## Terrain heights are metres above the ocean, as in strand.gd.
const Ridge = preload("res://scripts/endless/world/stunt_park/western_isles.gd")
const LIP := 3940.0
const SOURCE := 3150.0
const DROP := 42.0
const BOUNDS := Rect2(2960,3230,1090,535)

static func axis(x: float) -> float:
	return 3506.0+0.104*(x-3440.0)+34.0*sin((x-2970.0)*TAU/590.0)

# Z, half-width and level. Flatten the last reach into the waterfall.
static func brook(x: float) -> Vector3:
	var reach := 1.0-smoothstep(3860.0,LIP,x)
	var bend := 12.0*sin((x-3180.0)*0.029)+4.0*sin((x-3310.0)*0.057)
	var centre := lerpf(axis(LIP),axis(x)+bend,reach)
	var width := 6.4+reach*(1.65*sin(x*0.038)+0.62*sin(x*0.108)+4.5*exp(-pow((x-3460.0)/46.0,2.0)))
	var level := DROP+0.022*(LIP-x)+4.0*(1.0-smoothstep(3260.0,3380.0,x))
	return Vector3(centre,width*smoothstep(SOURCE,SOURCE+20.0,x),level)

static func flow(x: float) -> Vector2:
	return Vector2(2.0,brook(x+1.0).x-brook(x-1.0).x).normalized()*2.7

# A broad grassy floor, staggered shelves and leaning ribs. The lower
# south wall admits light across the bends. Match western_isles.h.
static func surface(land: Vector2,x: float,z: float,broad: float,fold: float,fine: float) -> Vector2:
	var side := z-axis(x)
	var q := absf(side)
	if q >= 184.0: return land
	var mix_in := smoothstep(2960.0,3060.0,x)*(1.0-smoothstep(3970.0,4050.0,x))
	mix_in *= 1.0-smoothstep(98.0,184.0,q)
	if mix_in <= 0.0: return land
	var channel := brook(x)
	var bank := absf(z-channel.x)-channel.y
	var apron := smoothstep(0.0,26.0,bank)
	var terrain := channel.z+(1.12+0.45*fold+0.18*fine)*smoothstep(0.0,6.0,bank)
	terrain += apron*(2.7+2.8*broad+1.25*fold+0.28*fine+0.041*q)
	terrain -= 1.38*smoothstep(0.0,4.8,-bank)
	terrain += 12.0*(1.0-smoothstep(3060.0,3160.0,x))
	# Opposing spurs alternately open and hide the next reach.
	var face := q+10.0*broad+5.0*fold+1.9*fine+11.0*sin(x*0.023+side*0.014)
	var wall := smoothstep(38.0,108.0,face)
	var peak := 0.5+0.5*sin(x*0.017+side*0.019)
	var height := 20.0+18.0*peak+9.0*broad
	if side < 0.0: height += 27.0
	var ribs := 0.0
	if q > 24.0:
		var t := x+side*0.34+6.0*fold+2.0*fine
		if side < 0.0:
			ribs = maxf(Ridge._fin(side+88.0,t-3175.0,35.0,81.0,54.0),Ridge._fin(side+108.0,t-3400.0,39.0,96.0,87.0))
			ribs = maxf(ribs,Ridge._fin(side+71.0,t-3500.0,24.0,49.0,44.0))
			ribs = maxf(ribs,Ridge._fin(side+85.0,t-3745.0,32.0,92.0,82.0))
		else:
			ribs = maxf(Ridge._fin(side-91.0,t-3330.0,35.0,72.0,57.0),Ridge._fin(side-77.0,t-3680.0,24.0,53.0,37.0))
			ribs = maxf(ribs,Ridge._fin(side-95.0,t-3920.0,35.0,73.0,59.0))
	var ledge := smoothstep(69.0,83.0,face+7.0*fold)*(6.0+14.0*peak)
	# Two notches let the sun through from the Strand.
	var notch := 1.0
	if side > 0.0:
		var gap := minf(absf(x-3150.0),absf(x-3520.0))
		notch = 0.13+0.87*smoothstep(35.0,172.0,gap)
	terrain += (height*wall+ledge+ribs)*notch*smoothstep(14.0,34.0,bank)
	# Recess the centre of the lip so the falling sheet clears the rock.
	var edge := x-LIP-smoothstep(8.0,59.0,q)*(19.0+15.0*broad+5.0*fold)
	terrain = lerpf(terrain,-10.0-0.29*maxf(edge,0.0),smoothstep(0.0,6.0+0.16*q,edge))
	var grass := smoothstep(0.2,2.7,bank)*(1.0-smoothstep(0.0,24.0,ribs))
	return land.lerp(Vector2(terrain,grass),mix_in)

# Thin into individual spruce on the valley floor. The brook and the
# open ribbon beside it stay clear even at the two narrowest bends.
static func woods(x: float,z: float,up: float) -> float:
	var side := z-axis(x)
	var dist := absf(side)
	if dist > 132.0 or x < 3030.0 or x > 3920.0: return 0.0
	var patch := sin(x*0.034+side*0.033)+0.62*cos(x*0.072-side*0.061)+0.45*sin(z*0.19)
	var stand := smoothstep(-1.1,0.74,patch)
	stand *= smoothstep(19.0,33.0,dist)*(1.0-smoothstep(60.0,83.0,dist))
	stand *= smoothstep(3030.0,3110.0,x)*(1.0-smoothstep(3840.0,3920.0,x))
	return stand*smoothstep(0.58,0.82,up)
