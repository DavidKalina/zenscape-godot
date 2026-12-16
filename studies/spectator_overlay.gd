extends Control
const Glyphs = preload("res://scripts/endless/near_glyphs.gd")
const INK := Color("16181d")
const GOLD := Color("ffd36b")
var controls := true
var at: Vector2
var glyph: String
var t: float
var held: bool
var wide: bool
var shout_at: Vector2
var shout_size := 0.0
var shout_age := -1.0

# Keep a call attached to its speaker even when the lens looks past the plane.
func signal_world(camera: Camera3D, speaker: Node3D, request: String, age: float, far_view: bool, zoom: bool) -> void:
	var head: Node3D = speaker.visitor.head
	var top := head.to_global(Vector3(0,39,0))
	var greeting: bool = zoom and speaker.salute_time >= 0.0
	visible = (greeting or not request.is_empty()) and not camera.is_position_behind(top)
	if not visible: return
	var point := camera.unproject_position(top)
	update_view(point+Vector2.DOWN*size.y*0.033,request,minf(age,2.0) if not request.is_empty() else 0.0,false,far_view)
	var face := camera.unproject_position(head.global_position)
	var radius := point.distance_to(face)
	var k := clampf(size.y/800.0,0.6,2.2)
	shout(face,clampf(radius,7*k,42*k),speaker.salute_time if greeting else age-0.36)

func shout(point: Vector2, radius: float, age: float) -> void:
	shout_at = point
	shout_size = radius
	shout_age = age
	queue_redraw()

func _rays() -> void:
	# Two short pulses. Fan the strokes upward from one side of the face.
	var beat := shout_age - (0.48 if shout_age>0.48 else 0.0)
	var power := smoothstep(0.0,0.09,beat)*(1.0-smoothstep(0.24,0.47,beat))
	if shout_size*power < 1.5: return
	if not Rect2(Vector2.ZERO,size).grow(shout_size*2.5).has_point(shout_at): return
	for i in 3:
		var axis := Vector2.from_angle(PI-0.17+0.44*i)
		var across := axis.orthogonal()
		var start := shout_at+axis*shout_size*(0.91+0.52*beat)
		var length := shout_size*power*(1.0 if i==1 else 0.68)
		var tip := start+axis*length
		var half_width := across*shout_size*0.14*power
		var ray := PackedVector2Array([start,tip-half_width,tip+half_width,start])
		draw_polyline(ray,Color(0.23,0.12,0.04,0.80*power),maxf(1.45,shout_size*0.135),true)
		# A single triangle needs no polygon triangulation as its tip tapers away.
		var fill := Color("fff1b4") if i==1 else GOLD
		draw_primitive(ray.slice(0,3),PackedColorArray([fill]),PackedVector2Array())

func update_view(point: Vector2, id: String, elapsed: float, freeze: bool, far_view: bool) -> void:
	at = point
	shout_age = -1.0
	glyph = id
	t = elapsed
	held = freeze
	wide = far_view
	queue_redraw()

func _draw() -> void:
	_rays()
	var k := clampf(minf(size.y/800.0,size.x/1024.0),0.6,2.2)
	var pop := smoothstep(0.42,0.66,t)*(1.0-smoothstep(2.99,3.23,t))
	if pop > 0.04:
		var radius := 37.0*k*(0.78 if wide else 1.0)
		var c := at-Vector2(0,radius+size.y*(0.053+0.005*sin(t*5.0)))
		var r := radius*pop*(1.0+0.12*exp(-pow((t-0.67)*13.0,2.0)))
		draw_circle(c+Vector2(0,4*k),r,Color(0,0,0,0.24),true,-1,true)
		draw_colored_polygon(PackedVector2Array([c+Vector2(-0.3,0.85)*r,c+Vector2(0,1.22)*r,c+Vector2(0.3,0.85)*r]),INK)
		draw_circle(c,r,INK,true,-1,true)
		draw_arc(c,r*0.92,0,TAU,72,GOLD,1.6*k,true)
		var tex := Glyphs.texture(glyph,"icon",96)
		draw_texture_rect(tex,Rect2(c-Vector2.ONE*r*0.86,Vector2.ONE*r*1.72),false)
	var joy := smoothstep(4.93,5.13,t)*(1.0-smoothstep(6.05,6.43,t))
	if joy > 0.12:
		var age := t-4.93
		var c := at-Vector2(0,k*(48+age*34))
		var r := k*joy*(19+5*exp(-pow((age-0.2)*10,2)))
		for j in 6:
			draw_circle(c,r*(1.1+j*0.24),Color(1,0.59,0.06,0.06*joy))
		var heart := PackedVector2Array()
		for i in 24:
			var a := TAU*i/24.0
			heart.append(c+r*Vector2(pow(sin(a),3.0),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))/16.0))
		draw_colored_polygon(heart,GOLD)
		for i in 7:
			var p := c+Vector2.from_angle(i*TAU/7.0)*k*(22+36*age)
			var d := 5*k*joy*maxf(0,sin(age*5.0-i*0.35))
			if d>0.6:
				draw_colored_polygon(PackedVector2Array([p+Vector2.UP*d*1.5,p+Vector2.RIGHT*d*0.7,p+Vector2.DOWN*d*1.5,p+Vector2.LEFT*d*0.7]),Color("fff5c0"))
	if controls:
		var font := ThemeDB.fallback_font
		var px := maxi(11,roundi(k*15))
		var line := "1–4   "+glyph.capitalize()+"      Space   "+("Respond" if t < 3.1 else "Reset")+"      R   Replay      V   "+("Near" if wide else "Far")+"      P   "+("Play" if held else "Pause")+"      H   Hide"
		var w := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var c := Vector2(size.x*0.5,size.y-33*k)
		draw_rect(Rect2(c-Vector2(w*0.5+16*k,19*k),Vector2(w+32*k,38*k)),Color(0.06,0.09,0.11,0.85))
		draw_string(font,c+Vector2(-w*0.5,px*0.34),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("fff4dc"))
