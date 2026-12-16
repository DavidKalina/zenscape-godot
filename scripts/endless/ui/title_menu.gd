extends "res://scripts/endless/ui/illustrated_menu.gd"
## Title over the parked plane. The stage lifts the veil on present(),
## takes the Start or Quit signal and calls leave() to fade the menu.

signal picked(what: String)

const WORDMARK := preload("res://assets/ui/stunt_park_wordmark.svg")
const CreditsPage = preload("res://scripts/endless/ui/credits_page.gd")

## The dark veil the game opens under, lifting over VEIL s (the old title's).
const VEIL := 1.4
const VEIL_COL := Color("0b0e12")
const LEAVE := 0.35

var _veil := 0.0
var _fade := 1.0
var _leaving := false

func _init(game: Node = null) -> void:
	super()
	host = game
	name = "TitleMenu"
	rows = [{"id":"start","label":"Start"},{"id":"hangar","label":"Hangar"},{"id":"settings","label":"Settings"},
		{"id":"credits","label":"Credits"},{"id":"quit","label":"Quit","gap":8.0}]
	active = false

## Lift the veil as the actions slide in.
func present() -> void:
	show()
	active = true
	_leaving = false
	_fade = 1.0
	_veil = 1.0
	arrive(0)

## Goes: faded over LEAVE s, then hidden; no input from now.
func leave() -> void:
	active = false
	_leaving = true

## The row picked now (0 is Start), as the old title answered.
func selected() -> int:
	return sel

func tick(delta: float) -> void:
	if _veil > 0.0:
		_veil = maxf(0.0,_veil-delta/VEIL)
		queue_redraw()
	if _leaving:
		_fade = maxf(0.0,_fade-delta/LEAVE)
		queue_redraw()
		if _fade <= 0.0:
			_leaving = false
			hide()

func pick(i: int) -> void:
	match str(rows[i].id):
		"start": picked.emit("start")
		"hangar": open_hangar()
		"settings": open_settings()
		"credits": open_page(CreditsPage.new())
		"quit": picked.emit("quit")

func _draw() -> void:
	var s := k()
	if page == null:
		var logo := Rect2(Vector2(36,63)*s,Vector2(504,280)*s)
		draw_texture_rect(WORDMARK,Rect2(logo.position+Vector2(2,6)*s,logo.size),false,Color(Kit.NIGHT,0.35*_fade))
		draw_texture_rect(WORDMARK,logo,false,Color(1,1,1,_fade))
		var arrival := Kit.slip_in(age)
		draw_actions(Vector2(114.0-arrival.x,391.0)*s,s,57.0,326.0,35.0,arrival.y*_fade)
		draw_footer([P_SELECT,P_CHOOSE],s,_fade)
	draw_toast(s)
	if _veil > 0.0: draw_rect(Rect2(Vector2.ZERO,size),Color(VEIL_COL,_veil))
