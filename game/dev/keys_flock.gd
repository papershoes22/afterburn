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


## Pictures of the page where a plane is picked, in the design --hangar says: --part picks.
func _picks() -> void:
	var s := m.screens
	for q: Array in [[0, "swallow"], [0, "cormorant"], ["streets", "cobra"], ["harbor", "raven"], ["harbor", "sable8"], [Sorties.FREE, "puffin"]]:
		var which := -1
		if q[0] is String:
			while Sorties.LIST[which].id != q[0]:
				which += 1
		else:
			which = q[0]
		Album.pics.clear()
		s.show_hangar(which)
		m.game.world.set_day("noon")
		await wait(2.4)
		for i in s.fleet.size():
			if s.fleet[i].id == q[1]:
				s.sel = i
		m.game.show_plane(q[1])
		m.game.world.set_day({"swallow": "noon", "cormorant": "afternoon", "cobra": "noon", "raven": "sunset", "sable8": "noon", "puffin": "afternoon"}[q[1]])
		m.game.table_cam.round_t = {"swallow": 2.6, "cormorant": 1.2, "cobra": 2.2, "raven": 3.4, "sable8": 13.0, "puffin": 1.6}[q[1]]
		await wait(1.2)
		await shot("%s_%s" % [q[0], q[1]])
	if Main.args.has("--round"):                      # what the right stick does: sixteen pictures round one plane
		s.show_hangar(0)
		await wait(1.0)
		for i in s.fleet.size():
			if s.fleet[i].id == "swallow":
				s.sel = i
		m.game.show_plane("swallow")
		m.game.world.set_day("noon")
		await wait(1.0)
		for i in 16:
			m.game.table_cam.round_t = 2.6
			m.game.table_cam.stay_t = 9.0
			m.game.table_cam.turned = Vector2(i * TAU / 16.0, 0.35 * sin(i * TAU / 16.0))
			await wait(0.15)
			m.game.table_cam.round_t = 2.6
			await shot("round_%02d" % i)


## The camera round the plane while he picks one: --part turning.
func _turning() -> void:
	var s := m.screens
	var war := 0
	while Sorties.LIST[war].id != "streets":
		war += 1
	for which: int in [0, war, Sorties.FREE, -1]:
		s.show_hangar(which)
		await wait(1.0)
		var g := m.game
		var name_of: String = Sorties.LIST[which].name if which >= 0 else "ENDLESS"
		var at := g.cam.position - g.player.position
		await wait(0.6)
		check("%s: left alone, it goes round the plane slowly" % name_of, at.angle_to(g.cam.position - g.player.position) > 0.05 and g.table_cam.turned == Vector2.ZERO)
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
