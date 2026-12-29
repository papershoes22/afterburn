extends RefCounted
## The control test's part about SUNBIRD (kit_sunbird.gd): the bill, the ray in every way of steering and every view, heat, clouds, missiles, everything at once, walls and ships, a crash.
## How strong it is: look_laser.tscn.

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit


func run(test: RefCounted) -> void:
	k = test
	_where()
	for way in [1, 0, 2, 3]:
		Snd.opt.steer = way
		await _take()
		await _shoots(["simple", "assisted", "full real", "circle"][way])
	Snd.opt.steer = 1
	await _take()
	await _views()
	await _heat()
	await _clouds()
	await _missiles()
	await _all()
	await _rest()
	await _again()
	Snd.opt.steer = 1


## The hangar says where it is no use, and lets it fly everywhere else.
func _where() -> void:
	var it := Planes.find("sunbird")
	var no := Sorties.LIST.filter(func(s: Dictionary) -> bool: return Planes.why_not(it, s) != "").map(func(s: Dictionary) -> String: return s.id)
	k.check("no use where walls or a runway have to go: %s" % str(no), no == ["foundry", "airbase", "runway", "arsenal", "power", "harbor", "command", "canyon", "fjord", "silos", "dam"])
	var w := Isles.fresh(1, 5)
	var at: int = w.beside(0)[0]
	var says := []
	for plan: String in ["blind", "cut", "low"]:
		Orders.give(w, {"at": at, "plan": plan})
		says.append(Planes.why_not(it, Orders.data) != "")
	k.check("an island: yes, but not by cutting its runway %s" % str(says), says == [false, true, false])


func _take() -> void:
	await k._take("sunbird", 640.0)
	g = k.m.game
	s = g.kit
	k.alone = false
	g.step_t = -9999.0                                # (no wave of Endless comes)
	for f in g.foes.duplicate():
		g.drop(f)
	_fresh_air()


## Open sea, high over the clouds: nothing in the way.
func _fresh_air(high := 2600.0) -> void:
	var free: Vector3 = k._sea()
	var p := g.player
	p.position = Vector3(free.x, high, free.z)
	p.face(Vector3(free.y, 0, 0))
	p.vel = p.ahead() * p.speed
	g.hull = float(g.plane.hull)
	g.aim.reset()


func _put(type: String, on: float, side := 0.0, up := 0.0) -> Foe:
	var p := g.player
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	var at := p.position + f * on + f.cross(Vector3.UP) * side + Vector3.UP * up
	at.y = World.floor_y(at.x, at.z) if Foe.TYPES[type].kind != "air" else at.y
	return g.spawn(type, at, f)


## Fires until he is gone, or so many seconds long. How long it took.
func _burn(f: Foe, most: float) -> float:
	k.put("fire", true)
	var t := 0.0
	while is_instance_valid(f) and f.alive() and t < most:
		await k.wait(0.05)
		t += 0.05
	k.put("fire", false)
	return t


func _shoots(way: String) -> void:
	k.check("%s: the bill is shut, it is cold" % way, g.player.doors < 0.05 and s.heat == 0.0 and not s.on)
	var f := _put("viper", 700.0)
	f.hp = 9000.0
	f.full = 9000.0
	await k.wait(0.2)
	k.check("%s: it says whom it would take" % way, s.next == f)
	k.put("fire", true)
	await k.wait(0.6)
	k.check("%s: held, the bill opens and the ray is there (%.1f, %s, clouds at %d, %d up)" % [way, g.player.doors, s.stopped, int(g.world.cloud_y), int(g.player.position.y)], s.on and g.player.doors > 0.6 and s.ray.visible and s.stopped == "foe" and s.who == f)
	if way == "assisted":
		await k.shot("sunbird_ray")
	await k.wait(1.0)
	k.check("%s: he burns (%d of 9000), and has lost a wing tip" % [way, int(f.hp)], f.hp < 8975.0 and f.has_meta("torn"))
	k.put("fire", false)
	await k.wait(1.2)
	k.check("%s: let go: it is out, the bill shuts" % way, not s.on and not s.ray.visible and g.player.doors < 0.1)
	g.drop(f)
	f = _put("viper", 700.0)
	await k.wait(0.1)
	var t: float = await _burn(f, 6.0)
	k.check("%s: a real one is gone after %.1f s" % [way, t], t < 3.0)
	s.fresh()


func _views() -> void:
	for i in 4:
		_fresh_air()
		var f := _put("viper", 700.0)
		f.hp = 9000.0
		await k.wait(0.2)
		k.put("fire", true)
		await k.wait(0.7)
		await k.shot("sunbird_" + g.view)
		k.check("%s view: the ray finds him" % g.view, s.on and s.who == f)
		k.put("fire", false)
		g.drop(f)
		s.fresh()
		await k.tap("view")
		await k.wait(0.9)


func _heat() -> void:
	_fresh_air()
	k.put("fire", true)
	var t := 0.0
	while not s.hot and t < 12.0:
		await k.wait(0.1)
		t += 0.1
	k.check("held for %.1f s it is too hot" % t, s.hot and t > 4.0 and t < 7.5)
	await k.wait(0.6)
	await k.shot("sunbird_hot")
	k.check("then it is out, though he still holds it, and the bill shuts", not s.on and g.player.doors < 0.2)
	k.check("its gills glow", g.player.moving.any(func(m: Dictionary) -> bool: return m.kind == "hot"))
	k.put("fire", false)
	t = 0.0
	while s.hot and t < 12.0:
		await k.wait(0.1)
		_fresh_air()
		t += 0.1
	k.check("after %.1f s it is cool enough" % t, not s.hot and t < 8.0)
	k.put("fire", true)
	await k.wait(0.6)
	k.check("and shoots again", s.on)
	k.put("fire", false)
	k.m.pause(true)
	var was: float = s.heat
	await k.wait(0.6)
	k.check("paused, it keeps its heat", is_equal_approx(s.heat, was))
	k.m.pause(false)
	await k.wait(0.3)
	s.fresh()


## Somebody behind a cloud: the light does not get there.
func _clouds() -> void:
	var w := g.world
	var p := g.player
	var found := Vector3.ZERO
	for i in 4000:
		var q := g.field + Vector3(randf_range(-6000, 6000), 0, randf_range(-6000, 6000))
		q.y = w.cloud_y + 40.0
		var deep := 0
		for n in 12:
			deep += int(w.in_cloud(q + Vector3(n * 45.0, 0, 0)))
		if deep >= 8 and not w.in_cloud(q - Vector3(500, 0, 0)) and World.solid_y(q.x - 700.0, q.z) < q.y - 150.0 and World.solid_y(q.x + 900.0, q.z) < q.y - 150.0:
			found = q
			break
	k.check("there is a cloud to try it on", found != Vector3.ZERO)
	p.position = found - Vector3(700, 0, 0)
	p.face(Vector3.RIGHT)
	p.vel = p.ahead() * p.speed
	g.aim.reset()
	var f := g.spawn("viper", found + Vector3(1100, 0, 0), Vector3.RIGHT)
	f.hp = 500.0
	f.full = 500.0
	k.put("fire", true)
	await k.wait(0.7)
	await k.shot("sunbird_cloud")
	k.check("a cloud between them swallows it (%s, he has %d of 500)" % [s.stopped, int(f.hp)], s.stopped == "cloud" and f.hp >= 499.0)
	k.put("fire", false)
	g.drop(f)
	s.fresh()
	_fresh_air()
	await k.wait(0.3)


func _comes(from: Vector3) -> Missile:
	var f := _put("viper", 1500.0, 500.0)
	g.foe_rocket(f, g.player, g.player.position + from, -from.normalized())
	g.drop(f)
	return g.rockets.back()


func _missiles() -> void:
	var p := g.player
	g.pad.roll = false
	_comes(p.ahead() * 1400.0 + p.att.x * 200.0)
	await k.wait(0.5)
	k.check("a missile comes, and nobody has told it anything: it does nothing", not s.on and g.rockets.size() == 1)
	for m in g.rockets.duplicate():
		g.rockets.erase(m)
		m.queue_free()
	await k.tap("seat")
	k.check("tapped: it guards him", s.guard and g.seats.at == "pilot")
	_comes(p.ahead() * 1500.0 + p.att.x * 260.0)
	var t := 0.0
	while not g.rockets.is_empty() and t < 5.0:
		await k.wait(0.05)
		t += 0.05
		if s.on and s.shot:
			await k.shot("sunbird_missile")
	k.check("it burns it by itself, after %.1f s" % t, s.burnt >= 1 and g.hull > float(g.plane.hull) - 1.0)
	_comes(-p.ahead() * 950.0)
	t = 0.0
	while not g.rockets.is_empty() and t < 4.0:
		await k.wait(0.05)
		t += 0.05
		if s.back_on and s.back_glow > 0.7 and t < 0.4:
			await k.shot("sunbird_tail")
	k.check("one from behind: its tail feathers burn it, after %.1f s" % t, s.burnt >= 2 and not s.on and g.hull > float(g.plane.hull) - 1.0)
	var f := _put("viper", -500.0)
	f.position = p.position - p.ahead() * 500.0
	t = 0.0
	while is_instance_valid(f) and f.alive() and t < 9.0:
		await k.wait(0.1)
		t += 0.1
		if is_instance_valid(f) and f.alive():
			f.position = p.position - p.ahead() * 450.0
	k.check("somebody on his tail burns, too: gone after %.1f s" % t, t < 7.0)
	s.fresh()
	_comes(p.att.x * 1100.0)
	await k.wait(0.5)
	k.check("one from the side it can't reach (%s, %s, %d of them about)" % [s.on, s.back_on, g.foes.size()], not s.shot and not s.back_shot)
	for m in g.rockets.duplicate():
		g.rockets.erase(m)
		m.queue_free()
	await k.tap("roll")
	k.check("for that there are flares", g.flare_t > 2.0)
	await k.tap("seat")
	k.check("tapped again: only when he says so", not s.guard)
	s.fresh()


func _all() -> void:
	_fresh_air()
	var f := _put("viper", 700.0)
	f.hp = 9000.0
	f.full = 9000.0
	await k.wait(0.2)
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	k.check("held: everything at once", s.all_t > 0.0)
	await k.wait(0.5)
	await k.shot("sunbird_all")
	k.check("... without the trigger (%d of 9000)" % int(f.hp), s.on and f.hp < 8960.0)
	await k.wait(1.6)
	k.check("%d burnt away, and then it is too hot" % int(9000.0 - f.hp), s.hot and 9000.0 - f.hp > 160.0)
	var had: float = f.hp
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	await k.wait(0.3)
	k.check("once more has to wait", s.all_t == 0.0 and is_equal_approx(f.hp, had))
	g.drop(f)
	s.fresh()


## What stands on the ground, what swims, and a house.
func _rest() -> void:
	var p := g.player
	for type: String in ["flak", "gunboat"]:
		var at: Vector3 = g.field + Vector3(-500, 0, -900) if type == "flak" else g._sea_spot(g.field + Vector3(3000, 0, 3000), 100.0, 0)
		at.y = World.floor_y(at.x, at.z)
		var f := g.spawn(type, at, Vector3.FORWARD)
		if type == "flak":
			f.settle()
		var from := at + Vector3(0, 420, 1000)
		s.fresh()
		k.put("fire", true)
		var t := 0.0
		while is_instance_valid(f) and f.alive() and t < 7.0:
			p.position = from
			p.face((at - from).normalized())
			g.aim.reset()
			g.hull = float(g.plane.hull)
			await k.wait(0.05)
			t += 0.05
			if absf(t - 0.8) < 0.026:
				await k.shot("sunbird_" + type)
		k.put("fire", false)
		k.check("a %s: gone after %.1f s" % [type, t], t < 6.0)
		await k.wait(0.3)
	s.fresh()
	var free: Vector3 = k._sea()
	p.position = Vector3(free.x, 500.0, free.z)
	p.face((Vector3(free.y, 0, 0) + Vector3.DOWN * 0.5).normalized())
	g.aim.reset()
	k.put("fire", true)
	await k.wait(0.7)
	k.check("on water it makes steam (%s)" % s.stopped, s.stopped == "sea")
	k.put("fire", false)
	_fresh_air()


func _again() -> void:
	s.heat = 0.9
	s.guard = true
	g.jets = 3
	g.safe = 0.0
	g._smash(g.player.position, false)
	await k.wait(0.4)
	k.check("a crash puts it out", not s.on and not s.ray.visible)
	await k.wait(1.6)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.1)
		if g.state == "fly":
			break
	k.check("the new one is cold", g.state == "fly" and s.heat < 0.1 and not s.hot)
	await k.tap("rocket")
	k.check("there is nothing to drop and no missile", g.strike.drops.is_empty() and g.rockets.is_empty())
