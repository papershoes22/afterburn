extends RefCounted
## The control test's part about DIPPER (kit_dipper.gd): into the sea by itself and by hand, steering down there in all four ways, the ground, the surface, out again, torpedoes, those who listen and their
## barrels, every view, night, too fast, and what happens when it is lost under water. --part flock --only dipper. Whole missions: the test pilot (bot_boats.gd).

const WAYS: Array[String] = ["simple", "assisted", "full real", "AIM"]

var k: RefCounted
var g: Game
var s: Kit
var p: Craft
var sea := Vector3.ZERO           # deep water all round


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.heli = 1
	await _hangar()
	await _by_itself()
	for way in 4:
		await _by_hand(way)
	await _ground()
	await _coast()
	await _peeps()
	await _torpedoes()
	await _heard()
	await _nobody_sees()
	await _too_fast()
	await _views()
	await _lost()
	Snd.opt.steer = 1
	k.alone = false


func _take(way := 1, high := 420.0) -> void:
	Snd.opt.steer = way
	await k._take("dipper", high)
	g = k.m.game
	s = g.kit
	p = g.player
	k.alone = false
	g.sortie = 1
	g.steps = [{"wait": 99999.0}]
	g.step_i = 0
	g.goal_of = ""
	for f in g.foes.duplicate():
		g.drop(f)
	if sea == Vector3.ZERO:
		_find_sea()
	_put(sea + Vector3(0, high, 500), Vector3.FORWARD, 130.0)
	p.lever = 0.8
	await k.wait(0.3)


func _put(at: Vector3, way: Vector3, v: float) -> void:
	p.position = at
	p.speed = v
	p.vel = way.normalized() * v
	p.face(way)
	p.rates = Vector3.ZERO
	g.aim.look_at_dir(way)


func _find_sea() -> void:
	for n in 9000:
		var q := g.field + Vector3(2000.0 + n * 1.6, 0, 0).rotated(Vector3.UP, n * 2.39996)
		var ok := true
		for i in 16:
			for r: float in [400.0, 900.0, 1500.0]:
				var o := q + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / 16.0)
				ok = ok and World.land(o.x, o.z) < -40.0
		if ok:
			sea = Vector3(q.x, 0, q.z)
			return
	k.check("deep water somewhere", false)


func _hangar() -> void:
	k.m.title()
	await k.wait(1.6)
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "dipper":
			break
		await k.tap("right")
	k.check("DIPPER stands in the hangar, and its card says what it can: %s" % k.m.game.plane.get("card", ""), k.m.game.plane.id == "dipper" and str(k.m.game.plane.get("card", "")).length() in range(8, 27))
	await k.wait(0.6)
	await k.shot("dipper_hangar")
	await k.tap("no")


func _until(what: Callable, secs: float) -> float:
	var t := 0.0
	while t < secs and not what.call():
		await k.wait(0.1)
		t += 0.1
	return t


func _by_itself() -> void:
	await _take()
	await k.shot("dipper_flies")
	var m := Missile.new()
	m.mine = false
	m.target = p
	m.position = p.position + Vector3(0, 300, 2600)
	m.vel = Vector3.FORWARD * 200.0
	m.life = 60.0
	g.rockets.append(m)
	g.add_child(m)
	await k.tap("seat")
	k.check("over the sea, the button: it goes down by itself", s.by_itself == -1)
	await k.wait(1.0)
	await k.shot("dipper_dives")
	k.check("and nobody shouts PULL UP", not g.pull_up)
	var t := await _until(func() -> bool: return s.under, 14.0)
	k.check("it is in after %.0f s, whole (%d of %d)" % [t, int(g.hull), int(g.plane.hull)], s.under and g.state == "fly" and g.hull >= g.plane.hull - 0.5)
	await k.shot("dipper_in")
	k.check("a missile that was after him has lost him", m.lost or not is_instance_valid(m))
	await k.wait(2.5)
	k.check("down there it flies on (%.0f m deep, %d km/h), its wings swung back (%.2f)" % [-p.position.y, int(p.speed * 3.6), p.swing], p.position.y < -8.0 and p.speed > 20.0 and p.speed < 70.0 and p.swing > 0.8)
	k.check("the eye is under water with him, and sees another world", g.cam.position.y < -1.0 and g.world.deep and g.world.sea_quad.visible and not g.world.land_quad.visible)
	await k.shot("dipper_deep")
	await k.tap("seat")
	t = await _until(func() -> bool: return not s.under, 14.0)
	await k.wait(0.5)
	await k.shot("dipper_out")
	k.check("the button again: up and out after %.0f s, with %d km/h" % [t, int(p.speed * 3.6)], not s.under and p.position.y > 5.0 and p.speed > 90.0)
	await k.wait(3.0)
	k.check("it flies (%d km/h, %.0f m up), and the world is as it was" % [int(p.speed * 3.6), p.position.y], g.state == "fly" and p.position.y > 40.0 and p.speed > 75.0 and not g.world.deep and g.world.land_quad.visible)


func _by_hand(way: int) -> void:
	await _take(way, 160.0)
	_put(sea + Vector3(0, 90, 300), Vector3(0, -0.35, -1), 140.0)
	var t := await _until(func() -> bool: return s.under, 6.0)
	k.check("%s: he just flies into it: in, and whole (%.1f s, %d)" % [WAYS[way], t, int(g.hull)], s.under and g.hull >= g.plane.hull - 0.5)
	await k.wait(1.5)
	var was: float = s.yaw
	if way == 3:
		var to := Basis(Vector3.UP, s.yaw - 1.2) * Vector3.FORWARD
		g.aim.look_at_dir(to)
	else:
		k.lean("right", true)
	await k.wait(1.6)
	k.lean("right", false)
	k.check("%s: it turns to the right (%.0f degrees)" % [WAYS[way], rad_to_deg(-wrapf(s.yaw - was, -PI, PI))], wrapf(s.yaw - was, -PI, PI) < -0.5)
	_put_under(-30.0)
	var y := p.position.y
	var up := "up" if not Snd.opt.invert else "down"
	if way == 3:
		g.aim.look_at_dir(Basis(Vector3.UP, s.yaw) * Vector3(0, 0.30, -1).normalized())
	else:
		k.lean(up, true)
	await k.wait(1.2)
	k.lean(up, false)
	k.check("%s: up: up (%.0f m)" % [WAYS[way], p.position.y - y], p.position.y > y + 3.0 or not s.under)
	_put_under(-25.0)
	y = p.position.y
	if way == 3:
		g.aim.look_at_dir(Basis(Vector3.UP, s.yaw) * Vector3(0, -0.35, -1).normalized())
	else:
		k.lean("down" if up == "up" else "up", true)
	await k.wait(1.2)
	k.lean("down" if up == "up" else "up", false)
	k.check("%s: down: down (%.0f m)" % [WAYS[way], p.position.y - y], p.position.y < y - 3.0)
	_put_under(-14.0)
	if way == 3:
		g.aim.look_at_dir(Basis(Vector3.UP, s.yaw) * Vector3(0, 0.75, -1).normalized())
	else:
		k.lean(up, true)
	t = await _until(func() -> bool: return not s.under, 8.0)
	k.lean(up, false)
	await k.wait(2.0)
	k.check("%s: pulled up hard at the surface: it leaps out by hand (%.1f s), and flies (%d km/h, %.0f m)" % [WAYS[way], t, int(p.speed * 3.6), p.position.y], not s.under and g.state == "fly" and p.position.y > 10.0 and p.speed > 70.0)


func _put_under(y: float) -> void:
	s.under = true
	s.by_itself = 0
	s.since = 5.0
	s.pitch = 0.0
	s.fast = 45.0
	p.position = Vector3(sea.x, y, sea.z)
	p.lever = 0.7
	g.aim.look_at_dir(Basis(Vector3.UP, s.yaw) * Vector3.FORWARD)


## The nose straight down: the ground doesn't get him.
func _ground() -> void:
	for way: int in [1, 3]:
		await _take(way)
		_put_under(-30.0)
		s.pitch = -1.0
		var least := 1e9
		var down := "down" if not Snd.opt.invert else "up"
		k.lean(down, true)
		for i in 60:
			if way == 3:
				g.aim.look_at_dir(Basis(Vector3.UP, s.yaw) * Vector3(0, -1.2, -1).normalized())
			await k.wait(0.1)
			least = minf(least, p.position.y - World.land(p.position.x, p.position.z))
		k.lean(down, false)
		k.check("%s: held down on to the ground: it stays %.0f m over it, whole" % [WAYS[way], least], least > 1.5 and s.under and g.hull >= g.plane.hull - 0.5)
		await k.shot("dipper_ground_%d" % way)


## Straight at a beach, hands off: up and out in time.
func _coast() -> void:
	await _take()
	var best := Vector3.INF
	var on := Vector3.ZERO
	for i in 48:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 48.0)
		for far in range(400, 6000, 40):
			var q := sea + d * far
			if World.land(q.x, q.z) > 1.0:
				if best == Vector3.INF or far < best.distance_to(sea):
					best = q
					on = d
				break
	if best == Vector3.INF:
		return
	_put_under(-22.0)
	p.position = best - on * 750.0
	p.position.y = maxf(-22.0, World.land(p.position.x, p.position.z) + 8.0)
	s.yaw = atan2(-on.x, -on.z)
	g.aim.look_at_dir(on)
	p.lever = 1.0
	var t := 0.0
	while t < 30.0 and s.under:
		await k.wait(0.1)
		t += 0.1
	await k.wait(1.5)
	k.check("straight at a beach, hands off: out of the water after %.0f s, and nothing has happened to it (%d)" % [t, int(g.hull)], not s.under and g.state == "fly" and g.hull >= g.plane.hull - 0.5)


## Level just below the surface it doesn't come out by itself.
func _peeps() -> void:
	await _take()
	_put_under(-5.0)
	s.pitch = 0.12
	var most := -99.0
	for i in 40:
		await k.wait(0.1)
		most = maxf(most, p.position.y)
	k.check("close below the surface it stays in the water (%.1f m)" % most, s.under and most < -2.5)


func _ship(type: String, off: Vector3) -> Foe:
	var f := g.spawn(type, Vector3(sea.x + off.x, 0, sea.z + off.z), Vector3.RIGHT)
	f.position = Vector3(sea.x + off.x, 0, sea.z + off.z)
	return f


func _torpedoes() -> void:
	await _take()
	_put_under(-24.0)
	s.yaw = 0.0
	g.aim.look_at_dir(Vector3.FORWARD)
	var f := _ship("destroyer", Vector3(60, 0, -760))
	await k.wait(0.6)
	k.check("a destroyer ahead: she is framed, and the button is there", s.prey == f)
	await k.wait(2.0)
	await k.shot("dipper_aims")
	await k.tap("rocket")
	k.check("a torpedo is on its way (%.0f left)" % s.tubes, s.eels.size() == 1 and s.tubes < 3.5)
	k.check("no missile was fired for it", g.rockets.is_empty())
	await k.wait(1.2)
	await k.shot("dipper_eel")
	var t := await _until(func() -> bool: return s.eels.is_empty(), 32.0)
	k.check("it finds her keel (%.0f s): %d%% of her left" % [t, int(f.hp / f.full * 100.0) if is_instance_valid(f) and f.alive() else 0], not is_instance_valid(f) or not f.alive() or f.hp < f.full * 0.5)
	if is_instance_valid(f) and f in g.foes:
		g.drop(f)
	var had: float = s.tubes
	k.put("fire", true)
	await k.wait(1.5)
	k.put("fire", false)
	k.check("the trigger does the same, once for every pull", s.eels.size() == 1 and s.tubes < had - 0.5 and not g.shots.any(func(q: Shot) -> bool: return q.mine))
	s.tubes = 0.4
	await k.tap("rocket")
	k.check("none left: he is told when (%s)" % str(g.hands.line[0]), "TUBES EMPTY" in str(g.hands.line[0]))


## Fast and near she hears him, and throws; slowly he isn't heard.
func _heard() -> void:
	await _take()
	g.safe = 0.0
	_put_under(-20.0)
	var f := _ship("destroyer", Vector3(0, 0, -520))
	f.hp = 99999.0
	f.full = 99999.0
	p.lever = 0.0
	s.fast = 9.0
	for i in 50:
		await k.wait(0.1)
		p.position = Vector3(sea.x, -20.0, sea.z)
	k.check("creeping, half a kilometre from a destroyer: nobody hears him (%.0f m)" % s.hears_at(), s.hears == null and s.charges.is_empty())
	p.lever = 1.0
	s.yaw = 0.0
	var hull := g.hull
	var most := 0
	var ping := false
	for i in 220:
		await k.wait(0.1)
		if s.under:
			p.position = Vector3(clampf(p.position.x, sea.x - 60.0, sea.x + 60.0), -20.0, clampf(p.position.z, sea.z - 60.0, sea.z + 60.0))
			s.pitch = 0.0
		most = maxi(most, s.charges.size())
		ping = ping or s.hears == f
		if s.charges.size() > 0 and i % 40 == 30:
			await k.shot("dipper_barrels")
		for q: Dictionary in s.charges:               # (he swims right into it)
			if q["in"] and (q.n as Node3D).position.y < float(q.deep) + 4.0:
				p.position = (q.n as Node3D).position + Vector3(6, 0, 6)
		if g.hull < hull - 1.0:
			break
	k.check("at full speed she does, and barrels come down (%d at once)" % most, ping and most >= 3)
	k.check("and whoever stays there gets hit (%d of %d)" % [int(g.hull), int(hull)], g.hull < hull - 1.0)
	g.drop(f)


func _nobody_sees() -> void:
	await _take()
	_put_under(-20.0)
	var f := g.spawn("viper", sea + Vector3(0, 300, 500), Vector3.FORWARD)
	f.knows = 0.0
	k.check("twenty metres down a fighter right above doesn't see him", not g.veil.sees(f))
	p.position.y = 120.0
	s.under = false
	k.check("in the air it does", g.veil.sees(f))
	_put_under(-20.0)
	var least := 1e9
	for i in 120:
		await k.wait(0.1)
		p.position.x = sea.x
		p.position.z = sea.z
		if is_instance_valid(f):
			least = minf(least, f.position.y)
	k.check("and doesn't fly into the sea after him (%.0f m at the lowest)" % least, least > 0.0 or not is_instance_valid(f))


func _too_fast() -> void:
	await _take(1, 900.0)
	g.safe = 0.0
	_put(sea + Vector3(0, 120, 0), Vector3(0, -0.6, -1), 245.0)
	var t := await _until(func() -> bool: return s.under or g.state != "fly", 4.0)
	k.check("with 550 mph the water is hard (%d of %d left, %.1f s)" % [int(g.hull), int(g.plane.hull), t], g.hull < g.plane.hull * 0.75)
	await _take(1, 300.0)
	var land := g.field + Vector3(300, 300, 0)
	_put(land, Vector3.FORWARD, 120.0)
	await k.tap("seat")
	k.check("over land it says so: %s" % str(g.hands.line[0]), s.by_itself == 0 and "NO DEEP WATER" in str(g.hands.line[0]))


func _views() -> void:
	await _take()
	_put_under(-18.0)
	for view: String in ["cockpit", "top", "chase"]:
		g.view_was = g.view
		g.view = view
		await k.wait(1.4)
		k.check("%s: the eye is under water (%.1f m)" % [view, g.cam.position.y], g.cam.position.y < -1.0 and g.world.deep)
		await k.shot("dipper_%s" % view)
	g.world.set_day("night")
	await k.wait(0.6)
	await k.shot("dipper_night")


func _lost() -> void:
	await _take()
	_put_under(-20.0)
	await k.wait(0.5)
	g.safe = 0.0
	g._smash(p.position, true)
	await k.wait(0.6)
	k.check("lost down there: the eye is above the water again", not g.world.deep and g.cam.position.y > 0.0)
	await k.wait(1.4)
	await k.tap("fire")
	for i in 80:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(0.8)
	k.check("a new one: in the air, dry, and the air is air", g.state == "fly" and not s.under and g.player.position.y > 5.0 and g.world.air.is_finite() and not g.world.deep)
