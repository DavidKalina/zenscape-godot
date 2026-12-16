extends RefCounted
## Crossings are swept between successive flight samples. A roll counts
## only if both button-down and recovery come after the preceding opening.
const Rock = preload("res://scripts/endless/world/stunt_park/southern_arch.gd")
const Fish = preload("res://scripts/endless/windfish.gd")
const Chart = preload("res://scripts/endless/ui/isle_invitations.gd")

enum Pass { WAIT, ENTER, CLEAR, MISS }
var _rolling := false
var _started := false
var _in_fish := false

func reset() -> void:
	_started = false
	_rolling = false
	_in_fish = false

func _cross(game: Node, m: Dictionary, was: Vector3, p: Vector3) -> Pass:
	var f: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,-deg_to_rad(m.way))
	# The gate plane of a bridge follows its actual footings.
	if m.kind == "bridge":
		if (p-was).dot(f) > 0 and game.isle_bridges.passed(m.id,was,p): return Pass.CLEAR
		return Pass.WAIT
	var right := f.cross(Vector3.UP)
	var before: float = (was-m.at).dot(f)
	var after: float = (p-m.at).dot(f)
	if m.kind == "bounce":
		if game.sky_line.struck == m.at: return Pass.CLEAR
		return Pass.MISS if after > 25 else Pass.WAIT
	if m.kind == "koi" and _in_fish:
		var off := Vector2((p-m.at).dot(right),p.y-m.at.y)
		var limit := lerpf(25,14,smoothstep(0,Fish.LENGTH,after))
		if after < before or off.length() > limit: return Pass.MISS
		return Pass.CLEAR if after >= Fish.LENGTH else Pass.WAIT
	if before >= 0 or after < 0: return Pass.WAIT
	var q: Vector3 = was.lerp(p,before/(before-after))-m.at
	var x := q.dot(right)
	var clear := false
	match m.kind:
		"arch":
			if m.get("reverse",false): x = -x
			var roof := Rock.soffit(x/(1.44 if m.get("wide",false) else 1.0))
			clear = q.y > 0 and q.y < roof*(1.55 if m.get("tall",false) else 1.0)
		"koi":
			if Vector2(x/Fish.MOUTH,q.y/16.0).length() <= 1.0: return Pass.ENTER
		"under","posts","over":
			var half := float(m.get("half",26))
			var h := float(m.get("height",32))
			var rope: float = h*(1.0+3.0/16.0*pow(x/half,2))
			clear = absf(x) < half
			if m.kind == "over": clear = clear and q.y > rope and q.y < h+42.0
			elif m.kind == "under": clear = clear and q.y > 0 and q.y < rope
			else: clear = clear and q.y > 0 and q.y < h*1.31
		"gate":
			clear = absf(x) < float(m.half) and q.y > 0 and q.y < float(m.height)
	return Pass.CLEAR if clear else Pass.MISS

func step(air: RefCounted, game: Node, was: Vector3, p: Vector3) -> int:
	var crews = game.park_people.crews
	if air.route < 0:
		for i: int in crews.starters:
			var first: Dictionary = Chart.ITEMS[i].moves[0]
			if p.distance_squared_to(first.at) > 165.0*165.0: continue
			var pass_type := _cross(game,first,was,p)
			if pass_type not in [Pass.CLEAR,Pass.ENTER]: continue
			air.reset()
			air.route = i
			air.done = 1 if pass_type == Pass.CLEAR else 0
			_in_fish = pass_type == Pass.ENTER
			_rolling = game.plane.rolling
			crews.starters[i].wave_back()
			break
		return -1
	var i: int = air.route
	var item: Dictionary = Chart.ITEMS[i]
	var m: Dictionary = item.moves[air.done]
	var prior: Vector3 = item.moves[maxi(0,air.done-1)].at
	var result := Pass.WAIT
	if m.kind == "land":
		if game.hand_landing.can_exit() and Vector2(p.x,p.z).distance_to(item.camp) < 90.0:
			result = Pass.CLEAR
		elif p.distance_to(Geometry3D.get_closest_point_to_segment(p,prior,m.at)) > 180.0:
			result = Pass.MISS
	elif not game.hand_landing.flying():
		# A stop in the middle of a flight leaves the exit open until
		# takeoff. A touchdown elsewhere interrupts an airborne run.
		if air.done == 0 or item.moves[air.done-1].kind != "land" or p.distance_to(prior) > 180: air.reset()
		return -1
	elif m.kind == "roll":
		var rolling: bool = game.plane.rolling
		if p.distance_to(m.at) > float(m.get("radius",340)): result = Pass.MISS
		elif rolling and not _rolling: _started = true
		elif _started and not rolling: result = Pass.CLEAR
	else:
		result = _cross(game,m,was,p)
		var closest := prior if prior == m.at else Geometry3D.get_closest_point_to_segment(p,prior,m.at)
		if p.distance_to(closest) > float(m.get("leeway",235)): result = Pass.MISS
	_rolling = game.plane.rolling
	match result:
		Pass.MISS:
			air.report(i,"Missed it. Circle back to the start.")
		Pass.ENTER:
			_in_fish = true
		Pass.CLEAR:
			_in_fish = false
			_started = false
			air.done += 1
			if air.done == item.moves.size(): return air._finish(game)
			crews.lenses[i].raise_arm()
	return -1
