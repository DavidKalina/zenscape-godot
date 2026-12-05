extends RefCounted
## The isle kit, baked (docs/design/isle-kit/spec-isle-kit-bake.md): the code
## ruin kit's pieces as Nahanni's isle_ruin builds them
## (scripts/endless/kinds/isle_ruin.gd), loaded as model files from
## assets/models/isle_kit/ the way the temple kit's are (scripts/temple_kit.gd).
##
## Each piece `<id>` (aqueduct_span_a ...) is, in kit units (isle_ruin grows
## it by its GROW):
##   <id>.glb             the stone: meshes <id> (near) and <id>_far, UVs, no
##                        colour; drawn by shaders/ruin_stone_baked.gdshader
##                        with the maps below, in isle_ruin's stone (its fill
##                        and tint)
##   <id>_colour.png      the code stone's vertex colour, baked
##   <id>_normal.png      its faceted faces, baked (the piece's own frame)
##   <id>_ivy.res, <id>_ivy_far.res
##                        the ivy as leaf cards in the growth shader
##                        (tools/isle_kit/ivy_cards.gd), in isle_ruin's ivy
##   <id>.hulls.json      the code kit's hulls (collision)
##   <id>.bake.json       the counts
## Rebuild a piece with `python tools/isle_kit.py span --variant a --seed 11`.
##
##   var node := IsleKit.piece(&"aqueduct_span_a")   # Mesh, Ivy, Far, IvyFar
##   var hulls := IsleKit.hulls(&"aqueduct_span_a")  # Array of PackedVector3Array

const DIR := "res://assets/models/isle_kit/"
const SHADER := preload("res://shaders/ruin_stone_baked.gdshader")
const IsleRuin = preload("res://scripts/endless/kinds/isle_ruin.gd")
const RuinKit = preload("res://scripts/ruin_kit.gd")

## Where a piece swaps to its far meshes (m from the camera): isle_ruin's
## NEAR, where its code chunks swap to the coarse build.
const FAR_AT := 220.0

static var _meshes := {}
static var _stone := {}
static var _ivy: ShaderMaterial
static var _lock := Mutex.new()

## The piece's stone material: isle_ruin's stone (the kit's, with Nahanni's
## fill and tint) on the baked shader, with the piece's maps.
static func stone_material(id: StringName) -> ShaderMaterial:
	_lock.lock()
	if not _stone.has(id):
		var kit: Dictionary = RuinKit.Build.materials()
		var m := (kit.stone as ShaderMaterial).duplicate() as ShaderMaterial
		m.shader = SHADER
		m.set_shader_parameter("fill",IsleRuin._arg("--isle-fill=",IsleRuin.FILL))
		m.set_shader_parameter("albedo",IsleRuin.TINT)
		m.set_shader_parameter("baked_colour",load(DIR+String(id)+"_colour.png"))
		m.set_shader_parameter("baked_normal",load(DIR+String(id)+"_normal.png"))
		_stone[id] = m
	var out: ShaderMaterial = _stone[id]
	_lock.unlock()
	return out

## isle_ruin's ivy (the kit's growth, with Nahanni's fill).
static func ivy_material() -> ShaderMaterial:
	_lock.lock()
	if _ivy == null:
		var kit: Dictionary = RuinKit.Build.materials()
		_ivy = (kit.growth as ShaderMaterial).duplicate()
		_ivy.set_shader_parameter("fill",IsleRuin._arg("--ivy-fill=",IsleRuin.IVY_FILL))
	_lock.unlock()
	return _ivy

## A piece's meshes: {near, far, ivy, ivy_far}, loaded once.
static func meshes(id: StringName) -> Dictionary:
	_lock.lock()
	if not _meshes.has(id): _meshes[id] = _load(id)
	var out: Dictionary = _meshes[id]
	_lock.unlock()
	return out

static func _load(id: StringName) -> Dictionary:
	var out := {}
	var scene: PackedScene = load(DIR+String(id)+".glb")
	if scene == null:
		push_error("isle_kit: no model for %s" % id)
		return out
	var root := scene.instantiate()
	for node in root.find_children("*","MeshInstance3D",true,false):
		var mi := node as MeshInstance3D
		out["far" if String(mi.name).ends_with("_far") else "near"] = mi.mesh
	root.free()
	for key: String in ["ivy","ivy_far"]:
		var path := DIR+String(id)+"_"+key+".res"
		if ResourceLoader.exists(path): out[key] = load(path)
	return out

## A piece as a Node3D in kit units: `Mesh` (the stone) and `Ivy` drawn
## within FAR_AT, `Far` and `IvyFar` past it.
static func piece(id: StringName) -> Node3D:
	var node := Node3D.new()
	node.name = String(id)
	var m := meshes(id)
	var stone := stone_material(id)
	var ivy := ivy_material()
	for part: Array in [["Mesh","near",stone,false],["Ivy","ivy",ivy,false],["Far","far",stone,true],["IvyFar","ivy_far",ivy,true]]:
		var mesh: Mesh = m.get(part[1])
		if mesh == null: continue
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = mesh
		mi.material_override = part[2]
		if part[3]: mi.visibility_range_begin = FAR_AT
		else: mi.visibility_range_end = FAR_AT
		node.add_child(mi)
	return node

## The piece's hulls (kit units), for its collision.
static func hulls(id: StringName) -> Array:
	var f := FileAccess.open(DIR+String(id)+".hulls.json",FileAccess.READ)
	if f == null: return []
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	var out: Array = []
	for pts: Array in data.get("hulls",[]):
		var hull := PackedVector3Array()
		for q: Array in pts: hull.append(Vector3(float(q[0]),float(q[1]),float(q[2])))
		out.append(hull)
	return out

## The piece's counts (<id>.bake.json).
static func counts(id: StringName) -> Dictionary:
	var f := FileAccess.open(DIR+String(id)+".bake.json",FileAccess.READ)
	if f == null: return {}
	return JSON.parse_string(f.get_as_text())
