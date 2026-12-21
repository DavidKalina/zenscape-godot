extends Control
## An inset request along the lower edge. The symbols arrive in
## reading order, then leave together. No world-space or screen-edge pins.
const Ink = preload("res://scripts/endless/ui/flight_ink.gd")
const STRIP = preload("res://assets/ui/park_glyphs.svg")
const GLYPHS := ["bounce","koi","arch","bridge","pier","roll","fort","land","camera","under","over","posts"]
const INK := Color("202936")
const PAPER := Color("fff3d5")
const DURATION := 2.8
const STEP := 0.16

var dipping := false
var gap := preload("res://scripts/endless/skim_pass.gd").GAP
var words: Array[String] = []
var age := 0.0
var _leaving := false
var _outline := PackedVector2Array()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func speak(sequence: Array[String]) -> void:
	words = sequence
	age = 0.0
	_leaving = false
	_shape()
	hide()

# Retract before the first delayed shot, even on a late approach.
func step(dt: float, leaving: bool) -> void:
	if leaving and not _leaving:
		_leaving = true
		age = maxf(age,DURATION-0.30) if visible else DURATION
	age += dt
	visible = not words.is_empty() and age > 0.12 and age < DURATION
	if visible: queue_redraw()

func layout(circle: TextureRect) -> void:
	position = circle.position+circle.size*Vector2(0.5,0.745)
	scale = Vector2.ONE*circle.size.y/260.0

func _shape() -> void:
	var wide := words.size() == 1 and words[0] in ["flyby","grass","water","knife","near","low_arch","freestyle","crooked","wings","drift","avenue","weave"]
	var half := 75.0 if wide else 41.0+34.0*(words.size()-1)
	_outline = PackedVector2Array([Vector2(-half+36,-37)])
	_curve(Vector2(-half+25,-37),Vector2(half-25,-39),Vector2(half-36,-37))
	_curve(Vector2(half+13,-36),Vector2(half+13,36),Vector2(half-36,37))
	_curve(Vector2(half-25,39),Vector2(-half+25,37),Vector2(-half+36,37))
	_curve(Vector2(-half-13,36),Vector2(-half-13,-36),_outline[0])

func _curve(a: Vector2, b: Vector2, to: Vector2) -> void:
	var start := _outline[-1]
	for i in range(1,13):
		_outline.append(start.bezier_interpolate(a,b,to,float(i)/12.0))

func _draw() -> void:
	var t := age-0.12
	var enter := smoothstep(0.0,0.18,t)
	var leave := smoothstep(DURATION-0.30,DURATION,age)
	var zoom := 0.82+0.18*enter+0.07*sin(PI*enter)-0.16*leave
	modulate.a = enter*(1.0-leave)
	var anchor := Vector2(0,6.0*(1.0-enter)+1.3*sin(t*3.5))
	draw_set_transform(anchor+Vector2(0,3),0,Vector2.ONE*zoom)
	draw_colored_polygon(_outline,Color(0.07,0.08,0.12,0.32))
	draw_set_transform(anchor,0,Vector2.ONE*zoom)
	draw_colored_polygon(_outline,PAPER)
	draw_polyline(_outline,INK,3.0,true)
	if words.size() == 1:
		match words[0]:
			"crooked": _crooked(t)
			"wings": _wings(t)
			"drift": _skim(t,false,true)
			"avenue": _avenue(t)
			"weave": _spruce_weave(t)
			"low_arch":
				Ink.mark(self,"arch",Vector2(-32,0),54)
				var height := "%d m" % roundi(gap)
				Ink.caption(self,height,Vector2(29-Ink.width(height,21)*0.5,8),26,1,INK,0)
				var arrow := Vector2(28,-16+3*sin(t*7))
				draw_polyline(PackedVector2Array([arrow+Vector2(-9,-4),arrow+Vector2.DOWN*3,arrow+Vector2(9,-4)]),Ink.RED,5,true)
			"freestyle":
				var label := "Show off!"
				Ink.caption(self,label,Vector2(-Ink.width(label,21)*0.5,9),26,1,INK,0)
				for i in 3:
					Ink.mark(self,"star",Vector2((i-1)*22,-14),18+5*sin(8*t-i))
			"knife": _knife(t)
			"near": _near_miss(t)
			"flyby": _flyby(t)
			"grass","water": _skim(t,words[0] == "water")
	var unit := float(STRIP.get_height())
	for i in words.size():
		var local := t-STEP*i
		var beat := smoothstep(0.0,0.2,local)
		if beat <= 0.0: break
		var at := Vector2(68.0*(i-(words.size()-1)*0.5),0)
		var glyph := GLYPHS.find(words[i])
		if glyph < 0: continue
		if i > 0:
			draw_set_transform(anchor,0,Vector2.ONE*zoom)
			var tip := at-Vector2(34,0)
			draw_polyline(PackedVector2Array([tip+Vector2(-4,-6),tip+Vector2(2,0),tip+Vector2(-4,6)]),Color(INK,beat),3.2,true)
		var turn := TAU*smoothstep(0.28,1.22,local) if words[i]=="roll" else 0.0
		var r := 28.0*(beat+0.22*sin(beat*PI))
		draw_set_transform(anchor+at*zoom,turn,Vector2.ONE*zoom)
		var src := Rect2(glyph*unit,0,unit,unit)
		draw_texture_rect_region(STRIP,Rect2(-Vector2.ONE*r,Vector2.ONE*2.0*r),src,Color(1,1,1,beat))

func _crooked(t: float) -> void:
	var x := lerpf(-46,48,smoothstep(0.0,1.35,fmod(t,1.5)))
	for i in 3:
		var pos := Vector2(40*(i-1),0)
		var arch := Transform2D(0.32 if i == 1 else -0.32,pos)
		var path := arch*PackedVector2Array([Vector2(-13,21),Vector2(-13,-8),
			Vector2(-9,-16),Vector2(0,-23),Vector2(9,-16),Vector2(13,-8),Vector2(13,21)])
		draw_polyline(path,INK,8,true)
		draw_polyline(path,Ink.HONEY if x >= pos.x else Color("ae9271"),4,true)
	_plane(Vector2(x,4))

func _wings(t: float) -> void:
	var x := lerpf(-43,46,smoothstep(0.0,1.15,fmod(t,1.35)))
	for i in 2:
		var center := Vector2(-31+62*i,20)
		for sign_x in [-1,1]:
			var dx: int = sign_x*16
			var crest := center+Vector2(dx,-44+17*i)
			var spire := PackedVector2Array([center+Vector2(dx*0.65,0),crest,
				crest+Vector2(6*sign_x,4),center+Vector2(dx*1.65,0)])
			draw_colored_polygon(spire,Color("657388"))
			draw_polyline(spire,INK,3,true)
	draw_line(Vector2(-58,23),Vector2(58,23),Color("209db7"),4,true)
	_plane(Vector2(x,-3+x*0.24),0.23)

func _spruce(foot: Vector2, tall: float) -> void:
	for j in 2:
		var y := foot.y-tall*(0.16+0.36*j)
		var half := tall*(0.30-0.09*j)
		var bough := PackedVector2Array([Vector2(foot.x-half,y),Vector2(foot.x,y-tall*0.50),Vector2(foot.x+half,y)])
		draw_colored_polygon(bough,Color("167752"))
		bough.append(bough[0])
		draw_polyline(bough,INK,2.6,true)
	draw_line(foot,foot-Vector2(0,tall*0.16),INK,3.4,true)

# Low between two rows, the near row in front of the plane.
func _avenue(t: float) -> void:
	for i in 4: _spruce(Vector2(-45+30*i,8),27)
	_plane(Vector2(lerpf(-48,48,smoothstep(0.0,1.35,fmod(t,1.5))),8))
	for i in 3: _spruce(Vector2(-30+30*i,29),25)

# Over one, under the next, seen from above.
func _spruce_weave(t: float) -> void:
	var path := PackedVector2Array()
	for i in 45: path.append(Vector2(-58+i*2.64,-15*cos(PI*(i*2.64-13)/30.0)))
	draw_polyline(path,Color(INK,0.35),3,true)
	for i in 4: _spruce(Vector2(-45+30*i,22 if i%2 == 0 else 2),24)
	var u := 44.0*smoothstep(0.0,1.7,fmod(t,1.9))
	var at := int(minf(u,43.0))
	_plane(path[at].lerp(path[at+1],u-at),(path[at+1]-path[at]).angle()*0.6)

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

func _near_miss(t: float) -> void:
	var rock := PackedVector2Array([Vector2(-28,25),Vector2(-12,14),Vector2(-5,1),
		Vector2(4,1),Vector2(13,18),Vector2(26,25)])
	draw_colored_polygon(rock,Color("ae9271"))
	draw_polyline(rock,INK,3.5,true)
	draw_line(rock[0],rock[-1],INK,3.5,true)
	var x := lerpf(-42,42,smoothstep(0.03,1.04,fmod(t,1.2)))
	_plane(Vector2(x,-11-0.006*x*x),-0.012*x)
	if absf(x) < 18:
		for i in 3:
			var ray := Vector2.UP.rotated((i-1)*0.65)
			draw_line(Vector2(0,-12)+ray*11,Vector2(0,-12)+ray*18,Ink.RED,3,true)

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

func _skim(t: float, sea: bool, drift := false) -> void:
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
	if drift:
		var length := preload("res://scripts/endless/world/nahanni/south_play.gd").LENGTH
		var high := "<%d m" % roundi(gap)
		var run := "%d m" % roundi(length)
		Ink.caption(self,high,Vector2(30-Ink.width(high,19)/2,-5),23,1,INK,0)
		Ink.caption(self,run,Vector2(30-Ink.width(run,19)/2,19),23,1,accent,0)
		return
	var label := "%.1f m" % gap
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
