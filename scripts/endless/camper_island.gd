extends Node3D
## A small, optional visit to the island in Hidden Lake.
const Lake = preload("res://scripts/endless/world/wilderness/hidden_lake.gd")
const Camper = preload("res://scripts/endless/island_camper.gd")
const SPOTS := [Vector2(0,9),Vector2(5,4),Vector2(-5,-4)]
const PROBES := [Vector3(0,0,-0.55),Vector3(0,0,0.3),Vector3(0.2,-0.41,-0.28),Vector3(-0.2,-0.41,-0.28)]
var game
var center: Vector2
var people: Array[Camper] = []
var camp := preload("res://scripts/endless/lake_camp.gd").new()
var cue := preload("res://studies/spectator_overlay.gd").new()
var portrait := preload("res://scripts/endless/spectator_view.gd").new()
var ask := false
var answered := false
var age := 0.0
var focus := 0
var previous := Transform3D.IDENTITY
var fresh := true

func setup(host: Node3D) -> void:
	game = host
	var pond: PackedFloat32Array = Lake.row(1).pond
	center = Lake.CENTER+Vector2(pond[13],pond[14])
	add_child(camp)
	camp.setup_island(game.field,center)
	var pop := _boing()
	for i in SPOTS.size():
		var who := Camper.new()
		add_child(who)
		var at: Vector2 = center+SPOTS[i]
		who.setup(game.field,i,Vector3(at.x,game.field.height(at.x,at.y),at.y),pop)
		people.append(who)
	cue.controls = false
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cue)
	cue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(portrait)
	portrait.setup()
	reset()

func reset() -> void:
	for who in people: who.reset()
	ask = false
	answered = false
	fresh = true
	age = 0.0
	focus = 0
	cue.hide()
	portrait.dismiss()

func relaunch() -> void:
	# A crash replaces the plane, but the people still finish their landing.
	ask = false
	answered = false
	fresh = true
	cue.hide()

func restart(index: int) -> void:
	var at := Vector3(center.x,0,center.y+158)
	match index:
		0:
			at.x -= 8.0
			at.y = 62.0
		1: at.y = 57.0
		2: at.y = 56.25
		3: at = Vector3(center.x-2.0,54,center.y+14.0)
	game.tallies.moved_parked()
	game._fly_look = Vector2.ZERO
	game._roll_asked = 0.0
	game._fade_left = 0.0
	game._shake = 0.0
	game._punch = 0.0
	game._punch_want = 0.0
	reset()
	game._launch(at,-0.63 if index==3 else 0.0,index==3)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		cue.hide()
		portrait.dismiss()

func step(dt: float, events: Dictionary) -> void:
	var plane = game.plane
	var p: Vector3 = plane.position
	var velocity: Vector3 = plane.velocity
	camp.step(p,game.look.celestial.daylight,dt)
	var distance := p.distance_to(people[0].home)
	if distance>430:
		if not fresh: reset()
		for who in people: who.hide()
		return
	var now: Transform3D = game.plane_figure.global_transform
	if fresh: previous = now
	fresh = false
	if not ask and not answered and distance<180 and game.hand_landing.flying() and (people[0].home-p).dot(velocity)>0:
		ask = true
		age = 0.0
		for who in people: who.greet(p)
	age += dt
	if distance>195 or not game.hand_landing.flying():
		ask = false
		answered = false
	var scored: Dictionary = events.get("near",{})
	if ask and age>0.4 and scored.get("of","")=="barrel roll":
		answered = true
		ask = false
		for who in people: who.cheer()
		focus = 0
	for who in people:
		who.show()
		if (who.watching() or who.state in [Camper.State.CHEER,Camper.State.SCAMPER]) and velocity.length_squared()>2.25 and _touch(who.position,now):
			who.toss(velocity)
			focus = who.number
		who.step(dt,p,velocity,ask)
	previous = now
	_show(dt)

# Sweep the spinner, wheels and both wings between actual figure poses, so
# a fast pass counts even when neither frame ends inside the camper.
func _touch(feet: Vector3, now: Transform3D) -> bool:
	if feet.distance_squared_to(now.origin)>pow(8.0+previous.origin.distance_to(now.origin),2): return false
	for probe in PROBES:
		if _swept(feet,probe,now): return true
	for y in [-0.1,0.31]:
		for i in range(-4,5):
			if _swept(feet,Vector3(0.175*i,y,0),now): return true
	return false

func _swept(feet: Vector3, probe: Vector3, now: Transform3D) -> bool:
	var pair := Geometry3D.get_closest_points_between_segments(previous*probe,now*probe,
			feet+Vector3.UP*0.32,feet+Vector3.UP*2.23)
	return pair[0].distance_squared_to(pair[1])<0.42*0.42

func _show(dt: float) -> void:
	if game.overlay != null or game.stage != null:
		cue.hide()
		portrait.dismiss()
		return
	var lead := people[0]
	var top := lead.visitor.head.to_global(Vector3(0,39,0))
	cue.visible = ask and lead.state==Camper.State.WATCH and not game.camera.is_position_behind(top)
	if cue.visible:
		cue.update_view(game.camera.unproject_position(top)+Vector2.DOWN*cue.size.y*0.033,"roll",minf(age,2.0),false,true)
	var who := people[focus]
	var hit := who.state in [Camper.State.TUMBLE,Camper.State.SWIM,Camper.State.DIZZY]
	var t := 4.46+who.age if who.state==Camper.State.CHEER else 0.0
	var show_view := hit or t>0 or (ask and age<1.7) or who.state==Camper.State.SCAMPER
	portrait.follow(dt,who.position,who.facing,t,show_view,who.moving)
	if hit:
		# Keep the camera on the water side as they go over the lip.
		var out := who.position-who.home
		out.y = 0.0
		if out.length()>12.0:
			var target := who.position+Vector3.UP*1.3
			target.y = maxf(target.y,Lake.WATER+0.55)
			var blend := smoothstep(12.0,24.0,out.length())
			var angle := lerp_angle(portrait.bearing+0.22,atan2(out.x,out.z)+0.78,blend)
			portrait.lens.position = target+Vector3(0,0.7+blend*2.1,6.15).rotated(Vector3.UP,angle)
			portrait.lens.look_at(target)

# A short pitched spring with a soft attack, shared between all three campers.
func _boing() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050)
	var phase := 0.0
	for i in 11025:
		var t := float(i)/22050.0
		phase += TAU*(245+200*exp(-t*11)*cos(39*t)+t*280)/22050.0
		var envelope := smoothstep(0.0,0.009,t)*exp(-t*9.5)*(1.0-smoothstep(0.39,0.5,t))
		data.encode_s16(i*2,roundi(18000*envelope*(sin(phase)+0.18*sin(phase*2))))
	clip.data = data
	return clip
