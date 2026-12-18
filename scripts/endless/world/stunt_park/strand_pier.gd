extends Node3D
## The Strand's regatta jetty. Local zero is sea level beneath the pennants.
const Person = preload("res://scripts/endless/park_person.gd")
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const Sails = preload("res://scripts/endless/ship_sails.gd")
const Hull = preload("res://assets/models/pirate_ship/ship_solids.gd")
const AT := Vector3(3634,-40,4300)
const HALF := 21.0
const PENNANTS := 18
const DECK := 2.4
const SHIP := Vector3(69,0,0)
const SCALE := 0.42
const OAK := Color("805138")
const CREAM := Color("fff1cd")
const COLORS := [Color("e53522"), Color("ffb31a"), Color("129da4"), CREAM]

var keeper := Person.new()
var _guests: Array[Visitor] = []
var _mesh := SurfaceTool.new()

func build(mat: Material) -> Array:
	position = AT
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boxes := [[-52,1.55,-2.8,60,DECK,2.8],[52,1.55,-13,60,DECK,13]]
	for i in range(-52,60):
		_beam(Vector3(i+0.5,2.23,0),Vector3(0.98,0.34,26 if i>=52 else 5.6),OAK.lightened(0.12+0.035*posmod(i*7,5)))
	for side in [-1.0,1.0]:
		_beam(Vector3(4,1.77,side*2.15),Vector3(112,0.58,0.5),OAK)
		for x in range(-51,60,6):
			_pile(boxes,x,side*2.52)
		for x in [53,59]:
			_pile(boxes,x,side*12.5)
		# Racing marks in alternating bands. Soft pennants move aside for the wings.
		var x: float = side*HALF
		for j in 10:
			_beam(Vector3(x,DECK+1.5+3*j,0),Vector3(0.54,3,0.54),CREAM if j%2 else COLORS[0])
		boxes.append([x-0.27,DECK,-0.27,x+0.27,DECK+30,0.27])
		_flag(Vector3(x,DECK+30,0),Vector3(x,DECK+27.6,0),Vector3(x+side*5,30,-2),COLORS[0])
	for i in PENNANTS:
		var a := _line(i)
		var b := _line(i+1)
		_beam((a+b)*0.5,Vector3(a.distance_to(b)+0.02,0.1,0.1),OAK,atan2(b.y-a.y,b.x-a.x))
		_flag(a.lerp(b,0.07),a.lerp(b,0.93),(a+b)*0.5+Vector3(0,-2.3,-0.6),COLORS[i%4])
		var low := minf(a.y,b.y)
		boxes.append([a.x,low-0.06,-0.05,b.x,maxf(a.y,b.y)+0.06,0.05])
	var boards := MeshInstance3D.new()
	boards.mesh = _mesh.commit()
	boards.material_override = mat
	add_child(boards)
	_mesh = null
	# The photographer stands on the outer arm, facing along the jetty.
	add_child(keeper)
	keeper.visitor.shell_color = COLORS[1]
	keeper.top_level = true
	keeper.setup_person("the beachcomber",AT+Vector3(54,DECK,-10),[])
	for x in [-37,-34,-29,27,29,32,47]:
		_guest(Vector3(x,DECK,1.8))
	_guest(Vector3(56,DECK,11.8))
	_guest(Vector3(57,DECK,11.2))
	_moor(boxes)
	return boxes

func _line(i: int) -> Vector3:
	var t := float(i)/PENNANTS
	return Vector3(lerpf(-HALF,HALF,t),29.0-3.5*sin(PI*t),0)

# Intersect the gap between the deck and the same sagging line we draw.
func passed(was: Vector3, now: Vector3) -> bool:
	var a := to_local(was)
	var b := to_local(now)
	if (a.z < 0.0) == (b.z < 0.0): return false
	var q := a.lerp(b,a.z/(a.z-b.z))
	if absf(q.x) >= HALF or q.y <= DECK: return false
	var segment := inverse_lerp(-HALF,HALF,q.x)*PENNANTS
	var i := floori(segment)
	return q.y < lerpf(_line(i).y,_line(i+1).y,segment-i)

func _pile(boxes: Array,x: float,z: float) -> void:
	_beam(Vector3(x,-1.8,z),Vector3(0.61,10.8,0.61),OAK.darkened(0.24))
	_beam(Vector3(x,3.52,z),Vector3(0.68,0.28,0.68),CREAM)
	boxes.append([x-0.31,-7.2,z-0.31,x+0.31,3.66,z+0.31])

func _beam(at: Vector3,size: Vector3,c: Color,angle := 0.0) -> void:
	var basis := Basis(Vector3.BACK,angle).scaled_local(size)
	for face in 3:
		var u := basis[(face+1)%3]*0.5
		var v := basis[(face+2)%3]*0.5
		for signum in [-1.0,1.0]:
			var p := at+basis[face]*(0.5*float(signum))
			var w: Vector3 = u*signum
			_mesh.set_normal(basis[face].normalized()*signum)
			_mesh.set_color(c.srgb_to_linear())
			for q in [p-w-v,p-w+v,p+w+v,p-w-v,p+w+v,p+w-v]:
				_mesh.add_vertex(q)

func _flag(a: Vector3,b: Vector3,c: Vector3,paint: Color) -> void:
	_mesh.set_color(paint.srgb_to_linear())
	for p in [[a,b,c],[c,b,a]]:
		_mesh.set_normal((p[2]-p[0]).cross(p[1]-p[0]).normalized())
		for q in p: _mesh.add_vertex(q)

# A moored audience boat, independent of the moving ship encounters on other maps.
func _moor(boxes: Array) -> void:
	var model := (load("res://assets/models/pirate_ship.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	model.position = SHIP
	model.scale = Vector3.ONE*SCALE
	Sails.new(model).step(0.1,SHIP,Vector2.UP,false)
	# Russet festival sails. The sail atlas is dark indigo by default.
	for sail in model.find_children("Sail_*","MeshInstance3D",true,false):
		sail.set_instance_shader_parameter("sail_dye",Vector3(7.9,1.75,0.44))
	# Bring out the timber on the shaded side facing the beach.
	var timber := preload("res://assets/models/pirate_ship/hull.tres")
	var washed := timber.duplicate() as ShaderMaterial
	washed.set_shader_parameter("fill",38.0)
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for i in part.get_surface_override_material_count():
			if part.get_active_material(i) == timber:
				part.set_surface_override_material(i,washed)
	for box in Hull.BOXES:
		boxes.append([SHIP.x+box[0]*SCALE,box[1]*SCALE,box[2]*SCALE,SHIP.x+box[3]*SCALE,box[4]*SCALE,box[5]*SCALE])
	for z in [-21,-16,11,16]:
		_guest(SHIP+Vector3(-10,15,z)*SCALE)

func _guest(at: Vector3) -> void:
	var v := Visitor.new()
	var i := _guests.size()
	v.shell_color = COLORS[i%4]
	v.trim_color = v.shell_color.darkened(0.4)
	v.time = i*0.57
	v.position = at
	v.scale = Vector3.ONE*(0.009+0.0006*(i%3))
	add_child(v)
	v.build()
	_guests.append(v)

func step(game: Node,dt: float) -> void:
	var p: Vector3 = game.plane.position
	keeper.visible = keeper.home.distance_to(p)<480.0
	if keeper.visible or keeper.busy():
		keeper.greeting = game.hand_landing.flying() and keeper.home.distance_to(p) < Person.GREET_RANGE
		keeper.pose(dt,game.camera.global_position,p,game.plane.rolling)
	for v in _guests: v.watch(p-AT,dt,keeper.excitement)
