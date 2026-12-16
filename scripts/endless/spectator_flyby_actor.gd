extends "res://scripts/endless/spectator_actor.gd"
## Shared wing contact, rebound and hat catch for spectators in flight.
const Contact = preload("res://scripts/endless/spectator_contact.gd")
var facing := 0.0
var previous := Transform3D.IDENTITY
var fresh := true
var spring := 0.0
var wing := false
var spin := 1.0
var pop: AudioStreamPlayer
var hat := preload("res://scripts/endless/bridge_hat.gd").new()

func build_flyby_actor() -> void:
	visitor.movable_hat = true
	build_actor(0.01,true)
	if FlightSound.wanted():
		pop = AudioStreamPlayer.new()
		pop.stream = Contact.boing()
		pop.bus = FlightSound.SFX
		add_child(pop)

func reset_contact() -> void:
	fresh = true
	hat.reset(visitor)
	spring = 0.0
	visitor.scale = Vector3.ONE*0.01
	if pop: pop.stop()

func reacting() -> bool:
	return spring > 0.0 or hat.time >= 0.0

func pose_contact(dt: float) -> void:
	if spring>0.0: spring_pose(1.0-spring,wing,spin,facing,0.01)
	if hat.time>=0.0:
		hat.pose(self,dt)

## True on the frame a new reaction takes over the pose.
func check_contact(dt: float, game, top := 2.23) -> bool:
	var now: Transform3D = game.plane_figure.global_transform
	var velocity: Vector3 = game.plane.velocity
	var start := now if fresh else previous
	fresh = false
	previous = now
	if spring>0.0:
		spring = maxf(0.0,spring-dt)
		if spring==0.0: visitor.scale = Vector3.ONE*0.01
		return false
	if velocity.length_squared()<=2.25: return false
	var hit := Contact.touch(position,start,now,top)
	if hit==Contact.Hit.MISS:
		# Use the moving head and the actual wing sweep. A hiker who has
		# already reached safety keeps his hat even on a low, centered pass.
		if hat.time<0.0 and velocity.length_squared()>16.0*16.0 and game.hand_landing.flying():
			if _hat_gust(start,now):
				hat.lift(self,velocity)
				return true
		return false
	hat.reset(visitor)
	wing = hit==Contact.Hit.WING
	spin = 1.0 if (position-now.origin).dot(now.basis.x)>0.0 else -1.0
	spring = 1.0
	Contact.bounce(game,velocity.length(),wing,spin)
	if pop:
		pop.volume_db = -15.0 if wing else -10.0
		pop.pitch_scale = 1.46 if wing else 0.79
		pop.play()
	return true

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
