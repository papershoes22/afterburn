extends Node
## Pictures of the island war's screens, with a war in the middle of it: res://dev/look_map.tscn -- --out DIR [--war 1003]
## And, without pictures: can every island be reached on the map with the stick, from every other one, whatever the war looks like? (--walk 500)

var a: PackedStringArray
var out := ""
var m: Main


func _arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	out = _arg("--out", "")
	_walk(int(_arg("--walk", "300")))
	if out == "":
		get_tree().quit()
		return
	m = Main.new()
	add_child(m)
	Snd.deaf = true
	Snd.opt.asked = 2
	await _wait(1.2)
	m.screens.show_title()
	await _shot("title")
	m.isles = Isles.fresh(1, int(_arg("--war", "1000")))
	m.news = []
	m.screens.show_isles()
	await _shot("first_day")
	_middle(m.isles)
	m.screens.show_isles()
	await _shot("raid")
	for i in Isles.MANY:
		m.screens.chart.sel = i
		await _shot("isle_%d" % i)
	for what: Array in [[int(m.isles.d.raid), "orders_raid"], [0, "orders_home"], [Supply.pad(m.isles), "orders_rocket"], [_first(true), "orders_factory"], [_first(false), "orders_attack"]]:
		m.screens.chart.sel = what[0]
		m.screens.show_orders()
		await _shot(what[1])
	m.screens._order(Screens.GIVE_UP)
	await _shot("sure")
	m.screens.chart.sel = 0
	m.screens._order("send")
	await _shot("route")
	m.isles.d.isles[0].crates = 9
	m.isles.d.isles[0].fuel = 5
	m.isles.d.isles[0].route = m.isles.beside(0)[0]
	m.isles.d.isles[m.isles.beside(0)[0]].own = Isles.OURS
	m.screens._order("escort")
	m.screens.sel = 1
	await _shot("beside")
	m.screens.chart.sel = Supply.pad(m.isles)
	m.screens._order("rocket")
	await _shot("load")
	m.screens.sel = Supply.CARRIES.find("shuttle")
	m.screens.chart.plan = m.screens.sel
	await _shot("load_shuttle")
	m.screens._order("sat")
	await _shot("rocket")
	m.screens.chart.sel = int(m.isles.d.raid)
	m.screens._order("build")
	var f := m.screens.fort
	f.sel = 1
	await _shot("fort")
	f._pick("coast")
	await _shot("fort_place")
	f.spot = Vector2(0, 100)
	await _shot("fort_runway")
	f.mode = "list"
	f.sel = 0
	await _shot("fort_flak")
	f._pick("take")
	await _shot("fort_take")
	m.screens.chart.sel = _first(false)
	m.screens.show_orders("above")
	await _shot("orders_above")
	m.screens._order("above")
	await _shot("above")
	for i in Isles.MANY:
		if m.isles.ours(i):
			m.isles.d.isles[i].crates = 9
	m.screens._order("blind")
	m.screens.sel = 2
	m.screens.chart.plan = 2
	m.screens._give("destroyer")
	await _shot("with")
	m.screens.chart.sel = _first(false)
	m.screens._order("cut")
	await _shot("hangar", 1.0)
	m.screens.show_debrief({"sortie": Sorties.ISLE, "won": true, "grade": "A", "time": 312.0, "kills": 23, "jets_lost": 1, "score": 14250, "isle": {"ships": 2, "of": 3},
		"news": [["SOUTH ISLAND IS OURS", "good"], ["ITS FACTORY WORKS FOR US NOW", "good"], ["ITS RUNWAY NEEDS TWO DAYS", "plain"], ["ENEMY SHIPS ARE GATHERING OFF DUNE POINT", "bad"]]})
	await _shot("taken", 2.4)
	m.screens.show_debrief({"sortie": Sorties.ISLE, "won": false, "grade": "-", "time": 187.0, "kills": 6, "jets_lost": 3, "score": 2100, "isle": {"ships": 0, "of": 3},
		"news": [["WE LOST SOUTH ISLAND. THEY USE OUR RUNWAY NOW", "bad"], ["COMMAND HELD ICE STATION WITHOUT YOU", "good"]]})
	await _shot("lost", 2.4)
	for how: String in ["won", "lost"]:
		m.isles.d.over = how
		m.screens.show_isles()
		await _shot("end_" + how, 3.2)
	get_tree().quit()


## A few days in: four islands ours, one runway in pieces, one factory burnt, one ours, and ships off the coast.
func _middle(w: Isles) -> void:
	var mine := [0]
	while mine.size() < 4:
		for i in Isles.MANY:
			if not i in mine and mine.size() < 4 and w.beside(i).any(func(k: int) -> bool: return k in mine) and not w.d.isles[i].head:
				mine.append(i)
				w.d.isles[i].own = Isles.OURS
				w.d.isles[i].guns = 0.3 + 0.15 * mine.size()
				break
	w.d.isles[mine[2]].strip = 0.0
	w.d.isles[mine[3]].works = 1
	for i in Isles.MANY:
		if not i in mine and int(w.d.isles[i].works) == 1:
			w.d.isles[i].works = 2
			break
	var pad := Supply.pad(w)
	if not w.ours(pad):
		w.d.isles[mine[3]].gives = "launch"
		w.d.isles[pad].gives = "oil"
		pad = mine[3]
	w.d.isles[pad].fuel = 7
	w.d.pad = 4
	w.d.sky_ours = 2
	for i: int in mine:
		var q: Dictionary = w.d.isles[i]
		q.crates = 7
		for k in Supply.WANTS.slice(0, 3 + mine.find(i) * 3):
			q.posts.append([k, 0, 0])
		q.guns = Supply.strength(w, i)
	Supply.command_routes(w)
	w.d.day = 6
	w.d.flown = 6
	w.d.raid = mine[1]
	w.d.raid_in = 1
	w.d.force = 4
	m.news = [["COMMAND HELD HAVEN WITHOUT YOU", "good"], ["ENEMY SHIPS ARE GATHERING OFF %s" % w.title(mine[1]), "bad"]]


func _first(with_works: bool) -> int:
	for i in Isles.MANY:
		if not m.isles.ours(i) and not m.isles.plans(i).is_empty() and (int(m.isles.d.isles[i].works) == 1) == with_works:
			return i
	return m.screens.chart.likely()


func _walk(wars: int) -> void:
	var bad := 0
	var most := 0
	for n in wars:
		var w := Isles.fresh(1 + n % 3, n * 13 + 1)
		for from in Isles.MANY:
			var steps := {from: 0}
			var todo := [from]
			while not todo.is_empty():
				var i: int = todo.pop_front()
				for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var to := WarMap.toward(w, i, s)
					if not steps.has(to):
						steps[to] = int(steps[i]) + 1
						todo.append(to)
			bad += Isles.MANY - steps.size()
			most = maxi(most, steps.values().max())
	print("MAP %d wars: %d islands out of the stick's reach, the furthest %d steps away" % [wars, bad, most])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(called: String, secs := 0.45) -> void:
	await _wait(secs)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, called])
