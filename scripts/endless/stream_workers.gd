extends RefCounted

## Main-thread admission for low-priority builds. Existing jobs drain normally.
## Rotate the first grant so even a single free slot can serve every queue.
enum { LAND, ROCKS, TREES, GRASS }
const ORDER := [GRASS, LAND, TREES, ROCKS]
var grants := [0,0,0,0]
var _wanted := [0,0,0,0]
var _cursor := 0
var _steady := 0
var _busy := 0
var _cores: int
var ceiling: int
var limit: int
var active := 0

func _init(cores := OS.get_processor_count()) -> void:
	_cores = cores
	var configured := int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1))
	var pool := mini(cores,configured) if configured > 0 else cores
	var ratio := float(ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio",0.3))
	# Leave room for independent bakes (wind, water, sites) in the low pool.
	ceiling = maxi(1,mini(cores-2,int(pool*ratio)-1))
	limit = maxi(1,ceiling/2)

func plan(land: Node, rocks: Node, trees: Node, grass: Node) -> void:
	# Snapshot before replanning/reaping. Completions and newly discovered
	# cells can wait one tick for credit. Level-zero terrain never needs it.
	var urgent: int = land._high.size()
	active = land._tasks.size()-urgent + rocks._pending.size() + trees._pending.size()
	# Don't let distant meshes accumulate while uploads are budget-limited.
	var waiting: int = land._pending.size()-land._tasks.size()
	_wanted[LAND] = mini(land._queue.size()-land._queued_near,maxi(0,limit-waiting))
	_wanted[ROCKS] = mini(rocks._queue.size(),rocks.TASKS-rocks._submitted.size()) if rocks.on else 0
	_wanted[TREES] = mini(trees._queue.size(),trees.TASKS-trees._submitted.size()) if trees.enabled else 0
	_wanted[GRASS] = 0
	if grass != null:
		var growing: int = grass._tasks()
		active += growing
		_wanted[GRASS] = grass.worker_demand(growing)
	_distribute(mini(limit,maxi(1,_cores-2-urgent))-active)

func _distribute(free: int) -> void:
	grants.fill(0)
	# Stagger starts so a burst of completions doesn't hit one upload frame.
	for slot in mini(free,3):
		var found := false
		for i in ORDER.size():
			var kind: int = ORDER[_cursor]
			_cursor = (_cursor+1)%ORDER.size()
			if grants[kind] >= _wanted[kind]: continue
			grants[kind] += 1
			found = true
			break
		if not found: break

func observe(tick_ms: float) -> void:
	# Use game CPU time, excluding presentation waits. Leave roughly half
	# a 60 Hz frame for physics, rendering and the rest of the engine.
	_busy = _busy+1 if tick_ms > 8.0 else 0
	if tick_ms > 12.0 or _busy >= 3:
		limit = maxi(1,limit-limit/3-1)
		_busy = 0
		_steady = 0
	elif tick_ms < 6.0:
		_steady += 1
		if _steady >= 12 and _wanted.max() > 0:
			limit = mini(ceiling,limit+1)
			_steady = 0
	else:
		_steady = 0
