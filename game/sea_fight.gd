class_name SeaFight
extends Node3D
## The battle round the last battleship: which way the convoy goes, our transports, what comes at them and when, torpedoes, bombs, the big shells of both
## sides with their coloured splashes, smoke screens, and the choices somebody has to make in the middle of it. The ship herself: flagship.gd. Enemies with
## big guns: rival.gd. What it looks like on the panel: ship_panel.gd. One of these runs for the mission in THE WAR and for the island war's supply runs.

## Three ways through, each a stretch of open sea wide enough for a duel (metres in the world; dir in degrees: 0 = east, 90 = south). sky: what the day may
## be like [day, how far one sees, night?, what it is called]. deck: what may come; five of them do, in another order every time.
const LANES := {
	"blue": {"name": "THE LONG BLUE", "mid": Vector2(24224, 11936), "dir": 170.0, "sky": [["heat", 1.0, false, "CLEAR SKY"], ["dusk", 1.0, false, "LOW SUN"], ["dawn", 1.0, false, "CLEAR MORNING"]],
		"text": "Open water off the desert. Nowhere to hide, and all of it in reach of their planes.", "deck": ["skimmers", "divers", "skimmers", "divers", "cruiser", "destroyers", "boats"]},
	"ice": {"name": "THE ICE PASSAGE", "mid": Vector2(18080, 20000), "dir": 90.0, "sky": [["polar", 1.0, false, "COLD AND CLEAR"], ["whiteout", 0.6, false, "SNOWSTORM"], ["mist", 0.5, false, "FOG"]],
		"text": "The northern way. Bad weather keeps the planes at home. Not the submarines.", "deck": ["subs", "destroyers", "subs", "cruiser", "destroyers", "skimmers", "boats"]},
	"rain": {"name": "THE RAIN STRAIT", "mid": Vector2(20000, 14624), "dir": 130.0, "sky": [["steam", 1.0, false, "HOT AND HAZY"], ["monsoon", 0.65, false, "MONSOON"], ["rain", 0.6, true, "RAIN, AT NIGHT"]],
		"text": "Along the jungle coast. Small boats lie in every inlet, and they are fast.", "deck": ["boats", "destroyers", "boats", "divers", "cruiser", "subs", "skimmers"]},
}
const ORDER: Array[String] = ["blue", "ice", "rain"]
const WHAT := {"skimmers": "TORPEDO PLANES", "divers": "DIVE BOMBERS", "boats": "TORPEDO BOATS", "destroyers": "DESTROYERS", "cruiser": "A CRUISER", "subs": "SUBMARINES"}
const LONG := 5700.0              # how far the transports have to go ...
const PACE := 15.0                # ... and how fast they are (m/s)
const FAST := 34.0                # a torpedo
const BIG_FAST := 380.0           # a big shell: so fast it leaves the barrel ...
const FALL := 25.5                # ... and so hard it is pulled down. More than anything else here: only then does it climb, hang up there, and come down
                                  # steeply enough to fall short or over (with a flat path nearly every one struck the side of a ship)
const SCREEN := 95.0              # how wide one cloud of a smoke screen hides, and for how long
const SCREEN_S := 48.0
const NAMES: Array[String] = ["MARGUERITE", "OLD TOM", "SILVERFISH", "PATIENCE", "BOOKKEEPER", "LUCKY PENNY", "MILLSTONE", "DAISY MAY", "NIGHTINGALE", "HARD CHEESE"]
const DYES := {"behemoth": Color(1.0, 0.22, 0.16), "cruiser": Color(1.0, 0.42, 0.72), "destroyer": Color(1.0, 0.86, 0.25), "auk": Color(0.16, 0.92, 0.42)}      # so that every ship knows its own splashes

static var plan := {}             # what has been drawn for the next run: draw()
static var plans := {}            # ... for each of the three ways, as long as he stands before the chart

var g: Game
var on := false
var age := 0.0
var lane := {}
var way := Vector3.FORWARD        # where the lane leads ...
var from := Vector3.ZERO
var goal := Vector3.ZERO
var course := Vector3.FORWARD     # ... and where the convoy steers right now
var heart := Vector3.ZERO         # its middle
var pace := PACE
var long := LONG                  # shorter as soon as nobody is left who could stop them
var quiet := 0.0                  # so long nobody has been there ...
var clear_t := -1.0               # ... and so long nobody will come any more
var turned := 0.0                 # seconds left of a turn away
var ships: Array[Foe] = []
var fate: Array[String] = []      # "", "through" or "lost"
var named: Array[String] = []
var lame := -1                    # the one with engine trouble
var due: Array = []               # [seconds, what comes]
var wave := 0
var raid: Array = []              # planes and boats we move: {f, what, to, act, t, way}
var rivals: Array[Rival] = []
var fish: Array = []              # torpedoes: [place, way, seconds left, whose (1 theirs)]
var bombs: Array = []             # [place, speed]
var rounds: Array = []            # big shells: as Post.shells, and then [whose, colour, from whom]
var screens: Array = []           # smoke: [place, age]
var card := {}                    # a choice that is open: {title, a: [name, text], b, left, then}
var help := ""                    # what he chose at the start
var last_word := ""               # how it ended for BEHEMOTH: "", "sunk", "away"
var big := true                   # does BEHEMOTH still sail? (in the island war it can be at the bottom already)
var told := {}
var foam := 0.0
var tanker: Foe


func _init(game: Game) -> void:
	g = game


# ---------------------------------------------------------------- before it begins

## Another day at sea: the weather and the enemy for this way through, drawn anew.
static func draw(which: String) -> void:
	var l: Dictionary = LANES[which]
	var deck: Array = (l.deck as Array).duplicate()
	deck.shuffle()
	deck = deck.slice(0, 5)
	if deck[0] == "cruiser":                          # (not before everybody is at his post)
		deck.reverse()
	plan = {"lane": which, "sky": (l.sky as Array).pick_random(), "deck": deck}


## The chart is laid out: another day at sea on each of the three ways.
static func lay_out() -> void:
	for l in ORDER:
		draw(l)
		plans[l] = plan
	plan = plans[ORDER[randi() % 3]]


static func turn_to(step: int) -> void:
	plan = plans[ORDER[posmod(ORDER.find(plan.lane) + step, 3)]]


## What the mission is made of: its entry in the list, and over it the way he picked. (Every other mission stays as it is.)
static func mission(its: Dictionary) -> Dictionary:
	if its.get("id", "") != "auk":
		return its
	if plan.is_empty():
		draw(ORDER.pick_random())
	var l: Dictionary = LANES[plan.lane]
	var out := its.duplicate()
	out.merge({"day": plan.sky[0], "murk": plan.sky[1], "night": plan.sky[2], "spot": [(l.mid as Vector2).x, (l.mid as Vector2).y], "sea": plan.lane}, true)
	return out


# ---------------------------------------------------------------- it begins

## The convoy at the start of its way. n: how many ships.
func begin(which: String, n: int, deck: Array, hard := 0.5) -> void:
	on = true
	age = 0.0
	lane = LANES[which]
	way = Vector3.RIGHT.rotated(Vector3.UP, -deg_to_rad(float(lane.dir)))
	var mid := Vector3((lane.mid as Vector2).x, 0, (lane.mid as Vector2).y)
	from = mid - way * LONG * 0.5
	goal = mid + way * LONG * 0.5
	course = way
	heart = from
	var pool := NAMES.duplicate()
	pool.shuffle()
	for i in n:
		var f := g.spawn("freighter", from + slot(i), way)
		f.position.y = 0.0
		f.side = 0
		f.mode = "led"
		f.speed = PACE
		f.vel = way * PACE
		ships.append(f)
		fate.append("")
		named.append(pool[i])
	g.beach.on = "convoy"                             # (whoever looks for something of ours finds them there)
	g.beach.ships = ships
	g.beach.fate = fate
	g.convoy.ships = ships + ([g.ship.foe] as Array[Foe])      # (the submarines' torpedoes ask this list)
	g.convoy.way = way
	var t := 20.0
	for w: String in deck:
		due.append([t, w])
		t += 50.0 if w != "cruiser" else 66.0
	big = true
	if g.data.has("isle"):
		big = bool(g.data.isle.run.get("big", true))
	due.append([minf(t, 290.0), "behemoth" if big else "cruiser"])
	due.append([88.0 + randf_range(-8, 8), "event"])
	due.append([188.0 + randf_range(-8, 8), "event"])
	g.skill = hard


## Where ship i sails, beside the middle of them all.
func slot(i: int) -> Vector3:
	var side := course.cross(Vector3.UP)
	return side * (120.0 if i % 2 else -120.0) - course * 230.0 * floorf(i / 2.0)


func afloat() -> Array[Foe]:
	var out: Array[Foe] = []
	for i in ships.size():                            # (who has gone down is freed a little later: never touch him again)
		if fate[i] == "" and is_instance_valid(ships[i]) and ships[i].alive():
			out.append(ships[i])
	return out


## Everything of ours that a torpedo, a bomb or a shell can hit.
func targets() -> Array[Foe]:
	var out := afloat()
	for i in ships.size():
		if fate[i] == "through" and is_instance_valid(ships[i]) and ships[i].alive():
			out.append(ships[i])
	if g.ship.afloat():
		out.append(g.ship.foe)
	return out


func many(what: String) -> int:
	return fate.count(what)


func won() -> bool:
	return many("through") * 2 >= ships.size()


func over() -> bool:
	return on and many("") == 0


# ---------------------------------------------------------------- a choice

## Two things, and somebody has to say which. Whoever says nothing gets what the mate decides.
func ask(title: String, a: Array, b: Array, then: Callable, secs := 13.0) -> void:
	card = {"title": title, "a": a, "b": b, "left": secs, "of": secs, "then": then}
	Snd.play("sonar", -4.0, 1.3)


func choose(first: bool) -> void:
	if card.is_empty():
		return
	var q := card
	card = {}
	Snd.play("accept", -6.0)
	g.say_feed(q.a[0] if first else q.b[0], Pix.GOLD)
	(q.then as Callable).call(first)


const HELP := {
	"bishop": ["BISHOP", "He flies cover over the convoy."],
	"spotter": ["A SPOTTER PLANE", "Our guns find the range twice as fast."],
	"escort": ["A DESTROYER", "She stays beside the transports."],
	"powder": ["A FRESH GUN CREW", "The big guns load a quarter faster."],
	"divers": ["THE DOCKYARD MEN", "Fires and leaks are dealt with twice as fast."],
}


func offer_help() -> void:
	var all: Array = HELP.keys()
	all.shuffle()
	ask("HAVEN CAN SPARE ONE OF THEM", HELP[all[0]], HELP[all[1]], func(first: bool) -> void: _help(all[0] if first else all[1]))


func _help(what: String) -> void:
	help = what
	match what:
		"bishop":
			var f := g.spawn("bishop", heart + Vector3(0, 420, 0) - way * 900.0, way)
			f.side = 0
			g.wing = f
			g.say("a03")
		"escort":
			var f := g.spawn("destroyer", heart + way * 330.0 - way.cross(Vector3.UP) * 300.0, way)
			f.side = 0
			f.mode = "sail"
			f.goal = f.position + way * (LONG + 900.0)
			f.cruise = PACE + 0.5
			f.speed = f.cruise
			g.say("a04")
		"spotter": g.say("a05")
		_: g.say("a06")


func _event() -> void:
	var all := ["tanker", "narrows"]
	if lame < 0 and afloat().size() > 1:
		all.append_array(["engine", "engine"])
	all = all.filter(func(k: String) -> bool: return not told.has("e_" + k))
	if all.is_empty() or not card.is_empty():
		return
	var what: String = all.pick_random()
	told["e_" + what] = true
	match what:
		"engine":
			var f: Foe = afloat().back()
			lame = ships.find(f)
			g.say("a10")
			ask("%s HAS ENGINE TROUBLE" % named[lame], ["WAIT FOR HER", "Everybody slows down for a while."], ["LEAVE HER", "She limps on alone, far behind."], func(first: bool) -> void:
				if first:
					told["wait"] = age + 42.0
				else:
					told["left"] = age + 100.0)               # (then they have mended it themselves)
		"narrows":
			g.say("a11")
			ask("A SHORT CUT. MAYBE MINES", ["CUT ACROSS", "A minute saved. One in three hits a mine."], ["STAY IN THE LANE", "Slow and safe."], func(first: bool) -> void:
				if first:
					told["cut"] = age + 55.0
					told["mine"] = age + 28.0 if randf() < 0.34 else 1e9)
		"tanker":
			g.say("a12")
			ask("A FAT TANKER, ALL ALONE", ["TAKE THE SHOT", "Worth a lot. Or it is bait."], ["LET HER GO", "We are here for the convoy."], func(first: bool) -> void:
				if first:
					_tanker())


func _tanker() -> void:
	var side: Vector3 = way.cross(Vector3.UP) * float([-1.0, 1.0].pick_random())
	tanker = g.spawn("freighter_x", _wet(heart + side * 2700.0 + way * 500.0), way)
	tanker.mode = "led"
	tanker.speed = 12.0
	tanker.tag = "prize"
	if randf() < 0.5:                                 # it was bait
		told["bait"] = age + 9.0


# ---------------------------------------------------------------- what comes

func _comes(what: String) -> void:
	if afloat().is_empty():
		return
	var side: Vector3 = way.cross(Vector3.UP) * float([-1.0, 1.0].pick_random())
	var hard := 1.0 + wave * 0.16
	match what:
		"event": _event()
		"skimmers":
			_once("a20")
			_planes("skimmer", 3 + int(hard > 1.3) + int(g.skill > 0.55), side, 4300.0, 130.0)
		"divers":
			_once("a21")
			_planes("diver", 3 + int(hard > 1.3) + int(g.skill > 0.55), side, 4600.0, 1350.0)
		"boats":
			_once("a22")
			for i in 4 + int(hard > 1.2) + int(g.skill > 0.5):
				var f := g.spawn("stinger", _wet(heart + side * (2500.0 + 90.0 * i) + way * (900.0 - 260.0 * i)), -side)
				raid.append({"f": f, "what": "boat", "to": null, "act": "in", "t": randf() * 6.0, "way": -side, "shots": 1})
				f.mode = "led"
				f.tag = "raider"
		"destroyers":
			_once("a23")
			for i in 2:
				_rival("destroyer", side * (2900.0 + 200.0 * i) + way * (1300.0 - 520.0 * i))
		"cruiser":
			_once("a24")
			_rival("cruiser", side * 3500.0 + way * 1100.0)
		"subs":
			_once("a25")
			for i in 1 + int(hard > 1.25) + int(g.skill > 0.6):
				g.convoy.subs.send(heart, course, 1.0 if i % 2 else -1.0)
		"behemoth":
			g.say("a30")
			g.banner = "BEHEMOTH"
			g.banner_t = 3.6
			Snd.play("horn2", -2.0)
			_rival("behemoth", side * 4300.0 + way * 1500.0)
	if what != "event":
		wave += 1
		g.say_feed("%s" % (WHAT[what] if WHAT.has(what) else "BEHEMOTH"), Pix.RED)


func _once(id: String) -> void:
	if not told.has(id):
		told[id] = true
		g.say(id)


func _rival(what: String, off: Vector3) -> void:
	var r := Rival.new(self, what, _wet(heart + off), way)
	add_child(r)
	rivals.append(r)


## The nearest place to this one with enough water under a keel.
func _wet(p: Vector3) -> Vector3:
	p.y = 0.0
	for n in 40:
		var q := p.lerp(heart, n / 60.0)
		if World.land(q.x, q.z) < -10.0:
			return q
	return p


func _planes(type: String, n: int, side: Vector3, far: float, high: float) -> void:
	var a := randf_range(-0.6, 0.6)
	var out := side.rotated(Vector3.UP, a)
	for i in n:
		var at := heart + out * (far + 60.0 * i) + out.cross(Vector3.UP) * 95.0 * (i - n * 0.5) + Vector3.UP * (high + 14.0 * i)
		var f := g.spawn(type, at, -out)
		f.position.y = at.y
		f.mode = "led"
		f.tag = "raider"
		raid.append({"f": f, "what": type, "to": null, "act": "in", "t": 0.0, "way": -out})
	if type == "diver" and wave > 1:                  # fighters come along
		for i in 2:
			var v := g.spawn("viper", heart + out * (far + 300.0) + Vector3(90.0 * i, 700.0, 0), -out)
			v.tag = "hunter"
			v.prey = g.ship.foe if i == 0 else afloat().pick_random()


## Whom a raider goes for: the battleship takes her share, and more of it the nearer she is.
func _pick(from_at: Vector3) -> Foe:
	var all := afloat()
	if g.ship.afloat() and (all.is_empty() or randf() < (0.62 if from_at.distance_to(g.ship.foe.position) < from_at.distance_to(heart) + 150.0 else 0.38)):
		return g.ship.foe
	return all.pick_random() if not all.is_empty() else null


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	if not on:
		return
	foam -= dt
	var puff := foam <= 0.0
	if puff:
		foam = 0.15
	_fish(dt, puff)
	_bombs(dt)
	_rounds(dt)
	_smoke(dt)
	for i in range(rivals.size() - 1, -1, -1):
		if not rivals[i].tick(dt):
			rivals[i].queue_free()
			rivals.remove_at(i)
	_raid(dt)
	_convoy(dt, puff)
	if g.state in ["won", "lost", "demo"]:
		return
	age += dt
	g.convoy.subs.tick(dt)
	if not card.is_empty():
		card.left -= dt
		if card.left <= 0.0:
			choose(randf() < 0.5)
	_hurry(dt)
	for d: Array in due.duplicate():
		if age >= float(d[0]):
			due.erase(d)
			_comes(d[1])
	if told.has("bait") and age > float(told.bait):
		told.erase("bait")
		g.say("a13")
		_comes("boats")
	if is_instance_valid(tanker) and tanker.alive():
		tanker.position += tanker.ahead() * tanker.speed * dt
		tanker.vel = tanker.ahead() * tanker.speed
		tanker.show_foe(0.0, 0.0)


## Nobody there to fight: whoever comes next comes sooner, and when nobody is left the last miles are not worth sitting through.
func _hurry(dt: float) -> void:
	var busy := not fish.is_empty() or not bombs.is_empty() or not card.is_empty() or g.ship.away and due.is_empty()
	for f in g.foes:
		busy = busy or f.side == 1 and f.alive() and not f.fled and f != tanker and f.position.distance_squared_to(heart) < 5.0e7
	quiet = 0.0 if busy else quiet + dt
	if quiet < 7.0:
		return
	if due.is_empty():
		if clear_t < 0.0:
			clear_t = 0.0
			g.say_feed("NOBODY LEFT TO STOP THEM", Pix.GREEN)
		clear_t += dt
		return
	var next := 1e9
	for d: Array in due:
		next = minf(next, float(d[0]))
	if next - age > 3.0:
		for d: Array in due:
			d[0] = float(d[0]) - (next - age - 3.0)


func _convoy(dt: float, puff: bool) -> void:
	pace = PACE
	if told.has("wait") and age < float(told.wait):
		pace = 9.0
	if told.has("cut") and age < float(told.cut):
		pace = 20.0
	turned = maxf(turned - dt, 0.0)
	var to := Vector3(goal.x - heart.x, 0, goal.z - heart.z).normalized() if turned <= 0.0 else course
	course = course.rotated(Vector3.UP, course.signed_angle_to(to, Vector3.UP) * (1.0 - exp(-0.25 * dt))).normalized()
	heart += course * pace * dt
	if told.has("mine") and age > float(told.mine):
		told.erase("mine")
		var f: Foe = afloat().pick_random() if not afloat().is_empty() else null
		if f:
			_bang_under(f.position + f.ahead() * 30.0)
			g.harm(f, 260.0, f.position, false)
			g.say_feed("%s HIT A MINE" % named[ships.find(f)], Pix.RED)
	for i in ships.size():
		if fate[i] != "":
			if fate[i] == "through" and is_instance_valid(ships[i]) and ships[i].alive():
				_sail(ships[i], ships[i].position + way * 400.0, PACE, dt, puff)
			continue
		var f := ships[i]
		if not is_instance_valid(f) or not f.alive():
			fate[i] = "lost"
			g.say_feed("WE LOST %s" % named[i], Pix.RED)
			_once("a40")
			Snd.play("horn2", -10.0, 0.7)
			if many("lost") * 2 > ships.size():
				g.lose("a51")
			continue
		var limps: bool = i == lame and age < float(told.get("left", told.get("wait", 1e9)))
		var at := heart + slot(i) + course * 140.0
		var fast := pace + clampf((heart + slot(i) - f.position).dot(course) * 0.03, -4.0, 4.0)
		_sail(f, at, minf(fast, 8.5) if limps else fast, dt, puff)
		if (f.position - from).dot(way) > long or clear_t > 2.0 + 1.7 * i:
			fate[i] = "through"
			g.say_feed("%s IS THROUGH" % named[i], Pix.GREEN)
			Snd.at("horn", f.position, g.cam, 2.0)


## Which way a transport has to turn to stay clear of the battleship, and what happens if it is too late for that.
func _room(f: Foe, dt: float) -> Vector3:
	if not g.ship.afloat():
		return Vector3.ZERO
	var auk := g.ship.foe
	var keel := auk.att.z * 128.0
	var least := 1e9
	var away := Vector3.ZERO
	for k: float in [-40.0, 0.0, 40.0]:
		var p := f.position + f.frame.z * k
		var off := p - Geometry3D.get_closest_point_to_segment(p, auk.position - keel, auk.position + keel)
		off.y = 0.0
		if off.length() < least:
			least = off.length()
			away = off.normalized() if least > 0.5 else auk.att.x
	if least > 170.0:
		return Vector3.ZERO
	if least < 30.0:                                  # steel on steel
		f.position += away * minf(30.0 - least, 14.0 * dt)
		if age > float(told.get("bump", 0.0)):
			told["bump"] = age + 6.0
			g.say_feed("COLLISION WITH %s" % named[ships.find(f)], Pix.RED)
			g.ship.scrape(f.position.lerp(auk.position, 0.3), away)
			g.harm(f, 40.0, f.position, false)
	return away * 2.2 * (1.0 - least / 170.0)


## A transport: to a place, at a speed.
func _sail(f: Foe, to: Vector3, fast: float, dt: float, puff: bool) -> void:
	var on_way := (Vector3(to.x - f.position.x, 0, to.z - f.position.z).normalized() + _room(f, dt)).normalized()
	var a := Vector3(f.ahead().x, 0, f.ahead().z).normalized()
	a = a.rotated(Vector3.UP, clampf(a.signed_angle_to(on_way, Vector3.UP), -0.07 * dt, 0.07 * dt) if absf(a.signed_angle_to(on_way, Vector3.UP)) > 0.001 else 0.0).normalized()
	f.speed = move_toward(f.speed, fast, dt * 0.8)
	f.vel = a * f.speed
	f.position += f.vel * dt
	f.twirl += dt
	f.position.y = sin(f.twirl * 0.8 + f.pace) * 0.6
	f.frame = Basis.looking_at(a, Vector3.UP)
	f.att = f.frame * Basis(Vector3.BACK, sin(f.twirl * 0.6 + f.pace) * 0.02)
	if puff:
		g.fx.puff(f.position + f.frame.z * 44.0 + Vector3.UP * 0.8, f.frame.x * randf_range(-3, 3), 4.0, 11.0, 2.6, Color(0.92, 0.97, 1.0), 4, 0.0, 0.8)


## The whole convoy turns away from what is in the water (or back again).
func turn_away() -> void:
	if turned > 0.0:
		turned = 0.0
		g.say_feed("CONVOY: BACK ON COURSE", Pix.BLUE)
		return
	var best := 0.0
	var near := 1e9
	for q: Array in fish:
		if q[3] == 1 and heart.distance_to(q[0]) < near:
			near = heart.distance_to(q[0])
			best = -course.signed_angle_to(Vector3((q[1] as Vector3).x, 0, (q[1] as Vector3).z), Vector3.UP)
	var a: float = 0.75 * (signf(-best) if near < 2500.0 and absf(best) > 0.05 else [-1.0, 1.0].pick_random())
	course = course.rotated(Vector3.UP, a)
	turned = 21.0
	g.say_feed("CONVOY: TURN AWAY", Pix.GOLD)
	Snd.play("horn", -8.0)


# ---------------------------------------------------------------- planes and boats

func _raid(dt: float) -> void:
	for i in range(raid.size() - 1, -1, -1):
		var q: Dictionary = raid[i]
		var f: Foe = q.f if is_instance_valid(q.f) else null
		if f == null or not f.alive() and not f.fled:
			raid.remove_at(i)
			continue
		q.t += dt
		if q.has("gone") and q.t > float(q.gone):
			f.fled = true                             # (Game._foes lets it go once it is far away)
		var it: Foe = q.to if is_instance_valid(q.to) else null
		if it == null or not it.alive() or it.side != 0:
			it = _pick(f.position)
			q.to = it
		if it == null:
			q.act = "out"
		match q.what:
			"skimmer": _skim(q, f, it, dt)
			"diver": _dive(q, f, it, dt)
			"boat": _dash(q, f, it, dt)


func _fly(f: Foe, dir: Vector3, fast: float, sharp: float, dt: float) -> void:
	var a := f.ahead()
	var to := a.angle_to(dir)
	if to > 0.0005:
		a = a.slerp(dir, minf(sharp * dt / to, 1.0)).normalized()
	var flat := Vector3(a.x, 0, a.z)
	var turn := f.ahead().signed_angle_to(a, Vector3.UP) / maxf(dt, 0.001)
	f.speed = lerpf(f.speed, fast, 1.0 - exp(-0.8 * dt))
	f.vel = a * f.speed
	f.position += f.vel * dt
	if flat.length() > 0.05:
		f.frame = Basis.looking_at(a, Vector3.UP)
	f.bank = lerpf(f.bank, clampf(turn * 2.2, -1.1, 1.1), 1.0 - exp(-4.0 * dt))
	f.att = f.frame * Basis(Vector3.BACK, f.bank)


## Low over the water, straight at a ship's side, and the torpedo goes where she will be.
func _skim(q: Dictionary, f: Foe, it: Foe, dt: float) -> void:
	if q.act == "out":
		_fly(f, (q.way as Vector3) + Vector3.UP * 0.16, 100.0, 0.5, dt)
		return
	var off := it.position - f.position
	off.y = 0.0
	var dist := off.length()
	var lead := off + it.vel * (dist / FAST)
	var low := 17.0 if dist < 2300.0 else 60.0
	_fly(f, (lead.normalized() + Vector3.UP * clampf((low - f.position.y) / 260.0, -0.22, 0.22)).normalized(), 94.0, 0.42, dt)
	var drop_at := 1050.0 if g.skill > 0.4 else 900.0
	if dist < drop_at and f.position.y < 40.0:
		send_fish(f.position, lead.normalized().rotated(Vector3.UP, randf_range(-0.045, 0.045)))
		Snd.at("splash", f.position, g.cam, 0.0)
		q.act = "out"
		q.way = lead.normalized().rotated(Vector3.UP, [-1.1, 1.1].pick_random())
		q["gone"] = q.t + 9.0


## High in, then nearly straight down.
func _dive(q: Dictionary, f: Foe, it: Foe, dt: float) -> void:
	if q.act == "out":
		_fly(f, ((q.way as Vector3) + Vector3.UP * (0.02 if f.position.y > 60.0 else 0.5)).normalized(), 190.0, 1.5, dt)
		return
	var off := it.position - f.position
	var flat := Vector3(off.x, 0, off.z)
	if q.act == "in":
		_fly(f, (flat.normalized() + Vector3.UP * clampf((1250.0 - f.position.y) / 900.0, -0.2, 0.2)).normalized(), 135.0, 0.5, dt)
		if flat.length() < 620.0:
			q.act = "down"
			Snd.at("whistle_dive", f.position, g.cam, 3.0)
		return
	var lead := off + it.vel * (off.length() / 185.0)
	_fly(f, lead.normalized(), 178.0, 1.25, dt)
	if f.position.y < 430.0:
		var secs := f.position.y / 190.0
		var miss := lerpf(38.0, 20.0, g.skill)
		var at := it.position + it.vel * secs + Vector3(randfn(0, miss), 0, randfn(0, miss)) + it.ahead() * randfn(0, miss * 1.6)
		bombs.append([f.position, (at - f.position) / secs + Vector3.UP * 0.5 * Craft.G * secs])
		q.act = "out"
		q.way = Vector3(f.ahead().x, 0, f.ahead().z).normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9))
		q["gone"] = q.t + 11.0


## Fifty knots, zigzag, two torpedoes, and away.
func _dash(q: Dictionary, f: Foe, it: Foe, dt: float) -> void:
	var a := Vector3(f.ahead().x, 0, f.ahead().z).normalized()
	var to := q.way as Vector3
	if q.act == "in":
		var off := it.position - f.position
		off.y = 0.0
		var lead := (off + it.vel * (off.length() / 40.0))
		to = lead.normalized().rotated(Vector3.UP, 0.42 * sin(q.t * 0.9) * smoothstep(700.0, 1500.0, off.length()))
		if off.length() < 760.0 and a.angle_to(lead.normalized()) < 0.35:
			var hit := (off + it.vel * (off.length() / FAST)).normalized()
			for s: float in [-0.05, 0.05]:
				send_fish(f.position + a * 16.0, hit.rotated(Vector3.UP, s + randf_range(-0.02, 0.02)))
			Snd.at("splash", f.position, g.cam, 0.0)
			q.act = "out"
			q.t = 0.0
			q.way = -hit.rotated(Vector3.UP, randf_range(-0.7, 0.7))
	elif q.t > 26.0 and int(q.shots) > 0:
		q.shots = int(q.shots) - 1
		q.act = "in"
	elif q.t > 40.0:
		f.fled = true
	for k in 4:
		var p := f.position + to * 190.0
		if World.land(p.x, p.z) > -5.0:
			to = to.rotated(Vector3.UP, 0.7)
	a = a.rotated(Vector3.UP, clampf(a.signed_angle_to(to, Vector3.UP), -0.55 * dt, 0.55 * dt)).normalized()
	f.speed = move_toward(f.speed, 33.0, 9.0 * dt)
	f.vel = a * f.speed
	f.position += f.vel * dt
	f.twirl += dt
	f.position.y = 0.5 + 0.5 * sin(f.twirl * 5.0 + f.pace)
	f.frame = Basis.looking_at((a + Vector3.UP * (0.07 + 0.03 * sin(f.twirl * 5.0 + f.pace))).normalized(), Vector3.UP)
	f.att = f.frame
	if fmod(f.twirl, 0.10) < dt:
		g.fx.puff(f.position - a * 15.0 + Vector3.UP * 0.6, -a * 6.0 + Vector3.UP * 5.0, 2.2, 7.0, 1.5, Color(0.94, 0.98, 1.0), 4, -4.0, 0.8)


# ---------------------------------------------------------------- torpedoes, bombs

func send_fish(at: Vector3, dir: Vector3) -> void:
	dir.y = 0.0
	fish.append([Vector3(at.x, 0, at.z) + dir.normalized() * 20.0, dir.normalized(), 60.0, 1])
	_once("a26")


func _bang_under(at: Vector3) -> void:
	at.y = 1.0
	g.fx.splash(at, 46.0)
	column(at, 34.0, Color.WHITE)
	g.fx.boom(at + Vector3.UP * 3.0, 18.0)
	g.bang(at, 1.3)


func _fish(dt: float, puff: bool) -> void:
	var all := targets() if not fish.is_empty() else ([] as Array[Foe])
	for i in range(fish.size() - 1, -1, -1):
		var q: Array = fish[i]
		q[0] += (q[1] as Vector3) * FAST * dt
		q[2] -= dt
		var at: Vector3 = q[0]
		if puff:
			g.fx.puff(at + Vector3.UP * 0.5, Vector3.ZERO, 1.1, 3.4, 6.0, Color(0.95, 0.99, 1.0), 4, 0.0, 0.3)
		var gone: bool = q[2] <= 0.0 or World.land(at.x, at.z) > -2.0
		for f in all:
			var off: Vector3 = f.frame.inverse() * (at - f.position)
			var big := f.foot.size * 0.5
			if absf(off.x) < big.x + 1.0 and absf(off.z) < big.z:
				_bang_under(at)
				if f == g.ship.foe:
					g.ship.hit(13.0, at, "fish")
				else:
					g.harm(f, 215.0, at, false)
					g.say_feed("%s IS HIT" % named[ships.find(f)], Pix.RED)
				gone = true
				break
		if gone:
			fish.remove_at(i)


func _bombs(dt: float) -> void:
	for i in range(bombs.size() - 1, -1, -1):
		var b: Array = bombs[i]
		var a: Vector3 = b[0]
		b[1] = (b[1] as Vector3) + Vector3.DOWN * Craft.G * dt
		b[0] = a + (b[1] as Vector3) * dt
		var at: Vector3 = b[0]
		g.fx.puff(at, Vector3.ZERO, 1.2, 1.2, 0.09, Color(0.12, 0.12, 0.14), 0)
		var gone := at.y < 0.5
		for f in targets():
			if f.position.distance_squared_to(at) < 40000.0:
				var hit: Variant = f.struck(a, at)
				if hit != null:
					gone = true
					g.fx.boom(hit, 24.0)
					g.fx.light(hit, 160.0, 0.5)
					g.bang(hit, 1.3)
					if f == g.ship.foe:
						g.ship.hit(8.0, hit, "bomb")
					else:
						g.harm(f, 150.0, hit, false)
					break
		if gone:
			if at.y < 0.5:
				column(at, 40.0, Color.WHITE)
				Snd.at("splash", at, g.cam, 4.0)
				g.bang(at, 0.7)
			bombs.remove_at(i)


# ---------------------------------------------------------------- the big shells

## In which direction a big shell has to leave to come down there. (As Post.shot_at, for something that flies in a higher arc.)
static func shot_at(from_at: Vector3, to: Vector3) -> Vector3:
	var secs := secs_to(from_at.distance_to(to))
	for n in 6:
		secs = from_at.distance_to(to + Vector3.UP * 0.5 * FALL * secs * secs) / BIG_FAST
	return (to + Vector3.UP * 0.5 * FALL * secs * secs - from_at).normalized()


## How long a big shell needs for so many metres.
static func secs_to(far: float) -> float:
	return far / (BIG_FAST * cos(0.5 * asin(minf(FALL * far / (BIG_FAST * BIG_FAST), 1.0))))


## A pillar of water as high as a mast, in the colour of whoever fired.
func column(at: Vector3, high: float, dye: Color) -> void:
	at.y = 0.5
	var pale := dye.lerp(Color.WHITE, 0.10)
	g.fx.puff(at, Vector3.ZERO, high * 0.22, high * 0.8, 0.9, Color(0.92, 0.97, 1.0), 2)
	for i in 18:                                      # (a puff goes to speed / drag and sinks at `rise` meanwhile: up within a second, it stands, and falls apart)
		var k := i / 17.0
		var up := high * lerpf(0.10, 1.0, k)
		g.fx.puff(at, Vector3(randf_range(-1, 1), up * 2.4, randf_range(-1, 1)), high * lerpf(0.19, 0.07, k), high * lerpf(0.26, 0.15, k), randf_range(2.0, 3.1), pale if i % 4 else Color(0.96, 0.99, 1.0), 4, up * -0.28, 1.6)
	for i in 9:
		var a := randf() * TAU
		g.fx.puff(at, Vector3(cos(a), 0.55, sin(a)) * high * randf_range(0.5, 0.9), high * 0.09, high * 0.20, randf_range(1.0, 1.7), pale.lerp(Color.WHITE, 0.5), 4, high * -0.20, 1.5)


## whose: 0 ours, 1 theirs. by: the Rival, or null for our own ship.
func fire(at: Vector3, vel: Vector3, dmg: float, whose: int, dye: Color, by: Rival = null) -> Array:
	var s := [at, vel, 2, 20.0, whose == 1, 1.0, dmg, whose, dye, by]
	rounds.append(s)
	return s


func _rounds(dt: float) -> void:
	var keep := []
	for s: Array in rounds:
		var a: Vector3 = s[0]
		s[1] = (s[1] as Vector3) + Vector3.DOWN * FALL * dt
		var b: Vector3 = a + (s[1] as Vector3) * dt
		s[0] = b
		s[3] -= dt
		if float(s[3]) <= 0.0 or _lands(s, a, b):
			continue
		keep.append(s)
	rounds = keep


## What a shell of ours that comes from there is worth on this ship. The one place that says so. (from: how it flies.)
func _worth(_f: Foe, _from: Vector3) -> float:
	return 1.0


func _lands(s: Array, a: Vector3, b: Vector3) -> bool:
	if b.y > 70.0 and a.y > 70.0:
		return false
	var ours: bool = s[7] == 0
	var could: Array[Foe] = g.foes.duplicate() if ours else targets()
	for f in could:
		if not f.alive() or (ours and (f.side == 0 or f.kind != "sea")) or f.position.distance_squared_to(b) > 90000.0:
			continue
		var q: Variant = f.struck(a, b)
		if q == null:
			continue
		g.fx.boom(q, 20.0 if s[6] > 60.0 else 11.0)
		g.fx.light(q, 170.0, 0.45)
		g.bang(q, 1.3 if s[6] > 60.0 else 0.8)
		g.fx.debris(q, 7, 40.0, 1.6, Color(0.30, 0.30, 0.34))
		if f == g.ship.foe:
			g.ship.hit(float(s[6]) * 0.034, q, "shell", (s[1] as Vector3).normalized())
			if s[9]:
				(s[9] as Rival).saw(0.0)
		elif ours:
			g.landed += 1
			g.harm(f, float(s[6]) * _worth(f, s[1]), q, true)
			if f.type == "behemoth":                  # (300 metres of steel don't blink)
				f.blink = 0.0
			g.ship.saw_hit(s, f, q)
		else:
			g.harm(f, float(s[6]) * 0.6, q, false)
		return true
	var y := World.floor_y(b.x, b.z)
	if b.y > y:
		return false
	var at := Vector3(b.x, y, b.z)
	if World.wet(at.x, at.z):
		column(at, clampf(float(s[6]) * 0.65, 20.0, 72.0), s[8])
		Snd.at("splash", at, g.cam, 5.0)
	else:
		g.fx.boom(at + Vector3.UP * 2.0, 16.0)
		g.bang(at, 1.0)
	if ours:
		var near_one := false
		for f in g.foes.duplicate():
			if f.side == 1 and f.alive() and f.kind == "sea":
				var gap: float = f.gap_to(at)
				if f.type == "stinger" and gap < 34.0:
					g.harm(f, 60.0 * (1.0 - gap / 50.0), at, true)
				elif gap < 20.0:
					near_one = true
					g.harm(f, float(s[6]) * 0.22 * _worth(f, s[1]), at, true)
		g.convoy.subs.shaken(at, 60.0)
		g.ship.saw_splash(s, at, near_one)
	elif s[9]:
		(s[9] as Rival).saw(at.distance_to(g.ship.foe.position))
	return true


# ---------------------------------------------------------------- smoke

func lay(at: Vector3) -> void:
	screens.append([at, 0.0, randf() * 9.0])


func _smoke(dt: float) -> void:
	for i in range(screens.size() - 1, -1, -1):
		var q: Array = screens[i]
		q[1] += dt
		q[0] += Vector3(1.6, 0, 1.0) * dt
		q[2] -= dt
		if q[1] > SCREEN_S:
			screens.remove_at(i)
		elif q[2] <= 0.0:
			q[2] = randf_range(0.8, 1.5)
			var k := smoothstep(0.0, 7.0, float(q[1]))
			g.fx.puff((q[0] as Vector3) + Vector3(randf_range(-40, 40), randf_range(6, 34), randf_range(-40, 40)) * k, Vector3(1.6, 0.6, 1.0), 12.0 + 18.0 * k, 34.0 + 22.0 * k, 5.5, Color(0.86, 0.87, 0.90), 0, 0.6, 0.2)


## Is there smoke between these two places?
func hidden(a: Vector3, b: Vector3) -> bool:
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	for s: Array in screens:
		if float(s[1]) > 2.0:
			var o := Vector2((s[0] as Vector3).x, (s[0] as Vector3).z)
			if Geometry2D.get_closest_point_to_segment(o, p, q).distance_to(o) < SCREEN:
				return true
	return false


## A torpedo that will pass close to our ship: [where it is, seconds until then], the most urgent one. Nothing: [].
func danger() -> Array:
	var best := []
	var me: Foe = g.ship.foe
	if not g.ship.afloat():
		return best
	for q: Array in fish:
		if q[3] != 1:
			continue
		var off: Vector3 = (q[0] as Vector3) - me.position
		var v: Vector3 = (q[1] as Vector3) * FAST - me.vel
		var t := -off.dot(v) / maxf(v.length_squared(), 1.0)
		if t > 0.0 and t < 40.0 and (off + v * t).length() < 190.0 and (best.is_empty() or t < best[1]):
			best = [q[0], t]
	return best


# ---------------------------------------------------------------- how it went

func report(won_it: bool) -> Dictionary:
	var there := many("through") + (many("") if won_it else many("") / 2)
	return {"won": won_it, "of": ships.size(), "ships": there, "convoy": true, "auk": g.ship.hull / 100.0, "sunk": last_word == "sunk"}
