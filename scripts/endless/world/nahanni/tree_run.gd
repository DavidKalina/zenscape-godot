extends Node3D
## Runs through the spruce groups (spruce_groups.gd): Spruce Avenue, east
## between two rows, and Spruce Slalom, north and downhill round four stands in turn.
## Fly the gates in order, under LOW m, each within GAP s of the last. A gate
## missed or flown over just runs the clock out; the first starts it again.
const LOW := 17.0
const GAP := 9.0
## Each gate: its middle (x, z) and half its width. The way through is from
## each gate's middle to the next; `aims` gives it where that isn't so.
const AVENUE := {"spot":Vector2(396,-240),
	"gates":[[Vector2(190,-211),25.0],[Vector2(268,-230),25.0],[Vector2(347,-247),25.0]],
	"aim":Vector2(0.975,-0.222)}
const WEAVE := {"spot":Vector2(-1388,-2234),
	"gates":[[Vector2(-1282,-1906),29.0],[Vector2(-1363,-1985),29.0],
		[Vector2(-1336,-2094),29.0],[Vector2(-1416,-2173),29.0]],
	"aim":Vector2(-0.2723,-0.9622)}

var spot: Vector3
var _run: Dictionary
var _game: Node3D
var _next := 0
var _left := 0.0

func _init(run: Dictionary) -> void:
	_run = run

func setup(game: Node3D) -> void:
	_game = game
	spot = Vector3(_run.spot.x,game.field.height(_run.spot.x,_run.spot.y),_run.spot.y)

func reset() -> void:
	_next = 0
	_left = 0.0

func step(dt: float, previous: Vector3, p: Vector3, _events: Dictionary) -> bool:
	if not previous.is_finite() or previous.distance_squared_to(p) > 900.0:
		reset()
		return false
	if _next > 0:
		_left -= dt
		if _left <= 0.0: reset()
	if _through(0,previous,p):
		_next = 1
		_left = GAP
	elif _next > 0 and _through(_next,previous,p):
		_next += 1
		_left = GAP
		if _next == _run.gates.size():
			reset()
			return true
	return false

func _through(i: int, previous: Vector3, p: Vector3) -> bool:
	var mid: Vector2 = _run.gates[i][0]
	var aim: Vector2 = _run.aim
	var a := aim.dot(Vector2(previous.x,previous.z)-mid)
	var b := aim.dot(Vector2(p.x,p.z)-mid)
	if a >= 0.0 or b < 0.0: return false
	var at := previous.lerp(p,-a/(b-a))
	if absf(aim.orthogonal().dot(Vector2(at.x,at.z)-mid)) > _run.gates[i][1]: return false
	return at.y-_game.field.height(at.x,at.z) < LOW
