extends RefCounted
## Blender templates (art/blender/coast/rock_kit.py). Assemble in the rock
## worker so each whole bank is one surface with the shared stone shader.
const Build = preload("res://scripts/endless/rocks/rock_build.gd")
const Field = preload("res://scripts/endless/land_field.gd")
const RockShape = preload("res://scripts/endless/rock_shape.gd")
const BANK = preload("res://scripts/endless/rocks/jointed_cliff.gd")
const PIECES = ["Fin", "Bed", "Spur", "Bed"]

## Low broken toes and skerries against the two headlands. Leave a gap
## beneath the approach to the terrace and the entire channel centre.
static func shore(isles: RefCounted, origin: Vector2, terraces: bool) -> Dictionary:
	var across: Vector2 = isles.world("coast/sound",1.0,0.0)-origin
	var along: Vector2 = isles.world("coast/sound",0.0,-1.0)-origin
	var rows := [
		[-16,75,-31,5,8,2,-2,-31],[-11,68,-37,4,4,1,0,13],
		[-18,121,-23,6,6,3,-6,24],[-14,111,-33,4,5,2,-3,-17],
		[-9,106,-37,3,4,1,-1,8],[-17,195,-29,5,10,1,-4,8],
		[22,229,-25,6,8,-3,-5,13],[18,222,-32,4,6,-1,-3,-25],
		[38,213,-22,7,10,-5,-5,26],[32,202,-31,6,7,-4,-2,4],
		[27,194,-36,4,4,-2,-3,20],[43,205,-34,4,5,3,-3,5],
		[77,169,-22,9,7,4,-6,-18],[86,163,-31,7,6,4,-4,26],
		[91,155,-37,4,6,3,-4,14],[110,176,-26,7,10,2,-7,-5],
		[118,168,-33,6,7,2,-4,11],[130,193,-15,10,9,6,-7,18],
		[139,187,-26,7,8,6,-5,27],[141,175,-34,5,6,3,-3,-24],
		[151,223,-26,8,8,7,-6,-13],[165,218,-36,6,4,3,-1,2]
	]
	if terraces:
		# Follow the terrace edges below the landing line. Lean the
		# outer toes seaward into the low reef, clear of the channel.
		rows.append_array([
			[35,212,5,5,10,-4,-7,24],[39,201,-9,5,6,-7,-6,31],
			[46,194,8,4,8,-7,-12,-28],[49,186,5,7,5,-6,-10,21],
			[59,184,7,6,4,-2,-12,30],[68,179,-11,4,6,-1,-6,-15],
			[79,187,3,5,4,4,-9,-27],[93,183,-4,8,5,6,-8,18],
			[103,183,-11,5,4,9,-8,-13],[115,191,0,6,8,6,-9,26],
			[122,207,-8,4,10,8,-4,17],[125,220,3,7,6,7,-4,-22],
			# Low shards tucked into the reef, with gaps for the turf above.
			[74,172,-26,5,4,-8,-8,-6],[87,168,-31,4,6,3,-8,28],
			[103,164,-29,7,4,5,-9,24],[112,160,-35,4,3,6,-5,-10],
			[116,174,-24,4,6,8,-6,19],[125,168,-36,4,3,3,-6,-12],
			[54,182,4,3,5,-4,-10,14],[63,184,5,3,4,-2,-9,-13],
			[48,173,-32,6,3,-3,-2,24],[42,166,-37,3,2,-2,-1,37],
			[117,151,-37,5,3,3,-4,21],[101,155,-35,3,5,2,-4,-32]
		])
	return BANK.bank(origin,across,along,rows,-40.0,618,"coast/sound_skerries")

## Keep the original placements and lean. The template supplies its own
## contour and split normals between the buried foot and upper lip.
static func _fit(p: Dictionary) -> Transform3D:
	var foot: Array = p.profile.front()
	var lip: Array = p.profile.back()
	var height := float(lip[0])-float(foot[0])+float(p.dome)
	var turn := Basis(Vector3.UP,-float(p.yaw))
	var radii: Array = p.profile[1]
	var axes := Basis(turn.x*float(radii[1]),
		Vector3(float(lip[3])-float(foot[3]),height,float(lip[4])-float(foot[4])),
		turn.z*float(radii[2]))
	return Transform3D(axes,p.at+Vector3(foot[3],foot[0],foot[4]))

## Use the same transform on horizontal sections of the actual mesh.
static func _solid(xf: Transform3D, slices: Array) -> Dictionary:
	var centres := PackedVector2Array()
	var rad := PackedFloat32Array()
	rad.resize(slices.size()*Build.SECTORS)
	var mid := Vector2.ZERO
	for k in slices.size():
		var row: Array = slices[k]
		var y := float(k)/(slices.size()-1)
		var ring := PackedVector2Array()
		var centre := Vector2.ZERO
		for j in range(0,row.size(),2):
			var q := xf*Vector3(row[j],y,row[j+1])
			ring.append(Vector2(q.x,q.z))
			centre += ring[-1]
		centre /= ring.size()
		centres.append(centre)
		mid += centre
		for j in ring.size(): ring[j] -= centre
		Build._sectors(ring,rad,k*Build.SECTORS)
	mid /= slices.size()
	var reach := 0.0
	for k in slices.size():
		for i in Build.SECTORS:
			reach = maxf(reach,centres[k].distance_to(mid)+rad[k*Build.SECTORS+i])
	return {"c":centres,"r":rad,"y0":xf.origin.y,"dy":xf.basis.y.y/(slices.size()-1),
		"rings":slices.size(),"top":xf.origin.y+xf.basis.y.y,"mid":mid,"reach":reach,
		"size":minf(xf.basis.x.length(),xf.basis.z.length()),"base":xf.origin.y}

static func pieces() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/coast_rocks.json"))

static func build(spec: Dictionary) -> Dictionary:
	var kit: Dictionary = spec.pieces
	spec.erase("pieces")
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var faces := []
	var solid := []
	for p: Dictionary in spec.pillars:
		var xf := _fit(p)
		var key: String = PIECES[int(p.seed)%PIECES.size()]
		if xf.basis.y.y < 9.0: key = "Scree"
		var piece: Dictionary = kit[key]
		var normal_matrix := xf.basis.inverse().transposed()
		var first := vertices.size()
		var v: Array = piece.vertices
		var n: Array = piece.normals
		for i in range(0,v.size(),3):
			vertices.append(xf*Vector3(v[i],v[i+1],v[i+2]))
			normals.append((normal_matrix*Vector3(n[i],n[i+1],n[i+2])).normalized())
		var collider := PackedVector3Array()
		for i: int in piece.indices:
			indices.append(first+i)
			collider.append(vertices[first+i])
		faces.append(collider)
		solid.append(_solid(xf,piece.slices))
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(Color(Field.ROCK.r*0.82,Field.ROCK.g*0.82,Field.ROCK.b*0.8,0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	RockShape.bake(arrays)
	return {"spec":spec,"arrays":arrays,"lods":{},"faces":faces,"solid":solid,"tris":[indices.size()/3]}

## A broken reef across the sheltered side, then thicker beds on the cape.
static func meadow(isles: RefCounted, origin: Vector2) -> Dictionary:
	var across: Vector2 = isles.world("coast/meadow",-1.0,0.0)-origin
	var along: Vector2 = isles.world("coast/meadow",0.0,1.0)-origin
	var bank := BANK.bank(origin,across,along,[
		[-140,18,-32,8,5,-5,-1,38],[-103,29,-35,6,4,4,-2,-14],
		[19,105,-33,4,5,-4,1,19],[33,117,-28,8,6,-3,-8,-17],
		[26,120,-36,4,6,-6,-7,-6],[56,132,-34,6,3,-5,-3,18],
		[112,162,-8,14,13,-11,-4,24],[125,180,2,10,19,-7,-3,-18],
		[134,204,4,12,14,-13,0,-33],[142,220,14,12,8,-9,-6,18],
		[155,227,17,11,13,-10,1,26],[166,235,18,10,11,-6,3,-13],
		[158,254,14,10,14,-4,6,-17],[133,239,-9,12,11,-14,-3,15],
		[118,218,-23,9,8,-13,-4,23],[124,229,-29,5,7,-9,3,-36],
		[110,235,-36,7,8,-4,1,19],[98,228,-34,8,4,-7,1,-8],
		[150,150,-7,10,14,-11,-7,-22],[155,165,-1,12,13,-9,-5,23],
		[168,182,25,9,14,-12,-4,19],[172,197,34,12,8,-17,0,-19],
		[167,216,42,8,11,-13,5,15],[169,233,38,10,16,-15,7,-17],
		[184,249,51,10,14,-13,6,29],[195,264,48,13,16,-12,8,-13],
		[181,271,11,9,10,-10,5,18],[173,277,-15,9,7,-15,7,-24],
		# Spring in the split bed above the inlet. Keep the fall clear
		# between the two flanking fins all the way down to the pool.
		[166,132,37,13,15,-4,0,-17],[157,143,37,8,6,-7,2,16],
		[158,121,35,9,8,-8,-4,-24],[154,112,18,8,10,-9,-3,9],
		[146,149,-21,7,8,-7,5,-12],[148,116,-33,6,4,-4,2,4],
		# Broken ribs taper down from the first bend into the sand.
		[163,46,13,9,13,-8,-7,12],[159,34,5,7,9,-6,2,-29],
		[155,53,-7,6,9,-9,-3,22],[147,45,-21,5,6,-4,4,-14],
		[166,74,3,11,12,-10,-5,-17],[158,82,-13,6,9,-5,1,19],
		[174,142,46,10,14,-6,3,27],[177,125,42,9,10,-7,-3,-24],
		[168,118,39,9,7,-8,-4,15],[162,20,-8,10,12,-11,-3,-19],
		[151,29,-24,7,8,-6,-5,18],[148,25,-34,6,5,-10,-5,12]
	],-40.0,769,"coast/meadow_rocks")
	bank["pieces"] = pieces()
	return bank
