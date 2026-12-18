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
	{"who":"Fishmonger", "where":"Saddle Sound", "at":Vector2(3190,1870),
		"from":Vector2(3520,1870), "to":Vector2(1850,1890),
		"stamp":"arch", "ask":"Fly west through the gold koi.\nDuck under Saddle Bridge and slip\nthrough the arch on the far side.",
		"paint":"paint/gold","keeper":"saddle","photo":Vector3(1915,-40,1818),
		"moves":[
			{"kind":"koi","at":Vector3(3190,-6,1870),"way":270,"species":2,"hint":"Fly west through the golden koi."},
			{"kind":"bridge","id":"saddle","at":Vector3(2832,-40,1870),"way":270,"hint":"Duck under Saddle Bridge."},
			{"kind":"arch","at":Vector3(1850,-40,1890),"way":270,"wide":true,"hint":"Slip under the wide arch."},
		]},
	{"who":"Castellan", "where":"Low Tide", "at":Vector2(2589,6960),
		"from":Vector2(2310,6960), "to":Vector2(3040,6960),
		"stamp":"dive", "ask":"Fly east through the abbey arch,\nthen dive under the flags at sea!",
		"paint":"paint/brass", "friend":Vector3(2490,-40,6992), "photo":Vector3(3080,-40,6880),
		"moves":[
			{"kind":"gate","glyph":"arch","at":Vector3(2589,-1,6960),"way":90,"half":14,"height":35,"hint":"Fly east through the abbey arch."},
			{"kind":"under","at":Vector3(3040,-40,6960),"way":90,"height":21,"half":29,"hint":"Drop below the flags at sea."},
		]},
	{"who":"Gull watcher", "where":"West Shoals", "at":Vector2(990,4245),
		"from":Vector2(990,4440), "to":Vector2(868,3470),
		"stamp":"feather", "ask":"Fly north through the lone koi.\nRoll out of its tail, then turn left\nand skim under the flags.",
		"paint":"paint/moth", "friend":Vector3(924,-40,4320), "photo":Vector3(789,-40,3465),
		"moves":[
			{"kind":"koi","at":Vector3(990,24,4245),"way":0,"hint":"Head north into the lone koi."},
			{"kind":"roll","at":Vector3(990,24,4135),"hint":"Roll as you leave the tail."},
			{"kind":"under","at":Vector3(868,-40,3470),"way":350,"height":19,"half":34,"hint":"Left, low under the flags."},
		]},
]
