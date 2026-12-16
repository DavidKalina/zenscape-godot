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

# The tops of the cliffs, surveyed across the full width of the walk.
# XZ is the inland end of each ramp, Y is its rise to the tower.
# Last three numbers are the two ramp lengths and the suspended span's sag.
const LINKS := {
	"saddle": [Vector3(2962,1.7,1744),Vector3(2962,1.5,1983),9.0,7.0,14.0],
	"fold": [Vector3(1779,2.2,2086),Vector3(2245,2.0,2086),5.0,9.0,36.0],
	"split": [Vector3(1791,3.8,4234),Vector3(2288,8.5,4234),9.0,21.0,37.0],
	"west": [Vector3(1770,2.0,4242),Vector3(1770,2.9,4625),9.0,22.0,30.0]
}
const STONE := Color("a49a86")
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
		var start: Vector3 = q[0]
		var end: Vector3 = q[1]
		var along := (end-start).slide(Vector3.UP).normalized()
		var across := along.cross(Vector3.UP)
		var shore_a := _landing(game.field,start,across)
		var shore_b := _landing(game.field,end,across)
		var a: Vector3 = shore_a+along*q[2]+Vector3.UP*start.y
		var b: Vector3 = shore_b-along*q[3]+Vector3.UP*end.y
		var span := {"a":a, "b":b, "sag":q[4], "shore_a":shore_a, "shore_b":shore_b}
		span.center = _deck(span,0.5)
		span.airspace = Rect2(Vector2(start.x,start.z),Vector2(end.x-start.x,end.z-start.z)).grow(40.0)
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

# Sink the last plank into the low edge of the bank. Several shelves
# fall away sharply on one side even where the centre looks level.
static func _landing(field: RefCounted, site: Vector3, across: Vector3) -> Vector3:
	var y := INF
	for i in range(-4,5):
		var p := site+across*(HALF*i/4.0)
		y = minf(y,field.height(p.x,p.z))
	return Vector3(site.x,y-0.18,site.z)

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
		_walk(st,body,boxes,p,q,across)
		for side: float in [-1.0,1.0]:
			var a := p+across*side*HALF
			var b := q+across*side*HALF
			_tie(st,a+Vector3.UP*1.12,b+Vector3.UP*1.12,0.065,HEMP)
			# The load-bearing cable rises above the hand rope and
			# wraps around the tall posts at both ends.
			var top := a+Vector3.UP*(1.5+7.0*pow(2*t-1,2))
			var next := b+Vector3.UP*(1.5+7.0*pow(2*u-1,2))
			_tie(st,top,next,0.12,HEMP)
			if i>0: _tie(st,a-Vector3.UP*0.5,top,0.07,OAK)
	_approach(st,body,boxes,game.field,span.a-origin,span.shore_a-origin)
	_approach(st,body,boxes,game.field,span.b-origin,span.shore_b-origin)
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
	var reach := maxf(origin.distance_to(span.shore_a),origin.distance_to(span.shore_b))
	game.arches.loose.append({"name":"isles/"+id,"kind":"way","node":root,"pos":origin,
		"cos":1.0,"sin":0.0,"solid":Boxes.build(boxes),"reach":reach+Boxes.grow_most()+5.0,
		"spec":{},"no_break":true})

# Planking, stringers and collision share the same joints from one
# bank to the other, including the straight runs behind the towers.
func _walk(st: SurfaceTool, body: StaticBody3D, boxes: Array[AABB], p: Vector3, q: Vector3, across: Vector3) -> void:
	var way := p.direction_to(q)
	var up := across.cross(way)
	var length := p.distance_to(q)
	var boards := ceili(length/0.68)
	for i in boards:
		var at := p.lerp(q,(i+0.5)/boards)
		var half := Vector3(length*0.465/boards,0.125,HALF+_rng.randf_range(0.0,0.26))
		Timber._box(st,at-up*half.y,way,up,across,half,
			Timber.DECK.darkened(_rng.randf_range(0.0,0.24)),_rng)
	for side: float in [-1.0,1.0]:
		var beam := across*side*HALF-Vector3.UP*0.39
		_tie(st,p+beam,q+beam,0.15,OAK)
	_boxes(boxes,p,q,across.abs()*HALF)
	# Cover the join even where the grade changes at the towers.
	var size := Vector3(length+DEPTH*absf(way.y)/up.y+0.04,DEPTH,HALF*2)
	_shape(body,(p+q)*0.5-Vector3.UP*(DEPTH*0.5/up.y),size,Basis(way,up,across))

# Below each timber portal is a bonded stone pier. Find the lowest
# corner of its footprint, not just the rock height under the path.
func _pier(st: SurfaceTool, body: StaticBody3D, boxes: Array[AABB], field: RefCounted,
		seat: Vector3, inland: Vector3, across: Vector3) -> float:
	var cap := seat+inland*0.55
	var bottom := INF
	for x: float in [-1.35,0.0,1.35]:
		for z: float in [-2.75,0.0,2.75]:
			var p: Vector3 = cap+inland*x+across*z+body.global_position
			bottom = minf(bottom,field.height(p.x,p.z)-seat.y-body.global_position.y)
	var top := clampf(bottom*0.36,-5.5,-1.12)
	var h := 0.76
	var courses := maxi(2,ceili((top-bottom+1.5)/h))
	for i in courses:
		var row := cap+Vector3.UP*(top-(i+0.5)*h)
		var width := 5.5 if i==0 else 5.1
		var thickness := 1.35 if i==0 else 1.22
		var count := 3+i%2
		for j in count:
			var stone := row+across*width*((j+0.5)/count-0.5)
			var half := Vector3(thickness+_rng.randf_range(-0.04,0.04),h*0.5,width*0.5/count)
			Timber._box(st,stone,inland,Vector3.UP,across,half,STONE.darkened(_rng.randf_range(0.0,0.25)),_rng)
	var half := inland.abs()*1.22+across.abs()*2.55+Vector3.UP*((courses-1)*h*0.5)
	_block(body,boxes,cap+Vector3.UP*(top-h-half.y),half)
	_block(body,boxes,cap+Vector3.UP*(top-h*0.5),inland.abs()*1.35+across.abs()*2.75+Vector3.UP*(h*0.5))
	return top

func _approach(st: SurfaceTool, body: StaticBody3D, boxes: Array[AABB], field: RefCounted,
		seat: Vector3, shore: Vector3) -> void:
	var inland := (shore-seat).slide(Vector3.UP).normalized()
	var across := inland.cross(Vector3.UP)
	var origin := body.global_position
	_walk(st,body,boxes,seat,shore,across)
	var foot := _pier(st,body,boxes,field,seat,inland,across)
	var sill := seat-Vector3.UP*0.62
	_tie(st,sill-across*2.3,sill+across*2.3,0.5,OAK)
	_block(body,boxes,sill,across.abs()*1.8+Vector3.ONE*0.50)
	var rail := seat+Vector3.UP*7.0
	_tie(st,rail-across*2.2,rail+across*2.2,0.3,OAK)
	_block(body,boxes,rail,across.abs()*1.9+Vector3.ONE*0.30)
	# The stays continue past the tower to stone anchors on dry ground.
	var anchor := shore.lerp(seat,0.55/seat.distance_to(shore))
	var bays := ceili(seat.distance_to(anchor)/4.5)
	for side: float in [-1.0,1.0]:
		var edge := across*side*HALF
		var mast := seat+edge
		_tie(st,mast+Vector3.UP*foot,mast+Vector3.UP*9,0.46,OAK)
		_block(body,boxes,mast+Vector3.UP*((foot+9.0)*0.5),Vector3(0.46,(9.0-foot)*0.5,0.46))
		for h: float in [0.0,7.4,8.1]:
			_tie(st,mast+Vector3.UP*h,mast+Vector3.UP*(h+0.34),0.57,HEMP)
		if foot < -2.8:
			_tie(st,mast+Vector3.UP*(foot+0.35),sill-edge,0.19,OAK)
		_flags.add_pole(mast+origin+Vector3.UP*8.2,{"height":5.0,"hoist":2.9,"fly":9.0,
			"lean":1.0,"cairn":false,"wear":0.12})
		var peg := anchor+across*side*2.45
		var ground: float = field.height(peg.x+origin.x,peg.z+origin.z)-origin.y
		peg.y = maxf(peg.y,ground)
		var half := Vector3(0.64,(peg.y-ground+2.7)*0.5,0.64)
		var block := peg+Vector3.UP*(1.2-half.y)
		Timber._box(st,block,inland,Vector3.UP,across,half,STONE,_rng)
		_block(body,boxes,block,half)
		_tie(st,mast+Vector3.UP*8.5,peg+Vector3.UP,0.15,HEMP)
		# Brace the longer trestles along the path as well as across it.
		# Carry the hand line from post to post before flaring to the anchor.
		var last := mast
		for i in range(1,bays):
			var post := seat.lerp(anchor,float(i)/bays)+edge
			var floor_y: float = field.height(post.x+origin.x,post.z+origin.z)-origin.y-1.5
			var height := maxf(1.6,post.y+1.2-floor_y)
			var bottom := post+Vector3.UP*(1.2-height)
			_tie(st,bottom,post+Vector3.UP*1.2,0.21,OAK)
			_block(body,boxes,bottom+Vector3.UP*(height*0.5),Vector3(0.21,height*0.5,0.21))
			if height > 4.0:
				_tie(st,bottom+Vector3.UP,post-edge*2.0-Vector3.UP*0.5,0.18,OAK)
			if height > 6.0:
				_tie(st,post-Vector3.UP*4.5,last-Vector3.UP*0.5,0.18,OAK)
				_tie(st,post-Vector3.UP*4.5,last-Vector3.UP*4.5,0.16,OAK)
			_tie(st,last+Vector3.UP*1.12,post+Vector3.UP*1.12,0.075,HEMP)
			last = post
		_tie(st,last+Vector3.UP*1.12,peg+Vector3.UP*0.88,0.075,HEMP)

static func _block(body: StaticBody3D, boxes: Array[AABB], at: Vector3, half: Vector3) -> void:
	boxes.append(AABB(at-half,half*2))
	_shape(body,at,half*2,Basis.IDENTITY)

static func _shape(body: StaticBody3D, at: Vector3, size: Vector3, axes: Basis) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.transform = Transform3D(axes,at)
	body.add_child(solid)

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
