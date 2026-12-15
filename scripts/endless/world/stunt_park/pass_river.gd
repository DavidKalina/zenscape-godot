extends RefCounted
## The eastern watershed in Stunt Park. Rows run downstream as in Nahanni:
## x, z, floor above sea, floor half-width, left wall, right wall, spurs,
## then the water's own half-width. All distances are metres.
const Nahanni = preload("res://scripts/endless/world/profiles/nahanni.gd")
const MAIN := [
	[8720,150,620,305,0.06,0.18,0,14],
	[8590,480,592,180,0.26,0.46,0.18,18],
	[8820,700,517,152,0.48,0.57,0.06,27],
	[9060,880,500,191,0.23,0.44,0,65],
	[9170,1160,500,305,0.15,0.12,0,188],
	[8930,1350,500,237,0.34,0.20,0,108],
	[8730,1430,498,142,0.53,0.15,0,35],
	# The lake feeds a westward sweep behind the headwall.
	[8340,1590,452,151,0.20,0.62,0.31,30],
	[7900,1400,414,182,0.58,0.26,0.42,24],
	[7490,1830,388,236,0.16,0.11,0.08,29],
	[7410,2180,362,157,0.35,0.70,0.31,24],
	[7820,2400,330,121,0.80,0.30,0.27,29],
	[8090,2530,316,158,0.37,0.26,0.17,36],
	[8290,2790,300,205,0.49,0.12,0.05,44],
	# The two controls either side of the step carry its full drop.
	[8360,3075,273,110,1.60,1.55,0,37],
	[8420,3245,197,105,1.65,1.78,0,41],
	[8550,3470,191,147,0.45,0.36,0.08,56],
	[8720,3650,185,154,0.38,0.09,0.08,38],
	# Long Narrows. The wall shares above one give the gorge its tighter bends.
	[8490,3880,176,96,1.47,1.20,0,33],
	[8130,4000,165,63,1.82,1.94,0,26],
	[7880,3920,156,79,1.67,1.88,0,27],
	[7660,4100,151,54,1.87,1.72,0,23],
	[7730,4450,137,69,1.62,1.92,0,28],
	[7370,4650,120,58,1.86,1.82,0,25],
	[7030,4730,111,104,1.56,1.80,0.01,30],
	[7080,5080,96,144,0.86,0.71,0.07,36],
	# The valley widens into a landing meadow on the outside of the turn.
	[7440,5260,87,290,0.17,0.36,0.23,44],
	[7800,5400,75,312,0.38,0.26,0.21,37],
	[8010,5700,68,298,0.30,0.02,0.07,45],
	[7900,6030,57,465,0.04,0.03,0.03,60],
	[7590,6160,48,380,0.02,0.30,0.14,43],
	[7280,6460,38,284,0.49,0.14,0.24,29],
	[6910,6550,28,249,0.17,0.51,0.18,31],
	# The main channel between the two bars, down to the sound.
	[6570,6380,24,334,0.13,0.16,0.04,36],
	[6380,6370,21,370,0.02,0.07,0,43],
	[6090,6500,14,398,0,0,0,35],
	[5850,6740,9,417,0,0,0,39],
	[5530,6810,6,392,0,0,0,44],
	[5310,6990,0,414,0,0,0,60],
	[4950,7040,-10,460,0,0,0,80],
]

# Level shelves at the heads of the side valleys. Each spillway keeps the
# wide water away from the first steep descent.
const GARDEN := [
	[10270,1970,520,361,0.25,0.29,0,210],
	[10150,2250,520,476,0.15,0.07,0,314],
	[9800,2400,520,382,0.43,0.04,0,188],
	[9480,2420,517,201,0.80,0.30,0.07,32],
	[9090,2640,445,138,0.68,0.22,0.17,22],
	[8680,2560,357,93,1.30,1.37,0,15],
	[8290,2790,322,112,0.04,0.04,0,20],
]
const HIDDEN := [
	[10450,4550,330,470,0.65,0.21,0,309],
	[10000,4420,330,540,0.51,0.06,0,359],
	[9730,4290,330,421,0.20,0.13,0,286],
	[9470,4350,329,225,0.49,0.32,0.05,72],
	[9170,4210,310,117,0.83,0.65,0.18,25],
	[8970,3910,240,88,1.19,1.37,0,21],
	[8720,3650,208,126,0.13,0.10,0,24],
]

# LandField takes the lowest floor, but the closest channel. Keep the two
# arms' floors about 36 m above the floodplain to cut their channels into
# MAIN without the 40 m smooth join dropping the bars below sea level.
const NORTH_ARM := [
	[6570,6380,60,145,0,0,0,28],
	[6290,6160,54,164,0,0,0,22],
	[6030,6230,49,144,0,0,0,24],
	[5770,6510,45,153,0,0,0,31],
	[5510,6550,41,148,0,0,0,26],
	[5220,6810,31,157,0,0,0,36],
]
const SOUTH_ARM := [
	[6380,6370,57,145,0,0,0,31],
	[6250,6700,52,154,0,0,0,19],
	[6010,6900,48,132,0,0,0,26],
	[5680,6970,42,156,0,0,0,23],
	[5490,7100,39,142,0,0,0,35],
	[5130,7160,25,144,0,0,0,52],
]

static func apply(land: Dictionary) -> void:
	var widths := PackedFloat32Array()
	var vale := _channel(MAIN,widths)
	var lip := Nahanni._way_near(vale,Vector2(8390,3160))
	for line: Array in [GARDEN,HIDDEN,NORTH_ARM,SOUTH_ARM]:
		vale.append_array(_channel(line,widths))
	land.merge({
		"vale":vale,"vale_widths":widths,"vale_river":30.0,
		"vale_slope":0.36,"vale_ease":330.0,"vale_keep":0.06,"vale_warp":38.0,
		"vale_wall":95.0,"vale_relief":18.0,"vale_knoll":23.0,"vale_hummock":3.0,
		"vale_falls":PackedFloat32Array([0,lip,70,90,90]),
	},true)

## Only the main watercourse, in the field's frame before the valley warp.
static func route() -> PackedFloat32Array:
	return _channel(MAIN,PackedFloat32Array())

## Keep Nahanni's rounded plan and walls. Interpolate grade and water width
## by distance between the exact control rows so neither overshoots a bend
## and the level expanses stay level right up to their outlets.
static func _channel(line: Array, widths: PackedFloat32Array) -> PackedFloat32Array:
	var rows := Nahanni._curve(line)
	widths.append(float(line[0][7]))
	var start := 0
	for i in range(1,line.size()):
		var a: Array = line[i-1]
		var b: Array = line[i]
		var end := start+9
		while end < rows.size()-9 and (rows[end] != b[0] or rows[end+1] != b[1]):
			end += 9
		var length := rows[end+7]-rows[start+7]
		for j in range(start+9,end+1,9):
			var t := (rows[j+7]-rows[start+7])/length
			rows[j+2] = lerpf(a[2],b[2],t)
			widths.append(lerpf(a[7],b[7],t))
		start = end
	return rows
