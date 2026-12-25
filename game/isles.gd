class_name Isles
extends RefCounted
## THE ISLAND WAR, its rules and nothing else: who holds which island, what an order wins or costs, and what the enemy does next. It draws
## nothing and flies nothing. Everything it knows is in `d`, a dictionary that can be saved, or sent to somebody else, as it is (main.gd
## keeps it in the save as "isles"). Chance comes from the war's own seed and the day, so the same orders always lead to the same war.
## What an order looks like from the cockpit: orders.gd. Landings and invasions: beach.gd. The map on the screen: warmap.gd.

const OURS := 0                   # (the same numbers as Foe.side)
const THEIRS := 1
const MANY := 8                   # islands in a war
const FACTORIES := 3
const FAR := 15500.0              # no link between two islands is longer than this (metres)
const HOME := "field"

## What the level places of data/sites.json ("grounds") are called on the map, and which land they lie in.
const NAMES := {
	"field": ["HAVEN", "islands"], "airbase": ["GREYBACK", "islands"], "airstrip": ["LOW KEY", "islands"],
	"salt pan": ["SALT PAN", "desert"], "east cape": ["EAST CAPE", "desert"], "north shore": ["DRY SHORE", "desert"], "dune_field": ["DUNE STRIP", "desert"],
	"north cape": ["NORTH CAPE", "north"], "seal island": ["SEAL ISLAND", "north"], "west shore": ["COLD SHORE", "north"], "ice_field": ["ICE STRIP", "north"],
	"black shore": ["BLACK SHORE", "jungle"], "south island": ["SOUTH ISLAND", "jungle"], "long beach": ["LONG BEACH", "jungle"], "green_field": ["JUNGLE STRIP", "jungle"],
}

## The orders there are. name: on the map. text: what it means, for the player. The first three take an island, "raid" only burns its factory.
const PLANS := {
	"blind": {"name": "BLIND THEM FIRST", "text": "Radar masts first: without them the launchers can't see. Then the flak. Their fighters keep coming, but the runway stays whole, and it's ours the same day."},
	"cut": {"name": "CUT THE RUNWAY", "text": "Bombs on the runway first, and no more fighters take off. Then the flak. But a runway in pieces is no use to us either: it takes two days to repair."},
	"low": {"name": "UNDER THE RADAR", "text": "In from the sea, below 200 meters, alone. The launchers can't see you down there, and their fighters wake up late. The flak sees you very well."},
	"raid": {"name": "BURN THE FACTORY", "text": "Bomb the factory and get out. The island stays theirs, but they attack less often. Take the island with its factory whole, and it works for us instead."},
	"sea": {"name": "MEET THEM AT SEA", "text": "You are in the air when they come, and catch their landing ships far out. More time, but no flak of ours to help."},
	"beach": {"name": "HOLD THE BEACH", "text": "From the island's own runway, with its flak guns beside you. They are close when you take off."},
	"wait": {"name": "WAIT A DAY", "text": "Nobody flies. Runways get repaired and our guns dig in. The enemy doesn't wait."},
}

static var _spots := {}           # site -> where it lies, in metres from Haven, the short way round the world

var d := {}


func _init(from := {}) -> void:
	d = from


# ---------------------------------------------------------------- a new war

## no: which war this is for the player, from 1 on; they get a little harder.
static func fresh(no: int, luck: int) -> Isles:
	var r := RandomNumberGenerator.new()
	r.seed = luck
	var w := Isles.new({"no": no, "seed": luck, "day": 1, "anger": 0.0, "raid": -1, "force": 0, "isles": [], "links": [], "over": "", "flown": 0, "taken": 0, "lost": 0, "held": 0})
	var others := NAMES.keys()
	others.erase(HOME)
	for n in 4000:
		for i in range(others.size() - 1, 0, -1):     # (a shuffle that belongs to the seed)
			var k := r.randi() % (i + 1)
			var was: String = others[i]
			others[i] = others[k]
			others[k] = was
		var pick := [HOME] + others.slice(0, MANY - 1)
		var links := _links_of(pick)
		if links.is_empty():
			continue
		w.d.links = links
		w.d.isles = pick.map(func(s: String) -> Dictionary: return {"site": s, "own": THEIRS, "guns": 0.5, "strip": 1.0, "works": 0, "head": false})
		var deep := w._deep()
		var near: int = deep.count(1)
		if deep.max() >= 3 and near >= 2 and near <= 3:
			w._arm(deep, r)
			return w
	push_error("no war fits on this map")
	return w


## Which of these places lie next to each other: two do if no third one lies between them. Empty: they don't all hang together.
static func _links_of(pick: Array) -> Array:
	var out := []
	for i in pick.size():
		for j in range(i + 1, pick.size()):
			var a := spot(pick[i])
			var b := spot(pick[j])
			var mid := (a + b) * 0.5
			var free := a.distance_to(b) <= FAR
			for k in pick.size():
				free = free and (k == i or k == j or spot(pick[k]).distance_to(mid) >= a.distance_to(b) * 0.5)
			if free:
				out.append([i, j])
	var seen := {0: true}
	for n in pick.size():
		for l: Array in out:
			if seen.has(l[0]) or seen.has(l[1]):
				seen[l[0]] = true
				seen[l[1]] = true
	return out if seen.size() == pick.size() else []


## Haven is ours. The further away, the stronger they are; the last one is their headquarters.
func _arm(deep: Array, r: RandomNumberGenerator) -> void:
	var last := 0
	for i in range(1, d.isles.size()):
		var q: Dictionary = d.isles[i]
		q.guns = clampf(0.16 + 0.13 * int(deep[i]) + r.randf() * 0.10 + 0.05 * (int(d.no) - 1), 0.2, 0.9)
		if deep[i] > deep[last] or (deep[i] == deep[last] and _out(i) > _out(last)):
			last = i
	d.isles[0].own = OURS
	d.isles[0].guns = 0.7
	d.isles[last].head = true
	d.isles[last].guns = 1.0
	var can := range(1, d.isles.size()).filter(func(i: int) -> bool: return i != last)
	can.sort_custom(func(a: int, b: int) -> bool: return deep[a] * 100000.0 + _out(a) > deep[b] * 100000.0 + _out(b))
	var some: Array = can.slice(0, FACTORIES + 1)     # (not all of them right at the far end)
	some.remove_at(r.randi() % some.size())
	for i: int in some:
		d.isles[i].works = 1


## How many steps each island is away from Haven.
func _deep() -> Array:
	var out := []
	for i in d.isles.size():
		out.append(0 if i == 0 else 99)
	for n in d.isles.size():
		for l: Array in d.links:
			var a := int(l[0])
			var b := int(l[1])
			out[b] = mini(out[b], out[a] + 1)
			out[a] = mini(out[a], out[b] + 1)
	return out


func _out(i: int) -> float:
	return place(i).length()


# ---------------------------------------------------------------- questions

## Where a place lies, in metres east and south of Haven. (The world repeats: this is its nearest copy.)
static func spot(site: String) -> Vector2:
	if _spots.is_empty():
		var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sites.json"))
		var h: Array = s.field
		for q: Dictionary in s.grounds:
			var k: String = HOME if q.name == "Haven" else q.name
			_spots[k] = Vector2(fposmod(float(q.x) - float(h[0]) + 16384.0, 32768.0) - 16384.0, fposmod(float(q.z) - float(h[1]) + 16384.0, 32768.0) - 16384.0)
	return _spots[site]


func place(i: int) -> Vector2:
	return spot(d.isles[i].site)


func title(i: int) -> String:
	return NAMES[d.isles[i].site][0]


## "islands", "desert", "north" or "jungle".
func area(i: int) -> String:
	return NAMES[d.isles[i].site][1]


func ours(i: int) -> bool:
	return int(d.isles[i].own) == OURS


func count(who: int) -> int:
	var n := 0
	for q: Dictionary in d.isles:
		n += int(int(q.own) == who)
	return n


## Factories that still work, on their islands or ours.
func factories(who: int) -> int:
	var n := 0
	for q: Dictionary in d.isles:
		n += int(int(q.own) == who and int(q.works) == 1)
	return n


func beside(i: int) -> Array[int]:
	var out: Array[int] = []
	for l: Array in d.links:
		if int(l[0]) == i:
			out.append(int(l[1]))
		elif int(l[1]) == i:
			out.append(int(l[0]))
	return out


## Next to somebody else's island?
func front(i: int) -> bool:
	for k in beside(i):
		if ours(k) != ours(i):
			return true
	return false


## Nobody of its own side beside it. (The last one a side has is not cut off: it is all there is.)
func cut_off(i: int) -> bool:
	for k in beside(i):
		if ours(k) == ours(i):
			return false
	return count(int(d.isles[i].own)) > 1


## The runway can be used.
func strip_ok(i: int) -> bool:
	return float(d.isles[i].strip) >= 1.0


func over() -> bool:
	return str(d.over) != ""


## What can be done with this island today, best first. Empty: nothing, it is out of reach.
func plans(i: int) -> Array[String]:
	var out: Array[String] = []
	if over():
		return out
	if ours(i):
		out.assign(["sea", "beach"] if int(d.raid) == i else ["wait"])
	elif front(i):
		out.assign(["blind", "cut", "low"])
		if int(d.isles[i].works) == 1:
			out.append("raid")
	return out


## Where we start from for this one: the nearest of our islands beside it, if there is one with a runway that can be used.
func base_for(i: int) -> int:
	if ours(i):
		return i
	var best := -1
	var far := 1e9
	for k in beside(i):
		if ours(k):
			var far_k := place(k).distance_to(place(i)) + (0.0 if strip_ok(k) else 1e6)
			if far_k < far:
				far = far_k
				best = k
	return best


## Where to land afterwards: the nearest island of ours whose runway can be used, or -1.
func haven_for(i: int) -> int:
	var best := -1
	for k in d.isles.size():
		if ours(k) and strip_ok(k) and (best < 0 or place(k).distance_to(place(i)) < place(best).distance_to(place(i))):
			best = k
	return best


## The chance that command holds an island without the player.
func alone(i: int) -> float:
	var q: Dictionary = d.isles[i]
	return clampf(0.20 + 0.55 * float(q.guns) + (0.10 if strip_ok(i) else 0.0) - 0.06 * (int(d.force) - 3), 0.10, 0.85)


# ---------------------------------------------------------------- a day of the war

## An order has been carried out. order: {"at": island, "plan": one of PLANS}. res: how it went, from beach.gd (nothing for "wait"):
##   won; ships: how many of ours are ashore; planes: how many cargo planes came through; guns: the share of its flak and launchers that is
##   gone; works: the factory is gone; cut: its runway is gone.
## Returns what to tell the player, one line for each thing: [text, "good" / "bad" / "plain"].
func after(order: Dictionary, res: Dictionary) -> Array:
	var says := []
	var i := int(order.at)
	var q: Dictionary = d.isles[i]
	var plan: String = order.plan
	var won: bool = res.get("won", false)
	var share: float = clampf(res.get("guns", 0.0), 0.0, 1.0)
	if plan != "wait":
		d.flown = int(d.flown) + 1
	if res.get("cut", false):
		q.strip = 0.0
	if res.get("works", false) and int(q.works) == 1:
		q.works = 2
		if not (won and plan in ["blind", "cut", "low"]):
			says.append(["THE FACTORY ON %s IS GONE" % title(i), "good"])
	match plan:
		"blind", "cut", "low":
			if won:
				q.own = OURS
				q.guns = clampf(0.22 + 0.12 * int(res.get("ships", 1)) + 0.06 * int(res.get("planes", 0)), 0.2, 0.8)
				q.head = false
				d.taken = int(d.taken) + 1
				says.append(["%s IS OURS" % title(i), "good"])
				if int(q.works) == 1:
					says.append(["ITS FACTORY WORKS FOR US NOW", "good"])
				if not strip_ok(i):
					says.append(["ITS RUNWAY NEEDS TWO DAYS", "plain"])
			else:
				q.guns = maxf(float(q.guns) - 0.55 * share, 0.12)
				says.append(["%s HELD OUT" % title(i), "bad"])
				if share > 0.25:
					says.append(["BUT IT HAS FEWER GUNS NOW", "plain"])
		"raid":
			q.guns = maxf(float(q.guns) - 0.45 * share, 0.12)
			if not won:
				says.append(["THE FACTORY STILL STANDS", "bad"])
		"sea", "beach":
			d.raid = -1
			if won:
				d.held = int(d.held) + 1
				q.guns = maxf(float(q.guns) - 0.08, 0.2)
				says.append(["%s HOLDS" % title(i), "good"])
				if res.get("cut", false):
					says.append(["BUT ITS RUNWAY IS HIT: TWO DAYS", "bad"])
			else:
				_falls(i, says)
	_night(says)
	return says


## The enemy takes one of ours.
func _falls(i: int, says: Array) -> void:
	var q: Dictionary = d.isles[i]
	q.own = THEIRS
	q.guns = 0.35
	d.lost = int(d.lost) + 1
	says.append(["WE LOST %s. THEY USE OUR RUNWAY NOW" % title(i) if strip_ok(i) else "WE LOST %s" % title(i), "bad"])


## What happens while nobody of us flies.
func _night(says: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(d.seed), int(d.day), int(d.flown)])
	var k := int(d.raid)
	if k >= 0 and count(THEIRS) > 0:                  # they came, and we were somewhere else
		d.raid = -1
		if r.randf() < alone(k):
			d.held = int(d.held) + 1
			d.isles[k].guns = maxf(float(d.isles[k].guns) - 0.15, 0.2)
			says.append(["COMMAND HELD %s WITHOUT YOU" % title(k), "good"])
		else:
			_falls(k, says)
	for i in d.isles.size():
		_dig_in(i, says)
	d.day = int(d.day) + 1
	if count(THEIRS) == 0:
		d.over = "won"
	elif count(OURS) == 0:
		d.over = "lost"
	if over():
		d.raid = -1
		return
	d.anger = float(d.anger) + (0.18 + 0.12 * factories(THEIRS) + 0.02 * (int(d.no) - 1)) * (1.0 if count(OURS) > 1 else 0.6)      # (with their back to the wall a player gets some air)
	if float(d.anger) >= 1.0:
		_gather(r, says)


## One more day on an island: guns, runway.
func _dig_in(i: int, says: Array) -> void:
	var q: Dictionary = d.isles[i]
	var mine := ours(i)
	var guns := float(q.guns)
	if float(q.strip) < 1.0:
		q.strip = minf(float(q.strip) + 0.5, 1.0)
		if mine and strip_ok(i):
			says.append(["THE RUNWAY ON %s IS READY" % title(i), "good"])
	if cut_off(i):                                    # nothing gets through to it any more
		var least := minf(guns, 0.2)
		q.guns = maxf(guns - (0.07 if mine else 0.14), least)
		if not mine and guns > 0.2 and guns - 0.14 <= 0.2:
			says.append(["%s IS CUT OFF AND RUNNING DRY" % title(i), "good"])
		return
	var most := 1.0 if mine or q.head else 0.75
	if guns < most:
		q.guns = minf(guns + (0.10 + 0.03 * factories(OURS) if mine else 0.02 + 0.01 * factories(THEIRS)), most)


## They get ships together for one of our islands beside theirs, the weaker the likelier. The player gets a day's warning.
func _gather(r: RandomNumberGenerator, says: Array) -> void:
	var can := []
	var sum := 0.0
	for i in d.isles.size():
		if ours(i) and front(i):
			sum += 1.25 - float(d.isles[i].guns)
			can.append([i, sum])
	if can.is_empty():
		return
	var at := r.randf() * sum
	var i: int = can.back()[0]
	for c: Array in can:
		if at <= float(c[1]):
			i = c[0]
			break
	d.anger = float(d.anger) - 1.0
	d.raid = i
	d.force = clampi(3 + int(int(d.day) / 6.0) + (int(d.no) - 1), 3, 6)
	says.append(["ENEMY SHIPS ARE GATHERING OFF %s" % title(i), "bad"])
