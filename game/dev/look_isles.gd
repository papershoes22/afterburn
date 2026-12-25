extends Node
## Plays the island war's rules without flying: res://dev/look_isles.tscn -- [--wars 1000] [--skill 0.8] [--lay 6]
## Every order is won with that chance. Prints how long the wars are, how they end, and some layouts. (It needs no picture: --headless.)

var a: PackedStringArray


func _arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	seed(int(_arg("--seed", "5")))
	for n in int(_arg("--lay", "3")):
		var w := Isles.fresh(1, 1000 + n)
		for i in Isles.MANY:
			var q: Dictionary = w.d.isles[i]
			print("ISLES layout %d  %d %-13s %6.1f %6.1f km  guns %.2f%s%s  beside %s" % [n, i, w.title(i), w.place(i).x / 1000.0, w.place(i).y / 1000.0, q.guns, "  FACTORY" if int(q.works) == 1 else "", "  HEADQUARTERS" if q.head else "", w.beside(i)])
	for skill: float in ([float(_arg("--skill", "0"))] if a.has("--skill") else [1.0, 0.85, 0.7, 0.5, 0.3]):
		_many(skill, int(_arg("--wars", "1000")))
	get_tree().quit()


func _many(skill: float, wars: int) -> void:
	var ends := {}
	var days := []
	var flown := []
	var defended := 0
	var alone := 0
	var bad := 0
	for n in wars:
		var w := Isles.fresh(1 + n % 4, n * 7 + 3)
		for guard in 400:
			if w.over():
				break
			var o := choose(w)
			var way: String = o.plan
			var won := randf() < skill
			if way in ["sea", "beach"]:
				defended += 1
			elif int(w.d.raid) >= 0:
				alone += 1
			w.after(o, {"won": won, "ships": randi_range(1, 3), "planes": randi_range(0, 2), "guns": randf_range(0.6, 1.0) if won else randf_range(0.0, 0.7),
				"works": way == "raid" and won or randf() < 0.2, "cut": way == "cut" and (won or randf() < 0.7)})
			w = Isles.new(JSON.parse_string(JSON.stringify(w.d)))      # (as if the game had been closed in between)
			bad += int(w.count(0) + w.count(1) != Isles.MANY)
		var end: String = w.d.over if w.over() else "ENDLESS"
		ends[end] = ends.get(end, 0) + 1
		days.append(int(w.d.day))
		flown.append(int(w.d.flown))
	days.sort()
	flown.sort()
	var at := func(l: Array, k: float) -> int: return l[int(l.size() * k)]
	print("ISLES skill %.2f  %s  days %d / %d / %d  flown %d / %d / %d (tenth, middle, ninetieth)  defended %d  left to command %d  broken %d" % [skill, ends, at.call(days, 0.1), at.call(days, 0.5), at.call(days, 0.9),
		at.call(flown, 0.1), at.call(flown, 0.5), at.call(flown, 0.9), defended, alone, bad])


## A sensible player: defends what is attacked, takes what is weakest, now and then a factory.
static func choose(w: Isles) -> Dictionary:
	var hit := int(w.d.raid)
	if hit >= 0 and randf() < 0.8:
		return {"at": hit, "plan": ["sea", "beach"].pick_random() if w.strip_ok(hit) else "sea"}
	var best := -1
	for i in Isles.MANY:
		if not w.ours(i) and not w.plans(i).is_empty() and (best < 0 or float(w.d.isles[i].guns) < float(w.d.isles[best].guns)):
			best = i
	var way := w.plans(best)
	return {"at": best, "plan": way.pick_random() if randf() < 0.5 else way[0]}
