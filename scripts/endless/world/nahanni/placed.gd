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
	# The gorge ruins, kind `gorge_ruin` (scripts/endless/kinds/gorge_ruin.gd):
	# a road came down the gorge on a gallery borne by stone struts wedged wall
	# to wall, aqueducts and two-tier viaducts crossed it high, galleries clung
	# to its walls; the gallery fell, the struts stand, some snapped or slipped
	# to a diagonal. The span, aqueduct and gothic kits' baked pieces, items in
	# world coordinates [id, x, y, z, yaw, pitch, scale, ext?] (laid out by the
	# isle-sets loop's solver, spec-isle-sets.md task 1). --gorge-ruins=0 or
	# --ruins=0: none.
	# The upper pinch, its head: the first bridge, the gate arch with its turrets.
	["nahanni/gorge_upper_a","gorge_ruin","",-532.2,-607.51,0.0,{"y":0.0,"off":["--gorge-ruins=0","--ruins=0"],"reach":1600.0,
		"items":[["span_bridge_a",-519.93,52.18,-624.66,89.59,0,1.1],
			["span_col50_a",-563.86,33.81,-593.92,92.16,0,1],
			["span_seat_a",-564.16,33.51,-601.91,92.16,0,1],
			["span_seat_a",-565.44,33.51,-635.89,-87.84,0,1],
			["aqueduct_span_a",-541.18,69.61,-601.95,91.99,0,1.25,{"feet":[[-5.55,7.49,0],[5.55,-19.82,0]],"brk":false,"seed":3}],
			["aqueduct_span_r_b",-541.95,69.61,-624.18,91.99,0,1.25,{"feet":[[5.55,-19.62,0]],"brk":false,"seed":4}],
			["aqueduct_span_r_c",-542.72,69.61,-646.42,91.99,0,1.25,{"feet":[[5.55,8.63,0]],"brk":false,"seed":5}],
			["span_col50_a",-554.74,73.4,-592.53,92.26,0,1.17],
			["span_seat_a",-554.8,72.54,-594.03,92.26,0,1.17],
			["span_seat_a",-556.99,72.54,-649.49,-87.74,0,1.17],
			["gothic_wall_a",-494.63,73.57,-591.52,163.22,0,1],
			["span_seat_a",-494.63,73.62,-591.52,73.22,0,1],
			["gothic_lancet_wall_a",-503.65,71.34,-594.4,168.74,0,1],
			["span_seat_a",-503.65,71.39,-594.4,78.74,0,1],
			["gothic_wall_b",-512.03,70.54,-595.52,177.02,0,1],
			["span_seat_a",-512.03,70.59,-595.52,87.02,0,1],
			["gothic_turret_a",-521.01,70.19,-599.86,177.02,0,1]]}],
	# The upper pinch: the low struts, the stacked pair, the high struts, an aqueduct crossing and two viaducts, the galleries on the walls.
	["nahanni/gorge_upper_b","gorge_ruin","",-647.07,-619.85,0.0,{"y":0.0,"off":["--gorge-ruins=0","--ruins=0"],"reach":1600.0,
		"items":[["span_col50_a",-608.26,47.18,-598.34,89.24,0,1],
			["span_seat_a",-608.2,46.88,-603.47,89.24,0,1],
			["span_seat_a",-607.67,46.88,-643.21,-90.76,0,1],
			["span_col35_a",-617.53,32.18,-604.48,88.1,0,1],
			["span_seat_a",-617.34,31.88,-610.23,88.1,0,1],
			["span_seat_a",-616.56,31.88,-633.72,-91.9,0,1],
			["span_col50_tilt_a",-666.11,31.74,-609.32,55.69,0,1],
			["span_col50_snapt_a",-703.16,41.35,-615.79,61.42,0,1],
			["span_seat_a",-702.08,41.05,-617.76,61.42,0,1],
			["span_seat_a",-685.58,41.05,-648.06,-118.58,0,1],
			["aqueduct_two_tier_c",-587.64,58.19,-606.13,91.13,0,0.98,{"feet":[[-5.55,11.46,0],[5.55,-18.65,0]],"brk":false,"seed":11}],
			["aqueduct_two_tier_r_a",-587.98,58.19,-623.46,91.13,0,0.98,{"feet":[[5.55,-18.15,0]],"brk":false,"seed":12}],
			["aqueduct_two_tier_r_b",-588.32,58.19,-640.79,91.13,0,0.98,{"feet":[[5.55,13.13,0]],"brk":false,"seed":13}],
			["span_col50_a",-621.86,95.19,-587.12,86.89,0,1.2],
			["span_seat_a",-621.78,94.24,-588.62,86.89,0,1.2],
			["span_seat_a",-618.7,94.24,-645.29,-93.11,0,1.2],
			["span_col50_a",-634.18,73.22,-595.09,85.34,0,1],
			["span_seat_a",-634,72.92,-597.34,85.34,0,1],
			["span_seat_a",-630.31,72.92,-642.69,-94.66,0,1],
			["span_col50_a",-634.18,56.22,-595.09,85.34,0,1],
			["span_seat_a",-633.86,55.92,-599.08,85.34,0,1],
			["span_seat_a",-630.45,55.92,-640.94,-94.66,0,1],
			["span_col50_a",-678.51,77.35,-598.34,72.89,0,1.16],
			["span_seat_a",-678.07,76.52,-599.77,72.89,0,1.16],
			["span_seat_a",-661.89,76.52,-652.34,-107.11,0,1.16],
			["span_col50_a",-691.26,56.37,-605.39,67.69,0,1],
			["span_seat_a",-690.31,56.07,-607.7,67.69,0,1],
			["span_seat_a",-673.22,56.07,-649.34,-112.31,0,1],
			["aqueduct_two_tier_a",-737.02,59.23,-630.1,36.82,0,1.3,{"feet":[[-5.55,5.01,0],[5.55,-14.11,0]],"brk":false,"seed":21}],
			["aqueduct_two_tier_r_b",-718.6,59.23,-643.88,36.82,0,1.3,{"feet":[[5.55,-14.77,0]],"brk":false,"seed":22}],
			["aqueduct_two_tier_r_c",-700.19,59.23,-657.66,36.82,0,1.3,{"feet":[[5.55,2.87,0]],"brk":false,"seed":23}],
			["gothic_arch_b",-603.35,81.17,-647.94,-0.76,0,1],
			["span_seat_a",-603.35,81.22,-647.94,-90.76,0,1],
			["gothic_wall_a",-619.07,81.19,-645.25,-1.9,0,1],
			["span_seat_a",-619.07,81.24,-645.25,-91.9,0,1],
			["gothic_rose_gable_a",-635.72,81.24,-650.15,-4.66,0,1],
			["span_seat_a",-635.72,81.29,-650.15,-94.66,0,1],
			["gothic_vault_a",-643.55,51.25,-603.95,173.38,0,1],
			["span_seat_a",-643.66,51.3,-602.96,83.38,0,1],
			["gothic_vault_b",-650.18,51.27,-605.24,173.38,0,1],
			["span_seat_a",-650.36,51.32,-603.75,83.38,0,1],
			["gothic_grand_stair_a",-658.72,51.31,-612.16,170.69,0,1],
			["gothic_wall_a",-672,59.14,-600.68,167.26,0,1],
			["span_seat_a",-672,59.19,-600.68,77.26,0,1],
			["gothic_lancet_wall_a",-686.74,59.17,-603.18,162.89,0,1],
			["span_seat_a",-686.74,59.22,-603.18,72.89,0,1]]}],
	# The the open reach: the great bridge broken, a higher broken deck over it, galleries.
	["nahanni/gorge_reach_a","gorge_ruin","",-682.5,-817.36,0.0,{"y":0.0,"off":["--gorge-ruins=0","--ruins=0"],"reach":1600.0,
		"items":[["span_bridge_brokent_a",-699.91,61.69,-755.7,-25.19,0,2],
			["span_stub_a",-713.98,48.65,-851.29,-14.6,0,1],
			["span_stub_a",-602.32,56.18,-875.19,177.56,0,1],
			["span_bridge_brokent_a",-693.92,85.52,-768.38,-25.05,0,2.5],
			["aqueduct_two_tier_b",-702.8,54.8,-898.23,11.15,0,1.04,{"feet":[[-5.55,3.56,0],[5.55,-15.32,0]],"brk":false,"seed":31}],
			["aqueduct_two_tier_r_c",-684.72,54.8,-901.79,11.15,0,1.04,{"feet":[[5.55,-16.31,0]],"brk":false,"seed":32}],
			["aqueduct_two_tier_r_a",-666.64,54.8,-905.36,11.15,0,1.04,{"feet":[[5.55,-18.08,0]],"brk":false,"seed":33}],
			["aqueduct_two_tier_r_b",-648.56,54.8,-908.92,11.15,0,1.04,{"feet":[[5.55,-17,0]],"brk":false,"seed":34}],
			["aqueduct_two_tier_r_c",-630.48,54.8,-912.48,11.15,0,1.04,{"feet":[[5.55,-15.8,0]],"brk":false,"seed":35}],
			["aqueduct_two_tier_r_a",-612.4,54.8,-916.05,11.15,0,1.04,{"feet":[[5.55,-10.44,0]],"brk":false,"seed":36}],
			["aqueduct_two_tier_r_b",-594.32,54.8,-919.61,11.15,0,1.04,{"feet":[[5.55,11.76,0]],"brk":false,"seed":37}],
			["gothic_arch_c",-687.41,58.78,-684.13,-89.09,0,1],
			["span_seat_a",-687.41,58.83,-684.13,-179.09,0,1],
			["gothic_arch_a",-680.08,58.42,-696.72,-101.97,0,1],
			["span_seat_a",-680.08,58.47,-696.72,168.03,0,1],
			["gothic_wall_b",-677.84,58.19,-706.33,-110.34,0,1],
			["span_seat_a",-677.84,58.24,-706.33,159.66,0,1],
			["gothic_turret_a",-678.49,58.06,-714.84,-112.78,0,1],
			["gothic_lancet_wall_a",-725.78,71.95,-832.79,69.82,0,1],
			["span_seat_a",-725.78,72,-832.79,-20.18,0,1],
			["gothic_wall_c",-721.87,71.8,-843.66,71.32,0,1],
			["span_seat_a",-721.87,71.85,-843.66,-18.68,0,1],
			["gothic_arch_b",-718.38,71.62,-855.32,75.4,0,1],
			["span_seat_a",-718.38,71.67,-855.32,-14.6,0,1],
			["gothic_turret_a",-711.28,71.43,-868.2,77.89,0,1]]}],
	# The the open reach's foot: aqueduct crossings, the wall stubs, galleries.
	["nahanni/gorge_reach_b","gorge_ruin","",-759.68,-995.77,0.0,{"y":0.0,"off":["--gorge-ruins=0","--ruins=0"],"reach":1600.0,
		"items":[["aqueduct_span_c",-740.33,64.47,-942.45,67.96,0,1.09,{"feet":[[-5.55,9.65,0],[5.55,-20.86,0]],"brk":false,"seed":41}],
			["aqueduct_span_r_a",-733.04,64.47,-960.46,67.96,0,1.09,{"feet":[[5.55,-22.41,0]],"brk":false,"seed":42}],
			["aqueduct_span_r_b",-725.75,64.47,-978.46,67.96,0,1.09,{"feet":[[5.55,-23.48,0]],"brk":false,"seed":43}],
			["aqueduct_span_r_c",-718.46,64.47,-996.47,67.96,0,1.09,{"feet":[[5.55,-21.92,0]],"brk":false,"seed":44}],
			["aqueduct_span_r_a",-711.17,64.47,-1014.48,67.96,0,1.09,{"feet":[[5.55,-21.27,0]],"brk":false,"seed":45}],
			["aqueduct_span_r_b",-703.88,64.47,-1032.49,67.96,0,1.09,{"feet":[[5.55,-19.93,0]],"brk":false,"seed":46}],
			["aqueduct_span_r_c",-696.58,64.47,-1050.5,67.96,0,1.09,{"feet":[[5.55,2.09,0]],"brk":false,"seed":47}],
			["aqueduct_span_a",-853.51,63.32,-971.97,84.78,0,1.19,{"feet":[[-5.55,1.41,0],[5.55,-19.55,0]],"brk":false,"seed":51}],
			["aqueduct_broken_r_b",-851.58,63.32,-993.03,84.78,0,1.19,{"feet":[[5.55,-21.48,0]],"brk":true,"seed":52}],
			["aqueduct_broken_a",-847.73,63.32,-1035.15,-95.22,0,1.19,{"feet":[[-5.55,-19.31,0],[5.55,-20.85,0]],"brk":true,"seed":54}],
			["aqueduct_span_r_b",-845.8,63.32,-1056.22,84.78,0,1.19,{"feet":[[5.55,8.47,0]],"brk":false,"seed":55}],
			["gothic_vault_a",-717.88,50.31,-915.91,118.35,0,1],
			["span_seat_a",-717.88,50.36,-915.91,28.35,0,1],
			["gothic_grand_stair_a",-716.32,50.2,-920.27,124.25,0,1],
			["gothic_wall_a",-725.98,57.88,-917.64,130.07,0,1],
			["span_seat_a",-725.98,57.93,-917.64,40.07,0,1],
			["gothic_wall_b",-727.84,57.77,-919.45,135.79,0,1],
			["span_seat_a",-727.84,57.82,-919.45,45.79,0,1],
			["gothic_rose_gable_a",-764.36,73.91,-1074.94,-11.43,0,1],
			["span_seat_a",-764.36,73.96,-1074.94,-101.43,0,1],
			["gothic_arch_a",-793.92,73.7,-1077.31,-8.29,0,1],
			["span_seat_a",-793.92,73.75,-1077.31,-98.29,0,1],
			["gothic_wall_c",-813.24,73.56,-1067.82,-6.82,0,1],
			["span_seat_a",-813.24,73.61,-1067.82,-96.82,0,1],
			["span_stub_a",-730.29,69.8,-921.46,56.24,0,1],
			["span_stub_a",-790.75,58.73,-1070.35,-98.29,0,1]]}],
	# The lower pinch, its head: struts low and high, a viaduct, galleries.
	["nahanni/gorge_lower_a","gorge_ruin","",-980.25,-1026.48,0.0,{"y":0.0,"off":["--gorge-ruins=0","--ruins=0"],"reach":1600.0,
		"items":[["span_col50_a",-932.37,26.63,-990.75,84.2,0,1],
			["span_seat_a",-931.94,26.33,-994.97,84.2,0,1],
			["span_seat_a",-927.75,26.33,-1036.26,-95.8,0,1],
			["span_col50_snap_a",-979.82,31.17,-996.45,77.82,0,1],
			["span_seat_a",-979.24,30.87,-999.13,77.82,0,1],
			["span_seat_a",-969.85,30.87,-1042.63,-102.18,0,1],
			["span_col50_tilt_a",-1001.22,24.95,-1044.38,-136.42,0,1],
			["span_col50_a",-1055.46,39.77,-1029.79,36.01,0,1],
			["span_seat_a",-1053.34,39.47,-1031.34,36.01,0,1],
			["span_seat_a",-1017.14,39.47,-1057.65,-143.99,0,1],
			["span_col35_a",-1052.62,24.14,-1040.55,36.01,0,1],
			["span_seat_a",-1049.79,23.84,-1042.61,36.01,0,1],
			["span_seat_a",-1027.14,23.84,-1059.07,-143.99,0,1],
			["aqueduct_span_b",-955.94,64.42,-987.6,82.11,0,0.91,{"feet":[[-5.55,11.64,0],[5.55,-26.62,0]],"brk":false,"seed":61}],
			["aqueduct_span_r_c",-953.73,64.42,-1003.55,82.11,0,0.91,{"feet":[[5.55,-29.33,0]],"brk":false,"seed":62}],
			["aqueduct_span_r_a",-951.52,64.42,-1019.49,82.11,0,0.91,{"feet":[[5.55,-28.97,0]],"brk":false,"seed":63}],
			["aqueduct_span_r_b",-949.31,64.42,-1035.44,82.11,0,0.91,{"feet":[[5.55,-26.62,0]],"brk":false,"seed":64}],
			["aqueduct_span_r_c",-947.1,64.42,-1051.39,82.11,0,0.91,{"feet":[[5.55,11.47,0]],"brk":false,"seed":65}],
			["span_col50_a",-1003.42,65.93,-999.02,70.2,0,1.18],
			["span_seat_a",-1002.91,65.03,-1000.43,70.2,0,1.18],
			["span_seat_a",-983.95,65.03,-1053.12,-109.8,0,1.18],
			["span_col50_a",-1048.61,87.42,-1017.38,43.99,0,1.31],
			["span_seat_a",-1047.53,86.12,-1018.42,43.99,0,1.31],
			["span_seat_a",-1002.74,86.12,-1061.66,-136.01,0,1.31],
			["gothic_arch_a",-902.55,72.84,-1065.91,-4.5,0,1],
			["span_seat_a",-902.55,72.89,-1065.91,-94.5,0,1],
			["gothic_wall_a",-918.86,72.7,-1057.99,-5.22,0,1],
			["span_seat_a",-918.86,72.75,-1057.99,-95.22,0,1],
			["gothic_turret_a",-928.09,72.61,-1055.21,-5.8,0,1],
			["gothic_wall_b",-973.89,50.24,-991.59,170.26,0,1],
			["span_seat_a",-973.89,50.29,-991.59,80.26,0,1],
			["gothic_grand_stair_a",-982.46,50.12,-1003.47,167.82,0,1],
			["gothic_lancet_wall_a",-1001.42,57.75,-998.84,160.2,0,1],
			["span_seat_a",-1001.42,57.8,-998.84,70.2,0,1]]}],
	# The lower pinch, its foot: the stacked pair, snapped struts, the last viaduct, the chapel.
	["nahanni/gorge_lower_b","gorge_ruin","",-1048.2,-1135.72,0.0,{"y":0.0,"off":["--gorge-ruins=0","--ruins=0"],"reach":1600.0,
		"items":[["span_col50_snapt_a",-1062.48,30.81,-1136.91,-13.95,0,1],
			["span_seat_a",-1058.84,30.51,-1136,-13.95,0,1],
			["span_seat_a",-1016.62,30.51,-1125.51,166.05,0,1],
			["span_col50_snap_tilt_a",-1046.97,18.86,-1166.96,-27.17,0,1],
			["span_col50_a",-1052.44,23.15,-1188.77,-19.33,0,1],
			["span_seat_a",-1048.9,22.85,-1187.53,-19.33,0,1],
			["span_seat_a",-1008.8,22.85,-1173.46,160.67,0,1],
			["span_col50_a",-1068.07,64.82,-1060.41,20.05,0,1.05],
			["span_seat_a",-1066.66,64.35,-1060.92,20.05,0,1.05],
			["span_seat_a",-1020.16,64.35,-1077.89,-159.95,0,1.05],
			["span_col50_a",-1066.66,47.82,-1060.92,20.05,0,1],
			["span_seat_a",-1063.84,47.52,-1061.95,20.05,0,1],
			["span_seat_a",-1022.51,47.52,-1077.03,-159.95,0,1],
			["aqueduct_two_tier_c",-1069.76,50.4,-1093.74,0.28,0,1.19,{"feet":[[-5.55,8.99,0],[5.55,-15.37,0]],"brk":false,"seed":71}],
			["aqueduct_two_tier_r_a",-1048.59,50.4,-1093.84,0.28,0,1.19,{"feet":[[5.55,-16.14,0]],"brk":false,"seed":72}],
			["aqueduct_two_tier_r_b",-1027.42,50.4,-1093.95,0.28,0,1.19,{"feet":[[5.55,9.44,0]],"brk":false,"seed":73}],
			["span_col50_a",-1073.16,67.98,-1124.05,-8.49,0,1.24],
			["span_seat_a",-1071.68,66.89,-1123.83,-8.49,0,1.24],
			["span_seat_a",-1013.33,66.89,-1115.11,171.51,0,1.24],
			["gothic_arch_b",-1015.27,16.84,-1202.23,-19.75,0,2.4],
			["gothic_turret_a",-1054.08,60.92,-1209.04,70.35,0,1.3],
			["gothic_turret_a",-983.56,60.92,-1183.87,-109.65,0,1.3],
			["gothic_rose_gable_a",-1067.78,74.55,-1158.67,74.18,0,1],
			["span_seat_a",-1067.78,74.6,-1158.67,-15.82,0,1],
			["gothic_wall_a",-1066.1,74.31,-1178.72,71.86,0,1],
			["span_seat_a",-1066.1,74.36,-1178.72,-18.14,0,1],
			["gothic_vault_a",-1060.61,74.22,-1185.61,71.18,0,1],
			["span_seat_a",-1061.32,74.27,-1185.85,-18.82,0,1]]}],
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
