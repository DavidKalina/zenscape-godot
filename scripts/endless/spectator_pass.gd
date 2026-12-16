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
var reflex := preload("res://scripts/endless/bridge_reflex.gd").new()
var dodging: bool:
	get: return reflex.kind != reflex.Kind.WATCH
var stride := 0.0
var running := 0.0
var facing := 0.0
var main_arch := false
var watching := 0.0
var watched := false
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
	position = HOME
	facing = 0.0
	wanted = ""
	age = 0.0
	celebration = 0.0
	answered = false
	main_arch = false
	watching = 0.0
	watched = false
	reflex.clear(self)
	stride = 0.0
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
	var performing := answered and celebration<finish
	if events.has("crash") or (leaving_range and not performing and not portrait.visible and not flyby.story):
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
	if spring<=0.0 and hat.time<0.0: reflex.step(self,dt,p,plane.velocity)
	var t := minf(age,2.5)
	if answered:
		var before := celebration
		if not dodging and spring <= 0.0 and hat.time < 0.0:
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
	notice_pilot(dt,game,not answered and not dodging and running==0.0)
	salute(game.camera.global_position)
	perch.pose(self,dt)
	reflex.pose(self)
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
	var hit := Contact.touch(position,start,now,reflex.top)
	if hit==Contact.Hit.MISS:
		# Use the moving head and the actual wing sweep. A hiker who has
		# already reached safety keeps his hat even on a low, centered pass.
		if hat.time<0.0 and velocity.length_squared()>16.0*16.0 and game.hand_landing.flying():
			if _hat_gust(start,now):
				hat.lift(self,velocity)
				reflex.clear(self)
		return
	hat.reset(visitor)
	wing = hit==Contact.Hit.WING
	spin = 1.0 if (position-now.origin).dot(now.basis.x)>0.0 else -1.0
	spring = 1.0
	reflex.clear(self)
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
	var velocity: Vector3 = game.plane.velocity
	var flying: bool = game.hand_landing.flying()
	# One glance per slow pass, even if the pilot hangs around the bridge.
	if distance>32.0: watched = false
	if flying and not watched and distance<16.0 and velocity.length()<22.0 and (previous.origin-HOME).dot(velocity)<0.0:
		watching = 2.7
		watched = true
	watching = maxf(0.0,watching-dt)
	var cheering := answered and celebration<finish
	var reacting := age<2.58 or watching>0.0 or cheering or dodging or spring>0.0 or hat.time>=0.0
	var film: Texture2D
	if flyby.use_arch(previous.origin.y<HOME.y-10.0):
		if main_arch: flyby.request(game.plane.velocity.z)
		film = flyby.step(dt,previous.origin,game.plane.velocity,game.crossing.decks,game.field.height)
	elif flying or flyby.story:
		film = flyby.pass_by(dt,previous.origin,velocity,self)
	else:
		flyby.clear()
	# A live greeting or earned jump can finish while the delayed view
	# fills. Make room in time for the recorded reflex, before contact.
	var live := portrait.visible and not portrait.wide
	if flyby.story and live and flyby.event<0.0 and not dodging:
		if age<2.30 or (cheering and celebration<6.05):
			film = null
	if film and live:
		reacting = false
	elif film or (portrait.visible and portrait.wide):
		# Keep the outgoing composition until transparent, including if
		# an approach was abandoned or a recorded sample is unavailable.
		var active := film!=null and not flyby.fading
		if not active and not portrait.visible: return
		if not film: film = portrait.circle.texture
		portrait.follow(dt,position,facing,t if answered else 0.0,active,0.0,true,visitor.head,age,false,film,flyby.angle!=flyby.Angle.DECK)
		return
	elif flyby.story and not live:
		# Don't flash a live hit for the few frames before playback starts.
		return
	portrait.follow(dt,position,facing,t if answered else 0.0,reacting,running,false,visitor.head,age,dodging)
