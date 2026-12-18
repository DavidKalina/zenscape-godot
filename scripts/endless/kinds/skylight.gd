extends RefCounted
## The Skylight at (1500, 1400). All lengths in metres above the sea.
## The field owns the seabed. This closed annulus owns the overhang.
const Drums = preload("res://scripts/endless/rocks/drums.gd")
const BoxSolid = preload("res://scripts/endless/box_solid.gd")
const STONE := Color(0.30,0.32,0.37,0.0)
const TURF := Color(0.43,0.72,0.39,1.0)
const SPOKES := 132
const BANDS := 17
var rng := RandomNumberGenerator.new()
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var boxes := []

static func build(site: Dictionary) -> Node3D:
	if site.field.isles() == null: return null
	var cave := new()
	cave.rng.seed = 6129
	cave._vault(site)
	cave._joints()
	var root := cave.finish_rock(site)
	cave._beam(root)
	return root

func finish_rock(site: Dictionary) -> Node3D:
	var root := Node3D.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if site.ground is ShaderMaterial:
		var mat := Drums.turf(site.ground)
		mat.set_shader_parameter("rock_up",0.43)
		mat.set_shader_parameter("thin_up",0.65)
		mat.set_shader_parameter("sod_tint",Vector3.ONE)
		mat.set_shader_parameter("vertex_hue",0.32)
		mat.set_shader_parameter("rock_tint",Vector3(0.59,0.69,0.79))
		mesh.surface_set_material(0,mat)
	var rock := MeshInstance3D.new()
	rock.mesh = mesh
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	rock.visibility_range_end = 5200.0
	root.add_child(rock)
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(verts)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	body.collision_mask = 0
	root.add_child(body)
	root.set_meta("solid",{"g":BoxSolid.build(boxes),"reach":304.0})
	_plant(root)
	return root

func _beam(root: Node3D) -> void:
	var light := MeshInstance3D.new()
	var volume := BoxMesh.new()
	volume.size = Vector3(258,112,258)
	var beam := ShaderMaterial.new()
	beam.shader = preload("res://shaders/skylight.gdshader")
	beam.render_priority = 5
	volume.material = beam
	light.mesh = volume
	light.position.y = 56
	light.visibility_range_end = 850.0
	light.visibility_range_end_margin = 150.0
	light.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(light)

func _tri(a: Vector3,b: Vector3,c: Vector3,paint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for v: Vector3 in [a,b,c]:
		verts.append(v)
		normals.append(normal)
		colors.append(paint)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint:=STONE) -> void:
	_tri(a,b,c,paint)
	_tri(c,d,a,paint)

func _turf(top: PackedVector3Array,up: PackedVector3Array,a: int,b: int,c: int,d: int) -> void:
	for k: int in [a,b,c,c,d,a]:
		verts.append(top[k])
		normals.append(up[k])
		colors.append(TURF)

# Blend the light along the cliff between adjacent roof samples, keeping
# a hard break at the grass and the underside of the arch.
func _rim(base: PackedVector3Array,top: PackedVector3Array,prev: int,a: int,b: int,next: int) -> void:
	var na := (top[a]-base[a]).cross(top[b]-top[prev]).normalized()
	var nb := (top[b]-base[b]).cross(top[next]-top[a]).normalized()
	var start := verts.size()
	_quad(base[a],base[b],top[b],top[a])
	for k in 6:
		normals[start+k] = normals[start+k].lerp(na if k in [0,4,5] else nb,0.82).normalized()

# The three sea gates rise to different spring heights. Positive values
# are clear air above the tide. Negative values bury the ribs in the bed.
static func _soffit(q: Vector2) -> float:
	var x := q.x
	var z := q.y
	var centre := x+60.0+3.6*sin(z*0.047)
	var half_span := lerpf(48.0,36.0,smoothstep(-119,54,z))
	var through := (71.0-15.0*smoothstep(-135,82,z))*(1.0-pow(absf(centre)/half_span,2.45))
	var west := 64.0*(1.0-pow(absf(z-26.0)/40.0,2.45)) if x < -38 else -18.0
	var radius := Vector2(x+0.17*z,z*1.16).length()
	var hall := 93.0-0.022*pow(maxf(0.0,radius-54.0),2.0)
	return maxf(hall,maxf(west,through))

func _vault(site: Dictionary) -> void:
	var up := PackedVector3Array()
	var top := PackedVector3Array()
	var base := PackedVector3Array()
	for i in SPOKES:
		var a := TAU*i/SPOKES
		var d := Vector2.from_angle(a)
		var eye := d*Vector2(72,65)*(1.0+0.06*sin(5*a)+0.041*sin(9*a+0.5)+rng.randf_range(-0.011,0.011))
		var reach := Vector2(209 if d.x>0 else 159,147 if d.y>0 else 223)
		var edge := d*reach*(1.0+0.046*cos(7*a)+0.041*sin(4*a)+rng.randf_range(-0.027,0.027))
		var ground := float(site.field.height(edge.x+site.x,edge.y+site.z))-float(site.y)
		for k in BANDS+1:
			var t := float(k)/BANDS
			var q := eye.lerp(edge,t)+d.orthogonal()*rng.randf_range(-1.25,1.25)*smoothstep(0.0,0.15,t)
			var crest := 118.0-0.103*q.y+0.067*q.x+5.0*sin(q.x*0.049+q.y*0.03)+3.0*cos(q.y*0.085)
			# Rise into the fort's hill on the inland side.
			var hill := 1.0-smoothstep(65,188,q.distance_to(Vector2(89,-157)))
			crest = lerpf(crest,159.0,hill)
			crest -= 12.0*smoothstep(0.75,1.0,t)+6.0*(1.0-smoothstep(0,0.25,t))
			if ground>82.0 and d.x>-0.24:
				crest = lerpf(crest,clampf(ground-2.0,crest-12.0,crest+22.0),smoothstep(0.36,1.0,t)*smoothstep(-0.24,0.18,d.x))
			crest += rng.randf_range(-0.42,0.42)
			var low := clampf(_soffit(q)+rng.randf_range(-2.9,2.9)+3.5*sin(a*17.0),-21.0,crest-13.0)
			top.append(Vector3(q.x,crest,q.y))
			base.append(Vector3(q.x,low,q.y))
	# Smooth the turf continuously around the lip.
	for i in SPOKES:
		for j in BANDS+1:
			var p := i*(BANDS+1)+j
			var radial := top[p+mini(2,BANDS-j)]-top[p-mini(2,j)]
			var tangent := top[(p+BANDS+1)%top.size()]-top[p-BANDS-1]
			up.append(tangent.cross(radial).normalized())
	for i in SPOKES:
		var a := i*(BANDS+1)
		var b := ((i+1)%SPOKES)*(BANDS+1)
		_rim(base,top,(b+BANDS+1)%top.size(),b,a,a-BANDS-1)
		for j in BANDS:
			var u := a+j
			var v := b+j
			_turf(top,up,u,u+1,v+1,v)
			_quad(base[u],base[v],base[v+1],base[u+1])
			# Subdivide steep cells to follow the curve at the gate jambs.
			_cell(base[u],base[u+1],base[v+1],base[v],top[u],top[u+1],top[v+1],top[v])
		a += BANDS
		b += BANDS
		_quad(top[a],base[a],base[b],top[b])

func _cell(a: Vector3,b: Vector3,c: Vector3,d: Vector3,e: Vector3,f: Vector3,g: Vector3,h: Vector3) -> void:
	var slices := 3 if maxf(absf(a.y-c.y),absf(b.y-d.y))>8 else 2
	for i in slices:
		var t := float(i)/slices
		var s := float(i+1)/slices
		var l := a.lerp(b,t)
		var r := d.lerp(c,t)
		var m := a.lerp(b,s)
		var n := d.lerp(c,s)
		for j in slices:
			var u := float(j)/slices
			var v := float(j+1)/slices
			var box := AABB(l.lerp(r,u),Vector3.ZERO)
			box = box.expand(m.lerp(n,u)).expand(m.lerp(n,v)).expand(l.lerp(r,v))
			var upper := e.lerp(f,(s+t)*0.5).lerp(h.lerp(g,(s+t)*0.5),(u+v)*0.5)
			box.size.y = upper.y-box.position.y
			boxes.append(box)

# Joints break into short, wet stacks at the water and tall fluted
# buttresses at the spring of the arches.
func _joints() -> void:
	for i in 94:
		var dir := Vector2.from_angle(TAU*i/94)
		var q := dir*Vector2(104,89)
		q.x -= 0.17*q.y
		if absf(q.x+60)<45.0 or (q.x < -44 and absf(q.y-26)<42): continue
		_bank(q,dir,rng.randf_range(49,93))
	for i in 23:
		var z := rng.randf_range(-191,-103)
		var side := 1.0 if i%2==0 else -1.0
		_bank(Vector2(-60+side*48,z),Vector2(side,0),rng.randf_range(49,84))
	for q: Vector2 in [Vector2(-107,-31),Vector2(-115,82),Vector2(-17,106),Vector2(-109,-128),Vector2(9,-88)]:
		_bank(q,q.normalized(),91.0)
	# Skerries and massive, stepped feet below the western and southern mouths.
	for q: Vector2 in [Vector2(-129,76),Vector2(-149,-23),Vector2(-110,92),Vector2(-22,125),Vector2(16,115),Vector2(-115,-143),Vector2(-7,-181)]:
		for j in 13:
			var p := q+Vector2(rng.randfn()*9,rng.randfn()*9)
			if absf(p.x+60)<25.0 or (p.x < -44 and absf(p.y-26)<25): continue
			_column(p,-12.0,54.0/(1+j*0.65),rng.randf_range(6.0,12.0),(q-p)*0.55)
	# Break the ring of upright joints into alternating shelves and gaps.
	for i in 78:
		var a := i*TAU/78
		var d := Vector2.from_angle(a)
		var p := d*Vector2(75,68)*(1.0+0.06*sin(5*a)+0.041*sin(9*a+0.5))
		var bed := 0.55*sin(5*a+1.4)+0.45*cos(8*a)
		if bed < -0.32: continue
		_column(p, rng.randf_range(70,85),rng.randf_range(94,100)+bed*5.0-0.1*p.y, rng.randf_range(6,10), d*3.0)
		if bed>0.28:
			_column(p-d*5, rng.randf_range(70,83),rng.randf_range(87,99),rng.randf_range(3,6),d*2.0)

func _bank(q: Vector2,d: Vector2,height: float) -> void:
	for i in 5:
		var p := q-d*i*5.4+d.orthogonal()*rng.randf_range(-5.6,5.6)
		if absf(p.x+60.0)<25 or (p.x < -44 and absf(p.y-26)<24): continue
		var h := minf(86.0,height*pow(1.0-i*0.218,1.7)*rng.randf_range(0.67,1.21))
		_column(p,-9,h,rng.randf_range(4.3,9.1),d*minf(7.0,h*0.16))

func _column(q: Vector2,lo: float,hi: float,radius: float,rake: Vector2) -> void:
	var cuts := PackedVector2Array()
	var phase := rng.randf()*TAU
	for i in 6:
		cuts.append(Vector2.from_angle(phase+i*TAU/6+rng.randf_range(-0.21,0.21))*radius*rng.randf_range(0.82,1.08))
	var prev := PackedVector3Array()
	for t: float in [0.0,0.4,0.88,1.0]:
		var ring := PackedVector3Array()
		var size := (1.0-0.15*t if t<1 else 0.67)*rng.randf_range(0.96,1.04)
		for cut: Vector2 in cuts:
			var p := q+cut*size+rake*t
			ring.append(Vector3(p.x,lerpf(lo,hi,t)+rng.randf_range(-0.45,0.45),p.y))
		if not prev.is_empty():
			for j in 6:
				var k := (j+1)%6
				_quad(prev[j],prev[k],ring[k],ring[j])
		prev = ring
	var cap := Vector3(q.x+rake.x,hi+0.44,q.y+rake.y)
	for i in 6:
		_tri(cap,prev[i],prev[(i+1)%6],STONE)
	var foot := Vector3(q.x,lo,q.y)
	for i in 3:
		var c := foot+Vector3(rake.x,hi-lo,rake.y)*((i+0.5)/3.0)
		var r := radius*(0.8-0.06*i)
		var extent := Vector3(r,(hi-lo)/6.0,r)
		boxes.append(AABB(c-extent,extent*2.0))

# Sample the actual roof triangles. Inset each root from the edge so
# the short grass follows the slope all the way to the lip.
func _plant(root: Node3D) -> void:
	const Tuft = preload("res://scripts/grass_tuft_mesh.gd")
	var args := preload("res://scripts/launch_args.gd").user_args()
	if "--no-grass" in args: return
	var grass: Array[Transform3D] = []
	for i in range(0,verts.size(),3):
		if colors[i].a == 0.0: continue
		var a := verts[i]
		var ab := verts[i+1]-a
		var ac := verts[i+2]-a
		var face := ac.cross(ab)
		if face.normalized().y < 0.68: continue
		var count := mini(5,floori(face.y*0.46+rng.randf()))
		for j in count:
			var u := rng.randf()
			var v := rng.randf()
			if u+v>1.0:
				u = 1.0-u
				v = 1.0-v
			var at := a+ab*(0.06+0.82*u)+ac*(0.06+0.82*v)
			grass.append(_pose(at-Vector3.UP*0.045,rng.randf_range(0.65,1.20)))
	var base := Color("406231").srgb_to_linear()
	var tip := Color("acc947").srgb_to_linear()
	var tuft := Tuft.build_lite(base,tip)
	var blades := ShaderMaterial.new()
	blades.shader = preload("res://shaders/reference_surface.gdshader")
	blades.set_shader_parameter("sway_enabled",true)
	blades.set_shader_parameter("sway_shape",Vector4(0,0.5,0.06,0.04))
	Tuft.dress(blades,tuft)
	blades.set_shader_parameter("grass_ground_pull",0.82)
	blades.set_shader_parameter("grass_tip_glow",0.06)
	blades.set_shader_parameter("base_color",Color(0.68,0.67,0.56))
	_patches(root,tuft,blades,grass)

func _pose(at: Vector3,s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),at)

# The painted turf takes over beyond the short blades.
const PATCH := 56.0

func _patches(root: Node3D,mesh: Mesh,mat: ShaderMaterial,poses: Array[Transform3D]) -> void:
	var groups := {}
	for pose in poses:
		var cell := Vector3i((pose.origin / PATCH).floor())
		if not groups.has(cell): groups[cell] = []
		groups[cell].append(pose)
	mat.set_shader_parameter("lod_band_on",true)
	mat.set_shader_parameter("lod_band",Vector2(0,58))
	mat.set_shader_parameter("lod_fade",Vector2(0,20))
	for group: Array in groups.values():
		_batch(root,mesh,mat,group)

func _batch(root: Node3D,mesh: Mesh,mat: Material,poses: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size(): mm.set_instance_transform(i,poses[i])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.material_override = mat
	batch.visibility_range_end = 78.0+PATCH*0.87
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(batch)
