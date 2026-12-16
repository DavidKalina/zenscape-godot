extends "res://scripts/endless/spectator_actor.gd"
## A camper moves freely on the island.
enum State { STROLL, WATCH, CHEER, SCAMPER, TUMBLE, DIZZY, SWIM, RETURN, SQUASH, TWIRL }
const WATER := 49.0
const JACKETS := ["1fa29f","ef5530","ffc038"]
const FLINCH_TIME := 0.78
const REACTION := [0.17,0.95,0.66]
var field
var number := 0
var home: Vector3
var target: Vector3
var state := State.STROLL
var age := 0.0
var clock := 0.0
var facing := 0.0
var stride := 0.0
var windup := -1.0
var moving := 0.0
var flight := Vector3.ZERO
var spin := 0.0
var bounces := 0
var stars := Node3D.new()
var flinch := 0.0
var gust := Vector3.ZERO
var pop: AudioStreamPlayer
var spray := Node3D.new()

func setup(land, index: int, spot: Vector3, sound: AudioStreamWAV) -> void:
	field = land
	number = index
	home = spot
	visitor.shell_color = Color(JACKETS[index])
	visitor.trim_color = visitor.shell_color.darkened(0.34)
	build_actor(0.01-index*0.0004,true)
	if applause:
		applause.volume_db -= 1.5+index*1.25
		applause.pitch_scale = [1.0,0.92,1.08][index]
		pop = AudioStreamPlayer.new()
		pop.stream = sound
		pop.bus = FlightSound.SFX
		pop.volume_db = -14.0
		pop.pitch_scale = 1.0+index*0.095
		add_child(pop)
	_make_stars()
	_make_spray()
	reset()

func _make_spray() -> void:
	add_child(spray)
	spray.top_level = true
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color("d5fcff")
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	bead.material = foam
	for i in 14:
		var drop := MeshInstance3D.new()
		drop.mesh = bead
		spray.add_child(drop)

func _splash() -> void:
	spray.visible = age<0.69
	if not spray.visible: return
	for i in spray.get_child_count():
		var a := TAU*i/14.0
		var drop: MeshInstance3D = spray.get_child(i)
		var y := age*(4.0+(i%4)-10.0*age)
		drop.visible = y>0
		drop.position = Vector3(cos(a)*age*3,y,sin(a)*age*3)
		drop.scale = Vector3(0.16,0.23,0.16)*(1.0-age)

func _make_stars() -> void:
	add_child(stars)
	stars.position.y = 2.25
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color("ffdc60")
	for i in 3:
		var angle := i*TAU/3
		var star := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.28,0.27,0.12)
		star.mesh = mesh
		star.material_override = gold
		star.position = Vector3(cos(angle)*0.69,0.12*sin(angle),sin(angle)*0.69)
		stars.add_child(star)
		var other := MeshInstance3D.new()
		other.mesh = mesh
		other.material_override = gold
		other.rotation.z = PI
		star.add_child(other)

func _enter(next: int) -> void:
	state = next
	age = 0.0
	stars.visible = state == State.DIZZY
	spray.visible = state == State.SWIM
	if spray.visible: spray.global_position = position+Vector3.UP*0.09

func reset() -> void:
	reset_attention()
	windup = -1.0
	position = home
	target = home
	flinch = 0.0
	clock = number*1.71
	facing = 0.0
	stride = 0.0
	moving = 0.0
	bounces = 0
	_enter(State.STROLL)
	if applause: applause.stop()
	if pop: pop.stop()
	_neutral()

func _neutral() -> void:
	visitor.position = Vector3.ZERO
	visitor.rotation = Vector3.ZERO
	visitor.scale = Vector3.ONE*(0.01-number*0.0004)
	pose_actor(0,0)

func watching() -> bool:
	return state == State.WATCH or state == State.STROLL or state == State.RETURN

func greet(plane: Vector3) -> void:
	if not watching(): return
	_enter(State.WATCH)
	facing = atan2(plane.x-position.x,plane.z-position.z)

func cheer() -> void:
	if watching():
		_enter(State.CHEER)
		# Together with the tempo below, offset palm contacts by at least 80 ms.
		age = -[0.0,0.27,0.11][number]

func _move(dt: float, goal: Vector3, speed: float) -> void:
	var diff := goal-position
	diff.y = 0
	var dist := minf(diff.length(),dt*speed)
	var step := diff.normalized()*dist
	if dist>0.0001:
		facing = lerp_angle(facing,atan2(step.x,step.z),1.0-exp(-dt*11))
		position += step
		position.y = field.height(position.x,position.z)
		stride += dist*(2.65 if speed>3.0 else 4.4)
	moving = move_toward(moving,minf(1.0,dist/maxf(dt*3.0,0.001)),dt*8.0)

func _dodge(p: Vector3, v: Vector3) -> void:
	windup = -1.0
	if v.length_squared()<4.0 or p.distance_squared_to(position)>5600.0: return
	var lead := (position-p).dot(v)/v.length_squared()
	if lead<0.0 or lead>REACTION[number]+0.14: return
	var miss := p+lead*v-position
	# Only run ahead of a direct approach. Leave room for the wings to pass
	# between two bystanders and let the slipstream catch them instead.
	if absf(miss.y-1.25)>4.2 or Vector2(miss.x,miss.z).length()>2.15: return
	var side := Vector3(-v.z,0,v.x).normalized()
	# Head-on, hesitate a beat before choosing an escape direction.
	var reaction: float = REACTION[number]-(0.09 if absf(side.dot(miss))<0.22 else 0.0)
	if lead>reaction:
		windup = reaction-lead
		return
	if side.dot(miss)>0: side = -side
	target = position+side*6.5
	if field.height(target.x,target.z)<WATER+0.6: target = home
	_enter(State.SCAMPER)

func step(dt: float, p: Vector3, velocity: Vector3, invite: bool) -> void:
	age += dt
	clock += dt
	if flinch>0.0:
		visitor.position = Vector3.ZERO
		flinch = maxf(0.0,flinch-dt)
	if state in [State.SQUASH, State.TWIRL]:
		_spring()
		return
	if state == State.TUMBLE:
		_tumble(dt)
		return
	if state == State.DIZZY:
		stars.rotation.y += dt*5.7
		stars.position.y = 2.31+0.14*sin(age*6)
		pose_actor(0,0)
		var sit := 1.0-smoothstep(0.85,1.18,age)
		legs.set_shader_parameter("dip",61.0*sit)
		visitor.torso.position = Vector3(0,147-61*sit,-25*sit)
		visitor.head.rotation.z = 0.3*sin(age*11)*sit
		visitor.rotation.y = facing
		if age>1.18: _enter(State.RETURN)
		return
	if state == State.SWIM:
		_splash()
		position = position.move_toward(Vector3(home.x,position.y,home.z),dt*4.3)
		position.y = WATER-1.32*smoothstep(0.0,0.16,age)+0.11*sin(age*7.5)
		pose_actor(3.6,0)
		visitor.rotation.y = atan2(home.x-position.x,home.z-position.z)
		visitor.shoulder.rotation.x = age*6
		visitor.free_arm.rotation.x = age*6+PI
		var bottom: float = field.height(position.x,position.z)
		position.y = lerpf(position.y,bottom,smoothstep(WATER-0.045,WATER+0.05,bottom))
		if bottom>WATER+0.05:
			position.y = bottom
			_enter(State.RETURN)
		return
	if state != State.SCAMPER: _dodge(p,velocity)
	var t := 0.0
	match state:
		State.SCAMPER:
			_move(dt,target,7.8)
			if age>1.0 and (p.distance_to(position)>15 or velocity.length_squared()<1.0): _enter(State.RETURN)
		State.RETURN:
			_move(dt,home,3.45)
			if position.distance_to(home)<0.12:
				target = home
				_enter(State.WATCH if invite else State.STROLL)
		State.STROLL:
			if salute_time >= 0.0: target = position
			if salute_time < 0.0 and age>3.4+0.5*number:
				var angle := clock*1.52+number
				target = home+Vector3(cos(angle),0,sin(angle))*2.35
				age = 0.0
			_move(dt,target,1.25)
		State.WATCH, State.CHEER:
			moving = move_toward(moving,0.0,dt*7.0)
			if flinch<0.32:
				facing = lerp_angle(facing,atan2(p.x-position.x,p.z-position.z),1.0-exp(-dt*5))
			if state == State.CHEER:
				var tempo: float = [1.0,1.04,1.01][number]
				t = minf(finish,4.46+age*tempo)
				play_claps(4.46+(age-dt)*tempo,t)
				if t>=finish: _enter(State.STROLL)
			else:
				var wave := age+number*0.21
				t = wave if wave<2.5 else 0.7+fmod(wave-2.5,3*TAU/10.5)
				if not invite: _enter(State.STROLL)
	pose_actor(t,0,moving,stride)
	visitor.rotation.y = facing
	if state == State.SCAMPER or (windup > -0.14 and state != State.CHEER):
		scatter_pose(age if state == State.SCAMPER else windup,6.5/7.8,stride,1.0+0.12*number)
	if state == State.CHEER:
		# A little skip, a full leap, and a two-arm wave before the claps.
		if number == 1: visitor.position.y *= 1.45
		if number == 2:
			visitor.position.y *= 0.35
			var wave := smoothstep(4.82,5.0,t)*(1.0-smoothstep(5.35,5.6,t))
			visitor.torso.rotation.z += 0.21*wave*sin(t*14.0)
			visitor.free_arm.rotation.z += 0.43*wave*cos(t*14.0)
	if state == State.STROLL:
		visitor.head.rotation.y = sin(clock)*0.36
		visitor.torso.rotation.x += 0.04*sin(clock*2.6)

func startle(away: Vector3) -> void:
	gust = away
	flinch = FLINCH_TIME

# A sharp duck, a sideways hop, then a smaller settling bounce. This layers
# over the walk or wave without resetting the camper's destination.
func recoil() -> void:
	var t := (FLINCH_TIME-flinch)*(1.0+0.075*number)
	var force := gust.length()
	var spring := smoothstep(0.0,0.065,t)*(1.0-smoothstep(0.26,0.73,t))
	var hop := sin(PI*clampf((t-0.055)/0.30,0.0,1.0))
	var settle := _pulse(t,0.505,0.105)
	var dip := _pulse(t,0.06,0.06)+0.86*_pulse(t,0.375,0.085)+0.30*_pulse(t,0.635,0.075)
	var lean := gust.dot(Vector3.RIGHT.rotated(Vector3.UP,facing))
	visitor.position += gust*(spring*0.49-0.12*settle)+Vector3.UP*((hop*0.52+0.135*settle)*force)
	legs.set_shader_parameter("kick",hop*force)
	var bend := 31.0*dip*force
	visitor.torso.position.y -= bend
	legs.set_shader_parameter("dip",bend)
	visitor.torso.rotation.z -= lean*(0.56*spring-0.43*settle)
	visitor.torso.rotation.x += force*(0.32*dip-0.15*hop)
	visitor.head.rotation.z += lean*(0.28*spring-0.26*_pulse(t,0.55,0.13))
	visitor.head.rotation.x += force*(0.4*dip-0.28*hop)
	var arms := spring*force
	visitor.shoulder.rotation.z = lerpf(visitor.shoulder.rotation.z,2.55,arms)
	visitor.free_arm.rotation.z = lerpf(visitor.free_arm.rotation.z,-2.55,arms)
	visitor.elbow.rotation.z = lerpf(visitor.elbow.rotation.z,0.21,arms)
	other_elbow.rotation.z = lerpf(other_elbow.rotation.z,-0.21,arms)

func reacting() -> bool:
	return state in [State.SQUASH, State.TWIRL, State.TUMBLE, State.DIZZY, State.SWIM]

func bonk(wing: bool, side: float) -> void:
	flinch = 0.0
	moving = 0.0
	spin = side
	_enter(State.TWIRL if wing else State.SQUASH)
	_neutral()
	if pop:
		pop.pitch_scale = (1.46 if wing else 0.79)+number*0.065
		pop.volume_db = -15.0 if wing else -10.0
		pop.play()

func _spring() -> void:
	var wing := state == State.TWIRL
	var arms := 1.0-smoothstep(0.53,0.97,age)
	var hop := sin(PI*clampf((age-0.16)/0.42,0.0,1.0))
	var squash := 0.67*smoothstep(0.0,0.055,age)*(1.0-smoothstep(0.115,0.23,age))
	squash += -0.22*_pulse(age,0.24,0.12)+0.18*_pulse(age,0.60,0.10)-0.06*_pulse(age,0.74,0.10)
	if wing: squash *= 0.26
	pose_actor(0,0)
	visitor.scale = Vector3(1+0.6*squash,1-squash,1+0.6*squash)*(0.01-number*0.0004)
	visitor.position.y = hop*(0.18 if wing else 0.57)
	visitor.rotation.y = facing
	if wing:
		visitor.rotation.y += spin*TAU*2.0*(1.0-pow(1.0-minf(age/0.83,1.0),2))
		visitor.torso.rotation.z += spin*0.24*arms
	visitor.shoulder.rotation.z += (1.40 if wing else 2.26)*arms
	visitor.free_arm.rotation.z -= (1.40 if wing else 2.26)*arms
	visitor.head.rotation.z += sin(age*22.0)*0.36*arms
	if age>=1.0:
		_neutral()
		_enter(State.RETURN)

func toss(v: Vector3) -> void:
	flinch = 0.0
	_enter(State.TUMBLE)
	_neutral()
	moving = 0.0
	bounces = 0
	spin = 0.0
	var forward := Vector3(v.x,0,v.z).normalized()
	var speed := clampf(v.length(),4.0,65.0)
	# A boosted pass carries them far enough past the reeds to paddle back.
	var extra := clampf((speed-38.0)*0.68,0.0,6.0)
	flight = forward*(6.0+0.28*speed+extra)+Vector3.UP*(7.4+0.11*speed)
	flight += forward.cross(Vector3.UP)*(2.5 if number!=1 else -2.5)
	facing = atan2(-forward.x,-forward.z)
	if pop:
		pop.pitch_scale = 1.0+number*0.095
		pop.volume_db = -14.0
		pop.play()

func _tumble(dt: float) -> void:
	if age<0.075:
		var squash := sin(PI*age/0.075)
		visitor.scale = Vector3(1+0.28*squash,1-0.39*squash,1+0.28*squash)*(0.01-number*0.0004)
		return
	flight.y -= 18.5*dt
	position += flight*dt
	var ground: float = field.height(position.x,position.z)
	spin += (8.8-1.3*bounces)*dt
	var y := maxf(ground,WATER)
	var up := smoothstep(0.0,0.44,position.y-y)
	var pivot := Vector3.UP*1.25
	var turn := Basis(Vector3.UP,facing)*Basis(Vector3.RIGHT,-spin)*Basis(Vector3.BACK,sin(age*7)*0.53)
	visitor.scale = Vector3.ONE*(0.01-number*0.0004)
	visitor.quaternion = Quaternion(Vector3.UP,facing).slerp(turn.get_rotation_quaternion(),up)
	visitor.position = pivot-visitor.quaternion*pivot
	visitor.shoulder.rotation.z = 1.64+0.61*sin(age*16)
	visitor.free_arm.rotation.z = -1.45+0.78*cos(age*21)
	legs.set_shader_parameter("running",up)
	legs.set_shader_parameter("stride",age*18)
	if position.y>y or flight.y>0: return
	position.y = y
	if ground<WATER:
		_neutral()
		_enter(State.SWIM)
		return
	bounces += 1
	if bounces>=3:
		_neutral()
		_enter(State.DIZZY)
	else:
		flight.y = -flight.y*0.45
		flight.x *= 0.63
		flight.z *= 0.63
