extends "res://studies/graybox/skim.gd"
const CENTER := Vector2(-1350,750)

static func reach() -> Rect2:
	return Rect2(-410,-470,820,940)

static func terrace(x: float, z: float) -> Vector2:
	# Leave a level middle long enough to settle in from any direction.
	var d := Vector2(x/385.0,z/455.0).length()
	var roll := sin(z*0.025+x*0.013)+0.45*sin(x*0.042-z*0.021)
	var hills := smoothstep(205,302,absf(x))*(20.0+10.0*roll)
	var edge := d+0.035*roll
	var h := lerpf(16.0+hills,-6.0,smoothstep(0.69,0.94,edge))
	return Vector2(1.0-smoothstep(0.93,1.0,edge),h)

func setup(game, origin: Vector3) -> void:
	var base := Vector3(origin.x,game.field.height(origin.x,origin.z),origin.z)
	game.request(self,"The Meadow","grass",base+Vector3(0,15,230),1)
	game.person(self,"Rae",base+Vector3(12,0,0))
