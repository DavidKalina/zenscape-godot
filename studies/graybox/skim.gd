extends Node3D
## Skim from any direction, then pull clear without touching down.
const Dip = preload("res://scripts/endless/skim_pass.gd")
const GAP := Dip.GAP
const RADIUS := 195.0

var surface := "land"
var dip := Dip.new()
var closest: float:
	get: return dip.closest

func reset() -> void:
	relaunch()

func relaunch() -> void:
	dip.reset()

func step(game, dt: float, _move: Dictionary) -> void:
	var p: Vector3 = game.plane.position
	var info: Dictionary = game.requests[self]
	if info.done > 0: return
	if Vector2(p.x,p.z).distance_to(info.center) > RADIUS or not game.hand_landing.flying():
		relaunch()
		return
	if not dip.step(game,dt,game._events,surface,GAP): return
	var level := 3 if closest < 0.15 else (2 if closest < 0.3 else 1)
	game.reward(self,1,"%s skim  ·  %.2f m" % [info.glyph.capitalize(),closest],level)
