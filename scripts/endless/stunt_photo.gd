extends Node
## A person's photo of the plane (docs/design/stunt-park/spec-three-people.md,
## lane photos). While `watch`ing, a small lens at the person's eye frames
## the plane (zoomed with distance so it reads, aimed a little under it so the
## land shows behind) and renders RATE times a second into a ring of SLOTS
## frames kept on the GPU, each with a note of what was happening then (bank,
## distance, the view's elevation, whether ground or rock was in the way).
## `snap` picks the best of the last WINDOW s, since a move is reported
## only once it is done, and reads that one frame back without a stall when
## the renderer allows (RenderingDevice.texture_get_data_async); `take`
## gives it.
##
## Nothing is made until the first `watch`, and nothing renders while no one
## watches. Headless there is no picture: `take` gives null.
##
## Contract: setup(game), watch(from), unwatch(), snap(at), take() -> Image.

## The photo has been read back (also when `take` had to wait for it).
signal photo_ready(image: Image)

const PlaneFigure = preload("res://scripts/plane_figure.gd")

## 768x512: the scrapbook shows the print about 760 px wide.
const SIZE := Vector2i(768,512)
const RATE := 10.0
const SLOTS := 32
## How far back `snap` looks (s).
const WINDOW := 3.0
## How many wingspans the frame is wide at the plane. The span is read off
## the figure (PlaneFigure.SPAN times its scale, about 2.8 m); 3.3 spans
## put the plane at about 0.3 of the frame's width, a banked one less.
const FILL := 3.3
## Camera3D takes no narrower lens.
const FOV_MIN := 1.0
## How far over the middle a plane above the eye sits (of the frame's
## height), and a plane below it (under the middle, so the land beyond and
## the skyline show over it); and how much a high plane may widen the lens
## to bring the land in (the plane then about a fifth of the width).
const HIGH := 0.18
const LOW := -0.14
const LAND_WIDEN := 1.6
const FOV_MAX := 50.0
## Beyond this the plane is a speck in the haze: no frame is kept.
const FAR := 900.0

var game: Node
var enabled := true
var watching := false
var eye := Vector3.ZERO
## The last kept photo's note: {score, bank, dist, elev, blocked, age}.
var last_info := {}

var _lens: Camera3D
var _source: SubViewport
var _frames: Array[SubViewport] = []
var _notes: Array[Dictionary] = []
var _cursor := 0
var _clock := 0.0
var _next := 0.0
var _photo: Image
var _pending := -1
var _pending_id := 0
## The slot that copies the lens's last render on the next frame (-1: none).
## Copying a frame later, when the lens is known to have drawn, makes the
## order the two viewports draw in not matter.
var _copy := -1
var _span := 2.8

func setup(g: Node) -> void:
	game = g
	name = "StuntPhoto"
	enabled = DisplayServer.get_name() != "headless"
	set_process(false)

func _build() -> void:
	if _source != null: return
	_source = SubViewport.new()
	_source.size = SIZE
	_source.msaa_3d = Viewport.MSAA_4X
	_source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_source)
	_lens = Camera3D.new()
	_lens.near = 0.3
	_lens.far = 7000.0
	var main: Camera3D = game.get("camera") if game != null else null
	if main != null: _lens.far = main.far
	_source.add_child(_lens)
	_lens.current = true
	# Each slot copies the small view on the GPU when written; frozen between.
	for i in SLOTS:
		var slot := SubViewport.new()
		slot.disable_3d = true
		slot.size = SIZE
		slot.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var copy := TextureRect.new()
		copy.size = SIZE
		copy.texture = _source.get_texture()
		slot.add_child(copy)
		add_child(slot)
		_frames.append(slot)
		_notes.append({})

## The plane is near the person whose eye is `from`: start keeping frames.
func watch(from: Vector3) -> void:
	if not enabled: return
	_build()
	if not watching or from.distance_to(eye) > 5.0:
		for i in SLOTS: _notes[i] = {}
	eye = from
	watching = true
	_next = _clock
	set_process(true)

func unwatch() -> void:
	watching = false
	if _source != null: _source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(_pending >= 0 or _copy >= 0)

## The stunt just landed (near `at`): keep the best frame of the last WINDOW s.
func snap(at: Vector3) -> void:
	if not enabled or _source == null: return
	# An earlier stunt's photo never stands in for this one.
	_photo = null
	_pending = -1
	_pending_id += 1
	var best := -1
	var best_score := -INF
	for i in SLOTS:
		var n: Dictionary = _notes[i]
		if n.is_empty() or _clock-float(n.t) > WINDOW: continue
		# The slot the ring writes next could be overwritten under the read.
		if i == _copy: continue
		# The moment of the move (an arch's opening), not a steeper bank later.
		var s := float(n.score)-1.4*smoothstep(20.0,110.0,(n.plane as Vector3).distance_to(at))
		if s > best_score:
			best_score = s
			best = i
	# Every frame had ground or rock in the way: no photo rather than a wall.
	if best < 0 or bool(_notes[best].blocked): return
	var n: Dictionary = _notes[best]
	last_info = {"score":best_score,"bank":n.bank,"dist":n.dist,"elev":n.elev,"blocked":n.blocked,"age":_clock-float(n.t),"slot":best}
	_photo = null
	_read(best)

## The kept photo, or null (headless, or nothing was kept).
func take() -> Image:
	if _photo == null and _pending >= 0:
		# Asked before the quiet read came back: read it now (a stall).
		var img := _frames[_pending].get_texture().get_image()
		_pending = -1
		_pending_id += 1
		_done(img)
	return _photo

func _read(slot: int) -> void:
	_pending = slot
	_pending_id += 1
	var rd := RenderingServer.get_rendering_device()
	var rid := RenderingServer.texture_get_rd_texture(_frames[slot].get_texture().get_rid()) if rd != null else RID()
	if rd == null or not rid.is_valid():
		take()
		return
	var fmt := rd.texture_get_format(rid)
	var id := _pending_id
	rd.texture_get_data_async(rid,0,func(data: PackedByteArray) -> void:
		if id != _pending_id: return
		_pending = -1
		var img: Image = null
		if fmt.format in [RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM,RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB] and data.size() == fmt.width*fmt.height*4:
			img = Image.create_from_data(fmt.width,fmt.height,false,Image.FORMAT_RGBA8,data)
		else:
			img = _frames[slot].get_texture().get_image()
		_done(img))
	set_process(true)

func _done(img: Image) -> void:
	if img == null or img.is_empty(): return
	if img.get_format() != Image.FORMAT_RGB8: img.convert(Image.FORMAT_RGB8)
	_photo = img
	photo_ready.emit(img)

func _process(delta: float) -> void:
	_clock += delta
	if _copy >= 0:
		_frames[_copy].render_target_update_mode = SubViewport.UPDATE_ONCE
		_copy = -1
	if not watching:
		if _pending < 0: set_process(false)
		return
	if _clock < _next: return
	_next = maxf(_next+1.0/RATE,_clock+0.5/RATE)
	var fig: Node3D = game.get("plane_figure") if game != null else null
	if fig == null or not fig.is_inside_tree(): return
	var pose := fig.global_transform
	var p := pose.origin
	var d := eye.distance_to(p)
	if d > FAR or d < 2.0: return
	_span = PlaneFigure.SPAN*pose.basis.get_scale().x
	# A blocked view can never be printed. Age out its slot on schedule
	# without drawing the world or copying a frame into the ring.
	var note := _note(pose,d)
	_notes[_cursor] = note
	if not note.blocked:
		_aim(p,d)
		_source.render_target_update_mode = SubViewport.UPDATE_ONCE
		_copy = _cursor
	_cursor = (_cursor+1)%SLOTS

## The lens at the eye, zoomed so the frame is FILL spans wide at the plane,
## aimed a touch under it so the plane rides high with the land behind (a
## plane below the eye rides low, the land beyond over it). A
## plane up in the sky widens the lens (up to LAND_WIDEN times) until the
## land shows under it. The near plane sits well out, so the grass and
## flowers between the person and the plane don't fill a long lens.
func _aim(p: Vector3, d: float) -> void:
	var aspect := float(SIZE.x)/float(SIZE.y)
	var vfov := rad_to_deg(2.0*atan(_span*FILL*0.5/aspect/d))
	var elev := rad_to_deg(asin(clampf((p.y-eye.y)/d,-1.0,1.0)))
	var high := lerpf(LOW,HIGH,smoothstep(-3.0,4.0,elev))
	# The plane `high` of the way up the frame: its lower edge reaches the land.
	var land := (elev+2.0)/(0.5+high)
	vfov = clampf(maxf(vfov,minf(land,vfov*LAND_WIDEN)),FOV_MIN,FOV_MAX)
	_lens.fov = vfov
	# A long lens makes the grass between the person and a low plane a wall:
	# the lens sees from 60% of the way (but at least 12 m short of the plane).
	var near := clampf(minf(d*0.6,d-12.0),0.3,200.0)
	var frame_h := 2.0*d*tan(deg_to_rad(vfov)*0.5)
	var target := p-Vector3.UP*frame_h*high
	_lens.global_position = eye
	var dir := (target-eye).normalized()
	_lens.look_at(target,Vector3.UP if absf(dir.y) < 0.98 else Vector3.FORWARD)
	# But not past where the frame's lower edge meets the ground: cut there,
	# the lens would look under the land (a dark band along the bottom).
	var field: Object = game.get("field") if game != null else null
	var low := dir.rotated(_lens.global_basis.x.normalized(),-deg_to_rad(vfov)*0.5)
	if field != null and low.y < 0.0:
		for k in range(1,13):
			var t := near*float(k)/12.0
			var q := eye+low*t
			if float(field.height(q.x,q.z)) > q.y:
				near = maxf(0.3,t*0.85-near/12.0)
				break
	_lens.near = near

func _note(pose: Transform3D, d: float) -> Dictionary:
	var p := pose.origin
	var up := pose.basis.y.normalized()
	var dir := (p-eye)/d
	var bank := rad_to_deg(acos(clampf(up.y,-1.0,1.0)))
	var elev := rad_to_deg(asin(clampf(dir.y,-1.0,1.0)))
	var blocked := _blocked(p)
	var score := 0.0
	score += 1.6*clampf(1.0-up.y,0.0,1.0)          # banked to inverted
	score += 0.4*absf(dir.dot(up))                  # the wings seen flat on, not edge-on
	score += 1.0*(1.0-smoothstep(160.0,650.0,d))    # near enough to read
	score -= 1.2*smoothstep(12.0,45.0,elev)         # high up shows only sky
	if blocked: score -= 10.0
	return {"t":_clock,"score":score,"bank":bank,"dist":d,"elev":elev,"blocked":blocked,"plane":p}

## Ground over the line of sight (the field's height, sampled), or a collider
## (rock, ruin) on it.
func _blocked(p: Vector3) -> bool:
	var field: Object = game.get("field") if game != null else null
	if field != null and field.has_method("height"):
		for i in range(1,9):
			var q := eye.lerp(p,float(i)/9.0)
			if float(field.height(q.x,q.z)) > q.y+0.4: return true
	var world := get_viewport().find_world_3d() if is_inside_tree() else null
	if world == null: return false
	var to := p+(eye-p).normalized()*6.0
	var hit := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye+(p-eye).normalized()*1.0,to))
	return not hit.is_empty()
