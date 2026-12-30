class_name Main
extends Node
## Starts the game, scales its small picture to the screen, reads the sticks and keys, and moves between screens.

## The keys lie where War Thunder has them on a PC: the mouse aims, its left button fires, SPACE drops, X locks, C looks around, F flaps,
## G wheels, H air brake, SHIFT and CTRL throttle, Q and E rudder. On a Steam Deck too, with AIM: right stick the circle, left stick
## throttle and roll. (Looked up in its own presets, 12-24.)
## [keys, pad buttons, pad axis, what the key is called, what the button is called]
const KEYS := {
	"fire": [[KEY_B], [], JOY_AXIS_TRIGGER_RIGHT, "LEFT MOUSE", "R2"],
	"rocket": [[KEY_SPACE], [JOY_BUTTON_RIGHT_SHOULDER], -1, "SPACE", "R1"],
	"boost": [[KEY_SHIFT], [], -1, "SHIFT", "L2"],
	"less": [[KEY_CTRL], [], -1, "CTRL", "L1"],
	"left_trigger": [[], [], JOY_AXIS_TRIGGER_LEFT, "", "L2"],
	"left_bumper": [[], [JOY_BUTTON_LEFT_SHOULDER], -1, "", "L1"],
	"zoom": [[], [], -1, "RIGHT MOUSE", "L2"],
	"brake": [[KEY_H], [], -1, "H", "L1"],
	"seat": [[KEY_N, KEY_F6], [JOY_BUTTON_LEFT_STICK], -1, "N", "L3"],
	"gun_1": [[KEY_1], [], -1, "1", ""],
	"gun_2": [[KEY_2], [], -1, "2", ""],
	"gun_3": [[KEY_3], [], -1, "3", ""],
	"rud_left": [[KEY_Q], [], -1, "Q", "R STICK LEFT"],
	"rud_right": [[KEY_E], [], -1, "E", "R STICK RIGHT"],
	"flap_down": [[KEY_F], [JOY_BUTTON_DPAD_DOWN], -1, "F", "DPAD DOWN"],
	"flap_up": [[KEY_R], [JOY_BUTTON_DPAD_UP], -1, "R", "DPAD UP"],
	"gear": [[KEY_G], [], -1, "G", "VIEW BUTTON"],
	"map": [[KEY_M], [], -1, "M", "HOLD VIEW"],
	"gear_or_map": [[], [JOY_BUTTON_BACK], -1, "", "VIEW BUTTON"],
	"stick": [[], [JOY_BUTTON_RIGHT_STICK], -1, "Q  E", "R3"],
	"roll": [[KEY_Z], [JOY_BUTTON_A], -1, "Z", "A"],
	"view": [[KEY_V], [JOY_BUTTON_Y], -1, "V", "Y"],
	"next": [[KEY_X, KEY_TAB], [JOY_BUTTON_X], -1, "X", "X"],
	"look": [[KEY_C], [JOY_BUTTON_B], -1, "C", "B"],
	"swap": [[KEY_T], [JOY_BUTTON_DPAD_RIGHT], -1, "T", "DPAD RIGHT"],
	"swap_back": [[KEY_Y], [JOY_BUTTON_DPAD_LEFT], -1, "Y", "DPAD LEFT"],
	"ok": [[KEY_ENTER, KEY_SPACE], [JOY_BUTTON_A], -1, "ENTER", "A"],
	"no": [[KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B], -1, "ESC", "B"],
	"pause": [[KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], -1, "ESC", "MENU"],
	"up": [[KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], -1, "UP", "UP"],
	"down": [[KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], -1, "DOWN", "DOWN"],
	"left": [[KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], -1, "LEFT", "LEFT"],
	"right": [[KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], -1, "RIGHT", "RIGHT"],
}
const SAVE := "user://save.json"
## Steering keys of their own: in the air the d-pad works the wheels and the weapons.
const HANDS := {"fly_up": [KEY_UP, KEY_W], "fly_down": [KEY_DOWN, KEY_S], "fly_left": [KEY_LEFT, KEY_A], "fly_right": [KEY_RIGHT, KEY_D],
	"head_up": [KEY_I], "head_down": [KEY_K], "head_left": [KEY_J], "head_right": [KEY_L]}
const MOUSE := {"fire": MOUSE_BUTTON_LEFT, "zoom": MOUSE_BUTTON_RIGHT, "next": MOUSE_BUTTON_MIDDLE}
const PER_PX := 0.0016            # how far one step of the mouse turns, in radians

static var by_pad := false
static var args := PackedStringArray()

var sv: SubViewport               # the world, about 400 lines tall
var shown: TextureRect
var shown_c: TextureRect          # the cockpit, between the two (cabin.gd)
var cabin: Cabin
var sv2: SubViewport              # everything flat on top of it, about 267 lines, so the lettering stays easy to read
var shown2: TextureRect
var shown_t: TextureRect          # one island as a model (table.gd), seen through a hole in the lettering
var game: Game
var hud: Hud
var screens: Screens
var bot: RefCounted
var fade := 1.0
var since_start := 0.0
var fade_to := 0.0
var fade_then := Callable()
var curtain: ColorRect
var use_given := false
var save := {"done": {}, "best": 0, "best_wave": 0, "opt": {}, "seen_end": false, "plane": "merlin"}
var isles: Isles                  # the island war, as it stands (null: none yet)
var news: Array = []              # ... and what happened there last
var stick_was := Vector2.ZERO
var stick_rep := 0.0
var paused := false
var coarse := 0                   # one step coarser if this machine cannot keep up (_keep_up)
var slow_t := 0.0
var world_ms := 11.5              # so long the world's picture may take (fly): more on a screen with 60 pictures a second than on a Deck's with 90
var think_ms := 0.0               # how long the last moment of the game took to work out
var mouse := Vector2.ZERO          # where the mouse has turned the head
var mouse_t := 0.0
var mouse_now := Vector2.ZERO      # how far it has moved since the last frame
var wheel := 0.0                   # ... and its wheel
static var hovering := false      # both sticks are a hovering jump jet's (key)
static var above := false         # ... or it is flown in the overhead view: then the left stick points where to go
var was_out := false              # the weapon camera was out a moment ago
var how_was := ""                 # what the sticks meant a moment ago (Game.grip),
var calm_l := true                # and whether he has let go of them since
var calm_r := true
var calm_t := true                # (the triggers, where they are the lever: HELICOPTER LIFT)
var stale := {}                   # keys he still holds from the hover, or from another seat (_stale_keys)
var stood := ""                   # which of those it was a moment ago
var paged := false                # a page was up when this picture began
var chose := false                # the button that has closed a page is still down: it must not fire or roll as well
var foot := 0.0                   # the rudder pedals: keys are all or nothing, feet are not
var here := true                  # our window is the one he is looking at
var held_for := {}                # buttons with two jobs (_tap_or_hold): how long they have been down


static func key(what: String) -> String:
	if Snd.both() or hovering and by_pad:             # a helicopter with both sticks, or something that stands on its engine
		var its := {"head": "DPAD DOWN + R", "boost": "L STICK UP", "less": "L STICK DOWN", "power": "L STICK UP/DN", "rudder": "L STICK < >", "bank": "R STICK < >",
			"climb": "R STICK BACK", "dive": "R STICK AWAY", "steer": "RIGHT STICK", "seat": "DPAD UP", "brake": "L1"}
		if Snd.opt.pull:
			its.merge({"boost": "R2", "less": "L2", "power": "R2  L2", "fire": "R1", "zoom": "L1", "rocket": "Y", "view": "R3", "brake": "L3"}, true)
		if hovering:
			its.seat = "L3"
			its.head = "B + R STICK"
		if above:                                     # (from there the left stick says where to)
			its.steer = "LEFT STICK"
			if hovering and not Snd.opt.pull:
				its.merge({"boost": "L2", "less": "L1", "power": "L2  L1"}, true)
		if its.has(what):
			return its[what]
	if what == "head":
		return ("B + R STICK" if by_pad else "C + MOUSE") if Snd.aims() else ("RIGHT STICK" if by_pad else "MOUSE")
	if what == "aim":
		return "RIGHT STICK" if by_pad else "MOUSE"
	if what == "bank":
		return "L STICK < >" if by_pad else "A  D"
	if by_pad and Snd.aims() and what in ["boost", "less"]:
		return "L STICK UP" if what == "boost" else "L STICK DOWN"
	if what in ["climb", "dive"]:
		var up: bool = (what == "climb") != bool(Snd.opt.invert)
		return ("STICK UP" if up else "STICK DOWN") if by_pad else ("UP" if up else "DOWN")
	if what == "steer":
		return "LEFT STICK" if by_pad else "ARROWS"
	if what == "flaps":
		return "DPAD UP DOWN" if by_pad else "R  F"      # (closer, further)
	if what == "rudder":
		return "R3, R STICK" if by_pad else "Q  E"
	if what == "tail":                                # (the rudder under water: always there)
		return ("L STICK < >" if Snd.aims() else "R STICK < >") if by_pad else "Q  E"
	if what == "power":
		return ("L STICK UP DOWN" if Snd.aims() else "L2  L1") if by_pad else "SHIFT  CTRL"
	if what == "guns":
		return "DPAD, OR X" if by_pad else "1 2 3"
	return KEYS[what][4] if by_pad else KEYS[what][3]


func _ready() -> void:
	args = OS.get_cmdline_user_args()
	randomize()
	by_pad = not Input.get_connected_joypads().is_empty() or OS.get_environment("SteamDeck") == "1"
	for a: String in KEYS:
		InputMap.add_action(a, 0.35)
		for k: Key in KEYS[a][0]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b: JoyButton in KEYS[a][1]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.device = -1
			InputMap.action_add_event(a, e)
		if KEYS[a][2] >= 0:
			var e := InputEventJoypadMotion.new()
			e.axis = KEYS[a][2]
			e.axis_value = 1.0
			e.device = -1
			InputMap.action_add_event(a, e)
		if MOUSE.has(a):
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE[a]
			e.device = -1
			InputMap.action_add_event(a, e)
	for a: String in HANDS:
		InputMap.add_action(a)
		for k: Key in HANDS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	Press.twins(KEYS, HANDS.keys())
	_load()
	Look.begin(args, int(Snd.opt.look))
	Snd.deaf = args.has("--quiet")
	add_child(Snd.new())
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.snap_2d_transforms_to_pixel = true
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	shown = TextureRect.new()
	shown.texture = sv.get_texture()
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shown)
	shown_c = TextureRect.new()
	shown_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown_c.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shown_c)
	shown_t = TextureRect.new()                       # the commander's table: finer than the lettering on it
	shown_t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown_t.stretch_mode = TextureRect.STRETCH_SCALE
	shown_t.visible = false
	add_child(shown_t)
	sv2 = SubViewport.new()
	sv2.transparent_bg = true
	sv2.disable_3d = true
	sv2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv2.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv2.snap_2d_transforms_to_pixel = true
	add_child(sv2)
	shown2 = TextureRect.new()
	shown2.texture = sv2.get_texture()
	shown2.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown2.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shown2)
	_fit()
	get_window().size_changed.connect(_fit)
	screens = Screens.new(self)
	fresh()
	game.demo()
	Album.take(self)                                  # (its few pictures come and go before anybody sees one)
	if int(save.opt.get("asked", 0)) >= 2 or args.has("--bot"):
		screens.show_title()
	else:                                             # the first time (and the first time since there is AIM)
		screens.show_ways()
	Snd.music("title")
	if args.has("--keys"):
		bot = load("res://dev/keys.gd").new(self)
	elif args.has("--bot"):
		bot = load("res://dev/bot.gd").new(self)


## Both pictures are drawn small and blown up by a whole number, so every pixel is square.
func _fit() -> void:
	var win := Vector2(get_window().size)
	var n := maxi(1, roundi(win.y / 268.0))
	var fine := maxi(1, roundi(win.y / Look.tall())) + coarse
	for q: Array in [[sv, shown, fine], [sv2, shown2, n]]:
		var s := Vector2i(ceili(win.x / q[2]), ceili(win.y / q[2]))
		(q[0] as SubViewport).size = s
		q[1].size = Vector2(s * int(q[2]))
		q[1].position = ((win - q[1].size) * 0.5).floor()
	shown_c.size = shown.size
	shown_c.position = shown.position
	if game:
		game.tall_px = sv.size.y
		Look.spill(game.cam.environment, sv.size.y)
		cabin.sv.size = sv.size
		cabin.sv.msaa_3d = Look.of(Look.EDGES)
	sv.msaa_3d = Look.of(Look.EDGES)


## NORMAL, MEDIUM or HEAVY (options): at once, also in the middle of a flight.
func set_look(n: int) -> void:
	Look.set_level(n)
	coarse = 0
	slow_t = 0.0
	game.world.dress()
	game.sun_cam.sv.size = Vector2i.ONE * int(Look.of(Look.SUN_SIDE))
	game.fx.make_room()
	_fit()


## If this machine needs too long for the world's picture, it is drawn one step coarser for the rest of this flight. MEDIUM may take several steps, and
## hurries when it is far too slow: it has to find what suits very different graphics chips.
func _keep_up(dt: float) -> void:
	var most := world_ms
	if coarse >= int(Look.of(Look.COARSER)) or sv.size.y < 300:
		return
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
	slow_t = maxf(slow_t + (dt * (clampf(ms / most, 1.0, 3.0) if Look.level == 2 else 1.0) if ms > most else -dt * 1.5), 0.0)
	if slow_t > 4.0:
		coarse += 1
		slow_t = 0.0
		print("The picture took %.1f ms: one step coarser from here on." % ms)
		_fit()


## The table lies exactly under its place in the lettering, in its own, finer pixels.
func _lay_table() -> void:
	var f := screens.fort
	shown_t.visible = screens.up and f.visible
	if not shown_t.visible:
		return
	var n := shown2.size.y / sv2.size.y
	var wide := FortMap.WIDE * n
	var px := maxi(int(wide / 620.0), 1)
	f.table.size = Vector2i.ONE * ceili(wide / px)
	shown_t.texture = f.table.get_texture()
	shown_t.position = f.at * n + shown2.position
	shown_t.size = Vector2.ONE * wide


## From a place in the world's picture to the same place in the lettering's.
func across(p: Vector2) -> Vector2:
	return (p * (shown.size.y / sv.size.y) + shown.position - shown2.position) * (sv2.size.y / shown2.size.y)


## A new, empty sky.
func fresh() -> void:
	if game:
		hud.glass.get_parent().queue_free()
		cabin.queue_free()
		hud.get_parent().queue_free()
		game.queue_free()
		Snd.hush()
	var given := game.plane if game else {}           # what the hangar has just handed out
	game = Game.new()
	game.tall_px = sv.size.y
	game.plane = given if use_given else Planes.find(save.get("plane", "merlin"))
	use_given = false
	sv.add_child(game)
	game.over.connect(_done)
	game.siege_asks.connect(_ask)
	var layer := CanvasLayer.new()
	sv2.add_child(layer)
	hud = Hud.new(game)
	hud.across = across
	layer.add_child(hud)
	var pane := CanvasLayer.new()                     # rain, cloud and scratches lie on the world's picture, behind the cockpit
	sv.add_child(pane)
	pane.add_child(game.war.grade)
	pane.add_child(hud.glass)
	cabin = Cabin.new(game, hud)
	add_child(cabin)
	cabin.sv.size = sv.size
	shown_c.texture = cabin.sv.get_texture()
	if screens.get_parent():
		screens.get_parent().remove_child(screens)
	layer.add_child(screens)
	if curtain:
		curtain.queue_free()
	curtain = ColorRect.new()
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color(0.03, 0.03, 0.07)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)


func go(then: Callable) -> void:
	if fade_then.is_valid():
		return
	fade_to = 1.0
	fade_then = then


func fly(which: int) -> void:
	go(func() -> void:
		use_given = not (bot != null and args.has("--bot"))
		fresh()
		var hz := DisplayServer.screen_get_refresh_rate()
		world_ms = maxf(11.5, 720.0 / (hz if hz > 0.0 else 60.0))      # (the shadows, the cockpit and the lettering come on top, and nobody measures those)
		if coarse > 0:                                # (one hard moment is not the whole evening: each flight starts a step finer)
			coarse -= 1
			slow_t = 0.0
			_fit()
		game.begin(which)
		screens.off()
		paused = false
		var about: Dictionary = Orders.data if which == Sorties.ISLE else (Sorties.LIST[which] if which >= 0 else {})
		Snd.music(about.get("music", "chase")))


func title(then := Callable()) -> void:
	go(func() -> void:
		fresh()
		game.demo()
		paused = false
		if then.is_valid():
			then.call()
		else:
			screens.show_title()
		Snd.music("title"))


func _done(r: Dictionary) -> void:
	if r.sortie == Sorties.ISLE:                      # a day of the island war: it goes on, however this went
		news = next_day(Orders.order, r.get("isle", {"won": r.won}))
		r["news"] = news
	elif r.sortie >= 0 and r.won:
		var k: String = Sorties.LIST[r.sortie].id
		var was: Dictionary = save.done.get(k, {"grade": "-", "score": 0})
		var order := "-CBAS"
		save.done[k] = {"grade": r.grade if order.find(r.grade) > order.find(was.grade) else was.grade, "score": maxi(int(was.score), int(r.score))}
	elif r.sortie < 0:
		r["record"] = int(r.score) > int(save.best)
		save.best = maxi(int(save.best), int(r.score))
		save.best_wave = maxi(int(save.best_wave), int(r.wave))
	var had := int(save.pilot)
	save.pilot = had + Ranks.earned(r, Orders.order.get("plan", "") if r.sortie == Sorties.ISLE else "")
	r["rank"] = [had, int(save.pilot)]
	store()
	screens.show_debrief(r)


func _load() -> void:
	if FileAccess.file_exists(SAVE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			save.merge(d, true)
	for i in 10:                                      # saves from before the bombing sorties counted by number
		if save.done.has(str(i)):
			save.done[["first", "patrol", "bombers", "gunboats", "shepherd", "sable", "thunder", "night", "fleet", "leviathan"][i]] = save.done[str(i)]
			save.done.erase(str(i))
	Sorties.place = clampi(int(save.get("place", 0)), 0, Sorties.PLACES.size() - 1)
	isles = Isles.from_save(save.get("isles"))
	news = _news_of(save.get("isles_news"))
	if not (save.get("pilot") is float or save.get("pilot") is int):
		save["pilot"] = Ranks.from_past(save, isles)
	save.pilot = maxi(int(save.pilot), 0)
	for o: String in Snd.opt:
		if save.opt.has(o):
			Snd.opt[o] = save.opt[o]
	if save.opt.has("easy") and not save.opt.has("steer"):      # (it was a yes or no before there was full real)
		Snd.opt.steer = 0 if save.opt.easy else 1


static func _news_of(v: Variant) -> Array:
	if v is Array:
		return (v as Array).filter(func(l: Variant) -> bool: return l is Array and (l as Array).size() == 2 and l[0] is String and l[1] is String)
	return []


## An order has been carried out: the rules say what comes of it.
func next_day(order: Dictionary, how: Dictionary) -> Array:
	if order.get("plan", "") == "drill":              # practice: the war knows nothing of it
		return isles.after(order, how)
	var hit := int(isles.d.raid)
	if hit >= 0 and isles.ours(hit):                  # where they come something may be lost: the rest stays where it stands
		Cover.settle(isles, hit)
	var told := isles.after(order, how)
	for i in Isles.MANY:                              # (guns may be gone, islands may have changed hands)
		isles.d.isles[i]["ground"] = Cover.worth(isles, i) if isles.ours(i) else 0.0
	return told


## A war from before that was counted: how well his guns stand is worked out when the map is opened, not only when he looks at that island.
func count_ground() -> void:
	for i in Isles.MANY:
		if not isles.d.isles[i].has("ground"):
			isles.d.isles[i]["ground"] = Cover.worth(isles, i) if isles.ours(i) else 0.0


## Another island war, on other islands.
func new_isles(no: int) -> void:
	if screens:
		screens.warned = -1
	isles = Isles.fresh(no, randi())
	news = []
	store()


func store() -> void:
	save.opt = Snd.opt
	if isles:
		save["isles"] = isles.d
		save["isles_news"] = news
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(save, "\t"))
	f.close()
	DirAccess.rename_absolute(SAVE + ".new", SAVE)


func _input(e: InputEvent) -> void:
	Press.heard(e)
	if Press.by_pad() and not e is InputEventJoypadButton and not e is InputEventJoypadMotion:      # (a mouse nobody holds)
		return
	if e is InputEventMouseMotion and screens.up and screens.page == "hangar":      # (there it turns the camera round the plane)
		mouse_now += Vector2(e.relative.x, -e.relative.y) * PER_PX
	elif e is InputEventMouseMotion and not paused and not screens.up:
		var d := Vector2(e.relative.x, -e.relative.y) * PER_PX
		mouse = (mouse + d).limit_length(1.0)
		mouse_t = 1.3
		mouse_now += d
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		wheel += 1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
	if e is InputEventKey or e is InputEventMouseButton:      # (on a Deck the grips on the back can be set to keys: its labels stay)
		by_pad = OS.get_environment("SteamDeck") == "1"
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.4):
		by_pad = true


## Nobody needs the pointer: the menus have none, and in flight the mouse must not run into the edge of the screen.
func _pointer() -> void:
	var want := Input.MOUSE_MODE_CAPTURED if not paused and (not screens.up or screens.page == "hangar") and not Press.by_pad() else Input.MOUSE_MODE_HIDDEN
	if not here:
		want = Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		here = what == NOTIFICATION_APPLICATION_FOCUS_IN
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and game and game.state in ["fly", "eject", "chute", "pickup", "crash"] and not paused and not screens.up and bot == null:
		pause(true)


func pause(on: bool) -> void:
	paused = on
	if on:
		Snd.hush()
		screens.show_pause()
	else:
		screens.off()


## The big map. The war waits meanwhile.
func look_at_map() -> void:
	paused = true
	Snd.hush()
	Snd.play("accept", -10.0)
	screens.show_map("flight")


## A button with two jobs: 1 = it was tapped (it counts when he lets go), 2 = he has held it (once), 0 = neither.
func _tap_or_hold(a: String, dt: float) -> int:
	if Press.hit(a) and not screens.up and not paged:      # (that press has just closed a page)
		held_for[a] = 0.0
	if not held_for.has(a):
		return 0
	if screens.up:                                    # (pressed for something else)
		held_for.erase(a)
		return 0
	held_for[a] = float(held_for[a]) + dt
	if float(held_for[a]) > 0.35:
		held_for.erase(a)
		return 2
	if not Press.on(a):
		held_for.erase(a)
		return 1
	return 0


## A wave of Free Fire is beaten: go on?
func _ask(what: Dictionary) -> void:
	paused = true
	Snd.hush()
	screens.show_wave(what)


## The left stick of a pad, without the slack in its middle.
func _left() -> Vector2:
	var s := Vector2.ZERO
	for j in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), -Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if v.length() > s.length():
			s = v
	if bot and (s == Vector2.ZERO or bot.left_stick() != Vector2.ZERO):      # (the control test has no real sticks, or one that lies about)
		s = bot.left_stick()
	var l := s.length()
	return s.normalized() * pow(clampf((l - 0.13) / 0.82, 0.0, 1.0), 1.25) if l > 0.13 else Vector2.ZERO


## The stick or the arrows as they are held right now, up is up: for the cursor on the island's map.
func held() -> Vector2:
	var hand := _left()
	var keys := _keys()
	return hand if hand.length() > keys.length() else keys


func _keys() -> Vector2:
	if screens.up:
		return Vector2(Press.axis("left", "right"), Press.axis("down", "up")).limit_length(1.0)
	var on := func(a: String) -> float: return Press.strength(a) if not stale.has(a) else 0.0
	return Vector2(on.call("fly_right") - on.call("fly_left"), on.call("fly_up") - on.call("fly_down")).limit_length(1.0)


## By keyboard, too, a key means something else as soon as it stands on its engine, he sits at a gun or the weapon camera is out: what is down at that moment
## counts for nothing until it has been let go of once. (Off to the wing SHIFT stays: more engine is what he wants there.)
func _stale_keys() -> void:
	var stands: bool = game.player.hop_in and game.player.hop == 1
	var now := "%s %s %s" % [game.seats.at, stands, "out" if game.strike.watching else ""] if game.state == "fly" else ""
	if now != stood and now != "" and stood != "" and not by_pad:
		var more: Array = ["boost", "less"] if stands and game.seats.at == "pilot" else (["less"] if stood.ends_with("out") else [])      # (further away was less engine)
		for a: String in ["fly_up", "fly_down", "fly_left", "fly_right", "fire"] + more:
			if Press.on(a):
				stale[a] = true
	stood = now
	for a: String in stale.keys():
		if not Press.on(a):
			stale.erase(a)


func _right() -> Vector2:
	var stick := Vector2.ZERO
	for j in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y))
		if v.length() > 0.12 and v.length() > stick.length():
			stick = v * ((v.length() - 0.12) / 0.88 / v.length())
	if bot and stick == Vector2.ZERO:
		stick = bot.right_stick()
	return stick.limit_length(1.0)


## A stick as it really stands, up is up: no slack taken out, nothing bent.
func _raw(x: JoyAxis, y: JoyAxis) -> Vector2:
	var s := Vector2.ZERO
	for j in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(j, x), -Input.get_joy_axis(j, y))
		if v.length() > s.length():
			s = v
	if bot:                                           # (a test's thumbs count more than a real stick that lies about)
		var b: Vector2 = bot.left_stick() if x == JOY_AXIS_LEFT_X else bot.right_stick()
		s = b if b != Vector2.ZERO else s
	return s


## Two controls on one stick. A push straight ahead is never quite straight: the further it goes one way, the more slack the other one gets.
static func apart(s: Vector2, bend: Vector2) -> Vector2:
	var out := Vector2.ZERO
	for i in 2:
		var slack := 0.06 + 0.10 * absf(s[1 - i])
		out[i] = signf(s[i]) * pow(clampf((absf(s[i]) - slack) / (0.96 - slack), 0.0, 1.0), bend[i])
		if absf(out[i]) < 0.01:                       # (a stick doesn't come back to its very middle: this is "let go")
			out[i] = 0.0
	return out


## A trigger from its first bit on (as a button it only counts from a third of the way).
func _pulled(axis: JoyAxis, a: String) -> float:
	var v := Press.strength(a)
	for j in Input.get_connected_joypads():
		v = maxf(v, clampf((Input.get_joy_axis(j, axis) - 0.05) / 0.9, 0.0, 1.0))
	return pow(v, 1.3)


## The sticks have just changed their meaning: into a helicopter's sticks from anything else (the weapon camera, a gunner's seat, the overhead view, the
## circle), and back from the hover to the wing. Not from them to a gun: there the left stick means the same.
func _changes(how: String) -> void:
	var its := ["both", "hover"]
	if game.state != "fly":
		how = ""
	elif how_was != "" and how != how_was:
		if how in its or how_was == "hover" or how_was == "both" and how == "stick" or was_out:      # (both to stick: into the overhead view)
			calm_l = false
			calm_r = false
		if how_was == "gun" or Snd.opt.pull and (how in its or how_was in its):      # (a gunner's trigger, further away, the lever, the zoom: all on the same two)
			calm_t = false
	was_out = game.strike.watching
	how_was = how
	calm_l = calm_l or _raw(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y).length() < 0.2
	calm_r = calm_r or _raw(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y).length() < 0.2
	calm_t = calm_t or maxf(_pulled(JOY_AXIS_TRIGGER_RIGHT, "fire"), _pulled(JOY_AXIS_TRIGGER_LEFT, "left_trigger")) < 0.1


## What he still holds from before counts for nothing until he has let go of it once.
func _let_go(p: Dictionary, how: String) -> void:
	if not calm_t and how == "stick":
		p.more = 0.0
		p.less = 0.0
	if not calm_l:
		p.steer = Vector2.ZERO
		p.more = 0.0
		p.less = 0.0
	if not calm_r:
		p.aim = Vector2.ZERO
		p.head = Vector2.ZERO
		p.rudder = 0.0
		foot = 0.0


## A helicopter with both sticks (rotor.gd). Left: the lever, and the tail. Right: the nose (away is down, whatever STICK UP says), and the lean.
## With Snd.opt.pull the triggers are the lever: rockets and zoom move to the bumpers, the missile to Y, the view to R3, stopping to L3.
## jet: a jump jet, standing on its engine: the same two sticks, but its own buttons.
func _both(p: Dictionary, jet: bool) -> void:
	var stick := _raw(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var other := _raw(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if not calm_l:                                    # (what he still holds from flying means something else here: let go once)
		stick = Vector2.ZERO
	if not calm_r:
		other = Vector2.ZERO
	if Snd.opt.pull:
		stick.y = 0.0
	var l := apart(stick, Vector2(1.7, 1.3))
	var r := apart(other, Vector2(1.7, 1.7))
	p.more = maxf(l.y, 0.0)
	p.less = maxf(-l.y, 0.0)
	if Snd.opt.pull:
		p.more = _pulled(JOY_AXIS_TRIGGER_RIGHT, "fire") if calm_t else 0.0
		p.less = _pulled(JOY_AXIS_TRIGGER_LEFT, "left_trigger") if calm_t else 0.0
	p.rudder = l.x
	foot = l.x
	var looks := (Press.on("flap_down") if not jet else Press.on("look")) and not game.spy.on      # the right stick turns his head instead
	p.head = _right() if looks else Vector2.ZERO
	p.steer = Vector2(r.x, -r.y) if not looks and not game.spy.on else Vector2.ZERO


## ... and the buttons that go with them.
func _buttons(p: Dictionary, jet: bool) -> void:
	if Snd.opt.pull:
		p.fire = Press.on("rocket")
		p.zoom = Press.on("left_bumper")
		p.brake = Press.on("seat") and not jet
		p.rocket = Press.hit("view")
		p.release = jet and Press.on("view")
	if game.spy.on or jet:
		return
	p.flaps = 0
	p.roll = p.roll or Press.hit("swap_back")         # flares, without letting go of the right stick
	p.swap_back = false
	p.seat = Press.hit("flap_up")                     # (pressing the stick in: that thumb is pushing it all the time)
	if game.kit.tricky() and game.seats.at == "pilot":
		p.seat = false
		p.trick = _tap_or_hold("flap_up", get_process_delta_time())


## Looking around: the right stick, the mouse, or I J K L.
func _head(dt: float) -> Vector2:
	var s := Vector2(Press.axis("head_left", "head_right"), Press.axis("head_down", "head_up"))
	var stick := _right()
	var feet := Press.axis("rud_left", "rud_right")
	var aims := Snd.aims() and game.grip() != "stick"
	if aims and not Press.on("look"):  # the circle has the stick and the mouse
		stick = Vector2.ZERO
		mouse_t = 0.0
	var swims := game.kit.deep()                       # (nor swims: down there the right stick is the rudder, in simple steering, too; with the look button held it looks round)
	var pedals: bool = Snd.opt.rudder or game.player.rotor != null or game.player.hover > 0.3 or swims      # (nobody hovers without)
	if pedals and (swims or not Snd.easy()) and not aims and not game.spy.on and not (swims and Press.on("look")):             # the right stick works the pedals; up and down still look
		if absf(stick.x) > absf(feet):
			feet = signf(stick.x) * pow(absf(stick.x), 1.3)
		stick.x = 0.0
	foot = move_toward(foot, feet, dt * 12.0)
	if stick.length() > s.length():
		s = stick
	mouse_t -= dt
	if mouse_t <= 0.0:
		mouse = mouse.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * dt))
	return (s + mouse).limit_length(1.0)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if bot:
		dt = bot.pace(dt)
	since_start += dt
	if not Album.ready_now and since_start < 3.0:     # (the small pictures of the planes are being taken: still black, but never for long)
		fade = 1.0
	fade = move_toward(fade, fade_to, dt * 2.6)
	if fade >= 1.0 and fade_then.is_valid():
		var f := fade_then
		fade_then = Callable()
		f.call()
		fade_to = 0.0
	curtain.color.a = fade
	curtain.visible = fade > 0.0
	var hand := _left()
	Press.pad_t = 0.0 if hand.length() > 0.02 or _right().length() > 0.02 else Press.pad_t + dt
	_pointer()
	_stale_keys()
	var keys := _keys()
	var s := hand if hand.length() > keys.length() else keys
	stick_rep -= dt
	var step := Vector2i.ZERO                          # the stick as menu arrows
	if s.length() > 0.55:
		if stick_was.length() <= 0.55 or stick_rep <= 0.0:
			step = Vector2i(0, -int(signf(s.y))) if absf(s.y) > absf(s.x) else Vector2i(int(signf(s.x)), 0)
			stick_rep = 0.34 if stick_was.length() <= 0.55 else 0.13
	stick_was = s
	paged = screens.up
	chose = paged or chose and Press.on("ok")
	if screens.up:
		var shut: bool = screens.page == "map" and (Press.hit("map") or Press.hit("gear_or_map"))
		screens.tick(dt, step, Press.hit("ok"), shut or Press.hit("no") or (paused and Press.hit("pause")))
		_lay_table()
	elif Press.hit("pause") and game.state != "demo" and fade < 0.5 and not (game.sortie == Sorties.ISLE and game.state in ["won", "lost"]):      # (what has happened in the war has happened: no LEAVE now)
		pause(true)
	var back := _tap_or_hold("gear_or_map", dt)
	var eyes := _tap_or_hold("stick" if Snd.opt.pull and (game.has_both() or game.stands_by_pad()) else "view", dt)
	if (back == 2 or Press.hit("map") and not paged) and not screens.up and not paused and game.state == "fly" and fade < 0.5:
		look_at_map()
	if not paused:
		var p := game.pad
		var live := not screens.up
		for a: String in ["fire", "brake", "look", "zoom"]:
			p[a] = live and Press.on(a) and not stale.has(a)
		p.more = Press.strength("boost") if live and not stale.has("boost") else 0.0
		p.less = Press.strength("less") if live and not stale.has("less") else 0.0
		var trigger := Press.strength("left_trigger") if live else 0.0
		var bumper := live and Press.on("left_bumper")
		var how := game.grip()
		p.left = hand if live else Vector2.ZERO       # the left stick as it is, and the triggers: the bomb camera's (Strike._move_by_hand)
		p.near = trigger - Press.strength("fire") if live and by_pad else 0.0
		if how == "stick":                            # both sticks as ever, the engine on the left trigger and bumper
			p.more = maxf(p.more, trigger)
			p.less = maxf(p.less, 1.0 if bumper else 0.0)
		else:                                         # War Thunder's way, and all gunners: left trigger zooms, left bumper brakes
			p.zoom = p.zoom or (trigger > 0.35 and not game.strike.watching and not game.shell_eye().on)
			p.brake = p.brake or bumper
			if how == "point":                        # and the left stick is the throttle, up and down
				var slack := 0.20 + 0.35 * absf(hand.x)      # (a push for power is never quite straight, and must not roll it)
				var push := pow(clampf((absf(hand.y) - slack) / (0.95 - slack), 0.0, 1.0), 1.7)
				if live and hand.y > 0.0:
					p.more = maxf(p.more, push)
				elif live:
					p.less = maxf(p.less, push)
				slack = 0.10 + 0.50 * absf(hand.y)
				hand.x = signf(hand.x) * clampf((absf(hand.x) - slack) / (1.0 - slack), 0.0, 1.0)
				hand.y = 0.0
				s = hand if hand.length() > keys.length() else keys
		p.steer = Vector2(s.x, -s.y) if Snd.opt.invert and (how == "gun" or not game.from_above()) and not game.by_itself() else s      # (whoever sits at a gun turns it back)
		p.aim = _right() if live else Vector2.ZERO
		p.aim = (p.aim as Vector2).normalized() * pow((p.aim as Vector2).length(), 1.7)
		p.aim_mouse = mouse_now if live else Vector2.ZERO
		if Snd.opt.aim_invert:
			p.aim.y = -p.aim.y
			p.aim_mouse.y = -p.aim_mouse.y
		p.wheel = wheel if live else 0.0
		mouse_now = Vector2.ZERO
		wheel = 0.0
		for a: String in ["rocket", "roll", "next", "swap", "swap_back", "gear", "seat", "gun_1", "gun_2", "gun_3"]:
			p[a] = live and Press.hit(a)
		p.trick = 0
		if game.kit.tricky() and game.seats.at == "pilot" and not how in ["both", "hover"]:      # (one button for the trick of a plane that has one: kit.gd)
			p.seat = false
			p.trick = _tap_or_hold("seat", dt) if live else 0
			p.trick_on = live and Press.on("seat")
		p.next_held = live and Press.on("next")
		p.gear = p.gear or (live and back == 1)
		p.view = live and eyes == 1 and not game.spy.on
		if live and (eyes == 2 or (eyes == 1 and game.spy.on)):
			game.spy.toggle()
		p.flaps = (int(Press.hit("flap_down")) - int(Press.hit("flap_up"))) if live else 0
		p.lift = Press.axis("flap_down", "flap_up") if live else 0.0      # (POTOO at its guns: higher, lower)
		p.release = live and Press.on("rocket")
		if chose:                                     # (A is RESUME and the barrel roll, SPACE is RESUME and a bomb)
			p.rocket = false
			p.roll = false
			p.release = false
		p.head = _head(dt) if live else Vector2.ZERO
		p.rudder = foot if live else 0.0
		_changes(how)
		hovering = game.stands_by_pad()
		above = game.from_above()
		if not calm_t and by_pad:
			p.fire = false
			p.zoom = false
		if live and how in ["both", "hover"]:
			_both(p, how == "hover")
			_buttons(p, how == "hover")
		else:
			if not (calm_l and calm_r and calm_t):
				_let_go(p, how)
			if live and game.has_both():
				_buttons(p, false)
			elif live and hovering:                   # (a jump jet, from above)
				if Snd.opt.pull:
					p.more = _pulled(JOY_AXIS_TRIGGER_RIGHT, "fire") if calm_t else 0.0
					p.less = _pulled(JOY_AXIS_TRIGGER_LEFT, "left_trigger") if calm_t else 0.0
				_buttons(p, true)
			elif live and Snd.opt.pull and game.strike.watching and (Snd.both() or game.player.hop_in and by_pad and int(Snd.opt.heli) < 2):
				p.release = not Snd.both() and Press.on("view")      # (the right bumper is the trigger there, also while the camera is out)
		if live and Press.hit("stick") and game.state == "fly" and not how in ["both", "hover"] and not game.has_both() and not (hovering and Snd.opt.pull):
			if how == "point":
				game.aim.look_at_dir(-game.player.att.z)      # the circle back on the nose
				Snd.play("tick", -6.0)
			elif how == "gun":
				pass
			elif game.kit.deep():
				game.hands.say("DOWN HERE THE RIGHT STICK IS THE RUDDER", Pix.DIM)
			elif Snd.easy():
				game.hands.say("SIMPLE STEERING WORKS THE RUDDER", Pix.DIM)
			elif game.player.rotor:
				game.hands.say("RIGHT STICK: THE PEDALS. A HELICOPTER NEEDS THEM", Pix.DIM)
			else:
				Snd.opt.rudder = not Snd.opt.rudder
				Snd.play("tick", -6.0)
				game.hands.say("RIGHT STICK: %s" % ("RUDDER" if Snd.opt.rudder else "LOOK AROUND"), Pix.PAPER)
				Snd.opt.told["rudder"] = true
		if bot:
			bot.play(game, dt)
		var from := Time.get_ticks_usec()
		for n in (bot.times() if bot else 1):
			game.tick(dt)
		think_ms = (Time.get_ticks_usec() - from) / 1000.0
	shown_t.visible = shown_t.visible and screens.up
	hud.visible = game.state != "demo" and not (screens.up and (not paused or screens.page in ["wave", "map"]))
	var then := Time.get_ticks_usec()
	hud.tick(dt)
	if game.new_seat:                                 # (into another plane in the middle of a flight)
		game.new_seat = false
		cabin.queue_free()
		cabin = Cabin.new(game, hud)
		add_child(cabin)
		cabin.sv.size = sv.size
		cabin.sv.msaa_3d = Look.of(Look.EDGES)
		shown_c.texture = cabin.sv.get_texture()
	cabin.tick(dt, game.seated())
	shown_c.visible = game.seated() > 0.0
	think_ms += (Time.get_ticks_usec() - then) / 1000.0
	_keep_up(dt)
	if bot:
		bot.after(dt)
