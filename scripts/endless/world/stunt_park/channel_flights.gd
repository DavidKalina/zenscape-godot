extends RefCounted
## Both runs face the river mouth. A pilot can leave the balloon run
## high and straight, or drop toward the buoys for the second request.
const ITEMS := [
	{"who":"Aeronaut", "where":"The Relay", "at":Vector2(4900,4100),
		"from":Vector2(4620,4100), "to":Vector2(5680,4100),
		"ask":"Boost east across both balloons,\nthen through the blue koi.",
		"paint":"paint/borealis", "basket":true, "photo":Vector3(5740,-40,4180),
		"moves":[
			{"kind":"bounce","at":Vector3(4900,0,4100),"way":90,"cloth":2,"hint":"Boost east over the first balloon."},
			{"kind":"bounce","at":Vector3(5210,20,4100),"way":90,"cloth":3,"hint":"Bounce again on the higher balloon."},
			{"kind":"koi","at":Vector3(5570,39,4100),"way":90,"species":1,"hint":"Fly straight through the blue koi."},
		]},
	{"who":"Buoy tender", "where":"East Channel", "at":Vector2(6740,4100),
		"from":Vector2(6430,4100), "to":Vector2(7850,4100),
		"ask":"East between posts, left under\nflags, right over, back through.",
		"paint":"paint/shark", "friend":Vector3(6670,-40,4170), "photo":Vector3(7930,-40,4050),
		"moves":[
			{"kind":"posts","at":Vector3(6740,-40,4100),"way":90,"height":45,"half":39,"hint":"East between the red pennants."},
			{"kind":"under","at":Vector3(7080,-40,4020),"way":90,"height":24,"half":35,"hint":"Left and low under the flags."},
			{"kind":"over","at":Vector3(7480,-40,4175),"way":90,"height":35,"half":36,"hint":"Right and up over the next line."},
			{"kind":"posts","at":Vector3(7850,-40,4100),"way":90,"height":40,"half":40,"hint":"Left between the last two posts."},
		]},
]
