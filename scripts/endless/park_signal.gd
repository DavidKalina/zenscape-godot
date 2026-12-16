extends RefCounted
## A person's far signal (park_people.gd): a column of smoke, or a mirror's
## glint. Both move in their shaders, so a signal costs nothing per frame.

const SMOKE := """
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
uniform vec3 lit : source_color = vec3(0.93,0.91,0.87);
uniform vec3 shade : source_color = vec3(0.55,0.58,0.64);
uniform float opacity = 0.8;
uniform float height = 160.0;
uniform float width = 9.0;
uniform vec2 drift = vec2(0.3,0.1);
uniform float rise = 26.0;
uniform vec3 sun = vec3(0.7,0.45,-0.1);
varying float fade;
varying vec2 sun_view;
varying float seed;
void vertex() {
	float i = COLOR.r;
	seed = COLOR.g;
	float ph = fract(TIME/rise + i);
	float bend = pow(ph,1.5);
	vec3 c = NODE_POSITION_WORLD + vec3(drift.x*bend*height, ph*height, drift.y*bend*height);
	c.xz += vec2(sin(TIME*0.31+seed*23.0), cos(TIME*0.27+seed*17.0))*ph*width*0.9;
	float s = width*(0.45+2.4*ph)*(0.8+0.4*COLOR.b);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float spin = seed*6.283 + TIME*0.05*(seed-0.5);
	vec2 q = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*UV2;
	VERTEX = c + (right*q.x + up*q.y)*s;
	fade = smoothstep(0.0,0.05,ph)*(1.0-smoothstep(0.45,1.0,ph));
	sun_view = normalize((VIEW_MATRIX*vec4(sun,0.0)).xy + vec2(1e-4));
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float wob = 0.13*sin(atan(p.y,p.x)*5.0+seed*40.0)+0.08*sin(atan(p.y,p.x)*9.0-seed*11.0);
	float d = length(p)*(1.0+wob);
	float a = 1.0-smoothstep(0.35,1.0,d);
	float side = clamp(dot(p,sun_view)*0.75+0.5,0.0,1.0);
	ALBEDO = mix(shade,lit,side);
	ALPHA = a*fade*opacity;
}
"""

const GLINT := """
shader_type spatial;
render_mode world_vertex_coords, blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0,0.93,0.78);
uniform float power = 5.0;
uniform float angular = 0.0032;
uniform float period = 4.2;
varying float flash;
void vertex() {
	vec3 c = NODE_POSITION_WORLD;
	float dist = length(c - CAMERA_POSITION_WORLD);
	// Grows a little with distance, so far off it stays a point of light.
	float s = max(0.25, dist*angular);
	float t = fract(TIME/period)*period;
	// Three quick flashes, then a pause.
	flash = 0.0;
	for (int k = 0; k < 3; k++) {
		float at = 0.25 + float(k)*0.42;
		flash = max(flash, 1.0-smoothstep(0.0,0.12,abs(t-at)));
	}
	flash = max(flash, 0.12);
	VERTEX = c + (INV_VIEW_MATRIX[0].xyz*UV2.x + INV_VIEW_MATRIX[1].xyz*UV2.y)*s*(0.6+0.4*flash);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	float core = exp(-r*r*18.0);
	float rays = exp(-abs(p.x)*22.0)*exp(-abs(p.y)*2.6) + exp(-abs(p.y)*22.0)*exp(-abs(p.x)*2.6);
	float halo = exp(-r*r*4.0)*0.3;
	ALBEDO = tint*power*flash*(core+rays*0.45+halo);
}
"""

static var _smoke_shader: Shader
static var _glint_shader: Shader

## A rising column of `puffs` soft billboards, drifting with `drift` (per m of
## rise, x and z), `height` m tall. Lit from `sun` (world, toward the sun).
static func smoke(lit: Color, shade: Color, height: float, width: float, drift: Vector2, sun: Vector3, opacity := 0.8, puffs := 34) -> MeshInstance3D:
	if _smoke_shader == null:
		_smoke_shader = Shader.new()
		_smoke_shader.code = SMOKE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2(height,width))
	for i in puffs:
		var c := Color(float(i)/puffs,rng.randf(),rng.randf())
		var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]
		for k: Vector2 in corners:
			st.set_color(c)
			st.set_uv(Vector2(k.x*0.5+0.5,0.5-k.y*0.5))
			st.set_uv2(k)
			st.add_vertex(Vector3.ZERO)
	var mesh := st.commit()
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = _smoke_shader
	mat.set_shader_parameter("lit",lit)
	mat.set_shader_parameter("shade",shade)
	mat.set_shader_parameter("height",height)
	mat.set_shader_parameter("width",width)
	mat.set_shader_parameter("drift",drift)
	mat.set_shader_parameter("sun",sun.normalized())
	mat.set_shader_parameter("opacity",opacity)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := height*(1.0+drift.length())+width*4.0
	m.custom_aabb = AABB(Vector3(-reach,-width*3.0,-reach),Vector3(reach*2.0,height+width*6.0,reach*2.0))
	return m

## A mirror flashing toward the sky: a point of light that reads far off.
static func glint(tint := Color(1.0,0.93,0.78), power := 5.0) -> MeshInstance3D:
	if _glint_shader == null:
		_glint_shader = Shader.new()
		_glint_shader.code = GLINT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		st.set_uv(Vector2(k.x*0.5+0.5,0.5-k.y*0.5))
		st.set_uv2(k)
		st.add_vertex(Vector3.ZERO)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = _glint_shader
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("power",power)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-40,-40,-40),Vector3(80,80,80))
	return m
