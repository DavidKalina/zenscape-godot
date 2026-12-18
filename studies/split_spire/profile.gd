extends "res://studies/split_ridges/profile.gd"
const Spire = preload("res://studies/split_spire/spire.gd")
const Strand = preload("res://studies/split_spire/strand.gd")
const BAY := Vector2(1310,-541)

func _layout() -> void:
	title = "The Split Spire"
	spawn = {"at":Vector2(0,2190),"heading":0.0,"alt":568.0}
	land.outer_edge = Vector4(-220,-400,5460,1380)
	paint.hour = 14.3
	paint.still = true
	paint.haze_end = 1.18
	paint.haze_curve = 1.33
	paint.meadow_tint = Vector3(1.11,0.07,1.28)
	paint.alpine_lift = 555.0
	paint.ground.merge({"alpine_lift":555.0,"turf_high":Vector2(565,640),
		"alpine_stone":Vector2(585,680),"summit_snow":Vector2(675,860),
		"rock_tint":Vector3(0.94,1.02,1.19),"cliff_material":true,
		"rock_up":0.52,"thin_up":0.66},true)
	paint.sea.merge({"shore_foam":4.6,"wash_depth":10.0,"foam":1.21,"water_light":1.53,"glitter":1.72,
		"strand_bay":Vector3(BAY.x,BAY.y,542.0)},true)
	paint.ground.strand_bay = paint.sea.strand_bay
	flora.turf_washes.meadow_wash = Vector4(-518,-43,1.0/1020.0,1.0/730.0)
	flora.turf_washes.dune_wash = Vector4(1435,-511,1.0/360.0,1.0/531.0)
	flora.turf_washes.glen_wash = Vector4(-1006,930,1.0/459.0,1.0/435.0)
	flora.flower_fields = [
		{"kind":"pink","paint":1.13,"heart":1.18,"feather":17.0,"keep":0.60,"spine":[Vector3(-1130,253,21),Vector3(-725,190,26),Vector3(-592,89,17),Vector3(-418,18,19)]},
		{"kind":"daisy","paint":0.82,"heart":1.1,"feather":7.0,"keep":0.58,"spine":[Vector3(-262,-130,9),Vector3(-222,-157,6),Vector3(-181,-231,7)]},
		{"kind":"buttercup","paint":0.82,"heart":1.1,"feather":9.0,"keep":0.62,"spine":[Vector3(-370,-62,11),Vector3(-282,-121,9),Vector3(-212,-226,7)]},
		{"kind":"magenta","paint":1.17,"heart":1.06,"feather":18.0,"keep":0.60,"spine":[Vector3(-630,390,11),Vector3(-452,380,12),Vector3(-343,335,15)]},
		{"kind":"buttercup","paint":1.06,"heart":1.10,"feather":22.0,"keep":0.58,"spine":[Vector3(-546,173,8),Vector3(-462,141,14),Vector3(-329,78,12)]},
		{"kind":"lupine","paint":0.82,"heart":1.1,"feather":17.0,"keep":0.58,"spine":[Vector3(-978,974,8),Vector3(-898,1047,10)]},
	]
	pieces.append({"piece":Spire,"at":Vector2.ZERO,"level":Field.SEA_Y})
	pieces.append({"piece":Strand,"at":BAY,"heading":-24.0,"level":Field.SEA_Y})
	# Interleave the fronts of the two blades, stepping down to the sea.
	_fin(-96,124,76,1.20,2.04,1.49)
	_fin(-178,306,76,1.10,1.75,1.20)
	_fin(-367,438,80,1.04,1.36,0.88)
	_fin(116,81,-72,1.21,1.20,1.16)
	_fin(152,246,-74,1.05,1.02,0.87)
	# The broch and the two separated teeth, west of the low shoulder.
	_ridge(-1048,926,-64,0.63,0.41,0.53)
	_fin(-1940,154,56,0.69,0.47,0.61)
	_fin(-1668,241,61,0.56,0.42,0.43)
	# The high crossing spans a ship lane. The near pair frames the arch.
	_ridge(-2376,-737,90,0.93,0.56,0.90)
	_ridge(-1650,-737,-90,0.82,0.44,0.79)
	_ridge(468,868,90,0.67,0.39,0.56)
	_ridge(954,868,-90,0.57,0.40,0.52)
	_fin(55,1296,67,0.79,0.49,0.20)
	_fin(173,1294,-64,0.80,0.46,0.17)
	# The back of the orbit opens into a second, much more distant group.
	_ridge(-2015,-1940,123,0.77,0.55,0.68)
	_ridge(-2338,-2170,115,0.53,0.35,0.84)
	_ridge(-987,-2298,47,0.97,0.69,0.66)
	_ridge(552,-1992,-53,0.74,0.66,0.49)
	_ridge(1616,-1741,-75,0.91,0.69,0.69)
	_ridge(-1930,-3890,88,1.24,0.86,1.17)
	_ridge(-1550,-3870,-82,1.0,0.62,0.93)
	_ridge(956,-4110,128,1.16,0.74,0.96)
	_ridge(1890,-3620,-80,0.84,0.72,1.24)
	_ridge(2180,-3500,-82,0.56,0.51,0.77)
	_ridge(2122,1927,-144,0.78,0.74,0.92)
	_ridge(-1723,2761,114,0.82,0.83,1.04)


func _fin(x: float,z: float,heading: float,across: float,along: float,tall: float) -> void:
	pieces.append({"piece":preload("res://studies/split_spire/fin.gd"),"at":Vector2(x,z),
		"heading":heading,"across":across,"along":along,"tall":tall,"level":Field.SEA_Y})
