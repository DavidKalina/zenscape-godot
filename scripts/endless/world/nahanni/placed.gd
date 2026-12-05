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

	# The ruins, kind `isle_ruin` (scripts/endless/kinds/isle_ruin.gd): the
	# archived aqueduct isle's own kit (the code ruin kit's aqueduct and gothic
	# pieces, its stone and ivy), grown 1.6x: lines to fly, each a different
	# one. --ruins=0: none; --ruins=temple: the temple-kit ruins below instead
	# (params.off / params.on). Each row's heading lays its frame along its
	# line, +X down it (the flight's solid stays tight round it); the line
	# itself is in world XZ.
	#
	# Two tiers striding over the main river where the upper valley opens out
	# of the narrows: ragged broken ends, a fallen span (a stump either side)
	# west of the river, the river under the lower arcade's fourth arch east of
	# the gap; thread the lower arches (15 m clear) or the upper. Lengthened
	# (runs after the first; --isle-long=0 builds the first alone): west,
	# past a gap, single-tier spans at the two-tier's upper deck level where
	# its lower tier has sunk into the knoll, over the dip beyond with a fallen
	# span; east, past a fallen span, a short single tier stepped up onto the
	# rising slope, broken off. Further either way the land climbs too fast.
	["nahanni/isle_viaduct","isle_ruin","aqueduct",12.0,2519.0,-36.87,{"seed":31,"off":["--ruins=0","--ruins=temple"],"reach":3600.0,
		"line":[[-360.0,2240.0],[560.0,2930.0]],"runs":[[350.0,"<TTT>.<TTTTT>"],
			[154.64,"<SS>.<SSS>.",238.7],[580.88,".<SS>",243.0]],
		"clear_line":[[40.0,[[-88.0,2444.0],[112.0,2594.0]]],[30.0,[[-240.0,2330.0],[-88.0,2444.0]]],[30.0,[[112.0,2594.0],[184.0,2648.0]]]]}],
	# A broken gothic arcade along the wedge's top: four pointed arches in a
	# line to fly through one after the other, lancet walls, a buttress and a
	# fallen pier beside them, then off the wedge's tip over the field. Grown a
	# little more than the aqueducts (1.85): the kit's lone arch is narrower.
	["nahanni/isle_wedge","isle_ruin","arcade",91.6,797.8,110.3,{"seed":17,"grow":1.85,"off":["--ruins=0","--ruins=temple"],
		"line":[[135.0,915.0],[48.0,680.0]],
		"items":[[30,0,"arch"],[62,-16,"lancet_wall",90],[85,0,"arch"],[115,14,"fallen_pier",20],[140,0,"arch"],[170,-15,"buttress",0],[195,0,"arch"],[225,12,"pier"]],
		"clear_line":[40.0,[[150.0,955.0],[40.0,660.0]]]}],
	# From the east valley's shore out into the east lake: low over the shore,
	# two spans fallen at the water's edge, tall over the water (the arches
	# some 30 m over it), a gap, then one pier alone in the lake with its
	# broken spans either side. Lengthened (--isle-long=0: the first run
	# alone) on out across the lake: two spans past a gap,
	# a two-tier stretch over the deep water (its upper deck level with the
	# single tier's), a gap, single-tier spans, a fallen pair, and a last
	# broken pier in the shallows.
	["nahanni/isle_lake","isle_ruin","aqueduct",2508.3,-2848.0,34.38,{"seed":41,"off":["--ruins=0","--ruins=temple"],"reach":3200.0,
		"line":[[2061.0,-2542.0],[2824.0,-3064.0]],"runs":[[400.0,"<SSSS>..<SSS>.<>",-27.0],
			[684.16,".<SS>..","=0"],[808.48,"<TTTTT>.",-33.0],[950.56,"<SSSS>..<S>","=0"]],
		"clear_line":[[35.0,[[2382.9,-2762.2],[2634.6,-2934.4]]],[30.0,[[2634.6,-2934.4],[3010.1,-3191.3]]]]}],
	#
	# The temple-kit ruins, kind `temple_ruin` (scripts/endless/kinds/
	# temple_ruin.gd, layouts in temple_ruin_lay.gd), behind --ruins=temple.
	#
	# The viaduct across the upper valley, where it opens out of the narrows:
	# two tiers striding over the river (lower spans 45 m clear, 38 m tall at
	# the floor; upper 28 m clear, 22 m tall), the side valley's river under a
	# two-bay gap (a stump in its middle), the upper tier broken over the floor.
	["nahanni/viaduct","temple_ruin","viaduct",-16.0,2498.0,-126.87,{"seed":31,"on":"--ruins=temple","reach":3600.0,
		"from":[-360.0,2240.0],"to":[560.0,2930.0],"y1":270.0,"first":1,"last":13,
		"fallen":[2,3],"stumps":[3],"fallen_top":[14,15],
		"clear_line":[60.0,[[-310.0,2278.0],[520.0,2900.0]]]}],
	# The colonnade along the wedge's top and the round temple at its tip: a
	# street of columns 16 m clear between the rows, an arch at its start and
	# beams across, to fly down the inside of, then through the temple's ring
	# (between two columns, under its lintels) and off the cliff over the field.
	["nahanni/wedge_street","temple_ruin","street",91.5,797.5,20.3,{"seed":17,"on":"--ruins=temple",
		"line":[[135.0,915.0],[48.0,680.0]],
		"right":"ACCCCCTCCB-CACCCCCC","left":"ACCCBCCCCCCTACC-CCC","arches":[0,12],"beams":[2,8,16],
		"lintels":[[-1,1,5],[1,5,10],[-1,13,17]],"fallen":[[1,4]],
		"clear_line":[45.0,[[160.0,985.0],[48.0,680.0]]]}],
	["nahanni/wedge_tholos","temple_ruin","tholos",31.0,634.0,0.0,{"seed":23,"on":"--ruins=temple",
		"at":[31.0,634.0],"yaw":219.4,"standing":[0,1,2,4,5],"stumps":[3],
		"bays":{5:"tholos_lintel_l",0:"tholos_lintel",1:"tholos_lintel_r"},"spill":69.4,"drums":4,"clear":45.0}],
	# The aqueduct across the east valley's lower floor and out into the east
	# lake: over the river, low over the shore's rise (a collapse there), then
	# tall over the water, gaps where spans fell, its last piers alone in the
	# lake past a gap.
	["nahanni/lake_aqueduct","temple_ruin","aqueduct",2442.5,-2803.0,-55.62,{"seed":41,"on":"--ruins=temple","reach":3200.0,
		"line":[[2061.0,-2542.0],[2824.0,-3064.0]],"smooth":0,"deck":2.0,"fall":0.004,
		"collapse":[19,22],"missing":{33:1,40:-1,41:1,45:1},
		"clear_line":[45.0,[[2045.0,-2531.0],[2840.0,-3075.0]]]}],
]
