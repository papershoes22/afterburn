extends "res://dev/keys_eyes.gd"
## The part of the control test (keys.gd) about what the island war got after step 2: practice at the guns, every runway of ours, better guns,
## runways and hangars, the pilot's rank and the planes that are earned.


## Down (or up) to this row.
func _row(what: String) -> void:
	var s := m.screens
	for i in 16:
		if (s.fort.rows()[s.fort.sel] if s.page == "fort" else str(s.items[s.sel]) if s.sel < s.items.size() else "") == what:
			return
		await tap("down")


func _war_home(posts: Array, crates: int) -> Dictionary:
	m.new_isles(1)
	var home: Dictionary = m.isles.d.isles[0]
	home.posts = posts
	home.crates = crates
	m.screens.show_isles(0)
	await wait(0.4)
	await tap("ok")
	return home


## TRY THE GUNS: on any day, and nothing comes of it.
func _practice() -> void:
	var s := m.screens
	var home := await _war_home([["flak", 0, 0], ["coast", 0, 0], ["power", 0, 0]], 5)
	check("TRY THE GUNS on an ordinary day", s.items == ["wait", "drill", "build", Screens.GIVE_UP])
	await _row("drill")
	await wait(0.4)
	await shot("orders_drill")
	Cover.settle(m.isles, 0)
	var was := JSON.stringify(m.isles.d)
	await tap("ok")
	await wait(2.0)
	var g := m.game
	check("he sits at a gun of his own island", g.state == "fly" and g.seats.at == "post" and g.beach.drill() and g.beach.posts.size() == 3)
	g.safe = 9999.0
	g.harm(g.beach.posts[0], 9999.0, g.beach.posts[0].position, false)
	await wait(6.0)
	await shot("drill")
	check("ships come", g.beach.ships.size() > 0)
	g.win()
	await wait(8.0)
	check("practice is over: no day has passed, and what was shot down stands again", s.page == "isle_debrief" and JSON.stringify(m.isles.d) == was and home.posts.size() == 3)
	await shot("drill_over")
	await tap("ok")
	await wait(1.4)
	check("and back on the map", s.page == "isles")


## Guns, runway and hangars, a step better each, with the cursor on the map; and what comes of it in the air.
func _better() -> void:
	var s := m.screens
	var f := s.fort
	var home := await _war_home([["flak", 0, 0], ["coast", 0, 0], ["power", 0, 0]], 20)
	await _row("build")
	await tap("ok")
	await _row("better")
	await wait(0.3)
	await shot("fort_better_row")
	await tap("ok")
	check("MAKE A GUN BETTER: one of the two guns is chosen, not the generator", s.page == "fort" and f.mode == "better" and f._ones() == [0, 1] and f._nearest(f.spot) in [0, 1])
	for i in 8:
		if f._nearest(f.spot) == 0:
			break
		await tap(["up", "right", "down", "left"][i % 4])
	await tap("ok")
	check("the flak gun: level 2 for one crate, and on to the next", Supply.level(home.posts[0]) == 2 and int(home.crates) == 19 and f.mode == "better")
	await wait(0.4)
	await shot("fort_better")
	await tap("ok")
	check("level 3 for another one", Supply.level(home.posts[0]) == 3 and int(home.crates) == 18 and f._ones() == [1])
	await tap("ok")
	check("then the cursor is on the coast gun: level 2 for two", Supply.level(home.posts[1]) == 2 and int(home.crates) == 16)
	await tap("no")
	check("NO: back to the list", f.mode == "list" and s.page == "fort")
	await _row("tarmac")
	await tap("ok")
	check("HARD RUNWAY for three", int(home.tarmac) == 1 and int(home.crates) == 13)
	await _row("hangar")
	await tap("ok")
	await tap("ok")
	check("HANGARS, two steps, four and six", int(home.hangar) == 2 and int(home.crates) == 3)
	await wait(0.4)
	await shot("fort_full")
	await tap("ok")
	check("there is no third one", int(home.hangar) == 2 and int(home.crates) == 3 and f.says == "IT IS AS GOOD AS IT GETS")
	await _row("tarmac")
	await tap("ok")
	check("not enough crates", int(home.tarmac) == 1 and f.says == "NOT ENOUGH CRATES")
	var again := Isles.from_save(JSON.parse_string(JSON.stringify(m.isles.d)))
	check("all of it is in the save", again != null and Supply.level(again.d.isles[0].posts[0]) == 3 and int(again.d.isles[0].hangar) == 2 and int(again.d.isles[0].tarmac) == 1)
	await tap("no")
	await tap("no")
	await wait(0.3)
	await shot("isle_better")
	Orders.give(m.isles, {"at": s.chart.likely(), "plan": "blind"})
	m.fly(Sorties.ISLE)
	await wait(1.6)
	check("five jets for a mission from there", m.game.jets == 5)
	await shot("five_jets")
	await _leave()
	m.isles.d.raid = 0
	m.isles.d.raid_in = 1
	m.isles.d.force = 3
	Orders.give(m.isles, {"at": 0, "plan": "guns"})
	m.fly(Sorties.ISLE)
	await wait(2.0)
	var g := m.game
	g.safe = 9999.0
	var flak := g.beach.posts[0]
	check("the better guns stand there, and take more", flak.level == 3 and is_equal_approx(flak.hp, float(flak.t.hp) * Supply.TOUGH[3]) and g.beach.posts[1].level == 2 and g.beach.bombs_it_takes() == 3)
	for i in 6:
		if g.beach.post.gun != g.beach.posts[1]:
			await tap(["seat", "swap"][i % 2])
	if g.beach.post.gun == g.beach.posts[1]:
		put("fire", true)
		await wait(0.2)
		put("fire", false)
		check("and load faster", g.beach.post.wait > 1.0 and g.beach.post.wait <= Post.LOAD_S / Supply.RATE[2])
	await wait(0.4)
	await shot("gun_better")
	await _leave()
	m.isles.d.raid = -1
	Supply.remove(m.isles, 0, 1)
	check("taken down: what made it better comes back, too", int(home.crates) == 3 + 3 + 2 - 1)


## Every runway of ours repairs and reloads, not only the one he started from.
func _land_there() -> void:
	var s := m.screens
	await _war_home([["flak", 0, 0]], 5)
	var w := m.isles
	var near: int = w.beside(0)[0]
	w.d.isles[near].own = Isles.OURS
	w.d.isles[near].strip = 1.0
	s.show_isles(0)
	Orders.give(w, {"at": 0, "plan": "escort" if not Supply.load_of(w, 0, true).is_empty() else "sea"})
	w.d.raid = 0
	w.d.raid_in = 1
	w.d.force = 3
	Orders.give(w, {"at": 0, "plan": "sea"})
	m.fly(Sorties.ISLE)
	await wait(1.6)
	var g := m.game
	g.safe = 9999.0
	alone = true
	var site: String = w.d.isles[near].site
	var there := World.near(Stage.site_at(site), g.player.position)
	check("he starts from home", g.home_at == w.d.isles[0].site and g.beach.our_runways().any(func(q: Array) -> bool: return q[0] == site))
	g.player.position = there + Vector3(0, 700.0, 2600.0)
	await wait(1.6)
	check("nearer to another island of ours: that one is home now", g.home_at == site and Vector2(g.field.x - there.x, g.field.z - there.z).length() < 5.0)
	await shot("other_runway")
	g.hull = 20.0
	g.bombs = 0
	for k: String in g.load_now:
		g.load_now[k] = 0
	g.player.gear_out = true
	g.player.wheels = true
	g.player.ground = g.field.y + 0.8
	g.player.position = g.field + Vector3(0, 0.8 + g.player.leg, 200.0)
	g.player.speed = 0.0
	g.player.face(Vector3.FORWARD)
	g.hands.fresh_on_the_ground()
	g.player.lever = 0.0
	for i in 60:
		if g.hull < float(g.plane.hull):
			await wait(0.1)
	check("standing there: repaired and reloaded", g.hull >= float(g.plane.hull) and g.bombs == Planes.bombs(g.plane) and g.state == "fly")
	await shot("other_runway_served")
	alone = false
	await _leave()


## The pilot's rank: what a flight brings, a step up, and a plane that comes with it.
func _ranks() -> void:
	var s := m.screens
	var done: Dictionary = (m.save.done as Dictionary).duplicate(true)
	m.save.pilot = 0
	await _find_plane("viper8")
	check("a plane that is not earned yet can be looked at", s.fleet[s.sel].id == "viper8" and Ranks.locked(s.fleet[s.sel], 0))
	await wait(0.5)
	await shot("hangar_locked")
	await tap("ok")
	check("but not flown", s.page == "hangar" and s.up)
	check("the ones he always had are all still his", s.fleet.filter(func(p: Dictionary) -> bool: return Ranks.locked(p, 0)).map(func(p: Dictionary) -> String: return p.id) == ["viper8", "hornet8", "sable8"])
	var res := {"sortie": 1, "won": true, "grade": "A", "time": 300.0, "kills": 5, "jets_lost": 0, "score": 9000, "accuracy": 0.4, "wave": 0}
	m._done(res.duplicate())
	await wait(2.4)
	check("a mission won with an A and five kills: 190 points", int(m.save.pilot) == 190 and s.page == "debrief")
	await shot("rank_points")
	m.save.pilot = 1500
	m._done(res.duplicate())
	await wait(2.4)
	check("a captain now", Ranks.title(int(m.save.pilot)) == "CAPTAIN" and s.rung and Ranks.new_planes(1500, 1690).size() == 1)
	await shot("rank_up")
	await _find_plane("viper8")
	await tap("ok")
	await wait(1.8)
	check("and the VIPER flies", m.game.plane.id == "viper8" and m.game.state in ["fly", "roll"] and not s.up)
	await shot("viper8")
	await _leave()
	var past := {"done": {"a": {"grade": "S"}, "b": {"grade": "C"}}, "best_wave": 4}
	check("what he did before there were ranks counts", Ranks.from_past(past, null) == 200 + 120 + 60)
	m.save.done = done
	m.save.plane = "merlin"
	m.new_isles(1)
	s.show_isles()
	await wait(0.4)


func _find_plane(id: String) -> void:
	var s := m.screens
	s.show_hangar(Sorties.FREE)
	await wait(0.5)
	for i in s.fleet.size():
		if s.fleet[s.sel].id == id:
			return
		await tap("right")
