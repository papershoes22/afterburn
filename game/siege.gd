class_name Siege
extends Node3D
## Free Fire: somebody holds the town, and he comes in waves. Each wave draws a theme from a shuffled deck, from the third on two of them
## mixed, buys what fits out of a purse that grows, and puts it into streets, on roofs and into the sky; sometimes more arrive later, from
## another side. When the last one is gone the player is asked (Stage.siege_asks): the next wave, just bombs, or home.
## It works round any town: start(middle). In a town with a plan robots keep to its streets, round a camp they find their own way between the houses.


## cost: what one costs. pack: they come in groups of so many. where: "street", "roof", "air", "yard" (an open place). name: for the list.
const UNITS := {
	"marcher": {"cost": 0.5, "pack": 6, "where": "street", "name": "ROBOTS"},
	"crawler": {"cost": 2.2, "where": "street", "name": "CRAWLERS"},
	"panzer": {"cost": 3.0, "where": "street", "name": "TANKS"},
	"gun_truck": {"cost": 2.0, "where": "street", "name": "GUN TRUCKS"},
	"lorry": {"cost": 0.7, "where": "street", "name": "TRUCKS"},
	"tanker": {"cost": 0.9, "where": "street", "name": "FUEL TRUCKS"},
	"strider": {"cost": 8.0, "where": "street", "name": "STRIDERS"},
	"hive": {"cost": 9.0, "where": "yard", "name": "HIVES"},
	"roof_gun": {"cost": 1.7, "where": "roof", "name": "ROOF GUNS"},
	"roof_sam": {"cost": 2.6, "where": "roof", "name": "LAUNCHERS"},
	"heli": {"cost": 3.6, "where": "air", "name": "HELICOPTERS"},
	"viper": {"cost": 2.6, "where": "air", "name": "FIGHTERS"},
	"hornet": {"cost": 3.6, "where": "air", "name": "FIGHTERS"},
	"colossus": {"cost": 26.0, "where": "street", "name": "COLOSSUS"},
}
## from: not before this wave. mix: how often each is bought. first: at least one of these. jets: not for bombers and planes without a gun, which can't chase anybody;
## sky: nor for the gunship.
const THEMES := [
	{"name": "MACHINES IN THE STREETS", "from": 1, "mix": {"marcher": 5, "crawler": 3}},
	{"name": "ARMORED COLUMN", "from": 1, "mix": {"panzer": 4, "lorry": 3, "tanker": 2, "gun_truck": 2}},
	{"name": "GUNS ON THE ROOFS", "from": 1, "mix": {"roof_gun": 5, "roof_sam": 1, "marcher": 2}},
	{"name": "HELICOPTERS", "from": 2, "mix": {"heli": 5, "gun_truck": 2, "marcher": 1}, "first": "heli", "jets": true},
	{"name": "FIGHTER SWEEP", "from": 2, "mix": {"viper": 4, "hornet": 2}, "jets": true, "sky": true},
	{"name": "MISSILE BATTERIES", "from": 3, "mix": {"roof_sam": 3, "gun_truck": 3, "roof_gun": 1}},
	{"name": "THE HIVES", "from": 3, "mix": {"hive": 1, "marcher": 4, "crawler": 2}, "first": "hive"},
	{"name": "STRIDERS", "from": 4, "mix": {"strider": 2, "marcher": 3, "crawler": 1}, "first": "strider"},
	{"name": "COLOSSUS", "from": 6, "mix": {"marcher": 3, "heli": 1, "crawler": 2}, "first": "colossus"},
]
## Where a gun can stand: how far below the top of its box each building's roof lies, and, where only a part of it is flat, on which spot.
const ROOFS := {
	"c_flats": [0.0], "c_flats2": [0.0], "c_flats3": [0.0], "c_office": [0.0], "c_garage": [0.0], "c_shops": [0.0], "c_office2": [0.0],
	"d_home": [5.6, Vector2(4.4, 1.6)], "d_row": [0.6, Vector2(-3.4, -1.5)], "d_wind": [11.4, Vector2(-3.2, 3.4)], "d_palace": [14.0, Vector2(14.6, -6.0)],
	"n_row": [3.0], "n_block": [2.1], "j_block": [2.0], "j_flats": [2.0],
}
const PURSE := Vector3(11.0, 5.0, 76.0)     # the first wave, more for each one after it, and no more than this
const GUNSHIP := 1.6              # ... and so much more for the AC-130, which never has to turn round
const LESS := 0.8                 # ... and less for whoever has to turn round for every pass
const MOST := 66                  # so many at the same time
const WIDE := 620.0               # they come no further from the middle than this
const FIRST := 9.0                # seconds until the first wave
const HOLD := 11.0                # about so long a squad holds a crossing

var g: Game
var on := false
var resting := false              # the player only wants to bomb
var mid := Vector3.ZERO
var streets := true               # it has a plan with streets (tools/city.py, towns.py); if not, they find their own way
var wave := 0
var beaten := 0
var title := ""
var deck: Array = []
var later: Array = []             # [seconds, {type: how many}]: reinforcements
var wait := 0.0
var age := 0.0                    # of this wave
var state := "wait"               # wait, fight, beaten, asked, rest
var net: AStarGrid2D
var lo := Vector2.ZERO
var stands_on := {}               # Foe -> the building under it
var squads: Array = []            # those who march together: the legs of their way, each a list of corners
var called := {}                  # which radio lines he has heard


func _init(game: Game) -> void:
	g = game


func start(middle: Vector3) -> void:
	on = true
	mid = middle
	streets = not g.town.here.is_empty() and g.town.centre.distance_to(mid) < 700.0
	state = "wait"
	wait = FIRST
	g.machines.goal = mid
	g.machines.squad = 5
	g.machines.every = 32.0
	g.goal_text = "FREE FIRE"
	g.goal_of = "siege"
	if g.plane.has("gunship"):                        # it would circle in the middle of the clouds
		g.world.raise_clouds(1500.0)


## The next one, now.
func next() -> void:
	resting = false
	state = "wait"
	wait = 1.5


func rest() -> void:
	resting = true
	state = "rest"
	g.goal_text = "FREE FIRE"


func home() -> void:
	on = false
	g.goal_text = ""
	g.win()


func tick(dt: float) -> void:
	if not on or g.state in ["won", "lost", "demo"]:
		return
	_roofs()
	_rotors()
	age += dt
	match state:
		"wait":
			wait -= dt
			if wait <= 0.0 and g.state == "fly":
				_begin()
		"fight":
			for l: Array in later.duplicate():
				l[0] -= dt
				if float(l[0]) <= 0.0 or g.count("siege") <= 2:
					later.erase(l)
					_place(l[1], randf() * TAU)
					g.say_feed("REINFORCEMENTS", Pix.RED)
					_say("g5")
			if g.count("siege") == 0 and later.is_empty():
				_won()
		"beaten":
			wait -= dt
			if wait <= 0.0 and g.state == "fly" and not (g.strike.watching and g.strike.hit_age < 5.0) and g.rockets_at_me() == 0 and not g.pull_up:
				state = "asked"
				g.siege_asks.emit({"wave": wave, "razed": g.razed, "score": g.score, "tons": g.town.tons, "title": title})


# ---------------------------------------------------------------- a wave

func _begin() -> void:
	wave += 1
	age = 0.0
	state = "fight"
	g.wave = wave
	g.skill = clampf(0.10 + wave * 0.045, 0.0, 0.85)
	if wave > 1:
		g.heal(40.0)
		if wave % 3 == 1 and g.jets < 3:
			g.jets += 1
			g.say_feed("SPARE JET", Pix.GREEN)
	if wave % 3 == 1 and wave > 1:                    # time passes
		var days: Array = (g.data.get("days", ["afternoon", "sunset", "dawn", "noon"]) as Array).duplicate()
		days.erase(g.world.day)
		g.world.set_day(days.pick_random())
		g.world.raise_clouds(1500.0 if g.plane.has("gunship") else 1100.0)
		g.world.flash = 0.4
	var a := _draw()
	var purse := minf(PURSE.x + PURSE.y * (wave - 1), PURSE.z) * randf_range(0.9, 1.15) * (GUNSHIP if g.plane.has("gunship") else LESS)
	title = a.name
	var buy := {}
	if wave >= 3 and a.name != "COLOSSUS":
		var b := _draw()
		_shop(buy, a, purse * 0.62)
		_shop(buy, b, purse * 0.38)
		title = "%s, %s" % [a.name, b.name] if (str(a.name) + str(b.name)).length() < 34 else a.name
	else:
		_shop(buy, a, purse)
	if wave >= 3 and randf() < 0.45:                  # a part of them comes later
		var rest_of := {}
		for type: String in buy:
			var n := int(buy[type] * randf_range(0.25, 0.45))
			if n > 0:
				rest_of[type] = n
				buy[type] -= n
		if not rest_of.is_empty():
			later.append([randf_range(24.0, 45.0), rest_of])
	_place(buy, randf() * TAU)
	g.goal_text = title
	g.goal_of = "siege"
	g.banner = "WAVE %d" % wave
	g.banner_t = 3.0
	Snd.play("charge", -6.0, 0.7)
	if wave == 1:
		_say("g1")
	elif buy.has("colossus"):
		_say("g6")
	elif buy.has("heli"):
		_say("g3")
	elif buy.has("roof_sam") or buy.has("roof_gun"):
		_say("g4")
	else:
		_say("g2")


## A theme off the deck. Every one that is allowed comes up once before any comes again.
func _draw() -> Dictionary:
	for n in 2:
		for i in deck.size():
			var t: Dictionary = deck[i]
			if int(t.from) <= wave and not (t.has("jets") and _no_hunter()) and not (t.has("sky") and g.plane.has("gunship")):
				deck.remove_at(i)
				return t
		deck = THEMES.duplicate()
		deck.shuffle()
	return THEMES[0]


## A bomber, or a plane without a gun: it can't go after anything that flies.
func _no_hunter() -> bool:
	return g.big_plane() or g.plane.gun.has("none")


func _shop(buy: Dictionary, t: Dictionary, purse: float) -> void:
	if t.has("first"):
		buy[t.first] = int(buy.get(t.first, 0)) + 1
		purse -= float(UNITS[t.first].cost)
	var bag := []
	for type: String in t.mix:
		for i in int(t.mix[type]):
			bag.append(type)
	for n in 60:
		var type: String = bag.pick_random()
		var u: Dictionary = UNITS[type]
		var many: int = u.get("pack", 1)
		if float(u.cost) * many > purse + 1.0:
			if purse < 0.7:
				break
			continue
		if type in ["hive", "heli", "strider", "hornet"] and int(buy.get(type, 0)) >= (2 + wave / 4 if type != "heli" or not _no_hunter() else 1):
			continue
		buy[type] = int(buy.get(type, 0)) + many
		purse -= float(u.cost) * many


## Puts them there: a few groups, not one here and one there. from: the side they come from.
func _place(buy: Dictionary, from: float) -> void:
	var room := MOST
	for f in g.foes:
		if f.tag == "siege":
			room -= 1
	var total := 0
	for type: String in buy:
		total += int(buy[type])
	var nests: Array[Vector3] = []
	for i in clampi(1 + total / (12 if g.big_plane() else 7), 1, 3 if g.big_plane() else 5):      # (a bomber wants them close together)
		var p := _open_place(from + i * 2.1 + randf_range(-0.6, 0.6), randf_range(0.25, 0.9) * WIDE)
		if p != Vector3.INF:
			nests.append(p)
	if nests.is_empty():
		nests.append(mid)
	var used := []
	var first := squads.size()
	var places: Array[int] = []                       # how many of each squad have theirs already
	for i in nests.size():
		squads.append([])
		places.append(0)
	for type: String in buy:
		var u: Dictionary = UNITS[type]
		for i in int(buy[type]):
			if room <= 0:
				return
			room -= 1
			var which: int = (i / int(u.get("pack", 3))) % nests.size()
			var nest: Vector3 = nests[which]
			match u.where:
				"street":
					_to_the_street(type, nest, places[which], first + which)
					if type != "marcher" or i % int(u.pack) == int(u.pack) - 1:      # (a whole pack of robots stands where one tank does)
						places[which] += 1
				"yard": _hive(nest, i)
				"roof": _to_the_roof(type, nest, used)
				"air":
					var way := Vector3.FORWARD.rotated(Vector3.UP, from + i * 0.35)
					var at := mid + way * (1900.0 if type == "heli" else 2700.0)
					at.y = maxf(g.player.position.y * 0.6, 260.0) + i * 25.0 if type != "heli" else World.floor_y(at.x, at.z) + 170.0
					_mine(g.spawn(type, at, -way))


func _mine(f: Foe) -> Foe:
	f.tag = "siege"
	return f


## place: which one it has at a crossing: along the four streets, the first ones near the middle.
func _to_the_street(type: String, nest: Vector3, place: int, squad: int) -> void:
	var stands := Vector3.FORWARD.rotated(Vector3.UP, (place % 4) * PI * 0.5) * (11.0 + 13.0 * (place / 4))
	stands += stands.cross(Vector3.UP).normalized() * (3.2 if place % 8 < 4 else -3.2)
	if type == "marcher":
		stands += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 4.0
	var at := nest + stands
	if g.town.inside(at + Vector3.UP * 2.0) != null or World.land(at.x, at.z) < 1.0:
		at = nest
	g.machines.goal = mid
	var f := _mine(g.machines._walker(type, at))
	f.squad = squad
	f.aside = stands
	f.lane = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 3.2
	if not type in ["strider", "colossus"]:
		f.route.clear()                               # (it asks for its way when it starts)


## The next stretch of its way. A squad walks the same one, so it stays together; the last few of a wave gather in the middle.
func march_on(f: Foe) -> Array[Vector3]:
	if f.squad < 0 or f.squad >= squads.size():
		return g.machines._way(f.position, mid)
	var legs: Array = squads[f.squad]
	while legs.size() <= f.stretch:
		var to := _open_place(randf() * TAU, randf_range(0.05, 0.62) * WIDE) if g.count("siege") > 5 else _open_place(0.0, 0.0)
		legs.append(g.machines._way(f.position, to if to != Vector3.INF else mid))
	var out: Array[Vector3] = []
	for p: Vector3 in legs[f.stretch]:
		out.append(p + f.lane)
	if not out.is_empty():                            # and at the end to its own place
		var to := out[-1] - f.lane + f.aside
		if g.town.inside(to + Vector3.UP * 2.0) == null and World.land(to.x, to.z) > 1.0:
			out.append(to)
	f.stretch += 1
	if f.stretch > 1:                                 # they hold the crossing for a while before they go on
		f.halt = HOLD * (0.6 + 0.8 * fposmod(f.squad * 0.37 + f.stretch * 0.61, 1.0))
	return out


func _hive(nest: Vector3, i: int) -> void:
	var at := nest + Vector3(i * 46.0, 0, 0)
	at.y = World.floor_y(at.x, at.z) + 0.6
	for b in g.town.around(at, 26.0):                 # whatever stood there is under it now
		g.town.hurt(b, 9999.0, at, false)
	g.fx.boom(at + Vector3.UP * 8.0, 26.0)
	g.fx.dust(at, 40.0)
	var f := _mine(g.spawn("hive", at, Vector3.BACK))
	g.machines.hives[f] = randf_range(12.0, 22.0)


## A flat roof near that nest that still stands and has nobody on it.
func _to_the_roof(type: String, nest: Vector3, used: Array) -> void:
	var best: Town.Block = null
	var far := INF
	for q in g.town.blocks:
		if q.hp <= 0.0 or not ROOFS.has(q.kind) or q in used or q in stands_on.values() or q.top < q.tall - 0.5:
			continue
		var d := q.at.distance_to(nest) * randf_range(0.6, 1.6)
		if d < far:
			far = d
			best = q
	if best == null:                                  # no roof left: down in the street then
		_to_the_street("gun_truck", nest, used.size() + 4, squads.size() - 1)
		return
	used.append(best)
	var f := _mine(g.spawn(type, best.at + Vector3(0, best.top + 0.2, 0), Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)))
	var roof: Array = ROOFS[best.kind]
	var spot := Vector2(randf_range(-0.4, 0.4) * best.half.x, randf_range(-0.4, 0.4) * best.half.y)
	if roof.size() > 1:
		spot = (roof[1] as Vector2).rotated(-best.yaw)
	f.position = best.at + Vector3(spot.x, best.top - float(roof[0]) + (4.2 if best.kind == "c_office" and best.half.x < 24.0 else 0.2), spot.y)
	stands_on[f] = best


## Whose roof is gone, falls with it.
func _roofs() -> void:
	for f: Variant in stands_on.keys():
		if not is_instance_valid(f) or not (f as Foe).alive():
			stands_on.erase(f)
			continue
		var q: Town.Block = stands_on[f]
		var on_it: bool = q.hp > 0.0 and q.top >= (f as Foe).position.y - q.at.y - 5.0
		if on_it and q.rooms:                         # is there still a floor under his feet?
			on_it = q.rooms.solid(g.town._own(q, (f as Foe).position + Vector3.DOWN * (q.plan.cell.y * 0.7 + maxf((f as Foe).position.y - q.at.y - q.top, 0.0))))
		if not on_it:
			stands_on.erase(f)
			g.harm(f, 9999.0, (f as Foe).position)


## The nearest helicopter is the one we hear.
func _rotors() -> void:
	var near := INF
	for f in g.foes:
		if f.type == "heli":
			near = minf(near, f.position.distance_to(g.cam.position))
	Snd.loop("rotor", -5.0 - near / 75.0 if near < 1500.0 else -60.0, 1.0)


# ---------------------------------------------------------------- how it ends

func _won() -> void:
	beaten = wave
	state = "beaten"
	wait = 3.4
	g.slowmo = 0.7
	g.banner = "WAVE %d BEATEN" % wave
	g.banner_t = 3.2
	g.goal_text = "FREE FIRE"
	var worth := 250 * wave
	g.score += worth
	g.say_feed("WAVE %d BEATEN  +%d" % [wave, worth], Pix.GOLD)
	Snd.play("accept", 0.0)
	Snd.play("loaded", -2.0, 0.8)
	_say("g7" if wave % 3 == 1 else ("g8" if wave % 3 == 2 else "g9"))


## Each line once in a while, not every time.
func _say(id: String) -> void:
	if wave - int(called.get(id, -9)) >= 3:
		called[id] = wave
		g.say(id)


## Who is left, for the screen: [name, how many], the most first.
func who() -> Array:
	var n := {}
	for f in g.foes:
		if f.tag == "siege" and f.alive():
			var name_of: String = UNITS[f.type].name if UNITS.has(f.type) else f.t.title
			n[name_of] = int(n.get(name_of, 0)) + 1
	var out := []
	for k: String in n:
		out.append([k if int(n[k]) > 1 or k == "COLOSSUS" else k.trim_suffix("S"), n[k]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


# ---------------------------------------------------------------- finding room, and a way through a town without a plan

## Open ground about that far out in that direction: dry, level, no house on it.
func _open_place(way: float, out: float) -> Vector3:
	if streets:                                       # a crossing
		var ns: Array = g.town.here.ns
		var ew: Array = g.town.here.ew
		var want := mid + Vector3(cos(way), 0, sin(way)) * out
		var best := Vector3.INF
		var far := INF
		for e: float in ns:
			for s: float in ew:
				var p := Vector3(mid.x + e, 0, mid.z + s)
				var d := p.distance_to(Vector3(want.x, 0, want.z)) * randf_range(0.8, 1.3)
				if d < far and World.land(p.x, p.z) > 1.0:
					far = d
					best = p
		if best != Vector3.INF:
			best.y = World.floor_y(best.x, best.z)
		return best
	for n in 30:
		var a := way + randf_range(-0.2, 0.2) * n * 0.3
		var p := mid + Vector3(cos(a), 0, sin(a)) * (out * randf_range(0.5, 1.1))
		var y := World.floor_y(p.x, p.z)
		if y > 2.0 and g.town.around(p, 12.0).is_empty() and absf(World.floor_y(p.x + 12.0, p.z) - y) < 4.0 and World.solid_y(p.x, p.z) < y + 2.0:
			return Vector3(p.x, y, p.z)
	return Vector3.INF


## From here to there between the houses.
func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	const S := 14.0
	if net == null:
		var size := Vector2i.ONE * int(WIDE * 2.8 / S)
		lo = Vector2(mid.x, mid.z) - Vector2(size) * S * 0.5
		net = AStarGrid2D.new()
		net.region = Rect2i(Vector2i.ZERO, size)
		net.cell_size = Vector2(S, S)
		net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		net.update()
		for y in size.y:
			for x in size.x:
				if World.land(lo.x + x * S, lo.y + y * S) < 1.0:
					net.set_point_solid(Vector2i(x, y))
		for q in g.town.blocks:
			if q.kind == "c_trees" or q.kind == "c_bridge":
				continue
			var a := ((Vector2(q.at.x, q.at.z) - q.half - lo) / S).round()
			var b := ((Vector2(q.at.x, q.at.z) + q.half - lo) / S).round()
			net.fill_solid_region(Rect2i(Vector2i(a), Vector2i(b - a) + Vector2i.ONE).intersection(net.region))
	var cell := func(p: Vector3) -> Vector2i:
		var c := Vector2i(((Vector2(p.x, p.z) - lo) / S).round()).clamp(Vector2i.ZERO, net.region.size - Vector2i.ONE)
		for r in 5:                                   # he may stand where a house was
			for v in range(-r, r + 1):
				for u in range(-r, r + 1):
					var e := (c + Vector2i(u, v)).clamp(Vector2i.ZERO, net.region.size - Vector2i.ONE)
					if not net.is_point_solid(e):
						return e
		return c
	var out: Array[Vector3] = []
	var ids := net.get_id_path(cell.call(from), cell.call(to), true)
	for i in range(1, ids.size()):
		if i % 3 == 0 or i == ids.size() - 1:
			out.append(Vector3(lo.x + ids[i].x * S, 0, lo.y + ids[i].y * S))
	return out
