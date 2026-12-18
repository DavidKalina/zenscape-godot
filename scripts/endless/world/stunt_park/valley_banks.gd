extends RefCounted
## Small exposed bars of river stone, on alternate banks of the brook.
const Valley = preload("res://scripts/endless/world/stunt_park/hidden_valley.gd")
const Detail = preload("res://scripts/endless/bank_details.gd")
const Bank = preload("res://scripts/endless/world/stunt_park/narrows_bank.gd")

static func place(parent: Node3D,field: RefCounted) -> void:
	var stone: Mesh = Detail.new().meshes[Detail.STONE]
	stone.surface_get_material(0).set_shader_parameter("detail_fade",Vector2(225,340))
	var rng := RandomNumberGenerator.new()
	rng.seed = 71330
	var slate := Color("666672").srgb_to_linear()
	var chalk := Color("c6bca7").srgb_to_linear()
	# X along the valley, bank side and length of each gravel point.
	for bar: Vector3 in [Vector3(3200,1,18),Vector3(3265,-1,36),Vector3(3395,1,28),
			Vector3(3470,-1,44),Vector3(3537,1,19),Vector3(3662,-1,37),
			Vector3(3725,1,29),Vector3(3824,-1,17),Vector3(3897,1,32)]:
		var poses: Array[Transform3D] = []
		var colours: Array[Color] = []
		for i in int(bar.z*3.0):
			var t := rng.randf_range(-1,1)
			var x := bar.x+bar.z*t*0.5
			var water := Valley.brook(x)
			var spread := 1.0-t*t
			var z := water.x+bar.y*(water.y+0.32+spread*rng.randf_range(-1.6,3.1))
			var y: float = field.height(x,z)
			var r := rng.randf_range(0.18,0.65)*spread+0.09
			var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(r,r*0.76,r*rng.randf_range(0.65,1.6)))
			poses.append(Transform3D(basis,Vector3(x,y-r*0.08,z)))
			colours.append(slate.lerp(chalk,rng.randf()))
		Bank._batch(parent,"Bar%d"%int(bar.x),stone,poses,colours,370.0)
