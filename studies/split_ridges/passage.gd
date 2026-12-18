extends Node3D
## A sailing ship on an oval route. Keep the physics body in metres and
## turn it with the keel. Only the model pitches in the swell.
const Hull = preload("res://assets/models/pirate_ship/ship_solids.gd")
const Sails = preload("res://scripts/endless/ship_sails.gd")
const Field = preload("res://scripts/endless/land_field.gd")
var centre: Vector2
var radii: Vector2
var phase: float
var scale_m: float
var model: Node3D
var sails: Sails
var solid: Dictionary
var foam := 0.0

func setup(game, at: Vector2, axes: Vector2, angle: float, size: float) -> void:
	centre = at
	radii = axes
	phase = angle
	scale_m = size
	model = preload("res://assets/models/pirate_ship.glb").instantiate()
	add_child(model)
	model.scale = Vector3.ONE*size
	sails = Sails.new(model)
	for sail in model.find_children("Sail_*","MeshInstance3D",true,false):
		sail.set_instance_shader_parameter("sail_dye",Vector3(7.9,1.75,0.44))
	var boxes := []
	for b in Hull.BOXES:
		boxes.append([b[0]*size,b[1]*size,b[2]*size,b[3]*size,b[4]*size,b[5]*size])
	solid = game.coast._add_solid(transform,boxes,self)
	step(game,0.0)

func step(game,dt: float) -> void:
	const SPEED := 7.5
	phase = fmod(phase+dt*SPEED/(Vector2(sin(phase),cos(phase))*radii).length(),TAU)
	var point := centre+radii*Vector2(-cos(phase),sin(phase))
	var way := (radii*Vector2(sin(phase),cos(phase))).normalized()
	position = Vector3(point.x,Field.SEA_Y,point.y)
	rotation.y = atan2(-way.x,-way.y)
	if game.look != null and game.look.water != null:
		var sea = game.look.water
		var nose := point+way*42.0*scale_m
		var tail := point-way*42.0*scale_m
		var front: float = sea.height_at(nose.x,nose.y)
		var rear: float = sea.height_at(tail.x,tail.y)
		position.y += (front+rear)*0.5
		model.rotation.x = atan2(front-rear,84.0*scale_m)
	game.coast._place_solid(solid,transform)
	sails.step(dt,position,way,false)
	foam += dt*SPEED
	if foam >= 3.0 and game.water != null:
		foam = 0.0
		if position.distance_squared_to(game.camera.position)<1200.0*1200.0:
			game.water.mark(position+basis.z*48.0*scale_m,false,1.0,4.0,10.0,8.0)
