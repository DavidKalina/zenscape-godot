extends "res://scripts/endless/ui/menu_base.gd"
## A spread holds two mounted prints, newest first. Turn a leaf, drag
## the bookmark, or lift a print and browse one photograph at a time.
## Nahanni's book opens with a frame for each challenge (scrapbook_frames.gd).

signal closed

const Art = preload("res://scripts/endless/ui/book_kit.gd")
const Frames = preload("res://scripts/endless/ui/scrapbook_frames.gd")
const W := 550.0
const H := 552.0
const TURN := 0.36
const INK := Color("233f40")
const RUST := Color("a44329")
const PAGE := Color("f5e7c8")
const SHADE := Color("543318")
const TRACK := Rect2(-166,589,332,54)
const ENLARGE := Rect2(-557,591,166,50)
const BACK := Rect2(443,591,114,50)
const MONTHS := ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]

var book: Scrapbook
var _all: Array[Dictionary] = []
## The pages that hold a photograph, as indices of `_all`.
var _prints: Array[int] = []
var _progress := "" # "5 of 13", over the frames.
var _tex := {}
var _at := 0 # Left page's photo index.
var _from := 0
var _turn := 1.0
var _lifted := -1
var _drag := false
var _hover := Vector2.INF

func _init() -> void:
	super()
	name = "ScrapbookPage"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func setup(game: Node) -> void:
	host = game
	if book == null: book = Scrapbook.open()
	if game.get("nahanni_stops") != null:
		_all = Frames.pages(book,game.book)
		_progress = Frames.progress(_all)
		_at = Frames.newest(book,_all) & ~1
	else: _all = book.photos()
	_prints.clear()
	for i in _all.size():
		if _all[i].has("file"): _prints.append(i)
	arrive()

func _count() -> int:
	return _prints.size() if _lifted >= 0 else ceili(_all.size()*0.5)

func _current() -> int:
	return _prints.bsearch(_lifted) if _lifted >= 0 else _at >> 1

func _is_print(index: int) -> bool:
	return index < _all.size() and _all[index].has("file")

## The photograph on this spread that Enter lifts, or -1.
func _near_print() -> int:
	return _at if _is_print(_at) else (_at+1 if _is_print(_at+1) else -1)

func _seek(index: int) -> void:
	if index < 0 or index >= _count() or index == _current(): return
	_from = _at
	if _lifted >= 0:
		_lifted = _prints[index]
		_at = _lifted - _lifted%2
	else:
		_at = index*2
	_turn = 1.0 if _drag or _lifted >= 0 else 0.0
	queue_redraw()

func _page(step: int) -> void:
	_seek(_current()+step)

func back() -> void:
	_drag = false
	if _lifted < 0:
		closed.emit()
	else:
		_lifted = -1
		queue_redraw()

func _toggle(index: int) -> void:
	if _lifted >= 0 or _all.is_empty():
		back()
	elif index >= 0 and _is_print(index):
		_lifted = index
		_turn = 1.0
		queue_redraw()

func _process(delta: float) -> void:
	age += delta
	if taking():
		var lean := _stick.step(delta)
		if lean.x != 0: _page(lean.x)
		elif lean.y != 0: _page(lean.y)
	else: _stick.rest()
	if _turn < 1.0:
		_turn = minf(1.0,_turn+delta/TURN)
		queue_redraw()

func _scale() -> float:
	return minf(size.x/1220.0,size.y/718.0)

func _origin() -> Vector2:
	return (size*0.5-Vector2(0,308)*_scale()).round()

func _scrub(x: float) -> void:
	var unit := clampf((x+145.0)/290.0,0,1)
	_seek(roundi(unit*(_count()-1)))

func _input(event: InputEvent) -> void:
	if not taking() or StickSteps.is_stick(event): return
	if event is InputEventMouse:
		_hover = (_local(event)-_origin())/_scale()
		queue_redraw()
		if event is InputEventMouseMotion:
			if _drag:
				_drag = (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
				if _drag: _scrub(_hover.x)
			return
		if not event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT: _drag = false
			return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _page(-1)
			MOUSE_BUTTON_WHEEL_DOWN: _page(1)
			MOUSE_BUTTON_RIGHT: back()
			MOUSE_BUTTON_LEFT:
				if BACK.has_point(_hover): back()
				elif ENLARGE.has_point(_hover) and not _all.is_empty(): _toggle(_near_print())
				elif TRACK.has_point(_hover) and _count() > 1:
					_drag = true
					_scrub(_hover.x)
				elif absf(_hover.y-616) < 30 and absf(_hover.x) < 257:
					if absf(_hover.x) > 166: _page(signi(roundi(_hover.x)))
				elif _lifted >= 0: back()
				elif _hover.y >= 0 and _hover.y <= H and absf(_hover.x) < W:
					if absf(_hover.x) > W-43: _page(signi(roundi(_hover.x)))
					else: _toggle(_at+int(_hover.x>0))
			_: return
	elif event.is_action_pressed(&"ui_cancel"): back()
	elif event.is_action_pressed(&"ui_accept"): _toggle(_near_print())
	elif _is_key(event,KEY_HOME): _seek(0)
	elif _is_key(event,KEY_END): _seek(_count()-1)
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_page(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	elif event.is_action_pressed(&"ui_left",true) or event.is_action_pressed(&"ui_up",true) or _is_key(event,KEY_A) or _is_key(event,KEY_PAGEUP): _page(-1)
	elif event.is_action_pressed(&"ui_right",true) or event.is_action_pressed(&"ui_down",true) or _is_key(event,KEY_D) or _is_key(event,KEY_PAGEDOWN): _page(1)
	else: return
	_taken()

func _texture(entry: Dictionary) -> Texture2D:
	var key := str(entry.file)
	if not _tex.has(key):
		# Long flights can produce hundreds of prints. Retain only a few spreads.
		if _tex.size() >= 10: _tex.erase(_tex.keys()[0])
		var img := book.load_image(entry)
		_tex[key] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[key]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("101c20a8"))
	var xf := Transform2D(0.0,_origin()).scaled_local(Vector2.ONE*_scale())
	draw_set_transform_matrix(xf)
	_cover()
	if _turn >= 1.0:
		_leaf(xf,_at,false)
		_leaf(xf,_at+1,true)
	else:
		# The outgoing face lifts from the fore-edge. Halfway across
		# the spine the reverse face of the same leaf comes into view.
		var forward := _at > _from
		var right := forward == (_turn < 0.5)
		_leaf(xf,_from if forward else _at,false)
		_leaf(xf,(_at if forward else _from)+1,true)
		var side := 1.0 if right else -1.0
		var compression := absf(cos(_turn*PI))
		var lift := sin(_turn*PI)
		draw_set_transform_matrix(xf)
		var edge := side*W*compression
		_shade(edge,edge+side*60.0*lift,0.28*lift,0)
		var fold := Transform2D(Vector2(compression,-side*lift*0.075),Vector2.DOWN,Vector2.ZERO)
		if compression > 0.004:
			_leaf(xf*fold,(_from if _turn < 0.5 else _at)+int(right),right)
			_shade(0,side*W,0.25*lift,0)
	draw_set_transform_matrix(xf)
	_stitch()
	if _lifted >= 0:
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_rect(Rect2(Vector2.ZERO,size),Color("101a1fe1"))
		_print(xf.translated_local(Vector2(0,H*0.5)).scaled_local(Vector2.ONE*1.9),_lifted)
	draw_set_transform_matrix(xf)
	_controls()
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _cover() -> void:
	var cover := Rect2(-W-28,-16,2*W+56,H+49)
	var binding := StyleBoxFlat.new()
	binding.bg_color = Color("254d49")
	binding.set_corner_radius_all(17)
	binding.shadow_color = Color("10120dd0")
	binding.shadow_size = 26
	binding.shadow_offset = Vector2(3,14)
	draw_style_box(binding,cover)
	binding.shadow_size = 0
	binding.bg_color = Color.TRANSPARENT
	binding.set_border_width_all(2)
	binding.border_color = Color("b28a50")
	draw_style_box(binding,cover.grow(-6))
	for j in range(6,0,-1):
		var layers := Rect2(-W-j*2,j*2,2*W+4*j,H+3)
		draw_rect(layers,Color("d8bd8e") if j%2 else Color("eddbb4"))
		draw_rect(layers,Color("987044bb"),false,1.0)
	var bookmark := PackedVector2Array([Vector2(358,H),Vector2(397,H),Vector2(397,H+57),Vector2(377,H+44),Vector2(358,H+57)])
	draw_colored_polygon(bookmark,RUST)
	for x in [362,393]:
		draw_line(Vector2(x,H),Vector2(x,H+45),Color("f6b25a"),1.5)

func _shade(x: float, end: float, a: float, b: float) -> void:
	draw_polygon(PackedVector2Array([Vector2(x,0),Vector2(end,0),Vector2(end,H),Vector2(x,H)]),
		PackedColorArray([Color(SHADE,a),Color(SHADE,b),Color(SHADE,b),Color(SHADE,a)]))

func _stitch() -> void:
	for i in 11:
		var mid := Vector2(0,36+i*48)
		for sign_x in [-1,1]:
			var eye := mid+Vector2(8*sign_x,0)
			draw_circle(eye,4,Color("836342"))
			draw_circle(eye,2.8,Color("432819"))
		var thread := PackedVector2Array([mid-Vector2(8,0),mid-Vector2(0,2),mid+Vector2(8,0)])
		draw_polyline(thread,Color("573315"),4,true)
		draw_polyline(thread,Color("f8d98c"),2,true)

func _leaf(xf: Transform2D, index: int, right: bool) -> void:
	draw_set_transform_matrix(xf)
	var x := 0.0 if right else -W
	var rect := Rect2(x,0,W,H)
	var c := rect.get_center().x
	var quad := PackedVector2Array([rect.position,Vector2(rect.end.x,0),rect.end,Vector2(x,H)])
	draw_rect(rect,PAGE)
	Kit._mottle_over(self,quad,rect,1.0)
	var side := 1.0 if right else -1.0
	_shade(0,side*18,0.34,0.08)
	_shade(side*18,side*57,0.08,0)
	_shade(side*(W-20),side*W,0,0.08)
	draw_line(Vector2(c-225,69),Vector2(c+225,69),Color("9972447d"),1.3)
	var head := "FLIGHT PHOTOGRAPHS" if right else "SCRAPBOOK"
	Kit.text(self,Kit.MED,head,Vector2(c-225,45),16,1,0.18,INK)
	if index < _all.size():
		var entry := _all[index]
		if not right and entry.has("frame"):
			Kit.text(self,Kit.MED,_progress.to_upper(),Vector2(c-225+Kit.text_w(Kit.MED,head,16,1,0.18)+16,45),16,1,0.18,Color(INK,0.62))
		if int(entry.get("when",0)) > 0:
			var date := Time.get_date_dict_from_unix_time(int(entry.when))
			Kit.text(self,Kit.NUM,"%02d %s %04d"%[date.day,MONTHS[date.month-1],date.year],Vector2(c+225,45),18,1,0.03,RUST,1)
		var mount := xf*Transform2D(0.026 if right else -0.034,Vector2(c,241))
		if entry.has("file"):
			_print(mount,index)
			draw_set_transform_matrix(xf)
			var who := str(entry.who)
			if who.is_empty(): who = "A spectator"
			Kit.text(self,Kit.MED,"PHOTOGRAPH BY",Vector2(c-217,427),14,1,0.14,RUST)
			var px := 32.0
			while px > 14 and Kit.text_w(Kit.SERIF,who,px,1)>310: px -= 1
			Kit.text(self,Kit.SERIF,who,Vector2(c-217,465),px,1,0,INK)
			Art.sketch(self,Art.PLANE if right else Art.CAMERA,Vector2(c+154,446),104)
		else:
			draw_set_transform_matrix(mount)
			Frames.draw(self,entry)
			draw_set_transform_matrix(xf)
			Frames.words(self,entry,c)
	else:
		Art.sketch(self,Art.COAST if right else Art.PLANE,Vector2(c,221),324 if right else 178)
		Kit.text(self,Kit.SERIF,"More skies ahead" if right else "Your first flight",Vector2(c,352),34,1,0,INK,0.5)
		if not right: Kit.text(self,Kit.MED,"Fly past a photographer to collect a print.",Vector2(c,397),19,1,0,Kit.DIM,0.5)
	if index < _all.size():
		Kit.text(self,Kit.NUM,"%02d"%(index+1),Vector2(c,516),17,1,0.06,Kit.DIM,0.5)
		for d in [-1,1]: draw_line(Vector2(c+d*31,516),Vector2(c+d*86,516),Kit.RULE,1.0)
	if (_at>0 and not right) or (_at+2<_all.size() and right):
		var tip := Vector2(side*W,H)
		var fold := PackedVector2Array([tip-Vector2(0,38),tip-Vector2(side*38,0),tip-Vector2(side*35,35)])
		draw_colored_polygon(fold,Color("d2b689"))
		draw_line(fold[0],fold[1],Color("a1875a"),1,true)

func _print(xf: Transform2D, index: int) -> void:
	draw_set_transform_matrix(xf)
	var entry := _all[index]
	var r := Rect2(-224,-136,448,272)
	Art.print_stock(self,r,1,1.0)
	var photo := Rect2(-214,-126,428,214)
	var tex := _texture(entry)
	draw_rect(photo,Color("d6c6a6"))
	if tex != null:
		var dims := tex.get_size()
		dims *= minf(photo.size.x/dims.x,photo.size.y/dims.y)
		draw_texture_rect(tex,Rect2(photo.get_center()-dims*0.5,dims),false)
	else: Kit.text(self,Kit.MED,"This photo is missing.",photo.get_center(),18,1,0,Kit.DIM,0.5)
	draw_rect(photo,Color(Kit.INK,0.26),false,1.0)
	var px := 23.0
	while px > 12 and Kit.text_w(Kit.NUM,entry.stunt,px,1)>415: px -= 1
	Kit.text(self,Kit.NUM,entry.stunt,Vector2(0,110),px,1,0.02,INK,0.5)
	if _lifted == -1:
		Art.tape(self,Vector2(-161,-136),1.12,-0.11,1.0)
		Art.tape(self,Vector2(161,-136),1.11,0.06,1.0)

func _controls() -> void:
	var y := 616.0
	var count := _count()
	if count > 1:
		var alpha := float(_current())/(count-1)
		draw_line(Vector2(-145,y),Vector2(145,y),Color("fce3b887"),4)
		draw_line(Vector2(-145,y),Vector2(-145+290*alpha,y),Kit.GOLD,4)
		draw_circle(Vector2(-145+290*alpha,y),10 if _drag or TRACK.has_point(_hover) else 8,Kit.GOLD,true,-1,true)
		for d in [-1,1]:
			var live: bool = _current()+d >= 0 and _current()+d < count
			var at := Vector2(206*d,y)
			var col := Kit.GOLD if live and at.distance_to(_hover)<29 else Kit.CREAM
			draw_circle(at,22,Color("131b20c7"),true,-1,true)
			draw_polyline(PackedVector2Array([at+Vector2(-4*d,-9),at+Vector2(5*d,0),at+Vector2(-4*d,9)]),Color(col,1 if live else 0.3),3,true)
		var label := "Photo" if _lifted >= 0 else "Spread"
		Kit.text(self,Kit.NUM,"%s %d / %d"%[label,_current()+1,count],Vector2(-256,y),20,1,0.03,Kit.CREAM,1)
	if not _all.is_empty():
		var action := "Return" if _lifted >= 0 else "Enlarge"
		var live := _lifted >= 0 or _near_print() >= 0
		var a := 1.0 if live else 0.3
		Kit.keycap(self,"A" if Pad.using_pad() else "Enter",Vector2(-475,y),1.2,Kit.CREAM,a)
		Kit.text(self,Kit.MED,action,Vector2(-464,y),18,1,0.02,Kit.GOLD if live and ENLARGE.has_point(_hover) else Kit.CREAM,0,a)
	Kit.keycap(self,"B" if Pad.using_pad() else "Esc",Vector2(482,y),1.2,Kit.CREAM)
	Kit.text(self,Kit.MED,"Back",Vector2(493,y),18,1,0.02,Kit.GOLD if BACK.has_point(_hover) else Kit.CREAM)
