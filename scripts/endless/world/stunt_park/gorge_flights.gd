extends RefCounted
## Northern Kestrel. Posts follow the actual river bends after the land
## warp. Water levels rise from 61 m in the gorge to 310 m at Hook Lake.
const ITEMS := [
	{"who":"River guide", "where":"Needle Gorge", "at":Vector2(11692,3420),
		"from":Vector2(11739,3620), "to":Vector2(12010,3153),
		"ask":"Skim north under the flags. Bank right\nthrough both pairs of posts.",
		"paint":"paint/abyss", "friend":Vector3(11658,0,3465), "photo":Vector3(12059,0,3199),
		"moves":[
			{"kind":"under","at":Vector3(11692,61,3420),"way":350,"half":30,"height":27,"hint":"Follow the river north under the flags."},
			{"kind":"posts","at":Vector3(11785,76,3220),"way":54,"half":30,"height":34,"hint":"Turn right between the red pennants."},
			{"kind":"posts","at":Vector3(12010,87,3153),"way":70,"half":31,"height":30,"hint":"Stay in the bend for the last pair."},
		]},
	{"who":"Kingfisher", "where":"Kestrel Falls", "at":Vector2(12440,2630),
		"from":Vector2(12289,2643), "to":Vector2(12860,2602),
		"ask":"East under flags at the pool. Pull up\nover the falls and roll.",
		"paint":"paint/vesper", "friend":Vector3(12367,0,2595), "photo":Vector3(12837,0,2535),
		"moves":[
			{"kind":"under","at":Vector3(12440,128,2630),"way":84,"half":33,"height":36,"hint":"Stay low over the pool, under the flags."},
			{"kind":"over","at":Vector3(12738,216,2602),"way":89,"half":32,"height":14,"hint":"Pull up over the flags above the falls."},
			{"kind":"roll","at":Vector3(12738,245,2602),"hint":"Roll above the rapids."},
		]},
	{"who":"Angler", "where":"Hook Lake", "at":Vector2(13864,1959),
		"from":Vector2(13680,1920), "to":Vector2(14455,2085),
		"ask":"Boost east off the balloon, through\nthe gold koi and under the flags.",
		"paint":"paint/moonstone", "basket":true, "photo":Vector3(14495,310.3,2150),
		"moves":[
			{"kind":"bounce","at":Vector3(13864,341,1959),"way":102,"cloth":4,"hint":"Bounce east across the balloon."},
			{"kind":"koi","at":Vector3(14120,361,2014),"way":102,"species":2,"hint":"Straight through the gold koi."},
			{"kind":"under","at":Vector3(14455,310,2085),"way":102,"half":32,"height":28,"hint":"Dip under the bunting above the lake."},
		]},
	{"who":"Mountaineer", "where":"Twin Pass", "at":Vector2(15054,1300),
		"from":Vector2(15200,1180), "to":Vector2(14618,1820),
		"ask":"Over the high flags. Dive through\nthe posts and left under the line.",
		"paint":"paint/silverwing", "friend":Vector3(15148,0,1269), "photo":Vector3(14521,0,1840),
		"moves":[
			{"kind":"over","at":Vector3(15054,522,1300),"way":231,"half":30,"height":29,"hint":"Fly southwest over the first flags."},
			{"kind":"posts","at":Vector3(14730,431,1560),"way":230,"half":36,"height":52,"hint":"Dive between the red pennants."},
			{"kind":"under","at":Vector3(14618,351,1820),"way":199,"half":39,"height":36,"hint":"Turn left under the line above the lake."},
		]},
]
