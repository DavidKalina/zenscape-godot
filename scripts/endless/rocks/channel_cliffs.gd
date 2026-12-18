extends RefCounted
## The southern entrance of the Sound. Cross sections of the stone supply
## both the drawn skin and the flight solid, including undercut ledges.
const Build = preload("res://scripts/endless/rocks/rock_build.gd")
const Field = preload("res://scripts/endless/land_field.gd")
const Shape = preload("res://scripts/endless/rock_shape.gd")

# Metres east and north of the approach, height over sea, foot radii,
# shift at the crest (east, north), strike, taper, dip of the broken lip.
const WEST = [
	[-115,87,113,34,39,17,10,-22,0.34,0.22],
	[-83,125,71,35,46,12,14,18,0.44,0.47],
	[-77,148,85,35,44,17,6,-12,0.31,0.47],
	[-69,155,125,36,40,32,10,18,0.56,0.78],
	[-78,169,104,23,39,12,12,32,0.41,0.23],
	[-48,161,99,15,23,16,5,22,0.38,0.34],
	[-53,210,87,26,32,19,13,39,0.36,0.22],
	[-44,256,98,23,34,12,9,-19,0.39,0.29],
	[-67,95,62,23,29,11,10,-26,0.31,0.34],
	[-54,94,48,19,23,9,7,-19,0.32,0.22],
	[-45,117,51,19,29,11,6,-29,0.34,0.43],
	[-41,142,67,22,31,8,9,22,0.34,0.4],
	[-31,138,36,12,28,4,10,-17,0.29,0.21],
	[-33,202,54,18,39,7,11,17,0.35,0.24],
	[-27,238,39,16,23,1,9,-17,0.40,0.32],
	[-35,278,60,14,31,5,10,4,0.42,0.32],
	[-42,314,49,22,37,-6,10,18,0.17,0.25]
]
const EAST = [
	[177,122,88,46,38,14,12,27,0.29,0.33],
	[165,146,101,37,46,-3,17,-31,0.38,0.24],
	[144,183,94,41,54,11,14,-12,0.28,0.28],
	[136,202,75,40,58,7,5,-19,0.28,0.16],
	[135,159,63,23,32,12,11,29,0.41,0.23],
	[130,178,72,23,38,9,12,-22,0.18,0.4],
	[134,119,48,19,24,16,19,39,0.34,0.21],
	[110,151,43,23,23,19,14,-38,0.32,0.38],
	[108,189,39,16,29,21,15,-15,0.11,0.28],
	[128,238,49,27,41,8,9,24,0.12,0.21],
	[153,282,81,31,49,22,7,-7,0.32,0.14]
]
const SHELVES = [
	[-73,57,31,24,27,-11,14,-28,0.13,0.41],
	[-53,68,32,21,24,4,11,24,0.16,0.57],
	[-42,81,41,14,24,4,12,-28,0.24,0.43],
	[-30,109,18,13,29,-7,10,17,0.19,0.28],
	[-25,127,24,12,21,-4,6,21,0.22,0.22],
	[-21,164,16,9,24,-4,10,-27,0.35,0.30],
	[-25,184,24,13,24,-7,15,10,0.16,0.31],
	[-21,218,16,10,22,-7,12,23,0.21,0.41],
	[145,99,24,23,23,14,18,-14,0.25,0.16],
	[126,122,17,24,16,14,7,29,0.14,0.24],
	[106,143,22,20,20,11,14,-39,0.23,0.24],
	[97,186,17,15,35,15,8,-19,0.30,0.28],
	[107,225,24,17,21,14,17,23,0.25,0.21]
]

static func bank(isles: RefCounted) -> Dictionary:
	var origin: Vector2 = isles.world("coast/sound",6.0,230.0)
	var turn: float = -isles.yaw("coast/sound")
	return {"name":"sound/approach","kind":"boulders","pos":Vector3(origin.x,Field.SEA_Y,origin.y),
		"reach":400.0,"turn":turn,"bare":true,"channel_basalt":true,"foot":[]}

static func build(spec: Dictionary) -> Dictionary:
	var stone := new()
	stone._cut(spec.turn)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = stone._points
	arrays[Mesh.ARRAY_INDEX] = stone._skin
	arrays[Mesh.ARRAY_NORMAL] = Build._normals(stone._points,stone._skin)
	var colours := PackedColorArray()
	colours.resize(stone._points.size())
	colours.fill(Color(Field.ROCK.r*0.82,Field.ROCK.g*0.82,Field.ROCK.b*0.8,0.0))
	arrays[Mesh.ARRAY_COLOR] = colours
	Shape.bake(arrays)
	return {"spec":spec,"arrays":arrays,"faces":stone._faces,"solid":stone._solid,
		"lods":{},"tris":[stone._skin.size()/3]}

var _points := PackedVector3Array()
var _skin := PackedInt32Array()
var _faces := []
var _solid := []
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()

func _cut(turn: float) -> void:
	_rng.seed = 737
	_noise.seed = 170
	_noise.frequency = 1.0
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	for row: Array in WEST + EAST + SHELVES:
		_slab(row,turn)
	# Split fins rooted against the larger, sloping faces.
	for row: Array in [
		[-52,137,85,13,21,13,11,21,0.48,0.78],
		[-52,144,107,15,25,17,12,-12,0.44,0.66],
		[-66,142,95,21,25,12,8,-23,0.59,0.73],
		[-39,110,62,11,23,9,9,13,0.46,0.46],
		[-37,96,50,10,18,4,16,18,0.38,0.52],
		[-37,80,40,12,21,6,5,32,0.33,0.45],
		[118,156,62,13,27,14,5,23,0.36,0.33],
		[117,139,37,16,22,8,12,18,0.3,0.25],
		[103,183,51,12,29,20,10,12,0.29,0.34],
		[169,139,102,21,35,-14,6,24,0.33,0.25],
		[-76,136,92,17,19,19,8,-11,0.44,0.21],
		[-66,144,106,15,21,20,7,17,0.48,0.39],
		[-51,140,89,14,19,21,5,-35,0.42,0.52],
		[-51,118,77,16,17,11,6,-22,0.39,0.61],
		[-44,107,58,11,18,8,2,7,0.53,0.38],
		[-42,68,36,9,17,7,7,20,0.41,0.55],
		[-58,60,35,15,16,5,9,38,0.45,0.43],
		[-31,86,33,11,17,1,10,37,0.37,0.31],
		[-35,85,42,8,17,7,10,22,0.48,0.43],
		[-28,95,24,10,13,2,8,21,0.15,0.36],
		[145,122,77,25,25,18,7,24,0.32,0.22],
		[125,126,57,15,25,14,8,21,0.44,0.39],
		[107,141,39,19,14,16,7,-18,0.24,0.29],
		[105,161,34,13,27,16,7,28,0.22,0.29],
		[90,166,15,15,23,13,9,31,0.18,0.49],
		[-40,65,21,14,20,-9,11,19,0.21,0.35],
		[-29,78,18,13,22,-5,14,34,0.11,0.53],
		[-25,84,14,8,16,-6,9,36,0.31,0.25],
		[-23,102,15,9,21,-4,11,21,0.28,0.26],
		[-51,125,80,11,18,14,2,20,0.48,0.37],
		[-48,145,102,12,21,16,8,18,0.53,0.87],
		[102,125,26,15,13,19,9,-36,0.11,0.20],
		[103,135,34,20,16,18,7,-36,0.23,0.20]
	]:
		_slab(row,turn)
	# Fallen wedges gather in short runs, with water between them.
	for cluster: Vector2 in [Vector2(-60,54),Vector2(-43,63),Vector2(-33,76),
			Vector2(-23,101),Vector2(-19,122),Vector2(-17,160),Vector2(-18,216),
			Vector2(129,93),Vector2(115,103),Vector2(102,128),Vector2(89,139),
			Vector2(87,170),Vector2(83,195),Vector2(105,216)]:
		var side := signf(cluster.x)
		var size := _rand(3.5,7.3)
		for i in 5:
			var x := side*maxf(11.0+size,absf(cluster.x)+_rand(-6.0,4.0))
			var depth := cluster.y+_rand(-10.0,10.0)
			_slab([x,depth,size*_rand(0.94,1.79),size,size*_rand(0.74,1.94),
				side*size*0.85,size*0.47,_rand(-43,41),_rand(0.03,0.36),_rand(0.18,0.56)],turn)
			size *= 0.79

	# Each row follows an exposed edge of a slab. Within it the columns
	# share a direction of cooling, but break at different heights.
	# Origin and spacing in (east,north), lean per metre, radius, tops.
	_fan(turn,Vector2(-53,48),Vector2(7.5,4),Vector2(0.26,0.41),7.4,[21,32,42,35])
	_fan(turn,Vector2(-37,54),Vector2(3.4,5),Vector2(0.21,0.34),5.7,[14,27,26,33,19])
	_fan(turn,Vector2(-27,82),Vector2(3,6),Vector2(0.07,0.21),3.7,[19,28,23,12])
	_fan(turn,Vector2(-61,81),Vector2(7,5.5),Vector2(0.28,0.47),7.8,[48,63,71,61])
	_fan(turn,Vector2(-59,110),Vector2(7,3),Vector2(0.20,0.37),7.5,[72,95,87,61])
	_fan(turn,Vector2(-43,121),Vector2(-7.5,-3),Vector2(0.21,0.27),7.6,[76,104,119,99,74])
	_fan(turn,Vector2(-27,111),Vector2(-1.4,7.4),Vector2(0.10,0.30),5.9,[26,30,48,62,47,22])
	_fan(turn,Vector2(-25,178),Vector2(-1.1,10),Vector2(0.11,0.15),6.5,[41,31,56,65,54])
	_fan(turn,Vector2(92,126),Vector2(-2,7.4),Vector2(0.59,0.37),6.5,[19,28,48,56,45,25])
	_fan(turn,Vector2(95,108),Vector2(7.5,-3.5),Vector2(0.49,0.26),5.4,[20,24,40,32,27])
	_fan(turn,Vector2(114,106),Vector2(11,-2),Vector2(0.48,0.20),9.4,[58,76,68,79,52])
	_fan(turn,Vector2(91,163),Vector2(-1,9.7),Vector2(0.36,0.18),8.4,[22,35,46,26])
	_fan(turn,Vector2(94,218),Vector2(-1,8),Vector2(0.24,0.24),6.8,[41,58,57,34])
	# Short broken ends in the wash.
	_fan(turn,Vector2(-40,39),Vector2(5,2.7),Vector2(-0.06,0.32),4.8,[6,11,16,12,5])
	_fan(turn,Vector2(-20,62),Vector2(1.2,3.6),Vector2(0.03,0.55),3.8,[8,13,9,6])
	_fan(turn,Vector2(88,110),Vector2(-2,4.1),Vector2(0.46,0.20),4.2,[6,15,18,10])

	# Broken blocks slope back into the long ribs at their feet.
	for row: Array in [
		[-34,44,12,9,12,6,11,25,0.20,0.46],
		[-24,57,12,8,9,4,6,21,0.35,0.38],
		[-21,68,8,7,12,1,8,8,0.25,0.51],
		[-19,84,9,6,13,0,5,-25,0.34,0.48],
		[-37,60,25,11,13,9,14,34,0.38,0.38],
		[97,123,16,9,13,10,6,18,0.11,0.34],
		[78,142,7,10,13,11,8,24,0.08,0.37],
		[79,172,12,11,17,9,9,-27,0.31,0.45],
		[88,172,22,17,14,18,7,33,0.18,0.34],
		[72,165,7,9,11,6,1,-25,0.39,0.52],
		[71,155,4,6,8,7,4,9,0.26,0.36],
		[69,149,3,4,6,4,1,35,0.32,0.48],
		[100,93,11,10,13,9,3,30,0.22,0.52],
		[110,92,16,10,21,12,4,-41,0.25,0.62],
		[93,96,6,6,13,5,2,13,0.32,0.47],
		[-15,114,8,6,11,-4,3,18,0.28,0.45],
		[-18,123,13,6,10,-3,7,-13,0.22,0.48],
		[-20,94,18,7,18,-2,12,12,0.36,0.53]
	]:
		_slab(row,turn)

func _fan(turn: float,start: Vector2,spacing: Vector2,tilt: Vector2,width: float,tops: Array) -> void:
	for i in tops.size():
		var foot := start+spacing*i+spacing.orthogonal()*_rand(-0.33,0.33)
		var lean := tilt.rotated(_rand(-0.09,0.09))*_rand(0.89,1.09)
		_column(Vector2(foot.x,-foot.y),Vector2(lean.x,-lean.y),width*_rand(0.8,1.14),tops[i],turn)

func _column(foot: Vector2,lean: Vector2,width: float,height: float,turn: float) -> void:
	var bottom := -3.0
	var layers := 2*clampi(ceili(height/4.4),4,26)
	var step := (height-bottom)/layers
	var first := _points.size()
	var mid := (foot+lean*0.5*height).rotated(turn)
	var reach := 0.0
	var centre := PackedVector2Array()
	var radius := PackedFloat32Array()
	radius.resize(layers*Build.SECTORS)
	# Bevel each corner of an irregular prism. The close pairs of vertices
	# keep the long, light-catching edges sharp after smoothing.
	var sides := _rng.randi_range(5,7)
	var phase := _rand(0.0,TAU)
	var corners := PackedVector2Array()
	var outline := PackedVector2Array()
	var crown := PackedFloat32Array()
	var split := Vector2.from_angle(phase+1.2)
	for i in sides:
		var a := phase+TAU*i/sides+_rand(-0.14,0.14)
		corners.append(Vector2.from_angle(a)*width*_rand(0.90,1.18))
	for i in sides:
		for j in [-1,1]:
			var corner := corners[i].lerp(corners[posmod(i+j,sides)],_rand(0.035,0.12))
			outline.append(corner)
			crown.append(width*(0.49+1.70*maxf(0.0,split.dot(corner)/width)))
	var bed := _rand(9.0,17.0)
	var taper := _rand(0.05,0.28)
	var bow := split*_rand(-0.24,0.24)*width
	for k in layers:
		var t := float(k)/layers
		var y := bottom + k*step
		var at := foot+lean*y+bow*sin(t*PI)
		centre.append(at.rotated(turn))
		var offsets := PackedVector2Array()
		for i in outline.size():
			var v := outline[i]
			var p := at+v
			var joint := fposmod(y+0.36*p.x-0.16*p.y+phase,bed)
			var cut := 1.0-smoothstep(0.0,1.6,minf(joint,bed-joint))
			var grain := _noise.get_noise_3d(p.x/4.0,y/6.0,p.y/4.0)
			var swell := _noise.get_noise_3d(p.x/11.0,y/17.0,p.y/11.0)
			var extent := 1.0-t*taper+0.14*grain+0.26*swell-0.20*cut
			extent = minf(extent,(height-y)/crown[i])
			offsets.append((v*extent).rotated(turn))
		reach = maxf(reach,_ring(centre[k],mid,y,offsets,radius,k))
	_close(first,outline.size(),layers,(foot+lean*height).rotated(turn),height)
	_solid.append({"c":centre,"r":radius,"y0":bottom,"dy":step,"rings":layers,
		"top":height,"mid":mid,"reach":reach,"size":width,"base":0.0})

func _rand(a: float,b: float) -> float:
	return _rng.randf_range(a,b)

# Each ray meets the first of the side planes, then the oblique planes
# exposed where the crown has broken away. Keep some long faces intact.
func _slab(row: Array,turn: float) -> void:
	var foot := Vector2(row[0],-row[1])
	var height := float(row[2])
	var rx := float(row[3])
	var rz := float(row[4])
	var lean := Vector2(row[5],-row[6])
	var strike := deg_to_rad(float(row[7]))
	var taper := float(row[8])
	var dip := float(row[9])
	var width := minf(rx,rz)
	var bottom := -minf(height*0.48,7.0)
	var layers := 2*clampi(ceili((height-bottom)/5.1),3,26)
	var count := 4*clampi(ceili((rx+rz)*0.21),4,20)
	var step := (height-bottom)/layers
	var first := _points.size()
	var centre := PackedVector2Array()
	var radius := PackedFloat32Array()
	radius.resize(layers*Build.SECTORS)
	var wall := PackedFloat32Array()
	var roof := PackedFloat32Array()
	var outline := PackedVector2Array()
	var planes := PackedVector2Array()
	for k in 9:
		planes.append(Vector2.from_angle(k*TAU/9.0+_rand(-0.21,0.21))*_rand(0.85,1.24))
	var ridge := Vector2.from_angle(_rand(-0.95,0.77)+(PI if foot.x<0.0 else 0.0))
	var lip_cut := 0.23+0.17*sin(foot.y*0.61)
	for j in count:
		var ray := Vector2.from_angle(TAU*j/count)
		var support := 0.0
		for plane in planes: support = maxf(support,ray.dot(plane))
		var fall := ray.dot(ridge)
		var cross := ray.cross(ridge)
		wall.append(1.0/support)
		roof.append(1.0/(dip*maxf(maxf(fall,-lip_cut*fall),maxf(0.75*cross,-0.39*cross))))
		outline.append((ray*Vector2(rx,rz)).rotated(strike))
	var pitch := _rand(0.07,0.42) * (-1.0 if foot.x<0.0 else 1.0)
	var scale := minf(1.0,minf(width*0.064,height*0.048))
	var bed := _rand(14.0,25.0)
	var split := _rand(12.0,22.0)
	var phase := _rand(0.0,54.0)
	var fault := Vector2.from_angle(strike + _rand(-0.73,0.72))
	var mid := (foot+lean*0.5).rotated(turn)
	var reach := 0.0
	for k in layers:
		var t := float(k)/layers
		var y := bottom + k*step
		var at := foot + lean*t
		var shear := smoothstep(0.48,0.88,t)-t
		at += lean*shear*0.18
		var offsets := PackedVector2Array()
		centre.append(at.rotated(turn))
		var shrink := 1.0 - taper*t - 0.032*smoothstep(0.53,0.56,t)
		for j in count:
			var extent := minf(wall[j]*shrink,roof[j]*(1.0-t))
			# Stagger the lip along the ridge, with small breaks
			# in the straight edges of the planes.
			var toe_axis := outline[j].dot(ridge)/width
			extent *= 1.0+smoothstep(0.63,0.86,t)*0.14*sin(toe_axis*3.0+t*21.0+phase)
			var v := outline[j]*extent
			# Sheared beds end along a short bevel. Set the upper lip
			# back by a different amount on each exposed face.
			var toe := foot+v
			var cut := (toe.x*0.39-toe.y*0.19+phase)/maxf(height,10.0)
			var lift := t+0.16*sin(cut*4.1)
			var cliff := smoothstep(0.64,0.70,lift)
			var crown := smoothstep(0.81,0.85,lift)
			v *= 1.05-0.14*cliff+0.07*crown
			var p := at+v
			# Two intersecting joint systems. Deep narrow grooves end against
			# an oblique bed. Shorter chips break the exposed corners.
			var fold := _noise.get_noise_3d(p.x/23.0,y/21.0,p.y/22.0)
			var chip := _noise.get_noise_3d(p.x/5.2,y/4.2,p.y/4.5)
			var edge := _noise.get_noise_3d(p.x/1.8,y/1.6,p.y/1.8)
			var axis := p.dot(fault)+y*pitch+fold*0.91+chip*0.23
			var seam := absf(fposmod(axis+phase,split)-split*0.5)
			var stratum := y-0.50*p.x+0.16*p.y+fold*1.45+chip*0.48
			var line := fposmod(stratum+phase,bed)/bed
			var joints := smoothstep(-0.34,0.22,fold+0.19*chip)
			var crack := (1.0-smoothstep(0.04,1.46,seam))*(0.43+2.06*joints)
			var ledge := smoothstep(0.0,0.11,line)*(1.0-smoothstep(0.21,1.0,line))
			var lip := (ledge-0.5)*(0.46+0.96*joints)
			var broken := absf(_noise.get_noise_3d(axis/9.0,y/27.0,p.y/19.0))
			var flake := absf(fposmod(stratum+0.73*axis,8.7)-4.35)
			var chip_cut := (1.0-smoothstep(0.10,1.2,flake))*joints
			var flint := absf(_noise.get_noise_3d(axis/4.6,stratum/7.1,p.x/6.2))
			var worn := 0.95*fold+chip*0.27+edge*0.08+lip-0.71*crack+0.90*broken-0.46*chip_cut+flint*0.50
			worn -= (1.0-smoothstep(0.6,4.1,y))*(0.96+chip*0.71)
			v += v.normalized()*scale*worn*smoothstep(0.0,0.33,extent)
			offsets.append(v.rotated(turn))
		reach = maxf(reach,_ring(centre[k],mid,y,offsets,radius,k))
	_close(first,count,layers,(foot+lean).rotated(turn),height)
	_solid.append({"c":centre,"r":radius,"y0":bottom,"dy":step,"rings":layers,
		"top":height,"mid":mid,"reach":reach,"size":width,"base":0.0})

func _ring(at: Vector2,mid: Vector2,y: float,offsets: PackedVector2Array,radius: PackedFloat32Array,k: int) -> float:
	for off in offsets:
		var xz := at+off
		_points.append(Vector3(xz.x,y,xz.y))
	Build._sectors(offsets,radius,k*Build.SECTORS)
	var extent := 0.0
	for j in Build.SECTORS:
		extent = maxf(extent,radius[k*Build.SECTORS+j])
	return at.distance_to(mid)+extent

func _close(first: int,count: int,layers: int,crest: Vector2,height: float) -> void:
	var coarse := PackedVector3Array()
	var peak := _points.size()
	_points.append(Vector3(crest.x,height,crest.y))
	for stride: int in [1,2]:
		var indices := _skin if stride==1 else PackedInt32Array()
		for k in range(0,layers-stride,stride):
			for j in range(0,count,stride):
				var a := first+k*count+j
				var b := first+k*count+(j+stride)%count
				var up: int = stride*count
				indices.append_array([a,b+up,a+up,a,b,b+up])
		for j in range(0,count,stride):
			var start: int = first+(layers-stride)*count
			indices.append_array([peak,start+j,start+(j+stride)%count])
		if stride==2:
			for i in indices: coarse.append(_points[i])
	_faces.append(coarse)
