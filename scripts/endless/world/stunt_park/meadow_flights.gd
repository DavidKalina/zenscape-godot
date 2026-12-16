extends RefCounted
## Two camps on the clear meadow strips. The second crew also wants
## the pilot to take off again through the flags at the far end.
const ITEMS := [
	{"who":"Postmaster", "where":"Low Meadow", "at":Vector2(10345,3945),
		"from":Vector2(10135,3945), "to":Vector2(10525,3945),
		"ask":"East between the posts. Land\nand stop by the tent.",
		"paint":"paint/night","friend":Vector3(10298,-40,3976),"photo":Vector3(10525,-40,3972),
		"camp":Vector2(10525,3972),
		"moves":[
			{"kind":"posts","at":Vector3(10345,21,3945),"way":90,"half":23,"height":23,"hint":"East between the red pennants."},
			{"kind":"land","at":Vector3(10525,22,3945),"hint":"Land and stop by the tent."},
		]},
	{"who":"Bush pilot", "where":"High Meadow", "at":Vector2(13152,4675),
		"from":Vector2(12940,4693), "to":Vector2(13553,4640),
		"ask":"East under flags. Stop by camp,\nthen take off through the posts.",
		"paint":"paint/cinder","friend":Vector3(13105,-40,4709),"photo":Vector3(13570,-40,4681),
		"camp":Vector2(13340,4689),
		"moves":[
			{"kind":"under","at":Vector3(13152,198,4675),"way":85,"half":23,"height":21,"hint":"Fly east under the bunting."},
			{"kind":"land","at":Vector3(13340,199,4658),"hint":"Land and stop by the tent."},
			{"kind":"posts","at":Vector3(13553,199,4640),"way":85,"half":30,"height":44,"hint":"Take off through the red posts."},
		]},
]
