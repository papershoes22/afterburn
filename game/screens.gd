class_name Screens
extends Control
## Title, sortie list, pause, options, controls, results and the ending.

const LOGO := preload("res://art/logo.png")
const WAYS := [
	["SIMPLE", "Push the stick where you want to go.", ["The jet banks, sets its flaps and keeps its speed", "by itself. Hold the throttle for power."]],
	["ASSISTED", "The stick flies, a computer helps.", ["Roll and pull. Throttle, flaps, rudder and air brake", "are yours. It guards you from stalls."]],
	["FULL REAL", "Nobody helps you.", ["Everything by hand. It stalls, and it spins. Pull too", "hard for too long, and the wings come off."]],
	["AIM", "Like War Thunder's mouse aim.", ["Right stick or mouse: move the circle, and the jet", "flies to it. Left stick: throttle, and roll by hand."]],
]
const ORDER: Array[int] = [3, 1, 2, 0]                     # how the four are listed; the first is what we suggest

const HELI := [                   # a helicopter on the pad (Snd.opt.heli)
	["BOTH STICKS", "By gamepad, as in Battlefield. Nobody helps. Left stick: lift, and the tail. Right stick: nose and lean. It stays the way you leave it."],
	["BOTH STICKS, HELP", "By gamepad: the same sticks, and a computer along. Let go, and it levels itself and keeps its height."],
	["LIKE A PLANE", "It listens to STEERING, like everything else. By keyboard and mouse it always does."],
]

const GIVE_UP := "START A NEW WAR"
const SHEETS: Array[String] = ["FLYING", "FIGHTING", "GUNNERS AND CAMERAS", "HELICOPTERS AND OSPREY", "THE BATTLESHIP", "WHAT ONLY ONE PLANE CAN DO"]      # the pages of CONTROLS
const WAR_PAGES: Array[String] = ["isles", "orders", "sure", "with", "route", "how", "load", "beside"]      # those that lie on the war's map

var m: Main
var up := false
var page := ""
var sel := 0
var items: Array = []
var t := 0.0
var res := {}
var back_to := ""
var map: ColorRect
var chart: WarMap                 # the island war's map
var fort: FortMap                 # ... and one of its islands from close up
var air: AirMap                   # the big map that opens in flight
var asked := {}                   # the order he is putting together: Orders.order
var pick := 0
var picker := Picker.new(self)     # the page where one of them is picked
var fleet: Array = Planes.fleet([])      # the planes this sortie can be flown with
var rung := false                        # the bell for a new rank has been rung
var sheet := 0                    # which page of the controls (SHEETS)
var first := 0                    # which sortie the list on the screen starts with
var warned := -1                  # the day of the war the radio has last warned about their ships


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
		chart = WarMap.new()
		add_child(chart)
		fort = FortMap.new()
		add_child(fort)
		air = AirMap.new()
		add_child(air)


## The hangar: pick a plane for the sortie. It stands in for the title's jet behind the screen.
func show_hangar(which: int) -> void:
	pick = which
	if at_sea():
		SeaFight.lay_out()
	var about := _about()
	fleet = picker.sorted(Planes.fleet(about.get("only", [])))
	var names := []
	for p: Dictionary in fleet:
		names.append(p.name)
	var best: String = about.get("best", "")
	var want: String = best if best != "" and which != Sorties.ISLE and not m.save.done.has(about.id) else m.save.plane      # (in the island war he keeps his own; the hangar says what would be better)
	var at := 0
	for i in fleet.size():
		if fleet[i].id == want:
			at = i
	_open("hangar", names, at)
	picker.opens()
	m.game.show_plane(fleet[at].id)


## Is it the battleship's mission? Then the ways through are chosen here, and not planes.
func at_sea() -> bool:
	return pick >= 0 and pick < Sorties.FREE and Sorties.LIST[pick].id == "auk"


## The same page for a run of the island war, where the way and the weather are given.
func _sails() -> bool:
	return at_sea() or pick == Sorties.ISLE and Orders.data.has("sea")


## What the hangar has to know about the mission that was picked.
func _about() -> Dictionary:
	if pick == Sorties.ISLE:
		return Orders.data
	return Sorties.LIST[pick] if pick >= 0 else {}


func off() -> void:
	up = false
	page = ""
	map.visible = false
	chart.visible = false
	fort.visible = false
	air.visible = false
	queue_redraw()


func _open(p: String, list: Array, at := 0) -> void:
	up = true
	page = p
	items = list
	sel = clampi(at, 0, maxi(list.size() - 1, 0))
	t = 0.0
	map.visible = p == "sorties"
	if p in WAR_PAGES:
		chart.page = p
		chart.plans = list
		chart.plan = sel


## Asked once, the first time: how do you want to fly? (Later on it is in the options.)
func show_ways() -> void:
	_open("ways", ORDER.map(func(i: int) -> String: return WAYS[i][0]), 0)


func show_title() -> void:
	_open("title", ["ISLAND WAR", "THE WAR", "FREE FIRE", "AIR CAMPAIGN", "ENDLESS", "CONTROLS", "OPTIONS", "QUIT"])


## The war's list, or the old air campaign's. at: where to start (counted through the whole of Sorties.LIST), -1 = the first one not done yet.
func show_sorties(at := -1, strikes := false) -> void:
	strikes = strikes if at < 0 else at >= Sorties.STRIKES
	first = Sorties.STRIKES if strikes else 0
	var last := Sorties.FREE if strikes else Sorties.STRIKES
	if at < 0:
		at = first
		while at < last - 1 and m.save.done.has(Sorties.LIST[at].id):
			at += 1
	var names := []
	for i in range(first, last):
		names.append(Sorties.LIST[i].name)
	_open("sorties", names, at - first)


## The island war's map, on the island he will most likely want. A war that is over has a page of its own.
func show_isles(at := -1) -> void:
	if m.isles == null:
		m.new_isles(1)
	if m.isles.over():
		_open("isle_end", ["NEW WAR", "TITLE"])
		return
	m.count_ground()
	chart.open(m.isles, m.news)
	chart.sel = at if at >= 0 else chart.likely()
	_open("isles", [])
	if (m.isles.hit() >= 0 or int(m.isles.d.sky_theirs) == 2) and warned != int(m.isles.d.day):      # once for each day
		warned = int(m.isles.d.day)
		var line := "i36" if m.isles.hit() < 0 else ("i27" if int(m.isles.d.raid_in) <= 1 else "i43")
		Snd.voice(line, Sorties.LINES[line][1])


## What can be done with the chosen island. On one of ours the war can also be given up. at: the row to start on.
func show_orders(at: Variant = 0) -> void:
	var w := m.isles
	var i := chart.sel
	var list: Array = w.plans(i)
	if list.any(func(what: String) -> bool: return what in Supply.CARRIES):
		list = list.filter(func(what: String) -> bool: return not what in Supply.CARRIES) + ["rocket"]
	if w.ours(i):
		if Supply.may_run(w) and int(w.d.bombers) == i:
			list.push_front("intercept")
		if Supply.may_run(w) and not Supply.load_of(w, i, true).is_empty() and w.hit() != i:
			list.append("escort")
		if Supply.may_run(w) and not Supply.by_air(w, i).is_empty() and w.hit() != i:
			list.append("bring")
		if not list.has("guns") and w.d.isles[i].posts.any(func(p: Array) -> bool: return p[0] in ["flak", "coast"]):
			list.append("drill")
		list.append("build")
		if not Supply.ways(w, i).is_empty():
			list.append("send")
		if Supply.can_rebuild(w, i):
			list.append("rebuild")
		if w.hit() != i or w.count(Isles.OURS) == 1:      # (where they are coming there is enough to choose from)
			list.append(GIVE_UP)
	else:
		if Supply.may_run(w) and w.front(i) and Supply.feeds(w, i) >= 0:
			list.append("hunt")
		if int(w.d.sky_ours) > 0:
			list.append("above")
	_open("orders", list, at if at is int else maxi(list.find(at), 0))


func show_pause() -> void:
	_open("pause", (["NEXT WAVE"] if m.game.siege and m.game.siege.resting else []) + ["RESUME", "MAP", "RESTART", "CONTROLS", "OPTIONS", "LEAVE"])
	if items[0] == "NEXT WAVE":
		sel = 1


## Where the airfields are. from: "flight" (then it goes straight back there) or "pause".
func show_map(from: String) -> void:
	back_to = from
	air.open(m.game)
	_open("map", [])


## A wave of Free Fire is beaten.
func show_wave(what: Dictionary) -> void:
	res = what
	_open("wave", ["NEXT WAVE", "JUST BOMB THE PLACE", "HEAD HOME"])


func show_options(from: String) -> void:
	back_to = from
	_open("options", ["MUSIC", "SOUND", "VOICES", "GRAPHICS", "RUMBLE", "STEERING", "HELICOPTER", "HELICOPTER LIFT", "STICK UP", "RIGHT STICK", "AIM SPEED", "AIM UP", "BACK"])


func show_controls(from: String) -> void:
	back_to = from
	sheet = 0
	_open("controls", ["BACK"])


func show_debrief(r: Dictionary) -> void:
	res = r
	rung = false
	if r.sortie == Sorties.ISLE:
		_open("isle_debrief", ["BACK TO THE MAP" if not m.isles.over() else "CONTINUE"])
	elif r.sortie < 0:
		_open("debrief", ["FLY AGAIN", "TITLE"])
	elif r.won:
		var last: bool = r.sortie >= Sorties.FREE - 1
		_open("debrief", ["CONTINUE" if r.sortie == Sorties.STRIKES - 1 else ("MISSIONS" if last else ("NEXT MISSION" if r.sortie >= Sorties.STRIKES else "NEXT SORTIE")), "FLY IT AGAIN", "TITLE"])
	else:
		_open("debrief", ["TRY AGAIN", "SORTIES" if r.sortie < Sorties.STRIKES else "ALL MISSIONS", "TITLE"])


func unlocked(i: int) -> bool:
	return i == 0 or i >= Sorties.STRIKES or m.save.done.has(Sorties.LIST[i - 1].id) or Main.args.has("--all")


func tick(dt: float, step: Vector2i, ok: bool, no: bool) -> void:
	t += dt
	chart.tick(dt, page in WAR_PAGES)
	fort.tick(dt, page == "fort", chart.at)
	air.tick(dt, page == "map")
	if page == "fort":
		var by := m._right()
		if by == Vector2.ZERO:
			by = Vector2(Press.axis("head_left", "head_right"), Press.axis("head_down", "head_up"))
		fort.look(dt, by, Press.strength("fire") - Press.strength("left_trigger") if Main.by_pad else Press.axis("less", "boost") + m.wheel * 0.2 / maxf(dt, 0.001))      # (a notch is a notch, at any number of pictures a second)
		m.wheel = 0.0
		if not fort.steer(dt, step, m.held(), ok and t > 0.25, no and t > 0.15):
			m.store()
			Snd.play("move", -10.0, 0.8)
			show_orders("above" if fort.theirs else "build")
		queue_redraw()
		return
	if page == "hangar":
		picker.tick(dt)
	if page == "isles" and step != Vector2i.ZERO:                             # on to the nearest island in that direction
		var to := WarMap.toward(m.isles, chart.sel, step)
		Snd.play("move" if to != chart.sel else "tick", -12.0)
		chart.sel = to
	elif page == "hangar" and pick == Sorties.FREE and step.y != 0:             # free fire: which town
		Sorties.place = posmod(Sorties.place + step.y, Sorties.PLACES.size())
		m.save["place"] = Sorties.place
		t = maxf(t, 0.3)
		Snd.play("move", -10.0, 1.1)
	elif page == "hangar" and at_sea():
		if step != Vector2i.ZERO:
			SeaFight.turn_to(step.x if step.x != 0 else step.y)
			t = maxf(t, 0.3)
			Snd.play("move", -10.0, 1.1)
			m.game.show_plane("auk")
	elif page == "hangar" and step != Vector2i.ZERO:
		sel = picker.after(step)
		t = maxf(t, 0.3)
		Snd.play("move", -12.0)
		m.game.show_plane(fleet[sel].id)
	elif step.y != 0 and items.size() > 1:
		sel = posmod(sel + step.y, items.size())
		chart.plan = sel
		Snd.play("move", -12.0)
	if step.x != 0 and page == "options":
		_turn(step.x)
	if step.x != 0 and page == "controls":
		sheet = posmod(sheet + step.x, SHEETS.size())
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
			Snd.opt.steer = ORDER[sel]
			Snd.opt.asked = 2
			m.store()
			show_title()
		"title":
			match it:
				"ISLAND WAR": show_isles()
				"THE WAR": show_sorties(-1, true)
				"FREE FIRE": show_hangar(Sorties.FREE)
				"AIR CAMPAIGN": show_sorties()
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
		"isles":
			if m.isles.plans(chart.sel).is_empty() and int(m.isles.d.sky_ours) <= 0:
				Snd.play("empty", -6.0)
			else:
				show_orders()
		"orders", "load": _order(it)
		"with": _give(it)
		"beside":
			if it == "auk" and Supply.why_no_auk(m.isles) != "":
				Snd.play("empty", -6.0)
				return
			asked["auk"] = it == "auk"
			_fly_order()
		"how":
			if it == "fly":
				_fly_order()
			else:
				m.news = Supply.command_launches(m.isles, asked.plan)
				m.store()
				show_isles(chart.sel)
		"route":
			if it == "auto":
				m.isles.d.auto_routes = true
				Supply.command_routes(m.isles)
			else:
				Supply.send(m.isles, chart.sel, -1 if it == "stay" else int(it))
			m.store()
			show_orders("send")
		"sure":
			if it == "YES, START OVER":
				m.new_isles(int(m.isles.d.no))
				show_isles()
			else:
				show_orders()
		"isle_debrief": m.title(show_isles)
		"isle_end":
			if it == "NEW WAR":
				m.new_isles(int(m.isles.d.no) + int(m.isles.d.over == "won"))
				show_isles()
			else:
				show_title()
		"hangar":
			if Ranks.locked(fleet[sel], int(m.save.pilot)) or Planes.why_not(fleet[sel], _about()) != "":
				Snd.play("empty", -4.0)
				return
			m.game.plane = fleet[sel]
			if fleet.size() > 1:                      # (one that was given to him is not his choice)
				m.save.plane = fleet[sel].id
			m.store()
			m.fly(pick)
		"wave":
			match it:
				"NEXT WAVE": m.game.siege.next()
				"JUST BOMB THE PLACE": m.game.siege.rest()
				"HEAD HOME": m.game.siege.home()
			m.pause(false)
		"pause":
			match it:
				"NEXT WAVE":
					m.game.siege.next()
					m.pause(false)
				"RESUME": m.pause(false)
				"MAP": show_map("pause")
				"RESTART": m.fly(m.game.sortie)
				"CONTROLS": show_controls("pause")
				"OPTIONS": show_options("pause")
				"LEAVE":
					if m.game.sortie == Sorties.ISLE:         # the war stands still: this day has not happened
						m.title(show_isles.bind(int(Orders.order.at)))
					else:
						m.title()
		"options":
			if it == "BACK":
				_no()
			else:
				_turn(1)
		"controls", "map": _no()
		"debrief":
			match it:
				"MISSIONS":
					m.title(_list_of.bind(int(res.sortie), true))
				"NEXT SORTIE", "NEXT MISSION":
					var to: int = res.sortie + 1
					m.title(func() -> void: show_hangar(to))
				"CONTINUE": _open("ending", ["TITLE"])
				"TRY AGAIN", "FLY IT AGAIN", "FLY AGAIN": m.fly(res.sortie)
				"SORTIES", "ALL MISSIONS":
					var at: int = res.sortie
					m.title(_list_of.bind(at, false))
				"TITLE": m.title()
		"ending": m.title()


## An order for the chosen island. Waiting needs no plane: the day goes by at once.
func _order(what: String) -> void:
	if what == GIVE_UP:
		_open("sure", ["NO, GO ON", "YES, START OVER"])
	elif what == "wait":
		var at := chart.sel
		m.news = m.next_day({"at": at, "plan": "wait"}, {})
		m.store()
		show_isles(at if m.isles.hit() < 0 else -1)
	elif what in ["build", "above"]:
		fort.open(m.isles, chart.sel)
		_open("fort", [])
	elif what == "send":
		var list: Array = Supply.ways(m.isles, chart.sel).map(func(k: int) -> String: return str(k))
		_open("route", list + ["stay", "auto"], 0)
		var now := "auto" if m.isles.d.auto_routes else ("stay" if int(m.isles.d.isles[chart.sel].route) < 0 else str(int(m.isles.d.isles[chart.sel].route)))
		sel = maxi(items.find(now), 0)
		chart.plan = sel
	elif what == "rocket":
		_open("load", Supply.CARRIES.duplicate())
	elif what == "rebuild":
		Supply.rebuild(m.isles, chart.sel)
		m.store()
		Snd.play("clunk", -4.0, 0.9)
		show_orders()
	else:
		asked = {"at": chart.sel, "plan": what, "with": []}
		if what in Supply.CARRIES and Supply.why_no_launch(m.isles, what) != "":
			Snd.play("empty", -6.0)
		elif what in Supply.CARRIES:
			_open("how", ["fly", "leave"])
		elif what == "escort" and Supply.auk_here(m.isles):
			_open("beside", ["plane", "auk"])
		elif not _show_with():
			_fly_order()


## The page where an attack gets something on the way. False: there is nothing to give, or nothing to pay it with.
func _show_with() -> bool:
	if not asked.plan in ["blind", "cut", "low"] or not m.isles.support(chart.sel).any(func(q: Array) -> bool: return q[1]):
		return false
	chart.extras = asked.with
	_open("with", ["go"] + Supply.SUPPORT.keys())
	return true


## Ticks a box on the page of what an attack is given on the way, if there are crates left for it.
func _give(what: String) -> void:
	if what == "go":
		_fly_order()
		return
	var with: Array = asked.with
	if with.has(what):
		with.erase(what)
		return
	var left := int(m.isles.d.isles[m.isles.base_for(chart.sel)].crates)
	for k: String in with + [what]:
		left -= int(Supply.SUPPORT[k].cost)
	if left < 0:
		Snd.play("empty", -6.0)
	else:
		with.append(what)


func _fly_order() -> void:
	Orders.give(m.isles, asked)
	if asked.plan in ["guns", "drill"]:               # nobody needs a plane for that
		pick = Sorties.ISLE
		m.game.plane = Planes.fleet([])[0]
		m.fly(pick)
	else:
		show_hangar(Sorties.ISLE)


func it_is_extra() -> bool:
	return Supply.SUPPORT.has(items[sel])


## Back to the list this sortie came from. (Free fire has none.)
func _list_of(which: int, top: bool) -> void:
	if which == Sorties.FREE:
		show_title()
	else:
		show_sorties(Sorties.STRIKES if top else which)


func _no() -> void:
	match page:
		"sorties":
			if m.game.state == "demo":
				show_title()
			else:
				m.title()
		"isles": show_title()
		"orders": show_isles(chart.sel)
		"sure": show_orders()
		"with", "beside": show_orders(asked.plan)
		"how": _open("load", Supply.CARRIES.duplicate(), Supply.CARRIES.find(asked.plan))
		"load": show_orders("rocket")
		"route": show_orders("send")
		"isle_debrief": m.title(show_isles)
		"isle_end": show_title()
		"hangar":
			if pick == Sorties.ISLE:
				chart.open(m.isles, m.news)
				if _show_with():                      # (with the boxes as he has ticked them)
					Snd.play("move", -10.0, 0.8)
					return
				show_orders(Orders.order.plan if not Orders.order.plan in Supply.CARRIES else "rocket")
			elif pick >= 0 and pick != Sorties.FREE:
				show_sorties(pick)
			else:
				show_title()
		"pause": m.pause(false)
		"wave":
			m.game.siege.rest()
			m.pause(false)
		"options", "controls":
			m.store()
			if back_to == "title":
				show_title()
			else:
				show_pause()
		"map":
			if back_to == "flight":
				m.pause(false)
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
		"GRAPHICS":
			Snd.opt.look = Look.ORDER[posmod(Look.ORDER.find(Look.level) + way, Look.ORDER.size())]
			m.set_look(int(Snd.opt.look))
		"RUMBLE":
			Snd.opt.rumble = not Snd.opt.rumble
			Snd.rumble(0.6, 0.6, 0.2)
		"STICK UP": Snd.opt.invert = not Snd.opt.invert
		"STEERING": Snd.opt.steer = ORDER[posmod(ORDER.find(int(Snd.opt.steer)) + way, ORDER.size())]
		"HELICOPTER": Snd.opt.heli = posmod(int(Snd.opt.heli) + way, HELI.size())
		"HELICOPTER LIFT": Snd.opt.pull = not Snd.opt.pull
		"AIM SPEED": Snd.opt.aim_speed = clampi(int(Snd.opt.aim_speed) + way, 1, 10)
		"AIM UP": Snd.opt.aim_invert = not Snd.opt.aim_invert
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
		"wave": _wave(w, h)
		"hangar": _hangar(w, h)
		"options": _options(w, h)
		"controls": _controls(w, h)
		"debrief": _debrief(w, h)
		"ending": _ending(w, h)
		"isles", "orders", "sure", "with", "route", "how", "load", "beside", "fort", "map": draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.78))      # (the rest: warmap.gd)
		"isle_debrief": _isle_debrief(w, h)
		"isle_end": _isle_end(w, h)
	if page == "hangar" and picker.look != "" and not _sails():
		pass                                          # (it says so itself)
	elif page == "hangar":
		Pix.text(self, Vector2(mid, h - 14), "%s    %s: FLY    %s: BACK" % ["< >: PLANE    UP DOWN: TOWN" if pick == Sorties.FREE else ("< >: WAY THROUGH" if at_sea() else "< >: CHOOSE"), Main.key("ok"), Main.key("no")], Pix.DIM, 1, 1)
	elif page == "isles":
		Pix.text(self, Vector2(mid, h - 11), "ARROWS: ISLAND    %s: ORDERS    %s: BACK" % [Main.key("ok"), Main.key("no")] if not Main.by_pad else "STICK: ISLAND    %s: ORDERS    %s: BACK" % [Main.key("ok"), Main.key("no")], Pix.DIM, 1, 1)
	elif page in ["orders", "sure", "with", "route", "how", "load", "beside"]:
		Pix.text(self, Vector2(mid, h - 11), "UP DOWN: CHOOSE    %s: %s    %s: BACK" % [Main.key("ok"), "TICK" if page == "with" and it_is_extra() else "DO IT", Main.key("no")], Pix.DIM, 1, 1)
	elif page == "fort":
		var how: String = {"list": "UP DOWN: CHOOSE  %s: DO IT  %s: BACK", "place": ("ARROWS" if not Main.by_pad else "STICK") + ": MOVE  %s: BUILD IT  %s: BACK", "take": "ARROWS: CHOOSE  %s: TAKE DOWN  %s: BACK", "better": "ARROWS: CHOOSE  %s: BETTER  %s: BACK", "show": "%s: NEXT SIDE  %s: BACK"}[fort.mode]
		Pix.text(self, Vector2(mid, h - 11), (how % [Main.key("ok"), Main.key("no")] if not fort.theirs else "%s: BACK" % Main.key("no")) + ("  R STICK: TILT  L2 R2: ZOOM" if Main.by_pad else "  I J K L: TILT  WHEEL: ZOOM"), Pix.DIM, 1, 1)
	elif page in ["isle_debrief", "isle_end"]:
		Pix.text(self, Vector2(mid, h - 14), "%s: SELECT" % Main.key("ok"), Pix.DIM, 1, 1)
	elif page == "ways":
		Pix.text(self, Vector2(mid, h - 14), "%s: CHOOSE" % Main.key("ok"), Pix.DIM, 1, 1)
	elif page == "map":
		Pix.text(self, Vector2(mid, h - 11), "WHITE FRAME: LAND THERE    GOLD: WHERE YOU ARE SENT", Pix.DIM, 1, 1)
	elif page == "controls":
		Pix.text(self, Vector2(mid, h - 11), "< >: %s    %s: BACK" % [SHEETS[posmod(sheet + 1, SHEETS.size())], Main.key("no")], Pix.DIM, 1, 1)
	elif page == "wave":
		Pix.text(self, Vector2(mid, h - 14), "%s: SELECT" % Main.key("ok"), Pix.DIM, 1, 1)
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


## Between two waves: what it has cost the city, and whether he wants more.
func _wave(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.42))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 46), "WAVE %d BEATEN" % int(res.wave), Pix.GOLD, 3, 1)
	Pix.text(self, Vector2(mid, 76), res.title, Pix.FIRE, 1, 1)
	Pix.text(self, Vector2(mid, 92), "%d BUILDINGS   %s TONS OF RUBBLE   SCORE %d" % [int(res.razed), thousands(res.tons), int(res.score)], Pix.PAPER, 1, 1)
	_list(Vector2(mid, 124), 1, 18)
	Pix.text(self, Vector2(mid, 186), "THE NEXT ONE IS BIGGER, AND NEVER THE SAME", Pix.DIM, 1, 1)


static func thousands(n: float) -> String:
	var s := str(int(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


func _title(w: float, h: float) -> void:
	var x := roundf(w * 0.5 - LOGO.get_width() * 0.5)
	var come := 1.0 - pow(1.0 - clampf(t * 1.5, 0.0, 1.0), 3.0)
	for i in 5:
		draw_rect(Rect2(0, h - 110 + i * 22, w, 22), Color(0.03, 0.03, 0.09, 0.12 * (i + 1)))
	draw_texture(LOGO, Vector2(roundf(x + (1.0 - come) * w), 22))
	var tall := items.size() * 14.0
	draw_rect(Rect2(roundf(w * 0.5) - 64, h - tall - 22, 128, tall + 6), Color(0.03, 0.04, 0.10, 0.55))
	_list(Vector2(roundf(w * 0.5), h - tall - 15), 1)
	if int(m.save.best) > 0:
		Pix.text(self, Vector2(w - 6, h - 12), "ENDLESS BEST %d  WAVE %d" % [int(m.save.best), int(m.save.best_wave)], Pix.GOLD, 1, 2)
	Pix.text(self, Vector2(6, h - 12), "%s: SELECT" % Main.key("ok"), Pix.DIM)
	var had := int(m.save.pilot)
	Pix.text(self, Vector2(6, h - 33), Ranks.title(had), Pix.PAPER)
	Pix.bar(self, Vector2(6, h - 23), 14, Ranks.way(had), Pix.FIRE)


## After a flight: what it brought him, at the very top. A step up blinks, and says which plane came with it.
func _rank(mid: float) -> void:
	var r: Array = res.get("rank", [])
	if r.is_empty() or t < 0.5:
		return
	var now := int(lerpf(r[0], r[1], clampf((t - 0.5) / 1.1, 0.0, 1.0)))
	var up_now := Ranks.rank(now) > Ranks.rank(r[0])
	var line := Ranks.title(now)
	if up_now:
		var with := Ranks.new_planes(r[0], r[1]).map(func(p: Dictionary) -> String: return p.name)
		line = "PROMOTED: %s" % line + (". THE %s IS YOURS" % " AND THE ".join(with) if not with.is_empty() else "")
		if not rung:
			rung = true
			Snd.play("accept", -2.0, 0.8)
	if up_now:
		Pix.text(self, Vector2(mid, 7), line, Pix.GOLD if fmod(t, 0.8) < 0.55 else Pix.PAPER, 1, 1)
		return
	Pix.text(self, Vector2(mid - 120, 7), line, Pix.PAPER)
	Pix.bar(self, Vector2(mid - 2, 8), 17, Ranks.way(now), Pix.FIRE)
	Pix.text(self, Vector2(mid + 120, 7), "+%d" % (int(r[1]) - int(r[0])), Pix.GOLD, 1, 2)


func _ways(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.70))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 16), "HOW DO YOU WANT TO FLY?", Pix.PAPER, 2, 1)
	for i in ORDER.size():
		var y := 40.0 + i * 49.0
		var on := i == sel
		var way: Array = WAYS[ORDER[i]]
		Pix.panel(self, Rect2(mid - 166, y, 332, 45), Color(Pix.FIRE, 0.92) if on else Color(0.07, 0.09, 0.15, 0.85))
		Pix.text(self, Vector2(mid - 156, y + 5), way[0], Color.WHITE if on else Pix.GOLD)
		Pix.text(self, Vector2(mid + 156, y + 5), way[1], Color.WHITE if on else Pix.PAPER, 1, 2)
		var lines: Array = way[2]
		for k in lines.size():
			Pix.text(self, Vector2(mid - 156, y + 18 + k * 11), lines[k], Color(1, 1, 1, 0.92) if on else Color(0.72, 0.76, 0.84))
	Pix.text(self, Vector2(mid, 240), "YOU CAN CHANGE THIS ANY TIME: OPTIONS, STEERING", Pix.DIM, 1, 1)


func _sorties(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.66))
	var mid := roundf(w * 0.5)
	var x := mid - 194.0
	Pix.text(self, Vector2(x, 14), "AIR CAMPAIGN" if first == 0 else "THE WAR", Pix.PAPER, 2)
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
		var when: String = {"dawn": "DAWN", "noon": "MIDDAY", "afternoon": "AFTERNOON", "sunset": "SUNSET", "storm": "STORM", "night": "NIGHT", "ash": "UNDER SMOKE", "burning": "MIDNIGHT", "dusk": "DUSK", "heat": "THE HEAT OF THE DAY",
			"polar": "A SHORT DAY", "mist": "FOG", "sand": "SANDSTORM", "monsoon": "MONSOON", "whiteout": "SNOWSTORM", "steam": "AFTER THE RAIN", "rain": "NIGHT, RAIN"}[s.day]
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
	Pix.text(self, Vector2(mid, 14), "OPTIONS", Pix.PAPER, 2, 1)
	for i in items.size():
		var y := 38.0 + i * 14.0
		var on := i == sel
		if on:
			Pix.panel(self, Rect2(mid - 112, y - 4, 224, 15), Color(Pix.FIRE, 0.92))
		if items[i] == "BACK":
			Pix.text(self, Vector2(mid, y), "BACK", Color.WHITE if on else Pix.PAPER, 1, 1)
			continue
		Pix.text(self, Vector2(mid - 104, y), items[i], Color.WHITE if on else Pix.PAPER)
		if i < 3:
			var v: float = [Snd.opt.music, Snd.opt.sound, Snd.opt.voice][i]
			Pix.bar(self, Vector2(mid + 14, y + 1), 10, v / 10.0, Color.WHITE if on else Pix.GOLD, Color(0.1, 0.11, 0.16, 0.8), Vector2(7, 5))
		elif items[i] == "AIM SPEED":
			Pix.bar(self, Vector2(mid + 14, y + 1), 10, float(Snd.opt.aim_speed) / 10.0, Color.WHITE if on else Pix.GOLD, Color(0.1, 0.11, 0.16, 0.8), Vector2(7, 5))
		else:
			var v: String = {"GRAPHICS": Look.NAMES[Look.level], "RUMBLE": "ON" if Snd.opt.rumble else "OFF", "STICK UP": "DIVES" if Snd.opt.invert else "CLIMBS", "STEERING": WAYS[int(Snd.opt.steer)][0], "HELICOPTER": HELI[int(Snd.opt.heli)][0], "HELICOPTER LIFT": "TRIGGERS" if Snd.opt.pull else "LEFT STICK",
				"RIGHT STICK": ("THE CIRCLE" if Snd.aims() else ("RUDDER" if Snd.opt.rudder else "LOOK AROUND")), "AIM UP": "LOWERS" if Snd.opt.aim_invert else "RAISES"}[items[i]]
			Pix.text(self, Vector2(mid + 104, y), v, Color.WHITE if on else Pix.GOLD, 1, 2)
	var tip: String = ""
	if items[sel] == "STEERING":
		tip = " ".join(WAYS[int(Snd.opt.steer)][2])
	elif items[sel] == "HELICOPTER":
		tip = HELI[int(Snd.opt.heli)][1]
	elif items[sel] == "HELICOPTER LIFT":
		tip = "By gamepad, for BOTH STICKS. " + ("R2 up, L2 down. R1 rockets, L1 zoom, Y missile, R3 view. L3 held: it stops." if Snd.opt.pull else "Left stick up, down. R2 rockets, L2 zoom, R1 missile. L1 held: it stops.")
	elif items[sel] == "GRAPHICS":
		tip = "NORMAL is for a Steam Deck and older PCs, MEDIUM for newer ones. HEAVY needs a big graphics card."
	elif items[sel] == "RIGHT STICK":
		tip = "For ASSISTED and FULL REAL. Press the right stick in to change it in flight."
	elif items[sel] == "STICK UP":
		tip = "What the left stick does in SIMPLE, ASSISTED and FULL REAL."
	elif items[sel] == "AIM SPEED":
		tip = "How fast the circle of AIM and the gunners' sights move, by stick and by mouse."
	elif items[sel] == "AIM UP":
		tip = "What pushing the right stick or the mouse up does to the circle and the sights."
	var lines := Pix.wrap(tip, 60)
	for i in lines.size():
		Pix.text(self, Vector2(mid, 38.0 + items.size() * 14.0 + 5.0 + i * 10.0), lines[i], Color(0.72, 0.76, 0.84), 1, 1)


func _hangar(w: float, h: float) -> void:
	var p: Dictionary = fleet[sel]
	var mid := roundf(w * 0.5)
	if _sails():
		_way_through(w, h, p, mid)
		return
	if picker.draws(w, h):
		return
	draw_rect(Rect2(0, 0, w, 30), Color(0.03, 0.04, 0.09, 0.62))
	Pix.text(self, Vector2(mid, 9), "CHOOSE YOUR PLANE" if fleet.size() > 1 else "YOUR PLANE FOR THIS ONE", Pix.PAPER, 1, 1)
	if pick == Sorties.FREE:
		var town: String = Sorties.PLACES[Sorties.place].town_name
		Pix.text(self, Vector2(mid, 19), town, Pix.FIRE, 1, 1)
		for s: float in [-1.0, 1.0]:                  # up on its left, down on its right
			var tx := mid + s * (Pix.wide(town) * 0.5 + 12.0)
			for i in 4:
				draw_rect(Rect2(tx - i, 21.0 + i if s < 0.0 else 24.0 - i, i * 2 + 1, 1), Pix.GOLD)
	else:
		Pix.text(self, Vector2(mid, 19), _about().get("name", "ENDLESS") + (": " + Isles.PLANS[Orders.order.plan].name if pick == Sorties.ISLE else ""), Pix.FIRE, 1, 1)
	for i in items.size():                            # one dot for each
		draw_rect(Rect2(mid - items.size() * 5 + i * 10 + 2, 34, 6, 3), Pix.FIRE if i == sel else Color(0.75, 0.80, 0.88, 0.5))
	var y := h - 121.0
	draw_rect(Rect2(0, y - 6, w, h - y + 6), Color(0.03, 0.04, 0.09, 0.70))
	draw_rect(Rect2(0, y - 6, w, 1), Color(Pix.FIRE, 0.9))
	var x := maxf(mid - 205.0, 8.0)
	Pix.text(self, Vector2(x, y), p.name, Pix.PAPER, 2)
	Pix.text(self, Vector2(x + Pix.wide(p.name, 2) + 8, y + 8), p.role, Pix.FIRE)
	var lines := Pix.wrap(p.text, 33)
	var low := maxf(60.0, 27.0 + lines.size() * 11.0)      # the numbers stand below the words, however many there are
	var about := _about()
	var best: String = about.get("best", "")
	if Ranks.locked(p, int(m.save.pilot)):
		var need := "YOURS AS %s: %d POINTS TO GO" % [Ranks.LIST[int(p.earn)][0], int(Ranks.LIST[int(p.earn)][1]) - int(m.save.pilot)]
		Pix.panel(self, Rect2(mid - Pix.wide(need) * 0.5 - 8, 46, Pix.wide(need) + 16, 17), Color(0.05, 0.06, 0.11, 0.90))
		Pix.text(self, Vector2(mid, 51), need, Pix.GOLD, 1, 1)
	var no := Planes.why_not(p, about)
	if no != "":
		Pix.panel(self, Rect2(mid - Pix.wide(no) * 0.5 - 8, 46, Pix.wide(no) + 16, 17), Color(0.05, 0.06, 0.11, 0.90))
		Pix.text(self, Vector2(mid, 51), no, Pix.GOLD, 1, 1)
	if best != "" and best == p.id:
		Pix.text(self, Vector2(x, y + low + 22), "BEST FOR THIS SORTIE", Pix.GREEN)
	elif best != "" and Planes.bombs(p) < 6 and not p.has("gunship") and not p.has("rotors") and not p.has("commands") and not p.has("sea") and pick != Sorties.FREE:
		Pix.text(self, Vector2(x, y + low + 22), "%d BOMBS. LAND AT %s FOR MORE" % [Planes.bombs(p), Sorties.home_name(about.get("home", "field"))], Pix.GOLD)
	elif best != "" and pick == Sorties.ISLE:
		Pix.text(self, Vector2(x, y + low + 22), "COMMAND SUGGESTS %s" % Planes.find(best).name, Pix.DIM)
	elif pick >= 0 and p.gun.has("none") and not p.has("crew") and not p.has("commands") and not p.has("rocket") and not p.has("trident") and not p.has("shuttle") and not p.has("sea") and best == "" and pick != Sorties.FREE:
		Pix.text(self, Vector2(x, y + low + 22), "NO GUN, AND THIS ONE IS A DOGFIGHT", Pix.GOLD)
	for i in lines.size():
		Pix.text(self, Vector2(x, y + 24 + i * 11), lines[i], Color(0.82, 0.85, 0.92))
	var limits: Array = p.flaps                       # how fast is too fast for what (km/h)
	var steps := []
	for i in 3:
		if int(limits[i]) > 0 and not p.get("jump", false):
			steps.append("%d" % int(limits[i]))
	var own := "76 M TALL, 27 ENGINES" if p.has("trident") else ("WHEELS %d" % int(p.wheels) if p.has("shuttle") else ("IT LIVES ON THE WATER" if p.has("sea") else ""))
	Pix.text(self, Vector2(x, y + low), own if own != "" else "ROTORS 0/30/60/90   WHEELS %d" % int(p.wheels) if p.has("pods") else "HOVERS UP TO %d M" % (int(_ceiling(p) / 100.0) * 100) if p.has("rotors") else "FLAPS %s   WHEELS %s" % ["/".join(steps), str(int(p.wheels)) if not p.has("fixed") else "OUT"] if not steps.is_empty() else "NOZZLES 0/30/60/90   WHEELS %d" % int(p.wheels), Pix.DIM)
	Pix.text(self, Vector2(x, y + low + 10), "MAX %d KM/H   %.0f G" % [int(p.vne), p.gmax], Pix.DIM)
	var bx0 := mid + 22.0                             # what hangs under it
	var parts := []
	for k: String in p.load:
		parts.append([k, int(p.load[k])])
	if p.has("gunship"):
		Pix.text(self, Vector2(bx0, y + 74.0), "25 MM   40 MM   105 MM", Pix.GOLD)
	elif p.has("rocket"):
		Pix.text(self, Vector2(bx0, y + 74.0), "4 CHAMBERS, %d S OF FUEL" % int(p.burn_s), Pix.GOLD)
	elif p.has("trident"):
		Pix.text(self, Vector2(bx0, y), "1. LAUNCH, KEEP THE NOSE STEADY", Pix.GOLD)
		Pix.text(self, Vector2(bx0, y + 12.0), "2. DROP THE SIDE BOOSTERS", Pix.GOLD)
		Pix.text(self, Vector2(bx0, y + 24.0), "3. LAND THE RIGHT ONE", Pix.GOLD)
	elif p.has("shuttle"):
		for i in 4:
			Pix.text(self, Vector2(bx0, y + i * 12.0), ["1. UP ON TOP OF TRIDENT", "2. LEAVE A SATELLITE UP THERE", "3. BRAKE AT THE RIGHT MOMENT", "4. LAND WITHOUT AN ENGINE"][i], Pix.GOLD)
	elif p.has("card"):                              # (what only this one can do, in one line: planes.gd)
		Pix.text(self, Vector2(bx0, y + 94.0), p.card, Pix.GREEN)
	elif p.has("stealth"):
		Pix.text(self, Vector2(bx0, y + 94.0), "THEY SEE %d%% OF IT" % int(roundf(float(p.stealth) * 100.0)), Pix.GREEN)
	elif p.has("crew"):
		Pix.text(self, Vector2(bx0, y + 94.0), {"cobra": "SEATS: PILOT, GUNNER", "heron": "SEATS: PILOT, BOTH DOORS", "osprey": "SEATS: PILOT, BELLY, TAIL"}[p.id], Pix.DIM)
	elif p.has("seats"):
		Pix.text(self, Vector2(bx0, y + 94.0), "TWO SEATS: PILOT, TAIL GUNNER" if (p.seats as Array).size() == 1 else "SEATS: PILOT, TAIL, TOP, BELLY", Pix.DIM)
	for i in parts.size():
		var col: Color = Bomb.KINDS[parts[i][0]].col
		var at := Vector2(bx0 + (i % 3) * 62.0, y + 74.0 + (i / 3) * 10.0)
		Pix.text(self, at, "%d %s" % [parts[i][1], Bomb.KINDS[parts[i][0]].one], col)
	var bars := Planes.bars(p) if not p.has("trident") and not p.has("shuttle") else []
	var bx := bx0
	for i in bars.size():
		var by := y - 3.0 + i * 9.0
		Pix.text(self, Vector2(bx, by), bars[i][0], Pix.DIM)
		Pix.bar(self, Vector2(bx + 54, by + 1), 20, (clampf(bars[i][1], 0.03, 1.0) if bars[i][0] != "GUN" or not p.gun.has("none") or p.has("crew") else 0.0) * clampf(t * 3.0, 0.0, 1.0), Pix.GOLD)
	for s: float in [-1.0, 1.0] if fleet.size() > 1 else []:              # arrows at the sides
		var ax := mid + s * (mid - 14.0)
		for i in 7:
			draw_rect(Rect2(ax - s * i * 1.0, h * 0.44 - i, 1, i * 2 + 1), Color(1, 1, 1, 0.8))


## As high as a helicopter can stand still in the air: up there full pitch just carries it.
static func _ceiling(p: Dictionary) -> float:
	return 8500.0 / 0.95 * log(float(p.rotors.lift))


## The battleship before she puts to sea: which of the three ways, what the weather is like there today, and who has been seen.
func _way_through(w: float, h: float, p: Dictionary, mid: float) -> void:
	var l: Dictionary = SeaFight.LANES[SeaFight.plan.lane]
	draw_rect(Rect2(0, 0, w, 30), Color(0.03, 0.04, 0.09, 0.62))
	Pix.text(self, Vector2(mid, 9), "CHOOSE THE WAY THROUGH" if at_sea() else str(Orders.data.name), Pix.PAPER, 1, 1)
	Pix.text(self, Vector2(mid, 19), l.name, Pix.FIRE, 1, 1)
	for i in 3 if at_sea() else 0:
		draw_rect(Rect2(mid - 15 + i * 10 + 2, 34, 6, 3), Pix.FIRE if SeaFight.ORDER[i] == SeaFight.plan.lane else Color(0.75, 0.80, 0.88, 0.5))
	var y := h - 121.0
	draw_rect(Rect2(0, y - 6, w, h - y + 6), Color(0.03, 0.04, 0.09, 0.70))
	draw_rect(Rect2(0, y - 6, w, 1), Color(Pix.FIRE, 0.9))
	var x := maxf(mid - 205.0, 8.0)
	Pix.text(self, Vector2(x, y), p.name, Pix.PAPER, 2)
	Pix.text(self, Vector2(x, y + 20), p.role, Pix.FIRE)
	var lines := Pix.wrap(p.text, 33)
	for i in lines.size():
		Pix.text(self, Vector2(x, y + 33 + i * 11), lines[i], Color(0.82, 0.85, 0.92))
	Pix.text(self, Vector2(x, y + 82), "278 M   34 KNOTS   9 BIG GUNS", Pix.DIM)
	Pix.text(self, Vector2(x, y + 92), "10 SMALLER ONES   32 FOR FLAK", Pix.DIM)
	var bx := mid + 12.0
	Pix.text(self, Vector2(bx, y), l.name, Pix.GOLD)
	lines = Pix.wrap(l.text, 32)
	for i in lines.size():
		Pix.text(self, Vector2(bx, y + 12 + i * 10), lines[i], Color(0.82, 0.85, 0.92))
	Pix.text(self, Vector2(bx, y + 46), "TODAY", Pix.DIM)
	Pix.text(self, Vector2(bx + 46, y + 46), SeaFight.plan.sky[3], Pix.PAPER)
	Pix.text(self, Vector2(bx, y + 58), "SEEN", Pix.DIM)
	var seen := []                                    # what has been reported: most of it, never all
	for k: String in (SeaFight.plan.deck as Array).slice(0, 4):
		if not SeaFight.WHAT[k] in seen:
			seen.append(SeaFight.WHAT[k])
	for i in seen.size():
		Pix.text(self, Vector2(bx + 46, y + 58 + i * 10), seen[i], Pix.PAPER)
	Pix.text(self, Vector2(bx + 46, y + 58 + seen.size() * 10), "AND SOMETHING BIG" if at_sea() or m.isles.d.big else "BEHEMOTH IS GONE", Pix.RED if at_sea() or m.isles.d.big else Pix.GREEN)
	if not at_sea():
		return
	for s: float in [-1.0, 1.0]:
		var ax := mid + s * (mid - 14.0)
		for i in 7:
			draw_rect(Rect2(ax - s * i * 1.0, h * 0.44 - i, 1, i * 2 + 1), Color(1, 1, 1, 0.8))


## Everything this page says: [what the button is called, what it does].
func sheet_rows() -> Array:
	var was := [Snd.bladed, Main.hovering, Main.above]
	Snd.bladed = sheet == 3                           # (only that page is about helicopters, wherever he is sitting now)
	Main.hovering = false
	Main.above = false
	var out := _sheet().map(func(r: Array) -> Array: return [Main.key(r[0]), r[1]])
	Snd.bladed = was[0]
	Main.hovering = was[1]
	Main.above = was[2]
	return out


func _sheet() -> Array:
	var flying := [["aim", "The circle: the jet flies to it"], ["bank", "Roll by hand"], ["boost", "More engine. It stays there. Hold it up: afterburner"], ["less", "Less engine"], ["brake", "Air brake. On the ground: wheel brakes"],
		["flap_down", "Flaps down a step: combat, take-off, landing"], ["flap_up", "Flaps up a step. Jump jet: these are HOVER and FLY"], ["gear", "Wheels. Rolling after a landing: brake parachute"], ["zoom", "Zoom in, for a careful shot"],
		["head", "Look around. After a drop: bomb camera"], ["view", "The next view. Hold it: binoculars, to look far away"], ["map", "The big map: where the airfields are"], ["seat", "Change seats: a bomber's gunners, the gunship's"], ["pause", "Pause"]] if Snd.aims() else [["steer", "Roll left and right. Roll, then pull, to turn"], ["boost", "More engine. It stays there. Past 100%: afterburner"],
		["less", "Less. Keep holding: air brake. On the ground: brakes"], ["flap_down", "Flaps down a step: combat, take-off, landing"], ["flap_up", "Flaps up a step. Jump jet: these are HOVER and FLY"],
		["gear", "Wheels. Rolling after a landing: brake parachute"], ["rudder", "Rudder. R3 changes the right stick over"],
		["head", "Look around"], ["view", "The next view. Hold it: binoculars, to look far away"], ["map", "The big map: where the airfields are"], ["seat", "Change seats: a bomber's gunners, the gunship's"], ["pause", "Pause"]]
	if not Main.by_pad:
		if Snd.aims():
			flying.insert(8, ["rudder", "Rudder"])
			flying[0][1] = "The circle: the jet flies to it. W S: pull by hand"
		else:
			flying[6][1] = "Rudder"
			flying.insert(3, ["brake", "Air brake"])
	var guns := [["aim", "Aim: tail, top and belly guns, the gunship's sight"], ["fire", "Fire"], ["zoom", "Zoom in"], ["guns", "Gunship: 25, 40 or 105 millimeters"], ["view", "Gunship: thermal picture or plain"], ["steer", "The plane flies itself. This nudges it"], ["roll", "Flares"],
		["seat", "Back to the pilot's seat"], ["look", "Hold: go with a bomb, a shell, a missile, a rocket"], ["steer" if Main.by_pad else "aim", "Then: look round it"], ["zoom", "Then: nearer. %s: further" % Main.key("fire")] if Main.by_pad else ["steer", "Then: nearer and further"], ["flaps", "Zoomed in at a gun, or binoculars: closer, further"]]
	var fighting := [["fire", "Gun. Let it cool or it jams"], ["rocket", "Missile, or drop a bomb"], ["swap", "Next weapon: missiles, then each kind of bomb"], ["swap_back", "The one before"], ["next", "Pick what you point at. Again: the next. Hold: none"],
		["roll", "Barrel roll, or flares. Throws off missiles"], ["look", "Hold: go with the last shot. Or look at the target"],
		["rocket", "X-1B: let go of the bomber. Then light a chamber"], ["boost", "X-1B: one more chamber"], ["less", "X-1B: one chamber less"],
		["rocket", "Trident: light it, drop boosters. Hold: landing engine"]]
	if Snd.easy():
		flying[0][1] = "Steer. The jet banks and pulls by itself"
		flying[1][1] = "Hold: engine. All the way: afterburner"
		flying[2][1] = "Air brake. On the ground: wheel brakes"
	var ship := [["steer", "The wheel. Up and down: faster, slower"], ["seat", "To the big guns, flak, bridge. In the jet: land"], ["aim", "Look round, aim"],
		["fire", "Every big gun that is loaded. Flak: hold"], ["rocket", "One barrel, to find the range"], ["zoom", "Zoom in. Then %s: closer, further" % Main.key("flaps")], ["look", "Hold: follow the shell"], ["next", "The next ship as a target"],
		["flap_up", "Smoke"], ["flap_down", "The damage party: fires, pumps or guns first"], ["swap_back", "The convoy turns away, and back. Or: the left choice"], ["swap", "Take the jump jet. Or: the right choice"]]
	var tricks := [["seat", "SWALLOW: the flip. Hold: look back longer"], ["seat", "MAGPIE: jam, and stop. Hold: turn a missile round"], ["seat", "GOSHAWK: drones, attack. Again: back. Hold: draw fire"],
		["seat", "OWL: a fighter goes for it. Hold: protect me"], ["seat", "PUFFIN, in the air: its five guns, one by one"], ["seat", "PUFFIN, on the ground or afloat: the other load"], ["rocket", "PUFFIN, CORMORANT: torpedo in hand. Again: drop it"],
		["rocket", "STORK: slow down, then ten men jump, or a crate"], ["brake", "KITE: dive. The bomb falls where the nose points"], ["seat", "KITE: the gunner behind you"], ["rocket", "X-37B: light it, drop, let go. Hold: brake"], ["seat", "X-37B: open the bay, close it"],
		["roll", "X-37B, in orbit: time runs faster, and back"]]
	return [flying, fighting, guns, _hovering(), ship, tricks][sheet]


func _controls(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.78))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 8), "CONTROLS", Pix.PAPER, 2, 1)
	var rows := sheet_rows()
	Pix.text(self, Vector2(mid, 28), SHEETS[sheet], Pix.FIRE, 1, 1)
	for i in rows.size():
		var y := 43.0 + i * (16.0 if rows.size() < 13 else (15.0 if rows.size() < 14 else 14.0))
		var label: String = rows[i][0]
		var wide := maxf(Pix.wide(label) + 10.0, 24.0)
		Pix.panel(self, Rect2(mid - 120 - wide, y - 4, wide, 14), Color(0.16, 0.18, 0.26))
		Pix.text(self, Vector2(mid - 120 - wide * 0.5, y), label, Pix.GOLD, 1, 1)
		Pix.text(self, Vector2(mid - 112, y), rows[i][1])


## What the same buttons do in something with rotors.
func _hovering() -> Array:
	var out := []
	if Snd.both():
		var helps := int(Snd.opt.heli) == 1
		return [["power", "Up, down. Let go: it keeps its height" if helps else "Up, down. Let go: it just carries itself"], ["rudder", "The tail: the nose swings, and it flies on"],
			["steer", "Away: nose down, forward. Lean. " + ("Let go: level" if helps else "It stays so")], ["brake", "Hold: it stops by itself, and stands there"],
			["fire", "Rockets, where the ring is. Hold it: more"], ["rocket", "Guided missile"], ["zoom", "Zoom in. Tail, nose and lean get gentler"], ["next", "Pick a target. The gunners take it first"],
			["swap", "Tell the gunners: hold fire, fire at will"], ["seat", "Take a gun yourself. L3: back to the pilot"], ["swap_back", "Flares, like A"], ["head", "Look around"],
			["flap_down", "OSPREY, jump jet: HOVER, and these sticks work there"], ["flap_up", "OSPREY, jump jet: FLY, and it is a plane again"]]
	if Snd.easy():
		out = [["steer", "Turn it, up and down"], ["boost", "How fast. Let go: it stops and stands in the air"]]
	elif Snd.aims():
		out = [["aim", "It turns to the circle. Circle low: forward"], ["boost", "Up. Let go: it keeps its height"], ["less", "Down"], ["bank", "Sideways" if Main.by_pad else "Sideways. W S: how fast"],
			["zoom", "Zoom in: it stays where it is, or keeps its speed"]]
	else:
		out = [["dive", "Nose down: forward"], ["climb", "Nose up: slower, then backwards"], ["bank", "Lean sideways"], ["boost", "Up: more lift from the blades"], ["less", "Down. Let go: it keeps its height" if not Snd.full() else "Down: less lift. The lever stays"],
			["rudder" if not Main.by_pad else "aim", "The pedals: turn the nose"]]
	if Snd.easy() or Snd.aims() or not Snd.full() and not Main.by_pad:      # (on a pad, and in full real, it stops by pulling its nose up)
		out.append(["brake", "Stop" if not Snd.easy() else "Stop. Held on: slowly back"])
	out.append_array([["fire", "Rockets, where the ring is. Hold it: more"], ["rocket", "Guided missile"], ["next", "Pick a target. The gunners take it first"],
		["swap", "Tell the gunners: hold fire, fire at will"], ["seat", "Take a gun yourself: under the nose, at a door"], ["flap_down", "OSPREY, jump jet: HOVER. Full real: a step down"],
		["flap_up", "OSPREY, jump jet: FLY. Full real: a step back"]])
	return out


func _debrief(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.60))
	var mid := roundf(w * 0.5)
	var endless: bool = res.sortie < 0
	var won: bool = res.won
	_rank(mid)
	Pix.text(self, Vector2(mid, 24), "SORTIE COMPLETE" if won else ("SHOT DOWN" if endless else "SORTIE FAILED"), Pix.PAPER if won else Pix.RED, 2, 1)
	Pix.text(self, Vector2(mid, 45), "WAVE %d" % int(res.wave) if endless else Sorties.LIST[res.sortie].name, Pix.FIRE, 1, 1)
	var war: bool = int(res.get("razed", 0)) + int(res.get("broken", 0)) > 0 and (res.get("ship", []) as Array).is_empty()
	var list := _wrecked(res.get("wrecked", {}))      # what it was that came down
	Pix.panel(self, Rect2(mid - 120, 60, 240, 100 + (list.size() * 10 + 6 if war and not list.is_empty() else 0)), Color(0.05, 0.06, 0.11, 0.88))
	var long := "%d:%02d" % [int(res.time) / 60, int(res.time) % 60]
	var ruins := [["BUILDINGS DESTROYED", str(int(res.get("razed", 0)))], ["MACHINES DESTROYED", str(int(res.kills))], ["TIME", long], ["RUBBLE", "%s TONS" % thousands(res.get("tons", 0.0))], ["SCORE", str(int(res.score))]]
	if int(res.get("waves", 0)) > 0:
		ruins[2] = ["WAVES BEATEN", str(int(res.waves))]
	var rows := ruins if war else [["SHOT DOWN", str(int(res.kills))], ["ACCURACY", "%d%%" % int(res.accuracy * 100.0)], ["TIME", long], ["JETS LOST", str(int(res.jets_lost))] if int(res.get("bombs_out", 0)) == 0 else ["BOMBS ON TARGET", "%d OF %d" % [int(res.bombs_in), int(res.bombs_out)]], ["SCORE", str(int(res.score))]]
	if not (res.get("rocket", []) as Array).is_empty():
		var x: Array = res.rocket
		rows = [["HIGHEST POINT", "%.1f KM" % (x[0] / 1000.0)], ["TOP SPEED", "%d KM/H" % int(x[1] * 3.6)], ["HOTTEST SKIN", "%d C" % int(x[2])], ["TIME", long], ["SCORE", str(int(res.score))]]
	if not (res.get("booster", []) as Array).is_empty():
		var x: Array = res.booster
		rows = [["HIGHEST POINT", "%.0f KM" % (x[0] / 1000.0)], ["TOUCHDOWN", "%.1f M/S" % x[1]], ["FROM THE MIDDLE", "%.1f M" % x[2]], ["TIME", long], ["SCORE", str(int(res.score))]]
	if not (res.get("shuttle", []) as Array).is_empty():
		var x: Array = res.shuttle
		rows = [["ROUND THE EARTH", "ONCE" if x[0] < 2 else "%d TIMES" % x[0]], ["HOTTEST SKIN", "%d C" % int(x[1])], ["TOUCHDOWN", "%.1f M/S" % x[2] if won else "-"], ["TIME", long], ["SCORE", str(int(res.score))]]
	if not (res.get("ship", []) as Array).is_empty():
		var x: Array = res.ship
		rows = [["TRANSPORTS", "%d OF %d" % [x[0], x[1]]], ["GREAT AUK", "HULL %d%%" % roundi(x[2]) if x[2] > 0.0 else "SUNK"], ["BEHEMOTH", {"sunk": "SUNK", "away": "GOT AWAY"}.get(x[5], "NOT SEEN")], ["BIG GUNS", "%d HITS OF %d" % [x[3], x[4]]], ["SCORE", str(int(res.score))]]
	for i in rows.size():
		if t < 0.25 + i * 0.16:
			break
		Pix.text(self, Vector2(mid - 108, 70 + i * 17), rows[i][0], Pix.DIM)
		Pix.text(self, Vector2(mid + (108.0 if not won else 40.0), 70 + i * 17), rows[i][1], Pix.PAPER if i < 4 else Pix.GOLD, 1, 2)
	if war and t > 1.0:
		for i in list.size():
			Pix.text(self, Vector2(mid, 160 + i * 10), list[i], Color(0.82, 0.85, 0.92), 1, 1)
	if won and t > 1.2:
		var gr: String = res.grade
		var pop := int(maxf(6.0, 12.0 - (t - 1.2) * 30.0))
		Pix.text(self, Vector2(mid + 84, 108 - pop * 4.5), gr, {"S": Pix.GOLD, "A": Pix.GREEN, "B": Pix.BLUE}.get(gr, Pix.DIM), pop, 1)
	if endless and res.get("record", false) and t > 1.0:
		Pix.text(self, Vector2(mid, 165), "A NEW BEST", Pix.GOLD, 1, 1)
	_list(Vector2(mid, 182 + (minf(list.size() * 10.0, h - 252.0) if war else 0.0)), 1, 16)


## "3 TOWERS  12 HOUSES  1 BRIDGE", in lines, the most first.
func _wrecked(what: Dictionary) -> Array:
	var all := what.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return int(what[a]) > int(what[b]))
	var out := []
	var line := ""
	for k: String in all:
		var one := "%d %s%s" % [int(what[k]), k, "S" if int(what[k]) > 1 and not k.ends_with("S") and not k.ends_with("Y") and not k.ends_with("H") else ("ES" if int(what[k]) > 1 and k.ends_with("H") else "")]
		if Pix.wide(line + "   " + one) > 226.0:
			out.append(line)
			line = ""
			if out.size() == 3:
				break
		line += ("   " if line != "" else "") + one
	if line != "" and out.size() < 3:
		out.append(line)
	return out


## A day of the island war: what it changed, and how he flew.
func _isle_debrief(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.09, 0.66))
	var mid := roundf(w * 0.5)
	var told: Array = res.get("news", [])
	var y := 22.0
	_rank(mid)
	if not told.is_empty():
		for l in Pix.wrap(told[0][0], 32):
			Pix.text(self, Vector2(mid, y), l, WarMap.shade(told[0][1]), 2, 1)
			y += 20.0
	y += 4.0
	for i in range(1, told.size()):
		if t > 0.3 + i * 0.25:
			Pix.text(self, Vector2(mid, y), told[i][0], WarMap.shade(told[i][1]), 1, 1)
		y += 12.0
	y = maxf(y + 6.0, 84.0)
	var isle: Dictionary = res.get("isle", {})
	var rows := [["TIME", "%d:%02d" % [int(res.time) / 60, int(res.time) % 60]], ["DESTROYED", str(int(res.kills))], ["JETS LOST", str(int(res.jets_lost))]]
	if int(isle.get("of", 0)) > 0 and Orders.order.get("plan", "") in ["blind", "cut", "low"]:
		rows.append(["SHIPS ASHORE", "%d OF %d" % [int(isle.get("ships", 0)), int(isle.of)]])
	elif isle.has("men"):                             # (taken from the air: kit_stork.gd)
		rows.append(["AT THE RUNWAY", "%d MEN" % int(isle.men)])
	rows.append(["SCORE", str(int(res.score))])
	Pix.panel(self, Rect2(mid - 120, y, 240, rows.size() * 16.0 + 12.0), Color(0.05, 0.06, 0.11, 0.88))
	for i in rows.size():
		if t > 0.4 + i * 0.16:
			Pix.text(self, Vector2(mid - 108, y + 8 + i * 16), rows[i][0], Pix.DIM)
			Pix.text(self, Vector2(mid + (108.0 if not res.won else 40.0), y + 8 + i * 16), rows[i][1], Pix.PAPER if i < rows.size() - 1 else Pix.GOLD, 1, 2)
	if res.won and t > 1.3:
		var gr: String = res.grade
		var pop := int(maxf(6.0, 12.0 - (t - 1.3) * 30.0))
		Pix.text(self, Vector2(mid + 84, y + rows.size() * 8.0 + 6.0 - pop * 4.5), gr, {"S": Pix.GOLD, "A": Pix.GREEN, "B": Pix.BLUE}.get(gr, Pix.DIM), pop, 1)
	y += rows.size() * 16.0 + 22.0
	Pix.text(self, Vector2(mid, y), "%d OURS, %d THEIRS" % [m.isles.count(Isles.OURS), m.isles.count(Isles.THEIRS)], Pix.PAPER, 1, 1)
	_list(Vector2(mid, minf(y + 18.0, h - 32.0)), 1)


## The island war is over, one way or the other.
func _isle_end(w: float, h: float) -> void:
	var d: Dictionary = m.isles.d
	var won: bool = d.over == "won"
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.03, 0.08, clampf(t * 0.8, 0.0, 0.70)))
	var mid := roundf(w * 0.5)
	Pix.text(self, Vector2(mid, 34), "THE ISLANDS ARE FREE" if won else "THE WAR IS LOST", Pix.GOLD if won else Pix.RED, 3 if w > 400.0 else 2, 1)
	var lines := Pix.wrap("No enemy flag anywhere, from one end of the map to the other. The engineers have painted your name on every runway." if won
		else "There is no runway left to land on. The last ferry took everybody to the mainland. They are already asking when we go back.", 52)
	for i in lines.size():
		Pix.text(self, Vector2(mid, 68 + i * 11), lines[i], Color(Pix.PAPER, clampf(t * 1.2 - 0.6 - i * 0.4, 0.0, 1.0)), 1, 1)
	var rows := [["DAYS", int(d.day) - 1], ["FLIGHTS", int(d.flown)], ["ISLANDS TAKEN", int(d.taken)], ["ATTACKS HELD", int(d.held)], ["ISLANDS LOST", int(d.lost)]]
	Pix.panel(self, Rect2(mid - 90, 108, 180, 90), Color(0.05, 0.06, 0.11, 0.88))
	for i in rows.size():
		if t > 0.8 + i * 0.2:
			Pix.text(self, Vector2(mid - 78, 117 + i * 16), rows[i][0], Pix.DIM)
			Pix.text(self, Vector2(mid + 78, 117 + i * 16), str(rows[i][1]), Pix.PAPER, 1, 2)
	_list(Vector2(mid, 212), 1, 16)


func _ending(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.03, 0.08, clampf(t * 0.4, 0.0, 0.82)))
	var lines := Pix.wrap(Sorties.ENDING, 46)
	for i in lines.size():
		var a := clampf(t * 0.8 - 0.6 - i * 0.45, 0.0, 1.0)
		Pix.text(self, Vector2(roundf(w * 0.5), 60 + i * 13), lines[i], Color(Pix.PAPER, a), 1, 1)
	if t > 7.0:
		draw_texture(LOGO, Vector2(roundf(w * 0.5 - LOGO.get_width() * 0.5), h - 88), Color(1, 1, 1, clampf(t - 7.0, 0, 1)))
