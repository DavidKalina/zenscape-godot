extends RefCounted
## Nahanni's pages in the scrapbook (docs/design/nahanni-scrapbook): a frame
## for each challenge in order, the evening at the camp, then the loose
## photos, newest first. A frame with a picture is that photo's own entry,
## captioned with its place, and the page mounts it as any other. One without
## has no "file", and `draw` and `words` fill its page:
##
##   frame  the challenge's id (every frame has it, with a picture or not)
##   done   finished, though no picture was kept
##   where  the place, lettered where the print's caption goes
##   from   who asks for it
##   ask    what they want, or "" while there is nothing to say
##   stamp  its drawing (FlightInk `mark`, or FIRE)

const Challenges = preload("res://scripts/endless/world/nahanni/challenges.gd")
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Art = preload("res://scripts/endless/ui/book_kit.gd")
const Ink = preload("res://scripts/endless/ui/flight_ink.gd")

const FIRE := "fire"
const HOST := "the camper"
const EVENING := "Evening at the camp"
const INVITATION := "We’re all here, east of Meadow Gate.\nLand by the fire and stay a while."
## The evening's page until every other one is done.
const LAST := "The last page"
const SAVED := "Saved for one more picture."

const INK := Color("233f40")
const RUST := Color("a44329")
const PAGE := Color("f5e7c8")
const PENCIL := Color("5b554b")
## A print's paper, about the middle of its mount (scrapbook_page.gd `_print`).
const PRINT := Rect2(-224,-136,448,272)
const PHOTO := Rect2(-214,-126,428,214)

static func pages(album: Scrapbook, pilot: PilotBook) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var mounted := {}
	for item: Dictionary in Challenges.ITEMS:
		out.append(_frame(album,pilot,item,mounted))
	var evening := {"id":Challenges.EVENING,"where":LAST,"who":[HOST],"ask":"","stamp":FIRE}
	if Challenges.all_done(pilot):
		evening.where = EVENING
		evening.ask = INVITATION
	if Challenges.done(pilot,Challenges.EVENING): evening.where = EVENING
	out.append(_frame(album,pilot,evening,mounted))
	for photo in album.photos():
		if not mounted.has(photo.file): out.append(photo)
	return out

static func _frame(album: Scrapbook, pilot: PilotBook, item: Dictionary, mounted: Dictionary) -> Dictionary:
	var photo := Challenges.photo(album,item.id)
	if not photo.is_empty():
		mounted[photo.file] = true
		if FileAccess.file_exists(album.dir.path_join(photo.file)):
			var entry := photo.duplicate()
			entry.frame = item.id
			entry.stunt = _caption(item,str(photo.stunt))
			return entry
	return {"frame":item.id,"done":Challenges.done(pilot,item.id),"where":item.where,
		"from":str(item.who[0]).capitalize(),"ask":item.ask,"stamp":item.stamp}

## The place, and what the photo shows if that says more.
static func _caption(item: Dictionary, stunt: String) -> String:
	if item.id == Challenges.EVENING: return EVENING if stunt.is_empty() else stunt
	var where := str(item.where)
	if stunt.is_empty() or stunt.to_lower() == where.trim_prefix("The ").to_lower(): return where
	return "%s · %s" % [where,stunt]

## The page to open at: the newest picture in a frame, else the first page.
static func newest(album: Scrapbook, all: Array[Dictionary]) -> int:
	var at := {}
	for i in all.size():
		if all[i].has("frame") and all[i].has("file"): at[all[i].file] = i
	for photo in album.photos():
		if at.has(photo.file): return at[photo.file]
	return 0

## "5 of 13": the challenges done, or with a picture here to show for it.
static func progress(all: Array[Dictionary]) -> String:
	var n := 0
	for i in Challenges.ITEMS.size():
		if all[i].has("file") or all[i].done: n += 1
	return "%d of %d" % [n,Challenges.ITEMS.size()]

# --- Drawing, in the page's own units ----------------------------------------------------

## A frame without a picture, about the middle of its mount.
static func draw(ci: CanvasItem, entry: Dictionary) -> void:
	if entry.done:
		# The drawing is mounted in the photo's place.
		Art.print_stock(ci,PRINT,1,1.0)
		ci.draw_rect(PHOTO,Color("ecd8ac"))
		ci.draw_rect(PHOTO.grow(-7),Color(INK,0.3),false,1.4)
		_drawing(ci,entry.stamp,PHOTO.get_center(),168,1.0)
		ci.draw_rect(PHOTO,Color(Kit.INK,0.26),false,1.0)
		Kit.text(ci,Kit.NUM,entry.where,Vector2(0,110),23,1,0.02,INK,0.5)
		for d in [-1,1]: Art.tape(ci,Vector2(161*d,-136),1.12,0.085*d-0.025,1.0)
		return
	var paper := PackedVector2Array([PRINT.position,Vector2(PRINT.end.x,PRINT.position.y),PRINT.end,Vector2(PRINT.position.x,PRINT.end.y)])
	ci.draw_colored_polygon(paper,Color("fff6dc",0.42))
	for n in 2:
		var line := Kit.rough(paper,1.0,1.1,17.0,31+n*12)
		line.append(line[0])
		ci.draw_polyline(line,Color(PENCIL,0.42),1.2,true)
	_drawing(ci,entry.stamp,Vector2(0,-27),142,0.46)
	Kit.text(ci,Kit.SERIF,entry.where,Vector2(0,94),31,1,0,INK,0.5)
	for x in [-1,1]:
		for y in [-1,1]: _corner(ci,Vector2(PRINT.end.x*x,PRINT.end.y*y),Vector2(-x,-y))

## A pasted paper corner, open towards `into`.
static func _corner(ci: CanvasItem, at: Vector2, into: Vector2) -> void:
	var tip := at-into*5.0
	var a := tip+Vector2(into.x*50,0)
	var b := tip+Vector2(0,into.y*50)
	ci.draw_colored_polygon(PackedVector2Array([tip+Vector2(1,3),a+Vector2(1,3),b+Vector2(1,3)]),Color("543318",0.24))
	ci.draw_colored_polygon(PackedVector2Array([tip,a,b]),Color("2c5751"))
	ci.draw_line(a.lerp(tip,0.09),b.lerp(tip,0.09),Color("b28a50"),1.4,true)

## The lettering under a frame without a picture; `c` is the page's middle.
static func words(ci: CanvasItem, entry: Dictionary, c: float) -> void:
	if entry.done:
		Kit.text(ci,Kit.MED,"FLOWN FOR",Vector2(c-217,427),14,1,0.14,RUST)
		Kit.text(ci,Kit.SERIF,entry.from,Vector2(c-217,465),32,1,0,INK)
		Art.sketch(ci,Art.PLANE,Vector2(c+154,446),104)
		return
	if entry.ask.is_empty():
		Kit.text(ci,Kit.SERIF,SAVED,Vector2(c,446),23,1,0,INK,0.5)
		return
	Kit.text(ci,Kit.MED,"FROM "+entry.from.to_upper(),Vector2(c-217,421),14,1,0.14,RUST)
	var lines: PackedStringArray = entry.ask.split("\n")
	for i in lines.size(): Kit.text(ci,Kit.SERIF,lines[i],Vector2(c-217,450+i*27),23,1,0,INK)

static func _drawing(ci: CanvasItem, id: String, at: Vector2, d: float, a: float) -> void:
	if id != FIRE:
		Ink.mark(ci,id,at,d,Color(1,1,1,a))
		return
	# A campfire in the marks' style: 64 units across, a dark outline, flat colour.
	var t := Transform2D(0.0,at).scaled_local(Vector2.ONE*d/64.0)
	var dark := _faded(Ink.INK,a)
	for ends: PackedVector2Array in [PackedVector2Array([Vector2(12,49),Vector2(52,57)]),PackedVector2Array([Vector2(52,49),Vector2(12,57)])]:
		var stick := t*_from_middle(ends)
		_stroke(ci,stick,dark,7.6*d/64.0)
		_stroke(ci,stick,_faded(Color("b86a38"),a),3.2*d/64.0)
	var flame := t*_from_middle(PackedVector2Array([Vector2(33,5),Vector2(41,18),Vector2(45,13),Vector2(51,29),
		Vector2(48,42),Vector2(40,49),Vector2(24,49),Vector2(16,42),Vector2(13,30),Vector2(20,17),Vector2(25,22)]))
	var heart := t*_from_middle(PackedVector2Array([Vector2(33,22),Vector2(40,35),Vector2(37,45),Vector2(28,45),Vector2(24,36)]))
	ci.draw_colored_polygon(flame,_faded(Ink.RED,a))
	ci.draw_colored_polygon(heart,_faded(Ink.HONEY,a))
	flame.append(flame[0])
	_stroke(ci,flame,dark,3.0*d/64.0)
	for spark: PackedVector2Array in [PackedVector2Array([Vector2(8,17),Vector2(5,12)]),PackedVector2Array([Vector2(55,15),Vector2(59,10)]),PackedVector2Array([Vector2(9,31),Vector2(4,31)])]:
		_stroke(ci,t*_from_middle(spark),_faded(Ink.HONEY,a),3.0*d/64.0)

static func _from_middle(pts: PackedVector2Array) -> PackedVector2Array:
	return Transform2D(0.0,Vector2(-32,-32))*pts

## Mixed into the paper rather than let through, so strokes that cross stay clean.
static func _faded(col: Color, a: float) -> Color:
	return PAGE.lerp(col,a)

static func _stroke(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	ci.draw_polyline(pts,col,w,true)
	for p in pts: ci.draw_circle(p,w*0.5,col,true,-1,true)
