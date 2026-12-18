extends Node3D
## Suspended crossings of the Western Isles. Plane collision and the
## spectators' underpass both follow the same sagging deck.
const Visitor = preload("res://scripts/endless/bridge_visitor.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")
const Ground = preload("res://scripts/endless/ground_native.gd")
const Signals = preload("res://scripts/endless/flight_flags.gd")
const Timber = preload("res://scripts/endless/timber_bridge.gd")
const Landing = preload("res://scripts/endless/bridge_landing.gd")
const Field = preload("res://scripts/endless/land_field.gd")

# Two points inland of the facing rims, sag and the flight route below.
const LINKS := {
	"saddle": [Vector2(2832,1678),Vector2(2832,2114),14.0,Vector2(2832,1870)],
	"fold": [Vector2(1734,2064),Vector2(2224,2174.5),36.0,Vector2(2040,2133)],
	"split": [Vector2(1790,4184),Vector2(2218,4184),30.0,Vector2(2070,4184)],
	"west": [Vector2(1690,4170),Vector2(1690,4768),30.0,Vector2(1690,4440)]
}
const STONE := Color("766e60")
const COATS := [Color("ee5528"),Color("f1b533"),Color("3ca4cd"),Color("6fad58")]
const HALF := Timber.HALF
const DEPTH := Timber.DEPTH
const LAMP_FADE := Vector2(85.0,150.0)
var spans := {}
var _rng := RandomNumberGenerator.new()
var lantern_spill := true
var _gates: Array[PackedVector3Array] = []
var _lamps: Array[OmniLight3D] = []
var _lit_gate := -1

func setup(game: Node3D) -> void:
	for id: String in LINKS:
		var q: Array = LINKS[id]
		var span := attach(game,id,q[0],q[1],q[2],q[3])
		if span.is_empty():
			push_error("No bridge landing for "+id)

## Install a timber crossing between two island tops. The optional route
## places the spectators above a fly-through. An unsafe line builds nothing.
func attach(game: Node3D, id: String, start: Vector2, end: Vector2, sag: float,
		route := Vector2.INF) -> Dictionary:
	if spans.has(id): return {}
	var span := Landing.fit(game.field.height,start,end,HALF,sag,Field.SEA_Y)
	if span.is_empty(): return {}
	span.center = _deck(span,0.5)
	var a := Vector2(span.a.x,span.a.z)
	var b := Vector2(span.b.x,span.b.z)
	var axis := b-a
	span.crowd_t = clampf((route-a).dot(axis)/axis.length_squared(),0.1,0.9) if route.is_finite() else 0.5
	var shore := Vector2(span.shore_a.x,span.shore_a.z)
	var far := Vector2(span.shore_b.x,span.shore_b.z)
	if game.grass != null:
		game.grass.clear_walk(shore,a,HALF+0.75)
		game.grass.clear_walk(far,b,HALF+0.75)
	span.airspace = Rect2(shore,far-shore).abs().grow(40.0)
	spans[id] = span
	_rng.seed = hash(id)
	_hang(game,id,span)
	Ground.bump_loose()
	_gather(id,span)
	return span

# Balloon crews need time to climb before the envelope clips the cables.
# Allow for wind drift and the flags above the masts.
func balloon_floor(p: Vector3) -> float:
	var high := -INF
	for span: Dictionary in spans.values():
		if span.airspace.has_point(Vector2(p.x,p.z)):
			high = maxf(high,maxf(span.a.y,span.b.y)+14.0)
	return high

static func _deck(span: Dictionary, t: float) -> Vector3:
	return span.a.lerp(span.b,t) - Vector3.UP*Landing.dip(span.sag,t)

## A crossing in either direction below the planks. Reject respawns and
## the short approaches over rock on both shores.
func passed(id: String, was: Vector3, now: Vector3) -> bool:
	if not spans.has(id) or was.distance_squared_to(now)>40.0*40.0: return false
	var span: Dictionary = spans[id]
	var length: Vector3 = span.b-span.a
	length.y = 0.0
	var normal := length.cross(Vector3.UP)
	var before := (was-span.a as Vector3).dot(normal)
	var after := (now-span.a as Vector3).dot(normal)
	if (before<0.0)==(after<0.0): return false
	var at := was.lerp(now,before/(before-after))
	var t := (at-span.a as Vector3).dot(length)/length.length_squared()
	return t>0.15 and t<0.85 and at.y > Field.SEA_Y and at.y < _deck(span,t).y-DEPTH

func _gather(id: String, span: Dictionary) -> void:
	var keeper := Person.new()
	add_child(keeper)
	var way: Vector3 = span.b-span.a
	var edge := way.cross(Vector3.UP).normalized()*(HALF-0.82)
	var run := way.slide(Vector3.UP).length()
	# Leave room for the Saddle flyby portrait on either side of the keeper.
	var perch := _deck(span,span.crowd_t)
	if id != "saddle": perch -= edge
	keeper.setup_person("the "+id+" keeper",perch,[])
	if id == "split": keeper.ask.assign(["bridge","arch"])
	keeper.hide()
	span.keeper = keeper
	var friends: Array[Visitor] = []
	for offset: float in [-68.0,-65.5,-32.0,-29.0,-6.0,-3.5,4.0,18.0,20.5,59.0,62.0]:
		var t: float = span.crowd_t+offset/run
		if minf(t,1.0-t)*run < 2.5: continue
		var runner := Visitor.new()
		runner.shell_color = COATS[_rng.randi_range(0,COATS.size()-1)]
		runner.trim_color = runner.shell_color.darkened(0.35)
		runner.time = _rng.randf_range(0.0,4.0)
		runner.scale = Vector3.ONE*_rng.randf_range(0.0085,0.0105)
		var side := -1.0 if friends.size() in [2,3,6,9,10] else 1.0
		runner.position = _deck(span,t)+edge*side
		add_child(runner)
		runner.build_crowd_member()
		runner.hide()
		friends.append(runner)
	span.friends = friends

func step(game: Node3D, dt: float) -> void:
	_light_gate(game.camera.global_position,game.look.celestial.daylight if game.look != null else 1.0)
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

## Keep the four glass centres in world space for each gate, sharing
## one set of lights across all the crossings.
func _add_gate(centres: PackedVector3Array) -> void:
	_gates.append(centres)
	if not _lamps.is_empty(): return
	for i in centres.size():
		var lamp := OmniLight3D.new()
		lamp.visible = false
		lamp.shadow_enabled = false
		lamp.light_color = Color("ffcb88")
		lamp.light_specular = 0.26
		lamp.omni_range = 7.0
		lamp.omni_attenuation = 1.25
		add_child(lamp)
		_lamps.append(lamp)

## The glass is visible from afar. Only the nearest gate needs lights on
## the wood and passing plane. Fade them out before reaching mid-span.
func _light_gate(eye: Vector3, daylight: float) -> void:
	var dark := smoothstep(0.62,0.04,daylight) if lantern_spill else 0.0
	var nearest := -1
	var best := LAMP_FADE.y*LAMP_FADE.y
	if dark > 0.0:
		for i in _gates.size():
			var gate := _gates[i]
			# First and last are diagonally opposite on the two posts.
			var d2 := eye.distance_squared_to((gate[0]+gate[-1])*0.5)
			if d2 < best:
				nearest = i
				best = d2
	if nearest != _lit_gate:
		_lit_gate = nearest
		for i in _lamps.size():
			if nearest >= 0: _lamps[i].global_position = _gates[nearest][i]
			_lamps[i].visible = nearest >= 0
	if nearest < 0: return
	var energy := 1.6*dark*(1.0-smoothstep(LAMP_FADE.x,LAMP_FADE.y,sqrt(best)))
	if not is_equal_approx(energy,_lamps[0].light_energy):
		for lamp in _lamps: lamp.light_energy = energy

func _hang(game: Node3D,id: String,span: Dictionary) -> void:
	var origin: Vector3 = span.center
	var root := Node3D.new()
	root.name = id.capitalize()+"Bridge"
	# Build along local X, including both collision representations.
	var axis: Vector3 = (span.b-span.a).slide(Vector3.UP)
	var length := axis.length()
	var along := axis/length
	root.transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),origin)
	add_child(root)
	var across := Vector3.BACK
	var kit := Timber.new(hash(id),length)
	var body := StaticBody3D.new()
	body.collision_layer = game.arches.LAYER
	body.collision_mask = 0
	root.add_child(body)
	var boxes: Array[AABB] = []
	var runs := ceili(length/4.0)
	for i in runs:
		var t := float(i)/runs
		var u := float(i+1)/runs
		var p := root.to_local(_deck(span,t))
		var q := root.to_local(_deck(span,u))
		_walk(kit,body,boxes,p,q,across)
		for side: float in [-1.0,1.0]:
			var a := p+across*side*HALF
			var b := q+across*side*HALF
			var top := a+Vector3.UP*lerpf(2.0,Timber.CABLE,pow(2*t-1,2))
			var next := b+Vector3.UP*lerpf(2.0,Timber.CABLE,pow(2*u-1,2))
			kit.rail(a,b,top,next,i>0)
	var wind: Vector2 = game.look.wind_direction if game.look != null else Vector2.RIGHT
	if wind.is_zero_approx(): wind = Vector2.RIGHT
	var breeze := root.basis.inverse()*Vector3(wind.x,0,wind.y).normalized()
	var local_wind := Vector2(breeze.x,breeze.z)
	_approach(kit,body,boxes,game.field,root.to_local(span.a),root.to_local(span.shore_a),local_wind)
	_approach(kit,body,boxes,game.field,root.to_local(span.b),root.to_local(span.shore_b),local_wind)
	# The same red pennants as the flight gates pick out the keeper
	# against the dark cliffs. Tie them at the edge of the walkway.
	var signals := Signals.new()
	root.add_child(signals)
	signals.position = root.to_local(_deck(span,span.crowd_t))+across*HALF+Vector3.UP*0.52
	signals.scale = Vector3.ONE*0.32
	signals.setup("posts",local_wind)
	kit.finish(root)
	var reach := maxf(origin.distance_to(span.shore_a),origin.distance_to(span.shore_b))
	game.arches.loose.append({"name":"isles/"+id,"kind":"way","node":root,"pos":origin,
		"cos":along.x,"sin":-along.z,"solid":Boxes.build(boxes),"reach":reach+Boxes.grow_most()+12.0,
		"spec":{},"no_break":true})

# Planking, stringers and collision share the same joints from one
# bank to the other, including the straight runs behind the towers.
func _walk(kit: Timber, body: StaticBody3D, boxes: Array[AABB], p: Vector3, q: Vector3, across: Vector3) -> void:
	var way := p.direction_to(q)
	var up := across.cross(way)
	var length := p.distance_to(q)
	kit.deck(p,q,across)
	_boxes(boxes,p,q,across.abs()*HALF)
	# Cover the join even where the grade changes at the towers.
	var size := Vector3(length+DEPTH*absf(way.y)/up.y+0.04,DEPTH,HALF*2)
	_shape(body,(p+q)*0.5-Vector3.UP*(DEPTH*0.5/up.y),size,Basis(way,up,across))

# The two gate feet share a cap. Step the footing down to the rock
# under each section, so a sloping bank needn't support a floating end.
func _pier(kit: Timber,body: StaticBody3D,boxes: Array[AABB],field: RefCounted,
		seat: Vector3,inland: Vector3,across: Vector3) -> float:
	var cap := seat+inland*0.65
	var top := -1.46
	var width := (HALF+1.4)*2.0
	var course := 0.8
	for i in 7:
		var at := cap+across*width*((i+0.5)/7.0-0.5)
		var floor_y := INF
		var back := body.to_global(at+inland*1.96)
		var rock: float = field.height(back.x,back.z)-back.y
		for x: float in [-1.96,0.0,1.96]:
			for z: float in [-0.9,0.0,0.9]:
				var p := body.to_global(at+inland*x+across*z)
				floor_y = minf(floor_y,field.height(p.x,p.z)-p.y)
		# At a sheer drop the outer sample can be the seabed. Key the
		# masonry into the cliff behind it, with a short exposed face.
		floor_y = maxf(floor_y,rock-7.0)
		var rows := maxi(2,ceili((top-floor_y+1.5)/course))
		for j in rows:
			var stone := at+Vector3.UP*(top-(j+0.5)*course)
			var thickness := 1.96 if j==0 else _rng.randf_range(1.79,1.88)
			kit.beam(stone-inland*thickness,stone+inland*thickness,width/7-0.018,course-0.015,
				STONE.darkened(_rng.randf_range(0.0,0.32)),Vector3.UP,Timber.STONE)
		var depth := rows*course
		_block(body,boxes,at+Vector3.UP*(top-depth*0.5),
			inland.abs()*1.9+across.abs()*width/14.0+Vector3.UP*depth*0.5)
	return top

func _approach(kit: Timber,body: StaticBody3D,boxes: Array[AABB],field: RefCounted,
		seat: Vector3,shore: Vector3,wind: Vector2) -> void:
	var inland := (shore-seat).slide(Vector3.UP).normalized()
	var across := inland.cross(Vector3.UP)
	var origin := body.global_position
	_walk(kit,body,boxes,seat,shore,across)
	var foot := _pier(kit,body,boxes,field,seat,inland,across)
	var pennant := Signals.new()
	body.add_child(pennant)
	var lamps := PackedVector3Array()
	pennant.position = kit.gate(seat,inland,foot,lamps)
	_add_gate(body.global_transform*lamps)
	pennant.scale = Vector3(0.59,0.43,0.59)
	pennant.pennant(wind)
	var up := Vector3.UP
	_block(body,boxes,seat-up*0.79,across.abs()*(HALF+1.25)+inland.abs()*0.925+up*0.46)
	_block(body,boxes,seat+up*Timber.LINTEL,across.abs()*(HALF+2.05)+inland.abs()*1.22+up*0.56)
	var bays := ceili(seat.distance_to(shore)/4.5)
	for side: float in [-1.0,1.0]:
		var out := across*side
		var edge := out*HALF
		var mast := seat+edge
		var high := Timber.LINTEL+1.18
		_block(body,boxes,mast+up*((foot+high)*0.5),Vector3(0.59,(high-foot)*0.5,0.59))
		_block(body,boxes,mast+up*0.61,across.abs()*0.53+inland.abs()*1.8+up*1.48)
		# Step the inner diagonal in the plane's axis-aligned box grid.
		for k in 5:
			var joint := mast+up*6.58+(up*2.64-out*2.16)*((k+0.5)/5.0)
			_block(body,boxes,joint,across.abs()*0.49+inland.abs()*0.38+up*0.53)
		var peg := shore+out*(HALF+Landing.ANCHOR_OUTSET)
		var bank := body.to_global(peg)
		var ground: float = field.height(bank.x,bank.z)-origin.y
		peg.y = ground
		var base := Vector3(peg.x,ground-1.5,peg.z)
		kit.beam(base,peg+up*1.33,1.12,1.12,Timber.END,inland)
		kit.rope(mast+up*Timber.CABLE,peg+up,0.16)
		_block(body,boxes,(base+peg+up*1.33)*0.5,Vector3(0.56,2.83*0.5,0.56))
		var last := mast
		for i in range(1,bays):
			var post := seat.lerp(shore,float(i)/bays)+edge
			var at := body.to_global(post)
			var floor_y: float = field.height(at.x,at.z)-origin.y-1.5
			post.y = maxf(post.y,floor_y+1.5)
			var height := post.y+1.35-floor_y
			var bottom := post+up*(1.35-height)
			kit.beam(bottom,post+up*1.35,0.46,0.46,Timber.BEAM,inland)
			_block(body,boxes,bottom+up*(height*0.5),Vector3(0.23,height*0.5,0.23))
			if height > 4.0:
				kit.beam(bottom+up,post-edge*2.0-up*0.5,0.36,0.36,Timber.BEAM)
			kit.rope(last+up*1.16,post+up*1.16,0.075,Timber.HEMP)
			last = post
		kit.rope(last+up*1.16,peg+up*0.88,0.075,Timber.HEMP)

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

static func _boxes(boxes: Array[AABB],a: Vector3,b: Vector3,edge: Vector3) -> void:
	var pieces := maxi(1,ceili(absf(a.y-b.y)/0.22))
	for j in pieces:
		var p := a.lerp(b,float(j)/pieces)
		var q := a.lerp(b,float(j+1)/pieces)
		var lo := p.min(q)-edge-Vector3.UP*DEPTH
		var hi := p.max(q)+edge
		boxes.append(AABB(lo,hi-lo))
