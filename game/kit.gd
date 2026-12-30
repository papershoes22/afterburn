class_name Kit
extends Node3D
## What only one plane can do. Each of those planes has a file of its own, kit_NAME.gd, which extends this one; every other plane has this one, which does nothing.
## game.kit is always the one that belongs to the plane he is flying. The game asks it at the places below, and nowhere else does it need to know the plane's name.
## THE TRICK is one button for all of them: the one for the seats (L3, N), because none of these planes has a second seat. Tapped and held are two different orders.

var g: Game
var lock_wide := 1.0              # its sights lock on to what lies this far off the nose (the cosine of it), if that is more than others can
var lock_far := 1.0               # ... and so many times as far (choice.gd: locks)
var lock_round := false           # what he has picked himself they lock on to wherever it is, also behind him


var tube: Periscope:              # its periscope, if it has one and is under water now (spy.gd and hud.gd ask it instead of the binoculars); null = none
	get:
		return _tube()


func _init(game: Game) -> void:
	g = game


func _tube() -> Periscope:
	return null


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


## Do men of his stand on their runway? Then nobody takes off from it (strike.gd).
func sits_there() -> bool:
	return false


## Are its missiles made for this one? (choice.gd: whom the sights lock on to.)
func hunts(_f: Foe) -> bool:
	return true


## ... and how many times as far as others' (lock_far is for all of them).
func lock_reach(_f: Foe) -> float:
	return lock_far


## Are they good against a runway? Then he can pick a piece of one (choice.gd).
func cuts_runways() -> bool:
	return false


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


## How much of a gunshot it gives away (veil.gd). 1 = as always.
func bang() -> float:
	return 1.0


## So far down (radians) the camera behind it looks, more than usual: something hangs below.
func dips() -> float:
	return 0.0


## Its marks in the world (hud.gd: _see says where something is on the picture), and its own small panel. c is what to draw on, w and h its size.
func draw(_c: Control, _w: float, _h: float) -> void:
	pass


## The one-line tips a player sees once: [[name, seconds in the air, text], ...]. The name goes into the save: say kit_NAME_something.
func tips() -> Array:
	return []


## Sounds that last (hands.gd: sounds).
func sounds(_dt: float) -> void:
	pass


## Nobody can miss a plane that is nearer than Veil.CLOSE: how near is that for this one, in shares of it?
func near() -> float:
	return 1.0


## Whoever is about to be shot at or locked on to: how well they see this plane, on top of everything else (veil.gd). 1 = as always.
func seen(_f: Foe) -> float:
	return 1.0


## It has the left stick and the throttle to itself, whatever way of steering he has chosen: true (space, and the way back through the air).
func holds() -> bool:
	return false


## A panel of its own (draw) instead of the usual one.
func panel() -> bool:
	return false


## Does it draw a small panel beside HULL and JETS? (The picture of what has been shot off goes below it then.)
func on_top() -> bool:
	return false


## After a crash there is a new one: where it goes on.
func again() -> void:
	pass


## Is somebody there who fishes him out and gives him another one? Then the usual new jet doesn't come.
func fishes() -> bool:
	return false


## What is said when one is lost (last: there is no other). "" = as always.
func loss(_last: bool) -> String:
	return ""


## Landing it is what the day is about: then nobody skips that.
func whole() -> bool:
	return false


## What the results take off, and what it adds to them.
func faults() -> float:
	return 0.0


func tally(_out: Dictionary) -> void:
	pass


## What the first screens in its cockpit show instead of the usual, each as a function(c: Control).
func pages() -> Array:                              # (null = that one stays as it is)
	return []


## Whoever shoots: how badly he aims because of it, on top of everything else (veil.gd). 1 = as always.
func blur(_f: Foe) -> float:
	return 1.0


## Where a bomb let go now would land ([place, seconds]), as strike.gd has worked it out. The ring, the sights and the bomb itself (dropped) follow what comes back.
func falls(at: Array) -> Array:
	return at


## Where the nose points: the guns, the lock, the cross. (Not always where it flies: that is player.ahead().)
func nose() -> Vector3:
	return g.player.ahead()


## The gunner behind the pilot, shooting by himself: can he point his guns there?
func covers(_to: Vector3) -> bool:
	return true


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


## Somebody sits at one of its guns, and it flies by itself: how low it may go, and how far above whatever lies ahead it stays.
func keeps() -> Vector2:
	return Vector2(150, 190)


## The mission is over, or he sits in another plane: put away whatever stands about.
func away() -> void:
	pass


## What the release button works when no bomb is in hand. A plane without missiles says GUNS: then nothing but these in hand is a choice of its own.
func first_arm() -> String:
	return "MISSILES"


## Afloat: it stands or rolls like on wheels (Craft.wheels), but everybody can see it, and shoot at it.
func afloat() -> bool:
	return false


## May it come down here without wheels, the way it is flying now?
func soft(_at: Vector3) -> bool:
	return false


## It hangs on us, or has just been let go of: nobody crashes into that.
func on_us(_f: Foe) -> bool:
	return false


## Standing still away from any runway: so fast is it repaired and reloaded here (1 = like at home, 0 = not at all).
func mends() -> float:
	return 0.0


## He is under water now (kit_dipper.gd): the camera stays down there with him, no wind and no ground warning, and nothing splashes up there.
func deep() -> bool:
	return false


## Is there water at this place that it can dive into?
func swims(_at: Vector3) -> bool:
	return false


## Its own gunners leave this one alone (crew.gd).
func spares(_f: Foe) -> bool:
	return false


## Can it use a runway of ours that is in pieces?
func any_strip() -> bool:
	return false
