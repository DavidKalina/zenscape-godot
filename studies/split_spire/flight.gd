extends "res://studies/split_ridges/flight.gd"
## The bridge sitting pose puts the hips 106 cm ahead of the origin.
const SEAT_INSET := 1.07

func _study_flags(_own: PackedStringArray) -> PackedStringArray:
	var flags := PackedStringArray(SURFACE)
	flags.append_array(["--world=res://studies/split_spire/profile.gd","--sun-bearing=312",
		"--no-valley-fog","--seed=3","--cloud-cover=0.33","--cloud-clock=226","--grass-slope=0.56,0.66",
		"--haze-air=0.21","--cam-distance=1.46","--cam-fov=47"])
	return flags

func _compose() -> void:
	_bridge("sound",Vector2(-2376,-737),Vector2(-1650,-737),48.0)
	_bridge("shallows",Vector2(468,868),Vector2(954,868),24.0)
	for timber in isle_bridges.find_children("Timber","MeshInstance3D",true,false):
		timber.visibility_range_end = 4800.0
	_site("sea","southern_arch","wide",Vector2(115,1300),{"y":Field.SEA_Y})
	var seat := preload("res://studies/split_spire/broch.gd").build(self,Vector2(-1048,926))
	_seat(seat-Vector3.BACK*SEAT_INSET,0.0,Color("dc512d"))
	_arcade("summit",Vector2(-255,-251),-6.0,SEAT_INSET)
	_gables("chapel",Vector2(387,842))
	_gables("north",Vector2(-987,-2298))
	preload("res://studies/split_spire/crags.gd").new().build(self)
	placed.prime(plane.position)
	_passage(Vector2(-1992,-724),Vector2(143,543),1.16,0.74)
	_passage(Vector2(711,880),Vector2(97,287),0.4,0.53)
	if not _has_arg("--at="):
		chase.turn(Vector2(0.137,-0.235))
