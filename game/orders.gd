class_name Orders
## Turns an order of the island war into a mission, written the same way as those in sorties.gd: what stands on the island, how strong it
## is, where we start and what has to be done. The rules: isles.gd. What only these missions have (landing ships, invasions, our own flak,
## the way there): beach.gd.

const DAYS := {"islands": ["afternoon", "dawn", "noon", "sunset"], "desert": ["heat", "dusk", "dawn"], "north": ["polar", "dawn"], "jungle": ["steam", "sunset", "dawn"]}      # with a clear sky
const STORM := {"islands": "storm", "desert": "sand", "north": "whiteout", "jungle": "monsoon"}
const FOG := {"islands": "mist", "desert": "sand", "north": "mist", "jungle": "mist"}
const SEES := {"clear": 1.0, "storm": 0.60, "fog": 0.45}      # so much of their usual reach is left to everybody (Veil.murk) ...
const SEES_AT_NIGHT := 0.55
const CLOUDS := {"islands": 860.0, "desert": 1200.0, "north": 1100.0, "jungle": 1200.0}
const MUSIC := {"blind": "chase", "cut": "chase", "low": "night", "raid": "boss", "sea": "chase", "beach": "storm", "guns": "boss", "drill": "chase", "intercept": "boss", "hunt": "chase", "escort": "day", "sat": "day", "lift": "day", "shuttle": "night", "bring": "day", "move": "day"}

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
	var from := w.base_for(i) if plan != "bring" else int(Supply.by_air(w, i)[0])
	if plan == "move":
		from = Supply.claw_from(w, i)
	var home := from if from >= 0 and w.strip_ok(from) else w.haven_for(i)      # (ours, but in pieces: we start in the air and land somewhere else)
	var guns := float(q.guns)
	var land := w.area(i)
	data = (Sorties.LIST[Sorties.ISLE] as Dictionary).duplicate()
	data.merge({
		"name": w.title(i), "brief": Isles.PLANS[plan].text, "near": q.site, "home": w.d.isles[home if home >= 0 else maxi(from, 0)].site, "music": MUSIC[plan],
		"day": "noon", "clouds": CLOUDS[land], "skill": clampf(0.16 + 0.36 * guns + 0.03 * (int(w.d.no) - 1), 0.15, 0.8),
		"start": "runway" if from >= 0 and w.strip_ok(from) and not plan in ["sea", "low", "guns", "drill"] + Supply.CARRIES else "air", "out": 6500.0, "par": 420, "wide": true, "wing": plan != "low",
	}, true)
	data.erase("best")
	if from >= 0 and not w.strip_ok(from) and not plan in ["sea", "low", "guns", "drill", "sat", "lift"]:
		data["ruined"] = w.d.isles[from].site         # (a runway in pieces, nearer than home: not every plane minds)
	data["isle"] = {"at": i, "plan": plan, "guns": guns, "force": int(w.d.force), "strip": w.strip_ok(i), "head": bool(q.head), "works": int(q.works) == 1, "last": w.count(1 - int(q.own)) == Isles.MANY - 1, "nowhere": home < 0, "others": _others(w, i, home)}
	data.isle["tarmac"] = int(q.tarmac)
	_sky(w, i, plan, o)
	if home >= 0 and not plan in ["guns", "drill"]:
		data["jets"] = Supply.JETS + int(w.d.isles[home].hangar)
	data.isle["gives"] = q.gives
	data.isle["gear"] = Cover.gear(w, i)
	if plan == "shuttle":
		_shuttle(int(w.d.sky_theirs) > 0)
	elif plan in ["sat", "lift"]:
		_launch(plan)
	elif plan == "escort" and o.get("auk", false):
		_sail(w, i)
	elif plan in ["hunt", "escort"]:
		_run(w, plan, i, home)
	elif plan == "bring":
		data.isle["posts"] = Cover.posts(w, i)
		data.isle["way"] = Cover.ways(q.site)[0]
		_bring(w, i)
	elif plan == "move":
		Cover.settle(w, i)
		data.isle["posts"] = Cover.posts(w, i)
		data.isle["way"] = Cover.ways(q.site)[0]
		_move(w, i, from)
	elif plan == "intercept":
		data.isle["posts"] = Cover.posts(w, i)
		data.isle["way"] = Cover.ways(q.site)[0]
		_intercept(w)
	elif w.ours(i):
		Cover.settle(w, i)
		data.isle["posts"] = Cover.posts(w, i)
		data.isle["way"] = Cover.ways(q.site)[Cover.way_taken(w, i)]
		_defend(w, plan)
	else:
		data.isle["with"] = o.get("with", [])
		data["seen"] = int(w.d.sky_ours) > 0              # our satellite has found every gun
		_attack(w, plan)
	if data.has("says"):                              # what the tower says about the weather, before anything else
		data.steps.insert(1, {"say": data.says})


## The time of day and the weather, and how far anybody sees in it. Practice and the rocket wait for a clear sky.
static func _sky(w: Isles, i: int, plan: String, o: Dictionary) -> void:
	var land := w.area(i)
	var days: Array = DAYS[land]
	data["day"] = days[posmod(int(w.d.day) + i, days.size())]
	data["murk"] = 1.0
	for k: String in ["night", "gusts", "says"]:
		data.erase(k)
	if plan in ["drill"] + Supply.CARRIES:
		return
	var sky := w.sky(i)
	var night: bool = o.get("with", []).has("night") or plan in ["sea", "beach", "guns"] and bool(w.d.dark)
	if plan in ["hunt", "escort", "intercept", "bring", "move"]:       # (at first light)
		data["day"] = "polar" if land == "north" else "dawn"
	if sky != "clear":
		data["day"] = (STORM if sky == "storm" else FOG)[land]
		data["says"] = "i56" if sky == "storm" else "i57"
	if night:
		data["night"] = true
		data["day"] = "rain" if sky == "storm" and land != "north" else "night"
		data["says"] = "i59" if w.ours(i) else "i58"
	if sky == "storm":
		data["gusts"] = 1.0
	data["murk"] = minf(SEES[sky], SEES_AT_NIGHT if night else 1.0)


## The rest of the chain, for whoever looks out of the window: [site, whose it is, whether its runway is whole].
static func _others(w: Isles, i: int, from: int) -> Array:
	var out := []
	for k in Isles.MANY:
		if k != i and k != from:
			out.append([w.d.isles[k].site, int(w.d.isles[k].own), w.strip_ok(k)])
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
			data["best"] = "magpie"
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
	steps.append_array([{"say": "i9"}, {"goal": "COVER THE LANDING"}, {"landing": 3 + int(isle.with.has("ship")), "planes": 2 if not data.has("night") else 0, "force": 2 + roundi(guns * 3.0), "destroyer": isle.with.has("destroyer")}])
	data["steps"] = steps + [{"take": true}, {"land": true}, {"win": true}]


static func _defend(w: Isles, plan: String) -> void:
	var isle: Dictionary = data.isle
	if isle.strip:
		data["home"] = data.near
	data["skill"] = clampf(0.22 + 0.06 * int(isle.force) + 0.03 * (int(w.d.no) - 1), 0.2, 0.8)
	data["best"] = "condor"
	if plan == "drill":
		isle["force"] = 3
	var ships := int(isle.force)
	var steps: Array = [{"goal": "TAKE OFF" if data.start == "runway" else "SINK THE LANDING SHIPS"}]
	data["high"] = 520.0
	steps.append({"ours": true})
	if plan == "sea":
		data["from_sea"] = 2600.0
	elif data.start == "air":                         # (its runway is broken)
		data["from_sea"] = 200.0
	if plan in ["guns", "drill"]:
		ships += 1                                    # (somebody who aims himself is worth a ship)
		steps = [{"goal": "MAN THE GUNS" if plan == "guns" else "PRACTICE"}, {"ours": true}, {"man": true}, {"hint": "post"}, {"say": "i31" if plan == "guns" else "i45"}]
	steps.append_array([{"invasion": ships, "far": Cover.START if plan != "sea" else 6400.0, "bombers": 1 + int(ships > 3), "escort": 1 + int(ships > 4)}, {"say": "i20" if Supply.holds_out(w, int(isle.at)) == 2 else "i42"}])
	if data.start == "runway":
		steps.append({"air": true})
	if plan == "drill":
		steps.remove_at(steps.size() - 1)             # (nobody is afraid for the island)
		data["steps"] = steps + [{"goal": "SINK THE PRACTICE SHIPS"}, {"repelled": true}, {"wait": 1.5}, {"win": true}]
		return
	steps.append_array([{"goal": "SINK THE LANDING SHIPS"}, {"repelled": true}, {"wait": 1.0}, {"say": "i23"}])
	if plan != "guns":
		steps.append({"land": true})
	data["steps"] = steps + [{"win": true}]


## An air raid on an island of ours: from its own runway up to them, before they are here.
static func _intercept(w: Isles) -> void:
	var isle: Dictionary = data.isle
	if isle.strip:
		data["home"] = data.near
	data["skill"] = clampf(0.26 + 0.02 * int(w.d.day) + 0.04 * (int(w.d.no) - 1), 0.25, 0.75)
	data["best"] = "peregrine"
	data["high"] = 620.0
	data["steps"] = [{"goal": "TAKE OFF" if data.start == "runway" else "STOP THE BOMBERS"}, {"ours": true}, {"say": "i62"}, {"airraid": Isles.BOMBERS}]
	if data.start == "runway":
		data.steps.append({"air": true})
	else:
		data["from_sea"] = 1200.0
	data.steps.append_array([{"goal": "STOP THE BOMBERS"}, {"stopped": true}, {"wait": 1.0}, {"say": "i64"}, {"land": true}, {"win": true}])


## A supply run: ours on tonight's route, or theirs to an island at the front. Now and then it flies; where there is no open water, always.
static func _run(w: Isles, plan: String, i: int, home: int) -> void:
	var ours := plan == "escort"
	var from := i if ours else Supply.feeds(w, i)
	var to := int(w.d.isles[i].route) if ours else i
	var a := Stage.site_at(w.d.isles[from].site)
	var b := World.near(Stage.site_at(w.d.isles[to].site), a)
	var lane := Convoy.lane(a, b)
	var air := lane.is_empty() or posmod(hash([int(w.d.seed), int(w.d.day), i, plan]), 3) == 0
	if air:
		var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var mid := Vector3(a.x + b.x, 0, a.z + b.z) * 0.5
		lane = [mid - dir * Convoy.SKY * 0.5, mid + dir * Convoy.SKY * 0.5]
	var guns := float(w.d.isles[to if not ours else i].guns) if not ours else clampf(0.30 + 0.05 * int(w.d.day) + 0.08 * (int(w.d.no) - 1), 0.3, 0.9)
	data["spot"] = [(lane[0].x + lane[1].x) * 0.5, (lane[0].z + lane[1].z) * 0.5]
	data["name"] = "CONVOY TO %s" % w.title(to)
	data["best"] = "condor" if not air else "peregrine"
	if air:
		data["no_rotors"] = "THOSE TRANSPORTS ARE FASTER THAN A HELICOPTER"
	data["skill"] = clampf(0.16 + 0.36 * guns + 0.03 * (int(w.d.no) - 1), 0.15, 0.7)
	data.isle["run"] = {"from": from, "to": to, "air": air, "lane": lane, "n": 4 if ours or guns > 0.45 else 3, "guns": guns}
	if i != home:                                     # (from out there it is an island like the others)
		data.isle.others.append([w.d.isles[i].site, int(w.d.isles[i].own), w.strip_ok(i)])
	data["steps"] = [{"goal": "TAKE OFF" if data.start == "runway" else "FIND THE CONVOY"}, {"say": ("i52" if air else "i51") if ours else ("i48" if air else "i47")}]
	if data.start == "runway":
		data.steps.append({"air": true})
	data.steps.append_array([{"goal": "FLY TO THE CONVOY"}, {"trip": 4000.0}, {"run": "ours" if ours else "theirs"},
		{"goal": "BRING THEM THROUGH" if ours else ("SHOOT DOWN THE TRANSPORTS" if air else "SINK THE SUPPLY SHIPS")}, {"through": true}, {"wait": 1.0}, {"say": "i53" if ours else "i49"}, {"land": true}, {"win": true}])


## STORK with its crates to an island of ours that is cut off: theirs lie all round it, and they have seen it start.
static func _bring(w: Isles, i: int) -> void:
	var hard := clampf(0.24 + 0.03 * int(w.d.day) + 0.04 * (int(w.d.no) - 1), 0.25, 0.7)
	data.merge({"only": ["stork"], "best": "stork", "skill": hard, "name": w.title(i)}, true)
	data["steps"] = [{"goal": "TAKE OFF"}, {"ours": true}, {"say": "st5"}, {"air": true}, {"goal": "FLY TO %s" % data.name}, {"trip": 4300.0}, {"goal": "CRATES TO THE RUNWAY"},
		{"foes": {"viper": 1 + roundi(hard * 2.0)}, "side": "around", "far": 3000}, {"k": "crates", "of": int(Supply.by_air(w, i)[1])}, {"wait": 1.0}, {"say": "st6"}, {"land": true}, {"win": true}]


## HORNBILL and one of our own guns: from where there are enough of them to where somebody needs one.
static func _move(w: Isles, i: int, from: int) -> void:
	Cover.settle(w, from)
	var all := Cover.posts(w, from)
	data.isle["stock"] = Supply.claw_stock(w, i, from).map(func(n: int) -> Array: return [all[n][0], all[n][1], all[n][2], n])
	data.merge({"only": ["hornbill"], "best": "hornbill", "skill": clampf(0.20 + 0.03 * int(w.d.day) + 0.04 * (int(w.d.no) - 1), 0.2, 0.6), "name": w.title(i)}, true)
	data["steps"] = [{"goal": "TAKE OFF"}, {"ours": true}, {"k": "stand"}, {"say": "hb3"}, {"air": true}, {"goal": "PICK UP ONE OF OUR GUNS"}, {"k": "hang"}, {"goal": "FLY TO %s" % data.name}, {"trip": 2600.0},
		{"goal": "SET IT DOWN WHERE YOU WANT IT"}, {"foes": {"viper": 1}, "side": "around", "far": 3000}, {"k": "stands"}, {"wait": 1.0}, {"say": "hb4"}, {"land": true}, {"win": true}]


## The same with GREAT AUK: the long way round, through the open sea next to that land. As long as BEHEMOTH is afloat it comes last.
static func _sail(w: Isles, i: int) -> void:
	var to := int(w.d.isles[i].route)
	var lane: String = {"desert": "blue", "north": "ice", "jungle": "rain"}.get(w.area(i), "")
	if lane == "":
		lane = SeaFight.ORDER[posmod(hash([int(w.d.seed), int(w.d.day), i]), 3)]
	var l: Dictionary = SeaFight.LANES[lane]
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(w.d.seed), int(w.d.day), i, "sea"])
	var deck: Array = (l.deck as Array).duplicate()
	for k in range(deck.size() - 1, 0, -1):           # (a shuffle that belongs to the day)
		var j := r.randi() % (k + 1)
		var was: String = deck[k]
		deck[k] = deck[j]
		deck[j] = was
	deck = deck.slice(0, 4)
	if deck[0] == "cruiser":
		deck.reverse()
	if w.sky(i) != "clear":                           # (planes stay on the ground)
		deck = deck.map(func(k: String) -> String: return {"skimmers": "subs", "divers": "destroyers"}.get(k, k))
	data.merge({"name": "GREAT AUK TO %s" % w.title(to), "start": "air", "only": ["auk"], "best": "auk", "jets": 1, "wing": false, "par": 460, "sea": lane, "spot": [(l.mid as Vector2).x, (l.mid as Vector2).y],
		"skill": clampf(0.30 + 0.03 * int(w.d.day) + 0.06 * (int(w.d.no) - 1), 0.3, 0.8), "brief": "GREAT AUK takes %d transports to %s, the long way round." % [5, w.title(to)]}, true)
	data.erase("out")
	data.isle["run"] = {"from": i, "to": to, "air": false, "n": 5, "auk": float(w.d.auk), "big": bool(w.d.big)}
	SeaFight.plan = {"lane": lane, "sky": [data.day, data.murk, data.has("night"), {"clear": "CLEAR SKY", "storm": "STORM", "fog": "FOG"}[w.sky(i)]], "deck": deck}
	data["steps"] = [{"s": "begin", "ships": 5, "deck": deck}, {"goal": "BRING THE CONVOY THROUGH"}, {"wait": 1.0}, {"say": "a02"}, {"wait": 2.0}, {"s": "help"}, {"s": "chosen"}, {"s": "through"},
		{"goal": "THEY ARE THROUGH"}, {"s": "last"}, {"wait": 5.0}, {"win": true}]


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


## The small shuttle, from there and back to the runway of the same island: the sortie's own steps, with something else to do up there. theirs: they have a
## satellite, and ours brings a little engine that pushes it down; otherwise it leaves one of ours. One try, as with the rocket.
static func _shuttle(theirs: bool) -> void:
	var its: Dictionary = Sorties.LIST.filter(func(s: Dictionary) -> bool: return s.id == "shuttle")[0]
	data.merge({"start": "air", "home": data.near, "day": its.day, "clouds": its.clouds, "wing": false, "only": ["x37b"], "best": "x37b", "par": 660, "jets": 1, "skill": 0.1}, true)
	data.erase("out")
	data.isle["theirs"] = theirs
	var all: Array = its.steps
	var at := func(what: String) -> int: return all.find_custom(func(s: Dictionary) -> bool: return s.get("k", "") == what)
	var night: int = all.find_custom(func(s: Dictionary) -> bool: return s.get("k", "") == "until" and float(s.at) > 0.4)
	var steps: Array = all.slice(0, at.call("open") + 1)
	if theirs:
		steps.append_array([{"goal": "ROUND TO THEIR SATELLITE"}, {"hint": "kit_x37b_time"}, {"k": "until", "at": 0.14}, {"k": "meet"}, {"say": "i66"}, {"goal": "PUT OUR ENGINE ON THEIR SATELLITE"}, {"hint": "kit_x37b_jets"},
			{"k": "bring"}, {"say": "i67"}, {"k": "far"}, {"goal": "ONCE ROUND THE EARTH"}, {"hint": "kit_x37b_time"}])
	else:
		steps.append_array(all.slice(at.call("open") + 1, at.call("until")))
	steps.append_array(all.slice(night))
	data["steps"] = steps.filter(func(s: Dictionary) -> bool: return s.get("say", "") != "ka").map(func(s: Dictionary) -> Dictionary:
		return {"kb": {"say": "i65"}, "kf": {"say": "i68"}}.get(s.get("say", ""), s))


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
