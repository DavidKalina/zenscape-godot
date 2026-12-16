extends RefCounted
## One old redwood, in metres. Both surfaces share the root and sway axis.
enum Detail { REFERENCE, FLIGHT, DISTANT }
enum Limb { STUB, BOUGH, TWIG }
var _detail: Detail
const HEIGHT := 70.0
const GOLDEN := 2.399963
const Surface = preload("res://shaders/reference_surface.gdshader")
var _rng := RandomNumberGenerator.new()
var _wood_count := 0
var _spray_count := 0
var _wood := SurfaceTool.new()
var _needles := SurfaceTool.new()

func grow(detail := Detail.REFERENCE) -> Array[Mesh]:
	_detail = detail
	_wood_count = 0
	_spray_count = 0
	_rng.seed = 2817
	_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_needles.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bole()
	# A few old branch scars under the living crown.
	for i in 9:
		var h := 9.1+i*2.17+_roll(-0.73,0.8)
		var d := _dir(i*GOLDEN+1.1)
		var foot := _centre(h)+d*(_radius(h)-0.61)
		var joint := foot+d*0.93+Vector3.UP*0.21
		var tip := joint+d*_roll(0.32,1.62)+Vector3.UP*_roll(-0.28,0.72)
		var elbow := joint.lerp(tip,0.43)+d.cross(Vector3.UP)*0.11+Vector3.UP*0.14
		_limb([foot,joint,elbow,tip],[0.64,0.33,0.21,0.13],Limb.STUB)
	_rng.seed = 9341
	var y := 21.0
	var turn := 0.18
	while y < HEIGHT-0.65:
		var t := (y-21.0)/(HEIGHT-21.0)
		var spread := 2.1+10.3*(1.0-pow(t,2.3))
		var skirt := 0.7+0.3*smoothstep(21.0,31.0,y)
		_bough(y,_dir(turn),spread*skirt*_roll(0.73,1.13),t)
		turn += GOLDEN+_roll(-0.36,0.36)
		y += _roll(0.51,1.02)*lerpf(1.4,0.64,t)
	var bark := _material()
	bark.set_shader_parameter("spruce_bark",_detail != Detail.DISTANT)
	bark.set_shader_parameter("spruce_detail_map",preload("res://assets/textures/spruce_bark.png"))
	var leaves := _material()
	leaves.set_shader_parameter("foliage_transmission",0.42)
	leaves.set_shader_parameter("spruce_round",0.12)
	leaves.set_shader_parameter("spruce_needles",_detail != Detail.DISTANT)
	leaves.set_shader_parameter("spruce_detail_map",preload("res://assets/textures/spruce_needles.png"))
	_wood.set_material(bark)
	_needles.set_material(leaves)
	return [_wood.commit(),_needles.commit()]

func _material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Surface
	mat.set_shader_parameter("conifer_sway",true)
	mat.set_shader_parameter("conifer_height",HEIGHT)
	return mat

func _roll(lo: float,hi: float) -> float:
	return _rng.randf_range(lo,hi)

func _dir(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _centre(y: float) -> Vector3:
	return Vector3(0.53*sin(y*0.113)-0.022*y,y,0.39*sin(y*0.16))

func _radius(y: float) -> float:
	return 0.10+2.26*pow(1.0-clampf(y/HEIGHT,0,1),0.72)+1.95*exp(-maxf(y,0)*0.40)

# Rings of raised ridges and warmer narrow fibres, deepening below the flare.
func _bole() -> void:
	const N := 88
	var lines := PackedFloat32Array()
	for i in N: lines.append(_roll(-0.08,0.08))
	var sides: int = [88,44,22][_detail]
	var step: int = [1,2,5][_detail]
	for j in 42:
		var y := -0.42+(HEIGHT+0.42)*pow(j/41.0,1.81)
		var row := _wood_count
		for i in N:
			var fleck := _roll(-0.12,0.12)
			# Keep the same flutes at every resolution, including the foot and tip.
			if j%step != 0 and j != 41: continue
			if _detail == Detail.FLIGHT and i%4 not in [0,3]: continue
			if _detail == Detail.DISTANT and i%8 not in [0,5]: continue
			_wood_count += 1
			var a := TAU*i/N+0.047*sin(y*0.21+i*TAU*3/N)+0.006*y
			var split := (0.5+0.5*cos(i*TAU*11/N+y*0.08))
			var ridge := 0.5+0.5*cos(i*PI+y*0.12)
			var flute := 0.06*ridge+lines[i]+split*(0.055+0.24*exp(-maxf(0,y)*0.26))
			var radial := _dir(a)
			var foot := exp(-maxf(y,0)*1.14)
			var root := pow(split,3.0)*(1.4+1.2*sin(a*5.0+0.23))
			var pos := _centre(y)+radial*(_radius(y)*(0.93+flute)+foot*root)
			var hue := clampf(0.27+0.22*split+0.30*ridge+lines[i]*2.5+fleck,0,1)
			var bark := Color("391c1e").lerp(Color("c4653b"),hue)
			bark = bark.lerp(Color("493524"),(1.0-smoothstep(0,4,y))*0.65)
			_wood.set_color(bark.srgb_to_linear())
			_wood.set_normal((_dir(a+0.39*sin(i*TAU*11/N)+0.09*sin(y*0.45+i))+Vector3.UP*0.13).normalized())
			_wood.add_vertex(pos)
		if row > 0 and _wood_count > row: _join(row-sides,sides)

func _join(start: int,n: int) -> void:
	for i in n:
		var a := start+i
		var b := start+(i+1)%n
		for k in [a,b,a+n,b,b+n,a+n]: _wood.add_index(k)

# Sweep along the branch with a fixed reference axis so the rings do not roll.
func _limb(path: Array,radii: Array,kind: Limb) -> void:
	var n: int = [9,7,4][kind]
	# The original tree uses one random stream for bark and branching.
	# Consume the same bark draws on reduced limbs so the next fork stays put.
	if _detail != Detail.REFERENCE:
		for i in path.size()*n*2: _rng.randf()
		if kind == Limb.TWIG or _detail == Detail.DISTANT:
			if kind != Limb.TWIG or _detail == Detail.FLIGHT:
				_twig(path.front(),path.back(),radii[0])
			return
		n = 4
		if kind == Limb.BOUGH:
			path = [path[0],path[2],path[4],path[6]]
			radii = [radii[0],radii[2],radii[4],radii[6]]
	var first := _wood_count
	_wood_count += path.size()*n
	var across: Vector3 = (path.back()-path.front()).cross(Vector3.UP).normalized()
	for j in path.size():
		var axis: Vector3 = (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		var up := across.cross(axis).normalized()
		for i in n:
			var a := i*TAU/n
			var r := up*cos(a)-across*sin(a)
			var grain := _roll(-0.15,0.15) if _detail == Detail.REFERENCE else 0.0
			var bark := Color("542923").lerp(Color("b2673b"),clampf(0.35+r.y*0.32+grain,0,1))
			_wood.set_color(bark.srgb_to_linear())
			_wood.set_normal(r)
			_wood.add_vertex(path[j]+r*radii[j]*(_roll(0.91,1.09) if _detail == Detail.REFERENCE else 1.0))
		if j > 0: _join(first+(j-1)*n,n)
	var end := first+(path.size()-1)*n
	for i in range(1,n-1):
		for k in [end,end+i,end+i+1]: _wood.add_index(k)

func _twig(base: Vector3,tip: Vector3,radius: float) -> void:
	var crosswise := (tip-base).cross(Vector3.UP).normalized()
	var edge := (crosswise+Vector3.UP).normalized()*radius
	for p: Vector3 in [base-edge,base+edge,tip]:
		_wood.set_color(Color("693827").srgb_to_linear())
		_wood.set_normal(Vector3.UP)
		_wood.add_vertex(p)
		_wood.add_index(_wood_count)
		_wood_count += 1

func _bough(y: float,d: Vector3,length: float,t: float) -> void:
	var reach := length-_radius(y)
	var foot := _centre(y)+d*_radius(y)*0.79
	var side := d.cross(Vector3.UP)
	var crook := side*_roll(-0.18,0.18)*reach
	var angle := _roll(-0.23,0.11)+t*t*0.48
	var path := []
	var radii := []
	for j in 7:
		var f := j/6.0
		var lift := (angle*f+0.18*f*f*f)*reach+0.32*sin(f*TAU)
		path.append(foot+d*reach*f+crook*(f*f)+Vector3.UP*lift)
		radii.append((0.04+reach*0.039)*pow(1.04-f,1.2))
	_limb(path,radii,Limb.BOUGH)
	# Pairs of lateral branches fan out from the arm. Each ends in a
	# cluster of pitched, overlapping sprays with drooping outer tips.
	for j in range(1,7):
		var f := j/6.0
		var base: Vector3 = path[j]
		var span := (0.9+0.23*length)*(1.0-0.52*f*f)
		for sign_x in [-1.0,1.0]:
			if j == 1 and t < 0.55: continue
			var outward := (d*(0.32+f*0.63)+side*float(sign_x)*(1.18-f*0.72)).normalized()
			var tip := base+(outward+Vector3.UP*_roll(-0.22,0.52))*span*_roll(0.8,1.24)
			var fork := base.lerp(tip,0.53)+Vector3.UP*_roll(0.04,0.42)
			_limb([base,fork,tip],[span*0.047,span*0.027,0.013],Limb.TWIG)
			for k in 6:
				var axis := outward.rotated(Vector3.UP,_roll(-1.08,1.08))
				var where: Vector3 = base.lerp(fork,k/3.0) if k<3 else fork.lerp(tip,(k-3)/3.0)
				var extent := (0.77+span*0.73)*_roll(0.66,1.23)
				_spray(k,where,axis,extent,_roll(-0.66,0.42)+0.43*t,0.23+f*0.39+t*0.18+_roll(-0.2,0.2))

func _spray(index: int,at: Vector3,d: Vector3,length: float,slope: float,light: float) -> void:
	const STEPS := 8
	var side := d.cross(Vector3.UP).rotated(d,_roll(-0.63,0.63))
	var tag := _rng.randf()
	var width := length*_roll(0.20,0.35)
	if _detail != Detail.REFERENCE:
		# Two wider sprays per fork at distance, retaining their individual angles.
		if _detail == Detail.DISTANT:
			if index != 0 and index != 4: return
			width *= 1.77
			length *= 1.22
			light -= 0.045
		_fan(at,at+length*(d+Vector3.UP*slope),side*width*1.19,light,tag)
		return
	var first := _spray_count*(STEPS+1)*3
	_spray_count += 1
	for j in STEPS+1:
		var t := float(j)/STEPS
		var mid := at+length*(d*t+Vector3.UP*(slope*t+0.09*sin(t*PI)))
		var w := width*pow(sin(PI*t*0.99),0.56)*(0.45 if j%2==0 else 1.0)
		for i in range(-1,2):
			var p := mid+side*w*i+(d*0.55-Vector3.UP*0.51)*absf(w*i)
			var tint := Color("12332f").lerp(Color("81a857"),clampf(light*0.81+t*0.31-absf(i)*0.17,0,1))
			_needles.set_color(Color(tint.srgb_to_linear(),clampf(light*t+0.18,0,1)))
			_needles.set_normal((Vector3.UP+side*0.46*i+d*(t-slope)).normalized())
			_needles.set_uv(Vector2(t,tag))
			_needles.set_uv2(Vector2(i,length))
			_needles.add_vertex(p)
		if j == 0: continue
		for k in 2:
			var a := first+3*(j-1)+k
			if j > 1:
				for v in [a,a+3,a+1]: _needles.add_index(v)
			for v in [a+1,a+3,a+4]: _needles.add_index(v)

# A spray reduced to two triangles. Its length and signed width still
# address the same needle paint, and its tips catch the same backlight.
func _fan(at: Vector3,tip: Vector3,wing: Vector3,light: float,tag: float) -> void:
	var span := tip-at
	var mid := at+span*0.58-Vector3.UP*wing.length()*0.18
	var first := _spray_count*4
	_spray_count += 1
	for uv in [Vector2.ZERO,Vector2(0.58,-1),Vector2(0.58,1),Vector2.RIGHT]:
		var tint := Color("12332f").lerp(Color("81a857"),clampf(light*0.81+uv.x*0.31-absf(uv.y)*0.17,0,1))
		_needles.set_color(Color(tint.srgb_to_linear(),clampf(light*uv.x+0.18,0,1)))
		_needles.set_normal((Vector3.UP+wing.normalized()*0.46*uv.y+span.normalized()*uv.x).normalized())
		_needles.set_uv(Vector2(uv.x,tag))
		_needles.set_uv2(Vector2(uv.y,span.length()))
		_needles.add_vertex(mid+wing*uv.y if uv.y != 0 else at+span*uv.x)
	for i in [0,1,2,2,1,3]: _needles.add_index(first+i)
