extends Control
## A person hands the player their photo (docs/design/stunt-park/spec-three-people.md):
## a print, tilted a little, slides in at the top left over the
## flight, holds HOLD s with who took it and the stunt under it, then slides
## away. Takes no input and pauses nothing. `show_photo` while one is up
## replaces it.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Workshop = preload("res://scripts/endless/ui/hangar/workshop_ink.gd")
const Art = preload("res://scripts/endless/ui/book_kit.gd")

signal finished

const IN := 0.45
const HOLD := 6.5
const OUT := 0.4
## The print's photo width, mock px (Kit.FRAME), and its paper border.
const PHOTO_W := 300.0
const BORDER := 6.0
const CAPTION := 27.0
const REWARD := 29.0
const TILT := -1.8
const TOP := 88.0
const BOTTOM := 0.39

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
	# Leave the HUD's top lines and the live streak below the print clear.
	# Fit the image, tilted corners, shadow and optional paint note together.
	var ratio := float(_tex.get_height())/float(_tex.get_width())
	var extra := 0.0 if _skin.is_empty() else REWARD
	var trim := (BORDER+CAPTION+extra)*s
	var tilt := deg_to_rad(TILT)
	var slope := absf(sin(tilt))
	var room := size.y*BOTTOM-(TOP+9.0+2*BORDER*slope)*s-trim
	var pw := minf(PHOTO_W*s,room/(ratio+slope))
	var ph := pw*ratio
	var paper := Vector2(pw+2.0*BORDER*s,ph+trim)
	var rest := paper*0.5+Vector2(30,TOP)*s+Vector2(0,paper.x*slope*0.5)
	var centre := rest-Vector2((1.0-arrive)*80.0*s+leave*(paper.x+60.0*s),0.0)
	draw_set_transform(centre,tilt,Vector2.ONE)
	var r := Rect2(-paper*0.5,paper)
	if Kit.look() == Kit.ILLUSTRATED: Art.print_stock(self,r,s,a)
	else: draw_rect(r,Color(Kit.PAPER,a))
	var photo := Rect2(r.position+Vector2(BORDER,BORDER)*s,Vector2(pw,ph))
	draw_texture_rect(_tex,photo,false,Color(1,1,1,a))
	draw_rect(photo,Color(Kit.INK,0.25*a),false,1.0)
	if Kit.look() == Kit.ILLUSTRATED:
		Art.tape(self,Vector2(0,r.position.y+2*s),s*0.73,0.05,a)
	var y := photo.end.y+CAPTION*0.46*s
	_caption(_who,_stunt,photo.position.x,photo.end.x,y,s,a,Kit.INK,Kit.DIM)
	if not _skin.is_empty():
		# Show the earned livery as a little sketch in the print margin.
		var paint: Dictionary = _skin.livery
		var colours := [paint.body,paint.trim,paint.get("wing",paint.body),paint.dark]
		var note_y := photo.end.y+(CAPTION+(REWARD-BORDER)*0.5)*s
		Workshop.plane(self,Vector2(photo.position.x+17*s,note_y),32*s,colours,a)
		_caption("%s unlocked" % _skin.name,"Hangar · Preset",photo.position.x+38*s,photo.end.x,note_y,s,a,Kit.Notes.TEAL,Kit.DIM)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _caption(left: String, right: String, x: float, end: float, y: float, k: float, a: float, ink: Color, dim: Color) -> void:
	var px := 14.0
	while px > 9 and Kit.text_w(Kit.NUM,left,px,k)+Kit.text_w(Kit.MED,right,px-1,k)+9*k > end-x:
		px -= 0.5
	Kit.text(self,Kit.NUM,left,Vector2(x,y),px,k,0,ink,0,a)
	Kit.text(self,Kit.MED,right,Vector2(end,y),px-1,k,0,dim,1,a)
