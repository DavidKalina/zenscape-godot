extends "res://scripts/endless/starling.gd"
## Reuse the ring topology and individual flight feathers. Stretch the
## outer arm and sweep the fingers back from the dark carpal patch.
const WHITE := Color("fff4d8")
const MASK := Color("302632")
const MANTLE := Color("654937")
const FOOT := 4
var _painting_eyes := false

func _point(p: Vector3, tint: Color) -> int:
	if _painting_eyes: return super._point(p,tint)
	if _part == WING:
		var span := absf(p.x)
		p.z += 0.096*smoothstep(0.27,0.46,span)
		p.x *= 1.36
		var dark := MASK.lerp(MANTLE,0.8)
		if p.y < 0.021 and span < 0.33:
			dark = MASK if absf(span-0.24)<0.039 else WHITE
		tint = dark.lightened(0.33*tint.r)
	elif _part == TAIL:
		p.x *= 1.25
		tint = MASK if sin(150*p.z)>0.2 else MANTLE.lightened(0.3)
	elif _part == HEAD and p.z >= -0.212 and tint != MASK:
		tint = MASK if absf(p.y-0.037+0.19*(p.z+0.16))<0.016 else WHITE
	elif _part == BODY:
		tint = MANTLE if p.y>0.0 else WHITE
	return super._point(p,tint)

func _tube(points: Array, radii: Array, tint: Color) -> void:
	for i in points.size():
		var axis: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var v := axis.cross(Vector3.RIGHT).normalized()
		for j in 8:
			var angle := j*TAU/8
			var k := super._point(points[i]+radii[i]*(v*cos(angle)+axis.cross(v)*sin(angle)),tint)
			if i:
				var n := k-j+(j+1)%8
				_quad(k-8,k,n,n-8)

func _face() -> void:
	_tube([Vector3(0,0.032,-0.19),Vector3(0,0.035,-0.225),Vector3(0,0.026,-0.24),
		Vector3(0,0.001,-0.24)],[0.026,0.019,0.012,0.001],MASK)
	_painting_eyes = true
	for s: float in [-1,1]:
		var n := Vector3(s,0.1,-0.38).normalized()
		var u := n.cross(Vector3.UP).normalized()
		var v := u.cross(n)
		var eye := Vector3(s*0.052,0.045,-0.177)
		_disc(eye,n,u,v,0.011,Color("ffbd38"))
		_disc(eye+n*0.001,n,u,v,0.006,MASK)
		_disc(eye+n*0.002+v*0.003,n,u,v,0.002,WHITE)
	_painting_eyes = false
	_part = FOOT
	for s: float in [-1,1]:
		var x := s*0.032
		var foot := Vector3(x,-0.165,-0.013)
		_tube([Vector3(x,-0.042,0.036),Vector3(x,-0.098,0.061),foot],[0.026,0.014,0.009],Color("c0bca4"))
		for i in [-1,1]:
			for j in [-1,1]:
				var toe := foot+Vector3(i*0.016,-0.014,j*0.027)
				_tube([foot,toe,toe+Vector3(0,-0.018,-j*0.009)],[0.007,0.005,0.001],MASK)
