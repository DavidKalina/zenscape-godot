extends Control
## A single outlined exclamation mark above the active spectator.
const Person = preload("res://scripts/endless/park_person.gd")
const INK := Color("202936")
const PAPER := Color("fff3d5")
var stem := PackedVector2Array([
	Vector2(-7,-54), Vector2(7,-54), Vector2(4,-24), Vector2(-4,-24), Vector2(-7,-54)
])
var speaker: Person
var age := 0.0
var flash := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func follow(dt: float, game: Node3D, who: Person) -> void:
	if speaker != who:
		speaker = who
		age = 0.0
		flash = 0.0
	age += dt
	flash = maxf(0.0,flash-dt)
	hide()
	if who == null: return
	var at := who.visitor.head.global_position+Vector3.UP*0.32
	var camera: Camera3D = game.camera
	if camera.is_position_behind(at): return
	position = camera.unproject_position(at)
	var screen := get_viewport_rect().size
	if not Rect2(Vector2.ZERO,screen).has_point(position): return
	scale = Vector2.ONE*clampf(screen.y/900.0,0.75,1.6)
	show()
	queue_redraw()

func _draw() -> void:
	var bounce := sin(PI*clampf(age/0.38,0.0,1.0))
	draw_set_transform(Vector2.UP*8.0*bounce,0.0)
	draw_polyline(stem,INK,6.0,true)
	draw_colored_polygon(stem,PAPER)
	draw_circle(Vector2(0,-11),8.5,INK,true,-1,true)
	draw_circle(Vector2(0,-11),5.5,PAPER,true,-1,true)
	draw_set_transform(Vector2.ZERO,0.0)
	if flash > 0.0:
		for i in 8:
			var ray := Vector2.RIGHT.rotated(i*PI/4)
			draw_line(ray*5,ray*(12+flash*90),Color.WHITE,3,true)
