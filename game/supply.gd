class_name Supply
## What the islands of the war make, send and build: crates, oil and fuel, one route from each island, defenses and their electricity, the
## rocket. Rules only, like isles.gd (which keeps the war itself): it works on an Isles, draws nothing and flies nothing.
##
## Each island has a store of its own. Factories and Haven make crates, an oil field makes oil, Haven's refinery turns oil into fuel, a launch needs
## fuel. A route is set once and sends what an island has to one next to it, every night. If the player builds nothing himself, command does.

## What can be built. power: + it makes so much, - it needs so much. reach: metres. against: "air" or "sea". most: on one island. worth: how much
## it helps command to hold the island alone. size: how much level ground it takes (metres). flat words for the player.
const KINDS := {
	"flak": {"name": "FLAK GUN", "cost": 1, "power": 0, "reach": 1700.0, "against": "air", "most": 8, "worth": 0.08, "size": 13.0,
		"text": "Shoots at planes, and at ships that come close. Needs no power."},
	"coast": {"name": "COAST GUN", "cost": 3, "power": -1, "reach": 3000.0, "against": "sea", "most": 4, "worth": 0.16, "size": 18.0,
		"text": "Sinks ships up to 3 km out, if it can see them. Two that stand far apart hit both sides of a ship: crossfire, half as much damage again."},
	"sam": {"name": "LAUNCHER", "cost": 3, "power": -1, "reach": 2400.0, "against": "air", "most": 4, "worth": 0.13, "size": 16.0,
		"text": "Missiles against planes. Blind without a radar on the island."},
	"radar": {"name": "RADAR", "cost": 2, "power": -2, "reach": 4500.0, "against": "air", "most": 2, "worth": 0.05, "size": 13.0,
		"text": "The launchers' eyes. Shows you what is coming, too."},
	"power": {"name": "GENERATOR", "cost": 2, "power": 4, "reach": 0.0, "against": "", "most": 3, "worth": 0.02, "size": 13.0,
		"text": "Power for coast guns, launchers and radar. Their bombers look for it first."},
	"tanks": {"name": "TANKS", "cost": 2, "power": 0, "reach": 900.0, "against": "sea", "most": 2, "worth": 0.12, "size": 16.0,
		"text": "They wait at the beach: with them, one more enemy ship may get ashore."},
	"depot": {"name": "DEPOT", "cost": 3, "power": 0, "reach": 0.0, "against": "", "most": 1, "worth": 0.03, "size": 17.0,
		"text": "Repairs are done overnight instead of in two days, and the island can store more."},
}
const ORDER: Array[String] = ["flak", "coast", "power", "radar", "sam", "tanks", "depot"]      # as the list shows them

## Guns can be made better, twice. All of these by level (there is no level 0): crates for the step up to it, how much faster it loads, how far off
## its crew shoots, how much it takes, what it is worth to command.
const BEST := 3
const UP := {"flak": [0, 0, 1, 1], "coast": [0, 0, 2, 3], "sam": [0, 0, 2, 3]}
const RATE: Array[float] = [1.0, 1.0, 1.35, 1.75]
const AIM: Array[float] = [1.0, 1.0, 0.75, 0.55]
const TOUGH: Array[float] = [1.0, 1.0, 1.5, 2.0]
const WORTH: Array[float] = [1.0, 1.0, 1.4, 1.8]
## The runway and the hangars of an island, two steps each. They are numbers of the island itself, under the same names.
const FIELD := {
	"tarmac": {"name": "HARD RUNWAY", "cost": [3, 5], "text": ["It takes 3 bombs to break it, not 2.", "It takes 4 bombs to break it, and it is repaired overnight.", "4 bombs to break it, repaired overnight. It can't get any better."]},
	"hangar": {"name": "HANGARS", "cost": [4, 6], "text": ["4 jets instead of 3 for every mission you fly from here.", "5 jets for every mission you fly from here.", "5 jets for every mission you fly from here. It can't get any bigger."]},
}
const TARMAC_HOLDS := 2           # bombs that break an ordinary runway
const JETS := 3                   # ... and the jets of an ordinary hangar
const BASE := 0.10                # what an island without any defenses is worth to command
const HAVEN := 2                  # crates a night
const FACTORY := 2
const OIL := 2
const REFINED := 3                # so much oil becomes fuel in a night
const HOLD := {"crates": 12, "oil": 8, "fuel": 9}      # the most an island can store ...
const HOLD_DEPOT := {"crates": 20, "oil": 12, "fuel": 15}      # ... and with a depot
const LOAD := {"crates": 4, "oil": 3, "fuel": 3}       # the most one convoy carries
const SUNK := 0.16                # the chance that a convoy beside the enemy is lost; a coast gun at either end that has power takes most of it away
const REBUILD := 4                # crates for a burnt factory

## What an attack can be given on the way, paid with crates from the island it starts from.
const SUPPORT := {
	"ship": {"name": "ONE MORE LANDING SHIP", "cost": 2, "text": "Four ships instead of three."},
	"destroyer": {"name": "A DESTROYER", "cost": 3, "text": "It sails with the landing ships and shoots at whatever attacks them."},
	"bombs": {"name": "BOMBERS FIRST", "cost": 2, "text": "Command's bombers are there before you: fewer guns, and maybe a hole in the runway."},
	"night": {"name": "GO IN AT NIGHT", "cost": 0, "text": "They see you only half as far, until your burner or your gun gives you away. But no transports land in the dark: fewer crates on the island."},
}

# the rocket
const LAUNCH := 6                 # fuel
const PAUSE := 3                  # days until the next one ...
const PAUSE_LANDED := 2           # ... if the booster came home
const SEES := 3                   # days a satellite lasts, today counted
const SEES_LESS := 2              # ... one that command has launched
const AUK := 3                    # fuel GREAT AUK burns on one run (half a rocket)
const DOCK := 0.12                # so much of her the dock mends in a night
const WORN := 0.40                # with less than that left she stays there
const LIFT := 6                   # crates that come down on a parachute
const CARRIES: Array[String] = ["sat", "lift", "shuttle"]      # what the rocket can take up (the plans' names)
const LIGHT := 4                  # fuel for the small shuttle: it is not that heavy
const NEW_ONE := 4                # ... and crates to build it, if none stands ready
const LONGER := 2                 # days it adds to what our satellite still has (none: it leaves one that lasts so long)
const THEIR_PAUSE := 4


# ---------------------------------------------------------------- questions

static func isle(w: Isles, i: int) -> Dictionary:
	return w.d.isles[i]


static func many(w: Isles, i: int, kind: String) -> int:
	var n := 0
	for p: Array in isle(w, i).posts:
		n += int(p[0] == kind)
	return n


## [made, needed]
static func power(w: Isles, i: int) -> Array[int]:
	var makes := 0
	var needs := 0
	for p: Array in isle(w, i).posts:
		var k: int = KINDS[p[0]].power
		makes += maxi(k, 0)
		needs += maxi(-k, 0)
	return [makes, needs]


## Is there enough electricity? If not, everything that needs some is dark, all over the island.
static func lit(w: Isles, i: int) -> bool:
	var p := power(w, i)
	return p[1] <= p[0]


## A radar that works: with it, our guns see in the dark, in fog and in a storm.
static func eyes(w: Isles, i: int) -> bool:
	return many(w, i, "radar") > 0 and lit(w, i)


## How strong an island of ours is, 0 to 1, as command sees it.
static func strength(w: Isles, i: int) -> float:
	var sum := BASE
	var on := lit(w, i)
	var eyes := many(w, i, "radar") > 0 and on
	for p: Array in isle(w, i).posts:
		var k: Dictionary = KINDS[p[0]]
		if int(k.power) < 0 and not on or p[0] == "sam" and not eyes:
			continue
		sum += float(k.worth) * WORTH[level(p)]
	return clampf(sum, 0.0, 1.0)


## How good one gun is, 1 to 3. p: as an island keeps it, [kind, east, south] or [kind, east, south, level].
static func level(p: Array) -> int:
	return clampi(int(p[3]), 1, BEST) if p.size() > 3 and UP.has(p[0]) else 1


## Why this one can't be made better now; "" = it can.
static func why_not_better(w: Isles, i: int, which: int) -> String:
	var p: Array = isle(w, i).posts[which]
	if not w.ours(i):
		return "NOT OURS"
	if not UP.has(p[0]):
		return "ONLY GUNS AND LAUNCHERS"
	if level(p) >= BEST:
		return "THIS ONE IS AS GOOD AS IT GETS"
	return "" if int(isle(w, i).crates) >= int(UP[p[0]][level(p) + 1]) else "NOT ENOUGH CRATES"


## The same for the runway ("tarmac") and the hangars ("hangar").
static func why_not_field(w: Isles, i: int, what: String) -> String:
	if not w.ours(i):
		return "NOT OURS"
	var n := int(isle(w, i)[what])
	if n >= (FIELD[what].cost as Array).size():
		return "IT IS AS GOOD AS IT GETS"
	return "" if int(isle(w, i).crates) >= int(FIELD[what].cost[n]) else "NOT ENOUGH CRATES"


## So many of their ships may get ashore before the island is lost.
static func holds_out(w: Isles, i: int) -> int:
	return 2 + many(w, i, "tanks")


static func room(w: Isles, i: int, what: String) -> int:
	return int((HOLD_DEPOT if many(w, i, "depot") > 0 else HOLD)[what])


## Why this can't be built here now; "" = it can. (Whether the ground is level the map has to ask: cover.gd.)
static func why_not(w: Isles, i: int, kind: String) -> String:
	if not w.ours(i):
		return "NOT OURS"
	if many(w, i, kind) >= int(KINDS[kind].most):
		return "NO MORE OF THESE HERE"
	if int(isle(w, i).crates) < int(KINDS[kind].cost):
		return "NOT ENOUGH CRATES"
	return ""


static func can_rebuild(w: Isles, i: int) -> bool:
	return w.ours(i) and int(isle(w, i).works) == 2 and int(isle(w, i).crates) >= REBUILD


## Where a route from here can go: to the islands of ours beside it.
static func ways(w: Isles, i: int) -> Array[int]:
	var out: Array[int] = []
	for k in w.beside(i):
		if w.ours(k):
			out.append(k)
	return out


## Every route that works: [from, to].
static func routes(w: Isles) -> Array:
	var out := []
	for i in Isles.MANY:
		var to := int(isle(w, i).route)
		if w.ours(i) and to >= 0 and to in ways(w, i):
			out.append([i, to])
	return out


## Which island has the launch site.
static func pad(w: Isles) -> int:
	for i in Isles.MANY:
		if isle(w, i).gives == "launch":
			return i
	return -1


## Does a shuttle stand ready? (It came home in one piece the last time.)
static func has_shuttle(w: Isles) -> bool:
	return int(w.d.shuttle) > 0


## What a launch costs: [fuel, crates].
static func price(w: Isles, what: String) -> Array[int]:
	if what == "shuttle":
		return [LIGHT, 0 if has_shuttle(w) else NEW_ONE]
	return [LAUNCH, 0]


## Why this can't be launched today (one of CARRIES); "" = it can.
static func why_no_launch(w: Isles, what := "sat") -> String:
	var i := pad(w)
	if i < 0 or not w.ours(i):
		return "WE DON'T HOLD THE LAUNCH SITE"
	if float(isle(w, i).fit) < 1.0:
		return "THE LAUNCH SITE IS BROKEN"
	if int(w.d.day) < int(w.d.pad):
		var n := int(w.d.pad) - int(w.d.day)
		return "THE NEXT ROCKET IS READY IN %d DAY%s" % [n, "S" if n > 1 else ""]
	var cost := price(w, what)
	if int(isle(w, i).fuel) < cost[0]:
		return "IT NEEDS %d FUEL, THERE IS %d" % [cost[0], int(isle(w, i).fuel)]
	if int(isle(w, i).crates) < cost[1]:
		return "A NEW SHUTTLE TAKES %d CRATES, THERE ARE %d" % [cost[1], int(isle(w, i).crates)]
	if what == "shuttle" and not w.strip_ok(i):
		return "IT NEEDS THE RUNWAY HERE, AND THAT IS BROKEN"
	return ""


## Which island supplies from above would go to: one that is cut off, then one that is attacked, then the weakest at the front.
static func lift_to(w: Isles) -> int:
	var best := -1
	var least := 1e9
	for i in Isles.MANY:
		if w.ours(i):
			var need := strength(w, i) - (2.0 if w.cut_off(i) else 0.0) - (1.0 if w.hit() == i else 0.0) - (0.5 if w.front(i) else 0.0) + (5.0 if int(isle(w, i).crates) >= room(w, i, "crates") else 0.0)
			if need < least:
				least = need
				best = i
	return best


# ---------------------------------------------------------------- what the player does on the map (none of it takes a day)

## at: metres east and south of the middle of the island's runway. (0, 0): command finds a place.
static func build(w: Isles, i: int, kind: String, at := Vector2.ZERO, by_hand := true) -> bool:
	if why_not(w, i, kind) != "":
		return false
	isle(w, i).crates = int(isle(w, i).crates) - int(KINDS[kind].cost)
	isle(w, i).posts.append([kind, roundi(at.x), roundi(at.y)])
	isle(w, i).guns = strength(w, i)
	if by_hand:
		w.d.auto = false                              # (he does it himself now)
	return true


## One gun a step better.
static func improve(w: Isles, i: int, which: int, by_hand := true) -> bool:
	if why_not_better(w, i, which) != "":
		return false
	var p: Array = isle(w, i).posts[which]
	var to := level(p) + 1
	isle(w, i).crates = int(isle(w, i).crates) - int(UP[p[0]][to])
	p.resize(4)
	p[3] = to
	isle(w, i).guns = strength(w, i)
	if by_hand:
		w.d.auto = false
	return true


## The runway or the hangars a step better. (Command goes on with the guns: this is none of its business.)
static func extend(w: Isles, i: int, what: String) -> bool:
	if why_not_field(w, i, what) != "":
		return false
	isle(w, i).crates = int(isle(w, i).crates) - int(FIELD[what].cost[int(isle(w, i)[what])])
	isle(w, i)[what] = int(isle(w, i)[what]) + 1
	return true


## Taken down again: all but one of its crates come back, those that made it better, too.
static func remove(w: Isles, i: int, which: int) -> void:
	var p: Array = isle(w, i).posts[which]
	var paid := int(KINDS[p[0]].cost)
	for n in range(2, level(p) + 1):
		paid += int(UP[p[0]][n])
	_add(w, i, "crates", paid - 1)
	isle(w, i).posts.remove_at(which)
	isle(w, i).guns = strength(w, i)
	w.d.auto = false


static func rebuild(w: Isles, i: int) -> void:
	if can_rebuild(w, i):
		isle(w, i).crates = int(isle(w, i).crates) - REBUILD
		isle(w, i).works = 1
		isle(w, i).fit = 0.0


## to: -1 = nothing leaves this island any more.
static func send(w: Isles, i: int, to: int) -> void:
	if to < 0 or to in ways(w, i):
		isle(w, i).route = to
		w.d.auto_routes = false


static func let_command(w: Isles, on: bool) -> void:
	w.d.auto = on
	w.d.auto_routes = on


# ---------------------------------------------------------------- the rocket

## The rocket has gone up: what that took from the island.
static func _pay(w: Isles, what: String) -> void:
	var i := pad(w)
	var cost := price(w, what)
	isle(w, i).fuel = maxi(int(isle(w, i).fuel) - cost[0], 0)
	isle(w, i).crates = maxi(int(isle(w, i).crates) - cost[1], 0)


## It came to pieces on the way up, and what stood on it with it.
static func burst(w: Isles, what: String, says: Array) -> void:
	_pay(w, what)
	if what == "shuttle":
		w.d.shuttle = 0
	w.d.pad = int(w.d.day) + PAUSE
	says.append(["THE ROCKET IS LOST" + (", AND THE SHUTTLE WITH IT" if what == "shuttle" else ""), "bad"])


## what: one of CARRIES. stood: the booster, or the shuttle, came home. by_command: nobody of us was there. did: the shuttle has done up there what it was sent for.
static func launched(w: Isles, what: String, stood: bool, by_command: bool, says: Array, did := true) -> void:
	_pay(w, what)
	w.d.pad = int(w.d.day) + (PAUSE_LANDED if stood else PAUSE)
	if what == "shuttle":
		w.d.shuttle = int(stood)
		if did:
			_in_orbit(w, by_command, says)
		says.append(["THE SHUTTLE IS HOME: ITS NEXT FLIGHT COSTS %d FUEL AND NOTHING ELSE" % LIGHT if stood else "THE SHUTTLE IS LOST: A NEW ONE COSTS %d CRATES" % NEW_ONE, "good" if stood else "bad"])
		return
	if what == "sat":
		w.d.sky_ours = SEES if not by_command else SEES_LESS
		says.append(["OUR SATELLITE IS UP: WE SEE EVERY GUN THEY HAVE", "good"])
	else:
		var to := lift_to(w)
		var had := int(isle(w, to).crates)
		_add(w, to, "crates", LIFT)
		had = int(isle(w, to).crates) - had
		says.append(["%d CRATES CAME DOWN ON %s" % [had, w.title(to)] if had > 0 else "%s HAS NO ROOM FOR MORE CRATES" % w.title(to), "good" if had > 0 else "bad"])
	says.append(["THE BOOSTER IS HOME: THE NEXT ROCKET IN %d DAYS" % PAUSE_LANDED if stood else "THE BOOSTER IS LOST: THE NEXT ROCKET IN %d DAYS" % PAUSE, "good" if stood else "plain"])


## What the small shuttle does up there: if they have a satellite, that one falls out of the sky. If not, ours sees for longer.
static func _in_orbit(w: Isles, by_command: bool, says: Array) -> void:
	if int(w.d.sky_theirs) > 0:
		w.d.sky_theirs = 0
		says.append(["THEIR SATELLITE FELL OUT OF THE SKY: THEY DON'T SEE US ANY MORE", "good"])
		return
	var more := LONGER if not by_command else LONGER - 1
	w.d.sky_ours = int(w.d.sky_ours) + more
	says.append(["OUR SATELLITE LASTS %d DAY%s NOW: WE SEE EVERY GUN THEY HAVE" % [int(w.d.sky_ours), "" if int(w.d.sky_ours) == 1 else "S"], "good"])


## Command launches. The booster (or the shuttle) comes home only every other time, and the satellite lasts a day less. (A launch never takes a day: it goes up at
## first light, and the day's mission comes after it.)
static func command_launches(w: Isles, what: String) -> Array:
	var says := []
	if why_no_launch(w, what) == "":
		var r := RandomNumberGenerator.new()
		r.seed = hash([int(w.d.seed), int(w.d.day), "rocket"])
		launched(w, what, r.randf() < 0.5, true, says)
	return says


# ---------------------------------------------------------------- a night

static func night(w: Isles, r: RandomNumberGenerator, says: Array) -> void:
	_make(w)
	if auk_here(w):
		w.d.auk = minf(float(w.d.auk) + DOCK, 1.0)
	if w.d.auto_routes:
		command_routes(w)
	_convoys(w, r, says)
	if w.d.auto:
		_command_builds(w)
	for i in Isles.MANY:
		if w.ours(i):
			isle(w, i).guns = strength(w, i)
	w.d.sky_ours = maxi(int(w.d.sky_ours) - 1, 0)
	w.d.sky_theirs = maxi(int(w.d.sky_theirs) - 1, 0)
	var p := pad(w)
	if p >= 0 and not w.ours(p) and float(isle(w, p).fit) >= 1.0 and int(w.d.day) >= int(w.d.pad) and int(w.d.day) >= 3:
		w.d.pad = int(w.d.day) + THEIR_PAUSE
		w.d.sky_theirs = 2
		says.append(["THEY HAVE LAUNCHED A ROCKET FROM %s: THEIR SATELLITE SEES US" % w.title(p), "bad"])


static func _add(w: Isles, i: int, what: String, n: int) -> void:
	isle(w, i)[what] = clampi(int(isle(w, i)[what]) + n, 0, maxi(room(w, i, what), int(isle(w, i)[what])))


static func _make(w: Isles) -> void:
	for i in Isles.MANY:
		var q := isle(w, i)
		if not w.ours(i) or float(q.fit) < 1.0:
			continue
		if q.site == Isles.HOME:
			_add(w, i, "crates", HAVEN)
		if int(q.works) == 1:
			_add(w, i, "crates", FACTORY)
		if q.gives == "oil":
			_add(w, i, "oil", OIL)
		elif q.gives == "refinery":
			var n := mini(mini(int(q.oil), REFINED), room(w, i, "fuel") - int(q.fuel))
			if n > 0:
				q.oil = int(q.oil) - n
				_add(w, i, "fuel", n)


## What would leave this island tonight, and where to: [island, {what: how much}], or [] = nothing does. twice: with somebody beside them they
## load twice as much. coming: what others have sent there already ("island what" -> how much).
static func load_of(w: Isles, i: int, twice := false, coming := {}, with_her := false) -> Array:
	var to := int(isle(w, i).route)
	if not w.ours(i) or to < 0 or not to in ways(w, i):
		return []
	var from := isle(w, i)
	var goods := {}
	for what: String in LOAD:
		var n := mini(int(from[what]), int(LOAD[what]) * (3 if with_her else (2 if twice else 1)))
		if what == "oil" and from.gives == "refinery" or what == "fuel" and from.gives == "launch":      # (that is where it was meant to go)
			n = 0
		n = mini(n, maxi(room(w, to, what) - int(isle(w, to)[what]) - int(coming.get("%d %s" % [to, what], 0)), 0))
		if n > 0:
			goods[what] = n
	return [to, goods] if not goods.is_empty() else []


## Whose supplies an island of theirs lives on: the strongest of theirs beside it, or -1 = nobody's.
static func feeds(w: Isles, i: int) -> int:
	var best := -1
	for k in w.beside(i):
		if not w.ours(k) and not w.ours(i) and (best < 0 or float(isle(w, k).guns) > float(isle(w, best).guns)):
			best = k
	return best


## A supply run of his own, to escort or to hunt: one a day.
static func may_run(w: Isles) -> bool:
	return int(w.d.ran) != int(w.d.day)


## The convoy he was with: twice the load, and that share of it arrives.
static func escorted(w: Isles, i: int, share: float, says: Array, with_her := false) -> void:
	var all := load_of(w, i, true, {}, with_her)
	if all.is_empty():
		return
	var got := PackedStringArray()
	for what: String in all[1]:
		isle(w, i)[what] = int(isle(w, i)[what]) - int(all[1][what])
		var n := roundi(int(all[1][what]) * share)
		_add(w, all[0], what, n)
		if n > 0:
			got.append("%d %s" % [n, what.to_upper()])
	says.append(["%s REACHED %s" % [" AND ".join(got), w.title(all[0])] if not got.is_empty() else "NOTHING REACHED %s" % w.title(all[0]), "good" if not got.is_empty() else "bad"])


## Crates by air, for an island of ours that no convoy reaches because none of ours lies beside it: [which island they come from, how many], or [] = it doesn't need
## any, or nobody has some. It moves what is there, it makes nothing. One flight a day, like every supply run.
const HOLD_OF_STORK := 8


static func by_air(w: Isles, i: int) -> Array:
	if not w.ours(i) or not w.cut_off(i):
		return []
	var best := -1
	for k in Isles.MANY:
		if k != i and w.ours(k) and w.strip_ok(k) and int(isle(w, k).crates) > 0 and (best < 0 or w.place(k).distance_to(w.place(i)) < w.place(best).distance_to(w.place(i))):
			best = k
	var n := mini(HOLD_OF_STORK, room(w, i, "crates") - int(isle(w, i).crates))
	return [best, mini(n, int(isle(w, best).crates))] if best >= 0 and n > 0 else []


## So many of them came down where they should. What was aboard is gone from the store either way.
static func brought(w: Isles, i: int, n: int, says: Array) -> void:
	var all := by_air(w, i)
	if all.is_empty():
		return
	n = clampi(n, 0, all[1])
	isle(w, all[0]).crates = int(isle(w, all[0]).crates) - int(all[1])
	_add(w, i, "crates", n)
	says.append(["%d OF %d CRATES CAME DOWN ON %s" % [n, int(all[1]), w.title(i)] if n > 0 else "NOT ONE CRATE REACHED %s" % w.title(i), "good" if n * 2 >= int(all[1]) else "bad"])


## A gun on HORNBILL's hook, from another island of ours to this one: where it comes from, or -1 (nobody has one that would still find room here). Costs nothing but the flight.
const BY_CLAW: Array[String] = ["flak", "coast", "sam", "power"]


static func claw_from(w: Isles, i: int) -> int:
	var best := -1
	if w.ours(i):
		for k in Isles.MANY:
			if k != i and w.ours(k) and w.strip_ok(k) and w.hit() != k and not claw_stock(w, i, k).is_empty() and (best < 0 or strength(w, k) > strength(w, best)):
				best = k
	return best


## Which of the things that stand there (their numbers in its list) can be carried here.
static func claw_stock(w: Isles, i: int, from: int) -> Array[int]:
	var out: Array[int] = []
	for n in isle(w, from).posts.size():
		var kind: String = isle(w, from).posts[n][0]
		if kind in BY_CLAW and many(w, i, kind) < int(KINDS[kind].most):
			out.append(n)
	return out


## How that went: {"moved": its number, "to": [east, south]}, without "to" it is in pieces, {} = it still stands where it stood.
static func carried(w: Isles, i: int, res: Dictionary, says: Array) -> void:
	var from := claw_from(w, i)
	if from < 0 or not res.has("moved") or int(res.moved) >= isle(w, from).posts.size():
		says.append(["NO GUN CAME TO %s" % w.title(i), "bad"])
		return
	var p: Array = (isle(w, from).posts[int(res.moved)] as Array).duplicate()
	isle(w, from).posts.remove_at(int(res.moved))
	isle(w, from).guns = strength(w, from)
	if not res.has("to"):
		says.append(["THE %s FROM %s IS LOST" % [KINDS[p[0]].name, w.title(from)], "bad"])
		return
	p[1] = int(res.to[0])
	p[2] = int(res.to[1])
	isle(w, i).posts.append(p)
	isle(w, i).guns = strength(w, i)
	w.d.auto = false                                  # (he does it himself now)
	says.append(["A %s FROM %s STANDS ON %s" % [KINDS[p[0]].name, w.title(from), w.title(i)], "good"])


# ---- GREAT AUK, the last battleship. She lies where the refinery is, burns fuel like nothing else, and what is broken on her stays broken until the dock has
# mended it. Once she is sunk she is gone for this war.

static func auk_port(w: Isles) -> int:
	for i in Isles.MANY:
		if isle(w, i).gives == "refinery":
			return i
	return -1


## Is there any use in asking? (She is afloat, and her port is ours.)
static func auk_here(w: Isles) -> bool:
	return float(w.d.auk) > 0.0 and auk_port(w) >= 0 and w.ours(auk_port(w))


static func all_fuel(w: Isles) -> int:
	var n := 0
	for i in Isles.MANY:
		if w.ours(i):
			n += int(isle(w, i).fuel)
	return n


## "" = she can put to sea today.
static func why_no_auk(w: Isles) -> String:
	if not auk_here(w):
		return "WE DON'T HOLD HER PORT" if float(w.d.auk) > 0.0 else "SHE LIES ON THE BOTTOM"
	if float(w.d.auk) < WORN:
		var n := ceili((WORN - float(w.d.auk)) / DOCK)
		return "SHE IS IN DOCK FOR %d MORE DAY%s" % [n, "S" if n > 1 else ""]
	if all_fuel(w) < AUK:
		return "SHE NEEDS %d FUEL, WE HAVE %d" % [AUK, all_fuel(w)]
	return ""


## She has been out: the fuel is burnt, and she looks the way she looks.
static func auk_back(w: Isles, res: Dictionary, says: Array) -> void:
	_burn(w)
	w.d.auk = clampf(float(res.auk), 0.0, 1.0)
	if float(w.d.auk) <= 0.0:
		says.append(["GREAT AUK IS LOST", "bad"])
	else:
		says.append(["GREAT AUK IS BACK, HULL %d%%" % roundi(float(w.d.auk) * 100.0), "good" if float(w.d.auk) >= WORN else "plain"])
	if res.get("sunk", false) and w.d.big:
		w.d.big = false
		w.d.anger = maxf(float(w.d.anger) - 0.5, 0.0)
		if int(w.d.force) > 2:
			w.d.force = int(w.d.force) - 1
		says.append(["BEHEMOTH IS ON THE BOTTOM: THEIR LANDINGS HAVE ONE SHIP LESS NOW", "good"])


## What would go with her from this island: the fuel she burns herself is not among it.
static func auk_load(w: Isles, i: int) -> Array:
	var after := Isles.new(w.d.duplicate(true))
	_burn(after)
	return load_of(after, i, true, {}, true)


## Her fuel, from wherever most of it lies.
static func _burn(w: Isles) -> void:
	for n in AUK:
		var best := -1
		for i in Isles.MANY:
			if w.ours(i) and int(isle(w, i).fuel) > 0 and (best < 0 or int(isle(w, i).fuel) > int(isle(w, best).fuel)):
				best = i
		if best >= 0:
			isle(w, best).fuel = int(isle(w, best).fuel) - 1


## Everything leaves at the same time, so that nothing travels two legs in one night.
static func _convoys(w: Isles, r: RandomNumberGenerator, says: Array) -> void:
	var under_way := []
	var coming := {}                                  # island -> what others have sent there already tonight
	for q: Array in routes(w):
		if not may_run(w) and int(w.d.ran_from) == q[0]:      # (that one has sailed already this morning, with him)
			continue
		var all := load_of(w, q[0], false, coming)
		if all.is_empty():
			continue
		for what: String in all[1]:
			var key := "%d %s" % [q[1], what]
			coming[key] = int(coming.get(key, 0)) + int(all[1][what])
			isle(w, q[0])[what] = int(isle(w, q[0])[what]) - int(all[1][what])
		under_way.append([q[0], q[1], all[1]])
	for c: Array in under_way:
		if r.randf() < risk(w, c[0], c[1]):
			says.append(["THEY SANK A CONVOY FROM %s TO %s" % [w.title(c[0]), w.title(c[1])], "bad"])
			continue
		for what: String in c[2]:
			_add(w, c[1], what, c[2][what])


## The chance that a convoy between these two is lost in a night.
static func risk(w: Isles, a: int, b: int) -> float:
	if not w.front(a) and not w.front(b) or w.sky(a) == "fog" or w.sky(b) == "fog":      # (nobody finds them in the fog)
		return 0.0
	for i: int in [a, b]:
		if many(w, i, "coast") > 0 and lit(w, i):
			return SUNK * 0.25
	return SUNK


## Command's routes: oil to the refinery, fuel to the launch site, crates to the weakest island at the front.
static func command_routes(w: Isles) -> void:
	var fuel_goes := pad(w) if pad(w) >= 0 and w.ours(pad(w)) else -1
	for i in Isles.MANY:
		if not w.ours(i):
			continue
		var q := isle(w, i)
		var to := -1
		if int(q.oil) > 0 and q.gives != "refinery":
			to = _towards(w, i, func(k: int) -> bool: return isle(w, k).gives == "refinery")
		if to < 0 and int(q.fuel) > 0 and fuel_goes >= 0 and i != fuel_goes:
			to = _towards(w, i, func(k: int) -> bool: return k == fuel_goes)
		if to < 0 and not w.front(i):
			to = _towards(w, i, w.front)
		q.route = to


## The first step of the shortest way over our islands to one that fits; -1 = there is none, or it is this one.
static func _towards(w: Isles, i: int, fits: Callable) -> int:
	if fits.call(i):
		return -1
	var first := {i: -1}
	var edge := [i]
	while not edge.is_empty():
		var next := []
		for a: int in edge:
			for b in ways(w, a):
				if not first.has(b):
					first[b] = b if a == i else first[a]
					if fits.call(b):
						return first[b]
					next.append(b)
		edge = next
	return -1


const WANTS: Array[String] = ["flak", "flak", "power", "coast", "flak", "flak", "tanks", "radar", "sam", "coast", "flak", "power", "sam", "flak", "coast", "tanks", "flak", "sam", "flak", "coast"]


## Command builds where the front is, one thing after another, on ordinary spots near the runway: less clever than a player who looks at the map.
static func _command_builds(w: Isles) -> void:
	for i in Isles.MANY:
		if not w.ours(i) or not w.front(i):
			continue
		for guard in 6:
			var have := {}
			var next := ""
			for k in WANTS:
				have[k] = int(have.get(k, 0)) + 1
				if many(w, i, k) < int(have[k]):
					next = k
					break
			if next != "" and int(KINDS[next].power) < 0 and power(w, i)[0] - power(w, i)[1] < -int(KINDS[next].power):
				next = "power"                        # first the electricity, then what needs it
			if next == "":                            # everything stands: the guns get better, the worst one first
				var worst := -1
				for k in isle(w, i).posts.size():
					var p: Array = isle(w, i).posts[k]
					if UP.has(p[0]) and level(p) < BEST and (worst < 0 or level(p) < level(isle(w, i).posts[worst])):
						worst = k
				if worst < 0 or not improve(w, i, worst, false):
					break
			elif not build(w, i, next, Vector2.ZERO, false):
				break
