extends Control
## A short strip for an attempt in progress. Leave the sky clear between
## runs. Keep the same symbols the photographer showed on approach.
const Cue = preload("res://scripts/endless/park_people_cue.gd")
const Hud = preload("res://scripts/endless/ui/flight_hud.gd")
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Chart = preload("res://scripts/endless/ui/isle_invitations.gd")
var _i := -1
var _done := 0
var _miss := false
var _age := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func step(dt: float, air: RefCounted, hidden: bool) -> void:
	var i: int = air.route if air.route >= 0 else air.recent
	visible = not hidden and Hud.hints_on() and i >= 0 and Chart.ITEMS[i].has("moves") and not air.completed
	if not visible:
		_i = -1
		return
	if i != _i or air.done != _done or _miss != (air.route < 0): _age = 0
	_i = i
	_done = air.done
	_miss = air.route < 0
	_age += dt
	queue_redraw()

func _draw() -> void:
	var k := Kit.scale_of(size)
	var moves: Array = Chart.ITEMS[_i].moves
	var unit := float(Cue.STRIP.get_height())
	var start := Vector2(size.x/2.0-(moves.size()-1)*21*k,51*k)
	var a := smoothstep(0.0,0.16,_age)
	if _miss:
		var center := Vector2(size.x*0.5,54*k)
		draw_rect(Rect2(center-Vector2(110,16)*k,Vector2(220,32)*k),Color(Cue.INK,0.8*a))
		Kit.text(self,Kit.MED,"Circle back and try again",center,16,k,0.02,Kit.CREAM,0.5,a)
		return
	for j in moves.size():
		var at := start+Vector2(42*j*k,0)
		var radius := k*(19.0 if j == _done else 15.0)
		var tint := Color("18745d") if j < _done else Cue.INK
		draw_circle(at+Vector2(0,2)*k,radius+1,Color(0,0,0,0.27*a),true,-1,true)
		draw_circle(at,radius+1,Color(tint,a),true,-1,true)
		draw_circle(at,radius-k,Color(Kit.GOLD if j == _done else Cue.PAPER,a),true,-1,true)
		var frame := Cue.GLYPHS.find(moves[j].get("glyph",moves[j].kind))
		if frame < 0: continue
		var r := Vector2.ONE*radius*0.8
		draw_texture_rect_region(Cue.STRIP,Rect2(at-r,2*r),Rect2(unit*frame,0,unit,unit),Color(1,1,1,a))
		if j < _done:
			var tick := at+Vector2(8,10)*k
			draw_circle(tick,7*k,tint,true,-1,true)
			draw_polyline(PackedVector2Array([tick+Vector2(-3,0)*k,tick+Vector2(-1,3)*k,tick+Vector2(4,-3)*k]),Cue.PAPER,2*k,true)
