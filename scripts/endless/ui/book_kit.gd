extends RefCounted
## Shared record stamps, move tiles and journal illustrations.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Glyphs = preload("res://scripts/endless/near_glyphs.gd")
const Ink = preload("res://scripts/endless/ui/flight_ink.gd")
const ART = preload("res://assets/ui/journal.svg")
# Source rectangles in journal.svg's viewBox.
const ROSE := Rect2(0,0,128,128)
const PLANE := Rect2(128,0,128,128)
const COAST := Rect2(256,0,256,128)
const CAMERA := Rect2(512,0,192,128)
const WAVES := Rect2(704,0,192,64)
const ISLES := {"arch":Rect2(704,64,64,64),"peak":Rect2(768,64,64,64),"ruin":Rect2(832,64,64,64)}

## A filled record or move tile.
const TILE := Color("1b1d22")
## An empty slot's recess and its outline, ink at these alphas, and how much
## of its kind's outline shows.
const RECESS_A := 0.055
const EDGE_A := 0.2
const GHOST_A := 0.16
## The corner cut off a slot, lower right (the slip's slanted edge, small).
const CUT := 0.16

## The glyph for a record or a tally, or "".
const STAT_GLYPHS := {"best_line":"line","best_mult":"bank","longest_line":"carve","tightest_gap":"gap","top_speed":"surge",
	"highest":"peak","longest_flight":"plane","trees":"tree","grass_m":"ground","skims":"skip","scrapes":"scrape",
	"crashes":"crash","landings":"landing","lines":"line","metres":"plane"}

static func stat_glyph(key: String) -> String:
	return str(STAT_GLYPHS.get(key,""))

# --- Drawing -----------------------------------------------------------------------------

static func illustrated() -> bool:
	return Kit.look() == Kit.ILLUSTRATED and Glyphs.mode() == "tint"

## A glyph `d` screen px across its 24-unit box, centred on `c`. False if
## the set has none by that id.
static func glyph(ci: CanvasItem, id: String, variant: String, c: Vector2, d: float, mod := Color.WHITE) -> bool:
	if variant == "icon" and illustrated() and Ink.mark(ci,id,c,d,mod): return true
	var tex := Glyphs.texture(id,variant,maxf(roundf(d),6.0))
	if tex == null: return false
	if mod.a <= 0.003: return true
	var sz := Vector2(tex.get_size())
	ci.draw_texture_rect(tex,Rect2((c-sz*0.5).round(),sz),false,mod)
	return true

## The slot's outline in `r`: square, its lower right corner cut.
static func slot_pts(r: Rect2) -> PackedVector2Array:
	var cut := r.size.x*CUT
	return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),Vector2(r.end.x,r.end.y-cut),
		Vector2(r.end.x-cut,r.end.y),Vector2(r.position.x,r.end.y)])

## Records without a best yet use the same glyph in outline.
static func slot(ci: CanvasItem, at: Rect2, k: float, id: String, filled: bool, a := 1.0) -> void:
	if a <= 0.003: return
	if Kit.look() == Kit.ILLUSTRATED:
		_stamp(ci,at,k,id,filled,a)
		return
	var pts := slot_pts(at)
	if filled:
		ci.draw_colored_polygon(slot_pts(Rect2(at.position+Vector2(0.0,2.0*k),at.size)),Color(Kit.NIGHT,0.28*a))
		Kit.poly(ci,pts,Color(TILE,a))
		glyph(ci,id,"icon",at.get_center(),at.size.x*0.66,Color(1,1,1,a))
	else:
		Kit.poly(ci,pts,Color(Kit.INK,RECESS_A*a))
		var line := pts.duplicate()
		line.append(pts[0])
		ci.draw_polyline(line,Color(Kit.INK,EDGE_A*a),maxf(roundf(k),1.0),true)
		glyph(ci,id,"shadow",at.get_center(),at.size.x*0.58,Color(Kit.INK,GHOST_A*a))

## A small label over a numeral, the slip's stat cell: `label` upper-cased
## and quiet, `value` in the italic numerals under it. `at` is the cell's top
## left; it is 34 tall.
static func stat(ci: CanvasItem, at: Vector2, k: float, label: String, value: String, a := 1.0, col := Kit.INK) -> void:
	Kit.text(ci,Kit.MED,label.to_upper(),at+Vector2(0.0,7.0*k),9.5,k,0.2,Kit.DIM,0.0,a)
	Kit.text(ci,Kit.NUM,value,at+Vector2(0.0,24.0*k),17.0,k,0.0,col,0.0,a)

## A stamp for a record or a move.
static func _stamp(ci: CanvasItem, r: Rect2, k: float, id: String, filled: bool, a: float) -> void:
	var c := r.get_center()
	var d := r.size.x
	var rad := d*0.49
	if filled and illustrated() and _has_drawing(id):
		ci.draw_circle(c,rad,Color(Kit.Notes.IVORY,a),true,-1,true)
		ci.draw_circle(c,rad,Color(Kit.Notes.TEAL,0.55*a),false,maxf(k,1.0),true)
		if id in ISLES and id != "arch": sketch(ci,ISLES[id],c,d*0.83,a)
		elif id == "plane": sketch(ci,PLANE,c,d*0.84,a)
		elif id == "line" or id == "race": Kit.Notes.icon(ci,"Lines",c,d*0.78,a)
		elif id == "landing": Kit.Notes.icon(ci,"Landed",c,d*0.83,a)
		else: Ink.mark(ci,"star" if id == "event" else id,c,d*0.84,Color(1,1,1,a))
	elif filled:
		ci.draw_circle(c+Vector2(0,1.8)*k,rad,Color(Kit.NIGHT,0.25*a),true,-1,true)
		ci.draw_circle(c,rad,Color("273b44",a),true,-1,true)
		ci.draw_circle(c,rad-2*k,Color(Kit.GOLD,0.48*a),false,maxf(k,1.0),true)
		glyph(ci,id,"icon",c,d*0.69,Color(1,1,1,a))
	else:
		ci.draw_circle(c,rad,Color(Kit.TEAL,RECESS_A*a),true,-1,true)
		ci.draw_circle(c,rad,Color(Kit.TEAL,0.32*a),false,maxf(k,1.0),true)
		glyph(ci,id,"shadow",c,d*0.58,Color(Kit.TEAL,0.32*a))

static func _has_drawing(id: String) -> bool:
	return Ink.has_mark(id) or id in ISLES or id in ["plane","line","race","landing","event"]

static func sketch(ci: CanvasItem, source: Rect2, at: Vector2, width: float, a := 1.0) -> void:
	var dims := source.size*width/source.size.x
	var scale := ART.get_width()/896.0
	ci.draw_texture_rect_region(ART,Rect2(at-dims*0.5,dims),Rect2(source.position*scale,source.size*scale),Color(1,1,1,a))

## A short piece of torn tape. Use local points so it also works on an
## already rotated photograph without resetting the caller's transform.
static func tape(ci: CanvasItem, at: Vector2, k: float, angle: float, a: float) -> void:
	var t := Transform2D(angle,at).scaled_local(Vector2.ONE*k)
	var edge := t*PackedVector2Array([
		Vector2(-47,-10),Vector2(47,-11),Vector2(45,-6),Vector2(48,-4),Vector2(46,1),
		Vector2(48,4),Vector2(44,6),Vector2(46,10),Vector2(-47,11),Vector2(-46,6),
		Vector2(-49,4),Vector2(-46,1),Vector2(-48,-4),Vector2(-45,-5)])
	ci.draw_colored_polygon(edge,Color("e1c68a",0.79*a))
	for x in range(-40,42,8):
		ci.draw_line(t*Vector2(x-3,9),t*Vector2(x+3,-9),Color("a46d3a",0.11*a),maxf(k*2.0,1.0),true)

static var _stock := StyleBoxFlat.new()

static func print_stock(ci: CanvasItem, r: Rect2, k: float, a: float) -> void:
	var stock := _stock
	stock.set_corner_radius_all(maxi(2,roundi(k*6.0)))
	stock.bg_color = Color("fff6dc",a)
	stock.shadow_color = Color(Kit.NIGHT,0.34*a)
	stock.shadow_offset = Vector2(2,3)*k
	stock.shadow_size = maxi(1,roundi(4*k))
	ci.draw_style_box(stock,r)
