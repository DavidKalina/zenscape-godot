extends RefCounted
## Kestrel Range, south of the gorge. Follow the river in on the first
## two runs. Return down the upper valley or head out through Sickle Inlet.
const Camps = preload("res://scripts/endless/world/stunt_park/meadow_flights.gd")
const ARRIVAL := [
	{"who":"Goldsmith", "where":"River Mouth", "at":Vector2(9240,4110),
		"from":Vector2(9030,4125), "to":Vector2(9670,3960),
		"ask":"East through the golden koi.\nFollow the bend under the flags.",
		"paint":"paint/ochre", "friend":Vector3(9155,-40,4160), "photo":Vector3(9710,-40,3890),
		"moves":[
			{"kind":"koi","at":Vector3(9240,3,4110),"way":86,"species":2,"hint":"Fly east through the gold koi."},
			{"kind":"under","at":Vector3(9670,-24,3960),"way":71,"half":38,"height":32,"hint":"Bank left and dip under the flags."},
		]},
	Camps.LOW,
]
const SOUTH := [
	{"who":"Botanist", "where":"South Fork", "at":Vector2(11350,5010),
		"from":Vector2(11310,4780), "to":Vector2(12080,5210),
		"ask":"South through the posts, left\nover the flags, then under.",
		"paint":"paint/moss", "friend":Vector3(11290,-40,4940), "photo":Vector3(12140,-40,5260),
		"moves":[
			{"kind":"posts","at":Vector3(11350,49,5010),"way":163,"half":32,"height":39,"hint":"Fly south between the posts."},
			{"kind":"over","at":Vector3(11615,65,5170),"way":108,"half":33,"height":32,"hint":"Climb left over the flags."},
			{"kind":"under","at":Vector3(12080,85,5210),"way":88,"half":32,"height":26,"hint":"Down under the last line."},
		]},
	Camps.HIGH,
	{"who":"Weaver", "where":"Upper Fork", "at":Vector2(13450,4900),
		"from":Vector2(13690,4904), "to":Vector2(12780,4816),
		"ask":"Bounce west, roll, then dive\nunder the flags downstream.",
		"paint":"paint/heather", "basket":true, "photo":Vector3(12730,-40,4873),
		"moves":[
			{"kind":"bounce","at":Vector3(13450,233,4900),"way":271,"cloth":1,"hint":"Boost west over the balloon."},
			{"kind":"roll","at":Vector3(13450,233,4900),"hint":"Roll on the way up."},
			{"kind":"under","at":Vector3(12780,139,4816),"way":275,"height":44,"half":36,"hint":"Dive right under the flags."},
		]},
	{"who":"Shell diver", "where":"Sickle Inlet", "at":Vector2(12750,6220),
		"from":Vector2(13000,6211), "to":Vector2(12215,6650),
		"ask":"West through the tall arch.\nLeft through the low one. Roll!",
		"paint":"paint/copper", "friend":Vector3(12840,-40,6280), "photo":Vector3(12230,-40,6800),
		"moves":[
			{"kind":"arch","at":Vector3(12750,-40,6220),"way":268,"tall":true,"hint":"Head west through the tall arch."},
			{"kind":"arch","at":Vector3(12215,-40,6650),"way":208,"wide":true,"hint":"Bank left through the low arch."},
			{"kind":"roll","at":Vector3(12215,-20,6650),"hint":"Roll out to sea."},
		]},
]
