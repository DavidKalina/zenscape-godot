extends Control
## A small live view of the same visitor as the plane flies out of sight.
var fade := 0.0
var bearing := 0.0
var lens := Camera3D.new()
var view := SubViewport.new()
var circle := TextureRect.new()
var joy := preload("res://studies/spectator_overlay.gd").new()

func setup() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.size = Vector2i(288,288)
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
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
void fragment() {
	float r = distance(UV,vec2(0.5));
	vec3 col = mix(texture(TEXTURE,UV).rgb,vec3(1.,0.83,0.46),smoothstep(.466,.475,r));
	col = mix(col,vec3(.08,.11,.14),smoothstep(.477,.483,r));
	COLOR = vec4(col,1.-smoothstep(.49,.5,r));
}
"""
	circle.material = mat
	add_child(circle)
	joy.mouse_filter = MOUSE_FILTER_IGNORE
	joy.controls = false
	add_child(joy)
	joy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss()

func dismiss() -> void:
	fade = 0.0
	hide()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func follow(dt: float, at: Vector3, yaw: float, t: float, active: bool, running: float) -> void:
	fade = move_toward(fade,1.0 if active else 0.0,dt*6.0)
	if fade <= 0.0:
		if visible: dismiss()
		return
	if not visible: bearing = yaw
	show()
	modulate.a = smoothstep(0.0,1.0,fade)
	# Hold the side view during a sprint. Avoid orbiting with every foot turn.
	bearing = lerp_angle(bearing,yaw,(1.0-exp(-dt*4.8))*(1.0-running))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var diameter := minf(size.y*0.245,size.x*0.18)
	circle.size = Vector2.ONE*diameter
	circle.position = Vector2(size.x*0.042,size.y*0.55-diameter*0.5)
	lens.position = at+Vector3(0,2.0,6.15).rotated(Vector3.UP,bearing+0.22)
	lens.look_at(at+Vector3.UP*1.56)
	joy.update_view(circle.position+Vector2(diameter*0.5,diameter*0.23),"roll",t,false,true)
