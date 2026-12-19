extends Node3D
## The Crooked Mile. Three arches lean across one another on the shelf
## east of the river. A direct line fits, and the high shoulders alternate.
const HANDLE := "nahanni/crooked_mile"
const START := Vector3(-2180,333,2115)
const COURSE := Basis(Vector3.UP,PI/3.0)
# Metres along, sideways stagger, cant, scale and baked gothic arch.
const GATES := [
	[92.0,-4.0,24.0,3.75,"gothic_arch_a"],
	[181.0,4.0,-26.0,3.25,"gothic_arch_c"],
	[270.0,-2.0,21.0,2.85,"gothic_arch_b"],
]
var spot: Vector3
var _next := 0
var _remaining := 0.0

static func _frame(gate: Array) -> Transform3D:
	var turn := COURSE*Basis(Vector3.BACK,deg_to_rad(gate[2]))
	var centre := START+COURSE*Vector3(gate[1],0,gate[0])
	# Sink the high foot of each tilted arch into the soil. The opening
	# spans seven kit metres across, and stays full width up to 6.3.
	var foot: Vector3 = centre-turn*Vector3(0.16,5.95,0)*(1.6*gate[3])
	return Transform3D(turn,foot)

static func sites() -> Array:
	var items := []
	for gate: Array in GATES:
		var p := _frame(gate).origin
		items.append([gate[4],p.x,p.y,p.z,60,gate[2],gate[3]])
	return [[HANDLE,"gorge_ruin","",-2023,2206,0,
		{"world_seed":1,"off":["--ruins=0","--side-meadow=0"],"y":0.0,
		"compact":true,"reach":1550.0,"clear_line":[58.0,[[-2170,2121],[-1877,2290]]],
		"items":items}]]

func setup(game: Node3D) -> void:
	spot = START+COURSE*Vector3(19,0,289)
	spot.y = game.field.height(spot.x,spot.z)
	if game.grass != null:
		var p := Vector2(spot.x,spot.z)
		game.grass.clear_walk(p-Vector2.ONE,p+Vector2.ONE,2.5)

func reset() -> void:
	_next = 0
	_remaining = 0.0

func step(dt: float, previous: Vector3, p: Vector3, _events: Dictionary) -> bool:
	if not previous.is_finite() or previous.distance_squared_to(p)>900.0:
		reset()
		return false
	_remaining -= dt
	if _remaining <= 0.0: _next = 0
	var a := COURSE.z.dot(previous-START)
	var b := COURSE.z.dot(p-START)
	if b <= a: return false
	for i in GATES.size():
		var gate: Array = GATES[i]
		var along: float = gate[0]
		if a >= along or b < along: continue
		var crossing := previous.lerp(p,(along-a)/(b-a))
		var local: Vector3 = (_frame(gate).affine_inverse()*crossing)/(1.6*gate[3])
		var half_width := 3.5-maxf(0.0,local.y-6.3)*0.70
		if (i != 0 and i != _next) or local.y < 1.0 or absf(local.x-0.16)>half_width:
			reset()
			return false
		if i == GATES.size()-1:
			reset()
			return true
		_next = i+1
		_remaining = 6.0
	return false
