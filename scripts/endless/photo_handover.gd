extends Control
## A person hands the player their photo (docs/design/stunt-park/spec-three-people.md):
## a print, tilted a little, slides up at the right of the screen over the
## flight, holds HOLD s with who took it and the stunt under it, then slides
## away. Takes no input and pauses nothing. `show_photo` while one is up
## replaces it.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")

signal finished

const IN := 0.45
const HOLD := 4.2
const OUT := 0.4
## The print's photo width, mock px (Kit.FRAME), and its paper border.
const PHOTO_W := 300.0
const BORDER := 9.0
const CAPTION := 46.0
const TILT := -3.2

var _tex: ImageTexture
var _who := ""
var _stunt := ""
var _t := -1.0

func _init() -> void:
	name = "PhotoHandover"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_photo(image: Image, who: String, stunt: String) -> void:
	if image == null or image.is_empty(): return
	_tex = ImageTexture.create_from_image(image)
	_who = who
	_stunt = stunt
	_t = 0.0
	visible = true
	queue_redraw()

func showing() -> bool:
	return _t >= 0.0

func _process(delta: float) -> void:
	if _t < 0.0: return
	_t += delta
	if _t >= IN+HOLD+OUT:
		_t = -1.0
		visible = false
		_tex = null
		finished.emit()
	queue_redraw()

func _draw() -> void:
	if _t < 0.0 or _tex == null: return
	var s := Kit.scale_of(size)
	var arrive := Kit.ease_out(clampf(_t/IN,0.0,1.0))
	var leave := clampf((_t-IN-HOLD)/OUT,0.0,1.0)
	leave = leave*leave
	var a := minf(clampf(_t/(IN*0.6),0.0,1.0),1.0-leave)
	var pw := PHOTO_W*s
	var ph := pw*float(_tex.get_height())/float(_tex.get_width())
	var paper := Vector2(pw+2.0*BORDER*s,ph+BORDER*s+CAPTION*s)
	# Lower right, clear of the flight HUD's chips and the plane in the middle.
	var rest := Vector2(size.x-paper.x*0.5-64.0*s,size.y*0.56)
	var centre := rest+Vector2(0.0,(1.0-arrive)*90.0*s)+Vector2(leave*(paper.x+90.0*s),0.0)
	var tilt := deg_to_rad(TILT+(1.0-arrive)*4.0)
	draw_set_transform(centre,tilt,Vector2.ONE)
	var r := Rect2(-paper*0.5,paper)
	# A soft shadow, the paper, the photo.
	for i in 3:
		var grow := (3.0+float(i)*3.0)*s
		draw_rect(Rect2(r.position+Vector2(4.0,6.0)*s-Vector2.ONE*grow*0.5,r.size+Vector2.ONE*grow),Color(Kit.NIGHT,0.10*a))
	draw_rect(r,Color(Kit.PAPER,a))
	var photo := Rect2(r.position+Vector2(BORDER,BORDER)*s,Vector2(pw,ph))
	draw_texture_rect(_tex,photo,false,Color(1,1,1,a))
	draw_rect(photo,Color(Kit.INK,0.25*a),false,1.0)
	var y := photo.end.y+CAPTION*0.42*s
	Kit.text(self,Kit.NUM,_who,Vector2(photo.position.x+2.0*s,y),17.0,s,0.02,Kit.INK,0.0,a)
	Kit.text(self,Kit.MED,_stunt,Vector2(photo.end.x-2.0*s,y),14.0,s,0.06,Kit.DIM,1.0,a)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
