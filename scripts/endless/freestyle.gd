extends Control
## A marked start, one attempt at a time. Only a full stop after flight
## commits the combos. The best recording is a guide, free to diverge from.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Pad = preload("res://scripts/pad.gd")
const Ghost = preload("res://scripts/endless/ghost_lines.gd")

var game: Node
var ghost: Node
var active := false
var running := false
var mark := {}
var best := -1
var best_combo := -1
var _best_duration := 0.0
var _closed_peak := 0
var peak := 0
var _new_combo := false
var best_rows: Array = []
var points := 0
var status := ""
var _combos: Array = []
var _closed := 0.0
var _clock := 0.0
var _rows: Array = []
var _next := 0.0
var _lifted := false
var _folder: String

func _init(host: Node) -> void:
	game = host
	ghost = host.ghost_lines
	_folder = str(ghost.dir)+"runs/"+str(ghost.world_id())+"-"+str(game.seed)+"/"
	name = "Freestyle"
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func _numbers(o: Object) -> Dictionary:
	var fields := {}
	for f: Array in FlightTape.fields_of(o): fields[f[0]] = o.get(f[0])
	return fields

static func _restore(o: Object, saved: Dictionary) -> void:
	for f: Array in FlightTape.fields_of(o):
		if saved.has(f[0]): o.set(f[0],saved[f[0]])

func toggle() -> void:
	if active:
		leave()
		return
	if ghost.recording() >= 0.0 or ghost.state in ["chase","roll"]:
		if game.flight_hud != null: game.flight_hud.say("Finish the ghost line first")
		return
	var p: Vector3 = game.plane.position
	mark = {"id":"run-"+str(roundi(Time.get_unix_time_from_system()*1000.0)),
		"plane":_numbers(game.plane),"landing":_numbers(game.hand_landing),
		"camera":_numbers(game.chase),"ground":game.hand_landing.on_ground(),
		"scale":game.ground_scale.k,"flaps":game.flaps,"meter":game.near.meter,
		"surge":game.near.surge,"height":game.field.height(p.x,p.z)}
	best = -1
	best_combo = -1
	best_rows = []
	_begin()

func retry() -> void:
	if mark.is_empty(): return
	if not active and (ghost.recording() >= 0.0 or ghost.state in ["chase","roll"]): return
	game.tallies.moved_parked()
	game._launch(mark.plane.position,mark.plane.heading,mark.ground)
	_restore(game.plane,mark.plane)
	_restore(game.hand_landing,mark.landing)
	# A saved start may be opened with a different flight mode.
	game.plane.free_pitch = game.bush_plane
	game.hand_landing.bush = game.bush_plane
	if not game.bush_plane: game.hand_landing.gliding = false
	_restore(game.chase,mark.camera)
	game.flaps = mark.flaps
	game.ground_scale.k = mark.scale
	game.plane_figure.reset(game.plane)
	game.ground_scale.apply(game.plane_figure)
	game._fade_left = 0.0
	game._shake = 0.0
	game._punch = 0.0
	game._punch_want = 0.0
	game._fly_look = Vector2.ZERO
	game._roll_asked = 0.0
	game._frame(0.0)
	_begin()

func _begin() -> void:
	active = true
	running = true
	status = "AT RISK"
	points = 0
	_closed = 0.0
	_closed_peak = 0
	peak = 0
	_new_combo = false
	_combos.clear()
	game.near.start_attempt()
	game.near.meter = mark.meter
	game.near.surge = mark.surge
	_lifted = not mark.ground
	_clock = 0.0
	_rows = [PackedFloat32Array(ghost.sample(0.0))]
	_next = 1.0/Ghost.RATE
	ghost.guide(best_rows)
	show()
	queue_redraw()

func leave() -> void:
	if running: game.near.reset()
	game.near.freestyle = false
	active = false
	running = false
	_rows = []
	_combos.clear()
	ghost.park_next()
	hide()

func _count(line: Dictionary) -> void:
	if line.is_empty(): return
	_closed += float(line.points)
	_closed_peak = maxi(_closed_peak,roundi(line.points))
	_combos.append(line)

func step(delta: float, events: Dictionary) -> void:
	visible = game.overlay == null
	queue_redraw()
	if not running: return
	if events.has("crash"):
		status = "WRECKED"
		points = 0
		peak = 0
		_end()
		return
	if events.has("combo"): _count(events.combo)
	_lifted = _lifted or game.hand_landing.flying()
	_clock += delta
	var landed: bool = _lifted and game.tallies.landed
	if _clock >= _next or landed:
		_rows.append(PackedFloat32Array(ghost.sample(_clock)))
		_next = _clock+1.0/Ghost.RATE
	ghost.guide_step(_clock,delta)
	var live: float = game.near.chain_points*game.near.multiplier()
	points = roundi(_closed+live)
	peak = maxi(_closed_peak,roundi(live))
	if not landed: return
	_count(game.near.finish_combo(game))
	for line: Dictionary in _combos: game.book.line_banked(line)
	peak = _closed_peak
	var new_run := points > best
	_new_combo = peak > maxi(0,best_combo)
	status = "NEW BEST" if new_run else "BANKED"
	if new_run:
		best = points
		best_rows = _rows
		_best_duration = _clock
	if _new_combo: best_combo = peak
	if (new_run or _new_combo) and not _save(): status = "UNSAVED"
	_end()

func _end() -> void:
	running = false
	game.near.freestyle = false
	_rows = []
	_combos.clear()
	ghost.guide([])

## Each file starts with a small header so the menu never reads the tape.
func _save() -> bool:
	if DirAccess.make_dir_recursive_absolute(_folder) != OK: return false
	var path := _folder+str(mark.id)+".run"
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file == null: return false
	file.store_var({"id":mark.id,"at":mark.plane.position,"height":mark.height,
		"best":best,"best_combo":best_combo,"duration":_best_duration,"sample":false,"freestyle":true})
	file.store_var(mark)
	file.store_var(best_rows)
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path+".tmp",path) == OK

func starts() -> Array:
	var found := []
	var folder := DirAccess.open(_folder)
	if folder == null: return found
	for f in folder.get_files():
		if not f.ends_with(".run"): continue
		var file := FileAccess.open(_folder+f,FileAccess.READ)
		if file == null: continue
		var header: Variant = file.get_var()
		if not header is Dictionary or str(header.get("id",""))+".run" != f: continue
		var p: Vector3 = header.at
		if absf(float(game.field.height(p.x,p.z))-float(header.height)) < 0.1:
			header.path = _folder+f
			found.append(header)
	return found

func choose(id: String) -> void:
	var file := FileAccess.open(_folder+id+".run",FileAccess.READ)
	if file == null: return
	var header: Variant = file.get_var()
	var saved: Variant = file.get_var()
	var tape: Variant = file.get_var()
	if not saved is Dictionary or not tape is Array or tape.size() < 2: return
	if ghost.recording() >= 0.0: ghost.scrap()
	ghost.park_next()
	mark = saved
	best = int(header.best)
	best_combo = int(header.get("best_combo",-1))
	_best_duration = float(header.duration)
	best_rows = tape
	retry()

func remove(id: String) -> bool:
	if DirAccess.remove_absolute(_folder+id+".run") != OK: return false
	if str(mark.get("id","")) == id:
		if active: leave()
		mark = {}
		best_rows = []
	return true

func _draw() -> void:
	var k := Kit.scale_of(size)
	# Keep the two records together, away from the live trick at the wing.
	var mid := Vector2(size.x*0.5,46*k)
	var high := str(best) if best >= 0 else "—"
	var top := str(best_combo) if best_combo >= 0 else "—"
	var total := "%d SP" % points
	var combo := "Top combo   %d" % peak
	var pb := "Best   "+high
	var combo_pb := "New best!" if _new_combo else "Best   "+top
	var lhs := maxf(Kit.text_w(Kit.MED,total,24,k),Kit.text_w(Kit.MED,combo,16,k))
	var rhs := maxf(Kit.text_w(Kit.MED,pb,16,k),Kit.text_w(Kit.MED,combo_pb,16,k))
	var w := maxf(342*k,lhs+rhs+164*k)
	var tape := Rect2(mid-Vector2(w*0.5,29*k),Vector2(w,58*k))
	Kit.Notes.brush(self,tape,k,Color(Kit.Notes.INK,0.93))
	var red := status in ["WRECKED","UNSAVED"]
	var tab := Rect2(tape.position+Vector2(-7,12)*k,Vector2(102,34)*k)
	Kit.Notes.brush(self,tab,k,Kit.Notes.RED if red else Kit.Notes.SUN)
	Kit.text(self,Kit.MED,status.capitalize(),tab.get_center(),17,k,0,Kit.Notes.IVORY if red else Kit.Notes.INK,0.5)
	Kit.Notes.icon(self,"Records",tab.position+Vector2(11,-5)*k,34*k)
	var left := tape.position+Vector2(108,16)*k
	var right := Vector2(tape.end.x-22*k,left.y)
	Kit.text(self,Kit.MED,total,left,24,k,0,Kit.Notes.SUN)
	Kit.text(self,Kit.MED,pb,right,16,k,0,Kit.Notes.IVORY,1.0)
	Kit.text(self,Kit.MED,combo,left+Vector2(0,24*k),16,k,0,Kit.Notes.IVORY)
	Kit.text(self,Kit.MED,combo_pb,right+Vector2(0,24*k),16,k,0,Kit.Notes.SUN if _new_combo else Kit.Notes.IVORY,1.0)
	var keys := "← retry   ↓ leave" if Pad.using_pad() else "I  retry    U  leave"
	var caption := ("Stop to bank stunt points    ·    " if running else "")+keys
	var width := Kit.text_w(Kit.MED,caption,14,k)+40*k
	var strip := Rect2(mid+Vector2(-width*0.5,28*k),Vector2(width,24*k))
	Kit.Notes.brush(self,strip,k,Kit.Notes.IVORY)
	Kit.text(self,Kit.MED,caption,strip.get_center(),14,k,0,Kit.Notes.INK,0.5)
