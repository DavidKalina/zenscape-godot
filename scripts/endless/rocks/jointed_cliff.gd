extends RefCounted
## A bank of intersecting, square-section rock masses. Each row locates
## the lip in a shore frame (across, along, elevation), gives its two
## radii, the foot's horizontal offset from the lip and a yaw in degrees.
## The toe can slump far out without moving the skyline.
static func bank(origin: Vector2, across: Vector2, along: Vector2, rows: Array,
		sea: float, seed_value: int, handle: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pillars := []
	var middle := Vector2.ZERO
	for r: Array in rows:
		middle += across*r[0]+along*r[1]
	middle /= rows.size()
	var reach := 0.0
	for r: Array in rows:
		var lip: Vector2 = across*r[0]+along*r[1]-middle
		var toe: Vector2 = across*r[5]+along*r[6]
		var h := float(r[2])-sea
		var rx := float(r[3])
		var rz := float(r[4])
		var width := minf(rx,rz)
		# The upper bed breaks back at a different level on each block.
		var split := h*rng.randf_range(0.28,0.76)
		var step := rng.randf_range(0.74,1.09)
		var shift := toe*(1.0-split/h)
		var cap := rng.randf_range(0.76,0.96)
		var profile := [
			[-7.0,rx*1.15,rz*1.18,toe.x,toe.y],
			[split-2.0,rx,rz,shift.x,shift.y],
			[split,rx*step,rz*step,shift.x,shift.y],
			[h-minf(width*0.6,h*0.15),rx,rz,0.0,0.0],
			[h,rx*cap,rz*cap,0.0,0.0]]
		pillars.append({"at":Vector3(lip.x,0.0,lip.y),"profile":profile,
			"yaw":across.angle()+deg_to_rad(r[7]),"square":0.24,"segments":20,
			"dome":width*0.11,"ring_every":3.0,"lump":width*1.35,
			"lumps":0.075,"grain":0.027,"ledges":0.023,"bed":8.0,"flutes":0.14,
			"seed":rng.randi()})
		reach = maxf(reach,maxf(lip.length(),(lip+toe).length())+Vector2(rx,rz).length()*1.7)
	var at := origin+middle
	return {"name":handle,"kind":"boulders","pos":Vector3(at.x,sea,at.y),
		"reach":reach,"pillars":pillars,"bare":true,"foot":[]}

static func sound(isles: RefCounted, origin: Vector2) -> Dictionary:
	var across: Vector2 = isles.world("coast/sound",1.0,0.0)-origin
	var along: Vector2 = isles.world("coast/sound",0.0,-1.0)-origin
	return bank(origin,across,along,[
		# Broad slumping beds. Leave stretches of the underlying wall
		# visible between the shoulders, down to the water in two places.
		[-29,64,24,8,17,4,-7,11],[-24,77,-9,5,9,3,-6,-21],
		[-28,104,-25,6,11,4,3,19],
		[-36,134,36,10,21,7,10,-12],[-31,149,7,7,15,6,12,23],
		[-32,166,-15,8,10,8,5,8],
		[-40,203,-8,9,16,8,-9,-22],[-39,221,19,10,19,9,-13,-14],
		[-33,235,42,9,20,7,-6,17],[-26,239,1,6,12,5,-7,-26],
		[-21,255,-17,6,9,3,-8,13],
		# East headland, down the front in broad, staggered steps.
		[35,263,47,9,12,-6,-16,12],[45,249,32,10,8,-8,-16,-23],
		[57,247,39,8,10,-3,-14,22],[71,251,28,11,8,4,-15,-22],
		[86,253,24,10,8,10,-17,34],[101,250,17,9,10,13,-18,-14],
		[35,237,-1,9,7,-4,-10,21],[58,226,-20,18,7,3,-11,24],
		[78,226,-15,10,7,6,-9,-17],[92,221,-18,12,9,5,-12,13],
		[102,220,-13,10,8,9,-11,17],[117,216,-23,8,8,6,-7,11],
		# Inside the sound, draw back at the narrow crossing.
		[32,281,37,7,16,-5,-9,10],[28,298,6,7,11,-3,-7,15],
		[27,334,-12,7,15,-4,6,-11],[30,357,23,8,18,-5,9,-8],
		[29,378,53,8,17,-4,5,13]
	],-40.0,517,"coast/sound_cliffs")
