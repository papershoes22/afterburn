class_name Orders
## Turns an order of the island war into a mission, written the same way as those in sorties.gd: what stands on the island, how strong it
## is, where we start and what has to be done. The rules: isles.gd. What only these missions have (landing ships, invasions, our own flak,
## the way there): beach.gd.

const DAYS := {
	"islands": ["afternoon", "dawn", "noon", "sunset", "storm", "night"], "desert": ["heat", "dusk", "dawn", "night"],
	"north": ["polar", "dawn", "whiteout", "night"], "jungle": ["steam", "sunset", "rain", "dawn"],
}
const CLOUDS := {"islands": 860.0, "desert": 1200.0, "north": 1100.0, "jungle": 1200.0}
const MUSIC := {"blind": "chase", "cut": "chase", "low": "night", "raid": "boss", "sea": "chase", "beach": "storm", "guns": "boss", "sat": "day", "lift": "day"}

## What stands along every runway: the enemy's airstrip without its guns (they depend on how strong the island is).
const CAMP := [["tower", 112, 0, Bases.WEST], ["jet", 104, -108, Bases.WEST], ["jet", 104, -80, Bases.WEST], ["jet", 104, 52, Bases.WEST], ["jet", 104, 80, Bases.WEST],
	["shed", 118, -180, Bases.WEST], ["shed", 118, 180, Bases.WEST], ["barracks", -112, -90], ["barracks", -84, -90], ["barracks", -112, -20], ["store", -98, 60],
	["tank", -110, 130], ["tank", -110, 170], ["pump", -76, 150, 1.57]]
const RUNWAY := [["runway", 0, -344], ["runway", 0, -172], ["runway", 0, 0], ["runway", 0, 172], ["runway", 0, 344]]
const FLAK := [Vector2(-92, -300), Vector2(104, 390), Vector2(-92, 320), Vector2(104, -390), Vector2(-120, -190)]      # where there is level ground for a gun on every island

static var order := {}            # {"at": which island, "plan": one of Isles.PLANS, "with": what an attack was given on the way (Supply.SUPPORT)}
static var data := {}             # the mission: what game.gd flies when it is asked for Sorties.ISLE


## Writes the mission for this order. name, brief, best (the plane it suggests) and home (where it starts) are for the hangar.
static func give(w: Isles, o: Dictionary) -> void:
	order = o
	var i := int(o.at)
	var plan: String = o.plan
	var q: Dictionary = w.d.isles[i]
	var from := w.base_for(i)
	var home := from if from >= 0 and w.strip_ok(from) else w.haven_for(i)      # (ours, but in pieces: we start in the air and land somewhere else)
	var guns := float(q.guns)
	var land := w.area(i)
	var days: Array = DAYS[land]
	data = (Sorties.LIST[Sorties.ISLE] as Dictionary).duplicate()
	data.merge({
		"name": w.title(i), "brief": Isles.PLANS[plan].text, "near": q.site, "home": w.d.isles[home if home >= 0 else maxi(from, 0)].site, "music": MUSIC[plan],
		"day": days[posmod(int(w.d.day) + i, days.size())], "clouds": CLOUDS[land], "skill": clampf(0.16 + 0.36 * guns + 0.03 * (int(w.d.no) - 1), 0.15, 0.8),
		"start": "runway" if from >= 0 and w.strip_ok(from) and not plan in ["sea", "low", "guns", "sat", "lift"] else "air", "out": 6500.0, "par": 420, "wide": true, "wing": plan != "low",
	}, true)
	data.erase("best")
	data["isle"] = {"at": i, "plan": plan, "guns": guns, "force": int(w.d.force), "strip": w.strip_ok(i), "head": bool(q.head), "works": int(q.works) == 1, "last": w.count(1 - int(q.own)) == Isles.MANY - 1, "nowhere": home < 0, "others": _others(w, i, home)}
	data.isle["gives"] = q.gives
	data.isle["gear"] = Cover.gear(w, i)
	if plan in ["sat", "lift"]:
		_launch(plan)
	elif w.ours(i):
		Cover.settle(w, i)
		data.isle["posts"] = Cover.posts(w, i)
		data.isle["way"] = Cover.ways(q.site)[Cover.way_taken(w, i)]
		_defend(w, plan)
	else:
		data.isle["with"] = o.get("with", [])
		data["seen"] = int(w.d.sky_ours) > 0              # our satellite has found every gun
		_attack(w, plan)


## The rest of the chain, for whoever looks out of the window: [site, whose it is].
static func _others(w: Isles, i: int, from: int) -> Array:
	var out := []
	for k in Isles.MANY:
		if k != i and k != from:
			out.append([w.d.isles[k].site, int(w.d.isles[k].own)])
	return out


## Everything that stands on an island of theirs, always the same for the same strength: [[what, east, south, turned by], ...]. The map asks, too.
static func stands_on(w: Isles, i: int) -> Array:
	var q: Dictionary = w.d.isles[i]
	var site: String = q.site
	var guns := float(q.guns)
	var c := Stage.site_at(site)
	var flak := 2 + roundi(guns * 5.0)
	var stands := CAMP.duplicate()
	if w.strip_ok(i):
		stands.append_array(RUNWAY)
	stands.append_array(Cover.gear(w, i))
	for k in mini(flak, FLAK.size()):
		stands.append(["flak", FLAK[k].x, FLAK[k].y])
	var r := RandomNumberGenerator.new()
	r.seed = hash(site)
	var taken := []
	for s: Array in stands:
		taken.append([Vector2(s[1], s[2]), {"hq": 74.0, "works": 66.0, "rocket": 40.0, "cracker": 40.0}.get(s[0], 34.0)])
	put(stands, taken, c, "mast", 2, 20.0, r)
	put(stands, taken, c, "sam", 1 + roundi(guns * 2.2), 22.0, r)
	put(stands, taken, c, "flak", flak - FLAK.size(), 20.0, r)
	return stands


static func _attack(w: Isles, plan: String) -> void:
	var isle: Dictionary = data.isle
	var site: String = data.near
	var guns := float(isle.guns)
	var flak := 2 + roundi(guns * 5.0)
	var stands := stands_on(w, int(isle.at))
	var many := func(what: String) -> int: return stands.reduce(func(n: int, s: Array) -> int: return n + int(s[0] == what), 0)
	isle.head = many.call("hq") > 0
	isle.works = many.call("works") > 0
	isle["masts"] = many.call("mast")
	isle["defences"] = many.call("flak") + many.call("sam")
	var up := {"scramble": "viper" if guns < 0.7 else "hornet", "at": site, "most": 1 + roundi(guns * 2.4), "every": 34.0 - 12.0 * guns, "spare": 2, "first": 4.0 if plan != "low" else 75.0}
	var steps: Array = [{"goal": "TAKE OFF" if data.start == "runway" else "GO IN LOW" if plan == "low" else "FLY TO %s" % data.name}, {"targets": stands, "at": site, "yard": "strip"}]
	if isle.with.has("bombs"):
		steps.append_array([{"bombed": 0.35}, {"say": "i34"}])
	steps.append({"say": "i6" if plan == "low" else "i18" if plan == "raid" else ("i1" if int(w.d.taken) == 0 else ["i2", "i3"][int(w.d.day) % 2])})
	if data.start == "runway":
		steps.append({"air": true})
	if plan == "low":
		data["low"] = 200.0
		data["from_sea"] = 4600.0
	else:
		steps.append_array([{"goal": "FLY TO %s" % data.name}, {"trip": 4300.0}])
	if isle.strip:
		steps.append(up)
	match plan:
		"blind":
			data["best"] = "harpy"
			if int(isle.masts) > 0:
				steps.append_array([{"say": "i4"}, {"goal": "DESTROY THE RADAR MASTS"}, {"clear": 0, "of": "mast"}, {"dark": "sam"}, {"heal": 20}])
		"cut":
			data["best"] = "albatross"
			steps.append_array([{"say": "i5"}, {"goal": "CUT THE RUNWAY"}, {"hint": "bomb"}, {"clear": 0, "of": "runway", "spare": 2}, {"heal": 20}] if isle.strip else [])
		"low":
			data["best"] = "skua"
			data["only"] = Planes.fleet([]).filter(func(p: Dictionary) -> bool: return not p.has("gunship")).map(func(p: Dictionary) -> String: return p.id)      # (it can't fly low)
		"raid":
			data["best"] = "albatross"
			steps.append_array([{"goal": "BURN THE FACTORY"}, {"hint": "bomb"}, {"half": "works", "at": 0.5}, {"foes": {"viper": 2}, "side": "around", "far": 2600}, {"clear": 0, "of": "works"}, {"wait": 1.0}, {"say": "i19"}, {"land": true}, {"win": true}])
			data["steps"] = steps
			return
	steps.append_array([{"say": "i7"}, {"goal": "SILENCE THE FLAK"}, {"clear": int(flak * 0.25), "of": "flak"}, {"heal": 25}])
	if isle.head:
		data["best"] = "albatross"
		steps.append_array([{"say": "i8"}, {"goal": "BOMB THE HEADQUARTERS"}, {"clear": 0, "of": "hq"}, {"heal": 25}])
	steps.append_array([{"say": "i9"}, {"goal": "COVER THE LANDING"}, {"landing": 3 + int(isle.with.has("ship")), "planes": 2, "force": 2 + roundi(guns * 3.0), "destroyer": isle.with.has("destroyer")}])
	data["steps"] = steps + [{"take": true}, {"land": true}, {"win": true}]


static func _defend(w: Isles, plan: String) -> void:
	var isle: Dictionary = data.isle
	if isle.strip:
		data["home"] = data.near
	data["skill"] = clampf(0.22 + 0.06 * int(isle.force) + 0.03 * (int(w.d.no) - 1), 0.2, 0.8)
	data["best"] = "condor"
	var ships := int(isle.force)
	var steps: Array = [{"goal": "TAKE OFF" if data.start == "runway" else "SINK THE LANDING SHIPS"}]
	data["high"] = 520.0
	steps.append({"ours": true})
	if plan == "sea":
		data["from_sea"] = 2600.0
	elif data.start == "air":                         # (its runway is broken)
		data["from_sea"] = 200.0
	if plan == "guns":
		ships += 1                                    # (somebody who aims himself is worth a ship)
		steps = [{"goal": "MAN THE GUNS"}, {"ours": true}, {"man": true}, {"hint": "post"}, {"say": "i31"}]
	steps.append_array([{"invasion": ships, "far": 4300.0 if plan != "sea" else 6400.0, "bombers": 1 + int(ships > 3), "escort": 1 + int(ships > 4)}, {"say": "i20" if Supply.holds_out(w, int(isle.at)) == 2 else "i42"}])
	if data.start == "runway":
		steps.append({"air": true})
	steps.append_array([{"goal": "SINK THE LANDING SHIPS"}, {"repelled": true}, {"wait": 1.0}, {"say": "i23"}])
	if plan != "guns":
		steps.append({"land": true})
	data["steps"] = steps + [{"win": true}]


## The big rocket, from the platforms off the shore of the launch island. In the war there is one try: whatever breaks is gone.
static func _launch(plan: String) -> void:
	var its: Dictionary = Sorties.LIST.filter(func(s: Dictionary) -> bool: return s.id == "trident")[0]
	data.merge({"start": "air", "home": data.near, "day": "dawn", "clouds": 1500.0, "wing": false, "only": ["trident"], "best": "trident", "par": 240, "jets": 1, "skill": 0.1}, true)
	data.erase("out")                                 # (it starts where it lands)
	var steps := []
	for s: Dictionary in its.steps:
		if s.get("say", "") in ["ta", "tc"]:          # (they explain what he knows by now)
			continue
		steps.append({"tb": {"say": "i37" if plan == "sat" else "i38"}, "tk": {"say": "i39" if plan == "sat" else "i40"}}.get(s.get("say", ""), s))
	data["steps"] = steps


## Finds level, dry, open ground for n more of these round a runway, the nearest first, always the same for the same island.
static func put(stands: Array, taken: Array, c: Vector3, what: String, n: int, size: float, r: RandomNumberGenerator) -> void:
	for k in n:
		var turn := r.randf() * TAU
		for tries in 900:
			var way := turn + tries * 2.39996
			var out := 190.0 + size + tries * (0.9 if what != "sam" else 1.1)
			var p := Vector2(cos(way) * out, sin(way) * out * 1.25)
			if absf(p.x) < 150.0 + size and absf(p.y) < 500.0 + size:
				continue
			if taken.any(func(t: Array) -> bool: return (t[0] as Vector2).distance_to(p) < float(t[1]) + size + (90.0 if what == "sam" else 12.0)) or not Bases.level(c.x + p.x, c.z + p.y, size):
				continue
			stands.append([what, roundf(p.x), roundf(p.y), roundf(r.randf() * 4.0) * PI * 0.5 if what in ["hq", "works"] else 0.0])
			taken.append([p, size])
			break
