extends RefCounted
## A tilted basalt fin, in metres above sea level. The middle is eroded
## through along local Z. The ravine uses the same formation without reefs.
const Rock = preload("res://scripts/endless/kinds/skylight.gd")

static func build(site: Dictionary) -> Node3D:
	if site.field.isles() == null: return null
	var ravine: bool = site.skin == "ravine"
	var rock := Rock.new()
	rock.rng.seed = 8362 if ravine else 4921
	var width := 1.44 if site.skin == "wide" else 1.0
	var height := 1.55 if site.skin == "tall" else 1.0
	if width > 1.0 or height > 1.0:
		rock.rng.seed = int(site.x)*31+int(site.z)
	_span(rock,ravine,width,height)
	# The high western shoulder trails off in steps. The east foot is
	# undercut on both sides, leaving a single narrow pier.
	_stack(rock,Vector2(-49*width,0),23,65*height,8)
	_stack(rock,Vector2(-69*width,-5),16,24*height,5)
	_stack(rock,Vector2(44*width,1),16,44*height,-4)
	_stack(rock,Vector2(55*width,10),11,15*height,-2)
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

static func _span(rock: Rock, ravine: bool, width: float, height: float) -> void:
	const ROW := 7
	var base := PackedVector3Array()
	var top := PackedVector3Array()
	for i in 41:
		var x := (i-20)*2.5
		var spine := sin(0.075*x)*3.6
		var half_depth := 10.0+absf(x)*0.11+rock.rng.randf_range(-1.4,1.4)
		var rise := soffit(x)
		var ridge := 56.0-0.245*x+3.0*sin(x*0.15)
		if ravine: ridge += 12.0*smoothstep(0,38,-x)
		for j in ROW:
			var t := (j-3)/3.0
			var z := spine+t*half_depth
			var floor_y := maxf(-14,rise+3*t*t+rock.rng.randf_range(-1.4,1.4))
			var cap := ridge-4.0*t*t+rock.rng.randf_range(-0.7,0.7)
			base.append(Vector3(x*width,floor_y*height,z))
			top.append(Vector3(x*width,cap*height,z))
			rock.roots.append(top[-1])
			if i==0 or j==0: continue
			var a := i*ROW+j-ROW-1
			var b := a+ROW
			rock._quad(top[a],top[b],top[b+1],top[a+1],Rock.TURF)
			rock._quad(base[a],base[a+1],base[b+1],base[b])
			rock._cell(base[a],base[b],base[b+1],base[a+1],top[a],top[b],top[b+1],top[a+1])
			if j==1: rock._quad(base[a],base[b],top[b],top[a])
			if j==ROW-1: rock._quad(base[b+1],base[a+1],top[a+1],top[b+1])
			if i==1: rock._quad(base[a+1],base[a],top[a],top[a+1])
			if i==40: rock._quad(base[b],base[b+1],top[b+1],top[b])
