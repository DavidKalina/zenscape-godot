extends RefCounted
## Broken granite either side of the meadow, with a few larger blocks
## standing in the shallows. World x,z, radius, height above the uphill foot.
const Blocks = preload("res://scripts/endless/rocks/peak_boulders.gd")
const CENTRE := Vector2(3820,2400)
const MEADOW := [
	Vector4(3525,2460,6,5), Vector4(3530,2454,3,1.8), Vector4(3540,2459,2,2),
	Vector4(3600,2406,9,8), Vector4(3608,2412,5,3), Vector4(3614,2411,2.4,2),
	Vector4(3620,2405,3.5,3), Vector4(3623,2409,1.5,1),
	Vector4(3676,2424,7,6), Vector4(3684,2421,4.5,3), Vector4(3686,2416,2.7,2),
	Vector4(3696,2416,2.6,1.3), Vector4(3701,2411,1.6,1.1),
	Vector4(3758,2344,4,3), Vector4(3765,2342,8,5.5), Vector4(3772,2349,4.5,2.4),
	Vector4(3781,2351,2.3,1.2), Vector4(3786,2346,2,2),
	Vector4(3800,2390,7,5.5), Vector4(3807,2387,4,3.8), Vector4(3814,2385,3,2),
]
const SHORE := [
	Vector4(3841,2330,7,6),Vector4(3848,2337,5,5),Vector4(3853,2341,4,5),
	Vector4(3888,2433,12,12),Vector4(3878,2429,7,7),Vector4(3867,2422,4.5,3),
	Vector4(3977,2369,6,5),Vector4(3986,2373,5,4),Vector4(3993,2377,4.5,3),
	Vector4(4033,2448,4.5,2.7),Vector4(4027,2446,4.5,3),Vector4(4020,2447,3.2,3),
	Vector4(4161,2379,9,9),Vector4(4165,2387,6,6),Vector4(4174,2392,2.8,3),
]

static func bank(field: RefCounted, turf: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 748 if turf else 549
	var pos := Vector3(CENTRE.x,-30.0,CENTRE.y)
	var pillars := []
	for sp: Vector4 in (MEADOW if turf else SHORE):
		pillars.append(Blocks._block(field,pos,Vector2(sp.x,sp.y),sp.z,sp.w,rng))
	return {"name":"coast/falls_meadow" if turf else "coast/falls_shore",
		"kind":"boulders","pos":pos,"reach":390.0,"pillars":pillars,
		"drums_turf":turf,"bare":not turf,"foot":[]}
