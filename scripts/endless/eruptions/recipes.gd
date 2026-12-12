extends RefCounted
## The erupting ruins' recipes (scripts/endless/eruptions.gd builds and raises
## them). A recipe is a script in this folder with one static function:
##
##   static func plan(rng: RandomNumberGenerator) -> Dictionary
##
## returning, in the ruin's own frame (metres; y up from the shared base on
## the ground; the plane comes in from -z flying +z, since the ruin turns its
## +z to the plane's heading when it wakes, so -z is the end nearest the plane):
##
##   pieces: Array of {
##     id: StringName       a baked kit piece (scripts/temple_kit.gd PIECES)
##     xf: Transform3D      the piece in the ruin's frame (scale in the basis)
##     order: float         its rise step: it starts TREMBLE + order*STAGGER s
##                          after the wake (0 first; fractions fine). A long
##                          ruin's wave: order grows with z.
##     ground: bool         (optional) its base on the ground under it, not on
##                          the shared base (the main pieces' lowest ground);
##                          xf.origin.y is then over that ground
##   }
##   openings: Array of {at: Vector3 (the opening's middle), size: Vector2
##                          (width across x, height)}: where to fly through
##   variant: int           (optional) which of its shapes, for reading runs
##
## The shared code adds: box (the non-ground pieces' footprint, for the
## slope test), reach (the farthest any piece gets from the origin across
## the ground) and recipe (its name). A piece's collision is its kit boxes
## (<id>.boxes.json), moved with it.
##
## The table: one line per recipe, [name, script, weight]. The site hash picks
## one by weight.

const RECIPES := [
	[&"gate",preload("res://scripts/endless/eruptions/gate.gd"),1.0],
	[&"colonnade",preload("res://scripts/endless/eruptions/colonnade.gd"),2.0],
]

## A recipe's name picked by weight.
static func pick(rng: RandomNumberGenerator) -> Array:
	var total := 0.0
	for r: Array in RECIPES: total += float(r[2])
	var x := rng.randf()*total
	for r: Array in RECIPES:
		x -= float(r[2])
		if x <= 0.0: return r
	return RECIPES.back()
