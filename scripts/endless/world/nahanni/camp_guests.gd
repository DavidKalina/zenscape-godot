extends RefCounted
## The people the pilot has flown for, at the camp (stops.gd CAMP). Finishing a
## challenge sends its `guest` (challenges.gd) there: from a stop with others
## for good, and someone alone at their stop to whichever of the two the
## plane is nearer. The one person goes, never a second: only their `home`
## changes. They go while the plane is too far from both places to show them
## (APART). With every challenge done nobody may miss the evening, so then
## one can leave a stop behind the pilot's back, and come in on foot.
const Person = preload("res://scripts/endless/park_person.gd")
const Challenges = preload("res://scripts/endless/world/nahanni/challenges.gd")
enum { STOP, ROAD, CAMP }
## Stops shows people within 700 m.
const APART := 730.0
## Off everyone's map, for someone between the two.
const NOWHERE := Vector3(0,-9000,0)
## Where the fire is from the camp's middle (lake_camp.gd `setup_island`).
const FIRE := Vector2(8,1)
const TENT := Vector2(10,-5)
const TABLE := Vector2(14,2)
const TABLE_TURN := -0.55
## Each guest's place about the fire: degrees from south (+z) towards east,
## and metres out. Two loose arcs in the gaps the campers, table and tent leave.
const PLACES := {
	"the seed collector": Vector2(-46,3.4), "the naturalist": Vector2(57,3.6),
	"the acrobat": Vector2(-96,5.7), "the climber": Vector2(22,3.3),
	"the rambler": Vector2(-13,3.6), "the backpacker": Vector2(-127,5.3),
	"the botanist": Vector2(-79,3.3), "the east fork keeper": Vector2(85,3.5),
	"the ranger": Vector2(4,5.6), "the kayaker": Vector2(-112,3.6),
	"the daredevil": Vector2(117,3.3), "the fisher": Vector2(-154,3.4),
	"the lookout": Vector2(36,5.5),
}
const JOG := 4.4

class Guest:
	var who: Person
	var alone := false
	var at := STOP
	var stop := Vector3.ZERO
	var spot := Vector3.ZERO
	var ask: Array[String] = []
	var avoid := Vector3.INF
	## Someone who may walk to a landed plane (stops.gd `_ground`).
	var strolls := false
	## On foot, on the way to `spot`.
	var coming := false

var stops: Node3D
var game: Node3D
var fire := Vector3.ZERO
var tent := Vector3.ZERO
## Everyone who may be at the camp: the three campers, then the guests.
var campers: Array[Person] = []
var guests: Array[Guest] = []
## What the camp looks at instead of the fire (camp_evening.gd), or INF.
var regard := Vector3.INF
var _bridge: Node
var _keeper: Person
var _settled := false

func setup(host: Node3D, regulars: Array) -> void:
	stops = host
	game = host.game
	campers.assign(regulars)
	var f: Vector2 = host.CAMP+FIRE
	fire = Vector3(f.x,game.field.height(f.x,f.y),f.y)
	var t: Vector2 = host.CAMP+TENT
	tent = Vector3(t.x,game.field.height(t.x,t.y),t.y)
	for item: Dictionary in Challenges.ITEMS:
		for who: Person in host.people:
			if who.label != item.guest: continue
			var g := Guest.new()
			g.who = who
			g.alone = item.who.size() == 1
			g.stop = who.home
			g.ask = who.ask.duplicate()
			g.avoid = who.avoid
			g.strolls = who in host._ground
			var place: Vector2 = PLACES[who.label]
			var out := Vector2.from_angle(PI*0.5-deg_to_rad(place.x))*place.y
			g.spot = Vector3(f.x+out.x,game.field.height(f.x+out.x,f.y+out.y),f.y+out.y)
			guests.append(g)
	_bridge = game.isle_bridges
	_keeper = host.span.get("keeper")

## Before anyone is posed.
func step(dt: float, p: Vector3) -> void:
	var last := Challenges.all_done(game.book)
	for g in guests:
		if g.who.done == 0: continue
		if g.coming:
			_walk(g,dt)
			continue
		var nearer := p.distance_squared_to(g.spot) < p.distance_squared_to(g.stop)
		var want := CAMP if nearer or not g.alone else STOP
		if g.at == want: continue
		var from := p.distance_to(g.stop)
		var to := p.distance_to(g.spot)
		# Nobody has been seen anywhere on the first frame.
		if not _settled or (from > APART and to > APART):
			_put(g,want)
		elif g.at == ROAD:
			var there := g.spot if want == CAMP else g.stop
			if p.distance_to(there) > APART or (p.distance_to(there) > 60.0 and out_of_view(there)): _put(g,want)
		elif last and want == CAMP and from > 205.0 and out_of_view(g.stop) and stops.window.subject != g.who and not g.who.busy():
			_put(g,ROAD)
	_settled = true

## True where the pilot's camera can't see someone stand.
func out_of_view(at: Vector3) -> bool:
	var lens: Camera3D = game.camera
	var chest := at+Vector3.UP*1.4
	if lens.is_position_behind(chest): return true
	var screen: Vector2 = lens.get_viewport().get_visible_rect().size
	if not Rect2(-0.1*screen,1.2*screen).has_point(lens.unproject_position(chest)): return true
	return not stops.window.in_sight(game,chest,lens.global_position)

func _put(g: Guest, place: int) -> void:
	var who := g.who
	who.calm()
	who.hide()
	who.fresh = true
	g.at = place
	who.home = [g.stop,NOWHERE,g.spot][place]
	who.position = who.home
	var away := place != STOP
	# At the camp they've nothing to ask, like the campers.
	who.ask.assign([] if away else g.ask)
	who.avoid = fire if away else g.avoid
	_strolls(who,place == CAMP or (place == STOP and g.strolls))
	var toward := fire-g.spot
	who.facing = atan2(toward.x,toward.z) if away else 0.0
	if who == _keeper: _free_keeper(who,away)

# The bridge poses its keeper and wakes the crowd by them. Off to the camp,
# they are one of the stops' own people, and the empty bridge sleeps.
func _free_keeper(who: Person, away: bool) -> void:
	who.reparent(stops if away else _bridge)
	if away: stops.span.erase("keeper")
	else: stops.span.keeper = who
	stops.window.flyby.bridge_keeper = null if away else who

func _strolls(who: Person, may: bool) -> void:
	if not may: stops._ground.erase(who)
	elif who not in stops._ground: stops._ground.append(who)

func at_camp(who: Person) -> bool:
	if who in campers: return true
	for g in guests:
		if g.who == who: return g.at == CAMP
	return false

## Everyone standing at the camp now, or on foot to it.
func company() -> Array[Person]:
	var out := campers.duplicate()
	for g in guests:
		if g.at == CAMP: out.append(g.who)
	return out

## What `who` watches: the plane as everywhere, and at the camp the fire
## when it is far off or parked.
func gaze(who: Person, p: Vector3, flying: bool) -> Vector3:
	if not at_camp(who): return p
	if who == stops.window.subject or who == stops.visit.person: return p
	if regard != Vector3.INF: return regard
	var near := p.distance_to(who.home)
	if who.busy() or (flying and near < 190.0) or (not flying and near < 130.0 and game.plane.speed > 1.5): return p
	return fire+Vector3.UP*1.1

## How much later than the next person each greets the plane, in metres: a
## crowd's hands don't go up as one.
func shy(who: Person) -> float:
	return 6.0*posmod(who.label.hash(),13) if at_camp(who) else 0.0

## Whoever is still on the road jogs in from somewhere the pilot isn't looking.
func call_in() -> void:
	for g in guests:
		if g.at != ROAD or g.coming: continue
		var start := _way_in(g)
		if start == Vector3.INF: continue
		_put(g,CAMP)
		_strolls(g.who,false)
		g.coming = true
		g.who.position = start
		var way := g.spot-start
		g.who.travel = atan2(way.x,way.z)
		g.who.facing = g.who.travel
		g.who.running = 1.0

func _way_in(g: Guest) -> Vector3:
	var turn := posmod(g.who.label.hash(),16)
	for metres: float in [32.0,25.0,19.0]:
		for i in 16:
			var out := Vector3.FORWARD.rotated(Vector3.UP,TAU*((turn+i*5)%16)/16.0)*metres
			var start := _on_ground(g.spot+out)
			if start.distance_to(game.plane.position) < 9.0 or not out_of_view(start): continue
			if _clear(start,g): return start
	return Vector3.INF

func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x,game.field.height(at.x,at.z),at.z)

func _clear(start: Vector3, g: Guest) -> bool:
	var steps := ceili(start.distance_to(g.spot)/0.7)
	var last := start
	for i in steps+1:
		var q := _on_ground(start.lerp(g.spot,float(i)/steps))
		if absf(q.y-last.y) > 0.42 or game.water_at(q,q.y) > q.y or _in_the_way(q): return false
		for who in company():
			if who != g.who and who.position.distance_to(q) < 0.85: return false
		last = q
	return true

# The camp's own things by their size: the plane's reach round them, which
# `_blocked` adds, covers half the places by the fire.
func _in_the_way(q: Vector3) -> bool:
	if q.distance_to(fire) > 12.0: return game._blocked(q+Vector3.UP)
	var at: Vector2 = Vector2(q.x,q.z)-stops.CAMP
	var board := (at-TABLE).rotated(TABLE_TURN)
	return at.distance_to(TENT) < 4.2 or at.distance_to(FIRE) < 1.9 or (absf(board.x) < 2.0 and absf(board.y) < 1.6)

func _walk(g: Guest, dt: float) -> void:
	var who := g.who
	var left := g.spot-who.position
	left.y = 0.0
	var metres := left.length()
	if metres > 0.02:
		var speed := clampf(metres*1.8,1.2,JOG)
		var pace := minf(speed*dt,metres)
		who.position = _on_ground(who.position+left/metres*pace)
		who.stride += pace*(2.65 if speed > 3.0 else 4.4)
		who.travel = atan2(left.x,left.z)
		who.running = move_toward(who.running,minf(speed/3.1,1.0),dt*6.0)
		return
	who.position = g.spot
	who.running = move_toward(who.running,0.0,dt*6.0)
	if who.running == 0.0:
		g.coming = false
		_strolls(who,true)
