extends RefCounted
## The best moment and number of distinct beats witnessed during one
## approach. Use the same difficulty and repeat discount as the flight.
var count := 0
var best := 0.0
var title := ""
var _since := INF
var _first := ""
var _second := ""

func reset() -> void:
	count = 0
	best = 0.0
	title = ""
	_since = INF
	_first = ""
	_second = ""

func watch(dt: float, move: Dictionary, home: Vector3) -> void:
	_since += dt
	if move.is_empty() or move.kind == "pass" or not move.has("at"): return
	if home.distance_squared_to(move.at) > 155.0*155.0: return
	# A graze and the exit from the same opening can arrive together.
	var name := _name(move)
	if _since >= 0.45:
		count += 1
		if count == 1: _first = name
		if count == 2: _second = name
		_since = 0.0
	var merit := float(move.get("diff",0.3))*float(move.get("farm",1.0))
	if merit <= best: return
	best = merit
	title = name

func _name(move: Dictionary) -> String:
	match move.kind:
		"graze": return "Razor close" if move.band == "razor" else "Near miss"
		"thread": return "Arch pass" if move.get("under",false) else "Thread"
		"inverted": return "Inverted pass"
		_: return str(move.kind).capitalize()

func caption() -> String:
	if count < 2: return title
	if count == 2 and _first != _second:
		return "%s + %s" % [_short(_first),_short(_second)]
	return "%s · %d moves" % [title,count]

func _short(name: String) -> String:
	match name:
		"Barrel Roll": return "Roll"
		"Arch pass": return "Arch"
		"Inverted pass": return "Inverted"
		_: return name
