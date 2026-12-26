class_name Raiders
extends Node
## An air raid on one of our islands (the order "intercept"): bombers in pairs, fighters beside them, and everything we have built there shoots, too.
## Steps: {"airraid": how many}, {"stopped": true}. Each of them has one load for the runway and the hangars: Game.bombs_away brings it here.
## What a raid leaves behind the rules say: Isles._bombed.

const FAR := 8200.0               # so far out they are when we see them first
const HIGH := 780.0
const EVERY := 34.0               # seconds between two pairs

var g: Game
var on := false
var planes: Array[Foe] = []
var fate: Array[String] = []      # "", "stopped" or "dropped", for each
var age := 0.0
var due: Array = []               # [seconds, what comes then, how many]
var from := Vector3.FORWARD       # where they come from


func _init(game: Game) -> void:
	g = game


func step(s: Dictionary) -> bool:
	if s.has("airraid"):
		_send(int(s.airraid))
		return true
	g.goal_of = "invader"                             # {"stopped": true}
	if g.state != "fly" or fate.has("") or not due.is_empty() or hits() * 2 >= many():
		return false
	g.goal_of = ""
	for f in g.foes:
		if f.side == 1:
			f.fled = true
			f.tag = ""
	return true


func hits() -> int:
	return fate.count("dropped")


func many() -> int:
	return maxi(planes.size() + due.reduce(func(n: int, q: Array) -> int: return n + (int(q[2]) if q[1] == "bombers" else 0), 0), 1)


func _send(n: int) -> void:
	on = true
	age = 0.0
	var a := randf_range(-0.5, 0.5) + (0.0 if g.beach.way == Vector2.ZERO else Vector2(0, -1).angle_to(g.beach.way))      # (from the sea, roughly)
	from = Vector3.FORWARD.rotated(Vector3.UP, -a)
	var pairs := ceili(n / 2.0)
	for i in pairs:
		due.append([1.0 + EVERY * i, "bombers", mini(2, n - i * 2)])
		due.append([4.0 + EVERY * i, "jets", 1 + int(g.skill > 0.4)])


func _comes(what: String, n: int) -> void:
	var side := from.cross(Vector3.UP)
	var lane := randf_range(-700.0, 700.0)
	for i in n:
		var at := g.field + from * (FAR if what == "bombers" else FAR - 700.0) + side * (lane + 190.0 * i)
		at.y = maxf(World.floor_y(at.x, at.z) + 400.0, HIGH) + (0.0 if what == "bombers" else 160.0)
		if what == "bombers":
			var f := g.spawn("bomber", at, -from)
			f.goal = g.field + Vector3([60.0, -20.0][i % 2], HIGH - 200.0, [-90.0, 120.0][i % 2])
			f.tag = "invader"
			f.cruise = 88.0                           # (faster than those that come with the ships: nobody wants to wait for them)
			f.speed = f.cruise
			planes.append(f)
			fate.append("")
		else:
			g.spawn("viper" if g.skill < 0.5 or i > 0 else "hornet", at, -from)


## One of them has let go: over our runway and the hangars beside it.
func dropped(f: Foe) -> void:
	var i := planes.find(f)
	if i < 0 or fate[i] != "":
		return
	fate[i] = "dropped"
	f.tag = ""
	g.say_feed("BOMBS ON %s  %d OF %d" % [g.data.name, hits(), many()], Pix.RED)


func tick(dt: float) -> void:
	if not on or g.state in ["won", "lost", "demo"]:
		return
	age += dt
	for q: Array in due.duplicate():
		if age >= float(q[0]):
			due.erase(q)
			_comes(q[1], int(q[2]))
	for i in planes.size():
		if fate[i] == "" and (not is_instance_valid(planes[i]) or not planes[i].alive()):
			fate[i] = "stopped"
			g.say_feed("BOMBER DOWN  %d OF %d" % [fate.count("stopped"), many()], Pix.GOLD)
	if hits() * 2 >= many() and g.state == "fly":
		g.lose("i63")


func won() -> bool:
	return on and not fate.has("") and due.is_empty() and hits() * 2 < many()


## For Isles.after: ships = how many never dropped anything. Those that were still on their way when he had no jets left count half.
func report(won_it: bool) -> Dictionary:
	var open := many() - planes.size() + fate.count("")
	return {"won": won_it, "of": many(), "ships": fate.count("stopped") + (open if won_it else open / 2)}
