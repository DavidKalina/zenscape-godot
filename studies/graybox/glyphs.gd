extends "res://scripts/endless/park_people_cue.gd"
## One thought at a time. Three arches are a set, and the two tricks
## alternate in a single spot so they don't read as a sequence.
var count := 0
var backwards := false
var upper_done := false

func prompt(info: Dictionary) -> void:
	count = info.done
	dipping = false
	var sequence: Array[String] = []
	match info.glyph:
		"arch","weave","ruin_weave": sequence.resize(3)
		"flyby","grass","water","knife","gallery": sequence.resize(2)
		_: sequence.resize(1)
	sequence.fill(info.glyph)
	speak(sequence)

func _draw() -> void:
	var t := age-0.12
	var enter := smoothstep(0.0,0.18,t)
	var leave := smoothstep(DURATION-0.30,DURATION,age)
	modulate.a = enter*(1.0-leave)
	var zoom := Vector2.ONE*(0.83+0.17*enter+0.06*sin(PI*enter)-0.16*leave)
	draw_set_transform(Vector2(0,3),0,zoom)
	draw_colored_polygon(_outline,Color(0.07,0.08,0.12,0.32))
	draw_set_transform(Vector2.ZERO,0,zoom)
	draw_colored_polygon(_outline,PAPER)
	draw_polyline(_outline,INK,3.0,true)
	match words[0]:
		"arch":
			for i in 3:
				var at := Vector2(64*(i-1),0)
				var beat := smoothstep(0,0.16,t-0.09*i)
				if beat <= 0.0: continue
				Ink.mark(self,"arch",at,56*beat,Color(1,1,1,0.33 if i<count else 1.0))
				if i < count:
					var tick := PackedVector2Array([at+Vector2(-12,2),at+Vector2(-3,12),at+Vector2(14,-10)])
					draw_polyline(tick,PAPER,11,true)
					draw_polyline(tick,Color("177161"),6,true)
		"flyby": _flyby(t)
		"knife": _knife(t)
		"gallery": _gallery()
		"weave": _weave()
		"ruin_weave": _ruin_weave(t,zoom)
		"grass","water": _skim(t,words[0] == "water")
		"roll":
			if t < 1.24:
				draw_set_transform(Vector2.ZERO,TAU*smoothstep(0.2,1.04,t),zoom)
				Ink.mark(self,"roll",Vector2.ZERO,58)
			else:
				Ink.mark(self,"loop",Vector2.ZERO,58)

func _front(at: Vector2, angle: float, span: float) -> void:
	var wing := Vector2.RIGHT.rotated(angle)*span*0.5
	var up := Vector2.UP.rotated(angle)*5
	draw_line(at-wing,at+wing,INK,5,true)
	draw_line(at,at+up*1.9,INK,4,true)
	draw_circle(at,7,INK,true,-1,true)
	draw_circle(at,4,Ink.RED,true,-1,true)

func _gallery() -> void:
	for i in 2:
		var y := 27-29*i
		var arch := PackedVector2Array([Vector2(-22,y),Vector2(-22,y-13),Vector2(-16,y-21),
			Vector2(0,y-26),Vector2(16,y-21),Vector2(22,y-13),Vector2(22,y)])
		draw_polyline(arch,INK,5,true)
		var at := Vector2(0,y-11)
		if count > 0 and upper_done == (i==1):
			draw_polyline(PackedVector2Array([at+Vector2(-9,0),at+Vector2(-2,6),at+Vector2(10,-6)]),Color("177161"),5,true)
		else:
			_front(at,0,29)
	draw_line(Vector2(-26,-1),Vector2(26,-1),INK,4,true)

func _ruin_weave(t: float, zoom: Vector2) -> void:
	for i in 3:
		var at := Vector2(65*(i-1),0)
		draw_set_transform(at*zoom,0,zoom)
		if i < count:
			draw_polyline(PackedVector2Array([Vector2(-15,0),Vector2(-4,11),Vector2(16,-10)]),Color("177161"),7,true)
			continue
		match 2-i if backwards else i:
			0: Ink.mark(self,"arch",Vector2.ZERO,56)
			1:
				var step := PackedVector2Array([Vector2(-26,23),Vector2(-26,-23),Vector2(-18,-23),
					Vector2(-18,-4),Vector2(-13,-4),Vector2(-13,11),Vector2(-8,11),Vector2(-8,23),Vector2(-26,23)])
				draw_colored_polygon(step,Color("ae9271"))
				draw_polyline(step,INK,3,true)
				_front(Vector2(8,-2),0,35)
				draw_line(Vector2(-10,-9),Vector2(-13,-16),Ink.RED,3,true)
				draw_line(Vector2(-6,-9),Vector2(-4,-15),Ink.RED,3,true)
			2:
				draw_set_transform(at*zoom,0,zoom*0.76)
				_knife(t*1.3)

func _weave() -> void:
	for i in 3:
		var x := 65.0*(i-1)
		for side in [-1,1]:
			if i==1 and side==1: continue
			var a := Vector2(x+side*21,0)
			draw_line(a+Vector2.UP*21,a+Vector2.DOWN*21,INK,10,true)
			draw_line(a+Vector2.UP*18,a+Vector2.DOWN*17,Ink.RED if i==1 else Color("158c83"),5,true)
		if i < count:
			var c := Vector2(x,0)
			draw_polyline(PackedVector2Array([c+Vector2(-10,0),c+Vector2(-3,8),c+Vector2(11,-8)]),Color("177161"),6,true)
		else:
			_front(Vector2(x,0),0,29)

func swoop(dt: float, low: bool) -> void:
	dipping = low
	# Repeat the little dive until the pilot starts a pass.
	if age >= 2.42: age -= 2.0
	step(dt,false)
