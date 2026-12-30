extends "res://dev/keys_hands.gd"
## The part of the control test (keys.gd) about finding the way: skipping the flight there, the big map, the binoculars, picking a target.


## The flight to an island: a small line under the goal says how to skip it, a tap puts it away, holding the button skips.
func _way_there() -> void:
	var s := m.screens
	s.show_isles()
	await wait(0.4)
	for again in 2:
		var at: int = s.chart.likely()
		for i in Isles.MANY:                          # (one of theirs: in some wars it suggests the island of ours that is about to be attacked)
			if m.isles.ours(at) and not m.isles.ours(i) and m.isles.front(i):
				at = i
		Orders.give(m.isles, {"at": at, "plan": "blind"})
		m.fly(Sorties.ISLE)
		await wait(1.0)
		var g := m.game
		g.safe = 9999.0
		if g.player.wheels:
			g.player.wheels = false
			g.player.gear_out = false
			_put_up(g.player, 190.0)
		for i in 40:
			if g.goal_of != "trip":
				await wait(0.1)
		var far := Vector2(g.middle.x - g.player.position.x, g.middle.z - g.player.position.z).length()
		check("on the way to an island, and the line is there%s" % [" again on the next flight", ""][1 - again], g.goal_of == "trip" and not g.beach.hushed and far > 5000.0)
		check("it is no big hint", g.hint_t <= 0.0 or g.hint != "trip")
		if again == 0:
			for v: String in ["chase", "cockpit", "top"]:
				for i in 4:
					if g.view != v:
						await tap("view")
				await wait(0.9)
				await shot("way_" + v)
			for i in 4:
				if g.view != "chase":
					await tap("view")
			await tap("look", 0.12)
			await wait(0.3)
			check("a tap puts it away and skips nothing", g.beach.hushed and g.goal_of == "trip")
			await shot("way_hushed")
		put("look", true)
		await wait(1.2)
		put("look", false)
		var now := Vector2(g.middle.x - g.player.position.x, g.middle.z - g.player.position.z).length()
		check("holding it skips the flight%s" % [", also with the line put away", ""][again], g.goal_of != "trip" and now < 4400.0 and now < far - 500.0)
		await _leave()
		check("and back to the map", s.page == "isles" and int(m.isles.d.day) == 1)
	m.new_isles(1)
	s.show_isles()


## Out of a flight by way of the pause menu.
func _leave() -> void:
	await tap("pause")
	for i in m.screens.items.size() - 1 - m.screens.sel:
		await tap("down")
	await tap("ok")
	await wait(1.6)


## The big map, the binoculars, and picking a target.
func _eyes() -> void:
	var s := m.screens
	s.show_isles()
	await wait(0.4)
	Orders.give(m.isles, {"at": s.chart.likely(), "plan": "blind"})
	m.fly(Sorties.ISLE)
	await wait(1.0)
	var g := m.game
	g.safe = 9999.0
	if g.player.wheels:
		g.player.wheels = false
		g.player.gear_out = false
		_put_up(g.player, 190.0)
	await wait(0.6)
	var blind := DisplayServer.get_name() == "headless"      # (without a screen there is no pointer, and nothing to ask)
	check("no pointer on the screen, and the mouse cannot run into its edge", blind or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (pad and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN))
	if pad:                                           # Steam can turn a pad into a mouse at the same time
		var head := g.pad.head as Vector2
		await tap("flap_up", 0.05)
		await shove(Vector2(900, 200), 0.4)
		check("with the pad in his hands a mouse moves nothing", Press.by_pad() and m.mouse.length() < 0.001 and (g.pad.head as Vector2).distance_to(head) < 0.01 and Main.by_pad)
	var out_was := g.player.gear_out
	put("gear" if pad else "map", true)
	await wait(0.5)
	check("the map opens, and everything waits", s.page == "map" and m.paused and g.player.gear_out == out_was)
	put("gear" if pad else "map", false)
	await wait(0.5)
	await shot("map")
	var f := s.air.fields
	check("all eight runways are on it, the nearest first, one of them ours to land on", f.size() == 8 and f[0].far <= f[7].far and f.filter(func(q: Dictionary) -> bool: return q.home).size() == 1)
	check("nor on the map", blind or Input.mouse_mode == Input.MOUSE_MODE_HIDDEN)
	await tap("no")
	check("and back in the air", not s.up and not m.paused and g.state == "fly")
	await tap("pause")
	await tap("down")
	await tap("ok")
	check("the pause menu has it, too", s.page == "map")
	await tap("no")
	check("and goes back to that", s.page == "pause")
	await tap("no")
	g.player.speed = 120.0                            # (slow enough for wheels)
	g.player.vel = g.player.vel.normalized() * 120.0
	await wait(0.1)
	await tap("gear")
	check("a tap on that button is still the wheels", g.player.gear_out != out_was and not s.up)
	await tap("gear")
	var view := g.view
	put("view", true)
	await wait(0.5)
	put("view", false)
	await wait(0.4)
	check("the view button held: binoculars, no other view", g.spy.on and g.view == view and g.seated() == 0.0 and not g.player.body.visible and g.cam.fov < 14.0)
	var yaw := g.spy.yaw
	var nose := g.player.ahead()
	await sight("right", 0.5)
	check("they look round, and the plane flies on", wrapf(g.spy.yaw - yaw, -PI, PI) < -0.03 and nose.angle_to(g.player.ahead()) < 0.12)
	var fov := g.cam.fov
	await tap("flap_up" if pad else "wheel_up", 0.05)
	await wait(0.6)
	check("closer", g.cam.fov < fov * 0.7 and g.player.notch == 0)
	await shot("binoculars_close")
	await tap("view")
	check("the view button again: back in the plane, the same view as before", not g.spy.on and g.view == view and g.player.body.visible)
	await tap("view")
	check("and a tap is still the next view", g.view != view and not g.spy.on)
	for i in 4:
		if g.view != "chase":
			await tap("view")
	put("look", true)
	await wait(1.2)
	put("look", false)
	await wait(0.5)
	put("view", true)
	await wait(0.5)
	put("view", false)
	var home := World.near(g.field, g.player.position) - g.spy.eye()
	g.spy.yaw = atan2(-home.x, -home.z) + 0.02
	g.spy.pitch = asin(home.normalized().y)
	await wait(0.6)
	await shot("far_6")
	var cost := [await _cost()]
	await tap("flap_up" if pad else "wheel_up", 0.05)
	await wait(0.8)
	await shot("far_12")
	cost.append(await _cost())
	await tap("view")
	await wait(0.4)
	cost.append(await _cost())
	print("AB EYES the picture takes %.2f ms at 6 times, %.2f ms at 12 times, %.2f ms with the bare eye" % cost)
	for i in 3:                                       # over their island, looking down at it
		await wait(0.5)
		var to := g.middle - g.player.position
		_put_up(g.player, 170.0)
		g.player.face((to + Vector3.DOWN * 900.0).normalized())
		g.aim.reset()
	await wait(0.4)
	var seen := {}
	for i in 5:
		await tap("next", 0.05)
		if g.choice.who:
			seen[g.choice.who.get_instance_id()] = true
	check("X goes from one target to the next, not to and fro", seen.size() == 5 and g.mark == g.choice.who)
	await shot("picked")
	var his := g.choice.who
	g.player.face(Vector3(-g.player.ahead().x, 0.2, -g.player.ahead().z).normalized())
	g.aim.reset()
	await wait(0.8)
	check("what he has picked stays picked, behind his back, too", g.choice.who == his and g.mark == his and g.lock == 0.0)
	await shot("picked_behind")
	g.arm = "bomb"
	g.kind = "smart"
	await wait(0.2)
	var at := his.position + Vector3(420, 0, 0)
	check("a guided bomb goes for it, not for what is nearer", g.strike._best_for_guided(at) == his or not his.kind in Foe.GROUND)
	put("next", true)
	await wait(0.8)
	put("next", false)
	check("X held: the sights choose again", g.choice.who == null)
	put("view", true)
	await wait(0.5)
	put("view", false)
	g.spy.pitch = -0.5
	await wait(0.5)
	await tap("next", 0.05)
	check("through the binoculars he can mark a place on the ground", g.choice.who != null and g.choice.who.position.y <= World.floor_y(g.choice.who.position.x, g.choice.who.position.z) + 3.0)
	await shot("marked")
	await tap("view")
	await _leave()
	check("and back to the war's map", s.page == "isles")
	m.new_isles(1)
	s.show_isles()


## Level, clean and high up, at this speed.
func _put_up(p: Craft, v: float) -> void:
	p.position.y = 1600.0
	p.speed = v
	p.face(Vector3(p.ahead().x, 0, p.ahead().z).normalized())
	p.notch = 0
	p.flap = 0.0
	m.game.aim.reset()
	p.lever = p.lever_for(v)
	p.rpm = p.lever


## Does it hit what he has picked? One house of a city, from two heights, and one fighter out of two.
func _aimed() -> void:
	var s := m.screens
	for q: Array in [["condor", 1300.0, 5500.0, 200.0], ["sr71", 14000.0, 23000.0, 520.0]]:
		m.game.plane = Planes.find(q[0])
		m.save.plane = q[0]
		m.fly(Sorties.FREE)
		await wait(2.0)
		var g := m.game
		g.safe = 9999.0
		alone = true
		g.player.wheels = false
		g.player.gear_out = false
		var house: Town.Block = null
		for b: Town.Block in g.town.blocks:
			if b.kind == "c_store" and (house == null or b.at.distance_to(g.town.centre) < house.at.distance_to(g.town.centre)):
				house = b
		g.player.position = house.at + Vector3(0, 0, float(q[2]))
		_put_up(g.player, float(q[3]))
		g.player.position.y = float(q[1])
		g.player.speed = float(q[3])
		g.player.face(Vector3.FORWARD)
		g.choice._new_spot(house, house.at)
		g.arm = "bomb"
		g.kind = "smart"
		var dropped := false
		var full := house.hp
		var t0 := g.clock                             # (seconds, not pictures: a Deck draws 90 of them)
		while g.clock - t0 < 100.0:
			await m.get_tree().process_frame
			g.player.position.x = house.at.x + 180.0      # (we fly past it on one side: the bomb has to steer)
			g.player.position.y = float(q[1])
			if not dropped:
				g.player.vel = Vector3.FORWARD * float(q[3])
			if not dropped and g.strike.pick == g.choice.spot and g.choice.spot != null and g.strike.drop_flat() < 300.0:
				await tap("rocket", 0.05)
				dropped = true
			if dropped and g.strike.drops.is_empty():
				break
		print("AB AIM %s from %d m: %s, the house %.0f of %.0f, %.0f m beside it" % [q[0], int(q[1]), "dropped" if dropped else "not dropped", house.hp, full, Vector2(g.strike.hit_at.x - house.at.x, g.strike.hit_at.z - house.at.z).length()])
		check("a guided bomb hits the house he has picked (%s, %d m up)" % [q[0], int(q[1])], dropped and house.hp < full * 0.5 and Vector2(g.strike.hit_at.x - house.at.x, g.strike.hit_at.z - house.at.z).length() < 45.0)
		alone = false
	var g := m.game
	var ahead := g.player.ahead()
	for f in g.foes.duplicate():
		if f.kind == "air":
			g.drop(f)
	_put_up(g.player, 220.0)
	g.player.position.y = 2500.0
	await wait(0.2)
	ahead = g.player.ahead()
	var side := ahead.cross(Vector3.UP).normalized()
	var near := g.spawn("viper", g.player.position + ahead * 900.0, ahead)
	var far := g.spawn("viper", g.player.position + ahead * 1100.0 + side * 230.0, ahead)
	await wait(0.1)
	g.arm = "missile"
	g.choice.take(far)
	var t1 := g.clock
	while g.clock - t1 < 1.1:
		far.position = g.player.position + g.player.ahead() * 1100.0 + side * 230.0
		near.position = g.player.position + g.player.ahead() * 900.0
		await m.get_tree().process_frame
	check("the lock is on the one he has picked, not on the one before his nose", g.mark == far and g.lock >= 1.0)
	await tap("rocket")
	check("and the missile goes after that one", not g.rockets.is_empty() and g.rockets.back().target == far and near.hp >= near.full)
	await _leave()
	m.save.plane = "merlin"
	m.new_isles(1)
	s.show_isles()


## AIM: the nose gets to the circle, power doesn't stop the turn, and the look button shows whom he has picked.
func _circle() -> void:
	Snd.opt.steer = 3
	m.save.plane = "merlin"
	m.game.plane = Planes.find("merlin")
	m.fly(-1)
	await wait(1.8)
	var g := m.game
	var p := g.player
	g.skill = 0.0
	g.safe = 9999.0
	alone = true
	_put_up(p, 200.0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z), 0.0) + 1500.0
	g.aim.reset()
	await wait(0.3)
	g.aim.pitch += deg_to_rad(5.0)
	await wait(2.5)
	check("AIM: the nose gets all the way to the circle (%.2f deg)" % rad_to_deg((-p.att.z).angle_to(g.aim.dir())), (-p.att.z).angle_to(g.aim.dir()) < deg_to_rad(0.3))
	await shot("circle_there")
	if pad:
		_put_up(p, 200.0)
		p.position.y = maxf(World.solid_y(p.position.x, p.position.z), 0.0) + 1500.0
		g.aim.reset()
		p.lever = 0.5
		await wait(0.3)
		g.aim.pitch = 0.05
		g.aim.yaw -= deg_to_rad(80.0)
		left_now = Vector2(sin(0.4), cos(0.4))        # for more power, and not quite straight
		await wait(5.0)
		left_now = Vector2.ZERO
		check("more power with a slanted thumb: the turn goes on (%.1f deg left)" % rad_to_deg((-p.att.z).angle_to(g.aim.dir())), (-p.att.z).angle_to(g.aim.dir()) < deg_to_rad(4.0) and p.lever > 0.95)
		await sight("right", 1.6)
		check("the stick brings the circle no further than 35 degrees ahead", (-p.att.z).angle_to(g.aim.dir()) < deg_to_rad(38.0))
		await wait(2.0)
	alone = false                                     # (that would put him somewhere else at every picture)
	var f := p.ahead()
	var who := g.spawn("viper", p.position + f.rotated(Vector3.UP, 1.4) * 1300.0, f)
	g.choice.take(who)
	await wait(0.1)
	put("look", true)
	for i in 25:
		who.position = p.position + f.rotated(Vector3.UP, 1.4) * 1300.0
		await m.get_tree().process_frame
	check("look held: he sees whom he has picked, 80 degrees to the side", g.choice.shown() and (-g.cam.global_basis.z).angle_to(who.position - g.cam.position) < 0.3)
	await shot("circle_look")
	if pad:
		lean("right", true, LOOK)
	else:
		await shove(Vector2(500, 0), 0.4)
	await wait(0.4)
	check("and as soon as he moves the %s he looks round himself" % ("stick" if pad else "mouse"), not g.choice.shown())
	if pad:
		lean("right", false, LOOK)
	put("look", false)
	g.choice.who = null
	await wait(0.3)
	alone = false
	Snd.opt.steer = 1


## What the picture of the world costs the graphics chip, in ms: the middle one of ninety.
func _cost() -> float:
	var all := []
	for i in 90:
		await m.get_tree().process_frame
		all.append(RenderingServer.viewport_get_measured_render_time_gpu(m.sv.get_viewport_rid()))
	all.sort()
	return all[45]
