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
##     ground: bool         (optional) loose debris: stands alone on the ground
##                          under it (never rests on or carries another
##                          piece), left out of box and the slope test
##   }
##   openings: Array of {at: Vector3 (the opening's middle), size: Vector2
##                          (width across x, height)}: where to fly through
##   variant: int           (optional) which of its shapes, for reading runs
##   turn: bool             (optional) whether it turns to face the plane when
##                          it wakes; default: only if it reaches 30 m or less.
##                          A ruin that doesn't keeps its z along the contour
##                          and only flips end for end to the approach.
##   skew: float            (optional) when it turns, the most (rad) its z is
##                          left off the plane's heading; default 10 deg; 0
##                          lands the flown line on its axis
## A piece may also carry group (optional, any value): the pieces with the
## same group share the lowest ground under them all.
##
## The shared code adds: box (the non-ground pieces' footprint), all, foots,
## groups, reach (the farthest any piece gets from the origin across the
## ground), turn and recipe (its name). Every piece stands on the ground
## under it; a piece whose underside is over 1 m up rests on the lower pieces
## under it (a lintel on its columns), and those share the lowest ground
## under them. A piece's collision is its kit boxes (<id>.boxes.json), moved
## with it.
##
## The table: one line per recipe, [name, script, weight]. The site hash picks
## one by weight.

const RECIPES := [
	[&"gate",preload("res://scripts/endless/eruptions/gate.gd"),0.6],
	[&"colonnade",preload("res://scripts/endless/eruptions/colonnade.gd"),2.0],
	[&"aqueduct",preload("res://scripts/endless/eruptions/aqueduct.gd"),3.5],
	[&"ring",preload("res://scripts/endless/eruptions/ring.gd"),2.0],
	[&"nave",preload("res://scripts/endless/eruptions/nave.gd"),3.0],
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
