extends RefCounted
## The spruces by Nahanni's flown route: small tight groups with lanes
## between them, laid along the four rivers as gates (one each side of the
## water), slaloms down a bank and avenues, with open meadow between. The
## rest of the valley floor has no scattered trees, and the hillside woods
## are smaller and closer-set. --old-nahanni-trees brings back the trees as
## they were.
##
## Each group: x, z, radius (m). TreePlan `stands` grows them, so spacing,
## rivers, slopes and the sites' keep-outs still apply.
const GROUPS := [
	# Main valley, down the river: past the title meadow, out of the narrows, then the fork.
	Vector3(-222,2949,22),Vector3(-116,2936,24),Vector3(-64,2831,26),Vector3(60,2792,23),
	Vector3(621,1407,22),Vector3(671,1301,24),Vector3(604,1191,26),Vector3(606,1045,23),
	Vector3(404,1115,22),Vector3(486,1044,19),Vector3(389,721,33),Vector3(419,629,26),
	Vector3(108,153,24),Vector3(151,50,22),Vector3(85,-41,24),Vector3(128,-145,22),
	Vector3(-124,-16,30),
	# East branch: the avenue over the long flat (tree_run.gd), then the way down to East Lake.
	Vector3(161,-250,25),Vector3(208,-168,23),Vector3(238,-270,22),Vector3(284,-186,24),
	Vector3(322,-288,23),Vector3(367,-204,25),Vector3(457,-225,22),Vector3(756,-644,27),
	Vector3(1930,-1351,28),Vector3(1889,-1684,22),Vector3(1926,-1787,24),Vector3(1857,-1884,26),
	Vector3(1903,-1998,23),Vector3(1865,-2132,25),Vector3(1986,-2192,24),Vector3(2089,-2156,21),
	Vector3(1926,-2368,25),Vector3(2015,-2334,23),Vector3(1973,-2433,22),Vector3(2062,-2399,24),
	Vector3(2021,-2498,23),Vector3(2110,-2465,25),Vector3(2384,-2566,21),
	# West branch: the run into the gorge, the slalom past it (tree_run.gd), then West Lake.
	Vector3(-191,-289,24),Vector3(-125,-376,21),Vector3(-177,-480,22),Vector3(-225,-594,24),
	Vector3(-338,-632,26),Vector3(-420,-459,30),Vector3(-1335,-1891,24),Vector3(-1310,-2000,24),
	Vector3(-1389,-2079,24),Vector3(-1363,-2188,24),Vector3(-1867,-2538,24),Vector3(-1833,-2642,21),
	Vector3(-1896,-2699,22),Vector3(-1906,-2797,24),Vector3(-2000,-2855,26),Vector3(-2004,-2981,23),
	# Side valley: a few by the river. The landing shelf and the arches stay open.
	Vector3(-2088,2532,24),Vector3(-1842,2598,22),Vector3(-1279,2449,28),Vector3(-1144,2360,24),
	Vector3(-1058,2346,24),Vector3(-302,2276,24),
]

static func apply(flora: Dictionary) -> void:
	if "--old-nahanni-trees" in preload("res://scripts/launch_args.gd").user_args(): return
	flora["forest"] = 0.03
	flora["forest_meadows"] = 0.0
	flora["woods_gap"] = 1.3
	# Just over 0: at 0 the planner skips the valley floor, groups and all.
	flora["scatter"] = 0.01
	flora["scatter_lone"] = 0.0
	flora["spruce_stands"] = (flora.get("spruce_stands",PackedVector3Array()) as PackedVector3Array)+PackedVector3Array(GROUPS)
