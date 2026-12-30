extends RefCounted
## The control test's part about STARLING (kit_starling.gd): the flock beside him, over somebody, round him as a wall, in all four ways of steering; what it costs and how it fills up again; after a take-off, a
## crash, from every view and at night. --part flock --only starling. How strong it is: look_starling.gd.

const WAYS: Array[String] = ["simple", "assisted", "full real", "AIM"]

var k: RefCounted
var g: Game


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.heli = 1
	await _hangar()
	await _beside()
	for way in 4:
		await _orders(way)
	await _thick()
	await _wall()
	await _fills_up()
	await _pecks()
	await _views()
	await _off_the_runway()
	await _another()
	Snd.opt.steer = 1
	k.alone = false


func _take(way := 1, high := 1500.0) -> void:
	Snd.opt.steer = way
	await k._take("starling", high)
	g = k.m.game
	k.alone = false
	g.sortie = 1
	g.steps = [{"wait": 99999.0}]
	g.step_i = 0
	g.goal_of = ""
	for f in g.foes.duplicate():
		if f.side == 1:
			g.drop(f)
	g.player.lever = 0.8
	g.kit.again()                                     # (all of them there at once: how they come is a check of its own)
	await k.wait(0.2)


func _hangar() -> void:
	k.m.title()
	await k.wait(1.6)
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "starling":
			break
		await k.tap("right")
	k.check("STARLING stands in the hangar, and its card says what it can: %s" % k.m.game.plane.get("card", ""), k.m.game.plane.id == "starling" and str(k.m.game.plane.get("card", "")).length() in range(8, 27))
	await k.wait(0.6)
	await k.shot("starling_hangar")
	k.check("nobody flies about in the hangar", _drawn() == 0)
	await k.tap("no")


func _drawn() -> int:
	var n := 0
	for mm: MultiMesh in k.m.game.kit.packs:
		n += mm.visible_instance_count
	return n


## How far they are from him: in the middle, and the furthest.
func _far() -> Vector2:
	var most := 0.0
	var sum := 0.0
	var n := 0
	for i in 60:
		if g.kit.how[i] == 1:
			var d: float = (g.kit.off[i] as Vector3).length()
			most = maxf(most, d)
			sum += d
			n += 1
	return Vector2(sum / maxf(n, 1.0), most)


func _beside() -> void:
	await _take()
	await k.wait(1.5)
	var kit := g.kit
	k.check("sixty of them fly with him, and one sees them all (%d, %d)" % [kit.count(), _drawn()], kit.count() == 60 and _drawn() == 60)
	await k.shot("starling_cloud")
	var least := 1e9
	k.lean("right", true)
	k.lean("up", true)
	for i in 40:
		await k.wait(0.1)
		least = minf(least, float(kit.count(1)))
	k.lean("right", false)
	k.lean("up", false)
	k.check("in a hard turn they stay with him (%.0f m off, %.0f at most)" % [_far().x, _far().y], least == 60.0 and _far().y < 150.0 and _far().x > 25.0)
	await k.shot("starling_turn")
	var was: Vector3 = kit.off[5]
	await k.wait(1.0)
	k.check("none of them stands still in it (%.0f m in a second)" % was.distance_to(kit.off[5]), was.distance_to(kit.off[5]) > 3.0)
	k.check("the panel asks him to point at somebody", kit._would()[0] == "POINT AT AN ENEMY")


func _orders(way: int) -> void:
	await _take(way)
	var kit := g.kit
	var who: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 2200.0, g.player.ahead())
	who.position = g.player.position + g.player.ahead() * 2200.0
	who.hp = 400.0
	who.full = 400.0
	await k.wait(0.3)
	k.check("%s: it says what the button would do (%s)" % [WAYS[way], kit._would()[0]], kit.aimed == who and "POUR OVER" in kit._would()[0])
	await k.tap("seat")
	k.check("%s: tapped: they are off, one after the other" % WAYS[way], kit.after == who and kit.count(2) > 0 and kit.count(2) < 30)
	await k.wait(1.6)
	if way in [1, 3]:
		await k.shot("starling_stream_%d" % way)
	k.check("%s: some stay with him (%d), the others are out (%d)" % [WAYS[way], kit.count(1), kit.count(2)], kit.count(1) >= 8 and kit.count(2) > 20)
	await k.tap("seat")
	k.check("%s: tapped again with nobody new: they turn round" % WAYS[way], kit.after == null and kit.count(2) == 0)
	for i in 90:
		await k.wait(0.1)
		if kit.count(1) > 52:
			break
	k.check("%s: and are back with him (%d)" % [WAYS[way], kit.count(1)], kit.count(1) > 50)
	who.hp = 44.0
	who.full = 44.0
	who.position = g.player.position + g.player.ahead() * 1800.0
	await k.wait(0.2)
	await k.tap("seat")
	var secs := 0.0
	while is_instance_valid(who) and who.alive() and secs < 40.0:
		await k.wait(0.1)
		secs += 0.1
		if way == 1 and secs > 4.0 and kit.hits > 2 and not said:
			said = true
			await k.shot("starling_mobs")
	k.check("%s: they get him (%.0f s), and that cost %d of them" % [WAYS[way], secs, kit.spent], secs < 40.0 and kit.spent > 0)
	await k.wait(0.5)
	k.check("%s: done: they come back by themselves" % WAYS[way], kit.after == null and kit.count(2) == 0)
	k.check("%s: he has flown it all the while" % WAYS[way], g.state == "fly" and g.seats.at == "pilot" and g.player.speed > 80.0)


var said := false


## A hangar is too much for them, a flak gun is not.
func _thick() -> void:
	await _take()
	var wall: Foe = g.spawn("shed", g.player.position, Vector3.FORWARD)
	wall.position = g.player.position + g.player.ahead() * 1500.0
	g.choice.take(wall)
	await k.tap("seat")
	k.check("a hangar is too thick for them, and he is told", g.kit.after == null and "THICK" in str(g.feed.back()[0]))
	g.drop(wall)
	var at := g.field + Vector3(400, 0, 0)
	at.y = World.floor_y(at.x, at.z)
	var gun: Foe = g.spawn("flak", at, Vector3.FORWARD)
	gun.settle()
	g.player.position = at + Vector3(0, 700, 1500)
	g.choice.take(gun)
	await k.wait(0.1)
	await k.tap("seat")
	var secs := 0.0
	while is_instance_valid(gun) and gun.alive() and secs < 40.0:
		await k.wait(0.25)
		secs += 0.25
		g.player.position = at + Vector3(0, 700, 1500)
	k.check("a flak gun is not (%.0f s)" % secs, secs < 40.0)


func _missile(from: Vector3) -> Missile:
	var m := Missile.new()
	m.mine = false
	m.by = "test"
	m.target = g.player
	m.position = g.player.position + from
	m.vel = -from.normalized() * 300.0
	g.rockets.append(m)
	g.add_child(m)
	return m


func _wall() -> void:
	for way: int in [1, 3]:
		await _take(way)
		g.safe = 0.0
		var kit := g.kit
		k.put("seat", true)
		await k.wait(1.3)
		k.check("%s: held: they close round him (%.0f m, %.0f at most)" % [WAYS[way], _far().x, _far().y], kit.walls and _far().y < 48.0)
		await k.shot("starling_wall_%d" % way)
		var had := g.hull
		for i in 3:
			_missile(Vector3(700, 60, 200).rotated(Vector3.UP, i * 2.0))
			for n in 80:                              # (one from behind has to catch up first)
				await k.wait(0.1)
				if g.rockets.is_empty():
					break
		k.check("%s: three missiles, all three caught (%d), and nothing has hit him" % [WAYS[way], kit.caught], kit.caught == 3 and g.hull >= had - 0.1)
		k.put("seat", false)
		await k.wait(2.5)
		k.check("%s: let go: they spread again (%.0f m), and he is still the pilot" % [WAYS[way], _far().y], not kit.walls and _far().y > 60.0 and g.seats.at == "pilot")
	k.put("seat", true)
	await k.wait(0.8)
	k.put("seat", false)
	g.kit.caught = 0
	await k.wait(1.5)
	_missile(Vector3(700, 60, 200))
	await k.wait(3.0)
	k.check("without the wall nobody catches one", g.kit.caught == 0)


func _fills_up() -> void:
	await _take()
	var kit := g.kit
	for i in 50:
		kit.how[i] = 0
	await k.wait(0.1)
	var had: int = kit.count()
	await k.wait(6.0)
	var soon: int = kit.count()
	k.check("nearly all are gone: new ones join him (%d, 6 s later %d)" % [had, soon], soon >= had + 5)
	await k.wait(6.0)
	k.check("and find their place beside him (%d of %d)" % [kit.count(1), kit.count()], kit.count(1) >= soon - 3)


## Somebody on his tail gets a few of them without a word.
func _pecks() -> void:
	await _take()
	var who: Foe = g.spawn("viper", g.player.position - g.player.ahead() * 500.0, g.player.ahead())
	who.position = g.player.position - g.player.ahead() * 500.0
	who.hunt = true
	var went := 0
	for i in 60:
		await k.wait(0.1)
		if not is_instance_valid(who):
			break
		who.hunt = true
		went = maxi(went, g.kit.count(2))
	k.check("somebody behind him: a few go for him by themselves (%d at once)" % went, went > 0 and went < 30)


func _views() -> void:
	await _take()
	for view: String in ["cockpit", "top", "chase"]:
		g.view_was = g.view
		g.view = view
		await k.wait(1.4)
		await k.shot("starling_%s" % view)
	k.check("from the cockpit and from above: they are there (%d)" % _drawn(), _drawn() >= 58)
	g.world.set_day("night")
	await k.wait(1.0)
	await k.shot("starling_night")


func _off_the_runway() -> void:
	Snd.opt.steer = 1
	k.m.save.plane = "starling"
	k.m.game.plane = Planes.find("starling")
	k.m.fly(0)
	await k.wait(1.6)
	g = k.m.game
	if not g.player.wheels:
		k.check("this one begins on the runway", false)
		return
	k.check("on the runway nobody is with him yet, and he is told when they come (%s)" % g.kit._would()[0], g.kit.count() == 0 and "WHEN YOU FLY" in g.kit._would()[0])
	g.player.wheels = false
	g.player.position.y += 60.0
	g.player.speed = 120.0
	g.player.vel = g.player.ahead() * 120.0
	await k.wait(2.4)
	await k.shot("starling_comes")
	var soon: int = g.kit.count()
	for i in 120:
		await k.wait(0.1)
		g.player.position.y = maxf(g.player.position.y, g.field.y + 90.0)
		if g.kit.count(1) >= 58:
			break
	k.check("in the air: they come (%d), and are with him soon (%d)" % [soon, g.kit.count(1)], soon == 60 and g.kit.count(1) >= 58)


func _another() -> void:
	await _take()
	g.safe = 0.0
	g._smash(g.player.position, false)
	await k.wait(1.2)
	k.check("shot down: they are still up there (%d)" % _drawn(), _drawn() > 40)
	await k.shot("starling_alone")
	await k.wait(0.8)
	await k.tap("fire")
	for i in 80:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(1.0)
	k.check("a new one: and all sixty with it (%d)" % g.kit.count(1), g.state == "fly" and g.kit.count(1) == 60 and g.world.air.is_finite())
