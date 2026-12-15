extends RefCounted

const SITES := preload("res://scripts/endless/world/wilderness/placed.gd").COAST + [
	["park/tidal_keep","tidal_keep","",2600.0,6960.0,0.0,
	 {"off":["--isles=0","--ruins=0"],"clear":95.0,"reach":18000.0}],
	["park/skylight","skylight","",1500.0,1400.0,0.0,
	 {"y":-40.0,"off":["--isles=0"],"clear":165.0,"reach":18000.0}],
	["park/broken_crown","hill_fort","",1650.0,1230.0,0.0,
	 {"off":["--isles=0","--ruins=0"],"clear":127.0,"reach":18000.0}],
]
