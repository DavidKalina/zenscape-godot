extends Node3D
## Skim from any direction, then pull clear without touching down.
const GAP := 0.5
const RADIUS := 195.0

var surface := "land"
var _approaching := false
var closest := INF

func reset() -> void:
	relaunch()

func relaunch() -> void:
	_approaching = false
	closest = INF

func step(game, dt: float, _move: Dictionary) -> void:
	var p: Vector3 = game.plane.position
	var info: Dictionary = game.requests[self]
	if info.done > 0: return
	if Vector2(p.x,p.z).distance_to(info.center) > RADIUS or not game.hand_landing.flying():
		relaunch()
		return
	# The main flight skips the body probes on the unweighted preset.
	if not game.plane.weighted: game.near.measure(dt,game)
	var gap: float = game.near.ground_clear
	if game.near.ground_surface != surface or gap <= 0.0 or game.plane.skimming \
			or not game.plane.contact.is_empty() or game._events.has("crash") or game._events.has("scrape"):
		relaunch()
		return
	# Cross the threshold both ways so a landing or takeoff doesn't count.
	if gap <= GAP:
		if _approaching: closest = minf(closest,gap)
		return
	_approaching = true
	if closest == INF: return
	# A passing crest can open the gap while the pilot is still diving.
	if surface == "water" and game.plane.velocity.y <= 0.0: return
	var level := 3 if closest < 0.15 else (2 if closest < 0.3 else 1)
	game.reward(self,1,"%s skim  ·  %.2f m" % [info.glyph.capitalize(),closest],level)
