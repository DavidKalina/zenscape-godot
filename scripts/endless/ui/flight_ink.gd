extends RefCounted
## Hand lettering and tiny illustrations for the in-flight readouts.
## All measurements in screen px. Both sheets have padding for filtering.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const FIGURES := preload("res://assets/ui/stunt_figures.svg")
const SYMBOLS := preload("res://assets/ui/stunt_marks.svg")
const PARK := preload("res://assets/ui/park_glyphs.svg")
const PAPER := Color("fff3d5")
const INK := Color("202936")
const RED := Color("e65332")
const HONEY := Color("ffb435")

const MARKS := [
	"tree","rock","ground","water","gap","pull",
	"skip","dive","knife","inverted","carve","canopy",
	"canyon","climb","surf","crest","slalom","orbit",
	"smash","loop","immelmann","bank","crash","scrape",
	"coin","relic","surge","star","feather","crown",
]
const PARK_MARKS := {"balloon":0,"arch":2,"roll":5}

## Reuse the spectators' drawings for the same stunts.
static func mark(ci: CanvasItem, id: String, c: Vector2, d: float, mod := Color.WHITE) -> bool:
	var park := PARK_MARKS.has(id)
	var n := int(PARK_MARKS[id]) if park else MARKS.find(id)
	if n < 0: return false
	var tile := Vector2(n if park else n%6,0 if park else floori(n/6.0))
	ci.draw_texture_rect_region(PARK if park else SYMBOLS,Rect2(c-Vector2.ONE*d*0.5,Vector2.ONE*d),Rect2(tile*192.0,Vector2.ONE*192.0),mod)
	return true

const CHARS := "0123456789+−×.,/"
const ADVANCE := [41,31,41,40,42,41,40,39,40,40,40,39,44,17,19,32]
const CELL := Vector2(48,64)
const CAP := 44.0

static func width(s: String, h: float) -> float:
	var w := 0.0
	for ch in s: w += float(ADVANCE[CHARS.find(ch)])
	return w*h/CAP

## Paint the digits along a baseline. A little wave moves across a fresh
## score, landing the digits one by one. `age` is seconds since the beat.
static func number(ci: CanvasItem, s: String, at: Vector2, h: float, col: Color, age := INF) -> void:
	if col.a <= 0.003: return
	var u := h/CAP
	var x := at.x
	for i in s.length():
		var n := CHARS.find(s[i])
		if n < 0: continue
		var tile := Vector2(n%8, floori(n/8.0))
		var w := float(ADVANCE[n])*u
		var hop := 0.0
		if age < 0.6: hop = sin(PI*clampf((age-i*0.034)/0.22,0.0,1.0))
		var centre := Vector2(x+w*0.5,at.y-h*(0.15*hop+0.025*(i%2)))
		var sz := CELL*u*Vector2(1.0,1.0+0.1*hop)
		var src := Rect2(tile*CELL*4.0,CELL*4.0)
		var target := Rect2(centre-sz*0.5,sz)
		ci.draw_texture_rect_region(FIGURES,Rect2(target.position+Vector2(0,h*0.07),sz),src,Color(INK,0.9*col.a))
		ci.draw_texture_rect_region(FIGURES,target,src,col)
		x += w

## Short captions directly on the sky, with an ink edge.
static func caption(ci: CanvasItem, s: String, at: Vector2, px: float, k: float, col: Color, tracking := 0.04) -> float:
	var ipx := maxi(roundi(px*k),5)
	var f := Kit.face(Kit.NUM,ipx,tracking)
	var origin := (at+Vector2(0,(f.get_ascent(ipx)-f.get_descent(ipx))*0.5)).round()
	ci.draw_string_outline(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,maxi(2,roundi(2.5*k)),Color(INK,col.a))
	ci.draw_string(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,col)
	return f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx).x
