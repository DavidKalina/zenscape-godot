extends Node3D
## Golden Drift, the hanging meadow east of the south pass. The first
## drifts invite a descent, then the ground falls away towards the fork.
const HEIGHT := 5.0
const LENGTH := 65.0
const CENTER := Vector2(650,2050)
const GRADE := 0.055
const LEVEL := 330.0
const FIELDS := [
	{"kind":"buttercup","heart":1.14,"feather":20.0,"keep":0.26,"paint":1.45,
		"spine":[Vector3(627,2220,10),Vector3(653,2140,32),Vector3(645,2068,42),
			Vector3(657,1995,34),Vector3(642,1895,15)]},
	{"kind":"daisy","heart":1.04,"feather":14.0,"keep":0.2,
		"spine":[Vector3(692,2162,8),Vector3(687,2092,21),Vector3(699,2035,7)]},
	{"kind":"poppy","heart":0.95,"feather":14.0,"keep":0.2,
		"spine":[Vector3(615,2070,9),Vector3(608,1981,22),Vector3(625,1940,9)]},
]

var spot: Vector3
var _game: Node3D
var _length := 0.0
var _wake: GPUParticles3D

static func apply(land: Dictionary, flora: Dictionary) -> void:
	var rows: PackedFloat32Array = land.high_meadows
	rows.append_array([CENTER.x,CENTER.y,0,-1,218,111,LEVEL,-GRADE,0.16,116])
	land.high_meadows = rows
	flora.flower_fields = flora.flower_fields + FIELDS

func setup(game: Node3D) -> void:
	_game = game
	spot = Vector3(667,game.field.height(667,1980),1980)
	_seed_wake()

func reset() -> void:
	_length = 0.0
	if _wake != null and _wake.emitting: _wake.emitting = false

func step(dt: float, previous: Vector3, p: Vector3, events: Dictionary) -> bool:
	if not previous.is_finite() or absf(p.x-CENTER.x)>32.0 or p.z<1930.0 or p.z>2116.0:
		reset()
		return false
	if not _game.plane.weighted: _game.near.measure(dt,_game)
	var gap: float = _game.near.ground_clear
	if gap<=0.0 or gap>HEIGHT or _game.near.ground_surface != "land" or _game.plane.skimming \
			or not _game.plane.contact.is_empty() or events.has("scrape") or events.has("crash"):
		reset()
		return false
	# Lift the seeds off the ground, leaving the petals where the
	# wing passed. A low pass gives feedback even without a spectator.
	_wake.position = Vector3(p.x,_game.field.height(p.x,p.z)+1.45,p.z)
	_wake.rotation.y = _game.plane.heading
	if not _wake.emitting: _wake.emitting = true
	var was := _length
	_length += Vector2(p.x-previous.x,p.z-previous.z).length()
	return was < LENGTH and _length >= LENGTH

func _seed_wake() -> void:
	_wake = GPUParticles3D.new()
	_wake.emitting = false
	_wake.amount = 760
	_wake.lifetime = 2.1
	_wake.fixed_fps = 0
	_wake.local_coords = false
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.visibility_aabb = AABB(Vector3(-175,-26,-175),Vector3(350,65,350))
	var rise := ParticleProcessMaterial.new()
	rise.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rise.emission_box_extents = Vector3(6,0.3,1.5)
	rise.direction = Vector3.UP
	rise.spread = 36.0
	# A quick lift to clear the grass before the chase camera passes.
	rise.initial_velocity_min = 9.0
	rise.initial_velocity_max = 16.0
	rise.gravity = Vector3(0.9,-3.5,0.6)
	rise.damping_min = 4.0
	rise.damping_max = 7.0
	rise.scale_min = 0.42
	rise.scale_max = 1.2
	var fade := CurveTexture.new()
	fade.curve = Curve.new()
	fade.curve.add_point(Vector2(0,0.55))
	fade.curve.add_point(Vector2(0.1,1))
	fade.curve.add_point(Vector2(0.6,0.9))
	fade.curve.add_point(Vector2(1,0))
	rise.scale_curve = fade
	var tint := GradientTexture1D.new()
	tint.gradient = Gradient.new()
	tint.gradient.set_color(0,Color("ffab16"))
	tint.gradient.set_color(1,Color("fff9d9"))
	rise.color_initial_ramp = tint
	_wake.process_material = rise
	var seed := SphereMesh.new()
	seed.radius = 0.095
	seed.height = 0.29
	seed.radial_segments = 5
	seed.rings = 2
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	seed.material = mat
	_wake.draw_pass_1 = seed
	add_child(_wake)
