extends Node3D
## A piece to fly on its own: the hogback, a row of tilted slabs across a
## meadow (scripts/pieces/hogback.gd holds its land and every size).
## Greybox: the land a vertex-coloured mesh (meadow grass, the slabs' grassy
## backs, bare rock by slope, the faces' pale layered stone), stand-in trees
## (cone and trunk). The range's box is drawn finely, its cells split along
## the diagonal that follows the land (as studies/piece_scarp.gd), the meadow
## round it coarser. Flown by the game's plane and chase camera as
## studies/piece_fin_ridge.gd sets them up; the plane meets the land through
## its height, the trees through static bodies on RuinBump.LAYER.
##
## Keys: as endless flight (A D bank, W S pitch, mouse steers, Shift brake,
## Space boost, Q E knife edge), R back to the start.
## Flags: --at=x,z --alt=m --heading=deg (the launch; default out on the
## face side, south of the range, heading north straight at the notch,
## a little above its floor, with the ground gap off to the left).

const SkyPlane = preload("res://scripts/sky_plane.gd")
const PlaneFigure = preload("res://scripts/plane_figure.gd")
const PlaneGroundScale = preload("res://scripts/plane_ground_scale.gd")
const GlideCamera = preload("res://scripts/glide_camera.gd")
const WorldScale = preload("res://scripts/world_scale.gd")
const FlightWeight = preload("res://scripts/flight_weight.gd")
const FlightPace = preload("res://scripts/flight_pace.gd")
const RuinBump = preload("res://scripts/ruin_bump.gd")
const Pad = preload("res://scripts/pad.gd")
const LaunchArgs = preload("res://scripts/launch_args.gd")
const Hog = preload("res://scripts/pieces/hogback.gd")

## The land's meshes: the range's box finely, the meadow coarser (m a step;
## COARSE a whole number of FINE steps).
const FINE := 2.5
const COARSE := 10.0
## How far (m) a cell's two diagonal middles must differ before the land at
## its middle picks the split.
const SPLIT_GAP := 0.5
const GRASS := Color("5f8a3a")
const GRASS_DRY := Color("7d8f45")
const BACK_GRASS := Color("6a8c3c")
const ROCK := Color("8a7a66")
const ROCK_DARK := Color("6e6252")
const GRANITE := Color("cbbfa8")
const GRANITE_BAND := Color("968670")
const SCREE := Color("b2a891")
const LEAF := Color("2f5a28")
const LEAF_LIGHT := Color("4c7a30")
const BARK := Color("4a3a2a")

const FLY_LOOK := 0.0025
const STICK_LOOK := 2.4
const LOOK_LINGER := 2.5
const RUSH_FOV := 1.8
const CLOSE_IN := 0.12
const CLOSE_DOWN := 0.18

var plane: SkyPlane
var figure: PlaneFigure
var chase: GlideCamera
var camera: Camera3D
var ground_scale := PlaneGroundScale.new()
var weight := FlightWeight.flag(FlightWeight.DEFAULT)
var pace := FlightPace.flag(FlightPace.DEFAULT)
## Set by a driver (tools/harness): its ticks fly the plane, not _physics_process.
var scripted := false
var flight_ready := false
var tree_count := 0
var land_ms := 0
var _space: PhysicsDirectSpaceState3D
var _fly_look := Vector2.ZERO
var _start := Vector3(60.0,64.0,520.0)
var _heading := 0.0

func _ready() -> void:
	Pad.ensure()
	for a: String in LaunchArgs.user_args():
		if a.begins_with("--at="):
			var p := a.get_slice("=",1).split(",")
			if p.size() >= 2: _start = Vector3(float(p[0]),_start.y,float(p[1]))
		elif a.begins_with("--alt="): _start.y = a.get_slice("=",1).to_float()
		elif a.begins_with("--heading="): _heading = deg_to_rad(a.get_slice("=",1).to_float())
	_build_light()
	var t0 := Time.get_ticks_msec()
	_build_land()
	var t1 := Time.get_ticks_msec()
	land_ms = t1-t0
	_build_trees()
	print("hogback piece: land %d ms, trees %d ms (%d)" % [land_ms,Time.get_ticks_msec()-t1,tree_count])
	_build_ui()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = get_world_3d().direct_space_state
	respawn()
	flight_ready = true
	if not scripted and get_tree().current_scene == self and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_light() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("4f86c6")
	sky.sky_horizon_color = Color("dfe6e4")
	sky.ground_bottom_color = Color("4a5a3a")
	sky.ground_horizon_color = Color("dfe6e4")
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color("d8e0e0")
	environment.fog_density = 0.0001
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	# From the south-west, high enough that the backs (facing north) are lit
	# too, low enough that the faces' flutes and the slabs' ends shade apart.
	sun.rotation_degrees = Vector3(-52.0,-55.0,0.0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1200.0
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = GlideCamera.FOV
	camera.far = 6000.0
	add_child(camera)
	camera.current = true

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hint := Label.new()
	hint.text = "A D bank  ·  W S pitch  ·  mouse steers  ·  Space boost  ·  Shift brake  ·  Q E knife edge  ·  R back to the start"
	hint.position = Vector2(16.0,12.0)
	hint.add_theme_color_override("font_outline_color",Color(0,0,0,0.7))
	hint.add_theme_constant_override("outline_size",4)
	layer.add_child(hint)

## The range's box, on the coarse grid's lines.
func _range_box() -> Rect2:
	var r := Hog.reach().grow(10.0)
	var x0 := floorf(r.position.x/COARSE)*COARSE
	var z0 := floorf(r.position.y/COARSE)*COARSE
	var x1 := ceilf(r.end.x/COARSE)*COARSE
	var z1 := ceilf(r.end.y/COARSE)*COARSE
	return Rect2(x0,z0,x1-x0,z1-z0)

func _build_land() -> void:
	var box := _range_box()
	var x0 := floorf((-Hog.HALF-Hog.MEADOW_ENDS)/COARSE)*COARSE
	var x1 := ceilf((Hog.HALF+Hog.MEADOW_ENDS)/COARSE)*COARSE
	var z0 := floorf((-Hog.MEADOW_BACK)/COARSE)*COARSE
	var z1 := ceilf((Hog.BOW+Hog.MEADOW_FACE)/COARSE)*COARSE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	_grid("Range",box.position,int(round(box.size.x/FINE)),int(round(box.size.y/FINE)),FINE,Rect2(),true,m)
	_grid("Meadow",Vector2(x0,z0),int(round((x1-x0)/COARSE)),int(round((z1-z0)/COARSE)),COARSE,box,false,m)

## A grid mesh of the land from `origin`, `nx` by `nz` cells of `step` m,
## leaving out the cells inside `hole`; `split`: each cell cut along the
## diagonal that follows the land (no saw-tooth on a slanting edge).
func _grid(label: String, origin: Vector2, nx: int, nz: int, step: float, hole: Rect2, split: bool, m: Material) -> void:
	var w := nx+1
	var bw := nx+3
	var hs := PackedFloat32Array()
	hs.resize(bw*(nz+3))
	# Heights with a one-cell border, for the normals.
	for j in nz+3:
		var z := origin.y+(j-1)*step
		for i in bw:
			hs[j*bw+i] = Hog.height(origin.x+(i-1)*step,z)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	verts.resize(w*(nz+1))
	normals.resize(w*(nz+1))
	colours.resize(w*(nz+1))
	for j in nz+1:
		for i in w:
			var b := (j+1)*bw+(i+1)
			var x := origin.x+i*step
			var z := origin.y+j*step
			var y := hs[b]
			var nm := Vector3(hs[b-1]-hs[b+1],2.0*step,hs[b-bw]-hs[b+bw]).normalized()
			var k := j*w+i
			verts[k] = Vector3(x,y,z)
			normals[k] = nm
			colours[k] = _colour(x,z,y,nm)
	var index := PackedInt32Array()
	index.resize(nx*nz*6)
	var o := 0
	for j in nz:
		for i in nx:
			if hole.size != Vector2.ZERO:
				var c := origin+Vector2((i+0.5)*step,(j+0.5)*step)
				if hole.has_point(c): continue
			var a := j*w+i
			var diag := false
			if split:
				var h00 := verts[a].y
				var h11 := verts[a+w+1].y
				var h10 := verts[a+1].y
				var h01 := verts[a+w].y
				var m1 := (h00+h11)*0.5
				var m2 := (h10+h01)*0.5
				if absf(m1-m2) > SPLIT_GAP:
					var mid := Hog.height(origin.x+(i+0.5)*step,origin.y+(j+0.5)*step)
					diag = absf(m1-mid) < absf(m2-mid)
			if diag:
				index[o] = a; index[o+1] = a+1; index[o+2] = a+w+1
				index[o+3] = a; index[o+4] = a+w+1; index[o+5] = a+w
			else:
				index[o] = a; index[o+1] = a+1; index[o+2] = a+w
				index[o+3] = a+1; index[o+4] = a+w+1; index[o+5] = a+w
			o += 6
	index.resize(o)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = m
	add_child(node)

func _colour(x: float, z: float, y: float, nm: Vector3) -> Color:
	# Grass: drier on the steeper and higher ground, lusher low and flat; a
	# slow change over the meadow, no blotches.
	var up := y-Hog.floor_height(x,z)
	var c := GRASS.lerp(GRASS_DRY,clampf(0.15+0.12*sin(x*0.0021+1.0)+0.08*sin(z*0.0027+0.3),0.0,1.0))
	if up > 1.0: c = c.lerp(BACK_GRASS,clampf(up/60.0,0.0,1.0))
	c = c.lerp(GRASS_DRY,smoothstep(0.97,0.8,nm.y)*0.5)
	var rock := smoothstep(Hog.ROCK_UP+0.08,Hog.ROCK_UP-0.06,nm.y)
	var stone := ROCK
	var tint := Hog.tint(x,z) if up > 0.5 else 0.0
	# The shared bedding: alternate beds (Hog.BEDS) a shade darker, the same
	# levels across every slab, dipping with the back slope; so the faces
	# show stacked bands and the broken ends and the notch's walls the tilt.
	var q := Hog.bed(x,z) if rock > 0.2 or tint > 0.0 else -1000.0
	var band := 0.0
	if q > -999.0:
		var k := 0
		while k < Hog.BEDS.size() and q > float(Hog.BEDS[k]): k += 1
		var lo := float(Hog.BEDS[k-1]) if k > 0 else -20.0
		var hi := float(Hog.BEDS[k]) if k < Hog.BEDS.size() else lo+20.0
		var edge := smoothstep(-4.0,5.0,q-lo)*smoothstep(-4.0,5.0,hi-q)
		band = (1.0 if k%2 == 1 else 0.25)*edge
	stone = stone.lerp(ROCK_DARK.darkened(0.1),band*0.6)
	if tint > 0.0:
		var granite := GRANITE.lerp(GRANITE_BAND,band*0.9)
		stone = stone.lerp(granite,tint)
		rock = maxf(rock,tint*smoothstep(Hog.ROCK_UP+0.25,Hog.ROCK_UP+0.05,nm.y))
	# Scree under the faces: one even tone, its edge in tongues (Hog.scree).
	var sc := Hog.scree(x,z) if up > 0.5 else 0.0
	if sc > 0.0: c = c.lerp(SCREE,sc*(1.0-rock))
	return c.lerp(stone,rock)

## The stand-in trees: a trunk and a cone crown each (two MultiMeshes), and
## a cylinder on RuinBump.LAYER each for the plane to glance off.
func _build_trees() -> void:
	var list := Hog.trees()
	tree_count = list.size()
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.0
	crown.height = 1.0
	crown.radial_segments = 8
	crown.rings = 1
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.6
	trunk.bottom_radius = 1.0
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunk.rings = 1
	var crowns := _multi(crown,list.size(),"Crowns")
	var trunks := _multi(trunk,list.size(),"Trunks")
	var body := StaticBody3D.new()
	body.name = "TreeBodies"
	body.collision_layer = RuinBump.LAYER
	body.collision_mask = 0
	add_child(body)
	var rng := RandomNumberGenerator.new()
	rng.seed = Hog.TREE_SEED+1
	for i in list.size():
		var t: Dictionary = list[i]
		var at: Vector3 = t.at
		var tall := float(t.tall)
		var r := tall*rng.randf_range(0.2,0.28)
		var spin := Basis(Vector3.UP,rng.randf()*TAU)
		crowns.set_instance_transform(i,Transform3D(spin.scaled(Vector3(r,tall*0.8,r)),at+Vector3.UP*(tall*0.2+tall*0.4)))
		crowns.set_instance_color(i,LEAF.lerp(LEAF_LIGHT,rng.randf()))
		trunks.set_instance_transform(i,Transform3D(spin.scaled(Vector3(tall*0.025,tall*0.3,tall*0.025)),at+Vector3.UP*tall*0.15))
		trunks.set_instance_color(i,BARK)
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r*0.7
		cyl.height = tall
		shape.shape = cyl
		shape.position = at+Vector3.UP*tall*0.5
		body.add_child(shape)

func _multi(mesh: Mesh, count: int, label: String) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = m
	add_child(node)
	return mm

## The plane's ground (SkyGlide `step`): the land's height under it.
func ground(p: Vector3) -> Variant:
	return Hog.height(p.x,p.z)

## Flying from `at` on `heading`, at cruise, the chase camera behind it.
func launch(at: Vector3, heading: float) -> void:
	plane = SkyPlane.new()
	plane.use_flight_speed()
	plane.use_pace(FlightPace.speed(pace))
	plane.use_weight(weight)
	plane.floor_y = -40.0
	plane.ceiling_y = 1200.0
	plane.stone = func(_p: Vector3) -> bool: return true
	plane.launch(at,heading,plane.cruise(),false)
	if figure == null:
		figure = PlaneFigure.new()
		figure.name = "Plane"
		add_child(figure)
	figure.reset(plane)
	ground_scale.reset(false)
	ground_scale.apply(figure)
	figure._mark.visible = false
	chase = GlideCamera.new()
	chase.framed = true
	chase.floor_at = func(p: Vector3) -> float: return Hog.height(p.x,p.z)
	chase.reset(plane,at+(-plane.forward()*GlideCamera.BACK.x+Vector3.UP*GlideCamera.UP.x)*ground_scale.size(),camera.fov)
	chase.linger = LOOK_LINGER
	chase.use_weight(FlightWeight.knobs(weight))
	chase.close_in = CLOSE_IN
	chase.close_down = CLOSE_DOWN
	chase.speed_fov = RUSH_FOV
	chase.size = ground_scale.size()
	chase.lift = ground_scale.lift()
	var span := WorldScale.TOY_SPAN*ground_scale.size()
	chase.near = span*GlideCamera.NEAR_SPANS
	chase.extent = span*0.5
	chase.cruise = plane.cruise()/float(plane.pace_scale)
	var view := get_viewport().get_visible_rect().size
	if view.y > 0.0: chase.aspect = view.x/view.y
	_frame(0.0)

## Back to the start: out on the face side, heading at the range.
func respawn() -> void:
	launch(Vector3(_start.x,Hog.height(_start.x,_start.z)+_start.y,_start.z),_heading)

func _physics_process(delta: float) -> void:
	if flight_ready and not scripted: tick(delta,_fly_input())

## One tick with `input` (the keys', or a driver's).
func tick(delta: float, input: Dictionary) -> void:
	var was: Vector3 = plane.position
	plane.step(delta,input,Callable(self,"ground"))
	if _space != null: RuinBump.bump(_space,plane,was)
	figure.update(delta,plane,0.0,Callable(self,"ground"),false)
	_frame(delta)

## The plane's middle over the ground (m).
func clearance() -> float:
	var p: Vector3 = plane.position
	return p.y-Hog.height(p.x,p.z)

func _frame(delta: float) -> void:
	if not scripted:
		var right := Pad.stick(&"look_left",&"look_right",&"look_up",&"look_down")
		if right != Vector2.ZERO: chase.turn(Vector2(-right.x,-right.y)*STICK_LOOK*maxf(delta,0.0))
		chase.free_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or right != Vector2.ZERO
	chase.step(delta,plane,0.0,_solid)
	var way := chase.look-chase.eye
	if way.length() < 0.01: way = plane.forward()
	camera.global_transform = Transform3D(Basis.looking_at(way,Vector3.UP),chase.eye)
	if chase.roll != 0.0: camera.rotate_object_local(Vector3.BACK,chase.roll)
	camera.fov = chase.fov

## Under the land, for the camera to keep out of.
func _solid(p: Vector3) -> bool:
	return p.y < Hog.height(p.x,p.z)+0.3

func _fly_input() -> Dictionary:
	var stick := Input.get_vector(&"move_left",&"move_right",&"move_forward",&"move_back")
	var keys := (1.0 if Input.is_key_pressed(KEY_E) else 0.0)-(1.0 if Input.is_key_pressed(KEY_Q) else 0.0)
	var lean := clampf(keys+Input.get_action_strength(&"fly_lean_right")-Input.get_action_strength(&"fly_lean_left"),-1.0,1.0)
	var input := {"turn":stick.x,"pitch":stick.y,"look":_fly_look,"lean":lean,
		"boost":Input.get_action_strength(&"fly_boost"),"brake":Input.get_action_strength(&"fly_brake"),"roll":0.0}
	_fly_look = Vector2.ZERO
	return input

func _unhandled_input(event: InputEvent) -> void:
	if not flight_ready: return
	if event is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): chase.turn(Vector2(-event.relative.x,-event.relative.y)*FLY_LOOK)
		else: _fly_look += Vector2(event.relative.x,-event.relative.y)*FLY_LOOK
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_R: respawn()
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
