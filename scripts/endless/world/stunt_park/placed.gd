extends RefCounted

const FLAG := {"seed":1,"off":["--isles=0"],"clear":25.0}
const STONE := {"seed":1,"off":["--isles=0","--ruins=0"],"clear":32.0}
const SLALOM := {"seed":1,"off":["--isles=0","--ruins=0"],"clear":48.0}

const SITES := preload("res://scripts/endless/world/wilderness/placed.gd").COAST + [
	["park/tidal_keep","tidal_keep","",2600.0,6960.0,0.0,
	 {"off":["--isles=0","--ruins=0"],"clear":95.0,"reach":18000.0}],
	["park/skylight","skylight","",1500.0,1400.0,0.0,
	 {"y":-40.0,"off":["--isles=0"],"clear":165.0,"reach":18000.0}],
	["park/broken_crown","hill_fort","",1650.0,1230.0,0.0,
	 {"off":["--isles=0","--ruins=0"],"clear":127.0,"reach":18000.0}],

	# Northern ridges and the Sound.
	["park/north_tip","flight_gate","piers",2140,725,15,STONE],
	["park/crown_sock","flight_gate","sock",1936,1226,90,FLAG],
	["park/east_bluff","flight_gate","posts",2620,1200,-32,FLAG],
	["park/high_pass","flight_gate","lean",2040,1730,22,STONE],
	["park/east_saddle","flight_gate","line",2880,1670,-12,FLAG],
	["park/west_watch","flight_gate","sock",1480,2160,20,FLAG],
	["park/sound","flight_gate","piers",3090,2400,35,STONE],

	# A low northbound run through the Fold. Turn back through the other span.
	["park/fold_span","flight_gate","hairpin",2510,2630,12,SLALOM],
	["park/fold_piers","flight_gate","piers",2485,2515,12,STONE],
	["park/fold_exit","flight_gate","posts",2465,2420,12,FLAG],

	["park/west_ridge","flight_gate","line",1460,3080,5,FLAG],
	["park/summit","flight_gate","sock",2120,3430,45,FLAG],
	["park/inlet","flight_gate","lean",2550,3640,40,STONE],
	["park/split_overlook","flight_gate","posts",1720,4150,0,FLAG],
	["park/strand_gate","flight_gate","piers",3455,4225,0,STONE],
	["park/south_weave","flight_gate","weave",3130,4820,12,SLALOM],
	["park/west_peak","flight_gate","sock",1780,4820,5,FLAG],
	["park/south_elbow","flight_gate","elbow",2570,5410,22,SLALOM],
	["park/meadow_road","flight_gate","line",1770,5570,-25,FLAG],

	# Each anchor is the start of the approach, 155 m before the first mouth.
	["park/lone_koi","windfish","",990,4400,0,{"seed":1,"off":"--isles=0","y":24.0,"count":1}],
	["park/festival","windfish","",4050,4600,0,{"seed":1,"off":"--isles=0","y":68.0,"count":3}],
]
