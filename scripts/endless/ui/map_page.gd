extends Control
## The map (M, the pad's View, or the pause menu's Map): one cream sheet over
## the held flight with the land from above, north (-z) up. ChartSurvey
## samples the flight's terrain. ChartWash paints it under the marks.
##
## The map shows named places, the Peak, the start and the plane's heading.
## When the plane is outside the view, an arrow on the frame points to it.
## In the Western Isles and Nahanni it opens on the spectators' flags: F and R
## or the bumpers cycle them, N or A picks the nearest open one, a click opens
## one's letter. Tab or the pad's X hides them and shows the landmarks.
##
## An overlay, as the logbook (logbook_book.gd): open, it is `game.overlay`
## (the main scene's keys go quiet) and the tree is held; this runs through
## it. Arrows, WASD or the left stick pan; Q / E, - / =, the wheel or the
## triggers zoom; C or the pad's Y centres on the plane; M, Esc, the pad's B
## or View close it. The mouse drags the sheet when it is free. Closed, it
## neither processes nor takes input.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Pad = preload("res://scripts/pad.gd")
const ChartSurvey = preload("res://scripts/endless/ui/chart_survey.gd")
const ChartWash = preload("res://scripts/endless/ui/chart_wash.gd")
const Land = preload("res://scripts/endless/ui/map_land.gd")
## Nahanni's survey (tools/map_survey.py): land, water, the woods' density,
## open ground as a layer, its places. On it the page has tools for the
## developer: a cursor (the frame's middle: its x, z and ground), numbered
## pins kept in PINS_FILE, and the open-ground toggle. With people to fly for
## the flags come first. The tools stay on the keyboard, and show with the
## flags hidden or from the first P, X or O.
const Survey = preload("res://scripts/endless/ui/map_land_nahanni.gd")
const PINS_FILE := "user://map_pins.json"
## Zoomed all the way in, one of the survey picture's SURVEY_PX pixels (3.3 m)
## is this many screen px: closer only blurs it.
const SURVEY_TEXEL_PX := 2.5
const SURVEY_PX := 3072.0
const SURVEY_FOOT := [["Arrows","LS","pan"],["Q E","LT RT","zoom"],["P","A","pin"],["X","X","unpin"],["O","RB","open ground"],["C","Y","plane"],["M","B","close"]]
## The same with flags to go back to: the pad's buttons are theirs.
const SURVEY_REQUEST_FOOT := [["F","RB","requests"],["Arrows","LS","pan"],["Q E","LT RT","zoom"],["P","","pin"],["X","","unpin"],["O","","open ground"],["C","Y","plane"],["M","B","close"]]
const OPEN_INK := Color("b8461c")
const PIN_INK := Color("a3241c")
const CitadelSite = preload("res://scripts/endless/citadel_site.gd")
const TombsSite = preload("res://scripts/endless/tombs_site.gd")
const AgoraSite = preload("res://scripts/endless/agora_site.gd")
const TheatreSite = preload("res://scripts/endless/theatre_site.gd")
const AqueductSite = preload("res://scripts/endless/aqueduct_site.gd")
const SanctuarySite = preload("res://scripts/endless/sanctuary_site.gd")
const ArenaSite = preload("res://scripts/endless/arena_site.gd")
const TempleSite = preload("res://scripts/endless/temple_site.gd")
const ViaductSite = preload("res://scripts/endless/viaduct_site.gd")
const DomeSite = preload("res://scripts/endless/dome_site.gd")
const BridgeSite = preload("res://scripts/endless/bridge_site.gd")
const WildPlaced = preload("res://scripts/endless/world/wilderness/placed.gd")
const Glyphs = preload("res://scripts/endless/near_glyphs.gd")
const Book = preload("res://scripts/endless/ui/book_kit.gd")
const Menu = preload("res://scripts/endless/ui/menu_base.gd")
const LaunchArgs = preload("res://scripts/launch_args.gd")

## The sheet, mock px (the 1280x800 frame), and the map's frame inside it.
const SHEET := Rect2(44.0,30.0,1192.0,704.0)
const FRAME_IN := Rect2(30.0,42.0,52.0,20.0)
## Zoom: px a metre as a multiple of the whole box fitting the frame's height.
const ZOOM_OPEN := 2.4
const ZOOM_MOST := 5.0
const ZOOM_LEAST := 1.0
const ZOOM_STEP := 1.25
## Pan speed at full stick, frames a second; zoom speed held, doublings a second.
const PAN := 0.9
const ZOOM_RATE := 1.6
const WASH_A := 0.42
const WASH_T := 0.2
## The temples' and falls' names, by their handles.
const TEMPLE_NAMES := {"way/isle":"Isle temple","way/bay":"Bay temple","way/south":"South temple"}
const FALLS_NAMES := {"wild/river_falls":"River falls","wild/tarn_falls":"Tarn falls","wild/mere_falls":"Mere falls"}
const WATER_INK := Color("335866")
## The marks: each place a glyph (near_glyphs.gd) on an ink disc rimmed in
## cream, the plane the dart glyph (the tick's colour)
## turned its heading's way. Discs' diameters and the plane's box, mock px;
## a glyph's 24-unit box is GLYPH_IN of its disc. --map-marks=old draws the
## squares, triangles and circles before them.
const PLACE_GLYPHS := {"Citadel":"citadel","Town":"ruin","Theatre":"theatre","Sanctuary":"temple","Colosseum":"arena",
	"Great dome":"dome","Great bridge":"arch"}
const KIND_GLYPHS := {"temple":"temple","falls":"falls","peak":"peak","ruin":"ruin"}
const MARK_D := 22.0
const PEAK_D := 28.0
const START_D := 20.0
const PLANE_D := 30.0
const GLYPH_IN := 0.8
const RIM := 1.5
const MARK_RIM := Color("efe8d4")
const FOOT := [["Arrows","LS","pan"],["Q E","LT RT","zoom"],["C","Y","plane"],["M","B","close"]]

const Invitations = preload("res://scripts/endless/ui/isle_invitations.gd")
const REQUEST_FOOT := [["F","RB","requests"]] + FOOT
const GUIDE_FOOT := [["R F","LB RB","flags"],["N","A","nearest open"],["Tab","X","hide flags"]] + FOOT
const Valley = preload("res://scripts/endless/world/nahanni/valley_mail.gd")
## Paper kept round Nahanni's flags in the view it opens on, mock px, and the
## least zoom (of the whole sheet's fit) that keeps the close ones apart.
const FLAG_ROOM := Vector2(70,58)
const FLAGS_LEAST := 1.35
## The flags: this land's list (isle_invitations.gd draws them), and those
## saved (index -> true).
var _items: Array = Invitations.ITEMS
var _album: Scrapbook
var _can_guide := false
var _guide := true
var _in_order := false
var _hover := -1
var _press_at := Vector2.INF
var _mouse_before := Input.MOUSE_MODE_VISIBLE
var _request := -1
var _prints := {}

var game: Node
## The view: its centre (world x, z) and px a metre (screen px).
var centre := Vector2.ZERO
var zoom := 1.0
var _zoom_to := 1.0
var _sample := ChartSurvey.new()
var _wash := ChartWash.new()
var _bounds := Land.BOX
var _title := ""
var _tex: Texture2D
var _land := false
var _park := false
var _isles := false
const PARK_BOX := Rect2(-1600,-100,8000,8000)
const PARK_PICTURE := "res://assets/ui/map/land_stunt_park.png"
const PARK_PLACES := [
	{"name":"The Skylight","neighbour":Vector2(1650,1230),"kind":"coast","glyph":"arch","at":Vector2(1500,1400)},
	{"name":"The Broken Crown","kind":"coast","glyph":"arch","at":Vector2(1650,1230)},
	{"name":"The Ravine","kind":"coast","glyph":"arch","at":Vector2(1840,3120)},
	{"name":"Southern Arch","kind":"coast","glyph":"arch","at":Vector2(2130,5660)},
	{"name":"The Fold","kind":"coast","glyph":"peak","at":Vector2(2550,2260)},
	{"name":"High Falls","kind":"falls","glyph":"falls","at":Vector2(3930,2320)},
	{"name":"The Drums","kind":"coast","glyph":"peak","at":Vector2(950,1300)},
	{"name":"The Split Headland","kind":"coast","glyph":"arch","at":Vector2(1460,3900)},
	{"name":"The Abbey at Low Tide","kind":"coast","glyph":"ruin","at":Vector2(2600,6960)},
	{"name":"The Last Meadow","kind":"coast","glyph":"ruin","at":Vector2(2070,6220)},
	{"name":"The Strand","kind":"coast","glyph":"ruin","at":Vector2(3392,4178)},
]
var _places: Array = []
var _view: Control
var _age := 0.0
var _was_paused := false
var _drag := false
## The marks as they were (squares, triangles, circles): --map-marks=old.
var old_marks := false
## Nahanni's survey: shown, its open-ground layer on, the pins (every
## world's, {n, world, x, z, y}), the cursor's ground.
var survey := false
var show_open := false
var pins: Array = []
var _open_tex: Texture2D
var _cursor_y := NAN
var _cursor_at := Vector2.INF
## P, X or O pressed since the map opened: the survey's tools show over the flags.
var _tools := false

func _init(host: Node = null) -> void:
	game = host
	name = "MapPage"
	old_marks = "--map-marks=old" in LaunchArgs.user_args()
	_in_order = "--park-guide" in LaunchArgs.user_args()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)
	set_process_input(false)
	_view = Control.new()
	_view.name = "Sheet"
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_view.draw.connect(_draw_sheet)
	add_child(_view)
	_view.add_child(_wash)
	_sample.name = "ChartSurvey"
	_sample.updated.connect(_view.queue_redraw)
	add_child(_sample)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Godot turns these on at ready for a script with _process and _input.
	set_process(false)
	set_process_input(false)
	resized.connect(_layout)
	# Start the preview after the scene settles, or on M if that's sooner.
	get_tree().create_timer(0.5).timeout.connect(_warm)

func is_open() -> bool:
	return game != null and game.overlay == self

## Opens it on the plane (only when no other overlay is up).
func open_map() -> void:
	if game == null or game.overlay != null: return
	game.overlay = self
	_build()
	_layout()
	_go_home()
	_age = 0.0
	_tools = false
	_drag = false
	_hover = -1
	_press_at = Vector2.INF
	if _can_guide:
		_mouse_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	set_process(true)
	set_process_input(true)
	_was_paused = get_tree().paused
	get_tree().paused = true
	if game.has_method("key_line_under"): game.key_line_under(true)
	queue_redraw()

func close_map() -> void:
	if not is_open(): return
	game.overlay = null
	if _can_guide: Input.mouse_mode = _mouse_before
	visible = false
	set_process(false)
	set_process_input(false)
	get_tree().paused = _was_paused
	if game.has_method("key_line_under"): game.key_line_under(false)

func _exit_tree() -> void:
	# Never leave the tree held behind it.
	if is_open(): close_map()

# --- What it shows -----------------------------------------------------------------------

## Keep each published sheet's box for its marks and printed overlays.
## Ask the whole profile, not a spot on it: a patchwork can include
## Nahanni or Wilderness without having either one's geography.
func _chart() -> void:
	if game == null or game.get("field") == null or game.get("world") == null: return
	var world: RefCounted = game.world
	var land_seed := int(game.field.seed)
	_isles = str(world.id) == "stunt_park"
	_park = _isles and land_seed == 1
	_land = _park or (land_seed == Land.SEED and str(world.id) in [Land.WORLD,"doors"])
	survey = land_seed == Survey.SEED and str(world.id) == Survey.WORLD
	_title = Menu.place_name() if _isles else ("Wilderness" if _land else str(world.title))
	if _park: _bounds = PARK_BOX
	elif _land: _bounds = Land.BOX
	elif survey: _bounds = Survey.BOX
	else: _bounds = _field_box()
	_sample.start(game,_bounds)

## A new field's own coast or rim, or a local sheet on endless land.
## Extend it on reopening if the flight has left the last sheet.
func _field_box() -> Rect2:
	var edge: Vector4 = game.field.edge()
	var start := _start()
	var b := Rect2(start-Land.BOX.size*0.5,Land.BOX.size)
	if _isles:
		b = PARK_BOX
	elif edge.z > 0.0:
		b = Rect2(Vector2(edge.x,edge.y)-Vector2.ONE*edge.z,Vector2.ONE*(edge.z*2.0))
	for pos: Vector2 in [start,plane_at()]:
		if b.grow(-200.0).has_point(pos): continue
		b = b.merge(Rect2(pos.snapped(Vector2(1000,1000))-Vector2(1500,1500),Vector2(3000,3000)))
	var side := maxf(b.size.x,b.size.y)
	return Rect2(b.get_center()-Vector2.ONE*side*0.5,Vector2.ONE*side)

func _build() -> void:
	_chart()
	var stops: Node = game.get("nahanni_stops")
	_can_guide = (_park and game.get("park_people") != null) or (survey and stops != null and not stops.people.is_empty())
	_guide = _can_guide and _guide
	if _can_guide: _open_mail()
	# Old engravings cover an early open during the first survey pass.
	# Nahanni's fine river and wood detail stays available at full zoom.
	var printed := _land and not (_park and "--open-isles" in LaunchArgs.user_args())
	if _tex == null and (survey or (printed and _sample.texture == null)):
		_tex = _take(Survey.PICTURE if survey else (PARK_PICTURE if _park else Land.PICTURE))
	_places = PARK_PLACES if _park else (places(game) if _land else [])
	if survey:
		if _open_tex == null: _open_tex = _take(Survey.OPEN)
		for row: Array in Survey.PLACES:
			_places.append({"name":str(row[0]),"kind":"falls" if str(row[1]) == "falls" else "ruin","glyph":str(row[2]),"at":Vector2(float(row[3]),float(row[4]))})
		if pins.is_empty(): pins = load_pins()
		_cursor_at = Vector2.INF

## This land's flags, and which are saved: the Isles by the photos kept,
## Nahanni by what the pilot's book has done.
func _open_mail() -> void:
	if not survey:
		_items = Invitations.ITEMS
		_prints = Invitations.collected()
		return
	_items = Valley.items(game.book)
	_prints = Valley.saved(game.book)
	_album = Scrapbook.open()

func _warm(tries := 10) -> void:
	if not is_inside_tree(): return
	if game == null or game.get("field") == null or game.get("world") == null:
		# The world isn't up yet: ask again in a moment.
		if tries > 0: get_tree().create_timer(2.0).timeout.connect(_warm.bind(tries-1))
		return
	_chart()
	if not survey: return
	for p: String in [Survey.PICTURE,Survey.OPEN]:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(p)

static func _take(path: String) -> Texture2D:
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(path) as Texture2D
	return load(path) as Texture2D

# --- Pins ---------------------------------------------------------------------------------

## Every world's pins from PINS_FILE ({n, world, x, z, y} each).
static func load_pins() -> Array:
	if not FileAccess.file_exists(PINS_FILE): return []
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(PINS_FILE))
	if got is Dictionary and (got as Dictionary).get("pins") is Array: return (got as Dictionary).pins
	return []

func save_pins() -> void:
	var f := FileAccess.open(PINS_FILE,FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify({"note":"Map pins (map_page.gd): world x, z (m, north is -z), ground height y (m).","pins":pins},"\t"))
	f.close()

## This world's pins.
func world_pins() -> Array:
	return pins.filter(func(p: Dictionary) -> bool: return str(p.get("world","")) == Survey.WORLD)

## A pin at the cursor, numbered one past this world's highest.
func drop_pin() -> Dictionary:
	var n := 0
	for p: Dictionary in world_pins(): n = maxi(n,int(p.n))
	var y := cursor_height()
	var pin := {"n":n+1,"world":Survey.WORLD,"x":snappedf(centre.x,0.1),"z":snappedf(centre.y,0.1),"y":snappedf(y,0.1)}
	pins.append(pin)
	save_pins()
	print("map: pin %d at %.1f, %.1f (ground %.1f m)" % [pin.n,pin.x,pin.z,y])
	_view.queue_redraw()
	return pin

## Takes away this world's pin nearest the cursor; {} when there is none.
func remove_pin() -> Dictionary:
	var best: Dictionary = {}
	var d := INF
	for p: Dictionary in world_pins():
		var e := Vector2(float(p.x),float(p.z)).distance_to(centre)
		if e < d:
			d = e
			best = p
	if best.is_empty(): return best
	pins.erase(best)
	save_pins()
	print("map: pin %d removed" % int(best.n))
	_view.queue_redraw()
	return best

## The ground's height under the cursor (the frame's middle).
func cursor_height() -> float:
	if _cursor_at != centre:
		_cursor_at = centre
		_cursor_y = float(game.field.height(centre.x,centre.y)) if game != null and game.get("field") != null else NAN
	return _cursor_y

func toggle_open() -> void:
	show_open = not show_open
	_view.queue_redraw()

## The built places: {name, kind (ruin, temple, falls, peak, road), at, line}.
## Their spots are their own scripts' constants; the Peak's is the land's.
static func places(host: Node) -> Array:
	var out := [
		{"name":"Citadel","kind":"ruin","at":CitadelSite.KEEP_C},
		{"name":"Road of tombs","kind":"road","line":TombsSite.LINE},
		{"name":"Town","kind":"ruin","at":AgoraSite.KEEP_C},
		{"name":"Theatre","kind":"ruin","at":TheatreSite.C},
		{"name":"Aqueduct","kind":"road","line":AqueductSite.LINE},
		{"name":"Sanctuary","kind":"ruin","at":SanctuarySite.O},
		{"name":"Colosseum","kind":"ruin","at":ArenaSite.CENTRE},
		# The viaduct's two ends and its middle (viaduct_site.gd lays it from O along DIR_DEG).
		{"name":"Viaduct","kind":"road","line":[Vector2(-3512.0,-3866.1),Vector2(-3221.3,-3362.6),Vector2(-2930.6,-2859.1)]},
		{"name":"Great dome","kind":"ruin","at":DomeSite.C},
		{"name":"Great bridge","kind":"ruin","at":BridgeSite.O}]
	for handle: String in TempleSite.SITES:
		out.append({"name":str(TEMPLE_NAMES.get(handle,"Temple")),"kind":"temple","at":TempleSite.SITES[handle].at})
	for row: Array in WildPlaced.SITES:
		if str(row[1]) == "curtain": out.append({"name":str(FALLS_NAMES.get(str(row[0]),"Falls")),"kind":"falls","at":Vector2(float(row[3]),float(row[4]))})
	var field: RefCounted = host.get("field") if host != null else null
	var pk: RefCounted = field.peak() if field != null and field.has_method("peak") else null
	if pk != null: out.append({"name":"The Peak","kind":"peak","at":pk.centre})
	for p: Dictionary in out:
		p.glyph = str(PLACE_GLYPHS.get(str(p.name),KIND_GLYPHS.get(str(p.kind),"")))
		if p.has("line"):
			var line: Array = p.line
			p.at = line[int(line.size()*0.5)]
	return out

## The plane (world x, z) and its heading.
func plane_at() -> Vector2:
	var plane: RefCounted = game.get("plane")
	if plane == null: return Vector2.ZERO
	var p: Vector3 = plane.position
	return Vector2(p.x,p.z)

func _heading() -> float:
	var plane: RefCounted = game.get("plane")
	if plane == null: return 0.0
	# Over the top of a loop (`--loops`) the nose points back along the heading.
	return float(plane.heading)+(PI if cos(float(plane.pitch)) < 0.0 else 0.0)

func box() -> Rect2:
	return _bounds

func _start() -> Vector2:
	if _park: return game._start
	if _land: return Land.START
	if survey: return Survey.START
	var s: Variant = game.get("_start")
	return s if s is Vector2 else Vector2.ZERO

## The page as text lines (for drivers and checks).
func lines() -> Array:
	var out := ["land | %s survey" % _title,
		"open | %s" % ("on" if show_open else "off"),"cursor | %.1f %.1f ground %.1f" % [centre.x,centre.y,cursor_height()],
		"pins | %s" % ", ".join(world_pins().map(func(p: Dictionary) -> String: return "%d@%.0f,%.0f" % [int(p.n),float(p.x),float(p.z)])),
		"centre | %.0f %.0f" % [centre.x,centre.y],"zoom | %.3f px/m (%.2f of fit)" % [zoom,zoom/_fit()],
		"plane | %.0f %.0f %s" % [plane_at().x,plane_at().y,"pinned" if pinned() else "in view"]]
	for p: Dictionary in _places: out.append("  %s (%s) | %.0f %.0f" % [p.name,p.kind,p.at.x,p.at.y])
	return out

# --- The view ----------------------------------------------------------------------------

## The map's frame, screen px.
func _frame() -> Rect2:
	var k := Kit.scale_of(size)
	var s := Rect2(((size-SHEET.size*k)*0.5).round(),SHEET.size*k)
	s.position.y = roundf(SHEET.position.y*k)
	return Rect2(s.position+FRAME_IN.position*k,s.size-(FRAME_IN.position+FRAME_IN.size)*k)

func _sheet() -> Rect2:
	var k := Kit.scale_of(size)
	var s := Rect2(((size-SHEET.size*k)*0.5).round(),SHEET.size*k)
	s.position.y = roundf(SHEET.position.y*k)
	return s

func _layout() -> void:
	var f := _frame()
	# The island chart fits by height. Preserve the same patch of sea
	# when the player resizes the map while reading a letter.
	var ratio := f.size.y / maxf(_view.size.y,1.0)
	_view.position = f.position
	_view.size = f.size
	if is_open() and _can_guide and ratio > 0:
		zoom *= ratio
		_zoom_to *= ratio
		centre = _clamp(centre)
		_hover = -1
	queue_redraw()
	_view.queue_redraw()

## Fit the whole chart.
func _fit() -> float:
	var scale_by := _frame().size.maxf(1.0)/box().size
	return minf(scale_by.x,scale_by.y)

## The view it opens on: the Isles whole, else round the plane. Nahanni's
## flags stand in the middle of a far wider sheet, so it opens on them.
func _home_zoom() -> float:
	if _isles: return _fit()
	if not _can_guide: return _fit()*ZOOM_OPEN
	return _zoom_on(_flags_box())

func _go_home() -> void:
	zoom = _home_zoom()
	_zoom_to = zoom
	centre = _clamp(_flags_box().get_center() if survey and _can_guide else plane_at())

func _zoom_on(b: Rect2) -> float:
	var room := (_view.size-2.0*FLAG_ROOM*Kit.scale_of(size)).maxf(1.0)/b.size.maxf(1.0)
	return minf(room.x,room.y)

## Every flag, and the plane unless it is too far off (its arrow on the frame
## points to it then), world (x, z).
func _flags_box() -> Rect2:
	var out := Rect2(_items[0].at,Vector2.ZERO)
	for item: Dictionary in _items: out = out.expand(item.at)
	var both := out.expand(plane_at())
	return both if _zoom_on(both) >= _fit()*FLAGS_LEAST else out

## The part of the view the plane's marker stays inside (the view's px).
func _inner() -> Rect2:
	return Rect2(Vector2.ZERO,_view.size).grow(-16.0*Kit.scale_of(size))

## True when the plane is outside the view and its marker pinned to the edge.
func pinned() -> bool:
	return not _inner().has_point(to_screen(plane_at()))

## A world (x, z) on the screen (the view's own px).
func to_screen(p: Vector2) -> Vector2:
	return _view.size*0.5+(p-centre)*zoom

## A centre that keeps the box over the whole view where it can (centred
## on an axis it is narrower than the view along).
func _clamp(p: Vector2) -> Vector2:
	var b := box()
	var half := _view.size*0.5/zoom
	var out := p
	for i in 2:
		if half[i]*2.0 >= b.size[i]: out[i] = b.get_center()[i]
		else: out[i] = clampf(p[i],b.position[i]+half[i],b.end[i]-half[i])
	return out

## The view's centre to world (x, z) (kept over the box), drawn again.
func look_at(p: Vector2) -> void:
	centre = _clamp(p)
	_view.queue_redraw()

## The view zoomed by `by`, about the frame's point `about` (its own px).
func zoom_by(by: float, about := Vector2.INF) -> void:
	var fit := _fit()
	var most := fit*ZOOM_MOST
	if _isles: most = Kit.scale_of(size)*0.40
	# The survey's closest: a picture's pixel SURVEY_TEXEL_PX screen px across.
	if survey: most = maxf(most,SURVEY_TEXEL_PX*(float(_tex.get_width()) if _tex != null else SURVEY_PX)/Survey.BOX.size.x)
	var to := clampf(_zoom_to*by,fit*ZOOM_LEAST,most)
	if about.is_finite():
		# The world point under `about` stays there.
		var w := centre+(about-_view.size*0.5)/zoom
		zoom = to
		centre = _clamp(w-(about-_view.size*0.5)/to)
	_zoom_to = to

func _process(delta: float) -> void:
	if not is_open():
		close_map()
		return
	_age += delta
	var pan := Pad.stick(&"move_left",&"move_right",&"move_forward",&"move_back")
	var moved := false
	if pan != Vector2.ZERO:
		centre = _clamp(centre+pan*PAN*delta*_view.size.y/zoom)
		moved = true
	var z := Input.get_action_strength(&"zoom_in")-Input.get_action_strength(&"zoom_out")
	if absf(z) > 0.05:
		if _guide and _request >= 0 and z > 0 and _at_home():
			_select_request(_request,true)
		else: zoom_by(pow(2.0,z*ZOOM_RATE*delta))
	if absf(zoom-_zoom_to) > _zoom_to*0.001:
		zoom = lerpf(zoom,_zoom_to,1.0-exp(-delta*14.0))
		centre = _clamp(centre)
		moved = true
	elif zoom != _zoom_to:
		zoom = _zoom_to
		centre = _clamp(centre)
		moved = true
	if moved: _hover = -1
	if moved or _age < 0.4: _view.queue_redraw()
	if _age < 0.4: queue_redraw()

## Zoomed no closer than the view it opened on.
func _at_home() -> bool:
	var home := _home_zoom()
	return _zoom_to < home or is_equal_approx(_zoom_to,home)

## Keep the whole chain in sight while choosing. When already zoomed,
## follow each new flight and fit its approach and exit in the same view.
func _browse(step: int) -> void:
	if not _guide:
		_guide = true
		_open_mail()
		step = 0
	if _request < 0 and step > 0 and not _in_order: step = 0
	if step == 0: _select_request(Invitations.nearest(_items,plane_at(),_prints))
	else:
		var current := 0 if _request < 0 and step < 0 else _request
		_select_request(posmod(current+step,_items.size()))

func _select_request(i: int, inspect := false) -> void:
	_request = i
	_hover = -1
	var bounds := Rect2(_items[i].at,Vector2.ZERO)
	for p: Vector2 in Invitations.course(_items[i]): bounds = bounds.expand(p)
	if inspect or _zoom_to > _home_zoom()*1.01:
		var scale_by := _view.size/(bounds.size+Vector2.ONE*700)
		var desired := Kit.scale_of(size)*0.28 if inspect else _zoom_to
		zoom = maxf(_fit(),minf(desired,minf(scale_by.x,scale_by.y)))
		_zoom_to = zoom
		look_at(bounds.get_center())
	elif not _inner().has_point(to_screen(_items[i].at)):
		# Panned away from it.
		look_at(bounds.get_center())
	_view.queue_redraw()
	queue_redraw()

func _flag_at(at: Vector2) -> int:
	if not _guide or not Rect2(Vector2.ZERO,_view.size).has_point(at): return -1
	var k := Kit.scale_of(size)
	var flags := _flag_layout(k)
	for i: int in flags:
		if flags[i].has_point(at): return i
	return -1

func _input(event: InputEvent) -> void:
	if not is_open(): return
	var view := get_viewport()
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var at := motion.position-_view.global_position
		if _drag and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			if at.distance_to(_press_at) > 5*Kit.scale_of(size): _press_at = Vector2.INF
			if not _press_at.is_finite():
				centre = _clamp(centre-motion.relative/zoom)
				_view.queue_redraw()
		elif _guide:
			var hit := _flag_at(at)
			if hit != _hover:
				_hover = hit
				_view.queue_redraw()
		view.set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		var at := b.position-_view.global_position
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_press_at = at
				_hover = -1
			elif _guide and _drag and at.distance_to(_press_at) <= 5*Kit.scale_of(size):
				var hit := _flag_at(at)
				if hit >= 0: _select_request(hit,hit == _request)
				elif Rect2(Vector2.ZERO,_view.size).has_point(at): _request = -1
			_drag = b.pressed
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(ZOOM_STEP if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/ZOOM_STEP,at)
			_hover = -1
		_view.queue_redraw()
		view.set_input_as_handled()
		return
	# The stick's and the triggers' leans are read in `_process`.
	if event is InputEventJoypadMotion:
		view.set_input_as_handled()
		return
	var key := event as InputEventKey
	var code := KEY_NONE
	if key != null and key.pressed: code = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	var fresh := key == null or not key.echo
	var joy := event as InputEventJoypadButton
	var pad := joy.button_index if joy != null and joy.pressed else JOY_BUTTON_INVALID
	if (code in [KEY_M,KEY_ESCAPE] and fresh) or event.is_action_pressed(&"ui_cancel") or pad == JOY_BUTTON_BACK: close_map()
	elif _can_guide and ((code == KEY_F and fresh) or pad == JOY_BUTTON_RIGHT_SHOULDER):
		_browse(1)
	elif _guide and ((code == KEY_R and fresh) or pad == JOY_BUTTON_LEFT_SHOULDER):
		_browse(-1)
	elif _guide and ((code == KEY_N and fresh) or pad == JOY_BUTTON_A):
		_browse(0)
	elif _guide and ((code == KEY_TAB and fresh) or pad == JOY_BUTTON_X):
		_guide = false
		_request = -1
		_layout()
		_go_home()
		_view.queue_redraw()
	elif code in [KEY_E,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]:
		if _guide and _request >= 0 and _at_home(): _select_request(_request,true)
		else: zoom_by(ZOOM_STEP)
	elif code in [KEY_Q,KEY_MINUS,KEY_KP_SUBTRACT]: zoom_by(1.0/ZOOM_STEP)
	elif (code == KEY_C and fresh) or pad == JOY_BUTTON_Y: look_at(plane_at())
	# The survey's cursor: a pin at it, the nearest pin away, the open ground.
	# Over the flags the first P or X only brings up the cursor and the pins.
	elif survey and fresh and code in [KEY_P,KEY_X] and not _tools_up():
		_tools = true
		_view.queue_redraw()
	elif survey and ((code == KEY_P and fresh) or (pad == JOY_BUTTON_A and not _can_guide)): drop_pin()
	elif survey and ((code == KEY_X and fresh) or (pad == JOY_BUTTON_X and not _can_guide)): remove_pin()
	elif survey and ((code == KEY_O and fresh) or pad == JOY_BUTTON_RIGHT_SHOULDER):
		_tools = true
		toggle_open()
	elif key == null and joy == null: return
	# Every key and button stops here while the map is up.
	view.set_input_as_handled()

## The survey's cursor and pins show: always with no flags up, else once asked for.
func _tools_up() -> bool:
	return survey and (_tools or not _guide)

# --- Drawing -----------------------------------------------------------------------------

func _draw() -> void:
	if game == null: return
	var k := Kit.scale_of(size)
	var arrive := Kit.slip_in(_age)
	var a := arrive.y
	draw_rect(Rect2(Vector2.ZERO,size),Color(Kit.NIGHT,WASH_A*clampf(_age/WASH_T,0.0,1.0)))
	var r := _sheet()
	Kit.slip(self,r,k,a)
	Kit.head(self,r,r.position.y+8.0*k,k,"Spectator mail" if _guide else "Map",30.0,0.0,Kit.VALUE_PAD+(310.0 if _guide else 150.0),a)
	if _guide:
		var tally := "%d / %d photos" % [_prints.size(),_items.size()]
		if survey:
			tally = Valley.tally(game.book)
			Invitations.seal(self,Vector2(r.end.x-315*k,r.position.y+22*k),k*1.35,-0.09,a)
		else: Kit.Notes.icon(self,"Photo",Vector2(r.end.x-319*k,r.position.y+22*k),29*k,a)
		Kit.text(self,Kit.NUM,tally,Vector2(r.end.x-296*k,r.position.y+23*k),15,k,0,Kit.TEAL,0,a)
	Kit.text(self,Kit.MED,_title.to_upper(),Vector2(r.end.x-Kit.VALUE_PAD*k-10.0*k,r.position.y+23.0*k),10.5,k,0.2,Kit.DIM,1.0,a)
	# The frame: a fine double rule round the map, as a printed sheet's.
	var f := _frame()
	draw_rect(f.grow(4.0*k),Color(Kit.INK,0.55*a),false,maxf(roundf(1.0*k),1.0))
	draw_rect(f.grow(1.0*k),Color(Kit.INK,0.25*a),false,1.0)
	if Kit.look() == Kit.ILLUSTRATED:
		Book.tape(self,Vector2(f.position.x+(212 if _guide else 125)*k,r.position.y),k*0.85,-0.12,a)
		Book.tape(self,Vector2(f.end.x-146*k,r.end.y+k),k*0.9,-0.08,a)
	_view.modulate.a = a
	var keys := SURVEY_FOOT if survey else FOOT
	if _can_guide: keys = GUIDE_FOOT if _guide else (SURVEY_REQUEST_FOOT if survey else REQUEST_FOOT)
	Kit.prompts(self,Kit.pick(keys),size-Vector2(28.0,50.0)*k,k,true,false,a)

func _draw_sheet() -> void:
	var v := _view
	var k := Kit.scale_of(size)
	var b := box()
	var tl := to_screen(b.position)
	var br := to_screen(b.end)
	_wash.paint(v,Rect2(tl,br-tl),b.size.x,_sample.image,_sample.texture,_tex,survey,k,_isles)
	if survey and show_open and _open_tex != null: v.draw_texture_rect(_open_tex,Rect2(tl,br-tl),false)
	_draw_grid(v,k)
	if _land:
		for p: Dictionary in _places:
			if p.has("line"): _draw_line(v,p.line,k)
	if _guide:
		_draw_requests(v,k)
	else:
		_draw_start(v,to_screen(_start()),k)
		_draw_places(v,k)
	if _tools_up(): _draw_pins(v,k)
	_draw_furniture(v,k)
	_draw_plane(v,k)
	if _tools_up(): _draw_cursor(v,k)

## This world's pins: a numbered disc on a short stem, its foot on the spot.
func _draw_pins(v: Control, k: float) -> void:
	var r := 10.5*k
	for p: Dictionary in world_pins():
		var at := to_screen(Vector2(float(p.x),float(p.z)))
		var head := at-Vector2(0.0,19.0*k)
		v.draw_circle(at+Vector2(0.0,1.0*k),2.6*k,Color(Kit.NIGHT,0.35),true,-1.0,true)
		v.draw_line(at,head,MARK_RIM,maxf(3.6*k,2.0),true)
		v.draw_line(at,head,Kit.INK,maxf(1.6*k,1.0),true)
		v.draw_circle(at,2.0*k,Kit.INK,true,-1.0,true)
		v.draw_circle(head+Vector2(0.0,1.4*k),r+RIM*k+0.6*k,Color(Kit.NIGHT,0.3),true,-1.0,true)
		v.draw_circle(head,r+RIM*k,MARK_RIM,true,-1.0,true)
		v.draw_circle(head,r,PIN_INK,true,-1.0,true)
		var s := str(int(p.n))
		var px := 13.0 if s.length() < 2 else 11.0
		var ipx := maxi(roundi(px*k),4)
		var f := Kit.face(Kit.NUM,ipx,0.0)
		var w := f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx).x
		v.draw_string(f,Vector2(roundf(head.x-w*0.5),roundf(head.y+(f.get_ascent(ipx)-f.get_descent(ipx))*0.5)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,MARK_RIM)

## The cursor: a crosshair on the frame's middle and, top left, its world
## x, z and the ground's height there.
func _draw_cursor(v: Control, k: float) -> void:
	var c := (v.size*0.5).round()
	var gap := 5.0*k
	var arm := 14.0*k
	for d: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		v.draw_line(c+d*gap,c+d*(gap+arm),Color(MARK_RIM,0.9),maxf(3.4*k,2.0))
	for d: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		v.draw_line(c+d*gap,c+d*(gap+arm),Kit.INK,maxf(1.4*k,1.0))
	v.draw_circle(c,1.6*k,Kit.INK,true,-1.0,true)
	var y := cursor_height()
	var s := "x %d   z %d   ground %s" % [roundi(centre.x),roundi(centre.y),("%d m" % roundi(y)) if is_finite(y) else "-"]
	var px := 12.0
	var ipx := maxi(roundi(px*k),4)
	var f := Kit.face(Kit.NUM,ipx,0.04)
	var w := f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx).x
	var chip := Rect2(Vector2(14.0,14.0)*k,Vector2(w+20.0*k,24.0*k))
	v.draw_rect(Rect2(chip.position+Vector2(0.0,1.4*k),chip.size),Color(Kit.NIGHT,0.25))
	v.draw_rect(chip,Color(MARK_RIM,0.94))
	v.draw_rect(chip,Color(Kit.INK,0.6),false,1.0)
	v.draw_string(f,Vector2(roundf(chip.position.x+10.0*k),roundf(chip.get_center().y+(f.get_ascent(ipx)-f.get_descent(ipx))*0.5)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,Kit.INK)
	if show_open:
		var o := "OPEN GROUND"
		var fo := Kit.face(Kit.MED,maxi(roundi(10.0*k),4),0.16)
		var wo := fo.get_string_size(o,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(roundi(10.0*k),4)).x
		var tag := Rect2(Vector2(chip.end.x+8.0*k,chip.position.y),Vector2(wo+30.0*k,chip.size.y))
		v.draw_rect(tag,Color(MARK_RIM,0.94))
		v.draw_rect(tag,Color(Kit.INK,0.6),false,1.0)
		v.draw_rect(Rect2(tag.position+Vector2(8.0,8.0)*k,Vector2(8.0,8.0)*k),OPEN_INK)
		v.draw_string(fo,Vector2(roundf(tag.position.x+22.0*k),roundf(tag.get_center().y+(fo.get_ascent(maxi(roundi(10.0*k),4))-fo.get_descent(maxi(roundi(10.0*k),4)))*0.5)),o,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(roundi(10.0*k),4),Kit.INK)

## Faint kilometre lines across the whole sheet.
func _draw_grid(v: Control, k: float) -> void:
	var grid := 1000.0
	var col := Color(Kit.INK,0.07)
	var w0 := centre-v.size*0.5/zoom
	var w1 := centre+v.size*0.5/zoom
	var x := ceilf(w0.x/grid)*grid
	while x <= w1.x:
		var sx := roundf(to_screen(Vector2(x,0)).x)
		v.draw_line(Vector2(sx,0),Vector2(sx,v.size.y),col,1.0)
		x += grid
	var z := ceilf(w0.y/grid)*grid
	while z <= w1.y:
		var sy := roundf(to_screen(Vector2(0,z)).y)
		v.draw_line(Vector2(0,sy),Vector2(v.size.x,sy),col,1.0)
		z += grid

## A road or channel: a dashed ink line along its points.
func _draw_line(v: Control, line: Array, k: float) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in line: pts.append(to_screen(p))
	var dash := 5.0*k
	for i in pts.size()-1:
		var a := pts[i]
		var b := pts[i+1]
		var run := a.distance_to(b)
		var t := 0.0
		while t < run:
			v.draw_line(a.lerp(b,t/run),a.lerp(b,minf(t+dash,run)/run),Color(Kit.INK,0.75),maxf(1.6*k,1.0),true)
			t += dash*1.8

# Separate the two adjacent cliff markers at chart scale. At flight
# scale the marks return to their exact positions.
func _place_mark(p: Dictionary,k: float) -> Vector2:
	var at := to_screen(p.at)
	if p.has("neighbour"):
		var other := to_screen(p.neighbour)
		var offset := at-other
		var gap := (MARK_D+2.0*RIM+2.0)*k
		if offset.length()<gap: return other+offset.normalized()*gap
	return at

## Lay out the flags in view pixels, independent of selection. The same
## rectangles drive hit testing, so a flag stays put when its note opens.
func _flag_layout(k: float) -> Dictionary[int, Rect2]:
	var flags: Dictionary[int, Rect2] = {}
	var bounds := Rect2(Vector2.ZERO,_view.size)
	var taken: Array[Rect2] = [_mark_rect(to_screen(plane_at()),PLANE_D,k),
		Rect2(_view.size.x-76*k,0,76*k,86*k)]
	# Reserve both ends of every flight before planting the first pole.
	for item: Dictionary in _items:
		taken.append(_mark_rect(to_screen(item.at),11,k))
		if item.has("to"):
			taken.append(_mark_rect(to_screen(item.to),18,k))
			taken.append(_mark_rect(to_screen(item.from),10,k))
	for i in _items.size():
		var pin := to_screen(_items[i].at)
		if not bounds.has_point(pin): continue
		var side := -1.0 if pin.x < _view.size.x*0.5 else 1.0
		var best := INF
		for offset: Vector2 in [Vector2(32,-30),Vector2(-32,-30),Vector2(44,-10),Vector2(-44,-10),
				Vector2(36,23),Vector2(-36,23),Vector2(58,-30),Vector2(-58,-30),
				Vector2(35,-50),Vector2(-35,-50),Vector2(34,46),Vector2(-34,46)]:
			var head := pin+Vector2(offset.x*side,offset.y)*k
			var cell := Rect2(head-Vector2(25,17)*k,Vector2(50,34)*k)
			if not bounds.encloses(cell): continue
			var overlap := 0.0
			for t in taken: overlap += cell.intersection(t).get_area()
			if overlap < best:
				flags[i] = cell
				best = overlap
			if best == 0: break
		if flags.has(i): taken.append(flags[i])
	return flags

## Place mail over the water to either side. Avoid hiding a flag, the flight,
## the compass or the pilot even when the paper has been zoomed and dragged.
func _letter_rect(flags: Dictionary[int, Rect2], path: PackedVector2Array, k: float) -> Rect2:
	var flag := flags[_request].get_center()
	var dims := Invitations.NOTE*k
	var best := INF
	var choice := Rect2()
	var far := _view.size.x-dims.x-38*k
	var left := 38*k
	var sides := [left,far] if flag.x < _view.size.x*0.5 else [far,left]
	var avoid: Array[Rect2] = [_mark_rect(to_screen(plane_at()),PLANE_D,k)]
	for p in path: avoid.append(_mark_rect(p,28,k))
	for x: float in sides:
		for row in 7:
			var y := lerpf(94*k,_view.size.y-dims.y-61*k,row/6.0)
			var rect := Rect2(Vector2(x,y),dims)
			var edge := rect.grow(14*k)
			var cost := flag.distance_to(rect.get_center())/k
			if rect.has_point(flag): cost += 10000
			for other: Rect2 in flags.values():
				if other.intersects(edge): cost += 2000
			for t in avoid:
				if t.intersects(edge): cost += 10000
			if cost < best:
				best = cost
				choice = rect
	return choice

func _draw_requests(v: Control, k: float) -> void:
	var flags := _flag_layout(k)
	var path := PackedVector2Array()
	var letter := Rect2()
	if _request >= 0:
		path = Invitations.course(_items[_request])
		for j in path.size(): path[j] = to_screen(path[j])
		if flags.has(_request):
			letter = _letter_rect(flags,path,k)
			var head := flags[_request].get_center()
			var side := signf(head.x-letter.get_center().x)
			var edge := letter.get_center()+Vector2(letter.size.x*0.5*side,0)
			Invitations.thread(v,edge,head-Vector2(20*side,0)*k,k)
		_draw_course(v,path,k)
	for i: int in flags:
		var pin := to_screen(_items[i].at)
		Invitations.pennant(v,pin,flags[i].get_center(),i,k,i == _request,i == _hover,_prints.has(i))
	if not letter.has_area(): return
	var item: Dictionary = _items[_request]
	var saved := _prints.has(_request)
	if survey:
		var kept := not Valley.Challenges.photo(_album,item.id).is_empty()
		Invitations.note(v,letter,plane_at(),k,_request,item,saved,Valley.delivery(item,kept,saved),"",kept or not saved)
	else: Invitations.note(v,letter,plane_at(),k,_request,item,saved,Invitations.delivery(_request,saved))

func _draw_course(v: Control, path: PackedVector2Array, k: float) -> void:
	var start := path[0]
	var ink := Invitations.VERMILION
	var hot := to_screen(_items[_request].at)
	var loop := PackedVector2Array()
	for j in 39:
		var t := j*0.18+0.4
		loop.append(hot+Vector2(cos(t)*18,sin(t)*13).rotated(-0.37)*(0.93+j*0.005)*k)
	v.draw_polyline(loop,Invitations.STOCK,4.5*k,true)
	v.draw_polyline(loop,ink,2.3*k,true)
	if path.size() < 2: return
	var end := path[-1]
	var d := path[-2].direction_to(end)
	var arrow := PackedVector2Array([end+(-d*8+d.orthogonal()*6)*k,end+d*4*k,end+(-d*8-d.orthogonal()*6)*k])
	for outline in [true,false]:
		var color := Invitations.STOCK if outline else ink
		var width := (6 if outline else 3)*k
		v.draw_polyline(path,color,width,true)
		v.draw_polyline(arrow,color,width,true)
		v.draw_circle(start,6*k if outline else 4*k,color,true,-1,true)
	v.draw_circle(start,2.4*k,Invitations.STOCK,true,-1,true)
	for j in range(1,path.size()-1):
		if path[j].distance_to(hot) < 7*k or path[j].distance_to(end) < 14*k: continue
		v.draw_circle(path[j],4.1*k,ink,true,-1,true)
		v.draw_circle(path[j],2*k,Invitations.STOCK,true,-1,true)

func _draw_places(v: Control, k: float) -> void:
	var taken: Array[Rect2] = []
	if not old_marks:
		taken.append(_mark_rect(to_screen(_start()),START_D,k))
	var order := _places.duplicate()
	if Kit.look() == Kit.ILLUSTRATED: taken.append(Rect2(v.size.x-74*k,0,74*k,84*k))
	# The Peak's name first, then the rest by kind.
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return _rank(p) < _rank(q))
	for p: Dictionary in order:
		var at := _place_mark(p,k)
		if not old_marks:
			var d := _mark_d(p)
			if d > 0.0:
				_mark(v,str(p.glyph),at,d,k)
				taken.append(_mark_rect(at,d,k))
			continue
		match str(p.kind):
			"ruin":
				v.draw_rect(Rect2(at-Vector2(3.5,3.5)*k,Vector2(7.0,7.0)*k),Kit.CREAM)
				v.draw_rect(Rect2(at-Vector2(3.5,3.5)*k,Vector2(7.0,7.0)*k),Kit.INK,false,maxf(1.5*k,1.0))
				taken.append(Rect2(at-Vector2(4.0,4.0)*k,Vector2(8.0,8.0)*k))
			"temple":
				var t := PackedVector2Array([at+Vector2(0,-4.5)*k,at+Vector2(4.5,3.0)*k,at+Vector2(-4.5,3.0)*k])
				v.draw_colored_polygon(t,Kit.GOLD)
				v.draw_polyline(t+PackedVector2Array([t[0]]),Kit.INK,maxf(1.4*k,1.0),true)
				taken.append(Rect2(at-Vector2(5.0,5.0)*k,Vector2(10.0,9.0)*k))
			"falls":
				v.draw_circle(at,3.4*k,Color(WATER_INK,0.95))
				v.draw_circle(at,1.4*k,Color("ece5d0"))
				taken.append(Rect2(at-Vector2(4.0,4.0)*k,Vector2(8.0,8.0)*k))
	if not old_marks:
		# The plane, drawn over all, keeps the names off it too.
		if not pinned(): taken.append(_mark_rect(to_screen(plane_at()),PLANE_D*0.8,k))
		order.push_front({"name":"Start","kind":"start","at":_start()})
	for p: Dictionary in order:
		var at := _place_mark(p,k)
		var kind := str(p.kind)
		var px := 11.0
		var face := Kit.MED
		var track := 0.14
		var col := Kit.INK
		var s := str(p.name).to_upper()
		if kind == "peak":
			face = Kit.SERIF
			px = 22.0
			track = 0.02
			s = str(p.name)
		elif kind == "falls": col = WATER_INK
		elif kind == "start":
			px = 9.5
			track = 0.2
			col = Kit.DIM
		elif kind == "road":
			face = Kit.NUM
			px = 10.5
			track = 0.06
			s = str(p.name)
			col = Kit.LAND
		var w := Kit.text_w(face,s,px,k,track)
		var h := px*k*1.1
		var gap := 7.0*k if old_marks else ((START_D if kind == "start" else _mark_d(p))*0.5+RIM+3.0)*k
		var tries := [Vector2(gap,-h*0.5),Vector2(-gap-w,-h*0.5),Vector2(-w*0.5,-gap-h),Vector2(-w*0.5,gap)]
		if kind == "road" or (kind == "peak" and old_marks): tries = [Vector2(-w*0.5,-h*0.5),Vector2(-w*0.5,-h*1.6),Vector2(-w*0.5,h*0.6)]
		# The Peak's name under its mark, else over it.
		elif kind == "peak": tries = [Vector2(-w*0.5,gap-1.0*k),Vector2(-w*0.5,-gap-h),Vector2(gap,-h*0.5)]
		for o: Vector2 in tries:
			var cell := Rect2(at+o,Vector2(w,h))
			if _isles and not Rect2(Vector2.ZERO,v.size).grow(-3*k).encloses(cell): continue
			var clear := true
			for t: Rect2 in taken:
				if t.intersects(cell): clear = false
			if not clear: continue
			taken.append(cell)
			_label(v,face,s,Vector2(cell.position.x,cell.get_center().y),px,k,track,col)
			break

## A place's disc, mock px across (0: no mark, a road's name alone).
static func _mark_d(p: Dictionary) -> float:
	if str(p.get("glyph","")) == "": return 0.0
	return PEAK_D if str(p.kind) == "peak" else MARK_D

static func _mark_rect(at: Vector2, d: float, k: float) -> Rect2:
	return Rect2(at-Vector2.ONE*(d*0.5+RIM)*k,Vector2.ONE*(d+RIM*2.0)*k)

## A mark: the glyph `id` on an ink disc `d` mock px across, a cream rim and
## a soft shadow under it so it stands off the land.
func _mark(v: Control, id: String, at: Vector2, d: float, k: float) -> void:
	var r := d*0.5*k
	var w := RIM*k
	v.draw_circle(at+Vector2(0.0,1.4*k),r+w+0.6*k,Color(Kit.NIGHT,0.3),true,-1.0,true)
	v.draw_circle(at,r+w,MARK_RIM,true,-1.0,true)
	if _park and Kit.look() == Kit.ILLUSTRATED and Book.ISLES.has(id):
		Book.sketch(v,Book.ISLES[id],at,d*k)
		return
	v.draw_circle(at,r,Kit.INK,true,-1.0,true)
	Book.glyph(v,id,"icon",at,d*GLYPH_IN*k)

static func _rank(p: Dictionary) -> int:
	return ["peak","ruin","temple","falls","road"].find(str(p.kind))

## Words with a paper halo, so a contour never runs through them.
func _label(v: Control, which: int, s: String, at: Vector2, px: float, k: float, track: float, col: Color) -> void:
	var ipx := maxi(roundi(px*k),4)
	var f := Kit.face(which,ipx,track)
	var base_y := roundf(at.y+(f.get_ascent(ipx)-f.get_descent(ipx))*0.5)
	v.draw_string_outline(f,Vector2(roundf(at.x),base_y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,maxi(roundi(4.0*k),2),Color("efe8d4",0.85))
	v.draw_string(f,Vector2(roundf(at.x),base_y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,col)

func _draw_start(v: Control, at: Vector2, k: float) -> void:
	if not old_marks:
		# Its name goes with the places' (`_draw_places`), clear of the marks.
		_mark(v,"start",at,START_D,k)
		return
	v.draw_arc(at,5.0*k,0.0,TAU,20,Color(Kit.INK,0.85),maxf(1.3*k,1.0),true)
	v.draw_circle(at,1.6*k,Color(Kit.INK,0.85))
	_label(v,Kit.MED,"START",at+Vector2(8.0*k,0.0),9.5,k,0.2,Kit.DIM)

## The plane: a red arrow its heading's way; outside the frame, pinned to its
## edge and pointing to it, with how far.
func _draw_plane(v: Control, k: float) -> void:
	var p := plane_at()
	var at := to_screen(p)
	var inner := _inner()
	var h := _heading()
	var way := Vector2(-sin(h),-cos(h))
	if not pinned():
		_arrow(v,at,way,k,1.0)
		return
	# Pinned: where the line from the middle to the plane leaves the inner frame.
	var mid := v.size*0.5
	var d := at-mid
	var t := minf(absf((inner.size.x*0.5)/maxf(absf(d.x),0.001)),absf((inner.size.y*0.5)/maxf(absf(d.y),0.001)))
	var pin := mid+d*t
	var dir := d.normalized()
	_arrow(v,pin,dir,k,0.85)
	var km := (p-(centre+(pin-mid)/zoom)).length()/1000.0
	var s := ("%.1f km" % km) if km < 10.0 else ("%d km" % roundi(km))
	if km < 0.5: return
	var w := Kit.text_w(Kit.NUM,s,11.0,k)
	# Behind the arrow, clear of it however it points.
	var o := -dir*(22.0*k+w*0.5*absf(dir.x)+6.0*k*absf(dir.y))
	_label(v,Kit.NUM,s,pin+o-Vector2(w*0.5,0.0),11.0,k,0.0,Kit.INK)

func _arrow(v: Control, at: Vector2, way: Vector2, k: float, sc: float) -> void:
	if not old_marks:
		_plane_mark(v,at,way,k,sc)
		return
	var side := Vector2(-way.y,way.x)
	var l := 13.0*k*sc
	var tip := at+way*l
	var tail := at-way*l*0.55
	var pts := PackedVector2Array([tip,at-way*l*0.75+side*l*0.62,tail,at-way*l*0.75-side*l*0.62])
	var rim := PackedVector2Array()
	for q in pts: rim.append(q+(q-at).normalized()*2.2*k)
	v.draw_colored_polygon(rim,Color("efe8d4"))
	v.draw_colored_polygon(pts,Color(Kit.TICK,1.0))
	v.draw_polyline(pts+PackedVector2Array([pts[0]]),Color(Kit.INK,0.9),maxf(1.0*k,1.0),true)

## Turn the biplane, or the original dart, nose-first toward `way`.
func _plane_mark(v: Control, at: Vector2, way: Vector2, k: float, sc: float) -> void:
	if Kit.look() == Kit.ILLUSTRATED:
		v.draw_set_transform(at,atan2(way.x,-way.y))
		Book.sketch(v,Book.PLANE,Vector2.ZERO,PLANE_D*k*sc)
		v.draw_set_transform(Vector2.ZERO)
		return
	var px := maxf(roundf(PLANE_D*k*sc),6.0)
	var body := Glyphs.texture("dart","icon",px)
	var cut := Glyphs.texture("dart","shadow",px)
	if body == null or cut == null: return
	var sz := Vector2(body.get_size())
	var r := Rect2(-sz*0.5,sz)
	v.draw_set_transform(at,atan2(way.x,-way.y))
	for i in 12:
		var o := Vector2.from_angle(TAU*i/12.0)
		v.draw_texture_rect(cut,Rect2(r.position+o*3.2*k+Vector2(0.0,1.4*k).rotated(-atan2(way.x,-way.y)),r.size),false,Color(Kit.NIGHT,0.1))
	for i in 12:
		var o := Vector2.from_angle(TAU*i/12.0)
		v.draw_texture_rect(cut,Rect2(r.position+o*3.0*k,r.size),false,MARK_RIM)
	for i in 8:
		var o := Vector2.from_angle(TAU*i/8.0)
		v.draw_texture_rect(cut,Rect2(r.position+o*1.4*k,r.size),false,Kit.INK)
	v.draw_texture_rect(body,r,false)
	v.draw_set_transform(Vector2.ZERO)

## The north mark and the scale bar.
func _draw_furniture(v: Control, k: float) -> void:
	if Kit.look() == Kit.ILLUSTRATED:
		var at := Vector2(v.size.x-41*k,50*k)
		Book.sketch(v,Book.ROSE,at,58*k)
		_label(v,Kit.SERIF,"N",at-Vector2(Kit.text_w(Kit.SERIF,"N",15,k)*0.5,34*k),15,k,0,Kit.INK)
	else:
		_draw_north(v,k)
	_draw_scale(v,k)

func _draw_north(v: Control, k: float) -> void:
	# North: an arrow and N, top right.
	var n := Vector2(v.size.x-26.0*k,30.0*k)
	v.draw_circle(n+Vector2(0,4.0)*k,17.0*k,Color("efe8d4",0.8))
	v.draw_colored_polygon(PackedVector2Array([n+Vector2(0,-14)*k,n+Vector2(5,4)*k,n+Vector2(0,0)*k]),Color(Kit.INK,0.85))
	v.draw_colored_polygon(PackedVector2Array([n+Vector2(0,-14)*k,n+Vector2(0,0)*k,n+Vector2(-5,4)*k]),Color(Kit.INK,0.3))
	_label(v,Kit.SERIF,"N",n+Vector2(-Kit.text_w(Kit.SERIF,"N",13.0,k)*0.5,14.0*k),13.0,k,0.0,Kit.INK)

func _draw_scale(v: Control, k: float) -> void:
	# The scale: the round length nearest a fifth of the frame.
	var want := v.size.x*0.16/zoom
	var span := 100.0
	for m: float in [100.0,200.0,250.0,500.0,1000.0,2000.0,2500.0,5000.0]:
		if m <= want: span = m
	var w := span*zoom
	var o := Vector2(18.0*k,v.size.y-18.0*k)
	var bar := Rect2(o-Vector2(0,4.0*k),Vector2(w,4.0*k))
	v.draw_rect(bar.grow(2.0*k),Color("efe8d4",0.85))
	v.draw_rect(bar,Color(Kit.INK,0.85),false,1.0)
	v.draw_rect(Rect2(bar.position,Vector2(w*0.5,bar.size.y)),Color(Kit.INK,0.85))
	var s := ("%d m" % int(span)) if span < 1000.0 else ("%s km" % str(span/1000.0).trim_suffix(".0"))
	_label(v,Kit.NUM,s,o+Vector2(w+8.0*k,-2.0*k),11.0,k,0.0,Kit.INK)
