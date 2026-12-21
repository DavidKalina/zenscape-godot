extends "res://scripts/endless/ui/menu_base.gd"
## The title (docs/design/ui/mock/Main.dc.html, its title screen): the
## game's name top left over a hairline with its gilt flag, and a small slip
## lower left with Start, Hangar, Settings, Credits and Quit. It stands in for
## scripts/endless/main_menu.gd over the parked plane (studies/
## endless_flight.gd `_park_for_menu`; `--menus=old` keeps that one), and
## keeps its contract with the stage (scripts/endless/menu_stage.gd):
## `present` shows it under a lifting veil, `leave` fades it and stops its
## input, `picked` says "start" or "quit".

signal picked(what: String)

const CreditsPage = preload("res://scripts/endless/ui/credits_page.gd")
const Loading = preload("res://scripts/endless/ui/loading_screen.gd")

## Shot zero is the stage's orbit. The others use the same live camera and
## world, with a slow sideways move and a small counter-pan.
const SHOTS := [
	# High Falls, South Elbow gable, Hidden Valley
	{eye=Vector3(3720,174,2580), yaw=38, pitch=-20, fov=61, travel=38.0},
	{eye=Vector3(2476,1.65,5258), yaw=-29, pitch=27, fov=53, travel=1.4, ground=true},
	{eye=Vector3(3429.82,27.86,3466.32), yaw=102, pitch=-5, fov=65, travel=-5.0},
]
const HOLD := 8.0
const DIP := 0.55
var _tour := false
var _shot := 0
var _clock := 0.0
var _shade := 0.0
var _settle := 0.0

## The dark veil the game opens under, lifting over VEIL s (the old title's).
const VEIL := 1.4
const VEIL_COL := Color("0b0e12")
const LEAVE := 0.35

var _veil := 0.0
var _fade := 1.0
var _leaving := false

func _init(game: Node = null) -> void:
	super()
	host = game
	name = "TitleMenu"
	rows = [{"id":"start","label":"Start"},{"id":"hangar","label":"Hangar"},{"id":"settings","label":"Settings"},
		{"id":"credits","label":"Credits"},{"id":"quit","label":"Quit","gap":8.0}]
	active = false

## Comes in: the veil lifting, the slip arriving.
func present() -> void:
	show()
	active = true
	_leaving = false
	_fade = 1.0
	_veil = 1.0
	_tour = (host != null and "world" in host and host.world != null
			and host.world.id == "stunt_park" and host.seed == 1
			and host.field.isles() != null and not host._has_arg("--open-isles"))
	arrive(0)

## Goes: faded over LEAVE s, then hidden; no input from now.
func leave() -> void:
	_home()
	active = false
	_leaving = true

func _keep_meadow(keep: bool) -> void:
	var p: Vector3 = host.plane.position
	var at := Vector2(p.x,p.z) if keep else Vector2.INF
	host.land.parked_at = at
	if host.grass != null:
		host.grass.parked_at = at
		# Grow the next foreground in the background during this shot.
		var ahead := Vector2.INF
		if keep and _shot < SHOTS.size():
			var eye: Vector3 = SHOTS[_shot].eye
			ahead = Vector2(eye.x,eye.z)
		host.grass.pin_preview(ahead)

func _home() -> void:
	if _shot != 0: _keep_meadow(false)
	_shot = 0
	_clock = 0.0
	_settle = 0.0
	_shade = 0.0
	queue_redraw()

## Return true while the scenery camera owns the view. Start goes directly
## into the stage's local takeoff swing.
func frame_landmarks(delta: float, camera: Camera3D) -> bool:
	if not _tour or not active or page != null or is_instance_valid(Loading.current): return false
	var before := _shade
	if _settle > 0.0:
		_settle = maxf(0.0,_settle-delta)
		if host.land.settled(): _settle = 0.0
	else:
		_clock += delta
		if _clock >= HOLD+DIP:
			_shot = (_shot+1) % (SHOTS.size()+1)
			_keep_meadow(_shot != 0)
			_clock = 0.0
			# The streamer commits a limited number of meshes each frame.
			_settle = clampf(24.0*delta,0.35,1.0)
			_shade = 1.0
		elif _clock > HOLD:
			_shade = smoothstep(HOLD,HOLD+DIP,_clock)
		elif _shade > 0.0:
			_shade = 1.0-smoothstep(0.0,DIP,_clock)
	if _shade != before: queue_redraw()
	if _shot == 0: return false
	var view: Dictionary = SHOTS[_shot-1]
	var eye: Vector3 = view.eye
	if view.get("ground",false): eye.y += host.field.height(eye.x,eye.z)
	var yaw := deg_to_rad(view.yaw)
	var t := smoothstep(0.0,HOLD+DIP,_clock)-0.5
	camera.global_position = eye+Vector3(cos(yaw),0.0,sin(yaw))*view.travel*t
	camera.rotation = Vector3(deg_to_rad(view.pitch),-yaw+deg_to_rad(3.0)*signf(view.travel)*t,0)
	camera.fov = view.fov
	camera.attributes = host._flight_lens
	return true

## The row picked now (0 is Start), as the old title answered.
func selected() -> int:
	return sel

func tick(delta: float) -> void:
	if _veil > 0.0:
		_veil = maxf(0.0,_veil-delta/VEIL)
		queue_redraw()
	if _leaving:
		_fade = maxf(0.0,_fade-delta/LEAVE)
		queue_redraw()
		if _fade <= 0.0:
			_leaving = false
			hide()

func open_page(p: Control) -> void:
	_home()
	super(p)

func pick(i: int) -> void:
	match str(rows[i].id):
		"start": picked.emit("start")
		"hangar": open_hangar()
		"settings": open_settings()
		"credits": open_page(CreditsPage.new())
		"quit": picked.emit("quit")

func _draw() -> void:
	var s := k()
	# A page stands where the name does (the mock-up's pages show no name).
	if page == null:
		if _shade > 0.0: draw_rect(Rect2(Vector2.ZERO,size),Color(VEIL_COL,_shade))
		if _shot != 0:
			var clear := Color(VEIL_COL,0.0)
			draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(850,0)*s,Vector2(0,430)*s]),
				PackedColorArray([Color(VEIL_COL,0.48),clear,clear]))
		_draw_name(s,_fade)
		var arrival := Kit.slip_in(age)
		var a := arrival.y*_fade
		var h := (24.0+rows_height(32.0))*s
		var slip := Rect2(72.0*s-arrival.x*s,size.y-78.0*s-h,204.0*s,h)
		Kit.slip(self,slip,s,a,Kit.GRAIN_A,true)
		draw_rows(slip,slip.position.y+12.0*s,s,32.0,16.0,36.0,a)
		draw_footer([P_SELECT,P_CHOOSE],s,_fade)
	draw_toast(s)
	if _veil > 0.0: draw_rect(Rect2(Vector2.ZERO,size),Color(VEIL_COL,_veil))

## The name, 46 px Newsreader tracked wide, over a 2 px hairline that stops
## short of its end, where the gilt flag stands.
func _draw_name(s: float, a: float) -> void:
	var at := Vector2(72.0,86.0)*s
	var w := Kit.text_w(Kit.SERIF,place_name(),46.0,s,0.055)-roundf(46.0*s*0.055)
	# The name's two shadows: a close one, and a wide soft one (CSS 0 4px 24px).
	for i in 8:
		var off := Vector2.from_angle(TAU*float(i)/8.0)*7.0*s+Vector2(0.0,4.0*s)
		Kit.text(self,Kit.SERIF,place_name(),at+off,46.0,s,0.055,Color(Kit.NIGHT,0.05),0.0,a)
	Kit.text(self,Kit.SERIF,place_name(),at+Vector2(0.0,maxf(1.0,roundf(s))),46.0,s,0.055,Color(Kit.NIGHT,0.6),0.0,a)
	Kit.text(self,Kit.SERIF,place_name(),at,46.0,s,0.055,Kit.CREAM,0.0,a)
	var line_y := 121.0*s
	draw_rect(Rect2(74.0*s,roundf(line_y-s),w-20.0*s,maxf(roundf(2.0*s),1.0)).grow(1.0),Color(Kit.NIGHT,0.18*a))
	Kit.hair(self,Vector2(74.0*s,line_y),72.0*s+w-18.0*s,s,Color(Kit.CREAM,a),2.0)
	Kit.slant(self,Rect2(72.0*s+w-11.0*s,115.0*s,5.0*s,11.0*s),Color(Kit.GOLD,a))
