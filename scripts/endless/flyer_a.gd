extends RefCounted
## Layered, folded sprays of ivy on the coping of each hillside flyer.
const Growth = preload("res://scripts/ruin_growth.gd")
const STONE = preload("res://shaders/flyer_a.gdshader")
static var _beds := {}

static func dress(model: Node3D, id: StringName) -> void:
	var stone := model.get_node("Mesh").material_override.duplicate() as ShaderMaterial
	stone.shader = STONE
	stone.set_shader_parameter("stone_lift",1.65)
	stone.set_shader_parameter("shade_lift",0.4)
	stone.set_shader_parameter("moss",0.24)
	stone.set_shader_parameter("moss_low",2.8)
	stone.set_shader_parameter("moss_tongue",0.59)
	stone.set_shader_parameter("moss_grey",Color("556353"))
	stone.set_shader_parameter("moss_olive",Color("34431b"))
	for part in ["Mesh","Far"]:
		model.get_node(part).material_override = stone
	var ivy := model.get_node("Ivy") as MeshInstance3D
	var leaves := ivy.material_override.duplicate() as ShaderMaterial
	leaves.set_shader_parameter("soft",0.34)
	leaves.set_shader_parameter("tip_translucency",0.32)
	leaves.set_shader_parameter("tip_lift",Vector3(1.05,1.15,1.0))
	ivy.material_override = leaves
	if not _beds.has(id):
		_beds[id] = new()._build(id == &"flyer_pair_a")
	var bed := MeshInstance3D.new()
	bed.name = "IvyBeds"
	bed.mesh = _beds[id]
	bed.material_override = leaves
	bed.visibility_range_end = ivy.visibility_range_end
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(bed)

var _rng := RandomNumberGenerator.new()
var _faces := Growth.Faces.new()

func _build(pair: bool) -> ArrayMesh:
	_rng.seed = 49 if pair else 63
	if pair:
		_rib(17,9.5,12.5)
		_rib(17,3.2,8.3)
	else:
		_rib(11,3.2,7.8)
	var mesh := ArrayMesh.new()
	Growth.add_surface(mesh,_faces)
	return mesh

func _rib(half_span: float, spring: float, rise: float) -> void:
	# Match the outermost moulding of ruin_kit_flyer._rib. The largest
	# colony wraps the knee, smaller ones spill over nearer the wall.
	var span := 2.0*half_span-1.0
	for sign_z: float in [-1.0,1.0]:
		var out := Vector3.BACK*sign_z
		for patch: Vector2 in [Vector2(0.40,0.19),Vector2(0.82,0.085),Vector2(1.1,0.065),Vector2(1.35,0.086)]:
			var t := patch.x+_rng.randf_range(-0.07,0.07)
			var count := ceili(patch.y*span*5)
			for j in range(-count,count+1):
				var k := float(j)/count
				var a := t+k*patch.y
				var n := Vector3(-rise*cos(a),span*sin(a),0).normalized()
				var crown := Vector3(half_span-span*cos(a),spring+rise*sin(a),0)+n*1.64
				var cover := (1.0-k*k)*_rng.randf_range(0.55,1.25)
				var drop := 0.22+cover*(1.75 if patch.x < 0.5 else 1.08)
				if _rng.randf() < 0.16: drop += cover*2.2
				_spray(crown+out*1.11,out,drop)
				# Leaves turn from the sunlit top onto the vertical stone.
				for i in 3:
					var root := crown+n*0.065+out*(1.0-i*0.24)
					_leaf(root,out,n,_rng.randf_range(0.23,0.4),Growth.still())
				if n.y > 0.64: _grass(crown+out*0.35)

func _grass(root: Vector3) -> void:
	var height := _rng.randf_range(0.34,0.66)
	var wind := Growth.attrs(root.y,height,Vector3.ZERO,1.0,0.35,_rng.randf(),true)
	for i in 6:
		var p := root+Vector3.BACK*_rng.randf_range(-0.42,0.42)
		var w := Vector3.RIGHT*_rng.randf_range(0.015,0.034)
		var h := height*_rng.randf_range(0.7,1.0)
		var mid := p+Vector3(h*0.11,h*0.63,0.0)
		var tip := p+Vector3(_rng.randf_range(0.2,0.49),h,0)
		var colour := Color("817d36").lerp(Color("b8a156"),_rng.randf()).srgb_to_linear()
		Growth.emit(_faces,[p-w,p+w,mid+w,mid-w],Vector3.UP,colour,wind)
		Growth.emit(_faces,[mid-w,mid+w,tip],Vector3.UP,colour,wind)

func _spray(at: Vector3, out: Vector3, drop: float) -> void:
	var phase := _rng.randf()
	var attrs := Growth.attrs(at.y,drop,out,0.1,0.38,phase)
	var count := ceili(drop/0.145)
	var last := at
	for i in range(count+1):
		var t := float(i)/count
		var p := at+Vector3.DOWN*drop*t+out*(0.09+0.08*sin(phase*TAU+4*t))
		p.x += 0.19*sin(phase*TAU+t*3.0)
		var w := Vector3.RIGHT*0.012
		Growth.emit(_faces,[last-w,last+w,p+w,p-w],out,Color("48562a").srgb_to_linear(),attrs)
		var dir := Vector3.DOWN+Vector3.RIGHT*(1.0 if i%2 else -1.0)*_rng.randf_range(0.17,0.95)
		var size := _rng.randf_range(0.27,0.46)*(1.0-0.65*t*t)
		_leaf(p,dir.normalized(),out,size,attrs)
		last = p

# Forked shoulders, a raised central vein and two differently lit halves.
func _leaf(p: Vector3, axis: Vector3, face: Vector3, size: float, attrs: PackedFloat32Array) -> void:
	var across := axis.cross(face).normalized()*size
	var stalk := axis*size
	var mid := p+stalk*0.4+face*size*0.26
	var tip := p+stalk+face*size*0.13
	var base := Color("21401e").lerp(Color("6b8134"),_rng.randf()).srgb_to_linear()
	for side: float in [-1.0,1.0]:
		var shoulder := p+across*side*0.36+face*size*0.09
		var edge := p+across*side*0.46+stalk*0.48+face*size*0.12
		var n := (face+across.normalized()*side*0.47+Vector3.UP*0.35).normalized()
		Growth.emit(_faces,[mid,p,shoulder,edge,tip],n,base,attrs)
		Growth.emit(_faces,[p,mid+face*0.006,mid+across*side*0.033+face*0.006],face,base*1.65,attrs)
