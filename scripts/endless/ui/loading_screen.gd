extends CanvasLayer
## The loading screen: the title's dark veil with the game's name where the
## title draws it and a tagline under it, a mountain ridge made left to right
## along the foot as the work goes, and over its low end one small biplane
## seen nose-on, banking, bobbing and now and then rolling, so a frame that is
## drawn always shows the game alive.
##
## It stands on the root, over every scene, from the boot (studies/boot.gd,
## the game's resources loaded on a thread) through the world's build
## (scripts/endless/boot_steps.gd, `_ready` cut into steps with a frame drawn
## between them) and the first frames of the title or the flight, while the
## shaders' pipelines compile and the maps round the eye are made. It goes when
## the frames have settled (`_settled`), not on a timer; SETTLE_CAP s after the
## world stands it goes regardless and says so.
##
## The ridge is the work it can count: the load's own progress
## (ResourceLoader), then the build's steps done; settling stands it whole.
## The step labels and pipelines compiled are kept for its leave line, not
## drawn.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")

## The veil the title opens under (title_menu.gd VEIL_COL), so the title's
## own veil takes over where this one leaves.
const VEIL_COL := Color("0b0e12")
const GAME_NAME: String = preload("res://scripts/endless/ui/menu_base.gd").GAME_NAME
## Settled: SETTLE_FRAMES frames running with none over SETTLE_MS and no
## pipeline compiled, after at least SETTLE_MIN s of frames.
const SETTLE_FRAMES := 30
const SETTLE_MS := 40.0
const SETTLE_MIN := 0.4
const SETTLE_CAP := 20.0
## The fade out, s.
const FADE := 0.45
## The bar's shares: the load, then the build.
const LOAD_SHARE := 0.4
const TAGLINE := "A wilderness you can fly"
## The plane's clock steps at most this much a frame, s; a roll lasts ROLL_TIME s.
const FLY_STEP := 1.0/20.0
const ROLL_TIME := 1.7
## The ridge the progress makes: (along, height) in 0..1, low under the plane.
const RIDGE: Array[Vector2] = [Vector2(0.0,0.04),Vector2(0.05,0.16),Vector2(0.1,0.3),Vector2(0.14,0.23),Vector2(0.2,0.47),Vector2(0.25,0.39),Vector2(0.31,0.7),Vector2(0.35,0.57),Vector2(0.39,0.65),Vector2(0.45,0.37),Vector2(0.52,0.55),Vector2(0.58,1.0),Vector2(0.62,0.8),Vector2(0.66,0.87),Vector2(0.72,0.48),Vector2(0.78,0.6),Vector2(0.84,0.34),Vector2(0.9,0.24),Vector2(0.95,0.13),Vector2(1.0,0.04)]

## The one standing, if any.
static var current: Node = null
## True once the boot made one: a scene stood again later in this run (the
## pause menu's Quit to title) is covered too (boot_steps.gd).
static var used := false

var phase := "load"
var label := "Loading"
var detail := ""
## The work's share done (the boot's load, then the build's steps), and the
## ridge's shown share gliding after it.
var progress := 0.0
var _shown := 0.0
var _age := 0.0
## The plane's clock (s) and its next roll's start on it.
var _fly := 0.0
var _roll_at := -1.0
var _roll_dir := 1.0
var _rng := RandomNumberGenerator.new()
var _fade := 1.0
var _leaving := false
var _settling := false
var _settle_age := 0.0
var _calm := 0
var _last_us := 0
var _compiled := 0.0
var _compiled_total := 0
var _born_ms := 0
var _times := {}
var _view: Control
## Callables that hold the screen up while any returns true (boot_steps.gd: the
## sea's and clouds' first maps still on their workers).
var holds: Array[Callable] = []

## The screen, made on the root if none stands.
static func ensure(tree: SceneTree) -> Node:
	if current != null and is_instance_valid(current): return current
	var s: CanvasLayer = load("res://scripts/endless/ui/loading_screen.gd").new()
	tree.root.add_child.call_deferred(s)
	current = s
	used = true
	return s

func _init() -> void:
	name = "LoadingScreen"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.draw.connect(_draw_view)
	add_child(_view)
	_born_ms = Time.get_ticks_msec()

func _exit_tree() -> void:
	if current == self: current = null

## Phase "load": `f` of the game's resources loaded.
func loaded(f: float) -> void:
	phase = "load"
	label = "Loading"
	detail = "the game"
	progress = LOAD_SHARE*clampf(f,0.0,1.0)

## Phase "build": step `i` of `n` begun, `what` it makes.
func building(i: int, n: int, what: String) -> void:
	if phase != "build": _times["load"] = Time.get_ticks_msec()-_born_ms
	phase = "build"
	label = "Building the world"
	detail = what
	progress = LOAD_SHARE+(1.0-LOAD_SHARE)*clampf(float(i)/maxf(float(n),1.0),0.0,1.0)

## The world stands: from here it waits for the frames to settle.
func settle() -> void:
	if _settling: return
	_times["build"] = Time.get_ticks_msec()-_born_ms-int(_times.get("load",0))
	_settling = true
	_settle_age = 0.0
	_calm = 0
	_compiled = _compiles()
	phase = "settle"
	label = "Warming up"
	detail = "shaders"
	progress = 1.0
	# Above whatever the scene put on the root since: its input comes here first.
	if get_parent() != null: get_parent().move_child.call_deferred(self,-1)

func _compiles() -> float:
	return Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)+Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)+Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)+Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)+Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)

func _input(event: InputEvent) -> void:
	# Nothing reaches the title under it (its rows would take a press).
	if visible and not _leaving: get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_age += delta
	var now := Time.get_ticks_usec()
	var ms := (now-_last_us)/1000.0 if _last_us > 0 else 0.0
	_last_us = now
	_advance_fly(ms/1000.0)
	_shown = lerpf(_shown,progress,1.0-exp(-minf(ms/1000.0,0.25)*3.0)) if progress >= _shown else progress
	if _settling and not _leaving:
		_settle_age += minf(delta,0.1)
		var c := _compiles()
		var fresh := int(c-_compiled)
		_compiled = c
		_compiled_total += fresh
		detail = "shaders · %d" % _compiled_total if _compiled_total > 0 else "shaders"
		_calm = _calm+1 if fresh == 0 and ms < SETTLE_MS and not _held() else 0
		var waited := (Time.get_ticks_msec()-_born_ms)/1000.0
		if _calm >= SETTLE_FRAMES and _settle_age >= SETTLE_MIN: _leave("settled")
		elif _settle_age >= SETTLE_CAP: _leave("cap of %.0f s reached" % SETTLE_CAP)
	if _leaving:
		_fade = maxf(0.0,_fade-delta/FADE)
		if _fade <= 0.0:
			queue_free()
			return
	_view.queue_redraw()

func _held() -> bool:
	for h: Callable in holds:
		if h.is_valid() and h.call(): return true
	return false

func _leave(why: String) -> void:
	_leaving = true
	var total := Time.get_ticks_msec()-_born_ms
	var load_ms := int(_times.get("load",0))
	var build_ms := int(_times.get("build",0))
	print("loading screen: %s after %.1f s (load %.1f s, build %.1f s, settle %.1f s, %d pipelines)" % [why,total/1000.0,load_ms/1000.0,build_ms/1000.0,(total-load_ms-build_ms)/1000.0,_compiled_total])

## Gone (or going): true once nothing is covered.
func leaving() -> bool:
	return _leaving

func _draw_view() -> void:
	var v := _view
	var size := v.size
	var s := Kit.scale_of(size)
	var a := _fade
	v.draw_rect(Rect2(Vector2.ZERO,size),Color(VEIL_COL,a))
	_draw_name(v,s,a)
	_draw_ridge(v,size,s,a)
	_draw_plane(v,size-Vector2(150.0,196.0)*s,s,a)

## The progress as a mountain range made left to right along the foot of the
## screen: one fixed ridge line, the made part in cream over a faint fill, the
## rest a ghost, a gilt point where it is being made.
func _draw_ridge(v: Control, size: Vector2, s: float, a: float) -> void:
	var x0 := 72.0*s
	var x1 := size.x-72.0*s
	var base := size.y-56.0*s
	var hgt := 96.0*s
	var pts := PackedVector2Array()
	for p: Vector2 in RIDGE:
		pts.append(Vector2(lerpf(x0,x1,p.x),base-hgt*p.y))
	v.draw_polyline(pts,Color(Kit.CREAM,0.07*a),1.5*s,true)
	var f := clampf(_shown,0.0,1.0)
	if f <= 0.0: return
	var xr := lerpf(x0,x1,f)
	var made := PackedVector2Array([pts[0]])
	for i in range(1,pts.size()):
		var p0 := pts[i-1]
		var p1 := pts[i]
		var tip := p1 if p1.x <= xr else p0.lerp(p1,(xr-p0.x)/maxf(p1.x-p0.x,0.001))
		# The fill under each piece: a quad down to the ground, always convex.
		v.draw_colored_polygon(PackedVector2Array([p0,tip,Vector2(tip.x,base),Vector2(p0.x,base)]),Color(Kit.CREAM,0.06*a))
		made.append(tip)
		if p1.x > xr: break
	v.draw_line(Vector2(x0,base),Vector2(xr,base),Color(Kit.CREAM,0.3*a),1.0*s,true)
	v.draw_polyline(made,Color(Kit.CREAM,0.85*a),1.5*s,true)
	if f < 1.0: v.draw_circle(made[made.size()-1],2.5*s,Color(Kit.GOLD,0.9*a),true,-1.0,true)

## The clock the plane flies on: real time, each step clamped, so a long
## frame while the world builds doesn't throw the plane round.
func _advance_fly(dt: float) -> void:
	_fly += clampf(dt,0.0,FLY_STEP)
	if _roll_at < 0.0: _roll_at = _fly+_rng.randf_range(5.0,8.0)
	if _fly >= _roll_at+ROLL_TIME:
		_roll_at = _fly+_rng.randf_range(8.0,15.0)
		_roll_dir = 1.0 if _rng.randf() < 0.5 else -1.0

## A small biplane seen nose-on, centred at `at`: banking left and right as if
## turning on two slow swells, bobbing, now and then one whole roll. Flat
## shapes in the title's cream with a little gilt.
func _draw_plane(v: Control, at: Vector2, s: float, a: float) -> void:
	var t := _fly
	var bank := deg_to_rad(15.0*sin(t*TAU/7.3)+8.0*sin(t*TAU/3.4+1.3))
	var lift := 0.0
	var u := clampf((t-_roll_at)/ROLL_TIME,0.0,1.0)
	if u > 0.0 and u < 1.0:
		bank += _roll_dir*TAU*(0.5-0.5*cos(PI*u))
		lift = -5.0*sin(PI*u)
	# Bob on the air, and slide a little towards the low wing as it turns.
	var off := Vector2(-7.0*cos(t*TAU/7.3),4.0*sin(t*TAU/2.6)+1.5*sin(t*TAU/4.1)+lift)
	v.draw_set_transform(at+off*s,bank,Vector2(s,s)*1.25)
	var col := Color(Kit.CREAM,a)
	var soft := Color(Kit.CREAM,0.6*a)
	var gilt := Color(Kit.GOLD,0.9*a)
	# Behind: the tailplane and the fin standing over the fuselage.
	v.draw_colored_polygon(PackedVector2Array([Vector2(-15,-3.5),Vector2(15,-3.5),Vector2(15,-1.5),Vector2(-15,-1.5)]),soft)
	v.draw_colored_polygon(PackedVector2Array([Vector2(-2.2,-4),Vector2(-1.4,-34),Vector2(1.4,-34),Vector2(2.2,-4)]),col)
	# The wings, tips raised a touch; the top wing's gilt leading edge.
	v.draw_colored_polygon(PackedVector2Array([Vector2(-48,-19),Vector2(0,-16.5),Vector2(48,-19),Vector2(48,-15.5),Vector2(0,-13),Vector2(-48,-15.5)]),col)
	v.draw_colored_polygon(PackedVector2Array([Vector2(-47,-15.6),Vector2(0,-13.1),Vector2(47,-15.6),Vector2(47,-14.4),Vector2(0,-11.9),Vector2(-47,-14.4)]),gilt)
	v.draw_colored_polygon(PackedVector2Array([Vector2(-44,4),Vector2(0,7),Vector2(44,4),Vector2(44,7.5),Vector2(0,10.5),Vector2(-44,7.5)]),col)
	# Struts: a pair out on each wing, and the cabane over the cowl.
	for x: float in [-31.0,-27.0,27.0,31.0]:
		v.draw_line(Vector2(x,-14.0),Vector2(x,5.5),soft,1.3,true)
	v.draw_line(Vector2(-6,-6),Vector2(-8,-13.5),soft,1.3,true)
	v.draw_line(Vector2(6,-6),Vector2(8,-13.5),soft,1.3,true)
	# The gear: legs splayed out to two narrow wheels.
	for side: float in [-1.0,1.0]:
		v.draw_line(Vector2(3.5*side,8.0),Vector2(11.0*side,21.0),soft,1.4,true)
		var wheel := PackedVector2Array()
		for i in 12:
			var ang := TAU*float(i)/12.0
			wheel.append(Vector2(11.5*side+2.6*cos(ang),22.5+4.6*sin(ang)))
		v.draw_colored_polygon(wheel,col)
	v.draw_line(Vector2(-11,19),Vector2(11,19),soft,1.2,true)
	# The round cowl, its dark mouth and a gilt hub.
	v.draw_circle(Vector2.ZERO,10.0,col,true,-1.0,true)
	v.draw_circle(Vector2.ZERO,6.6,Color(VEIL_COL,a),true,-1.0,true)
	v.draw_circle(Vector2.ZERO,2.6,gilt,true,-1.0,true)
	# The propeller: a faint disc, its rim, and the blades' blur sweeping round.
	v.draw_circle(Vector2.ZERO,17.0,Color(Kit.CREAM,0.1*a),true,-1.0,true)
	v.draw_arc(Vector2.ZERO,17.0,0.0,TAU,40,Color(Kit.CREAM,0.22*a),1.0,true)
	var spin := t*19.0
	for i in 2:
		var d := Vector2.from_angle(spin+PI*float(i))
		v.draw_line(d*3.0,d*16.5,Color(Kit.CREAM,0.5*a),2.2,true)
		var d2 := Vector2.from_angle(spin+PI*float(i)-0.35)
		v.draw_line(d2*3.0,d2*16.0,Color(Kit.CREAM,0.2*a),2.0,true)
	v.draw_set_transform(Vector2.ZERO)

## The name as the title draws it (title_menu.gd `_draw_name`), so the title's
## name stands where this one was when the screen goes; under it, quietly in
## the same face, the tagline.
func _draw_name(v: Control, s: float, a: float) -> void:
	var at := Vector2(72.0,86.0)*s
	Kit.text(v,Kit.SERIF,GAME_NAME,at+Vector2(0.0,maxf(1.0,roundf(s))),46.0,s,0.2,Color(Kit.NIGHT,0.6),0.0,a)
	Kit.text(v,Kit.SERIF,GAME_NAME,at,46.0,s,0.2,Kit.CREAM,0.0,a)
	Kit.text(v,Kit.SERIF,TAGLINE,Vector2(74.0,124.0)*s,17.0,s,0.12,Color(Kit.CREAM,0.72),0.0,a)
