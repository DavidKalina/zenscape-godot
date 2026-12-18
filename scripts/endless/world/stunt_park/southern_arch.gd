extends RefCounted
## A tilted basalt fin, in metres above sea level. The middle is eroded
## through along local Z. The ravine uses the same formation without reefs.
const Rock = preload("res://scripts/endless/kinds/skylight.gd")

static func build(site: Dictionary) -> Node3D:
	if site.field.isles() == null and site.get("region","") != "split_ridges": return null
	var rock := Rock.new()
	rock.rng.seed = 8362 if site.skin == "ravine" else 4921
	var width := 1.44 if site.skin == "wide" else 1.0
	var height := 1.55 if site.skin == "tall" else 1.0
	if width > 1.0 or height > 1.0:
		rock.rng.seed = int(site.x)*31+int(site.z)
	_span(rock,site.skin,width,height)
	if site.skin == "cave":
		# The long vault lands in the banks. Broken columns carry the
		# exposed corners down to the water on both approaches.
		_stack(rock,Vector2(-50,38),19,61,5)
		_stack(rock,Vector2(-64,45),14,29,4)
		_stack(rock,Vector2(46,51),16,37,-3)
		_stack(rock,Vector2(65,61),15,16,-5)
		_stack(rock,Vector2(-47,-39),18,55,5)
		_stack(rock,Vector2(47,-44),17,41,-4)
		_stack(rock,Vector2(-56,6),23,55,7)
		_stack(rock,Vector2(87,96),24,29,-7)
		_stack(rock,Vector2(115,107),14,11,-2)
		return rock.finish_rock(site)
	# The high western shoulder trails off in steps. The east foot is
	# undercut on both sides, leaving a single narrow pier.
	# Keep the tops of the two supporting stacks buried below the turf.
	_stack(rock,Vector2(-49*width,0),23,53*height,8)
	_stack(rock,Vector2(-69*width,-5),16,24*height,5)
	_stack(rock,Vector2(44*width,1),16,35*height,-4)
	_stack(rock,Vector2(55*width,10),11,15*height,-2)
	if site.skin in ["wide","tall"]:
		# Carry the broken ends down to the surf, outside the flight opening.
		for side: float in [-1.0,1.0]:
			var foot := 51.0*width*side
			var summit := (54.0 if side < 0.0 else 34.0)*height
			for j in 7:
				var dz := (j-3)*5.0
				var reach := 5.0+4.0*sin(j*1.8+side)
				var y := summit*(1.0-0.028*absf(dz))-reach
				rock._column(Vector2(foot+side*reach,dz),-7,y,6.3,Vector2(-side*8,2))
				rock._column(Vector2(foot+side*(reach+8),dz+2),-7,y*0.46,5.4,Vector2(-side*5,-2))
	if site.skin == "":
		_stack(rock,Vector2(154,-52),31,29,-12)
		_stack(rock,Vector2(-208,82),23,14,7)
	return rock.finish_rock(site)

static func _stack(rock: Rock, at: Vector2, radius: float, height: float, tilt: float) -> void:
	for i in 29:
		var t := sqrt(i/29.0)
		var p := Vector2.from_angle(i*2.4)*t*radius
		var h := height*(1.0-0.83*t*t)*rock.rng.randf_range(0.83,1.11)
		var lean := Vector2(tilt*h/height,0)-p*0.19
		rock._column(at+p,-10,h,radius*rock.rng.randf_range(0.26,0.44),lean)

# Mid-section of the vault in metres above the sea, before rock noise.
static func soffit(x: float) -> float:
	return 42.0-0.12*x-0.015*x*x-0.000017*pow(x,4)

static func _span(rock: Rock, skin: String, width: float, height: float) -> void:
	var cave := skin == "cave"
	var row := 17 if cave else 7
	var base := PackedVector3Array()
	var top := PackedVector3Array()
	for i in 41:
		var x := (i-20)*2.5
		# Carry the eastern lip into the hillside past the cut.
		if cave and x > 34.0: x += 0.9*(x-34.0)
		var spine := sin(0.075*x)*3.6
		# Let the lip follow the bend of the span. Full-depth jitter on
		# every cross section made a sawtooth edge along the skyline.
		var half_depth := 10.0+absf(x)*0.11+0.8*sin(0.23*x)+rock.rng.randf_range(-0.32,0.32)
		var rise := soffit(x)
		var ridge := 56.0-0.245*x+3.0*sin(x*0.15)-4.5*smoothstep(39.0,52.0,absf(x))
		if skin in ["wide","tall"]:
			var shoulder := smoothstep(21.0,39.0,absf(x))
			half_depth += shoulder*(2.6*sin(0.47*x)+1.7*cos(0.8*x))
			ridge += shoulder*(5.0+3.0*sin(x*0.39))-22.0*smoothstep(39.0,51.0,absf(x))
		if skin == "ravine": ridge += 12.0*smoothstep(0,38,-x)
		if cave:
			half_depth = 44.0+4.0*sin(0.13*x)+2.0*cos(0.24*x)
			ridge = 68.0-0.09*x+2.8*sin(x*0.09)+8.0*smoothstep(4,32,-x)
			ridge -= 29.0*smoothstep(27,53,-x)+13.0*smoothstep(49,64,x)
		for j in row:
			var t := (2.0*j-row+1)/(row-1)
			var z := spine+t*half_depth
			var floor_y := maxf(-14,rise+3*t*t+rock.rng.randf_range(-1.4,1.4))
			var cap := ridge-4.0*t*t+rock.rng.randf_range(-0.38,0.38)
			if cave:
				floor_y += 3.6*sin(z*0.12+x*0.06)+1.5*cos(x*0.32+z*0.05)
				cap += 2.4*sin(z*0.083+x*0.052)-5.0*t*t
			base.append(Vector3(x*width,floor_y*height,z))
			top.append(Vector3(x*width,cap*height,z))
	# Share the light across the grassy ridge, stopping at the rock edge.
	var up := PackedVector3Array()
	for i in 41:
		for j in row:
			var k := i*row+j
			var along := top[mini(i+1,40)*row+j]-top[maxi(i-1,0)*row+j]
			var across := top[k+mini(1,row-1-j)]-top[k-mini(1,j)]
			up.append(across.cross(along).normalized())
	for i in range(1,41):
		for j in range(1,row):
			var a := i*row+j-row-1
			var b := a+row
			rock._turf(top,up,a,b,b+1,a+1)
			rock._quad(base[a],base[a+1],base[b+1],base[b])
			rock._cell(base[a],base[b],base[b+1],base[a+1],top[a],top[b],top[b+1],top[a+1])
			var prev := a-row if i>1 else a
			var next := b+row if i<40 else b
			if j==1: rock._rim(base,top,prev,a,b,next)
			if j==row-1: rock._rim(base,top,next+1,b+1,a+1,prev+1)
			if i==1: rock._quad(base[a+1],base[a],top[a],top[a+1])
			if i==40: rock._quad(base[b],base[b+1],top[b+1],top[b])
