extends "res://scripts/endless/spectator_flyby_actor.gd"
## One person in the park (park_people.gd): waves at
## a plane coming near, cheers a stunt and holds its photo until the pilot
## lands beside them. Posed only while the plane is near.

const GREET_RANGE := 155.0

## Plain names, for the photo's caption.
var label := ""
## The glyphs they mime in order (park_people_cue.gd). Empty asks for nothing.
var ask: Array[String] = []
var skim_gap := preload("res://scripts/endless/skim_pass.gd").GAP
var home := Vector3.ZERO
## Something tall beside them the camera window should look past.
var avoid := Vector3.INF
## How many of `ask` are done.
var done := 0
## A photo is waiting to be handed over, of `stunt`.
var photo := false
var stunt := ""
## The celebration's clock (pose_actor's t from 4.46), < 0 when not cheering.
var cheer := -1.0
## A small reaction: one arm up, its clock (< 0 none).
var nod := -1.0
## Waving at an approaching plane.
var greeting := false
var excitement := 0
# Kept separate from cheer. The latter controls the shutter
# and whether a ground photographer can hand over the print.
var ovation := -1.0
var audible := false
var near := false
const FieldCamera = preload("res://scripts/endless/park_camera.gd")
var camera: FieldCamera
var running := 0.0
var stride := 0.0
var travel := 0.0
var inspect := 0.0
var wave_length := 1.15
var _idle := 0.0

func ready_camera() -> FieldCamera:
	if camera == null:
		camera = FieldCamera.new()
		camera.build(visitor)
	return camera

func setup_person(who: String, at: Vector3, wants: Array[String]) -> void:
	label = who
	wave_length = 0.85+0.12*posmod(who.hash(),5)
	_idle = float(posmod(who.hash(),31))
	home = at
	ask = wants
	position = at
	build_flyby_actor()
	pose_actor(0.0,0)

func respond(level: int) -> void:
	if level == excitement: return
	var rising := level > excitement
	excitement = level
	if level == 0:
		ovation = -1.0
	elif rising and cheer < 0.0:
		if level == 2:
			wave_back()
		elif level == 3:
			ovation = 4.46
			salute_time = -1.0
			nod = -1.0

## Big: the full jump, cheer and claps.
func celebrate(with_flourish: bool) -> void:
	ovation = -1.0
	cheer = 4.46
	salute_time = -1.0
	nod = -1.0
	if with_flourish: play_flourish()

## Medium: the turn, two-handed wave and hop (spectator_actor `salute`).
func wave_back() -> void:
	if cheer >= 0.0 or ovation >= 0.0: return
	salute_time = 0.0
	nod = -1.0

## Small: one arm up for a moment.
func raise_arm() -> void:
	if cheer >= 0.0 or ovation >= 0.0 or salute_time >= 0.0: return
	nod = 0.0

func busy() -> bool:
	return reacting() or cheer >= 0.0 or salute_time >= 0.0 or nod >= 0.0

func pose(dt: float, eye: Vector3, plane: Vector3, rolling: bool) -> void:
	var t := 0.0
	if cheer >= 0.0:
		var before := cheer
		if not reacting(): cheer += dt
		play_claps(before,cheer)
		t = cheer
		if cheer >= finish: cheer = -1.0
	elif ovation >= 0.0:
		if not reacting():
			if audible: play_claps(ovation,ovation+dt)
			ovation += dt
		t = ovation
		if ovation >= finish: ovation = -1.0
	elif greeting or excitement > 0:
		# The wave's loop from the bridge study (spectator_pass `step`).
		t = 2.5-3.0*TAU/10.5+fmod(Time.get_ticks_msec()*0.001+_idle,3.0*TAU/10.5)
		if rolling and not ask.is_empty() and ask[mini(done,ask.size()-1)] == "roll": t = 3.55
	pose_actor(t,0,running,stride)
	if excitement > 0 and cheer < 0.0 and ovation < 0.0 and not reacting():
		# Lean towards the approaching plane. Keep the second hand up
		# after the big salute until the pilot has flown past.
		visitor.torso.rotation.x += 0.06*excitement
		visitor.head.rotation.y *= 0.2
		if excitement >= 2:
			visitor.free_arm.rotation.z = -2.28+0.20*sin(t*10.5)
			other_elbow.rotation.z = -0.42-0.33*sin(t*10.5-0.3)
	var offset := plane-position
	var aiming := camera != null and camera.lift > 0.5
	var yaw := lerp_angle(atan2(offset.x,offset.z),travel,smoothstep(0.0,0.5,running))
	facing = lerp_angle(facing,yaw,minf(1.0,dt*(11.0 if aiming or running>0.0 else 2.5)))
	visitor.rotation.y = facing
	var flat := Vector2(offset.x,offset.z).length()
	visitor.head.rotation.x -= clampf((offset.y-2.3)/maxf(flat,1.0),-0.5,0.45)
	if t == 0.0 and running == 0.0 and not reacting():
		_idle += dt
		visitor.torso.rotation.z += 0.046*sin(_idle*1.5)
		visitor.torso.rotation.x += 0.026*sin(_idle*2.7)
		visitor.head.rotation.y += 0.24*sin(_idle*2.1)
		visitor.head.rotation.x += 0.08*cos(_idle*3.1)
	if salute_time >= 0.0:
		salute_time += dt
		if salute_time >= 1.7: salute_time = -1.0
	if running == 0.0 and inspect == 0.0: salute(eye)
	if nod >= 0.0:
		nod += dt
		var up := smoothstep(0.0,0.22,nod)*(1.0-smoothstep(0.95,1.3,nod))
		visitor.shoulder.rotation.z = lerpf(visitor.shoulder.rotation.z,2.5,up)
		visitor.elbow.rotation.z = lerpf(visitor.elbow.rotation.z,0.25+0.2*sin(nod*12.0),up)
		visitor.head.rotation.x -= 0.1*up
		if nod >= 1.3: nod = -1.0
	if inspect > 0.0:
		visitor.torso.rotation.x += 0.64*inspect
		visitor.head.rotation.x -= 0.38*inspect
		visitor.head.rotation.z += 0.32*inspect
		visitor.torso.position += Vector3(0,-19,-8)*inspect
		legs.set_shader_parameter("dip",19.0*inspect)
		visitor.shoulder.rotation.x -= 1.32*inspect
		visitor.elbow.rotation.x -= 0.55*inspect
	if camera != null:
		if reacting(): camera.reset()
		else: camera.pose(dt,self,-clampf(atan2(offset.y-2.3,flat),-0.55,1.1),cheer>=0.0 or ovation>=0.0)
	pose_contact(dt)

func calm() -> void:
	if camera != null: camera.reset()
	reset_contact()
	cheer = -1.0
	salute_time = -1.0
	nod = -1.0
	greeting = false
	respond(0)
	stop_celebration()
	pose_actor(0.0,0)
