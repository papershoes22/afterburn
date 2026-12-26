class_name Convoy
extends Node
## Supply runs in the island war. "escort": ours, on tonight's route, and we fly beside them. "hunt": theirs, on their way to an island at the
## front. By sea (freighters) or by air (transports). orders.gd picks the lane (data.isle.run), beach.gd keeps the list of our ships like it does
## for a landing (beach.on = "convoy"), so that whoever looks for something of ours finds them. What it all means for the war: supply.gd, isles.gd.

const LONG := 3400.0              # how far the ships go while we are with them ...
const SKY := 8600.0               # ... and the transports
const BESIDE := 170.0             # so far to both sides of the lane there has to be water
const HIGH := 460.0

static var _lanes := {}           # what lane() has worked out already

var g: Game
var on := ""                      # "ours", "theirs" or nothing
var ships: Array[Foe] = []
var fate: Array[String] = []      # "", "through" or "lost", for each
var age := 0.0
var due: Array = []               # [seconds, what comes then, how many]
var way := Vector3.FORWARD        # where the lane leads
var goals: Array[Vector3] = []
var told := {}
var subs: Subs


func _init(game: Game) -> void:
	g = game
	subs = Subs.new(game)
	add_child(subs)


# ---------------------------------------------------------------- the lane

## [start, end] of a straight piece of open sea somewhere between these two places; [] = there is none.
static func lane(a: Vector3, b: Vector3) -> Array:
	var key := "%d %d %d %d" % [int(a.x), int(a.z), int(b.x), int(b.z)]
	if _lanes.has(key):
		return _lanes[key]
	var to := Vector3(b.x - a.x, 0, b.z - a.z)
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP)
	var mid := Vector3(a.x + b.x, 0, a.z + b.z) * 0.5
	var out := []
	for off: float in [0.0, 700.0, -700.0, 1400.0, -1400.0, 2100.0, -2100.0, 2900.0, -2900.0]:
		for along: float in [0.0, 900.0, -900.0, 1800.0, -1800.0]:
			for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6]:
				if out.is_empty():
					var d := dir.rotated(Vector3.UP, turn)
					var c := mid + side * off + dir * along
					if _open(c - d * LONG * 0.5, d):
						out = [c - d * LONG * 0.5, c + d * LONG * 0.5]
	_lanes[key] = out
	return out


static func _open(from: Vector3, d: Vector3) -> bool:
	var s := d.cross(Vector3.UP)
	for i in 19:
		for x: float in [0.0, -BESIDE, BESIDE]:
			var p := from + d * (LONG + 400.0) * i / 18.0 + s * x
			if World.land(p.x, p.z) > -9.0:
				return false
	return true


# ---------------------------------------------------------------- the steps

func step(s: Dictionary) -> bool:
	if s.has("run"):
		_send(s.run == "ours")
		return true
	return _done()                                    # {"through": true}


func _send(ours: bool) -> void:
	var run: Dictionary = g.data.isle.run
	on = "ours" if ours else "theirs"
	age = 0.0
	var from: Vector3 = run.lane[0]
	var to: Vector3 = run.lane[1]
	way = Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var side := way.cross(Vector3.UP)
	for i in int(run.n):
		var at := from - way * 210.0 * (i / 2) + side * (95.0 if i % 2 else -95.0)
		var f: Foe
		if run.air:
			at = from - way * 260.0 * (i / 2) + side * (110.0 if i % 2 else -110.0)
			var low := 0.0
			for k in 24:                              # over whatever lies on the way
				var q := at + way * SKY * k / 23.0
				low = maxf(low, World.floor_y(q.x, q.z))
			at.y = low + HIGH + 30.0 * (i % 3)
			f = g.spawn("airlift" if ours else "hauler", at, way)
			f.position.y = at.y
		else:
			f = g.spawn("freighter" if ours else "freighter_x", at, way)
			f.position.y = 0.0
			f.mode = "sail"
		f.side = 0 if ours else 1
		f.tag = "" if ours else "convoy"
		f.speed = f.cruise
		f.vel = way * f.speed
		f.goal = at + (to - from) + way * 210.0 * (i / 2)
		ships.append(f)
		fate.append("")
		goals.append(f.goal)
	var hard := clampi(1 + roundi(float(run.guns) * 2.6), 1, 4)
	if ours:
		g.beach.on = "convoy"
		g.beach.ships = ships
		g.beach.fate = fate
		due = [[5.0, "jets", mini(1 + hard / 2, 3)], [52.0, "jets", mini(hard, 3)], [96.0, "jets", 1 + hard / 3]]
		if not run.air:
			due.append_array([[20.0, "boats", 1 + hard / 2], [46.0, "subs", 1 + int(hard > 2)], [92.0, "boats", maxi(hard - 1, 1)]])
		else:
			due[1][0] = 34.0
			due[2][0] = 62.0
	else:
		if not run.air:
			for i in mini(1 + hard / 2, 3):
				_guard("gunboat", i)
			if hard >= 3:
				_guard("destroyer", 3)
		due = [[2.0 if run.air else 14.0, "jets", mini(1 + hard / 2, 3)], [44.0, "jets", mini(hard, 3)]]


## Gunboats and destroyers sail beside their supply ships.
func _guard(type: String, i: int) -> void:
	var side := way.cross(Vector3.UP) * (330.0 if i % 2 else -330.0)
	var from: Vector3 = g.data.isle.run.lane[0]
	var f := g.spawn(type, g._sea_spot(from + way * (320.0 - 260.0 * (i / 2)) + side, 10.0, i), way)
	f.goal = f.position + way * (LONG + 900.0)
	f.mode = "sail"
	f.cruise = 15.0
	f.speed = f.cruise


func _comes(what: String, n: int) -> void:
	var mid := Vector3.ZERO
	var alive := 0
	for f in ships:
		if is_instance_valid(f) and f.alive():
			mid += f.position
			alive += 1
	if alive == 0:
		return
	mid /= alive
	var a := randf_range(-0.7, 0.7)
	match what:
		"jets":
			if g.data.has("gusts"):                   # (in a storm half of them stay on the ground)
				n = n / 2
			var from := mid + way.rotated(Vector3.UP, a) * 3300.0
			from.y = maxf(mid.y + 260.0, 620.0)
			for i in n:
				var f := g.spawn("viper" if g.skill < 0.5 or i > 0 else "hornet", from + way.cross(Vector3.UP) * 90.0 * i, -way)
				if on == "ours":
					f.tag = "hunter"
					f.prey = ships.filter(func(s: Foe) -> bool: return is_instance_valid(s) and s.alive()).pick_random()
			if on == "ours":
				_once("i55")
		"subs":
			for i in n:
				subs.send(mid, way, -1.0 if (i + int(g.clock)) % 2 == 0 else 1.0)
		"boats":
			for i in n:
				var s := -1.0 if (i + int(age)) % 2 == 0 else 1.0
				var f := g.spawn("gunboat", g._sea_spot(mid + way * (900.0 + 200.0 * i) + way.cross(Vector3.UP) * s * 1250.0, 50.0, i), way.cross(Vector3.UP) * -s)
				f.mode = "stalk"
				f.tag = "hunter"
			_once("i28")


func _once(id: String) -> void:
	if not told.has(id):
		told[id] = true
		g.say(id)


func many(what: String) -> int:
	return fate.count(what)


func _done() -> bool:
	g.goal_of = "hunter" if on == "ours" else "convoy"
	if g.state != "fly" or many("") > 0:
		return false
	g.goal_of = ""
	return won()


## Half of ours through, or more than half of theirs not.
func won() -> bool:
	return many("through") * 2 >= ships.size() if on == "ours" else many("lost") * 2 > ships.size()


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	if on == "" or g.state in ["won", "lost", "demo"]:
		return
	age += dt
	subs.tick(dt)
	for d: Array in due.duplicate():
		if age >= float(d[0]):
			due.erase(d)
			_comes(d[1], int(d[2]))
	for i in ships.size():
		if fate[i] != "":
			continue
		var f := ships[i]
		if not is_instance_valid(f) or not f.alive():
			fate[i] = "lost"
			if on == "ours":
				g.say_feed("WE LOST A %s" % ("SHIP" if not g.data.isle.run.air else "TRANSPORT"), Pix.RED)
			else:
				g.say_feed("%d OF %d" % [many("lost"), ships.size()], Pix.GOLD)
		elif Vector2(f.position.x - goals[i].x, f.position.z - goals[i].z).dot(Vector2(way.x, way.z)) > -30.0 or f.mode == "ashore":
			fate[i] = "through"
			f.tag = ""
			if on == "ours":
				g.say_feed("%d THROUGH" % many("through"), Pix.GREEN)
			else:
				f.fled = true
				g.say_feed("ONE GOT AWAY", Pix.RED)
	if many("lost") * 2 > ships.size() and on == "ours":
		g.lose("i54")
	elif many("through") * 2 >= ships.size() and on == "theirs":
		g.lose("i50")
	elif many("") == 0 and on == "ours" and g.beach.on == "convoy":
		g.beach.on = ""                               # (nothing left to shoot at)
		for f in g.foes:
			if f.side == 1:
				f.fled = true
				f.tag = ""


## For Isles.after. When it is over, some of ours may still be afloat: they arrive, too. If nobody is left to protect them (he has no jets any more),
## every other one of them does.
func report(won_it: bool) -> Dictionary:
	var there := many("lost")
	if on == "ours":
		var afloat := many("")
		there = many("through") + (afloat if won_it or many("lost") * 2 > ships.size() else afloat / 2)
	return {"won": won_it, "of": ships.size(), "ships": there, "convoy": true}
