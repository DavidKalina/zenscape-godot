extends RefCounted
## Pitched beds around the cove. Coordinates relative to the Meadow origin
## in metres east, south, height above the sea, radii, foot offset, yaw,
## then roof rise per metre east and south.
const Drums = preload("res://scripts/endless/rocks/drums.gd")
const BEDS := [
	# The north end runs down into the beach.
	[-206,-50,38,17,24,13,-8,-16,-0.22,0.50],
	[-201,-21,52,21,22,12,-9,9,-0.22,0.50],
	[-188,5,62,20,21,11,-7,14,-0.22,0.50],
	[-176,29,68,18,21,10,-9,12,-0.22,0.34],
	[-171,51,73,15,22,12,-6,8,-0.22,0.19],
	[-177,73,77,20,19,8,-9,-15,-0.22,0.11],
	[-185,94,80,20,19,13,-5,-14,-0.25,0.04],
	# Leave the waterfall at (-156,132) open down to the pool.
	[-166,109,74,13,13,8,-5,-12,-0.28,-0.08],
	[-183,130,79,14,25,6,2,4,-0.31,0.10],
	[-165,157,81,15,12,8,6,12,-0.31,0.32],
	[-194,163,92,22,32,6,2,-8,-0.37,0.32],
	# The southern brow follows the chapel plateau.
	[-158,179,86,18,20,16,8,9,-0.31,0.32],
	[-149,199,90,17,20,17,7,-8,-0.31,0.32],
	[-165,218,101,21,23,12,7,-7,-0.31,0.18],
	[-151,235,97,18,21,11,5,5,-0.37,-0.09],
	[-168,257,101,20,22,9,7,-11,-0.35,-0.16],
	[-173,282,97,15,18,8,6,-16,-0.35,-0.25],
]

static func bank(isles: RefCounted, origin: Vector2) -> Dictionary:
	return {"name":"coast/meadow_beds","kind":"boulders","mesher":new().get_script(),
		"pos":Vector3(origin.x,Drums.SEA,origin.y),"yaw":isles.yaw("coast/meadow"),
		"drums_turf":true,"sod_tint":Vector3.ONE,"reach":390.0,"foot":[]}

static func build(spec: Dictionary) -> Dictionary:
	var stone := Drums.new()
	stone.rng.seed = 6346
	var solid := []
	var faces := []
	for row: Array in BEDS:
		var start := stone.verts.size()
		solid.append(stone._bed(row,spec.yaw,Vector2(row[8],row[9])))
		faces.append(stone.verts.slice(start))
	return stone.finish(spec,faces,solid)
