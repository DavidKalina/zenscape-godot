extends Node
## The evening at the camp, once: every challenge done and the plane stood
## still near the fire. The clock eases on to sundown, the fire is built up,
## everyone cheers, and one photo of them all with the plane goes in the
## scrapbook (Challenges.EVENING). The pilot keeps the stick and the camera
## throughout. Taking off before the photo leaves it for another landing.
const Challenges = preload("res://scripts/endless/world/nahanni/challenges.gd")
const Guests = preload("res://scripts/endless/world/nahanni/camp_guests.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const Album = preload("res://scripts/endless/scrapbook.gd")
const FlybyPrint = preload("res://scripts/endless/world/nahanni/flyby_print.gd")
## Metres from the fire that count as landing by the camp.
const NEAR := 90.0
## The sun's height on its ring to stop at (day_cycle.gd): low and gold, with
## the plane still lit for the photo. It goes on down from there.
const SUNDOWN := 0.09
## Seconds of the cycle past SUNDOWN that are still the same evening.
const NIGHT := 235.0
## The evening's moments, in seconds from its start.
const DUSK := 12.0
const SCOUT := 9.5
const LOOK_UP := 11.4
const CHEER := 12.8
const SHUTTER := 13.65
const KEEP := 1.0
const PHOTO := Vector2i(1024,512)
const WHO := "Everyone"
const CAPTION := "Evening at the camp"

var stops: Node3D
var game: Node3D
var guests: Guests
## Seconds into the evening, < 0 when there is none.
var age := -1.0
var _stood := 0.0
var _from := 0.0
var _gap := 0.0
var _dusk := -1.0
var _length := DUSK
var _cheers: Array[Person] = []
var _lens: Transform3D
var _fov := 40.0
var _best := 0.0
var _turn := -150
var _source: SubViewport
var _camera: Camera3D
var _drawn := false
var _shot: FlybyPrint
var _wait := -1.0
var _blaze := 0.0

func setup(host: Node3D, company: Guests) -> void:
	stops = host
	game = host.game
	guests = company

## The photo's card is up: the only one shown on the ground.
func handing() -> bool:
	return stops._print.showing() and stops._print._stunt == CAPTION

func step(dt: float, flying: bool) -> void:
	_ease_clock(dt)
	_tend(dt)
	if _shot != null:
		_wait -= dt
		if _wait <= 0.0: _hand_over()
	var near: float = game.plane.position.distance_to(guests.fire)
	var stood: bool = not flying and not game.hand_landing.jumping() and game.plane.speed < 1.0
	if age < 0.0:
		_stood = _stood+dt if stood and near < NEAR and game.stage == null and game.overlay == null else 0.0
		if _stood > 0.7 and _shot == null and Challenges.all_done(game.book) and not Challenges.done(game.book,Challenges.EVENING): _begin()
		return
	if flying or near > NEAR+60.0:
		stop()
		return
	var was := age
	age += dt
	if age < LOOK_UP: guests.call_in()
	if age >= SCOUT and _turn <= 150:
		_look_from(_turn)
		_turn += 15
	if was < LOOK_UP and age >= LOOK_UP: _set_up_lens()
	if was < CHEER and age >= CHEER: _cheers = guests.company()
	if not _cheers.is_empty(): _cheer()
	if was < SHUTTER and age >= SHUTTER: _press()
	if age >= SHUTTER and _drawn and _shot == null: _develop()

func _begin() -> void:
	age = 0.0
	_best = 0.0
	_turn = -150
	# The landing's card would stand over the camp until takeoff.
	game.summary.shown = false
	var cycle = game.look.cycle if game.look != null else null
	if cycle != null:
		var goal: float = cycle.share_of(cycle.ring_phase(SUNDOWN,false))*cycle.length
		cycle.follow(game.look.land_phase())
		_from = cycle.t
		_gap = fposmod(goal-_from,cycle.length)
		# Already evening, or night: leave it be.
		if _gap < cycle.length*(1.0-NIGHT/900.0):
			_dusk = 0.0
			_length = lerpf(5.0,DUSK,smoothstep(0.0,0.3,_gap/cycle.length))
	var first := guests.company()
	first.sort_custom(func(a: Person, b: Person) -> bool:
		return a.home.distance_squared_to(game.plane.position) < b.home.distance_squared_to(game.plane.position))
	for i in mini(3,first.size()): first[i].raise_arm()

## No evening (any more). What was begun of the dusk still comes.
func stop() -> void:
	age = -1.0
	_stood = 0.0
	guests.regard = Vector3.INF
	_cheers.clear()
	_drawn = false
	if _source != null: _source.render_target_update_mode = SubViewport.UPDATE_DISABLED

# The day's own clock, moved on by hand. The pilot's own key (T) wins.
func _ease_clock(dt: float) -> void:
	if _dusk < 0.0: return
	var cycle = game.look.cycle
	if cycle._skip >= 0.0:
		_dusk = -1.0
		return
	if cycle.held: return
	_dusk = minf(_dusk+dt,_length)
	var u := _dusk/_length
	var was: float = cycle.t
	cycle.t = fposmod(_from+_gap*u*u*u*(u*(u*6.0-15.0)+10.0),cycle.length)
	if cycle.t < was-1.0: cycle.day += 1
	game.look.celestial.phase = cycle.phase()
	if u >= 1.0: _dusk = -1.0

# Logs on for the evening, and for any night after it.
func _tend(dt: float) -> void:
	var flame = stops.camp.flame
	var built: bool = (age > 4.0 or Challenges.done(game.book,Challenges.EVENING)) and flame.night > 0.25
	_blaze = move_toward(_blaze,1.0 if built else 0.0,dt/6.0)
	flame.burn = 1.0+0.55*smoothstep(0.0,1.0,_blaze)

func _cheer() -> void:
	for i in range(_cheers.size()-1,-1,-1):
		var who := _cheers[i]
		var turn := posmod(who.label.hash(),7)
		if age < CHEER+0.07*turn: continue
		_cheers.remove_at(i)
		if who.reacting(): continue
		# A few are heard; the rest cheer along.
		if turn < 2: who.celebrate(false)
		else:
			who.salute_time = -1.0
			who.nod = -1.0
			who.ovation = 4.46

func _set_up_lens() -> void:
	if _best <= 0.0: return
	guests.regard = _lens.origin
	if DisplayServer.get_name() == "headless": return
	if _source == null:
		_source = SubViewport.new()
		_source.size = PHOTO
		add_child(_source)
		_camera = Camera3D.new()
		_source.add_child(_camera)
		_camera.current = true
	_camera.far = game.camera.far
	_camera.global_transform = _lens
	_camera.fov = _fov
	# The first draw of a new view is a slow one. Not at the shutter.
	_source.render_target_update_mode = SubViewport.UPDATE_ONCE

func _press() -> void:
	_drawn = false
	if DisplayServer.get_name() == "headless":
		_done()
		return
	if _source == null: return
	# The plane may have rolled on since.
	var view := _fit(_lens.origin,_subjects(guests.company()))
	if not view.is_empty():
		_camera.fov = clampf(view.fov,4.0,60.0)
		_lens.basis = view.basis
	_camera.global_transform = _lens
	_source.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.frame_post_draw.connect(func() -> void: _drawn = true,CONNECT_ONE_SHOT)

func _develop() -> void:
	_drawn = false
	_shot = FlybyPrint.new(_source.get_texture())
	_wait = KEEP

func _hand_over() -> void:
	var shot := _shot
	_shot = null
	shot.finish(true)
	if shot.image == null or shot.image.is_empty(): return
	Album.open().add(shot.image,WHO,CAPTION,shot.png,Challenges.EVENING)
	stops._print.show_photo(shot.image,WHO,CAPTION)
	_done()

func _done() -> void:
	Challenges.finish(game.book,Challenges.EVENING)
	guests.regard = Vector3.INF
	if _source != null: _source.queue_free()
	_source = null

func _exit_tree() -> void:
	if _shot != null: _shot.finish(false)
	_shot = null

## Looks for where to stand for a photo of everyone and the plane, one way
## round the fire each call. A long lens from well back draws the two
## together when the plane has stopped some way off.
func _look_from(turn: int) -> void:
	var folk := guests.company()
	var plane := _plane_at()
	var points := _subjects(folk)
	var way := plane-guests.fire
	way.y = 0.0
	way = way.normalized() if way.length() > 1.0 else Vector3.LEFT
	var out := way.rotated(Vector3.UP,deg_to_rad(turn))
	for metres: float in [14.0,20.0,28.0,40.0,56.0,78.0,105.0]:
		var foot := guests.fire+out*metres
		var land: float = game.field.height(foot.x,foot.z)
		if game.water_at(foot,land) > land: continue
		for tall: float in [3.0,5.0,8.0]:
			var eye := Vector3(foot.x,maxf(land,guests.fire.y)+tall,foot.z)
			if eye.distance_to(plane) < 8.0 or game._blocked(eye): continue
			var view := _fit(eye,points)
			if view.is_empty() or view.fov > 50.0: continue
			var lens: float = 2.0*tan(deg_to_rad(view.fov)*0.5)
			# Their share of the picture's height, and the wings' of its width.
			var people: float = 2.2/(eye.distance_to(guests.fire)*lens)
			var wings: float = 1.4*game.ground_scale.ground_size()/(eye.distance_to(plane)*lens*2.0)
			# The plane in front of them or behind, not off in the other corner.
			var across: Vector3 = (plane-eye)*view.basis
			var aside := absf(across.x/across.z)/lens
			var score := minf(people/0.3,1.0)*minf(wings/0.16,1.0)*(0.8+0.2*out.dot(way))*(1.0-0.75*smoothstep(0.15,0.8,aside))
			if score <= _best: continue
			var seen := 0
			for who in folk: seen += int(_shows(eye,who,folk,plane))
			score *= pow(seen/maxf(folk.size(),1.0),2.0)
			if not _sees(eye,plane+Vector3.UP*1.2): score *= 0.2
			if score <= _best: continue
			_best = score
			_lens = Transform3D(view.basis,eye)
			_fov = view.fov

func _plane_at() -> Vector3:
	return game.plane_figure.global_position

func _subjects(folk: Array[Person]) -> PackedVector3Array:
	var plane := _plane_at()
	var wing: Vector3 = game.plane_figure.global_basis.x.normalized()*0.7*game.ground_scale.ground_size()
	var points := PackedVector3Array([plane+wing,plane-wing,plane+Vector3.UP*2.0,guests.tent+Vector3.UP*4.2])
	for side in 4: points.append(guests.tent+Vector3.RIGHT.rotated(Vector3.UP,side*PI*0.5)*3.4)
	for who in folk:
		points.append(who.home)
		points.append(who.home+Vector3.UP*3.0)
	return points

func _fit(eye: Vector3, points: PackedVector3Array) -> Dictionary:
	var turned := Basis.looking_at(guests.fire-eye)
	var half := Vector2.ZERO
	for i in 3:
		var low := Vector2.INF
		var high := -Vector2.INF
		for point in points:
			var q: Vector3 = (point-eye)*turned
			if q.z > -2.0: return {}
			var flat := Vector2(q.x,q.y)/-q.z
			low = low.min(flat)
			high = high.max(flat)
		half = (high-low)*0.5
		var middle := (low+high)*0.5
		if i < 2: turned = Basis.looking_at(turned*Vector3(middle.x,middle.y,-1.0))
	return {"basis":turned,"fov":rad_to_deg(2.0*atan(maxf(half.y*1.25,half.x*0.5*1.12)))}

## Whether a face shows past the hills, the plane and everyone nearer.
func _shows(eye: Vector3, who: Person, folk: Array[Person], plane: Vector3) -> bool:
	var face := who.home+Vector3.UP*1.75
	if not _sees(eye,face): return false
	var far := eye.distance_to(face)
	if _beside(eye,face,plane+Vector3.UP,1.3,1.2) and eye.distance_to(plane) < far: return false
	for other in folk:
		if other != who and eye.distance_to(other.home) < far and _beside(eye,face,other.home+Vector3.UP*1.1,0.42,1.0): return false
	return true

# `thing`, this wide and tall about its middle, covers the line to `face`.
func _beside(eye: Vector3, face: Vector3, thing: Vector3, wide: float, tall: float) -> bool:
	var u := (thing-eye).length()/maxf((face-eye).length(),0.1)
	var off := eye.lerp(face,u)-thing
	return Vector2(off.x,off.z).length() < wide and absf(off.y) < tall

func _sees(eye: Vector3, at: Vector3) -> bool:
	for i in range(1,10):
		var q := eye.lerp(at,i/10.0)
		if game.field.height(q.x,q.z) > q.y-0.1: return false
		var near := q.distance_to(guests.fire) < 12.0
		if near and Vector2(q.x-guests.tent.x,q.z-guests.tent.z).length() < 3.6 and q.y < guests.tent.y+3.4: return false
		if not near and game._blocked(q): return false
	return true
