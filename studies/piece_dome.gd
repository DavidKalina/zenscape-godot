extends Node3D
## A piece to fly on its own: the granite dome in its meadow
## (scripts/pieces/dome.gd holds its land and every size). Greybox: the land
## a vertex-coloured mesh (grass, scree, pale granite), drawn finely over
## the dome with each cell split along the diagonal that follows the land
## (so the face's edges don't saw-tooth, as studies/piece_scarp.gd), and
## coarser over the meadow; stand-in trees (cone and trunk). Flown by the
## game's plane and chase camera as studies/piece_fin_ridge.gd sets them
## up; the plane meets the land through its height as drawn (no crash: it
## skims and is turned aside), the trees through static bodies on
## RuinBump.LAYER.
##
## Keys: as endless flight (A D bank, W S pitch, mouse steers, Shift brake,
## Space boost, Q E knife edge), R back to the start.
## Flags: --at=x,z --alt=m --heading=deg (the launch; default south-east of
## the dome, heading north along its face).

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
const Dome = preload("res://scripts/pieces/dome.gd")

## The land's meshes: the dome's box finely, the meadow coarser (m a step).
const FINE := 2.5
const COARSE := 10.0
## How far (m) a cell's two diagonal middles must differ before the land at
## its middle picks the split.
const SPLIT_GAP := 0.5
## A cut wins a cell only if it misses the land at the middle by less than
## this share of the other's miss.
const SPLIT_CLEAR := 0.5
## How far up the face (m) its foot fades from scree to granite.
const FOOT_STAIN := 30.0
const GRASS := Color("5f8a3a")
const GRASS_DRY := Color("7a8f45")
const GRASS_LUSH := Color("4f7f36")
const SOIL := Color("4a5a30")
const SCREE := Color("8a7a66")
const SCREE_DARK := Color("6e6252")
const GRANITE := Color("d3cbb9")
const GRANITE_SHADE := Color("aaa190")
const GRANITE_GREY := Color("b3b0a6")
const GRANITE_FRESH := Color("ece6d8")
const GRANITE_OLD := Color("9d9a8e")
const GRANITE_WET := Color("6f685c")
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
var _space: PhysicsDirectSpaceState3D
var _fly_look := Vector2.ZERO
var _start := Vector3(430.0,120.0,820.0)
var _heading := deg_to_rad(4.0)
## The fine grid over the dome (drawn, and ridden by the plane).
var _box := Rect2()
var _hs := PackedFloat32Array()
var _n := 0
var _m := 0
## Per fine cell: 1 split along its (0,0)-(1,1) diagonal, else (1,0)-(0,1).
var _split := PackedByteArray()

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
	_build_trees()
	print("dome piece: land %d ms, trees %d ms (%d)" % [t1-t0,Time.get_ticks_msec()-t1,tree_count])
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
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color("d8e0e0")
	environment.fog_density = 0.00012
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	# From the south-east and fairly low, so the east face is lit across
	# and the slabs' shells catch a line of shade.
	sun.rotation_degrees = Vector3(-34.0,62.0,0.0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1200.0
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = GlideCamera.FOV
	camera.far = 5000.0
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

func _build_land() -> void:
	var r := Dome.reach().grow(40.0)
	var x0 := floorf(r.position.x/COARSE)*COARSE
	var z0 := floorf(r.position.y/COARSE)*COARSE
	var x1 := ceilf(r.end.x/COARSE)*COARSE
	var z1 := ceilf(r.end.y/COARSE)*COARSE
	_box = Rect2(x0,z0,x1-x0,z1-z0)
	var half := ceilf((Dome.MEADOW_R+Dome.RIM_RUN)/COARSE)*COARSE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	_build_fine(m)
	_build_meadow(Vector2(-half,-half),int(half*2.0/COARSE),m)

## The dome's box: a fine grid, each cell split along the diagonal that
## follows the land.
func _build_fine(mat: Material) -> void:
	_n = int(round(_box.size.x/FINE))+1
	_m = int(round(_box.size.y/FINE))+1
	_hs.resize(_n*_m)
	var paints := PackedColorArray()
	paints.resize(_n*_m)
	var soils := PackedFloat32Array()
	soils.resize(_n*_m)
	var bs := PackedFloat32Array()
	bs.resize(_n*_m)
	for j in _m:
		for i in _n:
			var x := _box.position.x+i*FINE
			var z := _box.position.y+j*FINE
			var p := Dome.parts(x,z)
			var k := j*_n+i
			bs[k] = Dome.boulder(x,z)
			_hs[k] = Dome.floor_height(x,z)+Dome.join(p)+bs[k]
			paints[k] = Dome.paint(x,z,p)
			soils[k] = Dome.soil(x,z) if paints[k].r < 0.99 and p.x+p.y > 1.0 else 0.0
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	verts.resize(_n*_m)
	normals.resize(_n*_m)
	colours.resize(_n*_m)
	for j in _m:
		for i in _n:
			var k := j*_n+i
			var y := _hs[k]
			# Two cells each way: smooth across the face's lip and foot,
			# whichever column they fall in.
			var il := maxi(i-2,0)
			var ir := mini(i+2,_n-1)
			var jd := maxi(j-2,0)
			var ju := mini(j+2,_m-1)
			var nm := Vector3((_hs[j*_n+il]-_hs[j*_n+ir])/float(ir-il),1.0,(_hs[jd*_n+i]-_hs[ju*_n+i])/float(ju-jd)).normalized()
			var x := _box.position.x+i*FINE
			var z := _box.position.y+j*FINE
			verts[k] = Vector3(x,y,z)
			normals[k] = nm
			colours[k] = _colour(x,z,y,nm,paints[k],soils[k],smoothstep(1.0,2.5,bs[k]))
	var index := PackedInt32Array()
	index.resize((_n-1)*(_m-1)*6)
	_split.resize(_n*_m)
	# Where a cell's two diagonals disagree, split it along the one whose
	# middle matches the land at the cell's middle, so a slanting crease (the
	# face's lip and foot) follows the cut instead of zig-zagging.
	for j in _m-1:
		for i in _n-1:
			var a := j*_n+i
			var m1 := (_hs[a]+_hs[a+_n+1])*0.5
			var m2 := (_hs[a+1]+_hs[a+_n])*0.5
			if absf(m1-m2) > SPLIT_GAP:
				var c := Dome.height(_box.position.x+(i+0.5)*FINE,_box.position.y+(j+0.5)*FINE)
				# Only a clear winner: where both cuts miss alike (a crease
				# running along the grid, as the face does), the cells keep
				# one cut, or the face pleats row by row.
				var e1 := absf(m1-c)
				var e2 := absf(m2-c)
				_split[a] = 1 if e1 < e2*SPLIT_CLEAR else 0
	var o := 0
	for j in _m-1:
		for i in _n-1:
			var a := j*_n+i
			if _split[a] == 1:
				index[o] = a; index[o+1] = a+1; index[o+2] = a+_n+1
				index[o+3] = a; index[o+4] = a+_n+1; index[o+5] = a+_n
			else:
				index[o] = a; index[o+1] = a+1; index[o+2] = a+_n
				index[o+3] = a+1; index[o+4] = a+_n+1; index[o+5] = a+_n
			o += 6
	_add_mesh("Dome",verts,normals,colours,index,mat)

## The meadow round the dome's box, a coarse grid with the box left out.
func _build_meadow(origin: Vector2, n: int, mat: Material) -> void:
	var w := n+1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	verts.resize(w*w)
	normals.resize(w*w)
	colours.resize(w*w)
	var e := COARSE
	for j in w:
		for i in w:
			var x := origin.x+i*COARSE
			var z := origin.y+j*COARSE
			var y := Dome.height(x,z)
			var nm := Vector3(Dome.floor_height(x-e,z)-Dome.floor_height(x+e,z),2.0*e,
				Dome.floor_height(x,z-e)-Dome.floor_height(x,z+e)).normalized()
			var k := j*w+i
			verts[k] = Vector3(x,y,z)
			normals[k] = nm
			colours[k] = _colour(x,z,y,nm,Color(smoothstep(1.0,3.0,Dome.outcrop(x,z)),0.0,0.0,0.0),0.0,1.0)
	var index := PackedInt32Array()
	for j in n:
		for i in n:
			var c := origin+Vector2((i+0.5)*COARSE,(j+0.5)*COARSE)
			if _box.has_point(c): continue
			var a := j*w+i
			index.append_array([a,a+1,a+w,a+1,a+w+1,a+w])
	_add_mesh("Meadow",verts,normals,colours,index,mat)

func _add_mesh(label: String, verts: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray,
		index: PackedInt32Array, mat: Material) -> void:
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
	node.material_override = mat
	add_child(node)

## Grass (its tone with slope and height), the talus's scree, the dome's
## granite in two tones, lighter where fresh, darker down the water
## streaks, grey on the fallen blocks and outcrops (`weathered`); `paint`
## from Dome.paint (granite, scree, fresh, wet).
func _colour(x: float, z: float, y: float, nm: Vector3, paint: Color, soil: float, weathered: float) -> Color:
	var tint := paint.r
	var steep := smoothstep(0.97,0.75,nm.y)
	var c := GRASS.lerp(GRASS_LUSH,0.5+0.5*sin(x*0.0041+0.4)*sin(z*0.0057+1.0))
	# Drier up the slopes and on the rises.
	c = c.lerp(GRASS_DRY,clampf(0.6*steep+0.03*maxf(y-4.0,0.0),0.0,0.75))
	# Soil gathered on the rock: dark, mossy.
	c = c.lerp(SOIL,soil)
	var scree := SCREE.lerp(SCREE_DARK,0.5+0.5*sin(x*0.13)*sin(z*0.11))
	var screed := paint.g
	# The face's foot stained down into the scree over FOOT_STAIN m, so the
	# colour's edge doesn't tooth where the face's last row falls.
	if tint > 0.0 and x > Dome.face_x(z)-FINE and y < Dome.face_foot(z)+FOOT_STAIN and weathered < 0.5:
		tint *= smoothstep(Dome.face_foot(z),Dome.face_foot(z)+FOOT_STAIN,y)
		screed = maxf(screed,1.0-tint)
	c = c.lerp(scree,screed)
	# Two granite tones in broad patches, darker where steep.
	var tone := smoothstep(-0.3,0.5,sin(x*0.0093+z*0.0041+1.3)+0.6*sin(z*0.0151-x*0.006))
	var stone := GRANITE.lerp(GRANITE_GREY,tone*0.85)
	stone = stone.lerp(GRANITE_SHADE,0.35*steep)
	# Fallen blocks and outcrops: long weathered, grey with lichen.
	stone = stone.lerp(GRANITE_OLD.lerp(GRANITE_SHADE,0.5+0.5*sin(x*0.7+z*0.5)),weathered*0.85)
	stone = stone.lerp(GRANITE_FRESH,paint.b)
	stone = stone.lerp(GRANITE_WET,paint.a*0.7)
	c = c.lerp(stone,tint)
	return c.lerp(c*0.93,0.5+0.5*sin(x*0.07)*sin(z*0.09))

## The stand-in trees: a trunk and a cone crown each (two MultiMeshes), and
## a cylinder on RuinBump.LAYER each for the plane to glance off.
func _build_trees() -> void:
	var list := Dome.trees()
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
	rng.seed = Dome.TREE_SEED+1
	for i in list.size():
		var t: Dictionary = list[i]
		var at: Vector3 = t.at
		at.y = height(at.x,at.z)-0.3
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

## The land's height at (x, z) as drawn: the fine grid's triangles over the
## dome, the meadow's own height elsewhere.
func height(x: float, z: float) -> float:
	if _n == 0 or not _box.has_point(Vector2(x,z)): return Dome.height(x,z)
	var u := clampf((x-_box.position.x)/FINE,0.0,_n-1.001)
	var v := clampf((z-_box.position.y)/FINE,0.0,_m-1.001)
	var i := int(u)
	var j := int(v)
	var fu := u-i
	var fv := v-j
	var k := j*_n+i
	var h00 := _hs[k]
	var h10 := _hs[k+1]
	var h01 := _hs[k+_n]
	var h11 := _hs[k+_n+1]
	if _split[k] == 1:
		if fu >= fv: return h00+fu*(h10-h00)+fv*(h11-h10)
		return h00+fv*(h01-h00)+fu*(h11-h01)
	if fu+fv <= 1.0: return h00+fu*(h10-h00)+fv*(h01-h00)
	return h11+(1.0-fu)*(h01-h11)+(1.0-fv)*(h10-h11)

## The plane's ground (SkyGlide `step`): the land's height under it.
func ground(p: Vector3) -> Variant:
	return height(p.x,p.z)

## Flying from `at` on `heading`, at cruise, the chase camera behind it.
func launch(at: Vector3, heading: float) -> void:
	plane = SkyPlane.new()
	plane.use_flight_speed()
	plane.use_pace(FlightPace.speed(pace))
	plane.use_weight(weight)
	plane.floor_y = -40.0
	plane.ceiling_y = Dome.DOME_H+700.0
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
	chase.floor_at = func(p: Vector3) -> float: return height(p.x,p.z)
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

## Back to the start: south-east of the dome, heading north along its face.
func respawn() -> void:
	launch(Vector3(_start.x,height(_start.x,_start.z)+_start.y,_start.z),_heading)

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
	return p.y-height(p.x,p.z)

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
	return p.y < height(p.x,p.z)+0.3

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
