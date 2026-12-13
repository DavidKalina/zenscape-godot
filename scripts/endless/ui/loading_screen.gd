extends CanvasLayer
## The loading screen: the title's dark veil with the game's name where the
## title draws it, and a small cream slip lower left (where the title's slip
## comes) saying what is being made, over a track that fills as the work is
## measured and a red tick that never stops running along it, so a frame that
## is drawn always shows the game alive.
##
## It stands on the root, over every scene, from the boot (studies/boot.gd,
## the game's resources loaded on a thread) through the world's build
## (scripts/endless/boot_steps.gd, `_ready` cut into steps with a frame drawn
## between them) and the first frames of the title or the flight, while the
## shaders' pipelines compile and the maps round the eye are made. It goes when
## the frames have settled (`_settled`), not on a timer; SETTLE_CAP s after the
## world stands it goes regardless and says so.
##
## The bar is the work it can count: the load's own progress (ResourceLoader),
## then the build's steps done. Settling has no total, so the bar stands full
## and the label counts the pipelines compiled.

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

## The one standing, if any.
static var current: Node = null
## True once the boot made one: a scene stood again later in this run (the
## pause menu's Quit to title) is covered too (boot_steps.gd).
static var used := false

var phase := "load"
var label := "Loading"
var detail := ""
var progress := 0.0
var _shown := 0.0
var _age := 0.0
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
	_shown = lerpf(_shown,progress,1.0-exp(-delta*8.0)) if progress >= _shown else progress
	if _settling and not _leaving:
		_settle_age += minf(delta,0.1)
		var c := _compiles()
		var fresh := int(c-_compiled)
		_compiled = c
		_compiled_total += fresh
		detail = "shaders · %d" % _compiled_total if _compiled_total > 0 else "shaders"
		_calm = _calm+1 if fresh == 0 and ms < SETTLE_MS else 0
		var waited := (Time.get_ticks_msec()-_born_ms)/1000.0
		if _calm >= SETTLE_FRAMES and _settle_age >= SETTLE_MIN: _leave("settled")
		elif _settle_age >= SETTLE_CAP: _leave("cap of %.0f s reached" % SETTLE_CAP)
	if _leaving:
		_fade = maxf(0.0,_fade-delta/FADE)
		if _fade <= 0.0:
			queue_free()
			return
	_view.queue_redraw()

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
	# The slip where the title's comes: 204 wide, its foot 78 over the bottom.
	var arrival := Kit.slip_in(_age)
	var sa := arrival.y*a
	var h := 92.0*s
	var slip := Rect2(72.0*s-arrival.x*s,size.y-78.0*s-h,204.0*s,h)
	Kit.slip(v,slip,s,sa,Kit.GRAIN_A,true)
	var x := slip.position.x+Kit.LABEL_X*s
	Kit.text(v,Kit.NUM,label,Vector2(x,slip.position.y+28.0*s),17.0,s,0.02,Kit.INK,0.0,sa)
	Kit.text(v,Kit.MED,detail,Vector2(x,slip.position.y+50.0*s),13.0,s,0.04,Kit.DIM,0.0,sa)
	# The track: ink up to what is done, the rest faint; the tick runs on.
	var track_y := slip.position.y+70.0*s
	var x1 := Kit.slip_edge(slip,s,track_y)-26.0*s
	Kit.hair(v,Vector2(x,track_y),x1,s,Color(Kit.TRACK,Kit.TRACK.a*sa),2.0)
	var fill := x+(x1-x)*clampf(_shown,0.0,1.0)
	Kit.hair(v,Vector2(x,track_y),fill,s,Color(Kit.INK,sa),2.0)
	# The tick sweeps the whole track and back, eased at its ends.
	var t := 0.5-0.5*cos(_age*TAU/1.6)
	var tx := lerpf(x,x1-5.0*s,t)
	Kit.slant(v,Rect2(tx,track_y-7.0*s,4.0*s,14.0*s),Color(Kit.TICK,sa))

## The name as the title draws it (title_menu.gd `_draw_name`), so the title's
## name stands where this one was when the screen goes.
func _draw_name(v: Control, s: float, a: float) -> void:
	var at := Vector2(72.0,86.0)*s
	var w := Kit.text_w(Kit.SERIF,GAME_NAME,46.0,s,0.2)-roundf(46.0*s*0.2)
	Kit.text(v,Kit.SERIF,GAME_NAME,at+Vector2(0.0,maxf(1.0,roundf(s))),46.0,s,0.2,Color(Kit.NIGHT,0.6),0.0,a)
	Kit.text(v,Kit.SERIF,GAME_NAME,at,46.0,s,0.2,Kit.CREAM,0.0,a)
	var line_y := 121.0*s
	Kit.hair(v,Vector2(74.0*s,line_y),72.0*s+w-18.0*s,s,Color(Kit.CREAM,a),2.0)
	# The gilt flag breathes while the work goes on.
	var glow := 0.55+0.45*(0.5+0.5*sin(_age*TAU/2.4))
	Kit.slant(v,Rect2(72.0*s+w-11.0*s,115.0*s,5.0*s,11.0*s),Color(Kit.GOLD,a*glow))
