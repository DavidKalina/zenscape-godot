extends Control
## The hangar (docs/design/endless-flight/spec-hangar.md): a slip down the
## left where the plane's look (scripts/endless/plane_look.gd) is set part by
## part, over the live plane with the eye going round it. A page of the menus
## (menu_base.gd `open_hangar`): the title's and the pause menu's Hangar rows
## open it, and `--hangar` opens it as the game starts.
##
## Each part of the look is a section, a script of its own in
## scripts/endless/ui/hangar/ (paint_section.gd says what a section is). The
## page shows one section's rows at a time; with more than one in SECTIONS a
## Part row at the top picks which.
##
## A change is on the plane at once and in the book (PilotBook `set_look`,
## then ShopStock `dress`, which is all that repaints: nothing here paints
## per frame). The book is written when the page closes. Reset takes the
## look off again: the plane wears its skin as the shop sells it.
##
## Presets (hangar/preset_section.gd, the first part): whole looks, the
## shop's skins and the pilot's own saved ones. Stepping through the list
## shows each on the plane as a fitting; Enter (or a click on the line
## picked) loads it: the look becomes the preset, to change from there
## (ShopStock `load_look`). No question is asked first: a look that was no
## preset is kept as the list's "Previous look", to load back. A skin not
## had has a buy row as a part has; bought, it is loaded. The Save row keeps
## the look in one of the pilot's slots.
##
## Parts (scripts/endless/plane_parts.gd): a row's option may be a part that
## is bought (the row's `parts`). One the book does not have (ShopStock
## `has`) can still be chosen: it shows on the plane as a fitting (the
## book's `fitting`), the book keeping the last choice it has, and a buy row
## appears under its row with the price. Enter on the part's row goes to the
## buy row, Enter there buys it (ShopStock `buy`: spent, owned, then kept on
## the look); short of money it refuses. Selecting any other row, another
## Part or leaving ends the fitting: the look is the kept one again. A list
## row's lines show the price of each part not had.
##
## The eye: the plane is held to the right of the slip (the camera's
## picture slid sideways: `set_frustum`'s offset). On the title the stage's orbit carries on (menu_stage.gd);
## under pause the tree is held, so the page circles the camera itself and
## puts it back on leaving. Q E, the right stick or a drag off the slip turn
## the eye round the plane. On the title the eye also comes in to TITLE_R of
## the stage's distance and TITLE_UP wingspans up, over the meadow's grass.
##
## Night: a row with `night` (a glow's) shows the plane after dark while it
## is selected: the sky's hour set to NIGHT_HOUR, and put back when another
## row is, or on leaving. Set on the change only; under pause the sky is
## stepped once by hand, the tree being held.
##
## The contract with what opens it is the settings page's: `setup(host)`
## before it enters the tree, every event taken while up, `closed` once on
## leaving.

signal closed

const Ink = preload("res://scripts/endless/ui/hangar/workshop_ink.gd")
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Pad = preload("res://scripts/pad.gd")
const StickSteps = preload("res://scripts/endless/ui/stick_steps.gd")
const WorldScale = preload("res://scripts/world_scale.gd")
const MenuStage = preload("res://scripts/endless/menu_stage.gd")
const ShopStock = preload("res://scripts/endless/shop_stock.gd")
const PlaneParts = preload("res://scripts/endless/plane_parts.gd")

## The sections, in the Part row's order. A new part of the look adds its
## script here.
const SECTIONS: Array[GDScript] = [
	preload("res://scripts/endless/ui/hangar/preset_section.gd"),
	preload("res://scripts/endless/ui/hangar/paint_section.gd"),
	preload("res://scripts/endless/ui/hangar/pattern_section.gd"),
	preload("res://scripts/endless/ui/hangar/finish_section.gd"),
	preload("res://scripts/endless/ui/hangar/decal_section.gd"),
]

## Measures, px in the mock-ups' 1280x800 frame (the settings page's).
const SLIP_AT := Vector2(72.0,150.0)
const SLIP_W := 452.0
const PAD_TOP := 8.0
const PAD_FOOT := 12.0
const HEAD_H := 30.0
const ROW_H := 28.0
const BACK_H := 30.0
const BACK_GAP := 8.0
## A swatch's width and the gap to the next.
const SWATCH := Vector2(13.0,4.0)
## A choice row's width, from its left arrow to its right.
const CHOICE_W := 176.0
## A list row: a line's height, the lines shown (a row may say its own) and
## the space under the last.
const LIST_LINE := 21.0
const LIST_LINES := 8
const LIST_FOOT := 4.0
const FOOT := [["Up Down","D-pad","select"],["Left Right","Left Right","change"],["Q E","R stick","turn"],["Esc","B","back"]]

## The eye: the plane stands SHIFT of the view's width right of its middle
## (eased in over SHIFT_T s); under pause the eye circles ORBIT_R wingspans
## out and ORBIT_UP up, reached from the flight's eye over SWING s; TURN is
## Q E's and the stick's rate (rad/s), DRAG a mouse drag's (rad/px).
const SHIFT := 0.19
const SHIFT_T := 0.4
const ORBIT_R := 2.5
const ORBIT_UP := 0.45
const SWING := 0.7
const TURN := 1.6
const DRAG := 0.008
const EYE_OVER := 0.4
const TITLE_R := 0.72
const TITLE_UP := 0.35
const NIGHT_HOUR := 0.5

## For the pause menu: the scene under this page is what it shows, so no
## wash is drawn over it.
var shows_scene := true
var host: Node
var book: PilotBook
## The look being edited (PlaneLook): what the plane shows.
var look := {}
## The look as kept: `look` with each part the book does not have back at
## the last choice it has. The book's, once anything changed.
var _kept := {}
## Runs down after a buy was refused (the buy row shakes).
var _short := 0.0
## The section shown: an index into SECTIONS.
var part := 0
## The row selected: an index into `rows`.
var sel := 1
## The rows shown now: {head}, a section's rows ({id, label, kind, ...}),
## the page's own (ids starting "_") and {back}.
var rows: Array[Dictionary] = []
var _sections: Array[RefCounted] = []
var _sel_t := PackedFloat32Array()
var _age := 0.0
var _drag := -1
var _turning := false
var _spin := 0.0
var _stick := StickSteps.new()
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _closing := false
## Under pause: the camera as it was, and the orbit's angle.
var _own_eye := false
var _eye_was := Transform3D.IDENTITY
var _fov_was := 0.0
var _angle := 0.0
## Whether the sky is held at night for a row, and its phase before.
var _night_on := false
var _day_phase := 0.0

func setup(by: Node) -> void:
	host = by

func _init() -> void:
	name = "HangarPage"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _enter_tree() -> void:
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not Pad.hub.device_changed.is_connected(_device_changed): Pad.hub.device_changed.connect(_device_changed)
	book = host.get("book") if host != null else null
	if book == null:
		book = PilotBook.new()
		book.path = ""
	_sections.clear()
	for script in SECTIONS:
		var s: RefCounted = script.new()
		if s.has_method("setup"): s.setup(book)
		_sections.append(s)
	_take_look()
	_rebuild()
	_take_eye()

## The book's look taken up to edit, the sections begun on it.
func _take_look() -> void:
	look = ShopStock.look_of(book)
	# A look kept before parts were sold (or under --hangar-all) may hold
	# parts not had: a fitting from here on, the book keeping the rest.
	_kept = look.duplicate(true)
	var locked := ShopStock.locked(book,look)
	if not locked.is_empty():
		PlaneParts.take_off(_kept,locked)
		book.fitting = look.duplicate(true)
		book.set_look(_kept.duplicate(true))
		_dress()
	for s in _sections: s.begin(look)

func _exit_tree() -> void:
	if Pad.hub.device_changed.is_connected(_device_changed): Pad.hub.device_changed.disconnect(_device_changed)
	_night(false)
	_give_eye()
	if book != null:
		book.fitting = {}
		_dress()
		book.save()

func _device_changed(_pad: bool) -> void:
	queue_redraw()

# --- The rows ----------------------------------------------------------------------------

func _rebuild() -> void:
	rows.clear()
	rows.append({"head":"Hangar"})
	if _sections.size() > 1:
		var names: Array[String] = []
		for script in SECTIONS: names.append(str(script.get("TITLE")))
		rows.append({"id":"_part","label":"Part","kind":"seg","opts":names,"on":part})
	for row: Dictionary in _sections[part].rows():
		rows.append(row)
		# A part not had: its buy row under it.
		var id := part_of(row)
		if id != "" and not ShopStock.has(book,id): rows.append({"id":"_buy:"+id,"kind":"buy","part":id})
	rows.append({"id":"_reset","label":"Reset to skin","kind":"button"})
	rows.append({"back":true})
	if _sel_t.size() != rows.size():
		_sel_t.resize(rows.size())
		_sel_t.fill(Kit.OFF)
		sel = clampi(sel,1,rows.size()-1)
		_sel_t[sel] = 0.0
	_night(bool(rows[sel].get("night",false)))
	queue_redraw()

func is_row(i: int) -> bool:
	return i >= 0 and i < rows.size() and not rows[i].has("head")

## The id of the row selected ("back" on Back).
func selected() -> String:
	return "back" if rows[sel].has("back") else str(rows[sel]["id"])

## The index of the row with `id`, or -1.
func row_of(id: String) -> int:
	for i in rows.size():
		if str(rows[i].get("id","back" if rows[i].has("back") else "")) == id: return i
	return -1

## The part a row's chosen option is ("" for none, or a row without parts).
func part_of(row: Dictionary) -> String:
	var parts: Array = row.get("parts",[])
	var on := int(row.get("on",-1))
	return str(parts[on]) if on >= 0 and on < parts.size() else ""

## Whether row `i` is a fitting's: a buy row, or one whose chosen part the
## book does not have.
func fitting_row(i: int) -> bool:
	if not is_row(i) or rows[i].has("back"): return false
	if str(rows[i].kind) == "buy": return true
	var id := part_of(rows[i])
	return id != "" and not ShopStock.has(book,id)

## The parts on the look now that the book does not have.
func fitting() -> Array[String]:
	return ShopStock.locked(book,look)

## Ends a fitting: the look is the kept one again, on the plane and in the rows.
func _drop() -> void:
	if book.fitting.is_empty(): return
	book.fitting = {}
	look = _kept.duplicate(true)
	for s in _sections: s.begin(look)
	_dress()
	_sel_t.resize(0)
	_rebuild()

func select(i: int) -> void:
	if not is_row(i) or i == sel: return
	# Off a fitting's rows: the fitting ends, and the rows under it move up.
	if not book.fitting.is_empty() and not fitting_row(i):
		var id := "back" if rows[i].has("back") else str(rows[i].id)
		_drop()
		i = row_of(id)
		if i < 0: i = rows.size()-1
		if i == sel: return
	_sel_t[sel] = -0.0001
	sel = i
	_sel_t[i] = 0.0
	_night(bool(rows[sel].get("night",false)))
	queue_redraw()

func move(n: int) -> void:
	# In a list row Up and Down step through its parts, and leave it at its ends.
	if absi(n) == 1 and str(rows[sel].get("kind","")) == "list":
		var to := int(rows[sel].on)+n
		if to >= 0 and to < (rows[sel].names as Array).size():
			change(n)
			return
	var i := sel
	for _s in absi(n):
		i = posmod(i+signi(n),rows.size())
		while not is_row(i): i = posmod(i+signi(n),rows.size())
	select(i)

## Left or Right on the row selected.
func change(dir: int) -> void:
	var row := rows[sel]
	if row.has("back") or str(row.kind) == "button" or str(row.kind) == "buy": return
	var id := str(row.id)
	if id == "_part": _show_part(clampi(part+dir,0,_sections.size()-1))
	elif _sections[part].change(id,dir): _changed()
	_preview()
	_rebuild()

## The mouse on row `i`: a slider's 0..1, or the option or swatch clicked.
func set_to(i: int, v: float) -> void:
	var id := str(rows[i].id)
	if id == "_part": _show_part(clampi(int(v),0,_sections.size()-1))
	elif _sections[part].set_to(id,v): _changed()
	_preview()
	_rebuild()

## A section that shows whole looks without changing the edited one (its
## `preview`): the one it shows now on the plane as a fitting, or none.
func _preview() -> void:
	var s := _sections[part]
	if not s.has_method("preview"): return
	var show: Dictionary = s.preview()
	if show == book.fitting: return
	book.fitting = show.duplicate(true)
	_dress()

## Enter on a preset's row: the preset picked becomes the look. A skin not
## had: to its buy row.
func load_preset() -> void:
	var line: Dictionary = _sections[part].line()
	if (line.look as Dictionary).is_empty(): return
	var id := str(line.part)
	if id != "" and not ShopStock.has(book,id):
		select(sel+1)
		return
	book.fitting = {}
	ShopStock.load_look(book,line.look,str(line.skin))
	_take_look()
	_dress()
	_sel_t.resize(0)
	_rebuild()

## Enter on the row selected: Back leaves, Reset resets, options step round
## (a list row has Up and Down for that).
func accept() -> void:
	var row := rows[sel]
	if row.has("back"): close()
	elif str(row.id) == "_reset": reset()
	elif str(row.kind) == "buy": buy(str(row.part))
	elif bool(row.get("load",false)): load_preset()
	elif str(row.kind) == "button":
		_sections[part].press(str(row.id))
		_rebuild()
	# On a part not had Enter goes to its buy row, under it.
	elif fitting_row(sel): select(sel+1)
	elif str(row.kind) == "choice": change(1)
	elif str(row.kind) == "seg":
		var n := (row.opts as Array).size()
		set_to(sel,float((int(row.on)+1)%n))

func _show_part(to: int) -> void:
	if to == part: return
	_drop()
	part = to
	_sel_t.resize(0)

## The look changed: put on the plane, and kept in the book but for the
## parts it does not have, which stay at the last choice it has (a fitting).
func _changed() -> void:
	var locked := fitting()
	var keep := look.duplicate(true)
	PlaneParts.take_off(keep,locked,_kept)
	book.fitting = {} if locked.is_empty() else look.duplicate(true)
	if keep != _kept:
		_kept = keep
		book.set_look(_kept.duplicate(true))
	_dress()

## Buys part `id` (a buy row's), when the money stretches: owned, and the
## look with it on kept. Short, the row shakes.
func buy(id: String) -> void:
	if not ShopStock.buy(book,id):
		_short = 1.0
		queue_redraw()
		return
	if not ShopStock.is_part(id):
		# A skin: its preset loaded, the list's row selected again.
		sel = maxi(sel-1,1)
		load_preset()
		book.save()
		return
	_changed()
	book.save()
	# The buy row goes: back on the part's own row, over it.
	sel = maxi(sel-1,1)
	_sel_t.resize(0)
	_rebuild()

## The look back to the skin preset loaded last (the book's `worn.paint`), as
## the shop sells it.
func reset() -> void:
	book.fitting = {}
	ShopStock.wear(book,"paint",ShopStock.worn(book,"paint"))
	_take_look()
	_dress()
	_sel_t.resize(0)
	_rebuild()
	sel = maxi(row_of("_reset"),1)
	_sel_t[sel] = Kit.ON

func _dress() -> void:
	var figure: Node3D = host.get("plane_figure") if host != null else null
	if figure != null: ShopStock.dress(figure,book)

func close() -> void:
	if _closing: return
	_closing = true
	_drag = -1
	Input.mouse_mode = _mouse_was
	closed.emit()
	queue_free()

# --- Layout ------------------------------------------------------------------------------

func _k() -> float:
	return Kit.scale_of(size)

func _row_h(row: Dictionary) -> float:
	if str(row.get("kind","")) == "list": return ROW_H+_list_lines(row)*LIST_LINE+LIST_FOOT
	return HEAD_H if row.has("head") else (BACK_H if row.has("back") else ROW_H)

## A list row's lines shown, and the first of them: the part picked is kept
## in the middle of the window where the list is longer than it.
func _list_lines(row: Dictionary) -> int:
	return mini(int(row.get("lines",LIST_LINES)),(row.names as Array).size())

func _list_first(row: Dictionary) -> int:
	var lines := _list_lines(row)
	return clampi(int(row.on)-lines/2,0,(row.names as Array).size()-lines)

## A list row's lines now, top to bottom: [index into its names, rect].
func list_rects(i: int) -> Array:
	var row := rows[i]
	var k := _k()
	var slip := slip_rect()
	var first := _list_first(row)
	var out := []
	for j in _list_lines(row):
		out.append([first+j,Rect2(slip.position.x+Kit.LABEL_X*k,row_top(i)+(ROW_H+j*LIST_LINE)*k,slip.size.x-(Kit.LABEL_X+Kit.VALUE_PAD)*k,LIST_LINE*k)])
	return out

func slip_rect() -> Rect2:
	var k := _k()
	var h := PAD_TOP+PAD_FOOT+BACK_GAP
	for row in rows: h += _row_h(row)
	return Rect2((SLIP_AT*k).round(),Vector2(roundf(SLIP_W*k),roundf(h*k)))

func row_top(i: int) -> float:
	var k := _k()
	var y := PAD_TOP
	for j in rows.size():
		if rows[j].has("back"): y += BACK_GAP
		if j == i: break
		y += _row_h(rows[j])
	return roundf(SLIP_AT.y*k)+y*k

func row_rect(i: int) -> Rect2:
	return Kit.row_rect(slip_rect(),row_top(i),_k(),_row_h(rows[i]))

func option_rects(i: int) -> Array[Rect2]:
	var row := rows[i]
	return Kit.seg_rects(slip_rect(),row_top(i),_k(),PackedStringArray(row.opts as Array),int(row.on),ROW_H)

func track_rect(i: int) -> Rect2:
	return Kit.slider_rect(slip_rect(),row_top(i),_k(),ROW_H)

## A swatches row's chips, left to right, ended where the options end.
func swatch_rects(i: int) -> Array[Rect2]:
	var k := _k()
	var n := (rows[i].colours as Array).size()
	var out: Array[Rect2] = []
	var x := slip_rect().end.x-Kit.VALUE_PAD*k-(n*SWATCH.x+(n-1)*SWATCH.y)*k
	for j in n:
		out.append(Rect2(x,row_top(i)+7.0*k,SWATCH.x*k,(ROW_H-14.0)*k))
		x += (SWATCH.x+SWATCH.y)*k
	return out

## A choice row's left arrow and right arrow. The row shows one name of
## many between them; Left, Right, Enter and a click all go to the
## section's `change`, which steps round the ends: the left arrow clicked
## steps back, Enter and a click anywhere else on.
func choice_rects(i: int) -> Array[Rect2]:
	var k := _k()
	var right := slip_rect().end.x-Kit.VALUE_PAD*k
	var y := row_top(i)
	return [Rect2(right-CHOICE_W*k,y,18.0*k,ROW_H*k),Rect2(right-18.0*k,y,18.0*k,ROW_H*k)]

func _row_at(at: Vector2) -> int:
	for i in rows.size():
		if is_row(i) and row_rect(i).has_point(at): return i
	return -1

# --- Time and drawing --------------------------------------------------------------------

func _process(delta: float) -> void:
	_age += delta
	var moving := _age < Kit.T_SLIP+0.1 or _drag >= 0
	for i in rows.size():
		if not is_row(i): continue
		var t := _sel_t[i]
		if i == sel: t = Kit.ON if t > 0.5 else maxf(t,0.0)+delta
		else: t = Kit.OFF if t < -0.5 else minf(t,0.0)-delta
		_sel_t[i] = t
		if absf(t) < 0.6: moving = true
	if _short > 0.0:
		_short = maxf(_short-delta*3.2,0.0)
		moving = true
	_step_stick(delta)
	_eye(delta)
	if moving: queue_redraw()

func _draw() -> void:
	var k := _k()
	var arrive := Kit.slip_in(_age)
	var a := arrive.y
	var slip := slip_rect()
	slip.position.x -= roundf(arrive.x*k)
	Kit.slip(self,slip,k,a)
	for i in rows.size():
		var row := rows[i]
		var y := row_top(i)
		if row.has("head"):
			# End the rule before the purse, even while the slip is moving.
			var coins := Vector2(slip.end.x-Kit.VALUE_PAD*k,y+(6.0+HEAD_H)*0.5*k)
			var w := Ink.price(self,coins,coins_text(book.money),16.0,k,Kit.INK,a)
			Kit.head(self,slip,y,k,str(row.head),HEAD_H,6.0,Kit.VALUE_PAD+14.0+w/k,a)
		elif row.has("back"):
			Kit.row(self,slip,y,k,"Back",_sel_t[i],BACK_H,15.0,"B" if Pad.using_pad() else "Esc",42.0,a)
		else:
			match str(row.kind):
				"slider":
					var track := Kit.slider_row(self,slip,y,k,str(row.label),float(row.frac),str(row.value),_sel_t[i],ROW_H,15.0,a)
					if row.has("ramp"): _draw_ramp(track,row.ramp,k,a)
				"seg":
					var rects := Kit.seg_row(self,slip,y,k,str(row.label),PackedStringArray(row.opts as Array),int(row.on),_sel_t[i],Kit.ON,ROW_H,15.0,a)
					# An option that is a part not had: a small coin by its name.
					var opt_parts: Array = row.get("parts",[])
					for j in mini(opt_parts.size(),rects.size()):
						if str(opt_parts[j]) == "" or ShopStock.has(book,str(opt_parts[j])): continue
						Ink.FlightHud.draw_coin(self,Vector2(rects[j].end.x+5.0*k,rects[j].get_center().y-5.0*k),9.0*k,a)
					var dots: Array = row.get("dots",[])
					for j in mini(dots.size(),rects.size()):
						# A dab of the paint above its name.
						var mid := rects[j].get_center()-Vector2(0,10.0*k)
						var half := Vector2(maxf(rects[j].size.x*0.32,3*k),-0.4*k)
						draw_line(mid-half,mid+half,Color(Kit.INK,0.65*a),5*k,true)
						draw_line(mid-half,mid+half,Color(dots[j] as Color,a),3.5*k,true)
				"choice":
					# One of many: the one chosen between two arrows, and where
					# it stands among them.
					var opts: Array = row.opts
					Kit.row(self,slip,y,k,str(row.label),_sel_t[i],ROW_H,15.0,"",0.0,a)
					var ends := choice_rects(i)
					var cy := y+ROW_H*k*0.5
					var slid := roundf(arrive.x*k)
					var mark := Kit.TICK if _sel_t[i] >= 0.0 else Kit.DIM
					for j in 2:
						var c := Vector2((ends[0].position.x+4*k if j == 0 else ends[1].end.x-4*k)-slid,cy)
						var dx := (-2.5 if j == 0 else 2.5)*k
						draw_polyline(PackedVector2Array([c+Vector2(-dx,-4*k),c+Vector2(dx,0),c+Vector2(-dx,4*k)]),Color(mark,a),maxf(k*1.8,1.0),true)
					Kit.text(self,Kit.MED,str(opts[int(row.on)]),Vector2((ends[0].end.x+ends[1].position.x)*0.5-slid,cy),15.0,k,0.01,Kit.DIM if fitting_row(i) else Kit.INK,0.5,a)
					Kit.text(self,Kit.MED,"%d / %d" % [int(row.on)+1,opts.size()],Vector2(ends[0].position.x-slid-12.0*k,cy),12.0,k,0.02,Kit.DIM,1.0,a)
				"buy":
					# A part not had, shown as a fitting: what it costs, and
					# how far short the purse is.
					var price := int(ShopStock.item(str(row.part)).get("price",0))
					var short := price-int(book.money)
					var shake := sin(_age*60.0)*6.0*k*_short
					var words := "Preview only: buy for %s" % coins_text(price) if short <= 0 else "Preview only: costs %s (%s short)" % [coins_text(price),coins_text(short)]
					Kit.row(self,Rect2(slip.position+Vector2(shake,0.0),slip.size),y,k,words,_sel_t[i],ROW_H,13.5,"" if short > 0 else ("A" if Pad.using_pad() else "Enter"),Kit.VALUE_PAD,a)
				"swatches":
					Kit.row(self,slip,y,k,str(row.label),_sel_t[i],ROW_H,15.0,"",0.0,a)
					var chips := swatch_rects(i)
					for j in chips.size():
						var c := chips[j].get_center()-Vector2(roundf(arrive.x*k),0)
						var r := 6.3*k
						draw_circle(c,r+0.8*k,Color(Kit.INK,0.5*a),true,-1.0,true)
						draw_circle(c,r,Color((row.colours as Array)[j] as Color,a),true,-1.0,true)
						if j == int(row.on):
							draw_arc(c,r+2.5*k,-1.0,TAU-1.3,28,Color(Kit.TICK if _sel_t[i] >= 0.0 else Kit.INK,a),maxf(1.7*k,1.0),true)
				"list":
					var names: Array = row.names
					var count := "%d / %d" % [int(row.on)+1,names.size()]
					# A preset picked that Enter would load: said so.
					if bool(row.get("load",false)) and i == sel and not book.fitting.is_empty() and not fitting_row(i): count = ("A" if Pad.using_pad() else "Enter")+" loads"
					Kit.row(self,slip,y,k,str(row.label),_sel_t[i],ROW_H,15.0,count,Kit.VALUE_PAD,a)
					var first := _list_first(row)
					var lines := list_rects(i)
					for line: Array in lines:
						var at: int = line[0]
						var r: Rect2 = line[1]
						r.position.x -= roundf(arrive.x*k)
						_draw_line_item(row,at,r,k,a)
					# More above or below the window: a mark at its edge.
					if first > 0: Kit.text(self,Kit.MED,"^",Vector2(slip.position.x+(Kit.LABEL_X-10.0)*k,(lines[0][1] as Rect2).get_center().y),11.0,k,0.0,Kit.DIM,0.5,a)
					if first+lines.size() < names.size(): Kit.text(self,Kit.MED,"v",Vector2(slip.position.x+(Kit.LABEL_X-10.0)*k,(lines[lines.size()-1][1] as Rect2).get_center().y),11.0,k,0.0,Kit.DIM,0.5,a)
				_:
					Kit.row(self,slip,y,k,str(row.label),_sel_t[i],ROW_H,15.0,"",0.0,a)
	Kit.prompts(self,Kit.pick(FOOT),size-Vector2(28.0,50.0)*k,k,true,false,a)

## The preset list carries its paint samples, including the pilot's own.
func _draw_line_item(row: Dictionary, at: int, r: Rect2, k: float, a: float) -> void:
	var cy := r.get_center().y
	var on := at == int(row.on)
	if on:
		Kit.Notes.key(self,r.grow(-k),k,Kit.Notes.TEAL,a*0.14)
		var c := Vector2(r.position.x+8*k,cy)
		draw_polyline(PackedVector2Array([c+Vector2(-2,-4)*k,c+Vector2(2,0)*k,c+Vector2(-2,4)*k]),Color(Kit.TEAL,a),maxf(2*k,1.0),true)
	var x := r.position.x+16*k
	if row.has("looks"):
		var sample: Dictionary = row.looks[at]
		var colours: Array[Color] = []
		for zone in PlaneLook.ZONES:
			colours.append(PlaneLook.colour(sample,zone,PlaneLook.own_colour(zone)))
		Ink.plane(self,Vector2(x+13*k,cy),26*k,colours,a)
		x += 34*k
	Kit.text(self,Kit.MED,str(row.names[at]),Vector2(x,cy),14.5,k,0.01,Kit.INK if on else Kit.LAND,0.0,a)
	var parts: Array = row.get("parts",[])
	var notes: Array = row.get("notes",[])
	var right := Vector2(r.end.x-6.0*k,cy)
	if at < parts.size() and str(parts[at]) != "" and not ShopStock.has(book,str(parts[at])):
		var price := int(ShopStock.item(str(parts[at])).get("price",0))
		Ink.price(self,right,coins_text(price),13.0,k,Kit.HEAD,a)
	elif at < notes.size():
		Kit.text(self,Kit.MED,str(notes[at]),right,12.0,k,0.02,Kit.DIM,1.0,a)

## A sum of coins as the slip shows it: 12,500.
static func coins_text(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = ","+s.right(3)+out
		s = s.left(s.length()-3)
	return ("-" if n < 0 else "")+s+out

## A slider's colours, a strip under its track: `stops` evenly along it.
func _draw_ramp(track: Rect2, stops: Array, k: float, a: float) -> void:
	if stops.size() < 2: return
	var w := track.size.x/float(stops.size()-1)
	var top := track.position.y+19.5*k
	var bot := top+maxf(roundf(3.5*k),1.0)
	for i in stops.size()-1:
		var x := track.position.x+w*i
		var left := Color(stops[i] as Color,a)
		var right := Color(stops[i+1] as Color,a)
		draw_polygon(PackedVector2Array([Vector2(x,top),Vector2(x+w,top),Vector2(x+w,bot),Vector2(x,bot)]),
			PackedColorArray([left,right,right,left]))

# --- The eye -----------------------------------------------------------------------------

func _game() -> bool:
	return host != null and "camera" in host and "plane" in host and "ground_scale" in host and host.get("camera") != null and host.get("plane") != null

func _on_title() -> bool:
	return host.get("stage") != null and host.stage.holding()

## Under pause the camera is the page's: kept as it was, to put back.
func _take_eye() -> void:
	if not _game() or _on_title(): return
	var cam: Camera3D = host.camera
	_own_eye = true
	_eye_was = cam.global_transform
	_fov_was = cam.fov
	var off: Vector3 = cam.global_position-_centre()
	_angle = atan2(-off.x,-off.z)

func _give_eye() -> void:
	if not _game() or not is_instance_valid(host.camera): return
	var cam: Camera3D = host.camera
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.frustum_offset = Vector2.ZERO
	if not _own_eye: return
	_own_eye = false
	cam.global_transform = _eye_was
	cam.fov = _fov_was

func _centre() -> Vector3:
	return host.plane.position+host.ground_scale.lift()

func _eye(delta: float) -> void:
	if not _game(): return
	var cam: Camera3D = host.camera
	var turn := _spin
	_spin = 0.0
	if not _closing:
		turn += (float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)))*TURN*delta
		for pad in Input.get_connected_joypads():
			var x := Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X)
			if absf(x) > 0.25: turn += x*TURN*delta
	var centre := _centre()
	if _own_eye:
		var span: float = WorldScale.TOY_SPAN*host.ground_scale.size()
		_angle += MenuStage.ORBIT*delta+turn
		var eye := centre+Vector3(-sin(_angle),0.0,-cos(_angle))*ORBIT_R*span+Vector3.UP*ORBIT_UP*span
		if "field" in host and host.get("field") != null:
			var under := float(host.field.height(eye.x,eye.z))
			if not is_nan(under): eye.y = maxf(eye.y,under+EYE_OVER*span)
		var to := Transform3D(Basis.IDENTITY,eye).looking_at(centre,Vector3.UP)
		var w := smoothstep(0.0,SWING,_age)
		cam.global_transform = _eye_was.interpolate_with(to,w) if w < 1.0 else to
		cam.fov = lerpf(_fov_was,MenuStage.FOV,w)
	elif _on_title():
		host.stage.angle += turn
		# The stage has placed the eye this frame: nearer and higher from there.
		var w := smoothstep(0.0,SHIFT_T,_age)
		var off := cam.global_position-centre
		var eye := centre+Vector3(off.x,0.0,off.z)*lerpf(1.0,TITLE_R,w)+Vector3.UP*(off.y+TITLE_UP*w*WorldScale.TOY_SPAN*float(host.ground_scale.size()))
		cam.global_transform = Transform3D(Basis.IDENTITY,eye).looking_at(centre,Vector3.UP)
	# The plane to the right of the slip: the picture slid right by SHIFT of
	# its width, the eye where it was (the title parts the grass round it).
	var tall := 2.0*cam.near*tan(deg_to_rad(cam.fov)*0.5)
	cam.set_frustum(tall,Vector2(-SHIFT*tall*size.x/maxf(size.y,1.0)*smoothstep(0.0,SHIFT_T,_age),0.0),cam.near,cam.far)

## The sky held at night (`on`) for the row selected, or put back.
func _night(on: bool) -> void:
	if on == _night_on or not _game(): return
	var sky: Variant = host.get("look")
	if not sky is Node or sky.get("cycle") == null or sky.get("celestial") == null: return
	_night_on = on
	if on: _day_phase = float(sky.land_phase())
	var p := NIGHT_HOUR/24.0 if on else _day_phase
	sky.cycle.set_phase(p)
	sky.celestial.set_phase(p)
	if get_tree().paused:
		var cam: Camera3D = host.camera
		sky.step(0.0,cam.global_position,-cam.global_basis.z,cam)

# --- Input -------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree(): return
	var view := get_viewport()
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed: _key(key.keycode,key.echo)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _turning: _spin -= motion.relative.x*DRAG
		else: _point(motion.position)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			# The wheel over a list row steps through it.
			var over := _row_at(button.position)
			if over >= 0 and str(rows[over].get("kind","")) == "list":
				select(over)
				change(-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed: _click(button.position)
			else:
				_drag = -1
				_turning = false
	elif event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		if joy.pressed: _button(joy.button_index)
	elif event is InputEventJoypadMotion:
		pass
	else: return
	if view != null: view.set_input_as_handled()

func _key(code: Key, echo: bool) -> void:
	match code:
		KEY_UP, KEY_W: move(-1)
		KEY_DOWN, KEY_S: move(1)
		KEY_LEFT, KEY_A: change(-1)
		KEY_RIGHT, KEY_D: change(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not echo: accept()
		KEY_ESCAPE:
			if not echo: close()

func _button(index: JoyButton) -> void:
	match index:
		JOY_BUTTON_DPAD_UP: move(-1)
		JOY_BUTTON_DPAD_DOWN: move(1)
		JOY_BUTTON_DPAD_LEFT: change(-1)
		JOY_BUTTON_DPAD_RIGHT: change(1)
		JOY_BUTTON_A: accept()
		JOY_BUTTON_B: close()

func _step_stick(delta: float) -> void:
	if _closing or not is_visible_in_tree():
		_stick.rest()
		return
	var dir := _stick.step(delta)
	if dir.y != 0: move(dir.y)
	elif dir.x != 0: change(dir.x)

func _point(at: Vector2) -> void:
	if _drag >= 0 and _drag < rows.size():
		set_to(_drag,Kit.slider_frac(track_rect(_drag),at.x))
		return
	var i := _row_at(at)
	if i >= 0: select(i)

func _click(at: Vector2) -> void:
	var i := _row_at(at)
	if i < 0:
		# Off the slip: a drag turns the eye.
		_turning = not slip_rect().has_point(at)
		return
	select(i)
	var row := rows[i]
	var k := _k()
	if row.has("back"):
		close()
		return
	match str(row.kind):
		"button", "buy": accept()
		"choice": change(-1 if choice_rects(i)[0].grow_individual(8.0*k,0.0,6.0*k,0.0).has_point(at) else 1)
		"slider":
			var track := track_rect(i)
			if at.x < track.position.x-8.0*k or at.x > track.end.x+8.0*k: return
			_drag = i
			_point(at)
		"seg":
			var rects := option_rects(i)
			for o in rects.size():
				if rects[o].grow_individual(14.0*k,0.0,4.0*k,0.0).has_point(at):
					set_to(i,float(o))
					return
		"swatches":
			var chips := swatch_rects(i)
			for o in chips.size():
				if chips[o].grow(2.0*k).has_point(at):
					set_to(i,float(o))
					return
		"list":
			for line: Array in list_rects(i):
				if (line[1] as Rect2).has_point(at):
					# A preset's line picked already: a click loads it.
					if bool(row.get("load",false)) and int(line[0]) == int(row.on): accept()
					else: set_to(i,float(line[0]))
					return
