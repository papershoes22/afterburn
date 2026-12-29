extends RefCounted
## The control test's part about ROC (kit_roc.gd): how she floats in every way of steering, her guns, out in the small one and home again by button and by hand, what happens when one of them
## or she herself is lost, and how she comes home. How a whole sortie goes: the test pilot (bot_roc.gd).

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit


func run(test: RefCounted) -> void:
	k = test
	_where()
	for way in [1, 0, 2, 3]:
		Snd.opt.steer = way
		await _take()
		await _floats(["simple", "assisted", "full real", "circle"][way])
	Snd.opt.steer = 1
	await _take()
	await _hills()
	await _her_guns()
	for way in [1, 0, 2, 3]:
		Snd.opt.steer = way
		await _take()
		await _out_and_home(["simple", "assisted", "full real", "circle"][way])
	Snd.opt.steer = 1
	await _take()
	await _by_hand()
	await _alone()
	await _lost()
	await _she_falls()
	await _moors()
	Snd.opt.steer = 1


func _where() -> void:
	var it := Planes.find("roc")
	var no := Sorties.LIST.filter(func(q: Dictionary) -> bool: return Planes.why_not(it, q) != "").map(func(q: Dictionary) -> String: return q.id)
	k.check("no use only where he has to hide: %s" % str(no), "canyon" in no and not ["patrol", "gunboats", "leviathan", "runway", "arsenal", "power", "command"].any(func(id: String) -> bool: return id in no))
	k.check("the small one is in no hangar by itself", not Planes.fleet([]).any(func(p: Dictionary) -> bool: return p.id == "wren"))


func _take() -> void:
	await k._take("roc", 640.0)
	g = k.m.game
	s = g.kit
	k.alone = false
	g.step_t = -9999.0                                # (no wave of Endless comes)
	for f in g.foes.duplicate():
		g.drop(f)
	_fresh_air()
	await k.wait(0.3)


## Open sea: nothing in the way.
func _fresh_air(high := 1200.0) -> void:
	var free: Vector3 = k._sea()
	s.at = Vector3(free.x, high, free.z)
	s.yaw = -PI * 0.5 if free.y > 0.0 else PI * 0.5
	s.rise = 0.0
	s.spin = 0.0
	s.v = 50.0
	s.moored = false
	g.player.position = s.at
	s._show(g.player, 0.0)
	g.hull = float(g.plane.hull)
	g.aim.reset()


func _floats(way: String) -> void:
	var p := g.player
	k.check("%s: she floats, WREN is in her claw" % way, s.aboard() and s.young == 3 and p.moving.any(func(m: Dictionary) -> bool: return m.kind == "young" and (m.node as Node3D).visible))
	var y := p.position.y
	await k.wait(1.5)
	k.check("%s: hands off she keeps her height (%.1f m)" % [way, p.position.y - y], absf(p.position.y - y) < 3.0)
	if way == "assisted":
		await k.shot("roc_chase")
	var was: float = s.yaw
	if way != "circle":
		k.lean("right", true)
		await k.wait(2.5)
		k.lean("right", false)
	else:
		g.aim.yaw -= 0.9
		await k.wait(2.5)
	k.check("%s: to the right she turns to the right (%.0f degrees)" % [way, rad_to_deg(wrapf(was - s.yaw, -PI, PI))], wrapf(was - s.yaw, -PI, PI) > 0.10)
	y = p.position.y
	if way != "circle":
		k.lean("up", true)
		await k.wait(2.5)
		k.lean("up", false)
	else:
		g.aim.pitch = 0.4
		await k.wait(2.5)
	k.check("%s: up she climbs (%.0f m)" % [way, p.position.y - y], p.position.y - y > 10.0)
	if way == "circle":
		g.aim.pitch = 0.0
	var fast: float = s.v
	if way == "circle":
		p.lever = 1.0
	else:
		k.put("boost", true)
	await k.wait(3.5)
	k.put("boost", false)
	k.check("%s: more engine: faster (%.0f to %.0f km/h)" % [way, fast * 3.6, s.v * 3.6], s.v > fast + 4.0)
	if way == "circle":
		p.lever = 0.0
	else:
		k.put("less", true)
	fast = s.v
	await k.wait(6.0)
	k.put("less", false)
	k.check("%s: less: slower (%.0f to %.0f km/h), and nothing falls out of the sky" % [way, fast * 3.6, s.v * 3.6], s.v < fast - 8.0 and g.state == "fly")


func _hills() -> void:
	var best := Vector3.ZERO
	for i in 60:
		for n in 30:
			var q := g.field + Vector3(n * 260.0, 0, 0).rotated(Vector3.UP, TAU * i / 60.0)
			var y := World.solid_y(q.x, q.z)
			if y > best.y:
				best = Vector3(q.x, y, q.z)
	var way := Vector3(best.x - g.field.x, 0, best.z - g.field.z).normalized()
	s.at = best - way * 2400.0
	s.at.y = maxf(World.solid_y(s.at.x, s.at.z) + 160.0, best.y * 0.45)
	s.yaw = atan2(-way.x, -way.z)
	s.v = 70.0
	s.rise = 0.0
	s.spin = 0.0
	g.player.position = s.at
	s._show(g.player, 0.0)
	g.aim.reset()
	g.player.lever = 0.8
	var least := 999.0
	for i in 420:
		await k.wait(0.1)
		g.player.lever = 0.8
		least = minf(least, s.at.y - World.solid_y(s.at.x, s.at.z))
		if (best - s.at).dot(way) < -200.0:
			break
	k.check("straight at a mountain %.0f m high: her crew lifts her over it, %.0f m at the least" % [best.y, least], least > 25.0 and g.hull > float(g.plane.hull) - 1.0 and g.state == "fly")
	_fresh_air()


func _her_guns() -> void:
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	await k.wait(0.5)
	k.check("held: he sits at her first gun", g.seats.at == "bow" and s.aboard())
	await k.shot("roc_gun")
	k.put("fire", true)
	await k.wait(0.6)
	k.put("fire", false)
	k.check("and it shoots", g.shots.any(func(q: Shot) -> bool: return q.mine))
	var seen := [g.seats.at]
	for i in 7:
		await k.tap("seat")
		await k.wait(0.4)
		seen.append(g.seats.at)
		if g.seats.at in ["keel", "under"]:           # the two below: they look down, and shoot
			g.shots.clear()
			g.seats.shells.clear()
			var had := 0
			if g.seats.at == "keel":
				g.seats.pitch = -0.7
				await k.wait(0.3)
				await k.shot("roc_belly")
			k.put("fire", true)
			await k.wait(0.3)
			k.put("fire", false)
			k.check("%s: it looks down (%.1f), and shoots" % [Seats.DOMES[g.seats.at].name, g.seats.pitch], g.shots.size() + g.seats.shells.size() > had and (g.seats.at != "keel" or not g.seats.shells.is_empty()))
	k.check("tapped, from gun to gun, and back to the bridge: %s" % str(seen), seen == ["bow", "back", "port", "starboard", "stern", "keel", "under", "pilot"])
	var f := g.spawn("viper", s.at + Vector3(260, 30, 60), Vector3.FORWARD)
	f.hp = 400.0
	f.full = 400.0
	f.mode = "led"                                    # (it hangs beside her, and nobody has to aim ahead)
	for i in 60:
		f.position = s.at + Vector3(260, 30, 60)
		f.vel = s._her_speed()
		await k.wait(0.1)
	k.check("her crews shoot by themselves (%d of 400 left)" % int(f.hp), f.hp < 380.0)
	g.drop(f)
	# a bunker below her: only the heavy one can do anything about that
	var at := g.field + Vector3(300, 0, -900)
	at.y = World.floor_y(at.x, at.z)
	var walls: Foe = g.spawn("bunker", at, Vector3.FORWARD)
	s.at = at + Vector3(150, 600, 500)
	s.yaw = 0.0
	s.v = 20.0
	g.player.position = s.at
	g.player.lever = 0.0
	s._show(g.player, 0.0)
	g.choice.take(walls)
	k.put("fire", true)
	await k.wait(1.2)
	await k.shot("roc_broadside")
	for i in 60:
		await k.wait(0.1)
		if not is_instance_valid(walls) or walls.hp <= 0.0:
			break
	k.put("fire", false)
	k.check("the captain's trigger: her heavy gun breaks a bunker (%d of %d left)" % [int(maxf(walls.hp, 0.0)) if is_instance_valid(walls) else 0, 520], not is_instance_valid(walls) or walls.hp < walls.full * 0.4)
	if is_instance_valid(walls):
		g.drop(walls)
	g.choice.release(false)
	_fresh_air()


func _out_and_home(way: String) -> void:
	g.hull = 700.0
	var her := g.player
	await k.tap("seat")
	await k.wait(0.3)
	k.check("%s: he drops out: another plane, the same kit" % way, s.act == "drop" and g.plane.id == "wren" and g.kit == s and g.player != her and s.big == her and is_instance_valid(s.stand_in))
	if way == "assisted":
		await k.wait(0.3)
		await k.shot("roc_drops")
	await k.wait(2.4)
	k.check("%s: he flies (%.0f km/h), her claw is empty" % [way, g.player.speed * 3.6], s.act == "out" and g.player.speed > 120.0 and g.hull == float(g.plane.hull) and not her.moving.any(func(m: Dictionary) -> bool: return m.kind == "young" and (m.node as Node3D).visible))
	await k.wait(0.6)
	if way == "assisted":
		await k.shot("wren_chase")
	k.put("fire", true)
	await k.wait(0.3)
	k.put("fire", false)
	k.check("%s: his gun shoots, three missiles hang under him" % way, g.fired > 0 and g.rack >= 3.0)
	for i in 3:
		await k.tap("view")
		await k.wait(1.0)
		if way == "assisted":
			await k.shot("wren_" + g.view)
	k.check("%s: every view works out there" % way, g.view == "chase" and g.state == "fly")
	var from: Vector3 = s.at
	await k.wait(1.5)
	k.check("%s: she flies on by herself (%.0f m)" % [way, from.distance_to(s.at)], from.distance_to(s.at) > 30.0)
	g.hull = 20.0
	await k.tap("seat")
	k.check("%s: tapped again: they talk him in" % way, s.act == "hook")
	var t := 0.0
	while s.act == "hook" and t < 20.0:
		await k.wait(0.1)
		t += 0.1
		if way == "assisted" and absf(t - s.long - 0.5) < 0.06:
			await k.shot("roc_hook")
	k.check("%s: %.0f s later he is aboard, and she is as she was (%d of %d)" % [way, t, int(g.hull), int(g.plane.hull)], s.aboard() and g.plane.id == "roc" and g.player == her and absf(g.hull - 700.0) < 30.0 and s.stand_in == null)
	await k.wait(0.4)
	await k.tap("seat")
	k.check("%s: the small one is not ready yet" % way, s.aboard() and s.wait > 0.0)
	s.wait = 0.0
	await k.tap("seat")
	await k.wait(2.8)
	k.check("%s: then it is, and mended" % way, s.act == "out" and g.hull == float(g.plane.hull))


## Under the claw by himself.
func _by_hand() -> void:
	await k.tap("seat")
	await k.wait(8.0)
	var had := g.score
	var p := g.player
	for i in 80:
		if s.aboard():
			break
		p = g.player
		p.position = s._claw() + s._basis() * Vector3(0, -6.0 - 3.0 * (1.0 - i / 80.0), 60.0 - i * 1.0)
		p.speed = s.v + 12.0
		p.face(Vector3.FORWARD.rotated(Vector3.UP, s.yaw))
		p.vel = p.ahead() * p.speed
		g.aim.reset()
		await k.wait(0.03)
	k.check("by hand into the claw: %d points" % (g.score - had), s.aboard() and g.score - had >= 500)


## While he is away they go for her, and she defends herself.
func _alone() -> void:
	s.wait = 0.0
	await k.tap("seat")
	await k.wait(3.0)
	var f := g.spawn("viper", s.at + Vector3(300, 0, 200), Vector3.FORWARD)
	f.hp = 4000.0
	f.full = 4000.0
	f.mode = "led"
	var had: float = s.stand_in.hp
	for i in 80:
		await k.wait(0.1)
		if is_instance_valid(f):
			f.position = s.at + Vector3(280, 20, 160)
			f.vel = s._her_speed()
		g.player.position.y = maxf(g.player.position.y, 900.0)
	k.check("alone she shoots by herself (%d of 4000 left)" % int(f.hp), f.hp < 3950.0)
	for i in 6:
		var q := Shot.new()
		q.pos = s.at + Vector3(80, 0, 0)
		q.vel = Vector3(-900, 0, 0)
		q.life = 1.0
		q.dmg = 6.0
		q.mine = false
		g.shots.append(q)
	await k.wait(0.4)
	k.check("their bullets hit her (%d, then %d)" % [int(had), int(s.stand_in.hp)], s.stand_in.hp < had)
	g.drop(f)


func _lost() -> void:
	var jets := g.jets
	var had: int = s.young
	g.safe = 0.0
	g._smash(g.player.position, false)
	await k.wait(2.6)
	k.check("his WREN is lost: fished out, back aboard, no jet gone (%d, %d)" % [g.jets, s.young], s.aboard() and g.state == "fly" and g.jets == jets and s.young == had - 1 and g.plane.id == "roc")
	s.young = 0
	await k.tap("seat")
	await k.wait(0.3)
	k.check("none left: nobody drops out", s.aboard())
	s.young = 2
	s.wait = 0.0


func _she_falls() -> void:
	_fresh_air()
	await k.tap("seat")
	await k.wait(3.0)
	var jets := g.jets
	g.harm(s.stand_in, 9999.0, s.at, false)
	await k.wait(0.5)
	k.check("she is shot down while he is out: a jet is lost", g.state == "crash" and g.jets == jets - 1 and g.plane.id == "roc")
	await k.shot("roc_falls")
	await k.wait(1.5)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(0.5)
	k.check("and the air is still air (%s)" % str(g.world.air), g.world.air.is_finite())
	k.check("a new one comes, with three WRENs and a whole hull", g.state == "fly" and s.aboard() and s.young == 3 and g.hull == float(g.plane.hull) and g.player.visible)


## Home: she lies still over the runway.
func _moors() -> void:
	var b: Vector3 = s._berth_at()
	g.landing = true
	g.landed_ok = false
	s.young = 1
	g.hull = 500.0
	s.at = b + Vector3(0, 60, 260)
	s.yaw = 0.0
	s.v = 30.0
	g.player.position = s.at
	s._show(g.player, 0.0)
	await k.wait(0.3)
	await k.shot("roc_berth")
	k.put("less", true)
	for i in 260:
		await k.wait(0.1)
		if g.landed_ok:
			break
	k.put("less", false)
	await k.shot("roc_moored")
	k.check("she lies still over the runway: landed, mended, three WRENs again (%d, %d)" % [int(g.hull), s.young], g.landed_ok and g.hull == float(g.plane.hull) and s.young == 3)
	g.landing = false
	k.put("boost", true)
	await k.wait(3.0)
	k.put("boost", false)
	k.check("and off again", not g.player.wheels and s.v > 4.0)
