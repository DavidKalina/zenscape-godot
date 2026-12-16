extends Node3D
## Small, fixed coastal backdrop for judging the visitor at two distances.
var rng := RandomNumberGenerator.new()
var faces := SurfaceTool.new()

func _ready() -> void:
	rng.seed = 417
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("3985cf")
	sky.sky_horizon_color = Color("ffeed2")
	sky.sky_curve = 0.23
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c3ddff")
	env.ambient_light_energy = 0.63
	env.fog_enabled = true
	env.fog_light_color = Color("b4d4f2")
	env.fog_density = 0.005
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-39,-58,0)
	sun.light_color = Color("fff1c8")
	sun.light_energy = 1.36
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30
	add_child(sun)
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.scale = Vector3.ONE*480
	sea.position.y = -5
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float a = sin(3.*p.x + sin(1.2*p.z-TIME)+0.8*TIME);
	float b = sin(p.z*16.0 + 2.4*a + TIME*1.7);
	float sun = smoothstep(0.6,1.,sin(0.72*p.x+p.z*0.1+TIME));
	vec3 col = mix(vec3(0.015,0.24,0.36),vec3(0.04,0.57,0.53),smoothstep(-42.,-8.,p.z));
	ALBEDO = col*(0.95+0.05*b) + vec3(0.68)*sun*smoothstep(1.8,2.,a+b);
}
"""
	sea.material_override = mat
	add_child(sea)
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		_isle(Vector3(rng.randf_range(-140,140),-6,-rng.randf_range(115,200)),rng.randf_range(18,54),rng.randf_range(6,12))
	_isle(Vector3(-53,-6,-65),17,9)
	_isle(Vector3(-28,-6,-45),4,7)
	_isle(Vector3(-20,-6,-37),1.5,5)
	_isle(Vector3(7,-6,-63),12,8)
	_isle(Vector3(-2,-6,-32),3,6)
	for x in range(-24,24):
		for z in range(-10,34):
			var a := _ground(x*0.5,z*0.5)
			var b := _ground(x*0.5+0.5,z*0.5)
			var c := _ground(x*0.5,z*0.5+0.5)
			var d := _ground(x*0.5+0.5,z*0.5+0.5)
			_tri(a,b,c,Color("91a445"))
			_tri(b,d,c,Color("91a445"))
	for i in 26500:
		var p := _ground(rng.randf_range(-11,11),rng.randf_range(-4.98,12))
		var h := rng.randf_range(0.05,0.20)*smoothstep(0.28,1.4,p.length())+0.026
		var tint := Color("739438").lerp(Color("e2cb56"),rng.randf()*0.85)
		for j in 3:
			var side := Vector3(rng.randf_range(0.012,0.03),0,rng.randf_range(-0.015,0.015))
			var tip := p+Vector3(rng.randf_range(-0.45,0.8),1,rng.randf_range(-0.5,0.5))*h
			_tri(p+side,p-side,tip,tint,true)
		if i%11==0 and p.length()>1.0:
			var top := p+Vector3.UP*h*1.65
			var col: Color = [Color("ff7985"),Color("fff6ce"),Color("f8ad29")][i%3]
			_tri(p,p+Vector3.RIGHT*0.009,top,Color("52722f"),true)
			for j in 5:
				var v := Vector3(cos(j*TAU/5),sin(j*TAU/5),0)*0.032
				var w := Vector3(-v.y,v.x,0)*0.6
				_tri(top,top+v+w,top+v-w,col,true)
	var surface := StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo = true
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.roughness = 1.0
	var land := MeshInstance3D.new()
	land.mesh = faces.commit()
	land.material_override = surface
	add_child(land)

func _ground(x: float,z: float) -> Vector3:
	return Vector3(x,(0.13*sin(x*1.3+z)+0.08*cos(x+z*2.0)-0.015*z)*smoothstep(0.3,2.1,absf(x)+absf(z)),z)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,plant:=false) -> void:
	var shade := 1.0-0.36*exp(-16*a.x*a.x-13*a.z*a.z)
	var normal := (c-a).cross(b-a).normalized()
	if plant: normal = Vector3.UP
	if normal.y<0: normal = -normal
	faces.set_normal(normal)
	for v in [a,b,c]:
		faces.set_color(col.srgb_to_linear()*shade*(0.55 if plant and v.y<c.y else 1.0))
		faces.add_vertex(v)

func _isle(p:Vector3,r:float,h:float) -> void:
	var last: Array[Vector3]
	var first: Array[Vector3]
	for i in 29:
		var a := i*TAU/28
		var v := Vector3(cos(a),0,sin(a))*rng.randf_range(0.87,1.13)*r
		var y := h*(0.8+cos(a)*0.2+rng.randf_range(-0.07,0.07))
		var ridge: Array[Vector3] = [
			p+1.22*v, p+1.16*v+Vector3.UP*1.28,
			p+v+Vector3.UP*(y*0.68),p+v*0.97+Vector3.UP*y,
			p+v*0.93+Vector3.UP*(y+0.4),p+Vector3.UP*(h+r*0.11)]
		if i==0: first=ridge
		if i==28: ridge=first
		if i>0:
			for j in 5:
				var tint: Color = [Color("f7fafa"),Color("665d56"),Color("695f51"),Color("79852e"),Color("a1b947")][j]
				_tri(last[j],ridge[j],last[j+1],tint)
				if j<4: _tri(last[j+1],ridge[j],ridge[j+1],tint.darkened(0.1))
		last=ridge
