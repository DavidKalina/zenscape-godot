extends RefCounted
## A run starts with a physical pass,
## whether or not the pilot has the invitation on screen. Only an unbroken
## flight to the next opening can finish it.
const Chart = preload("res://scripts/endless/ui/isle_invitations.gd")
const SkyLine = preload("res://scripts/endless/sky_line.gd")
const Fish = preload("res://scripts/endless/windfish.gd")
const Pier = preload("res://scripts/endless/world/stunt_park/strand_pier.gd")
const Rock = preload("res://scripts/endless/world/stunt_park/southern_arch.gd")
const Person = preload("res://scripts/endless/park_person.gd")
const BALLOON := 3
const BRIDGE := 4
const BEACH := 5
const SPLIT := Vector3(2070,-40,4110)
const ROLL_RANGE := 300.0
const CAPTIONS := {BALLOON:"Balloon, Koi & Arch", BRIDGE:"Bridge & Arch", BEACH:"Pier Roll"}

var circuit := preload("res://scripts/endless/isle_circuit.gd").new()
var route := -1
var done := 0
var notice := ""
var recent := -1
var completed := false
var _remaining := 0.0
var _roll_started := false
var _rolling := false

static func label(i: int) -> String:
	return "the " + str(Chart.ITEMS[i].who).to_lower()

static func caption(i: int) -> String:
	return CAPTIONS[i] if CAPTIONS.has(i) else Chart.ITEMS[i].where

static func actor(game: Node, i: int) -> Person:
	match i:
		BALLOON: return game.sky_line.spotter
		BRIDGE: return game.isle_bridges.spans.split.keeper
		BEACH: return game.coast.pier.keeper
	return game.park_people.crews.lenses.get(i)

## The balloonist has a friend in the basket down by the arch. The bridge
## keeper leans past the rail to see the exit. Hold each eye through the shot.
func eye(game: Node) -> Vector3:
	if route == BALLOON: return game.sky_line.basket_eye()
	var at := actor(game,route).home + Vector3.UP*1.65
	if route == BRIDGE: at += Vector3.FORWARD*2.2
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
	_rolling = false
	_roll_started = false
	recent = -1
	completed = false

func report(i: int, text: String, duration := 4.0, success := false) -> void:
	reset()
	notice = text
	recent = i
	completed = success
	_remaining = duration

func _begin(game: Node, i: int) -> void:
	reset()
	route = i
	done = 1
	if i == BALLOON: game.sky_line.rider.celebrate(true)
	else: actor(game,i).wave_back()

## Return a chart index once, at the final move. Pier rolls have to start
## after the pennants and finish in view of the beachcomber.
func step(dt: float, game: Node, was: Vector3, events: Dictionary) -> int:
	_remaining -= dt
	if _remaining <= 0.0: recent = -1
	if was != Vector3.INF and route > BEACH:
		return circuit.step(self,game,was,game.plane.position)
	if not game.hand_landing.flying() or was == Vector3.INF:
		if route >= 0: reset()
		return -1
	var p: Vector3 = game.plane.position
	if route == -1:
		circuit.step(self,game,was,p)
		if route > BEACH: return -1
	var sky: String = events.get(SkyLine.MARK,"")
	var rolling: bool = game.plane.rolling
	var bridge: Vector3 = game.isle_bridges.spans.split.center
	if sky == "bounce":
		_begin(game,BALLOON)
	elif game.sky_line != null and route == -1 and was.x >= SkyLine.BOUNCE.x and p.x < SkyLine.BOUNCE.x and p.distance_to(SkyLine.BOUNCE) < 70:
		report(BALLOON,"Missed the balloon. Try again from the east.")
	elif was.z >= bridge.z and p.z < bridge.z and absf(p.x-bridge.x) < 180:
		if game.isle_bridges.passed("split",was,p):
			_begin(game,BRIDGE)
		elif p.distance_to(bridge) < 120:
			report(BRIDGE,"Fly lower, under the planks. Try again.")
	elif game.coast.pier != null and absf(p.x-Pier.AT.x) < 70 and (was.z < Pier.AT.z) != (p.z < Pier.AT.z):
		var q := was.lerp(p,inverse_lerp(was.z,p.z,Pier.AT.z))-Pier.AT
		if absf(q.x) < Pier.HALF and q.y > Pier.DECK and q.y < 23.2:
			_begin(game,BEACH)
		elif q.y < 100.0:
			report(BEACH,"Try again between the posts, under the flags.")
	elif route == BALLOON:
		if done == 1 and sky == "fish":
			done = 2
			game.sky_line.spotter.wave_back()
		elif done == 2 and sky == "arch":
			return _finish(game)
		elif done == 1 and p.x < SkyLine.FISH.x-Fish.LENGTH-12:
			report(route,"Missed the koi. Bounce again from the east.")
		elif p.x < SkyLine.ARCH.x or p.x > SkyLine.BOUNCE.x+75 or absf(p.z-SkyLine.ARCH.z) > 150:
			report(route,"Circle east of the balloon and try again.")
	elif route == BRIDGE:
		if p.z < SPLIT.z and was.z >= SPLIT.z:
			var q := was.lerp(p,inverse_lerp(was.z,p.z,SPLIT.z))-SPLIT
			if q.y > 0 and q.y < Rock.soffit(q.x/1.44):
				return _finish(game)
			report(route,"Missed the arch. Try the bridge again.")
		elif p.z > bridge.z+25 or absf(p.x-SPLIT.x) > 200:
			report(route,"Try again. Fly north under the bridge.")
	elif route == BEACH:
		if p.distance_to(Pier.AT) > ROLL_RANGE:
			report(route,"Try again. Roll as you clear the flags.")
		elif rolling and not _rolling:
			_roll_started = true
		elif _roll_started and not rolling:
			return _finish(game)
	_rolling = rolling
	return -1

func _finish(game: Node) -> int:
	var i := route
	actor(game,i).celebrate(true)
	game.sound.hear_applause()
	report(i,"Got it!  Collecting your photo…",1.2,true)
	return i
