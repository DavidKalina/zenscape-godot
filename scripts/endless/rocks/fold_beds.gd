extends RefCounted
## The two walls of the Fold. World X, Z, roof Y, radii, toe offset,
## yaw in degrees, then roof rise per metre east and south.
const Drums = preload("res://scripts/endless/rocks/drums.gd")
const TERRACES := [
	# Upper scarp. The lip turns back into the ridge at the grassy notch.
	[2066,2074,201,22,24,24,9,12,-0.28,-0.18],
	[2089,2104,193,18,25,13,12,7,-0.28,-0.18],
	[2075,2128,193,26,20,20,13,21,-0.28,-0.18],
	[2056,2150,189,16,19,25,8,16,-0.29,-0.16],
	[2050,2196,190,19,22,21,6,-12,-0.30,0.09],
	[2066,2217,188,13,17,12,10,11,-0.30,0.09],
	[2034,2237,195,18,15,20,11,19,-0.30,0.09],
	[2021,2298,196,19,24,17,8,14,-0.30,-0.20],
	[2016,2322,191,16,23,22,8,22,-0.30,-0.20],
	# Lower lip below the saddle.
	[2180,2109,121,14,24,13,7,12,-0.29,-0.18],
	[2171,2139,119,15,20,18,7,23,-0.29,-0.18],
	[2142,2175,114,20,22,13,9,14,-0.26,-0.18],
	[2134,2202,110,14,16,19,7,-7,-0.26,-0.18],
	[2114,2284,108,17,25,16,8,17,-0.31,-0.20],
	[2103,2316,105,16,22,14,9,19,-0.31,-0.20],
]
const SHELF := [
	# West-facing buttresses below the east landing strip.
	[2726,2079,151,24,27,-39,7,17,0.26,0.10],
	[2708,2113,151,21,29,-34,14,20,0.26,0.10],
	[2694,2146,152,23,21,-43,9,12,0.26,0.10],
	[2687,2170,153,15,18,-32,7,18,0.26,0.10],
	[2679,2224,152,25,21,-37,5,12,0.31,0.08],
	[2651,2250,146,16,23,-22,12,21,0.31,0.08],
	[2668,2274,153,24,24,-39,7,-8,0.29,-0.12],
	[2676,2300,152,15,19,-24,8,11,0.29,-0.12],
	[2657,2368,153,23,27,-38,12,18,0.27,-0.04],
	[2647,2401,149,19,26,-32,10,9,0.27,-0.04],
	[2658,2421,149,24,17,-29,14,-11,0.25,-0.16],
	# Footholds above the scree. Leave grass between the three runs.
	[2655,2123,101,18,21,-24,6,22,0.35,0.14],
	[2633,2160,90,15,24,-22,9,16,0.35,0.14],
	[2618,2191,76,15,17,-18,8,19,0.35,0.14],
	[2611,2243,78,18,19,-19,10,12,0.34,0.04],
	[2606,2268,76,15,20,-23,7,-12,0.34,0.04],
	[2624,2300,94,12,16,-21,6,-14,0.34,-0.19],
	[2606,2378,78,19,21,-19,9,14,0.27,-0.12],
	[2611,2411,75,21,23,-17,8,-7,0.27,-0.12],
]

static func bank(site: Vector2, east: bool) -> Dictionary:
	return {"name":"coast/fold_shelf_beds" if east else "coast/fold_terrace_beds",
		"kind":"boulders","mesher":new().get_script(),"east":east,
		"pos":Vector3(site.x,4.0 if east else 58.0,site.y),
		"drums_turf":true,"sod_tint":Vector3.ONE,"reach":300.0,"foot":[]}

static func build(spec: Dictionary) -> Dictionary:
	var stone := Drums.new()
	stone.rng.seed = 2191 if spec.east else 2087
	var faces := []
	var solid := []
	for bed: Array in (SHELF if spec.east else TERRACES):
		var row := bed.duplicate()
		row[0] -= spec.pos.x
		row[1] -= spec.pos.z
		row[2] -= spec.pos.y
		var start := stone.verts.size()
		solid.append(stone._bed(row,0.0,Vector2(row[8],row[9])))
		faces.append(stone.verts.slice(start))
	return stone.finish(spec,faces,solid)
