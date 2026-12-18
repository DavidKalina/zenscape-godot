extends RefCounted

const FLAG := {"world_seed":1,"off":["--isles=0"],"clear":25.0}
const STONE := {"world_seed":1,"off":["--isles=0","--ruins=0"],"clear":32.0}
const SLALOM := {"world_seed":1,"off":["--isles=0","--ruins=0"],"clear":48.0}
const OLD_FLAG := {"world_seed":1,"off":["--isles=0","--open-isles"],"clear":25.0}
const OPEN_FLAG := {"world_seed":1,"on":"--open-isles","off":["--isles=0"],"clear":25.0}

const ARCH := {"y":-40.0,"off":["--isles=0"],"clear":100.0,"reach":18000.0}
const CAVE := preload("res://scripts/endless/world/stunt_park/western_isles.gd").CAVE

const SITES := preload("res://scripts/endless/world/wilderness/placed.gd").COAST + [
	# High Falls. The arch straddles the tidal cut, with the broken
	# north aisle climbing the bank. The pool stays open on the west.
	["park/falls_arcade","gorge_ruin","",4080,2425,0,
	 {"off":["--isles=0","--ruins=0"],"y":0.0,"compact":true,"reach":1550.0,
	  "clear_line":[32.0,[[4010,2417],[4080,2425],[4160,2415]]],
	  "items":[
		["gothic_arch_b",4080,-51,2425,90,0,3.1],
		["gothic_buttress_a",4076,-43,2400,180,0,2.0],
		["gothic_lancet_wall_a",4080,-32,2382,90,0,2.15],
		["gothic_wall_c",4062,-31,2377,8,0,1.72],
		["gothic_turret_a",4051,-29,2371,18,0,2.35],
		["gothic_fallen_pier_a",4039,-35,2385,27,0,1.65],
		["gothic_wall_b",4081,-42,2450,85,0,2.0],
		["gothic_fallen_pier_a",4095,-34,2453,9,0,1.65],
	 ]}],
	# Last Meadow. Four bays of the Nahanni ridge cathedral on the southbound
	# climb. The portals start 10 m west of the nave axis and span 20 m.
	["park/meadow_cathedral","gorge_ruin","",1838.0,6728.0,0.0,
	 {"y":0.0,"on":"--open-isles","off":["--isles=0","--ruins=0"],"reach":1600.0,"compact":true,
	  "clear_line":[45.0,[[1838.0,6645.0],[1838.0,6810.0]]],
	  "items":[
		["gwall_portal_a",1828,69.2,6697,0,0,1],
		["gwall_plain_b",1808,70,6697,0,0,1],
		["gwall_plain_t_a",1808,88,6697,0,0,1],
		["gwall_plain_c",1848,64,6697,0,0,1],
		["gwall_edge_t_a",1848,82,6697,0,0,1],
		["cath_tower_base_a",1803,69.8,6697,0,0,1],
		["cath_tower_stage_a",1803,81.8,6697,0,0,1],
		["cath_tower_stage_a",1803,93.8,6697,0,0,1],
		["cath_tower_belfry_a",1803,105.8,6697,0,0,1],
		["cath_tower_crown_a",1803,119.8,6697,0,0,1],
		["cath_bay_a",1838,70.6,6707,0,0,1],
		["cath_bay_broken_a",1838,70.6,6721,180,0,1],
		["cath_bay_b",1838,70.6,6735,0,0,1],
		["cath_bay_a",1838,70.6,6749,180,0,1],
		# Torn aisle walls leave the middle open to light from the sea.
		["gwall_plain_b",1811,70,6699,270,0,0.825],
		["gwall_edge_t_a",1811,70,6715.5,270,0,0.825],
		["gwall_plain_t_a",1811,65,6757,90,0,0.825],
		["gwall_edge_t_a",1865,68,6715.5,90,0,0.825],
		["gwall_edge_t_a",1865,70,6740.5,90,0,0.825],
		["gwall_plain_c",1865,70,6740.5,270,0,0.825],
		["gwall_plain_t_a",1808,64,6759,0,0,1],
		["gwall_portal_a",1828,69.2,6759,0,0,1],
		["gothic_rose_gable_a",1838,104.9,6759,0,0,0.73],
		["gwall_plain_c",1848,70,6759,0,0,1],
		["gwall_edge_t_a",1848,88,6759,0,0,1],
	 ]}],
	# The low-tide abbey. Leave the east-west crossing open through the arch.
	["park/tidal_keep","gorge_ruin","",2600.0,6960.0,0.0,
	 {"off":["--isles=0","--ruins=0"],"clear":95.0,"y":0.0,"compact":true,
	  "items":[
		["gothic_arch_b",2589,-1.65,6960,90,0,2.18],
		["cath_bay_fallen_a",2626,-1.8,6923,-20,0,1.88],
		["gothic_buttress_a",2600,-1.8,6936,132,0,1.55],
		["gothic_fallen_pier_a",2560,-1.55,6934,10,0,1.9],
		["gothic_wall_b",2572,-2.25,6937,-8,0,1.55],
		["gothic_lancet_wall_a",2616,-1.6,7004,48,0,1.7],
		["gothic_pier_a",2594,-1.6,6993,25,0,1.75],
	 ]}],
	["park/strand_remnants","gorge_ruin","",3392,4178,0,
	 {"off":["--isles=0","--ruins=0"],"clear":20.0,"y":0.0,"compact":true,
	  "items":[
		["aqueduct_broken_a",3392,-26.6,4170,-10,0,0.85],
		["gothic_fallen_pier_a",3403,-27.3,4183,15,0,1.22],
		["gothic_wall_c",3383,-26.1,4179,25,0,1.24],
	 ]}],
	["park/southern_arch","southern_arch","",2130.0,5660.0,0.0,
	 {"y":-40.0,"off":["--isles=0"],"clear":210.0,"reach":18000.0}],
	["park/ravine_arch","southern_arch","ravine",2950.0,3095.0,90.0,ARCH],
	["park/crown_arch","southern_arch","tall",2190,1230,0,ARCH],
	["park/pass_arch","southern_arch","wide",1850,1890,90,ARCH],
	["park/fold_arch","southern_arch","tall",2040,2250,180,ARCH],
	["park/split_arch","southern_arch","wide",2070,4110,0,ARCH],
	["park/summit_cave","southern_arch","cave",CAVE.x,CAVE.y,CAVE.z,
	 {"y":-40.0,"on":"--open-isles","off":["--isles=0"],"clear":85.0,"reach":18000.0}],
	["park/weave_arch","southern_arch","tall",2350,4440,-90,ARCH],
	["park/elbow_arch","southern_arch","wide",2680,4930,90,ARCH],
	["park/skylight","skylight","",1500.0,1400.0,0.0,
	 {"y":-40.0,"off":["--isles=0"],"clear":165.0,"reach":18000.0}],
	["park/broken_crown","hill_fort","",1650.0,1230.0,0.0,
	 {"off":["--isles=0","--ruins=0"],"clear":127.0,"reach":18000.0}],

	# Northern ridges and the Sound.
	["park/north_tip","flight_gate","piers",2140,725,15,STONE],
	["park/crown_sock","flight_gate","sock",1936,1226,90,FLAG],
	["park/east_bluff","flight_gate","posts",2620,1200,-32,OLD_FLAG],
	["park/east_bluff","flight_gate","posts",3430,1100,-32,OPEN_FLAG],
	["park/high_pass","flight_gate","lean",2040,1730,22,STONE],
	["park/east_saddle","flight_gate","line",2880,1670,-12,FLAG],
	["park/west_watch","flight_gate","sock",1480,2160,20,FLAG],
	["park/sound","flight_gate","piers",3090,2400,35,STONE],

	# A low northbound run through the Fold. Turn back through the other span.
	["park/fold_span","flight_gate","hairpin",2510,2630,12,SLALOM],
	["park/fold_piers","flight_gate","piers",2485,2515,12,STONE],
	["park/fold_exit","flight_gate","posts",2465,2420,12,FLAG],

	["park/west_ridge","flight_gate","line",1570,2990,5,OLD_FLAG],
	["park/west_ridge","flight_gate","line",1030,2500,5,OPEN_FLAG],
	# The two ends of West Ridge. Leave the grass between them open.
	["park/north_lancets","gorge_ruin","",1112,2229,0,
	 {"on":"--open-isles","off":["--isles=0","--ruins=0"],"y":0.0,"compact":true,"clear":44.0,
	  "items":[
		["gothic_lancet_wall_a",1112,95.5,2229,12,0,2.05],
		["gothic_buttress_a",1129,97,2230,102,0,2.35],
		["gothic_vault_b",1091,91.5,2240,12,0,1.82],
		["gothic_wall_a",1081,89,2241,12,0,1.65],
		["gothic_fallen_pier_a",1119,92,2248,-25,0,1.45],
	 ]}],
	["park/cape_stair","gorge_ruin","",821,2582,0,
	 {"on":"--open-isles","off":["--isles=0","--ruins=0"],"y":0.0,"compact":true,"clear":25.0,
	  "items":[
		["gothic_turret_a",816,68,2582,-15,0,1.9],
		["gothic_wall_c",819,66.7,2594,76,0,1.6],
		["gothic_stairs_b",826,67,2584,75,0,1.6],
	 ]}],
	# A broken cloister down the Ravine ledge. The surviving cross arch
	# spans the east-west hollow. The photographer stands on the south wall.
	["park/ledge_cloister","gorge_ruin","",1510,2978,0,
	 {"on":"--open-isles","off":["--isles=0","--ruins=0"],"y":0.0,"compact":true,"clear":78.0,
	  "items":[
		["gothic_arch_b",1510,11.6,2978,90,0,1.85],
		["gothic_buttress_a",1504,12,2995,180,0,1.7],
		["gothic_wall_a",1519,12,2997,0,0,1.7],
		["gothic_wall_b",1534,10.5,2997,0,0,1.8],
		["gothic_fallen_pier_a",1547,10,2993,24,0,1.32],
		["gwall_edge_t_a",1510,15,2963,90,0,1.55],
		["gothic_lancet_wall_a",1510,35,2940,90,0,1.45],
		["cath_bay_broken_a",1505,46,2922,90,0,1.14],
		["gothic_wall_c",1521,40,2910,-9,0,1.62],
		["gothic_buttress_a",1488,46,2913,170,0,2.0],
	 ]}],
	# The last pier of the Split aqueduct stands just off the beach.
	["park/drowned_piers","gorge_ruin","",2367,3281,0,
	 {"on":"--open-isles","off":["--isles=0","--ruins=0"],"y":0.0,"compact":true,"clear":40.0,
	  "items":[
		["aqueduct_broken_a",2358,-35.5,3306,70,0,1.22],
		["aqueduct_span_a",2367,-47,3281,70,0,1.58],
		["aqueduct_stump_pier_a",2378,-42,3250,70,0,1.5],
		["gothic_fallen_pier_a",2349,-31,3306,112,0,1.55],
	 ]}],
	["park/summit","flight_gate","sock",2120,3430,45,OLD_FLAG],
	["park/summit","flight_gate","sock",2315,3410,45,OPEN_FLAG],
	["park/inlet","flight_gate","lean",2490,4050,40,STONE],
	["park/split_overlook","flight_gate","posts",1720,4150,0,FLAG],
	["park/south_weave","flight_gate","weave",3130,4820,12,SLALOM],
	["park/west_peak","flight_gate","sock",1780,4820,5,FLAG],
	# South Elbow. The hilltop faces the meadow, the ribs and the
	# flooded arcade open across the slope. Keep the saddle between them clear.
	["park/south_elbow","gorge_ruin","",2530,5170,0,
	 {"world_seed":1,"off":["--isles=0","--ruins=0"],"y":0.0,"compact":true,"clear":150.0,
	  "items":[
		# A low crossing along the foot of the north cliff.
		["gwall_river_a",2490,-46,5066,90,0,1.55],
		["gwall_window_t_a",2490,-18.1,5066,90,0,1.55],
		["gwall_edge_f_a",2490,-53,5035,90,0,1.15],
		# Twin ribs over the east shoulder, lancets looking out to sea.
		["flyer_pair_a",2603,4,5159,62,0,1.32],
		["gothic_buttress_a",2588,3,5130,158,0,2.1],
		# The broken side chapel and the high west gable.
		["gothic_lancet_wall_a",2456,11,5152,90,0,1.86],
		["gwall_edge_t_a",2396,12,5161,90,0,1.20],
		["gothic_buttress_a",2396,6,5141,90,0,2.25],
		["gothic_buttress_a",2458,20,5175,180,0,2.4],
		["gothic_rose_gable_a",2432,24,5170,0,0,2.08],
		["cath_tower_crown_a",2396,96.5,5170,0,0,1.55],
		["cath_tower_belfry_a",2396,74.8,5170,0,0,1.55],
		["cath_tower_stage_a",2396,56.2,5170,0,0,1.55],
		["cath_tower_stage_a",2396,37.6,5170,0,0,1.55],
		["cath_tower_base_a",2396,19,5170,0,0,1.55],
		# The surviving arch in the hollow.
		["gothic_fallen_pier_a",2557,-7.6,5227,-31,0,1.8],
		["gothic_arch_b",2530,-8,5220,-8,0,1.95]]}],
	["park/meadow_road","flight_gate","line",1900,6020,-25,FLAG],

	# Each anchor is the start of the approach, 155 m before the first mouth.
	["park/lone_koi","windfish","",990,4400,0,{"world_seed":1,"off":"--isles=0","y":24.0,"count":1}],
]
