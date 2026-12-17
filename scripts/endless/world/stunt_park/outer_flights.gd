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
	{"who":"Fishmonger", "where":"Saddle Sound", "at":Vector2(2832,1870),
		"from":Vector2(3160,1870), "to":Vector2(1850,1890),
		"stamp":"arch", "ask":"Head west under Saddle Bridge.\nCatch the gold koi and slip through\nthe arch on the far side.",
		"paint":"paint/gold","keeper":"saddle","photo":Vector3(1915,-40,1818),
		"moves":[
			{"kind":"bridge","id":"saddle","at":Vector3(2832,-40,1870),"way":270,"hint":"Fly west under Saddle Bridge."},
			{"kind":"koi","at":Vector3(2500,-6,1880),"way":270,"species":2,"hint":"Rise into the golden koi."},
			{"kind":"arch","at":Vector3(1850,-40,1890),"way":270,"wide":true,"hint":"Ease down under the wide arch."},
		]},
	{"who":"Castellan", "where":"Low Tide", "at":Vector2(2581,6960),
		"from":Vector2(2310,6960), "to":Vector2(3040,6960),
		"stamp":"dive", "ask":"Fly east through both my gates,\nthen dive under the flags at sea!",
		"paint":"paint/brass", "friend":Vector3(2490,-40,6992), "photo":Vector3(3080,-40,6880),
		"moves":[
			{"kind":"gate","glyph":"fort","at":Vector3(2581,-1,6960),"way":90,"half":11,"height":21.5,"hint":"Fly east into the keep."},
			{"kind":"gate","glyph":"fort","at":Vector3(2619,-1,6960),"way":90,"half":11,"height":21.5,"hint":"Straight through the far gate."},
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
