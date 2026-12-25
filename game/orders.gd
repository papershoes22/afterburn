class_name Orders
## Turns an order of the island war into a mission, written the same way as those in sorties.gd. The rules: isles.gd.

static var order := {}            # {"at": which island, "plan": one of Isles.PLANS}
static var data := {}             # the mission: what game.gd flies when it is asked for Sorties.ISLE


## Writes the mission for this order. name, brief, best (the plane it suggests), home (where it starts) are for the hangar.
static func give(w: Isles, o: Dictionary) -> void:
	order = o
	data = (Sorties.LIST[Sorties.ISLE] as Dictionary).duplicate()
	data.name = w.title(int(o.at))
