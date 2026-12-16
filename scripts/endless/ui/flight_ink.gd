extends RefCounted
## Numerals and small illustrations for the in-flight readouts.
## All measurements in screen px. Both sheets have padding for filtering.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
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

## Some lines record the surface below a roll, or a shared icon for two
## moves. Resolve the drawing for display without changing the pilot record.
static func move_id(kind: String, recorded: String) -> String:
	match kind:
		"barrel roll": return "roll"
		"loop","immelmann": return kind
	return recorded

static func has_mark(id: String) -> bool:
	return PARK_MARKS.has(id) or id in MARKS

## Reuse the spectators' drawings for the same stunts.
static func mark(ci: CanvasItem, id: String, c: Vector2, d: float, mod := Color.WHITE) -> bool:
	var park := PARK_MARKS.has(id)
	var n := int(PARK_MARKS[id]) if park else MARKS.find(id)
	if n < 0: return false
	var tile := Vector2(n if park else n%6,0 if park else floori(n/6.0))
	ci.draw_texture_rect_region(PARK if park else SYMBOLS,Rect2(c-Vector2.ONE*d*0.5,Vector2.ONE*d),Rect2(tile*192.0,Vector2.ONE*192.0),mod)
	return true

# Measure at the same size as the rendered digits, including during the
# short score transition. Leave the animation to the adjoining stamp.
static func width(s: String, h: float) -> float:
	return Kit.text_w(Kit.MED,s,1.23*h,1.0)

static func number(ci: CanvasItem, s: String, at: Vector2, h: float, col: Color, age := INF) -> void:
	if col.a <= 0.003: return
	var rise := (1.0-smoothstep(0.0,0.2,age))*h*0.08
	_print(ci,s,at-Vector2(0,rise),1.23*h,col,0.0)

static func caption(ci: CanvasItem, s: String, at: Vector2, px: float, k: float, col: Color, tracking := 0.04) -> float:
	return _print(ci,s,at,px*k,col,tracking)

## Keep a thin ink edge against sky, water and snow.
static func _print(ci: CanvasItem, s: String, at: Vector2, px: float, col: Color, tracking: float) -> float:
	var ipx := maxi(roundi(px),4)
	var f := Kit.face(Kit.MED,ipx,tracking)
	var origin := (at+Vector2(0,(f.get_ascent(ipx)-f.get_descent(ipx))*0.5)).round()
	ci.draw_string_outline(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,maxi(2,roundi(ipx*0.1)),Color(INK,0.92*col.a))
	ci.draw_string(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx,col)
	return f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,ipx).x
