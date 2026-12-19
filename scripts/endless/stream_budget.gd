class_name StreamBudget
extends RefCounted

## One wall-clock deadline for in-flight scene work. Planning, collision,
## and other simulation work between uploads consume the same headroom.
const STREAM_USEC := 3000
const TICK_USEC := 5500
const TURN_USEC := 350
enum { LAND, ROCKS, TREES, ARCHES, HALLS, SITES, COUNT }
var _turn := 0
var _end := 0
var _reserved := 0
var started := 0

func begin(tick_start: int, grass_waiting: int) -> void:
	started = Time.get_ticks_usec()
	_end = mini(started+STREAM_USEC,tick_start+TICK_USEC)
	_turn = (_turn+1)%COUNT
	# Grass goes last. Reserve part of the window for unfinished batches.
	_reserved = mini(grass_waiting*350,1000)

## Use spare time to clear a backlog. Keep the old minimum on slow frames.
func grass_deadline(began: int, oldest_usec: int) -> int:
	# A fresh burst can span several frames. Give older batches spare time
	# once they have waited 100 ms, up to 2 ms per frame at 300 ms.
	var cap := 1000+clampi((oldest_usec-100000)/200,0,1000)
	return clampi(_end,began+TURN_USEC,began+cap)

## Preserve each local cap. On persistently busy frames rotate a short
## guaranteed slice so even the last queue in the tick can drain.
static func deadline(shared: StreamBudget, began: int, local_ms: float, lane := -1) -> int:
	var local := began+int(local_ms*1000.0)
	if shared == null: return local
	var stop := shared._end-shared._reserved
	if shared._turn == lane: stop = maxi(stop,began+TURN_USEC)
	return mini(stop,local)
