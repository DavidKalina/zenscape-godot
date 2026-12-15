extends "res://scripts/endless/world/profiles/wilderness.gd"
## The west is an authored island. The eastern mainland uses the original
## mountain recipe while its river valley and passes are being laid out.
func _init() -> void:
	super()
	id = "stunt_park"
	title = "Stunt Park"
	land.merge({"coast_x":9620.0,"coast_z":4050.0,"coast_half":5500.0,
		"coast_corner":1100.0,"coast_ramp":1100.0,"coast_depth":630.0,
		"coast_wobble":125.0,"outer_edge":Vector4(6200,4150,8100,2000),
		"ponds":0.0,"rivers":0.0},true)
	layers.merge({"peak":false,"splits":0.0,"arches":0.0,"tunnels":0.0,"stacks":0.0},true)
	spawn = {"at":Vector2(1456,4300),"alt":82.0,"heading":2.0}
