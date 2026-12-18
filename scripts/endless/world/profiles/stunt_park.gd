extends "res://scripts/endless/world/profiles/wilderness.gd"
## The Western Isles rise from an open seabed.
func _init() -> void:
	super()
	id = "stunt_park"
	paint.ground["isles_cliffs"] = load("res://assets/textures/isles_cliffs.png")
	if "--old-isles-grass" not in LaunchArgs.user_args():
		# Keep rolling shoulders in turf. Leave a short painted fringe
		# below the last blades before the exposed cliff starts.
		paint.ground["rock_up"] = 0.44
		paint.ground["thin_up"] = 0.62
		flora["grass_slope"] = Vector2(0.48,0.60)
		paint.ground["isles_sward"] = true
		# Centre and reciprocal radii in metres. Let the edges fade over water.
		var washes := PackedVector4Array([
			Vector4(3630,3525,1.0/640.0,1.0/320.0), # Across the Strand
			Vector4(2260,3420,1.0/460.0,1.0/275.0), # Summit seen from the Split
			Vector4(1980,4050,1.0/1170.0,1.0/560.0), # Both banks of the Split
		])
		for layer: Dictionary in [paint.ground,paint.get_or_add("far",{})]:
			layer["isles_wash"] = washes
			# The whole northbound view over Summit, from West Ridge to the Fold.
			layer["fold_bounds"] = Vector4(530,1360,3450,3240)
		paint.ground["isles_strokes"] = load("res://assets/textures/isles_sward.png")
		paint.ground["isles_breeze"] = load("res://assets/textures/isles_breeze.png")
		var args := LaunchArgs.user_args()
		# The stream-only comparisons leave the baked wind off.
		paint.ground["isles_breeze_on"] = "--no-mini-grass" not in args and "--old-isles-stream" not in args
	if "--old-meadow-rocks" not in LaunchArgs.user_args():
		paint.ground["tidal_rocks"] = Vector3(1920,6590,260)
	var basalt := "--crag-d" in LaunchArgs.user_args()
	if basalt or "--crag-b" in LaunchArgs.user_args() or "--crag-c" in LaunchArgs.user_args():
		paint.ground["crag_basalt"] = basalt
		paint.ground["crag_weathering"] = true
		paint.ground["crag_tex"] = load("res://assets/textures/crag.png")
	title = "Stunt Park"
	paint.sea["isles_blue"] = "--no-isles-blue" not in LaunchArgs.user_args()
	paint.sea["shell_bay"] = Vector3(2365,6730,633)
	paint.ground["shell_bay"] = paint.sea.shell_bay
	paint.sea["skylight"] = Vector2(1500,1400)
	paint.sea["strand_bay"] = Vector3(3840,4270,850)
	paint.ground["strand_bay"] = paint.sea.strand_bay
	# A fresh, spruce-shaded brook above the much bluer sea.
	paint["river"] = {
		"river_tint_shallow":Color("78a999"), "river_tint_mid":Color("407869"),
		"river_tint_deep":Color("254854"), "river_tint_low_sun":Color("72a493"),
		"river_light":1.45, "river_low_sun":Vector3(1.9,0.2,0.45),
		"river_bank_foam":Vector3(0.30,1.15,0.55), "river_bank_rim":Vector2(0.9,3.0),
	}
	paint.ground["fort_track"] = Vector2(1650.0,1230.0)
	paint["alpine_lift"] = 180.0
	(paint.ground as Dictionary).merge({"alpine_lift":180.0,"turf_high":Vector2(215,245),
		"alpine_stone":Vector2(240,285),"summit_amount":0.0},true)
	flora["grass_tall"] = 3.2
	flora["grass"] = 1.25
	flora["grass_silver"] = 0.6
	paint["meadow_tint"] = Vector3(0.98,0.16,0.85)
	# XZ centre and reciprocal reach in metres. Use the same washes
	# at every grass distance.
	flora["turf_washes"] = {
		"isles_green":"--no-isles-green" not in LaunchArgs.user_args(),
		"dune_wash":Vector4(3570,4260,1.0/650.0,1.0/1110.0),
		"glen_wash":Vector4(2410,2230,1.0/1240.0,1.0/1130.0),
		"meadow_wash":Vector4(1940,6290,1.0/940.0,1.0/910.0),
	}
	# Replace the inherited river light, leaving the older --look=old study alone.
	if preload("res://scripts/endless/look_nahanni.gd").wanted() and "--old-isles-light" not in LaunchArgs.user_args():
		_isles_light()
	var flowers: Array = flora.get("flower_fields",[])
	flowers.append_array([
		# High Falls, on the downhill side of the granite.
		{"kind":"pink","heart":1.12,"feather":7.0,"keep":0.58,"spine":[Vector3(3562,2424,7),Vector3(3605,2420,8),Vector3(3640,2401,7)]},
		{"kind":"lupine","heart":1.1,"feather":6.0,"keep":0.54,"spine":[Vector3(3652,2438,8),Vector3(3695,2406,8),Vector3(3748,2393,7)]},
		{"kind":"daisy","heart":1.12,"feather":9.0,"keep":0.54,"spine":[Vector3(3746,2357,6),Vector3(3790,2352,7)]},
		# Hidden Valley. The colours follow the outside of each bend.
		{"kind":"lupine","heart":1.08,"feather":8.0,"keep":0.46,"spine":[Vector3(3115,3522,8),Vector3(3180,3526,11),Vector3(3240,3516,6)]},
		{"kind":"pink","heart":1.18,"feather":9.0,"keep":0.58,"spine":[Vector3(3330,3452,8),Vector3(3400,3446,13),Vector3(3460,3459,6)]},
		{"kind":"buttercup","heart":1.04,"feather":7.0,"keep":0.50,"spine":[Vector3(3550,3536,9),Vector3(3625,3578,10)]},
		{"kind":"daisy","heart":1.10,"feather":7.0,"keep":0.54,"spine":[Vector3(3760,3589,8),Vector3(3840,3572,12),Vector3(3890,3557,6)]},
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
	flora["flower_fields"] = flowers
	# Keep the flight boundary independent of the authored coast.
	land.merge({"coast_x":2350.0,"coast_z":3850.0,"coast_half":5200.0,
		"coast_depth":0.0,"continent_lift":-240.0,"continent_swing":0.0,
		"hill_tall":0.0,"mountains":0.0,"peaks":0.0,"valleys":0.0,
		"outer_edge":Vector4(2350,3850,5200,1600),"ponds":0.0,"rivers":0.0,"snow":10000.0},true)
	layers.merge({"peak":false,"splits":0.0,"arches":0.0,"tunnels":0.0,"stacks":0.0},true)
	spawn = {"at":Vector2(1466,4360),"alt":35.0,"heading":0.0}

func _isles_light() -> void:
	# Start in low light. As the valley mist clears, the more distant
	# islands come into view through the blue daytime haze.
	paint["mood"] = "alpine_morning"
	paint["hour"] = 7.3
	paint["morning_mist"] = {"haze_end":0.45,"haze_curve":0.5}
	paint["haze_end"] = 0.82
	paint["haze_curve"] = 0.60
	paint["glow"] = Vector2(0.21,1.45)
	if flora.turf_washes.isles_green:
		paint["meadow_tint"] = Vector3(1.04,0.31,0.95)
	if paint.sea.isles_blue:
		# Clear water over the shelf, grading from turquoise to open blue.
		(paint.sea as Dictionary).merge({
			"tint_shallow":Color(0.25,0.79,0.73),"tint_mid":Color(0.04,0.53,0.61),
			"tint_deep":Color(0.025,0.33,0.46),"tint_abyss":Color(0.015,0.20,0.32),
			"glitter":1.28,"glitter_filter":0.77,
		},true)
