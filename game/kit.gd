class_name Kit
extends Node3D
## What only one plane can do. Each of those planes has a file of its own, kit_NAME.gd, which extends this one; every other plane has this one, which does nothing.
## game.kit is always the one that belongs to the plane he is flying. The game asks it at the places below, and nowhere else does it need to know the plane's name.
## THE TRICK is one button for all of them: the one for the seats (L3, N), because none of these planes has a second seat. Tapped and held are two different orders.

var g: Game


func _init(game: Game) -> void:
	g = game


static func of(game: Game, id: String) -> Kit:
	var path := "res://kit_%s.gd" % id
	return (load(path) as GDScript).new(game) if ResourceLoader.exists(path) else Kit.new(game)


## Has it something for the trick button?
func tricky() -> bool:
	return false


## The trick button: tapped, or held for a third of a second.
func trick(_held: bool) -> void:
	pass


## A new plane, a repaired and reloaded one: everything it carries is back.
func fresh() -> void:
	pass


## Something of its own is used up, so that the ground crew has work.
func needs() -> bool:
	return false


## The left stick on its way to the plane (x: roll, y: pull), in every way of steering.
func stick(s: Vector2) -> Vector2:
	return s


## It has a way of flying of its own and has moved the plane itself: true. Otherwise Craft.fly does it.
func flies(_dt: float) -> bool:
	return false


## Every moment while he flies, after the plane has moved.
func tick(_dt: float) -> void:
	pass


## Every moment, whatever state the sortie is in: what it has let go of flies on.
func always(_dt: float) -> void:
	pass


## The gun's trigger is down: true = that was for the kit, the gun says nothing.
func trigger(_dt: float) -> bool:
	return false


## The button for bombs and missiles, just pressed: true = the kit has dealt with it. Ask g.arm and g.kind what is in hand.
func release() -> bool:
	return false


## A bomb of this plane has just been let go (strike.gd). b.kind says which.
func dropped(_b: Bomb) -> void:
	pass


## It touches water or ground in a way of its own: true = nothing has crashed, and nobody else looks this time.
func touch() -> bool:
	return false


## A camera of its own ([place, basis, field of view]) for this view, or [] = the usual one.
func rig(_which: String) -> Array:
	return []


## Its marks in the world (hud.gd: _see says where something is on the picture), and its own small panel. c is what to draw on, w and h its size.
func draw(_c: Control, _w: float, _h: float) -> void:
	pass


## The one-line tips a player sees once: [[name, seconds in the air, text], ...]. The name goes into the save: say kit_NAME_something.
func tips() -> Array:
	return []


## Sounds that last (hands.gd: sounds).
func sounds(_dt: float) -> void:
	pass


## Whoever is about to be shot at or locked on to: how well they see this plane, on top of everything else (veil.gd). 1 = as always.
func seen(_f: Foe) -> float:
	return 1.0


## In the dark and in bad weather: so much more of an ordinary plane than usual they see of it (veil.gd).
func loud() -> float:
	return 0.0


## Whom a gun or a launcher of theirs shoots at instead of the player, or null.
func bait(_f: Foe) -> Craft:
	return null


## So many more of their fighters than usual go for the kill at the same time.
func hunted() -> int:
	return 0


## How far the small map reaches, in metres.
func reach() -> float:
	return 1700.0


## Does the big map show this one, too?
func finds(_f: Foe) -> bool:
	return false


## What else stands on the big map's page, below the airfields: from here on, so wide, down to there.
func chart(_c: Control, _at: Vector2, _w: float, _low: float) -> void:
	pass


## What the island war has to know about this flight, on top of everything else (isles.gd: after).
func report() -> Dictionary:
	return {}


## The mission is over, or he sits in another plane: put away whatever stands about.
func away() -> void:
	pass
