extends Control
## A person hands the player their photo (docs/design/stunt-park/spec-three-people.md):
## a print, tilted a little, slides up at the left of the screen over the
## flight, holds HOLD s with who took it and the stunt under it, then slides
## away. Takes no input and pauses nothing. `show_photo` while one is up
## replaces it.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")

signal finished

const IN := 0.45
const HOLD := 6.5
const OUT := 0.4
## The print's photo width, mock px (Kit.FRAME), and its paper border.
const PHOTO_W := 430.0
const BORDER := 9.0
const CAPTION := 46.0
const REWARD := 48.0
const TILT := -3.2

var _tex: ImageTexture
var _who := ""
var _stunt := ""
var _skin := {}
var _t := -1.0

func _init() -> void:
	name = "PhotoHandover"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_photo(image: Image, who: String, stunt: String, skin := {}) -> void:
	if image == null or image.is_empty(): return
	_tex = ImageTexture.create_from_image(image)
	_who = who
	_stunt = stunt
	_skin = skin
	_t = 0.0
	visible = true
	queue_redraw()

func showing() -> bool:
	return _t >= 0.0

# A pilot may go straight to the Hangar to try the new paint.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED: hide()
	if what == NOTIFICATION_UNPAUSED and showing(): show()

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
	var extra := 0.0 if _skin.is_empty() else REWARD
	var paper := Vector2(pw+2.0*BORDER*s,ph+(BORDER+CAPTION+extra)*s)
	# On the left: the landing card takes the right as the plane stops.
	var rest := Vector2(paper.x*0.5+64.0*s,size.y*0.45)
	var centre := rest+Vector2(0.0,(1.0-arrive)*90.0*s)-Vector2(leave*(paper.x+90.0*s),0.0)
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
	var room := photo.size.x-24.0*s-Kit.text_w(Kit.NUM,_who,17.0,s,0.02)
	var px := 14.0
	while px > 8 and Kit.text_w(Kit.MED,_stunt,px,s,0.06) > room: px -= 1.0
	Kit.text(self,Kit.MED,_stunt,Vector2(photo.end.x-2.0*s,y),px,s,0.06,Kit.DIM,1.0,a)
	if not _skin.is_empty():
		var band := Rect2(photo.position.x,photo.end.y+(CAPTION-BORDER)*s,pw,REWARD*s)
		draw_rect(band,Color(Kit.INK,a))
		var x := band.position.x+12.0*s
		for part in ["body","trim","dark"]:
			draw_rect(Rect2(x,band.position.y+12.0*s,9.0*s,24.0*s),Color(_skin.livery[part],a))
			x += 9.0*s
		var cy := band.get_center().y
		Kit.text(self,Kit.NUM,"%s unlocked" % _skin.name,Vector2(x+10.0*s,cy),17.0,s,0.02,Kit.GOLD,0.0,a)
		Kit.text(self,Kit.MED,"Hangar  /  Preset",Vector2(band.end.x-12.0*s,cy),14.0,s,0.04,Kit.CREAM,1.0,a)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
