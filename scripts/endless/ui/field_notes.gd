extends RefCounted
## Ink and paper for the flight menus. Positions and rects are in screen
## pixels. The art has one stable silhouette throughout each transition.
const ART = preload("res://assets/ui/pilot_tools.svg")
const INK := Color("202936")
const IVORY := Color("fff3d5")
const TEAL := Color("226573")
const SUN := Color("ffb435")
const RED := Color("ce4823")
const MOTIFS := {
	"Graphics":0, "Sound":1, "Audio":1, "Controls":2, "Credits":3,
	"Type":4, "Map":5, "Lines":6, "Ghost line":6, "Logbook":7,
	"Scrapbook":8, "Photo":8, "Hangar":9, "Records":10, "Landed":11,
	"Settings":9, "Pilot":11, "Licence texts":12, "Shop":13,
}

static func icon(ci: CanvasItem, label: String, at: Vector2, diameter: float, a := 1.0) -> void:
	var i := int(MOTIFS.get(label,12))
	var u := float(ART.get_height())
	ci.draw_texture_rect_region(ART,Rect2(at-Vector2.ONE*diameter*0.5,Vector2.ONE*diameter),Rect2(i*u,0,u,u),Color(1,1,1,a))

static func _curve(path: PackedVector2Array, via: Vector2, to: Vector2) -> void:
	var start := path[-1]
	for i in range(1,7):
		var t := i/6.0
		path.append(start.lerp(via,t).lerp(via.lerp(to,t),t))

static func shifted(pts: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	return Transform2D(0.0,delta)*pts

static func outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var ink := pts.duplicate()
	ink.append(pts[0])
	ci.draw_polyline(ink,col,maxf(w,1.0),true)

# Broad, bowed edges with a page lifted at the bottom right. Keep roughly
# 16 px inside the rim clear so the smallest of the sheets can use it.
static func sheet(ci: CanvasItem, r: Rect2, k: float, a: float) -> PackedVector2Array:
	var tl := r.position
	var tr := Vector2(r.end.x,tl.y)
	var br := r.end
	var bl := Vector2(tl.x,br.y)
	var pts := PackedVector2Array([tl+Vector2(24,-3)*k])
	_curve(pts,Vector2(r.get_center().x,tl.y-10*k),tr+Vector2(-21,0)*k)
	_curve(pts,tr+Vector2(4,0)*k,tr+Vector2(3,20)*k)
	_curve(pts,Vector2(tr.x-3*k,r.get_center().y),br+Vector2(-4,-29)*k)
	_curve(pts,br+Vector2(-8,-5)*k,br+Vector2(-36,2)*k)
	_curve(pts,Vector2(r.get_center().x,bl.y+7*k),bl+Vector2(18,2)*k)
	_curve(pts,bl+Vector2(-1,2)*k,bl+Vector2(-2,-21)*k)
	_curve(pts,Vector2(tl.x-7*k,r.get_center().y),tl+Vector2(-2,14)*k)
	_curve(pts,tl+Vector2(0,-3)*k,tl+Vector2(20,-3)*k)
	var back := shifted(pts,Vector2(-5,6)*k)
	ci.draw_colored_polygon(shifted(back,Vector2(2,6)*k),Color(INK,0.26*a))
	ci.draw_colored_polygon(back,Color(TEAL,a))
	outline(ci,back,Color(INK,a),2.4*k)
	ci.draw_colored_polygon(pts,Color(IVORY,a))
	outline(ci,pts,Color(INK,a),2.7*k)
	var turn := PackedVector2Array([br+Vector2(-36,2)*k,br+Vector2(-29,-18)*k,br+Vector2(-4,-29)*k])
	ci.draw_colored_polygon(turn,Color("e4ba70",a))
	ci.draw_polyline(turn,Color(INK,0.9*a),maxf(1.0,1.8*k),true)
	return pts

# Bristle tips and a continuous full-strength middle keep counters and
# fine strokes in the lettering legible on any background.
static func brush(ci: CanvasItem, r: Rect2, k: float, c: Color) -> void:
	if c.a < 0.003 or r.size.x < 2.0 or r.size.y < 1.0: return
	var x := r.position.x
	var y := r.position.y
	var h := r.size.y
	var end := r.end.x
	var mid := r.get_center().x
	var t := minf(r.size.x*0.21,minf(14*k,h*0.5))
	var pts := PackedVector2Array([
		Vector2(x+t,y+1.0*k),Vector2(mid,y-1.0*k),Vector2(end-t*2,y),
		Vector2(end-t*0.4,y+h*0.04),Vector2(end-t,y+h*0.13),Vector2(end,y+h*0.09),
		Vector2(end-t*0.35,y+h*0.39),Vector2(end-t*0.12,y+h*0.37),
		Vector2(end-t*0.75,y+h*0.89),Vector2(end-t*1.75,y+h*0.9),Vector2(end-t*1.2,y+h),
		Vector2(mid,y+h+0.7*k),Vector2(x+t*0.5,y+h),Vector2(x+t,y+h*0.91),
		Vector2(x,y+h*0.93),Vector2(x+t*0.47,y+h*0.48),Vector2(x+t*0.21,y+h*0.5)])
	ci.draw_colored_polygon(pts,c)
	outline(ci,pts,Color(c,0.65*c.a),0.8*k)

static func star(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(at+Vector2.from_angle(i*TAU/8)*Vector2(0.82,1.1)*r*(1.0 if i%2==0 else 0.38))
	ci.draw_colored_polygon(pts,color)

static func key(ci: CanvasItem, r: Rect2, k: float, color: Color, a: float) -> void:
	var tl := r.position
	var br := r.end
	var tr := Vector2(br.x,tl.y)
	var bl := Vector2(tl.x,br.y)
	var corner := minf(6.0*k,r.size.x*0.32)
	var pts := PackedVector2Array([tl+Vector2(corner,0),tr-Vector2(corner,k)])
	_curve(pts,tr+Vector2(0,-k),tr+Vector2(0,corner))
	pts.append(br-Vector2(0,corner))
	_curve(pts,br,br-Vector2(corner,0))
	pts.append(bl+Vector2(corner,0.4*k))
	_curve(pts,bl,bl-Vector2(0,corner))
	pts.append(tl+Vector2(0,corner))
	_curve(pts,tl,tl+Vector2(corner-0.25*k,0))
	ci.draw_colored_polygon(pts,Color(color,a))
