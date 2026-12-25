extends RefCounted
## Presses every control the way the player does (--keys pad | --keys keys) and checks that it did its job. --shots DIR takes a
## picture of each screen.

var m: Main
var out := ""
var pad := true
var n := 0
var bad := 0
var look_now := Vector2.ZERO      # there is no real right stick here either: main.gd asks for this one
const PAD := {"ok": JOY_BUTTON_A, "no": JOY_BUTTON_B, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"pause": JOY_BUTTON_START, "view": JOY_BUTTON_Y, "roll": JOY_BUTTON_A, "rocket": JOY_BUTTON_RIGHT_SHOULDER, "less": JOY_BUTTON_LEFT_SHOULDER, "next": JOY_BUTTON_X, "look": JOY_BUTTON_B, "swap": JOY_BUTTON_DPAD_RIGHT, "swap_back": JOY_BUTTON_DPAD_LEFT,
	"gear": JOY_BUTTON_BACK, "flap_down": JOY_BUTTON_DPAD_DOWN, "flap_up": JOY_BUTTON_DPAD_UP, "trim": JOY_BUTTON_LEFT_STICK, "stick": JOY_BUTTON_RIGHT_STICK}
const KEYB := {"ok": KEY_ENTER, "no": KEY_ESCAPE, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "pause": KEY_P, "view": KEY_V, "roll": KEY_Z,
	"rocket": KEY_X, "less": KEY_CTRL, "next": KEY_TAB, "look": KEY_C, "fire": KEY_SPACE, "boost": KEY_SHIFT, "swap": KEY_T, "swap_back": KEY_Y, "gear": KEY_G, "flap_down": KEY_F, "flap_up": KEY_R,
	"brake": KEY_H, "rud_left": KEY_Q, "rud_right": KEY_E, "trim_level": KEY_0, "trim_down": KEY_1, "trim_up": KEY_2, "trim_left": KEY_3, "trim_right": KEY_4, "trim_yaw_left": KEY_5, "trim_yaw_right": KEY_6}
const STICK := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
const LOOK := {"left": [JOY_AXIS_RIGHT_X, -1.0, KEY_J], "right": [JOY_AXIS_RIGHT_X, 1.0, KEY_L], "up": [JOY_AXIS_RIGHT_Y, -1.0, KEY_I], "down": [JOY_AXIS_RIGHT_Y, 1.0, KEY_K]}


func _init(main: Main) -> void:
	m = main
	var a := Main.args
	pad = a[a.find("--keys") + 1] != "keys"
	if a.has("--shots"):
		out = a[a.find("--shots") + 1].split(",")[0]
	run.call_deferred()


func right_stick() -> Vector2:
	return look_now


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
	if pad and stick == LOOK:
		look_now = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.DOWN, "down": Vector2.UP}[way] * (1.0 if down else 0.0)
	elif pad:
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
	for w: String in STICK:
		var e := InputEventJoypadMotion.new()
		e.axis = STICK[w][0]
		e.axis_value = STICK[w][1]
		e.device = -1
		InputMap.action_add_event("fly_" + w, e)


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
	check("the first time it asks how to fly", s.up and s.page == "ways" and s.sel == 1)
	await shot("ways")
	await tap("down")
	await tap("down")
	check("down goes round the three ways", s.sel == 0)
	await tap("down")
	await tap("ok")
	await wait(0.4)
	await shot("title")
	check("title is up", s.up and s.page == "title" and int(Snd.opt.steer) == 1)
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
	await tap("right")
	check("right turns the page", s.sheet == 1)
	await shot("controls_2")
	await tap("left")
	check("and left turns it back", s.sheet == 0)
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
	check("steering switches to full real", int(Snd.opt.steer) == 2)
	await shot("options")
	await tap("ok")
	check("then to simple", int(Snd.opt.steer) == 0)
	await tap("left")
	await tap("left")
	check("and backwards to assisted", int(Snd.opt.steer) == 1)
	await tap("down")
	await tap("ok")
	check("the right stick switches to the rudder", Snd.opt.rudder == true)
	await tap("ok")
	check("and back to looking around", Snd.opt.rudder == false)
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
	await _hover()
	await _drogue()
	print("AB DONE %d bad, controls: %s" % [bad, "gamepad" if pad else "keyboard"])
	m.get_tree().quit()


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
	await wait(0.6)
	check("pedals free: straight again", absf(p.slip) < 0.03)
	if pad:
		lean("right", true)
		await wait(0.3)
		await tap("trim")
		check("trim: the stick's place is its middle now", p.trim.z > 0.8 and g.hands.hush)
		lean("right", false)
		var t := p.trim.z
		await wait(0.3)
		check("and it goes on rolling with the stick let go", absf(p.rates.z) > 1.0 and is_equal_approx(p.trim.z, t) and not g.hands.hush)
		await tap("trim", 0.8)
		check("held down: the trim is gone", p.trim == Vector3.ZERO)
	else:
		for q: Array in [["trim_up", 0, 1.0], ["trim_down", 0, -1.0], ["trim_right", 2, 1.0], ["trim_left", 2, -1.0], ["trim_yaw_right", 1, 1.0], ["trim_yaw_left", 1, -1.0]]:
			var t := p.trim[q[1]]
			await tap(q[0], 0.4)
			check("%s moves the trim" % q[0], (p.trim[q[1]] - t) * float(q[2]) > 0.03)
		await tap("trim_up", 0.4)
		await shot("trim")
		await tap("trim_level")
		check("0 puts it back in the middle", p.trim == Vector3.ZERO)
	# ---- full real
	Snd.opt.steer = 2
	_put_up(p, 200.0)
	await wait(0.2)
	check("full real is on, and trimmed", p.bare and p.trim.x > 0.01)
	p.trim_level()
	var h := p.position.y
	await wait(6.0)
	check("hands off it flies on level (%.0f m)" % (p.position.y - h), absf(p.position.y - h) < 90.0)
	await shot("full_real")
	lean("up", true)
	await wait(0.4)
	check("pulling hard", p.gee > 6.0)
	lean("up", false)
	await wait(0.6)
	check("let go: back to what it is trimmed for", p.gee < 3.0)
	_put_up(p, 330.0)
	var hull := g.hull
	p.notch = 1
	p.flap = 0.25
	await wait(2.4)
	check("flaps tear off when it is far too fast", g.hands.flaps_gone and p.notch == 0 and g.hull < hull)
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
		if g.state != "fly":
			break
	lean("up", false)
	check("pull far too hard, far too fast: the wings come off (%.0f G)" % worst, g.state == "crash")
	await wait(0.8)
	await shot("wings_off")
	g.jets = 3
	await wait(5.0)
	check("and a new jet comes", g.state == "fly" and p.stress == 0.0 and not g.hands.flaps_gone)
	Snd.opt.steer = 1
	_put_up(p, 195.0)
	await wait(0.3)


## Level, clean and high up, at this speed.
func _put_up(p: Craft, v: float) -> void:
	p.position.y = 1600.0
	p.speed = v
	p.face(Vector3(p.ahead().x, 0, p.ahead().z).normalized())
	p.notch = 0
	p.flap = 0.0
	p.trim_level()
	p.lever = p.lever_for(v)
	p.rpm = p.lever


## The jump jet: nozzles down, standing still, up, down, and off again.
func _hover() -> void:
	m.save.plane = "kingfisher"
	m.fly(-1)
	await wait(1.8)
	var g := m.game
	var p := g.player
	g.skill = 0.0
	g.safe = 9999.0
	_put_up(p, 120.0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z) + 350.0, 700.0)
	for i in 3:
		await tap("flap_down")
	check("the nozzles go down in three steps", p.nozzle_to > 0.9)
	p.lever = 0.5
	for i in 400:
		await wait(0.1)
		if p.speed < 5.0:
			break
	check("it comes to a stop in the air", p.speed < 6.0 and p.hover > 0.9)
	await wait(3.0)
	var at := p.position
	await wait(5.0)
	check("and hangs there (%.1f m in 5 s)" % at.distance_to(p.position), at.distance_to(p.position) < 12.0 and not p.stalled)
	await shot("hover")
	var f := p.ahead()
	lean("right", true)
	await wait(1.5)
	lean("right", false)
	check("the stick turns it on the spot", f.cross(p.ahead()).y < -0.4)
	put("boost", true)
	await wait(1.2)
	put("boost", false)
	at = p.position
	await wait(3.0)
	check("more engine: straight up", p.position.y > at.y + 8.0)
	put("less", true)
	await wait(1.4)
	put("less", false)
	at = p.position
	await wait(2.0)
	check("less: down", p.position.y < at.y - 4.0)
	put("boost", true)
	await wait(1.0)
	put("boost", false)
	for i in 3:
		await wait(2.5)
		await tap("flap_up")
	await wait(5.0)
	check("nozzles back: it flies on its wing again (%.0f m/s)" % p.speed, p.speed > 80.0 and p.nozzle < 0.05 and g.state == "fly")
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
	put("less", true)
	await wait(0.32)
	put("less", false)
	await wait(5.0)
	await shot("hover_low")
	for i in 200:
		await wait(0.1)
		if p.wheels:
			break
	check("a landing without a runway (%.1f m/s down)" % g.touch_v, p.wheels and g.state == "fly" and g.touch_v < 4.0)
	put("less", true)
	await wait(1.0)
	put("less", false)
	await wait(4.5)
	check("the ground crew comes", g.hull > 90.0)
	put("boost", true)
	await wait(2.6)
	put("boost", false)
	await wait(1.5)
	check("and straight up again", not p.wheels and p.low > 3.0 and p.speed < 25.0)
	Snd.opt.steer = 0
	var y := p.position.y
	lean("up", true)
	await wait(2.5)
	lean("up", false)
	check("simple steering: up is up, also standing still", p.position.y > y + 6.0)
	Snd.opt.steer = 1


## A landing roll with the brake parachute.
func _drogue() -> void:
	m.save.plane = "merlin"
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
