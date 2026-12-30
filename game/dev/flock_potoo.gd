extends RefCounted
## The control test's part about POTOO (kit_potoo.gd): at its guns it stops and hangs there by itself, its left side to the place he looks at; round it, up and down; three guns and the missiles, and what
## each of them gives away; back at the sticks it stands in the air and flies off again. Whole sorties: the test pilot of the gunship (bot.gd: _gunner).

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit
var p: Craft


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.steer = 1
	Snd.opt.heli = 2
	await _take()
	await _hangs()
	await _round()
	await _top()
	_quiet()
	await _early()
	_quiet()
	await _shoots()
	_quiet()
	await _hides()
	_quiet()
	await _off_again()
	_quiet()
	await _hills()
	await _lost()
	Snd.opt.heli = 1


func _take() -> void:
	await k._take("potoo", 500.0)
	g = k.m.game
	s = g.kit
	p = g.player
	k.alone = false
	g.step_t = -9999.0
	for f in g.foes.duplicate():
		g.drop(f)
	await k.wait(0.3)


## Nobody else up there: the waves go on coming, and they shoot at whatever hangs still.
func _quiet() -> void:
	for f in g.foes.duplicate():
		if f.side == 1:
			g.drop(f)
	g.step_t = -9999.0
	g.hull = float(g.plane.hull)
	g.safe = 30.0


func _side_on() -> float:
	var to: Vector3 = (g.seats.spot - p.position) * Vector3(1, 0, 1)
	return (-p.att.x * Vector3(1, 0, 1)).normalized().dot(to.normalized())


func _hangs() -> void:
	var v := p.speed
	await k.shot("potoo_flies")
	await k.tap("seat")
	k.check("at its guns", g.seats.at == "guns" and s.hangs)
	for i in 240:
		await k.wait(0.1)
		if p.speed < 0.5 and _side_on() > 0.97:
			break
	k.check("from %d km/h it stops, hangs there (%.0f km/h), and has its left side to the place (%.2f)" % [int(v * 3.6), p.speed * 3.6, _side_on()], p.speed < 3.0 and _side_on() > 0.97 and p.hop_in)
	var far := Vector2(g.seats.spot.x - p.position.x, g.seats.spot.z - p.position.z).length()
	k.check("not too near and not too far (%d m)" % int(far), far > 400.0 and far < 1000.0)
	await k.shot("potoo_guns")
	var at := p.position
	await k.wait(3.0)
	k.check("hands off it stays where it is (%.1f m)" % at.distance_to(p.position), at.distance_to(p.position) < 3.0)


func _round() -> void:
	var at := p.position
	k.lean("right", true)
	await k.wait(5.0)
	k.lean("right", false)
	k.check("the left stick slides it round the place (%d m), and it goes on looking there (%.2f)" % [int(at.distance_to(p.position)), _side_on()], at.distance_to(p.position) > 60.0 and _side_on() > 0.9)
	await k.wait(2.5)
	at = p.position
	k.lean("up", true)
	await k.wait(3.0)
	k.lean("up", false)
	k.check("up: up (%d m)" % int(p.position.y - at.y), p.position.y - at.y > 20.0)
	await k.wait(1.5)


## Sat down too early: it says so, and what to do.
func _early() -> void:
	g.hands.line = ["", Pix.PAPER, 0.0]
	var f := g.spawn("flak", p.position + Vector3(4200.0, 0, 0), Vector3.FORWARD)
	f.settle()
	await k.wait(4.5)
	k.check("nobody in reach: %s" % g.hands.line[0], "FLY CLOSER" in str(g.hands.line[0]) and "4." in str(g.hands.line[0]))
	await k.shot("potoo_too_far")
	g.drop(f)


## No higher than the AC-130 goes: up there nobody could shoot back.
func _top() -> void:
	var y := p.position.y
	p.position.y = g.seats.spot.y + 1330.0
	k.lean("up", true)
	await k.wait(6.0)
	k.lean("up", false)
	k.check("it has a top: %d m over the place, the stick still up" % int(p.position.y - g.seats.spot.y), p.position.y - g.seats.spot.y < 1312.0 and p.position.y - g.seats.spot.y > 1200.0)
	p.position.y = y
	s.v = Vector3.ZERO
	await k.wait(1.5)


func _shoots() -> void:
	for i in 3:
		g.seats._take(i)
		g.seats.left[i] = Seats.GUNS[i].clip
		var it := g.spawn("panzer", g.seats.spot, Vector3.FORWARD)
		it.halt = 9999.0
		it.hp = 60.0
		await k.wait(0.3)
		k.put("fire", true)
		for n in 40:
			await k.wait(0.1)
			if not is_instance_valid(it) or not it.alive():
				break
		k.put("fire", false)
		k.check("the %s hits what is in its sight" % Seats.GUNS[i].name, not is_instance_valid(it) or not it.alive() or it.hp < 60.0)
		if is_instance_valid(it) and it.alive():
			g.drop(it)
		await k.wait(3.2)
	var tank := g.spawn("panzer", g.seats.spot + Vector3(14, 0, 6), Vector3.FORWARD)
	tank.halt = 9999.0
	var had := g.rack
	await k.tap("rocket")
	var closest := 9999.0
	k.check("a missile out of its mouth (%.0f left, the lips %.1f open)" % [g.rack, p.doors], g.rack < had - 0.5 and g.rockets.any(func(m: Missile) -> bool: return m.mine))
	for n in 90:
		await k.wait(0.1)
		for m: Missile in g.rockets:
			if m.mine and is_instance_valid(tank):
				closest = minf(closest, m.position.distance_to(tank.position))
		if not is_instance_valid(tank) or not tank.alive():
			break
	var left := tank.hp / tank.full if is_instance_valid(tank) and tank.alive() else 0.0
	k.check("and it finds the tank beside the sight (%d m at the nearest, %d%% of the tank left)" % [int(closest), int(left * 100.0)], left < 0.5)
	if is_instance_valid(tank) and tank.alive():
		g.drop(tank)
	await k.wait(4.0)


func _hides() -> void:
	var f := g.spawn("flak", g.seats.spot, Vector3.FORWARD)
	f.settle()
	for n in 80:
		await k.wait(0.1)
		if g.veil.now < 0.2:
			break
	f.knows = 0.0
	k.check("silent, %d m away: the flak doesn't see it (%.2f shows)" % [int(f.position.distance_to(p.position)), g.veil.now], not g.veil.sees(f, 1700.0))
	var shows := []
	for i in [0, 2]:
		g.seats._take(i)
		g.seats.left[i] = Seats.GUNS[i].clip
		k.put("fire", true)
		await k.wait(0.9)
		shows.append(g.veil.now)
		k.put("fire", false)
		await k.wait(6.0)
	k.check("the small gun gives away less than the big one (%.2f and %.2f)" % shows, shows[0] < shows[1] - 0.1 and shows[1] > 0.6)
	if is_instance_valid(f) and f.alive():
		g.drop(f)


func _off_again() -> void:
	await k.tap("seat")
	await k.wait(2.0)
	k.check("back at the sticks it stands in the air (%.0f km/h)" % (p.speed * 3.6), g.seats.at == "pilot" and p.speed < 8.0 and p.hop == 1 and p.hop_in)
	await k.shot("potoo_stands")
	var y := p.position.y
	await k.wait(2.0)
	k.check("and keeps its height (%.1f m)" % (p.position.y - y), absf(p.position.y - y) < 4.0)
	await k.tap("flap_up")
	for i in 260:
		await k.wait(0.1)
		if p.hop == 0 and p.speed > 70.0:
			break
	k.check("off again on its wing (%.0f km/h)" % (p.speed * 3.6), p.speed > 70.0 and g.state == "fly")


## Hanging over a mountain, sliding towards it: up over it.
func _hills() -> void:
	var best := Vector3.ZERO
	for i in 60:
		for n in 30:
			var q := g.field + Vector3(n * 260.0, 0, 0).rotated(Vector3.UP, TAU * i / 60.0)
			var y := World.solid_y(q.x, q.z)
			if y > best.y:
				best = Vector3(q.x, y, q.z)
	p.position = best + Vector3(700.0, 0, 0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z) + 110.0, best.y * 0.5)
	p.face(Vector3.LEFT)
	p.vel = Vector3.LEFT * 60.0
	p.speed = 60.0
	await k.tap("seat")
	var least := 999.0
	for i in 200:
		g.seats.spot = best + Vector3(-300.0, 0, 0)      # (it wants nearer, and the mountain is in the way)
		await k.wait(0.1)
		least = minf(least, p.position.y - World.solid_y(p.position.x, p.position.z))
	k.check("a mountain between it and the place: over it, %.0f m at the least" % least, least > 20.0 and g.state == "fly")
	await k.tap("seat")
	await k.wait(0.5)


func _lost() -> void:
	await k.tap("seat")
	await k.wait(1.0)
	g.safe = 0.0
	g._smash(p.position, false)
	await k.wait(2.0)
	await k.tap("fire")
	for i in 70:
		await k.wait(0.1)
		if g.state == "fly":
			break
	p = g.player
	await k.wait(1.0)
	k.check("shot down at the guns: a new one, he sits at the sticks", g.state == "fly" and g.seats.at == "pilot" and not s.hangs and g.world.air.is_finite())
