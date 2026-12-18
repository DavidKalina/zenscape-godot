extends RefCounted
## A run starts with a physical pass,
## whether or not the pilot has the invitation on screen. Only an unbroken
## flight to the next opening can finish it.
const Chart = preload("res://scripts/endless/ui/isle_invitations.gd")
const Rock = preload("res://scripts/endless/world/stunt_park/southern_arch.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const SPLIT := Vector3(2070,-40,4110)

var circuit := preload("res://scripts/endless/isle_circuit.gd").new()
var route := -1
var done := 0
var notice := ""
var recent := -1
var completed := false
var _remaining := 0.0

static func label(i: int) -> String:
	return "the " + str(Chart.ITEMS[i].who).to_lower()

static func caption(i: int) -> String:
	return "Bridge & Arch" if i == Chart.BRIDGE else Chart.ITEMS[i].where

static func actor(game: Node, i: int) -> Person:
	match i:
		Chart.ONLOOKER: return game.park_people.crowd
		Chart.CAMPER: return game.park_people.camper
		Chart.BRIDGE: return game.isle_bridges.spans.split.keeper
	return game.park_people.crews.lenses.get(i)

func eye(game: Node) -> Vector3:
	var at := actor(game,route).home + Vector3.UP*1.65
	if route == Chart.BRIDGE: at += Vector3.FORWARD*2.2
	# The postmaster mounts the camera on the flagpole to see the
	# parked plane above the tall flowers. The other shots are airborne.
	var item: Dictionary = Chart.ITEMS[route]
	if item.has("moves") and item.moves[-1].kind == "land":
		at = actor(game,route).avoid + Vector3.UP*13.0
	return at

func reset() -> void:
	circuit.reset()
	route = -1
	done = 0
	recent = -1
	completed = false

func report(i: int, text: String, duration := 4.0, success := false) -> void:
	reset()
	notice = text
	recent = i
	completed = success
	_remaining = duration

# The Split follows the actual bridge deck. The outer flights use their
# chart geometry, with the same indices as the map and crew registrations.
func step(dt: float, game: Node, was: Vector3) -> int:
	_remaining -= dt
	if _remaining <= 0.0: recent = -1
	var p: Vector3 = game.plane.position
	if was != Vector3.INF and route >= 0 and route != Chart.BRIDGE:
		return circuit.step(self,game,was,p)
	if not game.hand_landing.flying() or was == Vector3.INF:
		if route >= 0: reset()
		return -1
	var bridge: Vector3 = game.isle_bridges.spans.split.center
	if route == -1:
		circuit.step(self,game,was,p)
		if route >= 0: return -1
		if was.z >= bridge.z and p.z < bridge.z and absf(p.x-bridge.x) < 180:
			if game.isle_bridges.passed("split",was,p):
				reset()
				route = Chart.BRIDGE
				done = 1
				actor(game,route).wave_back()
			elif p.distance_to(bridge) < 120:
				report(Chart.BRIDGE,"Fly lower, under the planks. Try again.")
	elif p.z < SPLIT.z and was.z >= SPLIT.z:
		var q := was.lerp(p,inverse_lerp(was.z,p.z,SPLIT.z))-SPLIT
		if q.y > 0 and q.y < Rock.soffit(q.x/1.44):
			return _finish(game)
		report(route,"Missed the arch. Try the bridge again.")
	elif p.z > bridge.z+25 or absf(p.x-SPLIT.x) > 200:
		report(route,"Try again. Fly north under the bridge.")
	return -1

func _finish(game: Node) -> int:
	var i := route
	actor(game,i).celebrate(true)
	game.sound.hear_applause()
	report(i,"Got it!  Collecting your photo…",1.2,true)
	return i
