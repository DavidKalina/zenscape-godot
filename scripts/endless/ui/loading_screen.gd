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
	_shown = lerpf(_shown,progress,1.0-exp(-delta*8.0)) if progress >= _shown else progress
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
	# Lower right: a small slip saying what is being made, over its track, and
	# over it the little plane bobbing past a mountain and a drifting cloud,
	# the sign the game is alive (it moves every frame that is drawn).
	var arrival := Kit.slip_in(_age)
	var sa := arrival.y*a
	var h := 74.0*s
	var w := 196.0*s
	var slip := Rect2(size.x-72.0*s-w+arrival.x*s,size.y-64.0*s-h,w,h)
	_draw_scene(v,Rect2(slip.position.x,slip.position.y-118.0*s,w,104.0*s),s,a)
	Kit.slip(v,slip,s,sa,Kit.GRAIN_A,true)
	var x := slip.position.x+Kit.LABEL_X*s
	Kit.text(v,Kit.NUM,label,Vector2(x,slip.position.y+26.0*s),15.0,s,0.02,Kit.INK,0.0,sa)
	Kit.text(v,Kit.MED,detail,Vector2(x,slip.position.y+45.0*s),12.0,s,0.04,Kit.DIM,0.0,sa)
	# The track: ink up to what is done, the rest faint.
	var track_y := slip.position.y+60.0*s
	var x1 := Kit.slip_edge(slip,s,track_y)-24.0*s
	Kit.hair(v,Vector2(x,track_y),x1,s,Color(Kit.TRACK,Kit.TRACK.a*sa),2.0)
	var fill := x+(x1-x)*clampf(_shown,0.0,1.0)
	Kit.hair(v,Vector2(x,track_y),fill,s,Color(Kit.INK,sa),2.0)

## The little picture over the slip, in box `r`: a mountain's outline, a cloud
## drifting by, and a plane in side view bobbing on the air, flat shapes in
## the title's cream and gilt.
func _draw_scene(v: Control, r: Rect2, s: float, a: float) -> void:
	var base := r.position.y+r.size.y
	# The mountain: two peaks' outline and a faint fill, the ground line under.
	var m := PackedVector2Array()
	for p: Vector2 in [Vector2(0.0,1.0),Vector2(0.22,0.52),Vector2(0.31,0.62),Vector2(0.47,0.28),Vector2(0.58,0.44),Vector2(0.66,0.38),Vector2(0.86,1.0)]:
		m.append(Vector2(r.position.x+r.size.x*(0.08+0.84*p.x),base-r.size.y*0.62*(1.0-p.y)))
	v.draw_colored_polygon(m,Color(Kit.CREAM,0.06*a))
	v.draw_polyline(m,Color(Kit.CREAM,0.42*a),1.5*s,true)
	# Snow on the high peak.
	var top := m[3]
	v.draw_colored_polygon(PackedVector2Array([top,top+Vector2(-9.0,12.0)*s,top+Vector2(-3.0,9.0)*s,top+Vector2(2.0,12.5)*s,top+Vector2(7.0,8.0)*s]),Color(Kit.CREAM,0.5*a))
	v.draw_line(Vector2(r.position.x,base),Vector2(r.end.x,base),Color(Kit.CREAM,0.42*a),1.5*s,true)
	# The cloud drifts right to left behind the plane and comes round again.
	var drift := fposmod(_age*14.0*s,r.size.x+70.0*s)
	var c := Vector2(r.end.x+35.0*s-drift,r.position.y+r.size.y*0.34)
	# Mixed into the veil, not see-through, so its puffs read as one cloud.
	var cc := Color(VEIL_COL.lerp(Kit.CREAM,0.3*clampf(minf(drift,r.size.x+70.0*s-drift)/(30.0*s),0.0,1.0)),a)
	for b: Vector3 in [Vector3(-14,3,8),Vector3(-4,-2,11),Vector3(9,1,9),Vector3(18,4,6)]:
		v.draw_circle(c+Vector2(b.x,b.y)*s,b.z*s,cc,true,-1.0,true)
	v.draw_rect(Rect2(c+Vector2(-20.0,4.0)*s,Vector2(44.0,6.0)*s),cc)
	# The plane: bobbing on a slow swell, nose up as it rises.
	var bob := sin(_age*TAU/2.3)
	var at := Vector2(r.position.x+r.size.x*0.46+3.0*s*sin(_age*TAU/5.1),r.position.y+r.size.y*0.36+6.0*s*bob)
	v.draw_set_transform(at,-0.07*cos(_age*TAU/2.3),Vector2(s,s)*1.4)
	var col := Color(Kit.CREAM,a)
	# Fuselage, nose to the right.
	v.draw_colored_polygon(PackedVector2Array([Vector2(-26,-2),Vector2(-8,-4),Vector2(14,-4.5),Vector2(20,-3),Vector2(22,0),Vector2(20,3),Vector2(-6,3.5),Vector2(-26,1)]),col)
	# Tail fin and tailplane.
	v.draw_colored_polygon(PackedVector2Array([Vector2(-26,-1),Vector2(-30,-12),Vector2(-25,-12),Vector2(-17,-3)]),col)
	v.draw_colored_polygon(PackedVector2Array([Vector2(-28,0.5),Vector2(-18,0.5),Vector2(-21,2.5),Vector2(-29,2.5)]),Color(Kit.CREAM,0.75*a))
	# The wing, a gilt stripe on it; the canopy.
	v.draw_colored_polygon(PackedVector2Array([Vector2(-6,0),Vector2(8,0),Vector2(4,5),Vector2(-10,5)]),Color(Kit.CREAM,0.8*a))
	v.draw_colored_polygon(PackedVector2Array([Vector2(-14,-1),Vector2(14,-1.5),Vector2(14,0.5),Vector2(-14,1)]),Color(Kit.GOLD,0.9*a))
	# The biplane's top wing on its struts, over a small open cockpit.
	v.draw_line(Vector2(-1,-4),Vector2(1,-12),Color(Kit.CREAM,0.7*a),1.2,true)
	v.draw_line(Vector2(9,-4),Vector2(11,-12),Color(Kit.CREAM,0.7*a),1.2,true)
	v.draw_colored_polygon(PackedVector2Array([Vector2(-4,-12),Vector2(15,-12.5),Vector2(14,-15),Vector2(-2,-14.5)]),col)
	v.draw_colored_polygon(PackedVector2Array([Vector2(-10,-4),Vector2(-8,-7),Vector2(-4,-7),Vector2(-3,-4)]),Color(Kit.CREAM,0.7*a))
	# The propeller's blur, flickering.
	var spin := absf(sin(_age*41.0))
	v.draw_line(Vector2(23,-8.0*spin-1.0),Vector2(23,8.0*spin+1.0),Color(Kit.CREAM,0.55*a),1.5,true)
	# A thin trail of air behind.
	for i in 3:
		var tx := -34.0-10.0*float(i)
		v.draw_line(Vector2(tx-6.0,-3.0+3.0*float(i)),Vector2(tx,-3.0+3.0*float(i)),Color(Kit.CREAM,(0.35-0.1*float(i))*a),1.0,true)
	v.draw_set_transform(Vector2.ZERO)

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
