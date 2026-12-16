extends Control
## A small live view of the same visitor as the plane flies out of sight.
var fade := 0.0
var wide := false
var bearing := 0.0
var lens := Camera3D.new()
var view := SubViewport.new()
var circle := TextureRect.new()
var joy := preload("res://studies/spectator_overlay.gd").new()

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
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
uniform float breadth;
void fragment() {
	vec2 p = (UV-0.5)*vec2(2.,1.);
	p.x = max(0.,abs(p.x)-breadth);
	float r = length(p);
	vec3 col = mix(texture(TEXTURE,UV).rgb,vec3(1.,0.83,0.46),smoothstep(.466,.475,r));
	col = mix(col,vec3(.08,.11,.14),smoothstep(.477,.483,r));
	COLOR = vec4(col,COLOR.a*(1.-smoothstep(.49,.5,r)));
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

func follow(dt: float, at: Vector3, yaw: float, t: float, active: bool, running: float, group := false) -> void:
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
	modulate.a = smoothstep(0.0,0.82,fade)
	if not wide:
		bearing = lerp_angle(bearing,yaw,(1.0-exp(-dt*4.8))*(1.0-running))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var pop := 1.0+0.10*sin(fade*PI)-0.22*(1.0-fade)
	var diameter := minf(size.y*0.26,size.x*(0.157 if wide else 0.19))*pop
	var breadth := 0.37 if wide else 0.0
	circle.material.set_shader_parameter("breadth",breadth)
	circle.size = Vector2(2,1)*diameter
	# Clear the line tally, which sits just left of the aircraft.
	var center := Vector2(size.x*0.035+diameter*(0.5+breadth),size.y*(0.73 if wide else 0.55))
	center.y += diameter*0.1*(1.0-fade)
	circle.position = center-circle.size*0.5
	lens.fov = 22.0 if wide else 40.0
	lens.position = at+(Vector3(-1.85,2.65,12.05) if wide else Vector3(0,2.0,6.15).rotated(Vector3.UP,bearing+0.22))
	lens.look_at(at+Vector3.UP*1.56)
	joy.update_view(center-Vector2(0,diameter*0.27),"roll",t,false,true)
