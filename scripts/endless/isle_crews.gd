extends Node3D
## Pennant lines, and a small floating camera platform where the course
## leaves shore. Scoring and flight solids use the same centre and span.
const FlightFlags = preload("res://scripts/endless/flight_flags.gd")
const PeakFlags = preload("res://scripts/endless/peak_flags.gd")
const Timber = preload("res://scripts/footbridge.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Ground = preload("res://scripts/endless/ground_native.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const COLORS := [Color("d54729"),Color("138879"),Color("ec9f23"),Color("3e6992")]
const Camp = preload("res://scripts/endless/lake_camp.gd")
const Beacon = preload("res://scripts/endless/park_signal.gd")
const SEA := -40.0

var lenses := {}
var starters := {}
var camps: Array[Camp] = []
var _flags := PeakFlags.new()
var _rng := RandomNumberGenerator.new()
var _timber := StandardMaterial3D.new()

func _prepare() -> void:
	_rng.seed = 718
	_timber.vertex_color_use_as_albedo = true
	_timber.roughness = 0.96
	add_child(_flags)

func setup_raft(game: Node, at: Vector3, paint: Color) -> void:
	_prepare()
	_raft(game,at,paint)
	_flags.commit()
	Ground.bump_loose()

func setup(park: Node, routes: Array) -> void:
	_prepare()
	for i in routes.size():
		var item: Dictionary = routes[i]
		if not item.has("moves"): continue
		if item.has("basket") and park.game.sky_line == null: continue
		if item.has("camp"): _camp(park.game,item.camp)
		var who := "the "+str(item.who).to_lower()
		var basket: Person
		var ask: Array[String] = []
		for m: Dictionary in item.moves:
			ask.append(m.get("glyph",m.kind))
			if m.kind == "bounce":
				var rider: Person = park.game.sky_line.add_spring(m,who)
				if basket == null: basket = rider
			if m.kind == "koi" and m.has("species"):
				var sock := preload("res://scripts/endless/windfish.gd").new()
				add_child(sock)
				sock.setup_gate(m.at,-deg_to_rad(m.way),m.species)
			if m.kind in ["over","under","posts"]: _gate(park.game,m)
		var person := _place(park,who,item.photo,i)
		lenses[i] = person
		var start := person
		if basket != null:
			start = basket
		elif item.has("keeper"):
			start = park.game.isle_bridges.spans[item.keeper].keeper
		elif item.has("friend"):
			start = _place(park,who+"’s friend",item.friend,i+1)
		start.ask = ask
		starters[i] = start
		park.photographers.append(start)
		if start != person: park.photographers.append(person)
	_flags.commit()
	Ground.bump_loose()

func _camp(game: Node, at: Vector2) -> void:
	var camp := Camp.new()
	add_child(camp)
	camp.setup_island(game.field,at)
	camps.append(camp)
	var wind: Vector2 = game.look.wind_direction if game.look != null else Vector2.RIGHT
	var sun: Vector3 = game.look.sun.global_transform.basis.z if game.look != null and game.look.sun != null else Vector3.UP
	var smoke := Beacon.smoke(Color("ede6d4"),Color("484d52"),78,7,wind.normalized(),sun,0.68,60)
	add_child(smoke)
	smoke.position = Vector3(at.x+8,game.field.height(at.x+8,at.y+1)+1.5,at.y+1)

func _place(park: Node, who: String, at: Vector3, index: int) -> Person:
	var p := Person.new()
	add_child(p)
	var color: Color = COLORS[index%COLORS.size()]
	p.visitor.shell_color = color
	p.visitor.trim_color = color.darkened(0.35)
	var floor_y: float = park.game.field.height(at.x,at.z)
	if floor_y < at.y-0.3:
		_raft(park.game,at,color)
		p.avoid = at+Vector3(-2.5,3.0,2.3)
		at.y += 1.2
	else:
		at.y = floor_y
		p.avoid = at+Vector3(-4,0,3)
		_flags.add_pole(p.avoid,{"height":12.0,"wear":0.1,"lean":2.0})
	p.setup_person(who,at,[])
	p.hide()
	park.people.append(p)
	return p

func _raft(game: Node, at: Vector3, paint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-2.15,2.15]:
		_block(st,Vector3(x,0.17,0),Vector3(1.3,1.25,8.8),paint)
		_block(st,Vector3(x,0.56,0),Vector3(1.36,0.22,8.85),Color("fbe4aa"))
		for z in [-3.7,3.7]:
			_block(st,Vector3(x,0.85,z),Vector3(0.42,2.2,0.42),Color("77442c"))
			_block(st,Vector3(x,1.88,z),Vector3(0.47,0.28,0.47),Color("fbe4aa"))
	for j in 20:
		_block(st,Vector3(0,1.0,(j-9.5)*0.4),Vector3(6.0,0.4,0.39),Timber.DECK)
	var cloth := at+Vector3(-2.5,1.2,2.3)
	_flags.add_pole(cloth,{"height":13.0,"lean":2.0,"cairn":false,"wear":0.04})
	var deck := MeshInstance3D.new()
	deck.mesh = st.commit()
	deck.material_override = _timber
	deck.position = at
	deck.visibility_range_end = 2100.0
	add_child(deck)
	_solid(game,deck,[AABB(Vector3(-3,-0.6,-4),Vector3(6,1.8,8))],6.0)

func _block(st: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	Timber._box(st,at,Vector3.RIGHT,Vector3.UP,Vector3.BACK,size*0.5,color,_rng)

## A high pass has two red pennants above the string. A low one has
## just the string. The wide, unconnected pair is a turning gate.
func _gate(game: Node, move: Dictionary) -> void:
	var half := float(move.get("half",26))
	var high := float(move.get("height",32))
	var frame := Node3D.new()
	frame.position = move.at
	add_child(frame)
	var axis := Vector3.RIGHT.rotated(Vector3.UP,-deg_to_rad(move.way))
	var poles := FlightFlags.new()
	frame.add_child(poles)
	var tie := high/16.0
	poles.basis = Basis(Vector3.UP,-deg_to_rad(move.way)).scaled_local(Vector3(half/12.0,tie,minf(tie,1.55)))
	var wind: Vector2 = game.look.wind_direction if game.look != null else Vector2.RIGHT
	var local := poles.basis.inverse()*Vector3(wind.x,0,wind.y)
	poles.setup("posts" if move.kind == "posts" else "line", Vector2(local.x,local.z))
	var boxes := []
	# FlightFlags builds trunks from -4 up to 21 (posts) or 20.2 (lines).
	var top := (21.0 if move.kind == "posts" else 20.2)*tie
	if move.kind == "over": top = maxf(top,high*1.1+11.0)
	for side: float in [-1,1]:
		var x := axis*side*half
		var base := frame.position+x
		var low := minf(0.0,maxf(SEA,float(game.field.height(base.x,base.z)))-base.y)
		if low < -4.0*tie+0.5:
			_flags.add_pole(base+Vector3.UP*low,{"pennant":false,"height":-low+1.0,"lean":0,"radius":0.75})
		if move.kind == "over":
			_flags.add_pole(base+Vector3.UP*(high*1.1),{"height":11.0,"lean":0,"cairn":false,"wear":0.06})
		boxes.append(AABB(x+Vector3(-0.85,low,-0.85),Vector3(1.7,top-low,1.7)))
	_solid(game,frame,boxes,half+4.0)

func _solid(game: Node, part: Node3D, boxes: Array, radius: float) -> void:
	game.arches.loose.append({"name":"regatta/"+str(part.position),"kind":"way","node":part,
		"pos":part.position,"cos":1.0,"sin":0.0,"solid":Boxes.build(boxes),
		"reach":radius+Boxes.grow_most(),"spec":{},"no_break":true})
