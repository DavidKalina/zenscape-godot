extends "res://scripts/endless/world/profiles/wilderness.gd"
## The Western Isles and the Nahanni watershed share one sea and terrain field.
const MAINLAND := 4600.0

func _init() -> void:
	super()
	id = "stunt_park"
	if "--old-isles-grass" not in LaunchArgs.user_args():
		paint.ground["isles_sward"] = true
		paint.ground["isles_strokes"] = load("res://assets/textures/isles_sward.png")
	if "--old-meadow-rocks" not in LaunchArgs.user_args():
		paint.ground["tidal_rocks"] = Vector3(1920,6590,260)
	var basalt := "--crag-d" in LaunchArgs.user_args()
	if basalt or "--crag-b" in LaunchArgs.user_args() or "--crag-c" in LaunchArgs.user_args():
		paint.ground["crag_basalt"] = basalt
		paint.ground["crag_weathering"] = true
		paint.ground["crag_tex"] = load("res://assets/textures/crag.png")
	title = "Stunt Park"
	paint.sea["isles_blue"] = "--no-isles-blue" not in LaunchArgs.user_args()
	paint.sea["far_inlet"] = true
	paint.sea["shell_bay"] = Vector3(2365,6730,633)
	paint.ground["shell_bay"] = paint.sea.shell_bay
	paint.ground["keep_track"] = Vector2(2600.0,6960.0)
	paint.sea["skylight"] = Vector2(1500,1400)
	paint.sea["strand_bay"] = Vector3(3840,4270,850)
	paint.ground["strand_bay"] = paint.sea.strand_bay
	paint.ground["fort_track"] = Vector2(1650.0,1230.0)
	paint["alpine_lift"] = 566.0
	paint["river_rush"] = 1.0
	paint["river_silt"] = 1.0
	(paint.ground as Dictionary).merge({"alpine_lift":566.0,"turf_high":Vector2(510,690),
		"alpine_stone":Vector2(540,790),"summit_snow":Vector2(700,950)},true)
	flora["tree_line"] = Vector2(440,585)
	flora["upland_from_x"] = MAINLAND
	flora["scatter"] = 1.25
	flora["scatter_lone"] = 0.54
	paint.ground["upland_from_x"] = MAINLAND
	paint.ground["river_shingle"] = load("res://assets/textures/river_shingle.png")
	flora["grass_tall"] = 3.2
	flora["grass"] = 1.25
	flora["grass_silver"] = 0.6
	paint["meadow_tint"] = Vector3(0.98,0.16,0.85)
	# XZ centre and reciprocal reach in metres. Use the same washes
	# at every grass distance, fading out before the eastern mainland.
	flora["turf_washes"] = {
		"isles_green":"--no-isles-green" not in LaunchArgs.user_args(),
		"lake_wash":Vector4(9780,4780,1.0/475.0,1.0/302.0),
		"garden_wash":Vector4(9620,2480,1.0/490.0,1.0/380.0),
		"dune_wash":Vector4(3570,4260,1.0/650.0,1.0/1110.0),
		"glen_wash":Vector4(2410,2230,1.0/1240.0,1.0/1130.0),
		"meadow_wash":Vector4(1940,6290,1.0/940.0,1.0/910.0),
	}
	var flowers: Array = flora.get("flower_fields",[])
	# Authored drifts share the same spatial index across the two regions.
	flowers.append_array([
		# Strand. A pink seam in the lee of the dunes, white near the sand.
		{"kind":"pink","heart":1.12,"feather":7.0,"keep":0.54,"spine":[Vector3(3372,4343,10),Vector3(3418,4292,8)]},
		{"kind":"daisy","heart":1.16,"feather":6.0,"keep":0.56,"spine":[Vector3(3418,4253,10),Vector3(3446,4259,7)]},
		{"kind":"lupine","heart":1.10,"feather":6.0,"keep":0.46,"spine":[Vector3(3390,4221,9),Vector3(3411,4193,8)]},
		# Fold. Long bands crossing the flanks of the trough.
		{"kind":"buttercup","heart":1.18,"feather":10.0,"keep":0.54,"spine":[Vector3(2400,2610,14),Vector3(2530,2490,19)]},
		{"kind":"pink","heart":1.10,"feather":9.0,"keep":0.49,"spine":[Vector3(2600,2570,17),Vector3(2660,2360,11)]},
		{"kind":"lupine","heart":1.05,"feather":8.0,"keep":0.45,"spine":[Vector3(1941,2683,10),Vector3(2002,2668,13)]},
		# Last Meadow. Follow the brow of the landing strip toward the bay.
		{"kind":"daisy","heart":1.15,"feather":6.0,"keep":0.62,"spine":[Vector3(2050,6252,9),Vector3(2090,6233,7)]},
		{"kind":"buttercup","heart":1.22,"feather":7.0,"keep":0.65,"spine":[Vector3(2041,6280,9),Vector3(2072,6254,12)]},
		{"kind":"lupine","heart":1.08,"feather":5.0,"keep":0.49,"spine":[Vector3(2070,6231,6),Vector3(2094,6216,8)]},
	])
	preload("res://scripts/endless/world/stunt_park/hanging_garden.gd").plant(flowers)
	# The Great Falls. Follow the low bank below the rapids.
	flowers.append({"kind":"lupine","heart":1.20,"feather":4.0,"keep":0.62,"spine":[Vector3(8374,3345,5),Vector3(8402,3403,6)]})
	preload("res://scripts/endless/world/stunt_park/hidden_lake.gd").plant(flowers)
	preload("res://scripts/endless/world/stunt_park/braids.gd").plant(flowers)
	preload("res://scripts/endless/world/stunt_park/far_side.gd").plant(flowers)
	flora["flower_fields"] = flowers
	land.merge({"coast_x":9620.0,"coast_z":4050.0,"coast_half":5500.0,
		"coast_corner":1100.0,"coast_ramp":1100.0,"coast_depth":630.0,
		"coast_wobble":345.0,"continent_lift":65.0,"continent_swing":45.0,
		"range_width":0.54,"range_band":Vector2(-0.68,-0.16),"peak_tall":Vector2(220,460),
		"ridge_crisp":0.36,"hill_tall":24.0,"snow":800.0,"outer_edge":Vector4(6200,4150,8100,2000),
		"ponds":0.0,"rivers":1.0,"vale_shore":MAINLAND,"hanging_garden":1.0,"long_narrows":1.0,"hidden_lake":1.0,"far_side":1.0},true)
	preload("res://scripts/endless/world/stunt_park/pass_river.gd").apply(land)
	preload("res://scripts/endless/world/stunt_park/pass_ridges.gd").apply(land)
	layers.merge({"peak":false,"splits":0.0,"arches":0.0,"tunnels":0.0,"stacks":0.0},true)
	spawn = {"at":Vector2(1466,4360),"alt":35.0,"heading":0.0}
