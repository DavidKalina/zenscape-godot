extends Control
## The shop's panel (shop_view.gd owns it): a card on the screen's right edge,
## vertically centred, its height what the content needs up to a share of the
## screen. A head (title, sections with their counts, the money), a list of
## rows that scrolls smoothly (preview, name, rarity, price or OWNED / WORN),
## and a foot (what Enter does, the keys). The plane stands clear to its left
## wearing the choice. Everything is drawn here; the view holds the choice and
## the keys.
##
## `view.rows` is [{id, slot, s (selection 0..1), pulse, ...}], `view.chosen`
## the index in it. A row's slot is its section (ShopStock SECTIONS): the
## head's tabs, drawn as small as they must be to fit the panel, the count
## only on the one shown. A part's row (a look's pattern, finish or decal)
## shows the little plane in the part's `thumb` colours.

const Ink = preload("res://scripts/endless/ui/hangar/workshop_ink.gd")
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const FlightHud = preload("res://scripts/endless/ui/flight_hud.gd")
const ShopStock = preload("res://scripts/endless/shop_stock.gd")
const Pad = preload("res://scripts/pad.gd")

const CARD := Color("fffbec")
const CHOSEN := Color("f1d798")

## Sizes in the kit's mock px (1280x800), times `k`.
const PANEL_W := 400.0
const MARGIN := 26.0
const HEAD_H := 100.0
const FOOT_H := 92.0
const ROW_H := 62.0
const THUMB_W := 88.0
const WANT_ROWS := 5.6
## The most of the screen's height the panel takes.
const MAX_SHARE := 0.64

var view: Control
var _k := 1.0
var _panel := Rect2()
var _list := Control.new()
var _mine: Array = []
## Eased: how far the panel has slid in, the list's scroll (px), the money shown.
var _rise := 0.0
var _scroll := 0.0
var _slot_shown := ""
var _money_shown := -1.0
var _t := 0.0
## Hit areas from the last draw, for the mouse: [{rect, index}] and [{rect, slot}].
var _hits: Array = []
var _tab_hits: Array = []
var shake := 0.0

func _ready() -> void:
	name = "ShopPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Clip the scrolling samples so paper grain continues across both margins.
	_list.clip_contents = true
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.draw.connect(_draw_list)
	add_child(_list)

## The rows in `slot`, as indices into view.rows.
func _in_slot(slot: String) -> Array:
	var out: Array = []
	for k in view.rows.size():
		if view.rows[k].slot == slot: out.append(k)
	return out

## The panel's size in mock px for this screen: the content, capped.
func _panel_mock(screen: Vector2, k: float, count: int) -> Vector2:
	var want := HEAD_H+FOOT_H+minf(float(count),WANT_ROWS)*ROW_H+8.0
	return Vector2(PANEL_W,minf(want,MAX_SHARE*screen.y/k))

func _list_h(h: float) -> float:
	return h-HEAD_H-FOOT_H

func _scroll_target(at: int, count: int, list_h: float) -> float:
	var total := count*ROW_H+8.0
	return clampf(at*ROW_H+ROW_H*0.5-list_h*0.5,0.0,maxf(0.0,total-list_h))

func _process(delta: float) -> void:
	if view == null or view.rows.is_empty(): return
	_t += delta
	var screen := get_viewport_rect().size
	if size != screen:
		position = Vector2.ZERO
		size = screen
	var ease_by := 1.0-exp(-13.0*delta)
	_rise = minf(1.0,_rise+delta/0.42)
	var cur: Dictionary = view.rows[view.chosen]
	_mine = _in_slot(cur.slot)
	_k = Kit.scale_of(screen)
	var pm := _panel_mock(screen,_k,_mine.size())
	var goal := _scroll_target(_mine.find(view.chosen),_mine.size(),_list_h(pm.y))*_k
	if _slot_shown != cur.slot:
		_slot_shown = cur.slot
		_scroll = goal
	_scroll += (goal-_scroll)*(1.0-exp(-11.0*delta))
	for r: Dictionary in view.rows:
		var want := 1.0 if r == cur else 0.0
		r.s += (want-r.s)*ease_by
		r.pulse = maxf(0.0,r.pulse-delta*1.7)
	var money := float(view.book.money)
	if _money_shown < 0.0: _money_shown = money
	_money_shown += (money-_money_shown)*(1.0-exp(-9.0*delta))
	if absf(money-_money_shown) < 0.6: _money_shown = money
	shake = maxf(0.0,shake-delta*3.2)

	var px := pm*_k
	var slide := (1.0-Kit.ease_out(_rise))*(px.x+MARGIN*_k*2.0)
	_panel = Rect2(Vector2(screen.x-px.x-MARGIN*_k+slide,(screen.y-px.y)*0.5),px)
	_list.position = _panel.position+Vector2(0,HEAD_H*_k)
	_list.size = Vector2(px.x,_list_h(pm.y)*_k)
	_list.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if _mine.is_empty(): return
	_tab_hits.clear()
	Kit.slip(self,_panel,_k)
	_draw_head(_k,_mine.size())
	_draw_foot(_k,view.rows[view.chosen])

func _draw_list() -> void:
	if _mine.is_empty(): return
	_hits.clear()
	# Use screen coordinates in the list too, for hit testing.
	_list.draw_set_transform(-_list.position)
	var k := _k
	var top := _list.position.y
	var bot := top+_list.size.y
	var pw := _list.size.x
	var total := _mine.size()*ROW_H*k+8.0*k
	for n in _mine.size():
		var y := top+4.0*k+n*ROW_H*k-_scroll
		if y+ROW_H*k < top-2.0*k or y > bot+2.0*k: continue
		_draw_row(view.rows[_mine[n]],_mine[n],Rect2(_panel.position.x+14.0*k,y,pw-28.0*k,(ROW_H-6.0)*k),k,top,bot)
	var body := Kit.Notes.IVORY if Kit.look() == Kit.ILLUSTRATED else Kit.PAPER
	# Fades where more lie beyond.
	var fh := 18.0*k
	var more_up := clampf(_scroll/(ROW_H*k*0.6),0.0,1.0)
	var more_dn := clampf((total-_list.size.y-_scroll)/(ROW_H*k*0.6),0.0,1.0)
	var c1 := Color(body,0.0)
	var x0 := _list.position.x+2*k
	var x1 := _list.position.x+pw-9*k
	_list.draw_polygon(PackedVector2Array([Vector2(x0,top),Vector2(x1,top),Vector2(x1,top+fh),Vector2(x0,top+fh)]),
		PackedColorArray([Color(body,more_up),Color(body,more_up),c1,c1]))
	_list.draw_polygon(PackedVector2Array([Vector2(x0,bot-fh),Vector2(x1,bot-fh),Vector2(x1,bot),Vector2(x0,bot)]),
		PackedColorArray([c1,c1,Color(body,more_dn),Color(body,more_dn)]))
	for dir in [-1,1]:
		var alpha := more_up if dir < 0 else more_dn
		if alpha < 0.05: continue
		var at := Vector2(_panel.get_center().x,(top if dir < 0 else bot)-dir*6*k)
		_list.draw_polyline(PackedVector2Array([at+Vector2(-5,-2*dir)*k,at+Vector2(0,2*dir)*k,at+Vector2(5,-2*dir)*k]),Color(Kit.TEAL,alpha),maxf(1.0,2*k),true)

## The title, the sections (with how many each holds) and the money.
func _draw_head(k: float, count_in_slot: int) -> void:
	var cur_slot: String = view.rows[view.chosen].slot
	var px := _panel.position.x+22.0*k
	var y := _panel.position.y+31.0*k
	Kit.Notes.icon(self,"Shop",Vector2(px+14*k,y),32*k)
	Kit.text(self,Kit.SERIF,"The Shop",Vector2(px+38*k,y),26.0,k,0,Kit.INK)
	Ink.price(self,Vector2(_panel.end.x-22.0*k,y),str(roundi(_money_shown)),18.0,k,Kit.INK)
	# The sections: every name, the one shown with how many of it are had;
	# as large as fits the panel's width.
	var x := px
	var ty := _panel.position.y+72.0*k
	var held := 0
	for r: Dictionary in view.rows:
		if r.slot != cur_slot: continue
		if ShopStock.has(view.book,r.id): held += 1
	var count := "%d/%d" % [held,count_in_slot]
	var fs_tab := 15.0
	var gap := 30.0
	var room := _panel.end.x-22.0*k-px
	while fs_tab > 9.0:
		var need := Kit.text_w(Kit.NUM,count,fs_tab-3.0,k,0.04)+6.0*k-gap*k
		for slot: String in ShopStock.SECTIONS: need += Kit.text_w(Kit.MED,String(ShopStock.SLOT_NAMES.get(slot,slot)).to_upper(),fs_tab,k,0.1)+gap*k
		if need <= room: break
		fs_tab -= 0.5
		gap = maxf(gap-2.0,11.0)
	for slot: String in ShopStock.SECTIONS:
		var label := String(ShopStock.SLOT_NAMES.get(slot,slot))
		var on := slot == cur_slot
		# Keep the original tab widths and hit areas.
		var full := Kit.text_w(Kit.MED,label.to_upper(),fs_tab,k,0.1)
		if on: full += 6.0*k+Kit.text_w(Kit.NUM,count,fs_tab-3.0,k,0.04)
		var words := label+" "+count if on else label
		Kit.text(self,Kit.MED,words,Vector2(x+0.5*full,ty),fs_tab+1,k,0.01,Kit.TEAL if on else Kit.LAND,0.5)
		if on:
			draw_line(Vector2(x,ty+11*k),Vector2(x+full,ty+10*k),Kit.TEAL,2.0*k,true)
		_tab_hits.append({"rect":Rect2(x-gap*0.5*k,ty-15.0*k,full+gap*k,36.0*k),"slot":slot})
		x += full+gap*k
	Kit.hair(self,Vector2(px,_panel.position.y+(HEAD_H-4.0)*k),_panel.end.x-22.0*k,k,Kit.RULE)

## The foot: what the key does for the chosen item, and the keys.
func _draw_foot(k: float, cur: Dictionary) -> void:
	var item := ShopStock.item(cur.id)
	var x := _panel.position.x+22.0*k
	var top := _panel.end.y-FOOT_H*k
	Kit.hair(self,Vector2(x,top+2.0*k),_panel.end.x-22.0*k,k,Kit.RULE)
	var had: bool = ShopStock.has(view.book,cur.id)
	var worn: bool = ShopStock.wearing(view.book,cur.id)
	var price := int(item.get("price",0))
	var money := int(view.book.money)
	var yy := top+27.0*k
	var key := Pad.pick("Enter","X")
	if worn:
		Kit.text(self,Kit.MED,"On your plane",Vector2(x,yy),17.0,k,0.01,Kit.TEAL)
	elif had or price <= money:
		var w := Kit.text(self,Kit.MED,key,Vector2(x,yy),16.0,k,0.01,Kit.TEAL)
		var action := "Wear it" if had else "Buy for %d" % price
		w += 10*k
		w += Kit.text(self,Kit.MED,action,Vector2(x+w,yy),16.0,k,0.01,Kit.INK)
		if not had: FlightHud.draw_coin(self,Vector2(x+w+13*k,yy),17.0*k)
	else:
		var sx := sin(_t*60.0)*6.0*k*shake
		Kit.text(self,Kit.MED,"%d more to buy" % (price-money),Vector2(x+sx,yy),16.0,k,0.01,Kit.HEAD)
	var h1 := Pad.pick("W S choose  ·  Q E section  ·  Esc leave","Stick choose  ·  LB RB section  ·  B leave")
	var h2 := Pad.pick("Space take off","A take off")
	Kit.text(self,Kit.MED,h1,Vector2(x,top+53.0*k),13.0,k,0.02,Kit.DIM)
	Kit.text(self,Kit.MED,h2,Vector2(x,top+71.0*k),13.0,k,0.02,Kit.DIM)

func _draw_row(r: Dictionary, index: int, rect0: Rect2, k: float, top: float, bot: float) -> void:
	var item := ShopStock.item(r.id)
	var s: float = r.s
	var pop: float = r.pulse
	var had: bool = ShopStock.has(view.book,r.id)
	var worn: bool = ShopStock.wearing(view.book,r.id)
	var price := int(item.get("price",0))
	var can := had or price <= int(view.book.money)
	var rare := ShopStock.rarity(item)
	var rc: Color = ShopStock.RARITY_COLOURS.get(rare,Kit.PALE)
	var a := 0.82+0.18*s
	var dim := 1.0 if can else 0.8
	# The chosen row slides out a little and grows.
	var grow := (3.0*s+4.0*sin(pop*PI)*pop)*k
	var sh := sin(_t*60.0)*7.0*k*shake*s
	var rect := Rect2(rect0.position+Vector2(-9.0*k*s+sh,0),rect0.size).grow_individual(grow*0.5,grow,grow*0.5+9.0*k*s,grow)
	_hits.append({"rect":Rect2(rect.position.x,maxf(rect.position.y,top),rect.size.x,minf(rect.end.y,bot)-maxf(rect.position.y,top)),"index":index})

	# A paper sample with a paint wash behind the miniature.
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD.lerp(CHOSEN,s).lerp(Kit.CREAM,pop*0.4)
	sb.set_corner_radius_all(roundi(8*k))
	sb.border_color = Color(Kit.SEPIA,0.15+0.36*s)
	sb.set_border_width_all(maxi(1,roundi(k)))
	_list.draw_style_box(sb,rect)
	var pv := Rect2(rect.position+Vector2(5,5)*k,Vector2(THUMB_W*k,rect.size.y-10.0*k))
	var cols := _colours(item)
	var tint := Color("f2ead6")
	if not cols.is_empty(): tint = tint.lerp(cols[0],0.18)
	Kit.Notes.key(_list,pv,k,tint,1.0)
	if r.slot == "paint" or item.has("thumb"):
		Ink.plane(_list,pv.get_center(),minf(pv.size.x*0.84,pv.size.y*1.38),cols,dim)
	else: _draw_ribbon(pv,cols,dim,k)

	# The state or price, right.
	var rx := rect.end.x-12.0*k
	var cy := rect.get_center().y
	var right_w := 0.0
	if worn or had:
		var word := "Worn" if worn else "Owned"
		right_w = Kit.text_w(Kit.MED,word,14.0,k,0.01)+20*k
		var tag := Rect2(rx-right_w,cy-11*k,right_w,22*k)
		Kit.Notes.key(_list,tag,k,Kit.TEAL,a if worn else 0.14*a)
		Kit.text(_list,Kit.MED,word,tag.get_center(),14.0,k,0.01,Kit.CREAM if worn else Kit.TEAL,0.5)
	else:
		right_w = Ink.price(_list,Vector2(rx,cy),str(price),16.0,k,Kit.INK if can else Kit.HEAD)

	# Name and rarity, with a small spot of the rarity's ink.
	var nx := pv.end.x+13.0*k
	var room := (rx-right_w-10.0*k)-nx
	var nm := String(item.get("name",""))
	var px := 17.0
	while px > 11.0 and Kit.text_w(Kit.MED,nm,px,k,0.01) > room: px -= 0.5
	Kit.text(_list,Kit.MED,nm,Vector2(nx,cy-9*k),px,k,0.01,Kit.INK)
	var dc := Vector2(nx+4.0*k,cy+11.0*k)
	_list.draw_circle(dc,4*k,rc,true,-1.0,true)
	_list.draw_circle(dc,4*k,Color(Kit.INK,0.4),false,maxf(1.0,k),true)
	Kit.text(_list,Kit.MED,rare.capitalize(),Vector2(nx+13*k,cy+11*k),12.5,k,0.02,Kit.DIM)

func _colours(i: Dictionary) -> Array:
	if i.has("thumb"): return i.thumb
	if i.has("livery"):
		var l: Dictionary = i.livery
		return [l.get("body",Color.WHITE),l.get("trim",Color.WHITE),l.get("wing",Color.WHITE),l.get("dark",Color.BLACK)]
	return i.get("colours",[])

## A ribbon in the paint's two colours, rippling across the plate.
func _draw_ribbon(pv: Rect2, cols: Array, a: float, kc: float) -> void:
	var c := pv.get_center()
	if cols.is_empty():
		var rr := minf(pv.size.x,pv.size.y)*0.26
		_list.draw_arc(c,rr,0.0,TAU,40,Color(Kit.DIM,0.65*a),2.0*kc,true)
		_list.draw_line(c+Vector2(-0.7,0.7)*rr,c+Vector2(0.7,-0.7)*rr,Color(Kit.DIM,0.65*a),2.0*kc,true)
		return
	var main: Color = cols[0]
	var alt: Color = cols[1] if cols.size() > 1 else main
	var n := 14
	var x0 := pv.position.x+10.0*kc
	var x1 := pv.end.x-10.0*kc
	var half := 9.0*kc
	var top_pts := PackedVector2Array()
	var low_pts := PackedVector2Array()
	for i in n+1:
		var f := float(i)/n
		var x := lerpf(x0,x1,f)
		var y := c.y+sin(f*TAU*1.15+0.6+_t*2.2)*11.0*kc*(0.35+f*0.65)
		var slope := cos(f*TAU*1.15+0.6+_t*2.2)*0.6
		top_pts.append(Vector2(x,y-half))
		low_pts.append(Vector2(x+slope*2.0*kc,y+half))
	for i in n:
		var quad := PackedVector2Array([top_pts[i],top_pts[i+1],low_pts[i+1],low_pts[i]])
		var col := main if i % 5 != 2 else alt
		_list.draw_colored_polygon(quad,Color(col.darkened(0.12 if i % 2 == 0 else 0.0),a))
	_list.draw_polyline(top_pts,Color(Kit.INK,a),maxf(1.0,kc),true)
	_list.draw_polyline(low_pts,Color(Kit.INK,a),maxf(1.0,kc),true)
	for i in n:
		var m0 := top_pts[i].lerp(low_pts[i],0.5)
		var m1 := top_pts[i+1].lerp(low_pts[i+1],0.5)
		_list.draw_line(m0,m1,Color(alt,a),maxf(1.5,3.0*kc),true)

# --- The mouse -----------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b == null or not b.pressed: return
	if b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_LEFT:
		view.choose(-1)
	elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN or b.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
		view.choose(1)
	elif b.button_index == MOUSE_BUTTON_LEFT:
		for h: Dictionary in _tab_hits:
			if (h.rect as Rect2).has_point(b.position):
				view.choose_slot(h.slot)
				return
		for h: Dictionary in _hits:
			if (h.rect as Rect2).has_point(b.position):
				if int(h.index) == view.chosen: view.act()
				else: view.choose_to(int(h.index))
				return
