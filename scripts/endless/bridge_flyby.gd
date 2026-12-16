extends "res://scripts/endless/flyby_camera.gd"
## Arch threads and low passes share a single delayed view.
const BRIDGE := preload("res://scripts/endless/needle.gd").BRIDGE
const HALF_DECK := 7.5
const END := 1.32 # Back to the hiker just as the claps start.
const WIDE_DELAY := 0.59
enum Angle { CLOSE, WIDE, DECK, CROWD, STORY }
const LABELS := ["Close","Wide","Deck","Crowd","Story"]
const PASS_DELAY := 0.68
var angle := Angle.STORY
var story := false
var arch_view := false
var side := 1.0
var way_out := -1.0
var approach_time := 0.0
var fading := false
var center := Vector3.ZERO
var exit_side := 0.0
var cut := 0.0
var skip := 0.0
var placed := false

func cycle() -> String:
	angle = ((angle+1)%LABELS.size()) as Angle
	enabled = angle!=Angle.CROWD
	clear()
	return LABELS[angle]

func clear() -> void:
	super.clear()
	story = false
	placed = false
	fading = false
	skip = 0.0
	cut = 0.0

# Select by the current flight, independently of the trick the hiker asked
# for. Keep a shot in progress when the pilot climbs out of an arch.
func use_arch(below_deck: bool) -> bool:
	if below_deck!=arch_view and (event<0.0 or clock-event>END):
		clear()
		arch_view = below_deck
	return arch_view

func request(speed_z: float) -> void:
	# A late toggle or binocular release can leave too little footage.
	if not enabled or clock-event<=END: return
	if delayed(DELAY if angle==Angle.DECK else WIDE_DELAY)==null: return
	event = clock
	if angle!=Angle.DECK: return
	# The arch scores at the midpoint. Skip the time hidden by the deck.
	var speed := maxf(absf(speed_z),1.0)
	cut = DELAY-minf(0.25,(HALF_DECK-2.0)/speed)
	skip = minf(0.56,(2.0*HALF_DECK-2.0)/speed)

func step(dt: float, p: Vector3, velocity: Vector3, decks: Array[AABB], floor_at: Callable) -> Texture2D:
	if not enabled: return null
	clock += dt
	var elapsed := clock-event
	var delay := DELAY if angle==Angle.DECK else WIDE_DELAY
	var z := p.z-BRIDGE.z
	var inbound := z*velocity.z<0.0 and absf(z)<absf(velocity.z)*1.3
	if elapsed>END and not inbound:
		if placed: clear()
		return null
	if clock>=next and (inbound or elapsed<=END-delay+skip+1.0/RATE):
		if not placed:
			var x := p.x-velocity.x*z/velocity.z
			if angle!=Angle.DECK: _wide(x,signf(velocity.z),floor_at)
			else: _place(x,decks)
			placed = true
		if angle in [Angle.CLOSE,Angle.STORY]: _track(p,4.6)
		elif angle==Angle.WIDE: _frame_wide(p,z)
		else: _frame(p,z)
		record()
	if elapsed>END: return null
	return delayed(delay if elapsed<cut else delay-skip)

func _wide(crossing_x: float, direction: float, floor_at: Callable) -> void:
	var bay := floorf((crossing_x-BRIDGE.x)/48.0)
	center = BRIDGE+Vector3((bay+0.5)*48.0,-40.0,0)
	exit_side = direction
	var eye := center+Vector3(9.0,-16.0,direction*29.0)
	if angle in [Angle.CLOSE,Angle.STORY]:
		eye.x = crossing_x+12.0
		eye.z = BRIDGE.z+direction*23.0
		eye.y = center.y-10.0
	eye.y = maxf(eye.y,float(floor_at.call(eye.x,eye.z))+4.0)
	camera.global_position = eye

func _frame_wide(p: Vector3, z: float) -> void:
	# Hold the opening steady until the plane clears it, then follow the exit.
	var follow := smoothstep(2.0,26.0,z*exit_side)
	camera.look_at(center.lerp(p,follow))
	camera.fov = lerpf(91.0,46.0,follow)

func _place(crossing_x: float, decks: Array[AABB]) -> void:
	# Stand one bay along the bridge, avoiding the missing span.
	var eye_x := crossing_x+48.0
	for deck in decks:
		if deck.get_center().z != BRIDGE.z: continue
		if crossing_x>=deck.position.x and crossing_x<=deck.end.x:
			if eye_x>deck.end.x: eye_x = crossing_x-48.0
			eye_x = clampf(eye_x,deck.position.x+1.0,deck.end.x-1.0)
			break
	camera.global_position = Vector3(eye_x,BRIDGE.y+2.28,BRIDGE.z)

func _frame(p: Vector3, z: float) -> void:
	var side := 1.0 if z>=0.0 else -1.0
	camera.global_position.z = BRIDGE.z+side*(HALF_DECK+1.1)
	# Ease the pan to a stop at the stone so the pilot crosses the frame.
	var target := p
	var gap := maxf(0.0,absf(z)-HALF_DECK)
	target.z = BRIDGE.z+side*(HALF_DECK+maxf(5.0,maxf(gap*0.55,gap-6.0)))
	var distance := camera.global_position.distance_to(target)
	camera.look_at(target,Vector3.UP)
	camera.fov = clampf(rad_to_deg(2.0*atan(5.4/maxf(distance,0.1))),1.0,73.0)

# Keep the wings readable at either end of the pan. The actual aircraft
# crosses the frame at the deck and remains the subject after a bounce.
func _track(p: Vector3, height: float) -> void:
	var to_plane := p-camera.global_position
	if to_plane.length_squared()<0.01: return
	camera.look_at(p,Vector3.BACK if absf(to_plane.normalized().y)>0.995 else Vector3.UP)
	camera.fov = clampf(rad_to_deg(2.0*atan(height*0.5/to_plane.length())),1.0,85.0)

func pass_by(dt: float, p: Vector3, v: Vector3, home: Vector3, hit: bool, actor: Vector3) -> Texture2D:
	if not enabled: return null
	clock += dt
	var offset := p-(home+Vector3.UP*2.0)
	var inbound := offset.dot(v)<0.0
	if angle==Angle.STORY:
		var lead := -offset.dot(v)/maxf(v.length_squared(),1.0)
		var miss := p+v*lead-home
		# A tight turn can bring the plane back before the wave fades.
		# Release the tail once the hat is back on and a new pass is inbound.
		if story and event>=0.0 and clock-event>2.35 and inbound and miss.length_squared()<18.0*18.0:
			clear()
		if not story and lead>0.0 and lead<2.15 and absf(v.z)>16.0 and absf(miss.x)<6.0 and miss.y>1.0 and miss.y<6.0 and (miss.y>3.1 or absf(miss.x)>1.80):
			clear()
			story = true
			side = -1.0 if miss.x>0.0 else 1.0
			way_out = signf(v.z)
			approach_time = clock
		if story:
			return _story(lead,actor)
	var near := offset.length_squared()<18.0*18.0
	if placed and (hit or (near and not inbound)) and clock-event>2.0 and delayed(PASS_DELAY)!=null:
		event = clock
	var elapsed := clock-event
	var approach := inbound and offset.length_squared()<75.0*75.0 and v.length_squared()>100.0
	if elapsed>END+0.34 and not approach:
		if placed: clear()
		return null
	if clock>=next and (approach or elapsed<=END+0.34-PASS_DELAY+1.0/RATE):
		if not placed:
			var way := Vector3(v.x,0,v.z).normalized()
			if way.is_zero_approx(): way = Vector3.FORWARD
			var across := Vector3(way.z,0,-way.x)
			var eye := across*14.0+way*4.0+Vector3.UP*3.3
			if angle==Angle.WIDE: eye = across*19.0+way*12.0+Vector3.UP*7.0
			if angle==Angle.DECK: eye = -across*10.0-way*0.7+Vector3.UP*3.6
			camera.global_position = home+eye
			placed = true
		if angle==Angle.WIDE:
			var blend := 1.0-smoothstep(4.0,22.0,offset.length())
			_track(p.lerp(home+Vector3.UP*1.5,0.42*blend),8.5)
		else:
			_track(p,4.0 if angle in [Angle.CLOSE,Angle.STORY] else 5.5)
		record()
	if elapsed>END+0.34: return null
	fading = elapsed>END
	return delayed(PASS_DELAY)

# Show the same camera throughout. Let the plane cross at half speed by
# spending another 0.46 s of the existing history, then stay on the catch.
func _story(lead: float, actor: Vector3) -> Texture2D:
	if event<0.0 and (lead<=0.0 or clock-approach_time>2.6): event = clock
	var t := clock-event if event>=0.0 else -lead
	if clock>=next and t<2.61:
		var open := smoothstep(-1.8,-0.16,t)
		var settle := smoothstep(0.08,0.98,t)
		var action := open*(1.0-settle)
		var dx := lerpf(5.4,2.5,settle)+4.8*action
		var dz := lerpf(7.2,6.2,settle)-3.9*action
		camera.global_position = actor+Vector3(side*dx,2.15+action*0.55,way_out*dz)
		var focus := actor+Vector3.UP*(1.45+0.25*open+0.29*_hat_room(t)-0.23*smoothstep(1.10,1.54,t))
		focus += Vector3(-side*2.7,0.25,-way_out*1.25)*action
		var height := 3.65+2.0*action+1.00*_hat_room(t)-0.24*settle
		_track(focus,height)
		record()
	var delay := 0.36+clampf(t*0.5,0.0,0.46)
	fading = t-delay>=2.11
	if t-delay>2.45:
		# Discard the finished shot even if the pilot never leaves the area.
		clear()
		return null
	return delayed(delay)

func _hat_room(t: float) -> float:
	return smoothstep(0.02,0.46,t)*(1.0-smoothstep(0.7,1.4,t))
