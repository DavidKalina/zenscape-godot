extends ColorRect
## The chase keeps its collision-safe eye while this lens takes over its aim.
## Keep a world bearing, so parked camera drift and banking don't sweep the view.
const POWER := 3.25
const TURN := 1.07
const TILT := PI*0.49

var raised := false
var _progress := 0.0
var _aim := Vector2.ZERO
var _normal := Basis.IDENTITY
var _normal_fov := 0.0
var _zoom_fov := 0.0

func _ready() -> void:
	name = "Binoculars"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var edge := ShaderMaterial.new()
	edge.shader = Shader.new()
	edge.shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV*2.0-1.0;
	p.x *= SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	float r = length(vec2(max(0.,abs(p.x)-0.44),p.y));
	float shade = 0.10*smoothstep(0.55,0.96,r)+0.77*smoothstep(0.90,1.18,r);
	COLOR = vec4(0.017,0.042,0.05,shade*COLOR.a);
}
"""
	material = edge

func toggle(camera: Camera3D) -> void:
	raised = not raised
	if raised and _progress == 0.0:
		var direction := -camera.global_basis.z
		_aim = Vector2(atan2(-direction.x,-direction.z),asin(clampf(direction.y,-1.0,1.0)))
		_zoom_fov = rad_to_deg(2.0*atan(tan(deg_to_rad(camera.fov)*0.5)/POWER))

func active() -> bool:
	return raised or _progress > 0.0

func close(camera: Camera3D, figure: Node3D) -> void:
	raised = false
	if _progress <= 0.0: return
	_progress = 0.0
	camera.global_basis = _normal
	camera.fov = _normal_fov
	figure.show()
	hide()

func frame(delta: float, stick: Vector2, camera: Camera3D, figure: Node3D) -> void:
	if not active(): return
	_normal = camera.global_basis
	_normal_fov = camera.fov
	if raised:
		var turn := stick*TURN*delta
		_aim.x = wrapf(_aim.x-turn.x,-PI,PI)
		_aim.y = clampf(_aim.y-turn.y,-TILT,TILT)
	_progress = move_toward(_progress,1.0 if raised else 0.0,delta*(4.0 if raised else 5.0))
	var blend := smoothstep(0.0,1.0,_progress)
	var target := Basis.from_euler(Vector3(_aim.y,_aim.x,0))
	camera.global_basis = _normal.slerp(target,blend)
	camera.fov = lerpf(_normal_fov,_zoom_fov,blend)
	figure.visible = blend < 0.13
	modulate.a = blend
	visible = _progress > 0.0
