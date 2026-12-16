extends RefCounted
## A grassy shelf on the inside of a bend. The two shoulders curl round
## an open strip. Their high edge faces the mountain, away from the river.
static func reach() -> Rect2:
	return Rect2(-340,-245,680,390)

static func terrace(x: float, z: float) -> Vector2:
	var curl := sin(x*0.018)+0.55*cos(x*0.043)
	var along := x+z*0.14
	var across := z+maxf(0.0,-z)*0.073*curl
	var edge := Vector2(along/322.0,across/(196.0 if z < 0 else 122.0)).length()
	if edge >= 1.0: return Vector2.ZERO
	# Keep the east and west runouts open under both shoulders.
	var bowl := smoothstep(32.0,151.0,-across+0.00041*along*along)
	var rim := 35.0+6.0*curl+9.0*sin(x*0.033+z*0.018)
	var grade := 0.35*sin(x*0.015)+0.24*sin(z*0.041)
	return Vector2(1.0-smoothstep(0.58,1.0,edge),grade+rim*bowl)
