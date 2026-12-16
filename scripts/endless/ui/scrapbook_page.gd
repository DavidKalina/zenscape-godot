extends "res://scripts/endless/ui/menu_base.gd"
## The scrapbook (scripts/endless/scrapbook.gd, --park-people): the photos
## people gave the player, newest first, a page of rows on a slip (who took
## it, the stunt) and the selected one large beside it as a print. Left and
## Right (the d-pad, the bumpers) turn the pages; the mouse picks rows, and
## the Newer / Older rows turn pages too. A page (menu_base.gd `open_page`):
## `setup(host)`, then `closed`.

signal closed

const Art = preload("res://scripts/endless/ui/book_kit.gd")
const PER_PAGE := 7

var book: Scrapbook
var _all: Array[Dictionary] = []
var _at := 0
var _shown: Array[Dictionary] = []
var _tex := {}

func _init() -> void:
	super()
	name = "ScrapbookPage"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func setup(game: Node) -> void:
	host = game
	if book == null: book = Scrapbook.open()
	_all = book.photos()
	_fill(0)

func _fill(at: int) -> void:
	_at = clampi(at,0,maxi(_all.size()-1,0)) if not _all.is_empty() else 0
	_at -= _at%PER_PAGE
	_shown = _all.slice(_at,_at+PER_PAGE)
	rows = []
	for e: Dictionary in _shown:
		rows.append({"id":str(e.file),"label":str(e.who) if str(e.who) != "" else "Someone"})
	if _at > 0: rows.append({"id":"newer","label":"Newer","key":"Left","pad":"LB","gap":8.0})
	if _at+PER_PAGE < _all.size(): rows.append({"id":"older","label":"Older","key":"Right","pad":"RB","gap":0.0 if _at > 0 else 8.0})
	rows.append({"id":"back","label":"Back","key":"Esc","pad":"B","gap":10.0 if _at == 0 and _at+PER_PAGE >= _all.size() else 0.0})
	arrive(0)

func _page(step: int) -> void:
	var to := _at+step*PER_PAGE
	if to < 0 or to >= _all.size(): return
	_fill(to)

func pick(i: int) -> void:
	match str(rows[i].id):
		"back": closed.emit()
		"newer": _page(-1)
		"older": _page(1)

func back() -> void:
	closed.emit()

func other_input(event: InputEvent) -> bool:
	var step := 0
	if event.is_action_pressed(&"ui_left") or _is_key(event,KEY_A): step = -1
	elif event.is_action_pressed(&"ui_right") or _is_key(event,KEY_D): step = 1
	var pad := event as InputEventJoypadButton
	if pad != null and pad.pressed:
		if pad.button_index == JOY_BUTTON_LEFT_SHOULDER: step = -1
		elif pad.button_index == JOY_BUTTON_RIGHT_SHOULDER: step = 1
	if step == 0: return false
	_page(step)
	return true

## The texture of an entry, loaded once; null when its file is gone or broken.
func _texture(e: Dictionary) -> Texture2D:
	var key := str(e.file)
	if not _tex.has(key):
		var img := book.load_image(e)
		_tex[key] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[key]

func _draw() -> void:
	var s := k()
	var arrival := Kit.slip_in(age)
	var a := arrival.y
	var slip := Rect2(72.0*s-arrival.x*s,150.0*s,380.0*s,(8.0+30.0+24.0+rows_height(30.0)+12.0)*s)
	Kit.slip(self,slip,s,a)
	var y := slip.position.y+8.0*s
	var illustrated := Kit.look() == Kit.ILLUSTRATED
	Kit.head(self,slip,y,s,"Scrapbook",30.0,0.0,38.0,a)
	if illustrated:
		Art.tape(self,Vector2(slip.get_center().x,slip.position.y),s*0.9,-0.03,a)
	y += 30.0*s
	var hint := "No photos yet." if _all.is_empty() else ("%d photos" % _all.size() if _all.size() > PER_PAGE else "%d photo%s" % [_all.size(),"" if _all.size() == 1 else "s"])
	if _all.size() > PER_PAGE: hint += "  ·  page %d of %d" % [_at/PER_PAGE+1,(_all.size()+PER_PAGE-1)/PER_PAGE]
	Kit.text(self,Kit.MED,hint,Vector2(slip.position.x+22.0*s,y+9.0*s),12.0,s,0.06,Kit.LAND,0.0,a*0.8)
	y += 24.0*s
	draw_rows(slip,y,s,30.0,15.0,42.0,a)
	for i in _shown.size():
		if i >= _rects.size(): break
		Kit.text(self,Kit.MED,str(_shown[i].stunt),Vector2(slip.end.x-24.0*s,_rects[i].get_center().y),12.0,s,0.06,Kit.CREAM if i == sel and not illustrated else Kit.LAND,1.0,a*0.85)
	if sel < _shown.size(): _draw_print(_shown[sel],slip,s,a)
	var footer := [P_SELECT]
	if _all.size() > PER_PAGE: footer.append(["Left Right","LB RB","page"])
	footer.append(P_BACK)
	draw_footer(footer,s)

## The selected photo as a print to the right of the slip.
func _draw_print(e: Dictionary, slip: Rect2, s: float, a: float) -> void:
	var border := 10.0*s
	var room := Vector2(size.x-slip.end.x-150.0*s,size.y-260.0*s)
	var pw := minf(room.x,room.y*1.5)
	if pw < 120.0*s: return
	var ph := pw/1.5
	var paper := Rect2(Vector2(slip.end.x+64.0*s,slip.position.y+6.0*s),Vector2(pw+2.0*border,ph+border+52.0*s))
	var centre := paper.get_center()
	draw_set_transform(centre,deg_to_rad(1.4),Vector2.ONE)
	var r := Rect2(-paper.size*0.5,paper.size)
	if Kit.look() == Kit.ILLUSTRATED:
		Art.print_stock(self,r,s,a)
	else:
		draw_rect(Rect2(r.position+Vector2(5.0,7.0)*s,r.size),Color(Kit.NIGHT,0.18*a))
		draw_rect(r,Color(Kit.PAPER,a))
	var photo := Rect2(r.position+Vector2(border,border),Vector2(pw,ph))
	var tex := _texture(e)
	if tex != null:
		draw_texture_rect(tex,photo,false,Color(1,1,1,a))
	else:
		draw_rect(photo,Color(Kit.PALE,a))
		Kit.text(self,Kit.MED,"This photo is missing.",photo.get_center(),14.0,s,0.06,Kit.DIM,0.5,a)
	draw_rect(photo,Color(Kit.INK,0.25*a),false,1.0)
	if Kit.look() == Kit.ILLUSTRATED:
		Art.tape(self,Vector2(r.position.x+58*s,r.position.y),s*1.13,-0.11,a)
		Art.tape(self,Vector2(r.end.x-57*s,r.position.y),s*1.07,0.04,a)
	var y := photo.end.y+26.0*s
	var x := photo.position.x+2*s
	if Kit.look() == Kit.ILLUSTRATED:
		Art.sketch(self,Art.CAMERA,Vector2(x+28*s,y),59*s,a)
		x += 65*s
	Kit.text(self,Kit.NUM,str(e.who),Vector2(x,y),18.0,s,0.02,Kit.INK,0.0,a)
	var when := int(e.get("when",0))
	var stunt := str(e.stunt)
	if when > 0: stunt += "  ·  "+Time.get_date_string_from_unix_time(when)
	Kit.text(self,Kit.MED,stunt,Vector2(photo.end.x-2.0*s,y),14.0,s,0.06,Kit.DIM,1.0,a)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
