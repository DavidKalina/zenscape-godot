extends RefCounted
## Follow the four Nahanni channels through the terrain warp. Keep the
## terrain water at junctions, at the lake mouths and under the rapids.
const Gorge = preload("res://scripts/endless/world/nahanni/gorge.gd")
const Rapid = preload("res://scripts/endless/world/nahanni/rapid.gd")
const SEA_Y := preload("res://scripts/endless/land_field.gd").SEA_Y
const STEP := 5.0
const ACROSS := 8
const ROWS := 84

static func build(parent: Node3D, field: RefCounted, ground: ShaderMaterial) -> void:
	if field.rivers <= 0.0: return
	var grain: Texture2D = ground.get_shader_parameter("river_live_height")
	if grain == null: return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/nahanni_river.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.render_priority = -8
	var land: Dictionary = field.world.land
	for branch in 4:
		var line := Gorge.line_of(land.vale,branch)
		if line.size() < 2: continue
		var path := PackedVector2Array()
		var levels := PackedVector2Array()
		var way := 0.0
		while way < line[-1].z:
			var p := Gorge.to_world(Gorge.at_way(line,way)[0],field.seed,land.vale_warp)
			field.height(p.x,p.y)
			var width: float = field.last_river_w
			var y: float = field.last_river_y
			var wet := is_finite(y) and y > SEA_Y+1.5 and width > 2.0
			# Never stretch a surface down a waterfall or across a dry gap.
			if not wet or (not levels.is_empty() and absf(y-levels[-1].x) > 3.5):
				_reach(parent,field,mat,path,levels)
				path.clear()
				levels.clear()
			if wet:
				path.append(p)
				levels.append(Vector2(y,width))
			way += STEP
		_reach(parent,field,mat,path,levels)

# Measure both banks just inside the channel. The warp can stretch one
# side of a bend more than the other.
static func _edge(field: RefCounted, p: Vector2, side: Vector2, level: Vector2) -> Vector2:
	var q := p+side*(0.8*level.y)
	field.height(q.x,q.y)
	var scale := clampf(level.y/maxf(absf(field.last_river_r),0.01),0.85,1.6)
	var rise: float = field.last_river_y-level.x
	return Vector2(level.y*0.8,clampf(rise,-1.5,1.5) if is_finite(rise) else 0.0)*scale

static func _reach(parent: Node3D, field: RefCounted, mat: ShaderMaterial,
		path: PackedVector2Array, levels: PackedVector2Array) -> void:
	if path.size() < 5: return
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var banks := PackedVector2Array()
	var currents := PackedColorArray()
	var indices := PackedInt32Array()
	var distance := 0.0
	var heading := 0.0
	var last := path.size()-1
	for j in path.size():
		var p := path[j]
		if j > 0: distance += p.distance_to(path[j-1])
		# Smooth the cross-section direction through tight switchbacks.
		var tangent := (path[mini(j+3,last)]-path[maxi(j-3,0)]).normalized()
		heading += angle_difference(heading,atan2(tangent.x,-tangent.y))
		var side := Vector2(-tangent.y,tangent.x)
		var level := levels[j]
		var left := _edge(field,p,-side,level)
		var right := _edge(field,p,side,level)
		# Average the grade over 50 m so a single gravel bar doesn't
		# churn an otherwise quiet reach. Leave the upper rapid its own foam.
		var a := maxi(0,j-5)
		var b := mini(last,j+5)
		var slope := (levels[a].x-levels[b].x)/((b-a)*STEP)
		var run := smoothstep(0.025,0.085,slope)
		var fade := smoothstep(0.0,48.0,mini(j,last-j)*STEP)
		var rapid := Rapid.START+Vector2.UP*clampf(Rapid.START.y-p.y,0.0,Rapid.LENGTH)
		fade *= smoothstep(12.0,38.0,p.distance_to(rapid))
		for i in ACROSS+1:
			var u := 2.0*i/ACROSS-1.0
			var edge := left if u < 0.0 else right
			var at := p+side*edge.x*u
			var v := verts.size()
			verts.append(Vector3(at.x,level.x+absf(u)*edge.y,at.y))
			uv.append(Vector2(u*level.y,distance))
			banks.append(Vector2(edge.x*(1.0-absf(u)),heading))
			currents.append(Color(run,fade,0.0))
			if i > 0 and j > 0:
				var start := v-ACROSS-2
				indices.append_array(PackedInt32Array([start,v-1,v,start,v,start+1]))
		# Share the last row exactly across culling boundaries. Distance
		# and flow coordinates continue uninterrupted through each bend.
		if j > 0 and (j%ROWS == 0 or j == last):
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_TEX_UV] = uv
			arrays[Mesh.ARRAY_TEX_UV2] = banks
			arrays[Mesh.ARRAY_COLOR] = currents
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var sheet := MeshInstance3D.new()
			sheet.mesh = mesh
			sheet.material_override = mat
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sheet.visibility_range_end = 1400.0
			parent.add_child(sheet)
			verts = verts.slice(-ACROSS-1)
			uv = uv.slice(-ACROSS-1)
			banks = banks.slice(-ACROSS-1)
			currents = currents.slice(-ACROSS-1)
			indices = PackedInt32Array()
