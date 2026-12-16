extends RefCounted
## The Far Side. Leave the long axis free for the landing run.
const Bank = preload("res://scripts/endless/world/stunt_park/narrows_bank.gd")
const Detail = preload("res://scripts/endless/bank_details.gd")
const CAIRN := Vector2(8563,-305)

static func plant(fields: Array) -> void:
	# Windrows fold across the lip, with islands of short turf in between.
	for band in [
		["buttercup",Vector3(8494,-310,7),Vector3(8536,-286,5),Vector3(8561,-279,2),Vector3(8590,-266,5)],
		["lupine",Vector3(8512,-263,7),Vector3(8543,-274,2),Vector3(8558,-271,2),Vector3(8571,-257,3)],
		["pink",Vector3(8505,-273,6),Vector3(8538,-285,3),Vector3(8569,-286,1.5)],
		["pink",Vector3(8561,-291,1.2),Vector3(8568,-296,2)],
		["lupine",Vector3(8541,-291,2),Vector3(8552,-289,1.4),Vector3(8559,-292,1.6)],
		["daisy",Vector3(8561,-307,3),Vector3(8576,-291,2),Vector3(8610,-277,7)],
		["buttercup",Vector3(8512,-325,7),Vector3(8545,-310,4),Vector3(8555,-308,2)],
		["lupine",Vector3(8575,-308,3),Vector3(8587,-290,3),Vector3(8612,-302,6)],
		["pink",Vector3(8554,-258,3),Vector3(8576,-240,5),Vector3(8603,-245,7)],
		["buttercup",Vector3(8583,-229,7),Vector3(8585,-166,11),Vector3(8640,-106,15)],
		["lupine",Vector3(8529,-240,4),Vector3(8507,-205,10),Vector3(8518,-123,6)],
		["pink",Vector3(8506,-154,5),Vector3(8526,-84,9),Vector3(8499,-28,12)],
		["daisy",Vector3(8577,-168,8),Vector3(8590,-58,9),Vector3(8574,19,6)],
	]:
		fields.append({"kind":band[0],"heart":1.32,"keep":0.75,"paint":0.75,"feather":3.0,"spine":band.slice(1)})

static func build(parent: Node3D,field: RefCounted,clouds: Object) -> void:
	var root := Node3D.new()
	root.name = "FarSide"
	parent.add_child(root)
	_cairn(root,field)
	# Hold a low bank of the same volumetric cloud used by the sky.
	if clouds != null:
		clouds.set_collar(Vector2(8550,-820),422.0,163.0,397.0,0.0)

static func _cairn(root: Node3D,field: RefCounted) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 78115
	var mesh: Mesh = Detail.new().meshes[Detail.STONE]
	mesh.surface_get_material(0).set_shader_parameter("detail_fade",Vector2(530,745))
	var poses: Array[Transform3D] = []
	var colors: Array[Color] = []
	var foot := Vector3(CAIRN.x,field.height(CAIRN.x,CAIRN.y),CAIRN.y)
	# Centre above the foot, radius, height, yaw and mineral colour.
	for row in [
		[0.05,0.16,1.47,0.96,0.33,"777885"],
		[-0.15,0.85,1.02,0.52,-0.48,"515366"],
		[0.06,1.34,0.81,0.52,0.16,"9694a0"],
		[-0.04,1.79,0.53,0.39,-0.22,"55525b"],
		[0.05,2.16,0.31,0.39,1.2,"b9b9b6"],
	]:
		var basis := Basis(Vector3.UP,row[4]).scaled_local(Vector3(row[2],row[3],row[2])*0.8)
		poses.append(Transform3D(basis,foot+Vector3(row[0],row[1],0)*0.8))
		colors.append(Color(row[5]).srgb_to_linear())
	for cluster in [Vector2(8581,-299),Vector2(8587,-283),Vector2(8524,-289),Vector2(8510,-225),Vector2(8601,-140),Vector2(8490,-96)]:
		for j in 21:
			var p: Vector2 = cluster+Vector2(rng.randfn()*3.0,rng.randfn()*2.3)
			if absf(p.x-8550)<13 or p.distance_squared_to(CAIRN)<1.4: continue
			var r := rng.randf_range(0.26,1.22)
			var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(r,r*rng.randf_range(0.5,1.14),r))
			poses.append(Transform3D(basis,Vector3(p.x,field.height(p.x,p.y),p.y)))
			colors.append(Color("60585a").lerp(Color("a59176"),rng.randf()).srgb_to_linear())
	Bank._batch(root,"Cairn",mesh,poses,colors,825)
