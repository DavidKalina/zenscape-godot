extends Node3D
## One fishing pass. Lock the trajectory to the water once the dive starts.
const Fish = preload("res://scripts/endless/wake_fish.gd")
const SEA := preload("res://scripts/endless/land_field.gd").SEA_Y
const DIVE := 2.55
var bird := MeshInstance3D.new()
var prey := MeshInstance3D.new()
var wings := ShaderMaterial.new()
var skin := ShaderMaterial.new()
var spine := PackedVector3Array()
var strike := Vector3.ZERO
var course := Vector3.ZERO
var clock := 0.0
var wait := 0.35
var side := 1.0

func _ready() -> void:
	visible = false
	bird.mesh = preload("res://scripts/endless/osprey_model.gd").new().mesh()
	wings.shader = preload("res://shaders/osprey.gdshader")
	bird.material_override = wings
	bird.extra_cull_margin = 2
	bird.scale = Vector3.ONE*2.55
	add_child(bird)
	var model := preload(Fish.MODEL).instantiate()
	prey.mesh = model.find_children("*","MeshInstance3D",true,false)[0].mesh
	model.free()
	skin.shader = preload("res://shaders/wake_fish.gdshader")
	skin.set_shader_parameter("skin",preload(Fish.SKIN))
	spine.resize(9)
	prey.material_override = skin
	prey.position = Vector3(0,-0.477,-0.034)
	prey.scale = Vector3.ONE*0.78
	prey.rotation.y = PI
	add_child(prey)

func step(dt: float, game: Node) -> void:
	if not visible:
		wait -= dt
		if wait > 0: return
		wait = 0.4
		if not game.birds.enabled or game.fish == null or game.fish.wake == null: return
		var vel: Vector3 = game.plane.velocity
		if absf(vel.y)>7: return
		vel.y = 0
		if vel.length()<18: return
		var right := vel.normalized().cross(Vector3.UP)*side
		var at: Vector3 = game.plane.position+vel*(DIVE+1.12)-right*9
		var field: RefCounted = game.field
		var level: float = field.river_y(at.x,at.z)
		if not is_finite(level):
			if not game.fish.wake._lake(at.x,at.z): return
			level = SEA
		if at.y-level<2 or at.y-level>26: return
		at.y = level
		course = vel.normalized()*15+right*6
		for t: float in [-2.5,-1.4,-0.45,0,0.45,1.4,2.5]:
			var q := at+course*t
			if field.height(q.x,q.z)>level-0.5+maxf(0,absf(t)-0.5)*4: return
		strike = at
		clock = -DIVE
		visible = true
		prey.visible = false
	clock += dt
	if clock >= 0 and not prey.visible:
		prey.visible = true
		game.fish.wake._splash(strike,course*0.4+Vector3.UP*8,2.5,false)
		game.fish.wake._plop_later(strike,1.7,true)
	_pose(clock)
	bird.transparency = 1.0-smoothstep(-DIVE,-DIVE+0.42,clock)+smoothstep(7,9,clock)
	prey.transparency = smoothstep(7,9,clock)
	if clock > 9:
		visible = false
		side *= -1
		wait = 55

func _pose(t: float) -> void:
	var dive := smoothstep(-2.25,-0.06,t)
	var flare := smoothstep(-0.61,-0.09,t)
	var power := smoothstep(-0.22,0.08,t)
	var phase := PI*0.5+TAU*2.35*t
	var lift := maxf(t,0)
	var h := 0.37+16*(1-dive)+4.2*(lift-0.16*(1-exp(-lift/0.16)))
	h += 0.075*power*(1-cos(phase-PI*0.5))
	position = strike+course*t+Vector3.UP*h
	var pitch := -0.59*sin(PI*dive)+0.19*power
	basis = Basis.looking_at(course,Vector3.UP)*Basis(Vector3.RIGHT,pitch)
	var fold := smoothstep(-2.3,-1.4,t)*(1-flare)
	wings.set_shader_parameter("pose",Vector4(phase,power,1-0.62*fold,flare*(1-0.8*power)))
	wings.set_shader_parameter("reach",smoothstep(-0.82,-0.16,t))
	if prey.visible:
		for i in 9:
			var z := 0.42-i/8.0
			var bend := sin(t*22+4*z)*exp(-t)*0.48
			spine[i] = Vector3(z*z*bend,z,2*z*bend)
		skin.set_shader_parameter("spine",spine)
