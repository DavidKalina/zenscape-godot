extends RefCounted
## Distance-only shelves. Sample the streamed geometry while the worker
## still has it. Instances belong to the same chunk or bank as their roots.
const GROUP := &"isles_outcrops"
var enabled := false
var mesh: ArrayMesh

func _init(stone: ShaderMaterial) -> void:
	# A tall fractured rib with a shorter shoulder and a broken foot.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rib(st,Vector3.ZERO,Vector3(0.56,1.0,0.53),0.10)
	_rib(st,Vector3(-0.41,-0.20,-0.09),Vector3(0.32,0.76,0.51),-0.07)
	_rib(st,Vector3(0.25,-0.38,-0.045),Vector3(0.55,0.49,0.43),0.37)
	st.index()
	mesh = st.commit()
	mesh.surface_set_material(0,stone)

# Ring coordinates are across and out of the wall. The top slopes back
# into it, the lower end is under the surface.
static func _rib(st: SurfaceTool, at: Vector3, size: Vector3, rake: float) -> void:
	var section := [Vector2(-1,-0.8),Vector2(-0.86,0.55),Vector2(-0.29,1.0),
		Vector2(0.53,0.86),Vector2(1.0,0.32),Vector2(0.76,-0.9)]
	var prev: Array[Vector3] = []
	for level: Vector3 in [Vector3(-1.0,0.50,-0.88),Vector3(-0.16,1.0,0.0),Vector3(0.72,0.85,-0.28)]:
		var ring: Array[Vector3] = []
		for v: Vector2 in section:
			var y := level.x - 0.17*v.y + 0.12*v.x
			ring.append(at + size * Vector3(v.x*level.y + rake*y,y,v.y*level.y + level.z))
		for i in ring.size():
			if not prev.is_empty():
				_face(st,prev[i-1],ring[i],prev[i])
				_face(st,ring[i],prev[i-1],ring[i-1])
			if i >= 2:
				if prev.is_empty(): _face(st,ring[0],ring[i-1],ring[i])
				elif level.x > 0.0: _face(st,ring[0],ring[i],ring[i-1])
		prev = ring

static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_normal((c-a).cross(b-a).normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

# Keep the same eight-metre grid through changes of terrain LOD.
static func terrain(made: Dictionary, origin: Vector3, cells: int, step: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var verts: PackedVector3Array = made.verts
	var normals: PackedVector3Array = made.normals
	var stride := roundi(8.0/step)
	for row in range(0,cells,stride):
		for col in range(0,cells,stride):
			var i := row*(cells+1)+col
			var n := normals[i]
			if n.y >= 0.52 or verts[i].y < -29.0: continue
			# Keep the shoulder tucked into the rise behind it. Where the
			# land levels off, leave only a low, split lip at the skyline.
			var x := clampi(col-roundi(n.x*stride*2),0,cells)
			var z := clampi(row-roundi(n.z*stride*2),0,cells)
			var rise := verts[z*(cells+1)+x].y-verts[i].y
			_place(result,verts[i],n,origin,4.0+maxf(rise,0.0))
	return result

# Coastal templates have irregular spacing. Keep one candidate per box,
# including several at different heights on a vertical wall.
static func bank(arrays: Array, origin: Vector3) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var seen := {}
	for i in range(0,verts.size(),5):
		if normals[i].y > 0.5 or normals[i].y < -0.1: continue
		var cell := Vector3i((verts[i]/15.0).floor())
		if seen.has(cell): continue
		seen[cell] = true
		_place(result,verts[i],normals[i],origin,10.0)
	return result

static func _place(result: Array[Transform3D], p: Vector3, n: Vector3, origin: Vector3, limit: float) -> void:
	var world := p+origin
	if world.y < -29.0 or world.x >= 4500.0: return
	var h := hash(Vector2i(roundi(world.x),roundi(world.z)))
	if (h & 255) > 109: return
	var width := 5.0 + float((h >> 8) & 255)*0.055
	var height := minf(limit,6.0 + float((h >> 16) & 255)*0.061)
	var depth := minf(5.0+height,6.0 + float((h >> 24) & 255)*0.034)
	# A common lean per stretch of wall, with small local breaks.
	var roll := 0.22*sin(world.x*0.034 + world.z*0.025) + float(h & 31)*0.012-0.18
	var axis := n.normalized()
	var across := Vector3.UP.cross(axis).normalized()
	var basis := Basis(across,axis.cross(across),axis).rotated(axis,roll)
	result.append(Transform3D(basis.scaled_local(Vector3(width,height,depth)),p))

func attach(parent: Node3D, roots: Array[Transform3D]) -> void:
	if roots.is_empty(): return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = roots.size()
	for i in roots.size(): batch.set_instance_transform(i,roots[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Outcrops"
	node.multimesh = batch
	node.visible = enabled
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group(GROUP)
	parent.add_child(node)
