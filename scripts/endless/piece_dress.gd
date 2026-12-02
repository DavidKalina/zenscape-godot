extends Node3D
## The dressing on the world's greybox pieces (land_pieces.gd): each piece's
## `dressing()` list hung where the stamp put it on the map's ground. Only
## the waterfall so far: the wilderness's curtain skin (waterfall.gd `dress`)
## from the piece's lip into its pool, and the pool's water. The same for the
## waterfalls on the land's fins (the recipe's `vale_fins` rows with a fall:
## LandField `_fin`, which cuts their face sheer and digs their pool).

const Waterfall = preload("res://scripts/endless/world/wilderness/waterfall.gd")
const WATER := Color("3d6a7a")
## LandField's fin row: its size and the fall's columns (fall at, half-width,
## side, pool radius); the pool's depth (LandField FIN_POOL_DEEP).
const FIN_ROW := 16
const FIN_POOL_DEEP := 4.0
## A fin's fall: the sheet's half-width (m), and its pool's water this far
## (m) under the pool's rim.
const FIN_FALL_HALF := 6.0
const FIN_POOL_UNDER := 0.8

## Whether the world's land has fins with a waterfall (endless_flight.gd adds
## this node for them as for the pieces).
static func has_fin_falls(field: RefCounted) -> bool:
	return not _fin_falls_of(field).is_empty()

static func _fin_falls_of(field: RefCounted) -> Array:
	var out: Array = []
	var world: Variant = field.get("world")
	if world == null: return out
	var rows: PackedFloat32Array = (world.get("land") as Dictionary).get("vale_fins",PackedFloat32Array())
	for i in rows.size()/FIN_ROW:
		if float(rows[i*FIN_ROW+12]) < 1.5: out.append(i)
	return out

func setup(game: Node) -> void:
	var field: RefCounted = game.field
	if field.has_method("pieces"):
		var ps: RefCounted = field.pieces()
		if ps != null:
			for i: int in ps.count():
				var s: Script = ps.script_of(i)
				if not s.has_method("dressing"): continue
				for d: Dictionary in s.dressing():
					if String(d.get("kind","")) == "waterfall": _fall(field,ps,i,d)
	var rows: PackedFloat32Array = (field.world.land as Dictionary).get("vale_fins",PackedFloat32Array())
	for i: int in _fin_falls_of(field): _fin_fall(field,rows,i)

func _fall(field: RefCounted, ps: RefCounted, i: int, d: Dictionary) -> void:
	var tall: float = ps.tall_of(i)
	var sc: float = ps.scale_of(i)
	var lip_l: Vector3 = d.lip
	var lip_w: Vector2 = ps.to_world(i,Vector2(lip_l.x,lip_l.z))
	var lip := Vector3(lip_w.x,float(field.height(lip_w.x,lip_w.y)),lip_w.y)
	var pool_w: Vector2 = ps.to_world(i,d.pool)
	# The pool's water over the map's own ground at its middle (the stamp's
	# rise taken off).
	var ground := float(field.height(pool_w.x,pool_w.y))-float(ps.rise(pool_w.x,pool_w.y))
	var pool := Vector3(pool_w.x,ground+float(d.pool_y)*tall,pool_w.y)
	var o: Vector3 = d.out
	var out2: Vector2 = ps.dir_to_world(i,Vector2(o.x,o.z))
	var root := Node3D.new()
	root.name = "Waterfall%d" % i
	add_child(root)
	Waterfall.dress(root,{"lip": lip, "out": Vector3(out2.x,0.0,out2.y), "pool": pool,
		"drop": lip.y-pool.y, "half": 6.0*sc},{})
	_pool_water("PoolWater%d" % i,pool,float(d.pool_r)*1.05*sc)

## Fin `i`'s waterfall: its lip found on the face's top edge across from the
## fin's spine at the fall, its pool's middle the lowest ground out from there.
func _fin_fall(field: RefCounted, rows: PackedFloat32Array, i: int) -> void:
	var o := i*FIN_ROW
	var c := Vector2(rows[o],rows[o+1])
	var hd := deg_to_rad(float(rows[o+2]))
	var ca := cos(hd)
	var sa := sin(hd)
	var t := float(rows[o+12])
	var lz := t*float(rows[o+3])*0.5
	var side := float(rows[o+14])
	var pool_r := float(rows[o+15])
	var at := func(lx: float) -> Vector2: return c+Vector2(lx*ca-lz*sa,lx*sa+lz*ca)
	var spine := float(rows[o+7])*sin(PI*t)
	var crest := float(field.height(at.call(spine).x,at.call(spine).y))
	# Out from the spine to where the face drops away.
	var lx := spine
	var reach := float(rows[o+4])
	while absf(lx-spine) < reach:
		var p: Vector2 = at.call(lx+side)
		if float(field.height(p.x,p.y)) < crest-float(rows[o+6])*0.08: break
		lx += side
	var lip_w: Vector2 = at.call(lx)
	var lip := Vector3(lip_w.x,float(field.height(lip_w.x,lip_w.y)),lip_w.y)
	# The pool: the lowest ground within its reach out from the face.
	var low := INF
	var low_w := lip_w
	var k := 2.0
	while k < pool_r*3.0:
		var p: Vector2 = at.call(lx+side*k)
		var y := float(field.height(p.x,p.y))
		if y < low:
			low = y
			low_w = p
		k += 1.0
	var pool := Vector3(low_w.x,low+FIN_POOL_DEEP-FIN_POOL_UNDER,low_w.y)
	var root := Node3D.new()
	root.name = "FinFall%d" % i
	add_child(root)
	var out := Vector2(ca,sa)*side
	Waterfall.dress(root,{"lip": lip, "out": Vector3(out.x,0.0,out.y), "pool": pool,
		"drop": lip.y-pool.y, "half": FIN_FALL_HALF},{})
	_pool_water("FinPoolWater%d" % i,pool,pool_r*0.8)

func _pool_water(name: String, at: Vector3, r: float) -> void:
	var water := MeshInstance3D.new()
	water.name = name
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.05
	disc.radial_segments = 32
	water.mesh = disc
	var wm := StandardMaterial3D.new()
	wm.albedo_color = WATER
	wm.roughness = 0.15
	wm.metallic = 0.2
	water.material_override = wm
	water.position = at
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
