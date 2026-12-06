extends "res://scripts/endless/ui/menu_base.gd"
## The lines page (ghost lines, scripts/endless/ghost_lines.gd, --ghost-lines):
## the world's kept lines and samples on one slip, newest of the player's
## first, each with its length, how far its start is and the H-O-R-S-E
## standing. Picking one parks its plane at its start and puts the player
## behind it, flying at it (GhostLines.choose), and resumes the flight. A page
## (menu_base.gd `open_page`): `setup(host)`, then `closed`.

signal closed

const GhostLines = preload("res://scripts/endless/ghost_lines.gd")
## The most lines listed.
const MOST := 12

var _lines: Array = []
var _notes: Array = []
## The line a first delete press armed; the next press on it deletes it.
var _armed := ""

func _init() -> void:
	super()
	name = "LinesPage"

func setup(game: Node) -> void:
	host = game
	_fill(-1)

## The rows from the lines kept; `keep_sel` the row to stand on (-1: the parked line's).
func _fill(keep_sel: int) -> void:
	var g: Node = host.get("ghost_lines")
	_lines = (g.lines as Array).duplicate() if g != null else []
	# The player's first, newest first; then the samples.
	_lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.sample) != bool(b.sample): return not bool(a.sample)
		return str(a.id) > str(b.id) if not bool(a.sample) else str(a.id) < str(b.id))
	_lines = _lines.slice(0,MOST)
	rows = []
	_notes = []
	var at: Vector3 = host.plane.position
	for l: Dictionary in _lines:
		var r := l.rows[0] as PackedFloat32Array
		var far := Vector2(r[1]-at.x,r[3]-at.z).length()
		var st: Dictionary = g.letters_of(str(l.id))
		var note := "%d s  ·  %s" % [roundi(float(l.end)-float(l.lift)),("%.1f km" % (far/1000.0)) if far >= 950.0 else ("%d m" % (roundi(far/10.0)*10))]
		if int(st.you)+int(st.them) > 0: note += "  ·  you %s  it %s" % [_word(int(st.you)),_word(int(st.them))]
		rows.append({"id":str(l.id),"label":GhostLines.title_of(l)})
		_notes.append(note)
	rows.append({"id":"back","label":"Back","key":"Esc","pad":"B","gap":10.0})
	_notes.append("")
	var now := 0
	for i in _lines.size():
		if str(_lines[i].id) == str(g.line.get("id","")): now = i
	if keep_sel < 0: arrive(now)
	else:
		_sel_t.clear()
		select(mini(keep_sel,rows.size()-1),true)
		queue_redraw()

static func _word(n: int) -> String:
	return "HORSE".substr(0,n) if n > 0 else "-"

func pick(i: int) -> void:
	if i >= _lines.size():
		closed.emit()
		return
	var g: Node = host.get("ghost_lines")
	var id := str(_lines[i].id)
	var menu := get_parent()
	closed.emit()
	if menu != null and menu.has_method("resume"): menu.resume()
	g.choose(id)

func back() -> void:
	closed.emit()

func select(i: int, snap := false) -> void:
	if i != sel: _armed = ""
	super(i,snap)

## Delete or X (the pad's X): the first press arms the row, the second deletes the line.
func other_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var del := (key != null and key.pressed and not key.echo and key.keycode in [KEY_DELETE,KEY_X]) or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_X)
	if not del: return false
	if sel >= _lines.size(): return true
	var l: Dictionary = _lines[sel]
	if bool(l.sample):
		_armed = ""
		queue_redraw()
		return true
	var id := str(l.id)
	if _armed != id:
		_armed = id
		queue_redraw()
		return true
	_armed = ""
	if host.get("ghost_lines").remove(id): _fill(sel)
	return true

func _draw() -> void:
	var s := k()
	var arrival := Kit.slip_in(age)
	var a := arrival.y
	var slip := Rect2(72.0*s-arrival.x*s,150.0*s,560.0*s,(8.0+30.0+24.0+rows_height(30.0)+12.0)*s)
	Kit.slip(self,slip,s,a)
	var y := slip.position.y+8.0*s
	Kit.head(self,slip,y,s,"Lines",30.0,0.0,38.0,a)
	y += 30.0*s
	var hint := "Pick a line to chase: you are put behind its plane." if not _lines.is_empty() else "No lines here yet. In flight, Y or D-pad down starts one."
	Kit.text(self,Kit.MED,hint,Vector2(slip.position.x+22.0*s,y+9.0*s),12.0,s,0.06,Kit.LAND,0.0,a*0.8)
	y += 24.0*s
	draw_rows(slip,y,s,30.0,15.0,42.0,a)
	for i in _lines.size():
		if i >= _rects.size(): break
		var r := _rects[i]
		var armed := str(_lines[i].id) == _armed
		Kit.text(self,Kit.MED,"press again to delete" if armed else str(_notes[i]),Vector2(slip.end.x-24.0*s,r.get_center().y),12.0,s,0.06,Kit.CREAM if i == sel else Kit.LAND,1.0,a*0.85)
	draw_footer([P_SELECT,["Enter","A","chase"],["Del","X","delete"],P_BACK],s)
