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
