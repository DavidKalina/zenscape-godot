extends Node3D
## A small, optional visit to the island in Hidden Lake.
const Lake = preload("res://scripts/endless/world/wilderness/hidden_lake.gd")
const Camper = preload("res://scripts/endless/island_camper.gd")
const SPOTS := [Vector2(0,9),Vector2(5,4),Vector2(-5,-4)]
enum Contact { MISS, BODY, WING }
const PROBES := [Vector3(0,0,-0.55),Vector3(0,0,0.3),Vector3(0.2,-0.41,-0.28),Vector3(-0.2,-0.41,-0.28)]
var game
var center: Vector2
var people: Array[Camper] = []
var camp := preload("res://scripts/endless/lake_camp.gd").new()
var cue := preload("res://studies/spectator_overlay.gd").new()
var portrait := preload("res://scripts/endless/spectator_view.gd").new()
var flyby := preload("res://scripts/endless/island_flyby.gd").new()
var ask := false
var answered := false
var age := 0.0
var focus := 0
var previous := Transform3D.IDENTITY
var fresh := true
var whoosh: AudioStreamPlayer
var hush := 0.0

func setup(host: Node3D) -> void:
	game = host
	var pond: PackedFloat32Array = Lake.row(1).pond
	center = Lake.CENTER+Vector2(pond[13],pond[14])
	add_child(camp)
	camp.setup_island(game.field,center)
	if Camper.FlightSound.wanted():
		whoosh = AudioStreamPlayer.new()
		whoosh.stream = preload("res://assets/audio/foley/pass-whoosh-2.wav")
		whoosh.bus = Camper.FlightSound.SFX
		add_child(whoosh)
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
	add_child(flyby)
	add_child(portrait)
	portrait.setup()
	reset()

func toggle_camera() -> void:
	flyby.enabled = not flyby.enabled
	flyby.clear()
	portrait.dismiss()
	if game.flight_hud:
		game.flight_hud.say("Island camera   ·   " + ("Flyby" if flyby.enabled else "Crowd"))

func reset() -> void:
	flyby.clear()
	for who in people: who.reset()
	ask = false
	answered = false
	fresh = true
	age = 0.0
	focus = 0
	hush = 0.0
	if whoosh: whoosh.stop()
	cue.hide()
	portrait.dismiss()

func relaunch() -> void:
	flyby.clear()
	portrait.dismiss()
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
		1:
			at.x += 2.5
			at.y = 57.0
		2:
			at.x -= 0.32
			at.y = 56.10
		3: at = Vector3(center.x-2.0,54,center.y+14.0)
		4: at.y = 55.95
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
	if distance>430 and not portrait.visible and not _celebrating():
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
		people[0].play_flourish()
		flyby.request(true,people[0].position)
		focus = 0
	hush = maxf(0.0,hush-dt)
	var fast: bool = game.hand_landing.flying() and velocity.length_squared()>=16.0*16.0
	for who in people:
		who.show()
		var contact := Contact.MISS
		if not who.reacting() and velocity.length_squared()>2.25:
			contact = _touch(who.position,now)
		if contact != Contact.MISS:
			_impact(who,contact,velocity,now)
		elif fast and who.flinch<=0.0 and (who.watching() or who.state==Camper.State.SCAMPER):
			_pass_by(who,now.origin,velocity)
		who.notice_pilot(dt,game,who.flinch<=0.0 and who.state in [Camper.State.WATCH,Camper.State.STROLL],who.number*0.12)
		who.step(dt,p,velocity,ask)
		if who.state in [Camper.State.WATCH,Camper.State.STROLL]: who.salute(game.camera.global_position)
		if who.flinch>0.0: who.recoil()
	previous = now
	_show(dt)

# Trigger as the wings go by, once per camper, even across a long frame.
# The whole group shares a single passing sound.
func _pass_by(who: Camper, end: Vector3, velocity: Vector3) -> void:
	var path := end-previous.origin
	var head := who.position+Vector3.UP*1.95
	var along := (head-previous.origin).dot(path)
	if along<=0.0 or along>path.length_squared(): return
	var offset := head-(previous.origin+path*(along/path.length_squared()))
	var gap := offset.length()
	if gap>=7.5: return
	var strength := (1.0-smoothstep(2.0,8.5,gap))*clampf(velocity.length()/36.0,0.45,1.0)
	var away := Vector3(offset.x,0,offset.z)
	if away.length_squared()<0.04: away = Vector3(-velocity.z,0,velocity.x)
	who.startle(away.normalized()*strength)
	if hush>0.0: return
	hush = 0.65
	flyby.request(false,who.position)
	if not people[focus].reacting():
		focus = who.number
	if whoosh:
		whoosh.volume_db = linear_to_db(0.22*strength)
		whoosh.pitch_scale = clampf(velocity.length()/38.0,0.87,1.19)
		whoosh.play()

# Keep taxiing on the ground. In flight the nose or gear catches a spring,
# while an outer wing brushes the camper in the direction of the pass.
func _impact(who: Camper, contact: Contact, velocity: Vector3, now: Transform3D) -> void:
	if game.hand_landing.flying(): flyby.request(false,who.position)
	var wing := contact == Contact.WING
	var side := 1.0 if (who.position-now.origin).dot(now.basis.x)>0.0 else -1.0
	var speed := velocity.length()
	if wing and speed>1.16*game.plane.cruise():
		who.toss(velocity)
	else:
		who.bonk(wing,side)
	focus = who.number
	var strength := clampf(speed/36.0,0.24,1.1)
	if game.hand_landing.flying():
		var lift := (3.5 if wing else 19.0)*strength
		var yaw := -side*(0.014 if wing else 0.031)*strength
		game.plane.knock(0.99 if wing else 0.96,Vector3.UP*lift,yaw)
	var kick := strength*(0.42 if wing else 1.0)
	game.feel_hit(0.016*kick,3.5*kick)
	game.rumble.knock(Vector3(0.40*kick,0.58*kick,0.14))

# Sweep the spinner, wheels and both wings between actual figure poses, so
# a fast pass counts even when neither frame ends inside the camper.
func _touch(feet: Vector3, now: Transform3D) -> Contact:
	if feet.distance_squared_to(now.origin)>pow(8.0+previous.origin.distance_to(now.origin),2): return Contact.MISS
	for probe in PROBES:
		if _swept(feet,probe,now): return Contact.BODY
	for y in [-0.1,0.31]:
		for i in range(-4,5):
			if _swept(feet,Vector3(0.175*i,y,0),now):
				return Contact.BODY if absi(i)<=1 else Contact.WING
	return Contact.MISS

func _swept(feet: Vector3, probe: Vector3, now: Transform3D) -> bool:
	var pair := Geometry3D.get_closest_points_between_segments(previous*probe,now*probe,
			feet+Vector3.UP*0.32,feet+Vector3.UP*2.23)
	return pair[0].distance_squared_to(pair[1])<0.42*0.42

func _celebrating() -> bool:
	for camper in people:
		if camper.state == Camper.State.CHEER: return true
	return false

func _show(dt: float) -> void:
	if game.overlay != null or game.stage != null:
		flyby.clear()
		cue.hide()
		portrait.dismiss()
		return
	var lead := people[0]
	var zoom: bool = game.binoculars_active()
	var asking := ask and lead.flinch<=0.0 and lead.state==Camper.State.WATCH
	var caller := lead
	if zoom:
		for camper in people:
			if camper.salute_time>=0.0:
				caller = camper
				break
	cue.signal_world(game.camera,caller,"roll" if asking else "",age,true,zoom)
	var who := people[focus]
	var hit := who.reacting()
	var cheering := _celebrating()
	if cheering: game.sound.hear_applause()
	if zoom:
		flyby.clear()
		portrait.dismiss()
		return
	var film := flyby.step(dt,previous.origin,game.plane.velocity,lead.home,game.field.height)
	var solo := hit or who.flinch>0.0 or who.state==Camper.State.SCAMPER
	var group := not solo and (cheering or (ask and age<1.7))
	var t := 4.46+lead.age if lead.state==Camper.State.CHEER else 0.0
	var subject := lead if group else who
	if film and not (flyby.fading and (solo or group)):
		portrait.follow(dt,subject.position,subject.facing,t,not flyby.fading,0.0,true,subject.visitor.head,age,false,film)
		return
	portrait.follow(dt,subject.position,subject.facing,t,solo or group,subject.moving,group,subject.visitor.head,age,solo)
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
