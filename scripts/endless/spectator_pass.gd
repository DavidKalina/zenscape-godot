extends "res://scripts/endless/spectator_actor.gd"
## One optional encounter at the main Three Regions crossing.
const Contact = preload("res://scripts/endless/spectator_contact.gd")
const HOME := Vector3(-534,69,7506.4)
const STARTS := [
	Vector3(-546,77,7728), Vector3(-537,23,7728), Vector3(-534,72.8,7728),
	Vector3(-532,71.65,7728), Vector3(-534,71.0,7728)
]
const SignalView = preload("res://studies/spectator_overlay.gd")
var game
var cue := SignalView.new()
var portrait := preload("res://scripts/endless/spectator_view.gd").new()
var flyby := preload("res://scripts/endless/bridge_flyby.gd").new()
var wanted := ""
var age := 0.0
var celebration := 0.0
var answered := false
var dodging := false
var stride := 0.0
var running := 0.0
var dash_time := 0.0
var facing := 0.0
var escape_x := 0.0
var main_arch := false
var previous := Transform3D.IDENTITY
var fresh := true
var spring := 0.0
var wing := false
var spin := 1.0
var pop: AudioStreamPlayer
var perch := preload("res://scripts/endless/bridge_perch.gd").new()
var hat := preload("res://scripts/endless/bridge_hat.gd").new()

func setup(host: Node3D) -> void:
	game = host
	visitor.movable_hat = true
	build_actor(0.01,true)
	perch.setup(self)
	if FlightSound.wanted():
		pop = AudioStreamPlayer.new()
		pop.stream = Contact.boing()
		pop.bus = FlightSound.SFX
		add_child(pop)
	cue.controls = false
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cue)
	cue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flyby)
	add_child(portrait)
	# Look over the ivy at the edge of the deck during the escape.
	portrait.eye_height = 3.65
	portrait.setup()
	reset()

func toggle_camera() -> void:
	var view := flyby.cycle()
	portrait.dismiss()
	if game.flight_hud: game.flight_hud.say("Bridge camera   ·   "+view)

func reset() -> void:
	flyby.clear()
	fresh = true
	hat.reset(visitor)
	spring = 0.0
	visitor.scale = Vector3.ONE*0.01
	if pop: pop.stop()
	reset_attention()
	dash_time = 0.0
	position = HOME
	facing = 0.0
	wanted = ""
	age = 0.0
	celebration = 0.0
	answered = false
	main_arch = false
	dodging = false
	stride = 0.0
	running = 0.0
	cue.hide()
	portrait.dismiss()
	stop_celebration()
	pose_actor(0.0,0)
	perch.reset(self)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		cue.hide()
		flyby.clear()
		portrait.dismiss()

func restart(index: int) -> void:
	game.tallies.moved_parked()
	game._fly_look = Vector2.ZERO
	game._roll_asked = 0.0
	game._fade_left = 0.0
	game._shake = 0.0
	game._punch = 0.0
	game._punch_want = 0.0
	game._launch(STARTS[index],0.0)

func step(dt: float, events: Dictionary) -> void:
	var plane = game.plane
	var p: Vector3 = plane.position
	var offset := p-HOME
	var distance := offset.length()
	var leaving := offset.dot(plane.velocity)>0.0
	# A wide turn back toward the bridge can start another request.
	var leaving_range := distance>340.0 or (leaving and distance>175.0)
	if events.has("crash") or (leaving_range and not (answered and (celebration<finish or portrait.visible))):
		if visible: reset()
		hide()
		return
	show()
	_contact(dt,game.plane_figure.global_transform,plane.velocity)
	if wanted.is_empty() and distance < 254.0 and offset.dot(plane.velocity) < 0.0:
		wanted = "arch" if offset.y < -10.0 else "roll"
	if wanted.is_empty():
		var waved := salute_time >= 0.0
		notice_pilot(dt,game,true)
		if waved or salute_time >= 0.0 or not perch.upright:
			pose_actor(0.0,0)
			salute(game.camera.global_position)
			perch.pose(self,dt)
			if waved or salute_time >= 0.0: _show_reaction(0.0,distance,dt)
		return
	age += dt
	var scored: Dictionary = events.get("near",{})
	var roll: bool = scored.get("of","") == "barrel roll"
	if not answered and age > 0.4 and distance < 260.0 and game.hand_landing.flying():
		if (wanted == "arch" and main_arch) or (wanted == "roll" and roll):
			answered = true
			celebration = 4.46
			play_flourish()
	if spring<=0.0 and hat.time<0.0: _evade(dt,p,plane.velocity)
	var t := minf(age,2.5)
	if answered:
		var before := celebration
		if running < 0.2 or celebration > 4.7:
			celebration = minf(finish,celebration+dt)
		play_claps(before,celebration)
		t = celebration
	elif plane.rolling and wanted == "roll":
		t = 3.55
	elif age > 2.5:
		t = 2.5-3.0*TAU/10.5+fmod(age-2.5,3.0*TAU/10.5)
	pose_actor(t,0,running,stride)
	visitor.rotation.y = facing
	visitor.head.rotation.x -= clampf((p.y-position.y-2.3)/maxf(distance,1.0),-0.5,0.45)*(1.0-running)
	if dodging and hat.time<0.0: scatter_pose(dash_time-0.10,0.90,stride)
	notice_pilot(dt,game,not answered and not dodging and running==0.0)
	salute(game.camera.global_position)
	perch.pose(self,dt)
	if spring>0.0: spring_pose(1.0-spring,wing,spin,facing,0.01)
	if hat.time>=0.0:
		hat.pose(self,dt)
	_show_reaction(t,distance,dt)
	main_arch = false

func _contact(dt: float, now: Transform3D, velocity: Vector3) -> void:
	var start := now if fresh else previous
	fresh = false
	previous = now
	if spring>0.0:
		spring = maxf(0.0,spring-dt)
		if spring==0.0: visitor.scale = Vector3.ONE*0.01
		return
	if velocity.length_squared()<=2.25: return
	var hit := Contact.touch(position,start,now)
	if hit==Contact.Hit.MISS:
		# Use the moving head and the actual wing sweep. A hiker who has
		# already reached safety keeps his hat even on a low, centered pass.
		if hat.time<0.0 and velocity.length_squared()>16.0*16.0 and game.hand_landing.flying():
			if _hat_gust(start,now):
				hat.lift(self,velocity)
				dodging = false
				running = 0.0
		return
	hat.reset(visitor)
	wing = hit==Contact.Hit.WING
	spin = 1.0 if (position-now.origin).dot(now.basis.x)>0.0 else -1.0
	spring = 1.0
	dodging = false
	running = 0.0
	Contact.bounce(game,velocity.length(),wing,spin)
	if pop:
		pop.volume_db = -15.0 if wing else -10.0
		pop.pitch_scale = 1.46 if wing else 0.79
		pop.play()

func _hat_gust(start: Transform3D, now: Transform3D) -> bool:
	var cuff := visitor.hat.global_position
	var path := now.origin-start.origin
	var along := (cuff-start.origin).dot(path)
	if along<=0.0 or along>path.length_squared(): return false
	# Same two wing levels as the contact check, in plane figure space.
	for y in [-0.1,0.31]:
		var left := Vector3(-0.7,y,0)
		var right := Vector3(0.7,y,0)
		var fraction := along/path.length_squared()
		var a := (start*left).lerp(now*left,fraction)
		var b := (start*right).lerp(now*right,fraction)
		if Geometry3D.get_closest_point_to_segment(cuff,a,b).distance_squared_to(cuff)<1.0:
			return true
	return false

func _evade(dt: float, p: Vector3, velocity: Vector3) -> void:
	# Look ahead to the closest point on the flight path, including height.
	# Commit to one side until clear so a turning pilot can't flip the runner.
	var time := maxf(0.0,(HOME-p).dot(velocity)/maxf(velocity.length_squared(),1.0))
	var miss := p+velocity*time-HOME
	# A direct approach makes the hiker hesitate. Only actual overlap bounces.
	var direct := absf(miss.x)<2.65 and absf(miss.y-1.45)<1.65
	var lead := 0.07 if direct else 1.18
	var threat := time<=lead and absf(miss.y-1.3)<4.8 and absf(miss.z)<5.0 and absf(miss.x)<7.0
	if threat and not dodging:
		dodging = true
		dash_time = 0.0
		escape_x = HOME.x+(-9.0 if miss.x>0 else 9.0)
	if dodging and not threat and p.distance_to(position)>25.0:
		dodging = false
	var dest := escape_x if dodging else HOME.x
	# Spend the first tenth of the original second coiling, then spring
	# across in the remaining nine tenths. Integrate partial frames too.
	var distance := 3.8*dt
	if dodging:
		dash_time += dt
		distance = 10.0*clampf(dash_time-0.10,0.0,dt)
	var x := move_toward(position.x,dest,distance)
	var travel := x-position.x
	var moving := absf(travel)>0.0001
	var aim := signf(travel)*PI*0.5 if moving else atan2(p.x-position.x,p.z-position.z)
	facing = lerp_angle(facing,aim,1.0-exp(-dt*(15.0 if moving else 6.0)))
	position.x = x
	running = move_toward(running,1.0 if moving else 0.0,dt*7.5)
	stride += absf(travel)*2.6

func _show_reaction(t: float, distance: float, dt: float) -> void:
	var camera: Camera3D = game.camera
	if game.overlay != null or game.stage != null:
		cue.hide()
		flyby.clear()
		portrait.dismiss()
		return
	var zoom: bool = game.binoculars_active()
	cue.signal_world(camera,self,wanted if not answered and distance<266.0 else "",age,distance>65.0,zoom)
	if answered and celebration>4.95 and celebration<finish: game.sound.hear_applause()
	if zoom or wanted.is_empty():
		flyby.clear()
		portrait.dismiss()
		return
	var reacting := (hat.time>=0.0 or spring>0.0 or age<2.58 or running>0.0 or dodging or (answered and celebration<finish))
	var film: Texture2D
	if flyby.use_arch(previous.origin.y<HOME.y-10.0):
		if main_arch: flyby.request(game.plane.velocity.z)
		film = flyby.step(dt,previous.origin,game.plane.velocity,game.crossing.decks,game.field.height)
	elif game.hand_landing.flying():
		film = flyby.pass_by(dt,previous.origin,game.plane.velocity,HOME,spring==1.0,position)
	else:
		flyby.clear()
	if flyby.story:
		if film:
			portrait.follow(dt,position,facing,0.0,not flyby.fading,0.0,true,visitor.head,age,false,film,true)
		else:
			portrait.dismiss()
		return
	if film and not (flyby.fading and reacting):
		portrait.follow(dt,position,facing,t if answered else 0.0,not flyby.fading,0.0,true,visitor.head,age,false,film,flyby.angle!=flyby.Angle.DECK)
		return
	portrait.follow(dt,position,facing,t if answered else 0.0,reacting,running,false,visitor.head,age,dodging)
