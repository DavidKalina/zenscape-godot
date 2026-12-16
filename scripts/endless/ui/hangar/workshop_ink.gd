extends RefCounted
## The same miniature on a saved look in the hangar and a sample in the shop.
## Colours follow PlaneLook.ZONES and the shop's part thumbnails.
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const FlightHud = preload("res://scripts/endless/ui/flight_hud.gd")

static func plane(ci: CanvasItem, at: Vector2, span: float, colours: Array, a: float) -> void:
	var body := Color(colours[0],a)
	var trim := Color(colours[1],a)
	var wing := Color(colours[2],a)
	var dark := Color(colours[3],a)
	var ink := Color(Kit.Notes.INK,a)
	var u := span/64.0
	var pen := maxf(0.85,1.7*u)
	var t := Transform2D(0.075,Vector2(u,u),0.0,at)
	# Propeller, undercarriage and open cockpit.
	ci.draw_line(t*Vector2(-30,-11),t*Vector2(-26,10),ink,pen*1.4,true)
	ci.draw_line(t*Vector2(-28,-1),t*Vector2(-23,-1),ink,pen*2.0,true)
	ci.draw_circle(t*Vector2(-28,-1),2.6*u,ink,true,-1,true)
	ci.draw_circle(t*Vector2(-28,-1),1.3*u,wing,true,-1,true)
	ci.draw_polyline(t*PackedVector2Array([Vector2(-20,4),Vector2(-14,15),Vector2(-3,6)]),ink,pen,true)
	ci.draw_circle(t*Vector2(-14,15),4.7*u,ink,true,-1.0,true)
	ci.draw_circle(t*Vector2(-14,15),1.9*u,trim,true,-1.0,true)
	ci.draw_circle(t*Vector2(3,-5),4.5*u,ink,true,-1.0,true)
	# High tail and a stripe tapering aft.
	var hull := t*PackedVector2Array([Vector2(-25,-6),Vector2(-22,-9),Vector2(-5,-8),Vector2(1,-4),
		Vector2(19,-3),Vector2(23,-10),Vector2(26,-12),Vector2(29,-11),Vector2(30,-9),Vector2(29,2),
		Vector2(12,5),Vector2(-12,9),Vector2(-22,7),Vector2(-25,4)])
	ci.draw_colored_polygon(hull,body)
	ci.draw_colored_polygon(t*PackedVector2Array([Vector2(-24,-3),Vector2(29,0),Vector2(-24,2)]),trim)
	Kit.Notes.outline(ci,hull,ink,pen)
	ci.draw_line(t*Vector2(19,0),t*Vector2(31,-1),ink,pen*1.8,true)
	ci.draw_line(t*Vector2(19,0),t*Vector2(31,-1),wing,pen*0.85,true)
	# The outer struts sit in front of the fuselage.
	ci.draw_polyline(t*PackedVector2Array([Vector2(-17,-15),Vector2(-13,5),Vector2(-4,-15)]),dark,pen,true)
	for height in [-15.0,5.0]:
		var p := t.translated_local(Vector2(0,height))
		var airfoil := p*PackedVector2Array([Vector2(-21,0),Vector2(-20,-2),Vector2(-15,-3),Vector2(-7,-3),Vector2(5,-1),Vector2(2,2),Vector2(-19,2)])
		ci.draw_colored_polygon(airfoil,wing)
		Kit.Notes.outline(ci,airfoil,ink,pen)

## A right-aligned sum preceded by the same coin as in flight.
static func price(ci: CanvasItem, at: Vector2, words: String, px: float, k: float, col: Color, a := 1.0) -> float:
	var w := Kit.text(ci,Kit.MED,words,at,px,k,0.02,col,1.0,a)
	var d := px*k
	FlightHud.draw_coin(ci,at-Vector2(w+0.5*d+4*k,0),d,a)
	return w+d+4*k
