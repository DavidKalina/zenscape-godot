extends RefCounted
## A single dip and recovery, measured at the closest part of the airframe.
const GAP := 0.5
var closest := INF
var at := Vector3.ZERO
var _approaching := false

func reset() -> void:
	_approaching = false
	closest = INF

func step(game, dt: float, events: Dictionary, surface: String, limit: float, in_range := true) -> bool:
	# The main flight skips body probes on the unweighted preset.
	if not game.plane.weighted: game.near.measure(dt,game)
	var gap: float = game.near.ground_clear
	if game.near.ground_surface != surface or gap <= 0.0 or game.plane.skimming \
			or not game.plane.contact.is_empty() or events.has("crash") or events.has("scrape"):
		reset()
		return false
	# A long dive can begin before the invitation appears. Only remember
	# the low point while close enough for this photographer to see it.
	if not in_range:
		closest = INF
		if gap > limit: _approaching = true
		return false
	# Cross the threshold both ways so a landing or takeoff doesn't count.
	if gap <= limit:
		if _approaching and gap < closest:
			closest = gap
			at = game.plane.position
		return false
	_approaching = true
	# A passing crest can open the gap while the pilot is still diving.
	return closest < INF and (surface != "water" or game.plane.velocity.y > 0.0)
