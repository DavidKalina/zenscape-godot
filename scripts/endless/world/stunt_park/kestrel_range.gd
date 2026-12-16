extends RefCounted
## The Kestrel watershed. Its rivers feed two different coasts. All rows
## follow the current, from the pass or tarn down to the sea. Each gives
## X, Z, floor above sea, floor half-width, left and right wall, spurs,
## then the channel half-width.
const Valley = preload("res://scripts/endless/world/stunt_park/pass_river.gd")
const Nahanni = preload("res://scripts/endless/world/profiles/nahanni.gd")
const Meadow = preload("res://scripts/endless/world/stunt_park/kestrel_meadow.gd")
const SHORE := 8340.0
const FALL := Vector2(12700,2600)
const MAIN := [
	# The notch between the twin summits leads down to a hooked lake.
	[15260,1050,591,154,0.63,0.53,0.0,19],
	[15170,1140,590,148,0.42,0.47,0.0,58],
	[15083,1180,589,110,0.83,0.58,0.0,21],
	[15073,1310,553,80,0.7,0.84,0.0,7],
	[14950,1430,520,86,0.9,0.85,0.16,8],
	[14700,1590,463,95,0.54,0.95,0.04,14],
	[14610,1800,393,155,0.41,0.35,0.12,19],
	[14550,1980,354,246,0.2,0.36,0.0,39],
	[14420,2110,352,354,0.03,0.4,0.0,161],
	[14140,2020,352,428,0.07,0.62,0.0,278],
	[13890,1900,352,334,0.0,0.52,0.0,209],
	[13610,2010,352,234,0.18,0.85,0.0,88],
	[13540,2220,352,150,0.5,0.27,0.0,35],
	[13610,2430,332,122,0.71,0.45,0.12,25],
	[13440,2630,308,240,0.1,0.22,0.18,37],
	[13140,2690,285,203,0.17,0.57,0.1,29],
	# A short straight gathers the drop into a single west-facing step.
	[12930,2610,270,112,0.8,1.25,0.0,24],
	[12780,2600,260,68,1.51,1.64,0.0,11],
	[12620,2600,181,94,1.67,1.73,0.0,17],
	[12460,2620,173,130,1.2,1.31,0.0,60],
	# The river bends out of sight several times through the gorge.
	[12240,2760,159,66,1.65,1.97,0.0,35],
	[12220,3010,145,46,1.86,1.58,0.0,29],
	[12030,3150,131,65,1.42,1.83,0.0,33],
	[11770,3200,119,39,1.93,1.8,0.0,23],
	[11670,3390,105,74,1.7,1.45,0.0,37],
	[11750,3600,94,42,1.9,1.9,0.0,27],
	[11600,3780,84,49,1.52,1.69,0.0,32],
	[11350,3710,72,97,1.1,1.32,0.0,28],
	[11120,3790,62,191,0.67,0.34,0.26,35],
	# Open flats along the outside of the long southward sweep.
	[10980,4060,49,352,0.16,0.0,0.04,46],
	[10730,4210,43,475,0.0,0.03,0.0,36],
	[10420,4200,40,452,0.07,0.01,0.0,48],
	[10130,4060,36,317,0.32,0.04,0.03,34],
	[9900,3935,27,177,0.55,0.31,0.12,47],
	[9650,3970,17,232,0.09,0.15,0.05,49],
	[9420,4125,9,235,0.23,0.16,0.0,57],
	[9190,4140,3,290,0.37,0.1,0.0,75],
	[8870,4050,-18,317,0.29,0.44,0.0,105],
	[8550,4100,-28,375,0.24,0.24,0.0,124],
]

# The long way round from the low meadows. A shallow, grass-lined fork
# rises toward a saddle in the central ridge, and over to the east coast.
const FORK := [
	[14600,4180,388,120,0.44,0.7,0.1,5],
	[14200,4070,347,114,0.85,0.58,0.03,8],
	[13860,4250,267,136,0.45,0.11,0.22,13],
	[13750,4700,236,335,0.0,0.03,0.03,21],
	[13330,4940,211,364,0.05,0.16,0.0,31],
	[12900,4840,191,182,0.57,0.65,0.24,16],
	[12530,4900,161,110,0.32,0.94,0.13,23],
	[12200,5200,133,281,0.12,0.34,0.14,28],
	[11750,5210,112,211,0.54,0.12,0.16,19],
	[11350,5030,92,120,0.75,0.95,0.16,24],
	[11280,4680,80,137,0.24,0.56,0.17,19],
	[11020,4380,77,220,0.2,0.04,0.0,24],
	[10730,4210,76,225,0.0,0.0,0.0,29],
]

# A fjord cut into the opposite shore leaves a divide south of the fork.
const INLET := [
	[14450,5940,202,90,1.0,0.45,0.06,9],
	[14180,5690,150,123,0.96,0.83,0.13,23],
	[13790,5860,87,128,0.24,0.68,0.22,30],
	[13580,6220,21,159,0.76,0.95,0.0,45],
	[13220,6450,-25,281,0.62,0.75,0.0,85],
	[12830,6400,-39,207,1.0,1.0,0.0,121],
	[12460,6620,-60,255,1.0,0.7,0.0,172],
	[12360,7130,-81,366,0.04,0.09,0.0,252],
	[12050,7630,-90,520,0.1,0.0,0.0,325],
]

# Across the northern plateau the ridge opens onto a deep hook of sea.
const NORTH := [
	[10410,2510,317,161,0.35,0.13,0.1,14],
	[10480,2120,230,119,0.72,0.94,0.0,19],
	[10860,1940,134,124,0.47,0.84,0.12,22],
	[11200,1520,68,210,0.93,0.63,0.16,52],
	[11100,1130,-17,160,1.15,0.64,0.0,59],
	[10600,800,-63,284,0.51,0.76,0.0,128],
	[10470,530,-102,470,0.46,0.51,0.0,216],
	[10700,100,-118,422,0.86,0.21,0.0,254],
	[10800,-370,-128,530,0.31,0.17,0.0,217],
]

const EAST := [
	[14800,4100,390,108,0.12,0.73,0.0,6],
	[15070,3890,268,129,0.65,0.34,0.1,17],
	[15170,3440,141,130,0.78,0.73,0.0,21],
	[15450,3350,75,168,0.34,0.71,0.06,29],
	[15750,3470,-21,220,0.26,0.51,0.0,58],
	[16080,3250,-42,315,0.64,0.96,0.0,152],
	[16690,2980,-65,462,0.81,0.58,0.0,180],
]

# A sawtooth above the lake, a split ridge between the two valleys and
# paired rocky shoulders funneling a flight through the southwest inlet.
const FINS := [
	# Buttresses spring from the two banks either side of the lip.
	{"at":Vector2(12701,2552),"heading":64,"length":116,"width":51,"top":21,"tall":34,"face":1,"bend":-9},
	{"at":Vector2(12639,2543),"heading":116,"length":127,"width":42,"top":9,"tall":54,"face":1,"bend":7},
	{"at":Vector2(12706,2656),"heading":147,"length":106,"width":40,"top":12,"tall":29,"face":-1,"bend":-7},
	{"at":Vector2(12638,2653),"heading":73,"length":119,"width":33,"top":13,"tall":24,"face":-1,"bend":-11},
	{"at":Vector2(13900,1490),"heading":109,"length":990,"width":202,"top":59,"tall":173,"face":1,"bend":42},
	{"at":Vector2(14440,1610),"heading":114,"length":380,"width":97,"top":33,"tall":117,"face":1,"bend":-25},
	{"at":Vector2(14840,1225),"heading":36,"length":550,"width":161,"top":42,"tall":186,"face":1,"bend":38},
	{"at":Vector2(15140,1630),"heading":38,"length":690,"width":209,"top":37,"tall":224,"face":-1,"bend":-36},
	{"at":Vector2(13060,3670),"heading":60,"length":1470,"width":305,"top":78,"tall":221,"face":0,"bend":87,
		"notch_at":0.18,"notch_half":103,"notch_floor":0.05},
	{"at":Vector2(12830,3955),"heading":64,"length":825,"width":142,"top":44,"tall":106,"face":-1,"bend":50},
	{"at":Vector2(13540,3435),"heading":26,"length":410,"width":90,"top":26,"tall":95,"face":1,"bend":12},
	{"at":Vector2(11990,6810),"heading":27,"length":705,"width":191,"top":43,"tall":125,"face":1,"bend":-35},
	{"at":Vector2(12850,6870),"heading":5,"length":515,"width":162,"top":40,"tall":101,"face":-1,"bend":29},
]

static func apply(world: RefCounted) -> void:
	var widths := PackedFloat32Array()
	var vale := Valley._channel(MAIN,widths)
	var lip := Nahanni._way_near(vale,FALL)
	for branch: Array in [FORK,INLET,NORTH,EAST]:
		vale.append_array(Valley._channel(branch,widths))
	world.land.merge({
		"coast_x":12550.0,"coast_z":3820.0,"coast_half":4510.0,"coast_corner":2830.0,
		"coast_ramp":1030.0,"coast_depth":740.0,"coast_wobble":472.0,
		"continent_lift":64.0,"continent_swing":36.0,"hill_tall":22.0,
		"peak_tall":Vector2(223,468),"range_width":0.49,"range_band":Vector2(-0.68,-0.14),
		"ridge_crisp":0.44,"valleys":0.0,"ponds":0.0,"snow":10000.0,
		"vale_shore":SHORE,"vale":vale,"vale_widths":widths,"vale_river":48.0,
		"vale_slope":0.36,"vale_ease":328.0,"vale_keep":0.045,"vale_warp":39.0,
		"vale_wall":103.0,"vale_relief":22.0,"vale_knoll":29.0,"vale_hummock":3.4,
		"vale_fins":Nahanni._fin_rows(FINS),"vale_falls":PackedFloat32Array([0,lip,74,80,80]),
		"outer_edge":Vector4(7590,3800,9950,2200)
	},true)
	# The two landing shelves sit just above their respective flood plains.
	world.pieces.append_array([
		{"piece":Meadow,"at":Vector2(10520,3945),"level":22.0},
		{"piece":Meadow,"at":Vector2(13320,4660),"level":199.0,"heading":5.0,"along":1.17,"tall":1.5},
	])
	world.flora["meadow_glides"] = [
		[Vector2(10257,3945),Vector2(10810,3945)],
		[Vector2(13047,4684),Vector2(13621,4634)]
	]
	world.flora.merge({"upland_from_x":SHORE,"tree_line":Vector2(405,552),
		"scatter":1.25,"scatter_lone":0.54},true)
	world.paint.merge({"alpine_lift":479.0,"river_rush":1.0,"river_silt":1.0},true)
	world.paint.ground.merge({"upland_from_x":SHORE,"alpine_lift":479.0,
		"turf_high":Vector2(433,588),"alpine_stone":Vector2(482,681),
		"summit_amount":0.0,"river_shingle":load("res://assets/textures/river_shingle.png")},true)
