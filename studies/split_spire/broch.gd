extends RefCounted
## A roofless ring sized for the little western shoulder. Use the kit's
## stone hulls for the flight grid as well as its physics body.
const Kit = preload("res://scripts/ruin_kit.gd")
const Boxes = preload("res://scripts/endless/box_solid.gd")

static func build(game: Node3D,at: Vector2) -> Vector3:
	var b := Kit.Build.new(527,0.48,"Broch")
	b.stone = Color("c1b298")
	for i in 9:
		var base := Vector3(0,1.86*i-0.24,0)
		var turn := Basis(Vector3.UP,0.065*(i%2))*Basis(Vector3.RIGHT,PI/2)
		Kit._circle_ring(b,Transform3D(turn,base),Vector2.ZERO,35.0-0.31*i,4.9-i*0.19,0.98,52,0.0 if i<7 else 0.42)
	var ring := b.finish()
	game.add_child(ring)
	ring.position = Vector3(at.x,game.field.height(at.x,at.y),at.y)
	var boxes := []
	# Read the seat from the exposed top course, including the missing
	# stones. Leave the resident's feet clear of the wider courses below.
	var seat := Vector3(1.4,0,0)
	for hull: PackedVector3Array in b.hulls:
		var box := AABB(hull[0],Vector3.ZERO)
		for p in hull: box = box.expand(p)
		boxes.append(box)
		if box.position.x < seat.x and box.end.x > seat.x and box.end.z > 0.0 and box.end.y > seat.y:
			seat.y = box.end.y
			seat.z = box.end.z
	var solid := {"g":Boxes.build(boxes),"reach2":60.0*60.0}
	game.coast._place_solid(solid,ring.transform)
	game.coast._solids.append(solid)
	return ring.position+seat
