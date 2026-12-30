extends Node
## Plays the island war's rules without flying: res://dev/look_isles.tscn -- [--wars 1000] [--skill 0.8] [--lay 6] [--who command]
## --shuttle 0.4: how often he sends the small shuttle when he could (0 = never).
## Every order is won with that chance. who: "command" = it builds everything and never launches a rocket, "player" = he builds, asks for support and
## launches, "nothing" = nobody ever builds, "old" = a war from version 1.4 goes on. Prints how long the wars are, how they end, and some layouts. (It needs no picture: --headless.)

var a: PackedStringArray


func _arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	seed(int(_arg("--seed", "5")))
	hunts = float(_arg("--hunts", "0.22"))
	escorts = float(_arg("--escorts", "0.15"))
	shuttles = float(_arg("--shuttle", "0.4"))
	_proofs()
	for n in int(_arg("--lay", "3")):
		var w := Isles.fresh(1, 1000 + n)
		for i in Isles.MANY:
			var q: Dictionary = w.d.isles[i]
			print("ISLES layout %d  %d %-13s %6.1f %6.1f km  guns %.2f%s%s%s  beside %s" % [n, i, w.title(i), w.place(i).x / 1000.0, w.place(i).y / 1000.0, q.guns, "  FACTORY" if int(q.works) == 1 else "", "  HEADQUARTERS" if q.head else "", "  " + str(q.gives).to_upper() if q.gives != "" else "", w.beside(i)])
	for who: String in ([_arg("--who", "")] if a.has("--who") else ["command", "player", "nothing", "old"]):
		print("ISLES --- %s" % who)
		for skill: float in ([float(_arg("--skill", "0"))] if a.has("--skill") else [1.0, 0.85, 0.7, 0.5, 0.3]):
			_many(skill, int(_arg("--wars", "1000")), who)
	get_tree().quit()


const GUNS_COUNT := 0.4           # an attack on an island without guns is that much likelier to go well than one on a fortress (a guess)
static var hunts := 0.22          # how often he flies a supply run instead of an attack (--hunts, --escorts)
static var escorts := 0.15
static var shuttles := 0.4        # ... and the small shuttle instead of a satellite or supplies (always, if theirs is up there)
var wrong := 0


func _is(what: String, ok: bool) -> void:
	if not ok:
		wrong += 1
		print("ISLES WRONG: ", what)


## OWL (kit_owl.gd) finds out where they come next, and there they come; from a save as well, and one from before knows nothing of it.
func _owl_proofs() -> void:
	var known := 0
	var kept := 0
	var in_time := 0
	for n in 200:
		var w := Isles.fresh(1, 5000 + n)
		for i in w.beside(0):
			w.d.isles[i].own = Isles.OURS
			break
		var says := w.after({"at": 0, "plan": "wait"}, {"owl": true})
		if int(w.d.raid) >= 0:
			_is("an attack that has just been planned is known two days before", w.hit() == int(w.d.raid) and int(w.d.seen_to) == int(w.d.day))
			continue
		var there := w.next_hit()
		known += int(there >= 0 and says.any(func(l: Array) -> bool: return (l[0] as String).begins_with("OWL")))
		var again: Isles = Isles.from_save(JSON.parse_string(JSON.stringify(w.d)))
		_is("what OWL has seen is in the save", again != null and again.next_hit() == there and again.next_in() == w.next_in())
		var day := int(w.d.day) + w.next_in() - 2
		var ships := w.next_force()
		var dark: bool = w.d.next_dark
		for k in 12:
			if int(w.d.raid) >= 0:
				break
			w.after({"at": 0, "plan": "wait"}, {})
		kept += int(int(w.d.raid) == there and bool(w.d.dark) == dark and int(w.d.next) == -1)
		in_time += int(int(w.d.day) == day and absi(int(w.d.force) - ships) <= 1)      # (one ship more, if they get a satellite meanwhile)
	print("ISLES OWL: knows the next attack in %d wars, %d came where and when in the day it said, %d on that day and with so many ships" % [known, kept, in_time])
	_is("OWL knows where they come next (%d of %d came there, %d on the day)" % [kept, known, in_time], known > 100 and kept == known and in_time == known)
	var old: Dictionary = JSON.parse_string(JSON.stringify(Isles.fresh(1, 77).d))
	for k: String in ["seen_to", "next", "next_dark"]:
		old.erase(k)
	var mended: Isles = Isles.from_save(old)
	_is("a war from before OWL goes on", mended != null and mended.next_hit() == -1 and int(mended.d.seen_to) == 0 and mended.d.next_dark == false)


## What once was wrong, and must not be again.
func _proofs() -> void:
	_owl_proofs()
	var w := Isles.fresh(1, 1000)
	for q: Dictionary in w.d.isles:
		q.own = Isles.OURS
		q.gives = ""
		q.works = 0
		q.posts = []
		q.route = -1
		q.crates = 0
		q.oil = 0
		q.fuel = 0
	var hub := 0
	for i in Isles.MANY:
		if w.beside(i).size() > w.beside(hub).size():
			hub = i
	w.d.isles[hub].crates = 8
	for k in w.beside(hub):
		w.d.isles[k].crates = 4
		w.d.isles[k].route = hub
	var sum := func() -> int: return w.d.isles.reduce(func(n: int, q: Dictionary) -> int: return n + int(q.crates), 0)
	var before: int = sum.call()
	Supply._convoys(w, RandomNumberGenerator.new(), [])
	_is("convoys to the same island lose nothing (%d before, %d after)" % [before, sum.call()], before == sum.call() and int(w.d.isles[hub].crates) == 12)
	var a: Dictionary = w.d.isles[1]
	a.posts = [["depot", 100, 100], ["flak", 200, 200]]
	a.crates = 20
	Supply.remove(w, 1, 0)
	_is("a depot taken down takes no crates along", int(a.crates) == 20 and a.posts.size() == 1)
	Supply.remove(w, 1, 0)
	_is("nor does a gun", int(a.crates) == 20)
	w.d.force = 0
	var calm := w.alone(1)
	w.d.force = 3
	_is("the odds before the first attack are those of three ships", is_equal_approx(calm, w.alone(1)))
	var says := []
	for q: Dictionary in w.d.isles:
		q.crates = 12
	w.d.isles[2].gives = "launch"
	w.d.isles[2].fuel = 9
	Supply.launched(w, "lift", true, false, says)
	_is("supplies that find no room are not announced", not (says[0][0] as String).contains("CAME DOWN"))
	a.posts = [["depot", 100, 100]]
	a.strip = 0.0
	_is("with a depot repairs take one day", w.days(1, "strip") == 1)
	a.posts = []
	_is("without one they take two", w.days(1, "strip") == 2)
	a.works = 1
	w.d.raid = 1
	w.d.raid_in = 1
	w.d.isles[7].own = Isles.THEIRS
	says = w.after({"at": 1, "plan": "beach"}, {"won": true, "works": true, "posts": []})
	_is("a factory bombed in a defense is burnt", int(a.works) == 2 and says.any(func(l: Array) -> bool: return (l[0] as String).begins_with("THEY BURNT") and l[1] == "bad"))
	w.d.raid = 1
	w.d.raid_in = 2
	says = w.after({"at": 7, "plan": "blind"}, {"won": true, "ships": 3})
	_is("nobody gathers when the war is won", w.d.over == "won" and not says.any(func(l: Array) -> bool: return (l[0] as String).contains("GATHERING")))
	_runs()
	_shuttle()
	print("ISLES proofs: %s" % ("all right" if wrong == 0 else "%d WRONG" % wrong))


## The small shuttle: what it costs the first time and once it has come home, what it does with their satellite and with ours, and a war from before it.
func _shuttle() -> void:
	var w := Isles.fresh(1, 5)
	for q: Dictionary in w.d.isles:
		q.gives = ""
	var at: Dictionary = w.d.isles[0]
	at.merge({"gives": "launch", "fit": 1.0, "strip": 1.0, "fuel": 5, "crates": 3}, true)
	w.d.pad = 1
	_is("five fuel are not enough for a satellite, but for the shuttle", Supply.why_no_launch(w) != "" and Supply.why_no_launch(w, "shuttle").begins_with("A NEW SHUTTLE TAKES 4 CRATES"))
	at.crates = 5
	_is("with crates to build it, it can go", Supply.why_no_launch(w, "shuttle") == "" and w.plans(0).has("shuttle") and not w.plans(0).has("sat"))
	at.strip = 0.0
	_is("not without a runway to come back to", Supply.why_no_launch(w, "shuttle") != "")
	at.strip = 1.0
	w.d.sky_ours = 0
	w.d.sky_theirs = 0
	w.after({"at": 0, "plan": "shuttle"}, {"won": true, "up": true, "did": true})
	_is("it leaves a satellite for two days, and costs 4 fuel and 4 crates", int(w.d.sky_ours) == 2 and int(at.fuel) == 1 and int(at.crates) == 1 and Supply.has_shuttle(w) and int(w.d.pad) == 3 and int(w.d.day) == 1)
	at.fuel = 9
	at.crates = 0
	w.d.pad = 1
	_is("home again, the next one costs only fuel", Supply.price(w, "shuttle") == [4, 0] and Supply.why_no_launch(w, "shuttle") == "")
	w = Isles.from_save(JSON.parse_string(JSON.stringify(w.d)))
	_is("the save keeps it", w != null and Supply.has_shuttle(w))
	var told: Dictionary = JSON.parse_string(JSON.stringify(w.d))
	_is("and everything else as it was", JSON.stringify(Isles.from_save(told).d, "", true) == JSON.stringify(told, "", true))
	w.d.sky_theirs = 2
	w.after({"at": 0, "plan": "shuttle"}, {"won": false, "up": true, "did": true})
	_is("theirs falls, ours stays as it was, and a lost shuttle has to be built again", int(w.d.sky_theirs) == 0 and int(w.d.sky_ours) == 2 and not Supply.has_shuttle(w) and int(w.d.pad) == 4 and Supply.price(w, "shuttle") == [4, 4])
	w.d.isles[0].fuel = 9
	w.d.isles[0].crates = 6
	w.after({"at": 0, "plan": "shuttle"}, {"won": false, "up": false})
	_is("a rocket that bursts takes it along", int(w.d.isles[0].fuel) == 5 and int(w.d.isles[0].crates) == 2 and int(w.d.sky_ours) == 2 and not Supply.has_shuttle(w))
	w = Isles.from_save(_as_before(w))
	_is("a war from before it goes on without one", w != null and int(w.d.shuttle) == 0)


## STORK: an island taken by paratroopers holds a little less than one three ships came to, and crates by air come out of a store of ours.
func _by_air() -> void:
	var got := []
	for res: Dictionary in [{"won": true, "ships": 3, "planes": 2}, {"won": true, "ships": 0, "planes": 0, "men": 44, "crates": 8}, {"won": true, "ships": 0, "planes": 0, "men": 21, "crates": 0}]:
		var w := Isles.fresh(1, 5)
		Supply.let_command(w, false)
		var i: int = w.beside(0)[0]
		w.after({"at": i, "plan": "low"}, res)
		got.append([w.ours(i), w.d.isles[i].posts.size(), int(w.d.isles[i].crates)])
	_is("taken from the air it is ours, with fewer guns than by ship %s" % str(got), got[0] == [true, 4, 6] and got[1] == [true, 3, 7] and got[2] == [true, 2, 2])
	var w := Isles.fresh(1, 5)
	Supply.let_command(w, false)
	var at := -1
	for i in range(1, Isles.MANY):
		if not i in w.beside(0):
			at = i
	w.d.isles[0].crates = 6
	_is("nobody flies crates to an island that is not ours", Supply.by_air(w, at).is_empty())
	w.d.isles[at].own = Isles.OURS
	w.d.isles[at].crates = 0
	_is("cut off: what Haven has, six", Supply.by_air(w, at) == [0, 6])
	_is("Haven is beside nobody of ours either, but it needs none it hasn't got", Supply.by_air(w, 0).is_empty())
	var all := func() -> int: return w.d.isles.reduce(func(n: int, q: Dictionary) -> int: return n + int(q.crates), 0)
	var was: int = all.call()
	var says := w.after({"at": at, "plan": "bring"}, {"won": true, "crates": 4})
	_is("four of six come down: two are lost, none is made (%d, %d)" % [was, all.call()], int(w.d.isles[at].crates) == 4 and int(w.d.isles[0].crates) == 0 and all.call() == was - 2 and says[0] == ["4 OF 6 CRATES CAME DOWN ON %s" % w.title(at), "good"])
	_is("it takes no day, but there is one supply run a day", int(w.d.day) == 1 and not Supply.may_run(w))
	w.d.isles[0].crates = 6
	for k in w.beside(at):
		w.d.isles[k].own = Isles.OURS
	_is("with one of ours beside it the convoys do that", Supply.by_air(w, at).is_empty())
	var again := Isles.from_save(JSON.parse_string(JSON.stringify(w.d)))
	_is("nothing new has to be in a save", again != null and JSON.stringify(again.d, "", true) == JSON.stringify(Isles.from_save(JSON.parse_string(JSON.stringify(again.d))).d, "", true))


## GREAT AUK: what she costs, what she brings, what stays broken, and that a war from before her goes on.
func _battleship() -> void:
	var w := Isles.fresh(1, 5)
	Supply.let_command(w, false)
	var to: int = w.beside(0)[0]
	w.d.isles[to].own = Isles.OURS
	w.d.isles[to].posts = [["depot", 100, 100]]
	for q: Dictionary in w.d.isles:
		q.crates = 0
		q.fuel = 0
	Supply.send(w, 0, to)
	w.d.isles[0].crates = 12
	w.d.isles[0].fuel = 2
	_is("two fuel are not enough for the battleship", Supply.why_no_auk(w) == "SHE NEEDS 3 FUEL, WE HAVE 2")
	w.d.isles[to].fuel = 2
	_is("fuel counts wherever it lies on our islands", Supply.why_no_auk(w) == "")
	_is("and what she burns herself is not sent", not (Supply.auk_load(w, 0)[1] as Dictionary).has("fuel") or int(Supply.auk_load(w, 0)[1].fuel) <= 1)
	w.d.raid = 0
	w.d.raid_in = 2
	w.d.force = 4
	var says := w.after({"at": 0, "plan": "escort", "auk": true}, {"won": true, "of": 5, "ships": 5, "auk": 0.30, "sunk": true})
	_is("she brings three times the load, for three fuel", int(w.d.isles[to].crates) == 12 and Supply.all_fuel(w) == 1)
	_is("BEHEMOTH is gone, and their landing is smaller", not w.d.big and int(w.d.force) == 3 and says.any(func(l: Array) -> bool: return (l[0] as String).begins_with("BEHEMOTH")))
	w.d.isles[0].fuel = 9
	_is("hurt like that she stays in dock for a day", Supply.why_no_auk(w) == "SHE IS IN DOCK FOR 1 MORE DAY")
	w.d.raid = -1
	w.after({"at": 0, "plan": "wait"}, {})
	_is("the dock mends her, a bit every night", absf(float(w.d.auk) - 0.42) < 0.001 and Supply.why_no_auk(w) == "")
	w.after({"at": 0, "plan": "escort", "auk": true}, {"won": false, "of": 5, "ships": 1, "auk": 0.0, "sunk": false})
	w.after({"at": 0, "plan": "wait"}, {})
	_is("sunk, she is gone for this war", float(w.d.auk) == 0.0 and not Supply.auk_here(w))
	var old: Dictionary = Isles.fresh(1, 5).d
	old.erase("auk")
	old.erase("big")
	var again := Isles.from_save(JSON.parse_string(JSON.stringify(old)))
	_is("a war from before gets a battleship", again != null and float(again.d.auk) == 1.0 and again.d.big)


## Supply runs and practice: what they do to the war, and what not.
func _runs() -> void:
	var w := Isles.fresh(1, 5)
	Supply.let_command(w, false)
	var to: int = w.beside(0)[0]
	w.d.isles[to].own = Isles.OURS
	w.d.isles[to].posts = [["flak", 100, 100]]
	for q: Dictionary in w.d.isles:
		q.crates = 0
		q.fuel = 0
	w.d.isles[0].crates = 8
	w.d.isles[to].works = 0
	Supply.send(w, 0, to)
	_is("a convoy takes four crates, with us beside it eight", int(Supply.load_of(w, 0)[1].crates) == 4 and int(Supply.load_of(w, 0, true)[1].crates) == 8)
	w.d.anger = 0.0
	var says := w.after({"at": 0, "plan": "escort"}, {"won": true, "of": 4, "ships": 3})
	_is("three of four ships bring three quarters of it", int(w.d.isles[to].crates) == 6 and int(w.d.day) == 1 and says.any(func(l: Array) -> bool: return (l[0] as String).begins_with("6 CRATES REACHED")))
	_is("and Haven has sent it all, the day is still to come, and there is no second run", int(w.d.isles[0].crates) == 0 and not Supply.may_run(w))
	w.d.isles[0].crates = 6
	w.d.isles[to].crates = 0
	w.after({"at": 0, "plan": "wait"}, {})
	_is("nor does that route run again in the night after", int(w.d.isles[to].crates) == 0 and int(w.d.day) == 2 and Supply.may_run(w))
	w.d.isles[0].crates = 8
	w.d.isles[to].crates = 0
	says = w.after({"at": 0, "plan": "escort"}, {"won": false, "of": 4, "ships": 1})
	_is("a convoy that is mostly lost still brings what is afloat", int(w.d.isles[to].crates) == 2 and says[0][0] == "WE LOST MOST OF THE CONVOY")
	w = Isles.fresh(1, 5)
	var at := -1
	for i in Isles.MANY:
		if not w.ours(i) and w.front(i) and Supply.feeds(w, i) >= 0:
			at = i
	w.d.isles[at].guns = 0.6
	w.d.anger = 0.5
	var day := int(w.d.day)
	says = w.after({"at": at, "plan": "hunt"}, {"won": true, "of": 4, "ships": 4})
	_is("an island without supplies has fewer guns, and they are slower to attack", float(w.d.isles[at].guns) < 0.42 and float(w.d.anger) < 0.45 and int(w.d.day) == day and not Supply.may_run(w))
	var was := JSON.stringify(w.d)
	says = w.after({"at": 0, "plan": "drill"}, {"won": true, "of": 4, "through": 1, "posts": [0, 1, 2]})
	_is("practice changes nothing", JSON.stringify(w.d) == was and says[0][0] == "3 OF 4 SHIPS STOPPED")
	_battleship()
	_by_air()
	_steps()
	_skies()
	_raids()


## The weather: the same for the same war, every kind of it comes, and what it does to ships and convoys.
func _skies() -> void:
	var seen := {}
	var kept := 0
	for n in 60:
		var w := Isles.fresh(1, 4000 + n)
		_same = _same and w.sky(3) == "clear"
		for day in range(2, 30):
			w.d.day = day
			for i in Isles.MANY:
				seen[w.sky(i)] = seen.get(w.sky(i), 0) + 1
				_same = _same and w.sky(i) == Isles.new(w.d.duplicate(true)).sky(i) and w.sky(i, 1) == _next_sky(w, i)
	_is("the first day is clear, the forecast is right, and the same war has the same weather", _same)
	var all: float = seen.clear + seen.storm + seen.fog
	_is("about one day in five is a storm, one in seven fog", absf(seen.storm / all - 0.18) < 0.05 and absf(seen.fog / all - 0.15) < 0.05)
	for n in 400:
		var w := Isles.fresh(1, 9000 + n)
		w.d.day = 5
		w.d.raid = 0
		w.d.raid_in = 2
		w.d.anger = 0.0
		if w.sky(0, 1) != "storm":
			continue
		kept += 1
		var says := w.after({"at": 0, "plan": "wait"}, {})
		if int(w.d.raid_in) != 2 or int(w.d.raid) != 0 or not says.any(func(l: Array) -> bool: return (l[0] as String).begins_with("THE STORM KEEPS")):
			_is("a storm keeps their ships away", false)
			return
	_is("a storm keeps their ships away for a day (%d times)" % kept, kept > 20)
	var f := Isles.fresh(1, 5)
	f.d.isles[f.beside(0)[0]].own = Isles.OURS
	for day in range(2, 60):
		f.d.day = day
		if f.sky(0) == "fog":
			_is("nobody finds a convoy in the fog", Supply.risk(f, 0, f.beside(0)[0]) == 0.0)
			return


## Air raids: announced the evening before, met or left to the guns, and what they cost.
func _raids() -> void:
	var told := 0
	var good := true
	for n in 300:
		var w := Isles.fresh(1, 7000 + n)
		w.d.day = 6
		w.d.isles[w.beside(0)[0]].own = Isles.OURS
		var says := w.after({"at": 0, "plan": "wait"}, {})
		var at := int(w.d.bombers)
		if at >= 0:
			told += 1
			good = good and w.ours(at) and w.sky(at) == "clear" and at != int(w.d.raid) and says.any(func(l: Array) -> bool: return (l[0] as String).begins_with("BOMBERS ARE GETTING READY"))
	_is("bombers are announced for an island of ours, in good weather (%d of 300 nights)" % told, good and told > 40 and told < 130)
	var w := Isles.fresh(1, 5)
	var q: Dictionary = w.d.isles[0]
	q.hangar = 2
	q.crates = 10
	q.posts = []
	w.d.bombers = 0
	var says := w.after({"at": 0, "plan": "intercept"}, {"won": true, "of": 4, "ships": 3})
	_is("met: one that gets through costs two crates, and the day is still to come", int(q.crates) == 8 and int(q.hangar) == 2 and w.strip_ok(0) and int(w.d.day) == 1 and int(w.d.bombers) == -1 and not Supply.may_run(w))
	w.d.bombers = 0
	says = []
	w._bombed(0, 4, says)
	_is("four break the runway and a hangar", not w.strip_ok(0) and int(q.hangar) == 1 and int(q.crates) == 0)
	_is("an island without guns stops hardly any, one with flak and launchers most", w.umbrella(0) < 0.15)
	q.posts = [["flak", 1, 1], ["flak", 1, 1], ["flak", 1, 1], ["flak", 1, 1], ["sam", 1, 1], ["sam", 1, 1], ["radar", 1, 1], ["power", 1, 1]]
	_is("... with them", w.umbrella(0) > 0.65)


var _same := true


static func _next_sky(w: Isles, i: int) -> String:
	var v := Isles.new(w.d.duplicate(true))
	v.d.day = int(v.d.day) + 1
	return v.sky(i)


## Better guns, a harder runway, bigger hangars; ranks.
func _steps() -> void:
	var w := Isles.fresh(1, 5)
	var q: Dictionary = w.d.isles[0]
	q.posts = [["flak", 100, 100], ["coast", 300, 100], ["power", 500, 100]]
	q.crates = 12
	var before := Supply.strength(w, 0)
	_is("two steps for the coast gun, five crates, and no third", Supply.improve(w, 0, 1) and Supply.improve(w, 0, 1) and not Supply.improve(w, 0, 1) and int(q.crates) == 7 and Supply.level(q.posts[1]) == 3)
	_is("a generator can't be made better", Supply.why_not_better(w, 0, 2) != "" and not Supply.improve(w, 0, 2))
	_is("the island is stronger for it", is_equal_approx(Supply.strength(w, 0) - before, 0.16 * 0.8))
	_is("the runway: three crates, then five", Supply.extend(w, 0, "tarmac") and int(q.crates) == 4 and not Supply.extend(w, 0, "tarmac"))
	q.crates = 5
	Supply.extend(w, 0, "tarmac")
	q.strip = 0.0
	_is("a very hard one is repaired overnight", int(q.tarmac) == 2 and w.days(0, "strip") == 1)
	var again := Isles.from_save(JSON.parse_string(JSON.stringify(w.d)))
	_is("the save keeps all of it", again != null and Supply.level(again.d.isles[0].posts[1]) == 3 and Supply.level(again.d.isles[0].posts[0]) == 1 and int(again.d.isles[0].tarmac) == 2)
	w.d.isles[0].tarmac = 99.0
	w.d.isles[0].posts[0] = ["flak", 1, 1, 99]
	again = Isles.from_save(JSON.parse_string(JSON.stringify(w.d)))
	_is("nonsense in a save does no harm", int(again.d.isles[0].tarmac) == 2 and Supply.level(again.d.isles[0].posts[0]) == 3)
	w._falls(0, [])
	_is("a lost island keeps nothing of it", int(q.tarmac) == 0 and int(q.hangar) == 0 and q.posts.is_empty())
	_is("ranks go up one by one", Ranks.rank(0) == 0 and Ranks.rank(299) == 0 and Ranks.rank(300) == 1 and Ranks.rank(1000000) == Ranks.LIST.size() - 1 and is_equal_approx(Ranks.way(550), 0.5))
	_is("a lost flight counts a little, practice hardly at all", Ranks.earned({"sortie": 1, "won": false, "kills": 2}) == 33 and Ranks.earned({"sortie": Sorties.ISLE, "won": true, "grade": "S", "kills": 9}, "drill") == 10)
	_is("three planes are earned, one at a time", [Ranks.new_planes(0, 1600).size(), Ranks.new_planes(1600, 4500).size(), Ranks.new_planes(4500, 7000).size()] == [1, 1, 1])


func _many(skill: float, wars: int, who: String) -> void:
	var ends := {}
	var days := []
	var flown := []
	var defended := 0
	var alone := 0
	var bad := 0
	var stats := {"built": 0, "better": 0, "runs": 0, "raids": 0, "sat": 0, "lift": 0, "shuttle": 0, "down": 0, "landed": 0, "support": 0, "sunk": 0, "theirs": 0, "crates": 0, "fuel": 0, "strong": 0.0, "nights": 0, "dark": 0, "auk": 0, "auk_lost": 0, "first": 0, "firsts": 0}
	for n in wars:
		var w := Isles.fresh(1 + n % 4, n * 7 + 3)
		if who == "old":
			w = Isles.from_save(_as_before(w))
		var launched := false
		for guard in 400:
			if w.over():
				break
			if who == "nothing":
				Supply.let_command(w, false)
			elif who == "player":
				_build(w, stats)
			var o := choose(w) if who != "player" else choose_all(w)
			var way: String = o.plan
			var won := randf() < skill + (GUNS_COUNT * (0.5 - float(w.d.isles[o.at].guns)) if way in ["blind", "cut", "low"] else 0.0)
			if way in Supply.CARRIES:
				stats[way] += 1
				stats.down += int(way == "shuttle" and int(w.d.sky_theirs) > 0)
				stats.landed += int(won)
				if not launched:
					stats.first += int(w.d.day)
					stats.firsts += 1
					launched = true
			stats.support += o.get("with", []).size()
			won = won or randf() < 0.25 * o.get("with", []).filter(func(k: String) -> bool: return k != "night").size()
			if Supply.pad(w) >= 0:
				stats.fuel += int(w.d.isles[Supply.pad(w)].fuel)
			for i in Isles.MANY:
				if w.ours(i) and w.front(i):
					stats.nights += 1
					stats.strong += Supply.strength(w, i)
					stats.crates += int(w.d.isles[i].crates)
					stats.dark += int(not Supply.lit(w, i))
			var mine_before := w.count(Isles.OURS)
			if way in ["sea", "beach", "guns"]:
				defended += 1
			elif w.hit() >= 0 and not way in ["hunt", "escort", "intercept"] + Supply.CARRIES:
				alone += 1
			var gone := []
			if way in ["sea", "beach", "guns"]:
				for k in w.d.isles[o.at].posts.size():
					if randf() < (0.12 if won else 0.5):
						gone.append(k)
			var run := way in ["hunt", "escort", "intercept"]
			stats.raids += int(way == "intercept")
			stats.runs += int(run)
			var her := {}
			if o.get("auk", false):                      # she comes back hurt, now and then not at all
				stats.auk += 1
				her = {"auk": maxf(float(w.d.auk) - randf_range(0.1, 0.6), 0.0), "sunk": randf() < 0.4}
				stats.auk_lost += int(her.auk <= 0.0)
			for l: Array in w.after(o, {"won": won, "of": 4, "ships": randi_range(3, 4) if won else randi_range(0, 2)}.merged(her) if run else {"posts": gone, "up": true, "site": way in ["blind", "cut", "low"] and randf() < 0.15, "won": won, "ships": randi_range(1, 3), "planes": randi_range(0, 2), "guns": randf_range(0.6, 1.0) if won else randf_range(0.0, 0.7),
				"works": way == "raid" and won or randf() < 0.2, "cut": way == "cut" and (won or randf() < 0.7)}):
				stats.sunk += int((l[0] as String).begins_with("THEY SANK"))
				stats.theirs += int((l[0] as String).begins_with("THEY HAVE LAUNCHED"))
			w = Isles.from_save(JSON.parse_string(JSON.stringify(w.d)))      # (as if the game had been closed in between)
			if w == null:
				print("ISLES THE SAVE WAS REFUSED")
				return
			bad += int(w.count(0) + w.count(1) != Isles.MANY or absi(w.count(Isles.OURS) - mine_before) > 2 or not _sound(w))
		var end: String = w.d.over if w.over() else "ENDLESS"
		ends[end] = ends.get(end, 0) + 1
		days.append(int(w.d.day))
		flown.append(int(w.d.flown))
	days.sort()
	flown.sort()
	var at := func(l: Array, k: float) -> int: return l[int(l.size() * k)]
	print("ISLES skill %.2f  %s  days %d / %d / %d  flown %d / %d / %d (tenth, middle, ninetieth)  defended %d  left to command %d  broken %d" % [skill, ends, at.call(days, 0.1), at.call(days, 0.5), at.call(days, 0.9),
		at.call(flown, 0.1), at.call(flown, 0.5), at.call(flown, 0.9), defended, alone, bad])
	var per := 1.0 / wars
	print("      each war: front islands %.2f strong, %.1f crates lying there, %.0f%% dark; built by hand %.1f, made better %.1f; supply runs %.1f, air raids met %.1f; support %.1f; satellites %.1f, lifts %.1f, the shuttle %.1f (%.2f of them against theirs), home again %.1f, first launch on day %.1f; convoys sunk %.1f; their rockets %.1f; fuel at the site %.1f; battleship out %.1f, lost %.2f" % [
		stats.strong / maxf(stats.nights, 1.0), stats.crates / maxf(stats.nights, 1.0), 100.0 * stats.dark / maxf(stats.nights, 1.0), stats.built * per, stats.better * per, (stats.runs - stats.raids) * per, stats.raids * per, stats.support * per, stats.sat * per, stats.lift * per, stats.shuttle * per, stats.down * per, stats.landed * per,
		stats.first / maxf(stats.firsts, 1.0), stats.sunk * per, stats.theirs * per, stats.fuel / maxf(days.reduce(func(x: int, y: int) -> int: return x + y, 0), 1.0), stats.auk * per, stats.auk_lost * per])


## A war the way version 1.4 saved it.
static func _as_before(w: Isles) -> Dictionary:
	var war: Dictionary = JSON.parse_string(JSON.stringify(w.d))
	for k: String in ["raid_in", "sky_ours", "sky_theirs", "pad", "auto", "auto_routes", "shuttle"]:
		war.erase(k)
	for q: Dictionary in war.isles:
		for k: String in ["gives", "fit", "crates", "oil", "fuel", "route", "posts", "tarmac", "hangar"]:
			q.erase(k)
	return war


## Nothing is less than nothing, nothing is stored that has no room, no more stands there than may.
static func _sound(w: Isles) -> bool:
	var pads := 0
	for i in Isles.MANY:
		var q: Dictionary = w.d.isles[i]
		pads += int(q.gives == "launch")
		for what: String in Supply.HOLD:
			if int(q[what]) < 0 or int(q[what]) > int(Supply.HOLD_DEPOT[what]):
				return false
		for k: String in Supply.KINDS:
			if Supply.many(w, i, k) > int(Supply.KINDS[k].most):
				return false
		if not w.ours(i) and (not (q.posts as Array).is_empty() or int(q.tarmac) + int(q.hangar) > 0) or int(q.tarmac) > 2 or int(q.hangar) > 2:
			return false
	return pads == 1


## ... and who uses everything there is: the rocket, support for his attacks, a gun of his own.
static func choose_all(w: Isles) -> Dictionary:
	if shuttles > 0.0 and Supply.why_no_launch(w, "shuttle") == "" and (int(w.d.sky_theirs) > 0 or randf() < shuttles):
		return {"at": Supply.pad(w), "plan": "shuttle"}
	if Supply.why_no_launch(w) == "" and randf() < 0.8:
		return {"at": Supply.pad(w), "plan": "lift" if randf() < 0.3 else "sat"}
	var o := choose(w)
	if Supply.may_run(w) and int(w.d.bombers) >= 0 and randf() < 0.75:
		return {"at": int(w.d.bombers), "plan": "intercept"}
	if Supply.may_run(w) and o.plan in ["blind", "cut", "low"] and randf() < hunts and Supply.feeds(w, o.at) >= 0:
		return {"at": o.at, "plan": "hunt"}
	if Supply.may_run(w) and randf() < escorts:
		for i in Isles.MANY:
			if not Supply.load_of(w, i, true).is_empty() and w.hit() != i:
				return {"at": i, "plan": "escort", "auk": Supply.why_no_auk(w) == "" and randf() < 0.5}
	if o.plan in ["blind", "cut", "low"]:
		o["with"] = _support(w, o.at)
	elif o.plan in ["sea", "beach"] and randf() < 0.4:
		o.plan = "guns"
	return o


## A player who looks after his islands, but only every other day, and leaves the routes to command.
static func _build(w: Isles, stats: Dictionary) -> void:
	w.d.auto = false
	if randf() < 0.5:
		return
	for i in Isles.MANY:
		if not w.ours(i) or not (w.front(i) or w.hit() == i):
			continue
		for guard in 8:
			var can: Array = Supply.ORDER.filter(func(k: String) -> bool: return Supply.why_not(w, i, k) == "" and (int(Supply.KINDS[k].power) >= 0 or Supply.power(w, i)[0] - Supply.power(w, i)[1] >= -int(Supply.KINDS[k].power)))
			if can.is_empty():
				break
			if can.has("coast") and randf() < 0.6:
				can = ["coast"]
			Supply.build(w, i, can.pick_random(), Vector2(randi_range(-900, 900), randi_range(-900, 900)))
			stats.built += 1
		for k in w.d.isles[i].posts.size():           # what is left makes guns better, now and then a runway or a hangar
			if randf() < 0.5 and Supply.improve(w, i, k):
				stats.better += 1
		for k: String in Supply.FIELD:
			if randf() < 0.3 and Supply.extend(w, i, k):
				stats.better += 1


static func _support(w: Isles, i: int) -> Array:
	var out := []
	var left: int = w.d.isles[w.base_for(i)].crates
	for q: Array in w.support(i):
		var cost: int = Supply.SUPPORT[q[0]].cost
		if left - cost >= 0 and randf() < 0.35:
			out.append(q[0])
			left -= cost
	return out


## A sensible player: defends what is attacked, takes what is weakest, now and then a factory.
static func choose(w: Isles) -> Dictionary:
	var hit := w.hit() if w.hit() >= 0 and not w.plans(w.hit()).has("wait") else -1
	if hit >= 0 and randf() < 0.8:
		return {"at": hit, "plan": ["sea", "beach"].pick_random() if w.strip_ok(hit) else "sea"}
	var best := -1
	for i in Isles.MANY:
		if not w.ours(i) and not w.plans(i).is_empty() and (best < 0 or float(w.d.isles[i].guns) < float(w.d.isles[best].guns)):
			best = i
	var way := w.plans(best)
	return {"at": best, "plan": way.pick_random() if randf() < 0.5 else way[0]}
