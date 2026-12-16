extends Control
## Flight instruments, finds and prompts. The game supplies the live
## state. Keep the charge and coin anchors in sync with the drawings.
##
## `studies/endless_flight.gd` makes one with `make(game, layer)` unless
## `--hud=old` or `--ui=old`. It then takes today's pieces off the screen (the key line, the
## stop cue's label, the centred region caption, the finds counter) and
## reads the game's own state for its own: nothing is fed to it.
##
## For the trunk:
## - `OPTS` / `opt` / `set_opt`: the switches (launch flags for now).
## - `set_hints(on)`: the settings' "HUD hints" (the game sets it at its start
##   and when the setting changes).
## - `say(text)`: a brief note in the hint's place (F2's "3D at 85%", F3's
##   "graphics: ..."); `carry` is one said when the next flight's HUD comes up.
## - Under a menu that keeps the HUD (the pause slip: its `keeps_flight_hud`)
##   only the top chips stay; the hint, the notes, the region tag and the
##   charge plate step aside for the menu's own prompts.
## - `draws_charge`: true while a FlightHud draws the charge, so the chain
##   HUDs leave their own corner bar out.
## - `money_anchor()`, `pending()`, `claim(n)`, `land_coin(n)`, `coin_flight`,
##   `top_alpha()`: the coin flight's hooks (coin_flight.gd). `up` is the HUD
##   on screen and `cells_point()` where its charge cells are.
## - `draw_coin`, `draw_roll`, `draw_surge`, `draw_finds_mark`: the marks
##   shared with other screens.

const Ink = preload("res://scripts/endless/ui/flight_ink.gd")
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Pad = preload("res://scripts/pad.gd")
const Glyphs = preload("res://scripts/endless/near_glyphs.gd")
const LaunchArgs = preload("res://scripts/launch_args.gd")

# --- The switches ------------------------------------------------------------------------

## Every switch: its launch flag, its values (the first is the default).
## `--hud-money=always`, `--hud-speed=always|off`, `--hud-earned`,
## `--hud-hints=off`. The settings page drives the same table with `set_opt`.
const OPTS := {
	"money": {"flag":"--hud-money","values":["bank","always"]},
	"speed": {"flag":"--hud-speed","values":["when","always","off"]},
	"earned": {"flag":"--hud-earned","values":["off","on"]},
	"hints": {"flag":"--hud-hints","values":["on","off"]},
}
static var _opts := {}
## True while a FlightHud is up and draws the charge: the chain HUDs skip
## their own bar in the lower right (near_miss_hud_handoff.gd, _glyph.gd).
static var draws_charge := false
## The FlightHud on screen, or null: the chain HUD asks it where the charge
## cells are (`cells_point`).
static var up: Control
## A note for the next flight's HUD to say as it comes up (F3 starts the
## flight again under its "graphics: ..." note).
static var carry := ""

## False with `--hud=old` or `--ui=old`: today's counter, caption, bar and
## key line stay.
static func wanted() -> bool:
	var args := LaunchArgs.user_args()
	return not ("--hud=old" in args or "--ui=old" in args)

## A switch's value now ("bank", "when", "off", ...).
static func opt(name: String) -> String:
	if _opts.is_empty(): read_flags(LaunchArgs.user_args())
	return str(_opts.get(name,""))

## Sets a switch; a value it does not have is ignored.
static func set_opt(name: String, value: String) -> void:
	if _opts.is_empty(): read_flags(LaunchArgs.user_args())
	if OPTS.has(name) and value in (OPTS[name] as Dictionary)["values"]: _opts[name] = value

## The switches from launch flags: `--flag=value`, or the bare flag for the
## second value.
static func read_flags(args: PackedStringArray) -> void:
	for name: String in OPTS:
		var o: Dictionary = OPTS[name]
		var values: Array = o["values"]
		_opts[name] = str(values[0])
		for arg in args:
			if arg == str(o["flag"]): _opts[name] = str(values[1])
			elif arg.begins_with(str(o["flag"])+"="):
				var v := arg.get_slice("=",1)
				if v in values: _opts[name] = v

## The settings' "HUD hints": the hint line, the stop cue and the key plates.
static func set_hints(on: bool) -> void:
	set_opt("hints","on" if on else "off")

static func hints_on() -> bool:
	return opt("hints") == "on"

## A FlightHud for `game`, on `layer`.
static func make(game: Node, layer: Node) -> Control:
	var hud: Control = load("res://scripts/endless/ui/flight_hud.gd").new()
	hud.set("game",game)
	hud.name = "FlightHud"
	layer.add_child(hud)
	return hud

# --- The mock-up's numbers ---------------------------------------------------------------

const KICK := Color("fff8df")
const HOT := Color("fff3c9")
const SURGING := Color("ffe7a3")
const MARK_OFF_A := 0.32
## An unlit charge mark's glyph (the bone ground) shows this much.
const MARK_UNLIT_A := 0.42
## The hint stays this long from takeoff, and every fade of a corner piece.
const HINT_HOLD := 5.0
const FADE := 0.6
## A key plate shows this long when its key first has something to spend.
const KEY_HOLD := 2.2
## The money's beat, seconds after the pay (Hud.dc.html): the chip comes up,
## the coins land one by one, the "+N" shows and goes, the chip goes.
const CHIP_IN := Vector2(1.3,1.6)
const CHIP_OUT := Vector2(4.8,5.2)
const LAND_AT := 2.45
const LAND_GAP := 0.09
const COINS_MOST := 6
const PLUS_FOR := Vector2(1.45,1.85)
## The speed counts as changing fast over this many km/h a second.
const SPEED_FAST := 12.0
const SPEED_HOLD := 0.6
## Gold this far over the plane's boost speed (the mock-up: 210 over 208).
const SPEED_TOP := 2.0
## A note (`say`) stays this long.
const NOTE_HOLD := 2.0

# --- State -------------------------------------------------------------------------------

var game: Node
## True while a coin flight is joined (coin_flight.gd). A pay's own ticks then
## always wait LAND_AT s from the pay (the chain HUD's beat), so the coins can
## `claim` it as the pennant's money row shows; what they leave unclaimed still
## ticks by itself.
var coin_flight := false

var _a := 0.0
var _top_a := 1.0
## 0 while a menu is up over the HUD (the pause slip), 1 in flight.
var _menu_a := 1.0
var _note := ""
var _note_age := 99.0
## 1 when the note was said with the hint up or coming: it keeps the row over it.
var _note_row := 0.0
var _clock := 0.0
var _taken := false
var _finds_hud: Node
var _was_flying := false
var _was_stage := true

var _money_known := false
var _shown := 0
var _pending := 0
var _plus := 0
## The total's own ticks to come: [seconds from now, amount].
var _lands: Array = []
var _bank_age := 99.0
var _plus_age := 99.0
var _kick_age := 99.0
var _stay_a := 0.0
var _money_a := 0.0

var _meter := 0.0
var _prev_meter := 0.0
var _prev_ready := false
var _hot := false
var _was_hot := false
var _surge := false
var _rise := 0.0
var _b_age := 99.0
var _z_age := 99.0
var _b_held := 0.0
var _roll_age := 99.0
var _charge_on := false
var _charge_a := 0.0

var _kmh := 0.0
var _prev_kmh := -1.0
var _accel := 0.0
var _top := false
var _spd_hold := 0.0
var _spd_a := 0.0

var _hint_age := 99.0
var _hint_a := 0.0
var _stop_a := 0.0
var _stop_text := ""

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	draws_charge = true
	up = self

func _exit_tree() -> void:
	draws_charge = false
	if up == self: up = null

# --- The coin flight's hooks -------------------------------------------------------------

## Where a coin should land: the middle of the money chip's coin, screen px.
## True whether or not the chip is up yet.
func money_anchor() -> Vector2:
	var k := Kit.scale_of(size)
	return Vector2(_money_x(k)+19.0*k,40.0*k)

## Money the book holds that the total does not show yet: a bank's pay, until
## its coins land. The HUD finds the pay itself (the book's money against
## what it shows), in the frame of the bank.
func pending() -> int:
	return _pending

## The coin flight takes a pay over: up to `n` of the pending money leaves the
## total's own ticks and waits for `land_coin`. Returns how much it took (less
## than `n` when part of the pay has already ticked).
func claim(n: int) -> int:
	var took := 0
	var i := _lands.size()-1
	while i >= 0 and took < n:
		var land: Array = _lands[i]
		var part := mini(int(land[1]),n-took)
		took += part
		if part >= int(land[1]): _lands.remove_at(i)
		else: land[1] = int(land[1])-part
		i -= 1
	return took

## One coin landed: `n` of the pending money joins the total, which kicks.
func land_coin(n := 1) -> void:
	var take := mini(n,_pending)
	if take <= 0: return
	_pending -= take
	_shown += take
	_kick_age = 0.0
	if _plus_age > PLUS_FOR.y: _plus_age = 0.0
	# The chip stays for the rest of its beat from the last coin, however far
	# its clock had run (a pay with the chip already up starts it at CHIP_IN).
	_bank_age = minf(_bank_age,LAND_AT+LAND_GAP*(COINS_MOST-1))

## How much of the top chips shows (0 under a page or the F1 numbers): the
## coins in the air follow it.
func top_alpha() -> float:
	return _a*_top_a

## How much of a coin in the air shows: as the top chips, and nothing under
## any overlay (the pause slip lies across the coins' path; they stand still
## while the tree is held and come back where they were).
func coin_alpha() -> float:
	return _a*_top_a*_menu_a

## The middle of the charge cells, screen px (the parry's light flies to it).
func cells_point() -> Vector2:
	var k := Kit.scale_of(size)
	return global_position+Vector2(size.x-108.5*k,size.y-39.0*k)

## Seconds since the pay the chip is showing (99 at rest): the beat's clock.
func bank_age() -> float:
	return _bank_age

## A brief note on a chip in the hint's place, for NOTE_HOLD s.
func say(text: String) -> void:
	_note = text
	_note_age = 0.0
	_note_row = 1.0 if hints_on() and _hint_age < HINT_HOLD else 0.0

func _gain(d: int) -> void:
	if _pending <= 0 and _plus_age > PLUS_FOR.y: _plus = 0
	_plus += d
	_pending += d
	if _bank_age > CHIP_OUT.y: _bank_age = CHIP_IN.y if _money_a >= 0.99 else 0.0
	elif _bank_age > CHIP_IN.y: _bank_age = CHIP_IN.y
	var wait := LAND_AT if coin_flight else maxf(LAND_AT-_bank_age,0.0)
	var n := mini(d,COINS_MOST)
	for i in n:
		@warning_ignore("integer_division")
		var amount := d/n+(1 if i < d%n else 0)
		_lands.append([wait+LAND_GAP*i,amount])

# --- Each frame --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if game == null: return
	var dt := minf(delta,0.1)
	_clock += dt
	if not _taken: _take_over()
	var overlay: Object = game.get("overlay")
	var keeps: bool = overlay != null and overlay.get("keeps_flight_hud") == true
	var open: bool = game.get("stage") == null and (overlay == null or keeps)
	_a = move_toward(_a,1.0 if open else 0.0,dt/0.25)
	_menu_a = move_toward(_menu_a,0.0 if overlay != null else 1.0,dt/0.15)
	var numbers: Control = game.get("_hud")
	_top_a = move_toward(_top_a,0.0 if numbers != null and numbers.visible else 1.0,dt/0.2)
	var landing: Object = game.get("hand_landing")
	var flying := landing == null or bool(landing.call("flying"))
	var paused := get_tree().paused
	if not paused:
		_money_step(dt,not flying)
		_charge_step(dt)
		_speed_step(dt,flying)
		_hint_step(dt,flying)
		_note_age += dt
		if open and overlay == null and not carry.is_empty():
			say(carry)
			carry = ""
	else:
		_stay_a = move_toward(_stay_a,1.0,dt/0.3)
		_money_a = maxf(_money_a,_stay_a)
	if visible != (_a > 0.003): visible = _a > 0.003
	if visible: queue_redraw()

## Today's pieces off the screen, once: the key line and the stop cue's label
## keep their `visible` (the game reads it) and lose their ink; the centred
## region caption goes (its text and timing are read here); the finds
## counter stops drawing its tally.
func _take_over() -> void:
	for n in ["_hint","_stop_cue"]:
		var label: Control = game.get(n)
		if label != null: label.self_modulate.a = 0.0
	var caption: Control = game.get("_region_caption")
	if caption != null: caption.visible = false
	var finds: Node = game.get("finds")
	if finds != null and finds.get("hud") != null:
		_finds_hud = finds.get("hud")
		_finds_hud.set("counter",false)
	_taken = true

func _money_step(dt: float, landed: bool) -> void:
	var book: Object = game.get("book")
	if book == null: return
	var now := int(book.get("money"))
	if not _money_known:
		_money_known = true
		_shown = now
	var gap := now-(_shown+_pending)
	if gap > 0: _gain(gap)
	elif gap < 0:
		var take := mini(_pending,-gap)
		_pending -= take
		_shown += gap+take
		_kick_age = 0.0
	_bank_age += dt
	_plus_age += dt
	_kick_age += dt
	var i := 0
	while i < _lands.size():
		var land: Array = _lands[i]
		land[0] = float(land[0])-dt
		if float(land[0]) <= 0.0:
			_lands.remove_at(i)
			land_coin(int(land[1]))
		else: i += 1
	# The flight's coins never came (or came short): the total is made right.
	if _pending > 0 and _lands.is_empty() and _bank_age > CHIP_OUT.x-0.4: land_coin(_pending)
	_stay_a = move_toward(_stay_a,1.0 if landed or opt("money") == "always" else 0.0,dt/0.3)
	var beat := smoothstep(CHIP_IN.x,CHIP_IN.y,_bank_age)*(1.0-smoothstep(CHIP_OUT.x,CHIP_OUT.y,_bank_age))
	_money_a = maxf(beat,_stay_a)

func _charge_step(dt: float) -> void:
	var near: Object = game.get("near")
	var plane: Object = game.get("plane")
	_charge_on = near != null and plane != null and bool(plane.get("weighted"))
	if not _charge_on: return
	_meter = clampf(float(near.get("meter")),0.0,1.0)
	var smash: Object = game.get("smash")
	_hot = smash != null and bool(smash.get("hot")) and _meter > 0.0
	_surge = not _hot and _meter > 0.0 and float(near.get("surge")) > 0.02
	var ready := _meter >= 0.999 and not _hot
	if _meter > _prev_meter+0.0005: _rise = 0.2
	_rise = maxf(_rise-dt,0.0)
	_b_age += dt
	_z_age += dt
	_roll_age += dt
	if _prev_meter <= 0.002 and _meter > 0.002: _b_age = 0.0
	if ready and not _prev_ready: _z_age = 0.0
	if _hot and not _was_hot: _roll_age = 0.0
	_b_held = move_toward(_b_held,1.0 if _surge else 0.0,dt/(0.05 if _surge else 0.25))
	_prev_meter = _meter
	_prev_ready = ready
	_was_hot = _hot
	var charged := _meter > 0.002 or _hot or _b_held > 0.01
	_charge_a = move_toward(_charge_a,1.0 if charged else 0.0,dt/(0.14 if charged else 0.45))

func _speed_step(dt: float, flying: bool) -> void:
	var plane: Object = game.get("plane")
	if plane == null: return
	_kmh = float(plane.get("speed"))*3.6
	if _prev_kmh < 0.0: _prev_kmh = _kmh
	_accel = lerpf(_accel,(_kmh-_prev_kmh)/maxf(dt,0.001),1.0-exp(-dt*5.0))
	_prev_kmh = _kmh
	_top = _kmh > float(plane.call("boost_speed"))*3.6+SPEED_TOP
	var mode := opt("speed")
	var matters := _top or (absf(_accel) > SPEED_FAST and (flying or _kmh > 20.0))
	_spd_hold = SPEED_HOLD if matters else maxf(_spd_hold-dt,0.0)
	var want := 1.0 if mode == "always" else (0.0 if mode == "off" else (1.0 if _spd_hold > 0.0 else 0.0))
	_spd_a = move_toward(_spd_a,want,dt/(0.2 if want > _spd_a else 0.7))

func _hint_step(dt: float, flying: bool) -> void:
	var staged := game.get("stage") != null
	# From takeoff: the title gone, or the wheels off the ground again.
	if (_was_stage and not staged) or (flying and not _was_flying and not staged): _hint_age = 0.0
	_was_stage = staged
	_was_flying = flying
	_hint_age += dt
	var on := hints_on()
	var trying_pass := game.get("crossing") != null and (game.crossing.get("spectator") != null or game.crossing.get("island") != null)
	_hint_a = move_toward(_hint_a,1.0 if on and not staged and (_hint_age < HINT_HOLD or trying_pass) else 0.0,dt/FADE)
	var cue: Label = game.get("_stop_cue")
	var cued := on and cue != null and cue.visible and not cue.text.is_empty()
	if cued: _stop_text = cue.text
	_stop_a = move_toward(_stop_a,1.0 if cued else 0.0,dt/0.25)

# --- Drawing -----------------------------------------------------------------------------

func _draw() -> void:
	if game == null or _a <= 0.003: return
	var k := Kit.scale_of(size)
	_draw_top(k)
	_draw_hint(k)
	_draw_charge(k)

static func group(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = ","+s.right(3)+out
		s = s.left(s.length()-3)
	return ("-" if n < 0 else "")+s+out

func _finds() -> Vector2i:
	if _finds_hud == null: return Vector2i.ZERO
	return Vector2i(int(_finds_hud.get("_got")),int(_finds_hud.get("_of")))

## A pocketful of finds at takeoff, on discovery and while the balance
## is visible. This keeps the coin landing point steady during a payout.
func _finds_w(k: float) -> float:
	var f := _finds()
	if f.y <= 0: return 0.0
	return 39.0*k+Ink.width(str(f.x),17.0*k)+Ink.width("/"+str(f.y),12.0*k)

func _money_x(k: float) -> float:
	var fw := _finds_w(k)
	return 28.0*k+(fw+8.0*k if fw > 0.0 else 0.0)

func _draw_top(k: float) -> void:
	var a := _a*_top_a
	if a <= 0.003: return
	var cy := 40.0*k
	var f := _finds()
	var caption: Label = game.get("_region_caption")
	var region := 0.0
	if caption != null and not caption.text.is_empty(): region = smoothstep(0.0,1.0,caption.modulate.a)*_menu_a
	if f.y > 0:
		var pop := float(_finds_hud.get("_pop"))
		var kick := 1.0-smoothstep(0.0,0.3,pop)
		var held := maxf(_money_a,maxf(region,1.0-smoothstep(3.8,4.4,minf(pop,_hint_age))))
		var alpha := a*held
		if alpha > 0.003:
			var at := Vector2(45.0*k,cy)
			draw_finds_mark(self,at,26.0*k,alpha,1.0-smoothstep(0.0,0.6,pop))
			at.x += 17.0*k
			var h := 17.0*k*(1.0+0.16*kick)
			Ink.number(self,str(f.x),at,h,Color(Ink.PAPER,alpha),pop)
			at += Vector2(Ink.width(str(f.x),h)+2.0*k,1.5*k)
			Ink.number(self,"/"+str(f.y),at,12.0*k,Color(Ink.PAPER,alpha))
	_draw_money(k,a)
	var y := (72.0 if f.y > 0 or _money_a > 0.003 else 41.0)*k
	if region > 0.003:
		Ink.caption(self,caption.text,Vector2((33.0-6.0*(1.0-region))*k,y),19.0,k,Color(Ink.PAPER,a*region))
		y += 25.0*k
	if _finds_hud != null:
		var title := str(_finds_hud.get("_name"))
		var age := float(_finds_hud.get("_pop"))
		var fa := smoothstep(0.0,0.15,age)*(1.0-smoothstep(3.4,4.1,age))*a*_menu_a
		if not title.is_empty() and fa > 0.003:
			Ink.mark(self,"star",Vector2(42.0*k,y),19.0*k,Color(1,1,1,fa))
			Ink.caption(self,title,Vector2(55.0*k,y),17.0,k,Color(Kit.GOLD,fa))

func _draw_money(k: float, top_a: float) -> void:
	var a := _money_a*top_a
	if a <= 0.003: return
	var at := money_anchor()
	var kick := 1.0-smoothstep(0.0,0.2,_kick_age)
	var flash := 1.0-smoothstep(0.0,0.3,_kick_age)
	draw_coin(self,at,27.0*k,a,flash)
	at.x += 17.0*k
	var total := group(_shown)
	var h := 17.0*k*(1.0+0.12*kick)
	Ink.number(self,total,at,h,Color(Kit.GOLD.lerp(KICK,kick),a),_kick_age)
	at.x += Ink.width(total,h)+7.0*k
	var plus_a := smoothstep(0.0,0.1,_plus_age)*(1.0-smoothstep(PLUS_FOR.x,PLUS_FOR.y,_plus_age)) if _plus > 0 else 0.0
	if plus_a > 0.003:
		var plus := "+"+group(_plus)
		Ink.number(self,plus,at,13.0*k,Color(Ink.PAPER,a*plus_a),_plus_age)
		at.x += (Ink.width(plus,13.0*k)+10.0*k)*plus_a
	if opt("earned") == "on":
		var book: Object = game.get("book")
		var flight: Dictionary = book.get("flight")
		var earn := "+%s" % group(maxi(int(flight.get("earned",0))-_pending,0))
		Ink.caption(self,"FLIGHT  "+earn,at,13.0,k,Color(Ink.PAPER,a))

## The hint's words for the device last used: [keys, pad, word].
const HINTS := [["A D","","bank"],["W S","","pitch"],["","L stick","steer"],["Space","RT","boost"],["Shift","LT","brake"],["Esc","Start","menu"]]
## The stop cue (the game's `_stop_note` words it): its word, then prompts.
const STOPPED := [["Space","RT","boost to roll"],["Shift","LT","again to back up"]]
const BACKING := [["Shift","LT","let go to stop"]]

func _draw_hint(k: float) -> void:
	# None of it under a menu: the menu's own prompts run along the foot.
	var m := _a*_menu_a
	if m <= 0.003: return
	var at := Vector2(28.0*k,size.y-50.0*k)
	if _hint_a > 0.003:
		var cues := HINTS
		if game.get("crossing") != null:
			cues = HINTS.slice(0,5)+[["Z","A","roll"],["U","↓","mark line"],["I","←","retry"]]
			if game.crossing.get("island") != null:
				cues = [["1","","wave"],["2","","buzz"],["3","","wing"],["4","","park"],["5","","bounce"],["6","B","camera"],["Z","A","roll"],["Space","RT","boost"],["","R3","binoculars"]]
			elif game.crossing.get("spectator") != null:
				cues = [["1","","roll start"],["2","","arch start"],["3","","dodge"],["4","","hat pass"],["5","","bounce"],["6","B","camera"],["Z","A","roll"],["W S","L stick","pitch"],["","R3","binoculars"]]
		Kit.prompts(self,Kit.pick(cues),at,k,false,true,_hint_a*m)
	# Over the hint while it shows, in its place once it has gone.
	at.y -= 30.0*k*smoothstep(0.0,1.0,_hint_a)
	# A note (F2, F3): in the hint's place, over the hint and the stop cue
	# while they show.
	var na := smoothstep(0.0,0.15,_note_age)*(1.0-smoothstep(NOTE_HOLD,NOTE_HOLD+0.4,_note_age))*m
	if na > 0.003 and not _note.is_empty():
		Kit.chip(self,[Kit.part(_note,Kit.MED,12.0,0.08,Kit.TOAST)],Vector2(at.x,size.y-50.0*k-30.0*k*(maxf(_note_row,smoothstep(0.0,1.0,_hint_a))+smoothstep(0.0,1.0,_stop_a))),k,24.0,12.0,20.0,false,na)
	if game.get("crossing") != null and hints_on():
		var challenge: String = game.crossing.needle.hint()
		if not challenge.is_empty():
			var row := at-Vector2(0,30.0*k*smoothstep(0.0,1.0,_stop_a))
			if na > 0.003 and not _note.is_empty():
				row.y = size.y-50.0*k-30.0*k*(1.0+maxf(_note_row,smoothstep(0.0,1.0,_hint_a))+smoothstep(0.0,1.0,_stop_a))
			Kit.chip(self,[Kit.part("THE NEEDLE",Kit.MED,12.0,0.2,Kit.TOAST),Kit.part(challenge,Kit.MED,12.0,0.08,Kit.CREAM,14.0)],row,k,24.0,12.0,20.0,false,m)
	var a := _stop_a*m
	if a <= 0.003: return
	var word := "STOPPED"
	var pairs := Kit.pick(STOPPED)
	if _stop_text.begins_with("backing"):
		word = "BACKING UP"
		pairs = Kit.pick(BACKING)
	elif not _stop_text.begins_with("stopped"):
		word = _stop_text.to_upper()
		pairs = []
	var parts := [Kit.part(word,Kit.MED,11.5,0.2,Kit.TOAST)]
	for pair: Array in pairs:
		parts.append(Kit.part(str(pair[0]),Kit.NUM,12.5,0.06,Kit.CREAM,18.0))
		parts.append(Kit.part(str(pair[1]),Kit.MED,12.0,0.08,Kit.PALE,6.0))
	Kit.chip(self,parts,at,k,24.0,12.0,20.0,false,a)

## Five feather strokes, half a second of charge apiece. Leave the corner
## clear when the plane is coasting and the charge has run out.
func _draw_charge(k: float) -> void:
	var a := _a*_menu_a
	if a <= 0.003: return
	var right := size.x-28.0*k
	var cells := cells_point()-global_position
	var cy := cells.y
	if _spd_a > 0.003:
		var speed_a := a*smoothstep(0.0,1.0,_spd_a)
		var speed := str(roundi(_kmh))
		var x := right-(39.0+158.0*_charge_a)*k
		Ink.number(self,speed,Vector2(x-Ink.width(speed,15.0*k),cy),15.0*k,Color(Kit.GOLD if _top else Ink.PAPER,speed_a))
		Ink.caption(self,"km/h",Vector2(x+5.0*k,cy+1.0*k),13.0,k,Color(Ink.PAPER,speed_a))
	if not _charge_on: return
	var ready := _meter >= 0.999 and not _hot
	var pulse := 0.5+0.5*sin(_clock*25.0)
	var ca := a*_charge_a
	if ca > 0.003:
		var state := 2 if _surge or _hot else 1
		draw_surge(self,cells-Vector2(64.0,0.0)*k,25.0*k,ca,state,1.05+0.12*pulse if _surge else 1.0)
		var colour := HOT if _hot else (SURGING if _surge else (Kit.GOLD if ready else Ink.HONEY))
		var lift := _rise/0.2
		for i in 5:
			var fill := clampf(_meter*5.0-i,0.0,1.0)
			var y := 1.2*sin(0.3+i*1.1)-1.8*lift*fill
			var at := cells+Vector2((i-2)*19.0,y)*k
			Ink.mark(self,"feather",at,25.5*k,Color(Ink.INK,0.96*ca))
			Ink.mark(self,"feather",at,19.5*k,Color(Ink.PAPER,0.32*ca))
			if fill > 0.001:
				var c := at-Vector2(8.0*(1.0-fill)*k,0.0)
				draw_set_transform(c,0.0,Vector2(fill,1.0))
				Ink.mark(self,"feather",Vector2.ZERO,19.5*k,Color(colour.lerp(KICK,lift),ca))
				draw_set_transform_matrix(Transform2D.IDENTITY)
		var spin := TAU*2.0*(1.0-pow(1.0-clampf(_roll_age/0.62,0.0,1.0),2.0)) if _hot else 0.0
		var breath := 1.0+0.08*(0.5+0.5*sin(_clock*3.4)) if ready else 1.0
		draw_roll(self,cells+Vector2(65.0,-1.0)*k,26.0*k,ca,2 if _hot else (1 if ready else 0),breath,spin)
	if not hints_on(): return
	var pad := Pad.using_pad()
	var at := Vector2(right,cy-44.0*k)
	var z_held := _hot and _roll_age < 0.5
	var z_a := maxf(_shown_for(_z_age),smoothstep(0.0,0.05,_roll_age)*(1.0-smoothstep(0.5,0.75,_roll_age)))*a
	var b_a := maxf(_shown_for(_b_age),_b_held)*a
	if z_a > 0.003:
		Kit.key_plate(self,"A" if pad else "Z","ROLL",at,k,z_held,z_a)
		at.y -= 28.0*k*smoothstep(0.0,1.0,z_a/maxf(a,0.001))
	if b_a > 0.003: Kit.key_plate(self,"X" if pad else "B","SURGE",at,k,_surge,b_a)

func _shown_for(age: float) -> float:
	return smoothstep(0.0,0.15,age)*(1.0-smoothstep(KEY_HOLD,KEY_HOLD+0.4,age))

# The corner drawings, including the coins in the air and the shop.
# Preserve the older icon sets for --glyphs=old and --glyphs=gilt.

## A glyph `d` across its 24-unit box about `c` (its texture's pad round the
## box is allowed for). Rasterised at `d`, or at `rest` when that is given (a
## mark that grows, breathes or turns: one texture, scaled). False if the
## drawing in force has no such glyph.
static func glyph(ci: CanvasItem, id: String, variant: String, c: Vector2, d: float, mod := Color.WHITE, rest := 0.0) -> bool:
	var px := maxf(roundf(rest if rest > 0.0 else d),6.0)
	var tex := Glyphs.texture(id,variant,px)
	if tex == null: return false
	if mod.a <= 0.003: return true
	var sz := Vector2(tex.get_size())
	var at := (c-sz*0.5).round()
	if rest > 0.0:
		sz *= d/px
		at = c-sz*0.5
	ci.draw_texture_rect(tex,Rect2(at,sz),false,mod)
	return true

## The money's coin, `d` across at `c`: the glyph set's `coin` (the chip's,
## and each coin in the air: coin_flight.gd). `flash` 0..1 lights it as a coin
## lands. `rest` is its size at rest when `d` is a size in motion.
static func draw_coin(ci: CanvasItem, c: Vector2, d: float, a := 1.0, flash := 0.0, rest := 0.0) -> void:
	var r := d*0.5
	if flash > 0.003:
		for i in 3: ci.draw_circle(c,r+d*0.1*(i+1),Color(1.0,0.84,0.42,0.22*flash*a),true,-1.0,true)
	if Glyphs.mode() == "tint":
		Ink.mark(ci,"coin",c,d*(1.0+0.13*flash),Color(1,1,1,a))
		if flash > 0.003: Ink.mark(ci,"star",c-Vector2(0.32,0.34)*d,d*0.63,Color(1,1,1,a*flash))
		return
	if Glyphs.mode() != "old":
		# Its shadow on the plate (and on a bright sky), then the coin.
		ci.draw_circle(c+Vector2(0.0,d*0.05),r*0.82,Color(Kit.NIGHT,0.5*a),true,-1.0,true)
		glyph(ci,"coin","icon",c,d,Color(1,1,1,a),rest)
		if flash > 0.003: glyph(ci,"coin","lit",c,d,Color(1,1,1,a*flash),rest)
		return
	ci.draw_circle(c+Vector2(0.0,d*0.05),r*0.92,Color(Kit.NIGHT,0.5*a),true,-1.0,true)
	ci.draw_circle(c,r*0.9,Color(Color("b9812a").lerp(Kit.GOLD,flash*0.5),a),true,-1.0,true)
	ci.draw_circle(c,r*0.68,Color(Kit.GOLD.lerp(KICK,flash),a),true,-1.0,true)
	ci.draw_arc(c,r*0.5,PI*1.05,PI*1.6,8,Color(KICK,0.8*a),maxf(d*0.07,1.0),true)

## The finds' mark, `d` across at `c`: the `relic` glyph. `gleam` 0..1
## lights it as a find is made.
static func draw_finds_mark(ci: CanvasItem, c: Vector2, d: float, a := 1.0, gleam := 0.0) -> void:
	if Glyphs.mode() == "tint":
		Ink.mark(ci,"relic",c,d*(1.0+0.25*gleam),Color(1,1,1,a))
		if gleam > 0.003: Ink.mark(ci,"star",c-Vector2(0.44,0.5)*d,d*0.7,Color(1,1,1,gleam*a))
		return
	glyph(ci,"relic","icon",c,d,Color(1,1,1,a))
	if gleam > 0.003: glyph(ci,"relic","lit",c,d,Color(1,1,1,a*gleam))

## A stroked path on the mock-up's 16-unit box, `d` across about `c`, round
## at its ends and corners.
static func _stroke(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, d: float, col: Color, width := 1.9) -> void:
	var u := d/16.0
	var w := maxf(width*u,1.0)
	var at := PackedVector2Array()
	for p in pts: at.append(c+(p-Vector2(8.0,8.0))*u)
	ci.draw_polyline(at,col,w,true)
	for p in at: ci.draw_circle(p,w*0.5,col,true,-1.0,true)

## A charge mark's three states as one glyph: 0 unlit (the bone ground,
## faint), 1 lit (its own colour), 2 hot (lit up).
static func _state_glyph(ci: CanvasItem, id: String, c: Vector2, d: float, a: float, state: int, rest: float) -> void:
	if Glyphs.mode() == "tint":
		Ink.mark(ci,id,c,d,Color(1,1,1,a) if state > 0 else Color(0.9,0.85,0.72,0.65*a))
		return
	if state <= 0: glyph(ci,id,"bone",c,d,Color(1,1,1,MARK_UNLIT_A*a),rest)
	else: glyph(ci,id,"lit" if state >= 2 else "icon",c,d,Color(1,1,1,a),rest)

## A charge mark's colour in the lane's plain drawing.
static func _state_col(a: float, state: int) -> Color:
	if state <= 0: return Color(Kit.CREAM,MARK_OFF_A*a)
	return Color(HOT if state >= 2 else Kit.GOLD,a)

## The surge's mark, `d` across at `c`, grown `grow`: the glyph set's `surge`
## (the swirl), or with `plain` the mock-up's chevrons (the charge plate's
## small mark). `state` 0 no charge, 1 charge to hold a surge on, 2 surging
## or hot.
static func draw_surge(ci: CanvasItem, c: Vector2, d: float, a := 1.0, state := 1, grow := 1.0, plain := false) -> void:
	if a <= 0.003: return
	if Glyphs.mode() != "old" and not plain:
		_state_glyph(ci,"surge",c,d*grow,a,state,d)
		return
	var col := _state_col(a,state)
	_stroke(ci,PackedVector2Array([Vector2(3,3),Vector2(8,8),Vector2(3,13)]),c,d*grow,col)
	_stroke(ci,PackedVector2Array([Vector2(8,3),Vector2(13,8),Vector2(8,13)]),c,d*grow,col)

## The roll mark, `d` across at `c`, grown `grow` and turned `spin` radians:
## the glyph set's `roll`, the same glyph as the chain HUD's ROLL notice
## (near_miss_hud_plate.gd `_paint_ready`). `state` 0 not ready, 1 ready (a
## full meter), 2 hot (the surge roll); lit, it has a little light under it.
## With `plain`, the mock-up's round arrow (the charge plate's small mark).
static func draw_roll(ci: CanvasItem, c: Vector2, d: float, a := 1.0, state := 1, grow := 1.0, spin := 0.0, plain := false) -> void:
	if a <= 0.003: return
	var across := d*grow
	ci.draw_set_transform(c,spin,Vector2.ONE)
	if Glyphs.mode() != "old" and not plain:
		if state > 0:
			for i in 3: ci.draw_circle(Vector2.ZERO,across*(0.42+0.07*(i+1)),Color(1.0,0.84,0.42,0.09*a),true,-1.0,true)
		_state_glyph(ci,"roll",Vector2.ZERO,across,a,state,d)
	else:
		var col := _state_col(a,state)
		var u := across/16.0
		var w := maxf(1.9*u,1.0)
		if state > 0: ci.draw_arc(Vector2.ZERO,5.0*u,deg_to_rad(-30.2),deg_to_rad(-360.0),24,Color(1.0,0.84,0.42,0.3*col.a),w*2.6,true)
		ci.draw_arc(Vector2.ZERO,5.0*u,deg_to_rad(-30.2),deg_to_rad(-360.0),24,col,w,true)
		ci.draw_circle(Vector2(5.0*u,0.0),w*0.5,col,true,-1.0,true)
		_stroke(ci,PackedVector2Array([Vector2(12.9,2.1),Vector2(12.6,5.8),Vector2(9.0,5.3)]),Vector2.ZERO,across,col)
	ci.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
