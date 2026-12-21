extends RefCounted
## Photos of the world being loaded for the boot overlay (Nahanni's for a
## world without its own). Only the current photo and its successor are
## resident while the world loads.
const WorldProfile = preload("res://scripts/endless/world/world_profile.gd")
const SHOTS := ["nahanni_lake_dawn","nahanni_wide","nahanni_skim","nahanni_lake","nahanni_evening"]
const ISLES := ["cathedral","high_falls","south_weave","hidden_valley","strand","saddle_sound"]
const DISSOLVE := 1.4
const HOLD := 3.6

# Vary the first view without changing the game RNG.
static var _cursor := int(Time.get_unix_time_from_system())

var _photo: Texture2D
var _next: Texture2D
var _requested := false
var _time := 0.0
var _mix := 0.0

static func _next_path() -> String:
	var shots: Array = ISLES if WorldProfile.wanted_id() == "stunt_park" else SHOTS
	_cursor = (_cursor+1) % shots.size()
	return "res://assets/ui/loading/%s.webp" % shots[_cursor]

func _init() -> void:
	_photo = load(_next_path())

# Drain the request even if boot finishes while a texture is loading.
static func _fetch(tree: SceneTree, path: String, receive: Callable) -> void:
	if ResourceLoader.load_threaded_request(path,"Texture2D") != OK:
		receive.call(null)
		return
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	var image := ResourceLoader.load_threaded_get(path) as Texture2D
	if receive.is_valid(): receive.call(image)

func _ready_photo(image: Texture2D) -> void:
	_next = image
	_requested = false
	if image == null: _time = 0.0

## The world builder may hold a single frame for several seconds. Show a
## complete shot on those frames so it never holds a double exposure.
func step(tree: SceneTree, seconds: float, building: bool) -> void:
	_time += seconds
	if _next == null:
		if not _requested and _time >= HOLD-1.5:
			_requested = true
			_fetch(tree,_next_path(),_ready_photo)
		return
	if _time < HOLD: return
	_mix = 1.0 if building else minf(1.0,_mix+minf(seconds,0.15)/DISSOLVE)
	if _mix >= 1.0:
		_photo = _next
		_next = null
		_time = 0.0
		_mix = 0.0

static func _cover(view: Control, photo: Texture2D, alpha: float) -> void:
	if photo == null or alpha <= 0.0: return
	var scale := maxf(view.size.x/photo.get_width(),view.size.y/photo.get_height())
	var extent := photo.get_size()*scale
	view.draw_texture_rect(photo,Rect2((view.size-extent)*0.5,extent),false,Color(Color.WHITE,alpha))

func draw(view: Control, alpha: float) -> void:
	var blend := smoothstep(0.0,1.0,_mix)
	# Fade the two photos as a unit if loading finishes during a dissolve.
	var front := blend*alpha
	var back := alpha*(1.0-blend)/maxf(1.0-front,0.00001)
	_cover(view,_photo,back)
	_cover(view,_next,front)
