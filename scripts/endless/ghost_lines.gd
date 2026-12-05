extends Node3D
## Ghost lines (--ghost-lines, off by default): a game of HORSE against a
## recorded line, offline. A test of whether chasing a line is fun.
##
## - Setting a line. From each takeoff the flight is taped (RATE rows a
##   second: position, heading, pitch, bank, spin, speed, engine and the
##   figure's drawn size), from the moment the plane last stood still on the
##   ground, at most MOST s after the wheels leave. `fly_keep_line` (Y, the
##   pad's d-pad down) keeps the stretch taped since that takeoff as a line,
##   saved under the ghost dir (user://ghost_lines/, `--ghost-dir=`) with the
##   world's id, its map version (MAPS) and the land's height under the line
##   every PROBE_EVERY rows: a line is only flown again on the world and map it
##   was flown on, and only while the land under it is still that land.
## - The ghost. One line at a time is parked at its start (picked at random
##   among the world's lines, the samples in SAMPLES too; `--ghost-line=ID`
##   pins one), a pale plane with its owner's name over it, built within REACH
##   of the eye like a placed site. No collision.
## - The start. A low pass over it (under PASS_UP over it: within APPROACH
##   m and flying straight at it, or within PASS_R across whatever the way) or
##   landing beside it (within LAND_R; it lifts as your wheels leave,
##   skipping its roll) starts it. A pass plays its taped roll, hurried to
##   LIFT_SOON s when longer, then it flies the line at its taped pace.
## - Stay close. The plane is "with" the ghost while it is within NEAR m of
##   where the ghost is, was up to BEHIND s ago, or will be up to AHEAD s on
##   (so trailing it on its line, or a little ahead of it on its line, both
##   count). Out of that for GRACE s running and the ghost peels away: you
##   take a letter. With it to the line's end: the line's owner takes one.
##   Nothing counts until SETTLE s after the ghost's wheels leave.
## - Letters, H-O-R-S-E, per line in the ghost dir's letters.json. At five the
##   tag says who is out and both start again.
## The HUD (ghost_lines_hud.gd) shows the result in a small tilted tag by the
## plane, and while out of touch only a short draining bar.

const PlaneFigure = preload("res://scripts/plane_figure.gd")
const PlaneGroundScale = preload("res://scripts/plane_ground_scale.gd")
const LaunchArgs = preload("res://scripts/launch_args.gd")
const Hud = preload("res://scripts/endless/ghost_lines_hud.gd")

const SAMPLES := "res://assets/ghost_lines/"
const FORMAT := 1
## Each world's map version: bump it when a world's land is reshaped and
## its old lines should go. (The land probe catches the rest.)
const MAPS := {"nahanni":1}
const RATE := 20.0
const MOST := 90.0
## The longest ground roll kept before the lift, from the last stop (s).
const ROLL_MOST := 20.0
## A plane slower than this on the ground stands still (m/s).
const STOP := 0.8
## A line shorter than this in the air is not kept (s).
const SHORTEST := 3.0
const PROBE_EVERY := 20
## How far the land under a line may have moved before it is dropped (m).
const PROBE_SLACK := 1.5
## The columns of a row.
const COLS := ["t","x","y","z","heading","pitch","bank","spin","speed","engine","size","ground"]

## The parked plane is built within REACH of the eye and freed past REACH+SLACK.
const REACH := 2600.0
const SLACK := 300.0
## The low pass: within PASS_R across and up to PASS_UP over the parked plane.
const PASS_R := 45.0
const PASS_UP := 45.0
## Coming in low at it: it goes from APPROACH m out when you are aimed within
## acos(APPROACH_AIM) of it.
const APPROACH := 150.0
const APPROACH_AIM := 0.97
## After a park the player must have been this far away before a pass counts.
const AWAY := 160.0
## Landing beside it: on the ground within LAND_R.
const LAND_R := 90.0
## The ghost's wheels leave at most this long after the start (s).
const LIFT_SOON := 3.0

## Stay close.
const NEAR := 45.0
const BEHIND := 3.0
const AHEAD := 2.0
const GRACE := 3.0
const SETTLE := 3.0
## Losing it: how long it takes to peel away and go (s); then how long until
## the next line is parked.
const PEEL := 4.0
const SIT := 5.0

const WORD := "HORSE"

## Pale silver-blue all over, a sky-blue trim: never the player's
## terracotta, cream and teal, and light enough to read against the valley.
const LIVERY := {"body":Color("dfe8ee"),"dark":Color("9fb6c4"),"trim":Color("4fb0d9"),"wing":Color("f4f8fa"),"wear":0.0}

## What a PlaneFigure reads of a flight.
class Pose extends RefCounted:
	var position := Vector3.ZERO
	var heading := 0.0
	var pitch := 0.0
	var bank := 0.0
	var spin := 0.0
	var speed := 0.0
	var engine := 1.0
	var roofed := false
	var size := 1.0
	var ground := false

var game: Node
var dir := "user://ghost_lines/"
## The lines for this world: {id, owner, sample, rows (Array of PackedFloat32Array), lift, end, path}.
var lines: Array = []
## The line parked or flying now ({} with none).
var line := {}
## parked, roll, chase, peel, sit, none
var state := "none"
## The ghost's time along its line (s), and its clock's rate before the lift.
var t := 0.0
var _pre_rate := 1.0
var pose := Pose.new()
var figure: Node3D
var label: Label3D
var _away := false
var _armed_land := false
var _slowest := INF
var _wait := 0.0
var _peel_turn := 1.0
## How it is going: the gap now (m, to the nearest of the line's window), the
## time out of touch, lost or not.
var gap := 0.0
var out := 0.0
var lost := false
## For drivers: how the last start went {how, wait (s from the start to the
## lift), at (s on the flight clock)} and the last result {line, matched, you, them}.
var last_start := {}
var last_result := {}
var started := 0
var finished := 0
var letters := {}
var _clock := 0.0
var _pinned := ""
var _hud: Control

# The recorder.
var _pre: Array = []         # rows on the ground since the last stop
var _rec: Array = []         # rows since the takeoff (the pre-roll first)
var _rec_live := false
var _rec_lift := 0.0
var _rec_clock := 0.0
var _next_row := 0.0
var _was_on := false
var kept := 0

static func wanted() -> bool:
	var args := LaunchArgs.user_args()
	return "--ghost-lines" in args or "--ghost-lines=1" in args

func setup(g: Node) -> void:
	name = "GhostLines"
	game = g
	for a: String in LaunchArgs.user_args():
		if a.begins_with("--ghost-dir="):
			dir = a.get_slice("=",1)
			if not dir.ends_with("/"): dir += "/"
		elif a.begins_with("--ghost-line="): _pinned = a.get_slice("=",1)
	DirAccess.make_dir_recursive_absolute(dir)
	if not InputMap.has_action(&"fly_keep_line"):
		InputMap.add_action(&"fly_keep_line",0.5)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Y
		InputMap.action_add_event(&"fly_keep_line",key)
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_DPAD_DOWN
		InputMap.action_add_event(&"fly_keep_line",pad)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Hud.new()
	layer.add_child(_hud)
	_load_letters()
	load_lines()
	park_next()

func world_id() -> String:
	return str(game.world.id) if game.world != null else "wilderness"

# --- The lines on disk --------------------------------------------------------------

## Every line for this world and map whose land is still the land it was flown on.
func load_lines() -> void:
	lines.clear()
	for folder in [SAMPLES,dir]:
		var d := DirAccess.open(folder)
		if d == null: continue
		for f in d.get_files():
			if not f.ends_with(".json") or f == "letters.json": continue
			var l := _read(folder+f)
			if not l.is_empty(): lines.append(l)
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.id) < str(b.id))

func _read(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not (data is Dictionary): return {}
	var d := data as Dictionary
	if int(d.get("format",0)) != FORMAT: return {}
	if str(d.get("world","")) != world_id(): return {}
	if int(d.get("map",-1)) != int(MAPS.get(world_id(),1)): return {}
	for p: Array in d.get("probe",[]):
		var h := float(game.field.height(float(p[0]),float(p[1])))
		if absf(h-float(p[2])) > PROBE_SLACK:
			push_warning("ghost line %s: the land under it moved (%.1f m at %d,%d); left out" % [d.get("id",""),h-float(p[2]),int(p[0]),int(p[1])])
			return {}
	var rows: Array = []
	for r: Array in d.get("rows",[]): rows.append(PackedFloat32Array(r))
	if rows.size() < 4: return {}
	return {"id":str(d.id),"owner":str(d.get("owner","?")),"sample":bool(d.get("sample",false)),"name":str(d.get("name","")),
		"rows":rows,"lift":float(d.get("lift",0.0)),"end":float((rows[-1] as PackedFloat32Array)[0]),"path":path}

## Keeps the taped stretch since the last takeoff as a line. Returns its id ("" if there is none to keep).
func keep(owner := "You", sample := false, line_name := "") -> String:
	if _rec.is_empty() or _rec_clock-_rec_lift < SHORTEST or _rec_lift < 0.0: return ""
	var rows: Array = _trimmed(_rec)
	var t0 := float(rows[0][0])
	var out_rows: Array = []
	var probe: Array = []
	for i in rows.size():
		var r: Array = rows[i]
		var o: Array = [snappedf(float(r[0])-t0,0.001)]
		for c in range(1,r.size()): o.append(snappedf(float(r[c]),0.001))
		out_rows.append(o)
		if i%PROBE_EVERY == 0 or i == rows.size()-1:
			probe.append([snappedf(float(r[1]),0.01),snappedf(float(r[3]),0.01),snappedf(float(game.field.height(float(r[1]),float(r[3]))),0.01)])
	var stamp := Time.get_datetime_string_from_system(false,false).replace(":","").replace("-","").replace("T","-")
	var id := ("sample-" if sample else "")+world_id()+"-"+(line_name if line_name != "" else stamp)
	var d := {"format":FORMAT,"id":id,"world":world_id(),"map":int(MAPS.get(world_id(),1)),"owner":owner,"sample":sample,
		"name":line_name,"made":Time.get_datetime_string_from_system(),"rate":RATE,"lift":snappedf(_rec_lift-t0,0.001),"cols":COLS,"rows":out_rows,"probe":probe}
	var path := dir+id+".json"
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f == null:
		push_warning("ghost lines: can't write %s" % path)
		return ""
	f.store_string(JSON.stringify(d))
	f.close()
	kept += 1
	_rec.clear()
	_rec_live = false
	return id

## The taped rows with the standing still before the roll dropped (its last
## row kept, so the line starts where the plane stood).
func _trimmed(rows: Array) -> Array:
	var first := 0
	for i in rows.size():
		if float(rows[i][8]) < STOP and float(rows[i][11]) > 0.5: first = i
		else: break
	return rows.slice(first)

# --- Letters ------------------------------------------------------------------------

func _load_letters() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir+"letters.json")) if FileAccess.file_exists(dir+"letters.json") else null
	letters = data if data is Dictionary else {}

func _save_letters() -> void:
	var f := FileAccess.open(dir+"letters.json",FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(letters))
	f.close()

func letters_of(id: String) -> Dictionary:
	var l: Dictionary = letters.get(id,{"you":0,"them":0})
	return {"you":int(l.get("you",0)),"them":int(l.get("them",0))}

# --- Parking ------------------------------------------------------------------------

## The next line parked: the pinned one, else at random among the world's
## lines, not the one just flown when there are others.
func park_next() -> void:
	var was := str(line.get("id",""))
	line = {}
	state = "none"
	_drop_figure()
	if lines.is_empty(): return
	var pick: Array = []
	for l: Dictionary in lines:
		if _pinned != "" and str(l.id) != _pinned and not str(l.id).ends_with(_pinned): continue
		if _pinned == "" and lines.size() > 1 and str(l.id) == was: continue
		pick.append(l)
	if pick.is_empty(): pick = lines.duplicate()
	line = pick[randi()%pick.size()]
	park()

## The line's plane stood at its start.
func park() -> void:
	t = 0.0
	state = "parked"
	_away = false
	_armed_land = false
	_slowest = INF
	_pose_at(0.0)

func owner_label() -> String:
	if line.is_empty(): return ""
	if bool(line.sample): return "Sample · %s" % str(line.name).capitalize()
	return str(line.owner)

func _build_figure() -> void:
	figure = PlaneFigure.new(LIVERY)
	figure.name = "Ghost"
	add_child(figure)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 26
	label.outline_size = 8
	label.modulate = Color("f6f3ea")
	label.outline_modulate = Color(0.06,0.07,0.09,0.85)
	label.no_depth_test = true
	label.shaded = false
	label.double_sided = true
	label.render_priority = 10
	label.top_level = true
	var f := preload("res://scripts/endless/ui/ui_kit.gd").base(0)
	if f != null: label.font = f
	add_child(label)
	_draw_pose(0.0)

func _drop_figure() -> void:
	if figure != null: figure.queue_free()
	if label != null: label.queue_free()
	figure = null
	label = null

# --- A frame ------------------------------------------------------------------------

func step(delta: float, g: Node) -> void:
	game = g
	_clock += delta
	if game.replay != null: return
	var held: bool = game.stage != null and game.stage.holding()
	if not held: _record(delta)
	if not held and game.overlay == null and Input.is_action_just_pressed(&"fly_keep_line"): _keep_pressed()
	if line.is_empty():
		_hud.step(delta,game,self)
		return
	var me: Vector3 = game.plane.position
	var start: Vector3 = _row_pos(0)
	var eye: Vector3 = game.camera.global_position
	match state:
		"parked":
			var far := Vector2(eye.x-start.x,eye.z-start.z).length()
			if figure == null and far < REACH: _build_figure()
			elif figure != null and far > REACH+SLACK: _drop_figure()
			var across := Vector2(me.x-start.x,me.z-start.z).length()
			if across > AWAY: _away = true
			if not held: _starts(me,start,across)
		"roll","chase":
			if figure == null: _build_figure()
			_fly(delta,me)
		"peel":
			_peel(delta)
		"sit":
			_wait -= delta
			if _wait <= 0.0: park_next()
	if figure != null: _draw_pose(delta)
	_hud.step(delta,game,self)

## A low pass over it, or landing beside it and rolling again, starts it.
func _starts(me: Vector3, start: Vector3, across: float) -> void:
	var flying: bool = game.hand_landing.flying()
	if flying and _away and me.y-start.y < PASS_UP and me.y-start.y > -8.0:
		# Coming in low and straight at it, it goes before you are over it,
		# so you pass over it as it lifts and come out behind it; over it, it
		# goes anyway.
		var v: Vector3 = game.plane.velocity
		var to := Vector2(start.x-me.x,start.z-me.z)
		var at_it := Vector2(v.x,v.z).normalized().dot(to.normalized()) if to.length() > 1.0 else 1.0
		if across < PASS_R or (across < APPROACH and at_it > APPROACH_AIM):
			_start("pass")
			return
	# Landed beside it: it goes as your wheels leave, from its own lift.
	if game.hand_landing.on_ground() and across < LAND_R:
		_armed_land = true
	elif _armed_land and flying and across < LAND_R*3.0:
		_start("land")
	elif across > LAND_R*3.0:
		_armed_land = false

func _start(how: String) -> void:
	state = "roll"
	t = 0.0
	var lift := float(line.lift)
	# A pass: the taped roll hurried into LIFT_SOON s. Landing beside: you
	# are lifting now, so it lifts with you.
	_pre_rate = maxf(1.0,lift/LIFT_SOON)
	if how == "land":
		t = lift
		_pre_rate = 1.0
	gap = 0.0
	out = 0.0
	lost = false
	started += 1
	last_start = {"how":how,"lift_in":maxf(lift-t,0.0)/_pre_rate,"at":_clock,"line":str(line.id)}

func _fly(delta: float, me: Vector3) -> void:
	var lift := float(line.lift)
	if t < lift:
		t += delta*_pre_rate
		if t > lift: t = lift+(t-lift)/_pre_rate
	else:
		t += delta
		state = "chase"
	var end := float(line.end)
	_pose_at(minf(t,end))
	# Stay close: the nearest of where it is, was (BEHIND s) and will be (AHEAD s).
	gap = INF
	var from := maxf(t-BEHIND,0.0)
	var to := minf(t+AHEAD,end)
	var s := from
	while s <= to+0.001:
		gap = minf(gap,me.distance_to(_pos_at(s)))
		s += 0.2
	if t >= lift+SETTLE:
		if gap > NEAR: out += delta
		else: out = 0.0
		if out >= GRACE:
			_result(false)
			return
	else: out = 0.0
	if t >= end: _result(true)

func _result(matched: bool) -> void:
	lost = not matched
	finished += 1
	var id := str(line.id)
	var l := letters_of(id)
	if matched: l.them += 1
	else: l.you += 1
	var out_of := ""
	if int(l.you) >= WORD.length(): out_of = "you"
	elif int(l.them) >= WORD.length(): out_of = "them"
	last_result = {"line":id,"matched":matched,"you":int(l.you),"them":int(l.them),"out":out_of,"at":_clock}
	_hud.result(matched,owner_label(),int(l.you),int(l.them),out_of)
	if out_of != "": l = {"you":0,"them":0}
	letters[id] = l
	_save_letters()
	var last := line.rows[-1] as PackedFloat32Array
	if matched and float(last[11]) > 0.5 and float(last[8]) < 6.0:
		state = "sit"
		_wait = SIT
		return
	state = "peel"
	_wait = PEEL
	# Away from the player's side.
	var fwd := Vector3(-sin(pose.heading),0.0,-cos(pose.heading))
	var to_me: Vector3 = game.plane.position-pose.position
	_peel_turn = -1.0 if fwd.cross(Vector3.UP).dot(to_me) > 0.0 else 1.0
	pose.ground = false

## Peeling away: banked off the player's side and climbing, then gone.
func _peel(delta: float) -> void:
	_wait -= delta
	var k := 1.0-exp(-delta/0.6)
	pose.bank = lerpf(pose.bank,0.75*_peel_turn,k)
	pose.spin = lerp_angle(pose.spin,0.0,k)
	pose.pitch = lerpf(pose.pitch,0.18,k)
	pose.heading -= _peel_turn*0.45*delta
	pose.speed = maxf(pose.speed,28.0)
	var fwd := Basis.from_euler(Vector3(pose.pitch,pose.heading,0.0))*Vector3.FORWARD
	pose.position += fwd*pose.speed*delta
	if _wait <= 0.0:
		_drop_figure()
		state = "sit"
		_wait = 1.0

# --- The line's pose ----------------------------------------------------------------

func _row_pos(i: int) -> Vector3:
	var r := line.rows[i] as PackedFloat32Array
	return Vector3(r[1],r[2],r[3])

## The row pair round `at` (s) and how far between: [i, f].
func _find(at: float) -> Array:
	var rows: Array = line.rows
	var lo := 0
	var hi := rows.size()-1
	if at <= float((rows[0] as PackedFloat32Array)[0]): return [0,0.0]
	if at >= float((rows[hi] as PackedFloat32Array)[0]): return [hi-1,1.0]
	while hi-lo > 1:
		var mid := (lo+hi)/2
		if float((rows[mid] as PackedFloat32Array)[0]) <= at: lo = mid
		else: hi = mid
	var a := float((rows[lo] as PackedFloat32Array)[0])
	var b := float((rows[lo+1] as PackedFloat32Array)[0])
	return [lo,(at-a)/maxf(b-a,0.0001)]

func _pos_at(at: float) -> Vector3:
	var p := _find(at)
	var i := int(p[0])
	return _row_pos(i).lerp(_row_pos(i+1),float(p[1]))

func _pose_at(at: float) -> void:
	var p := _find(at)
	var a := line.rows[int(p[0])] as PackedFloat32Array
	var b := line.rows[int(p[0])+1] as PackedFloat32Array
	var f := float(p[1])
	pose.position = Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]),f)
	pose.heading = lerp_angle(a[4],b[4],f)
	pose.pitch = lerp_angle(a[5],b[5],f)
	pose.bank = lerp_angle(a[6],b[6],f)
	pose.spin = lerp_angle(a[7],b[7],f)
	pose.speed = lerpf(a[8],b[8],f)
	pose.engine = lerpf(a[9],b[9],f) if state != "parked" else 0.0
	pose.size = lerpf(a[10],b[10],f)
	pose.ground = (a[11] if f < 0.5 else b[11]) > 0.5

func _draw_pose(delta: float) -> void:
	figure.update(delta,pose,0.0,Callable(),false)
	PlaneGroundScale.grow(figure,pose.size)
	# The barrel roll about the shaft, as the player's (PlaneGroundScale.hold_spin).
	if pose.spin != 0.0:
		var shaft := PlaneGroundScale.PIVOT*(1.0-pose.size)
		var level := Basis.from_euler(Vector3(pose.pitch,pose.heading,0.0))
		figure.transform.origin += level*(shaft.rotated(Vector3.BACK,-pose.bank)-shaft.rotated(Vector3.BACK,-pose.bank-pose.spin))
	if label != null:
		label.visible = state == "parked"
		label.text = owner_label()
		label.global_position = pose.position+Vector3.UP*(2.2*pose.size+0.6)

# --- The recorder -------------------------------------------------------------------

func _row() -> Array:
	var p: RefCounted = game.plane
	var on: bool = game.hand_landing.on_ground()
	return [_rec_clock,p.position.x,p.position.y,p.position.z,float(p.heading),float(p.pitch),float(p.bank),float(p.get("spin")),
		float(p.speed),float(p.engine),float(game.ground_scale.size()),1.0 if on else 0.0]

func _record(delta: float) -> void:
	_rec_clock += delta
	var events: Dictionary = game._events
	var on: bool = game.hand_landing.on_ground()
	var take := _rec_clock >= _next_row
	if take: _next_row = _rec_clock+1.0/RATE
	if on and float(game.plane.speed) < STOP:
		# Stood still: a line taped ends here (kept or not), and the next starts.
		if _rec_live:
			if take: _rec.append(_row())
			_rec_live = false
		_pre = [_row()]
		_was_on = true
		return
	# Down again without stopping (a touch-and-go after a kept line): the
	# ground rows start from the touch.
	if on and not _was_on and not _rec_live: _pre.clear()
	# Off the ground: lifted, or rolled off an edge.
	var left: bool = events.has("lifted") or (_was_on and not on)
	_was_on = on
	if left and not _rec_live and not _pre.is_empty():
		_rec = _pre.duplicate()
		_rec_lift = _rec_clock
		_rec_live = true
	if _rec_live:
		if _rec_clock-_rec_lift > MOST:
			_rec_live = false
			return
		if take: _rec.append(_row())
	elif on and take:
		_pre.append(_row())
		while _pre.size() > 1 and _rec_clock-float(_pre[0][0]) > ROLL_MOST: _pre.pop_front()

func _keep_pressed() -> void:
	var length := _rec_clock-_rec_lift if _rec_live else (float(_rec[-1][0])-_rec_lift if not _rec.is_empty() else 0.0)
	var id := keep()
	if id == "":
		_hud.note("NO LINE","take off to set one")
		return
	_hud.note("LINE KEPT","%d s · %s" % [roundi(minf(length,MOST)),world_id().capitalize()])
	load_lines()

## Whether a line can be kept now, and how long it is (s in the air).
func taped() -> float:
	if _rec.is_empty(): return 0.0
	return float(_rec[-1][0])-_rec_lift
