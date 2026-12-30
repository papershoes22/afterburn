extends "res://dev/keys_held.gd"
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


## At the guns: the zoom in steps, the rangefinder, the camera that follows a shell or a missile, and the spotter.
func _follow_the_shell() -> void:
	var s := m.screens
	var home := await _war_home([["flak", 0, 0], ["coast", 0, 0], ["sam", 0, 0], ["radar", 0, 0], ["power", 0, 0], ["power", 0, 0]], 5)
	m.isles.d.raid = 0
	m.isles.d.raid_in = 1
	m.isles.d.force = 3
	Orders.give(m.isles, {"at": 0, "plan": "guns"})
	m.fly(Sorties.ISLE)
	await wait(2.0)
	var g := m.game
	var q := g.beach.post
	var e := q.eye
	g.safe = 9999.0
	for k: String in Post.steps:
		Post.steps[k] = 0
	for i in 3:
		if q.gun.type != "coast":
			await tap("seat")
	await wait(1.0)
	var ship: Foe = null
	for far in 24:                                    # a ship that this gun can see
		if ship == null or not g.beach.in_sight(q.gun, ship):
			if ship:
				g.foes.erase(ship)
				ship.queue_free()
			ship = g.spawn("lander_x", g.beach.off(500.0 + 110.0 * far), Vector3(g.beach.way.y, 0, -g.beach.way.x))
			ship.speed = 0.0
	check("there is a ship before this gun", g.beach.in_sight(q.gun, ship))
	var at := func() -> void:
		var to := Post.lead(g.player.position, ship) - g.player.position
		q.yaw = atan2(-to.x, -to.z)
		q.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
	at.call()
	await wait(0.4)
	check("the rangefinder measures the ship he points at", q.pointed() == ship)
	await shot("gun_range")
	put("zoom", true)
	await wait(1.1)
	check("the zoom: five times nearer", roundi(q.power) == 5 and absf(g.cam.fov - 13.2) < 1.0)
	var y := q.yaw
	await sight("right", 0.3)
	var slow := absf(wrapf(q.yaw - y, -PI, PI))
	await tap("flap_up" if pad else "wheel_up")
	await wait(0.4)
	check("one step nearer: ten times", roundi(q.power) == 10 and g.cam.fov < 7.5)
	y = q.yaw
	await sight("right", 0.3)
	check("and the gun turns more slowly", absf(wrapf(q.yaw - y, -PI, PI)) < slow * 0.72)
	await tap("flap_up" if pad else "wheel_up")
	check("a new gun has no third step", q.step() == 1 and q.many_steps() == 2)
	at.call()
	await wait(0.3)
	await shot("gun_10x")
	put("zoom", false)
	await wait(0.5)
	check("back to the bare eye", g.cam.fov > 40.0)
	await tap("flap_up" if pad else "wheel_up")
	put("zoom", true)
	await wait(0.5)
	check("it remembers the step, and changes it only while he zooms", roundi(q.power) == 10)
	await tap("flap_down" if pad else "wheel_down")
	await wait(0.3)
	check("and back a step", roundi(q.power) == 5)
	put("zoom", false)
	await wait(0.3)
	await tap("look")
	check("nothing has been fired: nothing to follow", not e.on)
	at.call()
	await tap("fire")
	check("his shell is on its way", e.flies() and e.left > 0.2)
	if not pad:                                       # a key he still holds when the camera opens
		put("less", true)
	put("look", true)
	await wait(0.25)
	check("holding look goes with the shell", e.on and (not e.flies() or g.cam.position.distance_to(e.head) < 60.0))
	if not pad:
		check("a key still held does not move that camera", e.on and not e.by_hand)
		put("less", false)
	await shot("shell_camera")
	y = q.yaw
	if pad:
		lean("right", true)
	else:
		await sight("right", 0.3)
	await wait(0.3)
	check("he looks round it, and the gun stays where it was", e.by_hand and q.yaw == y)
	if pad:
		lean("right", false)
	put("fire", true)
	await wait(0.2)
	var fired := g.fired
	for i in 60:
		if not e.flies():
			break
		await wait(0.15)
	await wait(0.8)
	check("it stays and shows what the shell did", e.on and e.hit_age < 3.0 and e.call != "" and g.cam.position.distance_to(e.hit_at) < 950.0)
	check("nobody fires from out there", g.fired == fired)
	await shot("shell_hit")
	put("look", false)
	await wait(0.3)
	check("letting go is back at the gun at once", not e.on and g.cam.position.distance_to(g.player.position) < 40.0)
	if pad:
		check("the trigger that has moved the camera fires nothing", g.fired == fired and q.wait <= 0.0)
	put("fire", false)
	await wait(0.2)
	for i in 30:
		if q.wait <= 0.0:
			break
		await wait(0.15)
	at.call()
	q.yaw += 0.17
	q.pitch += 0.002
	await tap("fire")
	for i in 60:
		if not e.flies():
			break
		await wait(0.15)
	check("the spotter says by how much he has missed: " + e.call, e.call.contains(" M") and e.call_t > 0.0 and not e.marks.is_empty())
	await shot("spotter")
	q.gun.improve(3)
	check("the best gun has four steps, up to twenty times", q.many_steps() == 4)
	put("zoom", true)
	await wait(0.2)
	for i in 3:
		await tap("flap_up" if pad else "wheel_up")
	at.call()
	await wait(0.4)
	check("twenty times nearer", roundi(q.power) == 20 and g.cam.fov < 4.0)
	await shot("gun_20x")
	put("zoom", false)
	await _follow_the_missile(g, q)
	await _leave()
	check("LEAVE: nothing has happened", s.page == "isles" and home.posts.size() == 6)
	for k: String in Post.steps:
		Post.steps[k] = 0


func _follow_the_missile(g: Game, q: Post) -> void:
	var e := q.eye
	for i in 3:
		if q.gun.type != "flak":
			await tap("seat")
	await wait(6.2)
	await tap("look")
	check("a flak gun has nothing to follow, and says so", not e.on and q.gun.type == "flak" and g.feed.any(func(l: Array) -> bool: return str(l[0]).contains("NOTHING TO FOLLOW")))
	for i in 3:
		if q.gun.type != "sam":
			await tap("seat")
	var plane := g.spawn("bomber", q.gun.position + q.dir() * 1500.0 + Vector3.UP * 160.0, Vector3.RIGHT)
	plane.goal = plane.position + Vector3.RIGHT * 9000.0
	for i in 140:
		if g.mark == plane and g.lock >= 1.0:
			break
		var to := plane.position - g.player.position
		q.yaw = atan2(-to.x, -to.z)
		q.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
		await wait(0.05)
	await tap("fire")
	put("look", true)
	await wait(0.5)
	check("holding look goes with the missile", e.on and e.what == "MISSILE" and (not e.flies() or g.cam.position.distance_to(e.head) < 80.0))
	await shot("missile_camera")
	for i in 70:
		if not e.flies():
			break
		await wait(0.15)
	await wait(0.5)
	check("and shows what it did: " + e.call, e.on and e.call in ["HIT", "MISSED"])
	await shot("missile_hit")
	put("look", false)
	await wait(0.3)
	check("back at the launcher", not e.on and g.cam.position.distance_to(g.player.position) < 60.0)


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


## Every order there can be, on the fullest day one can think of: do its words stay inside the frame?
func _room_for_words() -> void:
	var s := m.screens
	var home := await _war_home([["flak", 0, 0], ["coast", 0, 0], ["power", 0, 0]], 12)
	await tap("no")
	var w := m.isles
	var near: int = w.beside(0)[0]
	w.d.isles[near].own = Isles.OURS
	home.route = near
	var foe := -1
	for i in Isles.MANY:
		if w.front(i) and not w.ours(i) and Supply.feeds(w, i) >= 0:
			foe = i
	w.d.isles[foe].works = 1
	home.works = 2
	var seen := {}
	for kind: String in ["clear", "storm", "fog"]:
		while w.sky(0) != kind and w.sky(foe) != kind:
			w.d.day = int(w.d.day) + 1
		for raid: int in [-1, 0, near]:
			w.d.raid = raid
			w.d.raid_in = 1
			w.d.dark = kind != "clear"
			w.d.bombers = 0 if raid != 0 else -1
			w.d.force = 5
			for i: int in [0, near, foe]:
				s.show_isles(i)
				await m.get_tree().process_frame
				s.show_orders()
				for k in s.items.size():
					s.sel = k
					s.chart.plan = k
					await m.get_tree().process_frame
					await m.get_tree().process_frame
					if s.chart.left_over < 0.0 and not seen.has(s.items[k]):
						seen[s.items[k]] = s.chart.left_over
						await shot("no_room_" + str(s.items[k]))
	check("the words of every order stay inside the frame: %s" % seen, seen.is_empty())
	Orders.give(w, {"at": foe, "plan": "blind"})
	s.show_orders()
	s._order("blind")
	seen.clear()
	for k in s.items.size():
		s.sel = k
		s.chart.plan = k
		await m.get_tree().process_frame
		await m.get_tree().process_frame
		if s.chart.left_over < 0.0:
			seen[s.items[k]] = s.chart.left_over
	await shot("with_night")
	check("and those of what an attack is given on the way: %s" % seen, s.page == "with" and seen.is_empty())
	await tap("no")
	await tap("no")


## Weather that counts: on the map, and in the air; an attack at night.
func _weather() -> void:
	var s := m.screens
	await _war_home([["flak", 0, 0]], 6)
	var w := m.isles
	await tap("no")
	var goal := s.chart.likely()
	for kind: String in ["storm", "fog"]:
		while w.sky(goal) != kind:
			w.d.day = int(w.d.day) + 1
		s.show_isles(goal)
		await wait(0.4)
		await tap("ok")
		await wait(0.3)
		await shot("sky_" + kind)
		Orders.give(w, {"at": goal, "plan": "cut"})
		m.fly(Sorties.ISLE)
		await wait(2.0)
		var g := m.game
		g.safe = 9999.0
		check("%s: nobody sees far" % kind, g.veil.dim() and is_equal_approx(g.veil.murk, Orders.SEES[kind]) and g.world.day == (Orders.STORM if kind == "storm" else Orders.FOG)[w.area(goal)] and g.data.has("gusts") == (kind == "storm"))
		var f := g.spawn("viper", g.player.position + Vector3(0, 0, Veil.EYES * 0.8), Vector3.FORWARD)
		check("a fighter doesn't see him from as far as usual", not g.veil.sees(f))
		f.position = g.player.position + Vector3(0, 0, Veil.EYES * 0.3)
		check("but from close by it does", g.veil.sees(f))
		await shot("in_" + kind)
		await _leave()
	while w.sky(goal) != "clear":
		w.d.day = int(w.d.day) + 1
	Orders.give(w, {"at": goal, "plan": "cut", "with": ["night"]})
	m.fly(Sorties.ISLE)
	await wait(2.0)
	var g := m.game
	g.safe = 9999.0
	g.veil.loud = 0.0
	g.player.boost = false
	var quiet := g.veil.share()
	g.veil.noise(9.0)
	check("at night they see half as far, and a shot gives him away", g.veil.dark and quiet < 0.6 and g.veil.share() > quiet + 0.3 and g.world.day == "night")
	await shot("in_the_night")
	await _leave()


## Bombers for our hangars: the order comes first on that island, and what is stopped costs nothing.
func _air_raid() -> void:
	var s := m.screens
	var home := await _war_home([["flak", 0, 0], ["flak", 0, 0]], 8)
	await tap("no")
	var w := m.isles
	home.hangar = 1
	w.d.bombers = 0
	s.show_isles()
	check("the map goes to the island they come for", s.chart.sel == 0)
	await wait(0.4)
	await shot("raid_map")
	await tap("ok")
	check("STOP THEIR BOMBERS is the first order", s.items[0] == "intercept")
	await wait(0.3)
	await shot("raid_orders")
	Orders.give(w, {"at": 0, "plan": "intercept"})
	m.fly(Sorties.ISLE)
	await wait(2.0)
	var g := m.game
	g.safe = 9999.0
	alone = false
	check("four jets, and they are on their way", g.jets == 4 and g.raiders.on and g.raiders.many() == Isles.BOMBERS)
	for i in 80:
		if g.raiders.planes.size() >= 2:
			break
		await wait(0.1)
	await shot("raid_seen")
	g.bombs_away(g.raiders.planes[0])
	check("one has dropped", g.raiders.hits() == 1 and g.base_hits == 1)
	await wait(1.0)
	for i in 60:
		for f in g.raiders.planes:
			if is_instance_valid(f) and f.alive() and not f.fled:
				g.harm(f, 9999.0, f.position)
		if g.raiders.due.is_empty() and not g.raiders.fate.has(""):
			break
		g.raiders.age += 4.0
		await wait(0.1)
	check("the others never did", g.raiders.fate.count("stopped") == Isles.BOMBERS - 1 and g.raiders.won())
	g.win()
	await wait(8.0)
	check("two crates are gone, the hangar stands, and the day is still to come", s.page == "isle_debrief" and int(home.crates) == 6 and int(home.hangar) == 1 and int(w.d.day) == 1 and int(w.d.bombers) == -1)
	await shot("raid_over")
	await tap("ok")
	await wait(1.4)


## A submarine after our ships: hidden, up to fire, hurt by a bomb.
func _submarine() -> void:
	await _war_home([["flak", 0, 0]], 9)
	await tap("no")
	var w := m.isles
	var near: int = w.beside(0)[0]
	w.d.isles[near].own = Isles.OURS
	w.d.isles[0].route = near
	for i in 40:                                      # (now and then the convoy flies: another day, then)
		Orders.give(w, {"at": 0, "plan": "escort"})
		if not Orders.data.isle.run.air:
			break
		w.d.day = int(w.d.day) + 1
	if Orders.data.isle.run.air:
		print("AB SUB no open water between these two")
		return
	m.fly(Sorties.ISLE)
	await wait(1.2)
	var g := m.game
	g.safe = 9999.0
	alone = true
	g.convoy._send(true)
	g.convoy.due.clear()
	var mid := g.convoy.ships[0].position
	g.convoy.subs.send(mid, g.convoy.way, 1.0)
	var f: Foe = g.convoy.subs.all[0]
	await wait(0.6)
	check("under water nobody can lock on to it, but its periscope looks out", f.shut and f.position.y < -8.0 and not g.choice.can(f))
	var beside := g.convoy.way.cross(Vector3.UP) * 600.0      # (on the side where the water is deep all the way: over a shoal its torpedo would be gone at once)
	for k in 13:
		if World.land(mid.x + beside.x * k / 10.0, mid.z + beside.z * k / 10.0) > -14.0:
			beside = -beside
			break
	f.position = mid + beside
	f.position.y = Subs.DEEP
	f.rest = 0.0
	g.player.position = f.position + Vector3(260, 90, 0)
	g.player.speed = 0.1
	for i in 60:
		g.player.position = f.position + Vector3(230, 100, 60)
		await wait(0.1)
		if f.position.y > -0.5:
			break
	await shot("sub_up")
	check("it comes up to fire, and then it is a target", not f.shut and f.position.y > -1.0 and g.choice.can(f))
	for i in 60:
		g.player.position = f.position + Vector3(230, 100, 60)
		await wait(0.1)
		if not g.convoy.subs.fish.is_empty():
			break
	check("a torpedo runs", not g.convoy.subs.fish.is_empty())
	var ship: Foe = g.convoy.ships[0]
	var had := ship.hp
	g.convoy.subs.fish = [[ship.position + ship.frame.x * 60.0, -ship.frame.x, 9.0]]
	for i in 30:
		g.player.position = f.position + Vector3(230, 100, 60)
		await wait(0.1)
	check("and a hit hurts", ship.hp < had - 150.0 and ship.alive())
	f.mode_t = 0.0
	f.position.y = Subs.DEEP
	f.shut = true
	had = f.hp
	g.strike.blast(f.position + Vector3(20, 11, 0), 90.0, 60.0, 30.0)
	check("a bomb close by finds it under water, too", f.hp < had)
	g.harm(ship, 99999.0, ship.position, false)
	await wait(9.0)                                   # (gone altogether by now)
	var were := g.foes.duplicate()
	g.convoy._comes("jets", 2)
	var hunters := g.foes.filter(func(h: Variant) -> bool: return is_instance_valid(h) and not h in were and h.tag == "hunter")
	check("one of ours has gone down: their fighters still go for the others", not is_instance_valid(g.convoy.ships[0]) and not hunters.is_empty() and hunters.all(func(h: Foe) -> bool: return is_instance_valid(h.prey) and h.prey.side == 0))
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


## A war from before it was counted how well his guns stand: the same number before and after he has looked at that island, and it takes no time.
func _old_war() -> void:
	m.new_isles(1)
	var w := m.isles
	var home: Dictionary = w.d.isles[0]
	var there: Vector2 = Cover.slots(home.site, "coast")[-1]
	home.posts = [["coast", int(there.x), int(there.y)], ["power", 0, 0]]
	home.erase("ground")
	Cover._slots.clear()                              # (as after a start: nothing of it is worked out yet)
	var from := Time.get_ticks_usec()
	m.count_ground()
	var took := (Time.get_ticks_usec() - from) / 1000.0
	var before := w.alone(0)
	m.screens.show_isles(0)
	await wait(0.4)
	await tap("ok")
	await _row("build")
	await tap("ok")
	await wait(0.6)
	check("an old war: an island's chance is the same before and after he has looked at it (%.3f, %.3f; %.0f ms)" % [before, w.alone(0), took], m.screens.page == "fort" and absf(before - w.alone(0)) < 0.001 and took < 900.0)
	await tap("no")
	await tap("no")
	await tap("no")


func _find_plane(id: String) -> void:
	var s := m.screens
	s.show_hangar(Sorties.FREE)
	await wait(0.5)
	for i in s.fleet.size():
		if s.fleet[s.sel].id == id:
			return
		await tap("right")


## A coast gun against planes: a hit, a burst close by, and real shots from the barrel at one that flies straight on.
func _shells_and_planes(g: Game, q: Post, jet: Foe) -> void:
	var by: Vector3 = g.cam.global_position - g.cam.global_basis.z * 900.0
	q._lands([by, -g.cam.global_basis.z * Post.FAST, 0.0, 0.0, true, 0.0, Post.HIS], jet.position - Vector3(0, 0, 30), jet.position + Vector3(0, 0, 30))
	check("one of its shells brings a fighter down, if it hits it (%d left)" % int(maxf(jet.hp, 0.0)), not jet.alive())
	for beside: Array in [[9.0, true], [40.0, false]]:      # so far beside its hull
		jet = g.spawn("viper", g.player.position + Vector3(0, 300, 0) - g.cam.global_basis.z * 1500.0, g.cam.global_basis.z)
		var off := Vector3(0, q._wide(jet) + float(beside[0]), 0)
		var went: bool = q._lands([jet.position, Vector3(0, 0, Post.FAST), 0.0, 0.0, false, 0.0, Post.HIS], jet.position + off - Vector3(0, 0, 30), jet.position + off + Vector3(0, 0, 30))
		check("%d m past it: %s" % [int(beside[0]), "it bursts, and that is enough" if went else "nothing"], went == bool(beside[1]) and jet.alive() != bool(beside[1]))
		if jet.alive():
			g.drop(jet)
	var hits := 0
	var how := []                                     # how each went, for whoever has to read a bad one
	for far: float in [700.0, 1100.0, 1600.0]:
		for way: float in [-1.0, 1.0]:
			for f in g.foes.duplicate():
				if f.kind == "air" and f.side == 1:
					g.drop(f)
			var out := Vector3(q.dir().x, 0, q.dir().z).normalized()
			var where := g.player.position + out * far + Vector3(0, 0.18 * far, 0) - out.cross(Vector3.UP) * way * 170.0
			for n in 20:                              # (not behind a hill: two shells of six went into one, on the keyboard, because he looked that way)
				if range(1, 40).all(func(i: int) -> bool:
						var q_at := g.player.position.lerp(where + out.cross(Vector3.UP) * way * 170.0, i / 40.0)
						return q_at.y > World.floor_y(q_at.x, q_at.z) + 0.5 * i):
					break
				where.y += 40.0
			jet = g.spawn("viper", where, out.cross(Vector3.UP) * way)
			jet.mode = "led"
			jet.vel = out.cross(Vector3.UP) * way * 170.0
			q.wait = 0.0
			put("fire", true)
			var t := 0.0
			var off_t := -1.0
			var near := 1e9
			var shots := g.fired
			while t < 4.0:
				if g.fired == shots:                  # (he follows it until the shot is off: a key needs a moment)
					var to := Post.lead(g.player.position, jet) - g.player.position
					q.yaw = atan2(-to.x, -to.z)
					q.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
				elif off_t < 0.0:
					off_t = t
				jet.position += jet.vel * minf(m.get_process_delta_time(), 0.05)      # (the game takes no longer steps than that: Main._process)
				await m.get_tree().process_frame
				t += minf(m.get_process_delta_time(), 0.05)
				if t > 0.1:
					put("fire", false)
				if not is_instance_valid(jet) or not jet.alive():      # (what is down is cleared away soon: nobody may ask it anything after this)
					hits += 1
					if hits == 1:
						await wait(0.06)
						await shot("gun_burst")
					near = 0.0
					break
				for one: Array in q.shells:
					near = minf(near, jet.position.distance_to(one[0]))
			put("fire", false)
			how.append("%d m: %s" % [int(far), "down" if near == 0.0 else ("missed by %d m, off after %.2f s" % [int(near), off_t] if off_t >= 0.0 else "never fired")])
	q.wait = 0.0                                      # (loaded again, for whoever checks something after this)
	check("real shots at planes that fly straight on, aimed at the ring: %d of 6 down (%s)" % [hits, ", ".join(how)], hits >= 5)
