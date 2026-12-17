extends RefCounted
## The two hillside flyers. Local X runs from the low pier to the wall.
const Kit = preload("res://scripts/ruin_kit.gd")
const Gothic = preload("res://scripts/ruin_kit_gothic.gd")
const Growth = preload("res://scripts/ruin_growth.gd")
const Build = Kit.Build
const PIECES := ["flyer_pair","flyer_single"]
const FOOT := -3.5

static func build(piece: String, seed_value: int, weathered: float) -> Node3D:
	var b := Build.new(seed_value,weathered,piece)
	b.course = 1.65
	b.settle = 0.33
	b.ivy_gain = 2.2
	b.ivy_cap = 40
	b.drop_floating = true
	var pair := piece == "flyer_pair"
	var half := 17.0 if pair else 11.0
	var coping := []
	_foot(b,-half,pair)
	_rib(b,coping,half,3.2,8.3 if pair else 7.8)
	if pair: _rib(b,coping,half,9.5,12.5)
	_wall(b,half,pair)
	# A separate seed leaves the masonry and hanging ivy unchanged.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	b.growth_tint = func(f: Growth.Faces) -> void:
		for edge in coping: _turf(f,rng,edge[0],edge[1])
	return b.finish()

static func _block(b: Build, x: float, y: float, w: float, h: float, d: float) -> void:
	b.solid(Kit._box(b,Vector3(w,h,d)*0.5),Transform3D(Basis.IDENTITY,Vector3(x,y,0)),Kit._stone(b,1.0))

static func _foot(b: Build, x: float, pair: bool) -> void:
	var y := FOOT
	for step in range(4 if pair else 3):
		var w := 6.2-0.92*step
		var top: float = [1.1,2.85,4.6,10.1][step]
		var cap := func(_x: float) -> float: return top
		Gothic._wall(b,Transform3D.IDENTITY,x-w/2,x+w/2,cap,w*0.45,Callable(),0.85,y)
		_block(b,x,top,w+0.19,0.32,w*0.9+0.19)
		y = top
	for i in 9:
		b.hang(Vector3(x+b.rng.randf_range(-1.45,1.45),0,1.98 if i%2 else -1.98),b.rng.randf_range(1.0,3.5),true,4.65)

# Three concentric bands on the same quarter ellipse. Widen the coping and
# the lower moulding so the soffit has a readable shadow from down the hill.
static func _rib(b: Build, coping: Array, half: float, spring: float, rise: float) -> void:
	var span := 2.0*half-1.0
	var steps := int(span*0.85)
	var centre := Vector2(half,spring)
	for i in steps:
		var t0 := 0.5*PI*i/steps
		var t1 := 0.5*PI*(i+1)/steps
		var a := Vector2(-cos(t0),sin(t0))
		var c := Vector2(-cos(t1),sin(t1))
		var p := centre+a*Vector2(span,rise)
		var q := centre+c*Vector2(span,rise)
		var n := (a*Vector2(rise,span)).normalized()
		var m := (c*Vector2(rise,span)).normalized()
		if q.x < half-1.0: coping.append([p+n*1.64,q+m*1.64])
		for band: Vector3 in [Vector3(0,0.35,1.04),Vector3(0.34,1.38,0.88),Vector3(1.36,1.64,1.12)]:
			var pts := PackedVector3Array()
			for z: float in [-band.z,band.z]:
				for v: Vector2 in [p+n*band.x,q+m*band.x,p+n*band.y,q+m*band.y]:
					pts.append(Vector3(v.x,v.y,z))
			b.solid(Kit._planes_round(pts),Transform3D.IDENTITY,Kit._stone(b,1.03))
		if i%4 == 1 or i%7 == 0:
			for j in 6:
				var root := p.lerp(q,b.rng.randf())
				var side := 1.0 if j%3 else -1.0
				b.hang(Vector3(root.x,0,side*1.07),b.rng.randf_range(1.7,4.3)*(0.8+0.23*sin(i*4.8)),true,root.y+1.42)
		if i%3 == 1:
			b.hang(Vector3(p.x,0,0),b.rng.randf_range(0.6,1.8),true,p.y+0.03)

static func _wall(b: Build, x: float, pair: bool) -> void:
	var pose := Transform3D(Basis(Vector3.UP,PI/2),Vector3(x,0,0))
	for tier in range(2 if pair else 1):
		var sill := FOOT if tier == 0 else 13.1
		var spring := 5.0 if tier == 0 else 18.0
		var last := not pair or tier == 1
		for side: float in [-1.0,1.0]:
			var at := side*5.5
			var top := func(u: float) -> float:
				if not last: return 13.1
				return spring+10.3-0.26*absf(u)+sin(1.48*u)*0.64-1.3*smoothstep(7,11,u)
			var hole := Gothic._lancet_hole(at,6.5,-INF,spring,1.05)
			Gothic._wall(b,pose,at-5.5,at+5.5,top,1.28,hole,1.1,sill)
			Gothic._jambs(b,pose,at,6.5,sill,spring,1.48,1.05)
			Gothic._head(b,pose,at,6.5,spring,1.05,1.65,10)
		# The string course separates tiers. Leave the exposed crown broken.
		if not last: _block(b,x,spring+7.96,3.1,0.35,21.9)
	Gothic._buttress(b,pose,[[4.7,2.1],[10.4,1.5],[23.0 if pair else 12.4,0.95]],3.3,false,false)
	for side: float in [-1.0,1.0]:
		for i in 12:
			var z := side*b.rng.randf_range(8.6,10.7)
			b.hang(Vector3(x-1.43,0,z),b.rng.randf_range(2.5,6.0),true,23.0 if pair else 10.0)

# Follow each coping facet exactly, keeping the turf out of the stone bake.
static func _turf(f: Growth.Faces, rng: RandomNumberGenerator, p: Vector2, q: Vector2) -> void:
	var run := q-p
	var up := Vector3(-run.y,run.x,0).normalized()
	if up.y < 0.57: return
	var count := ceili(run.length()*4.5)
	for i in count:
		var xy := p.lerp(q,(i+0.5)/count)
		var lush := 0.6+0.25*sin(xy.x*1.34)+0.15*sin(xy.x*3.2)
		for j in 9:
			if rng.randf() > lush+0.17: continue
			var root := Vector3(xy.x,xy.y,(j-4)*0.24)+Vector3.BACK*rng.randf_range(-0.1,0.1)-up*0.045
			var moss := Color("354b23").lerp(Color("838637"),rng.randf()*0.68).srgb_to_linear()
			var tip := root+up*rng.randf_range(0.10,0.20)
			var across := Vector3(up.y,-up.x,0)*rng.randf_range(0.17,0.32)
			var edge := [root+across,root+Vector3.BACK*0.25,root-across,root-Vector3.BACK*0.25]
			for k in 4:
				var a: Vector3 = edge[k]
				var b: Vector3 = edge[(k+1)%4]
				Growth.emit(f,[a,b,tip],(tip-a).cross(b-a).normalized(),moss,Growth.still())
			var h := rng.randf_range(0.2,0.57)*lush
			var wind := Growth.attrs(root.y,h,Vector3.ZERO,1.0,0.45,rng.randf(),true)
			for k in 5:
				var side := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
				var at := root+side*0.095
				var end := at+Vector3.UP*h*rng.randf_range(0.7,1.3)+side*0.13+Vector3.BACK*0.09
				var w := up.cross(side).normalized()*0.035
				Growth.emit(f,[at-w,at+w,end],(up+side).normalized(),moss*1.5,wind)
				if k == 0 and h > 0.37 and rng.randf() < 0.35:
					var bloom := Color("ec9d2d") if rng.randf() < 0.7 else Color("e7ddb6")
					for axis: Vector3 in [Vector3.RIGHT,Vector3.BACK]:
						var r := axis*0.053
						Growth.emit(f,[end-r,end+Vector3.UP*0.042,end+r,end-Vector3.UP*0.046],up,bloom.srgb_to_linear(),wind)
