extends RefCounted
## One continuous flight pose, beak towards -Z, span 0.9. UV.x identifies
## the moving parts for starling.gdshader. UV.y and UV2 hold the linear
## plumage colours, leaving COLOR for the instance's perch.
enum { BODY, HEAD, TAIL, WING }
const INK := Color("222d42")
const BACK := Color("4b6186")
const THROAT := Color("37938e")
const EDGE := Color("f0ce93")
const FLIGHT := Color("354260")

var _tool := SurfaceTool.new()
var _count := 0
var _part := BODY

func mesh() -> ArrayMesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body()
	_part = HEAD
	_face()
	_part = TAIL
	for i in range(-3,4):
		var t := i/3.0
		_feather(Vector3(t*0.024,-0.006,0.106),Vector3(t*0.069,-0.022,0.308-0.025*t*t),
			0.016,FLIGHT.lightened(0.045*absf(t)),0.002)
	_part = WING
	for side: float in [-1.0,1.0]:
		_wing(side)
	_tool.generate_normals()
	return _tool.commit()

func _point(p: Vector3, color: Color) -> int:
	_count += 1
	var linear := color.srgb_to_linear()
	_tool.set_uv(Vector2(_part,linear.r))
	_tool.set_uv2(Vector2(linear.g,linear.b))
	_tool.set_color(Color.WHITE)
	_tool.add_vertex(p)
	return _count-1

func _quad(a: int, b: int, c: int, d: int) -> void:
	for i in [a,b,c,a,c,d]: _tool.add_index(i)

## Z, height of the centre line, half-width and half-height. The nape
## runs into a high shoulder, the deep breast into a long, slim rump.
func _body() -> void:
	const SECTIONS := [
		Vector4(-0.211,0.033,0.008,0.012), Vector4(-0.201,0.036,0.035,0.037),
		Vector4(-0.178,0.039,0.052,0.051), Vector4(-0.148,0.038,0.056,0.056),
		Vector4(-0.119,0.026,0.052,0.057), Vector4(-0.096,0.009,0.059,0.068),
		Vector4(-0.065,-0.002,0.069,0.079), Vector4(-0.018,-0.006,0.074,0.081),
		Vector4(0.037,-0.006,0.067,0.071), Vector4(0.093,-0.004,0.051,0.05),
		Vector4(0.149,-0.007,0.035,0.029), Vector4(0.19,-0.009,0.014,0.013),
		Vector4(0.20,-0.01,0.001,0.001)]
	const SEG := 16
	for i in SECTIONS.size():
		_part = HEAD if i < 5 else BODY
		var s: Vector4 = SECTIONS[i]
		for j in SEG:
			var a := TAU*j/SEG
			var h := sin(a)
			var p := Vector3(cos(a)*s.z,s.y+h*s.w,s.x)
			var color := INK.lerp(BACK,smoothstep(-0.1,0.8,h))
			if i <= 5:
				color = color.lerp(THROAT,0.84*smoothstep(-0.01,0.9,h)+0.4*smoothstep(0.0,0.9,-h))
			elif i < 9:
				color = color.lerp(THROAT,(1.0-smoothstep(5.5,9.0,i))*smoothstep(-0.95,-0.15,h))
			color = color.lerp(Color("72647c"),smoothstep(5.0,8.0,i)*smoothstep(-0.2,0.95,-h))
			var k := _point(p,color)
			if i > 0:
				var next := i*SEG+(j+1)%SEG
				_quad(k-SEG,k,next,next-SEG)
	# Little buff tips on the breast feathers, following the curve of the chest.
	for i in range(6,9):
		var s: Vector4 = SECTIONS[i]
		for j in range(7):
			var a := PI+(j+0.5+0.24*(i%2))*PI/7
			var p := Vector3(cos(a)*s.z,s.y+sin(a)*s.w,s.x)
			var across := Vector3(-sin(a),cos(a),0)*0.003
			var k := _point(p-across,EDGE)
			_point(p+across,EDGE)
			_point(p+Vector3.BACK*0.015,INK)
			for v in [k,k+1,k+2]: _tool.add_index(v)

func _face() -> void:
	# A narrow bill with a dark lower mandible.
	for i in 3:
		var r: float = [0.018,0.012,0.001][i]
		for j in 8:
			var a := TAU*j/8.0
			var p := Vector3(cos(a)*r,0.028-0.004*i+sin(a)*r*0.78,-0.196-0.039*i)
			var k := _point(p,Color("ffbf52") if sin(a) >= 0.0 else Color("ab562d"))
			if i > 0:
				var next := k-j+(j+1)%8
				_quad(k-8,next-8,next,k)
	# Bronze eye rim, pupil and catchlight.
	for side: float in [-1.0,1.0]:
		var n := Vector3(side,0.12,-0.38).normalized()
		var u := n.cross(Vector3.UP).normalized()
		var v := u.cross(n)
		var eye := Vector3(side*0.05,0.045,-0.177)
		_disc(eye,n,u,v,0.012,Color("ac8552"))
		_disc(eye+n*0.001,n,u,v,0.010,Color("0b0c14"))
		_disc(eye+n*0.002+v*0.004+u*side*0.003,n,u,v,0.003,Color("fff5d4"))

func _disc(p: Vector3, n: Vector3, u: Vector3, v: Vector3, r: float, tint: Color) -> void:
	var mid := _point(p+n*r*0.12,tint)
	for j in 12:
		var a := j*TAU/12
		_point(p+(u*cos(a)+v*sin(a))*r,tint)
		for k in [mid,mid+1+j,mid+1+(j+1)%12]: _tool.add_index(k)

## Each row follows the arm out from the shoulder to the wrist, then
## sweeps back into the hand. The exposed primaries have separate tips.
func _wing(side: float) -> void:
	const TIPS := [Vector2(0.069,0.127),Vector2(0.099,0.139),Vector2(0.130,0.144),
		Vector2(0.162,0.144),Vector2(0.194,0.140),Vector2(0.227,0.134),
		Vector2(0.266,0.126),Vector2(0.313,0.11),Vector2(0.363,0.091),
		Vector2(0.409,0.064),Vector2(0.441,0.028),Vector2(0.45,-0.008),
		Vector2(0.437,-0.043),Vector2(0.404,-0.071)]
	for i in TIPS.size():
		var t := i/float(TIPS.size()-1)
		var tip: Vector2 = TIPS[i]
		var root := Vector3(side*(0.041+0.212*t),0.027+0.013*sin(t*PI),-0.061-0.024*t)
		var end := Vector3(side*tip.x,0.003+0.021*t*t,tip.y)
		var color := FLIGHT.lerp(INK,t).lightened(0.035*(i%3))
		var width := 0.026 if i >= 6 and i < 12 else 0.022
		_feather(root,end,width,color,0.011)
		# Overlapping greater coverts, each with a warm pale rim.
		var cap := root.lerp(end,0.55-0.22*t)+Vector3.UP*0.016
		_feather(root+Vector3.UP*0.009,cap,0.021,BACK.lerp(Color("58667d"),t),0.009)
	# Wrap around the quill roots to form the softer underwing lining.
	const RIBS := [Vector3(0.028,-0.094,0.068),Vector3(0.085,-0.105,0.073),
		Vector3(0.145,-0.099,0.067),Vector3(0.224,-0.129,0.063),
		Vector3(0.27,-0.126,0.052),Vector3(0.34,-0.118,0.039),Vector3(0.407,-0.083,0.011)]
	const PROFILE := [Vector2(0.0,0.1),Vector2(0.14,0.74),Vector2(0.42,1.0),
		Vector2(0.75,0.90),Vector2(1.0,0.54),Vector2(0.98,0.10),
		Vector2(0.60,-0.12),Vector2(0.22,-0.18)]
	var ring := PROFILE.size()
	for i in RIBS.size():
		var rib: Vector3 = RIBS[i]
		var color := BACK.lerp(THROAT,0.72*(1.0-smoothstep(0,4,i)))
		for j in ring:
			var uv: Vector2 = PROFILE[j]
			var p := Vector3(side*rib.x,0.021+uv.y*rib.z,rib.y+uv.x*rib.z*1.73)
			var tint := color.lightened(0.08*uv.y) if j < 5 else BACK.lerp(FLIGHT,0.48)
			var k := _point(p,tint)
			if i > 0:
				var next := k-j+(j+1)%ring
				if side > 0.0: _quad(k-ring,k,next,next-ring)
				else: _quad(k-ring,next-ring,next,k)

## A cambered vane. The pale leading edge overlaps its neighbour and
## narrows into a light tip. Keep the quill slightly proud of the edges.
func _feather(root: Vector3, end: Vector3, width: float, tint: Color, arch: float) -> void:
	var across := (end-root).cross(Vector3.UP).normalized()*width
	if across.x*end.x < 0.0: across = -across
	for i in 6:
		var t: float = [0.0,0.33,0.66,0.86,0.96,1.0][i]
		var w: float = [0.68,0.96,1.0,0.82,0.50,0.04][i]
		var p := root.lerp(end,t)+Vector3.UP*(sin(t*PI)*arch+0.005*w)
		var color := tint.lerp(EDGE,0.78 if i==5 else (0.28 if i==4 else 0.0))
		var k := _point(p-across*w-Vector3.UP*0.005*w,color.darkened(0.24))
		_point(p,color)
		_point(p+across*w-Vector3.UP*0.002*w,color.lerp(EDGE,0.39))
		if i == 0: continue
		for j in range(k,k+2):
			if end.x >= 0.0: _quad(j-3,j-2,j+1,j)
			else: _quad(j-3,j,j+1,j-2)
