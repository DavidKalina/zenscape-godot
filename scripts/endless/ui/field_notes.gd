extends RefCounted
## Ink and paper for the flight menus. Positions and rects are in screen
## pixels. The art has one stable silhouette throughout each transition.
const ART = preload("res://assets/ui/pilot_tools.svg")
const ACTIONS = preload("res://assets/ui/menu_actions.svg")
const ROW_ICONS := ["start","hangar","settings","credits","quit","resume","logbook",
	"scrapbook","map","lines","photo","controls","title"]
const INK := Color("283535")
const IVORY := Color("faf3df")
const TEAL := Color("355f60")
const SUN := Color("efc879")
const RED := Color("a75034")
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

# A few pixels of the backing sheet show at the foot and left edge.
static func sheet(ci: CanvasItem, r: Rect2, k: float, a: float) -> PackedVector2Array:
	var tl := r.position
	var tr := Vector2(r.end.x,tl.y)
	var br := r.end
	var bl := Vector2(tl.x,br.y)
	var pts := PackedVector2Array([tl+Vector2(12,0)*k])
	_curve(pts,Vector2(r.get_center().x,tl.y-3*k),tr-Vector2(11,0)*k)
	_curve(pts,tr,tr+Vector2(0,12)*k)
	_curve(pts,Vector2(tr.x-k,r.get_center().y),br-Vector2(1,13)*k)
	_curve(pts,br,br-Vector2(14,0)*k)
	_curve(pts,Vector2(r.get_center().x,bl.y+3*k),bl+Vector2(11,0)*k)
	_curve(pts,bl,bl-Vector2(0,10)*k)
	_curve(pts,Vector2(tl.x-3*k,r.get_center().y),tl+Vector2(0,12)*k)
	_curve(pts,tl,tl+Vector2(11,0)*k)
	var back := shifted(pts,Vector2(-3,4)*k)
	ci.draw_colored_polygon(shifted(back,Vector2(1,4)*k),Color(INK,0.24*a))
	ci.draw_colored_polygon(back,Color("cec3a9",a))
	outline(ci,back,Color(INK,0.44*a),1.1*k)
	ci.draw_colored_polygon(pts,Color(IVORY,a))
	outline(ci,pts,Color("584934",0.48*a),1.1*k)
	return pts

## A torn strip across the upper edge of a loose page.
static func tape(ci: CanvasItem, c: Vector2, k: float, a: float) -> void:
	var edge := PackedVector2Array([Vector2(-42,-6),Vector2(43,-12),Vector2(41,-8),
		Vector2(44,-6),Vector2(42,-2),Vector2(44,1),Vector2(41,5),Vector2(43,7),
		Vector2(-42,13),Vector2(-40,9),Vector2(-43,6),Vector2(-41,2),Vector2(-43,0),Vector2(-40,-3)])
	var pts := Transform2D(Vector2(k,0),Vector2(0,k),c)*edge
	ci.draw_colored_polygon(pts,Color("e1c68a",0.68*a))
	outline(ci,pts,Color("9e7840",0.18*a),k)
	for i in 3:
		var y := float(i*5-3)
		ci.draw_line(c+Vector2(-39,y+1)*k,c+Vector2(40,y-4)*k,Color(IVORY,a*0.24),k,true)

## Rounded ends on small notes and captions.
static func brush(ci: CanvasItem, r: Rect2, k: float, c: Color) -> void:
	if c.a < 0.003 or r.size.x < 2.0 or r.size.y < 1.0: return
	key(ci,r,k,c,c.a)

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
	var corner := minf(6.0*k,minf(r.size.x,r.size.y)*0.42)
	var pts := PackedVector2Array([tl+Vector2(corner,0),tr-Vector2(corner,k)])
	_curve(pts,tr+Vector2(0,-k),tr+Vector2(0,corner))
	pts.append(br-Vector2(0,corner))
	_curve(pts,br,br-Vector2(corner,0))
	pts.append(bl+Vector2(corner,0.4*k))
	_curve(pts,bl,bl-Vector2(0,corner))
	pts.append(tl+Vector2(0,corner))
	_curve(pts,tl,tl+Vector2(corner-0.25*k,0))
	ci.draw_colored_polygon(pts,Color(color,a))
