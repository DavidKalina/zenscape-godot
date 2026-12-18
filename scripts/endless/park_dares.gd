extends RefCounted
## Single-pass requests on the Western Isles. Only the photographer
## holding the rolling lens can award a print.
const Person = preload("res://scripts/endless/park_person.gd")
const Moves = preload("res://scripts/endless/line_moves.gd")
const Dip = preload("res://scripts/endless/skim_pass.gd")
const RUINS := [
	# Placed handle, local perch, sitter, symbol, print caption, coat.
	["park/north_lancets",Vector3(-13.2,130.8,2.8),"the bell ringer","knife","knife through the lancet",Color("a54338")],
	["park/cape_stair",Vector3(-3.12,86.44,-5.35),"the lookout","flyby","cape flyby",Color("218f90")],
	["park/drowned_piers",Vector3(-2.25,-8.29,-0.82),"the stonecarver","arch","drowned arch",Color("cc8433")],
]
const ROLL: Array[String] = ["roll"]
const GRASS: Array[String] = ["grass"]
const RANGE := 145.0
var captions: Dictionary[Person,String] = {}
var _pending_ruins: Array = []
var _active: Person
var _dip := Dip.new()
var _last := Vector3.INF
var _pass := Vector3.INF
var _side := 0.0

func setup(park, open_isles: bool) -> void:
	# A broad strip west of the piers lets either end of the meadow be the approach.
	add(park,park._person("the watcher",Vector2(2467,2560),GRASS,Color("bf5832")),"Fold skim",2.0)
	var spans: Dictionary = park.game.isle_bridges.spans
	invite(park,spans.west.keeper,"bridge","West Bridge underpass")
	invite(park,spans.saddle.keeper,"flyby","Saddle flyby")
	if park.game.sky_line != null:
		invite(park,park.game.sky_line.rider,"roll","balloon roll")
	if not open_isles: return
	_pending_ruins = RUINS.duplicate()
	add(park,park._person("the kite watcher",Vector2(1145,1845),ROLL),"islet roll")
	add(park,park._person("the naturalist",Vector2(1510,2195),GRASS,Color("d25435")),"meadow skim",5.0)
	add(park,park._person("the rambler",Vector2(1810,2400),GRASS,Color("e59b39")),"ridge skim")

# These people are already posed by their bridge, pier or balloon.
func invite(park, who: Person, glyph: String, caption: String) -> void:
	who.ask.assign([glyph])
	add(park,who,caption)

func add(park, who: Person, caption: String, gap := Dip.GAP) -> void:
	who.skim_gap = gap
	captions[who] = caption
	park.photographers.append(who)

func reset() -> void:
	for who in captions: who.done = 0
	_clear()

func _clear() -> void:
	_active = null
	_last = Vector3.INF
	_pass = Vector3.INF
	_dip.reset()

func step(park, dt: float, events: Dictionary, move: Dictionary) -> void:
	var game = park.game
	var p: Vector3 = game.plane.position
	for i in range(_pending_ruins.size()-1,-1,-1):
		var site: Array = _pending_ruins[i]
		var ruin: Node3D = game.placed.node_of(site[0])
		if ruin == null or not ruin.has_meta("solid"): continue
		var ask: Array[String] = [site[3]]
		var who: Person = park._person_at(site[2],ruin.to_global(site[1]),ask,site[5])
		add(park,who,site[4])
		_pending_ruins.remove_at(i)
	for person in captions:
		if person.done > 0 and p.distance_to(person.home) > park.window.REARM: person.done = 0
	var who: Person = park._watched
	if _active != null and who != _active: _clear()
	if who == null or not captions.has(who): return
	var skim := who.ask[0] in ["grass","water"]
	var distance := who.home.distance_to(p)
	if who.done > 0 or park._take_for != null or not game.hand_landing.flying() \
			or distance > (park.window.MEET_FAR if skim or who.ask[0] == "bridge" else RANGE) \
			or events.has("crash") or events.has("scrape") \
			or not game.plane.contact.is_empty() or game.plane.skimming:
		_clear()
		return
	_active = who
	var was := _last
	_last = p
	var at := Vector3.INF
	match who.ask[0]:
		"grass","water":
			var surface := "land" if who.ask[0] == "grass" else "water"
			if _dip.step(game,dt,events,surface,who.skim_gap,distance < RANGE):
				at = _dip.at
				who.stunt = "%s · %.2f m" % [captions[who],_dip.closest]
		"roll":
			if move.get("of","") == "barrel roll": at = p
		"bridge":
			if was.is_finite() and game.isle_bridges.passed("west",was,p): at = p
		"pier":
			if was.is_finite() and game.coast.pier.passed(was,p): at = p
		"flyby":
			if not was.is_finite(): return
			var eye := who.home+Vector3.UP*1.65
			var near := Geometry3D.get_closest_point_to_segment(eye,was,p)
			if near.distance_to(eye) < minf(18.0,_pass.distance_to(eye)) \
					and game.plane.speed > 23.0 and park._clear(eye,near):
				_pass = near
			if _pass.is_finite() and p.distance_to(eye) > 18.0: at = _pass
		"arch","knife":
			at = _opening(game,was,p,who.ask[0] == "knife")
	if not at.is_finite(): return
	if not skim: who.stunt = captions[who]
	who.done = 1
	who.celebrate(true)
	park._snap(who,at)
	_clear()

# The two openings have different bearings. Allow entry from either face,
# check the bank at the window and wait for the tail to clear the masonry.
func _opening(game, was: Vector3, p: Vector3, knife: bool) -> Vector3:
	var ruin: Node3D = game.placed.node_of("park/north_lancets" if knife else "park/drowned_piers")
	if ruin == null or not ruin.has_meta("solid") or not was.is_finite(): return Vector3.INF
	var inv := Basis(Vector3.UP,deg_to_rad(-12.0 if knife else -70.0))
	var a := inv*ruin.to_local(was)
	var b := inv*ruin.to_local(p)
	if (a.z < 0.0) != (b.z < 0.0):
		var t := a.z/(a.z-b.z)
		var q := a.lerp(b,t)
		_pass = Vector3.INF
		if absf(q.x) > 11.5: return Vector3.INF
		if knife:
			var roll := absf(Moves.roll_of(game.plane))
			if q.y < 101.4 or q.y > 123.0 or roll <= Moves.KNIFE or roll > Moves.INVERTED: return Vector3.INF
		elif q.y < -41.0 or q.y > -14.5: return Vector3.INF
		_pass = was.lerp(p,t)
		_side = signf(a.z)
	if _pass.is_finite() and b.z*_side < -7.0: return _pass
	return Vector3.INF
