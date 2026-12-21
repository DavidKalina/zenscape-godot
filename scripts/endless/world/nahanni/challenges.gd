extends RefCounted
## Nahanni's challenges, one per stop, in scrapbook order. Finishing one is
## kept in the pilot's book (`found`, FOUND+id); its photo carries the id in
## the scrapbook's index ("for"). Stops marks them done, the scrapbook page
## gives each a frame, the map a flag, and the camp a guest.
##
##   id     the name it is kept under; never change one
##   where  the place's name
##   who    who watches there, the first of them the one who signs
##   at     the flag on the map (x, z); from, to: the way through, if it has one
##   ask    what they want, two short lines
##   photo  the caption of its photo
##   stamp  the drawing on its letter and empty frame (FlightInk `mark`)
##   guest  who comes to the camp once it is done
const FOUND := "nahanni/"
## The evening at the camp, once every challenge is done.
const EVENING := "camp_evening"
## The camper's invitation to it, in the scrapbook and on the map.
const INVITATION := "We’re all here, east of Meadow Gate.\nLand by the fire and stay a while."
const ITEMS := [
	{"id":"golden_drift","where":"Golden Drift","at":Vector2(650,2030),
		"from":Vector2(650,2116),"to":Vector2(650,1930),
		"who":["the seed collector"],"guest":"the seed collector",
		"photo":"Golden Drift","stamp":"ground",
		"ask":"Skim the meadow end to end,\nwheels in the flowers."},
	{"id":"lupine_arches","where":"Lupine Arches","at":Vector2(-1425,2340),
		"who":["the surveyor","the naturalist"],"guest":"the naturalist",
		"photo":"Lupine Arches","stamp":"arch",
		"ask":"We’re at the first arch.\nFly through it, close to us."},
	{"id":"crooked_mile","where":"The Crooked Mile","at":Vector2(-2023,2206),
		"from":Vector2(-2180,2115),"to":Vector2(-1905,2270),
		"who":["the acrobat"],"guest":"the acrobat",
		"photo":"Crooked Mile","stamp":"arch",
		"ask":"Three crooked arches in a row.\nTake all three in one go!"},
	{"id":"cathedral","where":"Ridge Cathedral","at":Vector2(91,817),
		"who":["the photographer","the climber"],"guest":"the climber",
		"photo":"Low arch","stamp":"arch",
		"ask":"Through the great arch, please,\nas low as you dare."},
	{"id":"meadow_gate","where":"Meadow Gate","at":Vector2(395,380),
		"who":["the gatekeeper","the rambler","the guide"],"guest":"the rambler",
		"photo":"Meadow Gate","stamp":"arch",
		"ask":"The gate’s always open.\nFly straight through it."},
	{"id":"fin_falls","where":"Fin Falls","at":Vector2(-270,208),
		"who":["the trail guide","the backpacker"],"guest":"the backpacker",
		"photo":"Fin Falls","stamp":"rock",
		"ask":"There’s a way through behind the\nwater. In one side, out the other!"},
	{"id":"spruce_avenue","where":"Spruce Avenue","at":Vector2(268,-230),
		"from":Vector2(130,-196),"to":Vector2(412,-261),
		"who":["the painter","the botanist"],"guest":"the botanist",
		"photo":"Spruce Avenue","stamp":"tree",
		"ask":"Fly east between the two rows,\nlower than the treetops."},
	{"id":"east_fork","where":"East Fork","at":Vector2(2055,-1502),
		"who":["the east fork keeper"],"guest":"the east fork keeper",
		"photo":"Under the bridge","stamp":"arch",
		"ask":"I’ll wave from the bridge.\nYou go under it."},
	{"id":"lake_falls","where":"Lake Falls","at":Vector2(2770,-2280),
		"who":["the birder","the ranger"],"guest":"the ranger",
		"photo":"Water skim","stamp":"water",
		"ask":"Skim the pool below the falls.\nThe birds won’t mind."},
	{"id":"stone_wings","where":"Stone Wings","at":Vector2(2600,-3320),
		"from":Vector2(2600,-3190),"to":Vector2(2600,-3440),
		"who":["the kayaker"],"guest":"the kayaker",
		"photo":"Stone Wings","stamp":"arch",
		"ask":"Fly north between the stone wings,\nthen through the pair behind."},
	{"id":"the_gorge","where":"The Gorge","at":Vector2(-665,-849),
		"who":["the daredevil"],"guest":"the daredevil",
		"photo":"Gorge stunt","stamp":"roll",
		"ask":"Show me something! Any stunt,\nright here by the bridge."},
	{"id":"spruce_slalom","where":"Spruce Slalom","at":Vector2(-1350,-2042),
		"from":Vector2(-1275,-1851),"to":Vector2(-1420,-2215),
		"who":["the ferryman","the fisher"],"guest":"the fisher",
		"photo":"Spruce Slalom","stamp":"slalom",
		"ask":"Four stands, one weave. Pass right\nof the first, left of the next."},
	{"id":"west_watch","where":"West Watch","at":Vector2(-1800,-2985),
		"who":["the lookout","the scrambler"],"guest":"the lookout",
		"photo":"West Watch","stamp":"arch",
		"ask":"Come through the ribs\nand out over the lake."},
]

static func index(id: String) -> int:
	for i in ITEMS.size():
		if ITEMS[i].id == id: return i
	return -1

## The challenge `label` watches, or "" (the campers).
static func of(label: String) -> String:
	for item: Dictionary in ITEMS:
		if label in item.who: return item.id
	return ""

static func done(book: PilotBook, id: String) -> bool:
	return book != null and book.found.has(FOUND+id)

## Marks it done; true the first time. Kept at once.
static func finish(book: PilotBook, id: String) -> bool:
	if book == null or not book.find(FOUND+id): return false
	book.save()
	return true

## Those done, as ITEMS indices -> true (the map's `prints`).
static func finished(book: PilotBook) -> Dictionary:
	var out := {}
	for i in ITEMS.size():
		if done(book,ITEMS[i].id): out[i] = true
	return out

static func all_done(book: PilotBook) -> bool:
	return finished(book).size() == ITEMS.size()

## The scrapbook's photo for `id`, its newest, or {}.
static func photo(album: Scrapbook, id: String) -> Dictionary:
	for entry in album.photos():
		if entry.get("for","") == id: return entry
	return {}
