extends Control
## A wordless aside attached to the live portrait. The symbols arrive in
## reading order, then leave together. No world-space or screen-edge pins.
const STRIP = preload("res://assets/ui/park_glyphs.svg")
const GLYPHS := ["bounce","koi","arch","bridge","pier","roll","fort","land","camera","under","over","posts"]
const INK := Color("202936")
const PAPER := Color("fff3d5")
const DURATION := 2.8
const STEP := 0.16

var words: Array[String] = []
var age := 0.0
var _rim := Vector2.ZERO
var _outline := PackedVector2Array()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func speak(sequence: Array[String]) -> void:
	words = sequence
	age = 0.0
	_shape()
	hide()

func step(dt: float, circle: TextureRect) -> void:
	age += dt
	visible = not words.is_empty() and age > 0.12 and age < DURATION
	if not visible: return
	_rim = circle.position+circle.size*Vector2(0.25,0.46)
	queue_redraw()

# The little curl at the right points back to the person. Only the middle
# of the paper stretches to accommodate longer phrases.
func _shape() -> void:
	var left := -91.0-75.0*(words.size()-1)
	_outline = PackedVector2Array([Vector2(0,7)])
	_curve(Vector2(-8,-1),Vector2(-12,-2),Vector2(-14,-13))
	_curve(Vector2(-22,-52),Vector2(left+34,-49),Vector2(left+16,-36))
	_curve(Vector2(left-9,-21),Vector2(left-7,20),Vector2(left+14,32))
	_curve(Vector2(left+33,45),Vector2(-29,48),Vector2(-16,14))
	_curve(Vector2(-9,13),Vector2(-4,10),Vector2(0,7))

func _curve(a: Vector2, b: Vector2, to: Vector2) -> void:
	var start := _outline[-1]
	for i in range(1,13):
		_outline.append(start.bezier_interpolate(a,b,to,float(i)/12.0))

func _draw() -> void:
	var k := minf(size.y/830.0,size.x/1340.0)
	var t := age-0.12
	var enter := smoothstep(0.0,0.18,t)
	var leave := smoothstep(DURATION-0.38,DURATION,age)
	var scale_by := k*(0.84+0.16*enter+0.05*sin(PI*enter)-0.12*leave)
	modulate.a = enter*(1.0-leave)
	var anchor := _rim+Vector2(-5.0,-2.0+1.8*sin(t*3.5))*k
	var scale_xy := Vector2.ONE*scale_by
	draw_set_transform(anchor+Vector2(0,4*k),-0.035,scale_xy)
	draw_colored_polygon(_outline,Color(0.07,0.08,0.12,0.32))
	draw_set_transform(anchor,-0.035,scale_xy)
	draw_colored_polygon(_outline,PAPER)
	draw_polyline(_outline,INK,3.0,true)
	var unit := float(STRIP.get_height())
	for i in words.size():
		var beat := smoothstep(0.0,0.2,t-STEP*i)
		if beat <= 0.0: break
		var at := Vector2(-53.0-75.0*(words.size()-1-i),-2.0)
		var glyph := GLYPHS.find(words[i])
		if glyph < 0: continue
		if i > 0:
			var tip := at-Vector2(37,0)
			draw_polyline(PackedVector2Array([tip+Vector2(-4,-6),tip+Vector2(3,0),tip+Vector2(-4,6)]),Color(INK,beat),3.8,true)
		var r := 30.0*(beat+0.22*sin(beat*PI))
		var src := Rect2(glyph*unit,0,unit,unit)
		draw_texture_rect_region(STRIP,Rect2(at-Vector2.ONE*r,Vector2.ONE*2.0*r),src,Color(1,1,1,beat))
