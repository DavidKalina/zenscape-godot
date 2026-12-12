extends RefCounted
## The court (isle kit): a ruined cloister court with one corner still
## standing. An open court some 55 to 70 m across (wall line to wall line),
## entered from the near side, left by the far side, a tower standing tall at
## one corner with its walls meeting it at a right angle (two tiers by the
## tower, lower further off), the sides across from it low, broken or gone, a
## cloister arcade bay set in the court on the low side, fallen piers and
## columns lying on its floor.
##
## Varied in shape: the tower on either side, at the near or the far corner;
## the near side a great gothic arch, or a breach with a rose gable standing
## beside it; the far side a gothic arch, a round arcade arch or a breach; the
## arcade bay on the near side, across the middle or on the far side, one tier
## or two; the court square or long; the low side's outer wall broken or gone.
##
## Lines through it (the plane comes from -z):
## - wide: down x 0 from the near gate across the court and out the far one,
##   about 18.9 m clear between stone and 3 to 17 m up (the arch's springing
##   above, the fallen stone below);
## - tight: on the low side at x = -tower side * TIGHT_X, through the arcade
##   bay's arch (some 12 m wide, 2.5 to 9 m up), the near and far sides open
##   there; parallel to the wide line, lower and narrower.
## Both run along z, so turn true and skew 0 land the wide one on the heading.

## Nahanni's grow for the walls and the tower; the low walls' (0.825 of it).
const G := 1.6
const WG := G*0.825
## The great gothic arch's grow: 18.9 m clear from 3 to 17 m up.
const SA := 2.7
## Where its opening's middle sits from its origin (kit units at kit y 1..6.3).
const ARCH_MID := 0.16
## The round arch (arcade_low_a) at the far side: 18.5 m clear to 22 m up.
const SF := 1.95
## The arcade bay's grow: its arch 12.3 m wide, 0.7 to 9 m up.
const SC := 1.3
## Half widths across x of the gates (m): arches, the round arch, the breach.
const ARCH_HALF := 7.34*SA+0.45
const ROUND_HALF := 6.76*SF
const BREACH := 10.3
## The rose gable's grow, its half width.
const SG := 1.15
const GABLE_HALF := 8.56*SG
## The arcade bay's half width (its piers' outsides).
const BAY_HALF := 6.73*SC
## A tower piece's half width at G (the base 4.4 kit units); its stack.
const TOWER_HALF := 4.4*G
const STAGE := 7.5*G
const BELFRY := 8.75*G
## A wall piece's length at G (12.6 kit units), its half thickness; a low
## edge piece's length at WG (10.7), its half thickness.
const WALL_LEN := 12.6*G
const WALL_HALF := 2.3*G
const EDGE_LEN := 10.7*WG
const EDGE_HALF := 2.3*WG
## The lines: wide (half width, floor, ceiling) and tight (half width, floor,
## ceiling), m over the base.
const WIDE_HALF := 9.0
const WIDE := Vector2(3.0,17.0)
const TIGHT_HALF := 5.5
const TIGHT := Vector2(2.5,9.0)
## The rise: the wave's length in order steps, near to far.
const WAVE := 3.0

static func plan(rng: RandomNumberGenerator) -> Dictionary:
	var pieces: Array = []
	var openings: Array = []
	var st := -1.0 if rng.randf() < 0.5 else 1.0 # the tower's side (x)
	var lo := -st # the low side, the tight line's
	var near_mode: String = ["arch","arch","gable"][rng.randi_range(0,2)]
	var far_mode: String = ["arch","round","breach","breach"][rng.randi_range(0,3)]
	var cz := -1.0 if rng.randf() < 0.5 else 1.0 # the tower's corner: near or far
	var arc_mode: String = ["near","mid","mid","far"][rng.randi_range(0,3)]
	var arc_two := rng.randf() < 0.4
	var long := rng.randf() < 0.45
	var lo_wall := rng.randf() < 0.6 # the low side's outer wall broken (else gone)
	var stages := rng.randi_range(1,2)
	var crown := stages == 2 and rng.randf() < 0.5

	# Each gate's half width on each side.
	var near_half := {st: ARCH_HALF if near_mode == "arch" else BREACH+GABLE_HALF*2.0+0.3, lo: ARCH_HALF if near_mode == "arch" else BREACH}
	var fh: float = {"arch":ARCH_HALF,"round":ROUND_HALF,"breach":BREACH}[far_mode]
	var far_half := {st: fh, lo: fh}
	# The flank wall by the tower when its gate is a breach.
	var t_gate_half: float = (near_half if cz < 0.0 else far_half)[st]
	var t_gate_mode: String = near_mode if cz < 0.0 else far_mode
	var flank := t_gate_mode == "breach"
	if flank: t_gate_half = BREACH+EDGE_LEN
	var o_gate_half: float = (far_half if cz < 0.0 else near_half)[st]
	# The tower side's wall line: the tower clear of its gate, the wall clear of the other.
	var xs := maxf(t_gate_half+0.3+TOWER_HALF,o_gate_half+0.3+WALL_HALF)
	xs = maxf(xs,BREACH+WALL_HALF+4.0)
	# The tight line's x on the low side: clear of both gates, the bay clear of its own.
	var arc_gate_half: float = {"near":near_half[lo],"far":far_half[lo],"mid":BREACH}[arc_mode]
	var xt := maxf(maxf(BREACH+BAY_HALF,maxf(near_half[lo],far_half[lo])+TIGHT_HALF+0.6),arc_gate_half+0.3+BAY_HALF)
	var xo := xt+BAY_HALF+EDGE_HALF+0.4 # the low side's outer wall line
	var d := (xs+xo)*0.5
	if long: d *= rng.randf_range(1.3,1.45)
	d = clampf(d,26.0,44.0)
	var span := 2.0*d
	var order := func(z: float) -> float: return clampf((z+d)/span,0.0,1.0)*WAVE

	# The near gate.
	if near_mode == "arch":
		_arch(rng,pieces,-d,order.call(-d))
	else:
		# The rose gable beside the breach on the tower side, its foot on the near wall line.
		var gx := st*(BREACH+0.3+GABLE_HALF)
		pieces.append(_p(&"gothic_rose_gable_a",Basis.from_scale(Vector3.ONE*SG),Vector3(gx,0.0,-d),order.call(-d)+0.2))
	openings.append({"at":Vector3(0.0,(WIDE.x+WIDE.y)*0.5,-d),"size":Vector2(2.0*WIDE_HALF,WIDE.y-WIDE.x)})
	# The far gate.
	match far_mode:
		"arch": _arch(rng,pieces,d,order.call(d))
		"round": pieces.append(_p(&"arcade_low_a",Basis(Vector3.UP,PI).scaled(Vector3.ONE*SF),Vector3(0.0,0.0,d),order.call(d)))

	# The tower at its corner, its stages and belfry.
	var tx := st*xs
	var tz := cz*d
	var to: float = order.call(tz)
	var base := Basis.from_scale(Vector3.ONE*G)
	pieces.append(_p(&"cath_tower_base_a",base,Vector3(tx,0.0,tz),to,false,&"tower"))
	var y := STAGE
	for s in stages:
		pieces.append(_p(&"cath_tower_stage_a",base,Vector3(tx,y,tz),to+0.3*(s+1),false,&"tower"))
		y += STAGE
	pieces.append(_p(&"cath_tower_belfry_a",base,Vector3(tx,y,tz),to+0.3*(stages+1),false,&"tower"))
	if crown: pieces.append(_p(&"cath_tower_crown_a",base,Vector3(tx,y+BELFRY,tz),to+0.3*(stages+2),false,&"tower"))

	# The tower side's wall along z from the tower toward the other end: two
	# tiers by the tower, then full, then low, stepping down; it stops short.
	var z0 := tz-cz*(TOWER_HALF+0.2)
	var room := span-TOWER_HALF-4.0
	var k := 0
	var run := 0.0
	while run+WALL_LEN*0.6 < room and k < 3:
		var len := WALL_LEN if k < 2 else EDGE_LEN
		var zs := z0-cz*run-(len if cz > 0.0 else 0.0) # the piece's -z end
		var oz: float = order.call(zs+len*0.5)
		if k == 0:
			_along(pieces,[&"gwall_plain_a",&"gwall_plain_b",&"gwall_plain_c"][rng.randi_range(0,2)],tx,zs,G,oz,0.0,&"wall_t")
			_along(pieces,[&"gwall_plain_t_a",&"gwall_window_t_a"][rng.randi_range(0,1)],tx,zs,G,oz+0.4,11.25*G,&"wall_t")
		elif k == 1:
			if rng.randf() < 0.8: _along(pieces,[&"gwall_window_a",&"gwall_plain_b",&"gwall_plain_c"][rng.randi_range(0,2)],tx,zs,G,oz)
		else:
			if rng.randf() < 0.6: _along(pieces,&"gwall_edge_t_a",tx,zs,WG,oz)
		run += len
		k += 1
	# The tower's other wall, along its gate's side: the flank by a breach.
	if flank:
		_across(pieces,&"gwall_edge_a",st,xs-TOWER_HALF-0.3-EDGE_LEN,tz,WG,to+0.2)
	# A low stub by the other gate on the tower side, when it is a breach with room.
	var oz2 := -tz
	var o_mode: String = far_mode if cz < 0.0 else near_mode
	if o_mode == "breach" and xs-WALL_HALF-0.3 > BREACH+EDGE_LEN*0.9 and rng.randf() < 0.6:
		var len2 := minf(EDGE_LEN,xs-WALL_HALF-0.3-BREACH)
		_across(pieces,&"gwall_edge_t_a",st,BREACH,oz2,len2/10.5,order.call(oz2))

	# The arcade bay on the low side, its arch on the tight line.
	var za: float = {"near":-d,"far":d,"mid":rng.randf_range(-0.2,0.2)*d}[arc_mode]
	var ax := lo*xt
	pieces.append(_p(&"arcade_mid_a",Basis.from_scale(Vector3.ONE*SC),Vector3(ax,0.0,za),order.call(za),false,&"arcade"))
	if arc_two:
		pieces.append(_p([&"arcade_top_a",&"arcade_top_broken_a",&"arcade_top_r_a"][rng.randi_range(0,2)],Basis.from_scale(Vector3.ONE*SC),Vector3(ax,13.95*SC,za),order.call(za)+0.4,false,&"arcade"))
	openings.append({"at":Vector3(ax,(TIGHT.x+TIGHT.y)*0.5,za),"size":Vector2(2.0*TIGHT_HALF,TIGHT.y-TIGHT.x)})

	# The low side's outer wall: a broken run of low pieces, or gone.
	if lo_wall:
		var zb := -d+rng.randf_range(0.0,6.0)
		while zb < d-EDGE_LEN:
			# The ragged piece reaches back 3.8 kit units past its origin.
			var rag := rng.randf() < 0.5
			var id: StringName = &"gwall_edge_rt_a" if rag else &"gwall_edge_t_a"
			var len := (14.3 if rag else 10.5)*WG
			if rng.randf() < 0.6:
				_along(pieces,id,lo*xo,zb+(3.8*WG if rag else 0.0),WG,order.call(zb+len*0.5))
			zb += len+rng.randf_range(2.0,8.0)

	# Fallen stone on the court's floor, kept out of the tight line; low enough
	# (under the wide line's floor) to lie across the wide one.
	var n_fall := rng.randi_range(3,5)
	var placed: Array = []
	var tries := 0
	while placed.size() < n_fall and tries < 60:
		tries += 1
		var kind := rng.randi_range(0,2)
		var id: StringName
		var sc := G
		var r := 0.0
		var yoff := 0.0
		match kind:
			0:
				id = &"gothic_fallen_pier_a"
				r = 3.8*G
			1:
				id = [&"span_col25_a",&"span_col25_snap_a"][rng.randi_range(0,1)]
				sc = 0.5
				r = 8.0*sc
				yoff = 2.4*sc
			_:
				id = &"gothic_floor_a"
				r = 2.2*G*1.42
		var px := lerpf(lo*(xo-EDGE_HALF-1.0),st*(xs-WALL_HALF-1.0),rng.randf())
		# Clear of the gates' piers and the near and far walls.
		var pz := rng.randf_range(-d+7.0+r,d-7.0-r)
		var ok := true
		# Clear of the tight line and the arcade bay, the tower and the walls.
		if absf(px-ax) < TIGHT_HALF+r+0.8: ok = false
		if absf(pz-za) < 3.0+r and absf(px-ax) < BAY_HALF+r: ok = false
		if absf(px-tx) < TOWER_HALF+r+0.5 and absf(pz-tz) < TOWER_HALF+r+0.5: ok = false
		if lo*px > xo-EDGE_HALF-r-0.5 or st*px > xs-WALL_HALF-r-0.5: ok = false
		for q: Vector3 in placed:
			if Vector2(q.x-px,q.y-pz).length() < q.z+r+1.0: ok = false
		if not ok: continue
		placed.append(Vector3(px,pz,r))
		var yaw := rng.randf_range(-PI,PI)
		var lean := Basis(Vector3.UP,yaw)
		if kind == 2: lean = lean*Basis(Vector3.RIGHT,rng.randf_range(-0.12,0.12))
		# Its middle on the spot (a column's length runs along its x from 0).
		var at := Vector3(px,yoff,pz)
		if kind == 1: at -= lean*Vector3(7.85*sc,0.0,0.0)
		pieces.append(_p(id,lean.scaled(Vector3.ONE*sc),at,order.call(pz)+0.6,true))

	var variant: int = ["arch","gable"].find(near_mode)*100000+["arch","round","breach"].find(far_mode)*10000+(1 if cz > 0.0 else 0)*1000+["near","mid","far"].find(arc_mode)*100+(10 if long else 0)+(1 if lo_wall else 0)
	return {"pieces":pieces,"openings":openings,"variant":variant,"turn":true,"skew":0.0,
		"tower":{"side":st,"corner":cz,"stages":stages,"crown":crown},"near":near_mode,"far":far_mode,
		"arcade":{"at":arc_mode,"x":ax,"z":za,"two":arc_two},"long":long,"lo_wall":lo_wall,"size":Vector2(xs+xo,2.0*d),
		"tight_x":ax,"wide":WIDE,"tight":TIGHT}

static func _p(id: StringName, b: Basis, at: Vector3, order: float, ground := false, group: Variant = null) -> Dictionary:
	var p := {"id":id,"kit":&"isle","xf":Transform3D(b,at),"order":order}
	if ground: p.ground = true
	if group != null: p.group = group
	return p

## A great gothic arch across the wide line at z, its opening's middle on x 0.
static func _arch(rng: RandomNumberGenerator, pieces: Array, z: float, order: float) -> void:
	var id: StringName = [&"gothic_arch_a",&"gothic_arch_b"][rng.randi_range(0,1)]
	pieces.append(_p(id,Basis.from_scale(Vector3.ONE*SA),Vector3(-ARCH_MID*SA,0.0,z),order))

## A wall piece running along +z from z, its middle at x, y up.
static func _along(pieces: Array, id: StringName, x: float, z: float, g: float, order: float, y := 0.0, group: Variant = null) -> void:
	pieces.append(_p(id,Basis(Vector3.UP,-PI*0.5).scaled(Vector3.ONE*g),Vector3(x,y,z),order,false,group))

## A wall piece running out across x on `side` from x_in, at z.
static func _across(pieces: Array, id: StringName, side: float, x_in: float, z: float, g: float, order: float) -> void:
	var yaw := 0.0 if side > 0.0 else PI
	pieces.append(_p(id,Basis(Vector3.UP,yaw).scaled(Vector3.ONE*g),Vector3(side*x_in,0.0,z),order))
