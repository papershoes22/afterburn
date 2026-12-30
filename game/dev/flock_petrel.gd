extends RefCounted
## PETREL by its buttons (--part flock --only petrel): out of the water, all four ways of steering, every view, missiles, flares, home into the water, a crash, an ejection,
## and what the hangar says. How well it flies is measured by look_petrel.tscn.

var k: RefCounted                 # the control test (keys.gd)
var m: Main
var g: Game
var p: Craft
var it: Kit
var sea := Vector3.ZERO


func run(test: RefCounted) -> void:
	k = test
	m = k.m
	_hangar()
	await _steers()
	await _views()
	await _shoots()
	await _buttons()
	await _again()
	await _from_home()
	await _wins()
	Snd.opt.steer = 1
	k.alone = false


func _hangar() -> void:
	var petrel := Planes.find("petrel")
	var no := func(id: String) -> String: return Planes.why_not(petrel, Sorties.LIST.filter(func(s: Dictionary) -> bool: return s.id == id)[0])
	k.check("the hangar: planes, ships, bases, a runway: everything but the city, COLOSSUS, the canyon and the dam", ["patrol", "bombers", "gunboats", "fleet", "harbor", "runway", "supply"].all(func(id: String) -> bool: return no.call(id) == "") and no.call("canyon") != "" and no.call("streets") != "" and no.call("dam") != "" and Planes.why_not(petrel, {}) == "")
	k.check("and it says nothing of the kind about other planes", Planes.why_not(Planes.find("merlin"), Sorties.LIST[1]) == "" and Planes.why_not(Planes.find("cobra"), Sorties.LIST[1]) == "")
	var w := Isles.fresh(1, 5)
	w.d.raid = 0
	Orders.give(w, {"at": 0, "plan": "sea"})
	k.check("the island war: ships that want to land, yes", Planes.why_not(petrel, Orders.data) == "")
	var at: int = w.beside(0)[0]
	Orders.give(w, {"at": at, "plan": "cut"})
	k.check("and a runway, too", Planes.why_not(petrel, Orders.data) == "")


## In the air over open water, nobody about, the way a sortie in the air begins.
func _take(steer: int) -> void:
	Snd.opt.steer = steer
	await k._take("petrel")
	g = m.game
	p = g.player
	it = g.kit
	await k.wait(0.5)
	if sea == Vector3.ZERO:
		for n in 4096:                                # (3 km of water all round)
			var c := Vector3((n % 64) * 512.0, 0, (n / 64) * 512.0)
			if range(16).all(func(i: int) -> bool: return it._open(c, Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0), 3200.0) >= 3200.0):
				sea = c
				break
	_put(125.0)
	await k.wait(0.3)


func _put(v: float, at := Vector3.INF, up := true) -> void:
	it.at = sea if at == Vector3.INF else at
	it.v = v
	it.up = up
	it.yaw = 0.0
	it.path = 0.0
	it.rise = 0.0
	it.spin = 0.0
	it.lift = 0.0
	it.lifts = false
	it.leak = 0.0
	it.at.y = it.KEEL + (it._rides() if up else -it.DRAFT)
	p.position = it.at
	it.flown = g.clock
	it._show(0.0, Vector2.ZERO)
	p.lever = 0.75 if up else 0.0
	p.rpm = p.lever
	g.aim.reset()


func _steers() -> void:
	for how in 4:
		var way: String = ["SIMPLE", "ASSISTED", "FULL REAL", "AIM"][how]
		await _take(how)
		k.check("%s: it rides on the water, wherever it was put (%.1f m, %s)" % [way, it.clear, "up" if it.up else "down"], it.up and it.clear > 2.0 and it.clear < 13.0 and World.land(it.at.x, it.at.z) < 0.0 and not p.wheels)
		var yaw: float = it.yaw
		k.lean("right", true)
		await k.wait(3.0)
		k.lean("right", false)
		var turned := rad_to_deg(wrapf(yaw - it.yaw, -PI, PI))
		k.check("... right is right: %.0f deg in 3 s, leaning %.0f" % [turned, rad_to_deg(it.lean)], turned > (25.0 if how != 3 else 8.0) and turned < 70.0 and it.lean > 0.05)      # (AIM: the circle holds against it)
		if how == 3:
			g.aim.reset()
			await k.sight("left", 0.6)
			yaw = it.yaw
			await k.wait(3.0)
			k.check("... it turns to the circle on the left (%.0f deg)" % rad_to_deg(wrapf(it.yaw - yaw, -PI, PI)), wrapf(it.yaw - yaw, -PI, PI) > 0.06)
			g.aim.reset()
		await k.wait(2.0)
		var spin: float = it.spin
		k.check("... let go: it goes straight on (%.1f deg a second)" % rad_to_deg(spin), absf(spin) < 0.03 or how == 3)
		_put(135.0)
		await k.wait(0.3)
		var was: float = it.clear
		if how == 3:
			await k.sight("up", 0.5)
			await k.wait(2.2)
		else:
			k.lean("up", true)
			await k.wait(2.8)
			k.lean("up", false)
		var top: float = it.clear
		k.check("... up: off the water, from %.0f m to %.0f" % [was, top], top > was + 15.0 and top < 140.0)
		if how == 3:                                  # (by the circle: back to the horizon)
			g.aim.reset()
			g.aim.pitch = 0.0
		it.at.x = sea.x
		it.at.z = sea.z
		p.position = it.at
		for i in 200:
			await k.wait(0.1)
			if it.clear < 13.0:
				break
		k.check("... and it sinks back by itself (%.0f m)" % it.clear, it.clear < 13.0 and it.up and g.state == "fly")
	await k.shot("petrel_rides")


func _views() -> void:
	await _take(1)
	for i in 3:
		await k.tap("view")
		await k.wait(1.0)
		k.check("%s view: it rides on (%.1f m)" % [g.view, it.clear], it.up and it.clear < 14.0 and g.state == "fly")
		await k.shot("petrel_" + g.view)
		if g.view == "top":
			it.yaw = 0.0
			it.path = 0.0
			k.lean("right", true)
			await k.wait(3.0)
			k.lean("right", false)
			k.check("... the stick points where to: east (%.2f), and it stays low" % p.ahead().x, p.ahead().x > 0.15 and it.clear < 14.0)
	k.check("the views have gone round", g.view == "chase")
	var at: Vector3 = it.at
	m.pause(true)
	await k.wait(1.5)
	k.check("paused: it stays where it is", it.at.distance_to(at) < 5.0)
	m.pause(false)
	await k.wait(1.0)
	k.check("and goes on from there (%.0f m)" % it.at.distance_to(at), it.at.distance_to(at) > 40.0 and it.at.distance_to(at) < 400.0 and it.up)


func _shoots() -> void:
	await _take(1)
	k.alone = true
	var f: Foe = g.spawn("destroyer", it.at + Vector3(0, 0, -1700), Vector3.RIGHT)
	f.position.y = 0.0
	k.check("a destroyer 1,700 m away sees nothing", not g.veil.sees(f, 1800.0))
	for i in 60:
		await k.wait(0.1)
		if g.lock >= 1.0 and g.mark == f:
			break
	k.check("the sights lock on to it", g.lock >= 1.0 and g.mark == f)
	await k.tap("rocket")
	k.check("a missile leaves its tube, five are left (%.0f)" % g.rack, absf(g.rack - 5.0) < 0.01 and g.strike.dart is Missile)
	k.check("... upwards (%.0f m/s)" % (g.strike.dart as Missile).vel.y if g.strike.dart else "...", g.strike.dart != null and ((g.strike.dart as Missile).vel.y > 20.0 or (g.strike.dart as Missile).position.y > 30.0))
	k.check("now they see it", g.veil.sees(f, 1800.0))
	k.put("look", true)
	await k.wait(0.6)
	k.check("the look button goes with it (%.0f m)" % g.cam.position.distance_to(g.strike.head), g.strike.watching and g.strike.with_dart and g.cam.position.distance_to(g.strike.head) < 60.0)
	await k.shot("petrel_missile")
	var low := 999.0
	for i in 90:
		if g.strike.dart == null:
			break
		if i > 25:
			low = minf(low, (g.strike.dart as Missile).position.y)
		await k.wait(0.1)
	k.check("it skims the water (%.0f m) and one is enough for a destroyer" % low, low < 16.0 and (not is_instance_valid(f) or f.hp <= 0.0))
	await k.wait(0.8)
	await k.shot("petrel_hit")
	k.check("meanwhile PETREL has kept low by itself (%.1f m)" % it.clear, it.clear < 14.0 and it.up)
	k.put("look", false)
	await k.wait(0.4)
	_put(125.0)
	g.shots.clear()
	k.put("fire", true)
	await k.wait(0.5)
	k.put("fire", false)
	k.check("the trigger: its turrets shoot (%d rounds)" % g.shots.size(), g.shots.any(func(q: Shot) -> bool: return q.mine))
	await k.wait(1.0)
	var had := g.rack
	await k.tap("rocket")
	k.check("nobody there: no missile is wasted (%.0f)" % g.rack, absf(g.rack - had) < 0.2)
	# somebody he has picked, far off its nose and far out of a lock's reach, and somebody else right ahead
	_put(125.0)
	var there: Foe = g.spawn("destroyer", it.at + Vector3(2600, 0, 600), Vector3.RIGHT)
	var other: Foe = g.spawn("gunboat", it.at + Vector3(0, 0, -1900), Vector3.RIGHT)
	there.position.y = 0.0
	other.position.y = 0.0
	g.choice.take(there)
	await k.tap("rocket")
	k.check("picked, right beside it: the missile is for him", absf(g.rack - had + 1.0) < 0.2 and g.strike.dart is Missile and (g.strike.dart as Missile).target == there)
	for i in 160:
		await k.wait(0.1)
		if not is_instance_valid(there) or there.hp <= 0.0:
			break
	k.check("and finds him, not the one ahead", (not is_instance_valid(there) or there.hp <= 0.0) and is_instance_valid(other) and other.hp > 0.0)
	# a plane: the same button, a small one
	k.alone = false
	_put(125.0)
	var jet: Foe = g.spawn("viper", it.at + Vector3(400, 500, -1500), Vector3.RIGHT)
	g.choice.take(jet)
	had = g.rack
	await k.wait(1.4)
	await k.tap("rocket")
	k.check("a plane gets a small one (%.0f big ones left, %.1f small)" % [g.rack, it.darts], absf(g.rack - had) < 0.2 and it.darts < 1.5)
	await k.shot("petrel_small")
	for i in 70:
		await k.wait(0.1)
		if not is_instance_valid(jet) or jet.hp <= 0.0:
			break
	k.check("and it hits", not is_instance_valid(jet) or jet.hp < jet.full)
	if is_instance_valid(jet):
		g.drop(jet)
	k.alone = true
	for i in 7:
		var last: Foe = g.spawn("cruiser", it.at + Vector3(500, 0, -2500), Vector3.RIGHT) if not is_instance_valid(there) or there.hp <= 0.0 else there
		last.position.y = 0.0
		last.hp = 9000.0
		there = last
		g.choice.take(last)
		await k.wait(1.3)
		await k.tap("rocket")
	k.check("six in all, then the crew has to load (%.2f)" % g.rack, g.rack < 1.0 and g.kit.needs())
	had = g.rack
	await k.wait(2.0)
	k.check("... and does: %.3f more in 2 s" % (g.rack - had), g.rack - had > 0.03)
	g.drop(there)
	await _over_land()


## Straight at an island, nobody at the stick: up, over it, and down again behind it.
func _over_land() -> void:
	for q: Array in World.sites.sea:
		for i in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0)
			var c := Vector3(q[0], 0, q[1])
			var on: float = it._open(c, d, 3000.0)
			if on < 900.0 or on >= 3000.0:
				continue
			var top := 0.0
			var wide := 0.0
			for n in 60:
				var y := World.solid_y(c.x + d.x * (on + n * 40.0), c.z + d.z * (on + n * 40.0))
				top = maxf(top, y)
				wide = n * 40.0 if y > 0.5 else wide
			if top < 60.0 or top > 220.0 or wide > 1500.0 or it._open(c + d * (on + wide + 120.0), d, 1500.0) < 1500.0:
				continue
			_put(125.0, c + d * (on - 800.0))
			it.yaw = atan2(-d.x, -d.z)
			it.path = it.yaw
			it._show(0.0, Vector2.ZERO)
			g.aim.reset()
			g.a_lag = p.frame
			g.b_lag = p.frame
			var most := 0.0
			var shot := false
			for n in 260:
				await k.wait(0.1)
				most = maxf(most, it.at.y)
				if not shot and it.lifts and it.at.y > 50.0:
					shot = true
					await k.shot("petrel_over")
				if most > 40.0 and it.clear < 13.0 and World.land(it.at.x, it.at.z) < 0.0:
					break
			k.check("straight at an island %.0f m high, nobody at the stick: over it (%.0f m), and down again behind it (%.0f m, hull %d)" % [top, most, it.clear, int(g.hull)], g.state == "fly" and most > top * 0.8 and it.clear < 13.0 and g.hull > 850.0)
			return
	k.check("an island to fly over", false)


func _buttons() -> void:
	await _take(1)
	await k.tap("gear")
	k.check("no wheels", not p.gear_out and p.gear == 0.0)
	await k.tap("flap_down")
	k.check("no flaps to move", p.notch == 0)
	var seats := []
	for i in 3:
		await k.tap("seat")
		await k.wait(0.4)
		seats.append(g.seats.at)
		if i == 0:
			g.shots.clear()
			k.put("fire", true)
			await k.wait(0.4)
			k.put("fire", false)
			k.check("he sits at the turret on its bow, and it shoots", g.seats.at == "bow" and g.shots.any(func(q: Shot) -> bool: return q.mine) and it.up)
			await k.shot("petrel_gun")
	k.check("its two turrets, and back to the wheel: %s" % str(seats), seats == ["bow", "back", "pilot"] and it.up)
	await k.tap("roll")
	k.check("flares, and it does not roll over", g.flare_t > 2.0 and p.spin <= 0.0)
	var f: Foe = g.spawn("viper", it.at + Vector3(0, 700, -2500), Vector3.BACK)
	k.alone = false
	f.knows = 0.0
	it.lost[f.get_instance_id()] = it.GIVES_UP - 1.0
	for i in 40:
		await k.wait(0.1)
		if f.fled:
			break
	k.check("a fighter that can't find it flies home", f.fled)
	k.alone = true
	# a bay with land all round it, and he is looking at something else
	for what in ["binoculars", "missile camera"]:
		g.rack = 6.0
		it.fresh()
		_put(125.0, World.near(Vector3(6904.0, 0.0, 10904.0), g.field))
		it.yaw = deg_to_rad(135.0)
		it.path = it.yaw
		it._show(0.0, Vector2.ZERO)
		var saw := false
		var shore: Foe = g.spawn("shed", it.at + p.ahead() * 3000.0, Vector3.RIGHT)
		shore.hp = 9000.0
		g.choice.take(shore)
		if what == "binoculars":
			k.put("view", true)
		else:
			await k.tap("rocket")
			await k.wait(0.3)
			k.put("look", true)
		for i in 100:
			await k.wait(0.1)
			saw = saw or g.spy.on or g.strike.watching
		k.check("%s, and a bay with land all round it: it looks after itself for 10 s (%.0f m up, hull %d)" % [what, it.at.y, int(g.hull)], saw and g.state == "fly" and g.hull > 899.0)
		k.put("view", false)
		k.put("look", false)
		g.drop(shore)
		await k.wait(0.3)
	await _take(1)


## Into the land, a new one; shot down, and picked up.
func _again() -> void:
	await _take(1)
	g.jets = 3
	g.safe = 0.0
	_put(45.0, Vector3(g.field.x - 900.0, 0, g.field.z))      # (too slow to fly)
	it.at.y = World.floor_y(it.at.x, it.at.z) + 1.0
	p.position = it.at
	for i in 40:
		await k.wait(0.1)
		if g.state == "crash":
			break
	k.check("over land and too slow: it is over (%s)" % g.state, g.state == "crash" and g.jets == 2)
	await k.wait(2.2)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(0.5)
	k.check("the next one starts on the water (%.1f m, %d m from it)" % [it.clear, int(it.to_water(it.at))], g.state == "fly" and it.up and World.land(it.at.x, it.at.z) < 0.0 and g.rack > 5.5 and it.clear < 13.0)
	g.safe = 0.0
	g.hit_me(5000.0, it.at)
	k.check("shot down: he gets out", g.state == "eject")
	for i in 150:
		await k.wait(0.1)
		if g.state == "chute":
			await k.tap("fire")
		if g.state == "fly":
			break
	await k.wait(0.6)
	k.check("picked up, and back on the water (%.1f m, %.0f km/h)" % [it.clear, it.v * 3.6], g.state == "fly" and it.up and it.clear < 13.0 and World.land(it.at.x, it.at.z) < 0.0)


## A sortie from our runway: it lies in the water, comes up, goes home, gets new missiles.
func _from_home() -> void:
	for how in ([1, 3] if k.pad else [0, 3]):
		Snd.opt.steer = how
		m.save.plane = "petrel"
		m.game.plane = Planes.find("petrel")
		for i in Sorties.LIST.size():
			if Sorties.LIST[i].id == "harbor":
				m.fly(i)
		await k.wait(1.6)
		g = m.game
		p = g.player
		it = g.kit
		k.check("it begins in the water off Haven (%.0f m from its berth)" % Vector2(it.at.x - it.berth().x, it.at.z - it.berth().z).length(), p.wheels and not it.up and it._home() and World.land(it.at.x, it.at.z) < 0.0)
		await k.shot("petrel_water")
		if how == 3 and k.pad:
			k.lean("up", true)
		else:
			k.put("boost", true)
		var t := 0.0
		while not it.up and t < 60.0:
			await k.wait(0.25)
			t += 0.25
			if absf(t - 14.0) < 0.1:
				await k.shot("petrel_run")
		k.check("full power: it comes up after %.0f s" % t, it.up and t > 12.0 and t < 40.0)
		await k.wait(4.0)
		if how == 3 and k.pad:
			k.lean("up", false)
		else:
			k.put("boost", false)
		k.check("and the story goes on (%s)" % g.goal_text, g.goal_text != "TAKE OFF")
	g.rack = 1.0
	g.hull = 400.0
	_put(30.0, it.berth() + it._berth_at(g.field)[1] * 90.0, false)      # (coming in from the sea, its nose to the shore)
	var sea_way: Vector3 = it._berth_at(g.field)[1]
	it.yaw = wrapf(atan2(-sea_way.x, -sea_way.z) + PI * 0.95, -PI, PI)
	it.path = it.yaw
	it._show(0.0, Vector2.ZERO)
	g.aim.reset()
	p.lever = 0.0
	g.pad.more = 0.0
	for i in 160:
		k.put("less", p.lever > 0.02 or it.v > 4.0)
		k.put("brake", it.v > 2.0)
		await k.wait(0.1)
		if g.service < 0.0:
			break
	k.put("less", false)
	k.put("brake", false)
	k.check("lying still in its ring it is mended and gets six missiles (%.0f, hull %d, %.1f m/s)" % [g.rack, int(g.hull), it.v], g.rack > 5.5 and g.hull > 899.0)
	await k.shot("petrel_home")
	var off := func() -> float: return absf(wrapf(atan2(-sea_way.x, -sea_way.z) - it.yaw, -PI, PI))
	for i in 160:
		await k.wait(0.1)
		if off.call() < 0.08:
			break
	k.check("a tug turns it to the open sea (%.0f deg off)" % rad_to_deg(off.call()), off.call() < 0.08 and it._home())
	await k.shot("petrel_tug")
	if k.pad:
		k.lean("up", true)
	else:
		k.put("boost", true)
	var t := 0.0
	while not it.up and g.state == "fly" and t < 60.0:
		await k.wait(0.25)
		t += 0.25
	k.check("... and from there it starts again (%.0f s, %s)" % [t, g.state], it.up and g.state == "fly")
	k.lean("up", false)
	k.put("boost", false)


func _wins() -> void:
	await _take(3)
	g.win()
	await k.wait(3.5)
	k.check("the sortie is won: it goes on as low as ever (%.1f m)" % it.clear, it.clear < 14.0 and it.clear > 1.0 and p.position.y < 20.0)
	m.title()
	await k.wait(2.0)
	m.game.show_plane("petrel")
	await k.wait(1.5)
	k.check("in the hangar it is over water, and low (%.0f m)" % m.game.player.position.y, m.game.player.position.y < 14.0 and World.land(m.game.player.position.x, m.game.player.position.z) < 0.0)
	await k.shot("petrel_hangar")
	m.game.show_plane("merlin")
	await k.wait(0.6)
	k.check("and the next plane is up in the air again (%.0f m)" % m.game.player.position.y, m.game.player.position.y > 250.0)
