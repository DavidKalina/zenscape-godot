extends RefCounted
## The numbered margin of the Western Isles chart. The point is the first
## move, not the spectator's feet. A line shows which way to approach it.
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const WIDTH := 310.0
const ROW := 86.0
const WATER := Color("226256")
const ITEMS := [
	{"who":"Onlooker", "where":"Broken Crown", "at":Vector2(1672,1246),
		"ask":"Roll over the fort or fly through its gate."},
	{"who":"Watcher", "where":"The Fold", "at":Vector2(2510,2630),
		"from":Vector2(2533,2740), "to":Vector2(2465,2420),
		"ask":"Fly north through three gates, then roll."},
	{"who":"Camper", "where":"Last Meadow", "at":Vector2(2054,6107),
		"ask":"Barrel roll by the campfire."},
	{"who":"Balloonist", "where":"The Ravine", "at":Vector2(3730,3095),
		"from":Vector2(3960,3095), "to":Vector2(2950,3095),
		"ask":"Bounce off the balloon, then fly west\nthrough the koi and the arch."},
	{"who":"Bridge keeper", "where":"The Split", "at":Vector2(2070,4234),
		"from":Vector2(2070,4410), "to":Vector2(2070,4110),
		"ask":"Fly north under the bridge,\nthen through the arch."},
	{"who":"Beachcomber", "where":"The Strand", "at":Vector2(3634,4300),
		"from":Vector2(3634,4560), "to":Vector2(3634,4150),
		"ask":"Fly under the pier pennants, then roll."},
] + preload("res://scripts/endless/world/stunt_park/island_flights.gd").ITEMS \
	+ preload("res://scripts/endless/world/stunt_park/channel_flights.gd").ITEMS \
	+ preload("res://scripts/endless/world/stunt_park/valley_flights.gd").ITEMS

static func number(v: Control, at: Vector2, i: int, k: float, hot: bool, a := 1.0) -> void:
	v.draw_circle(at,13*k,Color(Kit.PAPER,a),true,-1,true)
	v.draw_circle(at,11.5*k,Color(Kit.INK if hot else Kit.HEAD,a),true,-1,true)
	Kit.text(v,Kit.NUM,str(i+1),at,15,k,0,Kit.GOLD if hot else Kit.CREAM,0.5,a)

static func _bearing(delta: Vector2) -> String:
	var d := delta.length()
	if d < 20: return "Here"
	var compass := ["N","NE","E","SE","S","SW","W","NW"]
	var way := posmod(roundi(atan2(delta.x,-delta.y)*4.0/PI),8)
	return ("%d m" % roundi(d) if d < 1000 else "%.1f km" % (d/1000.0))+"  "+str(compass[way])

static func collected() -> Dictionary:
	var seen := {}
	for photo in Scrapbook.open().photos(): seen[photo.who] = true
	var hits := {}
	for i in ITEMS.size():
		if seen.has(("the "+str(ITEMS[i].who)).capitalize()): hits[i] = true
	return hits

static func guide(v: Control, origin: Vector2, plane: Vector2, k: float, a: float, focus: int, prints: Dictionary) -> void:
	Kit.text(v,Kit.MED,"SPECTATOR REQUESTS",origin+Vector2(0,11)*k,14,k,0.16,Kit.HEAD,0,a)
	for i in ITEMS.size():
		var item: Dictionary = ITEMS[i]
		var row := origin+Vector2(0,31+i*ROW)*k
		var hot := i == focus
		if hot: v.draw_rect(Rect2(row,Vector2(WIDTH-25,ROW)*k),Color(Kit.HEAD,0.09*a))
		v.draw_line(row,row+Vector2(WIDTH-25,0)*k,Color(Kit.INK,0.25*a))
		number(v,row+Vector2(15,18)*k,i,k,hot,a)
		Kit.text(v,Kit.SERIF,item.who,row+Vector2(36,17)*k,20,k,0,Kit.INK,0,a)
		Kit.text(v,Kit.NUM,_bearing(item.at-plane),row+Vector2(WIDTH-30,17)*k,13,k,0.03,Kit.DIM,1,a)
		Kit.text(v,Kit.MED,str(item.where).to_upper(),row+Vector2(36,35)*k,11,k,0.15,Kit.HEAD,0,a)
		if prints.has(i):
			Kit.text(v,Kit.NUM,"PHOTO",row+Vector2(WIDTH-30,35)*k,11,k,0.12,WATER,1,a)
		var y := 54
		for line in item.ask.split("\n"):
			Kit.text(v,Kit.MED,line,row+Vector2(36,y)*k,14,k,0,Kit.LAND,0,a)
			y += 16
	var foot := origin+Vector2(0,31+ITEMS.size()*ROW)*k
	v.draw_line(foot,foot+Vector2(WIDTH-25,0)*k,Color(Kit.INK,0.32*a))
	Kit.text(v,Kit.MED,"SOUVENIR PHOTOS",foot+Vector2(0,21)*k,11,k,0.16,Kit.HEAD,0,a)
	Kit.text(v,Kit.NUM,"%d / %d" % [prints.size(),ITEMS.size()],foot+Vector2(WIDTH-30,21)*k,13,k,0,Kit.DIM,1,a)
	Kit.text(v,Kit.MED,"1–3    Land and stop beside them.",foot+Vector2(0,44)*k,15,k,0,Kit.LAND,0,a)
	Kit.text(v,Kit.MED,"4–6    Collect in flight.",foot+Vector2(0,64)*k,15,k,0,Kit.LAND,0,a)
