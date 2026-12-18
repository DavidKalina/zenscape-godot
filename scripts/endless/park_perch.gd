extends "res://scripts/endless/bridge_perch.gd"
## A spectator sitting on masonry. Stand to greet a close pass, then
## leave both hands free for the flyby camera.
const Person = preload("res://scripts/endless/park_person.gd")
var rise_at := Person.GREET_RANGE

func before_pose(who: Person) -> void:
	if who.camera != null and approach < 1.65: who.camera.reset()

# The camera follows the spectator up from the ledge as they stand.
func after_pose(who: Person, portrait: Node, dt: float, distance: float) -> void:
	if approach >= 1.82: return
	if who.reacting() or who.cheer >= 0.0:
		approach = 1.82
	elif (who.greeting and distance < rise_at) or approach > 0.0:
		approach += dt
	if approach >= 1.82:
		mesh.material_override = who.legs
	else:
		mesh.material_override = seated
		clock += dt
		_seated_pose(who,approach)
		if portrait.subject == who:
			portrait.view.seat_weight = 1.0-smoothstep(1.04,1.61,approach)
