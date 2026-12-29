class_name Isles
extends RefCounted
## THE ISLAND WAR, its rules and nothing else: who holds which island, what an order wins or costs, and what the enemy does next. It draws
## nothing and flies nothing. Everything it knows is in `d`, a dictionary that can be saved, or sent to somebody else, as it is (main.gd
## keeps it in the save as "isles"). Chance comes from the war's own seed and the day, so the same orders always lead to the same war.
## What the islands make, send and build, and the rocket: supply.gd. What an order looks like from the cockpit: orders.gd. Landings and invasions: beach.gd. The map on the screen: warmap.gd.

const OURS := 0                   # (the same numbers as Foe.side)
const THEIRS := 1
const MANY := 8                   # islands in a war
## The weather: so many days out of a hundred in each land. What it does in the air: Veil.murk. DARK = how many of their attacks come at night.
const STORMS := 18
const FOGS := 15
const DARK := 0.3
## Air raids on one of our islands: from this day on, how likely each night, and how many bombers.
const RAIDS_FROM := 4
const RAIDS := 0.16
const BOMBERS := 4
const SKY_NAMES := {"clear": {"": "CLEAR"}, "storm": {"": "STORM", "desert": "SANDSTORM", "north": "SNOWSTORM", "jungle": "MONSOON"}, "fog": {"": "FOG", "desert": "DUST"}}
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
	"sea": {"name": "MEET THEM AT SEA", "text": "You are in the air when they come, and catch their landing ships far out. More time, but only your coast guns reach that far."},
	"beach": {"name": "HOLD THE BEACH", "text": "From the island's own runway, with everything you have built beside you. They are close when you take off."},
	"guns": {"name": "MAN THE GUNS", "text": "You sit at a gun yourself, and change whenever you like. If none of the big ones sees their beach, the crews pull one there."},
	"sat": {"name": "LAUNCH A SATELLITE", "text": "Fly the big rocket. For three days we see every gun they have and hear of their attacks a day earlier. Land the booster, and the next rocket is ready sooner. It goes up at first light: the day is still yours."},
	"lift": {"name": "SUPPLIES FROM ABOVE", "text": "Fly the big rocket. Six crates come down where they are needed most, even if no ship gets through. Land the booster, and the next rocket is ready sooner. The day is still yours."},
	"hunt": {"name": "HUNT THEIR SUPPLIES", "text": "Catch what is on its way to this island, by sea or by air. Stop more than half of it, and the island has fewer guns, and they need longer for their next attack. At first light, once a day: the day is still yours."},
	"escort": {"name": "ESCORT OUR SUPPLIES", "text": "Fly beside what leaves this island. With you there command loads twice as much, and only what gets hit is lost. At first light, once a day: the day is still yours."},
	"intercept": {"name": "STOP THEIR BOMBERS", "text": "They want the hangars, the runway and the crates. Flak and launchers fight beside you, or alone if you stay away. The day is still yours."},
	"drill": {"name": "TRY THE GUNS", "text": "Sit down at any gun on this island and shoot at a practice raid. Nothing here gets hurt, it costs nothing, and it takes no day."},
	"shuttle": {"name": "SEND THE SHUTTLE", "text": "The small shuttle, up on the big rocket. It pushes their satellite out of the sky. If they have none, ours lasts two days longer. Land it in one piece, and its next flight costs only fuel. The day is still yours."},
	"bring": {"name": "BRING THEM CRATES", "text": "No ship gets through to this island. Fly there in STORK and let eight crates go over its runway, or land with them. They come out of another island's store. At first light, once a day: the day is still yours."},
	"move": {"name": "CARRY A GUN HERE", "text": "Fly HORNBILL from another island of ours, take one of the guns there on the hook, and set it down here, wherever you want it. It costs no crates. If it falls, it is gone."},
	"wait": {"name": "WAIT A DAY", "text": "Nobody flies. Runways get repaired, factories work, supplies travel. The enemy doesn't wait."},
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
	var w := Isles.new({"no": no, "seed": luck, "day": 1, "anger": 0.0, "raid": -1, "raid_in": 0, "knows": true, "force": 0, "sky_ours": 0, "sky_theirs": 0, "ran": 0, "ran_from": -1, "bombers": -1, "dark": false, "pad": 1, "shuttle": 0, "auto": true, "auto_routes": true, "auk": 1.0, "big": true, "isles": [], "links": [], "over": "", "flown": 0, "taken": 0, "lost": 0, "held": 0,
		"seen_to": 0, "next": -1, "next_dark": false})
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
		w.d.isles = pick.map(func(s: String) -> Dictionary: return _isle(s))
		var deep := w._deep()
		var near: int = deep.count(1)
		if deep.max() >= 3 and near >= 2 and near <= 3:
			w._arm(deep, r)
			return w
	push_error("no war fits on this map")
	return w


static func _isle(site: String) -> Dictionary:
	return {"site": site, "own": THEIRS, "guns": 0.5, "strip": 1.0, "works": 0, "head": false, "gives": "", "fit": 1.0, "crates": 0, "oil": 0, "fuel": 0, "route": -1, "posts": [],
		"tarmac": 0, "hangar": 0}


## A war out of a save, or null if something is missing or wrong. One that was begun before there were supplies (1.4) gets what it lacks.
static func from_save(v: Variant) -> Isles:
	if not v is Dictionary:
		return null
	var war: Dictionary = (v as Dictionary).duplicate(true)
	for k: String in ["no", "seed", "day", "anger", "raid", "force", "flown", "taken", "lost", "held"]:
		if not _number(war.get(k)):
			return null
	if not war.get("over") is String or not war.get("isles") is Array or not war.get("links") is Array or (war.isles as Array).size() != MANY or int(war.raid) >= MANY or (war.links as Array).is_empty():
		return null
	var seen := {}
	for q: Variant in war.isles:
		if not q is Dictionary or not NAMES.has(q.get("site")) or not q.get("head") is bool:
			return null
		for k: String in ["own", "guns", "strip", "works"]:
			if not _number(q.get(k)):
				return null
		seen[q.site] = true
	for l: Variant in war.links:
		if not l is Array or (l as Array).size() != 2 or not _number(l[0]) or not _number(l[1]) or mini(int(l[0]), int(l[1])) < 0 or maxi(int(l[0]), int(l[1])) >= MANY:
			return null
	if seen.size() != MANY:
		return null
	var w := Isles.new(war)
	return w if w._mend() else null


static func _number(v: Variant) -> bool:
	return v is float or v is int


## What a war from 1.4 lacks. False: what is there makes no sense.
func _mend() -> bool:
	var old: bool = not d.has("auto")
	for k: String in ["raid_in", "sky_ours", "sky_theirs", "ran", "ran_from", "seen_to"]:
		if not _number(d.get(k)):
			d[k] = 0
	if not _number(d.get("pad")):
		d["pad"] = int(d.day)
	if not _number(d.get("shuttle")):                 # (a war from before there was one)
		d["shuttle"] = 0
	if not _number(d.get("auk")):                     # (before 1.8 there was no battleship)
		d["auk"] = 1.0
	d.auk = clampf(float(d.auk), 0.0, 1.0)
	for k: String in ["auto", "auto_routes", "knows", "big"]:
		if not d.get(k) is bool:
			d[k] = true
	if not _number(d.get("bombers")) or int(d.bombers) >= MANY:
		d["bombers"] = -1
	if not d.get("dark") is bool:
		d["dark"] = false
	if not _number(d.get("next")) or int(d.next) >= MANY:      # (before 1.9 nobody could look that far)
		d["next"] = -1
	if not d.get("next_dark") is bool:
		d["next_dark"] = false
	if old and int(d.raid) >= 0:
		d.raid_in = 1
	for q: Dictionary in d.isles:
		var blank := _isle(q.site)
		for k: String in ["fit", "crates", "oil", "fuel", "route", "tarmac", "hangar"]:
			if not _number(q.get(k)):
				q[k] = blank[k]
		if not q.get("gives") is String:
			q["gives"] = ""
		if not q.get("posts") is Array:
			q["posts"] = []
		for k: String in Supply.FIELD:
			if int(q[k]) < 0 or int(q[k]) > (Supply.FIELD[k].cost as Array).size():
				q[k] = clampi(int(q[k]), 0, (Supply.FIELD[k].cost as Array).size())
		q.posts = (q.posts as Array).filter(func(p: Variant) -> bool: return p is Array and (p as Array).size() in [3, 4] and Supply.KINDS.has(p[0]) and _number(p[1]) and _number(p[2]) and _number((p as Array).back()))
		if int(q.route) >= MANY:
			q.route = -1
	if old:
		var r := RandomNumberGenerator.new()
		r.seed = hash([int(d.seed), "goods"])
		_goods(_deep(), r)
		for i in MANY:
			if ours(i):                               # the guns they had, as real ones
				for k in clampi(roundi((float(d.isles[i].guns) - Supply.BASE) / 0.08), 1, 8):
					d.isles[i].posts.append(["flak", 0, 0])
				d.isles[i].crates = 3
				d.isles[i].guns = Supply.strength(self, i)
	return true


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
	_goods(deep, r)
	d.isles[0].posts = [["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["power", 0, 0], ["coast", 0, 0]]
	d.isles[0].crates = 4
	d.isles[0].guns = Supply.strength(self, 0)


## Haven refines oil. The oil comes from an island close by, and the launch site stands on another one in every war.
func _goods(deep: Array, r: RandomNumberGenerator) -> void:
	d.isles[0].gives = "refinery"
	d.isles[0].fuel = maxi(int(d.isles[0].fuel), Supply.LAUNCH)
	var free := range(1, MANY).filter(func(i: int) -> bool: return not d.isles[i].head and int(d.isles[i].works) == 0)
	if free.size() < 2:                               # (a factory has to make room)
		free = range(1, MANY).filter(func(i: int) -> bool: return not d.isles[i].head)
	free.sort_custom(func(a: int, b: int) -> bool: return deep[a] * 100000.0 + _out(a) < deep[b] * 100000.0 + _out(b))
	var one: int = r.randi() % mini(free.size(), 3)
	d.isles[free[one]].gives = "launch"
	free.remove_at(one)
	d.isles[free[0]].gives = "oil"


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


## What the weather is like there today, or so many days ahead: "clear", "storm" or "fog". Each land has its own, always the same for the same war.
func sky(i: int, ahead := 0) -> String:
	var day := int(d.day) + ahead
	if day <= 1:                                      # (the first day is hard enough)
		return "clear"
	var n := posmod(hash([int(d.seed), "sky", day, area(i)]), 100)
	return "storm" if n < STORMS else ("fog" if n < STORMS + FOGS else "clear")


## What the players call it.
func sky_name(i: int, ahead := 0) -> String:
	var s := sky(i, ahead)
	return SKY_NAMES[s].get(area(i), SKY_NAMES[s][""])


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


## Where they are coming, as far as we know: a day before, with a satellite, or on a day after OWL has flown, two days before. -1: we know of nothing.
func hit() -> int:
	return int(d.raid) if int(d.raid) >= 0 and (int(d.raid_in) <= 1 or int(d.sky_ours) > 0 or int(d.seen_to) >= int(d.day)) else -1


## Where they come after that, if OWL has found it out (_look_far) and it still lies at the front. -1: nobody knows.
func next_hit() -> int:
	var i := int(d.next)
	return i if i >= 0 and int(d.raid) < 0 and ours(i) and front(i) and count(THEIRS) > 0 else -1


## ... in so many days, counted like raid_in, as things stand now: a factory more or less changes it.
func next_in() -> int:
	return maxi(ceili((1.0 - float(d.anger)) / _angers()), 1) + 2


## ... and with so many ships.
func next_force() -> int:
	return _ships_on(int(d.day) + next_in() - 2)


## So many days until something broken here (its runway: "strip", its field or factory: "fit") is ready again.
func days(i: int, what: String) -> int:
	return ceili((1.0 - float(d.isles[i][what])) / _quick(i, what))


## How much of it is repaired in a night.
func _quick(i: int, what: String) -> float:
	return 1.0 if ours(i) and (Supply.many(self, i, "depot") > 0 or what == "strip" and int(d.isles[i].tarmac) >= 2) else 0.5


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
		out.assign(["sea", "beach"] if int(d.raid) == i and int(d.raid_in) <= 1 else ["wait"])
		if out[0] == "sea":
			out.append("guns")
		if Supply.pad(self) == i:
			out.append_array(Supply.CARRIES.filter(func(what: String) -> bool: return Supply.why_no_launch(self, what) == ""))
	elif front(i):
		out.assign(["blind", "cut", "low"] if int(d.sky_theirs) == 0 or sky(i) == "fog" else ["blind", "cut"])      # (their satellite sees whoever comes in low, but not through fog)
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


## The chance that command holds an island without the player. (ground: how well its guns stand, Cover.worth; only where the player has placed them.)
func alone(i: int) -> float:
	var q: Dictionary = d.isles[i]
	return clampf(float(q.get("ground", 0.0)) + (-0.08 if i == int(d.raid) and bool(d.dark) and not Supply.eyes(self, i) else 0.0) +0.20 + 0.55 * float(q.guns) + (0.10 if strip_ok(i) else 0.0) - 0.06 * (maxi(int(d.force), 3) - 3), 0.10, 0.85)


# ---------------------------------------------------------------- a day of the war

## What this attack can be given on the way, and what of it the island it starts from can pay: [[what, can be paid], ...]
func support(i: int) -> Array:
	var from := base_for(i)
	var out := []
	for k: String in Supply.SUPPORT:
		out.append([k, from >= 0 and int(d.isles[from].crates) >= int(Supply.SUPPORT[k].cost)])
	return out


## An order has been carried out. order: {"at": island, "plan": one of PLANS, "with": what it was given on the way (Supply.SUPPORT), maybe}. res: how
## it went, from beach.gd (nothing for "wait"):
##   won; ships: how many of ours are ashore; planes: how many cargo planes came through; guns: the share of its flak and launchers that is
##   gone; works: the factory is gone; cut: its runway is gone; site: its oil field or launch site is damaged; posts: which of our defenses are gone
##   (their numbers in the island's list); up: the rocket's upper stage is in orbit (won = the booster stands, or the shuttle
##   has landed; did = the shuttle has done what it was sent for); owl: it was flown with OWL, the flying radar; men: it was taken from the
##   air, and so many paratroopers stand at its runway; crates: ... and so many crates came down there.
## Returns what to tell the player, one line for each thing: [text, "good" / "bad" / "plain"].
func after(order: Dictionary, res: Dictionary) -> Array:
	var says := _after(order, res)
	if res.get("owl", false) and order.plan != "drill":
		_look_far(says)
	return says


func _after(order: Dictionary, res: Dictionary) -> Array:
	var says := []
	var i := int(order.at)
	var q: Dictionary = d.isles[i]
	var plan: String = order.plan
	var won: bool = res.get("won", false)
	var share: float = clampf(res.get("guns", 0.0), 0.0, 1.0)
	if plan == "drill":                               # nothing has happened
		var sunk := int(res.get("of", 0)) - int(res.get("through", 0))
		return [["%d OF %d SHIPS STOPPED" % [sunk, int(res.get("of", 0))], "good" if won else "plain"], ["ONLY PRACTICE: %s IS AS IT WAS" % title(i), "plain"]]
	if plan in Supply.CARRIES:                        # at first light: the day itself is still to come
		if res.get("up", won):
			Supply.launched(self, plan, won, false, says, res.get("did", true))
		else:
			Supply.burst(self, plan, says)
		return says
	if plan != "wait":
		d.flown = int(d.flown) + 1
	if plan == "intercept":
		d["ran"] = int(d.day)
		d["ran_from"] = -1
		var stopped := int(res.get("ships", 0))
		says.append(["%d OF %d BOMBERS NEVER DROPPED A BOMB" % [stopped, int(res.get("of", BOMBERS))], "good" if won else "bad"])
		d.bombers = -1
		_bombed(i, maxi(int(res.get("of", BOMBERS)) - stopped, 0), says)
		return says
	if plan == "bring":
		d["ran"] = int(d.day)
		d["ran_from"] = -1
		Supply.brought(self, i, int(res.get("crates", 0)), says)
		return says
	if plan == "move":
		d["ran"] = int(d.day)
		d["ran_from"] = -1
		Supply.carried(self, i, res, says)
		return says
	if plan in ["hunt", "escort"]:                    # ... for a supply run, too. (When it cost the whole day, nobody was better off for flying one.)
		_run_over(i, plan == "hunt", res, says)
		return says
	if order.has("with") and base_for(i) >= 0:
		var from: Dictionary = d.isles[base_for(i)]
		for k: String in order.with:
			from.crates = maxi(int(from.crates) - int(Supply.SUPPORT[k].cost), 0)
	if res.get("cut", false):
		q.strip = 0.0
	if res.get("site", false):
		q.fit = 0.0
	var gone: Array = res.get("posts", [])
	for k in range(q.posts.size() - 1, -1, -1):
		if gone.has(k):
			q.posts.remove_at(k)
	if ours(i):
		q.guns = Supply.strength(self, i)
	if res.get("works", false) and int(q.works) == 1:
		q.works = 2
		if ours(i):
			says.append(["THEY BURNT OUR FACTORY ON %s" % title(i), "bad"])
		elif not (won and plan in ["blind", "cut", "low"]):
			says.append(["THE FACTORY ON %s IS GONE" % title(i), "good"])
	match plan:
		"blind", "cut", "low":
			if won:
				q.own = OURS
				q.posts = []
				var came := int(res.get("ships", 1)) if not res.has("men") else clampi(int(res.men) / 20, 0, 2)      # (what sixty men carry is less than what three ships do)
				for k in 1 + came:                            # what the ships bring stands there at once
					q.posts.append(["flak", 0, 0])
				q.crates = 1 + came + int(res.get("planes", 0)) + int(res.get("crates", 0)) / 2
				q.guns = Supply.strength(self, i)
				q.head = false
				d.taken = int(d.taken) + 1
				says.append(["%s IS OURS" % title(i), "good"])
				if int(q.works) == 1:
					says.append(["ITS FACTORY WORKS FOR US NOW", "good"])
				if q.gives != "":
					says.append(["THE %s IS OURS" % {"oil": "OIL FIELD", "launch": "LAUNCH SITE", "refinery": "REFINERY"}[q.gives], "good"])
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
		"sea", "beach", "guns":
			d.raid = -1
			if won:
				d.held = int(d.held) + 1
				says.append(["%s HOLDS" % title(i), "good"])
				if res.get("cut", false):
					says.append(["BUT ITS RUNWAY IS HIT" + (": TWO DAYS" if days(i, "strip") > 1 else ""), "bad"])
			else:
				_falls(i, says)
	_night(says)
	return says


## A supply run, theirs hunted or ours escorted. One a day, and the day's mission comes after it.
func _run_over(i: int, hunted: bool, res: Dictionary, says: Array) -> void:
	var n := int(res.get("ships", 0))
	var of := maxi(int(res.get("of", 1)), 1)
	var part := clampf(float(n) / of, 0.0, 1.0)
	var won: bool = res.get("won", false)
	d["ran"] = int(d.day)
	d["ran_from"] = -1 if hunted else i
	if not hunted:
		says.append(["THE CONVOY IS THROUGH: %d OF %d" % [n, of] if won else ("WE LOST MOST OF THE CONVOY" if n > 0 else "WE LOST THE CONVOY"), "good" if won else "bad"])
		if res.has("auk"):
			Supply.auk_back(self, res, says)
		Supply.escorted(self, i, part, says, res.has("auk"))
	elif not won:
		says.append(["THEIR SUPPLIES REACHED %s" % title(i), "bad"])
	else:
		var q: Dictionary = d.isles[i]
		q.guns = maxf(float(q.guns) - 0.10 - 0.16 * part, 0.12)
		d.anger = maxf(float(d.anger) - 0.30 * part, 0.0)
		says.append(["%d OF %d NEVER REACHED %s" % [n, of, title(i)], "good"])
		says.append(["IT HAS FEWER GUNS NOW", "good"])
		if base_for(i) >= 0:                          # (some of it washes up on our side)
			Supply._add(self, base_for(i), "crates", n)
			says.append(["%d CRATES DRIFTED OVER TO %s" % [n, title(base_for(i))], "good"])


## So many of their bombers have dropped what they carried: first the runway, then the hangars, the crates, a gun.
func _bombed(i: int, hits: int, says: Array) -> void:
	var q: Dictionary = d.isles[i]
	if hits <= 0:
		says.append(["NOTHING ON %s IS HIT" % title(i), "good"])
		return
	var lost := PackedStringArray()
	if hits >= Supply.TARMAC_HOLDS + int(q.tarmac):
		q.strip = 0.0
		lost.append("THE RUNWAY")
	if hits >= 2 and int(q.hangar) > 0:
		q.hangar = int(q.hangar) - 1
		lost.append("A HANGAR")
	var burnt := mini(hits * 2, int(q.crates))
	if burnt > 0:
		q.crates = int(q.crates) - burnt
		lost.append("%d CRATES" % burnt)
	if hits >= 3 and not q.posts.is_empty():
		q.posts.remove_at(posmod(hash([int(d.seed), int(d.day), "post"]), q.posts.size()))
		q.guns = Supply.strength(self, i)
		lost.append("A POST")
	says.append(["THEY HIT %s: %s" % [title(i), ", ".join(lost)] if not lost.is_empty() else "THEY HIT %s, BUT NOTHING THAT MATTERS" % title(i), "bad"])


## How many of the bombers the guns of an island stop by themselves, 0 to 1.
func umbrella(i: int) -> float:
	var sum := 0.10
	var on := Supply.lit(self, i)
	for p: Array in d.isles[i].posts:
		if p[0] == "flak":
			sum += 0.07 * Supply.WORTH[Supply.level(p)]
		elif p[0] == "sam" and on and Supply.eyes(self, i):
			sum += 0.18 * Supply.WORTH[Supply.level(p)]
	return minf(sum, 0.92)


## Nobody met them: the island's own guns had to.
func _bombers_come(r: RandomNumberGenerator, says: Array) -> void:
	var i := int(d.bombers)
	d.bombers = -1
	if i < 0 or not ours(i):
		return
	var hits := 0
	for n in BOMBERS:
		hits += int(r.randf() > umbrella(i))
	if hits == 0:
		says.append(["THE GUNS OF %s DROVE THEIR BOMBERS OFF" % title(i), "good"])
	else:
		_bombed(i, hits, says)


## Where they go for tomorrow, and we hear of it tonight: the island of ours that has the most to lose. Not where their ships are going already, and not
## in a storm or in fog.
func _bombers_get_ready(says: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(d.seed), int(d.day), "bombers"])
	if int(d.day) < RAIDS_FROM or count(THEIRS) == 0 or r.randf() > RAIDS + 0.05 * factories(THEIRS):
		return
	var best := -1
	var most := 0.0
	for i in MANY:
		if not ours(i) or i == int(d.raid) or sky(i) != "clear":
			continue
		var q: Dictionary = d.isles[i]
		var worth := 1.0 + 3.0 * int(q.hangar) + 2.0 * int(q.tarmac) + 0.3 * int(q.crates) + 2.0 * int(int(q.works) == 1) + r.randf() * 3.0
		if worth > most:
			most = worth
			best = i
	if best >= 0:
		d.bombers = best
		says.append(["BOMBERS ARE GETTING READY. THEY COME FOR %s AT FIRST LIGHT" % title(best), "bad"])


## The enemy takes one of ours.
func _falls(i: int, says: Array) -> void:
	var q: Dictionary = d.isles[i]
	q.own = THEIRS
	q.guns = 0.35
	q.posts = []
	q.tarmac = 0                                      # (we blow up what we can't take along)
	q.hangar = 0
	for what: String in ["crates", "oil", "fuel"]:
		q[what] = 0
	q.route = -1
	d.lost = int(d.lost) + 1
	says.append(["WE LOST %s. THEY USE OUR RUNWAY NOW" % title(i) if strip_ok(i) else "WE LOST %s" % title(i), "bad"])


## What happens while nobody of us flies.
func _night(says: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(d.seed), int(d.day), int(d.flown)])
	_bombers_come(r, says)
	var k := int(d.raid)
	if k >= 0 and int(d.raid_in) > 1 and ours(k) and count(THEIRS) > 0 and sky(k, 1) == "storm":      # nobody lands in such a sea
		says.append(["THE STORM KEEPS THEIR SHIPS AWAY FROM %s FOR A DAY" % title(k), "good"])
	elif k >= 0 and int(d.raid_in) > 1 and count(THEIRS) > 0:
		d.raid_in = int(d.raid_in) - 1
		if ours(k):
			says.append(["ENEMY SHIPS ARE GATHERING OFF %s" % title(k), "bad"])
		else:
			d.raid = -1
	elif k >= 0 and count(THEIRS) > 0:                # they came, and we were somewhere else
		d.raid = -1
		if r.randf() < alone(k):
			d.held = int(d.held) + 1
			for n in mini(r.randi() % 3, d.isles[k].posts.size()):      # it cost something
				d.isles[k].posts.remove_at(r.randi() % d.isles[k].posts.size())
			says.append(["COMMAND HELD %s WITHOUT YOU" % title(k), "good"])
		else:
			_falls(k, says)
	Supply.night(self, r, says)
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
	_bombers_get_ready(says)
	d.anger = float(d.anger) + _angers()
	if float(d.anger) >= 1.0 and int(d.raid) < 0:
		_gather(r, says)


## One more day on an island: guns, runway.
func _dig_in(i: int, says: Array) -> void:
	var q: Dictionary = d.isles[i]
	var mine := ours(i)
	var guns := float(q.guns)
	if float(q.strip) < 1.0:
		q.strip = minf(float(q.strip) + _quick(i, "strip"), 1.0)
		if mine and strip_ok(i):
			says.append(["THE RUNWAY ON %s IS READY" % title(i), "good"])
	if float(q.fit) < 1.0:
		q.fit = minf(float(q.fit) + _quick(i, "fit"), 1.0)
	if mine:                                          # (its guns are real ones: supply.gd)
		return
	if cut_off(i):                                    # nothing gets through to it any more
		var least := minf(guns, 0.2)
		q.guns = maxf(guns - 0.14, least)
		if guns > 0.2 and guns - 0.14 <= 0.2:
			says.append(["%s IS CUT OFF AND RUNNING DRY" % title(i), "good"])
		return
	var most := 1.0 if q.head else 0.75
	if guns < most:
		q.guns = minf(guns + 0.02 + 0.01 * factories(THEIRS), most)


## So much nearer a night brings their next attack.
func _angers() -> float:
	return (0.18 + 0.12 * factories(THEIRS) + 0.02 * (int(d.no) - 1)) * (1.0 if count(OURS) > 1 else 0.6)      # (with their back to the wall a player gets some air)


## So many ships they have for an attack on that day.
func _ships_on(day: int) -> int:
	return clampi(3 + int(day / 6.0) + (int(d.no) - 1) + int(int(d.sky_theirs) > 0), 3, 6) - int(not d.big)      # (with their satellite they know how many it takes)


## OWL was up there: it has seen where they get ready for their next attack, and whether they mean to come at night. From then on that is settled.
func _look_far(says: Array) -> void:
	if over():
		return
	d["seen_to"] = int(d.day)
	if hit() >= 0:
		if int(d.raid_in) > 1 and int(d.sky_ours) <= 0:      # (the satellite has said so itself)
			says.append(["OWL SEES SHIPS: THEY COME FOR %s IN TWO DAYS" % title(hit()), "bad"])
		return
	if next_hit() < 0:
		var r := RandomNumberGenerator.new()
		r.seed = hash([int(d.seed), int(d.day), "owl"])
		d["next"] = _where(r)
		d["next_dark"] = r.randf() < DARK
	if next_hit() >= 0:
		says.append(["OWL: %s IS NEXT" % title(next_hit()), "plain"])


## They get ships together for one of our islands beside theirs. They need two days for it; we hear of it a day before, or at once if our satellite is up.
func _gather(r: RandomNumberGenerator, says: Array) -> void:
	var settled := next_hit()
	var i := settled if settled >= 0 else _where(r)
	if i < 0:
		return
	d.anger = float(d.anger) - 1.0
	d.raid = i
	d.raid_in = 2
	d["dark"] = bool(d.next_dark) if settled >= 0 else r.randf() < DARK
	d["next"] = -1
	d.knows = int(d.sky_theirs) > 0 or r.randf() < 0.5
	d.force = _ships_on(int(d.day))
	if int(d.sky_ours) > 0:
		says.append(["OUR SATELLITE SEES SHIPS: THEY COME FOR %s IN TWO DAYS" % title(i), "bad"])


## One of our islands beside theirs, the weaker the likelier. -1: there is none.
func _where(r: RandomNumberGenerator) -> int:
	var can := []
	var sum := 0.0
	for i in d.isles.size():
		if ours(i) and front(i):
			sum += 1.25 - float(d.isles[i].guns)
			can.append([i, sum])
	if can.is_empty():
		return -1
	var at := r.randf() * sum
	for c: Array in can:
		if at <= float(c[1]):
			return c[0]
	return can.back()[0]
