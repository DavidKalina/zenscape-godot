extends RefCounted
## The numbered margin of the islands and range chart. The point is the first
## move, not the spectator's feet. A line shows which way to approach it.
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const WIDTH := 344.0
const ROW := 64.0
const PER_PAGE := 6
const WATER := Color("226256")
const Valley = preload("res://scripts/endless/world/stunt_park/valley_flights.gd")
const ITEMS := [
	{"who":"Onlooker", "count":1, "where":"Broken Crown", "at":Vector2(1672,1246),
		"ask":"Roll over the fort or fly through its gate."},
	{"who":"Watcher", "count":4, "where":"The Fold", "at":Vector2(2510,2630),
		"from":Vector2(2533,2740), "to":Vector2(2465,2420),
		"ask":"Fly north through three gates, then roll."},
	{"who":"Camper", "count":1, "where":"Last Meadow", "at":Vector2(2054,6107),
		"ask":"Barrel roll by the campfire."},
	{"who":"Balloonist", "count":3, "where":"The Ravine", "at":Vector2(3730,3095),
		"from":Vector2(3960,3095), "to":Vector2(2950,3095),
		"ask":"Bounce off the balloon, then fly west\nthrough the koi and the arch."},
	{"who":"Bridge keeper", "count":2, "where":"The Split", "at":Vector2(2070,4234),
		"from":Vector2(2070,4410), "to":Vector2(2070,4110),
		"ask":"Fly north under the bridge,\nthen through the arch."},
	{"who":"Beachcomber", "count":2, "where":"The Strand", "at":Vector2(3634,4300),
		"from":Vector2(3634,4560), "to":Vector2(3634,4150),
		"ask":"Fly under the pier pennants, then roll."},
] + preload("res://scripts/endless/world/stunt_park/island_flights.gd").ITEMS \
	+ preload("res://scripts/endless/world/stunt_park/outer_flights.gd").ITEMS \
	+ preload("res://scripts/endless/world/stunt_park/channel_flights.gd").ITEMS \
	+ Valley.ARRIVAL \
	+ preload("res://scripts/endless/world/stunt_park/gorge_flights.gd").ITEMS \
	+ Valley.SOUTH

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

static func nearest(plane: Vector2, prints: Dictionary) -> int:
	var best := INF
	var focus := 0
	for i in ITEMS.size():
		if prints.has(i) and prints.size() < ITEMS.size(): continue
		var d := plane.distance_squared_to(ITEMS[i].at)
		if d < best:
			focus = i
			best = d
	return focus

## World metres in flight order, leaving out rolls at the same point.
static func course(i: int) -> PackedVector2Array:
	var item: Dictionary = ITEMS[i]
	var points := PackedVector2Array()
	if item.has("from"): points.append(item.from)
	points.append(item.at)
	for move: Dictionary in item.get("moves",[]):
		var at := Vector2(move.at.x,move.at.z)
		if points[-1] != at: points.append(at)
	if item.has("to") and points[-1] != item.to: points.append(item.to)
	return points

static func page_start(focus: int) -> int:
	return (maxi(0,focus)/PER_PAGE)*PER_PAGE

## Rows keep their numbers across pages. The focused flight has the lower
## margin to itself so a detailed request never pushes the last row off paper.
static func guide(v: Control, origin: Vector2, plane: Vector2, k: float, a: float, focus: int, prints: Dictionary) -> void:
	var first := page_start(focus)
	var page := "Page %d / %d" % [1+first/PER_PAGE,ceili(float(ITEMS.size())/PER_PAGE)]
	var right := WIDTH-18
	var rows := mini(PER_PAGE,ITEMS.size()-first)
	Kit.text(v,Kit.SERIF,"Spectator requests",origin+Vector2(0,18)*k,26,k,0,Kit.INK,0,a)
	Kit.text(v,Kit.NUM,page,origin+Vector2(right,20)*k,15,k,0.03,Kit.DIM,1,a)
	for i in range(first,first+rows):
		var item: Dictionary = ITEMS[i]
		var row := origin+Vector2(0,44+(i-first)*ROW)*k
		var hot := i == focus
		if hot:
			v.draw_rect(Rect2(row,Vector2(right,ROW)*k),Color(Kit.HEAD,0.09*a))
			v.draw_line(row,row+Vector2(0,ROW)*k,Color(Kit.TICK,a),3*k)
		v.draw_line(row,row+Vector2(right,0)*k,Color(Kit.INK,0.25*a))
		number(v,row+Vector2(21,ROW*0.5)*k,i,k,hot,a,prints.has(i))
		var room := (right-58)*k
		var distance := Kit.text(v,Kit.NUM,_bearing(item.at-plane),row+Vector2(right-6,21)*k,14,k,0,Kit.DIM,1,a)
		_line(v,Kit.SERIF,item.who,row+Vector2(43,20)*k,21,k,0,Kit.INK,a,room-distance)
		if prints.has(i):
			room -= Kit.text(v,Kit.NUM,"PHOTO",row+Vector2(right-6,43)*k,12,k,0.08,WATER,1,a)
		_line(v,Kit.MED,str(item.where).to_upper(),row+Vector2(43,43)*k,12,k,0.1,Kit.HEAD,a,room)
	var foot := origin+Vector2(0,44+rows*ROW)*k
	v.draw_line(foot,foot+Vector2(right,0)*k,Color(Kit.INK,0.32*a))
	if focus < 0:
		Kit.text(v,Kit.MED,"Select a request to see the approach.",foot+Vector2(0,38)*k,17,k,0,Kit.LAND,0,a)
	else:
		var item: Dictionary = ITEMS[focus]
		var course_text := "Any heading"
		if item.has("from"):
			var d: Vector2 = item.at-item.from
			course_text = "Fly %s  ·  %03d°" % [_compass(d),posmod(roundi(rad_to_deg(atan2(d.x,-d.y))),360)]
		Kit.text(v,Kit.MED,"APPROACH",foot+Vector2(0,26)*k,13,k,0.13,Kit.HEAD,0,a)
		Kit.text(v,Kit.NUM,course_text,foot+Vector2(right,26)*k,16,k,0,Kit.INK,1,a)
		var y := 58
		for line: String in item.ask.split("\n"):
			_line(v,Kit.MED,line,foot+Vector2(0,y)*k,17,k,0,Kit.INK,a,right*k)
			y += 21
		var delivery := "Collect your photo in flight."
		if focus < 3: delivery = "Land and stop nearby for your photo."
		elif item.has("moves") and item.moves[-1].kind == "land":
			delivery = "Photo at a full stop within 90 m."
		Kit.text(v,Kit.MED,delivery,foot+Vector2(0,119)*k,15,k,0,Kit.DIM,0,a)
	var base := origin+Vector2(0,595)*k
	v.draw_line(base,base+Vector2(right,0)*k,Color(Kit.INK,0.32*a))
	Kit.text(v,Kit.MED,"SOUVENIR PHOTOS",base+Vector2(0,24)*k,13,k,0.14,WATER,0,a)
	Kit.text(v,Kit.NUM,"%d / %d" % [prints.size(),ITEMS.size()],base+Vector2(right,24)*k,18,k,0,WATER,1,a)

static func _line(v: Control, face: int, words: String, at: Vector2, px: float, k: float, track: float, ink: Color, a: float, room: float) -> void:
	while px > 10 and Kit.text_w(face,words,px,k,track) > room: px -= 1
	Kit.text(v,face,words,at,px,k,track,ink,0,a)
