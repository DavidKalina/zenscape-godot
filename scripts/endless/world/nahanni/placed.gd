extends RefCounted
## Nahanni's placed sites (read by scripts/endless/placed_sites.gd; the row
## format is wilderness/placed.gd's): the megaliths, kind `megalith`
## (scripts/endless/kinds/megalith.gd, layouts in megalith_lay.gd), giant
## sarsens and trilithons in the world's ruin tone (the profile's
## "ruin_tone"). Each stone stands on the land as it is when the site is
## built, so a row names only where the site stands and how it is laid out;
## move one with the layout file (or here), add one with a row.
##
## Each site: [handle, kind, skin, x, z, heading, params]; heading in degrees,
## 0 faces north (-Z), 90 west (-X). params: the layout's (megalith_lay.gd)
## and the reader's (clear: trees and rock groups kept off; clears: more
## circles [m right, m ahead, r]).
const SITES := [
	# The great ring on the open field east of the river, in view of the fin
	# ridge: thirty sarsens under a ring of lintels (191 m across, 13 m
	# between stones, lintels 24 m up), a horseshoe of five trilithons
	# inside (32 m) opening south-south-east down the avenue.
	["nahanni/great_ring","megalith","ring",270.0,120.0,207.0,{"seed":11,"stones":30,"trilithons":5,"inner":50.0,"clear":125.0}],
	# The avenue up to it: two lintelled rows 40 m apart, 260 m long, to fly
	# down the inside of or weave through, a stretch of one fallen.
	["nahanni/avenue","megalith","row",400.0,378.0,26.8,{"seed":5,"rows":2,"length":260.0,"apart":40.0,"clear":40.0,
		"clears":[[0,-110,40],[0,-55,40],[0,55,40],[0,110,40]]}],
	# The gate at the narrows below the pass: one giant trilithon over the
	# river (a 40 m slot, 46 m up), its fallen partner behind it upstream.
	["nahanni/narrows_gate","megalith","gate",-540.0,3400.0,0.0,{"seed":3,"slot":40.0,"w":10.0,"t":5.0,"h":46.0,"behind":150.0,"partner_x":-35.0,"clear":60.0,
		"clears":[[0,-150,50]]}],
	# The drowned ring on the west lake's shore: twenty sarsens, half of them
	# standing in the water, most of their lintels fallen in.
	["nahanni/drowned_ring","megalith","ring",-2470.0,-2975.0,135.0,{"seed":7,"stones":20,"r":62.0,"missing":0.2,"fallen":0.55,"leaning":2,"clear":80.0}],
	# The broken arc on the bench over the east lake: a horseshoe of five
	# trilithons opening to the water inside the back half of a ring.
	["nahanni/lake_arc","megalith","ring",2840.0,-2405.0,0.0,{"seed":19,"stones":26,"arc":0.5,"r":84.0,"trilithons":5,"inner":46.0,"th":30.0,"altar":false,"clear":145.0}],
]
