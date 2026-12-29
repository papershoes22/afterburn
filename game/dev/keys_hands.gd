extends RefCounted
## The hands of the control test (keys.gd): buttons, keys, sticks and the mouse, pressed the way the player does it, and what a check prints.

var m: Main
var out := ""
var pad := true
var n := 0
var bad := 0
var look_now := Vector2.ZERO      # there are no real sticks here: main.gd asks for these
var left_now := Vector2.ZERO
var alone := false                # keep the enemy's fighters away
var was_up := true
const MICE := {"fire": MOUSE_BUTTON_LEFT, "zoom": MOUSE_BUTTON_RIGHT, "wheel_up": MOUSE_BUTTON_WHEEL_UP, "wheel_down": MOUSE_BUTTON_WHEEL_DOWN}
const PAD := {"ok": JOY_BUTTON_A, "no": JOY_BUTTON_B, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"pause": JOY_BUTTON_START, "view": JOY_BUTTON_Y, "roll": JOY_BUTTON_A, "rocket": JOY_BUTTON_RIGHT_SHOULDER, "less": JOY_BUTTON_LEFT_SHOULDER, "next": JOY_BUTTON_X, "look": JOY_BUTTON_B, "swap": JOY_BUTTON_DPAD_RIGHT, "swap_back": JOY_BUTTON_DPAD_LEFT,
	"gear": JOY_BUTTON_BACK, "flap_down": JOY_BUTTON_DPAD_DOWN, "flap_up": JOY_BUTTON_DPAD_UP, "seat": JOY_BUTTON_LEFT_STICK, "stick": JOY_BUTTON_RIGHT_STICK, "brake": JOY_BUTTON_LEFT_SHOULDER}
const KEYB := {"ok": KEY_ENTER, "no": KEY_ESCAPE, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "pause": KEY_P, "view": KEY_V, "roll": KEY_Z,
	"rocket": KEY_SPACE, "less": KEY_CTRL, "next": KEY_X, "look": KEY_C, "boost": KEY_SHIFT, "seat": KEY_N, "gun_1": KEY_1, "gun_2": KEY_2, "gun_3": KEY_3, "swap": KEY_T, "swap_back": KEY_Y, "map": KEY_M, "gear": KEY_G, "flap_down": KEY_F, "flap_up": KEY_R,
	"brake": KEY_H, "head_right": KEY_L, "rud_left": KEY_Q, "rud_right": KEY_E}
const STICK := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
const LOOK := {"left": [JOY_AXIS_RIGHT_X, -1.0, KEY_J], "right": [JOY_AXIS_RIGHT_X, 1.0, KEY_L], "up": [JOY_AXIS_RIGHT_Y, -1.0, KEY_I], "down": [JOY_AXIS_RIGHT_Y, 1.0, KEY_K]}


func right_stick() -> Vector2:
	return look_now


func left_stick() -> Vector2:
	return left_now


func pace(dt: float) -> float:
	return dt


func times() -> int:
	return 1


func play(_g: Game, _dt: float) -> void:
	pass


func after(_dt: float) -> void:
	var g := m.game
	var up: bool = not g.state in ["crash", "eject"]
	if was_up and not up:                             # (what a check says afterwards means nothing if nobody meant this to happen)
		print("AB lost  %s, at %d m, %d km/h: %s; near it: %s" % [g.plane.name, int(g.player.position.y), int(g.player.speed * 3.6), str(g.hurt_by),
				str(g.foes.filter(func(f: Foe) -> bool: return f.position.distance_to(g.player.position) < 300.0).map(func(f: Foe) -> String: return "%s %d m" % [f.type, int(f.position.distance_to(g.player.position))]))])
	was_up = up
	if alone:                                         # (a fighter that flies into us in the middle of a check says nothing about the controls)
		for f in m.game.foes:
			if f.kind == "air" and f.side == 1:
				f.position = m.game.player.position + Vector3(5000, 1500, 0)


func put(what: String, down: bool) -> void:
	if not pad and MICE.has(what):
		var e := InputEventMouseButton.new()
		e.button_index = MICE[what]
		e.pressed = down
		Input.parse_input_event(e)
	elif pad and what in ["fire", "boost", "zoom"]:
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


## Pushes the mouse this far (screen pixels), a little every frame.
func shove(by: Vector2, secs := 0.3) -> void:
	var n := maxi(int(secs * 60.0), 1)
	for i in n:
		var e := InputEventMouseMotion.new()
		e.relative = by / n
		Input.parse_input_event(e)
		await m.get_tree().process_frame


## Moves the circle or a sight: the right stick on a pad, the mouse on a PC.
func sight(way: String, secs := 0.5) -> void:
	if pad:
		lean(way, true, LOOK)
		await wait(secs)
		lean(way, false, LOOK)
	else:
		await shove({"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[way] * 700.0 * secs, secs)


## Leans the left stick (or holds an arrow key).
func lean(way: String, down: bool, stick := STICK) -> void:
	if pad and stick == LOOK:
		look_now = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.DOWN, "down": Vector2.UP}[way] * (1.0 if down else 0.0)
	elif pad and (not m.screens.up or m.screens.page == "fort"):
		left_now = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.DOWN, "down": Vector2.UP}[way] * (1.0 if down else 0.0)
		for j in Input.get_connected_joypads():       # there is a real stick here (a Steam Deck): then it is that one that moves
			var e := InputEventJoypadMotion.new()
			e.device = j
			e.axis = STICK[way][0]
			e.axis_value = float(STICK[way][1]) if down else 0.0
			Input.parse_input_event(e)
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
	for i in 2:                                       # (saving takes a moment, and the next `wait` would count it as waited; the game doesn't: Main._process)
		await m.get_tree().process_frame


func check(what: String, ok: bool) -> void:
	if not ok:
		bad += 1
	print("AB %s  %s" % ["ok  " if ok else "BAD ", what])
