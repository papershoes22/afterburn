extends RefCounted
## Presses every control the way the player does (--keys pad | --keys keys) and checks that it did its job. --shots DIR takes a
## picture of each screen.

var m: Main
var out := ""
var pad := true
var n := 0
var bad := 0
const PAD := {"ok": JOY_BUTTON_A, "no": JOY_BUTTON_B, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"pause": JOY_BUTTON_START, "view": JOY_BUTTON_Y, "roll": JOY_BUTTON_A, "rocket": JOY_BUTTON_RIGHT_SHOULDER, "brake": JOY_BUTTON_LEFT_SHOULDER, "next": JOY_BUTTON_X, "look": JOY_BUTTON_B, "swap": JOY_BUTTON_DPAD_RIGHT, "swap_back": JOY_BUTTON_DPAD_LEFT, "gear": JOY_BUTTON_DPAD_DOWN}
const KEYB := {"ok": KEY_ENTER, "no": KEY_ESCAPE, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "pause": KEY_P, "view": KEY_V, "roll": KEY_Q,
	"rocket": KEY_E, "brake": KEY_CTRL, "next": KEY_TAB, "look": KEY_F, "fire": KEY_SPACE, "boost": KEY_SHIFT, "swap": KEY_R, "swap_back": KEY_T, "gear": KEY_G}
const STICK := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
const LOOK := {"left": [JOY_AXIS_RIGHT_X, -1.0, KEY_J], "right": [JOY_AXIS_RIGHT_X, 1.0, KEY_L], "up": [JOY_AXIS_RIGHT_Y, -1.0, KEY_I], "down": [JOY_AXIS_RIGHT_Y, 1.0, KEY_K]}


func _init(main: Main) -> void:
	m = main
	var a := Main.args
	pad = a[a.find("--keys") + 1] != "keys"
	if a.has("--shots"):
		out = a[a.find("--shots") + 1].split(",")[0]
	run.call_deferred()


func pace(dt: float) -> float:
	return dt


func times() -> int:
	return 1


func play(_g: Game, _dt: float) -> void:
	pass


func after(_dt: float) -> void:
	pass


func put(what: String, down: bool) -> void:
	if pad and what in ["fire", "boost"]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_TRIGGER_RIGHT if what == "fire" else JOY_AXIS_TRIGGER_LEFT
		e.axis_value = 1.0 if down else 0.0
		Input.parse_input_event(e)
	elif pad:
		var e := InputEventJoypadButton.new()
		e.button_index = PAD[what]
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
	else:
		var e := InputEventKey.new()
		e.physical_keycode = KEYB[what]
		e.keycode = KEYB[what]
		e.pressed = down
		Input.parse_input_event(e)


## Leans the left stick (or holds an arrow key). There is no real stick plugged in here, so its axes are tied to the same actions first.
func lean(way: String, down: bool, stick := STICK) -> void:
	if pad:
		var e := InputEventJoypadMotion.new()
		e.axis = stick[way][0]
		e.axis_value = float(stick[way][1]) if down else 0.0
		Input.parse_input_event(e)
	else:
		var e := InputEventKey.new()
		e.physical_keycode = KEYB[way] if stick == STICK else stick[way][2]
		e.keycode = e.physical_keycode
		e.pressed = down
		Input.parse_input_event(e)


func _tie() -> void:
	for p: Array in [["fly_", STICK], ["head_", LOOK]]:
		for w: String in p[1]:
			var e := InputEventJoypadMotion.new()
			e.axis = p[1][w][0]
			e.axis_value = p[1][w][1]
			e.device = -1
			InputMap.action_add_event(p[0] + w, e)


func wait(s: float) -> void:
	await m.get_tree().create_timer(s).timeout


func tap(what: String, hold := 0.08) -> void:
	put(what, true)
	await wait(hold)
	put(what, false)
	await wait(0.32)


func shot(what: String) -> void:
	if out == "":
		return
	await m.get_tree().process_frame
	var img := m.get_viewport().get_texture().get_image()
	img.save_png("%s/s%02d_%s.png" % [out, n, what])
	n += 1


func check(what: String, ok: bool) -> void:
	if not ok:
		bad += 1
	print("AB %s  %s" % ["ok  " if ok else "BAD ", what])


func run() -> void:
	var s := m.screens
	if pad:
		_tie()
	await wait(1.6)
	await shot("title")
	check("title is up", s.up and s.page == "title")
	await tap("down")
	await tap("ok")
	check("the bombing missions open", s.page == "sorties" and s.first == Sorties.STRIKES and s.items.size() == Sorties.LIST.size() - Sorties.STRIKES)
	await shot("missions")
	var free := true
	for i in s.items.size():
		free = free and s.unlocked(s.first + s.sel)
		await tap("down")
	check("every one of them is open from the start, and the list goes round", free and s.sel == 0)
	await tap("ok")
	check("a mission goes to the hangar, with the bomber picked", s.page == "hangar" and s.pick == Sorties.STRIKES and m.game.plane.id == "albatross")
	await wait(0.6)
	await shot("mission_hangar")
	await tap("no")
	check("back to the same list", s.page == "sorties" and s.first == Sorties.STRIKES)
	await tap("no")
	check("and to the title", s.page == "title")
	for i in 3:
		await tap("down")
	check("down moves", s.sel == 3)
	await tap("ok")
	check("controls open", s.page == "controls")
	await shot("controls")
	await tap("no")
	check("back to title", s.page == "title")
	for i in 4:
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
	check("rumble switches", Snd.opt.rumble == false)
	await tap("ok")
	await tap("down")
	await tap("ok")
	check("stick switches", Snd.opt.invert == true)
	await tap("ok")
	check("stick switches back", Snd.opt.invert == false)
	await tap("down")
	await tap("ok")
	check("steering switches to easy", Snd.opt.easy == true)
	await shot("options")
	await tap("ok")
	check("steering switches back to real", Snd.opt.easy == false)
	await tap("down")
	await tap("ok")
	check("BACK goes to title", s.page == "title")
	await tap("ok")
	check("campaign opens", s.page == "sorties")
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
	for i in Planes.LIST.size():
		check("the hangar shows %s" % Planes.LIST[s.sel].name, m.game.plane.id == Planes.LIST[s.sel].id)
		await wait(0.7)
		await shot("hangar_" + str(Planes.LIST[s.sel].id))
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
	put("boost", true)
	await wait(2.0)
	check("the throttle pushes", g.player.speed > 12.0 and g.player.boost)
	put("boost", false)
	put("brake", true)
	await wait(1.0)
	var v := g.player.speed
	await wait(1.0)
	check("the wheel brakes hold", g.player.speed < v - 4.0)
	put("brake", false)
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
	await wait(5.0)
	put("boost", false)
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
	put("look", true)
	await wait(0.5)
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
	put("brake", true)
	await wait(1.8)
	print("AB air brake: %.0f to %.0f m/s, brake %s push %.2f, climbing %.0f m/s" % [v, g.player.speed, g.player.brake, g.player.push, g.player.vel.y])
	check("the air brake slows", g.player.speed < v - 8.0)
	put("brake", false)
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
	Snd.opt.easy = true
	a = g.player.ahead()
	lean("right", true)
	await wait(2.0)
	lean("right", false)
	check("easy steering turns right", a.cross(g.player.ahead()).y < -0.2)
	Snd.opt.easy = false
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
	check("shot down: eject", g.state == "eject" and g.jets == 2)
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
	await wait(3.0)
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
	await tap("pause")
	for i in 4:
		await tap("down")
	await tap("ok")
	await wait(1.6)
	check("LEAVE goes to the title", s.page == "title")
	s.show_debrief({"won": true, "sortie": Sorties.LIST.size() - 1, "kills": 12, "score": 9000, "time": 280.0, "accuracy": 0.5, "jets_lost": 0, "grade": "A", "wave": 0, "bombs_in": 3, "bombs_out": 5})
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
	await tap("down")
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
	print("AB DONE %d bad, controls: %s" % [bad, "gamepad" if pad else "keyboard"])
	m.get_tree().quit()


## The bomb sight: a mission with the bomber, all through the eyepiece.
func _bomber() -> void:
	var s := m.screens
	await tap("pause")
	for i in 4:
		await tap("down")
	await tap("ok")
	await wait(1.6)
	await tap("down")
	await tap("ok")
	await tap("ok")
	check("the bomber is picked for a mission", s.page == "hangar" and m.game.plane.id == "albatross")
	await tap("ok")
	await wait(1.8)
	var g := m.game
	check("the mission starts in the air with bombs in hand", g.state == "fly" and g.sortie == Sorties.STRIKES and g.arm == "bomb" and g.kind == "iron")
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
