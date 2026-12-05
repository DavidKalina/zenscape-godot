extends RefCounted
## The isle kit's cheap ivy (docs/design/isle-kit/spec-isle-kit-bake.md): the
## code kit's growth surface (scripts/ruin_growth.gd: stems, leaves, curtains,
## mats, moss) gathered into leaf cards of the ivy atlas
## (art/blender/ivy_cards/, assets/textures/ivy_cards.png), drawn by the same
## growth shader (shaders/ruin_growth.gdshader, cut out, opaque) so it sways,
## parts and lights as the code ivy does.
##
## The growth's triangles are binned in cubes (one bin a kind: pressed to a
## face, hanging free, lying on a top), the cube grown until the bins are no
## more than the cards asked for. Each bin becomes a card over the
## bin's own spread (a hanging bin two, crossed): a pressed bin's lie on its face, a hanging bin's
## stand across its row of strands, a top's lie flat. Each corner takes the
## sway data (UV, UV2, CUSTOM0) of the growth vertex nearest it, so a
## curtain's card swings from its root as the strands did; its colour is the
## bin's mean.

const RuinGrowth = preload("res://scripts/ruin_growth.gd")

enum {PRESSED,HANGING,FLAT}

## How far a card stands out of its bin's spread, each way (share), and its
## least size (m).
const PAD := 0.12
const LEAST := 0.18
## A card at least this share of its bin's cube each way.
const FILL := 0.8
## A card no thinner than this share of its length.
const ASPECT := 0.45
## Off the stone (m) for a pressed card.
const LIFT := 0.04

## The cards (one ArrayMesh surface, the growth shader's format and
## material) for `growth` (a growth surface's arrays), in at most `budget`
## triangles (two a card: a hanging bin two crossed cards, the rest one).
static func make(growth: Array, budget: int, seed_value: int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if growth.is_empty() or growth[Mesh.ARRAY_VERTEX] == null: return mesh
	var v: PackedVector3Array = growth[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = growth[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = growth[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = growth[Mesh.ARRAY_TEX_UV2]
	var cu: PackedFloat32Array = growth[Mesh.ARRAY_CUSTOM0]
	var order := PackedInt32Array()
	var idx: Variant = growth[Mesh.ARRAY_INDEX]
	if idx != null and (idx as PackedInt32Array).size() > 0: order = idx
	else:
		order.resize(v.size())
		for i in range(v.size()): order[i] = i
	# Each triangle: its middle, area and kind.
	var tri_count := order.size()/3
	var mids := PackedVector3Array()
	var areas := PackedFloat32Array()
	var kinds := PackedInt32Array()
	mids.resize(tri_count)
	areas.resize(tri_count)
	kinds.resize(tri_count)
	for t in range(tri_count):
		var a := order[t*3]
		var p0 := v[a]
		var p1 := v[order[t*3+1]]
		var p2 := v[order[t*3+2]]
		mids[t] = (p0+p1+p2)/3.0
		areas[t] = maxf((p1-p0).cross(p2-p0).length()*0.5,1e-6)
		var ox := cu[a*4]
		var oz := cu[a*4+1]
		var free := cu[a*4+2]
		if Vector2(ox,oz).length() > 0.1 and free < 0.5: kinds[t] = PRESSED
		elif uv[a].y > 0.01: kinds[t] = HANGING
		else: kinds[t] = FLAT
	# The cube: the smallest whose bins come to no more than `target`.
	var lo := 0.05
	var hi := 6.0
	for _i in range(22):
		var s := (lo+hi)*0.5
		if _cost(_bins(mids,kinds,s)) > budget: lo = s
		else: hi = s
	var bins := _bins(mids,kinds,hi)
	var per_kind := [0,0,0]
	for t in range(tri_count): per_kind[kinds[t]] += 1
	print("IVY_CARDS cube %.2f m, %d bins; growth triangles pressed %d hanging %d flat %d" % [hi,bins.size(),per_kind[0],per_kind[1],per_kind[2]])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := RuinGrowth.Faces.new()
	var keys := bins.keys()
	keys.sort()
	for key: Vector4i in keys:
		_card(out,bins[key],key.w,hi,order,v,c,uv,uv2,cu,mids,areas,rng)
	if out.is_empty(): return mesh
	var arrays := out.arrays()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},RuinGrowth.FORMAT)
	mesh.surface_set_material(0,RuinGrowth.material())
	return mesh

## The triangles bins come to.
static func _cost(bins: Dictionary) -> int:
	var n := 0
	for key: Vector4i in bins: n += 4 if key.w == HANGING else 2
	return n

static func _bins(mids: PackedVector3Array, kinds: PackedInt32Array, s: float) -> Dictionary:
	var bins := {}
	for t in range(mids.size()):
		var m := mids[t]/s
		var key := Vector4i(floori(m.x),floori(m.y),floori(m.z),kinds[t])
		if bins.has(key): (bins[key] as PackedInt32Array).append(t)
		else: bins[key] = PackedInt32Array([t])
	return bins

## One bin's card into `out`.
static func _card(out: RefCounted, tris: PackedInt32Array, kind: int, cube: float, order: PackedInt32Array, v: PackedVector3Array, c: PackedColorArray,
		uv: PackedVector2Array, uv2: PackedVector2Array, cu: PackedFloat32Array, mids: PackedVector3Array, areas: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	var total := 0.0
	var centre := Vector3.ZERO
	var colour := Color(0,0,0,0)
	var face := Vector2.ZERO
	for t: int in tris:
		var w := areas[t]
		total += w
		centre += mids[t]*w
		for k in range(3):
			var i := order[t*3+k]
			colour += c[i]*(w/3.0)
			face += Vector2(cu[i*4],cu[i*4+1])*(w/3.0)
	centre /= total
	colour /= total
	# Its plane: (across, down) and the way it faces.
	var normal: Vector3
	var across: Vector3
	var axis := Vector3.DOWN
	match kind:
		PRESSED:
			normal = Vector3(face.x,0.0,face.y).normalized()
			if normal.length() < 0.5: normal = Vector3.FORWARD
			across = axis.cross(normal).normalized()
		HANGING:
			across = _spread_xz(tris,order,v,centre)
			normal = across.cross(axis).normalized()
		_:
			normal = Vector3.UP
			across = _spread_xz(tris,order,v,centre)
			axis = normal.cross(across).normalized()
	# Its spread on the plane.
	var a0 := INF
	var a1 := -INF
	var b0 := INF
	var b1 := -INF
	for t: int in tris:
		for k in range(3):
			var d := v[order[t*3+k]]-centre
			a0 = minf(a0,d.dot(across))
			a1 = maxf(a1,d.dot(across))
			b0 = minf(b0,d.dot(axis))
			b1 = maxf(b1,d.dot(axis))
	# At least FILL of the cube across: the clumps of a run of growth meet.
	var wa := maxf(maxf(a1-a0,LEAST)*(1.0+PAD*2.0),cube*FILL)
	var wb := maxf(maxf(b1-b0,LEAST)*(1.0+PAD*2.0),cube*FILL)
	wa = maxf(wa,wb*ASPECT)
	wb = maxf(wb,wa*ASPECT)
	var mid := centre+across*(a0+a1)*0.5+axis*(b0+b1)*0.5
	if kind == PRESSED: mid += normal*LIFT
	var cell := rng.randi_range(0,3)
	var flip := rng.randf() < 0.5
	# A hanging bin's second card crossed (tilted out of the plane) so the
	# clump keeps some depth from the side; pressed and lying ones one card.
	for pass_i in range(2 if kind == HANGING else 1):
		var acr := across
		var nrm := normal
		var ax := axis
		var ka := 1.0
		if pass_i == 1:
			var tilt := Basis(axis,deg_to_rad(rng.randf_range(35.0,55.0)*(1.0 if rng.randf() < 0.5 else -1.0)))
			acr = tilt*across
			nrm = tilt*normal
			ka = 0.85
			cell = (cell+1+rng.randi_range(0,2))%4
			flip = not flip
		var top := mid-ax*wb*0.5
		var corners := PackedVector3Array([top-acr*wa*0.5*ka,top+acr*wa*0.5*ka,top+acr*wa*0.5*ka+ax*wb,top-acr*wa*0.5*ka+ax*wb])
		var uvs := PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
		if flip:
			for i in range(4): uvs[i].x = 1.0-uvs[i].x
		_emit(out,corners,uvs,cell,nrm,colour,tris,order,v,uv,uv2,cu)

## The way the bin's points spread most across x, z (unit, horizontal).
static func _spread_xz(tris: PackedInt32Array, order: PackedInt32Array, v: PackedVector3Array, centre: Vector3) -> Vector3:
	var sxx := 0.0
	var sxz := 0.0
	var szz := 0.0
	for t: int in tris:
		for k in range(3):
			var d := v[order[t*3+k]]-centre
			sxx += d.x*d.x
			sxz += d.x*d.z
			szz += d.z*d.z
	var angle := 0.5*atan2(2.0*sxz,sxx-szz)
	return Vector3(cos(angle),0.0,sin(angle))

## A card's two triangles, each corner the sway data of the nearest growth
## vertex of its bin.
static func _emit(out: RefCounted, corners: PackedVector3Array, uvs: PackedVector2Array, cell: int, normal: Vector3, colour: Color, tris: PackedInt32Array,
		order: PackedInt32Array, v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, cu: PackedFloat32Array) -> void:
	var near := PackedInt32Array()
	for p: Vector3 in corners:
		var best := -1
		var best_d := INF
		for t: int in tris:
			for k in range(3):
				var i := order[t*3+k]
				var d := v[i].distance_squared_to(p)
				if d < best_d:
					best_d = d
					best = i
		near.append(best)
	var f = out
	f.cd.resize(f.v.size()*2)
	for i: int in [0,1,2,0,2,3]:
		var src := near[i]
		f.v.append(corners[i])
		f.n.append(normal)
		f.c.append(colour)
		f.uv.append(uv[src])
		f.uv2.append(uv2[src])
		f.cu.append_array([cu[src*4],cu[src*4+1],cu[src*4+2],cu[src*4+3]])
		f.cd.append_array([uvs[i].x+2.0+2.0*cell,uvs[i].y])
