extends RefCounted
## A crossing is batched into one mesh, including the hardware and lamps.
## All points are local to the bridge. UV is in metres along each member.
const SURFACE = preload("res://shaders/timber_bridge.gdshader")
const HALF := 4.7
const DEPTH := 0.6
const CABLE := 8.5
const LINTEL := 9.5
const OAK := Color("a95529")
const END := Color("73391e")
const BEAM := Color("673619")
const HEMP := Color("e6ae5f")
const TAR := Color("67422a")
const IRON := Color("433934")
const BRASS := Color("bd7930")
const BOARDS := [Color("bd7743"),Color("ac5d31"),Color("ae6b3e"),Color("99522c"),Color("c17f4c")]
enum {WOOD, BOARD, CUT, ROPE, METAL, GLASS, STONE}

var _mesh := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()
var _half_span: float

func _init(key: int, span_length: float) -> void:
	_rng.seed = key
	_half_span = span_length*0.5
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent: Node3D) -> void:
	var model := MeshInstance3D.new()
	model.name = "Timber"
	model.mesh = _mesh.commit()
	var surface := ShaderMaterial.new()
	surface.shader = SURFACE
	model.material_override = surface
	model.visibility_range_end = 2400.0
	parent.add_child(model)

func _vertex(p: Vector3, u: float, v: float) -> void:
	_mesh.set_uv(Vector2(u,v))
	_mesh.add_vertex(p)

func _face(at: Vector3, a: Vector3, b: Vector3, kind: int, tag: float) -> void:
	var x := a.length()
	var y := b.length()
	_mesh.set_normal(b.cross(a).normalized())
	_mesh.set_uv2(Vector2(kind+tag,y))
	_vertex(at-a-b,-x,-y)
	_vertex(at+a-b,x,-y)
	_vertex(at+a+b,x,y)
	_vertex(at-a-b,-x,-y)
	_vertex(at+a+b,x,y)
	_vertex(at-a+b,-x,y)

## Width across the member, depth along its local up. Keep the grain
## running the length of the beam even on steep braces and cut ends.
func beam(a: Vector3, b: Vector3, width: float, depth: float, tone: Color,
		up := Vector3.UP, kind := WOOD, joint_inset := 0.0) -> void:
	var axis := a.direction_to(b)
	var side := axis.cross(up).normalized()
	var x := (b-a)*0.5
	var y := side.cross(axis)*(depth*0.5)
	var z := side*(width*0.5)
	var mid := (a+b)*0.5
	var tag := _rng.randf_range(0.05,0.95)
	# Store the distance from the beam centre to its joints (0–8 m)
	# in the opaque timber's unused vertex alpha.
	if kind == WOOD:
		tone.a = clampf((x.length()-joint_inset)/8.0,0.0,1.0)
	_mesh.set_color(tone.srgb_to_linear())
	_face(mid+y,x,z,kind,tag)
	_face(mid-y,x,-z,kind,tag)
	_face(mid+z,x,-y,kind,tag)
	_face(mid-z,x,y,kind,tag)
	var cut := CUT if kind == WOOD or kind == BOARD else kind
	_face(a,y,z,cut,tag)
	_face(b,z,y,cut,tag)

## Round hemp. The second UV wraps once so the shader's three strands
## meet at the seam and stay the same pitch on short and long lengths.
func rope(a: Vector3, b: Vector3, radius: float, color := TAR) -> void:
	var axis := a.direction_to(b)
	var u := axis.cross(Vector3.RIGHT if absf(axis.y)>0.97 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var length := a.distance_to(b)
	var prev := u*radius
	_mesh.set_color(color.srgb_to_linear())
	_mesh.set_uv2(Vector2(ROPE,radius))
	for k in 7:
		var t := (k+1)/7.0
		var next := radius*(cos(TAU*t)*u+sin(TAU*t)*v)
		_mesh.set_normal((prev+next).normalized())
		var s := k/7.0
		_vertex(a+prev,0,s)
		_vertex(b+prev,length,s)
		_vertex(b+next,length,t)
		_vertex(a+prev,0,s)
		_vertex(b+next,length,t)
		_vertex(a+next,0,t)
		prev = next

func deck(p: Vector3, q: Vector3, across: Vector3) -> void:
	var way := p.direction_to(q)
	var up := across.cross(way)
	var count := ceili(p.distance_to(q)/0.62)
	var pitch := p.distance_to(q)/count
	for i in count:
		var at := p.lerp(q,(i+0.5)/count)-up*0.12
		var left := HALF+_rng.randf_range(0.16,0.33)
		var right := HALF+_rng.randf_range(0.16,0.33)
		var tone: Color = BOARDS[_rng.randi_range(0,BOARDS.size()-1)]
		# Shade the ends under the rail posts, with a broader patch at
		# the gate feet and lanterns. Local X runs between the towers.
		var post := pitch*(mini(i,count-1-i)+0.5)
		var gate := absf(absf(at.x)-_half_span)
		tone.a = minf(lerpf(0.42,1.0,smoothstep(0.0,1.0,post)),
				lerpf(0.32,1.0,smoothstep(1.6,3.5,gate)))
		beam(at-across*left,at+across*right,pitch-0.024,0.24,tone,up,BOARD)
	# Four stringers carry the longer boards. Staggered ends tuck into
	# the transverse bearers where each pair of hangers takes the load.
	for side: float in [-1.0,1.0]:
		for offset: float in [HALF-0.24,HALF/3.0]:
			var shift := across*side*offset-Vector3.UP*0.39
			beam(p+shift-way*0.06,q+shift+way*0.06,0.32,0.36,BEAM)
	var bearer := p-Vector3.UP*0.43
	beam(bearer-across*(HALF+0.45),bearer+across*(HALF+0.45),0.32,0.34,END,up)

func rail(a: Vector3, b: Vector3, top: Vector3, next: Vector3, post: bool) -> void:
	rope(top,next,0.158)
	rope(a+Vector3.UP*1.16,b+Vector3.UP*1.16,0.071,HEMP)
	rope(a+Vector3.UP*0.54,b+Vector3.UP*0.54,0.041,TAR)
	if not post: return
	var way := (b-a).slide(Vector3.UP).normalized()
	beam(a-Vector3.UP*0.55,a+Vector3.UP*1.34,0.23,0.24,OAK,way,WOOD,0.44)
	rope(a-Vector3.UP*0.46,top,0.079)
	beam(a+Vector3.UP*0.96,a+Vector3.UP*1.13,0.27,0.28,IRON,way,METAL)
	rope(top-way*0.18,top+way*0.18,0.195,HEMP)

# Several tight turns around a squared joint, with the ropes just
# overlapping at the corners.
func _wrap(at: Vector3, x: Vector3, y: Vector3, axis: Vector3, turns: int) -> void:
	for j in turns:
		var p := at+axis*(j-0.5*(turns-1))*0.145
		for side: float in [-1.0,1.0]:
			rope(p+x*side-y,p+x*side+y,0.081,HEMP)
			rope(p+y*side-x,p+y*side+x,0.081,HEMP)

func _lamp(p: Vector3, along: Vector3, across: Vector3) -> Vector3:
	var up := Vector3.UP
	beam(p,p+up*0.12,0.82,0.82,IRON,along,METAL)
	var bottom := p+up*0.12
	var top := p+up*0.76
	beam(bottom,top,0.53,0.53,Color("ffad38"),along,GLASS)
	for side: float in [-1.0,1.0]:
		for back: float in [-1.0,1.0]:
			var foot := p+(along*back+across*side)*0.27
			beam(foot,foot+up*0.77,0.067,0.067,IRON,along,METAL)
	beam(p+up*0.76,p+up*0.88,0.88,0.88,IRON,along,METAL)
	beam(p+up*0.88,p+up*1.02,0.58,0.58,BRASS,along,METAL)
	beam(p+up*1.02,p+up*1.23,0.23,0.23,IRON,along,METAL)
	return (bottom+top)*0.5

## The gate faces inland. Two parallel lintels sandwich the tenons,
## leaving the centre clear up to the underside of the beams.
func gate(seat: Vector3, inland: Vector3, foot: float, lamps: PackedVector3Array) -> Vector3:
	var across := inland.cross(Vector3.UP)
	var up := Vector3.UP
	var sill := seat-up*0.79
	var rail := seat+up*LINTEL
	beam(sill-across*(HALF+1.25),sill+across*(HALF+1.25),1.85,0.92,BEAM)
	for side: float in [-1.0,1.0]:
		var head := rail+inland*side*0.86
		beam(head-across*(HALF+2.05),head+across*(HALF+2.05),0.72,1.12,OAK,up,WOOD,2.05)
		var out := across*side
		var mast := seat+out*HALF
		var base := mast+up*foot
		beam(base,mast+up*(LINTEL+1.18),1.1,1.12,OAK,inland,WOOD,1.55)
		beam(mast+up*6.58,rail+out*(HALF-2.16)-up*0.28,0.76,0.71,END)
		beam(base+inland*2.22+out*0.98,mast+up*5.45,0.76,0.76,BEAM)
		beam(base-inland*0.94,mast+up*3.64,0.82,0.68,END)
		for h: float in [0.25,3.42,6.44]:
			var band := mast+up*h
			beam(band-up*0.16,band+up*0.16,1.2,1.22,IRON,inland,METAL)
			for j: float in [-0.37,0.37]:
				var stud := band+out*j
				beam(stud-inland*0.66,stud+inland*0.66,0.12,0.12,BRASS,up,METAL)
		_wrap(mast+up*1.43,out*0.59,inland*0.59,up,3)
		_wrap(mast+up*CABLE,out*0.59,inland*0.59,up,4)
		_wrap(rail+out*HALF,inland*1.25,up*0.59,out,5)
		# A light on either face so each direction has a pair to aim between.
		for face: float in [-1.0,1.0]:
			var plinth := mast+inland*face*1.5-out*0.35
			beam(plinth-up*0.84,plinth+up*1.01,1.02,1.02,END,inland)
			beam(plinth+up*0.82,plinth+up*1.05,1.1,1.1,BRASS,inland,METAL)
			lamps.append(_lamp(plinth+up*1.05,inland,out))
		beam(base+up*0.21-inland*1.16,base+up*0.21+inland*2.48,1.26,0.43,BEAM)
	var pole := rail-across*(HALF+1.65)
	beam(pole,pole+up*3.7,0.19,0.19,END,inland)
	beam(pole+up*3.67,pole+up*3.93,0.29,0.29,BRASS,inland,METAL)
	return pole+up*3.45
