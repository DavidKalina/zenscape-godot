extends RefCounted
## The painted fishing launch. One vertex-colour surface, in metres.
const Parts = preload("res://scripts/showcase_builds.gd")
const Lake = preload("res://scripts/lake_builds.gd")
const DECK := 0.84
const BLUE := Color("087586")
const INK := Color("172f43")
const WHITE := Color("fff0c9")
const RED := Color("e74725")
const GOLD := Color("ffb429")
const GLASS := Color("326281")
const OAK := Color("96502e")
const ROPE := Color("eab673")
# Z, half beam, sheer height. The last station is the flat transom.
const STATIONS := [
	Vector3(-6.6,0.06,2.24),Vector3(-5.5,1.19,2.01),Vector3(-4,2.01,1.81),
	Vector3(-2.4,2.39,1.62),Vector3(-0.3,2.55,1.51),Vector3(3.5,2.49,1.48),
	Vector3(5.6,2.29,1.56),
]

var _st := Parts._begin()

## In the cliff's shadow the cabin still gets skylight from above and
## blue bounce off the Sound. Keep the facets across the bow legible.
static func paint() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
varying vec3 local;
varying vec3 facing;
void vertex() {
	local = VERTEX;
	facing = NORMAL;
}
void fragment() {
	vec3 wood = COLOR.rgb;
	float light = 0.34 + 0.2 * facing.y + 0.10 * facing.x - 0.07 * facing.z;
	float water = 1.0 - smoothstep(0.05,1.55,local.y);
	float shade = smoothstep(0.76,1.6,local.y);
	// The eaves shade the wheelhouse and the rail shades the deck.
	float eaves = smoothstep(3.13,3.68,local.y) * (1.0 - step(3.7,local.y));
	float rail = smoothstep(1.6,2.42,abs(local.x)) + smoothstep(4.79,5.51,local.z);
	float deck = 1.0 - smoothstep(0.0,0.55,abs(local.y-0.84));
	float occlusion = 1.0 - 0.43*eaves - 0.36*deck*rail;
	ALBEDO = wood * occlusion;
	EMISSION = wood * occlusion * (light * mix(0.76,1.0,shade) + vec3(0.0,0.09,0.12)*water);
	ROUGHNESS = 0.72;
}
"""
	return mat

func build(open := false) -> ArrayMesh:
	_shell(Color("a23e26") if open else BLUE)
	if open:
		# Two oak thwarts and a pair of oars stowed along the gunwale.
		for z: float in [-2.65,-0.95]:
			_box(Vector3(0,1.36,z),Vector3(4.1,0.15,0.49),OAK)
		for side: float in [-1.0,1.0]:
			var at := Vector3(side*1.69,1.51,-1.32)
			_bar(at-Vector3.BACK*2.1,at+Vector3.BACK*1.4,0.063,ROPE)
			_box(at+Vector3.BACK*1.83,Vector3(0.23,0.09,0.92),GOLD)
	else:
		_house()
	_gear(open)
	return Parts._end(_st)

func _box(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	Parts.box(_st,at,turn,size*0.5,color)

func _bar(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	Parts._cylinder(_st,8,radius,radius,a.distance_to(b),Transform3D(turn,(a+b)*0.5),color)

func _loop(centre: Vector3, u: Vector3, v: Vector3, thickness: float, color: Color, striped := false) -> void:
	var last := centre+u
	for i in range(1,25):
		var a := i*TAU/24.0
		var p := centre+u*cos(a)+v*sin(a)
		var overlap := last.direction_to(p)*thickness*0.14
		_bar(last-overlap,p+overlap,thickness,WHITE if striped and i%6 < 2 else color)
		last = p

func _shell(paint_band: Color) -> void:
	# Follow the sheer with the paint bands, cap rail, inner bulwark and
	# raised bow rail. Close the transom with the same bands.
	var prev: Array[Vector3] = []
	for side: float in [-1.0,1.0]:
		for j in STATIONS.size():
			var i := j if side < 0 else STATIONS.size()-1-j
			var s: Vector3 = STATIONS[i]
			var rim := Vector3(side*s.y,s.z,s.x)
			var keel := Vector3(side*s.y*0.72,-1.1,s.x*0.88)
			var inner := Vector3(side*maxf(0.0,s.y-0.19),s.z,s.x*0.97)
			var band: Array[Vector3] = [
				keel,Vector3(rim.x*0.94,0.12,rim.z*0.97),
				rim-Vector3.UP*0.53,rim-Vector3.UP*0.45,rim-Vector3.UP*0.22,
				rim-Vector3.UP*0.09,rim,inner,Vector3(inner.x,DECK,inner.z)
			]
			if not prev.is_empty():
				var out := Vector3.BACK if j == 0 else Vector3.RIGHT*side
				var paints := [RED,paint_band,GOLD,paint_band,INK,WHITE,ROPE,WHITE]
				for k in paints.size():
					var normal := Vector3.UP if k == 6 else (-out if k == 7 else out)
					Lake._quad(_st,paints[k],prev[k],band[k],band[k+1],prev[k+1],normal)
				if j != 0 and maxf(rim.z,prev[6].z) < -2.0:
					_bar(prev[6]+Vector3.UP*0.65,rim+Vector3.UP*0.65,0.047,WHITE)
			if i <= 3:
				_bar(rim,rim+Vector3.UP*0.66,0.048,WHITE)
			prev = band
	# Athwartship deck planks, tapering to the bow.
	for i in range(1,STATIONS.size()):
		var a: Vector3 = STATIONS[i-1]
		var b: Vector3 = STATIONS[i]
		var n := ceili((b.x-a.x)/0.32)
		var step := (b.x-a.x)*0.97/n
		for j in n:
			var p := a.lerp(b,(j+0.5)/n)
			var color := OAK.lerp(ROPE,0.40+0.05*posmod(j*3+i,5))
			_box(Vector3(0,DECK-0.06,p.x*0.97),Vector3(maxf(0.1,p.y*2-0.25),0.12,step-0.009),color)
	_box(Vector3(0,DECK-0.17,1.45),Vector3(4.1,0.18,7.9),OAK)
	_box(Vector3(0,1.30,-4.60),Vector3(2.0,0.95,1.44),WHITE)
	_bar(Vector3(0,1.75,-4.7),Vector3(0,2.2,-4.7),0.12,INK)
	_bar(Vector3(-0.34,2.12,-4.7),Vector3(0.34,2.12,-4.7),0.09,INK)

func _house() -> void:
	# Wheelhouse, varnished door and wraparound panes under a deep visor.
	_box(Vector3(0,2.25,-2.15),Vector3(3.10,2.85,2.94),WHITE)
	_box(Vector3(0,2.34,-2.15),Vector3(3.16,0.10,3.0),OAK)
	for side: float in [-1.0,1.0]:
		for z: float in [-2.83,-1.50]:
			_window(Vector3(1.55*side,2.99,z),side*PI/2.0,1.16)
		_ring(Vector3(1.72*side,1.98,-1.95),Vector3.BACK)
	for x: float in [-0.96,0.0,0.96]:
		_window(Vector3(x,2.99,-3.62),PI,0.84)
	_box(Vector3(0,2.14,-0.62),Vector3(1.19,2.62,0.18),INK)
	_box(Vector3(0,2.13,-0.50),Vector3(1.02,2.53,0.12),OAK)
	_window(Vector3(0,2.79,-0.44),0,0.84)
	_bar(Vector3(0.38,1.84,-0.39),Vector3(0.38,1.84,-0.28),0.065,GOLD)
	_box(Vector3(0,3.65,-2.18),Vector3(3.65,0.13,3.59),INK)
	_box(Vector3(0,3.81,-2.18),Vector3(3.72,0.21,3.65),RED)
	_box(Vector3(0,3.96,-2.18),Vector3(3.41,0.09,3.36),Color("ff7941"))
	_box(Vector3(0,4.04,-3),Vector3(1.55,0.14,0.9),WHITE)
	_box(Vector3(0,4.12,-3),Vector3(1.36,0.05,0.72),GLASS)
	_box(Vector3(0,4.15,-3),Vector3(0.075,0.05,0.79),WHITE)
	for side: float in [-1.0,1.0]:
		var p := Vector3(1.50*side,4.0,-2.05)
		Parts.prism(_st,8,0.14,0.13,0,0.22,RED if side < 0 else Color("24d49c"),0,p)
		Parts.prism(_st,8,0.16,0.14,0.22,0.27,INK,0,p)
	# A short mast, radar bar, brass riding light and a radio whip.
	var m := Vector3(0,4,-1.82)
	Parts.prism(_st,8,0.14,0.07,0,2.23,WHITE,0,m)
	Parts.prism(_st,8,0.15,0.15,2.21,2.45,GOLD,0,m)
	Parts.prism(_st,8,0.17,0.09,2.45,2.52,INK,0,m)
	_box(m+Vector3(0,0.66,-0.18),Vector3(1.99,0.16,0.28),WHITE)
	_bar(m+Vector3(1,0,0),m+Vector3(1,2.34,0.34),0.026,INK)
	var a := m+Vector3.UP*2.12
	var b := a-Vector3.UP*0.82
	var end := a+Vector3(0.36,-0.54,1.93)
	for normal: Vector3 in [Vector3.RIGHT,Vector3.LEFT]:
		Lake._tri(_st,RED,a.lerp(end,0.26),b.lerp(end,0.26),end,normal)
		Lake._quad(_st,GOLD,a,b,b.lerp(end,0.26),a.lerp(end,0.26),normal)

func _window(at: Vector3, yaw: float, width: float) -> void:
	var turn := Basis(Vector3.UP,yaw)
	_box(at,Vector3(width,1.02,0.085),INK,turn)
	_box(at+turn.z*0.045,Vector3(width-0.10,0.89,0.045),GLASS,turn)
	_box(at+turn.z*0.07+Vector3.UP*0.31,Vector3(width-0.12,0.24,0.01),Color("669eb0"),turn)

func _ring(at: Vector3, axis: Vector3) -> void:
	_loop(at,axis*0.42,Vector3.UP*0.42,0.119,RED,true)

func _gear(open: bool) -> void:
	# Paired cork floats hanging off either rail.
	for side: float in [-1.0,1.0]:
		for z: float in [-0.05,2.73,4.85]:
			var at := Vector3(side*(2.68 if z < 4 else 2.51),0.5,z)
			_bar(at+Vector3(-side*0.28,1.01,0),at+Vector3.UP*0.51,0.039,OAK)
			Parts.prism(_st,9,0.16,0.22,0.0,0.13,INK,0,at)
			Parts.prism(_st,9,0.22,0.22,0.13,0.58,RED,0,at)
			Parts.prism(_st,9,0.22,0.10,0.58,0.74,GOLD,0,at)
	if not open: _ring(Vector3(0.99,2.69,-0.50),Vector3.RIGHT)
	for r: float in [0.23,0.34,0.45]:
		_loop(Vector3(1.14,DECK+0.07,0.33),Vector3.RIGHT*r,Vector3.BACK*r,0.061,ROPE)
	# A slatted fish box and a lidded cooler.
	_box(Vector3(-0.5,1.15,3.83),Vector3(1.35,0.62,0.91),BLUE)
	_box(Vector3(-0.5,1.5,3.83),Vector3(1.43,0.14,1.01),WHITE)
	_box(Vector3(-0.5,1.4,4.31),Vector3(0.23,0.22,0.05),INK)
	var c := Vector3(-0.6,DECK,0.52)
	_box(c+Vector3.UP*0.16,Vector3(1.1,0.29,0.82),OAK)
	for side: float in [-1.0,1.0]:
		for h: float in [0.15,0.37,0.59]:
			_box(c+Vector3(0,h,side*0.45),Vector3(1.28,0.18,0.09),ROPE)
			_box(c+Vector3(side*0.59,h,0),Vector3(0.1,0.18,0.84),ROPE)
	for j in 3:
		var p := c+Vector3(0,0.41,(j-1)*0.24)
		_bar(p-Vector3.RIGHT*0.33,p+Vector3.RIGHT*0.23,0.12,Color("94bec2"))
		_box(p+Vector3.RIGHT*0.36,Vector3(0.21,0.04,0.2),BLUE,Basis(Vector3.UP,0.75))
