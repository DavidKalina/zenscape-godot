extends Control
## One request at a time, with the same pin and bearings as the chart.
const Chart = preload("res://scripts/endless/ui/isle_invitations.gd")
const Runs = preload("res://scripts/endless/isle_runs.gd")
const SkyLine = preload("res://scripts/endless/sky_line.gd")
const Kit = preload("res://scripts/endless/ui/ui_kit.gd")
const Hud = preload("res://scripts/endless/ui/flight_hud.gd")
const Pad = preload("res://scripts/pad.gd")
const TOTAL := [1,4,1,3,2,2]

var _index := -1
var _done := 0
var _action := ""
var _bearing := ""
var _intro := 10.0
var _fade := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func step(dt: float, park: Node, hidden: bool) -> void:
	if hidden or not Hud.hints_on():
		hide()
		_fade = 0.0
		return
	var game: Node = park.game
	var air: Runs = park.air
	var p: Vector3 = game.plane.position
	var at := Vector2(p.x,p.z)
	var flying: bool = game.hand_landing.flying()
	if flying: _intro -= dt
	var i := air.route
	if i < 0: i = air.recent
	if i < 0:
		var nearest := 820.0
		for j in Chart.ITEMS.size():
			if (j == Runs.BALLOON or Chart.ITEMS[j].has("basket")) and game.sky_line == null: continue
			if j == Runs.BEACH and game.coast.pier == null: continue
			var off: Vector2 = Chart.ITEMS[j].at-at
			var dist := off.length()
			if j < 3 and park.photographers[j].photo and dist < 950: dist = 0
			elif j == 1 and park.watcher.done > 0: dist = 0
			elif not flying or (dist > 250 and off.dot(Vector2(game.plane.velocity.x,game.plane.velocity.z)) < 0):
				continue
			if dist < nearest:
				nearest = dist
				i = j
	var active := i >= 0 or (flying and _intro > 0.0)
	_fade = move_toward(_fade,1.0 if active else 0.0,dt*5)
	visible = _fade > 0.0
	if not visible: return
	if active:
		_index = i
		_done = 0
		_bearing = ""
		if i >= 0: _describe(park,at)
	queue_redraw()

func _describe(park: Node, at: Vector2) -> void:
	var air: Runs = park.air
	var i := _index
	var roll := "A" if Pad.using_pad() else "Z"
	var point: Vector2 = Chart.ITEMS[i].at
	_bearing = Chart._bearing(point-at)
	if i < 3:
		var who: Node = park.photographers[i]
		_done = who.done
		if who.photo:
			_done = TOTAL[i]
			_action = "Land and stop within 90 m for your photo."
			_bearing = Chart._bearing(Vector2(who.home.x,who.home.z)-at)
			return
	elif i == air.recent:
		_action = air.notice
		if air.completed: _done = TOTAL[i]
		_bearing = ""
		return
	elif i == air.route:
		_done = air.done
	if Chart.ITEMS[i].has("moves"):
		var m: Dictionary = Chart.ITEMS[i].moves[_done]
		_action = m.hint
		_bearing = Chart._bearing(Vector2(m.at.x,m.at.z)-at)
		if m.kind == "roll":
			_action += "  ·  "+roll
			_bearing = ""
		return
	match i:
		0: _action = "Fly through the gate or roll over the fort  ·  "+roll
		1:
			if _done < 3:
				_action = "Fly north through gate %d of 3." % (_done+1)
				var gate: Vector3 = park._gates[_done].origin
				_bearing = Chart._bearing(Vector2(gate.x,gate.z)-at)
			else:
				_action = "Finish with a barrel roll  ·  "+roll
				_bearing = ""
		2: _action = "Roll by the campfire  ·  "+roll
		Runs.BALLOON:
			if _done == 0:
				_action = "Fly west. Bounce off the balloon’s crown."
			elif _done == 1:
				_action = "Straight through the koi, mouth to tail."
				_bearing = Chart._bearing(Vector2(SkyLine.FISH.x,SkyLine.FISH.z)-at) if at.x > SkyLine.FISH.x else ""
			else:
				_action = "Ease down through the rock arch."
				_bearing = Chart._bearing(Vector2(SkyLine.ARCH.x,SkyLine.ARCH.z)-at)
		Runs.BRIDGE:
			if _done == 0: _action = "Fly north under the bridge, then the arch."
			else:
				_action = "Now through the arch."
				_bearing = Chart._bearing(Vector2(Runs.SPLIT.x,Runs.SPLIT.z)-at)
		Runs.BEACH:
			if _done == 0: _action = "Under the pier flags, then roll  ·  "+roll
			else:
				_action = "Roll now  ·  "+roll
				_bearing = ""

func _draw() -> void:
	var k := Kit.scale_of(size)
	var a := _fade
	var map := "VIEW   MAP" if Pad.using_pad() else "M   MAP"
	var top := Vector2(size.x*0.5, (18+8*a)*k)
	if _index < 0:
		Kit.plate(self,Rect2(top-Vector2(188,0)*k,Vector2(376,34)*k),k,false,a)
		Kit.text(self,Kit.NUM,map,top+Vector2(-170,17)*k,14,k,0.03,Kit.GOLD,0,a)
		Kit.text(self,Kit.MED,"Spectator requests on the map",top+Vector2(-78,17)*k,14,k,0,Kit.CREAM,0,a)
		return
	var origin := top-Vector2(216,0)*k
	Kit.plate(self,Rect2(origin,Vector2(432,65)*k),k,false,a)
	Chart.number(self,origin+Vector2(26,31)*k,_index,k,true,a)
	var label := str(Chart.ITEMS[_index].who).to_upper()
	Kit.text(self,Kit.MED,label,origin+Vector2(51,18)*k,13,k,0.12,Kit.GOLD,0,a)
	Kit.text(self,Kit.NUM,_bearing,origin+Vector2(320,18)*k,14,k,0.03,Kit.PALE,1,a)
	Kit.text(self,Kit.NUM,map,origin+Vector2(412,18)*k,13,k,0.04,Kit.CREAM,1,a)
	Kit.text(self,Kit.MED,_action,origin+Vector2(51,43)*k,17,k,0,Kit.CREAM,0,a)
	var total: int = TOTAL[_index] if _index < TOTAL.size() else Chart.ITEMS[_index].moves.size()
	for i in total:
		var filled := i < _done
		var start := origin+Vector2(51+354.0*i/total,60)*k
		draw_rect(Rect2(start,Vector2(354.0/total-4,2.5)*k),Color(Kit.GOLD,a*(1.0 if filled else 0.22)))
