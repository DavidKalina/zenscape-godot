extends RefCounted
## Contact between the plane figure and a spectator.
enum Hit { MISS, BODY, WING }
const PROBES := [Vector3(0,0,-0.55),Vector3(0,0,0.3),Vector3(0.2,-0.41,-0.28),Vector3(-0.2,-0.41,-0.28)]

# Sweep the spinner, wheels and both wings between actual figure poses, so
# a fast pass counts even when neither frame ends inside the camper.
static func touch(feet: Vector3, previous: Transform3D, now: Transform3D, top := 2.23) -> Hit:
	if feet.distance_squared_to(now.origin)>pow(8.0+previous.origin.distance_to(now.origin),2): return Hit.MISS
	for probe in PROBES:
		if _swept(previous,feet,probe,now,top): return Hit.BODY
	for y in [-0.1,0.31]:
		for i in range(-4,5):
			if _swept(previous,feet,Vector3(0.175*i,y,0),now,top):
				return Hit.BODY if absi(i)<=1 else Hit.WING
	return Hit.MISS

static func _swept(previous: Transform3D, feet: Vector3, probe: Vector3, now: Transform3D, top: float) -> bool:
	var pair := Geometry3D.get_closest_points_between_segments(previous*probe,now*probe,
			feet+Vector3.UP*0.32,feet+Vector3.UP*top)
	return pair[0].distance_squared_to(pair[1])<0.42*0.42

static func bounce(game, speed: float, wing: bool, side: float) -> void:
	var strength := clampf(speed/36.0,0.24,1.1)
	if game.hand_landing.flying():
		var lift := (3.5 if wing else 19.0)*strength
		var yaw := -side*(0.014 if wing else 0.031)*strength
		game.plane.knock(0.99 if wing else 0.96,Vector3.UP*lift,yaw)
	var kick := strength*(0.42 if wing else 1.0)
	game.feel_hit(0.016*kick,3.5*kick)
	game.rumble.knock(Vector3(0.40*kick,0.58*kick,0.14))

# A short pitched spring with a soft attack.
static func boing() -> AudioStreamWAV:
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
