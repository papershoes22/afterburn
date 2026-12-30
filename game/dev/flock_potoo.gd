extends RefCounted
## The control test's part about POTOO (kit_potoo.gd): at its guns it flies right over the place by itself and hangs there, the guns under its belly; anywhere, up and down; the sight through straight down
## and out on the other side; three guns and the missiles, and what each of them gives away; back at the sticks it stands in the air and flies off again. Whole sorties: the test pilot of the gunship (bot.gd: _gunner).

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
	_quiet()
	await _looks()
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


## How far beside the place it hangs, and how steeply he looks down (degrees).
func _beside(q: Vector3) -> float:
	return Vector2(q.x - p.position.x, q.z - p.position.z).length()


func _steep() -> float:
	return rad_to_deg(asin(clampf(g.seats.look.z.y, -1.0, 1.0)))


func _hangs() -> void:
	var v := p.speed
	await k.shot("potoo_flies")
	await k.tap("seat")
	var place := g.seats.hub
	k.check("at its guns", g.seats.at == "guns" and s.hangs)
	for i in 500:
		await k.wait(0.1)
		if p.speed < 0.6 and _beside(place) < 12.0:
			break
	k.check("from %d km/h it flies over the place by itself and hangs there (%.0f km/h, %.0f m beside it)" % [int(v * 3.6), p.speed * 3.6, _beside(place)], p.speed < 3.0 and _beside(place) < 15.0 and p.hop_in)
	k.check("he looks straight down (%.0f degrees), %d m up" % [_steep(), int(p.position.y - place.y)], _steep() > 84.0 and p.position.y - place.y > 200.0)
	await k.wait(1.0)
	k.check("and so do the guns under its belly (%.0f degrees)" % rad_to_deg(-p.gun_pitch), p.gun_pitch < -1.35)
	await k.shot("potoo_guns")
	var at := p.position
	await k.wait(3.0)
	k.check("hands off it stays where it is (%.1f m)" % Vector2(at.x - p.position.x, at.z - p.position.z).length(), Vector2(at.x - p.position.x, at.z - p.position.z).length() < 3.0)


func _round() -> void:
	for way: String in ["right", "up", "left", "down"]:
		var at := p.position
		var b := g.seats.look
		k.lean(way, true)
		await k.wait(3.0)
		k.lean(way, false)
		var went := (p.position - at) * Vector3(1, 0, 1)
		var to: Vector3 = {"right": b.x, "left": -b.x, "up": b.y, "down": -b.y}[way]
		k.check("the left stick, %s: it slides that way in the picture (%d m, %.2f)" % [way, int(went.length()), went.normalized().dot((to * Vector3(1, 0, 1)).normalized())], went.length() > 50.0 and went.normalized().dot((to * Vector3(1, 0, 1)).normalized()) > 0.95)
		await k.wait(1.6)
		at = p.position
		await k.wait(1.0)
		k.check("let go: it stops and stays (%.1f m)" % at.distance_to(p.position), at.distance_to(p.position) < 4.0)
	var y := p.position.y
	k.put("flap_up", true)
	await k.wait(3.0)
	k.put("flap_up", false)
	k.check("%s: up (%d m)" % [Main.key("flap_up"), int(p.position.y - y)], p.position.y - y > 25.0)
	await k.wait(1.5)
	y = p.position.y
	k.put("flap_down", true)
	await k.wait(3.0)
	k.put("flap_down", false)
	k.check("%s: down (%d m)" % [Main.key("flap_down"), int(p.position.y - y)], p.position.y - y < -25.0)
	await k.wait(1.5)
	y = p.position.y
	await k.wait(2.0)
	k.check("and there it stays (%.1f m)" % (p.position.y - y), absf(p.position.y - y) < 2.0)


## The sight: a little each way goes a little each way in the picture, also through straight down. And what he looks at for longer, far away, it flies over to.
func _looks() -> void:
	g.seats.spot = Vector3(p.position.x, World.floor_y(p.position.x, p.position.z), p.position.z)
	await k.wait(0.2)
	var jumps := 0.0
	var last := g.seats.look
	for way: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		for i in 40:
			g.pad.aim_mouse = Vector2.ZERO
			var b := g.seats.look
			var was := g.seats.spot
			g.seats._look_below(way * 0.012)
			var went := g.seats.spot - was
			var d := Vector2(went.dot(b.x), went.dot(b.y))
			jumps = maxf(jumps, 1.0 - d.normalized().dot(way) if d.length() > 0.5 else 0.0)
			jumps = maxf(jumps, (b.x.angle_to(g.seats.look.x) - 0.06) * 10.0)
			last = b
	k.check("the sight goes where the stick says, through straight down as well (%.2f off at the worst)" % jumps, jumps < 0.15 and last.x.is_finite())
	var far := p.position + p.frame * Vector3(300.0, 0, -900.0)
	far.y = World.floor_y(far.x, far.z)
	g.seats.spot = far
	for i in 400:
		await k.wait(0.1)
		if p.speed < 1.0 and _beside(far) < 15.0:
			break
	k.check("he looks at something a kilometre away: it comes along and hangs over that (%.0f m beside it)" % _beside(far), _beside(far) < 20.0)
	await k.wait(1.0)


## Sat down too early: it says so, and what to do.
func _early() -> void:
	g.hands.line = ["", Pix.PAPER, 0.0]
	var f := g.spawn("flak", p.position + Vector3(7200.0, 0, 0), Vector3.FORWARD)
	f.settle()
	await k.wait(4.5)
	k.check("nobody in reach: %s" % g.hands.line[0], "FLY CLOSER" in str(g.hands.line[0]) and "7." in str(g.hands.line[0]))
	await k.shot("potoo_too_far")
	g.drop(f)


## No higher than the AC-130 goes: up there nobody could shoot back.
func _top() -> void:
	var y := p.position.y
	p.position.y = g.seats.spot.y + 1330.0
	k.put("flap_up", true)
	await k.wait(6.0)
	k.put("flap_up", false)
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
	p.position.y = g.seats.spot.y + 480.0
	s.over = p.position
	var f := g.spawn("flak", g.seats.spot, Vector3.FORWARD)
	f.settle()
	for n in 80:
		await k.wait(0.1)
		if g.veil.now < 0.2:
			break
	f.knows = 0.0
	k.check("silent, %d m away: the flak doesn't see it (%.2f shows)" % [int(f.position.distance_to(p.position)), g.veil.now], not g.veil.sees(f, 1700.0))
	var shows := []
	var knew := []
	for i in 3:
		g.seats._take(i)
		g.seats.left[i] = Seats.GUNS[i].clip
		g.seats.spot = f.position + Vector3(120, 0, 0)      # (beside it: it is to look up)
		f.knows = 0.0
		k.put("fire", true)
		var most := 0.0
		var sees := false
		for n in 25:
			await k.wait(0.1)
			most = maxf(most, g.veil.now)
			sees = sees or g.veil.sees(f, 1700.0)
		shows.append(most)
		knew.append(sees)
		k.put("fire", false)
		await k.wait(6.5)
	k.check("straight over a flak gun: it doesn't notice the 25 and the 40, but the 105 (it shows %.2f, %.2f, %.2f; %s)" % (shows + [str(knew)]), knew == [false, false, true] and shows[2] > 0.5)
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
		s.over = best + Vector3(-300.0, 0, 0)          # (it wants over there, and the mountain is in the way)
		g.seats.spot = s.over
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
