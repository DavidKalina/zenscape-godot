extends RefCounted
## The kinds a region's placed list may name (scripts/endless/placed_sites.gd;
## docs/design/endless-flight/wilderness-kit.md, "How a region is made"):
## a kind's name to its script in scripts/endless/kinds/.
##
## Every kind's script has one build entry:
##   static func build(site: Dictionary) -> Node3D
## The site in (placed_sites.gd `site_of`): handle, kind, skin, x, z, heading
## (degrees, the node's yaw: 0 faces north, -Z; 90 faces west, -X), params
## (the list's own dictionary), region (the list's region id), y (the ground
## under the coded spot, or params.y), xform (Transform3D, where the piece
## stands in the world after the layout file's moves) and field (the
## LandField, main thread only). A Node3D out, built in its own frame: its
## origin is the site's foot, -Z its heading; the reader places it at
## `xform`. A kind that shapes or reads the land round it uses `xform` and
## `field`. The skin is the kind's to read ("" for its plain one).
##
## A lane adds its kind with one line in KINDS, after `marker`.
##
## A kind in THREADED is built on a worker in flight (placed_sites.gd, one
## site at a time; `prime` at boot still builds it on the main thread). Its
## script then has two more entries, both on the main thread:
##   static func warm() -> bool      the kits its builds read, made a little
##                                   a call; true once all are
##   static func prepare(site) -> bool   what this build shares made (put in
##                                   `site`); false while still warming
## and its build makes nothing that waits on the renderer (a material's
## duplicate) and reads the land only through site.field (its own copy).

const KINDS := {
	"flight_gate": preload("res://scripts/endless/low_flight.gd"),
	"windfish": preload("res://scripts/endless/windfish.gd"),
	"marker": preload("res://scripts/endless/kinds/marker.gd"),
	"southern_arch": preload("res://scripts/endless/world/stunt_park/southern_arch.gd"),
	"skylight": preload("res://scripts/endless/kinds/skylight.gd"),
	"tidal_keep": preload("res://scripts/endless/kinds/tidal_keep.gd"),
	"hill_fort": preload("res://scripts/endless/kinds/hill_fort.gd"),
	"curtain": preload("res://scripts/endless/kinds/curtain.gd"),
	"megalith": preload("res://scripts/endless/kinds/megalith.gd"),
	"temple_ruin": preload("res://scripts/endless/kinds/temple_ruin.gd"),
	"isle_ruin": preload("res://scripts/endless/kinds/isle_ruin.gd"),
	"gorge_ruin": preload("res://scripts/endless/kinds/gorge_ruin.gd"),
}

## The kinds built on a worker in flight.
const THREADED := ["flight_gate"]

## Some kinds bake data only, then build their nodes on the main thread.
static func bake_only(s: Dictionary) -> bool:
	return s.kind == "curtain" and bool(s.params.get("cave",false))

## Whether site `s` is built on a worker in flight.
static func threaded(s: Dictionary) -> bool:
	return str(s.get("kind","")) in THREADED

## The threaded kinds among `sites` warmed a little: true once all are.
static func warm(sites: Array) -> bool:
	var done := true
	var seen := {}
	for s: Dictionary in sites:
		var kind := str(s.get("kind",""))
		if seen.has(kind) or not kind in THREADED: continue
		seen[kind] = true
		if not (KINDS[kind] as GDScript).warm(): done = false
	return done

## A threaded kind's main-thread share of `site`'s build: false while warming.
static func prepare(site: Dictionary) -> bool:
	return (KINDS[str(site.kind)] as GDScript).prepare(site)

## Whether `kind` is in the table.
static func has(kind: String) -> bool:
	return KINDS.has(kind)

## Kind `site.kind` built for `site`, or null (an unknown kind warns once).
static func build(site: Dictionary) -> Node3D:
	var kind := str(site.get("kind",""))
	if not KINDS.has(kind):
		if not _warned.has(kind):
			_warned[kind] = true
			push_warning("placed site %s: no kind '%s' in scripts/endless/kinds/kinds.gd" % [site.get("handle","?"),kind])
		return null
	return (KINDS[kind] as GDScript).build(site)

static var _warned := {}
