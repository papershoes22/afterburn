extends "res://dev/flock_boats.gd"
## CORMORANT, checked by --part flock --only cormorant: the torpedo and its sight, the camera that follows it, six guns, the torque in every way of steering, and a runway in pieces.


func run(test: RefCounted) -> void:
	k = test
	await _hangar()
	await _sight()
	await _runs()
	await _breaks()
	await _follows()
	await _six_guns()
	for steer in 4:
		await _pulls(steer)
	await _half_a_strip()
	Snd.opt.steer = 1
	k.alone = false


func _hangar() -> void:
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "cormorant":
			break
		await k.tap("right")
	k.check("CORMORANT stands in the hangar", k.m.game.plane.id == "cormorant")
	var p := Planes.find("cormorant")
	k.check("its line fits (%d of 158 points)" % Pix.wide(p.card), Pix.wide(p.card) < 158)
	await k.wait(0.6)
	await k.shot("hangar_cormorant")
	await k.tap("no")


func _sight() -> void:
	await _new("cormorant", 1)
	_put(0, 120, 100)
	k.check("it begins with the guns in hand (%s)" % g.kit.first_arm(), g.arm == "missile" and g.kit.first_arm() == "GUNS" and int(g.load_now.fish) == 1)
	await k.tap("rocket")
	k.check("the release button takes the torpedo in hand, and lets nothing go", g.arm == "bomb" and g.kind == "fish" and int(g.load_now.fish) == 1 and g.kit.fish.is_empty())
	k.check("from 120 m: too high (%s)" % g.kit.words(), g.kit.run.no == "TOO HIGH")
	_put(0, 40, 150)
	await k.wait(0.15)
	k.check("at 540 km/h: too fast (%s)" % g.kit.words(), g.kit.run.no == "TOO FAST")
	_put(0, 40, 95)
	await k.wait(0.15)
	k.check("40 m, 340 km/h: right (%s)" % g.kit.words(), g.kit.run.no == "" and g.kit.who == "")
	var f := _ship("lander_x", 900, 0, 0.0)
	_put(0, 40, 95)
	await k.wait(0.25)
	k.check("a landing ship ahead: the sight says so (%s)" % g.kit.words(), g.kit.who == f.t.title and g.kit.ring.distance_to(f.position) < 5.0)
	g.banner_t = 0.0
	await k.wait(0.1)
	await k.shot("fish_sight")
	g.set_view("cockpit")
	await k.wait(1.1)
	_put(0, 40, 95)
	await k.wait(0.3)
	await k.shot("fish_sight_cockpit")
	g.set_view("chase")
	await k.wait(1.1)
	_put(0, 95, 95)
	await k.wait(0.3)
	await k.shot("fish_too_high")
	f.position += way.cross(Vector3.UP) * 260.0
	f.vel = way.cross(Vector3.UP) * -12.0
	await k.tap("swap")
	k.check("next weapon: iron bombs", g.arm == "bomb" and g.kind == "iron")
	await k.tap("swap_back")
	await k.tap("swap_back")
	k.check("and back past the torpedo to the guns", g.arm == "missile")
	await k.tap("swap_back")
	await k.tap("swap_back")
	await k.tap("swap_back")
	k.check("all the way round: the torpedo again", g.arm == "bomb" and g.kind == "fish")
	_clear()


## One in the water for each kind of ship, standing and sailing across.
func _runs() -> void:
	for q: Array in [["lander_x", 0.0], ["freighter_x", 14.0], ["destroyer", 0.0], ["gunboat", 0.0]]:
		g._like_new()
		var f := _ship(q[0], 950, 0, q[1])
		f.mode = "sail"
		f.goal = f.position + f.ahead() * 4000.0
		f.vel = f.ahead() * float(q[1])
		var full := f.full
		_put(0, 38, 95)
		g.arm = "bomb"
		g.kind = "fish"
		await k.wait(0.2)
		if float(q[1]) > 0.0:                         # on to the gold ring
			for i in 5:
				var to: Vector3 = g.kit.ring - g.player.position
				g.player.face(Vector3(to.x, 0, to.z).normalized())
				await k.wait(0.12)
		k.check("%s: the sight is red (%s)" % [f.t.title, g.kit.words()], g.kit.who == f.t.title)
		var score := g.score
		await k.tap("rocket")
		k.check("it falls", g.kit.fish.size() == 1 and int(g.load_now.fish) == 0 and g.arm == "missile")
		var t: TinFish = g.kit.fish[0]
		var dry: float = await _until(func() -> bool: return t.in_it, 6.0)
		k.check("into the water after %.1f s, and up to its depth" % dry, dry > 0.5)
		_put(-900, 400, 120)                          # (out of the way of what they shoot)
		var hit: float = await _until(func() -> bool: return g.kit.fish.is_empty(), 40.0)
		var left := f.hp / full if is_instance_valid(f) and f.alive() else 0.0
		if q[0] == "destroyer":
			k.check("%.0f s later: badly hurt, still afloat (%d%% left)" % [hit, int(left * 100.0)], left > 0.10 and left < 0.40)
		else:
			k.check("%.0f s later: sunk, %d points" % [hit, g.score - score], left == 0.0 and g.score > score or f.t.pts == 0)
		k.check("it counts as a hit", g.bombs_in > 0 and g.bombs_out >= g.bombs_in)
		_clear()
		g.falling.clear()


func _breaks() -> void:
	for q: Array in [["TOO HIGH", 140.0, 95.0, 0.0], ["TOO FAST", 40.0, 160.0, 0.0], ["TOO STEEP", 30.0, 100.0, -45.0]]:
		g._like_new()
		g.feed.clear()
		_put(0, q[1], q[2], q[3])
		g.arm = "bomb"
		g.kind = "fish"
		await k.wait(0.05)
		_put(0, q[1], q[2], q[3])
		g.kit.release()
		_put(0, 500, 120)
		await _until(func() -> bool: return g.kit.fish.is_empty(), 9.0)
		k.check("%s: it breaks up, and he is told" % q[0], g.kit.fish.is_empty() and _said("BROKE UP: %s" % q[0]))
	g._like_new()
	g.feed.clear()
	var land := g.field
	g.player.position = land + Vector3(300, 60, 0)
	g.player.position.y = World.solid_y(g.player.position.x, g.player.position.z) + 60.0
	g.player.face(Vector3.RIGHT)
	g.player.vel = Vector3.RIGHT * 90.0
	g.arm = "bomb"
	g.kind = "fish"
	g.kit.release()
	_put(0, 500, 120)
	await _until(func() -> bool: return g.kit.fish.is_empty(), 9.0)
	k.check("over land: gone, and he is told", _said("BROKE UP: NO WATER"))
	g._like_new()                                     # towards the shore: it goes off there
	_put(0, 40, 95)
	var shore := way
	for i in 24:
		var d := way.rotated(Vector3.UP, i * TAU / 24.0)
		for far in range(500, 1500, 50):
			if World.land((at + d * far).x, (at + d * far).z) > -1.0:
				shore = d
	g.player.face(shore)
	g.player.vel = shore * 95.0
	g.arm = "bomb"
	g.kind = "fish"
	g.kit.release()
	var t: TinFish = g.kit.fish[0]
	var last := Vector3.ZERO
	_put(-500, 250, 95)
	for i in 1300:
		if g.kit.fish.is_empty():
			break
		last = t.position
		if i == 150:                                  # what one sees of it from up there
			g.player.position = last - shore * 420.0 + Vector3.UP * 190.0
			g.player.face(shore + Vector3.DOWN * 0.25)
			await k.wait(1.2)
			await k.shot("fish_wake")
			_put(-900, 500, 95)
		await k.wait(0.05)
	k.check("aimed at the shore: that is where it ends (%.0f m of water)" % -World.land(last.x, last.z), g.kit.fish.is_empty() and World.land(last.x, last.z) > -3.5)


func _follows() -> void:
	g._like_new()
	var f := _ship("lander_x", 700)
	_put(0, 38, 90)
	g.arm = "bomb"
	g.kind = "fish"
	await k.wait(0.1)
	await k.tap("rocket")
	k.put("look", true)
	await k.wait(0.4)
	var s := g.strike
	k.check("the look button goes with it", s.watching and s.with_dart and s.dart is TinFish)
	await k.wait(4.5)
	var t: TinFish = g.kit.fish[0] if not g.kit.fish.is_empty() else null
	k.check("still beside it on its way (%.0f m)" % (s.place.distance_to(t.position) if t else -1.0), t != null and s.place.distance_to(t.position) < 60.0)
	await k.shot("fish_camera")
	k.check("meanwhile the plane flies on (%d m up)" % int(g.player.position.y), g.player.position.y > 30.0)
	await _until(func() -> bool: return s.dart == null, 40.0)
	await k.wait(0.7)
	k.check("and stays to see what it did (%s)" % (s.report[0][0] if not s.report.is_empty() else "nothing"), s.watching and s.report.size() > 0 and (s.report[0][0] as String).begins_with(f.t.title if is_instance_valid(f) else "LANDING"))
	await k.shot("fish_hit")
	k.put("look", false)
	await k.wait(0.3)
	k.check("let go: he flies again", not s.watching)
	_clear()


## How long each needs for the same fighter, straight ahead: with all six, and a MERLIN beside it.
func _six_guns() -> void:
	var secs := []
	for id: String in ["cormorant", "merlin"]:
		await _new(id, 1)
		k.alone = false
		_clear()
		_put(0, 700, 130)
		await k.wait(0.1)
		var f := g.spawn("viper", g.player.position + way * 420.0, way)
		f.mode = "led"
		f.hp = 300.0
		f.full = 300.0
		var from := g.fired
		k.put("fire", true)
		var t := 0.0
		var n := 0
		while f.hp > 0.0 and t < 12.0 and is_instance_valid(f) and f.alive():
			f.position = g.player.position + g.player.ahead() * 420.0
			f.vel = g.player.vel
			await k.m.get_tree().process_frame
			t += k.m.get_process_delta_time()
			n = maxi(n, g.shots.size())
		if id == "cormorant":
			var wide := 0.0
			for s: Shot in g.shots:
				wide = maxf(wide, absf((g.player.att.inverse() * (s.pos - g.player.position)).x))
			k.check("a wide stream (%.1f m to each side), %d rounds in the air" % [wide, n], wide > 5.0 and n > 14)
			await k.shot("six_guns")
		k.put("fire", false)
		secs.append(t)
		k.check("%s: %d rounds in %.1f s" % [id, g.fired - from, t], t < 12.0)
		_clear()
	k.check("it needs less time for the same fighter: %.1f s against MERLIN's %.1f" % [secs[0], secs[1]], secs[0] < secs[1] * 0.8)
	await _new("cormorant", 1)
	k.put("fire", true)
	await _until(func() -> bool: return g.jammed, 12.0)
	k.check("too long, and they jam", g.jammed)
	k.put("fire", false)
	g.jammed = false
	g.heat = 0.0
	k.put("fire", true)
	await k.wait(0.2)
	await k.tap("swap")
	k.check("next weapon also while he fires", g.arm == "bomb" and g.kind == "fish")
	k.put("fire", false)


## On the runway, full throttle, hands off the stick: does it pull, and does it still get off?
func _pulls(steer: int) -> void:
	await _new("cormorant", steer)
	k.alone = true
	var p := g.player
	p.position = g.field + Vector3(0, 0.8 + p.leg, 430)
	p.ground = g.field.y + 0.8
	p.speed = 0.0
	p.face(Vector3.FORWARD)
	p.vel = Vector3.ZERO
	p.wheels = true
	p.gear_out = true
	p.gear = 1.0
	g.hands.fresh_on_the_ground()
	g.a_lag = p.frame
	g.b_lag = p.frame
	(Snd.opt.told as Dictionary).erase("kit_cormorant_torque")
	await k.wait(0.3)
	_full(true)
	var off := 0.0
	await _until(func() -> bool: return p.speed > 26.0 or not p.wheels, 9.0)
	off = rad_to_deg(Vector2(0, -1).angle_to(Vector2(p.ahead().x, p.ahead().z)))
	var aside := p.position.x - g.field.x
	if steer == 0:
		k.check("%s: it runs straight (%.1f degrees)" % [WAYS[steer], off], absf(off) < 0.5)
	else:
		k.check("%s: at 95 km/h it has turned %.1f degrees to the left, %.1f m aside, all by itself" % [WAYS[steer], -off, -aside], off < -1.5 and off > -16.0 and absf(aside) < 9.0)
		k.check("... and he is told why", g.hint == "kit_cormorant_torque")
	if steer == 3:
		k.sight("up", 0.35)
	else:
		_pull(true)
	var secs: float = await _until(func() -> bool: return not p.wheels, 9.0)
	k.check("%s: off the ground at %d km/h, %d m from where it stood" % [WAYS[steer], int(p.speed * 3.6), int(430.0 - (p.position.z - g.field.z))], secs >= 0.0 and 430.0 - (p.position.z - g.field.z) < 260.0)
	await k.wait(0.7)
	_pull(false)
	await k.wait(1.6)
	var tilt := rad_to_deg(atan2(p.att.x.y, p.att.y.y))
	k.check("%s: %d m up a moment later, leaning %.0f degrees" % [WAYS[steer], int(p.position.y - g.field.y), tilt], p.position.y > g.field.y + 6.0 and absf(tilt) < 30.0 and g.state == "fly")
	_full(false)
	p.position.y += 400.0
	await k.wait(0.2)
	if steer != 0:
		p.speed = 32.0
		p.thrust = 1.0
		var slow: float = g.kit.torque()
		p.speed = 90.0
		k.check("%s: hard when slow, nothing when fast (%.2f, %.2f)" % [WAYS[steer], slow, g.kit.torque()], slow > 0.7 and g.kit.torque() == 0.0)


## A runway of ours that has been bombed: it starts from there, and it is home to nobody else.
func _half_a_strip() -> void:
	Snd.opt.steer = 1
	var w := Isles.fresh(1, 7)
	var i := 1
	w.d.isles[i].own = 0
	w.d.isles[i].strip = 0.0
	w.d.links.append([0, i])
	w.d.raid = i
	w.d.force = 3
	Orders.give(w, {"at": i, "plan": "beach"})
	k.check("the order knows of it", Orders.data.get("ruined", "") == w.d.isles[i].site and Orders.data.start == "air")
	for id: String in ["merlin", "cormorant"]:
		k.m.save.plane = id
		k.m.game.plane = Planes.find(id)
		k.m.isles = w
		k.m.fly(Sorties.ISLE)
		await k.wait(2.2)
		g = k.m.game
		if id == "merlin":
			k.check("MERLIN starts in the air, as ever, and that runway is no home", not g.player.wheels and g.home_at != w.d.isles[i].site)
			continue
		var p := g.player
		k.check("CORMORANT stands on the bombed runway", p.wheels and g.home_at == w.d.isles[i].site and g.on_strip(p.position))
		k.check("with holes in the middle of it", g.kit.holes.size() == 6)
		await k.shot("half_a_strip")
		var from := p.position
		_full(true)
		await _until(func() -> bool: return p.speed > 27.0, 8.0)
		_pull(true)
		await _until(func() -> bool: return not p.wheels, 6.0)
		_pull(false)
		k.check("and is off before the first hole (%d m)" % int(from.distance_to(p.position)), not p.wheels and from.distance_to(p.position) < 280.0 and g.hull == float(g.plane.hull))
		_full(false)
		g.load_now["fish"] = 0                        # down again: they load it up there
		var stood: Vector3 = await _comes_in(42.0)
		k.check("down again, and it stands %d m behind the runway's end, before the first hole (%s, hull %d)" % [int(470.0 - (stood.z - g.field.z)), g.state, int(g.hull)], p.wheels and stood.z - g.field.z > 145.0 and g.hull == float(g.plane.hull))
		await _until(func() -> bool: return int(g.load_now.fish) == 1, 7.0)
		k.check("standing there: repaired and reloaded", int(g.load_now.fish) == 1)
		g.safe = 0.0
		var hole: Vector3 = g.kit.holes[2]
		p.position = Vector3(g.field.x, p.position.y, g.field.z + 190.0)
		await k.wait(1.4)
		await k.shot("holes")
		p.position = Vector3(hole.x, p.position.y, hole.z + 30.0)
		p.speed = 25.0
		p.face(Vector3.FORWARD)
		await k.wait(1.6)
		k.check("over a hole: it hurts (%d of %d)" % [int(g.hull), int(g.plane.hull)], g.hull < float(g.plane.hull) and g.state == "fly")
