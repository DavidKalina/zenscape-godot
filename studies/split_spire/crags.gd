extends RefCounted
## Jointed basalt at the sea-facing cuts. Sample the finished coastline
## so each bed stops below the grass and leaves the landing runs clear.
const Cliff = preload("res://scripts/endless/rocks/jointed_cliff.gd")
const Kit = preload("res://scripts/endless/rocks/coast_kit.gd")
const Shape = preload("res://scripts/endless/rock_shape.gd")
const SEA := preload("res://scripts/endless/land_field.gd").SEA_Y

var rng := RandomNumberGenerator.new()
var kit := Kit.crag_pieces()

func build(game: Node3D) -> void:
	rng.seed = 1019
	_bank(game,-704,-94,598,19)
	_bank(game,91,546,462,19)
	_bank(game,-1146,-756,1268,20)
	_bank(game,-182,63,1554,21)
	_bank(game,168,393,1550,20)
	_bank(game,-2121,-1661,496,28)
	_bank(game,907,1242,1124,23)

func _bank(game: Node3D,west: int,east: int,start: int,step: int) -> void:
	var rows := []
	for i in range(west,east,step):
		var x := i+rng.randf_range(-4,4)
		var z := float(start)
		while z > start-390 and game.field.height(x,z) < SEA+3.0: z -= 4.0
		var high: float = game.field.height(x,z-46.0)-SEA
		if high < 10.0 or z <= start-390: continue
		var line := 0.5+0.5*sin(0.092*x+0.038*z)
		if line<0.2 and rng.randf()<0.58: continue
		var h := high*rng.randf_range(0.48,0.91)*(0.68+0.4*line)
		var r := minf(18.0,4.0+high*0.069)*rng.randf_range(0.74,1.21)
		var tilt := rng.randf_range(-0.92,0.48)
		for j in (3 if h>75 else 2):
			var run := j*r*1.15
			var top := h*(1.0-0.41*j)
			var w := r*(1.0-0.16*j)
			rows.append([x+run*tilt,z+run-6,SEA+top,w,w*1.10,tilt*r*1.7,r*1.2,rng.randf_range(-25,18)])
		if rng.randf()<0.57:
			for j in 3:
				var w := rng.randf_range(3.0,10.0)
				rows.append([x+rng.randf_range(-20,20),z+2.6*r+rng.randf_range(5,51),
					SEA+w*rng.randf_range(0.28,1.61),w,w*0.86,tilt*w,w*0.46,rng.randf_range(-40,40)])
	if rows.is_empty(): return
	var spec := Cliff.bank(Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,rows,SEA,rng.randi(),"spire/crags")
	spec["pieces"] = kit
	var bank := Kit.build(spec)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,bank.arrays,[],bank.lods,Shape.format(bank.arrays))
	var rock := MeshInstance3D.new()
	rock.mesh = mesh
	rock.material_override = game.rocks.bare
	rock.position = spec.pos
	rock.visibility_range_end = 4200.0
	game.add_child(rock)
	# The ring grid answers flight queries, the matching faces catch wing rays.
	var t := rock.transform
	game.rocks._index({"xf":t,"inv":t.affine_inverse(),"solid":bank.solid,"grid":[]})
	rock.create_trimesh_collision()
