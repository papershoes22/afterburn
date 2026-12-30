extends RefCounted
## The control test's part about DIPPER (kit_dipper.gd): into the sea by itself and by hand, steering down there in all four ways, the ground, the surface, out again, torpedoes, those who listen and their
## barrels, every view, night, too fast, and what happens when it is lost under water. --part flock --only dipper [--bits leap,scope]. Whole missions: the test pilot (bot_boats.gd).

const WAYS: Array[String] = ["simple", "assisted", "full real", "AIM"]

var k: RefCounted
var g: Game
var s: Kit
var p: Craft
var sea := Vector3.ZERO           # deep water all round


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.heli = 1
	# (--bits leap,scope: only these)
	var bits: PackedStringArray = Main.args[Main.args.find("--bits") + 1].split(",") if Main.args.has("--bits") else PackedStringArray()
	var ways := func(what: Callable) -> void:
		for way in 4:
			await what.call(way)
	for bit: Array in [["hangar", _hangar], ["itself", _by_itself], ["hand", ways.bind(_by_hand)], ["rudder", ways.bind(_rudder)], ["looks", _looks_round], ["leap", ways.bind(_dolphin)], ["surface", _through_the_surface],
			["gun", _gun_talks], ["scope", _periscope], ["flat", _no_periscope], ["ground", _ground], ["coast", _coast], ["peeps", _peeps], ["eels", _torpedoes], ["heard", _heard], ["seen", _nobody_sees], ["fast", _too_fast],
			["views", _views], ["lost", _lost]]:
		if bits.is_empty() or bit[0] in bits:
			await (bit[1] as Callable).call()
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
	var best := 99.0                                  # (as little ice on it as there is)
	for n in 9000:
		var q := g.field + Vector3(2000.0 + n * 1.6, 0, 0).rotated(Vector3.UP, n * 2.39996)
		var cold := World.climate(q.x, q.z).length()
		var ok := cold < best - 0.02
		for i in 16 if ok else 0:
			for r: float in [400.0, 900.0, 1500.0]:
				var o := q + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / 16.0)
				ok = ok and World.land(o.x, o.z) < -40.0
		if ok:
			sea = Vector3(q.x, 0, q.z)
			best = cold
	k.check("deep water somewhere (%.0f m, %.2f of another land's weather)" % [World.land(sea.x, sea.z), best], best < 9.0)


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
	await k.tap("next")
	await k.wait(0.3)
	await k.shot("dipper_how")
	await k.tap("next")
	k.m.screens.show_controls("title")                # (its lines there: the last page is the longest there is)
	k.m.screens.sheet = k.m.screens.SHEETS.size() - 1
	await k.wait(0.3)
	await k.shot("dipper_sheet")
	var rows: Array = k.m.screens.sheet_rows()
	k.check("all lines fit on the last page of the controls (%d of them)" % rows.size(), rows.size() < 16 and rows.all(func(r: Array) -> bool: return Pix.wide(str(r[1])) < 325 and Pix.wide(str(r[0])) < 83))
	await k.tap("no")
	k.m.title()
	await k.wait(1.2)
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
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


## The rudder alone: the right stick, or Q and E; in AIM the left stick, or the keys. Fast, and creeping.
func _rudder(way: int) -> void:
	await _take(way)
	for slow: bool in [false, true]:
		_put_under(-32.0)
		if slow:
			p.lever = 0.0
			s.fast = 9.0
		await k.wait(0.3)
		var was: float = s.yaw
		var circle := g.aim.yaw
		_foot("right", true)
		await k.wait(1.0)
		_foot("right", false)
		var by := rad_to_deg(-wrapf(s.yaw - was, -PI, PI))
		k.check("%s, %s: the rudder alone turns it %.0f degrees in a second (%.0f m/s)" % [WAYS[way], "creeping" if slow else "swimming", by, s.fast], by > (26.0 if slow else 38.0) and (not slow or s.fast < 32.0))
		if way == 3:
			k.check("AIM: and the circle has gone along (%.0f degrees)" % rad_to_deg(-wrapf(g.aim.yaw - circle, -PI, PI)), wrapf(g.aim.yaw - circle, -PI, PI) < -0.4)
	_put_under(-32.0)
	await k.wait(0.3)
	var from: float = s.yaw
	_foot("left", true)
	if way != 3:
		k.lean("left", true)
	else:
		g.aim.look_at_dir(Basis(Vector3.UP, s.yaw + 0.9) * Vector3.FORWARD)
	await k.wait(1.0)
	_foot("left", false)
	k.lean("left", false)
	k.check("%s: stick and rudder together: %.0f degrees in a second" % [WAYS[way], rad_to_deg(wrapf(s.yaw - from, -PI, PI))], wrapf(s.yaw - from, -PI, PI) > 1.2)


func _foot(way: String, down: bool) -> void:
	if not k.pad:
		k.put("rud_%s" % way, down)
	elif Snd.aims():
		k.lean(way, down)
	else:
		k.lean(way, down, k.LOOK)


## On a pad the right stick is the rudder down there; with the look button held it looks round.
func _looks_round() -> void:
	if not k.pad:
		return
	await _take(2)
	_put_under(-32.0)
	await k.wait(0.3)
	var was: float = s.yaw
	k.put("look", true)
	await k.wait(0.1)
	k.lean("right", true, k.LOOK)
	await k.wait(0.8)
	var turned := g.head.x
	k.lean("right", false, k.LOOK)
	k.put("look", false)
	k.check("the look button held: the right stick looks round (%.1f), and the nose stays (%.0f degrees)" % [turned, rad_to_deg(absf(wrapf(s.yaw - was, -PI, PI)))], absf(turned) > 0.8 and absf(wrapf(s.yaw - was, -PI, PI)) < 0.1)
	var opt: bool = Snd.opt.rudder
	await k.tap("stick")
	k.check("pressing it in changes nothing down there: %s" % str(g.hands.line[0]), "RUDDER" in str(g.hands.line[0]) and Snd.opt.rudder == opt)


## The button held down there: out, over the top, and in again by itself, whole, and soon out of sight.
func _dolphin(way: int) -> void:
	await _take(way)
	_put_under(-25.0)
	await k.wait(0.3)
	await k.tap("seat", 0.6)
	k.check("%s: the button held: a leap that comes back (%s)" % [WAYS[way], str(g.hands.line[0])], s.by_itself == 1 and s.returns or not s.under)
	if way == 1:
		await k.shot("dipper_leap_up")
	var t := await _until(func() -> bool: return not s.under, 8.0)
	await k.shot("dipper_leap_%d_out" % way)
	var top := 0.0
	var air := 0.0
	while air < 9.0 and not s.under and g.state == "fly":
		await k.wait(0.1)
		air += 0.1
		top = maxf(top, p.position.y)
		if way == 1 and int(roundf(air * 10.0)) % 5 == 2:
			await k.shot("dipper_leap_arc")
	k.check("%s: out after %.1f s, %.1f s in the air, %.0f m high, and in again by itself, whole (%d)" % [WAYS[way], t, air, top, int(g.hull)], s.under and g.state == "fly" and air > 1.5 and air < 6.0 and top > 20.0 and g.hull >= g.plane.hull - 0.5)
	for i in 4:
		await k.wait(0.4)
		if way == 1:
			await k.shot("dipper_leap_in")
	k.check("%s: a moment later it is as deep as nobody sees it (%.0f m), and nearly level (%.0f degrees)" % [WAYS[way], p.position.y, rad_to_deg(s.pitch)], s.under and p.position.y < -8.0 and p.position.y > -45.0 and absf(s.pitch) < 0.5)
	await k.tap("seat", 0.6)
	t = await _until(func() -> bool: return not s.under, 8.0)
	await k.wait(0.4)
	await k.tap("seat")
	await k.wait(3.5)
	k.check("%s: the button in the air: it stays up (%.0f m)" % [WAYS[way], p.position.y], not s.under and p.position.y > 20.0 and g.state == "fly" and not s.returns)


## In and out, watched picture by picture: neither the camera nor the plane may jump.
func _through_the_surface() -> void:
	for view: String in ["chase", "cockpit"]:
		await _take(2)
		g.view = view
		g.view_was = view
		g.view_t = 1.0
		_put_under(-25.0)
		await k.wait(1.0)
		var cam := g.cam.position - p.position
		var att := p.att
		var worst := 0.0
		var leant := 0.0
		var crossings := 0
		var was: bool = s.under
		k.tap("seat", 0.6)
		for i in 900:
			await k.m.get_tree().process_frame
			var c := g.cam.position - p.position
			worst = maxf(worst, c.distance_to(cam))
			leant = maxf(leant, rad_to_deg(p.att.get_rotation_quaternion().angle_to(att.get_rotation_quaternion())))
			cam = c
			att = p.att
			if s.under != was:
				was = s.under
				crossings += 1
			if crossings >= 2 and s.since > 1.2:
				break
		k.check("%s: out and in again (%d times through the surface): from one picture to the next the camera moves %.1f m at most, the plane turns %.1f degrees at most" % [view, crossings, worst, leant], crossings == 2 and worst < 4.5 and leant < 9.0)


## The gun is firing as it goes in: that is no order for a torpedo.
func _gun_talks() -> void:
	await _take(1, 120.0)
	_put(sea + Vector3(0, 60, 300), Vector3(0, -0.40, -1), 140.0)
	k.put("fire", true)
	await _until(func() -> bool: return s.under, 6.0)
	await k.wait(0.6)
	k.check("in with the trigger held: no torpedo (%d)" % s.eels.size(), s.under and s.eels.is_empty() and s.tubes > 3.9)
	k.put("fire", false)
	await k.wait(0.2)
	await k.tap("fire")
	k.check("let go, and pulled again: one", s.eels.size() == 1)


## Up with it from thirty metres down: what one sees, the next one round, a torpedo from there, a target picked and taken by leaping.
func _periscope() -> void:
	for way: int in [2, 3]:
		await _take(way)
		_put_under(-34.0)
		s.yaw = 0.0
		g.aim.look_at_dir(Vector3.FORWARD)
		var ship := _ship("freighter", Vector3(1150, 0, -300))
		var foe := g.spawn("viper", sea + Vector3(-400, 330, 1100), Vector3.FORWARD)
		foe.hp = 9e9
		foe.full = 9e9
		await k.wait(0.3)
		await k.tap("view", 0.6)
		k.check("%s: the view button held: %s" % [WAYS[way], str(g.hands.line[0])], s.scope_is.goes and not g.spy.on)
		var t := await _until(func() -> bool: return g.spy.on and s.scope_is.up >= 1.0, 12.0)
		k.check("%s: up it goes after %.1f s, from %.1f m down, with %.0f m/s; the glass is %.1f m over the water" % [WAYS[way], t, -p.position.y, s.fast, g.cam.position.y], g.spy.on and s.under and absf(p.position.y + 9.5) < 2.0 and s.fast < 22.0 and g.cam.position.y > 1.2 and g.cam.position.y < 4.0 and not g.world.deep)
		k.check("the plane is out of the picture, and nobody sees it", not p.body.visible and s.near() == 0.0 and s.seen(foe) == 0.0)
		await k.wait(1.2)
		await k.shot("dipper_scope_%d" % way)
		var yaw := g.spy.yaw
		var nose: float = s.yaw
		await k.sight("right", 0.7)
		k.check("it looks round (%.0f degrees), and the bow stays" % rad_to_deg(-wrapf(g.spy.yaw - yaw, -PI, PI)), wrapf(g.spy.yaw - yaw, -PI, PI) < -0.15 and absf(wrapf(s.yaw - nose, -PI, PI)) < 0.12)
		var fov := g.cam.fov
		if k.pad:
			await k.tap("flap_up")
		else:
			await k.tap("wheel_up")
		await k.wait(0.6)
		k.check("nearer: from %.0f to %.0f degrees" % [fov, g.cam.fov], g.cam.fov < fov * 0.6)
		var both := []
		for i in 6:
			for f: Foe in g.foes:                     # (they would be somewhere else by now)
				if f == foe:
					f.position = sea + Vector3(-400, 330, 1100)
				elif f == ship:
					f.position = Vector3(sea.x + 1150, 0, sea.z - 300)
			p.position.x = sea.x
			p.position.z = sea.z
			await k.tap("next")
			await k.wait(0.7)
			if not g.choice.who in both:
				both.append(g.choice.who)
			if g.choice.who == ship:
				break
		k.check("the next one, and the next (%d of them): the glass turns to the freighter (%.1f degrees off)" % [both.size(), rad_to_deg((-g.cam.global_basis.z).angle_to(Choice.middle(ship) - g.cam.position))], g.choice.who == ship and (-g.cam.global_basis.z).angle_to(Choice.middle(ship) - g.cam.position) < 0.05)
		await k.shot("dipper_scope_ship_%d" % way)
		k.check("she lies under the cross, off the bow: a torpedo would go for her", s.prey == ship)
		await k.tap("fire")
		k.check("the trigger: one is on its way", s.eels.size() == 1)
		t = await _until(func() -> bool: return s.eels.is_empty(), 34.0)
		k.check("and finds her, round the corner, after %.0f s" % t, not is_instance_valid(ship) or not ship.alive() or ship.hp < ship.full - 1.0)
		await k.shot("dipper_scope_hit_%d" % way)
		if is_instance_valid(ship) and ship in g.foes:
			g.drop(ship)
		p.position.x = sea.x
		p.position.z = sea.z
		foe.position = sea + Vector3(500, 260, 1100)
		await k.wait(0.3)
		for i in 3:
			if g.choice.who != foe:
				await k.tap("next")
		k.check("the fighter behind it is picked", g.choice.who == foe)
		await k.wait(0.6)
		await k.shot("dipper_scope_plane_%d" % way)
		await k.tap("seat")
		t = await _until(func() -> bool: return not s.under, 8.0)
		k.check("the button: the tube goes down by itself, and it leaps (%.1f s)" % t, not s.under and not g.spy.on and s.scope_is.up < 0.9)
		for i in 14:
			if not is_instance_valid(foe):
				break
			foe.position = p.position - p.ahead() * Vector3(1, 0, 1) * 900.0
			await k.wait(0.1)
		k.check("what he had picked is locked at once, right behind him (%.1f)" % g.lock, g.mark == foe and g.lock >= 1.0)
		var had := g.rockets.size()
		await k.tap("rocket")
		k.check("and the missile goes for it", g.rockets.size() > had and g.rockets.any(func(m: Missile) -> bool: return m.mine and m.target == foe))
		if is_instance_valid(foe):
			g.drop(foe)
		_put_under(-20.0)
		await k.tap("view", 0.6)
		t = await _until(func() -> bool: return g.spy.on and s.scope_is.up >= 1.0, 12.0)
		await k.tap("view")
		await k.wait(0.6)
		k.check("the view button again: down with it, and the eye is under water with him (%.1f m)" % g.cam.position.y, not g.spy.on and not s.scope_is.goes and g.cam.position.y < 0.0 and p.body.visible)
		if way == 2:
			await k.tap("view", 0.6)
			await _until(func() -> bool: return g.spy.on and s.scope_is.up >= 1.0, 12.0)
			var down := "down" if not Snd.opt.invert else "up"
			k.lean(down, true)
			await k.wait(1.4)
			k.lean(down, false)
			k.check("the stick pushed: down with the tube, and down he goes (%.0f m)" % p.position.y, not g.spy.on and p.position.y < -12.0)


## In the air the same button is the binoculars', as ever; over a flat bottom there is no room for the tube.
func _no_periscope() -> void:
	await _take(1)
	await k.tap("view", 0.6)
	await k.wait(0.4)
	k.check("in the air: the binoculars, as ever (%.1f times)" % g.spy.power, g.spy.on and g.spy.power > 4.0 and s.tube == null)
	await k.tap("view")
	var flat := Vector3.INF
	for i in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0)
		for far in range(400, 7000, 20):
			var q := sea + d * far
			if World.land(q.x, q.z) > -14.0 and World.land(q.x, q.z) < -10.5:
				flat = q
				break
		if flat.is_finite():
			break
	if flat.is_finite():
		_put_under(-6.0)
		p.position = Vector3(flat.x, -5.0, flat.z)
		await k.tap("view", 0.45)
		k.check("where the sea is flat it says so: %s" % str(g.hands.line[0]), "SHALLOW" in str(g.hands.line[0]) and not g.spy.on)


func _put_under(y: float) -> void:
	s.under = true
	s.by_itself = 0
	s.since = 5.0
	s.pitch = 0.0
	s._forget()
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
