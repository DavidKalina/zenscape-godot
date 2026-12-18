extends "res://studies/graybox/skim.gd"
const CENTER := Vector2(1540,965)
const Crew = preload("res://scripts/endless/isle_crews.gd")
const Sea = preload("res://scripts/endless/endless_sea.gd")
const RuinWeave = preload("res://studies/graybox/ruin_weave.gd")

var _sea: Sea
var _swell: Vector3
var _surge: float
var _shelter := 0.0

func setup(game, origin: Vector3) -> void:
	surface = "water"
	game.request(self,"The Sound","water",origin+Vector3(0,15,230),1)
	var at := origin+Vector3(12,0,0)
	var crew := Crew.new()
	add_child(crew)
	crew.setup_raft(game,at,Color("168689"))
	var who = game.person(self,"Sol",at+Vector3.UP*1.2)
	who.avoid = at+Vector3(-2.5,3,2.3)
	if game.look != null: _sea = game.look.water
	if _sea != null:
		_swell = _sea._knob("body_swell")
		_surge = _sea._knob("surge_size")

func step(game, dt: float, move: Dictionary) -> void:
	# Ease into sheltered water before the camera opens. Restore the
	# ordinary sea as the pilot flies out to the other sites.
	var p: Vector3 = game.plane.position
	var here := Vector2(p.x,p.z)
	var shelter := 1.0-smoothstep(300,475,here.distance_to(CENTER))
	# Leave some chop at the ruins, but keep crests below the window sills.
	for center in [RuinWeave.CENTER,RuinWeave.OFFSET_CENTER]:
		shelter = maxf(shelter,0.65*(1.0-smoothstep(300,475,here.distance_to(center))))
	if _sea != null and shelter != _shelter:
		_shelter = shelter
		_sea.material.set_shader_parameter("body_swell",_swell.lerp(_swell*Vector3(0.18,0.25,1),shelter))
		var size := _surge*(1.0-shelter)
		_sea.material.set_shader_parameter("surge_size",size)
		# Spray copies the sea settings at setup. Keep it on the crests.
		if game.spray != null and game.spray._mat != null:
			game.spray._mat.set_shader_parameter("surge_size",size)
		_sea._knobs.clear()
	super.step(game,dt,move)
