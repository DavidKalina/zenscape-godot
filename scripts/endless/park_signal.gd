extends RefCounted
## A person's far signal (park_people.gd): a column of smoke, a mirror's
## glint, or a tethered balloon with bunting on its rope. All move in their
## shaders, so a signal costs nothing per frame.

const SMOKE := """
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 lit : source_color = vec3(0.93,0.91,0.87);
uniform vec3 shade : source_color = vec3(0.55,0.58,0.64);
// The dense smoke low in the column, before it thins and pales.
uniform vec3 core : source_color = vec3(0.45,0.47,0.52);
uniform float opacity = 0.8;
uniform float height = 160.0;
uniform float width = 9.0;
uniform vec2 drift = vec2(0.3,0.1);
uniform float rise = 26.0;
// How soon the climb levels off: 0 a straight column, 2 a plume laid over.
uniform float lay = 0.3;
uniform vec3 sun = vec3(0.7,0.45,-0.1);
// Far off a puff keeps at least this angular size (rad), so the column
// thickens a little with distance instead of thinning to a thread.
uniform float far_size = 0.011;
// Puffs fade into the ground and the fire within this (m).
uniform float soft = 3.0;
varying float fade;
varying vec2 sun_view;
varying float seed;
varying float up;
void vertex() {
	float i = COLOR.r;
	seed = COLOR.g;
	float ph = fract(TIME/rise + i);
	up = ph;
	// It climbs fast off the fire, slows as it cools, and the wind lays it
	// over into a trail downwind (drift: the trail's reach per m of height).
	float climb = 1.0 - pow(1.0-ph, 1.0+lay);
	float bend = pow(ph,1.4);
	vec3 c = NODE_POSITION_WORLD + vec3(drift.x*bend*height, climb*height, drift.y*bend*height);
	c.xz += vec2(sin(TIME*0.31+seed*23.0), cos(TIME*0.27+seed*17.0))*ph*width*0.9;
	float s = width*(0.5+2.6*ph)*(0.8+0.4*COLOR.b);
	float dist = length(c - CAMERA_POSITION_WORLD);
	s = max(s, dist*far_size*(0.6+0.8*ph));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 upv = INV_VIEW_MATRIX[1].xyz;
	float spin = seed*6.283 + TIME*0.05*(seed-0.5);
	vec2 q = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*UV2;
	VERTEX = c + (right*q.x + upv*q.y)*s;
	fade = smoothstep(0.0,0.03,ph)*(1.0-smoothstep(0.6,1.0,ph));
	sun_view = normalize((VIEW_MATRIX*vec4(sun,0.0)).xy + vec2(1e-4));
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float ang = atan(p.y,p.x);
	float wob = 0.13*sin(ang*5.0+seed*40.0)+0.08*sin(ang*9.0-seed*11.0);
	float d = length(p)*(1.0+wob);
	float a = 1.0-smoothstep(0.3,1.0,d);
	float side = clamp(dot(p,sun_view)*0.8+0.45,0.0,1.0);
	vec3 col = mix(shade,lit,side);
	// Low down the smoke is thick and dull; it pales as it climbs and spreads.
	col = mix(core,col,smoothstep(0.0,0.35,up));
	// A darker hem round each puff keeps the column apart from a white cloud.
	col *= mix(1.0,0.82,smoothstep(0.35,0.9,d));
	ALBEDO = col;
	float z = texture(depth_tex,SCREEN_UV).r;
	vec4 wp = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0);
	float near = clamp((VERTEX.z - wp.z/wp.w)/soft,0.0,1.0);
	ALPHA = a*fade*opacity*near;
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

## A rising column of `puffs` soft billboards, `height` m tall, its top
## blown `drift` (x and z, per m of height) downwind. Lit from `sun` (world, toward the sun).
## `core` the thick smoke low down (default: `shade` darkened).
## `lay` how soon it levels off into a trail (0 a straight column, 2 laid over).
static func smoke(lit: Color, shade: Color, height: float, width: float, drift: Vector2, sun: Vector3, opacity := 0.8, puffs := 48, core := Color(0,0,0,0), lay := 0.3) -> MeshInstance3D:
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
	mat.set_shader_parameter("core",core if core.a > 0.0 else shade.darkened(0.15))
	mat.set_shader_parameter("lay",lay)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The far size grows puffs with distance: room for that too.
	var reach := height*(1.0+drift.length())+width*4.0+60.0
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

# --- The tethered balloon ---

const BALLOON_MODEL := "res://assets/models/balloon/balloon.glb"
## The balloon model's mouth and basket floor under the envelope's middle
## (model m, endless_balloons.gd's MOUTH_Y and FLOOR_Y).
const MOUTH_Y := -9.2
const FLOOR_Y := -12.7
## The near model within this (m, times the scale), the far one past it.
const NEAR_END := 380.0

## Bunting on the tether: triangles streaming from the rope, fluttering.
const BUNTING := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
void vertex() {
	// UV.x: 0 on the rope, 1 at the tip; UV2.x the pennant's own seed.
	float k = UV.x;
	float t = TIME*6.5 + UV2.x*17.0 - k*3.0;
	VERTEX += NORMAL*sin(t)*0.22*k + vec3(0.0,1.0,0.0)*sin(t*0.7+1.3)*0.08*k;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""

static var _bunting_shader: Shader

## A small balloon on a rope over `person` (world, its feet), staked a few m
## downwind, the basket `up` m over the stake, leaning with `drift` (the
## wind, world x and z). Cloth `tones` (balloon_canvas.gdshader's tone_a..c),
## its `pattern`; bunting on the rope in the same tones, so a pilot sees the
## rope well before reaching it (it has no collider: the plane goes through).
## The root's own place doesn't matter: the parts are top level, the mirror
## glint (`glint()`) sits at the root, in the person's hand.
static func tethered(field: Object, person: Vector3, drift: Vector2, up := 120.0, scale := 3.0, tones: Array = [Color("e9b632"),Color("c43a2f"),Color("2f5c9c")], pattern := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Tether"
	root.add_child(glint())
	var wind := drift.normalized() if drift.length() > 0.001 else Vector2.RIGHT
	var wind3 := Vector3(wind.x,0.0,wind.y)
	var stake := person+wind3*7.0+Vector3(-wind.y,0.0,wind.x)*2.0
	stake.y = float(field.height(stake.x,stake.z))
	var knot := stake+Vector3.UP*1.0
	# A tether leans downwind some 15 degrees.
	var basket := knot+Vector3.UP*up+wind3*up*0.27
	var middle := basket-Vector3.UP*FLOOR_Y*scale
	# The balloon.
	var scene: Node = (load(BALLOON_MODEL) as PackedScene).instantiate()
	var canvas := ShaderMaterial.new()
	canvas.shader = load("res://shaders/balloon_canvas.gdshader")
	var gear := ShaderMaterial.new()
	gear.shader = load("res://shaders/balloon_gear.gdshader")
	var body := Node3D.new()
	body.name = "Balloon"
	body.top_level = true
	body.transform = Transform3D(Basis(Vector3.UP,atan2(wind.x,wind.y)).scaled(Vector3.ONE*scale),middle)
	root.add_child(body)
	var near_end := NEAR_END*scale
	for part: Array in [["Envelope",[canvas]],["Gondola",[gear]],["Far",[canvas,gear]]]:
		var m := MeshInstance3D.new()
		m.name = str(part[0])
		m.mesh = (scene.get_node(str(part[0])) as MeshInstance3D).mesh
		var mats: Array = part[1]
		for i in mats.size(): m.set_surface_override_material(i,mats[i])
		if m.name == "Gondola": m.position.y = MOUTH_Y
		if m.name == "Far":
			m.visibility_range_begin = near_end
			m.visibility_range_begin_margin = 24.0
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			m.visibility_range_end = near_end
			m.visibility_range_end_margin = 24.0
		body.add_child(m)
		m.set_instance_shader_parameter(&"seed",7.3)
		m.set_instance_shader_parameter(&"fade",1.0)
		if m.name != "Gondola":
			m.set_instance_shader_parameter(&"tone_a",tones[0])
			m.set_instance_shader_parameter(&"tone_b",tones[1])
			m.set_instance_shader_parameter(&"tone_c",tones[2])
			m.set_instance_shader_parameter(&"pattern",pattern)
			m.set_instance_shader_parameter(&"wear",0.35)
		if m.name == "Envelope": m.set_instance_shader_parameter(&"shudder",0.15)
	scene.free()
	# The rope, sagging a little, and its bunting.
	var rope := _rope(knot,basket,0.09,1.6)
	rope.top_level = true
	root.add_child(rope)
	var flags := _bunting(knot,basket,1.6,wind3,tones)
	flags.top_level = true
	root.add_child(flags)
	# The stake.
	var post := MeshInstance3D.new()
	post.name = "Stake"
	var box := BoxMesh.new()
	box.size = Vector3(0.22,1.4,0.22)
	post.mesh = box
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36,0.27,0.18)
	wood.roughness = 1.0
	post.material_override = wood
	post.top_level = true
	post.transform = Transform3D(Basis.IDENTITY,stake+Vector3.UP*0.5)
	root.add_child(post)
	return root

## A point on the rope from `a` to `b` at `t`, sagging `sag` m at its middle.
static func _on_rope(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b,t)+Vector3.DOWN*sag*4.0*t*(1.0-t)

static func _rope(a: Vector3, b: Vector3, r: float, sag: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 24
	var sides := 5
	var rings: Array = []
	for i in segs+1:
		var t := float(i)/segs
		var c := _on_rope(a,b,sag,t)
		var way := (_on_rope(a,b,sag,minf(t+0.01,1.0))-_on_rope(a,b,sag,maxf(t-0.01,0.0))).normalized()
		var u := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.FORWARD).normalized()
		var v := way.cross(u)
		var ring: Array = []
		for k in sides:
			var ang := TAU*k/sides
			ring.append([c+(u*cos(ang)+v*sin(ang))*r,(u*cos(ang)+v*sin(ang))])
		rings.append(ring)
	for i in segs:
		for k in sides:
			var k2 := (k+1)%sides
			for q: Array in [rings[i][k],rings[i+1][k],rings[i+1][k2],rings[i][k],rings[i+1][k2],rings[i][k2]]:
				st.set_normal(q[1])
				st.add_vertex(q[0])
	var m := MeshInstance3D.new()
	m.name = "Rope"
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3,0.24,0.17)
	mat.roughness = 1.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func _bunting(a: Vector3, b: Vector3, sag: float, wind3: Vector3, tones: Array) -> MeshInstance3D:
	if _bunting_shader == null:
		_bunting_shader = Shader.new()
		_bunting_shader.code = BUNTING
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := a.distance_to(b)
	var gap := 5.0
	var n := int((length-8.0)/gap)
	for i in n:
		var t := (6.0+i*gap)/length
		var at := _on_rope(a,b,sag,t)
		var way := (b-a).normalized()
		# A pennant hangs from two points on the rope and streams downwind.
		var top := at
		var low := at-way*1.1
		var tip := at.lerp(low,0.5)+wind3*1.7+Vector3.DOWN*0.35
		var col: Color = tones[i%2] if i%5 != 4 else Color(0.95,0.92,0.84)
		var nrm := (low-top).cross(tip-top).normalized()
		for q: Array in [[top,0.0],[low,0.0],[tip,1.0]]:
			st.set_color(col)
			st.set_normal(nrm)
			st.set_uv(Vector2(q[1],0.0))
			st.set_uv2(Vector2(float(i)*0.37,0.0))
			st.add_vertex(q[0])
	var m := MeshInstance3D.new()
	m.name = "Bunting"
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = _bunting_shader
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
