extends Control
## Red excitement and the gold reward share the request's place inside the rim.
const INK := Color("292537")
const PAPER := Color("fff3d5")
const RED := Color("f84949")
const GOLD := Color("ffb631")
var _heart := PackedVector2Array()
var _level := 0
var _age := 0.0
var _gold := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 33:
		# A blunt tip keeps the thick ink outline from forming a long spike.
		if i in [14,15,17,18]: continue
		var a := TAU*i/32.0
		_heart.append(16.0*Vector2(pow(sin(a),3),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))/16.0))

func step(dt: float, view: Control, level: int, gold := false) -> void:
	if level != _level or gold != _gold:
		_level = level
		_gold = gold
		_age = 0.0
	visible = level > 0
	if not visible: return
	_age += dt
	var circle: TextureRect = view.circle
	position = circle.position+circle.size*0.5
	# Leave the foreground clear as the portrait widens.
	position.x += circle.size.y*0.49*view.stretch
	scale = Vector2.ONE*circle.size.y/248.0
	queue_redraw()

func _draw() -> void:
	for i in _level:
		var turn := (i-(_level-1)*0.5)*0.51
		var axis := Vector2.DOWN.rotated(-turn)
		var t := _age-0.085*i
		if t <= 0.0: continue
		var pop := smoothstep(0,0.15,t)*(1.0+0.22*exp(-pow((t-0.16)*10,2)))
		var lift := 1.8*sin(t*6)-4.0*sin(PI*smoothstep(0,0.4,t))
		var radius := (21.0 if _gold else 16.0-3.0*absf(turn))*pop
		if radius < 0.75: continue
		draw_set_transform(axis*((61.0 if _gold else 72.0)+lift),turn*0.65,Vector2.ONE*radius/16.0)
		draw_polyline(_heart,INK,8.0,true)
		draw_polyline(_heart,PAPER,4.2,true)
		draw_colored_polygon(_heart,GOLD if _gold else RED)
		draw_arc(Vector2(-8,-4.5),4.4,3.2,4.7,9,PAPER,2.3,true)
	if _level < 2 and not _gold: return
	for side: float in [-1.0,1.0]:
		for j in 2:
			var turn := side*(0.52+0.25*(_level-1)+0.27*j)
			var axis := Vector2.DOWN.rotated(-turn)
			var t := _age-0.1*j
			var r := smoothstep(0.0,0.15,t)*(4.0+2.0*sin(t*7.0))*(1.0-smoothstep(0.38,0.8,t))
			if r < 0.45: continue
			draw_set_transform(axis*(73.0+5*sin(t*4)),turn,Vector2.ONE*r/8.0)
			var spark := PackedVector2Array([Vector2.UP*12,Vector2.RIGHT*8,Vector2.DOWN*12,Vector2.LEFT*8,Vector2.UP*12])
			draw_polyline(spark,INK,4.4,true)
			draw_colored_polygon(spark,GOLD if j%2 == 0 else PAPER)
