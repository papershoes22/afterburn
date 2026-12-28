extends "res://dev/keys_ship.gd"
## Presses every control the way the player does (--keys pad | --keys keys) and checks that it did its job. --shots DIR takes a
## picture of each screen.


func _init(main: Main) -> void:
	m = main
	var a := Main.args
	pad = a[a.find("--keys") + 1] != "keys"
	if a.has("--shots"):
		out = a[a.find("--shots") + 1].split(",")[0]
	run.call_deferred()


func run() -> void:
	var s := m.screens
	if pad:
		_tie()
	await wait(1.6)
	check("the first time it asks how to fly, and suggests AIM", s.up and s.page == "ways" and s.sel == 0 and s.items[0] == "AIM")
	await shot("ways")
	for i in 4:
		await tap("down")
	check("down goes round the four ways", s.sel == 0)
	await tap("down")
	await tap("ok")
	await wait(0.4)
	await shot("title")
	check("title is up, the way is ASSISTED", s.up and s.page == "title" and int(Snd.opt.steer) == 1)
	if Main.args.has("--part"):                       # one piece of all this by itself: --part trident
		await call("_" + Main.args[Main.args.find("--part") + 1])
		print("AB DONE %d bad, controls: %s" % [bad, "gamepad" if pad else "keyboard"])
		m.get_tree().quit()
		return
	await _isles()
	await tap("down")
	await tap("ok")
	check("THE WAR opens", s.page == "sorties" and s.first == Sorties.STRIKES and s.items.size() == Sorties.FREE - Sorties.STRIKES)
	await shot("missions")
	var free := true
	for i in s.items.size():
		free = free and s.unlocked(s.first + s.sel)
		await tap("down")
	check("every one of them is open from the start, and the list goes round", free and s.sel == 0)
	await tap("ok")
	check("a mission goes to the hangar, with the plane it suggests", s.page == "hangar" and s.pick == Sorties.STRIKES and m.game.plane.id == Sorties.LIST[Sorties.STRIKES].best)
	await wait(0.6)
	await shot("mission_hangar")
	await tap("no")
	check("back to the same list", s.page == "sorties" and s.first == Sorties.STRIKES)
	for i in s.items.size():
		if Sorties.LIST[s.first + s.sel].id == "vesper":
			break
		await tap("down")
	await tap("ok")
	await wait(0.6)
	check("the gunship's mission has only the gunship", s.page == "hangar" and s.fleet.size() == 1 and m.game.plane.id == "ac130")
	await shot("gunship_hangar")
	await tap("right")
	check("and nothing else to choose", m.game.plane.id == "ac130")
	await tap("no")
	await tap("no")
	check("and to the title", s.page == "title")
	await tap("down")
	await tap("down")
	await tap("ok")
	check("FREE FIRE goes to the hangar", s.page == "hangar" and s.pick == Sorties.FREE)
	await wait(0.3)
	await shot("free_fire")
	var mine: String = m.game.plane.id
	await tap("down")
	check("there, down takes the next town and keeps the plane", s.page == "hangar" and Sorties.place == 1 and m.game.plane.id == mine)
	await tap("right")
	check("and right the next plane", m.game.plane.id != mine and Sorties.place == 1)
	await tap("left")
	for i in Sorties.PLACES.size() - 1:
		await tap("down")
	check("the towns go round", Sorties.place == 0)
	await tap("up")
	check("and backwards", Sorties.place == Sorties.PLACES.size() - 1)
	await shot("free_fire_town")
	await tap("down")
	await tap("no")
	check("and back to the title", s.page == "title")
	for i in 5:
		await tap("down")
	check("down moves", s.sel == 5)
	await tap("ok")
	check("controls open", s.page == "controls")
	await shot("controls")
	await tap("right")
	check("right turns the page", s.sheet == 1)
	await shot("controls_2")
	await tap("right")
	check("and again: gunners and cameras", s.sheet == 2)
	await shot("controls_3")
	await tap("right")
	check("and once more: helicopters", s.sheet == 3)
	await shot("controls_4")
	await tap("right")
	check("and the battleship", s.sheet == 4)
	await shot("controls_ship")
	await tap("right")
	check("and the last: what only one plane can do", s.sheet == 5)
	await shot("controls_tricks")
	Snd.opt.steer = 3
	await tap("right")
	check("and round to the first, now for AIM", s.sheet == 0)
	await shot("controls_aim")
	Snd.opt.steer = 1
	await tap("no")
	check("back to title", s.page == "title")
	for i in 6:
		await tap("down")
	await tap("ok")
	check("options open", s.page == "options")
	var was: int = Snd.opt.music
	await tap("left")
	check("left turns music down", int(Snd.opt.music) == was - 1)
	await tap("right")
	check("right turns it up", int(Snd.opt.music) == was)
	for i in 3:
		await tap("down")
	await tap("ok")
	await wait(0.5)
	check("graphics switch to medium, at once", int(Snd.opt.look) == 2 and Look.rich() and not Look.heavy() and m.game.world.mat.shader != Look.PLAIN and m.game.fx.puffs.instance_count == int(Look.PUFFS[2]) and m.game.sun_cam.sv.size.x == int(Look.SUN_SIDE[2]))
	await shot("options_medium")
	await tap("ok")
	await wait(0.5)
	check("then to heavy", int(Snd.opt.look) == 1 and Look.heavy() and m.game.world.mat.shader != Look.PLAIN and m.game.fx.puffs.instance_count == int(Look.PUFFS[1]) and m.game.sun_cam.sv.size.x == int(Look.SUN_SIDE[1]))
	await shot("options_heavy")
	await tap("ok")
	await wait(0.5)
	check("and back to normal", int(Snd.opt.look) == 0 and not Look.rich() and m.game.world.mat.shader == Look.PLAIN and m.game.fx.puffs.instance_count == int(Look.PUFFS[0]))
	await tap("left")
	await wait(0.3)
	check("left goes the other way round, to heavy", int(Snd.opt.look) == 1)
	await tap("right")
	await wait(0.3)
	check("right to normal again", int(Snd.opt.look) == 0)
	await tap("down")
	await tap("ok")
	check("rumble switches", Snd.opt.rumble == false)
	await tap("ok")
	await tap("down")
	await tap("ok")
	check("steering switches to full real", int(Snd.opt.steer) == 2)
	await shot("options")
	await tap("ok")
	check("then to simple", int(Snd.opt.steer) == 0)
	await tap("ok")
	check("then to AIM", int(Snd.opt.steer) == 3)
	await tap("ok")
	check("and round to assisted", int(Snd.opt.steer) == 1)
	await tap("down")
	for i in 3:
		await tap("right")
		check("helicopter: the next way", int(Snd.opt.heli) == [2, 0, 1][i])
	await tap("down")
	await tap("ok")
	check("helicopter lift: the triggers", Snd.opt.pull == true)
	await shot("options_heli")
	await tap("ok")
	check("and back to the left stick", Snd.opt.pull == false)
	await tap("down")
	await tap("ok")
	check("stick switches", Snd.opt.invert == true)
	await tap("ok")
	check("stick switches back", Snd.opt.invert == false)
	await tap("down")
	await tap("ok")
	check("the right stick switches to the rudder", Snd.opt.rudder == true)
	await tap("ok")
	check("and back to looking around", Snd.opt.rudder == false)
	await tap("down")
	await tap("right")
	check("aim speed goes up", int(Snd.opt.aim_speed) == 6)
	await tap("left")
	check("and down", int(Snd.opt.aim_speed) == 5)
	await tap("down")
	await tap("ok")
	check("aim up switches", Snd.opt.aim_invert == true)
	await shot("options_aim")
	await tap("ok")
	check("and back", Snd.opt.aim_invert == false)
	await tap("down")
	await tap("ok")
	check("BACK goes to title", s.page == "title")
	for i in 3:
		await tap("down")
	await tap("ok")
	check("the air campaign opens", s.page == "sorties" and s.first == 0)
	await shot("sorties")
	var top := s.sel
	await tap("down")
	check("a locked sortie stays shut", s.sel == top + 1 and not s.unlocked(s.sel))
	await tap("ok")
	await wait(0.8)
	check("still on the list", s.page == "sorties")
	await shot("locked")
	for i in 10:
		await tap("down")
	await shot("list_end")
	check("the list scrolls", s.sel == top + 11)
	for i in 11:
		await tap("up")
	await tap("ok")
	await wait(0.6)
	check("the hangar opens", s.page == "hangar")
	check("the hangar has every plane but the two rockets, the shuttle and the battleship", s.fleet.size() == Planes.LIST.size() - 4)
	for i in s.fleet.size():
		check("the hangar shows %s" % s.fleet[s.sel].name, m.game.plane.id == s.fleet[s.sel].id)
		check("what it says about %s has room" % s.fleet[s.sel].name, Pix.wrap(s.fleet[s.sel].text, 33).size() <= 3)
		await wait(0.7)
		await shot("hangar_" + str(s.fleet[s.sel].id))
		await tap("right")
	await tap("left")
	await tap("right")
	check("left and right choose", s.sel == 0)
	await tap("no")
	check("back from the hangar", s.page == "sorties")
	await tap("ok")
	await tap("ok")
	await wait(1.4)
	var g := m.game
	check("sortie one starts on the runway", g.state == "fly" and g.player.wheels and g.sortie == 0 and not s.up)
	await wait(1.0)
	await shot("runway")
	check("standing still until the throttle opens", g.player.speed < 1.0)
	check("the flaps stand at take-off", g.player.notch == 2)
	put("boost", true)
	await wait(0.4)
	put("boost", false)
	var set_to := g.player.lever
	await wait(0.8)
	check("the throttle stays where it is put", set_to > 0.2 and set_to < 0.75 and is_equal_approx(g.player.lever, set_to) and g.player.rpm > 0.15)
	put("boost", true)
	await wait(2.8)
	check("all the way: the afterburner", g.player.speed > 12.0 and g.player.boost and is_equal_approx(g.player.lever, 1.1))
	put("boost", false)
	await wait(0.3)
	check("it burns on with the trigger let go", g.player.boost)
	put("less", true)
	await wait(1.2)
	var v := g.player.speed
	await wait(1.0)
	check("less: engine to idle, and the wheel brakes hold", g.player.speed < v - 4.0 and g.player.lever == 0.0 and g.player.brake)
	put("less", false)
	put("boost", true)
	for i in 100:
		await wait(0.1)
		if g.player.speed > 66.0:
			break
	lean("up", true)
	await wait(1.6)
	check("pulling lifts off", not g.player.wheels)
	await shot("takeoff")
	await wait(1.2)
	lean("up", false)
	await tap("gear")
	check("the wheels come up", not g.player.gear_out)
	await tap("flap_up")
	check("flaps up a step", g.player.notch == 1)
	await tap("flap_up")
	check("and all the way", g.player.notch == 0)
	await wait(4.0)
	put("boost", false)
	put("less", true)
	await wait(0.5)
	put("less", false)
	check("less engine, and it stays there", g.player.lever > 0.35 and g.player.lever < 0.8 and not g.player.boost)
	lean("right", true)
	await wait(0.45)
	lean("right", false)
	check("right rolls right", g.player.bank < -0.5)
	var a := g.player.ahead()
	lean("up", true)
	await wait(0.9)
	lean("up", false)
	check("and pulling turns it right", a.cross(g.player.ahead()).y < -0.05)
	await shot("turn")
	var tilt := g.player.bank
	lean("left", true)
	await wait(0.35)
	lean("left", false)
	check("left rolls back", wrapf(g.player.bank - tilt, -PI, PI) > 0.4)
	var gee := g.player.gee
	lean("down", true)
	await wait(0.5)
	check("down pushes", g.player.gee < gee - 0.8)
	lean("down", false)
	g.player.position.y = 900.0
	g.player.face(Vector3(g.player.ahead().x, 0, g.player.ahead().z).normalized())
	await wait(0.6)
	var f := g.fired
	put("fire", true)
	await wait(0.6)
	await shot("gun")
	put("fire", false)
	check("the gun fires", g.fired > f + 5)
	var r := g.rack
	await tap("rocket")
	check("a missile goes", g.rack < r and g.rockets.size() > 0)
	await shot("missile")
	await tap("swap")
	check("swap picks the bombs", g.arm == "bomb")
	await wait(0.8)
	await shot("bombsight")
	check("the bomb sight finds the ground", not g.drop_at.is_empty())
	await tap("rocket", 0.05)
	check("a bomb drops", g.bombs == 3 and g.strike.drops.size() == 1)
	await shot("bomb")
	var height := g.player.position.y
	await wait(0.6)
	if pad:                                           # still pushed from flying when the camera opens
		lean("right", true)
	put("look", true)
	await wait(0.5)
	if pad:
		check("a stick still held from flying does not move the bomb camera", g.strike.watching and not g.strike.by_hand)
		lean("right", false)
	check("holding look follows the bomb", g.strike.watching and g.strike.eye != null and g.cam.position.distance_to(g.strike.eye.position) < 60.0)
	check("the cockpit and the sights are away", g.seated() == 0.0)
	await shot("bomb_camera")
	for i in 260:
		await wait(0.1)
		if g.strike.hit_age < 5.0:
			break
	await wait(1.5)
	check("it stays and shows where the bomb hit", g.strike.watching and g.cam.position.distance_to(g.strike.hit_at) < 420.0)
	check("the plane kept its height by itself", absf(g.player.position.y - height) < 180.0 and g.state == "fly")
	await shot("bomb_damage")
	var turn := g.strike.turn
	await sight("right", 0.8)
	check("the camera goes round it", g.strike.by_hand and absf(wrapf(g.strike.turn - turn, -PI, PI)) > 0.25)
	var up := g.cam.position.y
	await sight("down", 0.6)
	check("and up (or down)", absf(g.cam.position.y - up) > 6.0)
	if pad:                                           # the right thumb holds the button: the left stick does all that, too
		turn = g.strike.turn
		lean("right", true)
		await wait(0.8)
		lean("right", false)
		check("the left stick takes it round, too", wrapf(g.strike.turn - turn, -PI, PI) > 0.25)
		up = g.strike.lift
		lean("up", true)
		await wait(0.5)
		lean("up", false)
		check("and down", g.strike.lift < up - 0.2)
		await wait(0.1)
	var far := g.strike.far
	if pad:
		put("zoom", true)
		await wait(0.6)
		put("zoom", false)
	else:
		for i in 4:
			await tap("wheel_up", 0.03)
	check("nearer", g.strike.far < far * 0.85)
	await shot("bomb_camera_moved")
	if pad:
		far = g.strike.far
		var shot_now := g.fired
		put("fire", true)
		await wait(0.6)
		put("fire", false)
		check("further, and the gun is quiet", g.strike.far > far * 1.15 and g.fired == shot_now)
	else:
		put("zoom", true)
		await wait(0.4)
		check("and it zooms", g.cam.fov < 45.0)
		put("zoom", false)
	put("look", false)
	await wait(0.2)
	check("letting go is back in the plane", not g.strike.watching and g.cam.position.distance_to(g.player.position) < 140.0)
	await wait(8.0)
	put("look", true)
	await wait(0.3)
	check("later on it only looks at the target", not g.strike.watching)
	put("look", false)
	await tap("swap")
	check("swap goes on to the next kind", g.arm == "bomb" and g.kind == "cluster")
	await tap("swap")
	check("and the next", g.arm == "bomb" and g.kind == "smart")
	await tap("swap")
	check("and round to the missiles", g.arm == "missile")
	await tap("swap_back")
	check("swap back goes the other way", g.arm == "bomb" and g.kind == "smart")
	await tap("swap")
	check("swap goes back to the missiles", g.arm == "missile")
	put("roll", true)
	await wait(0.10)
	check("barrel roll", g.player.spin > 0.0)
	put("roll", false)
	await wait(1.1)
	v = g.player.speed
	put("less", true)
	await wait(1.8)
	print("AB air brake: %.0f to %.0f m/s, brake %s lever %.2f, climbing %.0f m/s" % [v, g.player.speed, g.player.brake, g.player.lever, g.player.vel.y])
	check("holding less opens the air brake", g.player.brake and g.player.speed < v - 8.0)
	put("less", false)
	await wait(0.2)
	check("let go: it closes", not g.player.brake)
	if not pad:
		put("brake", true)
		await wait(0.2)
		check("the air brake has a key of its own", g.player.brake and g.player.lever == 0.0)
		put("brake", false)
	await _levers(g)
	await _aim(g)
	await tap("view")
	await wait(1.2)
	check("cockpit view", g.view == "cockpit" and g.seated() > 0.9)
	await shot("cockpit")
	for q: Array in [["right", 0.6], ["left", -0.6]]:
		lean(q[0], true, LOOK)
		await wait(0.8)
		check("the head turns %s" % q[0], g.head.x * signf(q[1]) > absf(q[1]))
		await shot("look_" + str(q[0]))
		lean(q[0], false, LOOK)
	lean("up", true, LOOK)
	await wait(0.8)
	check("the head turns up", g.head.y > 0.4)
	lean("up", false, LOOK)
	lean("down", true, LOOK)
	await wait(0.8)
	check("the head turns down", g.head.y < -0.3)
	await shot("look_down")
	lean("down", false, LOOK)
	await wait(0.6)
	check("and back to the front", g.head.length() < 0.12)
	await tap("view")
	await wait(1.2)
	check("overhead view", g.view == "top")
	await shot("top")
	lean("left", true)
	await wait(5.5)
	lean("left", false)
	check("overhead: left flies left", Vector2(g.player.ahead().x, g.player.ahead().z).normalized().x < -0.9)
	await tap("view")
	await wait(1.2)
	check("chase view", g.view == "chase")
	put("look", true)
	await wait(0.4)
	check("look is held", g.pad.look)
	await shot("look")
	put("look", false)
	put("next", true)
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	put("next", false)
	Snd.opt.steer = 0
	a = g.player.ahead()
	lean("right", true)
	await wait(2.0)
	lean("right", false)
	check("easy steering turns right", a.cross(g.player.ahead()).y < -0.2)
	Snd.opt.steer = 1
	g.player.position.y = 1500.0
	await tap("pause")
	check("pause", m.paused and s.page == "pause")
	await shot("pause")
	var c := g.clock
	await wait(0.8)
	check("time stands still", is_equal_approx(c, g.clock))
	await tap("pause")
	await wait(0.2)
	check("pause again goes on", not m.paused and not s.up)
	g.hull = 1.0
	g.safe = 0.0
	g.hit_me(5.0, g.player.position + Vector3.UP * 20.0)
	check("shot down: eject (%s, %d jets, hull %d, by %s)" % [g.state, g.jets, int(g.hull), g.hurt_by], g.state == "eject" and g.jets == 2)
	await wait(0.7)
	await shot("eject")
	await wait(2.4)
	check("parachute", g.state == "chute")
	await shot("chute")
	await wait(3.4)
	await shot("pickup")
	await wait(2.5)
	check("a new jet", g.state == "fly" and g.jets == 2 and g.hull > 60.0)
	await shot("again")
	g.safe = 0.0
	g.player.position.y = World.floor_y(g.player.position.x, g.player.position.z) + 120.0
	g.player.face(Vector3(0.5, -0.9, 0.2).normalized())
	await wait(1.2)
	check("into the ground: a crash", g.state == "crash" and g.jets == 1)
	await shot("crash")
	await wait(4.6)
	check("and another jet", g.state == "fly" and g.jets == 1 and g.hull > 60.0)
	g.safe = 0.0
	g.hull = 1.0
	g.hit_me(5.0, g.player.position)
	await wait(14.0)
	check("no jets left: failed", s.up and s.page == "debrief" and not s.res.won)
	await shot("failed")
	await tap("ok")
	await wait(1.5)
	check("TRY AGAIN starts it again", m.game.sortie == 0 and m.game.player.wheels)
	# straight to the end: come home
	g = m.game
	g.step_i = g.steps.size() - 2
	g.step_t = 0.0
	g.player.wheels = false
	g.player.gear_out = false
	g.player.gear = 0.0
	g.player.air_t = 9.0
	g.player.position = g.field + Vector3(0, 5.0 + 1500.0 * 0.0612 + 14.0, 470.0 + 1500.0)
	g.player.speed = 120.0
	g.player.face(Vector3(0, -0.05, -1))
	await wait(0.5)
	check("the way home is up", g.landing and g.goal_of == "home")
	await tap("gear")
	check("the wheels come down", g.player.gear_out)
	for i in 3:
		await tap("flap_down")
	check("the flaps go down to landing", g.player.notch == 3)
	await wait(2.0)
	await shot("approach")
	put("look", true)
	await wait(1.6)
	put("look", false)
	check("holding look skips the landing", not g.landing)
	await wait(9.0)
	check("won: results", s.up and s.page == "debrief" and s.res.won)
	await shot("won")
	check("saved", FileAccess.get_file_as_string("user://save.json").contains("\"first\""))
	await tap("ok")
	await wait(1.6)
	check("NEXT SORTIE goes to the hangar", s.page == "hangar" and s.pick == 1)
	await tap("ok")
	await wait(1.6)
	check("and flies", m.game.sortie == 1 and m.game.state == "fly" and not m.game.player.wheels)
	await _leave()
	check("LEAVE goes to the title", s.page == "title")
	s.show_debrief({"won": true, "sortie": Sorties.FREE - 1, "razed": 45, "broken": 12, "damage": 312.0, "kills": 12, "score": 9000, "time": 280.0, "accuracy": 0.5, "jets_lost": 0, "grade": "A", "wave": 0, "bombs_in": 3, "bombs_out": 5})
	await wait(1.9)
	await shot("last_mission")
	await tap("ok")
	await wait(1.4)
	check("after the last mission: the list of missions", s.page == "sorties" and s.first == Sorties.STRIKES)
	await tap("no")
	s.show_debrief({"won": true, "sortie": Sorties.STRIKES - 1, "kills": 12, "score": 9000, "time": 280.0, "accuracy": 0.5, "jets_lost": 0, "grade": "S", "wave": 0, "bombs_in": 3, "bombs_out": 5})
	await wait(1.9)
	await shot("last")
	await tap("ok")
	check("the ending", s.page == "ending")
	await wait(8.5)
	await shot("ending")
	await tap("ok")
	await wait(1.4)
	check("ending goes to the title", s.page == "title")
	for i in 4:
		await tap("down")
	await tap("ok")
	await wait(0.4)
	check("Endless goes through the hangar", s.page == "hangar" and s.pick == -1)
	await tap("ok")
	await wait(1.6)
	check("Endless starts", m.game.sortie == -1 and m.game.state == "fly")
	await wait(2.0)
	await shot("endless")
	await _bomber()
	await _seats()
	await _hover()
	await _rotors()
	await _flock()
	await _circle()
	await _over()
	await _held()
	await _drogue()
	alone = false
	await _domes()
	await _unseen()
	await _rocket()
	await _trident()
	await _ship()
	await _siege()
	print("AB DONE %d bad, controls: %s" % [bad, "gamepad" if pad else "keyboard"])
	m.get_tree().quit()


## The island war's screens: the map, the orders, waiting, a new war, results, the end, saving. Comes from the title and goes back there.
func _isles() -> void:
	var s := m.screens
	await tap("ok")
	check("ISLAND WAR opens the map, with a new war", s.page == "isles" and m.isles != null and int(m.isles.d.day) == 1 and m.isles.count(Isles.OURS) == 1)
	check("it starts on an island we can attack", not m.isles.ours(s.chart.sel) and not m.isles.plans(s.chart.sel).is_empty())
	await wait(0.4)
	await shot("isles")
	var reached := 0
	for i in Isles.MANY:
		reached += int(await _walk_to(i))
	check("the stick reaches all eight islands", reached == Isles.MANY)
	var far := range(Isles.MANY).filter(func(i: int) -> bool: return m.isles.plans(i).is_empty())
	await _walk_to(far[0])
	await tap("ok")
	check("no orders for an island out of reach", s.page == "isles")
	await shot("isle_far")
	var goal := s.chart.likely()
	await _walk_to(goal)
	await tap("ok")
	check("ok shows what can be done", s.page == "orders" and s.items == Array(m.isles.plans(goal)) + (["hunt"] if Supply.feeds(m.isles, goal) >= 0 else []) and s.sel == 0)
	await tap("down")
	check("down goes to the next plan", s.sel == 1 and s.chart.plan == 1)
	await shot("orders")
	await tap("no")
	check("back to the map, on the same island", s.page == "isles" and s.chart.sel == goal)
	await tap("ok")
	await tap("down")
	await tap("ok")
	check("then what it can be given on the way", s.page == "with" and s.items == ["go", "ship", "destroyer", "bombs", "night"] and s.asked.with == [])
	await tap("down")
	await tap("ok")
	check("ok ticks a box", s.page == "with" and s.asked.with == ["ship"])
	await tap("down")
	await tap("ok")
	check("but there are not enough crates for everything", s.asked.with == ["ship"] and int(m.isles.d.isles[m.isles.base_for(goal)].crates) < 5)
	await shot("with")
	await tap("up")
	await tap("ok")
	check("and once more takes it back", s.asked.with == [])
	await tap("ok")
	await tap("up")
	await tap("ok")
	await wait(0.5)
	check("a plan goes to the hangar", s.page == "hangar" and s.pick == Sorties.ISLE and Orders.order.at == goal and Orders.order.plan == m.isles.plans(goal)[1])
	check("with every plane but the two rockets, the shuttle and the battleship", s.fleet.size() == Planes.LIST.size() - 4)
	await shot("isle_hangar")
	var mine: String = m.game.plane.id
	await tap("right")
	check("right takes the next plane", m.game.plane.id != mine)
	await tap("left")
	await tap("no")
	check("back to the boxes, as they were ticked", s.page == "with" and s.asked.with == ["ship"])
	await tap("no")
	check("and to the same plan", s.page == "orders" and s.sel == 1 and s.chart.sel == goal)
	await tap("ok")
	await tap("ok")
	await tap("ok")
	await wait(1.8)
	check("and it flies", m.game.sortie == Sorties.ISLE and m.game.state == "fly" and not s.up)
	await tap("pause")
	check("pause: resume, map, restart, controls, options, leave", s.page == "pause" and s.items == ["RESUME", "MAP", "RESTART", "CONTROLS", "OPTIONS", "LEAVE"])
	await tap("down")
	await tap("down")
	await tap("ok")
	await wait(1.6)
	check("RESTART flies the same order again", m.game.sortie == Sorties.ISLE and m.game.state == "fly" and m.game.clock < 3.0)
	await _leave()
	check("LEAVE goes back to the map, and no day has passed", s.page == "isles" and s.chart.sel == goal and int(m.isles.d.day) == 1 and int(m.isles.d.flown) == 0)
	await _walk_to(0)
	await tap("ok")
	check("at home: wait, try the guns, build, or a new war", s.page == "orders" and s.items == ["wait", "drill", "build", Screens.GIVE_UP])
	await shot("orders_home")
	await tap("ok")
	check("waiting lets a day go by", s.page == "isles" and int(m.isles.d.day) == 2 and int(m.isles.d.flown) == 0)
	await _walk_to(0)
	await tap("ok")
	await tap("up")
	await tap("ok")
	check("a new war: it asks first", s.page == "sure" and s.sel == 0)
	await shot("sure")
	await tap("ok")
	check("NO goes back", s.page == "orders" and int(m.isles.d.day) == 2)
	await tap("up")
	await tap("ok")
	await tap("down")
	var seed_was := int(m.isles.d.seed)
	await tap("ok")
	check("YES begins another one", s.page == "isles" and int(m.isles.d.seed) != seed_was and int(m.isles.d.day) == 1 and int(m.isles.d.no) == 1)
	await _isles_built()
	await _isles_flown()
	await _isles_saved()
	await tap("no")
	check("and from the map back to the title", s.page == "title" and s.sel == 0)


## Walks over the map to this island, the way the stick would.
func _walk_to(goal: int) -> bool:
	var from := m.screens.chart.sel
	var way := {from: []}
	var todo := [from]
	while not todo.is_empty() and not way.has(goal):
		var i: int = todo.pop_front()
		for d: Array in [["up", Vector2i.UP], ["down", Vector2i.DOWN], ["left", Vector2i.LEFT], ["right", Vector2i.RIGHT]]:
			var to := WarMap.toward(m.isles, i, d[1])
			if not way.has(to):
				way[to] = way[i] + [d[0]]
				todo.append(to)
	for d: String in way.get(goal, []):
		await tap(d)
	return m.screens.chart.sel == goal


## Building on the map, routes, the rocket by command, a look from above, and a gun of his own.
func _isles_built() -> void:
	var s := m.screens
	var w := m.isles
	var home: Dictionary = w.d.isles[0]
	home.crates = 12
	home.posts = [["flak", 0, 0], ["power", 0, 0]]
	await _walk_to(0)
	await tap("ok")
	await _row("build")
	await tap("ok")
	var f := s.fort
	check("BUILD DEFENSES: the island from close up", s.page == "fort" and f.visible and f.mode == "list" and f.rows().size() == Supply.ORDER.size() + Supply.FIELD.size() + 4)
	await _row("coast")
	await shot("fort")
	await tap("ok")
	check("a gun in his hand", f.mode == "place" and f.spot != Vector2.ZERO)
	for j in Input.get_connected_joypads():
		print("AB MAP stick %d \"%s\" at rest: %.6f %.6f" % [j, Input.get_joy_name(j), Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)])
	var worst := 0.0
	var slow := 0
	var beside := 0.0
	for i in 60:                                      # does the cursor stutter while the shading follows it?
		f.spot += Vector2(12, 0) * (1.0 if i < 30 else -1.0)
		await m.get_tree().process_frame
		worst = maxf(worst, m.think_ms)
		var t_was := Time.get_ticks_usec()
		f._shading()
		var took := (Time.get_ticks_usec() - t_was) / 1000.0
		worst = maxf(worst, took)
		slow += int(maxf(took, m.think_ms) > 6.0)
		beside = maxf(beside, f.paint_ms)
	print("AB MAP the cursor: at most %.2f ms of a picture, %d of 60 over 6 ms, the shading beside it %.1f ms" % [worst, slow, beside])
	check("the shading follows the cursor without holding up the picture", slow <= 3)      # (one hiccup is the computer, not the map)
	var from := f.spot
	lean("up", true)
	await wait(0.7)
	lean("up", false)
	lean("left", true)
	await wait(0.7)
	lean("left", false)
	check("the stick moves it, up is north and left is west", f.spot.y < from.y - 60.0 and f.spot.x < from.x - 60.0 and f.mode == "place")
	f.spot = Vector2(0, 50)
	await wait(0.3)
	await shot("fort_no")
	await tap("ok")
	check("not on the runway", f.mode == "place" and int(home.crates) == 12 and f.says == "THE RUNWAY IS HERE")
	f.spot = from
	await wait(0.3)
	await shot("fort_place")
	await tap("ok")
	check("here it can stand: three crates less, and it stands there", f.mode == "list" and int(home.crates) == 9 and home.posts.size() == 3 and home.posts[2][0] == "coast" and Vector2(home.posts[2][1], home.posts[2][2]).distance_to(from) < 2.0)
	check("from now on he builds himself", not w.d.auto)
	await _table(f)
	await _row("radar")
	await tap("ok")
	await tap("no")
	check("NO puts it back", f.mode == "list" and int(home.crates) == 9)
	await _row("take")
	await tap("ok")
	check("taking down: the first one is chosen", f.mode == "take")
	for i in 6:
		if home.posts[f._nearest(f.spot)][0] == "coast":
			break
		await tap(["up", "right", "down", "left"][i % 4])
	var it := f._nearest(f.spot)
	var kind: String = home.posts[it][0]
	await shot("fort_take")
	await tap("ok")
	check("it goes, and all but one of its crates come back", f.mode == "list" and home.posts.size() == 2 and int(home.crates) == 9 + int(Supply.KINDS[kind].cost) - 1)
	await _row("auto")
	await tap("ok")
	check("COMMAND BUILDS: yes", w.d.auto and w.d.auto_routes)
	await tap("ok")
	check("and no again", not w.d.auto)
	await tap("no")
	check("back to the orders, on the same row", s.page == "orders" and s.items[s.sel] == "build")
	await tap("no")
	# ---- a second island, and what travels between them
	var near: int = w.beside(0)[0]
	w.d.isles[near].own = Isles.OURS
	w.d.auto_routes = true
	s.show_isles(0)
	await wait(0.4)
	await tap("ok")
	await _row("send")
	await tap("ok")
	check("SEND SUPPLIES: where to", s.page == "route" and s.items == [str(near), "stay", "auto"] and s.items[s.sel] == "auto")
	await shot("route")
	await _row(str(near))
	await tap("ok")
	check("the route is set", s.page == "orders" and int(home.route) == near and not w.d.auto_routes)
	await tap("ok")
	await _row("stay")
	await tap("ok")
	check("and taken back", int(home.route) == -1)
	await tap("no")
	# ---- the rocket
	for q: Dictionary in w.d.isles:
		q.gives = ""
	home.gives = "launch"
	home.fuel = 7
	s.show_isles(0)
	await wait(0.4)
	await tap("ok")
	await _row("rocket")
	await tap("ok")
	check("the rocket: a satellite, supplies or the shuttle", s.page == "load" and s.items == ["sat", "lift", "shuttle"])
	await tap("up")
	home.crates = 0
	await tap("ok")
	check("no crates to build a shuttle: it stays where it is", s.page == "load" and s.sel == 2)
	await shot("shuttle_order")
	await tap("down")
	await tap("down")
	await tap("ok")
	check("he flies it, or command does", s.page == "how" and s.items == ["fly", "leave"] and s.asked.plan == "lift")
	await shot("rocket_how")
	await tap("no")
	check("back to what it carries", s.page == "load" and s.sel == 1)
	await tap("up")
	await tap("ok")
	await tap("ok")
	await wait(0.4)
	check("FLY: only the big rocket", s.page == "hangar" and s.fleet.size() == 1 and m.game.plane.id == "trident")
	await tap("no")
	check("and back to the orders", s.page == "orders" and s.items[s.sel] == "rocket")
	await tap("ok")
	await tap("ok")
	await tap("down")
	await tap("ok")
	check("command launches it: the satellite is up, the day is still ours", s.page == "isles" and int(w.d.sky_ours) == Supply.SEES_LESS and int(home.fuel) == 1 and int(w.d.day) == 1 and not m.news.is_empty())
	await shot("satellite")
	var far := 1
	for i in Isles.MANY:
		if not w.ours(i) and w.plans(i).is_empty():
			far = i
	await _walk_to(far)
	await tap("ok")
	check("now every island of theirs can be looked at", s.page == "orders" and s.items == ["above"])
	await tap("ok")
	check("from above", s.page == "fort" and f.theirs and f.visible)
	await wait(0.4)
	await shot("above")
	await tap("no")
	check("and back", s.page == "orders" and s.chart.sel == far)
	await tap("no")
	await _his_own_gun()
	await _follow_the_shell()
	await _way_there()
	await _eyes()
	await _aimed()
	await _practice()
	await _better()
	await _land_there()
	await _room_for_words()
	await _weather()
	await _air_raid()
	await _submarine()
	await _ranks()
	await _old_war()


## The commander's table: tilting, turning, going closer, what the card says, and their landing played through on it.
func _table(f: FortMap) -> void:
	var tb := f.table
	var was := [tb.tilt, tb.turn, tb.near]
	lean("up", true, LOOK)
	await wait(0.5)
	lean("up", false, LOOK)
	check("the right stick tilts the table: up looks more from above", tb.tilt < was[0] - 0.2)
	lean("right", true, LOOK)
	await wait(0.5)
	lean("right", false, LOOK)
	check("... and turns it", absf(wrapf(tb.turn - was[1], -PI, PI)) > 0.3)
	put("fire" if pad else "boost", true)
	await wait(0.6)
	put("fire" if pad else "boost", false)
	check("closer", tb.near > was[2] * 1.3)
	var close := tb.near
	put("boost" if pad else "less", true)
	await wait(0.5)
	put("boost" if pad else "less", false)
	check("... and further away again", tb.near < close * 0.85)
	await _row("coast")
	await tap("ok")
	await wait(0.6)
	var card: Dictionary = f.known.get("card", {})
	check("the card of the gun in his hand: what ground it is, and what it changes on every side", card.get("kind", "") == "coast" and card.rows.size() == f.ways.size() and card.cut.size() == FortCard.COLS)
	var there := f.dot(f.spot)
	f.spot += Vector2(300, 0)
	await wait(0.4)
	check("turned, the cursor is drawn where the place is", f.dot(f.spot).distance_to(there) > 8.0 or tb.near < 0.7)
	await shot("fort_card")
	await tap("no")
	await _row("try")
	await tap("ok")
	check("REHEARSE THEIR LANDING", f.mode == "show" and f.show != null and f.show.ends.size() == f.ways.size())
	var side := f.show.way
	await wait(1.6)
	await shot("fort_show")
	check("the ships are on their way", f.show.t > 20.0)
	await tap("ok")
	check("the next side", f.show.way != side or f.ways.size() == 1)
	await tap("no")
	check("back to the list, the table as he had it", f.mode == "list" and f.show == null and is_equal_approx(tb.near, f.before[2]))


## MAN THE GUNS: every kind of gun, how it turns, zooms and fires, and what happens when it is shot from under him.
func _his_own_gun() -> void:
	var s := m.screens
	if m.isles == null:
		m.new_isles(1)
	var w := m.isles
	var home: Dictionary = w.d.isles[0]
	home.posts = [["flak", 0, 0], ["flak", 0, 0], ["coast", 0, 0], ["coast", 0, 0], ["sam", 0, 0], ["radar", 0, 0], ["power", 0, 0], ["power", 0, 0]]
	w.d.raid = 0
	w.d.raid_in = 1
	w.d.force = 3
	s.show_isles()
	await wait(0.4)
	await tap("ok")
	await _row("guns")
	await shot("orders_guns")
	await tap("ok")
	await wait(2.0)
	var g := m.game
	var q := g.beach.post
	check("MAN THE GUNS: no plane, he sits at a gun", g.state == "fly" and g.seats.at == "post" and q.gun != null and not g.player.visible and g.grip() == "gun" and g.beach.posts.size() == 8)
	g.safe = 9999.0
	for i in 3:                                       # (he starts where he can see something, so that depends on where they come from)
		if q.gun.type != "coast":
			await tap("seat")
	await wait(1.0)
	await shot("gun_coast")
	var y := q.yaw
	await sight("right", 0.5)
	check("it turns", wrapf(q.yaw - y, -PI, PI) < -0.08)
	var p := q.pitch
	await sight("up", 0.4)
	check("and rises", q.pitch > p + 0.04)
	var fov := g.cam.fov
	put("zoom", true)
	await wait(0.6)
	check("it zooms", g.cam.fov < fov * 0.6)
	put("zoom", false)
	var jet := g.spawn("viper", g.player.position + Vector3(0, 300, 0) - g.cam.global_basis.z * 1500.0, g.cam.global_basis.z)
	g.foe_rocket(jet, g.player)
	await wait(0.1)
	check("a missile on its way to the gun: nobody tells him to roll (%s)" % m.hud.against_it(), g.rockets_at_me() == 1 and m.hud.against_it().contains("YOUR GUN") and not m.hud.against_it().contains(Main.key("roll") + ":"))
	for i in 12:                                      # (it blinks)
		if fmod(m.hud.seen, 0.32) < 0.12:
			break
		await wait(0.03)
	await shot("gun_missile")
	for r in g.rockets.duplicate():
		g.rockets.erase(r)
		r.queue_free()
	await _shells_and_planes(g, q, jet)
	var f := g.fired
	put("fire", true)
	await wait(0.4)
	await shot("gun_coast_fires")
	put("fire", false)
	check("one shell, then it has to be loaded", g.fired == f + 1 and q.wait > 1.0 and q.shells.any(func(z: Array) -> bool: return not z[4]))
	var was := q.gun
	await tap("swap")
	check("the next one like this", q.gun != was and q.gun.type == "coast")
	await tap("seat")
	check("another kind: flak", q.gun.type == "flak")
	await wait(0.6)
	f = g.fired
	put("fire", true)
	await wait(0.6)
	await shot("gun_flak")
	put("fire", false)
	check("it fires fast and gets hot", g.fired > f + 6 and g.heat > 0.02)
	await tap("seat")
	check("another kind: the launcher", q.gun.type == "sam")
	var plane := g.spawn("bomber", q.gun.position + q.dir() * 1300.0 + Vector3.UP * 60.0, Vector3.RIGHT)
	plane.goal = plane.position + Vector3.RIGHT * 9000.0
	for i in 40:
		var to := plane.position - g.player.position
		q.yaw = atan2(-to.x, -to.z)
		q.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
		await wait(0.05)
	check("it locks on to a plane", g.mark != null and g.lock >= 1.0)
	await shot("gun_launcher")
	var many := g.rockets.size()
	await tap("fire")
	check("and a missile goes up", g.rockets.size() == many + 1 and q.wait > 1.0)
	was = q.gun
	g.harm(was, 9999.0, was.position, false)
	await wait(0.6)
	check("his gun is gone: on to another one", q.gun != was and q.gun != null and g.state == "fly")
	for z in g.beach.posts:
		if z.type == "gen" and z.alive():
			g.harm(z, 9999.0, z.position, false)
	await wait(0.8)
	var extra := g.beach.field_gun                    # (the one the crews have pulled to the beach, if they had to: it has its own power)
	check("no generator: everything that needs power is dark, and he sits at a gun that needs none", g.beach.out_of_power and (q.gun.type == "flak" or q.gun == extra) and q.usable().size() == 2 + int(extra != null))
	await shot("gun_dark")
	await _leave()
	check("LEAVE: back on the map, nothing has happened", s.page == "isles" and int(w.d.day) == 1 and home.posts.size() == 8)
	m.fly(Sorties.ISLE)
	await wait(2.0)
	g = m.game
	q = g.beach.post
	g.safe = 9999.0
	g.hull = float(g.plane.hull) * 0.4
	was = q.gun
	await tap("swap")
	await tap("swap")
	for i in 8:
		if q.gun != was:
			await tap("swap")
	check("coming back to a damaged gun it is still damaged", q.gun == was and g.hull < float(g.plane.hull) * 0.45)
	g.win()
	await wait(0.5)
	await tap("pause")
	check("what is won stays won: no pause any more, so nobody can leave it", not m.paused and g.state == "won")
	await wait(7.0)
	check("and the day counts", s.page == "isle_debrief" and int(m.isles.d.day) == 2)
	await tap("ok")
	await wait(1.4)
	m.new_isles(1)
	s.show_isles()


## What comes after a flight, won and lost, and the end of the war.
func _isles_flown() -> void:
	var s := m.screens
	var res := {"sortie": Sorties.ISLE, "won": true, "grade": "A", "time": 300.0, "kills": 20, "jets_lost": 0, "score": 9000}
	var goal := s.chart.likely()
	Orders.give(m.isles, {"at": goal, "plan": "blind"})
	m._done(res.merged({"isle": {"won": true, "ships": 2, "of": 3, "planes": 2, "guns": 0.8}}))
	await wait(1.8)
	check("an island taken: results, and it is ours", s.page == "isle_debrief" and m.isles.ours(goal) and int(m.isles.d.day) == 2 and s.items == ["BACK TO THE MAP"])
	check("it counts as no mission of the list", not m.save.done.has("isle"))
	await shot("isle_taken")
	await tap("ok")
	await wait(1.4)
	check("back to the map, with the news", s.page == "isles" and not m.news.is_empty())
	await shot("isles_taken")
	m.isles.d.raid = goal
	m.isles.d.raid_in = 1
	m.isles.d.force = 3
	s.show_isles()
	check("an attack: the map is on that island", s.chart.sel == goal)
	await wait(0.4)
	await shot("isles_raid")
	await tap("ok")
	check("and we can defend it", s.page == "orders" and s.items == ["sea", "beach", "guns", "build", "send"])
	Orders.give(m.isles, {"at": goal, "plan": "beach"})
	m._done(res.merged({"won": false, "grade": "-", "isle": {"won": false}}, true))
	await wait(1.6)
	check("lost: it is theirs again, and the war goes on", s.page == "isle_debrief" and not m.isles.ours(goal) and not m.isles.over())
	await shot("isle_lost")
	await tap("ok")
	await wait(1.4)
	for q: Dictionary in m.isles.d.isles:
		q.own = Isles.OURS
	m.isles.d.raid = -1
	m.isles.d.isles[goal].own = Isles.THEIRS
	Orders.give(m.isles, {"at": goal, "plan": "cut"})
	m._done(res.merged({"isle": {"won": true, "ships": 3, "of": 3, "cut": true}}))
	check("the last one: the war is over", m.isles.d.over == "won" and s.items == ["CONTINUE"])
	await wait(0.4)
	await tap("ok")
	await wait(1.4)
	check("the islands are free", s.page == "isle_end")
	await wait(2.0)
	await shot("isles_free")
	await tap("ok")
	check("NEW WAR: the second one", s.page == "isles" and int(m.isles.d.no) == 2 and int(m.isles.d.day) == 1)
	m.isles.d.over = "lost"
	s.show_isles()
	await wait(2.4)
	check("a lost war has its page too", s.page == "isle_end")
	await shot("isles_lost")
	await tap("ok")
	check("after that one it is no harder", s.page == "isles" and int(m.isles.d.no) == 2)
	m.isles.d.over = "lost"
	s.show_isles()
	await wait(0.4)
	await tap("down")
	await tap("ok")
	check("or to the title", s.page == "title")
	await tap("ok")
	check("where the war that is over is still over", s.page == "isle_end")
	await tap("ok")
	check("until a new one", s.page == "isles")


## The war in the save: whole, missing, damaged.
func _isles_saved() -> void:
	var was := JSON.stringify(JSON.parse_string(JSON.stringify(m.isles.d)), "", true)
	m.store()
	m.isles = null
	m._load()
	check("the war is in the save", m.isles != null and JSON.stringify(m.isles.d, "", true) == was)
	var whole := FileAccess.get_file_as_string(Main.SAVE)
	for what: String in ["none", "links", "isles", "raid", "word"]:
		var d: Dictionary = JSON.parse_string(whole)
		match what:
			"none":
				d.erase("isles")
				d.erase("isles_news")
			"links": d.isles.erase("links")
			"isles": (d.isles.isles as Array).pop_back()
			"raid": d.isles.raid = "x"
			"word": d.isles = "nothing"
		var f := FileAccess.open(Main.SAVE, FileAccess.WRITE)
		f.store_string(JSON.stringify(d))
		f.close()
		m.save.erase("isles")
		m._load()
		check("a save with the war damaged (%s) still opens" % what, m.isles == null)
	m.screens.show_isles()
	check("and there is a new war", m.isles != null and m.screens.page == "isles" and int(m.isles.d.day) == 1)
	await wait(0.4)


## Free Fire's waves, and what it asks between them.
func _siege() -> void:
	var s := m.screens
	m.game.plane = Planes.find("albatross")           # (as the hangar would hand it out)
	m.fly(Sorties.FREE)
	await wait(2.0)
	var g := m.game
	check("free fire: somebody will come", g.siege.on and g.siege.state == "wait" and g.plenty)
	g.siege.wait = 0.0
	await wait(1.0)
	check("the first wave is there", g.siege.state == "fight" and g.siege.wave == 1 and g.count("siege") > 0 and g.siege.who().size() > 0)
	_put_up(g.player, 200.0)
	await shot("wave")
	var q: Town.Block = null
	for b in g.town.blocks:
		if b.kind == "c_tower" and q == null:
			q = b
	g.town.wound(q, q.at + Vector3(q.half.x, 40.0, 0), 11.0, 5.0, 0, 0.7)
	await wait(0.6)
	check("a hit leaves a hole", q.rooms != null and q.rooms.stands < q.plan.total)
	var had := q.rooms.stands
	var held := q.hp
	for i in 400:
		g.town.peck(q, q.at + Vector3(q.half.x, randf_range(5.0, 80.0), randf_range(-0.9, 0.9) * q.half.y), 9.5)
	check("bullets take no room away", q.rooms.stands == had and q.hp == held)
	await _clear(g)
	check("a beaten wave: it asks", s.up and s.page == "wave" and s.items.size() == 3 and m.paused)
	await shot("wave_beaten")
	await tap("down")
	check("down: just bomb", s.sel == 1)
	await tap("ok")
	check("and on we fly, alone", not s.up and not m.paused and g.siege.resting)
	await wait(1.0)
	await tap("pause")
	check("the pause menu offers the next wave", s.page == "pause" and s.items[0] == "NEXT WAVE" and s.sel == 1)
	await tap("up")
	await tap("ok")
	await wait(2.6)
	check("there it is", g.siege.wave == 2 and g.siege.state == "fight" and not g.siege.resting)
	await _clear(g)
	await tap("ok")
	await wait(2.6)
	check("NEXT WAVE brings the third", g.siege.wave == 3)
	await _clear(g)
	await tap("down")
	await tap("down")
	await tap("ok")
	await wait(6.5)
	check("HEAD HOME: the tally", s.up and s.page == "debrief" and int(s.res.waves) == 3 and s.res.won)
	await wait(1.5)
	await shot("tally")


func _clear(g: Game) -> void:
	for n in 12:
		g.siege.later.clear()
		for f: Foe in g.foes.duplicate():
			if f.tag == "siege" and f.alive():
				g.harm(f, 99999.0, f.position)
		for r in g.rockets:
			r.lost = true
		_put_up(g.player, 200.0)
		await wait(0.5)
		if m.screens.up:
			break
	await wait(0.5)


## Flaps, rudder, trim, and full real.
func _levers(g: Game) -> void:
	var p := g.player
	_put_up(p, 200.0)
	await tap("flap_down")
	check("combat flaps", p.notch == 1)
	await wait(1.0)
	await shot("combat_flaps")
	check("they come out", p.flap > 0.2)
	await tap("flap_down")
	check("too fast for the next step: refused", p.notch == 1)
	p.vel = p.vel.normalized() * 290.0
	await wait(0.4)
	check("too fast for these as well: the computer takes them in", p.notch == 0)
	_put_up(p, 200.0)
	if pad:
		await tap("stick")
		check("the right stick now works the rudder", Snd.opt.rudder)
		lean("right", true, LOOK)
	else:
		put("rud_right", true)
	await wait(1.0)
	check("rudder right: the nose goes right of the path", p.rudder > 0.9 and p.slip < -0.05)
	check("and the head stays where it is", g.head.length() < 0.1)
	await shot("rudder")
	if pad:
		lean("right", false, LOOK)
		await tap("stick")
		check("and looks around again", not Snd.opt.rudder)
	else:
		put("rud_right", false)
		put("rud_left", true)
		await wait(1.0)
		check("rudder left", p.slip > 0.05)
		put("rud_left", false)
	var nose_at := atan2(p.att.z.x, p.att.z.z)
	await wait(0.4)
	check("pedals free: the nose stays where he has left it", absf(wrapf(atan2(p.att.z.x, p.att.z.z) - nose_at, -PI, PI)) < 0.035)
	await wait(4.0)
	check("and the path comes after it", absf(p.slip) < 0.03)
	await tap("seat")
	check("one seat only: it says so", g.seats.at == "pilot")
	# ---- full real
	Snd.opt.steer = 2
	_put_up(p, 200.0)
	await wait(0.2)
	check("full real is on", p.bare)
	var h := p.position.y
	await wait(6.0)
	check("hands off it flies on level by itself, at any speed (%.0f m)" % (p.position.y - h), absf(p.position.y - h) < 90.0)
	await shot("full_real")
	lean("up", true)
	await wait(0.4)
	check("pulling hard", p.gee > 6.0)
	lean("up", false)
	await wait(0.6)
	check("let go: back to level", p.gee < 3.0)
	_put_up(p, 270.0)
	p.notch = 1
	p.flap = 0.25
	await wait(3.0)
	check("a little too fast: the flaps rattle and hold", not g.hands.flaps_gone)
	_put_up(p, 370.0)
	p.position.y = 900.0                              # (over the mountains)
	p.lever = 1.1
	var hull := g.hull
	p.notch = 1
	p.flap = 0.25
	for i in 90:
		await wait(0.1)
		if g.hands.flaps_gone:
			break
	check("flaps tear off when it is far too fast for long", g.hands.flaps_gone and p.notch == 0 and g.hull < hull)
	await tap("flap_down")
	check("and are gone", p.notch == 0)
	g.hands.mended()
	g.hull = 100.0
	_put_up(p, 330.0)
	lean("up", true)
	var worst := 0.0
	for i in 40:
		await wait(0.05)
		worst = maxf(worst, p.gee)
	lean("up", false)
	check("two seconds of all it has: it creaks and holds (%.0f G)" % worst, g.state == "fly" and worst > 12.0)
	_put_up(p, 330.0)
	p.stress = 0.0
	lean("up", true)
	for i in 200:                                     # kept fast by hand: nobody pulls that long for real
		await wait(0.05)
		p.vel = p.vel.normalized() * 330.0
		if g.state != "fly":
			break
	lean("up", false)
	check("very long and very fast: the wings come off", g.state == "crash")
	await wait(0.8)
	await shot("wings_off")
	g.jets = 3
	await wait(5.0)
	check("and a new jet comes", g.state == "fly" and p.stress == 0.0 and not g.hands.flaps_gone)
	Snd.opt.steer = 1
	_put_up(p, 195.0)
	await wait(0.3)


## AIM: the circle, the throttle on the left stick, the zoom, looking around.
func _aim(g: Game) -> void:
	var p := g.player
	Snd.opt.steer = 3
	_put_up(p, 200.0)
	await wait(0.3)
	check("AIM is on, the circle on the nose", g.aim.on() and g.grip() == "point" and g.aim.dir().angle_to(p.ahead()) < 0.06)
	await shot("aim")
	var a := g.aim.dir()
	await sight("right", 0.5)
	var off := a.angle_to(g.aim.dir())
	check("the circle goes right (%d degrees)" % int(rad_to_deg(off)), a.cross(g.aim.dir()).y < -0.1)
	await shot("aim_right")
	for i in 80:
		await wait(0.1)
		if (-p.att.z).angle_to(g.aim.dir()) < 0.03:
			break
	check("and the jet flies to it", (-p.att.z).angle_to(g.aim.dir()) < 0.04)
	var y := g.aim.pitch
	await sight("up", 0.4)
	check("up raises it", g.aim.pitch > y + 0.1)
	await wait(2.0)
	check("and the jet climbs", p.vel.y > 20.0)
	y = g.aim.pitch
	await sight("down", 0.6)
	check("down lowers it", g.aim.pitch < y - 0.1)
	await wait(1.5)
	_put_up(p, 200.0)
	p.lever = 0.5
	if pad:
		lean("up", true)
	else:
		put("boost", true)
	await wait(0.4)
	if pad:
		lean("up", false)
	else:
		put("boost", false)
	var set_to := p.lever
	check("%s: more engine" % Main.key("boost"), set_to > 0.7)
	await wait(0.5)
	check("and it stays there", is_equal_approx(set_to, p.lever))
	if pad:
		lean("up", true)
	else:
		put("boost", true)
	await wait(1.6)
	check("held up: the afterburner", p.lever > 1.05)
	if pad:
		lean("up", false)
		lean("down", true)
	else:
		put("boost", false)
		put("less", true)
	await wait(0.5)
	if pad:
		lean("down", false)
	else:
		put("less", false)
	check("and less", p.lever < 0.75 and not p.brake)
	put("brake", true)
	await wait(0.2)
	check("the air brake has its own button", p.brake)
	put("brake", false)
	var b := p.bank
	lean("right", true)
	await wait(0.5)
	check("rolls by hand", wrapf(p.bank - b, -PI, PI) < -0.5)
	lean("right", false)
	await wait(1.6)
	check("and levels itself again", absf(p.bank) < 0.35)
	var fov := g.cam.fov
	put("zoom", true)
	await wait(0.6)
	check("zoom", g.cam.fov < fov * 0.6)
	await shot("aim_zoom")
	put("zoom", false)
	await wait(0.4)
	a = g.aim.dir()
	put("look", true)
	await wait(0.1)
	if pad:
		lean("right", true, LOOK)
		await wait(0.6)
	else:
		await shove(Vector2(500, 0), 0.5)
	check("look is held: the head turns, the circle stays", g.head.x > 0.4 and a.angle_to(g.aim.dir()) < 0.03)
	if pad:
		lean("right", false, LOOK)
	put("look", false)
	await wait(1.6)
	await tap("view")
	await wait(1.2)
	check("AIM works from the cockpit", g.view == "cockpit" and g.aim.on())
	a = g.aim.dir()
	await sight("left", 0.5)
	check("there, too, the circle moves", a.cross(g.aim.dir()).y > 0.1)
	await shot("aim_cockpit")
	await wait(3.0)
	check("and the jet follows", (-p.att.z).angle_to(g.aim.dir()) < 0.08)
	await tap("view")
	await tap("view")
	await wait(1.2)
	if pad:
		await sight("right", 0.3)
		await tap("stick")
		check("R3 puts the circle back on the nose", g.aim.dir().angle_to(-p.att.z) < 0.05)
	Snd.opt.steer = 1
	_put_up(p, 195.0)
	await wait(0.4)


## The bomber's tail gun and the gunship's three.
func _seats() -> void:
	m.save.plane = "albatross"
	m.game.plane = Planes.find("albatross")
	m.fly(Sorties.STRIKES + 1)
	await wait(1.8)
	var g := m.game
	g.safe = 9999.0
	await tap("seat")
	await wait(0.6)
	check("into the tail gunner's seat", g.seats.at == "tail" and g.grip() == "gun" and g.cam.position.distance_to(g.player.position) < 45.0 and (-g.cam.global_basis.z).dot(g.player.att.z) > 0.8)
	await shot("tail_seat")
	var y := g.seats.yaw
	await sight("right", 0.4)
	check("the sight turns", wrapf(g.seats.yaw - y, -PI, PI) < -0.1)
	var p := g.seats.pitch
	await sight("up", 0.4)
	check("and rises", g.seats.pitch > p + 0.08)
	var f := g.fired
	put("fire", true)
	await wait(0.5)
	await shot("tail_fire")
	put("fire", false)
	check("the tail guns fire", g.fired > f + 6 and not g.shots.is_empty())
	var fov := g.cam.fov
	put("zoom", true)
	await wait(0.5)
	check("they zoom", g.cam.fov < fov * 0.7)
	put("zoom", false)
	var c := g.seats.course
	lean("right", true)
	await wait(1.5)
	lean("right", false)
	check("the plane flies itself, and the stick turns it", c.cross(g.seats.course).y < -0.2 and g.state == "fly")
	await tap("seat")
	await wait(0.4)
	check("back to the pilot's seat", g.seats.at == "pilot" and g.cam.position.distance_to(g.player.position) < 160.0)
	# ---- the gunship
	var which := 0
	while Sorties.LIST[which].id != "vesper":
		which += 1
	m.game.plane = Planes.find("ac130")
	m.fly(which)
	await wait(2.6)
	g = m.game
	check("the gunship's mission begins at the guns", g.plane.id == "ac130" and g.seats.at == "guns" and g.seats.thermal())
	await wait(1.0)
	await shot("gunship")
	var q := g.seats.spot
	await sight("right", 0.4)
	check("the sight moves over the ground", q.distance_to(g.seats.spot) > 30.0)
	await wait(0.1)
	q = g.seats.spot
	await wait(1.0)
	check("and then stays on that place", q.distance_to(g.seats.spot) < 0.5)
	if pad:
		await tap("next")
		check("X: the next gun", g.seats.gun == 1)
		await tap("swap")
		check("the d-pad: the next one", g.seats.gun == 2)
		await tap("swap_back")
		check("and back", g.seats.gun == 1)
		await tap("swap")
	else:
		await tap("gun_2")
		check("2: the 40 millimeter", g.seats.gun == 1)
		await tap("gun_1")
		check("1: the 25", g.seats.gun == 0)
		await tap("gun_3")
		check("3: the 105", g.seats.gun == 2)
	g.seats.left[2] = 1
	g.seats.wait[2] = 0.0
	await tap("fire", 0.1)
	check("the 105 fires one shell", g.seats.left[2] == 0 and g.seats.shells.size() == 1)
	await wait(0.4)
	await shot("gun_105")
	await wait(4.6)
	check("and is loaded again", g.seats.left[2] == 1)
	await tap("view")
	check("the picture changes to plain", not g.seats.thermal())
	await shot("gunship_tv")
	await tap("view")
	check("and back to thermal", g.seats.thermal())
	fov = g.cam.fov
	put("zoom", true)
	await wait(0.6)
	check("it zooms", g.cam.fov < fov * 0.5)
	await shot("gunship_zoom")
	put("zoom", false)
	put("roll", true)
	await wait(0.1)
	put("roll", false)
	check("flares", g.flare_t > 2.0)
	q = g.seats.hub
	lean("up", true)
	await wait(1.0)
	lean("up", false)
	check("the stick moves the circle it flies", q.distance_to(g.seats.hub) > 60.0)
	await tap("seat")
	await wait(1.0)
	check("into the pilot's seat of the gunship", g.seats.at == "pilot" and not g.seats.thermal() and g.view == "chase")
	await shot("gunship_pilot")
	await tap("view")
	await wait(1.2)
	check("its cockpit", g.view == "cockpit" and g.seated() > 0.9)
	await shot("gunship_cockpit")
	await tap("view")
	await tap("view")
	await tap("seat")
	await wait(0.4)
	check("and back to the guns", g.seats.at == "guns")


## PELICAN's three gunners: tail, top, belly, and back to the pilot.
func _domes() -> void:
	m.save.plane = "pelican"
	m.game.plane = Planes.find("pelican")
	m.fly(Sorties.STRIKES + 1)
	await wait(1.8)
	var g := m.game
	g.safe = 9999.0
	for id: String in ["tail", "top", "belly"]:
		await tap("seat")
		await wait(0.6)
		check("into PELICAN's seat: %s" % id, g.seats.at == id and g.grip() == "gun")
		var y := g.seats.yaw
		await sight("left", 0.4)
		check("the %s guns turn" % id, wrapf(g.seats.yaw - y, -PI, PI) > 0.1)
		if id != "tail":
			var p := g.seats.pitch
			await sight("up" if id == "top" else "down", 0.4)
			check("the %s guns go %s" % [id, "up" if id == "top" else "down"], (g.seats.pitch - p) * (1.0 if id == "top" else -1.0) > 0.08)
		var f := g.fired
		put("fire", true)
		await wait(0.5)
		await shot("dome_" + id)
		put("fire", false)
		check("the %s guns fire" % id, g.fired > f + 6)
	await tap("seat")
	await wait(0.5)
	check("and round to the pilot", g.seats.at == "pilot")
	await shot("pelican")


## A stealth plane: unseen until its doors open.
func _unseen() -> void:
	m.save.plane = "raven"
	m.game.plane = Planes.find("raven")
	m.fly(Sorties.STRIKES + 1)
	await wait(2.4)
	var g := m.game
	g.safe = 9999.0
	check("RAVEN is hard to see", g.veil.hides() and g.veil.now < 0.2)
	await shot("unseen")
	var f := g.fired
	await tap("fire")
	check("it has no gun, and says so", g.fired == f and g.feed.any(func(e: Array) -> bool: return String(e[0]).begins_with("NO GUN")))
	var n := g.bombs
	await tap("rocket", 0.05)
	await wait(0.3)
	check("a bomb drops, and the doors give it away", g.bombs == n - 1 and g.player.doors > 0.6 and g.veil.now > 0.5 and g.veil.why == "DOORS")
	await shot("doors")
	await wait(5.0)
	check("the doors shut, and it fades again", g.player.doors < 0.05 and g.veil.now < 0.3)


## The X-1B: let go, chambers one by one, back off, the small jets, faster time, and the results.
func _rocket() -> void:
	var which := 0
	while Sorties.LIST[which].id != "space":
		which += 1
	var s := m.screens
	m.title(func() -> void: s.show_hangar(which))
	await wait(1.6)
	check("the space mission has only the X-1B", s.page == "hangar" and s.fleet.size() == 1 and m.game.plane.id == "x1b")
	await wait(0.6)
	await shot("hangar_x1b")
	await tap("ok")
	await wait(1.8)
	var g := m.game
	var p := g.player
	check("it hangs under PELICAN", g.xplane.held and p.rocket and g.sortie == which)
	await shot("carried")
	await tap("view")
	await wait(1.2)
	await shot("carried_cockpit")
	await tap("view")
	await tap("view")
	await wait(1.0)
	await tap("rocket")
	await wait(0.4)
	check("the bomb button lets go", not g.xplane.held and p.lit == 0)
	await wait(1.2)
	await tap("rocket")
	check("again: the first chamber", p.lit == 1)
	await wait(0.4)
	put("boost", true)
	await wait(1.8)
	put("boost", false)
	check("the throttle lights the others one by one", p.lit == 4 and is_equal_approx(p.lever, 1.0))
	await shot("chambers")
	await wait(0.5)
	put("less", true)
	await wait(0.2)
	put("less", false)
	check("and less puts one out", p.lit == 3)
	check("it burns fuel", p.fuel < 1.0)
	p.fuel = 0.0
	p.position.y = 90000.0
	p.vel = Vector3(0, 300, -600)
	p.rates = Vector3.ZERO
	p.face(Vector3(0, 0.1, -1).normalized())
	p.vel = Vector3(0, 300, -600)
	await wait(0.6)
	check("no fuel, no fire", p.lit == 0)
	put("less", true)
	await wait(0.6)
	check("nothing burns: the same button is the air brake", p.brake)
	put("less", false)
	await wait(0.2)
	check("and closed again", not p.brake)
	var gas := p.gas
	var a := p.att
	lean("up", true)
	await wait(1.2)
	lean("up", false)
	check("in space the small jets turn it, and cost gas", p.firm < 0.05 and (-a.z).angle_to(-p.att.z) > 0.15 and p.gas < gas)
	await wait(0.6)
	check("nothing weighs anything", absf(p.gee) < 0.05)
	await shot("in_space")
	await tap("roll")
	check("the roll button makes time run faster", g.xplane.quick)
	await tap("roll")
	check("and as usual again", not g.xplane.quick)
	await tap("view")
	await wait(4.0)
	await shot("floating")
	await tap("view")
	await tap("view")
	p.vel = Vector3(0, -900, -700)
	p.position.y = 42000.0
	await wait(2.5)
	check("coming back, the skin gets hot", g.xplane.skin > 60.0 and g.xplane.fire > 0.05)
	await shot("fire")
	s.show_debrief({"won": true, "sortie": which, "rocket": [124500.0, 1398.0, 455.0], "kills": 0, "score": 5000, "time": 520.0, "accuracy": 0.0, "jets_lost": 0, "grade": "S", "wave": 0})
	await wait(1.9)
	check("the results speak of height and heat", s.page == "debrief")
	await shot("space_results")


## The big rocket: lighting it, the dot and the ring, dropping the boosters, moving and braking the one that comes home, a crash, a landing.
func _trident() -> void:
	var which := 0
	while Sorties.LIST[which].id != "trident":
		which += 1
	var s := m.screens
	m.title(func() -> void: s.show_hangar(which))
	await wait(1.6)
	check("the big rocket's mission has only the big rocket", s.page == "hangar" and s.fleet.size() == 1 and m.game.plane.id == "trident")
	await wait(0.6)
	await shot("hangar_trident")
	await tap("ok")
	await wait(2.0)
	var g := m.game
	var r := g.trident
	check("it waits on its platform", r.has() and r.act == "base" and g.sortie == which)
	await shot("countdown")
	await tap("rocket")
	await wait(0.2)
	check("the bomb button lights it, even while they talk", r.lit_t >= 0.0)
	await wait(3.4)
	check("three seconds later it flies", r.act == "climb" and g.player.vel.y > 0.0)
	var deaf := Snd.deaf                              # (the test hears nothing, or this couldn't be asked)
	Snd.deaf = false
	await wait(1.2)
	var roar: float = Snd.me.loops.burner.volume_db if Snd.me.loops.has("burner") else -60.0
	check("and it roars (%d dB)" % int(roar), roar > -14.0)
	Snd.deaf = deaf
	Snd.hush()
	r.t = 20.0
	r.off = Vector2.ZERO
	lean("right", true)
	await wait(0.8)
	lean("right", false)
	check("right moves the dot to the right", r.off.x > 0.15)
	r.off = Vector2.ZERO
	lean("up", true)
	await wait(0.8)
	lean("up", false)
	check("and up moves it up, whatever STICK UP says", r.off.y > 0.15)
	r.t = Trident.CLIMB_S + 0.5
	g.player.position.y = 38000.0
	await wait(0.8)
	await tap("rocket")
	await wait(0.2)
	check("the bomb button drops the side boosters", r.act == "apart" and r.dropped)
	await wait(1.0)
	await shot("boosters_off")
	g.step_t = 60.0
	await wait(0.4)
	check("then he has the right one, high up", r.act == "home" and r.height() > 7000.0)
	var x := g.player.position.x
	lean("right", true)
	await wait(1.0)
	lean("right", false)
	check("right moves it to the right", g.player.position.x > x + 5.0 and g.player.vel.x > 5.0)
	g.player.position = r.at(Trident.PADS[0]) + Vector3(0, 1700, 0)
	r.sink = 200.0
	await wait(0.1)
	put("rocket", true)
	await wait(1.5)
	check("held, the button brakes it", r.on and r.sink < 185.0 and r.fuel < 1.0)
	put("rocket", false)
	await wait(0.3)
	check("let go, it falls again", not r.on)
	put("boost", true)
	await wait(0.4)
	check("the throttle does the same", r.on)
	put("boost", false)
	g.player.position = r.at(Trident.PADS[0]) + Vector3(0, 60, 0)
	r.sink = 90.0
	await wait(0.8)
	check("too fast: it breaks", g.state == "crash" and g.jets == 2)
	await wait(4.4)
	check("and he tries the landing again, not the launch", g.state == "fly" and r.act == "home" and r.height() > 7000.0)
	g.player.position = r.at(Trident.PADS[0]) + Vector3(6, 100, 0)
	r.sink = 20.0
	put("rocket", true)
	await wait(5.0)
	put("rocket", false)
	check("held to the end, it stands", r.act == "down" and r.land_v < 4.0 and r.land_off < 12.0)
	await wait(1.0)
	await shot("both_home")
	s.show_debrief({"won": true, "sortie": which, "booster": [142600.0, 2.4, 6.1], "kills": 0, "score": 5000, "time": 190.0, "accuracy": 0.0, "jets_lost": 1, "grade": "A", "wave": 0})
	await wait(1.9)
	check("the results speak of the landing", s.page == "debrief")
	await shot("trident_results")


## Up or down in the hover: the left stick, or the keys for more and less engine.
func _lifts(up: bool, secs: float) -> void:
	if pad:
		lean("up" if up else "down", true)
	else:
		put("boost" if up else "less", true)
	await wait(secs)
	if pad:
		lean("up" if up else "down", false)
	else:
		put("boost" if up else "less", false)


## The jump jet: one button to the hover, standing still, up, down, to the side, and off again.
func _hover() -> void:
	m.save.plane = "kingfisher"
	m.game.plane = Planes.find("kingfisher")
	m.fly(-1)
	await wait(1.8)
	var g := m.game
	var p := g.player
	g.skill = 0.0
	g.safe = 9999.0
	alone = true
	_put_up(p, 120.0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z) + 350.0, 700.0)
	await tap("flap_down")
	check("one tap: to the hover", p.hop == 1)
	for i in 400:
		await wait(0.1)
		if p.hop_in and p.speed < 1.0:
			break
	check("it comes to a stop in the air, and has kept its height (%.0f m)" % (p.position.y - p.hop_h), p.speed < 1.5 and p.hover > 0.9 and absf(p.position.y - p.hop_h) < 8.0)
	check("and the sticks are a helicopter's now", g.hovers() == pad)
	await wait(1.0)
	var at := p.position
	await wait(5.0)
	check("and hangs there (%.1f m in 5 s)" % at.distance_to(p.position), at.distance_to(p.position) < 4.0 and not p.stalled)
	await shot("hover")
	var f := p.ahead()
	if pad:
		lean("right", true)
	else:
		put("rud_right", true)
	await wait(1.0)
	if pad:
		lean("right", false)
	else:
		put("rud_right", false)
	check("%s turns it on the spot (%.1f m)" % ["the left stick" if pad else "Q and E", at.distance_to(p.position)], f.cross(p.ahead()).y < -0.4 and p.speed < 3.0)
	await _lifts(true, 2.0)
	check("up", p.position.y > at.y + 5.0)
	await wait(2.5)
	var y := p.position.y
	await wait(2.0)
	check("let go: it keeps that height", absf(p.position.y - y) < 1.5)
	await _lifts(false, 1.5)
	check("down", p.position.y < y - 4.0)
	at = p.position
	var side := p.ahead().cross(Vector3.UP)
	f = p.ahead()
	lean("right", true, LOOK if pad else STICK)
	await wait(2.0)
	lean("right", false, LOOK if pad else STICK)
	check("sideways, and its nose stays", (p.position - at).dot(side) > 5.0 and f.angle_to(p.ahead()) < 0.08)
	await wait(4.0)
	check("let go: it stands again", p.speed < 1.5)
	lean("up", true, LOOK if pad else STICK)          # (by keys STICK UP says what up does: here it climbs, so it leans back)
	await wait(2.5)
	lean("up", false, LOOK if pad else STICK)
	check("%s" % ["the right stick away: ahead" if pad else "the arrow: back"], p.vel.dot(p.ahead()) * (1.0 if pad else -1.0) > 5.0)
	await wait(4.0)
	y = p.position.y
	await tap("flap_up")
	check("one tap: off again", p.hop == 2)
	for i in 200:
		await wait(0.1)
		if p.hop == 0:
			break
	check("on its wing again (%.0f km/h, %.0f m lower)" % [p.speed * 3.6, y - p.position.y], p.hop == 0 and p.nozzle < 0.05 and p.speed > 45.0 and p.position.y > y - 15.0 and g.state == "fly")
	await tap("flap_down")
	await wait(0.6)
	await tap("flap_up")
	await wait(1.0)
	check("a change of mind costs nothing", p.position.y > y - 25.0)
	Snd.opt.steer = 2
	await wait(0.2)
	for i in 3:
		await tap("flap_down")
	check("full real: three steps, by hand", p.nozzle_to > 0.9 and p.hop == 0)
	for i in 3:
		await tap("flap_up")
	check("and three back", p.nozzle_to < 0.01)
	Snd.opt.steer = 1
	# down on to the runway at Haven, standing on the engine, and up again
	p.position = g.field + Vector3(8, 60, 60)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.nozzle_to = 0.918
	p.nozzle = 0.918
	p.lever = 0.5
	p.rpm = 0.8
	p.thrust = 0.8
	g.hull = 60.0
	await wait(0.5)
	await tap("gear")
	await wait(2.0)
	check("put there with its nozzles down: the computer has it", p.hop == 1 and p.hop_in)
	if pad:
		lean("down", true)
	else:
		put("less", true)
	for i in 200:
		await wait(0.1)
		if i == 45:
			await shot("hover_low")
		if p.wheels:
			break
	if pad:
		lean("down", false)
	else:
		put("less", false)
	check("a landing without a runway (%.1f m/s down)" % g.touch_v, p.wheels and g.state == "fly" and g.touch_v < 4.0)
	await wait(5.5)
	check("the ground crew comes", g.hull > 90.0)
	await _lifts(true, 3.0)
	await wait(1.5)
	check("and straight up again", not p.wheels and p.low > 3.0 and p.speed < 25.0)
	Snd.opt.steer = 0
	await wait(0.3)                                   # (the stick means something else now: what he held before wouldn't count)
	y = p.position.y
	lean("up", true)
	await wait(2.5)
	lean("up", false)
	check("simple steering: up is up, also standing still", p.position.y > y + 6.0)
	Snd.opt.steer = 1


## A landing roll with the brake parachute.
func _drogue() -> void:
	m.save.plane = "merlin"
	m.game.plane = Planes.find("merlin")
	m.fly(0)
	await wait(1.8)
	var g := m.game
	var p := g.player
	p.speed = 72.0
	p.vel = p.ahead() * 72.0
	await tap("gear")
	check("on the ground the wheels' button throws out the parachute", p.para and p.gear_out)
	await wait(0.7)
	await shot("drogue")
	await wait(2.3)
	var with_it := 72.0 - p.speed
	check("it brakes (%.0f m/s in 3 s)" % with_it, with_it > 14.0 and p.wheels)
	for i in 200:
		await wait(0.1)
		if not p.para:
			break
	check("and drops off when we are slow", not p.para and p.speed < 14.0)


## The bomb sight: a mission with the bomber, all through the eyepiece.
func _bomber() -> void:
	var s := m.screens
	await _leave()
	await tap("down")
	await tap("ok")
	for i in s.items.size():
		if Sorties.LIST[s.first + s.sel].id == "runway":
			break
		await tap("down")
	await tap("ok")
	check("the bomber is picked for a mission", s.page == "hangar" and m.game.plane.id == "albatross")
	await tap("ok")
	await wait(1.8)
	var g := m.game
	check("the mission starts in the air with bombs in hand", g.state == "fly" and g.sortie == Sorties.STRIKES + 1 and g.arm == "bomb" and g.kind == "iron")
	await tap("view")
	await wait(1.4)
	check("one press opens the bomb sight", g.view == "sight" and g.scoped() > 0.9)
	await shot("sight")
	var height := g.player.position.y
	await wait(5.0)
	check("hands off it holds its height", absf(g.player.position.y - height) < 40.0)
	var a := g.player.ahead()
	lean("right", true)
	await wait(2.5)
	check("the stick nudges it to the right, gently", a.cross(g.player.ahead()).y < -0.04 and absf(g.player.bank) < 1.25)
	lean("right", false)
	height = g.strike.hold
	lean("up", true)
	await wait(1.2)
	lean("up", false)
	check("up asks for more height", g.strike.hold > height + 20.0)
	lean("up", true, LOOK)
	await wait(0.6)
	await shot("sight_ahead")
	lean("up", false, LOOK)
	var seen := []
	for i in 5:
		seen.append(g.kind)
		await tap("swap")
	check("swap goes through all five kinds and never to the missiles", seen == ["iron", "cluster", "fire", "deep", "giant"] and g.kind == "iron" and g.arm == "bomb")
	await tap("rocket", 0.05)
	check("a bomb drops from the sight", int(g.load_now.iron) == 11 and g.strike.drops.size() == 1)
	put("look", true)
	await wait(1.0)
	check("the bomb camera works from the sight", g.strike.watching and g.scoped() == 0.0)
	put("look", false)
	await wait(0.4)
	check("and goes back to it", not g.strike.watching and g.scoped() > 0.9)
	put("roll", true)
	await wait(0.1)
	put("roll", false)
	check("flares", g.flare_t > 2.0)
	g.player.speed = 120.0
	g.player.vel = g.player.vel.normalized() * 120.0
	await wait(0.1)
	await tap("gear")
	check("wheels down leaves the sight", g.view == "chase" and g.player.gear_out)
	await tap("gear")
	await tap("view")
	await tap("view")
	await wait(1.2)
	check("then the cockpit", g.view == "cockpit" and g.seated() > 0.9)
	await shot("bomber_cockpit")
	await tap("view")
	await wait(1.0)
	check("then from above", g.view == "top")
	await tap("view")
	await wait(1.0)
	check("and round to the chase view", g.view == "chase")


## Only this: does a real stick move the cursor on the island's map? (--part stick, for a machine that has one)
func _stick() -> void:
	var s := m.screens
	m.new_isles(1)
	m.isles.d.isles[0].crates = 12
	s.show_isles(0)
	await wait(0.6)
	s.fort.open(m.isles, 0)
	s._open("fort", [])
	await wait(0.4)
	s.fort.sel = 1
	s.fort._pick("coast")
	for way: String in ["up", "left", "down", "right"]:
		s.fort.spot = Vector2(300, 300)
		var asked := 0.0
		for i in 60:
			for j in Input.get_connected_joypads():
				for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
					var e := InputEventJoypadMotion.new()
					e.device = j
					e.axis = axis
					e.axis_value = float(STICK[way][1]) if axis == STICK[way][0] else 0.0
					Input.parse_input_event(e)
			await m.get_tree().process_frame
			asked = maxf(asked, m.held().length())
		var by := s.fort.spot - Vector2(300, 300)
		print("AB STICK %s: the game sees %.2f, the cursor went %d m east, %d m south" % [way, asked, int(by.x), int(by.y)])
		check("the stick moves it " + way, by.dot({"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[way]) > 100.0)
