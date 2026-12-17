extends Control
## An inset request along the lower edge. The symbols arrive in
## reading order, then leave together. No world-space or screen-edge pins.
const STRIP = preload("res://assets/ui/park_glyphs.svg")
const GLYPHS := ["bounce","koi","arch","bridge","pier","roll","fort","land","camera","under","over","posts"]
const INK := Color("202936")
const PAPER := Color("fff3d5")
const DURATION := 2.8
const STEP := 0.16

var words: Array[String] = []
var age := 0.0
var _leaving := false
var _outline := PackedVector2Array()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func speak(sequence: Array[String]) -> void:
	words = sequence
	age = 0.0
	_leaving = false
	_shape()
	hide()

# Retract before the first delayed shot, even on a late approach.
func step(dt: float, leaving: bool) -> void:
	if leaving and not _leaving:
		_leaving = true
		age = maxf(age,DURATION-0.30) if visible else DURATION
	age += dt
	visible = not words.is_empty() and age > 0.12 and age < DURATION
	if visible: queue_redraw()

func layout(circle: TextureRect) -> void:
	position = circle.position+circle.size*Vector2(0.5,0.745)
	scale = Vector2.ONE*circle.size.y/260.0

func _shape() -> void:
	var half := 41.0+34.0*(words.size()-1)
	_outline = PackedVector2Array([Vector2(-half+36,-37)])
	_curve(Vector2(-half+25,-37),Vector2(half-25,-39),Vector2(half-36,-37))
	_curve(Vector2(half+13,-36),Vector2(half+13,36),Vector2(half-36,37))
	_curve(Vector2(half-25,39),Vector2(-half+25,37),Vector2(-half+36,37))
	_curve(Vector2(-half-13,36),Vector2(-half-13,-36),_outline[0])

func _curve(a: Vector2, b: Vector2, to: Vector2) -> void:
	var start := _outline[-1]
	for i in range(1,13):
		_outline.append(start.bezier_interpolate(a,b,to,float(i)/12.0))

func _draw() -> void:
	var t := age-0.12
	var enter := smoothstep(0.0,0.18,t)
	var leave := smoothstep(DURATION-0.30,DURATION,age)
	var zoom := 0.82+0.18*enter+0.07*sin(PI*enter)-0.16*leave
	modulate.a = enter*(1.0-leave)
	var anchor := Vector2(0,6.0*(1.0-enter)+1.3*sin(t*3.5))
	draw_set_transform(anchor+Vector2(0,3),0,Vector2.ONE*zoom)
	draw_colored_polygon(_outline,Color(0.07,0.08,0.12,0.32))
	draw_set_transform(anchor,0,Vector2.ONE*zoom)
	draw_colored_polygon(_outline,PAPER)
	draw_polyline(_outline,INK,3.0,true)
	var unit := float(STRIP.get_height())
	for i in words.size():
		var local := t-STEP*i
		var beat := smoothstep(0.0,0.2,local)
		if beat <= 0.0: break
		var at := Vector2(68.0*(i-(words.size()-1)*0.5),0)
		var glyph := GLYPHS.find(words[i])
		if glyph < 0: continue
		if i > 0:
			draw_set_transform(anchor,0,Vector2.ONE*zoom)
			var tip := at-Vector2(34,0)
			draw_polyline(PackedVector2Array([tip+Vector2(-4,-6),tip+Vector2(2,0),tip+Vector2(-4,6)]),Color(INK,beat),3.2,true)
		var turn := TAU*smoothstep(0.28,1.22,local) if words[i]=="roll" else 0.0
		var r := 28.0*(beat+0.22*sin(beat*PI))
		draw_set_transform(anchor+at*zoom,turn,Vector2.ONE*zoom)
		var src := Rect2(glyph*unit,0,unit,unit)
		draw_texture_rect_region(STRIP,Rect2(-Vector2.ONE*r,Vector2.ONE*2.0*r),src,Color(1,1,1,beat))
