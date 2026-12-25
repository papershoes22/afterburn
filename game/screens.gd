class_name Screens
extends Control
## Title, sortie list, pause, options, controls, results and the ending.

const LOGO := preload("res://art/logo.png")
const WAYS := [
	["SIMPLE", "Push the stick where you want to go.", ["The jet banks, trims, sets its flaps and", "keeps its speed by itself.", "Hold the throttle for power."]],
	["ASSISTED", "You fly, a computer helps.", ["Roll and pull. Throttle, flaps, rudder and", "air brake are yours. Let go of the stick and", "it keeps its path. It guards you from stalls."]],
	["FULL REAL", "Nobody helps you.", ["Everything by hand, and it needs trimming.", "Pull too hard and the wings come off. Too fast", "and the flaps do. It stalls, and it spins."]],
]

var m: Main
var up := false
var page := ""
var sel := 0
var items: Array = []
var t := 0.0
var res := {}
var back_to := ""
var map: ColorRect
var pick := 0
var sheet := 0                    # which page of the controls
var first := 0                    # which sortie the list on the screen starts with


func _init(main: Main) -> void:
	m = main


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	if map == null:
		map = ColorRect.new()
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://radar.gdshader")
		sm.set_shader_parameter("world_map", World.world_tex)
		sm.set_shader_parameter("size", Vector2(120, 76))
		sm.set_shader_parameter("right", Vector2(1, 0))
		sm.set_shader_parameter("reach", 3400.0)
		map.material = sm
		map.size = Vector2(120, 76)
		map.visible = false
		add_child(map)


## The hangar: pick a plane for the sortie. It stands in for the title's jet behind the screen.
func show_hangar(which: int) -> void:
	pick = which
	var names := []
	for p: Dictionary in Planes.LIST:
		names.append(p.name)
	var best: String = Sorties.LIST[which].get("best", "") if which >= 0 else ""
	var want: String = best if best != "" and not m.save.done.has(Sorties.LIST[which].id) else m.save.plane
	var at := 0
	for i in Planes.LIST.size():
		if Planes.LIST[i].id == want:
			at = i
	_open("hangar", names, at)
	m.game.show_plane(Planes.LIST[at].id)


func off() -> void:
	up = false
	page = ""
	map.visible = false
	queue_redraw()


func _open(p: String, list: Array, at := 0) -> void:
	up = true
	page = p
	items = list
	sel = clampi(at, 0, maxi(list.size() - 1, 0))
	t = 0.0
	map.visible = p == "sorties"


## Asked once, the first time: how do you want to fly? (Later on it is in the options.)
func show_ways() -> void:
	_open("ways", ["SIMPLE", "ASSISTED", "FULL REAL"], int(Snd.opt.steer))


func show_title() -> void:
	_open("title", ["CAMPAIGN", "BOMBING MISSIONS", "ENDLESS", "CONTROLS", "OPTIONS", "QUIT"])


## The campaign's list, or that of the bombing missions. at: where to start (counted through the whole of Sorties.LIST), -1 = the first
## one not done yet.
func show_sorties(at := -1, strikes := false) -> void:
	strikes = strikes if at < 0 else at >= Sorties.STRIKES
	first = Sorties.STRIKES if strikes else 0
	var last := Sorties.LIST.size() if strikes else Sorties.STRIKES
	if at < 0:
		at = first
		while at < last - 1 and m.save.done.has(Sorties.LIST[at].id):
			at += 1
	var names := []
	for i in range(first, last):
		names.append(Sorties.LIST[i].name)
	_open("sorties", names, at - first)


func show_pause() -> void:
	_open("pause", ["RESUME", "RESTART", "CONTROLS", "OPTIONS", "LEAVE"])


func show_options(from: String) -> void:
	back_to = from
	_open("options", ["MUSIC", "SOUND", "VOICES", "RUMBLE", "STICK UP", "STEERING", "RIGHT STICK", "BACK"])


func show_controls(from: String) -> void:
	back_to = from
	sheet = 0
	_open("controls", ["BACK"])


func show_debrief(r: Dictionary) -> void:
	res = r
	if r.sortie < 0:
		_open("debrief", ["FLY AGAIN", "TITLE"])
	elif r.won:
		var last: bool = r.sortie == Sorties.LIST.size() - 1
		_open("debrief", ["CONTINUE" if r.sortie == Sorties.STRIKES - 1 else ("MISSIONS" if last else ("NEXT MISSION" if r.sortie >= Sorties.STRIKES else "NEXT SORTIE")), "FLY IT AGAIN", "TITLE"])
	else:
		_open("debrief", ["TRY AGAIN", "SORTIES" if r.sortie < Sorties.STRIKES else "ALL MISSIONS", "TITLE"])


func unlocked(i: int) -> bool:
	return i == 0 or i >= Sorties.STRIKES or m.save.done.has(Sorties.LIST[i - 1].id) or Main.args.has("--all")


func tick(dt: float, step: Vector2i, ok: bool, no: bool) -> void:
	t += dt
	if page == "hangar" and step != Vector2i.ZERO:
		sel = posmod(sel + (step.x if step.x != 0 else step.y), items.size())
		t = maxf(t, 0.3)
		Snd.play("move", -12.0)
		m.game.show_plane(Planes.LIST[sel].id)
	elif step.y != 0 and items.size() > 1:
		sel = posmod(sel + step.y, items.size())
		Snd.play("move", -12.0)
	if step.x != 0 and page == "options":
		_turn(step.x)
	if step.x != 0 and page == "controls":
		sheet = 1 - sheet
		Snd.play("move", -10.0)
	if ok and t > 0.25:
		_ok()
	elif no and t > 0.15:
		_no()
	if page == "sorties":
		var p := m.game.place_of(Sorties.LIST[first + sel].near)
		(map.material as ShaderMaterial).set_shader_parameter("at", Vector2(p.x, p.z))
		map.position = Vector2(roundf(size.x * 0.5) + 36, 40)
	queue_redraw()


func _ok() -> void:
	var it: String = items[sel] if not items.is_empty() else ""
	Snd.play("accept", -8.0)
	match page:
		"ways":
			Snd.opt.steer = sel
			m.store()
			show_title()
		"title":
			match it:
				"CAMPAIGN": show_sorties()
				"BOMBING MISSIONS": show_sorties(-1, true)
				"ENDLESS": show_hangar(-1)
				"CONTROLS": show_controls("title")
				"OPTIONS": show_options("title")
				"QUIT":
					m.store()
					get_tree().quit()
		"sorties":
			if unlocked(first + sel):
				show_hangar(first + sel)
			else:
				Snd.play("empty", -6.0)
		"hangar":
			m.save.plane = Planes.LIST[sel].id
			m.store()
			m.fly(pick)
		"pause":
			match it:
				"RESUME": m.pause(false)
				"RESTART": m.fly(m.game.sortie)
				"CONTROLS": show_controls("pause")
				"OPTIONS": show_options("pause")
				"LEAVE": m.title()
		"options":
			if it == "BACK":
				_no()
			else:
				_turn(1)
		"controls": _no()
		"debrief":
			match it:
				"MISSIONS":
					m.title(func() -> void: show_sorties(Sorties.STRIKES))
				"NEXT SORTIE", "NEXT MISSION":
					var to: int = res.sortie + 1
					m.title(func() -> void: show_hangar(to))
				"CONTINUE": _open("ending", ["TITLE"])
				"TRY AGAIN", "FLY IT AGAIN", "FLY AGAIN": m.fly(res.sortie)
				"SORTIES", "ALL MISSIONS":
					var at: int = res.sortie
					m.title(func() -> void: show_sorties(at))
				"TITLE": m.title()
		"ending": m.title()


func _no() -> void:
	match page:
		"sorties":
			if m.game.state == "demo":
				show_title()
			else:
				m.title()
		"hangar":
			if pick >= 0:
				show_sorties(pick)
			else:
				show_title()
		"pause": m.pause(false)
		"options", "controls":
			m.store()
			if back_to == "title":
				show_title()
			else:
				show_pause()
		"debrief", "ending": m.title()
		_: return
	Snd.play("move", -10.0, 0.8)


func _turn(way: int) -> void:
	match items[sel]:
		"MUSIC": Snd.opt.music = clampi(int(Snd.opt.music) + way, 0, 10)
		"SOUND": Snd.opt.sound = clampi(int(Snd.opt.sound) + way, 0, 10)
		"VOICES": Snd.opt.voice = clampi(int(Snd.opt.voice) + way, 0, 10)
		"RUMBLE":
			Snd.opt.rumble = not Snd.opt.rumble
			Snd.rumble(0.6, 0.6, 0.2)
		"STICK UP": Snd.opt.invert = not Snd.opt.invert
		"STEERING": Snd.opt.steer = posmod(int(Snd.opt.steer) + way, WAYS.size())
		"RIGHT STICK": Snd.opt.rudder = not Snd.opt.rudder
		_: return
	Snd.volumes()
	Snd.play("move", -8.0)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if not up:
		return
	var w := size.x
	var h := size.y
	var mid := roundf(w * 0.5)
	match page:
		"title": _title(w, h)
		"ways": _ways(w, h)
		"sorties": _sorties(w, h)
		"pause":
			draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.62))
			Pix.text(self, Vector2(mid, 52), "PAUSED", Pix.PAPER, 3, 1)
			Pix.text(self, Vector2(mid, 82), m.game.data.get("name", ""), Pix.FIRE, 1, 1)
			_list(Vector2(mid, 104), 1)
		"hangar": _hangar(w, h)
		"options": _options(w, h)
		"controls": _controls(w, h)
		"debrief": _debrief(w, h)
		"ending": _ending(w, h)
	if page == "hangar":
		Pix.text(self, Vector2(mid, h - 14), "%s %s: CHOOSE    %s: FLY    %s: BACK" % ["<", ">", Main.key("ok"), Main.key("no")], Pix.DIM, 1, 1)
	elif page == "ways":
		Pix.text(self, Vector2(mid, h - 14), "%s: CHOOSE" % Main.key("ok"), Pix.DIM, 1, 1)
	elif page == "controls":
		Pix.text(self, Vector2(mid, h - 11), "< >: %s    %s: BACK" % ["FIGHTING" if sheet == 0 else "FLYING", Main.key("no")], Pix.DIM, 1, 1)
	elif page != "title":
		var foot := "%s: SELECT    %s: BACK" % [Main.key("ok"), Main.key("no")]
		Pix.text(self, Vector2(mid, h - 14), foot, Pix.DIM, 1, 1)


func _list(at: Vector2, align: int, gap := 14) -> void:
	for i in items.size():
		var on := i == sel
		var y := at.y + i * gap
		if on:
			var wide := Pix.wide(items[i]) + 22.0
			var x := at.x - wide * 0.5 * align - (11.0 if align == 0 else 0.0)
			draw_rect(Rect2(roundf(x), y - 3, wide, 13), Color(Pix.FIRE, 0.92))
			draw_rect(Rect2(roundf(x), y + 9, wide, 1), Color(0.55, 0.20, 0.05))
		Pix.text(self, Vector2(at.x, y), items[i], Color.WHITE if on else Color(0.82, 0.85, 0.92), 1, align)


func _title(w: float, h: float) -> void:
	var x := roundf(w * 0.5 - LOGO.get_width() * 0.5)
	var come := 1.0 - pow(1.0 - clampf(t * 1.5, 0.0, 1.0), 3.0)
	for i in 5:
		draw_rect(Rect2(0, h - 110 + i * 22, w, 22), Color(0.03, 0.03, 0.09, 0.12 * (i + 1)))
	draw_texture(LOGO, Vector2(roundf(x + (1.0 - come) * w), 22))
	draw_rect(Rect2(roundf(w * 0.5) - 64, h - 106, 128, 90), Color(0.03, 0.04, 0.10, 0.55))
	_list(Vector2(roundf(w * 0.5), h - 99), 1)
	if int(m.save.best) > 0:
		Pix.text(self, Vector2(w - 6, h - 12), "ENDLESS BEST %d  WAVE %d" % [int(m.save.best), int(m.save.best_wave)], Pix.GOLD, 1, 2)
	Pix.text(self, Vector2(6, h - 12), "%s: SELECT" % Main.key("ok"), Pix.DIM)


func _ways(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.70))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 16), "HOW DO YOU WANT TO FLY?", Pix.PAPER, 2, 1)
	for i in WAYS.size():
		var y := 44.0 + i * 64.0
		var on := i == sel
		Pix.panel(self, Rect2(mid - 146, y, 292, 58), Color(Pix.FIRE, 0.92) if on else Color(0.07, 0.09, 0.15, 0.85))
		Pix.text(self, Vector2(mid - 136, y + 6), WAYS[i][0], Color.WHITE if on else Pix.GOLD)
		Pix.text(self, Vector2(mid + 136, y + 6), WAYS[i][1], Color.WHITE if on else Pix.PAPER, 1, 2)
		var lines: Array = WAYS[i][2]
		for k in lines.size():
			Pix.text(self, Vector2(mid - 136, y + 20 + k * 11), lines[k], Color(1, 1, 1, 0.92) if on else Color(0.72, 0.76, 0.84))
	Pix.text(self, Vector2(mid, 238), "YOU CAN CHANGE THIS ANY TIME: OPTIONS, STEERING", Pix.DIM, 1, 1)


func _sorties(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.66))
	var mid := roundf(w * 0.5)
	var x := mid - 194.0
	Pix.text(self, Vector2(x, 14), "CAMPAIGN" if first == 0 else "BOMBING MISSIONS", Pix.PAPER, 2)
	var top := clampi(sel - 6, 0, maxi(items.size() - 10, 0))
	if top > 0:
		Pix.text(self, Vector2(x + 89, 33), "^", Pix.GOLD, 1, 1)
	if top + 10 < items.size():
		Pix.text(self, Vector2(x + 89, 233), "V", Pix.GOLD, 1, 1)
	for i in range(top, mini(top + 10, items.size())):
		var y := 42.0 + (i - top) * 19.0
		var on := i == sel
		var open := unlocked(first + i)
		Pix.panel(self, Rect2(x, y, 178, 17), Color(Pix.FIRE, 0.92) if on else Color(0.07, 0.09, 0.15, 0.85))
		var col := Color.WHITE if on else (Pix.PAPER if open else Color(0.38, 0.41, 0.50))
		Pix.text(self, Vector2(x + 6, y + 5), "%02d" % (i + 1), col)
		Pix.text(self, Vector2(x + 26, y + 5), items[i] if open else "- - -", col)
		var d: Dictionary = m.save.done.get(Sorties.LIST[first + i].id, {})
		if not d.is_empty():
			var gr: String = d.grade
			Pix.text(self, Vector2(x + 168, y + 5), gr, {"S": Pix.GOLD, "A": Pix.GREEN, "B": Pix.BLUE}.get(gr, Pix.DIM) if not on else Color.WHITE)
	var s: Dictionary = Sorties.LIST[first + sel]
	var px := mid - 4.0
	Pix.panel(self, Rect2(px, 32, 200, 200), Color(0.05, 0.06, 0.11, 0.88))
	map.visible = true
	Pix.line(self, Vector2(mid + 96, 74), Vector2(mid + 96, 82), Pix.RED)
	Pix.line(self, Vector2(mid + 92, 78), Vector2(mid + 100, 78), Pix.RED)
	if unlocked(first + sel):
		Pix.text(self, Vector2(px + 100, 124), s.name, Pix.GOLD, 1, 1)
		var when: String = {"dawn": "DAWN", "noon": "MIDDAY", "afternoon": "AFTERNOON", "sunset": "SUNSET", "storm": "STORM", "night": "NIGHT"}[s.day]
		Pix.text(self, Vector2(px + 100, 135), when, Pix.DIM, 1, 1)
		var lines := Pix.wrap(s.brief, 31)
		for i in lines.size():
			Pix.text(self, Vector2(px + 8, 150 + i * 11), lines[i])
		var d: Dictionary = m.save.done.get(s.id, {})
		if not d.is_empty():
			Pix.text(self, Vector2(px + 8, 219), "BEST  %s   %d" % [d.grade, int(d.score)], Pix.GOLD)
	else:
		Pix.text(self, Vector2(px + 100, 135), "FINISH THE SORTIE BEFORE", Pix.DIM, 1, 1)
		Pix.text(self, Vector2(px + 100, 146), "THIS ONE TO UNLOCK IT", Pix.DIM, 1, 1)


func _options(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.70))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 40), "OPTIONS", Pix.PAPER, 2, 1)
	for i in items.size():
		var y := 66.0 + i * 18.0
		var on := i == sel
		if on:
			Pix.panel(self, Rect2(mid - 112, y - 5, 224, 17), Color(Pix.FIRE, 0.92))
		if items[i] == "BACK":
			Pix.text(self, Vector2(mid, y), "BACK", Color.WHITE if on else Pix.PAPER, 1, 1)
			continue
		Pix.text(self, Vector2(mid - 104, y), items[i], Color.WHITE if on else Pix.PAPER)
		if i < 3:
			var v: float = [Snd.opt.music, Snd.opt.sound, Snd.opt.voice][i]
			Pix.bar(self, Vector2(mid + 14, y + 1), 10, v / 10.0, Color.WHITE if on else Pix.GOLD, Color(0.1, 0.11, 0.16, 0.8), Vector2(7, 5))
		else:
			var v: String = {"RUMBLE": "ON" if Snd.opt.rumble else "OFF", "STICK UP": "DIVES" if Snd.opt.invert else "CLIMBS", "STEERING": WAYS[int(Snd.opt.steer)][0],
				"RIGHT STICK": "RUDDER" if Snd.opt.rudder else "LOOK AROUND"}[items[i]]
			Pix.text(self, Vector2(mid + 104, y), v, Color.WHITE if on else Pix.GOLD, 1, 2)
	var tip: String = ""
	if items[sel] == "STEERING":
		tip = " ".join(WAYS[int(Snd.opt.steer)][2])
	elif items[sel] == "RIGHT STICK":
		tip = "Press the right stick in to change this in flight."
	var lines := Pix.wrap(tip, 52)
	for i in lines.size():
		Pix.text(self, Vector2(mid, 66.0 + items.size() * 18.0 + 4.0 + i * 10.0), lines[i], Color(0.72, 0.76, 0.84), 1, 1)


func _hangar(w: float, h: float) -> void:
	var p: Dictionary = Planes.LIST[sel]
	var mid := roundf(w * 0.5)
	draw_rect(Rect2(0, 0, w, 30), Color(0.03, 0.04, 0.09, 0.62))
	Pix.text(self, Vector2(mid, 9), "CHOOSE YOUR PLANE", Pix.PAPER, 1, 1)
	Pix.text(self, Vector2(mid, 19), Sorties.LIST[pick].name if pick >= 0 else "ENDLESS", Pix.FIRE, 1, 1)
	for i in items.size():                            # one dot for each
		draw_rect(Rect2(mid - items.size() * 5 + i * 10 + 2, 34, 6, 3), Pix.FIRE if i == sel else Color(0.75, 0.80, 0.88, 0.5))
	var y := h - 111.0
	draw_rect(Rect2(0, y - 6, w, h - y + 6), Color(0.03, 0.04, 0.09, 0.70))
	draw_rect(Rect2(0, y - 6, w, 1), Color(Pix.FIRE, 0.9))
	var x := maxf(mid - 205.0, 8.0)
	Pix.text(self, Vector2(x, y), p.name, Pix.PAPER, 2)
	Pix.text(self, Vector2(x + Pix.wide(p.name, 2) + 8, y + 8), p.role, Pix.FIRE)
	if pick >= 0 and Sorties.LIST[pick].get("best", "") == p.id:
		Pix.text(self, Vector2(x, y + 82), "BEST FOR THIS SORTIE", Pix.GREEN)
	elif pick >= 0 and Sorties.LIST[pick].has("best") and Planes.bombs(p) < 6:
		Pix.text(self, Vector2(x, y + 82), "%d BOMBS. LAND AT HAVEN FOR MORE" % Planes.bombs(p), Pix.GOLD)
	var lines := Pix.wrap(p.text, 33)
	for i in lines.size():
		Pix.text(self, Vector2(x, y + 24 + i * 11), lines[i], Color(0.82, 0.85, 0.92))
	var limits: Array = p.flaps                       # how fast is too fast for what (km/h)
	var steps := []
	for i in 3:
		if int(limits[i]) > 0 and not p.get("jump", false):
			steps.append("%d" % int(limits[i]))
	Pix.text(self, Vector2(x, y + 60), "FLAPS %s   WHEELS %d" % ["/".join(steps), int(p.wheels)] if not steps.is_empty() else "NOZZLES 0/30/60/90   WHEELS %d" % int(p.wheels), Pix.DIM)
	Pix.text(self, Vector2(x, y + 70), "MAX %d KM/H   %.0f G" % [int(p.vne), p.gmax], Pix.DIM)
	var bx0 := mid + 22.0                             # what hangs under it
	var parts := []
	for k: String in p.load:
		parts.append([k, int(p.load[k])])
	for i in parts.size():
		var col: Color = Bomb.KINDS[parts[i][0]].col
		var at := Vector2(bx0 + (i % 3) * 62.0, y + 74.0 + (i / 3) * 10.0)
		Pix.text(self, at, "%d %s" % [parts[i][1], Bomb.KINDS[parts[i][0]].one], col)
	var bars := Planes.bars(p)
	var bx := bx0
	for i in bars.size():
		var by := y - 3.0 + i * 9.0
		Pix.text(self, Vector2(bx, by), bars[i][0], Pix.DIM)
		Pix.bar(self, Vector2(bx + 54, by + 1), 20, clampf(bars[i][1], 0.03, 1.0) * clampf(t * 3.0, 0.0, 1.0), Pix.GOLD)
	for s: float in [-1.0, 1.0]:                      # arrows at the sides
		var ax := mid + s * (mid - 14.0)
		for i in 7:
			draw_rect(Rect2(ax - s * i * 1.0, h * 0.44 - i, 1, i * 2 + 1), Color(1, 1, 1, 0.8))


func _controls(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.78))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 8), "CONTROLS", Pix.PAPER, 2, 1)
	var flying := [["steer", "Roll left and right. Roll, then pull, to turn"], ["boost", "More engine. It stays there. Past 100%: afterburner"],
		["less", "Less. Keep holding: air brake. On the ground: brakes"], ["flap_down", "Flaps down a step: combat, take-off, landing"], ["flap_up", "Flaps up a step. Jump jet: these turn the nozzles"],
		["gear", "Wheels. Rolling after a landing: brake parachute"], ["rudder", "Rudder. R3 changes the right stick over"], ["trim", "Trim: the stick's place now becomes its middle"], ["trim_level", "Trim for level flight at this speed"],
		["head", "Look around"], ["view", "Chase, cockpit, overhead. Bombers: bomb sight"], ["pause", "Pause"]]
	if not Main.by_pad:
		flying[6][1] = "Rudder"
		flying[7][1] = "Trim: 1 2 nose, 3 4 roll, 5 6 rudder"
		flying.insert(3, ["brake", "Air brake"])
	var fighting := [["fire", "Gun. Let it cool or it jams"], ["rocket", "Missile, or drop a bomb"], ["swap", "Next weapon: missiles, then each kind of bomb"], ["swap_back", "The one before"], ["next", "Lock on to the next target"],
		["roll", "Barrel roll, or flares. Throws off missiles"], ["look", "Hold after a drop: bomb camera. Or look at the target"]]
	if Snd.easy():
		flying[0][1] = "Steer. The jet banks and pulls by itself"
		flying[1][1] = "Hold: engine. All the way: afterburner"
		flying[2][1] = "Air brake. On the ground: wheel brakes"
	var rows := flying if sheet == 0 else fighting
	Pix.text(self, Vector2(mid, 28), "FLYING" if sheet == 0 else "FIGHTING", Pix.FIRE, 1, 1)
	for i in rows.size():
		var y := 43.0 + i * 16.0
		var label: String = Main.key(rows[i][0])
		var wide := maxf(Pix.wide(label) + 10.0, 24.0)
		Pix.panel(self, Rect2(mid - 120 - wide, y - 4, wide, 14), Color(0.16, 0.18, 0.26))
		Pix.text(self, Vector2(mid - 120 - wide * 0.5, y), label, Pix.GOLD, 1, 1)
		Pix.text(self, Vector2(mid - 112, y), rows[i][1])


func _debrief(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.60))
	var mid := roundf(w * 0.5)
	var endless: bool = res.sortie < 0
	var won: bool = res.won
	Pix.text(self, Vector2(mid, 24), "SORTIE COMPLETE" if won else ("SHOT DOWN" if endless else "SORTIE FAILED"), Pix.PAPER if won else Pix.RED, 2, 1)
	Pix.text(self, Vector2(mid, 45), "WAVE %d" % int(res.wave) if endless else Sorties.LIST[res.sortie].name, Pix.FIRE, 1, 1)
	Pix.panel(self, Rect2(mid - 120, 60, 240, 100), Color(0.05, 0.06, 0.11, 0.88))
	var rows := [["SHOT DOWN", str(int(res.kills))], ["ACCURACY", "%d%%" % int(res.accuracy * 100.0)], ["TIME", "%d:%02d" % [int(res.time) / 60, int(res.time) % 60]], ["JETS LOST", str(int(res.jets_lost))] if int(res.get("bombs_out", 0)) == 0 else ["BOMBS ON TARGET", "%d OF %d" % [int(res.bombs_in), int(res.bombs_out)]], ["SCORE", str(int(res.score))]]
	for i in rows.size():
		if t < 0.25 + i * 0.16:
			break
		Pix.text(self, Vector2(mid - 108, 70 + i * 17), rows[i][0], Pix.DIM)
		Pix.text(self, Vector2(mid + (108.0 if not won else 40.0), 70 + i * 17), rows[i][1], Pix.PAPER if i < 4 else Pix.GOLD, 1, 2)
	if won and t > 1.2:
		var gr: String = res.grade
		var pop := int(maxf(6.0, 12.0 - (t - 1.2) * 30.0))
		Pix.text(self, Vector2(mid + 84, 108 - pop * 4.5), gr, {"S": Pix.GOLD, "A": Pix.GREEN, "B": Pix.BLUE}.get(gr, Pix.DIM), pop, 1)
	if endless and res.get("record", false) and t > 1.0:
		Pix.text(self, Vector2(mid, 165), "A NEW BEST", Pix.GOLD, 1, 1)
	_list(Vector2(mid, 182), 1, 16)


func _ending(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.03, 0.08, clampf(t * 0.4, 0.0, 0.82)))
	var lines := Pix.wrap(Sorties.ENDING, 46)
	for i in lines.size():
		var a := clampf(t * 0.8 - 0.6 - i * 0.45, 0.0, 1.0)
		Pix.text(self, Vector2(roundf(w * 0.5), 60 + i * 13), lines[i], Color(Pix.PAPER, a), 1, 1)
	if t > 7.0:
		draw_texture(LOGO, Vector2(roundf(w * 0.5 - LOGO.get_width() * 0.5), h - 88), Color(1, 1, 1, clampf(t - 7.0, 0, 1)))
