extends RefCounted
## Two old cameras in centimetres. One draw per prop, with a single
## shared lens design. The flash and moving rig stay in park_camera.gd.
const BRASS := Color("d69b4ab0")
const RIM := Color("fbda8ab0")
const COPPER := Color("965926b0")
const STEEL := Color("383638b0")
const IVORY := Color("e5d4aeb0")
const WOOD := Color("a45a3150")
const HIDE := Color("4f272100")
const INK := Color("24233200")
const LEATHER := Color("253f4300")
const GLASS := Color("1c5565")
const UP := Basis(Vector3.RIGHT,-PI*0.5)
static var _handheld: ArrayMesh
var _st := SurfaceTool.new()

var _glass_center := Vector3.ZERO
var _glass_radius := 1.0

static func mount(parent: Node3D, field = null) -> void:
	if _handheld == null: _handheld = new()._build()
	var prop := MeshInstance3D.new()
	prop.mesh = new()._build(parent,field) if field != null else _handheld
	parent.add_child(prop)

func _build(tripod: Node3D = null, field = null) -> ArrayMesh:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/field_camera.gdshader")
	_st.set_material(finish)
	if tripod != null: _plate_camera(tripod,field)
	else: _rangefinder()
	_st.index()
	return _st.commit()

func _rangefinder() -> void:
	_box(Vector3.ZERO,Vector3(45,26,19),4.0,LEATHER)
	_box(Vector3(0,-12,0),Vector3(45,3,19.4),1.4,COPPER)
	_box(Vector3(0,11,0),Vector3(46,6,20),2.8,IVORY)
	_box(Vector3(-6,18,0),Vector3(16,10,12),2,STEEL)
	_box(Vector3(-6,18,6),Vector3(13,6,2),0.9,IVORY)
	_disc(Vector3(14,14,0),4,2,STEEL,UP)
	_disc(Vector3(14,16,0),3,2,BRASS,UP)
	_disc(Vector3(-18,14,0),3,2,IVORY,UP)
	_disc(Vector3(16,4,9.5),2.2,0.7,COPPER)
	_lens(Vector3(0,-1,9),1.0)

func _plate_camera(tripod: Node3D, field) -> void:
	# Sliding timber legs with brass collars, ferrules and pivot bolts.
	for foot: Vector3 in [Vector3(-49,0,31),Vector3(49,0,31),Vector3(-22,0,-56)]:
		var point := tripod.to_global(foot)
		foot.y = (field.height(point.x,point.z)-point.y)*100.0-4.0
		var top := Vector3(foot.x*0.19,144,foot.z*0.19)
		var leg := Basis(Quaternion(Vector3.BACK,foot.direction_to(top)))
		var length := top.distance_to(foot)
		_box(foot.lerp(top,0.33),Vector3(5,6,length*0.66),1.2,WOOD,leg)
		for side in [-1.0,1.0]:
			_box(foot.lerp(top,0.73)+leg.x*3.5*side,Vector3(3.5,7,length*0.55),1,WOOD,leg)
		for f in [0.47,0.62,0.96]:
			_box(foot.lerp(top,f),Vector3(12,9,5),1,BRASS,leg)
		_disc(foot,4.6,21,STEEL,leg)
	_disc(Vector3(0,139,0),18,6,STEEL,UP)
	_disc(Vector3(0,145,0),15,5,BRASS,UP)
	_box(Vector3(0,152,0),Vector3(64,6,68),2,WOOD)
	# Dark accordion bellows and hardwood standards.
	for i in 6:
		var r := 52.0-i*1.2
		_box(Vector3(0,180,-14+5*i),Vector3(r,r-6,6),4,HIDE)
	_box(Vector3(0,180,-24),Vector3(69,53,14),3.8,WOOD)
	_box(Vector3(0,180,20),Vector3(55,48,10),3,WOOD)
	_box(Vector3(0,180,25),Vector3(46,40,2),1.5,LEATHER)
	_box(Vector3(0,180,-31),Vector3(60,44,2),1.5,HIDE)
	for side in [-1,1]:
		_box(Vector3(27*side,154,0),Vector3(3,3,67),0.8,BRASS)
		_box(Vector3(30*side,180,20),Vector3(5,52,7),1.4,BRASS)
		_disc(Vector3(31*side,165,20),5,5,STEEL,Basis(Vector3.UP,side*PI*0.5))
		for y in [158,202]:
			_box(Vector3(30*side,y,-24),Vector3(10,8,15),1.5,BRASS)
			_disc(Vector3(24*side,y,25),1.5,0.7,RIM)
	_box(Vector3(-10,210,-23),Vector3(16,10,12),2,STEEL)
	_box(Vector3(-10,210,-17),Vector3(11,6,2),1,IVORY)
	_lens(Vector3(0,180,26),1.45)

func _lens(at: Vector3, s: float) -> void:
	# Glass sits behind the raised black bezel and a thin brass lip.
	for row in [[13,2,COPPER],[11,3,STEEL],[12,3,BRASS],[12.3,0.6,RIM],
			[11,3,INK],[12,2,BRASS],[11,1.3,STEEL],[10,0.5,COPPER],[9.7,0.4,INK]]:
		_disc(at,row[0]*s,row[1]*s,row[2],Basis.IDENTITY,40)
		at.z += row[1]*s
	_glass_center = at
	_glass_radius = 8.9*s
	_disc(at,_glass_radius,0.2*s,GLASS,Basis.IDENTITY,40)

func _disc(at: Vector3, radius: float, depth: float, tint: Color, axis := Basis.IDENTITY, sides := 12) -> void:
	var ring := PackedVector3Array()
	for i in sides:
		var a := TAU*i/sides
		ring.append(Vector3(cos(a),sin(a),0)*radius)
	_extrude(at+axis.z*depth*0.5,axis,ring,depth,tint,0.0)

# Rounded rectangle in the XY plane with a rubbed bevel around each rim.
func _box(at: Vector3, size: Vector3, radius: float, tint: Color, axis := Basis.IDENTITY) -> void:
	var ring := PackedVector3Array()
	for corner in 4:
		var center := Vector3(size.x*0.5-radius,size.y*0.5-radius,0)
		if corner in [1,2]: center.x = -center.x
		if corner >= 2: center.y = -center.y
		for i in 4:
			var a := PI*0.5*(corner+i/3.0)
			ring.append(center+Vector3(cos(a),sin(a),0)*radius)
	_extrude(at,axis,ring,size.z,tint,minf(radius*0.6,size.z*0.42))

func _extrude(at: Vector3, axis: Basis, ring: PackedVector3Array, depth: float, tint: Color, bevel: float) -> void:
	var back := at-axis.z*depth*0.5
	var face := at+axis.z*depth*0.5
	var edge := Color(tint.lightened(0.15),tint.a)
	for i in ring.size():
		var a := axis*ring[i-1]
		var b := axis*ring[i]
		var p := a
		var q := b
		if bevel > 0.0:
			p -= a.normalized()*bevel
			q -= b.normalized()*bevel
			var z := axis.z*bevel
			_quad(back+p,back+a+z,back+b+z,back+q,edge)
			_quad(face+a-z,face+p,face+q,face+b-z,edge)
		_quad(back+a+axis.z*bevel,face+a-axis.z*bevel,face+b-axis.z*bevel,back+b+axis.z*bevel,tint)
		_tri(face,face+q,face+p,tint)
		_tri(back,back+p,back+q,tint)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(a,b,c,tint)
	_tri(a,c,d,tint)

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	_st.set_normal(normal)
	_st.set_color(Color(tint.srgb_to_linear(),tint.a))
	for v: Vector3 in [a,b,c]:
		_st.set_uv(Vector2(v.x if absf(normal.z)>absf(normal.x) else v.z,v.y))
		_st.set_uv2(Vector2(v.x-_glass_center.x,v.y-_glass_center.y)/_glass_radius if tint == GLASS else Vector2.ZERO)
		_st.add_vertex(v)
