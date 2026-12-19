extends Node3D
## The south door of Ridge Cathedral. The arch's underside can be too
## far from a low pass for NearMiss to register an overhead obstacle.
const HEIGHT := 11.0
const LINEN := Color("ffda8c80")
const LEATHER := Color("7d3b2500")
const BRASS := Color("ffb13a00")
const INK := Color("22213300")
const TEAL := Color("2c948b80")

var game: Node3D
var _door: Transform3D

func setup(host: Node3D, people: Array) -> void:
	game = host
	# The portal starts at its left jamb. Its opening is centred 10 m in.
	var entrance := Transform3D(Basis(Vector3.UP,deg_to_rad(24.21)),Vector3(103.88,193.63,869.1))
	_door = entrance.translated_local(Vector3.RIGHT*10.0).affine_inverse()
	var photographer = people[0]
	photographer.label = "the photographer"
	_dress(photographer.visitor,true)
	_dress(people[1].visitor,false)
	var at: Vector3 = photographer.home+Vector3(1.55,0,0.4)
	at.y = host.field.height(at.x,at.z)
	_tripod(at)

func crossed(p: Vector3, previous: Vector3) -> bool:
	var a := _door*previous
	var b := _door*p
	if a.z*b.z > 0.0 or a.z == b.z: return false
	if absf(b.z-a.z) < 0.5*a.distance_to(b): return false
	var t := a.z/(a.z-b.z)
	if absf(lerpf(a.x,b.x,t)) > 6.8: return false
	var hit := previous.lerp(p,t)
	var agl: float = hit.y-game.field.height(hit.x,hit.z)
	return agl > 0.0 and agl <= HEIGHT

# Keep the hat pivot for the wing-gust animation. The photographer wears
# a wide-brimmed sun hat and leather satchel, the climber a helmet and pack.
func _dress(v, photographer: bool) -> void:
	v.hat.get_child(0).hide()
	if photographer:
		v._shape(LINEN,[[-2,27,29,0,1],[0,27,29,0,1],[1,16,17,0,0],[13,13,14,0,0]],16)
		v._shape(LEATHER,[[1,17,18,0,0],[6,16,17,0,0]],16)
	else:
		v._shape(TEAL,[[-3,15,17,0,1],[4,17,18,0,1],[11,13,15,0,0],[14,7,8,0,0]],12)
		v._shape(INK,[[1,16,19,0,1],[5,18,19,0,1]],12)
		v._shape(LINEN,[[0,6,3,0,20],[6,6,3,0,20]],6)
	v._finish(v.hat)
	if photographer:
		v._shape(LEATHER,[[5,4,2,16,16],[32,4,2,-1,16],[62,4,2,-17,11]])
		v._shape(LEATHER,[[-9,17,10,22,1],[16,18,11,22,1]],4)
		v._shape(BRASS,[[4,4,2,22,9],[10,4,2,22,9]],4)
	else:
		v._shape(TEAL,[[0,18,12,0,-20],[46,23,16,0,-23],[67,20,14,0,-22]])
		for x in [-11,11]:
			v._shape(LINEN,[[20,3,3,x,15],[55,4,3,x,13],[66,4,6,x,6]])
	v._finish(v.torso)

# Full-size plate camera facing up the approach, beside the hand-held one.
func _tripod(at: Vector3) -> void:
	position = at
	rotation.y = deg_to_rad(24.21)
	scale = Vector3.ONE*0.01
	preload("res://scripts/endless/field_camera_mesh.gd").mount(self,game.field)
