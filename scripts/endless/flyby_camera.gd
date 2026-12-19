extends Node
## A delayed spectator camera. Each slot copies just the small view on the GPU,
## so the replay includes the actual plane, people and water at the same instant.
const SIZE := Vector2i(512,256)
const RATE := 30
const DELAY := 0.86
const SLOTS := 30
var enabled := true
var camera := Camera3D.new()
var source := SubViewport.new()
var frames: Array[SubViewport] = []
var stamps := PackedFloat64Array()
var clock := 0.0
var next := 0.0
var cursor := 0
var event := -10.0
var _requested_frame := -1

func _ready() -> void:
	stamps.resize(SLOTS)
	# Only the source has a 3D camera. The other targets are frozen between writes.
	for i in SLOTS:
		var slot := SubViewport.new()
		slot.disable_3d = true
		slot.size = SIZE
		slot.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(slot)
		frames.append(slot)
	source.size = SIZE
	source.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(source)
	source.add_child(camera)
	camera.far = 450.0
	camera.current = true
	for slot in frames:
		var copy := TextureRect.new()
		copy.size = SIZE
		copy.texture = source.get_texture()
		slot.add_child(copy)
	clear()

func clear() -> void:
	event = -10.0
	stamps.fill(-10.0)
	next = clock

func request_source() -> void:
	_requested_frame = Engine.get_process_frames()
	source.render_target_update_mode = SubViewport.UPDATE_ONCE

func requested_this_frame() -> bool:
	# The viewport property can still read UPDATE_ONCE after the draw.
	return _requested_frame == Engine.get_process_frames()

func record() -> void:
	request_source()
	frames[cursor].render_target_update_mode = SubViewport.UPDATE_ONCE
	stamps[cursor] = clock
	cursor = (cursor+1)%SLOTS
	next = maxf(next+1.0/RATE,clock+0.5/RATE)

func delayed(delay: float) -> Texture2D:
	# Select by time, including when a slow frame skips a sample.
	var target := clock-delay
	var best := -1
	for i in SLOTS:
		if stamps[i]<=target and stamps[i]>target-0.20 and (best<0 or stamps[i]>stamps[best]):
			best = i
	return frames[best].get_texture() if best>=0 else null
