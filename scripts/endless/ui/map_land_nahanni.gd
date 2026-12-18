extends RefCounted
## Written by tools/map_survey.py with the pictures beside it: what the map
## page's Nahanni survey covers. Bake again rather than edit.

const PICTURE := "res://assets/ui/map/land_nahanni.png"
## Flat, dry, treeless ground far from any placed site (the page's toggle).
const OPEN := "res://assets/ui/map/open_nahanni.png"
const SEED := 1
const WORLD := "nahanni"
## The pictures' box, world x and z (m): x right, z down.
const BOX := Rect2(-6528.0,-6528.0,13056.0,13056.0)
const START := Vector2(-80.0,4000.0)
## The places: [name, kind, glyph, x, z].
const PLACES := [
	["Fin Falls cave","falls","falls",-270.0,208.0],
	["Lake Falls cave","falls","falls",2770.0,-2280.0],
	["West Watch","ruin","ruin",-1800.0,-2985.0],
	["Lupine Arcade","ruin","ruin",-1425.0,2340.0],
	["Meadow gate","ruin","ruin",395.0,380.0],
	["Cathedral","cathedral","temple",91.8,817.8],
	["Gorge gate","ruin","ruin",-640.1,-619.7],
	["Gorge bridge","ruin","ruin",-665.1,-849.0],
	["Gorge slalom","ruin","ruin",-1010.6,-1073.7],
	["East Fork bridge","bridge","arch",2058.2,-1502.4],
	["Camp falls","falls","falls",781.4,355.0],
	["Gorge falls","falls","falls",-445.9,-606.0],
]
