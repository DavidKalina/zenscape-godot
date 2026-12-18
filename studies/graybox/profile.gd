extends "res://scripts/endless/world/profiles/stunt_park.gd"
## Open water between the requests, with a few headlands to orient by.
func _init() -> void:
	super()
	id = "graybox"
	title = "Spectator playground"
	spawn = {"at":Vector2(0,250),"alt":14.0,"heading":0.0}
	land.outer_edge = Vector4(0,0,2600,850)
	layers.merge({"trees":false,"balloons":false,"traffic":0},true)
	flora.flower_fields = []
	paint.hour = 10.4
	paint.erase("morning_mist")
	paint.haze_end = 1.05
	paint.haze_curve = 0.8
	for key in ["tidal_rocks","keep_track","fort_track","strand_bay","shell_bay"]:
		paint.ground.erase(key)
	for key in ["skylight","strand_bay","shell_bay"]:
		paint.sea.erase(key)
	const Buttresses = preload("res://studies/graybox/buttresses.gd")
	pieces.append({"piece":Buttresses,"level":Field.SEA_Y,"at":Buttresses.CREST})
	const Meadow = preload("res://studies/graybox/meadow.gd")
	pieces.append({"piece":Meadow,"level":Field.SEA_Y,"at":Meadow.CENTER})
	for isle in [Vector4(-1120,-460,45,1.25),Vector4(-380,-630,-21,0.65),
			Vector4(520,-940,65,1.7),Vector4(1300,340,25,1.1),Vector4(-240,1010,-58,1.6)]:
		pieces.append({"piece":get_script(),"level":Field.SEA_Y,
			"at":Vector2(isle.x,isle.y),"heading":isle.z,"scale":isle.w})

static func reach() -> Rect2:
	return Rect2(-300,-180,600,360)

static func terrace(x: float, z: float) -> Vector2:
	var d := Vector2(x/298.0,(z+18.0*sin(x*0.027))/160.0).length()
	var h := (78.0+0.16*x+7.0*sin(x*0.06))*(1.0-smoothstep(0.28,0.92,d))
	return Vector2(1.0-smoothstep(0.89,1.0,d),h-5.0)
