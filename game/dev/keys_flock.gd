extends "res://dev/keys_rotors.gd"
## The part of the control test (keys.gd) about the ten planes with something of their own (kit.gd): --part flock, or --part flock --only cormorant,kite.
## Each has a file of its own beside this one, flock_NAME.gd, with a function run(k): k is this test (k.tap, k.check, k.wait, k._take, k.m.game ...).


func _flock() -> void:
	var only: PackedStringArray = Main.args[Main.args.find("--only") + 1].split(",") if Main.args.has("--only") else PackedStringArray()
	for id: String in Planes.SHOW:
		var path := "res://dev/flock_%s.gd" % id
		if not ResourceLoader.exists(path) or (not only.is_empty() and not id in only):
			continue
		print("AB ---- %s" % id)
		await (load(path) as GDScript).new().run(self)


## Damage by parts: --part wounds (keys_wounds.gd).
func _wounds() -> void:
	await (load("res://dev/keys_wounds.gd") as GDScript).new().run(self)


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


func war_of(id: String) -> int:
	var n := 0
	while Sorties.LIST[n].id != id:
		n += 1
	return n


## The page where a plane is picked (picker.gd): --part board.
func _board() -> void:
	var s := m.screens
	if m.game.state != "demo":                       # (out of the last flight, the way he leaves one)
		m.title()
		await wait(1.6)
	s.show_hangar(0)
	await wait(1.0)
	var here := s.fleet.map(func(p: Dictionary) -> String: return p.id)
	check("%d planes to choose from, each on one shelf" % here.size(), here.size() == 40 and s.picker.rows.reduce(func(n: int, r: Array) -> int: return n + (r[1] as Array).size(), 0) == here.size())
	var img := Album.sheet.get_image() if Album.sheet else null
	var empty := []
	for id: String in here:
		var seen := 0
		var at: Rect2 = Album.place.get(id, Rect2())
		for y in Album.H if img and at.has_area() else 0:
			for x in Album.W:
				seen += int(img.get_pixel(int(at.position.x) + x, int(at.position.y) + y).a > 0.5)
		if seen < 60:
			empty.append("%s %d" % [id, seen])
	check("a small picture of every one of them, in %d ms (%s)" % [Album.took, ", ".join(empty)], Album.took < 1500 and (empty.is_empty() or DisplayServer.get_name() == "headless"))
	await shot("board")
	var met := {}
	for i in here.size():
		met[m.game.plane.id] = true
		await tap("right")
	check("right goes through all of them, and round", met.size() == here.size())
	s.sel = 0
	m.game.show_plane(here[0])
	await wait(0.2)
	var col := []
	for i in s.picker.rows.size():
		col.append(s.sel)
		await tap("down")
	check("down goes from shelf to shelf, and round", s.sel == 0 and col == s.picker.rows.map(func(r: Array) -> int: return r[1][0]))
	await tap("up")
	check("up the other way", s.sel == col.back())
	for i in here.size():
		if m.game.plane.id == "goshawk":
			break
		await tap("right")
	await wait(0.6)
	await tap("next")
	check("how to use GOSHAWK, on a button", s.picker.how and m.game.plane.id == "goshawk" and s.page == "hangar")
	await wait(0.4)
	await shot("board_how")
	await tap("next")
	check("and back to its numbers", not s.picker.how)
	s.sel = 0
	m.game.show_plane(here[0])
	await tap("next")
	var raw := Planes.LIST.filter(func(q: Dictionary) -> bool: return (q.get("how", []) as Array).any(func(l: Array) -> bool: return "{" in s.picker._with_keys(str(l[0]) + str(l[1])))).map(func(q: Dictionary) -> String: return q.id)
	check("how to use them: every button has its name %s" % str(raw), raw.is_empty())
	check("MERLIN: what its flaps and wheels stand", s.picker.how and "590, 370, 285 mph" in s.picker._limits(s.fleet[0])[0][1] and "340 mph" in s.picker._limits(s.fleet[0])[1][1])
	await wait(0.5)
	await shot("board_details")
	var bad_ones := []                                # (nothing may run out of its page: at most nine short lines)
	for q: Dictionary in s.fleet:
		for l: Array in s.picker._limits(q):
			if "  " in l[1] or l[1].strip_edges() == "" or "%" in l[1]:
				bad_ones.append(q.id)
	var over := []
	for mission: int in [0, 5, war_of("harbor"), war_of("streets"), Sorties.FREE, -1]:      # (what stands in the way or for it takes lines, too)
		s.show_hangar(mission)
		await m.get_tree().process_frame
		for i in s.fleet.size():
			for side in 2:
				s.sel = i
				s.picker.how = side == 1
				await m.get_tree().process_frame
				await m.get_tree().process_frame
				if s.picker.low > s.size.y - 14.0 or s.picker.low < s.size.y - 160.0:
					over.append("%s %d" % [s.fleet[i].id, int(s.picker.low - s.size.y + 14.0)])
	s.picker.how = true
	s.sel = 0
	check("nobody's words run into the last line (%s)" % ", ".join(over), over.is_empty() or s.size.x < 400.0)      # (without a picture the page has no size)
	check("every plane has its details in words (%s)" % ", ".join(bad_ones), bad_ones.is_empty())
	await tap("next")
	for i in here.size():
		if m.game.plane.id == "goshawk":
			break
		await tap("right")
	await wait(0.4)
	await shot("board_goshawk")
	var war := 0
	while Sorties.LIST[war].id != "harbor":
		war += 1
	s.show_hangar(war)
	await wait(0.6)
	var best: String = Sorties.LIST[war].best
	check("the best one for a mission is chosen, and marked", m.game.plane.id == best and s.picker._state(s.fleet[s.sel])[0] == "BEST")
	await wait(0.4)
	await shot("board_best")
	s.show_hangar(Sorties.FREE)
	await wait(0.6)
	var plane: String = m.game.plane.id
	var place := Sorties.place
	await tap("rocket" if pad else "rud_right")
	check("Free Fire: %s takes the next town and keeps the plane" % ("R1" if pad else "E"), Sorties.place == posmod(place + 1, Sorties.PLACES.size()) and m.game.plane.id == plane and s.page == "hangar")
	await shot("board_town")
	await tap("less" if pad else "rud_left")
	check("and %s the one before" % ("L1" if pad else "Q"), Sorties.place == place and s.page == "hangar")
	s.show_title()
	await wait(0.3)
	await _turning()


## The camera round the plane while he picks one: --part turning.
func _turning() -> void:
	var s := m.screens
	var war := 0
	while Sorties.LIST[war].id != "streets":
		war += 1
	for which: int in [0, war, Sorties.FREE, -1]:
		s.show_hangar(which)
		m.game.table_cam.turned = Vector2.ZERO        # (from another page)
		m.game.table_cam.stay_t = 0.0
		await wait(1.0)
		var g := m.game
		var name_of: String = Sorties.LIST[which].name if which >= 0 else "ENDLESS"
		var at := g.cam.position - g.player.position
		await wait(0.6)
		check("%s: left alone, it goes round the plane slowly (%.3f, turned %s, stays %.1f, time x %.2f)" % [name_of, at.angle_to(g.cam.position - g.player.position), g.table_cam.turned, g.table_cam.stay_t, Engine.time_scale], at.angle_to(g.cam.position - g.player.position) > 0.05 and g.table_cam.turned == Vector2.ZERO)
		var id: String = g.plane.id
		var from := g.table_cam.turned
		if pad:
			lean("right", true, LOOK)
			await wait(0.8)
			lean("right", false, LOOK)
		else:
			await shove(Vector2.RIGHT * 500.0, 0.5)
		check("%s: %s to the right turns it (%.2f)" % [name_of, "right stick" if pad else "mouse", g.table_cam.turned.x - from.x], g.table_cam.turned.x > from.x + 0.4 and g.plane.id == id)
		var up := g.table_cam.turned.y
		if pad:
			lean("up", true, LOOK)
			await wait(0.5)
			lean("up", false, LOOK)
		else:
			await shove(Vector2.UP * 400.0, 0.4)
		check("%s: and up, over it (%.2f)" % [name_of, g.table_cam.turned.y - up], g.table_cam.turned.y > up + 0.2)
		var held := g.table_cam.round_t
		await wait(1.0)
		check("%s: hands off, it stays there for a while" % name_of, is_equal_approx(held, g.table_cam.round_t))
		await wait(5.0)
		check("%s: and then goes on by itself" % name_of, g.table_cam.round_t > held)
		var was := g.table_cam.turned
		await tap("right")
		await wait(0.5)
		check("%s: another plane, seen from the same side" % name_of, g.plane.id != id and g.table_cam.turned.is_equal_approx(was))
		g.table_cam.turned = Vector2.ZERO
	if not pad:
		var was := m.game.table_cam.turned.x
		put("head_right", true)
		await wait(0.6)
		put("head_right", false)
		check("L turns it, too, for whoever has no mouse", m.game.table_cam.turned.x > was + 0.4)
	s.show_title()
	await wait(0.3)
	check("back to the title: that camera is as ever", m.screens.page == "title")


## A look at the details of some of them: --part details (pictures).
func _details() -> void:
	var s := m.screens
	s.show_hangar(war_of("harbor"))
	await wait(0.6)
	for id: String in ["vulture8", "goshawk", "raven", "ac130", "cobra", "condor", "stork", "pelican", "hornbill", "potoo", "starling", "dipper", "emperor"]:
		for i in s.fleet.size():
			if s.fleet[i].id == id:
				s.sel = i
		m.game.show_plane(id)
		s.picker.how = false
		await wait(0.7)
		await shot("details_%s" % id)
		if id in ["hornbill", "potoo", "starling", "dipper", "emperor"]:
			s.picker.how = true
			await wait(0.3)
			await shot("how_%s" % id)
	var which := 0
	while Sorties.LIST[which].id != "shuttle":
		which += 1
	s.show_hangar(which)
	await wait(0.8)
	await shot("shuttle")
	s.picker.how = true
	await wait(0.3)
	await shot("shuttle_how")
