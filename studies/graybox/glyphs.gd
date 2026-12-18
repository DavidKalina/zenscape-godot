extends "res://scripts/endless/park_people_cue.gd"
## One thought at a time. Three arches are a set, and the two tricks
## alternate in a single spot so they don't read as a sequence.
const Ink = preload("res://scripts/endless/ui/flight_ink.gd")
const Skim = preload("res://studies/graybox/skim.gd")
var count := 0
var backwards := false
var upper_done := false
var dipping := false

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

func _knife(t: float) -> void:
	var bank := smoothstep(0.16,0.94,t)
	var half := lerpf(48,24,bank)
	for side in [-1,1]:
		var x: float = side*half
		draw_line(Vector2(x,-25),Vector2(x,25),INK,9,true)
		draw_line(Vector2(x,-23),Vector2(x,23),Color("ae9271"),4,true)
	var wing := Vector2.RIGHT.rotated(PI*0.5*bank)
	var up := wing.orthogonal()
	for side in [-1,1]:
		var strut := wing*18.0*float(side)
		draw_line(strut-up*6,strut+up*8,INK,3,true)
	draw_line(-wing*28+up*8,wing*28+up*8,INK,5,true)
	draw_line(-wing*25-up*6,wing*25-up*6,INK,5,true)
	draw_circle(Vector2.ZERO,9,INK,true,-1,true)
	draw_circle(Vector2.ZERO,6,Ink.RED,true,-1,true)
	draw_circle(Vector2.ZERO,3,Ink.HONEY,true,-1,true)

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

func _flyby(t: float) -> void:
	# A waving spectator ducks as the plane passes just over their cap.
	var x := lerpf(-43,43,smoothstep(0.03,1.04,fmod(t,1.2)))
	var dip := 6.0*(1.0-smoothstep(2,23,absf(x)))
	var head := Vector2(0,3+dip)
	draw_line(Vector2(-25,27),Vector2(24,27),INK,4,true)
	draw_line(head,Vector2(0,24),INK,13,true)
	draw_line(head,Vector2(0,24),Color("ef6331"),8,true)
	draw_line(head+Vector2(0,11),head+Vector2(-17,1),INK,4,true)
	draw_line(head+Vector2(0,11),head+Vector2(16,-2),INK,4,true)
	draw_circle(head,8,INK,true,-1,true)
	draw_circle(head,5,Color("fbbb36"),true,-1,true)
	_plane(Vector2(x,-16))

func swoop(dt: float, low: bool) -> void:
	dipping = low
	# Repeat the little dive until the pilot starts a pass.
	if age >= 2.42: age -= 2.0
	step(dt,false)

func _skim(t: float, sea: bool) -> void:
	var accent := Color("126493") if sea else Color("167752")
	var arc := smoothstep(0.2,1.6,t)*2.0-1.0
	if dipping: arc = 0.0
	var p := Vector2(-31+arc*13,-1-11*arc*arc)
	_plane(p,-0.45*arc)
	if sea:
		var wave := PackedVector2Array()
		for i in 29:
			wave.append(Vector2(-61+2*i,12+2.5*cos(TAU*(i/10.0+t))))
		draw_polyline(wave,accent,4,true)
		draw_polyline(Transform2D(0,Vector2(0,8))*wave,Color("209db7"),3,true)
	else:
		for i in range(-2,3):
			var root := Vector2(-33+11*i,20)
			draw_line(root,root+Vector2(-5,-8),accent,3.5,true)
			draw_line(root,root+Vector2(2,-10),accent,3.5,true)
		draw_line(Vector2(-61,21),Vector2(-5,21),INK,3,true)
	var label := "%.1f m" % Skim.GAP
	Ink.caption(self,label,Vector2(31-Ink.width(label,22)/2,0),27,1,accent if dipping else INK,0)

func _plane(p: Vector2, tilt := 0.0) -> void:
	var xf := Transform2D(tilt,p)
	draw_line(xf*Vector2(-25,2),xf*Vector2(-14,2),Color("267777"),2,true)
	draw_line(xf*Vector2(-21,-3),xf*Vector2(-12,-3),Color("267777"),2,true)
	var hull := xf*PackedVector2Array([Vector2(-12,-6),Vector2(-6,-2),Vector2(13,-2),Vector2(10,4),Vector2(-10,2)])
	draw_colored_polygon(hull,Color("ed5933"))
	hull.append(hull[0])
	draw_polyline(hull,INK,2.7,true)
	draw_line(xf*Vector2(0,-7),xf*Vector2(6,6),INK,4,true)
	draw_line(xf*Vector2(15,-6),xf*Vector2(15,7),INK,2.4,true)
