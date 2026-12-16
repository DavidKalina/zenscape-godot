extends RefCounted
## Gravel islands on the lower Nahanni. The tree groups follow the long
## axis of each island, thinning to willow scrub on the downstream tips.
const Bank = preload("res://scripts/endless/world/stunt_park/narrows_bank.gd")
const Hero = preload("res://scripts/hero_trees.gd")
const Detail = preload("res://scripts/endless/bank_details.gd")

# XZ endpoints, spread across, number of candidates, mature spruce height.
const GROVES := [
	[5810,6740,5920,6668,11,28,11],
	[5850,6604,5950,6544,15,23,9],
	[5620,6890,5720,6840,12,22,12],
	[5510,6760,5430,6774,14,28,15],
	[5545,6690,5670,6510,32,96,25],
	[5795,6550,5855,6455,13,24,13],
	[5940,6390,6170,6258,24,86,21],
	[6180,6350,6350,6275,17,65,19],
	[6150,6480,6070,6582,19,49,17],
	[5945,6804,6080,6735,34,76,26],
	[5830,6925,5910,6840,23,47,20],
	[5460,6984,5590,6970,14,29,14],
	[5360,6450,5650,6310,54,125,29],
	[5750,6270,6030,6100,68,137,28],
	[6300,6770,6470,6460,56,151,29],
	[6480,6140,6730,6250,51,113,29],
	[5660,7140,5800,7080,32,51,22],
	[6030,7000,6280,6890,44,86,27],
]

static func plant(flowers: Array) -> void:
	for q: Array in [
		["buttercup",5576,6621,5630,6548],["lupine",5571,6644,5648,6535],
		["pink",5873,6890,5975,6848],["buttercup",5860,6850,6000,6794],
		["daisy",6334,6680,6408,6550],["lupine",6350,6670,6400,6590],
	]:
		flowers.append({"kind":q[0],"heart":1.27,"feather":4.0,"keep":0.63,"paint":1.6,
			"spine":[Vector3(q[1],q[2],6),Vector3(q[3],q[4],12)]})

static func build(parent: Node3D, field: RefCounted) -> void:
	var root := Node3D.new()
	root.name = "Braids"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60406258
	var sky: GDScript = load("res://scripts/sky_islets.gd")
	var close: Array = sky.call("_tree_parts",0)
	var spruce := close.duplicate()
	# The channel groves span a kilometre. Keep the existing hero trunks,
	# but use the light crown built for groups at flight distances.
	if Hero.enabled() and Hero.spruce_has_far():
		spruce[1] = Hero.spruce_mid_mesh(0,spruce[1].surface_get_material(0))
	var green: Color = sky.get("_canopy_tint")
	_groves(root,field,rng,spruce,close,green)
	_stones(root,field,rng)
	_mist(root,field,rng)

static func _groves(root: Node3D,field: RefCounted,rng: RandomNumberGenerator,spruce: Array,close: Array,green: Color) -> void:
	var silver := preload("res://scripts/endless/world/stunt_park/narrows_birch.gd").new().grow(1)
	var birch := [Hero.species_mesh("birch-trunk"),Hero.species_mesh("birch-canopies")]
	var willow := [Hero.species_mesh("willow-trunk"),Hero.species_mesh("willow-canopies")]
	for kind in 3:
		for index in GROVES.size():
			var q: Array = GROVES[index]
			# Only the two small stands flanking the strip get the close models.
			var near_bar := index < 2
			var parts: Array = [close,silver,willow][kind] if near_bar else [spruce,birch,willow][kind]
			var top: float = parts[1].get_aabb().end.y
			var poses: Array[Transform3D] = []
			var bark: Array[Color] = []
			var tones: Array[Color] = []
			var a := Vector2(q[0],q[1])
			var b := Vector2(q[2],q[3])
			var side := (b-a).normalized().orthogonal()
			var count := int(q[5]*[1.0,0.18,0.17][kind])
			var phase := rng.randf()*TAU
			for i in count:
				var u := rng.randf()
				var spread := rng.randf_range(-1,1)
				var breadth: float = q[4]*(0.33+0.68*sin(u*PI))
				var p := a.lerp(b,u)+side*breadth*(spread+0.31*sin(phase+u*10.0))
				if absf(p.x-5920)<198 and absf(p.y-6630+0.68*(p.x-5900))<44: continue
				var y: float = field.height(p.x,p.y)
				if y < -38.5 or field.last_river < [24.0,19.0,9.0][kind]: continue
				var h: float = q[6]*(0.45+0.55*sin(u*PI))*rng.randf_range(0.62,1.23)
				var tint := green*rng.randf_range(0.56,1.08)
				if kind == 1:
					h = rng.randf_range(7.4,14.0)
					tint = Color("fca52b").lerp(Color("ffe359"),rng.randf()).srgb_to_linear()*1.32
					if near_bar: tint = Color.WHITE
				elif kind == 2:
					h = rng.randf_range(2.8,5.4)
					tint = Color("c99717").lerp(Color("ffd43d"),rng.randf()).srgb_to_linear()
				var k := h/top
				var w := k*rng.randf_range(1.34,1.91)
				if near_bar and kind==1: w *= 0.76
				var turn := Basis(Vector3.UP,rng.randf()*TAU)
				var place := Vector3(p.x,y-minf(0.5,h*0.06),p.y)
				poses.append(Transform3D(turn.scaled_local(Vector3(w,k,w)),place))
				bark.append(Color("674936").srgb_to_linear() if kind==0 else Color.WHITE)
				tones.append(tint)
			var reach: float = [2020,980,620][kind] if not near_bar else 1150.0
			var key := "%d_%d"%[kind,index]
			Bank._batch(root,"IslandTrunks"+key,parts[0],poses,bark,reach)
			Bank._batch(root,"IslandCrowns"+key,parts[1],poses,tones,reach)

static func _stones(root: Node3D,field: RefCounted,rng: RandomNumberGenerator) -> void:
	var stone: Mesh = Detail.new().meshes[Detail.STONE]
	(stone.surface_get_material(0) as ShaderMaterial).set_shader_parameter("detail_fade",Vector2(180,245))
	# Broken windrows on the upper bar. Keep bigger stones off the wheel line.
	var pale := Color("dfd3bd").srgb_to_linear()
	var slate := Color("676472").srgb_to_linear()
	for section in 6:
		var poses: Array[Transform3D] = []
		var tones: Array[Color] = []
		for side in [-1,1]:
			for i in 23:
				var x := 5775.0+section*51.0+rng.randf()*51.0
				var z := 6630.0-0.68*(x-5900.0)+float(side)*rng.randf_range(20,64)
				field.sample(x,z)
				var outside: float = field.last_river
				if outside < -3 or outside > 39: continue
				for j in 22:
					var a := x+rng.randf_range(-8,8)
					var b := z-(a-x)*0.68+rng.randf_range(-2.6,2.6)
					var y: float = field.height(a,b)
					if field.last_river < -2.8: continue
					var r := rng.randf_range(0.22,0.75)
					if j==0 or field.last_river < 1.2: r *= rng.randf_range(1.3,2.6)
					var rot := Basis(Vector3.UP,rng.randf()*TAU)
					var scale := Vector3(r,r*rng.randf_range(0.5,0.9),r*rng.randf_range(0.61,1.18))
					poses.append(Transform3D(rot.scaled_local(scale),Vector3(a,y,b)))
					tones.append(slate.lerp(pale,rng.randf()).lightened(0.16))
		Bank._batch(root,"Gravel%d"%section,stone,poses,tones,310)

static func _mist(root: Node3D,field: RefCounted,rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 36
	var origin := Vector3(5900,-30,6600)
	var count := 0
	for point: Vector2 in [Vector2(5600,6460),Vector2(6010,6270),Vector2(6260,6200),
			Vector2(6390,6370),Vector2(6160,6640),Vector2(5760,6870)]:
		for i in 6:
			var p := point+Vector2(rng.randf_range(-72,72),rng.randf_range(-35,35))
			var y: float = field.river_y(p.x,p.y)
			if not is_finite(y): continue
			var at := Vector3(p.x,y+rng.randf_range(1.8,6.8),p.y)-origin
			var axes := Basis(Vector3.RIGHT*rng.randf_range(41,106),Vector3.UP*rng.randf_range(4,9),Vector3.BACK)
			mm.set_instance_transform(count,Transform3D(axes,at))
			mm.set_instance_custom_data(count,Color(rng.randf_range(0.075,0.205),rng.randf(),0,0))
			count += 1
	mm.visible_instance_count = count
	var mist := MultiMeshInstance3D.new()
	mist.name = "RiverMist"
	mist.position = origin
	mist.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky_mist_wisp.gdshader")
	mat.set_shader_parameter("soft_depth",6.0)
	mist.material_override = mat
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.custom_aabb = AABB(Vector3(-550,-90,-620),Vector3(1320,200,1200))
	mist.visibility_range_end = 2500.0
	root.add_child(mist)
