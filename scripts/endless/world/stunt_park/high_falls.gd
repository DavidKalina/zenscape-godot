extends RefCounted
## The ridge above the tidal inlet north of Hidden Valley. Heights are
## metres above the sea. Keep the surface in sync with western_isles.h.
const Ridge = preload("res://scripts/endless/world/stunt_park/western_isles.gd")
const BOUNDS := Rect2(3330,1980,1120,700)
const LIP := Vector2(3930,2320)
const DROP := 156.0
const OUT := Vector3(-1,0,2)
const TARN := Rect2(3880,2210,142,148)
const FLOW := Vector2(-1.2,2.4)

# The spring widens into a tarn before spilling over the ridge.
static func half_width(t: float) -> float:
	return (15.0+13.0*smoothstep(8.0,47.0,-t))*smoothstep(-92.0,-62.0,t)

static func channel(x: float,z: float) -> Vector2:
	var u := x-LIP.x
	var v := z-LIP.y
	var t := (2.0*v-u)/sqrt(5.0)
	return Vector2((2.0*u+v)/sqrt(5.0),half_width(t) if t <= 0.0 else 0.0)

# The meadow curves down to the basin and the tide runs out to the east.
static func axis(x: float) -> float:
	return 2391.0+46.0*sin((x-3400.0)*0.0106)+28.0*smoothstep(3690.0,3900.0,x)-50.0*smoothstep(3940.0,4180.0,x)

static func surface(land: Vector2,x: float,z: float,broad: float,fold: float,fine: float) -> Vector2:
	var u := x-LIP.x
	var v := z-LIP.y
	var side := z-axis(x)
	var edge := 1.0-pow((u+40.0)/490.0,2.0)-pow((v-8.0)/283.0,2.0)
	var shore := 188.0*edge+31.0*broad+13.0*fold+4.0*fine
	if shore <= -48.0: return land
	var noise := 7.0*broad+3.7*fold+0.65*fine
	var q := absf(side)+noise
	var downhill := 1.0-smoothstep(3460.0,3860.0,x)
	var h := 6.0+23.0*downhill+0.52*noise+smoothstep(12.0,85.0,q)*12.0
	# Lower ledges and rock outcrops enclose the grass without shading it all.
	var k := side+noise+8.0*sin(u*0.031)
	var shelf := smoothstep(44.0,126.0,q)
	h += shelf*(28.0+18.0*sin(0.024*u+0.012*v)+noise)
	var fin := Ridge._fin(k+97.0,u+309.0,58.0,111.0,90.0)
	fin = maxf(fin,Ridge._fin(k-96.0,u+224.0,55.0,86.0,63.0))
	fin = maxf(fin,Ridge._fin(k-117.0,u-74.0,72.0,102.0,86.0))
	fin = maxf(fin,Ridge._fin(k+126.0,u-235.0,59.0,99.0,89.0))
	h += fin
	# A sea-level plunge pool tapering to a narrow, open sound.
	var pool := sqrt(pow(u+19.0,2.0)+pow((v-44.0)*1.24,2.0))-91.0
	var sound := maxf(-u,absf(side)-24.0-0.12*maxf(0.0,u-225.0))
	var bank := minf(pool,sound)+noise*0.67
	h = lerpf(-13.0,h,smoothstep(-22.0,18.0,bank))
	# Local axes across and out from the southwest-facing cliff. A low
	# saddle in the crest feeds the fall between two tilted buttresses.
	var s := (2.0*u+v)/sqrt(5.0)
	var t := (2.0*v-u)/sqrt(5.0)
	var outside := smoothstep(17.0,66.0,absf(s))
	var face := t+outside*(0.64*maxf(0.0,s-20.0)+noise*1.7+9.0*sin(s*0.053))
	var cap := DROP+outside*(12.0+noise*2.0+14.0*cos(0.042*s))
	cap += Ridge._fin(s+62.0+fold*7.0,t+53.0,43.0,86.0,55.0)
	cap += Ridge._fin(s-91.0+fold*7.0,t+94.0,61.0,87.0,83.0)
	cap += Ridge._fin(s+133.0,t+103.0,35.0,67.0,35.0)
	var width := half_width(t)
	var rim := absf(s)-width
	var bed := DROP-2.5*smoothstep(0.0,4.0,-rim)+3.7*smoothstep(0.0,9.0,rim)
	cap = lerpf(bed,cap,smoothstep(0.0,16.0,rim))
	var crest := 1.0-smoothstep(0.0,6.0+outside*43.0,face)
	crest *= (1.0-smoothstep(104.0,225.0,absf(s)+noise))*smoothstep(-228.0,-95.0,t+noise)
	h = lerpf(h,cap,crest)
	h = lerpf(-28.0,h,smoothstep(-14.0,45.0,shore))
	var grass := (1.0-smoothstep(3.0,25.0,fin))*(1.0-0.82*crest)
	grass *= 1.0-crest*(1.0-smoothstep(0.0,4.0,rim))
	if h <= land.x: return land
	return Vector2(h,grass)

static func woods(x: float,z: float,up: float) -> float:
	var d := absf(z-axis(x))
	var grove := sin(x*0.045+z*0.021)+0.69*cos(z*0.071-x*0.028)+0.28*cos(0.28*x)
	var stand := smoothstep(23.0,43.0,d)*(1.0-smoothstep(84.0,132.0,d))
	stand *= 1.0-smoothstep(310.0,443.0,absf(x-3890.0))
	if z < 2338.0 and x > 3770.0 and x < 4110.0: return 0.0
	return stand*smoothstep(-0.68,0.96,grove)*smoothstep(0.61,0.89,up)
