extends "res://scripts/endless/ui/menu_base.gd"
## The title and pause actions float over the scene. The amber flag snaps
## to the action immediately while the little plane banks into position.

const ACTIONS := preload("res://assets/ui/menu_actions.svg")
const ICONS := ["start","hangar","settings","credits","quit","resume","logbook",
	"scrapbook","map","lines","photo","controls","title"]
const RIBBON := preload("res://assets/ui/menu_ribbon.svg")
const BIPLANE := preload("res://assets/ui/menu_biplane.svg")
const LETTERS := preload("res://assets/fonts/barlow-semi-condensed-800-italic-latin.woff2")
const DARK := Color("202936")
const IVORY := Color("fff3d5")
const TURN := 0.22

var _flight := 1.0
var _from_y := 0.0
var _to_y := 0.0

func _init() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func arrive(at := 0) -> void:
	super(at)
	_flight = 1.0
	_to_y = 0.0

func _process(delta: float) -> void:
	super(delta)
	if is_visible_in_tree() and page == null:
		_flight = minf(_flight+delta/TURN,1.0)
		queue_redraw()

func _paint_label(label: String, at: Vector2, px: float, s: float, a: float, on_flag := false) -> void:
	var point := maxi(4,roundi(px*s))
	var base := (at+Vector2(0.0,(LETTERS.get_ascent(point)-LETTERS.get_descent(point))*0.5)).round()
	if not on_flag:
		var edge := maxi(2,roundi(px*s*0.135))
		draw_string_outline(LETTERS,base+Vector2(0,edge*0.5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,point,edge,Color(DARK,a))
		draw_string_outline(LETTERS,base,label,HORIZONTAL_ALIGNMENT_LEFT,-1,point,edge,Color(DARK,a))
	draw_string(LETTERS,base,label,HORIZONTAL_ALIGNMENT_LEFT,-1,point,Color(DARK if on_flag else IVORY,a))

## y is the top of the first row. Rects follow the flag's full width and
## the rows' actual gaps so the optional scrapbook and lines need no offsets.
func draw_actions(origin: Vector2, s: float, h: float, w: float, px: float, a: float) -> void:
	_rects.clear()
	var y := 0.0
	var goal := 0.0
	var cell := float(ACTIONS.get_height())
	var pad := Pad.using_pad()
	for i in rows.size():
		var r: Dictionary = rows[i]
		y += float(r.get("gap",0.0))
		var rect := Rect2(origin+Vector2(0.0,y*s),Vector2(w,h)*s)
		var mid := Vector2(rect.position.x,rect.get_center().y)
		_rects.append(rect)
		var chosen := i == sel
		var t := _sel_t[i]
		var lean := Kit.ease_out(t/Kit.T_LEAN) if chosen else 1.0-Kit.ease_out(-t/Kit.T_LEAN)
		if chosen:
			goal = y+h*0.5
			var ribbon := Rect2(rect.position,rect.size*Vector2(0.83+lean*0.17,1.0))
			draw_texture_rect(RIBBON,Rect2(ribbon.position+Vector2(1.0,3.0)*s,ribbon.size),false,Color(DARK,0.5*a))
			draw_texture_rect(RIBBON,ribbon,false,Color(1,1,1,a))
		var shift := (12.0+lean*6.0)*s
		var icon := ICONS.find(str(r.id))
		var side := (0.85+0.05*lean)*h*s
		if icon >= 0:
			var center := mid+Vector2(shift+h*s*0.42,0.0)
			draw_texture_rect_region(ACTIONS,Rect2(center-Vector2.ONE*side*0.5,Vector2.ONE*side),
				Rect2(icon*cell,0.0,cell,cell),Color(1,1,1,a))
		_paint_label(str(r.label).to_upper(),mid+Vector2(shift+h*s,0.0),px,s,a,chosen)
		var key := str(r.get("pad","")) if pad else str(r.get("key",""))
		if not key.is_empty():
			Kit.keycap(self,key.to_upper(),mid+Vector2(w*0.76*s,0.0),s,DARK if chosen else IVORY,a)
		y += h
	_draw_plane(origin,s,h,goal,a)

func _altitude() -> float:
	return lerpf(_from_y,_to_y,smoothstep(0.0,1.0,_flight))

func _draw_plane(origin: Vector2, s: float, h: float, goal: float, a: float) -> void:
	if _to_y != goal:
		_from_y = _altitude()
		_flight = 1.0 if _to_y == 0.0 else 0.0
		_to_y = goal
	var turn := sin(_flight*PI)
	var angle := signf(_to_y-_from_y)*turn*0.58+sin(age*4.0)*0.05-0.04
	var pos := origin+Vector2(-h*0.59-10.0*turn,_altitude()+sin(age*3.0)*2.2)*s
	var scale_factor := h*s/71.0
	draw_set_transform(pos,angle,Vector2.ONE*scale_factor)
	var plane := Rect2(-51,-34,102,68)
	draw_line(Vector2(-70,-4),Vector2(-53,-4),Color(IVORY,0.92*a),2.6,true)
	draw_line(Vector2(-61,3),Vector2(-52,3),Color(IVORY,0.92*a),2.6,true)
	draw_texture_rect(BIPLANE,Rect2(plane.position+Vector2(1,3),plane.size),false,Color(DARK,0.55*a))
	draw_texture_rect(BIPLANE,plane,false,Color(1,1,1,a))
	# A side view of the spinning blades, foreshortening either side of the hub.
	var hub := Vector2(35,0)
	var blade := Vector2(2.5*sin(age*24.0),23.0*cos(age*24.0))
	draw_line(hub-blade,hub+blade,Color(DARK,a),6.0,true)
	draw_line(hub-blade,hub+blade,Color(IVORY,a),2.8,true)
	draw_circle(hub,5.5,Color(DARK,a),true,-1.0,true)
	draw_circle(hub,3.1,Color("ffb435",a),true,-1.0,true)
	draw_set_transform(Vector2.ZERO)
