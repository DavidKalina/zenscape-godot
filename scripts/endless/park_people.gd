extends Node3D
## Western Isles photographers. Three wait for a landing. The others send
## photos in flight. All share the same rolling lens and portrait window.
## Hooks for the photo lane, both optional:
## - `photographer` (stunt_photo.gd): watch(eye) while the plane is near a
##   person who could earn a photo, unwatch() when it leaves, snap(at) the
##   moment a stunt lands, take() a second later (kept per person).
## - `on_handover` (and the `handed` signal): (who, stunt) at the hand-over;
##   `image_of(who)` is the photo taken for it, or null.
const Runs = preload("res://scripts/endless/isle_runs.gd")
const Card = preload("res://scripts/endless/ui/isle_request_card.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Beacon = preload("res://scripts/endless/park_signal.gd")
const Camp = preload("res://scripts/endless/lake_camp.gd")
const StuntPhoto = preload("res://scripts/endless/stunt_photo.gd")
const Paint = preload("res://scripts/endless/park_paint.gd")
const Handover = preload("res://scripts/endless/photo_handover.gd")
const Album = preload("res://scripts/endless/scrapbook.gd")
const LayoutOverrides = preload("res://scripts/layout_overrides.gd")

signal handed(who: String, stunt: String)

## The camp's middle on the meadow lawn's level top (about 17 m), north of
## its drop to the beach; the camper stands by its fire. A level strip runs
## east-west just south of it along z 6085.
const CAMP := Vector2(2050,6100)
## North of the Fold's exit gate, looking back down the three gates, beside
## the flat valley floor the plane lands on heading north.
const WATCHER := Vector2(2514,2342)
## Inside the Broken Crown's ring, on its level lawn.
const CROWD := Vector2(1672,1246)
const CLOISTER := "park/ledge_cloister"
## The Fold's gates (placed.gd), in the order flown: northbound. Each is a
## handle, x, z, heading, its opening across in the gate's own x, and how
## high over its foot a pass still counts as through (under its stone, not
## over it: the hairpin's two arches stand ~30 m, the piers ~23 m, the exit
## posts' cross-piece starts at ~15 m; measured from their meshes).
const GATES := [
	["park/fold_span",2510.0,2630.0,12.0,Vector2(-14,38),28.0],
	["park/fold_piers",2485.0,2515.0,12.0,Vector2(-14,14),23.0],
	["park/fold_exit",2465.0,2420.0,12.0,Vector2(-14,14),15.0],
]
## Posed (and drawn) within this; past it a person costs a distance check.
const POSE_RANGE := 700.0
## A request is answered by a move within this of the person.
const ASK_RANGE := 600.0
## The crowd reacts to moves within this of them.
const REACT_RANGE := 280.0
## The Broken Crown (placed.gd) and its gate (hill_fort.gd: GATE_X, the
## opening's half width to the uprights and the hole's radius, SPRING).
const CROWN := Vector2(1650.0,1230.0)
const CROWN_GATE_X := -96.0
const CROWN_HOLE := Vector2(12.0,13.95)
const CROWN_SPRING := 10.0
## A plain pass within this (flat m) of the onlooker and under CROWD_LOW m
## over them gets one arm up; again only after leaving past CROWD_AWAY.
const CROWD_PASS := 110.0
const CROWD_LOW := 60.0
const CROWD_AWAY := 300.0
## How often sight is checked, and how long a sighting lasts (s): as long
## as the photo looks back (stunt_photo.gd WINDOW).
const SIGHT_RATE := 10.0
const SIGHT_WINDOW := 3.0
## The photographer watches within this: past ASK_RANGE, so any stunt that is
## answered was also seen.
const WATCH_RANGE := 640.0
## Landed and stopped within this (flat m) of a person, the photo is handed over.
const REACH := 90.0
## Under this speed (m/s) on the ground counts as stopped.
const STOPPED := 1.2
## The chain clears when the plane is this far from the gates' middle for LEAVE s.
const FOLD_AREA := 700.0
## A step longer than this (m) in one frame is a jump (a launch, the
## respawn after a crash), not flight: no gate is crossed on it.
const JUMP := 30.0
const LEAVE := 2.5

var game: Node3D
var camper: Person
var watcher: Person
var gate_spotter: Person
var crowd: Person
var caretaker: Person
var people: Array[Person] = []
var photographers: Array[Person] = []
var air := Runs.new()
var audience := preload("res://scripts/endless/park_audience.gd").new()
var crews := preload("res://scripts/endless/isle_crews.gd").new()
const Progress = preload("res://scripts/endless/ui/isle_progress.gd")
var progress: Progress
var card: Card
var _take_route := -1
var _tail_exit := -1
var _tail_time := 0.0
var camp := Camp.new()
var window := preload("res://scripts/endless/park_portrait.gd").new()
var visit := preload("res://scripts/endless/park_visit.gd").new()
var photographer: Object = null
var on_handover: Callable
var _gates: Array[Transform3D] = []
var _gate_span: Array[Vector2] = []
var _gate_top: Array[float] = []
var _fold_middle := Vector3.ZERO
var _last := Vector3.INF
var _away := 0.0
var _watched: Person = null
## Per person: {image, stunt}.
var _images := {}
var _print: Control
var _take_in := -1.0
var _take_for: Person = null
var _crowd_grade := -1
var _was_rolling := false
var _roll_scored := false
## Per person: the clock when the plane was last in their sight.
var _seen_at := {}
var _sight_clock := 0.0
var _sight_next := 0.0
## The last move heard (for checks).
var last_move := {}
var _crowd_gate := Transform3D()
var _crowd_last := Vector3.INF
## A plain pass already answered on this visit (re-armed past CROWD_AWAY).
var _crowd_passed := false

func setup(host: Node3D) -> void:
	game = host
	var field = game.field
	add_child(camp)
	camp.setup_island(field,CAMP)
	camper = _person("the camper",CAMP+Vector2(4,7),["roll"])
	camper.avoid = Vector3(CAMP.x,camper.home.y+1.5,CAMP.y)
	watcher = _person("the watcher",WATCHER,["arch","arch","arch","roll"])
	# The photographer stands beyond the third gate. Their friend on
	# the approach can show the sequence before the first opening.
	gate_spotter = _person("the gate spotter",Vector2(2485,2656),watcher.ask)
	crowd = _person("the onlooker",CROWD,["fort"])
	for g: Array in GATES:
		var at := Vector3(float(g[1]),0.0,float(g[2]))
		at.y = float(field.height(at.x,at.z))
		var xf := LayoutOverrides.xform(str(g[0]),Transform3D(Basis(Vector3.UP,deg_to_rad(float(g[3]))),at))
		xf.origin.y = float(field.height(xf.origin.x,xf.origin.z))
		_gates.append(xf)
		_gate_span.append(g[4])
		_gate_top.append(float(g[5]))
		_fold_middle += xf.origin/GATES.size()
	_signals()
	add_child(window)
	photographers.assign([crowd,watcher,camper,gate_spotter])
	if game.sky_line != null:
		photographers.append(game.sky_line.rider)
		photographers.append(game.sky_line.spotter)
	photographers.append(game.isle_bridges.spans.split.keeper)
	add_child(crews)
	crews.setup(self,Runs.Chart.ITEMS)
	# Friends without a request can join in, too.
	for span: Dictionary in game.isle_bridges.spans.values():
		if span.keeper not in photographers: photographers.append(span.keeper)
	if game.sky_line != null:
		for rider in game.sky_line.get_children():
			if rider is Person and rider not in photographers: photographers.append(rider)
	# Keep the numbered route guide available for authoring flights.
	if "--park-guide" in preload("res://scripts/launch_args.gd").user_args():
		card = Card.new()
		var layer: Node = game.pause_menu.get_parent() if game.pause_menu != null else self
		layer.add_child(card)
	elif game.pause_menu != null:
		progress = Progress.new()
		game.pause_menu.get_parent().add_child(progress)
	var lens := StuntPhoto.new()
	lens.setup(host)
	add_child(lens)
	photographer = lens

func _person(who: String, at: Vector2, wants: Array[String]) -> Person:
	return _person_at(who,Vector3(at.x,float(game.field.height(at.x,at.y)),at.y),wants)

func _person_at(who: String, at: Vector3, wants: Array[String]) -> Person:
	var p := Person.new()
	add_child(p)
	p.setup_person(who,at,wants)
	p.hide()
	people.append(p)
	return p

# The wall and the opening share the placed site's frame. Wait until its
# masonry is solid before showing anyone on the coping.
func _cloister(p: Vector3, move: Dictionary) -> void:
	var ruin: Node3D = game.placed.node_of(CLOISTER)
	if ruin == null or not ruin.has_meta("solid"): return
	if caretaker == null:
		caretaker = _person_at("the caretaker",ruin.to_global(Vector3(27.7,16.65,18.0)),["arch"])
		photographers.append(caretaker)
	if caretaker.home.distance_to(p) > window.REARM:
		caretaker.done = 0
		return
	if caretaker.done > 0 or _watched != caretaker or _take_for != null: return
	if move.get("of",move.get("kind","")) != "thread" or not move.get("under",false): return
	# The thread reports its entry point after the plane has cleared the arch.
	# Either direction works. Exclude the higher ribs on the ridge.
	var entry := ruin.to_local(move.at)
	if absf(entry.x) > 9.0 or absf(entry.z) > 12.0 or entry.y > 42.0: return
	caretaker.done = 1
	caretaker.celebrate(true)
	_snap(caretaker,move.at)

func _signals() -> void:
	var sun := Vector3(0.6,0.5,-0.2)
	if game.look != null and game.look.sun != null: sun = game.look.sun.global_transform.basis.z
	var wind: Vector2 = game.look.wind_direction if game.look != null else Vector2.RIGHT
	var drift := wind.normalized()*0.32
	# The camper's fire: grey wood smoke.
	var fire := Vector3(CAMP.x+8.0,0.0,CAMP.y+1.0)
	fire.y = float(game.field.height(fire.x,fire.z))
	var smoke := Beacon.smoke(Color(0.85,0.84,0.81),Color(0.4,0.42,0.47),105.0,8.0,drift*3.0,sun,0.76,72,Color(0,0,0,0),1.6)
	smoke.position = fire+Vector3.UP*1.5
	add_child(smoke)
	# The onlooker's flare: a tall column of rust-red smoke.
	var flare := Beacon.smoke(Color(0.98,0.56,0.33),Color(0.56,0.30,0.27),150.0,9.0,drift*1.3,sun,0.72,56)
	var edge := crowd.home+Vector3(3.0,0.0,-27.0)
	edge.y = game.field.height(edge.x,edge.z)
	flare.position = edge+Vector3.UP*0.3
	add_child(flare)

## The photo taken for `who`'s stunt, or null.
func image_of(who: String) -> Image:
	return _images[who].image if _images.has(who) else null

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		window.clear()
		if progress != null: progress.hide()
		if card != null: card.hide()

# Warm the patch before the window opens, and retain it through the
# delayed reaction even if the plane has flown on.
func prepare_grass() -> void:
	if game.grass == null: return
	var who := window.subject
	if who not in people:
		who = null
		var best := POSE_RANGE
		for person in people:
			var d := person.home.distance_to(game.plane.position)
			if d < best:
				best = d
				who = person
	game.grass.pin_preview(Vector2(who.home.x,who.home.z) if who != null else Vector2.INF)

# A new plane or a warp invalidates an approach, a roll under way and
# the lens history. Keep a finished print waiting on the ground.
func reset_flight() -> void:
	air.reset()
	_tail_exit = -1
	_last = Vector3.INF
	_crowd_last = Vector3.INF
	_was_rolling = false
	_roll_scored = false
	_seen_at.clear()
	if not watcher.photo: watcher.done = 0
	if caretaker != null: caretaker.done = 0
	if _take_route >= 0 or (_take_for != null and _take_for == caretaker):
		_take_for = null
		_take_in = -1.0
	_watch(null)
	window.reset_flight()
	visit.reset()
	for who in photographers:
		if who.camera != null: who.camera.reset()
	audience.reset(photographers)

func step(dt: float, events: Dictionary) -> void:
	var plane = game.plane
	var p: Vector3 = plane.position
	var flying: bool = game.hand_landing.flying()
	var daylight: float = game.look.celestial.daylight if game.look != null else 1.0
	camp.step(p,daylight,dt)
	for site in crews.camps: site.step(p,daylight,dt)
	if events.has("crash") or (_last != Vector3.INF and _last.distance_to(p) > JUMP):
		reset_flight()
	var route := air.step(dt,game,_last,events)
	if route >= 0:
		var item: Dictionary = Runs.Chart.ITEMS[route]
		if item.has("moves") and item.moves[-1].kind == "koi":
			# The last ribbons trail 47 m behind the scoring plane. Start
			# a fresh roll of film once the pilot flies out of the fabric.
			_tail_exit = route
			_tail_time = 0.0
			_watch(null)
		else:
			_snap(Runs.actor(game,route),p,route)
	if _tail_exit >= 0:
		_tail_time += dt
		var last: Dictionary = Runs.Chart.ITEMS[_tail_exit].moves[-1]
		var f := Vector3.FORWARD.rotated(Vector3.UP,-deg_to_rad(last.way))
		if (p-last.at).dot(f) > Runs.Fish.LENGTH+62 or _tail_time > 2.8:
			_snap(Runs.actor(game,_tail_exit),p,_tail_exit)
			_tail_exit = -1
	var m: Dictionary = events.get("near",{})
	m = _roll_flown(plane,p,flying,m)
	if not m.is_empty(): last_move = m
	_sight(dt,p)
	_chain(dt,p,flying,m)
	if flying:
		_cloister(p,m)
		m = _crowd_pass(p,m)
	if not m.is_empty() and flying:
		var of := str(m.get("of",""))
		if of == "barrel roll" and camper.done == 0 and not camper.photo and p.distance_to(camper.home) < ASK_RANGE and _saw(camper):
			_answered(camper,"barrel roll",p)
		_react(m,p)
	if not flying or events.has("lost") or events.has("crash"):
		if audience.excitement > 0.0: audience.reset(photographers)
	else:
		audience.step(dt,plane,m,photographers)
	if _take_in >= 0.0:
		_take_in -= dt
		if _take_in < 0.0 and photographer != null and _take_for != null:
			var image: Image = photographer.call("take")
			if _take_for == caretaker:
				if not give_photo(caretaker.label,"arch pass",image): caretaker.done = 0
			elif _take_route == -1:
				_keep(_take_for,image)
			elif give_photo(Runs.label(_take_route),Runs.caption(_take_route),image):
				air.report(_take_route,"Photo saved to your Scrapbook.",3.0,true)
			elif DisplayServer.get_name() != "headless":
				air.report(_take_route,"No clear shot. Try another pass.")
			_take_for = null
	var eye: Vector3 = game.camera.global_position
	var nearest: Person = null
	var nearest_d := INF
	var menu: bool = game.get("overlay") != null or game.get("stage") != null or game.binoculars_active()
	visit.step(dt,game,people)
	for who in people:
		var d := p.distance_to(who.home)
		if (who == camper or who == watcher or who == crowd or who == caretaker) and d < nearest_d:
			nearest_d = d
			nearest = who
		if d <= POSE_RANGE or who.busy():
			who.show()
			who.greeting = flying and d < Person.GREET_RANGE and not who.photo and not who.ask.is_empty() and who.done < who.ask.size()
			# Never sweep a restart or a warp through someone.
			if events.has("crash") or who.previous.origin.distance_to(game.plane_figure.global_position) > JUMP:
				who.reset_contact()
			if flying or who.spring > 0.0: who.check_contact(dt,game)
			else: who.fresh = true
			who.pose(dt,eye,p,bool(plane.rolling))
			if who == visit.person: visit.touch_wing(game.plane_figure)
			if who.cheer > 4.95 and who.cheer < who.finish and d < 400.0: game.sound.hear_applause()
		elif who.visible:
			who.calm()
			who.hide()
		if who.photo and game.hand_landing.on_ground() and float(plane.speed) < STOPPED and who.cheer < 0.0:
			var range_to_home := Vector2(p.x-who.home.x,p.z-who.home.z).length()
			if range_to_home >= REACH: continue
			# A slow rollout precedes the visit. Keep the old pickup for a
			# distant or obstructed stop, and if the pilot gets out early.
			if range_to_home < visit.RANGE and game.hand_landing.phase == game.hand_landing.ROLL: continue
			if who == visit.person and visit.showing() and visit.arrived < 0.6: continue
			_hand_over(who)
	if _tail_exit >= 0:
		_watch(Runs.actor(game,_tail_exit))
	elif air.route >= 0 and (air.route != Runs.BALLOON or air.done == 2):
		_watch(Runs.actor(game,air.route),air.eye(game))
	else:
		_watch(nearest if nearest_d < WATCH_RANGE else null)
	if _print != null: _print.visible = not menu and _print.showing()
	if card != null: card.step(dt,self,menu)
	elif progress != null: progress.step(dt,air,menu)
	window.step(dt,game,photographers,visit)
	prepare_grass()

## The roll button's roll, finished, counts as a barrel roll for the people
## even when the flight's own (line_moves `_barrel`) didn't score it: that
## one wants FAST_FROM of cruise, and a low run through the Fold without
## Boost comes out under it. Once per roll: not again if it was scored.
func _roll_flown(plane, p: Vector3, flying: bool, m: Dictionary) -> Dictionary:
	var rolling := bool(plane.rolling)
	if str(m.get("of","")) == "barrel roll": _roll_scored = true
	var done := _was_rolling and not rolling
	_was_rolling = rolling
	if not done: return m
	var scored := _roll_scored
	_roll_scored = false
	if scored or not flying or not m.is_empty(): return m
	return {"kind":"barrel roll","of":"barrel roll","band":"near","at":p,"under":false}

# The Fold's row: arch, arch, arch, roll. Each gate counts once and in turn;
# a gate out of turn or any other move doesn't break it. A roll before its
# turn, or leaving the Fold, quietly clears it.
func _chain(dt: float, p: Vector3, flying: bool, m: Dictionary) -> void:
	var was := _last
	_last = p
	if watcher.photo or watcher.cheer >= 0.0: return
	if p.distance_to(_fold_middle) > FOLD_AREA or not flying:
		_away += dt
		if _away > LEAVE: watcher.done = 0
		return
	_away = 0.0
	if was != Vector3.INF and was.distance_to(p) < JUMP and watcher.done < 3:
		var i := watcher.done
		var xf := _gates[i]
		var a := xf.affine_inverse()*was
		var b := xf.affine_inverse()*p
		if (a.z < 0.0) != (b.z < 0.0) and not is_equal_approx(a.z,b.z):
			var q := a.lerp(b,a.z/(a.z-b.z))
			var span := _gate_span[i]
			if q.x > span.x and q.x < span.y and q.y > -6.0 and q.y < _gate_top[i]:
				watcher.done += 1
				watcher.raise_arm()
	if not m.is_empty() and str(m.get("of","")) == "barrel roll":
		if watcher.done == 3 and (p.distance_to(watcher.home) > ASK_RANGE or not _saw(watcher)):
			pass # Too far for them to see, or out of sight: the row waits for another.
		elif watcher.done == 3:
			watcher.done = 4
			_answered(watcher,"three gates and a roll",p)
		elif watcher.done > 0:
			watcher.done = 0

## What the flight doesn't score but the onlooker sees: the plane through
## the Broken Crown's gate by them (a big one, as an arch pass), and a plain
## pass low over their lawn (a small one, once per visit).
func _crowd_pass(p: Vector3, m: Dictionary) -> Dictionary:
	var was := _crowd_last
	_crowd_last = p
	if _crowd_gate == Transform3D():
		var at := Vector3(CROWN.x,0.0,CROWN.y)
		var fort := LayoutOverrides.xform("park/broken_crown",Transform3D(Basis.IDENTITY,at))
		_crowd_gate = fort*Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(CROWN_GATE_X,0,0))
		_crowd_gate.origin.y = float(game.field.height(_crowd_gate.origin.x,_crowd_gate.origin.z))
	var flat := Vector2(p.x-crowd.home.x,p.z-crowd.home.z).length()
	if flat > CROWD_AWAY: _crowd_passed = false
	if was != Vector3.INF and was.distance_to(p) < JUMP and was.distance_to(_crowd_gate.origin) < 60.0:
		var a := _crowd_gate.affine_inverse()*was
		var b := _crowd_gate.affine_inverse()*p
		if (a.z < 0.0) != (b.z < 0.0) and not is_equal_approx(a.z,b.z):
			var q := a.lerp(b,a.z/(a.z-b.z))
			var hole := CROWN_HOLE.y*CROWN_HOLE.y-q.x*q.x
			if absf(q.x) < CROWN_HOLE.x and q.y > -6.0 and hole > 0.0 and q.y < CROWN_SPRING+sqrt(hole):
				_crowd_passed = true
				if m.is_empty() or _grade(m) < 2:
					return {"kind":"thread","of":"through the gate","band":"near","at":p,"under":true}
	if m.is_empty() and not _crowd_passed and flat < CROWD_PASS and p.y-crowd.home.y < CROWD_LOW:
		_crowd_passed = true
		return {"kind":"pass","of":"","band":"near","at":p,"under":false}
	if not m.is_empty() and m.get("at",p).distance_to(crowd.home) < REACT_RANGE: _crowd_passed = true
	return m

## Who can see the plane, checked SIGHT_RATE times a second for anyone
## within ASK_RANGE: the same test the photo makes (the land sampled along
## the line, then a ray for rock and ruins). A request is answered only if
## the plane was in sight in the last SIGHT_WINDOW s, so a stunt flown
## behind their hill isn't cheered and then taken back for want of a photo.
func _sight(dt: float, p: Vector3) -> void:
	_sight_clock += dt
	if _sight_clock < _sight_next: return
	_sight_next = _sight_clock+1.0/SIGHT_RATE
	for who: Person in [camper,watcher,crowd]:
		var eye := who.home+Vector3.UP*1.65
		if eye.distance_to(p) > ASK_RANGE: continue
		if _clear(eye,p): _seen_at[who.label] = _sight_clock

func _saw(who: Person) -> bool:
	return _sight_clock-float(_seen_at.get(who.label,-INF)) <= SIGHT_WINDOW

func _clear(eye: Vector3, p: Vector3) -> bool:
	for i in range(1,9):
		var q := eye.lerp(p,float(i)/9.0)
		if float(game.field.height(q.x,q.z)) > q.y+0.4: return false
	var world := get_world_3d()
	if world == null: return true
	var dir := (p-eye).normalized()
	var ray := PhysicsRayQueryParameters3D.create(eye+dir,p-dir*6.0)
	return world.direct_space_state.intersect_ray(ray).is_empty()

# The onlooker answers any move flown near, bigger for a better one.
func _react(m: Dictionary, p: Vector3) -> void:
	var at: Vector3 = m.get("at",p)
	if at.distance_to(crowd.home) > REACT_RANGE: return
	var grade := _grade(m)
	if grade == 0:
		crowd.raise_arm()
		return
	if grade == 1:
		crowd.wave_back()
	else:
		if crowd.cheer < 0.0: crowd.celebrate(not crowd.photo or grade > _crowd_grade)
	if not crowd.photo or grade >= _crowd_grade:
		_crowd_grade = grade
		crowd.photo = true
		crowd.stunt = _name(m)
		_snap(crowd,p)

## 0 small (a pass), 1 medium (close, or a named move), 2 big (razor close or
## under something).
static func _grade(m: Dictionary) -> int:
	var band := str(m.get("band",""))
	if band == "razor" or bool(m.get("under",false)): return 2
	if band == "close" or str(m.get("of","")) in ["barrel roll","loop","immelmann","balloon bounce"]: return 1
	return 0

static func _name(m: Dictionary) -> String:
	var of := str(m.get("of",""))
	var kind := str(m.get("kind",""))
	if kind == "thread": return "arch pass" if bool(m.get("under",false)) else "gap"
	if not of.is_empty(): return of
	match kind:
		"graze": return "close pass"
		"pull-out": return "pull-out"
	return kind

func _answered(who: Person, stunt: String, p: Vector3) -> void:
	who.done = who.ask.size()
	who.celebrate(true)
	who.photo = true
	who.stunt = stunt
	_snap(who,p)

func _snap(who: Person, p: Vector3, route := -1) -> void:
	who.ready_camera().snap()
	if photographer == null: return
	photographer.call("snap",p)
	_take_in = 1.0 if route < 0 else 0.4
	_take_for = who
	_take_route = route

# The photo came out, or it didn't (the plane was behind a hill all along):
# then they keep an earlier one if they have it, else they ask again.
func _keep(who: Person, image: Image) -> void:
	if image != null and not image.is_empty():
		_images[who.label] = {"image":image,"stunt":who.stunt}
	elif _images.has(who.label):
		who.stunt = _images[who.label].stunt
	elif DisplayServer.get_name() != "headless":
		who.photo = false
		# One more roll is enough for the watcher, not the whole row.
		who.done = 3 if who == watcher else 0
		if who == crowd: _crowd_grade = -1

func _watch(who: Person, eye := Vector3.INF) -> void:
	if who == _watched: return
	_watched = who
	if photographer == null: return
	if who == null: photographer.call("unwatch")
	else: photographer.call("watch",who.home+Vector3.UP*1.65 if eye == Vector3.INF else eye)

func _hand_over(who: Person) -> void:
	who.photo = false
	who.done = 0
	who.wave_back()
	if who == crowd: _crowd_grade = -1
	var image := image_of(who.label)
	_images.erase(who.label)
	if not give_photo(who.label,who.stunt,image) and DisplayServer.get_name() == "headless":
		# Keep the landing signal for headless flight checks without a lens.
		_handed(who.label,who.stunt)

## A completed flight can receive its print in the air or on the ground.
## A missing frame earns nothing. A second pass can always earn a new print.
func give_photo(label: String, stunt: String, image: Image) -> bool:
	if image == null or image.is_empty(): return false
	Album.open().add(image,label.capitalize(),stunt.capitalize())
	var skin := Paint.grant(game.book,label)
	if _print == null and game.pause_menu != null:
		_print = Handover.new()
		game.pause_menu.get_parent().add_child(_print)
	if _print != null: _print.show_photo(image,label.capitalize(),stunt.capitalize(),skin)
	_handed(label,stunt)
	return true

func _handed(label: String, stunt: String) -> void:
	handed.emit(label,stunt)
	if on_handover.is_valid(): on_handover.call(label,stunt)
