extends RefCounted
## Nahanni's flags and letters on the map (ui/map_page.gd; drawn by
## ui/isle_invitations.gd): one for each of the Challenges, saved once it is
## finished in the pilot's book. When they all are, the camp has one too, for
## the evening there.
const Challenges = preload("res://scripts/endless/world/nahanni/challenges.gd")
## The camp's, in the shape of Challenges.ITEMS; `at` is stops.gd's CAMP, and
## `ask` reads as the scrapbook's INVITATION (ui/scrapbook_frames.gd).
const CAMP := {"id":Challenges.EVENING,"where":"The Camp","at":Vector2(683,361),
	"who":["the camper"],"stamp":"star",
	"ask":"We’re all here, east of Meadow Gate.\nLand by the fire and stay a while."}

static func items(book: PilotBook) -> Array:
	return Challenges.ITEMS+[CAMP] if Challenges.all_done(book) else Challenges.ITEMS

## Those finished, as `items` indices -> true.
static func saved(book: PilotBook) -> Dictionary:
	var out := Challenges.finished(book)
	if Challenges.all_done(book) and Challenges.done(book,Challenges.EVENING): out[Challenges.ITEMS.size()] = true
	return out

static func tally(book: PilotBook) -> String:
	return "%d / %d done" % [Challenges.finished(book).size(),Challenges.ITEMS.size()]

## The letter's last line. A challenge can be finished with no photo kept.
static func delivery(item: Dictionary, photo: bool, done: bool) -> String:
	if done: return "Photo in your scrapbook" if photo else "Done, with thanks"
	return "A photo with everyone" if item.id == Challenges.EVENING else "Photo in flight"
