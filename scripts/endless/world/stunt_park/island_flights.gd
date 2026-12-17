extends RefCounted
## Extra photographers on the existing islands. Altitudes in world metres.
const ITEMS := [
	{"who":"Ferryman", "where":"West Bridge", "at":Vector2(1690,4440),
		"from":Vector2(1500,4440), "to":Vector2(2350,4440),
		"stamp":"arch", "ask":"Fly east under my bridge, roll,\nthen slip through the Weave arch.",
		"paint":"paint/harbour", "keeper":"west", "photo":Vector3(2290,-40,4498),
		"moves":[
			{"kind":"bridge","id":"west","at":Vector3(1690,-40,4440),"way":90,"hint":"Head east under West Bridge."},
			{"kind":"roll","at":Vector3(1690,-20,4440),"hint":"Roll before the arch."},
			{"kind":"arch","at":Vector3(2350,-40,4440),"way":90,"tall":true,"hint":"Through the tall arch ahead."},
		]},
	{"who":"Kite maker", "where":"Koi Festival", "at":Vector2(4050,4445),
		"from":Vector2(4050,4660), "to":Vector2(4044,3815),
		"stamp":"slalom", "ask":"Fly north through my three koi.\nRed, blue, then gold. In that order!",
		"paint":"paint/chequer", "friend":Vector3(3974,-40,4520), "photo":Vector3(4118,-40,3780),
		"moves":[
			{"kind":"koi","at":Vector3(4050,68,4445),"way":0,"hint":"Fly north into the red koi."},
			{"kind":"koi","at":Vector3(4067,71,4190),"way":0,"hint":"A little right into the blue koi."},
			{"kind":"koi","at":Vector3(4044,66,3925),"way":0,"hint":"Ease left through the gold koi."},
		]},
	{"who":"Lamplighter", "where":"The Fold Strait", "at":Vector2(2040,2133),
		"from":Vector2(2040,1930), "to":Vector2(2040,2590),
		"stamp":"climb", "ask":"Head south under the bridge and\narch. Pull up over my flags!",
		"paint":"paint/filament", "keeper":"fold", "photo":Vector3(2100,-40,2580),
		"moves":[
			{"kind":"bridge","id":"fold","at":Vector3(2040,-40,2133),"way":180,"hint":"Go south under the Fold bridge."},
			{"kind":"arch","at":Vector3(2040,-40,2250),"way":180,"tall":true,"hint":"Keep low through the arch."},
			{"kind":"over","at":Vector3(2040,-40,2590),"way":180,"height":34,"hint":"Pull up over the line of flags."},
		]},
	{"who":"Tide reader", "where":"South Sound", "at":Vector2(2130,5660),
		"from":Vector2(2130,5880), "to":Vector2(2080,5020),
		"stamp":"water", "ask":"Fly north through the arch. Skim\nunder my flags, then bank left\nbetween the posts.",
		"paint":"paint/meridian", "friend":Vector3(2182,-40,5750), "photo":Vector3(2010,-40,5030),
		"moves":[
			{"kind":"arch","at":Vector3(2130,-40,5660),"way":0,"hint":"North through the Southern Arch."},
			{"kind":"under","at":Vector3(2130,-40,5350),"way":0,"height":17,"hint":"Skim under the low flags."},
			{"kind":"posts","at":Vector3(2080,-40,5020),"way":351,"hint":"Bank left between the pennants."},
		]},
]
