extends "res://scripts/endless/flyby_camera.gd"
## Watch from the lip the pilot approaches, then from the far lip.
const BRIDGE := preload("res://scripts/endless/needle.gd").BRIDGE
const HALF_DECK := 7.5
const END := 1.32 # Back to the hiker just as the claps start.
var cut := 0.0
var skip := 0.0
var placed := false

func clear() -> void:
	super.clear()
	placed = false

func request(speed_z: float) -> void:
	# A late toggle or binocular release can leave too little footage.
	if not enabled or delayed(DELAY)==null: return
	event = clock
	# The arch scores at the midpoint. Skip the time hidden by the deck.
	var speed := maxf(absf(speed_z),1.0)
	cut = DELAY-minf(0.25,(HALF_DECK-2.0)/speed)
	skip = minf(0.56,(2.0*HALF_DECK-2.0)/speed)

func step(dt: float, p: Vector3, velocity: Vector3, decks: Array[AABB]) -> Texture2D:
	if not enabled: return null
	clock += dt
	var elapsed := clock-event
	var z := p.z-BRIDGE.z
	var inbound := z*velocity.z<0.0 and absf(z)<absf(velocity.z)*1.3
	if elapsed>END and not inbound:
		if placed: clear()
		return null
	if clock>=next and (inbound or elapsed<=END-DELAY+skip+1.0/RATE):
		if not placed:
			_place(p.x-velocity.x*z/velocity.z,decks)
		_frame(p,z)
		record()
	if elapsed>END: return null
	return delayed(DELAY if elapsed<cut else DELAY-skip)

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
	placed = true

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
