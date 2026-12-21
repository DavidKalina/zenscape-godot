extends RefCounted
## The spectators' flags and letters on the map (map_page.gd), and the Western
## Isles' own list of them, ITEMS. A flag marks the first move. The spectator
## may be watching from elsewhere. What draws one takes the item, so another
## land can hand in its own (world/nahanni/valley_mail.gd).
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Book = preload("res://scripts/endless/ui/book_kit.gd")
const Ink = preload("res://scripts/endless/ui/flight_ink.gd")
const VERMILION := Color("b83b22")
const BLUE := Color("203947")
const STOCK := Color("fff4d7")
const WATER := Color("226256")
enum { ONLOOKER, CAMPER, BRIDGE }
const ITEMS := [
	{"who":"Onlooker", "count":1, "where":"Broken Crown", "at":Vector2(1672,1246),
		"stamp":"crown", "ask":"I’m up on the fort. Roll over me\nor zip straight through the gate!"},
	{"who":"Camper", "count":1, "where":"Last Meadow", "at":Vector2(2054,6107),
		"stamp":"roll", "ask":"I’ll keep the fire going. Can you\ndo a barrel roll over my camp?"},
	{"who":"Bridge keeper", "count":2, "where":"The Split", "at":Vector2(2070,4184),
		"from":Vector2(2070,4410), "to":Vector2(2070,4110),
		"stamp":"arch", "ask":"I’ll wave from the bridge. Fly north\nunder it and through the arch."},
] + preload("res://scripts/endless/world/stunt_park/outer_flights.gd").ITEMS

static func total(i: int) -> int:
	var item: Dictionary = ITEMS[i]
	return item.moves.size() if item.has("moves") else int(item.count)

static func number(v: Control, at: Vector2, i: int, k: float, hot: bool, a := 1.0, saved := false) -> void:
	var color := WATER if saved else Kit.HEAD
	v.draw_circle(at,13*k,Color(Kit.PAPER,a),true,-1,true)
	v.draw_circle(at,11.5*k,Color(Kit.INK if hot else color,a),true,-1,true)
	Kit.text(v,Kit.NUM,str(i+1),at,13 if i >= 9 else 15,k,0,Kit.GOLD if hot else Kit.CREAM,0.5,a)

static func _compass(delta: Vector2) -> String:
	var compass := ["N","NE","E","SE","S","SW","W","NW"]
	return compass[posmod(roundi(atan2(delta.x,-delta.y)*4.0/PI),8)]

static func _bearing(delta: Vector2) -> String:
	var d := delta.length()
	if d < 20: return "Here"
	return ("%d m" % roundi(d) if d < 1000 else "%.1f km" % (d/1000.0))+"  "+_compass(delta)

static func collected() -> Dictionary:
	var seen := {}
	for photo in Scrapbook.open().photos(): seen[photo.who] = true
	var hits := {}
	for i in ITEMS.size():
		if seen.has(("the "+str(ITEMS[i].who)).capitalize()): hits[i] = true
	return hits

## The nearest of `items` not in `prints` (its saved ones, index -> true), or
## the nearest of all once every one is saved.
static func nearest(items: Array, plane: Vector2, prints: Dictionary) -> int:
	var best := INF
	var focus := 0
	for i in items.size():
		if prints.has(i) and prints.size() < items.size(): continue
		var d := plane.distance_squared_to(items[i].at)
		if d < best:
			focus = i
			best = d
	return focus

## World metres in flight order, leaving out rolls at the same point.
static func course(item: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	if item.has("from"): points.append(item.from)
	points.append(item.at)
	for move: Dictionary in item.get("moves",[]):
		var at := Vector2(move.at.x,move.at.z)
		if points[-1] != at: points.append(at)
	if item.has("to") and points[-1] != item.to: points.append(item.to)
	return points

## The pennant flies out from the pole. Keep the number upright on both tacks.
static func pennant(v: Control, pin: Vector2, head: Vector2, i: int, k: float, selected: bool, hover: bool, saved: bool) -> void:
	var side := signf(head.x-pin.x)
	var mast := head-Vector2(side*17,0)*k
	var tip := mast-Vector2(0,13)*k
	var cloth := Transform2D(Vector2(k*side,0),Vector2(0,k),mast)*PackedVector2Array([
		Vector2(0,-11),Vector2(12,-13),Vector2(27,-11),Vector2(39,-12),Vector2(32,0),
		Vector2(39,11),Vector2(28,12),Vector2(12,10),Vector2(0,12)])
	var edge := cloth.duplicate()
	edge.append(edge[0])
	var color := Kit.GOLD if selected or hover else (WATER if saved else VERMILION)
	v.draw_line(pin,mast,STOCK,4.5*k,true)
	v.draw_line(pin,mast,BLUE,2*k,true)
	v.draw_line(mast,tip,BLUE,2*k,true)
	v.draw_circle(pin,3.7*k,BLUE,true,-1,true)
	v.draw_circle(pin,2.1*k,Kit.GOLD if selected else STOCK,true,-1,true)
	v.draw_colored_polygon(Kit.Notes.shifted(cloth,Vector2(1,3)*k),Color(BLUE,0.33))
	v.draw_polyline(edge,STOCK,4.4*k,true)
	v.draw_colored_polygon(cloth,color)
	v.draw_polyline(edge,BLUE,1.45*k,true)
	v.draw_line(cloth[0].lerp(cloth[1],0.32),cloth[-1].lerp(cloth[-2],0.32),Color(STOCK,0.65),1.3*k,true)
	v.draw_circle(tip,3.5*k,BLUE,true,-1,true)
	v.draw_circle(tip,2.1*k,Kit.GOLD,true,-1,true)
	Kit.text(v,Kit.NUM,str(i+1),head,17,k,0,BLUE if selected or hover else STOCK,0.5)
	if saved: seal(v,head+Vector2(16*side,9)*k,k,side*0.17)
	if selected:
		for ray in [Vector2(-0.45,-1),Vector2(0,-1),Vector2(0.45,-1)]:
			v.draw_line(head+ray*17*k,head+ray*(26 if ray.x == 0 else 23)*k,STOCK,3.5*k,true)
			v.draw_line(head+ray*17*k,head+ray*(26 if ray.x == 0 else 23)*k,VERMILION,1.8*k,true)

## The little print with a star that a saved flag carries.
static func seal(v: Control, at: Vector2, k: float, tilt := 0.0, a := 1.0) -> void:
	v.draw_set_transform(at,tilt)
	v.draw_rect(Rect2(Vector2(-8,-7)*k,Vector2(16,15)*k),Color(BLUE,a))
	v.draw_rect(Rect2(Vector2(-7,-6)*k,Vector2(14,13)*k),Color(STOCK,a))
	v.draw_rect(Rect2(Vector2(-5,-4)*k,Vector2(10,8)*k),Color(WATER,a))
	Kit.Notes.star(v,Vector2.ZERO,3.6*k,Color(Kit.GOLD,a))
	v.draw_set_transform(Vector2.ZERO)

## Pencil from the flag to the letter. Leave a gap at each end for the drawings.
static func thread(v: Control, start: Vector2, end: Vector2, k: float) -> void:
	var mid := start.lerp(end,0.5)+Vector2(0,36)*k
	var curve := PackedVector2Array()
	for n in 21:
		var t := n/20.0
		curve.append(start.lerp(mid,t).lerp(mid.lerp(end,t),t))
	for j in range(0,20,2):
		v.draw_line(curve[j],curve[j+1],Color(STOCK,0.9),3.5*k,true)
		v.draw_line(curve[j],curve[j+1],BLUE,1.6*k,true)

## A postcard made from the logbook's paper and the pilots' stunt drawings.
const NOTE := Vector2(338,226)

## Who signs `item`'s letter: its `who`, or the first of a list of them.
static func signer(item: Dictionary) -> String:
	if item.who is Array: return str(item.who[0]).substr(0,1).to_upper()+str(item.who[0]).substr(1)
	return "The "+str(item.who)

## How the Isles' flight `i` pays out: the letter's last line.
static func delivery(i: int, saved: bool) -> String:
	if saved: return "Photo in your scrapbook"
	if i in [ONLOOKER,CAMPER]: return "Land and stop nearby for your photo"
	if ITEMS[i].has("moves") and ITEMS[i].moves[-1].kind == "land": return "Stop within 90 m for your photo"
	return "Photo in flight"

## `item`'s letter in `r`, flag number `i`. `last` is its last line, `photo`
## whether that is about a photo; `anyway` is said in place of a heading when
## the item has no way through.
static func note(v: Control, r: Rect2, plane: Vector2, k: float, i: int, item: Dictionary, saved: bool, last: String, anyway := "Any heading", photo := true) -> void:
	var tilt := -0.043 if r.get_center().x < v.size.x*0.5 else 0.043
	v.draw_set_transform(r.get_center()-r.size.rotated(tilt)*0.5,tilt)
	var paper := Kit.rough(PackedVector2Array([Vector2.ZERO,Vector2(r.size.x,0),r.size,Vector2(0,r.size.y)]),k,0.85,9,42+i)
	v.draw_colored_polygon(Kit.Notes.shifted(paper,Vector2(2,7)*k),Color(BLUE,0.24))
	v.draw_colored_polygon(Kit.Notes.shifted(paper,Vector2(0,2)*k),Color(BLUE,0.38))
	v.draw_colored_polygon(paper,STOCK)
	Kit.Notes.outline(v,paper,Color("865938",0.65),k)
	for n in 12:
		var y := (12+18*n)*k
		v.draw_line(Vector2(4*k,y+5*k),Vector2(12*k,y-5*k),Color(VERMILION if n%2 else WATER,0.76),5*k,true)
	Book.tape(v,Vector2(118,-1)*k,k*0.90,-0.09,1.0)
	# A perforated stamp and three strokes of the postmark.
	var stamp := Vector2(291,40)*k
	var box := Rect2(stamp-Vector2(25,26)*k,Vector2(50,52)*k)
	v.draw_rect(box,BLUE,false,2*k)
	v.draw_rect(box.grow(-3*k),Color("f0d6a2"))
	for n in 10:
		for sign_n in [-1,1]:
			v.draw_circle(stamp+Vector2(n*5-22.5,26*sign_n)*k,1.6*k,STOCK,true,-1,true)
			v.draw_circle(stamp+Vector2(25*sign_n,n*5-22.5)*k,1.6*k,STOCK,true,-1,true)
	Ink.mark(v,item.stamp,stamp,40*k)
	for n in 3:
		var wave := PackedVector2Array()
		for j in 28: wave.append(stamp+Vector2(-59+j*2,10+n*4+sin(j*0.31)*2.0)*k)
		v.draw_polyline(wave,Color(BLUE,0.57),1.3*k,true)
	Kit.text(v,Kit.SERIF,item.where,Vector2(27,33)*k,28,k,0,Kit.HEAD)
	var bearing := _bearing(item.at-plane)
	if item.has("from"):
		var d: Vector2 = item.at-item.from
		bearing += "   ·   Fly %s  %03d°" % [_compass(d),posmod(roundi(rad_to_deg(atan2(d.x,-d.y))),360)]
	elif anyway != "": bearing += "   ·   "+anyway
	Kit.text(v,Kit.NUM,bearing,Vector2(28,57)*k,15,k,0,WATER)
	var lines: PackedStringArray = item.ask.split("\n")
	var px := 19
	for line: String in lines:
		while px > 12 and Kit.text_w(Kit.SERIF,line,px,k) > 294*k: px -= 1
	for n in lines.size():
		var y := 99+(n-0.5*(lines.size()-2))*23
		Kit.text(v,Kit.SERIF,lines[n],Vector2(28,y)*k,px,k,0,BLUE)
	var sign_off := "— "+signer(item)
	var w := Kit.text(v,Kit.NUM,sign_off,Vector2(308,160)*k,18,k,0,Kit.HEAD,1)
	v.draw_line(Vector2(309*k-w*0.73,174*k),Vector2(312,171)*k,Color(VERMILION,0.67),1.4*k,true)
	v.draw_line(Vector2(24,184)*k,Vector2(316,184)*k,Color(BLUE,0.22),k,true)
	if photo: Kit.Notes.icon(v,"Photo",Vector2(42,204)*k,29*k)
	Kit.text(v,Kit.MED,last,Vector2(64 if photo else 28,204)*k,16,k,0,WATER)
	if saved: Kit.Notes.star(v,Vector2(299,203)*k,10*k,Kit.TICK)
	v.draw_set_transform(Vector2.ZERO)
