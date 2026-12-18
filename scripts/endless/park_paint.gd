extends RefCounted
## One paint per photographer. The Hangar already treats every owned skin
## as a loadable preset, including the parts that come with the skin.

const Stock = preload("res://scripts/endless/shop_stock.gd")
const Chart = preload("res://scripts/endless/ui/isle_invitations.gd")
const PAINTS := {
	"the camper": "paint/bee",
	"the onlooker": "paint/clubman",
	"the bridge keeper": "paint/pennant",
	"the watcher": "paint/barnstormer",
	"the balloonist": "paint/koi",
	"the beachcomber": "paint/kingfisher",
	"the west keeper": "paint/harbour",
	"the saddle keeper": "paint/gold",
}

## Return a skin to announce only on the flight that earned it. Reprints
## and skins the pilot paid for keep their original acquisition flight.
static func grant(book: PilotBook, who: String) -> Dictionary:
	var id := str(PAINTS.get(who,""))
	if id.is_empty():
		for item: Dictionary in Chart.ITEMS:
			if "the "+str(item.who).to_lower() == who:
				id = item.get("paint","")
				break
	if id.is_empty() or book.owns(id): return {}
	var skin := Stock.item(id)
	if skin.is_empty(): return {}
	book.own(id)
	book.save()
	return skin
