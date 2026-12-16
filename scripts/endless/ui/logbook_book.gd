extends Control
## The pilot's flight records, tallies and current look. J or the pause menu
## opens the spread. J, Esc or the pad's B returns to the flight.

const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Book = preload("res://scripts/endless/ui/book_kit.gd")
const Pad = preload("res://scripts/pad.gd")
const Tallies = preload("res://scripts/endless/pilot_tallies.gd")

## The spread and its left page, mock px.
const WIDTH := 1000.0
const MIN_HEIGHT := 416.0
const RECORD_COLS := 4
const TALLY_COLS := 2
const RECORD_ROW := 54.0
const TALLY_ROW := 30.0
const LEFT_W := 330.0
## The right page's padding: from the gutter, and from the slip's right.
const PAGE_PAD := 28.0
const AREA_HEAD := 28.0
const WASH_A := 0.42
const WASH_T := 0.2
## The tallies the left page shows large on the Pilot page.
const LARGE := ["aloft","metres","landings"]
const FOOT := [["Esc","B","close"]]

var game: Node
var _age := 0.0
var _was_paused := false
var _pilot := {}

func _init(host: Node = null) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	game = host
	name = "Logbook"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	Pad.hub.device_changed.connect(_device_changed)

func _device_changed(_pad: bool) -> void:
	queue_redraw()

func is_open() -> bool:
	return game != null and game.overlay == self

## Opens it (only when no other overlay is up).
func open_book() -> void:
	if game == null or game.overlay != null: return
	game.overlay = self
	_pilot = pilot(game.book)
	_age = 0.0
	visible = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	queue_redraw()

func close_book() -> void:
	if not is_open(): return
	game.overlay = null
	visible = false
	get_tree().paused = _was_paused

func _exit_tree() -> void:
	if Pad.hub.device_changed.is_connected(_device_changed): Pad.hub.device_changed.disconnect(_device_changed)
	# Never leave the tree held behind it.
	if is_open(): close_book()

# --- What it holds -----------------------------------------------------------------------

## A snapshot of the pilot's records, tallies and equipped items.
static func pilot(book: PilotBook) -> Dictionary:
	var out := {"records":[],"tallies":[],"large":{},"worn":[]}
	var known := []
	for row: Array in Tallies.RECORDS:
		known.append(row[0])
		var has := book.records.has(row[0])
		out.records.append({"key":row[0],"label":row[1],"value":Tallies.say(row[0],float(book.records[row[0]])) if has else "","set":has})
	for key: String in book.records:
		# Timed routes have their own records.
		if key.begins_with("line/") or key in known: continue
		out.records.append({"key":key,"label":Tallies.label(key),"value":Tallies.say(key,float(book.records[key])),"set":true})
	known = []
	for row: Array in Tallies.TALLIES:
		known.append(row[0])
		var said := Tallies.say(row[0],float(book.tally.get(row[0],0.0)))
		if row[0] in LARGE: out.large[row[0]] = said
		else: out.tallies.append([row[1],said])
	for key: String in book.tally:
		if not key in known: out.tallies.append([Tallies.label(key),Tallies.say(key,float(book.tally[key]))])
	out.tallies.append(["items owned",str(book.owned.size())])
	for slot: String in book.worn:
		var item := str(book.worn[slot])
		out.worn.append([slot.replace("_"," "),item.get_slice("/",1) if "/" in item else item])
	return out

## The page as text lines (for drivers and checks).
func lines() -> Array:
	var book: PilotBook = game.book
	if _pilot.is_empty(): _pilot = pilot(book)
	var out := ["money | %d" % int(book.money),"flights | %d" % int(book.flights)]
	out.append("[records]")
	for r: Dictionary in _pilot.records: out.append("  %s | %s" % [r.label,r.value if r.set else "-"])
	out.append("[tallies]")
	for key: String in _pilot.large: out.append("  %s | %s" % [Tallies.label(key),_pilot.large[key]])
	for r: Array in _pilot.tallies: out.append("  %s | %s" % [r[0],r[1]])
	return out

func _process(delta: float) -> void:
	if not visible: return
	if not is_open():
		visible = false
		return
	_age += delta
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_open(): return
	var key := event as InputEventKey
	var code := KEY_NONE
	if key != null and key.pressed and not key.echo:
		code = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	if code in [KEY_J,KEY_ESCAPE] or event.is_action_pressed(&"ui_cancel"):
		close_book()
	get_viewport().set_input_as_handled()

# --- Drawing -----------------------------------------------------------------------------

func _draw() -> void:
	if game == null or _pilot.is_empty(): return
	var k := Kit.scale_of(size)
	var arrive := Kit.slip_in(_age)
	var a := arrive.y
	draw_rect(Rect2(Vector2.ZERO,size),Color(Kit.NIGHT,WASH_A*clampf(_age/WASH_T,0.0,1.0)))
	# Older saves can have extra records and tallies. Fit the paper to the rows.
	var rows := ceilf(float(_pilot.records.size())/RECORD_COLS)*RECORD_ROW
	rows += ceilf(float(_pilot.tallies.size())/TALLY_COLS)*TALLY_ROW
	var spread := Vector2(WIDTH,maxf(MIN_HEIGHT,rows+110.0))
	k = minf(k,(size.y-64.0*k)/spread.y)
	var r := Rect2(((size-spread*k)*0.5).round(),spread*k)
	r.position.x -= roundf(arrive.x*k)
	Kit.slip(self,r,k,a)
	# The gutter: a hairline and the right page's shade falling away from it.
	var gx := roundf(r.position.x+LEFT_W*k)
	var top := r.position.y+14.0*k
	var foot := r.end.y-14.0*k
	var shade := Color(Kit.INK,0.06*a)
	draw_polygon(PackedVector2Array([Vector2(gx,top),Vector2(gx+16.0*k,top),Vector2(gx+16.0*k,foot),Vector2(gx,foot)]),
		PackedColorArray([shade,Color(shade,0.0),Color(shade,0.0),shade]))
	draw_rect(Rect2(gx,top,maxf(roundf(k),1.0),foot-top),Color(Kit.RULE,Kit.RULE.a*a))
	if Kit.look() == Kit.ILLUSTRATED:
		# Thread through pairs of eyelets, clear of the stamps.
		for i in 8:
			var at := Vector2(gx,lerpf(top,foot,(i+0.5)/8.0))
			for dx in [-6,6]:
				draw_circle(at+Vector2(dx,0)*k,3.7*k,Color("987046",0.46*a),true,-1,true)
				draw_circle(at+Vector2(dx,0)*k,2.6*k,Color(Kit.INK,0.88*a),true,-1,true)
			var loop := PackedVector2Array([at+Vector2(-6,0)*k,at-Vector2(0,2)*k,at+Vector2(6,0)*k])
			draw_polyline(loop,Color("604337",a),3.4*k,true)
			draw_polyline(loop,Color("ecbf77",a),1.8*k,true)
	_draw_left(r,k,a)
	_draw_pilot(r,gx,k,a)
	Kit.prompts(self,Kit.pick(FOOT),size-Vector2(28.0,50.0)*k,k,true,false,a)

func _draw_left(r: Rect2, k: float, a: float) -> void:
	var book: PilotBook = game.book
	var lp := Rect2(r.position,Vector2((LEFT_W-12.0)*k,r.size.y))
	var left := r.position.x+Kit.LABEL_X*k
	var right := r.position.x+(LEFT_W-26.0)*k
	Kit.head(self,lp,r.position.y+8.0*k,k,"Logbook",30.0,0.0,14.0,a)
	# The money.
	var my := r.position.y+62.0*k
	draw_circle(Vector2(left+11.0*k,my+1.5*k),9.5*k,Color(Kit.NIGHT,0.3*a),true,-1.0,true)
	Book.glyph(self,"coin","icon",Vector2(left+11.0*k,my),24.0*k,Color(1,1,1,a))
	Kit.text(self,Kit.NUM,_group(int(book.money)),Vector2(left+29.0*k,my),27.0,k,0.0,Kit.INK,0.0,a)
	var y := r.position.y+91.0*k
	Kit.hair(self,Vector2(left,y),right,k,Color(Kit.RULE_SOFT,Kit.RULE_SOFT.a*a))
	_draw_pilot_left(left,right,y+20.0*k,r.end.y,k,a)

func _draw_pilot_left(left: float, right: float, y: float, foot: float, k: float, a: float) -> void:
	var book: PilotBook = game.book
	var half := (right-left)*0.5
	var large: Dictionary = _pilot.large
	Book.stat(self,Vector2(left,y),k,"Flights",str(int(book.flights)),a)
	Book.stat(self,Vector2(left+half,y),k,"Landings",str(large.get("landings","0")),a)
	Book.stat(self,Vector2(left,y+46.0*k),k,"Aloft",str(large.get("aloft","0:00")),a)
	Book.stat(self,Vector2(left+half,y+46.0*k),k,"Flown",str(large.get("metres","0 m")),a)
	y += 108.0*k
	var worn: Array = _pilot.worn
	if Kit.look() == Kit.ILLUSTRATED:
		var room := foot-y-(56+22*worn.size())*k
		var wide := minf(right-left,room*2.0)
		if wide > 110*k:
			Book.sketch(self,Book.COAST,Vector2((left+right)*0.5,foot-26*k-wide*0.25),wide,a)
	if worn.is_empty(): return
	Kit.text(self,Kit.MED,"WORN",Vector2(left,y),9.5,k,0.2,Kit.DIM,0.0,a)
	y += 20.0*k
	for w: Array in worn:
		var vw := Kit.text(self,Kit.NUM,str(w[1]).to_upper(),Vector2(right,y),12.5,k,0.06,Kit.INK,1.0,a)
		_fit_text(str(w[0]).to_upper(),Vector2(left,y),11.5,k,0.1,Kit.LAND,right-vw-10.0*k-left,a)
		y += 22.0*k

## The Pilot page: the records as slots, the tallies.
func _draw_pilot(r: Rect2, gx: float, k: float, a: float) -> void:
	var page_r := Rect2(gx+(PAGE_PAD-Kit.LABEL_X)*k,r.position.y,r.end.x-gx-(PAGE_PAD-Kit.LABEL_X)*k,r.size.y)
	var left := gx+PAGE_PAD*k
	var right := r.end.x-Kit.VALUE_PAD*k
	var y := r.position.y+16.0*k
	var records: Array = _pilot.records
	var set_n := 0
	for rec: Dictionary in records:
		if rec.set: set_n += 1
	var count := "%d / %d" % [set_n,records.size()]
	var cw := Kit.text_w(Kit.NUM,count,12.5,k)
	Kit.head(self,page_r,y,k,"Records",AREA_HEAD,6.0,Kit.VALUE_PAD+10.0+cw/k,a)
	Kit.text(self,Kit.NUM,count,Vector2(right,y+(6.0+(AREA_HEAD-6.0)*0.5)*k),12.5,k,0.0,Kit.DIM,1.0,a)
	y += (AREA_HEAD+4.0)*k
	var cols := RECORD_COLS
	var cell := (right-left)/cols
	var d := roundf(40.0*k)
	for i in records.size():
		var rec: Dictionary = records[i]
		var cx := left+cell*(i%cols)
		var cy := y+floorf(float(i)/cols)*RECORD_ROW*k
		var id := Book.stat_glyph(str(rec.key))
		Book.slot(self,Rect2(roundf(cx),roundf(cy),d,d),k,id if id != "" else "line",bool(rec.set),a)
		var tx := cx+d+10.0*k
		_fit_text(str(rec.label).to_upper(),Vector2(tx,cy+11.0*k),9.5,k,0.16,Kit.DIM,cx+cell-8.0*k-tx,a)
		Kit.text(self,Kit.NUM,str(rec.value) if rec.set else "–",Vector2(tx,cy+28.0*k),16.0,k,0.0,Kit.INK if rec.set else Kit.DIM,0.0,a)
	y += ceilf(float(records.size())/cols)*RECORD_ROW*k+10.0*k
	_draw_tallies(page_r,left,right,y,k,a)

func _draw_tallies(page_r: Rect2, left: float, right: float, y: float, k: float, a: float) -> void:
	var rows: Array = _pilot.tallies
	Kit.head(self,page_r,y,k,"Tallies",AREA_HEAD,6.0,Kit.VALUE_PAD,a)
	y += (AREA_HEAD+2.0)*k
	var cols := TALLY_COLS
	var each := ceili(float(rows.size())/cols)
	var cell := (right-left+18.0*k)/cols
	for i in rows.size():
		var row: Array = rows[i]
		var cx := left+cell*floorf(float(i)/each)
		var cr := cx+cell-18.0*k
		var cy := y+(i%each+0.5)*TALLY_ROW*k
		var vw := Kit.text(self,Kit.NUM,str(row[1]),Vector2(cr,cy),14.0,k,0.0,Kit.INK,1.0,a)
		_fit_text(str(row[0]).to_upper(),Vector2(cx,cy),11.5,k,0.1,Kit.LAND,cr-vw-8.0*k-cx,a)

# --- Words -------------------------------------------------------------------------------

## `s` from `at`, narrowed to `room` px when it runs longer.
func _fit_text(s: String, at: Vector2, px: float, k: float, track: float, col: Color, room: float, a: float) -> void:
	var w := Kit.text_w(Kit.MED,s,px,k,track)
	Kit.text(self,Kit.MED,s,at,px*minf(1.0,room/maxf(w,1.0)),k,track,col,0.0,a)

static func _group(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = ","+s.right(3)+out
		s = s.left(s.length()-3)
	return ("-" if n < 0 else "")+s+out
