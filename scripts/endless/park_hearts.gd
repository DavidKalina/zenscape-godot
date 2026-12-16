extends Control
## A short fan of hearts on the rim of the live portrait. Keep the
## illustrated request clear on the left and the photograph in the middle.
const INK := Color("292537")
const PAPER := Color("fff3d5")
const RED := Color("f84949")
const GOLD := Color("ffb631")
var _heart := PackedVector2Array()
var _level := 0
var _age := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 33:
		var a := TAU*i/32.0
		_heart.append(16.0*Vector2(pow(sin(a),3),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))/16.0))

func step(dt: float, circle: TextureRect, level: int) -> void:
	if level != _level:
		_level = level
		_age = 0.0
	visible = level > 0
	if not visible: return
	_age += dt
	position = circle.position+circle.size*0.5
	scale = Vector2.ONE*circle.size.y/220.0
	queue_redraw()

func _draw() -> void:
	for i in _level:
		var turn := (i-(_level-1)*0.5)*0.37
		var axis := Vector2.DOWN.rotated(-turn)
		var t := _age-0.085*i
		if t <= 0.0: continue
		var pop := smoothstep(0,0.15,t)*(1.0+0.22*exp(-pow((t-0.16)*10,2)))
		var lift := 2.5*sin(t*6)+4.0*sin(PI*smoothstep(0,0.4,t))
		var radius := (17.5-5.2*absf(turn))*pop
		if radius < 0.75: continue
		draw_set_transform(axis*(110.0+lift),turn*0.65,Vector2.ONE*radius/16.0)
		draw_polyline(_heart,INK,8.0,true)
		draw_polyline(_heart,PAPER,4.2,true)
		draw_colored_polygon(_heart,RED)
		draw_arc(Vector2(-8,-4.5),4.4,3.2,4.7,9,PAPER,2.3,true)
	if _level < 2: return
	for side: float in [-1.0,1.0]:
		for j in _level:
			var turn := side*(0.32+0.18*(_level-1)+0.18*j)
			var axis := Vector2.DOWN.rotated(-turn)
			var t := _age-0.1*j
			var r := smoothstep(0.0,0.15,t)*(6.0+3.0*sin(t*7.0))
			if r < 0.45: continue
			draw_set_transform(axis*(112.0+6*sin(t*4)),turn,Vector2.ONE*r/8.0)
			var spark := PackedVector2Array([Vector2.UP*12,Vector2.RIGHT*8,Vector2.DOWN*12,Vector2.LEFT*8,Vector2.UP*12])
			draw_polyline(spark,INK,4.4,true)
			draw_colored_polygon(spark,GOLD if j%2 == 0 else PAPER)
