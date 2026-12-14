extends "res://scripts/endless/world/profiles/regions.gd"
## --world=three_regions. Nahanni keeps its survey coordinates. Start in
## Wilderness looking toward the head of the valley, or face south with
## --heading=180 for Amberlands.
const ThreeMap = preload("res://scripts/endless/world/three_region_map.gd")

func _init() -> void:
	super("three_regions",true)
	title = "Three Regions"
	layers["peak"] = false
	# Patchwork already omits the standalone coast terrain. Drop the same
	# boundaries from the flight fence so neither crossing turns us back.
	land.erase("coast_half")
	for region: RefCounted in regions:
		region.land.erase("coast_half")
		# Native fields apply the rim independently, even without a coast.
		region.land.erase("rim_tall")
		# The field supplies only the home snow line. Blend the local one
		# with the other ground uniforms as the plane crosses the pass.
		region.paint.ground["snow_line"] = float(region.land.snow)

func _region_list() -> Array:
	return [{"id":"wilderness","share":1.0,"start":true},
		{"id":"nahanni","share":1.0},{"id":"amberlands","share":1.0}]

func _make_map(_size: float, band: float, _layout_seed: int, _shares: PackedFloat32Array) -> RefCounted:
	return ThreeMap.new(band)

func _place_start() -> void:
	start_region = 0
	spawn = {"at":ThreeMap.HOME,"alt":125.0,"heading":0.0}
