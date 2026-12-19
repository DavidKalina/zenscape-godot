extends Node3D
## Stone Wings. A pair of broken fans on the west edge of East Lake.
## Use the same native heightfield for the rock faces and the flyable slots.
## Rows follow east_rock.gd (metres, with the tilt in the block's own frame).
const BLOCKS := [
	# South fan. The outside blades sweep back and turn up at the tips.
	[2552,-3250,27,61,18,1.36,0.30,-0.20,-0.02,4.8,1,6,125],
	[2520,-3251,18,94,12,1.55,0.20,-0.28,-0.06,4.1,1,5,109],
	[2481,-3262,16,138,14,1.76,0.14,-0.28,-0.16,3.5,1,6,332],
	[2444,-3288,14,163,20,1.81,0.14,-0.20,-0.22,3.2,1,5,18],
	[2412,-3313,12,83,28,1.69,0.22,-0.13,-0.06,2.9,0,6,77],
	[2536,-3224,18,39,22,1.35,0.24,-0.30,0.03,4.7,0,6,16],
	[2518,-3222,12,28,50,1.40,0.18,0.06,-0.14,4.1,1,5,35],
	[2566,-3280,13,28,10,1.59,0.28,-0.20,0.03,3.4,1,6,117],
	[2648,-3252,27,56,-21,1.43,0.28,0.20,0.02,4.6,1,6,318],
	[2682,-3257,18,85,-10,1.60,0.18,0.24,-0.03,4.0,1,5,21],
	[2724,-3273,16,125,-14,1.68,0.16,0.28,-0.21,3.8,1,6,211],
	[2762,-3293,15,157,-18,1.80,0.13,0.32,-0.23,3.5,1,5,22],
	[2664,-3228,16,42,-30,1.32,0.31,0.02,0.10,4.3,1,6,101],
	[2656,-3305,18,31,-22,1.70,0.21,0.12,0.19,3.3,1,6,32],
	[2684,-3237,15,25,-35,1.88,0.28,0.21,0.03,4.0,2,5,233],
	# Lower, tighter echo. A flat shelf on the inshore end for the watcher.
	[2563,-3390,21,37,8,1.26,0.20,-0.14,-0.10,4.3,1,6,45],
	[2542,-3404,18,56,23,1.74,0.17,-0.22,-0.14,3.8,2,5,23],
	[2520,-3426,15,34,30,1.85,0.40,-0.06,-0.28,3.0,1,6,53],
	[2637,-3390,20,40,-17,1.51,0.22,0.16,-0.09,4.1,1,6,84],
	[2658,-3404,16,49,-20,1.85,0.34,0.19,-0.16,3.8,2,5,49],
	[2674,-3416,15,27,-32,1.75,0.21,0.25,-0.13,3.6,1,5,12],
	[2627,-3364,12,17,-27,1.57,0.41,0.01,-0.01,5.0,0,6,63],
]

const SEA := -40.0
var spot: Vector3
var _through := false

func setup(game: Node3D) -> void:
	spot = Vector3(2627,game.field.height(2627,-3364),-3364)

func reset() -> void:
	_through = false

func step(_dt: float, previous: Vector3, p: Vector3, _events: Dictionary) -> bool:
	if not previous.is_finite() or p.z > -3245.0 or absf(p.x-2600.0) > 42.0:
		reset()
		return false
	if previous.z > -3250.0 and p.z <= -3250.0:
		_through = _split(previous,p,-3250.0,20.0,43.0)
	if _through and previous.z > -3390.0 and p.z <= -3390.0:
		reset()
		return _split(previous,p,-3390.0,15.0,18.0)
	return false

func _split(a: Vector3, b: Vector3, z: float, half: float, ceiling: float) -> bool:
	var hit := a.lerp(b,(z-a.z)/(b.z-a.z))
	return absf(hit.x-2600.0) <= half and hit.y > SEA and hit.y <= SEA+ceiling
