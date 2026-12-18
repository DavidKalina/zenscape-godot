extends "res://studies/graybox/arches.gd"
## Stack two independent openings. Return through the other storey.
func setup(game, origin: Vector3) -> void:
	game.request(self,"The Gallery","gallery",origin+Vector3(0,19,220),2)
	var size := Vector3(1.4,0.86,1.35)
	var rise: float = Arcade.TIER.low*size.y
	_bay(game,origin,0,size)
	_bay(game,origin+Vector3.UP*rise,0,size,"mid")
	for side in [-1,1]:
		_bay(game,origin+Vector3(side*Arcade.BAY*size.x,0,0),180 if side<0 else 0,size,"low",true)
	game.seated_person(self,"Wren",origin+Vector3(1.5*Arcade.BAY*size.x,rise,3.1),78.0)

func step(game, dt: float, move: Dictionary) -> void:
	if not game.plane.contact.is_empty() or game._events.has("scrape") or game._events.has("crash"):
		relaunch()
		return
	super.step(game,dt,move)

func _reward(game, bay: Bay) -> void:
	var info: Dictionary = game.requests[self]
	if info.done < progress: super._reward(game,bay)
