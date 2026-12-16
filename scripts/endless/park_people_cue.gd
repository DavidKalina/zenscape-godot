extends Control
## What the park's people show over their heads (park_people.gd): the
## request as a row of glyphs that fill as each is done, a heart when it's
## answered and a small photo when one is waiting. Drawn only when set.
const Glyphs = preload("res://scripts/endless/near_glyphs.gd")
const INK := Color("16181d")
const GOLD := Color("ffd36b")
const CREAM := Color("fff1d2")

## One entry per person shown: {at (screen, over the head), ask, done,
## photo, joy (the cheer's clock or -1), pinned (held at the screen's edge),
## fade}.
var marks: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func show_marks(list: Array[Dictionary]) -> void:
	if list.is_empty() and marks.is_empty(): return
	marks = list
	queue_redraw()

func _draw() -> void:
	var k := clampf(minf(size.y/800.0,size.x/1024.0),0.6,2.2)
	for m in marks:
		var at: Vector2 = m.at
		var fade := float(m.get("fade",1.0))
		var ask: Array = m.get("ask",[])
		var y := at.y
		if float(m.get("joy",-1.0)) >= 0.0: _heart(at,float(m.joy),k)
		if bool(m.get("photo",false)):
			_photo(Vector2(at.x,y-22.0*k),k,fade)
			y -= 50.0*k
		if not ask.is_empty():
			_row(Vector2(at.x,y),ask,int(m.get("done",0)),k,fade,bool(m.get("pinned",false)))

func _row(at: Vector2, ask: Array, done: int, k: float, fade: float, pinned: bool) -> void:
	var r := 19.0*k
	var gap := r*2.35
	var n := ask.size()
	var c0 := at+Vector2(-gap*(n-1)*0.5,-r-12.0*k)
	var back := Rect2(c0-Vector2(r+7.0*k,r+7.0*k),Vector2(gap*(n-1)+2.0*(r+7.0*k),2.0*(r+7.0*k)))
	draw_rect(back.grow(1.0*k),Color(0,0,0,0.22*fade))
	draw_rect(back,Color(INK,0.80*fade))
	if not pinned:
		draw_colored_polygon(PackedVector2Array([at+Vector2(-6*k,-12*k+1),at+Vector2(0,-2*k),at+Vector2(6*k,-12*k+1)]),Color(INK,0.80*fade))
	for i in n:
		var c := c0+Vector2(gap*i,0)
		var filled := i < done
		var next := i == done
		draw_circle(c,r,Color(INK,fade),true,-1,true)
		if filled:
			draw_circle(c,r*0.96,Color(GOLD,0.30*fade),true,-1,true)
		draw_arc(c,r*0.92,0,TAU,48,Color(GOLD if filled or next else Color("8d8577"),fade),(2.2 if filled else 1.4)*k,true)
		var tex := Glyphs.texture(str(ask[i]),"icon",96)
		var tint := Color(1,1,1,fade) if filled or next else Color(1,1,1,0.42*fade)
		draw_texture_rect(tex,Rect2(c-Vector2.ONE*r*0.8,Vector2.ONE*r*1.6),false,tint)

func _photo(c: Vector2, k: float, fade: float) -> void:
	var w := 30.0*k
	var h := 21.0*k
	var bob := 2.0*k*sin(Time.get_ticks_msec()*0.004)
	c.y += bob
	var card := Rect2(c-Vector2(w,h)*0.5-Vector2(5,5)*k,Vector2(w,h)+Vector2(10,10)*k)
	draw_rect(card.grow(1.0*k),Color(0,0,0,0.25*fade))
	draw_rect(card,Color(CREAM,fade))
	draw_rect(Rect2(c-Vector2(w,h)*0.5,Vector2(w,h)),Color(INK,fade))
	draw_rect(Rect2(c+Vector2(-w*0.36,-h*0.5-4.0*k),Vector2(w*0.3,4.0*k)),Color(INK,fade))
	draw_circle(c,h*0.36,Color(GOLD,fade),true,-1,true)
	draw_circle(c,h*0.22,Color(INK,fade),true,-1,true)
	draw_circle(c+Vector2(w*0.36,-h*0.28),1.6*k,Color(CREAM,fade),true,-1,true)

# The bridge study's heart (studies/spectator_overlay.gd `_draw`).
func _heart(at: Vector2, t: float, k: float) -> void:
	var joy := smoothstep(4.93,5.13,t)*(1.0-smoothstep(6.05,6.43,t))
	if joy <= 0.12: return
	var age := t-4.93
	var c := at-Vector2(0,k*(48+age*34))
	var r := k*joy*(19+5*exp(-pow((age-0.2)*10,2)))
	for j in 6:
		draw_circle(c,r*(1.1+j*0.24),Color(1,0.59,0.06,0.06*joy))
	var heart := PackedVector2Array()
	for i in 24:
		var a := TAU*i/24.0
		heart.append(c+r*Vector2(pow(sin(a),3.0),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))/16.0))
	draw_colored_polygon(heart,GOLD)
	for i in 7:
		var p := c+Vector2.from_angle(i*TAU/7.0)*k*(22+36*age)
		var d := 5*k*joy*maxf(0,sin(age*5.0-i*0.35))
		if d>0.6:
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*d*1.5,p+Vector2.RIGHT*d*0.7,p+Vector2.DOWN*d*1.5,p+Vector2.LEFT*d*0.7]),Color("fff5c0"))
