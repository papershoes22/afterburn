class_name Kit
extends Node3D
## What only one plane can do. Each of those planes has a file of its own, kit_NAME.gd, which extends this one; every other plane has this one, which does nothing.
## game.kit is always the one that belongs to the plane he is flying. The game asks it at the places below, and nowhere else does it need to know the plane's name.
## THE TRICK is one button for all of them: the one for the seats (L3, N), because none of these planes has a second seat. Tapped and held are two different orders.

var g: Game
var wide := 1.0                   # its sights lock on to what lies this far off the nose (the cosine of it), if that is more than others can
var reach := 1.0                  # ... and so many times as far (choice.gd: locks)


func _init(game: Game) -> void:
	g = game


static func of(game: Game, id: String) -> Kit:
	var path := "res://kit_%s.gd" % id
	return (load(path) as GDScript).new(game) if ResourceLoader.exists(path) else Kit.new(game)


## Why this plane is no use in a sortie or an order (about: its entry in sorties.gd, or Orders.data), or "". The hangar asks (planes.gd: why_not), before he flies.
static func no_use(_about: Dictionary) -> String:
	return ""


## The same for a plane by its name.
static func why_not(id: String, about: Dictionary) -> String:
	var path := "res://kit_%s.gd" % id
	return (load(path) as GDScript).no_use(about) if ResourceLoader.exists(path) else ""


## The sortie he has picked, the way this plane flies it (Game.begin). Whoever changes something has to change a copy.
func mission(data: Dictionary) -> Dictionary:
	return data


## A step of the story that `mission` has put there ({"k": ...}). True = go on to the next.
func step(_s: Dictionary) -> bool:
	return true


## The island war: has it done what it was sent for, whatever happens to the plane now? And what beach.gd's report has to say besides.
func reached() -> bool:
	return false


func report() -> Dictionary:
	return {}


## Where it comes home, if that is not a runway. Vector3.INF = like everybody else.
func berth() -> Vector3:
	return Vector3.INF


## Are its missiles made for this one? (choice.gd: whom the sights lock on to.)
func hunts(_f: Foe) -> bool:
	return true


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


## The mission is over, or he sits in another plane: put away whatever stands about.
func away() -> void:
	pass
