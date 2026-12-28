class_name Cover
## What the ground does to an island's defenses: where a gun can stand, how far it sees from there (mountains are in the way), from which sides
## ships can land, and which of them is covered least: that is where the enemy comes if his satellite has seen our guns. Rules and supplies: isles.gd, supply.gd. All places are metres
## east and south of the middle of the island's runway, the same for the map, the mission and the test scenes.

const EYES := {"flak": 7.0, "coast": 8.0, "sam": 22.0, "radar": 40.0, "tanks": 5.0}      # so high above the ground it looks out
const SHIP := 9.0                 # so high above the sea a ship can be seen
const PLANE := 240.0              # ... and a plane worth shooting at
const FAR_OUT := 1500.0           # nobody builds further away from the runway than this
const APART := deg_to_rad(48.0)   # two ways in are two only if so much lies between them
const RUNWAY := Vector2(62.0, 540.0)      # half its size, with room for whoever takes off
const HIT_S := 16.0               # m/s of a landing ship: how long it is under fire
const START := 4300.0             # so far out a landing begins, where there is so much water; where there is less, they come slower (`pace`)
const HELD_S := 45.0              # a way in on which no gun, wherever it stands, sees a ship for so long is none they take
const PIECE := 150.0              # a way in is looked at in pieces of so many metres
const CROSS := deg_to_rad(45.0)   # guns that far apart, as a ship sees them, hit two sides of it: crossfire
const LOOK := 14.0                # so many metres apart a line of sight is looked at near the gun, where trees and banks hide the most

static var _ways := {}            # site -> what `ways` found
static var _slots := {}           # site -> kind -> places
static var _bars := {}            # site -> what stands there already: [place, half its size]
static var _plan := {}            # site -> what `_bars` and `_slots` were worked out for
const GEAR := {                   # what makes an island worth having, the most important thing first: [what, how many, half its size]
	"launch": [["rocket", 1, 40.0], ["sphere", 1, 30.0], ["tank", 2, 20.0]], "oil": [["cracker", 1, 40.0], ["tank", 3, 20.0], ["pump", 1, 20.0]],
	"refinery": [["cracker", 1, 40.0], ["sphere", 1, 30.0], ["tank", 2, 20.0]],
}


static func middle(site: String) -> Vector3:
	return Stage.site_at(site)


# ---------------------------------------------------------------- the ways in

## From which sides ships can land here, the easiest first: [[out to sea (east, south), how far out the beach is, how far out it is all water], ...]
static func ways(site: String) -> Array:
	if _ways.has(site):
		return _ways[site]
	var c := middle(site)
	var first := Beach.find(c)
	var out := [first]
	var more := []
	for i in 72:
		var to := Vector2.from_angle(i * TAU / 72.0)
		for free: float in [6000.0, 4900.0, 3900.0]:
			var at := Beach.edge_of(c, to, 0.0, free)
			if at < free - 2600.0 and at < float(first[1]) + 1100.0 and maxf(Beach.edge_of(c, to, -200.0, free), Beach.edge_of(c, to, 200.0, free)) < at + 420.0:
				more.append([to, at, free])
				break
	more.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for w: Array in more:
		if out.size() < 4 and out.all(func(o: Array) -> bool: return absf((o[0] as Vector2).angle_to(w[0])) > APART) and _can_be_held(site, w):
			out.append(w)
	_ways[site] = out
	return out


## Is there a place at all from which a coast gun sees who comes this way? (Behind a mountain nothing the player builds would ever fire.)
static func _can_be_held(site: String, way: Array) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash([site, "held"])
	for n in 900:
		var p := _beside(way, r, 1.0)
		if why_not(site, "coast", p, []) == "" and under_fire(site, way, [p]) >= HELD_S:
			return true
	return false


## Any place between the runway and the beach of this way, so far to its sides (an angle).
static func _beside(way: Array, r: RandomNumberGenerator, wide: float) -> Vector2:
	var a := (way[0] as Vector2).angle() + r.randf_range(-wide, wide)
	return (Vector2.from_angle(a) * r.randf_range(230.0, minf(float(way[1]) - 25.0, FAR_OUT))).round()


## A place on the water of this way: so far off the beach, so far beside the middle.
static func on_way(way: Array, off: float, beside := 0.0) -> Vector2:
	return (way[0] as Vector2) * (float(way[1]) + off) + (way[0] as Vector2).orthogonal() * beside


## How long (seconds) the coast guns have a ship on this way in their sights, all guns together. guns: places, only those that can shoot.
static func under_fire(site: String, way: Array, guns: Array) -> float:
	var c := middle(site)
	var most := minf(4200.0, float(way[2]) - float(way[1]) - 100.0)
	var reach: float = Supply.KINDS.coast.reach
	var sum := 0.0
	for p: Vector2 in guns:
		var off := 150.0
		while off < most:
			var q := on_way(way, off)
			if q.distance_to(p) < reach and sees(c, p, "coast", q, SHIP):
				sum += 150.0 / HIT_S
			off += 150.0
	return sum


## The way in, piece by piece from the beach out to sea (each 150 m of it): [how many of these coast guns see a ship there, how far apart the
## two directions lie from which it is hit (radians; 0 = from one side only), which guns those are].
static func lane(site: String, way: Array, guns: Array) -> Array:
	var c := middle(site)
	var most := minf(4200.0, float(way[2]) - float(way[1]) - 100.0)
	var reach: float = Supply.KINDS.coast.reach
	var out := []
	var off := PIECE
	while off < most:
		var q := on_way(way, off)
		var from: Array[Vector2] = []
		var which := []
		var wide := 0.0
		for i in guns.size():
			var p: Vector2 = guns[i]
			if q.distance_to(p) < reach and sees(c, p, "coast", q, SHIP):
				for o in from:
					wide = maxf(wide, absf(o.angle_to(p - q)))
				from.append(p - q)
				which.append(i)
		out.append([from.size(), wide, which])
		off += PIECE
	return out


## A landing on this way in: [how far off the beach it begins, how fast the ships come (m/s)]. beach.gd sends them so.
static func pace(way: Array) -> Array:
	var far := minf(START, float(way[2]) - float(way[1]) - 130.0)
	return [far, HIT_S * clampf(far / START, 0.5, 1.0)]


## ... and in seconds: [under fire, all guns together, hit from two sides, seen by nobody], at the pace they really come.
static func seconds(of_lane: Array, way: Array) -> Array:
	var out := [0.0, 0.0, 0.0]
	var one: float = PIECE / float(pace(way)[1])
	for q: Array in of_lane:
		out[0] += float(q[0]) * one
		out[1] += one if q[1] >= CROSS else 0.0
		out[2] += one if q[0] == 0 else 0.0
	return out


## How much better (or worse) this island's coast guns stand than command would have put them: what `Isles.alone` adds to its chance. Counted where they
## are weakest, for that is where they are attacked; crossfire anywhere counts, too. 0: command has placed them.
static func worth(w: Isles, i: int) -> float:
	var q: Dictionary = w.d.isles[i]
	var site: String = q.site
	if not Supply.lit(w, i) or not (q.posts as Array).any(func(p: Array) -> bool: return p[0] == "coast" and (int(p[1]) != 0 or int(p[2]) != 0)):
		return 0.0
	var his := posts(w, i).filter(func(p: Array) -> bool: return p[0] == "coast").map(func(p: Array) -> Vector2: return p[1])
	var theirs := slots(site, "coast").slice(0, his.size())
	var at_worst := [1e9, 1e9]
	var cross := 0.0
	for way: Array in ways(site):
		var mine := seconds(lane(site, way, his), way)
		at_worst[0] = minf(at_worst[0], mine[0])
		at_worst[1] = minf(at_worst[1], seconds(lane(site, way, theirs), way)[0])
		cross += mine[1]
	return clampf((at_worst[0] - at_worst[1]) / 900.0 + cross / 1500.0, -0.08, 0.12)


## What kind of ground this is, for somebody who can't see it: "HILLTOP", "RIDGE", "SLOPE", "VALLEY", "HOLLOW" or "FLAT GROUND"; and how far above (or below) the
## land around it.
static func form(site: String, p: Vector2) -> Array:
	var c := middle(site)
	var h := maxf(World.land(c.x + p.x, c.z + p.y), 0.0)
	var higher := 0
	var sum := 0.0
	var steep := 0.0
	var up := []
	for i in 16:
		var to := Vector2.from_angle(i * TAU / 16.0)
		var near := maxf(World.land(c.x + p.x + to.x * 45.0, c.z + p.y + to.y * 45.0), 0.0)
		var y := maxf(World.land(c.x + p.x + to.x * 210.0, c.z + p.y + to.y * 210.0), 0.0)
		steep = maxf(steep, absf(near - h) / 45.0)
		higher += int(y > h + 4.0)
		up.append(y > h + 4.0)
		sum += y / 16.0
	var above := h - sum
	var what := "SLOPE"
	if absf(above) < 6.0 and steep < 0.16:
		what = "FLAT GROUND"
	elif higher <= 2 and above > 6.0:
		what = "HILLTOP"
	elif higher >= 13:
		what = "HOLLOW"
	elif above > 5.0 and range(8).any(func(i: int) -> bool: return not up[i] and not up[i + 8] and up[(i + 4) % 16] == up[(i + 12) % 16]) and higher <= 6:
		what = "RIDGE"
	elif above < -5.0 and range(8).any(func(i: int) -> bool: return up[i] and up[i + 8]):
		what = "VALLEY"
	return [what, above, h]


## The best place for a big gun against ships on this way. others: what stands there already.
static func best_for(site: String, way: Array, others: Array) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = hash([site, "field gun"])
	var best := _look_for(site, way, r, func(p: Vector2) -> bool: return why_not(site, "coast", p, others) == "")
	return best if best != Vector2.INF else _anywhere(site, "coast", others)


## Tries places beside this way in, and takes the one that has its ships in sight the longest. Where the ground is good that is soon found; on an
## island full of rock and forest it has to look for a while. may: can one stand there?
static func _look_for(site: String, way: Array, r: RandomNumberGenerator, may: Callable) -> Vector2:
	var c := middle(site)
	var best := Vector2.INF
	var good := 0.0
	for n in 2400:
		if n >= 90 and good > HELD_S * 1.7:
			break
		var p := _beside(way, r, 0.75 if n < 90 else 1.0)
		if not may.call(p):
			continue
		var worth := under_fire(site, way, [p]) + World.land(c.x + p.x, c.z + p.y) * 0.1
		if worth > good:
			good = worth
			best = p
	return best


## Which way they take: where the fewest coast guns reach them. Returns its number in `ways`.
static func gap(w: Isles, i: int) -> int:
	var site: String = w.d.isles[i].site
	var all := ways(site)
	var guns := []
	if Supply.lit(w, i):
		for p: Array in posts(w, i):
			if p[0] == "coast":
				guns.append(p[1])
	var best := 0
	var least := 1e9
	for k in all.size():
		var bad := under_fire(site, all[k], guns) + 6.0 * k
		if bad < least:
			least = bad
			best = k
	return best


## The way they really take, by its number in `ways`. With a satellite they know where the gap is. Without one they guess when they set out: as often as
## not they are right, otherwise they take the shortest way in. (Isles._gather)
static func way_taken(w: Isles, i: int) -> int:
	return gap(w, i) if w.d.knows else 0


# ---------------------------------------------------------------- what a gun sees

## Is there a free line from a gun of this kind at p to something so high (above the sea) at q? Hills hide it, and so do trees.
static func sees(c: Vector3, p: Vector2, kind: String, q: Vector2, high: float) -> bool:
	var from := Vector3(p.x, World.floor_y(c.x + p.x, c.z + p.y) + float(EYES.get(kind, 6.0)), p.y)
	var to := Vector3(q.x, high, q.y)
	var far := p.distance_to(q)
	var d := LOOK
	while d < far - LOOK:
		var a := from.lerp(to, d / far)
		var y := World.land(c.x + a.x, c.z + a.z)
		if y > a.y or y > 5.0 and y + 19.0 > a.y and y + World.treetops(c.x + a.x, c.z + a.z) > a.y:
			return false
		d += LOOK if d < 420.0 else 40.0
	return true


## All it sees at once, for the map: for each of `rays` directions (from east on, clockwise) one bit for each `step` metres. high: as above.
## Going outwards, whatever lies below the steepest line so far is hidden.
static func fan(c: Vector3, p: Vector2, kind: String, high: float, rays: int, step: float) -> Array[PackedByteArray]:
	var reach: float = Supply.KINDS[kind].reach
	var eye := World.floor_y(c.x + p.x, c.z + p.y) + float(EYES.get(kind, 6.0))
	var out: Array[PackedByteArray] = []
	var n := int(reach / step)
	for r in rays:
		var to := Vector2.from_angle(r * TAU / rays)
		var line := PackedByteArray()
		line.resize(n)
		var steep := -1e9
		for i in n:
			var far := (i + 1) * step
			var y := maxf(World.land(c.x + p.x + to.x * far, c.z + p.y + to.y * far), 0.0)
			line[i] = int((y + high - eye) / far >= steep if high > 50.0 else (high - eye) / far >= steep and y <= 0.0)
			for k: float in ([0.34, 0.67, 1.0] if far < 440.0 else [1.0]):      # (what hides the rest stands near by)
				var f := (i + k) * step
				var at := Vector2(c.x + p.x + to.x * f, c.z + p.y + to.y * f)
				var top := maxf(World.land(at.x, at.y), 0.0)
				if top > 5.0:
					top += World.treetops(at.x, at.y)
				steep = maxf(steep, (top - eye) / f)
		out.append(line)
	return out


# ---------------------------------------------------------------- where something can stand

## The headquarters, the factory, the oil field, refinery or launch site of an island: [[what, east, south, turned by], ...], always in the same
## places, whoever holds it. (Also gets the other questions here ready for this island.)
static func gear(w: Isles, i: int) -> Array:
	var q: Dictionary = w.d.isles[i]
	var site: String = q.site
	var key := "%s %s %d" % [q.gives, q.head, int(q.works)]
	if not _plan.has(site) or _plan[site][0] != key:
		var c := middle(site)
		var r := RandomNumberGenerator.new()
		r.seed = hash([site, "gear"])
		var out := []
		var taken := Orders.CAMP.map(func(s: Array) -> Array: return [Vector2(s[1], s[2]), 26.0])
		for b: Array in Stage.SHEDS:                  # ... and what our own airfield has there
			taken.append([Vector2(b[0], b[1]), maxf(b[2], b[3])])
		if q.head:                                    # the big ones first: they need the most room
			Orders.put(out, taken, c, "hq", 1, 74.0, r)
		if int(q.works) > 0:                          # (burnt down it keeps its place)
			Orders.put(out, taken, c, "works", 1, 66.0, r)
			if int(q.works) == 2:
				out = out.filter(func(s: Array) -> bool: return s[0] != "works")
		for k: Array in GEAR.get(q.gives, []):
			Orders.put(out, taken, c, k[0], k[1], k[2], r)
		_plan[site] = [key, out]
		_bars[site] = taken
		_slots.erase(site)
	return _plan[site][1]


static func _taken(site: String) -> Array:
	return _bars.get(site, [])


## Why nothing of this kind can stand here; "" = it can. others: what stands there already, [[kind, place], ...].
static func why_not(site: String, kind: String, p: Vector2, others: Array) -> String:
	var c := middle(site)
	var size: float = Supply.KINDS[kind].size
	if p.length() > FAR_OUT:
		return "TOO FAR OUT"
	if absf(p.x) < RUNWAY.x + size and absf(p.y) < RUNWAY.y + size:
		return "THE RUNWAY IS HERE"
	if absf(p.x) < 42.0 + size and absf(p.y) < 1150.0:
		return "PLANES COME DOWN HERE"
	if World.land(c.x + p.x, c.z + p.y) < 2.0:
		return "THAT IS WATER"
	for o: Array in others:
		if (o[1] as Vector2).distance_to(p) < size + float(Supply.KINDS[o[0]].size) + 6.0:
			return "TOO CLOSE TO THE %s" % Supply.KINDS[o[0]].name
	for o: Array in _taken(site):
		if (o[0] as Vector2).distance_to(p) < size + float(o[1]):
			return "SOMETHING STANDS HERE"
	if World.village(c.x + p.x, c.z + p.y):
		return "PEOPLE LIVE HERE"
	if Bases.level(c.x + p.x, c.z + p.y, size):
		return ""
	for i in 9:                                       # (say which of the two it is)
		if World.treetops(c.x + p.x + (i % 3 - 1) * size * 0.8, c.z + p.y + (floorf(i / 3.0) - 1.0) * size * 0.8) > 0.0:
			return "TREES ARE IN THE WAY"
	return "THE GROUND IS TOO STEEP HERE"


## Where everything on an island of ours stands: [[kind, place], ...], one for each of its posts, in the same order. Those nobody has given a
## place get one here, always the same.
static func posts(w: Isles, i: int) -> Array:
	var site: String = w.d.isles[i].site
	gear(w, i)
	var out := []
	for p: Array in w.d.isles[i].posts:
		var at := Vector2(float(p[1]), float(p[2]))
		out.append([p[0], at if at != Vector2.ZERO else Vector2.INF, Supply.level(p)])
	for q: Array in out:
		if q[1] != Vector2.INF:
			continue
		var size: float = Supply.KINDS[q[0]].size
		var set_down := out.filter(func(o: Array) -> bool: return o[1] != Vector2.INF)
		for s: Vector2 in slots(site, q[0]):
			if set_down.all(func(o: Array) -> bool: return (o[1] as Vector2).distance_to(s) >= size + float(Supply.KINDS[o[0]].size) + 6.0):
				q[1] = s
				break
		if q[1] == Vector2.INF:
			q[1] = _anywhere(site, q[0], set_down)
	return out


## Writes down where everything stands here. From then on nothing moves up when something is lost or built.
static func settle(w: Isles, i: int) -> void:
	var all := posts(w, i)
	for k in all.size():
		var q: Array = w.d.isles[i].posts[k]
		q[1] = roundi((all[k][1] as Vector2).x)
		q[2] = roundi((all[k][1] as Vector2).y)


## All the good places are taken: the first free one, going round and round outwards.
static func _anywhere(site: String, kind: String, others: Array) -> Vector2:
	for n in 2600:
		var a := n * 2.39996
		var p := (Vector2(cos(a), sin(a) * 1.3) * (180.0 + n * 0.5)).round()
		if why_not(site, kind, p, others) == "":
			return p
	return Vector2(-150.0 - 40.0 * others.size(), 430.0)      # (the runway's own level ground)


## Good places for this kind on this island, the best first: what command uses. A few more than anybody can need.
static func slots(site: String, kind: String) -> Array:
	if not _slots.has(site):
		_slots[site] = {}
	var all: Dictionary = _slots[site]
	if all.has(kind):
		return all[kind]
	var c := middle(site)
	var r := RandomNumberGenerator.new()
	r.seed = hash([site, kind])
	var out: Array[Vector2] = []
	if kind == "flak":
		for p: Vector2 in Orders.FLAK:
			out.append(p)
	var most: int = int(Supply.KINDS[kind].most) + 4
	var size: float = Supply.KINDS[kind].size
	if kind in ["coast", "tanks"]:                    # beside the ways in: one for each, then second ones
		for turn in 3:
			for way: Array in ways(site):
				var best := Vector2.INF
				var good := 0.0
				if kind == "coast":
					best = _look_for(site, way, r, func(p: Vector2) -> bool: return _fits(site, kind, p, out))
				for n in 90 if kind == "tanks" else 0:
					var p := on_way(way, -r.randf_range(30.0, 330.0), r.randf_range(-260.0, 260.0)).round()
					if not _fits(site, kind, p, out):
						continue
					var worth := 500.0 - p.distance_to(on_way(way, 0.0))
					if worth > good:
						good = worth
						best = p
				if best != Vector2.INF:
					out.append(best)
	else:
		var from := r.randf() * TAU
		for n in 1400:
			if out.size() >= most:
				break
			var a := from + n * 2.39996
			var far := 170.0 + size + n * 0.8
			var p := (Vector2(cos(a), sin(a) * 1.35) * far).round()
			if _fits(site, kind, p, out):
				out.append(p)
		if kind in ["radar", "sam"]:                  # the higher the better
			out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return World.land(c.x + a.x, c.z + a.y) > World.land(c.x + b.x, c.z + b.y))
	all[kind] = out
	return out


static func _fits(site: String, kind: String, p: Vector2, those: Array) -> bool:
	var size: float = Supply.KINDS[kind].size
	return those.all(func(o: Vector2) -> bool: return o.distance_to(p) > size * 2.0 + 14.0) and why_not(site, kind, p, []) == ""


# ---------------------------------------------------------------- the rocket's place

## Open water for the launch platform and the two it comes home to: where the point lies that trident.gd counts from. near: the island's middle.
static func launch_sea(c: Vector3) -> Vector3:
	for out in 60:
		var far := 1500.0 + out * 110.0
		for k in 24:
			var a := k * TAU / 24.0
			var o := Vector3(c.x + cos(a) * far, 0.0, c.z + sin(a) * far) - Trident.BASE * Vector3(1, 0, 1)
			if [Trident.BASE, Trident.PADS[0], Trident.PADS[1]].all(func(q: Vector3) -> bool: return _all_wet(o + q, 330.0)):
				return o
	return Vector3.INF


static func _all_wet(q: Vector3, wide: float) -> bool:
	for i in 12:
		var a := i * TAU / 12.0
		for r: float in [0.0, wide * 0.5, wide]:
			if World.land(q.x + cos(a) * r, q.z + sin(a) * r) > -3.0:
				return false
	return true
