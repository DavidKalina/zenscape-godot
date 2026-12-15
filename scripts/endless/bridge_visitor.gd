extends Node3D
## Decorative only. The crossing advances these with the same clock as the plane.
const INK := Color("302438")
const CREAM := Color("fff0c7")
var body := Node3D.new()
var head := Node3D.new()
var arms: Array[Node3D] = []
var phase: float
var home: float
var eager: bool
var wave := 0.0

static func gather(deck: Node3D) -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 7
	var palette := {}
	# Along deck, edge, height scale, shirt, skin, hair, hat.
	var visitors := [
		[-645, 6.5, 1.0, "ed6740", "bf754e", "422e30", true],
		[-642, 6.7, 0.86, "55bbb4", "ffd199", "854127", false],
		[-541, 6.7, 1.06, "f5ab39", "914d35", "302032", false],
		[-537, 6.4, 0.88, "ec5542", "ffbd82", "63332c", true],
		[-534, 6.7, 1.0, "349f99", "dc875d", "342437", false],
		[-465, -6.6, 1.0, "517bba", "ffc494", "874520", true],
	]
	for i in visitors.size():
		var v: Array = visitors[i]
		var person = new()
		person.name = "Visitor%d" % i
		deck.add_child(person)
		person.position = Vector3(v[0],69,v[1]+7500)
		person.scale = Vector3.ONE * (1.28 * v[2])
		person.home = 0.0 if v[1] > 0 else PI
		person.rotation.y = person.home
		person.phase = i*2.37
		person.eager = i == 1 or i == 3
		person.build(ball,palette,Color(v[3]),Color(v[4]),Color(v[5]),v[6])

func build(ball: Mesh, palette: Dictionary, shirt: Color, skin: Color, hair: Color, hat: bool) -> void:
	var part := func(parent: Node3D, at: Vector3, size: Vector3, color: Color):
		if not palette.has(color):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.roughness = 0.92
			# Keep the faces readable on the backlit approach.
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 0.58
			palette[color] = mat
		var piece := MeshInstance3D.new()
		piece.mesh = ball
		piece.material_override = palette[color]
		piece.position = at
		piece.scale = size
		parent.add_child(piece)
	add_child(body)
	body.add_child(head)
	head.position.y = 1.51
	part.call(body,Vector3(0,0.84,0),Vector3(0.74,0.85,0.56),shirt)
	part.call(head,Vector3.ZERO,Vector3(0.94,0.91,0.89),skin)
	part.call(head,Vector3(0,0.13,-0.08),Vector3(1.02,0.91,0.94),hair)
	if hat:
		part.call(head,Vector3(0,0.34,0),Vector3(1.09,0.62,1.04),shirt)
		part.call(head,Vector3(0,0.18,0.34),Vector3(1.04,0.10,0.71),CREAM)
	else:
		part.call(head,Vector3(-0.19,0.25,0.28),Vector3(0.57,0.32,0.33),hair)
	for side in [-1.0,1.0]:
		var x: float = side*0.17
		part.call(self,Vector3(x,0.30,0),Vector3(0.25,0.61,0.28),Color("344460"))
		part.call(self,Vector3(x,0.105,0.06),Vector3(0.30,0.22,0.45),CREAM)
		part.call(head,Vector3(x,-0.045,0.415),Vector3(0.074,0.122,0.065),INK)
		part.call(head,Vector3(x*2.68,-0.04,0),Vector3(0.17,0.21,0.16),skin)
		var arm := Node3D.new()
		body.add_child(arm)
		arm.position = Vector3(side*0.28,1.04,0)
		arms.append(arm)
		part.call(arm,Vector3(0,-0.32,0),Vector3(0.18,0.66,0.19),skin)
		part.call(arm,Vector3(0,-0.14,0),Vector3(0.26,0.39,0.28),shirt)
		part.call(arm,Vector3(0,-0.66,0),Vector3(0.25,0.30,0.26),skin)
	for i in range(-2,3):
		part.call(head,Vector3(i*0.04,-0.19+0.007*i*i,0.405),Vector3.ONE*0.046,INK)

func watch(p: Vector3, dt: float) -> void:
	var offset := p-position
	visible = offset.length_squared() < 420.0*420.0
	if not visible: return
	phase += dt*(8.6 if eager else 6.8)
	var distance := offset.length()
	var attention := 1.0-smoothstep(100,165,distance)
	wave = move_toward(wave, attention, dt*(3.2 if attention > wave else 0.9))
	var yaw := atan2(offset.x,offset.z)
	rotation.y = lerp_angle(rotation.y,lerp_angle(home,yaw,attention),1.0-exp(-dt*6.0))
	head.rotation.x = clampf(-offset.y/maxf(distance,1.0),-0.42,0.58)*wave
	var beat := sin(phase)
	body.position.y = (0.02+wave*0.055)*beat
	body.rotation.z = 0.055*wave*beat
	for i in 2:
		var lift := wave if eager or i == 1 else 0.0
		arms[i].rotation.z = (-1 if i == 0 else 1)*lerpf(0.38,2.34+0.37*beat,lift)
