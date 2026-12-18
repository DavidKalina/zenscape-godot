extends Node3D
## A single decorative trail runner. Model space is centimetres, facing +Z.
var shell_color := Color("1fa29f")
var trim_color := Color("146669")
# Vertex alpha marks plain surfaces (0), cloth (0.5) and rib knit (1).
const SKIN := Color("92563900")
const GLOVE := Color("48312e80")
const HAIR := Color("29212b00")
const WOOL := Color("ac774580")
const RIB := Color("865537")
const BOOT := Color("65483a00")
const INK := Color("30364380")

var torso: Node3D
var head: Node3D
var movable_hat := false
var hat: Node3D
var shoulder: Node3D
var elbow: Node3D
var wrist: Node3D
var free_arm: Node3D
var wave := 0.0
var _joy := 0.0
var _hop := 0.0
var time := 0.0
# A fresh Shader for each body compiles again as each runner comes into view.
static var _body_shader: Shader
var material := ShaderMaterial.new()
var mesh_builder := SurfaceTool.new()
var _rig: Skeleton3D
var _joints: Array[Node3D] = []

static func gather(deck: Node3D) -> void:
	var runner = new()
	runner.name = "TrailRunner"
	deck.add_child(runner)
	runner.position = Vector3(-534,69,7506.4)
	runner.scale = Vector3.ONE*0.01
	runner.build()

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

# A bystander never detaches a hat or holds a camera. Draw the whole
# runner once per pass, following the same pivots with one bone per part.
func build_crowd_member() -> void:
	_rig = Skeleton3D.new()
	add_child(_rig)
	build()
	var skin := Skin.new()
	for i in _joints.size():
		var joint := _joints[i]
		_rig.add_bone("part%d"%i)
		if joint != self:
			_rig.set_bone_parent(i,_joints.find(joint.get_parent()))
			_rig.set_bone_pose_position(i,joint.position)
			_rig.set_bone_pose_rotation(i,joint.quaternion)
		# Each part's vertices are already local to its pivot.
		skin.add_bind(i,Transform3D.IDENTITY)
	var body := MeshInstance3D.new()
	body.mesh = mesh_builder.commit()
	body.material_override = material
	body.skin = skin
	body.skeleton = NodePath("..")
	_rig.add_child(body)

func _finish(parent: Node3D) -> void:
	if _rig != null:
		_joints.append(parent)
		mesh_builder.set_bones(PackedInt32Array([_joints.size(),0,0,0]))
		return
	var part := MeshInstance3D.new()
	part.mesh = mesh_builder.commit()
	part.material_override = material
	parent.add_child(part)
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)

func _face(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var tint := color.srgb_to_linear()*(0.93+0.32*normal.y+0.28*normal.x)
	# Sun-bleached shoulders and other exposed folds.
	if color.a > 0.0:
		tint = tint.lerp(Color(0.32,0.29,0.22),0.07*maxf(normal.y,0.0))
	tint.a = color.a
	mesh_builder.set_color(tint)
	mesh_builder.set_normal(normal)
	for point in [a,b,c]:
		# Project in part-local centimetres so the weave follows moving joints.
		mesh_builder.set_uv(Vector2(point.x if absf(normal.z)>absf(normal.x) else point.z,point.y))
		mesh_builder.add_vertex(point)

# Each horizontal section is [height, half width, half depth, x offset, z offset].
func _shape(color: Color, sections: Array, sides := 8) -> void:
	var previous: Array[Vector3] = []
	for j in sections.size():
		var row: Array = sections[j]
		var center := Vector3(row[3],row[0],row[4])
		var ring: Array[Vector3] = []
		for i in sides:
			var angle := TAU*(i+0.5)/sides
			ring.append(center+Vector3(row[1]*sin(angle),0,row[2]*cos(angle)))
		for i in sides:
			var k := (i+1)%sides
			if j == 0:
				_face(center,ring[i],ring[k],color)
			else:
				_face(previous[i],ring[i],previous[k],color)
				_face(previous[k],ring[i],ring[k],color)
			if j == sections.size()-1:
				_face(center,ring[k],ring[i],color)
		previous = ring

# Sites choose the dye. Wash back even the bright festival colours.
static func _weathered(dye: Color) -> Color:
	return Color(dye.lerp(Color("767062"),0.48).darkened(0.28),0.5)

func build() -> void:
	var coat := _weathered(shell_color)
	var trim := _weathered(trim_color).darkened(0.16)
	if _body_shader == null:
		_body_shader = Shader.new()
		_body_shader.code = """
shader_type spatial;
render_mode specular_disabled;
float fleck(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float mottling(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(uv));
	return mix(mix(fleck(i), fleck(i + vec2(1,0)), f.x),
	           mix(fleck(i + vec2(0,1)), fleck(i + vec2(1,1)), f.x), f.y) - 0.5;
}

void fragment() {
	vec3 dye = COLOR.rgb;
	float pixel = max(fwidth(UV.x), fwidth(UV.y));
	if (COLOR.a > 0.25) {
		// Uneven fading, flecked yarn and a diagonal twill. Filter out
		// each scale as it falls below a pixel during a flyby.
		float fade = mottling(UV / 9.0) * (1.0 - smoothstep(3.0, 9.0, pixel));
		float yarn = mottling(UV * vec2(0.7, 1.5)) * (1.0 - smoothstep(0.5, 1.5, pixel));
		float thread = COLOR.a > 0.75 ? UV.x * 3.5 : (UV.x + UV.y) * 5.0;
		float weave = sin(thread) * (1.0 - smoothstep(0.15, 0.55, pixel));
		dye *= 1.0 + 0.34 * fade + 0.45 * yarn + 0.13 * weave;
	}
	ALBEDO = dye;
	ROUGHNESS = 1.0;
	EMISSION = dye * (COLOR.a > 0.25 ? 0.08 : 0.52);
}
"""
	material.shader = _body_shader
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	if _rig != null:
		mesh_builder.set_bones(PackedInt32Array([0,0,0,0]))
		mesh_builder.set_weights(PackedFloat32Array([1.0,0.0,0.0,0.0]))
	for s in [-1,1]:
		var foot: int = 16*s-11
		var stride: int = 11*s
		_shape(INK,[[9,2,2,foot,stride],[55,4,4,15*s-8,stride-2],[83,3,4,13*s-5,stride*0.7+3],
			[121,6,7,10*s-2,3],[154,8,9,8*s,0]])
		_shape(HAIR,[[0,5,11,foot,stride+4],[2,6,12,foot,stride+4]])
		_shape(BOOT,[[2,6,12,foot,stride+4],[5,6,12,foot,stride+5],[10,5,6,foot,stride],[13,4,4,foot,stride-1]])
	_finish(self)
	torso = _joint(self,Vector3(0,147,0))
	_shape(trim,[[-3,19,15,0,0],[4,20,17,0,0]])
	_shape(coat,[[-1,20,16,0,0],[7,25,20,0,1],[35,21,16,0,0],
		[59,21,13,0,0],[68,14,11,0,0]],9)
	# Tucked hood, flared collar and short zipper.
	_shape(coat.darkened(0.14),[[55,11,9,0,-9],[66,19,15,0,-13],[77,17,14,0,-12]])
	_shape(coat,[[61,14,12,0,0],[77,18,16,0,1]])
	_shape(trim,[[44,0.65,1,0,14],[60,0.65,1,0,12],[77,0.65,1,0,16]],4)
	_shape(SKIN,[[68,5,5,0,0],[87,5,5,0,1]])
	_finish(torso)
	head = _joint(torso,Vector3(0,81,1))
	_shape(SKIN,[[0,6,7,0,4],[6,10,11,0,2],[18,11,12,0,1],[23,8,9,0,1]])
	_shape(SKIN,[[8,2,2,0,13],[10,2,3,0,13],[14,1,1,0,12]],5)
	_shape(HAIR,[[1,7,5,0,-7],[12,12,9,0,-4],[23,11,12,0,0]])
	for s in [-1,1]:
		_shape(SKIN,[[6,1,2,s*10,0],[10,2,3,s*10,0],[13,1,2,s*10,0]],6)
		_shape(HAIR,[[12,0.8,0.9,s*4,11.5],[14,0.8,0.9,s*4,11.5]],5)
	if movable_hat:
		_shape(HAIR,[[22,11,12,0,0],[25,7,8,0,0],[26,3,3,0,0]])
		_finish(head)
		hat = _joint(head,Vector3(0,18,0))
	_shape(WOOL,[[16,14,15,0,0],[24,14,15,0,-1],[30,10,10,0,-4],[33,5,5,0,-6]])
	_shape(RIB,[[15,15,16,0,0],[21,15,16,0,0]])
	_shape(WOOL,[[30,4,4,0,-6],[35,6,6,0,-7],[39,3,3,0,-7]],6)
	if movable_hat:
		_finish(hat)
		hat.get_child(0).position = -hat.position
	else:
		_finish(head)
	shoulder = _joint(torso,Vector3(18,59,0))
	free_arm = _joint(torso,Vector3(-18,59,0))
	for arm in [shoulder,free_arm]:
		_shape(coat,[[-39,7,7,0,0],[-30,8,8,0,0],[-5,10,10,0,0],[4,7,7,0,0],[7,3,3,0,0]])
		_finish(arm)
		var lower := _joint(arm,Vector3(0,-36,0))
		_shape(coat,[[-33,6,6,0,0],[-28,9,9,0,0],[-6,7,8,0,0],[4,6,6,0,0]])
		_shape(trim,[[-38,4,4,0,0],[-32,5,5,0,0]])
		_finish(lower)
		var hand := _joint(lower,Vector3(0,-37,0))
		_shape(GLOVE,[[-18,3,2,0,0],[-14,6,3,0,0],[-5,5,3,0,0],[1,3,3,0,0]],6)
		var side := 1 if arm == shoulder else -1
		_shape(GLOVE,[[-11,1,1,7*side,1],[-8,2,2,6*side,1],[-4,2,2,4*side,1]],5)
		_finish(hand)
		if arm == shoulder:
			elbow = lower
			wrist = hand
		else:
			lower.rotation.x = -0.21

func watch(p: Vector3, dt: float, excitement := 0) -> void:
	position.y -= _hop
	_hop = 0.0
	var offset := p-position
	visible = offset.length_squared() < 420.0*420.0
	if not visible: return
	time += dt
	var distance := offset.length()
	_joy = move_toward(_joy,float(excitement),dt*5.5)
	var attention := 1.0-smoothstep(95+20*_joy,170+25*_joy,distance)
	wave = move_toward(wave,attention,dt*(2.3 if attention > wave else 0.85))
	var yaw := atan2(offset.x,offset.z)
	rotation.y = lerp_angle(rotation.y,lerp_angle(0.0,yaw,attention),1.0-exp(-dt*6.0))
	var beat := time*8.6
	var reach := wave*(1.0+0.08*sin(beat*0.5))
	torso.rotation.z = -0.035-0.07*reach
	torso.rotation.x = 0.035*sin(time*2.2)-0.10*reach
	head.rotation.x = -0.09-clampf((offset.y-2.3)/maxf(distance,1.0),-0.55,0.6)*wave
	head.rotation.y = 0.30*sin(time*1.3)*(1.0-wave)
	free_arm.rotation.z = -0.24-0.26*reach
	free_arm.rotation.x = 0.30*reach
	shoulder.rotation.x = -0.23*reach
	shoulder.rotation.z = lerpf(0.24,2.56+0.10*sin(beat),wave)
	elbow.rotation.z = wave*(0.40+0.39*sin(beat-0.35))
	wrist.rotation.z = 0.36*wave*sin(beat-0.82)
	if _joy > 0.0:
		# Everyone has a different clock. First they reach higher, then
		# both arms go up and the people along the rail start jumping.
		var both := smoothstep(0.4,2.0,_joy)*wave
		var leap := smoothstep(1.6,3.0,_joy)*wave
		free_arm.rotation.z -= both*(1.95+0.28*sin(beat*1.45))
		torso.rotation.z += both*0.15*sin(beat*0.72)
		var hop := clampf(fmod(time,1.07)/0.64,0.0,1.0)
		_hop = leap*0.54*4.0*hop*(1.0-hop)
		position.y += _hop
	if _rig != null:
		for i in range(1,_joints.size()):
			_rig.set_bone_pose_rotation(i,_joints[i].quaternion)
