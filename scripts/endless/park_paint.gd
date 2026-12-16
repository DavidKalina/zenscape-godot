extends RefCounted
## One paint per photographer. The Hangar already treats every owned skin
## as a loadable preset, including the parts that come with the skin.

const Stock = preload("res://scripts/endless/shop_stock.gd")
const PAINTS := {
	"the camper": "paint/bee",
	"the watcher": "paint/barnstormer",
	"the onlooker": "paint/clubman",
	"the balloonist": "paint/koi",
	"the bridge keeper": "paint/pennant",
	"the beachcomber": "paint/kingfisher",
}

## Return a skin to announce only on the flight that earned it. Reprints
## and skins the pilot paid for keep their original acquisition flight.
static func grant(book: PilotBook, who: String) -> Dictionary:
	var id := str(PAINTS.get(who,""))
	if id.is_empty() or book.owns(id): return {}
	var skin := Stock.item(id)
	if skin.is_empty(): return {}
	book.own(id)
	book.save()
	return skin
