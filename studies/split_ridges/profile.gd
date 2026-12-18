extends "res://scripts/endless/world/profiles/stunt_park.gd"

const Ridge = preload("res://studies/split_ridges/ridge.gd")
const START := Vector2(-12,-102)

func _init() -> void:
	super()
	id = "split_ridges"
	title = "Split Ridges"
	land.outer_edge = Vector4(0,-1700,4850,1250)
	layers.merge({"trees":false,"balloons":false,"traffic":0},true)
	flora["isles_stream"] = true
	for key in ["tidal_rocks","keep_track","fort_track","strand_bay","shell_bay"]:
		paint.ground.erase(key)
	for key in ["skylight","strand_bay","shell_bay"]:
		paint.sea.erase(key)
	paint.hour = 10.4
	paint.haze_end = 1.03
	paint.haze_curve = 0.8
	paint.erase("morning_mist")
	_layout()

func _layout() -> void:
	flora.turf_washes.meadow_wash = Vector4(0,0,1.0/460.0,1.0/840.0)
	flora.turf_washes.dune_wash = Vector4(-620,-1020,1.0/350.0,1.0/550.0)
	flora.turf_washes.glen_wash = Vector4(610,-940,1.0/340.0,1.0/520.0)
	flora.flower_fields = [
		{"kind":"pink","heart":1.18,"feather":7.0,"keep":0.60,"spine":[Vector3(-112,-82,10),Vector3(-15,-54,6)]},
		{"kind":"buttercup","heart":1.12,"feather":9.0,"keep":0.6,"spine":[Vector3(-36,-65,7),Vector3(12,-78,9)]},
		{"kind":"daisy","heart":1.12,"feather":7.0,"keep":0.6,"spine":[Vector3(0,-29,7),Vector3(62,-99,9)]},
		{"kind":"lupine","heart":1.1,"feather":9.0,"keep":0.54,"spine":[Vector3(-78,71,14),Vector3(-36,335,12)]},
	]
	spawn = {"at":START,"alt":15.0,"heading":1.0}
	# Three Arches, its eastern blade, the low gables, and the bridge.
	_ridge(0,0,0,1.0,1.0,1.0)
	_ridge(313,128,-90,0.65,0.46,0.79)
	_ridge(-142,-595,90,0.62,0.46,0.77)
	_ridge(76,-590,-90,0.58,0.29,0.61)
	_ridge(-612,-1025,77,0.86,0.74,0.32)
	_ridge(625,-940,0,1.0,0.8,0.77)
	_ridge(1170,-940,-90,0.66,0.48,0.67)
	# Split Head to the northwest. Both halves rise towards the channel.
	_ridge(-1390,-3560,90,1.12,0.88,1.09)
	_ridge(-1090,-3560,-90,0.92,0.64,0.93)
	_ridge(-2160,-2750,26,0.83,0.55,0.63)
	_ridge(-860,-4560,192,0.88,0.66,0.82)
	# Tall and short teeth of the Drums, backed by three lower shoulders.
	_ridge(1390,-3470,90,0.52,0.34,0.96)
	_ridge(1620,-3470,-90,0.45,0.3,0.67)
	_ridge(890,-4120,-64,0.72,0.73,0.54)
	_ridge(2160,-4080,173,0.82,0.56,0.58)
	_ridge(2110,-2920,-102,0.86,0.73,0.73)

func _ridge(x: float,z: float,heading: float,across: float,along: float,tall: float) -> void:
	pieces.append({"piece":Ridge,"at":Vector2(x,z),"heading":heading,
		"across":across,"along":along,"tall":tall,"level":Field.SEA_Y})
