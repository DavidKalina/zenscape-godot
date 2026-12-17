extends RefCounted
## Give two XZ points on the tops, facing one another across the gap.
## The only terrain dependency is height(x, z) in world metres. An empty
## result means this line has no safe crossing. No scene nodes are built.

const MIN_SPAN := 24.0
const MAX_RAMP_GRADE := 0.4
const MAX_DECK_GRADE := 0.6
const MAX_LIFT := 4.0
const ANCHOR_OUTSET := 0.68

static func fit(height: Callable, start: Vector2, end: Vector2, half_width: float,
		sag: float, sea := -INF) -> Dictionary:
	var length := start.distance_to(end)
	if not is_finite(length) or length < MIN_SPAN or half_width <= 0.0 or sag < 0.0: return {}
	var along := start.direction_to(end)
	var across := Vector2(-along.y,along.x)*half_width
	var da := _rim(height,start,along,across,length-MIN_SPAN)
	var db := _rim(height,end,-along,across,length-MIN_SPAN)
	if da < 0.0 or db < 0.0 or length-da-db < MIN_SPAN: return {}
	var a := start+along*da
	var b := end-along*db
	var ya := _highest(height,a,across)
	var yb := _highest(height,b,across)
	if not is_finite(ya) or not is_finite(yb) or minf(ya,yb) <= sea: return {}
	ya += 1.35
	yb += 1.35

	# A sloping span can catch a second outcrop just beyond the rim.
	# Raising the nearer end by h moves the deck by h times its weight
	# in the interpolation. Keep the sag and the opposite landing intact.
	var lift_a := 0.0
	var lift_b := 0.0
	var run := a.distance_to(b)
	var steps := ceili(run/1.5)
	for i in range(1,steps):
		var t := float(i)/steps
		var ground := _highest(height,a.lerp(b,t),across)
		var need := maxf(ground,sea)+1.0-(lerpf(ya,yb,t)-dip(sag,t))
		if not is_finite(need): return {}
		if t < 0.5: lift_a = maxf(lift_a,need/(1.0-t))
		else: lift_b = maxf(lift_b,need/t)
	if maxf(lift_a,lift_b) > MAX_LIFT: return {}
	var left := _approach(height,a,ya+lift_a,-along,across,sea)
	var right := _approach(height,b,yb+lift_b,along,across,sea)
	if left.is_empty() or right.is_empty(): return {}
	# The parabola is steepest at the higher gate.
	if absf(left.gate.y-right.gate.y)+4.0*sag > run*MAX_DECK_GRADE: return {}
	return {"a":left.gate, "b":right.gate, "shore_a":left.shore, "shore_b":right.shore, "sag":sag}

static func dip(sag: float, t: float) -> float:
	return sag*4.0*t*(1.0-t)

static func _highest(height: Callable, at: Vector2, across: Vector2) -> float:
	var high := -INF
	for i in range(-2,3):
		var p := at+across*(0.5*i)
		high = maxf(high,height.call(p.x,p.y))
	return high

# Follow the top to its first sustained break in slope. Find it under
# both posts as well as the walkway. On an oblique edge the stonework
# can follow the face a little way down on the more exposed side.
static func _rim(height: Callable, start: Vector2, out: Vector2, across: Vector2, limit: float) -> float:
	var breaks: Array[float] = []
	for side: float in [-1.0,0.0,1.0]:
		var p := start+across*side
		var y: float = height.call(p.x,p.y)
		for i in range(ceili(limit)):
			# Reconstruct from the origin just as fit() will. Accumulated
			# error along a diagonal can put a sample across a sheer edge.
			var q := start+out*(i+1)+across*side
			var h: float = height.call(q.x,q.y)
			if not is_finite(h) or not is_finite(y): return -1.0
			if y-h > 0.48:
				var front := p+out*16.0
				var far := p+out*22.0
				if y-float(height.call(front.x,front.y)) >= 7.0 and (
						y-h > 1.0 or y-float(height.call(far.x,far.y)) >= 11.0):
					breaks.append(float(i))
					break
			p = q
			y = h
	if breaks.size() != 3: return -1.0
	breaks.sort()
	if breaks[2]-breaks[0] > 12.0: return -1.0
	return minf(breaks[1],breaks[0]+2.0)

# Find a short ramp with a continuous walking strip behind it. Sink the
# last board just into the low side so its outer corners touch the bank.
static func _approach(height: Callable, lip: Vector2, top: float, inland: Vector2,
		across: Vector2, sea: float) -> Dictionary:
	var anchor := across+across.normalized()*ANCHOR_OUTSET
	for run in range(8,21,2):
		var shore := lip+inland*run
		var low := INF
		var high := -INF
		for i in range(-10,11):
			var p := shore+across*(i*0.1)
			var y: float = height.call(p.x,p.y)
			if not is_finite(y): return {}
			low = minf(low,y)
			high = maxf(high,y)
		if low <= sea or high-low > 3.5: continue
		# The cable pins sit just outside the last plank. A narrow spur
		# may carry the whole board and still leave one pin over air.
		var walkable := true
		for side: float in [-1.0,1.0]:
			var pin := shore+anchor*side
			var y: float = height.call(pin.x,pin.y)
			if not is_finite(y) or y <= sea or y < low-1.0: walkable = false
		if not walkable: continue
		var base := low-0.16
		var seat := maxf(top,base+1.0)
		for side: float in [-0.32,0.0,0.32]:
			var p := shore+across*side
			var y: float = height.call(p.x,p.y)
			for j in range(1,9):
				var q := p+inland*j
				var h: float = height.call(q.x,q.y)
				if not is_finite(h) or h <= sea or absf(h-y) > 0.65: walkable = false
				y = h
			# Let the timber emerge through the turf on the inland half.
			# Past that, the walking surface should be clear of the bank.
			for j in range(run/2,run):
				var q := p-inland*j
				seat = maxf(seat,base+(float(height.call(q.x,q.y))+0.15-base)*run/j)
		if walkable and seat-base <= run*MAX_RAMP_GRADE and seat-top <= MAX_LIFT:
			return {"gate":Vector3(lip.x,seat,lip.y), "shore":Vector3(shore.x,base,shore.y)}
	return {}
