extends Node3D
## Small groups of baked isle ruins. Local -Z is the approach, Y=0 the turf.
const Kit = preload("res://scripts/isle_kit.gd")
const Stone = preload("res://scripts/ruin_kit.gd")
const Dress = preload("res://scripts/endless/kinds/isle_dress.gd")
const Growth = preload("res://scripts/gothic_growth.gd")
## The headlands and their flowers.
const HEADLANDS := {"park/north_tip":"lupine","park/south_weave":"oxeye_daisy"}
# Pier pitch of the baked span, independent of the current plane scale.
const PITCH := 11.1
const SPAN_SCALE := 2.15

func setup(kind: String) -> void:
	match kind:
		"hairpin":
			# The second span shares the first one's right pier.
			_place(&"aqueduct_span_a", Vector3(0,-3,0), Vector3.ONE*SPAN_SCALE)
			_place(&"aqueduct_span_r_b", Vector3(PITCH*SPAN_SCALE,-3,0), Vector3.ONE*SPAN_SCALE)
		"lean":
			_pier(Vector3(-17.5,0,1), 3, "b", 8, -33)
			_pier(Vector3(17.5,0,-2), 3, "c", -9, 32)
			_pier(Vector3(-21,0,3), 1, "a", -22, 19)
		"weave":
			_pier(Vector3(-9,0,35), 1, "b", 12)
			_pier(Vector3(9,0,0), 3, "a", -4, -13)
			_pier(Vector3(-9,0,-35), 2, "c", -9, 16)
		"elbow":
			_pier(Vector3(14,0,30), 2, "b", 15, -77)
			_place(&"gothic_arch_b", Vector3(-1.5,-4,32), Vector3(3.05,2.6,2.6), -18)
			_place(&"gothic_arch_c", Vector3(1.5,-4,-32), Vector3(3.05,2.6,2.6), 18)
		"piers":
			_pier(Vector3(-12,0,0), 3, "a", 0)
			_pier(Vector3(12,0,0), 3, "b", 0)

# Stack the cutwater shafts under a broken, ivy-covered crown.
func _pier(at: Vector3, courses: int, variant: String, yaw: float, lean := 0.0) -> void:
	# Rotate the whole stack around its foot so the courses stay joined.
	var stack := Node3D.new()
	add_child(stack)
	stack.position = at
	stack.rotation_degrees.z = lean
	var size := Vector3(2.15,1.85,1.45)
	var top := -4.0
	for i in courses:
		top += Kit.EXT*size.y
		_place(&"aqueduct_pier_ext_" + ["b","c","a"][i], Vector3.UP*top, size, yaw, stack)
	_place(&"aqueduct_stump_pier_" + variant, Vector3.UP*top, size, yaw, stack)

func _place(id: StringName, at: Vector3, size: Vector3, yaw := 0.0, parent: Node3D = self) -> void:
	var piece := Kit.piece(id)
	piece.position = at
	piece.rotation_degrees.y = yaw
	piece.scale = size
	parent.add_child(piece)

## The baked kit and the ruin kit's materials made on the main thread, a
## little a call (IsleKit.warm), so a build on a worker only reads them:
## true once all are.
static func warm() -> bool:
	Stone.Build.materials()
	return Kit.warm()

static var _look: ShaderMaterial

## On the main thread, before a build on a worker: the kits warm, and a
## headland's stone look (a material's duplicate, which on a worker waits on
## the main thread) and flowers made, into `site`. False while warming.
static func prepare(site: Dictionary) -> bool:
	if not warm(): return false
	if HEADLANDS.has(site.handle):
		site["stone_look"] = _stone_look()
		Dress.warm_flowers(HEADLANDS[site.handle])
	return true

static func _stone_look() -> ShaderMaterial:
	if _look == null: _look = Growth.lifted(Color(1.3,1.15,0.98),10.0,0.14)
	return _look

# The headland walls follow the slope beyond each broken support.
static func headland(site: Dictionary) -> Node3D:
	var north: bool = site.handle == "park/north_tip"
	var b := Stone.Build.new(725 if north else 4820,0.37,"Remnants")
	b.stone = Color("a79984")
	b.stone_look = site["stone_look"] if site.has("stone_look") else _stone_look()
	var piers := new()
	if north:
		var west := Vector2(-12,3)
		var east := Vector2(12,-19)
		piers._pier(Dress.foot(site,west),3,"a",-7,-5)
		piers._pier(Dress.foot(site,east),1,"c",16,9)
		_bank(b,site,west,Vector2(-0.79,0.61),[8,6,5,3,2,1,1])
		_bank(b,site,east,Vector2(0.75,-0.66),[4,2,1])
	else:
		piers.setup("weave")
		_bank(b,site,Vector2(9,0),Vector2(0.93,0.37),[3,2,1,1])
		_bank(b,site,Vector2(-9,35),Vector2(-0.91,0.42),[2,1,1])
	# Use the same kit hulls for the wing rays and the flight grid.
	b.root.add_child(piers)
	b.hulls.append_array(Kit.hulls_under(piers))
	var root := Dress.finish(b,60)
	if north:
		Dress.flowers(root,site,[Vector3(-42,4,8),Vector3(-30,8,7),Vector3(-29,13,5),
			Vector3(-14,5,5),Vector3(16,-16,4)],"lupine",725)
	else:
		Dress.flowers(root,site,[Vector3(-14,40,6),Vector3(19,2,5),Vector3(23,9,4)],"oxeye_daisy",4820)
	return root

static func _bank(b: Stone.Build,site: Dictionary,origin: Vector2,direction: Vector2,rows: Array) -> void:
	var turn := Basis(Vector3.UP,-direction.angle())
	for i in rows.size():
		var p := origin+direction*(3.1+i*3.25)
		var foot := Dress.foot(site,p)
		for j in rows[i]:
			var half := Vector3(1.72,1.03,2.1-0.1*j)
			var xf := Transform3D(turn,foot+Vector3.UP*(0.14+1.94*j))
			b.solid(Stone._box(b,half,0.24),xf,Stone._stone(b))
		for j in 4:
			var side := direction.orthogonal()*(1.0 if j%2 else -1.0)
			var q := p+side*b.rng.randf_range(2.0,4.8)+direction*b.rng.randf_range(-1.8,1.8)
			var lean := Basis(Vector3.FORWARD,b.rng.randf_range(-0.65,0.65))
			var half := Vector3(1.75,1.2,1.23)*b.rng.randf_range(0.65,1.22)
			var xf := Transform3D(turn*lean,Dress.foot(site,q)+Vector3.UP*0.33)
			b.solid(Stone._box(b,half,0.28),xf,Stone._stone(b,0.88))
