extends RefCounted
## The control test's part about EMPEROR, the trench and what lives there (kit_emperor.gd, kit_diver.gd, trench.gd, beasts.gd, beast.gd, the_eye.gd): in and out, the walls in all four ways of steering, all the way
## down, the sonar, the shock, needles and torpedoes, every one of the big ones with what it does and how one gets rid of it, the eye, lost at the bottom, DIPPER's limit, the log. --part flock --only emperor.

const WAYS: Array[String] = ["simple", "assisted", "full real", "AIM"]

var k: RefCounted
var g: Game
var s: Kit
var p: Craft
var me := Vector3.ZERO            # the middle of the trench


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.heli = 1
	var kept: Dictionary = (Snd.opt.deep as Dictionary).duplicate()
	Snd.opt.deep = {}
	# (--bits eye,kraken: only these)
	var bits: PackedStringArray = Main.args[Main.args.find("--bits") + 1].split(",") if Main.args.has("--bits") else PackedStringArray()
	for n in (int(Main.args[Main.args.find("--times") + 1]) if Main.args.has("--times") else 1) - 1:      # (--times 8: the bits so many times)
		for bit: String in bits:
			await call("_" + bit)
	for bit: Array in [["hangar", _hangar], ["in", _in_and_out], ["scope", _rudder_and_scope], ["walls", _all_walls], ["down", _all_the_way], ["sonar", _sonar], ["needles", _needles], ["wave", _meets_the_wave], ["shark", _shark], ["angler", _angler], ["kraken", _kraken], ["serpent", _serpent], ["small", _small_ones],
			["eye", _eye], ["lost", _lost], ["dipper", _dipper], ["sea", _any_sea], ["log", _log_page]]:
		if bits.is_empty() or bit[0] in bits:
			await (bit[1] as Callable).call()
	Snd.opt.deep = kept
	Snd.opt.steer = 1
	k.alone = false


func _take(way := 1, id := "emperor") -> void:
	Snd.opt.steer = way
	await k._take(id, 420.0)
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
	g.beasts.clear()
	g.beasts.story = true                            # (nobody but whom the check sends)
	g.beasts.found_now.clear()
	me = World.near(Vector3(Trench.AT.x, 0, Trench.AT.y), g.field)
	p.position = me + Vector3(0, 420, 900)
	p.lever = 0.8
	await k.wait(0.3)


## In the trench, that deep, looking that way along it.
func _put(d: float, z := 0.0, way := Vector3.FORWARD, off := 0.0) -> void:
	s.under = true
	s.by_itself = 0
	s.since = 5.0
	p.position = me + Vector3(Trench.mid(z, d) + off, -d, z)
	s.yaw = atan2(-way.x, -way.z)
	s.pitch = asin(clampf(way.normalized().y, -1, 1))
	s.fast = 50.0
	p.lever = 0.7
	p.spread = 1.0
	p.swing = 1.0
	p.vel = way * 50.0
	p.face(way.normalized())
	g.aim.look_at_dir(way.normalized())
	g.a_lag = p.frame
	g.b_lag = p.frame


func _until(what: Callable, secs: float) -> float:
	var t := 0.0
	while t < secs and not what.call():
		await k.wait(0.1)
		t += 0.1
	return t


func _hangar() -> void:
	k.m.title()
	await k.wait(1.6)
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "emperor":
			break
		await k.tap("right")
	k.check("EMPEROR stands in the hangar, and its card says what it can: %s" % k.m.game.plane.get("card", ""), k.m.game.plane.id == "emperor" and str(k.m.game.plane.get("card", "")).length() in range(8, 27))
	await k.wait(0.6)
	await k.shot("emperor_hangar")
	await k.tap("no")


func _in_and_out() -> void:
	await _take()
	await k.wait(0.6)
	k.check("in the air its screws are folded (%.2f)" % p.spread, p.spread < 0.05)
	await k.shot("emperor_flies")
	await k.tap("seat")
	var t := await _until(func() -> bool: return s.under, 16.0)
	k.check("the button: it dives in by itself (%.0f s), whole" % t, s.under and g.hull >= g.plane.hull - 0.5)
	await k.wait(1.6)
	k.check("under water they swing out (%.2f)" % p.spread, p.spread > 0.8)
	await k.shot("emperor_in")
	_put(20.0, 600.0)
	p.position = me + Vector3(1500, -30, 600)         # beside the trench: an ordinary sea
	await k.wait(3.0)
	k.check("beside the trench the floor holds it as ever (%.0f m)" % -p.position.y, p.position.y > -68.0)
	_put(12.0, 600.0, Vector3(0, 0.6, -1))
	k.lean("up" if not Snd.opt.invert else "down", true)
	t = await _until(func() -> bool: return not s.under, 8.0)
	k.lean("up" if not Snd.opt.invert else "down", false)
	await k.wait(1.5)
	k.check("pulled up at the surface it leaps out (%.1f s), and flies (%d m, %d m/s)" % [t, int(p.position.y), int(p.speed)], not s.under and g.state == "fly" and p.position.y > 8.0)


## The nose at the wall, held there, in every way of steering: it turns off by itself, and nothing happens to it.
func _walls(way: int) -> void:
	await _take(way)
	var least := 1e9
	var worst := 1e9
	for d: float in [180.0, 1400.0, 2300.0, 6050.0]:
		for to: Vector3 in [Vector3.RIGHT, Vector3(-1, -0.4, 0.3)]:
			_put(d, 300.0, to.normalized())
			p.lever = 1.0
			for i in 34:
				if way == 3:
					g.aim.look_at_dir(to.normalized())
				await k.wait(0.1)
				least = minf(least, Trench.room(p.position))
				worst = minf(worst, Trench.room(g.cam.position))
	k.check("%s: straight at the walls, eight times: never nearer than %.1f m, whole (%d)" % [WAYS[way], least, int(g.hull)], least > 1.0 and g.hull >= g.plane.hull - 0.5)
	k.check("%s: and the eye is never inside the rock (%.1f m)" % [WAYS[way], worst], worst > 0.3)
	if way == 3:
		await k.shot("emperor_wall")


func _all_walls() -> void:
	for way in 4:
		await _walls(way)


## THE LOG: from the list of missions, and from the pause under water.
func _log_page() -> void:
	Snd.opt.deep = {"shoal": 40, "shark": 780, "kraken": 3300, "serpent": 6400, "eye": 10935, "jelly": 420}
	var m: Main = k.m
	m.title()
	await k.wait(1.6)
	var which := 0
	while Sorties.LIST[which].id != "dive":
		which += 1
	m.screens.show_sorties(which)
	await k.wait(0.5)
	await k.shot("log_list")
	await k.tap("next")
	k.check("THE TRENCH's entry leads to the log (%s, %d lines)" % [m.screens.page, m.screens.items.size()], m.screens.page == "log" and m.screens.items.size() == Beasts.LOG.size())
	for i in Beasts.LOG.size():
		await k.wait(0.5)
		if i in [0, 3, 4, 6, 7, 9, 11]:
			await k.shot("log_%s" % Beasts.LOG[i][0])
		await k.tap("down")
	k.check("what he hasn't found has no name there (%s, %s)" % [m.screens.items[1], m.screens.items[4]], m.screens.items[1] == "? ? ?" and m.screens.items[4] == "MEGALODON")
	await k.tap("no")
	k.check("back to the list, at the same mission", m.screens.page == "sorties" and m.screens.first + m.screens.sel == which)
	await _take()
	_put(500.0)
	await k.wait(0.4)
	m.pause(true)
	await k.wait(0.4)
	k.check("and under water it stands in the pause as well (%s)" % ", ".join(m.screens.items), "THE LOG" in m.screens.items)
	m.screens.show_log("pause")
	await k.wait(0.5)
	await k.tap("no")
	k.check("back to the pause", m.screens.page == "pause")
	m.pause(false)


func _all_the_way() -> void:
	await _take()
	_put(60.0, 1500.0, Vector3(0, -0.9, -0.4))
	p.lever = 1.1
	var t := 0.0
	var zones := {}
	var next := 200.0
	while t < 150.0 and -p.position.y < 10800.0:
		var to := Trench.way_on(p.position)
		if Vector2(to.x, to.z).length() > 0.08:
			s.yaw = rotate_toward(s.yaw, atan2(-to.x, -to.z), 0.12)
		s.pitch = move_toward(s.pitch, asin(clampf(to.y, -1.0, 1.0)), 0.08)
		await k.wait(0.1)
		t += 0.1
		zones[str(g.beasts.toast[0]) if not g.beasts.toast.is_empty() else ""] = true
		if -p.position.y > next:
			await k.shot("emperor_down_%d" % int(next))
			next = {200.0: 700.0, 700.0: 1500.0, 1500.0: 3000.0, 3000.0: 4500.0, 4500.0: 6100.0, 6100.0: 8000.0, 8000.0: 10300.0}.get(next, 99999.0)
	k.check("with everything it has, nose down: %.0f m in %.0f s, whole (%d)" % [-p.position.y, t, int(g.hull)], -p.position.y > 10700.0 and g.hull >= g.plane.hull - 0.5)
	k.check("every zone has said its name on the way (%s)" % str(zones.keys().filter(func(q: String) -> bool: return "ZONE" in q or "ABYSS" in q)), zones.has("TWILIGHT ZONE") and zones.has("MIDNIGHT ZONE") and zones.has("THE ABYSS") and zones.has("HADAL ZONE"))
	await k.wait(4.0)
	k.check("the bottom holds it (%.0f m down, %.1f m over the ground)" % [-p.position.y, Trench.room(p.position)], -p.position.y < 10936.0 and Trench.room(p.position) > 1.0)
	await k.shot("emperor_bottom")


func _sonar() -> void:
	await _take()
	_put(2300.0, 0.0)
	var b := g.beasts.hatch("whale", p.position + Vector3(0, 0, -260))
	await k.wait(0.3)
	b.known = 0.0
	await k.tap("seat")
	k.check("the button: the sonar's wave runs (%.0f m)" % s.ping_r, s.ping_r > 10.0)
	await k.wait(0.45)
	await k.shot("emperor_ping")
	await k.wait(0.9)
	k.check("who lives there answers", b.known > 5.0 and s.back >= 1)
	var r: float = s.ping_t
	await k.tap("seat")
	k.check("the next one has to wait (%.1f s)" % r, r > 0.0)
	await k.wait(2.0)
	k.check("and the wave is over some time", s.ping_r <= 0.0)


func _needles() -> void:
	await _take()
	_put(3300.0, 0.0)
	var b := g.beasts.hatch("shark", p.position + Vector3(0, 0, -120))
	b.way = Vector3.RIGHT
	b.known = 99.0
	var hp := b.hp
	k.put("fire", true)
	for i in 24:
		var to := b.position - p.position
		s.yaw = atan2(-to.x, -to.z)
		s.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
		b.act_t = 0.0
		await k.wait(0.1)
		if i == 8:
			await k.shot("emperor_needles")
	k.put("fire", false)
	k.check("the needle gun hits what is before it (%d of %d left)" % [int(b.hp), int(hp)], b.hp < hp - 40.0)
	k.check("and it isn't the plane's own gun", g.shots.is_empty())
	k.put("fire", true)
	await _until(func() -> bool: return s.hot_out, 12.0)
	k.put("fire", false)
	k.check("held too long it gets too hot", s.hot_out)
	hp = b.hp
	_put(3300.0, 0.0)
	b.position = p.position + Vector3(20, 0, -230)
	b.known = 99.0
	await k.wait(0.3)
	k.check("whoever is before him is framed for it", s.prey == b)
	await k.tap("rocket")
	k.check("a torpedo for it is on its way", s.eels.size() == 1)
	for i in 120:
		b.act_t = 0.0
		await k.wait(0.1)
		if s.eels.is_empty():
			break
	k.check("and it finds it (%d of %d left)" % [int(b.hp), int(hp)], b.hp < hp - 200.0)
	g.beasts.clear()
	g.beasts.story = true


## What it shares with DIPPER: the rudder, also when it creeps, and the periscope, from as deep as it comes up for it.
func _rudder_and_scope() -> void:
	await _take(2)
	for slow: bool in [false, true]:
		_put(900.0, 0.0)
		if slow:
			p.lever = 0.0
			s.fast = 10.0
		else:
			p.lever = 0.5
		await k.wait(0.3)
		var was: float = s.yaw
		if k.pad:
			k.lean("right", true, k.LOOK)
		else:
			k.put("rud_right", true)
		await k.wait(0.8)
		if k.pad:
			k.lean("right", false, k.LOOK)
		else:
			k.put("rud_right", false)
		k.check("the rudder alone, %s: %.0f degrees in 0.8 s" % ["creeping" if slow else "swimming", rad_to_deg(-wrapf(s.yaw - was, -PI, PI))], wrapf(s.yaw - was, -PI, PI) < -0.28)
	_put(900.0, 0.0)
	await k.wait(0.2)
	await k.tap("view", 0.6)
	k.check("nine hundred metres down there is no periscope: %s" % str(g.hands.line[0]), "TOO DEEP" in str(g.hands.line[0]) and not s.scope_is.goes and not g.spy.on)
	_put(120.0, 0.0)
	p.lever = 0.8
	await k.wait(0.2)
	await k.tap("view", 0.6)
	var t := await _until(func() -> bool: return g.spy.on and s.scope_is.up >= 1.0, 20.0)
	k.check("from a hundred and twenty it comes up for it (%.1f s, %.1f m down)" % [t, -p.position.y], g.spy.on and absf(p.position.y + 9.5) < 2.5 and g.cam.position.y > 1.0)
	await k.shot("emperor_scope")
	await k.tap("view")
	await k.wait(0.5)
	k.check("and down with it again", not g.spy.on and g.cam.position.y < 0.0 and s.under)


## Hands off it bites him in the end; the shock drives it off; hurt enough it leaves for good.
func _shark() -> void:
	await _take()
	g.safe = 0.0
	_put(760.0, 0.0)
	p.lever = 0.4
	var b := g.beasts.hatch("shark", p.position + Vector3(90, 0, -160))
	b.act_t = 5.0
	var hull := g.hull
	var t := await _until(func() -> bool: return b.act == "strike", 25.0)
	k.check("MEGALODON goes round him, and then it comes (%.0f s)" % t, b.act == "strike")
	await _until(func() -> bool: return b.position.distance_to(p.position) < 45.0 or b.act != "strike", 6.0)
	await k.shot("beast_shark")
	t = await _until(func() -> bool: return g.hull < hull - 20.0, 60.0)
	k.check("whoever just swims on gets bitten (%d of %d, %.0f s)" % [int(g.hull), int(hull), t], g.hull < hull - 20.0)
	g.hull = g.plane.hull
	await _until(func() -> bool: return b.act == "strike" and b.reach_to(p.position) < 72.0, 40.0)      # (the shock reaches 78 m)
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	k.check("the button held: a shock, and it turns off (%s)" % b.act, b.act == "shy" and s.shock_t > 5.0)
	await k.shot("beast_shock")
	var score := g.score
	g.harm(b, b.hp - b.full * 0.25, b.position)
	await k.wait(0.3)
	k.check("hurt enough it goes for good, and that counts (+%d)" % (g.score - score), b.leaves and g.score > score + 2000)
	k.check("and it stands in the log", Beasts.found("shark"))
	await k.wait(1.0)
	g.harm(b, 9999.0, b.position)
	await k.wait(1.5)
	k.check("killed it sinks, and is nobody's target any more", b.dying > 0.0 and not b in g.foes and b in g.falling)


func _angler() -> void:
	await _take()
	g.safe = 0.0
	_put(1600.0, 0.0)
	p.lever = 0.0
	s.fast = 9.0
	var b := g.beasts.hatch("angler", p.position + Vector3(0, 6, -170))
	b.way = Vector3.BACK
	await k.wait(1.2)
	k.check("LANTERN JAW: only its lamp gives it away (nobody can pick it yet)", b.shut or b.position.distance_to(p.position) < 60.0)
	await k.shot("beast_lantern")
	var hull := g.hull
	p.lever = 0.5
	var t := await _until(func() -> bool: return b.act == "strike", 30.0)
	k.check("near its lamp it lunges (%.0f s, %.0f m)" % [t, b.lure.distance_to(p.position)], b.act == "strike")
	await k.wait(0.45)
	await k.shot("beast_angler")
	await _until(func() -> bool: return g.hull < hull - 20.0 or b.act == "roam", 9.0)
	k.check("and bites (%d of %d)" % [int(g.hull), int(hull)], g.hull < hull - 20.0)
	p.lever = 1.1
	s.yaw = PI
	t = await _until(func() -> bool: return b.position.distance_to(p.position) > 200.0, 20.0)
	k.check("whoever swims for it gets away (%.0f m)" % b.position.distance_to(p.position), b.position.distance_to(p.position) > 190.0)


func _kraken() -> void:
	await _take()
	g.safe = 0.0
	_put(3300.0, 0.0)
	p.lever = 0.3
	var b := g.beasts.hatch("kraken", p.position + Vector3(40, 10, -150))
	b.act_t = 2.0
	var t := await _until(func() -> bool: return b.act == "hold", 25.0)
	k.check("THE KRAKEN takes hold of him (%.0f s)" % t, b.act == "hold")
	await k.wait(1.4)
	await k.shot("beast_kraken")
	var hull := g.hull
	p.lever = 1.0
	await k.wait(1.5)
	k.check("held, he gets nowhere (%.0f m/s) and it costs him (%d of %d)" % [p.speed, int(g.hull), int(hull)], p.speed < 12.0 and g.hull < hull - 4.0)
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	k.check("the shock: it lets go (%s)" % b.act, b.act == "shy")
	await k.wait(0.8)
	await k.shot("beast_ink")
	await k.wait(2.0)
	k.check("and he swims again (%.0f m/s)" % p.speed, p.speed > 40.0)
	b.leaves = false
	b._do("hold")
	b.position = p.position + Vector3(0, 0, -20)
	b.hp = b.full
	for i in 60:
		k.lean("left" if i % 2 == 0 else "right", true)
		await k.wait(0.12)
		k.lean("left" if i % 2 == 0 else "right", false)
		await k.wait(0.04)
		if b.act != "hold":
			break
	k.check("without it: shaken left and right it lets go as well (%s)" % b.act, b.act == "shy")


## Whoever swims towards it: the wave doesn't miss him, however the pictures fall.
func _meets_the_wave() -> void:
	await _take()
	_put(2300.0, 0.0)
	p.lever = 0.0
	s.fast = 9.0
	var b := g.beasts.hatch("shark", p.position + Vector3(0, 0, -300))
	var heard := 0
	for n in 16:
		b.position = p.position + Vector3(0, 0, -170.0 - n * 3.7)
		b.known = 0.0
		s.ping_t = 0.0
		s._ping()
		for i in 60:
			await k.m.get_tree().process_frame
			b.position.z += 110.0 * g.step_dt - 0.0
			if b.known > 0.0:
				heard += 1
				break
			if b.position.distance_to(p.position) < 40.0:
				break
	k.check("the sonar hears everybody who comes straight at it: %d times of 16" % heard, heard == 16)


func _serpent() -> void:
	await _take()
	g.safe = 0.0
	_put(6300.0, 0.0)
	p.lever = 0.0
	s.fast = 9.0
	var b := g.beasts.hatch("serpent", p.position + Vector3(20, 90, -120))
	var least := 1e9
	for i in 160:
		await k.wait(0.1)
		least = minf(least, b.reach_to(p.position))
		if i in [40, 80, 120]:
			await k.shot("beast_serpent_%d" % i)
	k.check("THE SERPENT swims its rounds close by (%.0f m), and means him no harm (%s)" % [least, b.act], least < 115.0 and b.act == "roam" and g.hull > g.plane.hull - 20.0)
	var bent := 0.0
	for i in range(1, 23):
		bent = maxf(bent, (b.line[i] - b.line[i - 1]).angle_to(b.line[i + 1] - b.line[i]))
	k.check("its back bends, and never breaks (%.0f degrees)" % rad_to_deg(bent), bent > 0.05 and bent < 1.3)
	await _until(func() -> bool: return b.position.distance_to(p.position) < 135.0, 120.0)      # (its ears reach 170 m, and it doesn't come that near on every round)
	var off := b.position.distance_to(p.position)
	await k.tap("seat")
	await k.wait(1.0)
	k.check("called from close by (%.0f m) it turns on him (%s)" % [off, b.act], b.act == "strike" or b.tries > 0)
	if b.act != "strike" and b.tries == 0:
		print("AB      ping again in %.1f, wave %.0f m from %.0f m, heard %.1f, safe %.1f, stunned %.1f, deep %s, leaves %s, others %s, act_t %.1f, at %.0f m (he %.0f), %s" % [s.ping_t, s.ping_r, s.ping_at.distance_to(p.position), b.known, g.safe, b.stunned, s.deep(), b.leaves, g.beasts.somebody_else(b), b.act_t,
			-b.position.y, -p.position.y, str(g.hands.line)])
	k.check("both big ones are in the log (%d)" % Beasts.how_many(), Beasts.found("serpent"))


func _small_ones() -> void:
	await _take()
	for q: Array in [["shoal", 45.0], ["manta", 90.0], ["whale", 130.0], ["jelly", 460.0], ["string", 1200.0], ["bones", 3890.0], ["isopod", Trench.FLOOR]]:
		g.beasts.clear()
		g.beasts.story = true
		g.beasts.found_now.clear()
		var d: float = q[1]
		_put(d - (0.0 if d < Trench.FLOOR else 45.0), 0.0)
		p.lever = 0.0
		s.fast = 9.0
		var at := p.position + Vector3(0, -4, {"shoal": -55.0, "manta": -50.0, "whale": -75.0, "jelly": -130.0, "string": -110.0, "bones": -60.0, "isopod": -60.0}[q[0]])
		if q[0] == "bones":
			g.beasts.laid = true
			g.beasts.slots.append({"what": "bones", "d": d, "at": Vector3.ZERO, "z": 0.0, "side": 1.0, "n": null, "done": false})
			await k.wait(0.3)
			at = g.beasts.slots[0].at
			p.position = at + Vector3(-34, 12, 26)
			s.yaw = atan2(-(at.x - p.position.x), -(at.z - p.position.z))
			g.a_lag = Basis(Vector3.UP, s.yaw)
			g.b_lag = g.a_lag
		else:
			g.beasts.laid = true
			g.beasts.put(q[0], d, 0.0, 0.0, at)
		await k.wait(1.6)
		await k.shot("small_%s" % q[0])
		await k.wait(0.8)
		k.check("%s is there, and in the log" % Beasts.title(q[0]), q[0] in g.beasts.found_now and Beasts.found(q[0]))


func _eye() -> void:
	await _take()
	g.safe = 0.0
	g.beasts.laid = true
	g.beasts.things()
	_put(10790.0, 190.0, Vector3(0, -0.25, -1))
	p.lever = 0.1
	s.fast = 12.0
	await k.wait(1.0)
	var e := g.beasts.eye
	k.check("something lies at the bottom, and it sleeps", e != null and not e.awake and e.open < 0.05)
	await k.shot("eye_asleep")
	await k.tap("seat")
	await k.wait(1.6)
	k.check("called with the sonar it wakes", e.awake)
	for i in 34:
		await k.wait(0.1)
		p.position = me + Vector3(Trench.mid(170.0, 10800.0), -10800.0, 170.0)
		s.yaw = 0.0
		s.pitch = -0.35
		g.hull = g.plane.hull
	await k.shot("eye_open")
	k.check("it is open, and looks at him (%.2f, %.0f degrees off)" % [e.open, rad_to_deg(e.gaze.angle_to(p.position - e.position))], e.open > 0.8)
	var hull := g.hull
	for i in 120:
		await k.wait(0.1)
		p.position = me + Vector3(Trench.mid(120.0, 10760.0), -10760.0, 120.0)
		s.pitch = -0.2
		s.yaw = 0.0
		if i == 60:
			await k.shot("eye_arms")
		if g.hull < hull - 5.0:
			break
	k.check("then its arms come for him (%d of %d)" % [int(g.hull), int(hull)], g.hull < hull - 5.0)
	g.hull = g.plane.hull
	var far := 0.0
	g.safe = 99.0
	_put(10350.0, 0.0)
	for i in 80:
		await k.wait(0.1)
		p.position = me + Vector3(Trench.mid(0.0, 10350.0), -10350.0, 0.0)
		for a in e.arms:
			far = maxf(far, (a.tip as Vector3).y - e.position.y)
	k.check("no higher than it can reach (%.0f m)" % far, far < TheEye.FAR + 40.0)
	k.check("and it is in the log: %d of %d" % [Beasts.how_many(), Beasts.LOG.size()], Beasts.found("eye"))


## Lost at the bottom: one sees it there, and the next one comes down to him.
func _lost() -> void:
	await _take()
	_put(5000.0, 0.0)
	await k.wait(0.5)
	g.safe = 0.0
	g.hit_me(9999.0, p.position, true, "a test")
	await k.wait(0.5)
	k.check("lost 5,000 m down: the eye stays there (%.0f m), nobody ejects" % -g.cam.position.y, g.state == "crash" and g.cam.position.y < -4500.0 and g.world.deep)
	await k.shot("emperor_lost")
	await k.wait(1.6)
	await k.tap("fire")
	await _until(func() -> bool: return g.state == "fly", 8.0)
	await k.wait(0.8)
	k.check("the next one is sent down to him (%.0f m), whole" % -p.position.y, g.state == "fly" and s.under and p.position.y < -4500.0 and Trench.room(p.position) > 5.0 and g.hull >= g.plane.hull - 1.0)


func _dipper() -> void:
	for way: int in [1, 2]:
		await _take(way, "dipper")
		g.safe = 0.0
		_put(3850.0, 0.0, Vector3(0, -0.8, -0.6))
		p.lever = 1.0
		for i in 90:
			s.pitch = minf(s.pitch, -0.6) if -p.position.y < 3930.0 or way == 2 else s.pitch
			await k.wait(0.1)
		if way == 1:
			k.check("DIPPER goes down to its limit and no further (%.0f m), whole (%d)" % [-p.position.y, int(g.hull)], -p.position.y > 3900.0 and -p.position.y < 4012.0 and g.hull >= g.plane.hull - 0.5)
			await k.shot("dipper_4000")
		else:
			k.check("in full real nobody holds it: %.0f m, and the water presses it in (%d)" % [-p.position.y, int(g.hull)], -p.position.y > 4010.0 and g.hull < g.plane.hull - 1.0)


## An ordinary sea is no desert either.
func _any_sea() -> void:
	await _take(1, "dipper")
	g.beasts.story = false
	var at := Vector3.INF
	for n in 9000:
		var q := g.field + Vector3(900.0 + n * 1.1, 0, 0).rotated(Vector3.UP, n * 2.39996)
		if World.land(q.x, q.z) < -18.0 and World.land(q.x, q.z) > -30.0 and World.land(q.x + 200.0, q.z) < -16.0:
			at = q
			break
	s.under = true
	s.since = 5.0
	s.pitch = 0.0
	s.fast = 22.0
	p.lever = 0.2
	p.position = Vector3(at.x, -12.0, at.z)
	s.yaw = -PI * 0.5
	var most := 0
	var weeds := 0
	for i in 100:
		await k.wait(0.1)
		most = maxi(most, g.beasts.reefs.size())
		weeds = maxi(weeds, g.beasts.kelp.multimesh.visible_instance_count if g.beasts.kelp else 0)
		if i in [50, 90]:
			await k.shot("sea_%d" % i)
	k.check("in any sea: shoals (%d) and kelp (%d strands)" % [most, weeds], most >= 1)
	s.by_itself = 1
	await _until(func() -> bool: return not s.under, 12.0)
	await k.wait(1.0)
	k.check("out of the water, all of it is gone", g.beasts.reefs.is_empty() and (g.beasts.kelp == null or not g.beasts.kelp.visible))
