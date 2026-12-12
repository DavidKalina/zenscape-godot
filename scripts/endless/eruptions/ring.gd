extends RefCounted
## The ring recipe (scripts/endless/eruptions/recipes.gd has the interface): a
## ring of kit columns 44 to 60 m across carrying lintels on most bays, with
## four wide doors on two through lines: the approach line (-z to +z) and a
## cross line near the x axis. Seeded: diameter and scale, the cross line's
## angle, door widths, which lintels are gone or broken, one or two fallen
## uprights lying outward, and sometimes an inner arc of low stones or a tall
## column set off both lines.
##
## Angles go round from -z (the side nearest the plane): an angle t sits at
## (R sin t, 0, -R cos t), so t = 0 is the near door and PI the far one.
## A lintel spans 18.5 m of column centres at scale 1, so a bay's angle is
## fixed by the scale and the radius; each arc between two doors holds as
## many whole bays as fit and the doors take what is left.

const TempleKit = preload("res://scripts/temple_kit.gd")

## The kit's numbers at scale 1: a column's top (a lintel's seat), half a
## lintel (centre to centre 18.5), and an upright's widest half extent across
## any line (its 5.2 m capital turned 45 degrees).
const COL_TOP := 30.5
const LINTEL_HALF := 9.25
const JAMB := 3.7
## Room kept between a line's flown width and any stone, m, each side.
const MARGIN := 2.0
## Diameter (column centres), m.
const DIAMETER := Vector2(50.0,60.0)
## Flown width of the approach doors and of the cross doors, m.
const NEAR_W := Vector2(16.0,19.0)
const CROSS_W := Vector2(12.0,16.0)
## The cross line's turn off the x axis, rad, either way.
const CROSS_SKEW := 0.3
## The rise wave's orders from the near door round to the far one.
const WAVE := 3.0
## A flown line's lowest point over the base, m.
const FLOOR := 2.0
## Shortest a lintel is squeezed along its length to fit a bay.
const SQUEEZE := 0.85
## Centre to centre of two free uprights (no lintel): FREE_GAP*scale + FREE_PAD, m.
const FREE_GAP := 5.0
const FREE_PAD := 3.0

static func plan(rng: RandomNumberGenerator) -> Dictionary:
	var r := rng.randf_range(DIAMETER.x,DIAMETER.y)*0.5
	var s := clampf(lerpf(0.62,0.8,(r-25.0)/5.0)+rng.randf_range(-0.04,0.04),0.6,0.84)
	var phi := PI*0.5+rng.randf_range(-CROSS_SKEW,CROSS_SKEW)
	var w_near := rng.randf_range(NEAR_W.x,NEAR_W.y)
	var w_cross := rng.randf_range(CROSS_W.x,CROSS_W.y)
	var top := COL_TOP*s
	var e := JAMB*s
	var a_near := asin(clampf((w_near*0.5+MARGIN+e)/r,0.0,1.0))
	var a_cross := asin(clampf((w_cross*0.5+MARGIN+e)/r,0.0,1.0))
	# A bay's angle: a whole lintel, or one squeezed down to SQUEEZE along its length.
	var beta := 2.0*asin(LINTEL_HALF*s/r)
	var beta_min := 2.0*asin(LINTEL_HALF*SQUEEZE*s/r)
	# A free upright's angle from its neighbour (no lintel between).
	var gamma := 2.0*asin((FREE_GAP*s+FREE_PAD)*0.5/r)
	# Doors in angle order: near, cross, far, cross's other end.
	var doors := [[0.0,a_near],[phi,a_cross],[PI,a_near],[phi+PI,a_cross]]
	# The two lines, each {u (unit, the way it is flown), half (flown half width + margin), top}.
	var lines := [
		{"u":Vector3(0.0,0.0,1.0),"half":w_near*0.5+MARGIN,"top":top},
		{"u":Vector3(sin(phi),0.0,-cos(phi)),"half":w_cross*0.5+MARGIN,"top":top},
	]
	# Uprights: {t, bays (indices)}; bays: {a, b (upright indices), state}.
	var ups: Array = []
	var bays: Array = []
	for i in 4:
		var start := float(doors[i][0])+float(doors[i][1])
		var nxt: Array = doors[(i+1)%4]
		var end := float(nxt[0])+(TAU if i == 3 else 0.0)-float(nxt[1])
		var span := end-start
		if span < 0.0: continue
		var n := floori(span/beta_min)
		if n == 0:
			# No bay fits: free uprights spread over the arc.
			var m := floori(span/gamma)+1
			for k in m: ups.append({"t":(start+end)*0.5 if m == 1 else start+span*k/(m-1),"bays":[]})
			continue
		var bay := minf(beta,span/n)
		var free_n := mini(floori((span-n*bay)/gamma),3)
		var lead := rng.randi_range(0,free_n)
		var t := start+(span-n*bay-free_n*gamma)*rng.randf_range(0.3,0.7)
		for k in lead:
			ups.append({"t":t,"bays":[]})
			t += gamma
		for k in n+1:
			ups.append({"t":t+k*bay,"bays":[]})
			if k > 0:
				var a := ups.size()-2
				var b := ups.size()-1
				bays.append({"a":a,"b":b,"state":&"whole"})
				(ups[a].bays as Array).append(bays.size()-1)
				(ups[b].bays as Array).append(bays.size()-1)
		t += n*bay
		for k in free_n-lead:
			t += gamma
			ups.append({"t":t,"bays":[]})
	# Lintels: most whole, some gone, some broken (a stub on one column, the rest on the ground).
	for bay: Dictionary in bays:
		var roll := rng.randf()
		if roll < 0.1: bay.state = &"gone"
		elif roll < 0.22: bay.state = &"broken"
		bay.flip = rng.randf() < 0.5
	# One or two fallen uprights, free ones first (else one touching a single
	# bay, whose lintel goes with it), so most bays keep theirs.
	var fallen := {}
	var can: Array = []
	for most in 2:
		for i in ups.size():
			if (ups[i].bays as Array).size() == most: can.append(i)
		if not can.is_empty(): break
	var falls := 1 if rng.randf() < 0.7 else 2
	for f in falls:
		if can.is_empty(): break
		var i: int = can.pop_at(rng.randi_range(0,can.size()-1))
		fallen[i] = &"lying" if rng.randf() < 0.5 else &"drums"
		for bi: int in ups[i].bays: bays[bi].state = &"gone"
	var pieces: Array = []
	# A broken lintel's ground rubble must stay off the lines; else it is just gone.
	for bay: Dictionary in bays:
		if bay.state != &"broken": continue
		if _blocks(&"lintel_broken",_lintel_xf(ups,bay,r,s),lines): bay.state = &"gone"
	# Which uprights carry a lintel (they share the base so their tops meet it).
	var carries := {}
	for bay: Dictionary in bays:
		match bay.state:
			&"whole":
				carries[bay.a] = true
				carries[bay.b] = true
			&"broken":
				carries[bay.b if bay.flip else bay.a] = true
	for i in ups.size():
		var t := float(ups[i].t)
		var at := Vector3(r*sin(t),0.0,-r*cos(t))
		var o := _order(t)
		ups[i].piece = pieces.size()
		if fallen.has(i):
			pieces.append_array(_fallen(rng,fallen[i],t,r,s,o,lines))
			continue
		var b := Basis(Vector3.UP,-t).scaled(Vector3.ONE*s)
		if carries.has(i):
			pieces.append({"id":&"column","xf":Transform3D(b,at),"order":o})
		else:
			# A free upright stands on its own ground; some are snapped.
			var id := &"column_broken" if rng.randf() < 0.3 else &"column"
			pieces.append({"id":id,"xf":Transform3D(b,at),"order":o,"ground":true})
	for bay: Dictionary in bays:
		if bay.state == &"whole":
			var o := maxf(_order(ups[bay.a].t),_order(ups[bay.b].t))+0.8
			pieces.append({"id":&"lintel","xf":_lintel_xf(ups,bay,r,s),"order":o})
	# A broken lintel's rubble lies inside and outside its bay: only where it
	# meets no other stone than its own two columns.
	for bay: Dictionary in bays:
		if bay.state != &"broken": continue
		var xf := _lintel_xf(ups,bay,r,s)
		if _hits(&"lintel_broken",xf,pieces,[ups[bay.a].piece,ups[bay.b].piece]): continue
		var o := maxf(_order(ups[bay.a].t),_order(ups[bay.b].t))+0.8
		pieces.append({"id":&"lintel_broken","xf":xf,"order":o})
	# Sometimes something inside, off both lines.
	var variant := 0
	var roll := rng.randf()
	if roll < 0.3: variant = 1
	elif roll < 0.55: variant = 2
	var inner: Array = []
	if variant > 0:
		# In one of the two wider quarters between the lines (the cross line's skew makes two wider).
		var q := (0 if phi > PI*0.5 else 1)+2*rng.randi_range(0,1)
		var a0 := float(doors[q][0])
		var a1 := float(doors[(q+1)%4][0])+(TAU if q == 3 else 0.0)
		var mid := (a0+a1)*0.5
		var half_q := (a1-a0)*0.5
		if variant == 1: inner = _inner_arc(rng,mid,r,s,lines,pieces)
		else: inner = _inner_column(rng,mid,half_q,r,s,lines,pieces)
		if inner.is_empty(): variant = 0
	pieces.append_array(inner)
	# The openings: each line's entry and exit door, its flown width measured off the pieces.
	var openings: Array = []
	for li in 2:
		var line: Dictionary = lines[li]
		var w := 2.0*(_clear(pieces,line)-MARGIN)-0.2
		var ends := [[doors[0],doors[2]],[doors[3],doors[1]]][li] as Array
		for k in 2:
			var door: Array = ends[k]
			var t := float(door[0])
			var c := r*cos(float(door[1]))
			openings.append({"at":Vector3(c*sin(t),FLOOR+(top-FLOOR)*0.5,-c*cos(t)),"size":Vector2(w,top-FLOOR),
				"axis":line.u,"line":li,"end":&"entry" if k == 0 else &"exit"})
	return {"pieces":pieces,"openings":openings,"variant":variant,"diameter":r*2.0,"scale":s,"turn":true,"skew":0.0}

## A rise order by angle: 0 at the near door, WAVE at the far one, both sides at once.
static func _order(t: float) -> float:
	return WAVE*absf(wrapf(t,-PI,PI))/PI

static func _lintel_xf(ups: Array, bay: Dictionary, r: float, s: float) -> Transform3D:
	var t0 := float(ups[bay.a].t)
	var t1 := float(ups[bay.b].t)
	var p0 := Vector3(r*sin(t0),0.0,-r*cos(t0))
	var p1 := Vector3(r*sin(t1),0.0,-r*cos(t1))
	var tm := (t0+t1)*0.5
	# A broken lintel's stub is on its local -x end (upright a); flipped, on b.
	var turn := PI if bay.get("flip",false) and bay.state == &"broken" else 0.0
	# Squeezed along its length when the bay is short of a whole lintel.
	var kx := p0.distance_to(p1)/(2.0*LINTEL_HALF*s)
	return Transform3D(Basis(Vector3.UP,-tm+turn)*Basis.from_scale(Vector3(kx*s,s,s)),(p0+p1)*0.5)

## A fallen upright at angle t: lying outward whole, or a snapped stump with its drums strewn outward.
static func _fallen(rng: RandomNumberGenerator, kind: StringName, t: float, r: float, s: float, o: float, lines: Array) -> Array:
	var out_dir := Vector3(sin(t),0.0,-cos(t))
	var tangent := Vector3(cos(t),0.0,sin(t))
	if kind == &"lying":
		for twist: float in [rng.randf_range(-0.25,0.25),0.0]:
			# Shaft (local y) outward, local z up, a little turned.
			var b := Basis(Vector3.UP,twist)*Basis(tangent,out_dir,Vector3.UP)
			var xf := Transform3D(b.scaled(Vector3.ONE*s),out_dir*(r+0.5)+Vector3(0.0,2.5*s,0.0))
			if not _blocks(&"column",xf,lines): return [{"id":&"column","xf":xf,"order":o+0.3,"ground":true}]
		return []
	var stump := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),out_dir*r)
	var drums := Transform3D(Basis(Vector3.UP,PI*0.5-t+rng.randf_range(-0.2,0.2)).scaled(Vector3.ONE*s),out_dir*r)
	var out: Array = [{"id":&"column_broken","xf":stump,"order":o,"ground":true}]
	if not _blocks(&"column_drums",drums,lines): out.append({"id":&"column_drums","xf":drums,"order":o+0.3,"ground":true})
	return out

## A short arc of low stones inside the ring round angle `mid`, kept off the lines and the uprights.
static func _inner_arc(rng: RandomNumberGenerator, mid: float, r: float, s: float, lines: Array, placed: Array) -> Array:
	var ss := s*rng.randf_range(0.75,0.9)
	var ri := r-rng.randf_range(4.5,6.5)*s
	var id := &"street_stump" if rng.randf() < 0.6 else &"column_broken"
	var n := rng.randi_range(3,5)
	var step := (5.0*ss+2.0)/ri
	var out: Array = []
	for k in n:
		var t := mid+(k-(n-1)*0.5)*step
		var at := Vector3(ri*sin(t),0.0,-ri*cos(t))
		var xf := Transform3D(Basis(Vector3.UP,-t+rng.randf_range(-0.3,0.3)).scaled(Vector3.ONE*ss),at)
		if _blocks(id,xf,lines) or _hits(id,xf,placed+out): continue
		out.append({"id":id,"xf":xf,"order":_order(t)+0.5+out.size()*0.2,"ground":true})
	return out if out.size() >= 2 else []

## One tall column inside the ring near the bisector `mid` of two lines `half_q` apart, just off both and the ring.
static func _inner_column(rng: RandomNumberGenerator, mid: float, half_q: float, r: float, s: float, lines: Array, placed: Array) -> Array:
	var cs := s*rng.randf_range(1.05,1.2)
	for tries in 6:
		var t := mid+rng.randf_range(-0.3,0.3)*half_q
		var rho := rng.randf_range(r*0.45,r-3.0*s)
		var at := Vector3(rho*sin(t),0.0,-rho*cos(t))
		var xf := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*cs),at)
		if _blocks(&"column",xf,lines) or _hits(&"column",xf,placed): continue
		return [{"id":&"column","xf":xf,"order":_order(t)+0.5,"ground":true}]
	return []

## Whether a piece's boxes (as boxes in the ruin's frame, 1 m apart allowed
## to touch) meet any of `placed` other than those at the indices in `skip`.
static func _hits(id: StringName, xf: Transform3D, placed: Array, skip: Array = []) -> bool:
	for b: AABB in TempleKit.boxes(id):
		var w: AABB = xf*b
		for i in placed.size():
			if i in skip: continue
			var p: Dictionary = placed[i]
			for b2: AABB in TempleKit.boxes(p.id):
				var o: AABB = (p.xf as Transform3D)*b2
				var lo := Vector3(maxf(w.position.x,o.position.x),maxf(w.position.y,o.position.y),maxf(w.position.z,o.position.z))
				var hi := Vector3(minf(w.end.x,o.end.x),minf(w.end.y,o.end.y),minf(w.end.z,o.end.z))
				if hi.x-lo.x > 0.5 and hi.y-lo.y > 0.0 and hi.z-lo.z > 0.5: return true
	return false

## Whether a piece's boxes reach into any line's flown slab (half wide, ground to top).
static func _blocks(id: StringName, xf: Transform3D, lines: Array) -> bool:
	for line: Dictionary in lines:
		var n := Vector3(line.u.z,0.0,-line.u.x)
		for b: AABB in TempleKit.boxes(id):
			var lat := Vector2(INF,-INF)
			var y := Vector2(INF,-INF)
			for k in 8:
				var p: Vector3 = xf*b.get_endpoint(k)
				var l := p.dot(n)
				lat = Vector2(minf(lat.x,l),maxf(lat.y,l))
				y = Vector2(minf(y.x,p.y),maxf(y.y,p.y))
			if y.y > 0.0 and y.x < float(line.top) and lat.x < float(line.half) and lat.y > -float(line.half): return true
	return false

## The nearest any piece comes to a line's middle, across it (m), among boxes below its top.
static func _clear(pieces: Array, line: Dictionary) -> float:
	var n := Vector3(line.u.z,0.0,-line.u.x)
	var out := INF
	for p: Dictionary in pieces:
		var xf: Transform3D = p.xf
		for b: AABB in TempleKit.boxes(p.id):
			var lat := Vector2(INF,-INF)
			var y := Vector2(INF,-INF)
			for k in 8:
				var q: Vector3 = xf*b.get_endpoint(k)
				var l := q.dot(n)
				lat = Vector2(minf(lat.x,l),maxf(lat.y,l))
				y = Vector2(minf(y.x,q.y),maxf(y.y,q.y))
			if y.y <= 0.0 or y.x >= float(line.top): continue
			if lat.x > 0.0: out = minf(out,lat.x)
			elif lat.y < 0.0: out = minf(out,-lat.y)
			else: out = 0.0
	return out
