extends RefCounted
## Connect the exposed landmarks at the ends of the island chain.
const ITEMS := [
	{"who":"Mason", "where":"North Tip", "at":Vector2(2190,1230),
		"from":Vector2(2209,1420), "to":Vector2(2121,533),
		"stamp":"gap", "ask":"Fly north under Crown arch, then\nclimb between my stone piers.",
		"paint":"paint/chalk", "friend":Vector3(2259,-40,1315), "photo":Vector3(2169,-40,699),
		"moves":[
			{"kind":"arch","at":Vector3(2190,-40,1230),"way":0,"tall":true,"hint":"Fly north through Crown arch."},
			{"kind":"gate","glyph":"posts","at":Vector3(2140,20.27,725),"way":345,"height":16,"half":10,"hint":"Climb between the two piers."},
		]},
	{"who":"Castellan", "where":"Low Tide", "at":Vector2(2589,6960),
		"from":Vector2(2310,6960), "to":Vector2(3040,6960),
		"stamp":"dive", "ask":"Fly east through the abbey arch,\nthen dive under the flags at sea!",
		"paint":"paint/brass", "friend":Vector3(2490,-40,6992), "photo":Vector3(3080,-40,6880),
		"moves":[
			{"kind":"gate","glyph":"arch","at":Vector3(2589,-1,6960),"way":90,"half":14,"height":35,"hint":"Fly east through the abbey arch."},
			{"kind":"under","at":Vector3(3040,-40,6960),"way":90,"height":21,"half":29,"hint":"Drop below the flags at sea."},
		]},
]
