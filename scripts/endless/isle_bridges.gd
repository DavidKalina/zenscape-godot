extends Node3D
## Suspended crossings of the Western Isles. Plane collision and the
## spectators' underpass both follow the same sagging deck.
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Ground = preload("res://scripts/endless/ground_native.gd")
const Signals = preload("res://scripts/endless/flight_flags.gd")
const Flags = preload("res://scripts/endless/peak_flags.gd")
const Timber = preload("res://scripts/footbridge.gd")

# Start, end and sag in metres. Leave the two long straights in line with
# the openings in the Fold and the Split, clear of the ships' turns.
const LINKS := {
	"saddle": [Vector2(2968,1768),Vector2(2968,1970),12.0],
	"fold": [Vector2(1802,2102),Vector2(2188,2102),19.0],
	"split": [Vector2(1828,4234),Vector2(2242,4234),21.0],
	"west": [Vector2(1770,4262),Vector2(1770,4590),19.0]
}
const COATS := [Color("ee5528"),Color("f1b533"),Color("3ca4cd"),Color("6fad58")]
const HEMP := Color("ac8252")
const OAK := Color("744524")
const HALF := 1.65
const DEPTH := 0.54
var spans := {}
var _rng := RandomNumberGenerator.new()
var _flags := Flags.new()

func setup(game: Node3D) -> void:
	add_child(_flags)
	for id: String in LINKS:
		var q: Array = LINKS[id]
		var a := _seat(game.field,q[0])
		var b := _seat(game.field,q[1])
		var span := {"a":a, "b":b, "sag":q[2]}
		span.center = _deck(span,0.5)
		span.airspace = Rect2(q[0],q[1]-q[0]).grow(40.0)
		spans[id] = span
		_rng.seed = hash(id)
		_hang(game,id,span)
		_gather(id,span)
	_flags.commit()
	Ground.bump_loose()

# Balloon crews need time to climb before the envelope clips the cables.
# Allow for wind drift and the flags above the masts.
func balloon_floor(p: Vector3) -> float:
	var high := -INF
	for span: Dictionary in spans.values():
		if span.airspace.has_point(Vector2(p.x,p.z)):
			high = maxf(high,maxf(span.a.y,span.b.y)+14.0)
	return high

static func _seat(field: RefCounted, point: Vector2) -> Vector3:
	return Vector3(point.x,field.height(point.x,point.y)+0.35,point.y)

static func _deck(span: Dictionary, t: float) -> Vector3:
	return span.a.lerp(span.b,t) - Vector3.UP*(float(span.sag)*4.0*t*(1.0-t))

## A crossing in either direction below the planks. Reject respawns and
## the short approaches over rock on both shores.
func passed(id: String, was: Vector3, now: Vector3) -> bool:
	if was.distance_squared_to(now)>40.0*40.0: return false
	var span: Dictionary = spans[id]
	var length: Vector3 = span.b-span.a
	length.y = 0.0
	var normal := length.cross(Vector3.UP)
	var before := (was-span.a as Vector3).dot(normal)
	var after := (now-span.a as Vector3).dot(normal)
	if (before<0.0)==(after<0.0): return false
	var at := was.lerp(now,before/(before-after))
	var t := (at-span.a as Vector3).dot(length)/length.length_squared()
	return t>0.15 and t<0.85 and at.y > -40.0 and at.y < _deck(span,t).y-DEPTH

func _gather(id: String, span: Dictionary) -> void:
	var keeper := Person.new()
	add_child(keeper)
	keeper.setup_person("the "+id+" keeper",span.center,[])
	if id == "split": keeper.ask.assign(["bridge","arch"])
	keeper.hide()
	span.keeper = keeper
	var friends: Array[Visitor] = []
	for offset: float in [-32.0,-29.0,-6.0,-3.5,4.0,18.0,20.5]:
		var runner := Visitor.new()
		runner.shell_color = COATS[_rng.randi_range(0,COATS.size()-1)]
		runner.trim_color = runner.shell_color.darkened(0.35)
		runner.time = _rng.randf_range(0.0,4.0)
		runner.scale = Vector3.ONE*_rng.randf_range(0.0085,0.0105)
		runner.position = _deck(span,0.5+offset/span.a.distance_to(span.b))
		add_child(runner)
		runner.build()
		runner.hide()
		friends.append(runner)
	span.friends = friends

func step(game: Node3D, dt: float) -> void:
	var p: Vector3 = game.plane.position
	for span: Dictionary in spans.values():
		var keeper: Person = span.keeper
		var d := p.distance_to(keeper.home)
		if d > 540.0 and not keeper.busy():
			if keeper.visible:
				keeper.hide()
				keeper.reset_contact()
				for runner: Visitor in span.friends: runner.hide()
			continue
		keeper.show()
		keeper.greeting = d < Person.GREET_RANGE and not keeper.photo
		if not keeper.fresh and keeper.previous.origin.distance_to(p)>40.0: keeper.reset_contact()
		keeper.check_contact(dt,game)
		keeper.pose(dt,game.camera.global_position,p,game.plane.rolling)
		for runner: Visitor in span.friends: runner.watch(p,dt,keeper.excitement)

func _hang(game: Node3D,id: String,span: Dictionary) -> void:
	var origin: Vector3 = span.center
	var root := Node3D.new()
	root.name = id.capitalize()+"Bridge"
	root.position = origin
	add_child(root)
	var along: Vector3 = span.b-span.a
	along.y = 0.0
	var length := along.length()
	along /= length
	var across := along.cross(Vector3.UP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boards := ceili(length/0.68)
	for i in boards:
		var p := _deck(span,float(i)/boards)-origin
		var q := _deck(span,float(i+1)/boards)-origin
		var way := p.direction_to(q)
		var up := across.cross(way)
		var half := Vector3(p.distance_to(q)*0.465,0.125,HALF+_rng.randf_range(0.0,0.26))
		Timber._box(st,(p+q)*0.5-up*half.y,way,up,across,half,
			Timber.DECK.darkened(_rng.randf_range(0.0,0.24)),_rng)
	var body := StaticBody3D.new()
	body.collision_layer = game.arches.LAYER
	body.collision_mask = 0
	root.add_child(body)
	var boxes: Array[AABB] = []
	var runs := ceili(length/5.0)
	for i in runs:
		var t := float(i)/runs
		var u := float(i+1)/runs
		var p := _deck(span,t)-origin
		var q := _deck(span,u)-origin
		# One box per short length of planking in the flight solid,
		# one sloping physics shape per run for the camera and rays.
		var edge := across.abs()*HALF
		_boxes(boxes,p,q,edge)
		var shape := BoxShape3D.new()
		shape.size = Vector3(p.distance_to(q),DEPTH,HALF*2)
		var deck := CollisionShape3D.new()
		deck.shape = shape
		deck.transform = Transform3D(Basis(p.direction_to(q),across.cross(p.direction_to(q)),across),
			(p+q)*0.5-Vector3.UP*(DEPTH*0.5))
		body.add_child(deck)
		for side: float in [-1.0,1.0]:
			var a := p+across*side*HALF
			var b := q+across*side*HALF
			_tie(st,a-Vector3.UP*0.39,b-Vector3.UP*0.39,0.15,OAK)
			_tie(st,a+Vector3.UP*1.12,b+Vector3.UP*1.12,0.065,HEMP)
			# The load-bearing cable rises above the hand rope and
			# wraps around the tall posts at both ends.
			var top := a+Vector3.UP*(1.5+7.0*pow(2*t-1,2))
			var next := b+Vector3.UP*(1.5+7.0*pow(2*u-1,2))
			_tie(st,top,next,0.12,HEMP)
			if i>0: _tie(st,a-Vector3.UP*0.5,top,0.07,OAK)
	for t: float in [0.0,1.0]:
		var seat := _deck(span,t)-origin
		for side: float in [-1.0,1.0]:
			var base := seat+across*side*HALF
			_tie(st,base-Vector3.UP*11,base+Vector3.UP*9,0.46,OAK)
			for h: float in [0.0,7.4,8.1]:
				_tie(st,base+Vector3.UP*h,base+Vector3.UP*(h+0.34),0.57,HEMP)
			boxes.append(AABB(base-Vector3(0.46,11,0.46),Vector3(0.92,20,0.92)))
			_flags.add_pole(base+origin+Vector3.UP*8.2,{"height":5.0,"hoist":2.9,"fly":9.0,
				"lean":1.0,"cairn":false,"wear":0.12})
		var sill := seat-Vector3.UP*0.6
		_tie(st,sill-across*2.3,sill+across*2.3,0.49,OAK)
		var rail := seat+Vector3.UP*7.0
		_tie(st,rail-across*2.2,rail+across*2.2,0.27,OAK)
	# Strings hang from the load cables, leaving the viewing party clear.
	for t: float in [0.0,0.78]:
		var p := _deck(span,t)+Vector3.UP*(1.5+7.0*pow(2*t-1,2))
		var q := _deck(span,t+0.22)+Vector3.UP*(1.5+7.0*pow(2*(t+0.22)-1,2))
		_flags.add_string(p+across*HALF,q+across*HALF,0.22*0.22*(span.sag+7.0),
			{"width":2.8,"length":3.2,"gap":2.3,"ends":1.0,"missing":0.04,"wear":0.08,"tails":false})
	# The same red swallows as the flight gates pick out the keeper
	# against the dark cliffs. Tie them at the edge of the walkway.
	var signals := Signals.new()
	root.add_child(signals)
	signals.transform = Transform3D(Basis(along,Vector3.UP,across).scaled(Vector3.ONE*0.55),
		across*HALF+Vector3.UP*1.94)
	var wind: Vector2 = game.look.wind_direction if game.look != null else Vector2.RIGHT
	var local_wind := signals.basis.inverse()*Vector3(wind.x,0,wind.y)
	signals.setup("posts",Vector2(local_wind.x,local_wind.z))
	var planks := MeshInstance3D.new()
	planks.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	planks.material_override = mat
	planks.visibility_range_end = 2400.0
	root.add_child(planks)
	game.arches.loose.append({"name":"isles/"+id,"kind":"way","node":root,"pos":origin,
		"cos":1.0,"sin":0.0,"solid":Boxes.build(boxes),"reach":length*0.5+Boxes.grow_most()+5.0,
		"spec":{},"no_break":true})

func _tie(st: SurfaceTool,a: Vector3,b: Vector3,r: float,color: Color) -> void:
	var way := a.direction_to(b)
	var across := way.cross(Vector3.RIGHT if absf(way.y)>0.95 else Vector3.UP).normalized()
	Timber._box(st,(a+b)*0.5,way,across.cross(way),across,Vector3(a.distance_to(b)*0.5+0.02,r,r),color,_rng)

static func _boxes(boxes: Array[AABB],a: Vector3,b: Vector3,edge: Vector3) -> void:
	var pieces := maxi(1,ceili(absf(a.y-b.y)/0.22))
	for j in pieces:
		var p := a.lerp(b,float(j)/pieces)
		var q := a.lerp(b,float(j+1)/pieces)
		var lo := p.min(q)-edge-Vector3.UP*DEPTH
		var hi := p.max(q)+edge
		boxes.append(AABB(lo,hi-lo))
