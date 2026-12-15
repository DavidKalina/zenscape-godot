extends "res://scripts/endless/world/profiles/wilderness.gd"
## The west is an authored island. The eastern mainland uses the original
## mountain recipe while its river valley and passes are being laid out.
func _init() -> void:
	super()
	id = "stunt_park"
	title = "Stunt Park"
	paint.sea["strand_bay"] = Vector3(3840,4270,850)
	paint.ground["strand_bay"] = paint.sea.strand_bay
	paint["alpine_lift"] = 180.0
	(paint.ground as Dictionary).merge({"alpine_lift":180.0,"turf_high":Vector2(215,245),
		"alpine_stone":Vector2(240,285),"summit_snow":Vector2(255,290)},true)
	flora["grass_tall"] = 1.25
	var flowers: Array = flora.get("flower_fields",[])
	flowers.append_array([
		{"kind":"pink","heart":1.1,"feather":7.0,"keep":0.50,"spine":[Vector3(3371,4343,8),Vector3(3403,4322,11),Vector3(3418,4292,5)]},
		{"kind":"buttercup","heart":1.16,"feather":6.0,"keep":0.64,"spine":[Vector3(3381,4306,6),Vector3(3414,4274,8)]},
		{"kind":"daisy","heart":1.2,"feather":5.0,"keep":0.57,"spine":[Vector3(3418,4253,5),Vector3(3446,4259,4)]},
		{"kind":"lupine","heart":1.1,"feather":7.0,"keep":0.52,"spine":[Vector3(3390,4221,6),Vector3(3411,4193,7)]},
		{"kind":"buttercup","heart":1.18,"feather":11.0,"keep":0.55,"spine":[Vector3(2400,2610,11),Vector3(2530,2490,16)]},
		{"kind":"pink","heart":1.1,"feather":9.0,"keep":0.49,"spine":[Vector3(2600,2570,17),Vector3(2660,2360,8)]},
	])
	flora["flower_fields"] = flowers
	land.merge({"coast_x":9620.0,"coast_z":4050.0,"coast_half":5500.0,
		"coast_corner":1100.0,"coast_ramp":1100.0,"coast_depth":630.0,
		"coast_wobble":345.0,"continent_lift":65.0,"continent_swing":45.0,
		"range_width":0.54,"range_band":Vector2(-0.68,-0.16),"peak_tall":Vector2(220,460),
		"ridge_crisp":0.36,"hill_tall":24.0,"snow":305.0,"outer_edge":Vector4(6200,4150,8100,2000),
		"ponds":0.0,"rivers":0.0},true)
	layers.merge({"peak":false,"splits":0.0,"arches":0.0,"tunnels":0.0,"stacks":0.0},true)
	spawn = {"at":Vector2(1466,4360),"alt":35.0,"heading":0.0}
