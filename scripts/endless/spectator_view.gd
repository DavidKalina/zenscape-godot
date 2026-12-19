extends Control
## A small live view of the same visitor as the plane flies out of sight.
var fade := 0.0
var wide := false
var bearing := 0.0
var eye_height := 2.0
var portrait_fov := 40.0
var startled := false
var kick := 0.0
var lens := Camera3D.new()
var view := SubViewport.new()
var circle := TextureRect.new()
var joy := preload("res://studies/spectator_overlay.gd").new()
var _directed := false
var _open := 0.0
var _request := 0.0
var stretch := 0.0
var _flash_left := 0.0
const FLASH_TIME := 0.21

# Open while the film buffers, then fold back around the live face.
# Other encounters still frame their groups independently.
func compose_pass(dt: float, filming: bool, words: int) -> void:
	_directed = true
	_open = move_toward(_open,1.0 if filming else 0.0,dt/0.44)
	stretch = smoothstep(0.0,1.0,_open)
	var space := maxf(0.0,0.10*(words-1))
	_request = lerpf(_request,space,1.0-exp(-dt*(19.0 if space>_request else 7.0)))

func setup() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.size = Vector2i(576,288)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(lens)
	lens.fov = 40.0
	lens.far = 85.0
	lens.current = true
	circle.texture = view.get_texture()
	circle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	circle.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/spectator_patch.gdshader")
	circle.material = mat
	add_child(circle)
	joy.mouse_filter = MOUSE_FILTER_IGNORE
	joy.controls = false
	add_child(joy)
	joy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss()

func flash() -> void:
	if not visible or _flash_left > 0.0: return
	_flash_left = FLASH_TIME
	circle.material.set_shader_parameter("flash",1.0)

func dismiss() -> void:
	if _flash_left > 0.0:
		_flash_left = 0.0
		circle.material.set_shader_parameter("flash",0.0)
	fade = 0.0
	_open = 0.0
	stretch = 0.0
	_request = 0.0
	startled = false
	kick = 0.0
	hide()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED

var seat_weight := 0.0

func follow(dt: float, at: Vector3, yaw: float, t: float, active: bool, running: float, group: bool, head: Node3D, age: float, surprise: bool, film: Texture2D = null, scenic := false, live_mode := SubViewport.UPDATE_ALWAYS) -> void:
	fade = move_toward(fade,1.0 if active else 0.0,dt*(4.8 if active else 3.1))
	if fade <= 0.0:
		if visible: dismiss()
		return
	# Hold the composition through the exit. A group shot looks up the
	# island from the bank so the friends stay visible as the pilot passes.
	if active:
		if not visible or wide != group: bearing = yaw
		wide = group
	show()
	kick = 0.35 if surprise and not startled else maxf(0.0,kick-dt)
	startled = surprise
	modulate.a = smoothstep(0.0,0.82,fade)
	if not wide:
		bearing = lerp_angle(bearing,yaw,(1.0-exp(-dt*4.8))*(1.0-running))
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED if film else live_mode
	circle.texture = film if film else view.get_texture()
	var pop := 0.76+0.24*smoothstep(0.0,1.0,fade)
	if active: pop += 0.16*sin(fade*PI)*smoothstep(0.0,0.6,fade)
	var diameter := minf(size.y*0.26,size.x*(0.157 if wide else 0.19))*pop
	if scenic: diameter *= 1.28
	var breadth := 0.37 if wide else 0.0
	if _directed:
		breadth = lerpf(0.05+_request,0.445,stretch)
		diameter = minf(size.y*lerpf(0.29,0.32,stretch),size.x*0.213)*pop
		diameter *= 1.0+0.035*sin(TAU*_open)
	circle.material.set_shader_parameter("breadth",breadth)
	circle.material.set_shader_parameter("diameter",diameter)
	var glow := smoothstep(4.50,4.87,t)*(1.0-smoothstep(4.93,5.59,t))
	circle.material.set_shader_parameter("cheer",glow)
	if _flash_left > 0.0:
		_flash_left = maxf(0.0,_flash_left-dt)
		circle.material.set_shader_parameter("flash",pow(_flash_left/FLASH_TIME,1.7))
	circle.size = Vector2(2,1)*diameter
	# Leave room above the rim for the floating heart and sparks.
	var margin := minf(size.x*0.035,size.y*0.056)
	var center := Vector2(size.x-margin-diameter*(0.5+breadth),margin+diameter*0.5)
	center.y += diameter*0.12*(1.0-fade)
	center += Vector2(sin(kick*54.0),cos(kick*36.0))*diameter*0.04*pow(kick/0.35,2)
	circle.position = center-circle.size*0.5
	lens.fov = 22.0 if wide else portrait_fov
	lens.position = at+(Vector3(-1.85,2.65,12.05) if wide else Vector3(0,eye_height,6.15).rotated(Vector3.UP,bearing+0.22))
	var target := at+Vector3.UP*1.56
	if not wide and seat_weight > 0.0:
		lens.position = lens.position.lerp(at+Vector3(2.35,1.08,5.65),seat_weight)
		target = target.lerp(at+Vector3(0,0.19,1.15),seat_weight)
		lens.fov -= 5.0*seat_weight
	lens.look_at(target)
	# Park hearts, including the gold one, have their own inset position.
	joy.update_view(center-Vector2(0,diameter*0.125),"roll",0.0 if _directed else t,false,true)
	var call := t-4.93 if t>0 else age-(0.86 if seat_weight > 0.0 else 0.36)
	if surprise: call = 0.35-kick
	if not film and active and (not surprise or kick>0.0) and not lens.is_position_behind(head.global_position):
		var point := circle.position+lens.unproject_position(head.global_position)*(diameter/view.size.y)
		joy.shout(point,diameter*0.085,call)
